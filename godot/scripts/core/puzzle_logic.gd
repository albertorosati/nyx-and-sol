class_name PuzzleLogic
extends RefCounted

## Logica pura degli enigmi cross-era per tutte e 4 le stanze di Nyx & Sol.
## Catene fisiche e musicali "gatto + tempo" senza corde:
## - Stanza 1: vaso d'edera (1956) -> rampicante 2056 -> busto di bronzo spezza lucchetto arrugginito -> chiave porta
## - Stanza 2: pila di libri sblocca scala su binario d'ottone (1956) -> Nyx sale a destra (2056) -> contrappeso apre porta
## - Stanza 3: barattolo di semi (1956) -> rampicante 2056 -> chiavistello/manovella dispensa apre porta
## - Stanza 4: giradischi + motivo al pianoforte (1956) -> eco lunare sui tasti (2056) completa l'accordo e apre la porta finale

const INTERACT_REACH: float = 2.05


static func resolve_circle_rect(
	cx: float,
	cz: float,
	radius: float,
	rx: float,
	rz: float,
	rw: float,
	rd: float
) -> Dictionary:
	var hx := rw * 0.5
	var hz := rd * 0.5
	var closest_x := clampf(cx, rx - hx, rx + hx)
	var closest_z := clampf(cz, rz - hz, rz + hz)
	var dx := cx - closest_x
	var dz := cz - closest_z
	var dist_sq := dx * dx + dz * dz
	if dist_sq >= radius * radius:
		return {"hit": false, "x": cx, "z": cz}
	if dist_sq > 0.000001:
		var dist := sqrt(dist_sq)
		var push := radius - dist
		return {
			"hit": true,
			"x": cx + (dx / dist) * push,
			"z": cz + (dz / dist) * push,
		}
	var pen_x := hx - absf(cx - rx)
	var pen_z := hz - absf(cz - rz)
	if pen_x < pen_z:
		var sx := 1.0 if cx >= rx else -1.0
		return {"hit": true, "x": rx + sx * (hx + radius), "z": cz}
	var sz := 1.0 if cz >= rz else -1.0
	return {"hit": true, "x": cx, "z": rz + sz * (hz + radius)}


static func is_near_exit_door(room_id: String, pos: Vector3) -> bool:
	match room_id:
		"room1":
			return Vector2(pos.x - 0.0, pos.z - (-4.75)).length() < 1.95
		"room2":
			return Vector2(pos.x - 5.58, pos.z - (-1.65)).length() < 1.95
		"room3":
			return Vector2(pos.x - 5.56, pos.z - (-0.80)).length() < 1.95
		"room4":
			return Vector2(pos.x - 5.56, pos.z - (-0.85)).length() < 1.95
	return false


static func get_door_world_pos(room_id: String) -> Vector3:
	match room_id:
		"room1":
			return Vector3(0.0, 1.0, -5.05)
		"room2":
			return Vector3(5.85, 1.0, -1.65)
		"room3":
			return Vector3(5.85, 1.0, -0.80)
		"room4":
			return Vector3(5.85, 1.0, -0.85)
	return Vector3.ZERO


