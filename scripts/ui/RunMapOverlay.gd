class_name RunMapOverlay
extends CanvasLayer

var _canvas: MapCanvas
var _player_ratio: float = 0.5
var _room_width: float = 2200.0
var _pulse: float = 0.0


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(0.01, 0.025, 0.055, 0.62)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(1060, 476)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.025, 0.06, 0.11, 0.94)
	st.border_color = Color(0.86, 0.74, 0.46, 0.88)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.shadow_color = Color(0.0, 0.02, 0.06, 0.65)
	st.shadow_size = 18
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 22
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	_canvas = MapCanvas.new()
	_canvas.custom_minimum_size = Vector2(1004, 432)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_canvas)
	InputDeviceTracker.device_changed.connect(func(_d):
		if _canvas != null:
			_canvas.queue_redraw()
	)


func set_map_shown(active: bool, player_ratio: float = 0.5, room_width: float = 2200.0) -> void:
	_player_ratio = clampf(player_ratio, 0.0, 1.0)
	_room_width = maxf(room_width, 1.0)
	if visible != active:
		visible = active
	if active and _canvas != null:
		_canvas.player_ratio = _player_ratio
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	if not visible or _canvas == null:
		return
	_pulse += delta * 4.5
	_canvas.pulse = _pulse
	_canvas.player_ratio = _player_ratio
	_canvas.queue_redraw()


