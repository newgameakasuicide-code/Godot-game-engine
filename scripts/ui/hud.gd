class_name RaceHUD
extends CanvasLayer
## Glassmorphic neon UI for sideways supercar racing: live title screen with
## interactive 5-supercar garage showcase, elevation track cards, 6-speed manual
## gearbox tachometer HUD, pause overlay with volume sliders, and results.

signal play_pressed()
signal track_selected(index: int)
signal car_selected(index: int)
signal mode_selected(mode: int)
signal resume_pressed()
signal restart_pressed()
signal menu_pressed()
signal next_track_pressed()
signal pause_toggled()
signal mute_toggled()

var _rain_rect: ColorRect
var _rain_mat: ShaderMaterial

var _menu_root: Control
var _race_root: Control
var _pause_root: Control
var _results_root: Control

# Menu refs.
var _car_preview: CarPreviewDraw
var _car_name_lbl: Label
var _car_tag_lbl: Label
var _car_stat_spd: ProgressBar
var _car_stat_acc: ProgressBar
var _car_stat_aero: ProgressBar
var _car_counter_lbl: Label
var _car_card_panel: PanelContainer
var _track_cards: Array[Button] = []
var _track_previews: Array[MinimapDraw] = []
var _mode_race_btn: Button
var _mode_ta_btn: Button
var _eq_canvas: Control
var _play_btn: Button
var _menu_mute_btn: Button

# Race HUD refs.
var _rank_lbl: Label
var _sector_lbl: Label
var _best_lbl: Label
var _timer_lbl: Label
var _stunt_lbl: Label
var _alert_lbl: Label
var _alert_timer: float = 0.0
var _standings_box: VBoxContainer
var _standing_rows: Array[PanelContainer] = []
var _minimap: MinimapDraw
var _gauge_canvas: Control
var _race_mute_btn: Button
var _hud_player_car: RaceCar

# Pause refs.
var _music_slider: HSlider
var _sfx_slider: HSlider

# Results refs.
var _res_title_lbl: Label
var _res_record_lbl: Label
var _res_time_val: Label
var _res_stunt_val: Label
var _res_shifts_val: Label
var _res_speed_val: Label
var _res_standings_box: VBoxContainer

var _models_meta: Array[Dictionary] = []
var _selected_car_idx: int = 0
var _selected_track_idx: int = 0
var _selected_mode: int = GameData.GameMode.RACE
var _tracks_meta: Array[Dictionary] = []
var _tracks_data: Array[TrackData] = []
var _time: float = 0.0
var _current_state: String = "menu"


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_models_meta = GameData.get_car_models()
	_selected_car_idx = GameData.load_selected_car()
	_tracks_meta = GameData.get_tracks()
	for meta in _tracks_meta:
		_tracks_data.append(TrackData.build_from_def(meta))
	_build_rain_overlay()
	_build_menu_ui()
	_build_race_ui()
	_build_pause_ui()
	_build_results_ui()
	set_screen("menu")
	_refresh_car_showcase()
	_refresh_track_selection()
	_refresh_mode_buttons()


