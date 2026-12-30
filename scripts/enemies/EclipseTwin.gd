class_name EclipseTwin
extends EnemyBase

enum BossState { IDLE, BLINK_SIDE, TELEGRAPH_DASH, DASH, TELEGRAPH_PLUNGE, PLUNGE, TELEGRAPH_WAVE, WAVE, RECOVER }

var is_umbra: bool = false
var partner: EclipseTwin = null

var _state: BossState = BossState.IDLE
var _state_timer: float = 0.70
var _facing: float = -1.0
var _phase: int = 1
var _pattern_idx: int = 0
var _anim_time: float = 0.0
var _chains_left: int = 0

var _move_speed: float = 210.0
var _dash_speed: float = 900.0
var _slash_damage: float = 22.0
var _plunge_damage: float = 25.0
var _wave_damage: float = 19.0
var _telegraph_time: float = 0.46
var _attack_cooldown: float = 1.25
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null
var _core_light: PointLight2D


func _ready() -> void:
	super._ready()
	hit_radius = 66.0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(78, 138)
	col.shape = shape
	col.position = Vector2(0, -69)
	add_child(col)
	body_height = 240.0
	boss_parries_required = 2

	_core_light = PointLight2D.new()
	_core_light.texture = GlowTextureFactory.get_radial_glow(192, 1.9)
	_core_light.color = Color(0.66, 0.48, 1.0, 1.0) if is_umbra else Color(1.0, 0.80, 0.36, 1.0)
	_core_light.energy = 0.65
	_core_light.texture_scale = 2.6
	_core_light.position = Vector2(0, -86)
	add_child(_core_light)


func apply_config(config: Dictionary, depth: int) -> void:
	super.apply_config(config, depth)
	is_umbra = (enemy_id == "eclipse_umbra")
	_state_timer = 1.35 if is_umbra else 0.65
	if _core_light != null:
		_core_light.color = Color(0.68, 0.48, 1.0, 1.0) if is_umbra else Color(1.0, 0.82, 0.36, 1.0)
	var sprite_path := "res://assets/art/char_eclipse_umbra.png" if is_umbra else "res://assets/art/char_eclipse_sol.png"
	var norm_path := "res://assets/art/char_eclipse_umbra_n.png" if is_umbra else "res://assets/art/char_eclipse_sol_n.png"
	if ResourceLoader.exists(sprite_path) and _sprite == null:
		_sprite = Sprite2D.new()
		var tex := GlowTextureFactory.make_lit_texture(sprite_path, norm_path)
		if tex != null:
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 228.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.48)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/sprite_living.gdshader")
		_mat.set_shader_parameter("rim_color", Color(0.72, 0.50, 1.0, 1.0) if is_umbra else Color(1.0, 0.84, 0.40, 1.0))
		_mat.set_shader_parameter("rim_strength", 0.58)
		_sprite.material = _mat
		add_child(_sprite)

	var asc := GameState.get_ascension_modifiers()
	var dmg_scale := pow(1.16, float(maxi(0, depth - 1))) * float(asc["dmg_mult"])
	_move_speed = float(config.get("move_speed", 210.0))
	_dash_speed = float(config.get("dash_speed", 900.0))
	_slash_damage = roundf(float(config.get("slash_damage", 22.0)) * dmg_scale)
	_plunge_damage = roundf(float(config.get("plunge_damage", 25.0)) * dmg_scale)
	_wave_damage = roundf(float(config.get("wave_damage", 19.0)) * dmg_scale)
	_telegraph_time = float(config.get("telegraph_time", 0.46))
	_attack_cooldown = float(config.get("attack_cooldown", 1.25))
	_emit_combined_boss_bar()
	if not is_umbra:
		AudioManager.play_sfx("boss_roar", -1.6, 0.08)


func _emit_combined_boss_bar() -> void:
	var cur := maxf(0.0, hp)
	var tot := maxf(1.0, max_hp)
	if partner != null and is_instance_valid(partner):
		if not partner._dead:
			cur += maxf(0.0, partner.hp)
		tot += maxf(0.0, partner.max_hp)
	if cur <= 0.0 and (partner == null or not is_instance_valid(partner) or partner._dead):
		GameState.boss_updated.emit(false, "", 0.0, 1.0)
	else:
		GameState.boss_updated.emit(true, "eclipse_twins", cur, tot)


func on_partner_fallen() -> void:
	if _dead or _phase == 2:
		return
	_phase = 2
	AudioManager.play_sfx("boss_roar", -0.6, 0.14)
	if _core_light != null:
		_core_light.color = Color(1.0, 0.36, 0.44, 1.0)
		_core_light.energy = 2.0
	if _mat != null:
		_mat.set_shader_parameter("rage_tint", 0.46)
		_mat.set_shader_parameter("rage_color", Color(1.0, 0.36, 0.44, 1.0))
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.add_shake(0.75)
	_emit_combined_boss_bar()


