class_name OriAtmosphere
extends Node2D

var _world_env: WorldEnvironment
var _parallax_bg: ParallaxBackground
var _fg_bg: ParallaxBackground
var _far_sprite: Sprite2D
var _sky_rect: ColorRect
var _haze_rect: ColorRect
var _mid_root: Node2D
var _fg_root: Node2D
var _rays_root: Node2D
var _mist_rect: ColorRect
var _particles_fireflies: CPUParticles2D
var _particles_spores: CPUParticles2D
var _canvas_mod: CanvasModulate
var _vignette_layer: CanvasLayer
var _vignette_rect: ColorRect
var _shockwave_rect: ColorRect
var _shockwave_mat: ShaderMaterial
var _shockwave_tween: Tween = null
var _particles_petals: CPUParticles2D

var _room_width: float = 2200.0
var _room_height: float = 1080.0


func _ready() -> void:
	_setup_world_environment()
	_setup_canvas_modulate()
	_setup_parallax_layers()
	_setup_ambient_particles()
	_setup_vignette_grade()
	SettingsManager.settings_changed.connect(_apply_graphics_quality)
	_apply_graphics_quality()


func _apply_graphics_quality() -> void:
	var q := SettingsManager.graphics_quality
	var ff_cnt := 38 if q == "high" else (20 if q == "medium" else 10)
	var sp_cnt := 42 if q == "high" else (22 if q == "medium" else 10)
	var pt_cnt := 22 if q == "high" else (12 if q == "medium" else 6)
	if _particles_fireflies != null:
		_particles_fireflies.amount = ff_cnt
	if _particles_spores != null:
		_particles_spores.amount = sp_cnt
	if _particles_petals != null:
		_particles_petals.amount = pt_cnt
	if _shockwave_rect != null:
		_shockwave_rect.visible = (q != "low")


func trigger_shockwave(screen_uv: Vector2 = Vector2(0.5, 0.5), strength: float = 0.85) -> void:
	if _shockwave_mat == null or DisplayServer.get_name() == "headless" or SettingsManager.graphics_quality == "low":
		return
	_shockwave_mat.set_shader_parameter("center", screen_uv)
	_shockwave_mat.set_shader_parameter("radius", 0.02)
	_shockwave_mat.set_shader_parameter("strength", strength)
	if _shockwave_tween != null and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	_shockwave_tween = create_tween().set_parallel(true)
	_shockwave_tween.tween_method(func(v: float): _shockwave_mat.set_shader_parameter("radius", v), 0.02, 0.65, 0.42).set_ease(Tween.EASE_OUT)
	_shockwave_tween.tween_method(func(v: float): _shockwave_mat.set_shader_parameter("strength", v), strength, 0.0, 0.42)


