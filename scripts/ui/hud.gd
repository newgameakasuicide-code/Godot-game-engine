class_name RaceHUD
extends CanvasLayer
## Crisp classic 8-bit / 16-bit arcade UI sized cleanly for 640x360 pixels:
## hard-bordered retro panels, bright motorsport palette (zero neon!),
## interactive 5-supercar garage showcase, track cards, 6-speed gearbox cluster,
## pause menu with volume sliders, and podium finish results.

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
signal touch_shift_up()
signal touch_shift_down()

const PANEL_BG: Color = Color(0.10, 0.11, 0.15, 0.90)
const PANEL_BORDER: Color = Color(0.94, 0.94, 0.90, 1.0)
const ACCENT_RED: Color = Color(0.88, 0.18, 0.18, 1.0)
const ACCENT_GOLD: Color = Color(0.98, 0.80, 0.14, 1.0)
const ACCENT_BLUE: Color = Color(0.20, 0.52, 0.90, 1.0)
const INK_DARK: Color = Color(0.06, 0.06, 0.09, 1.0)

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
var touch_controls: TouchControls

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


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_models_meta = GameData.get_car_models()
	_selected_car_idx = GameData.load_selected_car()
	_tracks_meta = GameData.get_tracks()
	for meta in _tracks_meta:
		_tracks_data.append(TrackData.build_from_def(meta))
	_build_menu_ui()
	_build_race_ui()
	_build_pause_ui()
	_build_results_ui()
	set_screen("menu")
	_refresh_car_showcase()
	_refresh_track_selection()
	_refresh_mode_buttons()


func _make_style(bg: Color, border: Color, border_w: int = 2, pad_h: int = 6, pad_v: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(0) # Crisp sharp 8-bit square corners!
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	return s


func _make_button(text: String, accent: Color, font_size: int = 11, min_sz: Vector2 = Vector2(72, 24)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.98, 0.98, 0.95))
	b.add_theme_color_override("font_hover_color", INK_DARK)
	b.add_theme_color_override("font_pressed_color", INK_DARK)
	b.add_theme_stylebox_override("normal", _make_style(PANEL_BG, accent, 2, 8, 4))
	b.add_theme_stylebox_override("hover", _make_style(accent, PANEL_BORDER, 2, 8, 4))
	b.add_theme_stylebox_override("pressed", _make_style(ACCENT_GOLD, INK_DARK, 2, 8, 4))
	b.mouse_entered.connect(func(): AudioManager.play_sfx("ui_hover", -10.0, 1.0))
	return b


