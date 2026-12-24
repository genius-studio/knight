class_name RewardDoor
extends Area2D

signal reward_door_opened(door: RewardDoor)

var door_type: String = "timed"  # "timed" | "flawless"
var door_id: String = ""
var time_limit_sec: float = 90.0
var streak_req: int = 4
var fx_container: Node2D = null

var _time: float = 0.0
var _light: PointLight2D
var _status_lbl: Label


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 88.0
	col.shape = shape
	col.position = Vector2(0, -44)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.texture_scale = 2.4
	_light.position = Vector2(0, -52)
	add_child(_light)

	_status_lbl = Label.new()
	_status_lbl.position = Vector2(-84, -122)
	_status_lbl.size = Vector2(168, 28)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.11, 0.94))
	_status_lbl.add_theme_constant_override("outline_size", 3)
	add_child(_status_lbl)

	body_entered.connect(func(b):
		if not is_claimed() and b is Player:
			(b as Player).register_interactable(self)
	)
	body_exited.connect(func(b):
		if b is Player:
			(b as Player).unregister_interactable(self)
	)
	_refresh_visuals()


func is_unlocked() -> bool:
	if door_type == "timed":
		return GameState.run_elapsed_sec <= time_limit_sec
	return GameState.best_run_streak >= streak_req


func is_claimed() -> bool:
	return GameState.claimed_reward_doors.has(door_id)


func _fmt_time(sec: float) -> String:
	var s := maxi(0, int(ceil(sec)))
	return "%d:%02d" % [s / 60, s % 60]


func _process(delta: float) -> void:
	_time += delta
	_refresh_visuals()
	queue_redraw()


func _refresh_visuals() -> void:
	var claimed := is_claimed()
	var unlocked := is_unlocked()
	if _light != null:
		if claimed:
			_light.color = Color(0.45, 0.92, 1.0, 1.0)
			_light.energy = 0.55 + sin(_time * 2.0) * 0.08
		elif unlocked:
			_light.color = Color(1.0, 0.88, 0.42, 1.0) if door_type == "timed" else Color(0.46, 0.98, 0.86, 1.0)
			_light.energy = 1.45 + sin(_time * 3.6) * 0.22
		else:
			_light.color = Color(0.76, 0.24, 0.34, 1.0)
			_light.energy = 0.42
	if _status_lbl != null:
		if claimed:
			_status_lbl.visible = false
		else:
			_status_lbl.visible = true
			if door_type == "timed":
				_status_lbl.text = "⏱ %s / %s" % [_fmt_time(GameState.run_elapsed_sec), _fmt_time(time_limit_sec)]
			else:
				_status_lbl.text = "✦ %d / %d" % [GameState.best_run_streak, streak_req]
			_status_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.92, 0.54, 1.0) if unlocked else Color(0.95, 0.52, 0.56, 0.92)
			)


func get_prompt_text() -> String:
	if is_claimed():
		return ""
	if door_type == "timed":
		if is_unlocked():
			return "%s  %s" % [
				InputDeviceTracker.get_prompt("interact"),
				LocaleManager.t("ui.prompts.reward_door_timed_open", "Open Timed Door (+50 Motes & +Scroll)")
			]
		return LocaleManager.tf("ui.prompts.reward_door_timed_locked", [_fmt_time(time_limit_sec)], "Timed Door Locked (Reach Shrine ≤ %s)")
	if is_unlocked():
		return "%s  %s" % [
			InputDeviceTracker.get_prompt("interact"),
			LocaleManager.t("ui.prompts.reward_door_flawless_open", "Open Flawless Door (+50 Motes & +Scroll)")
		]
	return LocaleManager.tf("ui.prompts.reward_door_flawless_locked", [streak_req], "Flawless Door Locked (Reach ×%d Streak)")


func interact(player: Player) -> void:
	if is_claimed():
		return
	if not is_unlocked():
		AudioManager.play_sfx("nail_hit_armor", -4.0, 0.04)
		return
	GameState.claimed_reward_doors[door_id] = true
	player.unregister_interactable(self)
	GameState.add_motes(50)
	GameState.add_soul(35.0)
	AudioManager.play_sfx("streak_bonus", -0.5, 0.04)
	if fx_container != null:
		var sw := SlashFX.new()
		sw.setup(1.0, "side", 2, true)
		sw.global_position = global_position + Vector2(0, -44)
		fx_container.add_child(sw)
	_refresh_visuals()
	reward_door_opened.emit(self)
	queue_redraw()


func _draw() -> void:
	var claimed := is_claimed()
	var unlocked := is_unlocked()
	var frame_col := Color(1.0, 0.86, 0.42, 0.96) if unlocked else Color(0.56, 0.28, 0.36, 0.82)
	if claimed:
		frame_col = Color(0.52, 0.92, 1.0, 0.78)
	elif unlocked and door_type == "flawless":
		frame_col = Color(0.48, 0.98, 0.86, 0.96)

	var fill_col := Color(0.06, 0.14, 0.24, 0.92)
	if claimed:
		fill_col = Color(0.08, 0.24, 0.34, 0.48)
	elif unlocked:
		fill_col = Color(0.12, 0.20, 0.32, 0.90)
	else:
		fill_col = Color(0.14, 0.08, 0.14, 0.92)

	# Ornate archway 64x86
	draw_rect(Rect2(-32, -56, 64, 56), fill_col)
	draw_circle(Vector2(0, -56), 32.0, fill_col)
	draw_line(Vector2(-32, 0), Vector2(-32, -56), frame_col, 4.0)
	draw_line(Vector2(32, 0), Vector2(32, -56), frame_col, 4.0)
	draw_arc(Vector2(0, -56), 32.0, PI, TAU, 24, frame_col, 4.0, true)
	draw_line(Vector2(-38, 0), Vector2(38, 0), frame_col, 3.5)

	if claimed:
		draw_circle(Vector2(0, -44), 14.0 + sin(_time * 2.4) * 2.0, Color(0.52, 0.96, 1.0, 0.28))
	elif unlocked:
		draw_arc(Vector2(0, -44), 15.0, _time * 1.8, _time * 1.8 + PI * 1.4, 20, frame_col, 2.5, true)
		draw_circle(Vector2(0, -44), 5.0, Color(1.0, 0.96, 0.80, 0.95))
	else:
		# Crimson lock seal
		draw_circle(Vector2(0, -44), 11.0, Color(0.86, 0.22, 0.32, 0.88))
		draw_rect(Rect2(-6, -46, 12, 8), Color(0.16, 0.05, 0.08, 0.95))
