class_name RaceCar
extends Node2D
## Side-profile sculpted neon supercar (5 distinct models!) with 6-speed manual
## sequential gearbox (W=Shift Up, S=Shift Down), A/D move left/right,
## smooth slope physics, boost strips, mid-air Neon Backflips, and smart AI shifting.

signal boost_triggered(car: RaceCar, tier: int, label: String, color: Color)
signal hard_landing(car: RaceCar, intensity: float)
signal sector_crossed(car: RaceCar, sector_idx: int)
signal finished_race(car: RaceCar)
signal gear_shifted(car: RaceCar, new_gear: int, quality: int) # quality: -1=down, 0=normal, 1=perfect!

const CAR_SCALE: float = 1.38
const RIDE_HEIGHT: float = 27.0 # Scaled cleanly with CAR_SCALE!
const GRAVITY: float = 1380.0
const SPEED_DISPLAY_SCALE: float = 0.285
const MAX_TRAIL_POINTS: int = 28

const NUM_GEARS: int = 6

var racer_id: String = ""
var racer_name: String = "YOU"
var model_id: String = "lamborghini"
var model_name: String = "VORTEX SV"
var body_color: Color = Color(0.04, 0.12, 0.20, 1.0)
var trim_color: Color = Color(0.0, 0.96, 1.0, 1.0)
var accent_color: Color = Color(0.75, 1.0, 1.0, 1.0)
var is_player: bool = false
var is_ai: bool = false
var ai_skill: float = 1.0
var depth_lane: float = 0.0

# Model performance specs.
var model_top_speed: float = 1440.0
var model_accel_mult: float = 1.06
var model_aero_mult: float = 1.0
var model_flip_speed: float = 7.6
var gear_max_fracs: Array = [0.23, 0.38, 0.54, 0.70, 0.86, 1.00]

var track: TrackData
var track_renderer: TrackRenderer
var vfx: VFXManager
var trails_layer: Node2D

# Kinematics.
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var car_angle: float = 0.0
var ang_vel: float = 0.0
var grounded: bool = true
var wheel_spin: float = 0.0
var susp_offset: float = 0.0
var susp_vel: float = 0.0
var body_pitch_fx: float = 0.0

# Inputs.
var gas_input: float = 0.0
var brake_input: float = 0.0
var flip_input: bool = false

# 6-Speed Gearbox state!
var gear: int = 1                # 1..6
var rpm: float = 0.16            # 0.0..1.05
var on_limiter: bool = false
var shift_cooldown: float = 0.0
var shift_flash_timer: float = 0.0
var shift_flash_color: Color = Color(0.0, 0.96, 1.0)
var perfect_shifts: int = 0
var _shift_up_queued: bool = false
var _shift_down_queued: bool = false

# Boost & Stunt state (NO nitro — all speed comes from clean shifting, ramps, & boost strips!).
var boost_timer: float = 0.0
var boost_bonus: float = 0.0
var boost_pad_cd: float = 0.0
var air_time: float = 0.0
var air_rotation_accum: float = 0.0
var air_flips: int = 0
var total_flips: int = 0
var total_stunt_score: int = 0
var total_air_time: float = 0.0
var top_speed_kmh: float = 0.0
var current_sector: int = 1
var finished: bool = false
var finish_time: float = -1.0
var race_time: float = 0.0
var race_enabled: bool = false
var show_label: bool = false

# AI controls.
var ai_pace_mult: float = 1.0
var _ai_flip_plan: bool = false
var _ai_shift_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

# Visuals.
var _trail: Array[Vector2] = []
var _flash_timer: float = 0.0
var _exhaust_accum: float = 0.0
var _spark_accum: float = 0.0
var _was_on_pad: bool = false


