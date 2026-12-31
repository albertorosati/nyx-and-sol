class_name WindowExteriorKit
extends RefCounted

## Fondali fotografici/matte-painting CC0 (1024x512 JPG) dietro le finestre +
## persiane esterne in legno socchiuse (storte nel 2056) + ramo organico opaco.

const PAST_TEXTURES: Dictionary = {
	1: "res://assets/textures/exteriors/ext_parlor_1956.jpg",
	2: "res://assets/textures/exteriors/ext_study_1956.jpg",
	3: "res://assets/textures/exteriors/ext_kitchen_1956.jpg",
	4: "res://assets/textures/exteriors/ext_music_1956.jpg",
}
const FUTURE_STORM_TEX: String = "res://assets/textures/exteriors/ext_storm_2056.jpg"
const FUTURE_MOON_TEX: String = "res://assets/textures/exteriors/ext_moon_2056.jpg"


static func _build_curved_backdrop_mesh(width: float, height: float, depth: float = 0.08) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg_x: int = 12
	var seg_y: int = 4
	for iy in range(seg_y + 1):
		var vy: float = float(iy) / float(seg_y)
		var py: float = (0.5 - vy) * height
		for ix in range(seg_x + 1):
			var vx: float = float(ix) / float(seg_x)
			var px: float = (vx - 0.5) * width
			# Leggera curvatura concava incassata dietro il vano (mai fuori dal diorama)
			var curve: float = cos((vx - 0.5) * PI) * depth
			st.set_uv(Vector2(vx, vy))
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.add_vertex(Vector3(px, py, -curve))
	for iy in range(seg_y):
		for ix in range(seg_x):
			var i0: int = iy * (seg_x + 1) + ix
			var i1: int = i0 + 1
			var i2: int = i0 + (seg_x + 1)
			var i3: int = i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)
	return st.commit()


static func _add_shutter_wing(parent: Node3D, side_sign: float, width: float, height: float, mat: Material) -> Node3D:
	var piv := Node3D.new()
	piv.name = "ShutterL" if side_sign < 0.0 else "ShutterR"
	piv.position = Vector3(side_sign * (width * 0.5 + 0.02), 0.0, 0.06)
	piv.rotation.y = -side_sign * deg_to_rad(52.0)
	parent.add_child(piv)
	var sw: float = minf(width * 0.42, 0.52)
	var cx: float = side_sign * (sw * 0.5)
	MeshKit.box(piv, Vector3(sw, height * 0.96, 0.032), Vector3(cx, 0.0, 0.0), mat, Vector3.ZERO, false)
	# Stecche inclinate discrete
	var slat_count: int = 8
	for si in range(slat_count):
		var sy: float = lerpf(-height * 0.40, height * 0.40, float(si) / float(slat_count - 1))
		MeshKit.box(piv, Vector3(sw * 0.82, 0.045, 0.040), Vector3(cx, sy, 0.008), mat, Vector3(deg_to_rad(24.0), 0.0, 0.0), false)
	return piv


