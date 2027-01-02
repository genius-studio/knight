class_name GameHUD
extends CanvasLayer

var _root_ctrl: Control
var _soul_vessel: Control
var _soul_pct: float = 0.66
var _hp_fill_panel: Panel
var _hp_fill_style: StyleBoxFlat
var _rally_fill_panel: Panel
var _hp_label: Label
var _flasks_box: HBoxContainer
var _flask_hint_lbl: Label
var _motes_label: Label
var _weapon_label: Label
var _scrolls_label: Label
var _shade_gem: Panel
var _shade_hint_lbl: Label
var _streak_pill: PanelContainer
var _streak_label: Label
var _curse_banner: PanelContainer
var _curse_label: Label
var _onboarding_pill: PanelContainer
var _onboarding_lbl: Label
var _onboarding_style: StyleBoxFlat
var _onboarding_hide_tween: Tween = null
var _room_label: Label
var _boss_panel: VBoxContainer
var _boss_name_label: Label
var _boss_bg_style: StyleBoxFlat
var _boss_fill_panel: Panel
var _boss_phase_notch: ColorRect
var _boss_opening_lbl: Label
var _relics_box: HBoxContainer
var _relic_tooltip_panel: PanelContainer
var _enemy_edge_indicator: EnemyEdgeIndicator
var _relic_tooltip_title: Label
var _relic_tooltip_desc: Label
var _hurt_vignette: TextureRect
var _hurt_vig_tween: Tween = null
var _impact_flash: ColorRect
var _impact_flash_tween: Tween = null
var _prompt_pill: PanelContainer
var _prompt_label: Label
var _prompt_suppressed: bool = false
var _lore_panel: PanelContainer
var _lore_title_lbl: Label
var _lore_body_lbl: Label
var _lore_tween: Tween = null
var _alert_panel: PanelContainer
var _alert_label: Label
var _alert_tween: Tween = null
var _ascension_lbl: Label
var _controls_label: Label
var _last_depth: int = 1
var _last_room_idx: int = 0
var _last_total_rooms: int = 5
var _last_boss_active: bool = false
var _last_boss_name: String = ""
var _last_boss_hp: float = 0.0
var _last_boss_max: float = 1.0

const HP_MAX_W := 296.0
const BOSS_MAX_W := 556.0


func _ready() -> void:
	layer = 10
	_build_ui()
	GameState.hp_changed.connect(_on_hp_changed)
	GameState.rally_changed.connect(_on_rally_changed)
	GameState.soul_changed.connect(_on_soul_changed)
	GameState.energy_regen_changed.connect(func(active: bool):
		if _soul_vessel != null and _soul_vessel.has_method("set_regenerating"):
			_soul_vessel.set_regenerating(active)
	)
	GameState.flasks_changed.connect(_on_flasks_changed)
	GameState.motes_changed.connect(_on_motes_changed)
	GameState.relics_changed.connect(_on_relics_changed)
	GameState.scrolls_changed.connect(_on_scrolls_changed)
	GameState.weapon_changed.connect(_on_weapon_changed)
	GameState.streak_changed.connect(_on_streak_changed)
	GameState.curse_changed.connect(_on_curse_changed)
	GameState.one_shot_protected.connect(_on_one_shot_protected)
	GameState.shade_cloak_changed.connect(_on_shade_changed)
	GameState.room_changed.connect(_on_room_changed)
	GameState.boss_updated.connect(_on_boss_updated)
	GameState.boss_opening_changed.connect(_on_boss_opening_changed)
	GameState.ascension_changed.connect(func(_a): _refresh_all())
	GameState.pet_unlocked.connect(func(pid: String):
		show_alert(LocaleManager.tf("ui.hud.pet_unlocked_fmt", [LocaleManager.t("pets." + pid, pid)], "✦ Companion Unlocked: %s"))
	)
	GameState.onboarding_step_completed.connect(_on_onboarding_step_completed)
	InputDeviceTracker.device_changed.connect(func(_d):
		_update_controls_hint()
		_on_weapon_changed(GameState.get_active_weapon())
		_refresh_onboarding_pill()
	)
	SettingsManager.bindings_changed.connect(func():
		_update_controls_hint()
		_refresh_onboarding_pill()
	)
	LocaleManager.locale_changed.connect(func(_l): _refresh_all())
	get_viewport().size_changed.connect(func():
		if _root_ctrl != null:
			SafeAreaLayout.apply_safe_margins(_root_ctrl, get_viewport())
	)
	SafeAreaLayout.apply_safe_margins(_root_ctrl, get_viewport())
	_refresh_all()


func set_hud_visible(state: bool) -> void:
	visible = state


func set_interact_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_pill.visible = text != "" and not _prompt_suppressed and not get_tree().paused


func set_prompt_suppressed(suppressed: bool) -> void:
	_prompt_suppressed = suppressed
	if suppressed:
		_prompt_pill.visible = false
	elif _prompt_label.text != "":
		_prompt_pill.visible = true


