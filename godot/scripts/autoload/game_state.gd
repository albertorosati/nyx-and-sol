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

const ROOM_SUBTITLES: Dictionary = {
	"room1": "Dove la brace ancora ricorda un passo",
	"room2": "Polvere d'inchiostro e ottone silenzioso",
	"room3": "Cannella, pioggia e semi in attesa",
	"room4": "Quattro battute sospese tra due secoli",
}

const ROOM_ROMANS: Dictionary = {
	"room1": "I",
	"room2": "II",
	"room3": "III",
	"room4": "IV",
}

const MEMORY_IDS: Array[String] = [
	"memory_room1_past",
	"memory_room1_future",
	"memory_room1_cabinet",
	"memory_room1_calendar",
	"memory_room1_stash",
	"memory_room2_past",
	"memory_room2_future",
	"memory_room3_past",
	"memory_room3_future",
	"memory_room4_past",
	"memory_room4_future",
]

const MEMORY_CATALOG: Dictionary = {
	"memory_room1_past": {
		"room": "room1",
		"era": "sol",
		"year": "1956",
		"title": "Vecchia cartolina da una città di mare",
		"quote": "«Torneremo prima che l'autunno raffreddi il salotto.»",
	},
	"memory_room1_future": {
		"room": "room1",
		"era": "nyx",
		"year": "2056",
		"title": "Collare di pelle sbiadito",
		"quote": "Il metallo non suona più, ma ricorda ancora il calore del fuoco.",
	},
	"memory_room1_cabinet": {
		"room": "room1",
		"era": "nyx",
		"year": "2056",
		"title": "Targa d'ottone nel mobiletto umido",
		"quote": "Il vapore del vecchio termosifone ha tenuto socchiuso il segreto per cent'anni.",
	},
	"memory_room1_calendar": {
		"room": "room1",
		"era": "nyx",
		"year": "2056",
		"title": "Pagina strappata dietro il calendario",
		"quote": "Ottobre 1956: una data cerchiata attorno al giorno in cui Sol salì sul davanzale.",
	},
	"memory_room1_stash": {
		"room": "room1",
		"era": "nyx",
		"year": "2056",
		"title": "Medaglione sotto l'asse del tappeto",
		"quote": "Sotto le assi scricchiolanti, un piccolo riflesso d'ottone aspettava zampe pazienti.",
	},
	"memory_room2_past": {
		"room": "room2",
		"era": "sol",
		"year": "1956",
		"title": "Biglietto di treno piegato in un libro",
		"quote": "Una data sottolineata due volte, e la promessa di non lasciare indietro nessuno.",
	},
	"memory_room2_future": {
		"room": "room2",
		"era": "nyx",
		"year": "2056",
		"title": "Lente d'ingrandimento incrinata",
		"quote": "Cento anni di polvere bastano a cancellare l'inchiostro, non le impronte.",
	},
	"memory_room3_past": {
		"room": "room3",
		"era": "sol",
		"year": "1956",
		"title": "Ricettario aperto con macchia di tè",
		"quote": "«Un pizzico di cannella, e lasciare sempre una ciotola piena accanto al fuoco.»",
	},
	"memory_room3_future": {
		"room": "room3",
		"era": "nyx",
		"year": "2056",
		"title": "Cucchiaino d'argento avvolto dal muschio",
		"quote": "La casa ha continuato ad apparecchiare, solo con foglie e pioggia.",
	},
	"memory_room4_past": {
		"room": "room4",
		"era": "sol",
		"year": "1956",
		"title": "Spartito dedicato a \"Sol\"",
		"quote": "Quattro battute semplici, scritte per chi ascoltava acciambellato sui pedali.",
	},
	"memory_room4_future": {
		"room": "room4",
		"era": "nyx",
		"year": "2056",
		"title": "Puntina posata sul solco",
		"quote": "L'ultima nota non è mai davvero finita: aspettava solo qualcuno che la riprendesse.",
	},
}

const LEGACY_MEMORY_MAP: Dictionary = {
	"memory_room1": "memory_room1_future",
	"memory_room2": "memory_room2_future",
	"memory_room3": "memory_room3_past",
	"memory_room4": "memory_room4_future",
}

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
var room_states: Dictionary = {}
var mouth_item: String = "" # "", "chimney_keys", "studio_chest_key", "parlor_vinyl"
var pending_entry_side: String = "start" # "start" | "return"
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
var haptics_enabled: bool = true
var film_grain_enabled: bool = true
var mischief_count: int = 0
var room_prop_traces: Dictionary = {}
var room_dropped_items: Dictionary = {}
var room_fossil_prints: Dictionary = {}
var room_box_traces: Dictionary = {}
var room4_piano_echo_notes: Array[int] = []
var onboarding_done: Dictionary = {}
var collected_secrets: Array[String] = []
var air_vent_opened_global: bool = false
var kitchen_studio_hatch_open: bool = false
var pending_spawn_override: Vector3 = Vector3.ZERO
var has_pending_spawn_override: bool = false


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
		# Stanza 1 · Il Salotto — Puzzle a 4 fasi causa-effetto:
		# Fase 1 (Sol 1956): vasetto davanzale + ciotola acqua -> has_planted_ivy
		# Fase 2 (Nyx 2056): edera gigante -> arrampicata -> chiavi cadono nel camino
		# Fase 3 (Sol 1956): orologio su mensola camino -> meccanismo a molla bloccato
		# Fase 4 (Nyx 2056): raccoglie chiavi in bocca -> botola tana segreta -> Stanza 2
		"pot_pushed": false,
		"water_bowl_tipped": false,
		"has_planted_ivy": false,
		"keys_fallen_in_chimney": false,
		"fireplace_mechanism_unlocked": false,
		"has_chimney_keys": false,
		"secret_den_entered": false,
		# Backtracking Stanza 2 -> Stanza 1 (baule con vinile 1956) & verticalita' Salotto
		"parlor_chest_unlocked": false,
		"parlor_vinyl_taken": false,
		"curtain_torn_left": false,
		"curtain_torn_right": false,
		"bookcase_pot_moved": false,
		"winding_key_taken": false,
		"niche_painting_dropped": false,
		"niche_brass_key_taken": false,
		"r1_high_letter_found": false,
		"chest_crank_taken": false,
		"has_ladder_crank": false,
		# Chiavi legacy sincronizzate per compatibilità salvataggi / telemetria
		"water_spilled": false,
		"bronze_statue_dropped": false,
		"chest_opened": false,
		"has_door_key": false,
		# Stanza 2 · Lo Studio (pila di libri sblocca scala su binario d'ottone 3 posizioni -> contrappeso apre porta + chiave baule)
		"ladder_stop": "left", # "left" | "center" | "right"
		"books_cleared": false,
		"ladder_rail_unlocked": false,
		"notebook_read": false,
		"counterweight_freed": false,
		"studio_chest_key_taken": false,
		"globe_dropped": false,
		"desk_drawer_unjammed": false,
		# Stanza 3 · La Cucina (barattolo semi -> rampicante 2056 -> chiavistello/manovella dispensa)
		"kitchen_seeds_dropped": false,
		"kitchen_crank_pulled": false,
		# Stanza 4 · La Sala da Musica (vinile da Stanza 1 -> giradischi -> motivo al pianoforte 1956 -> eco lunare 2056)
		"music_vinyl_placed": false,
		"music_vinyl_started": false,
		"music_melody_played": false,
		"music_echo_completed": false,
		# Espansione Stanza 1: Pouf mobile, tappeto/botola, attaccapanni, busto pietra, grata aerea
		"pouf_pos_idx": 0, # 0=A centro tappeto, 1=B libreria sinistra, 2=C camino/destra
		"rug_corner_lifted": false,
		"floor_stash_opened": false,
		"medallion_found": false,
		"coat_rack_tilted": false,
		"coat_rack_pin_found": false,
		"stone_bust_dropped": false,
		"stone_bust_crack_opened": false,
		# Puzzle-Box Stanza 1 (3 rami convergenti + toys felini)
		"suitcase_scratched": false,
		"radiator_valve_taken": false,
		"radiator_valve_mounted": false,
		"radiator_on": false,
		"calendar_steamed": false,
		"calendar_niche_scratched": false,
		"door_cabinet_scratched": false,
		"trunk_latch_broken": false,
		"trunk_padlock_unlocked": false,
		"trunk_opened": false,
		"studio_exit_key_taken": false,
		"yarn_pos": [-0.72, 2.15],
		"yarn_waypoints": [[-0.72, 2.15]],
		"clock_key_revealed": false,
		"clock_key_taken": false,
		"clock_wound": false,
		"tea_cup1_tipped": false,
		"tea_cup2_tipped": false,
		"tea_pot_tipped": false,
		"tea_book_tipped": false,
		# Espansione Stanza 2: Finestra Dual-2056, libro-leva/mappamondo, poltrona rossa, grata aerea
		"studio_window_open": false,
		"dry_shelf_item_found": false,
		"wet_drawer_opened": false,
		"wet_drawer_item_found": false,
		"book_lever_pulled": false,
		"globe_unlocked": false,
		"globe_gear_taken": false,
		"study_chair_scratched": false,
		"study_chair_past_item_found": false,
		"study_chair_memory_found": false,
		"air_vent_opened": false,
		# Espansione Stanza 3: Sgabello deviatore acqua, grata Stanza 4, incudine ghisa/astuccio, dispensa/sottolavello, passavivande
		"kitchen_faucet_open": false,
		"kitchen_stool_pos_idx": 0, # 0=A sotto lavandino, 1=B verso semi ("seeds"), 2=C verso grata Stanza 4 ("grate")
		"kitchen_grate_opened": false,
		"kitchen_anvil_placed": false,
		"kitchen_tin_case_cracked": false,
		"kitchen_golden_needle_taken": false,
		"pantry_mesh_scratched": false,
		"pantry_secret_taken": false,
		"under_sink_opened": false,
		"under_sink_memory_found": false,
		"kitchen_high_memory_found": false,
		# Finale comune
		"door_unlocked": false,
	}


