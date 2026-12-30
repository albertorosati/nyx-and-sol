extends CanvasLayer

## Interfaccia Release-Ready di Nyx & Sol (100% GDScript · Desktop + Android + Web)
## - Titolo editoriale vivo sul diorama 1956 (Continua / Nuova Partita / Gioca / Audio)
## - HUD minimale con Safe Area Android, selettore Stanze con badge completamento & ricordi
## - Menu Pausa essenziale (Riprendi / Ricomincia stanza / Torna al titolo / Cancella salvataggio)
## - Epilogo cinematografico dopo Stanza 4 con riepilogo Explorer ed esplorazione libera
## - Totalmente saltata in --capture-native-screenshots per screenshot puliti.

signal title_play_requested()
signal epilogue_explore_requested()
signal epilogue_title_requested()
signal observe_mode_changed(active: bool)

const CN_BG := Color(0.063, 0.075, 0.102, 0.86)
const CN_BORDER := Color(0.78, 0.64, 0.42, 0.45)
const CN_TEXT := Color(0.937, 0.894, 0.812)
const CN_MUTED := Color(0.78, 0.72, 0.64)
const CN_ACCENT := Color(0.94, 0.80, 0.52)

var _title_overlay: Control
var _title_margin: MarginContainer
var _title_continue_btn: Button
var _title_play_btn: Button
var _title_rooms_btn: Button
var _title_rooms_panel: PanelContainer
var _title_room_buttons: Array[Button] = []
var _title_mute_btn: Button
var _title_tween: Tween
var _observe_mode: bool = false
var _observe_bar: HBoxContainer
var _observe_frame_btn: Button
var _observe_shot_btn: Button
var _observe_exit_btn: Button
var _observe_idle_t: float = 0.0
var _observe_btn_tween: Tween
var _postcard_frame_enabled: bool = true
var _capturing_postcard: bool = false
var _postcard_preview_root: Control
var _postcard_preview_top: ColorRect
var _postcard_preview_left: ColorRect
var _postcard_preview_right: ColorRect
var _postcard_preview_bottom: ColorRect
var _postcard_preview_rule: ColorRect
var _postcard_preview_caption: Label
var _shutter_flash_rect: ColorRect
var _shutter_flash_tween: Tween
var _ending_scroll: ScrollContainer
var _pause_scroll: ScrollContainer

var _hud_bar: Control
var _badge_panel: PanelContainer
var _room_badge: Label
var _top_right_bar: HBoxContainer
var _mute_btn: Button
var _quick_rooms_panel: PanelContainer
var _quick_room_buttons: Array[Button] = []

var _arrival_panel: PanelContainer
var _arrival_label: Label
var _arrival_tween: Tween
var _fade_rect: ColorRect
var _fade_tween: Tween
var _chapter_overlay: ColorRect
var _chapter_title_label: Label
var _chapter_sub_label: Label
var _chapter_tween: Tween

var _ending_overlay: ColorRect
var _ending_memories_label: Label
var _ending_mischief_label: Label
var _ending_extra_label: Label
var _ending_explore_btn: Button
var _ending_tween: Tween

var _pause_overlay: ColorRect
var _pause_resume_btn: Button
var _pause_audio_btn: Button
var _pause_reduce_motion_btn: Button
var _pause_haptics_btn: Button
var _pause_room_buttons: Array[Button] = []
var _pause_memory_list_box: GridContainer
var _pause_delete_btn: Button
var _pause_delete_armed: bool = false
var _pause_delete_timer: float = 0.0
var _memory_counter_label: Label
var _pause_mischief_label: Label

var _whisper_panel: PanelContainer
var _whisper_label: Label
var _whisper_tween: Tween

var _controls_legend_panel: PanelContainer
var _controls_legend_label: Label
var _controls_card_overlay: ColorRect
var _controls_card_label: Label
var _onb_near_paw: bool = false
var _onb_echo_unlocked: bool = false
var _onb_active_step: String = ""
var _onb_step_elapsed: float = 0.0
var _controls_legend_tween: Tween

var _hud_panel_styles: Array[StyleBoxFlat] = []
var _hud_era_buttons: Array[Button] = []
var _hud_era_tween: Tween
var _editorial_font: Font
var _era_badge_pulse_tween: Tween
var _world_prompt_panel: PanelContainer
var _world_prompt_label: Label
var _world_prompt_icon: Control
var _world_prompt_style: StyleBoxFlat
var _capture_native_mode: bool = false
var _dailies_mode: bool = false
var _last_synced_badge: String = ""
var _last_synced_future: bool = false


func _ready() -> void:
	layer = 12
	_capture_native_mode = (
		OS.get_cmdline_args().has("--capture-native-screenshots")
		or OS.get_cmdline_user_args().has("--capture-native-screenshots")
		or OS.get_cmdline_args().has("--capture-workbench-props")
		or OS.get_cmdline_user_args().has("--capture-workbench-props")
		or GameState.is_workbench_mode()
		or GameState.is_verify_playthrough_mode()
	)
	_dailies_mode = GameState.is_dailies_mode() and not _capture_native_mode
	_build_ui()

	GameState.room_changed.connect(func(_rid: String) -> void:
		clear_ambient_whisper()
		_refresh_hud()
		_sync_era_badge_and_theme(true)
	)
	GameState.era_changed.connect(func(_cat: String) -> void:
		fade_out_ambient_whisper(0.25)
		_refresh_hud()
		_sync_era_badge_and_theme(true)
	)
	GameState.save_updated.connect(_refresh_save_ui)
	GameState.memory_collected.connect(func(_mid: String, _p: String) -> void: _refresh_save_ui())
	GameState.input_mode_changed.connect(_on_input_mode_changed)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_apply_safe_area_layout)

	# Sincronizza preferenza Audio salvata all'avvio
	AudioEngine.set_music_volume(GameState.music_volume)
	AudioEngine.set_sfx_volume(GameState.sfx_volume)
	if GameState.audio_muted and not _dailies_mode:
		AudioEngine.set_muted(true)

	_refresh_save_ui()
	_refresh_hud()
	_refresh_controls_legend(true)
	_sync_era_badge_and_theme(true)
	_apply_safe_area_layout()

	if _capture_native_mode:
		_title_overlay.visible = false
		_hud_bar.visible = false
		_ending_overlay.visible = false
		_pause_overlay.visible = false
		if _controls_legend_panel != null:
			_controls_legend_panel.visible = false
		if _world_prompt_panel != null:
			_world_prompt_panel.visible = false
	elif _dailies_mode:
		# Modalità video dailies: solo badge Stanza/Epoca in alto a sinistra (zero prompt/sottotitoli/pulsanti)
		_title_overlay.visible = false
		_hud_bar.visible = true
		_hud_bar.modulate.a = 1.0
		if _top_right_bar != null:
			_top_right_bar.visible = false
		if _quick_rooms_panel != null:
			_quick_rooms_panel.visible = false
		_ending_overlay.visible = false
		_pause_overlay.visible = false
		if _controls_legend_panel != null:
			_controls_legend_panel.visible = false
		if _world_prompt_panel != null:
			_world_prompt_panel.visible = false
		if _whisper_panel != null:
			_whisper_panel.visible = false


func _process(dt: float) -> void:
	_sync_era_badge_and_theme(false)
	if _pause_delete_armed:
		_pause_delete_timer -= dt
		if _pause_delete_timer <= 0.0:
			_disarm_delete_button()
	if _observe_mode and not _capturing_postcard and _observe_bar != null and _observe_bar.visible:
		_observe_idle_t += dt
		if _observe_idle_t >= 2.8 and _observe_bar.modulate.a > 0.05:
			if _observe_btn_tween != null and _observe_btn_tween.is_valid():
				_observe_btn_tween.kill()
			_observe_btn_tween = create_tween()
			_observe_btn_tween.tween_property(_observe_bar, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	if not _capture_native_mode and not _dailies_mode and _controls_legend_panel != null:
		var can_show_onb: bool = (
			GameState.is_playing
			and not GameState.is_paused
			and not _observe_mode
			and _hud_bar.visible
			and not _ending_overlay.visible
			and (_controls_card_overlay == null or not _controls_card_overlay.visible)
			and GameState.input_mode != GameState.InputMode.TOUCH
		)
		var next_step: String = _pick_next_onboarding_step() if can_show_onb else ""
		if next_step.is_empty():
			_onb_active_step = ""
			_onb_step_elapsed = 0.0
			if _controls_legend_panel.visible:
				if _controls_legend_tween != null and _controls_legend_tween.is_valid():
					_controls_legend_tween.kill()
				_controls_legend_panel.visible = false
		else:
			if next_step != _onb_active_step:
				_onb_active_step = next_step
				_onb_step_elapsed = 0.0
				_controls_legend_label.text = _format_onboarding_hint(next_step)
				_controls_legend_panel.visible = true
				_controls_legend_panel.modulate.a = 0.0
				if _controls_legend_tween != null and _controls_legend_tween.is_valid():
					_controls_legend_tween.kill()
				_controls_legend_tween = create_tween()
				_controls_legend_tween.tween_property(_controls_legend_panel, "modulate:a", 0.90, 0.35).set_trans(Tween.TRANS_SINE)
			else:
				_onb_step_elapsed += dt
				if next_step == "meow" and _onb_step_elapsed >= 4.5:
					GameState.mark_onboarding_done("meow")


func _unhandled_input(event: InputEvent) -> void:
	if _capture_native_mode:
		return
	if _observe_mode and (event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag):
		_reveal_observe_exit_button()
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				if _controls_card_overlay != null and _controls_card_overlay.visible:
					_set_controls_card_visible(false)
				elif _observe_mode:
					set_observe_mode(false)
				elif _pause_overlay != null and _pause_overlay.visible:
					_close_pause_menu()
				elif _quick_rooms_panel != null and _quick_rooms_panel.visible:
					_quick_rooms_panel.visible = false
				elif _hud_bar.visible and not _ending_overlay.visible and GameState.is_playing:
					_open_pause_menu()
				return
			if key_event.keycode == KEY_P and GameState.is_playing and not _ending_overlay.visible and not _title_overlay.visible:
				if _pause_overlay != null and _pause_overlay.visible:
					_close_pause_menu()
				set_observe_mode(not _observe_mode)
				return
			if key_event.keycode == KEY_M:
				_on_toggle_audio_pressed()
				return
			if key_event.keycode == KEY_H and GameState.is_playing and not _ending_overlay.visible and not _title_overlay.visible:
				var show_now: bool = _controls_card_overlay == null or not _controls_card_overlay.visible
				_set_controls_card_visible(show_now)
				return
			if _observe_mode and key_event.keycode == KEY_SPACE:
				_reveal_observe_exit_button()
				_capture_postcard()
				return
			if _title_overlay.visible and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER or key_event.keycode == KEY_SPACE):
				if GameState.has_meaningful_progress():
					_on_continue_pressed()
				else:
					_on_play_or_new_game_pressed()
				return
	elif event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.pressed:
			if joy_event.button_index == JOY_BUTTON_START:
				if _observe_mode:
					set_observe_mode(false)
				elif _pause_overlay != null and _pause_overlay.visible:
					_close_pause_menu()
				elif _hud_bar.visible and not _ending_overlay.visible and GameState.is_playing:
					_open_pause_menu()
				return
			if _observe_mode and joy_event.button_index == JOY_BUTTON_B:
				set_observe_mode(false)
				return
			if _observe_mode and joy_event.button_index == JOY_BUTTON_A:
				_reveal_observe_exit_button()
				_capture_postcard()
				return
			if _observe_mode and joy_event.button_index == JOY_BUTTON_X:
				_reveal_observe_exit_button()
				_on_toggle_postcard_frame()
				return
			if _title_overlay.visible and joy_event.button_index == JOY_BUTTON_A:
				if GameState.has_meaningful_progress():
					_on_continue_pressed()
				else:
					_on_play_or_new_game_pressed()
				return