func setup(profile: Dictionary, new_track: TrackData, new_renderer: TrackRenderer, new_vfx: VFXManager, new_trails: Node2D) -> void:
	racer_id = str(profile["id"])
	racer_name = str(profile["name"])
	var model: Dictionary = profile["model"]
	model_id = str(model["id"])
	model_name = str(model["name"])
	model_top_speed = float(model["top_speed"])
	model_accel_mult = float(model["accel_mult"])
	model_aero_mult = float(model["aero_mult"])
	model_flip_speed = float(model["flip_speed"])
	gear_max_fracs = model["gear_max_fracs"]

	body_color = profile["body_color"]
	trim_color = profile["trim_color"]
	accent_color = profile["accent_color"]
	is_player = bool(profile["is_player"])
	is_ai = not is_player
	ai_skill = float(profile["ai_skill"])
	depth_lane = float(profile["depth_lane"])
	track = new_track
	track_renderer = new_renderer
	vfx = new_vfx
	trails_layer = new_trails
	_rng.seed = racer_id.hash() + 2026
	z_index = 6 if is_player else int(5 + depth_lane * 0.1)


func reset_to_start(start_x: float) -> void:
	var gy: float = track.get_height_at(start_x)
	pos = Vector2(start_x, gy - RIDE_HEIGHT)
	vel = Vector2.ZERO
	car_angle = track.get_angle_at(start_x)
	ang_vel = 0.0
	grounded = true
	wheel_spin = 0.0
	susp_offset = 0.0
	susp_vel = 0.0
	body_pitch_fx = 0.0

	gas_input = 0.0
	brake_input = 0.0
	flip_input = false

	gear = 1
	rpm = 0.16
	on_limiter = false
	shift_cooldown = 0.0
	shift_flash_timer = 0.0
	perfect_shifts = 0
	_shift_up_queued = false
	_shift_down_queued = false

	boost_timer = 0.0
	boost_bonus = 0.0
	boost_pad_cd = 0.0
	air_time = 0.0
	air_rotation_accum = 0.0
	air_flips = 0
	total_flips = 0
	total_stunt_score = 0
	total_air_time = 0.0
	top_speed_kmh = 0.0
	current_sector = 1
	finished = false
	finish_time = -1.0
	race_time = 0.0
	_ai_flip_plan = false
	_ai_shift_timer = 0.0
	_trail.clear()
	_flash_timer = 0.0
	_was_on_pad = false

	global_position = pos + Vector2(0.0, depth_lane)
	rotation = car_angle
	queue_redraw()


func queue_shift_up() -> void:
	_shift_up_queued = true


func queue_shift_down() -> void:
	_shift_down_queued = true


func get_gear_max_speed(g: int) -> float:
	var idx: int = clampi(g - 1, 0, NUM_GEARS - 1)
	var base: float = model_top_speed * float(gear_max_fracs[idx])
	return base * (ai_skill * ai_pace_mult if is_ai else 1.0)


func get_gear_min_speed(g: int) -> float:
	if g <= 1:
		return 0.0
	return get_gear_max_speed(g - 1) * 0.56


func get_speed() -> float:
	return vel.length()


func get_speed_kmh() -> float:
	return maxf(0.0, vel.x) * SPEED_DISPLAY_SCALE if grounded else vel.length() * SPEED_DISPLAY_SCALE


func get_progress() -> float:
	return track.get_progress(pos.x) if track else 0.0


func wants_shift_up() -> bool:
	return gear < NUM_GEARS and rpm >= 0.82


func wants_shift_down() -> bool:
	return gear > 1 and rpm < 0.28 and vel.x > 40.0


