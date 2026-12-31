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

	# Crepe capillari sottili pittoriche (#121b28, alpha <= 0.44) + lieve alone umido di fondo (ZERO blocchi neri)
	var variant: int = absi(int(round(pos.x * 13.0 + pos.z * 7.0))) % 3
	var stain_mat := StandardMaterial3D.new()
	stain_mat.albedo_texture = ProcTextures.damp_stain_decal()
	stain_mat.albedo_color = Color(0.88, 0.92, 0.96, 0.52)
	stain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain_mat.roughness = 0.96
	stain_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var smi := MeshKit.plane(root, Vector2(width * 0.92, height * 0.88), Vector3(0.0, 0.0, 0.008), stain_mat, Vector3(PI * 0.5, 0.0, 0.0))
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_texture = ProcTextures.wall_crack_decal(variant)
	crack_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.96)
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.roughness = 0.94
	crack_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var cmi := MeshKit.plane(root, Vector2(width, height), Vector3(0.0, 0.0, 0.012), crack_mat, Vector3(PI * 0.5, 0.0, 0.0))
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func add_damp_stain_2056(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	size: Vector2,
	alpha: float = 0.72
) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ProcTextures.damp_stain_decal()
	mat.albedo_color = Color(0.92, 0.96, 0.98, clampf(alpha, 0.18, 0.85))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.95
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshKit.plane(parent, size, pos, mat, Vector3(PI * 0.5, rot_y, 0.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func add_peeling_wallpaper_strip_2056(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	width: float = 0.14,
	height: float = 0.50,
	curl_side: float = 1.0,
	tint: Color = Color(0.24, 0.33, 0.44)
) -> MeshInstance3D:
	# Lembo sottile di carta da parati scollata che si arriccia dolcemente dalla parete
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 6
	var hw: float = width * 0.5
	var verts_l: Array[Vector3] = []
	var verts_r: Array[Vector3] = []
	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		# Parte superiore ancorata al muro (z=0.01), parte inferiore si arriccia in fuori (+z)
		var peel: float = pow(t, 2.25)
		var z_off: float = 0.010 + peel * 0.085
		var y_off: float = -t * height + peel * 0.032
		var x_drift: float = curl_side * peel * 0.042
		var taper: float = 1.0 - t * 0.24
		verts_l.append(Vector3(x_drift - hw * taper, y_off, z_off))
		verts_r.append(Vector3(x_drift + hw * taper, y_off, z_off + peel * 0.012 * curl_side))
	for i in range(segs):
		var p00: Vector3 = verts_l[i]
		var p10: Vector3 = verts_r[i]
		var p01: Vector3 = verts_l[i + 1]
		var p11: Vector3 = verts_r[i + 1]
		var v0: float = float(i) / float(segs)
		var v1: float = float(i + 1) / float(segs)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(p10)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p00)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p11)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(p01)
	st.generate_normals()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_creeping_root(
	parent: Node3D,
	points: Array,
	r_start: float = 0.048,
	r_end: float = 0.015
) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	if points.size() < 2:
		return root
	var typed_pts: Array[Vector3] = []
	for pt in points:
		typed_pts.append(pt as Vector3)
	var bark := BotanyKit.get_bark_material(true)
	BotanyKit.add_tapered_branch(root, typed_pts, r_start, r_end, bark, 7, 1.30, false)
	# Muschio vellutato all'attacco e lungo il percorso + un paio di radichette laterali organiche
	var p0 := typed_pts[0]
	BotanyKit.create_moss_patch(root, Vector3(p0.x, maxf(0.012, minf(p0.y, 0.04)), p0.z), Vector3.ZERO, Vector2(0.42, 0.36), true)
	if typed_pts.size() >= 3:
		var mid := typed_pts[typed_pts.size() / 2]
		var next_p := typed_pts[mini(typed_pts.size() - 1, typed_pts.size() / 2 + 1)]
		var seg := (next_p - mid)
		var perp := Vector3(-seg.z, 0.0, seg.x)
		if perp.length_squared() > 0.0001:
			perp = perp.normalized()
			var sub_pts: Array[Vector3] = [
				mid,
				mid + perp * 0.18 + seg * 0.12 + Vector3(0.0, -mid.y * 0.5 + 0.015, 0.0),
				mid + perp * 0.34 + seg * 0.22 + Vector3(0.0, -mid.y + 0.010, 0.0),
			]
			BotanyKit.add_tapered_branch(root, sub_pts, r_start * 0.45, r_end * 0.65, bark, 6, 1.0, false)
			BotanyKit.create_moss_patch(root, Vector3(mid.x, 0.014, mid.z), Vector3(0.0, 0.6, 0.0), Vector2(0.32, 0.28), true)
	return root


