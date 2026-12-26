class_name HeroineRig
extends Node2D

const BASE_HEIGHT := 122.0
const POSE_KEYS: Array[String] = [
	"idle", "run_1", "run_2", "run_3", "run_4", "jump", "fall", "slash", "dash", "focus",
	"wall_slide", "hurt", "death", "parry_stance", "up_slash", "down_pogo"
]
const RUN_FRAMES: Array[String] = ["run_1", "run_3", "run_2", "run_4"]
const POSE_HEIGHT_MULT := {
	"idle": 1.00,
	"run_1": 1.00,
	"run_2": 1.00,
	"run_3": 1.00,
	"run_4": 1.00,
	"jump": 1.06,
	"fall": 1.02,
	"slash": 1.00,
	"dash": 0.96,
	"focus": 1.00,
	"wall_slide": 1.00,
	"hurt": 0.98,
	"death": 0.88,
	"parry_stance": 1.02,
	"up_slash": 1.06,
	"down_pogo": 1.04,
}

var facing: float = 1.0
var is_running: bool = false
var is_grounded: bool = true
var is_wall_sliding: bool = false
var is_dashing: bool = false
var is_shade_dashing: bool = false
var is_focusing: bool = false
var nail_art_charged: bool = false
var shade_cloak_ready: bool = true
var hurt_flash: float = 0.0
var parry_flash_timer: float = 0.0
var is_dead: bool = false
var run_cycle: float = 0.0
var idle_time: float = 0.0
var visual_scale: Vector2 = Vector2.ONE
var _scale_vel: Vector2 = Vector2.ZERO
var _punch_offset: Vector2 = Vector2.ZERO
var _prev_facing: float = 1.0
var _jiggle_ms_end: int = 0
var _jiggle_frames: int = 0
var _jiggle_amp: float = 0.0
var _jiggle_dir: Vector2 = Vector2.RIGHT
var lean_angle: float = 0.0
var _wing_lift_timer: float = 0.0
var _wing_lift_is_triple: bool = false
var _swap_flash_timer: float = 0.0
var _swap_flash_color: Color = Color.WHITE
var blade_swing_timer: float = 0.0
var blade_swing_dir: int = 0
var _swing_is_heavy: bool = false

var _pivot: Node2D
var _body_sp: Sprite2D
var _accessories: HeroineAccessories
var _living_mat: ShaderMaterial
var _pose_lit: Dictionary = {}
var _pose_diffuse: Dictionary = {}
var _skin_pose_lit: Dictionary = {}
var _skin_pose_diffuse: Dictionary = {}
var _active_pose: String = "idle"
var _weapon_rim_color: Color = Color(0.55, 0.96, 1.0, 1.0)
var _skin_tint: Color = Color.WHITE
var _skin_rim: Color = Color(0.55, 0.96, 1.0, 1.0)
var _skin_aura: Color = Color(0.45, 0.96, 1.0, 0.13)

var _hair_strands: Array = []
var _aura_sprite: Sprite2D
var _light: PointLight2D
var _wisp_pos: Vector2 = Vector2(-42, -78)


