extends Node

## Stato globale di Nyx & Sol (Autoload: GameState)
## Centralizza stanza attiva, modalità di gioco, epoca 1956/2056, flag fisici delle 4 stanze
## e salvataggio persistente tollerante agli errori su user://save_nyx_sol.json.

enum RunMode { LOCAL, COOP_HOST, COOP_GUEST }
enum InputMode { KEYBOARD, GAMEPAD, TOUCH }

const ROOM_ORDER: Array[String] = ["room1", "room2", "room3", "room4"]

const ROOM_TITLES: Dictionary = {
	"room1": "Il Salotto",
	"room2": "Lo Studio",
	"room3": "La Cucina",
	"room4": "La Sala da Musica",
}

const ROOM_NUMBERS: Dictionary = {
	"room1": 1,
	"room2": 2,
	"room3": 3,
	"room4": 4,
}

const MEMORY_IDS: Array[String] = ["memory_room1", "memory_room2", "memory_room3", "memory_room4"]
const SAVE_PATH: String = "user://save_nyx_sol.json"
const LEGACY_SAVE_PATH: String = "user://save.json"

signal room_changed(room_id: String)
signal state_updated(state: Dictionary)
signal era_changed(active_cat: String)
signal interaction_applied(cat_id: String, target_id: String)
signal meow_emitted(cat_id: String, pos: Vector3)
signal room_completed(room_id: String)
signal game_finished()
signal memory_collected(memory_id: String, phrase: String)
signal save_updated()
signal input_mode_changed(mode: int)

var run_mode: RunMode = RunMode.LOCAL
var input_mode: InputMode = InputMode.KEYBOARD
var is_playing: bool = false
var active_cat: String = "sol" # "sol" (1956) o "nyx" (2056)
var timeline_blend: float = 0.0 # 0.0 = 1956, 1.0 = 2056
var target_blend: float = 0.0

var room_state: Dictionary = {}
var is_paused: bool = false
var has_save_data: bool = false
var latest_room: String = "room1"
var unlocked_rooms: Array[String] = ["room1"]
var completed_rooms: Array[String] = []
var memories_found: Array[String] = []
var audio_muted: bool = false
var music_volume: float = 0.72
var sfx_volume: float = 0.85
var reduce_camera_motion: bool = false


func _ready() -> void:
	room_state = create_initial_room_state("room1")
	if OS.has_feature("android") or OS.has_feature("ios") or (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		input_mode = InputMode.TOUCH
	else:
		input_mode = InputMode.KEYBOARD
	load_save()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			set_input_mode(InputMode.TOUCH)
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			set_input_mode(InputMode.KEYBOARD)
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			set_input_mode(InputMode.GAMEPAD)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) > 0.38:
			set_input_mode(InputMode.GAMEPAD)


func set_input_mode(mode: InputMode) -> void:
	if input_mode == mode:
		return
	input_mode = mode
	input_mode_changed.emit(int(mode))


func create_initial_room_state(room_id: String = "room1") -> Dictionary:
	return {
		"room_id": room_id,
		# Stanza 1 · Il Salotto
		"water_spilled": false,
		"chest_rope_cut": false,
		"wooden_box_dropped": false,
		"has_chest_key": false,
		"chest_opened": false,
		"has_door_key": false,
		# Stanza 2 · Lo Studio
		"ladder_stop": "center", # "center" -> "right" quando la fune viene recisa
		"rope_cut": false,
		"notebook_read": false,
		"red_book_dropped": false,
		"counterweight_freed": false,
		# Stanza 3 · La Cucina
		"kitchen_seeds_dropped": false,
		"kitchen_crank_pulled": false,
		"kitchen_latch_opened": false,
		"kitchen_jar1_dropped": false,
		"kitchen_jar2_dropped": false,
		"has_kitchen_key": false,
		# Stanza 4 · La Sala da Musica
		"music_curtain_dropped": false,
		"music_metronome_wedged": false,
		"has_music_key": false,
		# Finale comune
		"door_unlocked": false,
	}


static func is_dailies_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--capture-dailies-video")
		or OS.get_cmdline_user_args().has("--capture-dailies-video")
	)


func get_room_id() -> String:
	return String(room_state.get("room_id", "room1"))


func get_room_title(room_id: String = "") -> String:
	var rid := room_id if not room_id.is_empty() else get_room_id()
	return String(ROOM_TITLES.get(rid, "Il Salotto"))


func get_room_badge() -> String:
	var rid := get_room_id()
	var num: int = int(ROOM_NUMBERS.get(rid, 1))
	var year := "1956" if active_cat == "sol" else "2056"
	return "Stanza %d · %s" % [num, year]


