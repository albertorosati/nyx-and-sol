extends CanvasLayer

## Interfaccia Discreta e Schermata Iniziale di Nyx & Sol (100% costruita in GDScript)
## ZERO badge [E] sugli oggetti: solo schermata iniziale elegante, selettore rapido 4 stanze,
## pannello Co-op ENet (Host / Unisciti), badge stanza/epoca, titolo di arrivo 2s e dissolvenza morbida.

var _menu_overlay: ColorRect
var _hud_bar: Control
var _room_badge: Label
var _mute_btn: Button
var _quick_rooms_panel: PanelContainer
var _arrival_panel: PanelContainer
var _arrival_label: Label
var _arrival_tween: Tween
var _fade_rect: ColorRect
var _ending_overlay: ColorRect
var _coop_status_label: Label
var _ip_input: LineEdit
var _port_input: LineEdit
var _coop_room_opt: OptionButton
var _cinematic_prompt: Label
var _whisper_label: Label
var _whisper_tween: Tween
var _pause_overlay: ColorRect
var _quick_room_buttons: Array[Button] = []
var _pause_resume_btn: Button
var _ending_replay_btn: Button
var _ending_extra_label: Label
var _memory_counter_label: Label
var _room_selection_panel: PanelContainer
var _coop_selection_panel: PanelContainer
var _hud_panel_styles: Array[StyleBoxFlat] = []
var _hud_era_buttons: Array[Button] = []
var _hud_era_tween: Tween
var _editorial_font: Font
var _badge_panel: PanelContainer
var _era_badge_pulse_tween: Tween
var _world_prompt_panel: PanelContainer
var _world_prompt_label: Label
var _world_prompt_icon: Control
var _world_prompt_style: StyleBoxFlat
var _capture_native_mode: bool = false