func _get_safe_margins() -> Dictionary:
	var left: float = 18.0
	var right: float = 18.0
	var top: float = 18.0
	var bottom: float = 18.0
	if DisplayServer.get_name() != "headless" and get_viewport() != null:
		var win_sz: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx: float = vp_sz.x / float(win_sz.x)
			var sy: float = vp_sz.y / float(win_sz.y)
			left = maxf(left, float(safe.position.x) * sx + 14.0)
			top = maxf(top, float(safe.position.y) * sy + 12.0)
			var phys_r: int = maxi(0, win_sz.x - (safe.position.x + safe.size.x))
			var phys_b: int = maxi(0, win_sz.y - (safe.position.y + safe.size.y))
			right = maxf(right, float(phys_r) * sx + 14.0)
			bottom = maxf(bottom, float(phys_b) * sy + 14.0)
	if OS.has_feature("android"):
		top = maxf(top, 24.0)
		left = maxf(left, 24.0)
		right = maxf(right, 24.0)
		bottom = maxf(bottom, 28.0)
	return {"left": left, "right": right, "top": top, "bottom": bottom}


func _apply_safe_area_layout() -> void:
	var m: Dictionary = _get_safe_margins()
	var s_left: float = float(m["left"])
	var s_right: float = float(m["right"])
	var s_top: float = float(m["top"])
	var s_bottom: float = float(m["bottom"])

	if _badge_panel != null:
		_badge_panel.position = Vector2(s_left, s_top)
	if _top_right_bar != null:
		_top_right_bar.offset_left = -s_right
		_top_right_bar.offset_right = -s_right
		_top_right_bar.offset_top = s_top
		_top_right_bar.offset_bottom = s_top + 38.0
	if _quick_rooms_panel != null:
		_quick_rooms_panel.offset_left = -s_right
		_quick_rooms_panel.offset_right = -s_right
		_quick_rooms_panel.offset_top = s_top + 46.0
	if _arrival_panel != null:
		_arrival_panel.offset_top = s_top + 52.0
	if _whisper_panel != null:
		_whisper_panel.offset_bottom = -(56.0 + s_bottom)
		_whisper_panel.offset_top = -(56.0 + s_bottom)
	if _controls_legend_panel != null:
		_controls_legend_panel.offset_left = s_left
		_controls_legend_panel.offset_bottom = -s_bottom
	if _title_margin != null:
		_title_margin.add_theme_constant_override(&"margin_left", int(maxf(58.0, s_left + 16.0)))
		_title_margin.add_theme_constant_override(&"margin_right", int(maxf(58.0, s_right + 16.0)))
		_title_margin.add_theme_constant_override(&"margin_top", int(maxf(42.0, s_top + 12.0)))
		_title_margin.add_theme_constant_override(&"margin_bottom", int(maxf(42.0, s_bottom + 12.0)))
	if _observe_bar != null:
		_observe_bar.offset_right = -s_right
		_observe_bar.offset_left = -s_right
		_observe_bar.offset_top = s_top
		_observe_bar.offset_bottom = s_top + 38.0
	if get_viewport() != null:
		var vp_sz := get_viewport().get_visible_rect().size
		var max_card_h := maxf(220.0, vp_sz.y - s_top - s_bottom - 36.0)
		if _pause_scroll != null:
			_pause_scroll.custom_minimum_size = Vector2(minf(392.0, maxf(280.0, vp_sz.x - s_left - s_right - 72.0)), minf(470.0, max_card_h))
		if _ending_scroll != null:
			_ending_scroll.custom_minimum_size = Vector2(minf(490.0, maxf(280.0, vp_sz.x - s_left - s_right - 72.0)), minf(360.0, max_card_h))


