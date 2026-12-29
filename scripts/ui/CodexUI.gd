class_name CodexUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _tab_codex: Button
var _tab_skins: Button
var _tab_asc: Button
var _scroll: ScrollContainer
var _content: VBoxContainer
var _detail_panel: PanelContainer
var _detail_title: Label
var _detail_desc: Label
var _close_btn: Button
var _hint_lbl: Label
var _active_tab: int = 0

var _selected_row_key: String = ""
var _selected_row_idx: int = 0
var _row_buttons: Array[Button] = []
var _row_keys: Array[String] = []
var _row_nodes: Array[Control] = []


func _ready() -> void:
	layer = 26
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l): if visible: _refresh())
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)
	GameState.skin_changed.connect(func(_s): if visible: _refresh())
	GameState.accessories_changed.connect(func(_a): if visible: _refresh())
	GameState.pet_changed.connect(func(_p): if visible: _refresh())
	GameState.ascension_changed.connect(func(_a): if visible: _refresh())


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.04, 0.08, 0.84)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860, 620)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.035, 0.08, 0.14, 0.96)
	st.border_color = Color(0.84, 0.72, 0.44, 0.90)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 30
	st.content_margin_right = 30
	st.content_margin_top = 24
	st.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.70))
	vb.add_child(_title_lbl)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	vb.add_child(tabs)

	_tab_codex = Button.new()
	_tab_codex.custom_minimum_size = Vector2(150, 36)
	_tab_codex.pressed.connect(func(): _active_tab = 0; _selected_row_key = ""; _selected_row_idx = 0; _refresh())
	tabs.add_child(_tab_codex)

	_tab_skins = Button.new()
	_tab_skins.custom_minimum_size = Vector2(150, 36)
	_tab_skins.pressed.connect(func(): _active_tab = 1; _selected_row_key = ""; _selected_row_idx = 0; _refresh())
	tabs.add_child(_tab_skins)

	_tab_asc = Button.new()
	_tab_asc.custom_minimum_size = Vector2(150, 36)
	_tab_asc.pressed.connect(func(): _active_tab = 2; _selected_row_key = ""; _selected_row_idx = 0; _refresh())
	tabs.add_child(_tab_asc)

	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)

	_detail_panel = PanelContainer.new()
	_detail_panel.custom_minimum_size = Vector2(0, 74)
	var dst := StyleBoxFlat.new()
	dst.bg_color = Color(0.025, 0.06, 0.11, 0.94)
	dst.border_color = Color(0.86, 0.74, 0.46, 0.62)
	dst.set_border_width_all(1)
	dst.set_corner_radius_all(6)
	dst.content_margin_left = 14
	dst.content_margin_right = 14
	dst.content_margin_top = 8
	dst.content_margin_bottom = 8
	_detail_panel.add_theme_stylebox_override("panel", dst)
	vb.add_child(_detail_panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	_detail_panel.add_child(dvb)

	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 16)
	_detail_title.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56))
	dvb.add_child(_detail_title)

	_detail_desc = Label.new()
	_detail_desc.add_theme_font_size_override("font_size", 14)
	_detail_desc.add_theme_color_override("font_color", Color(0.90, 0.94, 0.96, 0.94))
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(_detail_desc)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(180, 40)
	_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "codex", "action": "close_btn" })
		visible = false
		closed.emit()
	)
	vb.add_child(_close_btn)

	_hint_lbl = Label.new()
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 15)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88, 0.78))
	vb.add_child(_hint_lbl)


func _restore_focus(prefer_first: bool = false) -> void:
	var target: Button = null
	var target_row: Control = null
	if not prefer_first and _selected_row_key != "":
		var key_idx := _row_keys.find(_selected_row_key)
		if key_idx >= 0 and key_idx < _row_buttons.size():
			target = _row_buttons[key_idx]
			target_row = _row_nodes[key_idx]
	if target == null and not _row_buttons.is_empty():
		var idx := 0 if prefer_first else clampi(_selected_row_idx, 0, _row_buttons.size() - 1)
		target = _row_buttons[idx]
		target_row = _row_nodes[idx]
		_selected_row_idx = idx
		_selected_row_key = _row_keys[idx]
	if target == null:
		var tab_btns: Array[Button] = [_tab_codex, _tab_skins, _tab_asc]
		target = tab_btns[clampi(_active_tab, 0, 2)]
	if target != null and is_instance_valid(target):
		target.grab_focus()
		if target_row != null:
			call_deferred("_ensure_row_visible", target_row)


