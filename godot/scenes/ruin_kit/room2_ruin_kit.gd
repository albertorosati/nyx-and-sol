class_name Room2RuinKit
extends Node3D

## Kit modulare low-poly di rovina 2056 per Stanza 2 (Lo Studio):
## Segue esattamente la grammatica congelata in docs/ART_BIBLE.md (identica a Room1RuinKit):
## - Due travi di legno appoggiate in diagonale nell'angolo NE (libere da scala, binario ed enigmi)
## - 4 varianti sfaccettate di macerie/mattoni via MultiMeshInstance3D
## - Edera stilizzata su finestra Ovest, stipiti porta Est e pilastri libreria + muschio e radici low-poly sul bordo del tappeto (mai tagliato!)
## - 5 gruppi di funghetti bioluminescenti ciano (emission piatto + aloni radiali + micro-luci locali)
## - Pozzanghere piatte azzurro pallido sotto la finestra Ovest, triangoli vetro rotto, foglie secche MultiMesh e spore CPUParticles3D
## - Decalcomanie opache gl_compatibility-safe (quad offset, cast_shadow OFF) per colature d'umidita' pareti e macchie tappeto
## - Nebbia azzurra tenue, fessura verticale e lama di luce fredda dalla porta Est socchiusa
## Tutte le mesh opache vengono vestite automaticamente da NyxSolStyleApplier con gli shader congelati.

var _door_mist_group: Node3D = null
var _door_mist_light: OmniLight3D = null
var _spores_particles: CPUParticles3D = null
var _mushroom_lights: Array[OmniLight3D] = []
var _built: bool = false


func build_kit() -> void:
	if _built:
		return
	_built = true
	name = "Room2RuinKit"

	_build_leaning_beams()
	_build_rubble_multimeshes()
	_build_stylized_ivy_and_roots()
	_build_bioluminescent_mushrooms()
	_build_flat_puddles_and_broken_glass()
	_build_scattered_dry_leaves_multimesh()
	_build_moonlight_spores()
	_build_matte_grime_decals()
	_build_ajar_door_mist_and_light()


func update_kit(door_unlocked: bool, is_future: bool, elapsed: float) -> void:
	if _door_mist_group != null:
		_door_mist_group.visible = is_future and (not door_unlocked)
	if _door_mist_light != null:
		var pulse: float = 0.94 + 0.06 * sin(elapsed * 1.45)
		_door_mist_light.visible = is_future and (not door_unlocked)
		_door_mist_light.light_energy = 0.72 * pulse if (is_future and not door_unlocked) else 0.0
	if _spores_particles != null:
		_spores_particles.visible = is_future
		_spores_particles.emitting = is_future
	for i in range(_mushroom_lights.size()):
		var ml: OmniLight3D = _mushroom_lights[i]
		if ml != null:
			ml.visible = is_future
			if is_future:
				var base_e: float = float(ml.get_meta(&"base_energy", 0.50))
				ml.light_energy = base_e * (0.92 + 0.08 * sin(elapsed * 2.1 + float(i) * 1.4))


# ------------------------------------------------------------------------------
# 1. DUE TRAVI RETTANGOLARI DI LEGNO APPOGGIATE NELL'ANGOLO NE (libero da enigmi)
# ------------------------------------------------------------------------------
func _build_leaning_beams() -> void:
	var beams_root := Node3D.new()
	beams_root.name = "LeaningBeams"
	add_child(beams_root)

	var beam_mat_a := StandardMaterial3D.new()
	beam_mat_a.albedo_color = Color(0.58, 0.52, 0.44)
	beam_mat_a.albedo_texture = ProcTextures.wood_grain(Color(0.54, 0.46, 0.37), Color(0.34, 0.28, 0.23))
	beam_mat_a.roughness = 0.96
	beam_mat_a.metallic = 0.0

	var beam_mat_b := StandardMaterial3D.new()
	beam_mat_b.albedo_color = Color(0.48, 0.43, 0.37)
	beam_mat_b.albedo_texture = ProcTextures.wood_grain(Color(0.44, 0.38, 0.31), Color(0.28, 0.23, 0.19))
	beam_mat_b.roughness = 0.96
	beam_mat_b.metallic = 0.0

	# Trave principale inclinata dal muro NE verso il pavimento (lontano da binario scala e porta Est)
	var beam_a := _make_faceted_beam(Vector3(3.15, 0.13, 0.23), beam_mat_a)
	beam_a.position = Vector3(5.38, 0.84, -4.18)
	beam_a.rotation = Vector3(0.08, -1.18, 0.48)
	beams_root.add_child(beam_a)

	# Seconda trave piu' corta incrociata nell'angolo NE
	var beam_b := _make_faceted_beam(Vector3(2.15, 0.11, 0.18), beam_mat_b)
	beam_b.position = Vector3(5.68, 0.62, -3.78)
	beam_b.rotation = Vector3(-0.06, -1.62, -0.44)
	beams_root.add_child(beam_b)

	# Terza trave in vista appoggiata sotto il davanzale della finestra Ovest (lontana da orologio, pouf e gradini 2056)
	var beam_w := _make_faceted_beam(Vector3(2.05, 0.11, 0.18), beam_mat_a)
	beam_w.position = Vector3(-5.38, 0.56, -1.48)
	beam_w.rotation = Vector3(0.08, 0.28, -0.52)
	beams_root.add_child(beam_w)


