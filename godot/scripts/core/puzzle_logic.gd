class_name PuzzleLogic
extends RefCounted

## Logica fisica spontanea (ZERO tasto E) per tutte e 4 le stanze di Nyx & Sol.
## Determina:
## - Collisione cerchio-rettangolo per i mobili solidi
## - Prossimità curiosa (bagliore/oscillazione oggetto + orientamento testa del gatto)
## - Contatto spontaneo (graffio vicino a corde/nappe, spinta fisica contro vasi/libri/barattoli/metronomo)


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

	var consider := func(id: String, wx: float, wy: float, wz: float, max_r: float) -> void:
		var d := _dist2d(pos.x, pos.z, wx, wz)
		if d < max_r and d < best_dist:
			best_dist = d
			best = {
				"id": id,
				"world": Vector3(wx, wy, wz),
				"proximity": clampf(1.0 - d / max_r, 0.0, 1.0),
			}

	match rid:
		"room1":
			if cat_id == "sol":
				if not state["water_spilled"]:
					consider.call("water_pitcher", -5.45, 0.72, -0.18, 2.2)
				if not state["chest_rope_cut"] and pos.y < 0.55:
					consider.call("chest_rope", 0.35, 0.44, 1.15, 2.3)
			else:
				if state["water_spilled"] and not state["wooden_box_dropped"] and pos.y >= 1.55:
					consider.call("wooden_box", -5.82, 2.18, -1.42, 2.2)
				if state["wooden_box_dropped"] and not state["has_chest_key"] and not state["chest_opened"] and pos.y < 0.45:
					consider.call("brass_key_pickup", -3.62, 0.14, -0.92, 2.1)
				if state["chest_rope_cut"] and state["has_chest_key"] and not state["chest_opened"] and pos.y < 0.55:
					consider.call("chest_unlock", 0.35, 0.52, 1.15, 2.3)
				if state["chest_opened"] and not state["has_door_key"] and not state["door_unlocked"] and pos.y < 0.85:
					consider.call("door_key_pickup", 0.35, 0.76, 1.15, 2.2)
				if state["has_door_key"] and not state["door_unlocked"] and pos.y < 0.45:
					consider.call("parlor_door_unlock", 0.0, 0.72, -4.48, 2.5)

		"room2":
			if cat_id == "sol":
				if not state["rope_cut"] and pos.y < 0.65:
					consider.call("study_rope", -1.35, 0.56, -3.16, 2.2)
				if not state["red_book_dropped"] and pos.y >= 1.65:
					consider.call("study_red_book", 3.36, 2.18, -4.55, 2.1)
			else:
				if not state["notebook_read"] and pos.y >= 1.65:
					consider.call("study_notebook", -3.36, 2.15, -4.55, 2.1)
				if state["red_book_dropped"] and not state["counterweight_freed"] and pos.y >= 1.65:
					consider.call("study_counterweight", 0.0, 2.18, -4.55, 2.2)

		"room3":
			if cat_id == "sol":
				if not state["kitchen_latch_opened"] and pos.y >= 1.35:
					consider.call("kitchen_latch", -6.02, 2.12, -0.44, 2.1)
				if not state["kitchen_jar1_dropped"] and pos.y >= 1.35:
					consider.call("kitchen_jar_1", 2.42, 2.08, -4.44, 2.0)
				if not state["kitchen_jar2_dropped"] and pos.y >= 1.35:
					consider.call("kitchen_jar_2", 2.56, 2.08, -4.78, 2.0)
			else:
				if state["kitchen_latch_opened"] and not state["has_kitchen_key"] and not state["door_unlocked"] and pos.y < 0.55:
					consider.call("kitchen_key_pickup", -5.56, 0.14, -0.44, 2.1)
				if state["has_kitchen_key"] and not state["door_unlocked"] and pos.y >= 1.45:
					consider.call("kitchen_window_unlock", 5.18, 2.25, -4.60, 2.2)

		"room4":
			if cat_id == "sol":
				if not state["music_curtain_dropped"] and pos.y < 0.78:
					consider.call("music_tassel", -5.54, 0.56, 0.54, 2.2)
				if not state["music_metronome_wedged"] and pos.y >= 0.45:
					consider.call("music_metronome", -2.62, 1.24, -0.36, 2.0)
			else:
				if state["music_metronome_wedged"] and not state["has_music_key"] and not state["door_unlocked"] and pos.y >= 0.65:
					consider.call("music_key_pickup", -3.26, 1.12, -1.20, 2.2)
				if state["has_music_key"] and not state["door_unlocked"] and pos.y < 0.45:
					consider.call("music_door_unlock", 5.56, 0.72, -0.85, 2.6)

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
				if not state["water_spilled"] and pos.y >= 0.36:
					var d_pot := _dist2d(pos.x, pos.z, -5.45, -0.18)
					if d_pot < 0.85 and (just_landed or speed > 0.35 or _push_alignment(pos.x, pos.z, -5.45, -0.18, ix, iz) > 0.25):
						return {"id": "water_pitcher", "mode": "push", "required_sec": 0.22}
				# Corda del baule: breve sosta accanto per graffiarla
				if not state["chest_rope_cut"] and pos.y < 0.45:
					var d_rope := _dist2d(pos.x, pos.z, 0.35, 1.15)
					if d_rope < 1.25:
						return {"id": "chest_rope", "mode": "scratch", "required_sec": 0.85}
			else:
				# Scatola in cima alla libreria
				if state["water_spilled"] and not state["wooden_box_dropped"] and pos.y >= 1.78:
					if _dist2d(pos.x, pos.z, -5.82, -1.42) < 1.05 and (speed > 0.25 or just_landed):
						return {"id": "wooden_box", "mode": "push", "required_sec": 0.24}
				# Chiave d'ottone a terra
				if state["wooden_box_dropped"] and not state["has_chest_key"] and not state["chest_opened"] and pos.y < 0.40:
					if _dist2d(pos.x, pos.z, -3.62, -0.92) < 0.85:
						return {"id": "brass_key_pickup", "mode": "step", "required_sec": 0.05, "immediate": true}
				# Sblocca baule con chiave in bocca
				if state["chest_rope_cut"] and state["has_chest_key"] and not state["chest_opened"] and pos.y < 0.55:
					if _dist2d(pos.x, pos.z, 0.35, 1.15) < 1.28:
						return {"id": "chest_unlock", "mode": "hold", "required_sec": 0.35}
				# Chiave di ferro dal baule aperto
				if state["chest_opened"] and not state["has_door_key"] and not state["door_unlocked"]:
					if _dist2d(pos.x, pos.z, 0.35, 1.15) < 1.28:
						return {"id": "door_key_pickup", "mode": "step", "required_sec": 0.12, "immediate": true}
				# Doppia porta Nord
				if state["has_door_key"] and not state["door_unlocked"] and pos.y < 0.45:
					if _dist2d(pos.x, pos.z, 0.0, -4.48) < 1.38:
						return {"id": "parlor_door_unlock", "mode": "step", "required_sec": 0.15}

		"room2":
			if cat_id == "sol":
				if not state["rope_cut"] and pos.y < 0.55:
					if _dist2d(pos.x, pos.z, -1.35, -3.16) < 1.08:
						return {"id": "study_rope", "mode": "scratch", "required_sec": 0.85}
				if not state["red_book_dropped"] and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, 3.36, -4.55) < 1.02 and (speed > 0.25 or just_landed):
						return {"id": "study_red_book", "mode": "push", "required_sec": 0.25}
			else:
				if not state["notebook_read"] and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, -3.36, -4.55) < 1.05:
						return {"id": "study_notebook", "mode": "hold", "required_sec": 0.40}
				if state["red_book_dropped"] and not state["counterweight_freed"] and pos.y >= 1.82:
					if _dist2d(pos.x, pos.z, 0.0, -4.55) < 1.10:
						return {"id": "study_counterweight", "mode": "push", "required_sec": 0.35}

		"room3":
			if cat_id == "sol":
				if not state["kitchen_latch_opened"] and pos.y >= 1.70:
					if _dist2d(pos.x, pos.z, -6.02, -0.44) < 1.05:
						return {"id": "kitchen_latch", "mode": "push", "required_sec": 0.30}
				if not state["kitchen_jar1_dropped"] and pos.y >= 1.70:
					if _dist2d(pos.x, pos.z, 2.42, -4.44) < 0.92 and (speed > 0.2 or just_landed):
						return {"id": "kitchen_jar_1", "mode": "push", "required_sec": 0.22}
				if not state["kitchen_jar2_dropped"] and pos.y >= 1.70:
					if _dist2d(pos.x, pos.z, 2.56, -4.78) < 0.92 and (speed > 0.2 or just_landed):
						return {"id": "kitchen_jar_2", "mode": "push", "required_sec": 0.22}
			else:
				if state["kitchen_latch_opened"] and not state["has_kitchen_key"] and not state["door_unlocked"] and pos.y < 0.45:
					if _dist2d(pos.x, pos.z, -5.56, -0.44) < 0.98:
						return {"id": "kitchen_key_pickup", "mode": "step", "required_sec": 0.08, "immediate": true}
				if state["has_kitchen_key"] and not state["door_unlocked"] and pos.y >= 1.80:
					if _dist2d(pos.x, pos.z, 5.18, -4.60) < 1.15:
						return {"id": "kitchen_window_unlock", "mode": "step", "required_sec": 0.15}

		"room4":
			if cat_id == "sol":
				if not state["music_curtain_dropped"] and pos.y < 0.65:
					if _dist2d(pos.x, pos.z, -5.54, 0.54) < 1.12:
						return {"id": "music_tassel", "mode": "scratch", "required_sec": 0.85}
				if not state["music_metronome_wedged"] and pos.y >= 0.78:
					var d_m := _dist2d(pos.x, pos.z, -2.62, -0.36)
					if d_m < 1.02 and (speed > 0.20 or just_landed or _push_alignment(pos.x, pos.z, -2.62, -0.36, ix, iz) > 0.18):
						return {"id": "music_metronome", "mode": "push", "required_sec": 0.28}
			else:
				if state["music_metronome_wedged"] and not state["has_music_key"] and not state["door_unlocked"] and pos.y >= 0.85:
					if _dist2d(pos.x, pos.z, -3.26, -1.20) < 0.98:
						return {"id": "music_key_pickup", "mode": "step", "required_sec": 0.08, "immediate": true}
				if state["has_music_key"] and not state["door_unlocked"] and pos.y < 0.45:
					if absf(pos.z - -0.85) < 1.36 and pos.x >= 4.18:
						return {"id": "music_door_unlock", "mode": "step", "required_sec": 0.15}

	return {}
