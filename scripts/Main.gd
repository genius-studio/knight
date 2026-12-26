extends Node2D

var _atmosphere: OriAtmosphere
var _world_root: Node2D
var _fx_container: Node2D
var _player: Player
var _companion_pet: CompanionPet
var _camera: CameraRig

var _hud: GameHUD
var _map_overlay: RunMapOverlay
var _current_room_width: float = 2200.0
var _touch_ui: TouchControlsUI
var _title_layer: CanvasLayer
var _relic_ui: RelicChoiceUI
var _scroll_ui: ScrollChoiceUI
var _merchant_ui: MerchantUI
var _upgrade_ui: UpgradeUI
var _pause_ui: PauseUI
var _codex_ui: CodexUI
var _confirm_ui: ConfirmChoiceUI
var _run_end_ui: RunEndUI
var _pending_curse_chest: CursedChest = null
var _pending_gamble_shrine: GambleShrine = null

var _exit_portals: Array[ExitPortal] = []
var _current_pedestal: RelicPedestal = null
var _current_scroll_ped: ScrollPedestal = null
var _enemies_remaining: int = 0
var _room_cleared: bool = false
var _in_title: bool = true
var _fade_rect: ColorRect
var _transitioning: bool = false
var _start_btn: Button
var _boss_rush_btn: Button
var _daily_btn: Button
var _slot_btn: Button
var _codex_title_btn: Button
var _title_lbl: Label
var _title_sub: Label
var _lang_btn: Button
var _quit_btn: Button
var _title_hint: Label
var _quitting: bool = false


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	_atmosphere = OriAtmosphere.new()
	add_child(_atmosphere)

	_world_root = Node2D.new()
	_world_root.name = "WorldRoot"
	add_child(_world_root)

	_fx_container = Node2D.new()
	_fx_container.name = "FXContainer"
	_fx_container.z_index = 6
	add_child(_fx_container)

	_player = Player.new()
	_player.name = "Player"
	_player.z_index = 5
	_player.fx_container = _fx_container
	add_child(_player)

	_companion_pet = CompanionPet.new()
	_companion_pet.name = "CompanionPet"
	_companion_pet.target = _player
	add_child(_companion_pet)

	_camera = CameraRig.new()
	_camera.name = "CameraRig"
	_camera.target = _player
	add_child(_camera)
	_player.camera_rig = _camera

	_hud = GameHUD.new()
	add_child(_hud)
	_map_overlay = RunMapOverlay.new()
	add_child(_map_overlay)
	_touch_ui = TouchControlsUI.new()
	add_child(_touch_ui)
	_player.interact_prompt_changed.connect(_hud.set_interact_prompt)
	_player.player_died.connect(_on_player_died)
	_player.player_hurt.connect(_hud.trigger_hurt_vignette)
	_player.impact_flash_requested.connect(_hud.trigger_impact_flash)
	_player.shockwave_requested.connect(_on_shockwave_requested)

	_relic_ui = RelicChoiceUI.new()
	_relic_ui.relic_chosen.connect(_on_relic_chosen)
	_relic_ui.relic_replaced.connect(_on_relic_replaced)
	_relic_ui.relic_salvaged.connect(_on_relic_salvaged)
	_relic_ui.cancelled.connect(_on_relic_cancelled)
	add_child(_relic_ui)

	_scroll_ui = ScrollChoiceUI.new()
	_scroll_ui.scroll_chosen.connect(_on_scroll_chosen)
	_scroll_ui.cancelled.connect(_on_scroll_cancelled)
	add_child(_scroll_ui)

	_merchant_ui = MerchantUI.new()
	_merchant_ui.closed.connect(_on_overlay_closed)
	add_child(_merchant_ui)

	_upgrade_ui = UpgradeUI.new()
	_upgrade_ui.closed.connect(_on_overlay_closed)
	add_child(_upgrade_ui)

	_confirm_ui = ConfirmChoiceUI.new()
	_confirm_ui.confirmed.connect(func():
		var chest := _pending_curse_chest
		var shrine := _pending_gamble_shrine
		_pending_curse_chest = null
		_pending_gamble_shrine = null
		if chest != null and is_instance_valid(chest):
			chest.accept_curse(_player)
		elif shrine != null and is_instance_valid(shrine):
			var g_res := shrine.accept_gamble()
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
			if String(g_res.get("kind", "")) == "insufficient_hp":
				AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
				_hud.show_alert(LocaleManager.t("ui.gamble_confirm.insufficient_hp", "Not enough HP to sacrifice!"))
		else:
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
	)
	_confirm_ui.cancelled.connect(func():
		_pending_curse_chest = null
		_pending_gamble_shrine = null
		get_tree().paused = false
		_hud.set_prompt_suppressed(false)
	)
	add_child(_confirm_ui)

	_pause_ui = PauseUI.new()
	_pause_ui.resumed.connect(_on_pause_resumed)
	_pause_ui.restart_requested.connect(_start_fresh_run)
	_pause_ui.codex_requested.connect(func():
		_pause_ui.visible = false
		_codex_ui.open_codex()
	)
	_pause_ui.quit_requested.connect(func(): quit_game_cleanly(0))
	add_child(_pause_ui)

	_codex_ui = CodexUI.new()
	_codex_ui.closed.connect(func():
		if _in_title:
			AudioManager.set_bgm_paused_filter(false)
			if _codex_title_btn != null:
				_codex_title_btn.grab_focus()
		else:
			_pause_ui.open_pause()
	)
	add_child(_codex_ui)

	_run_end_ui = RunEndUI.new()
	_run_end_ui.new_run_requested.connect(_start_fresh_run)
	_run_end_ui.return_to_title_requested.connect(_return_to_title)
	add_child(_run_end_ui)
	GameState.run_ended.connect(func(v, s):
		get_tree().paused = true
		_run_end_ui.open_summary(v, s)
	)

	_build_title_overlay()
	_build_fade_overlay()
	LocaleManager.locale_changed.connect(func(_l): _refresh_title_locale())

	# Boot into shimmering Sanctuary for live animated title backdrop (preview_only keeps total_runs untouched!)
	GameState.start_new_run(0, true)
	GameState.run_rooms = RunGenerator.generate_run(GameState.run_seed)
	_load_room_index(0, false)
	_player.controls_enabled = false
	_hud.set_hud_visible(false)
	_set_signposts_title_hidden(true)
	_title_layer.visible = true
	if _start_btn != null:
		_start_btn.grab_focus()

	if _has_capture_flag():
		call_deferred("_run_preview_capture")
	elif _has_trailer_flag():
		call_deferred("_run_trailer_director")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game_cleanly(0)