func has_meaningful_progress() -> bool:
	if not has_save_data:
		return false
	return latest_room != "room1" or unlocked_rooms.size() > 1 or not completed_rooms.is_empty() or not memories_found.is_empty()


func is_room_completed(room_id: String) -> bool:
	return completed_rooms.has(room_id)


func has_room_memory(room_id: String) -> bool:
	return memories_found.has("memory_%s" % room_id)


func begin_play_in_current_room() -> void:
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	var rid := get_room_id()
	room_state = create_initial_room_state(rid)
	latest_room = rid
	mark_room_unlocked(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)
	save_progress()


func start_local_room(room_id: String = "room1") -> void:
	var rid := room_id if ROOM_ORDER.has(room_id) else "room1"
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	room_state = create_initial_room_state(rid)
	latest_room = rid
	mark_room_unlocked(rid)
	room_changed.emit(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)
	save_progress()


func reset_local_game() -> void:
	start_local_room("room1")


func new_game(reload_room: bool = true) -> void:
	unlocked_rooms = ["room1"]
	completed_rooms.clear()
	latest_room = "room1"
	memories_found.clear()
	room_state = create_initial_room_state("room1")
	has_save_data = true
	save_progress()
	if reload_room:
		start_local_room("room1")
	else:
		begin_play_in_current_room()


func restart_current_room() -> void:
	# Reset pulito della sola stanza corrente senza toccare i progressi delle altre stanze
	var rid := get_room_id()
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	room_state = create_initial_room_state(rid)
	room_changed.emit(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)


func collect_memory(memory_id: String) -> bool:
	if memories_found.has(memory_id):
		return false
	memories_found.append(memory_id)
	var phrases: Dictionary = {
		"memory_room1": "La foto era caduta qui, come se qualcuno l'avesse cercata.",
		"memory_room2": "La data segnava il giorno in cui tutto cambiò.",
		"memory_room3": "Una tazza sbeccata, ancora testarda a restare.",
		"memory_room4": "Sul pentagramma restava il nome di chi non smise mai.",
	}
	memory_collected.emit(memory_id, String(phrases.get(memory_id, "Qualcosa di vecchio restava ancora vivo.")))
	save_progress()
	return true


func pause_game() -> void:
	is_paused = true


func resume_game() -> void:
	is_paused = false
	is_playing = true


func start_coop_room(mode: RunMode, room_id: String = "room1") -> void:
	run_mode = mode
	is_playing = true
	is_paused = false
	active_cat = "sol" if mode == RunMode.COOP_HOST else "nyx"
	target_blend = 0.0 if active_cat == "sol" else 1.0
	timeline_blend = target_blend
	room_state = create_initial_room_state(room_id)
	room_changed.emit(room_id)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)


func return_to_menu() -> void:
	is_playing = false
	is_paused = false


func return_to_title_diorama() -> void:
	is_playing = false
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	room_state = create_initial_room_state("room1")
	room_changed.emit("room1")
	era_changed.emit(active_cat)
	state_updated.emit(room_state)


func toggle_local_era() -> void:
	if run_mode != RunMode.LOCAL or not is_playing:
		return
	active_cat = "nyx" if active_cat == "sol" else "sol"
	target_blend = 1.0 if active_cat == "nyx" else 0.0
	era_changed.emit(active_cat)


func load_remote_state(new_state: Dictionary) -> void:
	var old_room := get_room_id()
	room_state = new_state.duplicate(true)
	var new_room := get_room_id()
	if new_room != old_room:
		room_changed.emit(new_room)
	state_updated.emit(room_state)


func advance_to_next_room() -> void:
	var cur_id := get_room_id()
	mark_room_completed(cur_id)
	var idx := ROOM_ORDER.find(cur_id)
	if idx >= 0 and idx + 1 < ROOM_ORDER.size():
		var next_id := ROOM_ORDER[idx + 1]
		room_state = create_initial_room_state(next_id)
		mark_room_unlocked(next_id)
		if run_mode == RunMode.LOCAL:
			active_cat = "sol"
			target_blend = 0.0
			timeline_blend = 0.0
			era_changed.emit(active_cat)
		room_changed.emit(next_id)
		state_updated.emit(room_state)
		latest_room = next_id
		save_progress()
	else:
		unlock_all_rooms()
		latest_room = "room4"
		save_progress()
		game_finished.emit()


func mark_room_unlocked(room_id: String) -> void:
	if ROOM_ORDER.has(room_id) and not unlocked_rooms.has(room_id):
		unlocked_rooms.append(room_id)


func mark_room_completed(room_id: String) -> void:
	if ROOM_ORDER.has(room_id) and not completed_rooms.has(room_id):
		completed_rooms.append(room_id)


