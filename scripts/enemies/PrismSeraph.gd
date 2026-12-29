class_name PrismSeraph
extends EnemyBase

enum BossState { HOVER, TELEGRAPH_SWOOP, SWOOP, TELEGRAPH_FEATHERS, FEATHERS, TELEGRAPH_MIRAGE, MIRAGE, RECOVER }

var _state: BossState = BossState.HOVER
var _state_timer: float = 0.82
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _anim_time: float = 0.0
var _swoops_left: int = 0
var _dive_dir: Vector2 = Vector2.DOWN
var _ring_stage: int = 0
var _ring_tick: float = 0.0

var _move_speed: float = 205.0
var _swoop_speed: float = 920.0
var _feather_damage: float = 20.0
var _swoop_damage: float = 26.0
var _mirage_damage: float = 24.0
var _telegraph_time: float = 0.50
var _attack_cooldown: float = 1.15
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null
var _core_light: PointLight2D
var _mirage_y: float = 840.0


func _ready() -> void:
	super._ready()
	collision_mask = 0 # Six-winged stained-glass angelic duelist
	hit_radius = 82.0
	body_height = 250.0
	boss_parries_required = 2
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 44.0
	shape.height = 112.0
	col.shape = shape
	col.position = Vector2(0, -68)
	add_child(col)

	if ResourceLoader.exists("res://assets/art/char_prism_seraph.png"):
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/char_prism_seraph.png", "res://assets/art/char_prism_seraph_n.png")
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 290.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.5)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.68, 0.92, 1.0, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.62)
		_sprite.material = _mat
		add_child(_sprite)

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(224, 1.9)
	_core_light.color = Color(0.72, 0.88, 1.0, 1.0)
	_core_light.energy = 1.60
	_core_light.texture_scale = 3.8
	_core_light.position = Vector2(0, -76)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.18, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 205.0))
	_swoop_speed = float(config.get("swoop_speed", 920.0))
	_feather_damage = roundf(float(config.get("feather_damage", 20.0)) * dmg_scale)
	_swoop_damage = roundf(float(config.get("swoop_damage", 26.0)) * dmg_scale)
	_mirage_damage = roundf(float(config.get("mirage_damage", 24.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.50))
	_attack_cooldown = float(config.get("attack_cooldown", 1.15))
	GameState.boss_updated.emit(true, "prism_seraph", hp, max_hp)
	AudioManager.play_sfx("boss_roar", -2.0, 0.14)


func is_parryable_attack() -> bool:
	if _state == BossState.SWOOP or (_state == BossState.TELEGRAPH_SWOOP and _state_timer < 0.14):
		return true
	if _state == BossState.MIRAGE or (_state == BossState.TELEGRAPH_MIRAGE and _state_timer < 0.14):
		return true
	return false


func _on_staggered() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.65
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.08


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	super.take_damage(amount, knockback, is_crit, hit_info)
	if not _dead:
		if _phase == 1 and hp <= max_hp * EnemyBase.get_boss_phase_threshold(enemy_id):
			_phase = 2
			AudioManager.play_sfx("boss_roar", -0.8, 0.20)
			if _core_light != null:
				_core_light.color = Color(1.0, 0.82, 0.44, 1.0)
				_core_light.energy = 2.0
			if player_ref != null and player_ref.camera_rig != null:
				player_ref.camera_rig.add_shake(0.72)
		GameState.boss_updated.emit(true, "prism_seraph", hp, max_hp)


func _die() -> void:
	GameState.boss_updated.emit(false, "", 0.0, 1.0)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.hitstop(0.14, 0.1)
		player_ref.camera_rig.add_shake(0.85)
	super._die()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	var spd_f := get_speed_factor()
	var p_mult := 1.25 if _phase == 2 else 1.0

	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale, Vector2(0.0, -68.0))
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var p_pos := player_ref.global_position if (player_ref != null and is_instance_valid(player_ref)) else Vector2(800.0, 860.0)
	var dx := p_pos.x - global_position.x
	var min_x := 220.0
	var max_x := 1980.0
	if player_ref != null and player_ref.camera_rig != null:
		max_x = maxf(600.0, player_ref.camera_rig.room_bounds.size.x - 240.0)

	match _state:
		BossState.HOVER:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			_state_timer -= delta
			if absf(dx) > 16.0:
				_facing = signf(dx)
			var target_pos := Vector2(clampf(p_pos.x - _facing * 320.0, min_x, max_x), 540.0 + sin(_anim_time * 2.8) * 28.0)
			velocity = velocity.lerp((target_pos - global_position).limit_length(1.0) * _move_speed * p_mult * spd_f, minf(1.0, delta * 4.2))
			if _state_timer <= 0.0:
				var dist := absf(dx)
				# 0=swoop, 1=feathers, 2=mirage — close favors mirage/feathers, far favors swoop/mirage
				var weights: Array[float] = [0.44, 0.24, 0.32]
				if dist < 280.0:
					weights = [0.22, 0.36, 0.42]
				_pattern_idx = EnemyBase.pick_weighted_attack(weights, _pattern_idx)
				if _pattern_idx == 0:
					_swoops_left = 2 if _phase == 2 else 1
					_begin_swoop(p_pos, p_mult)
				elif _pattern_idx == 1:
					_state = BossState.TELEGRAPH_FEATHERS
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(0.68, 0.94, 1.0, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -2.5, 0.14)
				else:
					_state = BossState.TELEGRAPH_MIRAGE
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(1.0, 0.90, 0.42, 1.0)
					AudioManager.play_sfx("telegraph_boss", -2.5, 0.12)

		BossState.TELEGRAPH_SWOOP:
			velocity = velocity.lerp(-_dive_dir * 60.0, minf(1.0, delta * 7.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer > 0.16:
				_dive_dir = ((p_pos + Vector2(0.0, -32.0)) - (global_position + Vector2(0.0, -68.0))).normalized()
				_facing = 1.0 if _dive_dir.x >= 0.0 else -1.0
			if _state_timer <= 0.0:
				_state = BossState.SWOOP
				_state_timer = 0.46
				_telegraph_alpha = 0.0
				velocity = _dive_dir * _swoop_speed * p_mult * spd_f
				AudioManager.play_sfx("slash_3", -2.0, 0.16)

		BossState.SWOOP:
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -68.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 78.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_swoop_damage, Vector2(_facing * 420.0, -240.0), enemy_id)
			if _state_timer <= 0.0 or global_position.y >= 850.0:
				_swoops_left -= 1
				if _swoops_left > 0:
					global_position.y = minf(global_position.y, 600.0)
					_begin_swoop(p_pos, p_mult)
				else:
					_state = BossState.RECOVER
					_state_timer = 0.44 / p_mult

		BossState.TELEGRAPH_FEATHERS:
			var center_hi := Vector2((min_x + max_x) * 0.5, 500.0)
			velocity = velocity.lerp((center_hi - global_position) * 4.2, minf(1.0, delta * 5.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.FEATHERS
				_ring_stage = 2 if _phase == 2 else 1
				_ring_tick = 0.0
				_telegraph_alpha = 0.0
				velocity = Vector2.ZERO

		BossState.FEATHERS:
			_ring_tick -= delta
			if _ring_tick <= 0.0 and _ring_stage > 0:
				var offset_ang := 0.0 if (_ring_stage % 2 == 1) else (PI / 8.0)
				_fire_feather_ring(offset_ang)
				_ring_stage -= 1
				_ring_tick = 0.34
			if _ring_stage <= 0:
				_state = BossState.RECOVER
				_state_timer = 0.44 / p_mult

		BossState.TELEGRAPH_MIRAGE:
			_mirage_y = clampf(p_pos.y - 6.0, 520.0, 858.0)
			velocity = velocity.lerp(Vector2(0.0, (_mirage_y - global_position.y) * 5.8), minf(1.0, delta * 7.0))
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.MIRAGE
				_state_timer = 0.54
				_telegraph_alpha = 0.0
				if absf(dx) > 10.0:
					_facing = signf(dx)
				var mirage_mult := 1.15 if _phase == 2 else 1.05
				velocity = Vector2(_facing * (_swoop_speed * mirage_mult) * p_mult * spd_f, 0.0)
				AudioManager.play_sfx("dash", -1.5, 0.14)

		BossState.MIRAGE:
			_state_timer -= delta
			velocity.y = (_mirage_y - global_position.y) * 4.5
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -68.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 96.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_mirage_damage, Vector2(_facing * 440.0, -240.0), enemy_id)
			if _state_timer <= 0.0 or global_position.x < min_x - 30.0 or global_position.x > max_x + 30.0:
				_state = BossState.RECOVER
				_state_timer = 0.44 / p_mult

		BossState.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 980.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.HOVER
				_state_timer = _attack_cooldown / p_mult

	global_position.x = clampf(global_position.x, min_x - 40.0, max_x + 40.0)
	global_position.y = clampf(global_position.y, 380.0, 860.0)
	move_and_slide()
	_check_contact_damage(62.0)
	queue_redraw()


func _begin_swoop(p_pos: Vector2, p_mult: float) -> void:
	_state = BossState.TELEGRAPH_SWOOP
	_state_timer = _telegraph_time / p_mult
	_dive_dir = ((p_pos + Vector2(0.0, -32.0)) - (global_position + Vector2(0.0, -68.0))).normalized()
	_facing = 1.0 if _dive_dir.x >= 0.0 else -1.0
	_telegraph_color = Color(1.0, 0.90, 0.42, 1.0)
	AudioManager.play_sfx("telegraph_boss", -2.2, 0.14)


func _fire_feather_ring(angle_offset: float) -> void:
	AudioManager.play_sfx("slash_1", -3.0, 0.24)
	var origin := global_position + Vector2(0.0, -68.0)
	for i in range(8):
		var ang := angle_offset + float(i) * (TAU / 8.0)
		var proj := EnemyProjectile.new()
		proj.global_position = origin + Vector2(cos(ang), sin(ang)) * 34.0
		proj.velocity = Vector2(cos(ang), sin(ang)) * 410.0
		proj.damage = _feather_damage
		proj.source_id = enemy_id
		proj.color = Color(0.66, 0.94, 1.0, 1.0) if _phase == 1 else Color(1.0, 0.84, 0.46, 1.0)
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)
	# Aimed feather directly toward the player so standing still beneath PrismSeraph is punished
	if player_ref != null and is_instance_valid(player_ref):
		var aim_dir := ((player_ref.global_position + Vector2(0.0, -36.0)) - origin).normalized()
		if aim_dir.length_squared() < 0.01:
			aim_dir = Vector2.DOWN
		var aimed := EnemyProjectile.new()
		aimed.global_position = origin + aim_dir * 34.0
		aimed.velocity = aim_dir * 450.0
		aimed.damage = _feather_damage
		aimed.source_id = enemy_id
		aimed.color = Color(1.0, 0.90, 0.48, 1.0)
		aimed.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(aimed)
		else:
			get_parent().add_child(aimed)


func _draw() -> void:
	var c := Vector2(0.0, -68.0)
	if _state == BossState.TELEGRAPH_SWOOP and _telegraph_alpha > 0.1:
		draw_line(c, c + _dive_dir * 420.0, Color(1.0, 0.88, 0.42, _telegraph_alpha * 0.65), 4.0)
	if _sprite == null:
		var flash := _flash_timer
		var primary := (Color(0.54, 0.86, 1.0, 0.95) if _phase == 1 else Color(1.0, 0.84, 0.42, 0.96)).lerp(Color.WHITE, flash * 0.85)
		var accent := Color(0.84, 0.62, 1.0, 0.90) if _phase == 1 else Color(1.0, 0.50, 0.36, 0.94)
		var gold := Color(0.96, 0.88, 0.54, 0.94)

		# Six radiant stained-glass seraph wings (3 pairs)
		var flap := sin(_anim_time * 4.4) * 14.0
		var wing_specs: Array[Array] = [
			[-1.0, -28.0, 118.0, 48.0, primary],
			[-1.0, 4.0, 96.0, 32.0, accent],
			[-1.0, 30.0, 68.0, 22.0, primary.lightened(0.18)],
		]
		for side in [-1.0, 1.0]:
			for ws in wing_specs:
				var wy: float = float(ws[1])
				var wlen: float = float(ws[2])
				var wh: float = float(ws[3])
				var wcol: Color = ws[4]
				var pts := PackedVector2Array([
					c + Vector2(side * 12.0, wy),
					c + Vector2(side * (wlen * 0.6), wy - wh * 0.85 + flap * 0.5),
					c + Vector2(side * wlen, wy - wh * 0.25 + flap),
					c + Vector2(side * (wlen * 0.52), wy + wh * 0.35),
				])
				draw_colored_polygon(pts, Color(wcol.r, wcol.g, wcol.b, 0.72))
				draw_polyline(pts, gold, 1.8, true)

		# Rotating prismatic halo & angelic silhouette core
		draw_arc(c + Vector2(0.0, -32.0), 34.0, 0.0, TAU, 32, gold, 2.6, true)
		var robe := PackedVector2Array([c + Vector2(-24, -18), c + Vector2(24, -18), c + Vector2(14, 52), c + Vector2(0, 66), c + Vector2(-14, 52)])
		draw_colored_polygon(robe, Color(0.16, 0.24, 0.44, 0.96).lerp(Color.WHITE, flash * 0.8))
		draw_polyline(robe, primary, 2.6, true)
		draw_circle(c + Vector2(0.0, -32.0), 14.0, Color(0.95, 0.98, 1.0, 0.98))
		# Held radiant blade
		draw_line(c + Vector2(_facing * 18.0, 4.0), c + Vector2(_facing * 78.0, -28.0), gold, 4.5, true)
		draw_line(c + Vector2(_facing * 18.0, 4.0), c + Vector2(_facing * 78.0, -28.0), Color.WHITE, 2.0, true)

	if is_parryable_attack():
		_draw_telegraph_ring(c + Vector2(_facing * 36.0, 0.0), 66.0)
	elif _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 74.0)