func _make_style(bg: Color, border: Color, border_w: int = 1, radius: int = 10, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _make_button(text: String, accent: Color, font_size: int = 16, min_sz: Vector2 = Vector2(140, 44)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", Color(0.05, 0.08, 0.12, 1.0))
	b.add_theme_stylebox_override("normal", _make_style(Color(0.03, 0.05, 0.12, 0.78), Color(accent.r, accent.g, accent.b, 0.65), 2, 10, 14, 8))
	b.add_theme_stylebox_override("hover", _make_style(Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.92), Color(accent.r, accent.g, accent.b, 1.0), 2, 10, 14, 8))
	b.add_theme_stylebox_override("pressed", _make_style(Color(accent.r, accent.g, accent.b, 0.95), Color(1.0, 1.0, 1.0, 0.9), 2, 10, 14, 8))
	b.mouse_entered.connect(func(): AudioManager.play_sfx("ui_hover", -10.0, 1.0))
	return b


func _make_label(text: String, font_size: int = 16, col: Color = Color(0.94, 0.97, 1.0, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _make_stat_bar(parent: VBoxContainer, label_txt: String, col: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := _make_label(label_txt, 10, Color(0.76, 0.86, 0.96, 0.92))
	lbl.custom_minimum_size = Vector2(36, 0)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(118, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.12, 0.22, 0.88)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	parent.add_child(row)
	return bar


func _build_rain_overlay() -> void:
	_rain_rect = ColorRect.new()
	_rain_rect.name = "RainPostFX"
	_rain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = load("res://shaders/rain_overlay.gdshader")
	_rain_rect.material = _rain_mat
	add_child(_rain_rect)


func _build_menu_ui() -> void:
	_menu_root = Control.new()
	_menu_root.name = "MenuRoot"
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_root)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.008, 0.010, 0.028, 0.44)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(scrim)

	_menu_mute_btn = _make_button("AUDIO: ON", Color(0.0, 0.92, 1.0), 12, Vector2(114, 32))
	_menu_mute_btn.anchor_left = 1.0
	_menu_mute_btn.anchor_right = 1.0
	_menu_mute_btn.offset_left = -140.0
	_menu_mute_btn.offset_right = -24.0
	_menu_mute_btn.offset_top = 18.0
	_menu_mute_btn.offset_bottom = 50.0
	_menu_mute_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		mute_toggled.emit()
	)
	_menu_root.add_child(_menu_mute_btn)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	# Title block.
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	vbox.add_child(title_box)

	var title_lbl := _make_label("ANHEDONIA", 58, Color(0.94, 0.99, 1.0, 1.0))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.65, 0.95, 0.85))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	title_box.add_child(title_lbl)

	var sub_lbl := _make_label("MIDNIGHT  HIGHWAY  ·  6-SPEED MANUAL", 14, Color(1.0, 0.36, 0.72, 0.98))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(sub_lbl)

	_eq_canvas = Control.new()
	_eq_canvas.custom_minimum_size = Vector2(300, 18)
	_eq_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_eq_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_canvas.draw.connect(_draw_menu_eq)
	vbox.add_child(_eq_canvas)

	# Interactive 5-Supercar Garage Showcase!
	var garage_row := HBoxContainer.new()
	garage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	garage_row.add_theme_constant_override("separation", 12)
	vbox.add_child(garage_row)

	var prev_btn := _make_button("◀", Color(0.0, 0.94, 1.0), 20, Vector2(46, 84))
	prev_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0, 0.95)
		_selected_car_idx = (_selected_car_idx - 1 + _models_meta.size()) % _models_meta.size()
		_refresh_car_showcase()
		car_selected.emit(_selected_car_idx)
	)
	garage_row.add_child(prev_btn)

	_car_card_panel = PanelContainer.new()
	_car_card_panel.custom_minimum_size = Vector2(544, 128)
	_car_card_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.035, 0.095, 0.86), Color(0.0, 0.96, 1.0, 0.82), 2, 14, 16, 10))
	garage_row.add_child(_car_card_panel)

	var card_hb := HBoxContainer.new()
	card_hb.add_theme_constant_override("separation", 16)
	_car_card_panel.add_child(card_hb)

	_car_preview = CarPreviewDraw.new()
	_car_preview.custom_minimum_size = Vector2(280, 104)
	card_hb.add_child(_car_preview)

	var spec_vb := VBoxContainer.new()
	spec_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	spec_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spec_vb.add_theme_constant_override("separation", 5)
	card_hb.add_child(spec_vb)

	var name_row := HBoxContainer.new()
	spec_vb.add_child(name_row)
	_car_name_lbl = _make_label("VORTEX SV", 21, Color(0.96, 0.99, 1.0, 1.0))
	_car_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_car_name_lbl)
	_car_counter_lbl = _make_label("1 / 5", 12, Color(0.7, 0.84, 0.98, 0.88))
	name_row.add_child(_car_counter_lbl)

	_car_tag_lbl = _make_label("BULL WEDGE  ·  V12", 11, Color(0.0, 0.95, 1.0, 0.95))
	spec_vb.add_child(_car_tag_lbl)

	_car_stat_spd = _make_stat_bar(spec_vb, "SPD", Color(0.0, 0.95, 1.0, 1.0))
	_car_stat_acc = _make_stat_bar(spec_vb, "ACC", Color(1.0, 0.72, 0.10, 1.0))
	_car_stat_aero = _make_stat_bar(spec_vb, "AERO", Color(1.0, 0.24, 0.66, 1.0))

	var next_btn := _make_button("▶", Color(0.0, 0.94, 1.0), 20, Vector2(46, 84))
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0, 1.05)
		_selected_car_idx = (_selected_car_idx + 1) % _models_meta.size()
		_refresh_car_showcase()
		car_selected.emit(_selected_car_idx)
	)
	garage_row.add_child(next_btn)

	# 3 Track Selector Cards with live elevation profiles!
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	vbox.add_child(cards_row)

	_track_cards.clear()
	_track_previews.clear()
	for i in range(_tracks_data.size()):
		var td: TrackData = _tracks_data[i]
		var card := Button.new()
		card.custom_minimum_size = Vector2(210, 126)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx_copy: int = i
		card.pressed.connect(func():
			AudioManager.play_sfx("ui_click", -5.0)
			_selected_track_idx = idx_copy
			_refresh_track_selection()
			track_selected.emit(idx_copy)
		)
		card.mouse_entered.connect(func(): AudioManager.play_sfx("ui_hover", -10.0))

		var cv := VBoxContainer.new()
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 10
		cv.offset_right = -10
		cv.offset_top = 8
		cv.offset_bottom = -8
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)

		var preview := MinimapDraw.new()
		preview.custom_minimum_size = Vector2(186, 62)
		preview.show_cars = false
		preview.stroke_width = 2.6
		preview.padding = 7.0
		preview.set_track_data(td, [])
		cv.add_child(preview)
		_track_previews.append(preview)

		var name_l := _make_label(td.track_name, 15, Color(0.95, 0.98, 1.0, 1.0))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(name_l)

		var diff_str: String = "★".repeat(td.difficulty) + "☆".repeat(3 - td.difficulty)
		var best_t: float = GameData.load_best_time(td.id, "race")
		var meta_l := _make_label("%s   BEST %s" % [diff_str, GameData.format_time(best_t)], 11, Color(0.75, 0.85, 0.96, 0.9))
		meta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_l.name = "BestLabel"
		cv.add_child(meta_l)

		cards_row.add_child(card)
		_track_cards.append(card)

	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	vbox.add_child(mode_row)

	_mode_race_btn = _make_button("RACE  ·  4 CARS", Color(0.0, 0.94, 1.0), 13, Vector2(168, 36))
	_mode_race_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		_selected_mode = GameData.GameMode.RACE
		_refresh_mode_buttons()
		mode_selected.emit(_selected_mode)
	)
	mode_row.add_child(_mode_race_btn)

	_mode_ta_btn = _make_button("TIME ATTACK", Color(1.0, 0.24, 0.66), 13, Vector2(158, 36))
	_mode_ta_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		_selected_mode = GameData.GameMode.TIME_ATTACK
		_refresh_mode_buttons()
		mode_selected.emit(_selected_mode)
	)
	mode_row.add_child(_mode_ta_btn)

	_play_btn = _make_button("RACE   ▸", Color(0.0, 0.96, 1.0), 21, Vector2(236, 52))
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_play_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 1.1)
		play_pressed.emit()
	)
	vbox.add_child(_play_btn)

	var hint_lbl := _make_label("A / D  LEFT / RIGHT    ·    W  SHIFT UP    ·    S  SHIFT DOWN    ·    SPACE  AIR FLIP    ·    R  RESTART    ·    M  AUDIO", 12, Color(0.84, 0.92, 1.0, 0.88))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.anchor_left = 0.0
	hint_lbl.anchor_right = 1.0
	hint_lbl.anchor_top = 1.0
	hint_lbl.anchor_bottom = 1.0
	hint_lbl.offset_top = -32.0
	hint_lbl.offset_bottom = -10.0
	_menu_root.add_child(hint_lbl)


