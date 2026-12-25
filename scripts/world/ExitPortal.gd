class_name ExitPortal
extends Area2D

signal portal_entered(target_room_id: String)

var unlocked: bool = true
var portal_is_boss_descend: bool = false
var next_depth: int = 2
var target_room_id: String = ""
var route_tag: String = ""
var is_alt_branch: bool = false

var _time: float = 0.0
var _light: PointLight2D
var _arch: Sprite2D
var _route_lbl: Label


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(120, 175)
	col.shape = shape
	col.position = Vector2(0, -88)
	add_child(col)

	_arch = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/portal_arch.png", "res://assets/art/portal_arch_n.png")
	if tex != null:
		_arch.texture = tex
		var ts := tex.get_size()
		var s := 230.0 / maxf(ts.y, 1.0)
		_arch.scale = Vector2(s, s)
		_arch.offset = Vector2(0, -ts.y * 0.49)
	_arch.z_index = 1
	add_child(_arch)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_light.energy = 1.6 if unlocked else 0.85
	_light.color = _get_route_color() if unlocked else Color(0.75, 0.30, 0.72, 1.0)
	_light.texture_scale = 3.4
	_light.position = Vector2(0, -95)
	add_child(_light)

	_route_lbl = Label.new()
	_route_lbl.position = Vector2(-105, -225)
	_route_lbl.size = Vector2(210, 26)
	_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_route_lbl.add_theme_font_size_override("font_size", 14)
	_route_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.11, 0.94))
	_route_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_route_lbl)
	_refresh_route_label()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _get_route_color() -> Color:
	match route_tag:
		"boss":
			return Color(1.0, 0.42, 0.36, 1.0)
		"trial":
			return Color(1.0, 0.84, 0.36, 1.0)
		"cursed":
			return Color(0.95, 0.42, 0.96, 1.0)
		_:
			return Color(0.42, 1.0, 0.88, 1.0)


func _refresh_route_label() -> void:
	if _route_lbl == null:
		return
	if target_room_id != "" and not portal_is_boss_descend:
		var dest := LocaleManager.room_name(target_room_id)
		var tag_key := "ui.prompts.route_tag_" + (route_tag if route_tag != "" else "combat")
		var tag_lbl := LocaleManager.t(tag_key, route_tag.capitalize())
		_route_lbl.text = "%s · %s" % [dest, tag_lbl]
		_route_lbl.add_theme_color_override("font_color", _get_route_color() if unlocked else Color(0.75, 0.72, 0.80, 0.78))
		_route_lbl.visible = true
	else:
		_route_lbl.visible = false


func set_unlocked(state: bool) -> void:
	unlocked = state
	if _light != null:
		_light.color = _get_route_color() if unlocked else Color(0.75, 0.30, 0.72, 1.0)
	_refresh_route_label()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _light != null:
		_light.energy = (1.6 if unlocked else 0.85) + sin(_time * 3.0) * 0.18
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).register_interactable(self)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).unregister_interactable(self)


func get_prompt_text() -> String:
	if not unlocked:
		return LocaleManager.t("ui.prompts.portal_locked", "Defeat remaining foes to unseal")
	var label := ""
	if portal_is_boss_descend:
		label = LocaleManager.tf("ui.prompts.portal_descend_fmt", [next_depth])
	elif target_room_id != "":
		var dest_name := LocaleManager.room_name(target_room_id)
		var tag_key := "ui.prompts.route_tag_" + (route_tag if route_tag != "" else "combat")
		var tag_label := LocaleManager.t(tag_key, route_tag.capitalize())
		label = LocaleManager.tf("ui.prompts.portal_route_fmt", [dest_name, tag_label], "Enter %s (%s)")
	else:
		label = LocaleManager.t("ui.prompts.portal_next", "Enter Next Glade")
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), label]


func interact(player: Player) -> void:
	if not unlocked:
		AudioManager.play_sfx("ui_move", -3.0, 0.0)
		return
	player.unregister_interactable(self)
	AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
	portal_entered.emit(target_room_id)


func _draw() -> void:
	# Swirling luminous Spirit Vortex sitting cleanly inside the carved archway
	var r_col := _get_route_color()
	var portal_col := Color(r_col.r, r_col.g, r_col.b, 0.68) if unlocked else Color(0.62, 0.18, 0.52, 0.45)
	var core_col := Color(1.15, 1.12, 0.92, 0.92) if unlocked else Color(0.85, 0.35, 0.65, 0.42)
	var center := Vector2(0, -90)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, -6), Vector2(-42, -138), Vector2(0, -162),
		Vector2(42, -138), Vector2(44, -6),
	]), Color(portal_col.r, portal_col.g, portal_col.b, 0.30))

	var r := 30.0 + sin(_time * 4.0) * 4.0
	draw_arc(center, r, _time * 2.1, _time * 2.1 + PI * 1.45, 28, portal_col, 4.5, true)
	draw_arc(center, r * 0.65, -_time * 3.0, -_time * 3.0 + PI * 1.3, 24, Color(1.0, 0.92, 0.56, 0.68), 3.0, true)
	draw_circle(center, 14.0 + sin(_time * 5.0) * 2.5, core_col)
