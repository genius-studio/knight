class_name RunEndUI
extends CanvasLayer

signal new_run_requested

var _title_lbl: Label
var _stats_lbl: Label
var _retry_btn: Button
var _last_victory: bool = false
var _last_summary: Dictionary = {}


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible and not _last_summary.is_empty():
			_render()
	)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.04, 0.08, 0.84)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 390)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.16, 0.96)
	st.border_color = Color(1.0, 0.72, 0.56, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 34
	st.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.65))
	vb.add_child(_title_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 20)
	_stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.96))
	vb.add_child(_stats_lbl)

	_retry_btn = Button.new()
	_retry_btn.text = LocaleManager.t("ui.run_end.retry", "Reborn — New Run")
	_retry_btn.custom_minimum_size = Vector2(260, 48)
	_retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		visible = false
		new_run_requested.emit()
	)
	vb.add_child(_retry_btn)


func _render() -> void:
	_title_lbl.text = LocaleManager.t("ui.run_end.victory" if _last_victory else "ui.run_end.defeat")
	_stats_lbl.text = LocaleManager.tf("ui.run_end.stats_fmt", [
		int(_last_summary.get("depth", 1)),
		int(_last_summary.get("rooms_cleared", 0)),
		int(_last_summary.get("kills", 0)),
		int(_last_summary.get("motes_earned", 0)),
		int(_last_summary.get("bank_motes", 0)),
		(_last_summary.get("relics", []) as Array).size(),
	])
	_retry_btn.text = LocaleManager.t("ui.run_end.retry", "Reborn — New Run")


func open_summary(victory: bool, summary: Dictionary) -> void:
	_last_victory = victory
	_last_summary = summary.duplicate()
	_render()
	visible = true
	_retry_btn.call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			_retry_btn.call_deferred("grab_focus")
			get_viewport().set_input_as_handled()
