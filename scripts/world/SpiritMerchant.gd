class_name SpiritMerchant
extends Area2D

signal merchant_opened

var _time: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial
var _lantern_light: PointLight2D


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 96.0
	col.shape = shape
	col.position = Vector2(0, -56)
	add_child(col)

	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a := float(i) / 18.0 * TAU
		pts.append(Vector2(cos(a) * 40.0, sin(a) * 6.5))
	shadow.polygon = pts
	shadow.color = Color(0.0, 0.03, 0.06, 0.48)
	shadow.z_index = -1
	add_child(shadow)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.make_lit_texture("res://assets/art/npc_spirit_merchant.png", "res://assets/art/npc_spirit_merchant_n.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 142.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.485)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.95, 0.84, 0.56, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.42)
	_mat.set_shader_parameter("breathe_amp", 0.022)
	_mat.set_shader_parameter("breathe_speed", 1.9)
	_mat.set_shader_parameter("emissive_boost", 1.04)
	_sprite.material = _mat
	add_child(_sprite)

	_lantern_light = PointLight2D.new()
	_lantern_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_lantern_light.color = Color(0.98, 0.80, 0.46, 1.0)
	_lantern_light.energy = 1.25
	_lantern_light.texture_scale = 2.7
	_lantern_light.position = Vector2(-42, -101)
	add_child(_lantern_light)

	body_entered.connect(func(b): if b is Player: (b as Player).register_interactable(self))
	body_exited.connect(func(b): if b is Player: (b as Player).unregister_interactable(self))


func _process(delta: float) -> void:
	_time += delta
	if _lantern_light != null:
		_lantern_light.energy = 1.18 + sin(_time * 2.8) * 0.14
	if _mat != null:
		_mat.set_shader_parameter("time_sec", _time)


func get_prompt_text() -> String:
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t("ui.prompts.spirit_merchant", "Wandering Merchant")]


func interact(_player: Player) -> void:
	merchant_opened.emit()
