class_name TouchControls
extends CanvasLayer

## Comandi touch virtuali ibridi (Android, mobile Web e dispositivi touch).
## Nascosti automaticamente su Desktop e Web-Desktop finché non arriva un vero InputEventScreenTouch;
## si dissolvono discretamente appena si usa tastiera o gamepad.
## Rispetta la Safe Area (notch, fotocamere e barra gesture inferiore).

var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var is_jump_held: bool = false
var is_paw_held: bool = false
var _jump_queued: bool = false
var _meow_queued: bool = false
var _paw_released_queued: bool = false
var _cat_call_queued: bool = false
var _rest_queued: bool = false
var _miao_holding: bool = false
var _miao_hold_timer: float = 0.0
var _miao_rest_fired: bool = false
var _era_queued: bool = false
var observe_mode_active: bool = false

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_rest_pos: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2.ZERO
var _joy_radius: float = 68.0
var _joy_active_alpha: float = 0.35
var _joy_alpha_tween: Tween
var _touch_root: Control
var _joy_panel: Control
var _btn_root: Control
var _joy_canvas: _JoystickDraw
var _touch_buttons: Array[Button] = []
var _action_glyphs: Array[Control] = []
var _touch_btn_tweens: Dictionary = {}
var _touch_theme_cat: String = ""
var _era_btn: Button
var _era_pulse_tween: Tween
var _vis_tween: Tween
var _shown_state: bool = false


func _ready() -> void:
	layer = 20
	var cmd_args := OS.get_cmdline_args()
	var usr_args := OS.get_cmdline_user_args()
	var is_capture := (
		cmd_args.has("--capture-native-screenshots")
		or usr_args.has("--capture-native-screenshots")
		or cmd_args.has("--capture-workbench")
		or usr_args.has("--capture-workbench")
		or cmd_args.has("--capture-workbench-props")
		or usr_args.has("--capture-workbench-props")
		or GameState.is_dailies_mode()
		or GameState.is_workbench_mode()
		or GameState.is_verify_playthrough_mode()
		or GameState.is_audit_materials_mode()
	)
	if is_capture:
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
	if _joy_panel != null:
		_joy_panel.visible = false
	if _btn_root != null:
		_btn_root.visible = false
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
		_joy_panel.modulate.a = _joy_active_alpha
		_joy_rest_pos = Vector2(_joy_panel.offset_left, _joy_panel.offset_top)
	if _btn_root != null:
		_btn_root.offset_right = -s_right
		_btn_root.offset_left = -(s_right + 238.0)
		_btn_root.offset_bottom = -s_bottom
		_btn_root.offset_top = -(s_bottom + 178.0)