func _build_race_ui() -> void:
	_race_root = Control.new()
	_race_root.name = "RaceRoot"
	_race_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_race_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_race_root)

	# Top-Left: Rank & Sector panel.
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(22, 18)
	tl_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.03, 0.08, 0.68), Color(0.0, 0.92, 1.0, 0.50), 1, 10, 16, 10))
	tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(tl_panel)

	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 16)
	tl_panel.add_child(tl_row)

	_rank_lbl = _make_label("1ST", 38, Color(0.15, 0.98, 1.0, 1.0))
	tl_row.add_child(_rank_lbl)

	var tl_info := VBoxContainer.new()
	tl_info.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_info.add_theme_constant_override("separation", 1)
	tl_row.add_child(tl_info)

	_sector_lbl = _make_label("SECTOR 1 / 3  ·  0%", 15, Color(0.95, 0.98, 1.0, 1.0))
	tl_info.add_child(_sector_lbl)

	_best_lbl = _make_label("BEST  --:--.--", 12, Color(0.75, 0.85, 0.96, 0.88))
	tl_info.add_child(_best_lbl)

	# Top-Center: Race Timer + Live Air/Stunt readout.
	var tc_wrap := VBoxContainer.new()
	tc_wrap.anchor_left = 0.5
	tc_wrap.anchor_right = 0.5
	tc_wrap.offset_left = -180.0
	tc_wrap.offset_right = 180.0
	tc_wrap.offset_top = 18.0
	tc_wrap.offset_bottom = 120.0
	tc_wrap.add_theme_constant_override("separation", 6)
	tc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(tc_wrap)

	var timer_panel := PanelContainer.new()
	timer_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timer_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.03, 0.08, 0.66), Color(1.0, 0.25, 0.65, 0.48), 1, 8, 18, 5))
	tc_wrap.add_child(timer_panel)

	_timer_lbl = _make_label("00:00.00", 24, Color(0.96, 0.98, 1.0, 1.0))
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_panel.add_child(_timer_lbl)

	_stunt_lbl = _make_label("", 18, Color(1.0, 0.82, 0.18, 1.0))
	_stunt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc_wrap.add_child(_stunt_lbl)

	# Center alerts (3-2-1-GO! / SECTOR).
	_alert_lbl = _make_label("", 66, Color(1.0, 1.0, 1.0, 1.0))
	_alert_lbl.anchor_left = 0.5
	_alert_lbl.anchor_right = 0.5
	_alert_lbl.anchor_top = 0.34
	_alert_lbl.anchor_bottom = 0.34
	_alert_lbl.offset_left = -360.0
	_alert_lbl.offset_right = 360.0
	_alert_lbl.offset_top = -48.0
	_alert_lbl.offset_bottom = 48.0
	_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_alert_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(_alert_lbl)

	# Top-Right: Elevation Profile Minimap + Mute / Pause buttons.
	var top_right := VBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -268.0
	top_right.offset_right = -20.0
	top_right.offset_top = 18.0
	top_right.offset_bottom = 172.0
	top_right.add_theme_constant_override("separation", 8)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(top_right)

	var map_panel := PanelContainer.new()
	map_panel.custom_minimum_size = Vector2(248, 92)
	map_panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.03, 0.08, 0.68), Color(0.0, 0.92, 1.0, 0.48), 1, 10, 4, 4))
	map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_right.add_child(map_panel)

	_minimap = MinimapDraw.new()
	_minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_minimap.show_cars = true
	_minimap.stroke_width = 2.6
	_minimap.padding = 12.0
	map_panel.add_child(_minimap)

	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_END
	icon_row.add_theme_constant_override("separation", 6)
	top_right.add_child(icon_row)

	_race_mute_btn = _make_button("M: ON", Color(0.0, 0.92, 1.0), 11, Vector2(72, 28))
	_race_mute_btn.pressed.connect(func(): mute_toggled.emit())
	icon_row.add_child(_race_mute_btn)

	var pause_btn := _make_button("PAUSE", Color(1.0, 0.25, 0.65), 11, Vector2(76, 28))
	pause_btn.pressed.connect(func(): pause_toggled.emit())
	icon_row.add_child(pause_btn)

	# Bottom-Left: Live Standings strip.
	var bl_wrap := VBoxContainer.new()
	bl_wrap.anchor_top = 1.0
	bl_wrap.anchor_bottom = 1.0
	bl_wrap.offset_left = 22.0
	bl_wrap.offset_right = 205.0
	bl_wrap.offset_top = -152.0
	bl_wrap.offset_bottom = -20.0
	bl_wrap.alignment = BoxContainer.ALIGNMENT_END
	bl_wrap.add_theme_constant_override("separation", 4)
	bl_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(bl_wrap)
	_standings_box = bl_wrap

	_standing_rows.clear()
	for i in range(4):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.03, 0.08, 0.62), Color(0.3, 0.4, 0.55, 0.35), 1, 6, 10, 4))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := _make_label("%d. ---" % (i + 1), 13, Color(0.9, 0.95, 1.0, 0.95))
		lbl.name = "RowLbl"
		row.add_child(lbl)
		bl_wrap.add_child(row)
		_standing_rows.append(row)

	# Bottom-Right: 6-Speed Gearbox Tachometer + Digital Speedometer!
	_gauge_canvas = Control.new()
	_gauge_canvas.anchor_left = 1.0
	_gauge_canvas.anchor_right = 1.0
	_gauge_canvas.anchor_top = 1.0
	_gauge_canvas.anchor_bottom = 1.0
	_gauge_canvas.offset_left = -290.0
	_gauge_canvas.offset_right = -18.0
	_gauge_canvas.offset_top = -222.0
	_gauge_canvas.offset_bottom = -16.0
	_gauge_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge_canvas.draw.connect(_draw_gearbox_cluster)
	_race_root.add_child(_gauge_canvas)