static func is_dailies_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--capture-dailies-video")
		or OS.get_cmdline_user_args().has("--capture-dailies-video")
	)


static func is_workbench_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--capture-workbench")
		or OS.get_cmdline_user_args().has("--capture-workbench")
	)


static func is_verify_playthrough_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--verify-playthrough")
		or OS.get_cmdline_user_args().has("--verify-playthrough")
	)


static func is_steam_kit_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--capture-steam-kit")
		or OS.get_cmdline_user_args().has("--capture-steam-kit")
	)


static func is_audit_materials_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--audit-materials")
		or OS.get_cmdline_user_args().has("--audit-materials")
	)


static func get_capture_room_arg() -> String:
	var all_args: Array[String] = []
	for a in OS.get_cmdline_args():
		all_args.append(String(a))
	for a in OS.get_cmdline_user_args():
		all_args.append(String(a))
	for i in range(all_args.size()):
		var arg: String = all_args[i]
		if arg.begins_with("--capture-room="):
			var rid: String = arg.substr("--capture-room=".length()).strip_edges()
			return rid if not rid.is_empty() else "room1"
		elif arg == "--capture-room" and i + 1 < all_args.size():
			var rid_next: String = all_args[i + 1].strip_edges()
			if not rid_next.begins_with("--") and not rid_next.is_empty():
				return rid_next
	if all_args.has("--capture-stanza1"):
		return "room1"
	var env_room: String = OS.get_environment("CAPTURE_ROOM").strip_edges()
	if not env_room.is_empty():
		return env_room
	return ""


static func is_capture_stanza1_mode() -> bool:
	return not get_capture_room_arg().is_empty()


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


func get_room_subtitle(room_id: String = "") -> String:
	var rid := room_id if not room_id.is_empty() else get_room_id()
	return String(ROOM_SUBTITLES.get(rid, ""))


func get_room_roman(room_id: String = "") -> String:
	var rid := room_id if not room_id.is_empty() else get_room_id()
	return String(ROOM_ROMANS.get(rid, "I"))


func get_room_memories_count(room_id: String) -> int:
	var count: int = 0
	for mid in MEMORY_IDS:
		var info: Dictionary = MEMORY_CATALOG.get(mid, {}) as Dictionary
		if String(info.get("room", "")) == room_id and memories_found.has(mid):
			count += 1
	return count


func has_room_memory(room_id: String) -> bool:
	return get_room_memories_count(room_id) > 0


func _store_current_room_state() -> void:
	var cur_id := get_room_id()
	if ROOM_ORDER.has(cur_id) and not room_state.is_empty():
		room_states[cur_id] = room_state.duplicate(true)


func _get_or_init_room_state(room_id: String) -> Dictionary:
	var rid := room_id if ROOM_ORDER.has(room_id) else "room1"
	var base: Dictionary = create_initial_room_state(rid)
	if room_states.has(rid) and room_states[rid] is Dictionary:
		var saved: Dictionary = room_states[rid] as Dictionary
		for k in saved.keys():
			base[k] = saved[k]
	base["room_id"] = rid
	room_states[rid] = base.duplicate(true)
	return base


func begin_play_in_current_room() -> void:
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	pending_entry_side = "start"
	var rid := get_room_id()
	room_state = _get_or_init_room_state(rid)
	latest_room = rid
	mark_room_unlocked(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)
	save_progress()


func start_local_room(room_id: String = "room1") -> void:
	_store_current_room_state()
	var rid := room_id if ROOM_ORDER.has(room_id) else "room1"
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	pending_entry_side = "start"
	room_state = _get_or_init_room_state(rid)
	latest_room = rid
	mark_room_unlocked(rid)
	room_changed.emit(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)
	save_progress()