func trigger_hurt_vignette(intensity: float) -> void:
	if _hurt_vignette == null:
		return
	if _hurt_vig_tween != null and _hurt_vig_tween.is_valid():
		_hurt_vig_tween.kill()
	_hurt_vignette.modulate = Color(1.0, 0.16, 0.24, clampf(intensity, 0.18, 0.85))
	_hurt_vig_tween = _hurt_vignette.create_tween()
	_hurt_vig_tween.tween_property(_hurt_vignette, "modulate:a", 0.0, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func trigger_impact_flash(intensity: float = 0.22, col: Color = Color(1.0, 0.98, 0.90)) -> void:
	if _impact_flash == null:
		return
	if _impact_flash_tween != null and _impact_flash_tween.is_valid():
		_impact_flash_tween.kill()
	_impact_flash.color = Color(col.r, col.g, col.b, clampf(intensity, 0.06, 0.42))
	_impact_flash_tween = _impact_flash.create_tween()
	_impact_flash_tween.tween_property(_impact_flash, "color:a", 0.0, 0.075).set_ease(Tween.EASE_OUT)


func _make_glass_style(bg: Color, border: Color, radius: int = 10, border_w: int = 2) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(radius)
	st.shadow_color = Color(0.0, 0.04, 0.09, 0.45)
	st.shadow_size = 8
	return st


func _build_ui() -> void:
	var fx_layer := Control.new()
	fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)

	# Full-screen crimson edge vignette flash scaled by hit severity (edge-to-edge even on notched displays)
	_hurt_vignette = TextureRect.new()
	_hurt_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	var vgrad := Gradient.new()
	vgrad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	vgrad.set_offset(0, 0.38)
	vgrad.set_color(1, Color(1.0, 1.0, 1.0, 0.88))
	vgrad.set_offset(1, 1.0)
	var vtex := GradientTexture2D.new()
	vtex.gradient = vgrad
	vtex.fill = GradientTexture2D.FILL_RADIAL
	vtex.fill_from = Vector2(0.5, 0.5)
	vtex.fill_to = Vector2(1.0, 0.5)
	vtex.width = 256
	vtex.height = 144
	_hurt_vignette.texture = vtex
	_hurt_vignette.modulate = Color(1.0, 0.16, 0.24, 0.0)
	fx_layer.add_child(_hurt_vignette)

	# Ultra-crisp 2-frame Impact Flash for Parry Clang, Great Slash & Desolate Dive
	_impact_flash = ColorRect.new()
	_impact_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_flash.color = Color(1.0, 0.98, 0.90, 0.0)
	fx_layer.add_child(_impact_flash)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root_ctrl = root

	# Top-left: Hollow Knight Circular SOUL Vessel + Dead Cells HP/Rally + Scrolls
	var top_left := HBoxContainer.new()
	top_left.position = Vector2(28, 22)
	top_left.add_theme_constant_override("separation", 14)
	root.add_child(top_left)

	_soul_vessel = SoulVesselWidget.new()
	_soul_vessel.custom_minimum_size = Vector2(72, 72)
	top_left.add_child(_soul_vessel)

	var vitals := VBoxContainer.new()
	vitals.add_theme_constant_override("separation", 7)
	top_left.add_child(vitals)

	var hp_bg := Panel.new()
	hp_bg.custom_minimum_size = Vector2(304, 24)
	hp_bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hp_bg.add_theme_stylebox_override("panel", _make_glass_style(Color(0.025, 0.075, 0.125, 0.84), Color(0.38, 0.88, 0.86, 0.58), 12, 2))
	vitals.add_child(hp_bg)

	_rally_fill_panel = Panel.new()
	_rally_fill_panel.position = Vector2(4, 4)
	_rally_fill_panel.size = Vector2(0, 16)
	var rst := StyleBoxFlat.new()
	rst.bg_color = Color(1.0, 0.62, 0.24, 0.92)
	rst.set_corner_radius_all(8)
	_rally_fill_panel.add_theme_stylebox_override("panel", rst)
	hp_bg.add_child(_rally_fill_panel)

	_hp_fill_panel = Panel.new()
	_hp_fill_panel.position = Vector2(4, 4)
	_hp_fill_panel.size = Vector2(HP_MAX_W, 16)
	_hp_fill_style = StyleBoxFlat.new()
	_hp_fill_style.bg_color = Color(0.38, 0.96, 0.84, 0.96)
	_hp_fill_style.set_corner_radius_all(8)
	_hp_fill_style.shadow_color = Color(0.32, 0.98, 0.86, 0.42)
	_hp_fill_style.shadow_size = 6
	_hp_fill_panel.add_theme_stylebox_override("panel", _hp_fill_style)
	hp_bg.add_child(_hp_fill_panel)

	_hp_label = Label.new()
	_hp_label.position = Vector2(12, 0)
	_hp_label.size = Vector2(280, 24)
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.add_theme_font_size_override("font_size", 15)
	_hp_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	_hp_label.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.07, 0.98))
	_hp_label.add_theme_constant_override("outline_size", 4)
	hp_bg.add_child(_hp_label)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	vitals.add_child(row1)

	_flasks_box = HBoxContainer.new()
	_flasks_box.add_theme_constant_override("separation", 6)
	row1.add_child(_flasks_box)

	_flask_hint_lbl = Label.new()
	_flask_hint_lbl.add_theme_font_size_override("font_size", 14)
	_flask_hint_lbl.add_theme_color_override("font_color", Color(0.84, 1.0, 0.90, 0.96))
	_flask_hint_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.08, 0.96))
	_flask_hint_lbl.add_theme_constant_override("outline_size", 3)
	row1.add_child(_flask_hint_lbl)

	_shade_gem = Panel.new()
	_shade_gem.custom_minimum_size = Vector2(16, 16)
	_shade_gem.add_theme_stylebox_override("panel", _make_glass_style(Color(0.62, 0.45, 1.0, 0.96), Color(0.88, 0.92, 1.0, 0.9), 8, 2))
	row1.add_child(_shade_gem)

	_shade_hint_lbl = Label.new()
	_shade_hint_lbl.add_theme_font_size_override("font_size", 14)
	_shade_hint_lbl.add_theme_color_override("font_color", Color(0.90, 0.84, 1.0, 0.96))
	_shade_hint_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.08, 0.96))
	_shade_hint_lbl.add_theme_constant_override("outline_size", 3)
	row1.add_child(_shade_hint_lbl)

	_motes_label = Label.new()
	_motes_label.add_theme_font_size_override("font_size", 16)
	_motes_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	_motes_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1, 0.92))
	_motes_label.add_theme_constant_override("outline_size", 3)
	row1.add_child(_motes_label)

	var row2_bg := PanelContainer.new()
	var r2_st := _make_glass_style(Color(0.02, 0.06, 0.12, 0.72), Color(0.58, 0.72, 0.74, 0.35), 6, 1)
	r2_st.content_margin_left = 10
	r2_st.content_margin_right = 10
	r2_st.content_margin_top = 3
	r2_st.content_margin_bottom = 3
	row2_bg.add_theme_stylebox_override("panel", r2_st)
	vitals.add_child(row2_bg)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	row2_bg.add_child(row2)

	_weapon_label = Label.new()
	_weapon_label.add_theme_font_size_override("font_size", 16)
	_weapon_label.add_theme_color_override("font_color", Color(0.64, 0.98, 1.0, 0.94))
	_weapon_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1, 0.92))
	_weapon_label.add_theme_constant_override("outline_size", 3)
	row2.add_child(_weapon_label)

	_scrolls_label = Label.new()
	_scrolls_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_scrolls_label.tooltip_text = LocaleManager.t("ui.hud.scrolls_tooltip", "Brutality (+Melee)  •  Tactics (+Spell)  •  Survival (+HP & Rally)")
	_scrolls_label.add_theme_font_size_override("font_size", 16)
	_scrolls_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.78, 0.94))
	_scrolls_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1, 0.92))
	_scrolls_label.add_theme_constant_override("outline_size", 3)
	row2.add_child(_scrolls_label)

	_ascension_lbl = Label.new()
	_ascension_lbl.visible = false
	_ascension_lbl.add_theme_font_size_override("font_size", 15)
	_ascension_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42, 0.96))
	row2.add_child(_ascension_lbl)

	# Top-right: Flawless Kill Streak & Curse Banner
	var top_right := VBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_right.offset_left = -356
	top_right.offset_right = -28
	top_right.offset_top = 24
	top_right.add_theme_constant_override("separation", 8)
	root.add_child(top_right)

	_streak_pill = PanelContainer.new()
	_streak_pill.visible = false
	var sst := _make_glass_style(Color(0.04, 0.10, 0.16, 0.86), Color(1.0, 0.86, 0.42, 0.88), 12, 2)
	sst.content_margin_left = 14
	sst.content_margin_right = 14
	sst.content_margin_top = 5
	sst.content_margin_bottom = 5
	_streak_pill.add_theme_stylebox_override("panel", sst)
	_streak_label = Label.new()
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_label.add_theme_font_size_override("font_size", 15)
	_streak_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_streak_pill.add_child(_streak_label)
	top_right.add_child(_streak_pill)

	_curse_banner = PanelContainer.new()
	_curse_banner.visible = false
	var cst := _make_glass_style(Color(0.18, 0.04, 0.24, 0.92), Color(1.0, 0.36, 0.92, 0.95), 12, 2)
	cst.content_margin_left = 14
	cst.content_margin_right = 14
	cst.content_margin_top = 6
	cst.content_margin_bottom = 6
	_curse_banner.add_theme_stylebox_override("panel", cst)
	_curse_label = Label.new()
	_curse_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_curse_label.add_theme_font_size_override("font_size", 15)
	_curse_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.96))
	_curse_banner.add_child(_curse_label)
	top_right.add_child(_curse_banner)

	var onboard_wrap := CenterContainer.new()
	onboard_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	onboard_wrap.offset_bottom = -164
	onboard_wrap.offset_top = -212
	onboard_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(onboard_wrap)

	_onboarding_pill = PanelContainer.new()
	_onboarding_pill.visible = false
	_onboarding_style = _make_glass_style(Color(0.025, 0.095, 0.16, 0.88), Color(0.46, 0.94, 0.92, 0.85), 12, 2)
	_onboarding_style.content_margin_left = 18
	_onboarding_style.content_margin_right = 18
	_onboarding_style.content_margin_top = 7
	_onboarding_style.content_margin_bottom = 7
	_onboarding_pill.add_theme_stylebox_override("panel", _onboarding_style)
	_onboarding_lbl = Label.new()
	_onboarding_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_onboarding_lbl.add_theme_font_size_override("font_size", 18)
	_onboarding_lbl.add_theme_color_override("font_color", Color(0.92, 1.0, 0.96))
	_onboarding_pill.add_child(_onboarding_lbl)
	onboard_wrap.add_child(_onboarding_pill)

	# Top-center room breadcrumb + boss bar
	var top_center := VBoxContainer.new()
	top_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_center.offset_top = 24
	top_center.alignment = BoxContainer.ALIGNMENT_CENTER
	top_center.add_theme_constant_override("separation", 12)
	root.add_child(top_center)

	_room_label = Label.new()
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_label.add_theme_font_size_override("font_size", 19)
	_room_label.add_theme_color_override("font_color", Color(0.90, 0.99, 0.97, 0.94))
	_room_label.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.12, 0.92))
	_room_label.add_theme_constant_override("outline_size", 4)
	top_center.add_child(_room_label)

	_boss_panel = VBoxContainer.new()
	_boss_panel.visible = false
	_boss_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_panel.add_theme_constant_override("separation", 6)
	top_center.add_child(_boss_panel)

	var boss_serif := LocaleManager.get_ui_font(true)
	_boss_name_label = Label.new()
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.add_theme_font_override("font", boss_serif)
	_boss_name_label.add_theme_font_size_override("font_size", 26)
	_boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.66))
	_boss_name_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.04, 0.92))
	_boss_name_label.add_theme_constant_override("outline_size", 3)
	_boss_name_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.03, 0.85))
	_boss_name_label.add_theme_constant_override("shadow_offset_x", 0)
	_boss_name_label.add_theme_constant_override("shadow_offset_y", 2)
	_boss_panel.add_child(_boss_name_label)

	var boss_wrap := CenterContainer.new()
	_boss_panel.add_child(boss_wrap)
	var boss_bg := Panel.new()
	boss_bg.custom_minimum_size = Vector2(564, 20)
	_boss_bg_style = _make_glass_style(Color(0.05, 0.03, 0.06, 0.92), Color(0.84, 0.64, 0.34, 0.90), 3, 2)
	boss_bg.add_theme_stylebox_override("panel", _boss_bg_style)
	boss_wrap.add_child(boss_bg)
	_boss_fill_panel = Panel.new()
	_boss_fill_panel.size = Vector2(BOSS_MAX_W, 12)
	_boss_fill_panel.position = Vector2(4, 4)
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.86, 0.28, 0.22, 0.96)
	bst.set_corner_radius_all(2)
	bst.shadow_color = Color(0.95, 0.42, 0.22, 0.42)
	bst.shadow_size = 6
	_boss_fill_panel.add_theme_stylebox_override("panel", bst)
	boss_bg.add_child(_boss_fill_panel)
	# Single phase notch divider aligned dynamically with the boss's actual phase transition threshold
	_boss_phase_notch = ColorRect.new()
	_boss_phase_notch.color = Color(0.96, 0.80, 0.48, 0.88)
	_boss_phase_notch.position = Vector2(4.0 + BOSS_MAX_W * 0.50 - 1.0, 2.0)
	_boss_phase_notch.size = Vector2(2.0, 16.0)
	boss_bg.add_child(_boss_phase_notch)

	_boss_opening_lbl = Label.new()
	_boss_opening_lbl.visible = false
	_boss_opening_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_opening_lbl.add_theme_font_override("font", boss_serif)
	_boss_opening_lbl.add_theme_font_size_override("font_size", 18)
	_boss_opening_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36))
	_boss_opening_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
	_boss_opening_lbl.add_theme_constant_override("outline_size", 3)
	_boss_panel.add_child(_boss_opening_lbl)

	# Bottom-center dynamic interact prompt pill
	var prompt_wrap := CenterContainer.new()
	prompt_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_wrap.offset_bottom = -96
	prompt_wrap.offset_top = -148
	root.add_child(prompt_wrap)

	_prompt_pill = PanelContainer.new()
	_prompt_pill.visible = false
	var pill_style := _make_glass_style(Color(0.025, 0.10, 0.16, 0.88), Color(0.45, 0.98, 0.90, 0.88), 16, 2)
	pill_style.content_margin_left = 22
	pill_style.content_margin_right = 22
	pill_style.content_margin_top = 8
	pill_style.content_margin_bottom = 8
	_prompt_pill.add_theme_stylebox_override("panel", pill_style)
	prompt_wrap.add_child(_prompt_pill)

	_prompt_label = Label.new()
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.add_theme_color_override("font_color", Color(0.94, 1.0, 0.98))
	_prompt_pill.add_child(_prompt_label)

	# Lore Banner (fades smoothly after reading a tablet)
	var lore_wrap := CenterContainer.new()
	lore_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lore_wrap.offset_top = 110
	lore_wrap.offset_bottom = 220
	root.add_child(lore_wrap)
	_lore_panel = PanelContainer.new()
	_lore_panel.visible = false
	_lore_panel.modulate.a = 0.0
	var lst := _make_glass_style(Color(0.025, 0.06, 0.12, 0.90), Color(0.84, 0.74, 0.46, 0.85), 6, 2)
	lst.content_margin_left = 28
	lst.content_margin_right = 28
	lst.content_margin_top = 12
	lst.content_margin_bottom = 12
	_lore_panel.add_theme_stylebox_override("panel", lst)
	lore_wrap.add_child(_lore_panel)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 4)
	_lore_panel.add_child(lvb)
	_lore_title_lbl = Label.new()
	_lore_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lore_title_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_lore_title_lbl.add_theme_font_size_override("font_size", 20)
	_lore_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
	lvb.add_child(_lore_title_lbl)
	_lore_body_lbl = Label.new()
	_lore_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lore_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_body_lbl.custom_minimum_size = Vector2(580, 0)
	_lore_body_lbl.add_theme_font_size_override("font_size", 15)
	_lore_body_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 0.96))
	lvb.add_child(_lore_body_lbl)

	# Centered golden-amber combat alert banner (e.g. One-Shot Protection)
	var alert_wrap := CenterContainer.new()
	alert_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	alert_wrap.offset_top = 152
	alert_wrap.offset_bottom = 204
	root.add_child(alert_wrap)
	_alert_panel = PanelContainer.new()
	_alert_panel.visible = false
	_alert_panel.modulate.a = 0.0
	_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ast := _make_glass_style(Color(0.10, 0.06, 0.015, 0.92), Color(1.0, 0.84, 0.34, 0.96), 8, 2)
	ast.content_margin_left = 26
	ast.content_margin_right = 26
	ast.content_margin_top = 8
	ast.content_margin_bottom = 8
	_alert_panel.add_theme_stylebox_override("panel", ast)
	alert_wrap.add_child(_alert_panel)
	_alert_label = Label.new()
	_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_label.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_alert_label.add_theme_font_size_override("font_size", 22)
	_alert_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_alert_panel.add_child(_alert_label)

	# Bottom-left relic badges
	_relics_box = HBoxContainer.new()
	_relics_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_relics_box.offset_left = 34
	_relics_box.offset_bottom = -28
	_relics_box.offset_top = -74
	_relics_box.add_theme_constant_override("separation", 10)
	root.add_child(_relics_box)

	_relic_tooltip_panel = PanelContainer.new()
	_relic_tooltip_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_relic_tooltip_panel.offset_left = 34
	_relic_tooltip_panel.offset_bottom = -84
	_relic_tooltip_panel.offset_top = -170
	_relic_tooltip_panel.visible = false
	_relic_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rt_st := _make_glass_style(Color(0.025, 0.065, 0.125, 0.94), Color(0.84, 0.74, 0.46, 0.85), 8, 2)
	rt_st.content_margin_left = 14
	rt_st.content_margin_right = 14
	rt_st.content_margin_top = 8
	rt_st.content_margin_bottom = 8
	_relic_tooltip_panel.add_theme_stylebox_override("panel", rt_st)
	var rt_vb := VBoxContainer.new()
	rt_vb.add_theme_constant_override("separation", 3)
	_relic_tooltip_panel.add_child(rt_vb)
	_relic_tooltip_title = Label.new()
	_relic_tooltip_title.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_relic_tooltip_title.add_theme_font_size_override("font_size", 15)
	rt_vb.add_child(_relic_tooltip_title)
	_relic_tooltip_desc = Label.new()
	_relic_tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_tooltip_desc.custom_minimum_size = Vector2(300, 0)
	_relic_tooltip_desc.add_theme_font_size_override("font_size", 13)
	_relic_tooltip_desc.add_theme_color_override("font_color", Color(0.88, 0.94, 0.96))
	rt_vb.add_child(_relic_tooltip_desc)
	root.add_child(_relic_tooltip_panel)

	# Bottom-right dynamic controls hint
	_controls_label = Label.new()
	_controls_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_controls_label.offset_left = -820
	_controls_label.offset_right = -30
	_controls_label.offset_bottom = -28
	_controls_label.offset_top = -62
	_controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_controls_label.add_theme_font_size_override("font_size", 14)
	_controls_label.add_theme_color_override("font_color", Color(0.80, 0.95, 0.95, 0.86))
	_controls_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1, 0.90))
	_controls_label.add_theme_constant_override("outline_size", 3)
	root.add_child(_controls_label)

	_enemy_edge_indicator = EnemyEdgeIndicator.new()
	_enemy_edge_indicator.set_anchors_preset(Control.PRESET_FULL_RECT)
	_enemy_edge_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_enemy_edge_indicator)