func _ready() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_living_mat = ShaderMaterial.new()
	_living_mat.shader = load("res://shaders/sprite_living.gdshader")
	_living_mat.set_shader_parameter("rim_color", _weapon_rim_color)
	_living_mat.set_shader_parameter("rim_strength", 0.34)
	_living_mat.set_shader_parameter("emissive_boost", 0.96)

	# Subtle 4-strand spring-chain silver hair & cyan ribbon accent trails behind painted sprite
	var strand_defs := [
		{ "off": Vector2(-10, -84), "w": 4.2, "col": Color(0.95, 0.98, 1.0, 0.32), "end": Color(0.62, 0.86, 0.98, 0.0), "len": 10 },
		{ "off": Vector2(-14, -76), "w": 3.4, "col": Color(0.84, 0.94, 1.0, 0.26), "end": Color(0.48, 0.80, 0.96, 0.0), "len": 9 },
		{ "off": Vector2(-12, -50), "w": 3.2, "col": Color(0.38, 0.92, 0.95, 0.24), "end": Color(0.18, 0.76, 0.90, 0.0), "len": 9 },
		{ "off": Vector2(-16, -45), "w": 2.6, "col": Color(0.70, 0.98, 1.0, 0.20), "end": Color(0.28, 0.88, 0.95, 0.0), "len": 8 },
	]
	for sd in strand_defs:
		var line := Line2D.new()
		line.width = float(sd["w"])
		line.top_level = true
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		var g := Gradient.new()
		g.set_color(0, sd["col"] as Color)
		g.set_color(1, sd["end"] as Color)
		line.gradient = g
		var wc := Curve.new()
		wc.add_point(Vector2(0.0, 1.0))
		wc.add_point(Vector2(1.0, 0.12))
		line.width_curve = wc
		line.z_index = -1
		add_child(line)
		var pts: Array[Vector2] = []
		for _i in range(int(sd["len"])):
			pts.append(Vector2.ZERO)
		_hair_strands.append({ "line": line, "pts": pts, "off": sd["off"] as Vector2, "count": int(sd["len"]) })

	# Soft dark contrast halo so heroine silhouette reads sharply against bright waterfalls & god rays
	var contrast_sp := Sprite2D.new()
	contrast_sp.texture = GlowTextureFactory.get_radial_glow(128, 2.0)
	contrast_sp.modulate = Color(0.02, 0.06, 0.13, 0.36)
	contrast_sp.scale = Vector2(1.65, 2.15)
	contrast_sp.position = Vector2(0, -52)
	contrast_sp.z_index = -2
	add_child(contrast_sp)

	# Soft radiant spirit aura
	_aura_sprite = Sprite2D.new()
	_aura_sprite.texture = GlowTextureFactory.get_radial_glow(128, 2.2)
	_aura_sprite.modulate = Color(0.45, 0.96, 1.0, 0.13)
	_aura_sprite.scale = Vector2(1.50, 1.50)
	_aura_sprite.position = Vector2(0, -48)
	_aura_sprite.material = add_mat
	add_child(_aura_sprite)

	_pivot = Node2D.new()
	add_child(_pivot)

	# Preload all 8 hand-painted heroine poses + Sobel normal maps
	for k in POSE_KEYS:
		var diff_path := "res://assets/art/heroine/heroine_%s.png" % k
		var norm_path := "res://assets/art/heroine/heroine_%s_n.png" % k
		var diff_tex := GlowTextureFactory.load_tex(diff_path)
		var lit_tex := GlowTextureFactory.make_lit_texture(diff_path, norm_path)
		if diff_tex != null:
			_pose_diffuse[k] = diff_tex
		if lit_tex != null:
			_pose_lit[k] = lit_tex

	_body_sp = Sprite2D.new()
	_body_sp.material = _living_mat
	_pivot.add_child(_body_sp)
	_accessories = HeroineAccessories.new()
	_pivot.add_child(_accessories)
	_apply_pose("idle")

	set_weapon_data(GameState.get_active_weapon())
	apply_skin(GameState.active_skin_id)
	GameState.skin_changed.connect(apply_skin)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	_light.color = Color(0.55, 0.95, 1.0, 1.0)
	_light.energy = 0.85
	_light.texture_scale = 2.6
	_light.position = Vector2(0, -52)
	add_child(_light)


