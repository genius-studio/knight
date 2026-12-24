class_name SpiritRig
extends Node2D

var facing: float = 1.0
var is_running: bool = false
var is_grounded: bool = true
var is_wall_sliding: bool = false
var is_dashing: bool = false
var hurt_flash: float = 0.0
var run_cycle: float = 0.0
var idle_time: float = 0.0
var visual_scale: Vector2 = Vector2.ONE
var lean_angle: float = 0.0
var spin_angle: float = 0.0
var blade_swing_timer: float = 0.0
var blade_swing_dir: int = 0

var _sprite: Sprite2D
var _sprite_mat: ShaderMaterial
var _scarf_points: Array[Vector2] = []
var _scarf_line: Line2D
var _scarf_glow: Line2D
var _aura_sprite: Sprite2D
var _light: PointLight2D
var _wisp_pos: Vector2 = Vector2(-34, -58)
var _pivot: Node2D

const SCARF_COUNT := 10


func _ready() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for i in range(SCARF_COUNT):
		_scarf_points.append(Vector2(-i * 7.0, -32.0))

	_scarf_glow = Line2D.new()
	_scarf_glow.width = 18.0
	_scarf_glow.top_level = true
	_scarf_glow.joint_mode = Line2D.LINE_JOINT_ROUND
	_scarf_glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	_scarf_glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var glow_grad := Gradient.new()
	glow_grad.set_color(0, Color(0.32, 0.96, 1.0, 0.50))
	glow_grad.set_color(1, Color(0.18, 0.80, 0.95, 0.0))
	_scarf_glow.gradient = glow_grad
	_scarf_glow.material = add_mat
	add_child(_scarf_glow)

	_scarf_line = Line2D.new()
	_scarf_line.width = 7.0
	_scarf_line.top_level = true
	_scarf_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_scarf_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_scarf_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var core_grad := Gradient.new()
	core_grad.set_color(0, Color(0.92, 1.0, 1.0, 0.92))
	core_grad.set_color(1, Color(0.28, 0.92, 0.95, 0.0))
	_scarf_line.gradient = core_grad
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 1.0))
	wc.add_point(Vector2(1.0, 0.12))
	_scarf_line.width_curve = wc
	add_child(_scarf_line)

	_aura_sprite = Sprite2D.new()
	_aura_sprite.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	_aura_sprite.modulate = Color(0.42, 0.96, 1.0, 0.22)
	_aura_sprite.scale = Vector2(1.45, 1.45)
	_aura_sprite.position = Vector2(0, -32)
	_aura_sprite.material = add_mat
	add_child(_aura_sprite)

	_pivot = Node2D.new()
	add_child(_pivot)

	_sprite = Sprite2D.new()
	var tex := GlowTextureFactory.load_tex("res://assets/art/char_spirit_knight.png")
	if tex != null:
		_sprite.texture = tex
		var ts := tex.get_size()
		var target_h := 96.0
		var s := target_h / maxf(ts.y, 1.0)
		_sprite.scale = Vector2(s, s)
		_sprite.offset = Vector2(0, -ts.y * 0.48)
	_sprite_mat = ShaderMaterial.new()
	_sprite_mat.shader = load("res://shaders/sprite_living.gdshader")
	_sprite_mat.set_shader_parameter("rim_color", Color(0.55, 0.98, 1.0, 1.0))
	_sprite_mat.set_shader_parameter("rim_strength", 0.42)
	_sprite_mat.set_shader_parameter("emissive_boost", 1.04)
	_sprite_mat.set_shader_parameter("breathe_amp", 0.025)
	_sprite_mat.set_shader_parameter("breathe_speed", 3.2)
	_sprite.material = _sprite_mat
	_pivot.add_child(_sprite)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_light.color = Color(0.60, 0.98, 1.0, 1.0)
	_light.energy = 1.25
	_light.texture_scale = 2.6
	_light.position = Vector2(0, -34)
	add_child(_light)


func get_sprite_texture() -> Texture2D:
	return _sprite.texture if _sprite != null else null


func trigger_jump_squash() -> void:
	visual_scale = Vector2(0.78, 1.26)


