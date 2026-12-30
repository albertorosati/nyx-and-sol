class_name DailiesDirector
extends Node

## Regista deterministico in-game per la cattura automatica dei video dailies (--capture-dailies-video).
## Timeline fissa di 46.0s basata sul delta simulato in _physics_process (~11-12s per stanza a 30 fps).
## Guida Sol e Nyx tramite i reali sistemi di movimento, salto, Zampa ed Epoca attraverso tutte e 4 le stanze,
## con veli di cross-dissolve tra le stanze (0.35s), carrellate morbide, close-up e fade-out audio+video finale (0.6s).

const TOTAL_DURATION: float = 46.0
const VEIL_DURATION: float = 0.35
const OUTRO_FADE_DURATION: float = 0.60

var elapsed: float = 0.0
var world_move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false

var _jump_queued: bool = false
var _meow_queued: bool = false
var _era_queued: bool = false
var _rest_queued: bool = false
var _snap_cam_pending: bool = false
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
	_jump_queued = false
	_meow_queued = false
	_era_queued = false
	_rest_queued = false
	_snap_cam_pending = true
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


func consume_rest() -> bool:
	var v: bool = _rest_queued
	_rest_queued = false
	return v


func get_veil_alpha() -> float:
	var alpha: float = 0.0
	var half_w: float = VEIL_DURATION * 0.5
	for cut_t in [11.5, 23.0, 34.0]:
		var dist: float = absf(elapsed - float(cut_t))
		if dist < half_w:
			var u: float = clampf(1.0 - (dist / half_w), 0.0, 1.0)
			alpha = maxf(alpha, u * u * (3.0 - 2.0 * u))
	var outro_start: float = TOTAL_DURATION - OUTRO_FADE_DURATION
	if elapsed >= outro_start:
		var ot: float = clampf((elapsed - outro_start) / OUTRO_FADE_DURATION, 0.0, 1.0)
		alpha = maxf(alpha, ot * ot * (3.0 - 2.0 * ot))
	return clampf(alpha, 0.0, 1.0)


func get_master_fade_linear() -> float:
	var outro_start: float = TOTAL_DURATION - OUTRO_FADE_DURATION
	if elapsed < outro_start:
		return 1.0
	var ot: float = clampf((elapsed - outro_start) / OUTRO_FADE_DURATION, 0.0, 1.0)
	return clampf(1.0 - (ot * ot * (3.0 - 2.0 * ot)), 0.0, 1.0)