func _build_pause_ui() -> void:
	_pause_root = Control.new()
	_pause_root.name = "PauseRoot"
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.012, 0.03, 0.72)
	_pause_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.025, 0.04, 0.10, 0.95), Color(0.0, 0.94, 1.0, 0.75), 2, 14, 28, 26))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var hdr := _make_label("PAUSED", 34, Color(0.95, 0.98, 1.0, 1.0))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	vb.add_child(_make_label("MUSIC VOLUME", 12, Color(0.75, 0.88, 1.0, 0.9)))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = AudioManager.music_volume
	_music_slider.value_changed.connect(func(v: float): AudioManager.set_music_volume(v))
	vb.add_child(_music_slider)

	vb.add_child(_make_label("SFX VOLUME", 12, Color(0.75, 0.88, 1.0, 0.9)))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = AudioManager.sfx_volume
	_sfx_slider.value_changed.connect(func(v: float): AudioManager.set_sfx_volume(v))
	vb.add_child(_sfx_slider)

	var resume_b := _make_button("RESUME", Color(0.0, 0.94, 1.0), 16, Vector2(0, 44))
	resume_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		resume_pressed.emit()
	)
	vb.add_child(resume_b)

	var restart_b := _make_button("RESTART", Color(1.0, 0.72, 0.08), 15, Vector2(0, 40))
	restart_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		restart_pressed.emit()
	)
	vb.add_child(restart_b)

	var menu_b := _make_button("MAIN MENU", Color(1.0, 0.2, 0.62), 15, Vector2(0, 40))
	menu_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		menu_pressed.emit()
	)
	vb.add_child(menu_b)


func _build_results_ui() -> void:
	_results_root = Control.new()
	_results_root.name = "ResultsRoot"
	_results_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_results_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.012, 0.03, 0.74)
	_results_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.02, 0.035, 0.095, 0.95), Color(0.0, 0.94, 1.0, 0.75), 2, 16, 30, 26))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	_res_title_lbl = _make_label("1ST PLACE  ·  VICTORY", 34, Color(0.15, 0.98, 1.0, 1.0))
	_res_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_title_lbl)

	_res_record_lbl = _make_label("", 15, Color(1.0, 0.80, 0.15, 1.0))
	_res_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_record_lbl)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 20)
	stats.add_theme_constant_override("v_separation", 10)
	vb.add_child(stats)

	_res_time_val = _add_stat_cell(stats, "FINISH TIME", "00:00.00")
	_res_stunt_val = _add_stat_cell(stats, "STUNT SCORE", "0 PTS")
	_res_shifts_val = _add_stat_cell(stats, "PERFECT SHIFTS", "0")
	_res_speed_val = _add_stat_cell(stats, "TOP SPEED", "0 KM/H")

	_res_standings_box = VBoxContainer.new()
	_res_standings_box.add_theme_constant_override("separation", 5)
	vb.add_child(_res_standings_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var again_b := _make_button("RACE AGAIN", Color(0.0, 0.96, 1.0), 15, Vector2(150, 44))
	again_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		restart_pressed.emit()
	)
	btn_row.add_child(again_b)

	var next_b := _make_button("NEXT TRACK", Color(1.0, 0.72, 0.1), 15, Vector2(156, 44))
	next_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		next_track_pressed.emit()
	)
	btn_row.add_child(next_b)

	var menu_b := _make_button("MENU", Color(1.0, 0.2, 0.62), 15, Vector2(120, 44))
	menu_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		menu_pressed.emit()
	)
	btn_row.add_child(menu_b)