func _make_faceted_beam(size: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


# ------------------------------------------------------------------------------
# 2. 4 VARIANTI DI MACERIE / MATTONI SFACCETTATI VIA MULTIMESHINSTANCE3D
# ------------------------------------------------------------------------------
func _build_rubble_multimeshes() -> void:
	var rubble_root := Node3D.new()
	rubble_root.name = "RubbleMultiMeshes"
	add_child(rubble_root)

	var meshes: Array[ArrayMesh] = [
		_make_faceted_chunk_mesh(Vector3(0.26, 0.15, 0.21), 13),
		_make_chamfered_brick_mesh(Vector3(0.23, 0.085, 0.115)),
		_make_faceted_slab_mesh(Vector3(0.32, 0.065, 0.24), 29),
		_make_faceted_chunk_mesh(Vector3(0.14, 0.095, 0.13), 41),
	]
	var colors: Array[Color] = [
		Color(0.40, 0.42, 0.44),  # Intonaco/pietra opaca grigio-ardesia
		Color(0.42, 0.29, 0.26),  # Mattone terracotta opaco
		Color(0.35, 0.37, 0.40),  # Lastra piatta di pietra/intonaco
		Color(0.31, 0.33, 0.36),  # Scheggia scura di muratura
	]

	var buckets: Array = [[], [], [], []]

	# Zona A: sotto la finestra Ovest (pulita ma evidente nel raggio lunare)
	var zone_a: Array = [
		[Vector3(-5.78, 0.09, -1.92), Vector3(0.10, 0.45, -0.06), 1.32, 0],
		[Vector3(-5.56, 0.06, -1.48), Vector3(-0.08, 1.25, 0.09), 1.15, 2],
		[Vector3(-5.68, 0.07, -0.96), Vector3(0.14, 2.15, -0.10), 1.20, 1],
		[Vector3(-5.42, 0.05, -2.18), Vector3(0.05, 0.85, 0.06), 1.05, 3],
		[Vector3(-5.28, 0.05, -0.58), Vector3(-0.06, 1.72, -0.05), 1.08, 0],
		[Vector3(-5.05, 0.04, -1.78), Vector3(0.04, 2.48, 0.03), 0.92, 3],
		[Vector3(-5.48, 0.06, -0.32), Vector3(0.08, -0.45, 0.05), 1.00, 1],
		[Vector3(-4.92, 0.04, -0.82), Vector3(-0.04, 0.62, -0.03), 0.86, 3],
		[Vector3(-5.82, 0.14, -2.12), Vector3(0.24, -0.60, 0.16), 1.22, 0],
		[Vector3(-5.18, 0.04, -1.32), Vector3(0.02, 1.44, -0.02), 0.90, 2],
	]

	# Zona B: cumulo principale angolo NE sotto le travi inclinate
	var zone_b: Array = [
		[Vector3(5.45, 0.11, -4.45), Vector3(0.12, 0.40, -0.08), 1.45, 0],
		[Vector3(5.12, 0.09, -4.22), Vector3(-0.16, 1.15, 0.12), 1.38, 2],
		[Vector3(5.68, 0.15, -4.08), Vector3(0.22, 2.05, -0.14), 1.40, 0],
		[Vector3(5.32, 0.06, -3.72), Vector3(0.06, 0.78, 0.04), 1.18, 1],
		[Vector3(5.78, 0.07, -3.45), Vector3(-0.08, 1.65, 0.07), 1.15, 1],
		[Vector3(4.92, 0.05, -3.86), Vector3(0.05, -0.38, -0.04), 1.05, 3],
		[Vector3(5.48, 0.05, -3.28), Vector3(0.04, 2.35, 0.05), 1.02, 2],
		[Vector3(5.15, 0.04, -3.42), Vector3(-0.03, 0.92, -0.02), 0.95, 3],
		[Vector3(5.62, 0.22, -4.38), Vector3(0.28, 0.55, -0.20), 1.28, 0],
		[Vector3(4.78, 0.05, -4.18), Vector3(-0.10, 2.10, 0.06), 1.10, 1],
		[Vector3(5.84, 0.05, -3.02), Vector3(0.04, 1.22, -0.03), 0.92, 3],
		[Vector3(5.38, 0.04, -2.95), Vector3(0.03, -0.82, 0.02), 0.88, 3],
	]

	# Zona C: poche schegge pulite angolo SW
	var zone_c: Array = [
		[Vector3(-5.68, 0.08, 3.15), Vector3(0.10, 0.52, -0.06), 1.22, 0],
		[Vector3(-5.36, 0.06, 3.42), Vector3(-0.08, 1.42, 0.08), 1.15, 2],
		[Vector3(-5.52, 0.05, 2.86), Vector3(0.06, -0.34, 0.04), 1.02, 1],
		[Vector3(-5.08, 0.04, 3.22), Vector3(-0.04, 2.25, -0.02), 0.92, 3],
		[Vector3(-5.42, 0.04, 3.68), Vector3(0.04, 0.85, 0.03), 0.95, 1],
		[Vector3(-4.88, 0.04, 3.52), Vector3(0.02, 1.75, -0.02), 0.86, 3],
	]

	for entry in zone_a + zone_b + zone_c:
		var bi: int = int(entry[3])
		(buckets[bi] as Array).append(entry)

	for k in range(4):
		var list: Array = buckets[k] as Array
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k]
		mm.instance_count = list.size()
		for i in range(list.size()):
			var it: Array = list[i] as Array
			var pos: Vector3 = it[0] as Vector3
			var rot: Vector3 = it[1] as Vector3
			var sc: float = float(it[2])
			var bas := Basis.from_euler(rot).scaled(Vector3.ONE * sc)
			mm.set_instance_transform(i, Transform3D(bas, pos))
		var sm := StandardMaterial3D.new()
		sm.albedo_color = colors[k]
		sm.roughness = 0.98
		sm.metallic = 0.0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "RubbleVariant_%d" % k
		mmi.multimesh = mm
		mmi.material_override = sm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rubble_root.add_child(mmi)


