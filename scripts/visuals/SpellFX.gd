class_name SpellFX
extends Node2D

class VengefulSpiritWave extends Node2D:
	var _dir: float = 1.0
	var _speed: float = 1000.0
	var _damage: float = 38.0
	var _chain_count: int = 0
	var _chain_mult: float = 0.6
	var _chain_range: float = 260.0
	var _life: float = 0.92
	var _hit_ids: Dictionary = {}
	var _age: float = 0.0

	var _hit_info: Dictionary = { "breaks_shields": true }
	var _soul_refund: float = 0.0
	var _refund_used: bool = false
	var _player_ref: Player = null
	var _juice_cd: float = 0.0
	var _mat: ShaderMaterial

	func setup(dir: float, dmg: float, chain_count: int = 0, chain_mult: float = 0.6, chain_range: float = 260.0, hit_info: Dictionary = {}, soul_refund: float = 0.0, player_ref: Player = null) -> void:
		_dir = dir
		_damage = dmg
		_chain_count = chain_count
		_chain_mult = chain_mult
		_chain_range = chain_range
		_hit_info = hit_info.duplicate() if not hit_info.is_empty() else {}
		_hit_info["breaks_shields"] = true
		_hit_info["hit_power"] = "heavy"
		_soul_refund = soul_refund
		_refund_used = false
		_player_ref = player_ref

		var l := PointLight2D.new()
		l.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
		l.color = Color(0.42, 0.92, 1.0, 1.0)
		l.energy = 0.72
		l.texture_scale = 2.0
		add_child(l)

		# Shader-driven tapered spectral comet (replaces flat polygon dart & polyline tendrils)
		var sp := Sprite2D.new()
		sp.texture = GlowTextureFactory.get_radial_glow(128, 0.1)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/spell_wisp.gdshader")
		_mat.set_shader_parameter("vertical_mode", 0.0)
		_mat.set_shader_parameter("scroll_speed", 3.6)
		_mat.set_shader_parameter("intensity", 0.88)
		_mat.set_shader_parameter("color_edge", Color(0.20, 0.58, 0.98, 1.0))
		_mat.set_shader_parameter("color_core", Color(0.74, 0.94, 0.98, 1.0))
		sp.material = _mat
		sp.scale = Vector2(2.35 * _dir, 1.05)
		sp.position = Vector2(-46.0 * _dir, 0.0)
		add_child(sp)

		# Soft trailing additive wisp particles
		var p := CPUParticles2D.new()
		p.amount = 20
		p.lifetime = 0.28
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 18.0
		p.direction = Vector2(-_dir, 0.0)
		p.spread = 32.0
		p.gravity = Vector2(0, -40)
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 170.0
		p.scale_amount_min = 0.18
		p.scale_amount_max = 0.42
		p.texture = GlowTextureFactory.get_soft_dot(32)
		p.color = Color(0.55, 0.95, 1.0, 0.65)
		var pmat := CanvasItemMaterial.new()
		pmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = pmat
		add_child(p)

	func _physics_process(delta: float) -> void:
		_age += delta
		if _juice_cd > 0.0:
			_juice_cd = maxf(0.0, _juice_cd - delta)
		var next_pos := global_position + Vector2(_dir * _speed * delta, 0.0)
		# Stop cleanly at solid walls
		var space := get_world_2d().direct_space_state
		if space != null:
			var q := PhysicsRayQueryParameters2D.create(global_position, next_pos, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				_spawn_impact_ring(hit.get("position", next_pos) as Vector2, Color(0.58, 0.96, 1.0, 0.92), 68.0)
				AudioManager.play_sfx("nail_hit_armor", -4.0, 0.10)
				queue_free()
				return
		global_position = next_pos
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		queue_redraw()

		var hit_any := false
		var first_hit_pos := Vector2.ZERO
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D):
				continue
			var eid := e.get_instance_id()
			if _hit_ids.has(eid):
				continue
			var epos := (e as Node2D).global_position + Vector2(0, -36.0)
			if global_position.distance_to(epos) <= 58.0:
				_hit_ids[eid] = true
				if e.has_method("take_damage"):
					e.take_damage(_damage, Vector2(_dir * 480.0, -165.0), true, _hit_info)
					_spawn_impact_ring(epos, Color(0.65, 0.96, 1.0, 0.95), 96.0)
					if not hit_any:
						hit_any = true
						first_hit_pos = epos
					if not _refund_used and _soul_refund > 0.0:
						_refund_used = true
						GameState.add_soul(_soul_refund)
					if _chain_count > 0:
						_trigger_chain(e as Node2D, epos)
		if hit_any and _juice_cd <= 0.0:
			_juice_cd = 0.12
			AudioManager.play_sfx("hit_crit", -1.5, 0.08)
			if _player_ref != null and is_instance_valid(_player_ref):
				if _player_ref.camera_rig != null:
					_player_ref.camera_rig.hitstop(0.055, 0.02)
					_player_ref.camera_rig.add_shake(0.36, Vector2(_dir, 0.0))
					_player_ref.camera_rig.add_punch(Vector2(_dir * 12.0, 0.0))
					_player_ref.camera_rig.add_zoom_kick(0.036)
				_player_ref.impact_flash_requested.emit(0.14, Color(0.68, 0.96, 1.0))
				_player_ref._rumble(0.45, 0.58, 0.10)

		for c in get_tree().get_nodes_in_group("crystals"):
			if is_instance_valid(c) and c is Node2D:
				var cid := c.get_instance_id()
				if not _hit_ids.has(cid) and global_position.distance_to((c as Node2D).global_position + Vector2(0, -24)) <= 48.0:
					_hit_ids[cid] = true
					if c.has_method("take_hit"):
						c.take_hit(_damage)

	func _trigger_chain(origin_enemy: Node2D, origin_pos: Vector2) -> void:
		var remaining := _chain_count
		var candidates: Array = []
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e != origin_enemy and e is Node2D:
				var d := origin_pos.distance_to((e as Node2D).global_position + Vector2(0, -36.0))
				if d <= _chain_range:
					candidates.append([d, e])
		candidates.sort_custom(func(a, b): return a[0] < b[0])
		for pair in candidates:
			if remaining <= 0:
				break
			var target: Node2D = pair[1]
			var tpos := target.global_position + Vector2(0, -36.0)
			var line := Line2D.new()
			var mid := (origin_pos + tpos) * 0.5 + Vector2(randf_range(-20, 20), randf_range(-26, 26))
			line.points = PackedVector2Array([origin_pos, mid, tpos])
			line.width = 4.5
			line.default_color = Color(0.76, 0.62, 1.0, 0.92)
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			line.material = mat
			get_parent().add_child(line)
			var tw := line.create_tween()
			tw.tween_property(line, "modulate:a", 0.0, 0.22)
			tw.tween_callback(line.queue_free)
			if target.has_method("take_damage"):
				target.take_damage(_damage * _chain_mult, Vector2.ZERO, false, _hit_info)
			remaining -= 1

	func _spawn_impact_ring(pos: Vector2, col: Color, target_size: float) -> void:
		var sp := Sprite2D.new()
		sp.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
		sp.global_position = pos
		sp.modulate = col
		sp.scale = Vector2(0.18, 0.18)
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = add_mat
		get_parent().add_child(sp)
		var es := target_size / 64.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_property(sp, "scale", Vector2(es, es), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(sp.queue_free)

	func _draw() -> void:
		var pulse := 1.0 + sin(_age * 24.0) * 0.07
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(_dir, 1.0))
		# Soft inner crescent spirit highlight (no jagged geometric polygon)
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-22.0 * pulse, -26.0 * pulse, 56.0 * pulse, 52.0 * pulse), false, Color(0.68, 0.96, 1.0, 0.20))
		draw_arc(Vector2(2, 0), 20.0 * pulse, -1.0, 1.0, 18, Color(0.88, 0.98, 1.0, 0.48), 2.8, true)