func travel_to_room(target_room_id: String, entry_side: String = "start", preserve_era: bool = true) -> void:
	if not ROOM_ORDER.has(target_room_id):
		return
	_store_current_room_state()
	pending_entry_side = entry_side
	room_state = _get_or_init_room_state(target_room_id)
	mark_room_unlocked(target_room_id)
	if not preserve_era and run_mode == RunMode.LOCAL:
		active_cat = "sol"
		target_blend = 0.0
		timeline_blend = 0.0
		era_changed.emit(active_cat)
	latest_room = target_room_id
	room_changed.emit(target_room_id)
	state_updated.emit(room_state)
	save_progress()


func retreat_to_previous_room() -> bool:
	var cur_id := get_room_id()
	var idx := ROOM_ORDER.find(cur_id)
	if idx <= 0:
		return false
	var prev_id := ROOM_ORDER[idx - 1]
	travel_to_room(prev_id, "return", true)
	return true


func reset_local_game() -> void:
	start_local_room("room1")


func new_game(reload_room: bool = true) -> void:
	unlocked_rooms = ["room1"]
	completed_rooms.clear()
	latest_room = "room1"
	memories_found.clear()
	mischief_count = 0
	mouth_item = ""
	pending_entry_side = "start"
	room_states.clear()
	room_prop_traces.clear()
	room_dropped_items.clear()
	room_fossil_prints.clear()
	room_box_traces.clear()
	room4_piano_echo_notes.clear()
	collected_secrets.clear()
	air_vent_opened_global = false
	kitchen_studio_hatch_open = false
	pending_spawn_override = Vector3.ZERO
	has_pending_spawn_override = false
	room_state = create_initial_room_state("room1")
	room_states["room1"] = room_state.duplicate(true)
	has_save_data = true
	save_progress()
	if reload_room:
		start_local_room("room1")
	else:
		begin_play_in_current_room()


func restart_current_room() -> void:
	# Reset pulito della sola stanza corrente senza toccare i progressi delle altre stanze
	var rid := get_room_id()
	clear_room_prop_traces(rid)
	if room_dropped_items.has(rid):
		room_dropped_items.erase(rid)
	if rid == "room1" and mouth_item in ["chimney_keys", "parlor_vinyl", "studio_exit_key", "radiator_valve", "clock_winding_key", "brass_winding_key", "niche_brass_key"]:
		mouth_item = ""
	elif rid == "room2" and mouth_item == "studio_chest_key":
		mouth_item = ""
	elif rid == "room3" and mouth_item == "golden_needle":
		mouth_item = ""
	run_mode = RunMode.LOCAL
	is_playing = true
	is_paused = false
	active_cat = "sol"
	target_blend = 0.0
	timeline_blend = 0.0
	pending_entry_side = "start"
	room_state = create_initial_room_state(rid)
	room_states[rid] = room_state.duplicate(true)
	room_changed.emit(rid)
	era_changed.emit(active_cat)
	state_updated.emit(room_state)


func collect_memory(memory_id: String) -> bool:
	if not MEMORY_IDS.has(memory_id) or memories_found.has(memory_id):
		return false
	memories_found.append(memory_id)
	var info: Dictionary = MEMORY_CATALOG.get(memory_id, {}) as Dictionary
	var quote: String = String(info.get("quote", "Qualcosa di vecchio restava ancora vivo."))
	var title: String = String(info.get("title", ""))
	var full_text: String = "%s — %s" % [title, quote] if not title.is_empty() else quote
	memory_collected.emit(memory_id, full_text)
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
	_store_current_room_state()
	mark_room_completed(cur_id)
	var idx := ROOM_ORDER.find(cur_id)
	if idx >= 0 and idx + 1 < ROOM_ORDER.size():
		var next_id := ROOM_ORDER[idx + 1]
		pending_entry_side = "start"
		room_state = _get_or_init_room_state(next_id)
		mark_room_unlocked(next_id)
		if run_mode == RunMode.LOCAL and not completed_rooms.has(next_id):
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


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	if not enabled and AudioEngine != null:
		AudioEngine.stop_all_haptics()
	save_progress(false)


func set_film_grain_enabled(enabled: bool) -> void:
	film_grain_enabled = enabled
	save_progress(false)


func delete_save() -> void:
	unlocked_rooms = ["room1"]
	completed_rooms.clear()
	memories_found.clear()
	mischief_count = 0
	mouth_item = ""
	pending_entry_side = "start"
	room_states.clear()
	room_prop_traces.clear()
	room_dropped_items.clear()
	room_fossil_prints.clear()
	room_box_traces.clear()
	room4_piano_echo_notes.clear()
	collected_secrets.clear()
	air_vent_opened_global = false
	kitchen_studio_hatch_open = false
	pending_spawn_override = Vector3.ZERO
	has_pending_spawn_override = false
	onboarding_done.clear()
	latest_room = "room1"
	has_save_data = false
	room_state = create_initial_room_state("room1")
	var dir := DirAccess.open("user://")
	if dir != null:
		if dir.file_exists("save_nyx_sol.json"):
			dir.remove("save_nyx_sol.json")
		if dir.file_exists("save.json"):
			dir.remove("save.json")
	# Conserva solo preferenze utente (audio / camera / vibrazione / grana) senza segnare progressi di gioco
	var am: Node = get_node_or_null("/root/AchievementsManager")
	if am != null and am.has_method("reset_all"):
		am.call("reset_all")
	if audio_muted or reduce_camera_motion or not haptics_enabled or not film_grain_enabled:
		save_progress(false)
	save_updated.emit()


