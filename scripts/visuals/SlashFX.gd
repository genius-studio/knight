class_name SlashFX
extends Node2D

var _elapsed: float = 0.0
var _duration: float = 0.14
var _facing: float = 1.0
var _slash_type: String = "side"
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
	_facing = 1.0 if facing_dir >= 0.0 else -1.0
	_slash_type = slash_type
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
				_radius_y = 98.0
				_start_angle = -PI * 0.95
				_end_angle = -PI * 0.05
				_thickness = 24.0
			"down":
				_radius_x = 84.0
				_radius_y = 98.0
				_start_angle = PI * 0.08
				_end_angle = PI * 0.92
				_thickness = 26.0
			_:
				if combo_idx == 2:
					_radius_x = 148.0
					_radius_y = 82.0
					_thickness = 34.0
					_duration = 0.18
				elif combo_idx == 1:
					_radius_x = 118.0
					_radius_y = 64.0
					_thickness = 25.0
				else:
					_radius_x = 114.0
					_radius_y = 60.0
					_thickness = 23.0
				if _facing >= 0.0:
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

		# Per-weapon timing & silhouette tuning
		match _weapon_id:
			"crescent_twins":
				_duration = 0.13
				_thickness *= 0.68
				_edge_color = _edge_color.lerp(Color(0.76, 0.56, 1.0, 0.95), 0.45)
			"moonlight_blade":
				_duration = 0.21
				_thickness *= 1.45
				_radius_x *= 1.14
				_radius_y *= 1.18
				if slash_type == "side":
					if _facing >= 0.0:
						_start_angle -= 0.28
						_end_angle += 0.28
					else:
						_start_angle += 0.28
						_end_angle -= 0.28
			"eclipse_scythe":
				_duration = 0.20
				_thickness *= 1.28
				_radius_x *= 1.24
				_radius_y *= 1.18
				_edge_color = _edge_color.lerp(Color(1.0, 0.36, 0.44, 0.96), 0.50)
			"tempest_twinblades":
				_duration = 0.11
				_thickness *= 0.64
				_edge_color = _edge_color.lerp(Color(0.38, 0.98, 0.82, 0.96), 0.45)
			"obsidian_hammer":
				_duration = 0.26
				_thickness *= 1.65
				_radius_x *= 1.12
				_radius_y *= 1.32
				_edge_color = _edge_color.lerp(Color(1.0, 0.72, 0.26, 0.98), 0.52)
			"astral_spear":
				_duration = 0.16
				_radius_x *= 1.46
				_radius_y *= 1.18
				_edge_color = _edge_color.lerp(Color(0.48, 0.92, 1.0, 0.96), 0.45)
			"sun_chakram":
				_duration = 0.15
				_radius_x *= 1.18
				_radius_y *= 1.18
				_edge_color = _edge_color.lerp(Color(1.0, 0.85, 0.34, 0.98), 0.50)
			"void_sawblade":
				_duration = 0.22
				_thickness *= 1.36
				_radius_x *= 1.20
				_radius_y *= 1.20
				_edge_color = _edge_color.lerp(Color(0.72, 0.42, 1.0, 0.98), 0.52)
			"thorn_halberd":
				_duration = 0.17
				_radius_x *= 1.38
				_radius_y *= 1.28
				_edge_color = _edge_color.lerp(Color(0.32, 0.98, 0.62, 0.96), 0.45)
			"sylph_whip":
				_duration = 0.18
				_radius_x *= 1.32
				_edge_color = _edge_color.lerp(Color(1.0, 0.42, 0.72, 0.96), 0.45)
			"starfall_lantern":
				_duration = 0.22
				_edge_color = _edge_color.lerp(Color(0.86, 0.88, 1.0, 0.96), 0.35)

	if is_shockwave:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	else:
		_arc_mat = ShaderMaterial.new()
		_arc_mat.shader = load("res://shaders/slash_arc.gdshader")
		_arc_mat.set_shader_parameter("progress", 0.0)
		_arc_mat.set_shader_parameter("mist_strength", 0.22)
		material = _arc_mat


func _ready() -> void:
	if not _is_shockwave:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 18 if _weapon_id == "starfall_lantern" or _weapon_id == "sylph_whip" else (14 if _synergy_tint.a > 0.05 else 10)
		p.lifetime = 0.30
		p.spread = 95.0 if _weapon_id == "starfall_lantern" else 55.0
		p.direction = Vector2(0, -1) if _slash_type == "up" else (Vector2(0, 1) if _slash_type == "down" else Vector2(_facing, 0))
		p.gravity = Vector2(0, 30)
		p.initial_velocity_min = 110.0
		p.initial_velocity_max = 300.0
		p.scale_amount_min = 0.14
		p.scale_amount_max = 0.36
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