func quit_game_cleanly(exit_code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	if get_tree() != null:
		get_tree().paused = false
	if _camera != null:
		_camera.clear_hitstop()
	AudioManager.prepare_for_quit()
	DebugLogger.end_session()
	if get_tree() != null:
		await get_tree().create_timer(0.08, true, false, true).timeout
		await _wait_frames(2)
		get_tree().quit(exit_code)


func _exit_tree() -> void:
	if _camera != null:
		_camera.clear_hitstop()
	GlowTextureFactory.clear_cache()


func _process(_delta: float) -> void:
	if _map_overlay == null:
		return
	var modal_open := _in_title or get_tree().paused or _relic_ui.visible or _upgrade_ui.visible or _scroll_ui.visible or _merchant_ui.visible or _confirm_ui.visible or _codex_ui.visible or _run_end_ui.visible
	var want_map := GameState.in_run and not modal_open and Input.is_action_pressed("toggle_map")
	var ratio := clampf(_player.global_position.x / maxf(_current_room_width, 1.0), 0.0, 1.0) if (_player != null and is_instance_valid(_player)) else 0.5
	_map_overlay.set_map_shown(want_map, ratio, _current_room_width)


func _unhandled_input(event: InputEvent) -> void:
	if _in_title:
		if event.is_action_pressed("pause") and _codex_ui.visible:
			_codex_ui.visible = false
			AudioManager.set_bgm_paused_filter(false)
			if _codex_title_btn != null:
				_codex_title_btn.grab_focus()
		return
	if event.is_action_pressed("pause"):
		if _codex_ui.visible:
			_codex_ui.visible = false
			_pause_ui.open_pause()
			return
		if _relic_ui.visible or _upgrade_ui.visible or _scroll_ui.visible or _merchant_ui.visible or _confirm_ui.visible or _run_end_ui.visible:
			return
		if get_tree().paused:
			_on_pause_resumed()
		else:
			get_tree().paused = true
			AudioManager.set_bgm_paused_filter(true)
			_hud.set_prompt_suppressed(true)
			_pause_ui.open_pause()


func _build_title_overlay() -> void:
	_title_layer = CanvasLayer.new()
	_title_layer.layer = 15
	add_child(_title_layer)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.04, 0.08, 0.34)
	_title_layer.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 32
	center.offset_bottom = 450
	_title_layer.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	center.add_child(vb)

	var serif := LocaleManager.get_ui_font(true)

	_title_lbl = Label.new()
	_title_lbl.text = LocaleManager.t("ui.title.main", "K N I G H T")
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
	_title_sub.text = LocaleManager.t("ui.title.subtitle", "Glimmerwood Depths  ✦  Exhibition Slice")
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

	_start_btn = Button.new()
	_start_btn.text = LocaleManager.t("ui.title.begin", "Begin Journey")
	_start_btn.custom_minimum_size = Vector2(284, 52)
	_start_btn.add_theme_font_override("font", serif)
	_start_btn.add_theme_font_size_override("font_size", 20)
	_start_btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84))
	_start_btn.add_theme_stylebox_override("normal", btn_normal)
	_start_btn.add_theme_stylebox_override("hover", btn_focus)
	_start_btn.add_theme_stylebox_override("focus", btn_focus)
	_start_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.03)
		AudioManager.set_bgm_paused_filter(false)
		GameState.activate_preview_run()
		_in_title = false
		_title_layer.visible = false
		_hud.set_hud_visible(true)
		_touch_ui.set_gameplay_active(true)
		_set_signposts_title_hidden(false)
		_player.controls_enabled = true
	)
	btns.add_child(_start_btn)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	btns.add_child(mode_row)

	_boss_rush_btn = Button.new()
	_boss_rush_btn.text = LocaleManager.t("ui.title.boss_rush_btn", "Boss Rush")
	_boss_rush_btn.custom_minimum_size = Vector2(138, 40)
	_boss_rush_btn.add_theme_font_override("font", LocaleManager.get_ui_font(false))
	_boss_rush_btn.add_theme_font_size_override("font_size", 14)
	_boss_rush_btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.56))
	_boss_rush_btn.add_theme_stylebox_override("normal", btn_normal)
	_boss_rush_btn.add_theme_stylebox_override("hover", btn_focus)
	_boss_rush_btn.add_theme_stylebox_override("focus", btn_focus)
	_boss_rush_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.05)
		_start_boss_rush()
	)
	mode_row.add_child(_boss_rush_btn)

	_daily_btn = Button.new()
	_daily_btn.text = LocaleManager.t("ui.title.daily_btn", "Daily Seed")
	_daily_btn.custom_minimum_size = Vector2(138, 40)
	_daily_btn.add_theme_font_override("font", LocaleManager.get_ui_font(false))
	_daily_btn.add_theme_font_size_override("font_size", 14)
	_daily_btn.add_theme_color_override("font_color", Color(0.56, 0.96, 0.88))
	_daily_btn.add_theme_stylebox_override("normal", btn_normal)
	_daily_btn.add_theme_stylebox_override("hover", btn_focus)
	_daily_btn.add_theme_stylebox_override("focus", btn_focus)
	_daily_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -2.0, 0.05)
		_start_daily_run()
	)
	mode_row.add_child(_daily_btn)

	_slot_btn = Button.new()
	_slot_btn.text = LocaleManager.tf("ui.title.slot_btn_fmt", [SettingsManager.active_save_slot], "Save Slot %d / 3")
	_slot_btn.custom_minimum_size = Vector2(284, 34)
	_slot_btn.add_theme_font_override("font", LocaleManager.get_ui_font(false))
	_slot_btn.add_theme_font_size_override("font_size", 13)
	_slot_btn.add_theme_color_override("font_color", Color(0.78, 0.88, 0.94))
	_slot_btn.add_theme_stylebox_override("normal", btn_normal)
	_slot_btn.add_theme_stylebox_override("hover", btn_focus)
	_slot_btn.add_theme_stylebox_override("focus", btn_focus)
	_slot_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		var next_slot := (SettingsManager.active_save_slot % 3) + 1
		GameState.switch_save_slot(next_slot)
		_slot_btn.text = LocaleManager.tf("ui.title.slot_btn_fmt", [SettingsManager.active_save_slot], "Save Slot %d / 3")
	)
	btns.add_child(_slot_btn)

	_codex_title_btn = Button.new()
	_codex_title_btn.text = LocaleManager.t("ui.title.codex_btn", "Archive & Codex")
	_codex_title_btn.custom_minimum_size = Vector2(284, 42)
	_codex_title_btn.add_theme_font_override("font", LocaleManager.get_ui_font(false))
	_codex_title_btn.add_theme_font_size_override("font_size", 16)
	_codex_title_btn.add_theme_color_override("font_color", Color(0.94, 0.90, 0.72))
	_codex_title_btn.add_theme_stylebox_override("normal", btn_normal)
	_codex_title_btn.add_theme_stylebox_override("hover", btn_focus)
	_codex_title_btn.add_theme_stylebox_override("focus", btn_focus)
	_codex_title_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
		AudioManager.set_bgm_paused_filter(true)
		_codex_ui.open_codex()
	)
	btns.add_child(_codex_title_btn)

	_lang_btn = Button.new()
	_lang_btn.text = LocaleManager.t("ui.title.language_btn", "Language: English")
	_lang_btn.custom_minimum_size = Vector2(284, 42)
	_lang_btn.add_theme_font_override("font", LocaleManager.get_ui_font(false))
	_lang_btn.add_theme_font_size_override("font_size", 16)
	_lang_btn.add_theme_color_override("font_color", Color(0.88, 0.94, 0.90))
	_lang_btn.add_theme_stylebox_override("normal", btn_normal)
	_lang_btn.add_theme_stylebox_override("hover", btn_focus)
	_lang_btn.add_theme_stylebox_override("focus", btn_focus)
	_lang_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -3.0, 0.04)
		LocaleManager.toggle_locale()
	)
	btns.add_child(_lang_btn)

	_quit_btn = Button.new()
	_quit_btn.text = LocaleManager.t("ui.title.quit", "Quit")
	_quit_btn.custom_minimum_size = Vector2(284, 38)
	_quit_btn.add_theme_font_override("font", serif)
	_quit_btn.add_theme_font_size_override("font_size", 17)
	_quit_btn.add_theme_color_override("font_color", Color(0.84, 0.88, 0.84))
	_quit_btn.add_theme_stylebox_override("normal", btn_normal)
	_quit_btn.add_theme_stylebox_override("hover", btn_focus)
	_quit_btn.add_theme_stylebox_override("focus", btn_focus)
	_quit_btn.pressed.connect(func(): quit_game_cleanly(0))
	btns.add_child(_quit_btn)

	_title_hint = Label.new()
	_title_hint.text = LocaleManager.t("ui.title.controller_hint", "Keyboard + Xbox / PlayStation / Switch Controllers Supported")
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
	_title_layer.add_child(ver_lbl)