static func add_fern_cluster(parent: Node3D, pos: Vector3, scale_v: float = 1.0) -> Node3D:
	var seed_i := int(roundf(pos.x * 17.0 + pos.z * 29.0))
	return BotanyKit.create_fern_cluster(parent, pos, scale_v, seed_i)


static func add_hanging_vines(parent: Node3D, pos: Vector3, span_x: float = 2.4, drop_len: float = 1.15) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var base_seed := int(roundf(pos.x * 11.0 + pos.z * 19.0))
	for vi in range(4):
		var fx := lerpf(-span_x * 0.46, span_x * 0.46, float(vi) / 3.0)
		var fz := sin(float(vi) * 1.9) * 0.14
		var len_v := drop_len * (0.76 + float((vi * 2) % 3) * 0.16)
		var sway_x := sin(float(vi) * 2.1 + 0.5) * 0.08
		var pts: Array[Vector3] = [
			Vector3(fx, 0.0, fz),
			Vector3(fx + sway_x, -len_v * 0.36, fz + 0.04),
			Vector3(fx - sway_x * 0.7, -len_v * 0.72, fz + 0.02),
			Vector3(fx + sway_x * 0.4, -len_v, fz + 0.05),
		]
		BotanyKit.create_ivy_tendril(root, pts, 0.014, 0.005, 5, "future", base_seed + vi * 7)
	return root


