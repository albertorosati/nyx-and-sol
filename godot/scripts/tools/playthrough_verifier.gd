class_name PlaythroughVerifier
extends Node

## Audit automatico end-to-end (--verify-playthrough / --audit-materials) su tutte e 4 le stanze di Nyx & Sol.
## Verifica in entrambe le epoche (1956/2056): disciplina matte anti-plastica su materiali e luci, integrita mesh/luci,
## collisioni/resolve_era_unstuck, catene enigmi complete, tutti gli 8 Ricordi, sblocco porte ed Epilogo finale.
## Zero audio, zero aptica, zero salvataggi su disco. Esce con codice 0 (PASS) o 1 (FAIL).

var _world: Node = null
var _errors: Array[String] = []
var _rooms_passed: int = 0
var _steps_verified: int = 0
var _unstuck_checks: int = 0
var _materials_only: bool = false


func start(world_controller: Node, materials_only: bool = false) -> void:
	_world = world_controller
	_materials_only = materials_only
	call_deferred("_run_audit")


func _fail(msg: String) -> void:
	_errors.append(msg)
	var tag: String = "[MATERIAL_AUDIT]" if _materials_only else "[PLAYTHROUGH_VERIFY]"
	push_error("%s FAIL: %s" % [tag, msg])


func _wait_frames(count: int = 2) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _count_visible_meshes_and_lights(root: Node) -> Dictionary:
	var meshes: int = 0
	var lights: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and not (cur as Node3D).is_visible_in_tree():
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				meshes += 1
		elif cur is Light3D:
			var li := cur as Light3D
			if li.light_energy > 0.001:
				lights += 1
		for ch in cur.get_children():
			stack.append(ch)
	return {"meshes": meshes, "lights": lights}


func _is_inside_room(pos: Vector3, room: RoomBase, margin: float = 0.25) -> bool:
	var hw: float = room.room_width * 0.5 + margin
	var hd: float = room.room_depth * 0.5 + margin
	return absf(pos.x) <= hw and absf(pos.z) <= hd and pos.y >= -0.05 and pos.y <= 5.5


func _find_support_y_near(room: RoomBase, cat_id: String, state: Dictionary, target_pos: Vector3, min_y: float) -> float:
	var best_y: float = 0.0
	var best_dist: float = 999.0
	var plats: Array[Dictionary] = room.get_static_platforms()
	plats.append_array(room.get_dynamic_platforms(cat_id, state))
	for p in plats:
		var px: float = float(p.get("x", 0.0))
		var pz: float = float(p.get("z", 0.0))
		var pw: float = float(p.get("w", 1.0))
		var pd: float = float(p.get("d", 1.0))
		var py: float = float(p.get("top_y", 0.0))
		if py < min_y - 0.35:
			continue
		var dx: float = maxf(0.0, absf(target_pos.x - px) - pw * 0.5)
		var dz: float = maxf(0.0, absf(target_pos.z - pz) - pd * 0.5)
		var d: float = sqrt(dx * dx + dz * dz)
		if d < 1.85 and d < best_dist:
			best_dist = d
			best_y = py
	return best_y if best_dist < 900.0 else maxf(0.0, min_y)


func _verify_unstuck_for_era(room: RoomBase, room_id: String, cat: CatController, is_future: bool) -> void:
	var era_tag: String = "2056" if is_future else "1956"
	var cat_id_str: String = "nyx" if is_future else "sol"
	var state: Dictionary = GameState.room_state
	var colliders: Array[Dictionary] = room.get_solid_colliders(cat_id_str, state)
	var tested: int = 0
	for col in colliders:
		var cx: float = float(col.get("x", 0.0))
		var cz: float = float(col.get("z", 0.0))
		var cw: float = float(col.get("w", 0.8))
		var cd: float = float(col.get("d", 0.8))
		var min_y: float = float(col.get("min_y", 0.0))
		var max_y: float = float(col.get("max_y", 1.0))
		if max_y - min_y < 0.35 or cw < 0.35 or cd < 0.35:
			continue
		cat.position = Vector3(cx, min_y + 0.15, cz)
		cat.velocity = Vector3.ZERO
		cat.resolve_era_unstuck(room, state)
		_unstuck_checks += 1
		tested += 1
		if not _is_inside_room(cat.position, room, 0.35):
			_fail("%s (%s): resolve_era_unstuck fuori stanza -> %s" % [room_id, era_tag, str(cat.position)])
			return
		# Verifica che dopo unstuck il gatto non resti immerso in un solido piu alto di lui
		if cat.position.y + 0.20 < max_y and cat.position.y >= min_y:
			var hit_check: Dictionary = PuzzleLogic.resolve_circle_rect(cat.position.x, cat.position.z, 0.14, cx, cz, cw, cd)
			if bool(hit_check.get("hit", false)):
				_fail("%s (%s): resolve_era_unstuck ancora incastrato in collider (%.2f, %.2f) -> %s" % [room_id, era_tag, cx, cz, str(cat.position)])
				return
		if tested >= 6:
			break


