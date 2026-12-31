class_name HubStation
extends Area2D

enum StationKind { BENCH, WARDROBE, KEEPER_NPC, CODEX, EXPEDITION_GATE }

signal bench_rested
signal wardrobe_requested
signal codex_requested
signal npc_spoke(text: String)
signal expedition_requested

@export var station_kind: StationKind = StationKind.BENCH

var _time: float = 0.0
var _light: PointLight2D
var _dialogue_cycle: int = 0
var _has_custom_sprite: bool = false
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	collision_layer = 64
	collision_mask = 4
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 104.0
	col.shape = shape
	col.position = Vector2(0, -56)
	add_child(col)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(192, 2.0)
	match station_kind:
		StationKind.BENCH:
			_light.color = Color(1.0, 0.84, 0.52, 1.0)
			_light.energy = 1.45
			_light.texture_scale = 3.2
			_light.position = Vector2(-72, -96)
		StationKind.WARDROBE:
			_light.color = Color(0.76, 0.94, 1.0, 1.0)
			_light.energy = 1.25
			_light.texture_scale = 2.8
			_light.position = Vector2(0, -96)
		StationKind.KEEPER_NPC:
			_light.color = Color(1.0, 0.86, 0.56, 1.0)
			_light.energy = 1.4
			_light.texture_scale = 3.0
			_light.position = Vector2(34, -92)
		StationKind.CODEX:
			_light.color = Color(0.86, 0.90, 1.0, 1.0)
			_light.energy = 1.25
			_light.texture_scale = 2.8
			_light.position = Vector2(0, -108)
		StationKind.EXPEDITION_GATE:
			_light.color = Color(0.45, 0.98, 0.88, 1.0)
			_light.energy = 1.85
			_light.texture_scale = 4.4
			_light.position = Vector2(0, -112)
	add_child(_light)

	# Auto-load hand-painted sprite replacement when available (zero code edits needed!)
	var stem := "hub_bench"
	var target_h := 118.0
	match station_kind:
		StationKind.WARDROBE:
			stem = "hub_wardrobe"
			target_h = 158.0
		StationKind.KEEPER_NPC:
			stem = "hub_keeper"
			target_h = 148.0
		StationKind.CODEX:
			stem = "hub_codex"
			target_h = 152.0
		StationKind.EXPEDITION_GATE:
			stem = "hub_gate"
			target_h = 216.0
	var tex_path := "res://assets/art/%s.png" % stem
	if not FileAccess.file_exists(tex_path) and station_kind == StationKind.EXPEDITION_GATE:
		tex_path = "res://assets/art/portal_arch.png"
	if FileAccess.file_exists(tex_path):
		var norm_path := tex_path.replace(".png", "_n.png")
		var tex := GlowTextureFactory.make_lit_texture(tex_path, norm_path if FileAccess.file_exists(norm_path) else "")
		if tex != null:
			var sp := Sprite2D.new()
			sp.texture = tex
			var ts := tex.get_size()
			var sc := target_h / maxf(ts.y, 1.0)
			_base_scale = Vector2(sc, sc)
			sp.scale = _base_scale
			sp.offset = Vector2(0, -ts.y * 0.49)
			add_child(sp)
			_sprite = sp
			_has_custom_sprite = true

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	if _light != null:
		match station_kind:
			StationKind.EXPEDITION_GATE:
				_light.energy = 1.75 + sin(_time * 2.2) * 0.22
			StationKind.BENCH:
				_light.energy = 1.38 + sin(_time * 2.8) * 0.12
			StationKind.WARDROBE:
				_light.energy = 1.25 + sin(_time * 2.6) * 0.18
			_:
				_light.energy = 1.25 + sin(_time * 2.0) * 0.12
	if _sprite != null:
		match station_kind:
			StationKind.KEEPER_NPC:
				_sprite.scale = Vector2(_base_scale.x, _base_scale.y * (1.0 + sin(_time * 2.1) * 0.014))
			StationKind.CODEX:
				_sprite.position.y = sin(_time * 1.8) * 3.0
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).register_interactable(self)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).unregister_interactable(self)


func get_prompt_text() -> String:
	var key := "ui.prompts.hub_bench"
	var fallback := "Rest at Bench"
	match station_kind:
		StationKind.BENCH:
			key = "ui.prompts.hub_bench"
			fallback = "Rest at Bench"
		StationKind.WARDROBE:
			key = "ui.prompts.hub_wardrobe"
			fallback = "Wardrobe Mirror"
		StationKind.KEEPER_NPC:
			key = "ui.prompts.hub_keeper"
			fallback = "Speak to Lantern Keeper"
		StationKind.CODEX:
			key = "ui.prompts.hub_codex"
			fallback = "Chronicle Stele"
		StationKind.EXPEDITION_GATE:
			key = "ui.prompts.hub_expedition"
			fallback = "Expedition Gate"
	return "%s  %s" % [InputDeviceTracker.get_prompt("interact"), LocaleManager.t(key, fallback)]


