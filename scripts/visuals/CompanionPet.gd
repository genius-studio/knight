class_name CompanionPet
extends Node2D

# Purely cosmetic follower companion — zero collision shapes, zero combat interference.
var target: Node2D = null
var pet_id: String = ""
var _time: float = 0.0
var _vel: Vector2 = Vector2.ZERO
var _celebrate_timer: float = 0.0
var _boss_dim: bool = false
var _light: PointLight2D
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _has_custom_sprite: bool = false


func _ready() -> void:
	z_index = 4
	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(96, 2.2)
	_light.energy = 0.38
	_light.texture_scale = 1.25
	add_child(_light)
	_sprite = Sprite2D.new()
	_sprite.visible = false
	add_child(_sprite)
	GameState.pet_changed.connect(set_pet_id)
	GameState.boss_updated.connect(func(active: bool, _n: String, _c: float, _m: float): _boss_dim = active)
	set_pet_id(GameState.active_pet_id)


func set_pet_id(new_id: String) -> void:
	pet_id = new_id
	visible = (pet_id != "")
	_has_custom_sprite = false
	if _sprite != null:
		_sprite.visible = false
		_sprite.texture = null
		_sprite.rotation = 0.0
		_sprite.flip_h = false
		if pet_id != "":
			var tex_path := "res://assets/art/pet_%s.png" % pet_id
			if FileAccess.file_exists(tex_path):
				var norm_path := "res://assets/art/pet_%s_n.png" % pet_id
				var tex := GlowTextureFactory.make_lit_texture(tex_path, norm_path if FileAccess.file_exists(norm_path) else "")
				if tex != null:
					_sprite.texture = tex
					var ts := tex.get_size()
					var target_sz := 46.0 if pet_id == "prism_moth" else 42.0
					var sc := target_sz / maxf(maxf(ts.x, ts.y), 1.0)
					_base_scale = Vector2(sc, sc)
					_sprite.scale = _base_scale
					_sprite.visible = true
					_has_custom_sprite = true
	if _light != null:
		_light.color = _pet_color()
		_light.visible = visible
	queue_redraw()


func celebrate() -> void:
	if not visible:
		return
	_celebrate_timer = 1.15


func _pet_color() -> Color:
	for p in GameState.PET_DEFS:
		if String(p["id"]) == pet_id:
			return Color(String(p["color"]))
	return Color(0.42, 0.96, 1.0)


func _physics_process(delta: float) -> void:
	if not visible or target == null or not is_instance_valid(target):
		return
	_time += delta
	if _celebrate_timer > 0.0:
		_celebrate_timer = maxf(0.0, _celebrate_timer - delta)
	var face := float(target.get("facing")) if ("facing" in target) else 1.0
	var idle_orbit := sin(_time * 1.4) * 10.0
	var hop_y := -absf(sin(_celebrate_timer * 14.0)) * 22.0 if _celebrate_timer > 0.0 else 0.0
	var desired := target.global_position + Vector2(-face * 54.0 + idle_orbit, -78.0 + sin(_time * 2.8) * 7.0 + hop_y)
	if global_position.distance_to(desired) > 460.0:
		global_position = desired
		_vel = Vector2.ZERO
	else:
		var force := (desired - global_position) * 26.0 - _vel * 6.5
		_vel += force * minf(delta, 0.05)
		global_position += _vel * minf(delta, 0.05)
	if _light != null:
		_light.energy = (0.22 if _boss_dim else 0.40) + sin(_time * 3.0) * 0.05
	if _has_custom_sprite and _sprite != null:
		if pet_id in ["glimmer_wisp", "moss_shroom", "astral_drake"]:
			_sprite.flip_h = (face < 0.0)
		if pet_id == "prism_moth":
			_sprite.scale = Vector2(_base_scale.x * (0.86 + 0.14 * absf(sin(_time * 6.5))), _base_scale.y)
			_sprite.rotation = sin(_time * 2.0) * 0.05
		else:
			_sprite.scale = _base_scale * (1.0 + sin(_time * 2.8) * 0.03)
			_sprite.rotation = sin(_time * 2.2) * 0.06
	modulate.a = 0.62 if _boss_dim else 0.95
	queue_redraw()


