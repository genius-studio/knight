class_name CrystalHazard
extends Area2D

var hazard_width: float = 120.0
var damage: float = 14.0
var _cd: float = 0.0


func _ready() -> void:
	add_to_group("crystals") # Allows Hollow Knight style down-pogo bounces!
	collision_layer = 32
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(hazard_width - 12.0, 32.0)
	col.shape = shape
	col.position = Vector2(0, -16)
	add_child(col)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)


func _on_body_entered(body: Node) -> void:
	if _cd <= 0.0 and body is Player:
		_cd = 0.75
		(body as Player).take_damage(damage, Vector2(0.0, -420.0))


func take_hit(_dmg: float) -> void:
	# Indestructible crystal spike — rings on pogo bounce!
	AudioManager.play_sfx("nail_hit_armor", -3.5, 0.14)


func _draw() -> void:
	var count := maxi(3, int(hazard_width / 26.0))
	var step := hazard_width / float(count)
	for i in range(count):
		var bx := -hazard_width * 0.5 + (float(i) + 0.5) * step
		var h := 26.0 + float(i % 2) * 14.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - step * 0.44, 0),
			Vector2(bx, -h),
			Vector2(bx + step * 0.44, 0),
		]), Color(0.55, 0.36, 0.88, 0.90))
		draw_polyline(PackedVector2Array([
			Vector2(bx - step * 0.42, 0),
			Vector2(bx, -h),
			Vector2(bx + step * 0.42, 0),
		]), Color(0.75, 0.96, 1.0, 0.94), 2.0, true)
