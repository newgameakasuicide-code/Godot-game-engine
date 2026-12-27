extends Node
## Global audio engine: manages the main BGM theme, real-time spectrum analysis
## for beat-reactive visuals, and a clean procedural SFX bank + continuous car loops.

const BGM_PATH: String = "res://resource/Midnight Drift Groove.wav"
const SETTINGS_PATH: String = "user://records.cfg"
const SAMPLE_RATE: int = 22050
const SPECTRUM_BAR_COUNT: int = 16

var music_player: AudioStreamPlayer
var engine_player: AudioStreamPlayer
var drift_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _sfx_bank: Dictionary = {}

var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _muffle_filter_idx: int = -1
var _music_bus_idx: int = -1
var _sfx_bus_idx: int = -1

# Public audio-reactive telemetry read by TrackRenderer, Camera, and HUD.
var bass_energy: float = 0.0
var mid_energy: float = 0.0
var high_energy: float = 0.0
var beat_pulse: float = 0.0
var spectrum_bars: PackedFloat32Array = PackedFloat32Array()

var _prev_bass_raw: float = 0.0
var _beat_cooldown: float = 0.0

var music_volume: float = 0.85
var sfx_volume: float = 0.8
var is_muted: bool = false

var _engine_target_pitch: float = 0.65
var _engine_target_db: float = -40.0
var _drift_target_db: float = -60.0
var _drift_target_pitch: float = 1.0
var _muffle_target_hz: float = 20500.0
var _muffle_current_hz: float = 20500.0
var _paused_muffle: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	spectrum_bars.resize(SPECTRUM_BAR_COUNT)
	_load_audio_settings()
	_setup_buses()
	_build_sfx_bank()
	_setup_players()
	_apply_volumes()
	start_bgm()


func _setup_buses() -> void:
	_music_bus_idx = AudioServer.get_bus_index("Music")
	if _music_bus_idx == -1:
		AudioServer.add_bus()
		_music_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_music_bus_idx, "Music")
		AudioServer.set_bus_send(_music_bus_idx, "Master")

	_sfx_bus_idx = AudioServer.get_bus_index("SFX")
	if _sfx_bus_idx == -1:
		AudioServer.add_bus()
		_sfx_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_sfx_bus_idx, "SFX")
		AudioServer.set_bus_send(_sfx_bus_idx, "Master")

	# Locate or add spectrum analyzer & low-pass muffle filter on Music bus.
	var has_spectrum: bool = false
	for i in range(AudioServer.get_bus_effect_count(_music_bus_idx)):
		var fx: AudioEffect = AudioServer.get_bus_effect(_music_bus_idx, i)
		if fx is AudioEffectSpectrumAnalyzer:
			_spectrum = AudioServer.get_bus_effect_instance(_music_bus_idx, i) as AudioEffectSpectrumAnalyzerInstance
			has_spectrum = true
		elif fx is AudioEffectLowPassFilter:
			_muffle_filter_idx = i

	if not has_spectrum:
		var sa := AudioEffectSpectrumAnalyzer.new()
		sa.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(_music_bus_idx, sa)
		var sa_idx: int = AudioServer.get_bus_effect_count(_music_bus_idx) - 1
		_spectrum = AudioServer.get_bus_effect_instance(_music_bus_idx, sa_idx) as AudioEffectSpectrumAnalyzerInstance

	if _muffle_filter_idx == -1:
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 20500.0
		AudioServer.add_bus_effect(_music_bus_idx, lpf)
		_muffle_filter_idx = AudioServer.get_bus_effect_count(_music_bus_idx) - 1
		AudioServer.set_bus_effect_enabled(_music_bus_idx, _muffle_filter_idx, false)