func _make_label(text: String, font_size: int = 10, col: Color = Color(0.98, 0.98, 0.95)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", INK_DARK)
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _make_stat_bar(parent: VBoxContainer, label_txt: String, col: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var lbl := _make_label(label_txt, 8, Color(0.88, 0.88, 0.86))
	lbl.custom_minimum_size = Vector2(28, 0)
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(88, 7)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.18, 0.20, 0.26)
	bg.border_color = INK_DARK
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	parent.add_child(row)
	return bar


func _build_menu_ui() -> void:
	_menu_root = Control.new()
	_menu_root.name = "MenuRoot"
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_root)

	# Soft warm dark dim so sunlit Grand Prix grandstands still shine right behind!
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.06, 0.08, 0.14, 0.36)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(scrim)

	_menu_mute_btn = _make_button("SFX: ON", ACCENT_GOLD, 9, Vector2(64, 20))
	_menu_mute_btn.anchor_left = 1.0
	_menu_mute_btn.anchor_right = 1.0
	_menu_mute_btn.offset_left = -74.0
	_menu_mute_btn.offset_right = -10.0
	_menu_mute_btn.offset_top = 8.0
	_menu_mute_btn.offset_bottom = 28.0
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
	vbox.add_theme_constant_override("separation", 8)
	center.add_child(vbox)

	# Classic bold arcade title!
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 0)
	vbox.add_child(title_box)

	var title_lbl := _make_label("ANHEDONIA GP", 34, ACCENT_GOLD)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_shadow_color", ACCENT_RED)
	title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_box.add_child(title_lbl)

	var sub_lbl := _make_label("8-BIT SUPERCAR CHAMPIONSHIP  ·  6-SPEED MANUAL", 9, Color(0.98, 0.98, 0.94))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(sub_lbl)

	# 5-Supercar Garage Showcase!
	var garage_row := HBoxContainer.new()
	garage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	garage_row.add_theme_constant_override("separation", 6)
	vbox.add_child(garage_row)

	var prev_btn := _make_button("<", ACCENT_GOLD, 16, Vector2(28, 62))
	prev_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0, 0.95)
		_selected_car_idx = (_selected_car_idx - 1 + _models_meta.size()) % _models_meta.size()
		_refresh_car_showcase()
		car_selected.emit(_selected_car_idx)
	)
	garage_row.add_child(prev_btn)

	_car_card_panel = PanelContainer.new()
	_car_card_panel.custom_minimum_size = Vector2(360, 80)
	_car_card_panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, ACCENT_GOLD, 2, 10, 6))
	garage_row.add_child(_car_card_panel)

	var card_hb := HBoxContainer.new()
	card_hb.add_theme_constant_override("separation", 10)
	_car_card_panel.add_child(card_hb)

	_car_preview = CarPreviewDraw.new()
	_car_preview.custom_minimum_size = Vector2(180, 66)
	card_hb.add_child(_car_preview)

	var spec_vb := VBoxContainer.new()
	spec_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	spec_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spec_vb.add_theme_constant_override("separation", 3)
	card_hb.add_child(spec_vb)

	var name_row := HBoxContainer.new()
	spec_vb.add_child(name_row)
	_car_name_lbl = _make_label("VORTEX SV", 13, Color(0.98, 0.98, 0.94))
	_car_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_car_name_lbl)
	_car_counter_lbl = _make_label("1/5", 9, Color(0.84, 0.86, 0.90))
	name_row.add_child(_car_counter_lbl)

	_car_tag_lbl = _make_label("BULL WEDGE  V12", 8, ACCENT_GOLD)
	spec_vb.add_child(_car_tag_lbl)

	_car_stat_spd = _make_stat_bar(spec_vb, "SPD", Color(0.96, 0.28, 0.24))
	_car_stat_acc = _make_stat_bar(spec_vb, "ACC", ACCENT_GOLD)
	_car_stat_aero = _make_stat_bar(spec_vb, "AERO", Color(0.28, 0.72, 0.98))

	var next_btn := _make_button(">", ACCENT_GOLD, 16, Vector2(28, 62))
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0, 1.05)
		_selected_car_idx = (_selected_car_idx + 1) % _models_meta.size()
		_refresh_car_showcase()
		car_selected.emit(_selected_car_idx)
	)
	garage_row.add_child(next_btn)

	# 3 Track Selector Cards!
	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cards_row)

	_track_cards.clear()
	_track_previews.clear()
	for i in range(_tracks_data.size()):
		var td: TrackData = _tracks_data[i]
		var card := Button.new()
		card.custom_minimum_size = Vector2(146, 76)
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
		cv.offset_left = 5
		cv.offset_right = -5
		cv.offset_top = 4
		cv.offset_bottom = -4
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var preview := MinimapDraw.new()
		preview.custom_minimum_size = Vector2(134, 38)
		preview.show_cars = false
		preview.stroke_width = 2.0
		preview.padding = 4.0
		preview.set_track_data(td, [])
		cv.add_child(preview)
		_track_previews.append(preview)

		var name_l := _make_label(td.track_name, 10, Color(0.98, 0.98, 0.94))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(name_l)

		var diff_str: String = "*".repeat(td.difficulty)
		var best_t: float = GameData.load_best_time(td.id, "race")
		var meta_l := _make_label("%s BEST %s" % [diff_str, GameData.format_time(best_t)], 8, Color(0.84, 0.86, 0.90))
		meta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_l.name = "BestLabel"
		cv.add_child(meta_l)

		cards_row.add_child(card)
		_track_cards.append(card)

	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mode_row)

	_mode_race_btn = _make_button("RACE (4 CARS)", ACCENT_BLUE, 9, Vector2(104, 24))
	_mode_race_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		_selected_mode = GameData.GameMode.RACE
		_refresh_mode_buttons()
		mode_selected.emit(_selected_mode)
	)
	mode_row.add_child(_mode_race_btn)

	_mode_ta_btn = _make_button("TIME ATTACK", ACCENT_RED, 9, Vector2(96, 24))
	_mode_ta_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		_selected_mode = GameData.GameMode.TIME_ATTACK
		_refresh_mode_buttons()
		mode_selected.emit(_selected_mode)
	)
	mode_row.add_child(_mode_ta_btn)

	_play_btn = _make_button("START RACE >", ACCENT_GOLD, 14, Vector2(148, 34))
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_play_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -3.0, 1.1)
		play_pressed.emit()
	)
	vbox.add_child(_play_btn)

	var hint_lbl := _make_label("A/D: MOVE   W: GEAR UP   S: GEAR DOWN   SPACE: FLIP BOOST   R: RESTART   M: AUDIO", 9, Color(0.98, 0.98, 0.92))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.anchor_left = 0.0
	hint_lbl.anchor_right = 1.0
	hint_lbl.anchor_top = 1.0
	hint_lbl.anchor_bottom = 1.0
	hint_lbl.offset_top = -18.0
	hint_lbl.offset_bottom = -4.0
	_menu_root.add_child(hint_lbl)


