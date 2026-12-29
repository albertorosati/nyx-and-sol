class_name DailiesDirector
extends Node

## Regista deterministico in-game per la cattura automatica dei video dailies (--capture-dailies-video).
## Timeline fissa di 18.0s basata sul delta simulato in _physics_process: identica a 20 fps (opengl3) e 15 fps (vulkan).
## Guida Sol e Nyx tramite i reali sistemi di movimento, salto, Zampa ed Epoca attraverso tutte e 4 le stanze.

const TOTAL_DURATION: float = 18.0

var elapsed: float = 0.0
var world_move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false

var _jump_queued: bool = false
var _meow_queued: bool = false
var _era_queued: bool = false
var _fired_events: Dictionary = {}
var _finished: bool = false
var _world: Node = null
var _pending_check_room: String = ""
var _pending_check_frames: int = 0


static func is_dailies_mode() -> bool:
	return (
		OS.get_cmdline_args().has("--capture-dailies-video")
		or OS.get_cmdline_user_args().has("--capture-dailies-video")
	)


func setup(world_controller: Node) -> void:
	_world = world_controller
	elapsed = 0.0
	_fired_events.clear()
	_finished = false
	_pending_check_room = "room1"
	_pending_check_frames = 3
	world_move_vector = Vector2.ZERO
	is_sprinting = false


func _queue_room_check(room_id: String) -> void:
	_pending_check_room = room_id
	_pending_check_frames = 3


func _tick_room_check() -> bool:
	if _pending_check_room.is_empty():
		return true
	if _pending_check_frames > 0:
		_pending_check_frames -= 1
		return true
	var check_id := _pending_check_room
	_pending_check_room = ""
	if _world != null and _world.has_method("verify_room_integrity"):
		var ok: bool = bool(_world.call("verify_room_integrity", check_id, "dailies-video"))
		if not ok:
			push_error("[ANTI-BLACKOUT] Dailies interrotto: verifica fallita per %s." % check_id)
			_finished = true
			get_tree().quit(2)
			return false
	return true


func consume_jump() -> bool:
	var v: bool = _jump_queued
	_jump_queued = false
	return v


func consume_meow() -> bool:
	var v: bool = _meow_queued
	_meow_queued = false
	return v


func consume_era_switch() -> bool:
	var v: bool = _era_queued
	_era_queued = false
	return v


func _once(key: String) -> bool:
	if bool(_fired_events.get(key, false)):
		return false
	_fired_events[key] = true
	return true


func _get_active_cat_pos() -> Vector3:
	if _world != null and _world.has_method("get_active_cat_position"):
		return _world.call("get_active_cat_position") as Vector3
	return Vector3.ZERO


func _steer_towards(target_xz: Vector2, stop_dist: float = 0.28, sprint: bool = false) -> void:
	var cur := _get_active_cat_pos()
	var delta_v := Vector2(target_xz.x - cur.x, target_xz.y - cur.z)
	var dist := delta_v.length()
	if dist <= stop_dist:
		world_move_vector = Vector2.ZERO
		is_sprinting = false
	else:
		world_move_vector = delta_v / dist
		is_sprinting = sprint and dist > 0.85


