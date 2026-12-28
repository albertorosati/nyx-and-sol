class_name PostApocKit
extends RefCounted

## Kit modulare per il 2056 Post-Apocalittico ("Natura che riconquista le rovine")
## e micro-dettagli vivi di Environmental Storytelling 1956 <-> 2056.
## 100% compatibile Godot 4.3 Desktop (forward_plus) + Android GLES3 (gl_compatibility).


static func add_rubble_pile(
	parent: Node3D,
	pos: Vector3,
	scale_v: float = 1.0,
	include_bricks: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_v
	parent.add_child(root)

	var plaster_a := MeshKit.mat(Color(0.22, 0.23, 0.26), 0.96)
	var plaster_b := MeshKit.mat(Color(0.16, 0.18, 0.22), 0.96)
	var brick_m := MeshKit.mat(Color(0.24, 0.15, 0.14), 0.95)
	var dust_m := MeshKit.mat(Color(0.13, 0.15, 0.19), 0.98)

	# Base irregolare di calcinacci schiacciati (poligono spigoloso, mai ovale)
	MeshKit.box(root, Vector3(0.54, 0.032, 0.38), Vector3(0.0, 0.016, 0.0), dust_m, Vector3(0.02, 0.28, -0.03), false)
	MeshKit.box(root, Vector3(0.38, 0.044, 0.32), Vector3(0.14, 0.022, 0.08), plaster_b, Vector3(-0.04, -0.52, 0.05), false)

	var chunks := [
		[Vector3(-0.14, 0.052, -0.05), Vector3(0.16, 0.085, 0.11), Vector3(0.22, 0.45, -0.18), true],
		[Vector3(0.08, 0.062, -0.08), Vector3(0.14, 0.095, 0.13), Vector3(-0.18, -0.62, 0.24), false],
		[Vector3(0.20, 0.044, 0.09), Vector3(0.15, 0.065, 0.10), Vector3(0.12, 1.10, -0.28), true],
		[Vector3(-0.22, 0.038, 0.11), Vector3(0.12, 0.060, 0.09), Vector3(-0.26, 0.85, 0.14), false],
		[Vector3(-0.02, 0.088, 0.02), Vector3(0.11, 0.070, 0.10), Vector3(0.34, -0.35, 0.22), true],
		[Vector3(0.06, 0.032, 0.18), Vector3(0.09, 0.048, 0.08), Vector3(-0.15, 0.55, -0.12), false],
	]
	for idx in range(chunks.size()):
		var cfg: Array = chunks[idx]
		var use_brick := include_bricks and bool(cfg[3])
		var m: Material = brick_m if use_brick else (plaster_a if idx % 2 == 0 else plaster_b)
		MeshKit.box(root, cfg[1] as Vector3, cfg[0] as Vector3, m, cfg[2] as Vector3, false)
	return root


static func add_wall_crack_patch(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	width: float = 1.15,
	height: float = 0.92
) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	# Intonaco scrostato con placche poligonali spigolose + crepe scure ramificate (ZERO ovali)
	var exposed_brick := MeshKit.mat(Color(0.22, 0.14, 0.13), 0.96)
	var raw_mortar := MeshKit.mat(Color(0.18, 0.19, 0.23), 0.96)
	var crack_dark := MeshKit.mat(Color(0.05, 0.06, 0.09), 0.98)

	MeshKit.box(root, Vector3(width * 0.52, height * 0.34, 0.014), Vector3(-width * 0.10, 0.04, 0.008), raw_mortar, Vector3(0.0, 0.0, 0.16), false)
	MeshKit.box(root, Vector3(width * 0.36, height * 0.28, 0.016), Vector3(width * 0.14, -height * 0.10, 0.010), exposed_brick, Vector3(0.0, 0.0, -0.22), false)
	MeshKit.box(root, Vector3(width * 0.22, height * 0.18, 0.016), Vector3(-width * 0.22, -height * 0.14, 0.010), exposed_brick, Vector3(0.0, 0.0, 0.32), false)

	# Crepe spigolose che si diramano dal bordo scrostato
	var crack_segs := [
		[Vector3(-width * 0.08, height * 0.05, 0.014), Vector3(0.022, height * 0.44, 0.012), 0.26],
		[Vector3(width * 0.06, height * 0.22, 0.014), Vector3(0.016, height * 0.28, 0.012), -0.48],
		[Vector3(-width * 0.18, -height * 0.18, 0.014), Vector3(0.018, height * 0.32, 0.012), -0.34],
		[Vector3(width * 0.20, -height * 0.04, 0.014), Vector3(0.015, height * 0.30, 0.012), 0.62],
	]
	for seg in crack_segs:
		MeshKit.box(root, seg[1] as Vector3, seg[0] as Vector3, crack_dark, Vector3(0.0, 0.0, float(seg[2])), false)
	return root


static func add_creeping_root(
	parent: Node3D,
	points: Array,
	r_start: float = 0.048,
	r_end: float = 0.015
) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	# Legno umido scuro + muschio petrolio-salvia aderente al battiscopa e al pavimento
	var bark := MeshKit.mat(Color(0.14, 0.13, 0.11), 0.95)
	var moss := MeshKit.mat(Color(0.085, 0.148, 0.130), 0.95)
	var seg_count := points.size() - 1
	if seg_count <= 0:
		return root
	# Suddivide ogni segmento in 2 sotto-segmenti morbidamente incurvati rasoterra
	var dense_pts: Array[Vector3] = []
	for i in range(seg_count):
		var a: Vector3 = points[i] as Vector3
		var b: Vector3 = points[i + 1] as Vector3
		dense_pts.append(a)
		var mid := (a + b) * 0.5
		var seg_d := b - a
		var perp := Vector3(-seg_d.z, 0.0, seg_d.x)
		if perp.length_squared() > 0.0001:
			perp = perp.normalized()
		var bend := (0.09 if i % 2 == 0 else -0.08) * minf(1.0, seg_d.length() * 0.6)
		mid += perp * bend
		if mid.y < 0.12:
			mid.y = clampf(mid.y, 0.018, 0.046)
		dense_pts.append(mid)
	dense_pts.append(points[seg_count] as Vector3)

	var total_segs := dense_pts.size() - 1
	for i in range(total_segs):
		var a: Vector3 = dense_pts[i]
		var b: Vector3 = dense_pts[i + 1]
		var d := b - a
		var length := d.length()
		if length < 0.01:
			continue
		var t0 := float(i) / float(total_segs)
		var t1 := float(i + 1) / float(total_segs)
		var rad0 := lerpf(r_start, r_end, t0)
		var rad1 := lerpf(r_start, r_end, t1)
		var mesh := CylinderMesh.new()
		mesh.top_radius = rad1
		mesh.bottom_radius = rad0
		mesh.height = length * 1.05
		mesh.radial_segments = 7
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = bark
		mi.position = (a + b) * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir := d.normalized()
		var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
		var x_axis := up_ref.cross(dir).normalized()
		var z_axis := dir.cross(x_axis).normalized()
		mi.basis = Basis(x_axis, dir, z_axis)
		root.add_child(mi)
		# Nodi di muschio rasoterra e radichette laterali corte aderenti al pavimento
		if i % 2 == 0:
			var mp := (a + b) * 0.5
			MeshKit.box(root, Vector3(rad0 * 2.2, rad0 * 0.58, rad0 * 1.8), mp + Vector3(0.0, rad0 * 0.42, 0.0), moss, Vector3(0.08, float(i) * 0.95, -0.10), false)
		if (i == 2 or i == 4) and a.y < 0.14:
			var side_sign := -1.0 if i == 2 else 1.0
			var side_vec := Vector3(-dir.z * side_sign + dir.x * 0.45, 0.0, dir.x * side_sign + dir.z * 0.45).normalized()
			var br_len := 0.28 + float(i % 2) * 0.10
			var br_mid := (a + b) * 0.5 + side_vec * (br_len * 0.44)
			br_mid.y = 0.020
			var br_mesh := CylinderMesh.new()
			br_mesh.top_radius = rad1 * 0.28
			br_mesh.bottom_radius = rad0 * 0.56
			br_mesh.height = br_len
			br_mesh.radial_segments = 6
			var br_mi := MeshInstance3D.new()
			br_mi.mesh = br_mesh
			br_mi.material_override = bark
			br_mi.position = br_mid
			br_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bx := Vector3.UP.cross(side_vec).normalized()
			var bz := side_vec.cross(bx).normalized()
			br_mi.basis = Basis(bx, side_vec, bz)
			root.add_child(br_mi)
	return root


static func add_fern_cluster(parent: Node3D, pos: Vector3, scale_v: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_v
	parent.add_child(root)

	# Palette vegetazione 2056: verde muschio/petrolio/salvia desaturato (zero verde acceso neon)
	var fern_a := MeshKit.mat(Color(0.085, 0.155, 0.135), 0.92)
	var fern_b := MeshKit.mat(Color(0.105, 0.185, 0.160), 0.93)
	var moss_base := MeshKit.mat(Color(0.070, 0.130, 0.118), 0.97)

	# Letto irregolare di muschio nella fessura del pavimento/battiscopa
	MeshKit.box(root, Vector3(0.28, 0.022, 0.20), Vector3(-0.02, 0.011, 0.02), moss_base, Vector3(0.0, 0.42, 0.0), false)
	MeshKit.box(root, Vector3(0.17, 0.026, 0.15), Vector3(0.09, 0.013, -0.06), fern_a, Vector3(0.0, -0.58, 0.0), false)

	# 7 fronde asimmetriche e irregolari (niente stella simmetrica a 6 punte)
	var seed_ang := fmod(absf(pos.x * 1.9 + pos.z * 2.7), TAU)
	var frond_specs := [
		[0.10, 0.48, 0.34, 0.078, Vector3(0.02, 0.0, 0.01)],
		[1.12, 0.66, 0.26, 0.068, Vector3(-0.03, 0.0, 0.02)],
		[2.04, 0.42, 0.37, 0.082, Vector3(0.01, 0.0, -0.02)],
		[3.18, 0.74, 0.22, 0.060, Vector3(-0.02, 0.0, -0.03)],
		[4.12, 0.56, 0.31, 0.072, Vector3(0.04, 0.0, 0.02)],
		[5.28, 0.68, 0.24, 0.064, Vector3(-0.01, 0.0, 0.04)],
		[0.62, 0.34, 0.20, 0.054, Vector3(0.00, 0.0, 0.00)],
	]
	for fi in range(frond_specs.size()):
		var spec: Array = frond_specs[fi]
		var yaw := seed_ang + float(spec[0])
		var lean := float(spec[1])
		var flen := float(spec[2])
		var fw := float(spec[3])
		var foff := spec[4] as Vector3
		var fmat: Material = fern_a if fi % 2 == 0 else fern_b
		var frond := Node3D.new()
		frond.position = foff
		frond.rotation = Vector3(0.0, yaw, 0.0)
		root.add_child(frond)
		MeshKit.box(frond, Vector3(fw, 0.010, flen), Vector3(0.0, flen * 0.34, flen * 0.40), fmat, Vector3(-lean, 0.0, 0.0), false)
		MeshKit.box(frond, Vector3(fw * 0.66, 0.008, flen * 0.60), Vector3(0.0, flen * 0.42, flen * 0.84), fmat, Vector3(-lean * 0.18, 0.0, 0.0), false)
	return root


static func add_hanging_vines(parent: Node3D, pos: Vector3, span_x: float = 2.4, drop_len: float = 1.15) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var stem_m := MeshKit.mat(Color(0.12, 0.14, 0.13), 0.95)
	var leaf_m := MeshKit.mat(Color(0.085, 0.150, 0.135), 0.93)
	for vi in range(4):
		var fx := lerpf(-span_x * 0.46, span_x * 0.46, float(vi) / 3.0)
		var fz := sin(float(vi) * 1.9) * 0.14
		var len_v := drop_len * (0.72 + float((vi * 2) % 3) * 0.18)
		MeshKit.cyl(root, 0.010, 0.016, len_v, Vector3(fx, -len_v * 0.5, fz), stem_m, Vector3(0.04, 0.0, sin(float(vi)) * 0.07), 5)
		for li in range(4):
			var ly := -0.16 - float(li) * (len_v * 0.22)
			var side := -1.0 if li % 2 == 0 else 1.0
			MeshKit.box(root, Vector3(0.11, 0.075, 0.014), Vector3(fx + side * 0.055, ly, fz + 0.02), leaf_m, Vector3(0.15, side * 0.3, side * 0.42), false)
	return root


static func add_mushroom_cluster(parent: Node3D, pos: Vector3, scale_v: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_v
	parent.add_child(root)

	# Funghi bioluminescenti discreti (RGB <= 1.0) con gambi curvi a 2 segmenti, cappelli a cupola e lamelle luminose
	var stem_m := MeshKit.mat(Color(0.46, 0.60, 0.58), 0.86, 0.0, null, Color(0.18, 0.46, 0.44), 0.22)
	var cap_m := MeshKit.mat(Color(0.28, 0.72, 0.66), 0.62, 0.0, null, Color(0.26, 0.76, 0.68), 0.85)
	var gill_m := MeshKit.mat(Color(0.56, 0.90, 0.82), 0.52, 0.0, null, Color(0.38, 0.94, 0.82), 0.92)
	var moss_m := MeshKit.mat(Color(0.080, 0.145, 0.130), 0.97)
	MeshKit.box(root, Vector3(0.28, 0.020, 0.24), Vector3(0.0, 0.010, 0.0), moss_m, Vector3(0.0, 0.4, 0.0), false)

	var specs := [
		[Vector3(0.0, 0.0, 0.0), 0.145, 0.072, Vector3(0.06, 0.0, -0.04)],
		[Vector3(-0.09, 0.0, 0.05), 0.105, 0.054, Vector3(-0.10, 0.0, 0.12)],
		[Vector3(0.08, 0.0, 0.06), 0.115, 0.058, Vector3(0.08, 0.0, -0.14)],
		[Vector3(-0.04, 0.0, -0.08), 0.078, 0.042, Vector3(-0.14, 0.0, -0.06)],
		[Vector3(0.11, 0.0, -0.04), 0.068, 0.038, Vector3(0.12, 0.0, 0.08)],
	]
	for sp in specs:
		var p: Vector3 = sp[0] as Vector3
		var h: float = float(sp[1])
		var cap_r: float = float(sp[2])
		var tilt: Vector3 = sp[3] as Vector3
		var mroot := Node3D.new()
		mroot.position = p
		mroot.rotation = tilt
		root.add_child(mroot)
		# Gambo leggermente incurvato a 2 segmenti rastremati
		MeshKit.cyl(mroot, cap_r * 0.25, cap_r * 0.36, h * 0.56, Vector3(0.0, h * 0.28, 0.0), stem_m, Vector3(0.08, 0.0, -0.06), 8, false)
		MeshKit.cyl(mroot, cap_r * 0.18, cap_r * 0.25, h * 0.50, Vector3(-0.004, h * 0.74, 0.006), stem_m, Vector3(-0.06, 0.0, 0.05), 8, false)
		# Lamelle bioluminescenti sotto il cappello + cupola organica smussata
		MeshKit.cyl(mroot, cap_r * 0.90, cap_r * 0.86, cap_r * 0.12, Vector3(-0.006, h - cap_r * 0.02, 0.008), gill_m, Vector3.ZERO, 12, false)
		MeshKit.sphere(mroot, cap_r, Vector3(-0.006, h + cap_r * 0.16, 0.008), cap_m, Vector3(1.06, 0.56, 1.06), false)

	# Micro-alone bioluminescente morbido (blend_mix, RGB <= 1.0, alpha 0.22)
	SceneryKit.add_lamp_halo(root, Vector3(0.0, 0.15, 0.0), Color(0.27, 0.94, 0.77), 0.58, 0.22)

	# Accento bioluminescente smeraldo (#45f0c4, raggio 2.8, energia 0.75) per contrasto magico contro il blu notte
	var bio_light := OmniLight3D.new()
	bio_light.position = Vector3(0.0, 0.24, 0.0)
	bio_light.light_color = Color(0.27, 0.94, 0.77)
	bio_light.light_energy = 0.75
	bio_light.light_specular = 0.28
	bio_light.omni_range = 2.8
	bio_light.omni_attenuation = 1.75
	bio_light.shadow_enabled = false
	root.add_child(bio_light)
	return root


static func add_rain_puddle(
	parent: Node3D,
	pos: Vector3,
	radius_x: float = 0.92,
	radius_z: float = 0.72,
	reflect_dir: Vector2 = Vector2(0.0, -1.0)
) -> Dictionary:
	# Pozzanghera vetrosa blu-notte trasparente (#101b2e) con bordo organico smoothstep,
	# riflesso finestra lunare e increspature concentriche animate (100% compatibile GLES3).
	var sh := load("res://shaders/rain_puddle.gdshader") as Shader
	var mat: Material
	if sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("water_deep", Color(0.063, 0.106, 0.180, 1.0))
		sm.set_shader_parameter("water_reflect", Color(0.52, 0.74, 0.96, 1.0))
		sm.set_shader_parameter("peak_alpha", 0.46)
		sm.set_shader_parameter("reflect_dir", reflect_dir.normalized() if reflect_dir.length_squared() > 0.001 else Vector2(0.0, -1.0))
		mat = sm
	else:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color(0.063, 0.106, 0.180, 0.42)
		fallback.roughness = 0.06
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat = fallback

	var mi := MeshKit.plane(
		parent,
		Vector2(radius_x * 2.35, radius_z * 2.35),
		Vector3(pos.x, 0.008, pos.z),
		mat
	)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return {
		"node": mi,
		"pos": Vector3(pos.x, 0.008, pos.z),
		"radius": (radius_x + radius_z) * 0.46,
	}


static func add_overturned_stool(parent: Node3D, pos: Vector3, rot_y: float = 0.45) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation = Vector3(0.0, rot_y, PI * 0.48)
	parent.add_child(root)
	var wood := MeshKit.mat(Color(0.23, 0.18, 0.15), 0.94)
	MeshKit.cyl(root, 0.20, 0.21, 0.045, Vector3(0.20, 0.0, 0.0), wood, Vector3.ZERO, 12)
	for lx in [-0.11, 0.11]:
		for lz in [-0.11, 0.11]:
			MeshKit.cyl(root, 0.020, 0.024, 0.38, Vector3(0.20 + lx, -0.20, lz), wood, Vector3(0.0, 0.0, 0.0), 6)
	return root


static func add_fallen_frame(parent: Node3D, pos: Vector3, rot_y: float, size: Vector2 = Vector2(0.68, 0.52)) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation = Vector3(0.26, rot_y, -0.22)
	parent.add_child(root)
	var frame_m := MeshKit.mat(Color(0.20, 0.16, 0.13), 0.92)
	var canvas_m := MeshKit.mat(Color(0.32, 0.34, 0.38), 0.95)
	MeshKit.box(root, Vector3(size.x, size.y, 0.04), Vector3(0.0, size.y * 0.5, 0.0), frame_m, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(size.x - 0.10, size.y - 0.10, 0.046), Vector3(0.0, size.y * 0.5, 0.004), canvas_m, Vector3.ZERO, false)
	return root


static func add_spores_and_ash(parent: Node3D, center: Vector3, extents: Vector3) -> Dictionary:
	# Spore bioluminescenti lente (ciano-verde morbido) + fiocchi di cenere nel 2056
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.24, 0.76, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.84),
		Color(1.0, 1.0, 1.0, 0.0),
	])

	var spore_mat := StandardMaterial3D.new()
	spore_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	spore_mat.albedo_color = Color(0.32, 0.90, 0.78, 0.74)
	spore_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spore_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spore_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spore_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	spore_mat.vertex_color_use_as_albedo = true

	var spores := CPUParticles3D.new()
	spores.position = center
	spores.amount = 18
	spores.lifetime = 6.4
	spores.preprocess = 2.4
	spores.speed_scale = 0.46
	spores.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spores.emission_box_extents = extents
	spores.direction = Vector3(0.05, 0.24, 0.04)
	spores.spread = 46.0
	spores.gravity = Vector3(0.0, 0.012, 0.0)
	spores.initial_velocity_min = 0.02
	spores.initial_velocity_max = 0.07
	spores.scale_amount_min = 0.78
	spores.scale_amount_max = 1.32
	spores.color_ramp = grad
	var sq := QuadMesh.new()
	sq.size = Vector2(0.058, 0.058)
	spores.mesh = sq
	spores.material_override = spore_mat
	spores.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spores.emitting = false
	spores.visible = false
	parent.add_child(spores)

	var ash_mat := StandardMaterial3D.new()
	ash_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	ash_mat.albedo_color = Color(0.62, 0.68, 0.78, 0.54)
	ash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ash_mat.vertex_color_use_as_albedo = true

	var ash := CPUParticles3D.new()
	ash.position = center + Vector3(0.0, 0.65, 0.0)
	ash.amount = 24
	ash.lifetime = 5.2
	ash.preprocess = 2.0
	ash.speed_scale = 0.66
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = extents
	ash.direction = Vector3(0.14, -0.35, 0.08)
	ash.spread = 36.0
	ash.gravity = Vector3(0.0, -0.024, 0.0)
	ash.initial_velocity_min = 0.03
	ash.initial_velocity_max = 0.08
	ash.scale_amount_min = 0.68
	ash.scale_amount_max = 1.25
	ash.color_ramp = grad
	var aq := QuadMesh.new()
	aq.size = Vector2(0.044, 0.044)
	ash.mesh = aq
	ash.material_override = ash_mat
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ash.emitting = false
	ash.visible = false
	parent.add_child(ash)

	return {"spores": spores, "ash": ash}


