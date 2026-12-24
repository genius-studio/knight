class_name CrumblingPlatform
extends StaticBody2D

var plat_width: float = 220.0
var _col: CollisionShape2D
var _trigger: Area2D
var _stone_tex: Texture2D = null
var _state: int = 0 # 0=solid, 1=shaking, 2=gone
var _timer: float = 0.0
var _shake_x: float = 0.0


func _ready() -> void:
	collision_layer = 2 # OneWay
	collision_mask = 0
	_stone_tex = GlowTextureFactory.load_tex("res://assets/art/tex_mossy_earth.png")

	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(plat_width, 18.0)
	_col.shape = shape
	_col.one_way_collision = true
	_col.position = Vector2(plat_width * 0.5, 9.0)
	add_child(_col)

	_trigger = Area2D.new()
	_trigger.collision_layer = 0
	_trigger.collision_mask = 4
	var tcol := CollisionShape2D.new()
	var tshape := RectangleShape2D.new()
	tshape.size = Vector2(plat_width - 10.0, 22.0)
	tcol.shape = tshape
	tcol.position = Vector2(plat_width * 0.5, -4.0)
	_trigger.add_child(tcol)
	_trigger.body_entered.connect(func(b):
		if _state == 0 and b is Player:
			_begin_shake()
	)
	add_child(_trigger)


func _begin_shake() -> void:
	_state = 1
	_timer = 0.65
	AudioManager.play_sfx("nail_hit_armor", -8.0, 0.12)


func _process(delta: float) -> void:
	if _state == 1:
		_timer -= delta
		_shake_x = sin(_timer * 64.0) * 4.0
		if _timer <= 0.0:
			_state = 2
			_timer = 2.6
			_col.disabled = true
			_shake_x = 0.0
		queue_redraw()
	elif _state == 2:
		_timer -= delta
		if _timer <= 0.0:
			_state = 0
			_col.disabled = false
			for b in _trigger.get_overlapping_bodies():
				if b is Player:
					_begin_shake()
					break
		queue_redraw()


func _draw() -> void:
	var h := 20.0
	if _state == 2:
		var ghost_a := clampf(1.0 - _timer / 2.6, 0.06, 0.22)
		for seg in [0.08, 0.38, 0.68]:
			draw_line(Vector2(plat_width * seg, 6.0), Vector2(plat_width * (seg + 0.18), 6.0), Color(0.55, 0.78, 0.94, ghost_a), 2.0)
		return
	var ox := _shake_x
	# Organic carved stone slab with chamfered corners and faceted underside
	var slab_pts := PackedVector2Array([
		Vector2(ox + 8.0, 0.0),
		Vector2(ox + plat_width * 0.34, 1.5),
		Vector2(ox + plat_width * 0.68, 0.5),
		Vector2(ox + plat_width - 8.0, 0.0),
		Vector2(ox + plat_width - 2.0, 9.0),
		Vector2(ox + plat_width - 14.0, h + 6.0),
		Vector2(ox + plat_width * 0.74, h + 13.0),
		Vector2(ox + plat_width * 0.54, h + 9.0),
		Vector2(ox + plat_width * 0.32, h + 15.0),
		Vector2(ox + 16.0, h + 7.0),
		Vector2(ox + 2.0, 9.0),
	])
	if _stone_tex != null:
		var tw := maxf(float(_stone_tex.get_width()), 1.0)
		var th := maxf(float(_stone_tex.get_height()), 1.0)
		var uvs := PackedVector2Array()
		for pt in slab_pts:
			var u := clampf(((pt.x - ox) / maxf(plat_width, 1.0)) * minf(1.0, plat_width * 1.4 / tw), 0.0, 1.0)
			var v := clampf((pt.y / (h + 16.0)) * minf(0.45, (h + 24.0) / th), 0.0, 1.0)
			uvs.append(Vector2(u, v))
		draw_polygon(slab_pts, PackedColorArray([Color(0.46, 0.58, 0.76, 0.96)]), uvs, _stone_tex)
	else:
		draw_colored_polygon(slab_pts, Color(0.14, 0.22, 0.34, 0.95))

	# Subtle underside rock shading facet
	draw_colored_polygon(PackedVector2Array([
		Vector2(ox + 14.0, h + 2.0),
		Vector2(ox + plat_width - 14.0, h + 2.0),
		Vector2(ox + plat_width - 14.0, h + 6.0),
		Vector2(ox + plat_width * 0.74, h + 13.0),
		Vector2(ox + plat_width * 0.54, h + 9.0),
		Vector2(ox + plat_width * 0.32, h + 15.0),
		Vector2(ox + 16.0, h + 7.0),
	]), Color(0.05, 0.09, 0.16, 0.58))

	# Soft broken frost-highlight segments along top lip (organic, non-UI-bar)
	var lip_segs := [[12.0, 0.28], [plat_width * 0.35, 0.24], [plat_width * 0.68, 0.22]]
	for ls in lip_segs:
		var sx := ox + float(ls[0])
		var sw := plat_width * float(ls[1])
		draw_line(Vector2(sx, 2.0), Vector2(sx + sw, 2.2), Color(0.76, 0.88, 0.98, 0.42), 2.0, true)

	if _state == 1:
		var pulse := 0.55 + 0.4 * sin(_timer * 42.0)
		var crack_col := Color(0.84, 0.66, 1.0, pulse)
		for cx in [plat_width * 0.28, plat_width * 0.54, plat_width * 0.76]:
			draw_polyline(PackedVector2Array([
				Vector2(ox + cx - 6.0, 1.5),
				Vector2(ox + cx + 3.0, 10.5),
				Vector2(ox + cx - 3.0, h + 6.0),
			]), crack_col, 2.0, true)