func _refresh_all() -> void:
	_on_hp_changed(GameState.hp, GameState.max_hp)
	_on_rally_changed(GameState.rally_hp, GameState.max_hp)
	_on_soul_changed(GameState.soul, GameState.MAX_SOUL)
	_on_flasks_changed(GameState.flasks, GameState.max_flasks)
	_on_motes_changed(GameState.run_motes, GameState.bank_motes)
	_on_relics_changed(GameState.relics)
	_on_scrolls_changed(GameState.scrolls)
	_on_weapon_changed(GameState.get_active_weapon())
	_on_streak_changed(GameState.kill_streak)
	_on_curse_changed(GameState.curse_remaining)
	if GameState.current_room_id != "":
		var rdata := DataLoader.get_room(GameState.current_room_id)
		var r_title := LocaleManager.room_name(GameState.current_room_id, String(rdata.get("name", GameState.current_room_id)))
		if String(rdata.get("type", "")) == "hub":
			_room_label.text = r_title
		else:
			_room_label.text = LocaleManager.tf("ui.hud.room_fmt", [
				_last_depth, _last_room_idx + 1, _last_total_rooms, r_title
			])
	if _last_boss_active:
		_on_boss_updated(true, _last_boss_name, _last_boss_hp, _last_boss_max)
	_update_controls_hint()
	_refresh_onboarding_pill()