func _ready() -> void:
	layer = 12
	_capture_native_mode = OS.get_cmdline_args().has("--capture-native-screenshots")
	_build_ui()
	GameState.room_changed.connect(func(_rid: String) -> void: _refresh_hud())
	GameState.era_changed.connect(func(_cat: String) -> void:
		_refresh_hud()
		_apply_hud_era_theme(_cat == "nyx")
	)
	NetworkCoop.connection_status_changed.connect(_on_coop_status_changed)
	_refresh_hud()
	_apply_hud_era_theme(GameState.active_cat == "nyx")
	AudioEngine.set_music_volume(GameState.music_volume)
	AudioEngine.set_sfx_volume(GameState.sfx_volume)
	if _capture_native_mode:
		_menu_overlay.visible = false
		_hud_bar.visible = false
		_ending_overlay.visible = false
		_pause_overlay.visible = false
		if _world_prompt_panel != null:
			_world_prompt_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	var pressed_event := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		pressed_event = key_event.pressed
		if key_event.keycode == KEY_ESCAPE and pressed_event:
			if _pause_overlay != null and _pause_overlay.visible:
				_close_pause_menu()
			elif _hud_bar.visible and not _ending_overlay.visible:
				_open_pause_menu()
			return
	elif event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.pressed:
			if joy_event.button_index == JOY_BUTTON_START:
				if _pause_overlay != null and _pause_overlay.visible:
					_close_pause_menu()
				elif _hud_bar.visible and not _ending_overlay.visible:
					_open_pause_menu()
				return
			if _menu_overlay.visible and joy_event.button_index == JOY_BUTTON_A:
				_start_local(GameState.latest_room if GameState.has_save_data else "room1")
				return
	if not _menu_overlay.visible:
		return
	if event is InputEventKey:
		pressed_event = (event as InputEventKey).pressed
	elif event is InputEventScreenTouch:
		pressed_event = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		pressed_event = (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if pressed_event:
		_start_local("room1")


func _build_ui() -> void:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Georgia", "serif"])
	_editorial_font = system_font
	# 1. Schermata iniziale pulita sopra il diorama vivo del 1956
	_menu_overlay = ColorRect.new()
	_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.color = Color(0.025, 0.022, 0.025, 0.18)
	_menu_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.075, 0.065, 0.060, 0.58)
	card_style.border_color = Color(0.76, 0.60, 0.36, 0.32)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(14)
	card_style.set_content_margin_all(28)
	card.add_theme_stylebox_override(&"panel", card_style)
	_hud_panel_styles.append(card_style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 14)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "Nyx & Sol — Echi nel Tempo"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_color", Color(0.96, 0.88, 0.72))
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Una casa rimasta ferma nel 1958. Solo due gatti riescono ancora a vedersi attraverso un secolo."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override(&"font_size", 15)
	subtitle.add_theme_color_override(&"font_color", Color(0.82, 0.76, 0.68))
	vbox.add_child(subtitle)

	var play_btn := _make_button("Nuova partita", true)
	if GameState.has_save_data:
		play_btn.text = "Continua"
		play_btn.pressed.connect(func() -> void: _start_local(GameState.latest_room))
	else:
		play_btn.pressed.connect(func() -> void: _start_local("room1"))
	vbox.add_child(play_btn)

	if GameState.has_save_data:
		var new_game_btn := _make_button("Nuova partita", false)
		new_game_btn.pressed.connect(func() -> void:
			GameState.new_game()
			_start_local("room1")
		)
		vbox.add_child(new_game_btn)

	var rooms_info := [
		["room1", "Stanza 1: Il Salotto"],
		["room2", "Stanza 2: Lo Studio"],
		["room3", "Stanza 3: La Cucina"],
		["room4", "Stanza 4: La Sala da Musica"],
	]

	var room_select_btn := _make_button("Seleziona stanza", false)
	vbox.add_child(room_select_btn)

	_room_selection_panel = PanelContainer.new()
	_room_selection_panel.visible = false
	var room_grid := GridContainer.new()
	room_grid.columns = 2
	room_grid.add_theme_constant_override(&"h_separation", 8)
	room_grid.add_theme_constant_override(&"v_separation", 8)
	_room_selection_panel.add_child(room_grid)
	vbox.add_child(_room_selection_panel)
	room_select_btn.pressed.connect(func() -> void:
		_room_selection_panel.visible = not _room_selection_panel.visible
		if _coop_selection_panel != null:
			_coop_selection_panel.visible = false
	)
	for info in rooms_info:
		var rid: String = info[0]
		var btn := _make_button(info[1], false)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.visible = GameState.unlocked_rooms.has(rid)
		btn.pressed.connect(func() -> void: _start_local(rid))
		room_grid.add_child(btn)

	# Co-op LAN mostrato solo tramite sottopannello
	var coop_select_btn := _make_button("Co-op 2 Giocatori (LAN)", false)
	vbox.add_child(coop_select_btn)

	_coop_selection_panel = PanelContainer.new()
	_coop_selection_panel.visible = false
	var coop_vbox := VBoxContainer.new()
	coop_vbox.add_theme_constant_override(&"separation", 8)
	_coop_selection_panel.add_child(coop_vbox)
	vbox.add_child(_coop_selection_panel)
	coop_select_btn.pressed.connect(func() -> void:
		_coop_selection_panel.visible = not _coop_selection_panel.visible
		if _room_selection_panel != null:
			_room_selection_panel.visible = false
	)

	if OS.has_feature("web"):
		var web_note := Label.new()
		web_note.text = "Co-op LAN disponibile nelle build desktop Ubuntu/Windows."
		web_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		web_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		web_note.add_theme_font_size_override(&"font_size", 12)
		web_note.add_theme_color_override(&"font_color", Color(0.84, 0.74, 0.56))
		coop_vbox.add_child(web_note)
	else:
		_coop_room_opt = OptionButton.new()
		for info in rooms_info:
			_coop_room_opt.add_item(info[1])
		_coop_room_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coop_vbox.add_child(_coop_room_opt)

		var net_row := HBoxContainer.new()
		net_row.add_theme_constant_override(&"separation", 8)
		coop_vbox.add_child(net_row)

		_ip_input = LineEdit.new()
		_ip_input.text = "127.0.0.1"
		_ip_input.placeholder_text = "IP Host"
		_ip_input.custom_minimum_size = Vector2(120, 0)
		net_row.add_child(_ip_input)

		_port_input = LineEdit.new()
		_port_input.text = "24565"
		_port_input.placeholder_text = "Porta"
		_port_input.custom_minimum_size = Vector2(76, 0)
		net_row.add_child(_port_input)

		var coop_btns := HBoxContainer.new()
		coop_btns.add_theme_constant_override(&"separation", 8)
		coop_vbox.add_child(coop_btns)

		var host_btn := _make_button("Ospita (Sol · 1956)", false)
		host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host_btn.pressed.connect(_on_host_pressed)
		coop_btns.add_child(host_btn)

		var join_btn := _make_button("Unisciti (Nyx · 2056)", false)
		join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join_btn.pressed.connect(_on_join_pressed)
		coop_btns.add_child(join_btn)

		_coop_status_label = Label.new()
		_coop_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_coop_status_label.add_theme_font_size_override(&"font_size", 12)
		_coop_status_label.add_theme_color_override(&"font_color", Color(0.74, 0.84, 0.95))
		coop_vbox.add_child(_coop_status_label)

	if not OS.has_feature("android") and not OS.has_feature("ios") and not OS.has_feature("web"):
		var controls_hint := Label.new()
		controls_hint.text = "WASD / Frecce: movimento · Spazio: salto · Shift: corsa · Q: miagolio · Tab: cambia epoca"
		controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		controls_hint.add_theme_font_size_override(&"font_size", 12)
		controls_hint.add_theme_color_override(&"font_color", Color(0.64, 0.60, 0.54))
		vbox.add_child(controls_hint)

	# 2. HUD minimale in-game (badge stanza/epoca in alto a sinistra + controlli in alto a destra)
	_hud_bar = Control.new()
	_hud_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bar.visible = false
	add_child(_hud_bar)

	var safe_top: int = 36
	if DisplayServer.get_name() != "headless":
		safe_top = maxi(36, int(DisplayServer.get_display_safe_area().position.y))

	_badge_panel = PanelContainer.new()
	_badge_panel.position = Vector2(20, float(safe_top))
	var bp_style := StyleBoxFlat.new()
	bp_style.bg_color = Color(0.075, 0.068, 0.060, 0.58)
	bp_style.border_color = Color(0.72, 0.61, 0.42, 0.28)
	bp_style.set_border_width_all(2)
	bp_style.set_corner_radius_all(8)
	bp_style.set_content_margin_all(10)
	_badge_panel.add_theme_stylebox_override(&"panel", bp_style)
	_hud_panel_styles.append(bp_style)
	_hud_bar.add_child(_badge_panel)

	_room_badge = Label.new()
	_room_badge.text = "Stanza 1 · 1956"
	_room_badge.add_theme_font_size_override(&"font_size", 15)
	_room_badge.add_theme_color_override(&"font_color", Color(0.95, 0.89, 0.78))
	if _editorial_font != null:
		_room_badge.add_theme_font_override(&"font", _editorial_font)
	_badge_panel.add_child(_room_badge)

	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_right.offset_left = -16
	top_right.offset_right = -16
	top_right.offset_top = safe_top
	top_right.offset_bottom = safe_top + 36
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override(&"separation", 8)
	_hud_bar.add_child(top_right)

	_mute_btn = _make_button("Audio: ON", false, true)
	_mute_btn.pressed.connect(func() -> void:
		var m := AudioEngine.toggle_mute()
		_mute_btn.text = "Audio: OFF" if m else "Audio: ON"
	)
	top_right.add_child(_mute_btn)
	_hud_era_buttons.append(_mute_btn)

	var rooms_btn := _make_button("Stanze", false, true)
	rooms_btn.pressed.connect(func() -> void:
		_quick_rooms_panel.visible = not _quick_rooms_panel.visible
	)
	top_right.add_child(rooms_btn)
	_hud_era_buttons.append(rooms_btn)

	var menu_btn := _make_button("Menu", false, true)
	menu_btn.pressed.connect(func() -> void:
		_open_pause_menu()
	)
	top_right.add_child(menu_btn)
	_hud_era_buttons.append(menu_btn)

	# Piccolo menu rapido di navigazione stanze in-game
	_quick_rooms_panel = PanelContainer.new()
	_quick_rooms_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quick_rooms_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_quick_rooms_panel.offset_left = -16
	_quick_rooms_panel.offset_right = -16
	_quick_rooms_panel.offset_top = safe_top + 44
	_quick_rooms_panel.add_theme_stylebox_override(&"panel", bp_style)
	_quick_rooms_panel.visible = false
	_hud_bar.add_child(_quick_rooms_panel)

	var qr_box := VBoxContainer.new()
	qr_box.add_theme_constant_override(&"separation", 6)
	_quick_rooms_panel.add_child(qr_box)
	for info in rooms_info:
		var rid: String = info[0]
		var qb := _make_button(info[1], false, true)
		qb.pressed.connect(func() -> void:
			_quick_rooms_panel.visible = false
			GameState.start_local_room(rid)
		)
		qb.visible = GameState.unlocked_rooms.has(rid)
		qr_box.add_child(qb)
		_quick_room_buttons.append(qb)

	# 3. Titolo discreto di arrivo stanza con fondo scuro semitrasparente (svanisce dopo 2.5s)
	_arrival_panel = PanelContainer.new()
	_arrival_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_arrival_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_arrival_panel.offset_left = 0
	_arrival_panel.offset_right = 0
	_arrival_panel.offset_top = 72
	var arr_style := StyleBoxFlat.new()
	arr_style.bg_color = Color(0.05, 0.04, 0.06, 0.78)
	arr_style.border_color = Color(0.78, 0.64, 0.42, 0.35)
	arr_style.set_border_width_all(2)
	arr_style.set_corner_radius_all(10)
	arr_style.content_margin_left = 22
	arr_style.content_margin_right = 22
	arr_style.content_margin_top = 10
	arr_style.content_margin_bottom = 10
	_arrival_panel.add_theme_stylebox_override(&"panel", arr_style)
	_hud_panel_styles.append(arr_style)
	_arrival_panel.modulate.a = 0.0
	_arrival_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrival_panel)

	_arrival_label = Label.new()
	_arrival_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrival_label.add_theme_font_size_override(&"font_size", 24)
	_arrival_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.82))
	_arrival_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_arrival_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_arrival_label.add_theme_constant_override(&"shadow_offset_y", 2)
	_arrival_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival_panel.add_child(_arrival_label)

	# 4. Schermata epilogo dopo la Stanza 4
	_ending_overlay = ColorRect.new()
	_ending_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.color = Color(0.05, 0.05, 0.07, 0.86)
	_ending_overlay.visible = false
	add_child(_ending_overlay)

	var end_center := CenterContainer.new()
	end_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.add_child(end_center)

	var end_card := PanelContainer.new()
	end_card.custom_minimum_size = Vector2(620, 0)
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color(0.075, 0.065, 0.070, 0.94)
	end_style.border_color = Color(0.82, 0.68, 0.42, 0.72)
	end_style.set_border_width_all(2)
	end_style.set_corner_radius_all(14)
	end_style.set_content_margin_all(28)
	end_card.add_theme_stylebox_override(&"panel", end_style)
	_hud_panel_styles.append(end_style)
	end_center.add_child(end_card)

	var end_box := VBoxContainer.new()
	end_box.add_theme_constant_override(&"separation", 16)
	end_card.add_child(end_box)

	var end_title := Label.new()
	end_title.text = "Attraverso un Secolo"
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.add_theme_font_size_override(&"font_size", 36)
	end_title.add_theme_color_override(&"font_color", Color(0.96, 0.88, 0.72))
	end_box.add_child(end_title)

	var end_sub := Label.new()
	end_sub.text = "Sol nel 1956 e Nyx nel 2056 hanno attraversato insieme tutta la casa."
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_sub.add_theme_font_size_override(&"font_size", 16)
	end_sub.add_theme_color_override(&"font_color", Color(0.82, 0.78, 0.72))
	end_box.add_child(end_sub)

	var replay_btn := _make_button("Rigioca dalla Stanza 1", true)
	replay_btn.pressed.connect(func() -> void:
		_ending_overlay.visible = false
		_start_local("room1")
	)
	end_box.add_child(replay_btn)
	_ending_replay_btn = replay_btn

	_ending_extra_label = Label.new()
	_ending_extra_label.text = "Ogni ricordo ritrovato aveva aspettato soltanto il vostro ritorno."
	_ending_extra_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_extra_label.add_theme_font_size_override(&"font_size", 14)
	_ending_extra_label.add_theme_color_override(&"font_color", Color(0.94, 0.82, 0.58))
	_ending_extra_label.visible = false
	end_box.add_child(_ending_extra_label)

	# Pausa coerente con lo stile della schermata finale
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.035, 0.032, 0.040, 0.88)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var pause_center := CenterContainer.new()
	pause_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(pause_center)

	var pause_card := PanelContainer.new()
	pause_card.custom_minimum_size = Vector2(520, 0)
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0.075, 0.065, 0.070, 0.96)
	pause_style.border_color = Color(0.82, 0.68, 0.42, 0.68)
	pause_style.set_border_width_all(2)
	pause_style.set_corner_radius_all(14)
	pause_style.set_content_margin_all(26)
	pause_card.add_theme_stylebox_override(&"panel", pause_style)
	_hud_panel_styles.append(pause_style)
	pause_center.add_child(pause_card)

	var pause_box := VBoxContainer.new()
	pause_box.add_theme_constant_override(&"separation", 12)
	pause_card.add_child(pause_box)

	var pause_title := Label.new()
	pause_title.text = "Pausa"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override(&"font_size", 32)
	pause_title.add_theme_color_override(&"font_color", Color(0.96, 0.88, 0.72))
	pause_box.add_child(pause_title)

	var resume_btn := _make_button("Riprendi", true)
	resume_btn.pressed.connect(_close_pause_menu)
	pause_box.add_child(resume_btn)
	_pause_resume_btn = resume_btn

	var restart_room_btn := _make_button("Ricomincia questa stanza", false)
	restart_room_btn.pressed.connect(func() -> void:
		_pause_overlay.visible = false
		_hud_bar.visible = true
		GameState.resume_game()
		GameState.restart_current_room()
	)
	pause_box.add_child(restart_room_btn)

	var new_game_pause_btn := _make_button("Nuova partita", false)
	new_game_pause_btn.pressed.connect(func() -> void:
		_pause_overlay.visible = false
		GameState.new_game()
		_hud_bar.visible = true
	)
	pause_box.add_child(new_game_pause_btn)

	var music_label := Label.new()
	music_label.text = "Musica"
	music_label.add_theme_font_size_override(&"font_size", 13)
	music_label.add_theme_color_override(&"font_color", Color(0.82, 0.76, 0.68))
	pause_box.add_child(music_label)
	var music_slider := HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01
	music_slider.value = GameState.music_volume
	music_slider.value_changed.connect(func(value: float) -> void:
		GameState.music_volume = value
		AudioEngine.set_music_volume(value)
		GameState.save_progress()
	)
	pause_box.add_child(music_slider)

	var sfx_label := Label.new()
	sfx_label.text = "Effetti"
	sfx_label.add_theme_font_size_override(&"font_size", 13)
	sfx_label.add_theme_color_override(&"font_color", Color(0.82, 0.76, 0.68))
	pause_box.add_child(sfx_label)
	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01
	sfx_slider.value = GameState.sfx_volume
	sfx_slider.value_changed.connect(func(value: float) -> void:
		GameState.sfx_volume = value
		AudioEngine.set_sfx_volume(value)
		GameState.save_progress()
	)
	pause_box.add_child(sfx_slider)

	_memory_counter_label = Label.new()
	_memory_counter_label.text = "Ricordi: %d/4" % GameState.memories_found.size()
	_memory_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memory_counter_label.add_theme_font_size_override(&"font_size", 12)
	_memory_counter_label.add_theme_color_override(&"font_color", Color(0.74, 0.68, 0.58))
	pause_box.add_child(_memory_counter_label)

	var commands := Label.new()
	commands.text = "WASD / Frecce · Spazio: salto · Tab: epoca · Q: miagolio"
	commands.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	commands.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	commands.add_theme_font_size_override(&"font_size", 12)
	commands.add_theme_color_override(&"font_color", Color(0.68, 0.63, 0.56))
	pause_box.add_child(commands)

	# 5. Dissolvenza morbida tra stanze
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	_whisper_label = Label.new()
	_whisper_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_whisper_label.offset_left = -420
	_whisper_label.offset_right = 420
	_whisper_label.offset_top = -128
	_whisper_label.offset_bottom = -74
	_whisper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_whisper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_whisper_label.add_theme_font_size_override(&"font_size", 15)
	_whisper_label.add_theme_color_override(&"font_color", Color(0.94, 0.90, 0.82))
	_whisper_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	_whisper_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_whisper_label.add_theme_constant_override(&"shadow_offset_y", 2)
	_whisper_label.modulate.a = 0.0
	_whisper_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_whisper_label)

	# 6. Badge contestuale minimale in-world sopra gli oggetti enigma (proiettato 3D -> 2D, zero intercettazione input)
	_world_prompt_panel = PanelContainer.new()
	_world_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_prompt_panel.visible = false
	_world_prompt_style = StyleBoxFlat.new()
	_world_prompt_style.bg_color = Color(0.065, 0.052, 0.050, 0.84)
	_world_prompt_style.border_color = Color(0.92, 0.72, 0.38, 0.78)
	_world_prompt_style.set_border_width_all(1)
	_world_prompt_style.set_corner_radius_all(10)
	_world_prompt_style.content_margin_left = 10
	_world_prompt_style.content_margin_right = 12
	_world_prompt_style.content_margin_top = 5
	_world_prompt_style.content_margin_bottom = 5
	_world_prompt_panel.add_theme_stylebox_override(&"panel", _world_prompt_style)
	add_child(_world_prompt_panel)

	var wp_row := HBoxContainer.new()
	wp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wp_row.add_theme_constant_override(&"separation", 7)
	wp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_world_prompt_panel.add_child(wp_row)

	_world_prompt_icon = _PawGlyph.new()
	_world_prompt_icon.custom_minimum_size = Vector2(16, 16)
	_world_prompt_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wp_row.add_child(_world_prompt_icon)

	_world_prompt_label = Label.new()
	_world_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_prompt_label.add_theme_font_size_override(&"font_size", 14)
	_world_prompt_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.80))
	_world_prompt_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.82))
	_world_prompt_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_world_prompt_label.add_theme_constant_override(&"shadow_offset_y", 1)
	if _editorial_font != null:
		_world_prompt_label.add_theme_font_override(&"font", _editorial_font)
	wp_row.add_child(_world_prompt_label)