func _add_stat_cell(grid: GridContainer, label_txt: String, val_txt: String) -> Label:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.07, 0.15, 0.85), Color(0.28, 0.45, 0.68, 0.45), 1, 8, 14, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	box.add_child(vb)
	vb.add_child(_make_label(label_txt, 11, Color(0.68, 0.80, 0.95, 0.85)))
	var vl := _make_label(val_txt, 22, Color(0.96, 0.99, 1.0, 1.0))
	vb.add_child(vl)
	grid.add_child(box)
	return vl


func set_screen(state_name: String) -> void:
	_current_state = state_name
	_menu_root.visible = (state_name == "menu")
	_race_root.visible = (state_name == "race" or state_name == "countdown")
	_pause_root.visible = (state_name == "pause")
	_results_root.visible = (state_name == "results")
	if state_name == "menu":
		_refresh_track_records()
	elif state_name == "pause":
		_music_slider.value = AudioManager.music_volume
		_sfx_slider.value = AudioManager.sfx_volume


func _refresh_car_showcase() -> void:
	if _models_meta.is_empty():
		return
	var m: Dictionary = _models_meta[_selected_car_idx]
	var tc: Color = m["trim_color"]
	_car_preview.set_model(m)
	_car_name_lbl.text = str(m["name"])
	_car_tag_lbl.text = str(m["style_tag"])
	_car_tag_lbl.add_theme_color_override("font_color", tc)
	_car_counter_lbl.text = "%d / %d" % [_selected_car_idx + 1, _models_meta.size()]
	_car_stat_spd.value = float(m["stat_spd"])
	_car_stat_acc.value = float(m["stat_acc"])
	_car_stat_aero.value = float(m["stat_aero"])
	_car_card_panel.add_theme_stylebox_override("panel", _make_style(Color(tc.r * 0.08, tc.g * 0.08, tc.b * 0.12, 0.86), Color(tc.r, tc.g, tc.b, 0.85), 2, 14, 16, 10))


func _refresh_track_selection() -> void:
	for i in range(_track_cards.size()):
		var td: TrackData = _tracks_data[i]
		var selected: bool = (i == _selected_track_idx)
		var border_c: Color = td.primary_color if selected else Color(0.28, 0.36, 0.5, 0.45)
		var bg_c: Color = Color(td.primary_color.r * 0.14, td.primary_color.g * 0.14, td.primary_color.b * 0.18, 0.88) if selected else Color(0.02, 0.04, 0.10, 0.74)
		_track_cards[i].add_theme_stylebox_override("normal", _make_style(bg_c, border_c, 2 if selected else 1, 12, 8, 8))
		_track_cards[i].add_theme_stylebox_override("hover", _make_style(bg_c.lightened(0.08), Color(td.primary_color.r, td.primary_color.g, td.primary_color.b, 1.0), 2, 12, 8, 8))
		_track_cards[i].add_theme_stylebox_override("pressed", _make_style(bg_c.lightened(0.14), Color(1, 1, 1, 1), 2, 12, 8, 8))
		_track_previews[i].is_selected = selected
		_track_previews[i].queue_redraw()


func _refresh_track_records() -> void:
	var mode_key: String = "race" if _selected_mode == GameData.GameMode.RACE else "ta"
	for i in range(_track_cards.size()):
		var td: TrackData = _tracks_data[i]
		var meta_l := _track_cards[i].find_child("BestLabel", true, false) as Label
		if meta_l:
			var diff_str: String = "★".repeat(td.difficulty) + "☆".repeat(3 - td.difficulty)
			var best_t: float = GameData.load_best_time(td.id, mode_key)
			meta_l.text = "%s   BEST %s" % [diff_str, GameData.format_time(best_t)]


func _refresh_mode_buttons() -> void:
	var r_on: bool = (_selected_mode == GameData.GameMode.RACE)
	_mode_race_btn.add_theme_stylebox_override("normal", _make_style(Color(0.0, 0.42, 0.56, 0.9) if r_on else Color(0.03, 0.05, 0.11, 0.72), Color(0.0, 0.96, 1.0, 1.0 if r_on else 0.35), 2 if r_on else 1, 9, 14, 6))
	_mode_ta_btn.add_theme_stylebox_override("normal", _make_style(Color(0.54, 0.08, 0.34, 0.9) if not r_on else Color(0.03, 0.05, 0.11, 0.72), Color(1.0, 0.24, 0.66, 1.0 if not r_on else 0.35), 2 if not r_on else 1, 9, 14, 6))
	_refresh_track_records()


func set_selected_track_index(idx: int) -> void:
	_selected_track_idx = idx
	_refresh_track_selection()