func load_save() -> bool:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_verify_playthrough_mode() or GameState.is_audit_materials_mode() or GameState.is_steam_kit_mode() or GameState.is_capture_stanza1_mode():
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
			if LEGACY_MEMORY_MAP.has(mid_text):
				mid_text = String(LEGACY_MEMORY_MAP.get(mid_text, mid_text))
			if MEMORY_IDS.has(mid_text) and not memories_found.has(mid_text):
				memories_found.append(mid_text)

	audio_muted = bool(data.get("audio_muted", false))
	music_volume = clampf(float(data.get("music_volume", 0.72)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.85)), 0.0, 1.0)
	reduce_camera_motion = bool(data.get("reduce_camera_motion", false))
	haptics_enabled = bool(data.get("haptics_enabled", true))
	film_grain_enabled = bool(data.get("film_grain_enabled", true))
	mischief_count = maxi(0, int(data.get("mischief_count", 0)))
	room_prop_traces = {}
	var loaded_traces: Variant = data.get("room_prop_traces", {})
	if loaded_traces is Dictionary:
		for rkey in (loaded_traces as Dictionary).keys():
			var rval: Variant = (loaded_traces as Dictionary)[rkey]
			if ROOM_ORDER.has(String(rkey)) and rval is Dictionary:
				var cleaned_room: Dictionary = {}
				for pkey in (rval as Dictionary).keys():
					var pval: Variant = (rval as Dictionary)[pkey]
					if pval is Dictionary:
						cleaned_room[String(pkey)] = (pval as Dictionary).duplicate(true)
				if not cleaned_room.is_empty():
					room_prop_traces[String(rkey)] = cleaned_room
	room_dropped_items = {}
	var loaded_drops: Variant = data.get("room_dropped_items", {})
	if loaded_drops is Dictionary:
		for rkey in (loaded_drops as Dictionary).keys():
			var dval: Variant = (loaded_drops as Dictionary)[rkey]
			if ROOM_ORDER.has(String(rkey)) and dval is Array:
				var cleaned_drops: Array = []
				for d_entry in (dval as Array):
					if d_entry is Dictionary and cleaned_drops.size() < 12:
						cleaned_drops.append((d_entry as Dictionary).duplicate(true))
				if not cleaned_drops.is_empty():
					room_dropped_items[String(rkey)] = cleaned_drops
	room_fossil_prints = {}
	var loaded_fossils: Variant = data.get("room_fossil_prints", {})
	if loaded_fossils is Dictionary:
		for rkey in (loaded_fossils as Dictionary).keys():
			var fval: Variant = (loaded_fossils as Dictionary)[rkey]
			if ROOM_ORDER.has(String(rkey)) and fval is Array:
				var cleaned_arr: Array = []
				for entry in (fval as Array):
					if entry is Dictionary and cleaned_arr.size() < 28:
						cleaned_arr.append((entry as Dictionary).duplicate(true))
				if not cleaned_arr.is_empty():
					room_fossil_prints[String(rkey)] = cleaned_arr
	room_box_traces = {}
	var loaded_boxes: Variant = data.get("room_box_traces", {})
	if loaded_boxes is Dictionary:
		for rkey in (loaded_boxes as Dictionary).keys():
			var bval: Variant = (loaded_boxes as Dictionary)[rkey]
			if ROOM_ORDER.has(String(rkey)) and bval is Dictionary:
				var cleaned_b: Dictionary = {}
				for bkey in (bval as Dictionary).keys():
					var item_v: Variant = (bval as Dictionary)[bkey]
					if item_v is Dictionary:
						cleaned_b[String(bkey)] = (item_v as Dictionary).duplicate(true)
				if not cleaned_b.is_empty():
					room_box_traces[String(rkey)] = cleaned_b
	room4_piano_echo_notes.clear()
	var loaded_notes: Variant = data.get("room4_piano_echo_notes", [])
	if loaded_notes is Array:
		for nv in (loaded_notes as Array):
			var nidx: int = clampi(int(nv), 0, 17)
			if room4_piano_echo_notes.size() < 6:
				room4_piano_echo_notes.append(nidx)
	mouth_item = String(data.get("mouth_item", ""))
	room_states = {}
	var loaded_rstates: Variant = data.get("room_states", {})
	if loaded_rstates is Dictionary:
		for rkey in (loaded_rstates as Dictionary).keys():
			var rs_val: Variant = (loaded_rstates as Dictionary)[rkey]
			if ROOM_ORDER.has(String(rkey)) and rs_val is Dictionary:
				var merged := create_initial_room_state(String(rkey))
				for fk in (rs_val as Dictionary).keys():
					merged[fk] = (rs_val as Dictionary)[fk]
				merged["room_id"] = String(rkey)
				room_states[String(rkey)] = merged
	onboarding_done = {}
	var loaded_onb: Variant = data.get("onboarding_done", {})
	if loaded_onb is Dictionary:
		for okey in (loaded_onb as Dictionary).keys():
			if bool((loaded_onb as Dictionary)[okey]):
				onboarding_done[String(okey)] = true
	collected_secrets.clear()
	var loaded_secrets: Variant = data.get("collected_secrets", [])
	if loaded_secrets is Array:
		for sid in (loaded_secrets as Array):
			var sid_text := String(sid)
			if not sid_text.is_empty() and not collected_secrets.has(sid_text):
				collected_secrets.append(sid_text)
	air_vent_opened_global = bool(data.get("air_vent_opened_global", false))
	kitchen_studio_hatch_open = bool(data.get("kitchen_studio_hatch_open", false))
	var has_prog_flag: bool = bool(data.get("has_progress", true))
	has_save_data = has_prog_flag and (latest_room != "room1" or unlocked_rooms.size() > 1 or not completed_rooms.is_empty() or not memories_found.is_empty())
	var am: Node = get_node_or_null("/root/AchievementsManager")
	if am != null and am.has_method("load_from_save_dict"):
		am.call("load_from_save_dict", data)
	return true


func save_progress(update_latest: bool = true) -> void:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_verify_playthrough_mode() or GameState.is_audit_materials_mode() or GameState.is_steam_kit_mode() or GameState.is_capture_stanza1_mode():
		return
	_store_current_room_state()
	if update_latest:
		var cur_id := get_room_id()
		if ROOM_ORDER.has(cur_id):
			latest_room = cur_id
			mark_room_unlocked(latest_room)
		has_save_data = latest_room != "room1" or unlocked_rooms.size() > 1 or not completed_rooms.is_empty() or not memories_found.is_empty()
	var data := {
		"version": 4,
		"has_progress": has_save_data,
		"latest_room": latest_room,
		"unlocked_rooms": unlocked_rooms,
		"completed_rooms": completed_rooms,
		"memories_found": memories_found,
		"mouth_item": mouth_item,
		"room_states": room_states,
		"collected_secrets": collected_secrets,
		"air_vent_opened_global": air_vent_opened_global,
		"kitchen_studio_hatch_open": kitchen_studio_hatch_open,
		"audio_muted": audio_muted,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"reduce_camera_motion": reduce_camera_motion,
		"haptics_enabled": haptics_enabled,
		"film_grain_enabled": film_grain_enabled,
		"mischief_count": mischief_count,
		"room_prop_traces": room_prop_traces,
		"room_dropped_items": room_dropped_items,
		"room_fossil_prints": room_fossil_prints,
		"room_box_traces": room_box_traces,
		"room4_piano_echo_notes": room4_piano_echo_notes,
		"onboarding_done": onboarding_done,
	}
	var am: Node = get_node_or_null("/root/AchievementsManager")
	if am != null:
		data["achievements_unlocked"] = am.get("unlocked_ids")
		data["visited_boxes"] = am.get("visited_boxes")
	# Tollerante a IndexedDB bloccato (navigazione in incognito Web) o filesystem sola lettura
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
	save_updated.emit()


func get_room_prop_traces(room_id: String) -> Dictionary:
	var val: Variant = room_prop_traces.get(room_id, {})
	if val is Dictionary:
		return val as Dictionary
	return {}


func set_prop_trace(room_id: String, link_id: String, record: Dictionary) -> void:
	if link_id.is_empty() or not ROOM_ORDER.has(room_id):
		return
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_audit_materials_mode() or GameState.is_capture_stanza1_mode():
		return
	var rdict: Dictionary = get_room_prop_traces(room_id).duplicate(true)
	rdict[link_id] = record.duplicate(true)
	room_prop_traces[room_id] = rdict
	save_progress(false)


func clear_room_prop_traces(room_id: String) -> void:
	var dirty: bool = false
	if room_prop_traces.has(room_id):
		room_prop_traces.erase(room_id)
		dirty = true
	if room_fossil_prints.has(room_id):
		room_fossil_prints.erase(room_id)
		dirty = true
	if room_box_traces.has(room_id):
		room_box_traces.erase(room_id)
		dirty = true
	if room_id == "room4" and not room4_piano_echo_notes.is_empty():
		room4_piano_echo_notes.clear()
		dirty = true
	if dirty:
		save_progress(false)