func _make_button(label: String, primary: bool, compact: bool = false) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	if _editorial_font != null:
		b.add_theme_font_override(&"font", _editorial_font)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.74, 0.50, 0.24, 0.94) if primary else Color(0.14, 0.12, 0.11, 0.88)
	st.border_color = Color(0.92, 0.74, 0.44, 0.7) if primary else Color(0.68, 0.58, 0.44, 0.35)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	if compact:
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		b.add_theme_font_size_override(&"font_size", 14)
	else:
		st.set_content_margin_all(10)
	b.add_theme_stylebox_override(&"normal", st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = st.bg_color.lightened(0.12)
	b.add_theme_stylebox_override(&"hover", hover)
	b.add_theme_color_override(&"font_color", Color(0.08, 0.06, 0.04) if primary else Color(0.94, 0.89, 0.80))
	return b


func _start_local(room_id: String) -> void:
	AudioEngine.ensure_audio_started()
	NetworkCoop.leave_game()
	_ending_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	_hud_bar.visible = true
	var fade_tween := create_tween()
	fade_tween.tween_property(_menu_overlay, "modulate:a", 0.0, 0.35)
	fade_tween.tween_callback(func() -> void:
		_menu_overlay.visible = false
		_menu_overlay.modulate.a = 1.0
		if room_id == "room1":
			GameState.reset_local_game()
		else:
			GameState.start_local_room(room_id)
	)


func _open_pause_menu() -> void:
	if not _hud_bar.visible:
		return
	GameState.pause_game()
	_quick_rooms_panel.visible = false
	_pause_overlay.visible = true
	if _memory_counter_label != null:
		_memory_counter_label.text = "Ricordi: %d/4" % GameState.memories_found.size()
	if _pause_resume_btn != null:
		_pause_resume_btn.call_deferred("grab_focus")


func _close_pause_menu() -> void:
	_pause_overlay.visible = false
	GameState.resume_game()


func _on_host_pressed() -> void:
	AudioEngine.ensure_audio_started()
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else NetworkCoop.DEFAULT_PORT
	var rid := GameState.ROOM_ORDER[clampi(_coop_room_opt.selected, 0, GameState.ROOM_ORDER.size() - 1)]
	if NetworkCoop.host_game(port, rid) == OK:
		_menu_overlay.visible = false
		_hud_bar.visible = true


func _on_join_pressed() -> void:
	AudioEngine.ensure_audio_started()
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else NetworkCoop.DEFAULT_PORT
	NetworkCoop.join_game(_ip_input.text, port)


func _on_coop_status_changed(status: String, detail: String) -> void:
	if _coop_status_label != null:
		_coop_status_label.text = detail
	if status == "connected":
		_menu_overlay.visible = false
		_hud_bar.visible = true
		_refresh_hud()


func _apply_hud_era_theme(is_future: bool) -> void:
	if _hud_era_tween != null and _hud_era_tween.is_valid():
		_hud_era_tween.kill()
	_hud_era_tween = create_tween()
	_hud_era_tween.set_parallel(true)

	var panel_bg := Color(0.075, 0.055, 0.052, 0.68) if not is_future else Color(0.045, 0.065, 0.105, 0.68)
	var panel_border := Color(0.78, 0.59, 0.34, 0.42) if not is_future else Color(0.58, 0.76, 0.94, 0.46)
	for style in _hud_panel_styles:
		_hud_era_tween.tween_property(style, "bg_color", panel_bg, 0.30).set_ease(Tween.EASE_OUT)
		_hud_era_tween.tween_property(style, "border_color", panel_border, 0.30).set_ease(Tween.EASE_OUT)

	var button_bg := Color(0.16, 0.11, 0.09, 0.86) if not is_future else Color(0.055, 0.095, 0.14, 0.88)
	var button_border := Color(0.82, 0.62, 0.38, 0.46) if not is_future else Color(0.62, 0.82, 1.0, 0.50)
	for button in _hud_era_buttons:
		var normal_style := button.get_theme_stylebox(&"normal") as StyleBoxFlat
		var hover_style := button.get_theme_stylebox(&"hover") as StyleBoxFlat
		if normal_style != null:
			_hud_era_tween.tween_property(normal_style, "bg_color", button_bg, 0.30).set_ease(Tween.EASE_OUT)
			_hud_era_tween.tween_property(normal_style, "border_color", button_border, 0.30).set_ease(Tween.EASE_OUT)
		if hover_style != null:
			_hud_era_tween.tween_property(hover_style, "bg_color", button_bg.lightened(0.10), 0.30).set_ease(Tween.EASE_OUT)

	if _room_badge != null:
		_room_badge.add_theme_color_override(&"font_color", Color(0.98, 0.86, 0.68) if not is_future else Color(0.82, 0.90, 1.0))


func _refresh_hud() -> void:
	if _room_badge != null:
		_room_badge.text = GameState.get_room_badge()
	for i in range(mini(_quick_room_buttons.size(), GameState.ROOM_ORDER.size())):
		_quick_room_buttons[i].visible = GameState.unlocked_rooms.has(GameState.ROOM_ORDER[i])


func show_room_arrival(room_id: String) -> void:
	var num := int(GameState.ROOM_NUMBERS.get(room_id, 1))
	_arrival_label.text = "Stanza %d · %s" % [num, GameState.get_room_title(room_id)]
	if _arrival_tween != null and _arrival_tween.is_valid():
		_arrival_tween.kill()
	_arrival_panel.modulate.a = 0.0
	_arrival_tween = create_tween()
	_arrival_tween.tween_property(_arrival_panel, "modulate:a", 1.0, 0.30)
	_arrival_tween.tween_interval(1.65)
	_arrival_tween.tween_property(_arrival_panel, "modulate:a", 0.0, 0.55)


func play_fade_transition(on_mid: Callable) -> void:
	if OS.get_cmdline_args().has("--capture-native-screenshots"):
		on_mid.call()
		return
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	tw.tween_callback(on_mid)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.25)


