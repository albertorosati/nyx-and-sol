extends ColorRect
class_name SettingsPanel

## Menu Impostazioni completo a 4 schede (Video, Audio, Comandi, Accessibilita).
## Tema carta-ardesia & ottone, navigazione 100% controller/Steam Deck (LB/RB, B/Esc),
## nasconde automaticamente le voci solo-Desktop su Web e Android.

signal closed()

const CN_BG := Color(0.060, 0.070, 0.096, 0.96)
const CN_BORDER := Color(0.84, 0.70, 0.44, 0.62)
const CN_FOCUS := Color(0.98, 0.84, 0.48, 0.98)
const CN_TEXT := Color(0.94, 0.90, 0.82)
const CN_MUTED := Color(0.78, 0.72, 0.64)

var _font: Font = null
var _active_tab: int = 0
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _title_lbl: Label
var _hint_lbl: Label
var _close_btn: Button

# Video
var _vid_mode_btn: Button
var _vid_fps_btn: Button
var _vid_vsync_btn: Button
var _vid_quality_btn: Button
var _vid_grain_btn: Button
var _vid_desktop_rows: Array[Control] = []
var _vid_web_note: Label
var _lbl_vid_mode: Label
var _lbl_vid_fps: Label
var _lbl_vid_vsync: Label
var _lbl_vid_quality: Label
var _lbl_vid_grain: Label

# Audio
var _aud_master_sl: HSlider
var _aud_music_sl: HSlider
var _aud_amb_sl: HSlider
var _aud_sfx_sl: HSlider
var _aud_master_val: Label
var _aud_music_val: Label
var _aud_amb_val: Label
var _aud_sfx_val: Label
var _lbl_aud_master: Label
var _lbl_aud_music: Label
var _lbl_aud_amb: Label
var _lbl_aud_sfx: Label

# Comandi / Remapping
var _ctrl_hint_lbl: Label
var _ctrl_device_lbl: Label
var _ctrl_reset_btn: Button
var _remap_buttons: Dictionary = {}
var _remap_labels: Dictionary = {}
var _remapping_action: String = ""

# Accessibilita
var _acc_lang_btn: Button
var _acc_motion_btn: Button
var _acc_highlight_btn: Button
var _acc_haptics_btn: Button
var _acc_sub_btn: Button
var _lbl_acc_lang: Label
var _lbl_acc_motion: Label
var _lbl_acc_highlight: Label
var _lbl_acc_haptics: Label
var _lbl_acc_sub: Label


func setup(editorial_font: Font = null) -> void:
	_font = editorial_font
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.025, 0.028, 0.042, 0.80)
	visible = false

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 440)
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = CN_BG
	cstyle.border_color = CN_BORDER
	cstyle.set_border_width_all(2)
	cstyle.set_corner_radius_all(14)
	cstyle.set_content_margin_all(22)
	card.add_theme_stylebox_override(&"panel", cstyle)
	center.add_child(card)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override(&"separation", 12)
	card.add_child(root_box)

	var header_row := HBoxContainer.new()
	root_box.add_child(header_row)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override(&"font_size", 26)
	_title_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.88, 0.70))
	if _font != null:
		_title_lbl.add_theme_font_override(&"font", _font)
	header_row.add_child(_title_lbl)

	_close_btn = _make_btn("", false)
	_close_btn.custom_minimum_size = Vector2(110, 34)
	_close_btn.pressed.connect(close_panel)
	header_row.add_child(_close_btn)

	# Barra 4 schede
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 8)
	root_box.add_child(tab_row)
	for i in range(4):
		var tb := _make_btn("", i == 0)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		tb.pressed.connect(func() -> void: _switch_tab(idx))
		tab_row.add_child(tb)
		_tab_buttons.append(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(590, 268)
	root_box.add_child(scroll)

	var pages_holder := VBoxContainer.new()
	pages_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages_holder)

	_tab_pages.append(_build_video_page(pages_holder))
	_tab_pages.append(_build_audio_page(pages_holder))
	_tab_pages.append(_build_controls_page(pages_holder))
	_tab_pages.append(_build_access_page(pages_holder))

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override(&"font_size", 11)
	_hint_lbl.add_theme_color_override(&"font_color", CN_MUTED)
	root_box.add_child(_hint_lbl)

	SettingsManager.settings_changed.connect(refresh_texts)
	SettingsManager.language_changed.connect(func(_l: String) -> void: refresh_texts())
	SettingsManager.bindings_changed.connect(refresh_texts)
	SettingsManager.input_device_changed.connect(func(_d: int) -> void: refresh_texts())

	_switch_tab(0)
	refresh_texts()