func _refresh_title_locale() -> void:
	if _title_lbl != null:
		_title_lbl.text = LocaleManager.t("ui.title.main", "K N I G H T")
	if _title_sub != null:
		_title_sub.text = LocaleManager.t("ui.title.subtitle", "Glimmerwood Depths  ✦  Exhibition Slice")
	if _start_btn != null:
		_start_btn.text = LocaleManager.t("ui.title.begin", "Begin Journey")
	if _boss_rush_btn != null:
		_boss_rush_btn.text = LocaleManager.t("ui.title.boss_rush_btn", "Boss Rush")
	if _daily_btn != null:
		_daily_btn.text = LocaleManager.t("ui.title.daily_btn", "Daily Seed")
	if _slot_btn != null:
		_slot_btn.text = LocaleManager.tf("ui.title.slot_btn_fmt", [SettingsManager.active_save_slot], "Save Slot %d / 3")
	if _codex_title_btn != null:
		_codex_title_btn.text = LocaleManager.t("ui.title.codex_btn", "Archive & Codex")
	if _lang_btn != null:
		_lang_btn.text = LocaleManager.t("ui.title.language_btn", "Language: English")
	if _quit_btn != null:
		_quit_btn.text = LocaleManager.t("ui.title.quit", "Quit")
	if _title_hint != null:
		_title_hint.text = LocaleManager.t("ui.title.controller_hint", "Keyboard + Xbox / PlayStation / Switch Controllers Supported")