func _refresh_onboarding_pill() -> void:
	if _onboarding_pill == null or _onboarding_lbl == null:
		return
	var is_preview := OS.get_cmdline_user_args().has("--capture-preview")
	var next_step := GameState.get_next_onboarding_step()
	if is_preview or _last_boss_active or next_step == "":
		_onboarding_pill.visible = false
		return
	if GameState.current_room_id == "hub_haven" and ["pogo", "parry", "spell", "heal"].has(next_step):
		_onboarding_pill.visible = false
		return
	var t := InputDeviceTracker
	var key_str := ""
	match next_step:
		"jump": key_str = t.get_prompt("jump")
		"attack": key_str = t.get_prompt("attack")
		"pogo": key_str = t.get_prompt("pogo")
		"dash": key_str = t.get_prompt("dash")
		"parry": key_str = t.get_prompt("attack")
		"spell": key_str = t.get_prompt("skill")
		"heal": key_str = t.get_prompt("heal")
	var step_text := LocaleManager.tf("ui.onboarding.step_" + next_step, [key_str], next_step)
	var done_count := mini(GameState.ONBOARDING_STEPS.size(), GameState.onboarding_done.size() + 1)
	_onboarding_lbl.text = LocaleManager.tf("ui.onboarding.badge_fmt", [done_count, GameState.ONBOARDING_STEPS.size(), step_text], "Guide %d/%d  •  %s" % [done_count, GameState.ONBOARDING_STEPS.size(), step_text])
	_onboarding_pill.modulate.a = 1.0
	if _onboarding_style != null:
		_onboarding_style.border_color = Color(0.46, 0.94, 0.92, 0.82)
	_onboarding_pill.visible = true


