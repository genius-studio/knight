class_name ChallengeChest
extends Area2D

signal challenge_started(chest: ChallengeChest)
signal challenge_won(chest: ChallengeChest)
signal challenge_failed(chest: ChallengeChest)

enum State { IDLE, ACTIVE, CLAIMED, FAILED }

static func get_trial_enemy_types(biome_name: String) -> Array[String]:
	if biome_name == "ashen_spire":
		return ["ember_juggernaut", "ash_gargoyle"]
	if biome_name == "conservatory":
		return ["frost_lancer", "aether_jelly"]
	return ["thorn_sentinel", "gale_harpy"]

var state: State = State.IDLE
var world_root: Node2D = null
var fx_container: Node2D = null
var player_ref: Player = null
var depth: int = 1
var biome: String = "glimmerwood"
var trial_duration: float = 15.0

var _time: float = 0.0
var _remaining_time: float = 0.0
var _remaining_enemies: int = 0
var _spawned_enemies: Array[EnemyBase] = []
var _light: PointLight2D
var _timer_lbl: Label
var _sprite: Sprite2D = null


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 92.0
	col.shape = shape
	col.position = Vector2(0, -34)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.color = Color(1.0, 0.86, 0.38, 1.0)
	_light.energy = 1.45
	_light.texture_scale = 2.6
	_light.position = Vector2(0, -44)
	add_child(_light)

	if FileAccess.file_exists("res://assets/art/prop_chest_vault.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_chest_vault.png", "res://assets/art/prop_chest_vault_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 78.0 / maxf(ts.y, 1.0)
			_sprite.scale = Vector2(s, s)
			_sprite.offset = Vector2(0, -ts.y * 0.47)
			add_child(_sprite)

	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(-60, -110)
	_timer_lbl.size = Vector2(120, 28)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_timer_lbl.add_theme_font_size_override("font_size", 18)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52, 1.0))
	_timer_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 0.92))
	_timer_lbl.add_theme_constant_override("outline_size", 3)
	_timer_lbl.visible = false
	add_child(_timer_lbl)

	body_entered.connect(func(b):
		if state == State.IDLE and b is Player:
			(b as Player).register_interactable(self)
	)
	body_exited.connect(func(b):
		if b is Player:
			(b as Player).unregister_interactable(self)
	)


func _process(delta: float) -> void:
	_time += delta
	if state == State.ACTIVE:
		_remaining_time -= delta
		if _timer_lbl != null:
			_timer_lbl.text = "%.1fs" % maxf(_remaining_time, 0.0)
			var urgent := _remaining_time < 4.5
			_timer_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.42, 0.32, 1.0) if urgent else Color(1.0, 0.92, 0.52, 1.0)
			)
		if _remaining_time <= 0.0:
			_complete_fail()

	if _sprite != null:
		match state:
			State.IDLE:
				_sprite.modulate = Color(1.0, 0.96, 0.88, 1.0)
			State.ACTIVE:
				_sprite.modulate = Color(1.12, 0.86, 0.72, 1.0)
			State.CLAIMED:
				_sprite.modulate = Color(0.75, 0.95, 1.0, 0.85)
			State.FAILED:
				_sprite.modulate = Color(0.45, 0.47, 0.52, 0.70)
	if _light != null:
		match state:
			State.IDLE:
				_light.color = Color(1.0, 0.86, 0.38, 1.0)
				_light.energy = 1.40 + sin(_time * 3.8) * 0.22
			State.ACTIVE:
				_light.color = Color(1.0, 0.56, 0.26, 1.0)
				_light.energy = 1.65 + sin(_time * 8.0) * 0.28
			State.CLAIMED:
				_light.color = Color(0.45, 0.94, 1.0, 1.0)
				_light.energy = 0.72 + sin(_time * 2.2) * 0.10
			State.FAILED:
				_light.color = Color(0.45, 0.48, 0.58, 1.0)
				_light.energy = 0.22
	queue_redraw()


func get_prompt_text() -> String:
	return "%s  %s" % [
		InputDeviceTracker.get_prompt("interact"),
		LocaleManager.t("ui.prompts.challenge_chest", "Trial Chest (15s Ambush → +Scroll & +45 Motes)")
	]


