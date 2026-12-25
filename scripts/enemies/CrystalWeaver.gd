class_name CrystalWeaver
extends EnemyBase

var _bob_time: float = 0.0
var _cd_timer: float = 0.9
var _charging: bool = false
var _charge_timer: float = 0.0
var _move_speed: float = 120.0
var _preferred_dist: float = 380.0
var _projectile_speed: float = 410.0
var _attack_damage: float = 15.0
var _telegraph_time: float = 0.62
var _attack_cooldown: float = 2.45
var _sprite: Sprite2D
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	collision_mask = 0 # Floating crystalline weaver
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0
	col.shape = shape
	col.position = Vector2(0, -28)
	add_child(col)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_spore_wisp.png", "res://assets/art/char_spore_wisp_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 102.0 / maxf(ts.y, 1.0)
		_base_scale = Vector2(s, s)
		_sprite.scale = _base_scale
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.42, 0.88, 1.0, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.68)
	_mat.set_shader_parameter("recolor_amount", 0.82)
	_mat.set_shader_parameter("recolor_dark", Color(0.08, 0.14, 0.34, 1.0))
	_mat.set_shader_parameter("recolor_mid", Color(0.28, 0.62, 0.98, 1.0))
	_mat.set_shader_parameter("recolor_bright", Color(0.86, 0.96, 1.0, 1.0))
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 120.0))
	_preferred_dist = float(config.get("preferred_dist", 380.0))
	_projectile_speed = float(config.get("projectile_speed", 410.0))
	_attack_damage = roundf(float(config.get("attack_damage", 15.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.62))
	_attack_cooldown = float(config.get("attack_cooldown", 2.45))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_bob_time += delta
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	var spd_f := get_speed_factor()
	if _sprite != null:
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, sin(_bob_time * 3.0) * 6.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _hitstun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
	elif player_ref != null and is_instance_valid(player_ref):
		var to_p := (player_ref.global_position + Vector2(0, -34)) - (global_position + Vector2(0, -28))
		var dist := to_p.length()
		var desired := Vector2.ZERO
		if not _charging:
			if dist < _preferred_dist - 80.0:
				desired = -to_p.normalized() * _move_speed
			elif dist > _preferred_dist + 90.0 and dist < 820.0:
				desired = to_p.normalized() * _move_speed
			desired.y += sin(_bob_time * 2.6) * 58.0
			if _cd_timer <= 0.0 and dist < 740.0:
				_charging = true
				_charge_timer = _telegraph_time
				_telegraph_color = Color(0.55, 0.90, 1.0, 1.0)
				AudioManager.play_sfx("telegraph_ranged", -4.5, 0.08)
		else:
			_charge_timer -= delta
			_telegraph_alpha = clampf(1.0 - _charge_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			desired = Vector2(0.0, sin(_bob_time * 8.0) * 16.0)
			if _charge_timer <= 0.0:
				_fire_fan(to_p.normalized())
				_charging = false
				_telegraph_alpha = 0.0
				_cd_timer = _attack_cooldown
		velocity = velocity.lerp(desired * spd_f, minf(1.0, delta * 5.0))
	else:
		velocity = Vector2(sin(_bob_time) * 28.0, cos(_bob_time * 1.8) * 18.0)

	move_and_slide()
	_check_contact_damage(38.0)
	queue_redraw()


func _fire_fan(dir: Vector2) -> void:
	var base_ang := dir.angle()
	var offsets: Array[float] = [-0.28, 0.0, 0.28]
	for off in offsets:
		var ang := base_ang + off
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(0, -28) + Vector2(cos(ang), sin(ang)) * 22.0
		proj.velocity = Vector2(cos(ang), sin(ang)) * _projectile_speed
		proj.damage = _attack_damage
		proj.color = Color(0.52, 0.92, 1.0, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _draw() -> void:
	# 3 orbiting crystal shards
	for i in range(3):
		var a := _bob_time * 2.4 + float(i) * (TAU / 3.0)
		var cp := Vector2(cos(a) * 38.0, -28.0 + sin(a) * 20.0)
		var diamond := PackedVector2Array([cp + Vector2(0, -7), cp + Vector2(5, 0), cp + Vector2(0, 7), cp + Vector2(-5, 0)])
		draw_colored_polygon(diamond, Color(0.58, 0.94, 1.0, 0.85 if _charging else 0.56))
	if _telegraph_alpha > 0.05:
		draw_arc(Vector2(0, -28), 32.0 + _telegraph_alpha * 14.0, 0.0, TAU, 24, Color(0.68, 0.96, 1.0, _telegraph_alpha * 0.85), 2.5, true)
