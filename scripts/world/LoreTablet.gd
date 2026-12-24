class_name LoreTablet
extends Area2D

signal lore_read(lore_id: String)

var lore_id: String = "lore_sanctuary"
var _time: float = 0.0
var _glyph_sprite: Sprite2D


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 84.0
	col.shape = shape
	col.position = Vector2(0, -40)
	add_child(col)

	var stele := Sprite2D.new()
	var lit_tex := GlowTextureFactory.make_lit_texture("res://assets/art/relic_pedestal.png", "res://assets/art/relic_pedestal_n.png")
	if lit_tex != null:
		stele.texture = lit_tex
		var ts := lit_tex.get_size()
		var sc := 84.0 / maxf(ts.y, 1.0)
		stele.scale = Vector2(sc, sc)
		stele.offset = Vector2(0.0, -ts.y * 0.47)
	stele.modulate = Color(0.66, 0.84, 0.98, 0.98)
	add_child(stele)

	_glyph_sprite = Sprite2D.new()
	_glyph_sprite.texture = GlowTextureFactory.get_radial_glow(96, 1.8)
	_glyph_sprite.position = Vector2(0, -68)
	_glyph_sprite.scale = Vector2(0.55, 0.55)
	_glyph_sprite.modulate = Color(0.58, 0.96, 1.0, 0.72)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glyph_sprite.material = add_mat
	add_child(_glyph_sprite)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	light.color = Color(0.62, 0.92, 1.0, 1.0)
	light.energy = 0.85
	light.texture_scale = 2.0
	light.position = Vector2(0, -58)
	add_child(light)

	body_entered.connect(func(b): if b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	if _glyph_sprite != null:
		_glyph_sprite.position.y = -72.0 + sin(_time * 2.4) * 5.0
		_glyph_sprite.modulate.a = 0.52 + sin(_time * 3.1) * 0.24
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.read_lore", "Read Lore Tablet")]


func interact(_player: Player) -> void:
	GameState.record_discovery("lore", lore_id)
	AudioManager.play_sfx("ui_confirm", -4.0, 0.04)
	lore_read.emit(lore_id)


func _draw() -> void:
	var pulse := 0.55 + sin(_time * 2.8) * 0.28
	var gy := -72.0 + sin(_time * 2.4) * 5.0
	draw_line(Vector2(-7, gy - 8), Vector2(7, gy - 8), Color(0.72, 0.98, 1.0, pulse), 1.8)
	draw_line(Vector2(-5, gy - 2), Vector2(5, gy - 2), Color(0.72, 0.98, 1.0, pulse), 1.8)
	draw_line(Vector2(-6, gy + 4), Vector2(6, gy + 4), Color(0.72, 0.98, 1.0, pulse), 1.8)