static func get_room_objective_text(room_id: String, state: Dictionary) -> String:
	if bool(state.get("door_unlocked", false)):
		return "La porta è aperta! Avvicinati per proseguire."
	match room_id:
		"room1":
			if not bool(state.get("water_spilled", false)):
				return "Sol (1956): spingi il vaso sul tavolino per far crescere il rampicante."
			if not bool(state.get("bronze_statue_dropped", false)):
				return "Nyx (2056): sali il rampicante e spingi il busto di bronzo sul lucchetto arrugginito."
			if not bool(state.get("has_door_key", false)):
				return "Nyx (2056): raccogli la chiave d'ottone nel baule spalancato."
			return "Nyx (2056): porta la chiave alla doppia porta a Nord."
		"room2":
			if not bool(state.get("books_cleared", false)):
				return "Sol (1956): sposta la pila di libri che blocca la scala sul binario."
			if not bool(state.get("counterweight_freed", false)):
				return "Nyx (2056): sali la scala a destra e libera il contrappeso dell'orologio."
			return "La porta dello Studio è aperta!"
		"room3":
			if not bool(state.get("kitchen_seeds_dropped", false)):
				return "Sol (1956): fai cadere il barattolo di semi dall'isola verso la pozzanghera."
			if not bool(state.get("kitchen_crank_pulled", false)):
				return "Nyx (2056): arrampicati sui rampicanti e sblocca il chiavistello sulla dispensa."
			return "La porta della Cucina è aperta!"
		"room4":
			if not bool(state.get("music_vinyl_started", false)):
				return "Sol (1956): avvia il giradischi sul mobile a sinistra."
			if not bool(state.get("music_melody_played", false)):
				return "Sol (1956): sali sul pianoforte e suona il motivo sui tasti illuminati."
			if not bool(state.get("music_echo_completed", false)):
				return "Nyx (2056): sali sul pianoforte e rispondi all'eco lunare sui tasti."
			return "L'accordo risuona tra i secoli! Avvicinati alla porta finale."
	return ""


static func find_proximity_interactable(
	state: Dictionary,
	cat_id: String,
	pos: Vector3
) -> Dictionary:
	var room_id := String(state.get("room_id", "room1"))
	var acc: Dictionary = {"best": {}, "best_d": 999.0}

	var consider := func(id: String, x: float, y: float, z: float, reach: float, label: String, action_type: String = "paw") -> void:
		var d := Vector2(pos.x - x, pos.z - z).length()
		if d < reach and d < float(acc["best_d"]):
			acc["best_d"] = d
			acc["best"] = {
				"id": id,
				"world": Vector3(x, y, z),
				"label": label,
				"mode": action_type,
				"action_type": action_type,
				"can_act": true,
			}

	match room_id:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("water_spilled", false)):
					consider.call("water_pitcher", -5.45, 0.72, -0.18, 1.95, "Spingi vaso", "push")
			else:
				if bool(state.get("water_spilled", false)) and not bool(state.get("bronze_statue_dropped", false)) and pos.y >= 1.65:
					consider.call("bronze_statue", -5.54, 2.28, -1.38, 1.95, "Spingi busto", "push")
				if bool(state.get("chest_opened", false)) and not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 1.15:
					consider.call("door_key_pickup", -3.76, 0.74, -1.38, 1.95, "Prendi chiave", "pickup")
				if bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)):
					consider.call("parlor_door_unlock", 0.0, 1.15, -4.95, 2.15, "Apri porta", "unlock")
		"room2":
			if cat_id == "sol":
				if not bool(state.get("books_cleared", false)) and pos.y < 0.65:
					consider.call("study_book_wedge", -2.68, 0.34, -3.22, 1.95, "Sposta i libri", "push")
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.75:
					consider.call("study_notebook", -3.36, 2.12, -4.55, 1.85, "Leggi quaderno", "inspect")
			else:
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.75:
					consider.call("study_notebook", -3.36, 2.12, -4.55, 1.85, "Leggi quaderno", "inspect")
				if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)) and pos.y >= 1.75:
					consider.call("study_counterweight", 3.36, 2.34, -4.55, 2.05, "Sblocca contrappeso", "push")
		"room3":
			if cat_id == "sol":
				if not bool(state.get("kitchen_seeds_dropped", false)):
					consider.call("kitchen_seeds_jar", 0.28, 0.96, -0.35, 1.95, "Spingi semi", "push")
			else:
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("kitchen_crank_pulled", false)) and pos.y >= 1.75:
					consider.call("kitchen_pantry_crank", 5.22, 2.32, -2.65, 2.05, "Sblocca dispensa", "push")
		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_vinyl_started", false)) and pos.y < 1.15:
					consider.call("music_turntable_play", -5.48, 0.92, 2.52, 2.05, "Avvia giradischi", "paw")
				if bool(state.get("music_vinyl_started", false)) and not bool(state.get("music_melody_played", false)) and pos.y >= 0.78:
					consider.call("music_piano_1956", -3.15, 1.06, 0.10, 1.95, "Suona il motivo", "paw")
			else:
				if bool(state.get("music_melody_played", false)) and not bool(state.get("music_echo_completed", false)) and pos.y >= 0.78:
					consider.call("music_piano_2056", -3.15, 1.06, 0.10, 1.95, "Completa l'accordo", "paw")

	return acc["best"] as Dictionary