func show_ending_screen() -> void:
	GameState.is_playing = false
	_hud_bar.visible = false
	_quick_rooms_panel.visible = false
	_ending_overlay.visible = true
	if _ending_extra_label != null:
		_ending_extra_label.visible = GameState.memories_found.size() >= 4
	if _ending_replay_btn != null:
		_ending_replay_btn.call_deferred("grab_focus")


func show_ambient_whisper(text: String) -> void:
	if _whisper_label == null or _capture_native_mode:
		return
	if _whisper_tween != null and _whisper_tween.is_valid():
		_whisper_tween.kill()
	_whisper_label.text = text
	_whisper_label.modulate.a = 0.0
	_whisper_tween = create_tween()
	_whisper_tween.tween_property(_whisper_label, "modulate:a", 1.0, 0.35)
	_whisper_tween.tween_interval(3.8)
	_whisper_tween.tween_property(_whisper_label, "modulate:a", 0.0, 0.65)


func pulse_era_hint() -> void:
	if _badge_panel == null or _capture_native_mode or not _hud_bar.visible:
		return
	if _era_badge_pulse_tween != null and _era_badge_pulse_tween.is_valid():
		_era_badge_pulse_tween.kill()
	_badge_panel.pivot_offset = _badge_panel.size * 0.5
	_badge_panel.scale = Vector2.ONE
	_badge_panel.modulate = Color.WHITE
	var tint := Color(0.72, 0.90, 1.0, 1.0) if GameState.active_cat == "sol" else Color(1.0, 0.86, 0.54, 1.0)
	_era_badge_pulse_tween = create_tween()
	for _i in range(2):
		_era_badge_pulse_tween.tween_property(_badge_panel, "scale", Vector2(1.08, 1.08), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_era_badge_pulse_tween.parallel().tween_property(_badge_panel, "modulate", tint, 0.22).set_ease(Tween.EASE_OUT)
		_era_badge_pulse_tween.tween_property(_badge_panel, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_era_badge_pulse_tween.parallel().tween_property(_badge_panel, "modulate", Color.WHITE, 0.28).set_ease(Tween.EASE_IN_OUT)


func update_world_prompt(
	should_show: bool,
	screen_pos: Vector2,
	label_text: String,
	can_act: bool,
	is_future: bool
) -> void:
	if _world_prompt_panel == null:
		return
	if _capture_native_mode or not should_show or not GameState.is_playing or GameState.is_paused or label_text.is_empty():
		_world_prompt_panel.visible = false
		return
	_world_prompt_panel.visible = true
	_world_prompt_label.text = label_text
	if _world_prompt_icon != null:
		_world_prompt_icon.visible = can_act
		if _world_prompt_icon is _PawGlyph:
			(_world_prompt_icon as _PawGlyph).tint = Color(0.98, 0.80, 0.44) if not is_future else Color(0.68, 0.88, 1.0)
			_world_prompt_icon.queue_redraw()
	if _world_prompt_style != null:
		if can_act:
			_world_prompt_style.bg_color = Color(0.085, 0.062, 0.052, 0.86) if not is_future else Color(0.045, 0.075, 0.125, 0.88)
			_world_prompt_style.border_color = Color(0.96, 0.76, 0.40, 0.85) if not is_future else Color(0.62, 0.86, 1.0, 0.86)
			_world_prompt_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.80) if not is_future else Color(0.88, 0.95, 1.0))
		else:
			_world_prompt_style.bg_color = Color(0.06, 0.058, 0.068, 0.76)
			_world_prompt_style.border_color = Color(0.68, 0.64, 0.58, 0.44)
			_world_prompt_label.add_theme_color_override(&"font_color", Color(0.84, 0.80, 0.74))
	var vp := get_viewport().get_visible_rect().size
	var sz := _world_prompt_panel.get_combined_minimum_size()
	var px := clampf(screen_pos.x - sz.x * 0.5, 18.0, maxf(18.0, vp.x - sz.x - 18.0))
	var py := clampf(screen_pos.y - sz.y - 18.0, 68.0, maxf(68.0, vp.y - sz.y - 96.0))
	_world_prompt_panel.position = Vector2(px, py)


class _PawGlyph extends Control:
	var tint: Color = Color(0.98, 0.80, 0.44)

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0.0, 2.6), 3.6, tint)
		draw_circle(c + Vector2(-4.4, -2.0), 1.8, tint)
		draw_circle(c + Vector2(0.0, -4.0), 2.0, tint)
		draw_circle(c + Vector2(4.4, -2.0), 1.8, tint)
