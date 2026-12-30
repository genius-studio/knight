class_name MerchantUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _motes_lbl: Label
var _close_btn: Button
var _hint_lbl: Label
var _relic_sold: bool = false
var _scroll_sold: bool = false
var _flask_sold: bool = false
var _weapon_upgraded_this_act: bool = false

var _selected_row_key: String = ""
var _selected_row_idx: int = 0
var _row_buttons: Array[Button] = []
var _row_keys: Array[String] = []
var _row_nodes: Array[Control] = []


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
	bg.color = Color(0.015, 0.045, 0.09, 0.78)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 740)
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
	_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	_close_btn.custom_minimum_size = Vector2(180, 44)
	_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "close_btn" })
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


func reset_stock() -> void:
	_relic_sold = false
	_scroll_sold = false
	_flask_sold = false
	_weapon_upgraded_this_act = false


func open_shop() -> void:
	_selected_row_key = ""
	_selected_row_idx = 0
	_rebuild()
	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "open" })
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
	for i in range(_row_buttons.size()):
		var b := _row_buttons[i]
		b.focus_neighbor_top = _row_buttons[i - 1].get_path() if i > 0 else _row_buttons[0].get_path()
		b.focus_neighbor_bottom = _row_buttons[i + 1].get_path() if i + 1 < _row_buttons.size() else _close_btn.get_path()
	if not _row_buttons.is_empty():
		_close_btn.focus_neighbor_top = _row_buttons[_row_buttons.size() - 1].get_path()
		_close_btn.focus_neighbor_bottom = _close_btn.get_path()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "cancel" })
		visible = false
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "focus_rescue" })
			_restore_focus(false)
			get_viewport().set_input_as_handled()