func _build_ui() -> void:
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Noto Serif", "DejaVu Serif", "Georgia", "serif"])
	_editorial_font = system_font

	# ==========================================================================
	# 1. SCHERMATA DEL TITOLO EDITORIALE SUL DIORAMA VIVO (1956)
	# ==========================================================================
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_overlay)

	# Velatura atmosferica leggera: lascia splendere camino, god-rays, Sol al focolare e Nyx-eco
	var title_wash := ColorRect.new()
	title_wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_wash.color = Color(0.024, 0.022, 0.032, 0.16)
	title_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(title_wash)

	_title_margin = MarginContainer.new()
	_title_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_margin.add_theme_constant_override(&"margin_left", 58)
	_title_margin.add_theme_constant_override(&"margin_right", 58)
	_title_margin.add_theme_constant_override(&"margin_top", 46)
	_title_margin.add_theme_constant_override(&"margin_bottom", 46)
	_title_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_margin)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	title_col.add_theme_constant_override(&"separation", 10)
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_margin.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.text = "NYX  &  SOL"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_lbl.add_theme_font_size_override(&"font_size", 52)
	title_lbl.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.78))
	title_lbl.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.02, 0.92))
	title_lbl.add_theme_constant_override(&"shadow_offset_x", 0)
	title_lbl.add_theme_constant_override(&"shadow_offset_y", 4)
	title_lbl.add_theme_constant_override(&"shadow_outline_size", 10)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		title_lbl.add_theme_font_override(&"font", _editorial_font)
	title_col.add_child(title_lbl)

	var subtitle_lbl := Label.new()
	subtitle_lbl.text = "1956 · 2056 — Un secolo tra due passi"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	subtitle_lbl.add_theme_font_size_override(&"font_size", 16)
	subtitle_lbl.add_theme_color_override(&"font_color", Color(0.90, 0.80, 0.63, 0.95))
	subtitle_lbl.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.02, 0.88))
	subtitle_lbl.add_theme_constant_override(&"shadow_offset_x", 0)
	subtitle_lbl.add_theme_constant_override(&"shadow_offset_y", 2)
	subtitle_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		subtitle_lbl.add_theme_font_override(&"font", _editorial_font)
	title_col.add_child(subtitle_lbl)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(180, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	divider.color = Color(0.84, 0.68, 0.42, 0.58)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(divider)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(spacer)

	var btn_stack := VBoxContainer.new()
	btn_stack.custom_minimum_size = Vector2(226, 0)
	btn_stack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_stack.add_theme_constant_override(&"separation", 9)
	title_col.add_child(btn_stack)

	_title_continue_btn = _make_button("Continua", true)
	_title_continue_btn.pressed.connect(_on_continue_pressed)
	btn_stack.add_child(_title_continue_btn)

	_title_play_btn = _make_button("Gioca", true)
	_title_play_btn.pressed.connect(_on_play_or_new_game_pressed)
	btn_stack.add_child(_title_play_btn)

	var aux_row := HBoxContainer.new()
	aux_row.add_theme_constant_override(&"separation", 8)
	btn_stack.add_child(aux_row)

	_title_rooms_btn = _make_button("Stanze", false, true)
	_title_rooms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_rooms_btn.pressed.connect(func() -> void:
		if _title_rooms_panel != null:
			_title_rooms_panel.visible = not _title_rooms_panel.visible
	)
	aux_row.add_child(_title_rooms_btn)

	_title_mute_btn = _make_button("Audio: ON", false, true)
	_title_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_mute_btn.pressed.connect(_on_toggle_audio_pressed)
	aux_row.add_child(_title_mute_btn)

	_title_rooms_panel = PanelContainer.new()
	_title_rooms_panel.visible = false
	var tr_style := _make_cozy_panel_style(10, 12, 10)
	_title_rooms_panel.add_theme_stylebox_override(&"panel", tr_style)
	title_col.add_child(_title_rooms_panel)

	var tr_box := VBoxContainer.new()
	tr_box.add_theme_constant_override(&"separation", 6)
	_title_rooms_panel.add_child(tr_box)

	for i in range(GameState.ROOM_ORDER.size()):
		var rid: String = GameState.ROOM_ORDER[i]
		var trb := _make_button("%s · %s" % [GameState.get_room_roman(rid), GameState.get_room_title(rid)], false, true)
		trb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		trb.custom_minimum_size = Vector2(210, 0)
		trb.pressed.connect(func() -> void:
			_title_rooms_panel.visible = false
			_enter_game_from_title(rid, false)
		)
		tr_box.add_child(trb)
		_title_room_buttons.append(trb)

	# ==========================================================================
	# 2. HUD MINIMALE IN-GAME (BADGE STANZA/EPOCA + AUDIO / STANZE / MENU)
	# ==========================================================================
	_hud_bar = Control.new()
	_hud_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bar.visible = false
	add_child(_hud_bar)

	_badge_panel = PanelContainer.new()
	var bp_style := _make_cozy_panel_style(9, 14, 8)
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

	_top_right_bar = HBoxContainer.new()
	_top_right_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_top_right_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_top_right_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_right_bar.add_theme_constant_override(&"separation", 8)
	_hud_bar.add_child(_top_right_bar)

	_mute_btn = _make_button("Audio: ON", false, true)
	_mute_btn.pressed.connect(_on_toggle_audio_pressed)
	_top_right_bar.add_child(_mute_btn)
	_hud_era_buttons.append(_mute_btn)

	var rooms_btn := _make_button("Stanze", false, true)
	rooms_btn.pressed.connect(func() -> void:
		_refresh_hud()
		_quick_rooms_panel.visible = not _quick_rooms_panel.visible
	)
	_top_right_bar.add_child(rooms_btn)
	_hud_era_buttons.append(rooms_btn)

	var menu_btn := _make_button("Menu", false, true)
	menu_btn.pressed.connect(_open_pause_menu)
	_top_right_bar.add_child(menu_btn)
	_hud_era_buttons.append(menu_btn)

	# Selettore rapido stanze in-game con indicatori discreti (completata + ricordo)
	_quick_rooms_panel = PanelContainer.new()
	_quick_rooms_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quick_rooms_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_quick_rooms_panel.add_theme_stylebox_override(&"panel", bp_style)
	_quick_rooms_panel.visible = false
	_hud_bar.add_child(_quick_rooms_panel)

	var qr_box := VBoxContainer.new()
	qr_box.add_theme_constant_override(&"separation", 6)
	_quick_rooms_panel.add_child(qr_box)

	for i in range(GameState.ROOM_ORDER.size()):
		var rid: String = GameState.ROOM_ORDER[i]
		var qb := _make_button("Stanza %d · %s" % [i + 1, GameState.get_room_title(rid)], false, true)
		qb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		qb.custom_minimum_size = Vector2(238, 0)
		qb.pressed.connect(func() -> void:
			_quick_rooms_panel.visible = false
			_transition_to_room(rid)
		)
		qr_box.add_child(qb)
		_quick_room_buttons.append(qb)

	# Legenda tasti minimalista Desktop / Web-Desktop (si attenua dopo pochi secondi, toggle con H)
	_controls_legend_panel = PanelContainer.new()
	_controls_legend_panel.anchor_left = 0.0
	_controls_legend_panel.anchor_right = 0.0
	_controls_legend_panel.anchor_top = 1.0
	_controls_legend_panel.anchor_bottom = 1.0
	_controls_legend_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controls_legend_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_legend_panel.visible = false
	var legend_style := StyleBoxFlat.new()
	legend_style.bg_color = Color(0.068, 0.058, 0.056, 0.62)
	legend_style.border_color = Color(0.76, 0.61, 0.40, 0.34)
	legend_style.set_border_width_all(1)
	legend_style.set_corner_radius_all(9)
	legend_style.content_margin_left = 12
	legend_style.content_margin_right = 12
	legend_style.content_margin_top = 7
	legend_style.content_margin_bottom = 7
	_controls_legend_panel.add_theme_stylebox_override(&"panel", legend_style)
	_hud_panel_styles.append(legend_style)
	_hud_bar.add_child(_controls_legend_panel)

	_controls_legend_label = Label.new()
	_controls_legend_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_legend_label.add_theme_font_size_override(&"font_size", 12)
	_controls_legend_label.add_theme_color_override(&"font_color", Color(0.92, 0.87, 0.78, 0.94))
	_controls_legend_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_controls_legend_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_controls_legend_label.add_theme_constant_override(&"shadow_offset_y", 1)
	if _editorial_font != null:
		_controls_legend_label.add_theme_font_override(&"font", _editorial_font)
	_controls_legend_panel.add_child(_controls_legend_label)

	# ==========================================================================
	# 3. BANNER ELEGANTE DI ARRIVO STANZA (APPARE E SVANISCE IN 2.2s)
	# ==========================================================================
	_arrival_panel = PanelContainer.new()
	_arrival_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_arrival_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_arrival_panel.offset_left = 0
	_arrival_panel.offset_right = 0
	var arr_style := StyleBoxFlat.new()
	arr_style.bg_color = Color(0.045, 0.040, 0.058, 0.80)
	arr_style.border_color = Color(0.82, 0.66, 0.42, 0.40)
	arr_style.set_border_width_all(2)
	arr_style.set_corner_radius_all(10)
	arr_style.content_margin_left = 24
	arr_style.content_margin_right = 24
	arr_style.content_margin_top = 10
	arr_style.content_margin_bottom = 10
	_arrival_panel.add_theme_stylebox_override(&"panel", arr_style)
	_hud_panel_styles.append(arr_style)
	_arrival_panel.visible = false
	_arrival_panel.modulate.a = 0.0
	_arrival_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrival_panel)

	_arrival_label = Label.new()
	_arrival_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrival_label.add_theme_font_size_override(&"font_size", 22)
	_arrival_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.82))
	_arrival_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_arrival_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_arrival_label.add_theme_constant_override(&"shadow_offset_y", 2)
	_arrival_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		_arrival_label.add_theme_font_override(&"font", _editorial_font)
	_arrival_panel.add_child(_arrival_label)

	# ==========================================================================
	# 4. SCHEDA EPILOGO POETICA DOPO STANZA 4 (FADE-IN MORBIDO + RIEPILOGO EXPLORER)
	# ==========================================================================
	_ending_overlay = ColorRect.new()
	_ending_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.color = Color(0.032, 0.030, 0.052, 0.62)
	_ending_overlay.visible = false
	_ending_overlay.modulate.a = 0.0
	add_child(_ending_overlay)

	var end_center := CenterContainer.new()
	end_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.add_child(end_center)

	var end_card := PanelContainer.new()
	var end_style := StyleBoxFlat.new()
	end_style.bg_color = Color(0.060, 0.052, 0.072, 0.88)
	end_style.border_color = Color(0.86, 0.70, 0.44, 0.62)
	end_style.set_border_width_all(2)
	end_style.set_corner_radius_all(14)
	end_style.set_content_margin_all(24)
	end_card.add_theme_stylebox_override(&"panel", end_style)
	_hud_panel_styles.append(end_style)
	end_center.add_child(end_card)

	_ending_scroll = ScrollContainer.new()
	_ending_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ending_scroll.custom_minimum_size = Vector2(490, 320)
	end_card.add_child(_ending_scroll)

	var end_box := VBoxContainer.new()
	end_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end_box.add_theme_constant_override(&"separation", 14)
	_ending_scroll.add_child(end_box)

	var end_title := Label.new()
	end_title.text = "Attraverso un Secolo"
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.add_theme_font_size_override(&"font_size", 34)
	end_title.add_theme_color_override(&"font_color", Color(0.98, 0.90, 0.74))
	if _editorial_font != null:
		end_title.add_theme_font_override(&"font", _editorial_font)
	end_box.add_child(end_title)

	var end_poem := Label.new()
	end_poem.text = "Un secolo può cambiare ogni stanza,\nma non cancella mai chi continua a cercarsi."
	end_poem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_poem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_poem.add_theme_font_size_override(&"font_size", 16)
	end_poem.add_theme_color_override(&"font_color", Color(0.86, 0.81, 0.74))
	if _editorial_font != null:
		end_poem.add_theme_font_override(&"font", _editorial_font)
	end_box.add_child(end_poem)

	var end_div := ColorRect.new()
	end_div.custom_minimum_size = Vector2(96, 1)
	end_div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	end_div.color = Color(0.84, 0.68, 0.42, 0.45)
	end_box.add_child(end_div)

	_ending_memories_label = Label.new()
	_ending_memories_label.text = "Ricordi ritrovati: 0 / 8"
	_ending_memories_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_memories_label.add_theme_font_size_override(&"font_size", 15)
	_ending_memories_label.add_theme_color_override(&"font_color", CN_ACCENT)
	if _editorial_font != null:
		_ending_memories_label.add_theme_font_override(&"font", _editorial_font)
	end_box.add_child(_ending_memories_label)

	_ending_mischief_label = Label.new()
	_ending_mischief_label.text = "Marachelle feline: 0 oggetti smossi"
	_ending_mischief_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_mischief_label.add_theme_font_size_override(&"font_size", 13)
	_ending_mischief_label.add_theme_color_override(&"font_color", CN_MUTED)
	if _editorial_font != null:
		_ending_mischief_label.add_theme_font_override(&"font", _editorial_font)
	end_box.add_child(_ending_mischief_label)

	_ending_extra_label = Label.new()
	_ending_extra_label.text = "★ Ogni frammento della casa ha ritrovato la sua voce."
	_ending_extra_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_extra_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_extra_label.add_theme_font_size_override(&"font_size", 13)
	_ending_extra_label.add_theme_color_override(&"font_color", Color(0.76, 0.88, 1.0))
	_ending_extra_label.visible = false
	end_box.add_child(_ending_extra_label)

	var end_btns := HBoxContainer.new()
	end_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	end_btns.add_theme_constant_override(&"separation", 12)
	end_box.add_child(end_btns)

	_ending_explore_btn = _make_button("Esplora la casa", true)
	_ending_explore_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ending_explore_btn.pressed.connect(_on_epilogue_explore_pressed)
	end_btns.add_child(_ending_explore_btn)

	var end_title_btn := _make_button("Torna al titolo", false)
	end_title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end_title_btn.pressed.connect(_on_epilogue_title_pressed)
	end_btns.add_child(end_title_btn)

	# ==========================================================================
	# 5. MENU PAUSA COZY-NOIR (STANZE I–IV, 8 RICORDI, MARACHELLE, OPZIONI)
	# ==========================================================================
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.032, 0.035, 0.050, 0.78)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var pause_center := CenterContainer.new()
	pause_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(pause_center)

	var pause_card := PanelContainer.new()
	var pause_style := _make_cozy_panel_style(10, 22, 18)
	pause_style.bg_color = Color(0.063, 0.075, 0.102, 0.94)
	pause_card.add_theme_stylebox_override(&"panel", pause_style)
	_hud_panel_styles.append(pause_style)
	pause_center.add_child(pause_card)

	_pause_scroll = ScrollContainer.new()
	_pause_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pause_scroll.custom_minimum_size = Vector2(392, 460)
	pause_card.add_child(_pause_scroll)

	var pause_box := VBoxContainer.new()
	pause_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_box.add_theme_constant_override(&"separation", 9)
	_pause_scroll.add_child(pause_box)

	var pause_title := Label.new()
	pause_title.text = "Menu"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override(&"font_size", 26)
	pause_title.add_theme_color_override(&"font_color", CN_TEXT)
	if _editorial_font != null:
		pause_title.add_theme_font_override(&"font", _editorial_font)
	pause_box.add_child(pause_title)

	_pause_resume_btn = _make_button("Riprendi", true)
	_pause_resume_btn.pressed.connect(_close_pause_menu)
	pause_box.add_child(_pause_resume_btn)

	# Selezione rapida stanza I–IV
	var room_row := HBoxContainer.new()
	room_row.add_theme_constant_override(&"separation", 6)
	pause_box.add_child(room_row)
	for i in range(GameState.ROOM_ORDER.size()):
		var rid: String = GameState.ROOM_ORDER[i]
		var rb := _make_button(GameState.get_room_roman(rid), false, true)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.pressed.connect(func() -> void:
			_close_pause_menu()
			_transition_to_room(rid)
		)
		room_row.add_child(rb)
		_pause_room_buttons.append(rb)

	# Riepilogo Ricordi (X / 8) + lista dei ricordi ritrovati
	_memory_counter_label = Label.new()
	_memory_counter_label.text = "Ricordi: 0 / 8"
	_memory_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memory_counter_label.add_theme_font_size_override(&"font_size", 14)
	_memory_counter_label.add_theme_color_override(&"font_color", CN_ACCENT)
	if _editorial_font != null:
		_memory_counter_label.add_theme_font_override(&"font", _editorial_font)
	pause_box.add_child(_memory_counter_label)

	var mem_scroll := ScrollContainer.new()
	mem_scroll.custom_minimum_size = Vector2(0, 128)
	mem_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pause_box.add_child(mem_scroll)

	_pause_memory_list_box = GridContainer.new()
	_pause_memory_list_box.columns = 2
	_pause_memory_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_memory_list_box.add_theme_constant_override(&"h_separation", 8)
	_pause_memory_list_box.add_theme_constant_override(&"v_separation", 8)
	mem_scroll.add_child(_pause_memory_list_box)

	_pause_mischief_label = Label.new()
	_pause_mischief_label.text = "Marachelle feline: 0 oggetti smossi"
	_pause_mischief_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_mischief_label.add_theme_font_size_override(&"font_size", 12)
	_pause_mischief_label.add_theme_color_override(&"font_color", CN_MUTED)
	if _editorial_font != null:
		_pause_mischief_label.add_theme_font_override(&"font", _editorial_font)
	pause_box.add_child(_pause_mischief_label)

	var opt_row := HBoxContainer.new()
	opt_row.add_theme_constant_override(&"separation", 8)
	pause_box.add_child(opt_row)

	_pause_audio_btn = _make_button("Audio: ON", false, true)
	_pause_audio_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_audio_btn.pressed.connect(_on_toggle_audio_pressed)
	opt_row.add_child(_pause_audio_btn)

	_pause_reduce_motion_btn = _make_button("Moto ridotto: OFF", false, true)
	_pause_reduce_motion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_reduce_motion_btn.pressed.connect(_on_toggle_reduce_motion_pressed)
	opt_row.add_child(_pause_reduce_motion_btn)

	_pause_haptics_btn = _make_button("Vibrazione: ON", false, true)
	_pause_haptics_btn.pressed.connect(_on_toggle_haptics_pressed)
	pause_box.add_child(_pause_haptics_btn)

	var observe_btn := _make_button("Osserva la casa", false, true)
	observe_btn.pressed.connect(func() -> void:
		_close_pause_menu()
		set_observe_mode(true)
	)
	pause_box.add_child(observe_btn)

	var controls_btn := _make_button("Comandi", false, true)
	controls_btn.pressed.connect(func() -> void:
		_set_controls_card_visible(true)
	)
	pause_box.add_child(controls_btn)

	var restart_room_btn := _make_button("Ricomincia stanza", false, true)
	restart_room_btn.pressed.connect(_on_restart_room_pressed)
	pause_box.add_child(restart_room_btn)

	var to_title_btn := _make_button("Torna al titolo", false, true)
	to_title_btn.pressed.connect(_on_return_to_title_pressed)
	pause_box.add_child(to_title_btn)

	_pause_delete_btn = _make_button("Cancella salvataggio", false, true)
	_pause_delete_btn.pressed.connect(_on_delete_save_pressed)
	pause_box.add_child(_pause_delete_btn)

	# Scheda completa Comandi (richiamabile sempre con tasto H o dal Menu di pausa)
	_controls_card_overlay = ColorRect.new()
	_controls_card_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_card_overlay.color = Color(0.025, 0.024, 0.032, 0.62)
	_controls_card_overlay.visible = false
	add_child(_controls_card_overlay)

	var cc_center := CenterContainer.new()
	cc_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_card_overlay.add_child(cc_center)

	var cc_panel := PanelContainer.new()
	cc_panel.custom_minimum_size = Vector2(390, 0)
	var cc_style := StyleBoxFlat.new()
	cc_style.bg_color = Color(0.068, 0.058, 0.058, 0.96)
	cc_style.border_color = Color(0.80, 0.64, 0.40, 0.56)
	cc_style.set_border_width_all(1)
	cc_style.set_corner_radius_all(12)
	cc_style.set_content_margin_all(22)
	cc_panel.add_theme_stylebox_override(&"panel", cc_style)
	cc_center.add_child(cc_panel)

	var cc_box := VBoxContainer.new()
	cc_box.add_theme_constant_override(&"separation", 12)
	cc_panel.add_child(cc_box)

	var cc_title := Label.new()
	cc_title.text = "Comandi"
	cc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cc_title.add_theme_font_size_override(&"font_size", 22)
	cc_title.add_theme_color_override(&"font_color", CN_TEXT)
	if _editorial_font != null:
		cc_title.add_theme_font_override(&"font", _editorial_font)
	cc_box.add_child(cc_title)

	_controls_card_label = Label.new()
	_controls_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_card_label.add_theme_font_size_override(&"font_size", 14)
	_controls_card_label.add_theme_color_override(&"font_color", CN_TEXT)
	if _editorial_font != null:
		_controls_card_label.add_theme_font_override(&"font", _editorial_font)
	cc_box.add_child(_controls_card_label)

	var cc_close := _make_button("Chiudi", true, true)
	cc_close.pressed.connect(func() -> void: _set_controls_card_visible(false))
	cc_box.add_child(cc_close)

	# Cornice anteprima Cartolina (attiva in modalità Osserva quando Cornice: Cartolina è selezionata)
	_postcard_preview_root = Control.new()
	_postcard_preview_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_postcard_preview_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_root.visible = false
	add_child(_postcard_preview_root)

	_postcard_preview_top = ColorRect.new()
	_postcard_preview_top.anchor_left = 0.0
	_postcard_preview_top.anchor_right = 1.0
	_postcard_preview_top.anchor_top = 0.0
	_postcard_preview_top.anchor_bottom = 0.0
	_postcard_preview_top.offset_bottom = 14.0
	_postcard_preview_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_root.add_child(_postcard_preview_top)

	_postcard_preview_left = ColorRect.new()
	_postcard_preview_left.anchor_left = 0.0
	_postcard_preview_left.anchor_right = 0.0
	_postcard_preview_left.anchor_top = 0.0
	_postcard_preview_left.anchor_bottom = 1.0
	_postcard_preview_left.offset_right = 14.0
	_postcard_preview_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_root.add_child(_postcard_preview_left)

	_postcard_preview_right = ColorRect.new()
	_postcard_preview_right.anchor_left = 1.0
	_postcard_preview_right.anchor_right = 1.0
	_postcard_preview_right.anchor_top = 0.0
	_postcard_preview_right.anchor_bottom = 1.0
	_postcard_preview_right.offset_left = -14.0
	_postcard_preview_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_root.add_child(_postcard_preview_right)

	_postcard_preview_bottom = ColorRect.new()
	_postcard_preview_bottom.anchor_left = 0.0
	_postcard_preview_bottom.anchor_right = 1.0
	_postcard_preview_bottom.anchor_top = 1.0
	_postcard_preview_bottom.anchor_bottom = 1.0
	_postcard_preview_bottom.offset_top = -46.0
	_postcard_preview_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_root.add_child(_postcard_preview_bottom)

	_postcard_preview_rule = ColorRect.new()
	_postcard_preview_rule.anchor_left = 0.0
	_postcard_preview_rule.anchor_right = 1.0
	_postcard_preview_rule.anchor_top = 0.0
	_postcard_preview_rule.anchor_bottom = 0.0
	_postcard_preview_rule.offset_left = 14.0
	_postcard_preview_rule.offset_right = -14.0
	_postcard_preview_rule.offset_top = 0.0
	_postcard_preview_rule.offset_bottom = 1.0
	_postcard_preview_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_postcard_preview_bottom.add_child(_postcard_preview_rule)

	_postcard_preview_caption = Label.new()
	_postcard_preview_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_postcard_preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_postcard_preview_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_postcard_preview_caption.add_theme_font_size_override(&"font_size", 14)
	_postcard_preview_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		_postcard_preview_caption.add_theme_font_override(&"font", _editorial_font)
	_postcard_preview_bottom.add_child(_postcard_preview_caption)

	# Barra discreta Modalità Cartolina / Osserva la casa (visibile su movimento mouse/touch, dissolve dopo 2.8s)
	_observe_bar = HBoxContainer.new()
	_observe_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_observe_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_observe_bar.alignment = BoxContainer.ALIGNMENT_END
	_observe_bar.add_theme_constant_override(&"separation", 8)
	_observe_bar.visible = false
	_observe_bar.modulate.a = 0.0
	add_child(_observe_bar)

	_observe_frame_btn = _make_button("Cornice: Cartolina", false, true)
	_observe_frame_btn.pressed.connect(_on_toggle_postcard_frame)
	_observe_bar.add_child(_observe_frame_btn)

	_observe_shot_btn = _make_button("Scatta Cartolina", true, true)
	_observe_shot_btn.pressed.connect(_capture_postcard)
	_observe_bar.add_child(_observe_shot_btn)

	_observe_exit_btn = _make_button("Esci", false, true)
	_observe_exit_btn.pressed.connect(func() -> void: set_observe_mode(false))
	_observe_bar.add_child(_observe_exit_btn)

	# Flash morbido otturatore (MOUSE_FILTER_IGNORE, max 0.22 alpha)
	_shutter_flash_rect = ColorRect.new()
	_shutter_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shutter_flash_rect.color = Color(1.0, 0.97, 0.90, 0.0)
	_shutter_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shutter_flash_rect)

	# ==========================================================================
	# 6. SIPARIO DISSOLVENZA, CARTELLO CAPITOLO & SUSSURRI AMBIENTALI
	# ==========================================================================
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.055, 0.058, 0.075, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	_chapter_overlay = ColorRect.new()
	_chapter_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_overlay.color = Color(0.055, 0.058, 0.078, 1.0)
	_chapter_overlay.modulate.a = 0.0
	_chapter_overlay.visible = false
	_chapter_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chapter_overlay)

	var chap_center := CenterContainer.new()
	chap_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	chap_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_overlay.add_child(chap_center)

	var chap_col := VBoxContainer.new()
	chap_col.alignment = BoxContainer.ALIGNMENT_CENTER
	chap_col.add_theme_constant_override(&"separation", 10)
	chap_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chap_center.add_child(chap_col)

	_chapter_title_label = Label.new()
	_chapter_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_title_label.add_theme_font_size_override(&"font_size", 42)
	_chapter_title_label.add_theme_color_override(&"font_color", CN_TEXT)
	_chapter_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		_chapter_title_label.add_theme_font_override(&"font", _editorial_font)
	chap_col.add_child(_chapter_title_label)

	var chap_div := ColorRect.new()
	chap_div.custom_minimum_size = Vector2(92, 1)
	chap_div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chap_div.color = CN_BORDER
	chap_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chap_col.add_child(chap_div)

	_chapter_sub_label = Label.new()
	_chapter_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_sub_label.add_theme_font_size_override(&"font_size", 16)
	_chapter_sub_label.add_theme_color_override(&"font_color", CN_MUTED)
	_chapter_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _editorial_font != null:
		_chapter_sub_label.add_theme_font_override(&"font", _editorial_font)
	chap_col.add_child(_chapter_sub_label)

	_whisper_panel = PanelContainer.new()
	_whisper_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_whisper_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_whisper_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_whisper_panel.offset_left = 0.0
	_whisper_panel.offset_right = 0.0
	_whisper_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_panel.visible = false
	_whisper_panel.modulate.a = 0.0
	var whisper_style := StyleBoxFlat.new()
	whisper_style.bg_color = Color(0.05, 0.06, 0.09, 0.72)
	whisper_style.border_color = Color(0.86, 0.74, 0.54, 0.22)
	whisper_style.set_border_width_all(1)
	whisper_style.set_corner_radius_all(14)
	whisper_style.content_margin_left = 20
	whisper_style.content_margin_right = 20
	whisper_style.content_margin_top = 9
	whisper_style.content_margin_bottom = 9
	_whisper_panel.add_theme_stylebox_override(&"panel", whisper_style)
	add_child(_whisper_panel)

	_whisper_label = Label.new()
	_whisper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whisper_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_whisper_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_whisper_label.add_theme_font_size_override(&"font_size", 15)
	_whisper_label.add_theme_color_override(&"font_color", Color(0.96, 0.93, 0.86))
	_whisper_label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.82))
	_whisper_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_whisper_label.add_theme_constant_override(&"shadow_offset_y", 1)
	_whisper_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whisper_panel.add_child(_whisper_label)

	# ==========================================================================
	# 7. BADGE CONTESTUALE IN-WORLD SOPRA GLI OGGETTI ENIGMA
	# ==========================================================================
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
	_style_button(b, primary, compact)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06).set_ease(Tween.EASE_OUT)
	)
	b.button_up.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	)
	return b