static func add_mushroom_cluster(parent: Node3D, pos: Vector3, scale_v: float = 1.0) -> Node3D:
	return BotanyKit.create_mushroom_cluster(parent, pos, scale_v, true)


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
	spore_mat.albedo_color = Color(0.32, 0.86, 0.74, 0.24)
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
	spores.scale_amount_min = 0.72
	spores.scale_amount_max = 1.18
	spores.color_ramp = grad
	var sq := QuadMesh.new()
	sq.size = Vector2(0.026, 0.026)
	spores.mesh = sq
	spores.material_override = spore_mat
	spores.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spores.emitting = false
	spores.visible = false
	parent.add_child(spores)

	var ash_mat := StandardMaterial3D.new()
	ash_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	ash_mat.albedo_color = Color(0.54, 0.60, 0.70, 0.20)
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
	aq.size = Vector2(0.020, 0.020)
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
	var porcelain := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.64, 0.59, 0.53), 0.52))
	var gold_band := MeshKit.mat(Color(0.56, 0.44, 0.24), 0.36, 0.72)
	var tea_m := MeshKit.mat(Color(0.22, 0.11, 0.06), 0.30)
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
	var wax := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.88, 0.83, 0.72), 0.78))
	wax.backlight_enabled = true
	wax.backlight = Color(0.96, 0.62, 0.24)
	if MeshKit.is_desktop_forward_plus():
		wax.subsurf_scatter_enabled = true
		wax.subsurf_scatter_strength = 0.68
		wax.subsurf_scatter_skin_mode = false
	var wax_top := MeshKit.mat(Color(0.94, 0.82, 0.60), 0.62, 0.0, null, Color(0.92, 0.56, 0.18), 0.34)
	wax_top.backlight_enabled = true
	wax_top.backlight = Color(0.98, 0.66, 0.26)
	var wick_mat := MeshKit.mat(Color(0.06, 0.05, 0.05), 0.96)
	var flame := MeshKit.mat(Color(0.95, 0.78, 0.36), 0.20, 0.0, null, Color(0.95, 0.72, 0.30), 0.72)
	MeshKit.cyl(root, 0.055, 0.068, 0.022, Vector3(0.0, 0.011, 0.0), brass, Vector3.ZERO, 10)
	MeshKit.cyl(root, 0.016, 0.020, 0.14, Vector3(0.0, 0.085, 0.0), brass, Vector3.ZERO, 8)
	# Piccola pozza/piattino di cera sciolta asimmetrica sulla base del candelabro
	var saucer_drip := MeshKit.cyl(root, 0.036, 0.042, 0.008, Vector3(0.008, 0.025, 0.006), wax, Vector3.ZERO, 10, false)
	saucer_drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base_bead := MeshKit.sphere(root, 0.011, Vector3(0.030, 0.026, 0.018), wax, Vector3(1.2, 0.45, 0.9), false)
	base_bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.cyl(root, 0.018, 0.018, 0.092, Vector3(0.0, 0.186, 0.0), wax, Vector3.ZERO, 8)
	MeshKit.cyl(root, 0.0182, 0.0180, 0.030, Vector3(0.0, 0.246, 0.0), wax_top, Vector3.ZERO, 8, false)
	# 4 colature di cera 3D asimmetriche lungo il fusto
	var drips := [
		[0.2, 0.062, 0.214, 0.0046],
		[1.8, 0.040, 0.228, 0.0040],
		[3.3, 0.074, 0.205, 0.0048],
		[5.1, 0.028, 0.236, 0.0038],
	]
	for d_cfg in drips:
		var ang: float = float(d_cfg[0])
		var dl: float = float(d_cfg[1])
		var dy: float = float(d_cfg[2])
		var dr: float = float(d_cfg[3])
		var dx := cos(ang) * 0.0178
		var dz := sin(ang) * 0.0178
		var dm := MeshKit.cyl(root, dr * 0.85, dr, dl, Vector3(dx, dy, dz), wax, Vector3.ZERO, 6, false)
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tip := MeshKit.sphere(root, dr * 1.18, Vector3(dx, dy - dl * 0.5, dz), wax, Vector3(0.9, 1.35, 0.9), false)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stoppino annerito curvo
	var wick := MeshKit.cyl(root, 0.0018, 0.0022, 0.018, Vector3(0.002, 0.264, 0.0), wick_mat, Vector3(0.0, 0.0, -0.22), 6, false)
	wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fpivot := Node3D.new()
	fpivot.name = "FlamePivot"
	fpivot.position = Vector3(0.0, 0.266, 0.0)
	root.add_child(fpivot)
	var fmi := MeshKit.sphere(fpivot, 0.016, Vector3(0.0, 0.017, 0.0), flame, Vector3(0.7, 1.4, 0.7))
	fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func add_extinguished_candlestick_2056(parent: Node3D, pos: Vector3, stub_scale: float = 1.0) -> Node3D:
	# Candelabro spento, mozzato e impolverato per il 2056 (niente fiamma, cera colata fino al piattino)
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var tarnished_brass := MeshKit.mat(Color(0.24, 0.22, 0.20), 0.62, 0.48)
	var dusty_wax := MeshKit.mat(Color(0.28, 0.29, 0.32), 0.96)
	var wick_mat := MeshKit.mat(Color(0.05, 0.05, 0.06), 0.98)
	MeshKit.cyl(root, 0.055, 0.068, 0.022, Vector3(0.0, 0.011, 0.0), tarnished_brass, Vector3.ZERO, 10)
	MeshKit.cyl(root, 0.016, 0.020, 0.14, Vector3(0.0, 0.085, 0.0), tarnished_brass, Vector3.ZERO, 8)
	var puddle := MeshKit.cyl(root, 0.044, 0.048, 0.010, Vector3(0.006, 0.026, -0.004), dusty_wax, Vector3.ZERO, 10, false)
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stub_h: float = 0.044 * clampf(stub_scale, 0.65, 1.45)
	MeshKit.cyl(root, 0.019, 0.018, stub_h, Vector3(0.0, 0.155 + stub_h * 0.5, 0.0), dusty_wax, Vector3(0.04, 0.0, -0.05), 8, false)
	for ai in range(3):
		var ang := float(ai) * 2.15 + 0.4
		var dm := MeshKit.cyl(root, 0.0042, 0.0052, stub_h * 0.92, Vector3(cos(ang) * 0.017, 0.158 + stub_h * 0.35, sin(ang) * 0.017), dusty_wax, Vector3.ZERO, 6, false)
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wick := MeshKit.cyl(root, 0.0018, 0.0022, 0.016, Vector3(0.003, 0.160 + stub_h, 0.0), wick_mat, Vector3(0.16, 0.0, -0.34), 6, false)
	wick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func add_wall_outlet(parent: Node3D, pos: Vector3, wall_normal_yaw: float, ageable_list: Array[Dictionary]) -> Node3D:
	# Presa elettrica in bachelite anni '50 a filo battiscopa (zero collisioni, zero ombre)
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = wall_normal_yaw
	parent.add_child(root)
	var plate_mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.32, 0.25, 0.20), 0.64), Color(0.56, 0.65, 0.78), 0.12, Color(0.18, 0.20, 0.24))
	var hole_mat := MeshKit.mat(Color(0.05, 0.05, 0.06), 0.95)
	var plate := MeshKit.box(root, Vector3(0.095, 0.125, 0.016), Vector3(0.0, 0.0, 0.008), plate_mat, Vector3.ZERO, false)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for hx in [-0.016, 0.016]:
		var hmi := MeshKit.cyl(root, 0.006, 0.006, 0.010, Vector3(hx, 0.0, 0.015), hole_mat, Vector3(PI * 0.5, 0.0, 0.0), 6, false)
		hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func build_catenary_cable(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	sag: float = 0.08,
	radius: float = 0.0085,
	ageable_list: Array[Dictionary] = [],
	detached_end: bool = false
) -> MeshInstance3D:
	# Cordoncino elettrico in tessuto intrecciato anni '50 con curva catenaria morbida 3D (zero collisioni, cast_shadow = OFF)
	var segs: int = 16
	var sides: int = 6
	var pts: Array[Vector3] = []
	var actual_end: Vector3 = end_pos + (Vector3(0.04, -0.10, 0.05) if detached_end else Vector3.ZERO)
	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		var p: Vector3 = start_pos.lerp(actual_end, t)
		var drop: float = 4.0 * t * (1.0 - t) * sag
		p.y = maxf(0.011, p.y - drop)
		if detached_end and t > 0.80:
			var dt_u: float = (t - 0.80) / 0.20
			p.y = maxf(0.011, p.y - dt_u * 0.05)
		pts.append(p)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Array] = []
	for i in range(pts.size()):
		var prev_p: Vector3 = pts[maxi(0, i - 1)]
		var next_p: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var fwd := next_p - prev_p
		if fwd.length_squared() < 0.00001:
			fwd = Vector3(1.0, 0.0, 0.0)
		else:
			fwd = fwd.normalized()
		var up_ref := Vector3.UP if absf(fwd.y) < 0.92 else Vector3.RIGHT
		var side_v := fwd.cross(up_ref).normalized()
		var norm_v := side_v.cross(fwd).normalized()
		var ring: Array[Vector3] = []
		for si in range(sides):
			var ang: float = (float(si) / float(sides)) * TAU
			ring.append(pts[i] + (side_v * cos(ang) + norm_v * sin(ang)) * radius)
		rings.append(ring)

	for i in range(segs):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var v0 := float(i) * 0.8
		var v1 := float(i + 1) * 0.8
		for si in range(sides):
			var sj := (si + 1) % sides
			var u0 := float(si) / float(sides)
			var u1 := float(si + 1) / float(sides)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(r0[si] as Vector3)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(r0[sj] as Vector3)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(r1[sj] as Vector3)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(r0[si] as Vector3)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(r1[sj] as Vector3)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(r1[si] as Vector3)
	st.generate_normals()

	var cord_mat: StandardMaterial3D
	if detached_end:
		cord_mat = MeshKit.mat(Color(0.20, 0.21, 0.25), 0.96)
	else:
		cord_mat = MeshKit.mat(Color(0.18, 0.14, 0.11), 0.90)
		if not ageable_list.is_empty():
			cord_mat = MeshKit.register_ageable(ageable_list, cord_mat, Color(0.56, 0.65, 0.78), 0.04, Color(0.20, 0.22, 0.26))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cord_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_cobweb_3d(
	parent: Node3D,
	pos: Vector3,
	rot_euler: Vector3,
	size: float = 0.74,
	variant: int = 0
) -> Node3D:
	# Sottile ragnatela 3D curva ad altissima finezza radiale (alpha <= 0.28, cast_shadow = OFF)
	var root := Node3D.new()
	root.position = pos
	root.rotation = rot_euler
	parent.add_child(root)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: int = 4
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for iy in range(grid + 1):
		var v := float(iy) / float(grid)
		for ix in range(grid + 1):
			var u := float(ix) / float(grid)
			# Panno delicatamente concavo per gravita' al centro
			var bulge := sin(u * PI) * sin(v * PI) * size * 0.14
			verts.append(Vector3(u * size, -v * size, bulge))
			uvs.append(Vector2(u, v))
	var stride: int = grid + 1
	for iy in range(grid):
		for ix in range(grid):
			var i00 := iy * stride + ix
			var i10 := i00 + 1
			var i01 := i00 + stride
			var i11 := i01 + 1
			st.set_uv(uvs[i00])
			st.add_vertex(verts[i00])
			st.set_uv(uvs[i10])
			st.add_vertex(verts[i10])
			st.set_uv(uvs[i11])
			st.add_vertex(verts[i11])

			st.set_uv(uvs[i00])
			st.add_vertex(verts[i00])
			st.set_uv(uvs[i11])
			st.add_vertex(verts[i11])
			st.set_uv(uvs[i01])
			st.add_vertex(verts[i01])
	st.generate_normals()

	var web_mat := StandardMaterial3D.new()
	web_mat.albedo_texture = ProcTextures.cobweb_radial_tex(variant)
	web_mat.albedo_color = Color(0.84, 0.88, 0.94, 0.96)
	web_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	web_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	web_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = web_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


