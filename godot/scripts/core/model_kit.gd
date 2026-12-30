class_name ModelKit
extends RefCounted

## Utility coerente per caricare modelli .gltf/.glb (Poly Haven CC0 PBR 1k + fallback Kenney),
## calcolare l'AABB reale, scalarli alle dimensioni esatte in metri,
## appoggiarli esattamente a terra (y = 0) e armonizzare TUTTI i materiali secondo
## la bibbia stilistica anni '50 (legni scuri/medi caldi, tessuti opachi desaturati, ottone brunito).

static var _scene_cache: Dictionary = {}

# Armonizzazione cromatica e materica unica (casa borghese europea metà anni '50).
# Elimina legni grigi/arancioni, stoffe crema slavate e lucentezze plastiche moderne.
const STYLE_HARMONY: Dictionary = {
	"wooden_bookshelf_worn":        {"tint": Color(0.92, 0.72, 0.54), "rough": 0.74},
	"WoodenTable_03":               {"tint": Color(0.92, 0.74, 0.56), "rough": 0.72},
	"side_table_01":                {"tint": Color(0.93, 0.77, 0.61), "rough": 0.74},
	"CoffeeTable_01":               {"tint": Color(0.93, 0.79, 0.63), "rough": 0.72},
	"ArmChair_01":                  {"tint": Color(0.88, 0.62, 0.58), "rough": 0.93},
	"sofa_02":                      {"tint": Color(0.94, 0.88, 0.82), "rough": 0.92},
	"GreenChair_01":                {"tint": Color(0.94, 0.90, 0.84), "rough": 0.92},
	"Ottoman_01":                   {"tint": Color(0.90, 0.80, 0.70), "rough": 0.93},
	"GothicCommode_01":             {"tint": Color(0.94, 0.84, 0.76), "rough": 0.76},
	"ClassicConsole_01":            {"tint": Color(0.95, 0.85, 0.76), "rough": 0.74},
	"vintage_grandfather_clock_01": {"tint": Color(0.94, 0.85, 0.76), "rough": 0.74},
	"potted_plant_04":              {"tint": Color(0.92, 0.86, 0.78), "rough": 0.92},
	"vintage_oil_lamp":             {"tint": Color(0.92, 0.84, 0.70), "rough": 0.36},
}


static func place_polyhaven(
	parent: Node3D,
	asset_id: String,
	target_size: Vector3,
	pos: Vector3,
	rot_y: float = 0.0,
	ageable_list: Array[Dictionary] = [],
	preserve_aspect: bool = false,
	cast_shadow: bool = true,
	overrides: Dictionary = {}
) -> Node3D:
	var path := "res://assets/models/polyhaven/%s/%s_1k.gltf" % [asset_id, asset_id]
	return _place_internal(parent, path, asset_id, target_size, pos, rot_y, ageable_list, overrides, preserve_aspect, cast_shadow, true)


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
	var is_ph := path.contains("/polyhaven/")
	return _place_internal(parent, path, glb_name, target_size, pos, rot_y, ageable_list, overrides, preserve_aspect, cast_shadow, is_ph)


static func _place_internal(
	parent: Node3D,
	path: String,
	asset_id: String,
	target_size: Vector3,
	pos: Vector3,
	rot_y: float,
	ageable_list: Array[Dictionary],
	overrides: Dictionary,
	preserve_aspect: bool,
	cast_shadow: bool,
	preserve_pbr: bool
) -> Node3D:
	var packed: PackedScene = _scene_cache.get(path, null)
	if packed == null:
		if not ResourceLoader.exists(path):
			push_warning("ModelKit: risorsa non trovata %s" % path)
			return Node3D.new()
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
	_apply_patina_recursive(inst, asset_id, ageable_list, overrides, mat_pool, cast_shadow, preserve_pbr)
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
	asset_id: String,
	ageable_list: Array[Dictionary],
	overrides: Dictionary,
	mat_pool: Dictionary,
	cast_shadow: bool,
	preserve_pbr: bool
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			var scount := mini(mi.mesh.get_surface_count(), mi.get_surface_override_material_count())
			for si in range(scount):
				var orig := mi.mesh.surface_get_material(si)
				var mname := ""
				if orig != null:
					mname = orig.resource_name
				var mapped := _resolve_material(asset_id, mname, orig, ageable_list, overrides, mat_pool, preserve_pbr)
				if mapped != null:
					mi.set_surface_override_material(si, mapped)
	for child in node.get_children():
		_apply_patina_recursive(child, asset_id, ageable_list, overrides, mat_pool, cast_shadow, preserve_pbr)