func _setup_players() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = "Music"
	music_player.volume_db = 0.0
	music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_player)
	music_player.finished.connect(_on_bgm_finished)

	if ResourceLoader.exists(BGM_PATH):
		var stream: AudioStream = load(BGM_PATH)
		if stream is AudioStreamWAV:
			# Avoid invalid loop_end=-1 stopping QOA/WAV playback immediately;
			# loop cleanly via the finished signal instead.
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		music_player.stream = stream

	engine_player = AudioStreamPlayer.new()
	engine_player.name = "EngineLoop"
	engine_player.bus = "SFX"
	engine_player.stream = _sfx_bank["engine_loop"]
	engine_player.volume_db = -60.0
	add_child(engine_player)

	drift_player = AudioStreamPlayer.new()
	drift_player.name = "DriftLoop"
	drift_player.bus = "SFX"
	drift_player.stream = _sfx_bank["drift_loop"]
	drift_player.volume_db = -60.0
	add_child(drift_player)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)


func start_bgm() -> void:
	if music_player and music_player.stream and not music_player.playing:
		music_player.play(0.0)


func _on_bgm_finished() -> void:
	if music_player and music_player.stream:
		music_player.play(0.0)


func _process(delta: float) -> void:
	_update_spectrum(delta)
	_update_continuous_loops(delta)
	_update_muffle_filter(delta)


func _update_spectrum(delta: float) -> void:
	if _spectrum == null:
		return
	var dt: float = maxf(delta, 0.001)
	_beat_cooldown = maxf(0.0, _beat_cooldown - dt)

	var bass_raw: float = _spectrum.get_magnitude_for_frequency_range(35.0, 150.0).length()
	var mid_raw: float = _spectrum.get_magnitude_for_frequency_range(220.0, 2200.0).length()
	var high_raw: float = _spectrum.get_magnitude_for_frequency_range(2800.0, 12000.0).length()

	var b_norm: float = clampf(pow(bass_raw * 6.0, 0.72), 0.0, 1.0)
	var m_norm: float = clampf(pow(mid_raw * 9.5, 0.75), 0.0, 1.0)
	var h_norm: float = clampf(pow(high_raw * 14.0, 0.78), 0.0, 1.0)

	# Fast attack, musical decay.
	bass_energy = lerpf(bass_energy, b_norm, clampf(dt * (22.0 if b_norm > bass_energy else 7.0), 0.0, 1.0))
	mid_energy = lerpf(mid_energy, m_norm, clampf(dt * (18.0 if m_norm > mid_energy else 8.0), 0.0, 1.0))
	high_energy = lerpf(high_energy, h_norm, clampf(dt * (20.0 if h_norm > high_energy else 10.0), 0.0, 1.0))

	# Spectral flux transient detector for crisp beat kicks.
	var bass_rise: float = b_norm - _prev_bass_raw
	if bass_rise > 0.14 and b_norm > 0.42 and _beat_cooldown <= 0.0:
		beat_pulse = minf(1.0, beat_pulse + 0.85)
		_beat_cooldown = 0.22
	_prev_bass_raw = b_norm
	beat_pulse = maxf(0.0, beat_pulse - dt * 3.8)

	# Logarithmic 16-band spectrum bars.
	var min_f: float = 40.0
	var max_f: float = 12000.0
	var ratio: float = pow(max_f / min_f, 1.0 / float(SPECTRUM_BAR_COUNT))
	var f0: float = min_f
	for i in range(SPECTRUM_BAR_COUNT):
		var f1: float = f0 * ratio
		var mag: float = _spectrum.get_magnitude_for_frequency_range(f0, f1).length()
		var gain: float = 5.5 + float(i) * 0.9
		var val: float = clampf(pow(mag * gain, 0.72), 0.0, 1.0)
		var prev: float = spectrum_bars[i]
		spectrum_bars[i] = lerpf(prev, val, clampf(dt * (24.0 if val > prev else 7.5), 0.0, 1.0))
		f0 = f1


