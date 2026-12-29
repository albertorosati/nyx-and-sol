class_name AmbientInteractables
extends Node3D

## Gestore leggero delle interazioni fisiche ambientali dei gatti (Sol & Nyx):
## 1) Micro-oggetti spingibili/colpibili con Zampa (gomitoli, barattoli, tazze, libri, calcinacci)
##    con rotolamento/scivolamento morbido dentro i limiti stanza (senza mai bloccare il gatto).
## 2) Reazioni al passaggio: felci/foglie/fogli oscillano elasticamente con Tween + sbuffo polvere/spore;
##    pozzanghere nel 2056 generano anelli d'acqua concentrici + goccioline sotto le zampe e sotto la pioggia.
## 3) Azioni "da gatto" con Zampa (solo se non c'e' un enigma prioritario): graffio tappeto/poltrona,
##    stretching vicino a cuccia/camino nel 1956, nuvoletta di spore dai funghi nel 2056.

var _pushables: Array[Dictionary] = []
var _sway_clusters: Array[Dictionary] = []
var _puddles: Array[Dictionary] = []
var _paw_spots: Array[Dictionary] = []
var _water_rings: Array[Dictionary] = []
var _burst_particles: Array[Dictionary] = []
var _falling_drops: Array[Dictionary] = []
var _wet_pawprints: Array[Dictionary] = []
var _fossil_ink_prints: Array[Dictionary] = []
var _fossil_cursor: int = 0
var _fossil_quad: QuadMesh
var _fossil_mat: StandardMaterial3D
var _stain_zones: Array[Dictionary] = []
var _pawprint_cursor: int = 0
var _stain_patch_mesh: CylinderMesh
var _raindrop_timer: float = 2.1
var _puddle_step_cooldown: float = 0.0
var _capture_native: bool = false
var _hover_elapsed: float = 0.0
var _proximity_ring: MeshInstance3D
var _proximity_ring_mat: ShaderMaterial
var _recent_sound_active: bool = false
var _recent_sound_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	_capture_native = OS.get_cmdline_args().has("--capture-native-screenshots")
	var sh := load("res://shaders/meow_ripple.gdshader") as Shader
	if sh != null:
		_proximity_ring_mat = ShaderMaterial.new()
		_proximity_ring_mat.shader = sh
		_proximity_ring_mat.set_shader_parameter("ring_color", Color(1.0, 0.78, 0.42, 0.34))
		_proximity_ring_mat.set_shader_parameter("softness", 0.30)
		_proximity_ring_mat.set_shader_parameter("alpha", 0.34)
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_proximity_ring = MeshInstance3D.new()
		_proximity_ring.mesh = q
		_proximity_ring.material_override = _proximity_ring_mat
		_proximity_ring.rotation.x = -PI * 0.5
		_proximity_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_proximity_ring.visible = false
		add_child(_proximity_ring)

	# Pool pre-allocato di 3 gocce luminose che cadono nelle pozzanghere 2056 (zero allocazioni per frame)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.72, 0.88, 1.0, 0.76)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.011, 0.14, 0.011)
	for di in range(3):
		var dmi := MeshInstance3D.new()
		dmi.mesh = drop_mesh
		dmi.material_override = drop_mat
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dmi.visible = false
		add_child(dmi)
		_falling_drops.append({
			"mesh": dmi,
			"active": false,
			"vel_y": 8.2,
			"hit_pos": Vector3.ZERO,
		})

	# Pool pre-allocato di 48 impronte feline reutilizzabili (acqua 2056, inchiostro, te', farina, cenere)
	var paw_tex := ProcTextures.wet_pawprint()
	var paw_quad := QuadMesh.new()
	paw_quad.size = Vector2(0.118, 0.118)
	for pi in range(48):
		var pmat := StandardMaterial3D.new()
		pmat.albedo_texture = paw_tex
		pmat.albedo_color = Color(0.86, 0.94, 1.0, 0.0)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.roughness = 0.22
		pmat.metallic = 0.04
		pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var pmi := MeshInstance3D.new()
		pmi.mesh = paw_quad
		pmi.material_override = pmat
		pmi.rotation.x = -PI * 0.5
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.visible = false
		add_child(pmi)
		_wet_pawprints.append({
			"mesh": pmi,
			"mat": pmat,
			"active": false,
			"age": 0.0,
			"dur": 8.5,
			"base_alpha": 0.76,
			"future_only": false,
		})

	# Pool pre-allocato di 28 orme fossili d'inchiostro (1956 Sol -> sbiadite blu-grigio nel 2056)
	_fossil_quad = paw_quad
	_fossil_mat = StandardMaterial3D.new()
	_fossil_mat.albedo_texture = paw_tex
	_fossil_mat.albedo_color = Color(0.32, 0.37, 0.46, 0.38)
	_fossil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fossil_mat.roughness = 0.94
	_fossil_mat.metallic = 0.0
	_fossil_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for fi in range(28):
		var fmi := MeshInstance3D.new()
		fmi.mesh = _fossil_quad
		fmi.material_override = _fossil_mat
		fmi.rotation.x = -PI * 0.5
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.visible = false
		add_child(fmi)
		_fossil_ink_prints.append({
			"mesh": fmi,
			"active": false,
		})