func get_room_fossil_prints(room_id: String) -> Array:
	var val: Variant = room_fossil_prints.get(room_id, [])
	if val is Array:
		return val as Array
	return []


func add_fossil_ink_print(room_id: String, record: Dictionary) -> void:
	if not ROOM_ORDER.has(room_id):
		return
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode():
		return
	var arr: Array = get_room_fossil_prints(room_id).duplicate(true)
	arr.append(record.duplicate(true))
	while arr.size() > 28:
		arr.pop_front()
	room_fossil_prints[room_id] = arr
	save_progress(false)


func get_room_box_traces(room_id: String) -> Dictionary:
	var val: Variant = room_box_traces.get(room_id, {})
	if val is Dictionary:
		return val as Dictionary
	return {}


func set_box_trace(room_id: String, box_id: String, tipped: bool) -> void:
	if box_id.is_empty() or not ROOM_ORDER.has(room_id):
		return
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode():
		return
	var bdict: Dictionary = get_room_box_traces(room_id).duplicate(true)
	bdict[box_id] = {"tipped": tipped}
	room_box_traces[room_id] = bdict
	save_progress(false)


func record_piano_echo_note(key_idx: int) -> void:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode():
		return
	var clamped: int = clampi(key_idx, 0, 17)
	room4_piano_echo_notes.append(clamped)
	while room4_piano_echo_notes.size() > 6:
		room4_piano_echo_notes.pop_front()
	save_progress(false)


func is_onboarding_done(step_id: String) -> bool:
	return bool(onboarding_done.get(step_id, false))


func mark_onboarding_done(step_id: String) -> void:
	if step_id.is_empty() or is_onboarding_done(step_id):
		return
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_verify_playthrough_mode() or GameState.is_audit_materials_mode() or GameState.is_capture_stanza1_mode():
		return
	onboarding_done[step_id] = true
	save_progress(false)


func record_mischief() -> void:
	if OS.get_cmdline_args().has("--capture-native-screenshots") or GameState.is_dailies_mode() or GameState.is_workbench_mode() or GameState.is_verify_playthrough_mode() or GameState.is_audit_materials_mode() or GameState.is_steam_kit_mode() or GameState.is_capture_stanza1_mode():
		return
	mischief_count += 1
	var am: Node = get_node_or_null("/root/AchievementsManager")
	if am != null and am.has_method("check_mischief_count"):
		am.call("check_mischief_count", mischief_count)
	save_progress(false)


func record_secret(secret_id: String) -> void:
	if secret_id.is_empty():
		return
	if not collected_secrets.has(secret_id):
		collected_secrets.append(secret_id)
		save_progress(false)


func has_secret(secret_id: String) -> bool:
	return collected_secrets.has(secret_id)


func set_pouf_pos_idx(idx: int) -> bool:
	var clamped: int = clampi(idx, 0, 2)
	if int(room_state.get("pouf_pos_idx", 0)) == clamped:
		return false
	room_state["pouf_pos_idx"] = clamped
	_store_current_room_state()
	state_updated.emit(room_state)
	save_progress(false)
	return true


func get_room_dropped_items(room_id: String = "") -> Array:
	var rid: String = room_id if not room_id.is_empty() else get_room_id()
	var val: Variant = room_dropped_items.get(rid, [])
	if val is Array:
		return val as Array
	return []


func drop_mouth_item_at(pos: Vector3, room_id: String = "") -> bool:
	if mouth_item.is_empty():
		return false
	var rid: String = room_id if not room_id.is_empty() else get_room_id()
	if not ROOM_ORDER.has(rid):
		return false
	var arr: Array = get_room_dropped_items(rid).duplicate(true)
	arr.append({
		"item": mouth_item,
		"x": pos.x,
		"y": pos.y,
		"z": pos.z,
	})
	room_dropped_items[rid] = arr
	mouth_item = ""
	_store_current_room_state()
	state_updated.emit(room_state)
	save_progress(false)
	return true


func pickup_dropped_item(drop_index: int, room_id: String = "") -> String:
	if not mouth_item.is_empty():
		return ""
	var rid: String = room_id if not room_id.is_empty() else get_room_id()
	var arr: Array = get_room_dropped_items(rid).duplicate(true)
	if drop_index < 0 or drop_index >= arr.size():
		return ""
	var entry: Variant = arr[drop_index]
	if not (entry is Dictionary):
		return ""
	var item_id: String = String((entry as Dictionary).get("item", ""))
	if item_id.is_empty():
		return ""
	arr.remove_at(drop_index)
	if arr.is_empty():
		room_dropped_items.erase(rid)
	else:
		room_dropped_items[rid] = arr
	mouth_item = item_id
	_store_current_room_state()
	state_updated.emit(room_state)
	save_progress(false)
	return item_id


func push_room1_yarn(new_pos: Vector2, reveal_clock_key: bool = false) -> void:
	if get_room_id() != "room1":
		return
	var pt: Array = [new_pos.x, new_pos.y]
	room_state["yarn_pos"] = pt
	var wp_raw: Variant = room_state.get("yarn_waypoints", [[-0.72, 2.15]])
	var wps: Array = []
	if wp_raw is Array:
		wps = (wp_raw as Array).duplicate(true)
	if wps.is_empty():
		wps.append([-0.72, 2.15])
	wps.append(pt)
	while wps.size() > 7:
		wps.pop_front()
	room_state["yarn_waypoints"] = wps
	if reveal_clock_key and not bool(room_state.get("clock_key_revealed", false)):
		room_state["clock_key_revealed"] = true
	_store_current_room_state()
	state_updated.emit(room_state)
	save_progress(false)


func get_kitchen_water_route(st: Dictionary = {}) -> String:
	var s: Dictionary = st if not st.is_empty() else room_state
	if not bool(s.get("kitchen_faucet_open", false)):
		return ""
	var s_idx: int = int(s.get("kitchen_stool_pos_idx", 0))
	if s_idx == 1:
		return "seeds"
	if s_idx == 2:
		return "grate"
	return ""


func set_kitchen_stool_pos_idx(idx: int) -> bool:
	var clamped: int = clampi(idx, 0, 2)
	if int(room_state.get("kitchen_stool_pos_idx", 0)) == clamped:
		return false
	room_state["kitchen_stool_pos_idx"] = clamped
	_store_current_room_state()
	state_updated.emit(room_state)
	save_progress(false)
	return true


func travel_via_air_vent(dest_room: String, spawn_pos: Vector3) -> void:
	if not ROOM_ORDER.has(dest_room):
		return
	_store_current_room_state()
	pending_spawn_override = spawn_pos
	has_pending_spawn_override = true
	room_state = _get_or_init_room_state(dest_room)
	room_state["air_vent_opened"] = air_vent_opened_global
	room_states[dest_room] = room_state.duplicate(true)
	mark_room_unlocked(dest_room)
	latest_room = dest_room
	room_changed.emit(dest_room)
	state_updated.emit(room_state)
	save_progress()