func _make_faceted_chunk_mesh(ext: Vector3, seed_i: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i * 97 + 13
	var corners := [
		Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1),
		Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1),
	]
	var pts: Array[Vector3] = []
	for c in corners:
		var v: Vector3 = c as Vector3
		var j := Vector3(
			rng.randf_range(0.76, 1.18),
			rng.randf_range(0.72, 1.15) if v.y > 0.0 else rng.randf_range(0.86, 1.04),
			rng.randf_range(0.76, 1.18)
		)
		var p := Vector3(v.x * ext.x * 0.5 * j.x, v.y * ext.y * 0.5 * j.y, v.z * ext.z * 0.5 * j.z)
		if v.y > 0.0:
			p.x *= 0.86
			p.z *= 0.86
		pts.append(p)
	var tris := [
		[0, 2, 1], [0, 3, 2],
		[4, 5, 6], [4, 6, 7],
		[0, 1, 5], [0, 5, 4],
		[2, 3, 7], [2, 7, 6],
		[0, 4, 7], [0, 7, 3],
		[1, 2, 6], [1, 6, 5],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tris:
		var p0: Vector3 = pts[int(t[0])]
		var p1: Vector3 = pts[int(t[1])]
		var p2: Vector3 = pts[int(t[2])]
		var n := (p1 - p0).cross(p2 - p0).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p0)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p1)
		st.set_normal(n)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(p2)
	return st.commit()


func _make_chamfered_brick_mesh(ext: Vector3) -> ArrayMesh:
	return _make_faceted_chunk_mesh(ext, 53)


func _make_faceted_slab_mesh(ext: Vector3, seed_i: int) -> ArrayMesh:
	return _make_faceted_chunk_mesh(ext, seed_i)