# --- ENVIRONMENTAL STORYTELLING 1956 <-> 2056 ---

static func add_firewood_and_poker(parent: Node3D, pos: Vector3, rot_y: float, ageable_list: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var bark := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.28, 0.17, 0.11), 0.94))
	var iron := MeshKit.mat(Color(0.16, 0.16, 0.18), 0.62, 0.65)
	var brass := MeshKit.mat(Color(0.76, 0.58, 0.24), 0.28, 0.85)

	# Catasta ordinata di ceppi di legna (5 tronchetti)
	for row_cfg in [
		Vector3(-0.14, 0.055, 0.0),
		Vector3(0.0, 0.055, 0.02),
		Vector3(0.14, 0.055, -0.01),
		Vector3(-0.07, 0.14, 0.0),
		Vector3(0.07, 0.14, 0.01),
	]:
		MeshKit.cyl(root, 0.052, 0.056, 0.44, row_cfg as Vector3, bark, Vector3(PI * 0.5, 0.05, 0.0), 8, false)
	# Supporto con attizzatoio in ferro e ottone
	MeshKit.cyl(root, 0.10, 0.11, 0.025, Vector3(0.34, 0.012, -0.04), iron, Vector3.ZERO, 10, false)
	MeshKit.cyl(root, 0.014, 0.014, 0.68, Vector3(0.34, 0.35, -0.04), iron, Vector3.ZERO, 8, false)
	MeshKit.sphere(root, 0.032, Vector3(0.34, 0.70, -0.04), brass, Vector3.ONE, false)
	MeshKit.cyl(root, 0.010, 0.010, 0.58, Vector3(0.29, 0.30, -0.02), iron, Vector3(0.0, 0.0, -0.06), 6, false)
	MeshKit.sphere(root, 0.022, Vector3(0.27, 0.60, -0.02), brass, Vector3.ONE, false)
	return root


