class_name SlashFX
extends Node2D

var _elapsed: float = 0.0
var _duration: float = 0.13
var _radius_x: float = 114.0
var _radius_y: float = 60.0
var _start_angle: float = -1.25
var _end_angle: float = 1.25
var _core_color: Color = Color(0.96, 0.99, 1.0, 1.0)
var _edge_color: Color = Color(0.76, 0.94, 0.98, 0.92)
var _thickness: float = 24.0
var _is_shockwave: bool = false
var _arc_mat: ShaderMaterial = null
var _weapon_id: String = "luminous_nail"
var _accent_color: Color = Color(0.76, 0.94, 0.98, 0.92)
var _synergy_tint: Color = Color(0.0, 0.0, 0.0, 0.0)
var _is_finisher: bool = false


func setup(
	facing_dir: float,
	slash_type: String = "side",
	combo_idx: int = 0,
	is_shockwave: bool = false,
	weapon_id: String = "luminous_nail",
	accent_color: Color = Color(0.76, 0.94, 0.98, 0.92),
	synergy_tint: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void:
	_is_shockwave = is_shockwave
	_weapon_id = weapon_id
	_accent_color = accent_color
	_synergy_tint = synergy_tint
	_is_finisher = (combo_idx == 2)
	if is_shockwave:
		_duration = 0.36
		_radius_x = 148.0
		_radius_y = 148.0
		_thickness = 20.0
		_core_color = Color(1.0, 0.96, 0.72, 1.0)
		_edge_color = Color(1.0, 0.76, 0.28, 0.88)
	else:
		match slash_type:
			"up":
				_radius_x = 84.0
				_radius_y = 96.0
				_start_angle = -PI * 0.95
				_end_angle = -PI * 0.05
				_thickness = 24.0
			"down":
				_radius_x = 84.0
				_radius_y = 96.0
				_start_angle = PI * 0.08
				_end_angle = PI * 0.92
				_thickness = 26.0
			_:
				if combo_idx == 2:
					_radius_x = 144.0
					_radius_y = 78.0
					_thickness = 32.0
					_duration = 0.17
				elif combo_idx == 1:
					_radius_x = 118.0
					_radius_y = 62.0
					_thickness = 25.0
				else:
					_radius_x = 114.0
					_radius_y = 60.0
					_thickness = 23.0
				if facing_dir >= 0.0:
					_start_angle = -1.25
					_end_angle = 1.2
				else:
					_start_angle = PI + 1.25
					_end_angle = PI - 1.2

		# Distinct weapon palette + active elemental synergy blend
		_edge_color = _accent_color
		if _synergy_tint.a > 0.05:
			_edge_color = _edge_color.lerp(Color(_synergy_tint.r, _synergy_tint.g, _synergy_tint.b, _edge_color.a), 0.35)
		_core_color = Color.WHITE.lerp(_accent_color, 0.18)
		if _is_finisher:
			_core_color = _core_color.lerp(Color(1.0, 0.96, 0.80, 1.0), 0.35)

		# Distinct per-weapon silhouette geometry
		match _weapon_id:
			"crescent_twins":
				_duration *= 0.78
				_thickness *= 0.72
			"moonlight_blade":
				_duration *= 1.22
				_thickness *= 1.24
				if slash_type == "side":
					if facing_dir >= 0.0:
						_start_angle -= 0.22
						_end_angle += 0.22
					else:
						_start_angle += 0.22
						_end_angle -= 0.22
			"thorn_halberd":
				if slash_type == "side":
					_radius_x *= 1.18
					_radius_y *= 0.74
				else:
					_radius_y *= 1.15
			"sylph_whip":
				_radius_x *= 1.12
				_thickness *= 0.78

	if is_shockwave:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	else:
		_arc_mat = ShaderMaterial.new()
		_arc_mat.shader = load("res://shaders/slash_arc.gdshader")
		_arc_mat.set_shader_parameter("progress", 0.0)
		_arc_mat.set_shader_parameter("mist_strength", 0.28)
		material = _arc_mat


func _ready() -> void:
	# Luminous spirit sparks bursting along the arc
	if not _is_shockwave:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = 14 if _synergy_tint.a > 0.05 else 10
		p.lifetime = 0.28
		p.spread = 65.0
		p.direction = Vector2(cos((_start_angle + _end_angle) * 0.5), sin((_start_angle + _end_angle) * 0.5))
		p.gravity = Vector2(0, 40)
		p.initial_velocity_min = 90.0
		p.initial_velocity_max = 260.0
		p.scale_amount_min = 0.14
		p.scale_amount_max = 0.34
		p.texture = GlowTextureFactory.get_soft_dot(32)
		p.color = _edge_color.lerp(_synergy_tint, 0.55) if _synergy_tint.a > 0.05 else _edge_color
		p.emitting = true
		add_child(p)


func _process(delta: float) -> void:
	_elapsed += delta
	if _arc_mat != null:
		_arc_mat.set_shader_parameter("progress", clampf(_elapsed / _duration, 0.0, 1.0))
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p := clampf(_elapsed / _duration, 0.0, 1.0)
	var fade := (1.0 - p) * (1.0 - p * 0.42)

	if _is_shockwave:
		var r := lerpf(18.0, _radius_x, 1.0 - pow(1.0 - p, 2.6))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(_edge_color.r, _edge_color.g, _edge_color.b, fade * 0.75), _thickness * (1.0 - p * 0.68), true)
		draw_arc(Vector2.ZERO, r * 0.96, 0.0, TAU, 56, Color(_core_color.r * 1.25, _core_color.g * 1.25, _core_color.b * 1.25, fade), _thickness * 0.38 * (1.0 - p * 0.68), true)
		return

	var segs := 24
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var sweep := lerpf(0.62, 1.0, minf(1.0, p * 3.8))
	var cur_end := lerpf(_start_angle, _end_angle, sweep)
	var scale_pop := lerpf(0.88, 1.10, p)

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(_start_angle, cur_end, t)
		var w := sin(t * PI) * _thickness * (1.0 - p * 0.42)
		var dir := Vector2(cos(ang), sin(ang))
		var wave := sin(t * PI * 3.0 + p * 6.0) * 9.0 if _weapon_id == "sylph_whip" else 0.0
		var base := Vector2(dir.x * _radius_x * scale_pop, dir.y * _radius_y * scale_pop) + dir * wave
		outer.append(base + dir * (w * 0.65))
		inner.append(base - dir * (w * 0.92))

	var poly := PackedVector2Array()
	for pt in outer:
		poly.append(pt)
	for i in range(inner.size() - 1, -1, -1):
		poly.append(inner[i])

	var edge_col := Color(_edge_color.r * 1.25, _edge_color.g * 1.25, _edge_color.b * 1.25, fade * 0.88)
	draw_colored_polygon(poly, edge_col)

	var core_line := PackedVector2Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(_start_angle, cur_end, t)
		var dir := Vector2(cos(ang), sin(ang))
		var wave := sin(t * PI * 3.0 + p * 6.0) * 9.0 if _weapon_id == "sylph_whip" else 0.0
		core_line.append(Vector2(dir.x * _radius_x * scale_pop, dir.y * _radius_y * scale_pop) + dir * wave)
	var core_col := Color(_core_color.r * 1.45, _core_color.g * 1.45, _core_color.b * 1.45, fade)
	draw_polyline(core_line, core_col, maxf(2.5, 8.5 * (1.0 - p * 0.62)), true)

	# Crescent Twins: secondary inner twin blade arc
	if _weapon_id == "crescent_twins":
		var twin_line := PackedVector2Array()
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			var ang := lerpf(_start_angle, cur_end, t)
			twin_line.append(Vector2(cos(ang) * _radius_x * scale_pop * 0.74, sin(ang) * _radius_y * scale_pop * 0.74))
		draw_polyline(twin_line, Color(_core_color.r * 1.25, _core_color.g * 1.25, _core_color.b * 1.35, fade * 0.82), maxf(2.0, 5.2 * (1.0 - p * 0.6)), true)

	# Starfall Lantern: 4 crisp astral diamond glints along the swept crescent
	if _weapon_id == "starfall_lantern":
		var glint_col := Color(0.92, 0.96, 1.0, fade)
		for gt in [0.25, 0.50, 0.75, 0.95]:
			var gang := lerpf(_start_angle, cur_end, float(gt))
			var gpos := Vector2(cos(gang) * _radius_x * scale_pop, sin(gang) * _radius_y * scale_pop)
			var gr := lerpf(7.5, 3.2, p)
			draw_colored_polygon(PackedVector2Array([
				gpos + Vector2(0, -gr),
				gpos + Vector2(gr * 0.7, 0),
				gpos + Vector2(0, gr),
				gpos + Vector2(-gr * 0.7, 0),
			]), glint_col)
