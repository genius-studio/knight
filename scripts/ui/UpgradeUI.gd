class_name UpgradeUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _first_btn: Button = null
var _motes_lbl: Label
var _close_btn: Button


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
	panel.custom_minimum_size = Vector2(640, 460)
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

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 14)
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list_box)

	_close_btn = Button.new()
	_close_btn.text = LocaleManager.t("ui.upgrade.close", "Close")
	_close_btn.custom_minimum_size = Vector2(180, 44)
	_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		visible = false
		closed.emit()
	)
	vb.add_child(_close_btn)

	var hint := Label.new()
	hint.text = LocaleManager.t("ui.common.hint_modal", "Move: Navigate  •  A / Enter: Select  •  B / Esc: Close")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88, 0.78))
	vb.add_child(hint)


func open_menu() -> void:
	_rebuild_rows()
	visible = true
	_focus_first()


func _focus_first() -> void:
	var target: Button = _first_btn if (_first_btn != null and is_instance_valid(_first_btn) and not _first_btn.disabled) else _close_btn
	if target != null and is_instance_valid(target):
		target.call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused) or (focused is BaseButton and (focused as BaseButton).disabled):
			_focus_first()
			get_viewport().set_input_as_handled()


func _rebuild_rows() -> void:
	_title_lbl.text = LocaleManager.t("ui.upgrade.title", "SANCTUARY ALTAR")
	_close_btn.text = LocaleManager.t("ui.upgrade.close", "Close")
	for c in _list_box.get_children():
		c.queue_free()
	_first_btn = null
	# Sanctuary meta upgrades strictly spend permanent bank_motes!
	var total_avail := GameState.bank_motes
	_motes_lbl.text = LocaleManager.tf("ui.upgrade.motes_fmt", [total_avail])

	for u in DataLoader.upgrades:
		var uid := String(u["id"])
		var rank := int(GameState.upgrade_ranks.get(uid, 0))
		var max_rank := int(u.get("max_rank", 1))
		var cost := GameState.get_upgrade_cost(uid)
		var col := Color(String(u.get("color", "#5ef2ff")))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		var u_name := LocaleManager.entity_field("upgrades", uid, "name", String(u.get("name", "")))
		name_l.text = LocaleManager.tf("ui.upgrade.rank_fmt", [u_name, rank, max_rank])
		name_l.add_theme_font_size_override("font_size", 20)
		name_l.add_theme_color_override("font_color", col.lightened(0.2))
		info.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = LocaleManager.entity_field("upgrades", uid, "desc", String(u.get("description", "")))
		desc_l.add_theme_font_size_override("font_size", 15)
		desc_l.add_theme_color_override("font_color", Color(0.80, 0.90, 0.92))
		info.add_child(desc_l)
		row.add_child(info)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 44)
		if rank >= max_rank:
			btn.text = LocaleManager.t("ui.upgrade.maxed", "MAXED")
			btn.disabled = true
		else:
			btn.text = "✦ %d" % cost
			btn.disabled = total_avail < cost
			btn.pressed.connect(func():
				if GameState.buy_upgrade(uid):
					AudioManager.play_sfx("relic_select", -3.0, 0.05)
					_rebuild_rows()
			)
		row.add_child(btn)
		btn.focus_entered.connect(func():
			if _scroll != null and is_instance_valid(row):
				_scroll.ensure_control_visible(row)
		)
		if not btn.disabled and _first_btn == null:
			_first_btn = btn
		_list_box.add_child(row)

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
		for wid in pending_bps:
			var w := DataLoader.get_weapon(wid)
			var bp_cost := GameState.get_blueprint_cost(wid)
			var w_col := Color(String(w.get("color", "#ffe27a")))
			var bp_row := HBoxContainer.new()
			bp_row.add_theme_constant_override("separation", 18)
			var bp_info := VBoxContainer.new()
			bp_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bp_name := Label.new()
			bp_name.text = LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", wid)))
			bp_name.add_theme_font_size_override("font_size", 19)
			bp_name.add_theme_color_override("font_color", w_col.lightened(0.18))
			bp_info.add_child(bp_name)
			var bp_desc := Label.new()
			bp_desc.text = LocaleManager.entity_field("weapons", wid, "desc", String(w.get("description", "")))
			bp_desc.add_theme_font_size_override("font_size", 14)
			bp_desc.add_theme_color_override("font_color", Color(0.80, 0.90, 0.92))
			bp_info.add_child(bp_desc)
			bp_row.add_child(bp_info)
			var bp_btn := Button.new()
			bp_btn.custom_minimum_size = Vector2(150, 44)
			bp_btn.text = "%s ✦%d" % [LocaleManager.t("ui.upgrade.unlock_blueprint", "Unlock"), bp_cost]
			bp_btn.disabled = total_avail < bp_cost
			bp_btn.pressed.connect(func():
				if GameState.unlock_blueprint(wid):
					AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
					_rebuild_rows()
			)
			bp_row.add_child(bp_btn)
			bp_btn.focus_entered.connect(func():
				if _scroll != null and is_instance_valid(bp_row):
					_scroll.ensure_control_visible(bp_row)
			)
			if not bp_btn.disabled and _first_btn == null:
				_first_btn = bp_btn
			_list_box.add_child(bp_row)
	if visible:
		_focus_first()
