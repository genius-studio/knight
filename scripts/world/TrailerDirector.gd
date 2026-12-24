class_name TrailerDirector
extends RefCounted

const TOTAL_FPS := 60
const SEED_VALUE := 202604

var _main: Node2D
var _player: Player
var _camera: CameraRig
var _caption_layer: CanvasLayer
var _caption_lbl: Label
var _sub_lbl: Label
var _caption_alpha: float = 0.0
var _caption_target: float = 0.0
var _total_frames: int = 0
var _saved_hitstop: float = 1.0
var _saved_shake: float = 1.0


func run(main: Node2D) -> void:
	_main = main
	_player = main.get("_player") as Player
	_camera = main.get("_camera") as CameraRig
	_saved_hitstop = SettingsManager.hitstop_scale
	_saved_shake = SettingsManager.shake_scale
	# Enable frame-accurate Movie Maker hitstop so crisp freeze-frames, jiggle & zoom kicks record faithfully!
	SettingsManager.hitstop_scale = 1.0
	SettingsManager.shake_scale = 0.95
	_camera.movie_hitstop_mode = true

	_build_caption_overlay()
	_release_all_inputs()

	# Clean deterministic run setup
	GameState.start_new_run(SEED_VALUE)
	GameState.run_rooms = ["sanctuary_start", "mossy_canopy", "relic_shrine", "sunken_ruins", "warden_glade"]
	await _main._load_room_index(0, false)
	_player.controls_enabled = true
	_player._invuln_timer = 999.0
	_main.set("_in_title", true)
	(_main.get("_title_layer") as CanvasLayer).visible = true
	(_main.get("_hud") as GameHUD).set_hud_visible(false)
	_main._set_signposts_title_hidden(true)

	# Hide buttons during trailer opening/outro for a pure exhibition title frame
	_set_title_buttons_visible(false)

	# =========================================================================
	# BEAT 1 (0.0s – 6.5s | 390 frames): Glimmerwood Sanctuary Opening
	# =========================================================================
	var fade := _main.get("_fade_rect") as ColorRect
	fade.color = Color(0.01, 0.04, 0.08, 1.0)
	_player.global_position = Vector2(360.0, 860.0)
	_player.facing = 1.0
	_camera.zoom = Vector2(1.18, 1.18)
	_camera.snap_to_target()

	# 0.0–0.6s fade in from black with Title Logo
	await _fade_frames(36, 1.0, 0.0)
	# 0.6–2.4s hold Title Logo over shimmering Sanctuary
	await _wait_frames(108)
	# 2.4–2.9s dissolve Title into live HUD & gameplay
	_main.set("_in_title", false)
	(_main.get("_title_layer") as CanvasLayer).visible = false
	(_main.get("_hud") as GameHUD).set_hud_visible(true)
	_main._set_signposts_title_hidden(false)
	_set_caption("Explore a Hand-Painted Woodland", "Glimmerwood Sanctuary")
	await _zoom_and_walk_frames(160, 1.18, 1.0, true, false)
	# Brief hop & pause past Sanctuary Altar & Weapon Rack
	_press("jump")
	await _wait_frames(16)
	_release("jump")
	await _wait_frames(34)
	_release("move_right")
	_clear_caption()
	await _fade_frames(36, 0.0, 1.0) # End Beat 1: 390f (6.5s)

	# =========================================================================
	# BEAT 2 (6.5s – 16.0s | 570 frames): Movement, Monarch Wings & Shade Cloak
	# =========================================================================
	GameState.add_relic("aerial_ballet") # Enables crisp Monarch Wings triple jump
	await _main._load_room_index(1, false)
	_player.global_position = Vector2(280.0, 860.0)
	_player.facing = 1.0
	_player._invuln_timer = 999.0
	_camera.zoom = Vector2(1.0, 1.0)
	_camera.snap_to_target()
	await _fade_frames(24, 1.0, 0.0)
	_set_caption("Precision Movement", "Double Jump  ·  Shadow Dash")

	# Sprint right & leap into Monarch Wings double/triple jump arc!
	_press("move_right")
	await _wait_frames(34)
	_tap_jump()
	await _wait_frames(24)
	_tap_jump() # Monarch Wings 1
	await _wait_frames(24)
	_tap_jump() # Monarch Wings 2 (Triple Jump!)
	await _wait_frames(18)
	_player._dash_cooldown = 0.0
	_player._shade_cloak_ready = true
	_press("dash")
	await _wait_frames(8)
	_release("dash")
	await _wait_frames(38)
	_release("move_right")

	# Land, pivot left, jump & Shade Cloak back across the mossy canopy
	_press("move_left")
	await _wait_frames(30)
	_tap_jump()
	await _wait_frames(22)
	_tap_jump()
	await _wait_frames(18)
	_player._dash_cooldown = 0.0
	_press("dash")
	await _wait_frames(8)
	_release("dash")
	await _wait_frames(34)
	_release("move_left")

	# Sprint right again towards the enemies with heroic jump-in landing
	_press("move_right")
	await _wait_frames(46)
	_tap_jump()
	await _wait_frames(22)
	_tap_jump()
	await _wait_frames(30)
	_release("move_right")
	await _wait_frames(188) # Smooth settling + showcasing painted canopy vistas (total 570f)
	_clear_caption()

	# =========================================================================
	# BEAT 3 (16.0s – 30.0s | 840 frames): Combat, Parry, Pogo & 3 SOUL Spells
	# =========================================================================
	_set_caption("Fluid Combat & Energy Spells", "Parry  ·  Down Strike  ·  Arcane Arts")
	GameState.add_scroll("brutality")
	GameState.add_scroll("tactics")
	GameState.add_relic("crescendo_blade")
	GameState.add_relic("luminous_afterimage")

	# Intentionally show orange Rally HP recovery bar on HUD
	GameState.hp = GameState.max_hp
	GameState.take_damage(24.0)
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)

	var mods := GameState.get_stat_modifiers()
	# Position facing an active enemy in mossy_canopy (or nearest living foe)
	var foe := _find_nearest_enemy()
	if foe != null:
		_player.global_position = Vector2(foe.global_position.x - 155.0, 860.0)
		_player.facing = 1.0
	else:
		_player.global_position = Vector2(960.0, 860.0)
		_player.facing = 1.0
	_camera.snap_to_target()
	_camera.zoom = Vector2(1.26, 1.26) # Tighter combat framing so hitstop, jiggle & sparks pop!
	AudioManager.duck_bgm(-4.5, 13.0) # Put crisp hit SFX & Sub-bass forward in trailer mix
	await _wait_frames(32)

	# Live knockback 3-hit nail combo -> dash chase -> finisher launch!
	for hit_i in range(3):
		_player._attack_cooldown = 0.0
		_player._perform_attack(0.0, mods, false, false, false)
		await _wait_frames(20 if hit_i < 2 else 28)
		if hit_i == 1:
			# Chase knocked-back foe with quick snap forward
			_press("move_right")
			await _wait_frames(10)
			_release("move_right")
	await _wait_frames(24)

	# Dramatic mid-air Down-Pogo bounce (now passes right through one-way platforms!)
	_player.velocity.y = -760.0
	await _wait_frames(18)
	_player._attack_cooldown = 0.0
	_player._perform_attack(1.0, mods, false, false, true)
	await _wait_frames(46)

	# Dramatic Parry Clang showcase!
	foe = _find_nearest_enemy()
	if foe != null:
		_player.global_position = Vector2(foe.global_position.x - 95.0, 860.0)
		_player.facing = 1.0
	_player._trigger_parry(foe)
	await _wait_frames(64)

	# Spell 1: Vengeful Spirit
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player._attack_cooldown = 0.0
	_player._cast_vengeful_spirit(mods)
	await _wait_frames(74)

	# Spell 2: Howling Wraiths
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player._attack_cooldown = 0.0
	_player._cast_howling_wraiths(mods)
	await _wait_frames(86)

	# Spell 3: Desolate Dive slam (rise then crash!)
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player.velocity = Vector2(0.0, -760.0)
	await _wait_frames(22)
	_player._attack_cooldown = 0.0
	_player._cast_desolate_dive(mods)
	await _wait_frames(74)

	# Follow-through hold + Great Slash flourish + fade out
	_player._attack_cooldown = 0.0
	_player._perform_attack(0.0, mods, true, false, false)
	await _wait_frames(272)
	_clear_caption()
	_camera.zoom = Vector2.ONE
	await _fade_frames(36, 0.0, 1.0) # End Beat 3: 840f (30.0s)

	# =========================================================================
	# BEAT 4 (30.0s – 39.0s | 540 frames): Twilight Shrine, Merchant & Build UI
	# =========================================================================
	await _main._load_room_index(2, false)
	var merch_pos := Vector2(1380.0, 860.0)
	for child in (_main.get("_world_root") as Node2D).get_children():
		if child is SpiritMerchant:
			merch_pos = (child as Node2D).global_position
			break
	_player.global_position = Vector2(merch_pos.x - 190.0, 860.0)
	_player.facing = 1.0
	_player._invuln_timer = 999.0
	_camera.zoom = Vector2(1.26, 1.26)
	_camera.snap_to_target()
	await _fade_frames(24, 1.0, 0.0)
	_set_caption("Forged by Every Choice", "Wandering Merchant  ·  Scrolls  ·  Relics")

	# Walk up beside the newly hand-painted Spirit Merchant so her lantern glows
	_press("move_right")
	await _wait_frames(28)
	_release("move_right")
	await _wait_frames(112)

	# Open Scroll Choice UI (Brutality / Tactics / Survival emblems!)
	var scroll_ui := _main.get("_scroll_ui") as ScrollChoiceUI
	(_main.get("_hud") as GameHUD).set_prompt_suppressed(true)
	_main.get_tree().paused = true
	scroll_ui.open_scroll()
	await _wait_frames(186) # 3.1s hold
	scroll_ui.visible = false
	GameState.add_scroll("brutality")

	# Open Relic Choice UI briefly (3 random build-defining relics)
	var relic_ui := _main.get("_relic_ui") as RelicChoiceUI
	var choices := GameState.pick_relic_choices(3)
	if not choices.is_empty():
		relic_ui.open_choices(choices)
		await _wait_frames(136) # 2.26s hold
		relic_ui.visible = false
		GameState.add_relic(String(choices[0]["id"]))
	else:
		await _wait_frames(136)

	_main.get_tree().paused = false
	(_main.get("_hud") as GameHUD).set_prompt_suppressed(false)
	_clear_caption()
	_camera.zoom = Vector2.ONE
	await _fade_frames(54, 0.0, 1.0) # End Beat 4: 540f (39.0s)

	# =========================================================================
	# BEAT 5 (39.0s – 52.5s | 810 frames): Biome 2 — Warden of Mirrors Boss
	# =========================================================================
	GameState.depth = 2
	GameState.run_rooms = RunGenerator.generate_run(SEED_VALUE + 62, [], 2)
	await _main._load_room_index(4, false)
	_player.global_position = Vector2(680.0, 860.0)
	_player.facing = 1.0
	_player._invuln_timer = 999.0
	GameState.hp = GameState.max_hp
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_camera.zoom = Vector2(1.08, 1.08)
	_camera.snap_to_target()
	AudioManager.duck_bgm(-3.0, 12.5)
	await _fade_frames(28, 1.0, 0.0)
	_set_caption("Sunken Glass Conservatory", "Boss  ·  Warden of Mirrors")

	mods = GameState.get_stat_modifiers()
	# Charge toward boss
	_press("move_right")
	await _wait_frames(58)
	_release("move_right")
	_player._attack_cooldown = 0.0
	_player._perform_attack(0.0, mods, false, false, false)
	await _wait_frames(26)
	_player._attack_cooldown = 0.0
	_player._perform_attack(0.0, mods, false, false, false)
	await _wait_frames(38)

	# Shade Cloak dodge through prism volley + jump + double jump
	_player._dash_cooldown = 0.0
	_player._shade_cloak_ready = true
	_press("move_left")
	_press("dash")
	await _wait_frames(8)
	_release("dash")
	await _wait_frames(26)
	_release("move_left")
	_player.facing = 1.0

	# Vengeful Spirit volley into boss
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player._attack_cooldown = 0.0
	_player._cast_vengeful_spirit(mods)
	await _wait_frames(72)

	# Leap high with Monarch Wings & Desolate Dive
	_press("move_right")
	_tap_jump()
	await _wait_frames(24)
	_tap_jump()
	await _wait_frames(28)
	_release("move_right")
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player._attack_cooldown = 0.0
	_player._cast_desolate_dive(mods)
	await _wait_frames(96)

	# Dramatic Howling Wraiths climax under the boss arena skylight
	GameState.soul = GameState.MAX_SOUL
	GameState.soul_changed.emit(GameState.soul, GameState.MAX_SOUL)
	_player._attack_cooldown = 0.0
	_player._cast_howling_wraiths(mods)
	await _wait_frames(110)

	# Final Great Slash + brief dodge showcase
	_player._attack_cooldown = 0.0
	_player._perform_attack(0.0, mods, true, false, false)
	await _wait_frames(262)
	_clear_caption()
	await _fade_frames(34, 0.0, 1.0) # End Beat 5: 810f (52.5s)

	# =========================================================================
	# BEAT 6 (52.5s – 60.0s | 450 frames): Title Outro Hold & Fade to Black
	# =========================================================================
	GameState.depth = 1
	GameState.run_rooms = ["sanctuary_start", "mossy_canopy", "relic_shrine", "sunken_ruins", "warden_glade"]
	await _main._load_room_index(0, false)
	_main.set("_in_title", true)
	(_main.get("_title_layer") as CanvasLayer).visible = true
	(_main.get("_hud") as GameHUD).set_hud_visible(false)
	_main._set_signposts_title_hidden(true)
	_set_title_buttons_visible(false)
	_player.controls_enabled = false
	_player.global_position = Vector2(960.0, 860.0)
	_player.facing = 1.0
	_camera.zoom = Vector2(1.12, 1.12)
	_camera.snap_to_target()
	AudioManager.play_bgm("sanctuary", 0.9)

	# Fade in Title Outro (0.6s) + hold with gentle zoom drift (6.1s) + fade out (0.8s)
	await _fade_frames(36, 1.0, 0.0)
	for i in range(366):
		var t := float(i) / 365.0
		var z := lerpf(1.12, 1.03, t)
		_camera.zoom = Vector2(z, z)
		await _step_frame()
	await _fade_frames(48, 0.0, 1.0) # End Beat 6: 450f (60.0s)

	_release_all_inputs()
	_camera.movie_hitstop_mode = false
	_camera.clear_hitstop()
	SettingsManager.hitstop_scale = _saved_hitstop
	SettingsManager.shake_scale = _saved_shake
	print("TRAILER_RECORD_COMPLETE: frames=%d duration=%.2fs" % [_total_frames, float(_total_frames) / float(TOTAL_FPS)])
	await _main.quit_game_cleanly(0)


