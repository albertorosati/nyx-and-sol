class_name InteractionResolver
extends RefCounted

## Selettore unico di interazioni nell'arco frontale davanti al muso del gatto.
## Garantisce AL MASSIMO UN bersaglio attivo per evitare prompt sovrapposti o conflitti.
## Priorita' rigida:
##   1) Bersaglio compatibile con l'oggetto tenuto in Bocca ("Usa")
##   2) Interazioni rapide ("Prendi", "Spingi", "Apri"/"Chiudi", "Usa")
##   3) Interazioni fisiche a pressione breve ("Gratta" su Scratchable, "Sposta" su PushableProp)
##   4) Rituali ("Fusa" su CozySpot)

const PRIORITY_USE_MOUTH: int = 1
const PRIORITY_QUICK: int = 2
const PRIORITY_HOLD_PHYSICAL: int = 3
const PRIORITY_RITUAL: int = 4

const FRONTAL_DOT_MIN: float = -0.15
const CLOSE_OVERRIDE_DIST: float = 0.65


static func resolve(
	room: RoomBase,
	state: Dictionary,
	cat_id: String,
	cat_pos: Vector3,
	cat_yaw: float,
	cat_grounded: bool,
	mouth_item: String,
	memory_prox: Dictionary = {},
	comfort_spot: Dictionary = {},
	dropped_items: Array = []
) -> Dictionary:
	if room == null:
		return {}
	var is_future: bool = (cat_id == "nyx")
	var facing_2d := Vector2(sin(cat_yaw), cos(cat_yaw))
	if facing_2d.length_squared() < 0.0001:
		facing_2d = Vector2(0.0, 1.0)
	else:
		facing_2d = facing_2d.normalized()

	var best: Dictionary = {}
	var best_prio: int = 99
	var best_score: float = 9999.0

	var eval_candidate := func(cand: Dictionary, reach: float) -> void:
		var prio: int = int(cand.get("priority", 99))
		if prio > best_prio:
			return
		var wpos: Vector3 = cand.get("world", Vector3.ZERO) as Vector3
		var to_t := Vector2(wpos.x - cat_pos.x, wpos.z - cat_pos.z)
		var dist: float = to_t.length()
		if dist > reach:
			return
		var align: float = 1.0 if dist < 0.28 else facing_2d.dot(to_t / dist)
		if dist > CLOSE_OVERRIDE_DIST and align < FRONTAL_DOT_MIN:
			return
		var score: float = (dist / maxf(0.15, reach)) - align * 0.45
		if prio < best_prio or score < best_score:
			best_prio = prio
			best_score = score
			best = cand

	# 1 & 2. Candidati enigma / porte / interazioni rapide da PuzzleLogic
	var puzzle_cands: Array[Dictionary] = PuzzleLogic.collect_proximity_candidates(state, cat_id, cat_pos, mouth_item)
	for pc in puzzle_cands:
		var reach: float = float(pc.get("reach", 1.65))
		var prio: int = int(pc.get("priority", PRIORITY_QUICK))
		var verb: String = String(pc.get("label", "Usa"))
		eval_candidate.call({
			"kind": "puzzle",
			"priority": prio,
			"id": String(pc.get("id", "")),
			"verb": verb,
			"world": pc.get("world", Vector3.ZERO) as Vector3,
			"mode": String(pc.get("mode", "paw")),
			"hold_required": false,
			"action": "cat_paw",
		}, reach)

	# 2b. Oggetti posati a terra da Bocca nella stanza corrente (raccoglibili con tocco rapido)
	if mouth_item.is_empty() and not dropped_items.is_empty():
		for di in range(dropped_items.size()):
			var entry: Variant = dropped_items[di]
			if not (entry is Dictionary):
				continue
			var d_dict := entry as Dictionary
			var d_pos := Vector3(
				float(d_dict.get("x", 0.0)),
				float(d_dict.get("y", 0.0)),
				float(d_dict.get("z", 0.0))
			)
			if absf(cat_pos.y - d_pos.y) > 0.95:
				continue
			eval_candidate.call({
				"kind": "dropped_item",
				"priority": PRIORITY_QUICK,
				"id": String(d_dict.get("item", "")),
				"drop_index": di,
				"verb": "Prendi",
				"world": d_pos + Vector3(0.0, 0.14, 0.0),
				"hold_required": false,
				"action": "cat_paw",
			}, 1.55)

	# 2c. Ricordo collezionabile vicino
	if not memory_prox.is_empty():
		var m_pos: Vector3 = memory_prox.get("pos", Vector3.ZERO) as Vector3
		eval_candidate.call({
			"kind": "memory",
			"priority": PRIORITY_QUICK,
			"id": String(memory_prox.get("id", "")),
			"verb": "Prendi",
			"world": m_pos + Vector3(0.0, 0.18, 0.0),
			"hold_required": false,
			"action": "cat_paw",
		}, 1.75)

	# 3a. Superfici grattabili (Scratchable -> pressione breve 0.4s)
	if cat_grounded:
		for sc in room.scratchables:
			if sc == null or not is_instance_valid(sc):
				continue
			if sc.can_scratch(cat_pos, is_future):
				eval_candidate.call({
					"kind": "scratch",
					"priority": PRIORITY_HOLD_PHYSICAL,
					"id": sc.scratch_id,
					"node": sc,
					"verb": "Gratta",
					"world": sc.global_position + Vector3(0.0, 0.24, 0.0),
					"hold_required": true,
					"action": "cat_paw",
				}, sc.interact_radius)

	# 3b. Mobili spingibili (PushableProp -> pressione breve 0.4s)
	if cat_grounded:
		for pp in room.pushable_props:
			if pp == null or not is_instance_valid(pp):
				continue
			if pp.can_push(cat_pos, is_future):
				eval_candidate.call({
					"kind": "push",
					"priority": PRIORITY_HOLD_PHYSICAL,
					"id": pp.prop_id,
					"node": pp,
					"verb": "Sposta",
					"world": pp.global_position + Vector3(0.0, 0.42, 0.0),
					"hold_required": true,
					"action": "cat_paw",
				}, pp.interact_radius)

	# 4. Rituali (CozySpot -> pressione breve 0.4s "Fusa")
	if cat_grounded and not comfort_spot.is_empty():
		var sp: Vector3 = comfort_spot.get("pos", cat_pos) as Vector3
		var rad: float = maxf(0.95, float(comfort_spot.get("radius", 0.95)))
		eval_candidate.call({
			"kind": "purr",
			"priority": PRIORITY_RITUAL,
			"id": String(comfort_spot.get("id", "cozy_spot")),
			"spot": comfort_spot,
			"verb": "Fusa",
			"world": sp + Vector3(0.0, 0.36, 0.0),
			"hold_required": true,
			"action": "cat_paw",
		}, rad + 0.15)

	return best