static func add_soot_decal(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	size: Vector2,
	alpha: float = 0.56
) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ProcTextures.soot_stain_decal()
	mat.albedo_color = Color(0.95, 0.92, 0.90, clampf(alpha, 0.14, 0.72))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.98
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshKit.plane(parent, size, pos, mat, Vector3(PI * 0.5, rot_y, 0.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func add_glass_shards_2056(
	parent: Node3D,
	origin: Vector3,
	count: int = 7,
	seed_val: int = 1
) -> Node3D:
	# Schegge scure lucide sotto finestre rotte (riflesso speculare sottilissimo, mai bianco acceso)
	var root := Node3D.new()
	root.position = origin
	parent.add_child(root)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.set_meta(&"glossy_category", "glass")
	glass_mat.albedo_color = Color(0.14, 0.20, 0.27, 0.76)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.09
	glass_mat.metallic = 0.06
	glass_mat.metallic_specular = 0.70
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(count):
		var h1 := float((seed_val * 73 + i * 37) % 100) / 100.0
		var h2 := float((seed_val * 41 + i * 89) % 100) / 100.0
		var h3 := float((seed_val * 29 + i * 53) % 100) / 100.0
		var cx := (h1 - 0.5) * 1.35
		var cz := h2 * 1.15
		var sz := 0.036 + h3 * 0.052
		var ang := h3 * TAU
		var p0 := Vector3(cx + cos(ang) * sz, 0.011, cz + sin(ang) * sz)
		var p1 := Vector3(cx + cos(ang + 2.15) * sz * 0.72, 0.014, cz + sin(ang + 2.15) * sz * 0.72)
		var p2 := Vector3(cx + cos(ang + 4.05) * sz * 0.90, 0.010, cz + sin(ang + 4.05) * sz * 0.90)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p1)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(p2)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = glass_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


static func add_curved_dry_leaves_2056(
	parent: Node3D,
	origin: Vector3,
	spread_x: float = 1.65,
	spread_z: float = 1.35,
	count: int = 8,
	seed_val: int = 1
) -> Node3D:
	# Foglie secche curvate portate dal vento (mesh ad arco 3D, non rettangoli piatti, cast_shadow = OFF)
	var root := Node3D.new()
	root.position = origin
	parent.add_child(root)
	var palette: Array[Color] = [
		Color(0.32, 0.22, 0.14),
		Color(0.24, 0.19, 0.13),
		Color(0.36, 0.26, 0.16),
		Color(0.20, 0.22, 0.15),
	]
	for i in range(count):
		var h1 := float((seed_val * 59 + i * 43) % 100) / 100.0
		var h2 := float((seed_val * 83 + i * 29) % 100) / 100.0
		var h3 := float((seed_val * 31 + i * 67) % 100) / 100.0
		var lw := 0.056 + h3 * 0.036
		var ll := 0.088 + h1 * 0.054
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v0 := Vector3(-lw * 0.5, 0.008, -ll * 0.25)
		var v1 := Vector3(lw * 0.5, 0.008, -ll * 0.25)
		var v2 := Vector3(-lw * 0.36, 0.017, ll * 0.25)
		var v3 := Vector3(lw * 0.36, 0.017, ll * 0.25)
		var tip := Vector3(0.0, 0.029, ll * 0.62)
		var base := Vector3(0.0, 0.004, -ll * 0.55)
		st.add_vertex(base); st.add_vertex(v1); st.add_vertex(v0)
		st.add_vertex(v0); st.add_vertex(v1); st.add_vertex(v3)
		st.add_vertex(v0); st.add_vertex(v3); st.add_vertex(v2)
		st.add_vertex(v2); st.add_vertex(v3); st.add_vertex(tip)
		st.generate_normals()
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = palette[i % palette.size()]
		lmat.roughness = 0.94
		lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var lmi := MeshInstance3D.new()
		lmi.mesh = st.commit()
		lmi.material_override = lmat
		lmi.position = Vector3((h1 - 0.5) * spread_x, 0.009, h2 * spread_z)
		lmi.rotation.y = h3 * TAU
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lmi)
	return root


