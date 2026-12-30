class_name EnemyBase
extends CharacterBody2D

signal enemy_defeated(enemy: EnemyBase)

const MAX_CONCURRENT_ATTACKERS := 2
static var _attack_tokens: Dictionary = {}

static func _prune_attack_tokens(now_ms: int) -> void:
	var expired: Array[int] = []
	for k in _attack_tokens.keys():
		if int(_attack_tokens[k]) <= now_ms:
			expired.append(int(k))
	for k in expired:
		_attack_tokens.erase(k)

static func try_acquire_attack_token(node: Node, duration_sec: float = 1.35) -> bool:
	if node == null:
		return false
	var now_ms := Time.get_ticks_msec()
	_prune_attack_tokens(now_ms)
	var nid := node.get_instance_id()
	if _attack_tokens.has(nid):
		_attack_tokens[nid] = now_ms + int(round(duration_sec * 1000.0))
		return true
	if _attack_tokens.size() >= MAX_CONCURRENT_ATTACKERS:
		return false
	_attack_tokens[nid] = now_ms + int(round(duration_sec * 1000.0))
	return true

static func release_attack_token(node: Node) -> void:
	if node != null:
		_attack_tokens.erase(node.get_instance_id())

static func clear_attack_tokens() -> void:
	_attack_tokens.clear()

const BOSS_PHASE_THRESHOLDS := {
	"root_warden": 0.50,
	"mycelium_matriarch": 0.55,
	"mirror_warden": 0.50,
	"prism_seraph": 0.55,
	"astral_sovereign": 0.55,
	"eclipse_twins": -1.0,
	"eclipse_sol": -1.0,
	"eclipse_umbra": -1.0,
}

static func get_boss_phase_threshold(boss_id: String) -> float:
	var bid := boss_id.to_lower()
	if BOSS_PHASE_THRESHOLDS.has(bid):
		return float(BOSS_PHASE_THRESHOLDS[bid])
	if bid.contains("eclipse"):
		return -1.0
	if bid.contains("astral_sovereign") or bid.contains("mycelium") or bid.contains("prism_seraph"):
		return 0.55
	return 0.50

const BOSS_OPENING_DURATION := 3.0
const BOSS_OPENING_DMG_MULT := 1.30
const BOSS_GUARDED_DMG_MULT := 0.48
const BOSS_GUARDED_RESOURCE_MULT := 0.35

var enemy_id: String = "enemy"
var _wall_slam_cd: float = 0.0
var _prev_vx: float = 0.0
var enemy_name: String = "Enemy"
var max_hp: float = 60.0
var hp: float = 60.0
var contact_damage: float = 12.0
var mote_drop: int = 12
var hit_radius: float = 36.0
var body_height: float = 72.0
var boss_parries_required: int = 1
var _parry_hits_taken: int = 0
var _opening_timer: float = 0.0
var blocks_front: bool = false
var elite_affix: String = ""
var _elite_shield: float = 0.0
var _elite_shield_max: float = 0.0
var _volt_timer: float = 2.6
var _volt_charge_timer: float = 0.0
var _volt_ring_node: Node2D = null

var player_ref: Player = null
var fx_container: Node2D = null
var _flash_timer: float = 0.0
var _chill_timer: float = 0.0
var _chill_slow: float = 0.0
var _poison_timer: float = 0.0
var _poison_dps: float = 0.0
var _poison_tick: float = 0.0
var _bleed_timer: float = 0.0
var _bleed_dps: float = 0.0
var _bleed_tick: float = 0.0
var _stagger_timer: float = 0.0
var _hitstun_timer: float = 0.0
var _hit_scale: Vector2 = Vector2.ONE
var _hit_scale_vel: Vector2 = Vector2.ZERO
var _hit_tilt: float = 0.0
var _backstab_lurch_x: float = 0.0
var _hit_jiggle_end_ms: int = 0
var _hit_jiggle_frames: int = 0
var _hit_jiggle_amp: float = 0.0
var _hit_jiggle_dir: Vector2 = Vector2.RIGHT
var _last_hit_heavy: bool = false
var _telegraph_alpha: float = 0.0
var _telegraph_color: Color = Color(1.0, 0.56, 0.22, 1.0)
var _aggro_memory_timer: float = 0.0
var _dead: bool = false
var _hp_bar_alpha: float = 0.0
var _damage_cooldown: float = 0.0
var _unstuck_check_timer: float = 0.0
var _last_safe_pos: Vector2 = Vector2.ZERO
var _pit_trap_timer: float = 0.0
var _pit_hop_cd: float = 0.0


func _process(_delta: float) -> void:
	# Keep animating hit-jiggle in real time even during Engine.time_scale hitstop freeze (and in Movie Maker)
	if not _dead and (_hit_jiggle_frames > 0 or Time.get_ticks_msec() < _hit_jiggle_end_ms):
		if _hit_jiggle_frames > 0:
			_hit_jiggle_frames -= 1
		queue_redraw()


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 8 # Enemy
	collision_mask = 1 # World


func apply_config(config: Dictionary, depth: int) -> void:
	# Compounding depth scaling + Ascension difficulty tier!
	var asc := GameState.get_ascension_modifiers()
	var hp_scale := pow(1.32, float(maxi(0, depth - 1))) * float(asc["hp_mult"])
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	enemy_id = String(config.get("id", "enemy"))
	enemy_name = String(config.get("name", "Enemy"))
	max_hp = roundf(float(config.get("hp", 60.0)) * hp_scale)
	hp = max_hp
	contact_damage = roundf(float(config.get("contact_damage", 12.0)) * dmg_scale)
	mote_drop = int(round(float(config.get("mote_drop", 12)) * (1.0 + float(maxi(0, depth - 1)) * 0.25) * float(asc["mote_mult"])))
	blocks_front = bool(config.get("blocks_front", false))