func configure_for_room(room_width: float, room_height: float, room_type: String = "combat", biome: String = "glimmerwood") -> void:
	_room_width = room_width
	_room_height = room_height

	# Select cohesive painterly far vista by room mood & biome
	var vista_path := "res://assets/art/bg_glimmerwood_far.png"
	var mod_col := Color(0.76, 0.84, 0.90, 1.0)
	var mist_col := Color(0.24, 0.86, 0.84, 0.20)
	var mist_acc := Color(0.55, 0.96, 0.84, 0.14)

	if biome == "ashen_spire":
		vista_path = "res://assets/art/bg_ashen_spire_far.png"
		match room_type:
			"relic":
				mod_col = Color(0.84, 0.78, 0.68, 1.0)
				mist_col = Color(0.92, 0.68, 0.30, 0.20)
				mist_acc = Color(1.0, 0.86, 0.48, 0.16)
			"boss":
				mod_col = Color(0.76, 0.68, 0.58, 1.0)
				mist_col = Color(0.88, 0.50, 0.20, 0.24)
				mist_acc = Color(1.0, 0.80, 0.36, 0.20)
			_:
				mod_col = Color(0.80, 0.74, 0.66, 1.0)
				mist_col = Color(0.86, 0.62, 0.26, 0.22)
				mist_acc = Color(1.0, 0.82, 0.44, 0.16)
	elif biome == "conservatory":
		match room_type:
			"relic":
				vista_path = "res://assets/art/bg_conservatory_far.png"
				mod_col = Color(0.84, 0.88, 0.96, 1.0)
				mist_col = Color(0.36, 0.68, 0.98, 0.22)
				mist_acc = Color(0.78, 0.62, 1.0, 0.18)
			"boss":
				vista_path = "res://assets/art/bg_conservatory_far.png"
				mod_col = Color(0.76, 0.82, 0.94, 1.0)
				mist_col = Color(0.36, 0.48, 0.94, 0.24)
				mist_acc = Color(0.62, 0.92, 1.0, 0.20)
			_:
				vista_path = "res://assets/art/bg_conservatory_far.png"
				mod_col = Color(0.82, 0.86, 0.95, 1.0)
				mist_col = Color(0.28, 0.68, 0.98, 0.22)
				mist_acc = Color(0.72, 0.56, 1.0, 0.16)
	else:
		match room_type:
			"hub":
				vista_path = "res://assets/art/bg_glimmerwood_far.png"
				mod_col = Color(0.90, 0.88, 0.86, 1.0)
				mist_col = Color(0.54, 0.72, 0.68, 0.16)
				mist_acc = Color(1.0, 0.84, 0.52, 0.22)
			"sanctuary":
				vista_path = "res://assets/art/bg_glimmerwood_far.png"
				mod_col = Color(0.79, 0.86, 0.90, 1.0)
				mist_col = Color(0.24, 0.86, 0.80, 0.22)
				mist_acc = Color(0.88, 0.96, 0.68, 0.14)
			"relic":
				vista_path = "res://assets/art/bg_shrine_far.png"
				mod_col = Color(0.78, 0.82, 0.90, 1.0)
				mist_col = Color(0.32, 0.78, 0.92, 0.20)
				mist_acc = Color(1.0, 0.86, 0.50, 0.16)
			"boss":
				vista_path = "res://assets/art/bg_boss_far.png"
				mod_col = Color(0.74, 0.72, 0.82, 1.0)
				mist_col = Color(0.62, 0.30, 0.68, 0.22)
				mist_acc = Color(1.0, 0.56, 0.30, 0.16)

	if _canvas_mod != null:
		_canvas_mod.color = mod_col

	var vista_tex := GlowTextureFactory.load_tex(vista_path)
	if _far_sprite != null and vista_tex != null:
		_far_sprite.texture = vista_tex
		var vt_h := maxf(vista_tex.get_size().y, 1.0)
		var v_scale := maxf(1.0, (room_height + 160.0) / vt_h)
		_far_sprite.scale = Vector2(v_scale, v_scale)
		_far_sprite.position = Vector2(-80, -30)
	if _sky_rect != null:
		_sky_rect.size = Vector2(maxf(2200.0, room_width), maxf(1280.0, room_height + 320.0))
	if _haze_rect != null:
		_haze_rect.position = Vector2(-400.0, room_height - 660.0)
		_haze_rect.size = Vector2(2800.0, 760.0)

	_build_midground_trees(room_type, biome, room_height)
	_build_god_rays(room_width, room_height, room_type)
	_build_ground_mist(room_width, room_height, mist_col, mist_acc)
	_build_foreground_bokeh(room_height)

	if _particles_fireflies != null:
		_particles_fireflies.position = Vector2(room_width * 0.5, room_height * 0.45)
		_particles_fireflies.emission_rect_extents = Vector2(room_width * 0.55, room_height * 0.44)
	if _particles_spores != null:
		_particles_spores.position = Vector2(room_width * 0.5, room_height * 0.62)
		_particles_spores.emission_rect_extents = Vector2(room_width * 0.55, room_height * 0.30)
	if _particles_petals != null:
		_particles_petals.position = Vector2(room_width * 0.5, room_height * 0.32)
		_particles_petals.emission_rect_extents = Vector2(room_width * 0.55, room_height * 0.38)


