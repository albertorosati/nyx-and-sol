class_name ModelKit
extends RefCounted

## Utility coerente per caricare modelli .glb CC0 (Kenney Furniture Kit),
## calcolare l'AABB reale, scalarli alle dimensioni esatte del mobile,
## appoggiarli esattamente a terra (y = 0) e applicare una patina 1956 <-> 2056.

static var _scene_cache: Dictionary = {}


static func place(
	parent: Node3D,
	glb_name: String,
	target_size: Vector3,
	pos: Vector3,
	rot_y: float = 0.0,
	ageable_list: Array[Dictionary] = [],
	overrides: Dictionary = {},
	preserve_aspect: bool = false,
	cast_shadow: bool = true
) -> Node3D:
	var path := glb_name if glb_name.begins_with("res://") else ("res://assets/models/furniture/%s.glb" % glb_name)
	var packed: PackedScene = _scene_cache.get(path, null)
	if packed == null:
		packed = load(path) as PackedScene
		if packed == null:
			push_warning("ModelKit: impossibile caricare %s" % path)
			return Node3D.new()
		_scene_cache[path] = packed

	var wrapper := Node3D.new()
	wrapper.position = pos
	wrapper.rotation.y = rot_y
	parent.add_child(wrapper)

	var inst := packed.instantiate() as Node3D
	if inst == null:
		return wrapper
	wrapper.add_child(inst)

	var bounds := _compute_local_aabb(inst, Transform3D.IDENTITY)
	if bounds.size.x > 0.0001 and bounds.size.y > 0.0001 and bounds.size.z > 0.0001:
		var sx := target_size.x / bounds.size.x
		var sy := target_size.y / bounds.size.y
		var sz := target_size.z / bounds.size.z
		var sc: Vector3
		if preserve_aspect:
			var u := minf(sx, minf(sy, sz))
			sc = Vector3(u, u, u)
		else:
			sc = Vector3(sx, sy, sz)
		inst.scale = sc
		var center := bounds.position + bounds.size * 0.5
		inst.position = Vector3(
			-center.x * sc.x,
			-bounds.position.y * sc.y,
			-center.z * sc.z
		)

	var mat_pool: Dictionary = {}
	_apply_patina_recursive(inst, ageable_list, overrides, mat_pool, cast_shadow)
	return wrapper


static func _compute_local_aabb(node: Node, parent_xform: Transform3D) -> AABB:
	var cur_xform := parent_xform
	if node is Node3D:
		cur_xform = parent_xform * (node as Node3D).transform

	var has_box := false
	var combined := AABB()

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var local_bb := mi.mesh.get_aabb()
			var world_bb := _transform_aabb(local_bb, cur_xform)
			combined = world_bb
			has_box = true

	for child in node.get_children():
		var cb := _compute_local_aabb(child, cur_xform)
		if cb.size.length_squared() > 0.0000001:
			if not has_box:
				combined = cb
				has_box = true
			else:
				combined = combined.merge(cb)

	return combined if has_box else AABB(Vector3.ZERO, Vector3.ZERO)


static func _transform_aabb(bb: AABB, xf: Transform3D) -> AABB:
	var p := bb.position
	var s := bb.size
	var corners := [
		p,
		p + Vector3(s.x, 0, 0),
		p + Vector3(0, s.y, 0),
		p + Vector3(0, 0, s.z),
		p + Vector3(s.x, s.y, 0),
		p + Vector3(s.x, 0, s.z),
		p + Vector3(0, s.y, s.z),
		p + s,
	]
	var min_v := xf * (corners[0] as Vector3)
	var max_v := min_v
	for i in range(1, corners.size()):
		var pt := xf * (corners[i] as Vector3)
		min_v = Vector3(minf(min_v.x, pt.x), minf(min_v.y, pt.y), minf(min_v.z, pt.z))
		max_v = Vector3(maxf(max_v.x, pt.x), maxf(max_v.y, pt.y), maxf(max_v.z, pt.z))
	return AABB(min_v, max_v - min_v)