func unlock_all_rooms() -> void:
	for rid in ROOM_ORDER:
		mark_room_unlocked(rid)


func set_audio_muted(muted: bool) -> void:
	audio_muted = muted
	save_progress(false)


func set_reduce_camera_motion(enabled: bool) -> void:
	reduce_camera_motion = enabled
	save_progress(false)


func delete_save() -> void:
	unlocked_rooms = ["room1"]
	completed_rooms.clear()
	memories_found.clear()
	latest_room = "room1"
	has_save_data = false
	room_state = create_initial_room_state("room1")
	var dir := DirAccess.open("user://")
	if dir != null:
		if dir.file_exists("save_nyx_sol.json"):
			dir.remove("save_nyx_sol.json")
		if dir.file_exists("save.json"):
			dir.remove("save.json")
	# Conserva solo preferenze utente (audio / camera) senza segnare progressi di gioco
	if audio_muted or reduce_camera_motion:
		save_progress(false)
	save_updated.emit()


func load_save() -> bool:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode():
		has_save_data = false
		return false
	var path_to_read: String = ""
	if FileAccess.file_exists(SAVE_PATH):
		path_to_read = SAVE_PATH
	elif FileAccess.file_exists(LEGACY_SAVE_PATH):
		path_to_read = LEGACY_SAVE_PATH
	else:
		has_save_data = false
		return false

	var file := FileAccess.open(path_to_read, FileAccess.READ)
	if file == null:
		has_save_data = false
		return false
	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.strip_edges().is_empty():
		has_save_data = false
		return false

	var json := JSON.new()
	var err: Error = json.parse(raw_text)
	if err != OK:
		has_save_data = false
		return false
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		has_save_data = false
		return false
	var data: Dictionary = parsed

	latest_room = String(data.get("latest_room", "room1"))
	if not ROOM_ORDER.has(latest_room):
		latest_room = "room1"

	unlocked_rooms.clear()
	var loaded_rooms: Variant = data.get("unlocked_rooms", ["room1"])
	if loaded_rooms is Array:
		for rid in loaded_rooms:
			var rid_text := String(rid)
			if ROOM_ORDER.has(rid_text) and not unlocked_rooms.has(rid_text):
				unlocked_rooms.append(rid_text)
	if unlocked_rooms.is_empty():
		unlocked_rooms = ["room1"]

	completed_rooms.clear()
	var loaded_completed: Variant = data.get("completed_rooms", [])
	if loaded_completed is Array:
		for cid in loaded_completed:
			var cid_text := String(cid)
			if ROOM_ORDER.has(cid_text) and not completed_rooms.has(cid_text):
				completed_rooms.append(cid_text)

	memories_found.clear()
	var loaded_memories: Variant = data.get("memories_found", [])
	if loaded_memories is Array:
		for mid in loaded_memories:
			var mid_text := String(mid)
			if MEMORY_IDS.has(mid_text) and not memories_found.has(mid_text):
				memories_found.append(mid_text)

	audio_muted = bool(data.get("audio_muted", false))
	music_volume = clampf(float(data.get("music_volume", 0.72)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.85)), 0.0, 1.0)
	reduce_camera_motion = bool(data.get("reduce_camera_motion", false))
	var has_prog_flag: bool = bool(data.get("has_progress", true))
	has_save_data = has_prog_flag and (latest_room != "room1" or unlocked_rooms.size() > 1 or not completed_rooms.is_empty() or not memories_found.is_empty())
	return true


func save_progress(update_latest: bool = true) -> void:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode():
		return
	if update_latest:
		var cur_id := get_room_id()
		if ROOM_ORDER.has(cur_id):
			latest_room = cur_id
			mark_room_unlocked(latest_room)
		has_save_data = latest_room != "room1" or unlocked_rooms.size() > 1 or not completed_rooms.is_empty() or not memories_found.is_empty()
	var data := {
		"version": 2,
		"has_progress": has_save_data,
		"latest_room": latest_room,
		"unlocked_rooms": unlocked_rooms,
		"completed_rooms": completed_rooms,
		"memories_found": memories_found,
		"audio_muted": audio_muted,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"reduce_camera_motion": reduce_camera_motion,
	}
	# Tollerante a IndexedDB bloccato (navigazione in incognito Web) o filesystem sola lettura
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
	save_updated.emit()


