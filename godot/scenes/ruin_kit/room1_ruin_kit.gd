class_name Room1RuinKit
extends Node3D

## Kit modulare low-poly di rovina 2056 per Stanza 1 (Il Salotto):
## - Due travi rettangolari di legno appoggiate in diagonale dietro il baule
## - 4 varianti sfaccettate di macerie/mattoni distribuite via MultiMeshInstance3D
## - Edera stilizzata su finestra, camino e stipiti porta + cuscini di muschio e radici low-poly sui bordi del tappeto (senza mai tagliarlo)
## - Gruppi di funghetti bioluminescenti ciano (emission piatto + micro-luci locali)
## - Pozzanghere piatte azzurro pallido sotto finestra, foglie secche sparse, triangoli vetro rotto e spore CPUParticles3D
## - Decalcomanie opache (quad offset sicuri su gl_compatibility) per colature d'umidita' sui muri e macchie di fango/polvere sul tappeto
## - Nebbia azzurra tenue e lama di luce fredda dalla fessura della doppia porta socchiusa
## Tutte le mesh opache vengono vestite automaticamente con nyx_sol_surface.gdshader + nyx_sol_outline.gdshader.

var _door_mist_group: Node3D = null
var _door_mist_light: OmniLight3D = null
var _spores_particles: CPUParticles3D = null
var _mushroom_lights: Array[OmniLight3D] = []
var _built: bool = false


func build_kit() -> void:
	if _built:
		return
	_built = true
	name = "Room1RuinKit"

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
				var base_e: float = float(ml.get_meta(&"base_energy", 0.52))
				ml.light_energy = base_e * (0.92 + 0.08 * sin(elapsed * 2.1 + float(i) * 1.4))


