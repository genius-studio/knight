class_name UpgradeUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _scroll: ScrollContainer
var _list_box: GridContainer
var _motes_lbl: Label
var _close_btn: Button
var _hint_lbl: Label

var _selected_row_key: String = ""
var _selected_row_idx: int = 0
var _row_buttons: Array[Button] = []
var _row_keys: Array[String] = []
var _row_nodes: Array[Control] = []


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible:
			_rebuild_rows()
		else:
			_title_lbl.text = LocaleManager.t("ui.upgrade.title", "SANCTUARY ALTAR")
			_close_btn.text = LocaleManager.t("ui.upgrade.close", "Close")
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.05, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1140, 740)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.11, 0.17, 0.96)
	st.border_color = Color(0.42, 0.96, 0.88, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 28
	st.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = LocaleManager.t("ui.upgrade.title", "SANCTUARY ALTAR")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(0.86, 1.0, 0.94))
	vb.add_child(_title_lbl)

	_motes_lbl = Label.new()
	_motes_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motes_lbl.add_theme_font_size_override("font_size", 19)
	_motes_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(_motes_lbl)

	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)

	_list_box = GridContainer.new()
	_list_box.columns = 2
	_list_box.add_theme_constant_override("h_separation", 20)
	_list_box.add_theme_constant_override("v_separation", 12)
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list_box)

	_close_btn = Button.new()
	_close_btn.text = LocaleManager.t("ui.upgrade.close", "Close")
	_close_btn.custom_minimum_size = Vector2(180, 44)
	_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "close_btn" })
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


func open_menu() -> void:
	_selected_row_key = ""
	_selected_row_idx = 0
	_rebuild_rows()
	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "open" })
	_restore_focus(true)


func _pulse_motes_label() -> void:
	if _motes_lbl == null:
		return
	var tw := _motes_lbl.create_tween()
	tw.tween_property(_motes_lbl, "modulate", Color(1.0, 0.42, 0.46), 0.08)
	tw.tween_property(_motes_lbl, "modulate", Color.WHITE, 0.16)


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
		target = _close_btn
	if target != null and is_instance_valid(target):
		target.grab_focus()
		if target_row != null:
			call_deferred("_ensure_row_visible", target_row)


func _ensure_row_visible(row: Control) -> void:
	if _scroll != null and is_instance_valid(_scroll) and row != null and is_instance_valid(row) and _scroll.is_ancestor_of(row):
		_scroll.ensure_control_visible(row)


func _wire_focus_neighbors() -> void:
	var n := _row_buttons.size()
	for i in range(n):
		var b := _row_buttons[i]
		b.focus_neighbor_top = _row_buttons[i - 2].get_path() if i >= 2 else b.get_path()
		b.focus_neighbor_bottom = _row_buttons[i + 2].get_path() if i + 2 < n else _close_btn.get_path()
		b.focus_neighbor_left = _row_buttons[i - 1].get_path() if (i % 2 == 1 and i - 1 >= 0) else b.get_path()
		b.focus_neighbor_right = _row_buttons[i + 1].get_path() if (i % 2 == 0 and i + 1 < n) else b.get_path()
	if n > 0:
		_close_btn.focus_neighbor_top = _row_buttons[n - 1].get_path()
		_close_btn.focus_neighbor_bottom = _close_btn.get_path()


func _make_muted_btn(btn: Button) -> void:
	var muted_st := StyleBoxFlat.new()
	muted_st.bg_color = Color(0.06, 0.08, 0.12, 0.85)
	muted_st.border_color = Color(0.32, 0.36, 0.42, 0.72)
	muted_st.set_border_width_all(1)
	muted_st.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", muted_st)
	var muted_foc := muted_st.duplicate() as StyleBoxFlat
	muted_foc.border_color = Color(0.86, 0.52, 0.52, 0.95)
	muted_foc.set_border_width_all(2)
	btn.add_theme_stylebox_override("focus", muted_foc)
	btn.add_theme_color_override("font_color", Color(0.58, 0.62, 0.68))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "cancel" })
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "focus_rescue" })
			_restore_focus(false)
			get_viewport().set_input_as_handled()