func _build_fade_overlay() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 40
	fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.01, 0.04, 0.08, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)


func _start_fresh_run() -> void:
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	_touch_ui.set_gameplay_active(true)
	GameState.start_new_run(0)
	GameState.run_rooms = RunGenerator.generate_run(GameState.run_seed)
	_load_room_index(0, false)
	_player.controls_enabled = true


func _start_boss_rush() -> void:
	_start_fresh_run()
	GameState.is_boss_rush = true
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.add_scroll("survival")
	var starter := GameState.pick_relic_choices(1)
	if not starter.is_empty():
		GameState.add_relic(String(starter[0]["id"]))
	GameState.run_rooms = RunGenerator.generate_boss_rush()
	_load_room_index(0, false)
	DebugLogger.log_event("boss_rush_start", {})


func _start_daily_run() -> void:
	var info := GameState.get_daily_seed_info()
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	_touch_ui.set_gameplay_active(true)
	GameState.start_new_run(int(info["seed"]))
	GameState.is_daily_run = true
	GameState.daily_date_str = String(info["date"])
	GameState.run_rooms = RunGenerator.generate_run(GameState.run_seed)
	_load_room_index(0, false)
	_player.controls_enabled = true
	DebugLogger.log_event("daily_run_start", info)


func _load_room_index(idx: int, with_fade: bool = true) -> void:
	if _transitioning:
		return
	if with_fade:
		_transitioning = true
		var tw := _fade_rect.create_tween()
		tw.tween_property(_fade_rect, "color:a", 1.0, 0.24)
		await tw.finished

	GameState.room_index = idx
	var room_id := String(GameState.run_rooms[idx])
	GameState.current_room_id = room_id
	var room_data := DataLoader.get_room(room_id)
	var room_type := String(room_data.get("type", "combat"))
	var room_biome := String(room_data.get("biome", "glimmerwood"))

	_atmosphere.configure_for_room(
		float(room_data.get("width", 2200.0)),
		float(room_data.get("height", 1080.0)),
		room_type,
		room_biome
	)

	GameState.boss_updated.emit(false, "", 0.0, 1.0)
	var branch_options: Array[String] = []
	if idx + 1 < GameState.run_rooms.size():
		var next_id := String(GameState.run_rooms[idx + 1])
		var next_data := DataLoader.get_room(next_id)
		var next_type := String(next_data.get("type", ""))
		if next_type == "combat":
			branch_options.append(next_id)
			var exclude: Array = GameState.run_rooms.duplicate()
			var alt_id := RunGenerator.pick_alternate_combat_room(
				GameState.run_seed + GameState.depth * 53 + idx * 17,
				String(next_data.get("biome", room_biome)),
				exclude
			)
			if alt_id != "":
				branch_options.append(alt_id)
		elif next_type == "boss":
			branch_options.append(next_id)
			var alt_boss := RunGenerator.pick_alternate_boss_room(
				String(next_data.get("biome", room_biome)),
				next_id
			)
			if alt_boss != "":
				branch_options.append(alt_boss)

	var built := RoomBuilder.build_room(room_data, GameState.depth, _world_root, _fx_container, _player, {
		"on_enemy_defeated": _on_enemy_defeated,
		"on_portal_entered": _on_portal_entered,
		"branch_options": branch_options,
		"on_pedestal_opened": _on_pedestal_opened,
		"on_scroll_opened": _on_scroll_opened,
		"on_curse_accepted": _on_curse_accepted,
		"on_challenge_won": _on_challenge_won,
		"on_reward_door_opened": _on_reward_door_opened,
		"on_curse_prompt_requested": _on_curse_prompt_requested,
		"on_merchant_opened": _on_merchant_opened,
		"on_altar_opened": _on_altar_opened,
		"on_gamble_prompt_requested": _on_gamble_prompt_requested,
		"on_lore_read": func(lore_id: String): _hud.show_lore(lore_id),
	})

	# Adaptive Ori-style orchestral BGM crossfade + combat stem layer
	if room_biome == "ashen_spire" and room_type != "boss":
		AudioManager.play_bgm("ashen_spire", 1.2)
	elif room_biome == "conservatory" and room_type != "boss":
		AudioManager.play_bgm("conservatory", 1.2)
	else:
		match room_type:
			"sanctuary", "relic":
				AudioManager.play_bgm("sanctuary", 1.2)
			"boss":
				AudioManager.play_bgm("boss", 1.0)
			_:
				AudioManager.play_bgm("explore", 1.1)
	AudioManager.play_ambience(room_biome, 1.5)

	_exit_portals.clear()
	for p in built.get("portals", []):
		if p is ExitPortal:
			_exit_portals.append(p as ExitPortal)
	_enemies_remaining = int(built["enemies_remaining"])
	_room_cleared = (_enemies_remaining == 0)
	var is_hostile := _enemies_remaining > 0 and room_type != "sanctuary" and room_type != "relic"
	GameState.set_room_combat_state(is_hostile)
	GameState.room_shield_active = is_hostile and int(GameState.get_stat_modifiers().get("room_shield_charges", 0)) > 0
	AudioManager.set_combat_intensity(_enemies_remaining > 0 and room_type == "combat", 0.9)
	if room_type == "boss" and not _in_title and not _has_capture_flag():
		var b_enemies: Array = room_data.get("enemies", [])
		var intro_id := "eclipse_twins" if room_id == "eclipse_altar" else (String((b_enemies[0] as Dictionary).get("type", "")) if not b_enemies.is_empty() else "")
		if intro_id != "":
			_hud.show_boss_intro(intro_id)
			AudioManager.play_sfx("boss_intro_sting", -2.5, 0.02)
			AudioManager.duck_bgm(-6.5, 0.9)
			_camera.add_zoom_kick(0.05)

	_current_room_width = float(built["width"])
	GameState.mark_room_visited(GameState.depth, idx, room_id)
	_camera.set_bounds(float(built["width"]), float(built["height"]))
	_player.reset_for_room(built["spawn"] as Vector2)
	_camera.snap_to_target()
	DebugLogger.log_event("room_enter", {
		"depth": GameState.depth,
		"room_index": idx,
		"room_id": room_id,
		"room_type": room_type,
		"biome": room_biome,
		"enemies": _enemies_remaining,
		"size": [roundi(float(built["width"])), roundi(float(built["height"]))],
	})

	GameState.room_changed.emit(
		GameState.depth,
		idx,
		GameState.run_rooms.size(),
		LocaleManager.room_name(room_id, String(room_data.get("name", room_id))),
		room_type
	)

	if with_fade:
		var tw2 := _fade_rect.create_tween()
		tw2.tween_property(_fade_rect, "color:a", 0.0, 0.28)
		await tw2.finished
		_transitioning = false


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	const BP_DROP_IDS: Array[String] = [
		"root_warden", "mycelium_matriarch", "mirror_warden", "prism_seraph",
		"astral_sovereign", "eclipse_sol", "eclipse_umbra", "moss_colossus", "void_reaver",
	]
	if enemy != null and (enemy.elite_affix != "" or BP_DROP_IDS.has(enemy.enemy_id)):
		GameState.grant_next_blueprint()
	_enemies_remaining = maxi(0, _enemies_remaining - 1)
	if _enemies_remaining == 0 and not _room_cleared:
		_room_cleared = true
		GameState.set_room_combat_state(false)
		AudioManager.set_combat_intensity(false, 1.1)
		GameState.rooms_cleared += 1
		var rtype := String(DataLoader.get_room(GameState.current_room_id).get("type", ""))
		DebugLogger.log_event("room_clear", {
			"depth": GameState.depth,
			"room_id": GameState.current_room_id,
			"room_type": rtype,
		})
		var unlocked_any := false
		for ep in _exit_portals:
			if ep != null and is_instance_valid(ep):
				ep.set_unlocked(true)
				unlocked_any = true
		if unlocked_any and rtype != "boss":
			AudioManager.play_sfx("relic_select", -3.5, 0.05)
		# Spawning a bonus Relic Pedestal & unlocking next Ascension after clearing a Boss!
		if rtype == "boss":
			if enemy != null:
				GameState.record_boss_defeat(enemy.enemy_id)
			if _companion_pet != null:
				_companion_pet.celebrate()
			_camera.trigger_slowmo(0.36, 0.22)
			_hud.show_boss_victory()
			AudioManager.play_sfx("boss_victory_fanfare", -2.0, 0.0)
			AudioManager.duck_bgm(-13.0, 2.0)
			AudioManager.play_bgm("sanctuary", 2.4)
			_on_shockwave_requested(_player.global_position + Vector2(0, -40), 0.72)
			GameState.unlock_next_ascension()
			if not GameState.is_boss_rush:
				var ped := RelicPedestal.new()
				ped.position = Vector2(1120.0, 860.0)
				ped.pedestal_opened.connect(_on_pedestal_opened)
				_world_root.add_child(ped)