func step_car(delta: float) -> void:
	if track == null:
		return
	var dt: float = minf(delta, 0.045)
	boost_pad_cd = maxf(0.0, boost_pad_cd - dt)
	shift_cooldown = maxf(0.0, shift_cooldown - dt)
	shift_flash_timer = maxf(0.0, shift_flash_timer - dt)
	_flash_timer = maxf(0.0, _flash_timer - dt)

	if race_enabled:
		race_time += dt
		if is_ai or finished:
			_compute_ai_input(dt)
		else:
			_read_player_input()
		_process_shifts()
		_integrate_physics(dt)
		_check_features()
	else:
		gas_input = 0.0
		brake_input = 0.0
		flip_input = false
		_shift_up_queued = false
		_shift_down_queued = false
		var rev_hold: float = Input.get_action_strength("steer_right") if (is_player and not is_ai) else 0.0
		rpm = lerpf(rpm, 0.16 + rev_hold * 0.58, clampf(dt * 8.0, 0.0, 1.0))

	# Spring-damper suspension bounce!
	var susp_force: float = -185.0 * susp_offset - 16.0 * susp_vel
	susp_vel += susp_force * dt
	susp_offset = clampf(susp_offset + susp_vel * dt, -11.0, 12.0)

	# Body squat under acceleration & nose dive under braking!
	var target_pitch: float = 0.0
	if grounded:
		target_pitch = -0.055 * gas_input * (1.0 if not on_limiter else 0.2) + 0.065 * brake_input
	body_pitch_fx = lerpf(body_pitch_fx, target_pitch, clampf(dt * 9.5, 0.0, 1.0))

	wheel_spin += (vel.x / 17.0) * dt
	top_speed_kmh = maxf(top_speed_kmh, get_speed_kmh())

	global_position = pos + Vector2(0.0, depth_lane + susp_offset * 0.45)
	rotation = car_angle + body_pitch_fx

	_update_trails_and_fx(dt)
	queue_redraw()


func _read_player_input() -> void:
	# D / Right moves right (gas), A / Left moves left (brake/reverse), Space flips in mid-air!
	gas_input = Input.get_action_strength("steer_right")
	brake_input = Input.get_action_strength("steer_left")
	flip_input = Input.is_action_pressed("drift") or (not grounded and brake_input > 0.25)


func _compute_ai_input(dt: float) -> void:
	gas_input = 1.0
	brake_input = 0.0

	# Smart AI sequential shifting!
	_ai_shift_timer -= dt
	if _ai_shift_timer <= 0.0:
		if gear < NUM_GEARS and rpm >= _rng.randf_range(0.86, 0.94):
			_shift_up_queued = true
			_ai_shift_timer = 0.24
		elif gear > 1 and rpm < 0.30 and grounded:
			_shift_down_queued = true
			_ai_shift_timer = 0.26

	# Stylish AI backflips on big jumps.
	if not grounded and air_time > 0.14:
		var ground_y: float = track.get_height_at(pos.x)
		var clearance: float = ground_y - pos.y
		if clearance > 155.0 and air_flips == 0 and vel.y < 140.0 and _rng.randf() < 0.8:
			_ai_flip_plan = true
		if _ai_flip_plan and clearance > 110.0:
			flip_input = true
		else:
			flip_input = false
			_ai_flip_plan = false
	else:
		flip_input = false
		_ai_flip_plan = false