# ------------------------------------------------------------------------------
# 1. DUE TRAVI RETTANGOLARI DI LEGNO APPOGGIATE IN DIAGONALE DIETRO IL BAULE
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

	# Trave principale lunga (stile trave crollata come nel target): poggia sul muro dietro il baule e scende verso il pavimento
	var beam_a := _make_faceted_beam(Vector3(3.35, 0.13, 0.24), beam_mat_a)
	beam_a.position = Vector3(-3.88, 0.80, -3.96)
	beam_a.rotation = Vector3(0.06, -0.34, -0.46)
	beams_root.add_child(beam_a)

	# Seconda trave piu' corta appoggiata dietro al baule (inclinazione morbida da trave appoggiata)
	var beam_b := _make_faceted_beam(Vector3(2.20, 0.12, 0.19), beam_mat_b)
	beam_b.position = Vector3(-4.58, 0.64, -4.42)
	beam_b.rotation = Vector3(-0.06, 0.24, 0.42)
	beams_root.add_child(beam_b)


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
		_make_faceted_chunk_mesh(Vector3(0.26, 0.15, 0.21), 11),
		_make_chamfered_brick_mesh(Vector3(0.23, 0.085, 0.115)),
		_make_faceted_slab_mesh(Vector3(0.32, 0.065, 0.24), 23),
		_make_faceted_chunk_mesh(Vector3(0.14, 0.095, 0.13), 37),
	]
	var colors: Array[Color] = [
		Color(0.40, 0.42, 0.44),  # Intonaco/pietra opaca grigio-ardesia
		Color(0.42, 0.29, 0.26),  # Mattone terracotta rotto del camino
		Color(0.35, 0.37, 0.40),  # Lastra piatta di pietra/intonaco
		Color(0.31, 0.33, 0.36),  # Scheggia scura di muratura
	]

	var buckets: Array = [[], [], [], []]

	# Zona A: cumulo principale sotto la finestra e dietro il baule (fedele al target)
	var zone_a: Array = [
		[Vector3(-4.95, 0.10, -4.55), Vector3(0.12, 0.4, -0.08), 1.45, 0],
		[Vector3(-4.62, 0.16, -4.42), Vector3(-0.22, 1.1, 0.14), 1.55, 0],
		[Vector3(-4.35, 0.12, -4.22), Vector3(0.18, 2.1, -0.12), 1.35, 2],
		[Vector3(-4.82, 0.24, -4.64), Vector3(0.32, -0.6, 0.20), 1.30, 0],
		[Vector3(-4.15, 0.08, -4.48), Vector3(0.05, 0.8, 0.10), 1.20, 2],
		[Vector3(-3.88, 0.07, -4.26), Vector3(-0.10, 1.7, -0.08), 1.10, 0],
		[Vector3(-4.48, 0.07, -3.96), Vector3(0.14, 0.2, 0.06), 1.15, 2],
		[Vector3(-4.12, 0.06, -3.82), Vector3(0.04, 2.5, -0.05), 1.05, 3],
		[Vector3(-3.62, 0.05, -4.42), Vector3(0.08, -1.2, 0.04), 1.00, 3],
		[Vector3(-3.28, 0.05, -4.18), Vector3(-0.04, 0.7, 0.06), 0.95, 2],
		[Vector3(-5.18, 0.08, -4.12), Vector3(0.10, 1.5, -0.12), 1.25, 0],
		[Vector3(-4.74, 0.06, -3.65), Vector3(-0.08, -0.4, 0.05), 1.00, 3],
		[Vector3(-3.45, 0.04, -3.85), Vector3(0.02, 1.9, 0.02), 0.85, 3],
		[Vector3(-4.92, 0.05, -3.35), Vector3(0.06, 0.9, -0.04), 0.92, 3],
		[Vector3(-2.95, 0.04, -4.35), Vector3(0.04, -0.8, 0.03), 0.90, 1],
		[Vector3(-4.35, 0.22, -4.55), Vector3(0.28, 0.5, -0.22), 1.25, 0],
		[Vector3(-4.62, 0.07, -4.08), Vector3(-0.14, 2.4, 0.09), 1.15, 1],
		[Vector3(-3.98, 0.05, -4.02), Vector3(0.06, 1.2, -0.04), 0.95, 3],
	]

	# Zona B: mattoni e schegge davanti al camino spento
	var zone_b: Array = [
		[Vector3(2.85, 0.05, -3.85), Vector3(0.04, 0.45, 0.02), 1.10, 1],
		[Vector3(3.15, 0.05, -3.68), Vector3(-0.06, 1.25, 0.04), 1.05, 1],
		[Vector3(3.48, 0.04, -3.92), Vector3(0.08, -0.60, -0.05), 1.00, 2],
		[Vector3(3.75, 0.05, -3.72), Vector3(0.02, 0.88, 0.04), 1.15, 1],
		[Vector3(4.12, 0.06, -3.86), Vector3(-0.10, 2.15, 0.08), 1.20, 0],
		[Vector3(4.45, 0.05, -3.74), Vector3(0.05, -0.35, -0.03), 1.05, 1],
		[Vector3(4.78, 0.06, -3.95), Vector3(0.12, 1.50, 0.06), 1.15, 2],
		[Vector3(5.05, 0.05, -3.65), Vector3(-0.04, 0.30, 0.04), 0.95, 1],
		[Vector3(2.62, 0.04, -3.62), Vector3(0.02, 2.60, -0.02), 0.88, 3],
		[Vector3(3.32, 0.04, -3.48), Vector3(-0.03, 0.72, 0.05), 0.85, 3],
		[Vector3(3.92, 0.04, -3.55), Vector3(0.04, -1.10, 0.02), 0.92, 3],
		[Vector3(4.58, 0.04, -3.52), Vector3(0.06, 1.85, -0.04), 0.90, 3],
	]

	# Zona C: lastre di pietra e macerie verso il divano e il tavolino (lato destro come nel target)
	var zone_c: Array = [
		[Vector3(3.25, 0.04, -0.68), Vector3(0.02, 0.42, 0.02), 1.25, 2],
		[Vector3(3.58, 0.05, -0.82), Vector3(-0.06, 1.18, 0.04), 1.18, 2],
		[Vector3(3.86, 0.06, -0.58), Vector3(0.08, -0.52, -0.05), 1.12, 0],
		[Vector3(4.12, 0.05, -0.95), Vector3(0.04, 2.10, 0.03), 1.05, 2],
		[Vector3(3.42, 0.04, -0.35), Vector3(-0.03, 0.86, 0.02), 0.96, 3],
		[Vector3(3.74, 0.04, -0.24), Vector3(0.05, -1.35, -0.04), 0.90, 1],
		[Vector3(4.28, 0.05, -0.45), Vector3(0.06, 0.65, 0.04), 1.08, 0],
		[Vector3(3.12, 0.04, -0.98), Vector3(-0.02, 1.75, 0.03), 0.86, 3],
		[Vector3(2.96, 0.04, -0.52), Vector3(0.03, -0.25, 0.02), 0.82, 3],
		[Vector3(4.02, 0.04, -0.12), Vector3(0.04, 2.40, -0.03), 0.88, 2],
	]

	# Zona D: pochi frammenti vicini alla porta socchiusa e vicino alla libreria
	var zone_d: Array = [
		[Vector3(-1.22, 0.04, -4.38), Vector3(0.03, 0.55, 0.02), 0.85, 3],
		[Vector3(1.18, 0.04, -4.42), Vector3(-0.04, 1.35, 0.03), 0.88, 3],
		[Vector3(-4.92, 0.04, -2.55), Vector3(0.04, -0.75, 0.02), 0.92, 2],
		[Vector3(-4.52, 0.04, -2.18), Vector3(-0.03, 2.05, -0.03), 0.84, 3],
		[Vector3(-3.65, 0.04, 2.75), Vector3(0.05, 0.85, 0.03), 0.95, 2],
		[Vector3(-3.28, 0.04, 3.08), Vector3(-0.04, 1.92, 0.02), 0.88, 3],
	]

	for zone in [zone_a, zone_b, zone_c, zone_d]:
		for item in zone:
			var pos: Vector3 = item[0] as Vector3
			var rot: Vector3 = item[1] as Vector3
			var sc: float = float(item[2])
			var kind: int = clampi(int(item[3]), 0, 3)
			var basis := Basis.from_euler(rot).scaled(Vector3.ONE * sc)
			(buckets[kind] as Array).append(Transform3D(basis, pos))

	for k in range(4):
		var xforms: Array = buckets[k] as Array
		if xforms.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k]
		mm.custom_aabb = AABB(Vector3(-6.5, -0.5, -5.5), Vector3(13.0, 2.0, 11.0))
		mm.instance_count = xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i] as Transform3D)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "RubbleVariant_%d" % k
		mmi.multimesh = mm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = colors[k]
		sm.roughness = 0.96
		sm.metallic = 0.0
		mmi.material_override = sm
		mmi.set_meta(&"no_outline", true)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rubble_root.add_child(mmi)