func add_pushable_prop(kind: String, pos: Vector3, era_mode: String = "both", accent_color: Color = Color(0.76, 0.34, 0.26)) -> Node3D:
	var root := Node3D.new()
	var radius := 0.14
	var base_y := 0.08
	var roll_mode := true

	match kind:
		"yarn_ball":
			radius = 0.13
			base_y = 0.115
			roll_mode = true
			var yarn_m := MeshKit.mat(accent_color, 0.94)
			MeshKit.sphere(root, 0.115, Vector3.ZERO, yarn_m)
			# Fili avvolti visibili sul gomitolo
			var band_m := MeshKit.mat(accent_color.lightened(0.18), 0.92)
			MeshKit.cyl(root, 0.118, 0.118, 0.022, Vector3.ZERO, band_m, Vector3(0.45, 0.2, 0.65), 12)
			MeshKit.cyl(root, 0.118, 0.118, 0.022, Vector3.ZERO, band_m, Vector3(-0.6, 0.5, -0.35), 12)
		"tin_can":
			radius = 0.12
			base_y = 0.075
			roll_mode = true
			var tin_m := MeshKit.mat(Color(0.56, 0.58, 0.62), 0.42, 0.68)
			var lbl_m := MeshKit.mat(accent_color, 0.84)
			MeshKit.cyl(root, 0.068, 0.068, 0.16, Vector3.ZERO, tin_m, Vector3(0.0, 0.0, PI * 0.5), 10)
			MeshKit.cyl(root, 0.070, 0.070, 0.09, Vector3.ZERO, lbl_m, Vector3(0.0, 0.0, PI * 0.5), 10)
		"cup":
			radius = 0.11
			base_y = 0.065
			roll_mode = true
			var cup_m := MeshKit.mat(Color(0.78, 0.74, 0.66), 0.46)
			MeshKit.cyl(root, 0.058, 0.044, 0.11, Vector3.ZERO, cup_m, Vector3(0.0, 0.0, PI * 0.48), 10)
		"book":
			radius = 0.18
			base_y = 0.032
			roll_mode = false
			var bk_m := MeshKit.mat(accent_color, 0.88)
			var pg_m := MeshKit.mat(Color(0.76, 0.71, 0.58), 0.94)
			MeshKit.box(root, Vector3(0.28, 0.052, 0.20), Vector3.ZERO, bk_m, Vector3.ZERO, false)
			MeshKit.box(root, Vector3(0.26, 0.036, 0.19), Vector3(0.01, 0.0, 0.0), pg_m, Vector3.ZERO, false)
		"brick_shard":
			radius = 0.13
			base_y = 0.048
			roll_mode = false
			var br_m := MeshKit.mat(Color(0.38, 0.22, 0.17), 0.96)
			MeshKit.box(root, Vector3(0.18, 0.088, 0.12), Vector3.ZERO, br_m, Vector3(0.08, 0.4, -0.05), false)
		_:
			# "pot_shard"
			radius = 0.13
			base_y = 0.040
			roll_mode = false
			var sh_m := MeshKit.mat(Color(0.46, 0.26, 0.18), 0.94)
			MeshKit.box(root, Vector3(0.16, 0.052, 0.14), Vector3.ZERO, sh_m, Vector3(0.18, 0.3, -0.14), false)

	root.position = Vector3(pos.x, base_y, pos.z)
	add_child(root)
	_pushables.append({
		"node": root,
		"kind": kind,
		"era_mode": era_mode,
		"radius": radius,
		"base_y": base_y,
		"roll_mode": roll_mode,
		"vel": Vector2.ZERO,
		"hit_cd": 0.0,
		"hover_v": 0.0,
	})
	return root


func add_sway_cluster(node: Node3D, pos: Vector3, radius: float = 0.45, kind: String = "fern", era_mode: String = "future") -> void:
	_sway_clusters.append({
		"node": node,
		"pos": pos,
		"radius": radius,
		"kind": kind,
		"era_mode": era_mode,
		"base_rot": node.rotation,
		"cooldown": 0.0,
	})


func add_puddle(pos: Vector3, radius: float) -> void:
	_puddles.append({"pos": pos, "radius": radius})


func add_stain_zone(
	pos: Vector3,
	radius: float,
	kind: String,
	color: Color,
	era_mode: String = "both",
	spawn_patch: bool = false
) -> void:
	var safe_col := Color(clampf(color.r, 0.0, 0.92), clampf(color.g, 0.0, 0.92), clampf(color.b, 0.0, 0.92), clampf(color.a, 0.18, 0.88))
	var patch_mi: MeshInstance3D = null
	if spawn_patch:
		if _stain_patch_mesh == null:
			_stain_patch_mesh = CylinderMesh.new()
			_stain_patch_mesh.top_radius = 1.0
			_stain_patch_mesh.bottom_radius = 1.04
			_stain_patch_mesh.height = 0.004
			_stain_patch_mesh.radial_segments = 16
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = MeshKit.get_radial_shadow_texture()
		smat.albedo_color = Color(safe_col.r, safe_col.g, safe_col.b, clampf(safe_col.a * 0.78, 0.25, 0.68))
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.roughness = 0.92 if (kind == "flour" or kind == "ash") else 0.26
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		patch_mi = MeshInstance3D.new()
		patch_mi.mesh = _stain_patch_mesh
		patch_mi.material_override = smat
		patch_mi.position = Vector3(pos.x, pos.y + 0.007, pos.z)
		patch_mi.scale = Vector3(radius, 1.0, radius * 0.90)
		patch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(patch_mi)
	_stain_zones.append({
		"pos": Vector3(pos.x, pos.y, pos.z),
		"radius": maxf(0.24, radius),
		"kind": kind,
		"color": safe_col,
		"era_mode": era_mode,
		"patch": patch_mi,
	})


