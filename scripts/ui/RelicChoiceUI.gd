class_name RelicChoiceUI
extends CanvasLayer

signal relic_chosen(relic_id: String)
signal relic_replaced(old_id: String, new_id: String)
signal relic_salvaged

var _title_lbl: Label
var _cards_row: HBoxContainer
var _first_button: Button = null
var _last_choices: Array = []


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	LocaleManager.locale_changed.connect(func(_l):
		if visible and not _last_choices.is_empty():
			open_choices(_last_choices)
	)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.05, 0.09, 0.78)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 30)
	center.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.text = LocaleManager.t("ui.relic.title", "CHOOSE A SPIRIT RELIC")
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.78))
	vbox.add_child(_title_lbl)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 28)
	vbox.add_child(_cards_row)

	var hint_lbl := Label.new()
	hint_lbl.text = LocaleManager.t("ui.common.hint_choose", "Move: Select  •  A / Enter: Confirm")
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.88, 0.80))
	vbox.add_child(hint_lbl)


func open_choices(choices: Array) -> void:
	_last_choices = choices.duplicate()
	_title_lbl.text = LocaleManager.t("ui.relic.title", "CHOOSE A SPIRIT RELIC")
	for c in _cards_row.get_children():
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

		# Clear crimson trade-off badge for risk-reward relics
		var fx: Dictionary = r.get("effects", {})
		var downsides: Array[String] = []
		if float(fx.get("max_hp_mult", 0.0)) < 0.0:
			downsides.append(LocaleManager.tf("ui.relic.downside_hp_fmt", [int(round(absf(float(fx["max_hp_mult"])) * 100.0))], "-%d%% Max HP"))
		if float(fx.get("damage_taken_mult", 0.0)) > 0.0:
			downsides.append(LocaleManager.tf("ui.relic.downside_dmg_taken_fmt", [int(round(float(fx["damage_taken_mult"]) * 100.0))], "+%d%% Dmg Taken"))
		if not downsides.is_empty():
			var dl := Label.new()
			dl.text = "⚠ " + "  ·  ".join(downsides)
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

	visible = true
	if _first_button != null:
		_first_button.call_deferred("grab_focus")


func _open_replace_view(new_relic_id: String) -> void:
	_title_lbl.text = LocaleManager.t("ui.relic.full_title", "RELIC SLOTS FULL (6/6) — REPLACE OR SALVAGE")
	for c in _cards_row.get_children():
		c.queue_free()
	_first_button = null

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 380)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.10, 0.16, 0.96)
	st.border_color = Color(1.0, 0.82, 0.42, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	for owned in GameState.relics:
		var oid := String((owned as Dictionary).get("id", ""))
		var rar := String((owned as Dictionary).get("rarity", "common")).to_lower()
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 40)
		b.text = "⇄  %s" % LocaleManager.entity_field("relics", oid, "name", String((owned as Dictionary).get("name", oid)))
		b.add_theme_color_override("font_color", GameState.get_rarity_color(rar))
		b.pressed.connect(func():
			AudioManager.play_sfx("relic_select", -2.0, 0.04)
			visible = false
			relic_replaced.emit(oid, new_relic_id)
		)
		vb.add_child(b)
		if _first_button == null:
			_first_button = b

	var salv_btn := Button.new()
	salv_btn.custom_minimum_size = Vector2(0, 46)
	salv_btn.text = LocaleManager.t("ui.relic.salvage", "Salvage New Relic (+60 Motes & +1 Scroll)")
	salv_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	salv_btn.pressed.connect(func():
		AudioManager.play_sfx("streak_bonus", -1.5, 0.04)
		visible = false
		relic_salvaged.emit()
	)
	vb.add_child(salv_btn)
	if _first_button == null:
		_first_button = salv_btn

	_cards_row.add_child(panel)
	_first_button.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") and _first_button != null:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not (focused is Button):
			_first_button.grab_focus()
			get_viewport().set_input_as_handled()
