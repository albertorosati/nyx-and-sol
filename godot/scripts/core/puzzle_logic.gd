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
			# Stanza 1: uscita principale tramite la tana segreta nel camino (3.60, -4.35)
			return Vector2(pos.x - 3.60, pos.z - (-4.35)).length() < 1.85 or Vector2(pos.x - 0.0, pos.z - (-4.75)).length() < 1.95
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
			return Vector3(3.60, 0.55, -4.82)
		"room2":
			return Vector3(5.85, 1.0, -1.65)
		"room3":
			return Vector3(5.85, 1.0, -0.80)
		"room4":
			return Vector3(5.85, 1.0, -0.85)
	return Vector3.ZERO


static func get_room_objective_text(room_id: String, state: Dictionary) -> String:
	if bool(state.get("door_unlocked", false)):
		if room_id == "room1":
			return "La tana segreta nel camino è aperta! Entra per raggiungere lo Studio."
		return "La porta è aperta! Avvicinati per proseguire."
	match room_id:
		"room1":
			if not bool(state.get("pot_pushed", false)):
				return "Sol (1956): sali sul davanzale a sinistra e spingi il vasetto di terracotta."
			if not bool(state.get("water_bowl_tipped", false)):
				return "Sol (1956): rovescia la ciotola d'acqua sulla fessura del parquet."
			if not bool(state.get("keys_fallen_in_chimney", false)):
				return "Nyx (2056): arrampicati sull'edera gigante e afferra le chiavi tra le travi."
			if not bool(state.get("fireplace_mechanism_unlocked", false)):
				return "Sol (1956): sali sulla mensola del camino e spingi l'orologio sul focolare."
			if not bool(state.get("has_chimney_keys", false)):
				return "Nyx (2056): raccogli le chiavi d'ottone nel focolare spento."
			return "Nyx (2056): entra nella tana segreta dentro il camino."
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


static func get_room1_phase_hint(state: Dictionary, active_cat: String) -> String:
	## Suggerimento discreto per il pannello in basso a destra dedicato alle 4 fasi di Stanza 1.
	var pot_pushed: bool = bool(state.get("pot_pushed", false))
	var bowl_tipped: bool = bool(state.get("water_bowl_tipped", false))
	var ivy_planted: bool = bool(state.get("has_planted_ivy", false))
	var keys_fallen: bool = bool(state.get("keys_fallen_in_chimney", false))
	var mech_unlocked: bool = bool(state.get("fireplace_mechanism_unlocked", false))
	var has_keys: bool = bool(state.get("has_chimney_keys", false))
	var unlocked: bool = bool(state.get("door_unlocked", false))

	if unlocked:
		return "Fase 4 · La tana segreta conduce allo Studio..."
	if not ivy_planted:
		if active_cat == "nyx":
			return "Fase 1 · Nessuna edera nella fessura: torna al 1956 con Sol."
		if not pot_pushed:
			return "Fase 1 · Sali dal termosifone al davanzale e spingi il vasetto."
		if not bowl_tipped:
			return "Fase 1 · Rovescia la ciotola d'acqua sui semi nella fessura."
	if not keys_fallen:
		if active_cat == "sol":
			return "Fase 1 completata · Un piccolo gesto cambia il futuro (passa al 2056)."
		return "Fase 2 · Arrampicati sull'edera gigante [A] fino alle chiavi tra le travi."
	if not mech_unlocked:
		if active_cat == "nyx":
			return "Fase 2 completata · Le chiavi sono bloccate nel camino: torna al 1956."
		return "Fase 3 · Sali sulla mensola del camino e fai cadere l'orologio di bronzo."
	if not has_keys:
		if active_cat == "sol":
			return "Fase 3 completata · Il meccanismo è inceppato: torna al 2056 con Nyx."
		return "Fase 4 · Raccogli le chiavi d'ottone nel focolare spento."
	if active_cat == "sol":
		return "Fase 4 · Torna al 2056 con Nyx per attraversare la tana segreta."
	return "Fase 4 · Entra nella botola crollata dentro il camino."


