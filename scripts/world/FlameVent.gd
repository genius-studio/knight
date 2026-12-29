class_name FlameVent
extends Area2D

enum VentState { IDLE, TELEGRAPH, ERUPT }

var damage: float = 16.0
var jet_height: float = 190.0
var phase_offset: float = 0.0
var _cycle_time: float = 0.0
var _state: VentState = VentState.IDLE
var _damage_cd: float = 0.0
var _inside_player: Player = null
var _inside_enemies: Array[EnemyBase] = []
var _enemy_cds: Dictionary = {}

const IDLE_DUR := 2.20
const TELEGRAPH_DUR := 0.65
const ERUPT_DUR := 0.75
const CYCLE_TOTAL := IDLE_DUR + TELEGRAPH_DUR + ERUPT_DUR


func setup(dmg: float = 16.0, jh: float = 190.0, offset: float = 0.0) -> void:
	damage = dmg
	jet_height = maxf(90.0, jh)
	phase_offset = offset
	_cycle_time = fmod(maxf(0.0, offset), CYCLE_TOTAL)


func _ready() -> void:
	collision_layer = 32
	collision_mask = 12 # 4=Player | 8=Enemy (bidirectional environmental kill!)
	_cycle_time = fmod(maxf(0.0, phase_offset), CYCLE_TOTAL)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28.0, jet_height * 0.88)
	col.shape = shape
	col.position = Vector2(0.0, -jet_height * 0.44)
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_inside_player = body as Player
	elif body is EnemyBase:
		var e := body as EnemyBase
		if not _inside_enemies.has(e):
			_inside_enemies.append(e)


func _on_body_exited(body: Node) -> void:
	if body is Player and _inside_player == body:
		_inside_player = null
	elif body is EnemyBase:
		_inside_enemies.erase(body as EnemyBase)


func is_erupting() -> bool:
	return _state == VentState.ERUPT


func _physics_process(delta: float) -> void:
	var prev_state := _state
	_cycle_time = fmod(_cycle_time + delta, CYCLE_TOTAL)
	if _damage_cd > 0.0:
		_damage_cd = maxf(0.0, _damage_cd - delta)
	var expired_cds: Array[int] = []
	for k in _enemy_cds.keys():
		var nxt := float(_enemy_cds[k]) - delta
		if nxt <= 0.0:
			expired_cds.append(int(k))
		else:
			_enemy_cds[k] = nxt
	for k in expired_cds:
		_enemy_cds.erase(k)
	if _cycle_time < IDLE_DUR:
		_state = VentState.IDLE
	elif _cycle_time < IDLE_DUR + TELEGRAPH_DUR:
		_state = VentState.TELEGRAPH
		if prev_state != VentState.TELEGRAPH:
			AudioManager.play_sfx_at("flame_vent_hiss", global_position, -5.5, 0.08, 1.0)
	else:
		_state = VentState.ERUPT
		if prev_state != VentState.ERUPT:
			AudioManager.play_sfx_at("slam_impact", global_position, -6.5, 0.06, 1.15)
		if _inside_player != null and is_instance_valid(_inside_player) and _damage_cd <= 0.0:
			_damage_cd = 0.55
			var push_dir := 1.0 if _inside_player.global_position.x >= global_position.x else -1.0
			_inside_player.take_damage(damage, Vector2(push_dir * 260.0, -340.0), "flame_vent")
		for i in range(_inside_enemies.size() - 1, -1, -1):
			var e := _inside_enemies[i]
			if e == null or not is_instance_valid(e) or e._dead:
				_inside_enemies.remove_at(i)
			elif not _enemy_cds.has(e.get_instance_id()):
				_enemy_cds[e.get_instance_id()] = 0.55
				var scorch_dmg := 28.0 if e.is_boss() else maxf(38.0, e.max_hp * 0.35)
				var ep_dir := 1.0 if e.global_position.x >= global_position.x else -1.0
				e.take_damage(scorch_dmg, Vector2(ep_dir * 260.0, -420.0), true, { "breaks_shields": true, "hit_power": "heavy" })
				e._spawn_damage_number(scorch_dmg, true, LocaleManager.t("ui.combat.flame_scorch", "SCORCHED!"), Color(1.0, 0.56, 0.18))
	queue_redraw()


func _draw() -> void:
	# Carved obsidian-bronze nozzle
	var nozzle := PackedVector2Array([Vector2(-32, 0), Vector2(32, 0), Vector2(24, -18), Vector2(-24, -18)])
	draw_colored_polygon(nozzle, Color(0.18, 0.14, 0.16, 0.98))
	draw_polyline(nozzle, Color(0.76, 0.50, 0.28, 0.92), 2.0, true)

	if _state == VentState.TELEGRAPH:
		var t := (_cycle_time - IDLE_DUR) / TELEGRAPH_DUR
		draw_rect(Rect2(-20, -24, 40, 8), Color(1.0, 0.56, 0.18, 0.55 + t * 0.42))
		for i in range(4):
			var ex := lerpf(-16.0, 16.0, float(i) / 3.0) + sin(_cycle_time * 18.0 + float(i)) * 4.0
			var ey := -24.0 - fmod(_cycle_time * 90.0 + float(i) * 17.0, 56.0 * (0.4 + t * 0.6))
			draw_circle(Vector2(ex, ey), 3.6, Color(1.0, 0.72, 0.24, 0.85))
		# Thin warning column
		draw_line(Vector2(-18, -18), Vector2(-18, -jet_height * 0.85), Color(1.0, 0.42, 0.16, 0.24 + t * 0.25), 1.6)
		draw_line(Vector2(18, -18), Vector2(18, -jet_height * 0.85), Color(1.0, 0.42, 0.16, 0.24 + t * 0.25), 1.6)
	elif _state == VentState.ERUPT:
		var et := (_cycle_time - IDLE_DUR - TELEGRAPH_DUR) / ERUPT_DUR
		var pulse := 1.0 + sin(_cycle_time * 42.0) * 0.10
		var h := jet_height * (0.88 + 0.12 * sin(et * PI))
		# Outer crimson-orange flame plume
		var outer := PackedVector2Array([
			Vector2(-26.0 * pulse, -14.0), Vector2(26.0 * pulse, -14.0),
			Vector2(19.0 * pulse, -h * 0.62), Vector2(0.0, -h), Vector2(-19.0 * pulse, -h * 0.62),
		])
		draw_colored_polygon(outer, Color(1.0, 0.34, 0.12, 0.86))
		# Mid golden flame body
		var mid := PackedVector2Array([
			Vector2(-17.0 * pulse, -14.0), Vector2(17.0 * pulse, -14.0),
			Vector2(12.0 * pulse, -h * 0.56), Vector2(0.0, -h * 0.86), Vector2(-12.0 * pulse, -h * 0.56),
		])
		draw_colored_polygon(mid, Color(1.0, 0.72, 0.20, 0.92))
		# Hot cream core
		var core := PackedVector2Array([
			Vector2(-8.0, -14.0), Vector2(8.0, -14.0), Vector2(0.0, -h * 0.62),
		])
		draw_colored_polygon(core, Color(1.0, 0.96, 0.74, 0.96))
