class_name PauseUI
extends CanvasLayer

signal resumed
signal restart_requested
signal return_to_title_requested
signal codex_requested
signal quit_requested

var _title_lbl: Label
var _tab_general_btn: Button
var _tab_controls_btn: Button
var _tab_display_btn: Button
var _general_page: VBoxContainer
var _controls_page: VBoxContainer
var _display_page: VBoxContainer
var _win_mode_btn: Button
var _res_btn: Button
var _vsync_btn: Button
var _fps_btn: Button
var _quality_btn: Button
var _reduce_flash_btn: Button
var _rumble_btn: Button
var _contrast_btn: Button
var _title_only_mode: bool = false
var _active_tab: int = 0
var _master_lbl: Label
var _music_lbl: Label
var _sfx_lbl: Label
var _assist_title_lbl: Label
var _dmg_lbl: Label
var _spd_lbl: Label
var _shake_lbl: Label
var _hitstop_lbl: Label
var _rebind_title_lbl: Label
var _bind_mode: String = "keyboard"
var _bind_kb_btn: Button
var _bind_pad_btn: Button
var _reset_keys_btn: Button
var _rebind_btns: Dictionary = {}
var _rebinding_action: String = ""
var _lang_btn: Button
var _codex_btn: Button
var _resume_btn: Button
var _restart_btn: Button
var _title_btn: Button
var _quit_btn: Button
var _controls_lbl: Label


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	InputDeviceTracker.device_changed.connect(func(_d): _update_locale_text())
	LocaleManager.locale_changed.connect(func(_l): _update_locale_text())
	SettingsManager.bindings_changed.connect(func(): _update_locale_text())


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventJoypadButton and event.pressed and _rebinding_action == "":
		var jbtn := (event as InputEventJoypadButton).button_index
		if jbtn == JOY_BUTTON_LEFT_SHOULDER:
			_active_tab = (_active_tab + 2) % 3
			AudioManager.play_sfx("ui_move", -4.0, 0.03)
			_update_tab_state()
			get_viewport().set_input_as_handled()
			return
		elif jbtn == JOY_BUTTON_RIGHT_SHOULDER:
			_active_tab = (_active_tab + 1) % 3
			AudioManager.play_sfx("ui_move", -4.0, 0.03)
			_update_tab_state()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and _rebinding_action == "":
		var kcode := (event as InputEventKey).physical_keycode
		if kcode == KEY_BRACKETLEFT:
			_active_tab = (_active_tab + 2) % 3
			AudioManager.play_sfx("ui_move", -4.0, 0.03)
			_update_tab_state()
			get_viewport().set_input_as_handled()
			return
		elif kcode == KEY_BRACKETRIGHT:
			_active_tab = (_active_tab + 1) % 3
			AudioManager.play_sfx("ui_move", -4.0, 0.03)
			_update_tab_state()
			get_viewport().set_input_as_handled()
			return
	if _rebinding_action == "":
		if event.is_action_pressed("ui_cancel"):
			AudioManager.play_sfx("ui_move", -4.0, 0.0)
			DebugLogger.log_event("ui_modal", { "modal": "pause", "action": "cancel" })
			visible = false
			resumed.emit()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
			var focused := get_viewport().gui_get_focus_owner()
			if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
				DebugLogger.log_event("ui_modal", { "modal": "pause", "action": "focus_rescue" })
				_resume_btn.grab_focus()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_ESCAPE:
			_rebinding_action = ""
			_update_locale_text()
			get_viewport().set_input_as_handled()
			return
		if _bind_mode == "keyboard" and kev.physical_keycode != 0:
			SettingsManager.rebind_key(_rebinding_action, int(kev.physical_keycode))
			AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
			_rebinding_action = ""
			_update_locale_text()
			get_viewport().set_input_as_handled()
			return
	if _bind_mode == "gamepad":
		if event is InputEventJoypadButton and event.pressed:
			var bev := event as InputEventJoypadButton
			if bev.button_index != JOY_BUTTON_START:
				SettingsManager.rebind_gamepad(_rebinding_action, { "type": "button", "index": int(bev.button_index) })
				AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
			_rebinding_action = ""
			_update_locale_text()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadMotion:
			var mev := event as InputEventJoypadMotion
			if (mev.axis == JOY_AXIS_TRIGGER_LEFT or mev.axis == JOY_AXIS_TRIGGER_RIGHT) and mev.axis_value > 0.55:
				SettingsManager.rebind_gamepad(_rebinding_action, { "type": "axis", "axis": int(mev.axis), "dir": 1 })
				AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
				_rebinding_action = ""
				_update_locale_text()
				get_viewport().set_input_as_handled()
				return


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.045, 0.085, 0.82)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 560)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.11, 0.17, 0.96)
	st.border_color = Color(0.45, 0.96, 0.90, 0.85)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.content_margin_left = 30
	st.content_margin_right = 30
	st.content_margin_top = 22
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.88))
	vb.add_child(_title_lbl)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	vb.add_child(tabs)

	_tab_general_btn = Button.new()
	_tab_general_btn.custom_minimum_size = Vector2(180, 34)
	_tab_general_btn.pressed.connect(func(): _active_tab = 0; _update_tab_state())
	tabs.add_child(_tab_general_btn)

	_tab_controls_btn = Button.new()
	_tab_controls_btn.custom_minimum_size = Vector2(180, 34)
	_tab_controls_btn.pressed.connect(func(): _active_tab = 1; _update_tab_state())
	tabs.add_child(_tab_controls_btn)

	_tab_display_btn = Button.new()
	_tab_display_btn.custom_minimum_size = Vector2(180, 34)
	_tab_display_btn.pressed.connect(func(): _active_tab = 2; _update_tab_state())
	tabs.add_child(_tab_display_btn)

	# Tab 0: Volumes, Assist & Feel, Language, Codex
	_general_page = VBoxContainer.new()
	_general_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_general_page.add_theme_constant_override("separation", 7)
	vb.add_child(_general_page)

	var r_master := _make_slider_row(0.0, 1.0, AudioManager.master_volume, func(v): AudioManager.set_volumes(v, AudioManager.bgm_volume, AudioManager.sfx_volume))
	_master_lbl = r_master["label"] as Label
	_general_page.add_child(r_master["row"] as HBoxContainer)
	var r_music := _make_slider_row(0.0, 1.0, AudioManager.bgm_volume, func(v): AudioManager.set_volumes(AudioManager.master_volume, v, AudioManager.sfx_volume))
	_music_lbl = r_music["label"] as Label
	_general_page.add_child(r_music["row"] as HBoxContainer)
	var r_sfx := _make_slider_row(0.0, 1.0, AudioManager.sfx_volume, func(v): AudioManager.set_volumes(AudioManager.master_volume, AudioManager.bgm_volume, v))
	_sfx_lbl = r_sfx["label"] as Label
	_general_page.add_child(r_sfx["row"] as HBoxContainer)

	_assist_title_lbl = Label.new()
	_assist_title_lbl.add_theme_font_size_override("font_size", 15)
	_assist_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
	_general_page.add_child(_assist_title_lbl)

	var r_dmg := _make_slider_row(0.5, 1.0, SettingsManager.assist_damage_mult, func(v): SettingsManager.set_assist(v, SettingsManager.assist_enemy_speed, SettingsManager.shake_scale, SettingsManager.hitstop_scale))
	_dmg_lbl = r_dmg["label"] as Label
	_general_page.add_child(r_dmg["row"] as HBoxContainer)
	var r_spd := _make_slider_row(0.7, 1.0, SettingsManager.assist_enemy_speed, func(v): SettingsManager.set_assist(SettingsManager.assist_damage_mult, v, SettingsManager.shake_scale, SettingsManager.hitstop_scale))
	_spd_lbl = r_spd["label"] as Label
	_general_page.add_child(r_spd["row"] as HBoxContainer)
	var r_shake := _make_slider_row(0.0, 1.0, SettingsManager.shake_scale, func(v): SettingsManager.set_assist(SettingsManager.assist_damage_mult, SettingsManager.assist_enemy_speed, v, SettingsManager.hitstop_scale))
	_shake_lbl = r_shake["label"] as Label
	_general_page.add_child(r_shake["row"] as HBoxContainer)
	var r_hs := _make_slider_row(0.0, 1.0, SettingsManager.hitstop_scale, func(v): SettingsManager.set_assist(SettingsManager.assist_damage_mult, SettingsManager.assist_enemy_speed, SettingsManager.shake_scale, v))
	_hitstop_lbl = r_hs["label"] as Label
	_general_page.add_child(r_hs["row"] as HBoxContainer)

	var btn_row1 := HBoxContainer.new()
	btn_row1.add_theme_constant_override("separation", 10)
	_general_page.add_child(btn_row1)

	_lang_btn = Button.new()
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_btn.custom_minimum_size = Vector2(0, 36)
	_lang_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		LocaleManager.toggle_locale()
	)
	btn_row1.add_child(_lang_btn)

	_codex_btn = Button.new()
	_codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_btn.custom_minimum_size = Vector2(0, 36)
	_codex_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
		codex_requested.emit()
	)
	btn_row1.add_child(_codex_btn)

	# Tab 1: Keybindings + Reset + Dynamic Controls Reference Card
	_controls_page = VBoxContainer.new()
	_controls_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_controls_page.add_theme_constant_override("separation", 10)
	vb.add_child(_controls_page)

	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 12)
	_controls_page.add_child(mode_row)

	_bind_kb_btn = Button.new()
	_bind_kb_btn.custom_minimum_size = Vector2(180, 32)
	_bind_kb_btn.pressed.connect(func():
		_bind_mode = "keyboard"
		_rebinding_action = ""
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	mode_row.add_child(_bind_kb_btn)

	_bind_pad_btn = Button.new()
	_bind_pad_btn.custom_minimum_size = Vector2(180, 32)
	_bind_pad_btn.pressed.connect(func():
		_bind_mode = "gamepad"
		_rebinding_action = ""
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	mode_row.add_child(_bind_pad_btn)

	_rebind_title_lbl = Label.new()
	_rebind_title_lbl.add_theme_font_size_override("font_size", 15)
	_rebind_title_lbl.add_theme_color_override("font_color", Color(0.64, 0.96, 1.0))
	_controls_page.add_child(_rebind_title_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 5)
	_controls_page.add_child(grid)
	for act in ["move_left", "move_right", "move_up", "move_down", "attack", "pogo_attack", "jump", "dash", "skill", "heal", "interact", "swap_weapon", "toggle_map"]:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(200, 30)
		b.pressed.connect(func():
			_rebinding_action = act
			_update_locale_text()
		)
		grid.add_child(b)
		_rebind_btns[act] = b

	_reset_keys_btn = Button.new()
	_reset_keys_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_keys_btn.custom_minimum_size = Vector2(200, 30)
	_reset_keys_btn.pressed.connect(func():
		if _bind_mode == "gamepad":
			SettingsManager.reset_gamepad_bindings()
		else:
			SettingsManager.reset_key_bindings()
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
	)
	grid.add_child(_reset_keys_btn)

	var ctrl_panel := PanelContainer.new()
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.02, 0.06, 0.11, 0.85)
	cst.border_color = Color(0.32, 0.68, 0.72, 0.48)
	cst.set_border_width_all(1)
	cst.set_corner_radius_all(8)
	cst.content_margin_left = 14
	cst.content_margin_right = 14
	cst.content_margin_top = 10
	cst.content_margin_bottom = 10
	ctrl_panel.add_theme_stylebox_override("panel", cst)
	_controls_lbl = Label.new()
	_controls_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_lbl.add_theme_font_size_override("font_size", 14)
	_controls_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 0.96))
	ctrl_panel.add_child(_controls_lbl)
	_controls_page.add_child(ctrl_panel)

	# Tab 2: Display & Accessibility
	_display_page = VBoxContainer.new()
	_display_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_display_page.add_theme_constant_override("separation", 12)
	vb.add_child(_display_page)

	_win_mode_btn = Button.new()
	_win_mode_btn.custom_minimum_size = Vector2(0, 40)
	_win_mode_btn.pressed.connect(func():
		var modes: Array[String] = ["windowed", "borderless", "fullscreen"]
		var next := modes[(modes.find(SettingsManager.window_mode) + 1) % modes.size()]
		SettingsManager.set_video(next, SettingsManager.vsync_enabled, SettingsManager.fps_cap, SettingsManager.colorblind_high_contrast)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_win_mode_btn)

	_res_btn = Button.new()
	_res_btn.custom_minimum_size = Vector2(0, 40)
	_res_btn.pressed.connect(func():
		var idx := SettingsManager.WINDOW_RESOLUTIONS.find(SettingsManager.window_resolution)
		var next := SettingsManager.WINDOW_RESOLUTIONS[(idx + 1) % SettingsManager.WINDOW_RESOLUTIONS.size()]
		SettingsManager.set_resolution(next)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_res_btn)

	_vsync_btn = Button.new()
	_vsync_btn.custom_minimum_size = Vector2(0, 40)
	_vsync_btn.pressed.connect(func():
		SettingsManager.set_video(SettingsManager.window_mode, not SettingsManager.vsync_enabled, SettingsManager.fps_cap, SettingsManager.colorblind_high_contrast)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_vsync_btn)

	_fps_btn = Button.new()
	_fps_btn.custom_minimum_size = Vector2(0, 40)
	_fps_btn.pressed.connect(func():
		var caps: Array[int] = [0, 60, 120]
		var next := caps[(caps.find(SettingsManager.fps_cap) + 1) % caps.size()]
		SettingsManager.set_video(SettingsManager.window_mode, SettingsManager.vsync_enabled, next, SettingsManager.colorblind_high_contrast)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_fps_btn)

	_quality_btn = Button.new()
	_quality_btn.custom_minimum_size = Vector2(0, 40)
	_quality_btn.pressed.connect(func():
		var tiers: Array[String] = ["high", "medium", "low"]
		var next := tiers[(tiers.find(SettingsManager.graphics_quality) + 1) % tiers.size()]
		SettingsManager.set_graphics_quality(next)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_quality_btn)

	_reduce_flash_btn = Button.new()
	_reduce_flash_btn.custom_minimum_size = Vector2(0, 40)
	_reduce_flash_btn.pressed.connect(func():
		SettingsManager.set_accessibility(not SettingsManager.reduce_flash, SettingsManager.rumble_enabled)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_reduce_flash_btn)

	_rumble_btn = Button.new()
	_rumble_btn.custom_minimum_size = Vector2(0, 40)
	_rumble_btn.pressed.connect(func():
		SettingsManager.set_accessibility(SettingsManager.reduce_flash, not SettingsManager.rumble_enabled)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_rumble_btn)

	_contrast_btn = Button.new()
	_contrast_btn.custom_minimum_size = Vector2(0, 40)
	_contrast_btn.pressed.connect(func():
		SettingsManager.set_video(SettingsManager.window_mode, SettingsManager.vsync_enabled, SettingsManager.fps_cap, not SettingsManager.colorblind_high_contrast)
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		_update_locale_text()
	)
	_display_page.add_child(_contrast_btn)

	var btn_row2 := HBoxContainer.new()
	btn_row2.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row2)

	_resume_btn = Button.new()
	_resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume_btn.custom_minimum_size = Vector2(0, 40)
	_resume_btn.pressed.connect(func():
		visible = false
		resumed.emit()
	)
	btn_row2.add_child(_resume_btn)

	_restart_btn = Button.new()
	_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restart_btn.custom_minimum_size = Vector2(0, 40)
	_restart_btn.pressed.connect(func():
		visible = false
		restart_requested.emit()
	)
	btn_row2.add_child(_restart_btn)

	_title_btn = Button.new()
	_title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_btn.custom_minimum_size = Vector2(0, 40)
	_title_btn.pressed.connect(func():
		visible = false
		return_to_title_requested.emit()
	)
	btn_row2.add_child(_title_btn)

	_quit_btn = Button.new()
	_quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quit_btn.custom_minimum_size = Vector2(0, 40)
	_quit_btn.pressed.connect(func(): quit_requested.emit())
	btn_row2.add_child(_quit_btn)

	var ver_lbl := Label.new()
	ver_lbl.text = "v" + GameState.get_game_version()
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", Color(0.72, 0.84, 0.88, 0.52))
	vb.add_child(ver_lbl)

	_update_locale_text()


