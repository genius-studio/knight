class_name RelicChoiceUI
extends CanvasLayer

signal relic_chosen(relic_id: String)
signal relic_replaced(old_id: String, new_id: String)
signal relic_salvaged
signal cancelled

var _title_lbl: Label
var _cards_row: HBoxContainer
var _close_btn: Button
var _hint_lbl: Label
var _first_button: Button = null
var _replace_scroll: ScrollContainer = null
var _last_choices: Array = []
var _in_replace_view: bool = false
var _open_ms: int = 0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible and not _last_choices.is_empty():
			open_choices(_last_choices)
	)
	InputDeviceTracker.device_changed.connect(func(_d):
		if _hint_lbl != null:
			_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.05, 0.09, 0.80)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 24)
	center.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.text = LocaleManager.t("ui.relic.title", "CHOOSE A SPIRIT RELIC")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 34)
	_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.78))
	vbox.add_child(_title_lbl)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 26)
	vbox.add_child(_cards_row)

	var close_wrap := CenterContainer.new()
	vbox.add_child(close_wrap)
	_close_btn = Button.new()
	_close_btn.text = LocaleManager.t("ui.relic.cancel_btn", "Leave for Now")
	_close_btn.custom_minimum_size = Vector2(220, 40)
	_close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "cancel" })
		visible = false
		cancelled.emit()
	)
	close_wrap.add_child(_close_btn)

	_hint_lbl = Label.new()
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 14)
	_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 0.80))
	vbox.add_child(_hint_lbl)


func _build_downside_text(r: Dictionary) -> String:
	var fx: Dictionary = r.get("effects", {})
	var downsides: Array[String] = []
	if float(fx.get("max_hp_mult", 0.0)) < 0.0:
		downsides.append(LocaleManager.tf("ui.relic.downside_hp_fmt", [int(round(absf(float(fx["max_hp_mult"])) * 100.0))], "-%d%% Max HP"))
	if float(fx.get("damage_taken_mult", 0.0)) > 0.0:
		downsides.append(LocaleManager.tf("ui.relic.downside_dmg_taken_fmt", [int(round(float(fx["damage_taken_mult"]) * 100.0))], "+%d%% Dmg Taken"))
	return "⚠ " + "  ·  ".join(downsides) if not downsides.is_empty() else ""