func apply_elite_affix(affix_id: String) -> void:
	if affix_id == "":
		return
	elite_affix = affix_id
	max_hp = roundf(max_hp * 1.35)
	hp = max_hp
	mote_drop = int(round(float(mote_drop) * 1.6))
	if affix_id == "shielded":
		_elite_shield_max = roundf(max_hp * 0.40)
		_elite_shield = _elite_shield_max


func is_parryable_attack() -> bool:
	return false


func can_be_parried() -> bool:
	return not _dead and _stagger_timer <= 0.0 and is_parryable_attack()


func is_boss() -> bool:
	return boss_parries_required > 1


func has_opening_window() -> bool:
	return (not is_boss()) or _opening_timer > 0.0 or _stagger_timer > 0.0


func trigger_opening_window(duration: float = BOSS_OPENING_DURATION) -> void:
	if not is_boss() or _dead:
		return
	var was_closed := _opening_timer <= 0.0
	_opening_timer = maxf(_opening_timer, duration)
	if was_closed:
		GameState.boss_opening_changed.emit(true)
		AudioManager.play_sfx("relic_select", -2.5, 0.04, 1.22)
		_spawn_damage_number(0.0, false, LocaleManager.t("ui.combat.opening", "OPENING!"), Color(1.0, 0.88, 0.36))
		_spawn_hit_sparks(global_position + Vector2(0.0, -72.0), Color(1.0, 0.88, 0.36))


func _on_staggered() -> void:
	pass


## Unified attack lifecycle helpers so subclasses cannot leak attack tokens or stale telegraph state.
func begin_telegraph(sfx_name: String, color: Color, volume_db: float = -3.8, pitch_var: float = 0.08, base_pitch: float = 1.0) -> void:
	_telegraph_color = color
	_telegraph_alpha = 0.25
	if sfx_name != "":
		AudioManager.play_sfx(sfx_name, volume_db, pitch_var, base_pitch)


func end_attack_cycle() -> void:
	EnemyBase.release_attack_token(self)
	_telegraph_alpha = 0.0


func apply_stagger(duration: float = 1.4) -> void:
	end_attack_cycle()
	if boss_parries_required > 1:
		_parry_hits_taken += 1
		if _parry_hits_taken < boss_parries_required:
			_stagger_timer = maxf(_stagger_timer, 0.28)
			_flash_timer = 0.7
			velocity.x *= -0.15
			_on_staggered()
			return
		_parry_hits_taken = 0
	_stagger_timer = maxf(_stagger_timer, duration)
	velocity.x *= -0.25
	_on_staggered()


func scale_attack_damage(base_dmg: float, depth: int) -> float:
	var asc := GameState.get_ascension_modifiers()
	return roundf(base_dmg * pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"]))


func _has_floor_ahead(dir: float, look_ahead: float = 34.0, drop_check: float = 56.0) -> bool:
	var w2d := get_world_2d()
	if w2d == null:
		return true
	var from := global_position + Vector2(dir * look_ahead, -8.0)
	var to := global_position + Vector2(dir * look_ahead, drop_check)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1)
	return not w2d.direct_space_state.intersect_ray(q).is_empty()


func _guard_patrol_ledge() -> bool:
	if not is_on_floor() or not ("_facing" in self):
		return false
	var f := float(get("_facing"))
	if absf(f) < 0.1:
		return false
	if not _has_floor_ahead(signf(f)):
		set("_facing", -signf(f))
		velocity.x = 0.0
		return true
	return false


func _blocks_attack_from(attacker_x: float) -> bool:
	if not blocks_front or _stagger_timer > 0.0 or not ("_facing" in self):
		return false
	return (attacker_x - global_position.x) * float(get("_facing")) > 6.0


static func pick_weighted_attack(weights: Array[float], last_idx: int) -> int:
	var n := weights.size()
	if n == 0:
		return 0
	if n == 1:
		return 0
	var total := 0.0
	var adj: Array[float] = []
	for i in range(n):
		var w := 0.0 if i == last_idx else maxf(0.0, weights[i])
		adj.append(w)
		total += w
	if total <= 0.0:
		return (last_idx + 1) % n
	var roll := randf() * total
	var acc := 0.0
	for i in range(n):
		acc += adj[i]
		if roll <= acc and adj[i] > 0.0:
			return i
	for i in range(n):
		if i != last_idx:
			return i
	return 0