func open_panel(start_tab: int = 0) -> void:
	_remapping_action = ""
	visible = true
	_switch_tab(clampi(start_tab, 0, 3))
	refresh_texts()
	if not _tab_buttons.is_empty():
		_tab_buttons[_active_tab].call_deferred("grab_focus")


func close_panel() -> void:
	_remapping_action = ""
	if not visible:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Cattura rimappatura tasto tastiera
	if not _remapping_action.is_empty():
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.echo:
				get_viewport().set_input_as_handled()
				var kc: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
				if kc == KEY_ESCAPE:
					_remapping_action = ""
				else:
					SettingsManager.set_key_binding(_remapping_action, kc)
					_remapping_action = ""
				refresh_texts()
		return

	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close_panel()
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			if jb.button_index == JOY_BUTTON_B:
				get_viewport().set_input_as_handled()
				close_panel()
			elif jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
				get_viewport().set_input_as_handled()
				_switch_tab((_active_tab + 3) % 4)
				_tab_buttons[_active_tab].grab_focus()
			elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				get_viewport().set_input_as_handled()
				_switch_tab((_active_tab + 1) % 4)
				_tab_buttons[_active_tab].grab_focus()


func _switch_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, 3)
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	for i in range(_tab_buttons.size()):
		_apply_btn_style(_tab_buttons[i], i == _active_tab)


func _build_video_page(parent: Control) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 10)
	parent.add_child(box)

	var is_desk: bool = SettingsManager.is_desktop_platform()

	var r_mode := _make_row(box)
	_lbl_vid_mode = _make_row_label(r_mode)
	_vid_mode_btn = _make_btn("", false)
	_vid_mode_btn.custom_minimum_size = Vector2(210, 34)
	_vid_mode_btn.pressed.connect(func() -> void: SettingsManager.set_window_mode((SettingsManager.window_mode + 1) % 3))
	r_mode.add_child(_vid_mode_btn)
	r_mode.visible = is_desk
	_vid_desktop_rows.append(r_mode)

	var r_fps := _make_row(box)
	_lbl_vid_fps = _make_row_label(r_fps)
	_vid_fps_btn = _make_btn("", false)
	_vid_fps_btn.custom_minimum_size = Vector2(210, 34)
	_vid_fps_btn.pressed.connect(func() -> void:
		var steps: Array[int] = [30, 60, 120, 0]
		var pos: int = steps.find(SettingsManager.max_fps)
		var next_fps: int = steps[(pos + 1) % steps.size()]
		SettingsManager.set_max_fps(next_fps)
	)
	r_fps.add_child(_vid_fps_btn)
	r_fps.visible = is_desk
	_vid_desktop_rows.append(r_fps)

	var r_vsync := _make_row(box)
	_lbl_vid_vsync = _make_row_label(r_vsync)
	_vid_vsync_btn = _make_btn("", false)
	_vid_vsync_btn.custom_minimum_size = Vector2(210, 34)
	_vid_vsync_btn.pressed.connect(func() -> void: SettingsManager.set_vsync(not SettingsManager.vsync_enabled))
	r_vsync.add_child(_vid_vsync_btn)
	r_vsync.visible = is_desk
	_vid_desktop_rows.append(r_vsync)

	var r_q := _make_row(box)
	_lbl_vid_quality = _make_row_label(r_q)
	_vid_quality_btn = _make_btn("", false)
	_vid_quality_btn.custom_minimum_size = Vector2(210, 34)
	_vid_quality_btn.pressed.connect(func() -> void: SettingsManager.set_graphics_quality((SettingsManager.graphics_quality + 1) % 4))
	r_q.add_child(_vid_quality_btn)

	var r_g := _make_row(box)
	_lbl_vid_grain = _make_row_label(r_g)
	_vid_grain_btn = _make_btn("", false)
	_vid_grain_btn.custom_minimum_size = Vector2(210, 34)
	_vid_grain_btn.pressed.connect(func() -> void: SettingsManager.set_film_grain_enabled(not SettingsManager.film_grain_enabled))
	r_g.add_child(_vid_grain_btn)

	_vid_web_note = Label.new()
	_vid_web_note.add_theme_font_size_override(&"font_size", 11)
	_vid_web_note.add_theme_color_override(&"font_color", CN_MUTED)
	_vid_web_note.visible = not is_desk
	box.add_child(_vid_web_note)
	return box