func open_choices(choices: Array) -> void:
	_open_ms = Time.get_ticks_msec()
	_last_choices = choices.duplicate()
	_in_replace_view = false
	_replace_scroll = null
	_title_lbl.text = LocaleManager.t("ui.relic.title", "CHOOSE A SPIRIT RELIC")
	_close_btn.text = LocaleManager.t("ui.relic.cancel_btn", "Leave for Now")
	_close_btn.visible = true
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	for c in _cards_row.get_children():
		_cards_row.remove_child(c)
		c.queue_free()
	_first_button = null

	var buttons: Array[Button] = []
	for r in choices:
		var rid := String(r["id"])
		var rar_key := String(r.get("rarity", "common")).to_lower()
		var col := GameState.get_rarity_color(rar_key)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(300, 360)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.04, 0.11, 0.17, 0.95)
		st.border_color = col
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.content_margin_left = 24
		st.content_margin_right = 24
		st.content_margin_top = 24
		st.content_margin_bottom = 22
		card.add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 12)
		card.add_child(vb)

		var rarity := Label.new()
		rarity.text = LocaleManager.t("ui.relic.rarity_" + rar_key, rar_key.to_upper())
		rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rarity.add_theme_font_size_override("font_size", 14)
		rarity.add_theme_color_override("font_color", col)
		vb.add_child(rarity)

		var name_lbl := Label.new()
		name_lbl.text = LocaleManager.entity_field("relics", rid, "name", String(r.get("name", "Relic")))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.add_theme_color_override("font_color", Color(0.96, 1.0, 1.0))
		vb.add_child(name_lbl)

		var desc := Label.new()
		desc.text = LocaleManager.entity_field("relics", rid, "desc", String(r.get("description", "")))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(240, 100)
		desc.add_theme_font_size_override("font_size", 16)
		desc.add_theme_color_override("font_color", Color(0.84, 0.92, 0.94))
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(desc)

		var down_txt := _build_downside_text(r)
		if down_txt != "":
			var dl := Label.new()
			dl.text = down_txt
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.48))
			vb.add_child(dl)

		var btn := Button.new()
		btn.text = LocaleManager.t("ui.relic.replace_btn", "Replace / Salvage") if GameState.is_relics_full() else LocaleManager.t("ui.relic.bind", "Bind Relic")
		btn.custom_minimum_size = Vector2(0, 44)
		btn.pressed.connect(func():
			AudioManager.play_sfx("relic_select", -2.0, 0.03)
			if GameState.is_relics_full():
				_open_replace_view(rid)
			else:
				DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "choose", "item_id": rid })
				visible = false
				relic_chosen.emit(rid)
		)
		vb.add_child(btn)
		buttons.append(btn)
		if _first_button == null:
			_first_button = btn
		_cards_row.add_child(card)

	for i in range(buttons.size()):
		if i > 0:
			buttons[i].focus_neighbor_left = buttons[i - 1].get_path()
		if i + 1 < buttons.size():
			buttons[i].focus_neighbor_right = buttons[i + 1].get_path()
		buttons[i].focus_neighbor_bottom = _close_btn.get_path()
	if not buttons.is_empty():
		_close_btn.focus_neighbor_top = buttons[0].get_path()

	visible = true
	DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "open" })
	if _first_button != null:
		_first_button.grab_focus()