func interact(player: Player) -> void:
	if state != State.IDLE:
		return
	state = State.ACTIVE
	_remaining_time = trial_duration
	player.unregister_interactable(self)
	AudioManager.play_sfx("curse_accept", -2.5, 0.08)

	_spawned_enemies.clear()
	if world_root != null:
		var enemy_types: Array[String] = ChallengeChest.get_trial_enemy_types(biome)
		var offsets: Array[Vector2] = [Vector2(-170.0, 0.0), Vector2(170.0, -60.0)]
		for i in range(enemy_types.size()):
			var e_type := enemy_types[i]
			var cfg := DataLoader.get_enemy(e_type)
			if cfg.is_empty():
				continue
			var enemy: EnemyBase
			match e_type:
				"thorn_sentinel":
					enemy = ThornSentinel.new()
				"vine_hopper":
					enemy = VineHopper.new()
				"spore_wisp":
					enemy = SporeWisp.new()
				"shade_assassin":
					enemy = ShadeAssassin.new()
				"crystal_weaver":
					enemy = CrystalWeaver.new()
				"ember_juggernaut":
					enemy = EmberJuggernaut.new()
				"gale_harpy":
					enemy = GaleHarpy.new()
				"aether_jelly":
					enemy = AetherJelly.new()
				"ash_gargoyle":
					enemy = AshGargoyle.new()
				"thorn_crawler":
					enemy = ThornCrawler.new()
				"frost_lancer":
					enemy = FrostLancer.new()
				"plague_bomber":
					enemy = PlagueBomber.new()
				"rune_sentinel":
					enemy = RuneSentinel.new()
				_:
					continue
			var target_pos := global_position + offsets[i]
			var rw := float(DataLoader.get_room(GameState.current_room_id).get("width", 2400.0))
			target_pos.x = clampf(target_pos.x, 120.0, maxf(2240.0, rw - 160.0))
			enemy.position = target_pos
			enemy.player_ref = player_ref
			enemy.fx_container = fx_container
			enemy.apply_config(cfg, depth)
			# Connect ONLY to trial handler so room exit portal clear logic is never affected
			enemy.enemy_defeated.connect(_on_trial_enemy_defeated)
			world_root.add_child(enemy)
			_spawned_enemies.append(enemy)

	_remaining_enemies = _spawned_enemies.size()
	if _remaining_enemies == 0:
		_complete_win()
		return

	if _timer_lbl != null:
		_timer_lbl.text = "%.1fs" % _remaining_time
		_timer_lbl.visible = true
	challenge_started.emit(self)
	queue_redraw()


func _on_trial_enemy_defeated(_enemy: EnemyBase) -> void:
	if state != State.ACTIVE:
		return
	_remaining_enemies = maxi(0, _remaining_enemies - 1)
	if _remaining_enemies == 0:
		_complete_win()


func _complete_win() -> void:
	state = State.CLAIMED
	if _timer_lbl != null:
		_timer_lbl.visible = false
	GameState.add_motes(45)
	GameState.add_soul(40.0)
	AudioManager.play_sfx("streak_bonus", -0.5, 0.04)
	if fx_container != null:
		var sw := SlashFX.new()
		sw.setup(1.0, "side", 2, true)
		sw.global_position = global_position + Vector2(0, -34)
		fx_container.add_child(sw)
	challenge_won.emit(self)
	queue_redraw()


func _complete_fail() -> void:
	state = State.FAILED
	if _timer_lbl != null:
		_timer_lbl.visible = false
	AudioManager.play_sfx("nail_hit_armor", -3.0, 0.05)
	challenge_failed.emit(self)
	queue_redraw()


func _draw() -> void:
	if _sprite == null:
		var body_col := Color(0.11, 0.17, 0.30, 1.0)
		var trim_col := Color(1.0, 0.84, 0.38, 0.96)
		var seal_col := Color(0.42, 0.92, 1.0, 0.96)
		match state:
			State.ACTIVE:
				body_col = Color(0.24, 0.13, 0.16, 1.0)
				trim_col = Color(1.0, 0.62, 0.28, 0.98)
				seal_col = Color(1.0, 0.86, 0.34, 1.0)
			State.CLAIMED:
				body_col = Color(0.10, 0.22, 0.30, 0.92)
				trim_col = Color(0.56, 0.94, 1.0, 0.88)
				seal_col = Color(0.75, 1.0, 0.92, 0.95)
			State.FAILED:
				body_col = Color(0.12, 0.13, 0.16, 0.78)
				trim_col = Color(0.36, 0.38, 0.44, 0.65)
				seal_col = Color(0.32, 0.32, 0.36, 0.50)

		# Armored coffer body & arched lid
		draw_rect(Rect2(-34, -44, 68, 44), body_col)
		draw_rect(Rect2(-34, -44, 68, 44), trim_col, false, 3.0)
		draw_arc(Vector2(0, -44), 34.0, PI, TAU, 22, body_col, 15.0, true)
		draw_arc(Vector2(0, -44), 34.0, PI, TAU, 22, trim_col, 2.5, true)
		# Central diamond trial seal
		var diamond := PackedVector2Array([
			Vector2(0, -33), Vector2(9, -24), Vector2(0, -15), Vector2(-9, -24)
		])
		draw_colored_polygon(diamond, seal_col)

	match state:
		State.IDLE:
			var hover_y := -58.0 + sin(_time * 3.0) * 4.0
			draw_arc(Vector2(0, hover_y), 15.0, _time * 2.0, _time * 2.0 + PI * 1.45, 22, Color(1.0, 0.88, 0.42, 0.88), 2.5, true)
			draw_circle(Vector2(0, hover_y), 3.8, Color(0.58, 0.96, 1.0, 0.92))
		State.ACTIVE:
			var ratio := clampf(_remaining_time / maxf(trial_duration, 0.01), 0.0, 1.0)
			var arc_col := Color(1.0, 0.42, 0.28, 0.96) if _remaining_time < 4.5 else Color(1.0, 0.84, 0.34, 0.96)
			draw_arc(Vector2(0, -64), 19.0, 0.0, TAU, 28, Color(0.18, 0.14, 0.12, 0.55), 3.5, true)
			draw_arc(Vector2(0, -64), 19.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 28, arc_col, 4.0, true)
			draw_circle(Vector2(0, -64), 5.5 + sin(_time * 10.0) * 1.5, Color(1.0, 0.94, 0.68, 0.95))
		State.CLAIMED:
			draw_arc(Vector2(0, -60), 14.0 + sin(_time * 2.6) * 2.0, 0.0, TAU, 24, Color(0.56, 0.96, 1.0, 0.48), 2.0, true)
