class_name SpiritMerchant
extends Area2D

signal merchant_opened

var _time: float = 0.0
var _lantern: Sprite2D


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 96.0
	col.shape = shape
	col.position = Vector2(0, -48)
	add_child(col)

	# Painterly lantern hanging from merchant's gnarled staff
	_lantern = Sprite2D.new()
	var ltex := GlowTextureFactory.load_tex("res://assets/art/flora_lantern.png")
	if ltex != null:
		_lantern.texture = ltex
		var ls := 76.0 / maxf(ltex.get_size().y, 1.0)
		_lantern.scale = Vector2(ls, ls)
		_lantern.position = Vector2(-42, -92)
		_lantern.modulate = Color(1.0, 0.96, 0.85, 0.95)
	add_child(_lantern)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	light.color = Color(0.95, 0.82, 0.52, 1.0)
	light.energy = 1.25
	light.texture_scale = 2.6
	light.position = Vector2(-38, -82)
	add_child(light)

	body_entered.connect(func(b): if b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	if _lantern != null:
		_lantern.position.y = -92.0 + sin(_time * 2.2) * 4.0
		_lantern.rotation = sin(_time * 1.8) * 0.08
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.spirit_merchant", "Spirit Merchant")]


func interact(_player: Player) -> void:
	merchant_opened.emit()


func _draw() -> void:
	var sway := sin(_time * 1.9) * 3.0
	# Curved ancient walking staff holding the glowing blossom lantern
	draw_polyline(PackedVector2Array([
		Vector2(-18, 0), Vector2(-28, -56), Vector2(-36, -118), Vector2(-46, -130), Vector2(-50, -118)
	]), Color(0.18, 0.14, 0.12, 1.0), 5.0, true)

	# Draped mossy traveling cloak silhouette (layered dark teal/indigo with gold trim)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-36, 0), Vector2(-32, -46), Vector2(-24, -84 + sway),
		Vector2(-8, -110 + sway), Vector2(12, -112 + sway),
		Vector2(28, -84 + sway), Vector2(36, -42), Vector2(40, 0),
		Vector2(22, -8), Vector2(4, 2), Vector2(-14, -8),
	]), Color(0.08, 0.13, 0.18, 0.98))

	# Inner layered scarf & shoulder mantle
	draw_colored_polygon(PackedVector2Array([
		Vector2(-28, -74 + sway), Vector2(-10, -96 + sway),
		Vector2(14, -96 + sway), Vector2(30, -72 + sway),
		Vector2(12, -56 + sway), Vector2(-16, -54 + sway),
	]), Color(0.16, 0.28, 0.34, 0.96))
	draw_polyline(PackedVector2Array([
		Vector2(-26, -72 + sway), Vector2(-6, -56 + sway), Vector2(26, -70 + sway)
	]), Color(0.86, 0.72, 0.36, 0.75), 2.4, true)

	# Deep shadowed hood recess + soft feathered lantern-lit eyes
	draw_circle(Vector2(2, -86 + sway), 14.0, Color(0.03, 0.05, 0.09, 0.98))
	var eye_glow := GlowTextureFactory.get_soft_dot(32)
	draw_texture_rect(eye_glow, Rect2(-8.5, -91.5 + sway, 11.0, 11.0), false, Color(1.0, 0.84, 0.42, 0.72))
	draw_texture_rect(eye_glow, Rect2(1.5, -91.5 + sway, 11.0, 11.0), false, Color(1.0, 0.84, 0.42, 0.72))
	draw_circle(Vector2(-3, -86 + sway), 1.8, Color(1.0, 0.96, 0.82, 0.95))
	draw_circle(Vector2(7, -86 + sway), 1.8, Color(1.0, 0.96, 0.82, 0.95))