func sample_stain_at(pos: Vector3, is_future: bool) -> Dictionary:
	for sz in _stain_zones:
		var era_m: String = String(sz.get("era_mode", "both"))
		if not _is_era_active(era_m, is_future):
			continue
		var zpos: Vector3 = sz["pos"] as Vector3
		if absf(pos.y - zpos.y) > 0.28:
			continue
		var zr: float = float(sz["radius"])
		if Vector2(pos.x - zpos.x, pos.z - zpos.z).length() <= zr:
			var kind: String = String(sz["kind"])
			var steps: int = 8 if kind == "ink" else (7 if kind == "flour" or kind == "ash" else 6)
			return {"found": true, "kind": kind, "color": sz["color"] as Color, "steps": steps}
	if is_future and pos.y < 0.14 and is_pos_in_puddle(pos):
		return {"found": true, "kind": "water", "color": Color(0.76, 0.88, 0.98, 0.76), "steps": 6}
	return {"found": false}


func add_paw_spot(kind: String, pos: Vector3, radius: float, era_mode: String = "both", target_node: Node3D = null) -> void:
	_paw_spots.append({
		"kind": kind,
		"pos": pos,
		"radius": radius,
		"era_mode": era_mode,
		"node": target_node,
	})


func _is_era_active(era_mode: String, is_future: bool) -> bool:
	if era_mode == "both":
		return true
	if era_mode == "past":
		return not is_future
	return is_future