func _process_base_timers(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta * 5.8)
	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			_chill_slow = 0.0
	if _poison_timer > 0.0:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		_poison_tick += delta
		if _poison_tick >= 0.5:
			_poison_tick = 0.0
			_apply_dot_damage(_poison_dps * 0.5, Color(0.38, 1.0, 0.54))
	if _bleed_timer > 0.0:
		_bleed_timer = maxf(0.0, _bleed_timer - delta)
		_bleed_tick += delta
		if _bleed_tick >= 0.5:
			_bleed_tick = 0.0
			_apply_dot_damage(_bleed_dps * 0.5, Color(1.0, 0.36, 0.44))
	if _stagger_timer > 0.0:
		_stagger_timer = maxf(0.0, _stagger_timer - delta)
	if _opening_timer > 0.0:
		_opening_timer = maxf(0.0, _opening_timer - delta)
		if _opening_timer <= 0.0 and is_boss():
			if not _has_other_open_boss():
				GameState.boss_opening_changed.emit(false)
			AudioManager.play_sfx("ui_move", -6.0, 0.0, 0.72)
	if _hitstun_timer > 0.0:
		_hitstun_timer = maxf(0.0, _hitstun_timer - delta)
	if _damage_cooldown > 0.0:
		_damage_cooldown = maxf(0.0, _damage_cooldown - delta)
	if _wall_slam_cd > 0.0:
		_wall_slam_cd = maxf(0.0, _wall_slam_cd - delta)
	# Wall-slam bonus damage when a knocked-back grounded enemy crashes into a cliff wall
	if not _dead and _knockback_resistance() >= 0.3 and (collision_mask & 1) != 0 and _hitstun_timer > 0.0 and _wall_slam_cd <= 0.0 and is_on_wall() and absf(_prev_vx) >= 220.0:
		_wall_slam_cd = 0.65
		var mods := GameState.get_stat_modifiers()
		var slam_dmg := clampf(max_hp * 0.10, 12.0, 28.0) * float(mods.get("wall_slam_mult", 1.0))
		hp = maxf(0.0, hp - slam_dmg)
		_stagger_timer = maxf(_stagger_timer, 0.45)
		_flash_timer = 0.25 if SettingsManager.reduce_flash else 1.0
		_spawn_hit_sparks(global_position + Vector2(signf(_prev_vx) * 20.0, -38.0), Color(1.0, 0.78, 0.32))
		_spawn_damage_number(slam_dmg, true, LocaleManager.t("ui.combat.wall_slam", "WALL SLAM!"), Color(1.0, 0.80, 0.30))
		AudioManager.play_sfx("hit_impact", -2.0, 0.04, 0.86)
		if player_ref != null and player_ref.camera_rig != null:
			player_ref.camera_rig.add_shake(0.22, Vector2(-signf(_prev_vx), 0.0))
		var slam_motes := int(mods.get("wall_slam_motes", 0))
		if slam_motes > 0:
			_spawn_motes(slam_motes)
		if hp <= 0.0:
			_die()
			return
	_prev_vx = velocity.x
	if _aggro_memory_timer > 0.0:
		_aggro_memory_timer = maxf(0.0, _aggro_memory_timer - delta)
	if elite_affix == "voltaic" and not _dead and player_ref != null and is_instance_valid(player_ref):
		if _volt_charge_timer > 0.0:
			_volt_charge_timer -= delta
			if _volt_ring_node != null and is_instance_valid(_volt_ring_node):
				_volt_ring_node.set("progress", clampf(1.0 - _volt_charge_timer / 0.50, 0.0, 1.0))
				_volt_ring_node.queue_redraw()
			if _volt_charge_timer <= 0.0:
				if _volt_ring_node != null and is_instance_valid(_volt_ring_node):
					_volt_ring_node.queue_free()
					_volt_ring_node = null
				var parent_fx: Node = fx_container if fx_container != null else get_parent()
				if parent_fx != null:
					var sw := SlashFX.new()
					sw.setup(1.0, "side", 2, true, "luminous_nail", Color(0.55, 0.96, 1.0, 0.95))
					sw.global_position = global_position + Vector2(0, -36)
					parent_fx.add_child(sw)
				if global_position.distance_to(player_ref.global_position) <= 170.0 and player_ref.has_method("take_damage"):
					var push_dir := signf(player_ref.global_position.x - global_position.x)
					if push_dir == 0.0:
						push_dir = 1.0
					player_ref.take_damage(10.0, Vector2(push_dir * 220.0, -140.0), "%s_voltaic" % enemy_id)
		else:
			_volt_timer -= delta
			if _volt_timer <= 0.0:
				_volt_timer = 3.2
				if global_position.distance_to(player_ref.global_position) <= 240.0:
					_volt_charge_timer = 0.50
					AudioManager.play_sfx_at("telegraph_heavy", global_position, -3.5, 0.05, 1.25)
					_spawn_voltaic_telegraph_ring()
	if hp < max_hp:
		_hp_bar_alpha = minf(1.0, _hp_bar_alpha + delta * 4.0)
	# Second-order damped spring squash & stretch recovery on hit
	var sdt := minf(delta, 0.05)
	var sforce := (Vector2.ONE - _hit_scale) * 240.0 - _hit_scale_vel * 15.0
	_hit_scale_vel += sforce * sdt
	_hit_scale += _hit_scale_vel * sdt
	_hit_scale = _hit_scale.clamp(Vector2(0.84, 0.84), Vector2(1.18, 1.18))
	_hit_tilt = lerpf(_hit_tilt, 0.0, minf(1.0, delta * 14.0))
	_backstab_lurch_x = lerpf(_backstab_lurch_x, 0.0, minf(1.0, delta * 12.0))

	# Unstuck watchdog for grounded enemies so none ever remain embedded inside solid terrain
	if (collision_mask & 1) != 0 and not _dead and is_inside_tree():
		_unstuck_check_timer += delta
		if _unstuck_check_timer >= 0.45:
			_unstuck_check_timer = 0.0
			_check_and_recover_stuck()
		if not is_boss() and _stagger_timer <= 0.0 and _hitstun_timer <= 0.0:
			_update_pit_escape(delta)


func apply_hit_visuals(sprite: Sprite2D, base_scale: Vector2, base_pos: Vector2 = Vector2.ZERO) -> void:
	if sprite == null:
		return
	var jiggle := Vector2.ZERO
	var now_ms := Time.get_ticks_msec()
	if _hit_jiggle_frames > 0 or now_ms < _hit_jiggle_end_ms:
		var ph := float(_hit_jiggle_frames) * 1.85 if _hit_jiggle_frames > 0 else float(now_ms) * 0.16
		var perp := Vector2(-_hit_jiggle_dir.y, _hit_jiggle_dir.x)
		jiggle = _hit_jiggle_dir * (sin(ph) * _hit_jiggle_amp) + perp * (cos(ph * 1.9) * _hit_jiggle_amp * 0.40)
	sprite.scale = Vector2(base_scale.x * _hit_scale.x, base_scale.y * _hit_scale.y)
	sprite.rotation = _hit_tilt
	sprite.position = base_pos + jiggle + Vector2(_backstab_lurch_x, 0.0)
	if is_boss() and sprite.material is ShaderMaterial:
		var sm := sprite.material as ShaderMaterial
		if _opening_timer > 0.0:
			var op_pulse := 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.016)
			sm.set_shader_parameter("rim_strength", 1.15 * op_pulse)
			sm.set_shader_parameter("rim_color", Color(1.0, 0.90, 0.34, 1.0))
			sprite.modulate = Color(1.16, 1.08, 0.84, 1.0)
		elif _flash_timer <= 0.0:
			sm.set_shader_parameter("rim_strength", 0.35)
			sm.set_shader_parameter("rim_color", Color(0.75, 0.90, 1.0, 1.0))
			sprite.modulate = Color.WHITE