func _build_caption_overlay() -> void:
	_caption_layer = CanvasLayer.new()
	_caption_layer.layer = 25
	_caption_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_main.add_child(_caption_layer)

	var serif := LocaleManager.get_ui_font(true)
	var sans := LocaleManager.get_ui_font(false)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -126
	box.offset_bottom = -34
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_layer.add_child(box)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.add_theme_font_override("font", serif)
	_caption_lbl.add_theme_font_size_override("font_size", 32)
	_caption_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, 0.0))
	_caption_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.0))
	_caption_lbl.add_theme_constant_override("outline_size", 6)
	box.add_child(_caption_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", sans)
	_sub_lbl.add_theme_font_size_override("font_size", 16)
	_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.92, 0.0))
	_sub_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.0))
	_sub_lbl.add_theme_constant_override("outline_size", 3)
	box.add_child(_sub_lbl)


func _set_caption(title: String, subtitle: String = "") -> void:
	if _caption_lbl != null:
		_caption_lbl.text = title
	if _sub_lbl != null:
		_sub_lbl.text = subtitle
	_caption_target = 1.0


func _clear_caption() -> void:
	_caption_target = 0.0


func _set_title_buttons_visible(vis: bool) -> void:
	for k in ["_start_btn", "_codex_title_btn", "_lang_btn", "_quit_btn", "_title_hint"]:
		var node: Variant = _main.get(k)
		if node is CanvasItem:
			(node as CanvasItem).visible = vis


