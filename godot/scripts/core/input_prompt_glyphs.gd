class_name InputPromptGlyphs
extends RefCounted

## Auto-rilevamento del dispositivo di input e resa dinamica dei glifi dall'InputMap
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


static func _canonical_action(action: String) -> String:
	match action:
		"move_forward":
			return "move_up"
		"move_back":
			return "move_down"
		"jump":
			return "cat_agility"
		"meow":
			return "cat_paw"
		"cat_call":
			return "cat_meow"
		"switch_era":
			return "era_switch"
		_:
			return action


static func key_label_for_action(action: String) -> String:
	var act: String = _canonical_action(action)
	if not InputMap.has_action(act):
		return "?"
	var events: Array[InputEvent] = InputMap.action_get_events(act)
	for ev in events:
		if ev is InputEventKey:
			var ke := ev as InputEventKey
			var code: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
			if code != KEY_NONE:
				if code == KEY_SPACE:
					return "Spazio" if Loc.current_lang == "it" else "Space"
				if code == KEY_ESCAPE:
					return "Esc"
				if code == KEY_TAB:
					return "Tab"
				return OS.get_keycode_string(code)
	return "?"


static func glyph(action: String) -> String:
	var act: String = _canonical_action(action)
	match active_device:
		DeviceType.GAMEPAD_PLAYSTATION:
			return _ps_glyph(act)
		DeviceType.GAMEPAD_XBOX:
			return _xbox_glyph(act)
		DeviceType.TOUCH:
			return _touch_glyph(act)
		_:
			match act:
				"move":
					return "%s%s%s%s" % [
						key_label_for_action("move_up"),
						key_label_for_action("move_left"),
						key_label_for_action("move_down"),
						key_label_for_action("move_right"),
					]
				_:
					return key_label_for_action(act)


static func _xbox_glyph(action: String) -> String:
	match action:
		"move":
			return "LS"
		"cat_agility":
			return "A"
		"cat_paw":
			return "X"
		"cat_meow":
			return "Y"
		"era_switch":
			return "RB"
		"pause":
			return "Menu"
		"back":
			return "B"
		"confirm":
			return "A"
		_:
			return action.to_upper()


static func _ps_glyph(action: String) -> String:
	match action:
		"move":
			return "L"
		"cat_agility":
			return "✕"
		"cat_paw":
			return "□"
		"cat_meow":
			return "△"
		"era_switch":
			return "R1"
		"pause":
			return "Options"
		"back":
			return "○"
		"confirm":
			return "✕"
		_:
			return action.to_upper()


static func _touch_glyph(action: String) -> String:
	match action:
		"move":
			return "Stick"
		"cat_agility":
			return "Salta" if Loc.current_lang == "it" else "Jump"
		"cat_paw":
			return "Zampa" if Loc.current_lang == "it" else "Paw"
		"cat_meow":
			return "Miao" if Loc.current_lang == "it" else "Meow"
		"era_switch":
			return "Epoca" if Loc.current_lang == "it" else "Era"
		_:
			return ""
