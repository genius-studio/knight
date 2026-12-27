class_name ConfirmChoiceUI
extends CanvasLayer

signal confirmed
signal cancelled

var _title_lbl: Label
var _body_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button
var _hint_lbl: Label
var _open_ms: int = 0


func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)
	LocaleManager.locale_changed.connect(func(_l):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)


func _build_ui() -> void:
	var serif := LocaleManager.get_ui_font(true)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.03, 0.06, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 260)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.04, 0.14, 0.96)
	st.border_color = Color(1.0, 0.42, 0.92, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 28
	st.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", serif)
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.96))
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 16)
	_body_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.96))
	vb.add_child(_body_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 24)
	vb.add_child(btns)

	_confirm_btn = Button.new()
	_confirm_btn.custom_minimum_size = Vector2(180, 44)
	_confirm_btn.add_theme_font_override("font", serif)
	_confirm_btn.pressed.connect(func():
		DebugLogger.log_event("ui_modal", { "modal": "confirm", "action": "confirm" })
		visible = false
		confirmed.emit()
	)
	btns.add_child(_confirm_btn)

	_cancel_btn = Button.new()
	_cancel_btn.custom_minimum_size = Vector2(180, 44)
	_cancel_btn.add_theme_font_override("font", serif)
	_cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "confirm", "action": "cancel" })
		visible = false
		cancelled.emit()
	)
	btns.add_child(_cancel_btn)

	_confirm_btn.focus_neighbor_right = _cancel_btn.get_path()
	_cancel_btn.focus_neighbor_left = _confirm_btn.get_path()

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.80))
	vb.add_child(_hint_lbl)


func open_confirm(title: String, body: String, confirm_label: String, cancel_label: String) -> void:
	_open_ms = Time.get_ticks_msec()
	_title_lbl.text = title
	_body_lbl.text = body
	_confirm_btn.text = confirm_label
	_cancel_btn.text = cancel_label
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	visible = true
	_cancel_btn.call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if Time.get_ticks_msec() - _open_ms < 400:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "confirm", "action": "cancel" })
		visible = false
		cancelled.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "confirm", "action": "focus_rescue" })
			_cancel_btn.grab_focus()
			get_viewport().set_input_as_handled()