static func add_ash_wood_2056(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var ash := MeshKit.mat(Color(0.24, 0.26, 0.30), 0.98)
	var char_wood := MeshKit.mat(Color(0.11, 0.11, 0.13), 0.98)
	var rust := MeshKit.mat(Color(0.32, 0.19, 0.14), 0.94, 0.35)
	MeshKit.box(root, Vector3(0.46, 0.028, 0.36), Vector3(0.0, 0.014, 0.0), ash, Vector3(0.0, 0.25, 0.0), false)
	MeshKit.cyl(root, 0.030, 0.036, 0.34, Vector3(-0.08, 0.032, 0.04), char_wood, Vector3(PI * 0.5, 0.42, 0.0), 7)
	MeshKit.cyl(root, 0.026, 0.032, 0.28, Vector3(0.10, 0.028, -0.04), char_wood, Vector3(PI * 0.5, -0.58, 0.0), 7)
	# Attizzatoio caduto a terra arrugginito
	MeshKit.cyl(root, 0.012, 0.012, 0.62, Vector3(0.28, 0.018, 0.10), rust, Vector3(0.0, 0.35, PI * 0.5), 6)
	return root


static func add_tea_set(parent: Node3D, pos: Vector3, rot_y: float, ageable_list: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var porcelain := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.84, 0.79, 0.70), 0.42))
	var gold_band := MeshKit.mat(Color(0.78, 0.62, 0.28), 0.28, 0.82)
	var tea_m := MeshKit.mat(Color(0.24, 0.12, 0.06), 0.28)
	# Teiera scolpita (corpo a bulbo, collare dorato, beccuccio ricurvo, manico ad arco)
	MeshKit.cyl(root, 0.058, 0.064, 0.014, Vector3(-0.08, 0.007, 0.0), porcelain, Vector3.ZERO, 12, false)
	MeshKit.sphere(root, 0.088, Vector3(-0.08, 0.078, 0.0), porcelain, Vector3(1.0, 0.82, 1.0), false)
	MeshKit.cyl(root, 0.044, 0.050, 0.032, Vector3(-0.08, 0.146, 0.0), porcelain, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.048, 0.048, 0.008, Vector3(-0.08, 0.148, 0.0), gold_band, Vector3.ZERO, 12, false)
	MeshKit.sphere(root, 0.019, Vector3(-0.08, 0.172, 0.0), gold_band, Vector3.ONE, false)
	# Beccuccio + manico ad arco a 2 segmenti
	MeshKit.cyl(root, 0.013, 0.022, 0.095, Vector3(0.012, 0.092, 0.0), porcelain, Vector3(0.0, 0.0, -0.82), 8, false)
	MeshKit.cyl(root, 0.010, 0.010, 0.072, Vector3(-0.172, 0.108, 0.0), porcelain, Vector3(0.0, 0.0, 0.62), 6, false)
	MeshKit.cyl(root, 0.010, 0.010, 0.068, Vector3(-0.172, 0.056, 0.0), porcelain, Vector3(0.0, 0.0, -0.68), 6, false)
	# Piattino bordato d'oro + tazzina con te' caldo + manico curvo
	MeshKit.cyl(root, 0.078, 0.054, 0.014, Vector3(0.14, 0.008, 0.05), porcelain, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.079, 0.077, 0.004, Vector3(0.14, 0.015, 0.05), gold_band, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.046, 0.034, 0.056, Vector3(0.14, 0.042, 0.05), porcelain, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.047, 0.047, 0.005, Vector3(0.14, 0.068, 0.05), gold_band, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.040, 0.040, 0.004, Vector3(0.14, 0.062, 0.05), tea_m, Vector3.ZERO, 10, false)
	MeshKit.cyl(root, 0.007, 0.007, 0.036, Vector3(0.192, 0.044, 0.05), porcelain, Vector3(0.0, 0.0, -0.25), 6, false)
	return root