func is_parryable_attack() -> bool:
	return _state == BossState.DASH or (_state == BossState.TELEGRAPH_DASH and _state_timer < 0.15)


func _on_staggered() -> void:
	_state = BossState.RECOVER
	_state_timer = 0.65
	_chains_left = 0
	_telegraph_alpha = 0.0
	velocity.x = 0.0


func _knockback_resistance() -> float:
	return 0.08


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	super.take_damage(amount, knockback, is_crit, hit_info)
	if not _dead:
		_emit_combined_boss_bar()


func _die() -> void:
	var partner_alive := partner != null and is_instance_valid(partner) and not partner._dead
	if partner_alive:
		var tot := max_hp + partner.max_hp
		GameState.boss_updated.emit(true, "eclipse_twins", maxf(0.0, partner.hp), maxf(1.0, tot))
		partner.on_partner_fallen()
	else:
		GameState.boss_updated.emit(false, "", 0.0, 1.0)
	if player_ref != null and player_ref.camera_rig != null:
		player_ref.camera_rig.hitstop(0.12 if partner_alive else 0.16, 0.08)
		player_ref.camera_rig.add_shake(0.65 if partner_alive else 0.90)
	super._die()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_anim_time += delta
	_process_base_timers(delta)
	var spd_f := get_speed_factor()
	var p_mult := 1.32 if _phase == 2 else 1.0
	if _state != BossState.TELEGRAPH_PLUNGE and _state != BossState.PLUNGE:
		velocity.y += 1550.0 * delta

	if _sprite != null:
		_sprite.flip_h = (_facing < 0.0)
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
			_mat.set_shader_parameter("chill_amount", 1.0 if _chill_timer > 0.0 else 0.0)

	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 980.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var p_pos := player_ref.global_position if (player_ref != null and is_instance_valid(player_ref)) else Vector2(800.0, 860.0)
	var dx := p_pos.x - global_position.x
	var max_x := 2040.0
	if player_ref != null and player_ref.camera_rig != null:
		max_x = maxf(600.0, player_ref.camera_rig.room_bounds.size.x - 180.0)

	match _state:
		BossState.IDLE:
			_telegraph_alpha = maxf(0.0, _telegraph_alpha - delta * 6.0)
			_state_timer -= delta
			if absf(dx) > 14.0:
				_facing = signf(dx)
			velocity.x = lerpf(velocity.x, _facing * _move_speed * p_mult * spd_f, minf(1.0, delta * 5.0))
			if _state_timer <= 0.0:
				var dist := absf(dx)
				# 0=blink dash, 1=plunge, 2=wave — close favors plunge/dash, far favors wave/dash
				var weights: Array[float] = [0.38, 0.24, 0.38]
				if dist < 280.0:
					weights = [0.34, 0.44, 0.22]
				_pattern_idx = EnemyBase.pick_weighted_attack(weights, _pattern_idx)
				if _pattern_idx == 0:
					_chains_left = 2 if _phase == 2 else 1
					_state = BossState.BLINK_SIDE
					_state_timer = 0.22
				elif _pattern_idx == 1:
					_blink_above_player(p_pos, max_x)
					_state = BossState.TELEGRAPH_PLUNGE
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(1.0, 0.42, 0.36, 1.0)
					AudioManager.play_sfx("telegraph_heavy", -2.5, 0.14 if is_umbra else 0.04)
				else:
					_state = BossState.TELEGRAPH_WAVE
					_state_timer = _telegraph_time / p_mult
					_telegraph_color = Color(0.76, 0.56, 1.0, 1.0) if is_umbra else Color(1.0, 0.86, 0.42, 1.0)
					AudioManager.play_sfx("telegraph_ranged", -2.5, 0.12 if is_umbra else 0.0)

		BossState.BLINK_SIDE:
			velocity.x = 0.0
			_state_timer -= delta
			modulate.a = maxf(0.22, _state_timer / 0.22)
			if _state_timer <= 0.0:
				modulate.a = 1.0
				var side_dir := 1.0 if is_umbra else -1.0
				if _chains_left == 1 and _phase == 2:
					side_dir = -side_dir
				var cands: Array[Vector2] = [
					Vector2(clampf(p_pos.x + side_dir * 380.0, 180.0, max_x), p_pos.y),
					Vector2(clampf(p_pos.x - side_dir * 380.0, 180.0, max_x), p_pos.y),
					Vector2(clampf(p_pos.x + side_dir * 260.0, 180.0, max_x), 860.0),
				]
				var res := find_safe_teleport_position(cands, 22.0, 96.0, -68.0)
				global_position = res["pos"]
				_facing = 1.0 if p_pos.x >= global_position.x else -1.0
				_state = BossState.TELEGRAPH_DASH
				_state_timer = _telegraph_time / p_mult
				_telegraph_color = Color(1.0, 0.90, 0.44, 1.0)
				AudioManager.play_sfx("telegraph_boss", -2.2, 0.16 if is_umbra else 0.04)

		BossState.TELEGRAPH_DASH:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.DASH
				_state_timer = 0.34
				_telegraph_alpha = 0.0
				velocity.x = _facing * _dash_speed * p_mult * spd_f
				AudioManager.play_sfx("slash_3", -2.0, 0.18 if is_umbra else 0.05)

		BossState.DASH:
			_state_timer -= delta
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -68.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 76.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_slash_damage, Vector2(_facing * 420.0, -240.0), enemy_id)
			if _state_timer <= 0.0 or is_on_wall():
				_chains_left -= 1
				if _chains_left > 0:
					_state = BossState.BLINK_SIDE
					_state_timer = 0.18
				else:
					_state = BossState.RECOVER
					_state_timer = 0.56 / p_mult

		BossState.TELEGRAPH_PLUNGE:
			velocity = Vector2.ZERO
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.PLUNGE
				_state_timer = 0.72
				_telegraph_alpha = 0.0
				velocity = Vector2(0.0, 1080.0 * p_mult)

		BossState.PLUNGE:
			_state_timer -= delta
			velocity.y = minf(velocity.y + 1800.0 * delta, 1180.0)
			if _damage_cooldown <= 0.0 and player_ref != null and (global_position + Vector2(0.0, -56.0)).distance_to(player_ref.global_position + Vector2(0.0, -36.0)) <= 78.0:
				_damage_cooldown = 0.65
				player_ref.take_damage(_plunge_damage, Vector2(_facing * 380.0, -260.0), enemy_id)
			if is_on_floor() or _state_timer <= 0.0:
				if player_ref != null and player_ref.camera_rig != null:
					player_ref.camera_rig.add_shake(0.45, Vector2.DOWN)
				AudioManager.play_sfx("slam_impact", -2.5, 0.04, 1.12 if is_umbra else 0.96)
				_spawn_floor_waves()
				_state = BossState.RECOVER
				_state_timer = 0.58 / p_mult

		BossState.TELEGRAPH_WAVE:
			velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			_state_timer -= delta
			_telegraph_alpha = clampf(1.0 - _state_timer / maxf(_telegraph_time / p_mult, 0.05), 0.2, 1.0)
			if _state_timer <= 0.0:
				_state = BossState.WAVE
				_state_timer = 0.28
				_telegraph_alpha = 0.0
				_fire_crescent_volley()

		BossState.WAVE:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.RECOVER
				_state_timer = 0.52 / p_mult

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.IDLE
				_state_timer = _attack_cooldown / p_mult

	move_and_slide()
	if _state != BossState.BLINK_SIDE:
		_check_contact_damage(54.0)
	queue_redraw()


