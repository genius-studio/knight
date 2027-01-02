class_name SporeWisp
extends EnemyBase

var _move_speed: float = 155.0
var _projectile_speed: float = 400.0
var _attack_damage: float = 14.0
var _telegraph_time: float = 0.62
var _preferred_dist: float = 310.0
var _attack_cooldown: float = 2.1
var _cd_timer: float = 1.0
var _charging: bool = false
var _charge_timer: float = 0.0
var _bob_time: float = 0.0
var _home_y: float = 440.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 38.0
	_home_y = global_position.y
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0
	col.shape = shape
	col.position = Vector2(0, -24)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_spore_wisp.png", "res://assets/art/char_spore_wisp_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 102.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.position = Vector2(0, -24)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(1.0, 0.36, 0.68, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.62)
	_mat.set_shader_parameter("emissive_boost", 1.15)
	_sprite.material = _mat
	add_child(_sprite)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	light.color = Color(1.0, 0.36, 0.65, 1.0)
	light.energy = 0.85
	light.texture_scale = 1.6
	light.position = Vector2(0, -24)
	add_child(light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	_move_speed = float(config.get("move_speed", 155.0))
	_projectile_speed = float(config.get("projectile_speed", 400.0))
	_attack_damage = scale_attack_damage(float(config.get("attack_damage", 14.0)), depth)
	_telegraph_time = float(config.get("telegraph_time", 0.62))
	_preferred_dist = float(config.get("preferred_dist", 310.0))
	_attack_cooldown = float(config.get("attack_cooldown", 2.1))
	_home_y = global_position.y


func _knockback_resistance() -> float:
	return 0.65


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_bob_time += delta
	_process_base_timers(delta)
	_cd_timer = maxf(0.0, _cd_timer - delta)
	_telegraph_color = Color(1.0, 0.28, 0.62, 1.0)

	var spd_f := get_speed_factor()
	if _stagger_timer > 0.0:
		if _charging:
			_charging = false
			_telegraph_alpha = 0.0
			_cd_timer = maxf(_cd_timer, 0.85)
			EnemyBase.release_attack_token(self)
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
	elif _hitstun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
	elif player_ref != null and is_instance_valid(player_ref):
		var to_p := (player_ref.global_position + Vector2(0, -32)) - (global_position + Vector2(0, -24))
		var dist := to_p.length()

		var desired := Vector2.ZERO
		if not _charging:
			if dist < _preferred_dist - 60.0:
				desired = -to_p.normalized() * _move_speed
			elif dist > _preferred_dist + 90.0 and dist < 760.0:
				desired = to_p.normalized() * _move_speed
			desired.y += sin(_bob_time * 3.1) * 65.0
			desired = apply_air_altitude_leash(desired, 185.0, 55.0)
			if _cd_timer <= 0.0 and dist < 680.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_charging = true
				_charge_timer = _telegraph_time
				AudioManager.play_sfx("telegraph_ranged", -5.5, 0.08)
		else:
			_charge_timer -= delta
			_telegraph_alpha = clampf(1.0 - _charge_timer / maxf(_telegraph_time, 0.05), 0.15, 1.0)
			desired = Vector2(0.0, sin(_bob_time * 8.0) * 18.0)
			if _charge_timer <= 0.0:
				_fire_orb(to_p.normalized())
				_charging = false
				_telegraph_alpha = 0.0
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		velocity = velocity.lerp(desired * spd_f, minf(1.0, delta * 5.0))
	else:
		velocity = Vector2(sin(_bob_time) * 30.0, cos(_bob_time * 2.0) * 20.0)

	move_and_slide()
	_check_contact_damage(38.0)
	queue_redraw()


func _fire_orb(dir: Vector2) -> void:
	var proj := EnemyProjectile.new()
	proj.global_position = global_position + Vector2(0, -24) + dir * 20.0
	proj.velocity = dir * _projectile_speed
	proj.damage = _attack_damage
	proj.source_id = enemy_id
	proj.player_ref = player_ref
	if fx_container != null:
		fx_container.add_child(proj)
	else:
		get_parent().add_child(proj)


func _draw() -> void:
	var flap := 1.0 + sin(_bob_time * 12.0) * 0.12
	if _sprite != null and _sprite.texture != null:
		var base_s := 102.0 / maxf(_sprite.texture.get_size().y, 1.0)
		apply_hit_visuals(_sprite, Vector2(base_s * flap, base_s * (1.0 / flap)), Vector2(0, -24))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
		_mat.set_shader_parameter("emissive_boost", 1.15 + _telegraph_alpha * 0.45)

	draw_circle(Vector2(0, -24), 22.0 + _telegraph_alpha * 10.0, Color(1.0, 0.32, 0.65, 0.22))
	_draw_telegraph_ring(Vector2(0, -24), 34.0)
	_draw_health_bar(-76.0, 56.0)
