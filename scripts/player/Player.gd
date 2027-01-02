class_name Player
extends CharacterBody2D

signal player_died
signal player_hurt(intensity: float)
signal impact_flash_requested(intensity: float, col: Color)
signal interact_prompt_changed(text: String)
signal shockwave_requested(world_pos: Vector2, strength: float)

const GRAVITY_RISE := 2620.0
const GRAVITY_APEX := 1420.0
const APEX_VY_THRESHOLD := 145.0
const GRAVITY_FALL := 3650.0
const GRAVITY_JUMP_CUT := 4800.0
const MAX_FALL_SPEED := 1260.0
const JUMP_VELOCITY := -1020.0
const DOUBLE_JUMP_VELOCITY := -890.0
const POGO_BOUNCE_VELOCITY := -880.0
const WALL_SLIDE_MAX_SPEED := 190.0
const WALL_JUMP_VX := 490.0
const WALL_JUMP_VY := -900.0
const GROUND_ACCEL := 6800.0
const GROUND_DECEL := 7800.0
const AIR_ACCEL := 5200.0
const AIR_DECEL := 3400.0
const DASH_SPEED := 1100.0
const DASH_DURATION := 0.24
const SHADE_CLOAK_COOLDOWN := 1.50
const COYOTE_TIME := 0.145
const JUMP_BUFFER_TIME := 0.14
const HURT_INVULN_TIME := 1.25
const HURT_CONTROL_LOCK := 0.16
const NAIL_ART_CHARGE_TIME := 0.68
const FOCUS_CHANNEL_TIME := 0.78
const SLASH_ACTIVE_DURATION := 0.085

var facing: float = 1.0
var controls_enabled: bool = true
var camera_rig: CameraRig = null
var fx_container: Node2D = null

var _rig: HeroineRig
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _jump_cut_active: bool = false
var _pre_land_vy: float = 0.0
var _prev_move_dir: float = 0.0
var _jumps_left: int = 2
var _wall_slide_dir: float = 0.0
var _wall_jump_lock: float = 0.0
var _swing_facing_lock: float = 0.0
var _recoil_timer: float = 0.0
var _recoil_vx: float = 0.0
var _spell_stall_timer: float = 0.0
var _hurt_lock_timer: float = 0.0

var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: float = 1.0
var _air_dash_available: bool = true
var _afterimage_timer: float = 0.0
var _last_dash_end_age: float = 9.0
var _dash_gap_timer: float = 2.0
var _dash_was_deliberate: bool = true

var _shade_cloak_ready: bool = true
var _shade_cloak_timer: float = 0.0
var _is_shade_dashing: bool = false
var _shade_crit_timer: float = 0.0
var _spell_ward_timer: float = 0.0
var _parry_haste_timer: float = 0.0
var _echo_hit_count: int = 0

var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _attack_hold_time: float = 0.0
var _nail_art_charged: bool = false
var _active_slash: Dictionary = {}
var _active_slash_timer: float = 0.0
const DELIBERATE_PARRY_MIN_GAP := 0.42
var _active_slash_elapsed: float = 0.0
var _since_last_attack: float = 10.0
var _last_attack_gap: float = 10.0
var _swap_weapon_cooldown: float = 0.0
var _active_slash_hit_ids: Dictionary = {}
var _active_cyclone: SpellFX.CycloneSlashFX = null
var _cyclone_timer: float = 0.0
var _dash_momentum_timer: float = 0.0
var _dash_momentum_vx: float = 0.0
var _last_safe_ground_pos: Vector2 = Vector2.ZERO

var _is_diving: bool = false
var _dive_timer: float = 0.0
var _dive_windup_timer: float = 0.0
var _attack_buffer: float = 0.0
var _pogo_buffer: float = 0.0
var _joy_axis_held: Dictionary = {}
var _last_interact_prompt: String = ""
var _focus_completed_this_press: bool = false
var _focus_started_this_press: bool = false
var _modal_release_guard: bool = false
var _dash_buffer: float = 0.0
var _skill_buffer: float = 0.0
var _last_buf_ms: int = 0
var _rumble_end_ms: int = 0
var _rumble_strength: float = 0.0
var _heal_hold_time: float = 0.0
var _is_focusing: bool = false

var _invuln_timer: float = 0.0
var _drop_through_timer: float = 0.0
var _was_grounded: bool = true
var _dead: bool = false
var _interactables: Array[Node] = []
var _footstep_timer: float = 0.0
var _wall_slide_sfx_timer: float = 0.0
var _focus_hum_played: bool = false


func _ready() -> void:
	add_to_group("player")
	collision_layer = 4 # Player (Layer 3)
	collision_mask = 1 | 2 # World + OneWay
	floor_snap_length = 8.0

	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 14.0
	shape.height = 46.0
	col.shape = shape
	col.position = Vector2(0, -37.0)
	add_child(col)

	_rig = HeroineRig.new()
	add_child(_rig)

	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * 20.0, sin(a) * 5.0))
	shadow.polygon = pts
	shadow.color = Color(0.0, 0.04, 0.08, 0.45)
	shadow.z_index = -1
	add_child(shadow)

	InputDeviceTracker.device_changed.connect(_on_device_changed)
	LocaleManager.locale_changed.connect(func(_l): _update_interact_prompt())
	GameState.one_shot_protected.connect(_on_one_shot_protected)
	GameState.weapon_changed.connect(func(w: Dictionary):
		if _rig != null:
			_rig.set_weapon_data(w)
	)


func _is_action_rising_edge(event: InputEvent, action: String) -> bool:
	if event is InputEventJoypadMotion:
		var now_pressed := Input.is_action_pressed(action)
		var was_pressed := bool(_joy_axis_held.get(action, false))
		_joy_axis_held[action] = now_pressed
		return now_pressed and not was_pressed
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	return event.is_action_pressed(action)


func _clear_active_cyclone() -> void:
	_cyclone_timer = 0.0
	if _active_cyclone != null and is_instance_valid(_active_cyclone):
		_active_cyclone.queue_free()
	_active_cyclone = null


func notify_modal_closed() -> void:
	_attack_buffer = 0.0
	_pogo_buffer = 0.0
	_dash_buffer = 0.0
	_skill_buffer = 0.0
	_jump_buffer = 0.0
	_attack_hold_time = 0.0
	_nail_art_charged = false
	_heal_hold_time = 0.0
	_is_focusing = false
	_focus_hum_played = false
	_focus_completed_this_press = false
	_focus_started_this_press = false
	_modal_release_guard = true


func _input(event: InputEvent) -> void:
	if _dead or not controls_enabled or get_tree().paused or _modal_release_guard:
		return
	if _is_action_rising_edge(event, "attack"):
		_attack_buffer = 0.14
	if _is_action_rising_edge(event, "pogo_attack"):
		_pogo_buffer = 0.14
	if _is_action_rising_edge(event, "dash"):
		_dash_buffer = 0.14
	if _is_action_rising_edge(event, "skill"):
		_skill_buffer = 0.14
	if _is_action_rising_edge(event, "jump") and not (is_on_floor() and Input.is_action_pressed("move_down")):
		_jump_buffer = JUMP_BUFFER_TIME