func _process_shifts() -> void:
	if _shift_up_queued and shift_cooldown <= 0.0:
		_shift_up_queued = false
		if gear < NUM_GEARS:
			var prev_rpm: float = rpm
			gear += 1
			shift_cooldown = 0.10
			# Perfect shift window: 0.80 .. 0.98 RPM!
			var quality: int = 0
			if prev_rpm >= 0.80 and prev_rpm <= 0.985 and vel.x > 100.0:
				quality = 1
				perfect_shifts += 1
				total_stunt_score += 75
				grant_boost(135.0, 0.55)
				shift_flash_color = Color(1.0, 0.82, 0.18, 1.0)
				shift_flash_timer = 0.45
				if vfx:
					var back_p: Vector2 = global_position + Vector2.from_angle(rotation + PI) * (44.0 * CAR_SCALE)
					vfx.spawn_shockwave(back_p, Color(1.0, 0.82, 0.18, 1.0), 74.0, 0.26)
					vfx.spawn_spark_burst(back_p, Vector2.from_angle(rotation + PI), Color(1.0, 0.78, 0.18, 1.0), 8, 300.0)
					if is_player and not is_ai:
						vfx.spawn_popup(global_position + Vector2(0.0, -64.0), "PERFECT SHIFT! +75", Color(1.0, 0.84, 0.18, 1.0))
			else:
				shift_flash_color = trim_color
				shift_flash_timer = 0.22
			# Gentle suspension kick on every gear bang!
			susp_vel -= 32.0 if quality == 1 else 18.0
			if is_player and not is_ai:
				AudioManager.play_sfx("shift_perfect" if quality == 1 else "shift_up", -3.0, 1.0 + float(gear) * 0.04)
			gear_shifted.emit(self, gear, quality)
	else:
		_shift_up_queued = false

	if _shift_down_queued and shift_cooldown <= 0.0:
		_shift_down_queued = false
		if gear > 1:
			gear -= 1
			shift_cooldown = 0.10
			shift_flash_color = Color(1.0, 0.26, 0.66, 1.0)
			shift_flash_timer = 0.22
			susp_vel += 18.0
			if is_player and not is_ai:
				AudioManager.play_sfx("shift_down", -4.0, 1.0)
			gear_shifted.emit(self, gear, -1)
	else:
		_shift_down_queued = false


