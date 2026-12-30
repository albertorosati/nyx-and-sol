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
			std.metallic_specular = clampf(std.metallic_specular if std.metallic_specular <= 0.10 else 0.06, 0.04, 0.10)
			std.roughness = clampf(maxf(std.roughness, 0.92), 0.92, 0.98)
			std.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			if not std.backlight_enabled and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				std.rim_enabled = true
				std.rim = clampf(std.rim if std.rim > 0.05 else 0.16, 0.14, 0.22)
				std.rim_tint = 0.85
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.textile_roughness()
			if not std.normal_enabled and std.normal_texture == null and not is_rug:
				std.normal_enabled = true
				std.normal_texture = ProcTextures.velvet_normal()
				std.normal_scale = 0.26
		CLASS_MINERAL:
			std.metallic_specular = 0.15
			std.roughness = clampf(maxf(std.roughness, 0.82), 0.82, 0.94)
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.plaster_grain_roughness()
			if not std.normal_enabled and std.normal_texture == null:
				std.normal_enabled = true
				std.normal_texture = ProcTextures.plaster_grain_normal()
				std.normal_scale = 0.50
		_:
			std.metallic_specular = 0.22
			var min_w: float = 0.82 if era == 1 else 0.68
			var max_w: float = 0.95 if era == 1 else 0.86
			std.roughness = clampf(maxf(std.roughness, min_w), min_w, max_w)
			if std.roughness_texture == null:
				std.roughness_texture = ProcTextures.wood_wear_roughness()

	if (mat_class == CLASS_MINERAL or mat_class == CLASS_WOOD) and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not std.detail_enabled and std.detail_albedo == null:
		std.detail_enabled = true
		std.detail_blend_mode = BaseMaterial3D.DETAIL_BLEND_MODE_MUL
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
		if is_rug:
			sm.set_shader_parameter("is_rug", 1.0)
			sm.set_shader_parameter("roughness_value", 0.96)
		else:
			var min_r: float = 0.82 if era == 1 else 0.68
			sm.set_shader_parameter("roughness_value", clampf(maxf(cur_r, min_r), min_r, 0.98))
		var has_rt_v: Variant = sm.get_shader_parameter("has_roughness_tex")
		if float(has_rt_v if has_rt_v != null else 0.0) < 0.5:
			var is_floor_v: Variant = sm.get_shader_parameter("is_floor")
			if float(is_floor_v if is_floor_v != null else 0.0) < 0.5:
				var rtex: ImageTexture = ProcTextures.textile_roughness() if is_rug else (ProcTextures.plaster_grain_roughness() if hint_text.contains("wall") else ProcTextures.wood_wear_roughness())
				sm.set_shader_parameter("roughness_texture", rtex)
				sm.set_shader_parameter("has_roughness_tex", 1.0)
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

	var pcol: Color = entry.get("past_color", Color(0.5, 0.5, 0.5)) as Color
	var fcol: Color = entry.get("future_color", Color(0.18, 0.20, 0.24)) as Color
	if not is_metal and not is_lacquer:
		entry["past_color"] = _calibrate_pigment_color(pcol, allow_sat, true)
		entry["future_color"] = _calibrate_pigment_color(fcol, allow_sat, true)
		entry["past_metallic"] = 0.0
		entry["future_metallic"] = 0.0
		var pr: float = float(entry.get("past_rough", 0.84))
		var fr: float = float(entry.get("future_rough", 0.90))
		if is_fabric:
			entry["past_rough"] = clampf(maxf(pr, 0.92), 0.92, 0.98)
			entry["future_rough"] = clampf(maxf(fr, 0.93), 0.93, 0.98)
		else:
			entry["past_rough"] = clampf(maxf(pr, 0.68), 0.68, 0.96)
			entry["future_rough"] = clampf(maxf(fr, 0.82), 0.82, 0.98)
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
