class_name MerchantUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _list_box: VBoxContainer
var _motes_lbl: Label
var _close_btn: Button
var _relic_sold: bool = false
var _scroll_sold: bool = false
var _flask_sold: bool = false


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible:
			_rebuild()
		else:
			_title_lbl.text = LocaleManager.t("ui.merchant.title", "WANDERING MERCHANT")
			_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.045, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 490)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.18, 0.96)
	st.border_color = Color(0.86, 0.72, 0.42, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 34
	st.content_margin_right = 34
	st.content_margin_top = 28
	st.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = LocaleManager.t("ui.merchant.title", "WANDERING MERCHANT")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	vb.add_child(_title_lbl)

	_motes_lbl = Label.new()
	_motes_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motes_lbl.add_theme_font_size_override("font_size", 18)
	_motes_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	vb.add_child(_motes_lbl)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 14)
	_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_list_box)

	_close_btn = Button.new()
	_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	_close_btn.custom_minimum_size = Vector2(180, 44)
	_close_btn.pressed.connect(func():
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


func reset_stock() -> void:
	_relic_sold = false
	_scroll_sold = false
	_flask_sold = false


func open_shop() -> void:
	_rebuild()
	visible = true
	_close_btn.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	_title_lbl.text = LocaleManager.t("ui.merchant.title", "WANDERING MERCHANT")
	_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	for c in _list_box.get_children():
		c.queue_free()
	# Strictly spends RUN motes (preserves permanent Sanctuary Bank!)
	var avail := GameState.run_motes
	_motes_lbl.text = LocaleManager.tf("ui.merchant.motes_fmt", [avail, GameState.bank_motes])

	if not _relic_sold:
		var rc := 50
		_add_row(LocaleManager.t("ui.merchant.item_relic_name"), LocaleManager.t("ui.merchant.item_relic_desc"), Color("#5ef2ff"), rc, avail >= rc, func():
			if _spend_run_motes(rc):
				var pick := GameState.pick_relic_choices(1)
				if not pick.is_empty():
					GameState.add_relic(String(pick[0]["id"]))
				_relic_sold = true
				AudioManager.play_sfx("relic_select", -2.0, 0.04)
				_rebuild()
		)

	if not _scroll_sold:
		var sc := 45
		_add_row(LocaleManager.t("ui.merchant.item_scroll_name"), LocaleManager.t("ui.merchant.item_scroll_desc"), Color("#c99cff"), sc, avail >= sc, func():
			if _spend_run_motes(sc):
				GameState.add_scroll("brutality")
				GameState.add_scroll("tactics")
				GameState.add_scroll("survival")
				_scroll_sold = true
				AudioManager.play_sfx("scroll_pickup", -2.0, 0.04)
				_rebuild()
		)

	if not _flask_sold:
		var fc := 60
		_add_row(LocaleManager.t("ui.merchant.item_flask_name"), LocaleManager.t("ui.merchant.item_flask_desc"), Color("#7dffb3"), fc, avail >= fc, func():
			if _spend_run_motes(fc):
				GameState.run_bonus_flasks += 1
				GameState.max_flasks = GameState.get_stat_modifiers()["max_flasks"]
				GameState.flasks += 1
				GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
				_flask_sold = true
				AudioManager.play_sfx("heal_flask", -2.0, 0.04)
				_rebuild()
		)

	for w_idx in range(DataLoader.weapons.size()):
		var w: Dictionary = DataLoader.weapons[w_idx]
		var wid := String(w["id"])
		if wid == GameState.current_weapon_id or wid == GameState.secondary_weapon_id or not GameState.is_weapon_unlocked(wid):
			continue
		var cost := int(w.get("cost", 55))
		var salt := w_idx * 17 + cost
		var affix_id := GameState.roll_affix_for_seed(salt)
		for _try in range(DataLoader.affixes.size()):
			var redundant := (affix_id == "shield_piercer" and bool(w.get("breaks_shields", false))) or (affix_id == "serrated_bleed" and bool(w.get("innate_bleed", false)))
			if not redundant:
				break
			salt += 1
			affix_id = GameState.roll_affix_for_seed(salt)
		var affix_label := ("[%s] " % LocaleManager.t("affixes." + affix_id, affix_id)) if affix_id != "" else ""
		var w_name := LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", "")))
		var w_desc := LocaleManager.entity_field("weapons", wid, "desc", String(w.get("description", "")))
		_add_row(LocaleManager.t("ui.merchant.weapon_prefix", "Weapon: ") + affix_label + w_name, w_desc, Color(String(w.get("color", "#64f8ff"))), cost, avail >= cost, func():
			if _spend_run_motes(cost):
				GameState.equip_weapon(wid, affix_id)
				AudioManager.play_sfx("weapon_equip", -2.0, 0.04)
				_rebuild()
		)


func _spend_run_motes(cost: int) -> bool:
	if GameState.run_motes < cost:
		return false
	GameState.run_motes -= cost
	GameState.motes_changed.emit(GameState.run_motes, GameState.bank_motes)
	return true


func _add_row(title: String, desc: String, col: Color, cost: int, can_buy: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nl := Label.new()
	nl.text = title
	nl.add_theme_font_size_override("font_size", 19)
	nl.add_theme_color_override("font_color", col)
	info.add_child(nl)
	var dl := Label.new()
	dl.text = desc
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", 14)
	dl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.94))
	info.add_child(dl)
	row.add_child(info)
	var btn := Button.new()
	btn.text = "✦ %d" % cost
	btn.custom_minimum_size = Vector2(130, 42)
	btn.disabled = not can_buy
	btn.pressed.connect(cb)
	row.add_child(btn)
	_list_box.add_child(row)