func _make_faceted_chunk_mesh(ext: Vector3, seed_i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx: float = ext.x * 0.5
	var hy: float = ext.y * 0.5
	var hz: float = ext.z * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var verts: Array[Vector3] = [
		Vector3(-hx, -hy, -hz),
		Vector3(hx * 0.92, -hy, -hz * 0.88),
		Vector3(hx, -hy, hz * 0.94),
		Vector3(-hx * 0.86, -hy, hz),
		Vector3(-hx * 0.72, hy * 0.85, -hz * 0.68),
		Vector3(hx * 0.66, hy, -hz * 0.58),
		Vector3(hx * 0.76, hy * 0.78, hz * 0.64),
		Vector3(-hx * 0.64, hy * 0.92, hz * 0.74),
	]
	for vi in range(4, 8):
		verts[vi] += Vector3(
			rng.randf_range(-hx * 0.14, hx * 0.14),
			rng.randf_range(-hy * 0.14, hy * 0.14),
			rng.randf_range(-hz * 0.14, hz * 0.14)
		)
	var faces := [
		[4, 5, 6, 7],
		[0, 3, 2, 1],
		[0, 1, 5, 4],
		[1, 2, 6, 5],
		[2, 3, 7, 6],
		[3, 0, 4, 7],
	]
	for f in faces:
		var v0: Vector3 = verts[int(f[0])]
		var v1: Vector3 = verts[int(f[1])]
		var v2: Vector3 = verts[int(f[2])]
		var v3: Vector3 = verts[int(f[3])]
		var n: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
		st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(v1)
		st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(v0)
		st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(v2)
		st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(v3)
	return st.commit()


func _make_chamfered_brick_mesh(ext: Vector3) -> ArrayMesh:
	return _make_faceted_chunk_mesh(ext, 107)


func _make_faceted_slab_mesh(ext: Vector3, seed_i: int) -> ArrayMesh:
	return _make_faceted_chunk_mesh(ext, seed_i)


# ------------------------------------------------------------------------------
# 3. EDERA STILIZZATA, CUSCINI DI MUSCHIO E RADICI LOW-POLY SUI BORDI TAPPETO
# ------------------------------------------------------------------------------
func _build_stylized_ivy_and_roots() -> void:
	var flora_root := Node3D.new()
	flora_root.name = "StylizedFloraAndRoots"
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
	moss_mat.roughness = 0.96
	moss_mat.metallic = 0.0

	var moss_bright := StandardMaterial3D.new()
	moss_bright.albedo_color = Color(0.20, 0.31, 0.17)
	moss_bright.roughness = 0.96
	moss_bright.metallic = 0.0

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.16, 0.27, 0.15)
	leaf_mat.roughness = 0.96
	leaf_mat.metallic = 0.0

	# Edera stilizzata densa intorno alla finestra NO (-3.65, y=1.5..4.1, z=-5.06)
	_add_lowpoly_vine(flora_root, [
		Vector3(-4.52, 4.05, -5.06),
		Vector3(-4.48, 3.35, -5.04),
		Vector3(-4.54, 2.58, -5.04),
		Vector3(-4.46, 1.88, -5.02),
		Vector3(-4.18, 1.72, -5.00),
	], 0.022, vine_mat, leaf_mat, 22)
	_add_lowpoly_vine(flora_root, [
		Vector3(-2.78, 4.08, -5.06),
		Vector3(-2.74, 3.38, -5.04),
		Vector3(-2.82, 2.65, -5.04),
		Vector3(-2.88, 1.92, -5.02),
		Vector3(-3.16, 1.72, -5.00),
	], 0.022, vine_mat, leaf_mat, 20)
	_add_lowpoly_vine(flora_root, [
		Vector3(-4.50, 3.92, -5.04),
		Vector3(-3.88, 3.86, -5.04),
		Vector3(-3.20, 3.90, -5.04),
		Vector3(-2.78, 3.84, -5.04),
	], 0.020, vine_mat, leaf_mat, 16)

	# Edera stilizzata sugli stipiti della doppia porta (x = -1.16 e +1.16, z = -5.04)
	_add_lowpoly_vine(flora_root, [
		Vector3(-1.14, 0.05, -4.96),
		Vector3(-1.18, 0.65, -5.00),
		Vector3(-1.14, 1.38, -5.02),
		Vector3(-1.20, 2.08, -5.02),
	], 0.020, vine_mat, leaf_mat, 18)
	_add_lowpoly_vine(flora_root, [
		Vector3(1.16, 0.05, -4.96),
		Vector3(1.18, 0.62, -5.00),
		Vector3(1.15, 1.28, -5.02),
		Vector3(1.20, 1.82, -5.02),
	], 0.020, vine_mat, leaf_mat, 15)

	# Edera stilizzata sul lato del camino (x = 2.62..3.15, z = -4.35)
	_add_lowpoly_vine(flora_root, [
		Vector3(2.82, 1.72, -4.24),
		Vector3(2.74, 1.22, -4.20),
		Vector3(2.80, 0.68, -4.14),
		Vector3(2.94, 0.14, -4.02),
	], 0.020, vine_mat, leaf_mat, 15)

	# Piccoli ciuffi organici morbidi di muschio verde-bosco scuro (raggruppati intorno a funghi e radici, ZERO tagli sul tappeto!)
	var moss_specs := [
		# Angolo basso-sinistra (raggruppato compatto sotto i funghetti bioluminescenti)
		[Vector3(-3.32, 0.024, 3.22), Vector3(0.42, 0.070, 0.36), 0.25, true],
		[Vector3(-3.16, 0.022, 3.30), Vector3(0.34, 0.058, 0.30), -0.40, false],
		[Vector3(-3.48, 0.022, 3.14), Vector3(0.32, 0.055, 0.28), 0.65, false],
		[Vector3(-3.04, 0.022, 3.12), Vector3(0.28, 0.048, 0.26), 0.15, true],
		[Vector3(-3.38, 0.020, 3.38), Vector3(0.30, 0.050, 0.26), -0.22, false],
		# Base del baule e angolo NO del tappeto
		[Vector3(-2.52, 0.022, -1.08), Vector3(0.34, 0.055, 0.28), 0.35, true],
		[Vector3(-2.82, 0.022, -1.48), Vector3(0.38, 0.060, 0.32), -0.25, false],
		[Vector3(-3.32, 0.022, -1.96), Vector3(0.34, 0.055, 0.30), 0.52, false],
		[Vector3(-3.66, 0.022, -2.24), Vector3(0.30, 0.050, 0.26), -0.18, true],
		# Lato destro verso il divano / macerie
		[Vector3(3.64, 0.022, -0.44), Vector3(0.38, 0.062, 0.32), -0.32, true],
		[Vector3(3.40, 0.020, -0.58), Vector3(0.32, 0.052, 0.28), 0.42, false],
		[Vector3(3.84, 0.020, -0.28), Vector3(0.28, 0.046, 0.24), -0.15, false],
		# Stipiti porta
		[Vector3(-1.14, 0.020, -4.54), Vector3(0.26, 0.046, 0.24), 0.18, true],
		[Vector3(1.14, 0.020, -4.54), Vector3(0.24, 0.044, 0.22), -0.22, true],
	]
	for ms in moss_specs:
		var m_mesh := SphereMesh.new()
		m_mesh.radius = 0.5
		m_mesh.height = 1.0
		m_mesh.radial_segments = 14
		m_mesh.rings = 6
		var mi := MeshInstance3D.new()
		mi.mesh = m_mesh
		mi.position = ms[0] as Vector3
		mi.scale = ms[1] as Vector3
		mi.rotation.y = float(ms[2])
		mi.material_override = moss_bright if bool(ms[3]) else moss_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"no_outline", true)
		flora_root.add_child(mi)

	# Radici ramificate scure che strisciano dal baule sul bordo NO del tappeto e dall'angolo basso-sinistra sul tappeto
	_add_lowpoly_vine(flora_root, [
		Vector3(-4.10, 0.036, -2.55),
		Vector3(-3.45, 0.034, -2.12),
		Vector3(-2.78, 0.032, -1.62),
		Vector3(-2.22, 0.030, -1.04),
		Vector3(-1.74, 0.029, -0.78),
	], 0.024, root_mat, leaf_mat, 0)
	_add_lowpoly_vine(flora_root, [
		Vector3(-3.45, 0.032, -2.12),
		Vector3(-2.98, 0.030, -1.96),
		Vector3(-2.45, 0.029, -1.75),
	], 0.018, root_mat, leaf_mat, 0)
	_add_lowpoly_vine(flora_root, [
		Vector3(-3.68, 0.036, 3.38),
		Vector3(-2.95, 0.034, 3.18),
		Vector3(-2.24, 0.032, 3.04),
		Vector3(-1.55, 0.030, 3.14),
	], 0.026, root_mat, leaf_mat, 0)
	_add_lowpoly_vine(flora_root, [
		Vector3(-2.75, 0.032, 3.15),
		Vector3(-2.35, 0.030, 2.86),
		Vector3(-1.95, 0.029, 2.68),
	], 0.016, root_mat, leaf_mat, 0)
	_add_lowpoly_vine(flora_root, [
		Vector3(3.72, 0.034, -0.35),
		Vector3(3.05, 0.032, -0.14),
		Vector3(2.48, 0.030, 0.08),
	], 0.020, root_mat, leaf_mat, 0)