func consume_spawn_override() -> Dictionary:
	if not has_pending_spawn_override:
		return {"has": false, "pos": Vector3.ZERO}
	var out := {"has": true, "pos": pending_spawn_override}
	has_pending_spawn_override = false
	pending_spawn_override = Vector3.ZERO
	return out


func apply_interaction(cat_id: String, target_id: String) -> bool:
	var changed := false
	match target_id:
		# --- STANZA 1: IL SALOTTO (4 FASI CAUSA-EFFETTO) ---
		"window_ivy_pot":
			if cat_id == "sol" and not bool(room_state.get("pot_pushed", false)):
				room_state["pot_pushed"] = true
				if bool(room_state.get("water_bowl_tipped", false)):
					room_state["has_planted_ivy"] = true
					room_state["water_spilled"] = true
				changed = true
		"water_bowl":
			if cat_id == "sol" and not bool(room_state.get("water_bowl_tipped", false)):
				room_state["water_bowl_tipped"] = true
				if bool(room_state.get("pot_pushed", false)):
					room_state["has_planted_ivy"] = true
					room_state["water_spilled"] = true
				changed = true
		"ceiling_keys":
			if cat_id == "nyx" and bool(room_state.get("has_planted_ivy", false)) and not bool(room_state.get("keys_fallen_in_chimney", false)):
				room_state["keys_fallen_in_chimney"] = true
				changed = true
		"mantel_clock":
			if cat_id == "sol" and bool(room_state.get("clock_wound", false)) and not bool(room_state.get("fireplace_mechanism_unlocked", false)):
				room_state["fireplace_mechanism_unlocked"] = true
				room_state["chest_opened"] = true
				if mouth_item == "brass_winding_key" or mouth_item == "clock_winding_key":
					mouth_item = ""
				changed = true
		"r1_suitcase_scratch":
			if cat_id == "sol" and not bool(room_state.get("suitcase_scratched", false)):
				room_state["suitcase_scratched"] = true
				changed = true
		"r1_radiator_valve_pickup":
			if cat_id == "sol" and bool(room_state.get("suitcase_scratched", false)) and not bool(room_state.get("radiator_valve_taken", false)) and mouth_item.is_empty():
				room_state["radiator_valve_taken"] = true
				mouth_item = "radiator_valve"
				changed = true
		"r1_radiator_mount":
			if cat_id == "sol" and mouth_item == "radiator_valve" and not bool(room_state.get("radiator_valve_mounted", false)):
				room_state["radiator_valve_mounted"] = true
				mouth_item = ""
				changed = true
		"r1_radiator_open":
			if cat_id == "sol" and bool(room_state.get("radiator_valve_mounted", false)) and not bool(room_state.get("radiator_on", false)):
				room_state["radiator_on"] = true
				room_state["calendar_steamed"] = true
				changed = true
		"r1_calendar_niche_scratch":
			if cat_id == "nyx" and bool(room_state.get("calendar_steamed", false)) and not bool(room_state.get("calendar_niche_scratched", false)):
				room_state["calendar_niche_scratched"] = true
				collect_memory("memory_room1_calendar")
				changed = true
		"r1_door_cabinet_scratch":
			if cat_id == "nyx" and bool(room_state.get("radiator_on", false)) and not bool(room_state.get("door_cabinet_scratched", false)):
				room_state["door_cabinet_scratched"] = true
				collect_memory("memory_room1_cabinet")
				changed = true
		"r1_clock_key_pickup":
			if cat_id == "sol" and bool(room_state.get("clock_key_revealed", false)) and not bool(room_state.get("clock_key_taken", false)) and mouth_item.is_empty():
				room_state["clock_key_taken"] = true
				mouth_item = "clock_winding_key"
				changed = true
		"r1_clock_wind":
			if cat_id == "sol" and (mouth_item == "clock_winding_key" or mouth_item == "brass_winding_key") and not bool(room_state.get("clock_wound", false)):
				room_state["clock_wound"] = true
				mouth_item = ""
				changed = true
		"r1_trunk_padlock_unlock":
			if (mouth_item == "chimney_keys" or mouth_item == "studio_chest_key" or mouth_item == "niche_brass_key") and not bool(room_state.get("trunk_padlock_unlocked", false)):
				room_state["trunk_padlock_unlocked"] = true
				mouth_item = ""
				if bool(room_state.get("trunk_latch_broken", false)):
					room_state["trunk_opened"] = true
					room_state["chest_opened"] = true
					room_state["chest_crank_taken"] = true
					room_state["has_ladder_crank"] = true
				changed = true
		"r1_trunk_latch_scratch":
			if cat_id == "nyx" and bool(room_state.get("radiator_on", false)) and not bool(room_state.get("trunk_latch_broken", false)):
				room_state["trunk_latch_broken"] = true
				if bool(room_state.get("trunk_padlock_unlocked", false)) or bool(room_state.get("parlor_chest_unlocked", false)):
					room_state["trunk_opened"] = true
					room_state["chest_opened"] = true
					room_state["chest_crank_taken"] = true
					room_state["has_ladder_crank"] = true
				changed = true
		"r1_studio_exit_key_pickup":
			if bool(room_state.get("trunk_opened", false)) and not bool(room_state.get("studio_exit_key_taken", false)) and mouth_item.is_empty():
				room_state["studio_exit_key_taken"] = true
				mouth_item = "studio_exit_key"
				changed = true
		"r1_exit_unlock":
			if mouth_item == "studio_exit_key" and not bool(room_state.get("door_unlocked", false)):
				room_state["door_unlocked"] = true
				room_state["secret_den_entered"] = true
				mouth_item = ""
				changed = true
		"r1_tea_cup1_push":
			if cat_id == "sol" and not bool(room_state.get("tea_cup1_tipped", false)):
				room_state["tea_cup1_tipped"] = true
				record_mischief()
				changed = true
		"r1_tea_cup2_push":
			if cat_id == "sol" and not bool(room_state.get("tea_cup2_tipped", false)):
				room_state["tea_cup2_tipped"] = true
				record_mischief()
				changed = true
		"r1_tea_pot_push":
			if cat_id == "sol" and not bool(room_state.get("tea_pot_tipped", false)):
				room_state["tea_pot_tipped"] = true
				record_mischief()
				changed = true
		"r1_tea_book_push":
			if cat_id == "sol" and not bool(room_state.get("tea_book_tipped", false)):
				room_state["tea_book_tipped"] = true
				record_mischief()
				changed = true
		"curtain_climb_left":
			if cat_id == "sol" and not bool(room_state.get("curtain_torn_left", false)):
				room_state["curtain_torn_left"] = true
				changed = true
		"curtain_climb_right":
			if cat_id == "sol" and not bool(room_state.get("curtain_torn_right", false)):
				room_state["curtain_torn_right"] = true
				changed = true
		"bookcase_pot_push":
			if not bool(room_state.get("bookcase_pot_moved", false)):
				room_state["bookcase_pot_moved"] = true
				changed = true
		"winding_key_pickup":
			if cat_id == "sol" and not bool(room_state.get("winding_key_taken", false)) and mouth_item.is_empty():
				room_state["winding_key_taken"] = true
				mouth_item = "brass_winding_key"
				changed = true
		"r1_high_letter_read":
			if not bool(room_state.get("r1_high_letter_found", false)):
				room_state["r1_high_letter_found"] = true
				changed = true
		"niche_painting_drop":
			if not bool(room_state.get("niche_painting_dropped", false)):
				room_state["niche_painting_dropped"] = true
				changed = true
		"niche_brass_key_pickup":
			if bool(room_state.get("niche_painting_dropped", false)) and not bool(room_state.get("niche_brass_key_taken", false)) and mouth_item.is_empty():
				room_state["niche_brass_key_taken"] = true
				mouth_item = "niche_brass_key"
				changed = true
		"chimney_keys_pickup":
			if cat_id == "nyx" and bool(room_state.get("keys_fallen_in_chimney", false)) and bool(room_state.get("fireplace_mechanism_unlocked", false)) and not bool(room_state.get("has_chimney_keys", false)) and mouth_item.is_empty():
				room_state["has_chimney_keys"] = true
				room_state["has_door_key"] = true
				mouth_item = "chimney_keys"
				changed = true
		"secret_den_enter":
			if cat_id == "nyx" and bool(room_state.get("fireplace_mechanism_unlocked", false)) and bool(room_state.get("has_chimney_keys", false)) and bool(room_state.get("trunk_opened", false)) and not bool(room_state.get("door_unlocked", false)):
				room_state["secret_den_entered"] = true
				room_state["door_unlocked"] = true
				if mouth_item == "studio_exit_key":
					mouth_item = ""
				changed = true
		"parlor_chest_unlock":
			if (mouth_item == "studio_chest_key" or mouth_item == "niche_brass_key") and not bool(room_state.get("parlor_chest_unlocked", false)):
				room_state["parlor_chest_unlocked"] = true
				room_state["trunk_padlock_unlocked"] = true
				room_state["trunk_opened"] = true
				room_state["chest_opened"] = true
				room_state["chest_crank_taken"] = true
				room_state["has_ladder_crank"] = true
				mouth_item = ""
				changed = true
		"parlor_vinyl_pickup":
			if (bool(room_state.get("trunk_opened", false)) or bool(room_state.get("parlor_chest_unlocked", false))) and not bool(room_state.get("parlor_vinyl_taken", false)) and mouth_item.is_empty():
				room_state["parlor_vinyl_taken"] = true
				mouth_item = "parlor_vinyl"
				changed = true
		# --- STANZA 1 ESPANSIONE: Tappeto/Botola, Attaccapanni, Busto Pietra, Grata Aerea ---
		"r1_rug_corner":
			if cat_id == "sol" and not bool(room_state.get("rug_corner_lifted", false)):
				room_state["rug_corner_lifted"] = true
				changed = true
		"r1_floor_stash":
			if cat_id == "nyx" and bool(room_state.get("rug_corner_lifted", false)) and not bool(room_state.get("floor_stash_opened", false)):
				room_state["floor_stash_opened"] = true
				changed = true
		"r1_medallion_pickup":
			if bool(room_state.get("floor_stash_opened", false)) and not bool(room_state.get("medallion_found", false)):
				room_state["medallion_found"] = true
				record_secret("brass_medallion")
				collect_memory("memory_room1_stash")
				if mouth_item.is_empty():
					mouth_item = "brass_medallion"
				changed = true
		"r1_coat_rack_tilt":
			if cat_id == "sol" and not bool(room_state.get("coat_rack_tilted", false)):
				room_state["coat_rack_tilted"] = true
				changed = true
		"r1_coat_pin_pickup":
			if bool(room_state.get("coat_rack_tilted", false)) and not bool(room_state.get("coat_rack_pin_found", false)):
				room_state["coat_rack_pin_found"] = true
				record_secret("coat_pin")
				if mouth_item.is_empty():
					mouth_item = "coat_pin"
				changed = true
		"r1_stone_bust_push":
			if cat_id == "sol" and not bool(room_state.get("stone_bust_dropped", false)):
				room_state["stone_bust_dropped"] = true
				changed = true
		"r1_bust_crack_scratch":
			if cat_id == "nyx" and bool(room_state.get("stone_bust_dropped", false)) and not bool(room_state.get("stone_bust_crack_opened", false)):
				room_state["stone_bust_crack_opened"] = true
				record_secret("bust_splinter_note")
				changed = true
		"r1_air_vent":
			if cat_id == "nyx" and not air_vent_opened_global:
				air_vent_opened_global = true
				room_state["air_vent_opened"] = true
				changed = true
		# Compatibilità target legacy Stanza 1
		"water_pitcher":
			if cat_id == "sol" and not bool(room_state.get("has_planted_ivy", false)):
				room_state["pot_pushed"] = true
				room_state["water_bowl_tipped"] = true
				room_state["has_planted_ivy"] = true
				room_state["water_spilled"] = true
				changed = true

		# --- STANZA 2: LO STUDIO ---
		"study_book_wedge":
			if cat_id == "sol" and not room_state["books_cleared"]:
				room_state["books_cleared"] = true
				room_state["ladder_rail_unlocked"] = true
				room_state["ladder_stop"] = "right"
				changed = true
		"study_ladder_move_left":
			if bool(room_state.get("books_cleared", false)) and String(room_state.get("ladder_stop", "left")) != "left":
				room_state["ladder_stop"] = "left"
				changed = true
		"study_ladder_move_center":
			if bool(room_state.get("books_cleared", false)) and String(room_state.get("ladder_stop", "left")) != "center":
				room_state["ladder_stop"] = "center"
				changed = true
		"study_ladder_move_right":
			if bool(room_state.get("books_cleared", false)) and String(room_state.get("ladder_stop", "left")) != "right":
				room_state["ladder_stop"] = "right"
				changed = true
		"study_ladder_install_crank":
			if not bool(room_state.get("ladder_rail_unlocked", false)) and (bool(room_state.get("has_ladder_crank", false)) or mouth_item == "ladder_crank"):
				room_state["ladder_rail_unlocked"] = true
				if mouth_item == "ladder_crank":
					mouth_item = ""
				changed = true
		"study_globe_drop":
			if not bool(room_state.get("globe_dropped", false)):
				room_state["globe_dropped"] = true
				room_state["desk_drawer_unjammed"] = true
				changed = true
		"study_notebook":
			if not room_state["notebook_read"]:
				room_state["notebook_read"] = true
				changed = true
		"study_counterweight":
			if cat_id == "nyx" and room_state["books_cleared"] and not room_state["counterweight_freed"]:
				room_state["counterweight_freed"] = true
				room_state["door_unlocked"] = true
				changed = true
		"studio_chest_key_pickup":
			if cat_id == "nyx" and bool(room_state.get("books_cleared", false)) and not bool(room_state.get("studio_chest_key_taken", false)) and mouth_item.is_empty():
				room_state["studio_chest_key_taken"] = true
				mouth_item = "studio_chest_key"
				changed = true
		# --- STANZA 2 ESPANSIONE: Finestra Dual-2056, Libro-Leva/Mappamondo, Poltrona Rossa, Grata Aerea ---
		"r2_window_toggle":
			if cat_id == "sol":
				room_state["studio_window_open"] = not bool(room_state.get("studio_window_open", false))
				changed = true
		"r2_dry_item_pickup":
			if cat_id == "nyx" and not bool(room_state.get("studio_window_open", false)) and not bool(room_state.get("dry_shelf_item_found", false)) and not has_secret("dry_note"):
				room_state["dry_shelf_item_found"] = true
				record_secret("dry_note")
				changed = true
		"r2_wet_drawer":
			if cat_id == "nyx" and bool(room_state.get("studio_window_open", false)) and not bool(room_state.get("wet_drawer_opened", false)):
				room_state["wet_drawer_opened"] = true
				changed = true
		"r2_wet_item_pickup":
			if cat_id == "nyx" and bool(room_state.get("studio_window_open", false)) and bool(room_state.get("wet_drawer_opened", false)) and not bool(room_state.get("wet_drawer_item_found", false)) and not has_secret("wet_relic"):
				room_state["wet_drawer_item_found"] = true
				record_secret("wet_relic")
				changed = true
		"r2_book_lever":
			if cat_id == "sol" and not bool(room_state.get("book_lever_pulled", false)):
				room_state["book_lever_pulled"] = true
				room_state["globe_unlocked"] = true
				changed = true
		"r2_globe_gear_pickup":
			if bool(room_state.get("globe_unlocked", false)) and not bool(room_state.get("globe_gear_taken", false)):
				room_state["globe_gear_taken"] = true
				record_secret("globe_gear")
				if mouth_item.is_empty():
					mouth_item = "globe_gear"
				changed = true
		"r2_chair_scratch_past":
			if cat_id == "sol" and not bool(room_state.get("study_chair_scratched", false)):
				room_state["study_chair_scratched"] = true
				room_state["study_chair_past_item_found"] = true
				record_secret("chair_coin")
				changed = true
		"r2_chair_scratch_future":
			if cat_id == "nyx" and bool(room_state.get("study_chair_scratched", false)) and not bool(room_state.get("study_chair_memory_found", false)):
				room_state["study_chair_memory_found"] = true
				record_secret("study_chair_memory")
				changed = true
		"r2_air_vent":
			if cat_id == "nyx" and not air_vent_opened_global:
				air_vent_opened_global = true
				room_state["air_vent_opened"] = true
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
		# --- STANZA 3 ESPANSIONE: Rubinetto, Grata Stanza 4, Incudine Ghisa/Astuccio, Dispensa/Sottolavello, Passavivande ---
		"kitchen_faucet_toggle":
			if cat_id == "sol":
				room_state["kitchen_faucet_open"] = not bool(room_state.get("kitchen_faucet_open", false))
				changed = true
		"kitchen_grate_scratch":
			if cat_id == "nyx" and get_kitchen_water_route(room_state) == "grate" and not bool(room_state.get("kitchen_grate_opened", false)):
				room_state["kitchen_grate_opened"] = true
				room_state["door_unlocked"] = true
				changed = true
		"kitchen_anvil_push":
			if cat_id == "sol" and not bool(room_state.get("kitchen_anvil_placed", false)):
				room_state["kitchen_anvil_placed"] = true
				changed = true
		"kitchen_tin_case_push":
			if cat_id == "nyx" and not bool(room_state.get("kitchen_tin_case_cracked", false)):
				if bool(room_state.get("kitchen_anvil_placed", false)):
					room_state["kitchen_tin_case_cracked"] = true
					changed = true
				else:
					# Rimbalza sul pavimento senza rompersi: emettiamo comunque interaction_applied per l'animazione bounce senza soft-lock
					interaction_applied.emit(cat_id, "kitchen_tin_case_bounce")
					return false
		"kitchen_golden_needle_pickup":
			if bool(room_state.get("kitchen_tin_case_cracked", false)) and not bool(room_state.get("kitchen_golden_needle_taken", false)) and not has_secret("golden_needle"):
				room_state["kitchen_golden_needle_taken"] = true
				record_secret("golden_needle")
				if mouth_item.is_empty():
					mouth_item = "golden_needle"
				changed = true
		"r3_pantry_mesh":
			if cat_id == "sol" and not bool(room_state.get("pantry_mesh_scratched", false)):
				room_state["pantry_mesh_scratched"] = true
				changed = true
		"r3_pantry_secret_pickup":
			if bool(room_state.get("pantry_mesh_scratched", false)) and not bool(room_state.get("pantry_secret_taken", false)):
				room_state["pantry_secret_taken"] = true
				record_secret("pantry_cork_key")
				changed = true
		"r3_under_sink_door":
			if cat_id == "nyx" and not bool(room_state.get("under_sink_opened", false)):
				room_state["under_sink_opened"] = true
				changed = true
		"r3_under_sink_memory_pickup":
			if cat_id == "nyx" and bool(room_state.get("under_sink_opened", false)) and not bool(room_state.get("under_sink_memory_found", false)):
				room_state["under_sink_memory_found"] = true
				record_secret("under_sink_memory")
				changed = true
		"r3_high_memory_pickup":
			if cat_id == "nyx" and not bool(room_state.get("kitchen_high_memory_found", false)):
				room_state["kitchen_high_memory_found"] = true
				record_secret("kitchen_high_memory")
				changed = true
		"r3_studio_hatch", "r2_kitchen_hatch":
			if cat_id == "nyx" and not kitchen_studio_hatch_open:
				kitchen_studio_hatch_open = true
				changed = true

		# --- STANZA 4: LA SALA DA MUSICA ---
		"music_place_vinyl":
			if cat_id == "sol" and mouth_item == "parlor_vinyl" and not bool(room_state.get("music_vinyl_placed", false)):
				room_state["music_vinyl_placed"] = true
				mouth_item = ""
				changed = true
		"music_turntable_play":
			if cat_id == "sol" and bool(room_state.get("music_vinyl_placed", false)) and not bool(room_state.get("music_vinyl_started", false)):
				room_state["music_vinyl_started"] = true
				changed = true
		"music_piano_1956":
			if cat_id == "sol" and bool(room_state.get("music_vinyl_started", false)) and not bool(room_state.get("music_melody_played", false)):
				room_state["music_melody_played"] = true
				changed = true
		"music_piano_2056":
			if cat_id == "nyx" and bool(room_state.get("music_melody_played", false)) and not bool(room_state.get("music_echo_completed", false)):
				room_state["music_echo_completed"] = true
				room_state["door_unlocked"] = true
				changed = true

	if changed:
		_store_current_room_state()
		interaction_applied.emit(cat_id, target_id)
		state_updated.emit(room_state)
	return changed