static func _resolve_material(
	asset_id: String,
	mname: String,
	orig: Material,
	ageable_list: Array[Dictionary],
	overrides: Dictionary,
	mat_pool: Dictionary,
	preserve_pbr: bool
) -> Material:
	if overrides.has(mname):
		return overrides[mname] as Material
	if overrides.has("*"):
		return overrides["*"] as Material

	var key := mname if not mname.is_empty() else "_anon"
	if mat_pool.has(key):
		return mat_pool[key] as Material

	# Per modelli Poly Haven: preserva le texture PBR reali armonizzando tinta calda e roughness opaca
	if preserve_pbr or (orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null):
		if orig is StandardMaterial3D:
			var dup := (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
			var lower_m := mname.to_lower()
			var is_glass := lower_m.contains("glass")
			var is_flame := lower_m.contains("flame")
			if is_glass:
				dup.set_meta(&"glossy_category", "glass")
				dup.roughness = 0.22
				dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				dup.albedo_color = Color(0.86, 0.78, 0.64, 0.24)
			elif is_flame:
				dup.emission_enabled = true
				dup.emission = Color(1.0, 0.66, 0.24)
				dup.emission_energy_multiplier = 0.85
				dup.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			else:
				var cfg: Dictionary = STYLE_HARMONY.get(asset_id, {})
				if not cfg.is_empty():
					var t: Color = cfg["tint"]
					var target_r: float = float(cfg["rough"])
					dup.albedo_color = Color(
						dup.albedo_color.r * t.r,
						dup.albedo_color.g * t.g,
						dup.albedo_color.b * t.b,
						dup.albedo_color.a
					)
					dup.roughness = target_r
				else:
					dup.roughness = maxf(dup.roughness, 0.84)
				# Patina polverosa scura e fredda nel 2056 (lum <= 0.14..0.18, rough >= 0.88) preservando le texture base
				var ph_hint: String = "walnut"
				var ph_cap: float = 0.21
				var is_dark_timber_ph: bool = asset_id.contains("wooden_bookshelf") or asset_id.contains("WoodenTable")
				if is_dark_timber_ph:
					ph_hint = "walnut"
					ph_cap = 0.42
					dup.set_meta(&"textured_dark_wood_2056", true)
				elif asset_id.contains("Ottoman") or asset_id.contains("side_table"):
					ph_hint = "slate" if asset_id.contains("Ottoman") else "walnut"
					ph_cap = 0.18
				elif asset_id.contains("sofa") or asset_id.contains("ArmChair"):
					ph_hint = "plum"
					ph_cap = 0.19
				elif asset_id.contains("GreenChair"):
					ph_hint = "moss"
					ph_cap = 0.18
				elif asset_id.contains("clock"):
					ph_hint = "walnut"
					ph_cap = 0.24
				var fut_override: Color = Color(0.36, 0.39, 0.45, dup.albedo_color.a) if is_dark_timber_ph else ModelMaterialAdapter.clamp_2056_color(dup.albedo_color, ph_hint, dup.albedo_texture != null, ph_cap)
				MeshKit.register_ageable(ageable_list, dup, Color(0.58, 0.66, 0.80), 0.14, fut_override)
			mat_pool[key] = dup
			return dup
		return orig

	var sm := StandardMaterial3D.new()
	var lower := mname.to_lower()
	var k_hint: String = "slate"
	if lower.contains("wooddark"):
		sm.albedo_color = Color(0.90, 0.84, 0.78)
		sm.albedo_texture = ProcTextures.wood_grain(Color(0.20, 0.12, 0.08), Color(0.11, 0.07, 0.04))
		sm.roughness = 0.88
		k_hint = "walnut"
	elif lower.contains("wood"):
		sm.albedo_color = Color(0.90, 0.84, 0.76)
		sm.albedo_texture = ProcTextures.wood_grain(Color(0.30, 0.19, 0.12), Color(0.18, 0.11, 0.07))
		sm.roughness = 0.86
		k_hint = "walnut"
	elif lower.contains("carpetwhite"):
		sm.albedo_color = Color(0.66, 0.60, 0.52)
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.66, 0.60, 0.52))
		sm.roughness = 0.94
		k_hint = "slate"
	elif lower.contains("carpetdarker"):
		sm.albedo_color = Color.WHITE
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.24, 0.10, 0.12))
		sm.roughness = 0.94
		k_hint = "plum"
	elif lower.contains("carpet"):
		sm.albedo_color = Color.WHITE
		sm.albedo_texture = ProcTextures.fabric_weave(Color(0.38, 0.13, 0.14))
		sm.roughness = 0.94
		k_hint = "plum"
	elif lower.contains("metaldark"):
		sm.albedo_color = Color(0.14, 0.14, 0.15)
		sm.roughness = 0.58
		sm.metallic = 0.58
		k_hint = "slate"
	elif lower.contains("metalmedium"):
		sm.albedo_color = Color(0.42, 0.36, 0.28)
		sm.roughness = 0.44
		sm.metallic = 0.52
		k_hint = "brass_aged"
	elif lower.contains("metal"):
		sm.albedo_color = Color(0.68, 0.52, 0.24)
		sm.roughness = 0.32
		sm.metallic = 0.78
		k_hint = "brass_aged"
	elif lower.contains("lamp"):
		sm.albedo_color = Color(0.76, 0.62, 0.42)
		sm.roughness = 0.88
		sm.emission_enabled = true
		sm.emission = Color(0.96, 0.68, 0.32)
		sm.emission_energy_multiplier = 0.55
		k_hint = "plum"
	elif lower.contains("plant"):
		sm.albedo_color = Color(0.18, 0.32, 0.17)
		sm.roughness = 0.90
		k_hint = "moss"
	elif lower.contains("glass"):
		sm.set_meta(&"glossy_category", "glass")
		sm.albedo_color = Color(0.18, 0.20, 0.22)
		sm.roughness = 0.24
		sm.metallic = 0.10
		k_hint = "slate"
	else:
		var base_col := Color(0.48, 0.40, 0.33)
		if orig is BaseMaterial3D:
			var oc := (orig as BaseMaterial3D).albedo_color
			base_col = oc.lerp(Color(0.40, 0.32, 0.25), 0.40)
		sm.albedo_color = base_col
		sm.roughness = 0.90

	var k_fut: Color = ModelMaterialAdapter.clamp_2056_color(sm.albedo_color, k_hint, sm.albedo_texture != null, 0.22)
	MeshKit.register_ageable(ageable_list, sm, Color(0.56, 0.65, 0.78), 0.12, k_fut)
	mat_pool[key] = sm
	return sm
