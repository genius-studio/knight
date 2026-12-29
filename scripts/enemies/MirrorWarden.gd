class_name MirrorWarden
extends EnemyBase

enum BossState { IDLE, TELEGRAPH_PRISM, PRISM, TELEGRAPH_CLEAVE, CLEAVE, TELEGRAPH_DASH, DASH, RECOVER }

var _state: BossState = BossState.IDLE
var _state_timer: float = 0.85
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _anim_time: float = 0.0

var _move_speed: float = 150.0
var _dash_speed: float = 760.0
var _prism_damage: float = 20.0
var _cleave_damage: float = 24.0
var _dash_damage: float = 22.0
var _telegraph_time: float = 0.52
var _attack_cooldown: float = 1.25
var _sprite: Sprite2D
var _mat: ShaderMaterial
var _core_light: PointLight2D
var _shard_sprites: Array[Sprite2D] = []


func _ready() -> void:
	super._ready()
	hit_radius = 82.0
	body_height = 260.0
	boss_parries_required = 2
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(118, 178)
	col.shape = shape
	col.position = Vector2(0, -89)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_mirror_warden.png", "res://assets/art/char_mirror_warden_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 305.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.66, 0.88, 1.0, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.42)
	_mat.set_shader_parameter("rage_tint", 0.0)
	_mat.set_shader_parameter("emissive_boost", 1.02)
	_mat.set_shader_parameter("recolor_amount", 0.0)
	_mat.set_shader_parameter("breathe_amp", 0.022)
	_mat.set_shader_parameter("breathe_speed", 2.3)
	_sprite.material = _mat
	add_child(_sprite)

	var shard_tex := GlowTextureFactory.load_tex("res://assets/art/flora_crystal.png")
	for i in range(4):
		var sh := Sprite2D.new()
		if shard_tex != null:
			sh.texture = shard_tex
			var ss := 40.0 / maxf(shard_tex.get_size().y, 1.0)
			sh.scale = Vector2(ss, ss)
		sh.modulate = Color(0.76, 0.88, 0.96, 0.86)
		sh.z_index = 2
		add_child(sh)
		_shard_sprites.append(sh)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(192, 1.9)
	_core_light.color = Color(0.62, 0.82, 0.96, 1.0)
	_core_light.energy = 1.25
	_core_light.texture_scale = 3.6
	_core_light.position = Vector2(0, -118)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.20, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 150.0))
	_dash_speed = float(config.get("dash_speed", 760.0))
	_prism_damage = roundf(float(config.get("prism_damage", 20.0)) * dmg_scale)
	_cleave_damage = roundf(float(config.get("cleave_damage", 24.0)) * dmg_scale)
	_dash_damage = roundf(float(config.get("dash_damage", 22.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.52))
	_attack_cooldown = float(config.get("attack_cooldown", 1.25))
	GameState.boss_updated.emit(true, "mirror_warden", hp, max_hp)
	AudioManager.play_sfx("boss_roar", -2.0, 0.08)


func is_parryable_attack() -> bool:
	return (_state == BossState.CLEAVE and _state_timer > 0.22) or (_state == BossState.TELEGRAPH_CLEAVE and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.65
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.08


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	super.take_damage(amount, knockback, is_crit, hit_info)
	if not _dead:
		if _phase == 1 and hp <= max_hp * EnemyBase.get_boss_phase_threshold(enemy_id):
			_phase = 2
			AudioManager.play_sfx("boss_roar", -1.0, 0.12)
			if player_ref != null and player_ref.camera_rig != null:
				player_ref.camera_rig.add_shake(0.72)
		GameState.boss_updated.emit(true, "mirror_warden", hp, max_hp)


func _die() -> void:
	GameState.boss_updated.emit(false, "", 0.0, 1.0)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.hitstop(0.14, 0.1)
		player_ref.camera_rig.add_shake(0.85)
	super._die()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	velocity.y += 1550.0 * delta

	var spd_f := get_speed_factor()
	var phase_speed := 1.28 if _phase == 2 else 1.0
	var dx := 0.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x

	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
		move_and_slide()
		queue_redraw()
		return
	elif _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	match _state:
		BossState.IDLE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 5.0)
			if absf(dx) > 16.0:
				_facing = signf(dx)
			velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f * phase_speed, minf(1.0, delta * 4.5))
			_check_contact_damage(78.0)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_choose_next_attack()

		BossState.TELEGRAPH_PRISM:
			_telegraph_color = Color(0.68, 0.88, 1.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
			_check_contact_damage(78.0)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_execute_prism_volley()

		BossState.PRISM:
			_telegraph_alpha = 0.0
			_check_contact_damage(78.0)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_CLEAVE:
			_telegraph_color = Color(1.0, 0.84, 0.42, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
			_check_contact_damage(78.0)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.CLEAVE
				_state_timer = 0.42
				velocity.x = _facing * _dash_speed * 0.65 * spd_f
				AudioManager.play_sfx("great_slash", -2.0, 0.08)

		BossState.CLEAVE:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			var my_cc := global_position + Vector2(0, -89)
			if _damage_cooldown <= 0.0 and player_ref != null and my_cc.distance_to(player_ref.global_position + Vector2(0, -36)) <= 132.0:
				_damage_cooldown = 0.68
				player_ref.take_damage(_cleave_damage, Vector2(_facing * 410.0, -250.0), enemy_id)
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_DASH:
			_telegraph_color = Color(0.88, 0.46, 1.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
			_check_contact_damage(78.0)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.DASH
				_state_timer = 0.36
				velocity.x = _facing * _dash_speed * phase_speed * spd_f
				AudioManager.play_sfx("shade_cloak", -1.5, 0.08)

		BossState.DASH:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			var my_dc := global_position + Vector2(0, -89)
			if _damage_cooldown <= 0.0 and player_ref != null and my_dc.distance_to(player_ref.global_position + Vector2(0, -36)) <= 102.0:
				_damage_cooldown = 0.62
				player_ref.take_damage(_dash_damage, Vector2(_facing * 420.0, -270.0), enemy_id)
			if _state_timer <= 0.0 or is_on_wall():
				_enter_recover()

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
			_check_contact_damage(78.0)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.IDLE
				_state_timer = _attack_cooldown * (0.76 if _phase == 2 else 1.0)

	move_and_slide()
	queue_redraw()


func _choose_next_attack() -> void:
	var dist := absf(player_ref.global_position.x - global_position.x) if (player_ref != null and is_instance_valid(player_ref)) else 320.0
	# 0=prism, 1=cleave, 2=dash — close favors cleave/dash, far favors prism/dash
	var weights: Array[float] = [0.42, 0.20, 0.38]
	if dist < 280.0:
		weights = [0.18, 0.50, 0.32]
	_pattern_idx = EnemyBase.pick_weighted_attack(weights, _pattern_idx)
	if _pattern_idx == 0:
		_state = BossState.TELEGRAPH_PRISM
	elif _pattern_idx == 1:
		_state = BossState.TELEGRAPH_CLEAVE
	else:
		_state = BossState.TELEGRAPH_DASH
	_state_timer = _telegraph_time * (0.85 if _phase == 2 else 1.0)
	AudioManager.play_sfx("telegraph_boss", -2.5, 0.06)


func _execute_prism_volley() -> void:
	_state = BossState.PRISM
	_state_timer = 0.40
	AudioManager.play_sfx("spell_howling_wraiths", -3.0, 0.1)
	var count := 5 if _phase == 2 else 3
	for i in range(count):
		var frac := (float(i) / maxf(1.0, float(count - 1))) - 0.5
		var ang := frac * 1.15 + (0.0 if _facing > 0.0 else PI)
		var p := EnemyProjectile.new()
		p.damage = _prism_damage
		p.source_id = enemy_id
		p.player_ref = player_ref
		p.color = Color(0.58, 0.88, 1.0, 1.0)
		p.velocity = Vector2(cos(ang), sin(ang) * 0.65 - 0.1) * 420.0
		p.global_position = global_position + Vector2(_facing * 40.0, -108.0)
		if fx_container != null:
			fx_container.add_child(p)
		else:
			get_parent().add_child(p)


func _enter_recover() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.55 if _phase == 1 else 0.40


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		var base_s := 305.0 / maxf(_sprite.texture.get_size().y, 1.0)
		apply_hit_visuals(_sprite, Vector2(base_s * (-1.0 if _facing > 0.0 else 1.0), base_s))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		_mat.set_shader_parameter("rage_tint", 0.28 if _phase == 2 else 0.12)

	# Orbiting painterly crystalline prism shards
	var shard_count := 4 if _phase == 2 else 3
	for i in range(_shard_sprites.size()):
		var sh := _shard_sprites[i]
		if sh == null:
			continue
		sh.visible = i < shard_count
		if i < shard_count:
			var a := _anim_time * (2.2 if _phase == 2 else 1.45) + float(i) * (TAU / float(shard_count))
			sh.position = Vector2(cos(a) * 116.0, -138.0 + sin(a) * 38.0)
			sh.rotation = sin(a) * 0.35
			sh.z_index = 2 if sin(a) >= 0.0 else -1

	_draw_telegraph_ring(Vector2(_facing * 24.0, -108.0), 86.0)