static func add_broken_pot_2056(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var terra := MeshKit.mat(Color(0.42, 0.23, 0.16), 0.94)
	var soil := MeshKit.mat(Color(0.15, 0.13, 0.12), 0.98)
	var dry_stem := MeshKit.mat(Color(0.24, 0.21, 0.17), 0.96)
	MeshKit.box(root, Vector3(0.44, 0.024, 0.34), Vector3(0.06, 0.012, 0.04), soil, Vector3(0.0, 0.32, 0.0), false)
	MeshKit.cyl(root, 0.10, 0.13, 0.20, Vector3(-0.08, 0.085, -0.02), terra, Vector3(0.0, 0.2, PI * 0.44), 10, false)
	MeshKit.box(root, Vector3(0.12, 0.028, 0.10), Vector3(0.14, 0.022, 0.10), terra, Vector3(0.25, 0.5, -0.2), false)
	MeshKit.box(root, Vector3(0.10, 0.024, 0.09), Vector3(0.22, 0.018, -0.06), terra, Vector3(-0.2, -0.6, 0.18), false)
	MeshKit.cyl(root, 0.010, 0.014, 0.28, Vector3(0.08, 0.04, 0.02), dry_stem, Vector3(0.2, 0.4, 1.35), 5, false)
	return root


static func add_scattered_pages_2056(parent: Node3D, pos: Vector3, count: int = 5) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	# Carta invecchiata calibrata per la luce lunare del 2056 (mai bianco piatto/abbagliante)
	var page_a := MeshKit.mat(Color(0.35, 0.37, 0.42), 0.96)
	var page_b := MeshKit.mat(Color(0.28, 0.31, 0.37), 0.97)
	var cover_m := MeshKit.mat(Color(0.20, 0.16, 0.16), 0.94)
	# Libro aperto rovesciato + fogli ingialliti e impolverati sparsi intorno
	MeshKit.box(root, Vector3(0.28, 0.022, 0.20), Vector3(0.0, 0.012, 0.0), cover_m, Vector3(0.0, 0.38, 0.0), false)
	MeshKit.box(root, Vector3(0.25, 0.012, 0.18), Vector3(0.0, 0.024, 0.0), page_a, Vector3(0.0, 0.38, 0.06), false)
	for i in range(count):
		var ang := float(i) * 1.32 + 0.4
		var rad := 0.20 + float(i % 3) * 0.14
		var pm: Material = page_a if i % 2 == 0 else page_b
		MeshKit.box(
			root,
			Vector3(0.18 + float(i % 2) * 0.04, 0.006, 0.14),
			Vector3(cos(ang) * rad, 0.009 + float(i) * 0.002, sin(ang) * rad),
			pm,
			Vector3(0.04 * sin(ang), ang * 0.8, 0.05 * cos(ang)),
			false
		)
	return root


static func add_book_stack(parent: Node3D, pos: Vector3, rot_y: float, ageable_list: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var cols: Array[Color] = [
		Color(0.38, 0.18, 0.15),
		Color(0.22, 0.30, 0.24),
		Color(0.52, 0.42, 0.26),
		Color(0.26, 0.24, 0.34),
	]
	var pages_m := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.84, 0.78, 0.66), 0.90))
	var gold_m := MeshKit.mat(Color(0.76, 0.58, 0.26), 0.30, 0.80)
	var cur_y := 0.0
	var heights := [0.056, 0.046, 0.052, 0.042]
	for i in range(4):
		var bh: float = float(heights[i])
		var bw: float = 0.33 - float(i) * 0.024
		var bd: float = 0.25 - float(i) * 0.015
		var book := Node3D.new()
		book.position = Vector3(sin(float(i)) * 0.022, cur_y + bh * 0.5, cos(float(i)) * 0.018)
		book.rotation = Vector3(0.0, float(i) * 0.20 - 0.24, 0.0)
		root.add_child(book)
		var bm := MeshKit.register_ageable(ageable_list, MeshKit.mat(cols[i], 0.88))
		# Copertine superiore/inferiore + dorso + blocco pagine incassato + filetti dorati
		MeshKit.box(book, Vector3(bw, 0.008, bd), Vector3(0.0, bh * 0.5 - 0.004, 0.0), bm, Vector3.ZERO, false)
		MeshKit.box(book, Vector3(bw, 0.008, bd), Vector3(0.0, -bh * 0.5 + 0.004, 0.0), bm, Vector3.ZERO, false)
		MeshKit.box(book, Vector3(0.018, bh, bd), Vector3(-bw * 0.5 + 0.009, 0.0, 0.0), bm, Vector3.ZERO, false)
		MeshKit.box(book, Vector3(bw - 0.026, bh - 0.016, bd - 0.020), Vector3(0.007, 0.0, 0.0), pages_m, Vector3.ZERO, false)
		MeshKit.box(book, Vector3(0.022, 0.006, bd * 0.72), Vector3(-bw * 0.5 + 0.008, bh * 0.22, 0.0), gold_m, Vector3.ZERO, false)
		MeshKit.box(book, Vector3(0.022, 0.006, bd * 0.72), Vector3(-bw * 0.5 + 0.008, -bh * 0.22, 0.0), gold_m, Vector3.ZERO, false)
		cur_y += bh + 0.002
	return root


