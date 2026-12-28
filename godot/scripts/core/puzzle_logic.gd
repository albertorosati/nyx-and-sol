class_name PuzzleLogic
extends RefCounted

## Logica fisica spontanea + interazione Zampa (Q / touch) + prompt contestuali in-world
## per tutte e 4 le stanze di Nyx & Sol.
## Determina:
## - Collisione cerchio-rettangolo per i mobili solidi
## - Prossimità curiosa e azioni eseguibili (con etichetta breve 2-3 parole per il badge in-world)
## - Micro-messaggi concreti quando serve l'altra epoca o un prerequisito
## - Contatto spontaneo (graffio vicino a corde/nappe, spinta fisica, raccolta chiavi)


static func resolve_circle_rect(
	x: float,
	z: float,
	radius: float,
	rx: float,
	rz: float,
	rw: float,
	rd: float
) -> Dictionary:
	var half_w := rw * 0.5
	var half_d := rd * 0.5
	var cx := clampf(x, rx - half_w, rx + half_w)
	var cz := clampf(z, rz - half_d, rz + half_d)
	var dx := x - cx
	var dz := z - cz
	var dist_sq := dx * dx + dz * dz
	if dist_sq >= radius * radius:
		return {"x": x, "z": z, "hit": false}
	var dist := sqrt(dist_sq)
	if dist > 0.0001:
		var push := radius - dist
		return {"x": x + (dx / dist) * push, "z": z + (dz / dist) * push, "hit": true}
	var pen_x := half_w + radius - absf(x - rx)
	var pen_z := half_d + radius - absf(z - rz)
	if pen_x < pen_z:
		return {"x": x + (pen_x if x >= rx else -pen_x), "z": z, "hit": true}
	return {"x": x, "z": z + (pen_z if z >= rz else -pen_z), "hit": true}


static func _dist2d(ax: float, az: float, bx: float, bz: float) -> float:
	return Vector2(ax - bx, az - bz).length()


static func _push_alignment(
	cx: float,
	cz: float,
	tx: float,
	tz: float,
	ix: float,
	iz: float
) -> float:
	var iv := Vector2(ix, iz)
	if iv.length() < 0.08:
		return 0.0
	var tv := Vector2(tx - cx, tz - cz)
	if tv.length() < 0.001:
		return 1.0
	return iv.normalized().dot(tv.normalized())