func configure_race_hud(track: TrackData, player_car: RaceCar, all_cars: Array, mode: int) -> void:
	_hud_player_car = player_car
	_minimap.set_track_data(track, all_cars)
	_standings_box.visible = (mode == GameData.GameMode.RACE)
	_rank_lbl.visible = (mode == GameData.GameMode.RACE)
	_rain_mat.set_shader_parameter("tint_primary", track.primary_color)
	_rain_mat.set_shader_parameter("tint_secondary", track.secondary_color)


func show_alert(text: String, color: Color, duration: float = 0.95) -> void:
	_alert_lbl.text = text
	_alert_lbl.add_theme_color_override("font_color", Color(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0), 1.0))
	_alert_timer = duration
	_alert_lbl.modulate.a = 1.0
	_alert_lbl.scale = Vector2(1.22, 1.22)
	_alert_lbl.pivot_offset = _alert_lbl.size * 0.5


func update_race_telemetry(rank: int, elapsed: float, sorted_cars: Array, mode: int) -> void:
	if _hud_player_car == null:
		return
	var ord_suffix: String = "TH"
	if rank == 1:
		ord_suffix = "ST"
	elif rank == 2:
		ord_suffix = "ND"
	elif rank == 3:
		ord_suffix = "RD"
	_rank_lbl.text = "%d%s" % [rank, ord_suffix]
	var rc: Color = Color(1.0, 0.80, 0.16) if rank == 1 else (Color(0.15, 0.96, 1.0) if rank == 2 else (Color(1.0, 0.35, 0.7) if rank == 3 else Color(0.85, 0.9, 1.0)))
	_rank_lbl.add_theme_color_override("font_color", rc)

	var pct: int = clampi(int(round(_hud_player_car.get_progress() * 100.0)), 0, 100)
	_sector_lbl.text = "SECTOR %d / 3  ·  %d%%" % [_hud_player_car.current_sector, pct]
	var mode_key: String = "race" if mode == GameData.GameMode.RACE else "ta"
	var best_t: float = GameData.load_best_time(_hud_player_car.track.id, mode_key) if _hud_player_car.track else -1.0
	_best_lbl.text = "BEST  %s" % GameData.format_time(best_t)
	_timer_lbl.text = GameData.format_time(elapsed)

	if not _hud_player_car.grounded and _hud_player_car.air_time > 0.25:
		if _hud_player_car.air_flips > 0:
			_stunt_lbl.text = "BACKFLIP ×%d  ·  AIR %.1fs" % [_hud_player_car.air_flips, _hud_player_car.air_time]
			_stunt_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.18, 1.0))
		else:
			_stunt_lbl.text = "AIR %.1fs  ·  HOLD SPACE TO FLIP" % _hud_player_car.air_time
			_stunt_lbl.add_theme_color_override("font_color", Color(0.15, 0.96, 1.0, 0.95))
	else:
		_stunt_lbl.text = ""

	if mode == GameData.GameMode.RACE:
		for i in range(_standing_rows.size()):
			if i < sorted_cars.size():
				var c: RaceCar = sorted_cars[i]
				_standing_rows[i].visible = true
				var lbl := _standing_rows[i].get_node("RowLbl") as Label
				lbl.text = "%d.  %s   %d%%" % [i + 1, c.racer_name, int(round(c.get_progress() * 100.0))]
				var tc: Color = c.trim_color
				var border_c := Color(minf(tc.r, 1.0), minf(tc.g, 1.0), minf(tc.b, 1.0), 0.9 if c.is_player else 0.42)
				var bg_c := Color(tc.r * 0.16, tc.g * 0.16, tc.b * 0.18, 0.84) if c.is_player else Color(0.02, 0.03, 0.08, 0.58)
				_standing_rows[i].add_theme_stylebox_override("panel", _make_style(bg_c, border_c, 2 if c.is_player else 1, 6, 10, 4))
				lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0) if c.is_player else Color(0.84, 0.90, 0.98, 0.88))
			else:
				_standing_rows[i].visible = false

	_gauge_canvas.queue_redraw()


