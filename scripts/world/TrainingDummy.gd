class_name TrainingDummy
extends EnemyBase

var _hit_log: Array[Dictionary] = []
var _last_hit: float = 0.0
var _dps_lbl: Label
var _combo_total: float = 0.0
var _reset_timer: float = 0.0
var _anim_t: float = 0.0
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null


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

	if FileAccess.file_exists("res://assets/art/prop_training_dummy.png"):
		var tex := GlowTextureFactory.make_lit_texture("res://assets/art/prop_training_dummy.png", "res://assets/art/prop_training_dummy_n.png")
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.texture = tex
			var ts := tex.get_size()
			var s := 122.0 / maxf(ts.y, 1.0)
			_base_scale = Vector2(s, s)
			_sprite.scale = _base_scale
			_sprite.offset = Vector2(0, -ts.y * 0.49)
			_mat = ShaderMaterial.new()
			_mat.shader = load("res://shaders/sprite_living.gdshader")
			_mat.set_shader_parameter("rim_color", Color(0.55, 0.92, 0.86, 1.0))
			_mat.set_shader_parameter("rim_strength", 0.35)
			_sprite.material = _mat
			add_child(_sprite)

	_dps_lbl = Label.new()
	_dps_lbl.position = Vector2(-110, -148)
	_dps_lbl.custom_minimum_size = Vector2(220, 42)
	_dps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dps_lbl.visible = false
	_dps_lbl.add_theme_font_size_override("font_size", 15)
	_dps_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.80))
	_dps_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.06, 0.95))
	_dps_lbl.add_theme_constant_override("outline_size", 4)
	_dps_lbl.text = LocaleManager.t("ui.dummy.idle", "DPS: 0")
	add_child(_dps_lbl)


func set_title_hidden(hidden: bool) -> void:
	if _dps_lbl != null:
		_dps_lbl.visible = (not hidden) and _reset_timer > 0.0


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
		_dps_lbl.visible = _reset_timer > 0.0
		if _dps_lbl.visible:
			_dps_lbl.text = LocaleManager.tf("ui.dummy.stats_fmt", [roundi(sum_3s / 3.0), roundi(_last_hit), roundi(_combo_total)], "DPS %d  •  HIT %d\nTOTAL %d")
	if _sprite != null:
		apply_hit_visuals(_sprite, _base_scale)
		if _mat != null:
			_mat.set_shader_parameter("flash_amount", _flash_timer)
	queue_redraw()


func _die() -> void:
	hp = max_hp
	_dead = false


func _draw() -> void:
	if _sprite != null:
		return
	draw_set_transform(Vector2.ZERO, _hit_tilt, _hit_scale)
	# Weathered timber & muted burlap training dummy that blends into Sanctuary foliage
	draw_rect(Rect2(-6, -86, 12, 86), Color(0.28, 0.21, 0.15, 0.98))
	draw_rect(Rect2(-34, -64, 68, 11), Color(0.32, 0.24, 0.17, 0.98))
	var sack := PackedVector2Array([Vector2(-20, -76), Vector2(20, -76), Vector2(17, -32), Vector2(-17, -32)])
	draw_colored_polygon(sack, Color(0.46, 0.39, 0.30, 0.96).lerp(Color.WHITE, _flash_timer * 0.72))
	draw_polyline(sack, Color(0.22, 0.17, 0.13, 0.90), 2.0, true)
	draw_line(Vector2(-10, -56), Vector2(10, -56), Color(0.26, 0.20, 0.14, 0.85), 2.4)
	draw_line(Vector2(0, -66), Vector2(0, -46), Color(0.26, 0.20, 0.14, 0.85), 2.4)
	draw_circle(Vector2(0, -90), 13.0, Color(0.50, 0.42, 0.32, 0.98))
	draw_arc(Vector2(0, -90), 13.0, 0.0, TAU, 16, Color(0.22, 0.17, 0.13, 0.85), 1.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