func _on_portal_entered(target_room_id: String = "") -> void:
	var next_idx := GameState.room_index + 1
	if next_idx < GameState.run_rooms.size() and target_room_id != "":
		GameState.run_rooms[next_idx] = target_room_id
	if next_idx >= GameState.run_rooms.size():
		if GameState.is_boss_rush or GameState.depth >= RunGenerator.MAX_ACT_DEPTH:
			GameState.end_run(true)
			return
		GameState.depth += 1
		if GameState.depth > GameState.best_depth:
			GameState.best_depth = GameState.depth
		# Preserve run_motes across Acts so gilded_greed stays active; grant +35 bank bonus per Act clear!
		GameState.bank_motes += 35
		GameState.motes_changed.emit(GameState.run_motes, GameState.bank_motes)
		GameState.flasks = GameState.max_flasks
		GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
		GameState.heal(GameState.max_hp * 0.35)
		GameState.save_meta()
		_merchant_ui.reset_stock()
		GameState.run_rooms = RunGenerator.generate_run(GameState.run_seed + GameState.depth * 31, [], GameState.depth)
		_load_room_index(0, true)
	else:
		if GameState.is_boss_rush:
			GameState.heal(GameState.max_hp * 0.45)
			GameState.flasks = GameState.max_flasks
			GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
			GameState.depth = 1 + mini(2, int(next_idx / 2))
		_load_room_index(next_idx, true)