func _blink_above_player(p_pos: Vector2, max_x: float) -> void:
	var cands: Array[Vector2] = [
		Vector2(clampf(p_pos.x, 180.0, max_x), maxf(460.0, p_pos.y - 290.0)),
		Vector2(clampf(p_pos.x + 120.0, 180.0, max_x), 520.0),
	]
	var res := find_safe_teleport_position(cands, 22.0, 96.0, -68.0)
	if bool(res["ok"]):
		global_position = res["pos"]
	else:
		global_position = Vector2(clampf(p_pos.x, 180.0, max_x), 520.0)


func _spawn_floor_waves() -> void:
	var col := Color(0.76, 0.52, 1.0, 1.0) if is_umbra else Color(1.0, 0.80, 0.34, 1.0)
	var dirs: Array[float] = [-1.0, 1.0]
	for d in dirs:
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(d * 40.0, -24.0)
		proj.velocity = Vector2(d * 520.0, 0.0)
		proj.damage = _wave_damage
		proj.source_id = enemy_id
		proj.color = col
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _fire_crescent_volley() -> void:
	var col := Color(0.76, 0.52, 1.0, 1.0) if is_umbra else Color(1.0, 0.82, 0.36, 1.0)
	var heights: Array[float] = []
	if _phase == 1:
		heights = [-48.0, -92.0]
	else:
		heights = [-32.0, -76.0, -120.0]
	for hy in heights:
		var proj := EnemyProjectile.new()
		proj.global_position = global_position + Vector2(_facing * 42.0, hy)
		proj.velocity = Vector2(_facing * 560.0, 0.0)
		proj.damage = _wave_damage
		proj.source_id = enemy_id
		proj.color = col
		proj.player_ref = player_ref
		if fx_container != null:
			fx_container.add_child(proj)
		else:
			get_parent().add_child(proj)


