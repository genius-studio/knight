class_name BrambleStalker
extends EnemyBase

enum State { PATROL, TELEGRAPH, LUNGE, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _facing: float = -1.0
var _move_speed: float = 120.0
var _lunge_speed: float = 490.0
var _attack_damage: float = 18.0
var _telegraph_time: float = 0.42
var _detect_range: float = 420.0
var _attack_range: float = 290.0
var _attack_cooldown: float = 1.45
var _cd_timer: float = 0.4
var _anim_time: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56, 56)
	col.shape = shape
	col.position = Vector2(0, -28)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_bramble_stalker.png", "res://assets/art/char_bramble_stalker_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 104.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.47)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(1.0, 0.58, 0.24, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.48)
	_mat.set_shader_parameter("emissive_boost", 1.18)
	_mat.set_shader_parameter("breathe_amp", 0.03)
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var dmg_scale := 1.0 + float(maxi(0, depth - 1)) * float(config.get("depth_dmg_scale", 0.18))
	_move_speed = float(config.get("move_speed", 120.0))
	_lunge_speed = float(config.get("lunge_speed", 490.0))
	_attack_damage = roundf(float(config.get("attack_damage", 18.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.42))
	_detect_range = float(config.get("detect_range", 420.0))
	_attack_range = float(config.get("attack_range", 290.0))
	_attack_cooldown = float(config.get("attack_cooldown", 1.45))


func is_parryable_attack() -> bool:
	return (_state == State.LUNGE and _state_timer > 0.10) or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	_cd_timer = maxf(0.0, _cd_timer - delta)

	var spd_f := get_speed_factor()
	velocity.y += 1450.0 * delta

	var dist := 9999.0
	var dx := 0.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = player_ref.global_position.distance_to(global_position)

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
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if is_on_wall():
				_facing *= -1.0
			if can_detect_player(_detect_range) and absf(dx) > 12.0:
				_facing = signf(dx)
				if dist < _attack_range and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 120.0 and EnemyBase.try_acquire_attack_token(self, 1.35):
					_state = State.TELEGRAPH
					_state_timer = _telegraph_time
					AudioManager.play_sfx("telegraph_melee", -5.5, 0.08)
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * 1.25 * spd_f, minf(1.0, delta * 8.0))
			else:
				velocity.x = lerpf(velocity.x, _facing * _move_speed * 0.75 * spd_f, minf(1.0, delta * 6.0))
			_check_contact_damage(42.0)

		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.LUNGE
				_state_timer = 0.28
				velocity.x = _facing * _lunge_speed * spd_f
				velocity.y = -180.0
				AudioManager.play_sfx("slash_2", -4.5, 0.14)

		State.LUNGE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 4.0)
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 50.0:
				_damage_cooldown = 0.6
				player_ref.take_damage(_attack_damage, Vector2(_facing * 320.0, -250.0))
			if _state_timer <= 0.0:
				EnemyBase.release_attack_token(self)
				_state = State.RECOVER
				_state_timer = 0.36
				_cd_timer = _attack_cooldown

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	var bob := sin(_anim_time * 7.5) * 2.5 if _state != State.TELEGRAPH else sin(_anim_time * 28.0) * 1.5
	if _sprite != null:
		var ts := _sprite.texture.get_size() if _sprite.texture != null else Vector2(100, 100)
		var base_s := 104.0 / maxf(ts.y, 1.0)
		var sx := base_s * (1.14 if _state == State.LUNGE else 1.0)
		var sy := base_s * (0.86 if _state == State.TELEGRAPH else 1.0)
		apply_hit_visuals(_sprite, Vector2(sx * _facing, sy), Vector2(0, -bob))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		_mat.set_shader_parameter("rage_tint", _telegraph_alpha * 0.7)

	# Contact shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-34, 2), Vector2(-20, -5), Vector2(20, -5), Vector2(34, 2), Vector2(20, 7), Vector2(-20, 7)
	]), Color(0.0, 0.02, 0.05, 0.45))

	_draw_telegraph_ring(Vector2(_facing * 18.0, -40.0), 42.0)
	_draw_health_bar(-96.0, 62.0)
