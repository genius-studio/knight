class_name SpiritCoinTrail
extends Area2D

enum TrailState { IDLE, ACTIVE, COMPLETED }

var coin_offsets: Array[Vector2] = []
var time_limit: float = 10.0
var motes_per_coin: int = 8
var bonus_motes: int = 40
var state: TrailState = TrailState.IDLE

var _remaining_time: float = 0.0
var _collected_mask: Array[bool] = []
var _ever_collected: Array[bool] = []
var _collected_count: int = 0
var _player_ref: Player = null
var _pulse: float = 0.0
var _light: PointLight2D


func setup(offsets: Array[Vector2], limit_sec: float = 10.0, per_coin: int = 8) -> void:
	coin_offsets = offsets.duplicate()
	time_limit = maxf(4.0, limit_sec)
	motes_per_coin = maxi(1, per_coin)


func _ready() -> void:
	add_to_group("crystals") # Lets melee slashes ring the chime cleanly!
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 52.0
	col.shape = shape
	col.position = Vector2(0.0, -40.0)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(144, 2.0)
	_light.color = Color(1.0, 0.88, 0.42, 1.0)
	_light.energy = 0.85
	_light.texture_scale = 2.0
	_light.position = Vector2(0.0, -44.0)
	add_child(_light)

	body_entered.connect(func(b):
		if state == TrailState.IDLE and b is Player:
			_player_ref = b as Player
			(b as Player).register_interactable(self)
	)
	body_exited.connect(func(b):
		if b is Player:
			(b as Player).unregister_interactable(self)
	)


func get_prompt_text() -> String:
	return "%s  %s" % [
		InputDeviceTracker.get_prompt("interact"),
		LocaleManager.t("ui.prompts.coin_trail", "Ring Chime (Timed Coin Trail)"),
	]


func interact(player: Player) -> void:
	_player_ref = player
	if state == TrailState.IDLE:
		_start_trail()


func take_hit(_dmg: float) -> void:
	if state == TrailState.IDLE:
		_start_trail()


func _start_trail() -> void:
	if coin_offsets.is_empty():
		return
	state = TrailState.ACTIVE
	_remaining_time = time_limit
	_collected_count = 0
	_collected_mask.clear()
	if _ever_collected.size() != coin_offsets.size():
		_ever_collected.clear()
		for _i in range(coin_offsets.size()):
			_ever_collected.append(false)
	for _i in range(coin_offsets.size()):
		_collected_mask.append(false)
	if _player_ref != null and is_instance_valid(_player_ref):
		_player_ref.unregister_interactable(self)
	AudioManager.play_sfx("nail_charge_ready", -2.5, 0.08)
	_spawn_callout(LocaleManager.t("ui.parkour.trail_started", "Collect all motes!"), Color(1.0, 0.90, 0.46))
	queue_redraw()


func _physics_process(delta: float) -> void:
	_pulse += delta * 3.4
	if state == TrailState.ACTIVE:
		_remaining_time -= delta
		if _player_ref == null or not is_instance_valid(_player_ref):
			_player_ref = get_tree().get_first_node_in_group("player") as Player
		if _player_ref != null and is_instance_valid(_player_ref):
			var p_pos := _player_ref.global_position + Vector2(0.0, -34.0)
			for i in range(coin_offsets.size()):
				if _collected_mask[i]:
					continue
				var c_world := global_position + coin_offsets[i]
				if p_pos.distance_to(c_world) <= 50.0:
					_collect_coin(i, c_world)
		if state == TrailState.ACTIVE and _remaining_time <= 0.0:
			_reset_trail()
	if _light != null:
		_light.energy = 0.20 if state == TrailState.COMPLETED else ((1.20 if state == TrailState.ACTIVE else 0.80) + sin(_pulse) * 0.14)
	queue_redraw()