func show_results(rank: int, finish_time: float, stunt_score: int, perfect_shifts: int, top_speed: float, sorted_cars: Array, mode: int, records_info: Dictionary) -> void:
	set_screen("results")
	if mode == GameData.GameMode.TIME_ATTACK:
		_res_title_lbl.text = "TIME ATTACK COMPLETE"
		_res_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.4, 0.78, 1.0))
	elif rank == 1:
		_res_title_lbl.text = "1ST PLACE  ·  VICTORY!"
		_res_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.18, 1.0))
	else:
		var suf: String = "ND" if rank == 2 else ("RD" if rank == 3 else "TH")
		_res_title_lbl.text = "%d%s PLACE  ·  FINISHED" % [rank, suf]
		_res_title_lbl.add_theme_color_override("font_color", Color(0.2, 0.95, 1.0, 1.0))

	if bool(records_info.get("new_time", false)) and bool(records_info.get("new_stunt", false)):
		_res_record_lbl.text = "★  NEW SPEED & STUNT RECORD  ★"
	elif bool(records_info.get("new_time", false)):
		_res_record_lbl.text = "★  NEW COURSE RECORD  ★"
	elif bool(records_info.get("new_stunt", false)):
		_res_record_lbl.text = "★  NEW STUNT RECORD  ★"
	else:
		_res_record_lbl.text = ""

	_res_time_val.text = GameData.format_time(finish_time)
	_res_stunt_val.text = "%d PTS" % stunt_score
	_res_shifts_val.text = "%d" % perfect_shifts
	_res_speed_val.text = "%d KM/H" % int(round(top_speed))

	for child in _res_standings_box.get_children():
		child.queue_free()

	if mode == GameData.GameMode.RACE:
		for i in range(sorted_cars.size()):
			var c: RaceCar = sorted_cars[i]
			var row := PanelContainer.new()
			var tc: Color = c.trim_color
			row.add_theme_stylebox_override("panel", _make_style(Color(tc.r * 0.14, tc.g * 0.14, tc.b * 0.18, 0.85) if c.is_player else Color(0.03, 0.05, 0.12, 0.72), Color(tc.r, tc.g, tc.b, 0.9 if c.is_player else 0.4), 1, 7, 14, 6))
			var hb := HBoxContainer.new()
			row.add_child(hb)
			var left_l := _make_label("%d.   %s   (%s)" % [i + 1, c.racer_name, c.model_name], 14, Color(1.0, 1.0, 1.0, 1.0) if c.is_player else Color(0.84, 0.9, 0.98, 0.9))
			left_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(left_l)
			var t_txt: String = GameData.format_time(c.finish_time) if c.finished else "%d%%" % int(round(c.get_progress() * 100.0))
			hb.add_child(_make_label(t_txt, 14, Color(0.85, 0.93, 1.0, 0.92)))
			_res_standings_box.add_child(row)


func _process(delta: float) -> void:
	_time += delta
	var muted_txt: String = "OFF" if AudioManager.is_muted else "ON"
	if _menu_mute_btn:
		_menu_mute_btn.text = "AUDIO: " + muted_txt
	if _race_mute_btn:
		_race_mute_btn.text = "M: " + muted_txt

	var spd_ratio: float = 0.0
	var boost_fx: float = 0.0
	if _hud_player_car:
		spd_ratio = clampf(_hud_player_car.get_speed() / 1450.0, 0.0, 1.2)
		if _hud_player_car.boost_timer > 0.0 or _hud_player_car.gear >= 5 and _hud_player_car.rpm > 0.7:
			boost_fx = 0.75 if _hud_player_car.boost_timer > 0.0 else 0.35
	if _current_state == "menu":
		spd_ratio = 0.52 + AudioManager.bass_energy * 0.25
		boost_fx = 0.12 if AudioManager.beat_pulse > 0.4 else 0.0
		if _eq_canvas:
			_eq_canvas.queue_redraw()
		if _play_btn:
			var pulse: float = 0.5 + 0.5 * sin(_time * 4.5)
			_play_btn.add_theme_stylebox_override("normal", _make_style(Color(0.0, 0.52 + pulse * 0.14, 0.68 + pulse * 0.16, 0.92), Color(0.35 + pulse * 0.5, 1.0, 1.0, 0.96), 2, 12, 24, 12))

	_rain_mat.set_shader_parameter("time_sec", _time)
	_rain_mat.set_shader_parameter("speed_ratio", spd_ratio)
	_rain_mat.set_shader_parameter("nitro_amount", boost_fx)
	_rain_mat.set_shader_parameter("beat_pulse", AudioManager.beat_pulse)

	if _alert_timer > 0.0:
		_alert_timer -= delta
		_alert_lbl.scale = _alert_lbl.scale.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))
		if _alert_timer < 0.28:
			_alert_lbl.modulate.a = clampf(_alert_timer / 0.28, 0.0, 1.0)
		if _alert_timer <= 0.0:
			_alert_lbl.text = ""


func _draw_menu_eq() -> void:
	var bars: PackedFloat32Array = AudioManager.spectrum_bars
	var count: int = bars.size()
	var gap: float = 4.0
	var bw: float = (_eq_canvas.size.x - gap * float(count - 1)) / float(count)
	for i in range(count):
		var e: float = clampf(bars[i], 0.08, 1.0)
		var bh: float = e * _eq_canvas.size.y
		var x: float = float(i) * (bw + gap)
		var y: float = (_eq_canvas.size.y - bh) * 0.5
		var frac: float = float(i) / float(max(count - 1, 1))
		var col: Color = Color(0.0, 0.94, 1.0).lerp(Color(1.0, 0.22, 0.68), frac)
		_eq_canvas.draw_rect(Rect2(x, y, bw, bh), Color(col.r, col.g, col.b, 0.92), true)