func _integrate_physics(dt: float) -> void:
	if boost_timer > 0.0:
		boost_timer = maxf(0.0, boost_timer - dt)
		if boost_timer <= 0.0:
			boost_bonus = 0.0

	var g_max: float = get_gear_max_speed(gear)
	var g_min: float = get_gear_min_speed(gear)
	var hard_cap: float = g_max + (boost_bonus if boost_timer > 0.0 else 0.0)

	# Gear torque curve: explosive in low gears, longer tall legs in higher gears!
	# Plus rewards staying inside the optimal RPM band and penalizes bogging down.
	var gear_torque_factors := [1.58, 1.24, 1.02, 0.86, 0.74, 0.64]
	var base_torque: float = 820.0 * model_accel_mult * float(gear_torque_factors[gear - 1])

	if grounded:
		var slope_ang: float = track.get_angle_at(pos.x)
		var tangent := Vector2.from_angle(slope_ang)
		var spd: float = vel.dot(tangent)

		# Calculate engine RPM from current speed inside active gear band.
		var raw_rpm: float = 0.14
		if spd >= 0.0:
			raw_rpm = 0.15 + clampf((spd - g_min * 0.45) / maxf(g_max - g_min * 0.45, 80.0), 0.0, 0.90)
		rpm = lerpf(rpm, raw_rpm, clampf(dt * 14.0, 0.0, 1.0))

		# Torque efficiency: sweet spot 0.42..0.94; bogged if in too high a gear uphill!
		var eff: float = 1.0
		if rpm < 0.28 and gear >= 3:
			eff = 0.48
		elif rpm < 0.40 and gear >= 2:
			eff = 0.76
		elif rpm >= 0.72 and rpm <= 0.94:
			eff = 1.12

		on_limiter = (spd >= hard_cap - 12.0 and gas_input > 0.1)

		if gas_input > 0.0:
			if not on_limiter:
				var boost_a: float = 1.38 if boost_timer > 0.0 else 1.0
				spd += gas_input * base_torque * eff * boost_a * dt
			else:
				# Rev-limiter bounce nudges you to press W to shift up!
				spd = minf(spd, hard_cap)
				rpm = 0.985 + sin(Time.get_ticks_msec() * 0.09) * 0.03
		if brake_input > 0.0:
			spd -= brake_input * 1180.0 * dt

		# Real slope gravity: downhills rocket past normal speed, steep uphills reward downshifting!
		spd += sin(slope_ang) * GRAVITY * 0.50 * dt

		# Aerodynamic drag (kicks gently harder near top speed, better for high-aero cars).
		var drag: float = (0.14 / model_aero_mult) if gas_input > 0.05 else 0.76
		spd *= maxf(0.0, 1.0 - drag * dt)
		# Gentle engine-braking cap when over gear max (allows downhill overrun + shift-boost overrun!).
		if spd > hard_cap + 120.0:
			spd = lerpf(spd, hard_cap + 120.0, clampf(dt * 3.5, 0.0, 1.0))
		spd = clampf(spd, -240.0, hard_cap + 180.0)

		var next_x: float = pos.x + tangent.x * spd * dt
		var next_slope: float = track.get_angle_at(next_x)
		var crest_drop: float = next_slope - slope_ang
		var launch_vel := tangent * spd

		var required_vy_drop: float = crest_drop * maxf(spd, 0.0)
		if spd > 480.0 and crest_drop > 0.015 and required_vy_drop > 12.0:
			grounded = false
			vel = launch_vel
			vel.y -= minf(crest_drop * spd * 1.15, 310.0)
			air_time = 0.0
			air_rotation_accum = 0.0
			air_flips = 0
		else:
			vel = launch_vel
			pos.x = clampf(next_x, 120.0, track.finish_x + 2400.0)
			pos.y = track.get_height_at(pos.x) - RIDE_HEIGHT
			car_angle = lerp_angle(car_angle, slope_ang, clampf(dt * 16.0, 0.0, 1.0))
			ang_vel = 0.0
	else:
		# AIRBORNE PHYSICS!
		air_time += dt
		total_air_time += dt
		vel.y += GRAVITY * dt
		on_limiter = false
		if gas_input > 0.2:
			rpm = lerpf(rpm, 0.92, clampf(dt * 5.0, 0.0, 1.0))
		else:
			rpm = lerpf(rpm, 0.35, clampf(dt * 3.0, 0.0, 1.0))

		if flip_input:
			ang_vel = lerpf(ang_vel, -model_flip_speed, clampf(dt * 11.5, 0.0, 1.0))
		else:
			var land_ang: float = track.get_angle_at(pos.x + vel.x * 0.14)
			var ang_err: float = wrapf(land_ang - car_angle, -PI, PI)
			ang_vel = lerpf(ang_vel, clampf(ang_err * 10.5, -6.8, 6.8), clampf(dt * 9.5, 0.0, 1.0))

		var d_ang: float = ang_vel * dt
		car_angle += d_ang
		if d_ang < 0.0:
			air_rotation_accum += -d_ang
		var flips_now: int = int(floor((air_rotation_accum + 0.55) / TAU))
		if flips_now > air_flips:
			air_flips = flips_now
			if vfx:
				vfx.spawn_shockwave(global_position, Color(1.0, 0.80, 0.16, 1.0), 96.0, 0.30)
				if is_player and not is_ai:
					vfx.spawn_popup(global_position + Vector2(0.0, -66.0), "BACKFLIP ×%d!" % air_flips, Color(1.0, 0.82, 0.18, 1.0))
					AudioManager.play_sfx("mini_turbo_2", -3.0, 0.95 + float(air_flips) * 0.12)

		pos += vel * dt
		pos.x = clampf(pos.x, 120.0, track.finish_x + 2400.0)
		var ground_y: float = track.get_height_at(pos.x)
		if pos.y >= ground_y - RIDE_HEIGHT:
			_handle_landing(ground_y)


