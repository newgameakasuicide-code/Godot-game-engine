class_name TouchControls
extends Control
## Multi-touch mobile racing control HUD matching the clean minimal layout:
##   Bottom-Left:  < (A / steer left)   > (D / steer right)
##   Bottom-Right: ^ (W / shift up)
##                 O (SPACE / flip)
##                 v (S / shift down)
## Handles simultaneous multi-touch fingers (plus slide-between-arrows) AND
## desktop mouse click/drag for easy testing without stealing other UI clicks.

signal shift_up_pressed()
signal shift_down_pressed()

var left_down: bool = false
var right_down: bool = false
var flip_down: bool = false
var enabled_on_device: bool = false

var _up_flash: float = 0.0
var _down_flash: float = 0.0
var _hint_up: bool = false
var _hint_down: bool = false
var _time: float = 0.0

# Pointer ID -> button id ("left", "right", "up", "down", "flip").
# Mouse uses pointer id -1.
var _pointers: Dictionary = {}

# Visual rectangles (640x360 virtual coordinates; dynamically anchored in _get_rects()).
const BTN_LEFT_SZ := Vector2(54.0, 54.0)
const BTN_RIGHT_COL_SZ := Vector2(56.0, 46.0)
const HIT_PAD: float = 10.0

const COL_FILL_IDLE := Color(0.08, 0.09, 0.14, 0.34)
const COL_FILL_ACTIVE := Color(0.98, 0.80, 0.14, 0.88)
const COL_OUTLINE := Color(0.06, 0.06, 0.10, 0.94)
const COL_ICON_IDLE := Color(0.98, 0.98, 0.94, 0.94)
const COL_ICON_ACTIVE := Color(0.06, 0.06, 0.10, 1.0)
const COL_GOLD := Color(0.98, 0.80, 0.14, 1.0)
const COL_DOWN_HINT := Color(1.0, 0.44, 0.24, 1.0)


