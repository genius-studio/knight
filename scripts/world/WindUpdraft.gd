class_name WindUpdraft
extends Area2D

var updraft_width: float = 110.0
var updraft_height: float = 420.0
var lift_force: float = -760.0
var _time: float = 0.0
var _inside_bodies: Array[Player] = []


func setup(w: float = 110.0, h: float = 420.0, force: float = -760.0) -> void:
	updraft_width = maxf(64.0, w)
	updraft_height = maxf(160.0, h)
	lift_force = force


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(updraft_width, updraft_height)
	col.shape = shape
	col.position = Vector2(0.0, -updraft_height * 0.5)
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		var p := body as Player
		if not _inside_bodies.has(p):
			_inside_bodies.append(p)
		p._air_dash_available = true
		var mods := GameState.get_stat_modifiers()
		p._jumps_left = maxi(p._jumps_left, 1 + int(mods.get("extra_jumps", 0)))
		AudioManager.play_sfx_at("dash", global_position, -9.0, 0.08, 0.72)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		_inside_bodies.erase(body as Player)


func _physics_process(delta: float) -> void:
	_time += delta
	for i in range(_inside_bodies.size() - 1, -1, -1):
		var p: Player = _inside_bodies[i]
		if p == null or not is_instance_valid(p):
			_inside_bodies.remove_at(i)
			continue
		if p._is_dashing or p._is_diving:
			continue
		var target_vy: float = -300.0 # gentle buoyant hover so player can fight mid-air
		if Input.is_action_pressed("jump") or Input.is_action_pressed("move_up"):
			target_vy = lift_force # full brisk ascent when holding Jump or Up
		elif p._active_slash_timer > 0.0:
			target_vy = -110.0 # steady combat hang during melee swings inside updraft
		elif Input.is_action_pressed("move_down"):
			target_vy = 200.0 # controlled descent through the wind column
		p.velocity.y = move_toward(p.velocity.y, target_vy, 4800.0 * delta)
		p._jump_cut_active = false
	queue_redraw()


func _draw() -> void:
	var hw := updraft_width * 0.5
	var h := updraft_height
	# Subtle luminous upward breeze column
	var col_rect := Rect2(-hw, -h, updraft_width, h)
	draw_rect(col_rect, Color(0.42, 0.96, 0.88, 0.07))
	draw_line(Vector2(-hw, 0), Vector2(-hw, -h), Color(0.56, 1.0, 0.92, 0.16), 1.5)
	draw_line(Vector2(hw, 0), Vector2(hw, -h), Color(0.56, 1.0, 0.92, 0.16), 1.5)

	# Rising sinusoidal wind ribbons
	for i in range(4):
		var lane_x := lerpf(-hw * 0.72, hw * 0.72, float(i) / 3.0)
		var prog := fmod(_time * (0.72 + float(i) * 0.11) + float(i) * 0.27, 1.0)
		var seg_bot := -prog * h
		var seg_top := seg_bot - 92.0
		var alpha := sin(prog * PI) * 0.55
		var pts := PackedVector2Array()
		for s in range(9):
			var t := float(s) / 8.0
			var yy := lerpf(seg_bot, maxf(-h, seg_top), t)
			var xx := lane_x + sin(_time * 4.5 + yy * 0.03 + float(i) * 1.7) * 9.0
			pts.append(Vector2(xx, yy))
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.76, 1.0, 0.95, alpha), 2.2, true)
	# Floating mist motes
	for m in range(5):
		var mp := fmod(_time * (0.55 + float(m) * 0.09) + float(m) * 0.21, 1.0)
		var mx := sin(float(m) * 2.3 + _time * 1.6) * (hw * 0.68)
		var my := -mp * h
		draw_circle(Vector2(mx, my), 3.0, Color(0.86, 1.0, 0.96, sin(mp * PI) * 0.48))
	# Ground emitter rune base
	draw_rect(Rect2(-hw * 0.85, -8, updraft_width * 0.85, 8), Color(0.24, 0.56, 0.58, 0.78))
	draw_line(Vector2(-hw * 0.75, -8), Vector2(hw * 0.75, -8), Color(0.66, 1.0, 0.94, 0.85), 2.4)
