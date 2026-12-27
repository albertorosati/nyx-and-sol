class_name MeshKit
extends RefCounted

## Factory leggera per costruire diorami 3D in GDScript pulito (perfetta per vibe coding).


static func mat(
	color: Color,
	roughness: float = 0.65,
	metallic: float = 0.04,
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
	future_tint: Color = Color(0.55, 0.60, 0.72),
	rough_delta: float = 0.24
) -> StandardMaterial3D:
	var base := material.albedo_color
	var fut := base.lerp(future_tint, 0.56).darkened(0.24)
	list.append({
		"mat": material,
		"past_color": base,
		"future_color": fut,
		"past_rough": material.roughness,
		"future_rough": minf(0.98, material.roughness + rough_delta),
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


static func build_key(kind: String = "brass", scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var is_brass := (kind == "brass")
	var kmat := mat(
		Color(0.86, 0.70, 0.34) if is_brass else Color(0.42, 0.46, 0.52),
		0.24 if is_brass else 0.42,
		0.90,
		null,
		Color(0.42, 0.28, 0.06) if is_brass else Color(0.12, 0.18, 0.26),
		0.25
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

	var frame_mat := mat(Color(0.24, 0.15, 0.10), 0.62, 0.1)
	var leaf_mat := mat(Color(0.34, 0.20, 0.12), 0.56, 0.08)
	var brass := mat(Color(0.82, 0.64, 0.30), 0.28, 0.86)
	var glow_mat := mat(Color(0.95, 0.85, 0.62), 0.2, 0.0, null, Color(1.0, 0.86, 0.58), 0.0)

	# Stipiti & architrave
	box(root, Vector3(0.26, 2.96, 0.34), Vector3(-1.14, 1.48, 0.0), frame_mat)
	box(root, Vector3(0.26, 2.96, 0.34), Vector3(1.14, 1.48, 0.0), frame_mat)
	box(root, Vector3(2.58, 0.28, 0.38), Vector3(0.0, 2.98, 0.0), frame_mat)

	# Luce morbida del passaggio aperto
	var portal := plane(root, Vector2(1.96, 2.74), Vector3(0.0, 1.40, -0.06), glow_mat, Vector3(PI * 0.5, 0, 0))
	portal.visible = false

	# Due ante incernierate
	var left_pivot := Node3D.new()
	left_pivot.position = Vector3(-0.98, 0.0, 0.05)
	root.add_child(left_pivot)
	box(left_pivot, Vector3(0.96, 2.78, 0.09), Vector3(0.48, 1.39, 0.0), leaf_mat)
	sphere(left_pivot, 0.045, Vector3(0.84, 1.18, 0.08), brass)

	var right_pivot := Node3D.new()
	right_pivot.position = Vector3(0.98, 0.0, 0.05)
	root.add_child(right_pivot)
	box(right_pivot, Vector3(0.96, 2.78, 0.09), Vector3(-0.48, 1.39, 0.0), leaf_mat)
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
	gm.emission_energy_multiplier = cur * 1.35