func _set_signposts_title_hidden(hidden: bool) -> void:
	for n in _world_root.get_children():
		if n is WorldSignpost:
			(n as WorldSignpost).set_title_hidden(hidden)
		elif n is TrainingDummy:
			(n as TrainingDummy).set_title_hidden(hidden)


func _on_pedestal_opened(pedestal: RelicPedestal) -> void:
	var choices := GameState.pick_relic_choices(3)
	if choices.is_empty():
		pedestal.mark_used()
		return
	_current_pedestal = pedestal
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_relic_ui.open_choices(choices)


func _on_relic_chosen(relic_id: String) -> void:
	GameState.add_relic(relic_id)
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_relic_replaced(old_id: String, new_id: String) -> void:
	GameState.replace_relic(old_id, new_id)
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_relic_salvaged() -> void:
	GameState.salvage_relic_reward()
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_relic_cancelled() -> void:
	_current_pedestal = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_altar_opened() -> void:
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_upgrade_ui.open_menu()


func _on_scroll_opened(ped: ScrollPedestal) -> void:
	_current_scroll_ped = ped
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_challenge_won(_chest: ChallengeChest) -> void:
	GameState.grant_next_blueprint()
	_current_scroll_ped = null
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_reward_door_opened(_door: RewardDoor) -> void:
	_current_scroll_ped = null
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_scroll_chosen(stat_name: String) -> void:
	GameState.add_scroll(stat_name)
	if _current_scroll_ped != null and is_instance_valid(_current_scroll_ped):
		_current_scroll_ped.mark_used()
		_current_scroll_ped = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_scroll_cancelled() -> void:
	if _current_scroll_ped == null and _player != null and is_instance_valid(_player):
		# Spawn a pedestal at the player's feet so chest/door rewards are never lost on cancel
		var dropped := ScrollPedestal.new()
		dropped.position = _player.global_position
		dropped.scroll_opened.connect(_on_scroll_opened)
		_world_root.add_child(dropped)
	_current_scroll_ped = null
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _return_to_title() -> void:
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_hud.set_hud_visible(false)
	_touch_ui.set_gameplay_active(false)
	AudioManager.set_bgm_paused_filter(false)
	_in_title = true
	GameState.start_new_run(0, true)
	GameState.run_rooms = RunGenerator.generate_run(GameState.run_seed)
	_load_room_index(0, false)
	_player.controls_enabled = false
	_set_signposts_title_hidden(true)
	_title_layer.visible = true
	DebugLogger.log_event("return_to_title", {})
	if _start_btn != null:
		_start_btn.grab_focus()