func _build_race_ui() -> void:
	_race_root = Control.new()
	_race_root.name = "RaceRoot"
	_race_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_race_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_race_root)

	# Top-Left: Position & Sector panel.
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(10, 8)
	tl_panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, PANEL_BORDER, 2, 8, 5))
	tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(tl_panel)

	var tl_row := HBoxContainer.new()
	tl_row.add_theme_constant_override("separation", 8)
	tl_panel.add_child(tl_row)

	_rank_lbl = _make_label("1ST", 22, ACCENT_GOLD)
	tl_row.add_child(_rank_lbl)

	var tl_info := VBoxContainer.new()
	tl_info.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_info.add_theme_constant_override("separation", 0)
	tl_row.add_child(tl_info)

	_sector_lbl = _make_label("SEC 1/3  0%", 9, Color(0.98, 0.98, 0.94))
	tl_info.add_child(_sector_lbl)

	_best_lbl = _make_label("BEST --:--.--", 8, Color(0.84, 0.86, 0.90))
	tl_info.add_child(_best_lbl)

	# Top-Center: Timer & Stunt/Boost Indicator.
	var tc_wrap := VBoxContainer.new()
	tc_wrap.anchor_left = 0.5
	tc_wrap.anchor_right = 0.5
	tc_wrap.offset_left = -95.0
	tc_wrap.offset_right = 95.0
	tc_wrap.offset_top = 8.0
	tc_wrap.offset_bottom = 66.0
	tc_wrap.add_theme_constant_override("separation", 3)
	tc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(tc_wrap)

	var timer_panel := PanelContainer.new()
	timer_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timer_panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, ACCENT_RED, 2, 10, 3))
	tc_wrap.add_child(timer_panel)

	_timer_lbl = _make_label("00:00.00", 14, Color(0.98, 0.98, 0.94))
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_panel.add_child(_timer_lbl)

	_stunt_lbl = _make_label("", 10, ACCENT_GOLD)
	_stunt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc_wrap.add_child(_stunt_lbl)

	# Center alerts (3-2-1-GO! / SEC 2).
	_alert_lbl = _make_label("", 36, ACCENT_GOLD)
	_alert_lbl.anchor_left = 0.5
	_alert_lbl.anchor_right = 0.5
	_alert_lbl.anchor_top = 0.34
	_alert_lbl.anchor_bottom = 0.34
	_alert_lbl.offset_left = -180.0
	_alert_lbl.offset_right = 180.0
	_alert_lbl.offset_top = -26.0
	_alert_lbl.offset_bottom = 26.0
	_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_alert_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(_alert_lbl)

	# Top-Right: Elevation Map + Mute / Pause buttons.
	var top_right := VBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -142.0
	top_right.offset_right = -10.0
	top_right.offset_top = 8.0
	top_right.offset_bottom = 92.0
	top_right.add_theme_constant_override("separation", 4)
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(top_right)

	var map_panel := PanelContainer.new()
	map_panel.custom_minimum_size = Vector2(132, 48)
	map_panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, PANEL_BORDER, 2, 2, 2))
	map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_right.add_child(map_panel)

	_minimap = MinimapDraw.new()
	_minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_minimap.show_cars = true
	_minimap.stroke_width = 2.0
	_minimap.padding = 6.0
	map_panel.add_child(_minimap)

	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_END
	icon_row.add_theme_constant_override("separation", 4)
	top_right.add_child(icon_row)

	_race_mute_btn = _make_button("M:ON", ACCENT_GOLD, 8, Vector2(40, 18))
	_race_mute_btn.pressed.connect(func(): mute_toggled.emit())
	icon_row.add_child(_race_mute_btn)

	var pause_btn := _make_button("PAUSE", ACCENT_RED, 8, Vector2(46, 18))
	pause_btn.pressed.connect(func(): pause_toggled.emit())
	icon_row.add_child(pause_btn)

	var is_mobile: bool = TouchControls.is_mobile_device()

	# Standings strip: tucked under Rank/Sector on mobile (frees bottom-left for < >),
	# classic bottom-left corner on PC.
	var bl_wrap := VBoxContainer.new()
	if is_mobile:
		bl_wrap.anchor_top = 0.0
		bl_wrap.anchor_bottom = 0.0
		bl_wrap.offset_left = 10.0
		bl_wrap.offset_right = 106.0
		bl_wrap.offset_top = 54.0
		bl_wrap.offset_bottom = 134.0
		bl_wrap.alignment = BoxContainer.ALIGNMENT_BEGIN
	else:
		bl_wrap.anchor_top = 1.0
		bl_wrap.anchor_bottom = 1.0
		bl_wrap.offset_left = 10.0
		bl_wrap.offset_right = 112.0
		bl_wrap.offset_top = -84.0
		bl_wrap.offset_bottom = -8.0
		bl_wrap.alignment = BoxContainer.ALIGNMENT_END
	bl_wrap.add_theme_constant_override("separation", 2)
	bl_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_race_root.add_child(bl_wrap)
	_standings_box = bl_wrap

	_standing_rows.clear()
	for i in range(4):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(PANEL_BG, Color(0.5, 0.52, 0.58), 1, 5, 2))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := _make_label("%d. ---" % (i + 1), 8, Color(0.96, 0.96, 0.94))
		lbl.name = "RowLbl"
		row.add_child(lbl)
		bl_wrap.add_child(row)
		_standing_rows.append(row)

	# 6-Speed Gearbox Tachometer Cluster: bottom-center on mobile (between < > and ^ O v),
	# classic bottom-right corner on PC.
	_gauge_canvas = Control.new()
	if is_mobile:
		_gauge_canvas.anchor_left = 0.5
		_gauge_canvas.anchor_right = 0.5
		_gauge_canvas.offset_left = -70.0
		_gauge_canvas.offset_right = 70.0
	else:
		_gauge_canvas.anchor_left = 1.0
		_gauge_canvas.anchor_right = 1.0
		_gauge_canvas.offset_left = -150.0
		_gauge_canvas.offset_right = -10.0
	_gauge_canvas.anchor_top = 1.0
	_gauge_canvas.anchor_bottom = 1.0
	_gauge_canvas.offset_top = -84.0
	_gauge_canvas.offset_bottom = -8.0
	_gauge_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge_canvas.draw.connect(_draw_retro_gearbox)
	_race_root.add_child(_gauge_canvas)

	# Mobile Multi-Touch Control HUD (only visible/active on mobile devices!).
	touch_controls = TouchControls.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.visible = is_mobile
	touch_controls.shift_up_pressed.connect(func(): touch_shift_up.emit())
	touch_controls.shift_down_pressed.connect(func(): touch_shift_down.emit())
	_race_root.add_child(touch_controls)


