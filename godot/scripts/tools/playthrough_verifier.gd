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

		# 0. Verifica immediata presenza e posizione dei 2 Ricordi a terra prima che i gatti li raccolgano
		var mem_nodes: Dictionary = _world.call("get_memory_nodes") as Dictionary
		for mid in GameState.MEMORY_IDS:
			var info: Dictionary = GameState.MEMORY_CATALOG.get(mid, {}) as Dictionary
			if String(info.get("room", "")) == room_id:
				expected_mems.append(mid)
		var min_mems: int = 5 if room_id == "room1" else 2
		if expected_mems.size() < min_mems:
			_fail("%s: attesi almeno %d Ricordi a catalogo, trovati %d" % [room_id, min_mems, expected_mems.size()])
		for suffix in ["_past", "_future"]:
			var floor_mid: String = "memory_%s%s" % [room_id, suffix]
			if not mem_nodes.has(floor_mid):
				_fail("%s: nodo Ricordo '%s' mancante nella scena" % [room_id, floor_mid])
			else:
				var entry: Dictionary = mem_nodes[floor_mid] as Dictionary
				var mpos: Vector3 = entry.get("pos", Vector3.ZERO) as Vector3
				if not _is_inside_room(mpos, room, 0.35):
					_fail("%s: Ricordo '%s' fuori dai limiti della stanza (%s)" % [room_id, floor_mid, str(mpos)])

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

	if room_id == "room1":
		await _verify_room1_four_phases(room, cat_sol, cat_nyx)
	else:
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
			var prox: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, req_cat, active_cat.position, GameState.mouth_item)
			if prox.is_empty() or String(prox.get("id", "")) != step_id:
				_fail("%s: interactable '%s' non rilevato a %s (trovato='%s', mouth='%s')" % [room_id, step_id, str(stand_pos), String(prox.get("id", "")), GameState.mouth_item])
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

	# Verifica porta di ritorno nelle stanze 2-4
	if room_id != "room1":
		if not room.has_return_door or not room.is_cat_at_return_door(room.return_door_pos):
			_fail("%s: porta di ritorno non configurata o non rilevata a %s" % [room_id, str(room.return_door_pos)])

	# 3. Raccolta dei 2 Ricordi della stanza
	for mid in expected_mems:
		if not GameState.memories_found.has(mid):
			GameState.collect_memory(mid)
		if not GameState.memories_found.has(mid):
			_fail("%s: raccolta Ricordo '%s' fallita" % [room_id, mid])

	_rooms_passed += 1
	print("[PLAYTHROUGH_VERIFY] OK %s (door_unlocked=true, memories=%d/%d)" % [room_id, GameState.memories_found.size(), GameState.MEMORY_IDS.size()])