class HowlingWraithsPillar extends Node2D:
	var _damage: float = 18.0
	var _ticks_left: int = 4
	var _tick_timer: float = 0.0
	var _age: float = 0.0
	var _life: float = 0.46
	var _hit_info: Dictionary = { "breaks_shields": true }
	var _soul_refund: float = 0.0
	var _refund_used: bool = false
	var _player_ref: Player = null
	var _ticks_fired: int = 0
	var _plume_mats: Array[ShaderMaterial] = []
	var _plumes: Array[Sprite2D] = []

	func setup(per_tick_dmg: float, hit_info: Dictionary = {}, soul_refund: float = 0.0, player_ref: Player = null) -> void:
		_damage = per_tick_dmg
		_hit_info = hit_info.duplicate() if not hit_info.is_empty() else {}
		_hit_info["breaks_shields"] = true
		_hit_info["hit_power"] = "up"
		_soul_refund = soul_refund
		_refund_used = false
		_player_ref = player_ref
		_ticks_fired = 0
		var l := PointLight2D.new()
		l.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
		l.color = Color(0.55, 0.94, 1.0, 1.0)
		l.energy = 0.76
		l.texture_scale = 3.0
		l.position = Vector2(0, -145)
		add_child(l)

		# 3 overlapping shader-driven ascending spectral flame plumes (balanced contrast so silhouettes stay readable)
		var defs := [
			{ "x": -56.0, "y": -142.0, "sx": 1.55, "sy": 2.55, "phase": 0.6, "edge": Color(0.20, 0.56, 0.96, 1.0), "core": Color(0.72, 0.94, 1.0, 1.0), "alpha": 0.68 },
			{ "x": 56.0, "y": -146.0, "sx": 1.55, "sy": 2.62, "phase": 4.1, "edge": Color(0.20, 0.56, 0.96, 1.0), "core": Color(0.72, 0.94, 1.0, 1.0), "alpha": 0.68 },
			{ "x": 0.0, "y": -186.0, "sx": 2.25, "sy": 3.15, "phase": 2.3, "edge": Color(0.28, 0.62, 0.96, 1.0), "core": Color(0.78, 0.95, 1.0, 1.0), "alpha": 0.58 },
		]
		for d in defs:
			var sp := Sprite2D.new()
			sp.texture = GlowTextureFactory.get_radial_glow(128, 0.1)
			var mat := ShaderMaterial.new()
			mat.shader = load("res://shaders/spell_wisp.gdshader")
			mat.set_shader_parameter("vertical_mode", 1.0)
			mat.set_shader_parameter("scroll_speed", 3.8)
			mat.set_shader_parameter("intensity", 0.86)
			mat.set_shader_parameter("phase", float(d["phase"]))
			mat.set_shader_parameter("color_edge", d["edge"] as Color)
			mat.set_shader_parameter("color_core", d["core"] as Color)
			sp.material = mat
			sp.position = Vector2(float(d["x"]), float(d["y"]))
			sp.scale = Vector2(float(d["sx"]), float(d["sy"]))
			sp.modulate = Color(1.0, 1.0, 1.0, float(d["alpha"]))
			add_child(sp)
			_plume_mats.append(mat)
			_plumes.append(sp)

		# Dense rising luminous spirit wisps particle stream
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.62
		p.amount = 54
		p.lifetime = 0.50
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(108, 22)
		p.direction = Vector2(0, -1)
		p.spread = 22.0
		p.gravity = Vector2(0, -120)
		p.initial_velocity_min = 420.0
		p.initial_velocity_max = 780.0
		p.scale_amount_min = 0.26
		p.scale_amount_max = 0.66
		p.texture = GlowTextureFactory.get_soft_dot(32)
		p.color = Color(0.68, 0.94, 1.0, 0.72)
		var pmat := CanvasItemMaterial.new()
		pmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = pmat
		add_child(p)

	func _process(delta: float) -> void:
		_age += delta
		_life -= delta
		_tick_timer -= delta
		if _ticks_left > 0 and _tick_timer <= 0.0:
			_tick_timer = 0.08
			_ticks_left -= 1
			_deal_tick_damage()
		var prog := clampf(_age / 0.46, 0.0, 1.0)
		for i in range(_plume_mats.size()):
			_plume_mats[i].set_shader_parameter("dissolve", prog * 0.62)
			var base_a := 0.58 if i == 2 else 0.68
			_plumes[i].modulate.a = base_a * (1.0 - prog * prog)
			_plumes[i].position.y -= delta * 78.0
		if _life <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _deal_tick_damage() -> void:
		_ticks_fired += 1
		var is_final := _ticks_left == 0
		var hit_any := false
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node2D:
				var ep := (e as Node2D).global_position + Vector2(0, -36)
				if absf(ep.x - global_position.x) <= 135.0 and ep.y <= global_position.y + 30.0 and ep.y >= global_position.y - 310.0:
					if e.has_method("take_damage"):
						hit_any = true
						var juggle_vy := -380.0 if is_final else -155.0
						e.take_damage(_damage, Vector2(signf(ep.x - global_position.x) * (155.0 if is_final else 60.0), juggle_vy), is_final, _hit_info)
						if not _refund_used and _soul_refund > 0.0:
							_refund_used = true
							GameState.add_soul(_soul_refund)
		if hit_any:
			AudioManager.play_sfx("hit_crit" if is_final else "hit_impact", -1.5 if is_final else -3.5, 0.04)
			if _player_ref != null and is_instance_valid(_player_ref):
				if _player_ref.camera_rig != null:
					_player_ref.camera_rig.hitstop(0.068 if is_final else 0.028, 0.02)
					_player_ref.camera_rig.add_shake(0.30 if is_final else 0.14, Vector2.UP)
					_player_ref.camera_rig.add_punch(Vector2(0.0, -13.0 if is_final else -7.0))
					if is_final:
						_player_ref.camera_rig.add_zoom_kick(0.052)
				if is_final:
					_player_ref.impact_flash_requested.emit(0.18, Color(0.68, 0.96, 1.0))
				_player_ref._rumble(0.50 if is_final else 0.30, 0.72 if is_final else 0.36, 0.11 if is_final else 0.06)

	func _spawn_impact_ring(pos: Vector2, col: Color, target_size: float) -> void:
		var sp := Sprite2D.new()
		sp.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
		sp.global_position = pos
		sp.modulate = col
		sp.scale = Vector2(0.18, 0.18)
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = add_mat
		get_parent().add_child(sp)
		var es := target_size / 64.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_property(sp, "scale", Vector2(es, es), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(sp.queue_free)

	func _draw() -> void:
		var p := clampf(_age / 0.46, 0.0, 1.0)
		var fade := 1.0 - p * p
		# Luminous vertical aura core + 2 bold ascending crescent energy shock-rings
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-132, -295, 264, 315), false, Color(0.45, 0.92, 1.0, fade * 0.46))
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-128, -56, 256, 82), false, Color(0.72, 0.98, 1.0, fade * 0.64))
		for ri in range(2):
			var rp := clampf((p - float(ri) * 0.14) / 0.86, 0.0, 1.0)
			if rp <= 0.0 or rp >= 1.0:
				continue
			var ry := lerpf(-20.0, -295.0, 1.0 - pow(1.0 - rp, 2.1))
			var rx := lerpf(64.0, 152.0, rp)
			var rf := (1.0 - rp) * 0.92
			draw_arc(Vector2(0.0, ry), rx, PI * 0.12, PI * 0.88, 28, Color(0.86, 0.99, 1.0, rf), lerpf(7.5, 2.2, rp), true)
			draw_arc(Vector2(0.0, ry + 6.0), rx * 0.92, PI * 0.18, PI * 0.82, 24, Color(0.32, 0.80, 1.0, rf * 0.75), lerpf(12.0, 3.0, rp), true)


