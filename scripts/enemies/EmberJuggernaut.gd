class_name EmberJuggernaut
extends EnemyBase

enum State { PATROL, TELEGRAPH, SLAM, RECOVER }

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _cd_timer: float = 0.6
var _facing: float = -1.0

var _move_speed: float = 95.0
var _slam_damage: float = 24.0
var _wave_damage: float = 16.0
var _telegraph_time: float = 0.64
var _attack_cooldown: float = 2.35
var _sprite: Sprite2D
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial


func _ready() -> void:
	super._ready()
	blocks_front = true
	hit_radius = 52.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(68, 92)
	col.shape = shape
	col.position = Vector2(0, -46)
	add_child(col)

	_sprite = Sprite2D.new()
	var has_bespoke := ResourceLoader.exists("res://assets/art/char_ember_juggernaut.png")
	var tex := GlowTextureFactory.make_lit_texture(
		"res://assets/art/char_ember_juggernaut.png" if has_bespoke else "res://assets/art/char_thorn_sentinel.png",
		"res://assets/art/char_ember_juggernaut_n.png" if has_bespoke else "res://assets/art/char_thorn_sentinel_n.png"
	)
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 152.0 / maxf(ts.y, 1.0)
		_base_scale = Vector2(s, s)
		_sprite.scale = _base_scale
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(1.0, 0.56, 0.20, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.62)
	_mat.set_shader_parameter("recolor_amount", 0.0 if has_bespoke else 0.85)
	_mat.set_shader_parameter("recolor_dark", Color(0.14, 0.05, 0.04, 1.0))
	_mat.set_shader_parameter("recolor_mid", Color(0.68, 0.24, 0.10, 1.0))
	_mat.set_shader_parameter("recolor_bright", Color(1.0, 0.82, 0.36, 1.0))
	_sprite.material = _mat
	add_child(_sprite)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	blocks_front = true
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 95.0))
	_slam_damage = roundf(float(config.get("slam_damage", 24.0)) * dmg_scale)
	_wave_damage = roundf(float(config.get("wave_damage", 16.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.64))
	_attack_cooldown = float(config.get("attack_cooldown", 2.35))


func _knockback_resistance() -> float:
	return 0.35


func is_parryable_attack() -> bool:
	return _state == State.TELEGRAPH and _state_timer < 0.16


func _on_staggered() -> void:
	_state = State.RECOVER
	_state_timer = 0.25
	_cd_timer = maxf(_cd_timer, 0.85)
	_telegraph_alpha = 0.0


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_process_base_timers(delta)
	if _cd_timer > 0.0:
		_cd_timer = maxf(0.0, _cd_timer - delta)
	velocity.y += 1800.0 * delta

	var spd_f := get_speed_factor()
	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0 or _hitstun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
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
			if is_on_wall():
				_facing *= -1.0
			_guard_patrol_ledge()
			if can_detect_player(420.0) and absf(dx) > 16.0:
				_facing = signf(dx)
				if dist < 240.0 and _cd_timer <= 0.0 and absf(player_ref.global_position.y - global_position.y) < 140.0 and EnemyBase.try_acquire_attack_token(self, 1.45):
					_state = State.TELEGRAPH
					_state_timer = _telegraph_time
					_telegraph_color = Color(1.0, 0.62, 0.20, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -3.0, 0.06)
				else:
					velocity.x = lerpf(velocity.x, _facing * _move_speed * spd_f, minf(1.0, delta * 4.5))
			else:
				velocity.x = lerpf(velocity.x, _facing * _move_speed * 0.6 * spd_f, minf(1.0, delta * 4.0))
			_check_contact_damage(56.0)

		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_execute_ember_slam()

		State.SLAM:
			_telegraph_alpha = 0.0
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.55
				_cd_timer = _attack_cooldown
				EnemyBase.release_attack_token(self)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.PATROL

	move_and_slide()
	queue_redraw()


func _execute_ember_slam() -> void:
	_state = State.SLAM
	_state_timer = 0.30
	AudioManager.play_sfx("slam_impact", -2.0, 0.06)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.add_shake(0.36, Vector2.DOWN)
		if global_position.distance_to(player_ref.global_position) <= 118.0:
			player_ref.take_damage(_slam_damage, Vector2(signf(player_ref.global_position.x - global_position.x) * 380.0, -260.0), enemy_id)
	var dirs: Array[float] = [-1.0, 1.0]
	for d in dirs:
		var wave := EnemyProjectile.new()
		wave.global_position = global_position + Vector2(d * 46.0, -22.0)
		wave.velocity = Vector2(d * 340.0, 0.0)
		wave.damage = _wave_damage
		wave.source_id = enemy_id
		wave.color = Color(1.0, 0.48, 0.16, 1.0)
		wave.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(wave)
		else:
			get_parent().add_child(wave)


func _draw() -> void:
	draw_arc(Vector2(0, -60), 46.0, 0.0, TAU, 28, Color(1.0, 0.52, 0.18, 0.25), 2.4, true)
	if _telegraph_alpha > 0.05:
		var c := Vector2(_facing * 42.0, -76.0)
		var sz := 14.0 + _telegraph_alpha * 16.0
		var col := Color(_telegraph_color.r, _telegraph_color.g, _telegraph_color.b, _telegraph_alpha)
		draw_line(c + Vector2(-sz, 0), c + Vector2(sz, 0), col, 3.0)
		draw_line(c + Vector2(0, -sz), c + Vector2(0, sz), col, 3.0)