func _rebuild() -> void:
	_title_lbl.text = LocaleManager.t("ui.merchant.title", "WANDERING MERCHANT")
	_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	_row_buttons.clear()
	_row_keys.clear()
	_row_nodes.clear()

	# Strictly spends RUN motes (preserves permanent Sanctuary Bank!) with Merchant Favor discount
	var avail := GameState.run_motes
	var disc := float(GameState.get_stat_modifiers().get("merchant_discount_mult", 1.0))
	_motes_lbl.text = LocaleManager.tf("ui.merchant.motes_fmt", [avail, GameState.bank_motes])

	# Late-game mote sink 1: Upgrade Active Weapon Tier (+ / ++ / S), capped to 1 upgrade per Act!
	var max_tier_for_act := mini(3, maxi(1, GameState.depth))
	if not _weapon_upgraded_this_act and GameState.current_weapon_tier < max_tier_for_act:
		var up_cost := maxi(10, int(round(float(45 + GameState.current_weapon_tier * 25) * disc)))
		var cur_w := GameState.get_active_weapon()
		var cur_wid := String(cur_w.get("id", "luminous_nail"))
		var base_name := LocaleManager.entity_field("weapons", cur_wid, "name", String(cur_w.get("name", "")))
		var cur_name := base_name + GameState.get_weapon_tier_suffix(GameState.current_weapon_tier)
		var next_name := base_name + GameState.get_weapon_tier_suffix(GameState.current_weapon_tier + 1)
		var next_rar := "rare" if GameState.current_weapon_tier == 0 else ("epic" if GameState.current_weapon_tier == 1 else "legendary")
		_add_row(
			"upgrade_weapon",
			LocaleManager.tf("ui.merchant.upgrade_weapon_name", [cur_name, next_name], "Upgrade: %s → %s"),
			LocaleManager.t("ui.merchant.upgrade_weapon_desc", "Boosts active weapon damage by +14% and advances tier (max 1 per Act)."),
			GameState.get_rarity_color(next_rar),
			up_cost,
			avail >= up_cost,
			func():
				if _spend_run_motes(up_cost):
					_weapon_upgraded_this_act = true
					GameState.upgrade_active_weapon_tier()
					AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
					DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "upgrade_weapon" })
					_rebuild()
		)

	# Late-game mote sink 2: Reforge Active Weapon Affix
	var reforge_cost := maxi(10, int(round(35.0 * disc)))
	_add_row(
		"reforge_affix",
		LocaleManager.t("ui.merchant.reforge_name", "Reforge Weapon Affix"),
		LocaleManager.t("ui.merchant.reforge_desc", "Reroll a fresh combat affix onto your currently equipped weapon."),
		GameState.get_rarity_color("rare"),
		reforge_cost,
		avail >= reforge_cost,
		func():
			if _spend_run_motes(reforge_cost):
				var cur_w := GameState.get_active_weapon()
				var salt := int(Time.get_ticks_msec()) & 0xFFFF
				var new_affix := GameState.roll_affix_for_seed(salt)
				if new_affix == GameState.current_weapon_affix and DataLoader.affixes.size() > 1:
					new_affix = GameState.roll_affix_for_seed(salt + 1)
				GameState.equip_weapon(String(cur_w.get("id", "luminous_nail")), new_affix, GameState.current_weapon_tier)
				AudioManager.play_sfx("weapon_equip", -2.0, 0.05)
				DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "reforge_affix" })
				_rebuild()
	)

	if not _relic_sold:
		var rc := maxi(10, int(round(50.0 * disc)))
		_add_row("buy_relic", LocaleManager.t("ui.merchant.item_relic_name"), LocaleManager.t("ui.merchant.item_relic_desc"), GameState.get_rarity_color("uncommon"), rc, avail >= rc, func():
			if _spend_run_motes(rc):
				if GameState.is_relics_full():
					GameState.salvage_relic_reward()
				else:
					var pick := GameState.pick_relic_choices(1)
					if not pick.is_empty():
						GameState.add_relic(String(pick[0]["id"]))
				_relic_sold = true
				AudioManager.play_sfx("relic_select", -2.0, 0.04)
				DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "buy_relic" })
				_rebuild()
		)

	if not _scroll_sold:
		var sc := maxi(15, int(round(80.0 * disc)))
		_add_row("buy_scroll", LocaleManager.t("ui.merchant.item_scroll_name"), LocaleManager.t("ui.merchant.item_scroll_desc"), GameState.get_rarity_color("epic"), sc, avail >= sc, func():
			if _spend_run_motes(sc):
				GameState.add_scroll("brutality")
				GameState.add_scroll("tactics")
				GameState.add_scroll("survival")
				_scroll_sold = true
				AudioManager.play_sfx("scroll_pickup", -2.0, 0.04)
				DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "buy_scroll" })
				_rebuild()
		)

	if not _flask_sold:
		var fc := maxi(10, int(round(60.0 * disc)))
		_add_row("buy_flask", LocaleManager.t("ui.merchant.item_flask_name"), LocaleManager.t("ui.merchant.item_flask_desc"), GameState.get_rarity_color("rare"), fc, avail >= fc, func():
			if _spend_run_motes(fc):
				GameState.run_bonus_flasks += 1
				GameState.max_flasks = GameState.get_stat_modifiers()["max_flasks"]
				GameState.flasks += 1
				GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
				_flask_sold = true
				AudioManager.play_sfx("heal_flask", -2.0, 0.04)
				DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "buy_flask" })
				_rebuild()
		)

	var offer_tier := mini(2, maxi(0, GameState.depth - 1))
	var offer_rar := "uncommon" if offer_tier == 0 else ("rare" if offer_tier == 1 else "epic")
	var offer_mult: float = GameState.WEAPON_TIER_DMG_MULT[offer_tier]
	for w_idx in range(DataLoader.weapons.size()):
		var w: Dictionary = DataLoader.weapons[w_idx]
		var wid := String(w["id"])
		if wid == GameState.current_weapon_id or wid == GameState.secondary_weapon_id or not GameState.is_weapon_unlocked(wid):
			continue
		var cost := maxi(10, int(round(float(w.get("cost", 55)) * disc)))
		var salt := w_idx * 17 + cost
		var affix_id := GameState.roll_affix_for_seed(salt)
		for _try in range(DataLoader.affixes.size()):
			var redundant := (affix_id == "shield_piercer" and bool(w.get("breaks_shields", false))) or (affix_id == "serrated_bleed" and bool(w.get("innate_bleed", false)))
			if not redundant:
				break
			salt += 1
			affix_id = GameState.roll_affix_for_seed(salt)
		var affix_label := ("[%s] " % LocaleManager.t("affixes." + affix_id, affix_id)) if affix_id != "" else ""
		var w_name := LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", ""))) + GameState.get_weapon_tier_suffix(offer_tier)
		var w_combo: Array = w.get("combo_damages", [18, 22, 29])
		var d_min := int(round(float(w_combo[0]) * offer_mult))
		var d_max := int(round(float(w_combo[w_combo.size() - 1]) * offer_mult))
		var spd := "%.1f/s" % (1.0 / maxf(float(w.get("cooldown", 0.32)), 0.1))
		var rng_pct := int(round(float(w.get("range_mult", 1.0)) * 100.0))
		var stat_line := LocaleManager.tf("ui.merchant.weapon_stats_fmt", [d_min, d_max, spd, rng_pct], "DMG %d-%d  •  SPD %s  •  RNG %d%%")
		var w_desc := stat_line + "\n" + LocaleManager.entity_field("weapons", wid, "desc", String(w.get("description", "")))
		_add_row("weapon_" + wid, LocaleManager.t("ui.merchant.weapon_prefix", "Weapon: ") + affix_label + w_name, w_desc, GameState.get_rarity_color(offer_rar), cost, avail >= cost, func():
			if _spend_run_motes(cost):
				GameState.equip_weapon(wid, affix_id, offer_tier)
				AudioManager.play_sfx("weapon_equip", -2.0, 0.04)
				DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "buy", "item_id": "weapon_" + wid })
				_rebuild()
		)

	_wire_focus_neighbors()
	if visible:
		_restore_focus(false)