func _aim_dir() -> Vector2:
	if _slash_type == "up":
		return Vector2(0.0, -1.0)
	if _slash_type == "down":
		return Vector2(0.0, 1.0)
	return Vector2(_facing, 0.0)


func _draw_crescent(rx: float, ry: float, a0: float, a1: float, thick: float, p: float, fade: float, edge_col: Color, core_col: Color) -> void:
	var segs := 24
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var sweep := lerpf(0.62, 1.0, minf(1.0, p * 4.0))
	var cur_end := lerpf(a0, a1, sweep)
	var scale_pop := lerpf(0.88, 1.12, p)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(a0, cur_end, t)
		var w := sin(t * PI) * thick * (1.0 - p * 0.42)
		var dir := Vector2(cos(ang), sin(ang))
		var base := Vector2(dir.x * rx * scale_pop, dir.y * ry * scale_pop)
		outer.append(base + dir * (w * 0.65))
		inner.append(base - dir * (w * 0.92))
	var poly := PackedVector2Array()
	for pt in outer:
		poly.append(pt)
	for i in range(inner.size() - 1, -1, -1):
		poly.append(inner[i])
	draw_colored_polygon(poly, Color(edge_col.r * 1.25, edge_col.g * 1.25, edge_col.b * 1.25, fade * 0.88))
	var core_line := PackedVector2Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(a0, cur_end, t)
		core_line.append(Vector2(cos(ang) * rx * scale_pop, sin(ang) * ry * scale_pop))
	draw_polyline(core_line, Color(core_col.r * 1.45, core_col.g * 1.45, core_col.b * 1.45, fade), maxf(2.4, 8.5 * (1.0 - p * 0.62)), true)