static func find_proximity_interactable(
	state: Dictionary,
	cat_id: String,
	pos: Vector3
) -> Dictionary:
	var room_id := String(state.get("room_id", "room1"))
	var acc: Dictionary = {"best": {}, "best_d": 999.0}

	var consider := func(id: String, x: float, y: float, z: float, reach: float, label: String, action_type: String = "paw", tooltip: String = "", key_hint: String = "X") -> void:
		var d := Vector2(pos.x - x, pos.z - z).length()
		if d < reach and d < float(acc["best_d"]):
			acc["best_d"] = d
			acc["best"] = {
				"id": id,
				"world": Vector3(x, y, z),
				"label": label,
				"tooltip": tooltip,
				"key_hint": key_hint,
				"mode": action_type,
				"action_type": action_type,
				"can_act": true,
			}

	match room_id:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("pot_pushed", false)) and pos.y >= 1.25:
					consider.call("window_ivy_pot", -2.96, 1.88, -4.90, 1.45, "Spingi", "push", "Spingi vasetto", "X")
				if not bool(state.get("water_bowl_tipped", false)) and pos.y < 0.65:
					var bowl_tip: String = "Versa acqua sui semi" if bool(state.get("pot_pushed", false)) else "Rovescia ciotola d'acqua"
					consider.call("water_bowl", -2.02, 0.24, -4.18, 1.48, "Spingi", "push", bowl_tip, "X")
				if bool(state.get("keys_fallen_in_chimney", false)) and not bool(state.get("fireplace_mechanism_unlocked", false)) and pos.y >= 1.32:
					consider.call("mantel_clock", 3.64, 1.96, -4.68, 1.55, "Spingi", "push", "Spingi orologio", "X")
			else:
				if bool(state.get("has_planted_ivy", false)) and not bool(state.get("keys_fallen_in_chimney", false)) and pos.y >= 2.20:
					consider.call("ceiling_keys", -2.65, 3.22, -3.95, 1.70, "Afferra chiavi", "paw", "Fai cadere nel camino", "X")
				if bool(state.get("keys_fallen_in_chimney", false)) and bool(state.get("fireplace_mechanism_unlocked", false)) and not bool(state.get("has_chimney_keys", false)) and pos.y < 0.85:
					consider.call("chimney_keys_pickup", 3.60, 0.36, -4.32, 1.75, "Raccogli chiavi", "pickup", "Prendi in bocca", "X")
				if bool(state.get("fireplace_mechanism_unlocked", false)) and bool(state.get("has_chimney_keys", false)) and not bool(state.get("door_unlocked", false)) and pos.y < 0.85:
					consider.call("secret_den_enter", 3.60, 0.62, -4.45, 1.85, "Entra", "unlock", "Tana segreta", "X")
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
	## Ritorna l'interazione attiva se disponibile, oppure un suggerimento contestuale bloccato (can_act = false).
	var active := find_proximity_interactable(state, cat_id, pos)
	if not active.is_empty():
		return active

	var room_id := String(state.get("room_id", "room1"))
	var acc: Dictionary = {"best": {}, "best_d": 999.0}
	var consider_hint := func(id: String, x: float, y: float, z: float, reach: float, label: String, tooltip: String = "") -> void:
		var d := Vector2(pos.x - x, pos.z - z).length()
		if d < reach and d < float(acc["best_d"]):
			acc["best_d"] = d
			acc["best"] = {
				"id": id,
				"world": Vector3(x, y, z),
				"label": label,
				"tooltip": tooltip,
				"whisper": "",
				"action_type": "blocked",
				"can_act": false,
			}

	match room_id:
		"room1":
			if cat_id == "sol":
				if not bool(state.get("pot_pushed", false)) and pos.y < 1.10:
					consider_hint.call("hint_sill_climb", -3.25, 1.02, -4.55, 1.65, "Sali sul davanzale", "Usa il termosifone per raggiungere il vasetto")
				if not bool(state.get("keys_fallen_in_chimney", false)) and pos.y >= 1.32:
					consider_hint.call("hint_clock_wait", 3.64, 1.96, -4.68, 1.50, "Orologio pesante", "Serve prima un motivo per bloccare il focolare")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_locked", 0.0, 1.15, -4.95, 1.85, "Porta sbarrata", "Forse c'è un altro passaggio nella stanza...")
			else:
				if not bool(state.get("has_planted_ivy", false)):
					consider_hint.call("hint_fissure_dry", -2.75, 0.35, -4.15, 1.85, "Fessura secca (1956)", "Pianta e annaffia i semi con Sol nel 1956")
				if bool(state.get("keys_fallen_in_chimney", false)) and not bool(state.get("fireplace_mechanism_unlocked", false)) and pos.y < 0.90:
					consider_hint.call("hint_grate_jammed", 3.60, 0.45, -4.35, 1.85, "Grata bloccata (1956)", "Sblocca il meccanismo sul camino con Sol")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_door_locked_2056", 0.0, 1.15, -4.95, 1.85, "Porta bloccata", "Cerca un passaggio nascosto nel camino")
		"room2":
			if cat_id == "sol":
				if not bool(state.get("books_cleared", false)) and pos.y < 0.65:
					consider_hint.call("hint_ladder_blocked_1956", -3.36, 0.75, -3.55, 1.85, "Bloccata dai libri")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_study_door", 5.65, 1.15, -1.65, 2.0, "Porta chiusa")
			else:
				if not bool(state.get("books_cleared", false)) and pos.y < 0.85:
					consider_hint.call("hint_ladder_blocked_2056", -3.15, 0.78, -3.45, 2.05, "Scala bloccata (1956)")
				if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)) and pos.y < 1.25:
					consider_hint.call("hint_climb_ladder_nyx", 3.36, 1.18, -3.45, 2.0, "Sali la scala")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_study_door", 5.65, 1.15, -1.65, 2.0, "Porta chiusa")
		"room3":
			if cat_id == "sol":
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_pantry_high", 4.65, 1.45, -2.55, 2.05, "Troppo in alto")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_kitchen_door", 5.65, 1.15, -0.80, 2.0, "Porta chiusa")
			else:
				if not bool(state.get("kitchen_seeds_dropped", false)):
					consider_hint.call("hint_seeds_missing", 1.85, 0.65, -3.35, 2.15, "Nessun rampicante (1956)")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_kitchen_door", 5.65, 1.15, -0.80, 2.0, "Porta chiusa")
		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_vinyl_started", false)) and pos.y >= 0.78:
					consider_hint.call("hint_piano_needs_vinyl", -3.15, 1.08, 0.10, 1.95, "Manca il ritmo")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_music_door", 5.65, 1.15, -0.85, 2.0, "Porta finale chiusa")
			else:
				if not bool(state.get("music_melody_played", false)):
					consider_hint.call("hint_piano_silent_2056", -3.15, 1.08, 0.10, 2.15, "Tasti muti (1956)")
				if not bool(state.get("door_unlocked", false)):
					consider_hint.call("hint_music_door", 5.65, 1.15, -0.85, 2.0, "Porta finale chiusa")

	return acc["best"] as Dictionary