func _build_pause_ui() -> void:
	_pause_root = Control.new()
	_pause_root.name = "PauseRoot"
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.10, 0.68)
	_pause_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(230, 0)
	panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, ACCENT_GOLD, 2, 16, 14))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)

	var hdr := _make_label("PAUSED", 20, ACCENT_GOLD)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	vb.add_child(_make_label("MUSIC VOLUME", 8, Color(0.88, 0.88, 0.86)))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = AudioManager.music_volume
	_music_slider.value_changed.connect(func(v: float): AudioManager.set_music_volume(v))
	vb.add_child(_music_slider)

	vb.add_child(_make_label("SFX VOLUME", 8, Color(0.88, 0.88, 0.86)))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = AudioManager.sfx_volume
	_sfx_slider.value_changed.connect(func(v: float): AudioManager.set_sfx_volume(v))
	vb.add_child(_sfx_slider)

	var resume_b := _make_button("RESUME", ACCENT_GOLD, 11, Vector2(0, 26))
	resume_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		resume_pressed.emit()
	)
	vb.add_child(resume_b)

	var restart_b := _make_button("RESTART", ACCENT_BLUE, 10, Vector2(0, 24))
	restart_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		restart_pressed.emit()
	)
	vb.add_child(restart_b)

	var menu_b := _make_button("MAIN MENU", ACCENT_RED, 10, Vector2(0, 24))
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
	dim.color = Color(0.05, 0.06, 0.10, 0.72)
	_results_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, ACCENT_GOLD, 2, 16, 14))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	_res_title_lbl = _make_label("1ST PLACE!", 20, ACCENT_GOLD)
	_res_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_title_lbl)

	_res_record_lbl = _make_label("", 9, Color(0.98, 0.88, 0.24))
	_res_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_record_lbl)

	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 6)
	vb.add_child(stats)

	_res_time_val = _add_stat_cell(stats, "FINISH TIME", "00:00.00")
	_res_stunt_val = _add_stat_cell(stats, "STUNT SCORE", "0 PTS")
	_res_shifts_val = _add_stat_cell(stats, "PERFECT SHIFTS", "0")
	_res_speed_val = _add_stat_cell(stats, "TOP SPEED", "0 KM/H")

	_res_standings_box = VBoxContainer.new()
	_res_standings_box.add_theme_constant_override("separation", 3)
	vb.add_child(_res_standings_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 6)
	vb.add_child(btn_row)

	var again_b := _make_button("RACE AGAIN", ACCENT_GOLD, 10, Vector2(92, 26))
	again_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		restart_pressed.emit()
	)
	btn_row.add_child(again_b)

	var next_b := _make_button("NEXT TRACK", ACCENT_BLUE, 10, Vector2(92, 26))
	next_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		next_track_pressed.emit()
	)
	btn_row.add_child(next_b)

	var menu_b := _make_button("MENU", ACCENT_RED, 10, Vector2(64, 26))
	menu_b.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		menu_pressed.emit()
	)
	btn_row.add_child(menu_b)


