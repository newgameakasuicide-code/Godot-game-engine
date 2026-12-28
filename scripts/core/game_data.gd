class_name GameData
extends RefCounted
## Static definitions for 3 non-neon retro 8-bit circuits (starting with a
## sunny Grand Prix with animated crowd & waving flags), 5 supercar models,
## and persistent best-time/stunt records.

const RECORDS_PATH: String = "user://records.cfg"

enum GameMode {
	RACE,
	TIME_ATTACK,
}

# Five iconic supercars painted in authentic classic motorsport liveries!
static func get_car_models() -> Array[Dictionary]:
	return [
		{
			"id": "lamborghini",
			"name": "VORTEX SV",
			"style_tag": "BULL WEDGE  V12",
			"body_color": Color(0.95, 0.76, 0.10, 1.0),   # Giallo Orion Yellow
			"hi_color": Color(1.0, 0.94, 0.44, 1.0),
			"sh_color": Color(0.76, 0.48, 0.05, 1.0),
			"stripe_color": Color(0.14, 0.14, 0.18, 1.0),
			"trim_color": Color(0.95, 0.76, 0.10, 1.0),
			"rim_color": Color(0.84, 0.86, 0.92, 1.0),
			"accent_color": Color(1.0, 0.30, 0.16, 1.0),
			"top_speed": 775.0,     # ~415 KM/H
			"accel_mult": 1.06,
			"aero_mult": 1.00,
			"flip_speed": 7.6,
			"stat_spd": 0.92,
			"stat_acc": 0.88,
			"stat_aero": 0.82,
			"gear_max_fracs": [0.23, 0.38, 0.54, 0.70, 0.86, 1.00],
		},
		{
			"id": "koenigsegg",
			"name": "AETHER RS",
			"style_tag": "HYPER AERO  TT-V8",
			"body_color": Color(0.94, 0.96, 0.98, 1.0),   # Glacier Pearl White
			"hi_color": Color(1.0, 1.0, 1.0, 1.0),
			"sh_color": Color(0.70, 0.76, 0.84, 1.0),
			"stripe_color": Color(0.98, 0.36, 0.10, 1.0), # Signal Orange accent
			"trim_color": Color(0.98, 0.36, 0.10, 1.0),
			"rim_color": Color(0.24, 0.26, 0.32, 1.0),
			"accent_color": Color(0.98, 0.36, 0.10, 1.0),
			"top_speed": 815.0,     # ~436 KM/H highest top speed!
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
			"style_tag": "GT3 TRACK  FLAT-6",
			"body_color": Color(0.16, 0.48, 0.90, 1.0),   # Riviera Blue
			"hi_color": Color(0.42, 0.72, 1.0, 1.0),
			"sh_color": Color(0.08, 0.28, 0.62, 1.0),
			"stripe_color": Color(0.96, 0.97, 1.0, 1.0),
			"trim_color": Color(0.22, 0.58, 0.98, 1.0),
			"rim_color": Color(0.90, 0.90, 0.92, 1.0),
			"accent_color": Color(0.92, 0.18, 0.18, 1.0),
			"top_speed": 738.0,     # ~395 KM/H razor acceleration!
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
			"style_tag": "ROSSO COUPE  V8",
			"body_color": Color(0.88, 0.13, 0.16, 1.0),   # Rosso Corsa Red
			"hi_color": Color(1.0, 0.40, 0.34, 1.0),
			"sh_color": Color(0.58, 0.06, 0.10, 1.0),
			"stripe_color": Color(0.98, 0.84, 0.12, 1.0), # Scuderia yellow shield
			"trim_color": Color(0.92, 0.18, 0.20, 1.0),
			"rim_color": Color(0.86, 0.84, 0.78, 1.0),
			"accent_color": Color(0.98, 0.84, 0.12, 1.0),
			"top_speed": 762.0,     # ~408 KM/H classic icon!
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
			"style_tag": "CARBON APEX  V8",
			"body_color": Color(0.98, 0.48, 0.08, 1.0),   # Papaya Spark Orange
			"hi_color": Color(1.0, 0.76, 0.28, 1.0),
			"sh_color": Color(0.72, 0.25, 0.04, 1.0),
			"stripe_color": Color(0.18, 0.20, 0.26, 1.0),
			"trim_color": Color(0.98, 0.48, 0.08, 1.0),
			"rim_color": Color(0.78, 0.82, 0.88, 1.0),
			"accent_color": Color(0.24, 0.76, 0.98, 1.0),
			"top_speed": 786.0,     # ~420 KM/H!
			"accel_mult": 1.09,
			"aero_mult": 1.10,
			"flip_speed": 8.0,
			"stat_spd": 0.94,
			"stat_acc": 0.90,
			"stat_aero": 0.96,
			"gear_max_fracs": [0.23, 0.38, 0.54, 0.70, 0.85, 1.00],
		},
		{
			"id": "aventador_svj",
			"name": "AVENTADOR SVJ",
			"style_tag": "ALA 2.0  V12",
			"body_color": Color(0.28, 0.82, 0.16, 1.0),   # Verde Mantis Acid Green
			"hi_color": Color(0.62, 0.98, 0.34, 1.0),
			"sh_color": Color(0.12, 0.44, 0.08, 1.0),
			"stripe_color": Color(0.94, 0.16, 0.16, 1.0), # Red ALA 2.0 aero pinstripe
			"trim_color": Color(0.32, 0.88, 0.18, 1.0),
			"rim_color": Color(0.86, 0.68, 0.24, 1.0),    # Classic Bronze/Gold rims
			"accent_color": Color(0.94, 0.16, 0.16, 1.0),
			"top_speed": 805.0,     # ~431 KM/H flagship track weapon!
			"accel_mult": 1.15,
			"aero_mult": 1.14,
			"flip_speed": 8.1,
			"stat_spd": 0.96,
			"stat_acc": 0.95,
			"stat_aero": 1.00,
			"gear_max_fracs": [0.23, 0.39, 0.55, 0.71, 0.86, 1.00],
		},
	]