func step(
	dt: float,
	cat_pos: Vector3,
	cat_speed: float,
	cat_grounded: bool,
	is_future: bool,
	room_width: float,
	room_depth: float
) -> void:
	_hover_elapsed += dt
	var lim_x := room_width * 0.5 - 0.65
	var lim_z := room_depth * 0.5 - 0.65

	# 1. Aggiorna micro-oggetti spingibili + highlight sottile di prossimita (zero allocazioni)
	var closest_prop_idx := -1
	var closest_prop_dist := 1.45
	for idx in range(_pushables.size()):
		var item: Dictionary = _pushables[idx]
		var node: Node3D = item["node"] as Node3D
		if node == null:
			continue
		var active := _is_era_active(String(item["era_mode"]), is_future)
		node.visible = active
		if not active:
			if float(item.get("hover_v", 0.0)) > 0.001:
				item["hover_v"] = 0.0
				SceneryKit.set_subtree_hover_highlight(node, 0.0)
			continue

		var cd := maxf(0.0, float(item["hit_cd"]) - dt)
		item["hit_cd"] = cd
		var vel: Vector2 = item["vel"] as Vector2
		var radius := float(item["radius"])
		var diff_xz := Vector2(node.position.x - cat_pos.x, node.position.z - cat_pos.z)
		var dist := diff_xz.length()
		if dist < closest_prop_dist:
			closest_prop_dist = dist
			closest_prop_idx = idx

		# Spinta morbida al passaggio del gatto (mai bloccante)
		if cat_pos.y < 0.36 and dist < radius + 0.34 and cd <= 0.0 and cat_speed > 0.25:
			var push_dir := diff_xz.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
			var impulse := clampf(cat_speed * 0.85, 1.35, 3.8)
			vel += push_dir * impulse
			item["hit_cd"] = 0.28
			_spawn_dust_puff(node.position, is_future, 4)
			_play_prop_sound(String(item["kind"]), is_future, clampf(impulse / 2.6, 0.55, 1.25))
			_recent_sound_active = true
			_recent_sound_pos = node.position
			_trigger_micro_haptic(10)

		# Integrazione movimento + attrito morbido + rimbalzo ai margini stanza
		if vel.length_squared() > 0.0004:
			var nx := node.position.x + vel.x * dt
			var nz := node.position.z + vel.y * dt
			if nx < -lim_x or nx > lim_x:
				nx = clampf(nx, -lim_x, lim_x)
				vel.x = -vel.x * 0.45
			if nz < -lim_z or nz > lim_z:
				nz = clampf(nz, -lim_z, lim_z)
				vel.y = -vel.y * 0.45
			node.position = Vector3(nx, float(item["base_y"]), nz)
			if bool(item["roll_mode"]):
				node.rotation.x += vel.y * dt * 4.2
				node.rotation.z -= vel.x * dt * 4.2
			else:
				node.rotation.y += (vel.x - vel.y) * dt * 1.4
			var drag := exp(-3.4 * dt) if bool(item["roll_mode"]) else exp(-5.6 * dt)
			vel *= drag
			if vel.length() < 0.04:
				vel = Vector2.ZERO
			item["vel"] = vel

	# I prop ambientali NON mostrano shimmer ne' anelli/badge (riservati esclusivamente agli enigmi)
	if _proximity_ring != null:
		_proximity_ring.visible = false

	# 2. Oscillazione elastica felci, foglie e mucchi di fogli al passaggio
	for cl in _sway_clusters:
		var cd_s := maxf(0.0, float(cl["cooldown"]) - dt)
		cl["cooldown"] = cd_s
		var cnode: Node3D = cl["node"] as Node3D
		if cnode == null or not cnode.visible:
			continue
		if not _is_era_active(String(cl["era_mode"]), is_future):
			continue
		var cpos: Vector3 = cl["pos"] as Vector3
		var d_s := Vector2(cat_pos.x - cpos.x, cat_pos.z - cpos.z).length()
		if cd_s <= 0.0 and cat_pos.y < 0.42 and cat_speed > 0.25 and d_s < float(cl["radius"]) + 0.34:
			cl["cooldown"] = 0.72
			var away := Vector2(cpos.x - cat_pos.x, cpos.z - cat_pos.z)
			if away.length_squared() < 0.001:
				away = Vector2(1.0, 0.0)
			away = away.normalized()
			var base_rot: Vector3 = cl["base_rot"] as Vector3
			var kind := String(cl["kind"])
			var tilt_amt := 0.28 if kind == "fern" else 0.16
			var target_rot := base_rot + Vector3(away.y * tilt_amt, 0.14 if kind == "papers" else 0.0, -away.x * tilt_amt)
			var tw := cnode.create_tween()
			tw.tween_property(cnode, "rotation", target_rot, 0.12).set_ease(Tween.EASE_OUT)
			tw.tween_property(cnode, "rotation", base_rot, 0.58).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_spawn_dust_puff(cpos + Vector3(0.0, 0.10, 0.0), is_future, 3)
			if kind == "papers":
				AudioEngine.play_paper_rustle()
			else:
				AudioEngine.play_foliage_rustle()

	# 3. Pozzanghere nel 2056: gocce d'acqua reali dall'alto (1.8-4.2s) + cerchi concentrici sotto le zampe
	if _puddle_step_cooldown > 0.0:
		_puddle_step_cooldown = maxf(0.0, _puddle_step_cooldown - dt)
	if is_future and not _puddles.is_empty():
		if not _capture_native:
			_raindrop_timer -= dt
			if _raindrop_timer <= 0.0:
				_raindrop_timer = randf_range(1.8, 4.2)
				var pd: Dictionary = _puddles[randi() % _puddles.size()]
				var ppos: Vector3 = pd["pos"] as Vector3
				var prad := float(pd["radius"]) * 0.64
				var ang := randf() * TAU
				var rr := randf() * prad
				_launch_falling_drop(Vector3(ppos.x + cos(ang) * rr, 0.016, ppos.z + sin(ang) * rr))

		if cat_grounded and cat_speed > 0.24 and _puddle_step_cooldown <= 0.0:
			for pd in _puddles:
				var ppos2: Vector3 = pd["pos"] as Vector3
				var prad2 := float(pd["radius"])
				if Vector2(cat_pos.x - ppos2.x, cat_pos.z - ppos2.z).length() < prad2:
					_puddle_step_cooldown = 0.28
					_spawn_water_ring(Vector3(cat_pos.x, 0.016, cat_pos.z), 0.48, 0.72)
					_spawn_water_droplets(Vector3(cat_pos.x, 0.05, cat_pos.z))
					AudioEngine.play_pawstep("puddle", false, false)
					_recent_sound_active = true
					_recent_sound_pos = Vector3(cat_pos.x, 0.02, cat_pos.z)
					break

	for sz in _stain_zones:
		var pmi := sz.get("patch") as MeshInstance3D
		if pmi != null:
			pmi.visible = _is_era_active(String(sz.get("era_mode", "both")), is_future)

	for fi in range(_fossil_ink_prints.size()):
		var fslot: Dictionary = _fossil_ink_prints[fi]
		var fmi := fslot.get("mesh") as MeshInstance3D
		if fmi != null:
			fmi.visible = is_future and bool(fslot.get("active", false))

	_update_falling_drops(dt, is_future)
	_update_wet_pawprints(dt, is_future)
	_update_water_rings(dt)
	_update_burst_particles(dt)


func is_pos_in_puddle(pos: Vector3) -> bool:
	for pd in _puddles:
		var ppos: Vector3 = pd["pos"] as Vector3
		var prad := float(pd["radius"])
		if Vector2(pos.x - ppos.x, pos.z - ppos.z).length() < prad:
			return true
	return false