func _add_stat_cell(grid: GridContainer, label_txt: String, val_txt: String) -> Label:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.16, 0.22), Color(0.55, 0.58, 0.66), 1, 8, 5))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	box.add_child(vb)
	vb.add_child(_make_label(label_txt, 7, Color(0.78, 0.80, 0.86)))
	var vl := _make_label(val_txt, 13, Color(0.98, 0.98, 0.95))
	vb.add_child(vl)
	grid.add_child(box)
	return vl


func set_screen(state_name: String) -> void:
	_menu_root.visible = (state_name == "menu")
	_race_root.visible = (state_name == "race" or state_name == "countdown")
	_pause_root.visible = (state_name == "pause")
	_results_root.visible = (state_name == "results")
	if touch_controls and not _race_root.visible:
		touch_controls.reset_state()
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
	_car_counter_lbl.text = "%d/%d" % [_selected_car_idx + 1, _models_meta.size()]
	_car_stat_spd.value = float(m["stat_spd"])
	_car_stat_acc.value = float(m["stat_acc"])
	_car_stat_aero.value = float(m["stat_aero"])
	_car_card_panel.add_theme_stylebox_override("panel", _make_style(PANEL_BG, tc, 2, 10, 6))


func _refresh_track_selection() -> void:
	for i in range(_track_cards.size()):
		var selected: bool = (i == _selected_track_idx)
		var border_c: Color = ACCENT_GOLD if selected else Color(0.50, 0.54, 0.62)
		var bg_c: Color = Color(0.18, 0.22, 0.30, 0.94) if selected else PANEL_BG
		_track_cards[i].add_theme_stylebox_override("normal", _make_style(bg_c, border_c, 2 if selected else 1, 4, 4))
		_track_cards[i].add_theme_stylebox_override("hover", _make_style(Color(0.24, 0.28, 0.38, 0.96), PANEL_BORDER, 2, 4, 4))
		_track_cards[i].add_theme_stylebox_override("pressed", _make_style(ACCENT_GOLD, INK_DARK, 2, 4, 4))
		_track_previews[i].is_selected = selected
		_track_previews[i].queue_redraw()