func _spend_run_motes(cost: int) -> bool:
	if GameState.run_motes < cost:
		return false
	GameState.run_motes -= cost
	GameState.motes_changed.emit(GameState.run_motes, GameState.bank_motes)
	return true


func _add_row(row_key: String, title: String, desc: String, col: Color, cost: int, can_buy: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nl := Label.new()
	nl.text = title
	nl.add_theme_font_size_override("font_size", 19)
	nl.add_theme_color_override("font_color", col if can_buy else col.lerp(Color(0.45, 0.50, 0.56), 0.45))
	info.add_child(nl)
	var dl := Label.new()
	dl.text = desc
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", 14)
	dl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.94) if can_buy else Color(0.62, 0.68, 0.72))
	info.add_child(dl)
	row.add_child(info)

	var row_idx := _row_buttons.size()
	var btn := Button.new()
	btn.text = "✦ %d" % cost
	btn.custom_minimum_size = Vector2(130, 42)
	btn.disabled = false
	btn.focus_mode = Control.FOCUS_ALL
	if not can_buy:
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
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_move", -7.5, 0.0, 0.82)
			_pulse_motes_label()
			DebugLogger.log_event("ui_modal", { "modal": "merchant", "action": "denied_unaffordable", "item_id": row_key })
		)
	else:
		btn.pressed.connect(cb)

	btn.focus_entered.connect(func():
		_selected_row_key = row_key
		_selected_row_idx = row_idx
		_ensure_row_visible(row)
	)
	row.add_child(btn)
	_list_box.add_child(row)
	_row_buttons.append(btn)
	_row_keys.append(row_key)
	_row_nodes.append(row)
