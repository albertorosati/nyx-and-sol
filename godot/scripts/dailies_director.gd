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
	var offset_scale := Vector3.ONE
	var pan_speed: float = 2.4

	# 1. STANZA 1 · IL SALOTTO (0.0s – 11.5s):
	# Dolly-in morbido (+24%) su focolare/gomitolo/tavolino -> brocca -> 2056 close-up su Nyx blu-notte sul tappeto
	if elapsed < 11.5:
		if elapsed < 3.2:
			var t1_in: float = clampf(elapsed / 2.6, 0.0, 1.0)
			var s1: float = t1_in * t1_in * (3.0 - 2.0 * t1_in)
			target = Vector3(-0.15, 0.84, 0.65).lerp(Vector3(0.68, 0.88, -0.58), s1)
			blend = lerpf(0.56, 0.84, s1)
			zoom_scale = lerpf(0.94, 0.72, s1)
			offset_scale = Vector3(1.0, lerpf(0.98, 0.84, s1), 1.0)
			pan_speed = 1.75
		elif elapsed < 6.0:
			var t1_mid: float = clampf((elapsed - 3.2) / 2.4, 0.0, 1.0)
			var s1m: float = t1_mid * t1_mid * (3.0 - 2.0 * t1_mid)
			target = Vector3(0.45, 0.90, -0.50).lerp(Vector3(-3.25, 0.96, -0.35), s1m)
			blend = 0.62
			zoom_scale = lerpf(0.74, 0.92, s1m)
			offset_scale = Vector3(1.0, lerpf(0.86, 0.96, s1m), 1.0)
			pan_speed = 2.1
		elif elapsed < 8.6:
			# 2056 apertura: onda temporale su Salotto in rovina, camino spento e pioggia oltre le tende
			var t1_f1: float = clampf((elapsed - 6.0) / 2.6, 0.0, 1.0)
			var s1f1: float = t1_f1 * t1_f1 * (3.0 - 2.0 * t1_f1)
			target = Vector3(0.55, 0.94, 0.42).lerp(Vector3(-0.65, 0.86, 0.10), s1f1)
			blend = lerpf(0.62, 0.76, s1f1)
			zoom_scale = lerpf(0.94, 0.84, s1f1)
			offset_scale = Vector3(1.0, 0.94, 1.0)
			pan_speed = 1.65
		else:
			# 2056 hero close-up: dolly-in intimo su Nyx blu-notte sul tappeto persiano leggibile verso l'edera bioluminescente
			var t1_f2: float = clampf((elapsed - 8.6) / 2.6, 0.0, 1.0)
			var s1f2: float = t1_f2 * t1_f2 * (3.0 - 2.0 * t1_f2)
			target = Vector3(-0.65, 0.86, 0.10).lerp(Vector3(-2.15, 0.78, -0.58), s1f2)
			blend = lerpf(0.76, 0.90, s1f2)
			zoom_scale = lerpf(0.84, 0.72, s1f2)
			offset_scale = Vector3(lerpf(1.0, 0.94, s1f2), lerpf(0.94, 0.84, s1f2), lerpf(1.0, 0.95, s1f2))
			pan_speed = 1.55

	# 2. STANZA 2 · LO STUDIO (11.5s – 23.0s):
	# Dolly diagonale bassa su poltrona, scrivania (calamaio/cono lampada) e librerie 9-toni -> 2056 hero close-up su Sol-eco in piedi
	elif elapsed < 23.0:
		if elapsed < 15.0:
			var t2_pan: float = clampf((elapsed - 11.5) / 3.5, 0.0, 1.0)
			var s2: float = t2_pan * t2_pan * (3.0 - 2.0 * t2_pan)
			target = Vector3(-2.55, 1.00, -0.25).lerp(Vector3(0.05, 1.12, -2.00), s2)
			blend = lerpf(0.74, 0.88, s2)
			zoom_scale = lerpf(0.94, 0.73, s2)
			offset_scale = Vector3(lerpf(1.06, 1.14, s2), lerpf(0.86, 0.76, s2), lerpf(0.96, 0.92, s2))
			pan_speed = 1.65
		elif elapsed < 17.5:
			var t2_mid: float = clampf((elapsed - 15.0) / 2.2, 0.0, 1.0)
			var s2m: float = t2_mid * t2_mid * (3.0 - 2.0 * t2_mid)
			target = Vector3(-2.05, 1.00, -2.35)
			blend = 0.66
			zoom_scale = lerpf(0.76, 0.90, s2m)
			offset_scale = Vector3(lerpf(1.12, 1.0, s2m), lerpf(0.78, 0.94, s2m), lerpf(0.92, 1.0, s2m))
			pan_speed = 2.0
		elif elapsed < 20.2:
			# 2056 hero close-up su Sol-eco in piedi sulle 4 zampe sul parquet pulito accanto ai libri
			var t2_f1: float = clampf((elapsed - 17.5) / 2.4, 0.0, 1.0)
			var s2f1: float = t2_f1 * t2_f1 * (3.0 - 2.0 * t2_f1)
			target = Vector3(-1.85, 0.90, -2.18).lerp(Vector3(-1.95, 0.72, -2.05), s2f1)
			blend = lerpf(0.70, 0.88, s2f1)
			zoom_scale = lerpf(0.88, 0.74, s2f1)
			offset_scale = Vector3(lerpf(1.02, 0.96, s2f1), lerpf(0.92, 0.82, s2f1), lerpf(0.98, 0.94, s2f1))
			pan_speed = 1.65
		else:
			# 2056 chiusura: carrellata verso destra seguendo Nyx fino alla scala scorrevole
			var t2_f2: float = clampf((elapsed - 20.2) / 2.8, 0.0, 1.0)
			var s2f2: float = t2_f2 * t2_f2 * (3.0 - 2.0 * t2_f2)
			target = Vector3(-1.60, 0.82, -2.05).lerp(Vector3(1.85, 1.06, -2.05), s2f2)
			blend = lerpf(0.82, 0.68, s2f2)
			zoom_scale = lerpf(0.74, 0.82, s2f2)
			offset_scale = Vector3(lerpf(0.96, 1.02, s2f2), lerpf(0.82, 0.90, s2f2), 0.96)
			pan_speed = 1.65

	# 3. STANZA 3 · LA CUCINA (23.0s – 34.0s):
	# Hero push-in su isola vissuta (tagliere/canovaccio) e riflesso braci stufa -> semi -> dolly-in su rampa rampicante organica 2056
	elif elapsed < 34.0:
		if elapsed < 26.2:
			var t3_pan: float = clampf((elapsed - 23.0) / 3.2, 0.0, 1.0)
			var s3: float = t3_pan * t3_pan * (3.0 - 2.0 * t3_pan)
			target = Vector3(-1.55, 0.92, -1.15).lerp(Vector3(-0.18, 0.88, 0.22), s3)
			blend = lerpf(0.68, 0.84, s3)
			zoom_scale = lerpf(0.94, 0.76, s3)
			offset_scale = Vector3(lerpf(1.0, 0.96, s3), lerpf(0.92, 0.84, s3), lerpf(0.98, 0.95, s3))
			pan_speed = 1.85
		elif elapsed < 28.5:
			target = Vector3(0.62, 0.88, -0.05)
			blend = 0.74
			zoom_scale = 0.80
			offset_scale = Vector3(0.98, 0.88, 0.98)
			pan_speed = 2.05
		else:
			# 2056: Stufa spenta senza vapore + dolly-in fluido (+30%) che segue Nyx sulla rampa vegetale organica curva
			var t3_fut: float = clampf((elapsed - 28.5) / 5.2, 0.0, 1.0)
			var s3f: float = t3_fut * t3_fut * (3.0 - 2.0 * t3_fut)
			target = Vector3(1.65, 0.84, 0.15).lerp(Vector3(3.38, 1.34, -1.42), s3f)
			blend = lerpf(0.66, 0.88, s3f)
			zoom_scale = lerpf(0.90, 0.70, s3f)
			offset_scale = Vector3(lerpf(1.0, 0.94, s3f), lerpf(0.94, 0.82, s3f), lerpf(1.0, 0.94, s3f))
			pan_speed = 1.7

	# 4. STANZA 4 · LA SALA DA MUSICA (34.0s – 46.0s):
	# Piano ravvicinato (+32%) su Sol sui tasti del pianoforte laccato -> 2056 luna/edera + close-up (+31%) su Nyx in curl_rest
	else:
		if elapsed < 36.6:
			var t4_intro: float = clampf((elapsed - 34.0) / 2.6, 0.0, 1.0)
			var s4i: float = t4_intro * t4_intro * (3.0 - 2.0 * t4_intro)
			target = Vector3(-3.35, 1.06, 1.35).lerp(Vector3(-2.95, 1.10, 0.05), s4i)
			blend = 0.64
			zoom_scale = lerpf(0.94, 0.84, s4i)
			offset_scale = Vector3(1.0, 0.94, 1.0)
			pan_speed = 1.8
		elif elapsed < 40.0:
			# Dolly-in ravvicinato (+32%) su Sol che cammina sui tasti avorio del pianoforte laccato con cielo stellato e tende di lino
			var z_in: float = clampf((elapsed - 36.6) / 1.25, 0.0, 1.0)
			var z_smooth: float = z_in * z_in * (3.0 - 2.0 * z_in)
			target = Vector3(-3.12, 1.10, 0.24)
			blend = lerpf(0.66, 0.92, z_smooth)
			zoom_scale = lerpf(0.84, 0.68, z_smooth)
			offset_scale = Vector3(lerpf(1.0, 0.94, z_smooth), lerpf(0.94, 0.84, z_smooth), lerpf(1.0, 0.94, z_smooth))
			pan_speed = 2.2
		elif elapsed < 42.4:
			var t4_fut: float = clampf((elapsed - 40.0) / 2.4, 0.0, 1.0)
			var s4f: float = t4_fut * t4_fut * (3.0 - 2.0 * t4_fut)
			target = Vector3(-2.05, 1.02, 0.15).lerp(Vector3(-0.78, 0.56, 0.86), s4f)
			blend = 0.62
			zoom_scale = lerpf(0.76, 0.90, s4f)
			offset_scale = Vector3(lerpf(0.95, 1.0, s4f), lerpf(0.86, 0.96, s4f), 0.96)
			pan_speed = 1.75
		else:
			# Ultimi ~3.6s: dolly-in lento (+31%) su Nyx acciambellata in curl_rest sul tappeto col suo rim argento-perla
			var t4_close: float = clampf((elapsed - 42.4) / 2.6, 0.0, 1.0)
			var c_smooth: float = t4_close * t4_close * (3.0 - 2.0 * t4_close)
			target = Vector3(-0.78, 0.38, 0.88)
			blend = lerpf(0.66, 0.94, c_smooth)
			zoom_scale = lerpf(0.90, 0.69, c_smooth)
			offset_scale = Vector3(lerpf(1.0, 0.92, c_smooth), lerpf(0.96, 0.82, c_smooth), lerpf(0.98, 0.94, c_smooth))
			pan_speed = 1.5

	return {
		"active": true,
		"look_target": target,
		"look_blend": blend,
		"zoom_scale": zoom_scale,
		"offset_scale": offset_scale,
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
			# 14.5–17.5s: Sol raggiunge study_book_wedge (-2.68, -3.22), libera le rotelle e si ferma dritto sul parquet pulito
			elif elapsed < 16.05:
				_steer_towards(Vector2(-2.35, -2.42), 0.24, true)
				if elapsed >= 15.65 and _once("r2_paw_books"):
					_meow_queued = true
				if elapsed >= 15.95 and _once("r2_fallback_books"):
					if not bool(GameState.room_state.get("books_cleared", false)):
						NetworkCoop.request_interaction("sol", "study_book_wedge")
			elif elapsed < 16.55:
				_steer_towards(Vector2(-2.02, -2.12), 0.18, false)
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