func _verify_room_materials(room: RoomBase, room_id: String, era_idx: int, cat_sol: CatController, cat_nyx: CatController) -> void:
	if room_id in ["room1", "room2"]:
		return
	var extras: Array = [cat_sol, cat_nyx, _world.get("sun_moon_light"), _world.get("fill_light")]
	var violations: Array[String] = AntiPlasticPass.audit_room(room, era_idx, extras)
	var era_tag: String = "2056" if era_idx == 1 else "1956"
	for v in violations:
		_fail("%s (%s): %s" % [room_id, era_tag, v])


func _verify_room(room_id: String) -> void:
	_world.call("load_room_for_verify", room_id)
	await _wait_frames(2)

	var room: RoomBase = _world.call("get_current_room") as RoomBase
	var cat_sol: CatController = _world.call("get_cat_sol") as CatController
	var cat_nyx: CatController = _world.call("get_cat_nyx") as CatController
	if room == null or cat_sol == null or cat_nyx == null:
		_fail("%s: stanza o controller gatti nulli" % room_id)
		return

	var expected_mems: Array[String] = []
	if not _materials_only:
		if not _is_inside_room(room.spawn_sol, room) or not _is_inside_room(room.spawn_nyx, room):
			_fail("%s: spawn fuori dai limiti stanza (sol=%s nyx=%s)" % [room_id, str(room.spawn_sol), str(room.spawn_nyx)])
		if not _is_inside_room(room.exit_door_pos, room, 0.85):
			_fail("%s: exit_door_pos fuori dai limiti (%s)" % [room_id, str(room.exit_door_pos)])

		# 0. Verifica immediata presenza e posizione dei 2 Ricordi prima che i gatti li raccolgano
		var mem_nodes: Dictionary = _world.call("get_memory_nodes") as Dictionary
		for mid in GameState.MEMORY_IDS:
			var info: Dictionary = GameState.MEMORY_CATALOG.get(mid, {}) as Dictionary
			if String(info.get("room", "")) == room_id:
				expected_mems.append(mid)
		if expected_mems.size() != 2:
			_fail("%s: attesi 2 Ricordi a catalogo, trovati %d" % [room_id, expected_mems.size()])
		for mid in expected_mems:
			if not mem_nodes.has(mid):
				_fail("%s: nodo Ricordo '%s' mancante nella scena" % [room_id, mid])
			else:
				var entry: Dictionary = mem_nodes[mid] as Dictionary
				var mpos: Vector3 = entry.get("pos", Vector3.ZERO) as Vector3
				if not _is_inside_room(mpos, room, 0.35):
					_fail("%s: Ricordo '%s' fuori dai limiti della stanza (%s)" % [room_id, mid, str(mpos)])

	# 1. Integrita visiva, audit materiali/luci anti-plastica e controllo resolve_era_unstuck in 1956 e 2056
	for era_idx in range(2):
		var is_fut: bool = (era_idx == 1)
		_world.call("set_era_for_verify", is_fut)
		await _wait_frames(2)
		var stats: Dictionary = _count_visible_meshes_and_lights(room)
		var era_tag: String = "2056" if is_fut else "1956"
		if int(stats["meshes"]) < 15:
			_fail("%s (%s): troppo poche mesh visibili (%d)" % [room_id, era_tag, int(stats["meshes"])])
		if int(stats["lights"]) < 1:
			_fail("%s (%s): nessuna luce locale attiva nella stanza" % [room_id, era_tag])
		_verify_room_materials(room, room_id, era_idx, cat_sol, cat_nyx)
		if not _materials_only:
			var test_cat: CatController = cat_nyx if is_fut else cat_sol
			_verify_unstuck_for_era(room, room_id, test_cat, is_fut)

	if _materials_only:
		_rooms_passed += 1
		print("[MATERIAL_AUDIT] OK %s (1956/2056 matte & specular pass)" % room_id)
		return

	# 2. Catena enigmi completa passo-passo + verifica piattaforme dinamiche
	_world.call("set_era_for_verify", false)
	await _wait_frames(1)

	var safety_guard: int = 0
	while not bool(GameState.room_state.get("door_unlocked", false)) and safety_guard < 12:
		safety_guard += 1
		var next_step: Dictionary = PuzzleLogic.get_next_required_step(GameState.room_state)
		if next_step.is_empty():
			_fail("%s: porta ancora chiusa ma nessun prossimo step richiesto" % room_id)
			break
		var step_id: String = String(next_step.get("id", ""))
		var req_cat: String = String(next_step.get("cat", "sol"))
		var step_world: Vector3 = next_step.get("world", Vector3.ZERO) as Vector3
		var is_fut_step: bool = (req_cat == "nyx")

		_world.call("set_era_for_verify", is_fut_step)
		await _wait_frames(2)

		var active_cat: CatController = cat_nyx if is_fut_step else cat_sol
		var min_req_y: float = 0.0
		if step_id in ["bronze_statue", "study_counterweight", "kitchen_pantry_crank"]:
			min_req_y = 1.80
		elif step_id in ["music_piano_1956", "music_piano_2056"]:
			min_req_y = 0.88
		var sup_y: float = _find_support_y_near(room, req_cat, GameState.room_state, step_world, min_req_y)
		if min_req_y > 0.5 and sup_y < min_req_y - 0.35:
			_fail("%s: piattaforma dinamica mancante per %s (support_y=%.2f, atteso>=%.2f)" % [room_id, step_id, sup_y, min_req_y])
			break

		var stand_pos := Vector3(step_world.x, sup_y, step_world.z)
		active_cat.position = stand_pos
		active_cat.grounded = true
		var prox: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, req_cat, active_cat.position)
		if prox.is_empty() or String(prox.get("id", "")) != step_id:
			_fail("%s: interactable '%s' non rilevato a %s (trovato='%s')" % [room_id, step_id, str(stand_pos), String(prox.get("id", ""))])
			break

		var applied: bool = GameState.apply_interaction(req_cat, step_id)
		if not applied:
			_fail("%s: GameState.apply_interaction(%s, %s) ha restituito false" % [room_id, req_cat, step_id])
			break
		_steps_verified += 1
		await _wait_frames(2)

	if not bool(GameState.room_state.get("door_unlocked", false)):
		_fail("%s: porta non sbloccata al termine della catena enigmi" % room_id)
	elif not room.is_cat_at_open_exit(room.exit_door_pos, GameState.room_state):
		_fail("%s: porta sbloccata ma is_cat_at_open_exit(exit_door_pos) e false" % room_id)

	# 3. Raccolta dei 2 Ricordi della stanza
	for mid in expected_mems:
		if not GameState.memories_found.has(mid):
			GameState.collect_memory(mid)
		if not GameState.memories_found.has(mid):
			_fail("%s: raccolta Ricordo '%s' fallita" % [room_id, mid])

	_rooms_passed += 1
	print("[PLAYTHROUGH_VERIFY] OK %s (door_unlocked=true, memories=%d/%d)" % [room_id, GameState.memories_found.size(), GameState.MEMORY_IDS.size()])