# ------------------------------------------------------------------------------
# 3. EDERA STILIZZATA, MUSCHIO E RADICI LOW-POLY (senza mai tagliare il tappeto)
# ------------------------------------------------------------------------------
func _build_stylized_ivy_and_roots() -> void:
	var flora_root := Node3D.new()
	flora_root.name = "StylizedIvyAndRoots"
	add_child(flora_root)

	var vine_mat := StandardMaterial3D.new()
	vine_mat.albedo_color = Color(0.16, 0.22, 0.14)
	vine_mat.roughness = 0.96
	vine_mat.metallic = 0.0

	var root_mat := StandardMaterial3D.new()
	root_mat.albedo_color = Color(0.24, 0.19, 0.14)
	root_mat.roughness = 0.96
	root_mat.metallic = 0.0

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.15, 0.24, 0.14)
	moss_mat.roughness = 0.98
	moss_mat.metallic = 0.0

	var moss_bright := StandardMaterial3D.new()
	moss_bright.albedo_color = Color(0.20, 0.31, 0.17)
	moss_bright.roughness = 0.96
	moss_bright.metallic = 0.0

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.16, 0.27, 0.15)
	leaf_mat.roughness = 0.94
	leaf_mat.metallic = 0.0

	# Edera lungo il telaio della finestra Ovest (x = -6.20, z = -2.25..-0.25)
	_add_lowpoly_vine(flora_root, [
		Vector3(-6.18, 3.85, -2.18),
		Vector3(-6.14, 3.30, -1.96),
		Vector3(-6.12, 2.74, -2.12),
		Vector3(-6.10, 2.18, -1.88),
		Vector3(-6.08, 1.66, -2.02),
	], 0.022, 0.011, vine_mat, leaf_mat, 14)
	_add_lowpoly_vine(flora_root, [
		Vector3(-6.18, 3.92, -0.34),
		Vector3(-6.14, 3.34, -0.48),
		Vector3(-6.12, 2.78, -0.30),
		Vector3(-6.10, 2.24, -0.46),
		Vector3(-6.06, 1.72, -0.36),
	], 0.020, 0.011, vine_mat, leaf_mat, 12)
	_add_lowpoly_vine(flora_root, [
		Vector3(-6.16, 3.88, -1.82),
		Vector3(-6.12, 3.82, -1.30),
		Vector3(-6.10, 3.74, -0.78),
	], 0.018, 0.010, vine_mat, leaf_mat, 9)

	# Edera lungo gli stipiti della porta Est socchiusa (x = 6.18, z = -2.38..-0.92)
	_add_lowpoly_vine(flora_root, [
		Vector3(6.14, 2.68, -2.42),
		Vector3(6.10, 2.18, -2.26),
		Vector3(6.08, 1.56, -2.34),
		Vector3(6.06, 0.92, -2.24),
		Vector3(6.02, 0.36, -2.32),
	], 0.022, 0.012, vine_mat, leaf_mat, 13)
	_add_lowpoly_vine(flora_root, [
		Vector3(6.14, 2.62, -0.88),
		Vector3(6.10, 2.08, -0.96),
		Vector3(6.08, 1.48, -0.86),
		Vector3(6.04, 0.88, -0.94),
	], 0.019, 0.010, vine_mat, leaf_mat, 11)

	# Tralci d'edera sui divisori e fianchi della libreria Nord (z ~ -4.05..-4.25)
	_add_lowpoly_vine(flora_root, [
		Vector3(-1.68, 2.18, -4.02),
		Vector3(-1.58, 1.82, -3.96),
		Vector3(-1.66, 1.42, -3.94),
		Vector3(-1.54, 1.02, -3.92),
	], 0.020, 0.010, vine_mat, leaf_mat, 10)
	_add_lowpoly_vine(flora_root, [
		Vector3(4.86, 2.22, -4.06),
		Vector3(4.78, 1.84, -3.98),
		Vector3(4.84, 1.46, -3.96),
		Vector3(4.76, 1.06, -3.94),
	], 0.020, 0.010, vine_mat, leaf_mat, 10)
	_add_lowpoly_vine(flora_root, [
		Vector3(-4.88, 2.24, -4.08),
		Vector3(-4.96, 1.86, -4.02),
		Vector3(-4.88, 1.48, -3.98),
	], 0.018, 0.010, vine_mat, leaf_mat, 8)

	# Radici basse appoggiate sopra il bordo del tappeto (y = 0.022..0.036, mai tagliarlo!)
	var rug_roots: Array = [
		[
			Vector3(-5.92, 0.034, -0.82),
			Vector3(-4.95, 0.028, -0.58),
			Vector3(-3.92, 0.025, -0.34),
			Vector3(-2.78, 0.024, -0.18),
			Vector3(-1.95, 0.032, -0.04),
		],
		[
			Vector3(-5.78, 0.032, 0.25),
			Vector3(-4.72, 0.026, 0.36),
			Vector3(-3.65, 0.024, 0.44),
			Vector3(-2.55, 0.028, 0.56),
		],
		[
			Vector3(5.68, 0.034, -3.55),
			Vector3(5.12, 0.028, -3.12),
			Vector3(4.52, 0.024, -2.72),
		],
	]
	for path in rug_roots:
		_add_lowpoly_vine(flora_root, path, 0.040, 0.014, root_mat, leaf_mat, 0)

	# Cuscini di muschio morbidi su davanzale Ovest, macerie NE e bordi tappeto
	var moss_specs: Array = [
		[Vector3(-5.68, 0.06, -1.78), Vector3(0.46, 0.14, 0.36), true],
		[Vector3(-5.42, 0.05, -0.78), Vector3(0.38, 0.12, 0.30), false],
		[Vector3(-6.02, 1.62, -1.25), Vector3(0.24, 0.10, 0.62), true],
		[Vector3(5.48, 0.08, -4.18), Vector3(0.56, 0.16, 0.42), true],
		[Vector3(5.12, 0.06, -3.66), Vector3(0.44, 0.13, 0.34), false],
		[Vector3(5.72, 0.06, -3.16), Vector3(0.40, 0.12, 0.32), true],
		[Vector3(-5.52, 0.06, 3.24), Vector3(0.48, 0.13, 0.36), false],
		[Vector3(-2.12, 0.034, -0.58), Vector3(0.34, 0.05, 0.28), true],
		[Vector3(-4.92, 0.04, -1.32), Vector3(0.38, 0.08, 0.30), false],
		[Vector3(-5.88, 0.05, -0.42), Vector3(0.34, 0.09, 0.26), true],
		[Vector3(5.88, 0.05, -2.42), Vector3(0.34, 0.10, 0.28), true],
		[Vector3(-1.68, 2.06, -4.38), Vector3(0.34, 0.08, 0.26), true],
		[Vector3(4.86, 2.06, -4.32), Vector3(0.32, 0.08, 0.24), false],
	]
	for ms in moss_specs:
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 10
		sm.rings = 6
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.position = ms[0] as Vector3
		mi.scale = ms[1] as Vector3
		mi.material_override = moss_bright if bool(ms[2]) else moss_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.set_meta(&"no_outline", true)
		flora_root.add_child(mi)


