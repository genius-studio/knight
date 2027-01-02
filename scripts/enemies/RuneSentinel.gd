class_name RuneSentinel
extends EnemyBase

enum State { IDLE, LOCK, FIRE, RECOVER }

var _state: State = State.IDLE
var _state_timer: float = 0.0
var _cd_timer: float = 0.95
var _anim_t: float = 0.0
var _aim_dir: Vector2 = Vector2.LEFT
var _burst_left: int = 0
var _burst_tick: float = 0.0

var _move_speed: float = 65.0
var _attack_damage: float = 16.0
var _telegraph_time: float = 0.68
var _attack_cooldown: float = 2.65
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	collision_mask = 1 # World collision prevents drifting beneath floors or into walls
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 26.0
	col.shape = shape
	col.position = Vector2(0, -36)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_rune_sentinel.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_rune_sentinel.png", "res://assets/art/char_rune_sentinel_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 108.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.position = Vector2(0, -36)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(1.0, 0.56, 0.62, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.58)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 65.0))
	_attack_damage = roundf(float(config.get("attack_damage", 16.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.68))
	_attack_cooldown = float(config.get("attack_cooldown", 2.65))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_t += delta
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	var spd_f := get_speed_factor()

	if _stagger_timer > 0.0:
		if _state != State.IDLE:
			_state = State.IDLE
			_telegraph_alpha = 0.0
			_cd_timer = maxf(_cd_timer, 0.85)
			EnemyBase.release_attack_token(self)
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
		move_and_slide()
		queue_redraw()
		return
	if _hitstun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var p_center := player_ref.global_position + Vector2(0.0, -34.0) if (player_ref != null and is_instance_valid(player_ref)) else global_position
	var my_center := global_position + Vector2(0.0, -36.0)
	var dist := my_center.distance_to(p_center)

	match _state:
		State.IDLE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			velocity = Vector2(sin(_anim_t * 1.4) * _move_speed * 0.6, cos(_anim_t * 2.2) * _move_speed * 0.5) * spd_f
			if player_ref != null and is_instance_valid(player_ref):
				velocity = apply_air_altitude_leash(velocity, 195.0, 60.0)
			if player_ref != null and dist < 760.0 and _cd_timer <= 0.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_state = State.LOCK
				_state_timer = _telegraph_time
				_aim_dir = (p_center - my_center).normalized()
				_telegraph_color = Color(1.0, 0.42, 0.56, 1.0)
				AudioManager.play_sfx("telegraph_ranged", -3.8, 0.14)

		State.LOCK:
			velocity = velocity.move_toward(Vector2.ZERO, 800.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer > 0.22:
				_aim_dir = (p_center - my_center).normalized()
			if _state_timer <= 0.0:
				_state = State.FIRE
				_burst_left = 3
				_burst_tick = 0.0
				_telegraph_alpha = 0.0

		State.FIRE:
			_burst_tick -= delta
			if _burst_tick <= 0.0 and _burst_left > 0:
				_burst_left -= 1
				_burst_tick = 0.14
				var bolt := EnemyProjectile.new()
				bolt.global_position = my_center + _aim_dir * 26.0
				bolt.velocity = _aim_dir * 620.0
				bolt.damage = _attack_damage
				bolt.source_id = enemy_id
				bolt.radius = 10.0
				bolt.color = Color(1.0, 0.44, 0.58, 1.0)
				bolt.player_ref = player_ref
				if fx_container != null:
					fx_container.add_child(bolt)
				else:
					get_parent().add_child(bolt)
				AudioManager.play_sfx("slash_1", -4.5, 0.26)
			if _burst_left <= 0:
				_state = State.RECOVER
				_state_timer = 0.52
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		State.RECOVER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.IDLE

	move_and_slide()
	_check_contact_damage(38.0)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0.0, -36.0 + sin(_anim_t * 2.5) * 4.0)
	var flash := _flash_timer
	var stone := Color(0.24, 0.22, 0.30, 0.98).lerp(Color.WHITE, flash * 0.85)
	var gold := Color(0.96, 0.82, 0.44, 0.92)
	var eye_col := Color(1.0, 0.42, 0.58, 0.98)

	if _state == State.LOCK and _telegraph_alpha > 0.08:
		draw_line(c, c + _aim_dir * 520.0, Color(1.0, 0.42, 0.58, _telegraph_alpha * 0.58), 2.4)
	if _sprite != null:
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -36.0 + sin(_anim_t * 2.5) * 4.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		_draw_health_bar(-102.0, 52.0)
		return

	# Rotating gilded rune ring + carved obelisk diamond
	draw_arc(c, 34.0, _anim_t * 1.4, _anim_t * 1.4 + PI * 1.6, 26, gold, 2.4, true)
	var obelisk := PackedVector2Array([c + Vector2(0, -30), c + Vector2(16, 0), c + Vector2(0, 30), c + Vector2(-16, 0)])
	draw_colored_polygon(obelisk, stone)
	draw_polyline(obelisk, gold, 2.0, true)
	draw_circle(c, 7.5 + _telegraph_alpha * 4.0, eye_col)
	_draw_health_bar(-90.0, 52.0)
