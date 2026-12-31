class_name ThornCrawler
extends EnemyBase

enum State { PATROL, TELEGRAPH, ROLL, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _cd_timer: float = 0.55
var _spin_ang: float = 0.0
var _facing: float = -1.0

var _move_speed: float = 115.0
var _roll_speed: float = 540.0
var _attack_damage: float = 16.0
var _telegraph_time: float = 0.44
var _attack_cooldown: float = 1.95
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	collision_mask = 1
	hit_radius = 36.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	col.shape = shape
	col.position = Vector2(0, -24)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_thorn_crawler.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_thorn_crawler.png", "res://assets/art/char_thorn_crawler_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 88.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.position = Vector2(0, -26)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.76, 0.94, 0.48, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.50)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 115.0))
	_roll_speed = float(config.get("roll_speed", 540.0))
	_attack_damage = roundf(float(config.get("attack_damage", 16.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.44))
	_attack_cooldown = float(config.get("attack_cooldown", 1.95))


func is_parryable_attack() -> bool:
	return _state == State.ROLL or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _knockback_resistance() -> float:
	return 0.72 if _state == State.ROLL else 1.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1650.0 * delta
	var spd_f := get_speed_factor()

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var dx := 0.0
	var dy := 999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dy = absf(player_ref.global_position.y - global_position.y)

	match _state:
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if is_on_wall() or _guard_patrol_ledge():
				if is_on_wall():
					_facing *= -1.0
			velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 8.0))
			if can_detect_player(460.0) and dy < 110.0 and _cd_timer <= 0.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_facing = 1.0 if dx >= 0.0 else -1.0
				_state = State.TELEGRAPH
				_state_timer = _telegraph_time
				_telegraph_color = Color(1.0, 0.84, 0.36, 1.0)
				AudioManager.play_sfx("telegraph_melee", -4.2, 0.04, 0.82)

		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			_spin_ang += _facing * delta * 8.0
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.ROLL
				_state_timer = 0.72
				velocity.x = _facing * _roll_speed * spd_f
				AudioManager.play_sfx("slash_1", -4.0, 0.04, 0.78)

		State.ROLL:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			_spin_ang += _facing * delta * 18.0
			velocity.x = _facing * _roll_speed * spd_f
			if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 46.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_attack_damage, Vector2(_facing * 360.0, -200.0), enemy_id)
			if is_on_wall() or _state_timer <= 0.0:
				if is_on_wall():
					AudioManager.play_sfx("land_thud", -3.5, 0.06, 0.85)
				_spawn_hit_sparks(global_position + Vector2(_facing * 18.0, -20.0), Color(0.92, 0.72, 0.42))
				EnemyBase.release_attack_token(self)
				_state = State.RECOVER
				_state_timer = 0.56
				_cd_timer = _attack_cooldown
				velocity.x = -_facing * 110.0

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 880.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	_check_contact_damage(36.0)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0.0, -22.0)
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -26.0))
		if _state == State.ROLL or _state == State.TELEGRAPH:
			_sprite.rotation += _spin_ang
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		if _telegraph_alpha > 0.05 or is_parryable_attack():
			_draw_telegraph_ring(c, 30.0)
		_draw_health_bar(-72.0, 50.0)
		return
	var flash := _flash_timer
	var shell_col := Color(0.24, 0.36, 0.22, 0.98).lerp(Color.WHITE, flash * 0.85)
	var rim_col := Color(0.76, 0.92, 0.48, 0.92)

	if _state == State.ROLL or _state == State.TELEGRAPH:
		# Curled spinning armored thorn wheel
		draw_set_transform(c, _spin_ang, Vector2.ONE)
		draw_circle(Vector2.ZERO, 22.0, shell_col)
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 20, rim_col, 2.2, true)
		for i in range(8):
			var a := float(i) * (TAU / 8.0)
			var p1 := Vector2(cos(a - 0.16), sin(a - 0.16)) * 20.0
			var p2 := Vector2(cos(a + 0.16), sin(a + 0.16)) * 20.0
			var tip := Vector2(cos(a), sin(a)) * 31.0
			draw_colored_polygon(PackedVector2Array([p1, tip, p2]), rim_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Patrol posture: armored dome beetle with forward horn & dorsal spikes
		var dome := PackedVector2Array([
			c + Vector2(-24, 14), c + Vector2(-18, -14), c + Vector2(0, -22), c + Vector2(18, -14), c + Vector2(24, 14)
		])
		draw_colored_polygon(dome, shell_col)
		draw_polyline(dome, rim_col, 2.2, true)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(_facing * 18, 4), c + Vector2(_facing * 36, -6), c + Vector2(_facing * 20, -10)
		]), rim_col)
		draw_circle(c + Vector2(_facing * 12, 2), 3.0, Color(1.0, 0.78, 0.30, 1.0))

	if is_parryable_attack():
		_draw_telegraph_ring(c, 30.0)
	_draw_health_bar(-72.0, 50.0)
