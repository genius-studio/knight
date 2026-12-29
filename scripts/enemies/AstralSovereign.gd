class_name AstralSovereign
extends EnemyBase

enum BossState {
	IDLE,
	TELEGRAPH_COMBO,
	COMBO,
	TELEGRAPH_THRUST,
	THRUST,
	TELEGRAPH_LANCE,
	LANCE,
	TELEGRAPH_PLUNGE,
	PLUNGE,
	RECOVER,
}

var _state: BossState = BossState.IDLE
var _state_timer: float = 0.80
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _combo_step: int = 0
var _anim_time: float = 0.0
var _plunge_target_x: float = 1100.0
var _plunge_apex_reached: bool = false

var _move_speed: float = 195.0
var _dash_speed: float = 880.0
var _combo_damage: float = 24.0
var _thrust_damage: float = 26.0
var _lance_damage: float = 22.0
var _plunge_damage: float = 28.0
var _telegraph_time: float = 0.44
var _attack_cooldown: float = 1.05
var _sprite: Sprite2D
var _mat: ShaderMaterial
var _core_light: PointLight2D


func _ready() -> void:
	super._ready()
	hit_radius = 86.0
	body_height = 280.0
	boss_parries_required = 2
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(114, 184)
	col.shape = shape
	col.position = Vector2(0, -92)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_astral_sovereign.png", "res://assets/art/char_astral_sovereign_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 315.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(1.0, 0.84, 0.42, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.48)
	_mat.set_shader_parameter("rage_tint", 0.0)
	_mat.set_shader_parameter("rage_color", Color(1.0, 0.72, 0.24, 1.0))
	_mat.set_shader_parameter("emissive_boost", 1.04)
	_mat.set_shader_parameter("recolor_amount", 0.0)
	_mat.set_shader_parameter("breathe_amp", 0.020)
	_mat.set_shader_parameter("breathe_speed", 2.6)
	_sprite.material = _mat
	add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(192, 1.9)
	_core_light.color = Color(1.0, 0.82, 0.36, 1.0)
	_core_light.energy = 1.38
	_core_light.texture_scale = 3.8
	_core_light.position = Vector2(0, -124)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.16, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 195.0))
	_dash_speed = float(config.get("dash_speed", 880.0))
	_combo_damage = roundf(float(config.get("combo_damage", 24.0)) * dmg_scale)
	_thrust_damage = roundf(float(config.get("thrust_damage", 26.0)) * dmg_scale)
	_lance_damage = roundf(float(config.get("lance_damage", 22.0)) * dmg_scale)
	_plunge_damage = roundf(float(config.get("plunge_damage", 28.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.44))
	_attack_cooldown = float(config.get("attack_cooldown", 1.05))
	GameState.boss_updated.emit(true, "astral_sovereign", hp, max_hp)
	AudioManager.play_sfx("boss_roar", -1.5, 0.06)


func is_parryable_attack() -> bool:
	if _state == BossState.COMBO or (_state == BossState.TELEGRAPH_COMBO and _state_timer < 0.14):
		return true
	if _state == BossState.THRUST or (_state == BossState.TELEGRAPH_THRUST and _state_timer < 0.14):
		return true
	return false


func _on_staggered() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.65
	_combo_step = 0
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.06


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	super.take_damage(amount, knockback, is_crit, hit_info)
	if not _dead:
		if _phase == 1 and hp <= max_hp * EnemyBase.get_boss_phase_threshold(enemy_id):
			_phase = 2
			AudioManager.play_sfx("boss_roar", -0.5, 0.10)
			if _mat != null:
				_mat.set_shader_parameter("rage_tint", 0.42)
				_mat.set_shader_parameter("rim_color", Color(1.0, 0.92, 0.52, 1.0))
				_mat.set_shader_parameter("rim_strength", 0.72)
			if _core_light != null:
				_core_light.color = Color(1.0, 0.68, 0.24, 1.0)
				_core_light.energy = 1.9
			if player_ref != null and player_ref.camera_rig != null:
				player_ref.camera_rig.add_shake(0.55, Vector2.UP)
		GameState.boss_updated.emit(true, "astral_sovereign", hp, max_hp)


func _die() -> void:
	GameState.boss_updated.emit(false, "", 0.0, 1.0)
	super._die()


func _physics_process(delta: float) -> void:
	_anim_time += delta
	if _dead:
		return
	_process_base_timers(delta)
	if _sprite != null:
		# Painted sprite faces LEFT natively; flip_h when facing RIGHT
		_sprite.flip_h = (_facing > 0.0)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
	if not is_on_floor():
		velocity.y += (2200.0 if _state == BossState.PLUNGE else 1800.0) * delta

	var speed_mult := (1.22 if _phase == 2 else 1.0) * get_speed_factor()
	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		move_and_slide()
		queue_redraw()
		return
	if _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var dx := 0.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x

	match _state:
		BossState.IDLE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if absf(dx) > 16.0:
				_facing = signf(dx)
			velocity.x = lerpf(velocity.x, _facing * _move_speed * speed_mult, minf(1.0, delta * 5.0))
			_state_timer -= delta
			if _state_timer <= 0.0:
				_choose_next_attack()
			_check_contact_damage(66.0)

		BossState.TELEGRAPH_COMBO:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if absf(dx) > 12.0:
				_facing = signf(dx)
			_state_timer -= delta
			_telegraph_color = Color(1.0, 0.88, 0.42, 1.0)
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.25, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.COMBO
				_combo_step = 0
				_state_timer = 0.24
				velocity.x = _facing * 420.0 * speed_mult
				AudioManager.play_sfx("great_slash", -2.0, 0.06)

		BossState.COMBO:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, _facing * 160.0 * speed_mult, 600.0 * delta)
			if _damage_cooldown <= 0.0 and player_ref != null and absf(dx) < 126.0 and absf(player_ref.global_position.y - global_position.y) < 110.0:
				_damage_cooldown = 0.42
				player_ref.take_damage(_combo_damage, Vector2(_facing * 360.0, -240.0), enemy_id)
			if _state_timer <= 0.0:
				if _combo_step == 0:
					_combo_step = 1
					if absf(dx) > 10.0:
						_facing = signf(dx)
					_state_timer = 0.26
					velocity.x = _facing * 520.0 * speed_mult
					AudioManager.play_sfx("slash_3", -2.0, 0.08)
				else:
					_enter_recover()

		BossState.TELEGRAPH_THRUST:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if absf(dx) > 12.0:
				_facing = signf(dx)
			_state_timer -= delta
			_telegraph_color = Color(1.0, 0.72, 0.28, 1.0)
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.25, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.THRUST
				_state_timer = 0.36
				velocity.x = _facing * _dash_speed * speed_mult
				AudioManager.play_sfx("dash", -1.5, 0.04)

		BossState.THRUST:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and absf(dx) < 105.0 and absf(player_ref.global_position.y - global_position.y) < 105.0:
				_damage_cooldown = 0.55
				player_ref.take_damage(_thrust_damage, Vector2(_facing * 440.0, -280.0), enemy_id)
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_LANCE:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if absf(dx) > 12.0:
				_facing = signf(dx)
			_state_timer -= delta
			_telegraph_color = Color(1.0, 0.94, 0.58, 1.0)
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_execute_lance_volley()

		BossState.LANCE:
			_telegraph_alpha = 0.0
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_recover()

		BossState.TELEGRAPH_PLUNGE:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			_telegraph_color = Color(1.0, 0.58, 0.22, 1.0)
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.25, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.PLUNGE
				_plunge_apex_reached = false
				_plunge_target_x = player_ref.global_position.x if (player_ref != null and is_instance_valid(player_ref)) else global_position.x
				velocity = Vector2(clampf((_plunge_target_x - global_position.x) * 2.2, -560.0, 560.0), -980.0)
				_state_timer = 1.25
				AudioManager.play_sfx("jump", -1.5, 0.05)

		BossState.PLUNGE:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			if velocity.y > 0.0 and not _plunge_apex_reached:
				_plunge_apex_reached = true
				velocity.x = 0.0
				velocity.y = 1150.0
			if (_plunge_apex_reached and is_on_floor()) or _state_timer <= 0.0:
				_execute_plunge_slam()
				_enter_recover()

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.IDLE
				_state_timer = _attack_cooldown * (0.78 if _phase == 2 else 1.0)

	move_and_slide()
	queue_redraw()


