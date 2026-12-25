class_name ScrollChoiceUI
extends CanvasLayer

signal scroll_chosen(stat_name: String)

var _title_lbl: Label
var _row: HBoxContainer
var _first_btn: Button = null


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l): _rebuild_cards())


func _build_ui() -> void:
	var serif := LocaleManager.get_ui_font(true)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.04, 0.08, 0.80)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 26)
	center.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", serif)
	_title_lbl.add_theme_font_size_override("font_size", 34)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.70))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.12, 0.92))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	vb.add_child(_title_lbl)

	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	vb.add_child(_row)

	var hint_lbl := Label.new()
	hint_lbl.text = LocaleManager.t("ui.common.hint_choose", "Move: Select  •  A / Enter: Confirm")
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 0.80))
	vb.add_child(hint_lbl)

	_rebuild_cards()


func _rebuild_cards() -> void:
	if _row == null:
		return
	var serif := LocaleManager.get_ui_font(true)
	_title_lbl.text = LocaleManager.t("ui.scroll.title", "✦  P O W E R   S C R O L L  ✦")
	for c in _row.get_children():
		c.queue_free()
	_first_btn = null

	var defs := [
		{ "id": "brutality", "col": Color("#e86f68") },
		{ "id": "tactics", "col": Color("#a98ae8") },
		{ "id": "survival", "col": Color("#6cd9a0") },
	]
	var buttons: Array[Button] = []
	for d in defs:
		var sid := String(d["id"])
		var col: Color = d["col"]
		var outer := PanelContainer.new()
		outer.custom_minimum_size = Vector2(276, 344)
		var ost := StyleBoxFlat.new()
		ost.bg_color = Color(0.035, 0.075, 0.125, 0.95)
		ost.border_color = col.lerp(Color(0.86, 0.76, 0.50), 0.35)
		ost.set_border_width_all(2)
		ost.set_corner_radius_all(4)
		ost.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
		ost.shadow_size = 12
		ost.content_margin_left = 7
		ost.content_margin_right = 7
		ost.content_margin_top = 7
		ost.content_margin_bottom = 7
		outer.add_theme_stylebox_override("panel", ost)

		var inner := PanelContainer.new()
		var ist := StyleBoxFlat.new()
		ist.bg_color = Color(0.045, 0.095, 0.15, 0.90)
		ist.border_color = Color(0.88, 0.80, 0.56, 0.30)
		ist.set_border_width_all(1)
		ist.set_corner_radius_all(2)
		ist.content_margin_left = 18
		ist.content_margin_right = 18
		ist.content_margin_top = 24
		ist.content_margin_bottom = 18
		inner.add_theme_stylebox_override("panel", ist)
		outer.add_child(inner)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 12)
		inner.add_child(cvb)

		var crest_wrap := CenterContainer.new()
		cvb.add_child(crest_wrap)
		var crest := ScrollCrestWidget.new()
		crest.setup(sid, col)
		crest.custom_minimum_size = Vector2(46, 46)
		crest_wrap.add_child(crest)

		var nl := Label.new()
		nl.text = LocaleManager.t("ui.scroll." + sid, sid.to_upper())
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.add_theme_font_override("font", serif)
		nl.add_theme_font_size_override("font_size", 24)
		nl.add_theme_color_override("font_color", col.lightened(0.16))
		cvb.add_child(nl)

		var div_wrap := CenterContainer.new()
		cvb.add_child(div_wrap)
		var div := Panel.new()
		div.custom_minimum_size = Vector2(140, 1)
		var dst := StyleBoxFlat.new()
		dst.bg_color = Color(0.88, 0.78, 0.52, 0.58)
		div.add_theme_stylebox_override("panel", dst)
		div_wrap.add_child(div)

		var dl := Label.new()
		dl.text = LocaleManager.t("ui.scroll.%s_desc" % sid, "")
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dl.add_theme_font_override("font", serif)
		dl.add_theme_font_size_override("font_size", 17)
		dl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.88))
		cvb.add_child(dl)

		var b_norm := StyleBoxFlat.new()
		b_norm.bg_color = Color(0.06, 0.12, 0.18, 0.92)
		b_norm.border_color = Color(0.76, 0.68, 0.46, 0.60)
		b_norm.set_border_width_all(1)
		b_norm.set_corner_radius_all(3)
		var b_foc := StyleBoxFlat.new()
		b_foc.bg_color = col.lerp(Color(0.08, 0.12, 0.18), 0.70)
		b_foc.border_color = Color(0.96, 0.86, 0.56, 0.98)
		b_foc.set_border_width_all(2)
		b_foc.set_corner_radius_all(3)

		var btn := Button.new()
		btn.text = LocaleManager.t("ui.scroll.absorb", "Absorb Scroll")
		btn.custom_minimum_size = Vector2(0, 44)
		btn.add_theme_font_override("font", serif)
		btn.add_theme_font_size_override("font_size", 16)
		btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84))
		btn.add_theme_stylebox_override("normal", b_norm)
		btn.add_theme_stylebox_override("hover", b_foc)
		btn.add_theme_stylebox_override("focus", b_foc)
		btn.pressed.connect(func():
			AudioManager.play_sfx("scroll_pickup", -2.0, 0.04)
			visible = false
			scroll_chosen.emit(sid)
		)
		cvb.add_child(btn)
		buttons.append(btn)
		if _first_btn == null:
			_first_btn = btn
		_row.add_child(outer)

	for i in range(buttons.size()):
		if i > 0:
			buttons[i].focus_neighbor_left = buttons[i - 1].get_path()
		if i + 1 < buttons.size():
			buttons[i].focus_neighbor_right = buttons[i + 1].get_path()