func spawn_wet_pawprint(
	pos: Vector3,
	yaw: float,
	is_left: bool,
	stain_color: Color = Color(0.78, 0.88, 0.98, 0.76),
	step_alpha_scale: float = 1.0,
	future_only: bool = false
) -> void:
	if _wet_pawprints.is_empty():
		return
	var slot: Dictionary = _wet_pawprints[_pawprint_cursor]
	_pawprint_cursor = (_pawprint_cursor + 1) % _wet_pawprints.size()
	var side: float = -0.055 if is_left else 0.055
	var right_x: float = cos(yaw)
	var right_z: float = -sin(yaw)
	var mi: MeshInstance3D = slot["mesh"] as MeshInstance3D
	var pmat: StandardMaterial3D = slot["mat"] as StandardMaterial3D
	if mi == null or pmat == null:
		return
	mi.position = Vector3(pos.x + right_x * side, pos.y + 0.013, pos.z + right_z * side)
	mi.rotation = Vector3(-PI * 0.5, yaw + PI, 0.0)
	mi.visible = true
	var peak_a: float = clampf(stain_color.a * step_alpha_scale, 0.16, 0.84)
	pmat.albedo_color = Color(clampf(stain_color.r, 0.0, 0.92), clampf(stain_color.g, 0.0, 0.92), clampf(stain_color.b, 0.0, 0.92), peak_a)
	pmat.roughness = 0.08 if future_only else 0.72
	slot["active"] = true
	slot["age"] = 0.0
	slot["dur"] = 4.2 if future_only else 9.0
	slot["base_alpha"] = peak_a
	slot["future_only"] = future_only


func add_fossil_ink_print(pos: Vector3, yaw: float, is_left: bool, is_future: bool) -> Dictionary:
	if _fossil_ink_prints.is_empty():
		return {}
	var slot: Dictionary = _fossil_ink_prints[_fossil_cursor]
	_fossil_cursor = (_fossil_cursor + 1) % _fossil_ink_prints.size()
	var side: float = -0.055 if is_left else 0.055
	var px: float = pos.x + cos(yaw) * side
	var py: float = pos.y + 0.011
	var pz: float = pos.z - sin(yaw) * side
	var mi: MeshInstance3D = slot["mesh"] as MeshInstance3D
	if mi != null:
		mi.position = Vector3(px, py, pz)
		mi.rotation = Vector3(-PI * 0.5, yaw + PI, 0.0)
		mi.visible = is_future
	slot["active"] = true
	return {"x": px, "y": py, "z": pz, "yaw": yaw}


func restore_fossil_ink_prints(records: Array, is_future: bool) -> void:
	for slot in _fossil_ink_prints:
		slot["active"] = false
		var fmi := slot.get("mesh") as MeshInstance3D
		if fmi != null:
			fmi.visible = false
	_fossil_cursor = 0
	for rec_v in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		var slot: Dictionary = _fossil_ink_prints[_fossil_cursor]
		_fossil_cursor = (_fossil_cursor + 1) % _fossil_ink_prints.size()
		var mi: MeshInstance3D = slot["mesh"] as MeshInstance3D
		if mi != null:
			mi.position = Vector3(float(rec.get("x", 0.0)), float(rec.get("y", 0.011)), float(rec.get("z", 0.0)))
			mi.rotation = Vector3(-PI * 0.5, float(rec.get("yaw", 0.0)) + PI, 0.0)
			mi.visible = is_future
		slot["active"] = true


func try_echo_passback_pushables(echo_pos: Vector3, player_pos: Vector3, is_future: bool) -> Dictionary:
	for item in _pushables:
		var kind: String = String(item.get("kind", ""))
		if kind != "yarn_ball" and kind != "tin_can" and kind != "cup":
			continue
		if not _is_era_active(String(item.get("era_mode", "both")), is_future):
			continue
		var node: Node3D = item.get("node") as Node3D
		if node == null or not node.visible:
			continue
		var vel: Vector2 = item["vel"] as Vector2
		if vel.length_squared() < 0.09:
			continue
		var dist_e: float = Vector2(node.position.x - echo_pos.x, node.position.z - echo_pos.z).length()
		if dist_e > 0.96 or absf(node.position.y - echo_pos.y) > 0.58:
			continue
		var to_player := Vector2(player_pos.x - node.position.x, player_pos.z - node.position.z)
		if to_player.length_squared() < 0.01:
			to_player = Vector2(0.0, 1.0)
		else:
			to_player = to_player.normalized()
		item["vel"] = to_player * randf_range(2.45, 2.95)
		item["hit_cd"] = 0.55
		_spawn_dust_puff(node.position, is_future, 5)
		_play_prop_sound(kind, is_future, 0.95)
		return {"hit": true, "pos": node.position}
	return {"hit": false}


func _launch_falling_drop(hit_pos: Vector3) -> void:
	for drop in _falling_drops:
		if not bool(drop["active"]):
			var mi: MeshInstance3D = drop["mesh"] as MeshInstance3D
			if mi == null:
				continue
			mi.position = Vector3(hit_pos.x, randf_range(3.2, 4.1), hit_pos.z)
			mi.visible = true
			drop["active"] = true
			drop["vel_y"] = randf_range(7.8, 9.4)
			drop["hit_pos"] = hit_pos
			return


