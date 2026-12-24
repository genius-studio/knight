class_name EnemyBase
extends CharacterBody2D

signal enemy_defeated(enemy: EnemyBase)

var enemy_id: String = "enemy"
var enemy_name: String = "Enemy"
var max_hp: float = 60.0
var hp: float = 60.0
var contact_damage: float = 12.0
var mote_drop: int = 12
var hit_radius: float = 36.0
var blocks_front: bool = false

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
var _telegraph_alpha: float = 0.0
var _telegraph_color: Color = Color(1.0, 0.56, 0.22, 1.0)
var _dead: bool = false
var _hp_bar_alpha: float = 0.0
var _damage_cooldown: float = 0.0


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


func is_parryable_attack() -> bool:
	return false


func apply_stagger(duration: float = 1.4) -> void:
	_stagger_timer = maxf(_stagger_timer, duration)
	_telegraph_alpha = 0.0
	velocity.x *= -0.25


func _blocks_attack_from(_attacker_x: float) -> bool:
	return false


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
	if _damage_cooldown > 0.0:
		_damage_cooldown = maxf(0.0, _damage_cooldown - delta)
	if hp < max_hp:
		_hp_bar_alpha = minf(1.0, _hp_bar_alpha + delta * 4.0)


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
	if _chill_timer > 0.0:
		return clampf(base * (1.0 - _chill_slow), 0.25, 1.35)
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
	hp = maxf(0.0, hp - final_dmg)
	_flash_timer = 1.0
	velocity += knockback * _knockback_resistance()
	_spawn_damage_number(final_dmg, is_crit or shatter_bonus > 0.0)
	_spawn_hit_sparks(global_position + Vector2(0, -34), Color(1.0, 0.92, 0.55) if is_crit else Color(0.55, 1.0, 0.95))

	if hp <= 0.0:
		_die()


func _knockback_resistance() -> float:
	return 1.0


func _check_contact_damage(range_px: float) -> void:
	if _dead or _stagger_timer > 0.0 or _damage_cooldown > 0.0 or player_ref == null or not is_instance_valid(player_ref):
		return
	var my_center := global_position + Vector2(0, -34)
	var p_center := player_ref.global_position + Vector2(0, -36)
	if my_center.distance_to(p_center) <= range_px:
		_damage_cooldown = 0.55
		var dir := (p_center - my_center).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2.RIGHT
		player_ref.take_damage(contact_damage, Vector2((1.0 if dir.x >= 0.0 else -1.0) * 280.0, -240.0))


func _draw_health_bar(y_offset: float, width: float = 56.0) -> void:
	if _hp_bar_alpha <= 0.02:
		return
	var pct := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(-width * 0.5, y_offset, width, 6.0), Color(0.04, 0.07, 0.12, 0.85 * _hp_bar_alpha))
	draw_rect(Rect2(-width * 0.5 + 1.0, y_offset + 1.0, (width - 2.0) * pct, 4.0), Color(1.0, 0.42, 0.48, 0.95 * _hp_bar_alpha))
	if _stagger_timer > 0.0:
		draw_circle(Vector2(0, y_offset - 12), 6.0, Color(1.0, 0.92, 0.42, 0.92))


func _draw_telegraph_ring(center: Vector2, radius: float) -> void:
	if _telegraph_alpha <= 0.01:
		return
	var col := Color(_telegraph_color.r, _telegraph_color.g, _telegraph_color.b, _telegraph_alpha * 0.9)
	draw_arc(center, radius * (0.8 + 0.35 * (1.0 - _telegraph_alpha)), 0.0, TAU, 24, col, 3.0, true)
	draw_circle(center, 7.0 * _telegraph_alpha, Color(1.3, 0.95, 0.5, _telegraph_alpha))


func _die() -> void:
	_dead = true
	AudioManager.play_sfx("enemy_death", -2.5, 0.08)
	_spawn_death_burst()
	_spawn_motes(mote_drop)
	GameState.record_discovery("enemies", enemy_id)
	var milestone := GameState.record_kill(0)
	if milestone:
		AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
	enemy_defeated.emit(self)
	queue_free()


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
	var lbl := Label.new()
	lbl.text = custom_text if custom_text != "" else str(int(round(amount)))
	lbl.global_position = global_position + Vector2(randf_range(-18, 18), -86)
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	var col := tint if tint.a > 0.01 else (Color(0.85, 0.85, 0.92) if custom_text != "" else (Color(1.0, 0.90, 0.45) if is_crit else Color(0.95, 1.0, 1.0)))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.12, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	if fx_container != null:
		fx_container.add_child(lbl)
	else:
		get_parent().add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.14)
	tw.chain().tween_callback(lbl.queue_free)


func _spawn_hit_sparks(pos: Vector2, col: Color) -> void:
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
	if fx_container != null:
		fx_container.add_child(p)
	else:
		get_parent().add_child(p)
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