func _add_lowpoly_vine(
	parent: Node3D,
	pts: Array,
	base_radius: float,
	stem_mat: Material,
	leaf_mat: Material,
	leaf_count: int
) -> void:
	if pts.size() < 2:
		return
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i] as Vector3
		var b: Vector3 = pts[i + 1] as Vector3
		var seg: Vector3 = b - a
		var seg_len: float = seg.length()
		if seg_len < 0.01:
			continue
		var t0: float = float(i) / float(pts.size() - 1)
		var t1: float = float(i + 1) / float(pts.size() - 1)
		var cyl := CylinderMesh.new()
		cyl.bottom_radius = maxf(0.008, base_radius * (1.0 - t0 * 0.45))
		cyl.top_radius = maxf(0.006, base_radius * (1.0 - t1 * 0.45))
		cyl.height = seg_len + 0.015
		cyl.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = stem_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mid: Vector3 = (a + b) * 0.5
		var up_axis: Vector3 = seg.normalized()
		var ref_v: Vector3 = Vector3.RIGHT if absf(up_axis.y) > 0.92 else Vector3.UP
		var x_axis: Vector3 = ref_v.cross(up_axis).normalized()
		var z_axis: Vector3 = x_axis.cross(up_axis).normalized()
		mi.transform = Transform3D(Basis(x_axis, up_axis, z_axis), mid)
		parent.add_child(mi)

	if leaf_count <= 0:
		return
	var leaf_box := BoxMesh.new()
	leaf_box.size = Vector3(0.085, 0.018, 0.105)
	for li in range(leaf_count):
		var frac: float = (float(li) + 0.5) / float(leaf_count)
		var fidx: float = frac * float(pts.size() - 1)
		var idx: int = mini(int(fidx), pts.size() - 2)
		var local_t: float = fidx - float(idx)
		var p: Vector3 = (pts[idx] as Vector3).lerp(pts[idx + 1] as Vector3, local_t)
		var side: float = -1.0 if (li % 2 == 0) else 1.0
		var lmi := MeshInstance3D.new()
		lmi.mesh = leaf_box
		lmi.position = p + Vector3(side * 0.048, 0.016, 0.025)
		lmi.rotation = Vector3(0.28 * side, float(li) * 0.85, side * 0.36)
		lmi.scale = Vector3.ONE * (0.72 + float(li % 3) * 0.16)
		lmi.material_override = leaf_mat
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lmi.set_meta(&"no_outline", true)
		parent.add_child(lmi)