func _make_slider_row(min_v: float, max_v: float, initial: float, cb: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(96, 0)
	lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.05
	sl.value = initial
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(54, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", Color(0.86, 0.96, 0.98, 0.92))
	val_lbl.text = "%d%%" % int(round(initial * 100.0))
	sl.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		cb.call(v)
	)
	row.add_child(sl)
	row.add_child(val_lbl)
	return { "row": row, "label": lbl, "val_label": val_lbl }


func _update_tab_state() -> void:
	if _general_page == null or _controls_page == null or _display_page == null:
		return
	_general_page.visible = (_active_tab == 0)
	_controls_page.visible = (_active_tab == 1)
	_display_page.visible = (_active_tab == 2)
	if _active_tab != 1:
		_rebinding_action = ""
	var active_col := Color(0.98, 0.88, 0.56)
	var idle_col := Color(0.76, 0.86, 0.88)
	_tab_general_btn.add_theme_color_override("font_color", active_col if _active_tab == 0 else idle_col)
	_tab_controls_btn.add_theme_color_override("font_color", active_col if _active_tab == 1 else idle_col)
	_tab_display_btn.add_theme_color_override("font_color", active_col if _active_tab == 2 else idle_col)
	var st_active := StyleBoxFlat.new()
	st_active.bg_color = Color(0.08, 0.22, 0.30, 0.96)
	st_active.border_color = Color(0.94, 0.82, 0.48, 0.96)
	st_active.set_border_width_all(2)
	st_active.set_corner_radius_all(6)
	var st_idle := StyleBoxFlat.new()
	st_idle.bg_color = Color(0.03, 0.08, 0.14, 0.85)
	st_idle.border_color = Color(0.32, 0.56, 0.62, 0.45)
	st_idle.set_border_width_all(1)
	st_idle.set_corner_radius_all(6)
	_tab_general_btn.add_theme_stylebox_override("normal", st_active if _active_tab == 0 else st_idle)
	_tab_controls_btn.add_theme_stylebox_override("normal", st_active if _active_tab == 1 else st_idle)
	_tab_display_btn.add_theme_stylebox_override("normal", st_active if _active_tab == 2 else st_idle)


func _update_locale_text() -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = LocaleManager.t("ui.pause.title", "PAUSED")
	_tab_general_btn.text = LocaleManager.t("ui.pause.tab_general", "Audio & Assist")
	_tab_controls_btn.text = LocaleManager.t("ui.pause.tab_controls", "Controls & Keys")
	_tab_display_btn.text = LocaleManager.t("ui.pause.tab_display", "Display")
	if _win_mode_btn != null:
		var wm_lbl := LocaleManager.t("ui.pause.win_" + SettingsManager.window_mode, SettingsManager.window_mode.capitalize())
		_win_mode_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.window_mode", "Window Mode"), wm_lbl]
		if _res_btn != null:
			_res_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.resolution", "Window Resolution"), SettingsManager.window_resolution.replace("x", " × ")]
		var on_s := LocaleManager.t("ui.pause.opt_on", "On")
		var off_s := LocaleManager.t("ui.pause.opt_off", "Off")
		_vsync_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.vsync", "VSync"), on_s if SettingsManager.vsync_enabled else off_s]
		var fps_lbl := LocaleManager.t("ui.pause.fps_uncapped", "Uncapped") if SettingsManager.fps_cap == 0 else "%d FPS" % SettingsManager.fps_cap
		_fps_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.fps_cap", "FPS Cap"), fps_lbl]
		var q_lbl := LocaleManager.t("ui.pause.q_" + SettingsManager.graphics_quality, SettingsManager.graphics_quality.to_upper())
		_quality_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.quality", "Graphics Quality"), q_lbl]
		if _reduce_flash_btn != null:
			_reduce_flash_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.reduce_flash", "Reduce Flash"), on_s if SettingsManager.reduce_flash else off_s]
		if _rumble_btn != null:
			_rumble_btn.text = "%s: %s" % [LocaleManager.t("ui.pause.rumble", "Controller Vibration"), on_s if SettingsManager.rumble_enabled else off_s]
		# Hide dead high-contrast toggle until a dedicated post-process shader is implemented
		_contrast_btn.visible = false
	_update_tab_state()
	_master_lbl.text = LocaleManager.t("ui.pause.master", "Master")
	_music_lbl.text = LocaleManager.t("ui.pause.music", "Music")
	_sfx_lbl.text = LocaleManager.t("ui.pause.sfx", "SFX")
	_assist_title_lbl.text = LocaleManager.t("ui.pause.assist_title", "Assist & Feel")
	_dmg_lbl.text = LocaleManager.t("ui.pause.assist_dmg", "Dmg Taken")
	_spd_lbl.text = LocaleManager.t("ui.pause.assist_spd", "Foe Speed")
	_shake_lbl.text = LocaleManager.t("ui.pause.assist_shake", "Shake")
	_hitstop_lbl.text = LocaleManager.t("ui.pause.assist_hitstop", "Hitstop")
	if _bind_kb_btn != null and _bind_pad_btn != null:
		_bind_kb_btn.text = LocaleManager.t("ui.pause.bind_mode_kb", "Keyboard")
		_bind_pad_btn.text = LocaleManager.t("ui.pause.bind_mode_pad", "Gamepad")
		var active_c := Color(0.98, 0.88, 0.56)
		var idle_c := Color(0.76, 0.86, 0.88)
		_bind_kb_btn.add_theme_color_override("font_color", active_c if _bind_mode == "keyboard" else idle_c)
		_bind_pad_btn.add_theme_color_override("font_color", active_c if _bind_mode == "gamepad" else idle_c)
		var bm_active := StyleBoxFlat.new()
		bm_active.bg_color = Color(0.08, 0.22, 0.30, 0.96)
		bm_active.border_color = Color(0.94, 0.82, 0.48, 0.96)
		bm_active.set_border_width_all(2)
		bm_active.set_corner_radius_all(6)
		var bm_idle := StyleBoxFlat.new()
		bm_idle.bg_color = Color(0.03, 0.08, 0.14, 0.85)
		bm_idle.border_color = Color(0.32, 0.56, 0.62, 0.45)
		bm_idle.set_border_width_all(1)
		bm_idle.set_corner_radius_all(6)
		_bind_kb_btn.add_theme_stylebox_override("normal", bm_active if _bind_mode == "keyboard" else bm_idle)
		_bind_pad_btn.add_theme_stylebox_override("normal", bm_active if _bind_mode == "gamepad" else bm_idle)
	if _bind_mode == "gamepad":
		_rebind_title_lbl.text = LocaleManager.t("ui.pause.rebind_title_gamepad", "Gamepad Bindings")
		_reset_keys_btn.text = LocaleManager.t("ui.pause.rebind_reset_gamepad", "Reset Gamepad")
	else:
		_rebind_title_lbl.text = LocaleManager.t("ui.pause.rebind_title", "Keybindings")
		_reset_keys_btn.text = LocaleManager.t("ui.pause.rebind_reset", "Reset Keys")
	_lang_btn.text = LocaleManager.t("ui.pause.language", "Language: English")
	_codex_btn.text = LocaleManager.t("ui.pause.codex_btn", "Codex, Skins & Ascension")
	_resume_btn.text = LocaleManager.t("ui.pause.close", "Close") if _title_only_mode else LocaleManager.t("ui.pause.resume", "Resume")
	_restart_btn.visible = not _title_only_mode
	_title_btn.visible = not _title_only_mode
	_quit_btn.visible = not _title_only_mode
	_restart_btn.text = LocaleManager.t("ui.pause.restart", "Restart Run")
	if _title_btn != null:
		_title_btn.text = LocaleManager.t("ui.pause.return_title", "Main Menu")
	_quit_btn.text = LocaleManager.t("ui.pause.quit", "Quit Game")

	var pad_dev := InputDeviceTracker.current_device if InputDeviceTracker.is_gamepad() else InputDeviceTracker.DEVICE_XBOX
	for act in _rebind_btns.keys():
		var act_s := String(act)
		var btn := _rebind_btns[act_s] as Button
		var is_move_act := act_s in ["move_left", "move_right", "move_up", "move_down"]
		btn.visible = (_bind_mode == "keyboard") if is_move_act else true
		if _rebinding_action == act_s:
			if _bind_mode == "gamepad":
				btn.text = LocaleManager.t("ui.pause.rebind_press_gamepad", "Press button...")
			else:
				btn.text = LocaleManager.t("ui.pause.rebind_press", "Press key...")
		else:
			var act_label := LocaleManager.t("ui.pause.act_" + act_s, act_s.capitalize())
			var disp := SettingsManager.get_gamepad_display(act_s, pad_dev) if _bind_mode == "gamepad" else SettingsManager.get_key_display(act_s)
			btn.text = "%s: %s" % [act_label, disp]

	var t := InputDeviceTracker
	_controls_lbl.text = LocaleManager.tf("ui.pause.controls_card", [
		t.get_device_label(),
		t.get_prompt("move"),
		t.get_prompt("jump"),
		t.get_prompt("interact"),
		t.get_prompt("attack"),
		t.get_prompt("pogo"),
		t.get_prompt("dash"),
		t.get_prompt("skill"),
		t.get_prompt("skill"),
		t.get_prompt("skill"),
		t.get_prompt("heal"),
		t.get_prompt("heal"),
	])


func open_pause() -> void:
	_title_only_mode = false
	_rebinding_action = ""
	_bind_mode = "gamepad" if InputDeviceTracker.is_gamepad() else "keyboard"
	_update_locale_text()
	visible = true
	_resume_btn.grab_focus()


func open_settings_only() -> void:
	_title_only_mode = true
	_active_tab = 0
	_rebinding_action = ""
	_bind_mode = "gamepad" if InputDeviceTracker.is_gamepad() else "keyboard"
	_update_locale_text()
	visible = true
	_resume_btn.grab_focus()
