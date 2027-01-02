class_name RelicPedestal
extends Area2D

signal pedestal_opened(pedestal: RelicPedestal)

var used: bool = false
var cached_choices: Array[Dictionary] = []
var _interacting_player: Player = null
var _time: float = 0.0
var _light: PointLight2D


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 96.0
	col.shape = shape
	col.position = Vector2(0, -48)
	add_child(col)

	var sp := Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/relic_pedestal.png", "res://assets/art/relic_pedestal_n.png")
	if tex != null:
		sp.texture = tex
		var ts := tex.get_size()
		var s := 96.0 / maxf(ts.y, 1.0)
		sp.scale = Vector2(s, s)
		sp.offset = Vector2(0, -ts.y * 0.49)
	add_child(sp)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_light.color = Color(1.0, 0.88, 0.45, 1.0)
	_light.energy = 1.6
	_light.texture_scale = 2.8
	_light.position = Vector2(0, -104)
	add_child(_light)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	_light.energy = (0.35 if used else 1.6) + sin(_time * 3.0) * 0.16
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if not used and body is Player:
		(body as Player).register_interactable(self)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).unregister_interactable(self)


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.claim_relic", "Claim Spirit Relic")]


func interact(player: Player) -> void:
	if used:
		return
	_interacting_player = player
	pedestal_opened.emit(self)


func mark_used() -> void:
	used = true
	if _interacting_player != null and is_instance_valid(_interacting_player):
		_interacting_player.unregister_interactable(self)
	_interacting_player = null
	queue_redraw()


func _draw() -> void:
	if not used:
		var hover := sin(_time * 3.2) * 8.0
		var center := Vector2(0, -124 + hover)
		draw_circle(center, 38.0, Color(1.0, 0.88, 0.45, 0.30))
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, -24),
			center + Vector2(18, 0),
			center + Vector2(0, 24),
			center + Vector2(-18, 0),
		]), Color(1.25, 1.02, 0.56, 1.0))
		draw_arc(center, 30.0, _time * 1.5, _time * 1.5 + PI * 1.4, 24, Color(0.55, 1.0, 0.95, 0.85), 2.5, true)