func _refresh_track_records() -> void:
	var mode_key: String = "race" if _selected_mode == GameData.GameMode.RACE else "ta"
	for i in range(_track_cards.size()):
		var td: TrackData = _tracks_data[i]
		var meta_l := _track_cards[i].find_child("BestLabel", true, false) as Label
		if meta_l:
			var diff_str: String = "*".repeat(td.difficulty)
			var best_t: float = GameData.load_best_time(td.id, mode_key)
			meta_l.text = "%s BEST %s" % [diff_str, GameData.format_time(best_t)]


func _refresh_mode_buttons() -> void:
	var r_on: bool = (_selected_mode == GameData.GameMode.RACE)
	_mode_race_btn.add_theme_stylebox_override("normal", _make_style(ACCENT_BLUE if r_on else PANEL_BG, ACCENT_GOLD if r_on else Color(0.5, 0.52, 0.6), 2, 8, 3))
	_mode_ta_btn.add_theme_stylebox_override("normal", _make_style(ACCENT_RED if not r_on else PANEL_BG, ACCENT_GOLD if not r_on else Color(0.5, 0.52, 0.6), 2, 8, 3))
	_refresh_track_records()


func set_selected_track_index(idx: int) -> void:
	_selected_track_idx = idx
	_refresh_track_selection()


func configure_race_hud(track: TrackData, player_car: RaceCar, all_cars: Array, mode: int) -> void:
	_hud_player_car = player_car
	_minimap.set_track_data(track, all_cars)
	_standings_box.visible = (mode == GameData.GameMode.RACE)
	_rank_lbl.visible = (mode == GameData.GameMode.RACE)


