class_name ExitPortal
extends Area2D

signal portal_entered

var unlocked: bool = true
var portal_is_boss_descend: bool = false
var next_depth: int = 2
var _time: float = 0.0
var _light: PointLight2D
var _arch: Sprite2D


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
	_light.color = Color(0.42, 1.0, 0.88, 1.0) if unlocked else Color(0.75, 0.30, 0.72, 1.0)
	_light.texture_scale = 3.4
	_light.position = Vector2(0, -95)
	add_child(_light)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func set_unlocked(state: bool) -> void:
	unlocked = state
	if _light != null:
		_light.color = Color(0.42, 1.0, 0.88, 1.0) if unlocked else Color(0.75, 0.30, 0.72, 1.0)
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
	var label := LocaleManager.tf("ui.prompts.portal_descend_fmt", [next_depth]) if portal_is_boss_descend else LocaleManager.t("ui.prompts.portal_next", "Enter Next Glade")
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), label]


func interact(player: Player) -> void:
	if not unlocked:
		AudioManager.play_sfx("ui_move", -3.0, 0.0)
		return
	player.unregister_interactable(self)
	AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
	portal_entered.emit()


func _draw() -> void:
	# Swirling luminous Spirit Vortex sitting cleanly inside the carved archway
	var portal_col := Color(0.32, 0.98, 0.90, 0.68) if unlocked else Color(0.62, 0.18, 0.52, 0.45)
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