func _build_audio_page(parent: Control) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 14)
	parent.add_child(box)

	var s_m := _make_slider_row(box, SettingsManager.master_volume)
	_lbl_aud_master = s_m["label"] as Label
	_aud_master_sl = s_m["slider"] as HSlider
	_aud_master_val = s_m["val"] as Label
	_aud_master_sl.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_audio_volumes(v, SettingsManager.music_volume, SettingsManager.ambience_volume, SettingsManager.sfx_volume)
		_aud_master_val.text = "%d%%" % int(round(v * 100.0))
	)

	var s_mu := _make_slider_row(box, SettingsManager.music_volume)
	_lbl_aud_music = s_mu["label"] as Label
	_aud_music_sl = s_mu["slider"] as HSlider
	_aud_music_val = s_mu["val"] as Label
	_aud_music_sl.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_audio_volumes(SettingsManager.master_volume, v, SettingsManager.ambience_volume, SettingsManager.sfx_volume)
		_aud_music_val.text = "%d%%" % int(round(v * 100.0))
	)

	var s_am := _make_slider_row(box, SettingsManager.ambience_volume)
	_lbl_aud_amb = s_am["label"] as Label
	_aud_amb_sl = s_am["slider"] as HSlider
	_aud_amb_val = s_am["val"] as Label
	_aud_amb_sl.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_audio_volumes(SettingsManager.master_volume, SettingsManager.music_volume, v, SettingsManager.sfx_volume)
		_aud_amb_val.text = "%d%%" % int(round(v * 100.0))
	)

	var s_fx := _make_slider_row(box, SettingsManager.sfx_volume)
	_lbl_aud_sfx = s_fx["label"] as Label
	_aud_sfx_sl = s_fx["slider"] as HSlider
	_aud_sfx_val = s_fx["val"] as Label
	_aud_sfx_sl.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_audio_volumes(SettingsManager.master_volume, SettingsManager.music_volume, SettingsManager.ambience_volume, v)
		_aud_sfx_val.text = "%d%%" % int(round(v * 100.0))
	)
	_aud_sfx_sl.drag_ended.connect(func(_chg: bool) -> void:
		AudioEngine.play_ui_preview()
	)
	return box


func _build_controls_page(parent: Control) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 7)
	parent.add_child(box)

	_ctrl_device_lbl = Label.new()
	_ctrl_device_lbl.add_theme_font_size_override(&"font_size", 12)
	_ctrl_device_lbl.add_theme_color_override(&"font_color", Color(0.92, 0.78, 0.48))
	box.add_child(_ctrl_device_lbl)

	_ctrl_hint_lbl = Label.new()
	_ctrl_hint_lbl.add_theme_font_size_override(&"font_size", 11)
	_ctrl_hint_lbl.add_theme_color_override(&"font_color", CN_MUTED)
	box.add_child(_ctrl_hint_lbl)

	for act in SettingsManager.REMAPPABLE_ACTIONS:
		var r := _make_row(box)
		var lbl := _make_row_label(r)
		var btn := _make_btn("", false)
		btn.custom_minimum_size = Vector2(180, 30)
		var cap_act: String = act
		btn.pressed.connect(func() -> void:
			_remapping_action = cap_act
			refresh_texts()
		)
		r.add_child(btn)
		_remap_labels[act] = lbl
		_remap_buttons[act] = btn

	_ctrl_reset_btn = _make_btn("", false)
	_ctrl_reset_btn.pressed.connect(func() -> void:
		_remapping_action = ""
		SettingsManager.reset_default_bindings()
		refresh_texts()
	)
	box.add_child(_ctrl_reset_btn)
	return box