func _apply_dot_damage(amt: float, col: Color) -> void:
	if _dead or amt <= 0.1:
		return
	hp = maxf(0.0, hp - amt)
	_spawn_damage_number(amt, false, "", col)
	if hp <= 0.0:
		_die()


func get_speed_factor() -> float:
	if _stagger_timer > 0.0:
		return 0.0
	var asc := GameState.get_ascension_modifiers()
	var base := float(asc["speed_mult"]) * SettingsManager.assist_enemy_speed
	if elite_affix == "hasted":
		base *= 1.28
	if _chill_timer > 0.0:
		return clampf(base * (1.0 - _chill_slow), 0.25, 1.55)
	return base


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	if _dead:
		return
	var breaks := bool(hit_info.get("breaks_shields", false))
	if blocks_front and not breaks and hit_info.has("attacker_x") and _blocks_attack_from(float(hit_info["attacker_x"])):
		AudioManager.play_sfx("nail_hit_armor", -2.5, 0.08)
		_spawn_hit_sparks(global_position + Vector2(0, -40), Color(1.0, 0.85, 0.42))
		_spawn_damage_number(0, false, "BLOCK")
		return

	var final_dmg := amount
	var shatter_bonus := 0.0
	if _chill_timer > 0.0:
		final_dmg *= (1.0 + float(hit_info.get("chilled_bonus_mult", 0.0)))
		var shatter_dmg := float(hit_info.get("frost_shatter_damage", 0.0))
		if bool(hit_info.get("can_shatter", false)) and shatter_dmg > 0.0:
			shatter_bonus = shatter_dmg
			_chill_timer = 0.0
			_chill_slow = 0.0
			_spawn_hit_sparks(global_position + Vector2(0, -40), Color(0.62, 0.96, 1.0))
	if _poison_timer > 0.0:
		final_dmg *= (1.0 + float(hit_info.get("poisoned_bonus_mult", 0.0)))
	if hp <= max_hp * 0.35:
		final_dmg *= (1.0 + float(hit_info.get("execute_bonus_mult", 0.0)))
	if _stagger_timer > 0.0:
		final_dmg *= 1.35
	if is_boss() and _stagger_timer <= 0.0:
		if _opening_timer > 0.0:
			final_dmg *= BOSS_OPENING_DMG_MULT
		else:
			final_dmg *= BOSS_GUARDED_DMG_MULT

	var chill_dur := float(hit_info.get("chill_duration", 0.0))
	if chill_dur > 0.0 and shatter_bonus <= 0.0:
		_chill_timer = maxf(_chill_timer, chill_dur)
		_chill_slow = maxf(_chill_slow, float(hit_info.get("chill_slow", 0.4)))
	var p_dur := float(hit_info.get("poison_duration", 0.0))
	if p_dur > 0.0:
		_poison_timer = maxf(_poison_timer, p_dur)
		_poison_dps = maxf(_poison_dps, float(hit_info.get("poison_dps", 0.0)))
	var b_dur := float(hit_info.get("bleed_duration", 0.0))
	if b_dur > 0.0:
		_bleed_timer = maxf(_bleed_timer, b_dur)
		_bleed_dps = maxf(_bleed_dps, float(hit_info.get("bleed_dps", 0.0)))

	final_dmg += shatter_bonus
	var kb_res := _knockback_resistance()
	var is_backstab := false
	var mods_hit := GameState.get_stat_modifiers()
	if _knockback_resistance() <= 0.25:
		final_dmg *= float(mods_hit.get("boss_dmg_mult", 1.0))
	if hit_info.has("attacker_x") and ("_facing" in self) and kb_res >= 0.3:
		var enemy_facing := float(get("_facing"))
		if (float(hit_info["attacker_x"]) - global_position.x) * enemy_facing < -18.0:
			is_backstab = true
			final_dmg *= float(mods_hit.get("backstab_bonus_mult", 1.15))
	_aggro_memory_timer = 4.0
	if _elite_shield > 0.0:
		var absorbed := minf(_elite_shield, final_dmg)
		_elite_shield -= absorbed
		final_dmg -= absorbed
		_spawn_hit_sparks(global_position + Vector2(0, -40), Color(0.56, 0.94, 1.0))
		if final_dmg <= 0.0:
			_flash_timer = 0.65
			_spawn_damage_number(absorbed, false, "", Color(0.56, 0.94, 1.0))
			return
	hp = maxf(0.0, hp - final_dmg)
	_flash_timer = 0.25 if SettingsManager.reduce_flash else 1.0
	var hit_power := String(hit_info.get("hit_power", "heavy" if is_crit else "light"))
	var hit_dir := knockback.normalized() if knockback.length_squared() > 0.01 else Vector2(1.0, -0.2).normalized()
	if knockback.length_squared() <= 0.01 and hit_info.has("attacker_x"):
		hit_dir = Vector2(1.0 if global_position.x >= float(hit_info["attacker_x"]) else -1.0, -0.18).normalized()

	var is_heavy_hit := hit_power == "heavy" or hit_power == "finisher" or is_crit or is_backstab
	if kb_res >= 0.3:
		# Override forward AI velocity so knockback slides out crisply instead of being swallowed
		velocity = knockback * kb_res
		var stun_base := 0.24 if is_heavy_hit else 0.16
		_hitstun_timer = maxf(_hitstun_timer, (0.32 if is_backstab else stun_base) * clampf(kb_res + 0.25, 0.55, 1.0))
	else:
		velocity += knockback * kb_res

	# Directional squash & recoil tilt + real-time hitstop jiggle (disabled for giant Bosses!)
	if kb_res <= 0.18:
		_hit_scale = Vector2.ONE
		_hit_scale_vel = Vector2.ZERO
		_hit_tilt = 0.0
		_hit_jiggle_amp = 3.5 if is_heavy_hit else 2.0
	elif is_backstab:
		var ef := float(get("_facing"))
		_hit_scale = Vector2(1.16, 0.86)
		_hit_scale_vel = Vector2(0.8, -0.7)
		_hit_tilt = ef * 0.34
		_backstab_lurch_x = ef * 20.0
		_hit_jiggle_amp = 7.0
		_spawn_hit_sparks(global_position + Vector2(-ef * 18.0, -40.0), Color(1.0, 0.72, 0.28))
	elif hit_power == "up":
		_hit_scale = Vector2(0.88, 1.12)
		_hit_scale_vel = Vector2(-0.5, 0.9)
		_hit_tilt = signf(hit_dir.x) * 0.08
		_hit_jiggle_amp = 6.0 if is_heavy_hit else 3.8
	elif hit_power == "down":
		_hit_scale = Vector2(1.12, 0.88)
		_hit_scale_vel = Vector2(0.8, -0.9)
		_hit_tilt = 0.0
		_hit_jiggle_amp = 6.0 if is_heavy_hit else 3.8
	elif is_heavy_hit:
		_hit_scale = Vector2(0.86, 1.14)
		_hit_scale_vel = Vector2(-0.8, 1.0)
		_hit_tilt = signf(hit_dir.x) * 0.16
		_hit_jiggle_amp = 6.5
	else:
		_hit_scale = Vector2(0.92, 1.08)
		_hit_scale_vel = Vector2(-0.4, 0.6)
		_hit_tilt = signf(hit_dir.x) * 0.10
		_hit_jiggle_amp = 3.8
	_hit_jiggle_dir = hit_dir
	_hit_jiggle_end_ms = Time.get_ticks_msec() + (95 if is_heavy_hit else 55)
	_hit_jiggle_frames = 6 if is_heavy_hit else 4
	_last_hit_heavy = is_heavy_hit

	var dmg_col := Color(0.0, 0.0, 0.0, 0.0)
	if is_boss() and _stagger_timer <= 0.0:
		dmg_col = Color(1.0, 0.92, 0.44) if _opening_timer > 0.0 else Color(0.64, 0.68, 0.74)
	_spawn_damage_number(final_dmg, is_crit or shatter_bonus > 0.0 or is_backstab, LocaleManager.t("ui.combat.backstab", "BACKSTAB!") if is_backstab else "", dmg_col)
	_spawn_directional_hit_fx(global_position + Vector2(0, -36), hit_dir, hit_power, is_crit or shatter_bonus > 0.0)

	if hp <= 0.0:
		_die()