static func add_candlestick(parent: Node3D, pos: Vector3, ageable_list: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var brass := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.76, 0.58, 0.24), 0.28, 0.85))
	var wax := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.86, 0.82, 0.72), 0.86))
	var flame := MeshKit.mat(Color(0.95, 0.78, 0.36), 0.20, 0.0, null, Color(0.95, 0.72, 0.30), 0.72)
	MeshKit.cyl(root, 0.055, 0.068, 0.022, Vector3(0.0, 0.011, 0.0), brass, Vector3.ZERO, 10)
	MeshKit.cyl(root, 0.016, 0.020, 0.14, Vector3(0.0, 0.085, 0.0), brass, Vector3.ZERO, 8)
	MeshKit.cyl(root, 0.018, 0.018, 0.12, Vector3(0.0, 0.20, 0.0), wax, Vector3.ZERO, 8)
	MeshKit.sphere(root, 0.016, Vector3(0.0, 0.275, 0.0), flame, Vector3(0.7, 1.4, 0.7))
	return root


static func add_door_mat(parent: Node3D, pos: Vector3, rot_y: float, size: Vector2, color: Color, ageable_list: Array[Dictionary]) -> MeshInstance3D:
	var mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color.WHITE, 0.96, 0.0, ProcTextures.fabric_weave(color)))
	return MeshKit.box(parent, Vector3(size.x, 0.016, size.y), Vector3(pos.x, 0.008, pos.z), mat, Vector3(0.0, rot_y, 0.0), false)


static func add_folded_throw(parent: Node3D, pos: Vector3, rot_y: float, color: Color, ageable_list: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var cloth := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color.WHITE, 0.95, 0.0, ProcTextures.fabric_weave(color)))
	MeshKit.box(root, Vector3(0.42, 0.065, 0.32), Vector3(0.0, 0.032, 0.0), cloth, Vector3(0.04, 0.06, -0.03), false)
	MeshKit.box(root, Vector3(0.38, 0.055, 0.28), Vector3(0.02, 0.085, -0.01), cloth, Vector3(-0.03, -0.08, 0.04), false)
	return root
