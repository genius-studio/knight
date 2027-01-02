class_name AetherJelly
extends EnemyBase

var _anim_t: float = 0.0
var _cd_timer: float = 1.15
var _charging: bool = false
var _charge_timer: float = 0.0
var _pulse_ring_r: float = -1.0
var _pulse_ring_hit: bool = false

var _move_speed: float = 82.0
var _attack_damage: float = 16.0
var _telegraph_time: float = 0.72
var _attack_cooldown: float = 2.85
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null
var _core_light: PointLight2D


func _ready() -> void:
	super._ready()
	collision_mask = 1 # World collision prevents drifting beneath floors or into walls
	hit_radius = 44.0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 28.0
	col.shape = shape
	col.position = Vector2(0, -34)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_aether_jelly.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_aether_jelly.png", "res://assets/art/char_aether_jelly_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 118.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.48, 0.96, 0.92, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.65)
		_sprite.material = _mat
		add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(144, 2.0)
	_core_light.color = Color(0.45, 0.94, 0.92, 1.0)
	_core_light.energy = 0.85
	_core_light.texture_scale = 2.0
	_core_light.position = Vector2(0, -34)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 82.0))
	_attack_damage = roundf(float(config.get("attack_damage", 16.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.72))
	_attack_cooldown = float(config.get("attack_cooldown", 2.85))


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_t += delta
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	var spd_f := get_speed_factor()
	if _sprite != null:
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, sin(_anim_t * 2.1) * 7.0 - 34.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)
	if _core_light != null:
		_core_light.energy = (1.55 if _charging else 0.82) + sin(_anim_t * 2.8) * 0.14

	# Expand active shock-ring pulse
	if _pulse_ring_r >= 0.0:
		_pulse_ring_r += delta * 420.0
		if not _pulse_ring_hit and player_ref != null and is_instance_valid(player_ref):
			var d := (player_ref.global_position + Vector2(0.0, -36.0)).distance_to(global_position + Vector2(0.0, -34.0))
			if absf(d - _pulse_ring_r) <= 28.0:
				_pulse_ring_hit = true
				var push := 1.0 if player_ref.global_position.x >= global_position.x else -1.0
				player_ref.take_damage(_attack_damage, Vector2(push * 280.0, -210.0), enemy_id)
		if _pulse_ring_r > 210.0:
			_pulse_ring_r = -1.0

	if _stagger_timer > 0.0:
		if _charging:
			_charging = false
			_telegraph_alpha = 0.0
			_cd_timer = maxf(_cd_timer, 0.85)
			EnemyBase.release_attack_token(self)
		velocity = velocity.move_toward(Vector2.ZERO, 820.0 * delta)
	elif _hitstun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 820.0 * delta)
	elif player_ref != null and is_instance_valid(player_ref):
		var to_p := (player_ref.global_position + Vector2(0.0, -60.0)) - (global_position + Vector2(0.0, -34.0))
		var dist := to_p.length()
		var desired := Vector2(sin(_anim_t * 1.1) * 38.0, cos(_anim_t * 2.0) * 44.0)
		if dist < 680.0 and not _charging:
			desired += to_p.normalized() * _move_speed * 0.72
			desired = apply_air_altitude_leash(desired, 185.0, 55.0)
			if _cd_timer <= 0.0 and dist < 340.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
				_charging = true
				_charge_timer = _telegraph_time
				_telegraph_color = Color(0.42, 0.98, 0.92, 1.0)
				AudioManager.play_sfx("telegraph_ranged", -4.2, 0.04, 0.9)
		elif _charging:
			_charge_timer -= delta
			_telegraph_alpha = clampf(1.0 - _charge_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			desired = Vector2.ZERO
			if _charge_timer <= 0.0:
				_charging = false
				_telegraph_alpha = 0.0
				_pulse_ring_r = 28.0
				_pulse_ring_hit = false
				_drop_lantern_orbs()
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)
		velocity = velocity.lerp(desired * spd_f, minf(1.0, delta * 3.6))
	else:
		velocity = Vector2(sin(_anim_t * 0.9) * 30.0, cos(_anim_t * 1.6) * 24.0)

	move_and_slide()
	_check_contact_damage(42.0)
	queue_redraw()


func _drop_lantern_orbs() -> void:
	AudioManager.play_sfx("pogo_bounce", -5.5, 0.04, 0.75)
	var dirs: Array[Vector2] = [Vector2(-115.0, 125.0), Vector2(115.0, 125.0)]
	for v in dirs:
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(0.0, -8.0)
		proj.velocity = v
		proj.damage = roundf(_attack_damage * 0.85)
		proj.source_id = enemy_id
		proj.color = Color(0.48, 1.0, 0.90, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _draw() -> void:
	var c := Vector2(0.0, -34.0 + sin(_anim_t * 2.1) * 6.0)
	if _pulse_ring_r >= 0.0:
		var alpha := clampf(1.0 - (_pulse_ring_r / 210.0), 0.0, 0.9)
		draw_arc(c, _pulse_ring_r, 0.0, TAU, 36, Color(0.46, 0.98, 0.92, alpha), 6.0, true)
		draw_arc(c, maxf(1.0, _pulse_ring_r - 10.0), 0.0, TAU, 36, Color(0.82, 0.62, 1.0, alpha * 0.6), 2.5, true)

	if _sprite == null:
		# Bespoke translucent indigo-mint sky-jellyfish dome + golden core + 5 sine tentacles
		var flash := _flash_timer
		var squash := 1.0 + sin(_anim_t * 3.2) * 0.08
		var bell_pts := PackedVector2Array()
		for i in range(13):
			var a := PI + float(i) / 12.0 * PI
			bell_pts.append(c + Vector2(cos(a) * 32.0 * squash, sin(a) * 28.0 / squash))
		var bell_col := Color(0.24, 0.16, 0.56, 0.86).lerp(Color.WHITE, flash * 0.85)
		draw_colored_polygon(bell_pts, bell_col)
		draw_polyline(bell_pts, Color(0.48, 0.98, 0.92, 0.92), 2.4, true)
		# Golden inner lantern core
		var core_r := 9.0 + (_telegraph_alpha * 5.0)
		draw_circle(c + Vector2(0.0, -6.0), core_r * 1.5, Color(0.98, 0.84, 0.42, 0.34))
		draw_circle(c + Vector2(0.0, -6.0), core_r, Color(1.0, 0.92, 0.56, 0.96))
		# 5 flowing tentacles with pearl nodes
		for ti in range(5):
			var bx := -20.0 + float(ti) * 10.0
			var pts := PackedVector2Array()
			for si in range(5):
				var t := float(si) / 4.0
				var wx := bx + sin(_anim_t * 3.8 + float(ti) * 0.9 + t * 2.8) * (7.0 + t * 9.0)
				pts.append(c + Vector2(wx, 2.0 + t * 44.0))
			draw_polyline(pts, Color(0.54, 0.92, 0.98, 0.72), 2.2, true)
			draw_circle(pts[4], 2.8, Color(1.0, 0.92, 0.62, 0.90))

	if _telegraph_alpha > 0.05:
		draw_arc(c, 34.0 + _telegraph_alpha * 22.0, 0.0, TAU, 28, Color(0.48, 1.0, 0.92, _telegraph_alpha * 0.85), 2.6, true)
	_draw_health_bar(-90.0, 58.0)
