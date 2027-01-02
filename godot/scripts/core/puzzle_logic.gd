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


static func collect_proximity_candidates(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	mouth_item: String = ""
) -> Array[Dictionary]:
	var room_id := String(state.get("room_id", "room1"))
	var out: Array[Dictionary] = []

	var add_cand := func(id: String, x: float, y: float, z: float, reach: float, label: String, action_type: String = "paw", priority: int = 2) -> void:
		var d := Vector2(pos.x - x, pos.z - z).length()
		if d < reach:
			out.append({
				"id": id,
				"world": Vector3(x, y, z),
				"reach": reach,
				"dist": d,
				"label": label,
				"tooltip": "",
				"key_hint": "cat_paw",
				"mode": action_type,
				"action_type": action_type,
				"priority": priority,
				"can_act": true,
			})

	match room_id:
		"room1":
			var trunk_open: bool = bool(state.get("trunk_opened", false))
			var padlock_open: bool = bool(state.get("trunk_padlock_unlocked", false)) or bool(state.get("parlor_chest_unlocked", false))
			if cat_id == "sol":
				# Ramo Edera (1956)
				if not bool(state.get("pot_pushed", false)) and pos.y >= 1.25:
					add_cand.call("window_ivy_pot", -2.96, 1.88, -4.90, 1.45, "Spingi", "push", 2)
				if not bool(state.get("water_bowl_tipped", false)) and pos.y < 0.65:
					add_cand.call("water_bowl", -2.02, 0.24, -4.18, 1.48, "Spingi", "push", 2)
				# Ramo Vapore (Valigie -> Volantino -> Termosifone)
				if bool(state.get("suitcase_scratched", false)) and not bool(state.get("radiator_valve_taken", false)) and mouth_item.is_empty() and pos.y < 0.75:
					add_cand.call("r1_radiator_valve_pickup", -3.55, 0.14, 1.32, 1.52, "Prendi", "pickup", 2)
				if mouth_item == "radiator_valve" and not bool(state.get("radiator_valve_mounted", false)) and pos.y < 1.10:
					add_cand.call("r1_radiator_mount", -3.10, 0.62, -4.85, 1.68, "Usa", "unlock", 1)
				if bool(state.get("radiator_valve_mounted", false)) and not bool(state.get("radiator_on", false)) and pos.y < 1.10:
					add_cand.call("r1_radiator_open", -3.10, 0.62, -4.85, 1.68, "Apri", "paw", 2)
				# Ramo Fisico (Gomitolo -> Chiavetta -> Carica Orologio -> Spingi Orologio)
				if pos.y < 0.65:
					var y_raw: Variant = state.get("yarn_pos", [-0.72, 2.15])
					var yx: float = -0.72
					var yz: float = 2.15
					if y_raw is Array and (y_raw as Array).size() >= 2:
						yx = float((y_raw as Array)[0])
						yz = float((y_raw as Array)[1])
					add_cand.call("r1_yarn_push", yx, 0.12, yz, 1.38, "Spingi", "push", 2)
				if bool(state.get("clock_key_revealed", false)) and not bool(state.get("clock_key_taken", false)) and mouth_item.is_empty() and pos.y < 0.70:
					add_cand.call("r1_clock_key_pickup", 2.18, 0.10, 1.48, 1.52, "Prendi", "pickup", 2)
				if (mouth_item == "clock_winding_key" or mouth_item == "brass_winding_key") and not bool(state.get("clock_wound", false)) and pos.y >= 1.32:
					add_cand.call("r1_clock_wind", 3.64, 1.96, -4.68, 1.62, "Usa", "unlock", 1)
				if bool(state.get("clock_wound", false)) and not bool(state.get("fireplace_mechanism_unlocked", false)) and pos.y >= 1.32:
					add_cand.call("mantel_clock", 3.64, 1.96, -4.68, 1.58, "Spingi", "push", 2)
				# Verticalita' & toys Stanza 1 (1956)
				if not bool(state.get("winding_key_taken", false)) and mouth_item.is_empty() and pos.y >= 1.65:
					add_cand.call("winding_key_pickup", -5.78, 2.18, -0.95, 1.45, "Prendi", "pickup", 2)
				if not bool(state.get("stone_bust_dropped", false)) and pos.y >= 0.38:
					add_cand.call("r1_stone_bust_push", -5.24, 0.72, 0.05, 1.55, "Spingi", "push", 2)
				if bool(state.get("coat_rack_tilted", false)) and not bool(state.get("coat_rack_pin_found", false)) and pos.y < 0.85:
					add_cand.call("r1_coat_pin_pickup", -1.38, 0.14, -4.34, 1.48, "Prendi", "pickup", 2)
				# Chaos felino: 4 oggetti servizio da te' sul tavolino basso-destra
				if pos.y < 0.95:
					if not bool(state.get("tea_cup1_tipped", false)):
						add_cand.call("r1_tea_cup1_push", 3.42, 0.56, 0.98, 1.15, "Spingi", "push", 2)
					if not bool(state.get("tea_cup2_tipped", false)):
						add_cand.call("r1_tea_cup2_push", 3.40, 0.56, 1.26, 1.15, "Spingi", "push", 2)
					if not bool(state.get("tea_pot_tipped", false)):
						add_cand.call("r1_tea_pot_push", 2.86, 0.62, 0.92, 1.18, "Spingi", "push", 2)
					if not bool(state.get("tea_book_tipped", false)):
						add_cand.call("r1_tea_book_push", 2.82, 0.54, 1.42, 1.18, "Spingi", "push", 2)
			else:
				if bool(state.get("has_planted_ivy", false)) and not bool(state.get("keys_fallen_in_chimney", false)) and pos.y >= 2.20:
					add_cand.call("ceiling_keys", -2.65, 3.22, -3.95, 1.65, "Prendi", "paw", 2)
				if not bool(state.get("r1_high_letter_found", false)) and pos.y >= 1.65:
					add_cand.call("r1_high_letter_read", -5.78, 2.16, -1.42, 1.48, "Leggi", "inspect", 2)
				if bool(state.get("keys_fallen_in_chimney", false)) and bool(state.get("fireplace_mechanism_unlocked", false)) and not bool(state.get("has_chimney_keys", false)) and mouth_item.is_empty() and pos.y < 0.85:
					add_cand.call("chimney_keys_pickup", 3.60, 0.36, -4.32, 1.65, "Prendi", "pickup", 2)
				if bool(state.get("floor_stash_opened", false)) and not bool(state.get("medallion_found", false)) and pos.y < 0.75:
					add_cand.call("r1_medallion_pickup", -2.15, 0.14, 3.02, 1.52, "Prendi", "pickup", 2)
				if GameState.air_vent_opened_global and pos.y >= 1.65:
					add_cand.call("r1_vent_travel", -5.78, 2.38, -1.95, 1.55, "Entra", "unlock", 2)
			# Interazioni comuni ad entrambe le epoche in Stanza 1
			if not bool(state.get("bookcase_pot_moved", false)) and pos.y >= 1.65:
				add_cand.call("bookcase_pot_push", -5.68, 2.18, -1.92, 1.45, "Spingi", "push", 2)
			if not bool(state.get("niche_painting_dropped", false)) and pos.y >= 1.55:
				add_cand.call("niche_painting_drop", 1.75, 2.48, -4.86, 1.55, "Spingi", "paw", 2)
			if bool(state.get("niche_painting_dropped", false)) and not bool(state.get("niche_brass_key_taken", false)) and mouth_item.is_empty() and pos.y >= 1.55:
				add_cand.call("niche_brass_key_pickup", 1.75, 2.34, -4.86, 1.50, "Prendi", "pickup", 2)
			# Convergenza Baule: lucchetto (con chimney_keys) o chiave backtracking (studio_chest_key / niche_brass_key)
			if mouth_item == "chimney_keys" and not padlock_open and pos.y < 1.05:
				add_cand.call("r1_trunk_padlock_unlock", -3.76, 0.56, -1.38, 1.70, "Usa", "unlock", 1)
			elif (mouth_item == "studio_chest_key" or mouth_item == "niche_brass_key") and not bool(state.get("parlor_chest_unlocked", false)) and pos.y < 1.05:
				add_cand.call("parlor_chest_unlock", -3.76, 0.56, -1.38, 1.70, "Usa", "unlock", 1)
			if trunk_open and not bool(state.get("studio_exit_key_taken", false)) and mouth_item.is_empty() and pos.y < 1.05:
				add_cand.call("r1_studio_exit_key_pickup", -3.76, 0.70, -1.24, 1.68, "Prendi", "pickup", 2)
			elif bool(state.get("parlor_chest_unlocked", false)) and not bool(state.get("parlor_vinyl_taken", false)) and mouth_item.is_empty() and pos.y < 1.05:
				add_cand.call("parlor_vinyl_pickup", -3.76, 0.68, -1.56, 1.68, "Prendi", "pickup", 2)
			# Sblocco uscita Stanza 1 -> Stanza 2 con studio_exit_key (doppia porta Nord o tana camino)
			if mouth_item == "studio_exit_key" and not bool(state.get("door_unlocked", false)) and pos.y < 1.05:
				add_cand.call("r1_exit_unlock", 0.0, 0.85, -4.62, 1.85, "Usa", "unlock", 1)
				add_cand.call("r1_exit_unlock", 3.60, 0.62, -4.45, 1.72, "Usa", "unlock", 1)

		"room2":
			if cat_id == "sol":
				if not bool(state.get("books_cleared", false)) and pos.y < 0.65:
					add_cand.call("study_book_wedge", -2.68, 0.34, -3.22, 1.68, "Sposta", "push", 2)
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.75:
					add_cand.call("study_notebook", -3.36, 2.12, -4.55, 1.65, "Leggi", "inspect", 2)
				if pos.y >= 0.92:
					var w_lbl: String = "Chiudi" if bool(state.get("studio_window_open", false)) else "Apri"
					add_cand.call("r2_window_toggle", -5.68, 1.55, -1.25, 1.58, w_lbl, "paw", 2)
				if not bool(state.get("book_lever_pulled", false)) and pos.y >= 1.72:
					add_cand.call("r2_book_lever", 0.25, 2.18, -4.13, 1.52, "Spingi", "push", 2)
				if bool(state.get("globe_unlocked", false)) and not bool(state.get("globe_gear_taken", false)) and pos.y >= 0.45:
					add_cand.call("r2_globe_gear_pickup", 0.96, 0.92, 1.02, 1.48, "Prendi", "pickup", 2)
			else:
				if not bool(state.get("notebook_read", false)) and pos.y >= 1.75:
					add_cand.call("study_notebook", -3.36, 2.12, -4.55, 1.65, "Leggi", "inspect", 2)
				if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)) and pos.y >= 1.75:
					add_cand.call("study_counterweight", 3.36, 2.34, -4.55, 1.70, "Sblocca", "push", 2)
				if bool(state.get("books_cleared", false)) and not bool(state.get("studio_chest_key_taken", false)) and mouth_item.is_empty() and pos.y >= 1.75:
					add_cand.call("studio_chest_key_pickup", 2.15, 2.26, -4.42, 1.62, "Prendi", "pickup", 2)
				if not bool(state.get("studio_window_open", false)) and not GameState.has_secret("dry_note") and pos.y >= 2.05:
					add_cand.call("r2_dry_item_pickup", 4.82, 2.48, -4.22, 1.55, "Prendi", "pickup", 2)
				if bool(state.get("studio_window_open", false)) and bool(state.get("wet_drawer_opened", false)) and not GameState.has_secret("wet_relic") and pos.y < 1.15:
					add_cand.call("r2_wet_item_pickup", -1.12, 0.72, 1.25, 1.55, "Prendi", "pickup", 2)
				if bool(state.get("globe_unlocked", false)) and not bool(state.get("globe_gear_taken", false)) and pos.y >= 0.45:
					add_cand.call("r2_globe_gear_pickup", 0.96, 0.92, 1.02, 1.48, "Prendi", "pickup", 2)
				if GameState.air_vent_opened_global and pos.y >= 1.72:
					add_cand.call("r2_vent_travel", 0.0, 2.38, -4.65, 1.55, "Entra", "unlock", 2)
				if GameState.kitchen_studio_hatch_open and pos.y >= 2.05:
					add_cand.call("r2_hatch_travel", 4.95, 2.52, -4.22, 1.55, "Entra", "unlock", 2)
			if bool(state.get("books_cleared", false)) and pos.y < 0.65:
				var l_stop: String = String(state.get("ladder_stop", "left"))
				var rail_x: float = 0.0 if l_stop == "center" else (3.36 if l_stop == "right" else -3.36)
				if l_stop != "center":
					add_cand.call("study_ladder_move_center", rail_x, 0.45, -3.22, 1.48, "Sposta", "push", 2)
				else:
					add_cand.call("study_ladder_move_right", rail_x, 0.45, -3.22, 1.48, "Sposta", "push", 2)
			if not bool(state.get("globe_dropped", false)) and pos.y >= 0.48:
				add_cand.call("study_globe_drop", 0.96, 0.92, 1.02, 1.42, "Spingi", "push", 2)

		"room3":
			if cat_id == "sol":
				if not bool(state.get("kitchen_seeds_dropped", false)):
					add_cand.call("kitchen_seeds_jar", 0.28, 0.96, -0.35, 1.65, "Spingi", "push", 2)
				if pos.y >= 0.55:
					var f_lbl: String = "Chiudi" if bool(state.get("kitchen_faucet_open", false)) else "Apri"
					add_cand.call("kitchen_faucet_toggle", 0.95, 0.98, -4.62, 1.55, f_lbl, "paw", 2)
				if not bool(state.get("kitchen_anvil_placed", false)) and pos.y >= 0.65:
					add_cand.call("kitchen_anvil_push", -3.05, 1.04, -4.15, 1.58, "Spingi", "push", 2)
				if bool(state.get("pantry_mesh_scratched", false)) and not bool(state.get("pantry_secret_taken", false)) and pos.y < 0.75:
					add_cand.call("r3_pantry_secret_pickup", 4.28, 0.14, -2.55, 1.48, "Prendi", "pickup", 2)
			else:
				if bool(state.get("kitchen_seeds_dropped", false)) and not bool(state.get("kitchen_crank_pulled", false)) and pos.y >= 1.75:
					add_cand.call("kitchen_pantry_crank", 5.22, 2.32, -2.65, 1.70, "Sblocca", "push", 2)
				if not bool(state.get("kitchen_tin_case_cracked", false)) and pos.y >= 1.72:
					add_cand.call("kitchen_tin_case_push", 4.78, 2.12, -1.85, 1.55, "Spingi", "push", 2)
				if bool(state.get("kitchen_tin_case_cracked", false)) and not bool(state.get("kitchen_golden_needle_taken", false)) and not GameState.has_secret("golden_needle") and pos.y < 0.85:
					add_cand.call("kitchen_golden_needle_pickup", 4.15, 0.34, -1.75, 1.55, "Prendi", "pickup", 2)
				if bool(state.get("under_sink_opened", false)) and not bool(state.get("under_sink_memory_found", false)) and pos.y < 0.75:
					add_cand.call("r3_under_sink_memory_pickup", 0.95, 0.28, -3.96, 1.48, "Prendi", "inspect", 2)
				if not bool(state.get("kitchen_high_memory_found", false)) and pos.y >= 1.92:
					add_cand.call("r3_high_memory_pickup", 2.65, 2.34, -4.86, 1.48, "Prendi", "inspect", 2)
				if GameState.kitchen_studio_hatch_open and pos.y >= 1.55:
					add_cand.call("r3_hatch_travel", -5.68, 2.02, -0.85, 1.55, "Entra", "unlock", 2)

		"room4":
			if cat_id == "sol":
				if not bool(state.get("music_vinyl_placed", false)) and mouth_item == "parlor_vinyl" and pos.y < 1.15:
					add_cand.call("music_place_vinyl", -5.48, 0.92, 2.52, 1.72, "Usa", "paw", 1)
				if bool(state.get("music_vinyl_placed", false)) and not bool(state.get("music_vinyl_started", false)) and pos.y < 1.15:
					add_cand.call("music_turntable_play", -5.48, 0.92, 2.52, 1.72, "Avvia", "paw", 2)
				if bool(state.get("music_vinyl_started", false)) and not bool(state.get("music_melody_played", false)) and pos.y >= 0.78:
					add_cand.call("music_piano_1956", -3.15, 1.06, 0.10, 1.68, "Suona", "paw", 2)
			else:
				if bool(state.get("music_melody_played", false)) and not bool(state.get("music_echo_completed", false)) and pos.y >= 0.78:
					add_cand.call("music_piano_2056", -3.15, 1.06, 0.10, 1.68, "Suona", "paw", 2)

	return out