func _update_falling_drops(dt: float, is_future: bool) -> void:
	for drop in _falling_drops:
		if not bool(drop["active"]):
			continue
		var mi: MeshInstance3D = drop["mesh"] as MeshInstance3D
		if mi == null:
			drop["active"] = false
			continue
		if not is_future:
			drop["active"] = false
			mi.visible = false
			continue
		mi.position.y -= float(drop["vel_y"]) * dt
		if mi.position.y <= 0.02:
			drop["active"] = false
			mi.visible = false
			var hp: Vector3 = drop["hit_pos"] as Vector3
			_spawn_water_ring(hp, 0.44, 0.96)
			AudioEngine.play_puddle_drip()
			_recent_sound_active = true
			_recent_sound_pos = hp


func _update_wet_pawprints(dt: float, is_future: bool) -> void:
	for slot in _wet_pawprints:
		if not bool(slot["active"]):
			continue
		var mi: MeshInstance3D = slot["mesh"] as MeshInstance3D
		var pmat: StandardMaterial3D = slot["mat"] as StandardMaterial3D
		if mi == null or pmat == null:
			slot["active"] = false
			continue
		if bool(slot.get("future_only", false)) and not is_future:
			slot["active"] = false
			mi.visible = false
			continue
		var age: float = float(slot["age"]) + dt
		var dur: float = float(slot["dur"])
		if age >= dur:
			slot["active"] = false
			mi.visible = false
			pmat.albedo_color.a = 0.0
		else:
			slot["age"] = age
			var t: float = age / maxf(0.01, dur)
			pmat.albedo_color.a = pow(1.0 - t, 1.35) * float(slot.get("base_alpha", 0.76))


func find_nearest_pushable(cat_pos: Vector3, cat_rot_y: float, is_future: bool, max_dist: float = 2.8) -> Dictionary:
	var fwd := Vector2(sin(cat_rot_y), cos(cat_rot_y))
	var best_pos := Vector3.ZERO
	var best_score := 99.0
	var found := false
	for item in _pushables:
		var node: Node3D = item["node"] as Node3D
		if node == null or not node.visible:
			continue
		if not _is_era_active(String(item["era_mode"]), is_future):
			continue
		var diff := Vector2(node.position.x - cat_pos.x, node.position.z - cat_pos.z)
		var d := diff.length()
		if d > max_dist or d < 0.12:
			continue
		var align := fwd.dot(diff.normalized())
		if align < -0.15:
			continue
		var score := d - maxf(0.0, align) * 0.55
		if score < best_score:
			best_score = score
			best_pos = node.position
			found = true
	return {"found": found, "pos": best_pos, "score": best_score}


func consume_recent_sound() -> Dictionary:
	if not _recent_sound_active:
		return {"active": false, "pos": Vector3.ZERO}
	_recent_sound_active = false
	return {"active": true, "pos": _recent_sound_pos}


func find_nearest_interest(cat_pos: Vector3, is_future: bool, max_dist: float = 2.85) -> Dictionary:
	var best_pos := Vector3.ZERO
	var best_score := 99.0
	var found := false
	for item in _pushables:
		var node: Node3D = item["node"] as Node3D
		if node == null or not node.visible:
			continue
		if not _is_era_active(String(item["era_mode"]), is_future):
			continue
		var d: float = Vector2(node.position.x - cat_pos.x, node.position.z - cat_pos.z).length()
		if d > max_dist or d < 0.22:
			continue
		var vel: Vector2 = item["vel"] as Vector2
		var score: float = d - (1.2 if vel.length_squared() > 0.08 else 0.0)
		if score < best_score:
			best_score = score
			best_pos = node.position
			found = true
	return {"found": found, "pos": best_pos, "score": best_score}