func _on_onboarding_step_completed(_step_id: String) -> void:
	if _onboarding_pill == null or _onboarding_lbl == null:
		return
	if OS.get_cmdline_user_args().has("--capture-preview"):
		return
	if _onboarding_hide_tween != null and _onboarding_hide_tween.is_valid():
		_onboarding_hide_tween.kill()
	if GameState.is_onboarding_complete():
		_onboarding_lbl.text = LocaleManager.t("ui.onboarding.complete", "✦ Basic Controls Mastered!")
		if _onboarding_style != null:
			_onboarding_style.border_color = Color(0.48, 1.0, 0.68, 0.95)
		_onboarding_pill.modulate.a = 1.0
		_onboarding_pill.visible = true
		_onboarding_hide_tween = _onboarding_pill.create_tween()
		_onboarding_hide_tween.tween_interval(2.4)
		_onboarding_hide_tween.tween_property(_onboarding_pill, "modulate:a", 0.0, 0.5)
		_onboarding_hide_tween.tween_callback(func(): _onboarding_pill.visible = false)
	else:
		_refresh_onboarding_pill()
		if _onboarding_style != null:
			_onboarding_style.border_color = Color(0.48, 1.0, 0.68, 0.95)
			var tw := _onboarding_pill.create_tween()
			tw.tween_interval(0.35)
			tw.tween_property(_onboarding_style, "border_color", Color(0.46, 0.94, 0.92, 0.82), 0.25)
	_update_controls_hint()


func _on_hp_changed(cur: float, maximum: float) -> void:
	var pct := clampf(cur / maxf(maximum, 1.0), 0.0, 1.0)
	_hp_fill_panel.size.x = maxf(6.0, HP_MAX_W * pct)
	var col := Color(1.0, 0.36, 0.44, 0.96) if pct < 0.3 else Color(0.38, 0.96, 0.84, 0.96)
	_hp_fill_style.bg_color = col
	_hp_fill_style.shadow_color = Color(col.r, col.g, col.b, 0.42)
	_hp_label.text = "%d / %d" % [int(ceil(cur)), int(round(maximum))]


func _on_rally_changed(rally: float, maximum: float) -> void:
	var pct := clampf((GameState.hp + rally) / maxf(maximum, 1.0), 0.0, 1.0)
	_rally_fill_panel.size.x = 0.0 if rally <= 0.1 else HP_MAX_W * pct


func _on_soul_changed(cur: float, maximum: float) -> void:
	_soul_pct = clampf(cur / maxf(maximum, 1.0), 0.0, 1.0)
	if _soul_vessel is SoulVesselWidget:
		(_soul_vessel as SoulVesselWidget).set_fill(_soul_pct, cur >= GameState.SPELL_SOUL_COST)