func apply_interaction(cat_id: String, target_id: String) -> bool:
	var changed := false
	match target_id:
		# --- STANZA 1: IL SALOTTO ---
		"water_pitcher":
			if cat_id == "sol" and not room_state["water_spilled"]:
				room_state["water_spilled"] = true
				changed = true
		"chest_rope":
			if cat_id == "sol" and not room_state["chest_rope_cut"]:
				room_state["chest_rope_cut"] = true
				changed = true
		"wooden_box":
			if cat_id == "nyx" and room_state["water_spilled"] and not room_state["wooden_box_dropped"]:
				room_state["wooden_box_dropped"] = true
				changed = true
		"brass_key_pickup":
			if cat_id == "nyx" and room_state["wooden_box_dropped"] and not room_state["has_chest_key"] and not room_state["chest_opened"]:
				room_state["has_chest_key"] = true
				changed = true
		"chest_unlock":
			if cat_id == "nyx" and room_state["chest_rope_cut"] and room_state["has_chest_key"] and not room_state["chest_opened"]:
				room_state["has_chest_key"] = false
				room_state["chest_opened"] = true
				changed = true
		"door_key_pickup":
			if cat_id == "nyx" and room_state["chest_opened"] and not room_state["has_door_key"] and not room_state["door_unlocked"]:
				room_state["has_door_key"] = true
				changed = true
		"parlor_door_unlock":
			if cat_id == "nyx" and room_state["has_door_key"] and not room_state["door_unlocked"]:
				room_state["has_door_key"] = false
				room_state["door_unlocked"] = true
				changed = true

		# --- STANZA 2: LO STUDIO ---
		"study_rope":
			if cat_id == "sol" and not room_state["rope_cut"]:
				room_state["rope_cut"] = true
				room_state["ladder_stop"] = "right"
				changed = true
		"study_notebook":
			if cat_id == "nyx" and not room_state["notebook_read"]:
				room_state["notebook_read"] = true
				changed = true
		"study_red_book":
			if cat_id == "sol" and not room_state["red_book_dropped"]:
				room_state["red_book_dropped"] = true
				changed = true
		"study_counterweight":
			if cat_id == "nyx" and room_state["red_book_dropped"] and not room_state["counterweight_freed"]:
				room_state["counterweight_freed"] = true
				room_state["door_unlocked"] = true
				changed = true

		# --- STANZA 3: LA CUCINA ---
		"kitchen_seeds_jar":
			if cat_id == "sol" and not bool(room_state.get("kitchen_seeds_dropped", false)):
				room_state["kitchen_seeds_dropped"] = true
				changed = true
		"kitchen_pantry_crank":
			if cat_id == "nyx" and bool(room_state.get("kitchen_seeds_dropped", false)) and not bool(room_state.get("kitchen_crank_pulled", false)):
				room_state["kitchen_crank_pulled"] = true
				room_state["door_unlocked"] = true
				changed = true
		"kitchen_latch":
			if cat_id == "sol" and not room_state["kitchen_latch_opened"]:
				room_state["kitchen_latch_opened"] = true
				changed = true
		"kitchen_jar_1":
			if cat_id == "sol" and not room_state["kitchen_jar1_dropped"]:
				room_state["kitchen_jar1_dropped"] = true
				changed = true
		"kitchen_jar_2":
			if cat_id == "sol" and not room_state["kitchen_jar2_dropped"]:
				room_state["kitchen_jar2_dropped"] = true
				changed = true
		"kitchen_key_pickup":
			if cat_id == "nyx" and room_state["kitchen_latch_opened"] and not room_state["has_kitchen_key"] and not room_state["door_unlocked"]:
				room_state["has_kitchen_key"] = true
				changed = true
		"kitchen_window_unlock":
			if cat_id == "nyx" and room_state["has_kitchen_key"] and not room_state["door_unlocked"]:
				room_state["has_kitchen_key"] = false
				room_state["door_unlocked"] = true
				changed = true

		# --- STANZA 4: LA SALA DA MUSICA ---
		"music_tassel":
			if cat_id == "sol" and not room_state["music_curtain_dropped"]:
				room_state["music_curtain_dropped"] = true
				changed = true
		"music_metronome":
			if cat_id == "sol" and not room_state["music_metronome_wedged"]:
				room_state["music_metronome_wedged"] = true
				changed = true
		"music_key_pickup":
			if cat_id == "nyx" and room_state["music_metronome_wedged"] and not room_state["has_music_key"] and not room_state["door_unlocked"]:
				room_state["has_music_key"] = true
				changed = true
		"music_door_unlock":
			if cat_id == "nyx" and room_state["has_music_key"] and not room_state["door_unlocked"]:
				room_state["has_music_key"] = false
				room_state["door_unlocked"] = true
				changed = true

	if changed:
		interaction_applied.emit(cat_id, target_id)
		state_updated.emit(room_state)
	return changed