class MapCanvas extends Control:
	var player_ratio: float = 0.5
	var pulse: float = 0.0

	func _draw() -> void:
		var font := LocaleManager.get_ui_font(false)
		var serif := LocaleManager.get_ui_font(true)
		var w := size.x

		# Title
		var title := LocaleManager.t("ui.map.title", "ROUTE MAP")
		draw_string(serif, Vector2(0, 28), title, HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color(0.96, 0.88, 0.62, 0.98))

		# Top 3-Act Strip
		var acts: Array[String] = [
			LocaleManager.t("ui.map.act_1", "Act I · Glimmerwood"),
			LocaleManager.t("ui.map.act_2", "Act II · Glass Conservatory"),
			LocaleManager.t("ui.map.act_3", "Act III · Ashen Spire"),
		]
		var act_y := 64.0
		var act_gap := 260.0
		var act_x0 := w * 0.5 - act_gap
		for ai in range(3):
			var ax := act_x0 + float(ai) * act_gap
			var act_num := ai + 1
			var done := GameState.depth > act_num
			var cur := GameState.depth == act_num
			if ai < 2:
				var next_x := act_x0 + float(ai + 1) * act_gap
				var lc := Color(0.96, 0.84, 0.44, 0.85) if done else Color(0.32, 0.44, 0.52, 0.45)
				draw_line(Vector2(ax + 86.0, act_y), Vector2(next_x - 86.0, act_y), lc, 2.2)
			var col := Color(0.45, 0.96, 0.78, 0.95) if done else (Color(1.0, 0.88, 0.46, 1.0) if cur else Color(0.50, 0.58, 0.64, 0.55))
			var pill_rect := Rect2(ax - 98.0, act_y - 16.0, 196.0, 32.0)
			draw_rect(pill_rect, Color(col.r * 0.14, col.g * 0.14, col.b * 0.14, 0.92), true)
			draw_rect(pill_rect, Color(col.r, col.g, col.b, 0.78 if cur else 0.35), false, 2.0 if cur else 1.2)
			var prefix := "✓ " if done else ("◆ " if cur else "")
			draw_string(font, Vector2(ax - 94.0, act_y + 5.0), prefix + acts[ai], HORIZONTAL_ALIGNMENT_CENTER, 188.0, 13, col)

		# Center 5-Room Node Graph for Current Act
		var rooms: Array = GameState.run_rooms
		if rooms.is_empty():
			return
		var n := rooms.size()
		var node_y := 188.0
		var margin_x := 88.0
		var span := maxf(1.0, w - margin_x * 2.0)
		var step := span / maxf(1.0, float(n - 1))

		# Connecting lines first
		for i in range(n - 1):
			var x1 := margin_x + float(i) * step
			var x2 := margin_x + float(i + 1) * step
			var passed := i < GameState.room_index
			var lcol := Color(0.48, 0.96, 0.84, 0.88) if passed else Color(0.42, 0.54, 0.62, 0.48)
			draw_line(Vector2(x1 + 26.0, node_y), Vector2(x2 - 26.0, node_y), lcol, 3.0 if passed else 2.0)

		# Dotted alternate branch preview for upcoming combat & boss rooms
		for i in range(n):
			if i <= GameState.room_index:
				continue
			var rid := String(rooms[i])
			var rdata := DataLoader.get_room(rid)
			var rtype := String(rdata.get("type", "combat"))
			if rtype != "combat" and rtype != "boss":
				continue
			var biome := String(rdata.get("biome", "glimmerwood"))
			var alt := RunGenerator.pick_alternate_boss_room(biome, rid) if rtype == "boss" else RunGenerator.pick_alternate_combat_room(GameState.run_seed + i * 17, biome, rooms)
			if alt != "":
				var cx := margin_x + float(i) * step
				var prev_x := margin_x + float(i - 1) * step
				var alt_y := node_y + 74.0
				var alt_col := Color(1.0, 0.56, 0.52, 0.52) if rtype == "boss" else Color(0.62, 0.78, 0.94, 0.45)
				draw_dashed_line(Vector2(prev_x + 20.0, node_y + 18.0), Vector2(cx - 18.0, alt_y), alt_col, 1.6, 5.0)
				draw_circle(Vector2(cx, alt_y), 11.0, Color(0.10, 0.16, 0.24, 0.85))
				draw_arc(Vector2(cx, alt_y), 11.0, 0.0, TAU, 20, alt_col, 1.5, true)
				draw_string(font, Vector2(cx - 78.0, alt_y + 24.0), LocaleManager.t("ui.map.branch_hint", "Alt") + ": " + LocaleManager.room_name(alt, alt), HORIZONTAL_ALIGNMENT_CENTER, 156.0, 13, Color(alt_col.r, alt_col.g, alt_col.b, 0.90))

		# Main nodes
		for i in range(n):
			var rid := String(rooms[i])
			var rdata := DataLoader.get_room(rid)
			var rtype := String(rdata.get("type", "combat"))
			var cx := margin_x + float(i) * step
			var is_cur := (i == GameState.room_index)
			var is_visited := GameState.visited_rooms.has("%d:%d" % [GameState.depth, i])

			var enc_mode := RunGenerator.get_room_encounter_mode(i, rtype)
			var ncol := Color(0.55, 0.92, 0.98)
			var tag := LocaleManager.t("ui.map.room_combat", "Combat")
			var glyph := "⚔"
			if enc_mode == "wave":
				ncol = Color(1.0, 0.78, 0.36)
				tag = LocaleManager.t("ui.map.room_wave", "Wave")
				glyph = "≋"
			elif enc_mode == "elite":
				ncol = Color(1.0, 0.52, 0.78)
				tag = LocaleManager.t("ui.map.room_elite", "Elite")
				glyph = "★"
			match rtype:
				"sanctuary":
					ncol = Color(0.45, 0.98, 0.78)
					tag = LocaleManager.t("ui.map.room_sanctuary", "Sanctuary")
					glyph = "✦"
				"relic":
					ncol = Color(0.84, 0.68, 1.0)
					tag = LocaleManager.t("ui.map.room_relic", "Shrine")
					glyph = "◈"
				"boss":
					ncol = Color(1.0, 0.44, 0.42)
					tag = LocaleManager.t("ui.map.room_boss", "Boss")
					glyph = "♛"

			if is_cur:
				var glow_r := 32.0 + sin(pulse) * 5.0
				draw_arc(Vector2(cx, node_y), glow_r, 0.0, TAU, 32, Color(1.0, 0.88, 0.46, 0.52 + sin(pulse) * 0.22), 3.0, true)
				draw_string(font, Vector2(cx - 56.0, node_y - 42.0), LocaleManager.t("ui.map.you_are_here", "HERE"), HORIZONTAL_ALIGNMENT_CENTER, 112.0, 12, Color(1.0, 0.90, 0.48, 0.98))

			var bg_a := 0.95 if (is_cur or is_visited) else 0.72
			var rim_c := Color(1.0, 0.90, 0.50, 1.0) if is_cur else Color(ncol.r, ncol.g, ncol.b, 0.95 if is_visited else 0.48)
			draw_circle(Vector2(cx, node_y), 24.0, Color(ncol.r * 0.14, ncol.g * 0.14, ncol.b * 0.14, bg_a))
			draw_arc(Vector2(cx, node_y), 24.0, 0.0, TAU, 28, rim_c, 3.0 if is_cur else 2.0, true)
			draw_string(font, Vector2(cx - 18.0, node_y + 7.0), glyph, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 18, Color(1.0, 0.96, 0.86) if is_cur else ncol)

			if is_visited and not is_cur:
				draw_circle(Vector2(cx + 18.0, node_y - 18.0), 8.0, Color(0.18, 0.56, 0.42, 0.95))
				draw_string(font, Vector2(cx + 10.0, node_y - 13.0), "✓", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 11, Color.WHITE)

			var rname := LocaleManager.room_name(rid, String(rdata.get("name", rid)))
			draw_string(font, Vector2(cx - 72.0, node_y + 42.0), rname, HORIZONTAL_ALIGNMENT_CENTER, 144.0, 13, Color(1.0, 0.95, 0.80) if is_cur else Color(0.84, 0.90, 0.94, 0.88))
			draw_string(font, Vector2(cx - 56.0, node_y + 58.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 112.0, 11, Color(ncol.r, ncol.g, ncol.b, 0.78))

		# Bottom Current Room Position Bar
		var bar_y := 334.0
		var bar_w := w - 200.0
		var bar_x := 100.0
		draw_string(font, Vector2(0, bar_y - 14.0), LocaleManager.t("ui.map.room_pos", "Current Room Position"), HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.76, 0.86, 0.92, 0.82))
		draw_rect(Rect2(bar_x, bar_y, bar_w, 10.0), Color(0.12, 0.20, 0.28, 0.92), true)
		draw_rect(Rect2(bar_x, bar_y, bar_w, 10.0), Color(0.55, 0.88, 0.96, 0.45), false, 1.4)
		var px := bar_x + bar_w * clampf(player_ratio, 0.0, 1.0)
		draw_rect(Rect2(bar_x, bar_y, maxf(4.0, px - bar_x), 10.0), Color(0.45, 0.94, 0.84, 0.65), true)
		draw_circle(Vector2(px, bar_y + 5.0), 8.0 + sin(pulse) * 1.5, Color(1.0, 0.90, 0.48, 0.96))
		draw_circle(Vector2(bar_x + bar_w, bar_y + 5.0), 6.0, Color(0.52, 0.96, 1.0, 0.92))

		# Scroll Legend (gamepad-accessible replacement for mouse-only HUD tooltip)
		var scroll_legend := LocaleManager.t("ui.hud.scrolls_tooltip", "Brutality (+Melee)  •  Tactics (+Spell)  •  Survival (+HP & Rally)")
		draw_string(font, Vector2(0, bar_y + 38.0), scroll_legend, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.95, 0.90, 0.72, 0.88))

		# Footer Hold Hint
		var hint := LocaleManager.tf("ui.map.hold_hint", [InputDeviceTracker.get_prompt("toggle_map")], "Hold %s to view map")
		draw_string(font, Vector2(0, size.y - 12.0), hint, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(0.72, 0.82, 0.88, 0.78))
