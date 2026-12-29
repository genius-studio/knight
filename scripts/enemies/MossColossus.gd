class_name MossColossus
extends EnemyBase

enum State { PATROL, TELEGRAPH_QUAKE, QUAKE, TELEGRAPH_BOULDER, BOULDER, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.85
var _facing: float = -1.0
var _anim_t: float = 0.0
var _move_speed: float = 88.0
var _quake_damage: float = 22.0
var _boulder_damage: float = 18.0
var _telegraph_time: float = 0.62
var _attack_cooldown: float = 1.85
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	hit_radius = 60.0
	body_height = 140.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(90, 124)
	col.shape = shape
	col.position = Vector2(0, -62)
	add_child(col)
	if ResourceLoader.exists("res://assets/art/char_moss_colossus.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_moss_colossus.png", "res://assets/art/char_moss_colossus_n.png")
		if tex != null:
			_sprite.texture = tex
			var s := 196.0 / maxf(tex.get_size().y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -tex.get_size().y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.46, 0.96, 0.68, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.48)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 88.0))
	_quake_damage = roundf(float(config.get("quake_damage", 22.0)) * dmg_scale)
	_boulder_damage = roundf(float(config.get("boulder_damage", 18.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.62))
	_attack_cooldown = float(config.get("attack_cooldown", 1.85))
	blocks_front = true


func _blocks_attack_from(attacker_x: float) -> bool:
	if _state == State.RECOVER or _stagger_timer > 0.0:
		return false
	return (attacker_x - global_position.x) * _facing > 12.0


func _knockback_resistance() -> float:
	return 0.16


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

	var dx := 0.0
	var dist := 9999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = global_position.distance_to(player_ref.global_position)

	match _state:
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			_state_timer -= delta
			if absf(dx) > 18.0:
				_facing = signf(dx)
			if is_on_floor() and not _has_floor_ahead(_facing):
				velocity.x = 0.0
			else:
				velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 4.5))
			if _state_timer <= 0.0 and dist < 620.0:
				if dist < 240.0:
					_state = State.TELEGRAPH_QUAKE
					_state_timer = _telegraph_time
					_telegraph_color = Color(1.0, 0.72, 0.28, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -2.5, 0.04, 0.86)
				else:
					_state = State.TELEGRAPH_BOULDER
					_state_timer = _telegraph_time * 0.92
					_telegraph_color = Color(0.56, 0.98, 0.64, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -3.0, 0.04, 0.82)
			_check_contact_damage(62.0)

		State.TELEGRAPH_QUAKE:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.QUAKE
				_state_timer = 0.34
				_telegraph_alpha = 0.0
				AudioManager.play_sfx("slam_impact", -1.5, 0.04, 0.86)
				if player_ref != null and player_ref.camera_rig != null:
					player_ref.camera_rig.add_shake(0.52, Vector2.DOWN)
				_spawn_quake_waves()

		State.QUAKE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.85

		State.TELEGRAPH_BOULDER:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = State.BOULDER
				_state_timer = 0.28
				_telegraph_alpha = 0.0
				_throw_boulder()

		State.BOULDER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.72

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 960.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL
				_state_timer = _attack_cooldown

	move_and_slide()
	queue_redraw()


func _spawn_quake_waves() -> void:
	var dirs: Array[float] = [-1.0, 1.0]
	for d in dirs:
		var p := EnemyProjectile.new()
		p.source_id = enemy_id
		p.global_position = global_position + Vector2(d * 50.0, -24.0)
		p.velocity = Vector2(d * 420.0, 0.0)
		p.damage = _quake_damage
		p.radius = 15.0
		p.color = Color(0.58, 0.96, 0.48, 1.0)
		p.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(p)
		else:
			get_parent().add_child(p)


func _throw_boulder() -> void:
	var dx := 260.0 * _facing
	if player_ref != null and is_instance_valid(player_ref):
		dx = clampf(player_ref.global_position.x - global_position.x, -560.0, 560.0)
	var b := EnemyProjectile.new()
	b.source_id = enemy_id
	b.global_position = global_position + Vector2(_facing * 32.0, -108.0)
	b.velocity = Vector2(dx * 0.95, -420.0)
	b.gravity_y = 680.0
	b.damage = _boulder_damage
	b.radius = 17.0
	b.color = Color(0.72, 0.94, 0.46, 1.0)
	b.player_ref = player_ref
	if fx_container != null:
		fx_container.add_child(b)
	else:
		get_parent().add_child(b)
	AudioManager.play_sfx("slash_2", -2.5, 0.04, 0.74)


func _draw() -> void:
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		if _telegraph_alpha > 0.05:
			_draw_telegraph_ring(Vector2(0.0, -64.0), 66.0)
		_draw_health_bar(-168.0, 102.0)
		return
	var c := Vector2(0.0, -64.0 + sin(_anim_t * 2.4) * 3.0)
	var flash := _flash_timer
	var stone := Color(0.18, 0.24, 0.20, 0.98).lerp(Color.WHITE, flash * 0.85)
	var moss := Color(0.32, 0.72, 0.44, 0.95)
	var rune := Color(0.68, 1.0, 0.62, 0.95)

	# Massive mossy stone silhouette + shoulder boulders + front bastion shield
	var body := PackedVector2Array([c + Vector2(-46, -42), c + Vector2(46, -42), c + Vector2(42, 60), c + Vector2(-42, 60)])
	draw_colored_polygon(body, stone)
	draw_polyline(body, moss, 3.0, true)
	# Moss cap
	draw_colored_polygon(PackedVector2Array([c + Vector2(-50, -34), c + Vector2(-28, -62), c + Vector2(28, -62), c + Vector2(50, -34)]), moss)
	# Glowing core runes & eyes
	draw_circle(c + Vector2(0.0, -8.0), 12.0, rune)
	draw_circle(c + Vector2(_facing * 18.0, -28.0), 4.8, Color(1.0, 0.84, 0.34, 1.0))
	# Thick forward rock shield slab (clear visual cue for blocks_front!)
	var sh_x := _facing * 48.0
	draw_rect(Rect2(sh_x - 8.0, c.y - 36.0, 16.0, 88.0), Color(0.42, 0.56, 0.48, 0.98))
	draw_rect(Rect2(sh_x - 8.0, c.y - 36.0, 16.0, 88.0), moss, false, 2.4)

	if _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 66.0)
	_draw_health_bar(-144.0, 102.0)
