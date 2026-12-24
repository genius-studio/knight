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
		var ghost_a := clampf(1.0 - _timer / 2.6, 0.06, 0.24)
		draw_line(Vector2(10.0, 6.0), Vector2(plat_width - 10.0, 6.0), Color(0.55, 0.80, 1.0, ghost_a), 2.0)
		return
	var ox := _shake_x
	var deck := Rect2(ox, 0, plat_width, h)
	# Painterly frosted stone deck with tapered underside
	if _stone_tex != null:
		draw_texture_rect_region(_stone_tex, deck, Rect2(0, 0, minf(plat_width * 2.0, _stone_tex.get_width()), minf(84.0, _stone_tex.get_height())), Color(0.42, 0.56, 0.82, 0.94))
	else:
		draw_rect(deck, Color(0.14, 0.22, 0.36, 0.94))
	# Underside bevel & shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(ox + 6.0, h),
		Vector2(ox + plat_width - 6.0, h),
		Vector2(ox + plat_width - 20.0, h + 12.0),
		Vector2(ox + 20.0, h + 12.0),
	]), Color(0.06, 0.11, 0.22, 0.88))
	# Frosty carved stone top sheen (soft, non-UI-bar silhouette)
	draw_rect(Rect2(ox, 0, plat_width, h), Color(0.32, 0.52, 0.78, 0.45), false, 1.5)
	draw_line(Vector2(ox + 8.0, 2.0), Vector2(ox + plat_width - 8.0, 2.0), Color(0.76, 0.88, 1.0, 0.55), 2.0)
	if _state == 1:
		var pulse := 0.55 + 0.4 * sin(_timer * 42.0)
		var crack_col := Color(0.86, 0.62, 1.0, pulse)
		for cx in [plat_width * 0.28, plat_width * 0.54, plat_width * 0.76]:
			draw_polyline(PackedVector2Array([
				Vector2(ox + cx - 6.0, 1.0),
				Vector2(ox + cx + 3.0, 10.0),
				Vector2(ox + cx - 3.0, h - 1.0),
			]), crack_col, 2.0, true)