func open_scroll() -> void:
	_rebuild_cards()
	visible = true
	if _first_btn != null:
		_first_btn.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") and _first_btn != null:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not (focused is Button):
			_first_btn.grab_focus()
			get_viewport().set_input_as_handled()


class ScrollCrestWidget extends Control:
	var _stat_id: String = "brutality"
	var _accent: Color = Color.WHITE

	func setup(stat_id: String, accent: Color) -> void:
		_stat_id = stat_id
		_accent = accent
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var gold := Color(0.94, 0.84, 0.56, 0.92)
		draw_circle(c, 21.0, Color(_accent.r, _accent.g, _accent.b, 0.14))
		draw_arc(c, 20.0, 0.0, TAU, 28, Color(_accent.r, _accent.g, _accent.b, 0.55), 1.6, true)
		if _stat_id == "brutality":
			# Crossed crimson-gold blade emblem
			draw_line(c + Vector2(-11, 11), c + Vector2(11, -11), _accent.lightened(0.25), 3.4, true)
			draw_line(c + Vector2(-4, 1), c + Vector2(3, 8), gold, 2.6, true)
			draw_line(c + Vector2(11, 11), c + Vector2(-11, -11), gold, 2.4, true)
			draw_line(c + Vector2(4, 1), c + Vector2(-3, 8), _accent.lightened(0.15), 2.4, true)
		elif _stat_id == "tactics":
			# Violet arcane lightning / star-bolt emblem
			var bolt := PackedVector2Array([
				c + Vector2(3, -14),
				c + Vector2(-8, 1),
				c + Vector2(-1, 1),
				c + Vector2(-4, 14),
				c + Vector2(8, -2),
				c + Vector2(1, -2),
			])
			draw_colored_polygon(bolt, _accent.lightened(0.24))
			draw_polyline(PackedVector2Array([
				c + Vector2(3, -14), c + Vector2(-8, 1), c + Vector2(-1, 1),
				c + Vector2(-4, 14), c + Vector2(8, -2), c + Vector2(1, -2), c + Vector2(3, -14)
			]), gold, 1.4, true)
		else:
			# Emerald-gold kite shield with bright diamond core
			var shield := PackedVector2Array([
				c + Vector2(0, -13),
				c + Vector2(11, -8),
				c + Vector2(9, 4),
				c + Vector2(0, 14),
				c + Vector2(-9, 4),
				c + Vector2(-11, -8),
			])
			draw_colored_polygon(shield, Color(_accent.r, _accent.g, _accent.b, 0.36))
			draw_polyline(PackedVector2Array([
				c + Vector2(0, -13), c + Vector2(11, -8), c + Vector2(9, 4),
				c + Vector2(0, 14), c + Vector2(-9, 4), c + Vector2(-11, -8), c + Vector2(0, -13)
			]), gold, 2.0, true)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 6), c + Vector2(-5, 0)
			]), _accent.lightened(0.35))
