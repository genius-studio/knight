class_name MerchantUI
extends CanvasLayer

signal closed

var _title_lbl: Label
var _scroll: ScrollContainer
var _list_box: VBoxContainer
var _first_btn: Button = null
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


func _rebuild() -> void:
	_title_lbl.text = LocaleManager.t("ui.merchant.title", "WANDERING MERCHANT")
	_close_btn.text = LocaleManager.t("ui.merchant.leave", "Leave")
	for c in _list_box.get_children():
		c.queue_free()
	_first_btn = null
	# Strictly spends RUN motes (preserves permanent Sanctuary Bank!)
	var avail := GameState.run_motes
	_motes_lbl.text = LocaleManager.tf("ui.merchant.motes_fmt", [avail, GameState.bank_motes])

	# Late-game mote sink 1: Upgrade Active Weapon Tier (+ / ++ / S)
	if GameState.current_weapon_tier < 3:
		var up_cost := 45 + GameState.current_weapon_tier * 25
		var cur_w := GameState.get_active_weapon()
		var cur_wid := String(cur_w.get("id", "luminous_nail"))
		var base_name := LocaleManager.entity_field("weapons", cur_wid, "name", String(cur_w.get("name", "")))
		var cur_name := base_name + GameState.get_weapon_tier_suffix(GameState.current_weapon_tier)
		var next_name := base_name + GameState.get_weapon_tier_suffix(GameState.current_weapon_tier + 1)
		var next_rar := "rare" if GameState.current_weapon_tier == 0 else ("epic" if GameState.current_weapon_tier == 1 else "legendary")
		_add_row(
			LocaleManager.tf("ui.merchant.upgrade_weapon_name", [cur_name, next_name], "Upgrade: %s → %s"),
			LocaleManager.t("ui.merchant.upgrade_weapon_desc", "Boosts active weapon damage by +18–20% and advances tier."),
			GameState.get_rarity_color(next_rar),
			up_cost,
			avail >= up_cost,
			func():
				if _spend_run_motes(up_cost):
					GameState.upgrade_active_weapon_tier()
					AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
					_rebuild()
		)

	# Late-game mote sink 2: Reforge Active Weapon Affix
	var reforge_cost := 35
	_add_row(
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
				_rebuild()
	)

	if not _relic_sold:
		var rc := 50
		_add_row(LocaleManager.t("ui.merchant.item_relic_name"), LocaleManager.t("ui.merchant.item_relic_desc"), GameState.get_rarity_color("uncommon"), rc, avail >= rc, func():
			if _spend_run_motes(rc):
				if GameState.is_relics_full():
					GameState.salvage_relic_reward()
				else:
					var pick := GameState.pick_relic_choices(1)
					if not pick.is_empty():
						GameState.add_relic(String(pick[0]["id"]))
				_relic_sold = true
				AudioManager.play_sfx("relic_select", -2.0, 0.04)
				_rebuild()
		)

	if not _scroll_sold:
		var sc := 45
		_add_row(LocaleManager.t("ui.merchant.item_scroll_name"), LocaleManager.t("ui.merchant.item_scroll_desc"), GameState.get_rarity_color("epic"), sc, avail >= sc, func():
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
		_add_row(LocaleManager.t("ui.merchant.item_flask_name"), LocaleManager.t("ui.merchant.item_flask_desc"), GameState.get_rarity_color("rare"), fc, avail >= fc, func():
			if _spend_run_motes(fc):
				GameState.run_bonus_flasks += 1
				GameState.max_flasks = GameState.get_stat_modifiers()["max_flasks"]
				GameState.flasks += 1
				GameState.flasks_changed.emit(GameState.flasks, GameState.max_flasks)
				_flask_sold = true
				AudioManager.play_sfx("heal_flask", -2.0, 0.04)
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
		var w_name := LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", ""))) + GameState.get_weapon_tier_suffix(offer_tier)
		var w_combo: Array = w.get("combo_damages", [18, 22, 29])
		var d_min := int(round(float(w_combo[0]) * offer_mult))
		var d_max := int(round(float(w_combo[w_combo.size() - 1]) * offer_mult))
		var spd := "%.1f/s" % (1.0 / maxf(float(w.get("cooldown", 0.32)), 0.1))
		var rng_pct := int(round(float(w.get("range_mult", 1.0)) * 100.0))
		var stat_line := LocaleManager.tf("ui.merchant.weapon_stats_fmt", [d_min, d_max, spd, rng_pct], "DMG %d-%d  •  SPD %s  •  RNG %d%%")
		var w_desc := stat_line + "\n" + LocaleManager.entity_field("weapons", wid, "desc", String(w.get("description", "")))
		_add_row(LocaleManager.t("ui.merchant.weapon_prefix", "Weapon: ") + affix_label + w_name, w_desc, GameState.get_rarity_color(offer_rar), cost, avail >= cost, func():
			if _spend_run_motes(cost):
				GameState.equip_weapon(wid, affix_id, offer_tier)
				AudioManager.play_sfx("weapon_equip", -2.0, 0.04)
				_rebuild()
		)
	if visible:
		_focus_first()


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
	btn.focus_entered.connect(func():
		if _scroll != null and is_instance_valid(row):
			_scroll.ensure_control_visible(row)
	)
	if can_buy and _first_btn == null:
		_first_btn = btn
	row.add_child(btn)
	_list_box.add_child(row)
