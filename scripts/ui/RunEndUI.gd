class_name RunEndUI
extends CanvasLayer

signal new_run_requested
signal return_to_hub_requested
signal return_to_title_requested

const OPEN_GUARD_MS := 1500
const HOLD_RETRY_DUR := 0.45

var _title_lbl: Label
var _stats_lbl: Label
var _hub_btn: Button
var _retry_btn: Button
var _title_btn: Button
var _hint_lbl: Label
var _last_victory: bool = false
var _last_summary: Dictionary = {}
var _open_ms: int = 0
var _hold_retry_sec: float = 0.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible and not _last_summary.is_empty():
			_render()
	)
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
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
	panel.custom_minimum_size = Vector2(660, 540)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.16, 0.96)
	st.border_color = Color(1.0, 0.72, 0.56, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 34
	st.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.65))
	vb.add_child(_title_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_lbl.custom_minimum_size = Vector2(580, 0)
	_stats_lbl.add_theme_font_size_override("font_size", 19)
	_stats_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.96))
	vb.add_child(_stats_lbl)

	_hub_btn = Button.new()
	_hub_btn.text = LocaleManager.t("ui.run_end.return_hub", "Return to Haven")
	_hub_btn.custom_minimum_size = Vector2(280, 48)
	_hub_btn.pressed.connect(func():
		if Time.get_ticks_msec() - _open_ms < OPEN_GUARD_MS:
			return
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "return_hub" })
		visible = false
		return_to_hub_requested.emit()
	)
	vb.add_child(_hub_btn)

	_retry_btn = Button.new()
	_retry_btn.text = LocaleManager.t("ui.run_end.retry", "Reborn — New Run")
	_retry_btn.custom_minimum_size = Vector2(280, 46)
	_retry_btn.pressed.connect(func():
		if Time.get_ticks_msec() - _open_ms < OPEN_GUARD_MS:
			return
		AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
		DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "retry" })
		visible = false
		new_run_requested.emit()
	)
	vb.add_child(_retry_btn)

	_title_btn = Button.new()
	_title_btn.text = LocaleManager.t("ui.run_end.return_title", "Return to Title")
	_title_btn.custom_minimum_size = Vector2(280, 44)
	_title_btn.pressed.connect(func():
		if Time.get_ticks_msec() - _open_ms < OPEN_GUARD_MS:
			return
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "return_title" })
		visible = false
		return_to_title_requested.emit()
	)
	vb.add_child(_title_btn)

	_hub_btn.focus_neighbor_bottom = _retry_btn.get_path()
	_retry_btn.focus_neighbor_top = _hub_btn.get_path()
	_retry_btn.focus_neighbor_bottom = _title_btn.get_path()
	_title_btn.focus_neighbor_top = _retry_btn.get_path()

	_hint_lbl = Label.new()
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 15)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88, 0.78))
	vb.add_child(_hint_lbl)


