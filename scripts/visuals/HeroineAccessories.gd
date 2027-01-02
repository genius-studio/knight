class_name HeroineAccessories
extends Node2D

## Purely cosmetic 3-slot accessory renderer attached under HeroineRig._pivot.
## Zero collision shapes; automatically follows all 16 poses, facing, squash, lean & bob.
## Auto-loads bespoke PNG art from res://assets/art/accessories/acc_<id>.png when available,
## falling back to crisp painterly procedural silhouettes so wardrobe works immediately.

var _head_id: String = ""
var _back_id: String = ""
var _head_sp: Sprite2D = null
var _back_sp: Sprite2D = null
var _t: float = 0.0
var _tex_cache: Dictionary = {}


func _ready() -> void:
	_head_sp = Sprite2D.new()
	_head_sp.position = Vector2(0.0, -112.0)
	_head_sp.z_index = 2
	add_child(_head_sp)

	_back_sp = Sprite2D.new()
	_back_sp.position = Vector2(-16.0, -68.0)
	_back_sp.z_index = -1
	add_child(_back_sp)

	sync_from_state()
	GameState.accessories_changed.connect(func(_e): sync_from_state())


func sync_from_state() -> void:
	_head_id = String(GameState.active_accessories.get("head", ""))
	_back_id = String(GameState.active_accessories.get("back", ""))
	_apply_sprite(_head_sp, _head_id, 42.0)
	_apply_sprite(_back_sp, _back_id, 72.0)
	if _head_sp != null:
		_head_sp.position = Vector2(-2.0, -124.0) if _head_id == "astral_halo" else Vector2(0.0, -112.0)
	queue_redraw()


func _apply_sprite(sp: Sprite2D, acc_id: String, target_max: float) -> void:
	if sp == null:
		return
	if acc_id == "":
		sp.texture = null
		sp.visible = false
		return
	var path := "res://assets/art/accessories/acc_%s.png" % acc_id
	if ResourceLoader.exists(path):
		var tex: Texture2D = _tex_cache.get(path, null)
		if tex == null:
			tex = GlowTextureFactory.load_tex(path)
			if tex != null:
				_tex_cache[path] = tex
		if tex != null:
			sp.texture = tex
			var ts := tex.get_size()
			var s := target_max / maxf(maxf(ts.x, ts.y), 1.0)
			sp.scale = Vector2(s, s)
			sp.visible = true
			return
	sp.texture = null
	sp.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _head_sp != null and _head_sp.texture != null:
		var hy := -124.0 if _head_id == "astral_halo" else -112.0
		_head_sp.position.y = hy + (sin(_t * 2.8) * 2.5 if _head_id == "astral_halo" else sin(_t * 2.0) * 0.6)
	if _back_sp != null and _back_sp.texture != null:
		if _back_id == "butterfly_wings":
			_back_sp.rotation = sin(_t * 4.2) * 0.08
		elif _back_id == "eclipse_rings":
			_back_sp.rotation = _t * 0.45
		elif _back_id == "floating_tome":
			_back_sp.position.y = -68.0 + sin(_t * 2.4) * 3.5
		elif _back_id == "crimson_scarf":
			_back_sp.rotation = sin(_t * 5.0) * 0.06
	if _head_id != "" or _back_id != "":
		queue_redraw()


func _draw() -> void:
	# Back layer procedural fallbacks (when bespoke PNG not yet present)
	if _back_id != "" and (_back_sp == null or _back_sp.texture == null):
		_draw_back_accessory(_back_id)
	# Head layer procedural fallbacks
	if _head_id != "" and (_head_sp == null or _head_sp.texture == null):
		_draw_head_accessory(_head_id)