class DesolateDiveShockwave extends Node2D:
	var _age: float = 0.0
	var _duration: float = 0.48
	var _wave_mats: Array[ShaderMaterial] = []
	var _wave_sprites: Array[Sprite2D] = []

	func _ready() -> void:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add_mat

		# Soft radiant impact bloom at touchdown
		var bloom := Sprite2D.new()
		bloom.texture = GlowTextureFactory.get_radial_glow(192, 1.8)
		bloom.position = Vector2(0.0, -24.0)
		bloom.scale = Vector2(1.4, 0.75)
		bloom.modulate = Color(0.82, 0.98, 1.0, 0.92)
		bloom.material = add_mat
		add_child(bloom)
		var btw := bloom.create_tween().set_parallel(true)
		btw.tween_property(bloom, "scale", Vector2(3.6, 1.55), 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		btw.tween_property(bloom, "modulate:a", 0.0, 0.38)
		btw.chain().tween_callback(bloom.queue_free)

		# 2 mirrored painterly shader spirit-wave plumes rushing left & right along the floor
		for side in [-1.0, 1.0]:
			var sp := Sprite2D.new()
			sp.texture = GlowTextureFactory.get_radial_glow(128, 0.1)
			var wmat := ShaderMaterial.new()
			wmat.shader = load("res://shaders/spell_wisp.gdshader")
			wmat.set_shader_parameter("vertical_mode", 0.0)
			wmat.set_shader_parameter("scroll_speed", 4.2)
			wmat.set_shader_parameter("intensity", 1.04)
			wmat.set_shader_parameter("phase", 1.2 if side < 0.0 else 3.7)
			wmat.set_shader_parameter("color_edge", Color(0.22, 0.72, 1.0, 1.0))
			wmat.set_shader_parameter("color_core", Color(0.76, 0.94, 0.98, 1.0))
			sp.material = wmat
			sp.position = Vector2(side * 42.0, -34.0)
			sp.scale = Vector2(side * 1.45, 0.92)
			sp.modulate = Color(1.0, 1.0, 1.0, 0.95)
			add_child(sp)
			_wave_mats.append(wmat)
			_wave_sprites.append(sp)

		# 2 expanding soft ring glows for organic shock ripple
		for ri in range(2):
			var ring := Sprite2D.new()
			ring.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
			ring.position = Vector2(0.0, -18.0)
			ring.scale = Vector2(0.25, 0.16)
			ring.modulate = Color(0.76, 0.96, 1.0, 0.88 if ri == 0 else 0.56)
			ring.material = add_mat
			add_child(ring)
			var rtw := ring.create_tween().set_parallel(true)
			if ri > 0:
				rtw.tween_interval(0.08)
			rtw.tween_property(ring, "scale", Vector2(4.4 if ri == 0 else 3.3, 1.35 if ri == 0 else 1.85), 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			rtw.tween_property(ring, "modulate:a", 0.0, 0.36)
			rtw.chain().tween_callback(ring.queue_free)

		# Lush rising spirit mist & ember spray particles
		var debris := CPUParticles2D.new()
		debris.one_shot = true
		debris.explosiveness = 0.95
		debris.amount = 38
		debris.lifetime = 0.50
		debris.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		debris.emission_rect_extents = Vector2(110, 10)
		debris.direction = Vector2(0, -1)
		debris.spread = 72.0
		debris.gravity = Vector2(0, 520)
		debris.initial_velocity_min = 210.0
		debris.initial_velocity_max = 520.0
		debris.scale_amount_min = 0.22
		debris.scale_amount_max = 0.58
		debris.texture = GlowTextureFactory.get_soft_dot(32)
		debris.color = Color(0.72, 0.97, 1.0, 0.90)
		debris.material = add_mat
		add_child(debris)
		debris.emitting = true

	func _process(delta: float) -> void:
		_age += delta
		var p := clampf(_age / _duration, 0.0, 1.0)
		for i in range(_wave_sprites.size()):
			var side := -1.0 if i == 0 else 1.0
			_wave_sprites[i].position.x = side * lerpf(42.0, 235.0, 1.0 - pow(1.0 - p, 2.3))
			_wave_sprites[i].scale = Vector2(side * lerpf(1.45, 2.65, p), lerpf(0.92, 1.35, sin(p * PI * 0.7)))
			_wave_sprites[i].modulate.a = (1.0 - p * p) * 0.95
			_wave_mats[i].set_shader_parameter("dissolve", p * 0.78)
		if _age >= _duration:
			queue_free()
			return
		queue_redraw()

	func _spawn_impact_ring(pos: Vector2, col: Color, target_size: float) -> void:
		var sp := Sprite2D.new()
		sp.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
		sp.global_position = pos
		sp.modulate = col
		sp.scale = Vector2(0.18, 0.18)
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = add_mat
		get_parent().add_child(sp)
		var es := target_size / 64.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_property(sp, "scale", Vector2(es, es), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(sp.queue_free)

	func _draw() -> void:
		var p := clampf(_age / _duration, 0.0, 1.0)
		var fade := (1.0 - p) * (1.0 - p * 0.35)
		var spread := lerpf(64.0, 285.0, 1.0 - pow(1.0 - p, 2.4))
		# Soft layered elliptical ground glow pools & curved energy ripple arcs (zero harsh straight triangles)
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-spread, -38.0, spread * 2.0, 68.0), false, Color(0.32, 0.84, 1.0, fade * 0.42))
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-spread * 0.55, -62.0, spread * 1.1, 88.0), false, Color(0.84, 0.99, 1.0, fade * 0.36))
		draw_arc(Vector2(0.0, 12.0), spread * 0.72, PI * 1.12, PI * 1.88, 32, Color(0.86, 0.99, 1.0, fade * 0.78), lerpf(7.0, 2.0, p), true)
		draw_arc(Vector2(0.0, 18.0), spread * 0.92, PI * 1.18, PI * 1.82, 32, Color(0.34, 0.82, 1.0, fade * 0.56), lerpf(11.0, 2.6, p), true)