func _update_continuous_loops(delta: float) -> void:
	var dt: float = clampf(delta * 10.0, 0.0, 1.0)
	if engine_player:
		engine_player.pitch_scale = lerpf(engine_player.pitch_scale, _engine_target_pitch, dt)
		engine_player.volume_db = lerpf(engine_player.volume_db, _engine_target_db, dt)
	if drift_player:
		drift_player.pitch_scale = lerpf(drift_player.pitch_scale, _drift_target_pitch, dt)
		drift_player.volume_db = lerpf(drift_player.volume_db, _drift_target_db, dt)


func _update_muffle_filter(delta: float) -> void:
	if _muffle_filter_idx == -1 or _music_bus_idx == -1:
		return
	_muffle_target_hz = 780.0 if _paused_muffle else 20500.0
	_muffle_current_hz = lerpf(_muffle_current_hz, _muffle_target_hz, clampf(delta * 8.0, 0.0, 1.0))
	var fx := AudioServer.get_bus_effect(_music_bus_idx, _muffle_filter_idx) as AudioEffectLowPassFilter
	if fx:
		fx.cutoff_hz = _muffle_current_hz
		AudioServer.set_bus_effect_enabled(_music_bus_idx, _muffle_filter_idx, _paused_muffle or _muffle_current_hz < 18000.0)


func set_paused_muffle(paused: bool) -> void:
	_paused_muffle = paused
	if paused:
		silence_car_loops()


func start_car_loops() -> void:
	if engine_player and not engine_player.playing:
		engine_player.play()
	if drift_player and not drift_player.playing:
		drift_player.play()


func silence_car_loops() -> void:
	_engine_target_db = -60.0
	_drift_target_db = -60.0


func update_car_audio(rpm: float, drift_intensity: float, on_limiter: bool, active: bool) -> void:
	if not active:
		silence_car_loops()
		return
	start_car_loops()
	var r: float = clampf(rpm, 0.08, 1.05)
	var limiter_flutter: float = (sin(Time.get_ticks_msec() * 0.065) * 0.08) if on_limiter else 0.0
	_engine_target_pitch = 0.56 + r * 1.48 + limiter_flutter
	_engine_target_db = lerpf(-30.0, -18.5, clampf(r, 0.0, 1.0))

	var d: float = clampf(drift_intensity, 0.0, 1.0)
	if d > 0.06:
		_drift_target_db = lerpf(-36.0, -21.0, d)
		_drift_target_pitch = 0.88 + d * 0.42
	else:
		_drift_target_db = -60.0


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if not _sfx_bank.has(sfx_name) or _sfx_players.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = _sfx_bank[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_audio_settings()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_volumes()
	_save_audio_settings()


func toggle_mute() -> void:
	is_muted = not is_muted
	_apply_volumes()
	_save_audio_settings()


func _apply_volumes() -> void:
	if _music_bus_idx != -1:
		AudioServer.set_bus_mute(_music_bus_idx, is_muted or music_volume <= 0.005)
		var db: float = linear_to_db(maxf(music_volume, 0.001))
		AudioServer.set_bus_volume_db(_music_bus_idx, db)
	if _sfx_bus_idx != -1:
		AudioServer.set_bus_mute(_sfx_bus_idx, is_muted or sfx_volume <= 0.005)
		var sdb: float = linear_to_db(maxf(sfx_volume, 0.001)) - 3.5
		AudioServer.set_bus_volume_db(_sfx_bus_idx, sdb)


func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = float(cfg.get_value("audio", "music_volume", 0.85))
		sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.8))
		is_muted = bool(cfg.get_value("audio", "muted", false))


func _save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "muted", is_muted)
	cfg.save(SETTINGS_PATH)


# ---------------------------------------------------------------------------
# Procedural SFX synthesizer (16-bit mono PCM AudioStreamWAV)
# ---------------------------------------------------------------------------