func _apply_pose(pose_key: String) -> void:
	if _body_sp == null:
		return
	var tex: Texture2D = _skin_pose_lit.get(pose_key, _pose_lit.get(pose_key, null))
	if tex == null:
		tex = _skin_pose_lit.get("idle", _pose_lit.get("idle", null))
		pose_key = "idle"
	if tex == null:
		return
	_active_pose = pose_key
	_body_sp.texture = tex
	var diff_tex: Texture2D = _skin_pose_diffuse.get(pose_key, _pose_diffuse.get(pose_key, tex))
	var h := maxf(diff_tex.get_size().y, 1.0)
	var mult := float(POSE_HEIGHT_MULT.get(pose_key, 1.0))
	var s := (BASE_HEIGHT * mult) / h
	_body_sp.scale = Vector2(s, s)
	_body_sp.offset = Vector2(0.0, -h * 0.485)


func apply_skin(skin_id: String) -> void:
	var d := GameState.get_skin_def(skin_id)
	_skin_tint = Color(String(d.get("tint", "#ffffff")))
	_skin_rim = Color(String(d.get("rim", "#8cf5ff")))
	var ac := Color(String(d.get("aura", "#72f5ff")))
	_skin_aura = Color(ac.r, ac.g, ac.b, 0.13)
	_skin_pose_lit.clear()
	_skin_pose_diffuse.clear()
	if skin_id != "moonlit_silver":
		for k in POSE_KEYS:
			var dp := "res://assets/art/heroine/%s/heroine_%s.png" % [skin_id, k]
			var np := "res://assets/art/heroine/%s/heroine_%s_n.png" % [skin_id, k]
			if ResourceLoader.exists(dp):
				var dt := GlowTextureFactory.load_tex(dp)
				var lt := GlowTextureFactory.make_lit_texture(dp, np)
				if dt != null:
					_skin_pose_diffuse[k] = dt
				if lt != null:
					_skin_pose_lit[k] = lt
	if _body_sp != null:
		_body_sp.modulate = Color.WHITE if not _skin_pose_lit.is_empty() else _skin_tint
		_apply_pose(_active_pose)


func set_weapon_data(w: Dictionary) -> void:
	var id := String(w.get("id", "luminous_nail"))
	if id == "crescent_twins":
		_weapon_rim_color = Color(0.76, 0.62, 1.0, 1.0)
	elif id == "moonlight_blade":
		_weapon_rim_color = Color(0.88, 0.95, 1.0, 1.0)
	elif id == "thorn_halberd":
		_weapon_rim_color = Color(0.48, 0.98, 0.72, 1.0)
	elif id == "sylph_whip":
		_weapon_rim_color = Color(1.0, 0.48, 0.76, 1.0)
	elif id == "starfall_lantern":
		_weapon_rim_color = Color(0.68, 0.80, 1.0, 1.0)
	else:
		_weapon_rim_color = _skin_rim


func get_sprite_texture() -> Texture2D:
	return _pose_diffuse.get(_active_pose, null)


func trigger_jump_squash() -> void:
	visual_scale = Vector2(0.94, 1.06)
	_scale_vel = Vector2(-0.4, 0.6)


func trigger_land_squash(impact_ratio: float = 0.6) -> void:
	var t := clampf(impact_ratio, 0.25, 1.0)
	visual_scale = Vector2(lerpf(1.03, 1.08, t), lerpf(0.97, 0.92, t))
	_scale_vel = Vector2(0.5, -0.6) * t


func trigger_monarch_wings(is_triple: bool = false) -> void:
	_wing_lift_timer = 0.16
	_wing_lift_is_triple = is_triple
	visual_scale = Vector2(0.94, 1.06)
	_scale_vel = Vector2(-0.4, 0.7)


func trigger_weapon_swap(col: Color) -> void:
	_swap_flash_timer = 0.34
	_swap_flash_color = col
	visual_scale = Vector2(1.09, 0.92)
	_scale_vel = Vector2(0.8, -0.6)