static func add_baseboard_dust_2056(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	length: float = 2.6
) -> MeshInstance3D:
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.20, 0.23, 0.28, 0.34)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 0.98
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshKit.plane(parent, Vector2(length, 0.34), pos, dmat, Vector3(0.0, rot_y, 0.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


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


static func add_rain_caustics_2056(
	parent: Node3D,
	pos: Vector3,
	size: Vector2,
	rot: Vector3 = Vector3.ZERO,
	peak_alpha: float = 0.11
) -> MeshInstance3D:
	var sh := load("res://shaders/rain_caustics.gdshader") as Shader
	if sh == null:
		return null
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("caustic_color", Color(0.42, 0.62, 0.86, 1.0))
	sm.set_shader_parameter("peak_alpha", clampf(peak_alpha, 0.02, 0.14))
	var mi := MeshKit.plane(parent, size, pos, sm, rot)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func add_dust_sheet_2056(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	size: Vector3 = Vector3(1.18, 0.62, 0.92)
) -> MeshInstance3D:
	# Telo antipolvere in lino pesante scuro (albedo <= 0.24, roughness 0.96, zero intralcio collider)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg_x: int = 12
	var seg_z: int = 10
	for iz in range(seg_z + 1):
		var vz: float = float(iz) / float(seg_z)
		var lz: float = (vz - 0.5) * size.z
		for ix in range(seg_x + 1):
			var vx: float = float(ix) / float(seg_x)
			var lx: float = (vx - 0.5) * size.x
			var edge_x: float = smoothstep(0.18, 0.50, absf(vx - 0.5))
			var edge_z: float = smoothstep(0.16, 0.50, absf(vz - 0.5))
			var drape: float = maxf(edge_x, edge_z)
			var fold: float = sin(vx * TAU * 3.0 + vz * 2.1) * 0.026 * (0.35 + 0.65 * drape)
			var back_lift: float = smoothstep(0.45, 0.95, 1.0 - vz) * 0.22
			var ly: float = maxf(0.02, (1.0 - drape * 0.88) * size.y + back_lift + fold)
			st.set_uv(Vector2(vx, vz))
			st.add_vertex(Vector3(lx, ly, lz))
	for iz in range(seg_z):
		for ix in range(seg_x):
			var i0: int = iz * (seg_x + 1) + ix
			var i1: int = i0 + 1
			var i2: int = i0 + (seg_x + 1)
			var i3: int = i2 + 1
			st.add_index(i0)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i3)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.155, 0.175, 0.215) # <= 0.24 notturno polveroso
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.metallic_specular = 0.04
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "DustSheet2056"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