func _setup_world_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.36
	env.glow_strength = 0.78
	env.glow_bloom = 0.10
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.04
	env.set_glow_level(1, 0.2)
	env.set_glow_level(2, 0.65)
	env.set_glow_level(3, 0.85)
	env.set_glow_level(4, 0.55)
	env.set_glow_level(5, 0.25)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	_world_env.environment = env
	add_child(_world_env)


func _setup_canvas_modulate() -> void:
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.color = Color(0.86, 0.92, 0.96, 1.0)
	add_child(_canvas_mod)


func _setup_parallax_layers() -> void:
	_parallax_bg = ParallaxBackground.new()
	_parallax_bg.layer = -10
	add_child(_parallax_bg)

	# Layer 0: Base twilight sky fallback behind vista
	var sky_layer := ParallaxLayer.new()
	sky_layer.motion_scale = Vector2.ZERO
	_sky_rect = ColorRect.new()
	_sky_rect.size = Vector2(2200, 1280)
	_sky_rect.position = Vector2(-140, -100)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/ori_sky.gdshader")
	_sky_rect.material = sky_mat
	sky_layer.add_child(_sky_rect)
	_parallax_bg.add_child(sky_layer)

	# Layer 1: Seamless Painterly Far Vista (Ori-style hero background)
	var far_layer := ParallaxLayer.new()
	far_layer.motion_scale = Vector2(0.08, 0.04)
	far_layer.motion_mirroring = Vector2(2560, 0)
	_far_sprite = Sprite2D.new()
	_far_sprite.centered = false
	_far_sprite.position = Vector2(-80, -30)
	_far_sprite.modulate = Color(0.82, 0.85, 0.90, 0.94)
	var far_tex := GlowTextureFactory.load_tex("res://assets/art/bg_glimmerwood_far.png")
	if far_tex != null:
		_far_sprite.texture = far_tex
	far_layer.add_child(_far_sprite)
	_parallax_bg.add_child(far_layer)

	# Layer 2: Atmospheric Depth Haze Veil separating vista from midground trees
	var haze_layer := ParallaxLayer.new()
	haze_layer.motion_scale = Vector2(0.14, 0.06)
	_haze_rect = ColorRect.new()
	_haze_rect.size = Vector2(2800, 720)
	_haze_rect.position = Vector2(-400, 420)
	var haze_mat := ShaderMaterial.new()
	haze_mat.shader = load("res://shaders/ground_mist.gdshader")
	haze_mat.set_shader_parameter("mist_color", Color(0.14, 0.44, 0.50, 0.28))
	haze_mat.set_shader_parameter("mist_accent", Color(0.32, 0.72, 0.68, 0.18))
	haze_mat.set_shader_parameter("scroll_speed", 0.015)
	_haze_rect.material = haze_mat
	haze_layer.add_child(_haze_rect)
	_parallax_bg.add_child(haze_layer)

	# Layer 3: Midground Painterly Normal-Mapped Ancient Trees
	var mid_layer := ParallaxLayer.new()
	mid_layer.motion_scale = Vector2(0.30, 0.12)
	mid_layer.motion_mirroring = Vector2(1920, 0)
	_mid_root = Node2D.new()
	mid_layer.add_child(_mid_root)
	_parallax_bg.add_child(mid_layer)

	# World-space God Rays holder (behind player/enemies)
	_rays_root = Node2D.new()
	_rays_root.z_index = -3
	add_child(_rays_root)

	# World-space drifting floor-hugging mist ribbon
	_mist_rect = ColorRect.new()
	_mist_rect.z_index = 2
	_mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = load("res://shaders/ground_mist.gdshader")
	_mist_rect.material = mist_mat
	add_child(_mist_rect)

	# Foreground Depth-of-Field Bokeh Parallax Layer (sits IN FRONT of gameplay!)
	_fg_bg = ParallaxBackground.new()
	_fg_bg.layer = 6
	add_child(_fg_bg)
	var fg_layer := ParallaxLayer.new()
	fg_layer.motion_scale = Vector2(1.24, 1.06)
	fg_layer.motion_mirroring = Vector2(2200, 0)
	_fg_root = Node2D.new()
	fg_layer.add_child(_fg_root)
	_fg_bg.add_child(fg_layer)


