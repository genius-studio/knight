class_name CursedChest
extends Area2D

signal curse_prompt_requested(chest: CursedChest)
signal curse_accepted(chest: CursedChest)

var used: bool = false
var _time: float = 0.0
var _light: PointLight2D
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 90.0
	col.shape = shape
	col.position = Vector2(0, -34)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.color = Color(0.95, 0.32, 0.96, 1.0)
	_light.energy = 1.45
	_light.texture_scale = 2.6
	_light.position = Vector2(0, -44)
	add_child(_light)

	if FileAccess.file_exists("res://assets/art/prop_chest_cursed.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_chest_cursed.png", "res://assets/art/prop_chest_cursed_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 76.0 / maxf(ts.y, 1.0)
			_sprite.scale = Vector2(s, s)
			_sprite.offset = Vector2(0, -ts.y * 0.47)
			add_child(_sprite)

	body_entered.connect(func(b): if not used and b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	_light.energy = (0.25 if used else 1.4) + sin(_time * 4.2) * 0.22
	if _sprite != null:
		_sprite.modulate = Color(0.45, 0.45, 0.52, 0.72) if used else Color.WHITE
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.cursed_chest", "Cursed Chest (+Epic Relic, +Scroll, 2-Kill Curse)")]


func interact(_player: Player) -> void:
	if used:
		return
	curse_prompt_requested.emit(self)


func accept_curse(player: Player = null) -> void:
	if used:
		return
	used = true
	if player != null:
		player.unregister_interactable(self)
	AudioManager.play_sfx("curse_accept", -1.5, 0.03)
	GameState.apply_curse(2)
	GameState.add_motes(40)
	curse_accepted.emit(self)
	queue_redraw()


func _draw() -> void:
	if _sprite != null:
		if not used:
			draw_arc(Vector2(0, -68 + sin(_time * 3.0) * 4.0), 16.0, _time * 1.8, _time * 1.8 + PI * 1.4, 20, Color(1.0, 0.42, 0.95, 0.85), 2.4, true)
		return
	var body_col := Color(0.18, 0.10, 0.26, 1.0) if not used else Color(0.12, 0.12, 0.16, 0.7)
	var trim_col := Color(1.0, 0.78, 0.36, 0.95) if not used else Color(0.35, 0.35, 0.42, 0.6)
	draw_rect(Rect2(-34, -44, 68, 44), body_col)
	draw_rect(Rect2(-34, -44, 68, 44), trim_col, false, 3.0)
	draw_arc(Vector2(0, -44), 34.0, PI, TAU, 20, body_col, 16.0, true)
	draw_circle(Vector2(0, -24), 7.0, Color(1.0, 0.35, 0.92, 0.95) if not used else Color(0.3, 0.3, 0.3, 0.5))
	if not used:
		draw_arc(Vector2(0, -56 + sin(_time * 3.0) * 4.0), 16.0, _time * 1.8, _time * 1.8 + PI * 1.4, 20, Color(1.0, 0.42, 0.95, 0.85), 2.4, true)
