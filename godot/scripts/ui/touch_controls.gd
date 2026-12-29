class_name TouchControls
extends CanvasLayer

## Comandi touch virtuali ibridi (Android, mobile Web e dispositivi touch).
## Nascosti automaticamente su Desktop e Web-Desktop finché non arriva un vero InputEventScreenTouch;
## si dissolvono discretamente appena si usa tastiera o gamepad.
## Rispetta la Safe Area (notch, fotocamere e barra gesture inferiore).

var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var _jump_queued: bool = false
var _meow_queued: bool = false
var _era_queued: bool = false

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2.ZERO
var _joy_radius: float = 68.0
var _touch_root: Control
var _joy_panel: Control
var _btn_root: Control
var _joy_canvas: _JoystickDraw
var _touch_buttons: Array[Button] = []
var _touch_btn_tweens: Dictionary = {}
var _touch_theme_cat: String = ""
var _era_btn: Button
var _era_pulse_tween: Tween
var _vis_tween: Tween
var _shown_state: bool = false


func _ready() -> void:
	layer = 20
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode():
		visible = false
		set_process(false)
		set_process_input(false)
		return
	_build_ui()
	_apply_safe_area_layout()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_apply_safe_area_layout)
	visible = false
	_touch_root.modulate.a = 0.0
	_shown_state = false


func _get_safe_margins() -> Dictionary:
	var left: float = 28.0
	var right: float = 24.0
	var bottom: float = 34.0
	if DisplayServer.get_name() != "headless" and get_viewport() != null:
		var win_sz: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx: float = vp_sz.x / float(win_sz.x)
			var sy: float = vp_sz.y / float(win_sz.y)
			left = maxf(left, float(safe.position.x) * sx + 18.0)
			var phys_r: int = maxi(0, win_sz.x - (safe.position.x + safe.size.x))
			var phys_b: int = maxi(0, win_sz.y - (safe.position.y + safe.size.y))
			right = maxf(right, float(phys_r) * sx + 18.0)
			bottom = maxf(bottom, float(phys_b) * sy + 24.0)
	return {"left": left, "right": right, "bottom": bottom}


func _apply_safe_area_layout() -> void:
	var m: Dictionary = _get_safe_margins()
	var s_left: float = float(m["left"])
	var s_right: float = float(m["right"])
	var s_bottom: float = float(m["bottom"])
	if _joy_panel != null:
		_joy_panel.offset_left = s_left
		_joy_panel.offset_right = s_left + 168.0
		_joy_panel.offset_bottom = -s_bottom
		_joy_panel.offset_top = -(s_bottom + 168.0)
	if _btn_root != null:
		_btn_root.offset_right = -s_right
		_btn_root.offset_left = -(s_right + 232.0)
		_btn_root.offset_bottom = -s_bottom
		_btn_root.offset_top = -(s_bottom + 172.0)


