class_name EnemyProjectile
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var damage: float = 14.0
var source_id: String = "enemy_projectile"
var radius: float = 12.0
var life: float = 3.2
var color: Color = Color(1.0, 0.28, 0.56, 1.0)
var deflected: bool = false
var player_ref: Player = null
var gravity_y: float = 0.0
var homing_strength: float = 0.0
var boomerang_owner: Node2D = null
var boomerang_delay: float = 0.0
var _boomerang_elapsed: float = 0.0
var _boomerang_returning: bool = false
var _pulse: float = 0.0
var _homing_target: Node2D = null
var _consumed: bool = false


func _ready() -> void:
	add_to_group("enemy_projectiles")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat


func _pick_deflect_target(dir_x: float) -> Node2D:
	if not is_inside_tree():
		return null
	var best_dir: Node2D = null
	var best_dir_d := INF
	var best_any: Node2D = null
	var best_any_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en := e as Node2D
		var d := global_position.distance_to(en.global_position + Vector2(0, -44.0))
		if d < best_any_d:
			best_any_d = d
			best_any = en
		var dx := en.global_position.x - global_position.x
		if (dir_x >= 0.0 and dx >= -40.0) or (dir_x < 0.0 and dx <= 40.0):
			if d < best_dir_d:
				best_dir_d = d
				best_dir = en
	return best_dir if best_dir != null else best_any


func _get_enemy_center(e: Node2D) -> Vector2:
	var h := 44.0
	if e is EnemyBase:
		h = maxf(44.0, (e as EnemyBase).hit_radius * 0.9)
	return e.global_position + Vector2(0.0, -h)


func deflect(dir_x: float) -> void:
	if deflected:
		return
	deflected = true
	gravity_y = 0.0
	homing_strength = 0.0
	boomerang_owner = null
	_boomerang_returning = false
	if is_inside_tree():
		remove_from_group("enemy_projectiles")
	_homing_target = _pick_deflect_target(dir_x)
	if _homing_target != null and is_instance_valid(_homing_target):
		var target_pos := _get_enemy_center(_homing_target)
		var dir := (target_pos - global_position).normalized()
		velocity = dir * 760.0 if dir.length_squared() > 0.01 else Vector2(dir_x * 760.0, 0.0)
	else:
		velocity = Vector2(dir_x * 720.0, 0.0)
	color = Color(0.35, 0.98, 1.0, 1.0)
	damage *= 2.2
	life = 2.2


func _process(delta: float) -> void:
	if _consumed or is_queued_for_deletion():
		return
	_pulse += delta * 9.0
	if deflected and _homing_target != null and is_instance_valid(_homing_target):
		var desired := (_get_enemy_center(_homing_target) - global_position).normalized()
		if desired.length_squared() > 0.01:
			velocity = velocity.lerp(desired * 760.0, minf(1.0, delta * 8.0))
	elif not deflected:
		if gravity_y > 0.0:
			velocity.y += gravity_y * delta
		if homing_strength > 0.0 and player_ref != null and is_instance_valid(player_ref):
			var spd := maxf(velocity.length(), 180.0)
			var to_p := ((player_ref.global_position + Vector2(0.0, -34.0)) - global_position).normalized()
			if to_p.length_squared() > 0.01:
				velocity = velocity.lerp(to_p * spd, minf(1.0, delta * homing_strength))
		if boomerang_owner != null and boomerang_delay > 0.0:
			_boomerang_elapsed += delta
			if _boomerang_elapsed >= boomerang_delay:
				_boomerang_returning = true
			if _boomerang_returning:
				if not is_instance_valid(boomerang_owner):
					queue_free()
					return
				var back_dir := (boomerang_owner.global_position + Vector2(0.0, -48.0)) - global_position
				if back_dir.length() <= 38.0:
					queue_free()
					return
				velocity = velocity.lerp(back_dir.normalized() * 620.0, minf(1.0, delta * 7.5))
	var prev_pos := global_position
	global_position += velocity * delta
	var w2d := get_world_2d()
	if w2d != null and not deflected:
		var wall_q := PhysicsRayQueryParameters2D.create(prev_pos, global_position, 1)
		if not w2d.direct_space_state.intersect_ray(wall_q).is_empty():
			_consumed = true
			queue_free()
			return
	life -= delta
	if life <= 0.0:
		_consumed = true
		queue_free()
		return
	queue_redraw()

	if deflected:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node2D:
				var en := e as Node2D
				var e_rad := (float((en as EnemyBase).hit_radius) + radius + 24.0) if en is EnemyBase else (radius + 48.0)
				var e_center := en.global_position + Vector2(0.0, -maxf(38.0, e_rad * 0.65))
				if global_position.distance_to(e_center) <= e_rad:
					if en.has_method("take_damage"):
						en.take_damage(damage, velocity.normalized() * 240.0, true, {})
					_consumed = true
					queue_free()
					return
	else:
		if player_ref != null and is_instance_valid(player_ref):
			if global_position.distance_to(player_ref.global_position + Vector2(0, -24)) <= radius + 16.0:
				player_ref.take_damage(damage, Vector2(signf(velocity.x) * 240.0, -200.0), source_id)
				_consumed = true
				queue_free()


func _draw() -> void:
	var r := radius * (1.0 + 0.14 * sin(_pulse))
	draw_circle(Vector2.ZERO, r * 1.9, Color(color.r, color.g, color.b, 0.28))
	draw_circle(Vector2.ZERO, r, color)
	draw_circle(Vector2.ZERO, r * 0.48, Color(1.4, 1.2, 1.25, 1.0))