func reset_for_room(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	_last_safe_ground_pos = spawn_pos
	velocity = Vector2.ZERO
	_dead = false
	if _rig != null:
		_rig.is_dead = false
	_is_dashing = false
	_is_shade_dashing = false
	_is_diving = false
	_dive_windup_timer = 0.0
	_attack_buffer = 0.0
	_pogo_buffer = 0.0
	_dash_buffer = 0.0
	_skill_buffer = 0.0
	_last_buf_ms = Time.get_ticks_msec()
	_jump_cut_active = false
	_pre_land_vy = 0.0
	_prev_move_dir = 0.0
	_swing_facing_lock = 0.0
	_recoil_timer = 0.0
	_recoil_vx = 0.0
	_spell_stall_timer = 0.0
	_hurt_lock_timer = 0.0
	_active_slash.clear()
	_active_slash_timer = 0.0
	_active_slash_elapsed = 0.0
	_swap_weapon_cooldown = 0.0
	_active_slash_hit_ids.clear()
	_joy_axis_held.clear()
	_clear_active_cyclone()
	_dash_momentum_timer = 0.0
	_dash_momentum_vx = 0.0
	_is_focusing = false
	_nail_art_charged = false
	_attack_hold_time = 0.0
	_heal_hold_time = 0.0
	_dash_timer = 0.0
	_dash_cooldown = 0.0
	_attack_cooldown = 0.0
	_since_last_attack = 10.0
	_last_attack_gap = 10.0
	_invuln_timer = 0.0
	_jumps_left = 2 + int(GameState.get_stat_modifiers().get("extra_jumps", 0))
	_spell_ward_timer = 0.0
	_parry_haste_timer = 0.0
	_echo_hit_count = 0
	_air_dash_available = true
	_interactables.clear()
	_last_interact_prompt = ""
	_focus_completed_this_press = false
	_focus_started_this_press = false
	_modal_release_guard = false
	interact_prompt_changed.emit("")
	visible = true


func register_interactable(node: Node) -> void:
	if not _interactables.has(node):
		_interactables.append(node)
	_update_interact_prompt()


func unregister_interactable(node: Node) -> void:
	_interactables.erase(node)
	_update_interact_prompt()


func _on_device_changed(_d: String) -> void:
	_update_interact_prompt()


func _update_interact_prompt() -> void:
	var best := _get_nearest_interactable()
	var next_prompt := ""
	if best == null:
		next_prompt = ""
	elif best.has_method("get_prompt_text"):
		next_prompt = String(best.get_prompt_text())
	else:
		next_prompt = "%s Interact" % InputDeviceTracker.get_prompt("interact")
	if next_prompt != _last_interact_prompt:
		_last_interact_prompt = next_prompt
		interact_prompt_changed.emit(next_prompt)


func _get_nearest_interactable() -> Node:
	var best_priority: Node = null
	var best_prio_d := 99999999.0
	var best_portal: Node = null
	var best_portal_d := 99999999.0
	for n in _interactables:
		if is_instance_valid(n) and n is Node2D:
			var d := global_position.distance_squared_to((n as Node2D).global_position)
			if n is ExitPortal:
				if d < best_portal_d:
					best_portal_d = d
					best_portal = n
			else:
				if d < best_prio_d:
					best_prio_d = d
					best_priority = n
	return best_priority if best_priority != null else best_portal


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_since_last_attack = minf(10.0, _since_last_attack + delta)
	if not _interactables.is_empty():
		_update_interact_prompt()
	if _modal_release_guard:
		var any_held := false
		for guard_act in ["dash", "heal", "jump", "attack", "pogo_attack", "skill"]:
			if Input.is_action_pressed(guard_act):
				any_held = true
				break
		if not any_held:
			_modal_release_guard = false

	var mods := GameState.get_stat_modifiers()
	var move_speed := float(mods["move_speed"]) * (1.30 if _parry_haste_timer > 0.0 else 1.0)

	var now_ms := Time.get_ticks_msec()
	var real_dt := 0.0 if _last_buf_ms == 0 else clampf(float(now_ms - _last_buf_ms) / 1000.0, 0.0, 0.1)
	_last_buf_ms = now_ms
	if _attack_buffer > 0.0:
		_attack_buffer = maxf(0.0, _attack_buffer - real_dt)
	if _pogo_buffer > 0.0:
		_pogo_buffer = maxf(0.0, _pogo_buffer - real_dt)
	if _dash_buffer > 0.0:
		_dash_buffer = maxf(0.0, _dash_buffer - real_dt)
	if _skill_buffer > 0.0:
		_skill_buffer = maxf(0.0, _skill_buffer - real_dt)
	if _jump_buffer > 0.0:
		_jump_buffer = maxf(0.0, _jump_buffer - real_dt)

	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _swap_weapon_cooldown > 0.0:
		_swap_weapon_cooldown = maxf(0.0, _swap_weapon_cooldown - delta)
	if _active_slash_timer > 0.0:
		_active_slash_elapsed += delta
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_index = 0
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _wall_jump_lock > 0.0:
		_wall_jump_lock = maxf(0.0, _wall_jump_lock - delta)
	if _swing_facing_lock > 0.0:
		_swing_facing_lock = maxf(0.0, _swing_facing_lock - delta)
	if _recoil_timer > 0.0:
		_recoil_timer = maxf(0.0, _recoil_timer - delta)
	if _spell_stall_timer > 0.0:
		_spell_stall_timer = maxf(0.0, _spell_stall_timer - delta)
	if _hurt_lock_timer > 0.0:
		_hurt_lock_timer = maxf(0.0, _hurt_lock_timer - delta)
	if _shade_crit_timer > 0.0:
		_shade_crit_timer = maxf(0.0, _shade_crit_timer - delta)
	if _cyclone_timer > 0.0:
		_cyclone_timer = maxf(0.0, _cyclone_timer - delta)
		if _cyclone_timer <= 0.0 or _active_cyclone == null or not is_instance_valid(_active_cyclone):
			_cyclone_timer = 0.0
			_active_cyclone = null
	if _dash_momentum_timer > 0.0:
		_dash_momentum_timer = maxf(0.0, _dash_momentum_timer - delta)
	_last_dash_end_age += delta
	_dash_gap_timer = minf(10.0, _dash_gap_timer + delta)
	if _drop_through_timer > 0.0:
		_drop_through_timer -= delta
		if _drop_through_timer <= 0.0:
			collision_mask = 1 | 2

	# Shade Cloak recharge
	if not _shade_cloak_ready:
		_shade_cloak_timer -= delta
		if _shade_cloak_timer <= 0.0:
			_shade_cloak_ready = true
			GameState.shade_cloak_changed.emit(true, 1.0)
		else:
			GameState.shade_cloak_changed.emit(false, 1.0 - _shade_cloak_timer / SHADE_CLOAK_COOLDOWN)

	var move_x := 0.0
	var aim_y := 0.0
	if controls_enabled:
		move_x = Input.get_axis("move_left", "move_right")
		aim_y = Input.get_axis("move_up", "move_down")
		if absf(move_x) > 0.12 and _wall_jump_lock <= 0.0 and _swing_facing_lock <= 0.0 and _hurt_lock_timer <= 0.0 and not _is_dashing and not _is_diving:
			facing = 1.0 if move_x > 0.0 else -1.0

		# Interact priority (guard so ↑ gamepad interact never hijacks Up-Slash or Rising Blast)
		if Input.is_action_just_pressed("interact") and not Input.is_action_pressed("attack") and not Input.is_action_pressed("skill"):
			var target := _get_nearest_interactable()
			if target != null and target.has_method("interact"):
				target.interact(self)
				_sync_rig(delta, false)
				return

		# Dual-weapon quick swap with cooldown to prevent attack-cancel DPS exploit
		if Input.is_action_just_pressed("swap_weapon") and _swap_weapon_cooldown <= 0.0 and GameState.swap_weapon():
			_swap_weapon_cooldown = 0.42
			_combo_index = 0
			_attack_cooldown = maxf(_attack_cooldown, 0.22)
			AudioManager.play_sfx("weapon_equip", -2.0, 0.06)
			var swapped_w := GameState.get_active_weapon()
			var sw_id := String(swapped_w.get("id", "luminous_nail"))
			DebugLogger.log_event("player_weapon_swap", { "weapon": sw_id })
			var sw_col := Color(String(swapped_w.get("color", "#64f8ff")))
			_rig.trigger_weapon_swap(sw_col)
			_spawn_ring_burst(global_position + Vector2(0, -40), Color(sw_col.r, sw_col.g, sw_col.b, 0.94), 68.0)
			var flourish := SlashFX.new()
			flourish.setup(facing, "side", 0, false, sw_id, Color(sw_col.r, sw_col.g, sw_col.b, 0.85))
			flourish.scale = Vector2.ONE * 0.62
			flourish.global_position = global_position + Vector2(facing * 12.0, -42.0)
			_add_fx(flourish)
			var w_lbl := Label.new()
			w_lbl.text = "⚔ " + LocaleManager.entity_field("weapons", sw_id, "name", String(swapped_w.get("name", sw_id)))
			w_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
			w_lbl.add_theme_font_size_override("font_size", 16)
			w_lbl.add_theme_color_override("font_color", sw_col.lightened(0.22))
			w_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.95))
			w_lbl.add_theme_constant_override("outline_size", 4)
			w_lbl.position = global_position + Vector2(-46.0, -118.0)
			w_lbl.z_index = 20
			_add_fx(w_lbl)
			var ltw := w_lbl.create_tween().set_parallel(true)
			ltw.tween_property(w_lbl, "position:y", w_lbl.position.y - 34.0, 0.58).set_ease(Tween.EASE_OUT)
			ltw.tween_property(w_lbl, "modulate:a", 0.0, 0.58).set_delay(0.18)
			ltw.chain().tween_callback(w_lbl.queue_free)

		# Healing: Quick Tap (< 0.35s) = Healing Potion, Hold >= 0.55s with Energy = Channel Heal!
		if _modal_release_guard:
			pass
		else:
			var can_focus := is_on_floor() and absf(move_x) < 0.25 and GameState.soul >= GameState.SPELL_SOUL_COST and GameState.hp < GameState.max_hp
			if Input.is_action_pressed("heal"):
				if can_focus:
					_heal_hold_time += delta
					_is_focusing = _heal_hold_time > 0.12 or _focus_completed_this_press
					if _is_focusing:
						_focus_started_this_press = true
					if _is_focusing and not _focus_hum_played:
						_focus_hum_played = true
						AudioManager.play_sfx("focus_channel", -6.0, 0.03)
					if _heal_hold_time >= FOCUS_CHANNEL_TIME:
						GameState.mark_combat_activity()
						if GameState.spend_soul(GameState.SPELL_SOUL_COST):
							GameState.heal(36.0)
							GameState.mark_onboarding_step("heal")
							AudioManager.play_sfx("focus_complete", -2.0, 0.04)
							DebugLogger.log_event("player_heal", { "kind": "focus", "hp_after": roundf(GameState.hp) })
							_rumble(0.35, 0.30, 0.10)
							_spawn_heal_burst()
						_focus_completed_this_press = true
						_heal_hold_time = 0.0
						_focus_hum_played = false
						# Keep focusing pose seamlessly when another charge is available (Hollow Knight style)
						_is_focusing = GameState.soul >= GameState.SPELL_SOUL_COST and GameState.hp < GameState.max_hp
				else:
					_heal_hold_time = 0.0
					_is_focusing = false
					_focus_hum_played = false
			elif Input.is_action_just_released("heal"):
				if not _focus_completed_this_press and not _focus_started_this_press and _heal_hold_time < 0.35:
					if GameState.hp < GameState.max_hp and GameState.use_flask():
						GameState.mark_onboarding_step("heal")
						AudioManager.play_sfx("heal_flask", -2.0, 0.04)
						DebugLogger.log_event("player_heal", { "kind": "flask", "hp_after": roundf(GameState.hp) })
						_rumble(0.28, 0.20, 0.08)
						_spawn_heal_burst()
				_focus_completed_this_press = false
				_focus_started_this_press = false
				_heal_hold_time = 0.0
				_is_focusing = false
				_focus_hum_played = false
			else:
				_focus_completed_this_press = false
				_focus_started_this_press = false
				_heal_hold_time = 0.0
				_is_focusing = false
				_focus_hum_played = false

		# Dash / Shade Cloak (buffered across hitstop)
		if not _modal_release_guard and (_dash_buffer > 0.0 or Input.is_action_just_pressed("dash")) and _dash_cooldown <= 0.0 and (_air_dash_available or is_on_floor()) and not _is_diving:
			_dash_buffer = 0.0
			_start_dash(move_x, mods)

		# Dedicated Down-Pogo Attack (N) + Standard Attack & Nail Arts (J, buffered across hitstop)
		if (_pogo_buffer > 0.0 or Input.is_action_just_pressed("pogo_attack")) and _attack_cooldown <= 0.0 and not _is_diving:
			_pogo_buffer = 0.0
			if not is_on_floor():
				_drop_through_timer = maxf(_drop_through_timer, 0.20)
				collision_mask = 1
				_perform_attack(1.0, mods, false, false, true)
			elif _is_standing_on_one_way_only():
				_drop_through_timer = 0.22
				collision_mask = 1
				position.y += 4.0
				velocity.y = maxf(velocity.y, 85.0)
				_perform_attack(1.0, mods, false, false, true)
			else:
				_perform_attack(0.0, mods, false, false, false)
			_attack_hold_time = 0.0
			_nail_art_charged = false
		elif _cyclone_timer > 0.0 and (_attack_buffer > 0.0 or Input.is_action_just_pressed("attack")) and not _is_diving:
			_attack_buffer = 0.0
			if _active_cyclone != null and is_instance_valid(_active_cyclone) and _active_cyclone.extend_spin():
				_cyclone_timer += 0.13
				_attack_cooldown = maxf(_attack_cooldown, 0.14)
				AudioManager.play_sfx("slash_2", -4.5, 0.04, 1.15)
		elif (_attack_buffer > 0.0 or Input.is_action_just_pressed("attack")) and _attack_cooldown <= 0.0 and not _is_diving:
			_attack_buffer = 0.0
			_perform_attack(aim_y, mods, false, false, false)
			_attack_hold_time = 0.0
			_nail_art_charged = false
		elif Input.is_action_pressed("attack") and not _is_diving:
			_attack_hold_time += delta
			if _attack_hold_time >= NAIL_ART_CHARGE_TIME and not _nail_art_charged:
				_nail_art_charged = true
				AudioManager.play_sfx("nail_charge_ready", -3.0, 0.03)
		elif Input.is_action_just_released("attack"):
			if _nail_art_charged:
				_execute_nail_art(aim_y, mods)
			_attack_hold_time = 0.0
			_nail_art_charged = false

		# Energy Spells (Cost 33 Energy; Spell-Cancel allowed during melee recovery!)
		if (_skill_buffer > 0.0 or Input.is_action_just_pressed("skill")) and _spell_stall_timer <= 0.0 and not _is_diving and not _is_dashing:
			_skill_buffer = 0.0
			if aim_y < -0.55:
				if GameState.spend_soul(GameState.SPELL_SOUL_COST):
					DebugLogger.log_event("player_spell", { "spell": "rising_blast", "soul_after": roundf(GameState.soul) })
					_cast_howling_wraiths(mods)
			elif aim_y > 0.55:
				if GameState.spend_soul(GameState.SPELL_SOUL_COST):
					DebugLogger.log_event("player_spell", { "spell": "ground_slam", "soul_after": roundf(GameState.soul) })
					_cast_desolate_dive(mods)
			else:
				if GameState.spend_soul(GameState.SPELL_SOUL_COST):
					DebugLogger.log_event("player_spell", { "spell": "energy_wave", "soul_after": roundf(GameState.soul) })
					_cast_vengeful_spirit(mods)

		# Jump buffer & drop-through (jump press buffered in _input across hitstop)
		if Input.is_action_just_pressed("jump") and aim_y > 0.55 and is_on_floor():
			_drop_through_timer = 0.22
			collision_mask = 1
			velocity.y = 140.0
			position.y += 4.0
			_jump_buffer = 0.0

		if Input.is_action_just_released("jump") and velocity.y < -160.0 and not _is_dashing and not _is_diving:
			_jump_cut_active = true
			velocity.y *= 0.62
	else:
		_jump_buffer = 0.0

	var grounded := is_on_floor()
	if grounded:
		if _is_diving and _dive_windup_timer <= 0.0:
			_finish_desolate_dive(mods)
		elif not _was_grounded and not _is_diving:
			var impact := clampf(_pre_land_vy / 980.0, 0.30, 1.0)
			_rig.trigger_land_squash(impact)
			AudioManager.play_sfx("land_thud", lerpf(-9.5, -5.0, impact), 0.10)
			_spawn_dust_burst(global_position, int(lerpf(5.0, 12.0, impact)))
			if impact > 0.78 and camera_rig != null:
				camera_rig.add_shake(0.18, Vector2.DOWN)
		elif absf(move_x) > 0.25 and absf(get_real_velocity().x) > 35.0 and not _is_dashing:
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.24
				AudioManager.play_footstep()
		else:
			_footstep_timer = 0.08
		_coyote_timer = COYOTE_TIME
		_jump_cut_active = false
		_jumps_left = 2 + int(mods["extra_jumps"])
		_air_dash_available = true
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	if _spell_ward_timer > 0.0:
		_spell_ward_timer = maxf(0.0, _spell_ward_timer - delta)
	if _parry_haste_timer > 0.0:
		_parry_haste_timer = maxf(0.0, _parry_haste_timer - delta)
	_was_grounded = grounded

	# Mantis Claw wall slide detection (resets air dash & double jump just like HK!)
	_wall_slide_dir = 0.0
	if not grounded and is_on_wall() and velocity.y > 0.0 and absf(move_x) > 0.15 and not _is_diving:
		var wall_normal := get_wall_normal()
		if (move_x < 0.0 and wall_normal.x > 0.5) or (move_x > 0.0 and wall_normal.x < -0.5):
			_wall_slide_dir = -signf(wall_normal.x)
			_air_dash_available = true
			_jumps_left = 1 + int(mods["extra_jumps"])
			_wall_slide_sfx_timer -= delta
			if _wall_slide_sfx_timer <= 0.0:
				_wall_slide_sfx_timer = 0.20
				AudioManager.play_sfx("wall_slide", -11.5, 0.10)
	else:
		_wall_slide_sfx_timer = 0.0

	if _is_diving:
		_invuln_timer = maxf(_invuln_timer, 0.2)
		if _dive_windup_timer > 0.0:
			_dive_windup_timer -= delta
			velocity.x = 0.0
			velocity.y = move_toward(velocity.y, 120.0, 1200.0 * delta)
			if _dive_windup_timer <= 0.0:
				velocity = Vector2(0.0, 1280.0)
		else:
			_dive_timer -= delta
			velocity = Vector2(0.0, 1280.0)
			if _dive_timer <= 0.0:
				_finish_desolate_dive(mods)
	elif _is_dashing:
		_dash_timer -= delta
		velocity = Vector2(_dash_dir * DASH_SPEED, 0.0)
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.032
			_spawn_afterimage(_is_shade_dashing)
		if _dash_timer <= 0.0 or (_jump_buffer > 0.0 and is_on_floor() and _dash_timer <= 0.06):
			_is_dashing = false
			_is_shade_dashing = false
			_last_dash_end_age = 0.0
			velocity.x = move_x * move_speed
	else:
		if _jump_buffer > 0.0:
			if _coyote_timer > 0.0:
				velocity.y = JUMP_VELOCITY
				if _last_dash_end_age <= 0.085:
					_dash_momentum_timer = 0.22
					_dash_momentum_vx = _dash_dir * move_speed * 1.24
					velocity.x = _dash_momentum_vx
				_jump_cut_active = false
				_coyote_timer = 0.0
				_jump_buffer = 0.0
				_jumps_left = 1 + int(mods["extra_jumps"])
				GameState.mark_onboarding_step("jump")
				_rig.trigger_jump_squash()
				AudioManager.play_sfx("jump", -5.5, 0.06)
				_spawn_dust_burst(global_position, 6)
			elif _wall_slide_dir != 0.0:
				velocity.x = -_wall_slide_dir * WALL_JUMP_VX
				velocity.y = WALL_JUMP_VY
				_jump_cut_active = false
				facing = -_wall_slide_dir
				_wall_jump_lock = 0.13
				_jump_buffer = 0.0
				_jumps_left = 1 + int(mods["extra_jumps"])
				GameState.mark_onboarding_step("jump")
				_rig.trigger_jump_squash()
				AudioManager.play_sfx("jump", -5.0, 0.08)
				_spawn_dust_burst(global_position + Vector2(_wall_slide_dir * 12.0, -24.0), 6)
			elif _jumps_left > 0:
				var max_air_jumps := 1 + int(mods["extra_jumps"])
				var is_triple := (_jumps_left < max_air_jumps)
				velocity.y = DOUBLE_JUMP_VELOCITY
				_jump_cut_active = false
				_jumps_left -= 1
				_jump_buffer = 0.0
				GameState.mark_onboarding_step("jump")
				_rig.trigger_monarch_wings(is_triple)
				AudioManager.play_sfx("double_jump", -4.5, 0.05)
				var wings := SpellFX.MonarchWingsFX.new()
				wings.global_position = global_position + Vector2(0, -44)
				wings.setup(is_triple, self)
				_add_fx(wings)

		# Snappy horizontal micro-acceleration with subtle apex air-control boost & launch/skid dust
		var move_dir := signf(move_x) if absf(move_x) > 0.12 else 0.0
		if grounded and move_dir != 0.0 and move_dir != _prev_move_dir and not _is_dashing:
			_spawn_dust_burst(global_position + Vector2(-move_dir * 10.0, 0.0), 4)
		_prev_move_dir = move_dir

		if _hurt_lock_timer > 0.0:
			pass
		elif _recoil_timer > 0.0:
			velocity.x = _recoil_vx
		elif _is_focusing:
			velocity.x = 0.0
		elif _spell_stall_timer > 0.0:
			# Preserve cast kickback recoil instead of hard-zeroing velocity.x on frame 0
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		elif _wall_jump_lock <= 0.0:
			var apex_boost := 1.07 if (not grounded and absf(velocity.y) < APEX_VY_THRESHOLD) else 1.0
			var target_vx := move_x * move_speed * apex_boost
			if _dash_momentum_timer > 0.0:
				if absf(move_x) > 0.12 and signf(move_x) != signf(_dash_momentum_vx):
					_dash_momentum_timer = 0.0
				elif not grounded and absf(move_x) > 0.12:
					target_vx = _dash_momentum_vx
			var accel := (GROUND_ACCEL if grounded else AIR_ACCEL) if absf(move_x) > 0.12 else (GROUND_DECEL if grounded else AIR_DECEL)
			velocity.x = move_toward(velocity.x, target_vx, accel * delta)

		if _spell_stall_timer > 0.0:
			velocity.y = 0.0
		else:
			# 3-stage parabolic gravity: crisp rise -> brief floaty apex -> weighty fall (with smooth release cut)
			var g := GRAVITY_FALL
			if velocity.y < 0.0:
				if _jump_cut_active:
					g = GRAVITY_JUMP_CUT
				elif absf(velocity.y) < APEX_VY_THRESHOLD:
					g = GRAVITY_APEX
				else:
					g = GRAVITY_RISE
			elif absf(velocity.y) < APEX_VY_THRESHOLD:
				g = GRAVITY_APEX
			if velocity.y > 0.0 and _cyclone_timer > 0.0:
				g *= 0.32
			velocity.y += g * delta
			if velocity.y > 0.0 and _cyclone_timer > 0.0:
				velocity.y = minf(velocity.y, 210.0)
			if _wall_slide_dir != 0.0 and velocity.y > WALL_SLIDE_MAX_SPEED:
				velocity.y = WALL_SLIDE_MAX_SPEED
			elif velocity.y > MAX_FALL_SPEED:
				velocity.y = MAX_FALL_SPEED

	_pre_land_vy = maxf(0.0, velocity.y)
	move_and_slide()
	if is_on_floor() and _invuln_timer <= 0.0 and not _dead:
		_last_safe_ground_pos = global_position
	if velocity.y < -120.0 and is_on_ceiling():
		_try_corner_correction()
	elif not is_on_floor() and not _is_dashing and not _is_diving and is_on_wall() and absf(move_x) > 0.15 and velocity.y >= -220.0 and velocity.y <= 320.0:
		_try_ledge_nudge(move_x)
	if _active_slash_timer > 0.0:
		_active_slash_timer = maxf(0.0, _active_slash_timer - delta)
		_evaluate_active_slash()
	_sync_rig(delta, _wall_slide_dir != 0.0)


