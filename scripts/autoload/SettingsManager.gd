extends Node

signal settings_changed
signal bindings_changed

const SETTINGS_PATH := "user://settings.json"
const REBINDABLE_ACTIONS: Array[String] = [
	"move_left", "move_right", "move_up", "move_down",
	"jump", "attack", "dash", "skill", "heal", "interact"
]

var locale: String = ""
var master_volume: float = 1.0
var bgm_volume: float = 0.85
var sfx_volume: float = 0.90
var shake_scale: float = 1.0
var hitstop_scale: float = 1.0
var assist_damage_mult: float = 1.0
var assist_enemy_speed: float = 1.0
var key_bindings: Dictionary = {}
var _default_keys: Dictionary = {}


func _ready() -> void:
	_capture_default_keys()
	load_settings()
	_apply_key_bindings()


func _capture_default_keys() -> void:
	_default_keys.clear()
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var kc := (ev as InputEventKey).physical_keycode
				if kc != 0:
					_default_keys[action] = kc
					break


func _apply_key_bindings() -> void:
	for action in REBINDABLE_ACTIONS:
		if not key_bindings.has(action) or not InputMap.has_action(action):
			continue
		var desired_kc := int(key_bindings[action])
		if desired_kc == 0:
			continue
		# Preserve all non-key events (gamepad, mouse) and replace the primary keyboard event
		var kept: Array[InputEvent] = []
		var first_replaced := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				if not first_replaced:
					var kev := InputEventKey.new()
					kev.physical_keycode = desired_kc as Key
					kept.append(kev)
					first_replaced = true
				else:
					kept.append(ev)
			else:
				kept.append(ev)
		if not first_replaced:
			var kev2 := InputEventKey.new()
			kev2.physical_keycode = desired_kc as Key
			kept.push_front(kev2)
		InputMap.action_erase_events(action)
		for kev_out in kept:
			InputMap.action_add_event(action, kev_out)


func rebind_key(action: String, physical_keycode: int) -> bool:
	if not REBINDABLE_ACTIONS.has(action) or physical_keycode == 0:
		return false
	key_bindings[action] = physical_keycode
	_apply_key_bindings()
	save_settings()
	bindings_changed.emit()
	settings_changed.emit()
	return true


func reset_key_bindings() -> void:
	key_bindings.clear()
	for action in _default_keys.keys():
		var act := String(action)
		if not InputMap.has_action(act):
			continue
		var kept: Array[InputEvent] = []
		var first_replaced := false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey and not first_replaced:
				var kev := InputEventKey.new()
				kev.physical_keycode = int(_default_keys[act]) as Key
				kept.append(kev)
				first_replaced = true
			else:
				kept.append(ev)
		InputMap.action_erase_events(act)
		for kev_out in kept:
			InputMap.action_add_event(act, kev_out)
	save_settings()
	bindings_changed.emit()
	settings_changed.emit()


func get_key_display(action: String) -> String:
	var kc := 0
	if key_bindings.has(action):
		kc = int(key_bindings[action])
	elif _default_keys.has(action):
		kc = int(_default_keys[action])
	if kc == 0:
		return ""
	var label := OS.get_keycode_string(kc as Key)
	if label == "Shift":
		return "Shift"
	if label == "Space":
		return "Space"
	return label


func set_assist(dmg_mult: float, enemy_spd: float, shake: float, hitstop: float, persist: bool = true) -> void:
	assist_damage_mult = clampf(dmg_mult, 0.5, 1.0)
	assist_enemy_speed = clampf(enemy_spd, 0.7, 1.0)
	shake_scale = clampf(shake, 0.0, 1.0)
	hitstop_scale = clampf(hitstop, 0.0, 1.0)
	if persist:
		save_settings()
	settings_changed.emit()


func serialize() -> Dictionary:
	return {
		"locale": locale,
		"master_volume": master_volume,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"shake_scale": shake_scale,
		"hitstop_scale": hitstop_scale,
		"assist_damage_mult": assist_damage_mult,
		"assist_enemy_speed": assist_enemy_speed,
		"key_bindings": key_bindings.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	locale = String(data.get("locale", ""))
	master_volume = clampf(float(data.get("master_volume", 1.0)), 0.0, 1.0)
	bgm_volume = clampf(float(data.get("bgm_volume", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.90)), 0.0, 1.0)
	shake_scale = clampf(float(data.get("shake_scale", 1.0)), 0.0, 1.0)
	hitstop_scale = clampf(float(data.get("hitstop_scale", 1.0)), 0.0, 1.0)
	assist_damage_mult = clampf(float(data.get("assist_damage_mult", 1.0)), 0.5, 1.0)
	assist_enemy_speed = clampf(float(data.get("assist_enemy_speed", 1.0)), 0.7, 1.0)
	var kb: Variant = data.get("key_bindings", {})
	key_bindings = kb.duplicate() if kb is Dictionary else {}


func save_settings(path: String = SETTINGS_PATH) -> bool:
	var tmp_path := path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(serialize(), "  "))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir != null:
		if FileAccess.file_exists(path):
			dir.remove(path.get_file())
		return dir.rename(tmp_path.get_file(), path.get_file()) == OK
	return false


func load_settings(path: String = SETTINGS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		deserialize(parsed as Dictionary)
		_apply_key_bindings()
		return true
	return false