func _on_flasks_changed(cur: int, maximum: int) -> void:
	for c in _flasks_box.get_children():
		c.queue_free()
	for i in range(maximum):
		var orb := Panel.new()
		orb.custom_minimum_size = Vector2(16, 16)
		var filled := i < cur
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.55, 1.0, 0.78, 0.96) if filled else Color(0.10, 0.18, 0.24, 0.65)
		st.border_color = Color(0.85, 1.0, 0.92, 0.9) if filled else Color(0.32, 0.56, 0.58, 0.45)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		orb.add_theme_stylebox_override("panel", st)
		_flasks_box.add_child(orb)


func _on_shade_changed(ready: bool, prog: float) -> void:
	if _shade_gem != null:
		_shade_gem.modulate = Color(1, 1, 1, 1.0) if ready else Color(0.5, 0.5, 0.65, 0.35 + prog * 0.45)


func _on_motes_changed(run_m: int, bank_m: int) -> void:
	_motes_label.text = "✦ %d  (%s %d)" % [run_m, LocaleManager.t("ui.hud.bank", "Bank"), bank_m]


func show_lore(lore_id: String) -> void:
	if _lore_panel == null:
		return
	_lore_title_lbl.text = LocaleManager.t("lore.%s.title" % lore_id, lore_id)
	_lore_body_lbl.text = LocaleManager.t("lore.%s.text" % lore_id, "")
	_lore_panel.visible = true
	if _lore_tween != null and _lore_tween.is_valid():
		_lore_tween.kill()
	_lore_tween = create_tween()
	_lore_tween.tween_property(_lore_panel, "modulate:a", 1.0, 0.35)
	_lore_tween.tween_interval(5.5)
	_lore_tween.tween_property(_lore_panel, "modulate:a", 0.0, 0.55)
	_lore_tween.tween_callback(func(): _lore_panel.visible = false)


func _on_one_shot_protected() -> void:
	show_alert(LocaleManager.t("ui.hud.osp_triggered", "LAST STAND! (1 HP)"))


func show_alert(text: String) -> void:
	if _alert_panel == null or _alert_label == null:
		return
	_alert_label.text = text
	_alert_panel.visible = true
	if _alert_tween != null and _alert_tween.is_valid():
		_alert_tween.kill()
	_alert_tween = create_tween()
	_alert_tween.tween_property(_alert_panel, "modulate:a", 1.0, 0.10)
	_alert_tween.tween_interval(1.65)
	_alert_tween.tween_property(_alert_panel, "modulate:a", 0.0, 0.45)
	_alert_tween.tween_callback(func(): _alert_panel.visible = false)


