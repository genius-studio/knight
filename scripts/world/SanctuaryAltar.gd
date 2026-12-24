class_name SanctuaryAltar
extends Area2D

signal altar_opened

var _time: float = 0.0
var _light: PointLight2D


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 104.0
	col.shape = shape
	col.position = Vector2(0, -56)
	add_child(col)

	var sp := Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/sanctuary_altar.png", "res://assets/art/sanctuary_altar_n.png")
	if tex != null:
		sp.texture = tex
		var ts := tex.get_size()
		var s := 142.0 / maxf(ts.y, 1.0)
		sp.scale = Vector2(s, s)
		sp.offset = Vector2(0, -ts.y * 0.49)
	add_child(sp)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_light.color = Color(0.55, 1.0, 0.88, 1.0)
	_light.energy = 1.55
	_light.texture_scale = 3.0
	_light.position = Vector2(0, -108)
	add_child(_light)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	_light.energy = 1.5 + sin(_time * 2.5) * 0.16
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).register_interactable(self)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).unregister_interactable(self)


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.sanctuary_upgrades", "Sanctuary Upgrades")]


func interact(_player: Player) -> void:
	altar_opened.emit()


func _draw() -> void:
	var hover := sin(_time * 2.4) * 5.0
	var core := Vector2(0, -138 + hover)
	draw_circle(core, 32.0, Color(0.45, 1.0, 0.88, 0.22))
	draw_circle(core, 12.0, Color(0.82, 1.0, 0.96, 0.92))
	draw_circle(core, 6.0, Color(1.25, 1.25, 1.12, 1.0))
	draw_arc(core, 22.0, _time * 1.1, _time * 1.1 + PI * 1.5, 28, Color(1.0, 0.92, 0.56, 0.72), 2.2, true)
