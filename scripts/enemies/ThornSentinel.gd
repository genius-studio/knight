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

	# Reuses our painterly ancient guardian sprite tinted mossy emerald + custom briar shield!
	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.load_tex("res://assets/art/char_root_warden.png")
	if tex != null:
		_sprite.texture = tex
		var s := 134.0 / maxf(tex.get_size().y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -tex.get_size().y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.45, 0.98, 0.72, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.52)
	_mat.set_shader_parameter("emissive_boost", 0.94)
	_mat.set_shader_parameter("rage_tint", 0.25)
	_mat.set_shader_parameter("rage_color", Color(0.32, 0.92, 0.70, 1.0))
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1)))
	_move_speed = float(config.get("move_speed", 90.0))
	_bash_speed = float(config.get("bash_speed", 420.0))
	_attack_damage = roundf(float(config.get("attack_damage", 22.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.56))
	_detect_range = float(config.get("detect_range", 420.0))
	_attack_range = float(config.get("attack_range", 250.0))
	_attack_cooldown = float(config.get("attack_cooldown", 1.65))


func is_parryable_attack() -> bool:
	return (_state == State.BASH and _state_timer > 0.14) or (_state == State.TELEGRAPH and _state_timer < 0.14)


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
				if can_detect_player(_detect_range) and absf(dx) > 16.0:
					_facing = signf(dx)
					if dist < _attack_range and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 120.0:
						_state = State.TELEGRAPH
						_state_timer = _telegraph_time
						AudioManager.play_sfx("enemy_telegraph", -5.0, 0.06)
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
					player_ref.take_damage(_attack_damage, Vector2(_facing * 360.0, -240.0))
				if _state_timer <= 0.0:
					_state = State.RECOVER
					_state_timer = 0.55
					_cd_timer = _attack_cooldown

			State.RECOVER:
				velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		var base_s := 134.0 / maxf(_sprite.texture.get_size().y, 1.0)
		apply_hit_visuals(_sprite, Vector2(base_s * (-1.0 if _facing > 0.0 else 1.0), base_s))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	# Glowing frontal Briar Greatshield silhouette (visual telegraph that frontal attacks clang!)
	var sx := _facing * 34.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 8, -92), Vector2(sx + 10 * _facing, -86),
		Vector2(sx + 14 * _facing, -34), Vector2(sx, -2), Vector2(sx - 10, -28)
	]), Color(0.14, 0.24, 0.24, 0.96))
	draw_polyline(PackedVector2Array([
		Vector2(sx - 6, -86), Vector2(sx + 9 * _facing, -78),
		Vector2(sx + 12 * _facing, -36), Vector2(sx, -8)
	]), Color(0.45, 0.98, 0.78, 0.9), 2.5, true)
	draw_circle(Vector2(sx + 4 * _facing, -48), 7.0, Color(1.0, 0.62, 0.22, 0.95))

	_draw_telegraph_ring(Vector2(_facing * 24.0, -56.0), 50.0)
	_draw_health_bar(-124.0, 68.0)