func _draw_gearbox_cluster() -> void:
	if _hud_player_car == null:
		return
	var w: float = _gauge_canvas.size.x
	var h: float = _gauge_canvas.size.y
	var center := Vector2(w - 94.0, h - 108.0)
	var radius: float = 72.0
	var start_ang: float = deg_to_rad(135.0)
	var sweep: float = deg_to_rad(270.0)
	var font: Font = ThemeDB.fallback_font

	var rpm: float = clampf(_hud_player_car.rpm, 0.0, 1.0)
	var g: int = _hud_player_car.gear
	var kmh: float = _hud_player_car.get_speed_kmh()
	var in_shift_zone: bool = _hud_player_car.wants_shift_up()
	var bogged: bool = _hud_player_car.wants_shift_down()
	var blink: bool = (int(_time * 9.0) % 2 == 0)

	# Translucent circular tachometer dial backing.
	_gauge_canvas.draw_circle(center, radius + 12.0, Color(0.02, 0.03, 0.08, 0.76))
	var rim_c: Color = Color(1.0, 0.22, 0.52, 0.85) if (_hud_player_car.on_limiter and blink) else (Color(1.0, 0.78, 0.16, 0.75) if in_shift_zone else Color(0.0, 0.92, 1.0, 0.42))
	_gauge_canvas.draw_arc(center, radius + 12.0, 0.0, TAU, 52, rim_c, 1.8)

	# Track arc + redline zone highlight (0.80 -> 1.0).
	_gauge_canvas.draw_arc(center, radius, start_ang, start_ang + sweep, 44, Color(0.14, 0.19, 0.30, 0.75), 9.5)
	_gauge_canvas.draw_arc(center, radius + 5.5, start_ang + sweep * 0.80, start_ang + sweep, 16, Color(1.0, 0.18, 0.45, 0.55), 3.0)

	# Filled RPM Arc!
	var arc_col: Color = Color(0.0, 0.95, 1.0, 1.0)
	if rpm >= 0.92 or _hud_player_car.on_limiter:
		arc_col = Color(1.0, 0.18, 0.42, 1.0)
	elif rpm >= 0.76:
		arc_col = Color(1.0, 0.78, 0.14, 1.0)
	if rpm > 0.01:
		_gauge_canvas.draw_arc(center, radius, start_ang, start_ang + sweep * rpm, 44, arc_col, 9.5)

	# Radial RPM ticks (0..9k).
	for i in range(10):
		var a: float = start_ang + sweep * (float(i) / 9.0)
		var p_in: Vector2 = center + Vector2.from_angle(a) * (radius - 13.0)
		var p_out: Vector2 = center + Vector2.from_angle(a) * (radius - 6.0)
		var tc: Color = Color(1.0, 0.22, 0.48, 0.95) if i >= 8 else Color(0.85, 0.94, 1.0, 0.65)
		_gauge_canvas.draw_line(p_in, p_out, tc, 2.0)

	# Central HERO GEAR badge (G1..G6) + digital KM/H right underneath!
	var g_str: String = "G%d" % g
	var g_col: Color = Color(1.0, 0.82, 0.18, 1.0) if in_shift_zone else (Color(1.0, 0.25, 0.58, 1.0) if _hud_player_car.on_limiter else Color(0.98, 1.0, 1.0, 1.0))
	var g_sz: Vector2 = font.get_string_size(g_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 38)
	_gauge_canvas.draw_string(font, center + Vector2(-g_sz.x * 0.5, 2.0), g_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, g_col)

	var spd_str: String = "%d KM/H" % int(round(kmh))
	var s_sz: Vector2 = font.get_string_size(spd_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
	_gauge_canvas.draw_string(font, center + Vector2(-s_sz.x * 0.5, 26.0), spd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.84, 0.94, 1.0, 0.96))

	# Crisp blinking SHIFT UP / DOWN prompt right above the dial!
	if in_shift_zone and blink:
		var prompt: String = "W ▲ SHIFT"
		var p_sz: Vector2 = font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
		_gauge_canvas.draw_string(font, center + Vector2(-p_sz.x * 0.5, -radius - 18.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.84, 0.18, 1.0))
	elif bogged and blink:
		var d_prompt: String = "S ▼ DOWN"
		var d_sz: Vector2 = font.get_string_size(d_prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
		_gauge_canvas.draw_string(font, center + Vector2(-d_sz.x * 0.5, -radius - 18.0), d_prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.42, 0.68, 1.0))

	# 6-Speed Sequential Gear Strip cleanly tucked below the dial!
	var seg_w: float = 24.0
	var seg_gap: float = 4.0
	var total_w: float = seg_w * 6.0 + seg_gap * 5.0
	var gx: float = center.x - total_w * 0.5
	var gy: float = h - 18.0
	for k in range(1, 7):
		var sx: float = gx + float(k - 1) * (seg_w + seg_gap)
		var is_cur: bool = (k == g)
		var is_past: bool = (k < g)
		var bg_c: Color = Color(0.0, 0.92, 1.0, 0.95) if is_cur else (Color(0.0, 0.48, 0.62, 0.65) if is_past else Color(0.06, 0.09, 0.18, 0.85))
		_gauge_canvas.draw_rect(Rect2(sx, gy, seg_w, 16.0), bg_c, true)
		_gauge_canvas.draw_rect(Rect2(sx, gy, seg_w, 16.0), Color(0.55, 0.82, 1.0, 0.7 if is_cur else 0.35), false, 1.0)
		var num_s: String = "%d" % k
		var n_sz: Vector2 = font.get_string_size(num_s, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
		_gauge_canvas.draw_string(font, Vector2(sx + (seg_w - n_sz.x) * 0.5, gy + 12.0), num_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.02, 0.05, 0.10, 1.0) if is_cur else Color(0.85, 0.92, 1.0, 0.85))
