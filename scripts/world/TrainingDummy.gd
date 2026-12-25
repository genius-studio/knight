class_name TrainingDummy
extends EnemyBase

var _hit_log: Array[Dictionary] = []
var _last_hit: float = 0.0
var _dps_lbl: Label
var _combo_total: float = 0.0
var _reset_timer: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	super._ready()
	enemy_id = "training_dummy"
	enemy_name = "Training Dummy"
	max_hp = 99999.0
	hp = 99999.0
	hit_radius = 44.0
	collision_layer = 8
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 20.0
	shape.height = 68.0
	col.shape = shape
	col.position = Vector2(0, -44)
	add_child(col)

	_dps_lbl = Label.new()
	_dps_lbl.position = Vector2(-110, -138)
	_dps_lbl.custom_minimum_size = Vector2(220, 42)
	_dps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dps_lbl.add_theme_font_size_override("font_size", 14)
	_dps_lbl.add_theme_color_override("font_color", Color(0.86, 0.98, 0.94))
	_dps_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.10, 0.95))
	_dps_lbl.add_theme_constant_override("outline_size", 4)
	_dps_lbl.text = LocaleManager.t("ui.dummy.idle", "DPS: 0")
	add_child(_dps_lbl)


func set_title_hidden(hidden: bool) -> void:
	if _dps_lbl != null:
		_dps_lbl.visible = not hidden


func _knockback_resistance() -> float:
	return 0.0


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, is_crit: bool = false, hit_info: Dictionary = {}) -> void:
	super.take_damage(amount, knockback, is_crit, hit_info)
	hp = max_hp
	_last_hit = amount
	_combo_total += amount
	_reset_timer = 3.5
	_hit_log.append({ "t": Time.get_ticks_msec(), "dmg": amount })
	_hit_tilt = signf(knockback.x if absf(knockback.x) > 1.0 else 1.0) * 0.22


func _physics_process(delta: float) -> void:
	_anim_t += delta
	_process_base_timers(delta)
	hp = max_hp
	velocity = Vector2.ZERO
	var now_ms := Time.get_ticks_msec()
	var kept: Array[Dictionary] = []
	var sum_3s := 0.0
	for rec in _hit_log:
		if now_ms - int(rec["t"]) <= 3000:
			kept.append(rec)
			sum_3s += float(rec["dmg"])
	_hit_log = kept
	if _reset_timer > 0.0:
		_reset_timer -= delta
		if _reset_timer <= 0.0:
			_combo_total = 0.0
	if _dps_lbl != null:
		_dps_lbl.text = LocaleManager.tf("ui.dummy.stats_fmt", [roundi(sum_3s / 3.0), roundi(_last_hit), roundi(_combo_total)], "DPS %d  •  HIT %d\nTOTAL %d")
	queue_redraw()


func _die() -> void:
	hp = max_hp
	_dead = false


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _hit_tilt, _hit_scale)
	# Wooden cross-post training dummy with glowing target rune
	draw_rect(Rect2(-6, -86, 12, 86), Color(0.42, 0.30, 0.20, 0.98))
	draw_rect(Rect2(-34, -64, 68, 12), Color(0.46, 0.32, 0.22, 0.98))
	var sack := PackedVector2Array([Vector2(-20, -76), Vector2(20, -76), Vector2(18, -32), Vector2(-18, -32)])
	draw_colored_polygon(sack, Color(0.66, 0.56, 0.42, 0.96).lerp(Color.WHITE, _flash_timer * 0.8))
	draw_polyline(sack, Color(0.32, 0.96, 0.88, 0.85), 2.0, true)
	draw_circle(Vector2(0, -54), 10.0, Color(0.35, 0.98, 0.88, 0.85))
	draw_circle(Vector2(0, -54), 4.5, Color(1.0, 0.92, 0.48, 0.98))
	draw_circle(Vector2(0, -90), 14.0, Color(0.72, 0.62, 0.46, 0.98))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
