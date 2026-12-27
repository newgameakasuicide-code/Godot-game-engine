class_name GameData
extends RefCounted
## Static definitions for sideways elevation circuits, 5 distinct iconic supercar
## silhouettes & gearboxes, racer liveries, and persistent records.

const RECORDS_PATH: String = "user://records.cfg"

enum GameMode {
	RACE,
	TIME_ATTACK,
}

# Five unmistakable side-profile supercar models with custom tuning & gear specs!
# Model IDs match CarRenderer custom vector silhouettes.
static func get_car_models() -> Array[Dictionary]:
	return [
		{
			"id": "lamborghini",
			"name": "VORTEX SV",
			"style_tag": "BULL WEDGE  ·  V12",
			"body_color": Color(0.04, 0.12, 0.20, 1.0),
			"trim_color": Color(0.0, 0.96, 1.0, 1.0),
			"accent_color": Color(0.75, 1.0, 1.0, 1.0),
			"top_speed": 1440.0,     # ~410 KM/H!
			"accel_mult": 1.06,
			"aero_mult": 1.00,
			"flip_speed": 7.6,
			"stat_spd": 0.92,
			"stat_acc": 0.88,
			"stat_aero": 0.82,
			# Normalized speed ceiling per gear (G1..G6) as fraction of top_speed.
			"gear_max_fracs": [0.23, 0.38, 0.54, 0.70, 0.86, 1.00],
		},
		{
			"id": "koenigsegg",
			"name": "AETHER RS",
			"style_tag": "HYPER AERO  ·  TT-V8",
			"body_color": Color(0.18, 0.04, 0.14, 1.0),
			"trim_color": Color(1.0, 0.16, 0.64, 1.0),
			"accent_color": Color(1.0, 0.78, 0.94, 1.0),
			"top_speed": 1520.0,     # ~433 KM/H highest top speed!
			"accel_mult": 0.99,
			"aero_mult": 1.12,
			"flip_speed": 7.4,
			"stat_spd": 1.00,
			"stat_acc": 0.80,
			"stat_aero": 0.98,
			"gear_max_fracs": [0.22, 0.37, 0.52, 0.68, 0.84, 1.00],
		},
		{
			"id": "porsche",
			"name": "KRONOS 911",
			"style_tag": "GT3 TRACK  ·  FLAT-6",
			"body_color": Color(0.18, 0.12, 0.03, 1.0),
			"trim_color": Color(1.0, 0.72, 0.08, 1.0),
			"accent_color": Color(1.0, 0.95, 0.72, 1.0),
			"top_speed": 1365.0,     # ~389 KM/H agile monster!
			"accel_mult": 1.18,
			"aero_mult": 1.08,
			"flip_speed": 8.4,
			"stat_spd": 0.78,
			"stat_acc": 1.00,
			"stat_aero": 0.94,
			"gear_max_fracs": [0.24, 0.40, 0.56, 0.72, 0.87, 1.00],
		},
		{
			"id": "ferrari",
			"name": "SCUDERIA F8",
			"style_tag": "ROSSO COUPE  ·  V8",
			"body_color": Color(0.22, 0.03, 0.06, 1.0),
			"trim_color": Color(1.0, 0.22, 0.28, 1.0),
			"accent_color": Color(1.0, 0.82, 0.62, 1.0),
			"top_speed": 1415.0,     # ~403 KM/H balanced icon!
			"accel_mult": 1.12,
			"aero_mult": 1.04,
			"flip_speed": 7.9,
			"stat_spd": 0.86,
			"stat_acc": 0.94,
			"stat_aero": 0.88,
			"gear_max_fracs": [0.23, 0.39, 0.55, 0.71, 0.86, 1.00],
		},
		{
			"id": "mclaren",
			"name": "VALKYR P1",
			"style_tag": "CARBON APEX  ·  HYBRID",
			"body_color": Color(0.11, 0.04, 0.22, 1.0),
			"trim_color": Color(0.70, 0.34, 1.0, 1.0),
			"accent_color": Color(0.88, 0.76, 1.0, 1.0),
			"top_speed": 1455.0,     # ~415 KM/H razor mid-range!
			"accel_mult": 1.09,
			"aero_mult": 1.10,
			"flip_speed": 8.0,
			"stat_spd": 0.94,
			"stat_acc": 0.90,
			"stat_aero": 0.96,
			"gear_max_fracs": [0.23, 0.38, 0.54, 0.70, 0.85, 1.00],
		},
	]