func _show_codex_detail(title: String, desc: String, accent: Color) -> void:
	if _detail_title == null or _detail_desc == null:
		return
	_detail_title.text = title
	_detail_title.add_theme_color_override("font_color", accent.lightened(0.22))
	_detail_desc.text = desc


func _add_codex_badge_grid(category: String, items: Array, discovered: Dictionary) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item_v in items:
		if not (item_v is Dictionary):
			continue
		var item := item_v as Dictionary
		var item_id := String(item.get("id", ""))
		var found := discovered.has(item_id)
		var border_col := Color(0.28, 0.34, 0.40, 0.55)
		if found:
			if category == "relics":
				border_col = GameState.get_rarity_color(String(item.get("rarity", "common")))
			elif category == "weapons":
				border_col = Color(String(item.get("color", "#ffe27a")))
			else:
				border_col = Color(0.98, 0.56, 0.62, 0.88)
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.05, 0.12, 0.20, 0.92) if found else Color(0.03, 0.06, 0.10, 0.72)
		pst.border_color = border_col
		pst.set_border_width_all(1)
		pst.set_corner_radius_all(6)
		pst.content_margin_left = 10
		pst.content_margin_right = 10
		pst.content_margin_top = 4
		pst.content_margin_bottom = 4
		if found:
			var display_name := LocaleManager.entity_field(category, item_id, "name", String(item.get("name", item_id)))
			var desc := LocaleManager.entity_field(category, item_id, "desc", String(item.get("description", "")))
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_ALL
			btn.text = display_name
			btn.add_theme_font_size_override("font_size", 13)
			btn.add_theme_color_override("font_color", border_col.lightened(0.28))
			btn.add_theme_stylebox_override("normal", pst)
			var pst_hov := pst.duplicate() as StyleBoxFlat
			pst_hov.bg_color = Color(0.09, 0.18, 0.28, 0.96)
			btn.add_theme_stylebox_override("hover", pst_hov)
			var pst_foc := pst.duplicate() as StyleBoxFlat
			pst_foc.bg_color = Color(0.11, 0.21, 0.32, 0.98)
			pst_foc.border_color = Color(1.0, 0.88, 0.48, 1.0)
			pst_foc.set_border_width_all(2)
			btn.add_theme_stylebox_override("focus", pst_foc)
			if desc != "":
				btn.tooltip_text = "%s\n%s" % [display_name, desc]
			var r_key := "%s_%s" % [category, item_id]
			var r_idx := _row_buttons.size()
			var shown_desc := desc if desc != "" else display_name
			_row_buttons.append(btn)
			_row_keys.append(r_key)
			_row_nodes.append(btn)
			btn.focus_entered.connect(func():
				_selected_row_key = r_key
				_selected_row_idx = r_idx
				_ensure_row_visible(btn)
				_show_codex_detail(display_name, shown_desc, border_col)
			)
			btn.mouse_entered.connect(func():
				_show_codex_detail(display_name, shown_desc, border_col)
			)
			flow.add_child(btn)
		else:
			var pill := PanelContainer.new()
			pill.add_theme_stylebox_override("panel", pst)
			var lbl := Label.new()
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.text = "???"
			lbl.add_theme_color_override("font_color", Color(0.46, 0.52, 0.58, 0.76))
			pill.add_child(lbl)
			flow.add_child(pill)
	_content.add_child(flow)


func _ensure_row_visible(row: Control) -> void:
	if _scroll != null and is_instance_valid(_scroll) and row != null and is_instance_valid(row) and _scroll.is_ancestor_of(row):
		_scroll.ensure_control_visible(row)


