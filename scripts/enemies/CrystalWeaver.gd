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
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null
var _core_light: PointLight2D


func _ready() -> void:
	super._ready()
	collision_mask = 1 # World collision prevents drifting beneath floors or into walls
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 24.0
	col.shape = shape
	col.position = Vector2(0, -34)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_crystal_weaver.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_crystal_weaver.png", "res://assets/art/char_crystal_weaver_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 112.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.42, 0.88, 1.0, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.68)
		_sprite.material = _mat
		add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	_core_light.color = Color(0.46, 0.88, 1.0, 1.0)
	_core_light.energy = 0.92
	_core_light.texture_scale = 1.9
	_core_light.position = Vector2(0, -36)
	add_child(_core_light)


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
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, sin(_bob_time * 3.0) * 6.0 - 34.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
	if _core_light != null:
		_core_light.energy = (1.35 if _charging else 0.90) + sin(_bob_time * 4.0) * 0.14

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
		var to_p := (player_ref.global_position + Vector2(0, -34)) - (global_position + Vector2(0, -34))
		var dist := to_p.length()
		var desired := Vector2.ZERO
		if not _charging:
			if dist < _preferred_dist - 80.0:
				desired = -to_p.normalized() * _move_speed
			elif dist > _preferred_dist + 90.0 and dist < 820.0:
				desired = to_p.normalized() * _move_speed
			desired.y += sin(_bob_time * 2.6) * 58.0
			desired = apply_air_altitude_leash(desired, 185.0, 55.0)
			if _cd_timer <= 0.0 and dist < 740.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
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
				EnemyBase.release_attack_token(self)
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
		proj.global_position = global_position + Vector2(0, -34) + Vector2(cos(ang), sin(ang)) * 24.0
		proj.velocity = Vector2(cos(ang), sin(ang)) * _projectile_speed
		proj.damage = _attack_damage
		proj.source_id = enemy_id
		proj.color = Color(0.52, 0.92, 1.0, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _draw() -> void:
	var c := Vector2(0.0, -36.0 + sin(_bob_time * 3.0) * 5.0)
	if _sprite == null:
		# Bespoke faceted crystalline prism monolith + gilded halo (no butterfly sprite!)
		var flash := _flash_timer
		var outer_col := Color(0.16, 0.38, 0.78, 0.96).lerp(Color.WHITE, flash * 0.85)
		var lit_col := Color(0.46, 0.86, 1.0, 0.96).lerp(Color.WHITE, flash * 0.85)
		var dark_col := Color(0.08, 0.16, 0.38, 0.98).lerp(Color.WHITE, flash * 0.7)
		var gold_col := Color(0.92, 0.78, 0.44, 0.86)

		# Tilted gilded geometric halo behind monolith
		draw_set_transform(c, _bob_time * 0.45, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 32, gold_col, 2.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Upper & lower split sapphire diamond halves
		var sx := 22.0 * _hit_scale.x
		var sy := 36.0 * _hit_scale.y
		var top_half := PackedVector2Array([c + Vector2(0, -sy - 8), c + Vector2(sx, -8), c + Vector2(0, -2), c + Vector2(-sx, -8)])
		var bot_half := PackedVector2Array([c + Vector2(0, 2), c + Vector2(sx * 0.92, 8), c + Vector2(0, sy + 6), c + Vector2(-sx * 0.92, 8)])
		draw_colored_polygon(top_half, outer_col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -sy - 8), c + Vector2(0, -2), c + Vector2(-sx, -8)]), lit_col)
		draw_colored_polygon(bot_half, dark_col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 2), c + Vector2(sx * 0.92, 8), c + Vector2(0, sy + 6)]), outer_col)
		draw_polyline(top_half, Color(0.76, 0.96, 1.0, 0.9), 1.8, true)
		draw_polyline(bot_half, Color(0.56, 0.86, 1.0, 0.8), 1.6, true)

		# Levitating white-cyan arcane rune core inside the split monolith
		var core_r := 7.5 + (3.0 * _telegraph_alpha if _charging else sin(_bob_time * 4.5) * 1.2)
		draw_circle(c, core_r * 1.6, Color(0.48, 0.92, 1.0, 0.34))
		draw_circle(c, core_r, Color(0.92, 0.98, 1.0, 0.98))

	# 3 orbiting crystal shard satellites
	for i in range(3):
		var a := _bob_time * 2.5 + float(i) * (TAU / 3.0)
		var cp := c + Vector2(cos(a) * 44.0, sin(a) * 20.0)
		var diamond := PackedVector2Array([cp + Vector2(0, -9), cp + Vector2(5.5, 0), cp + Vector2(0, 9), cp + Vector2(-5.5, 0)])
		draw_colored_polygon(diamond, Color(0.62, 0.94, 1.0, 0.92 if _charging else 0.72))
		draw_polyline(diamond, Color(0.92, 0.98, 1.0, 0.8), 1.2, true)
	if _telegraph_alpha > 0.05:
		draw_arc(c, 34.0 + _telegraph_alpha * 16.0, 0.0, TAU, 24, Color(0.68, 0.96, 1.0, _telegraph_alpha * 0.85), 2.5, true)
	_draw_health_bar(-92.0, 56.0)
