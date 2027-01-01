class_name NyxSolStyleApplier
extends RefCounted

## Applicatore automatico dello stile grafico definitivo Nyx & Sol (Uber-Shader opaco +
## cel-shading a 3 bande + retini Ben-Day in ombra profonda + contorni sottili a china #1A1514).
## Traversa automaticamente l'intera stanza e converte TUTTE le mesh opache in modo sistematico
## (senza patch manuali sui singoli mobili), lasciando separati solo vetri, fiamma, FX ed emissivi.

const SURFACE_SHADER_PATH := "res://shaders/nyx_sol_surface.gdshader"
const OUTLINE_SHADER_PATH := "res://shaders/nyx_sol_outline.gdshader"

const _EXCLUDED_SHADER_SUBSTRINGS: Array[String] = [
	"realistic_glass",
	"window_",
	"light_shaft",
	"volumetric_beam",
	"lamp_halo",
	"ground_mist",
	"rain_puddle",
	"rain_caustics",
	"curtain_sway",
	"botany_foliage",
	"echo_cat",
	"sol_coat",
	"nyx_coat",
	"cat_occluded_silhouette",
	"nyx_sol_surface",
	"nyx_sol_outline",
	"stylized_flame",
]

static var _surface_shader: Shader = null
static var _outline_shader: Shader = null
static var _shared_outline_mat: ShaderMaterial = null
static var _cat_outline_mat: ShaderMaterial = null


static func get_surface_shader() -> Shader:
	if _surface_shader == null:
		_surface_shader = load(SURFACE_SHADER_PATH) as Shader
	return _surface_shader


static func get_outline_material() -> ShaderMaterial:
	if _outline_shader == null:
		_outline_shader = load(OUTLINE_SHADER_PATH) as Shader
	if _shared_outline_mat == null and _outline_shader != null:
		_shared_outline_mat = ShaderMaterial.new()
		_shared_outline_mat.shader = _outline_shader
		_shared_outline_mat.set_shader_parameter("outline_color_1956", Color(0.102, 0.082, 0.078))
		_shared_outline_mat.set_shader_parameter("outline_color_2056", Color(0.068, 0.078, 0.106))
		_shared_outline_mat.set_shader_parameter("outline_width_px", 1.45)
		_shared_outline_mat.set_shader_parameter("min_world_extrude", 0.004)
		_shared_outline_mat.set_shader_parameter("max_world_extrude", 0.016)
	return _shared_outline_mat


static func get_cat_outline_material() -> ShaderMaterial:
	if _outline_shader == null:
		_outline_shader = load(OUTLINE_SHADER_PATH) as Shader
	if _cat_outline_mat == null and _outline_shader != null:
		_cat_outline_mat = ShaderMaterial.new()
		_cat_outline_mat.shader = _outline_shader
		_cat_outline_mat.set_shader_parameter("outline_color_1956", Color(0.102, 0.082, 0.078))
		_cat_outline_mat.set_shader_parameter("outline_color_2056", Color(0.068, 0.078, 0.106))
		_cat_outline_mat.set_shader_parameter("outline_width_px", 1.65)
		_cat_outline_mat.set_shader_parameter("min_world_extrude", 0.0035)
		_cat_outline_mat.set_shader_parameter("max_world_extrude", 0.013)
	return _cat_outline_mat


static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if v is float or v is int:
		return float(v)
	return fallback


static func apply_to_room(
	room: Node,
	room_extents: Vector3,
	ageable_list: Array[Dictionary] = [],
	shell_mats: Dictionary = {}
) -> Dictionary:
	var stats := {"converted_meshes": 0, "converted_materials": 0, "outlined_materials": 0, "skipped_materials": 0}
	if room == null or get_surface_shader() == null:
		return stats

	var shell_ids := {
		"floor": _mat_id(shell_mats.get("floor_mat")),
		"lower_wall": _mat_id(shell_mats.get("lower_wall_mat")),
		"upper_wall": _mat_id(shell_mats.get("upper_wall_mat")),
		"trim": _mat_id(shell_mats.get("trim_mat")),
	}
	var cache: Dictionary = {}
	var shell_remap: Dictionary = {}

	_walk_and_apply(room, room_extents, ageable_list, shell_ids, cache, shell_remap, stats)

	# Aggiorna i riferimenti di shell_mats cosi gli swap di texture 1956/2056 restano agganciati all'Uber-Shader
	for key in ["floor_mat", "lower_wall_mat", "upper_wall_mat", "trim_mat"]:
		var old_m: Material = shell_mats.get(key) as Material
		if old_m != null and shell_remap.has(old_m.get_instance_id()):
			shell_mats[key] = shell_remap[old_m.get_instance_id()]

	stats["converted_materials"] = cache.size()
	return stats


static func _mat_id(m: Variant) -> int:
	if m is Material:
		return (m as Material).get_instance_id()
	return 0