func _rebuild_rows() -> void:
	_title_lbl.text = LocaleManager.t("ui.upgrade.title", "SANCTUARY ALTAR")
	_close_btn.text = LocaleManager.t("ui.upgrade.close", "Close")
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()
	_row_keys.clear()
	_row_nodes.clear()

	# Sanctuary meta upgrades strictly spend permanent bank_motes!
	var total_avail := GameState.bank_motes
	_motes_lbl.text = LocaleManager.tf("ui.upgrade.motes_fmt", [total_avail])

	for u in DataLoader.upgrades:
		var uid := String(u["id"])
		var row_key := "up_" + uid
		var rank := int(GameState.upgrade_ranks.get(uid, 0))
		var max_rank := int(u.get("max_rank", 1))
		var cost := GameState.get_upgrade_cost(uid)
		var col := Color(String(u.get("color", "#5ef2ff")))
		var is_max := rank >= max_rank
		var can_buy := (not is_max) and total_avail >= cost

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		var u_name := LocaleManager.entity_field("upgrades", uid, "name", String(u.get("name", "")))
		name_l.text = LocaleManager.tf("ui.upgrade.rank_fmt", [u_name, rank, max_rank])
		name_l.add_theme_font_size_override("font_size", 20)
		name_l.add_theme_color_override("font_color", col.lightened(0.2) if can_buy else col.lerp(Color(0.5, 0.56, 0.62), 0.45))
		info.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = LocaleManager.entity_field("upgrades", uid, "desc", String(u.get("description", "")))
		desc_l.add_theme_font_size_override("font_size", 15)
		desc_l.add_theme_color_override("font_color", Color(0.80, 0.90, 0.92) if can_buy else Color(0.62, 0.68, 0.72))
		info.add_child(desc_l)
		row.add_child(info)

		var row_idx := _row_buttons.size()
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 44)
		btn.disabled = false
		btn.focus_mode = Control.FOCUS_ALL
		if is_max:
			btn.text = LocaleManager.t("ui.upgrade.maxed", "MAXED")
			_make_muted_btn(btn)
			btn.pressed.connect(func():
				AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
			)
		elif not can_buy:
			btn.text = "✦ %d" % cost
			_make_muted_btn(btn)
			btn.pressed.connect(func():
				AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
				_pulse_motes_label()
			)
		else:
			btn.text = "✦ %d" % cost
			btn.pressed.connect(func():
				if GameState.buy_upgrade(uid):
					AudioManager.play_sfx("relic_select", -3.0, 0.05)
					DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "buy", "item_id": uid })
					_rebuild_rows()
			)
		row.add_child(btn)
		btn.focus_entered.connect(func():
			_selected_row_key = row_key
			_selected_row_idx = row_idx
			_ensure_row_visible(row)
		)
		_list_box.add_child(row)
		_row_buttons.append(btn)
		_row_keys.append(row_key)
		_row_nodes.append(row)

	# Discovered weapon blueprints waiting to be permanently unlocked
	var pending_bps: Array[String] = []
	for wid_v in GameState.BLUEPRINT_COSTS.keys():
		var wid := String(wid_v)
		if GameState.found_blueprints.has(wid) and not GameState.unlocked_blueprints.has(wid):
			pending_bps.append(wid)
	if not pending_bps.is_empty():
		var header := Label.new()
		header.text = LocaleManager.t("ui.upgrade.blueprints_header", "✦ DISCOVERED BLUEPRINTS")
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_theme_font_override("font", LocaleManager.get_ui_font(true))
		header.add_theme_font_size_override("font_size", 18)
		header.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
		_list_box.add_child(header)
		var bp_spacer := Control.new()
		_list_box.add_child(bp_spacer)
		for wid in pending_bps:
			var bp_key := "bp_" + wid
			var w := DataLoader.get_weapon(wid)
			var bp_cost := GameState.get_blueprint_cost(wid)
			var can_bp := total_avail >= bp_cost
			var w_col := Color(String(w.get("color", "#ffe27a")))
			var bp_row := HBoxContainer.new()
			bp_row.add_theme_constant_override("separation", 18)
			var bp_info := VBoxContainer.new()
			bp_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bp_name := Label.new()
			bp_name.text = LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", wid)))
			bp_name.add_theme_font_size_override("font_size", 19)
			bp_name.add_theme_color_override("font_color", w_col.lightened(0.18) if can_bp else w_col.lerp(Color(0.5, 0.56, 0.62), 0.45))
			bp_info.add_child(bp_name)
			var bp_desc := Label.new()
			bp_desc.text = LocaleManager.entity_field("weapons", wid, "desc", String(w.get("description", "")))
			bp_desc.add_theme_font_size_override("font_size", 14)
			bp_desc.add_theme_color_override("font_color", Color(0.80, 0.90, 0.92) if can_bp else Color(0.62, 0.68, 0.72))
			bp_info.add_child(bp_desc)
			bp_row.add_child(bp_info)
			var bp_idx := _row_buttons.size()
			var bp_btn := Button.new()
			bp_btn.custom_minimum_size = Vector2(150, 44)
			bp_btn.text = "%s ✦%d" % [LocaleManager.t("ui.upgrade.unlock_blueprint", "Unlock"), bp_cost]
			bp_btn.disabled = false
			bp_btn.focus_mode = Control.FOCUS_ALL
			if not can_bp:
				_make_muted_btn(bp_btn)
				bp_btn.pressed.connect(func():
					AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
					_pulse_motes_label()
				)
			else:
				bp_btn.pressed.connect(func():
					if GameState.unlock_blueprint(wid):
						AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
						DebugLogger.log_event("ui_modal", { "modal": "upgrade", "action": "unlock_bp", "item_id": wid })
						_rebuild_rows()
				)
			bp_row.add_child(bp_btn)
			bp_btn.focus_entered.connect(func():
				_selected_row_key = bp_key
				_selected_row_idx = bp_idx
				_ensure_row_visible(bp_row)
			)
			_list_box.add_child(bp_row)
			_row_buttons.append(bp_btn)
			_row_keys.append(bp_key)
			_row_nodes.append(bp_row)

	_wire_focus_neighbors()
	if visible:
		_restore_focus(false)
