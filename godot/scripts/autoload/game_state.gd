extends Node

## Stato globale di Nyx & Sol (Autoload: GameState)
## Centralizza stanza attiva, modalità di gioco, epoca 1956/2056 e tutti i flag fisici delle 4 stanze.

enum RunMode { LOCAL, COOP_HOST, COOP_GUEST }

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

signal room_changed(room_id: String)
signal state_updated(state: Dictionary)
signal era_changed(active_cat: String)
signal interaction_applied(cat_id: String, target_id: String)
signal meow_emitted(cat_id: String, pos: Vector3)
signal room_completed(room_id: String)
signal game_finished()
signal memory_collected(memory_id: String, phrase: String)

var run_mode: RunMode = RunMode.LOCAL
var is_playing: bool = false
var active_cat: String = "sol" # "sol" (1956) o "nyx" (2056)
var timeline_blend: float = 0.0 # 0.0 = 1956, 1.0 = 2056
var target_blend: float = 0.0

var room_state: Dictionary = {}
var is_paused: bool = false
var has_save_data: bool = false
var latest_room: String = "room1"
var unlocked_rooms: Array[String] = ["room1"]
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var memories_found: Array[String] = []

const SAVE_PATH: String = "user://save.json"


func _ready() -> void:
	room_state = create_initial_room_state("room1")
	load_save()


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
		# Stanza 3 · La Cucina (catena chiara a 3 step: semi -> rampa rampicante -> manovella dispensa -> porta)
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


func start_local_room(room_id: String = "room1") -> void:
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	room_state = create_initial_room_state(room_id)
	latest_room = room_id
	mark_room_unlocked(room_id)
	room_changed.emit(room_id)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)
	save_progress()


func reset_local_game() -> void:
	start_local_room("room1")


func new_game() -> void:
	unlocked_rooms = ["room1"]
	latest_room = "room1"
	memories_found.clear()
	room_state = create_initial_room_state("room1")
	save_progress()
	start_local_room("room1")


func restart_current_room() -> void:
	start_local_room(get_room_id())


func collect_memory(memory_id: String) -> bool:
	if memories_found.has(memory_id):
		return false
	memories_found.append(memory_id)
	var phrases: Dictionary = {
		"memory_room1": "La foto era caduta qui, come se qualcuno l'avesse cercata.",
		"memory_room2": "La data segnava il giorno in cui tutto cambio.",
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
	var idx := ROOM_ORDER.find(get_room_id())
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
		game_finished.emit()


func mark_room_unlocked(room_id: String) -> void:
	if not unlocked_rooms.has(room_id):
		unlocked_rooms.append(room_id)


func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		has_save_data = false
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		has_save_data = false
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		has_save_data = false
		return false
	var data: Dictionary = parsed
	latest_room = String(data.get("latest_room", "room1"))
	if not ROOM_ORDER.has(latest_room):
		latest_room = "room1"
	unlocked_rooms.clear()
	var loaded_rooms: Array = data.get("unlocked_rooms", ["room1"])
	for rid in loaded_rooms:
		var rid_text := String(rid)
		if ROOM_ORDER.has(rid_text) and not unlocked_rooms.has(rid_text):
			unlocked_rooms.append(rid_text)
	if unlocked_rooms.is_empty():
		unlocked_rooms = ["room1"]
	music_volume = clampf(float(data.get("music_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 1.0)), 0.0, 1.0)
	memories_found.clear()
	var loaded_memories: Array = data.get("memories_found", [])
	for mid in loaded_memories:
		var mid_text := String(mid)
		if ["memory_room1", "memory_room2", "memory_room3", "memory_room4"].has(mid_text) and not memories_found.has(mid_text):
			memories_found.append(mid_text)
	has_save_data = true
	return true


func save_progress() -> void:
	latest_room = get_room_id()
	mark_room_unlocked(latest_room)
	var data := {
		"latest_room": latest_room,
		"unlocked_rooms": unlocked_rooms,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"memories_found": memories_found,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()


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