func trigger_land_squash() -> void:
	visual_scale = Vector2(1.28, 0.74)


func trigger_double_jump_spin() -> void:
	spin_angle = TAU * facing
	visual_scale = Vector2(0.82, 1.24)


func trigger_swing(dir_idx: int) -> void:
	blade_swing_timer = 0.22
	blade_swing_dir = dir_idx
	visual_scale = Vector2(1.16, 0.92)


func update_visuals(delta: float, velocity: Vector2, p_facing: float, grounded: bool, wall_sliding: bool, dashing: bool, invuln: float) -> void:
	facing = p_facing
	is_grounded = grounded
	is_wall_sliding = wall_sliding
	is_dashing = dashing
	is_running = grounded and absf(velocity.x) > 25.0
	idle_time += delta

	if is_running:
		run_cycle += delta * clampf(absf(velocity.x) / 30.0, 7.0, 16.0)
	else:
		run_cycle = lerpf(run_cycle, 0.0, minf(1.0, delta * 8.0))

	visual_scale = visual_scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
	var target_lean := clampf(velocity.x / 430.0, -1.0, 1.0) * 0.16
	if is_dashing:
		target_lean = facing * 0.34
	elif is_wall_sliding:
		target_lean = -facing * 0.12
	lean_angle = lerpf(lean_angle, target_lean, minf(1.0, delta * 16.0))
	spin_angle = lerpf(spin_angle, 0.0, minf(1.0, delta * 12.0))

	if blade_swing_timer > 0.0:
		blade_swing_timer = maxf(0.0, blade_swing_timer - delta)
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta * 4.5)

	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("flash_amount", hurt_flash)

	var bob := absf(sin(run_cycle)) * 4.5 if is_running else sin(idle_time * 3.0) * 1.4
	_pivot.position = Vector2(0, -bob)
	_pivot.rotation = lean_angle + spin_angle
	_pivot.scale = Vector2(visual_scale.x * facing, visual_scale.y)

	if invuln > 0.0 and not dashing:
		modulate.a = 0.45 if int(invuln * 22.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0

	# Spring-chain flowing spirit ribbon scarf in world space
	var anchor := global_position + Vector2(-facing * 12.0, -48.0)
	if _scarf_points[0].distance_to(anchor) > 220.0:
		for i in range(SCARF_COUNT):
			_scarf_points[i] = anchor + Vector2(-facing * i * 7.0, 0.0)
	_scarf_points[0] = anchor
	var wind := Vector2(-facing * (125.0 if not is_dashing else 380.0), sin(idle_time * 5.2) * 32.0 - 16.0)
	for i in range(1, SCARF_COUNT):
		var prev := _scarf_points[i - 1]
		var target := prev + Vector2(-facing * 6.5, 1.8) + wind * 0.022
		var p := _scarf_points[i].lerp(target, minf(1.0, delta * 22.0))
		var dir := p - prev
		var dist := dir.length()
		if dist > 8.5:
			p = prev + dir * (8.5 / dist)
		_scarf_points[i] = p

	var packed := PackedVector2Array(_scarf_points)
	_scarf_line.points = packed
	_scarf_glow.points = packed

	# Orbiting Sein-like Spirit Wisp companion
	var wisp_target := Vector2(-facing * 42.0 + sin(idle_time * 2.2) * 7.0, -74.0 + cos(idle_time * 2.8) * 8.0)
	_wisp_pos = _wisp_pos.lerp(wisp_target, minf(1.0, delta * 7.0))

	_aura_sprite.scale = Vector2.ONE * (1.58 + sin(idle_time * 3.0) * 0.08 + (0.5 if is_dashing else 0.0))
	_light.energy = 1.25 + sin(idle_time * 3.0) * 0.1 + (0.65 if is_dashing else 0.0)

	queue_redraw()


func _draw() -> void:
	# Radiant orbiting Spirit Wisp companion
	draw_circle(_wisp_pos, 15.0, Color(0.48, 0.98, 1.0, 0.34))
	draw_circle(_wisp_pos, 7.0, Color(0.90, 1.0, 1.0, 0.94))
	draw_circle(_wisp_pos, 3.4, Color(1.5, 1.45, 1.25, 1.0))