func _build_midground_trees(room_type: String, biome: String = "glimmerwood", room_height: float = 1080.0) -> void:
	for c in _mid_root.get_children():
		c.queue_free()

	var t1 := GlowTextureFactory.make_lit_texture("res://assets/art/tree_mid_1.png", "res://assets/art/tree_mid_1_n.png")
	var t2 := GlowTextureFactory.make_lit_texture("res://assets/art/tree_mid_2.png", "res://assets/art/tree_mid_2_n.png")
	var lantern := GlowTextureFactory.load_tex("res://assets/art/flora_lantern.png")
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var tree_tint := Color(0.62, 0.72, 0.78, 0.88)
	if biome == "ashen_spire":
		tree_tint = Color(0.56, 0.48, 0.40, 0.90)
	elif room_type == "boss":
		tree_tint = Color(0.58, 0.54, 0.68, 0.90)
	elif room_type == "relic":
		tree_tint = Color(0.64, 0.70, 0.82, 0.88)

	var base_y := maxf(975.0, room_height - 105.0)
	var is_architectural_biome := (biome == "conservatory" or biome == "ashen_spire")
	var specs := [
		[130.0, 0.92, false],
		[1810.0, 0.96, true],
	] if is_architectural_biome else [
		[160.0, 0.96, false],
		[760.0, 1.08, true],
		[1360.0, 0.92, false],
		[1780.0, 1.02, true],
	]
	if is_architectural_biome:
		tree_tint = tree_tint.darkened(0.28)
	for i in range(specs.size()):
		var spec: Array = specs[i]
		var tx: float = spec[0]
		var sc: float = spec[1]
		var flip: bool = spec[2]
		var tex := t1 if (i % 2 == 0) else t2
		if tex != null:
			var sp := Sprite2D.new()
			sp.name = "MidTree_%d" % i
			sp.texture = tex
			var ts := tex.get_size()
			var s := sc * 1.32
			sp.offset = Vector2(0.0, -ts.y * 0.5)
			sp.position = Vector2(tx, base_y) # Sinks deeply below bottom floor so arched roots never float
			sp.scale = Vector2(s * (-1.0 if flip else 1.0), s)
			sp.modulate = tree_tint
			_mid_root.add_child(sp)

		# Hanging glowing lantern blossom pod accent (Glimmerwood forest only so gothic spires stay clean!)
		if not is_architectural_biome and lantern != null and (i % 2 == 0):
			var ls := Sprite2D.new()
			ls.texture = lantern
			ls.position = Vector2(tx + 95.0, 210.0 + float(i) * 28.0)
			ls.scale = Vector2(0.46, 0.46)
			ls.modulate = Color(1.0, 0.98, 0.88, 0.92)
			_mid_root.add_child(ls)

			var g := Sprite2D.new()
			g.texture = GlowTextureFactory.get_soft_dot(48)
			g.position = ls.position + Vector2(0, 40)
			g.scale = Vector2(1.4, 1.4)
			g.modulate = Color(0.58, 1.0, 0.88, 0.55)
			g.material = add_mat
			_mid_root.add_child(g)


