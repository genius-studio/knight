class_name GaleHarpy
extends EnemyBase

enum State { ORBIT, TELEGRAPH, SWOOP, RECOVER }

var _state: State = State.ORBIT
var _state_timer: float = 0.0
var _cd_timer: float = 0.85
var _anim_t: float = 0.0
var _facing: float = -1.0
var _dive_dir: Vector2 = Vector2.DOWN

var _move_speed: float = 210.0
var _swoop_speed: float = 760.0
var _attack_damage: float = 16.0
var _telegraph_time: float = 0.46
var _attack_cooldown: float = 1.95
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


func _ready() -> void:
	super._ready()
	collision_mask = 1 # World collision prevents burying inside solid walls/floors
	hit_radius = 42.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0
	col.shape = shape
	col.position = Vector2(0, -34)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_gale_harpy.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_gale_harpy.png", "res://assets/art/char_gale_harpy_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 112.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.5)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.58, 0.98, 0.82, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.55)
		_sprite.material = _mat
		add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 210.0))
	_swoop_speed = float(config.get("swoop_speed", 760.0))
	_attack_damage = roundf(float(config.get("attack_damage", 16.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.46))
	_attack_cooldown = float(config.get("attack_cooldown", 1.95))


func is_parryable_attack() -> bool:
	return _state == State.SWOOP or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_t += delta
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	var spd_f := get_speed_factor()
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -34.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	if player_ref == null or not is_instance_valid(player_ref):
		velocity = Vector2(sin(_anim_t * 1.6) * 80.0, cos(_anim_t * 2.4) * 28.0)
		move_and_slide()
		queue_redraw()
		return

	var p_center := player_ref.global_position + Vector2(0.0, -40.0)
	var my_center := global_position + Vector2(0.0, -34.0)
	var to_p := p_center - my_center
	var dist := to_p.length()

	match _state:
		State.ORBIT:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			var hover_target := p_center + Vector2(sin(_anim_t * 1.45) * 230.0, -130.0 + cos(_anim_t * 2.3) * 24.0)
			var desired := (hover_target - my_center).limit_length(1.0) * _move_speed * spd_f
			desired = apply_air_altitude_leash(desired, 185.0, 55.0)
			velocity = velocity.lerp(desired, minf(1.0, delta * 5.2))
			if absf(to_p.x) > 10.0:
				_facing = signf(to_p.x)
			if _cd_timer <= 0.0 and dist < 640.0 and EnemyBase.try_acquire_attack_token(self, 1.35):
				_state = State.TELEGRAPH
				_state_timer = _telegraph_time
				_dive_dir = to_p.normalized()
				_facing = 1.0 if _dive_dir.x >= 0.0 else -1.0
				_telegraph_color = Color(1.0, 0.88, 0.42, 1.0)
				AudioManager.play_sfx("telegraph_melee", -3.8, 0.14)

		State.TELEGRAPH:
			velocity = velocity.lerp(-_dive_dir * 70.0, minf(1.0, delta * 8.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer > 0.16:
				_dive_dir = to_p.normalized()
				_facing = 1.0 if _dive_dir.x >= 0.0 else -1.0
			if _state_timer <= 0.0:
				_state = State.SWOOP
				_state_timer = 0.44
				velocity = _dive_dir * _swoop_speed * spd_f
				AudioManager.play_sfx("slash_2", -3.5, 0.18)

		State.SWOOP:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and my_center.distance_to(p_center) <= 50.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_attack_damage, Vector2(_facing * 320.0, -180.0), enemy_id)
			if _state_timer <= 0.0:
				EnemyBase.release_attack_token(self)
				_state = State.RECOVER
				_state_timer = 0.48
				_cd_timer = _attack_cooldown

		State.RECOVER:
			velocity = velocity.lerp(Vector2(_facing * _move_speed * 0.8, -_move_speed * 1.15) * spd_f, minf(1.0, delta * 6.0))
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.ORBIT

	move_and_slide()
	_check_contact_damage(38.0)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0.0, -34.0)
	if _state == State.TELEGRAPH and _telegraph_alpha > 0.1:
		draw_line(c, c + _dive_dir * 260.0, Color(1.0, 0.86, 0.36, _telegraph_alpha * 0.55), 3.0)
	if _sprite == null:
		# Bespoke owl-hawk wind spirit silhouette (swept feathered wings + horned mask + ribbon tail)
		var f := _facing
		var flap := sin(_anim_t * (16.0 if _state == State.SWOOP else 9.0)) * (6.0 if _state == State.SWOOP else 18.0)
		var flash := _flash_timer
		var wing_col := Color(0.24, 0.58, 0.56, 0.96).lerp(Color.WHITE, flash * 0.85)
		var tip_col := Color(0.68, 0.98, 0.86, 0.95).lerp(Color.WHITE, flash * 0.85)
		var mask_col := Color(0.92, 0.98, 0.94, 0.98)

		# Back & front sweeping wings
		var w_back := PackedVector2Array([
			c + Vector2(-f * 6, -4), c + Vector2(-f * 46, -24 + flap), c + Vector2(-f * 62, -6 + flap * 0.8), c + Vector2(-f * 26, 8)
		])
		var w_front := PackedVector2Array([
			c + Vector2(f * 4, -6), c + Vector2(-f * 28, -34 - flap), c + Vector2(-f * 52, -16 - flap * 0.7), c + Vector2(-f * 14, 10)
		])
		draw_colored_polygon(w_back, wing_col.darkened(0.22))
		draw_colored_polygon(w_front, wing_col)
		draw_polyline(w_front, tip_col, 2.0, true)

		# Flowing emerald tail ribbon
		var tail_wave := sin(_anim_t * 10.0) * 8.0
		draw_line(c + Vector2(-f * 10, 10), c + Vector2(-f * 54, 24 + tail_wave), tip_col, 3.0, true)

		# Compact body & horned pale owl-hawk mask
		draw_circle(c, 15.0, Color(0.14, 0.28, 0.34, 0.98).lerp(Color.WHITE, flash * 0.8))
		var mask := PackedVector2Array([
			c + Vector2(f * 6, -15), c + Vector2(f * 20, -6), c + Vector2(f * 14, 10), c + Vector2(f * 2, 6), c + Vector2(-f * 2, -6)
		])
		draw_colored_polygon(mask, mask_col)
		draw_circle(c + Vector2(f * 12, -2), 3.4, Color(1.0, 0.82, 0.28, 1.0))

	if is_parryable_attack():
		_draw_telegraph_ring(c + Vector2(_facing * 18.0, 4.0), 28.0)
	_draw_health_bar(-88.0, 56.0)