func _add_lowpoly_vine(
	parent: Node3D,
	pts: Array,
	r_start: float,
	r_end: float,
	stem_mat: Material,
	leaf_mat: Material,
	leaf_count: int
) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i] as Vector3
		var b: Vector3 = pts[i + 1] as Vector3
		var seg := b - a
		var seg_len := seg.length()
		if seg_len < 0.02:
			continue
		var t0 := float(i) / maxf(1.0, float(pts.size() - 1))
		var t1 := float(i + 1) / maxf(1.0, float(pts.size() - 1))
		var cm := CylinderMesh.new()
		cm.top_radius = lerpf(r_start, r_end, t1)
		cm.bottom_radius = lerpf(r_start, r_end, t0)
		cm.height = seg_len
		cm.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = stem_mat
		mi.position = (a + b) * 0.5
		var up := seg.normalized()
		var ref := Vector3.FORWARD if absf(up.y) > 0.9 else Vector3.UP
		var right := up.cross(ref).normalized()
		var fwd := right.cross(up).normalized()
		mi.basis = Basis(right, up, fwd)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)

	if leaf_count <= 0:
		return
	var lmesh := BoxMesh.new()
	lmesh.size = Vector3(0.11, 0.018, 0.075)
	for li in range(leaf_count):
		var u: float = float(li) / maxf(1.0, float(leaf_count - 1))
		var fidx: float = u * float(pts.size() - 1)
		var i0: int = clampi(int(floor(fidx)), 0, pts.size() - 2)
		var frac: float = fidx - float(i0)
		var p: Vector3 = (pts[i0] as Vector3).lerp(pts[i0 + 1] as Vector3, frac)
		var side: float = -1.0 if li % 2 == 0 else 1.0
		var leaf := MeshInstance3D.new()
		leaf.mesh = lmesh
		leaf.material_override = leaf_mat
		leaf.position = p + Vector3(side * 0.045, 0.018 * sin(float(li) * 1.9), 0.048 * side)
		leaf.rotation = Vector3(0.28 * side, float(li) * 0.92, 0.36 * side)
		leaf.scale = Vector3.ONE * lerpf(0.84, 1.34, float((li * 7) % 11) / 10.0)
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(leaf)


# ------------------------------------------------------------------------------
# 4. 5 GRUPPI DI FUNGHETTI BIOLUMINESCENTI CIANO (accento cromatico 2056)
# ------------------------------------------------------------------------------
func _build_bioluminescent_mushrooms() -> void:
	var mush_root := Node3D.new()
	mush_root.name = "BioluminescentMushrooms"
	add_child(mush_root)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.36, 0.96, 0.94)
	cap_mat.emission_enabled = true
	cap_mat.emission = Color(0.32, 0.94, 0.90)
	cap_mat.emission_energy_multiplier = 0.88
	cap_mat.roughness = 0.92
	cap_mat.metallic = 0.0

	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.76, 0.96, 0.94)
	stem_mat.emission_enabled = true
	stem_mat.emission = Color(0.36, 0.82, 0.84)
	stem_mat.emission_energy_multiplier = 0.24
	stem_mat.roughness = 0.96
	stem_mat.metallic = 0.0

	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.24, 0.88, 0.86, 0.46)
	halo_mat.albedo_texture = _make_radial_halo_texture()
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var clusters: Array = [
		{"pos": Vector3(-5.26, 0.0, -2.02), "scale": 1.15, "light_e": 0.60}, # Sotto finestra Ovest (vicino pouf)
		{"pos": Vector3(5.32, 0.0, -3.52), "scale": 1.24, "light_e": 0.68},  # Angolo NE vicino travi/macerie
		{"pos": Vector3(5.48, 0.0, -2.54), "scale": 0.96, "light_e": 0.46},  # Stipite nord porta Est
		{"pos": Vector3(-5.14, 0.0, 3.06), "scale": 1.05, "light_e": 0.50},  # Angolo SW
		{"pos": Vector3(-1.68, 0.0, -3.72), "scale": 0.92, "light_e": 0.44}, # Base divisore libreria centrale
	]
	for ci in range(clusters.size()):
		var cl: Dictionary = clusters[ci] as Dictionary
		var cpos: Vector3 = cl["pos"] as Vector3
		var cs: float = float(cl["scale"])
		var holder := Node3D.new()
		holder.position = cpos
		mush_root.add_child(holder)

		var offsets: Array = [
			[Vector3(0.0, 0.0, 0.0), 0.145, 0.095, Vector3(0.08, 0.0, -0.06)],
			[Vector3(0.11, 0.0, 0.05), 0.098, 0.064, Vector3(-0.14, 0.4, 0.18)],
			[Vector3(-0.09, 0.0, 0.06), 0.082, 0.054, Vector3(0.16, -0.5, -0.22)],
			[Vector3(0.03, 0.0, -0.10), 0.112, 0.072, Vector3(-0.10, 0.9, -0.12)],
			[Vector3(-0.12, 0.0, -0.05), 0.068, 0.044, Vector3(0.20, 0.2, 0.16)],
		]
		for od in offsets:
			var opos: Vector3 = (od[0] as Vector3) * cs
			var stem_h: float = float(od[1]) * cs
			var cap_r: float = float(od[2]) * cs
			var tilt: Vector3 = od[3] as Vector3

			var stem_pivot := Node3D.new()
			stem_pivot.position = opos
			stem_pivot.rotation = tilt
			holder.add_child(stem_pivot)

			var stem_mesh := CylinderMesh.new()
			stem_mesh.top_radius = cap_r * 0.22
			stem_mesh.bottom_radius = cap_r * 0.34
			stem_mesh.height = stem_h
			stem_mesh.radial_segments = 8
			var stem_mi := MeshInstance3D.new()
			stem_mi.mesh = stem_mesh
			stem_mi.material_override = stem_mat
			stem_mi.position = Vector3(0.0, stem_h * 0.5, 0.0)
			stem_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stem_pivot.add_child(stem_mi)

			var cap_mesh := SphereMesh.new()
			cap_mesh.radius = cap_r
			cap_mesh.height = cap_r * 0.95
			cap_mesh.radial_segments = 10
			cap_mesh.rings = 5
			var cap_mi := MeshInstance3D.new()
			cap_mi.mesh = cap_mesh
			cap_mi.material_override = cap_mat
			cap_mi.position = Vector3(0.0, stem_h * 0.98, 0.0)
			cap_mi.scale = Vector3(1.08, 0.64, 1.08)
			cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stem_pivot.add_child(cap_mi)

		# Alone radiale morbido sul pavimento
		var halo_pm := PlaneMesh.new()
		halo_pm.size = Vector2(0.86 * cs, 0.86 * cs)
		var halo_mi := MeshInstance3D.new()
		halo_mi.mesh = halo_pm
		halo_mi.material_override = halo_mat
		halo_mi.position = Vector3(0.0, 0.025, 0.0)
		halo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo_mi.set_meta(&"is_ao_decal", true)
		holder.add_child(halo_mi)

		var ml := OmniLight3D.new()
		ml.position = cpos + Vector3(0.0, 0.24 * cs, 0.0)
		ml.light_color = Color(0.26, 0.92, 0.90)
		var base_e: float = float(cl["light_e"])
		ml.light_energy = base_e
		ml.set_meta(&"base_energy", base_e)
		ml.light_specular = 0.0
		ml.omni_range = 2.6
		ml.omni_attenuation = 1.9
		ml.shadow_enabled = false
		mush_root.add_child(ml)
		_mushroom_lights.append(ml)