static func find_proximity_interactable(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	mouth_item: String = ""
) -> Dictionary:
	var cands: Array[Dictionary] = collect_proximity_candidates(state, cat_id, pos, mouth_item)
	var best: Dictionary = {}
	var best_prio: int = 99
	var best_d: float = 999.0
	for c in cands:
		var p: int = int(c.get("priority", 99))
		var d: float = float(c.get("dist", 999.0))
		if p < best_prio or (p == best_prio and d < best_d):
			best_prio = p
			best_d = d
			best = c
	return best


static func find_context_prompt(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	mouth_item: String = ""
) -> Dictionary:
	## Nessun suggerimento didascalico/spoiler: mostra solo azioni eseguibili a distanza ravvicinata.
	return find_proximity_interactable(state, cat_id, pos, mouth_item)


static func evaluate_spontaneous_contact(
	state: Dictionary,
	cat_id: String,
	pos: Vector3,
	move_vec: Vector2,
	horiz_speed: float,
	just_landed: bool = false,
	mouth_item: String = ""
) -> Dictionary:
	## Riconosce contatti fisici naturali del gatto.
	var room_id := String(state.get("room_id", "room1"))
	var speed := maxf(horiz_speed, move_vec.length())
	match room_id:
		"room1":
			if cat_id == "nyx":
				if bool(state.get("keys_fallen_in_chimney", false)) and bool(state.get("fireplace_mechanism_unlocked", false)) and not bool(state.get("has_chimney_keys", false)) and mouth_item.is_empty() and pos.y < 0.70:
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
	## Ritorna il prossimo passo diegetico {id, cat, world} per eventuali riflessi / risonanze.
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
			if not bool(state.get("clock_key_revealed", false)):
				return {"id": "r1_yarn_push", "cat": "sol", "world": Vector3(-0.72, 0.14, 2.15)}
			if not bool(state.get("clock_key_taken", false)):
				return {"id": "r1_clock_key_pickup", "cat": "sol", "world": Vector3(2.18, 0.10, 1.48)}
			if not bool(state.get("clock_wound", false)):
				return {"id": "r1_clock_wind", "cat": "sol", "world": Vector3(3.64, 1.96, -4.68)}
			if not bool(state.get("fireplace_mechanism_unlocked", false)):
				return {"id": "mantel_clock", "cat": "sol", "world": Vector3(3.64, 1.96, -4.68)}
			if not bool(state.get("has_chimney_keys", false)):
				return {"id": "chimney_keys_pickup", "cat": "nyx", "world": Vector3(3.60, 0.36, -4.32)}
			if not bool(state.get("trunk_padlock_unlocked", false)):
				return {"id": "r1_trunk_padlock_unlock", "cat": "nyx", "world": Vector3(-3.76, 0.56, -1.38)}
			if not bool(state.get("suitcase_scratched", false)):
				return {"id": "r1_suitcase_scratch", "cat": "sol", "world": Vector3(-3.95, 0.36, 0.95)}
			if not bool(state.get("radiator_valve_taken", false)):
				return {"id": "r1_radiator_valve_pickup", "cat": "sol", "world": Vector3(-3.55, 0.14, 1.32)}
			if not bool(state.get("radiator_valve_mounted", false)):
				return {"id": "r1_radiator_mount", "cat": "sol", "world": Vector3(-3.10, 0.62, -4.85)}
			if not bool(state.get("radiator_on", false)):
				return {"id": "r1_radiator_open", "cat": "sol", "world": Vector3(-3.10, 0.62, -4.85)}
			if not bool(state.get("trunk_latch_broken", false)):
				return {"id": "r1_trunk_latch_scratch", "cat": "nyx", "world": Vector3(-3.76, 0.44, -2.04)}
			if not bool(state.get("studio_exit_key_taken", false)):
				return {"id": "r1_studio_exit_key_pickup", "cat": "nyx", "world": Vector3(-3.76, 0.70, -1.24)}
			return {"id": "r1_exit_unlock", "cat": "nyx", "world": Vector3(0.0, 0.85, -4.62)}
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
			if not bool(state.get("music_vinyl_placed", false)):
				return {"id": "music_place_vinyl", "cat": "sol", "world": Vector3(-5.48, 0.92, 2.52)}
			if not bool(state.get("music_vinyl_started", false)):
				return {"id": "music_turntable_play", "cat": "sol", "world": Vector3(-5.48, 0.92, 2.52)}
			if not bool(state.get("music_melody_played", false)):
				return {"id": "music_piano_1956", "cat": "sol", "world": Vector3(-3.15, 1.06, 0.10)}
			if not bool(state.get("music_echo_completed", false)):
				return {"id": "music_piano_2056", "cat": "nyx", "world": Vector3(-3.15, 1.06, 0.10)}
	return {}