func _draw() -> void:
	var c := Vector2(0.0, -74.0)
	if _state == BossState.TELEGRAPH_PLUNGE and _telegraph_alpha > 0.1:
		draw_line(c, c + Vector2(0.0, 360.0), Color(1.0, 0.42, 0.36, _telegraph_alpha * 0.65), 4.0)
	if _sprite == null:
		var flash := _flash_timer
		var primary := (Color(0.72, 0.48, 1.0, 0.98) if is_umbra else Color(1.0, 0.82, 0.34, 0.98)).lerp(Color.WHITE, flash * 0.85)
		var armor := (Color(0.05, 0.03, 0.11, 0.98) if is_umbra else Color(0.09, 0.06, 0.04, 0.98)).lerp(Color.WHITE, flash * 0.8)
		var trim_dark := (Color(0.18, 0.10, 0.32, 0.98) if is_umbra else Color(0.26, 0.17, 0.08, 0.98)).lerp(Color.WHITE, flash * 0.8)
		var cloak_wave := sin(_anim_time * 5.0) * 10.0
		var f := _facing

		# Back flowing tattered cape (two strictly convex polygons — zero triangulation issues!)
		var cape_flow := PackedVector2Array([
			c + Vector2(-f * 6.0, -28.0),
			c + Vector2(-f * 46.0 + cloak_wave * 0.6, 18.0),
			c + Vector2(-f * 58.0 + cloak_wave, 64.0),
			c + Vector2(-f * 16.0, 68.0),
		])
		var skirt := PackedVector2Array([
			c + Vector2(-18.0, 12.0),
			c + Vector2(18.0, 12.0),
			c + Vector2(24.0, 70.0),
			c + Vector2(-24.0, 70.0),
		])
		draw_colored_polygon(cape_flow, armor)
		draw_polyline(cape_flow, primary, 2.0, true)
		draw_colored_polygon(skirt, armor)
		draw_polyline(skirt, primary, 2.0, true)
		# Sculpted shoulder pauldrons & chestplate chevron
		var torso := PackedVector2Array([
			c + Vector2(-18, -28), c + Vector2(18, -28), c + Vector2(12, 18), c + Vector2(0, 26), c + Vector2(-12, 18)
		])
		draw_colored_polygon(torso, trim_dark)
		draw_polyline(torso, primary, 1.8, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -28), c + Vector2(-10, -40), c + Vector2(-2, -24)]), armor)
		draw_colored_polygon(PackedVector2Array([c + Vector2(24, -28), c + Vector2(10, -40), c + Vector2(2, -24)]), armor)
		draw_line(c + Vector2(0, -18), c + Vector2(0, 22), primary, 2.4, true)

		# Horned visor helm + glowing eclipse halo
		var helm := PackedVector2Array([
			c + Vector2(0, -56), c + Vector2(14, -44), c + Vector2(10, -28), c + Vector2(-10, -28), c + Vector2(-14, -44)
		])
		draw_colored_polygon(helm, armor)
		draw_polyline(helm, primary, 2.0, true)
		draw_circle(c + Vector2(f * 5.0, -40.0), 3.6, Color.WHITE)
		var halo_c := c + Vector2(0.0, -64.0)
		draw_arc(halo_c, 22.0, -0.5, PI + 0.5, 24, primary, 3.0, true)
		if _phase == 2:
			draw_arc(halo_c, 30.0, 0.0, TAU, 28, Color(1.0, 0.36, 0.44, 0.88), 2.4, true)

		# Crossguard & long sweeping crescent greatsword
		var hilt := c + Vector2(f * 14.0, 4.0)
		var tip := c + Vector2(f * 96.0, -22.0)
		draw_line(hilt + Vector2(-f * 4, -12), hilt + Vector2(f * 4, 12), primary, 4.0, true)
		draw_line(hilt, tip, primary, 5.2, true)
		draw_line(hilt, tip, Color(1.0, 0.98, 0.92, 0.96), 2.0, true)

	if is_parryable_attack():
		_draw_telegraph_ring(c + Vector2(_facing * 42.0, 0.0), 62.0)
	elif _telegraph_alpha > 0.05:
		_draw_telegraph_ring(c, 66.0)