static func _walk_and_apply(
	node: Node,
	room_extents: Vector3,
	ageable_list: Array[Dictionary],
	shell_ids: Dictionary,
	cache: Dictionary,
	shell_remap: Dictionary,
	stats: Dictionary
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if not mi.has_meta(&"is_contact_shadow") and not mi.has_meta(&"is_ao_decal"):
			var touched := false
			var is_rug_node: bool = mi.has_meta(&"is_rug")
			var skip_dust_node: bool = mi.has_meta(&"skip_dust_2056")
			var flat_mesh: bool = _is_flat_or_thin_mesh(mi)

			if mi.material_override != null:
				var converted := _convert_material(
					mi.material_override,
					room_extents,
					ageable_list,
					shell_ids,
					cache,
					shell_remap,
					is_rug_node,
					skip_dust_node,
					flat_mesh,
					stats
				)
				if converted != null:
					mi.material_override = converted
					touched = true
			elif mi.mesh != null:
				var scount: int = mini(mi.mesh.get_surface_count(), mi.get_surface_override_material_count())
				for si in range(scount):
					var src: Material = mi.get_surface_override_material(si)
					if src == null:
						src = mi.mesh.surface_get_material(si)
					if src != null:
						var converted_s := _convert_material(
							src,
							room_extents,
							ageable_list,
							shell_ids,
							cache,
							shell_remap,
							is_rug_node,
							skip_dust_node,
							flat_mesh,
							stats
						)
						if converted_s != null:
							mi.set_surface_override_material(si, converted_s)
							touched = true
			if touched:
				stats["converted_meshes"] = int(stats["converted_meshes"]) + 1
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if not mmi.has_meta(&"is_contact_shadow") and not mmi.has_meta(&"is_ao_decal") and not mmi.has_meta(&"skip_nyx_sol_style"):
			var src_mm: Material = mmi.material_override
			if src_mm == null and mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.mesh.get_surface_count() > 0:
				src_mm = mmi.multimesh.mesh.surface_get_material(0)
			if src_mm != null:
				var flat_mm: bool = mmi.has_meta(&"no_outline")
				var converted_mm := _convert_material(
					src_mm,
					room_extents,
					ageable_list,
					shell_ids,
					cache,
					shell_remap,
					false,
					mmi.has_meta(&"skip_dust_2056"),
					flat_mm,
					stats
				)
				if converted_mm != null:
					mmi.material_override = converted_mm
					stats["converted_meshes"] = int(stats["converted_meshes"]) + 1

	for child in node.get_children():
		_walk_and_apply(child, room_extents, ageable_list, shell_ids, cache, shell_remap, stats)


static func _is_flat_or_thin_mesh(mi: MeshInstance3D) -> bool:
	if mi.mesh == null:
		return true
	if mi.mesh is PlaneMesh or mi.mesh is QuadMesh:
		return true
	var aabb := mi.mesh.get_aabb()
	var s := Vector3(
		absf(aabb.size.x * mi.scale.x),
		absf(aabb.size.y * mi.scale.y),
		absf(aabb.size.z * mi.scale.z)
	)
	var min_dim: float = minf(s.x, minf(s.y, s.z))
	return min_dim < 0.012


static func _should_keep_separate(mat: Material) -> bool:
	if mat == null:
		return true
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
		if std.albedo_color.a < 0.96:
			return true
		if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			return true
		if std.emission_enabled and std.emission_energy_multiplier > 0.12:
			return true
		return false
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null:
			return true
		var spath: String = sm.shader.resource_path.to_lower()
		# Converte anche eventuali materiali shell/diorama legacy gia creati da SceneryKit
		if spath.ends_with("stylized_diorama.gdshader"):
			return false
		for excl in _EXCLUDED_SHADER_SUBSTRINGS:
			if spath.contains(excl):
				return true
		return true
	return true


static func _convert_material(
	source: Material,
	room_extents: Vector3,
	ageable_list: Array[Dictionary],
	shell_ids: Dictionary,
	cache: Dictionary,
	shell_remap: Dictionary,
	is_rug_node: bool,
	skip_dust_node: bool,
	flat_mesh: bool,
	stats: Dictionary
) -> ShaderMaterial:
	if _should_keep_separate(source):
		stats["skipped_materials"] = int(stats["skipped_materials"]) + 1
		return null

	var src_id: int = source.get_instance_id()
	var is_floor_mat: bool = (src_id == int(shell_ids["floor"]))
	var is_wall_mat: bool = (src_id == int(shell_ids["lower_wall"]) or src_id == int(shell_ids["upper_wall"]))
	var is_trim_mat: bool = (src_id == int(shell_ids["trim"]))

	if source is ShaderMaterial:
		var legacy_sm := source as ShaderMaterial
		if _as_float(legacy_sm.get_shader_parameter("is_floor"), 0.0) > 0.5:
			is_floor_mat = true
		if _as_float(legacy_sm.get_shader_parameter("is_rug"), 0.0) > 0.5:
			is_rug_node = true

	var wants_outline: bool = (not is_floor_mat) and (not is_wall_mat) and (not is_rug_node) and (not flat_mesh)
	var arch_edges: bool = is_floor_mat or is_wall_mat

	var cache_key := "%d_%d_%d_%d_%d" % [
		src_id,
		1 if wants_outline else 0,
		1 if is_rug_node else 0,
		1 if skip_dust_node else 0,
		1 if arch_edges else 0,
	]
	if cache.has(cache_key):
		return cache[cache_key] as ShaderMaterial

	var out := ShaderMaterial.new()
	out.shader = get_surface_shader()
	out.set_shader_parameter("room_half_extents", room_extents)
	out.set_shader_parameter("is_floor", 1.0 if is_floor_mat else 0.0)
	out.set_shader_parameter("is_wall", 1.0 if is_wall_mat else 0.0)
	out.set_shader_parameter("is_rug", 1.0 if is_rug_node else 0.0)
	out.set_shader_parameter("arch_edge_strength", 0.80 if arch_edges else 0.0)
	out.set_shader_parameter("dado_height", 1.24)
	out.set_shader_parameter("dust_moss_strength", 0.0 if (skip_dust_node or is_wall_mat) else (0.28 if is_trim_mat else 0.72))
	out.set_shader_parameter("rim_strength", 0.0)

	if source is StandardMaterial3D:
		var std := source as StandardMaterial3D
		out.set_shader_parameter("albedo_color", std.albedo_color)
		out.set_shader_parameter("uv_scale", Vector2(std.uv1_scale.x, std.uv1_scale.y))
		if std.albedo_texture != null:
			out.set_shader_parameter("albedo_texture", std.albedo_texture)
			out.set_shader_parameter("texture_strength", 1.0)
		else:
			out.set_shader_parameter("texture_strength", 0.0)
		if std.normal_enabled and std.normal_texture != null:
			out.set_shader_parameter("normal_texture", std.normal_texture)
			out.set_shader_parameter("has_normal_tex", 1.0)
			out.set_shader_parameter("normal_strength", clampf(std.normal_scale * 0.16, 0.04, 0.10))
		if std.ao_enabled and std.ao_texture != null:
			out.set_shader_parameter("ao_texture", std.ao_texture)
			out.set_shader_parameter("has_ao_tex", 1.0)
			out.set_shader_parameter("ao_strength", clampf(std.ao_light_affect * 0.25, 0.06, 0.18))
		if not ageable_list.is_empty():
			MeshKit.link_ageable_shader(ageable_list, std, out)
	elif source is ShaderMaterial:
		var old_sm := source as ShaderMaterial
		var col_v: Variant = old_sm.get_shader_parameter("albedo_color")
		out.set_shader_parameter("albedo_color", col_v if col_v is Color else Color.WHITE)
		var uv_v: Variant = old_sm.get_shader_parameter("uv_scale")
		out.set_shader_parameter("uv_scale", uv_v if uv_v is Vector2 else Vector2.ONE)
		var tex_v: Variant = old_sm.get_shader_parameter("albedo_texture")
		var tex_s_v: Variant = old_sm.get_shader_parameter("texture_strength")
		if tex_v is Texture2D:
			out.set_shader_parameter("albedo_texture", tex_v)
			out.set_shader_parameter("texture_strength", _as_float(tex_s_v, 1.0))
		else:
			out.set_shader_parameter("texture_strength", 0.0)
		var norm_v: Variant = old_sm.get_shader_parameter("normal_texture")
		var has_n_v: Variant = old_sm.get_shader_parameter("has_normal_tex")
		if norm_v is Texture2D and _as_float(has_n_v, 0.0) > 0.5:
			out.set_shader_parameter("normal_texture", norm_v)
			out.set_shader_parameter("has_normal_tex", 1.0)
			out.set_shader_parameter("normal_strength", 0.08)
		var ao_v: Variant = old_sm.get_shader_parameter("ao_texture")
		var has_ao_v: Variant = old_sm.get_shader_parameter("has_ao_tex")
		if ao_v is Texture2D and _as_float(has_ao_v, 0.0) > 0.5:
			out.set_shader_parameter("ao_texture", ao_v)
			out.set_shader_parameter("has_ao_tex", 1.0)
			out.set_shader_parameter("ao_strength", 0.16)
		# Riallinea anche le entry ageable che puntavano al vecchio ShaderMaterial della shell
		for entry in ageable_list:
			if entry.get("shader_mat") == old_sm:
				entry["shader_mat"] = out

	if wants_outline:
		out.next_pass = get_outline_material()
		stats["outlined_materials"] = int(stats["outlined_materials"]) + 1

	cache[cache_key] = out
	if is_floor_mat or is_wall_mat or is_trim_mat:
		shell_remap[src_id] = out
	return out