func _knockback_resistance() -> float:
	return 1.0


func find_safe_teleport_position(candidates: Array[Vector2], col_radius: float = 18.0, col_height: float = 58.0, col_offset_y: float = -40.0) -> Dictionary:
	var w2d := get_world_2d()
	if w2d == null:
		return { "ok": false, "pos": global_position, "blocked_count": candidates.size() }
	var space := w2d.direct_space_state
	if space == null:
		return { "ok": false, "pos": global_position, "blocked_count": candidates.size() }

	var cap := CapsuleShape2D.new()
	cap.radius = col_radius
	cap.height = col_height
	var sq := PhysicsShapeQueryParameters2D.new()
	sq.shape = cap
	sq.collision_mask = 1
	sq.margin = 2.0

	var blocked := 0
	for cand in candidates:
		# 1. Try ground-snapped position first (ray from above candidate down to solid floor)
		var ray := PhysicsRayQueryParameters2D.create(cand + Vector2(0.0, -56.0), cand + Vector2(0.0, 150.0), 1)
		var hit := space.intersect_ray(ray)
		var test_pts: Array[Vector2] = []
		if not hit.is_empty():
			var snapped_pos := Vector2(cand.x, float((hit["position"] as Vector2).y))
			test_pts.append(snapped_pos)
		test_pts.append(cand)
		test_pts.append(cand + Vector2(0.0, -32.0))

		var found := false
		for tp in test_pts:
			sq.transform = Transform2D(0.0, Vector2(tp.x, tp.y + col_offset_y))
			if space.intersect_shape(sq, 1).is_empty():
				return { "ok": true, "pos": tp, "blocked_count": blocked }
		if not found:
			blocked += 1

	return { "ok": false, "pos": global_position, "blocked_count": blocked }


func apply_air_altitude_leash(desired: Vector2, max_above_player: float = 185.0, min_above_player: float = 55.0) -> Vector2:
	if player_ref == null or not is_instance_valid(player_ref):
		return desired
	var out := desired
	var dy_above := player_ref.global_position.y - global_position.y
	if dy_above > max_above_player:
		var pull := clampf((dy_above - max_above_player) * 2.4, 85.0, 260.0)
		out.y = maxf(out.y, pull)
	elif dy_above < min_above_player:
		out.y = minf(out.y, -24.0)
	return out


