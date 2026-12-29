class_name StoryCurtainUI
extends CanvasLayer

signal finished

var _bg: ColorRect
var _backdrop: TextureRect
var _line_lbl: Label
var _skip_lbl: Label
var _lines: Array[String] = []
var _line_idx: int = 0
var _phase_tween: Tween = null
var _playing: bool = false


func _ready() -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.012, 0.024, 0.048, 1.0)
	add_child(_bg)

	_backdrop = TextureRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.modulate = Color(0.55, 0.65, 0.78, 0.34)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_line_lbl = Label.new()
	_line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_lbl.custom_minimum_size = Vector2(960, 0)
	_line_lbl.add_theme_font_override("font", LocaleManager.get_ui_font(true))
	_line_lbl.add_theme_font_size_override("font_size", 32)
	_line_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.78))
	_line_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.95))
	_line_lbl.add_theme_constant_override("outline_size", 4)
	_line_lbl.modulate.a = 0.0
	center.add_child(_line_lbl)

	_skip_lbl = Label.new()
	_skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_skip_lbl.offset_top = -62
	_skip_lbl.offset_bottom = -26
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_lbl.add_theme_font_size_override("font_size", 16)
	_skip_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.90, 0.72))
	add_child(_skip_lbl)


func _make_cropped_backdrop(path: String) -> Texture2D:
	var base_tex := GlowTextureFactory.load_tex(path)
	if base_tex == null:
		return null
	var sz := base_tex.get_size()
	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	atlas.region = Rect2(0.0, 0.0, sz.x * 0.62, sz.y)
	return atlas


func play_opening() -> void:
	if _backdrop != null:
		_backdrop.texture = _make_cropped_backdrop("res://assets/art/bg_glimmerwood_far.png")
	var seq: Array[String] = [
		LocaleManager.t("ui.story.open_1", "When the canopy sank into twilight, every lantern forgot its flame."),
		LocaleManager.t("ui.story.open_2", "Only one pale spark endured — clinging to the roots beneath the sanctuary."),
		LocaleManager.t("ui.story.open_3", "Step into the dark, reclaim the scattered motes, and ascend to the Ashen Spire."),
	]
	_start_sequence(seq)


func play_victory_epilogue() -> void:
	if _backdrop != null:
		_backdrop.texture = _make_cropped_backdrop("res://assets/art/bg_ashen_spire_far.png")
	var seq: Array[String] = [
		LocaleManager.t("ui.story.end_1", "The Sovereign's crown shattered into silent silver dust."),
		LocaleManager.t("ui.story.end_2", "Across the Glass Conservatory and Glimmerwood, the ancient lanterns stirred awake."),
		LocaleManager.t("ui.story.end_3", "Dawn returns — yet deeper trials await beneath the pale light."),
	]
	_start_sequence(seq)


func _start_sequence(lines: Array[String]) -> void:
	_lines = lines
	_line_idx = 0
	_playing = true
	visible = true
	_bg.modulate.a = 1.0
	if _skip_lbl != null:
		_skip_lbl.text = LocaleManager.tf("ui.story.skip_hint", [InputDeviceTracker.get_prompt("jump")], "Press %s / Esc to skip")
	_show_current_line()


func _show_current_line() -> void:
	if not _playing:
		return
	if _line_idx >= _lines.size():
		_finish()
		return
	_line_lbl.text = _lines[_line_idx]
	_line_lbl.modulate.a = 0.0
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
	_phase_tween = create_tween()
	_phase_tween.tween_property(_line_lbl, "modulate:a", 1.0, 0.70)
	_phase_tween.tween_interval(2.30)
	_phase_tween.tween_property(_line_lbl, "modulate:a", 0.0, 0.55)
	_phase_tween.tween_callback(func():
		_line_idx += 1
		_show_current_line()
	)


func _finish() -> void:
	if not _playing:
		return
	_playing = false
	if _phase_tween != null and _phase_tween.is_valid():
		_phase_tween.kill()
		_phase_tween = null
	visible = false
	finished.emit()


func _input(event: InputEvent) -> void:
	if not visible or not _playing:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		get_viewport().set_input_as_handled()
		_finish()