func _draw() -> void:
	if pet_id == "":
		return
	var col := _pet_color()
	var hi := col.lightened(0.45)
	if _celebrate_timer > 0.0:
		draw_arc(Vector2.ZERO, 22.0 + (1.15 - _celebrate_timer) * 14.0, 0.0, TAU, 20, Color(1.0, 0.94, 0.56, _celebrate_timer * 0.65), 2.0, true)
	if _has_custom_sprite:
		return

	match pet_id:
		"glimmer_wisp":
			draw_circle(Vector2(-8, 4), 5.0, Color(col.r, col.g, col.b, 0.35))
			draw_circle(Vector2.ZERO, 11.0, Color(col.r, col.g, col.b, 0.32))
			draw_circle(Vector2.ZERO, 7.5, col)
			draw_circle(Vector2(2, -1), 3.2, Color(1.0, 1.0, 1.0, 0.95))
		"moss_shroom":
			draw_rect(Rect2(-5, 0, 10, 10), Color(0.86, 0.90, 0.84, 0.95))
			var cap := PackedVector2Array([Vector2(-14, 2), Vector2(-10, -10), Vector2(0, -14), Vector2(10, -10), Vector2(14, 2)])
			draw_colored_polygon(cap, col)
			draw_polyline(cap, hi, 1.8, true)
			draw_circle(Vector2(-4, -5), 2.2, hi)
			draw_circle(Vector2(4, -6), 1.8, hi)
			draw_circle(Vector2(-2.5, 4), 1.4, Color(0.08, 0.14, 0.16))
			draw_circle(Vector2(2.5, 4), 1.4, Color(0.08, 0.14, 0.16))
		"prism_moth":
			var flap := 0.55 + 0.45 * absf(sin(_time * 7.5))
			var lw := PackedVector2Array([Vector2(0, 0), Vector2(-16 * flap, -10), Vector2(-13 * flap, 8)])
			var rw := PackedVector2Array([Vector2(0, 0), Vector2(16 * flap, -10), Vector2(13 * flap, 8)])
			draw_colored_polygon(lw, Color(col.r, col.g, col.b, 0.85))
			draw_colored_polygon(rw, Color(col.r, col.g, col.b, 0.85))
			draw_polyline(lw, hi, 1.5, true)
			draw_polyline(rw, hi, 1.5, true)
			draw_circle(Vector2.ZERO, 3.6, Color(0.95, 0.98, 1.0))
		"mini_grimoire":
			var tilt := sin(_time * 2.4) * 0.14
			draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
			draw_rect(Rect2(-12, -9, 24, 18), Color(0.24, 0.16, 0.36, 0.96))
			draw_rect(Rect2(-12, -9, 24, 18), col, false, 2.0)
			draw_line(Vector2(0, -9), Vector2(0, 9), col, 1.8)
			draw_circle(Vector2(-6, 0), 2.2, hi)
			draw_circle(Vector2(6, 0), 2.2, hi)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"eclipse_orbs":
			var ang := _time * 2.6
			var p1 := Vector2(cos(ang), sin(ang)) * 10.0
			var p2 := -p1
			draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 20, Color(0.88, 0.84, 1.0, 0.28), 1.2, true)
			draw_circle(p1, 5.5, Color(1.0, 0.84, 0.36, 0.96))
			draw_circle(p2, 5.5, Color(0.76, 0.48, 1.0, 0.96))
		"astral_drake":
			var wf := sin(_time * 6.5) * 5.0
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -2), Vector2(-16, -11 + wf), Vector2(-10, 4)]), Color(col.r, col.g, col.b, 0.82))
			draw_colored_polygon(PackedVector2Array([Vector2(4, -2), Vector2(16, -11 + wf), Vector2(10, 4)]), Color(col.r, col.g, col.b, 0.82))
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 6), Vector2(0, -10), Vector2(7, 6)]), hi)
			draw_circle(Vector2(2, -4), 1.8, Color(1.0, 0.94, 0.56))
