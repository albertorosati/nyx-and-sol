class_name ModelMaterialAdapter
extends RefCounted

## Adattatore centralizzato dei materiali 1956/2056 per arredi procedurali, Kenney e Poly Haven.
## - 1956: normalizza toni caldi e tattili (RGB <= 0.96, roughness >= 0.72 su superfici non metalliche).
## - 2056: impone il guardrail anti-grigio (luminanza <= 0.26, roughness >= 0.84, saturazione fredda/polverosa
##   in ardesia, noce scuro, prugna spenta o muschio scuro; mai grigio chiaro piatto o bianco).

const MAX_2056_LUMA: float = 0.26
const MIN_2056_ROUGH: float = 0.84


static func luminance(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


static func normalize_1956(c: Color, rough: float = 0.86, metallic: float = 0.0) -> Dictionary:
	var out_c := Color(
		clampf(c.r, 0.0, 0.96),
		clampf(c.g, 0.0, 0.96),
		clampf(c.b, 0.0, 0.96),
		c.a
	)
	var out_r: float = clampf(rough, 0.72, 1.0) if metallic < 0.25 else clampf(rough, 0.18, 0.96)
	return {"color": out_c, "rough": out_r}


static func _infer_palette_hint(c: Color) -> String:
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var mn: float = minf(c.r, minf(c.g, c.b))
	var chroma: float = mx - mn
	if chroma < 0.06:
		return "slate"
	if c.g >= c.r * 1.06 and c.g >= c.b * 1.04:
		return "moss"
	if c.r > c.g * 1.32 and c.r > c.b * 1.12:
		return "plum"
	if c.r > c.b * 1.18:
		return "walnut"
	return "slate"


static func _palette_anchor_2056(hint: String) -> Color:
	match hint:
		"walnut":
			return Color(0.145, 0.138, 0.175)
		"plum":
			return Color(0.165, 0.118, 0.182)
		"moss":
			return Color(0.112, 0.162, 0.155)
		"brass_aged":
			return Color(0.178, 0.168, 0.132)
		_:
			return Color(0.135, 0.168, 0.228)


static func clamp_2056_color(
	c: Color,
	palette_hint: String = "auto",
	has_texture: bool = false,
	max_luma: float = MAX_2056_LUMA
) -> Color:
	var resolved_hint: String = palette_hint if (palette_hint != "" and palette_hint != "auto") else _infer_palette_hint(c)
	var anchor: Color = _palette_anchor_2056(resolved_hint)
	var src_lum: float = luminance(c)

	# Quando il colore sorgente e' chiaro/bianco (es. moltiplicatore neutro su texture) o neutro-grigio,
	# aggancia decisamente la patina fredda/polverosa per evitare qualsiasi grigio chiaro piatto nel 2056.
	var anchor_blend: float = 0.64
	if has_texture and src_lum > 0.62:
		anchor_blend = 0.84
	elif src_lum > 0.44:
		anchor_blend = 0.78
	elif resolved_hint == "plum" or resolved_hint == "moss" or resolved_hint == "walnut":
		anchor_blend = 0.68

	var scale_src: float = clampf(0.10 + src_lum * 0.22, 0.10, 0.28)
	var cooled_src := Color(
		c.r * scale_src * 0.86,
		c.g * scale_src * 0.94,
		c.b * scale_src * 1.12,
		c.a
	)
	var res := cooled_src.lerp(anchor, anchor_blend)

	# Rimuove eventuali residui di grigio neutro chiaro aggiungendo una nota fredda discreta
	var mx: float = maxf(res.r, maxf(res.g, res.b))
	var mn: float = minf(res.r, minf(res.g, res.b))
	if (mx - mn) < 0.024:
		res = res.lerp(anchor, 0.55)

	var eff_cap: float = minf(max_luma, MAX_2056_LUMA)
	if has_texture and src_lum > 0.68:
		eff_cap = minf(eff_cap, 0.22)

	var cur_lum: float = luminance(res)
	if cur_lum > eff_cap and cur_lum > 0.0001:
		var k: float = eff_cap / cur_lum
		res = Color(res.r * k, res.g * k, res.b * k, c.a)

	return Color(
		clampf(res.r, 0.055, 0.28),
		clampf(res.g, 0.065, 0.29),
		clampf(res.b, 0.085, 0.34),
		c.a
	)


static func clamp_2056_roughness(past_rough: float, rough_delta: float = 0.10) -> float:
	return clampf(maxf(past_rough + rough_delta, MIN_2056_ROUGH), MIN_2056_ROUGH, 1.0)


static func enforce_2056_guardrail(ageable_list: Array[Dictionary], exempt_mats: Array = []) -> void:
	for entry in ageable_list:
		var m: Material = entry.get("mat") as Material
		if m != null and exempt_mats.has(m):
			continue
		var has_tex: bool = false
		var is_clearcoat: bool = false
		var is_rug_tint: bool = false
		var is_dark_tex: bool = false
		var mat_metallic: float = maxf(float(entry.get("past_metallic", 0.0)), float(entry.get("future_metallic", 0.0)))
		if m is StandardMaterial3D:
			var std := m as StandardMaterial3D
			has_tex = std.albedo_texture != null
			is_clearcoat = std.clearcoat_enabled
			is_rug_tint = std.has_meta(&"preserve_rug_tint_2056")
			is_dark_tex = std.has_meta(&"textured_dark_wood_2056") or std.has_meta(&"textured_wall_2056")
			mat_metallic = maxf(mat_metallic, std.metallic)
			if std.emission_enabled and std.emission_energy_multiplier > 0.35:
				continue
		var fcol: Color = entry.get("future_color", Color(0.15, 0.18, 0.24)) as Color
		var flum: float = luminance(fcol)
		var mx: float = maxf(fcol.r, maxf(fcol.g, fcol.b))
		var mn: float = minf(fcol.r, minf(fcol.g, fcol.b))
		var is_flat_gray: bool = (mx - mn) < 0.018 and flum > 0.16 and not is_rug_tint and not is_dark_tex
		var cap: float = 0.20 if is_rug_tint else (0.22 if is_dark_tex else (0.21 if has_tex else MAX_2056_LUMA))
		var max_chan: float = 0.22 if is_rug_tint else (0.24 if is_dark_tex else 0.26)
		var max_b: float = 0.26 if is_rug_tint else (0.26 if is_dark_tex else 0.28)
		if flum > cap or is_flat_gray or fcol.r > max_chan or fcol.g > max_chan or fcol.b > max_b:
			var hint: String = String(entry.get("palette_hint", "auto"))
			entry["future_color"] = clamp_2056_color(fcol, hint, has_tex, cap)
		var min_rough: float = MIN_2056_ROUGH
		if is_clearcoat:
			min_rough = 0.45
		elif mat_metallic >= 0.35:
			min_rough = 0.52
		var frough: float = float(entry.get("future_rough", min_rough))
		if frough < min_rough:
			entry["future_rough"] = min_rough


static func adapt_prop_materials(
	root: Node,
	ageable_list: Array[Dictionary],
	palette_hint: String = "auto",
	max_2056_luma: float = 0.22
) -> void:
	if root == null:
		return
	var entry_by_id: Dictionary = {}
	for entry in ageable_list:
		var em: Material = entry.get("mat") as Material
		if em != null:
			entry_by_id[em.get_instance_id()] = entry
	_adapt_node_recursive(root, ageable_list, entry_by_id, palette_hint, max_2056_luma)


static func _adapt_node_recursive(
	node: Node,
	ageable_list: Array[Dictionary],
	entry_by_id: Dictionary,
	palette_hint: String,
	max_2056_luma: float
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is StandardMaterial3D:
			_adapt_std_mat(mi.material_override as StandardMaterial3D, ageable_list, entry_by_id, palette_hint, max_2056_luma)
		var scount: int = mini(mi.mesh.get_surface_count() if mi.mesh != null else 0, mi.get_surface_override_material_count())
		for si in range(scount):
			var sm: Material = mi.get_surface_override_material(si)
			if sm is StandardMaterial3D:
				_adapt_std_mat(sm as StandardMaterial3D, ageable_list, entry_by_id, palette_hint, max_2056_luma)
	for child in node.get_children():
		_adapt_node_recursive(child, ageable_list, entry_by_id, palette_hint, max_2056_luma)


static func _adapt_std_mat(
	std: StandardMaterial3D,
	ageable_list: Array[Dictionary],
	entry_by_id: Dictionary,
	palette_hint: String,
	max_2056_luma: float
) -> void:
	if std == null:
		return
	if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	if std.emission_enabled and std.emission_energy_multiplier > 0.35:
		return
	var key: int = std.get_instance_id()
	var has_tex: bool = std.albedo_texture != null
	if std.metallic < 0.25 and not std.clearcoat_enabled:
		if not std.rim_enabled:
			std.rim_enabled = true
			std.rim = 0.10
			std.rim_tint = 0.90
		if not std.detail_enabled and std.detail_albedo == null:
			std.detail_enabled = true
			std.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			std.detail_albedo = ProcTextures.painterly_detail_albedo()
	if entry_by_id.has(key):
		var entry: Dictionary = entry_by_id[key] as Dictionary
		var base_ref: Color = entry.get("past_color", std.albedo_color) as Color
		entry["future_color"] = clamp_2056_color(base_ref, palette_hint, has_tex, max_2056_luma)
		entry["future_rough"] = clamp_2056_roughness(float(entry.get("past_rough", std.roughness)), 0.12)
		entry["palette_hint"] = palette_hint
	else:
		var norm: Dictionary = normalize_1956(std.albedo_color, std.roughness, std.metallic)
		var past_c: Color = norm["color"] as Color
		var past_r: float = float(norm["rough"])
		std.albedo_color = past_c
		std.roughness = past_r
		var new_entry: Dictionary = {
			"mat": std,
			"shader_mat": null,
			"past_color": past_c,
			"future_color": clamp_2056_color(past_c, palette_hint, has_tex, max_2056_luma),
			"past_rough": past_r,
			"future_rough": clamp_2056_roughness(past_r, 0.12),
			"palette_hint": palette_hint,
		}
		ageable_list.append(new_entry)
		entry_by_id[key] = new_entry


static func get_dust_color_2056() -> Color:
	# Polvere notturna scura e smorzata (mai grigio-bianco o lilla)
	return Color(0.14, 0.17, 0.22)


static func apply_directional_aging_uniforms(
	root: Node,
	wet_center: Vector2,
	wet_radius: float,
	dust_strength: float = 1.0
) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var local_dust: float = 0.0 if mi.has_meta(&"skip_dust_2056") else dust_strength
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if sm.shader != null and sm.shader.resource_path.ends_with("stylized_diorama.gdshader"):
				sm.set_shader_parameter("wet_zone_center", wet_center)
				sm.set_shader_parameter("wet_zone_radius", wet_radius)
				sm.set_shader_parameter("dust_2056_strength", local_dust)
		var scount: int = mini(mi.mesh.get_surface_count() if mi.mesh != null else 0, mi.get_surface_override_material_count())
		for si in range(scount):
			var s_mat: Material = mi.get_surface_override_material(si)
			if s_mat is ShaderMaterial:
				var ss := s_mat as ShaderMaterial
				if ss.shader != null and ss.shader.resource_path.ends_with("stylized_diorama.gdshader"):
					ss.set_shader_parameter("wet_zone_center", wet_center)
					ss.set_shader_parameter("wet_zone_radius", wet_radius)
					ss.set_shader_parameter("dust_2056_strength", local_dust)
	for child in root.get_children():
		apply_directional_aging_uniforms(child, wet_center, wet_radius, dust_strength)