func _open_replace_view(new_relic_id: String) -> void:
	_in_replace_view = true
	_close_btn.visible = false
	_title_lbl.text = LocaleManager.t("ui.relic.full_title", "RELIC SLOTS FULL (6/6) — REPLACE OR SALVAGE")
	_hint_lbl.text = InputDeviceTracker.get_modal_hint()
	for c in _cards_row.get_children():
		_cards_row.remove_child(c)
		c.queue_free()
	_first_button = null

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 470)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.16, 0.96)
	st.border_color = Color(1.0, 0.82, 0.42, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", st)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	# Incoming NEW Relic full effect banner for clear side-by-side comparison
	var nr := DataLoader.get_relic(new_relic_id)
	var nrar := String(nr.get("rarity", "common")).to_lower()
	var ncol := GameState.get_rarity_color(nrar)
	var new_banner := PanelContainer.new()
	var nst := StyleBoxFlat.new()
	nst.bg_color = Color(0.06, 0.14, 0.22, 0.96)
	nst.border_color = ncol
	nst.set_border_width_all(2)
	nst.set_corner_radius_all(6)
	nst.content_margin_left = 16
	nst.content_margin_right = 16
	nst.content_margin_top = 10
	nst.content_margin_bottom = 10
	new_banner.add_theme_stylebox_override("panel", nst)
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 3)
	var n_hdr := Label.new()
	n_hdr.text = "✦ %s [%s] — %s" % [
		LocaleManager.t("ui.relic.new_label", "NEW"),
		LocaleManager.t("ui.relic.rarity_" + nrar, nrar.to_upper()),
		LocaleManager.entity_field("relics", new_relic_id, "name", new_relic_id),
	]
	n_hdr.add_theme_font_size_override("font_size", 18)
	n_hdr.add_theme_color_override("font_color", ncol)
	nvb.add_child(n_hdr)
	var n_desc := Label.new()
	n_desc.text = LocaleManager.entity_field("relics", new_relic_id, "desc", String(nr.get("description", "")))
	n_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n_desc.add_theme_font_size_override("font_size", 14)
	n_desc.add_theme_color_override("font_color", Color(0.90, 0.96, 0.98))
	nvb.add_child(n_desc)
	var n_down := _build_downside_text(nr)
	if n_down != "":
		var ndl := Label.new()
		ndl.text = n_down
		ndl.add_theme_font_size_override("font_size", 12)
		ndl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.48))
		nvb.add_child(ndl)
	new_banner.add_child(nvb)
	vb.add_child(new_banner)

	# Scrollable list of owned relics showing FULL effects & downsides
	_replace_scroll = ScrollContainer.new()
	_replace_scroll.follow_focus = true
	_replace_scroll.custom_minimum_size = Vector2(760, 270)
	_replace_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_replace_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_replace_scroll)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 8)
	_replace_scroll.add_child(list_vb)

	for owned in GameState.relics:
		var od: Dictionary = owned
		var oid := String(od.get("id", ""))
		var rar := String(od.get("rarity", "common")).to_lower()
		var ocol := GameState.get_rarity_color(rar)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var onl := Label.new()
		onl.text = "[%s] %s" % [LocaleManager.t("ui.relic.rarity_" + rar, rar.to_upper()), LocaleManager.entity_field("relics", oid, "name", String(od.get("name", oid)))]
		onl.add_theme_font_size_override("font_size", 16)
		onl.add_theme_color_override("font_color", ocol)
		info.add_child(onl)
		var odl := Label.new()
		odl.text = LocaleManager.entity_field("relics", oid, "desc", String(od.get("description", "")))
		odl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		odl.add_theme_font_size_override("font_size", 13)
		odl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.94))
		info.add_child(odl)
		var odown := _build_downside_text(od)
		if odown != "":
			var odnl := Label.new()
			odnl.text = odown
			odnl.add_theme_font_size_override("font_size", 12)
			odnl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.48))
			info.add_child(odnl)
		row.add_child(info)

		var b := Button.new()
		b.custom_minimum_size = Vector2(132, 42)
		b.text = "⇄ " + LocaleManager.t("ui.relic.replace_one", "Replace")
		b.add_theme_color_override("font_color", ocol)
		b.pressed.connect(func():
			AudioManager.play_sfx("relic_select", -2.0, 0.04)
			visible = false
			relic_replaced.emit(oid, new_relic_id)
		)
		b.focus_entered.connect(func():
			if _replace_scroll != null and is_instance_valid(_replace_scroll) and is_instance_valid(row) and _replace_scroll.is_ancestor_of(row):
				_replace_scroll.ensure_control_visible(row)
		)
		row.add_child(b)
		list_vb.add_child(row)
		if _first_button == null:
			_first_button = b

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 14)
	var salv_btn := Button.new()
	salv_btn.custom_minimum_size = Vector2(0, 44)
	salv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salv_btn.text = LocaleManager.t("ui.relic.salvage", "Salvage New Relic (+60 Motes & +1 Scroll)")
	salv_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	salv_btn.pressed.connect(func():
		AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
		visible = false
		relic_salvaged.emit()
	)
	bottom_row.add_child(salv_btn)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(140, 44)
	back_btn.text = LocaleManager.t("ui.relic.back", "Back")
	back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		open_choices(_last_choices)
	)
	bottom_row.add_child(back_btn)
	vb.add_child(bottom_row)

	if _first_button == null:
		_first_button = salv_btn
	_cards_row.add_child(panel)
	_first_button.call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if Time.get_ticks_msec() - _open_ms < 400:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		AudioManager.play_sfx("ui_move", -4.0, 0.0)
		if _in_replace_view:
			DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "replace_back" })
			open_choices(_last_choices)
		else:
			DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "cancel" })
			visible = false
			cancelled.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not is_instance_valid(focused) or not is_ancestor_of(focused):
			if _first_button != null and is_instance_valid(_first_button):
				DebugLogger.log_event("ui_modal", { "modal": "relic_choice", "action": "focus_rescue" })
				_first_button.grab_focus()
				get_viewport().set_input_as_handled()