func _try_corner_correction() -> void:
	# Forgiving ±12px ceiling edge nudge so ascending jumps slide cleanly around platform corners
	var probes: Array[float] = [6.0, -6.0, 12.0, -12.0]
	for dx in probes:
		if not test_move(global_transform, Vector2(dx, 0.0)):
			var shifted := global_transform
			shifted.origin.x += dx
			if not test_move(shifted, Vector2(0.0, -10.0)):
				global_position.x += dx
				return


func _try_ledge_nudge(move_x: float) -> void:
	# Dead Cells-inspired forgiving ledge step-up (<= 16px) so near-miss jumps glide cleanly onto platforms
	var step_heights: Array[float] = [6.0, 12.0, 16.0]
	var push_dir := signf(move_x)
	for dy in step_heights:
		if not test_move(global_transform, Vector2(0.0, -dy)):
			var shifted := global_transform
			shifted.origin.y -= dy
			if not test_move(shifted, Vector2(push_dir * 8.0, 0.0)):
				global_position.y -= dy
				global_position.x += push_dir * 4.0
				velocity.y = minf(velocity.y, 0.0)
				return


func _sync_rig(delta: float, wall_sliding: bool) -> void:
	_rig.is_shade_dashing = _is_shade_dashing
	_rig.is_focusing = _is_focusing
	_rig.nail_art_charged = _nail_art_charged
	_rig.shade_cloak_ready = _shade_cloak_ready
	_rig.update_visuals(delta, velocity, facing, is_on_floor(), wall_sliding, _is_dashing, _invuln_timer)