func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := 99999.0
	for e in _main.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var d := _player.global_position.distance_to((e as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = e as Node2D
	return best


func _tap_jump() -> void:
	_player._jump_buffer = Player.JUMP_BUFFER_TIME


func _press(action: String) -> void:
	if InputMap.has_action(action):
		Input.action_press(action)


func _release(action: String) -> void:
	if InputMap.has_action(action):
		Input.action_release(action)


func _release_all_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack", "pogo_attack", "dash", "skill", "heal", "interact"]:
		if InputMap.has_action(act):
			Input.action_release(act)


func _step_frame() -> void:
	_caption_alpha = move_toward(_caption_alpha, _caption_target, 1.0 / 18.0)
	if _caption_lbl != null:
		_caption_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88, _caption_alpha))
		_caption_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, _caption_alpha * 0.92))
	if _sub_lbl != null:
		_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.92, _caption_alpha * 0.88))
		_sub_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, _caption_alpha * 0.85))
	await _main.get_tree().process_frame
	_total_frames += 1


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await _step_frame()


func _fade_frames(n: int, from_a: float, to_a: float) -> void:
	var fade := _main.get("_fade_rect") as ColorRect
	for i in range(n):
		var t := float(i + 1) / float(maxi(n, 1))
		fade.color.a = lerpf(from_a, to_a, t)
		await _step_frame()


func _zoom_and_walk_frames(n: int, from_z: float, to_z: float, walk_right: bool, walk_left: bool) -> void:
	if walk_right:
		_press("move_right")
	elif walk_left:
		_press("move_left")
	for i in range(n):
		var t := float(i + 1) / float(maxi(n, 1))
		var z := lerpf(from_z, to_z, t)
		_camera.zoom = Vector2(z, z)
		await _step_frame()