static func find_context_prompt(
	state: Dictionary,
	cat_id: String,
	pos: Vector3
) -> Dictionary:
	## Ritorna l'interazione attiva se disponibile, oppure un suggerimento contestuale bloccato (can_act = false)
	## con sussurro poetico di 1 riga quando il gatto ispeziona un oggetto bloccato/dell'altra epoca.
	var active := find_proximity_interactable(state, cat_id, pos)
	if not active.is_empty():
		return active

	var room_id := String(state.get("room_id", "room1"))
	var acc: Dictionary = {"best": {}, "best_d": 999.0}
	var consider_hint := func(id: String, x: float, y: float, z: float, reach: float, label: String, _whisper: String) -> void:
		var d := Vector2(pos.x - x, pos.z - z).length()
		if d < reach and d < float(acc["best_d"]):
			acc["best_d"] = d
			acc["best"] = {
				"id": id,
				"world": Vector3(x, y, z),
				"label": label,
				"whisper": "",
				"action_type": "blocked",
				"can_act": false,
			}

	match room_id:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("chest_opened", false)) and pos.y < 0.95:
					consider_hint.call("hint_chest_padlock_1956", -3.34, 0.52, -1.38, 1.95, "Lucchetto chiuso", "Troppo pesante e chiuso a chiave... forse il tempo lo indebolirà.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_locked", 0.0, 1.15, -4.95, 2.05, "Porta chiusa", "La porta è chiusa a chiave: forse nel baule c'è quel che cerchi.")
			else:
				if not bool(state.get("water_spilled", false)):
					consider_hint.call("hint_vine_dry", -5.45, 0.72, -0.55, 1.95, "Crepa asciutta (1956)", "La crepa è secca: fai spingere il vaso a Sol nel 1956.")
				if not bool(state.get("chest_opened", false)) and pos.y < 0.95:
					consider_hint.call("hint_chest_padlock_2056", -3.34, 0.52, -1.38, 1.95, "Lucchetto arrugginito", "Il lucchetto è ormai marcio: servirebbe un peso dall'alto per spezzarlo.")
				if not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_key_needed", 0.0, 1.15, -4.95, 2.05, "Serve la chiave", "La porta è chiusa: la chiave è custodita nel baule.")
		"room2":
			if cat_id == "sol":
				if not bool(state.get("books_cleared", false)) and pos.y < 0.65:
					consider_hint.call("hint_ladder_blocked_1956", -3.36, 0.75, -3.55, 1.85, "Bloccata dai libri", "Le rotelle della scala sono bloccate da quella pila di libri.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_study_door", 5.65, 1.15, -1.65, 2.0, "Porta chiusa", "Il meccanismo della porta è collegato al contrappeso in alto a destra.")
			else:
				if not bool(state.get("books_cleared", false)) and pos.y < 0.85:
					consider_hint.call("hint_ladder_blocked_2056", -3.15, 0.78, -3.45, 2.05, "Scala bloccata (1956)", "La scala è bloccata a sinistra: fai spostare i libri a Sol nel 1956.")
				if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)) and pos.y < 1.25:
					consider_hint.call("hint_climb_ladder_nyx", 3.36, 1.18, -3.45, 2.0, "Sali la scala", "Sali la scala a destra fino al contrappeso d'ottone.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_study_door", 5.65, 1.15, -1.65, 2.0, "Porta chiusa", "Libera il contrappeso in cima alla libreria di destra.")
		"room3":
			if cat_id == "sol":
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_pantry_high", 4.65, 1.45, -2.55, 2.05, "Troppo in alto", "I semi germoglieranno nel 2056: passa a Nyx per salire sulla dispensa.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_kitchen_door", 5.65, 1.15, -0.80, 2.0, "Porta chiusa", "La porta è collegata al chiavistello in cima alla dispensa.")
			else:
				if not bool(state.get("kitchen_seeds_dropped", false)):
					consider_hint.call("hint_seeds_missing", 1.85, 0.65, -3.35, 2.15, "Nessun rampicante (1956)", "La pozzanghera è vuota: fai cadere il barattolo di semi a Sol nel 1956.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_kitchen_door", 5.65, 1.15, -0.80, 2.0, "Porta chiusa", "Sali il rampicante e sblocca il chiavistello sulla dispensa.")
		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_vinyl_started", false)) and pos.y >= 0.78:
					consider_hint.call("hint_piano_needs_vinyl", -3.15, 1.08, 0.10, 1.95, "Manca il ritmo", "Prima avvia il giradischi a sinistra per risvegliare la melodia.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_music_door", 5.65, 1.15, -0.85, 2.0, "Porta finale chiusa", "La musica unisce le due epoche: inizia dal giradischi nel 1956.")
			else:
				if not bool(state.get("music_melody_played", false)):
					consider_hint.call("hint_piano_silent_2056", -3.15, 1.08, 0.10, 2.15, "Tasti muti (1956)", "Nessun eco risponde... fai suonare il motivo a Sol nel 1956.")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_music_door", 5.65, 1.15, -0.85, 2.0, "Porta finale chiusa", "Completa l'accordo sul pianoforte per aprire la porta finale.")

	return acc["best"] as Dictionary


