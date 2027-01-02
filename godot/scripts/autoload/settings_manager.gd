extends Node

## Gestore Impostazioni Release-Ready (Autoload: SettingsManager).
## File dedicato user://settings_nyx_sol.json separato dal salvataggio di progresso.
## Gestisce Video (Desktop), Audio (4 bus), Remap InputMap e Accessibilita/Lingua.

const SETTINGS_PATH: String = "user://settings_nyx_sol.json"

const REMAPPABLE_ACTIONS: Array[String] = [
	"move_up",
	"move_down",
	"move_left",
	"move_right",
	"cat_agility",
	"cat_paw",
	"cat_meow",
	"era_switch",
	"pause",
]

const DEFAULT_KEYS: Dictionary = {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"cat_agility": KEY_SPACE,
	"cat_paw": KEY_E,
	"cat_meow": KEY_Q,
	"era_switch": KEY_TAB,
	"pause": KEY_ESCAPE,
}

const ARROW_SECONDARIES: Dictionary = {
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
}

signal settings_changed()
signal language_changed(lang: String)
signal bindings_changed()
signal input_device_changed(device_type: int)

# Video
var window_mode: int = 2 # 0=Fullscreen, 1=Borderless, 2=Windowed
var max_fps: int = 60 # 30, 60, 120, 0=unlimited
var vsync_enabled: bool = true
var graphics_quality: int = 2 # 0=Low, 1=Medium, 2=High, 3=Ultra
var film_grain_enabled: bool = true

# Audio
var master_volume: float = 1.0
var music_volume: float = 0.72
var ambience_volume: float = 0.85
var sfx_volume: float = 0.85

# Comandi tastiera personalizzati (action -> int keycode)
var key_bindings: Dictionary = {}

# Accessibilita & Lingua
var language: String = "it"
var reduce_camera_motion: bool = false
var highlight_key_objects: bool = true
var haptics_enabled: bool = true
var subtitle_size: int = 0 # 0=Normale, 1=Grande

var _cli_suppressed: bool = false
var _last_device: int = -1


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	var uargs: PackedStringArray = OS.get_cmdline_user_args()
	_cli_suppressed = (
		args.has("--capture-native-screenshots")
		or uargs.has("--capture-native-screenshots")
		or args.has("--capture-dailies-video")
		or uargs.has("--capture-dailies-video")
		or args.has("--capture-workbench")
		or uargs.has("--capture-workbench")
		or args.has("--verify-playthrough")
		or uargs.has("--verify-playthrough")
		or args.has("--capture-steam-kit")
		or uargs.has("--capture-steam-kit")
	)
	_init_default_bindings()
	if not _cli_suppressed:
		load_settings()
	Loc.set_language(language)
	_sync_to_game_state()
	if not _cli_suppressed:
		apply_all_settings()


func _input(event: InputEvent) -> void:
	var dev: int = int(InputPromptGlyphs.detect_from_event(event))
	if dev != _last_device:
		_last_device = dev
		input_device_changed.emit(dev)


func _init_default_bindings() -> void:
	key_bindings.clear()
	for act in REMAPPABLE_ACTIONS:
		key_bindings[act] = int(DEFAULT_KEYS.get(act, KEY_NONE))


func is_desktop_platform() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("android") and not OS.has_feature("ios")


func apply_all_settings() -> void:
	if is_desktop_platform() and DisplayServer.get_name() != "headless":
		apply_video_display()
	apply_audio_settings()
	apply_input_bindings()
	_sync_to_game_state()
	settings_changed.emit()


func apply_video_display() -> void:
	if not is_desktop_platform() or DisplayServer.get_name() == "headless":
		return
	match window_mode:
		0:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var screen_size: Vector2i = DisplayServer.screen_get_size()
			DisplayServer.window_set_size(screen_size)
			DisplayServer.window_set_position(Vector2i.ZERO)
		_:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	Engine.max_fps = max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)


func apply_audio_settings() -> void:
	var ae: Node = get_node_or_null("/root/AudioEngine")
	if ae != null and ae.has_method("apply_settings_volumes"):
		ae.call("apply_settings_volumes", master_volume, music_volume, ambience_volume, sfx_volume)


func apply_input_bindings() -> void:
	for act in REMAPPABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		var code_i: int = int(key_bindings.get(act, DEFAULT_KEYS.get(act, KEY_NONE)))
		if code_i <= 0:
			continue
		# Preserva gli eventi gamepad/touch e sostituisce solo il primo tasto tastiera
		var existing: Array[InputEvent] = InputMap.action_get_events(act)
		var kept_non_key: Array[InputEvent] = []
		for ev in existing:
			if not (ev is InputEventKey):
				kept_non_key.append(ev)
		InputMap.action_erase_events(act)
		var new_key := InputEventKey.new()
		new_key.physical_keycode = code_i as Key
		new_key.keycode = code_i as Key
		InputMap.action_add_event(act, new_key)
		if ARROW_SECONDARIES.has(act):
			var arrow_code: int = int(ARROW_SECONDARIES[act])
			if arrow_code != code_i:
				var arrow_ev := InputEventKey.new()
				arrow_ev.physical_keycode = arrow_code as Key
				arrow_ev.keycode = arrow_code as Key
				InputMap.action_add_event(act, arrow_ev)
		for kev in kept_non_key:
			InputMap.action_add_event(act, kev)
	bindings_changed.emit()


