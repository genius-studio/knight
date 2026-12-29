class_name HollowedStag
extends EnemyBase

enum State { PATROL, TELEGRAPH_CHARGE, CHARGE, TELEGRAPH_STOMP, STOMP, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.7
var _facing: float = -1.0
var _move_speed: float = 165.0
var _charge_speed: float = 640.0
var _charge_damage: float = 22.0
var _stomp_damage: float = 18.0
var _telegraph_time: float = 0.48
var _attack_cooldown: float = 1.28
var _anim_time: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 52.0
	body_height = 140.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(78, 96)
	col.shape = shape
	col.position = Vector2(0, -48)
	add_child(col)

	_sprite = Sprite2D.new()
	var use_bespoke := ResourceLoader.exists("res://assets/art/char_hollowed_stag.png")
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_hollowed_stag.png", "res://assets/art/char_hollowed_stag_n.png") if use_bespoke else GlowTextureFactory.load_tex("res://assets/art/char_bramble_stalker.png")
	if tex != null:
		_sprite.texture = tex
		var s := 148.0 / maxf(tex.get_size().y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -tex.get_size().y * 0.46)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.55, 0.96, 1.0, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.62)
	_mat.set_shader_parameter("rage_tint", 0.0 if use_bespoke else 0.28)
	_mat.set_shader_parameter("rage_color", Color(0.38, 0.78, 1.0, 1.0))
	_mat.set_shader_parameter("emissive_boost", 1.04 if use_bespoke else 1.08)
	_sprite.material = _mat
	add_child(_sprite)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	light.color = Color(0.55, 0.90, 1.0, 1.0)
	light.energy = 1.1
	light.texture_scale = 2.6
	light.position = Vector2(0, -70)
	add_child(light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 165.0))
	_charge_speed = float(config.get("charge_speed", 640.0))
	_charge_damage = roundf(float(config.get("charge_damage", 22.0)) * dmg_scale)
	_stomp_damage = roundf(float(config.get("stomp_damage", 18.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.48))
	_attack_cooldown = float(config.get("attack_cooldown", 1.28))


func is_parryable_attack() -> bool:
	return (_state == State.CHARGE and _state_timer > 0.14) or (_state == State.TELEGRAPH_CHARGE and _state_timer < 0.16)


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.65
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.22


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	velocity.y += 1550.0 * delta

	var spd_f := get_speed_factor()
	var dx := 0.0
	var dist := 9999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = global_position.distance_to(player_ref.global_position)

	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)
	elif _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
	else:
		match _state:
			State.PATROL:
				_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
				_state_timer -= delta
				if absf(dx) > 16.0:
					_facing = signf(dx)
				if is_on_floor() and not _has_floor_ahead(_facing):
					velocity.x = 0.0
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 5.0))
				if _state_timer <= 0.0 and dist < 520.0:
					if absf(dx) < 160.0:
						_state = State.TELEGRAPH_STOMP
						_state_timer = _telegraph_time
						_telegraph_color = Color(0.55, 0.92, 1.0, 1.0)
					else:
						_state = State.TELEGRAPH_CHARGE
						_state_timer = _telegraph_time
						_telegraph_color = Color(1.0, 0.80, 0.42, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -2.5, 0.05)
				_check_contact_damage(56.0)

			State.TELEGRAPH_CHARGE:
				velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
				_state_timer -= delta
				_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
				if _state_timer <= 0.0:
					_state = State.CHARGE
					_state_timer = 0.44
					velocity.x = _facing * _charge_speed * spd_f
					AudioManager.play_sfx("dash", -2.0, 0.05)

			State.CHARGE:
				_telegraph_alpha = 0.0
				_state_timer -= delta
				var my_c := global_position + Vector2(0, -48)
				if _damage_cooldown <= 0.0 and player_ref != null and my_c.distance_to(player_ref.global_position + Vector2(0, -36)) <= 72.0:
					_damage_cooldown = 0.65
					player_ref.take_damage(_charge_damage, Vector2(_facing * 390.0, -250.0), enemy_id)
				if _state_timer <= 0.0 or is_on_wall():
					_state = State.RECOVER
					_state_timer = 0.55

			State.TELEGRAPH_STOMP:
				velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
				_state_timer -= delta
				_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
				if _state_timer <= 0.0:
					_state = State.STOMP
					_state_timer = 0.3
					AudioManager.play_sfx("slam_impact", -2.0, 0.06)
					for dir in [-1.0, 1.0]:
						var p := EnemyProjectile.new()
						p.source_id = enemy_id
						p.damage = _stomp_damage
						p.player_ref = player_ref
						p.velocity = Vector2(dir * 420.0, -30.0)
						p.global_position = global_position + Vector2(dir * 38.0, -24.0)
						if fx_container != null:
							fx_container.add_child(p)
						else:
							get_parent().add_child(p)

			State.STOMP:
				_telegraph_alpha = 0.0
				_state_timer -= delta
				if _state_timer <= 0.0:
					_state = State.RECOVER
					_state_timer = 0.50

			State.RECOVER:
				velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					_state = State.PATROL
					_state_timer = _attack_cooldown

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	if _sprite != null and _sprite.texture != null:
		var base_s := 148.0 / maxf(_sprite.texture.get_size().y, 1.0)
		apply_hit_visuals(_sprite, Vector2(base_s * _facing, base_s))
	if _mat != null:
		_mat.set_shader_parameter("flash_amount", _flash_timer)
		_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	# Glowing spectral stag antlers crown
	var hx := _facing * 26.0
	var hy := -104.0 + sin(_anim_time * 3.2) * 3.0
	for s in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([
			Vector2(hx, hy),
			Vector2(hx + s * 14.0, hy - 22.0),
			Vector2(hx + s * 28.0, hy - 44.0),
		]), Color(0.72, 0.98, 1.0, 0.88), 3.2, true)
		draw_line(Vector2(hx + s * 14.0, hy - 22.0), Vector2(hx + s * 6.0, hy - 36.0), Color(0.86, 1.0, 1.0, 0.82), 2.4, true)

	_draw_telegraph_ring(Vector2(_facing * 20.0, -56.0), 58.0)
	_draw_health_bar(-142.0, 96.0)