func _draw() -> void:
	var p := clampf(_elapsed / _duration, 0.0, 1.0)
	var fade := (1.0 - p) * (1.0 - p * 0.40)

	if _is_shockwave:
		var r := lerpf(18.0, _radius_x, 1.0 - pow(1.0 - p, 2.6))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, Color(_edge_color.r, _edge_color.g, _edge_color.b, fade * 0.75), _thickness * (1.0 - p * 0.68), true)
		draw_arc(Vector2.ZERO, r * 0.96, 0.0, TAU, 56, Color(_core_color.r * 1.25, _core_color.g * 1.25, _core_color.b * 1.25, fade), _thickness * 0.38 * (1.0 - p * 0.68), true)
		return

	match _weapon_id:
		"crescent_twins":
			# Twin X-crossing opposing razor slashes
			var off_a := Vector2(-_facing * 12.0, -10.0) if _slash_type == "side" else Vector2(-12.0, 0.0)
			draw_set_transform(off_a, 0.24 * _facing, Vector2.ONE)
			_draw_crescent(_radius_x * 0.96, _radius_y * 0.88, _start_angle, _end_angle, _thickness, p, fade, _edge_color, _core_color)
			draw_set_transform(-off_a, -0.26 * _facing, Vector2.ONE)
			_draw_crescent(_radius_x * 0.86, _radius_y * 0.78, _end_angle, _start_angle, _thickness * 0.88, p, fade * 0.92, _edge_color.lerp(Color(0.95, 0.76, 1.0), 0.4), _core_color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		"moonlight_blade":
			# Massive heavy broad crescent wave + double glowing core & stardust flares
			_draw_crescent(_radius_x, _radius_y, _start_angle, _end_angle, _thickness, p, fade, _edge_color, _core_color)
			_draw_crescent(_radius_x * 0.82, _radius_y * 0.80, _start_angle, _end_angle, _thickness * 0.50, p, fade * 0.78, Color(0.75, 0.92, 1.0, fade), Color(1.0, 0.97, 0.82, fade))
			for ft in [0.22, 0.52, 0.80]:
				var fang := lerpf(_start_angle, _end_angle, float(ft))
				var fpos := Vector2(cos(fang) * _radius_x * lerpf(0.9, 1.15, p), sin(fang) * _radius_y * lerpf(0.9, 1.15, p))
				draw_circle(fpos, lerpf(8.5, 2.5, p), Color(1.0, 0.96, 0.78, fade * 0.92))

		"thorn_halberd":
			# Piercing spear-thrust lance cone + sinusoidal emerald briar-thorn helical ribbons
			var dir := _aim_dir()
			var perp := Vector2(-dir.y, dir.x)
			var reach := lerpf(92.0, 178.0 if _is_finisher else 156.0, 1.0 - pow(1.0 - p, 2.2))
			var base_w := lerpf(28.0, 8.0, p)
			var tip := dir * reach
			var cone := PackedVector2Array([
				dir * 12.0 + perp * base_w,
				tip,
				dir * 12.0 - perp * base_w,
			])
			draw_colored_polygon(cone, Color(_edge_color.r * 1.15, _edge_color.g * 1.25, _edge_color.b, fade * 0.82))
			draw_line(dir * 10.0, tip * 1.04, Color(_core_color.r * 1.35, _core_color.g * 1.45, _core_color.b * 1.35, fade), lerpf(10.0, 2.8, p), true)
			var strands: Array[float] = [-1.0, 1.0]
			for strand in strands:
				var helix := PackedVector2Array()
				for i in range(18):
					var t := float(i) / 17.0
					var dist := lerpf(14.0, reach * 0.94, t)
					var w_amp: float = sin(t * PI) * 18.0 * strand * sin(t * TAU * 2.0 + p * 8.0)
					helix.append(dir * dist + perp * w_amp)
				draw_polyline(helix, Color(0.55, 1.0, 0.72, fade * 0.88), lerpf(4.2, 1.6, p), true)

		"sylph_whip":
			# Long sinuous S-curve whip lash + rose-magenta tip crack flare
			var dir := _aim_dir()
			var perp := Vector2(-dir.y, dir.x)
			var reach := lerpf(78.0, 172.0 if _is_finisher else 154.0, minf(1.0, p * 2.5))
			var pts := PackedVector2Array()
			for i in range(22):
				var t := float(i) / 21.0
				var dist := lerpf(8.0, reach, t)
				var s_wave := sin(t * TAU * 1.45 - p * 9.0) * lerpf(8.0, 32.0, t) * (1.0 - p * 0.45)
				pts.append(dir * dist + perp * s_wave)
			draw_polyline(pts, Color(_edge_color.r * 1.25, _edge_color.g, _edge_color.b * 1.15, fade * 0.86), lerpf(14.0, 4.5, p), true)
			draw_polyline(pts, Color(1.0, 0.88, 0.95, fade), lerpf(5.0, 1.8, p), true)
			var tip_pt := pts[pts.size() - 1]
			var cr := lerpf(14.0, 4.0, p)
			draw_line(tip_pt - perp * cr * 1.4, tip_pt + perp * cr * 1.4, Color(1.0, 0.94, 0.98, fade), 3.0 * fade, true)
			draw_line(tip_pt - dir * cr * 1.4, tip_pt + dir * cr * 1.4, Color(1.0, 0.70, 0.88, fade), 3.0 * fade, true)
			draw_circle(tip_pt, cr * 0.7, Color(1.0, 0.96, 0.98, fade))

		"starfall_lantern":
			# Radiant celestial constellation burst: arcane halo + 6 starlight rays + orbiting diamonds
			var c := _aim_dir() * 72.0
			var r := lerpf(28.0, 96.0 if _is_finisher else 84.0, 1.0 - pow(1.0 - p, 2.5))
			draw_arc(c, r, 0.0, TAU, 36, Color(_edge_color.r, _edge_color.g, 1.0, fade * 0.88), lerpf(9.0, 2.4, p), true)
			draw_arc(c, r * 0.62, p * 3.0, p * 3.0 + PI * 1.4, 24, Color(1.0, 0.92, 0.56, fade * 0.82), 3.0 * fade, true)
			for i in range(6):
				var ang := float(i) * (TAU / 6.0) + p * 0.85
				var ray_dir := Vector2(cos(ang), sin(ang))
				draw_line(c + ray_dir * (r * 0.22), c + ray_dir * (r * 1.24), Color(1.0, 0.95, 0.76, fade * 0.92), lerpf(4.5, 1.4, p), true)
				var gpos := c + ray_dir * r
				var gr := lerpf(9.5, 3.5, p)
				draw_colored_polygon(PackedVector2Array([
					gpos + Vector2(0, -gr),
					gpos + Vector2(gr * 0.65, 0),
					gpos + Vector2(0, gr),
					gpos + Vector2(-gr * 0.65, 0),
				]), Color(0.96, 0.98, 1.0, fade))

		"eclipse_scythe":
			# Wide sweeping crimson-obsidian scythe arc with dual-edge gleam
			_draw_crescent(_radius_x * 1.12, _radius_y * 1.08, _start_angle, _end_angle, _thickness * 0.95, p, fade, _edge_color, _core_color)
			_draw_crescent(_radius_x * 0.90, _radius_y * 0.88, _start_angle, _end_angle, _thickness * 0.42, p, fade * 0.9, Color(0.18, 0.08, 0.14, fade), Color(1.0, 0.42, 0.52, fade))

		"tempest_twinblades":
			# Rapid triple-ribbon wind-emerald cross slash
			var off_t := Vector2(-_facing * 10.0, -8.0) if _slash_type == "side" else Vector2(-10.0, 0.0)
			draw_set_transform(off_t, 0.32 * _facing, Vector2.ONE)
			_draw_crescent(_radius_x, _radius_y * 0.82, _start_angle, _end_angle, _thickness * 0.82, p, fade, _edge_color, _core_color)
			draw_set_transform(-off_t, -0.32 * _facing, Vector2.ONE)
			_draw_crescent(_radius_x * 0.92, _radius_y * 0.76, _end_angle, _start_angle, _thickness * 0.72, p, fade * 0.94, Color(0.56, 1.0, 0.86, fade), _core_color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		"obsidian_hammer":
			# Heavy molten slam wedge + expanding radial shock arc
			var c_h := _aim_dir() * lerpf(44.0, 96.0, 1.0 - pow(1.0 - p, 2.5))
			var rh := lerpf(32.0, 88.0 if _is_finisher else 72.0, 1.0 - pow(1.0 - p, 2.2))
			draw_arc(c_h, rh, 0.0, TAU, 28, Color(1.0, 0.62, 0.18, fade * 0.90), lerpf(16.0, 4.0, p), true)
			draw_circle(c_h, rh * 0.45, Color(1.0, 0.88, 0.52, fade * 0.55))

		"astral_spear":
			# Long piercing sapphire star-lance thrust
			var dir_s := _aim_dir()
			var perp_s := Vector2(-dir_s.y, dir_s.x)
			var reach_s := lerpf(104.0, 196.0 if _is_finisher else 172.0, 1.0 - pow(1.0 - p, 2.2))
			var bw := lerpf(20.0, 5.0, p)
			draw_colored_polygon(PackedVector2Array([dir_s * 14.0 + perp_s * bw, dir_s * reach_s, dir_s * 14.0 - perp_s * bw]), Color(_edge_color.r, _edge_color.g, 1.0, fade * 0.86))
			draw_line(dir_s * 8.0, dir_s * (reach_s * 1.06), Color(0.95, 1.0, 1.0, fade), lerpf(8.0, 2.2, p), true)

		"sun_chakram":
			# Spinning golden ring blade
			var c_c := _aim_dir() * lerpf(36.0, 76.0, p)
			var rc := lerpf(36.0, 62.0 if _is_finisher else 54.0, 1.0 - pow(1.0 - p, 2.0))
			draw_arc(c_c, rc, p * 6.0, p * 6.0 + TAU * 0.82, 24, Color(1.0, 0.86, 0.30, fade * 0.96), lerpf(11.0, 4.0, p), true)
			draw_arc(c_c, rc * 0.78, -p * 4.0, -p * 4.0 + TAU * 0.75, 20, Color(1.0, 0.98, 0.78, fade), lerpf(5.0, 2.0, p), true)

		"void_sawblade":
			# Jagged violet spinning saw-arc
			var c_v := _aim_dir() * lerpf(30.0, 68.0, p)
			var rv := lerpf(40.0, 68.0 if _is_finisher else 58.0, p)
			draw_arc(c_v, rv, p * 8.0, p * 8.0 + TAU, 24, Color(0.76, 0.42, 1.0, fade * 0.92), lerpf(12.0, 4.0, p), true)
			for i in range(8):
				var sa := float(i) * (TAU / 8.0) + p * 7.5
				var tip_v := c_v + Vector2(cos(sa), sin(sa)) * (rv + 16.0)
				var b1 := c_v + Vector2(cos(sa - 0.16), sin(sa - 0.16)) * (rv - 4.0)
				var b2 := c_v + Vector2(cos(sa + 0.16), sin(sa + 0.16)) * (rv - 4.0)
				draw_colored_polygon(PackedVector2Array([b1, tip_v, b2]), Color(0.92, 0.72, 1.0, fade * 0.90))

		_:
			# Luminous Nail: crisp classic silver-cyan crescent blade sweep
			_draw_crescent(_radius_x, _radius_y, _start_angle, _end_angle, _thickness, p, fade, _edge_color, _core_color)
