class_name CrystalHazard
extends Area2D

var hazard_width: float = 120.0
var damage: float = 14.0
var _cd: float = 0.0
var _player_inside: Player = null


func _ready() -> void:
	add_to_group("pogo_hazards") # Allows Hollow Knight style down-pogo bounces!
	collision_layer = 32
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(hazard_width - 12.0, 32.0)
	col.shape = shape
	col.position = Vector2(0, -16)
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# Tiled painterly amethyst crystal spikes
	var tex := GlowTextureFactory.load_tex("res://assets/art/flora_crystal.png")
	if tex != null:
		var count := maxi(2, int(round(hazard_width / 46.0)))
		var step := hazard_width / float(count)
		var ts := tex.get_size()
		for i in range(count):
			var sp := Sprite2D.new()
			sp.texture = tex
			var h_target := 46.0 + float(i % 2) * 14.0
			var sc := h_target / maxf(ts.y, 1.0)
			sp.scale = Vector2(sc * (1.0 if i % 2 == 0 else -1.0), sc)
			sp.offset = Vector2(0.0, -ts.y * 0.45)
			sp.position = Vector2(-hazard_width * 0.5 + (float(i) + 0.5) * step, 2.0)
			sp.modulate = Color(0.84, 0.56, 1.0, 0.96)
			add_child(sp)


func _process(delta: float) -> void:
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
	if _player_inside != null and is_instance_valid(_player_inside) and _cd <= 0.0:
		_apply_hazard_damage(_player_inside)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player_inside = body as Player
		if _cd <= 0.0:
			_apply_hazard_damage(_player_inside)


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		_player_inside = null


func _apply_hazard_damage(p: Player) -> void:
	_cd = 0.75
	var dx := p.global_position.x - global_position.x
	var dx_sign := 1.0 if dx >= 0.0 else -1.0
	p.take_damage(damage, Vector2(dx_sign * 260.0, -420.0))


func take_hit(_dmg: float) -> void:
	# Indestructible crystal spike — rings on pogo bounce!
	AudioManager.play_sfx("nail_hit_armor", -3.5, 0.14)
