class_name WeaponRack
extends Area2D

var _weapon_idx: int = 0
var _time: float = 0.0
var _sprite: Sprite2D
var free_tryout: bool = false


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 90.0
	col.shape = shape
	col.position = Vector2(0, -44)
	add_child(col)

	# Reuse painterly mossy carved pedestal base (no flat white trapezoid!)
	var base := Sprite2D.new()
	var btex := GlowTextureFactory.make_lit_texture("res://assets/art/relic_pedestal.png", "res://assets/art/relic_pedestal_n.png")
	if btex != null:
		base.texture = btex
		var bs := 62.0 / maxf(btex.get_size().y, 1.0)
		base.scale = Vector2(bs, bs)
		base.offset = Vector2(0, -btex.get_size().y * 0.49)
		base.modulate = Color(0.84, 0.82, 0.96, 1.0)
	add_child(base)

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	light.color = Color(0.76, 0.62, 1.0, 1.0)
	light.energy = 0.26
	light.texture_scale = 2.0
	light.position = Vector2(0, -82)
	add_child(light)

	# Soft dark contrast halo so blade reads sharply over sunlit waterfall vistas
	var halo := Sprite2D.new()
	halo.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	halo.modulate = Color(0.02, 0.05, 0.12, 0.65)
	halo.scale = Vector2(1.45, 1.05)
	halo.position = Vector2(0, -88)
	add_child(halo)

	_sprite = Sprite2D.new()
	_sprite.position = Vector2(0, -88)
	_sprite.rotation = -0.35
	_sprite.modulate = Color(0.58, 0.78, 0.92, 1.0)
	_refresh_weapon_preview()
	add_child(_sprite)

	body_entered.connect(func(b): if b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	if _sprite != null:
		_sprite.position.y = -88.0 + sin(_time * 2.6) * 5.0
	queue_redraw()


func _get_unlocked_weapons() -> Array:
	var pool: Array = []
	for w in DataLoader.weapons:
		if GameState.is_weapon_unlocked(String(w.get("id", ""))):
			pool.append(w)
	return pool if not pool.is_empty() else DataLoader.weapons


func _refresh_weapon_preview() -> void:
	var pool := _get_unlocked_weapons()
	if pool.is_empty():
		return
	var next_i := (_weapon_idx + 1) % pool.size()
	var w: Dictionary = pool[next_i]
	var tex := GlowTextureFactory.load_tex(String(w.get("sprite", "")))
	if tex != null:
		_sprite.texture = tex
		var s := 104.0 / maxf(tex.get_size().x, 1.0)
		_sprite.scale = Vector2(s, s)


func get_prompt_text() -> String:
	var pool := _get_unlocked_weapons()
	if pool.is_empty():
		return ""
	var next_i := (_weapon_idx + 1) % pool.size()
	var w: Dictionary = pool[next_i]
	var wid := String(w.get("id", ""))
	var w_name := LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", "")))
	var w_style := LocaleManager.entity_field("weapons", wid, "style", String(w.get("style", "")))
	var prompt_key := "ui.prompts.try_weapon_downgrade_fmt" if (not free_tryout and GameState.current_weapon_tier > 0) else "ui.prompts.try_weapon_fmt"
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.tf(prompt_key, [w_name, w_style])]


func interact(player: Player) -> void:
	var pool := _get_unlocked_weapons()
	if pool.is_empty():
		return
	_weapon_idx = (_weapon_idx + 1) % pool.size()
	var w: Dictionary = pool[_weapon_idx]
	var next_tier := GameState.current_weapon_tier if free_tryout else maxi(0, GameState.current_weapon_tier - 1)
	GameState.equip_weapon(String(w["id"]), GameState.current_weapon_affix, next_tier)
	AudioManager.play_sfx("weapon_equip", -2.5, 0.05)
	_refresh_weapon_preview()
	player.register_interactable(self)


func _draw() -> void:
	draw_circle(Vector2(0, -88), 32.0, Color(0.68, 0.56, 1.0, 0.14))
	draw_arc(Vector2(0, -88), 28.0, _time * 1.1, _time * 1.1 + PI * 1.1, 20, Color(0.78, 0.68, 1.0, 0.45), 1.8, true)