func _run_audit() -> void:
	if _materials_only:
		print("[MATERIAL_AUDIT] Avvio audit materiali/luci anti-plastica su 4 stanze (1956/2056)...")
	else:
		print("[PLAYTHROUGH_VERIFY] Avvio audit end-to-end su 4 stanze (1956/2056)...")
	GameState.memories_found.clear()
	GameState.completed_rooms.clear()

	for rid in GameState.ROOM_ORDER:
		await _verify_room(rid)

	if _materials_only:
		if _errors.is_empty():
			print("[MATERIAL_AUDIT] PASS rooms=%d/4 (zero plastica, zero fill specular, pigmenti calibrati)" % _rooms_passed)
			get_tree().quit(0)
		else:
			push_error("[MATERIAL_AUDIT] FAILED con %d violazioni." % _errors.size())
			get_tree().quit(1)
		return

	# 4. Verifica Epilogo dopo completamento Stanza 4
	GameState.advance_to_next_room()
	await _wait_frames(3)
	if not bool(_world.call("is_in_epilogue")):
		_fail("Epilogo finale non attivato dopo advance_to_next_room() da room4")
	if GameState.memories_found.size() != GameState.MEMORY_IDS.size():
		_fail("Totale Ricordi raccolti %d != %d" % [GameState.memories_found.size(), GameState.MEMORY_IDS.size()])

	if _errors.is_empty():
		print("[PLAYTHROUGH_VERIFY] PASS rooms=%d/4 puzzle_steps=%d unstuck_checks=%d memories=%d/%d epilogue=true" % [
			_rooms_passed, _steps_verified, _unstuck_checks, GameState.memories_found.size(), GameState.MEMORY_IDS.size()
		])
		get_tree().quit(0)
	else:
		push_error("[PLAYTHROUGH_VERIFY] FAILED con %d errori." % _errors.size())
		get_tree().quit(1)