func pulse_era_button() -> void:
	if _era_btn == null or not visible:
		return
	if _era_pulse_tween != null and _era_pulse_tween.is_valid():
		_era_pulse_tween.kill()
	_era_btn.scale = Vector2.ONE
	_era_btn.modulate = Color.WHITE
	var glow_col := Color(1.0, 0.88, 0.56, 1.0) if GameState.active_cat == "nyx" else Color(0.70, 0.90, 1.0, 1.0)
	_era_pulse_tween = create_tween()
	for _i in range(2):
		_era_pulse_tween.tween_property(_era_btn, "scale", Vector2(1.13, 1.13), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_era_pulse_tween.parallel().tween_property(_era_btn, "modulate", glow_col, 0.22).set_ease(Tween.EASE_OUT)
		_era_pulse_tween.tween_property(_era_btn, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_era_pulse_tween.parallel().tween_property(_era_btn, "modulate", Color.WHITE, 0.28).set_ease(Tween.EASE_IN_OUT)


func consume_jump() -> bool:
	var v := _jump_queued
	_jump_queued = false
	return v


func consume_meow() -> bool:
	var v := _meow_queued
	_meow_queued = false
	return v


func consume_era_switch() -> bool:
	var v := _era_queued
	_era_queued = false
	return v


func _set_touch_visible(should_show: bool) -> void:
	if should_show == _shown_state:
		return
	_shown_state = should_show
	if _vis_tween != null and _vis_tween.is_valid():
		_vis_tween.kill()
	if should_show:
		visible = true
		_vis_tween = create_tween()
		_vis_tween.tween_property(_touch_root, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_reset_joystick()
		_jump_queued = false
		_meow_queued = false
		_era_queued = false
		_vis_tween = create_tween()
		_vis_tween.tween_property(_touch_root, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_vis_tween.tween_callback(func() -> void:
			if not _shown_state:
				visible = false
		)


func _process(_delta: float) -> void:
	var should_show := GameState.input_mode == GameState.InputMode.TOUCH and GameState.is_playing and not GameState.is_paused
	_set_touch_visible(should_show)
	if _touch_theme_cat != GameState.active_cat:
		_touch_theme_cat = GameState.active_cat
		var future := GameState.active_cat == "nyx"
		for btn in _touch_buttons:
			var sb := btn.get_theme_stylebox(&"normal") as StyleBoxFlat
			var sb_pressed := btn.get_theme_stylebox(&"pressed") as StyleBoxFlat
			if sb != null:
				sb.bg_color = Color(0.22, 0.14, 0.10, 0.82) if not future else Color(0.075, 0.105, 0.16, 0.86)
				sb.border_color = Color(0.86, 0.64, 0.38, 0.52) if not future else Color(0.58, 0.78, 1.0, 0.58)
				sb.set_border_width_all(2)
			if sb_pressed != null and sb != null:
				sb_pressed.bg_color = sb.bg_color.lightened(0.18)
				sb_pressed.border_color = Color(1.0, 0.92, 0.72, 0.88) if not future else Color(0.80, 0.94, 1.0, 0.92)
		if _joy_canvas != null:
			_joy_canvas.queue_redraw()


func _build_ui() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	# --- Joystick virtuale in basso a sinistra ---
	_joy_panel = Control.new()
	_joy_panel.anchor_left = 0.0
	_joy_panel.anchor_right = 0.0
	_joy_panel.anchor_top = 1.0
	_joy_panel.anchor_bottom = 1.0
	_joy_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.add_child(_joy_panel)

	_joy_canvas = _JoystickDraw.new()
	_joy_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_joy_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_panel.add_child(_joy_canvas)

	# --- Pulsanti rapidi in basso a destra ---
	_btn_root = Control.new()
	_btn_root.anchor_left = 1.0
	_btn_root.anchor_right = 1.0
	_btn_root.anchor_top = 1.0
	_btn_root.anchor_bottom = 1.0
	_btn_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.add_child(_btn_root)

	var jump_btn := _make_action_button("Salta", Vector2(128, 72), Vector2(92, 92), Color(0.86, 0.62, 0.28, 0.72))
	jump_btn.button_down.connect(func() -> void: _jump_queued = true)
	_btn_root.add_child(jump_btn)

	var meow_btn := _make_action_button("Zampa", Vector2(36, 90), Vector2(74, 74), Color(0.42, 0.56, 0.84, 0.70))
	meow_btn.button_down.connect(func() -> void: _meow_queued = true)
	_btn_root.add_child(meow_btn)

	_era_btn = _make_action_button("Epoca", Vector2(122, 0), Vector2(96, 56), Color(0.28, 0.24, 0.34, 0.78))
	_era_btn.button_down.connect(func() -> void: _era_queued = true)
	_btn_root.add_child(_era_btn)


func _make_action_button(label: String, pos: Vector2, size_vec: Vector2, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.position = pos
	btn.size = size_vec
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_color_override(&"font_color", Color(0.98, 0.95, 0.88))
	btn.add_theme_font_size_override(&"font_size", 18)

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(1.0, 0.92, 0.76, 0.42)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(minf(size_vec.x, size_vec.y) * 0.5))
	btn.add_theme_stylebox_override(&"normal", sb)
	_touch_buttons.append(btn)

	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg_col.lightened(0.20)
	sb_p.border_color = Color(1.0, 0.95, 0.82, 0.88)
	btn.add_theme_stylebox_override(&"pressed", sb_p)
	btn.add_theme_stylebox_override(&"hover", sb)
	btn.pivot_offset = size_vec * 0.5

	var btn_id: int = btn.get_instance_id()
	btn.button_down.connect(func() -> void:
		var old_tw: Tween = _touch_btn_tweens.get(btn_id, null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.055).set_ease(Tween.EASE_OUT)
		_touch_btn_tweens[btn_id] = tw
	)
	btn.button_up.connect(func() -> void:
		var old_tw: Tween = _touch_btn_tweens.get(btn_id, null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		_touch_btn_tweens[btn_id] = tw
	)
	return btn


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		_reset_joystick()
		return
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.38:
		_reset_joystick()
		return
	if not GameState.is_playing or GameState.is_paused:
		_reset_joystick()
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		GameState.set_input_mode(GameState.InputMode.TOUCH)
		if not _shown_state:
			_set_touch_visible(true)
		var vp_w := get_viewport().get_visible_rect().size.x
		if te.pressed:
			# Cattura solo il lato sinistro per il joystick (i pulsanti a destra usano Button nativo)
			if _joy_touch_id == -1 and te.position.x < vp_w * 0.48:
				_joy_touch_id = te.index
				_joy_origin = _joy_panel.get_global_rect().get_center()
				_update_joystick(te.position)
		elif te.index == _joy_touch_id:
			_reset_joystick()
	elif event is InputEventScreenDrag:
		if not visible:
			return
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_id:
			_update_joystick(de.position)


func _update_joystick(screen_pos: Vector2) -> void:
	var delta := screen_pos - _joy_origin
	var dist := delta.length()
	var clamped := delta if dist <= _joy_radius else delta * (_joy_radius / dist)
	_joy_knob = clamped
	var norm := clamped / _joy_radius
	if norm.length() < 0.14:
		move_vector = Vector2.ZERO
		is_sprinting = false
	else:
		# Y dello schermo e' verso il basso: corrisponde a move_back (+y) in world_controller
		move_vector = Vector2(norm.x, norm.y)
		is_sprinting = norm.length() > 0.84
	_joy_canvas.knob_offset = _joy_knob
	_joy_canvas.queue_redraw()


func _reset_joystick() -> void:
	_joy_touch_id = -1
	_joy_knob = Vector2.ZERO
	move_vector = Vector2.ZERO
	is_sprinting = false
	if _joy_canvas != null:
		_joy_canvas.knob_offset = Vector2.ZERO
		_joy_canvas.queue_redraw()


class _JoystickDraw extends Control:
	var knob_offset: Vector2 = Vector2.ZERO

	func _draw() -> void:
		var center := size * 0.5
		var base_r := minf(size.x, size.y) * 0.44
		var future := GameState.active_cat == "nyx"
		draw_circle(center, base_r, Color(0.075, 0.055, 0.060, 0.68) if not future else Color(0.045, 0.070, 0.115, 0.72))
		draw_arc(center, base_r, 0.0, TAU, 36, Color(0.86, 0.64, 0.38, 0.58) if not future else Color(0.58, 0.78, 1.0, 0.62), 2.5, true)
		var knob_pos := center + knob_offset
		draw_circle(knob_pos, base_r * 0.40, Color(0.96, 0.78, 0.46, 0.78) if not future else Color(0.52, 0.72, 0.96, 0.82))
		draw_arc(knob_pos, base_r * 0.40, 0.0, TAU, 24, Color(1.0, 0.94, 0.82, 0.66) if not future else Color(0.72, 0.88, 1.0, 0.70), 2.0, true)