func pulse_era_button(single_beat: bool = true) -> void:
	if _era_btn == null or not visible:
		return
	if _era_pulse_tween != null and _era_pulse_tween.is_valid():
		_era_pulse_tween.kill()
	_era_btn.scale = Vector2.ONE
	_era_btn.modulate = Color.WHITE
	var glow_col := Color(1.0, 0.88, 0.56, 1.0) if GameState.active_cat == "nyx" else Color(0.70, 0.90, 1.0, 1.0)
	_era_pulse_tween = create_tween()
	var beats: int = 1 if single_beat else 2
	for _i in range(beats):
		_era_pulse_tween.tween_property(_era_btn, "scale", Vector2(1.14, 1.14), 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_era_pulse_tween.parallel().tween_property(_era_btn, "modulate", glow_col, 0.24).set_ease(Tween.EASE_OUT)
		_era_pulse_tween.tween_property(_era_btn, "scale", Vector2.ONE, 0.34).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_era_pulse_tween.parallel().tween_property(_era_btn, "modulate", Color.WHITE, 0.34).set_ease(Tween.EASE_IN_OUT)


func consume_jump() -> bool:
	var v := _jump_queued
	_jump_queued = false
	return v


func consume_meow() -> bool:
	var v := _meow_queued
	_meow_queued = false
	return v


func consume_paw_released() -> bool:
	var v := _paw_released_queued
	_paw_released_queued = false
	return v


func consume_cat_call() -> bool:
	var v := _cat_call_queued
	_cat_call_queued = false
	return v


func consume_rest() -> bool:
	var v := _rest_queued
	_rest_queued = false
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
		if _joy_panel != null:
			_joy_panel.visible = true
		if _btn_root != null:
			_btn_root.visible = true
		_vis_tween = create_tween()
		_vis_tween.tween_property(_touch_root, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_reset_joystick()
		is_jump_held = false
		is_paw_held = false
		_jump_queued = false
		_meow_queued = false
		_paw_released_queued = false
		_cat_call_queued = false
		_rest_queued = false
		_miao_holding = false
		_miao_hold_timer = 0.0
		_miao_rest_fired = false
		_era_queued = false
		_vis_tween = create_tween()
		_vis_tween.tween_property(_touch_root, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_vis_tween.tween_callback(func() -> void:
			if not _shown_state:
				visible = false
				if _joy_panel != null:
					_joy_panel.visible = false
				if _btn_root != null:
					_btn_root.visible = false
		)


func _process(delta: float) -> void:
	if _miao_holding and not _miao_rest_fired:
		_miao_hold_timer += delta
		if _miao_hold_timer >= 0.45:
			_miao_rest_fired = true
			_rest_queued = true
	var should_show := GameState.input_mode == GameState.InputMode.TOUCH and GameState.is_playing and not GameState.is_paused and not observe_mode_active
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
		for g in _action_glyphs:
			g.queue_redraw()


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

	var jump_btn := _make_action_button("Salta", "jump", Vector2(132, 74), Vector2(92, 92), Color(0.063, 0.075, 0.102, 0.82))
	jump_btn.button_down.connect(func() -> void:
		_jump_queued = true
		is_jump_held = true
	)
	jump_btn.button_up.connect(func() -> void:
		is_jump_held = false
	)
	_btn_root.add_child(jump_btn)

	var meow_btn := _make_action_button("Zampa", "paw", Vector2(34, 92), Vector2(78, 78), Color(0.063, 0.075, 0.102, 0.82))
	meow_btn.button_down.connect(func() -> void:
		_meow_queued = true
		is_paw_held = true
	)
	meow_btn.button_up.connect(func() -> void:
		is_paw_held = false
		_paw_released_queued = true
	)
	_btn_root.add_child(meow_btn)

	_era_btn = _make_action_button("Epoca", "era", Vector2(124, 2), Vector2(100, 56), Color(0.063, 0.075, 0.102, 0.84))
	_era_btn.button_down.connect(func() -> void: _era_queued = true)
	_btn_root.add_child(_era_btn)

	var miao_btn := _make_action_button("Miao", "miao", Vector2(46, 12), Vector2(62, 48), Color(0.063, 0.075, 0.102, 0.78))
	miao_btn.button_down.connect(func() -> void:
		_miao_holding = true
		_miao_hold_timer = 0.0
		_miao_rest_fired = false
	)
	miao_btn.button_up.connect(func() -> void:
		if _miao_holding and not _miao_rest_fired:
			_cat_call_queued = true
		_miao_holding = false
		_miao_hold_timer = 0.0
		_miao_rest_fired = false
	)
	_btn_root.add_child(miao_btn)


func _make_action_button(label: String, glyph_kind: String, pos: Vector2, size_vec: Vector2, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.position = pos
	btn.size = size_vec
	btn.focus_mode = Control.FOCUS_NONE

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.78, 0.64, 0.42, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(minf(size_vec.x, size_vec.y) * 0.5))
	btn.add_theme_stylebox_override(&"normal", sb)
	_touch_buttons.append(btn)

	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg_col.lightened(0.22)
	sb_p.border_color = Color(1.0, 0.90, 0.66, 0.94)
	sb_p.set_border_width_all(2)
	btn.add_theme_stylebox_override(&"pressed", sb_p)
	btn.add_theme_stylebox_override(&"hover", sb)
	btn.pivot_offset = size_vec * 0.5

	var content := VBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override(&"separation", 2)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(content)

	var glyph := _ActionGlyph.new()
	glyph.kind = glyph_kind
	glyph.custom_minimum_size = Vector2(22, 22) if (glyph_kind != "era" and glyph_kind != "miao") else Vector2(18, 16)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(glyph)
	_action_glyphs.append(glyph)

	var lbl := Label.new()
	lbl.text = label
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override(&"font_size", 13 if (glyph_kind != "era" and glyph_kind != "miao") else 11)
	lbl.add_theme_color_override(&"font_color", Color(0.94, 0.89, 0.81))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(lbl)

	var btn_id: int = btn.get_instance_id()
	btn.button_down.connect(func() -> void:
		var old_tw: Tween = _touch_btn_tweens.get(btn_id, null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(0.92, 0.92), 0.055).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate", Color(1.10, 1.04, 0.92, 1.0), 0.055).set_ease(Tween.EASE_OUT)
		_touch_btn_tweens[btn_id] = tw
	)
	btn.button_up.connect(func() -> void:
		var old_tw: Tween = _touch_btn_tweens.get(btn_id, null) as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(btn, "modulate", Color.WHITE, 0.14).set_ease(Tween.EASE_OUT)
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
	if not GameState.is_playing or GameState.is_paused or observe_mode_active:
		_reset_joystick()
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		GameState.set_input_mode(GameState.InputMode.TOUCH)
		if not _shown_state:
			_set_touch_visible(true)
		var vp_w := get_viewport().get_visible_rect().size.x
		if te.pressed:
			# Joystick semi-flottante nella meta sinistra: si centra dolcemente dove appoggi il pollice (entro safe-area)
			if _joy_touch_id == -1 and te.position.x < vp_w * 0.48:
				_joy_touch_id = te.index
				_joy_origin = te.position
				if _joy_panel != null and get_viewport() != null:
					var vp_h := get_viewport().get_visible_rect().size.y
					var sm: Dictionary = _get_safe_margins()
					var s_left: float = float(sm["left"])
					var s_bottom: float = float(sm["bottom"])
					var half_sz := Vector2(84.0, 84.0)
					_joy_panel.offset_left = clampf(te.position.x - half_sz.x, maxf(12.0, s_left * 0.75), vp_w * 0.46)
					_joy_panel.offset_right = _joy_panel.offset_left + 168.0
					_joy_panel.offset_top = clampf(te.position.y - vp_h - half_sz.y, -vp_h + 18.0, -(s_bottom + 152.0))
					_joy_panel.offset_bottom = _joy_panel.offset_top + 168.0
					_set_joy_alpha(0.96, 0.10)
				_update_joystick(te.position)
		elif te.index == _joy_touch_id:
			_reset_joystick()
	elif event is InputEventScreenDrag:
		if not visible:
			return
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_id:
			_update_joystick(de.position)


func _set_joy_alpha(target_a: float, dur: float) -> void:
	if _joy_panel == null:
		return
	if _joy_alpha_tween != null and _joy_alpha_tween.is_valid():
		_joy_alpha_tween.kill()
	_joy_alpha_tween = create_tween()
	_joy_alpha_tween.tween_property(_joy_panel, "modulate:a", target_a, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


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
	if _joy_panel != null:
		_joy_panel.offset_left = _joy_rest_pos.x
		_joy_panel.offset_right = _joy_rest_pos.x + 168.0
		_joy_panel.offset_top = _joy_rest_pos.y
		_joy_panel.offset_bottom = _joy_rest_pos.y + 168.0
		_set_joy_alpha(0.35, 0.24)
	if _joy_canvas != null:
		_joy_canvas.knob_offset = Vector2.ZERO
		_joy_canvas.queue_redraw()


class _JoystickDraw extends Control:
	var knob_offset: Vector2 = Vector2.ZERO

	func _draw() -> void:
		var center := size * 0.5
		var base_r := minf(size.x, size.y) * 0.44
		var future := GameState.active_cat == "nyx"
		draw_circle(center, base_r, Color(0.063, 0.075, 0.102, 0.72) if not future else Color(0.045, 0.070, 0.115, 0.76))
		draw_arc(center, base_r, 0.0, TAU, 36, Color(0.78, 0.64, 0.42, 0.60) if not future else Color(0.58, 0.78, 1.0, 0.64), 2.0, true)
		var knob_pos := center + knob_offset
		draw_circle(knob_pos, base_r * 0.38, Color(0.94, 0.76, 0.44, 0.84) if not future else Color(0.56, 0.76, 0.98, 0.86))
		draw_arc(knob_pos, base_r * 0.38, 0.0, TAU, 24, Color(0.98, 0.92, 0.80, 0.72) if not future else Color(0.76, 0.90, 1.0, 0.76), 1.8, true)


class _ActionGlyph extends Control:
	var kind: String = "paw"

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.95, 0.86, 0.68) if GameState.active_cat == "sol" else Color(0.78, 0.90, 1.0)
		match kind:
			"paw":
				draw_circle(c + Vector2(0.0, 3.0), 4.2, col)
				draw_circle(c + Vector2(-5.2, -2.2), 2.1, col)
				draw_circle(c + Vector2(0.0, -4.6), 2.3, col)
				draw_circle(c + Vector2(5.2, -2.2), 2.1, col)
			"jump":
				var pts := PackedVector2Array([
					c + Vector2(-7.0, 3.5),
					c + Vector2(0.0, -4.5),
					c + Vector2(7.0, 3.5),
				])
				draw_polyline(pts, col, 2.4, true)
				draw_line(c + Vector2(-5.0, 7.0), c + Vector2(5.0, 7.0), col, 2.0, true)
			"era":
				# Clessidra / doppia orbita 1956 <-> 2056
				draw_arc(c, 6.2, 0.25, PI - 0.25, 16, col, 1.9, true)
				draw_arc(c, 6.2, PI + 0.25, TAU - 0.25, 16, col, 1.9, true)
				draw_circle(c + Vector2(-6.0, 0.0), 1.6, col)
				draw_circle(c + Vector2(6.0, 0.0), 1.6, col)
			"miao":
				# Piccole onde sonore morbide (richiamo felino)
				draw_circle(c + Vector2(-3.5, 0.0), 2.1, col)
				draw_arc(c + Vector2(-2.0, 0.0), 4.6, -0.78, 0.78, 12, col, 1.7, true)
				draw_arc(c + Vector2(-2.0, 0.0), 7.8, -0.68, 0.68, 12, Color(col.r, col.g, col.b, 0.72), 1.5, true)