func _is_trapped_in_concave_recess() -> bool:
	var w2d := get_world_2d()
	if w2d == null:
		return false
	var space := w2d.direct_space_state
	if space == null:
		return false
	var origin := global_position + Vector2(0.0, -34.0)
	var q_left := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(-145.0, 0.0), 1)
	var q_right := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(145.0, 0.0), 1)
	return (not space.intersect_ray(q_left).is_empty()) and (not space.intersect_ray(q_right).is_empty())


func _update_pit_escape(delta: float) -> void:
	if _pit_hop_cd > 0.0:
		_pit_hop_cd = maxf(0.0, _pit_hop_cd - delta)
	if not is_on_floor() or player_ref == null or not is_instance_valid(player_ref):
		return
	var player_above := player_ref.global_position.y < global_position.y - 32.0
	var in_recess := false
	var trapped := false
	if player_above:
		in_recess = _is_trapped_in_concave_recess()
		if in_recess:
			trapped = true
		elif is_on_wall():
			var dx_p := player_ref.global_position.x - global_position.x
			var cur_facing := float(get("_facing")) if "_facing" in self else signf(dx_p)
			if absf(dx_p) > 8.0 and signf(dx_p) * cur_facing >= 0.0:
				trapped = true
	if not trapped:
		_pit_trap_timer = maxf(0.0, _pit_trap_timer - delta * 2.0)
		return
	_pit_trap_timer += delta
	var dx_dir := signf(player_ref.global_position.x - global_position.x)
	if dx_dir == 0.0:
		dx_dir = 1.0
	var tp_delay := 0.45 if in_recess else 2.20
	if _pit_trap_timer >= tp_delay:
		var cands: Array[Vector2] = [
			global_position + Vector2(dx_dir * 160.0, -240.0),
			global_position + Vector2(dx_dir * 220.0, -360.0),
			global_position + Vector2(dx_dir * 240.0, -440.0),
			global_position + Vector2(-dx_dir * 160.0, -240.0),
			global_position + Vector2(-dx_dir * 220.0, -360.0),
		]
		var res := find_safe_teleport_position(cands, 18.0, 56.0, -38.0)
		if bool(res["ok"]):
			global_position = res["pos"]
			velocity = Vector2.ZERO
			_pit_trap_timer = 0.0
			_pit_hop_cd = 1.2
			_spawn_hit_sparks(global_position + Vector2(0.0, -36.0), Color(0.55, 0.92, 1.0))
			return
	if (not in_recess) and _pit_trap_timer >= 0.65 and _pit_hop_cd <= 0.0:
		velocity.y = -680.0
		velocity.x = dx_dir * 240.0
		_pit_hop_cd = 1.15


func _check_and_recover_stuck() -> void:
	var w2d := get_world_2d()
	if w2d == null:
		return
	var space := w2d.direct_space_state
	if space == null:
		return
	var probe := CircleShape2D.new()
	probe.radius = 10.0
	var sq := PhysicsShapeQueryParameters2D.new()
	sq.shape = probe
	sq.collision_mask = 1
	sq.transform = Transform2D(0.0, global_position + Vector2(0.0, -36.0))
	var overlapping := not space.intersect_shape(sq, 1).is_empty()
	var fell_oob := global_position.y > 2200.0
	if not overlapping and not fell_oob:
		_last_safe_pos = global_position
		return
	var cands: Array[Vector2] = [
		global_position + Vector2(0.0, -64.0),
		global_position + Vector2(-64.0, -48.0),
		global_position + Vector2(64.0, -48.0),
	]
	if _last_safe_pos != Vector2.ZERO:
		cands.append(_last_safe_pos)
	var prev_pos := global_position
	var res := find_safe_teleport_position(cands, 16.0, 52.0, -38.0)
	if bool(res["ok"]):
		global_position = res["pos"]
		velocity = Vector2.ZERO
	DebugLogger.log_event("enemy_stuck_warning", {
		"enemy": enemy_id,
		"overlapping": overlapping,
		"fell_oob": fell_oob,
		"recovered": bool(res["ok"]),
		"from": [roundi(prev_pos.x), roundi(prev_pos.y)],
		"to": [roundi(global_position.x), roundi(global_position.y)],
	})


func can_detect_player(front_range: float, back_range: float = 125.0, max_dy: float = 165.0) -> bool:
	if player_ref == null or not is_instance_valid(player_ref):
		return false
	var dist := global_position.distance_to(player_ref.global_position)
	if _aggro_memory_timer > 0.0:
		return dist <= front_range * 1.25
	var dx := player_ref.global_position.x - global_position.x
	var dy := absf(player_ref.global_position.y - global_position.y)
	var f := float(get("_facing")) if "_facing" in self else 1.0
	var in_front := (dx * f) >= -16.0
	if in_front:
		if dist <= front_range and dy <= max_dy:
			_aggro_memory_timer = 3.0
			return true
	elif dist <= back_range and dy <= 95.0:
		_aggro_memory_timer = 3.0
		return true
	return false


func _check_contact_damage(range_px: float) -> void:
	if _dead or _stagger_timer > 0.0 or player_ref == null or not is_instance_valid(player_ref):
		return
	var p_center := player_ref.global_position + Vector2(0, -36)
	var clamped_y := clampf(p_center.y, global_position.y - body_height, global_position.y - 24.0)
	var my_center := Vector2(global_position.x, clamped_y)
	var dist := my_center.distance_to(p_center)
	# Subtle physical anti-overlap nudge so entities feel solid (skipped while player dashes/phases)
	if dist < range_px * 0.85 and not player_ref._is_dashing and _knockback_resistance() >= 0.3:
		var push_x := 1.0 if my_center.x >= p_center.x else -1.0
		velocity.x += push_x * 90.0
	if _damage_cooldown > 0.0:
		return
	if dist <= range_px:
		_damage_cooldown = 0.55
		var dir := (p_center - my_center).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2.RIGHT
		player_ref.take_damage(contact_damage, Vector2((1.0 if dir.x >= 0.0 else -1.0) * 280.0, -240.0), enemy_id, true)
		if elite_affix == "vampiric":
			hp = minf(max_hp, hp + max_hp * 0.12)