static func is_mobile_device() -> bool:
	return (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	enabled_on_device = is_mobile_device()
	visible = enabled_on_device


func reset_state() -> void:
	_pointers.clear()
	left_down = false
	right_down = false
	flip_down = false
	_up_flash = 0.0
	_down_flash = 0.0
	queue_redraw()


func set_hints(shift_up_hint: bool, shift_down_hint: bool) -> void:
	if _hint_up != shift_up_hint or _hint_down != shift_down_hint:
		_hint_up = shift_up_hint
		_hint_down = shift_down_hint
		queue_redraw()


func _get_rects() -> Dictionary:
	var sz: Vector2 = size if size.x > 10.0 else get_viewport_rect().size
	var w: float = sz.x
	var h: float = sz.y
	# Left side: < and > horizontally aligned along the bottom-left thumb zone.
	var left_y: float = h - 84.0
	var r_left := Rect2(22.0, left_y, BTN_LEFT_SZ.x, BTN_LEFT_SZ.y)
	var r_right := Rect2(92.0, left_y, BTN_LEFT_SZ.x, BTN_LEFT_SZ.y)

	# Right side: vertical column ^ / O / v matching the sketch layout!
	var rx: float = w - 26.0 - BTN_RIGHT_COL_SZ.x
	var r_down := Rect2(rx, h - 56.0, BTN_RIGHT_COL_SZ.x, BTN_RIGHT_COL_SZ.y)
	var r_flip := Rect2(rx, h - 108.0, BTN_RIGHT_COL_SZ.x, BTN_RIGHT_COL_SZ.y)
	var r_up := Rect2(rx, h - 160.0, BTN_RIGHT_COL_SZ.x, BTN_RIGHT_COL_SZ.y)

	return {
		"left": r_left,
		"right": r_right,
		"up": r_up,
		"flip": r_flip,
		"down": r_down,
	}


func _hit_test(screen_pos: Vector2) -> String:
	var rects: Dictionary = _get_rects()
	var order: Array[String] = ["up", "flip", "down", "left", "right"]
	for id in order:
		var r: Rect2 = (rects[id] as Rect2).grow(HIT_PAD)
		if r.has_point(screen_pos):
			return id
	return ""


func _input(event: InputEvent) -> void:
	if not enabled_on_device or not is_visible_in_tree():
		if not _pointers.is_empty():
			reset_state()
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var local_p: Vector2 = get_global_transform().affine_inverse() * st.position
		if st.pressed:
			var hit: String = _hit_test(local_p)
			if hit != "":
				_press_pointer(st.index, hit)
		else:
			_release_pointer(st.index)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _pointers.has(sd.index):
			var local_p: Vector2 = get_global_transform().affine_inverse() * sd.position
			var hit: String = _hit_test(local_p)
			var prev: String = str(_pointers[sd.index])
			if hit != prev:
				_release_pointer(sd.index)
				if hit != "":
					_press_pointer(sd.index, hit)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var local_p: Vector2 = get_global_transform().affine_inverse() * mb.position
			if mb.pressed:
				var hit: String = _hit_test(local_p)
				if hit != "":
					_press_pointer(-1, hit)
			else:
				_release_pointer(-1)
	elif event is InputEventMouseMotion:
		if _pointers.has(-1):
			var mm := event as InputEventMouseMotion
			var local_p: Vector2 = get_global_transform().affine_inverse() * mm.position
			var hit: String = _hit_test(local_p)
			var prev: String = str(_pointers[-1])
			if hit != prev:
				_release_pointer(-1)
				if hit != "":
					_press_pointer(-1, hit)


func _press_pointer(ptr_id: int, btn_id: String) -> void:
	_pointers[ptr_id] = btn_id
	if btn_id == "up":
		_up_flash = 0.16
		shift_up_pressed.emit()
	elif btn_id == "down":
		_down_flash = 0.16
		shift_down_pressed.emit()
	_sync_held_states()
	queue_redraw()


func _release_pointer(ptr_id: int) -> void:
	if _pointers.has(ptr_id):
		_pointers.erase(ptr_id)
		_sync_held_states()
		queue_redraw()


func _sync_held_states() -> void:
	var vals: Array = _pointers.values()
	left_down = vals.has("left")
	right_down = vals.has("right")
	flip_down = vals.has("flip")


func _process(delta: float) -> void:
	_time += delta
	var dirty: bool = false
	if _up_flash > 0.0:
		_up_flash = maxf(0.0, _up_flash - delta)
		dirty = true
	if _down_flash > 0.0:
		_down_flash = maxf(0.0, _down_flash - delta)
		dirty = true
	if (_hint_up or _hint_down) and is_visible_in_tree():
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if not enabled_on_device:
		return
	var rects: Dictionary = _get_rects()
	var blink: bool = (int(_time * 9.0) % 2 == 0)
	var up_active: bool = _pointers.values().has("up") or _up_flash > 0.0
	var down_active: bool = _pointers.values().has("down") or _down_flash > 0.0

	# Left cluster: < (A)  > (D)
	_draw_arrow_btn(rects["left"], "left", left_down, false, COL_GOLD)
	_draw_arrow_btn(rects["right"], "right", right_down, false, COL_GOLD)

	# Right cluster: ^ (W)  O (SPACE)  v (S)
	_draw_arrow_btn(rects["up"], "up", up_active, _hint_up and blink, COL_GOLD)
	_draw_circle_btn(rects["flip"], flip_down)
	_draw_arrow_btn(rects["down"], "down", down_active, _hint_down and blink, COL_DOWN_HINT)


func _draw_frame(rect: Rect2, active: bool, hint_on: bool, hint_col: Color) -> void:
	var fill: Color = COL_FILL_ACTIVE if active else COL_FILL_IDLE
	var border: Color = hint_col if (hint_on and not active) else (Color(0.98, 0.98, 0.94, 0.92) if active else Color(0.94, 0.94, 0.90, 0.56))
	draw_rect(rect.grow(1.0), COL_OUTLINE, true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 2.0)


func _draw_arrow_btn(rect: Rect2, dir: String, active: bool, hint_on: bool, hint_col: Color) -> void:
	_draw_frame(rect, active, hint_on, hint_col)
	var c: Vector2 = rect.get_center().round()
	var icon_col: Color = COL_ICON_ACTIVE if active else (hint_col if hint_on else COL_ICON_IDLE)
	var pts := PackedVector2Array()
	match dir:
		"left":
			pts = PackedVector2Array([c + Vector2(6.0, -13.0), c + Vector2(-8.0, 0.0), c + Vector2(6.0, 13.0)])
		"right":
			pts = PackedVector2Array([c + Vector2(-6.0, -13.0), c + Vector2(8.0, 0.0), c + Vector2(-6.0, 13.0)])
		"up":
			pts = PackedVector2Array([c + Vector2(-13.0, 6.0), c + Vector2(0.0, -7.0), c + Vector2(13.0, 6.0)])
		"down":
			pts = PackedVector2Array([c + Vector2(-13.0, -6.0), c + Vector2(0.0, 7.0), c + Vector2(13.0, -6.0)])
	# Crisp dark shadow stroke under the chevron so it reads razor-sharp!
	if not active:
		var shadow_pts := PackedVector2Array()
		for p in pts:
			shadow_pts.append(p + Vector2(1.0, 1.0))
		draw_polyline(shadow_pts, COL_OUTLINE, 4.5, false)
	draw_polyline(pts, icon_col, 3.2, false)


func _draw_circle_btn(rect: Rect2, active: bool) -> void:
	_draw_frame(rect, active, false, COL_GOLD)
	var c: Vector2 = rect.get_center().round()
	var icon_col: Color = COL_ICON_ACTIVE if active else COL_ICON_IDLE
	if not active:
		draw_arc(c + Vector2(1.0, 1.0), 11.5, 0.0, TAU, 24, COL_OUTLINE, 4.5)
	draw_arc(c, 11.5, 0.0, TAU, 24, icon_col, 3.2)