func _render() -> void:
	_title_lbl.text = LocaleManager.t("ui.run_end.victory" if _last_victory else "ui.run_end.defeat")
	var mode_tag := LocaleManager.t("ui.run_end.mode_standard", "Standard Run")
	if GameState.is_boss_rush:
		mode_tag = LocaleManager.t("ui.run_end.mode_boss_rush", "Boss Rush")
	elif GameState.is_daily_run:
		mode_tag = LocaleManager.tf("ui.run_end.mode_daily_fmt", [GameState.daily_date_str], "Astral Trial • %s")
	var relic_arr: Array = _last_summary.get("relics", [])
	var base_stats := LocaleManager.tf("ui.run_end.stats_fmt", [
		int(_last_summary.get("depth", 1)),
		int(_last_summary.get("rooms_cleared", 0)),
		int(_last_summary.get("kills", 0)),
		int(_last_summary.get("motes_earned", 0)),
		int(_last_summary.get("bank_motes", 0)),
		relic_arr.size(),
	])
	var secs := int(round(maxf(0.0, float(_last_summary.get("elapsed_sec", GameState.run_elapsed_sec)))))
	var time_str := "%02d:%02d" % [int(secs / 60), secs % 60]
	var wid := String(_last_summary.get("weapon_id", GameState.current_weapon_id))
	var wtier := int(_last_summary.get("weapon_tier", GameState.current_weapon_tier))
	var wname := LocaleManager.entity_field("weapons", wid, "name", String(_last_summary.get("weapon", wid))) + GameState.get_weapon_tier_suffix(wtier)
	var r_names: Array[String] = []
	for r_item in relic_arr:
		if r_item is Dictionary:
			var r_dict := r_item as Dictionary
			var rid := String(r_dict.get("id", ""))
			r_names.append(LocaleManager.entity_field("relics", rid, "name", String(r_dict.get("name", rid))))
	var relics_str := " · ".join(r_names) if not r_names.is_empty() else LocaleManager.t("ui.run_end.no_relics", "None")
	var details := LocaleManager.tf("ui.run_end.details_fmt", [time_str, wname, relics_str], "Time: %s  •  Weapon: %s\nRelics: %s")
	if _last_victory:
		_stats_lbl.text = "%s\n%s\n\n%s\n\n%s" % [mode_tag, base_stats, details, LocaleManager.t("ui.run_end.credits", "Project Knight  •  Created with Godot 4.8\nThank you for playing!")]
	else:
		var src_id := String(_last_summary.get("last_damage_source", GameState.last_damage_source))
		var src_clean := src_id.replace("_voltaic", "")
		var src_name := ""
		if src_clean != "" and LocaleManager.has_key("enemies.%s.name" % src_clean):
			src_name = LocaleManager.t("enemies.%s.name" % src_clean)
		elif src_clean != "" and LocaleManager.has_key("ui.run_end.source_%s" % src_clean):
			src_name = LocaleManager.t("ui.run_end.source_%s" % src_clean)
		else:
			src_name = LocaleManager.t("ui.run_end.source_unknown", "Unknown")
		var cause_line := LocaleManager.tf("ui.run_end.defeated_by_fmt", [src_name], "Defeated by: %s")
		_stats_lbl.text = "%s\n%s\n\n%s\n%s" % [mode_tag, base_stats, cause_line, details]
	_hub_btn.text = LocaleManager.t("ui.run_end.return_hub", "Return to Haven")
	_retry_btn.text = LocaleManager.t("ui.run_end.retry", "Reborn — New Run")
	_title_btn.text = LocaleManager.t("ui.run_end.return_title", "Return to Title")
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()


func open_summary(victory: bool, summary: Dictionary) -> void:
	_last_victory = victory
	_last_summary = summary.duplicate()
	_open_ms = Time.get_ticks_msec()
	_hold_retry_sec = 0.0
	_render()
	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "open", "item_id": "victory" if victory else "defeat" })
	_hub_btn.grab_focus()


func _process(delta: float) -> void:
	if not visible or _retry_btn == null:
		return
	var elapsed_ms := Time.get_ticks_msec() - _open_ms
	if elapsed_ms < OPEN_GUARD_MS:
		_hold_retry_sec = 0.0
		return
	if _retry_btn.has_focus() and Input.is_action_pressed("ui_accept"):
		_hold_retry_sec += delta
		var pct := int(clampf(_hold_retry_sec / HOLD_RETRY_DUR, 0.0, 1.0) * 100.0)
		_retry_btn.text = LocaleManager.tf("ui.run_end.hold_retry_fmt", [InputDeviceTracker.get_prompt("jump"), pct], "Hold %s to Restart (%d%%)")
		if _hold_retry_sec >= HOLD_RETRY_DUR:
			_hold_retry_sec = 0.0
			AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
			DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "retry_hold" })
			visible = false
			new_run_requested.emit()
	elif _hold_retry_sec > 0.0:
		_hold_retry_sec = 0.0
		_retry_btn.text = LocaleManager.t("ui.run_end.retry", "Reborn — New Run")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if Time.get_ticks_msec() - _open_ms < OPEN_GUARD_MS:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			return
	if _retry_btn != null and _retry_btn.has_focus() and event.is_action_pressed("ui_accept") and not (event is InputEventMouseButton):
		# Keyboard/gamepad restart uses hold-to-confirm in _process() to prevent mash-skipping
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "cancel" })
		visible = false
		return_to_title_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "run_end", "action": "focus_rescue" })
			_hub_btn.grab_focus()
			get_viewport().set_input_as_handled()
