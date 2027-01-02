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
var _title_layer: TitleScreenUI
var _relic_ui: RelicChoiceUI
var _scroll_ui: ScrollChoiceUI
var _merchant_ui: MerchantUI
var _upgrade_ui: UpgradeUI
var _pause_ui: PauseUI
var _codex_ui: CodexUI
var _expedition_ui: ExpeditionUI
var _codex_opened_from_hub: bool = false
var _confirm_ui: ConfirmChoiceUI
var _run_end_ui: RunEndUI
var _story_curtain: StoryCurtainUI
var _pending_run_end_victory: bool = false
var _pending_run_end_summary: Dictionary = {}
var _pending_curse_chest: CursedChest = null
var _pending_gamble_shrine: GambleShrine = null
var _pending_pause_action: String = ""
var _death_seq_id: int = 0
var _death_pending: bool = false

var _exit_portals: Array[ExitPortal] = []
var _current_pedestal: RelicPedestal = null
var _pending_relic_choices: Array[Dictionary] = []
var _current_scroll_ped: ScrollPedestal = null
var _enemies_remaining: int = 0
var _room_cleared: bool = false
var _pending_wave2_defs: Array = []
var _wave2_seq_id: int = 0
var _current_encounter_mode: String = "normal"
var _current_room_data: Dictionary = {}
var _portal_warned_target: String = ""
var _in_title: bool = true
var _fade_rect: ColorRect
var _transitioning: bool = false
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
	_merchant_ui.scroll_choice_requested.connect(func():
		_current_scroll_ped = null
		AudioManager.set_bgm_paused_filter(true)
		get_tree().paused = true
		_hud.set_prompt_suppressed(true)
		_scroll_ui.open_scroll()
	)
	_merchant_ui.relic_choice_requested.connect(func():
		_current_pedestal = null
		var choices: Array[Dictionary] = GameState.pick_relic_choices(3)
		if choices.is_empty():
			GameState.salvage_relic_reward()
			AudioManager.set_bgm_paused_filter(false)
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
			_player.notify_modal_closed()
			return
		_pending_relic_choices = choices.duplicate(true)
		AudioManager.set_bgm_paused_filter(true)
		get_tree().paused = true
		_hud.set_prompt_suppressed(true)
		_relic_ui.open_choices(choices)
	)
	add_child(_merchant_ui)

	_upgrade_ui = UpgradeUI.new()
	_upgrade_ui.closed.connect(_on_overlay_closed)
	add_child(_upgrade_ui)

	_confirm_ui = ConfirmChoiceUI.new()
	_confirm_ui.confirmed.connect(func():
		var p_act := _pending_pause_action
		if p_act != "":
			_pending_pause_action = ""
			_execute_pause_leave(p_act)
			return
		var chest := _pending_curse_chest
		var shrine := _pending_gamble_shrine
		_pending_curse_chest = null
		_pending_gamble_shrine = null
		if chest != null and is_instance_valid(chest):
			chest.accept_curse(_player)
		elif shrine != null and is_instance_valid(shrine):
			var g_res := shrine.accept_gamble()
			AudioManager.set_bgm_paused_filter(false)
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
			_player.notify_modal_closed()
			if String(g_res.get("kind", "")) == "insufficient_hp":
				AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
				_hud.show_alert(LocaleManager.t("ui.gamble_confirm.insufficient_hp", "Not enough HP to sacrifice!"))
		else:
			AudioManager.set_bgm_paused_filter(false)
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
			_player.notify_modal_closed()
	)
	_confirm_ui.cancelled.connect(func():
		if _pending_pause_action != "":
			_pending_pause_action = ""
			_pause_ui.open_pause()
			return
		_pending_curse_chest = null
		_pending_gamble_shrine = null
		AudioManager.set_bgm_paused_filter(false)
		get_tree().paused = false
		_hud.set_prompt_suppressed(false)
		_player.notify_modal_closed()
	)
	add_child(_confirm_ui)

	_pause_ui = PauseUI.new()
	_pause_ui.resumed.connect(_on_pause_resumed)
	_pause_ui.restart_requested.connect(func(): _request_pause_leave("restart"))
	_pause_ui.return_to_title_requested.connect(func(): _request_pause_leave("title"))
	_pause_ui.codex_requested.connect(func():
		_pause_ui.visible = false
		_codex_ui.open_codex()
	)
	_pause_ui.quit_requested.connect(func(): _request_pause_leave("quit"))
	add_child(_pause_ui)

	_codex_ui = CodexUI.new()
	_codex_ui.closed.connect(func():
		if _in_title:
			AudioManager.set_bgm_paused_filter(false)
			if _title_layer != null:
				_title_layer.focus_codex()
		elif _codex_opened_from_hub:
			_codex_opened_from_hub = false
			AudioManager.set_bgm_paused_filter(false)
			get_tree().paused = false
			_hud.set_prompt_suppressed(false)
			if _player != null:
				_player.notify_modal_closed()
		else:
			_pause_ui.open_pause()
	)
	add_child(_codex_ui)

	_expedition_ui = ExpeditionUI.new()
	_expedition_ui.standard_requested.connect(_start_fresh_run)
	_expedition_ui.daily_requested.connect(_start_daily_run)
	_expedition_ui.boss_rush_requested.connect(_start_boss_rush)
	_expedition_ui.closed.connect(_on_overlay_closed)
	add_child(_expedition_ui)

	_run_end_ui = RunEndUI.new()
	_run_end_ui.new_run_requested.connect(_start_fresh_run)
	_run_end_ui.return_to_hub_requested.connect(func(): _enter_hub(false))
	_run_end_ui.return_to_title_requested.connect(_return_to_title)
	add_child(_run_end_ui)

	_story_curtain = StoryCurtainUI.new()
	_story_curtain.finished.connect(func():
		if not _pending_run_end_summary.is_empty():
			var v := _pending_run_end_victory
			var s := _pending_run_end_summary.duplicate(true)
			_pending_run_end_summary.clear()
			_run_end_ui.open_summary(v, s)
		else:
			_hud.set_hud_visible(true)
			get_tree().paused = false
			if _player != null:
				_player.notify_modal_closed()
	)
	add_child(_story_curtain)

	GameState.run_ended.connect(func(v, s):
		_death_pending = false
		_death_seq_id += 1
		_pending_pause_action = ""
		_pause_ui.visible = false
		_confirm_ui.visible = false
		AudioManager.set_bgm_paused_filter(true)
		get_tree().paused = true
		if v and _story_curtain != null and not _has_capture_flag() and DisplayServer.get_name() != "headless":
			_pending_run_end_victory = v
			_pending_run_end_summary = s.duplicate(true)
			_story_curtain.play_victory_epilogue()
		else:
			_run_end_ui.open_summary(v, s)
	)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

	_build_title_overlay()
	_build_fade_overlay()

	# Boot into Lantern Haven Home Hub as live animated title backdrop (preview_only keeps total_runs untouched!)
	GameState.start_new_run(0, true)
	var hub_rooms: Array[String] = ["hub_haven"]
	GameState.run_rooms = hub_rooms
	_load_room_index(0, false)
	_player.controls_enabled = false
	_hud.set_hud_visible(false)
	_set_signposts_title_hidden(true)
	_title_layer.visible = true
	_title_layer.focus_start()

	if _has_capture_flag():
		call_deferred("_run_preview_capture")
	elif _has_trailer_flag():
		call_deferred("_run_trailer_director")
	else:
		var direct_room := _get_cli_room_id()
		if direct_room != "" and not DataLoader.get_room(direct_room).is_empty():
			GameState.activate_preview_run()
			_in_title = false
			_title_layer.visible = false
			_hud.set_hud_visible(true)
			_touch_ui.set_gameplay_active(true)
			_set_signposts_title_hidden(false)
			_player.controls_enabled = true
			var direct_rooms: Array[String] = [direct_room]
			GameState.run_rooms = direct_rooms
			_load_room_index(0, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game_cleanly(0)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_auto_pause_if_playing()


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and Input.get_connected_joypads().is_empty():
		_auto_pause_if_playing()


func _auto_pause_if_playing() -> void:
	if _in_title or _death_pending or get_tree() == null or get_tree().paused:
		return
	if _player != null and _player._dead:
		return
	if _relic_ui.visible or _upgrade_ui.visible or _scroll_ui.visible or _merchant_ui.visible or _confirm_ui.visible or _codex_ui.visible or _expedition_ui.visible or _run_end_ui.visible:
		return
	get_tree().paused = true
	AudioManager.set_bgm_paused_filter(true)
	_hud.set_prompt_suppressed(true)
	_pause_ui.open_pause()


func quit_game_cleanly(exit_code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	if GameState.in_run:
		GameState.bank_run_motes_on_leave()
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
	var modal_open := _in_title or get_tree().paused or _relic_ui.visible or _upgrade_ui.visible or _scroll_ui.visible or _merchant_ui.visible or _confirm_ui.visible or _codex_ui.visible or _expedition_ui.visible or _run_end_ui.visible
	if DisplayServer.get_name() != "headless":
		var desired_mouse := Input.MOUSE_MODE_VISIBLE if modal_open else Input.MOUSE_MODE_HIDDEN
		if Input.get_mouse_mode() != desired_mouse:
			Input.set_mouse_mode(desired_mouse)
	var want_map := GameState.in_run and not modal_open and Input.is_action_pressed("toggle_map")
	var ratio := clampf(_player.global_position.x / maxf(_current_room_width, 1.0), 0.0, 1.0) if (_player != null and is_instance_valid(_player)) else 0.5
	_map_overlay.set_map_shown(want_map, ratio, _current_room_width)


func _unhandled_input(event: InputEvent) -> void:
	if _in_title:
		if event.is_action_pressed("pause") and _codex_ui.visible:
			_codex_ui.visible = false
			AudioManager.set_bgm_paused_filter(false)
			if _title_layer != null:
				_title_layer.focus_codex()
		return
	if event.is_action_pressed("pause"):
		if _death_pending or (_player != null and _player._dead):
			return
		if _codex_ui.visible:
			_codex_ui.visible = false
			if _codex_opened_from_hub:
				_codex_opened_from_hub = false
				AudioManager.set_bgm_paused_filter(false)
				get_tree().paused = false
				_hud.set_prompt_suppressed(false)
				if _player != null:
					_player.notify_modal_closed()
			else:
				_pause_ui.open_pause()
			return
		if _relic_ui.visible or _upgrade_ui.visible or _scroll_ui.visible or _merchant_ui.visible or _confirm_ui.visible or _expedition_ui.visible or _run_end_ui.visible:
			return
		if get_tree().paused:
			_on_pause_resumed()
		else:
			get_tree().paused = true
			AudioManager.set_bgm_paused_filter(true)
			_hud.set_prompt_suppressed(true)
			_pause_ui.open_pause()


func _build_title_overlay() -> void:
	_title_layer = TitleScreenUI.new()
	_title_layer.begin_requested.connect(func():
		_in_title = false
		_title_layer.visible = false
		_hud.set_hud_visible(true)
		_touch_ui.set_gameplay_active(true)
		_set_signposts_title_hidden(false)
		_player.controls_enabled = true
		if GameState.total_runs == 0 and _story_curtain != null and not _has_capture_flag() and DisplayServer.get_name() != "headless":
			_pending_run_end_summary.clear()
			_hud.set_hud_visible(false)
			get_tree().paused = true
			_story_curtain.play_opening()
	)
	_title_layer.boss_rush_requested.connect(_start_boss_rush)
	_title_layer.daily_requested.connect(_start_daily_run)
	_title_layer.save_slot_changed.connect(_on_title_slot_changed)
	_title_layer.codex_requested.connect(func(): _codex_ui.open_codex())
	_title_layer.settings_requested.connect(func(): _pause_ui.open_settings_only())
	_title_layer.quit_requested.connect(func(): quit_game_cleanly(0))
	add_child(_title_layer)


func _on_title_slot_changed(_slot: int) -> void:
	if not _in_title:
		return
	GameState.start_new_run(0, true)
	var hub_rooms: Array[String] = ["hub_haven"]
	GameState.run_rooms = hub_rooms
	_load_room_index(0, false)
	_player.controls_enabled = false
	_set_signposts_title_hidden(true)
	if _hud != null:
		_hud._refresh_onboarding_pill()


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


func _request_pause_leave(action: String) -> void:
	if not GameState.in_run or _in_title or GameState.current_room_id == "hub_haven":
		_execute_pause_leave(action)
		return
	_pending_pause_action = action
	_pause_ui.visible = false
	var bankable := GameState.get_bankable_motes()
	var title_key := "ui.pause_confirm.title_" + action
	var confirm_key := "ui.pause_confirm.confirm_" + action
	_confirm_ui.open_confirm(
		LocaleManager.t(title_key, "Leave Run?"),
		LocaleManager.tf("ui.pause_confirm.body_fmt", [bankable], "End current run?\n%d earned Spirit Motes will be saved to the Sanctuary."),
		LocaleManager.t(confirm_key, "Confirm"),
		LocaleManager.t("ui.pause_confirm.cancel", "Cancel")
	)


func _execute_pause_leave(action: String) -> void:
	if GameState.in_run:
		GameState.bank_run_motes_on_leave()
	match action:
		"restart":
			_start_fresh_run()
		"title":
			_return_to_title()
		"quit":
			quit_game_cleanly(0)


func _enter_hub(with_fade: bool = false) -> void:
	_death_pending = false
	_death_seq_id += 1
	_pending_pause_action = ""
	_codex_opened_from_hub = false
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	_expedition_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_pending_gamble_shrine = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	_touch_ui.set_gameplay_active(true)
	GameState.start_new_run(0, true)
	var hub_rooms: Array[String] = ["hub_haven"]
	GameState.run_rooms = hub_rooms
	_load_room_index(0, with_fade)
	_player.controls_enabled = true


func _start_fresh_run() -> void:
	if GameState.current_room_id == "hub_haven":
		GameState.preferred_starter_weapon_id = GameState.current_weapon_id
	var hub_weapon := GameState.preferred_starter_weapon_id
	_death_pending = false
	_death_seq_id += 1
	_pending_pause_action = ""
	_codex_opened_from_hub = false
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	_expedition_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_pending_gamble_shrine = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	_touch_ui.set_gameplay_active(true)
	GameState.start_new_run(0)
	if hub_weapon != "" and hub_weapon != GameState.current_weapon_id and GameState.is_weapon_unlocked(hub_weapon):
		GameState.equip_weapon(hub_weapon, "", 0)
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
	if GameState.current_room_id == "hub_haven":
		GameState.preferred_starter_weapon_id = GameState.current_weapon_id
	var hub_weapon := GameState.preferred_starter_weapon_id
	var info := GameState.get_daily_seed_info()
	_death_pending = false
	_death_seq_id += 1
	_pending_pause_action = ""
	_codex_opened_from_hub = false
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	_expedition_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_pending_gamble_shrine = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_in_title = false
	_title_layer.visible = false
	_hud.set_hud_visible(true)
	_touch_ui.set_gameplay_active(true)
	GameState.start_new_run(int(info["seed"]))
	if hub_weapon != "" and hub_weapon != GameState.current_weapon_id and GameState.is_weapon_unlocked(hub_weapon):
		GameState.equip_weapon(hub_weapon, "", 0)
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
	GameState.boss_opening_changed.emit(false)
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

	# Auto-collect any uncollected SpiritMotes from the outgoing room so loot is never lost on transition
	for m in get_tree().get_nodes_in_group("spirit_motes"):
		if is_instance_valid(m) and m is SpiritMote:
			GameState.add_motes((m as SpiritMote).value)
			m.queue_free()

	var enc_mode := "normal" if GameState.is_boss_rush else RunGenerator.get_room_encounter_mode(idx, room_type)
	var built := RoomBuilder.build_room(room_data, GameState.depth, _world_root, _fx_container, _player, {
		"encounter_mode": enc_mode,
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
		"on_hub_bench_rested": func(): _hud.show_alert(LocaleManager.t("ui.hub.bench_rested", "✦ Rested by the Lantern — Vitality & Energy Restored")),
		"on_hub_wardrobe": func():
			_codex_opened_from_hub = true
			AudioManager.set_bgm_paused_filter(true)
			get_tree().paused = true
			_hud.set_prompt_suppressed(true)
			_codex_ui.open_codex(1),
		"on_hub_codex": func():
			_codex_opened_from_hub = true
			AudioManager.set_bgm_paused_filter(true)
			get_tree().paused = true
			_hud.set_prompt_suppressed(true)
			_codex_ui.open_codex(0),
		"on_hub_npc_spoke": func(line: String): _hud.show_alert(line),
		"on_hub_expedition": func():
			AudioManager.set_bgm_paused_filter(true)
			get_tree().paused = true
			_hud.set_prompt_suppressed(true)
			_expedition_ui.open_expedition(),
	})
	_current_encounter_mode = String(built.get("encounter_mode", enc_mode))
	_current_room_data = room_data
	if room_id == "hub_haven":
		_populate_hub_phase2()
	_portal_warned_target = ""
	_wave2_seq_id += 1
	_pending_wave2_defs = (built.get("wave2_defs", []) as Array).duplicate(true)

	# Adaptive Ori-style orchestral BGM crossfade + combat stem layer
	if room_biome == "ashen_spire" and room_type != "boss":
		AudioManager.play_bgm("ashen_spire", 1.2)
	elif room_biome == "conservatory" and room_type != "boss":
		AudioManager.play_bgm("conservatory", 1.2)
	else:
		match room_type:
			"sanctuary", "relic", "hub":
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
	var is_hostile := _enemies_remaining > 0 and room_type != "sanctuary" and room_type != "relic" and room_type != "hub"
	GameState.set_room_combat_state(is_hostile)
	GameState.room_shield_active = is_hostile and int(GameState.get_stat_modifiers().get("room_shield_charges", 0)) > 0
	AudioManager.set_combat_intensity(_enemies_remaining > 0 and room_type == "combat", 0.9)
	if room_type == "boss" and GameState.curse_remaining > 0:
		GameState.curse_remaining = 0
		GameState.curse_changed.emit(0)
		if not _in_title and _hud != null:
			_hud.show_alert(LocaleManager.t("ui.hud.boss_curse_lifted", "✦ BOSS PRESENCE LIFTED THE CURSE!"))
	if room_type == "boss" and not _in_title and not _has_capture_flag():
		var b_enemies: Array = room_data.get("enemies", [])
		var intro_id := "eclipse_twins" if room_id == "eclipse_altar" else (String((b_enemies[0] as Dictionary).get("type", "")) if not b_enemies.is_empty() else "")
		if intro_id != "":
			_hud.show_boss_intro(intro_id)
			AudioManager.play_sfx("boss_intro_sting", -2.5, 0.02)
			AudioManager.duck_bgm(-6.5, 0.9)
			_camera.add_zoom_kick(0.05)
			var tip_room := room_id
			var tip_tw := create_tween()
			tip_tw.tween_interval(1.65)
			tip_tw.tween_callback(func():
				if GameState.current_room_id == tip_room and not _in_title and _hud != null:
					_hud.show_alert(LocaleManager.t("ui.hud.boss_opening_tip", "✦ Dash through attacks (purple gem ready) or Parry to create a 3s OPENING!"))
			)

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
	if _enemies_remaining == 0 and not _pending_wave2_defs.is_empty():
		var wave_defs := _pending_wave2_defs.duplicate(true)
		_pending_wave2_defs.clear()
		_enemies_remaining = wave_defs.size()
		_wave2_seq_id += 1
		var seq_id := _wave2_seq_id
		AudioManager.play_sfx("telegraph_boss", -2.5, 0.08)
		_hud.show_alert(LocaleManager.t("ui.hud.wave2_alert", "✦ WAVE 2 — REINFORCEMENTS!"))
		var ring_positions: Array[Vector2] = []
		for w_def in wave_defs:
			var wp := RoomBuilder.snap_to_walkable_floor(RoomBuilder.resolve_pos(w_def, _current_room_data), _current_room_data)
			ring_positions.append(wp)
			var warn := Node2D.new()
			warn.global_position = wp + Vector2(0.0, -40.0)
			warn.z_index = 12
			var ring_sp := Sprite2D.new()
			ring_sp.texture = GlowTextureFactory.get_ring_glow(128, 0.16)
			ring_sp.modulate = Color(1.0, 0.30, 0.26, 0.95)
			ring_sp.scale = Vector2(0.35, 0.35)
			warn.add_child(ring_sp)
			_fx_container.add_child(warn)
			var wtw := ring_sp.create_tween().set_parallel(true)
			wtw.tween_property(ring_sp, "scale", Vector2(1.35, 1.35), 0.85).set_ease(Tween.EASE_OUT)
			wtw.tween_property(ring_sp, "modulate:a", 0.20, 0.85)
			wtw.chain().tween_callback(warn.queue_free)
		_spawn_wave2_after_delay(seq_id, wave_defs, ring_positions)
		return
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
		if _current_encounter_mode == "elite" and rtype == "combat":
			var sped := ScrollPedestal.new()
			var spawn_pos := _player.global_position
			var room_center_x := _current_room_width * 0.5
			for ep in _exit_portals:
				if ep != null and is_instance_valid(ep):
					var dx := spawn_pos.x - ep.global_position.x
					if absf(dx) < 130.0:
						var push_dir := 1.0 if room_center_x >= ep.global_position.x else -1.0
						spawn_pos.x = ep.global_position.x + push_dir * 130.0
			spawn_pos.x = clampf(spawn_pos.x, 160.0, maxf(160.0, _current_room_width - 160.0))
			sped.position = RoomBuilder.snap_to_walkable_floor(spawn_pos, _current_room_data)
			sped.scroll_opened.connect(_on_scroll_opened)
			_world_root.add_child(sped)
			_hud.show_alert(LocaleManager.t("ui.hud.elite_cleared", "✦ ELITE CLEARED — BONUS SCROLL!"))
		# Clear remaining curse on solo Boss defeat so cursed chest into boss is never unwinnable
		if rtype == "boss":
			if GameState.curse_remaining > 0:
				GameState.curse_remaining = 0
				GameState.curse_changed.emit(0)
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
			if not GameState.is_boss_rush:
				var ped := RelicPedestal.new()
				ped.position = Vector2(1120.0, 860.0)
				ped.pedestal_opened.connect(_on_pedestal_opened)
				_world_root.add_child(ped)


func _spawn_wave2_after_delay(seq_id: int, wave_defs: Array, ring_positions: Array[Vector2]) -> void:
	await get_tree().create_timer(0.85, false).timeout
	if seq_id != _wave2_seq_id or not is_inside_tree():
		return
	var spawned := 0
	for i in range(wave_defs.size()):
		var w_def: Dictionary = wave_defs[i] as Dictionary
		var w_pos := ring_positions[i] if i < ring_positions.size() else RoomBuilder.snap_to_walkable_floor(RoomBuilder.resolve_pos(w_def, _current_room_data), _current_room_data)
		var w_en := RoomBuilder.spawn_enemy_instance(
			String(w_def.get("type", "")),
			w_pos,
			GameState.depth,
			_world_root,
			_fx_container,
			_player,
			_on_enemy_defeated,
			String(w_def.get("elite_affix", ""))
		)
		if w_en != null:
			spawned += 1
			PlayerVFX.spawn_ring_burst(_fx_container, w_pos + Vector2(0.0, -40.0), Color(1.0, 0.52, 0.36, 0.92), 96.0)
	_enemies_remaining = spawned
	if spawned == 0:
		_on_enemy_defeated(null)


func _get_portal_warning(target_room_id: String) -> String:
	for ch in _world_root.get_children():
		if ch is RelicPedestal and not (ch as RelicPedestal).used:
			return LocaleManager.t("ui.prompts.warn_unclaimed_reward", "Unclaimed reward remains in this room — interact again to leave")
		if ch is ScrollPedestal and not (ch as ScrollPedestal).used:
			return LocaleManager.t("ui.prompts.warn_unclaimed_reward", "Unclaimed reward remains in this room — interact again to leave")
		if ch is ParkourChest and not (ch as ParkourChest).opened:
			return LocaleManager.t("ui.prompts.warn_unclaimed_reward", "Unclaimed reward remains in this room — interact again to leave")
	if target_room_id != "" and String(DataLoader.get_room(target_room_id).get("type", "")) == "boss":
		if GameState.hp / maxf(GameState.max_hp, 1.0) < 0.30:
			return LocaleManager.t("ui.prompts.warn_low_hp_boss", "HP below 30% before Boss! Interact again to enter anyway")
	return ""


func _on_portal_entered(target_room_id: String = "") -> void:
	var warn := _get_portal_warning(target_room_id)
	if warn != "" and _portal_warned_target != target_room_id:
		_portal_warned_target = target_room_id
		_hud.show_alert(warn)
		AudioManager.play_sfx("ui_move", -2.5, 0.0, 0.80)
		if _player != null and is_instance_valid(_player):
			for ep in _exit_portals:
				if ep != null and is_instance_valid(ep) and (ep.target_room_id == target_room_id or target_room_id == ""):
					_player.register_interactable(ep)
		return
	AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
	_portal_warned_target = ""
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
	var choices: Array[Dictionary] = pedestal.cached_choices if not pedestal.cached_choices.is_empty() else GameState.pick_relic_choices(3)
	if choices.is_empty():
		pedestal.mark_used()
		return
	pedestal.cached_choices = choices.duplicate(true)
	_pending_relic_choices = pedestal.cached_choices.duplicate(true)
	_current_pedestal = pedestal
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_relic_ui.open_choices(choices)


func _on_relic_chosen(relic_id: String) -> void:
	GameState.add_relic(relic_id)
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	_pending_relic_choices.clear()
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_relic_replaced(old_id: String, new_id: String) -> void:
	GameState.replace_relic(old_id, new_id)
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	_pending_relic_choices.clear()
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_relic_salvaged() -> void:
	GameState.salvage_relic_reward()
	if _current_pedestal != null and is_instance_valid(_current_pedestal):
		_current_pedestal.mark_used()
		_current_pedestal = null
	_pending_relic_choices.clear()
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_relic_cancelled() -> void:
	if _current_pedestal == null and _player != null and is_instance_valid(_player):
		# Spawn a pedestal at the player's feet keeping cached choices (no free reroll on cancel!)
		var dropped := RelicPedestal.new()
		dropped.position = _player.global_position
		dropped.cached_choices = _pending_relic_choices.duplicate(true)
		dropped.pedestal_opened.connect(_on_pedestal_opened)
		_world_root.add_child(dropped)
	_pending_relic_choices.clear()
	_current_pedestal = null
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_altar_opened() -> void:
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_upgrade_ui.open_menu()


func _on_scroll_opened(ped: ScrollPedestal) -> void:
	_current_scroll_ped = ped
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_challenge_won(_chest: ChallengeChest) -> void:
	GameState.grant_next_blueprint()
	_current_scroll_ped = null
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_reward_door_opened(_door: RewardDoor) -> void:
	_current_scroll_ped = null
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()


func _on_scroll_chosen(stat_name: String) -> void:
	GameState.add_scroll(stat_name)
	if _current_scroll_ped != null and is_instance_valid(_current_scroll_ped):
		_current_scroll_ped.mark_used()
		_current_scroll_ped = null
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_scroll_cancelled() -> void:
	if _current_scroll_ped == null and _player != null and is_instance_valid(_player):
		# Spawn a pedestal at the player's feet so chest/door rewards are never lost on cancel
		var dropped := ScrollPedestal.new()
		dropped.position = _player.global_position
		dropped.scroll_opened.connect(_on_scroll_opened)
		_world_root.add_child(dropped)
	_current_scroll_ped = null
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _return_to_title() -> void:
	_death_pending = false
	_death_seq_id += 1
	_pending_pause_action = ""
	get_tree().paused = false
	_camera.clear_hitstop()
	_pause_ui.visible = false
	_codex_ui.visible = false
	_expedition_ui.visible = false
	_codex_opened_from_hub = false
	_run_end_ui.visible = false
	_relic_ui.visible = false
	_upgrade_ui.visible = false
	_scroll_ui.visible = false
	_merchant_ui.visible = false
	_confirm_ui.visible = false
	_pending_curse_chest = null
	_pending_gamble_shrine = null
	_merchant_ui.reset_stock()
	_hud.set_prompt_suppressed(false)
	_hud.set_hud_visible(false)
	_touch_ui.set_gameplay_active(false)
	AudioManager.set_bgm_paused_filter(false)
	_in_title = true
	GameState.start_new_run(0, true)
	var hub_rooms: Array[String] = ["hub_haven"]
	GameState.run_rooms = hub_rooms
	_load_room_index(0, false)
	_player.controls_enabled = false
	_set_signposts_title_hidden(true)
	_title_layer.visible = true
	DebugLogger.log_event("return_to_title", {})
	_title_layer.focus_start()


func _on_curse_prompt_requested(chest: CursedChest) -> void:
	_pending_curse_chest = chest
	_pending_gamble_shrine = null
	AudioManager.set_bgm_paused_filter(true)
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
	AudioManager.set_bgm_paused_filter(true)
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
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_scroll_ui.open_scroll()
	_on_shockwave_requested(_player.global_position + Vector2(0, -36), 0.85)


func _on_merchant_opened() -> void:
	AudioManager.set_bgm_paused_filter(true)
	get_tree().paused = true
	_hud.set_prompt_suppressed(true)
	_merchant_ui.open_shop()


func _populate_hub_phase2() -> void:
	# 1. Strolling unlocked Sanctuary pets around the bench (purely cosmetic, zero collisions)
	var unlocked_ids: Array[String] = []
	for p_def in GameState.PET_DEFS:
		var pid := String(p_def["id"])
		if pid != GameState.active_pet_id and GameState.is_pet_unlocked(pid):
			unlocked_ids.append(pid)
	var count := mini(4, unlocked_ids.size())
	for i in range(count):
		var anchor := Node2D.new()
		anchor.position = Vector2(640.0 + float(i) * 95.0, 860.0)
		_world_root.add_child(anchor)
		var pet := CompanionPet.new()
		pet.target = anchor
		pet.position = anchor.position + Vector2(-30.0, -78.0)
		pet.set_pet_id(unlocked_ids[i])
		_world_root.add_child(pet)
		# Override automatic pet_changed binding so Hub display pets stay distinct
		if GameState.pet_changed.is_connected(pet.set_pet_id):
			GameState.pet_changed.disconnect(pet.set_pet_id)

	# 2. Progressive Sanctuary canopy lanterns (1 + defeated bosses + max ascension unlocked, up to 6)
	var lit_lanterns := clampi(1 + GameState.defeated_bosses.size() + GameState.max_ascension_unlocked, 1, 6)
	var lantern_xs: Array[float] = [560.0, 820.0, 1080.0, 1340.0, 1580.0, 1780.0]
	for i in range(lit_lanterns):
		var l := PointLight2D.new()
		l.texture = GlowTextureFactory.get_radial_glow(192, 2.1)
		l.color = Color(1.0, 0.84, 0.50, 1.0)
		l.energy = 0.72
		l.texture_scale = 3.1
		l.position = Vector2(lantern_xs[i], 560.0 + (32.0 if (i % 2 == 1) else 0.0))
		_world_root.add_child(l)


func _on_shockwave_requested(world_pos: Vector2, strength: float) -> void:
	var vp := get_viewport().get_canvas_transform() * world_pos
	var sz := get_viewport().get_visible_rect().size
	var uv := Vector2(clampf(vp.x / maxf(sz.x, 1.0), 0.0, 1.0), clampf(vp.y / maxf(sz.y, 1.0), 0.0, 1.0))
	_atmosphere.trigger_shockwave(uv, strength)


func _on_overlay_closed() -> void:
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_pause_resumed() -> void:
	_pause_ui.visible = false
	AudioManager.set_bgm_paused_filter(false)
	get_tree().paused = false
	if _in_title:
		if _title_layer != null:
			_title_layer.focus_start()
		return
	_hud.set_prompt_suppressed(false)
	_player.notify_modal_closed()


func _on_player_died() -> void:
	_death_pending = true
	_death_seq_id += 1
	var my_seq := _death_seq_id
	_pause_ui.visible = false
	_confirm_ui.visible = false
	_pending_pause_action = ""
	AudioManager.set_bgm_paused_filter(false)
	AudioManager.set_combat_intensity(false, 0.5)
	await get_tree().create_timer(0.95).timeout
	if my_seq != _death_seq_id or not _death_pending or _in_title:
		return
	_death_pending = false
	GameState.end_run(false)


func _get_cli_room_id() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--room="):
			return arg.substr(7).strip_edges()
	return ""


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
	await PreviewCapturer.run(self)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame
