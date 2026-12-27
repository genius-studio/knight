extends Node

signal locale_changed(locale_code: String)

const LOCALE_EN := "en"
const LOCALE_ZH := "zh_CN"
const SUPPORTED: Array[String] = ["en", "zh_CN"]
const SETTINGS_PATH := "user://settings.json"

var current_locale: String = LOCALE_EN
var _tables: Dictionary = {}
var _sans_font: Font = null
var _serif_font: Font = null


func _ready() -> void:
	_load_tables()
	_init_fonts()
	_apply_root_theme()

	var cli_loc := _parse_cli_locale()
	if cli_loc != "" and SUPPORTED.has(cli_loc):
		current_locale = cli_loc
	elif SettingsManager.locale != "" and SUPPORTED.has(SettingsManager.locale):
		current_locale = SettingsManager.locale
	else:
		var os_loc := OS.get_locale().to_lower()
		current_locale = LOCALE_ZH if os_loc.begins_with("zh") else LOCALE_EN


func _load_tables() -> void:
	for code in SUPPORTED:
		var path := "res://data/i18n/%s.json" % code
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			push_warning("LocaleManager: missing i18n file %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			_tables[code] = parsed
		else:
			push_warning("LocaleManager: failed to parse %s" % path)


func _init_fonts() -> void:
	var sans := SystemFont.new()
	sans.font_names = PackedStringArray([
		"PingFang SC", "Hiragino Sans GB", "Microsoft YaHei",
		"Noto Sans CJK SC", "Segoe UI", "Helvetica Neue", "sans-serif"
	])
	sans.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sans.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	_sans_font = sans

	var serif := SystemFont.new()
	serif.font_names = PackedStringArray([
		"Songti SC", "STSong", "Palatino", "Georgia",
		"SimSun", "Noto Serif CJK SC", "Times New Roman", "serif"
	])
	serif.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	serif.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	_serif_font = serif


func _apply_root_theme() -> void:
	if _sans_font == null or get_tree() == null or get_tree().root == null:
		return
	var th := Theme.new()
	th.default_font = _sans_font
	get_tree().root.theme = th


func _parse_cli_locale() -> String:
	var all_args: Array[String] = []
	all_args.append_array(OS.get_cmdline_user_args())
	all_args.append_array(OS.get_cmdline_args())
	for arg in all_args:
		if arg.begins_with("--locale="):
			var raw := arg.substr(9).strip_edges()
			if raw.to_lower().begins_with("zh"):
				return LOCALE_ZH
			if raw.to_lower().begins_with("en"):
				return LOCALE_EN
			return raw
	return ""


func _exit_tree() -> void:
	_sans_font = null
	_serif_font = null
	_tables.clear()


func get_ui_font(serif: bool = false) -> Font:
	if _sans_font == null or _serif_font == null:
		_init_fonts()
	return _serif_font if serif else _sans_font


func set_locale(code: String, persist: bool = true) -> void:
	if not SUPPORTED.has(code):
		return
	if current_locale == code:
		return
	current_locale = code
	if persist:
		save_settings()
	locale_changed.emit(current_locale)


func toggle_locale() -> void:
	var next_code := LOCALE_ZH if current_locale == LOCALE_EN else LOCALE_EN
	set_locale(next_code, true)


func get_locale_display_name() -> String:
	return "简体中文" if current_locale == LOCALE_ZH else "English"


func get_table(code: String = "") -> Dictionary:
	var c := current_locale if code == "" else code
	return _tables.get(c, {}) as Dictionary


func _lookup(table: Dictionary, key: String) -> Variant:
	var cur: Variant = table
	var parts := key.split(".")
	for part in parts:
		if cur is Dictionary and (cur as Dictionary).has(part):
			cur = (cur as Dictionary)[part]
		else:
			return null
	return cur


func has_key(key: String) -> bool:
	if _lookup(get_table(current_locale), key) is String:
		return true
	if _lookup(get_table(LOCALE_EN), key) is String:
		return true
	return false


func t(key: String, fallback: String = "") -> String:
	var val: Variant = _lookup(get_table(current_locale), key)
	if val is String:
		return val
	var en_val: Variant = _lookup(get_table(LOCALE_EN), key)
	if en_val is String:
		return en_val
	return fallback if fallback != "" else key


func tf(key: String, args: Array, fallback: String = "") -> String:
	var fmt := t(key, fallback)
	if args.is_empty():
		return fmt
	return fmt % args


func entity_field(group: String, id: String, field: String, fallback: String = "") -> String:
	return t("%s.%s.%s" % [group, id, field], fallback)


func room_name(room_id: String, fallback: String = "") -> String:
	return t("rooms.%s" % room_id, fallback)


func save_settings(path: String = SETTINGS_PATH) -> bool:
	SettingsManager.locale = current_locale
	return SettingsManager.save_settings(path)


func load_settings(path: String = SETTINGS_PATH) -> bool:
	if SettingsManager.load_settings(path):
		if SUPPORTED.has(SettingsManager.locale):
			current_locale = SettingsManager.locale
			return true
	return false