func _build_sfx_bank() -> void:
	_sfx_bank["countdown_beep"] = _make_tone_sweep(520.0, 520.0, 0.16, 0.35, "tri", 0.008, 0.12)
	_sfx_bank["countdown_go"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.42, 0.38)
	_sfx_bank["mini_turbo_1"] = _make_tone_sweep(420.0, 760.0, 0.22, 0.32, "saw", 0.01, 0.16)
	_sfx_bank["mini_turbo_2"] = _make_tone_sweep(520.0, 1040.0, 0.28, 0.35, "saw", 0.01, 0.2)
	_sfx_bank["mini_turbo_3"] = _make_chord([659.25, 987.77, 1318.5], 0.36, 0.38)
	_sfx_bank["shift_up"] = _make_noise_whoosh(0.11, 0.34, 0.25, 0.65)
	_sfx_bank["shift_perfect"] = _make_tone_sweep(560.0, 1280.0, 0.16, 0.32, "tri", 0.005, 0.11)
	_sfx_bank["shift_down"] = _make_tone_sweep(520.0, 290.0, 0.12, 0.28, "saw", 0.006, 0.08)
	_sfx_bank["flip_boost"] = _make_arp([523.25, 659.25, 783.99, 1046.5], 0.04, 0.34)
	_sfx_bank["boost_pad"] = _make_tone_sweep(280.0, 1400.0, 0.26, 0.36, "sq", 0.006, 0.16)
	_sfx_bank["wall_hit"] = _make_impact(0.18, 0.48)
	_sfx_bank["lap_chime"] = _make_arp([587.33, 739.99, 880.0, 1174.66], 0.065, 0.32)
	_sfx_bank["final_lap"] = _make_arp([659.25, 830.61, 987.77, 1318.5], 0.07, 0.35)
	_sfx_bank["finish_win"] = _make_arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.08, 0.36)
	_sfx_bank["finish_lose"] = _make_arp([440.0, 392.0, 349.23, 293.66], 0.11, 0.3)
	_sfx_bank["ui_hover"] = _make_tone_sweep(880.0, 1080.0, 0.045, 0.16, "sine", 0.004, 0.03)
	_sfx_bank["ui_click"] = _make_tone_sweep(620.0, 1240.0, 0.08, 0.24, "tri", 0.005, 0.06)

	_sfx_bank["engine_loop"] = _make_engine_loop(0.5)
	_sfx_bank["drift_loop"] = _make_drift_loop(0.8)


