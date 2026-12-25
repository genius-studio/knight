class_name ShadeAssassin
extends EnemyBase

enum State { PATROL, BLINK_OUT, TELEGRAPH, LUNGE, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _cd_timer: float = 0.4
var _facing: float = -1.0

var _move_speed: float = 210.0
var _lunge_speed: float = 720.0
var _attack_damage: float = 18.0
var _telegraph_time: float = 0.40
var _attack_cooldown: float = 1.65
var _sprite: Sprite2D
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	hit_radius = 40.0
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 16.0
	shape.height = 56.0
	col.shape = shape
	col.position = Vector2(0, -40)
	add_child(col)

	_sprite = Sprite2D.new()
	var use_bespoke := ResourceLoader.exists("res://assets/art/char_shade_assassin.png")
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_shade_assassin.png", "res://assets/art/char_shade_assassin_n.png") if use_bespoke else GlowTextureFactory.make_lit_texture("res://assets/art/char_spirit_knight.png", "res://assets/art/char_spirit_knight_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 112.0 / maxf(ts.y, 1.0)
		_base_scale = Vector2(s, s)
		_sprite.scale = _base_scale
		_sprite.offset = Vector2(0, -ts.y * 0.46)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.84, 0.56, 1.0, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.96)
	_mat.set_shader_parameter("recolor_amount", 0.0 if use_bespoke else 0.85)
	_mat.set_shader_parameter("recolor_dark", Color(0.08, 0.04, 0.16, 1.0))
	_mat.set_shader_parameter("recolor_mid", Color(0.38, 0.18, 0.68, 1.0))
	_mat.set_shader_parameter("recolor_bright", Color(0.88, 0.72, 1.0, 1.0))
	_mat.set_shader_parameter("emissive_boost", 1.18)
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 210.0))
	_lunge_speed = float(config.get("lunge_speed", 720.0))
	_attack_damage = roundf(float(config.get("attack_damage", 18.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.40))
	_attack_cooldown = float(config.get("attack_cooldown", 1.65))


func is_parryable_attack() -> bool:
	return _state == State.LUNGE or (_state == State.TELEGRAPH and _state_timer < 0.14)


func _knockback_resistance() -> float:
	return 1.05


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1650.0 * delta

	var spd_f := get_speed_factor()
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 960.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var dx := 0.0
	var dist := 9999.0
	if player_ref != null and is_instance_valid(player_ref):
		dx = player_ref.global_position.x - global_position.x
		dist = player_ref.global_position.distance_to(global_position)

	match _state:
		State.PATROL:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			modulate.a = 1.0
			if is_on_wall():
				_facing *= -1.0
			if can_detect_player(460.0) and absf(dx) > 12.0:
				_facing = signf(dx)
				if dist < 440.0 and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 180.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
					_state = State.BLINK_OUT
					_state_timer = 0.24
					velocity.x = 0.0
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 8.0))
			else:
				velocity.x = lerpf(velocity.x, _facing * _move_speed * 0.65 * spd_f, minf(1.0, delta * 6.0))
			_check_contact_damage(42.0)

		State.BLINK_OUT:
			velocity.x = 0.0
			_state_timer -= delta
			modulate.a = maxf(0.18, _state_timer / 0.24)
			if _state_timer <= 0.0:
				modulate.a = 1.0
				if player_ref != null and is_instance_valid(player_ref):
					# Appear behind the player safely without clipping into solid cliff terrain!
					var p_pos := player_ref.global_position
					var p_face := player_ref.facing if "facing" in player_ref else 1.0
					var max_x := 2260.0
					if player_ref.camera_rig != null:
						max_x = maxf(400.0, player_ref.camera_rig.room_bounds.size.x - 90.0)
					var cands: Array[Vector2] = [
						Vector2(clampf(p_pos.x - p_face * 112.0, 90.0, max_x), p_pos.y),
						Vector2(clampf(p_pos.x - p_face * 72.0, 90.0, max_x), p_pos.y),
						Vector2(clampf(p_pos.x - p_face * 144.0, 90.0, max_x), p_pos.y - 64.0),
						Vector2(clampf(p_pos.x + p_face * 112.0, 90.0, max_x), p_pos.y),
						Vector2(clampf(p_pos.x + p_face * 72.0, 90.0, max_x), p_pos.y),
						Vector2(clampf(p_pos.x + p_face * 144.0, 90.0, max_x), p_pos.y - 64.0),
						Vector2(clampf(p_pos.x, 90.0, max_x), p_pos.y),
					]
					var res := find_safe_teleport_position(cands, 17.0, 58.0, -40.0)
					global_position = res["pos"]
					_facing = 1.0 if p_pos.x >= global_position.x else -1.0
					DebugLogger.log_event("enemy_teleport", {
						"enemy": enemy_id,
						"ok": bool(res["ok"]),
						"blocked": int(res["blocked_count"]),
						"pos": [roundi(global_position.x), roundi(global_position.y)],
					})
				_state = State.TELEGRAPH
				_state_timer = _telegraph_time
				_telegraph_color = Color(1.0, 0.84, 0.40, 1.0)
				AudioManager.play_sfx("telegraph_melee", -3.5, 0.08)

		State.TELEGRAPH:
			velocity.x = 0.0
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.25, 1.0)
			if _state_timer <= 0.0:
				_state = State.LUNGE
				_state_timer = 0.24
				velocity.x = _facing * _lunge_speed * spd_f
				AudioManager.play_sfx("slash_3", -3.0, 0.10)

		State.LUNGE:
			_telegraph_alpha = 0.0
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and global_position.distance_to(player_ref.global_position) <= 56.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_attack_damage, Vector2(_facing * 380.0, -220.0))
			if _state_timer <= 0.0:
				EnemyBase.release_attack_token(self)
				_state = State.RECOVER
				_state_timer = 0.42
				_cd_timer = _attack_cooldown

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _draw() -> void:
	# Violet shadow aura ring + golden parryable star glint
	draw_arc(Vector2(0, -44), 32.0, 0.0, TAU, 24, Color(0.68, 0.36, 1.0, 0.28), 2.0, true)
	if _telegraph_alpha > 0.05:
		var c := Vector2(_facing * 30.0, -56.0)
		var sz := 12.0 + _telegraph_alpha * 14.0
		var col := Color(_telegraph_color.r, _telegraph_color.g, _telegraph_color.b, _telegraph_alpha)
		draw_line(c + Vector2(-sz, 0), c + Vector2(sz, 0), col, 2.8)
		draw_line(c + Vector2(0, -sz), c + Vector2(0, sz), col, 2.8)
		draw_circle(c, 4.5 * _telegraph_alpha, Color(1.0, 0.98, 0.85, _telegraph_alpha))
