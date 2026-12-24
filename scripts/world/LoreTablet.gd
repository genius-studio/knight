class_name LoreTablet
extends Area2D

signal lore_read(lore_id: String)

var lore_id: String = "lore_sanctuary"
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 84.0
	col.shape = shape
	col.position = Vector2(0, -40)
	add_child(col)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	light.color = Color(0.62, 0.92, 1.0, 1.0)
	light.energy = 0.75
	light.texture_scale = 1.9
	light.position = Vector2(0, -56)
	add_child(light)

	body_entered.connect(func(b): if b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.read_lore", "Read Lore Tablet")]


func interact(_player: Player) -> void:
	GameState.record_discovery("lore", lore_id)
	AudioManager.play_sfx("ui_confirm", -4.0, 0.04)
	lore_read.emit(lore_id)


func _draw() -> void:
	# Carved ancient mossy stele with glowing cyan glyphs
	draw_colored_polygon(PackedVector2Array([
		Vector2(-20, 0), Vector2(-18, -62), Vector2(0, -78), Vector2(18, -62), Vector2(20, 0)
	]), Color(0.10, 0.16, 0.24, 0.96))
	draw_polyline(PackedVector2Array([
		Vector2(-20, 0), Vector2(-18, -62), Vector2(0, -78), Vector2(18, -62), Vector2(20, 0)
	]), Color(0.55, 0.88, 0.96, 0.75), 2.0, true)
	var pulse := 0.6 + sin(_time * 2.8) * 0.3
	for ry in [-52.0, -38.0, -24.0]:
		draw_line(Vector2(-9, ry), Vector2(9, ry), Color(0.62, 0.96, 1.0, pulse), 2.2)
