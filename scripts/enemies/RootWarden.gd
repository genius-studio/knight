class_name RootWarden
extends EnemyBase

enum BossState { IDLE, TELEGRAPH_SLAM, SLAM, TELEGRAPH_VOLLEY, VOLLEY, TELEGRAPH_CLEAVE, CLEAVE, RECOVER }

var _state: BossState = BossState.IDLE
var _state_timer: float = 0.85
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _anim_time: float = 0.0

var _move_speed: float = 140.0
var _dash_speed: float = 690.0
var _shockwave_speed: float = 430.0
var _slam_damage: float = 22.0
var _thorn_damage: float = 16.0
var _cleave_damage: float = 24.0
var _telegraph_time: float = 0.55
var _attack_cooldown: float = 1.35
var _sprite: Sprite2D
var _mat: ShaderMaterial
var _core_light: PointLight2D


func _ready() -> void:
	super._ready()
	hit_radius = 78.0
	body_height = 260.0
	boss_parries_required = 2
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(118, 172)
	col.shape = shape
	col.position = Vector2(0, -86)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_root_warden.png", "res://assets/art/char_root_warden_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 295.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(1.0, 0.56, 0.24, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.36)
	_mat.set_shader_parameter("emissive_boost", 1.02)
	_mat.set_shader_parameter("breathe_amp", 0.032)
	_mat.set_shader_parameter("breathe_speed", 2.2)
	_sprite.material = _mat
	add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(192, 1.9)
	_core_light.color = Color(1.0, 0.58, 0.24, 1.0)
	_core_light.energy = 1.5
	_core_light.texture_scale = 3.2
	_core_light.position = Vector2(0, -110)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	_move_speed = float(config.get("move_speed", 140.0))
	_dash_speed = float(config.get("dash_speed", 690.0))
	_shockwave_speed = float(config.get("shockwave_speed", 430.0))
	_slam_damage = scale_attack_damage(float(config.get("slam_damage", 22.0)), depth)
	_thorn_damage = scale_attack_damage(float(config.get("thorn_damage", 16.0)), depth)
	_cleave_damage = scale_attack_damage(float(config.get("cleave_damage", 24.0)), depth)
	_telegraph_time = float(config.get("telegraph_time", 0.55))
	_attack_cooldown = float(config.get("attack_cooldown", 1.35))
	GameState.boss_updated.emit(true, "root_warden", hp, max_hp)
	AudioManager.play_sfx("boss_roar", -2.0, 0.04)


func is_parryable_attack() -> bool:
	return (_state == BossState.CLEAVE and _state_timer > 0.24) or (_state == BossState.TELEGRAPH_CLEAVE and _state_timer < 0.14)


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
			AudioManager.play_sfx("boss_roar", -1.0, 0.06)
			if player_ref != null and player_ref.camera_rig != null:
				player_ref.camera_rig.add_shake(0.65)
		GameState.boss_updated.emit(true, "root_warden", hp, max_hp)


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
			_state_timer -= delta
			if _state_timer <= 0.0:
				_choose_next_attack()

		BossState.TELEGRAPH_SLAM:
			_telegraph_color = Color(1.0, 0.52, 0.18, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_execute_slam()

		BossState.SLAM:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 5.0)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_VOLLEY:
			_telegraph_color = Color(1.0, 0.28, 0.62, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_execute_volley()

		BossState.VOLLEY:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 5.0)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_CLEAVE:
			_telegraph_color = Color(1.0, 0.38, 0.25, 1.0)
			if absf(dx) > 16.0:
				_facing = signf(dx)
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.CLEAVE
				_state_timer = 0.44
				velocity.x = _facing * _dash_speed * spd_f * phase_speed
				AudioManager.play_sfx("slash_3", -2.0, 0.08)

		BossState.CLEAVE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 5.0)
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 84.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_cleave_damage, Vector2(_facing * 380.0, -280.0), enemy_id)
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.IDLE
				_state_timer = 0.45 / phase_speed

	move_and_slide()
	_check_contact_damage(62.0)
	queue_redraw()