func _start_dash(move_x: float, mods: Dictionary) -> void:
	# Dead Cells-style Dash-Cancel: dashing during attack recovery cancels lock & shortens cooldown
	if _attack_cooldown > 0.0 or _swing_facing_lock > 0.0 or _active_slash_timer > 0.0:
		_swing_facing_lock = 0.0
		_recoil_timer = 0.0
		_active_slash_timer = 0.0
		_active_slash.clear()
		_attack_cooldown = minf(_attack_cooldown, 0.06)
		GameState.run_dash_cancels += 1
		DebugLogger.log_event("player_dash_cancel", { "room_id": GameState.current_room_id })
	_clear_active_cyclone()
	_is_dashing = true
	_dash_timer = DASH_DURATION
	_dash_cooldown = float(mods["dash_cooldown"])
	GameState.mark_onboarding_step("dash")
	_dash_dir = signf(move_x) if absf(move_x) > 0.15 else facing
	facing = _dash_dir
	if not is_on_floor():
		_air_dash_available = false
	_afterimage_timer = 0.0
	_dash_was_deliberate = (_dash_gap_timer >= 0.68)
	_dash_gap_timer = 0.0
	DebugLogger.log_event("player_dash", { "shade": _shade_cloak_ready, "deliberate": _dash_was_deliberate, "room_id": GameState.current_room_id })

	if _shade_cloak_ready:
		_is_shade_dashing = true
		_shade_cloak_ready = false
		_shade_cloak_timer = SHADE_CLOAK_COOLDOWN
		_invuln_timer = maxf(_invuln_timer, DASH_DURATION + 0.14)
		_shade_crit_timer = 0.85
		GameState.shade_cloak_changed.emit(false, 0.0)
		AudioManager.play_sfx("shade_cloak", -3.0, 0.06)
		_rumble(0.28, 0.22, 0.07)
		_spawn_ring_burst(global_position + Vector2(0, -38), Color(0.55, 0.40, 1.0, 0.90), 54.0)
	else:
		# Normal Mothwing Dash: fast positioning burst WITHOUT phasing through attacks!
		_is_shade_dashing = false
		var sd_soul := float(mods.get("shadow_dash_soul_gain", 0.0))
		if sd_soul > 0.0:
			GameState.add_soul(sd_soul)
		AudioManager.play_sfx("dash", -4.0, 0.06)
		_spawn_ring_burst(global_position + Vector2(0, -38), Color(0.45, 0.98, 1.0, 0.85), 38.0)

	var burst_dmg := float(mods["dash_burst_damage"])
	if burst_dmg > 0.0:
		_trigger_dash_detonation(global_position + Vector2(0, -36), float(mods["dash_burst_radius"]), burst_dmg, _make_aoe_hit_info(mods))
	var ignite_dps := float(mods.get("dash_ignite_dps", 0.0))
	if ignite_dps > 0.0:
		_trigger_dash_detonation(global_position + Vector2(0, -36), 130.0, 10.0, { "bleed_dps": ignite_dps, "bleed_duration": 2.5, "breaks_shields": true })
	var sparks := int(mods.get("dash_spark_count", 0))
	if sparks > 0:
		var sparked := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if sparked >= sparks:
				break
			if is_instance_valid(e) and e is Node2D and e.has_method("take_damage") and global_position.distance_to((e as Node2D).global_position) <= 320.0:
				e.take_damage(18.0 * float(mods["damage_mult"]), Vector2.ZERO, false, { "breaks_shields": true })
				_spawn_ring_burst((e as Node2D).global_position + Vector2(0, -36), Color(0.55, 0.96, 1.0, 0.9), 44.0)
				sparked += 1


