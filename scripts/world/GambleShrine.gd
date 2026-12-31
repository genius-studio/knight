class_name GambleShrine
extends Area2D

signal gamble_prompt_requested(shrine: GambleShrine)

var used: bool = false
var _interacting_player: Player = null
var _time: float = 0.0
var _light: PointLight2D
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 86.0
	col.shape = shape
	col.position = Vector2(0, -48)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.color = Color(1.0, 0.38, 0.56, 1.0)
	_light.energy = 0.95
	_light.texture_scale = 2.4
	_light.position = Vector2(0, -76)
	add_child(_light)

	if FileAccess.file_exists("res://assets/art/prop_gamble_shrine.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_gamble_shrine.png", "res://assets/art/prop_gamble_shrine_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var sc := 128.0 / maxf(ts.y, 1.0)
			_sprite.scale = Vector2(sc, sc)
			_sprite.offset = Vector2(0, -ts.y * 0.49)
			add_child(_sprite)

	body_entered.connect(func(b): if not used and b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	if _light != null:
		_light.energy = (0.18 if used else 0.95) + sin(_time * 2.8) * 0.14
	if _sprite != null:
		_sprite.modulate = Color(0.42, 0.40, 0.46, 0.72) if used else Color.WHITE
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.gamble_shrine", "Blood Altar (-25% HP → Epic Relic / Motes)")]


func interact(player: Player) -> void:
	if used:
		return
	_interacting_player = player
	gamble_prompt_requested.emit(self)


func accept_gamble() -> Dictionary:
	if used:
		return {}
	var cost_hp := maxf(1.0, roundf(GameState.max_hp * 0.25))
	if GameState.hp <= cost_hp:
		return { "kind": "insufficient_hp", "hp_cost": cost_hp }
	used = true
	if _interacting_player != null and is_instance_valid(_interacting_player):
		_interacting_player.unregister_interactable(self)
	_interacting_player = null

	GameState.hp = maxf(1.0, GameState.hp - cost_hp)
	GameState.hp_changed.emit(GameState.hp, GameState.max_hp)
	AudioManager.play_sfx("curse_accept", -2.0, 0.08)

	var reward_kind := "motes_scroll"
	if not GameState.is_relics_full():
		var epics := GameState.pick_relic_choices(1, null, "epic")
		if not epics.is_empty():
			GameState.add_relic(String(epics[0]["id"]))
			reward_kind = "epic_relic"
	if reward_kind == "motes_scroll":
		GameState.add_motes(65)
	queue_redraw()
	return { "kind": reward_kind, "hp_cost": cost_hp }


func _draw() -> void:
	if _sprite != null:
		if not used:
			var orb := Vector2(0.0, -96.0 + sin(_time * 3.0) * 4.0)
			draw_arc(orb, 24.0, _time * 1.6, _time * 1.6 + PI * 1.35, 22, Color(1.0, 0.84, 0.42, 0.68), 2.0, true)
		return
	var c := Vector2(0.0, -56.0)
	var col := Color(0.32, 0.26, 0.34, 0.72) if used else Color(1.0, 0.36, 0.56, 0.96)
	var base := PackedVector2Array([Vector2(-30, 0), Vector2(30, 0), Vector2(20, -44), Vector2(-20, -44)])
	draw_colored_polygon(base, Color(0.14, 0.10, 0.18, 0.96))
	draw_polyline(base, col, 2.2, true)
	if not used:
		var hover := sin(_time * 3.0) * 6.0
		var orb := c + Vector2(0.0, -24.0 + hover)
		draw_circle(orb, 16.0, Color(1.0, 0.34, 0.52, 0.28))
		draw_colored_polygon(PackedVector2Array([orb + Vector2(0, -14), orb + Vector2(10, 0), orb + Vector2(0, 14), orb + Vector2(-10, 0)]), col)
		draw_arc(orb, 22.0, _time * 1.6, _time * 1.6 + PI * 1.35, 22, Color(1.0, 0.84, 0.42, 0.72), 2.0, true)