func interact(_player: Player) -> void:
	match station_kind:
		StationKind.BENCH:
			GameState.heal(GameState.max_hp)
			GameState.add_soul(GameState.MAX_SOUL)
			GameState.flasks = GameState.max_flasks
			GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
			AudioManager.play_sfx("heal_flask", -2.5, 0.04)
			bench_rested.emit()
		StationKind.WARDROBE:
			AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
			wardrobe_requested.emit()
		StationKind.CODEX:
			AudioManager.play_sfx("ui_confirm", -3.0, 0.04)
			codex_requested.emit()
		StationKind.KEEPER_NPC:
			AudioManager.play_sfx("ui_move", -3.5, 0.04)
			var line := HubStation.pick_keeper_dialogue(_dialogue_cycle)
			_dialogue_cycle += 1
			npc_spoke.emit(line)
		StationKind.EXPEDITION_GATE:
			AudioManager.play_sfx("ui_confirm", -2.5, 0.04)
			expedition_requested.emit()


static func pick_keeper_dialogue(cycle_idx: int = 0) -> String:
	var pool: Array[String] = []
	if GameState.total_runs == 0:
		pool.append("ui.hub.keeper_welcome")
	else:
		pool.append("ui.hub.keeper_return")
	var has_victory := GameState.special_victories > 0 or GameState.defeated_bosses.has("astral_sovereign") or GameState.defeated_bosses.has("eclipse_sol") or GameState.defeated_bosses.has("eclipse_umbra")
	if has_victory:
		pool.append("ui.hub.keeper_victory")
	if GameState.max_ascension_unlocked > 0:
		pool.append("ui.hub.keeper_ascension")
	var unlocked_pets := 0
	for p_def in GameState.PET_DEFS:
		if GameState.is_pet_unlocked(String(p_def["id"])):
			unlocked_pets += 1
	if unlocked_pets > 0:
		pool.append("ui.hub.keeper_pets")
	pool.append("ui.hub.keeper_gate_hint")
	var chosen_key := pool[absi(cycle_idx) % pool.size()]
	return LocaleManager.t(chosen_key)


func _draw() -> void:
	if _has_custom_sprite:
		return
	match station_kind:
		StationKind.BENCH:
			_draw_bench()
		StationKind.WARDROBE:
			_draw_wardrobe()
		StationKind.KEEPER_NPC:
			_draw_keeper()
		StationKind.CODEX:
			_draw_codex()
		StationKind.EXPEDITION_GATE:
			_draw_expedition_gate()


func _draw_bench() -> void:
	var pulse := sin(_time * 2.8) * 0.08
	# Soft ground contact shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-96, 2), Vector2(68, 2), Vector2(56, -8), Vector2(-84, -8)
	]), Color(0.01, 0.02, 0.04, 0.55))
	# Lantern post to the left of the bench
	draw_line(Vector2(-74, 0), Vector2(-74, -126), Color(0.18, 0.22, 0.26, 1.0), 6.0, true)
	draw_line(Vector2(-74, -124), Vector2(-50, -124), Color(0.22, 0.26, 0.30, 1.0), 4.5, true)
	draw_arc(Vector2(-60, -112), 14.0, PI, TAU * 0.78, 12, Color(0.26, 0.30, 0.34, 1.0), 2.5, true)
	var sway := sin(_time * 1.9) * 2.0
	var lamp := Vector2(-50 + sway, -104)
	draw_line(Vector2(-50, -124), lamp + Vector2(0, -10), Color(0.32, 0.32, 0.30, 0.9), 1.8, true)
	draw_circle(lamp, 24.0, Color(1.0, 0.78, 0.36, 0.16 + pulse * 0.5))
	draw_circle(lamp, 9.5, Color(1.0, 0.88, 0.52, 0.92))
	draw_circle(lamp, 4.5, Color(1.0, 0.98, 0.84, 1.0))
	# Wrought-iron bench legs & backrest scrolls
	draw_line(Vector2(-38, 0), Vector2(-34, -46), Color(0.16, 0.20, 0.25, 1.0), 6.0, true)
	draw_line(Vector2(38, 0), Vector2(34, -46), Color(0.16, 0.20, 0.25, 1.0), 6.0, true)
	draw_arc(Vector2(-40, -24), 10.0, 0.0, PI, 12, Color(0.22, 0.28, 0.32, 1.0), 2.5, true)
	draw_arc(Vector2(40, -24), 10.0, 0.0, PI, 12, Color(0.22, 0.28, 0.32, 1.0), 2.5, true)
	# Warm carved timber slats
	draw_rect(Rect2(-48, -56, 96, 10), Color(0.38, 0.26, 0.19, 1.0))
	draw_rect(Rect2(-46, -54, 92, 3), Color(0.62, 0.45, 0.30, 0.75))
	draw_rect(Rect2(-52, -30, 104, 10), Color(0.34, 0.23, 0.17, 1.0))
	draw_rect(Rect2(-50, -28, 100, 3), Color(0.68, 0.50, 0.32, 0.82))
	# Armrests
	draw_line(Vector2(-48, -32), Vector2(-42, -48), Color(0.20, 0.24, 0.29, 1.0), 4.0, true)
	draw_line(Vector2(48, -32), Vector2(42, -48), Color(0.20, 0.24, 0.29, 1.0), 4.0, true)