func _pack_pcm(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _osc(phase: float, kind: String) -> float:
	var p: float = phase - floorf(phase)
	match kind:
		"saw":
			return 2.0 * p - 1.0
		"tri":
			return 4.0 * absf(p - 0.5) - 1.0
		"sq":
			return 1.0 if p < 0.5 else -1.0
		_:
			return sin(p * TAU)


func _make_tone_sweep(f0: float, f1: float, dur: float, amp: float, kind: String, atk: float, rel: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var sec: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(f0, f1, t)
		phase += freq / float(SAMPLE_RATE)
		var env: float = 1.0
		if sec < atk:
			env = sec / maxf(atk, 0.0001)
		elif dur - sec < rel:
			env = (dur - sec) / maxf(rel, 0.0001)
		env = clampf(env, 0.0, 1.0)
		buf[i] = _osc(phase, kind) * env * amp
	return _pack_pcm(buf, false)


func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phases := PackedFloat32Array()
	phases.resize(freqs.size())
	var inv_c: float = 1.0 / float(max(freqs.size(), 1))
	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var env: float = clampf(sec / 0.012, 0.0, 1.0) * pow(1.0 - float(i) / float(n), 1.6)
		var s: float = 0.0
		for j in range(freqs.size()):
			phases[j] += float(freqs[j]) / float(SAMPLE_RATE)
			s += sin(phases[j] * TAU) * 0.65 + _osc(phases[j], "tri") * 0.35
		buf[i] = s * inv_c * env * amp
	return _pack_pcm(buf, false)


func _make_arp(notes: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var total_dur: float = step_dur * float(notes.size()) + 0.24
	var n: int = int(SAMPLE_RATE * total_dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for j in range(notes.size()):
		var start_i: int = int(j * step_dur * SAMPLE_RATE)
		var len_i: int = int(0.30 * SAMPLE_RATE)
		var freq: float = float(notes[j])
		var phase: float = 0.0
		for k in range(len_i):
			var idx: int = start_i + k
			if idx >= n:
				break
			var sec: float = float(k) / float(SAMPLE_RATE)
			phase += freq / float(SAMPLE_RATE)
			var env: float = clampf(sec / 0.008, 0.0, 1.0) * exp(-sec * 7.5)
			buf[idx] += (sin(phase * TAU) * 0.7 + _osc(phase, "tri") * 0.3) * env * amp * 0.85
	return _pack_pcm(buf, false)


func _make_noise_whoosh(dur: float, amp: float, lp_start: float, lp_end: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var alpha: float = lerpf(lp_start, lp_end, t)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, alpha)
		phase += lerpf(160.0, 520.0, t) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * pow(1.0 - t * 0.5, 0.8)
		buf[i] = (lp * 0.75 + sin(phase * TAU) * 0.25) * env * amp
	return _pack_pcm(buf, false)


func _make_impact(dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var lp: float = 0.0
	var phase: float = 0.0
	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var t: float = float(i) / float(n)
		var env: float = exp(-sec * 22.0)
		phase += lerpf(150.0, 48.0, t) / float(SAMPLE_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.25)
		buf[i] = (sin(phase * TAU) * 0.6 + lp * 0.55) * env * amp
	return _pack_pcm(buf, false)


func _make_engine_loop(dur: float) -> AudioStreamWAV:
	# Seamless integer-cycle synth turbine hum (warm, clean, non-fatiguing over BGM).
	var base_freq: float = 64.0
	var cycles: int = int(round(dur * base_freq))
	var n: int = int(round(float(cycles) / base_freq * float(SAMPLE_RATE)))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var p: float = float(i) * float(cycles) / float(n)
		var raw: float = (
			_osc(p, "saw") * 0.35
			+ _osc(p * 2.0, "tri") * 0.35
			+ sin(p * TAU * 0.5) * 0.22
			+ sin(p * TAU * 3.0) * 0.08
		)
		lp = lerpf(lp, raw, 0.22)
		buf[i] = lp * 0.34
	return _pack_pcm(buf, true)


func _make_drift_loop(dur: float) -> AudioStreamWAV:
	# Band-passed tire screech / wet asphalt hiss with seamless crossfade.
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var lp: float = 0.0
	var hp: float = 0.0
	var prev_in: float = 0.0
	for i in range(n):
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.34)
		hp = 0.86 * (hp + lp - prev_in)
		prev_in = lp
		var mod: float = 0.82 + 0.18 * sin(float(i) / float(n) * TAU * 6.0)
		buf[i] = clampf(hp * 1.45 * mod * 0.32, -0.9, 0.9)
	# Crossfade tail into head for clickless loop.
	var xf: int = 800
	for i in range(xf):
		var t: float = float(i) / float(xf)
		buf[i] = lerpf(buf[n - xf + i], buf[i], t)
	return _pack_pcm(buf, true)


func _make_nitro_loop(dur: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp: float = 0.0
	var base_cycles: float = roundf(dur * 110.0)
	for i in range(n):
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.28)
		var p: float = float(i) * base_cycles / float(n)
		buf[i] = (lp * 0.52 + _osc(p, "saw") * 0.14 + sin(p * TAU * 2.0) * 0.12) * 0.38
	var xf: int = 800
	for i in range(xf):
		var t: float = float(i) / float(xf)
		buf[i] = lerpf(buf[n - xf + i], buf[i], t)
	return _pack_pcm(buf, true)