# ------------------------------------------------------------------------------
# 4. FUNGHETTI BIOLUMINESCENTI CIANO (EMISSION PIATTO + MICRO-LUCI LOCALI)
# ------------------------------------------------------------------------------
func _build_bioluminescent_mushrooms() -> void:
	var mush_root := Node3D.new()
	mush_root.name = "BioluminescentMushrooms"
	add_child(mush_root)

	# StandardMaterial3D ombreggiati (mai SHADING_MODE_UNSHADED + emission_enabled su gl_compatibility/Intel WebGL2)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.36, 0.96, 0.94)
	cap_mat.roughness = 0.92
	cap_mat.metallic = 0.0
	cap_mat.emission_enabled = true
	cap_mat.emission = Color(0.32, 0.94, 0.90)
	cap_mat.emission_energy_multiplier = 0.88

	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.76, 0.96, 0.94)
	stem_mat.roughness = 0.96
	stem_mat.metallic = 0.0
	stem_mat.emission_enabled = true
	stem_mat.emission = Color(0.36, 0.82, 0.84)
	stem_mat.emission_energy_multiplier = 0.24

	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	halo_mat.albedo_color = Color(0.24, 0.88, 0.86, 0.46)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.076
	cap_mesh.height = 0.080
	cap_mesh.radial_segments = 12
	cap_mesh.rings = 6

	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.013
	stem_mesh.bottom_radius = 0.019
	stem_mesh.height = 0.175
	stem_mesh.radial_segments = 6

	# 5 gruppi posizionati esattamente come nel target (angolo basso-sx, porta sx/dx, lato divano/camino, dietro baule)
	var clusters := [
		{"pos": Vector3(-3.32, 0.04, 3.22), "scale": 1.15, "light_e": 0.70, "range": 2.35},
		{"pos": Vector3(-1.14, 0.02, -4.48), "scale": 0.96, "light_e": 0.54, "range": 1.85},
		{"pos": Vector3(1.16, 0.02, -4.50), "scale": 0.92, "light_e": 0.52, "range": 1.85},
		{"pos": Vector3(3.62, 0.03, -0.42), "scale": 1.10, "light_e": 0.64, "range": 2.25},
		{"pos": Vector3(-4.22, 0.03, -3.48), "scale": 0.88, "light_e": 0.44, "range": 1.75},
	]
	var offsets := [
		[Vector3(0.0, 0.0, 0.0), 1.08, Vector3(0.04, 0.0, 0.06)],
		[Vector3(0.12, 0.0, 0.07), 0.82, Vector3(-0.08, 0.4, -0.10)],
		[Vector3(-0.11, 0.0, 0.09), 0.72, Vector3(0.08, -0.5, 0.12)],
		[Vector3(0.05, 0.0, -0.11), 0.62, Vector3(-0.05, 1.1, 0.08)],
	]

	var stem_xfs: Array[Transform3D] = []
	var cap_xfs: Array[Transform3D] = []
	var st_local := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.095, 0.0))
	var cp_local := Transform3D(Basis.IDENTITY.scaled(Vector3(1.12, 0.72, 1.12)), Vector3(0.0, 0.195, 0.0))

	for cl in clusters:
		var cpos: Vector3 = cl["pos"] as Vector3
		var csc: float = float(cl["scale"])
		var cg_xf := Transform3D(Basis.IDENTITY, cpos)
		# Alone morbido bioluminescente sul pavimento sotto i funghetti
		var h_pm := PlaneMesh.new()
		h_pm.size = Vector2(0.95 * csc, 0.95 * csc)
		var h_mi := MeshInstance3D.new()
		h_mi.mesh = h_pm
		h_mi.position = cpos + Vector3(0.0, 0.022, 0.0)
		h_mi.material_override = halo_mat
		h_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h_mi.set_meta(&"is_ao_decal", true)
		mush_root.add_child(h_mi)
		for of in offsets:
			var op: Vector3 = (of[0] as Vector3) * csc
			var osc: float = float(of[1]) * csc
			var orot: Vector3 = of[2] as Vector3
			var mg_xf := Transform3D(Basis.from_euler(orot).scaled(Vector3.ONE * osc), op)
			stem_xfs.append(cg_xf * mg_xf * st_local)
			cap_xfs.append(cg_xf * mg_xf * cp_local)

		# Micro-luce ciano locale a corto raggio (limitata su gl_compatibility WebGL2 per restare entro il limite luci per-oggetto)
		if MeshKit.is_desktop_forward_plus() or _mushroom_lights.is_empty():
			var omni := OmniLight3D.new()
			omni.position = cpos + Vector3(0.0, 0.28, 0.0)
			omni.light_color = Color(0.28, 0.92, 0.90)
			omni.light_energy = float(cl["light_e"])
			omni.set_meta(&"base_energy", float(cl["light_e"]))
			omni.light_specular = 0.0
			omni.omni_range = float(cl["range"])
			omni.omni_attenuation = 1.9
			omni.shadow_enabled = false
			mush_root.add_child(omni)
			_mushroom_lights.append(omni)

	var mush_aabb := AABB(Vector3(-5.0, -0.2, -5.0), Vector3(10.0, 1.2, 9.0))
	var stem_mm := MultiMesh.new()
	stem_mm.transform_format = MultiMesh.TRANSFORM_3D
	stem_mm.mesh = stem_mesh
	stem_mm.instance_count = stem_xfs.size()
	stem_mm.custom_aabb = mush_aabb
	for i in range(stem_xfs.size()):
		stem_mm.set_instance_transform(i, stem_xfs[i])
	var stem_mmi := MultiMeshInstance3D.new()
	stem_mmi.name = "MushroomStemsMultiMesh"
	stem_mmi.multimesh = stem_mm
	stem_mmi.material_override = stem_mat
	stem_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stem_mmi.set_meta(&"no_outline", true)
	stem_mmi.set_meta(&"skip_dust_2056", true)
	mush_root.add_child(stem_mmi)

	var cap_mm := MultiMesh.new()
	cap_mm.transform_format = MultiMesh.TRANSFORM_3D
	cap_mm.mesh = cap_mesh
	cap_mm.instance_count = cap_xfs.size()
	cap_mm.custom_aabb = mush_aabb
	for i in range(cap_xfs.size()):
		cap_mm.set_instance_transform(i, cap_xfs[i])
	var cap_mmi := MultiMeshInstance3D.new()
	cap_mmi.name = "MushroomCapsMultiMesh"
	cap_mmi.multimesh = cap_mm
	cap_mmi.material_override = cap_mat
	cap_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap_mmi.set_meta(&"no_outline", true)
	cap_mmi.set_meta(&"skip_dust_2056", true)
	mush_root.add_child(cap_mmi)


