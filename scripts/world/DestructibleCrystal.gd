class_name DestructibleCrystal
extends Node2D

var hp: float = 30.0
var mote_value: int = 12
var player_ref: Node2D = null
var fx_container: Node2D = null
var _flash: float = 0.0
var _pulse: float = 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	add_to_group("crystals")
	_pulse = randf() * TAU

	var light := PointLight2D.new()
	light.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	light.color = Color(0.45, 0.98, 1.0, 1.0)
	light.energy = 0.85
	light.texture_scale = 1.8
	light.position = Vector2(0, -34)
	add_child(light)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.load_tex("res://assets/art/flora_crystal.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var s := 78.0 / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sprite_living.gdshader")
	_mat.set_shader_parameter("rim_color", Color(0.55, 1.0, 1.0, 1.0))
	_mat.set_shader_parameter("rim_strength", 0.7)
	_mat.set_shader_parameter("emissive_boost", 1.22)
	_sprite.material = _mat
	add_child(_sprite)


func _process(delta: float) -> void:
	_pulse += delta * 2.4
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 6.0)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash)
	if _mat != null:
		_mat.set_shader_parameter("emissive_boost", 1.18 + 0.14 * sin(_pulse))


func take_hit(dmg: float) -> void:
	hp -= dmg
	_flash = 1.0
	AudioManager.play_sfx("hit_impact", -5.0, 0.14)
	if _sprite != null:
		_sprite.scale *= 1.08
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", _sprite.scale / 1.08, 0.12)
	if hp <= 0.0:
		_shatter()


func _shatter() -> void:
	AudioManager.play_sfx("enemy_death", -4.5, 0.18)
	for i in range(3):
		var mote := SpiritMote.new()
		mote.value = int(round(float(mote_value) / 3.0))
		mote.target = player_ref
		mote.global_position = global_position + Vector2(0, -28)
		mote.velocity = Vector2(randf_range(-140, 140), randf_range(-300, -160))
		if fx_container != null:
			fx_container.add_child(mote)
		else:
			get_parent().add_child(mote)
	queue_free()