func _make_radial_halo_texture() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	for y in range(s):
		for x in range(s):
			var d := Vector2((float(x) - half) / half, (float(y) - half) / half).length()
			var a := clampf(pow(maxf(0.0, 1.0 - d), 2.1), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------
# 5. POZZANGHERE PIATTE AZZURRO PALLIDO & TRIANGOLI DI VETRO ROTTO (finestra Ovest)
# ------------------------------------------------------------------------------
func _build_flat_puddles_and_broken_glass() -> void:
	var pg_root := Node3D.new()
	pg_root.name = "PuddlesAndGlass"
	add_child(pg_root)

	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.albedo_color = Color(0.50, 0.70, 0.86, 0.64)
	puddle_mat.albedo_texture = _make_puddle_texture()
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puddle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var puddles: Array = [
		[Vector3(-4.48, 0.024, -1.18), Vector2(1.92, 1.24), 0.24],
		[Vector3(-3.98, 0.023, -0.46), Vector2(1.18, 0.84), -0.35],
		[Vector3(-5.12, 0.024, -0.82), Vector2(0.86, 0.62), 0.14],
	]
	for pd in puddles:
		var pm := PlaneMesh.new()
		pm.size = pd[1] as Vector2
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = puddle_mat
		mi.position = pd[0] as Vector3
		mi.rotation.y = float(pd[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"is_ao_decal", true)
		pg_root.add_child(mi)

	# Schegge triangolari piatte di vetro rotto sotto la finestra Ovest
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.58, 0.78, 0.94, 0.40)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var shard_pts: Array = [
		[Vector3(-5.88, 0.014, -1.42), 0.22, 0.4],
		[Vector3(-5.68, 0.014, -1.04), 0.16, 1.5],
		[Vector3(-5.42, 0.014, -1.62), 0.14, 2.3],
		[Vector3(-5.24, 0.014, -1.26), 0.18, -0.8],
		[Vector3(-5.62, 0.014, -0.68), 0.12, 1.1],
		[Vector3(-5.02, 0.014, -1.52), 0.11, -1.9],
	]
	for sp in shard_pts:
		var sz: float = float(sp[1])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(-sz * 0.5, 0.0, -sz * 0.35))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(sz * 0.6, 0.0, -sz * 0.1))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0.0, 0.0, sz * 0.55))
		var smi := MeshInstance3D.new()
		smi.mesh = st.commit()
		smi.material_override = glass_mat
		smi.position = sp[0] as Vector3
		smi.rotation.y = float(sp[2])
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pg_root.add_child(smi)


func _make_puddle_texture() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	for y in range(s):
		for x in range(s):
			var p := Vector2((float(x) - half) / half, (float(y) - half) / half)
			var ang := atan2(p.y, p.x)
			var wobble := 0.78 + 0.14 * sin(ang * 3.0 + 0.6) + 0.08 * cos(ang * 5.0 - 0.8)
			var d := p.length() / wobble
			var a := (1.0 - smoothstep(0.68, 0.96, d)) * 0.86
			var rim := smoothstep(0.64, 0.76, d) * (1.0 - smoothstep(0.84, 0.96, d))
			var col := Color(0.56, 0.78, 0.94, a).lerp(Color(0.82, 0.94, 1.0, a), rim * 0.45)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------