func show_alert(text: String, color: Color, duration: float = 0.90) -> void:
	_alert_lbl.text = text
	_alert_lbl.add_theme_color_override("font_color", color)
	_alert_timer = duration
	_alert_lbl.modulate.a = 1.0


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
	var rc: Color = ACCENT_GOLD if rank == 1 else (Color(0.96, 0.96, 0.94) if rank == 2 else Color(0.96, 0.44, 0.24))
	_rank_lbl.add_theme_color_override("font_color", rc)

	var pct: int = clampi(int(round(_hud_player_car.get_progress() * 100.0)), 0, 100)
	_sector_lbl.text = "SEC %d/3  %d%%" % [_hud_player_car.current_sector, pct]
	var mode_key: String = "race" if mode == GameData.GameMode.RACE else "ta"
	var best_t: float = GameData.load_best_time(_hud_player_car.track.id, mode_key) if _hud_player_car.track else -1.0
	_best_lbl.text = "BEST %s" % GameData.format_time(best_t)
	_timer_lbl.text = GameData.format_time(elapsed)

	if _hud_player_car.boost_timer > 0.0:
		_stunt_lbl.text = "BOOST!  %.1fs" % _hud_player_car.boost_timer
		_stunt_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.14))
	elif not _hud_player_car.grounded and _hud_player_car.air_time > 0.22:
		_stunt_lbl.text = "AIR!  SPACE = FLIP"
		_stunt_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 0.94))
	else:
		_stunt_lbl.text = ""

	if mode == GameData.GameMode.RACE:
		for i in range(_standing_rows.size()):
			if i < sorted_cars.size():
				var c: RaceCar = sorted_cars[i]
				_standing_rows[i].visible = true
				var lbl := _standing_rows[i].get_node("RowLbl") as Label
				lbl.text = "%d. %s %d%%" % [i + 1, c.racer_name, int(round(c.get_progress() * 100.0))]
				var border_c: Color = ACCENT_GOLD if c.is_player else Color(0.46, 0.48, 0.54)
				_standing_rows[i].add_theme_stylebox_override("panel", _make_style(PANEL_BG, border_c, 2 if c.is_player else 1, 5, 2))
				lbl.add_theme_color_override("font_color", ACCENT_GOLD if c.is_player else Color(0.92, 0.92, 0.90))
			else:
				_standing_rows[i].visible = false

	if touch_controls:
		touch_controls.set_hints(_hud_player_car.wants_shift_up(), _hud_player_car.wants_shift_down())
	_gauge_canvas.queue_redraw()


func show_results(rank: int, finish_time: float, stunt_score: int, perfect_shifts: int, top_speed: float, sorted_cars: Array, mode: int, records_info: Dictionary) -> void:
	set_screen("results")
	if mode == GameData.GameMode.TIME_ATTACK:
		_res_title_lbl.text = "TIME ATTACK DONE!"
	elif rank == 1:
		_res_title_lbl.text = "1ST PLACE - CHAMPION!"
	else:
		var suf: String = "ND" if rank == 2 else ("RD" if rank == 3 else "TH")
		_res_title_lbl.text = "%d%s PLACE - FINISHED" % [rank, suf]

	if bool(records_info.get("new_time", false)) and bool(records_info.get("new_stunt", false)):
		_res_record_lbl.text = "* NEW SPEED & STUNT RECORD *"
	elif bool(records_info.get("new_time", false)):
		_res_record_lbl.text = "* NEW COURSE RECORD *"
	elif bool(records_info.get("new_stunt", false)):
		_res_record_lbl.text = "* NEW STUNT RECORD *"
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
			row.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.16, 0.22), ACCENT_GOLD if c.is_player else Color(0.45, 0.48, 0.54), 1, 8, 3))
			var hb := HBoxContainer.new()
			row.add_child(hb)
			var left_l := _make_label("%d. %s (%s)" % [i + 1, c.racer_name, c.model_name], 9, ACCENT_GOLD if c.is_player else Color(0.95, 0.95, 0.92))
			left_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(left_l)
			var t_txt: String = GameData.format_time(c.finish_time) if c.finished else "%d%%" % int(round(c.get_progress() * 100.0))
			hb.add_child(_make_label(t_txt, 9, Color(0.95, 0.95, 0.92)))
			_res_standings_box.add_child(row)


func _process(delta: float) -> void:
	_time += delta
	var muted_txt: String = "OFF" if AudioManager.is_muted else "ON"
	if _menu_mute_btn:
		_menu_mute_btn.text = "SFX: " + muted_txt
	if _race_mute_btn:
		_race_mute_btn.text = "M:" + muted_txt
	if _alert_timer > 0.0:
		_alert_timer -= delta
		if _alert_timer <= 0.0:
			_alert_lbl.text = ""