func _make_muted_btn(btn: Button) -> void:
	var muted_st := StyleBoxFlat.new()
	muted_st.bg_color = Color(0.06, 0.08, 0.12, 0.85)
	muted_st.border_color = Color(0.32, 0.36, 0.42, 0.72)
	muted_st.set_border_width_all(1)
	muted_st.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", muted_st)
	var muted_foc := muted_st.duplicate() as StyleBoxFlat
	muted_foc.border_color = Color(0.86, 0.76, 0.46, 0.92)
	muted_foc.set_border_width_all(2)
	btn.add_theme_stylebox_override("focus", muted_foc)
	btn.add_theme_color_override("font_color", Color(0.62, 0.68, 0.72))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER) or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_BRACKETLEFT):
		_active_tab = (_active_tab + 2) % 3
		AudioManager.play_sfx("ui_move", -4.0, 0.03)
		_refresh()
		_restore_focus(true)
		get_viewport().set_input_as_handled()
		return
	if (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_BRACKETRIGHT):
		_active_tab = (_active_tab + 1) % 3
		AudioManager.play_sfx("ui_move", -4.0, 0.03)
		_refresh()
		_restore_focus(true)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "codex", "action": "cancel" })
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "codex", "action": "focus_rescue" })
			_restore_focus(false)
			get_viewport().set_input_as_handled()


func open_codex(initial_tab: int = 0) -> void:
	_active_tab = clampi(initial_tab, 0, 2)
	_selected_row_key = ""
	_selected_row_idx = 0
	_refresh()
	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "codex", "action": "open" })
	_restore_focus(true)


