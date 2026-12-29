class_name VoidReaver
extends EnemyBase

enum State { PATROL, BLINK, TELEGRAPH_REAP, REAP, TELEGRAPH_THROW, THROW, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.72
var _facing: float = -1.0
var _anim_t: float = 0.0
var _pattern_idx: int = 0

var _move_speed: float = 185.0
var _reap_speed: float = 760.0
var _reap_damage: float = 24.0
var _scythe_damage: float = 19.0
var _telegraph_time: float = 0.46
var _attack_cooldown: float = 1.45
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	hit_radius = 54.0
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 22.0
	shape.height = 84.0
	col.shape = shape
	col.position = Vector2(0, -56)
	add_child(col)
	if ResourceLoader.exists("res://assets/art/char_void_reaver.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_void_reaver.png", "res://assets/art/char_void_reaver_n.png")
		if tex != null:
			_sprite.texture = tex
			var s := 178.0 / maxf(tex.get_size().y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -tex.get_size().y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.78, 0.46, 1.0, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.56)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 185.0))
	_reap_speed = float(config.get("reap_speed", 760.0))
	_reap_damage = roundf(float(config.get("reap_damage", 24.0)) * dmg_scale)
	_scythe_damage = roundf(float(config.get("scythe_damage", 19.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.46))
	_attack_cooldown = float(config.get("attack_cooldown", 1.45))


func is_parryable_attack() -> bool:
	return _state == State.REAP or (_state == State.TELEGRAPH_REAP and _state_timer < 0.15)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.65
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.20


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_t += delta
	_process_base_timers(delta)
	velocity.y += 1650.0 * delta
	var spd_f := get_speed_factor()

	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 960.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var p_pos := player_ref.global_position if (player_ref != null and is_instance_valid(player_ref)) else global_position
	var dx := p_pos.x - global_position.x
	var dist := global_position.distance_to(p_pos)
	var max_x := 2180.0
	if player_ref != null and player_ref.camera_rig != null:
		max_x = maxf(400.0, player_ref.camera_rig.room_bounds.size.x - 100.0)

	match _state:
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			modulate.a = 1.0
			_state_timer -= delta
			if absf(dx) > 16.0:
				_facing = signf(dx)
			if is_on_floor() and not _has_floor_ahead(_facing):
				velocity.x = 0.0
			velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 5.2))
			if _state_timer <= 0.0 and dist < 640.0:
				_pattern_idx = (_pattern_idx + 1) % 2
				if _pattern_idx == 0:
					_state = State.BLINK
					_state_timer = 0.24
				else:
					_state = State.TELEGRAPH_THROW
					_state_timer = _telegraph_time
					_telegraph_color = Color(0.76, 0.48, 1.0, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -3.0, 0.04, 0.94)
			_check_contact_damage(54.0)

		State.BLINK:
			velocity.x = 0.0
			_state_timer -= delta
			modulate.a = maxf(0.20, _state_timer / 0.24)
			if _state_timer <= 0.0:
				modulate.a = 1.0
				var p_face := player_ref.facing if (player_ref != null and "facing" in player_ref) else 1.0
				var cands: Array[Vector2] = [
					Vector2(clampf(p_pos.x - p_face * 150.0, 100.0, max_x), p_pos.y),
					Vector2(clampf(p_pos.x + p_face * 150.0, 100.0, max_x), p_pos.y),
					Vector2(clampf(p_pos.x - p_face * 100.0, 100.0, max_x), p_pos.y - 48.0),
					Vector2(clampf(p_pos.x, 100.0, max_x), p_pos.y),
				]
				var res := find_safe_teleport_position(cands, 22.0, 84.0, -56.0)
				global_position = res["pos"]
				_facing = 1.0 if p_pos.x >= global_position.x else -1.0
				DebugLogger.log_event("enemy_teleport", {
					"enemy": enemy_id, "ok": bool(res["ok"]),
					"blocked": int(res["blocked_count"]),
					"pos": [roundi(global_position.x), roundi(global_position.y)],
				})
				_state = State.TELEGRAPH_REAP
				_state_timer = _telegraph_time
				_telegraph_color = Color(1.0, 0.88, 0.42, 1.0)
				AudioManager.play_sfx("telegraph_heavy", -2.5, 0.06)

		State.TELEGRAPH_REAP:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.REAP
				_state_timer = 0.28
				_telegraph_alpha = 0.0
				velocity.x = _facing * _reap_speed * spd_f
				AudioManager.play_sfx("slash_3", -2.2, 0.04, 0.94)

		State.REAP:
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -56.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 78.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_reap_damage, Vector2(_facing * 410.0, -240.0), enemy_id)
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.62

		State.TELEGRAPH_THROW:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.THROW
				_state_timer = 0.32
				_telegraph_alpha = 0.0
				_throw_boomerang_scythe()

		State.THROW:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.56

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL
				_state_timer = _attack_cooldown

	move_and_slide()
	queue_redraw()


func _throw_boomerang_scythe() -> void:
	var scythe := EnemyProjectile.new()
	scythe.source_id = enemy_id
	scythe.global_position = global_position + Vector2(_facing * 36.0, -54.0)
	scythe.velocity = Vector2(_facing * 590.0, 0.0)
	scythe.boomerang_owner = self
	scythe.boomerang_delay = 0.55
	scythe.damage = _scythe_damage
	scythe.radius = 18.0
	scythe.life = 3.8
	scythe.color = Color(0.84, 0.44, 1.0, 1.0)
	scythe.player_ref = player_ref
	if fx_container != null:
		fx_container.add_child(scythe)
	else:
		get_parent().add_child(scythe)
	AudioManager.play_sfx("slash_2", -2.5, 0.04, 0.9)


func _draw() -> void:
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		if is_parryable_attack():
			_draw_telegraph_ring(Vector2(_facing * 32.0, -60.0), 54.0)
		elif _telegraph_alpha > 0.05:
			_draw_telegraph_ring(Vector2(0.0, -60.0), 58.0)
		_draw_health_bar(-156.0, 88.0)
		return
	var c := Vector2(0.0, -60.0 + sin(_anim_t * 3.0) * 3.0)
	var flash := _flash_timer
	var cloak_col := Color(0.12, 0.06, 0.22, 0.98).lerp(Color.WHITE, flash * 0.85)
	var violet := Color(0.76, 0.44, 1.0, 0.95)
	var gold := Color(1.0, 0.84, 0.42, 0.92)

	# Tall hooded astral reaper cloak + glowing scythe crescent
	var robe := PackedVector2Array([
		c + Vector2(-18, -46), c + Vector2(18, -46), c + Vector2(30, 56), c + Vector2(0, 46), c + Vector2(-30, 56)
	])
	draw_colored_polygon(robe, cloak_col)
	draw_polyline(robe, violet, 2.4, true)
	draw_circle(c + Vector2(_facing * 5.0, -32.0), 4.0, gold)
	# Sweeping astral scythe
	draw_line(c + Vector2(-_facing * 18.0, 32.0), c + Vector2(_facing * 42.0, -48.0), gold, 3.6, true)
	draw_arc(c + Vector2(_facing * 26.0, -32.0), 34.0, -1.2 if _facing > 0.0 else PI - 0.6, 0.8 if _facing > 0.0 else PI + 1.2, 20, violet, 5.0, true)

	if is_parryable_attack():
		_draw_telegraph_ring(c + Vector2(_facing * 32.0, 0.0), 54.0)
	elif _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 58.0)
	_draw_health_bar(-134.0, 88.0)