func _draw_retro_gearbox() -> void:
	if _hud_player_car == null:
		return
	var w: float = _gauge_canvas.size.x
	var h: float = _gauge_canvas.size.y
	var font: Font = ThemeDB.fallback_font
	var g: int = _hud_player_car.gear
	var rpm: float = clampf(_hud_player_car.rpm, 0.0, 1.0)
	var kmh: float = _hud_player_car.get_speed_kmh()
	var up_hint: bool = _hud_player_car.wants_shift_up()
	var dn_hint: bool = _hud_player_car.wants_shift_down()
	var blink: bool = (int(_time * 9.0) % 2 == 0)

	# Hard-bordered 8-bit dashboard housing!
	_gauge_canvas.draw_rect(Rect2(0.0, 14.0, w, h - 14.0), INK_DARK, true)
	_gauge_canvas.draw_rect(Rect2(2.0, 16.0, w - 4.0, h - 18.0), PANEL_BG, true)
	var border_c: Color = ACCENT_RED if (_hud_player_car.on_limiter and blink) else (ACCENT_GOLD if up_hint else PANEL_BORDER)
	_gauge_canvas.draw_rect(Rect2(1.0, 15.0, w - 2.0, h - 16.0), border_c, false, 2.0)

	# Blinking SHIFT cue cleanly above housing!
	if up_hint and blink:
		var pt := "W ▲ SHIFT UP"
		var ps: Vector2 = font.get_string_size(pt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9)
		_gauge_canvas.draw_string(font, Vector2(roundf((w - ps.x) * 0.5), 10.0), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ACCENT_GOLD)
	elif dn_hint and blink:
		var dt := "S ▼ DOWNSHIFT"
		var ds: Vector2 = font.get_string_size(dt, HORIZONTAL_ALIGNMENT_CENTER, -1, 9)
		_gauge_canvas.draw_string(font, Vector2(roundf((w - ds.x) * 0.5), 10.0), dt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.44, 0.24))

	# Digital KM/H readout (left) + big Gear indicator (right)!
	var spd_s: String = "%03d" % int(round(kmh))
	_gauge_canvas.draw_string(font, Vector2(10.0, 42.0), spd_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.98, 0.98, 0.94))
	_gauge_canvas.draw_string(font, Vector2(56.0, 42.0), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.76, 0.80, 0.88))

	var g_col: Color = ACCENT_GOLD if up_hint else (ACCENT_RED if _hud_player_car.on_limiter else Color(0.98, 0.98, 0.94))
	_gauge_canvas.draw_string(font, Vector2(w - 34.0, 42.0), "G%d" % g, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, g_col)

	# 12-segment chunky LED RPM bar (Green -> Yellow -> Red!)
	var segs: int = 12
	var lit: int = int(ceil(rpm * float(segs)))
	var sx0: float = 10.0
	var sy0: float = 48.0
	var sw: float = 8.0
	var gap: float = 2.0
	for i in range(segs):
		var sc: Color = Color(0.24, 0.86, 0.34)
		if i >= 9:
			sc = ACCENT_RED
		elif i >= 6:
			sc = ACCENT_GOLD
		var col: Color = sc if i < lit else Color(0.20, 0.22, 0.28)
		_gauge_canvas.draw_rect(Rect2(sx0 + float(i) * (sw + gap), sy0, sw, 8.0), col, true)

	# 6-Speed Sequential Gear Pips along bottom!
	var gw: float = 18.0
	var gx0: float = 10.0
	var gy0: float = 60.0
	for k in range(1, 7):
		var kx: float = gx0 + float(k - 1) * (gw + 2.0)
		var is_cur: bool = (k == g)
		var bg: Color = ACCENT_GOLD if is_cur else (Color(0.32, 0.36, 0.44) if k < g else Color(0.16, 0.18, 0.24))
		_gauge_canvas.draw_rect(Rect2(kx, gy0, gw, 11.0), bg, true)
		_gauge_canvas.draw_string(font, Vector2(kx + 6.0, gy0 + 9.0), "%d" % k, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK_DARK if is_cur else Color(0.92, 0.92, 0.90))