static func _apply_patina_recursive(
	node: Node,
	ageable_list: Array[Dictionary],
	overrides: Dictionary,
	mat_pool: Dictionary,
	cast_shadow: bool
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			var scount := mi.mesh.get_surface_count()
			for si in range(scount):
				var orig := mi.mesh.surface_get_material(si)
				var mname := ""
				if orig != null:
					mname = orig.resource_name
				var mapped := _resolve_material(mname, orig, ageable_list, overrides, mat_pool)
				if mapped != null:
					mi.set_surface_override_material(si, mapped)
	for child in node.get_children():
		_apply_patina_recursive(child, ageable_list, overrides, mat_pool, cast_shadow)


static func _resolve_material(
	mname: String,
	orig: Material,
	ageable_list: Array[Dictionary],
	overrides: Dictionary,
	mat_pool: Dictionary
) -> StandardMaterial3D:
	if overrides.has(mname):
		return overrides[mname] as StandardMaterial3D
	if overrides.has("*"):
		return overrides["*"] as StandardMaterial3D

	var key := mname if not mname.is_empty() else "_anon"
	if mat_pool.has(key):
		return mat_pool[key] as StandardMaterial3D

	var sm := StandardMaterial3D.new()
	var lower := mname.to_lower()
	if lower.contains("wooddark"):
		sm.albedo_color = Color(0.95, 0.92, 0.88)
		sm.albedo_texture = ProcTextures.wood_grain(Color(0.22, 0.13, 0.08), Color(0.13, 0.08, 0.05))
		sm.roughness = 0.86
	elif lower.contains("wood"):
		sm.albedo_color = Color(0.96, 0.93, 0.88)
		sm.albedo_texture = ProcTextures.wood_grain(Color(0.34, 0.21, 0.13), Color(0.22, 0.13, 0.08))
		sm.roughness = 0.84
	elif lower.contains("carpetwhite"):
		sm.albedo_color = Color(0.76, 0.72, 0.64)
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.76, 0.72, 0.64))
		sm.roughness = 0.94
	elif lower.contains("carpetdarker"):
		sm.albedo_color = Color.WHITE
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.26, 0.11, 0.13))
		sm.roughness = 0.94
	elif lower.contains("carpet"):
		sm.albedo_color = Color.WHITE
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.42, 0.14, 0.15))
		sm.roughness = 0.93
	elif lower.contains("metaldark"):
		sm.albedo_color = Color(0.16, 0.16, 0.17)
		sm.roughness = 0.56
		sm.metallic = 0.62
	elif lower.contains("metalmedium"):
		sm.albedo_color = Color(0.46, 0.40, 0.32)
		sm.roughness = 0.42
		sm.metallic = 0.55
	elif lower.contains("metal"):
		sm.albedo_color = Color(0.74, 0.58, 0.28)
		sm.roughness = 0.30
		sm.metallic = 0.82
	elif lower.contains("lamp"):
		sm.albedo_color = Color(0.82, 0.72, 0.54)
		sm.roughness = 0.86
		sm.emission_enabled = true
		sm.emission = Color(0.96, 0.74, 0.38)
		sm.emission_energy_multiplier = 0.42
	elif lower.contains("plant"):
		sm.albedo_color = Color(0.20, 0.36, 0.19)
		sm.roughness = 0.88
	elif lower.contains("glass"):
		sm.albedo_color = Color(0.20, 0.24, 0.26)
		sm.roughness = 0.20
		sm.metallic = 0.12
	else:
		var base_col := Color(0.54, 0.46, 0.38)
		if orig is BaseMaterial3D:
			var oc := (orig as BaseMaterial3D).albedo_color
			base_col = oc.lerp(Color(0.44, 0.36, 0.28), 0.35)
		sm.albedo_color = base_col
		sm.roughness = 0.88

	MeshKit.register_ageable(ageable_list, sm)
	mat_pool[key] = sm
	return sm