class ParryFlashFX extends Node2D:
	var _age: float = 0.0
	var _duration: float = 0.20

	func _ready() -> void:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add_mat
		# Crisp radial golden steel sparks for Parry Clash
		var sparks := CPUParticles2D.new()
		sparks.one_shot = true
		sparks.explosiveness = 1.0
		sparks.amount = 12
		sparks.lifetime = 0.20
		sparks.spread = 180.0
		sparks.gravity = Vector2(0, 240)
		sparks.initial_velocity_min = 260.0
		sparks.initial_velocity_max = 460.0
		sparks.scale_amount_min = 0.08
		sparks.scale_amount_max = 0.18
		sparks.texture = GlowTextureFactory.get_soft_dot(32)
		sparks.color = Color(1.0, 0.93, 0.65, 0.92)
		sparks.material = add_mat
		add_child(sparks)
		sparks.emitting = true

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_age / _duration, 0.0, 1.0)
		var fade := 1.0 - p
		var r := lerpf(12.0, 66.0, 1.0 - pow(1.0 - p, 3.0))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.90, 0.56, fade * 0.82), 3.0 * fade, true)
		var sp_main := lerpf(24.0, 64.0, p)
		var dir_main := Vector2.from_angle(deg_to_rad(-28.0))
		draw_line(-dir_main * sp_main, dir_main * sp_main, Color(1.0, 0.99, 0.90, fade), 3.2 * fade, true)
		var sp_sub := lerpf(14.0, 34.0, p)
		var dir_sub := Vector2.from_angle(deg_to_rad(62.0))
		draw_line(-dir_sub * sp_sub, dir_sub * sp_sub, Color(1.0, 0.94, 0.72, fade * 0.85), 2.2 * fade, true)
		draw_circle(Vector2.ZERO, 10.0 * fade, Color(1.0, 0.98, 0.86, fade))