func trigger_swing(dir_idx: int, is_heavy: bool = false) -> void:
	blade_swing_timer = 0.25 if is_heavy else 0.22
	blade_swing_dir = dir_idx
	_swing_is_heavy = is_heavy
	if dir_idx == 3:
		_punch_offset = Vector2(0.0, -9.0 if is_heavy else -6.0)
		visual_scale = Vector2(0.95, 1.06)
		_scale_vel = Vector2(-0.3, 0.5)
	elif dir_idx == 4:
		_punch_offset = Vector2(0.0, 9.0 if is_heavy else 6.0)
		visual_scale = Vector2(1.05, 0.95)
		_scale_vel = Vector2(0.4, -0.5)
	else:
		_punch_offset = Vector2(facing * (12.0 if is_heavy else 7.0), 0.0)
		visual_scale = Vector2(1.05, 0.96)
		_scale_vel = Vector2(0.5, -0.4)


func trigger_parry() -> void:
	parry_flash_timer = 0.24
	visual_scale = Vector2(1.06, 0.96)
	_scale_vel = Vector2(0.5, -0.4)


func trigger_hurt(kb: Vector2, is_heavy: bool) -> void:
	hurt_flash = 1.0
	_jiggle_ms_end = Time.get_ticks_msec() + (115 if is_heavy else 65)
	_jiggle_frames = 7 if is_heavy else 4
	_jiggle_amp = 6.0 if is_heavy else 3.2
	_jiggle_dir = kb.normalized() if kb.length_squared() > 0.01 else Vector2(-facing, 0.0)
	_punch_offset = _jiggle_dir * (10.0 if is_heavy else 5.0)
	visual_scale = Vector2(0.92, 1.08) if is_heavy else Vector2(0.95, 1.05)
	_scale_vel = Vector2(-0.6, 0.8) if is_heavy else Vector2(-0.4, 0.5)


