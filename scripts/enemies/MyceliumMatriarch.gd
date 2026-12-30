class_name MyceliumMatriarch
extends EnemyBase

enum BossState { HOVER, TELEGRAPH_VOLLEY, VOLLEY, TELEGRAPH_SWEEP, SWEEP, TELEGRAPH_RAIN, RAIN, RECOVER }

var _state: BossState = BossState.HOVER
var _state_timer: float = 0.90
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _anim_time: float = 0.0
var _rain_drops_left: int = 0
var _rain_tick: float = 0.0

var _move_speed: float = 165.0
var _sweep_speed: float = 780.0
var _spore_damage: float = 18.0
var _sweep_damage: float = 24.0
var _bomb_damage: float = 20.0
var _telegraph_time: float = 0.56
var _attack_cooldown: float = 1.28
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null
var _core_light: PointLight2D
var _sweep_y: float = 825.0


func _ready() -> void:
	super._ready()
	collision_mask = 0 # Hovering fungal-lantern brood queen
	hit_radius = 84.0
	body_height = 250.0
	boss_parries_required = 2
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 60.0
	col.shape = shape
	col.position = Vector2(0, -48)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_mycelium_matriarch.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_mycelium_matriarch.png", "res://assets/art/char_mycelium_matriarch_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 270.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.46, 1.0, 0.78, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.55)
		_sprite.material = _mat
		add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(224, 1.9)
	_core_light.color = Color(0.44, 0.98, 0.76, 1.0)
	_core_light.energy = 1.55
	_core_light.texture_scale = 3.8
	_core_light.position = Vector2(0, -56)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 165.0))
	_sweep_speed = float(config.get("sweep_speed", 780.0))
	_spore_damage = roundf(float(config.get("spore_damage", 18.0)) * dmg_scale)
	_sweep_damage = roundf(float(config.get("sweep_damage", 24.0)) * dmg_scale)
	_bomb_damage = roundf(float(config.get("bomb_damage", 20.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.56))
	_attack_cooldown = float(config.get("attack_cooldown", 1.28))
	GameState.boss_updated.emit(true, "mycelium_matriarch", hp, max_hp)
	AudioManager.play_sfx("boss_roar", -2.0, 0.04, 0.94)


func is_parryable_attack() -> bool:
	return _state == BossState.SWEEP or (_state == BossState.TELEGRAPH_SWEEP and _state_timer < 0.16)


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
			AudioManager.play_sfx("boss_roar", -0.8, 0.10)
			if _core_light != null:
				_core_light.color = Color(0.92, 0.48, 1.0, 1.0)
				_core_light.energy = 1.95
			if _mat != null:
				_mat.set_shader_parameter("rage_tint", 0.36)
				_mat.set_shader_parameter("rage_color", Color(0.86, 0.42, 1.0, 1.0))
			if player_ref != null and player_ref.camera_rig != null:
				player_ref.camera_rig.add_shake(0.68)
		GameState.boss_updated.emit(true, "mycelium_matriarch", hp, max_hp)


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
	var spd_f := get_speed_factor()
	var p_mult := 1.24 if _phase == 2 else 1.0

	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, sin(_anim_time * 2.4) * 6.0 - 44.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var p_pos := player_ref.global_position if (player_ref != null and is_instance_valid(player_ref)) else Vector2(800.0, 860.0)
	var dx := p_pos.x - global_position.x
	var min_x := 220.0
	var max_x := 1960.0
	if player_ref != null and player_ref.camera_rig != null:
		max_x = maxf(600.0, player_ref.camera_rig.room_bounds.size.x - 240.0)

	match _state:
		BossState.HOVER:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			_state_timer -= delta
			if absf(dx) > 20.0:
				_facing = signf(dx)
			var hover_pos := Vector2(clampf(p_pos.x - _facing * 190.0, min_x, max_x), 755.0 + sin(_anim_time * 2.1) * 28.0)
			velocity = velocity.lerp((hover_pos - global_position).limit_length(1.0) * _move_speed * p_mult * spd_f, minf(1.0, delta * 3.2))
			if _state_timer <= 0.0:
				var dist := absf(dx)
				# 0=volley, 1=sweep, 2=rain — close favors sweep/volley, far favors rain/volley
				var weights: Array[float] = [0.32, 0.30, 0.38]
				if dist < 280.0:
					weights = [0.34, 0.46, 0.20]
				_pattern_idx = EnemyBase.pick_weighted_attack(weights, _pattern_idx)
				if _pattern_idx == 0:
					_state = BossState.TELEGRAPH_VOLLEY
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(0.46, 1.0, 0.78, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -2.8, 0.04, 0.9)
				elif _pattern_idx == 1:
					_state = BossState.TELEGRAPH_SWEEP
					_state_timer = _telegraph_time * 1.05 / p_mult
					_telegraph_color = Color(1.0, 0.88, 0.42, 1.0)
					AudioManager.play_sfx("telegraph_boss", -2.5, 0.04)
				else:
					_state = BossState.TELEGRAPH_RAIN
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(0.86, 0.56, 1.0, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -2.5, 0.08)

		BossState.TELEGRAPH_VOLLEY:
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 6.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.VOLLEY
				_state_timer = 0.35
				_telegraph_alpha = 0.0
				_fire_spore_fan(p_pos)

		BossState.VOLLEY:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.RECOVER
				_state_timer = 0.45 / p_mult

		BossState.TELEGRAPH_SWEEP:
			_sweep_y = clampf(p_pos.y - 12.0, 520.0, 855.0)
			velocity = velocity.lerp(Vector2(0.0, (_sweep_y - global_position.y) * 5.5), minf(1.0, delta * 7.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.SWEEP
				_state_timer = 0.72
				_telegraph_alpha = 0.0
				if absf(dx) > 10.0:
					_facing = signf(dx)
				velocity = Vector2(_facing * _sweep_speed * p_mult * spd_f, 0.0)
				AudioManager.play_sfx("slash_3", -2.0, 0.04, 0.92)

		BossState.SWEEP:
			_state_timer -= delta
			velocity.y = (_sweep_y - global_position.y) * 5.0
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -48.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 112.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_sweep_damage, Vector2(_facing * 420.0, -240.0), enemy_id)
			if _state_timer <= 0.0 or global_position.x < min_x - 40.0 or global_position.x > max_x + 40.0:
				_state = BossState.RECOVER
				_state_timer = 0.38 / p_mult

		BossState.TELEGRAPH_RAIN:
			var top_pos := Vector2(clampf(p_pos.x, min_x + 120.0, max_x - 120.0), 430.0)
			velocity = velocity.lerp((top_pos - global_position) * 4.0, minf(1.0, delta * 5.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.RAIN
				_rain_drops_left = 5 if _phase == 2 else 4
				_rain_tick = 0.0
				_telegraph_alpha = 0.0
				velocity = Vector2(_facing * 260.0 * p_mult * spd_f, 0.0)
				# Close-range spore pulse punishes camping directly beneath her
				if player_ref != null and global_position.distance_to(player_ref.global_position) <= 220.0:
					_drop_lantern_bomb()

		BossState.RAIN:
			_rain_tick -= delta
			if _rain_tick <= 0.0 and _rain_drops_left > 0:
				_rain_tick = 0.22 if _phase == 2 else 0.28
				_rain_drops_left -= 1
				_drop_lantern_bomb()
			if _rain_drops_left <= 0:
				_state = BossState.RECOVER
				_state_timer = 0.38 / p_mult

		BossState.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 960.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.HOVER
				_state_timer = _attack_cooldown / p_mult

	global_position.x = clampf(global_position.x, min_x - 40.0, max_x + 40.0)
	global_position.y = clampf(global_position.y, 380.0, 855.0)
	move_and_slide()
	_check_contact_damage(66.0)
	queue_redraw()


func _fire_spore_fan(p_pos: Vector2) -> void:
	var origin := global_position + Vector2(0.0, -34.0)
	var base_ang := (p_pos + Vector2(0.0, -32.0) - origin).angle()
	var offs: Array[float] = [-0.46, -0.23, 0.0, 0.23, 0.46]
	for off in offs:
		var ang := base_ang + off
		var proj := EnemyProjectile.new()
		proj.global_position = origin
		proj.velocity = Vector2(cos(ang), sin(ang)) * 470.0
		proj.damage = _spore_damage
		proj.source_id = enemy_id
		proj.color = Color(0.46, 1.0, 0.72, 1.0) if _phase == 1 else Color(0.86, 0.48, 1.0, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)
	if absf(p_pos.x - global_position.x) < 260.0:
		var down_offs: Array[float] = [-0.22, 0.0, 0.22]
		for doff in down_offs:
			var dang := (PI * 0.5) + doff
			var dproj := EnemyProjectile.new()
			dproj.global_position = origin
			dproj.velocity = Vector2(cos(dang), sin(dang)) * 430.0
			dproj.damage = _spore_damage
			dproj.source_id = enemy_id
			dproj.color = Color(0.56, 1.0, 0.78, 1.0)
			dproj.player_ref = player_ref
			if fx_container != null:
				fx_container.add_child(dproj)
			else:
				get_parent().add_child(dproj)
	if _phase == 2:
		var w_dirs: Array[float] = [-1.0, 1.0]
		for wd in w_dirs:
			var wisp := EnemyProjectile.new()
			wisp.global_position = origin + Vector2(wd * 52.0, -32.0)
			wisp.velocity = Vector2(wd * 220.0, -140.0)
			wisp.homing_strength = 2.6
			wisp.damage = roundf(_spore_damage * 0.9)
			wisp.source_id = enemy_id
			wisp.color = Color(1.0, 0.72, 0.36, 1.0)
			wisp.life = 4.2
			wisp.player_ref = player_ref
			if fx_container != null:
				fx_container.add_child(wisp)
			else:
				get_parent().add_child(wisp)


func _drop_lantern_bomb() -> void:
	var bomb := EnemyProjectile.new()
	bomb.global_position = global_position + Vector2(randf_range(-24.0, 24.0), -8.0)
	var vx := clampf((player_ref.global_position.x - global_position.x) * 1.1, -240.0, 240.0) + randf_range(-35.0, 35.0) if (player_ref != null and is_instance_valid(player_ref)) else randf_range(-110.0, 110.0)
	bomb.velocity = Vector2(vx, -40.0)
	bomb.gravity_y = 640.0
	bomb.damage = _bomb_damage
	bomb.source_id = enemy_id
	bomb.radius = 15.0
	bomb.color = Color(0.98, 0.80, 0.34, 1.0) if _phase == 1 else Color(1.0, 0.44, 0.88, 1.0)
	bomb.player_ref = player_ref
	if fx_container != null:
		fx_container.add_child(bomb)
	else:
		get_parent().add_child(bomb)


func _draw() -> void:
	var c := Vector2(0.0, -56.0 + sin(_anim_time * 2.4) * 5.0)
	if _sprite == null:
		var flash := _flash_timer
		var cap_col := (Color(0.14, 0.44, 0.46, 0.96) if _phase == 1 else Color(0.36, 0.16, 0.56, 0.96)).lerp(Color.WHITE, flash * 0.85)
		var rim_col := Color(0.56, 1.0, 0.82, 0.95) if _phase == 1 else Color(0.96, 0.56, 1.0, 0.96)
		var gold := Color(0.98, 0.86, 0.48, 0.92)

		# 6 swaying bioluminescent brood tendrils beneath cap
		for ti in range(6):
			var bx := -52.0 + float(ti) * 20.8
			var pts := PackedVector2Array()
			for si in range(6):
				var t := float(si) / 5.0
				var wx := bx + sin(_anim_time * 3.0 + float(ti) * 0.85 + t * 2.6) * (10.0 + t * 18.0)
				pts.append(c + Vector2(wx, 18.0 + t * 94.0))
			draw_polyline(pts, rim_col.darkened(0.15), 3.6, true)
			draw_circle(pts[5], 5.5, gold)

		# Majestic royal fungal dome cap with glowing crown ribs
		var cap_pts := PackedVector2Array()
		for i in range(17):
			var a := PI + float(i) / 16.0 * PI
			cap_pts.append(c + Vector2(cos(a) * 86.0, sin(a) * 56.0))
		cap_pts.append(c + Vector2(72.0, 14.0))
		cap_pts.append(c + Vector2(0.0, 26.0))
		cap_pts.append(c + Vector2(-72.0, 14.0))
		draw_colored_polygon(cap_pts, cap_col)
		draw_polyline(cap_pts, rim_col, 3.0, true)

		# Crown spires & glowing eyes beneath hood
		for sx in [-44.0, -18.0, 18.0, 44.0]:
			draw_circle(c + Vector2(sx, -24.0 + absf(sx) * 0.16), 8.0, gold)
		draw_circle(c + Vector2(0.0, -12.0), 16.0, Color(0.56, 1.0, 0.88, 0.30))
		draw_circle(c + Vector2(0.0, -12.0), 9.0, Color(1.0, 0.96, 0.80, 0.98))
		draw_circle(c + Vector2(_facing * 18.0, 10.0), 5.0, gold)
		draw_circle(c + Vector2(_facing * 4.0, 12.0), 4.2, gold)

	if _state == BossState.TELEGRAPH_SWEEP or _state == BossState.SWEEP:
		_draw_telegraph_ring(c + Vector2(_facing * 42.0, 0.0), 68.0)
	elif _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 74.0)
