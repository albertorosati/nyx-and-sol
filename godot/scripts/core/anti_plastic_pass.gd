class_name AntiPlasticPass
extends RefCounted

## Pass globale "Zero Plastica" (disciplina matte / stop-motion diorama):
## 1) Applica una whitelist stretta delle sole 5 categorie lucide/emissive consentite
##    (glass, water, piano_lacquer, metal, cat_eyes/FX unshaded).
## 2) Impone a tutte le altre superfici opache parametri fisici opachi/vellutati
##    (metallic = 0.0, clearcoat OFF, metallic_specular <= 0.28, roughness >= 0.68, micro-grana).
## 3) Calibra i pigmenti in HSV (0.055 <= V <= 0.76, S <= 0.54/0.62) mantenendo intatti i bordi #0b0c10.
## 4) Sincronizza ageable_materials cosi apply_ageable() preserva la resa opaca sia nel 1956 sia nel 2056.
## 5) Fornisce audit_room() per la verifica automatica (--audit-materials / --verify-playthrough).

const CLASS_FABRIC: int = 0
const CLASS_MINERAL: int = 1
const CLASS_WOOD: int = 2

const WHITELIST_CATS: Array[String] = [
	"glass",
	"water",
	"piano_lacquer",
	"metal",
	"cat_eyes",
]

const EXEMPT_SHADERS: Array[String] = [
	"realistic_glass.gdshader",
	"rain_puddle.gdshader",
	"window_glass.gdshader",
	"window_vista.gdshader",
	"window_glass_overlay.gdshader",
	"window_world.gdshader",
	"window_gobo.gdshader",
	"echo_cat.gdshader",
	"spectral_ghost.gdshader",
	"cat_occluded_silhouette.gdshader",
	"light_shaft.gdshader",
	"volumetric_beam.gdshader",
	"lamp_halo.gdshader",
	"ground_mist.gdshader",
	"meow_ripple.gdshader",
	"time_ripple.gdshader",
	"curtain_sway.gdshader",
]


static func apply(root: Node, era: int = 0, ageable_list: Array[Dictionary] = []) -> void:
	if root == null:
		return
	var entry_by_mat_id: Dictionary = {}
	var entry_by_shader_id: Dictionary = {}
	for entry in ageable_list:
		var m: Material = entry.get("mat") as Material
		if m != null:
			entry_by_mat_id[m.get_instance_id()] = entry
		var sm: ShaderMaterial = entry.get("shader_mat") as ShaderMaterial
		if sm != null:
			entry_by_shader_id[sm.get_instance_id()] = entry

	var seen_mats: Dictionary = {}
	var dup_cache: Dictionary = {}
	_process_node_recursive(root, era, ageable_list, entry_by_mat_id, entry_by_shader_id, seen_mats, dup_cache)

	for entry in ageable_list:
		_calibrate_ageable_entry(entry)