func _on_weapon_changed(w: Dictionary) -> void:
	var wid := String(w.get("id", "luminous_nail"))
	var w_name := LocaleManager.entity_field("weapons", wid, "name", String(w.get("name", "Light Blade"))) + GameState.get_weapon_tier_suffix(GameState.current_weapon_tier)
	if GameState.current_weapon_affix != "":
		w_name = "[%s] %s" % [LocaleManager.t("affixes." + GameState.current_weapon_affix, GameState.current_weapon_affix), w_name]
	if GameState.secondary_weapon_id != "":
		var sec_w := GameState.get_secondary_weapon()
		var sec_name := LocaleManager.entity_field("weapons", GameState.secondary_weapon_id, "name", String(sec_w.get("name", ""))) + GameState.get_weapon_tier_suffix(GameState.secondary_weapon_tier)
		w_name += "   [%s⇄ %s]" % [InputDeviceTracker.get_prompt("swap_weapon"), sec_name]
	_weapon_label.text = w_name
	_weapon_label.add_theme_color_override("font_color", Color(String(w.get("color", "#64f8ff"))))
	_weapon_label.pivot_offset = Vector2(0.0, 12.0)
	var wtw := _weapon_label.create_tween()
	_weapon_label.scale = Vector2(1.24, 1.24)
	_weapon_label.modulate = Color(1.4, 1.4, 1.4, 1.0)
	wtw.set_parallel(true)
	wtw.tween_property(_weapon_label, "scale", Vector2.ONE, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	wtw.tween_property(_weapon_label, "modulate", Color.WHITE, 0.26)
	if _ascension_lbl != null:
		_ascension_lbl.visible = GameState.ascension_level > 0
		_ascension_lbl.text = LocaleManager.tf("ui.hud.ascension_fmt", [GameState.ascension_level])


func _on_scrolls_changed(sc: Dictionary) -> void:
	var ab_b := LocaleManager.t("ui.hud.scroll_abbr.b", "B")
	var ab_t := LocaleManager.t("ui.hud.scroll_abbr.t", "T")
	var ab_s := LocaleManager.t("ui.hud.scroll_abbr.s", "S")
	var ab_g := LocaleManager.t("ui.hud.scroll_abbr.g", "G")
	var ab_p := LocaleManager.t("ui.hud.scroll_abbr.p", "P")
	var ab_v := LocaleManager.t("ui.hud.scroll_abbr.v", "V")
	var adv_parts: Array[String] = []
	if int(sc.get("tempest", 0)) > 0:
		adv_parts.append("»%s:%d" % [ab_g, int(sc["tempest"])])
	if int(sc.get("precision", 0)) > 0:
		adv_parts.append("◈%s:%d" % [ab_p, int(sc["precision"])])
	if int(sc.get("vitality_surge", 0)) > 0:
		adv_parts.append("◉%s:%d" % [ab_v, int(sc["vitality_surge"])])
	if _scrolls_label != null:
		_scrolls_label.tooltip_text = LocaleManager.t("ui.hud.scrolls_tooltip", "Brutality (+Melee)  •  Tactics (+Spell)  •  Survival (+HP & Rally)")
	var base := "⚔%s:%d  ✦%s:%d  ♥%s:%d" % [ab_b, int(sc.get("brutality", 0)), ab_t, int(sc.get("tactics", 0)), ab_s, int(sc.get("survival", 0))]
	_scrolls_label.text = base if adv_parts.is_empty() else (base + "  " + "  ".join(adv_parts))


func _on_streak_changed(streak: int) -> void:
	_streak_pill.visible = streak >= 2
	_streak_label.text = LocaleManager.tf("ui.hud.flawless", [streak], "FLAWLESS ×%d")


func _on_curse_changed(rem: int) -> void:
	_curse_banner.visible = rem > 0
	_curse_label.text = LocaleManager.tf("ui.hud.cursed", [rem], "CURSED • %d KILLS LEFT")


func _show_relic_tooltip(rname: String, rdesc: String, col: Color) -> void:
	if _relic_tooltip_panel == null:
		return
	_relic_tooltip_title.text = rname
	_relic_tooltip_title.add_theme_color_override("font_color", col.lightened(0.25))
	_relic_tooltip_desc.text = rdesc
	_relic_tooltip_panel.visible = true


func _hide_relic_tooltip() -> void:
	if _relic_tooltip_panel != null:
		_relic_tooltip_panel.visible = false


func _on_relics_changed(relic_list: Array) -> void:
	for c in _relics_box.get_children():
		c.queue_free()
	if _relic_tooltip_panel != null:
		_relic_tooltip_panel.visible = false
	for r in relic_list:
		var badge := PanelContainer.new()
		var rid := String(r.get("id", ""))
		var rname := LocaleManager.entity_field("relics", rid, "name", String(r.get("name", "Relic")))
		var rdesc := LocaleManager.entity_field("relics", rid, "desc", String(r.get("description", "")))
		var col := GameState.get_rarity_color(String(r.get("rarity", "common")))
		var st := _make_glass_style(Color(0.03, 0.09, 0.15, 0.88), col, 10, 2)
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 5
		st.content_margin_bottom = 5
		badge.add_theme_stylebox_override("panel", st)
		badge.mouse_filter = Control.MOUSE_FILTER_STOP
		badge.focus_mode = Control.FOCUS_ALL
		badge.tooltip_text = "%s\n%s" % [rname, rdesc]
		badge.mouse_entered.connect(func(): _show_relic_tooltip(rname, rdesc, col))
		badge.mouse_exited.connect(_hide_relic_tooltip)
		badge.focus_entered.connect(func(): _show_relic_tooltip(rname, rdesc, col))
		badge.focus_exited.connect(_hide_relic_tooltip)
		# Tap-friendly toggle for Android/iOS touchscreens
		badge.gui_input.connect(func(ev: InputEvent):
			var tapped := (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed) or (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
			if tapped and _relic_tooltip_panel != null:
				var same := _relic_tooltip_panel.visible and _relic_tooltip_title.text == rname
				_relic_tooltip_title.text = rname
				_relic_tooltip_title.add_theme_color_override("font_color", col.lightened(0.25))
				_relic_tooltip_desc.text = rdesc
				_relic_tooltip_panel.visible = not same
		)
		var lbl := Label.new()
		lbl.text = rname
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", col.lightened(0.28))
		badge.add_child(lbl)
		_relics_box.add_child(badge)


func _on_room_changed(depth: int, idx: int, total: int, room_name: String, room_type: String) -> void:
	_last_depth = depth
	_last_room_idx = idx
	_last_total_rooms = total
	if room_type == "hub":
		_room_label.text = room_name
	else:
		_room_label.text = LocaleManager.tf("ui.hud.room_fmt", [depth, idx + 1, total, room_name], "Depth %d  •  Room %d/%d  —  %s")


func _on_boss_updated(active: bool, boss_name: String, cur: float, maximum: float) -> void:
	_last_boss_active = active
	_last_boss_name = boss_name
	_last_boss_hp = cur
	_last_boss_max = maximum
	_boss_panel.visible = active
	if active:
		var display_name := LocaleManager.entity_field("enemies", boss_name, "name", "")
		if display_name == "":
			if boss_name.to_lower().contains("warden"):
				display_name = LocaleManager.entity_field("enemies", "root_warden", "name", boss_name.to_upper())
			else:
				display_name = boss_name.to_upper()
		_boss_name_label.text = display_name
		_boss_fill_panel.size.x = maxf(6.0, BOSS_MAX_W * clampf(cur / maxf(maximum, 1.0), 0.0, 1.0))
		if _boss_phase_notch != null:
			var phase_frac := EnemyBase.get_boss_phase_threshold(boss_name)
			if phase_frac <= 0.0:
				_boss_phase_notch.visible = false
			else:
				_boss_phase_notch.visible = true
				_boss_phase_notch.position.x = 4.0 + BOSS_MAX_W * phase_frac - 1.0
	if not active and _boss_opening_lbl != null:
		_on_boss_opening_changed(false)
	_refresh_onboarding_pill()


func _on_boss_opening_changed(active: bool) -> void:
	if _boss_opening_lbl != null:
		_boss_opening_lbl.text = LocaleManager.t("ui.combat.opening_banner", "✦ OPENING — BONUS DAMAGE! ✦")
		_boss_opening_lbl.visible = active and _last_boss_active
	if _boss_bg_style != null:
		_boss_bg_style.border_color = Color(1.0, 0.90, 0.34, 1.0) if active else Color(0.84, 0.64, 0.34, 0.90)


func show_boss_intro(boss_id: String) -> void:
	var layer_top := ColorRect.new()
	layer_top.color = Color(0.01, 0.02, 0.04, 0.72)
	layer_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	layer_top.offset_bottom = 68
	layer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer_top)

	var layer_bot := ColorRect.new()
	layer_bot.color = Color(0.01, 0.02, 0.04, 0.72)
	layer_bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	layer_bot.offset_top = -68
	layer_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer_bot)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	center.add_child(vb)

	var title := Label.new()
	title.text = LocaleManager.entity_field("enemies", boss_id, "name", boss_id.to_upper())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.96))
	title.add_theme_constant_override("outline_size", 8)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = LocaleManager.t("enemies.%s.title" % boss_id, "")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.84, 0.94, 0.98, 0.92))
	sub.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.92))
	sub.add_theme_constant_override("outline_size", 4)
	vb.add_child(sub)

	var nodes: Array[Control] = [layer_top, layer_bot, center]
	for n: Control in nodes:
		n.modulate.a = 0.0
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "modulate:a", 1.0, 0.22)
		tw.tween_interval(0.90)
		tw.tween_property(n, "modulate:a", 0.0, 0.42)
		tw.tween_callback(n.queue_free)


