class_name TitleScreenUI
extends CanvasLayer

signal begin_requested
signal boss_rush_requested
signal daily_requested
signal save_slot_changed(slot: int)
signal codex_requested
signal settings_requested
signal quit_requested

var _start_btn: Button
var _boss_rush_btn: Button
var _daily_btn: Button
var _slot_btn: Button
var _codex_btn: Button
var _settings_btn: Button
var _title_lbl: Label
var _title_sub: Label
var _lang_btn: Button
var _quit_btn: Button
var _title_hint: Label


func _ready() -> void:
	layer = 15
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l): refresh_locale())
	InputDeviceTracker.device_changed.connect(func(_d): refresh_locale())


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.04, 0.08, 0.34)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 32
	center.offset_bottom = 450
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	center.add_child(vb)

	var serif := LocaleManager.get_ui_font(true)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", serif)
	_title_lbl.add_theme_font_size_override("font_size", 96)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 1.0))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.95))
	_title_lbl.add_theme_constant_override("outline_size", 10)
	vb.add_child(_title_lbl)

	var ornament_wrap := CenterContainer.new()
	vb.add_child(ornament_wrap)
	var ornament := Panel.new()
	ornament.custom_minimum_size = Vector2(420, 2)
	var ost := StyleBoxFlat.new()
	ost.bg_color = Color(0.86, 0.76, 0.48, 0.86)
	ost.shadow_color = Color(0.38, 0.86, 0.82, 0.45)
	ost.shadow_size = 6
	ornament.add_theme_stylebox_override("panel", ost)
	ornament_wrap.add_child(ornament)

	_title_sub = Label.new()
	_title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub.add_theme_font_override("font", serif)
	_title_sub.add_theme_font_size_override("font_size", 21)
	_title_sub.add_theme_color_override("font_color", Color(0.88, 0.94, 0.86, 0.94))
	_title_sub.add_theme_color_override("font_outline_color", Color(0.02, 0.07, 0.13, 0.92))
	_title_sub.add_theme_constant_override("outline_size", 4)
	vb.add_child(_title_sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vb.add_child(spacer)

	var btn_box := CenterContainer.new()
	vb.add_child(btn_box)
	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 7)
	btn_box.add_child(btns)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.025, 0.08, 0.13, 0.84)
	btn_normal.border_color = Color(0.76, 0.68, 0.46, 0.72)
	btn_normal.set_border_width_all(1)
	btn_normal.border_width_left = 2
	btn_normal.border_width_right = 2
	btn_normal.set_corner_radius_all(4)
	var btn_focus := StyleBoxFlat.new()
	btn_focus.bg_color = Color(0.06, 0.17, 0.24, 0.94)
	btn_focus.border_color = Color(0.96, 0.86, 0.56, 0.98)
	btn_focus.set_border_width_all(2)
	btn_focus.set_corner_radius_all(4)
	btn_focus.shadow_color = Color(0.88, 0.76, 0.44, 0.38)
	btn_focus.shadow_size = 8

	_start_btn = _make_btn(Vector2(284, 52), serif, 20, Color(0.96, 0.94, 0.84), btn_normal, btn_focus)
	_start_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.03)
		AudioManager.set_bgm_paused_filter(false)
		begin_requested.emit()
	)
	btns.add_child(_start_btn)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	btns.add_child(mode_row)

	var sans := LocaleManager.get_ui_font(false)
	_boss_rush_btn = _make_btn(Vector2(138, 40), sans, 14, Color(1.0, 0.72, 0.56), btn_normal, btn_focus)
	_boss_rush_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.05)
		boss_rush_requested.emit()
	)
	mode_row.add_child(_boss_rush_btn)

	_daily_btn = _make_btn(Vector2(138, 40), sans, 14, Color(0.56, 0.96, 0.88), btn_normal, btn_focus)
	_daily_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.05)
		daily_requested.emit()
	)
	mode_row.add_child(_daily_btn)

	_slot_btn = _make_btn(Vector2(284, 34), sans, 13, Color(0.78, 0.88, 0.94), btn_normal, btn_focus)
	_slot_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		var next_slot := (SettingsManager.active_save_slot % 3) + 1
		GameState.switch_save_slot(next_slot)
		_slot_btn.text = LocaleManager.tf("ui.title.slot_btn_fmt", [SettingsManager.active_save_slot], "Save Slot %d / 3")
		save_slot_changed.emit(next_slot)
	)
	btns.add_child(_slot_btn)

	_codex_btn = _make_btn(Vector2(284, 42), sans, 16, Color(0.94, 0.90, 0.72), btn_normal, btn_focus)
	_codex_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
		AudioManager.set_bgm_paused_filter(true)
		codex_requested.emit()
	)
	btns.add_child(_codex_btn)

	_settings_btn = _make_btn(Vector2(284, 38), sans, 15, Color(0.84, 0.94, 0.96), btn_normal, btn_focus)
	_settings_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
		AudioManager.set_bgm_paused_filter(true)
		settings_requested.emit()
	)
	btns.add_child(_settings_btn)

	_lang_btn = _make_btn(Vector2(284, 42), sans, 16, Color(0.88, 0.94, 0.90), btn_normal, btn_focus)
	_lang_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		LocaleManager.toggle_locale()
	)
	btns.add_child(_lang_btn)

	_quit_btn = _make_btn(Vector2(284, 38), serif, 17, Color(0.84, 0.88, 0.84), btn_normal, btn_focus)
	_quit_btn.pressed.connect(func(): quit_requested.emit())
	btns.add_child(_quit_btn)

	_title_hint = Label.new()
	_title_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_hint.add_theme_font_size_override("font_size", 15)
	_title_hint.add_theme_color_override("font_color", Color(0.75, 0.92, 0.92, 0.72))
	vb.add_child(_title_hint)

	var ver_lbl := Label.new()
	ver_lbl.text = "v" + GameState.get_game_version()
	ver_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver_lbl.offset_left = -160
	ver_lbl.offset_top = -38
	ver_lbl.offset_right = -24
	ver_lbl.offset_bottom = -18
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 13)
	ver_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.90, 0.56))
	ver_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.80))
	ver_lbl.add_theme_constant_override("outline_size", 2)
	add_child(ver_lbl)

	refresh_locale()