# ------------------------------------------------------------------------------
# 5. POZZANGHERE PIATTE AZZURRO PALLIDO & TRIANGOLI VETRO ROTTO FINESTRA
# ------------------------------------------------------------------------------
func _build_flat_puddles_and_broken_glass() -> void:
	var fx_root := Node3D.new()
	fx_root.name = "PuddlesAndBrokenGlass"
	add_child(fx_root)

	# Pozzanghere piatte stilizzate azzurro lunare sotto finestra e davanti al baule
	var puddle_tex := _make_puddle_texture()
	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.albedo_texture = puddle_tex
	puddle_mat.albedo_color = Color(0.50, 0.70, 0.86, 0.64)
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puddle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var puddles := [
		[Vector3(-3.02, 0.015, -3.15), Vector2(1.85, 1.24), 0.14],
		[Vector3(-3.88, 0.015, -2.55), Vector2(1.10, 0.72), -0.28],
		[Vector3(-2.35, 0.015, -3.65), Vector2(0.88, 0.56), 0.42],
	]
	for pd in puddles:
		var qm := PlaneMesh.new()
		qm.size = pd[1] as Vector2
		var pmi := MeshInstance3D.new()
		pmi.mesh = qm
		pmi.position = pd[0] as Vector3
		pmi.rotation.y = float(pd[2])
		pmi.material_override = puddle_mat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.set_meta(&"is_ao_decal", true)
		fx_root.add_child(pmi)

	# Semplici triangoli geometrici sottili di vetro rotto agli angoli del telaio finestra (-3.65, 2.75, -5.06)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.58, 0.78, 0.94, 0.40)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var win_center := Vector3(-3.65, 2.75, -5.07)
	var tris := [
		[Vector3(-0.78, 0.94, 0.0), Vector3(-0.46, 0.94, 0.0), Vector3(-0.78, 0.60, 0.0)],
		[Vector3(0.78, 0.94, 0.0), Vector3(0.50, 0.94, 0.0), Vector3(0.78, 0.64, 0.0)],
		[Vector3(-0.78, -0.94, 0.0), Vector3(-0.38, -0.94, 0.0), Vector3(-0.78, -0.58, 0.0)],
		[Vector3(0.78, -0.94, 0.0), Vector3(0.42, -0.94, 0.0), Vector3(0.78, -0.60, 0.0)],
		[Vector3(0.0, 0.04, 0.0), Vector3(0.24, 0.04, 0.0), Vector3(0.0, 0.26, 0.0)],
		[Vector3(0.0, -0.04, 0.0), Vector3(-0.22, -0.04, 0.0), Vector3(0.0, -0.24, 0.0)],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in tris:
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(tri[0] as Vector3)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(tri[1] as Vector3)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(tri[2] as Vector3)
	var gmi := MeshInstance3D.new()
	gmi.mesh = st.commit()
	gmi.position = win_center
	gmi.material_override = glass_mat
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(gmi)


func _make_puddle_texture() -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
			var ang: float = atan2(ny, nx)
			var wobble: float = 0.80 + 0.12 * sin(ang * 3.0 + 0.6) + 0.07 * cos(ang * 5.0 - 0.9)
			var r: float = sqrt(nx * nx + ny * ny) / wobble
			if r >= 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				var edge_rim: float = smoothstep(0.78, 0.94, r) * (1.0 - smoothstep(0.94, 1.0, r))
				var inner_glow: float = 1.0 - smoothstep(0.0, 0.72, r)
				var alpha: float = (1.0 - smoothstep(0.88, 1.0, r)) * 0.78
				var col := Color(0.46, 0.68, 0.84, alpha).lerp(Color(0.78, 0.92, 1.0, alpha), clampf(edge_rim * 0.65 + inner_glow * 0.25, 0.0, 1.0))
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------
# 6. FOGLIE SECCHE SPARSE (MULTIMESHINSTANCE3D) & SPORE LUNARI (CPUPARTICLES3D)
# ------------------------------------------------------------------------------
func _build_scattered_dry_leaves_multimesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v0 := Vector3(0.0, 0.0, -0.07)
	var v1 := Vector3(0.045, 0.008, 0.0)
	var v2 := Vector3(0.0, 0.0, 0.07)
	var v3 := Vector3(-0.045, 0.008, 0.0)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(v0)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(v1)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(v2)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(v0)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(v2)
	st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(v3)
	var leaf_mesh := st.commit()

	var leaf_spots: Array[Vector3] = [
		Vector3(-3.45, 0.018, -3.55), Vector3(-2.78, 0.018, -2.92), Vector3(-3.92, 0.018, -2.85),
		Vector3(-4.15, 0.018, -1.95), Vector3(-3.18, 0.018, -2.25), Vector3(-2.42, 0.018, -2.55),
		Vector3(-4.28, 0.018, 0.15), Vector3(-3.65, 0.018, 0.42), Vector3(-4.52, 0.018, 1.68),
		Vector3(-3.95, 0.018, 2.05), Vector3(-3.48, 0.018, 2.42), Vector3(-2.85, 0.018, 2.95),
		Vector3(-1.42, 0.018, -3.95), Vector3(-0.68, 0.018, -3.45), Vector3(0.72, 0.018, -3.82),
		Vector3(2.95, 0.018, -3.25), Vector3(3.62, 0.018, -2.95), Vector3(3.42, 0.018, -1.25),
		Vector3(3.15, 0.018, -0.45), Vector3(2.65, 0.018, 0.45), Vector3(-2.12, 0.032, 0.25),
		Vector3(-1.85, 0.032, 2.38), Vector3(1.95, 0.032, -0.58), Vector3(2.22, 0.032, 1.48),
	]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf_mesh
	mm.custom_aabb = AABB(Vector3(-6.5, -0.5, -5.5), Vector3(13.0, 1.5, 11.0))
	mm.instance_count = leaf_spots.size()
	for i in range(leaf_spots.size()):
		var yaw: float = float(i) * 1.37
		var sc: float = 0.85 + float(i % 4) * 0.18
		var basis := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3.ONE * sc)
		mm.set_instance_transform(i, Transform3D(basis, leaf_spots[i]))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ScatteredDryLeaves"
	mmi.multimesh = mm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.56, 0.44, 0.28)
	lmat.roughness = 0.96
	lmat.metallic = 0.0
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mmi.material_override = lmat
	mmi.set_meta(&"no_outline", true)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _build_moonlight_spores() -> void:
	var p := CPUParticles3D.new()
	p.name = "MoonlightSpores2056"
	p.position = Vector3(-3.35, 1.45, -3.55)
	p.amount = 22
	p.lifetime = 4.2
	p.preprocess = 1.5
	p.speed_scale = 0.65
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.15, 1.25, 1.35)
	p.direction = Vector3(0.18, 0.35, 0.25)
	p.spread = 45.0
	p.gravity = Vector3(0.0, 0.03, 0.0)
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.11
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.25
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(0.66, 0.92, 1.0, 0.85)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.visible = false
	add_child(p)
	_spores_particles = p