func _build_foreground_bokeh(room_height: float = 1080.0) -> void:
	for c in _fg_root.get_children():
		c.queue_free()

	var branch_tex := GlowTextureFactory.load_tex("res://assets/art/fg_silhouette_branch.png")
	var fern_tex := GlowTextureFactory.load_tex("res://assets/art/fg_silhouette_fern.png")

	if branch_tex != null:
		# Top framing blurred dark foliage silhouettes (subtle so HUD stays crystal clear)
		var b1 := Sprite2D.new()
		b1.texture = branch_tex
		b1.position = Vector2(140, -10)
		b1.rotation = 0.65
		b1.scale = Vector2(0.75, 0.75)
		b1.modulate = Color(1.0, 1.0, 1.0, 0.48)
		_fg_root.add_child(b1)

		var b2 := Sprite2D.new()
		b2.texture = branch_tex
		b2.position = Vector2(1980, 10)
		b2.rotation = -0.82
		b2.flip_h = true
		b2.scale = Vector2(0.78, 0.78)
		b2.modulate = Color(1.0, 1.0, 1.0, 0.46)
		_fg_root.add_child(b2)

	if fern_tex != null:
		# Bottom corners gliding softly in foreground parallax
		var positions := [
			[120.0, room_height - 30.0, 0.82, false, -0.2],
			[1080.0, room_height - 5.0, 0.70, true, 0.15],
			[1920.0, room_height - 35.0, 0.88, true, -0.18],
		]
		for fp in positions:
			var f := Sprite2D.new()
			f.texture = fern_tex
			f.position = Vector2(float(fp[0]), float(fp[1]))
			f.scale = Vector2(float(fp[2]), float(fp[2]))
			f.flip_h = bool(fp[3])
			f.rotation = float(fp[4])
			f.modulate = Color(1.0, 1.0, 1.0, 0.72)
			_fg_root.add_child(f)


func _build_god_rays(room_width: float, room_height: float, room_type: String) -> void:
	for c in _rays_root.get_children():
		c.queue_free()

	var shader := load("res://shaders/god_rays.gdshader")
	var ray_col := Color(0.62, 1.0, 0.90, 0.17)
	if room_type == "relic":
		ray_col = Color(1.0, 0.90, 0.56, 0.21)
	elif room_type == "boss":
		ray_col = Color(0.96, 0.54, 0.58, 0.15)

	var count := maxi(5, int(room_width / 420.0))
	for i in range(count):
		var rect := ColorRect.new()
		rect.size = Vector2(270.0 + float(i % 2) * 100.0, room_height * 1.24)
		rect.position = Vector2(140.0 + float(i) * (room_width / float(count)), -120.0)
		rect.rotation = 0.24
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("ray_color", ray_col)
		mat.set_shader_parameter("phase_offset", float(i) * 1.7)
		mat.set_shader_parameter("sway_speed", 0.28 + float(i % 3) * 0.08)
		rect.material = mat
		_rays_root.add_child(rect)


func _build_ground_mist(room_width: float, room_height: float, mist_col: Color, mist_acc: Color) -> void:
	_mist_rect.position = Vector2(0, room_height - 460.0)
	_mist_rect.size = Vector2(room_width, 280.0)
	var mat := _mist_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("mist_color", mist_col)
		mat.set_shader_parameter("mist_accent", mist_acc)


