class_name GameManager
extends Node2D
## Root gameplay coordinator for 8-bit sideways Grand Prix racing: manages
## 5 supercars, 6-speed gearbox shifting (W/S), A/D movement, flip speed boost,
## Grand Prix crowd/flags, live attract mode, countdown, and results.

enum State {
	MENU,
	COUNTDOWN,
	RACING,
	PAUSED,
	FINISHED,
}

var state: State = State.MENU
var selected_track_index: int = 0
var selected_car_index: int = 0
var game_mode: int = GameData.GameMode.RACE

var tracks_meta: Array[Dictionary] = []
var active_track: TrackData
var track_renderer: TrackRenderer
var trails_layer: Node2D
var vfx: VFXManager
var camera: RaceCamera
var hud: RaceHUD

var cars: Array[RaceCar] = []
var player_car: RaceCar
var _pre_pause_state: State = State.RACING

var _countdown_timer: float = 0.0
var _last_countdown_step: int = -1
var _race_elapsed: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	tracks_meta = GameData.get_tracks()
	selected_car_index = GameData.load_selected_car()

	camera = RaceCamera.new()
	camera.name = "RaceCamera"
	add_child(camera)

	track_renderer = TrackRenderer.new()
	track_renderer.name = "TrackRenderer"
	track_renderer.target_camera = camera
	add_child(track_renderer)

	trails_layer = Node2D.new()
	trails_layer.name = "TrailsLayer"
	trails_layer.z_index = 2
	add_child(trails_layer)

	vfx = VFXManager.new()
	vfx.name = "VFXManager"
	vfx.z_index = 8
	add_child(vfx)

	hud = RaceHUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.play_pressed.connect(start_race)
	hud.track_selected.connect(_on_track_selected)
	hud.car_selected.connect(_on_car_selected)
	hud.mode_selected.connect(_on_mode_selected)
	hud.resume_pressed.connect(_resume_from_pause)
	hud.restart_pressed.connect(start_race)
	hud.menu_pressed.connect(_return_to_menu)
	hud.next_track_pressed.connect(_next_track_and_race)
	hud.pause_toggled.connect(_toggle_pause)
	hud.mute_toggled.connect(func(): AudioManager.toggle_mute())
	hud.touch_shift_up.connect(func():
		if state == State.RACING and player_car and not player_car.is_ai:
			player_car.queue_shift_up()
	)
	hud.touch_shift_down.connect(func():
		if state == State.RACING and player_car and not player_car.is_ai:
			player_car.queue_shift_down()
	)

	_load_track(0, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute_toggle"):
		AudioManager.toggle_mute()
	elif event.is_action_pressed("pause"):
		if state == State.RACING or state == State.COUNTDOWN or state == State.PAUSED:
			_toggle_pause()
	elif event.is_action_pressed("restart"):
		if state == State.RACING or state == State.COUNTDOWN or state == State.FINISHED or state == State.PAUSED:
			start_race()
	elif state == State.RACING and player_car and not player_car.is_ai:
		if event.is_action_pressed("shift_up") and not event.is_echo():
			player_car.queue_shift_up()
		elif event.is_action_pressed("shift_down") and not event.is_echo():
			player_car.queue_shift_down()


func _on_track_selected(idx: int) -> void:
	selected_track_index = clampi(idx, 0, tracks_meta.size() - 1)
	_load_track(selected_track_index, true)


func _on_car_selected(idx: int) -> void:
	selected_car_index = idx
	GameData.save_selected_car(idx)
	_load_track(selected_track_index, true)


func _on_mode_selected(mode: int) -> void:
	game_mode = mode


func _next_track_and_race() -> void:
	selected_track_index = (selected_track_index + 1) % tracks_meta.size()
	hud.set_selected_track_index(selected_track_index)
	start_race()


func _load_track(idx: int, attract_mode: bool) -> void:
	active_track = TrackData.build_from_def(tracks_meta[idx])
	track_renderer.set_track(active_track)
	track_renderer.set_countdown_stage(0)
	vfx.clear()

	for c in cars:
		c.queue_free()
	cars.clear()
	player_car = null

	var profiles: Array[Dictionary] = GameData.get_racers(selected_car_index)
	var spawn_count: int = profiles.size() if (attract_mode or game_mode == GameData.GameMode.RACE) else 1

	for i in range(spawn_count):
		var profile: Dictionary = profiles[i]
		var car := RaceCar.new()
		car.name = "Car_" + str(profile["id"])
		car.setup(profile, active_track, track_renderer, vfx, trails_layer)
		car.boost_triggered.connect(_on_car_boost)
		car.hard_landing.connect(_on_car_landing)
		car.sector_crossed.connect(_on_car_sector)
		car.finished_race.connect(_on_car_finished)
		car.gear_shifted.connect(_on_car_shifted)
		add_child(car)

		var start_x: float = active_track.start_x - 42.0 - float(i) * 34.0
		if attract_mode:
			start_x = 460.0 + float(i) * 56.0
		car.reset_to_start(start_x)
		car.is_ai = attract_mode or (not car.is_player)
		car.race_enabled = attract_mode
		car.show_label = (not attract_mode and game_mode == GameData.GameMode.RACE)
		if attract_mode:
			car.gear = 3
			car.vel = Vector2(390.0 + float(i) * 18.0, 0.0)
		cars.append(car)
		if car.is_player:
			player_car = car

	camera.target = player_car
	camera.is_menu_view = attract_mode
	camera.snap_to_target()
	hud.configure_race_hud(active_track, player_car, cars, game_mode)
	if attract_mode:
		state = State.MENU
		hud.set_screen("menu")
		AudioManager.set_paused_muffle(false)
		AudioManager.silence_car_loops()


func start_race() -> void:
	get_tree().paused = false
	AudioManager.set_paused_muffle(false)
	_load_track(selected_track_index, false)
	state = State.COUNTDOWN
	_countdown_timer = 3.25
	_last_countdown_step = -1
	_race_elapsed = 0.0
	hud.set_screen("countdown")
	track_renderer.set_countdown_stage(0)
	AudioManager.start_bgm()


func _return_to_menu() -> void:
	get_tree().paused = false
	AudioManager.set_paused_muffle(false)
	AudioManager.silence_car_loops()
	_load_track(selected_track_index, true)


func _toggle_pause() -> void:
	if state == State.PAUSED:
		_resume_from_pause()
	elif state == State.RACING or state == State.COUNTDOWN:
		_pre_pause_state = state
		state = State.PAUSED
		get_tree().paused = true
		AudioManager.set_paused_muffle(true)
		hud.set_screen("pause")


func _resume_from_pause() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	AudioManager.set_paused_muffle(false)
	state = _pre_pause_state
	hud.set_screen("race" if state == State.RACING else "countdown")


func _physics_process(delta: float) -> void:
	if state == State.PAUSED:
		return

	if state == State.MENU and player_car:
		if player_car.pos.x >= active_track.finish_x - 950.0:
			_load_track(selected_track_index, true)
			return

	if state == State.COUNTDOWN:
		_countdown_timer -= delta
		var step: int = int(ceil(_countdown_timer))
		if step != _last_countdown_step:
			_last_countdown_step = step
			if step == 3:
				track_renderer.set_countdown_stage(1)
				hud.show_alert("3", Color(1.0, 0.22, 0.22), 0.85)
				AudioManager.play_sfx("countdown_beep", -2.0, 0.94)
			elif step == 2:
				track_renderer.set_countdown_stage(2)
				hud.show_alert("2", Color(1.0, 0.78, 0.14), 0.85)
				AudioManager.play_sfx("countdown_beep", -2.0, 1.0)
			elif step == 1:
				track_renderer.set_countdown_stage(3)
				hud.show_alert("1", Color(0.98, 0.98, 0.94), 0.85)
				AudioManager.play_sfx("countdown_beep", -1.5, 1.08)
		if _countdown_timer <= 0.0:
			state = State.RACING
			hud.set_screen("race")
			track_renderer.set_countdown_stage(4)
			hud.show_alert("GO!", Color(0.24, 0.90, 0.34), 0.9)
			AudioManager.play_sfx("countdown_go", -1.5, 1.0)
			for c in cars:
				c.race_enabled = true
			if camera:
				camera.add_shake(2.8)
	elif state == State.RACING:
		_race_elapsed += delta
		if _race_elapsed > 2.2:
			track_renderer.set_countdown_stage(0)

	if state == State.RACING and game_mode == GameData.GameMode.RACE and player_car:
		for c in cars:
			if c.is_ai and not c.finished:
				var gap_x: float = c.pos.x - player_car.pos.x
				c.ai_pace_mult = clampf(1.0 - (gap_x / 2400.0), 0.86, 1.12)
	else:
		for c in cars:
			c.ai_pace_mult = 1.0

	for c in cars:
		if c.is_player and hud.touch_controls:
			c.touch_left = hud.touch_controls.left_down
			c.touch_right = hud.touch_controls.right_down
			c.touch_flip = hud.touch_controls.flip_down
		else:
			c.touch_left = false
			c.touch_right = false
			c.touch_flip = false
		c.step_car(delta)

	if state == State.RACING and player_car and not player_car.finished:
		AudioManager.update_car_audio(player_car.rpm, 0.0, player_car.on_limiter, true)
	elif state == State.COUNTDOWN and player_car:
		AudioManager.update_car_audio(player_car.rpm, 0.0, false, true)
	else:
		AudioManager.silence_car_loops()

	if state == State.RACING or state == State.COUNTDOWN:
		var sorted: Array[RaceCar] = _get_sorted_racers()
		var rank: int = sorted.find(player_car) + 1
		hud.update_race_telemetry(rank, _race_elapsed, sorted, game_mode)


func _get_sorted_racers() -> Array[RaceCar]:
	var arr: Array[RaceCar] = cars.duplicate()
	arr.sort_custom(func(a: RaceCar, b: RaceCar) -> bool:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		if a.finished:
			return true
		if b.finished:
			return false
		return a.pos.x > b.pos.x
	)
	return arr


func _on_car_shifted(car: RaceCar, _new_gear: int, quality: int) -> void:
	if car.is_player and state == State.RACING:
		camera.add_shake(2.6 if quality == 1 else 1.2)


func _on_car_boost(car: RaceCar, tier: int, _label: String, _color: Color) -> void:
	if car.is_player and state == State.RACING:
		camera.add_shake(1.8 + float(tier) * 1.1)


func _on_car_landing(car: RaceCar, intensity: float) -> void:
	if car.is_player and state == State.RACING:
		camera.add_shake(intensity * 3.8)
		AudioManager.play_sfx("wall_hit", lerpf(-16.0, -7.0, intensity), randf_range(0.78, 0.92))


func _on_car_sector(car: RaceCar, sector_idx: int) -> void:
	if state != State.RACING or not car.is_player:
		return
	if sector_idx == 2:
		hud.show_alert("SECTOR 2", Color(0.98, 0.98, 0.94), 0.95)
		AudioManager.play_sfx("lap_chime", -3.0, 1.0)
	elif sector_idx == 3:
		hud.show_alert("FINAL SECTOR!", Color(1.0, 0.78, 0.14), 1.15)
		AudioManager.play_sfx("final_lap", -2.0, 1.0)


func _on_car_finished(car: RaceCar) -> void:
	if state != State.RACING or not car.is_player:
		return
	state = State.FINISHED
	var sorted: Array[RaceCar] = _get_sorted_racers()
	var rank: int = sorted.find(player_car) + 1
	var mode_key: String = "race" if game_mode == GameData.GameMode.RACE else "ta"
	var rec: Dictionary = GameData.save_record(
		active_track.id,
		mode_key,
		player_car.finish_time,
		player_car.total_stunt_score
	)
	player_car.is_ai = true
	AudioManager.silence_car_loops()
	AudioManager.play_sfx("finish_win" if rank == 1 else "finish_lose", -1.5, 1.0)
	hud.show_results(rank, player_car.finish_time, player_car.total_stunt_score, player_car.perfect_shifts, player_car.top_speed_kmh, sorted, game_mode, rec)