func _make_aoe_hit_info(mods: Dictionary) -> Dictionary:
	return {
		"breaks_shields": true,
		"can_shatter": true,
		"frost_shatter_damage": float(mods["frost_shatter_damage"]),
		"chilled_bonus_mult": float(mods["chilled_bonus_mult"]),
		"poisoned_bonus_mult": float(mods["poisoned_bonus_mult"]),
		"execute_bonus_mult": float(mods["execute_bonus_mult"]),
		"chill_duration": float(mods["chill_duration"]),
		"chill_slow": float(mods["chill_slow"]),
		"poison_dps": float(mods["poison_dps"]),
		"poison_duration": float(mods["poison_duration"]),
		"bleed_dps": float(mods["bleed_dps"]),
		"bleed_duration": float(mods["bleed_duration"]),
	}


func _trigger_dash_detonation(center: Vector2, radius: float, dmg: float, hit_info: Dictionary = {}) -> void:
	_spawn_ring_burst(center, Color(0.38, 0.96, 1.0, 0.95), radius * 1.15)
	var hi := hit_info if not hit_info.is_empty() else { "breaks_shields": true }
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var e_center := (e as Node2D).global_position + Vector2(0, -36)
			if center.distance_to(e_center) <= radius and e.has_method("take_damage"):
				e.take_damage(dmg, (e_center - center).normalized() * 240.0, false, hi)


func _perform_attack(aim_y: float, mods: Dictionary, is_great: bool = false, is_dash_slash: bool = false, force_down_pogo: bool = false) -> void:
	_last_attack_gap = _since_last_attack
	_since_last_attack = 0.0
	var range_mult := float(mods["weapon_range_mult"]) * (1.42 if is_great else (1.55 if is_dash_slash else 1.0))
	var slash_type := "side"
	var offset := Vector2(facing * 82.0 * range_mult, -42.0)
	var hit_radius := 78.0 * range_mult
	var combo_dmgs: Array = mods["combo_damages"]
	var dmg := float(combo_dmgs[_combo_index])
	var is_finisher := (_combo_index == 2) or is_great or is_dash_slash

	if is_great:
		dmg = float(combo_dmgs[2]) * 2.1
	elif is_dash_slash:
		dmg = float(combo_dmgs[2]) * 1.9
		velocity.x = facing * 520.0
	elif (not is_on_floor() or force_down_pogo) and (force_down_pogo or aim_y > 0.55):
		slash_type = "down"
		offset = Vector2(0.0, 22.0)
		hit_radius = 78.0 * range_mult
		dmg = float(combo_dmgs[1]) * 0.95
		# Ensure floating one-way platforms never interrupt airborne down-pogo slashes
		_drop_through_timer = maxf(_drop_through_timer, 0.20)
		collision_mask = 1
	elif not force_down_pogo and aim_y < -0.55:
		slash_type = "up"
		offset = Vector2(0.0, -104.0)
		hit_radius = 76.0 * range_mult
		dmg = float(combo_dmgs[0]) * 1.08

	_attack_cooldown = float(mods["weapon_cooldown"]) * (1.22 if is_finisher and not is_great else 1.0)
	_swing_facing_lock = 0.025
	_combo_reset_timer = 0.72
	var swing_idx := 3 if slash_type == "up" else (4 if slash_type == "down" else _combo_index)
	var is_heavy_swing := is_great or is_dash_slash or _combo_index == 2
	_rig.trigger_swing(swing_idx, is_heavy_swing)

	if is_great or is_dash_slash:
		AudioManager.play_sfx("great_slash", -1.5, 0.04)
		shockwave_requested.emit(global_position + offset, 0.72)
	elif slash_type == "up":
		AudioManager.play_sfx("nail_swing_up", -4.0, 0.08)
	elif slash_type == "down":
		AudioManager.play_sfx("nail_swing_down", -4.0, 0.08)
	else:
		AudioManager.play_sfx("slash_%d" % (_combo_index + 1), -4.0, 0.08)

	var w_cfg := DataLoader.get_weapon(GameState.current_weapon_id)
	var weapon_col := Color(String(w_cfg.get("color", "#64f8ff")))
	var synergy_tint := Color(0.0, 0.0, 0.0, 0.0)
	if float(mods["chill_duration"]) > 0.0:
		synergy_tint = Color(0.55, 0.92, 1.0, 0.9)
	elif float(mods["poison_dps"]) > 0.0:
		synergy_tint = Color(0.45, 1.0, 0.52, 0.9)
	elif float(mods["bleed_dps"]) > 0.0:
		synergy_tint = Color(1.0, 0.36, 0.52, 0.9)

	var fx := SlashFX.new()
	fx.setup(
		facing,
		slash_type,
		2 if is_great or is_dash_slash else _combo_index,
		false,
		GameState.current_weapon_id,
		Color(weapon_col.r, weapon_col.g, weapon_col.b, 0.92),
		synergy_tint
	)
	fx.scale = Vector2.ONE * clampf(range_mult, 0.85, 1.55)
	fx.global_position = global_position + Vector2(0, -40.0)
	_add_fx(fx)

	var hit_power := "heavy" if (is_great or is_dash_slash) else (slash_type if slash_type != "side" else ("finisher" if _combo_index == 2 else "light"))
	var hit_info := {
		"hit_power": hit_power,
		"chill_duration": float(mods["chill_duration"]),
		"chill_slow": float(mods["chill_slow"]),
		"chilled_bonus_mult": float(mods["chilled_bonus_mult"]),
		"frost_shatter_damage": float(mods["frost_shatter_damage"]),
		"can_shatter": is_finisher or is_great or is_dash_slash,
		"poison_dps": float(mods["poison_dps"]),
		"poison_duration": float(mods["poison_duration"]),
		"poisoned_bonus_mult": float(mods["poisoned_bonus_mult"]),
		"bleed_dps": float(mods["bleed_dps"]),
		"bleed_duration": float(mods["bleed_duration"]),
		"execute_bonus_mult": float(mods["execute_bonus_mult"]),
		"breaks_shields": bool(mods["breaks_shields"]) or is_great or is_dash_slash,
		"attacker_x": global_position.x,
	}

	_active_slash = {
		"offset": offset,
		"hit_radius": hit_radius,
		"slash_type": slash_type,
		"hit_power": hit_power,
		"dmg": dmg,
		"is_finisher": is_finisher,
		"is_great_or_dash": is_great or is_dash_slash,
		"is_dash_slash": is_dash_slash,
		"facing": facing,
		"mods": mods,
		"hit_info": hit_info,
		"recoil_applied": false,
	}
	_active_slash_hit_ids.clear()
	_active_slash_elapsed = 0.0
	_active_slash_timer = SLASH_ACTIVE_DURATION

	# Evaluate frame 0 immediately for razor-instant Hollow Knight responsiveness
	_evaluate_active_slash()

	if is_finisher and bool(mods["combo_shockwave"]):
		var sw := SlashFX.new()
		sw.setup(facing, "side", 2, true)
		sw.global_position = global_position + offset
		_add_fx(sw)
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node2D and (global_position + offset).distance_to((e as Node2D).global_position + Vector2(0, -34.0)) <= 155.0:
				if e.has_method("take_damage"):
					e.take_damage(dmg * 0.45, Vector2(facing * 240.0, -70.0), false, hit_info)

	if slash_type == "side":
		_combo_index = (_combo_index + 1) % 3