func _build_access_page(parent: Control) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override(&"separation", 10)
	parent.add_child(box)

	var r_l := _make_row(box)
	_lbl_acc_lang = _make_row_label(r_l)
	_acc_lang_btn = _make_btn("", false)
	_acc_lang_btn.custom_minimum_size = Vector2(210, 34)
	_acc_lang_btn.pressed.connect(func() -> void:
		SettingsManager.set_language("en" if SettingsManager.language == "it" else "it")
	)
	r_l.add_child(_acc_lang_btn)

	var r_m := _make_row(box)
	_lbl_acc_motion = _make_row_label(r_m)
	_acc_motion_btn = _make_btn("", false)
	_acc_motion_btn.custom_minimum_size = Vector2(210, 34)
	_acc_motion_btn.pressed.connect(func() -> void:
		SettingsManager.set_reduce_camera_motion(not SettingsManager.reduce_camera_motion)
	)
	r_m.add_child(_acc_motion_btn)

	var r_h := _make_row(box)
	_lbl_acc_highlight = _make_row_label(r_h)
	_acc_highlight_btn = _make_btn("", false)
	_acc_highlight_btn.custom_minimum_size = Vector2(210, 34)
	_acc_highlight_btn.pressed.connect(func() -> void:
		SettingsManager.set_highlight_key_objects(not SettingsManager.highlight_key_objects)
	)
	r_h.add_child(_acc_highlight_btn)

	var r_v := _make_row(box)
	_lbl_acc_haptics = _make_row_label(r_v)
	_acc_haptics_btn = _make_btn("", false)
	_acc_haptics_btn.custom_minimum_size = Vector2(210, 34)
	_acc_haptics_btn.pressed.connect(func() -> void:
		SettingsManager.set_haptics_enabled(not SettingsManager.haptics_enabled)
		if SettingsManager.haptics_enabled:
			AudioEngine.trigger_haptic(14, 0.14, 0.0)
	)
	r_v.add_child(_acc_haptics_btn)

	var r_s := _make_row(box)
	_lbl_acc_sub = _make_row_label(r_s)
	_acc_sub_btn = _make_btn("", false)
	_acc_sub_btn.custom_minimum_size = Vector2(210, 34)
	_acc_sub_btn.pressed.connect(func() -> void:
		SettingsManager.set_subtitle_size(1 if SettingsManager.subtitle_size == 0 else 0)
	)
	r_s.add_child(_acc_sub_btn)
	return box