func _setup_ambient_particles() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Warm golden & cyan fireflies
	_particles_fireflies = CPUParticles2D.new()
	_particles_fireflies.amount = 54
	_particles_fireflies.lifetime = 7.0
	_particles_fireflies.preprocess = 4.0
	_particles_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles_fireflies.emission_rect_extents = Vector2(1100, 460)
	_particles_fireflies.position = Vector2(1000, 480)
	_particles_fireflies.direction = Vector2(0.45, -1.0)
	_particles_fireflies.spread = 80.0
	_particles_fireflies.gravity = Vector2(0, -8)
	_particles_fireflies.initial_velocity_min = 10.0
	_particles_fireflies.initial_velocity_max = 32.0
	_particles_fireflies.scale_amount_min = 0.22
	_particles_fireflies.scale_amount_max = 0.56
	_particles_fireflies.texture = GlowTextureFactory.get_soft_dot(32)
	var grad := Gradient.new()
	grad.add_point(0.0, Color(0.55, 1.0, 0.90, 0.0))
	grad.add_point(0.25, Color(1.0, 0.94, 0.56, 0.92))
	grad.add_point(0.7, Color(0.50, 1.0, 0.90, 0.78))
	grad.add_point(1.0, Color(0.45, 0.95, 1.0, 0.0))
	_particles_fireflies.color_ramp = grad
	_particles_fireflies.material = add_mat
	_particles_fireflies.z_index = 5
	add_child(_particles_fireflies)

	# Delicate tiny rising forest pollen/spores
	_particles_spores = CPUParticles2D.new()
	_particles_spores.amount = 42
	_particles_spores.lifetime = 5.5
	_particles_spores.preprocess = 3.0
	_particles_spores.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles_spores.emission_rect_extents = Vector2(1100, 300)
	_particles_spores.position = Vector2(1000, 620)
	_particles_spores.direction = Vector2(0.2, -1.0)
	_particles_spores.spread = 40.0
	_particles_spores.gravity = Vector2(0, -14)
	_particles_spores.initial_velocity_min = 14.0
	_particles_spores.initial_velocity_max = 36.0
	_particles_spores.scale_amount_min = 0.08
	_particles_spores.scale_amount_max = 0.22
	_particles_spores.texture = GlowTextureFactory.get_soft_dot(32)
	var sgrad := Gradient.new()
	sgrad.add_point(0.0, Color(0.6, 1.0, 0.92, 0.0))
	sgrad.add_point(0.3, Color(0.75, 1.0, 0.95, 0.65))
	sgrad.add_point(1.0, Color(0.5, 0.95, 1.0, 0.0))
	_particles_spores.color_ramp = sgrad
	_particles_spores.material = add_mat
	_particles_spores.z_index = 3
	add_child(_particles_spores)

	# Drifting luminous spirit petals (Ori Wellspring Glades magic)
	_particles_petals = CPUParticles2D.new()
	_particles_petals.amount = 22
	_particles_petals.lifetime = 9.0
	_particles_petals.preprocess = 5.0
	_particles_petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles_petals.emission_rect_extents = Vector2(1100, 380)
	_particles_petals.position = Vector2(1000, 320)
	_particles_petals.direction = Vector2(0.85, 0.45)
	_particles_petals.spread = 35.0
	_particles_petals.gravity = Vector2(6, 12)
	_particles_petals.initial_velocity_min = 24.0
	_particles_petals.initial_velocity_max = 58.0
	_particles_petals.scale_amount_min = 0.20
	_particles_petals.scale_amount_max = 0.44
	_particles_petals.texture = GlowTextureFactory.get_soft_dot(32)
	var pgrad := Gradient.new()
	pgrad.add_point(0.0, Color(1.0, 0.96, 0.85, 0.0))
	pgrad.add_point(0.25, Color(0.88, 1.0, 0.96, 0.80))
	pgrad.add_point(0.75, Color(1.0, 0.90, 0.96, 0.65))
	pgrad.add_point(1.0, Color(0.75, 0.95, 1.0, 0.0))
	_particles_petals.color_ramp = pgrad
	_particles_petals.material = add_mat
	_particles_petals.z_index = 5
	add_child(_particles_petals)


func _setup_vignette_grade() -> void:
	_vignette_layer = CanvasLayer.new()
	_vignette_layer.layer = 8
	add_child(_vignette_layer)

	_shockwave_rect = ColorRect.new()
	_shockwave_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shockwave_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shockwave_mat = ShaderMaterial.new()
	_shockwave_mat.shader = load("res://shaders/shockwave.gdshader")
	_shockwave_rect.material = _shockwave_mat
	_vignette_layer.add_child(_shockwave_rect)

	_vignette_rect = ColorRect.new()
	_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/vignette_grade.gdshader")
	_vignette_rect.material = vmat
	_vignette_layer.add_child(_vignette_rect)