func _draw_health_bar(y_offset: float, width: float = 56.0) -> void:
	if elite_affix != "":
		var aura_col := Color(1.0, 0.84, 0.36, 0.38)
		match elite_affix:
			"hasted":
				aura_col = Color(1.0, 0.62, 0.28, 0.42)
			"shielded":
				aura_col = Color(0.45, 0.92, 1.0, 0.44)
			"voltaic":
				aura_col = Color(0.75, 0.56, 1.0, 0.46)
			"vampiric":
				aura_col = Color(1.0, 0.32, 0.48, 0.44)
		draw_arc(Vector2(0, -36), hit_radius + 10.0, 0.0, TAU, 28, aura_col, 2.2, true)
	if _hp_bar_alpha <= 0.02 and elite_affix == "":
		return
	var alpha := maxf(_hp_bar_alpha, 0.92 if elite_affix != "" else 0.0)
	var pct := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(-width * 0.5, y_offset, width, 6.0), Color(0.04, 0.07, 0.12, 0.85 * alpha))
	draw_rect(Rect2(-width * 0.5 + 1.0, y_offset + 1.0, (width - 2.0) * pct, 4.0), Color(1.0, 0.42, 0.48, 0.95 * alpha))
	if _elite_shield > 0.0 and _elite_shield_max > 0.0:
		var spct := clampf(_elite_shield / _elite_shield_max, 0.0, 1.0)
		draw_rect(Rect2(-width * 0.5 + 1.0, y_offset - 4.0, (width - 2.0) * spct, 3.0), Color(0.46, 0.94, 1.0, 0.96 * alpha))
	if elite_affix != "":
		var font := LocaleManager.get_ui_font(true)
		var label := LocaleManager.t("elite_affixes." + elite_affix, elite_affix.to_upper())
		draw_string(font, Vector2(-width * 1.4, y_offset - 10.0), label, HORIZONTAL_ALIGNMENT_CENTER, width * 2.8, 12, Color(1.0, 0.90, 0.52, 0.95))
	if _stagger_timer > 0.0:
		draw_circle(Vector2(0, y_offset - 12), 6.0, Color(1.0, 0.92, 0.42, 0.92))


func _draw_telegraph_ring(center: Vector2, radius: float) -> void:
	if _telegraph_alpha > 0.01:
		var col := Color(_telegraph_color.r, _telegraph_color.g, _telegraph_color.b, _telegraph_alpha * 0.9)
		draw_arc(center, radius * (0.8 + 0.35 * (1.0 - _telegraph_alpha)), 0.0, TAU, 24, col, 3.0, true)
		draw_circle(center, 7.0 * _telegraph_alpha, Color(1.3, 0.95, 0.5, _telegraph_alpha))
	# Always show the golden parry star during active parryable frames (never while staggered!)
	if can_be_parried():
		var gp := center + Vector2(0, -radius * 0.45)
		var gcol := Color(1.0, 0.96, 0.56, 0.98)
		draw_colored_polygon(PackedVector2Array([
			gp + Vector2(0, -14), gp + Vector2(4.5, -3.5), gp + Vector2(14, 0), gp + Vector2(4.5, 3.5),
			gp + Vector2(0, 14), gp + Vector2(-4.5, 3.5), gp + Vector2(-14, 0), gp + Vector2(-4.5, -3.5),
		]), gcol)


func _spawn_voltaic_telegraph_ring() -> void:
	if _volt_ring_node != null and is_instance_valid(_volt_ring_node):
		_volt_ring_node.queue_free()
	var ring := VoltaicTelegraphRing.new()
	ring.position = Vector2(0.0, -36.0)
	add_child(ring)
	_volt_ring_node = ring


class VoltaicTelegraphRing extends Node2D:
	var progress: float = 0.0
	var max_radius: float = 170.0

	func _draw() -> void:
		var a := lerpf(0.28, 0.92, progress)
		draw_circle(Vector2.ZERO, max_radius * progress, Color(0.38, 0.92, 1.0, 0.14 * a))
		draw_arc(Vector2.ZERO, max_radius, 0.0, TAU, 48, Color(0.55, 0.96, 1.0, a * 0.85), 2.5, true)
		draw_arc(Vector2.ZERO, max_radius * maxf(0.05, progress), 0.0, TAU, 48, Color(0.90, 1.0, 1.0, a), 3.0, true)


func _die() -> void:
	if _volt_ring_node != null and is_instance_valid(_volt_ring_node):
		_volt_ring_node.queue_free()
		_volt_ring_node = null
	_volt_charge_timer = 0.0
	EnemyBase.release_attack_token(self)
	_dead = true
	if is_boss():
		_opening_timer = 0.0
		if not _has_other_open_boss():
			GameState.boss_opening_changed.emit(false)
	AudioManager.play_sfx("enemy_death", -2.0, 0.08)
	if player_ref != null and player_ref.camera_rig != null:
		var is_boss_or_elite := _knockback_resistance() <= 0.18
		if is_boss_or_elite:
			player_ref.camera_rig.trigger_slowmo(0.24, 0.25)
			player_ref.camera_rig.add_zoom_kick(0.075)
		elif _last_hit_heavy:
			player_ref.camera_rig.add_zoom_kick(0.028)
	_spawn_death_burst()
	var die_mods := GameState.get_stat_modifiers()
	var vnova := float(die_mods.get("venom_nova_damage", 0.0))
	if vnova > 0.0 and get_tree() != null:
		_spawn_hit_sparks(global_position + Vector2(0, -32), Color(0.36, 1.0, 0.52))
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != self and is_instance_valid(other) and other is Node2D and global_position.distance_to((other as Node2D).global_position) <= 185.0 and other.has_method("take_damage"):
				other.take_damage(vnova, Vector2.ZERO, false, { "poison_dps": maxf(5.0, float(die_mods.get("poison_dps", 5.0))), "poison_duration": 3.0 })
	_spawn_motes(mote_drop)
	GameState.record_discovery("enemies", enemy_id)
	DebugLogger.log_event("enemy_defeated", {
		"enemy": enemy_id,
		"elite": elite_affix,
		"pos": [roundi(global_position.x), roundi(global_position.y)],
	})
	var milestone := GameState.record_kill(0)
	if milestone:
		AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
	enemy_defeated.emit(self)
	queue_free()


