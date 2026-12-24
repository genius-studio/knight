class_name SecretWall
extends Node2D

signal secret_broken(wall: SecretWall)

var hp: float = 42.0
var max_hp: float = 42.0
var mote_value: int = 36
var heal_amount: float = 18.0
var soul_amount: float = 25.0
var broken: bool = false
var player_ref: Node2D = null
var fx_container: Node2D = null

var _flash: float = 0.0
var _pulse: float = 0.0
var _shake: float = 0.0
var _light: PointLight2D


func _ready() -> void:
	add_to_group("crystals")
	_pulse = randf() * TAU
	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	_light.color = Color(0.55, 0.96, 1.0, 1.0)
	_light.energy = 0.45
	_light.texture_scale = 1.4
	_light.position = Vector2(0, -42)
	add_child(_light)


func _process(delta: float) -> void:
	_pulse += delta * 2.8
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 6.0)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 28.0)
	if _light != null:
		_light.energy = 0.42 + sin(_pulse) * 0.14 + _flash * 0.7
	queue_redraw()


func take_hit(dmg: float) -> void:
	if broken:
		return
	hp -= dmg
	_flash = 1.0
	_shake = 6.0
	AudioManager.play_sfx("hit_impact", -4.0, 0.12)
	if hp <= 0.0:
		_shatter()


func _shatter() -> void:
	broken = true
	AudioManager.play_sfx("slam_impact", -2.5, 0.08)
	AudioManager.play_sfx("streak_bonus", -1.5, 0.05)
	GameState.heal(heal_amount)
	GameState.add_soul(soul_amount)
	var parent_fx: Node = fx_container if fx_container != null else get_parent()
	if parent_fx != null:
		var sw := SlashFX.new()
		sw.setup(1.0, "side", 2, true)
		sw.global_position = global_position + Vector2(0, -42)
		parent_fx.add_child(sw)
		for _i in range(6):
			var mote := SpiritMote.new()
			mote.value = int(round(float(mote_value) / 6.0))
			mote.target = player_ref
			mote.global_position = global_position + Vector2(0, -34)
			mote.velocity = Vector2(randf_range(-160, 160), randf_range(-320, -170))
			parent_fx.add_child(mote)
	secret_broken.emit(self)
	queue_free()


func _draw() -> void:
	var ox := sin(_pulse * 12.0) * _shake if _shake > 0.1 else 0.0
	var slab := Rect2(-23 + ox, -84, 46, 84)
	var base_col := Color(0.16, 0.24, 0.28, 0.96).lerp(Color(0.85, 0.98, 1.0, 1.0), _flash * 0.55)
	var rim_col := Color(0.42, 0.72, 0.74, 0.75)
	draw_rect(slab, base_col)
	draw_rect(slab, rim_col, false, 2.2)

	# Subtle glowing rune seam hinting that this wall is breakable
	var glow_a := 0.38 + sin(_pulse) * 0.18
	var seam_col := Color(0.56, 0.98, 1.0, glow_a)
	draw_line(Vector2(-2 + ox, -74), Vector2(4 + ox, -52), seam_col, 2.0)
	draw_line(Vector2(4 + ox, -52), Vector2(-5 + ox, -28), seam_col, 2.0)
	draw_line(Vector2(-5 + ox, -28), Vector2(2 + ox, -10), seam_col, 1.8)

	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	if ratio < 0.75:
		draw_line(Vector2(4 + ox, -52), Vector2(18 + ox, -40), Color(0.75, 1.0, 1.0, 0.85), 2.4)
		draw_line(Vector2(-5 + ox, -28), Vector2(-18 + ox, -18), Color(0.75, 1.0, 1.0, 0.82), 2.2)
	if ratio < 0.45:
		draw_line(Vector2(-2 + ox, -74), Vector2(-17 + ox, -60), Color(1.0, 0.98, 0.86, 0.95), 2.8)
		draw_line(Vector2(4 + ox, -52), Vector2(19 + ox, -64), Color(1.0, 0.98, 0.86, 0.95), 2.6)
		draw_line(Vector2(-5 + ox, -28), Vector2(16 + ox, -16), Color(1.0, 0.98, 0.86, 0.95), 2.6)
