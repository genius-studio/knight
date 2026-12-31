class_name ParkourChest
extends Area2D

var opened: bool = false
var bonus_motes: int = 55
var _pulse: float = 0.0
var _light: PointLight2D
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 74.0
	col.shape = shape
	col.position = Vector2(0.0, -28.0)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.color = Color(1.0, 0.88, 0.44, 1.0)
	_light.energy = 0.92
	_light.texture_scale = 2.2
	_light.position = Vector2(0.0, -36.0)
	add_child(_light)

	if FileAccess.file_exists("res://assets/art/prop_chest_vault.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_chest_vault.png", "res://assets/art/prop_chest_vault_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 68.0 / maxf(ts.y, 1.0)
			_sprite.scale = Vector2(s, s)
			_sprite.offset = Vector2(0, -ts.y * 0.47)
			add_child(_sprite)

	body_entered.connect(func(b):
		if not opened and b is Player:
			(b as Player).register_interactable(self)
	)
	body_exited.connect(func(b):
		if b is Player:
			(b as Player).unregister_interactable(self)
	)


func get_prompt_text() -> String:
	return "%s  %s" % [
		InputDeviceTracker.get_prompt("interact"),
		LocaleManager.t("ui.prompts.parkour_chest", "Open Secret Vault"),
	]


func interact(player: Player) -> void:
	if opened:
		return
	opened = true
	if player != null and is_instance_valid(player):
		player.unregister_interactable(self)
	GameState.add_motes(bonus_motes)
	GameState.heal(GameState.max_hp * 0.25)
	var scroll_pool: Array[String] = ["brutality", "tactics", "survival", "tempest", "precision", "vitality_surge"]
	var pick := scroll_pool[absi(GameState.run_seed + int(global_position.x) + int(global_position.y)) % scroll_pool.size()]
	GameState.add_scroll(pick)
	GameState.record_parkour_chest_opened()
	AudioManager.play_sfx("relic_select", -1.5, 0.04)
	_spawn_burst_and_callout()
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 2.8
	if _light != null:
		_light.energy = (0.14 if opened else 0.92) + sin(_pulse) * 0.14
	if _sprite != null:
		_sprite.modulate = Color(0.55, 0.62, 0.64, 0.72) if opened else Color(1.0, 0.98, 0.92, 1.0)
	queue_redraw()


func _spawn_burst_and_callout() -> void:
	var host := get_parent()
	if host == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0.0, -28.0)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 18
	p.lifetime = 0.55
	p.spread = 180.0
	p.gravity = Vector2(0, 180)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 260.0
	p.scale_amount_min = 0.18
	p.scale_amount_max = 0.36
	p.texture = GlowTextureFactory.get_soft_dot(32)
	p.color = Color(1.0, 0.90, 0.44)
	p.emitting = true
	host.add_child(p)
	var ptw := p.create_tween()
	ptw.tween_interval(0.65)
	ptw.tween_callback(p.queue_free)

	var lbl := Label.new()
	lbl.text = LocaleManager.t("ui.parkour.chest_reward", "✦ +55 Motes • +1 Scroll • +25% HP")
	lbl.global_position = global_position + Vector2(-120.0, -92.0)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.94))
	lbl.add_theme_constant_override("outline_size", 4)
	host.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 1.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.35).set_delay(0.45)
	tw.chain().tween_callback(lbl.queue_free)


func _draw() -> void:
	if _sprite != null:
		if not opened:
			draw_arc(Vector2(0, -64 + sin(_pulse) * 3.0), 14.0, _pulse * 0.7, _pulse * 0.7 + PI * 1.25, 20, Color(1.0, 0.88, 0.42, 0.72), 2.0, true)
		return
	var trim := Color(0.42, 0.46, 0.44, 0.65) if opened else Color(1.0, 0.86, 0.38, 0.96)
	var body_col := Color(0.14, 0.24, 0.24, 0.96) if opened else Color(0.16, 0.36, 0.34, 0.98)
	var box := Rect2(-26, -30, 52, 30)
	draw_rect(box, body_col)
	draw_rect(box, trim, false, 2.5)
	# Lid (open upward when claimed)
	if opened:
		var lid := PackedVector2Array([Vector2(-26, -30), Vector2(26, -30), Vector2(22, -52), Vector2(-22, -52)])
		draw_colored_polygon(lid, Color(0.10, 0.18, 0.20, 0.92))
		draw_polyline(lid, trim, 2.0, true)
	else:
		var lid := PackedVector2Array([Vector2(-28, -30), Vector2(28, -30), Vector2(22, -46), Vector2(-22, -46)])
		draw_colored_polygon(lid, Color(0.22, 0.48, 0.44, 0.98))
		draw_polyline(lid, trim, 2.5, true)
		draw_circle(Vector2(0.0, -28.0), 5.5, Color(1.0, 0.94, 0.56, 0.98))
		draw_arc(Vector2(0.0, -34.0), 34.0 + sin(_pulse) * 4.0, PI + 0.15, TAU - 0.15, 16, Color(1.0, 0.90, 0.44, 0.32), 2.0, true)
