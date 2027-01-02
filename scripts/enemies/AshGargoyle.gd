class_name AshGargoyle
extends EnemyBase

enum State { HOVER, TELEGRAPH_MORTAR, TELEGRAPH_PLUNGE, PLUNGE, RECOVER }

var _state: State = State.HOVER
var _state_timer: float = 0.0
var _cd_timer: float = 1.0
var _anim_t: float = 0.0
var _facing: float = -1.0
var _pattern_toggle: bool = false
var _hover_y: float = 0.0

var _move_speed: float = 135.0
var _attack_damage: float = 20.0
var _slam_damage: float = 24.0
var _telegraph_time: float = 0.62
var _attack_cooldown: float = 2.45
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	collision_mask = 1 # World collision for vertical stone-slam plunge
	hit_radius = 44.0
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 20.0
	shape.height = 56.0
	col.shape = shape
	col.position = Vector2(0, -38)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_ash_gargoyle.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_ash_gargoyle.png", "res://assets/art/char_ash_gargoyle_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 118.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(1.0, 0.58, 0.24, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.55)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 135.0))
	_attack_damage = roundf(float(config.get("attack_damage", 20.0)) * dmg_scale)
	_slam_damage = roundf(float(config.get("slam_damage", 24.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.62))
	_attack_cooldown = float(config.get("attack_cooldown", 2.45))


func _knockback_resistance() -> float:
	return 0.68


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_t += delta
	_process_base_timers(delta)
	if _hover_y == 0.0:
		_hover_y = global_position.y
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	var spd_f := get_speed_factor()
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -38.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		if _stagger_timer > 0.0 and _state != State.HOVER:
			_state = State.HOVER
			_telegraph_alpha = 0.0
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	if player_ref == null or not is_instance_valid(player_ref):
		velocity = Vector2(sin(_anim_t) * 40.0, cos(_anim_t * 2.0) * 18.0)
		move_and_slide()
		queue_redraw()
		return

	var dx := player_ref.global_position.x - global_position.x
	var dy := player_ref.global_position.y - global_position.y
	var dist := player_ref.global_position.distance_to(global_position)

	match _state:
		State.HOVER:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			if absf(dx) > 16.0:
				_facing = signf(dx)
			var target_pos := Vector2(player_ref.global_position.x + (-220.0 * _facing if _pattern_toggle else 0.0), player_ref.global_position.y - 160.0 + sin(_anim_t * 2.2) * 18.0)
			var desired_h := apply_air_altitude_leash((target_pos - global_position).limit_length(1.0) * _move_speed * spd_f, 195.0, 60.0)
			velocity = velocity.lerp(desired_h, minf(1.0, delta * 3.8))
			if _cd_timer <= 0.0 and dist < 680.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_pattern_toggle = not _pattern_toggle
				if absf(dx) < 150.0 and dy > 60.0:
					_state = State.TELEGRAPH_PLUNGE
					_state_timer = _telegraph_time
					_telegraph_color = Color(1.0, 0.48, 0.22, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -3.5, 0.08)
				else:
					_state = State.TELEGRAPH_MORTAR
					_state_timer = _telegraph_time
					_telegraph_color = Color(1.0, 0.68, 0.28, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -3.8, 0.04, 0.86)

		State.TELEGRAPH_MORTAR:
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_fire_ember_pair()
				_telegraph_alpha = 0.0
				_state = State.HOVER
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		State.TELEGRAPH_PLUNGE:
			velocity = velocity.lerp(Vector2(0.0, -90.0), minf(1.0, delta * 8.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.PLUNGE
				_state_timer = 0.9
				velocity = Vector2(0.0, 880.0)
				_telegraph_alpha = 0.0

		State.PLUNGE:
			velocity.y = minf(velocity.y + 1800.0 * delta, 980.0)
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and global_position.distance_to(player_ref.global_position) <= 58.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_slam_damage, Vector2(_facing * 320.0, -240.0), enemy_id)
			if is_on_floor() or _state_timer <= 0.0:
				if player_ref.camera_rig != null:
					player_ref.camera_rig.add_shake(0.32, Vector2.DOWN)
				if is_on_floor():
					AudioManager.play_sfx("slam_impact", -4.5, 0.06, 0.92)
				_fire_ground_embers()
				_state = State.RECOVER
				_state_timer = 0.72
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		State.RECOVER:
			_state_timer -= delta
			velocity = Vector2(0.0, -_move_speed * 1.15) if _state_timer < 0.42 else Vector2.ZERO
			if _state_timer <= 0.0:
				_state = State.HOVER

	move_and_slide()
	_check_contact_damage(42.0)
	queue_redraw()


func _fire_ember_pair() -> void:
	AudioManager.play_sfx("spirit_lance", -6.0, 0.06, 0.92)
	var dir := (player_ref.global_position + Vector2(0.0, -34.0) - (global_position + Vector2(0.0, -38.0))).normalized()
	var base_ang := dir.angle()
	var offs: Array[float] = [-0.14, 0.14]
	for off in offs:
		var ang := base_ang + off
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(0.0, -38.0) + Vector2(cos(ang), sin(ang)) * 26.0
		proj.velocity = Vector2(cos(ang), sin(ang)) * 390.0
		proj.damage = _attack_damage
		proj.source_id = enemy_id
		proj.color = Color(1.0, 0.56, 0.22, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _fire_ground_embers() -> void:
	var dirs: Array[float] = [-1.0, 1.0]
	for d in dirs:
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(d * 34.0, -24.0)
		proj.velocity = Vector2(d * 340.0, -40.0)
		proj.damage = roundf(_slam_damage * 0.72)
		proj.source_id = enemy_id
		proj.color = Color(1.0, 0.48, 0.18, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _draw() -> void:
	var c := Vector2(0.0, -38.0)
	if _state == State.TELEGRAPH_PLUNGE and _telegraph_alpha > 0.1:
		draw_line(c, c + Vector2(0.0, 260.0), Color(1.0, 0.42, 0.20, _telegraph_alpha * 0.58), 4.0)
	if _sprite == null:
		# Bespoke horned winged stone-and-ember gargoyle sentinel
		var f := _facing
		var flap := sin(_anim_t * 6.5) * 14.0
		var flash := _flash_timer
		var stone := Color(0.22, 0.20, 0.26, 0.98).lerp(Color.WHITE, flash * 0.85)
		var rim := Color(0.54, 0.46, 0.48, 0.90)
		var ember := Color(1.0, 0.56, 0.18, 0.98)

		# Bat-like carved stone wings
		var wl := PackedVector2Array([c + Vector2(-8, -8), c + Vector2(-46, -38 - flap), c + Vector2(-58, -6 - flap * 0.5), c + Vector2(-22, 8)])
		var wr := PackedVector2Array([c + Vector2(8, -8), c + Vector2(46, -38 - flap), c + Vector2(58, -6 - flap * 0.5), c + Vector2(22, 8)])
		draw_colored_polygon(wl, stone.darkened(0.15))
		draw_colored_polygon(wr, stone)
		draw_polyline(wl, rim, 1.8, true)
		draw_polyline(wr, rim, 1.8, true)

		# Compact muscular basalt torso & horns
		var torso := PackedVector2Array([c + Vector2(-18, -16), c + Vector2(18, -16), c + Vector2(14, 24), c + Vector2(-14, 24)])
		draw_colored_polygon(torso, stone)
		draw_polyline(torso, rim, 1.6, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -16), c + Vector2(-22, -34), c + Vector2(-4, -18)]), rim)
		draw_colored_polygon(PackedVector2Array([c + Vector2(12, -16), c + Vector2(22, -34), c + Vector2(4, -18)]), rim)
		# Glowing ember chest crack & eyes
		draw_line(c + Vector2(0, -6), c + Vector2(0, 14), ember, 3.0)
		draw_circle(c + Vector2(f * 6, -10), 2.8, ember)
		draw_circle(c + Vector2(-f * 4, -10), 2.4, ember)

	if _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 36.0)
	_draw_health_bar(-96.0, 62.0)