func _on_curse_prompt_requested(chest: CursedChest) -> void:
	_pending_curse_chest = chest
	_pending_gamble_shrine = null
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_confirm_ui.open_confirm(
		LocaleManager.t("ui.curse_confirm.title", "CURSED CHEST"),
		LocaleManager.t("ui.curse_confirm.body", ""),
		LocaleManager.t("ui.curse_confirm.accept", "Accept Curse"),
		LocaleManager.t("ui.curse_confirm.cancel", "Leave")
	)


func _on_gamble_prompt_requested(shrine: GambleShrine) -> void:
	_pending_gamble_shrine = shrine
	_pending_curse_chest = null
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_confirm_ui.open_confirm(
		LocaleManager.t("ui.gamble_confirm.title", "BLOOD ALTAR"),
		LocaleManager.t("ui.gamble_confirm.body", "Sacrifice 25% Max HP for an Epic Relic (or +65 Spirit Motes if slots are full)?"),
		LocaleManager.t("ui.gamble_confirm.accept", "Sacrifice HP"),
		LocaleManager.t("ui.curse_confirm.cancel", "Leave")
	)


func _on_curse_accepted(_chest: CursedChest) -> void:
	if GameState.is_relics_full():
		GameState.salvage_relic_reward()
	else:
		var epics := GameState.pick_relic_choices(1, null, "epic")
		if not epics.is_empty():
			GameState.add_relic(String(epics[0]["id"]))
	# Let player pick THEIR build scroll (Brutality / Tactics / Survival)!
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()
	_on_shockwave_requested(_player.global_position + Vector2(0, -36), 0.85)


func _on_merchant_opened() -> void:
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_merchant_ui.open_shop()


func _on_shockwave_requested(world_pos: Vector2, strength: float) -> void:
	var vp := get_viewport().get_canvas_transform() * world_pos
	var sz := get_viewport().get_visible_rect().size
	var uv := Vector2(clampf(vp.x / maxf(sz.x, 1.0), 0.0, 1.0), clampf(vp.y / maxf(sz.y, 1.0), 0.0, 1.0))
	_atmosphere.trigger_shockwave(uv, strength)


func _on_overlay_closed() -> void:
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_pause_resumed() -> void:
	_pause_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)


func _on_player_died() -> void:
	AudioManager.set_combat_intensity(false, 0.5)
	await get_tree().create_timer(0.95).timeout
	GameState.end_run(false)


func _has_capture_flag() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture-preview":
			return true
	for arg in OS.get_cmdline_args():
		if arg == "--capture-preview":
			return true
	return false


func _has_trailer_flag() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg == "--record-trailer":
			return true
	for arg in OS.get_cmdline_args():
		if arg == "--record-trailer":
			return true
	return false


func _run_trailer_director() -> void:
	var director := TrailerDirector.new()
	await director.run(self)