static func build(parent: Node3D, width: float, height: float, opts: Dictionary = {}) -> Dictionary:
	var root := Node3D.new()
	root.name = "WindowExteriorVista"
	parent.add_child(root)

	var room_idx: int = clampi(int(opts.get("room_index", 1)), 1, 4)
	var past_tex := load(String(PAST_TEXTURES.get(room_idx, PAST_TEXTURES[1]))) as Texture2D
	var fut_path: String = FUTURE_MOON_TEX if room_idx == 4 else FUTURE_STORM_TEX
	var fut_tex := load(fut_path) as Texture2D

	var material: ShaderMaterial = null
	var blend_sh := load("res://shaders/window_backdrop_blend.gdshader") as Shader
	if blend_sh != null and past_tex != null and fut_tex != null:
		material = ShaderMaterial.new()
		material.shader = blend_sh
		material.set_shader_parameter("past_tex", past_tex)
		material.set_shader_parameter("future_tex", fut_tex)
		material.set_shader_parameter("timeline", 0.0)
		material.set_shader_parameter("brightness", 0.96)
		material.set_shader_parameter("room_index", float(room_idx))
	else:
		var fallback_sh := load("res://shaders/window_vista.gdshader") as Shader
		if fallback_sh != null:
			material = ShaderMaterial.new()
			material.shader = fallback_sh
			material.set_shader_parameter("timeline", 0.0)
			material.set_shader_parameter("room_index", float(room_idx))

	var plane := MeshInstance3D.new()
	plane.name = "ExteriorBackdrop"
	plane.mesh = _build_curved_backdrop_mesh(width - 0.02, height - 0.02, 0.07)
	plane.position = Vector3(0.0, 0.0, 0.03)
	if material != null:
		plane.material_override = material
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plane)

	# Persiane esterne in legno verde scuro/noce opaco (socchiuse, leggermente storte nel 2056)
	var shutter_mat: StandardMaterial3D = MeshKit.mat(Color(0.14, 0.19, 0.15), 0.90)
	shutter_mat.metallic_specular = 0.12
	shutter_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	var shutter_l := _add_shutter_wing(root, -1.0, width, height, shutter_mat)
	var shutter_r := _add_shutter_wing(root, 1.0, width, height, shutter_mat)

	var branch_pivot := Node3D.new()
	branch_pivot.name = "NearBranch"
	branch_pivot.position = Vector3(-width * 0.34, height * 0.32, 0.04)
	root.add_child(branch_pivot)
	var wood_mat: StandardMaterial3D = MeshKit.mat(Color(0.14, 0.11, 0.095), 0.94)
	wood_mat.metallic_specular = 0.08
	var leaf_mat: StandardMaterial3D = MeshKit.mat(Color(0.17, 0.24, 0.18), 0.88)
	leaf_mat.metallic_specular = 0.08
	leaf_mat.backlight_enabled = true
	leaf_mat.backlight = Color(0.22, 0.32, 0.20)
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var branch_points: Array[Vector3] = [
		Vector3(-0.04, 0.08, 0.0),
		Vector3(0.20, -0.14, 0.01),
		Vector3(0.48, -0.34, 0.0),
		Vector3(0.76, -0.50, 0.01),
	]
	for i in range(branch_points.size() - 1):
		_add_segment(branch_pivot, branch_points[i], branch_points[i + 1], lerpf(0.024, 0.009, float(i) / 2.0), wood_mat)
	_add_segment(branch_pivot, branch_points[1], branch_points[1] + Vector3(0.28, 0.10, 0.0), 0.011, wood_mat)
	_add_segment(branch_pivot, branch_points[2], branch_points[2] + Vector3(0.20, -0.16, 0.0), 0.009, wood_mat)
	var leaf_nodes: Array[MeshInstance3D] = []
	for i in range(8):
		var fi := float(i)
		var anchor: Vector3 = branch_points[mini(i % 3 + 1, branch_points.size() - 1)]
		var leaf := MeshKit.sphere(
			branch_pivot,
			0.056,
			anchor + Vector3((fmod(fi * 0.13, 0.22) - 0.08), (fmod(fi * 0.17, 0.18) - 0.09), 0.012),
			leaf_mat,
			Vector3(1.15, 0.36, 0.24)
		)
		leaf.rotation = Vector3(0.0, fi * 0.82, -0.35 + fi * 0.22)
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf_nodes.append(leaf)

	return {
		"root": root,
		"material": material,
		"plane": plane,
		"branch": branch_pivot,
		"wood_mat": wood_mat,
		"leaf_mat": leaf_mat,
		"shutter_mat": shutter_mat,
		"shutter_l": shutter_l,
		"shutter_r": shutter_r,
		"leaf_nodes": leaf_nodes,
		"room_index": room_idx,
	}


static func update(rig: Dictionary, timeline_blend: float, elapsed: float, mood: Dictionary, lightning_flash: float = 0.0) -> void:
	var material: ShaderMaterial = rig.get("material") as ShaderMaterial
	if material != null:
		material.set_shader_parameter("timeline", timeline_blend)
		material.set_shader_parameter("lightning_flash", clampf(lightning_flash, 0.0, 1.0))
		material.set_shader_parameter("room_index", float(mood.get("room_index", rig.get("room_index", 1))))
		material.set_shader_parameter("brightness", lerpf(0.96, 0.90, timeline_blend))

	var shutter_l: Node3D = rig.get("shutter_l") as Node3D
	var shutter_r: Node3D = rig.get("shutter_r") as Node3D
	if shutter_l != null:
		shutter_l.rotation.z = lerpf(0.0, deg_to_rad(4.5), timeline_blend)
	if shutter_r != null:
		shutter_r.rotation.z = lerpf(0.0, deg_to_rad(-6.0), timeline_blend)
	var shutter_mat: StandardMaterial3D = rig.get("shutter_mat") as StandardMaterial3D
	if shutter_mat != null:
		shutter_mat.albedo_color = Color(0.14, 0.19, 0.15).lerp(Color(0.085, 0.105, 0.120), timeline_blend)

	var branch: Node3D = rig.get("branch") as Node3D
	if branch != null:
		branch.rotation.z = sin(elapsed * 0.42) * lerpf(0.018, 0.042, timeline_blend)
	var wood_mat: StandardMaterial3D = rig.get("wood_mat") as StandardMaterial3D
	var leaf_mat: StandardMaterial3D = rig.get("leaf_mat") as StandardMaterial3D
	if wood_mat != null:
		wood_mat.albedo_color = Color(0.16, 0.12, 0.10).lerp(Color(0.075, 0.095, 0.125), timeline_blend)
	if leaf_mat != null:
		leaf_mat.albedo_color = Color(0.18, 0.24, 0.18, 0.94).lerp(Color(0.11, 0.16, 0.19, 0.22), timeline_blend)
	var leaves: Array = rig.get("leaf_nodes", [])
	for i in range(leaves.size()):
		var leaf := leaves[i] as MeshInstance3D
		if leaf != null:
			leaf.visible = (timeline_blend < 0.65 or i % 3 == 0)


static func _add_segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return
	var mesh := MeshKit.cyl(parent, radius, radius * 0.84, length, (a + b) * 0.5, material, Vector3.ZERO, 8, false)
	mesh.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