func _handle_landing(ground_y: float) -> void:
	pos.y = ground_y - RIDE_HEIGHT
	var slope_ang: float = track.get_angle_at(pos.x)
	var tangent := Vector2.from_angle(slope_ang)
	var impact_vy: float = maxf(0.0, vel.y)
	var ang_err: float = absf(wrapf(car_angle - slope_ang, -PI, PI))

	var along_spd: float = maxf(vel.dot(tangent), vel.x * 0.85)
	grounded = true
	susp_vel = clampf(impact_vy * 0.17, 45.0, 190.0)

	var did_clean_land: bool = (ang_err < 0.65)
	var intensity: float = clampf(impact_vy / 720.0, 0.2, 1.0)

	if air_flips > 0 and did_clean_land:
		var pts: int = air_flips * 250 + (150 if air_time > 1.0 else 0)
		total_flips += air_flips
		total_stunt_score += pts
		grant_boost(255.0 + float(air_flips) * 60.0, 0.95 + float(air_flips) * 0.25)
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, Color(1.0, 0.80, 0.16, 1.0))
		if vfx:
			vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(0.0, -1.0), Color(1.0, 0.80, 0.16, 1.0), 16, 320.0)
			vfx.spawn_shockwave(Vector2(pos.x, ground_y), Color(1.0, 0.80, 0.16, 1.0), 130.0, 0.36)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -68.0), "PERFECT! +%d" % pts, Color(1.0, 0.84, 0.18, 1.0))
				AudioManager.play_sfx("mini_turbo_3", -2.0, 1.0)
		boost_triggered.emit(self, 3, "PERFECT LANDING!", Color(1.0, 0.84, 0.18, 1.0))
	elif not did_clean_land and ang_err > 1.45:
		along_spd *= 0.68
		_flash_timer = 0.22
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, Color(1.0, 0.25, 0.35, 1.0))
		if vfx:
			vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(-0.4, -1.0), Color(1.0, 0.45, 0.2, 1.0), 14, 290.0)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -64.0), "ROUGH LAND", Color(1.0, 0.35, 0.45, 1.0))
	elif slope_ang > 0.18 and air_time > 0.42:
		total_stunt_score += 100
		grant_boost(165.0, 0.65)
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, trim_color)
		if vfx:
			vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(-0.2, -1.0), trim_color, 10, 260.0)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -62.0), "CLEAN SLOPE +100", trim_color)
				AudioManager.play_sfx("mini_turbo_1", -3.0, 1.0)
	elif air_time > 0.35:
		if vfx:
			vfx.spawn_spark_burst(Vector2(pos.x, ground_y), Vector2(-0.5, -0.8), trim_color, 6, 200.0)

	vel = tangent * along_spd
	car_angle = slope_ang
	ang_vel = 0.0
	if air_time > 0.22:
		hard_landing.emit(self, intensity)
	air_time = 0.0
	air_rotation_accum = 0.0
	air_flips = 0


func grant_boost(bonus: float, duration: float) -> void:
	boost_bonus = maxf(boost_bonus, bonus)
	boost_timer = maxf(boost_timer, duration)
	var boost_dir := Vector2.from_angle(car_angle)
	vel += boost_dir * 85.0


func _check_features() -> void:
	var on_pad: bool = grounded and track.is_on_boost_pad(pos.x)
	if on_pad and not _was_on_pad and boost_pad_cd <= 0.0:
		boost_pad_cd = 0.45
		grant_boost(320.0, 1.15)
		if track_renderer:
			track_renderer.trigger_road_flash(pos.x, track.accent_color)
		if vfx:
			vfx.spawn_shockwave(global_position, Color(0.15, 1.0, 0.9), 120.0, 0.32)
			if is_player and not is_ai:
				vfx.spawn_popup(global_position + Vector2(0.0, -64.0), "TURBO STRIP!", Color(0.15, 1.0, 0.9))
				AudioManager.play_sfx("boost_pad", -2.5, 1.0)
		boost_triggered.emit(self, 2, "TURBO STRIP!", Color(0.15, 1.0, 0.9))
	_was_on_pad = on_pad

	var prog: float = get_progress()
	if prog >= 0.333 and current_sector == 1:
		current_sector = 2
		sector_crossed.emit(self, 2)
	elif prog >= 0.666 and current_sector == 2:
		current_sector = 3
		sector_crossed.emit(self, 3)

	if not finished and pos.x >= track.finish_x:
		finished = true
		finish_time = race_time
		finished_race.emit(self)


