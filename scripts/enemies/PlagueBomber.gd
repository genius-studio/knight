class_name PlagueBomber
extends EnemyBase

enum State { IDLE, TELEGRAPH, THROW, RECOVER }

var _state: State = State.IDLE
var _state_timer: float = 0.0
var _cd_timer: float = 0.8
var _facing: float = -1.0
var _move_speed: float = 110.0
var _attack_damage: float = 15.0
var _telegraph_time: float = 0.62
var _attack_cooldown: float = 2.55
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	hit_radius = 38.0
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 18.0
	shape.height = 52.0
	col.shape = shape
	col.position = Vector2(0, -36)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_plague_bomber.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_plague_bomber.png", "res://assets/art/char_plague_bomber_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 102.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.56, 1.0, 0.40, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.52)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 110.0))
	_attack_damage = roundf(float(config.get("attack_damage", 15.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.62))
	_attack_cooldown = float(config.get("attack_cooldown", 2.55))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1650.0 * delta
	var spd_f := get_speed_factor()

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var dx := 0.0
	var dist := 9999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = global_position.distance_to(player_ref.global_position)

	match _state:
		State.IDLE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if absf(dx) > 16.0:
				_facing = signf(dx)
			if dist < 210.0:
				if is_on_floor() and not _has_floor_ahead(-_facing):
					velocity.x = 0.0
				else:
					velocity.x = lerpf(velocity.x, -_facing * _move_speed * spd_f, minf(1.0, delta * 5.0))
			else:
				velocity.x = move_toward(velocity.x, 0.0, 820.0 * delta)
			if dist < 660.0 and _cd_timer <= 0.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_state = State.TELEGRAPH
				_state_timer = _telegraph_time
				_telegraph_color = Color(0.56, 1.0, 0.36, 1.0)
				AudioManager.play_sfx("telegraph_ranged", -4.0, 0.04, 0.8)
			_check_contact_damage(38.0)

		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.THROW
				_state_timer = 0.26
				_telegraph_alpha = 0.0
				_throw_toxin_vial()

		State.THROW:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.45
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.IDLE

	move_and_slide()
	queue_redraw()


func _throw_toxin_vial() -> void:
	AudioManager.play_sfx("slash_1", -5.5, 0.06, 1.18)
	var spawn_pos := global_position + Vector2(_facing * 18.0, -56.0)
	var target_pos := spawn_pos + Vector2(260.0 * _facing, 28.0)
	if player_ref != null and is_instance_valid(player_ref):
		target_pos = player_ref.global_position + Vector2(0.0, -28.0)
	var rel := target_pos - spawn_pos
	var g := 760.0
	var flight_t := clampf(absf(rel.x) / 420.0, 0.48, 1.05)
	var vx := clampf(rel.x / flight_t, -620.0, 620.0)
	var vy := clampf((rel.y - 0.5 * g * flight_t * flight_t) / flight_t, -760.0, -140.0)
	var vial := EnemyProjectile.new()
	vial.global_position = spawn_pos
	vial.velocity = Vector2(vx, vy)
	vial.gravity_y = g
	vial.damage = _attack_damage
	vial.source_id = enemy_id
	vial.radius = 13.0
	vial.color = Color(0.52, 1.0, 0.34, 1.0)
	vial.player_ref = player_ref
	if fx_container != null:
		fx_container.add_child(vial)
	else:
		get_parent().add_child(vial)


func _draw() -> void:
	var c := Vector2(0.0, -34.0)
	var flash := _flash_timer
	var cloak := Color(0.18, 0.24, 0.16, 0.98).lerp(Color.WHITE, flash * 0.85)
	var lime := Color(0.54, 1.0, 0.38, 0.95)
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		if _telegraph_alpha > 0.05:
			draw_arc(c + Vector2(_facing * 16.0, -14.0), 14.0 + _telegraph_alpha * 10.0, 0.0, TAU, 20, lime, 2.2, true)
		_draw_health_bar(-102.0, 50.0)
		return
	# Hooded alchemist silhouette holding glowing toxin flask
	var hood := PackedVector2Array([c + Vector2(-18, 32), c + Vector2(-14, -22), c + Vector2(0, -34), c + Vector2(14, -22), c + Vector2(18, 32)])
	draw_colored_polygon(hood, cloak)
	draw_polyline(hood, lime, 2.0, true)
	draw_circle(c + Vector2(_facing * 16.0, -14.0), 8.5, lime)
	if _telegraph_alpha > 0.05:
		draw_arc(c + Vector2(_facing * 16.0, -14.0), 14.0 + _telegraph_alpha * 10.0, 0.0, TAU, 20, lime, 2.2, true)
	_draw_health_bar(-88.0, 50.0)