func _run_preview_capture() -> void:
	var out_dir := ProjectSettings.globalize_path("res://.preview_captures")
	DirAccess.make_dir_recursive_absolute(out_dir)

	await _wait_frames(8)
	_save_screenshot(out_dir + "/01_title_sanctuary.png")

	# 2. Heroine close-up near Sanctuary Altar, Weapon Rack & shimmering water
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	GameState.run_rooms = ["sanctuary_start", "mossy_canopy", "relic_shrine", "sunken_ruins", "warden_glade"]
	_player.global_position = Vector2(1010, 860)
	_player.facing = 1.0
	_camera.snap_to_target()
	_camera.zoom = Vector2(1.55, 1.55)
	await _wait_frames(6)
	_save_screenshot(out_dir + "/02_heroine_closeup.png")
	_camera.zoom = Vector2.ONE

	# 3. Combat room showcasing Great Slash, Rally orange HP, Kill Streak & Thorn Sentinel
	GameState.add_relic("luminous_afterimage")
	GameState.add_relic("crescendo_blade")
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.take_damage(26.0)
	GameState.kill_streak = 4
	GameState.streak_changed.emit(4)
	await _load_room_index(1, false)
	var mc_floor := float(DataLoader.get_room("mossy_canopy").get("floor_y", 860.0))
	_player.global_position = Vector2(560, mc_floor)
	_player.facing = 1.0
	_player._rig.trigger_swing(0)
	_player._rig.update_visuals(0.016, Vector2(200, 0), 1.0, true, false, false, 0.0)
	_camera.snap_to_target()
	var fx := SlashFX.new()
	fx.setup(1.0, "side", 2, false)
	fx.global_position = _player.global_position + Vector2(0, -38)
	_fx_container.add_child(fx)
	await _wait_frames(2)
	_save_screenshot(out_dir + "/03_combat_parry_slash.png")

	# 4. Hollow Knight Spell showcase (Howling Wraiths + Vengeful Spirit)
	var hw := SpellFX.HowlingWraithsPillar.new()
	hw.global_position = _player.global_position + Vector2(0, -18)
	hw.setup(20.0)
	_fx_container.add_child(hw)
	var vs := SpellFX.VengefulSpiritWave.new()
	vs.global_position = _player.global_position + Vector2(140, -44)
	vs.setup(1.0, 40.0)
	_fx_container.add_child(vs)
	await _wait_frames(3)
	_save_screenshot(out_dir + "/04_spells_showcase.png")

	# 5. Twilight Shrine + Scroll Choice UI (prompt suppressed while modal open!)
	await _load_room_index(2, false)
	_player.global_position = Vector2(960, 860)
	_camera.snap_to_target()
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()
	await _wait_frames(6)
	_save_screenshot(out_dir + "/05_scroll_merchant_shrine.png")
	_scroll_ui.visible = false
	_hud.set_prompt_suppressed(false)

	# 6. Boss Arena with Root Warden & shimmering water
	await _load_room_index(4, false)
	_player.global_position = Vector2(680, 860)
	_camera.snap_to_target()
	await _wait_frames(8)
	_save_screenshot(out_dir + "/06_boss_arena.png")

	# 7. Biome 2 — Sunken Glass Conservatory Mirror Sanctum & Warden of Mirrors
	GameState.depth = 2
	GameState.run_rooms = ["conservatory_foyer", "conservatory_gallery", "moonlit_reliquary", "prism_vault", "mirror_sanctum"]
	await _load_room_index(4, false)
	_player.global_position = Vector2(680, 860)
	_camera.snap_to_target()
	await _wait_frames(8)
	_save_screenshot(out_dir + "/07_conservatory_mirror_boss.png")

	# 8. Biome 3 — Ashen Spire Sovereign Throne & Astral Sovereign
	GameState.depth = 3
	GameState.run_rooms = ["spire_vestibule", "gilded_nave", "astral_reliquary", "ember_cloister", "sovereign_throne"]
	await _load_room_index(4, false)
	_player.global_position = Vector2(680, 860)
	_camera.snap_to_target()
	await _wait_frames(8)
	_save_screenshot(out_dir + "/08_ashen_spire_sovereign.png")

	# 9. Biome 3 Alt Dual Boss — Eclipse Altar & Eclipse Twins
	GameState.depth = 3
	GameState.run_rooms = ["spire_vestibule", "gilded_nave", "astral_reliquary", "ember_cloister", "eclipse_altar"]
	await _load_room_index(4, false)
	_player.global_position = Vector2(680, 860)
	_camera.snap_to_target()
	await _wait_frames(8)
	_save_screenshot(out_dir + "/09_eclipse_twins_boss.png")

	print("PREVIEW_CAPTURE_COMPLETE: " + out_dir)
	await quit_game_cleanly(0)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _save_screenshot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("SAVED_SHOT: " + path)