func _update_trails_and_fx(dt: float) -> void:
	var rear_pt: Vector2 = global_position + Vector2.from_angle(rotation + PI) * (45.0 * CAR_SCALE) + Vector2(0.0, -6.0)
	_trail.append(rear_pt)
	while _trail.size() > MAX_TRAIL_POINTS:
		_trail.pop_front()

	if vfx and boost_timer > 0.0:
		_exhaust_accum += dt
		if _exhaust_accum >= 0.024:
			_exhaust_accum = 0.0
			vfx.spawn_exhaust(rear_pt, Vector2.from_angle(rotation + PI), Color(1.0, 0.78, 0.16, 1.0), 2, 370.0)

	if vfx and grounded and boost_timer > 0.0 and absf(vel.x) > 350.0:
		_spark_accum += dt
		if _spark_accum >= 0.08:
			_spark_accum = 0.0
			var wp: Vector2 = global_position + Vector2.from_angle(rotation + PI) * (34.0 * CAR_SCALE) + Vector2(0.0, 18.0)
			vfx.spawn_spark_burst(wp, Vector2.from_angle(rotation + PI + 0.25), trim_color, 1, 220.0)

	if trails_layer:
		trails_layer.queue_redraw()


func draw_world_trails(target: CanvasItem) -> void:
	var count: int = _trail.size()
	if count < 2:
		return
	var boost_mult: float = 1.75 if boost_timer > 0.0 else 1.0
	var tc: Color = Color(1.0, 0.80, 0.14) if (air_flips > 0 or boost_timer > 0.0) else trim_color
	for i in range(1, count):
		var frac: float = float(i) / float(count)
		var alpha: float = frac * frac * 0.58 * (1.2 if boost_mult > 1.2 else 1.0)
		var col := Color(tc.r * 1.55 * boost_mult, tc.g * 1.55 * boost_mult, tc.b * 1.55 * boost_mult, minf(alpha, 0.92))
		target.draw_line(_trail[i - 1], _trail[i], col, 2.4 + frac * 6.0)


func _draw() -> void:
	var active_trim: Color = shift_flash_color if shift_flash_timer > 0.0 else (Color(1.0, 0.80, 0.14) if (not grounded and air_flips > 0) else trim_color)
	var bc: Color = body_color.lerp(Color(1.0, 1.0, 1.0), 0.35 if _flash_timer > 0.0 else 0.0)

	var exhaust_len: float = 0.0
	var exhaust_col: Color = trim_color
	if gas_input > 0.1:
		exhaust_len = 14.0 + rpm * 20.0
		if boost_timer > 0.0:
			exhaust_len = 46.0 + sin(Time.get_ticks_msec() * 0.08) * 12.0
			exhaust_col = Color(1.0, 0.78, 0.18, 1.0)
		elif shift_flash_timer > 0.0:
			exhaust_len = 36.0
			exhaust_col = shift_flash_color

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(CAR_SCALE, CAR_SCALE))
	CarModels.draw_supercar(
		self,
		model_id,
		bc,
		active_trim,
		accent_color,
		wheel_spin,
		susp_offset * 0.42,
		brake_input > 0.1,
		gas_input > 0.1,
		exhaust_len,
		exhaust_col,
		0.20,
		1.0,
		grounded
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Upright crisp rival marker tag.
	if show_label and not is_player:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
		var font: Font = ThemeDB.fallback_font
		var sz: Vector2 = font.get_string_size(racer_name, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)
		var tp := Vector2(-sz.x * 0.5, -62.0)
		draw_string(font, tp + Vector2(1, 1), racer_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.8))
		draw_string(font, tp, racer_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(minf(trim_color.r, 1.0), minf(trim_color.g, 1.0), minf(trim_color.b, 1.0), 0.96))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