static func get_tracks() -> Array[Dictionary]:
	return [
		{
			"id": "neon_ridge",
			"name": "NEON RIDGE",
			"subtitle": "MIDNIGHT OVERPASS",
			"difficulty": 1,
			"length": 23500.0,
			"primary_color": Color(0.0, 0.96, 1.0, 1.0),
			"secondary_color": Color(1.0, 0.16, 0.62, 1.0),
			"accent_color": Color(1.0, 0.72, 0.08, 1.0),
			"sky_top": Color(0.006, 0.008, 0.028, 1.0),
			"sky_mid": Color(0.022, 0.010, 0.062, 1.0),
			"horizon_color": Color(0.28, 0.04, 0.24, 1.0),
			"sun_top": Color(1.0, 0.70, 0.15, 1.0),
			"sun_bottom": Color(1.0, 0.10, 0.56, 1.0),
			"profile_preset": "ridge",
			"target_gold_time": 26.5,
		},
		{
			"id": "cyber_canyon",
			"name": "CYBER CANYON",
			"subtitle": "ROLLER VIADUCT",
			"difficulty": 2,
			"length": 26500.0,
			"primary_color": Color(1.0, 0.18, 0.64, 1.0),
			"secondary_color": Color(0.58, 0.24, 1.0, 1.0),
			"accent_color": Color(0.0, 0.96, 1.0, 1.0),
			"sky_top": Color(0.010, 0.005, 0.032, 1.0),
			"sky_mid": Color(0.042, 0.008, 0.072, 1.0),
			"horizon_color": Color(0.32, 0.03, 0.28, 1.0),
			"sun_top": Color(1.0, 0.26, 0.72, 1.0),
			"sun_bottom": Color(0.52, 0.12, 1.0, 1.0),
			"profile_preset": "canyon",
			"target_gold_time": 30.5,
		},
		{
			"id": "hyper_skyline",
			"name": "HYPER SKYLINE",
			"subtitle": "ORBITAL HIGHWAY",
			"difficulty": 3,
			"length": 29500.0,
			"primary_color": Color(1.0, 0.68, 0.08, 1.0),
			"secondary_color": Color(0.0, 0.92, 1.0, 1.0),
			"accent_color": Color(1.0, 0.18, 0.56, 1.0),
			"sky_top": Color(0.005, 0.010, 0.026, 1.0),
			"sky_mid": Color(0.016, 0.022, 0.064, 1.0),
			"horizon_color": Color(0.30, 0.11, 0.04, 1.0),
			"sun_top": Color(1.0, 0.88, 0.30, 1.0),
			"sun_bottom": Color(1.0, 0.22, 0.38, 1.0),
			"profile_preset": "skyline",
			"target_gold_time": 34.0,
		},
	]


# Builds the 4-car race grid: Player gets their chosen supercar model,
# and the 3 rivals automatically pick 3 distinct OTHER supercar models!
static func get_racers(player_model_index: int = 0) -> Array[Dictionary]:
	var models: Array[Dictionary] = get_car_models()
	var p_idx: int = clampi(player_model_index, 0, models.size() - 1)
	var pm: Dictionary = models[p_idx]

	var rival_names := ["VEX", "SOL", "NYX"]
	var rival_skills := [0.985, 0.945, 0.905]
	var racers: Array[Dictionary] = [
		{
			"id": "player",
			"name": "YOU",
			"model": pm,
			"body_color": pm["body_color"],
			"trim_color": pm["trim_color"],
			"accent_color": pm["accent_color"],
			"ai_skill": 1.0,
			"is_player": true,
			"depth_lane": 0.0,
		},
	]

	var r_count: int = 0
	for i in range(models.size()):
		if i == p_idx:
			continue
		if r_count >= 3:
			break
		var rm: Dictionary = models[i]
		racers.append({
			"id": str(rival_names[r_count]).to_lower(),
			"name": rival_names[r_count],
			"model": rm,
			"body_color": rm["body_color"],
			"trim_color": rm["trim_color"],
			"accent_color": rm["accent_color"],
			"ai_skill": rival_skills[r_count],
			"is_player": false,
			"depth_lane": -6.0 * float(r_count + 1),
		})
		r_count += 1
	return racers


static func format_time(seconds: float) -> String:
	if seconds < 0.0 or is_inf(seconds):
		return "--:--.--"
	var total_cs: int = int(round(seconds * 100.0))
	@warning_ignore("integer_division")
	var mins: int = total_cs / 6000
	@warning_ignore("integer_division")
	var secs: int = (total_cs / 100) % 60
	var cs: int = total_cs % 100
	return "%02d:%02d.%02d" % [mins, secs, cs]


static func load_selected_car() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(RECORDS_PATH) == OK:
		return clampi(int(cfg.get_value("prefs", "car_model_idx", 0)), 0, get_car_models().size() - 1)
	return 0


static func save_selected_car(idx: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS_PATH)
	cfg.set_value("prefs", "car_model_idx", idx)
	cfg.save(RECORDS_PATH)


static func load_best_time(track_id: String, mode_key: String = "race") -> float:
	var cfg := ConfigFile.new()
	if cfg.load(RECORDS_PATH) == OK:
		return float(cfg.get_value("side_records", "best_%s_%s" % [mode_key, track_id], -1.0))
	return -1.0


static func load_best_stunt(track_id: String) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(RECORDS_PATH) == OK:
		return int(cfg.get_value("side_records", "best_stunt_" + track_id, 0))
	return 0


static func save_record(track_id: String, mode_key: String, finish_time: float, stunt_score: int) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS_PATH)
	var new_time: bool = false
	var new_stunt: bool = false
	var key_t: String = "best_%s_%s" % [mode_key, track_id]
	var prev_t: float = float(cfg.get_value("side_records", key_t, -1.0))
	if finish_time > 0.0 and (prev_t < 0.0 or finish_time < prev_t):
		cfg.set_value("side_records", key_t, finish_time)
		new_time = true
	var key_s: String = "best_stunt_" + track_id
	var prev_s: int = int(cfg.get_value("side_records", key_s, 0))
	if stunt_score > prev_s:
		cfg.set_value("side_records", key_s, stunt_score)
		new_stunt = true
	cfg.save(RECORDS_PATH)
	return {"new_time": new_time, "new_stunt": new_stunt}