func _evaluate_active_slash() -> void:
	if _active_slash.is_empty():
		return
	var offset: Vector2 = _active_slash["offset"]
	var hit_radius: float = float(_active_slash["hit_radius"])
	var slash_type: String = String(_active_slash["slash_type"])
	var dmg: float = float(_active_slash["dmg"])
	var is_finisher: bool = bool(_active_slash["is_finisher"])
	var is_dash_slash: bool = bool(_active_slash["is_dash_slash"])
	var s_facing: float = float(_active_slash["facing"])
	var mods: Dictionary = _active_slash["mods"]
	var hit_info: Dictionary = _active_slash["hit_info"]
	hit_info["attacker_x"] = global_position.x

	var hit_center := global_position + offset
	var hit_anything := false
	var hit_enemy := false
	var hit_guarded_boss := false
	var hit_unwalled := false
	var pogo_hit := false
	var parried := false

	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var eid := e.get_instance_id()
		if _active_slash_hit_ids.has(eid):
			continue
		var e_node := e as Node2D
		var bh: float = (e as EnemyBase).body_height if e is EnemyBase else 72.0
		var e_pos := Vector2(e_node.global_position.x, clampf(hit_center.y, e_node.global_position.y - bh, e_node.global_position.y - 20.0))
		if hit_center.distance_to(e_pos) <= hit_radius + _get_enemy_hit_padding(e):
			# C7: prevent melee slashes hitting enemies through solid walls
			var w2d := get_world_2d()
			if w2d != null:
				var los_q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -34.0), e_pos, 1)
				if not w2d.direct_space_state.intersect_ray(los_q).is_empty():
					continue
			_active_slash_hit_ids[eid] = true
			# Hollow Knight PARRY CLASH check (tight 0.055s opening window, deliberate gap required for Bosses)
			var can_parry := bool(e.can_be_parried()) if e.has_method("can_be_parried") else (e.has_method("is_parryable_attack") and bool(e.is_parryable_attack()))
			var is_boss_target := (e is EnemyBase) and (e as EnemyBase).is_boss()
			var deliberate_ok := (not is_boss_target) or _last_attack_gap >= DELIBERATE_PARRY_MIN_GAP
			if slash_type != "down" and _active_slash_elapsed <= 0.055 and can_parry and deliberate_ok:
				_trigger_parry(e as Node2D)
				parried = true
				hit_anything = true
				continue

			# Weapon-specific Crit condition across all 12 weapons
			var final_dmg := dmg
			if slash_type == "down":
				final_dmg *= (1.0 + float(mods["pogo_bonus_mult"]))
			if not is_on_floor():
				final_dmg *= (1.0 + float(mods["air_damage_mult"]))
			var is_crit := is_finisher
			var crit_cond := String(mods.get("weapon_crit_condition", "finisher_or_charge"))
			var crit_triggered := false
			match crit_cond:
				"shade_or_backstab":
					var e_facing := float(e.get("_facing")) if "_facing" in e else 0.0
					var behind := (e_facing > 0.0 and global_position.x < e_pos.x) or (e_facing < 0.0 and global_position.x > e_pos.x)
					crit_triggered = _shade_crit_timer > 0.0 or behind
				"air_or_shade":
					crit_triggered = (not is_on_floor()) or _shade_crit_timer > 0.0
				"air_or_pogo":
					crit_triggered = (not is_on_floor()) or slash_type == "down"
				"finisher_or_charge":
					crit_triggered = is_finisher or bool(_active_slash.get("is_great_or_dash", false))
				"bleed_or_execute":
					var e_bleeding := (e is EnemyBase) and (e as EnemyBase)._bleed_timer > 0.0
					var e_low := (e is EnemyBase) and (e as EnemyBase).max_hp > 0.0 and ((e as EnemyBase).hp / (e as EnemyBase).max_hp) <= 0.35
					crit_triggered = e_bleeding or e_low
				"high_energy_or_finisher":
					crit_triggered = GameState.soul >= GameState.SPELL_SOUL_COST or is_finisher
				_:
					crit_triggered = is_finisher
			if crit_triggered:
				final_dmg *= float(mods["weapon_crit_mult"])
				is_crit = true

			var kb := Vector2(s_facing * 320.0, -110.0)
			var cur_power := String(_active_slash.get("hit_power", "light"))
			if slash_type == "up":
				kb = Vector2(s_facing * 120.0, -390.0)
				cur_power = "up"
			elif slash_type == "down":
				kb = Vector2(0.0, 260.0)
				cur_power = "down"
			elif bool(_active_slash.get("is_great_or_dash", false)):
				kb = Vector2(s_facing * 560.0, -220.0)
				cur_power = "heavy"
			elif is_crit:
				kb = Vector2(s_facing * 490.0, -185.0)
				cur_power = "finisher"
			hit_info["hit_power"] = cur_power
			if e.has_method("take_damage"):
				var is_blocked := (e is EnemyBase) and (e as EnemyBase).blocks_front and not bool(hit_info.get("breaks_shields", false)) and (e as EnemyBase)._blocks_attack_from(global_position.x)
				e.take_damage(final_dmg, kb, is_crit, hit_info)
				hit_anything = true
				if is_blocked:
					continue
				hit_enemy = true
				var echo_n := int(mods.get("echo_strike_every", 0))
				if echo_n > 0:
					_echo_hit_count += 1
					if _echo_hit_count >= echo_n:
						_echo_hit_count = 0
						e.take_damage(final_dmg * 0.55, Vector2.ZERO, true, { "breaks_shields": true })
						_spawn_ring_burst((e as Node2D).global_position + Vector2(0, -36), Color(0.82, 0.62, 1.0, 0.9), 48.0)
				if slash_type == "down":
					pogo_hit = true
					GameState.mark_onboarding_step("pogo")
					if e is EnemyBase and (e as EnemyBase).is_boss() and ((e as EnemyBase).is_parryable_attack() or (e as EnemyBase)._telegraph_alpha > 0.25):
						(e as EnemyBase).trigger_opening_window()
				else:
					GameState.mark_onboarding_step("attack")
					if not is_on_floor():
						# Crisp brief aerial hang for smooth multi-hit juggle combos!
						velocity.y = minf(velocity.y, -115.0)
				# Energy gain on melee hit (reduced to 35% vs un-opened Bosses) + combat activity + Rally recovery
				GameState.mark_combat_activity()
				var res_mult := 1.0
				if e is EnemyBase and (e as EnemyBase).is_boss() and not (e as EnemyBase).has_opening_window():
					res_mult = EnemyBase.BOSS_GUARDED_RESOURCE_MULT
					hit_guarded_boss = true
				else:
					hit_unwalled = true
				var soul_gain := ((17.0 if not is_crit else 24.0) + float(mods["soul_bonus_on_hit"])) * res_mult
				GameState.add_soul(soul_gain)
				GameState.recover_rally((6.0 if not is_crit else 10.0) * float(mods["rally_recovery_mult"]) * res_mult)
				DebugLogger.log_event("player_attack_hit", {
					"weapon": GameState.current_weapon_id,
					"slash_type": slash_type,
					"enemy": e.enemy_id if "enemy_id" in e else "enemy",
					"dmg": roundf(final_dmg),
					"crit": is_crit,
					"soul_gain": roundf(soul_gain),
					"soul_after": roundf(GameState.soul),
				})

	for grp in ["crystals", "pogo_hazards"]:
		for c in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(c) and c is Node2D:
				var cid := c.get_instance_id()
				if _active_slash_hit_ids.has(cid):
					continue
				if hit_center.distance_to((c as Node2D).global_position + Vector2(0, -24.0)) <= hit_radius + 26.0 and c.has_method("take_hit"):
					_active_slash_hit_ids[cid] = true
					c.take_hit(dmg)
					hit_anything = true
					if slash_type == "down":
						pogo_hit = true

	# Deflect enemy projectiles (crisp deflect spark + +4 Energy, NO invuln/heal/nova abuse!)
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		if is_instance_valid(p) and p is Node2D:
			var pid := p.get_instance_id()
			if _active_slash_hit_ids.has(pid):
				continue
			if hit_center.distance_to((p as Node2D).global_position) <= hit_radius + 20.0 and p.has_method("deflect"):
				_active_slash_hit_ids[pid] = true
				p.deflect(s_facing)
				_trigger_projectile_deflect((p as Node2D).global_position)
				if p is EnemyProjectile and (p as EnemyProjectile).source_id != "" and _last_attack_gap >= 0.70:
					_notify_boss_dodge_opening((p as EnemyProjectile).source_id, 1.5)
				parried = true
				hit_anything = true
				if slash_type == "down":
					pogo_hit = true

	if hit_anything:
		if pogo_hit:
			velocity.y = POGO_BOUNCE_VELOCITY
			_jump_cut_active = false
			_air_dash_available = true
			_jumps_left = 1 + int(mods["extra_jumps"])
			if bool(mods["pogo_reset_dash"]):
				_dash_cooldown = 0.0
			if float(mods["pogo_energy_gain"]) > 0.0:
				GameState.add_soul(float(mods["pogo_energy_gain"]))
			AudioManager.play_sfx("pogo_bounce", -3.0, 0.05)
		elif slash_type == "side" and hit_enemy and not parried and not is_dash_slash and not bool(_active_slash["recoil_applied"]):
			# Crisp horizontal nail recoil scaled by swing weight
			_active_slash["recoil_applied"] = true
			_recoil_timer = 0.085
			_recoil_vx = -s_facing * (275.0 if is_finisher else 225.0)
			velocity.x = _recoil_vx
			if hit_guarded_boss and not hit_unwalled:
				AudioManager.play_sfx("parry_clang", -6.5, 0.05, 0.58)
			else:
				AudioManager.play_sfx("hit_crit" if is_finisher else "hit_impact", 1.5 if is_finisher else 0.5, 0.07)
		elif not parried:
			if hit_guarded_boss and not hit_unwalled:
				AudioManager.play_sfx("parry_clang", -6.5, 0.05, 0.58)
			else:
				AudioManager.play_sfx("hit_crit" if is_finisher else "hit_impact", 1.5 if is_finisher else 0.5, 0.07)

		if camera_rig != null and not parried:
			var hp_grade := String(_active_slash.get("hit_power", "light"))
			var stop_dur := 0.105 if hp_grade == "heavy" else (0.088 if hp_grade == "finisher" else (0.058 if (hp_grade == "up" or hp_grade == "down") else 0.048))
			var shake_amt := 0.56 if hp_grade == "heavy" else (0.44 if hp_grade == "finisher" else (0.28 if (hp_grade == "up" or hp_grade == "down") else 0.22))
			var punch_vec := Vector2(0.0, -10.0) if hp_grade == "up" else (Vector2(0.0, 10.0) if hp_grade == "down" else Vector2(s_facing * (14.0 if hp_grade == "heavy" else (10.0 if hp_grade == "finisher" else 6.0)), 0.0))
			camera_rig.hitstop(stop_dur, 0.02)
			camera_rig.add_shake(shake_amt, punch_vec.normalized())
			camera_rig.add_punch(punch_vec)
			if hp_grade == "heavy":
				camera_rig.add_zoom_kick(0.060)
				impact_flash_requested.emit(0.22, Color(1.0, 0.95, 0.78))
				_rumble(0.65, 0.85, 0.14)
			elif hp_grade == "finisher":
				camera_rig.add_zoom_kick(0.042)
				impact_flash_requested.emit(0.15, Color(1.0, 0.97, 0.88))
				_rumble(0.45, 0.60, 0.11)
			else:
				_rumble(0.24, 0.14, 0.065)