# ------------------------------------------------------------------------------
# 7. STRATO 3: DECALCOMANIE OPACHE (COLATURE UMIDITA' MURI & FANGO/POLVERE TAPPETO)
# ------------------------------------------------------------------------------
func _build_matte_grime_decals() -> void:
	var decal_root := Node3D.new()
	decal_root.name = "MatteGrimeDecals"
	add_child(decal_root)

	# Colature verticali d'umidita' sui muri (quad offset sicuri su gl_compatibility, zero specular)
	var drip_tex := _make_moisture_drip_texture()
	var drip_mat := StandardMaterial3D.new()
	drip_mat.albedo_texture = drip_tex
	drip_mat.albedo_color = Color(0.14, 0.22, 0.28, 0.68)
	drip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_mat.roughness = 1.0
	drip_mat.metallic = 0.0
	drip_mat.metallic_specular = 0.0
	drip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drip_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var hd: float = 5.2
	var hw: float = 6.3
	var wall_drips := [
		[Vector3(-3.65, 1.38, -hd + 0.022), Vector3(PI * 0.5, 0.0, 0.0), Vector2(2.35, 1.15)],
		[Vector3(-4.85, 2.75, -hd + 0.022), Vector3(PI * 0.5, 0.0, 0.0), Vector2(1.45, 2.20)],
		[Vector3(-2.10, 2.95, -hd + 0.022), Vector3(PI * 0.5, 0.0, 0.0), Vector2(1.30, 1.95)],
		[Vector3(1.85, 2.35, -hd + 0.022), Vector3(PI * 0.5, 0.0, 0.0), Vector2(1.55, 2.10)],
		[Vector3(2.45, 3.35, -hd + 0.022), Vector3(PI * 0.5, 0.0, 0.0), Vector2(1.25, 1.85)],
		[Vector3(-hw + 0.022, 2.75, -3.45), Vector3(PI * 0.5, PI * 0.5, 0.0), Vector2(1.85, 2.10)],
		[Vector3(-hw + 0.022, 2.65, -0.45), Vector3(PI * 0.5, PI * 0.5, 0.0), Vector2(1.55, 1.95)],
	]
	for wd in wall_drips:
		var pm := PlaneMesh.new()
		pm.size = wd[2] as Vector2
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.position = wd[0] as Vector3
		mi.rotation = wd[1] as Vector3
		mi.material_override = drip_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"is_ao_decal", true)
		decal_root.add_child(mi)

	# Macchie opache di fango/polvere sugli angoli del tappeto (y = 0.027, mai sul centro o sotto Nyx)
	var grime_tex := _make_rug_grime_texture()
	var grime_mat := StandardMaterial3D.new()
	grime_mat.albedo_texture = grime_tex
	grime_mat.albedo_color = Color(0.24, 0.28, 0.30, 0.52)
	grime_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grime_mat.roughness = 1.0
	grime_mat.metallic = 0.0
	grime_mat.metallic_specular = 0.0
	grime_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grime_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var rug_stains := [
		[Vector3(-1.85, 0.027, -0.65), Vector2(1.45, 1.05), 0.22],
		[Vector3(-2.05, 0.027, 2.85), Vector2(1.65, 1.15), -0.35],
		[Vector3(2.35, 0.027, -0.45), Vector2(1.35, 0.95), 0.48],
		[Vector3(2.15, 0.027, 2.55), Vector2(1.25, 0.92), -0.18],
	]
	for rs in rug_stains:
		var pm := PlaneMesh.new()
		pm.size = rs[1] as Vector2
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.position = rs[0] as Vector3
		mi.rotation.y = float(rs[2])
		mi.material_override = grime_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"is_ao_decal", true)
		decal_root.add_child(mi)


