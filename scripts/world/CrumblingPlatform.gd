class_name CrumblingPlatform
extends StaticBody2D

var plat_width: float = 220.0
var _col: CollisionShape2D
var _trigger: Area2D
var _state: int = 0 # 0=solid, 1=shaking, 2=gone
var _timer: float = 0.0
var _shake_x: float = 0.0


func _ready() -> void:
	collision_layer = 2 # OneWay
	collision_mask = 0
	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(plat_width, 16.0)
	_col.shape = shape
	_col.one_way_collision = true
	_col.position = Vector2(plat_width * 0.5, 8.0)
	add_child(_col)

	_trigger = Area2D.new()
	_trigger.collision_layer = 0
	_trigger.collision_mask = 4
	var tcol := CollisionShape2D.new()
	var tshape := RectangleShape2D.new()
	tshape.size = Vector2(plat_width - 10.0, 20.0)
	tcol.shape = tshape
	tcol.position = Vector2(plat_width * 0.5, -4.0)
	_trigger.add_child(tcol)
	_trigger.body_entered.connect(func(b):
		if _state == 0 and b is Player:
			_state = 1
			_timer = 0.65
			AudioManager.play_sfx("nail_hit_armor", -8.0, 0.12)
	)
	add_child(_trigger)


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
		queue_redraw()


func _draw() -> void:
	if _state == 2:
		var ghost_a := clampf(1.0 - _timer / 2.6, 0.08, 0.35)
		draw_rect(Rect2(0, 0, plat_width, 14), Color(0.55, 0.85, 1.0, ghost_a), false, 2.0)
		return
	var col := Color(0.75, 0.56, 0.96, 0.85) if _state == 1 else Color(0.46, 0.82, 1.0, 0.78)
	draw_rect(Rect2(_shake_x, 0, plat_width, 14), Color(0.08, 0.16, 0.28, 0.88))
	draw_rect(Rect2(_shake_x, 0, plat_width, 14), col, false, 2.4)
	draw_line(Vector2(_shake_x + 8.0, 3.0), Vector2(_shake_x + plat_width - 8.0, 3.0), Color(0.86, 0.98, 1.0, 0.72), 2.0)
