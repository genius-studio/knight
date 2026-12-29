class_name CrystalHazard
extends Area2D

var hazard_width: float = 120.0
var damage: float = 14.0
var _cd: float = 0.0
var _pulse: float = 0.0
var _light: PointLight2D
var _player_inside: Player = null
var _enemies_inside: Array[EnemyBase] = []
var _enemy_cds: Dictionary = {}


func _ready() -> void:
	add_to_group("pogo_hazards") # Allows Hollow Knight style down-pogo bounces!
	collision_layer = 32
	collision_mask = 12 # 4=Player | 8=Enemy (bidirectional environmental kill!)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(hazard_width - 12.0, 32.0)
	col.shape = shape
	col.position = Vector2(0, -16)
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_light = PointLight2D.new()
	_light.texture = GlowTextureFactory.get_radial_glow(160, 2.0)
	_light.color = Color(1.0, 0.24, 0.34, 1.0)
	_light.energy = 0.78
	_light.texture_scale = 1.8
	_light.position = Vector2(0, -20)
	add_child(_light)

	# High-contrast crimson-amber warning crystal spikes (stands out sharply from blue scenery!)
	var tex := GlowTextureFactory.load_tex("res://assets/art/flora_crystal.png")
	if tex != null:
		var count := maxi(2, int(round(hazard_width / 46.0)))
		var step := hazard_width / float(count)
		var ts := tex.get_size()
		for i in range(count):
			var sp := Sprite2D.new()
			sp.texture = tex
			var h_target := 48.0 + float(i % 2) * 14.0
			var sc := h_target / maxf(ts.y, 1.0)
			sp.scale = Vector2(sc * (1.0 if i % 2 == 0 else -1.0), sc)
			sp.offset = Vector2(0.0, -ts.y * 0.45)
			sp.position = Vector2(-hazard_width * 0.5 + (float(i) + 0.5) * step, 2.0)
			sp.modulate = Color(1.0, 0.28, 0.38, 1.0)
			add_child(sp)


func _process(delta: float) -> void:
	_pulse += delta * 4.2
	if _light != null:
		_light.energy = 0.72 + sin(_pulse) * 0.26
	queue_redraw()
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
	if _player_inside != null and is_instance_valid(_player_inside) and _cd <= 0.0:
		_apply_hazard_damage(_player_inside)
	var expired: Array[int] = []
	for k in _enemy_cds.keys():
		var nxt := float(_enemy_cds[k]) - delta
		if nxt <= 0.0:
			expired.append(int(k))
		else:
			_enemy_cds[k] = nxt
	for k in expired:
		_enemy_cds.erase(k)
	for i in range(_enemies_inside.size() - 1, -1, -1):
		var e := _enemies_inside[i]
		if e == null or not is_instance_valid(e) or e._dead:
			_enemies_inside.remove_at(i)
		elif not _enemy_cds.has(e.get_instance_id()):
			_apply_enemy_impale(e)


func _draw() -> void:
	var warn_a := 0.62 + sin(_pulse) * 0.26
	draw_rect(Rect2(-hazard_width * 0.5, -5.0, hazard_width, 6.0), Color(1.0, 0.22, 0.28, warn_a))
	var count := maxi(2, int(round(hazard_width / 46.0)))
	var step := hazard_width / float(count)
	for i in range(count):
		var tx := -hazard_width * 0.5 + (float(i) + 0.5) * step
		var ty := -(44.0 + float(i % 2) * 14.0)
		draw_circle(Vector2(tx, ty), 4.0 + sin(_pulse + float(i)) * 1.2, Color(1.0, 0.68, 0.32, warn_a))


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player_inside = body as Player
		if _cd <= 0.0:
			_apply_hazard_damage(_player_inside)
	elif body is EnemyBase:
		var e := body as EnemyBase
		if not _enemies_inside.has(e):
			_enemies_inside.append(e)
		if not _enemy_cds.has(e.get_instance_id()):
			_apply_enemy_impale(e)


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		_player_inside = null
	elif body is EnemyBase:
		_enemies_inside.erase(body as EnemyBase)


func _apply_enemy_impale(e: EnemyBase) -> void:
	if e == null or not is_instance_valid(e) or e._dead:
		return
	_enemy_cds[e.get_instance_id()] = 0.65
	var impale_dmg := 32.0 if e.is_boss() else maxf(42.0, e.max_hp * 0.45)
	var dx_sign := 1.0 if e.global_position.x >= global_position.x else -1.0
	var kb := Vector2(dx_sign * 260.0, -340.0)
	e.take_damage(impale_dmg, kb, true, { "breaks_shields": true, "hit_power": "heavy" })
	e._spawn_damage_number(impale_dmg, true, LocaleManager.t("ui.combat.spike_impale", "SPIKE IMPALE!"), Color(1.0, 0.36, 0.44))
	AudioManager.play_sfx("hit_crit", -2.5, 0.06)


func _apply_hazard_damage(p: Player) -> void:
	_cd = 0.75
	var dx := p.global_position.x - global_position.x
	var dx_sign := 1.0 if dx >= 0.0 else -1.0
	p.take_damage(damage, Vector2(dx_sign * 260.0, -420.0), "crystal_hazard")
	# Hollow Knight style safe-ledge recovery for wide deep spike pits
	if hazard_width >= 180.0 and not p._dead and p._last_safe_ground_pos != Vector2.ZERO and p.global_position.distance_to(p._last_safe_ground_pos) >= 64.0:
		p.global_position = p._last_safe_ground_pos + Vector2(0.0, -8.0)
		p.velocity = Vector2.ZERO


func take_hit(_dmg: float) -> void:
	# Indestructible crystal spike — rings on pogo bounce!
	AudioManager.play_sfx("nail_hit_armor", -3.5, 0.14)