func _make_cozy_panel_style(radius: int = 9, pad_x: int = 16, pad_y: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = CN_BG
	st.border_color = CN_BORDER
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


func _style_button(b: Button, primary: bool, compact: bool = false) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.76, 0.56, 0.28, 0.94) if primary else CN_BG
	st.border_color = Color(0.95, 0.80, 0.52, 0.78) if primary else CN_BORDER
	st.set_border_width_all(1)
	st.set_corner_radius_all(9)
	if compact:
		st.content_margin_left = 13
		st.content_margin_right = 13
		st.content_margin_top = 7
		st.content_margin_bottom = 7
		b.add_theme_font_size_override(&"font_size", 14)
	else:
		st.content_margin_left = 18
		st.content_margin_right = 18
		st.content_margin_top = 11
		st.content_margin_bottom = 11
		b.add_theme_font_size_override(&"font_size", 16)
	b.add_theme_stylebox_override(&"normal", st)

	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = st.bg_color.lightened(0.11)
	hover.border_color = st.border_color.lightened(0.18)
	b.add_theme_stylebox_override(&"hover", hover)

	var pressed := st.duplicate() as StyleBoxFlat
	pressed.bg_color = st.bg_color.lightened(0.18)
	pressed.border_color = Color(0.98, 0.88, 0.66, 0.90)
	b.add_theme_stylebox_override(&"pressed", pressed)

	var disabled := st.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.063, 0.075, 0.102, 0.52)
	disabled.border_color = Color(0.42, 0.38, 0.36, 0.25)
	b.add_theme_stylebox_override(&"disabled", disabled)

	b.add_theme_color_override(&"font_color", Color(0.08, 0.06, 0.04) if primary else CN_TEXT)
	b.add_theme_color_override(&"font_hover_color", Color(0.06, 0.04, 0.03) if primary else Color(1.0, 0.96, 0.88))
	b.add_theme_color_override(&"font_pressed_color", Color(0.06, 0.04, 0.03) if primary else Color(1.0, 0.96, 0.88))
	b.add_theme_color_override(&"font_disabled_color", Color(0.56, 0.52, 0.48, 0.58))