static func evaluate_spontaneous_contact(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	move_vec: Vector2,
	horiz_speed: float,
	just_landed: bool = false
) -> Dictionary:
	## Riconosce contatti fisici naturali del gatto:
	## - "push": urto deciso su vaso, busto di bronzo, pila di libri, barattolo di semi, contrappeso o manovella
	## - "pickup": passaggio diretto sulla chiave d'ottone nel baule aperto
	## - "unlock": arrivo con la chiave davanti alla porta chiusa
	## - "paw": passaggio sui tasti illuminati del pianoforte in Stanza 4
	var room_id := String(state.get("room_id", "room1"))
	var speed := maxf(horiz_speed, move_vec.length())
	match room_id:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("water_spilled", false)) and pos.y >= 0.42:
					if Vector2(pos.x - (-5.45), pos.z - (-0.18)).length() < 0.72 and speed > 0.35:
						return {"id": "water_pitcher", "mode": "push", "required_sec": 0.08}
			else:
				if bool(state.get("water_spilled", false)) and not bool(state.get("bronze_statue_dropped", false)) and pos.y >= 1.85:
					if Vector2(pos.x - (-5.54), pos.z - (-1.38)).length() < 0.78 and speed > 0.30:
						return {"id": "bronze_statue", "mode": "push", "required_sec": 0.08}
				if bool(state.get("chest_opened", false)) and not bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 1.10:
					if Vector2(pos.x - (-3.76), pos.z - (-1.38)).length() < 1.18:
						return {"id": "door_key_pickup", "mode": "pickup", "required_sec": 0.05, "immediate": true}
				if bool(state.get("has_door_key", false)) and not bool(state.get("door_unlocked", false)):
					if Vector2(pos.x - 0.0, pos.z - (-4.95)).length() < 1.38:
						return {"id": "parlor_door_unlock", "mode": "unlock", "required_sec": 0.05, "immediate": true}

		"room2":
			if cat_id == "sol":
				if not bool(state.get("books_cleared", false)) and pos.y < 0.45:
					if Vector2(pos.x - (-2.68), pos.z - (-3.22)).length() < 0.92 and speed > 0.38:
						return {"id": "study_book_wedge", "mode": "push", "required_sec": 0.08}
			else:
				if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)) and pos.y >= 1.85:
					if Vector2(pos.x - 3.36, pos.z - (-4.55)).length() < 0.95 and speed > 0.25:
						return {"id": "study_counterweight", "mode": "push", "required_sec": 0.08}

		"room3":
			if cat_id == "sol":
				if not bool(state.get("kitchen_seeds_dropped", false)) and pos.y >= 0.72:
					if Vector2(pos.x - 0.28, pos.z - (-0.35)).length() < 0.72 and speed > 0.35:
						return {"id": "kitchen_seeds_jar", "mode": "push", "required_sec": 0.08}
			else:
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("kitchen_crank_pulled", false)) and pos.y >= 1.85:
					if Vector2(pos.x - 5.22, pos.z - (-2.65)).length() < 0.92 and speed > 0.25:
						return {"id": "kitchen_pantry_crank", "mode": "push", "required_sec": 0.08}

		"room4":
			if cat_id == "sol":
				if bool(state.get("music_vinyl_started", false)) and not bool(state.get("music_melody_played", false)) and pos.y >= 0.88:
					if absf(pos.x - (-3.15)) < 1.05 and absf(pos.z - 0.10) < 0.42 and (speed > 0.28 or just_landed):
						return {"id": "music_piano_1956", "mode": "paw", "required_sec": 0.12}
			else:
				if bool(state.get("music_melody_played", false)) and not bool(state.get("music_echo_completed", false)) and pos.y >= 0.88:
					if absf(pos.x - (-3.15)) < 1.05 and absf(pos.z - 0.10) < 0.42 and (speed > 0.22 or just_landed):
						return {"id": "music_piano_2056", "mode": "paw", "required_sec": 0.12}

	return {}