class MonarchWingsFX extends Node2D:
	var _age: float = 0.0
	var _duration: float = 0.42
	var _is_triple: bool = false
	var _owner_node: Node2D = null

	func setup(is_triple: bool = false, owner_node: Node2D = null) -> void:
		_is_triple = is_triple
		_owner_node = owner_node

	func _ready() -> void:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add_mat

		# Delicate downward drifting wing-scale dust particles
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.72
		p.amount = 30 if _is_triple else 22
		p.lifetime = 0.48
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(56, 12)
		p.direction = Vector2(0, 1)
		p.spread = 58.0
		p.gravity = Vector2(0, 90)
		p.initial_velocity_min = 38.0
		p.initial_velocity_max = 128.0
		p.scale_amount_min = 0.14
		p.scale_amount_max = 0.30
		p.texture = GlowTextureFactory.get_soft_dot(32)
		p.color = Color(1.0, 0.94, 0.78, 0.68) if _is_triple else Color(0.84, 0.96, 1.0, 0.68)
		p.material = add_mat
		p.emitting = true
		add_child(p)

	func _process(delta: float) -> void:
		_age += delta
		# Follow heroine closely during the initial wingbeat unfurl, then gently trail behind
		if _age <= 0.16 and _owner_node != null and is_instance_valid(_owner_node):
			global_position = _owner_node.global_position + Vector2(0, -44)
		if _age >= _duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := clampf(_age / _duration, 0.0, 1.0)
		var unfurl := 1.0
		var beat_y := 0.0
		var alpha := 1.0
		if t < 0.22:
			var u := t / 0.22
			unfurl = lerpf(0.22, 1.0, 1.0 - pow(1.0 - u, 2.4))
			beat_y = lerpf(8.0, -14.0, u)
			alpha = lerpf(0.45, 1.0, u)
		elif t < 0.65:
			var u := (t - 0.22) / 0.43
			unfurl = lerpf(1.0, 1.08, u)
			beat_y = lerpf(-14.0, 26.0, u * u)
			alpha = lerpf(1.0, 0.66, u)
		else:
			var u := (t - 0.65) / 0.35
			unfurl = lerpf(1.08, 1.16, u)
			beat_y = lerpf(26.0, 44.0, u)
			alpha = (1.0 - u) * 0.66

		var fill_col := Color(0.96, 0.90, 0.72, 0.56 * alpha) if _is_triple else Color(0.84, 0.95, 1.0, 0.54 * alpha)
		var inner_col := Color(1.0, 0.96, 0.84, 0.34 * alpha) if _is_triple else Color(0.92, 0.98, 1.0, 0.32 * alpha)
		var vein_col := Color(1.0, 0.96, 0.82, 0.85 * alpha) if _is_triple else Color(0.88, 0.98, 1.0, 0.85 * alpha)
		var span := (118.0 if _is_triple else 104.0) * unfurl

		# Subtle luminous crest glow anchored behind the heroine's shoulders
		draw_texture_rect(GlowTextureFactory.get_soft_dot(48), Rect2(-26, -24 + beat_y * 0.25, 52, 48), false, Color(vein_col.r, vein_col.g, vein_col.b, 0.32 * alpha))

		for s in [-1.0, 1.0]:
			# Scale every X coordinate proportionally to `span` so polygons never self-intersect during unfurl
			var fore := PackedVector2Array([
				Vector2(s * span * 0.06, -4.0 * unfurl + beat_y * 0.15),
				Vector2(s * span * 0.42, -34.0 * unfurl + beat_y * 0.55),
				Vector2(s * span * 0.86, -42.0 * unfurl + beat_y * 0.88),
				Vector2(s * span, -16.0 * unfurl + beat_y),
				Vector2(s * span * 0.78, 12.0 * unfurl + beat_y * 0.85),
				Vector2(s * span * 0.40, 16.0 * unfurl + beat_y * 0.45),
			])
			draw_colored_polygon(fore, fill_col)
			# Scalloped delicate lower hindwing (strictly convex-friendly CCW/CW ordering)
			var hind := PackedVector2Array([
				Vector2(s * span * 0.06, 4.0 * unfurl + beat_y * 0.15),
				Vector2(s * span * 0.46, 12.0 * unfurl + beat_y * 0.50),
				Vector2(s * span * 0.68, 36.0 * unfurl + beat_y * 0.90),
				Vector2(s * span * 0.44, 52.0 * unfurl + beat_y * 0.96),
				Vector2(s * span * 0.22, 44.0 * unfurl + beat_y * 0.70),
				Vector2(s * span * 0.09, 24.0 * unfurl + beat_y * 0.30),
			])
			draw_colored_polygon(hind, inner_col)
			# Crisp leading-edge vein & inner delicate gossamer filaments
			draw_polyline(PackedVector2Array([
				Vector2(s * span * 0.06, -4.0 * unfurl + beat_y * 0.15),
				Vector2(s * span * 0.42, -34.0 * unfurl + beat_y * 0.55),
				Vector2(s * span * 0.86, -42.0 * unfurl + beat_y * 0.88),
				Vector2(s * span, -16.0 * unfurl + beat_y),
			]), vein_col, 2.6, true)
			draw_line(
				Vector2(s * span * 0.09, -2.0 * unfurl + beat_y * 0.2),
				Vector2(s * span * 0.74, -8.0 * unfurl + beat_y * 0.80),
				Color(vein_col.r, vein_col.g, vein_col.b, 0.58 * alpha),
				1.6, true
			)
			draw_line(
				Vector2(s * span * 0.09, 4.0 * unfurl + beat_y * 0.2),
				Vector2(s * span * 0.42, 42.0 * unfurl + beat_y * 0.88),
				Color(vein_col.r, vein_col.g, vein_col.b, 0.48 * alpha),
				1.4, true
			)