func _refresh_save_ui() -> void:
	var has_prog: bool = GameState.has_meaningful_progress()
	if _title_continue_btn != null:
		_title_continue_btn.visible = has_prog
	if _title_play_btn != null:
		_title_play_btn.text = "Nuova Partita" if has_prog else "Gioca"
		_style_button(_title_play_btn, not has_prog, false)
	for i in range(mini(_title_room_buttons.size(), GameState.ROOM_ORDER.size())):
		var rid: String = GameState.ROOM_ORDER[i]
		_title_room_buttons[i].disabled = not GameState.unlocked_rooms.has(rid)
	var audio_txt := "Audio: OFF" if AudioEngine.is_muted else "Audio: ON"
	if _title_mute_btn != null:
		_title_mute_btn.text = audio_txt
	if _mute_btn != null:
		_mute_btn.text = audio_txt
	if _pause_audio_btn != null:
		_pause_audio_btn.text = audio_txt
	if _memory_counter_label != null:
		_memory_counter_label.text = "Ricordi: %d / %d" % [GameState.memories_found.size(), GameState.MEMORY_IDS.size()]
	if _pause_reduce_motion_btn != null:
		_pause_reduce_motion_btn.text = "Moto ridotto: %s" % ("ON" if GameState.reduce_camera_motion else "OFF")
	if _pause_haptics_btn != null:
		_pause_haptics_btn.text = "Vibrazione: %s" % ("ON" if GameState.haptics_enabled else "OFF")
	_refresh_hud()


func _on_toggle_reduce_motion_pressed() -> void:
	GameState.set_reduce_camera_motion(not GameState.reduce_camera_motion)
	if _pause_reduce_motion_btn != null:
		_pause_reduce_motion_btn.text = "Moto ridotto: %s" % ("ON" if GameState.reduce_camera_motion else "OFF")


func _on_toggle_haptics_pressed() -> void:
	GameState.set_haptics_enabled(not GameState.haptics_enabled)
	if _pause_haptics_btn != null:
		_pause_haptics_btn.text = "Vibrazione: %s" % ("ON" if GameState.haptics_enabled else "OFF")
	if GameState.haptics_enabled:
		AudioEngine.trigger_haptic(14, 0.14, 0.0)


func _on_input_mode_changed(_mode: int) -> void:
	_refresh_controls_legend(true)


func update_onboarding_context(near_paw: bool, echo_unlocked: bool) -> void:
	_onb_near_paw = near_paw
	if echo_unlocked:
		_onb_echo_unlocked = true


func _pick_next_onboarding_step() -> String:
	if not GameState.is_onboarding_done("move"):
		return "move"
	if not GameState.is_onboarding_done("jump"):
		return "jump"
	if _onb_near_paw and not GameState.is_onboarding_done("paw"):
		return "paw"
	if _onb_echo_unlocked and not GameState.is_onboarding_done("era"):
		return "era"
	if GameState.is_onboarding_done("paw") and GameState.is_onboarding_done("era") and not GameState.is_onboarding_done("meow"):
		return "meow"
	return ""


func _format_onboarding_hint(step_id: String) -> String:
	if GameState.input_mode == GameState.InputMode.GAMEPAD:
		match step_id:
			"move":
				return "Muovi (Stick Sx)"
			"jump":
				return "Salta (A)"
			"paw":
				return "Zampa (X)"
			"era":
				return "Epoca (B / LB / RB)"
			"meow":
				return "Miao (Y)"
	else:
		match step_id:
			"move":
				return "Muovi (WASD / Frecce)"
			"jump":
				return "Salta (Spazio)"
			"paw":
				return "Zampa (E / F)"
			"era":
				return "Epoca (Tab / Q)"
			"meow":
				return "Miao (C)"
	return ""