func _choose_next_attack() -> void:
	var t_mult := 0.84 if _phase == 2 else 1.0
	var dist := absf(player_ref.global_position.x - global_position.x) if (player_ref != null and is_instance_valid(player_ref)) else 320.0
	# 0=combo, 1=thrust, 2=lance, 3=plunge (phase 2)
	var weights: Array[float] = [0.16, 0.34, 0.26, 0.24]
	if dist < 280.0:
		weights = [0.46, 0.24, 0.14, 0.16]
	if _phase < 2:
		weights[3] = 0.0
	var idx := EnemyBase.pick_weighted_attack(weights, _pattern_idx)
	_pattern_idx = idx
	match idx:
		0:
			_state = BossState.TELEGRAPH_COMBO
			_state_timer = _telegraph_time * t_mult
			AudioManager.play_sfx("telegraph_melee", -2.5, 0.05)
		1:
			_state = BossState.TELEGRAPH_THRUST
			_state_timer = _telegraph_time * t_mult
			AudioManager.play_sfx("telegraph_boss", -2.0, 0.05)
		2:
			_state = BossState.TELEGRAPH_LANCE
			_state_timer = _telegraph_time * t_mult
			AudioManager.play_sfx("telegraph_ranged", -2.5, 0.06)
		3:
			_state = BossState.TELEGRAPH_PLUNGE
			_state_timer = _telegraph_time * t_mult * 1.10
			AudioManager.play_sfx("telegraph_heavy", -1.5, 0.05)


