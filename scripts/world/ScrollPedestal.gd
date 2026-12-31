class_name ScrollPedestal
extends Area2D

signal scroll_opened(pedestal: ScrollPedestal)

var used: bool = false
var _interacting_player: Player = null
var _time: float = 0.0
var _light: PointLight2D
var _scroll_sp: Sprite2D = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 90.0
	col.shape = shape
	col.position = Vector2(0, -44)
	add_child(col)

	var sp := Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/relic_pedestal.png", "res://assets/art/relic_pedestal_n.png")
	if tex != null:
		sp.texture = tex
		var s := 74.0 / maxf(tex.get_size().y, 1.0)
		sp.scale = Vector2(s, s)
		sp.offset = Vector2(0, -tex.get_size().y * 0.49)
	add_child(sp)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	_light.color = Color(0.95, 0.82, 0.42, 1.0)
	_light.energy = 0.38
	_light.texture_scale = 2.1
	_light.position = Vector2(0, -86)
	add_child(_light)

	if FileAccess.file_exists("res://assets/art/prop_power_scroll.png"):
		var stex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_power_scroll.png", "res://assets/art/prop_power_scroll_n.png")
		if stex != null:
			_scroll_sp = Sprite2D.new()
			_scroll_sp.texture = stex
			var sc := 54.0 / maxf(stex.get_size().x, 1.0)
			_scroll_sp.scale = Vector2(sc, sc)
			_scroll_sp.position = Vector2(0, -98)
			add_child(_scroll_sp)

	body_entered.connect(func(b): if not used and b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	_light.energy = (0.20 if used else 0.38) + sin(_time * 2.8) * 0.06
	if _scroll_sp != null:
		_scroll_sp.visible = not used
		_scroll_sp.position.y = -98.0 + sin(_time * 3.0) * 5.0
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.claim_scroll", "Claim Power Scroll")]


func interact(player: Player) -> void:
	if used:
		return
	_interacting_player = player
	scroll_opened.emit(self)


func mark_used() -> void:
	used = true
	if _interacting_player != null and is_instance_valid(_interacting_player):
		_interacting_player.unregister_interactable(self)
	_interacting_player = null
	queue_redraw()


func _draw() -> void:
	if not used:
		var hover := sin(_time * 3.0) * 5.0
		var c := Vector2(0, -98 + hover)
		# Subtle warm parchment aura (no blown-out white rectangle)
		draw_circle(c, 26.0, Color(0.95, 0.78, 0.38, 0.07))
		if _scroll_sp != null:
			draw_arc(c, 28.0, _time * 1.4, _time * 1.4 + PI * 1.15, 22, Color(0.55, 0.98, 0.82, 0.56), 2.0, true)
			return
		# Rolled aged parchment body
		draw_rect(Rect2(c.x - 18, c.y - 9, 36, 18), Color(0.68, 0.56, 0.36, 0.98))
		draw_rect(Rect2(c.x - 18, c.y - 9, 36, 18), Color(0.28, 0.18, 0.08, 0.92), false, 1.8)
		# Ornate end spindles (gold & emerald)
		draw_rect(Rect2(c.x - 22, c.y - 12, 6, 24), Color(0.76, 0.58, 0.24, 1.0))
		draw_rect(Rect2(c.x + 16, c.y - 12, 6, 24), Color(0.76, 0.58, 0.24, 1.0))
		# Emerald wax seal & ribbon
		draw_line(Vector2(c.x, c.y - 9), Vector2(c.x, c.y + 9), Color(0.18, 0.68, 0.52, 0.95), 4.0)
		draw_circle(c, 4.5, Color(0.96, 0.38, 0.42, 0.98))
		# Subtle orbiting rune arc
		draw_arc(c, 26.0, _time * 1.4, _time * 1.4 + PI * 1.15, 22, Color(0.55, 0.98, 0.82, 0.58), 2.0, true)