func update_visuals(delta: float, velocity: Vector2, p_facing: float, grounded: bool, wall_sliding: bool, dashing: bool, invuln: float) -> void:
	if p_facing != _prev_facing and absf(p_facing) > 0.5:
		_prev_facing = p_facing
		# Subtle crisp turnaround squeeze instead of a rubbery squish
		visual_scale = Vector2(0.90, 1.03)
		_scale_vel = Vector2(1.6, -0.3)
	facing = p_facing
	is_grounded = grounded
	is_wall_sliding = wall_sliding
	is_dashing = dashing
	is_running = grounded and absf(velocity.x) > 35.0
	idle_time += delta

	if is_running:
		run_cycle += delta * clampf(absf(velocity.x) / 38.0, 7.2, 14.5)
	else:
		run_cycle = lerpf(run_cycle, 0.0, minf(1.0, delta * 9.0))

	# Clean solid sprite motion (minimal dash lean only, zero jelly stretching while running/jumping)
	var target_scale := Vector2(1.06, 0.94) if is_dashing else Vector2.ONE
	var spring_dt := minf(delta, 0.05)
	var force := (target_scale - visual_scale) * 260.0 - _scale_vel * 18.0
	_scale_vel += force * spring_dt
	visual_scale += _scale_vel * spring_dt
	visual_scale = visual_scale.clamp(Vector2(0.88, 0.90), Vector2(1.12, 1.10))
	_punch_offset = _punch_offset.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))

	var target_lean := clampf(velocity.x / 445.0, -1.0, 1.0) * 0.11
	if is_dashing:
		target_lean = facing * 0.18
	elif is_wall_sliding:
		target_lean = -facing * 0.14
	elif blade_swing_timer > 0.0:
		if blade_swing_dir == 3:
			target_lean = -0.18 * facing # Up-slash pitch
		elif blade_swing_dir == 4:
			target_lean = 0.18 * facing # Down-pogo pitch
		elif blade_swing_dir == 1:
			target_lean = -0.06 * facing # Subtle upward back-swing contrast
		elif blade_swing_dir == 2 or _swing_is_heavy:
			target_lean = 0.20 * facing # Heavy combo finisher drive
		else:
			target_lean = 0.13 * facing
	if hurt_flash > 0.0:
		target_lean = -facing * 0.26 * hurt_flash
	lean_angle = lerpf(lean_angle, target_lean, minf(1.0, delta * 18.0))
	if _wing_lift_timer > 0.0:
		_wing_lift_timer = maxf(0.0, _wing_lift_timer - delta)

	if blade_swing_timer > 0.0:
		blade_swing_timer = maxf(0.0, blade_swing_timer - delta)
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta * 4.5)
	if parry_flash_timer > 0.0:
		parry_flash_timer = maxf(0.0, parry_flash_timer - delta)
	if _swap_flash_timer > 0.0:
		_swap_flash_timer = maxf(0.0, _swap_flash_timer - delta)

	# State priority -> hand-painted pose selection
	var target_pose := "idle"
	if is_dead:
		target_pose = "death"
	elif hurt_flash > 0.35:
		target_pose = "hurt"
	elif parry_flash_timer > 0.0:
		target_pose = "parry_stance"
	elif is_dashing:
		target_pose = "dash"
	elif blade_swing_timer > 0.0:
		if blade_swing_dir == 3:
			target_pose = "up_slash"
		elif blade_swing_dir == 4:
			target_pose = "down_pogo"
		else:
			target_pose = "slash"
	elif is_wall_sliding:
		target_pose = "wall_slide"
	elif is_focusing:
		target_pose = "focus"
	elif not grounded:
		target_pose = "jump" if velocity.y < 35.0 else "fall"
	elif is_running:
		var run_idx := int(floor(run_cycle * 0.85)) % RUN_FRAMES.size()
		if run_idx < 0:
			run_idx += RUN_FRAMES.size()
		target_pose = RUN_FRAMES[run_idx]

	if target_pose != _active_pose:
		_apply_pose(target_pose)

	var bob := sin(run_cycle * 2.0) * 1.8 if is_running else (sin(idle_time * 3.0) * 1.5 + (4.0 if is_focusing else 0.0))
	var wing_lift := (-sin((_wing_lift_timer / 0.16) * PI) * 5.5) if _wing_lift_timer > 0.0 else 0.0
	var jiggle := Vector2.ZERO
	var now_ms := Time.get_ticks_msec()
	if _jiggle_frames > 0 or now_ms < _jiggle_ms_end:
		var phase := float(_jiggle_frames) * 1.85 if _jiggle_frames > 0 else float(now_ms) * 0.14
		if _jiggle_frames > 0:
			_jiggle_frames -= 1
		var perp := Vector2(-_jiggle_dir.y, _jiggle_dir.x)
		jiggle = _jiggle_dir * (sin(phase) * _jiggle_amp) + perp * (cos(phase * 1.7) * _jiggle_amp * 0.35)
	_pivot.position = Vector2(0, -bob + wing_lift) + _punch_offset + jiggle
	_pivot.rotation = lean_angle
	_pivot.scale = Vector2(visual_scale.x * facing, visual_scale.y)

	if _living_mat != null:
		_living_mat.set_shader_parameter("flash_amount", maxf(hurt_flash, _swap_flash_timer * 1.4))
		var rim := _swap_flash_color if _swap_flash_timer > 0.0 else (Color(1.0, 0.90, 0.45, 1.0) if nail_art_charged else (Color(0.56, 0.40, 1.0, 1.0) if is_shade_dashing else _weapon_rim_color))
		_living_mat.set_shader_parameter("rim_color", rim)
		_living_mat.set_shader_parameter("rim_strength", 1.15 if _swap_flash_timer > 0.0 else (0.72 if nail_art_charged else (0.55 if is_shade_dashing else 0.34)))

	if invuln > 0.0 and not dashing:
		modulate.a = 0.48 if int(invuln * 22.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0

	# Update subtle 4-strand spring-chain accent trails behind painted hair & ribbons
	for st in _hair_strands:
		var off: Vector2 = st["off"]
		var anchor := global_position + Vector2(off.x * facing, off.y - bob)
		var pts: Array[Vector2] = st["pts"]
		var cnt: int = int(st["count"])
		if pts[0].distance_to(anchor) > 220.0:
			for i in range(cnt):
				pts[i] = anchor + Vector2(-facing * i * 6.5, 0.0)
		pts[0] = anchor
		var wind := Vector2(-facing * (95.0 if not is_dashing else 380.0), sin(idle_time * 4.5 + off.y) * 24.0 - 8.0)
		for i in range(1, cnt):
			var prev := pts[i - 1]
			var target := prev + Vector2(-facing * 5.6, 1.8) + wind * 0.020
			var p := pts[i].lerp(target, minf(1.0, delta * 22.0))
			var dir := p - prev
			var dist := dir.length()
			if dist > 7.6:
				p = prev + dir * (7.6 / dist)
			pts[i] = p
		(st["line"] as Line2D).points = PackedVector2Array(pts)

	# Orbiting Sein-like spirit wisp companion
	var wisp_target := Vector2(-facing * 50.0 + sin(idle_time * 2.3) * 8.0, -96.0 + cos(idle_time * 2.9) * 8.0)
	_wisp_pos = _wisp_pos.lerp(wisp_target, minf(1.0, delta * 7.0))

	_aura_sprite.scale = Vector2.ONE * (1.46 + sin(idle_time * 3.0) * 0.06 + (0.30 if is_dashing or is_focusing or _wing_lift_timer > 0.0 else 0.0))
	var base_aura := Color(_skin_aura.r, _skin_aura.g, _skin_aura.b, 0.13)
	var wing_aura := Color(1.0, 0.94, 0.72, 0.28) if _wing_lift_is_triple else Color(0.88, 0.97, 1.0, 0.28)
	_aura_sprite.modulate = wing_aura if _wing_lift_timer > 0.0 else (Color(1.0, 0.90, 0.45, 0.25) if nail_art_charged else (Color(0.55, 1.0, 0.85, 0.24) if is_focusing else base_aura))
	_light.energy = 0.86 + sin(idle_time * 3.0) * 0.07 + (0.40 if is_dashing or nail_art_charged else 0.0)

	queue_redraw()


func _draw() -> void:
	# Soft luminous Spirit Wisp companion
	var wtex := GlowTextureFactory.get_soft_dot(48)
	draw_texture_rect(wtex, Rect2(_wisp_pos.x - 20, _wisp_pos.y - 20, 40, 40), false, Color(0.48, 0.98, 1.0, 0.56))
	draw_arc(_wisp_pos, 13.0, idle_time * 2.2, idle_time * 2.2 + PI * 1.15, 18, Color(1.0, 0.94, 0.62, 0.24), 1.4, true)

	# Shade Cloak ready orbiting motes
	if shade_cloak_ready:
		for i in range(2):
			var a := idle_time * 3.2 + float(i) * PI
			var mp := Vector2(cos(a) * 32.0, -52.0 + sin(a) * 14.0)
			draw_circle(mp, 5.0, Color(0.52, 0.38, 1.0, 0.42))
			draw_circle(mp, 2.4, Color(0.82, 0.98, 1.0, 0.88))

	# Nail Art charged golden ring aura
	if nail_art_charged:
		var r := 48.0 + sin(idle_time * 12.0) * 4.0
		draw_arc(Vector2(0, -52), r, idle_time * 4.0, idle_time * 4.0 + PI * 1.5, 28, Color(1.0, 0.92, 0.45, 0.90), 3.0, true)

	# Focus heal channeling ring
	if is_focusing:
		var fr := 58.0 - fmod(idle_time * 68.0, 38.0)
		draw_arc(Vector2(0, -52), fr, 0.0, TAU, 32, Color(0.75, 1.0, 0.94, 0.84), 2.8, true)