func set_key_binding(action: String, keycode: Key) -> void:
	if not REMAPPABLE_ACTIONS.has(action):
		return
	key_bindings[action] = int(keycode)
	apply_input_bindings()
	save_settings()


func reset_default_bindings() -> void:
	_init_default_bindings()
	apply_input_bindings()
	save_settings()


func set_language(lang: String) -> void:
	var norm: String = "en" if lang == "en" else "it"
	if language == norm:
		return
	language = norm
	Loc.set_language(norm)
	save_settings()
	language_changed.emit(norm)
	settings_changed.emit()


func set_graphics_quality(q: int) -> void:
	graphics_quality = clampi(q, 0, 3)
	save_settings()
	settings_changed.emit()


func set_window_mode(m: int) -> void:
	window_mode = clampi(m, 0, 2)
	apply_video_display()
	save_settings()
	settings_changed.emit()


func set_max_fps(fps: int) -> void:
	max_fps = fps
	apply_video_display()
	save_settings()
	settings_changed.emit()


func set_vsync(enabled: bool) -> void:
	vsync_enabled = enabled
	apply_video_display()
	save_settings()
	settings_changed.emit()


func set_film_grain_enabled(enabled: bool) -> void:
	film_grain_enabled = enabled
	_sync_to_game_state()
	save_settings()
	settings_changed.emit()


func set_audio_volumes(p_master: float, p_music: float, p_amb: float, p_sfx: float) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	music_volume = clampf(p_music, 0.0, 1.0)
	ambience_volume = clampf(p_amb, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	apply_audio_settings()
	_sync_to_game_state()
	save_settings()


func set_reduce_camera_motion(enabled: bool) -> void:
	reduce_camera_motion = enabled
	_sync_to_game_state()
	save_settings()
	settings_changed.emit()


func set_highlight_key_objects(enabled: bool) -> void:
	highlight_key_objects = enabled
	save_settings()
	settings_changed.emit()


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	_sync_to_game_state()
	save_settings()
	settings_changed.emit()


func set_subtitle_size(sz: int) -> void:
	subtitle_size = clampi(sz, 0, 1)
	save_settings()
	settings_changed.emit()


func _sync_to_game_state() -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.set("film_grain_enabled", film_grain_enabled)
	gs.set("reduce_camera_motion", reduce_camera_motion)
	gs.set("haptics_enabled", haptics_enabled)
	gs.set("music_volume", music_volume)
	gs.set("sfx_volume", sfx_volume)


func save_settings() -> void:
	if _cli_suppressed:
		return
	var data: Dictionary = {
		"version": 1,
		"window_mode": window_mode,
		"max_fps": max_fps,
		"vsync_enabled": vsync_enabled,
		"graphics_quality": graphics_quality,
		"film_grain_enabled": film_grain_enabled,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"ambience_volume": ambience_volume,
		"sfx_volume": sfx_volume,
		"key_bindings": key_bindings,
		"language": language,
		"reduce_camera_motion": reduce_camera_motion,
		"highlight_key_objects": highlight_key_objects,
		"haptics_enabled": haptics_enabled,
		"subtitle_size": subtitle_size,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_settings() -> bool:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return false
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return false
	var raw: String = f.get_as_text()
	f.close()
	if raw.strip_edges().is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d := parsed as Dictionary
	window_mode = clampi(int(d.get("window_mode", 2)), 0, 2)
	max_fps = int(d.get("max_fps", 60))
	vsync_enabled = bool(d.get("vsync_enabled", true))
	graphics_quality = clampi(int(d.get("graphics_quality", 2)), 0, 3)
	film_grain_enabled = bool(d.get("film_grain_enabled", true))
	master_volume = clampf(float(d.get("master_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(d.get("music_volume", 0.72)), 0.0, 1.0)
	ambience_volume = clampf(float(d.get("ambience_volume", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
	language = "en" if String(d.get("language", "it")) == "en" else "it"
	reduce_camera_motion = bool(d.get("reduce_camera_motion", false))
	highlight_key_objects = bool(d.get("highlight_key_objects", true))
	haptics_enabled = bool(d.get("haptics_enabled", true))
	subtitle_size = clampi(int(d.get("subtitle_size", 0)), 0, 1)
	var loaded_keys: Variant = d.get("key_bindings", {})
	if loaded_keys is Dictionary:
		for act in REMAPPABLE_ACTIONS:
			if (loaded_keys as Dictionary).has(act):
				var kc: int = int((loaded_keys as Dictionary)[act])
				if kc > 0:
					key_bindings[act] = kc
	return true