func _collect_coin(idx: int, world_pos: Vector2) -> void:
	_collected_mask[idx] = true
	_collected_count += 1
	if idx >= 0 and idx < _ever_collected.size() and not _ever_collected[idx]:
		_ever_collected[idx] = true
		GameState.add_motes(motes_per_coin)
	const PENTA_SEMITONES: Array[float] = [0.0, 2.0, 4.0, 7.0, 9.0, 12.0, 14.0, 16.0, 19.0, 21.0]
	var semi: float = PENTA_SEMITONES[mini(_collected_count - 1, PENTA_SEMITONES.size() - 1)]
	var ascending_pitch := pow(2.0, semi / 12.0)
	AudioManager.play_sfx("mote_pickup", -1.5, 0.0, ascending_pitch, true)
	_spawn_sparks(world_pos, Color(1.0, 0.92, 0.48))
	if _collected_count >= coin_offsets.size():
		_complete_trail()


func _complete_trail() -> void:
	state = TrailState.COMPLETED
	GameState.add_motes(bonus_motes)
	GameState.add_soul(33.0)
	var scroll_pool: Array[String] = ["brutality", "tactics", "survival", "tempest", "precision", "vitality_surge"]
	var pick := scroll_pool[absi(GameState.run_seed + int(global_position.x)) % scroll_pool.size()]
	GameState.add_scroll(pick)
	AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
	_spawn_callout(LocaleManager.t("ui.parkour.trail_complete", "✦ TRAIL COMPLETE! +40 Motes • +1 Scroll"), Color(0.56, 1.0, 0.78))
	queue_redraw()


func _reset_trail() -> void:
	state = TrailState.IDLE
	_collected_mask.clear()
	_collected_count = 0
	queue_redraw()


func _spawn_sparks(world_pos: Vector2, col: Color) -> void:
	var host := get_parent()
	if host == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 10
	p.lifetime = 0.35
	p.spread = 180.0
	p.gravity = Vector2(0, 120)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 180.0
	p.scale_amount_min = 0.14
	p.scale_amount_max = 0.28
	p.texture = GlowTextureFactory.get_soft_dot(32)
	p.color = col
	p.emitting = true
	host.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(p.queue_free)


func _spawn_callout(msg: String, col: Color) -> void:
	var host := get_parent()
	if host == null:
		return
	var lbl := Label.new()
	lbl.text = msg
	lbl.global_position = global_position + Vector2(-120.0, -108.0)
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.94))
	lbl.add_theme_constant_override("outline_size", 4)
	host.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 1.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.35).set_delay(0.45)
	tw.chain().tween_callback(lbl.queue_free)


func _draw() -> void:
	var base_col := Color(0.42, 0.56, 0.54, 0.60) if state == TrailState.COMPLETED else Color(1.0, 0.88, 0.40, 0.96)
	var stand := PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(5, -42), Vector2(-5, -42)])
	draw_colored_polygon(stand, Color(0.16, 0.22, 0.26, 0.96))
	draw_polyline(stand, base_col, 2.0, true)
	var chime_c := Vector2(0.0, -48.0 + sin(_pulse) * 3.0)
	draw_circle(chime_c, 16.0, Color(base_col.r, base_col.g, base_col.b, 0.24 if state != TrailState.COMPLETED else 0.08))
	draw_colored_polygon(PackedVector2Array([chime_c + Vector2(0, -14), chime_c + Vector2(11, 0), chime_c + Vector2(0, 14), chime_c + Vector2(-11, 0)]), base_col)

	if state == TrailState.ACTIVE:
		# Countdown ring around chime
		var frac := clampf(_remaining_time / maxf(time_limit, 0.1), 0.0, 1.0)
		draw_arc(chime_c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(0.46, 1.0, 0.84, 0.92), 3.0, true)
		# Floating timed coins
		for i in range(coin_offsets.size()):
			if _collected_mask[i]:
				continue
			var cp := coin_offsets[i] + Vector2(0.0, sin(_pulse * 1.4 + float(i) * 0.7) * 5.0)
			var urgency := 0.5 + 0.5 * sin(_pulse * 4.5) if _remaining_time < 3.0 else 1.0
			draw_circle(cp, 17.0, Color(1.0, 0.88, 0.36, 0.26 * urgency))
			draw_circle(cp, 10.5, Color(1.0, 0.90, 0.42, 0.96 * urgency))
			draw_arc(cp, 10.5, 0.0, TAU, 16, Color(1.0, 0.99, 0.86, 0.96 * urgency), 2.0, true)
