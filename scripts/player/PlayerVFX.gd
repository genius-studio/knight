class_name PlayerVFX
extends RefCounted

## Procedural combat/movement VFX helpers extracted from Player.gd.
static func spawn_afterimage(fx_parent: Node, tex: Texture2D, pos: Vector2, facing: float, is_shade: bool = false) -> void:
	if tex == null or fx_parent == null:
		return
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var ghost := Sprite2D.new()
	ghost.texture = tex
	var ts := tex.get_size()
	var s := (HeroineRig.BASE_HEIGHT * float(HeroineRig.POSE_HEIGHT_MULT.get("dash", 0.86))) / maxf(ts.y, 1.0)
	ghost.scale = Vector2(s * facing, s)
	ghost.offset = Vector2(0.0, -ts.y * 0.485)
	var trail_col := GameState.get_active_trail_color()
	if trail_col.a > 0.01:
		ghost.modulate = Color(trail_col.r, trail_col.g, trail_col.b, 0.66 if is_shade else 0.54)
	else:
		ghost.modulate = Color(0.35, 0.25, 0.95, 0.68) if is_shade else Color(0.42, 0.98, 1.0, 0.52)
	ghost.global_position = pos
	ghost.material = add_mat
	fx_parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tw.tween_callback(ghost.queue_free)


static func spawn_dust_burst(fx_parent: Node, pos: Vector2, count: int) -> void:
	if fx_parent == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.35
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.gravity = Vector2(0, 140)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.34
	p.texture = GlowTextureFactory.get_soft_dot(32)
	var trail_col := GameState.get_active_trail_color()
	p.color = Color(trail_col.r, trail_col.g, trail_col.b, 0.72) if trail_col.a > 0.01 else Color(0.65, 1.0, 0.92, 0.65)
	p.emitting = true
	fx_parent.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(p.queue_free)


static func spawn_ring_burst(fx_parent: Node, pos: Vector2, col: Color, target_size: float) -> void:
	if fx_parent == null:
		return
	var sp := Sprite2D.new()
	sp.texture = GlowTextureFactory.get_ring_glow(128, 0.14)
	sp.global_position = pos
	sp.modulate = col
	sp.scale = Vector2(0.18, 0.18)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = add_mat
	fx_parent.add_child(sp)
	var end_scale := target_size / 64.0
	var tw := sp.create_tween().set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(end_scale, end_scale), 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sp, "modulate:a", 0.0, 0.26)
	tw.chain().tween_callback(sp.queue_free)


static func spawn_heal_burst(fx_parent: Node, pos: Vector2) -> void:
	spawn_ring_burst(fx_parent, pos + Vector2(0, -36), Color(0.55, 1.0, 0.72, 0.95), 82.0)
	spawn_dust_burst(fx_parent, pos + Vector2(0, -24), 12)


static func spawn_hurt_sparks(fx_parent: Node, pos: Vector2, kb: Vector2, is_heavy: bool) -> void:
	if fx_parent == null:
		return
	var hp := CPUParticles2D.new()
	hp.global_position = pos + Vector2(0, -36)
	hp.one_shot = true
	hp.explosiveness = 1.0
	hp.amount = 14 if is_heavy else 8
	hp.lifetime = 0.32 if is_heavy else 0.24
	hp.direction = kb.normalized() if kb.length_squared() > 0.01 else Vector2.UP
	hp.spread = 42.0
	hp.gravity = Vector2(0, 280)
	hp.initial_velocity_min = 180.0
	hp.initial_velocity_max = 460.0 if is_heavy else 310.0
	hp.scale_amount_min = 0.16
	hp.scale_amount_max = 0.36
	hp.texture = GlowTextureFactory.get_soft_dot(32)
	hp.color = Color(1.0, 0.32, 0.42, 0.96)
	hp.emitting = true
	fx_parent.add_child(hp)
	var htw := hp.create_tween()
	htw.tween_interval(0.45)
	htw.tween_callback(hp.queue_free)