func _physics_process(delta: float) -> void:
	if _finished:
		return
	if not _tick_room_check():
		return

	elapsed += delta
	world_move_vector = Vector2.ZERO
	is_sprinting = false

	# ==========================================================================
	# 1. STANZA 1 · IL SALOTTO (0.0s – 5.0s)
	# ==========================================================================
	if elapsed < 5.0:
		if elapsed < 2.65:
			# Sol corre verso il tavolino laterale, salta e spinge il vaso d'edera
			_steer_towards(Vector2(-4.45, 0.35), 0.30, true)
			if elapsed >= 0.72 and _once("r1_jump"):
				_jump_queued = true
			if elapsed >= 1.72 and _once("r1_paw"):
				_meow_queued = true
			if elapsed >= 2.25 and _once("r1_fallback_pitcher"):
				if not bool(GameState.room_state.get("water_spilled", false)):
					NetworkCoop.request_interaction("sol", "water_pitcher")
		else:
			if _once("r1_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# Nyx nel 2056 si avvicina al rampicante organico e al baule col lucchetto arrugginito
			_steer_towards(Vector2(-2.85, -0.85), 0.35, false)
			if elapsed >= 3.85 and _once("r1_nyx_paw"):
				_meow_queued = true

	# ==========================================================================
	# 2. STANZA 2 · LO STUDIO (5.0s – 9.0s)
	# ==========================================================================
	elif elapsed < 9.0:
		if _once("load_room2"):
			GameState.start_local_room("room2")
			_queue_room_check("room2")
		if elapsed < 7.05:
			# Sol corre verso la pila di libri che blocca la scala e la fa crollare
			_steer_towards(Vector2(-2.55, -2.45), 0.32, true)
			if elapsed >= 5.78 and _once("r2_jump"):
				_jump_queued = true
			if elapsed >= 6.35 and _once("r2_paw"):
				_meow_queued = true
			if elapsed >= 6.55 and _once("r2_fallback_books"):
				if not bool(GameState.room_state.get("books_cleared", false)):
					NetworkCoop.request_interaction("sol", "study_book_wedge")
		else:
			if _once("r2_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# Nyx nella luce lunare dello studio verso la scala spostata sul binario destro
			_steer_towards(Vector2(0.85, -0.65), 0.32, false)
			if elapsed >= 7.85 and _once("r2_nyx_jump"):
				_jump_queued = true

	# ==========================================================================
	# 3. STANZA 3 · LA CUCINA (9.0s – 13.5s)
	# ==========================================================================
	elif elapsed < 13.5:
		if _once("load_room3"):
			GameState.start_local_room("room3")
			_queue_room_check("room3")
		if elapsed < 11.30:
			# Sol gira attorno all'isola verso stufa/tavolo e spinge il barattolo di semi
			if elapsed < 9.95:
				_steer_towards(Vector2(-0.75, 1.35), 0.25, true)
			else:
				_steer_towards(Vector2(0.70, 0.38), 0.28, false)
			if elapsed >= 10.15 and _once("r3_jump"):
				_jump_queued = true
			if elapsed >= 10.72 and _once("r3_paw"):
				_meow_queued = true
			if elapsed >= 11.02 and _once("r3_fallback_seeds"):
				if not bool(GameState.room_state.get("kitchen_seeds_dropped", false)):
					NetworkCoop.request_interaction("sol", "kitchen_seeds_jar")
		else:
			if _once("r3_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# Nyx esplora la crescita organica bioluminescente e i riflessi della pozza nel 2056
			_steer_towards(Vector2(1.35, 0.45), 0.32, false)

	# ==========================================================================
	# 4. STANZA 4 · LA SALA DA MUSICA (13.5s – 18.0s)
	# ==========================================================================
	elif elapsed < TOTAL_DURATION:
		if _once("load_room4"):
			GameState.start_local_room("room4")
			_queue_room_check("room4")
		if elapsed < 15.85:
			# Sol avvia il vinile e salta sulla tastiera per suonare il motivo dorato di 4 note
			if elapsed >= 13.85 and _once("r4_turntable"):
				if not bool(GameState.room_state.get("music_vinyl_started", false)):
					NetworkCoop.request_interaction("sol", "music_turntable_play")
			if elapsed < 14.95:
				_steer_towards(Vector2(-3.05, 0.72), 0.26, true)
			else:
				_steer_towards(Vector2(-3.05, 0.34), 0.18, false)
			if elapsed >= 14.55 and _once("r4_jump_bench"):
				_jump_queued = true
			if elapsed >= 15.10 and _once("r4_jump_keys"):
				_jump_queued = true
			if elapsed >= 15.32 and _once("r4_paw_piano"):
				_meow_queued = true
				if not bool(GameState.room_state.get("music_melody_played", false)):
					NetworkCoop.request_interaction("sol", "music_piano_1956")
		else:
			if _once("r4_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# Chiusura poetica nel 2056 sull'eco lunare della tastiera e sulle spore
			_steer_towards(Vector2(-1.45, 0.95), 0.35, false)
			if elapsed >= 16.65 and _once("r4_nyx_note"):
				AudioEngine.play_piano_note(0.82, false)

	# ==========================================================================
	# 5. CHIUSURA PULITA (elapsed >= 18.0s)
	# ==========================================================================
	else:
		_finished = true
		world_move_vector = Vector2.ZERO
		is_sprinting = false
		get_tree().quit(0)