func _set_controls_card_visible(show_card: bool) -> void:
	if _controls_card_overlay == null:
		return
	if show_card:
		_refresh_controls_legend(false)
	_controls_card_overlay.visible = show_card


func _refresh_controls_legend(brighten: bool = false) -> void:
	if _controls_card_label != null:
		if GameState.input_mode == GameState.InputMode.GAMEPAD:
			_controls_card_label.text = (
				"Stick Sx  ·  Muovi\n"
				+ "A  ·  Salta\n"
				+ "X  ·  Zampa (tieni premuto: agguato e balzo)\n"
				+ "Y  ·  Miao\n"
				+ "L3  ·  Riposa a ciambella ovunque\n"
				+ "B / LB / RB  ·  Cambia Epoca (1956 / 2056)\n"
				+ "Start  ·  Menu di pausa"
			)
		else:
			_controls_card_label.text = (
				"WASD / Frecce  ·  Muovi\n"
				+ "Spazio  ·  Salta\n"
				+ "E / F / Invio  ·  Zampa (tieni: agguato · doppio tap: graffia)\n"
				+ "Shift  ·  Farsi le unghie su tappeti e mobili\n"
				+ "R / Ctrl  ·  Riposa a ciambella ovunque\n"
				+ "C / V  ·  Miao\n"
				+ "Tab / Q  ·  Cambia Epoca (1956 / 2056)\n"
				+ "P  ·  Osserva la casa\n"
				+ "M  ·  Attiva / Disattiva audio\n"
				+ "H  ·  Mostra / Chiudi questa scheda comandi\n"
				+ "Esc  ·  Menu di pausa"
			)
	if brighten and _controls_legend_label != null and not _onb_active_step.is_empty():
		_controls_legend_label.text = _format_onboarding_hint(_onb_active_step)


func _on_toggle_audio_pressed() -> void:
	AudioEngine.ensure_audio_started()
	var muted: bool = AudioEngine.toggle_mute()
	GameState.set_audio_muted(muted)
	var txt := "Audio: OFF" if muted else "Audio: ON"
	if _mute_btn != null:
		_mute_btn.text = txt
	if _title_mute_btn != null:
		_title_mute_btn.text = txt
	if _pause_audio_btn != null:
		_pause_audio_btn.text = txt


func _on_continue_pressed() -> void:
	AudioEngine.ensure_audio_started()
	var target_room: String = GameState.latest_room if GameState.ROOM_ORDER.has(GameState.latest_room) else "room1"
	_enter_game_from_title(target_room, false)


func _on_play_or_new_game_pressed() -> void:
	AudioEngine.ensure_audio_started()
	_enter_game_from_title("room1", true)