func _execute_lance_volley() -> void:
	_state = BossState.LANCE
	_state_timer = 0.36
	AudioManager.play_sfx("spirit_lance", -2.0, 0.06)
	var count := 5 if _phase == 2 else 3
	var base_ang := 0.0 if _facing > 0.0 else PI
	if player_ref != null and is_instance_valid(player_ref):
		base_ang = (player_ref.global_position + Vector2(0, -36) - (global_position + Vector2(0, -108))).angle()
	for i in range(count):
		var frac := (float(i) / maxf(1.0, float(count - 1))) - 0.5
		var ang := base_ang + frac * (0.72 if _phase == 2 else 0.48)
		var p := EnemyProjectile.new()
		p.damage = _lance_damage
		p.source_id = enemy_id
		p.player_ref = player_ref
		p.color = Color(1.0, 0.86, 0.38, 1.0)
		p.velocity = Vector2(cos(ang), sin(ang)) * 520.0
		p.global_position = global_position + Vector2(_facing * 42.0, -108.0)
		if fx_container != null:
			fx_container.add_child(p)
		else:
			get_parent().add_child(p)


func _execute_plunge_slam() -> void:
	AudioManager.play_sfx("slam_impact", -0.5, 0.04)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.add_shake(0.72, Vector2.DOWN)
		if absf(player_ref.global_position.x - global_position.x) < 150.0 and absf(player_ref.global_position.y - global_position.y) < 110.0:
			player_ref.take_damage(_plunge_damage, Vector2(signf(player_ref.global_position.x - global_position.x) * 460.0, -320.0), enemy_id)
	for dir in [-1.0, 1.0]:
		var proj := EnemyProjectile.new()
		proj.damage = _lance_damage
		proj.source_id = enemy_id
		proj.player_ref = player_ref
		proj.color = Color(1.0, 0.78, 0.30, 1.0)
		proj.velocity = Vector2(dir * 520.0, 0.0)
		proj.global_position = global_position + Vector2(dir * 48.0, -24.0)
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _enter_recover() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.42 if _phase == 2 else 0.56


func _draw() -> void:
	# Phase 2 radiant astral wing arcs & spinning outer halo ring (bespoke sprite already owns the helm halo)
	if _phase == 2:
		var halo_c := Vector2(8.0 * (-_facing), -262.0)
		var halo_r := 52.0 + sin(_anim_time * 3.0) * 3.0
		draw_arc(halo_c, halo_r, -_anim_time * 1.1, -_anim_time * 1.1 + PI * 1.3, 24, Color(1.0, 0.92, 0.56, 0.52), 2.2, true)
		var flap := sin(_anim_time * 5.2) * 0.14
		for side in [-1.0, 1.0]:
			var pts := PackedVector2Array([
				Vector2(side * 22.0, -118.0),
				Vector2(side * 124.0, -196.0 + flap * 45.0),
				Vector2(side * 172.0, -148.0 + flap * 32.0),
				Vector2(side * 96.0, -96.0),
			])
			draw_colored_polygon(pts, Color(1.0, 0.84, 0.34, 0.24))
			draw_polyline(pts, Color(1.0, 0.94, 0.62, 0.68), 2.2, true)

	# Golden parryable 4-point star glint during wind-ups AND active parryable frames
	if _telegraph_alpha > 0.05 or can_be_parried():
		var g_alpha := maxf(_telegraph_alpha, 0.88 if can_be_parried() else 0.0)
		var glint_c := Vector2(_facing * 64.0, -114.0)
		var sz := 16.0 + g_alpha * 18.0
		var col := Color(_telegraph_color.r, _telegraph_color.g, _telegraph_color.b, g_alpha)
		if can_be_parried():
			draw_arc(Vector2(0, -108.0), 68.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.36, 0.68), 3.0, true)
		draw_line(glint_c + Vector2(-sz, 0), glint_c + Vector2(sz, 0), col, 3.0)
		draw_line(glint_c + Vector2(0, -sz), glint_c + Vector2(0, sz), col, 3.0)
		draw_circle(glint_c, 6.0 * g_alpha, Color(1.0, 0.98, 0.88, g_alpha))