func _trigger_projectile_deflect(pos: Vector2) -> void:
	GameState.mark_combat_activity()
	GameState.add_soul(4.0)
	AudioManager.play_sfx("parry_clang", -4.5, 0.06, 1.18)
	_spawn_ring_burst(pos, Color(0.55, 0.98, 1.0, 0.85), 42.0)
	if camera_rig != null:
		camera_rig.hitstop(0.045, 0.02)
		camera_rig.add_shake(0.16, Vector2(-facing, 0.0))


func _trigger_parry(enemy: Node2D) -> void:
	var mods := GameState.get_stat_modifiers()
	GameState.mark_combat_activity()
	GameState.mark_onboarding_step("parry")
	GameState.run_parries += 1
	_invuln_timer = maxf(_invuln_timer, 0.30)
	if _rig != null:
		_rig.trigger_parry()
	GameState.add_soul(float(mods["parry_soul_gain"]))
	GameState.recover_rally(24.0 * float(mods["rally_recovery_mult"]))
	var parry_heal := float(mods.get("parry_heal", 0.0))
	if parry_heal > 0.0:
		GameState.heal(parry_heal)
	if bool(mods.get("parry_reset_dash", false)):
		_dash_cooldown = 0.0
	if float(mods.get("parry_speed_dur", 0.0)) > 0.0:
		_parry_haste_timer = maxf(_parry_haste_timer, float(mods["parry_speed_dur"]))
	if bool(mods.get("hit_frost_nova", false)):
		_trigger_frost_nova(220.0, 2.2)
	DebugLogger.log_event("player_parry", {
		"soul_gain": roundf(float(mods["parry_soul_gain"])),
		"soul_after": roundf(GameState.soul),
	})
	AudioManager.play_sfx("parry_clang", -0.5, 0.03)
	AudioManager.duck_bgm(-8.0, 0.45)
	var pf := SpellFX.ParryFlashFX.new()
	pf.global_position = global_position + Vector2(facing * 42.0, -38.0)
	_add_fx(pf)
	shockwave_requested.emit(pf.global_position, 0.42)
	if camera_rig != null:
		camera_rig.hitstop(0.095, 0.02)
		camera_rig.add_shake(0.36, Vector2(-facing, 0.0))
		camera_rig.add_punch(Vector2(-facing * 9.0, 0.0))
		camera_rig.add_zoom_kick(0.036)
	impact_flash_requested.emit(0.11, Color(1.0, 0.96, 0.80))
	_rumble(0.50, 0.62, 0.12)
	if enemy != null and enemy.has_method("apply_stagger"):
		enemy.apply_stagger(float(mods["parry_stagger_dur"]))
	if enemy is EnemyBase and (enemy as EnemyBase).is_boss():
		(enemy as EnemyBase).trigger_opening_window()
	var nova_dmg := float(mods["parry_nova_damage"])
	if nova_dmg > 0.0:
		var aoe_info := _make_aoe_hit_info(mods)
		_spawn_ring_burst(pf.global_position, Color(1.0, 0.88, 0.42, 0.95), 180.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node2D:
				var e_center := (e as Node2D).global_position + Vector2(0, -36)
				if pf.global_position.distance_to(e_center) <= 190.0 and e.has_method("take_damage"):
					e.take_damage(nova_dmg, Vector2(signf(e_center.x - global_position.x) * 280.0, -140.0), true, aoe_info)


func _execute_nail_art(aim_y: float, mods: Dictionary) -> void:
	if _last_dash_end_age <= 0.28:
		_perform_attack(0.0, mods, false, true) # Dash Slash
	elif absf(aim_y) > 0.45:
		# Cyclone Slash (3-tick spinning vortex following player)
		_attack_cooldown = 0.34
		_rig.trigger_swing(2)
		AudioManager.play_sfx("cyclone_slash", -1.5, 0.05)
		var cyc := SpellFX.CycloneSlashFX.new()
		cyc.global_position = global_position + Vector2(0, -40)
		cyc.setup(self, float(mods["combo_damages"][1]) * 0.62, _make_aoe_hit_info(mods), float(mods["rally_recovery_mult"]))
		_add_fx(cyc)
		_active_cyclone = cyc
		_cyclone_timer = 0.46
		velocity.y = minf(velocity.y, 120.0)
		shockwave_requested.emit(global_position + Vector2(0, -40), 0.55)
	else:
		_perform_attack(0.0, mods, true, false) # Great Slash


func _make_spell_hit_info(mods: Dictionary) -> Dictionary:
	return {
		"breaks_shields": true,
		"can_shatter": true,
		"frost_shatter_damage": float(mods["frost_shatter_damage"]),
		"chilled_bonus_mult": float(mods["chilled_bonus_mult"]),
		"poisoned_bonus_mult": float(mods["poisoned_bonus_mult"]),
		"execute_bonus_mult": float(mods["execute_bonus_mult"]),
	}


func _apply_spell_ward(mods: Dictionary) -> void:
	if float(mods["spell_ward_duration"]) > 0.0:
		_spell_ward_timer = maxf(_spell_ward_timer, float(mods["spell_ward_duration"]))


func _cancel_melee_for_spell() -> void:
	_active_slash_timer = 0.0
	_swing_facing_lock = 0.0
	_clear_active_cyclone()


func _cast_vengeful_spirit(mods: Dictionary) -> void:
	_cancel_melee_for_spell()
	GameState.mark_combat_activity()
	GameState.mark_onboarding_step("spell")
	_attack_cooldown = 0.28
	_spell_stall_timer = 0.16
	velocity.x = -facing * 180.0
	velocity.y = 0.0
	_rig.trigger_swing(0, false)
	_apply_spell_ward(mods)
	AudioManager.play_sfx("spirit_lance", -1.5, 0.05)
	_spawn_ring_burst(global_position + Vector2(facing * 32.0, -42.0), Color(0.55, 0.96, 1.0, 0.85), 52.0)
	_rumble(0.22, 0.18, 0.07)
	if camera_rig != null:
		camera_rig.add_shake(0.28, Vector2(-facing, 0.0))
		camera_rig.add_punch(Vector2(-facing * 7.0, 0.0))
	var wave := SpellFX.VengefulSpiritWave.new()
	wave.global_position = global_position + Vector2(facing * 32.0, -42.0)
	wave.setup(
		facing,
		float(mods["spell_damage"]),
		int(mods["lance_chain_count"]),
		float(mods["lance_chain_mult"]),
		float(mods["lance_chain_range"]),
		_make_spell_hit_info(mods),
		float(mods["spell_soul_refund"]),
		self
	)
	_add_fx(wave)


func _cast_howling_wraiths(mods: Dictionary) -> void:
	_cancel_melee_for_spell()
	GameState.mark_combat_activity()
	GameState.mark_onboarding_step("spell")
	_attack_cooldown = 0.36
	_spell_stall_timer = 0.16
	velocity.y = 0.0
	_rig.trigger_swing(3, true)
	_apply_spell_ward(mods)
	AudioManager.play_sfx("spell_howling_wraiths", -1.0, 0.04)
	AudioManager.duck_bgm(-6.0, 0.5)
	shockwave_requested.emit(global_position + Vector2(0, -120), 0.88)
	_rumble(0.32, 0.30, 0.10)
	if camera_rig != null:
		camera_rig.add_shake(0.45, Vector2.UP)
		camera_rig.add_punch(Vector2(0.0, -9.0))
	var pillar := SpellFX.HowlingWraithsPillar.new()
	pillar.global_position = global_position + Vector2(0, -18)
	pillar.setup(float(mods["spell_damage"]) * 0.55, _make_spell_hit_info(mods), float(mods["spell_soul_refund"]), self)
	_add_fx(pillar)


func _cast_desolate_dive(mods: Dictionary = {}) -> void:
	_cancel_melee_for_spell()
	GameState.mark_combat_activity()
	GameState.mark_onboarding_step("spell")
	_is_dashing = false
	_is_shade_dashing = false
	_nail_art_charged = false
	_attack_hold_time = 0.0
	_is_diving = true
	_dive_timer = 1.45
	_invuln_timer = maxf(_invuln_timer, 0.22)
	_rig.trigger_jump_squash()
	if not mods.is_empty():
		_apply_spell_ward(mods)
	if is_on_floor():
		_dive_windup_timer = 0.11
		velocity = Vector2(0.0, -260.0)
	else:
		_dive_windup_timer = 0.0
		velocity = Vector2(0.0, 1280.0)
	AudioManager.play_sfx("dive_windup", -2.0, 0.04)


func _finish_desolate_dive(mods: Dictionary) -> void:
	_is_diving = false
	_invuln_timer = maxf(_invuln_timer, 0.35)
	velocity.y = 0.0
	_rig.trigger_land_squash(1.0)
	AudioManager.play_sfx("spell_desolate_dive", -0.5, 0.04)
	AudioManager.duck_bgm(-8.0, 0.6)
	var sw := SpellFX.DesolateDiveShockwave.new()
	sw.global_position = global_position
	_add_fx(sw)
	shockwave_requested.emit(global_position + Vector2(0, -24), 1.0)

	var dmg := float(mods["spell_damage"]) * 1.65
	var hit_info := _make_spell_hit_info(mods)
	hit_info["hit_power"] = "down"
	var refund := float(mods["spell_soul_refund"])
	var refunded := false
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D and absf((e as Node2D).global_position.x - global_position.x) <= 260.0 and absf((e as Node2D).global_position.y - global_position.y) <= 130.0:
			if e.has_method("take_damage"):
				hit_any = true
				var dx := (e as Node2D).global_position.x - global_position.x
				var push_dir := 1.0 if dx >= 0.0 else -1.0
				e.take_damage(dmg, Vector2(push_dir * 460.0, -310.0), true, hit_info)
				if not refunded and refund > 0.0:
					refunded = true
					GameState.add_soul(refund)

	if hit_any:
		AudioManager.play_sfx("hit_crit", -0.5, 0.04)
	if camera_rig != null:
		camera_rig.hitstop(0.115 if hit_any else 0.075, 0.02)
		camera_rig.add_shake(0.86 if hit_any else 0.68, Vector2.DOWN)
		camera_rig.add_punch(Vector2(0.0, 18.0 if hit_any else 13.0))
		camera_rig.add_zoom_kick(0.092 if hit_any else 0.064)
	impact_flash_requested.emit(0.28 if hit_any else 0.18, Color(0.72, 0.96, 1.0))
	_rumble(0.80 if hit_any else 0.60, 1.0 if hit_any else 0.80, 0.24 if hit_any else 0.16)


func _trigger_frost_nova(radius: float, dur: float) -> void:
	_spawn_ring_burst(global_position + Vector2(0, -36), Color(0.58, 0.94, 1.0, 0.92), radius * 0.9)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D and e.has_method("take_damage") and global_position.distance_to((e as Node2D).global_position) <= radius:
			e.take_damage(6.0, Vector2.ZERO, false, { "chill_duration": dur, "chill_slow": 0.4, "breaks_shields": true })


func _get_enemy_hit_padding(e: Node) -> float:
	return float(e.hit_radius) if "hit_radius" in e else 36.0


func _notify_boss_dodge_opening(source: String = "", duration: float = EnemyBase.BOSS_OPENING_DURATION) -> void:
	if source == "" or not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is EnemyBase):
			continue
		var eb := e as EnemyBase
		if not eb.is_boss() or eb._dead:
			continue
		if source == eb.enemy_id or source.begins_with(eb.enemy_id):
			eb.trigger_opening_window(duration)


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, source: String = "unknown", is_contact: bool = false) -> void:
	if _dead or _invuln_timer > 0.0 or _is_diving:
		if not _dead and not is_contact and ((_is_shade_dashing and _invuln_timer > 0.0) or _is_diving):
			DebugLogger.log_event("player_dodge", { "source": source, "deliberate": _dash_was_deliberate or _is_diving, "room_id": GameState.current_room_id })
			if _dash_was_deliberate or _is_diving:
				_notify_boss_dodge_opening(source)
		return
	var is_heavy := amount >= 18.0 or knockback.length() >= 380.0
	GameState.mark_combat_activity()
	var kb := knockback if knockback.length_squared() > 1.0 else Vector2(-facing * (410.0 if is_heavy else 260.0), -340.0 if is_heavy else -240.0)
	if is_heavy and knockback.length_squared() > 1.0:
		kb = knockback * 1.18
	_invuln_timer = HURT_INVULN_TIME
	_hurt_lock_timer = 0.24 if is_heavy else 0.15
	_rig.trigger_hurt(kb, is_heavy)
	if _is_focusing or _heal_hold_time >= 0.12:
		_focus_started_this_press = true
	_is_focusing = false
	_heal_hold_time = 0.0
	_focus_hum_played = false
	_clear_active_cyclone()
	velocity = kb
	AudioManager.play_sfx("player_hurt", -0.5 if is_heavy else -2.5, 0.06)
	if camera_rig != null:
		camera_rig.hitstop(0.095 if is_heavy else 0.052, 0.02)
		camera_rig.add_shake(0.74 if is_heavy else 0.42, kb.normalized())
		camera_rig.add_punch(kb.normalized() * (13.0 if is_heavy else 6.0))
		if is_heavy:
			camera_rig.add_zoom_kick(0.045)
	_rumble(0.70 if is_heavy else 0.35, 0.92 if is_heavy else 0.45, 0.18 if is_heavy else 0.10)
	player_hurt.emit(0.72 if is_heavy else 0.38)
	_spawn_ring_burst(global_position + Vector2(0, -36), Color(1.0, 0.28, 0.40, 0.95), 78.0 if is_heavy else 54.0)
	PlayerVFX.spawn_hurt_sparks(fx_container if fx_container != null else get_parent(), global_position, kb, is_heavy)

	var died := GameState.take_damage(amount * SettingsManager.assist_damage_mult * (0.55 if _spell_ward_timer > 0.0 else 1.0), source)
	if not died and not is_on_floor():
		_air_dash_available = true
		_jumps_left = maxi(_jumps_left, 1 + int(GameState.get_stat_modifiers()["extra_jumps"]))
	if bool(GameState.get_stat_modifiers().get("hit_frost_nova", false)):
		_trigger_frost_nova(220.0, 2.2)
	if died:
		_dead = true
		if _rig != null:
			_rig.is_dead = true
			_rig.update_visuals(0.016, Vector2.ZERO, facing, is_on_floor(), false, false, 0.0)
		velocity = Vector2(0.0, velocity.y)
		controls_enabled = false
		_spawn_ring_burst(global_position + Vector2(0, -36), Color(0.7, 1.0, 1.0, 0.95), 98.0)
		player_died.emit()


