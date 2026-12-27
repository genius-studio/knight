extends Node

signal settings_changed
signal bindings_changed

const SETTINGS_PATH := "user://settings.json"
const KEY_LAYOUT_VERSION := 1
const REBINDABLE_ACTIONS: Array[String] = [
	"move_left", "move_right", "move_up", "move_down",
	"jump", "attack", "pogo_attack", "dash", "skill", "heal", "interact", "swap_weapon", "toggle_map"
]
const GAMEPAD_REBINDABLE_ACTIONS: Array[String] = [
	"attack", "pogo_attack", "jump", "dash", "skill", "heal", "interact", "swap_weapon", "toggle_map"
]

var locale: String = ""
var master_volume: float = 1.0
var bgm_volume: float = 0.85
var sfx_volume: float = 0.90
var shake_scale: float = 1.0
var hitstop_scale: float = 1.0
var assist_damage_mult: float = 1.0
var assist_enemy_speed: float = 1.0
var graphics_quality: String = "medium" if (OS.get_name() == "Android" or OS.get_name() == "iOS") else "high"
const WINDOW_RESOLUTIONS: Array[String] = ["1280x720", "1600x900", "1920x1080", "2560x1440"]
var window_mode: String = "windowed"
var window_resolution: String = "1280x720"
var vsync_enabled: bool = true
var fps_cap: int = 0
var colorblind_high_contrast: bool = false
var reduce_flash: bool = false
var rumble_enabled: bool = true
var active_save_slot: int = 1
var key_bindings: Dictionary = {}
var gamepad_bindings: Dictionary = {}
var _default_keys: Dictionary = {}
var _default_key_events: Dictionary = {}
var _default_joy_events: Dictionary = {}
var _default_joy_primary: Dictionary = {}


func _ready() -> void:
	_capture_default_keys()
	_install_unified_ui_inputs()
	load_settings()
	_apply_key_bindings()
	_apply_gamepad_bindings()
	apply_video_settings()