static func evaluate_spontaneous_contact(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	move_vec: Vector2,
	horiz_speed: float,
	just_landed: bool = false
) -> Dictionary:
	## Riconosce contatti fisici naturali del gatto.
	var room_id := String(state.get("room_id", "room1"))
	var speed := maxf(horiz_speed, move_vec.length())
	match room_id:
		"room1":
			# Stanza 1 privilegia il comando esplicito [X] per vaso/ciotola/chiavi/orologio così i prompt sono sempre leggibili,
			# ma permette comunque la raccolta immediata delle chiavi camminandoci sopra nel focolare sbloccato.
			if cat_id == "nyx":
				if bool(state.get("keys_fallen_in_chimney", false)) and bool(state.get("fireplace_mechanism_unlocked", false)) and not bool(state.get("has_chimney_keys", false)) and pos.y < 0.70:
					if Vector2(pos.x - 3.60, pos.z - (-4.38)).length() < 0.62:
						return {"id": "chimney_keys_pickup", "mode": "pickup", "required_sec": 0.06, "immediate": true}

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
			if not bool(state.get("pot_pushed", false)):
				return {"id": "window_ivy_pot", "cat": "sol", "world": Vector3(-2.96, 1.88, -4.90)}
			if not bool(state.get("water_bowl_tipped", false)):
				return {"id": "water_bowl", "cat": "sol", "world": Vector3(-2.02, 0.24, -4.18)}
			if not bool(state.get("keys_fallen_in_chimney", false)):
				return {"id": "ceiling_keys", "cat": "nyx", "world": Vector3(-2.65, 3.22, -3.95)}
			if not bool(state.get("fireplace_mechanism_unlocked", false)):
				return {"id": "mantel_clock", "cat": "sol", "world": Vector3(3.64, 1.96, -4.68)}
			if not bool(state.get("has_chimney_keys", false)):
				return {"id": "chimney_keys_pickup", "cat": "nyx", "world": Vector3(3.60, 0.36, -4.32)}
			return {"id": "secret_den_enter", "cat": "nyx", "world": Vector3(3.60, 0.62, -4.45)}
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