func _choose_next_attack() -> void:
	var t_mult := 0.82 if _phase == 2 else 1.0
	AudioManager.play_sfx("telegraph_boss", -2.5, 0.05)
	var dist := absf(player_ref.global_position.x - global_position.x) if (player_ref != null and is_instance_valid(player_ref)) else 320.0
	# 0=slam, 1=volley, 2=cleave — close favors slam/cleave, far favors volley/cleave
	var weights: Array[float] = [0.28, 0.42, 0.30]
	if dist < 280.0:
		weights = [0.42, 0.16, 0.42]
	var choice := EnemyBase.pick_weighted_attack(weights, _pattern_idx)
	_pattern_idx = choice
	match choice:
		0:
			_state = BossState.TELEGRAPH_SLAM
			_state_timer = _telegraph_time * t_mult
		1:
			_state = BossState.TELEGRAPH_VOLLEY
			_state_timer = _telegraph_time * t_mult
		2:
			_state = BossState.TELEGRAPH_CLEAVE
			_state_timer = _telegraph_time * t_mult


func _execute_slam() -> void:
	_state = BossState.SLAM
	_state_timer = 0.35
	AudioManager.play_sfx("slam_impact", -1.0, 0.05)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.add_shake(0.58, Vector2.DOWN)
	# Dual ground shockwaves traveling left and right
	for dir in [-1.0, 1.0]:
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(dir * 38.0, -26.0)
		proj.velocity = Vector2(dir * _shockwave_speed * (1.2 if _phase == 2 else 1.0), 0.0)
		proj.damage = _slam_damage
		proj.source_id = enemy_id
		proj.radius = 22.0
		proj.life = 2.4
		proj.color = Color(1.0, 0.56, 0.22, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _execute_volley() -> void:
	_state = BossState.VOLLEY
	_state_timer = 0.3
	AudioManager.play_sfx("spirit_lance", -3.0, 0.1)
	var count := 5 if _phase == 2 else 3
	var origin := global_position + Vector2(0, -88.0)
	var base_dir := Vector2(_facing, -0.1)
	if player_ref != null:
		base_dir = ((player_ref.global_position + Vector2(0, -26)) - origin).normalized()
	for i in range(count):
		var spread := (float(i) - float(count - 1) * 0.5) * 0.24
		var dir := base_dir.rotated(spread)
		var proj := EnemyProjectile.new()
		proj.global_position = origin
		proj.velocity = dir * 420.0
		proj.damage = _thorn_damage
		proj.source_id = enemy_id
		proj.radius = 13.0
		proj.color = Color(1.0, 0.28, 0.62, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _enter_recover() -> void:
	_state = BossState.RECOVER
	_state_timer = _attack_cooldown * (0.72 if _phase == 2 else 1.0)


func _draw() -> void:
	var breath := sin(_anim_time * 3.0) * 4.0
	var core_col := Color(1.0, 0.30, 0.56, 1.0) if _phase == 2 else Color(1.0, 0.56, 0.20, 1.0)

	if _sprite != null and _sprite.texture != null:
		var base_s := 295.0 / maxf(_sprite.texture.get_size().y, 1.0)
		var facing_flip := -1.0 if _facing > 0.0 else 1.0 # Raw art faces left!
		apply_hit_visuals(_sprite, Vector2(base_s * facing_flip, base_s))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		_mat.set_shader_parameter("rage_tint", 0.52 if _phase == 2 else _telegraph_alpha * 0.30)
		_mat.set_shader_parameter("rim_color", core_col)
	if _core_light != null:
		_core_light.color = core_col
		_core_light.energy = (1.85 if _phase == 2 else 1.45) + sin(_anim_time * 5.0) * 0.18

	# Contact shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-96, 4), Vector2(-60, -10), Vector2(60, -10), Vector2(96, 4), Vector2(60, 12), Vector2(-60, 12)
	]), Color(0.0, 0.02, 0.05, 0.55))

	_draw_telegraph_ring(Vector2(0, -112 + breath), 108.0)