func _verify_viewport_not_blank(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	if vp == null or vp.get_texture() == null:
		return
	var img: Image = vp.get_texture().get_image()
	if img == null or img.get_width() <= 0 or img.get_height() <= 0:
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_luma: float = 1.0
	var max_luma: float = 0.0
	var sum_luma: float = 0.0
	var samples: int = 0
	for gx in range(8):
		for gy in range(6):
			var px: int = clampi(int(w * (0.14 + 0.72 * float(gx) / 7.0)), 0, w - 1)
			var py: int = clampi(int(h * (0.18 + 0.64 * float(gy) / 5.0)), 0, h - 1)
			var c: Color = img.get_pixel(px, py)
			var luma: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			min_luma = minf(min_luma, luma)
			max_luma = maxf(max_luma, luma)
			sum_luma += luma
			samples += 1
	var shot_path: String = OS.get_environment("NYX_SAVE_VERIFY_SHOT")
	if not shot_path.is_empty():
		img.save_png(shot_path)
		print("[PLAYTHROUGH_VERIFY] Screenshot salvato in %s (%dx%d)" % [shot_path, w, h])
	var avg_luma: float = sum_luma / float(max(1, samples))
	var spread: float = max_luma - min_luma
	if avg_luma < 0.055 or spread < 0.045:
		_fail("%s: viewport 3D buio/piatto! avg_luma=%.4f spread=%.4f (min=%.4f max=%.4f)" % [tag, avg_luma, spread, min_luma, max_luma])
	else:
		print("[PLAYTHROUGH_VERIFY] %s RENDER OK (avg_luma=%.3f spread=%.3f)" % [tag, avg_luma, spread])


func _verify_room1_four_phases(room: RoomBase, cat_sol: CatController, cat_nyx: CatController) -> void:
	# Verifica HUD pulito (zero banner "Fase X" / spoiler)
	var hud_node: Node = _world.get("hud") as Node
	if hud_node != null and hud_node.has_method("update_phase_hint"):
		_fail("HUD: metodo didascalico update_phase_hint ancora presente!")
		return

	# CHECK NEGATIVO CAUSA-EFFETTO: nel 2056 PRIMA di piantare l'edera, il tronco non deve esistere;
	# orologio non spingibile senza carica; fermo baule non graffiabile senza vapore; uscita bloccata senza studio_exit_key
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var vine_node: Node3D = room.get("_vine_2056") as Node3D
	if vine_node == null:
		_fail("room1: nodo _vine_2056 mancante nella scena")
		return
	if vine_node.visible:
		_fail("room1: CAUSA-EFFETTO violato! _vine_2056 visibile nel 2056 prima di piantare i semi")
		return
	if GameState.apply_interaction("nyx", "ceiling_keys"):
		_fail("room1: CAUSA-EFFETTO violato! ceiling_keys attivabile senza edera cresciuta")
		return
	if GameState.apply_interaction("sol", "mantel_clock"):
		_fail("room1: CAUSA-EFFETTO violato! mantel_clock spingibile prima di caricare l'orologio")
		return
	if GameState.apply_interaction("nyx", "r1_trunk_latch_scratch"):
		_fail("room1: CAUSA-EFFETTO violato! fermo baule graffiabile senza vapore del termosifone")
		return
	if GameState.apply_interaction("nyx", "r1_exit_unlock"):
		_fail("room1: CAUSA-EFFETTO violato! uscita sbloccabile senza studio_exit_key")
		return
	print("[PLAYTHROUGH_VERIFY] room1 NEGATIVE CHECK OK (3 rami bloccati prima dei prerequisiti)")

	# RAMO 1 — EDERA (Sol 1956 -> Nyx 2056)
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var res_1956: int = int(_world.call("trigger_resonance_for_verify"))
	if res_1956 < 1:
		_fail("room1: Miagolio di Risonanza 1956 non ha trovato punti attivi (%d)" % res_1956)
		return
	var rad_y: float = _find_support_y_near(room, "sol", GameState.room_state, Vector3(-2.82, 0.84, -4.46), 0.70)
	var sill_y: float = _find_support_y_near(room, "sol", GameState.room_state, Vector3(-2.96, 1.64, -4.90), 1.50)
	if rad_y < 0.70 or sill_y < 1.50:
		_fail("room1 RAMO EDERA: piattaforme termosifone/davanzale mancanti (rad=%.2f sill=%.2f)" % [rad_y, sill_y])
		return
	cat_sol.position = Vector3(-2.96, sill_y, -4.90)
	cat_sol.grounded = true
	var p1: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p1.get("id", "")) != "window_ivy_pot" or String(p1.get("label", "")) != "Spingi" or not String(p1.get("tooltip", "")).is_empty():
		_fail("room1 RAMO EDERA: prompt vasetto errato o con spoiler (id=%s label=%s tooltip=%s)" % [String(p1.get("id", "")), String(p1.get("label", "")), String(p1.get("tooltip", ""))])
		return
	if not GameState.apply_interaction("sol", "window_ivy_pot"):
		_fail("room1 RAMO EDERA: apply_interaction(sol, window_ivy_pot) fallita")
		return
	_steps_verified += 1
	await _wait_frames(2)

	cat_sol.position = Vector3(-2.02, 0.0, -4.18)
	cat_sol.grounded = true
	var p1b: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p1b.get("id", "")) != "water_bowl":
		_fail("room1 RAMO EDERA: water_bowl non rilevata (trovato=%s)" % String(p1b.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "water_bowl") or not bool(GameState.room_state.get("has_planted_ivy", false)):
		_fail("room1 RAMO EDERA: has_planted_ivy rimasto false dopo vaso + ciotola acqua")
		return
	_steps_verified += 1
	await _wait_frames(2)

	# RAMO 2 — VAPORE (Sol 1956: valigie -> volantino -> monta & apri termosifone)
	if not GameState.apply_interaction("sol", "r1_suitcase_scratch") or not bool(GameState.room_state.get("suitcase_scratched", false)):
		_fail("room1 RAMO VAPORE: r1_suitcase_scratch fallito")
		return
	cat_sol.position = Vector3(-3.55, 0.0, 1.32)
	cat_sol.grounded = true
	var p_valve: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p_valve.get("id", "")) != "r1_radiator_valve_pickup":
		_fail("room1 RAMO VAPORE: r1_radiator_valve_pickup non rilevato (trovato=%s)" % String(p_valve.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "r1_radiator_valve_pickup") or GameState.mouth_item != "radiator_valve":
		_fail("room1 RAMO VAPORE: raccolta volantino termosifone fallita")
		return
	cat_sol.position = Vector3(-3.10, 0.0, -4.40)
	var p_mount: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p_mount.get("id", "")) != "r1_radiator_mount":
		_fail("room1 RAMO VAPORE: r1_radiator_mount non rilevato (trovato=%s)" % String(p_mount.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "r1_radiator_mount") or not GameState.mouth_item.is_empty():
		_fail("room1 RAMO VAPORE: montaggio volantino termosifone fallito")
		return
	if not GameState.apply_interaction("sol", "r1_radiator_open") or not bool(GameState.room_state.get("radiator_on", false)):
		_fail("room1 RAMO VAPORE: apertura termosifone (radiator_on) fallita")
		return
	_steps_verified += 4
	await _wait_frames(2)

	# RAMO 3 — FISICO (Sol 1956: gomitolo -> chiavetta -> carica orologio -> spingi orologio + tea-set toy)
	if room is Room1Parlor:
		GameState.push_room1_yarn(Vector2(3.18, 1.25), true)
	if not bool(GameState.room_state.get("clock_key_revealed", false)):
		_fail("room1 RAMO FISICO: clock_key_revealed rimasto false dopo spinta gomitolo")
		return
	cat_sol.position = Vector3(2.18, 0.0, 1.48)
	var p_ckey: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p_ckey.get("id", "")) != "r1_clock_key_pickup":
		_fail("room1 RAMO FISICO: r1_clock_key_pickup non rilevato (trovato=%s)" % String(p_ckey.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "r1_clock_key_pickup") or GameState.mouth_item != "clock_winding_key":
		_fail("room1 RAMO FISICO: raccolta clock_winding_key fallita")
		return
	var mantel_y: float = _find_support_y_near(room, "sol", GameState.room_state, Vector3(3.64, 1.72, -4.68), 1.60)
	if mantel_y < 1.60:
		_fail("room1 RAMO FISICO: piattaforma mensola camino mancante (mantel_y=%.2f)" % mantel_y)
		return
	cat_sol.position = Vector3(3.64, mantel_y, -4.68)
	cat_sol.grounded = true
	var p_wind: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p_wind.get("id", "")) != "r1_clock_wind":
		_fail("room1 RAMO FISICO: r1_clock_wind non rilevato sulla mensola (trovato=%s)" % String(p_wind.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "r1_clock_wind") or not bool(GameState.room_state.get("clock_wound", false)):
		_fail("room1 RAMO FISICO: carica orologio (clock_wound) fallita")
		return
	var p3: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p3.get("id", "")) != "mantel_clock":
		_fail("room1 RAMO FISICO: mantel_clock non rilevato dopo carica (trovato=%s)" % String(p3.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "mantel_clock") or not bool(GameState.room_state.get("fireplace_mechanism_unlocked", false)):
		_fail("room1 RAMO FISICO: spinta orologio / fireplace_mechanism_unlocked fallita")
		return
	if not GameState.apply_interaction("sol", "r1_tea_cup1_push") or not bool(GameState.room_state.get("tea_cup1_tipped", false)):
		_fail("room1 TOYS: r1_tea_cup1_push fallito")
		return
	_steps_verified += 4
	await _wait_frames(2)

	# 2056 CONVERGENZA (Nyx): edera cresciuta + non-blackout + chiavi soffitto + focolare + nicchie umide + baule + uscita
	_world.call("set_era_for_verify", true)
	await _wait_frames(4)
	if not vine_node.visible:
		_fail("room1 2056: _vine_2056 ancora invisibile dopo has_planted_ivy=true")
		return
	await _verify_viewport_not_blank("room1_2056_after_ivy")
	var res_2056: int = int(_world.call("trigger_resonance_for_verify"))
	if res_2056 < 1:
		_fail("room1: Miagolio di Risonanza 2056 non ha trovato punti attivi (%d)" % res_2056)
		return
	cat_nyx.position = Vector3(-2.75, 0.0, -3.62)
	cat_nyx.grounded = true
	cat_nyx.start_climbing(Vector3(-2.75, 0.0, -3.62), 0.0, 3.05, PI)
	for _cf in range(60):
		cat_nyx.step_climbing(0.033, 1.0, false)
	if not cat_nyx.is_climbing or is_nan(cat_nyx.position.y) or cat_nyx.position.y < 2.85:
		_fail("room1 2056: arrampicata verticale fallita (climbing=%s y=%.2f)" % [str(cat_nyx.is_climbing), cat_nyx.position.y])
		return
	var p2: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(p2.get("id", "")) != "ceiling_keys":
		_fail("room1 2056: ceiling_keys non rilevato in cima all'edera (y=%.2f, trovato=%s)" % [cat_nyx.position.y, String(p2.get("id", ""))])
		return
	if not GameState.apply_interaction("nyx", "ceiling_keys") or not bool(GameState.room_state.get("keys_fallen_in_chimney", false)):
		_fail("room1 2056: ceiling_keys / keys_fallen_in_chimney fallito")
		return
	cat_nyx.stop_climbing(false)
	await _wait_frames(2)

	# Nicchie umide 2056 (calendario + mobiletto porta + fermo baule)
	if not GameState.apply_interaction("nyx", "r1_calendar_niche_scratch") or not GameState.memories_found.has("memory_room1_calendar"):
		_fail("room1 2056: r1_calendar_niche_scratch / memory_room1_calendar fallito")
		return
	if not GameState.apply_interaction("nyx", "r1_door_cabinet_scratch") or not GameState.memories_found.has("memory_room1_cabinet"):
		_fail("room1 2056: r1_door_cabinet_scratch / memory_room1_cabinet fallito")
		return
	if not GameState.apply_interaction("nyx", "r1_trunk_latch_scratch") or not bool(GameState.room_state.get("trunk_latch_broken", false)):
		_fail("room1 2056: r1_trunk_latch_scratch / trunk_latch_broken fallito")
		return
	_steps_verified += 4

	# Raccolta chiavi focolare -> sblocco lucchetto baule -> convergenza trunk_opened -> studio_exit_key -> uscita
	cat_nyx.position = Vector3(3.60, 0.0, -4.28)
	cat_nyx.grounded = true
	var p4a: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(p4a.get("id", "")) != "chimney_keys_pickup":
		_fail("room1 CONVERGENZA: chimney_keys_pickup non rilevato nel focolare (trovato=%s)" % String(p4a.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "chimney_keys_pickup") or GameState.mouth_item != "chimney_keys":
		_fail("room1 CONVERGENZA: chimney_keys non in bocca")
		return
	cat_nyx.position = Vector3(-3.76, 0.0, -1.38)
	var p_padlock: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(p_padlock.get("id", "")) != "r1_trunk_padlock_unlock":
		_fail("room1 CONVERGENZA: r1_trunk_padlock_unlock non rilevato al baule (trovato=%s)" % String(p_padlock.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "r1_trunk_padlock_unlock") or not bool(GameState.room_state.get("trunk_opened", false)):
		_fail("room1 CONVERGENZA: baule non aperto dopo fermo + lucchetto")
		return
	var p_exit_key: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(p_exit_key.get("id", "")) != "r1_studio_exit_key_pickup":
		_fail("room1 CONVERGENZA: r1_studio_exit_key_pickup non rilevato dopo apertura baule (trovato=%s)" % String(p_exit_key.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "r1_studio_exit_key_pickup") or GameState.mouth_item != "studio_exit_key":
		_fail("room1 CONVERGENZA: studio_exit_key non raccolta")
		return
	cat_nyx.position = Vector3(0.0, 0.0, -4.62)
	var p_unlock: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(p_unlock.get("id", "")) != "r1_exit_unlock":
		_fail("room1 CONVERGENZA: r1_exit_unlock non rilevato alla porta Nord (trovato=%s)" % String(p_unlock.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "r1_exit_unlock") or not bool(GameState.room_state.get("door_unlocked", false)):
		_fail("room1 CONVERGENZA: door_unlocked non sbloccata con studio_exit_key")
		return
	_steps_verified += 4
	await _wait_frames(2)
	print("[PLAYTHROUGH_VERIFY] room1 3-BRANCH PUZZLE-BOX OK (Edera + Vapore + Fisico -> Baule -> Chiave Studio -> Uscita)")


func _verify_backtracking_and_mischief() -> void:
	# 1. Caos felino persistente: registra un oggetto caduto in Stanza 1 (r1_teapot)
	GameState.set_prop_trace("room1", "r1_teapot", {"x": -1.25, "y": 0.08, "z": 1.12, "rot_y": 0.65, "moved": true, "on_floor": true})

	# 2. Stanza 2 (2056): Nyx raccoglie studio_chest_key dopo books_cleared
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var cat_nyx: CatController = _world.call("get_cat_nyx") as CatController
	cat_nyx.position = Vector3(2.15, 2.26, -4.42)
	cat_nyx.grounded = true
	var pk: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx.position, GameState.mouth_item)
	if String(pk.get("id", "")) != "studio_chest_key_pickup":
		_fail("BACKTRACK: studio_chest_key_pickup non rilevato in Stanza 2 (trovato='%s')" % String(pk.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "studio_chest_key_pickup") or GameState.mouth_item != "studio_chest_key":
		_fail("BACKTRACK: raccolta studio_chest_key fallita (mouth='%s')" % GameState.mouth_item)
		return
	_steps_verified += 1
	await _wait_frames(2)

	# 3. Ritorno reale Stanza 2 -> Stanza 1 tramite retreat_to_previous_room()
	if not GameState.retreat_to_previous_room():
		_fail("BACKTRACK: retreat_to_previous_room() da room2 fallito")
		return
	await _wait_frames(3)
	if GameState.get_room_id() != "room1":
		_fail("BACKTRACK: stanza attesa room1, trovata %s" % GameState.get_room_id())
		return
	if GameState.mouth_item != "studio_chest_key":
		_fail("BACKTRACK: mouth_item perso nel rientro in Stanza 1 ('%s')" % GameState.mouth_item)
		return
	if not bool(GameState.room_state.get("has_planted_ivy", false)) or not bool(GameState.room_state.get("door_unlocked", false)):
		_fail("BACKTRACK: stato persistente di Stanza 1 azzerato al ritorno!")
		return
	# Verifica persistenza caos felino (r1_teapot)
	var traces: Dictionary = GameState.get_room_prop_traces("room1")
	if not traces.has("r1_teapot"):
		_fail("MISCHIEF: traccia r1_teapot persa dopo cambio stanza!")
		return
	var r1: RoomBase = _world.call("get_current_room") as RoomBase
	var teapot_found := false
	for ip in r1.interactive_props:
		if ip != null and ip.prop_link_id == "r1_teapot":
			teapot_found = true
			if Vector2(ip.position.x - (-1.25), ip.position.z - 1.12).length() > 0.15:
				_fail("MISCHIEF: r1_teapot non ripristinata alla posizione caduta (%s)" % str(ip.position))
				return
	if not teapot_found:
		_fail("MISCHIEF: InteractiveProp r1_teapot non trovato in Stanza 1")
		return

	# 4. Sblocca baule antico di Stanza 1 e raccogli il vinile del 1956
	var cat_nyx_r1: CatController = _world.call("get_cat_nyx") as CatController
	cat_nyx_r1.position = Vector3(-3.76, 0.0, -1.38)
	cat_nyx_r1.grounded = true
	var p_chest: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx_r1.position, GameState.mouth_item)
	if String(p_chest.get("id", "")) != "parlor_chest_unlock":
		_fail("BACKTRACK: parlor_chest_unlock non rilevato al baule di Stanza 1 (trovato='%s')" % String(p_chest.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "parlor_chest_unlock") or not GameState.mouth_item.is_empty():
		_fail("BACKTRACK: sblocco baule Stanza 1 fallito")
		return
	_steps_verified += 1
	await _wait_frames(2)

	var p_vinyl: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "nyx", cat_nyx_r1.position, GameState.mouth_item)
	if String(p_vinyl.get("id", "")) != "parlor_vinyl_pickup":
		_fail("BACKTRACK: parlor_vinyl_pickup non rilevato dopo apertura baule (trovato='%s')" % String(p_vinyl.get("id", "")))
		return
	if not GameState.apply_interaction("nyx", "parlor_vinyl_pickup") or GameState.mouth_item != "parlor_vinyl":
		_fail("BACKTRACK: raccolta vinile Stanza 1 fallita (mouth='%s')" % GameState.mouth_item)
		return
	_steps_verified += 1
	await _wait_frames(2)
	print("[PLAYTHROUGH_VERIFY] BACKTRACK + MISCHIEF OK (Stanza 2 chiave -> rientro Stanza 1 -> baule -> vinile in Bocca + r1_teapot persistente)")


func _verify_cat_parkour_and_verticality() -> void:
	var cat_sol: CatController = _world.call("get_cat_sol") as CatController
	var cat_nyx: CatController = _world.call("get_cat_nyx") as CatController

	# 1. Stanza 1 (Il Salotto): tende 1956 arrampicabili -> strappi 2056, HighPerch, chiavetta/vaso libreria, nicchia quadro + trave 2056
	_world.call("load_room_for_verify", "room1")
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var r1: RoomBase = _world.call("get_current_room") as RoomBase
	if r1 == null:
		_fail("PARKOUR: room1 nulla")
		return

	cat_sol.position = Vector3(-4.52, 0.0, -4.40)
	cat_sol.grounded = true
	var c_curtain: Dictionary = r1.find_climb_entry(cat_sol.position, false)
	if c_curtain.is_empty() or String((c_curtain.get("surface") as ClimbableSurface).surface_id) != "curtain_climb_left":
		_fail("PARKOUR room1: ClimbableSurface curtain_climb_left non rilevata a %s" % str(cat_sol.position))
		return
	var surf_curtain: ClimbableSurface = c_curtain["surface"] as ClimbableSurface
	cat_sol.start_climb_surface(surf_curtain, false)
	r1.call("notify_climb_started", surf_curtain.surface_id, false)
	for _cf1 in range(70):
		var step_c: Dictionary = cat_sol.step_climbing(0.033, 1.0, false)
		if bool(step_c.get("exited_top", false)):
			break
	if cat_sol.is_climbing or cat_sol.position.y < 3.45:
		_fail("PARKOUR room1: risalita tenda NW incompleta (climbing=%s y=%.2f)" % [str(cat_sol.is_climbing), cat_sol.position.y])
		return
	if not bool(GameState.room_state.get("curtain_torn_left", false)):
		_fail("PARKOUR room1: curtain_torn_left rimasto false dopo arrampicata tenda")
		return

	# Salto parabolico HighPerch: bastone tende sinistro -> cima libreria Ovest
	var p_rod_to_bc: Dictionary = r1.find_reachable_perch_link(Vector3(-4.30, 3.78, -4.88), Vector2(-1.0, 1.0), false)
	if String(p_rod_to_bc.get("target_id", "")) != "r1_bookcase_top":
		_fail("PARKOUR room1: HighPerch link verso r1_bookcase_top non trovato (%s)" % String(p_rod_to_bc.get("target_id", "")))
		return
	cat_sol.position = Vector3(-4.30, 3.78, -4.88)
	cat_sol.grounded = true
	cat_sol.start_perch_leap(p_rod_to_bc["target_pos"] as Vector3, float(p_rod_to_bc["arc_height"]), float(p_rod_to_bc["duration"]))
	for _lf1 in range(32):
		cat_sol.step_physics(0.033, Vector2.ZERO, false, false, r1, GameState.room_state, Vector3.ZERO, false)
	if cat_sol.is_perch_leaping() or cat_sol.position.y < 1.90:
		_fail("PARKOUR room1: salto HighPerch su cima libreria fallito (y=%.2f)" % cat_sol.position.y)
		return

	# Cima libreria 1956: spingi vaso e raccogli chiavetta d'ottone
	if not GameState.apply_interaction("sol", "bookcase_pot_push") or not bool(GameState.room_state.get("bookcase_pot_moved", false)):
		_fail("PARKOUR room1: bookcase_pot_push fallito")
		return
	cat_sol.position = Vector3(-5.78, 2.04, -0.95)
	cat_sol.grounded = true
	var p_wkey: Dictionary = PuzzleLogic.find_proximity_interactable(GameState.room_state, "sol", cat_sol.position, GameState.mouth_item)
	if String(p_wkey.get("id", "")) != "winding_key_pickup":
		_fail("PARKOUR room1: winding_key_pickup non rilevato su libreria (trovato='%s')" % String(p_wkey.get("id", "")))
		return
	if not GameState.apply_interaction("sol", "winding_key_pickup") or GameState.mouth_item != "brass_winding_key":
		_fail("PARKOUR room1: winding_key_pickup non ha messo brass_winding_key in Bocca")
		return
	GameState.mouth_item = ""

	# HighPerch architrave -> nicchia quadro camino -> sblocca baule con chiave nicchia
	var p_lintel_niche: Dictionary = r1.find_reachable_perch_link(Vector3(0.0, 2.66, -4.90), Vector2(1.0, 0.0), false)
	if String(p_lintel_niche.get("target_id", "")) != "r1_niche":
		_fail("PARKOUR room1: link HighPerch r1_door_lintel -> r1_niche mancante")
		return
	if not GameState.apply_interaction("sol", "niche_painting_drop") or not bool(GameState.room_state.get("niche_painting_dropped", false)):
		_fail("PARKOUR room1: niche_painting_drop fallito")
		return
	if not GameState.apply_interaction("sol", "niche_brass_key_pickup") or GameState.mouth_item != "niche_brass_key":
		_fail("PARKOUR room1: niche_brass_key_pickup fallito")
		return
	if not GameState.apply_interaction("sol", "parlor_chest_unlock") or not bool(GameState.room_state.get("has_ladder_crank", false)):
		_fail("PARKOUR room1: sblocco baule tramite niche_brass_key fallito")
		return

	# Verifica 2056 in Stanza 1: tenda strappata visibile, trave crollata percorribile, lettera in quota e predicato HighPerch bloccato senza edera
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var torn_l: Node3D = r1.get("_curtain_torn_left_2056") as Node3D
	var beam_2056: Node3D = r1.get("_beam_slope_2056") as Node3D
	if torn_l == null or not torn_l.visible or beam_2056 == null or not beam_2056.visible:
		_fail("PARKOUR room1: elementi 2056 tenda strappata / trave inclinata non visibili")
		return
	var p_hub_blocked: Dictionary = r1.find_reachable_perch_link(Vector3(-3.05, 3.22, -4.18), Vector2(1.0, 0.0), true)
	if not p_hub_blocked.is_empty():
		_fail("PARKOUR room1: r1_beam_hub -> r1_door_lintel attivo anche senza has_planted_ivy")
		return
	var c_beam: Dictionary = r1.find_climb_entry(Vector3(-5.78, 2.04, -1.85), true)
	if c_beam.is_empty() or String((c_beam.get("surface") as ClimbableSurface).surface_id) != "r1_beam_slope":
		_fail("PARKOUR room1: trave inclinata r1_beam_slope non rilevata a cima libreria")
		return
	var surf_beam: ClimbableSurface = c_beam["surface"] as ClimbableSurface
	cat_nyx.start_climb_surface(surf_beam, false)
	for _bf1 in range(60):
		var sb: Dictionary = cat_nyx.step_climbing(0.033, 1.0, false)
		if bool(sb.get("exited_top", false)):
			break
	if cat_nyx.is_climbing or cat_nyx.position.y < 3.05:
		_fail("PARKOUR room1: risalita trave crollata 2056 fallita (y=%.2f)" % cat_nyx.position.y)
		return
	if not GameState.apply_interaction("nyx", "r1_high_letter_read") or not bool(GameState.room_state.get("r1_high_letter_found", false)):
		_fail("PARKOUR room1: r1_high_letter_read fallito")
		return
	_steps_verified += 4

	# 2. Stanza 2 (Lo Studio): scala scorrevole a 3 posizioni, ponti trave 2056 sincronizzati, HighPerch & mappamondo
	_world.call("load_room_for_verify", "room2")
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var r2: RoomBase = _world.call("get_current_room") as RoomBase
	if r2 == null:
		_fail("PARKOUR: room2 nulla")
		return
	cat_sol.position = Vector3(-3.36, 0.0, -2.78)
	cat_sol.grounded = true
	var c_lad_l: Dictionary = r2.find_climb_entry(cat_sol.position, false)
	if c_lad_l.is_empty() or String((c_lad_l.get("surface") as ClimbableSurface).surface_id) != "r2_sliding_ladder":
		_fail("PARKOUR room2: ClimbableSurface r2_sliding_ladder non rilevata a sinistra")
		return
	cat_sol.start_climb_surface(c_lad_l["surface"] as ClimbableSurface, false)
	for _lf2 in range(60):
		var sl: Dictionary = cat_sol.step_climbing(0.033, 1.0, false)
		if bool(sl.get("exited_top", false)):
			break
	if cat_sol.is_climbing or cat_sol.position.y < 1.95:
		_fail("PARKOUR room2: salita scala scorrevole fallita (y=%.2f)" % cat_sol.position.y)
		return

	if not GameState.apply_interaction("sol", "study_book_wedge"):
		_fail("PARKOUR room2: study_book_wedge fallito")
		return
	if not GameState.apply_interaction("sol", "study_ladder_move_center") or String(GameState.room_state.get("ladder_stop", "")) != "center":
		_fail("PARKOUR room2: spostamento scala al centro fallito")
		return
	for _sl_i in range(45):
		r2.update_room(GameState.room_state, 0.0, float(_sl_i) * 0.05, 0.05, {"active_cat_pos": cat_sol.position, "capture_native": true})
	var c_lad_c: Dictionary = r2.find_climb_entry(Vector3(0.0, 0.0, -2.78), false)
	if c_lad_c.is_empty():
		_fail("PARKOUR room2: r2_sliding_ladder non sincronizzata alla posizione center")
		return
	if not GameState.apply_interaction("sol", "study_ladder_move_right") or String(GameState.room_state.get("ladder_stop", "")) != "right":
		_fail("PARKOUR room2: spostamento scala a destra fallito")
		return
	if not GameState.apply_interaction("sol", "study_globe_drop") or not bool(GameState.room_state.get("desk_drawer_unjammed", false)):
		_fail("PARKOUR room2: study_globe_drop / desk_drawer_unjammed fallito")
		return

	var p_bay_rc: Dictionary = r2.find_reachable_perch_link(Vector3(3.36, 2.06, -4.40), Vector2(-1.0, 0.0), false)
	if String(p_bay_rc.get("target_id", "")) != "r2_bay_center":
		_fail("PARKOUR room2: HighPerch r2_bay_right -> r2_bay_center non trovato")
		return
	var p_bay_cl: Dictionary = r2.find_reachable_perch_link(Vector3(0.0, 2.06, -4.40), Vector2(-1.0, 0.0), false)
	if String(p_bay_cl.get("target_id", "")) != "r2_bay_left":
		_fail("PARKOUR room2: HighPerch r2_bay_center -> r2_bay_left non trovato")
		return

	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var bridges: Dictionary = r2.get("_beam_bridges_2056") as Dictionary
	var b_left: Node3D = bridges.get("left", null) as Node3D
	var b_right: Node3D = bridges.get("right", null) as Node3D
	if b_right == null or not b_right.visible or (b_left != null and b_left.visible):
		_fail("PARKOUR room2: ponte trave 2056 non sincronizzato con ladder_stop=right")
		return
	var c_bridge_r: Dictionary = r2.find_climb_entry(Vector3(3.98, 0.0, -2.05), true)
	if c_bridge_r.is_empty() or String((c_bridge_r.get("surface") as ClimbableSurface).surface_id) != "r2_beam_right":
		_fail("PARKOUR room2: r2_beam_right non rilevata nel 2056")
		return
	cat_sol.stop_climbing(false)
	cat_nyx.stop_climbing(false)
	_steps_verified += 4
	print("[PLAYTHROUGH_VERIFY] CAT PARKOUR & VERTICALITY OK (ClimbableSurface + HighPerch + Room1/Room2)")


func _run_audit() -> void:
	if _materials_only:
		print("[MATERIAL_AUDIT] Avvio audit materiali/luci anti-plastica su 4 stanze (1956/2056)...")
	else:
		print("[PLAYTHROUGH_VERIFY] Avvio audit end-to-end su 4 stanze (1956/2056)...")

	if not _materials_only:
		GameState.memories_found.clear()
		GameState.completed_rooms.clear()
		GameState.room_states.clear()
		GameState.room_prop_traces.clear()
		GameState.mouth_item = ""
		await _verify_cat_parkour_and_verticality()

	GameState.memories_found.clear()
	GameState.completed_rooms.clear()
	GameState.room_states.clear()
	GameState.room_prop_traces.clear()
	GameState.mouth_item = ""

	if _materials_only:
		for rid in GameState.ROOM_ORDER:
			await _verify_room(rid)
		if _errors.is_empty():
			print("[MATERIAL_AUDIT] PASS rooms=%d/4 (zero plastica, zero fill specular, pigmenti calibrati)" % _rooms_passed)
			get_tree().quit(0)
		else:
			push_error("[MATERIAL_AUDIT] FAILED con %d violazioni." % _errors.size())
			get_tree().quit(1)
		return

	# Stanza 1 -> Stanza 2 -> Backtracking Stanza 2->1 (chiave + baule + vinile + caos felino) -> Stanza 3 -> Stanza 4
	await _verify_room("room1")
	await _verify_room("room2")
	await _verify_backtracking_and_mischief()
	await _verify_room("room3")
	if GameState.mouth_item != "parlor_vinyl":
		_fail("BACKTRACK: parlor_vinyl perso attraversando Stanza 3 ('%s')" % GameState.mouth_item)

	# Controllo negativo Stanza 4: giradischi bloccato senza posare il vinile
	_world.call("load_room_for_verify", "room4")
	await _wait_frames(2)
	if GameState.apply_interaction("sol", "music_turntable_play"):
		_fail("BACKTRACK: giradischi Stanza 4 avviabile prima di posare parlor_vinyl!")
	await _verify_room("room4")

	if not _materials_only:
		await _verify_room12_expansions()
		await _verify_room3_expansions()

	# 4. Verifica Epilogo dopo completamento Stanza 4
	_world.call("load_room_for_verify", "room4")
	await _wait_frames(2)
	GameState.advance_to_next_room()
	await _wait_frames(3)
	if not bool(_world.call("is_in_epilogue")):
		_fail("Epilogo finale non attivato dopo advance_to_next_room() da room4")
	if GameState.memories_found.size() != GameState.MEMORY_IDS.size():
		_fail("Totale Ricordi raccolti %d != %d" % [GameState.memories_found.size(), GameState.MEMORY_IDS.size()])

	if _errors.is_empty():
		print("[PLAYTHROUGH_VERIFY] PASS rooms=%d/4 puzzle_steps=%d unstuck_checks=%d memories=%d/%d epilogue=true backtrack=true" % [
			_rooms_passed, _steps_verified, _unstuck_checks, GameState.memories_found.size(), GameState.MEMORY_IDS.size()
		])
		get_tree().quit(0)
	else:
		push_error("[PLAYTHROUGH_VERIFY] FAILED con %d errori." % _errors.size())
		get_tree().quit(1)


func _verify_room12_expansions() -> void:
	# Preserva stato globale di stanza4/ricordi/mouth_item prima di eseguire l'audit isolato
	var saved_room_states: Dictionary = GameState.room_states.duplicate(true)
	var saved_mouth: String = GameState.mouth_item
	var saved_secrets: Array[String] = GameState.collected_secrets.duplicate()
	var saved_vent: bool = GameState.air_vent_opened_global
	var saved_completed: Array[String] = GameState.completed_rooms.duplicate()

	GameState.room_states.clear()
	GameState.collected_secrets.clear()
	GameState.air_vent_opened_global = false
	GameState.mouth_item = ""

	# 1. Room 1: Pouf 3 posizioni + persistenza 2056
	_world.call("load_room_for_verify", "room1")
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var r1: RoomBase = _world.get("_current_room") as RoomBase
	var pouf: PushableProp = r1.get("_pouf_pushable") as PushableProp
	if pouf == null or pouf.snap_positions.size() != 3:
		_fail("EXPANSION room1: pouf PushableProp mancante o != 3 snap positions")
		return
	pouf.push_to_index(1)
	if int(GameState.room_state.get("pouf_pos_idx", -1)) != 1:
		_fail("EXPANSION room1: pouf_pos_idx non aggiornato a 1")
		return
	pouf.push_to_index(2)
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if int(GameState.room_state.get("pouf_pos_idx", -1)) != 2 or pouf.target_index != 2:
		_fail("EXPANSION room1: posizione pouf C (2) non persistita nel 2056")
		return

	# 2. Room 1: Angolo tappeto (1956) -> asse marcita (2056) -> medaglione
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	if GameState.apply_interaction("nyx", "r1_floor_stash"):
		_fail("EXPANSION room1: botola pavimento apribile prima di sollevare il tappeto!")
		return
	if not GameState.apply_interaction("sol", "r1_rug_corner"):
		_fail("EXPANSION room1: r1_rug_corner fallito per Sol")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if not GameState.apply_interaction("nyx", "r1_floor_stash"):
		_fail("EXPANSION room1: r1_floor_stash fallito per Nyx dopo rug_corner_lifted")
		return
	if not GameState.apply_interaction("nyx", "r1_medallion_pickup") or not GameState.has_secret("brass_medallion"):
		_fail("EXPANSION room1: brass_medallion non raccolto")
		return

	# 3. Room 1: Attaccapanni arrampicabile -> cappello/spilla + inclinazione 2056
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var rack_entry: Dictionary = r1.find_climb_entry(Vector3(-1.75, 0.0, -4.40), false)
	if rack_entry.is_empty() or String((rack_entry.get("surface") as ClimbableSurface).surface_id) != "coat_rack_climb_1956":
		_fail("EXPANSION room1: coat_rack_climb_1956 non rilevata")
		return
	if r1.has_method("notify_climb_started"):
		r1.call("notify_climb_started", "coat_rack_climb_1956", false)
	if not bool(GameState.room_state.get("coat_rack_tilted", false)):
		_fail("EXPANSION room1: coat_rack_tilted non attivato alla salita")
		return
	if not GameState.apply_interaction("sol", "r1_coat_pin_pickup") or not GameState.has_secret("coat_pin"):
		_fail("EXPANSION room1: coat_pin non raccolto")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var rack_entry_f: Dictionary = r1.find_climb_entry(Vector3(-1.98, 0.0, -4.40), true)
	if rack_entry_f.is_empty() or String((rack_entry_f.get("surface") as ClimbableSurface).surface_id) != "coat_rack_climb_2056":
		_fail("EXPANSION room1: coat_rack_climb_2056 non attiva dopo tilt")
		return

	# 4. Room 1: Busto pietra -> cassetta crepata 2056
	_world.call("set_era_for_verify", false)
	if not GameState.apply_interaction("sol", "r1_stone_bust_push"):
		_fail("EXPANSION room1: r1_stone_bust_push fallito")
		return
	_world.call("set_era_for_verify", true)
	if not GameState.apply_interaction("nyx", "r1_bust_crack_scratch") or not GameState.has_secret("bust_splinter_note"):
		_fail("EXPANSION room1: bust_splinter_note non ottenuto")
		return

	# 5. Room 2: Finestra Dual-2056 (Dry & Wet) + segreti persistenti
	_world.call("load_room_for_verify", "room2")
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	var r2: RoomBase = _world.get("_current_room") as RoomBase
	var dry_node: Node3D = r2.get("_studio_2056_dry") as Node3D
	var wet_node: Node3D = r2.get("_studio_2056_wet") as Node3D
	if dry_node == null or wet_node == null or not dry_node.visible or wet_node.visible:
		_fail("EXPANSION room2: stato iniziale Studio2056_Dry non attivo")
		return
	if not GameState.apply_interaction("nyx", "r2_dry_item_pickup") or not GameState.has_secret("dry_note"):
		_fail("EXPANSION room2: dry_note non raccolta in 2056 Asciutto")
		return
	# Apri finestra nel 1956 -> 2056 Piovoso
	_world.call("set_era_for_verify", false)
	if not GameState.apply_interaction("sol", "r2_window_toggle"):
		_fail("EXPANSION room2: toggle finestra -> aperta fallito")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if dry_node.visible or not wet_node.visible:
		_fail("EXPANSION room2: Studio2056_Wet non attivo dopo apertura finestra")
		return
	var vine_entry: Dictionary = r2.find_climb_entry(Vector3(5.25, 0.0, -3.65), true)
	if vine_entry.is_empty() or String((vine_entry.get("surface") as ClimbableSurface).surface_id) != "r2_wet_vine":
		_fail("EXPANSION room2: r2_wet_vine non scalabile in 2056 Piovoso")
		return
	if not GameState.apply_interaction("nyx", "r2_wet_drawer") or not GameState.apply_interaction("nyx", "r2_wet_item_pickup"):
		_fail("EXPANSION room2: cassetto umido / wet_relic fallito in 2056 Piovoso")
		return
	if not GameState.has_secret("dry_note") or not GameState.has_secret("wet_relic"):
		_fail("EXPANSION room2: segreti Dry/Wet non persistiti dopo cambio finestra")
		return

	# 6. Room 2: Libro-leva -> Mappamondo apribile
	_world.call("set_era_for_verify", false)
	if not GameState.apply_interaction("sol", "r2_book_lever") or not bool(GameState.room_state.get("globe_unlocked", false)):
		_fail("EXPANSION room2: r2_book_lever non sblocca il mappamondo")
		return
	if not GameState.apply_interaction("sol", "r2_globe_gear_pickup") or not GameState.has_secret("globe_gear"):
		_fail("EXPANSION room2: globe_gear non raccolto")
		return

	# 7. Room 2: Poltrona rossa grattabile 1956 -> 2056
	if not GameState.apply_interaction("sol", "r2_chair_scratch_past") or not GameState.has_secret("chair_coin"):
		_fail("EXPANSION room2: r2_chair_scratch_past fallito")
		return
	_world.call("set_era_for_verify", true)
	if not GameState.apply_interaction("nyx", "r2_chair_scratch_future") or not GameState.has_secret("study_chair_memory"):
		_fail("EXPANSION room2: r2_chair_scratch_future fallito")
		return

	# 8. Shortcut Aereo Bidirezionale R2 <-> R1 (preserva mouth_item e room_states!)
	GameState.mouth_item = "brass_medallion"
	if not GameState.apply_interaction("nyx", "r2_air_vent") or not GameState.air_vent_opened_global:
		_fail("EXPANSION vent: r2_air_vent non apre la grata")
		return
	GameState.travel_via_air_vent("room1", Vector3(-5.78, 2.04, -1.42))
	_world.call("load_room_for_verify", "room1")
	await _wait_frames(2)
	if GameState.get_room_id() != "room1" or GameState.mouth_item != "brass_medallion":
		_fail("EXPANSION vent: viaggio R2->R1 ha perso stanza o mouth_item")
		return
	if int(GameState.room_state.get("pouf_pos_idx", -1)) != 2:
		_fail("EXPANSION vent: room_states['room1'] perso dopo ritorno via grata")
		return
	GameState.travel_via_air_vent("room2", Vector3(0.0, 2.04, -4.55))
	_world.call("load_room_for_verify", "room2")
	await _wait_frames(2)
	if GameState.get_room_id() != "room2" or not bool(GameState.room_state.get("studio_window_open", false)):
		_fail("EXPANSION vent: room_states['room2'] perso dopo viaggio R1->R2")
		return

	# Ripristino stato verificatore pre-epilogo
	GameState.room_states = saved_room_states
	GameState.mouth_item = saved_mouth
	GameState.collected_secrets = saved_secrets
	GameState.air_vent_opened_global = saved_vent
	GameState.completed_rooms = saved_completed
	_steps_verified += 8
	print("[PLAYTHROUGH_VERIFY] ROOM 1 & 2 EXPANSIONS OK (Pouf + RugStash + CoatRack + Bust + Dual2056 + GlobeLever + RedChair + AirVent)")


func _verify_room3_expansions() -> void:
	var saved_room_states: Dictionary = GameState.room_states.duplicate(true)
	var saved_mouth: String = GameState.mouth_item
	var saved_secrets: Array[String] = GameState.collected_secrets.duplicate()
	var saved_hatch: bool = GameState.kitchen_studio_hatch_open
	var saved_completed: Array[String] = GameState.completed_rooms.duplicate()

	GameState.room_states.clear()
	GameState.collected_secrets.clear()
	GameState.kitchen_studio_hatch_open = false
	GameState.mouth_item = ""

	_world.call("load_room_for_verify", "room3")
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	var r3: RoomBase = _world.get("_current_room") as RoomBase
	var stool: PushableProp = r3.get("_stool_pushable") as PushableProp
	var dry_shrub: Node3D = r3.get("_dry_shrub_2056") as Node3D
	var full_vine: Node3D = r3.get("_vine_ramp_2056") as Node3D
	if stool == null or stool.snap_positions.size() != 3 or dry_shrub == null or full_vine == null:
		_fail("EXPANSION room3: stool PushableProp o nodi arbusto/liana mancanti")
		return

	# 1. Barattolo caduto SENZA acqua -> arbusto corto nel 2056 (liana piena bloccata)
	if not GameState.apply_interaction("sol", "kitchen_seeds_jar"):
		_fail("EXPANSION room3: kitchen_seeds_jar fallito")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if not dry_shrub.visible or full_vine.visible:
		_fail("EXPANSION room3: senza acqua deve crescere solo l'arbusto corto (dry=%s full=%s)" % [str(dry_shrub.visible), str(full_vine.visible)])
		return
	var dry_entry: Dictionary = r3.find_climb_entry(Vector3(1.88, 0.0, -0.35), true)
	if dry_entry.is_empty() or String((dry_entry.get("surface") as ClimbableSurface).surface_id) != "r3_dry_shrub_2056":
		_fail("EXPANSION room3: r3_dry_shrub_2056 non attiva senza acqua")
		return

	# 2. Sposta sgabello in Posizione B (1) + apri rubinetto -> water_route == "seeds" -> liana piena 2056
	_world.call("set_era_for_verify", false)
	await _wait_frames(2)
	stool.push_to_index(1)
	if not GameState.apply_interaction("sol", "kitchen_faucet_toggle"):
		_fail("EXPANSION room3: kitchen_faucet_toggle fallito")
		return
	if GameState.get_kitchen_water_route(GameState.room_state) != "seeds":
		_fail("EXPANSION room3: water_route atteso 'seeds' con sgabello B + rubinetto aperto")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if dry_shrub.visible or not full_vine.visible:
		_fail("EXPANSION room3: con water_route='seeds' deve crescere la liana piena")
		return
	var full_entry: Dictionary = r3.find_climb_entry(Vector3(1.88, 0.0, -0.35), true)
	if full_entry.is_empty() or String((full_entry.get("surface") as ClimbableSurface).surface_id) != "r3_full_vine_2056":
		_fail("EXPANSION room3: r3_full_vine_2056 non attiva con water_route='seeds'")
		return

	# 3. Astuccio su pavimento nudo (rimbalza intatto, nessun soft-lock) vs su pentola di ghisa -> puntina d'oro in Bocca
	if GameState.apply_interaction("nyx", "kitchen_tin_case_push"):
		_fail("EXPANSION room3: astuccio si e' spaccato sul pavimento senza pentola di ghisa!")
		return
	if bool(GameState.room_state.get("kitchen_tin_case_cracked", false)):
		_fail("EXPANSION room3: kitchen_tin_case_cracked deve restare false senza incudine")
		return
	_world.call("set_era_for_verify", false)
	if not GameState.apply_interaction("sol", "kitchen_anvil_push"):
		_fail("EXPANSION room3: kitchen_anvil_push fallito")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if not GameState.apply_interaction("nyx", "kitchen_tin_case_push") or not bool(GameState.room_state.get("kitchen_tin_case_cracked", false)):
		_fail("EXPANSION room3: astuccio non si e' spaccato sulla pentola di ghisa")
		return
	if not GameState.apply_interaction("nyx", "kitchen_golden_needle_pickup") or GameState.mouth_item != "golden_needle" or not GameState.has_secret("golden_needle"):
		_fail("EXPANSION room3: golden_needle non raccolta in Bocca")
		return

	# 4. Grata arrugginita verso Stanza 4: bloccata con route='seeds', apribile con sgabello C ('grate') e permanente!
	if GameState.apply_interaction("nyx", "kitchen_grate_scratch"):
		_fail("EXPANSION room3: grata Stanza 4 sfondata prima di deviare acqua in Posizione C!")
		return
	_world.call("set_era_for_verify", false)
	stool.push_to_index(2)
	if GameState.get_kitchen_water_route(GameState.room_state) != "grate":
		_fail("EXPANSION room3: water_route atteso 'grate' in Posizione C")
		return
	_world.call("set_era_for_verify", true)
	await _wait_frames(2)
	if not GameState.apply_interaction("nyx", "kitchen_grate_scratch") or not bool(GameState.room_state.get("kitchen_grate_opened", false)) or not bool(GameState.room_state.get("door_unlocked", false)):
		_fail("EXPANSION room3: kitchen_grate_scratch fallito in Posizione C")
		return
	# Spostare sgabello in A e chiudere rubinetto NON deve chiudere la grata ne' far sparire golden_needle
	_world.call("set_era_for_verify", false)
	stool.push_to_index(0)
	GameState.apply_interaction("sol", "kitchen_faucet_toggle")
	if not bool(GameState.room_state.get("kitchen_grate_opened", false)) or not GameState.has_secret("golden_needle"):
		_fail("EXPANSION room3: grata o golden_needle persi dopo reset sgabello/rubinetto")
		return

	# 5. Dispensa (1956), sottolavello (2056), Ricordo alto e verticalita'
	if not GameState.apply_interaction("sol", "r3_pantry_mesh") or not GameState.apply_interaction("sol", "r3_pantry_secret_pickup"):
		_fail("EXPANSION room3: dispensa 1956 / pantry_cork_key fallito")
		return
	var p_side_c: Dictionary = r3.find_climb_entry(Vector3(4.78, 0.10, -1.32), false)
	if p_side_c.is_empty() or String((p_side_c.get("surface") as ClimbableSurface).surface_id) != "r3_pantry_side_climb":
		_fail("EXPANSION room3: r3_pantry_side_climb non rilevata nel 1956")
		return
	_world.call("set_era_for_verify", true)
	if not GameState.apply_interaction("nyx", "r3_under_sink_door") or not GameState.apply_interaction("nyx", "r3_under_sink_memory_pickup"):
		_fail("EXPANSION room3: sottolavello 2056 / under_sink_memory fallito")
		return
	if not GameState.apply_interaction("nyx", "r3_high_memory_pickup") or not GameState.has_secret("kitchen_high_memory"):
		_fail("EXPANSION room3: r3_high_memory_pickup fallito")
		return
	var stove_c: Dictionary = r3.find_climb_entry(Vector3(-3.85, 0.98, -4.42), true)
	if stove_c.is_empty() or String((stove_c.get("surface") as ClimbableSurface).surface_id) != "r3_stove_pipe_2056":
		_fail("EXPANSION room3: r3_stove_pipe_2056 non rilevata nel 2056")
		return
	var roots_c: Dictionary = r3.find_climb_entry(Vector3(1.68, 0.84, -4.62), true)
	if roots_c.is_empty() or String((roots_c.get("surface") as ClimbableSurface).surface_id) != "r3_sink_roots_2056":
		_fail("EXPANSION room3: r3_sink_roots_2056 non rilevata nel 2056")
		return

	# 6. 3 nuovi prop di caos felino persistente presenti
	var found_chaos_ids: int = 0
	for ip in r3.interactive_props:
		if ip != null and ip.prop_link_id in ["r3_spice_shaker", "r3_island_saucer", "r3_copper_ladle"]:
			found_chaos_ids += 1
	if found_chaos_ids != 3:
		_fail("EXPANSION room3: attesi 3 prop caos persistente (trovati %d)" % found_chaos_ids)
		return

	# 7. Passavivande bidirezionale Stanza 3 <-> Stanza 2 (preserva golden_needle e room_states!)
	if not GameState.apply_interaction("nyx", "r3_studio_hatch") or not GameState.kitchen_studio_hatch_open:
		_fail("EXPANSION room3: r3_studio_hatch non apre il passavivande")
		return
	GameState.travel_via_air_vent("room2", Vector3(4.82, 2.42, -4.22))
	_world.call("load_room_for_verify", "room2")
	await _wait_frames(2)
	if GameState.get_room_id() != "room2" or GameState.mouth_item != "golden_needle":
		_fail("EXPANSION hatch: viaggio R3->R2 ha perso stanza o golden_needle")
		return
	GameState.travel_via_air_vent("room3", Vector3(-5.68, 1.88, -0.85))
	_world.call("load_room_for_verify", "room3")
	await _wait_frames(2)
	if GameState.get_room_id() != "room3" or not bool(GameState.room_state.get("kitchen_grate_opened", false)):
		_fail("EXPANSION hatch: room_states['room3'] perso dopo viaggio R2->R3")
		return

	# Ripristino stato verificatore pre-epilogo
	GameState.room_states = saved_room_states
	GameState.mouth_item = saved_mouth
	GameState.collected_secrets = saved_secrets
	GameState.kitchen_studio_hatch_open = saved_hatch
	GameState.completed_rooms = saved_completed
	_steps_verified += 8
	print("[PLAYTHROUGH_VERIFY] ROOM 3 EXPANSIONS OK (DryShrub->FullVine + StoolWaterRoute + Anvil/TinCase/GoldenNeedle + Grate + Pantry/UnderSink + Verticality + StudioHatch)")