func _has_other_open_boss() -> bool:
	if not is_inside_tree():
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and is_instance_valid(e) and e is EnemyBase:
			var eb := e as EnemyBase
			if not eb._dead and eb.is_boss() and eb._opening_timer > 0.0:
				return true
	return false


func _spawn_motes(total_value: int) -> void:
	var orbs := clampi(int(total_value / 6), 2, 10)
	var per_orb := maxi(1, int(round(float(total_value) / float(orbs))))
	for i in range(orbs):
		var mote := SpiritMote.new()
		mote.value = per_orb
		mote.target = player_ref
		mote.global_position = global_position + Vector2(0, -32)
		mote.velocity = Vector2(randf_range(-190, 190), randf_range(-340, -180))
		if fx_container != null:
			fx_container.add_child(mote)
		else:
			get_parent().add_child(mote)


func _spawn_damage_number(amount: float, is_crit: bool, custom_text: String = "", tint: Color = Color(0, 0, 0, 0)) -> void:
	var parent_fx: Node = fx_container if fx_container != null else get_parent()
	if parent_fx == null:
		return
	var lbl := Label.new()
	lbl.text = custom_text if custom_text != "" else str(int(round(amount)))
	lbl.global_position = global_position + Vector2(randf_range(-18, 18), -86)
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	var col := tint if tint.a > 0.01 else (Color(0.85, 0.85, 0.92) if custom_text != "" else (Color(1.0, 0.90, 0.45) if is_crit else Color(0.95, 1.0, 1.0)))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.12, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	parent_fx.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.14)
	tw.chain().tween_callback(lbl.queue_free)


func _spawn_directional_hit_fx(pos: Vector2, hit_dir: Vector2, hit_power: String, is_crit: bool) -> void:
	var parent_fx: Node = fx_container if fx_container != null else get_parent()
	if parent_fx == null:
		return
	var is_heavy := hit_power == "heavy" or hit_power == "finisher" or is_crit
	var col := Color(1.0, 0.92, 0.50) if is_heavy else Color(0.68, 1.0, 0.98)
	# Crisp directional spark spray along slash vector
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14 if is_heavy else 9
	p.lifetime = 0.30 if is_heavy else 0.22
	p.direction = hit_dir
	p.spread = 36.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 260.0 if is_heavy else 170.0
	p.initial_velocity_max = 540.0 if is_heavy else 360.0
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.40 if is_heavy else 0.28
	p.texture = GlowTextureFactory.get_soft_dot(32)
	p.color = col
	p.emitting = true
	parent_fx.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)

	# Brief white-hot cross-slash flash oriented to impact direction
	var cross := Node2D.new()
	cross.global_position = pos
	cross.rotation = hit_dir.angle()
	cross.z_index = 12
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var l1 := Line2D.new()
	var span := 66.0 if is_heavy else 44.0
	l1.points = PackedVector2Array([Vector2(-span * 0.45, 0), Vector2(span, 0)])
	l1.width = 9.0 if is_heavy else 6.0
	l1.default_color = Color(1.0, 0.98, 0.90, 0.98)
	l1.material = add_mat
	cross.add_child(l1)
	var l2 := Line2D.new()
	l2.points = PackedVector2Array([Vector2(0, -span * 0.42), Vector2(0, span * 0.42)])
	l2.width = 4.5 if is_heavy else 3.0
	l2.default_color = Color(col.r, col.g, col.b, 0.88)
	l2.material = add_mat
	cross.add_child(l2)
	parent_fx.add_child(cross)
	var ctw := cross.create_tween().set_parallel(true)
	ctw.tween_property(cross, "scale", Vector2(1.45, 0.55), 0.14).set_ease(Tween.EASE_OUT)
	ctw.tween_property(cross, "modulate:a", 0.0, 0.14)
	ctw.chain().tween_callback(cross.queue_free)


func _spawn_hit_sparks(pos: Vector2, col: Color) -> void:
	var parent_fx: Node = fx_container if fx_container != null else get_parent()
	if parent_fx == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 8
	p.lifetime = 0.28
	p.spread = 180.0
	p.gravity = Vector2(0, 180)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 240.0
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.36
	p.texture = GlowTextureFactory.get_soft_dot(32)
	p.color = col
	p.emitting = true
	parent_fx.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


func _spawn_death_burst() -> void:
	var sp := Sprite2D.new()
	sp.texture = GlowTextureFactory.get_ring_glow(128, 0.18)
	sp.global_position = global_position + Vector2(0, -32)
	sp.modulate = Color(1.0, 0.58, 0.45, 0.95)
	sp.scale = Vector2(0.25, 0.25)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = add_mat
	if fx_container != null:
		fx_container.add_child(sp)
	else:
		get_parent().add_child(sp)
	var tw := sp.create_tween().set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(1.4, 1.4), 0.32)
	tw.tween_property(sp, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(sp.queue_free)
	_spawn_hit_sparks(global_position + Vector2(0, -32), Color(1.0, 0.65, 0.4))