func _draw_wardrobe() -> void:
	var shimmer := 0.5 + 0.5 * sin(_time * 2.1)
	# Pedestal base
	draw_colored_polygon(PackedVector2Array([
		Vector2(-46, 0), Vector2(46, 0), Vector2(36, -16), Vector2(-36, -16)
	]), Color(0.18, 0.24, 0.30, 1.0))
	draw_rect(Rect2(-34, -22, 68, 6), Color(0.62, 0.74, 0.84, 0.85))
	# Tall arched mirror frame
	draw_rect(Rect2(-32, -118, 64, 98), Color(0.20, 0.27, 0.34, 1.0))
	draw_circle(Vector2(0, -118), 32.0, Color(0.20, 0.27, 0.34, 1.0))
	# Silver inner rim
	draw_rect(Rect2(-26, -116, 52, 92), Color(0.68, 0.84, 0.94, 0.92))
	draw_circle(Vector2(0, -116), 26.0, Color(0.68, 0.84, 0.94, 0.92))
	# Reflective glass fill
	draw_rect(Rect2(-22, -114, 44, 86), Color(0.14, 0.29, 0.42, 0.96))
	draw_circle(Vector2(0, -114), 22.0, Color(0.14, 0.29, 0.42, 0.96))
	# Soft diagonal glass glints
	var gl_a := 0.22 + shimmer * 0.20
	draw_line(Vector2(-18, -82), Vector2(14, -124), Color(0.84, 0.97, 1.0, gl_a), 5.0, true)
	draw_line(Vector2(-12, -48), Vector2(18, -88), Color(0.76, 0.94, 1.0, gl_a * 0.65), 3.0, true)
	# Crest jewel at top of arch
	draw_circle(Vector2(0, -148), 6.0, Color(0.84, 0.96, 1.0, 0.95))
	draw_circle(Vector2(0, -148), 14.0, Color(0.64, 0.92, 1.0, 0.16 + shimmer * 0.08))


func _draw_keeper() -> void:
	var sway := sin(_time * 1.8) * 3.0
	var bob := sin(_time * 1.8) * 2.2
	# Ground contact shadow
	draw_colored_polygon(PackedVector2Array([
		Vector2(-34, 2), Vector2(36, 2), Vector2(28, -8), Vector2(-28, -8)
	]), Color(0.01, 0.02, 0.04, 0.52))
	# Flowing hooded cloak
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 0), Vector2(28, 0), Vector2(20 + sway * 0.3, -86 + bob),
		Vector2(6 + sway * 0.5, -112 + bob), Vector2(-14 + sway * 0.5, -110 + bob),
		Vector2(-24 + sway * 0.25, -78 + bob)
	]), Color(0.14, 0.20, 0.27, 1.0))
	# Inner shawl highlight
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14 + sway * 0.4, -84 + bob), Vector2(14 + sway * 0.4, -84 + bob),
		Vector2(10 + sway * 0.5, -104 + bob), Vector2(-10 + sway * 0.5, -104 + bob)
	]), Color(0.28, 0.36, 0.44, 0.9))
	# Hood & shadowed face with warm glowing eyes
	draw_circle(Vector2(-3 + sway * 0.6, -118 + bob), 18.0, Color(0.16, 0.22, 0.30, 1.0))
	draw_circle(Vector2(1 + sway * 0.6, -116 + bob), 11.0, Color(0.04, 0.06, 0.10, 0.95))
	draw_circle(Vector2(4 + sway * 0.6, -117 + bob), 2.4, Color(1.0, 0.90, 0.62, 0.95))
	draw_circle(Vector2(-3 + sway * 0.6, -117 + bob), 2.0, Color(1.0, 0.88, 0.56, 0.85))
	# Raised arm holding spirit lantern staff
	draw_line(Vector2(14 + sway * 0.4, -86 + bob), Vector2(34, -102 + bob), Color(0.20, 0.27, 0.34, 1.0), 6.0, true)
	var orb := Vector2(38 + sin(_time * 2.2) * 2.5, -90 + sin(_time * 2.6) * 4.5)
	draw_line(Vector2(34, -102 + bob), orb + Vector2(0, -10), Color(0.45, 0.42, 0.34, 0.9), 1.8, true)
	draw_circle(orb, 24.0, Color(1.0, 0.82, 0.42, 0.18))
	draw_circle(orb, 9.0, Color(1.0, 0.90, 0.56, 0.96))
	draw_circle(orb, 4.5, Color(1.0, 0.98, 0.88, 1.0))


