class_name SpiritMote
extends Node2D

var value: int = 5
var velocity: Vector2 = Vector2.ZERO
var target: Node2D = null
var _age: float = 0.0
var _floor_y: float = 860.0


func _ready() -> void:
	add_to_group("spirit_motes")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat


func _process(delta: float) -> void:
	_age += delta
	if _age < 0.35:
		velocity.y += 980.0 * delta
		global_position += velocity * delta
		if global_position.y > _floor_y - 10.0:
			global_position.y = _floor_y - 10.0
			velocity.y *= -0.45
			velocity.x *= 0.72
	elif target != null and is_instance_valid(target):
		var to_t := (target.global_position + Vector2(0, -28)) - global_position
		var dist := to_t.length()
		if dist < 26.0:
			GameState.add_motes(value)
			AudioManager.play_sfx("mote_pickup", -8.5, 0.14)
			queue_free()
			return
		var pull := clampf(_age * 620.0, 220.0, 860.0)
		velocity = velocity.lerp(to_t.normalized() * pull, minf(1.0, delta * 9.5))
		global_position += velocity * delta
	if _age > 12.0:
		GameState.add_motes(value)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p := 1.0 + 0.18 * sin(_age * 10.0)
	draw_circle(Vector2.ZERO, 13.0 * p, Color(0.45, 1.0, 0.88, 0.32))
	draw_circle(Vector2.ZERO, 6.2 * p, Color(0.65, 1.0, 0.92, 0.95))
	draw_circle(Vector2.ZERO, 3.0, Color(1.4, 1.4, 1.25, 1.0))