func _enter_game_from_title(target_room: String, is_new: bool) -> void:
	NetworkCoop.leave_game()
	_ending_overlay.visible = false
	_pause_overlay.visible = false
	_quick_rooms_panel.visible = false
	if _title_rooms_panel != null:
		_title_rooms_panel.visible = false

	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()

	var stay_in_live_room1: bool = (target_room == "room1" and GameState.get_room_id() == "room1")
	if stay_in_live_room1:
		# Dissolvenza fluida del titolo (0.45s), Sol si alza stiracchiandosi e la camera scivola in 1.1s
		if is_new:
			GameState.new_game(false)
		else:
			GameState.begin_play_in_current_room()
		title_play_requested.emit()
		_title_tween = create_tween()
		_title_tween.tween_property(_title_overlay, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_title_tween.tween_callback(func() -> void:
			_title_overlay.visible = false
			_title_overlay.modulate.a = 1.0
			_fade_in_hud()
		)
	else:
		# Dissolvenza titolo + cartello di capitolo verso la stanza scelta
		_title_tween = create_tween()
		_title_tween.tween_property(_title_overlay, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_title_tween.tween_callback(func() -> void:
			_title_overlay.visible = false
			_title_overlay.modulate.a = 1.0
			show_chapter_transition(target_room, func() -> void:
				if is_new:
					GameState.new_game(true)
				else:
					GameState.start_local_room(target_room)
				_fade_in_hud()
			)
		)


func _fade_in_hud() -> void:
	if _capture_native_mode:
		return
	_refresh_hud()
	_sync_era_badge_and_theme(true)
	_hud_bar.visible = true
	_hud_bar.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_hud_bar, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _transition_to_room(room_id: String) -> void:
	show_chapter_transition(room_id, func() -> void:
		GameState.start_local_room(room_id)
		_hud_bar.visible = true
		_hud_bar.modulate.a = 1.0
	)


func _open_pause_menu() -> void:
	if not _hud_bar.visible or _capture_native_mode:
		return
	_disarm_delete_button()
	GameState.pause_game()
	_quick_rooms_panel.visible = false
	_pause_overlay.visible = true
	for i in range(mini(_pause_room_buttons.size(), GameState.ROOM_ORDER.size())):
		var rid: String = GameState.ROOM_ORDER[i]
		_pause_room_buttons[i].disabled = not GameState.unlocked_rooms.has(rid)
	if _memory_counter_label != null:
		_memory_counter_label.text = "Ricordi: %d / %d" % [GameState.memories_found.size(), GameState.MEMORY_IDS.size()]
	_rebuild_pause_memory_list()
	if _pause_mischief_label != null:
		_pause_mischief_label.text = "Marachelle feline: %d oggetti smossi" % GameState.mischief_count
	if _pause_resume_btn != null:
		_pause_resume_btn.call_deferred("grab_focus")


func _rebuild_pause_memory_list() -> void:
	if _pause_memory_list_box == null:
		return
	for ch in _pause_memory_list_box.get_children():
		ch.queue_free()
	var room_labels := {
		"room1": "Salotto",
		"room2": "Studio",
		"room3": "Cucina",
		"room4": "Musica",
	}
	var room_hints := {
		"room1": "Tra il camino e i ripiani alti del Salotto.",
		"room2": "Nascosto tra i volumi dello Studio.",
		"room3": "Sulle mensole alte o vicino alla stufa.",
		"room4": "Attorno al pianoforte o alla credenza.",
	}
	for mid in GameState.MEMORY_IDS:
		var found: bool = GameState.memories_found.has(mid)
		var info: Dictionary = GameState.MEMORY_CATALOG.get(mid, {}) as Dictionary
		var rid: String = String(info.get("room", "room1"))
		var rname: String = String(room_labels.get(rid, rid))
		var year: String = String(info.get("year", ""))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_st := StyleBoxFlat.new()
		card_st.bg_color = Color(0.11, 0.09, 0.08, 0.90) if (found and year == "1956") else (Color(0.06, 0.09, 0.14, 0.90) if found else Color(0.06, 0.07, 0.09, 0.72))
		card_st.border_color = Color(0.76, 0.60, 0.36, 0.65) if (found and year == "1956") else (Color(0.46, 0.62, 0.80, 0.62) if found else Color(0.24, 0.28, 0.34, 0.42))
		card_st.set_border_width_all(1)
		card_st.set_corner_radius_all(6)
		card_st.set_content_margin_all(6)
		card.add_theme_stylebox_override(&"panel", card_st)
		card.tooltip_text = ("%s — %s" % [String(info.get("title", mid)), String(info.get("quote", ""))]) if found else String(room_hints.get(rid, "Esplora ogni ripiano."))

		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		card.add_child(row)

		var thumb := TextureRect.new()
		thumb.texture = ProcTextures.memory_postcard_tex(mid, found)
		thumb.custom_minimum_size = Vector2(64, 42)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(thumb)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override(&"separation", 1)
		row.add_child(text_col)

		var head := Label.new()
		head.text = "%s · %s" % [rname, year]
		head.add_theme_font_size_override(&"font_size", 10)
		head.add_theme_color_override(&"font_color", CN_ACCENT if found else CN_MUTED)
		text_col.add_child(head)

		var body := Label.new()
		body.text = String(info.get("title", mid)) if found else String(room_hints.get(rid, "Ricordo nascosto."))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override(&"font_size", 10)
		body.add_theme_color_override(&"font_color", CN_TEXT if found else CN_MUTED)
		if _editorial_font != null:
			body.add_theme_font_override(&"font", _editorial_font)
		text_col.add_child(body)

		_pause_memory_list_box.add_child(card)


func _close_pause_menu() -> void:
	_disarm_delete_button()
	_pause_overlay.visible = false
	GameState.resume_game()


func _on_restart_room_pressed() -> void:
	_disarm_delete_button()
	_pause_overlay.visible = false
	play_fade_transition(func() -> void:
		GameState.restart_current_room()
		_hud_bar.visible = true
		_hud_bar.modulate.a = 1.0
	)


func _on_return_to_title_pressed() -> void:
	_disarm_delete_button()
	_pause_overlay.visible = false
	_quick_rooms_panel.visible = false
	return_to_title_screen()


func _on_delete_save_pressed() -> void:
	if not _pause_delete_armed:
		_pause_delete_armed = true
		_pause_delete_timer = 3.5
		if _pause_delete_btn != null:
			_pause_delete_btn.text = "Sicuro? Tocca di nuovo"
			var st := _pause_delete_btn.get_theme_stylebox(&"normal") as StyleBoxFlat
			if st != null:
				st.bg_color = Color(0.36, 0.11, 0.10, 0.94)
				st.border_color = Color(0.95, 0.46, 0.36, 0.85)
		return
	_disarm_delete_button()
	_pause_overlay.visible = false
	_quick_rooms_panel.visible = false
	GameState.delete_save()
	return_to_title_screen()


func _disarm_delete_button() -> void:
	_pause_delete_armed = false
	_pause_delete_timer = 0.0
	if _pause_delete_btn != null:
		_pause_delete_btn.text = "Cancella salvataggio"
		_style_button(_pause_delete_btn, false, false)


func return_to_title_screen() -> void:
	set_observe_mode(false)
	_quick_rooms_panel.visible = false
	_pause_overlay.visible = false
	_ending_overlay.visible = false
	play_fade_transition(func() -> void:
		_hud_bar.visible = false
		GameState.return_to_title_diorama()
		_refresh_save_ui()
		_title_overlay.visible = true
		_title_overlay.modulate.a = 1.0
	)


func set_observe_mode(active: bool) -> void:
	if _capture_native_mode or _dailies_mode:
		return
	if _observe_mode == active:
		return
	_observe_mode = active
	_observe_idle_t = 0.0
	if active:
		_quick_rooms_panel.visible = false
		if _world_prompt_panel != null:
			_world_prompt_panel.visible = false
		var tw := create_tween()
		tw.tween_property(_hud_bar, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			if _observe_mode:
				_hud_bar.visible = false
		)
		_refresh_postcard_preview()
		if _observe_bar != null:
			_observe_bar.visible = true
			_observe_bar.modulate.a = 0.0
			_reveal_observe_exit_button()
	else:
		if _postcard_preview_root != null:
			_postcard_preview_root.visible = false
		if _hud_bar != null and GameState.is_playing and not _ending_overlay.visible:
			_hud_bar.visible = true
			var tw := create_tween()
			tw.tween_property(_hud_bar, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
		if _observe_bar != null:
			if _observe_btn_tween != null and _observe_btn_tween.is_valid():
				_observe_btn_tween.kill()
			_observe_bar.visible = false
			_observe_bar.modulate.a = 0.0
	observe_mode_changed.emit(_observe_mode)


func is_observe_mode_active() -> bool:
	return _observe_mode


func _reveal_observe_exit_button() -> void:
	if not _observe_mode or _observe_bar == null or _capturing_postcard:
		return
	_observe_idle_t = 0.0
	_observe_bar.visible = true
	if _observe_btn_tween != null and _observe_btn_tween.is_valid():
		_observe_btn_tween.kill()
	_observe_btn_tween = create_tween()
	_observe_btn_tween.tween_property(_observe_bar, "modulate:a", 0.94, 0.16).set_trans(Tween.TRANS_SINE)


func _on_toggle_postcard_frame() -> void:
	_postcard_frame_enabled = not _postcard_frame_enabled
	_refresh_postcard_preview()
	_reveal_observe_exit_button()


func _refresh_postcard_preview() -> void:
	if _observe_frame_btn != null:
		_observe_frame_btn.text = "Cornice: Cartolina" if _postcard_frame_enabled else "Cornice: Pura"
	if _postcard_preview_root == null:
		return
	_postcard_preview_root.visible = _observe_mode and _postcard_frame_enabled and not _capturing_postcard
	var is_future: bool = (GameState.active_cat == "nyx")
	var border_col := Color(0.95, 0.92, 0.85, 0.96) if not is_future else Color(0.11, 0.15, 0.22, 0.96)
	var rule_col := Color(0.76, 0.62, 0.40, 0.55) if not is_future else Color(0.56, 0.72, 0.90, 0.45)
	var text_col := Color(0.24, 0.18, 0.14, 0.94) if not is_future else Color(0.86, 0.91, 0.97, 0.94)
	if _postcard_preview_top != null:
		_postcard_preview_top.color = border_col
	if _postcard_preview_left != null:
		_postcard_preview_left.color = border_col
	if _postcard_preview_right != null:
		_postcard_preview_right.color = border_col
	if _postcard_preview_bottom != null:
		_postcard_preview_bottom.color = border_col
	if _postcard_preview_rule != null:
		_postcard_preview_rule.color = rule_col
	if _postcard_preview_caption != null:
		var year_str: String = "2056" if is_future else "1956"
		var room_t: String = GameState.get_room_title(GameState.get_room_id()).to_upper()
		_postcard_preview_caption.text = "NYX & SOL  ·  %s  ·  %s" % [year_str, room_t]
		_postcard_preview_caption.add_theme_color_override(&"font_color", text_col)


func _capture_postcard() -> void:
	if _capturing_postcard or not _observe_mode or _capture_native_mode:
		return
	_capturing_postcard = true
	var prev_whisper_vis: bool = _whisper_panel != null and _whisper_panel.visible
	if _observe_bar != null:
		_observe_bar.visible = false
	if _postcard_preview_root != null:
		_postcard_preview_root.visible = false
	if _whisper_panel != null:
		_whisper_panel.visible = false

	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var img: Image = null
	if vp != null and vp.get_texture() != null:
		img = vp.get_texture().get_image()

	_capturing_postcard = false
	if _observe_mode:
		_refresh_postcard_preview()
		_reveal_observe_exit_button()
	elif prev_whisper_vis and _whisper_panel != null:
		_whisper_panel.visible = true

	AudioEngine.play_shutter_click()
	AudioEngine.trigger_haptic(14, 0.14, 0.0)
	_play_shutter_flash()

	if img == null or img.is_empty():
		return
	var is_future: bool = (GameState.active_cat == "nyx")
	var year_str: String = "2056" if is_future else "1956"
	var rid: String = GameState.get_room_id()
	var room_title: String = GameState.get_room_title(rid)
	if _postcard_frame_enabled:
		_stamp_postcard_frame_on_image(img, is_future, year_str, room_title)

	var dt_dict: Dictionary = Time.get_datetime_dict_from_system()
	var stamp: String = "%04d%02d%02d_%02d%02d%02d" % [
		int(dt_dict.get("year", 2026)),
		int(dt_dict.get("month", 1)),
		int(dt_dict.get("day", 1)),
		int(dt_dict.get("hour", 0)),
		int(dt_dict.get("minute", 0)),
		int(dt_dict.get("second", 0)),
	]
	var filename: String = "nyx_sol_%s_%s_%s.png" % [rid, year_str, stamp]
	if OS.has_feature("web"):
		var png_bytes: PackedByteArray = img.save_png_to_buffer()
		if not png_bytes.is_empty():
			JavaScriptBridge.download_buffer(png_bytes, filename, "image/png")
			show_ambient_whisper("Cartolina scaricata: %s" % filename)
	else:
		var dir_abs: String = ProjectSettings.globalize_path("user://postcards")
		DirAccess.make_dir_recursive_absolute(dir_abs)
		var out_path: String = "user://postcards/" + filename
		var err: int = img.save_png(out_path)
		if err == OK:
			show_ambient_whisper("Cartolina salvata in user://postcards/%s" % filename)
		else:
			show_ambient_whisper("Impossibile salvare la cartolina")


func _play_shutter_flash() -> void:
	if _shutter_flash_rect == null:
		return
	if _shutter_flash_tween != null and _shutter_flash_tween.is_valid():
		_shutter_flash_tween.kill()
	_shutter_flash_rect.color = Color(1.0, 0.97, 0.90, 0.0)
	_shutter_flash_tween = create_tween()
	_shutter_flash_tween.tween_property(_shutter_flash_rect, "color:a", 0.22, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shutter_flash_tween.tween_property(_shutter_flash_rect, "color:a", 0.0, 0.23).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stamp_postcard_frame_on_image(img: Image, is_future: bool, year_str: String, room_title: String) -> void:
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 120 or h < 90:
		return
	var border_px: int = maxi(10, int(round(float(mini(w, h)) * 0.020)))
	var footer_px: int = maxi(36, int(round(float(h) * 0.068)))
	var bg_col := Color(0.95, 0.92, 0.85, 1.0) if not is_future else Color(0.11, 0.15, 0.22, 1.0)
	var rule_col := Color(0.76, 0.62, 0.40, 1.0) if not is_future else Color(0.56, 0.72, 0.90, 1.0)
	var txt_col := Color(0.24, 0.18, 0.14, 1.0) if not is_future else Color(0.86, 0.91, 0.97, 1.0)

	# Bordi sottili superiore, laterali e fascia inferiore cartolina
	img.fill_rect(Rect2i(0, 0, w, border_px), bg_col)
	img.fill_rect(Rect2i(0, 0, border_px, h), bg_col)
	img.fill_rect(Rect2i(w - border_px, 0, border_px, h), bg_col)
	img.fill_rect(Rect2i(0, h - footer_px, w, footer_px), bg_col)
	img.fill_rect(Rect2i(border_px, h - footer_px, w - border_px * 2, maxi(1, border_px / 8)), rule_col)

	# Didascalia pulita in font bitmap 5x7 centrata nella fascia inferiore
	var caption: String = ("NYX & SOL - %s - %s" % [year_str, room_title]).to_upper()
	var px_scale: int = clampi(int(round(float(footer_px) * 0.34 / 7.0)), 1, 4)
	var char_adv: int = 6 * px_scale
	var total_w: int = caption.length() * char_adv - px_scale
	var start_x: int = maxi(border_px + 6, (w - total_w) / 2)
	var start_y: int = h - footer_px + (footer_px - 7 * px_scale) / 2
	_draw_bitmap_caption(img, caption, start_x, start_y, px_scale, txt_col)


func _draw_bitmap_caption(img: Image, text: String, x0: int, y0: int, sc: int, col: Color) -> void:
	var glyphs := {
		"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
		"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
		"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
		"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
		"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
		"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
		"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E],
		"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
		"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
		"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
		"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
		"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
		"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
		"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
		"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
		"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
		"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
		"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
		"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
		"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
		"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
		"Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
		"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
		"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
		"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
		"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
		"6": [0x0E, 0x10, 0x1E, 0x11, 0x11, 0x11, 0x0E],
		"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x01, 0x0E],
		"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
		"-": [0x00, 0x00, 0x00, 0x0E, 0x00, 0x00, 0x00],
		"'": [0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00],
		" ": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
	}
	var cx: int = x0
	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	for i in range(text.length()):
		var ch: String = text.substr(i, 1)
		var rows: Array = glyphs.get(ch, glyphs[" "]) as Array
		for ry in range(7):
			var bits: int = int(rows[ry])
			for rx in range(5):
				if (bits & (1 << (4 - rx))) != 0:
					var px: int = cx + rx * sc
					var py: int = y0 + ry * sc
					if px >= 0 and py >= 0 and px + sc <= img_w and py + sc <= img_h:
						img.fill_rect(Rect2i(px, py, sc, sc), col)
		cx += 6 * sc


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


func _sync_era_badge_and_theme(force: bool) -> void:
	var live_future: bool = (GameState.active_cat == "nyx")
	var live_badge: String = GameState.get_room_badge()
	if force or live_badge != _last_synced_badge:
		_last_synced_badge = live_badge
		if _room_badge != null:
			_room_badge.text = live_badge
	if force or live_future != _last_synced_future:
		_last_synced_future = live_future
		_apply_hud_era_theme(live_future)
	if _observe_mode:
		_refresh_postcard_preview()


func _refresh_hud() -> void:
	_last_synced_badge = GameState.get_room_badge()
	if _room_badge != null:
		_room_badge.text = _last_synced_badge
	var cur_id := GameState.get_room_id()
	for i in range(mini(_quick_room_buttons.size(), GameState.ROOM_ORDER.size())):
		var rid: String = GameState.ROOM_ORDER[i]
		var qb: Button = _quick_room_buttons[i]
		var unlocked: bool = GameState.unlocked_rooms.has(rid)
		var completed: bool = GameState.is_room_completed(rid)
		var has_mem: bool = GameState.has_room_memory(rid)
		var marks: String = ""
		if completed:
			marks += "  ●"
		if has_mem:
			marks += " ★"
		var prefix: String = "› " if rid == cur_id else ""
		qb.text = "%s%d · %s%s" % [prefix, i + 1, GameState.get_room_title(rid), marks]
		qb.visible = true
		qb.disabled = not unlocked


func show_room_arrival(room_id: String) -> void:
	if _capture_native_mode or _dailies_mode or _arrival_panel == null:
		return
	var num: int = int(GameState.ROOM_NUMBERS.get(room_id, 1))
	_arrival_label.text = "Stanza %d · %s" % [num, GameState.get_room_title(room_id)]
	if _arrival_tween != null and _arrival_tween.is_valid():
		_arrival_tween.kill()
	_arrival_panel.visible = true
	_arrival_panel.modulate.a = 0.0
	_arrival_tween = create_tween()
	# Durata totale calibrata: 0.30 + 1.35 + 0.55 = 2.20s
	_arrival_tween.tween_property(_arrival_panel, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_SINE)
	_arrival_tween.tween_interval(1.35)
	_arrival_tween.tween_property(_arrival_panel, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	_arrival_tween.tween_callback(func() -> void:
		if _arrival_panel != null:
			_arrival_panel.visible = false
	)


func show_chapter_transition(room_id: String, on_mid: Callable) -> void:
	if _capture_native_mode or _dailies_mode or _chapter_overlay == null:
		on_mid.call()
		return
	if _chapter_tween != null and _chapter_tween.is_valid():
		_chapter_tween.kill()
	_chapter_title_label.text = "%s · %s" % [GameState.get_room_roman(room_id), GameState.get_room_title(room_id)]
	_chapter_sub_label.text = GameState.get_room_subtitle(room_id)
	_chapter_overlay.visible = true
	_chapter_overlay.modulate.a = 0.0
	_chapter_tween = create_tween()
	_chapter_tween.tween_property(_chapter_overlay, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_chapter_tween.tween_callback(on_mid)
	_chapter_tween.tween_interval(1.35)
	_chapter_tween.tween_property(_chapter_overlay, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_chapter_tween.tween_callback(func() -> void:
		if _chapter_overlay != null:
			_chapter_overlay.visible = false
	)


func play_fade_transition(on_mid: Callable) -> void:
	if _capture_native_mode:
		on_mid.call()
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_rect.color = Color(0.055, 0.058, 0.075, _fade_rect.color.a)
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_tween.tween_callback(on_mid)
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func begin_epilogue_moment() -> void:
	if _capture_native_mode:
		return
	_quick_rooms_panel.visible = false
	_pause_overlay.visible = false
	if _world_prompt_panel != null:
		_world_prompt_panel.visible = false
	if _hud_bar.visible:
		var tw := create_tween()
		tw.tween_property(_hud_bar, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			_hud_bar.visible = false
			_hud_bar.modulate.a = 1.0
		)


func show_ending_screen() -> void:
	if _capture_native_mode:
		return
	GameState.is_playing = false
	_hud_bar.visible = false
	_quick_rooms_panel.visible = false
	_pause_overlay.visible = false
	var found_count: int = GameState.memories_found.size()
	if _ending_memories_label != null:
		_ending_memories_label.text = "Ricordi ritrovati: %d / %d" % [found_count, GameState.MEMORY_IDS.size()]
	if _ending_mischief_label != null:
		_ending_mischief_label.text = "Marachelle feline: %d oggetti smossi" % GameState.mischief_count
	if _ending_extra_label != null:
		_ending_extra_label.visible = found_count >= GameState.MEMORY_IDS.size()
	if _ending_tween != null and _ending_tween.is_valid():
		_ending_tween.kill()
	_ending_overlay.visible = true
	_ending_overlay.modulate.a = 0.0
	_ending_tween = create_tween()
	_ending_tween.tween_property(_ending_overlay, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _ending_explore_btn != null:
		_ending_explore_btn.call_deferred("grab_focus")


func _on_epilogue_explore_pressed() -> void:
	GameState.unlock_all_rooms()
	GameState.save_progress(false)
	if _ending_tween != null and _ending_tween.is_valid():
		_ending_tween.kill()
	_ending_tween = create_tween()
	_ending_tween.tween_property(_ending_overlay, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_ending_tween.tween_callback(func() -> void:
		_ending_overlay.visible = false
		_ending_overlay.modulate.a = 1.0
		_refresh_hud()
		_fade_in_hud()
		_quick_rooms_panel.visible = true
		epilogue_explore_requested.emit()
	)


func _on_epilogue_title_pressed() -> void:
	epilogue_title_requested.emit()
	return_to_title_screen()


func clear_ambient_whisper() -> void:
	if _whisper_tween != null and _whisper_tween.is_valid():
		_whisper_tween.kill()
		_whisper_tween = null
	if _whisper_label != null:
		_whisper_label.text = ""
	if _whisper_panel != null:
		_whisper_panel.modulate.a = 0.0
		_whisper_panel.visible = false


func fade_out_ambient_whisper(duration: float = 0.25) -> void:
	if _whisper_tween != null and _whisper_tween.is_valid():
		_whisper_tween.kill()
		_whisper_tween = null
	if _whisper_panel == null or not _whisper_panel.visible:
		if _whisper_label != null:
			_whisper_label.text = ""
		return
	_whisper_tween = create_tween()
	_whisper_tween.tween_property(_whisper_panel, "modulate:a", 0.0, maxf(0.08, duration)).set_ease(Tween.EASE_OUT)
	_whisper_tween.tween_callback(func() -> void:
		if _whisper_label != null:
			_whisper_label.text = ""
		if _whisper_panel != null:
			_whisper_panel.visible = false
	)



func show_ambient_whisper(text: String) -> void:
	if _whisper_label == null or _whisper_panel == null or _capture_native_mode or _dailies_mode:
		return
	if _whisper_tween != null and _whisper_tween.is_valid():
		_whisper_tween.kill()
	var vp_w := get_viewport().get_visible_rect().size.x
	var max_w := clampf(vp_w - 120.0, 260.0, 680.0)
	if text.length() > 58 or vp_w < 780.0:
		_whisper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_whisper_label.custom_minimum_size = Vector2(minf(max_w, 640.0), 0.0)
	else:
		_whisper_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_whisper_label.custom_minimum_size = Vector2.ZERO
	_whisper_label.text = text
	_whisper_panel.visible = true
	_whisper_panel.modulate.a = 0.0
	_whisper_tween = create_tween()
	_whisper_tween.tween_property(_whisper_panel, "modulate:a", 1.0, 0.30)
	_whisper_tween.tween_interval(3.6)
	_whisper_tween.tween_property(_whisper_panel, "modulate:a", 0.0, 0.60)
	_whisper_tween.tween_callback(func() -> void:
		if _whisper_panel != null:
			_whisper_panel.visible = false
	)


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
	if (
		_capture_native_mode
		or _dailies_mode
		or GameState.is_workbench_mode()
		or GameState.is_verify_playthrough_mode()
		or not should_show
		or not GameState.is_playing
		or GameState.is_paused
		or label_text.is_empty()
	):
		_world_prompt_panel.visible = false
		return
	var vp := get_viewport().get_visible_rect().size
	if screen_pos.x < 12.0 or screen_pos.x > vp.x - 12.0 or screen_pos.y < 12.0 or screen_pos.y > vp.y - 12.0:
		_world_prompt_panel.visible = false
		return
	_world_prompt_panel.visible = true
	var display_label: String = label_text
	if can_act:
		match GameState.input_mode:
			GameState.InputMode.KEYBOARD:
				display_label = "[E] %s" % label_text
			GameState.InputMode.GAMEPAD:
				display_label = "[X] %s" % label_text
			GameState.InputMode.TOUCH:
				display_label = "Zampa · %s" % label_text
	_world_prompt_label.text = display_label
	if _world_prompt_icon != null:
		_world_prompt_icon.visible = can_act and GameState.input_mode == GameState.InputMode.TOUCH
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
	_world_prompt_panel.reset_size()
	var sz := _world_prompt_panel.get_combined_minimum_size()
	var px := clampf(screen_pos.x - sz.x * 0.5, 24.0, maxf(24.0, vp.x - sz.x - 24.0))
	var py := clampf(screen_pos.y - sz.y - 18.0, 74.0, maxf(74.0, vp.y - sz.y - 96.0))
	_world_prompt_panel.position = Vector2(px, py)


class _PawGlyph extends Control:
	var tint: Color = Color(0.98, 0.80, 0.44)

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0.0, 2.6), 3.6, tint)
		draw_circle(c + Vector2(-4.4, -2.0), 1.8, tint)
		draw_circle(c + Vector2(0.0, -4.0), 2.0, tint)
		draw_circle(c + Vector2(4.4, -2.0), 1.8, tint)