func _make_moisture_drip_texture() -> ImageTexture:
	var w: int = 96
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1)
		for x in range(w):
			var u: float = float(x) / float(w - 1)
			var edge_x: float = smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.82, 1.0, u))
			var streaks: float = 0.50 + 0.30 * sin(u * 29.0 + 0.7) + 0.20 * cos(u * 53.0 - 1.1)
			var drip_len: float = 0.32 + 0.58 * clampf(streaks, 0.0, 1.0)
			var vert_mask: float = (1.0 - smoothstep(drip_len * 0.55, drip_len, v)) * smoothstep(0.0, 0.08, v)
			var stain: float = clampf(edge_x * vert_mask * (0.45 + 0.55 * streaks), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, stain))
	return ImageTexture.create_from_image(img)


func _make_rug_grime_texture() -> ImageTexture:
	var sz: int = 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var ny: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
			var ang: float = atan2(ny, nx)
			var r_lim: float = 0.74 + 0.16 * sin(ang * 3.0 + 1.2) + 0.10 * cos(ang * 5.0 - 0.5)
			var r: float = sqrt(nx * nx + ny * ny) / r_lim
			var m: float = (1.0 - smoothstep(0.35, 1.0, r)) * (0.65 + 0.35 * sin(nx * 9.0) * cos(ny * 8.0))
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(m, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------------------
# 8. STRATO 4: NEBBIA AZZURRA E LAMA DI LUCE DALLA FESSURA DELLA PORTA SOCCHIUSA
# ------------------------------------------------------------------------------
func _build_ajar_door_mist_and_light() -> void:
	_door_mist_group = Node3D.new()
	_door_mist_group.name = "AjarDoorMist2056"
	add_child(_door_mist_group)

	# 1) Fessura verticale luminosa freddo-azzurra dentro la porta socchiusa (x = -0.14..0.06, z = -5.06)
	var slit_tex := _make_door_slit_texture()
	var slit_mat := StandardMaterial3D.new()
	slit_mat.albedo_texture = slit_tex
	slit_mat.albedo_color = Color(0.68, 0.88, 1.0, 0.88)
	slit_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slit_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	slit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slit_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	slit_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var slit_mesh := QuadMesh.new()
	slit_mesh.size = Vector2(0.46, 2.72)
	var slit_mi := MeshInstance3D.new()
	slit_mi.mesh = slit_mesh
	slit_mi.position = Vector3(-0.08, 1.38, -5.09)
	slit_mi.material_override = slit_mat
	slit_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door_mist_group.add_child(slit_mi)

	# 2) Velo morbido di nebbia azzurra che filtra a mezz'altezza dalla fessura della porta
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	mist_mat.albedo_color = Color(0.56, 0.80, 0.96, 0.34)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var mist_q := QuadMesh.new()
	mist_q.size = Vector2(0.95, 1.65)
	var mist_mi := MeshInstance3D.new()
	mist_mi.mesh = mist_q
	mist_mi.position = Vector3(-0.02, 0.86, -4.72)
	mist_mi.rotation = Vector3(-0.14, 0.16, 0.0)
	mist_mi.material_override = mist_mat
	mist_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door_mist_group.add_child(mist_mi)

	# 3) Lama di luce lunare diagonale sul pavimento davanti alla fessura della porta (si allunga verso il tappeto come nel target)
	var spill_tex := _make_door_floor_beam_texture()
	var spill_mat := StandardMaterial3D.new()
	spill_mat.albedo_texture = spill_tex
	spill_mat.albedo_color = Color(0.64, 0.84, 1.0, 0.64)
	spill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var spill_mesh := PlaneMesh.new()
	spill_mesh.size = Vector2(1.15, 3.65)
	var spill_mi := MeshInstance3D.new()
	spill_mi.mesh = spill_mesh
	spill_mi.position = Vector3(0.38, 0.016, -3.28)
	spill_mi.rotation.y = 0.28
	spill_mi.material_override = spill_mat
	spill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spill_mi.set_meta(&"is_ao_decal", true)
	_door_mist_group.add_child(spill_mi)

	# 4) Luce fredda localizzata dietro la fessura che accarezza stipite e soglia
	_door_mist_light = OmniLight3D.new()
	_door_mist_light.name = "AjarDoorMistLight"
	_door_mist_light.position = Vector3(-0.04, 1.05, -4.55)
	_door_mist_light.light_color = Color(0.58, 0.82, 1.0)
	_door_mist_light.light_energy = 0.72
	_door_mist_light.light_specular = 0.0
	_door_mist_light.omni_range = 3.2
	_door_mist_light.omni_attenuation = 1.7
	_door_mist_light.shadow_enabled = false
	_door_mist_group.add_child(_door_mist_light)


func _make_door_slit_texture() -> ImageTexture:
	var w: int = 64
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1)
		var vert: float = smoothstep(0.0, 0.14, v) * (1.0 - smoothstep(0.90, 1.0, v)) * (0.48 + 0.52 * smoothstep(0.0, 0.85, v))
		for x in range(w):
			var u: float = float(x) / float(w - 1)
			var dx: float = absf(u - 0.5) * 2.0
			var core: float = 1.0 - smoothstep(0.12, 0.92, dx)
			var a: float = clampf(core * vert, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_door_floor_beam_texture() -> ImageTexture:
	var w: int = 64
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v: float = float(y) / float(h - 1) # 0 = vicino porta, 1 = interno stanza
		var along: float = smoothstep(0.0, 0.08, v) * pow(maxf(0.0, 1.0 - v), 1.35)
		var half_w: float = lerpf(0.20, 0.46, v)
		for x in range(w):
			var u: float = float(x) / float(w - 1)
			var dx: float = absf(u - 0.5)
			var across: float = 1.0 - smoothstep(half_w * 0.45, half_w, dx)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(along * across, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