func _ensure_ui_key(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == keycode:
			return
	var kev := InputEventKey.new()
	kev.physical_keycode = keycode as Key
	InputMap.action_add_event(action, kev)


func _ensure_ui_joy_btn(action: String, button_index: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and int((ev as InputEventJoypadButton).button_index) == button_index:
			return
	var bev := InputEventJoypadButton.new()
	bev.button_index = button_index as JoyButton
	InputMap.action_add_event(action, bev)


func _install_unified_ui_inputs() -> void:
	# Global unified UI navigation: WASD + K/A confirm + L/B cancel
	_ensure_ui_key("ui_up", KEY_W)
	_ensure_ui_key("ui_down", KEY_S)
	_ensure_ui_key("ui_left", KEY_A)
	_ensure_ui_key("ui_right", KEY_D)
	_ensure_ui_key("ui_accept", KEY_K)
	_ensure_ui_joy_btn("ui_accept", JOY_BUTTON_A)
	_ensure_ui_key("ui_cancel", KEY_L)
	_ensure_ui_joy_btn("ui_cancel", JOY_BUTTON_B)


func _capture_default_keys() -> void:
	_default_keys.clear()
	_default_key_events.clear()
	_default_joy_events.clear()
	_default_joy_primary.clear()
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var ev_list: Array[InputEvent] = []
		var joy_list: Array[InputEvent] = []
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				ev_list.append(ev.duplicate())
				if not _default_keys.has(action):
					var kc := (ev as InputEventKey).physical_keycode
					if kc != 0:
						_default_keys[action] = kc
			elif ev is InputEventJoypadButton:
				joy_list.append(ev.duplicate())
				if not _default_joy_primary.has(action):
					_default_joy_primary[action] = {
						"type": "button",
						"index": int((ev as InputEventJoypadButton).button_index),
					}
			elif ev is InputEventJoypadMotion:
				joy_list.append(ev.duplicate())
				if not _default_joy_primary.has(action):
					var mev := ev as InputEventJoypadMotion
					_default_joy_primary[action] = {
						"type": "axis",
						"axis": int(mev.axis),
						"dir": 1 if mev.axis_value >= 0.0 else -1,
					}
		_default_key_events[action] = ev_list
		_default_joy_events[action] = joy_list


func _apply_key_bindings() -> void:
	for action in REBINDABLE_ACTIONS:
		if not key_bindings.has(action) or not InputMap.has_action(action):
			continue
		var desired_kc := int(key_bindings[action])
		if desired_kc == 0:
			continue
		# Preserve all non-key events (gamepad, mouse) and replace ALL keyboard events cleanly
		var kept: Array[InputEvent] = []
		for ev in InputMap.action_get_events(action):
			if not (ev is InputEventKey):
				kept.append(ev)
		var kev := InputEventKey.new()
		kev.physical_keycode = desired_kc as Key
		kept.push_front(kev)
		InputMap.action_erase_events(action)
		for kev_out in kept:
			InputMap.action_add_event(action, kev_out)


func _get_effective_key(action: String) -> int:
	if key_bindings.has(action):
		return int(key_bindings[action])
	if _default_keys.has(action):
		return int(_default_keys[action])
	return 0


func rebind_key(action: String, physical_keycode: int, persist: bool = true) -> bool:
	if not REBINDABLE_ACTIONS.has(action) or physical_keycode == 0:
		return false
	var prev_kc := _get_effective_key(action)
	# Prevent duplicate keyboard bindings across both primary and secondary default keys
	for other in REBINDABLE_ACTIONS:
		if other == action:
			continue
		var other_primary := _get_effective_key(other)
		if other_primary == physical_keycode:
			if prev_kc != 0:
				key_bindings[other] = prev_kc
			else:
				key_bindings.erase(other)
		elif InputMap.has_action(other):
			var had_secondary_collision := false
			var kept_ev: Array[InputEvent] = []
			for ev in InputMap.action_get_events(other):
				if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == physical_keycode:
					had_secondary_collision = true
				else:
					kept_ev.append(ev)
			if had_secondary_collision:
				InputMap.action_erase_events(other)
				for ev_out in kept_ev:
					InputMap.action_add_event(other, ev_out)
	key_bindings[action] = physical_keycode
	_apply_key_bindings()
	if persist:
		save_settings()
	bindings_changed.emit()
	settings_changed.emit()
	return true


func reset_key_bindings() -> void:
	key_bindings.clear()
	for action in _default_key_events.keys():
		var act := String(action)
		if not InputMap.has_action(act):
			continue
		var kept: Array[InputEvent] = []
		for ev in InputMap.action_get_events(act):
			if not (ev is InputEventKey):
				kept.append(ev)
		var orig_keys: Array = _default_key_events[act]
		for ok in orig_keys:
			if ok is InputEvent:
				kept.append((ok as InputEvent).duplicate())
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


func _is_valid_gamepad_binding(binding: Dictionary) -> bool:
	var btype := String(binding.get("type", ""))
	if btype == "button":
		return binding.has("index") and int(binding["index"]) >= 0
	if btype == "axis":
		var d := int(binding.get("dir", 0))
		return binding.has("axis") and int(binding["axis"]) >= 0 and (d == 1 or d == -1)
	return false


func _normalize_gamepad_binding(binding: Dictionary) -> Dictionary:
	var btype := String(binding.get("type", ""))
	if btype == "button":
		return { "type": "button", "index": int(binding["index"]) }
	if btype == "axis":
		return { "type": "axis", "axis": int(binding["axis"]), "dir": 1 if int(binding.get("dir", 1)) >= 0 else -1 }
	return {}


func _binding_equals(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	var ta := String(a.get("type", ""))
	if ta != String(b.get("type", "")):
		return false
	if ta == "button":
		return int(a.get("index", -1)) == int(b.get("index", -1))
	if ta == "axis":
		return int(a.get("axis", -1)) == int(b.get("axis", -1)) and int(a.get("dir", 0)) == int(b.get("dir", 0))
	return false


func _get_effective_gamepad(action: String) -> Dictionary:
	if gamepad_bindings.has(action) and gamepad_bindings[action] is Dictionary:
		return gamepad_bindings[action] as Dictionary
	if _default_joy_primary.has(action):
		return _default_joy_primary[action] as Dictionary
	return {}


func _apply_gamepad_bindings() -> void:
	for action in GAMEPAD_REBINDABLE_ACTIONS:
		if not gamepad_bindings.has(action) or not InputMap.has_action(action):
			continue
		var b_raw: Variant = gamepad_bindings[action]
		if not (b_raw is Dictionary):
			continue
		var b := _normalize_gamepad_binding(b_raw as Dictionary)
		if not _is_valid_gamepad_binding(b):
			continue
		var kept: Array[InputEvent] = []
		for ev in InputMap.action_get_events(action):
			if not (ev is InputEventJoypadButton) and not (ev is InputEventJoypadMotion):
				kept.append(ev)
		if String(b["type"]) == "button":
			var bev := InputEventJoypadButton.new()
			bev.button_index = int(b["index"]) as JoyButton
			kept.append(bev)
		else:
			var mev := InputEventJoypadMotion.new()
			mev.axis = int(b["axis"]) as JoyAxis
			mev.axis_value = float(b["dir"])
			kept.append(mev)
		InputMap.action_erase_events(action)
		for ev_out in kept:
			InputMap.action_add_event(action, ev_out)


func rebind_gamepad(action: String, binding: Dictionary, persist: bool = true) -> bool:
	if not GAMEPAD_REBINDABLE_ACTIONS.has(action):
		return false
	var norm := _normalize_gamepad_binding(binding)
	if not _is_valid_gamepad_binding(norm):
		return false
	var prev := _get_effective_gamepad(action)
	for other in GAMEPAD_REBINDABLE_ACTIONS:
		if other == action:
			continue
		var other_b := _get_effective_gamepad(other)
		if _binding_equals(other_b, norm):
			if not prev.is_empty():
				gamepad_bindings[other] = prev.duplicate(true)
			else:
				gamepad_bindings.erase(other)
	gamepad_bindings[action] = norm
	_apply_gamepad_bindings()
	if persist:
		save_settings()
	bindings_changed.emit()
	settings_changed.emit()
	return true


func reset_gamepad_bindings() -> void:
	gamepad_bindings.clear()
	for action in _default_joy_events.keys():
		var act := String(action)
		if not InputMap.has_action(act):
			continue
		var kept: Array[InputEvent] = []
		for ev in InputMap.action_get_events(act):
			if not (ev is InputEventJoypadButton) and not (ev is InputEventJoypadMotion):
				kept.append(ev)
		var orig_joy: Array = _default_joy_events[act]
		for oj in orig_joy:
			if oj is InputEvent:
				kept.append((oj as InputEvent).duplicate())
		InputMap.action_erase_events(act)
		for ev_out in kept:
			InputMap.action_add_event(act, ev_out)
	save_settings()
	bindings_changed.emit()
	settings_changed.emit()


func format_gamepad_binding(binding: Dictionary, device_type: String = "XBOX") -> String:
	if binding.is_empty():
		return ""
	var dev := device_type.to_upper()
	var btype := String(binding.get("type", ""))
	if btype == "axis":
		var ax := int(binding.get("axis", -1))
		if ax == JOY_AXIS_TRIGGER_LEFT:
			if dev == "PLAYSTATION": return "L2"
			if dev == "SWITCH": return "ZL"
			return "LT"
		if ax == JOY_AXIS_TRIGGER_RIGHT:
			if dev == "PLAYSTATION": return "R2"
			if dev == "SWITCH": return "ZR"
			return "RT"
		var dir_s := "+" if int(binding.get("dir", 1)) >= 0 else "-"
		return "Axis%d%s" % [ax, dir_s]
	if btype == "button":
		var idx := int(binding.get("index", -1))
		match idx:
			JOY_BUTTON_A:
				if dev == "PLAYSTATION": return "(×)"
				if dev == "SWITCH": return "(B)"
				return "(A)"
			JOY_BUTTON_B:
				if dev == "PLAYSTATION": return "(○)"
				if dev == "SWITCH": return "(A)"
				return "(B)"
			JOY_BUTTON_X:
				if dev == "PLAYSTATION": return "(□)"
				if dev == "SWITCH": return "(Y)"
				return "(X)"
			JOY_BUTTON_Y:
				if dev == "PLAYSTATION": return "(△)"
				if dev == "SWITCH": return "(X)"
				return "(Y)"
			JOY_BUTTON_LEFT_SHOULDER:
				if dev == "PLAYSTATION": return "L1"
				if dev == "SWITCH": return "L"
				return "LB"
			JOY_BUTTON_RIGHT_SHOULDER:
				if dev == "PLAYSTATION": return "R1"
				if dev == "SWITCH": return "R"
				return "RB"
			JOY_BUTTON_LEFT_STICK:
				return "L3" if dev == "PLAYSTATION" else "LS"
			JOY_BUTTON_RIGHT_STICK:
				return "R3" if dev == "PLAYSTATION" else "RS"
			JOY_BUTTON_DPAD_UP:
				return "↑"
			JOY_BUTTON_DPAD_DOWN:
				return "↓"
			JOY_BUTTON_DPAD_LEFT:
				return "←"
			JOY_BUTTON_DPAD_RIGHT:
				return "→"
			JOY_BUTTON_START:
				if dev == "PLAYSTATION": return "Options"
				if dev == "SWITCH": return "+"
				return "Menu"
			JOY_BUTTON_BACK:
				if dev == "PLAYSTATION": return "Share"
				if dev == "SWITCH": return "-"
				return "View"
			_:
				return "Btn%d" % idx
	return ""


func get_gamepad_display(action: String, device_type: String = "XBOX") -> String:
	var b := _get_effective_gamepad(action)
	if not b.is_empty():
		return format_gamepad_binding(b, device_type)
	if action == "pogo_attack":
		var atk_lbl := get_gamepad_display("attack", device_type)
		return "↓+" + (atk_lbl if atk_lbl != "" else "(X)")
	return ""


func set_assist(dmg_mult: float, enemy_spd: float, shake: float, hitstop: float, persist: bool = true) -> void:
	assist_damage_mult = clampf(dmg_mult, 0.5, 1.0)
	assist_enemy_speed = clampf(enemy_spd, 0.7, 1.0)
	shake_scale = clampf(shake, 0.0, 1.0)
	hitstop_scale = clampf(hitstop, 0.0, 1.0)
	if persist:
		save_settings()
	settings_changed.emit()


func set_graphics_quality(tier: String, persist: bool = true) -> void:
	var norm := tier.to_lower()
	if not (norm in ["high", "medium", "low"]):
		norm = "high"
	graphics_quality = norm
	if persist:
		save_settings()
	settings_changed.emit()


func parse_resolution(res_str: String) -> Vector2i:
	var parts := res_str.to_lower().split("x")
	if parts.size() == 2:
		var w := int(parts[0])
		var h := int(parts[1])
		if w >= 640 and h >= 640:
			return Vector2i(w, h)
	return Vector2i(1280, 720)


func set_resolution(res_str: String, persist: bool = true) -> void:
	var norm := res_str.to_lower()
	window_resolution = norm if (norm in WINDOW_RESOLUTIONS) else "1280x720"
	window_mode = "windowed"
	apply_video_settings()
	if persist:
		save_settings()
	settings_changed.emit()


func set_accessibility(red_flash: bool, rumble: bool, persist: bool = true) -> void:
	reduce_flash = red_flash
	rumble_enabled = rumble
	if persist:
		save_settings()
	settings_changed.emit()


func set_video(mode: String, vsync: bool, fps: int, high_contrast: bool, persist: bool = true) -> void:
	var norm := mode.to_lower()
	window_mode = norm if (norm in ["windowed", "borderless", "fullscreen"]) else "windowed"
	vsync_enabled = vsync
	fps_cap = fps if (fps in [0, 60, 120]) else 0
	colorblind_high_contrast = high_contrast
	apply_video_settings()
	if persist:
		save_settings()
	settings_changed.emit()


func apply_video_settings() -> void:
	Engine.max_fps = fps_cap
	if DisplayServer.get_name() == "headless":
		return
	match window_mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var target := parse_resolution(window_resolution)
			var scr := DisplayServer.window_get_current_screen()
			var usable := DisplayServer.screen_get_usable_rect(scr)
			if usable.size.x > 0 and usable.size.y > 0:
				target.x = mini(target.x, usable.size.x)
				target.y = mini(target.y, usable.size.y)
				DisplayServer.window_set_size(target)
				DisplayServer.window_set_position(usable.position + (usable.size - target) / 2)
			else:
				DisplayServer.window_set_size(target)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)


func serialize() -> Dictionary:
	return {
		"key_layout_version": KEY_LAYOUT_VERSION,
		"locale": locale,
		"master_volume": master_volume,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"shake_scale": shake_scale,
		"hitstop_scale": hitstop_scale,
		"assist_damage_mult": assist_damage_mult,
		"assist_enemy_speed": assist_enemy_speed,
		"graphics_quality": graphics_quality,
		"window_mode": window_mode,
		"window_resolution": window_resolution,
		"vsync_enabled": vsync_enabled,
		"fps_cap": fps_cap,
		"colorblind_high_contrast": colorblind_high_contrast,
		"reduce_flash": reduce_flash,
		"rumble_enabled": rumble_enabled,
		"active_save_slot": active_save_slot,
		"key_bindings": key_bindings.duplicate(),
		"gamepad_bindings": gamepad_bindings.duplicate(true),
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
	var default_q := "medium" if (OS.get_name() == "Android" or OS.get_name() == "iOS") else "high"
	var q := String(data.get("graphics_quality", default_q)).to_lower()
	graphics_quality = q if (q in ["high", "medium", "low"]) else default_q
	var wm := String(data.get("window_mode", "windowed")).to_lower()
	window_mode = wm if (wm in ["windowed", "borderless", "fullscreen"]) else "windowed"
	var wr := String(data.get("window_resolution", "1280x720")).to_lower()
	window_resolution = wr if (wr in WINDOW_RESOLUTIONS) else "1280x720"
	vsync_enabled = bool(data.get("vsync_enabled", true))
	var fc := int(data.get("fps_cap", 0))
	fps_cap = fc if (fc in [0, 60, 120]) else 0
	colorblind_high_contrast = bool(data.get("colorblind_high_contrast", false))
	reduce_flash = bool(data.get("reduce_flash", false))
	rumble_enabled = bool(data.get("rumble_enabled", true))
	active_save_slot = clampi(int(data.get("active_save_slot", 1)), 1, 3)
	var kb: Variant = data.get("key_bindings", {})
	var gb: Variant = data.get("gamepad_bindings", {})
	if int(data.get("key_layout_version", 1)) < KEY_LAYOUT_VERSION:
		key_bindings = {}
		gamepad_bindings = {}
	else:
		key_bindings = kb.duplicate() if kb is Dictionary else {}
		gamepad_bindings = {}
		if gb is Dictionary:
			for act_k in (gb as Dictionary).keys():
				var act_s := String(act_k)
				var raw_v: Variant = (gb as Dictionary)[act_k]
				if GAMEPAD_REBINDABLE_ACTIONS.has(act_s) and raw_v is Dictionary:
					var norm := _normalize_gamepad_binding(raw_v as Dictionary)
					if _is_valid_gamepad_binding(norm):
						gamepad_bindings[act_s] = norm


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
		_apply_gamepad_bindings()
		return true
	return false