func _on_one_shot_protected() -> void:
	_invuln_timer = maxf(_invuln_timer, 1.65)
	_spawn_ring_burst(global_position + Vector2(0, -36), Color(1.0, 0.86, 0.36, 0.96), 92.0)
	_spawn_ring_burst(global_position + Vector2(0, -36), Color(0.55, 0.98, 1.0, 0.85), 62.0)
	impact_flash_requested.emit(0.30, Color(1.0, 0.86, 0.36))
	AudioManager.play_sfx("parry_clang", -2.5, 0.02)


func _add_fx(node: Node) -> void:
	if fx_container != null:
		fx_container.add_child(node)
	else:
		get_parent().add_child(node)


func _fx_parent() -> Node:
	return fx_container if fx_container != null else get_parent()


func _spawn_afterimage(is_shade: bool = false) -> void:
	PlayerVFX.spawn_afterimage(_fx_parent(), _rig.get_sprite_texture(), global_position, facing, is_shade)


func _spawn_dust_burst(pos: Vector2, count: int) -> void:
	PlayerVFX.spawn_dust_burst(_fx_parent(), pos, count)


func _spawn_ring_burst(pos: Vector2, col: Color, target_size: float) -> void:
	PlayerVFX.spawn_ring_burst(_fx_parent(), pos, col, target_size)


func _is_standing_on_one_way_only() -> bool:
	if not is_on_floor():
		return false
	var saved_mask := collision_mask
	collision_mask = 1
	var on_solid := test_move(global_transform, Vector2(0.0, 4.0))
	collision_mask = saved_mask
	return not on_solid


func _rumble(weak: float, strong: float, duration: float) -> void:
	if not SettingsManager.rumble_enabled:
		return
	var scale_f := SettingsManager.shake_scale
	if scale_f <= 0.05:
		return
	var peak := maxf(weak, strong) * scale_f
	var now_ms := Time.get_ticks_msec()
	# Never let a weaker impulse overwrite an active stronger rumble (e.g. Parry / Ground Slam)
	if now_ms < _rumble_end_ms and peak < _rumble_strength:
		return
	_rumble_strength = peak
	_rumble_end_ms = now_ms + int(duration * 1000.0)
	for dev in Input.get_connected_joypads():
		Input.start_joy_vibration(dev, clampf(weak * scale_f, 0.0, 1.0), clampf(strong * scale_f, 0.0, 1.0), duration)


func _spawn_heal_burst() -> void:
	PlayerVFX.spawn_heal_burst(_fx_parent(), global_position)