func show_boss_victory() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var lbl := Label.new()
	lbl.text = LocaleManager.t("ui.boss.vanquished", "✦  BOSS VANQUISHED  ✦")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	lbl.add_theme_font_size_override("font_size", 44)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.10, 0.96))
	lbl.add_theme_constant_override("outline_size", 8)
	center.add_child(lbl)
	center.modulate.a = 0.0
	var tw := center.create_tween()
	tw.tween_property(center, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.10)
	tw.tween_property(center, "modulate:a", 0.0, 0.50)
	tw.tween_callback(center.queue_free)


func _update_controls_hint() -> void:
	var t := InputDeviceTracker
	if _flask_hint_lbl != null:
		_flask_hint_lbl.text = t.get_prompt("heal")
	if _shade_hint_lbl != null:
		_shade_hint_lbl.text = t.get_prompt("dash")
	_controls_label.text = LocaleManager.tf("ui.hud.controls_bar", [
		t.get_device_label(),
		t.get_prompt("move"),
		t.get_prompt("jump"),
		t.get_prompt("attack"),
		t.get_prompt("pogo"),
		t.get_prompt("dash"),
		t.get_prompt("skill"),
		t.get_prompt("heal"),
		t.get_prompt("interact"),
		t.get_prompt("toggle_map"),
		t.get_prompt("pause"),
	])


class SoulVesselWidget extends Control:
	var _fill: float = 0.66
	var _can_cast: bool = true
	var _regenerating: bool = false
	var _t: float = 0.0

	func set_fill(pct: float, can_cast: bool) -> void:
		_fill = clampf(pct, 0.0, 1.0)
		_can_cast = can_cast
		queue_redraw()

	func set_regenerating(active: bool) -> void:
		_regenerating = active
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _can_cast or _regenerating:
			queue_redraw()

	func _draw() -> void:
		# Clean 3-charge crystal energy gauge (each segment = 33 Energy = 1 Spell or Focus Heal)
		var frame := Rect2(14, 4, 44, 64)
		var frame_rim := Color(0.55, 1.0, 0.96, 0.95) if _can_cast else Color(0.38, 0.62, 0.72, 0.72)
		draw_rect(frame, Color(0.02, 0.07, 0.12, 0.90), true)
		draw_rect(frame, frame_rim, false, 2.2)

		var total_charges := _fill * 3.0
		var cell_w := 34.0
		var cell_h := 16.0
		var cell_x := 19.0
		var gap := 4.0
		# Draw bottom-to-top (idx 0 = bottom charge, idx 2 = top charge)
		for i in range(3):
			var cy := 48.0 - float(i) * (cell_h + gap)
			var cell_rect := Rect2(cell_x, cy, cell_w, cell_h)
			draw_rect(cell_rect, Color(0.05, 0.14, 0.22, 0.85), true)
			var seg_fill := clampf(total_charges - float(i), 0.0, 1.0)
			if seg_fill > 0.01:
				var is_full := seg_fill >= 0.999
				var fill_h := cell_h * seg_fill
				var fill_rect := Rect2(cell_x, cy + (cell_h - fill_h), cell_w, fill_h)
				var col := Color(0.58, 0.98, 1.0, 0.98) if is_full else Color(0.28, 0.66, 0.78, 0.82)
				draw_rect(fill_rect, col, true)
				if is_full:
					draw_rect(Rect2(cell_x + 2.0, cy + 2.0, cell_w - 4.0, 4.0), Color(0.92, 1.0, 1.0, 0.80), true)
			draw_rect(cell_rect, Color(0.85, 0.98, 1.0, 0.90) if seg_fill >= 0.999 else Color(0.32, 0.54, 0.64, 0.55), false, 1.4)

		if _can_cast:
			var glow_a := 0.20 + sin(_t * 5.0) * 0.10
			draw_rect(frame.grow(3.0), Color(0.55, 1.0, 0.98, glow_a), false, 2.0)
		if _regenerating:
			var p := fmod(_t * 1.8, 1.0)
			draw_rect(frame.grow(2.0 + p * 6.0), Color(0.55, 0.98, 1.0, (1.0 - p) * 0.45), false, 2.0)


class EnemyEdgeIndicator extends Control:
	static func should_show_for_count(live_non_boss_count: int) -> bool:
		return live_non_boss_count >= 1 and live_non_boss_count <= 2

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		if get_tree() == null or get_tree().paused:
			return
		if GameState.current_room_id == "hub_haven":
			return
		var live: Array[EnemyBase] = []
		for n in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(n) and n is EnemyBase:
				var eb := n as EnemyBase
				if not eb._dead and not eb.is_boss() and eb.enemy_id != "training_dummy":
					live.append(eb)
		if not EnemyEdgeIndicator.should_show_for_count(live.size()):
			return
		var vp := get_viewport()
		if vp == null:
			return
		var vp_size := get_viewport_rect().size
		var xform := vp.get_canvas_transform()
		var pulse := 0.55 + 0.22 * sin(float(Time.get_ticks_msec()) * 0.006)
		for eb in live:
			var sp := xform * (eb.global_position + Vector2(0.0, -40.0))
			if sp.x >= 24.0 and sp.x <= vp_size.x - 24.0 and sp.y >= 24.0 and sp.y <= vp_size.y - 24.0:
				continue
			var edge := Vector2(clampf(sp.x, 38.0, vp_size.x - 38.0), clampf(sp.y, 44.0, vp_size.y - 44.0))
			var dir := (sp - edge).normalized()
			if dir.length_squared() < 0.01:
				continue
			var perp := Vector2(-dir.y, dir.x)
			var tip := edge + dir * 13.0
			var wing_l := edge - dir * 7.0 + perp * 10.0
			var wing_r := edge - dir * 7.0 - perp * 10.0
			var pts := PackedVector2Array([tip, wing_l, edge - dir * 2.0, wing_r])
			draw_colored_polygon(pts, Color(1.0, 0.84, 0.42, pulse))
			draw_polyline(PackedVector2Array([wing_l, tip, wing_r]), Color(0.06, 0.09, 0.14, pulse * 0.9), 2.0, true)