static func get_next_required_step(state: Dictionary) -> Dictionary:
	## Ritorna il prossimo passo necessario {id, cat, world} per far brillare il signifier quando il giocatore è fermo.
	var room_id := String(state.get("room_id", "room1"))
	if bool(state.get("door_unlocked", false)):
		return {"id": "exit_door", "cat": "nyx", "world": get_door_world_pos(room_id)}
	match room_id:
		"room1":
			if not bool(state.get("water_spilled", false)):
				return {"id": "water_pitcher", "cat": "sol", "world": Vector3(-5.45, 0.72, -0.18)}
			if not bool(state.get("bronze_statue_dropped", false)):
				return {"id": "bronze_statue", "cat": "nyx", "world": Vector3(-5.54, 2.28, -1.38)}
			if not bool(state.get("has_door_key", false)):
				return {"id": "door_key_pickup", "cat": "nyx", "world": Vector3(-3.76, 0.74, -1.38)}
			return {"id": "parlor_door_unlock", "cat": "nyx", "world": Vector3(0.0, 1.15, -4.95)}
		"room2":
			if not bool(state.get("books_cleared", false)):
				return {"id": "study_book_wedge", "cat": "sol", "world": Vector3(-2.68, 0.34, -3.22)}
			if not bool(state.get("counterweight_freed", false)):
				return {"id": "study_counterweight", "cat": "nyx", "world": Vector3(3.36, 2.34, -4.55)}
		"room3":
			if not bool(state.get("kitchen_seeds_dropped", false)):
				return {"id": "kitchen_seeds_jar", "cat": "sol", "world": Vector3(0.28, 0.96, -0.35)}
			if not bool(state.get("kitchen_crank_pulled", false)):
				return {"id": "kitchen_pantry_crank", "cat": "nyx", "world": Vector3(5.22, 2.32, -2.65)}
		"room4":
			if not bool(state.get("music_vinyl_started", false)):
				return {"id": "music_turntable_play", "cat": "sol", "world": Vector3(-5.48, 0.92, 2.52)}
			if not bool(state.get("music_melody_played", false)):
				return {"id": "music_piano_1956", "cat": "sol", "world": Vector3(-3.15, 1.06, 0.10)}
			if not bool(state.get("music_echo_completed", false)):
				return {"id": "music_piano_2056", "cat": "nyx", "world": Vector3(-3.15, 1.06, 0.10)}
	return {}