class CycloneSlashFX extends Node2D:
	var _age: float = 0.0
	var _duration: float = 0.46
	var _owner_player: Player = null
	var _tick_damage: float = 0.0
	var _hit_info: Dictionary = { "breaks_shields": true }
	var _rally_mult: float = 1.0
	var _next_tick_idx: int = 0
	var _tick_times: Array[float] = [0.0, 0.11, 0.22]
	var _extensions: int = 0
	const MAX_EXTENSIONS: int = 3

	func extend_spin() -> bool:
		if _extensions >= MAX_EXTENSIONS or _age >= _duration:
			return false
		_extensions += 1
		var last_t: float = _tick_times[_tick_times.size() - 1]
		_tick_times.append(last_t + 0.11)
		_duration += 0.13
		return true

	func is_spinning() -> bool:
		return _age < _duration

	func setup(owner_player: Player, tick_damage: float, hit_info: Dictionary, rally_mult: float = 1.0) -> void:
		_owner_player = owner_player
		_tick_damage = tick_damage
		_hit_info = hit_info.duplicate() if not hit_info.is_empty() else {}
		_hit_info["breaks_shields"] = true
		_rally_mult = rally_mult

	func _ready() -> void:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add_mat

	func _process(delta: float) -> void:
		_age += delta
		if _owner_player != null and is_instance_valid(_owner_player):
			global_position = _owner_player.global_position + Vector2(0, -40)
		while _next_tick_idx < _tick_times.size() and _age >= _tick_times[_next_tick_idx]:
			_deal_tick_damage(_next_tick_idx == _tick_times.size() - 1)
			_next_tick_idx += 1
		if _age >= _duration:
			queue_free()
			return
		queue_redraw()

	func _deal_tick_damage(is_final_tick: bool) -> void:
		if _tick_damage <= 0.0:
			return
		var hit_any := false
		var origin_x := global_position.x
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D):
				continue
			var e_center := (e as Node2D).global_position + Vector2(0, -36)
			if global_position.distance_to(e_center) <= 138.0 and e.has_method("take_damage"):
				var push_dir := 1.0 if e_center.x >= origin_x else -1.0
				e.take_damage(_tick_damage, Vector2(push_dir * 260.0, -110.0), is_final_tick, _hit_info)
				GameState.mark_combat_activity()
				GameState.add_soul(5.0)
				GameState.recover_rally(8.0 * _rally_mult)
				hit_any = true
		if hit_any:
			AudioManager.play_sfx("hit_crit" if is_final_tick else "hit_impact", -2.5, 0.06)
			if _owner_player != null and is_instance_valid(_owner_player):
				if _owner_player.camera_rig != null:
					_owner_player.camera_rig.hitstop(0.055 if is_final_tick else 0.032, 0.02)
					_owner_player.camera_rig.add_shake(0.34 if is_final_tick else 0.22)
				_owner_player._rumble(0.40 if is_final_tick else 0.24, 0.50 if is_final_tick else 0.28, 0.08)

	func _spawn_impact_ring(pos: Vector2, col: Color, target_size: float) -> void:
		var sp := Sprite2D.new()
		sp.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
		sp.global_position = pos
		sp.modulate = col
		sp.scale = Vector2(0.18, 0.18)
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = add_mat
		get_parent().add_child(sp)
		var es := target_size / 64.0
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_property(sp, "scale", Vector2(es, es), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(sp.queue_free)

	func _draw() -> void:
		var p := clampf(_age / _duration, 0.0, 1.0)
		var fade := 1.0 - p * p
		var a := _age * 24.0
		for i in range(3):
			var off := float(i) * (TAU / 3.0)
			draw_arc(Vector2.ZERO, 96.0, a + off, a + off + 1.45, 22, Color(0.38, 0.90, 1.0, fade * 0.62), 11.0, true)
			draw_arc(Vector2.ZERO, 96.0, a + off + 0.1, a + off + 1.35, 22, Color(0.96, 1.0, 1.0, fade * 0.85), 3.5, true)