func _refresh() -> void:
	_row_buttons.clear()
	_row_keys.clear()
	_row_nodes.clear()
	_title_lbl.text = LocaleManager.t("ui.codex.title")
	_tab_codex.text = LocaleManager.t("ui.codex.tab_codex")
	_tab_skins.text = LocaleManager.t("ui.codex.tab_skins")
	_tab_asc.text = LocaleManager.t("ui.codex.tab_ascension")
	if _hint_lbl != null:
		_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	_close_btn.text = LocaleManager.t("ui.codex.close")

	var active_col := Color(0.98, 0.88, 0.56)
	var idle_col := Color(0.76, 0.86, 0.88)
	var st_active := StyleBoxFlat.new()
	st_active.bg_color = Color(0.10, 0.22, 0.30, 0.96)
	st_active.border_color = Color(0.94, 0.82, 0.48, 0.96)
	st_active.set_border_width_all(2)
	st_active.set_corner_radius_all(6)
	var st_idle := StyleBoxFlat.new()
	st_idle.bg_color = Color(0.03, 0.08, 0.14, 0.85)
	st_idle.border_color = Color(0.32, 0.56, 0.62, 0.45)
	st_idle.set_border_width_all(1)
	st_idle.set_corner_radius_all(6)
	var tab_btns: Array[Button] = [_tab_codex, _tab_skins, _tab_asc]
	for ti in range(tab_btns.size()):
		tab_btns[ti].add_theme_color_override("font_color", active_col if _active_tab == ti else idle_col)
		tab_btns[ti].add_theme_stylebox_override("normal", st_active if _active_tab == ti else st_idle)

	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()

	if _detail_panel != null:
		_detail_panel.visible = (_active_tab == 0)
	if _active_tab == 0:
		_show_codex_detail(
			LocaleManager.t("ui.codex.tab_codex", "Codex"),
			LocaleManager.t("ui.codex.inspect_hint", "Focus any unlocked entry to inspect its effect."),
			Color(0.96, 0.88, 0.56)
		)
		_add_info_line(LocaleManager.tf("ui.codex.relics_fmt", [GameState.discovered_relics.size(), DataLoader.relics.size()]), Color("#64f8ff"))
		_add_codex_badge_grid("relics", DataLoader.relics, GameState.discovered_relics)
		_add_info_line(LocaleManager.tf("ui.codex.weapons_fmt", [GameState.discovered_weapons.size(), DataLoader.weapons.size()]), Color("#ffe27a"))
		_add_codex_badge_grid("weapons", DataLoader.weapons, GameState.discovered_weapons)
		_add_info_line(LocaleManager.tf("ui.codex.enemies_fmt", [GameState.discovered_enemies.size(), DataLoader.enemies.size()]), Color("#ff8899"))
		var enemy_list: Array = []
		for eid in DataLoader.enemies.keys():
			enemy_list.append(DataLoader.enemies[eid])
		_add_codex_badge_grid("enemies", enemy_list, GameState.discovered_enemies)
		_add_info_line(LocaleManager.tf("ui.codex.lore_fmt", [GameState.discovered_lore.size(), 4]), Color("#c9aaff"))
		_add_info_line(LocaleManager.tf("ui.codex.stats_fmt", [GameState.best_depth, GameState.best_streak, GameState.total_kills]), Color(0.90, 0.94, 0.92))
		for lid in ["lore_sanctuary", "lore_conservatory", "lore_reliquary", "lore_ashen_spire"]:
			if GameState.discovered_lore.has(lid):
				_add_info_line("✦ %s: %s" % [LocaleManager.t("lore.%s.title" % lid), LocaleManager.t("lore.%s.text" % lid)], Color(0.76, 0.92, 0.98), 14)
	elif _active_tab == 1:
		for sdef in GameState.SKIN_DEFS:
			var sid := String(sdef["id"])
			var row_key := "skin_" + sid
			var unlocked := GameState.is_skin_unlocked(sid)
			var active := (GameState.active_skin_id == sid)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			var swatch := ColorRect.new()
			swatch.custom_minimum_size = Vector2(28, 28)
			swatch.color = Color(String(sdef["aura"]))
			row.add_child(swatch)
			var lbl := Label.new()
			lbl.text = LocaleManager.t("skins." + sid, sid)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 18)
			row.add_child(lbl)
			var row_idx := _row_buttons.size()
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(180, 36)
			btn.disabled = false
			btn.focus_mode = Control.FOCUS_ALL
			if active:
				btn.text = LocaleManager.t("ui.codex.skin_equipped")
				_make_muted_btn(btn)
				btn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
			elif unlocked:
				btn.text = LocaleManager.t("ui.codex.skin_equip")
				btn.pressed.connect(func():
					_selected_row_key = row_key
					_selected_row_idx = row_idx
					GameState.set_skin(sid)
				)
			else:
				var req_t := String(sdef["req_type"])
				var req_v := int(sdef["req_val"])
				var key := "ui.codex.skin_locked_kills" if req_t == "kills" else ("ui.codex.skin_locked_depth" if req_t == "depth" else ("ui.codex.skin_locked_boss" if req_t == "boss_kills" else ("ui.codex.skin_locked_parkour" if req_t == "parkour_chests" else "ui.codex.skin_locked_streak")))
				btn.text = LocaleManager.tf(key, [req_v])
				_make_muted_btn(btn)
				btn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
			row.add_child(btn)
			btn.focus_entered.connect(func():
				_selected_row_key = row_key
				_selected_row_idx = row_idx
				_ensure_row_visible(row)
			)
			_content.add_child(row)
			_row_buttons.append(btn)
			_row_keys.append(row_key)
			_row_nodes.append(row)

		# Cosmetic Companion Pets section (zero combat impact)
		_add_info_line("— " + LocaleManager.t("ui.codex.pets_header", "Companion Pets (Cosmetic)") + " —", Color(0.64, 0.96, 1.0), 16)
		var none_key := "pet_none"
		var none_row := HBoxContainer.new()
		none_row.add_theme_constant_override("separation", 14)
		var none_lbl := Label.new()
		none_lbl.text = LocaleManager.t("ui.codex.pet_none", "No Companion")
		none_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_lbl.add_theme_font_size_override("font_size", 17)
		none_row.add_child(none_lbl)
		var none_idx := _row_buttons.size()
		var none_btn := Button.new()
		none_btn.custom_minimum_size = Vector2(180, 36)
		none_btn.focus_mode = Control.FOCUS_ALL
		if GameState.active_pet_id == "":
			none_btn.text = LocaleManager.t("ui.codex.skin_equipped")
			_make_muted_btn(none_btn)
		else:
			none_btn.text = LocaleManager.t("ui.codex.skin_equip")
			none_btn.pressed.connect(func():
				_selected_row_key = none_key
				_selected_row_idx = none_idx
				GameState.set_pet("")
			)
		none_row.add_child(none_btn)
		none_btn.focus_entered.connect(func():
			_selected_row_key = none_key
			_selected_row_idx = none_idx
			_ensure_row_visible(none_row)
		)
		_content.add_child(none_row)
		_row_buttons.append(none_btn)
		_row_keys.append(none_key)
		_row_nodes.append(none_row)

		for pdef in GameState.PET_DEFS:
			var pid := String(pdef["id"])
			var pkey := "pet_" + pid
			var punlocked := GameState.is_pet_unlocked(pid)
			var pactive := (GameState.active_pet_id == pid)
			var prow := HBoxContainer.new()
			prow.add_theme_constant_override("separation", 14)
			var pswatch := ColorRect.new()
			pswatch.custom_minimum_size = Vector2(28, 28)
			pswatch.color = Color(String(pdef["color"]))
			prow.add_child(pswatch)
			var plbl := Label.new()
			plbl.text = LocaleManager.t("pets." + pid, pid)
			plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			plbl.add_theme_font_size_override("font_size", 17)
			prow.add_child(plbl)
			var pidx := _row_buttons.size()
			var pbtn := Button.new()
			pbtn.custom_minimum_size = Vector2(180, 36)
			pbtn.focus_mode = Control.FOCUS_ALL
			if pactive:
				pbtn.text = LocaleManager.t("ui.codex.skin_equipped")
				_make_muted_btn(pbtn)
			elif punlocked:
				pbtn.text = LocaleManager.t("ui.codex.skin_equip")
				pbtn.pressed.connect(func():
					_selected_row_key = pkey
					_selected_row_idx = pidx
					GameState.set_pet(pid)
				)
			else:
				pbtn.text = LocaleManager.t("ui.codex.pet_req_" + String(pdef["req_type"]), "Locked")
				_make_muted_btn(pbtn)
			prow.add_child(pbtn)
			pbtn.focus_entered.connect(func():
				_selected_row_key = pkey
				_selected_row_idx = pidx
				_ensure_row_visible(prow)
			)
			_content.add_child(prow)
			_row_buttons.append(pbtn)
			_row_keys.append(pkey)
			_row_nodes.append(prow)

		# 3-Slot Layered Accessories section (Head / Back / Trail)
		for slot in GameState.ACCESSORY_SLOTS:
			_add_info_line("— " + LocaleManager.t("ui.codex.acc_header_" + slot, slot.to_upper()) + " —", Color(0.96, 0.86, 0.56), 16)
			var slot_none_key := "acc_none_" + slot
			var sn_row := HBoxContainer.new()
			sn_row.add_theme_constant_override("separation", 14)
			var sn_lbl := Label.new()
			sn_lbl.text = LocaleManager.t("ui.codex.acc_none", "None")
			sn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sn_lbl.add_theme_font_size_override("font_size", 16)
			sn_row.add_child(sn_lbl)
			var sn_idx := _row_buttons.size()
			var sn_btn := Button.new()
			sn_btn.custom_minimum_size = Vector2(180, 34)
			sn_btn.focus_mode = Control.FOCUS_ALL
			var cur_in_slot := String(GameState.active_accessories.get(slot, ""))
			if cur_in_slot == "":
				sn_btn.text = LocaleManager.t("ui.codex.skin_equipped")
				_make_muted_btn(sn_btn)
				sn_btn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
			else:
				sn_btn.text = LocaleManager.t("ui.codex.skin_equip")
				sn_btn.pressed.connect(func():
					_selected_row_key = slot_none_key
					_selected_row_idx = sn_idx
					GameState.set_accessory(slot, "")
				)
			sn_row.add_child(sn_btn)
			sn_btn.focus_entered.connect(func():
				_selected_row_key = slot_none_key
				_selected_row_idx = sn_idx
				_ensure_row_visible(sn_row)
			)
			_content.add_child(sn_row)
			_row_buttons.append(sn_btn)
			_row_keys.append(slot_none_key)
			_row_nodes.append(sn_row)

			for adef in GameState.ACCESSORY_DEFS:
				if String(adef["slot"]) != slot:
					continue
				var aid := String(adef["id"])
				var akey := "acc_" + aid
				var aunlocked := GameState.is_accessory_unlocked(aid)
				var aactive := (cur_in_slot == aid)
				var arow := HBoxContainer.new()
				arow.add_theme_constant_override("separation", 14)
				var aswatch := ColorRect.new()
				aswatch.custom_minimum_size = Vector2(24, 24)
				aswatch.color = Color(String(adef["color"]))
				arow.add_child(aswatch)
				var albl := Label.new()
				albl.text = LocaleManager.t("accessories." + aid, aid)
				albl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				albl.add_theme_font_size_override("font_size", 16)
				arow.add_child(albl)
				var aidx := _row_buttons.size()
				var abtn := Button.new()
				abtn.custom_minimum_size = Vector2(180, 34)
				abtn.focus_mode = Control.FOCUS_ALL
				if aactive:
					abtn.text = LocaleManager.t("ui.codex.skin_equipped")
					_make_muted_btn(abtn)
					abtn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
				elif aunlocked:
					abtn.text = LocaleManager.t("ui.codex.skin_equip")
					abtn.pressed.connect(func():
						_selected_row_key = akey
						_selected_row_idx = aidx
						GameState.set_accessory(slot, aid)
					)
				else:
					var areq := String(adef["req_type"])
					var aval := int(adef["req_val"])
					abtn.text = LocaleManager.tf("ui.codex.acc_req_" + areq, [aval], "Locked")
					_make_muted_btn(abtn)
					abtn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
				arow.add_child(abtn)
				abtn.focus_entered.connect(func():
					_selected_row_key = akey
					_selected_row_idx = aidx
					_ensure_row_visible(arow)
				)
				_content.add_child(arow)
				_row_buttons.append(abtn)
				_row_keys.append(akey)
				_row_nodes.append(arow)
	else:
		for lvl in range(4):
			var row_key := "asc_%d" % lvl
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			var lbl := Label.new()
			lbl.text = LocaleManager.t("ui.codex.asc_desc_%d" % lvl)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 16)
			row.add_child(lbl)
			var row_idx := _row_buttons.size()
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(140, 36)
			btn.disabled = false
			btn.focus_mode = Control.FOCUS_ALL
			if GameState.ascension_level == lvl:
				btn.text = LocaleManager.t("ui.codex.asc_active")
				_make_muted_btn(btn)
				btn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
			elif lvl <= GameState.max_ascension_unlocked:
				btn.text = LocaleManager.t("ui.codex.asc_select")
				btn.pressed.connect(func():
					_selected_row_key = row_key
					_selected_row_idx = row_idx
					GameState.set_ascension(lvl)
				)
			else:
				btn.text = LocaleManager.t("ui.codex.asc_locked")
				_make_muted_btn(btn)
				btn.pressed.connect(func(): AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82))
			row.add_child(btn)
			btn.focus_entered.connect(func():
				_selected_row_key = row_key
				_selected_row_idx = row_idx
				_ensure_row_visible(row)
			)
			_content.add_child(row)
			_row_buttons.append(btn)
			_row_keys.append(row_key)
			_row_nodes.append(row)

	for i in range(_row_buttons.size()):
		var b := _row_buttons[i]
		b.focus_neighbor_top = _row_buttons[i - 1].get_path() if i > 0 else tab_btns[clampi(_active_tab, 0, 2)].get_path()
		b.focus_neighbor_bottom = _row_buttons[i + 1].get_path() if i + 1 < _row_buttons.size() else _close_btn.get_path()
	if not _row_buttons.is_empty():
		_close_btn.focus_neighbor_top = _row_buttons[_row_buttons.size() - 1].get_path()
	else:
		_close_btn.focus_neighbor_top = tab_btns[clampi(_active_tab, 0, 2)].get_path()
	if visible:
		_restore_focus(false)


func _add_info_line(text: String, col: Color, size: int = 18) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	_content.add_child(lbl)