func try_paw_action(cat_pos: Vector3, cat_rot_y: float, is_future: bool, power: float = 1.0) -> Dictionary:
	# 1) Colpisci con la zampa l'oggetto spingibile piu vicino entro 1.15u (piu ampio in agguato)
	var p_mult: float = clampf(power, 0.8, 2.4)
	var best_prop: Dictionary = {}
	var best_prop_dist := 1.15 * (1.28 if p_mult > 1.2 else 1.0)
	for item in _pushables:
		var node: Node3D = item["node"] as Node3D
		if node == null or not node.visible:
			continue
		if not _is_era_active(String(item["era_mode"]), is_future):
			continue
		var d := Vector2(node.position.x - cat_pos.x, node.position.z - cat_pos.z).length()
		if d < best_prop_dist:
			best_prop_dist = d
			best_prop = item

	if not best_prop.is_empty():
		var pnode: Node3D = best_prop["node"] as Node3D
		var dir := Vector2(pnode.position.x - cat_pos.x, pnode.position.z - cat_pos.z)
		if dir.length_squared() < 0.001:
			dir = Vector2(sin(cat_rot_y), cos(cat_rot_y))
		dir = dir.normalized()
		var vel: Vector2 = best_prop["vel"] as Vector2
		vel += dir * (3.85 * p_mult)
		best_prop["vel"] = vel
		best_prop["hit_cd"] = 0.30
		_spawn_dust_puff(pnode.position, is_future, 6)
		_play_prop_sound(String(best_prop["kind"]), is_future, clampf(1.15 * p_mult, 0.9, 1.45))
		_recent_sound_active = true
		_recent_sound_pos = pnode.position
		_trigger_micro_haptic(10)
		return {"handled": true, "kind": "bat_prop", "pos": pnode.position}

	# 2) Interazioni "da gatto" con funghi, tappeti, poltrone, cuccia, pendola, pianoforte e giradischi
	var best_spot: Dictionary = {}
	var best_spot_dist := 99.0
	for sp in _paw_spots:
		if not _is_era_active(String(sp["era_mode"]), is_future):
			continue
		var spos: Vector3 = sp["pos"] as Vector3
		var max_r := float(sp["radius"])
		var d := Vector2(spos.x - cat_pos.x, spos.z - cat_pos.z).length()
		if d < max_r and d < best_spot_dist:
			best_spot_dist = d
			best_spot = sp

	if best_spot.is_empty():
		return {"handled": false}

	var skind := String(best_spot["kind"])
	var sp_pos: Vector3 = best_spot["pos"] as Vector3
	match skind:
		"mushrooms":
			_spawn_spore_cloud(sp_pos + Vector3(0.0, 0.14, 0.0), 10)
			var mnode: Node3D = best_spot.get("node") as Node3D
			if mnode != null:
				var tw := mnode.create_tween()
				tw.tween_property(mnode, "scale", mnode.scale * Vector3(1.12, 0.86, 1.12), 0.10)
				tw.tween_property(mnode, "scale", mnode.scale, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			AudioEngine.play_spore_puff()
			_trigger_micro_haptic(10)
			return {"handled": true, "kind": "mushrooms", "pos": sp_pos}
		"scratch_rug", "scratch_chair":
			_spawn_thread_particles(cat_pos + Vector3(sin(cat_rot_y) * 0.24, 0.12, cos(cat_rot_y) * 0.24), is_future)
			AudioEngine.play_scratch()
			_trigger_micro_haptic(15)
			return {"handled": true, "kind": "scratch", "pos": sp_pos}
		"cozy_bed", "cozy_hearth":
			_spawn_comfort_particles(cat_pos + Vector3(0.0, 0.26, 0.0))
			_trigger_micro_haptic(10)
			return {"handled": true, "kind": "stretch", "pos": sp_pos}
		"clock_case":
			var cnode: Node3D = best_spot.get("node") as Node3D
			if cnode != null:
				var c_rot := cnode.rotation
				var ctw := cnode.create_tween()
				ctw.tween_property(cnode, "rotation", c_rot + Vector3(0.0, 0.0, 0.028), 0.08)
				ctw.tween_property(cnode, "rotation", c_rot + Vector3(0.0, 0.0, -0.022), 0.14)
				ctw.tween_property(cnode, "rotation", c_rot, 0.22).set_ease(Tween.EASE_OUT)
			if is_future:
				_spawn_dust_puff(sp_pos + Vector3(0.0, 1.15, 0.28), true, 7)
			else:
				_spawn_comfort_particles(sp_pos + Vector3(0.0, 1.55, 0.28))
			AudioEngine.play_clock_knock(is_future)
			_trigger_micro_haptic(10)
			return {"handled": true, "kind": "clock_case", "pos": sp_pos}
		"piano_keys":
			var norm_k := clampf((cat_pos.x - (sp_pos.x - 1.15)) / 2.30, 0.0, 1.0)
			AudioEngine.play_piano_note(norm_k, not is_future)
			_trigger_micro_haptic(15)
			_spawn_comfort_particles(cat_pos + Vector3(0.0, 0.18, -0.18))
			return {"handled": true, "kind": "piano_keys", "pos": sp_pos, "norm_x": norm_k}
		"turntable":
			_spawn_dust_puff(sp_pos + Vector3(0.0, 0.72, 0.0), is_future, 5)
			AudioEngine.play_vinyl_scratch()
			_trigger_micro_haptic(10)
			return {"handled": true, "kind": "turntable", "pos": sp_pos}
	return {"handled": false}


func _play_prop_sound(kind: String, is_future: bool, strength: float = 1.0) -> void:
	if kind == "book":
		AudioEngine.play_paper_rustle()
	AudioEngine.play_prop_bump(kind, is_future, strength)


func _trigger_micro_haptic(duration_ms: int = 10) -> void:
	if not _capture_native:
		AudioEngine.trigger_haptic(duration_ms)


func _spawn_water_ring(pos: Vector3, max_scale: float, duration: float) -> void:
	if _water_rings.size() >= 10:
		var old: Dictionary = _water_rings.pop_front()
		var old_n: Node = old.get("mesh") as Node
		if old_n != null:
			old_n.queue_free()
	var sh := load("res://shaders/meow_ripple.gdshader") as Shader
	if sh == null:
		return
	var rmat := ShaderMaterial.new()
	rmat.shader = sh
	rmat.set_shader_parameter("ring_color", Color(0.62, 0.82, 0.98, 0.68))
	rmat.set_shader_parameter("softness", 0.24)
	rmat.set_shader_parameter("alpha", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = rmat
	mi.position = pos
	mi.rotation.x = -PI * 0.5
	mi.scale = Vector3(0.14, 0.14, 0.14)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_water_rings.append({
		"mesh": mi,
		"mat": rmat,
		"age": 0.0,
		"dur": duration,
		"max_scale": max_scale,
	})


func _spawn_water_droplets(pos: Vector3) -> void:
	for i in range(3):
		var col := Color(0.66, 0.84, 0.98, 0.72)
		_add_burst_quad(
			pos + Vector3(randf_range(-0.10, 0.10), 0.04, randf_range(-0.10, 0.10)),
			Vector3(randf_range(-0.42, 0.42), randf_range(0.55, 0.92), randf_range(-0.42, 0.42)),
			-2.4,
			0.024,
			col,
			0.44
		)


func _spawn_dust_puff(pos: Vector3, is_future: bool, count: int) -> void:
	var col := Color(0.46, 0.82, 0.76, 0.58) if is_future else Color(0.84, 0.72, 0.52, 0.48)
	for i in range(count):
		_add_burst_quad(
			pos + Vector3(randf_range(-0.12, 0.12), 0.06, randf_range(-0.12, 0.12)),
			Vector3(randf_range(-0.24, 0.24), randf_range(0.18, 0.42), randf_range(-0.24, 0.24)),
			-0.12,
			randf_range(0.026, 0.042),
			col,
			randf_range(0.42, 0.68)
		)


func _spawn_spore_cloud(pos: Vector3, count: int) -> void:
	for i in range(count):
		var col := Color(0.42, 0.86, 0.78, 0.74)
		_add_burst_quad(
			pos + Vector3(randf_range(-0.18, 0.18), randf_range(0.0, 0.12), randf_range(-0.18, 0.18)),
			Vector3(randf_range(-0.26, 0.26), randf_range(0.24, 0.52), randf_range(-0.26, 0.26)),
			0.04,
			randf_range(0.032, 0.052),
			col,
			randf_range(0.85, 1.35)
		)


func _spawn_thread_particles(pos: Vector3, is_future: bool) -> void:
	var col := Color(0.68, 0.74, 0.84, 0.56) if is_future else Color(0.86, 0.68, 0.46, 0.58)
	for i in range(5):
		_add_burst_quad(
			pos + Vector3(randf_range(-0.12, 0.12), 0.04, randf_range(-0.12, 0.12)),
			Vector3(randf_range(-0.34, 0.34), randf_range(0.26, 0.52), randf_range(-0.34, 0.34)),
			-0.75,
			randf_range(0.022, 0.034),
			col,
			randf_range(0.38, 0.58)
		)


func _spawn_comfort_particles(pos: Vector3) -> void:
	for i in range(4):
		var col := Color(0.95, 0.76, 0.42, 0.72)
		_add_burst_quad(
			pos + Vector3(randf_range(-0.18, 0.18), float(i) * 0.06, randf_range(-0.18, 0.18)),
			Vector3(randf_range(-0.08, 0.08), randf_range(0.24, 0.40), randf_range(-0.08, 0.08)),
			0.03,
			randf_range(0.036, 0.048),
			col,
			randf_range(0.82, 1.15)
		)


func _add_burst_quad(pos: Vector3, vel: Vector3, grav_y: float, sz: float, col: Color, dur: float) -> void:
	if _burst_particles.size() >= 36:
		var old: Dictionary = _burst_particles.pop_front()
		var old_n: Node = old.get("mesh") as Node
		if old_n != null:
			old_n.queue_free()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(sz, sz)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_burst_particles.append({
		"mesh": mi,
		"mat": mat,
		"vel": vel,
		"grav_y": grav_y,
		"age": 0.0,
		"dur": dur,
		"base_alpha": col.a,
	})


func _update_water_rings(dt: float) -> void:
	var i := _water_rings.size() - 1
	while i >= 0:
		var item: Dictionary = _water_rings[i]
		var age := float(item["age"]) + dt
		var dur := float(item["dur"])
		if age >= dur:
			(item["mesh"] as Node).queue_free()
			_water_rings.remove_at(i)
		else:
			item["age"] = age
			var t := age / dur
			var mi: MeshInstance3D = item["mesh"] as MeshInstance3D
			var sc := lerpf(0.14, float(item["max_scale"]), t)
			mi.scale = Vector3(sc, sc, sc)
			var rmat: ShaderMaterial = item["mat"] as ShaderMaterial
			var ring_alpha: float = sin(t * PI) * 0.78 * (1.0 - t * 0.28)
			rmat.set_shader_parameter("alpha", clampf(ring_alpha, 0.0, 0.82))
		i -= 1


func _update_burst_particles(dt: float) -> void:
	var i := _burst_particles.size() - 1
	while i >= 0:
		var item: Dictionary = _burst_particles[i]
		var age := float(item["age"]) + dt
		var dur := float(item["dur"])
		if age >= dur:
			(item["mesh"] as Node).queue_free()
			_burst_particles.remove_at(i)
		else:
			item["age"] = age
			var v: Vector3 = item["vel"] as Vector3
			v.y += float(item["grav_y"]) * dt
			item["vel"] = v
			var mi: MeshInstance3D = item["mesh"] as MeshInstance3D
			mi.position += v * dt
			if mi.position.y < 0.015:
				mi.position.y = 0.015
			var mat: StandardMaterial3D = item["mat"] as StandardMaterial3D
			var t := age / dur
			mat.albedo_color.a = float(item["base_alpha"]) * (1.0 - t)
		i -= 1
