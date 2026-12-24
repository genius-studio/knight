class_name TouchControlsUI
extends CanvasLayer

var _root: Control
var _gameplay_active: bool = false
var _held_actions: Dictionary = {}
var _stick_touch_idx: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
var _stick_knob: Vector2 = Vector2.ZERO
var _stick_zone: Control
var _stick_visual: Control
var _buttons: Array[Dictionary] = []


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	SafeAreaLayout.apply_safe_margins(_root, get_viewport())
	get_viewport().size_changed.connect(func():
		if _root != null:
			SafeAreaLayout.apply_safe_margins(_root, get_viewport())
	)
	InputDeviceTracker.device_changed.connect(func(_d): _sync_visibility())
	_sync_visibility()


func set_gameplay_active(active: bool) -> void:
	_gameplay_active = active
	_sync_visibility()


func _sync_visibility() -> void:
	var show_touch := _gameplay_active and (InputDeviceTracker.is_touch() or (SafeAreaLayout.is_mobile_os() and not InputDeviceTracker.is_gamepad()))
	if visible != show_touch:
		visible = show_touch
		if not visible:
			_release_all()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Left half: floating virtual thumbstick zone (move_left/right/up/down)
	_stick_zone = Control.new()
	_stick_zone.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_zone.offset_left = 20
	_stick_zone.offset_top = -420
	_stick_zone.offset_right = 460
	_stick_zone.offset_bottom = -20
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stick_zone)

	_stick_visual = _ThumbstickRing.new()
	_stick_visual.position = Vector2(180, -180)
	_stick_visual.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_visual.offset_left = 110
	_stick_visual.offset_top = -250
	_stick_visual.offset_right = 270
	_stick_visual.offset_bottom = -90
	_stick_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stick_visual)

	# Right side: ergonomic translucent action button cluster + top-right Pause button
	var defs := [
		{ "action": "attack", "label": "ATK", "col": Color(0.55, 0.96, 1.0, 0.55), "off": Vector2(-210, -170), "size": 106.0 },
		{ "action": "jump", "label": "JMP", "col": Color(0.76, 0.98, 0.84, 0.55), "off": Vector2(-105, -245), "size": 98.0 },
		{ "action": "dash", "label": "DSH", "col": Color(0.72, 0.58, 1.0, 0.55), "off": Vector2(-315, -105), "size": 86.0 },
		{ "action": "pogo_attack", "label": "↓ATK", "col": Color(1.0, 0.86, 0.48, 0.55), "off": Vector2(-115, -125), "size": 82.0 },
		{ "action": "skill", "label": "SPL", "col": Color(0.42, 0.88, 1.0, 0.55), "off": Vector2(-280, -280), "size": 80.0 },
		{ "action": "heal", "label": "HEAL", "col": Color(0.48, 1.0, 0.72, 0.52), "off": Vector2(-165, -345), "size": 72.0 },
		{ "action": "interact", "label": "USE", "col": Color(1.0, 0.92, 0.62, 0.50), "off": Vector2(-395, -200), "size": 72.0 },
		{ "action": "pause", "label": "II", "col": Color(0.86, 0.92, 0.96, 0.45), "off": Vector2(-84, 42), "size": 58.0, "top": true },
	]
	for d in defs:
		var btn := Button.new()
		btn.text = String(d["label"])
		var sz := float(d["size"])
		var off: Vector2 = d["off"]
		if bool(d.get("top", false)):
			btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			btn.offset_left = off.x - sz * 0.5
			btn.offset_right = off.x + sz * 0.5
			btn.offset_top = off.y - sz * 0.5
			btn.offset_bottom = off.y + sz * 0.5
		else:
			btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			btn.offset_left = off.x - sz * 0.5
			btn.offset_right = off.x + sz * 0.5
			btn.offset_top = off.y - sz * 0.5
			btn.offset_bottom = off.y + sz * 0.5
		btn.focus_mode = Control.FOCUS_NONE
		var col: Color = d["col"]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.03, 0.09, 0.16, 0.42)
		st.border_color = col
		st.set_border_width_all(2)
		st.set_corner_radius_all(int(sz * 0.5))
		var st_p := st.duplicate() as StyleBoxFlat
		st_p.bg_color = Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.68)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("pressed", st_p)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0, 0.90))
		var act := String(d["action"])
		btn.button_down.connect(func(): _set_action(act, true))
		btn.button_up.connect(func(): _set_action(act, false))
		_root.add_child(btn)
		_buttons.append({ "btn": btn, "action": act })


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var sz := get_viewport().get_visible_rect().size
		if st.pressed and _stick_touch_idx == -1 and st.position.x < sz.x * 0.44 and st.position.y > sz.y * 0.28:
			_stick_touch_idx = st.index
			_stick_origin = st.position
			_stick_knob = Vector2.ZERO
			_update_stick_visual()
		elif not st.pressed and st.index == _stick_touch_idx:
			_stick_touch_idx = -1
			_stick_knob = Vector2.ZERO
			_apply_stick_actions(Vector2.ZERO)
			_update_stick_visual()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_idx:
			var delta := (sd.position - _stick_origin).limit_length(74.0)
			_stick_knob = delta
			_apply_stick_actions(delta / 74.0)
			_update_stick_visual()


func _apply_stick_actions(norm: Vector2) -> void:
	_set_action("move_left", norm.x < -0.28)
	_set_action("move_right", norm.x > 0.28)
	_set_action("move_up", norm.y < -0.42)
	_set_action("move_down", norm.y > 0.42)


func _update_stick_visual() -> void:
	if _stick_visual != null and _stick_visual.has_method("set_knob"):
		_stick_visual.set_knob(_stick_knob, _stick_touch_idx != -1)


func _set_action(action: String, pressed: bool) -> void:
	if not InputMap.has_action(action):
		return
	var was := bool(_held_actions.get(action, false))
	if was == pressed:
		return
	_held_actions[action] = pressed
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_all() -> void:
	_stick_touch_idx = -1
	_stick_knob = Vector2.ZERO
	_update_stick_visual()
	for act in _held_actions.keys():
		if bool(_held_actions[act]) and InputMap.has_action(String(act)):
			Input.action_release(String(act))
	_held_actions.clear()


class _ThumbstickRing extends Control:
	var _knob: Vector2 = Vector2.ZERO
	var _active: bool = false

	func set_knob(v: Vector2, active: bool) -> void:
		_knob = v
		_active = active
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.46
		var ring_a := 0.55 if _active else 0.28
		draw_circle(c, r, Color(0.03, 0.09, 0.16, 0.26 if _active else 0.14))
		draw_arc(c, r, 0.0, TAU, 36, Color(0.55, 0.96, 1.0, ring_a), 2.5, true)
		draw_circle(c + _knob * 0.65, r * 0.36, Color(0.62, 0.96, 1.0, 0.52 if _active else 0.28))
