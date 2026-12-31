class_name BounceFlora
extends Area2D

var bounce_velocity: float = -960.0
var _pulse: float = 0.0
var _squash: float = 0.0
var _cd: float = 0.0
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	add_to_group("pogo_hazards")
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 44.0
	col.shape = shape
	col.position = Vector2(0, -18)
	add_child(col)
	if FileAccess.file_exists("res://assets/art/prop_bounce_flora.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_bounce_flora.png", "res://assets/art/prop_bounce_flora_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var sc := 92.0 / maxf(ts.x, 1.0)
			_base_scale = Vector2(sc, sc)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.48)
			add_child(_sprite)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_pulse += delta * 2.8
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
	if _squash > 0.0:
		_squash = maxf(0.0, _squash - delta * 5.2)
	if _sprite != null:
		var sx := 1.0 + _squash * 0.28 + sin(_pulse) * 0.04
		var sy := 1.0 - _squash * 0.34 - sin(_pulse) * 0.03
		_sprite.scale = Vector2(_base_scale.x * sx, _base_scale.y * sy)
	queue_redraw()


func take_hit(_dmg: float) -> void:
	_squash = 1.0
	AudioManager.play_sfx("pogo_bounce", -3.0, 0.08)


func _on_body_entered(body: Node) -> void:
	if _cd > 0.0 or not (body is Player):
		return
	_cd = 0.24
	_squash = 1.0
	var p := body as Player
	p._is_dashing = false
	p._is_shade_dashing = false
	p._is_diving = false
	p.velocity.y = bounce_velocity
	p._jump_cut_active = false
	p._air_dash_available = true
	var mods := GameState.get_stat_modifiers()
	p._jumps_left = 1 + int(mods.get("extra_jumps", 0))
	AudioManager.play_sfx("pogo_bounce", -2.5, 0.14)
	if p.camera_rig != null:
		p.camera_rig.add_shake(0.14, Vector2.UP)


func _draw() -> void:
	var sx := 1.0 + _squash * 0.28 + sin(_pulse) * 0.04
	var sy := 1.0 - _squash * 0.34 - sin(_pulse) * 0.03
	if _sprite != null:
		draw_arc(Vector2(0, -28 * sy), 48.0 + sin(_pulse) * 4.0, PI + 0.2, TAU - 0.2, 18, Color(0.42, 1.0, 0.86, 0.30), 2.0, true)
		return
	var stem := PackedVector2Array([Vector2(-10 * sx, 0), Vector2(10 * sx, 0), Vector2(7 * sx, -26 * sy), Vector2(-7 * sx, -26 * sy)])
	draw_colored_polygon(stem, Color(0.24, 0.44, 0.42, 0.96))
	var cap := PackedVector2Array()
	for i in range(13):
		var a := PI + float(i) / 12.0 * PI
		cap.append(Vector2(cos(a) * 42.0 * sx, -24.0 * sy + sin(a) * 20.0 * sy))
	draw_colored_polygon(cap, Color(0.32, 0.92, 0.78, 0.94))
	draw_polyline(cap, Color(0.84, 1.0, 0.94, 0.96), 2.6, true)
	draw_circle(Vector2(-16 * sx, -30 * sy), 4.2, Color(1.0, 0.94, 0.56, 0.90))
	draw_circle(Vector2(14 * sx, -28 * sy), 3.6, Color(1.0, 0.94, 0.56, 0.90))
	draw_arc(Vector2(0, -28 * sy), 48.0 + sin(_pulse) * 4.0, PI + 0.2, TAU - 0.2, 18, Color(0.42, 1.0, 0.86, 0.30), 2.0, true)
