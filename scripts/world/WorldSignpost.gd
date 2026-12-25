class_name WorldSignpost
extends Node2D

var hint_key: String = "combat_basics"
var _panel: PanelContainer
var _label: Label
var _player_ref: Node2D = null
var _hide_for_title: bool = false


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(-175, -62)
	_panel.custom_minimum_size = Vector2(350, 50)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.07, 0.12, 0.72)
	st.border_color = Color(0.42, 0.92, 0.88, 0.42)
	st.set_border_width_all(1)
	st.set_corner_radius_all(10)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(0.88, 0.99, 0.96, 0.94))
	_panel.add_child(_label)
	InputDeviceTracker.device_changed.connect(func(_d): _update_text())
	LocaleManager.locale_changed.connect(func(_l): _update_text())
	_update_text()


func set_title_hidden(hidden: bool) -> void:
	_hide_for_title = hidden
	if hidden:
		modulate.a = 0.0


func _process(_delta: float) -> void:
	if _hide_for_title:
		modulate.a = 0.0
		return
	if _player_ref == null:
		_player_ref = get_tree().get_first_node_in_group("player") as Node2D
	if _player_ref != null:
		var d := absf(_player_ref.global_position.x - global_position.x)
		var vet_scale := 0.50 if GameState.is_onboarding_complete() else 1.0
		modulate.a = clampf(1.0 - (d - 160.0) / 220.0, 0.0, 1.0) * vet_scale
	else:
		modulate.a = 0.9


func _update_text() -> void:
	var t := InputDeviceTracker
	if hint_key == "combat_basics":
		_label.text = LocaleManager.tf("ui.signposts.combat_basics", [t.get_prompt("attack"), t.get_prompt("pogo"), t.get_prompt("dash")])
	elif hint_key == "wall_jump_parry":
		_label.text = LocaleManager.tf("ui.signposts.wall_jump_parry", [t.get_prompt("jump"), t.get_prompt("attack"), t.get_prompt("swap_weapon")])
	else:
		_label.text = LocaleManager.tf("ui.signposts.spells_basics", [t.get_prompt("skill"), t.get_prompt("skill"), t.get_prompt("skill"), t.get_prompt("heal")])
