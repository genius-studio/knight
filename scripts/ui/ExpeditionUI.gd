class_name ExpeditionUI
extends CanvasLayer

signal standard_requested
signal daily_requested
signal boss_rush_requested
signal closed

var _title_lbl: Label
var _subtitle_lbl: Label
var _standard_btn: Button
var _asc_btn: Button
var _daily_btn: Button
var _boss_rush_btn: Button
var _cancel_btn: Button
var _hint_lbl: Label


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible:
			_refresh()
	)
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.04, 0.08, 0.80)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 460)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.16, 0.96)
	st.border_color = Color(0.45, 0.98, 0.88, 0.90)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 30
	st.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 34)
	_title_lbl.add_theme_color_override("font_color", Color(0.76, 1.0, 0.94))
	vb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 17)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.92, 0.86))
	vb.add_child(_subtitle_lbl)

	_standard_btn = Button.new()
	_standard_btn.custom_minimum_size = Vector2(420, 50)
	_standard_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "standard" })
		visible = false
		standard_requested.emit()
	)
	vb.add_child(_standard_btn)

	_asc_btn = Button.new()
	_asc_btn.custom_minimum_size = Vector2(420, 44)
	_asc_btn.pressed.connect(func():
		if GameState.max_ascension_unlocked <= 0:
			AudioManager.play_sfx("ui_move", -7.0, 0.0, 0.82)
			return
		var next_asc := (GameState.ascension_level + 1) % (GameState.max_ascension_unlocked + 1)
		GameState.set_ascension(next_asc)
		AudioManager.play_sfx("ui_move", -3.0, 0.05)
		_refresh()
	)
	vb.add_child(_asc_btn)

	_daily_btn = Button.new()
	_daily_btn.custom_minimum_size = Vector2(420, 46)
	_daily_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "daily" })
		visible = false
		daily_requested.emit()
	)
	vb.add_child(_daily_btn)

	_boss_rush_btn = Button.new()
	_boss_rush_btn.custom_minimum_size = Vector2(420, 46)
	_boss_rush_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "boss_rush" })
		visible = false
		boss_rush_requested.emit()
	)
	vb.add_child(_boss_rush_btn)

	_cancel_btn = Button.new()
	_cancel_btn.custom_minimum_size = Vector2(420, 44)
	_cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "cancel" })
		visible = false
		closed.emit()
	)
	vb.add_child(_cancel_btn)

	var btns: Array[Button] = [_standard_btn, _asc_btn, _daily_btn, _boss_rush_btn, _cancel_btn]
	for i in range(btns.size()):
		if i > 0:
			btns[i].focus_neighbor_top = btns[i - 1].get_path()
		if i < btns.size() - 1:
			btns[i].focus_neighbor_bottom = btns[i + 1].get_path()

	_hint_lbl = Label.new()
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 15)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88, 0.78))
	vb.add_child(_hint_lbl)


func _refresh() -> void:
	_title_lbl.text = LocaleManager.t("ui.expedition.title", "EXPEDITION GATE")
	_subtitle_lbl.text = LocaleManager.t("ui.expedition.subtitle", "Choose your path beyond Lantern Haven")
	if GameState.ascension_level > 0:
		_standard_btn.text = LocaleManager.tf("ui.expedition.standard_fmt", [GameState.ascension_level], "Standard Adventure (Ascension %d)")
	else:
		_standard_btn.text = LocaleManager.t("ui.expedition.standard", "Standard Adventure")
	if GameState.max_ascension_unlocked > 0:
		_asc_btn.text = LocaleManager.tf("ui.expedition.asc_fmt", [GameState.ascension_level, GameState.max_ascension_unlocked], "Ascension Tier: %d / %d")
		_asc_btn.disabled = false
		_asc_btn.modulate = Color(1.0, 0.94, 0.72, 1.0)
	else:
		_asc_btn.text = LocaleManager.t("ui.expedition.asc_locked", "Ascension Tier: 0 (Clear Act 3 to Unlock)")
		_asc_btn.disabled = true
		_asc_btn.modulate = Color(0.68, 0.76, 0.82, 0.72)
	var info := GameState.get_daily_seed_info()
	_daily_btn.text = LocaleManager.tf("ui.expedition.daily_fmt", [String(info.get("date", ""))], "Astral Trial (%s)")
	_boss_rush_btn.text = LocaleManager.t("ui.expedition.boss_rush", "Boss Rush (6-Boss Gauntlet)")
	_cancel_btn.text = LocaleManager.t("ui.expedition.cancel", "Stay in Haven")
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()


func open_expedition() -> void:
	_refresh()
	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "open" })
	_standard_btn.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "cancel" })
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "expedition", "action": "focus_rescue" })
			_standard_btn.grab_focus()
			get_viewport().set_input_as_handled()
