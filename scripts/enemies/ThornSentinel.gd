class_name ThornSentinel
extends EnemyBase

enum State { PATROL, TELEGRAPH, BASH, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _facing: float = -1.0
var _move_speed: float = 90.0
var _bash_speed: float = 420.0
var _attack_damage: float = 22.0
var _telegraph_time: float = 0.56
var _detect_range: float = 420.0
var _attack_range: float = 250.0
var _attack_cooldown: float = 1.65
var _cd_timer: float = 0.5
var _anim_time: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 48.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(68, 92)
	col.shape = shape
	col.position = Vector2(0, -46)
	add_child(col)

	# Bespoke hand-painted moss-armored knight with jade-crystal briar tower shield!
	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_thorn_sentinel.png", "res://assets/art/char_thorn_sentinel_n.png")
	if tex != null:
		_sprite.texture = tex
		var s := 142.0 / maxf(tex.get_size().y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -tex.get_size().y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.45, 0.98, 0.72, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.36)
	_mat.set_shader_parameter("emissive_boost", 0.96)
	_mat.set_shader_parameter("rage_tint", 0.0)
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	_move_speed = float(config.get("move_speed", 90.0))
	_bash_speed = float(config.get("bash_speed", 420.0))
	_attack_damage = scale_attack_damage(float(config.get("attack_damage", 22.0)), depth)
	_telegraph_time = float(config.get("telegraph_time", 0.56))
	_detect_range = float(config.get("detect_range", 420.0))
	_attack_range = float(config.get("attack_range", 250.0))
	_attack_cooldown = float(config.get("attack_cooldown", 1.65))


func is_parryable_attack() -> bool:
	return (_state == State.BASH and _state_timer > 0.14) or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _blocks_attack_from(attacker_x: float) -> bool:
	if _stagger_timer > 0.0 or _state == State.RECOVER:
		return false
	return (_facing > 0.0 and attacker_x > global_position.x) or (_facing < 0.0 and attacker_x < global_position.x)


func _knockback_resistance() -> float:
	return 0.35


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1500.0 * delta

	var spd_f := get_speed_factor()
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
			State.PATROL:
				_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
				if is_on_wall():
					_facing *= -1.0
				_guard_patrol_ledge()
				if can_detect_player(_detect_range) and absf(dx) > 16.0:
					_facing = signf(dx)
					if dist < _attack_range and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 120.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
						_state = State.TELEGRAPH
						_state_timer = _telegraph_time
						AudioManager.play_sfx("telegraph_heavy", -4.5, 0.06)
					else:
						velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 5.0))
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * 0.65 * spd_f, minf(1.0, delta * 4.5))
				_check_contact_damage(52.0)

			State.TELEGRAPH:
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				_state_timer -= delta
				_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
				if _state_timer <= 0.0:
					_state = State.BASH
					_state_timer = 0.34
					velocity.x = _facing * _bash_speed * spd_f
					AudioManager.play_sfx("slam_impact", -4.0, 0.1)

			State.BASH:
				_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 4.0)
				_state_timer -= delta
				if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 62.0:
					_damage_cooldown = 0.65
					player_ref.take_damage(_attack_damage, Vector2(_facing * 360.0, -240.0), enemy_id)
				if _state_timer <= 0.0:
					_state = State.RECOVER
					_state_timer = 0.55
					_cd_timer = _attack_cooldown
					EnemyBase.release_attack_token(self)

			State.RECOVER:
				velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		var base_s := 142.0 / maxf(_sprite.texture.get_size().y, 1.0)
		apply_hit_visuals(_sprite, Vector2(base_s * (1.0 if _facing > 0.0 else -1.0), base_s))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	_draw_telegraph_ring(Vector2(_facing * 28.0, -58.0), 50.0)
	_draw_health_bar(-138.0, 68.0)