# 6. FOGLIE SECCHE SPARSE (MultiMeshInstance3D)
# ------------------------------------------------------------------------------
func _build_scattered_dry_leaves_multimesh() -> void:
	var lmesh := BoxMesh.new()
	lmesh.size = Vector3(0.11, 0.008, 0.068)
	var rng := RandomNumberGenerator.new()
	rng.seed = 205602
	var poses: Array[Transform3D] = []

	for _i in range(28):
		var px: float = rng.randf_range(-5.85, -3.45)
		var pz: float = rng.randf_range(-2.35, 0.35)
		var bas := Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.0, TAU), rng.randf_range(-0.08, 0.08)))
		bas = bas.scaled(Vector3.ONE * rng.randf_range(0.76, 1.32))
		poses.append(Transform3D(bas, Vector3(px, 0.028, pz)))

	for _i in range(18):
		var px: float = rng.randf_range(3.65, 5.85)
		var pz: float = rng.randf_range(-2.95, -0.45)
		var bas := Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.0, TAU), rng.randf_range(-0.06, 0.06)))
		bas = bas.scaled(Vector3.ONE * rng.randf_range(0.72, 1.24))
		poses.append(Transform3D(bas, Vector3(px, 0.028, pz)))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lmesh
	mm.instance_count = poses.size()
	for i in range(poses.size()):
		mm.set_instance_transform(i, poses[i])

	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.56, 0.44, 0.28)
	lmat.roughness = 0.96
	lmat.metallic = 0.0

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DryLeavesMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = lmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta(&"no_outline", true)
	add_child(mmi)


# ------------------------------------------------------------------------------
# 7. SPORE LUNARI FLUTTUANTI (CPUParticles3D solo 2056)
# ------------------------------------------------------------------------------
func _build_moonlight_spores() -> void:
	var p := CPUParticles3D.new()
	p.name = "MoonlightSpores"
	p.position = Vector3(-4.15, 1.65, -0.95)
	p.amount = 34
	p.lifetime = 5.4
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.15, 1.15, 1.85)
	p.direction = Vector3(0.28, 0.16, 0.12)
	p.spread = 52.0
	p.gravity = Vector3(0.0, 0.015, 0.0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.14
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.25

	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.72, 0.94, 1.0, 0.80)
	sm.albedo_texture = _make_radial_halo_texture()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	qm.material = sm
	p.mesh = qm
	add_child(p)
	_spores_particles = p