func refresh_texts() -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = Loc.t("settings_title")
	_close_btn.text = Loc.t("btn_close")
	_hint_lbl.text = Loc.t("settings_tabs_hint")

	var tab_keys: Array[String] = ["tab_video", "tab_audio", "tab_controls", "tab_access"]
	for i in range(4):
		_tab_buttons[i].text = Loc.t(tab_keys[i])

	_lbl_vid_mode.text = Loc.t("vid_window_mode")
	var m_keys: Array[String] = ["vid_mode_full", "vid_mode_borderless", "vid_mode_windowed"]
	_vid_mode_btn.text = Loc.t(m_keys[clampi(SettingsManager.window_mode, 0, 2)])

	_lbl_vid_fps.text = Loc.t("vid_fps_limit")
	_vid_fps_btn.text = Loc.t("vid_fps_unlimited") if SettingsManager.max_fps <= 0 else str(SettingsManager.max_fps)

	_lbl_vid_vsync.text = Loc.t("vid_vsync")
	_vid_vsync_btn.text = Loc.t("on") if SettingsManager.vsync_enabled else Loc.t("off")

	_lbl_vid_quality.text = Loc.t("vid_quality")
	var q_keys: Array[String] = ["vid_q_low", "vid_q_med", "vid_q_high", "vid_q_ultra"]
	_vid_quality_btn.text = Loc.t(q_keys[clampi(SettingsManager.graphics_quality, 0, 3)])

	_lbl_vid_grain.text = Loc.t("vid_film_grain")
	_vid_grain_btn.text = Loc.t("on") if SettingsManager.film_grain_enabled else Loc.t("off")
	_vid_web_note.text = Loc.t("vid_web_note")

	_lbl_aud_master.text = Loc.t("aud_master")
	_lbl_aud_music.text = Loc.t("aud_music")
	_lbl_aud_amb.text = Loc.t("aud_ambience")
	_lbl_aud_sfx.text = Loc.t("aud_sfx")
	_aud_master_sl.set_value_no_signal(SettingsManager.master_volume)
	_aud_music_sl.set_value_no_signal(SettingsManager.music_volume)
	_aud_amb_sl.set_value_no_signal(SettingsManager.ambience_volume)
	_aud_sfx_sl.set_value_no_signal(SettingsManager.sfx_volume)
	_aud_master_val.text = "%d%%" % int(round(SettingsManager.master_volume * 100.0))
	_aud_music_val.text = "%d%%" % int(round(SettingsManager.music_volume * 100.0))
	_aud_amb_val.text = "%d%%" % int(round(SettingsManager.ambience_volume * 100.0))
	_aud_sfx_val.text = "%d%%" % int(round(SettingsManager.sfx_volume * 100.0))

	_ctrl_device_lbl.text = Loc.t("ctrl_device_label") % InputPromptGlyphs.device_display_name()
	_ctrl_hint_lbl.text = Loc.t("ctrl_press_key") if not _remapping_action.is_empty() else Loc.t("ctrl_remap_hint")
	_ctrl_reset_btn.text = Loc.t("btn_reset_defaults")
	for act in SettingsManager.REMAPPABLE_ACTIONS:
		var lbl: Label = _remap_labels.get(act) as Label
		var btn: Button = _remap_buttons.get(act) as Button
		if lbl != null:
			lbl.text = Loc.t("act_" + act, act)
		if btn != null:
			if _remapping_action == act:
				btn.text = "…"
			else:
				btn.text = "[ %s ]" % InputPromptGlyphs.key_label_for_action(act)

	_lbl_acc_lang.text = Loc.t("acc_language")
	_acc_lang_btn.text = Loc.t("acc_lang_en") if SettingsManager.language == "en" else Loc.t("acc_lang_it")
	_lbl_acc_motion.text = Loc.t("acc_reduce_motion")
	_acc_motion_btn.text = Loc.t("on") if SettingsManager.reduce_camera_motion else Loc.t("off")
	_lbl_acc_highlight.text = Loc.t("acc_highlight_keys")
	_acc_highlight_btn.text = Loc.t("on") if SettingsManager.highlight_key_objects else Loc.t("off")
	_lbl_acc_haptics.text = Loc.t("acc_haptics")
	_acc_haptics_btn.text = Loc.t("on") if SettingsManager.haptics_enabled else Loc.t("off")
	_lbl_acc_sub.text = Loc.t("acc_sub_size")
	_acc_sub_btn.text = Loc.t("acc_sub_large") if SettingsManager.subtitle_size == 1 else Loc.t("acc_sub_normal")


func _make_row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 12)
	parent.add_child(r)
	return r


func _make_row_label(row: Control) -> Label:
	var l := Label.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override(&"font_size", 14)
	l.add_theme_color_override(&"font_color", CN_TEXT)
	row.add_child(l)
	return l


func _make_slider_row(parent: Control, init_val: float) -> Dictionary:
	var r := _make_row(parent)
	var l := _make_row_label(r)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = init_val
	sl.custom_minimum_size = Vector2(210, 26)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_ALL
	r.add_child(sl)
	var vl := Label.new()
	vl.custom_minimum_size = Vector2(46, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_size_override(&"font_size", 13)
	vl.add_theme_color_override(&"font_color", Color(0.92, 0.78, 0.48))
	r.add_child(vl)
	return {"label": l, "slider": sl, "val": vl}


func _make_btn(txt: String, active: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_ALL
	_apply_btn_style(b, active)
	return b


func _apply_btn_style(b: Button, active: bool) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.18, 0.14, 0.10, 0.94) if active else Color(0.10, 0.11, 0.15, 0.88)
	norm.border_color = CN_BORDER if active else Color(0.55, 0.48, 0.36, 0.42)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(8)
	norm.content_margin_left = 10
	norm.content_margin_right = 10
	norm.content_margin_top = 6
	norm.content_margin_bottom = 6
	var foc := norm.duplicate() as StyleBoxFlat
	foc.border_color = CN_FOCUS
	foc.set_border_width_all(2)
	foc.bg_color = Color(0.24, 0.19, 0.12, 0.98)
	b.add_theme_stylebox_override(&"normal", norm)
	b.add_theme_stylebox_override(&"hover", foc)
	b.add_theme_stylebox_override(&"focus", foc)
	b.add_theme_stylebox_override(&"pressed", foc)
	b.add_theme_color_override(&"font_color", Color(0.99, 0.92, 0.78) if active else CN_TEXT)
	b.add_theme_color_override(&"font_focus_color", Color(1.0, 0.94, 0.80))
