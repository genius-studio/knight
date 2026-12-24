extends Node

signal device_changed(device_type: String)

const DEVICE_KEYBOARD := "KEYBOARD"
const DEVICE_XBOX := "XBOX"
const DEVICE_PLAYSTATION := "PLAYSTATION"
const DEVICE_SWITCH := "SWITCH"

var current_device: String = DEVICE_KEYBOARD

const PROMPTS := {
	DEVICE_KEYBOARD: {
		"move": "A/D",
		"jump": "Space",
		"attack": "J",
		"dash": "Shift",
		"skill": "U",
		"heal": "Q",
		"interact": "F",
		"pause": "Esc",
		"pogo": "S+J",
	},
	DEVICE_XBOX: {
		"move": "LS/D-Pad",
		"jump": "(A)",
		"attack": "(X)",
		"dash": "(B)/RT",
		"skill": "(Y)/LB",
		"heal": "RB",
		"interact": "D-Pad ↑",
		"pause": "Menu",
		"pogo": "↓+(X)",
	},
	DEVICE_PLAYSTATION: {
		"move": "LS/D-Pad",
		"jump": "(×)",
		"attack": "(□)",
		"dash": "(○)/R2",
		"skill": "(△)/L1",
		"heal": "R1",
		"interact": "D-Pad ↑",
		"pause": "Options",
		"pogo": "↓+(□)",
	},
	DEVICE_SWITCH: {
		"move": "LS/D-Pad",
		"jump": "(B)",
		"attack": "(Y)",
		"dash": "(A)/ZR",
		"skill": "(X)/L",
		"heal": "R",
		"interact": "D-Pad ↑",
		"pause": "+",
		"pogo": "↓+(Y)",
	},
}


func _ready() -> void:
	SettingsManager.bindings_changed.connect(func(): device_changed.emit(current_device))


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
			var d := SettingsManager.get_key_display("move_down")
			var a := SettingsManager.get_key_display("attack")
			if d != "" and a != "":
				return "%s+%s" % [d, a]
		elif SettingsManager.key_bindings.has(action):
			var custom := SettingsManager.get_key_display(action)
			if custom != "":
				return custom
	var table: Dictionary = PROMPTS.get(current_device, PROMPTS[DEVICE_KEYBOARD])
	return String(table.get(action, action.to_upper()))


func is_gamepad() -> bool:
	return current_device != DEVICE_KEYBOARD


func get_device_label() -> String:
	match current_device:
		DEVICE_XBOX: return "Xbox"
		DEVICE_PLAYSTATION: return "PlayStation"
		DEVICE_SWITCH: return "Switch"
		_: return LocaleManager.t("ui.hud.device_keyboard", "Keyboard")