func _draw_codex() -> void:
	var pulse := sin(_time * 2.0) * 0.08
	# Base plinth
	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, 0), Vector2(44, 0), Vector2(34, -18), Vector2(-34, -18)
	]), Color(0.18, 0.22, 0.30, 1.0))
	# Carved chronicle stele
	draw_colored_polygon(PackedVector2Array([
		Vector2(-28, -16), Vector2(28, -16), Vector2(24, -118),
		Vector2(0, -142), Vector2(-24, -118)
	]), Color(0.22, 0.28, 0.38, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-20, -24), Vector2(20, -24), Vector2(17, -112),
		Vector2(0, -130), Vector2(-17, -112)
	]), Color(0.12, 0.18, 0.27, 1.0))
	# Engraved glowing rune lines
	for ry in [-44.0, -60.0, -76.0, -92.0]:
		draw_line(Vector2(-11, ry), Vector2(11, ry), Color(0.74, 0.88, 1.0, 0.55 + pulse), 2.2, true)
	# Floating astral ring above stele
	var ring_c := Vector2(0, -116 + sin(_time * 2.2) * 3.0)
	draw_arc(ring_c, 28.0, _time * 0.9, _time * 0.9 + PI * 1.45, 28, Color(0.84, 0.90, 1.0, 0.72), 2.2, true)
	draw_circle(ring_c, 8.0, Color(0.88, 0.94, 1.0, 0.85))


func _draw_expedition_gate() -> void:
	var swirl := sin(_time * 2.4) * 0.10
	# Wide stepped threshold
	draw_colored_polygon(PackedVector2Array([
		Vector2(-110, 0), Vector2(110, 0), Vector2(94, -16), Vector2(-94, -16)
	]), Color(0.17, 0.22, 0.28, 1.0))
	# Grand carved stone arch pillars (~196px tall)
	draw_rect(Rect2(-84, -148, 28, 134), Color(0.20, 0.26, 0.33, 1.0))
	draw_rect(Rect2(56, -148, 28, 134), Color(0.20, 0.26, 0.33, 1.0))
	draw_arc(Vector2(0, -138), 70.0, PI, TAU, 32, Color(0.22, 0.29, 0.36, 1.0), 28.0, true)
	draw_arc(Vector2(0, -138), 58.0, PI, TAU, 32, Color(0.50, 0.86, 0.82, 0.45), 3.0, true)
	# Luminous swirling portal curtain
	draw_rect(Rect2(-56, -138, 112, 122), Color(0.10, 0.38, 0.44, 0.78))
	draw_circle(Vector2(0, -138), 56.0, Color(0.10, 0.38, 0.44, 0.78))
	draw_rect(Rect2(-42, -132, 84, 110), Color(0.32, 0.88, 0.82, 0.26 + swirl * 0.4))
	draw_circle(Vector2(0, -104), 38.0 + sin(_time * 2.1) * 4.0, Color(0.52, 1.0, 0.90, 0.30 + swirl * 0.5))
	draw_arc(Vector2(0, -104), 44.0, _time * 1.1, _time * 1.1 + PI * 1.3, 28, Color(0.84, 1.0, 0.96, 0.76), 2.5, true)
	draw_arc(Vector2(0, -104), 28.0, -_time * 1.5, -_time * 1.5 + PI * 1.2, 22, Color(1.0, 0.92, 0.62, 0.62), 2.0, true)
	# Twin warm braziers flanking the doorway
	for bx in [-102.0, 102.0]:
		draw_rect(Rect2(bx - 10, -56, 20, 56), Color(0.18, 0.22, 0.27, 1.0))
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 16, -56), Vector2(bx + 16, -56), Vector2(bx + 12, -46), Vector2(bx - 12, -46)
		]), Color(0.28, 0.32, 0.36, 1.0))
		var flame_h := 14.0 + sin(_time * 5.2 + bx) * 2.5
		draw_circle(Vector2(bx, -64), 16.0, Color(1.0, 0.74, 0.30, 0.20))
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 8, -56), Vector2(bx + 8, -56), Vector2(bx, -56 - flame_h)
		]), Color(1.0, 0.84, 0.42, 0.94))
