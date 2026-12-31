class_name WindowExteriorKit
extends RefCounted

## Panorama pittorico stratificato fuori dalla finestra + ramo organico nel piano vicino.

static func build(parent: Node3D, width: float, height: float, opts: Dictionary = {}) -> Dictionary:
	var root := Node3D.new()
	root.name = "WindowExteriorVista"
	parent.add_child(root)

	var shader := load("res://shaders/window_vista.gdshader") as Shader
	var material := ShaderMaterial.new()
	if shader != null:
		material.shader = shader
		material.set_shader_parameter("timeline", 0.0)
		material.set_shader_parameter("room_index", float(opts.get("room_index", 1)))
		material.set_shader_parameter("brightness", 0.96)
		material.set_shader_parameter("show_moon", 1.0 if bool(opts.get("show_moon", true)) else 0.0)
		material.set_shader_parameter("past_night", 0.0)
		material.set_shader_parameter("extra_stars", 0.0)
		material.set_shader_parameter("rain_intensity", 1.0)
		material.set_shader_parameter("moon_clarity", 1.0)

	var plane := MeshKit.plane(root, Vector2(width - 0.04, height - 0.04), Vector3(0.0, 0.0, 0.03), material, Vector3(PI * 0.5, 0.0, 0.0))
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var branch_pivot := Node3D.new()
	branch_pivot.name = "NearBranch"
	branch_pivot.position = Vector3(-width * 0.34, height * 0.32, 0.0)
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
		"leaf_nodes": leaf_nodes,
		"room_index": int(opts.get("room_index", 1)),
	}


static func update(rig: Dictionary, timeline_blend: float, elapsed: float, mood: Dictionary, lightning_flash: float = 0.0) -> void:
	var material: ShaderMaterial = rig.get("material") as ShaderMaterial
	if material != null:
		material.set_shader_parameter("timeline", timeline_blend)
		material.set_shader_parameter("elapsed", elapsed)
		material.set_shader_parameter("lightning_flash", clampf(lightning_flash, 0.0, 1.0))
		material.set_shader_parameter("room_index", float(mood.get("room_index", rig.get("room_index", 1))))
		material.set_shader_parameter("brightness", lerpf(0.96, 0.88, timeline_blend))
		material.set_shader_parameter("past_sky_top", mood.get("past_sky_top", Color(0.38, 0.48, 0.72)) as Color)
		material.set_shader_parameter("past_sky_mid", mood.get("past_sky_mid", Color(0.76, 0.58, 0.48)) as Color)
		material.set_shader_parameter("past_sky_low", mood.get("past_sky_low", Color(0.98, 0.70, 0.43)) as Color)
		material.set_shader_parameter("fut_sky_top", mood.get("fut_sky_top", Color(0.015, 0.035, 0.08)) as Color)
		material.set_shader_parameter("fut_sky_mid", mood.get("fut_sky_mid", Color(0.07, 0.14, 0.26)) as Color)
		material.set_shader_parameter("fut_sky_low", mood.get("fut_sky_low", Color(0.20, 0.33, 0.50)) as Color)
		material.set_shader_parameter("past_night", float(mood.get("past_night", 0.0)))
		material.set_shader_parameter("extra_stars", float(mood.get("extra_stars", 0.0)))
		material.set_shader_parameter("rain_intensity", float(mood.get("rain_intensity", 1.0)))
		material.set_shader_parameter("moon_clarity", float(mood.get("moon_clarity", 1.0)))

	var branch: Node3D = rig.get("branch") as Node3D
	if branch != null:
		branch.rotation.z = sin(elapsed * 0.42) * lerpf(0.018, 0.042, timeline_blend)
	var wood_mat: StandardMaterial3D = rig.get("wood_mat") as StandardMaterial3D
	var leaf_mat: StandardMaterial3D = rig.get("leaf_mat") as StandardMaterial3D
	if wood_mat != null:
		wood_mat.albedo_color = Color(0.16, 0.12, 0.10).lerp(Color(0.075, 0.095, 0.125), timeline_blend)
	if leaf_mat != null:
		leaf_mat.albedo_color = Color(0.20, 0.25, 0.20, 0.94).lerp(Color(0.12, 0.17, 0.20, 0.20), timeline_blend)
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
