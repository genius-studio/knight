class_name EnemyProjectile
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var damage: float = 14.0
var radius: float = 12.0
var life: float = 3.2
var color: Color = Color(1.0, 0.28, 0.56, 1.0)
var deflected: bool = false
var player_ref: Player = null
var _pulse: float = 0.0


func _ready() -> void:
	add_to_group("enemy_projectiles")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat


func deflect(dir_x: float) -> void:
	if deflected:
		return
	deflected = true
	remove_from_group("enemy_projectiles")
	velocity = Vector2(dir_x * 680.0, -40.0)
	color = Color(0.35, 0.98, 1.0, 1.0)
	damage *= 2.2
	life = 1.6


func _process(delta: float) -> void:
	_pulse += delta * 9.0
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()

	if deflected:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node2D:
				if global_position.distance_to((e as Node2D).global_position + Vector2(0, -28)) <= 40.0:
					if e.has_method("take_damage"):
						e.take_damage(damage, velocity.normalized() * 240.0, true, {})
					queue_free()
					return
	else:
		if player_ref != null and is_instance_valid(player_ref):
			if global_position.distance_to(player_ref.global_position + Vector2(0, -24)) <= radius + 16.0:
				player_ref.take_damage(damage, Vector2(signf(velocity.x) * 240.0, -200.0))
				queue_free()


func _draw() -> void:
	var r := radius * (1.0 + 0.14 * sin(_pulse))
	draw_circle(Vector2.ZERO, r * 1.9, Color(color.r, color.g, color.b, 0.28))
	draw_circle(Vector2.ZERO, r, color)
	draw_circle(Vector2.ZERO, r * 0.48, Color(1.4, 1.2, 1.25, 1.0))
