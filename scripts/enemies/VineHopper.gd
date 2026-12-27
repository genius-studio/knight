class_name VineHopper
extends EnemyBase

enum State { IDLE, CROUCH, LEAP, LAND }

var _state: State = State.IDLE
var _state_timer: float = 0.6
var _facing: float = -1.0
var _leap_speed: float = 520.0
var _leap_vy: float = -540.0
var _attack_damage: float = 18.0
var _telegraph_time: float = 0.44
var _detect_range: float = 480.0
var _attack_cooldown: float = 1.45
var _anim_time: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 38.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0
	col.shape = shape
	col.position = Vector2(0, -24)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_vine_hopper.png", "res://assets/art/char_vine_hopper_n.png")
	if tex != null:
		_sprite.texture = tex
		var s := 96.0 / maxf(tex.get_size().y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -tex.get_size().y * 0.46)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.95, 0.42, 0.88, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.38)
	_mat.set_shader_parameter("rage_tint", 0.0)
	_mat.set_shader_parameter("emissive_boost", 1.04)
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	_leap_speed = float(config.get("leap_speed", 520.0))
	_leap_vy = float(config.get("leap_vy", -540.0))
	_attack_damage = scale_attack_damage(float(config.get("attack_damage", 18.0)), depth)
	_telegraph_time = float(config.get("telegraph_time", 0.44))
	_detect_range = float(config.get("detect_range", 480.0))
	_attack_cooldown = float(config.get("attack_cooldown", 1.45))


func is_parryable_attack() -> bool:
	return _state == State.LEAP


func _on_staggered() -> void:
	_state = State.IDLE
	_state_timer = 0.6
	_telegraph_alpha = 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	velocity.y += 1480.0 * delta

	var dist := 9999.0
	var dx := 0.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = player_ref.global_position.distance_to(global_position)

	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
	else:
		match _state:
			State.IDLE:
				_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
				velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
				_state_timer -= delta
				var sees := can_detect_player(_detect_range)
				if player_ref != null and is_instance_valid(player_ref) and dist <= _detect_range and absf(dx) > 16.0:
					_facing = signf(dx)
					sees = true
				elif sees and absf(dx) > 16.0:
					_facing = signf(dx)
				if sees and _state_timer <= 0.0 and EnemyBase.try_acquire_attack_token(self):
					_state = State.CROUCH
					_state_timer = _telegraph_time
					AudioManager.play_sfx("telegraph_melee", -5.5, 0.12)
				_check_contact_damage(38.0)

			State.CROUCH:
				_state_timer -= delta
				_telegraph_color = Color(0.95, 0.36, 0.85, 1.0)
				_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
				if _state_timer <= 0.0:
					_state = State.LEAP
					velocity = Vector2(_facing * _leap_speed * get_speed_factor(), _leap_vy)
					AudioManager.play_sfx("jump", -4.5, 0.14)

			State.LEAP:
				_telegraph_alpha = 0.0
				if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 46.0:
					_damage_cooldown = 0.6
					player_ref.take_damage(_attack_damage, Vector2(_facing * 300.0, -240.0), enemy_id)
				if is_on_floor() and velocity.y >= 0.0:
					_state = State.LAND
					_state_timer = 0.35

			State.LAND:
				velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					EnemyBase.release_attack_token(self)
					_state = State.IDLE
					_state_timer = _attack_cooldown * 0.7

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		var base_s := 96.0 / maxf(_sprite.texture.get_size().y, 1.0)
		var squash := Vector2(1.08, 0.88) if _state == State.CROUCH else (Vector2(0.92, 1.08) if _state == State.LEAP else Vector2.ONE)
		apply_hit_visuals(_sprite, Vector2(base_s * squash.x * _facing, base_s * squash.y))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
	_draw_telegraph_ring(Vector2(0, -32), 38.0)
	_draw_health_bar(-82.0, 56.0)