# ------------------------------------------------------------------------------
# 8. DECALCOMANIE OPACHE gl_compatibility-safe (colature umidita' + macchie tappeto)
# ------------------------------------------------------------------------------
func _build_matte_grime_decals() -> void:
	var dec_root := Node3D.new()
	dec_root.name = "MatteGrimeDecals"
	add_child(dec_root)

	var drip_mat := StandardMaterial3D.new()
	drip_mat.albedo_color = Color(0.14, 0.22, 0.28, 0.68)
	drip_mat.albedo_texture = _make_moisture_drip_texture()
	drip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drip_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	drip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var drips: Array = [
		[Vector3(-6.23, 2.38, -2.95), PI * 0.5, Vector2(0.84, 1.95)],
		[Vector3(-6.23, 2.18, 0.35), PI * 0.5, Vector2(0.76, 1.65)],
		[Vector3(4.95, 2.75, -5.14), 0.0, Vector2(0.92, 1.85)],
		[Vector3(-2.15, 2.92, -5.14), 0.0, Vector2(0.80, 1.48)],
	]
	for dd in drips:
		var qm := PlaneMesh.new()
		qm.size = dd[2] as Vector2
		qm.orientation = PlaneMesh.FACE_Z
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = drip_mat
		mi.position = dd[0] as Vector3
		mi.rotation.y = float(dd[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"is_ao_decal", true)
		dec_root.add_child(mi)

	var grime_mat := StandardMaterial3D.new()
	grime_mat.albedo_color = Color(0.24, 0.28, 0.30, 0.52)
	grime_mat.albedo_texture = _make_rug_grime_texture()
	grime_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grime_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grime_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var patches: Array = [
		[Vector3(-1.35, 0.031, 0.42), Vector2(1.42, 1.05), 0.28],
		[Vector3(1.12, 0.031, 2.38), Vector2(1.26, 0.88), -0.44],
		[Vector3(0.45, 0.031, 0.18), Vector2(1.12, 0.82), 0.12],
	]
	for pt in patches:
		var pm := PlaneMesh.new()
		pm.size = pt[1] as Vector2
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = grime_mat
		mi.position = pt[0] as Vector3
		mi.rotation.y = float(pt[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"is_ao_decal", true)
		dec_root.add_child(mi)


func _make_moisture_drip_texture() -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1)
		for x in range(w):
			var u := (float(x) / float(w - 1)) * 2.0 - 1.0
			var streak := 0.55 + 0.45 * sin(u * 14.0 + 0.7) * cos(u * 6.0 - 0.3)
			var top_w := pow(maxf(0.0, 1.0 - v), 0.85)
			var edge_x := 1.0 - smoothstep(0.35, 0.96, absf(u))
			var a := clampf(streak * top_w * edge_x * 0.78, 0.0, 0.80)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_rug_grime_texture() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	for y in range(s):
		for x in range(s):
			var p := Vector2((float(x) - half) / half, (float(y) - half) / half)
			var n := 0.55 + 0.25 * sin(p.x * 5.2 + p.y * 3.1) + 0.20 * cos(p.x * 7.8 - p.y * 6.4)
			var d := p.length()
			var a := (1.0 - smoothstep(0.28, 0.98, d)) * n * 0.62
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 0.68)))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------
# 9. NEBBIA AZZURRA E LAMA DI LUCE FREDDA DALLA PORTA EST SOCCHIUSA
# ------------------------------------------------------------------------------
func _build_ajar_door_mist_and_light() -> void:
	_door_mist_group = Node3D.new()
	_door_mist_group.name = "AjarDoorMist"
	add_child(_door_mist_group)

	# Porta Est in Stanza 2: pos (6.22, 0.0, -1.65), rivolta verso -X
	var slit_mat := StandardMaterial3D.new()
	slit_mat.albedo_color = Color(0.68, 0.88, 1.0, 0.88)
	slit_mat.albedo_texture = _make_door_slit_texture()
	slit_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slit_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	slit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slit_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	slit_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var slit_pm := PlaneMesh.new()
	slit_pm.size = Vector2(0.46, 2.28)
	slit_pm.orientation = PlaneMesh.FACE_Z
	var slit_mi := MeshInstance3D.new()
	slit_mi.mesh = slit_pm
	slit_mi.material_override = slit_mat
	slit_mi.position = Vector3(6.16, 1.15, -1.65)
	slit_mi.rotation.y = -PI * 0.5
	slit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slit_mi.set_meta(&"is_ao_decal", true)
	_door_mist_group.add_child(slit_mi)

	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.56, 0.80, 0.96, 0.34)
	mist_mat.albedo_texture = _make_radial_halo_texture()
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mist_pm := PlaneMesh.new()
	mist_pm.size = Vector2(2.35, 2.20)
	mist_pm.orientation = PlaneMesh.FACE_Z
	var mist_mi := MeshInstance3D.new()
	mist_mi.mesh = mist_pm
	mist_mi.material_override = mist_mat
	mist_mi.position = Vector3(5.68, 1.10, -1.65)
	mist_mi.rotation.y = -PI * 0.5 + 0.14
	mist_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist_mi.set_meta(&"is_ao_decal", true)
	_door_mist_group.add_child(mist_mi)

	var spill_mat := StandardMaterial3D.new()
	spill_mat.albedo_color = Color(0.64, 0.84, 1.0, 0.64)
	spill_mat.albedo_texture = _make_door_floor_beam_texture()
	spill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var spill_pm := PlaneMesh.new()
	spill_pm.size = Vector2(1.42, 3.05)
	var spill_mi := MeshInstance3D.new()
	spill_mi.mesh = spill_pm
	spill_mi.material_override = spill_mat
	spill_mi.position = Vector3(4.85, 0.024, -1.52)
	spill_mi.rotation.y = -PI * 0.5 + 0.12
	spill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spill_mi.set_meta(&"is_ao_decal", true)
	_door_mist_group.add_child(spill_mi)

	_door_mist_light = OmniLight3D.new()
	_door_mist_light.position = Vector3(5.42, 1.28, -1.62)
	_door_mist_light.light_color = Color(0.54, 0.78, 0.98)
	_door_mist_light.light_energy = 0.72
	_door_mist_light.light_specular = 0.0
	_door_mist_light.omni_range = 4.6
	_door_mist_light.omni_attenuation = 1.65
	_door_mist_light.shadow_enabled = false
	add_child(_door_mist_light)


func _make_door_slit_texture() -> ImageTexture:
	var w := 32
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var vy := float(y) / float(h - 1)
		var vmask := smoothstep(0.0, 0.14, vy) * (1.0 - smoothstep(0.84, 1.0, vy))
		for x in range(w):
			var ux := absf((float(x) / float(w - 1)) * 2.0 - 1.0)
			var hmask := pow(maxf(0.0, 1.0 - ux), 2.1)
			img.set_pixel(x, y, Color(0.92, 0.98, 1.0, clampf(hmask * vmask, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_door_floor_beam_texture() -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1)
		var half_w := lerpf(0.18, 0.88, v)
		var len_fade := pow(maxf(0.0, 1.0 - v), 1.25)
		for x in range(w):
			var u := absf((float(x) / float(w - 1)) * 2.0 - 1.0)
			var edge := 1.0 - smoothstep(half_w * 0.48, half_w, u)
			img.set_pixel(x, y, Color(0.86, 0.95, 1.0, clampf(edge * len_fade * 0.85, 0.0, 0.85)))
	return ImageTexture.create_from_image(img)
