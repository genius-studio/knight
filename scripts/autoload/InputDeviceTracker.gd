extends Node

signal device_changed(device_type: String)

const DEVICE_KEYBOARD := "KEYBOARD"
const DEVICE_XBOX := "XBOX"
const DEVICE_PLAYSTATION := "PLAYSTATION"
const DEVICE_SWITCH := "SWITCH"
const DEVICE_TOUCH := "TOUCH"

var current_device: String = DEVICE_KEYBOARD

const PROMPTS := {
	DEVICE_KEYBOARD: {
		"move": "A/D",
		"jump": "K",
		"attack": "J",
		"dash": "L",
		"skill": "H",
		"heal": "U",
		"interact": "F",
		"swap_weapon": "I",
		"toggle_map": "M",
		"pause": "Esc",
		"pogo": "N",
	},
	DEVICE_XBOX: {
		"move": "LS/D-Pad",
		"jump": "(A)",
		"attack": "(X)",
		"dash": "RT",
		"skill": "RB",
		"heal": "(B)",
		"interact": "↑",
		"swap_weapon": "(Y)",
		"toggle_map": "LB",
		"pause": "Menu",
		"pogo": "↓+(X)",
	},
	DEVICE_PLAYSTATION: {
		"move": "LS/D-Pad",
		"jump": "(×)",
		"attack": "(□)",
		"dash": "R2",
		"skill": "R1",
		"heal": "(○)",
		"interact": "↑",
		"swap_weapon": "(△)",
		"toggle_map": "L1",
		"pause": "Options",
		"pogo": "↓+(□)",
	},
	DEVICE_SWITCH: {
		"move": "LS/D-Pad",
		"jump": "(B)",
		"attack": "(Y)",
		"dash": "ZR",
		"skill": "R",
		"heal": "(A)",
		"interact": "↑",
		"swap_weapon": "(X)",
		"toggle_map": "L",
		"pause": "+",
		"pogo": "↓+(Y)",
	},
	DEVICE_TOUCH: {
		"move": "Stick",
		"jump": "Jump",
		"attack": "Atk",
		"dash": "Dash",
		"skill": "Spell",
		"heal": "Heal",
		"interact": "Use",
		"swap_weapon": "Swap",
		"toggle_map": "Map",
		"pause": "II",
		"pogo": "↓Atk",
	},
}


func _ready() -> void:
	SettingsManager.bindings_changed.connect(func(): device_changed.emit(current_device))
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and is_gamepad() and Input.get_connected_joypads().is_empty():
		current_device = DEVICE_KEYBOARD
		device_changed.emit(current_device)


func _input(event: InputEvent) -> void:
	var detected := ""
	if event is InputEventKey and event.pressed and not event.echo:
		detected = DEVICE_KEYBOARD
	elif event is InputEventMouseButton and event.pressed:
		detected = DEVICE_KEYBOARD
	elif event is InputEventJoypadButton and event.pressed:
		detected = _classify_joypad(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.38:
		detected = _classify_joypad(event.device)
	elif event is InputEventScreenTouch and event.pressed:
		detected = DEVICE_TOUCH

	if detected != "" and detected != current_device:
		current_device = detected
		device_changed.emit(current_device)


func _classify_joypad(device_id: int) -> String:
	var joy_name := Input.get_joy_name(device_id).to_lower()
	if joy_name.contains("playstation") or joy_name.contains("dualsense") or joy_name.contains("dualshock") or joy_name.contains("ps4") or joy_name.contains("ps5") or joy_name.contains("sony"):
		return DEVICE_PLAYSTATION
	if joy_name.contains("nintendo") or joy_name.contains("switch") or joy_name.contains("pro controller") or joy_name.contains("joy-con"):
		return DEVICE_SWITCH
	return DEVICE_XBOX


func get_prompt(action: String) -> String:
	if current_device == DEVICE_KEYBOARD:
		if action == "move":
			var l := SettingsManager.get_key_display("move_left")
			var r := SettingsManager.get_key_display("move_right")
			if l != "" and r != "":
				return "%s/%s" % [l, r]
		elif action == "pogo":
			var pk := SettingsManager.get_key_display("pogo_attack")
			return pk if pk != "" else "N"
		elif SettingsManager.key_bindings.has(action):
			var custom := SettingsManager.get_key_display(action)
			if custom != "":
				return custom
	elif is_gamepad():
		var lookup := "pogo_attack" if action == "pogo" else action
		if SettingsManager.GAMEPAD_REBINDABLE_ACTIONS.has(lookup):
			var g_lbl := SettingsManager.get_gamepad_display(lookup, current_device)
			if g_lbl != "":
				return g_lbl
	var table: Dictionary = PROMPTS.get(current_device, PROMPTS[DEVICE_KEYBOARD])
	return String(table.get(action, action.to_upper()))


func get_modal_hint(include_back: bool = true) -> String:
	var nav := "WASD"
	var confirm := "K"
	var back := "L"
	match current_device:
		DEVICE_XBOX:
			nav = "LS/D-Pad"
			confirm = "(A)"
			back = "(B)"
		DEVICE_PLAYSTATION:
			nav = "LS/D-Pad"
			confirm = "(×)"
			back = "(○)"
		DEVICE_SWITCH:
			nav = "LS/D-Pad"
			confirm = "(B)"
			back = "(A)"
		DEVICE_TOUCH:
			nav = LocaleManager.t("ui.hud.device_touch", "Touch")
			confirm = "Tap"
			back = "Back"
	if include_back:
		return LocaleManager.tf("ui.common.hint_modal_fmt", [nav, confirm, back], "%s: Navigate  •  %s: Confirm  •  %s: Back")
	return LocaleManager.tf("ui.common.hint_choose_fmt", [nav, confirm], "%s: Select  •  %s: Confirm")


func is_gamepad() -> bool:
	return current_device != DEVICE_KEYBOARD and current_device != DEVICE_TOUCH


func is_touch() -> bool:
	return current_device == DEVICE_TOUCH


func get_device_label() -> String:
	match current_device:
		DEVICE_XBOX: return "Xbox"
		DEVICE_PLAYSTATION: return "PlayStation"
		DEVICE_SWITCH: return "Switch"
		DEVICE_TOUCH: return LocaleManager.t("ui.hud.device_touch", "Touch")
		_: return LocaleManager.t("ui.hud.device_keyboard", "Keyboard")