func _draw_head_accessory(acc_id: String) -> void:
	var p := Vector2(2.0, -110.0)
	match acc_id:
		"laurel_crown":
			draw_arc(p + Vector2(0, 6), 14.0, PI * 1.12, PI * 1.88, 16, Color(0.92, 0.96, 1.0, 0.94), 3.0, true)
			for i in range(5):
				var a := lerpf(PI * 1.15, PI * 1.85, float(i) / 4.0)
				var lp := p + Vector2(cos(a) * 14.0, 6.0 + sin(a) * 12.0)
				draw_circle(lp, 3.0, Color(0.86, 0.96, 0.98, 0.95))
		"scholar_glasses":
			var gp := Vector2(8.0, -96.0)
			draw_arc(gp, 5.2, 0.0, TAU, 14, Color(0.96, 0.80, 0.42, 0.94), 1.8, true)
			draw_line(gp + Vector2(-5.2, 0.0), gp + Vector2(-12.0, -2.0), Color(0.92, 0.76, 0.40, 0.88), 1.4, true)
			draw_circle(gp + Vector2(-1.5, -1.5), 1.6, Color(0.75, 0.94, 1.0, 0.55))
		"gothic_ribbon":
			var rp := Vector2(-10.0, -106.0)
			var col := Color(0.88, 0.24, 0.42, 0.94)
			draw_colored_polygon(PackedVector2Array([rp, rp + Vector2(-11, -7), rp + Vector2(-13, 3)]), col)
			draw_colored_polygon(PackedVector2Array([rp, rp + Vector2(10, -5), rp + Vector2(11, 4)]), col)
			draw_circle(rp, 3.2, Color(0.18, 0.06, 0.12, 0.96))
		"astral_halo":
			var hp := Vector2(-2.0, -124.0 + sin(_t * 2.8) * 2.0)
			draw_arc(hp, 15.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.50, 0.90), 2.4, true)
			draw_arc(hp, 19.0, _t * 1.4, _t * 1.4 + PI * 1.2, 16, Color(0.72, 0.95, 1.0, 0.72), 1.4, true)


func _draw_back_accessory(acc_id: String) -> void:
	var bp := Vector2(-16.0, -68.0)
	match acc_id:
		"butterfly_wings":
			var flap := 0.82 + 0.18 * sin(_t * 4.2)
			var upper := PackedVector2Array([
				bp,
				bp + Vector2(-34.0 * flap, -26.0),
				bp + Vector2(-42.0 * flap, -2.0),
				bp + Vector2(-14.0 * flap, 8.0),
			])
			var lower := PackedVector2Array([
				bp + Vector2(-4, 4),
				bp + Vector2(-28.0 * flap, 10.0),
				bp + Vector2(-20.0 * flap, 28.0),
				bp + Vector2(-2.0, 14.0),
			])
			draw_colored_polygon(upper, Color(0.56, 0.94, 1.0, 0.42))
			draw_polyline(upper, Color(0.84, 0.98, 1.0, 0.82), 1.6, true)
			draw_colored_polygon(lower, Color(0.72, 0.62, 1.0, 0.36))
			draw_polyline(lower, Color(0.90, 0.86, 1.0, 0.76), 1.4, true)
		"floating_tome":
			var tp := bp + Vector2(-20.0, -18.0 + sin(_t * 3.1) * 5.0)
			var cover := PackedVector2Array([tp + Vector2(-9, -11), tp + Vector2(9, -11), tp + Vector2(11, 10), tp + Vector2(-7, 10)])
			draw_colored_polygon(cover, Color(0.32, 0.22, 0.54, 0.95))
			draw_polyline(cover, Color(1.0, 0.84, 0.44, 0.92), 1.8, true)
			draw_circle(tp + Vector2(1, -1), 3.0, Color(0.62, 0.96, 1.0, 0.86))
		"eclipse_rings":
			var ep := Vector2(-2.0, -64.0)
			draw_arc(ep, 28.0, _t * 0.9, _t * 0.9 + PI * 1.45, 24, Color(1.0, 0.82, 0.40, 0.68), 2.2, true)
			draw_arc(ep, 34.0, -_t * 0.7, -_t * 0.7 + PI * 1.25, 24, Color(0.72, 0.46, 1.0, 0.58), 1.8, true)
		"crimson_scarf":
			var wave := sin(_t * 5.0) * 6.0
			var pts := PackedVector2Array([
				bp + Vector2(8, -14),
				bp + Vector2(-12, -8 + wave * 0.4),
				bp + Vector2(-32, 0 + wave * 0.8),
				bp + Vector2(-46, 10 + wave),
			])
			draw_polyline(pts, Color(0.88, 0.20, 0.36, 0.86), 5.6, true)
			draw_polyline(pts, Color(1.0, 0.72, 0.78, 0.58), 1.6, true)
