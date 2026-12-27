class_name FrostLancer
extends EnemyBase

enum State { PATROL, TELEGRAPH, LUNGE, BACKSTEP, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _cd_timer: float = 0.5
var _facing: float = -1.0
var _move_speed: float = 175.0
var _lunge_speed: float = 690.0
var _attack_damage: float = 17.0
var _telegraph_time: float = 0.44
var _attack_cooldown: float = 1.65
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 16.0
	shape.height = 58.0
	col.shape = shape
	col.position = Vector2(0, -40)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_frost_lancer.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_frost_lancer.png", "res://assets/art/char_frost_lancer_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 106.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.62, 0.94, 1.0, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.56)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 175.0))
	_lunge_speed = float(config.get("lunge_speed", 690.0))
	_attack_damage = roundf(float(config.get("attack_damage", 17.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.44))
	_attack_cooldown = float(config.get("attack_cooldown", 1.65))


func is_parryable_attack() -> bool:
	return _state == State.LUNGE or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1650.0 * delta
	var spd_f := get_speed_factor()

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 960.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var dx := 0.0
	var dist := 9999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = global_position.distance_to(player_ref.global_position)

	match _state:
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if is_on_wall():
				_facing *= -1.0
			_guard_patrol_ledge()
			if can_detect_player(460.0) and absf(dx) > 12.0:
				_facing = signf(dx)
				if dist < 320.0 and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 110.0 and EnemyBase.try_acquire_attack_token(self, 1.30):
					_state = State.TELEGRAPH
					_state_timer = _telegraph_time
					_telegraph_color = Color(0.72, 0.96, 1.0, 1.0)
					AudioManager.play_sfx("telegraph_melee", -3.8, 0.16)
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 7.0))
			else:
				velocity.x = lerpf(velocity.x, _facing * _move_speed * 0.6 * spd_f, minf(1.0, delta * 6.0))
			_check_contact_damage(40.0)

		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.LUNGE
				_state_timer = 0.24
				_telegraph_alpha = 0.0
				velocity.x = _facing * _lunge_speed * spd_f
				AudioManager.play_sfx("slash_2", -3.2, 0.20)

		State.LUNGE:
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 64.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_attack_damage, Vector2(_facing * 360.0, -180.0), enemy_id)
			if _state_timer <= 0.0:
				_state = State.BACKSTEP
				_state_timer = 0.26
				velocity = Vector2(-_facing * 290.0, -240.0)

		State.BACKSTEP:
			_state_timer -= delta
			if _state_timer <= 0.0:
				EnemyBase.release_attack_token(self)
				_state = State.RECOVER
				_state_timer = 0.36
				_cd_timer = _attack_cooldown

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 980.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0.0, -40.0)
	var flash := _flash_timer
	var ice := Color(0.58, 0.92, 1.0, 0.96).lerp(Color.WHITE, flash * 0.85)
	var coat := Color(0.14, 0.28, 0.44, 0.98).lerp(Color.WHITE, flash * 0.8)
	var f := _facing
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		if _state == State.TELEGRAPH and _telegraph_alpha > 0.1:
			draw_line(c + Vector2(f * 54.0, 2.0), c + Vector2(f * 180.0, 2.0), Color(0.76, 0.98, 1.0, _telegraph_alpha * 0.72), 2.5)
		if is_parryable_attack():
			_draw_telegraph_ring(c + Vector2(f * 42.0, 2.0), 28.0)
		_draw_health_bar(-108.0, 52.0)
		return

	# Slender frost-knight silhouette + long ice lance
	var body := PackedVector2Array([c + Vector2(-12, -26), c + Vector2(12, -26), c + Vector2(16, 36), c + Vector2(-16, 36)])
	draw_colored_polygon(body, coat)
	draw_polyline(body, ice, 2.0, true)
	draw_circle(c + Vector2(0.0, -32.0), 10.0, ice)
	draw_line(c + Vector2(-f * 10.0, 2.0), c + Vector2(f * 58.0, 2.0), ice, 4.0, true)
	if _state == State.TELEGRAPH and _telegraph_alpha > 0.1:
		draw_line(c + Vector2(f * 54.0, 2.0), c + Vector2(f * 180.0, 2.0), Color(0.76, 0.98, 1.0, _telegraph_alpha * 0.72), 2.5)
	if is_parryable_attack():
		_draw_telegraph_ring(c + Vector2(f * 42.0, 2.0), 28.0)
	_draw_health_bar(-96.0, 52.0)