func _make_btn(min_sz: Vector2, font: Font, font_sz: int, col: Color, st_n: StyleBox, st_f: StyleBox) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_f)
	btn.add_theme_stylebox_override("focus", st_f)
	return btn


func focus_start() -> void:
	if _start_btn != null:
		_start_btn.grab_focus()


func focus_codex() -> void:
	if _codex_btn != null:
		_codex_btn.grab_focus()


func refresh_locale() -> void:
	if _title_lbl != null:
		_title_lbl.text = LocaleManager.t("ui.title.main", "K N I G H T")
	if _title_sub != null:
		_title_sub.text = LocaleManager.t("ui.title.subtitle", "Glimmerwood Depths  ✦  Exhibition Slice")
	if _start_btn != null:
		_start_btn.text = LocaleManager.t("ui.title.begin", "Begin Journey")
	if _boss_rush_btn != null:
		_boss_rush_btn.text = LocaleManager.t("ui.title.boss_rush_btn", "Boss Rush")
	if _daily_btn != null:
		_daily_btn.text = LocaleManager.t("ui.title.daily_btn", "Astral Trial")
	if _slot_btn != null:
		_slot_btn.text = LocaleManager.tf("ui.title.slot_btn_fmt", [SettingsManager.active_save_slot], "Save Slot %d / 3")
	if _codex_btn != null:
		_codex_btn.text = LocaleManager.t("ui.title.codex_btn", "Archive & Codex")
	if _settings_btn != null:
		_settings_btn.text = LocaleManager.t("ui.title.settings_btn", "Settings")
	if _lang_btn != null:
		_lang_btn.text = LocaleManager.t("ui.title.language_btn", "Language: English")
	if _quit_btn != null:
		_quit_btn.text = LocaleManager.t("ui.title.quit", "Quit")
	if _title_hint != null:
		_title_hint.text = "%s  •  %s" % [InputDeviceTracker.get_device_label(), InputDeviceTracker.get_modal_hint(false)]