static func _process_node_recursive(
	node: Node,
	era: int,
	ageable_list: Array[Dictionary],
	entry_by_mat_id: Dictionary,
	entry_by_shader_id: Dictionary,
	seen_mats: Dictionary,
	dup_cache: Dictionary
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null:
			var processed_ov: Material = _process_material_slot(mi, -1, mi.material_override, era, ageable_list, entry_by_mat_id, entry_by_shader_id, seen_mats, dup_cache)
			if processed_ov != null and processed_ov != mi.material_override:
				mi.material_override = processed_ov
		if mi.mesh != null:
			var scount: int = mi.mesh.get_surface_count()
			var ocount: int = mi.get_surface_override_material_count()
			for si in range(scount):
				var ov_mat: Material = mi.get_surface_override_material(si) if si < ocount else null
				var base_mat: Material = ov_mat if ov_mat != null else mi.mesh.surface_get_material(si)
				if base_mat == null:
					continue
				var out_mat: Material = _process_material_slot(mi, si, base_mat, era, ageable_list, entry_by_mat_id, entry_by_shader_id, seen_mats, dup_cache)
				if out_mat != null and si < ocount and (ov_mat == null or out_mat != ov_mat):
					mi.set_surface_override_material(si, out_mat)
	for child in node.get_children():
		_process_node_recursive(child, era, ageable_list, entry_by_mat_id, entry_by_shader_id, seen_mats, dup_cache)


static func _process_material_slot(
	mi: MeshInstance3D,
	surface_idx: int,
	mat: Material,
	era: int,
	ageable_list: Array[Dictionary],
	entry_by_mat_id: Dictionary,
	entry_by_shader_id: Dictionary,
	seen_mats: Dictionary,
	dup_cache: Dictionary
) -> Material:
	if mat == null:
		return null
	var orig_id: int = mat.get_instance_id()
	# Se il materiale proviene direttamente dalla mesh della risorsa (non ancora override), duplica una volta sola
	if surface_idx >= 0 and surface_idx < mi.get_surface_override_material_count() and mi.get_surface_override_material(surface_idx) == null:
		if dup_cache.has(orig_id):
			mat = dup_cache[orig_id] as Material
		else:
			var dup: Material = mat.duplicate() as Material
			if dup != null:
				dup_cache[orig_id] = dup
				if entry_by_mat_id.has(orig_id):
					var e_old: Dictionary = entry_by_mat_id[orig_id] as Dictionary
					e_old["mat"] = dup
					entry_by_mat_id[dup.get_instance_id()] = e_old
				mat = dup
	var mid: int = mat.get_instance_id()
	if seen_mats.has(mid):
		return mat
	seen_mats[mid] = true

	var hint_text: String = _collect_hint_text(mi, mat)
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		_calibrate_standard_mat(std, hint_text, era, mi.has_meta(&"is_rug"))
	elif mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		_calibrate_shader_mat(sm, hint_text, era, mi.has_meta(&"is_rug"))

	if entry_by_mat_id.has(mid):
		_calibrate_ageable_entry(entry_by_mat_id[mid] as Dictionary)
	elif entry_by_shader_id.has(mid):
		_calibrate_ageable_entry(entry_by_shader_id[mid] as Dictionary)

	return mat


static func _collect_hint_text(mi: MeshInstance3D, mat: Material) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if not mi.name.is_empty():
		parts.append(mi.name.to_lower())
	var parent_n: Node = mi.get_parent()
	if parent_n != null and not parent_n.name.is_empty():
		parts.append(parent_n.name.to_lower())
	if not mat.resource_name.is_empty():
		parts.append(mat.resource_name.to_lower())
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if std.albedo_texture != null and not std.albedo_texture.resource_path.is_empty():
			parts.append(std.albedo_texture.resource_path.to_lower())
	if mi.has_meta(&"is_rug"):
		parts.append("rug")
	if mi.has_meta(&"skip_dust_2056"):
		parts.append("skip_dust")
	return " ".join(parts)


static func _get_glossy_category(mat: Material, hint_text: String) -> String:
	if mat.has_meta(&"glossy_category"):
		var tag: String = String(mat.get_meta(&"glossy_category", ""))
		if WHITELIST_CATS.has(tag):
			return tag
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader != null:
			var spath: String = sm.shader.resource_path
			for ex in EXEMPT_SHADERS:
				if spath.ends_with(ex):
					if spath.ends_with("realistic_glass.gdshader") or spath.ends_with("window_glass.gdshader"):
						return "glass"
					if spath.ends_with("rain_puddle.gdshader"):
						return "water"
					return "fx"
	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			return "fx"
		if std.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			return "fx"
		if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and std.depth_draw_mode == BaseMaterial3D.DEPTH_DRAW_DISABLED:
			return "fx"
		if std.emission_enabled and std.emission_energy_multiplier >= 0.72 and std.metallic < 0.25 and std.roughness <= 0.45:
			return "fx"
		if (std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and std.roughness <= 0.26) or hint_text.contains("glass") or hint_text.contains("shard"):
			return "glass"
		if hint_text.contains("water") or hint_text.contains("puddle"):
			return "water"
		if std.clearcoat_enabled and (hint_text.contains("eye") or hint_text.contains("cornea")):
			return "cat_eyes"
		if std.clearcoat_enabled and std.albedo_color.get_luminance() < 0.08:
			return "piano_lacquer"
		if std.metallic >= 0.48:
			return "metal"
	return ""


static func _classify_matte_surface(std: StandardMaterial3D, hint_text: String, is_rug: bool) -> int:
	if is_rug or std.has_meta(&"preserve_rug_tint_2056") or float(std.get_meta(&"velvet_strength", 0.0)) > 0.01 or std.backlight_enabled:
		return CLASS_FABRIC
	for kw in ["rug", "carpet", "velvet", "fabric", "cloth", "curtain", "cushion", "pillow", "sofa", "chair", "ottoman", "plush", "yarn", "wool", "paper", "sheet", "book", "page", "cardboard", "box", "leather", "leaf", "foliage", "fern", "moss", "ivy"]:
		if hint_text.contains(kw):
			return CLASS_FABRIC
	if std.has_meta(&"textured_wall_2056"):
		return CLASS_MINERAL
	for kw in ["wall", "wallpaper", "plaster", "brick", "stone", "tile", "ceramic", "porcelain", "terracotta", "pot", "vase", "plate", "bowl", "cup", "sink", "mortar", "marble", "ivory", "dado"]:
		if hint_text.contains(kw):
			return CLASS_MINERAL
	return CLASS_WOOD


static func _is_hero_wood_or_leather(hint_text: String) -> bool:
	if hint_text.contains("floor") or hint_text.contains("parquet") or hint_text.contains("wall") or hint_text.contains("wallpaper") or hint_text.contains("rug") or hint_text.contains("carpet") or hint_text.contains("curtain"):
		return false
	for kw in ["chest", "baule", "desk", "table", "bookshelf", "bookcase", "shelf", "island", "sink", "mantel", "chimney", "chair", "armchair", "sofa", "stool", "bench", "drawer", "cabinet", "console", "wood", "walnut", "mahog", "oak", "leather", "clock", "piano", "door"]:
		if hint_text.contains(kw):
			return true
	return false


static func _is_cutout_border_color(c: Color) -> bool:
	return c.r <= 0.068 and c.g <= 0.072 and c.b <= 0.088


static func _calibrate_pigment_color(c: Color, allow_high_sat: bool = false, preserve_cutout_border: bool = true) -> Color:
	if preserve_cutout_border and _is_cutout_border_color(c):
		return c
	var h: float = c.h
	var s: float = c.s
	var v: float = c.v
	var max_s: float = 0.62 if allow_high_sat else 0.54
	var clamped_s: float = clampf(s, 0.0, max_s)
	var clamped_v: float = clampf(v, 0.055, 0.76)
	var out_c: Color = Color.from_hsv(h, clamped_s, clamped_v, c.a)
	return Color(
		clampf(out_c.r, 0.0, 0.76),
		clampf(out_c.g, 0.0, 0.76),
		clampf(out_c.b, 0.0, 0.76),
		c.a
	)


static func _calibrate_standard_mat(std: StandardMaterial3D, hint_text: String, era: int, is_rug: bool) -> void:
	if std == null:
		return
	var cat: String = _get_glossy_category(std, hint_text)
	if cat == "fx" or cat == "glass" or cat == "water" or cat == "cat_eyes":
		if (cat == "glass" or cat == "water" or cat == "cat_eyes") and not std.has_meta(&"glossy_category"):
			std.set_meta(&"glossy_category", cat)
		return
	if cat == "piano_lacquer":
		std.set_meta(&"glossy_category", "piano_lacquer")
		std.metallic = minf(std.metallic, 0.08)
		std.metallic_specular = clampf(std.metallic_specular, 0.42, 0.65)
		return
	if cat == "metal":
		std.set_meta(&"glossy_category", "metal")
		std.clearcoat_enabled = false
		if era == 1:
			std.metallic = clampf(std.metallic, 0.42, 0.58)
			std.roughness = clampf(std.roughness, 0.55, 0.70)
			std.metallic_specular = clampf(std.metallic_specular, 0.25, 0.42)
		else:
			std.metallic = clampf(maxf(std.metallic, 0.78), 0.78, 0.94)
			std.roughness = clampf(std.roughness, 0.28, 0.44)
			std.metallic_specular = clampf(std.metallic_specular, 0.45, 0.62)
		return

	# Tutte le altre superfici opache (~90% della scena): disciplina opaca stop-motion
	std.clearcoat_enabled = false
	std.metallic = 0.0

	var mat_class: int = _classify_matte_surface(std, hint_text, is_rug)
	var allow_sat: bool = hint_text.contains("yarn") or hint_text.contains("leaf") or hint_text.contains("foliage") or hint_text.contains("fern") or hint_text.contains("plant")
	if not _is_cutout_border_color(std.albedo_color):
		std.albedo_color = _calibrate_pigment_color(std.albedo_color, allow_sat, true)

	match mat_class:
		CLASS_FABRIC:
			var is_upholstery: bool = hint_text.contains("sofa") or hint_text.contains("armchair") or hint_text.contains("chair") or hint_text.contains("leather") or hint_text.contains("ottoman")
			std.metallic_specular = clampf(std.metallic_specular if std.metallic_specular <= (0.10 if is_upholstery else 0.08) else (0.09 if is_upholstery else 0.05), 0.04, 0.10 if is_upholstery else 0.08)
			var is_linen: bool = hint_text.contains("linen") or hint_text.contains("curtain") or hint_text.contains("cloth") or hint_text.contains("lamp") or hint_text.contains("shade") or hint_text.contains("sheet") or hint_text.contains("paper")
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.linen_roughness() if is_linen else (ProcTextures.rug_weave_roughness() if is_rug else ProcTextures.textile_roughness())
			std.roughness = 1.0 if std.roughness_texture != null else clampf(maxf(std.roughness, 0.84 if is_upholstery else 0.92), 0.84 if is_upholstery else 0.92, 0.90 if is_upholstery else 0.98)
			std.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			if not std.backlight_enabled and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				std.rim_enabled = true
				std.rim = clampf(std.rim if std.rim > 0.05 else 0.16, 0.14, 0.22)
				std.rim_tint = 0.85
			if not std.normal_enabled and std.normal_texture == null and not is_rug:
				std.normal_enabled = true
				std.normal_texture = ProcTextures.linen_normal() if is_linen else ProcTextures.velvet_normal()
				std.normal_scale = 0.36 if is_linen else 0.30
		CLASS_MINERAL:
			std.metallic_specular = 0.14
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.plaster_grain_roughness()
			std.roughness = 1.0 if std.roughness_texture != null else clampf(maxf(std.roughness, 0.84), 0.84, 0.96)
			if not std.normal_enabled and std.normal_texture == null:
				std.normal_enabled = true
				std.normal_texture = ProcTextures.plaster_grain_normal()
				std.normal_scale = 0.48
		_:
			# Legno & parquet: metallic_specular <= 0.18 e roughness satinata/opaca 0.74-0.86 (zero effetto specchio)
			std.metallic_specular = 0.18
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.wood_wear_roughness()
			if std.roughness_texture != null:
				std.roughness = 1.0
			else:
				var min_w: float = 0.82 if era == 1 else 0.74
				var max_w: float = 0.92 if era == 1 else 0.86
				std.roughness = clampf(maxf(std.roughness, min_w), min_w, max_w)
			if not std.normal_enabled and std.normal_texture == null and not _is_cutout_border_color(std.albedo_color):
				std.normal_enabled = true
				std.normal_texture = ProcTextures.wood_walnut_normal()
				std.normal_scale = 0.34
			if _is_hero_wood_or_leather(hint_text) and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not _is_cutout_border_color(std.albedo_color):
				std.rim_enabled = true
				std.rim = clampf(std.rim if std.rim > 0.05 else 0.10, 0.08, 0.12)
				std.rim_tint = 0.90

	if mat_class == CLASS_FABRIC and hint_text.contains("leather") and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		std.rim_enabled = true
		std.rim = clampf(std.rim if std.rim > 0.05 else 0.11, 0.08, 0.12)
		std.rim_tint = 0.90

	var wants_patina: bool = (
		(mat_class == CLASS_MINERAL or mat_class == CLASS_WOOD or hint_text.contains("leather"))
		and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and not std.detail_enabled
		and std.detail_albedo == null
		and (std.albedo_texture == null or _is_hero_wood_or_leather(hint_text))
	)
	if wants_patina and not _is_cutout_border_color(std.albedo_color):
		std.detail_enabled = true
		std.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		std.detail_albedo = ProcTextures.painterly_detail_albedo()


static func _calibrate_shader_mat(sm: ShaderMaterial, hint_text: String, era: int, is_rug: bool) -> void:
	if sm == null or sm.shader == null:
		return
	var spath: String = sm.shader.resource_path
	if spath.ends_with("stylized_diorama.gdshader"):
		var cur_col_v: Variant = sm.get_shader_parameter("albedo_color")
		if cur_col_v is Color:
			var cur_col: Color = cur_col_v as Color
			var allow_sat: bool = hint_text.contains("yarn") or hint_text.contains("plant")
			sm.set_shader_parameter("albedo_color", _calibrate_pigment_color(cur_col, allow_sat, true))
		var cur_r_v: Variant = sm.get_shader_parameter("roughness_value")
		var cur_r: float = float(cur_r_v) if cur_r_v != null else 0.88
		var has_rt_v: Variant = sm.get_shader_parameter("has_roughness_tex")
		var has_rt: bool = float(has_rt_v if has_rt_v != null else 0.0) >= 0.5
		if is_rug:
			sm.set_shader_parameter("is_rug", 1.0)
			sm.set_shader_parameter("roughness_value", 1.0)
			if not has_rt:
				sm.set_shader_parameter("roughness_texture", ProcTextures.rug_weave_roughness())
				sm.set_shader_parameter("has_roughness_tex", 1.0)
				has_rt = true
		else:
			var min_r: float = 0.84 if era == 1 else 0.70
			sm.set_shader_parameter("roughness_value", 1.0 if has_rt else clampf(maxf(cur_r, min_r), min_r, 1.0))
		if not has_rt:
			var is_floor_v: Variant = sm.get_shader_parameter("is_floor")
			if float(is_floor_v if is_floor_v != null else 0.0) < 0.5:
				var rtex: Texture2D = ProcTextures.rug_weave_roughness() if is_rug else (ProcTextures.plaster_grain_roughness() if hint_text.contains("wall") else ProcTextures.wood_wear_roughness())
				sm.set_shader_parameter("roughness_texture", rtex)
				sm.set_shader_parameter("has_roughness_tex", 1.0)
				sm.set_shader_parameter("roughness_value", 1.0)
	elif spath.ends_with("botany_foliage.gdshader"):
		sm.set_shader_parameter("roughness_val", 0.90)


static func _calibrate_ageable_entry(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var m: Material = entry.get("mat") as Material
	var is_exempt: bool = false
	var is_metal: bool = false
	var is_lacquer: bool = false
	var is_fabric: bool = false
	var allow_sat: bool = false
	if m != null:
		var cat: String = String(m.get_meta(&"glossy_category", ""))
		if cat == "glass" or cat == "water" or cat == "cat_eyes" or cat == "fx":
			is_exempt = true
		elif cat == "metal":
			is_metal = true
		elif cat == "piano_lacquer":
			is_lacquer = true
		if m is StandardMaterial3D:
			var std := m as StandardMaterial3D
			if std.clearcoat_enabled:
				is_lacquer = true
			if std.metallic >= 0.48:
				is_metal = true
			if std.has_meta(&"preserve_rug_tint_2056") or float(std.get_meta(&"velvet_strength", 0.0)) > 0.01 or std.backlight_enabled:
				is_fabric = true
	if is_exempt:
		return

	var has_rtex: bool = false
	if m is StandardMaterial3D and (m as StandardMaterial3D).roughness_texture != null:
		has_rtex = true
	var pcol: Color = entry.get("past_color", Color(0.5, 0.5, 0.5)) as Color
	var fcol: Color = entry.get("future_color", Color(0.18, 0.20, 0.24)) as Color
	if not is_metal and not is_lacquer:
		entry["past_color"] = _calibrate_pigment_color(pcol, allow_sat, true)
		entry["future_color"] = _calibrate_pigment_color(fcol, allow_sat, true)
		entry["past_metallic"] = 0.0
		entry["future_metallic"] = 0.0
		var pr: float = float(entry.get("past_rough", 0.84))
		var fr: float = float(entry.get("future_rough", 0.90))
		if has_rtex:
			entry["past_rough"] = 1.0
			entry["future_rough"] = 1.0
		elif is_fabric:
			entry["past_rough"] = clampf(maxf(pr, 0.92), 0.92, 0.98)
			entry["future_rough"] = clampf(maxf(fr, 0.93), 0.93, 0.98)
		else:
			entry["past_rough"] = clampf(maxf(pr, 0.70), 0.70, 0.98)
			entry["future_rough"] = clampf(maxf(fr, 0.84), 0.84, 0.98)
	elif is_metal:
		var pm: float = float(entry.get("past_metallic", 0.84))
		var fm: float = float(entry.get("future_metallic", 0.52))
		entry["past_metallic"] = clampf(maxf(pm, 0.78), 0.78, 0.94)
		entry["future_metallic"] = clampf(minf(fm, 0.58), 0.42, 0.58)
		entry["past_rough"] = clampf(float(entry.get("past_rough", 0.34)), 0.28, 0.44)
		entry["future_rough"] = clampf(float(entry.get("future_rough", 0.60)), 0.55, 0.70)


static func audit_room(root: Node, era: int = 0, extra_nodes: Array = []) -> Array[String]:
	var violations: Array[String] = []
	var nodes_to_scan: Array[Node] = []
	if root != null:
		nodes_to_scan.append(root)
	for ex in extra_nodes:
		if ex is Node:
			nodes_to_scan.append(ex as Node)

	for start_n in nodes_to_scan:
		_audit_node_recursive(start_n, era, violations)
	return violations


static func _audit_node_recursive(node: Node, era: int, violations: Array[String]) -> void:
	if node == null:
		return
	if node is Light3D:
		var li := node as Light3D
		if li.has_meta(&"is_physical_source"):
			if li.light_specular > 0.60:
				violations.append("Luce fisica '%s' speculare troppo alto (%.2f > 0.60)" % [li.name, li.light_specular])
		else:
			if li.light_specular > 0.001:
				violations.append("Luce fill/rimbalzo '%s' ha light_specular=%.2f (atteso 0.0)" % [li.name, li.light_specular])
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null:
			_audit_material_instance(mi, mi.material_override, "override", era, violations)
		if mi.mesh != null:
			var scount: int = mi.mesh.get_surface_count()
			var ocount: int = mi.get_surface_override_material_count()
			for si in range(scount):
				var smat: Material = mi.get_surface_override_material(si) if si < ocount else null
				if smat == null:
					smat = mi.mesh.surface_get_material(si)
				if smat != null:
					_audit_material_instance(mi, smat, "surf_%d" % si, era, violations)
	for child in node.get_children():
		_audit_node_recursive(child, era, violations)


static func _audit_material_instance(
	mi: MeshInstance3D,
	mat: Material,
	slot_label: String,
	era: int,
	violations: Array[String]
) -> void:
	if mat == null:
		return
	var hint_text: String = _collect_hint_text(mi, mat)
	var cat: String = _get_glossy_category(mat, hint_text)
	var is_whitelisted: bool = WHITELIST_CATS.has(cat) or cat == "fx"
	var label: String = "%s[%s]" % [mi.name, slot_label]

	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if is_whitelisted:
			return
		if std.clearcoat_enabled:
			violations.append("%s (%s): clearcoat_enabled=true su superficie non whitelisted" % [label, "2056" if era == 1 else "1956"])
		if std.metallic > 0.10:
			violations.append("%s: metallic=%.2f > 0.10 su superficie non metallica" % [label, std.metallic])
		if std.metallic_specular > 0.32:
			violations.append("%s: metallic_specular=%.2f > 0.32" % [label, std.metallic_specular])
		if std.roughness < 0.62:
			violations.append("%s: roughness=%.2f < 0.62" % [label, std.roughness])
		if not _is_cutout_border_color(std.albedo_color) and std.albedo_color.v > 0.80:
			violations.append("%s: albedo HSV V=%.2f > 0.80" % [label, std.albedo_color.v])
	elif mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null or is_whitelisted:
			return
		var spath: String = sm.shader.resource_path
		if spath.ends_with("stylized_diorama.gdshader"):
			var c_v: Variant = sm.get_shader_parameter("albedo_color")
			if c_v is Color:
				var c: Color = c_v as Color
				if not _is_cutout_border_color(c) and c.v > 0.80:
					violations.append("%s (diorama shader): albedo HSV V=%.2f > 0.80" % [label, c.v])
			var r_v: Variant = sm.get_shader_parameter("roughness_value")
			if r_v != null and float(r_v) < 0.62:
				violations.append("%s (diorama shader): roughness_value=%.2f < 0.62" % [label, float(r_v)])
		elif spath.ends_with("botany_foliage.gdshader"):
			var rv_v: Variant = sm.get_shader_parameter("roughness_val")
			if rv_v != null and float(rv_v) < 0.62:
				violations.append("%s (botany shader): roughness_val=%.2f < 0.62" % [label, float(rv_v)])


# =============================================================================
# PASS 3/4: ANCORAGGIO FISICO UNIVERSALE (CONTACT SHADOWS AABB + WALL-BACKING AO)
# =============================================================================

static var _wall_backing_ao_tex: GradientTexture2D = null


static func _get_wall_backing_ao_texture() -> GradientTexture2D:
	if _wall_backing_ao_tex != null:
		return _wall_backing_ao_tex
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(0.051, 0.067, 0.094, 0.36),
		Color(0.051, 0.067, 0.094, 0.20),
		Color(0.051, 0.067, 0.094, 0.06),
		Color(0.051, 0.067, 0.094, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_wall_backing_ao_tex = tex
	return _wall_backing_ao_tex


static func apply_auto_contact_shadows(
	room_root: Node3D,
	room_w: float,
	room_d: float,
	contact_shadow_mats: Array[Dictionary] = []
) -> int:
	if room_root == null:
		return 0
	var existing_shadows: Array[Dictionary] = []
	var rug_rects: Array[Rect2] = []
	var candidates: Array[Dictionary] = []
	var hw: float = room_w * 0.5
	var hd: float = room_d * 0.5

	_collect_grounding_info(room_root, Transform3D.IDENTITY, room_root, existing_shadows, rug_rects)
	_collect_furniture_candidates(room_root, Transform3D.IDENTITY, room_root, hw, hd, candidates)

	var placed: int = 0
	var containers: Dictionary = {}
	for cand in candidates:
		var cx: float = float(cand["cx"])
		var cz: float = float(cand["cz"])
		var sx: float = float(cand["sx"])
		var sz: float = float(cand["sz"])
		var max_y: float = float(cand["max_y"])
		var era_root: Node3D = cand["era_root"] as Node3D
		if era_root == null:
			era_root = room_root

		# Verifica se un'ombra di contatto esistente copre gia questa impronta
		var covered: bool = false
		for sh in existing_shadows:
			if sh["era_root"] != era_root and sh["era_root"] != room_root:
				continue
			var scx: float = float(sh["cx"])
			var scz: float = float(sh["cz"])
			var ssx: float = float(sh["sx"])
			var ssz: float = float(sh["sz"])
			var tol_x: float = maxf(0.28, maxf(sx, ssx) * 0.48)
			var tol_z: float = maxf(0.28, maxf(sz, ssz) * 0.48)
			if absf(cx - scx) <= tol_x and absf(cz - scz) <= tol_z:
				covered = true
				break

		if not containers.has(era_root):
			var grp := Node3D.new()
			grp.name = "AutoContactShadows"
			era_root.add_child(grp)
			containers[era_root] = grp
		var host: Node3D = containers[era_root] as Node3D

		if not covered:
			var over_rug: bool = false
			for rr in rug_rects:
				if rr.has_point(Vector2(cx, cz)):
					over_rug = true
					break
			var sh_y: float = 0.022 if over_rug else 0.005
			var sh_w: float = clampf(sx * 1.18 + 0.14, 0.24, 4.8)
			var sh_d: float = clampf(sz * 1.18 + 0.14, 0.24, 4.8)
			var use_rect: bool = maxf(sx, sz) >= 0.56 and minf(sx, sz) >= 0.26
			var past_a: float = clampf(0.52 + minf(max_y, 1.4) * 0.08, 0.52, 0.64)
			var fut_a: float = clampf(past_a + 0.05, 0.56, 0.68)
			var local_pos: Vector3 = era_root.transform.affine_inverse() * Vector3(cx, sh_y, cz) if era_root != room_root else Vector3(cx, sh_y, cz)
			local_pos.y = sh_y
			var smi := MeshKit.contact_shadow(host, Vector2(sh_w, sh_d), local_pos, past_a, use_rect)
			var sm := smi.material_override as StandardMaterial3D
			if sm != null:
				contact_shadow_mats.append({
					"mat": sm,
					"past_alpha": past_a,
					"future_alpha": fut_a,
				})
			existing_shadows.append({
				"cx": cx,
				"cz": cz,
				"sx": sh_w,
				"sz": sh_d,
				"era_root": era_root,
			})
			placed += 1

		# AO architettonica a parete dietro librerie/armadi/mobili alti appoggiati ai muri Nord/Ovest/Est
		if max_y >= 0.88 and era_root == room_root:
			_try_add_wall_backing_ao(host, cx, cz, sx, sz, max_y, hw, hd)

	return placed


static func _try_add_wall_backing_ao(
	host: Node3D,
	cx: float,
	cz: float,
	sx: float,
	sz: float,
	max_y: float,
	hw: float,
	hd: float
) -> void:
	var ao_mat := StandardMaterial3D.new()
	ao_mat.set_meta(&"glossy_category", "fx")
	ao_mat.albedo_texture = _get_wall_backing_ao_texture()
	ao_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ao_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var min_x: float = cx - sx * 0.5
	var max_x: float = cx + sx * 0.5
	var min_z: float = cz - sz * 0.5
	var h_ao: float = clampf(max_y + 0.42, 0.9, 3.4)
	var cy_ao: float = h_ao * 0.5

	if min_z <= -hd + 0.42 and sx >= 0.65:
		var m_n := MeshKit.plane(host, Vector2(sx + 0.44, h_ao), Vector3(cx, cy_ao, -hd + 0.017), ao_mat, Vector3(PI * 0.5, 0.0, 0.0))
		m_n.set_meta(&"is_ao_decal", true)
	if min_x <= -hw + 0.42 and sz >= 0.65:
		var m_w := MeshKit.plane(host, Vector2(sz + 0.44, h_ao), Vector3(-hw + 0.017, cy_ao, cz), ao_mat, Vector3(PI * 0.5, PI * 0.5, 0.0))
		m_w.set_meta(&"is_ao_decal", true)
	if max_x >= hw - 0.42 and sz >= 0.65:
		var m_e := MeshKit.plane(host, Vector2(sz + 0.44, h_ao), Vector3(hw - 0.017, cy_ao, cz), ao_mat, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		m_e.set_meta(&"is_ao_decal", true)


static func _collect_grounding_info(
	node: Node,
	parent_xf: Transform3D,
	era_root: Node3D,
	existing_shadows: Array[Dictionary],
	rug_rects: Array[Rect2]
) -> void:
	var cur_xf: Transform3D = parent_xf
	var cur_era: Node3D = era_root
	if node is Node3D:
		var n3 := node as Node3D
		if node != era_root:
			cur_xf = parent_xf * n3.transform
		var lname: String = node.name.to_lower()
		if lname == "pastdecor1956" or lname == "futureruins2056":
			cur_era = n3

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.has_meta(&"is_rug") and mi.mesh != null:
			var aabb := _transformed_aabb(mi.mesh.get_aabb(), cur_xf)
			rug_rects.append(Rect2(aabb.position.x, aabb.position.z, aabb.size.x, aabb.size.z))
		elif mi.has_meta(&"is_contact_shadow") and mi.mesh != null:
			var aabb_s := _transformed_aabb(mi.mesh.get_aabb(), cur_xf)
			existing_shadows.append({
				"cx": aabb_s.position.x + aabb_s.size.x * 0.5,
				"cz": aabb_s.position.z + aabb_s.size.z * 0.5,
				"sx": aabb_s.size.x,
				"sz": aabb_s.size.z,
				"era_root": cur_era,
			})

	for child in node.get_children():
		_collect_grounding_info(child, cur_xf, cur_era, existing_shadows, rug_rects)


static func _is_skip_grounding_node(node: Node) -> bool:
	if node is InteractiveProp or node is CPUParticles3D or node is Light3D or node is ReflectionProbe:
		return true
	var lname: String = node.name.to_lower()
	for kw in ["autocontact", "window", "curtain", "groundmist", "dust", "moth", "leaf", "leaves", "cobweb", "vine", "shaft", "halo", "ambientinteract", "rugcurl", "cat_"]:
		if lname.contains(kw):
			return true
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.has_meta(&"is_rug") or mi.has_meta(&"is_contact_shadow") or mi.has_meta(&"is_ao_decal"):
			return true
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var m: Material = mi.material_override
			if m is StandardMaterial3D and (m as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				return true
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				var sp: String = (m as ShaderMaterial).shader.resource_path
				if sp.ends_with("light_shaft.gdshader") or sp.ends_with("curtain_sway.gdshader") or sp.ends_with("ground_mist.gdshader") or sp.ends_with("water_puddle.gdshader"):
					return true
	return false


static func _collect_furniture_candidates(
	node: Node,
	parent_xf: Transform3D,
	era_root: Node3D,
	hw: float,
	hd: float,
	out_candidates: Array[Dictionary]
) -> void:
	if node == null or _is_skip_grounding_node(node):
		return
	var cur_xf: Transform3D = parent_xf
	var cur_era: Node3D = era_root
	var is_era_container: bool = false
	if node is Node3D:
		var n3 := node as Node3D
		if node != era_root:
			cur_xf = parent_xf * n3.transform
		var lname: String = node.name.to_lower()
		if lname == "pastdecor1956" or lname == "futureruins2056":
			cur_era = n3
			is_era_container = true
		elif not n3.visible and era_root == node.get_parent() and not is_era_container:
			# Salta nodi di stato nascosti (es. versioni rotte/alternate fuori da PastDecor/FutureRuins)
			return

	# I figli diretti di room_root o dei contenitori d'epoca rappresentano i singoli mobili/gruppi (o ModelKit)
	if node != era_root and not is_era_container and (node.get_parent() == era_root):
		var aabb_info: Dictionary = _compute_subtree_solid_aabb(node, cur_xf)
		if bool(aabb_info.get("valid", false)):
			var box: AABB = aabb_info["aabb"] as AABB
			var min_y: float = box.position.y
			var max_y: float = box.position.y + box.size.y
			var sx: float = box.size.x
			var sz: float = box.size.z
			var cx: float = box.position.x + sx * 0.5
			var cz: float = box.position.z + sz * 0.5
			# Scarta pavimento/muri/cornici perimetrali/oggetti volanti/micro-oggetti
			var is_shell_size: bool = (sx > 5.0 or sz > 5.0)
			var inside_room: bool = (absf(cx) <= hw + 0.15 and cz >= -hd - 0.15 and cz <= hd + 0.25)
			var touches_floor: bool = (min_y >= -0.14 and min_y <= 0.085 and max_y >= 0.16 and max_y <= 3.6)
			var good_footprint: bool = (sx >= 0.16 and sz >= 0.16 and sx <= 4.6 and sz <= 4.6)
			if not is_shell_size and inside_room and touches_floor and good_footprint:
				out_candidates.append({
					"cx": cx,
					"cz": cz,
					"sx": sx,
					"sz": sz,
					"max_y": max_y,
					"era_root": cur_era,
				})
		return

	for child in node.get_children():
		_collect_furniture_candidates(child, cur_xf, cur_era, hw, hd, out_candidates)


static func _compute_subtree_solid_aabb(node: Node, cur_xf: Transform3D) -> Dictionary:
	var has_box: bool = false
	var acc := AABB()
	_accum_solid_aabb(node, cur_xf, true, func(b: AABB) -> void:
		if not has_box:
			acc = b
			has_box = true
		else:
			acc = acc.merge(b)
	)
	return {"valid": has_box, "aabb": acc}


static func _accum_solid_aabb(node: Node, cur_xf: Transform3D, is_root: bool, cb: Callable) -> void:
	if node == null or _is_skip_grounding_node(node):
		return
	var xf: Transform3D = cur_xf
	if not is_root and node is Node3D:
		var n3 := node as Node3D
		if not n3.visible:
			return
		xf = cur_xf * n3.transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.visible:
			var b := _transformed_aabb(mi.mesh.get_aabb(), xf)
			if b.size.y > 0.025 and b.size.x < 6.0 and b.size.z < 6.0:
				cb.call(b)
	for child in node.get_children():
		_accum_solid_aabb(child, xf, false, cb)


static func _transformed_aabb(local_aabb: AABB, xf: Transform3D) -> AABB:
	var p := local_aabb.position
	var s := local_aabb.size
	var corners: Array[Vector3] = [
		Vector3(p.x, p.y, p.z),
		Vector3(p.x + s.x, p.y, p.z),
		Vector3(p.x, p.y + s.y, p.z),
		Vector3(p.x, p.y, p.z + s.z),
		Vector3(p.x + s.x, p.y + s.y, p.z),
		Vector3(p.x + s.x, p.y, p.z + s.z),
		Vector3(p.x, p.y + s.y, p.z + s.z),
		Vector3(p.x + s.x, p.y + s.y, p.z + s.z),
	]
	var first_w: Vector3 = xf * corners[0]
	var min_v := first_w
	var max_v := first_w
	for i in range(1, corners.size()):
		var w: Vector3 = xf * corners[i]
		min_v = Vector3(minf(min_v.x, w.x), minf(min_v.y, w.y), minf(min_v.z, w.z))
		max_v = Vector3(maxf(max_v.x, w.x), maxf(max_v.y, w.y), maxf(max_v.z, w.z))
	return AABB(min_v, max_v - min_v)