static func find_proximity_interactable(
	state: Dictionary,
	cat_id: String,
	pos: Vector3
) -> Dictionary:
	var rid := String(state.get("room_id", "room1"))
	var best: Dictionary = {}
	var best_dist: float = INF

	var consider := func(id: String, wx: float, wy: float, wz: float, max_r: float, label: String, mode: String) -> void:
		var d := _dist2d(pos.x, pos.z, wx, wz)
		if d < max_r and d < best_dist:
			best_dist = d
			best = {
				"id": id,
				"world": Vector3(wx, wy, wz),
				"proximity": clampf(1.0 - d / max_r, 0.0, 1.0),
				"label": label,
				"mode": mode,
				"can_act": true,
			}

	match rid:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("water_spilled", false)) and pos.y >= 0.34:
					consider.call("water_pitcher", -5.45, 0.92, -0.18, 1.55, "Spingi vaso", "push")
				if not bool(state.get("chest_rope_cut", false)) and pos.y < 0.65:
					consider.call("chest_rope", 0.35, 0.62, 1.15, 1.95, "Taglia corda", "scratch")
			else:
				if bool(state.get("water_spilled", false)) and not bool(state.get("wooden_box_dropped", false)) and pos.y >= 1.55:
					consider.call("wooden_box", -5.70, 2.34, -1.42, 1.85, "Spingi scatola", "push")
				if bool(state.get("wooden_box_dropped", false)) and not bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.45:
					consider.call("brass_key_pickup", -3.62, 0.36, -0.92, 1.75, "Prendi chiave", "step")
				if bool(state.get("chest_rope_cut", false)) and bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.65:
					consider.call("chest_unlock", 0.35, 0.80, 1.15, 1.95, "Apri baule", "hold")
				if bool(state.get("chest_opened", false)) and not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.95:
					consider.call("door_key_pickup", 0.35, 0.92, 1.15, 1.95, "Prendi chiave", "step")
				if bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.55:
					consider.call("parlor_door_unlock", 0.0, 1.15, -4.48, 2.25, "Apri porta", "step")

		"room2":
			if cat_id == "sol":
				if not bool(state.get("rope_cut", false)) and pos.y < 0.65:
					consider.call("study_rope", -1.35, 0.72, -3.16, 1.85, "Taglia corda", "scratch")
				if not bool(state.get("red_book_dropped", false)) and pos.y >= 1.65:
					consider.call("study_red_book", 3.36, 2.38, -4.55, 1.85, "Spingi libro", "push")
			else:
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.65:
					consider.call("study_notebook", -3.36, 2.34, -4.55, 1.85, "Leggi quaderno", "hold")
				if bool(state.get("red_book_dropped", false)) and not bool(state.get("counterweight_freed", false)) and pos.y >= 1.65:
					consider.call("study_counterweight", 0.0, 2.40, -4.55, 1.95, "Libera peso", "push")

		"room3":
			if cat_id == "sol":
				if not bool(state.get("kitchen_seeds_dropped", false)) and pos.y >= 0.52:
					consider.call("kitchen_seeds_jar", 0.84, 1.12, 0.15, 1.70, "Spingi barattolo", "push")
			else:
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("kitchen_crank_pulled", false)) and pos.y >= 1.68:
					consider.call("kitchen_pantry_crank", 5.22, 2.42, -2.65, 1.85, "Tira manovella", "push")

		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_curtain_dropped", false)) and pos.y < 0.78:
					consider.call("music_tassel", -5.54, 0.82, 0.54, 1.95, "Tira nappa", "scratch")
				if not bool(state.get("music_metronome_wedged", false)) and pos.y >= 0.65:
					consider.call("music_metronome", -2.62, 1.42, -0.36, 1.80, "Spingi metronomo", "push")
			else:
				if bool(state.get("music_metronome_wedged", false)) and not bool(state.get("has_music_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y >= 0.65:
					consider.call("music_key_pickup", -3.26, 1.32, -1.20, 1.85, "Prendi chiave", "step")
				if bool(state.get("has_music_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.55:
					consider.call("music_door_unlock", 5.56, 1.15, -0.85, 2.35, "Apri porta", "step")

	return best


static func find_context_prompt(
	state: Dictionary,
	cat_id: String,
	pos: Vector3
) -> Dictionary:
	# 1) Prima priorità: oggetto enigma subito azionabile
	var active := find_proximity_interactable(state, cat_id, pos)
	if not active.is_empty():
		return active

	# 2) Seconda priorità: breve guida concreta per prerequisiti, salto o altra epoca
	var rid := String(state.get("room_id", "room1"))
	var best: Dictionary = {}
	var best_dist: float = INF

	var consider_hint := func(id: String, wx: float, wy: float, wz: float, max_r: float, label: String, whisper: String) -> void:
		var d := _dist2d(pos.x, pos.z, wx, wz)
		if d < max_r and d < best_dist:
			best_dist = d
			best = {
				"id": id,
				"world": Vector3(wx, wy, wz),
				"proximity": clampf(1.0 - d / max_r, 0.0, 1.0),
				"label": label,
				"whisper": whisper,
				"can_act": false,
				"mode": "hint",
			}

	match rid:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("water_spilled", false)) and pos.y < 0.34:
					consider_hint.call("hint_pot_jump", -5.45, 1.05, -0.18, 2.1, "Salta sul tavolino", "Salta sul tavolino per spingere il vaso sulla crepa.")
				if bool(state.get("chest_rope_cut", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.65:
					consider_hint.call("hint_chest_nyx", 0.35, 0.92, 1.15, 1.85, "Serve la chiave (2056)", "La corda è recisa: la chiave del baule è nel 2056.")
				if not bool(state.get("door_unlocked", false)) and pos.y < 0.55:
					consider_hint.call("hint_door_r1", 0.0, 1.25, -4.48, 1.95, "Chiusa a chiave", "La doppia porta è chiusa: cerca la chiave nel baule.")
			else:
				if not bool(state.get("water_spilled", false)):
					consider_hint.call("hint_vine_1956", -5.54, 0.65, -0.78, 2.1, "Troppo in alto (1956)", "Troppo in alto: rovescia il vaso sulla crepa nel 1956.")
				if not bool(state.get("chest_rope_cut", false)) and pos.y < 0.65:
					consider_hint.call("hint_rope_1956", 0.35, 0.88, 1.15, 1.95, "Legato da una corda", "La corda è troppo stretta: falla tagliare a Sol nel 1956.")
				elif bool(state.get("chest_rope_cut", false)) and not bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.65:
					consider_hint.call("hint_need_brass", 0.35, 0.88, 1.15, 1.95, "Serve chiave d'ottone", "Il baule è chiuso: spingi la scatola in cima alla libreria.")
				if not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.55:
					consider_hint.call("hint_door_r1_nyx", 0.0, 1.25, -4.48, 1.95, "Serve chiave di ferro", "La porta è chiusa: la chiave è dentro il baule.")

		"room2":
			if cat_id == "sol":
				if bool(state.get("rope_cut", false)) and not bool(state.get("red_book_dropped", false)) and pos.y < 0.75:
					consider_hint.call("hint_climb_ladder", 3.36, 1.18, -3.45, 2.0, "Sali la scala", "Sali la scala a destra per raggiungere il libro rosso.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r2_sol", 5.58, 1.25, -1.65, 1.95, "Bloccata dal contrappeso", "La porta è bloccata: sblocca il contrappeso nel 2056.")
			else:
				if not bool(state.get("red_book_dropped", false)) and pos.y >= 1.65:
					consider_hint.call("hint_cw_blocked", 0.0, 2.40, -4.55, 2.0, "Bloccato dal libro (1956)", "Il meccanismo è incastrato: spingi il libro rosso nel 1956.")
				if not bool(state.get("rope_cut", false)) and pos.y < 0.75:
					consider_hint.call("hint_ladder_locked", -1.35, 0.80, -3.16, 1.95, "Scala bloccata (1956)", "La scala è legata: fai tagliare la corda a Sol nel 1956.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r2_nyx", 5.58, 1.25, -1.65, 1.95, "Serve il contrappeso", "Libera il contrappeso in cima alla libreria centrale.")

		"room3":
			if cat_id == "sol":
				if not bool(state.get("kitchen_seeds_dropped", false)) and pos.y < 0.52:
					consider_hint.call("hint_jar_jump", 0.84, 1.12, 0.15, 2.15, "Salta sul tavolo", "Sali sullo sgabello e sul tavolo per spingere il barattolo di semi.")
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_seeds_2056", 1.88, 0.55, -0.35, 2.0, "Guarda nel 2056", "I semi sono nella pozza: passa al 2056 per vedere cosa è cresciuto!")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r3_sol", 5.56, 1.25, 1.85, 2.0, "Catenaccio in alto", "Il catenaccio della porta è collegato alla dispensa in alto.")
			else:
				if not bool(state.get("kitchen_seeds_dropped", false)):
					consider_hint.call("hint_puddle_1956", 1.88, 0.55, -0.35, 2.2, "Pozza d'acqua (1956)", "Qui cade la pioggia: servono dei semi dal tavolo del 1956.")
					consider_hint.call("hint_pantry_high", 4.65, 1.45, -2.25, 2.2, "Troppo in alto (1956)", "La dispensa è troppo alta: fai crescere una pianta dal 1956.")
				elif not bool(state.get("kitchen_crank_pulled", false)) and pos.y < 1.50:
					consider_hint.call("hint_climb_vine", 2.48, 0.95, -0.82, 2.0, "Sali sul rampicante", "Arrampicati sui rami luminosi fino in cima alla dispensa!")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r3_nyx", 5.56, 1.25, 1.85, 2.0, "Bloccata dal catenaccio", "Tira la manovella d'ottone in cima alla dispensa destra.")

		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_metronome_wedged", false)) and pos.y < 0.65:
					consider_hint.call("hint_piano_jump", -3.15, 1.15, 0.65, 1.85, "Salta sul pianoforte", "Sali sulla panca e poi sui tasti per raggiungere il metronomo.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r4_sol", 5.56, 1.25, -0.85, 1.95, "Chiusa a chiave", "La chiave è dentro il pianoforte: serve Nyx nel 2056.")
			else:
				if not bool(state.get("music_curtain_dropped", false)) and pos.y < 0.55:
					consider_hint.call("hint_curtain_1956", -3.15, 0.85, 1.08, 2.0, "Panca crollata (1956)", "La panca è marcia: fai cadere la tenda di velluto nel 1956.")
				if bool(state.get("music_curtain_dropped", false)) and not bool(state.get("music_metronome_wedged", false)) and pos.y >= 0.70:
					consider_hint.call("hint_lid_closed", -2.95, 1.35, -0.65, 2.0, "Coperchio chiuso (1956)", "Il coperchio è chiuso: bloccalo col metronomo nel 1956.")
				if not bool(state.get("has_music_key", false)) and not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_r4_nyx", 5.56, 1.25, -0.85, 1.95, "Serve la chiave", "Raccogli la chiave d'ottone dentro il pianoforte.")

	return best


static func evaluate_spontaneous_contact(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	input_dir: Vector2,
	speed: float,
	just_landed: bool
) -> Dictionary:
	var rid := String(state.get("room_id", "room1"))
	var ix := input_dir.x
	var iz := input_dir.y

	match rid:
		"room1":
			if cat_id == "sol":
				# Vaso di terracotta sul tavolino: camminarci contro o atterrarci accanto
				if not bool(state.get("water_spilled", false)) and pos.y >= 0.36:
					var d_pot := _dist2d(pos.x, pos.z, -5.45, -0.18)
					if d_pot < 0.85 and (just_landed or speed > 0.35 or _push_alignment(pos.x, pos.z, -5.45, -0.18, ix, iz) > 0.25):
						return {"id": "water_pitcher", "mode": "push", "required_sec": 0.20}
				# Corda del baule: breve sosta accanto per graffiarla
				if not bool(state.get("chest_rope_cut", false)) and pos.y < 0.45:
					var d_rope := _dist2d(pos.x, pos.z, 0.35, 1.15)
					if d_rope < 1.25:
						return {"id": "chest_rope", "mode": "scratch", "required_sec": 0.75}
			else:
				# Scatola in cima alla libreria
				if bool(state.get("water_spilled", false)) and not bool(state.get("wooden_box_dropped", false)) and pos.y >= 1.78:
					if _dist2d(pos.x, pos.z, -5.70, -1.42) < 1.08 and (speed > 0.25 or just_landed):
						return {"id": "wooden_box", "mode": "push", "required_sec": 0.22}
				# Chiave d'ottone a terra
				if bool(state.get("wooden_box_dropped", false)) and not bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.40:
					if _dist2d(pos.x, pos.z, -3.62, -0.92) < 0.90:
						return {"id": "brass_key_pickup", "mode": "step", "required_sec": 0.05, "immediate": true}
				# Sblocca baule con chiave in bocca
				if bool(state.get("chest_rope_cut", false)) and bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)) and pos.y < 0.55:
					if _dist2d(pos.x, pos.z, 0.35, 1.15) < 1.28:
						return {"id": "chest_unlock", "mode": "hold", "required_sec": 0.30}
				# Chiave di ferro dal baule aperto
				if bool(state.get("chest_opened", false)) and not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)):
					if _dist2d(pos.x, pos.z, 0.35, 1.15) < 1.28:
						return {"id": "door_key_pickup", "mode": "step", "required_sec": 0.12, "immediate": true}
				# Doppia porta Nord
				if bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.45:
					if _dist2d(pos.x, pos.z, 0.0, -4.48) < 1.38:
						return {"id": "parlor_door_unlock", "mode": "step", "required_sec": 0.15}

		"room2":
			if cat_id == "sol":
				if not bool(state.get("rope_cut", false)) and pos.y < 0.55:
					if _dist2d(pos.x, pos.z, -1.35, -3.16) < 1.08:
						return {"id": "study_rope", "mode": "scratch", "required_sec": 0.75}
				if not bool(state.get("red_book_dropped", false)) and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, 3.36, -4.55) < 1.05 and (speed > 0.25 or just_landed):
						return {"id": "study_red_book", "mode": "push", "required_sec": 0.22}
			else:
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, -3.36, -4.55) < 1.05:
						return {"id": "study_notebook", "mode": "hold", "required_sec": 0.35}
				if bool(state.get("red_book_dropped", false)) and not bool(state.get("counterweight_freed", false)) and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, 0.0, -4.55) < 1.12:
						return {"id": "study_counterweight", "mode": "push", "required_sec": 0.30}

		"room3":
			if cat_id == "sol":
				# Barattolo di semi/ghiande sul bordo Est del tavolo centrale
				if not bool(state.get("kitchen_seeds_dropped", false)) and pos.y >= 0.58:
					var d_jar := _dist2d(pos.x, pos.z, 0.84, 0.15)
					if d_jar < 0.92 and (just_landed or speed > 0.28 or _push_alignment(pos.x, pos.z, 0.84, 0.15, ix, iz) > 0.20):
						return {"id": "kitchen_seeds_jar", "mode": "push", "required_sec": 0.20}
			else:
				# Manovella/contrappeso d'ottone in cima alla dispensa alta destra
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("kitchen_crank_pulled", false)) and pos.y >= 1.78:
					if _dist2d(pos.x, pos.z, 5.22, -2.65) < 1.12 and (speed > 0.20 or just_landed):
						return {"id": "kitchen_pantry_crank", "mode": "push", "required_sec": 0.25}

		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_curtain_dropped", false)) and pos.y < 0.65:
					if _dist2d(pos.x, pos.z, -5.54, 0.54) < 1.12:
						return {"id": "music_tassel", "mode": "scratch", "required_sec": 0.75}
				if not bool(state.get("music_metronome_wedged", false)) and pos.y >= 0.78:
					var d_m := _dist2d(pos.x, pos.z, -2.62, -0.36)
					if d_m < 1.02 and (speed > 0.20 or just_landed or _push_alignment(pos.x, pos.z, -2.62, -0.36, ix, iz) > 0.18):
						return {"id": "music_metronome", "mode": "push", "required_sec": 0.25}
			else:
				if bool(state.get("music_metronome_wedged", false)) and not bool(state.get("has_music_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y >= 0.85:
					if _dist2d(pos.x, pos.z, -3.26, -1.20) < 0.98:
						return {"id": "music_key_pickup", "mode": "step", "required_sec": 0.08, "immediate": true}
				if bool(state.get("has_music_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.45:
					if absf(pos.z - -0.85) < 1.36 and pos.x >= 4.18:
						return {"id": "music_door_unlock", "mode": "step", "required_sec": 0.15}

	return {}


static func get_next_required_step(state: Dictionary) -> Dictionary:
	# Restituisce il singolo prossimo passo dell'enigma (id signifier, epoca/gatto richiesto, posizione)
	# usato dal sistema di hint diegetico morbido dopo 36s di inattivita'.
	if bool(state.get("door_unlocked", false)):
		return {}
	var rid := String(state.get("room_id", "room1"))
	match rid:
		"room1":
			if not bool(state.get("water_spilled", false)):
				return {"id": "water_pitcher", "cat": "sol", "world": Vector3(-5.45, 0.92, -0.18)}
			if not bool(state.get("wooden_box_dropped", false)):
				return {"id": "wooden_box", "cat": "nyx", "world": Vector3(-5.70, 2.34, -1.42)}
			if not bool(state.get("has_chest_key", false)) and not bool(state.get("chest_opened", false)):
				return {"id": "brass_key_pickup", "cat": "nyx", "world": Vector3(-3.62, 0.36, -0.92)}
			if not bool(state.get("chest_rope_cut", false)):
				return {"id": "chest_rope", "cat": "sol", "world": Vector3(0.35, 0.62, 1.15)}
			if not bool(state.get("chest_opened", false)):
				return {"id": "chest_unlock", "cat": "nyx", "world": Vector3(0.35, 0.80, 1.15)}
			if not bool(state.get("has_door_key", false)):
				return {"id": "door_key_pickup", "cat": "nyx", "world": Vector3(0.35, 0.92, 1.15)}
			return {"id": "parlor_door_unlock", "cat": "nyx", "world": Vector3(0.0, 1.15, -4.48)}
		"room2":
			if not bool(state.get("rope_cut", false)):
				return {"id": "study_rope", "cat": "sol", "world": Vector3(-1.35, 0.72, -3.16)}
			if not bool(state.get("red_book_dropped", false)):
				return {"id": "study_red_book", "cat": "sol", "world": Vector3(3.36, 2.38, -4.55)}
			return {"id": "study_counterweight", "cat": "nyx", "world": Vector3(0.0, 2.40, -4.55)}
		"room3":
			if not bool(state.get("kitchen_seeds_dropped", false)):
				return {"id": "kitchen_seeds_jar", "cat": "sol", "world": Vector3(0.84, 1.12, 0.15)}
			return {"id": "kitchen_pantry_crank", "cat": "nyx", "world": Vector3(5.22, 2.42, -2.65)}
		"room4":
			if not bool(state.get("music_curtain_dropped", false)):
				return {"id": "music_tassel", "cat": "sol", "world": Vector3(-5.54, 0.82, 0.54)}
			if not bool(state.get("music_metronome_wedged", false)):
				return {"id": "music_metronome", "cat": "sol", "world": Vector3(-2.62, 1.42, -0.36)}
			if not bool(state.get("has_music_key", false)):
				return {"id": "music_key_pickup", "cat": "nyx", "world": Vector3(-3.26, 1.32, -1.20)}
			return {"id": "music_door_unlock", "cat": "nyx", "world": Vector3(5.56, 1.15, -0.85)}
	return {}

