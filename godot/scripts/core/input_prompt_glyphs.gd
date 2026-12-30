class_name InputPromptGlyphs
extends RefCounted

## Auto-rilevamento del dispositivo di input e resa dinamica dei glifi
## (Tastiera/Mouse, Xbox/Generico, PlayStation DualShock/DualSense, Touch).

enum DeviceType { KEYBOARD_MOUSE, GAMEPAD_XBOX, GAMEPAD_PLAYSTATION, TOUCH }

static var active_device: DeviceType = DeviceType.KEYBOARD_MOUSE


static func detect_from_event(event: InputEvent) -> DeviceType:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		active_device = DeviceType.TOUCH
	elif event is InputEventKey or event is InputEventMouseButton:
		active_device = DeviceType.KEYBOARD_MOUSE
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadMotion:
			var jm := event as InputEventJoypadMotion
			if absf(jm.axis_value) < 0.35:
				return active_device
		var dev_id: int = event.device
		var jname: String = Input.get_joy_name(dev_id).to_lower()
		if (
			jname.find("dualsense") >= 0
			or jname.find("dualshock") >= 0
			or jname.find("ps4") >= 0
			or jname.find("ps5") >= 0
			or jname.find("sony") >= 0
		):
			active_device = DeviceType.GAMEPAD_PLAYSTATION
		else:
			active_device = DeviceType.GAMEPAD_XBOX
	return active_device


static func device_display_name() -> String:
	match active_device:
		DeviceType.GAMEPAD_PLAYSTATION:
			return "PlayStation"
		DeviceType.GAMEPAD_XBOX:
			return "Xbox / Controller"
		DeviceType.TOUCH:
			return "Touch"
		_:
			return "Tastiera / Mouse" if Loc.current_lang == "it" else "Keyboard / Mouse"


static func key_label_for_action(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	for ev in events:
		if ev is InputEventKey:
			var ke := ev as InputEventKey
			var code: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
			if code != KEY_NONE:
				return OS.get_keycode_string(code)
	return "?"


static func glyph(action: String) -> String:
	match active_device:
		DeviceType.GAMEPAD_PLAYSTATION:
			return _ps_glyph(action)
		DeviceType.GAMEPAD_XBOX:
			return _xbox_glyph(action)
		DeviceType.TOUCH:
			return _touch_glyph(action)
		_:
			match action:
				"move":
					return "%s%s%s%s" % [
						key_label_for_action("move_forward"),
						key_label_for_action("move_left"),
						key_label_for_action("move_back"),
						key_label_for_action("move_right"),
					]
				"observe":
					return "P"
				"pause":
					return "Esc"
				_:
					return key_label_for_action(action)


static func _xbox_glyph(action: String) -> String:
	match action:
		"move":
			return "LS"
		"jump":
			return "A"
		"meow":
			return "X"
		"switch_era":
			return "RB"
		"cat_call":
			return "Y"
		"rest":
			return "L3"
		"scratch":
			return "LB"
		"pause":
			return "Menu"
		"back":
			return "B"
		"confirm":
			return "A"
		"observe":
			return "View"
		_:
			return action.to_upper()


static func _ps_glyph(action: String) -> String:
	match action:
		"move":
			return "L"
		"jump":
			return "✕"
		"meow":
			return "□"
		"switch_era":
			return "R1"
		"cat_call":
			return "△"
		"rest":
			return "L3"
		"scratch":
			return "L1"
		"pause":
			return "Options"
		"back":
			return "○"
		"confirm":
			return "✕"
		"observe":
			return "Touch"
		_:
			return action.to_upper()


static func _touch_glyph(action: String) -> String:
	match action:
		"move":
			return "Stick"
		"jump":
			return "Salta" if Loc.current_lang == "it" else "Jump"
		"meow":
			return "Zampa" if Loc.current_lang == "it" else "Paw"
		"switch_era":
			return "Epoca" if Loc.current_lang == "it" else "Era"
		"cat_call":
			return "Miao" if Loc.current_lang == "it" else "Meow"
		"rest":
			return "Riposa" if Loc.current_lang == "it" else "Rest"
		_:
			return ""
