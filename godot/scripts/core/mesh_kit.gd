class_name MeshKit
extends RefCounted

## Factory leggera per costruire diorami 3D in GDScript pulito (materiali opachi + ombre di contatto).


static func stylized_material(
	base_color: Color,
	roughness: float = 0.88,
	tex: Texture2D = null,
	timeline: float = 0.0
) -> ShaderMaterial:
	var sh := load("res://shaders/stylized_diorama.gdshader") as Shader
	var sm := ShaderMaterial.new()
	if sh != null:
		sm.shader = sh
		sm.set_shader_parameter("base_tint", base_color)
		sm.set_shader_parameter("timeline", timeline)
		sm.set_shader_parameter("roughness_value", clampf(roughness, 0.65, 0.98))
		sm.set_shader_parameter("paint_strength", 0.105)
		sm.set_shader_parameter("rim_strength", 0.065)
		if tex != null:
			sm.set_shader_parameter("albedo_texture", tex)
	return sm


static func stylized_from_standard(source: StandardMaterial3D, timeline: float = 0.0) -> ShaderMaterial:
	return stylized_material(source.albedo_color, source.roughness, source.albedo_texture, timeline)


static func mat(
	color: Color,
	roughness: float = 0.86,
	metallic: float = 0.0,
	tex: Texture2D = null,
	emissive: Color = Color.BLACK,
	emissive_energy: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if tex != null:
		m.albedo_texture = tex
	if emissive_energy > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emissive_energy
	return m


static func register_ageable(
	list: Array[Dictionary],
	material: StandardMaterial3D,
	future_tint: Color = Color(0.56, 0.65, 0.78),
	rough_delta: float = 0.12
) -> StandardMaterial3D:
	var base := material.albedo_color
	var lum := base.r * 0.299 + base.g * 0.587 + base.b * 0.114
	# Alza il pavimento dei neri su legni scuri/pelle nel 1956.
	if lum < 0.20:
		base = base.lerp(Color(0.30, 0.20, 0.13), 0.42)
		material.albedo_color = base
	var fut := Color(
		base.r,
		base.g,
		base.b,
		base.a
	)
	# Patina polverosa grigio-ardesia nel 2056: mantiene luminanza e volume,
	# senza scurire le superfici o creare bassi blu saturi.
	fut = base.lerp(Color(0.44, 0.486, 0.541), 0.24)
	list.append({
		"mat": material,
		"past_color": base,
		"future_color": fut,
		"past_rough": material.roughness,
		"future_rough": maxf(0.94, minf(0.98, material.roughness + rough_delta)),
	})
	return material


static func apply_ageable(list: Array[Dictionary], blend: float) -> void:
	for entry in list:
		var m: StandardMaterial3D = entry["mat"]
		m.albedo_color = (entry["past_color"] as Color).lerp(entry["future_color"] as Color, blend)
		m.roughness = lerpf(float(entry["past_rough"]), float(entry["future_rough"]), blend)


static func box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	material: Material,
	rot: Vector3 = Vector3.ZERO,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func cyl(
	parent: Node3D,
	top_r: float,
	bot_r: float,
	height: float,
	pos: Vector3,
	material: Material,
	rot: Vector3 = Vector3.ZERO,
	radial_segments: int = 12
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segments
	mi.mesh = cm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func sphere(
	parent: Node3D,
	radius: float,
	pos: Vector3,
	material: Material,
	scale_vec: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 14
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = material
	mi.position = pos
	mi.scale = scale_vec
	parent.add_child(mi)
	return mi


static func plane(
	parent: Node3D,
	size: Vector2,
	pos: Vector3,
	material: Material,
	rot: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func contact_shadow(parent: Node3D, size: Vector2, pos: Vector3, alpha: float = 0.52) -> MeshInstance3D:
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = ProcTextures.contact_shadow()
	sm.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return plane(parent, size, pos, sm)


static func build_key(kind: String = "brass", scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var is_brass := (kind == "brass")
	var kmat := mat(
		Color(0.84, 0.66, 0.30) if is_brass else Color(0.42, 0.46, 0.52),
		0.24 if is_brass else 0.42,
		0.90,
		null,
		Color(0.40, 0.26, 0.06) if is_brass else Color(0.12, 0.18, 0.26),
		0.22
	)
	cyl(root, 0.055, 0.055, 0.022, Vector3(-0.08, 0.0, 0.0), kmat, Vector3(0, 0, 0), 12)
	cyl(root, 0.014, 0.014, 0.20, Vector3(0.04, 0.0, 0.0), kmat, Vector3(0, 0, PI * 0.5), 8)
	box(root, Vector3(0.022, 0.02, 0.05), Vector3(0.10, 0.0, 0.03), kmat)
	box(root, Vector3(0.022, 0.02, 0.04), Vector3(0.13, 0.0, 0.025), kmat)
	root.scale = Vector3.ONE * scale_val
	return root


static func build_exit_door(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var frame_mat := mat(Color(0.20, 0.12, 0.08), 0.84, 0.0, ProcTextures.wood_grain(Color(0.22, 0.13, 0.09), Color(0.14, 0.08, 0.05)))
	var leaf_mat := mat(Color(0.28, 0.16, 0.10), 0.82, 0.0, ProcTextures.wood_grain(Color(0.30, 0.18, 0.11), Color(0.20, 0.11, 0.07)))
	var panel_mat := mat(Color(0.22, 0.13, 0.08), 0.86)
	var brass := mat(Color(0.78, 0.60, 0.26), 0.26, 0.88)
	var glow_mat := mat(Color(0.88, 0.78, 0.56), 0.25, 0.0, null, Color(0.92, 0.76, 0.46), 0.0)

	# Stipiti & architrave (ombre spente per non tagliare il pavimento con lame nere)
	box(root, Vector3(0.26, 2.96, 0.34), Vector3(-1.14, 1.48, 0.0), frame_mat, Vector3.ZERO, false)
	box(root, Vector3(0.26, 2.96, 0.34), Vector3(1.14, 1.48, 0.0), frame_mat, Vector3.ZERO, false)
	box(root, Vector3(2.62, 0.30, 0.40), Vector3(0.0, 2.98, 0.0), frame_mat, Vector3.ZERO, false)

	# Luce morbida del passaggio aperto (controllata, mai bruciata)
	var portal := plane(root, Vector2(1.96, 2.74), Vector3(0.0, 1.40, -0.06), glow_mat, Vector3(PI * 0.5, 0, 0))
	portal.visible = false

	# Due ante incernierate con pannellatura in rilievo e maniglie d'ottone
	var left_pivot := Node3D.new()
	left_pivot.position = Vector3(-0.98, 0.0, 0.05)
	root.add_child(left_pivot)
	box(left_pivot, Vector3(0.96, 2.78, 0.09), Vector3(0.48, 1.39, 0.0), leaf_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.64, 0.96, 0.11), Vector3(0.48, 2.02, 0.0), panel_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.64, 0.82, 0.11), Vector3(0.48, 0.72, 0.0), panel_mat, Vector3.ZERO, false)
	sphere(left_pivot, 0.045, Vector3(0.84, 1.18, 0.08), brass)

	var right_pivot := Node3D.new()
	right_pivot.position = Vector3(0.98, 0.0, 0.05)
	root.add_child(right_pivot)
	box(right_pivot, Vector3(0.96, 2.78, 0.09), Vector3(-0.48, 1.39, 0.0), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.64, 0.96, 0.11), Vector3(-0.48, 2.02, 0.0), panel_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.64, 0.82, 0.11), Vector3(-0.48, 0.72, 0.0), panel_mat, Vector3.ZERO, false)
	sphere(right_pivot, 0.045, Vector3(-0.84, 1.18, 0.08), brass)

	return {
		"root": root,
		"left_pivot": left_pivot,
		"right_pivot": right_pivot,
		"portal": portal,
		"glow_mat": glow_mat,
		"open_t": 0.0,
	}


static func update_exit_door(door: Dictionary, unlocked: bool, dt: float) -> void:
	var target: float = 1.0 if unlocked else 0.0
	var cur: float = move_toward(float(door["open_t"]), target, dt * 1.4)
	door["open_t"] = cur
	var lp: Node3D = door["left_pivot"]
	var rp: Node3D = door["right_pivot"]
	lp.rotation.y = -cur * 1.38
	rp.rotation.y = cur * 1.38
	var portal: MeshInstance3D = door["portal"]
	portal.visible = cur > 0.08
	var gm: StandardMaterial3D = door["glow_mat"]
	gm.emission_energy_multiplier = cur * 0.72