func get_camera_override() -> Dictionary:
	var do_snap: bool = _snap_cam_pending
	_snap_cam_pending = false
	var target := Vector3.ZERO
	var blend: float = 0.0
	var zoom_scale: float = 1.0
	var pan_speed: float = 2.6

	# Stanza 1: respiro dolce su gomitolo, finestra e onda 2056
	if elapsed < 11.5:
		if elapsed < 3.0:
			target = Vector3(-0.35, 0.88, 0.35)
			blend = 0.42
			zoom_scale = 0.98
			pan_speed = 1.8
		elif elapsed < 6.0:
			target = Vector3(-3.35, 0.95, -0.35)
			blend = 0.48
			zoom_scale = 0.96
			pan_speed = 2.2
		else:
			var t1_fut: float = clampf((elapsed - 6.0) / 5.5, 0.0, 1.0)
			target = Vector3(0.45, 0.95, 0.55).lerp(Vector3(-2.45, 0.98, -0.95), t1_fut)
			blend = 0.55
			zoom_scale = 0.97
			pan_speed = 1.55

	# Stanza 2: carrellata lenta su orologio/poltrona -> scrivania/lampada smeraldo/librerie, poi focus su scala e Sol-eco
	elif elapsed < 23.0:
		if elapsed < 14.5:
			var t2_pan: float = clampf((elapsed - 11.5) / 3.0, 0.0, 1.0)
			var smooth_pan: float = t2_pan * t2_pan * (3.0 - 2.0 * t2_pan)
			target = Vector3(-3.75, 1.08, -0.15).lerp(Vector3(-0.10, 1.12, -1.65), smooth_pan)
			blend = 0.72
			zoom_scale = 0.97
			pan_speed = 1.65
		elif elapsed < 17.5:
			target = Vector3(-2.15, 1.06, -2.55)
			blend = 0.58
			zoom_scale = 0.95
			pan_speed = 2.1
		else:
			var t2_fut: float = clampf((elapsed - 17.5) / 5.5, 0.0, 1.0)
			target = Vector3(-1.35, 1.08, -2.15).lerp(Vector3(1.65, 1.10, -2.05), t2_fut)
			blend = 0.56
			zoom_scale = 0.96
			pan_speed = 1.5

	# Stanza 3: taglio netto su scacchiera/stufa/lavello -> isola & semi -> pozzanghera + rampa rampicanti
	elif elapsed < 34.0:
		if elapsed < 26.0:
			var t3_pan: float = clampf((elapsed - 23.0) / 3.0, 0.0, 1.0)
			target = Vector3(-1.55, 0.98, -1.05).lerp(Vector3(-0.20, 0.96, 0.35), t3_pan)
			blend = 0.56
			zoom_scale = 0.98
			pan_speed = 1.85
		elif elapsed < 28.5:
			target = Vector3(0.65, 0.92, -0.10)
			blend = 0.58
			zoom_scale = 0.93
			pan_speed = 2.1
		else:
			var t3_fut: float = clampf((elapsed - 28.5) / 5.5, 0.0, 1.0)
			target = Vector3(1.65, 0.88, 0.25).lerp(Vector3(3.15, 1.25, -1.45), t3_fut)
			blend = 0.58
			zoom_scale = 0.94
			pan_speed = 1.65

	# Stanza 4: giradischi/specchio -> close-up +22% su Sol ai tasti del piano -> zoom +20% su Nyx accoccolata in curl_rest
	else:
		if elapsed < 36.8:
			var t4_intro: float = clampf((elapsed - 34.0) / 2.8, 0.0, 1.0)
			target = Vector3(-3.35, 1.08, 1.45).lerp(Vector3(-2.75, 1.10, -0.25), t4_intro)
			blend = 0.58
			zoom_scale = 0.96
			pan_speed = 1.75
		elif elapsed < 40.0:
			# Close-up dolce (+22% circa) sui tasti bianchi mentre Sol cammina suonando nota per nota
			var z_in: float = clampf((elapsed - 36.8) / 0.85, 0.0, 1.0)
			var z_smooth: float = z_in * z_in * (3.0 - 2.0 * z_in)
			target = Vector3(-3.12, 1.12, 0.24)
			blend = 0.88 * z_smooth
			zoom_scale = lerpf(0.96, 0.81, z_smooth)
			pan_speed = 2.4
		elif elapsed < 42.3:
			var t4_fut: float = clampf((elapsed - 40.0) / 2.3, 0.0, 1.0)
			target = Vector3(-1.85, 0.98, 0.25).lerp(Vector3(-0.75, 0.65, 0.85), t4_fut)
			blend = 0.54
			zoom_scale = lerpf(0.86, 0.98, t4_fut)
			pan_speed = 1.75
		else:
			# Ultimi ~3.5s: zoom morbido +20% su Nyx in curl_rest sul tappeto davanti alla custodia del violoncello
			var t4_close: float = clampf((elapsed - 42.5) / 2.6, 0.0, 1.0)
			var c_smooth: float = t4_close * t4_close * (3.0 - 2.0 * t4_close)
			target = Vector3(-0.78, 0.42, 0.88)
			blend = lerpf(0.60, 0.90, c_smooth)
			zoom_scale = lerpf(0.98, 0.83, c_smooth)
			pan_speed = 1.45

	return {
		"active": true,
		"look_target": target,
		"look_blend": blend,
		"zoom_scale": zoom_scale,
		"pan_speed": pan_speed,
		"snap": do_snap,
	}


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
	# 1. STANZA 1 · IL SALOTTO (0.0s – 11.5s: 6.0s 1956 + 5.5s 2056)
	# ==========================================================================
	if elapsed < 11.5:
		if elapsed < 6.0:
			# 0.0–3.0s: inquadratura calma mentre Sol spinge il gomitolo sul tappeto lasciando la scia di filo 3D
			if elapsed < 1.55:
				_steer_towards(Vector2(-0.72, 2.15), 0.14, false)
			elif elapsed < 3.00:
				_steer_towards(Vector2(0.35, 1.30), 0.22, false)
			# 3.0–6.0s: Sol raggiunge il tavolino laterale e rovescia la brocca d'edera prima dell'onda 2056
			elif elapsed < 5.20:
				_steer_towards(Vector2(-4.85, -0.05), 0.28, true)
				if elapsed >= 3.85 and _once("r1_jump_table"):
					_jump_queued = true
				if elapsed >= 4.45 and _once("r1_paw_pitcher"):
					_meow_queued = true
				if elapsed >= 4.85 and _once("r1_fallback_pitcher"):
					if not bool(GameState.room_state.get("water_spilled", false)):
						NetworkCoop.request_interaction("sol", "water_pitcher")
			else:
				# Pausa di lettura fisica prima della transizione centrata
				world_move_vector = Vector2.ZERO
		else:
			if _once("r1_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# 6.0–11.5s: 5.5s completi nel 2056 con Nyx sul tappeto invecchiato tra gomitolo impolverato, funghi e rampicante
			if elapsed < 8.40:
				_steer_towards(Vector2(0.15, 0.95), 0.28, false)
			elif elapsed < 10.60:
				_steer_towards(Vector2(-2.75, -0.65), 0.30, false)
			else:
				world_move_vector = Vector2.ZERO
			if elapsed >= 9.30 and _once("r1_nyx_paw"):
				_meow_queued = true

	# ==========================================================================
	# 2. STANZA 2 · LO STUDIO (11.5s – 23.0s: 6.0s 1956 + 5.5s 2056)
	# ==========================================================================
	elif elapsed < 23.0:
		if _once("load_room2"):
			GameState.start_local_room("room2")
			_queue_room_check("room2")
			_snap_cam_pending = true
		if elapsed < 17.5:
			# 11.5–14.5s: passo calmo per apprezzare orologio a pendolo, poltrona, scrivania e 3 librerie
			if elapsed < 14.5:
				_steer_towards(Vector2(-1.10, 0.85), 0.26, false)
			# 14.5–17.5s: Sol raggiunge study_book_wedge (-2.68, -3.22), libera le rotelle e resta dritto in idle
			elif elapsed < 16.55:
				_steer_towards(Vector2(-2.65, -2.55), 0.26, true)
				if elapsed >= 15.25 and _once("r2_jump_books"):
					_jump_queued = true
				if elapsed >= 15.95 and _once("r2_paw_books"):
					_meow_queued = true
				if elapsed >= 16.25 and _once("r2_fallback_books"):
					if not bool(GameState.room_state.get("books_cleared", false)):
						NetworkCoop.request_interaction("sol", "study_book_wedge")
			else:
				world_move_vector = Vector2.ZERO
		else:
			if _once("r2_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# 17.5–23.0s: Nyx attraverso il tappeto notturno verso la scala scorrevole a destra; Sol-eco resta dritto vicino ai libri
			if elapsed < 22.10:
				_steer_towards(Vector2(2.68, -2.55), 0.28, false)
				if elapsed >= 20.65 and _once("r2_nyx_jump"):
					_jump_queued = true
			else:
				world_move_vector = Vector2.ZERO

	# ==========================================================================
	# 3. STANZA 3 · LA CUCINA (23.0s – 34.0s: 5.5s 1956 + 5.5s 2056)
	# ==========================================================================
	elif elapsed < 34.0:
		if _once("load_room3"):
			GameState.start_local_room("room3")
			_queue_room_check("room3")
			_snap_cam_pending = true
		if elapsed < 28.5:
			# 23.0–26.0s: lettura della scacchiera ammorbidita, stufa e lavello mentre Sol sale sull'isola centrale
			if elapsed < 24.30:
				_steer_towards(Vector2(-1.15, 1.75), 0.24, true)
				if elapsed >= 24.05 and _once("r3_jump_stool"):
					_jump_queued = true
			elif elapsed < 25.55:
				_steer_towards(Vector2(-0.35, 0.72), 0.24, false)
				if elapsed >= 24.75 and _once("r3_jump_island"):
					_jump_queued = true
			# 26.0–28.5s: Sol spinge il barattolo di semi dal bordo Est dell'isola
			elif elapsed < 27.60:
				_steer_towards(Vector2(0.68, 0.22), 0.22, false)
				if elapsed >= 26.55 and _once("r3_paw_seeds"):
					_meow_queued = true
				if elapsed >= 26.85 and _once("r3_fallback_seeds"):
					if not bool(GameState.room_state.get("kitchen_seeds_dropped", false)):
						NetworkCoop.request_interaction("sol", "kitchen_seeds_jar")
			else:
				world_move_vector = Vector2.ZERO
		else:
			if _once("r3_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# 28.5–34.0s: Nyx attraversa la pozzanghera lunare (1.88, -0.35) e sale i gradini della rampa vegetale bioluminescente
			if elapsed < 30.40:
				_steer_towards(Vector2(1.88, -0.35), 0.24, false)
			elif elapsed < 31.65:
				_steer_towards(Vector2(2.48, -0.82), 0.24, false)
				if elapsed >= 30.65 and _once("r3_nyx_vine1"):
					_jump_queued = true
			elif elapsed < 32.85:
				_steer_towards(Vector2(3.28, -1.32), 0.24, false)
				if elapsed >= 31.85 and _once("r3_nyx_vine2"):
					_jump_queued = true
			else:
				_steer_towards(Vector2(4.10, -1.82), 0.26, false)
				if elapsed >= 32.95 and _once("r3_nyx_vine3"):
					_jump_queued = true

	# ==========================================================================
	# 4. STANZA 4 · LA SALA DA MUSICA (34.0s – 46.0s: 6.0s 1956 + 6.0s 2056)
	# ==========================================================================
	elif elapsed < TOTAL_DURATION:
		if _once("load_room4"):
			GameState.start_local_room("room4")
			_queue_room_check("room4")
			_snap_cam_pending = true
		if elapsed < 40.0:
			# 34.0–37.0s: giradischi avviato, vista su specchio ovale/candele/cielo stellato, salita verso la panca
			if elapsed >= 34.55 and _once("r4_turntable"):
				if not bool(GameState.room_state.get("music_vinyl_started", false)):
					NetworkCoop.request_interaction("sol", "music_turntable_play")
			if elapsed < 36.85:
				_steer_towards(Vector2(-3.15, 1.08), 0.22, true)
				if elapsed >= 36.15 and _once("r4_jump_bench"):
					_jump_queued = true
			# 37.0–40.0s: close-up +22% su Sol che cammina lungo la tastiera suonando tasti reali nota per nota
			elif elapsed < 37.55:
				_steer_towards(Vector2(-3.88, 0.24), 0.16, false)
				if elapsed >= 36.95 and _once("r4_jump_keys"):
					_jump_queued = true
			else:
				_steer_towards(Vector2(-2.35, 0.24), 0.16, false)
			if elapsed >= 39.25 and _once("r4_paw_piano"):
				_meow_queued = true
				if not bool(GameState.room_state.get("music_melody_played", false)):
					NetworkCoop.request_interaction("sol", "music_piano_1956")
		else:
			if _once("r4_era_2056"):
				if GameState.active_cat != "nyx":
					_era_queued = true
			# 40.0–46.0s: fasci di luna piena, tasti eco accesi, Nyx raggiunge il tappeto davanti alla custodia violoncello e si accoccola in curl_rest
			if elapsed < 42.30:
				_steer_towards(Vector2(-0.85, 0.85), 0.26, false)
			else:
				world_move_vector = Vector2.ZERO
				if _once("r4_nyx_nap"):
					_rest_queued = true
			if elapsed >= 41.60 and _once("r4_nyx_note"):
				AudioEngine.play_piano_note(0.82, false)

	# ==========================================================================
	# 5. CHIUSURA PULITA DOPO IL FADE-OUT (elapsed >= 46.0s)
	# ==========================================================================
	else:
		_finished = true
		world_move_vector = Vector2.ZERO
		is_sprinting = false
		get_tree().quit(0)