static func get_tracks() -> Array[Dictionary]:
	return [
		{
			"id": "grand_prix",
			"name": "GRAND PRIX",
			"subtitle": "CHAMPIONSHIP CIRCUIT",
			"difficulty": 1,
			"length": 14800.0,
			"theme": "grand_prix",
			"sky_top": Color(0.20, 0.50, 0.88, 1.0),
			"sky_mid": Color(0.42, 0.72, 0.96, 1.0),
			"sky_low": Color(0.76, 0.90, 0.98, 1.0),
			"hill_far": Color(0.28, 0.58, 0.36, 1.0),
			"hill_near": Color(0.20, 0.48, 0.26, 1.0),
			"grass_top": Color(0.32, 0.68, 0.26, 1.0),
			"kerb_a": Color(0.88, 0.16, 0.18, 1.0),
			"kerb_b": Color(0.96, 0.95, 0.92, 1.0),
			"asphalt": Color(0.24, 0.25, 0.30, 1.0),
			"asphalt_dark": Color(0.16, 0.17, 0.22, 1.0),
			"primary_color": Color(0.92, 0.22, 0.22, 1.0),
			"profile_preset": "gp",
		},
		{
			"id": "alpine_pass",
			"name": "ALPINE PASS",
			"subtitle": "MOUNTAIN SWITCHBACK",
			"difficulty": 2,
			"length": 16200.0,
			"theme": "alpine",
			"sky_top": Color(0.24, 0.44, 0.82, 1.0),
			"sky_mid": Color(0.50, 0.70, 0.92, 1.0),
			"sky_low": Color(0.86, 0.90, 0.96, 1.0),
			"hill_far": Color(0.38, 0.46, 0.58, 1.0),
			"hill_near": Color(0.20, 0.40, 0.28, 1.0),
			"grass_top": Color(0.24, 0.52, 0.28, 1.0),
			"kerb_a": Color(0.94, 0.56, 0.12, 1.0),
			"kerb_b": Color(0.95, 0.95, 0.95, 1.0),
			"asphalt": Color(0.25, 0.26, 0.31, 1.0),
			"asphalt_dark": Color(0.17, 0.18, 0.22, 1.0),
			"primary_color": Color(0.96, 0.62, 0.16, 1.0),
			"profile_preset": "alpine",
		},
		{
			"id": "sunset_coast",
			"name": "SUNSET COAST",
			"subtitle": "RIVIERA HIGHWAY",
			"difficulty": 3,
			"length": 17600.0,
			"theme": "coast",
			"sky_top": Color(0.26, 0.24, 0.52, 1.0),
			"sky_mid": Color(0.82, 0.42, 0.34, 1.0),
			"sky_low": Color(0.98, 0.76, 0.42, 1.0),
			"hill_far": Color(0.18, 0.44, 0.68, 1.0),
			"hill_near": Color(0.14, 0.36, 0.58, 1.0),
			"grass_top": Color(0.88, 0.74, 0.46, 1.0),
			"kerb_a": Color(0.96, 0.78, 0.14, 1.0),
			"kerb_b": Color(0.98, 0.96, 0.90, 1.0),
			"asphalt": Color(0.26, 0.23, 0.28, 1.0),
			"asphalt_dark": Color(0.18, 0.16, 0.20, 1.0),
			"primary_color": Color(0.98, 0.58, 0.18, 1.0),
			"profile_preset": "coast",
		},
	]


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
			"trim_color": pm["trim_color"],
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
			"trim_color": rm["trim_color"],
			"ai_skill": rival_skills[r_count],
			"is_player": false,
			"depth_lane": 0.0,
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
		return float(cfg.get_value("retro_records", "best_%s_%s" % [mode_key, track_id], -1.0))
	return -1.0


static func save_record(track_id: String, mode_key: String, finish_time: float, stunt_score: int) -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(RECORDS_PATH)
	var new_time: bool = false
	var new_stunt: bool = false
	var key_t: String = "best_%s_%s" % [mode_key, track_id]
	var prev_t: float = float(cfg.get_value("retro_records", key_t, -1.0))
	if finish_time > 0.0 and (prev_t < 0.0 or finish_time < prev_t):
		cfg.set_value("retro_records", key_t, finish_time)
		new_time = true
	var key_s: String = "best_stunt_" + track_id
	var prev_s: int = int(cfg.get_value("retro_records", key_s, 0))
	if stunt_score > prev_s:
		cfg.set_value("retro_records", key_s, stunt_score)
		new_stunt = true
	cfg.save(RECORDS_PATH)
	return {"new_time": new_time, "new_stunt": new_stunt}
