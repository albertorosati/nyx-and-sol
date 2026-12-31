class_name SceneryKit
extends RefCounted

## Kit scenografico illustrato per Nyx & Sol (parita visiva Desktop forward_plus + Android gl_compatibility).
## Costruisce pareti alte a tutta inquadratura, finestre incassate con cielo/luna unshaded,
## fasci volumetrici puramente UV compatibili GLES3, proiezioni a terra allineate,
## pulviscolo CPUParticles3D, edera discreta nel 2056 e quadri inclinabili.


static func stylized_surface(
	source: Material,
	fallback_color: Color = Color(0.72, 0.64, 0.51),
	roughness: float = 0.88,
	rim_strength: float = 0.025
) -> ShaderMaterial:
	if source is ShaderMaterial:
		return source as ShaderMaterial
	if source is StandardMaterial3D:
		var sm := source as StandardMaterial3D
		return MeshKit.stylized_from_standard(sm, 0.0, rim_strength)
	return MeshKit.stylized_material(fallback_color, roughness, null, 0.0, Vector2.ONE, rim_strength)


static func apply_stylized_palette(
	root: Node,
	timeline: float = 0.0,
	ageable_list: Array[Dictionary] = [],
	converted_cache: Dictionary = {},
	room_extents: Vector3 = Vector3(6.3, 3.4, 5.2)
) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var override_mat := mi.material_override
		if override_mat is StandardMaterial3D:
			var sm := override_mat as StandardMaterial3D
			if sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not sm.emission_enabled and sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and sm.metallic < 0.35 and not sm.clearcoat_enabled and not sm.backlight_enabled and not sm.subsurf_scatter_enabled:
				var stylized := _get_or_convert_mat(sm, timeline, 0.165, ageable_list, converted_cache, room_extents, mi.has_meta(&"skip_dust_2056"), mi.has_meta(&"is_rug"))
				mi.material_override = stylized
		var surface_count := mini(mi.mesh.get_surface_count() if mi.mesh != null else 0, mi.get_surface_override_material_count())
		for si in range(surface_count):
			var surf_mat := mi.get_surface_override_material(si)
			if surf_mat is StandardMaterial3D:
				var ss := surf_mat as StandardMaterial3D
				if ss.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not ss.emission_enabled and ss.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and ss.metallic < 0.35 and not ss.clearcoat_enabled and not ss.backlight_enabled and not ss.subsurf_scatter_enabled:
					var stylized_s := _get_or_convert_mat(ss, timeline, 0.165, ageable_list, converted_cache, room_extents, mi.has_meta(&"skip_dust_2056"), mi.has_meta(&"is_rug"))
					mi.set_surface_override_material(si, stylized_s)
	for child in root.get_children():
		apply_stylized_palette(child, timeline, ageable_list, converted_cache, room_extents)


static func _get_or_convert_mat(
	source: StandardMaterial3D,
	timeline: float,
	rim_strength: float,
	ageable_list: Array[Dictionary],
	converted_cache: Dictionary,
	room_extents: Vector3 = Vector3(6.3, 3.4, 5.2),
	skip_dust: bool = false,
	is_rug_flag: bool = false
) -> ShaderMaterial:
	var key := source.get_instance_id()
	if converted_cache.has(key):
		var cached_sm := converted_cache[key] as ShaderMaterial
		if skip_dust:
			cached_sm.set_shader_parameter("dust_2056_strength", 0.0)
		if is_rug_flag:
			cached_sm.set_shader_parameter("is_rug", 1.0)
		return cached_sm
	var converted := MeshKit.stylized_from_standard(source, timeline, rim_strength)
	converted.set_shader_parameter("room_half_extents", room_extents)
	if skip_dust:
		converted.set_shader_parameter("dust_2056_strength", 0.0)
	if is_rug_flag:
		converted.set_shader_parameter("is_rug", 1.0)
	converted_cache[key] = converted
	if not ageable_list.is_empty():
		MeshKit.link_ageable_shader(ageable_list, source, converted)
	return converted


static func apply_stylized_timeline(root: Node, timeline: float) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var override_mat := mi.material_override
		if override_mat is ShaderMaterial:
			var sm := override_mat as ShaderMaterial
			if sm.shader != null and (sm.shader.resource_path.ends_with("stylized_diorama.gdshader") or sm.shader.resource_path.ends_with("realistic_glass.gdshader")):
				sm.set_shader_parameter("timeline", timeline)
		var surface_count := mini(mi.mesh.get_surface_count() if mi.mesh != null else 0, mi.get_surface_override_material_count())
		for si in range(surface_count):
			var surf_mat := mi.get_surface_override_material(si)
			if surf_mat is ShaderMaterial:
				var ss := surf_mat as ShaderMaterial
				if ss.shader != null and (ss.shader.resource_path.ends_with("stylized_diorama.gdshader") or ss.shader.resource_path.ends_with("realistic_glass.gdshader")):
					ss.set_shader_parameter("timeline", timeline)
	for child in root.get_children():
		apply_stylized_timeline(child, timeline)


static func set_subtree_hover_highlight(root: Node, strength: float) -> void:
	if root == null:
		return
	var clamped := clampf(strength, 0.0, 1.0)
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var override_mat := mi.material_override
		if override_mat is ShaderMaterial:
			var sm := override_mat as ShaderMaterial
			if sm.shader != null and sm.shader.resource_path.ends_with("stylized_diorama.gdshader"):
				sm.set_shader_parameter("hover_highlight", clamped)
		elif override_mat is StandardMaterial3D:
			var std := override_mat as StandardMaterial3D
			if not std.emission_enabled and clamped > 0.01:
				std.emission_enabled = true
			if std.emission_enabled:
				std.emission_energy_multiplier = maxf(std.emission_energy_multiplier, clamped * 0.26)
		var surface_count := mini(mi.mesh.get_surface_count() if mi.mesh != null else 0, mi.get_surface_override_material_count())
		for si in range(surface_count):
			var surf_mat := mi.get_surface_override_material(si)
			if surf_mat is ShaderMaterial:
				var ss := surf_mat as ShaderMaterial
				if ss.shader != null and ss.shader.resource_path.ends_with("stylized_diorama.gdshader"):
					ss.set_shader_parameter("hover_highlight", clamped)
	for child in root.get_children():
		set_subtree_hover_highlight(child, clamped)


static func build_room_shell(
	parent: Node3D,
	room_width: float,
	room_depth: float,
	floor_mat: Material,
	lower_wall_mat: Material,
	upper_wall_mat: Material,
	trim_mat: Material,
	dado_height: float = 1.24,
	wall_height: float = 6.8,
	include_east_wall: bool = true,
	ageable_list: Array[Dictionary] = []
) -> Dictionary:
	var hw := room_width * 0.5
	var hd := room_depth * 0.5
	var south_ext := 6.4
	var total_depth := room_depth + south_ext
	var floor_center_z := south_ext * 0.5
	var wall_len_z := total_depth + 0.8
	var wall_cz := floor_center_z

	var room_ext := Vector3(hw, wall_height * 0.5, hd)
	var floor_stylized := stylized_surface(floor_mat, Color(0.36, 0.25, 0.17), 0.92, 0.012)
	floor_stylized.set_shader_parameter("is_floor", 1.0)
	floor_stylized.set_shader_parameter("room_half_extents", room_ext)
	var lower_stylized := stylized_surface(lower_wall_mat, Color(0.64, 0.56, 0.45), 0.90, 0.025)
	lower_stylized.set_shader_parameter("room_half_extents", room_ext)
	var upper_stylized := stylized_surface(upper_wall_mat, Color(0.70, 0.62, 0.50), 0.92, 0.025)
	upper_stylized.set_shader_parameter("room_half_extents", room_ext)
	var trim_stylized := stylized_surface(trim_mat, Color(0.22, 0.14, 0.09), 0.86, 0.045)
	trim_stylized.set_shader_parameter("room_half_extents", room_ext)
	trim_stylized.set_shader_parameter("dust_2056_strength", 0.18)

	# Bordi di taglio esterni e superiori del diorama: carbone opaco scurissimo (#0b0c10) UNSHADED, cast_shadow OFF
	var cut_edge_mat := StandardMaterial3D.new()
	cut_edge_mat.albedo_color = Color(0.043, 0.047, 0.063)
	cut_edge_mat.roughness = 1.0
	cut_edge_mat.metallic = 0.0
	cut_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	if not ageable_list.is_empty():
		if floor_mat is StandardMaterial3D:
			MeshKit.link_ageable_shader(ageable_list, floor_mat as StandardMaterial3D, floor_stylized)
		if lower_wall_mat is StandardMaterial3D:
			MeshKit.link_ageable_shader(ageable_list, lower_wall_mat as StandardMaterial3D, lower_stylized)
		if upper_wall_mat is StandardMaterial3D:
			MeshKit.link_ageable_shader(ageable_list, upper_wall_mat as StandardMaterial3D, upper_stylized)
		if trim_mat is StandardMaterial3D:
			MeshKit.link_ageable_shader(ageable_list, trim_mat as StandardMaterial3D, trim_stylized)

	# Pavimento esteso verso Sud + zoccolo strutturale diorama opaco scurissimo
	MeshKit.plane(parent, Vector2(room_width + 0.16, total_depth + 0.16), Vector3(0.0, 0.0, floor_center_z), floor_stylized)
	MeshKit.box(parent, Vector3(room_width + 2.2, 0.44, total_depth + 1.8), Vector3(0.0, -0.23, floor_center_z), cut_edge_mat, Vector3.ZERO, false)

	var upper_h := wall_height - dado_height
	var upper_y := dado_height + upper_h * 0.5

	# --- PARETE NORD (z = -hd): blocco strutturale carbone dietro la parete interna (-hd - 0.26 -> faccia a -hd - 0.02, mai davanti a -hd + 0.004!) ---
	MeshKit.box(parent, Vector3(room_width + 1.24, wall_height + 0.16, 0.48), Vector3(0.0, wall_height * 0.5 + 0.04, -hd - 0.26), cut_edge_mat, Vector3.ZERO, false)
	MeshKit.plane(parent, Vector2(room_width + 0.12, dado_height + 0.02), Vector3(0.0, dado_height * 0.5, -hd + 0.004), lower_stylized, Vector3(PI * 0.5, 0.0, 0.0))
	MeshKit.plane(parent, Vector2(room_width + 0.12, upper_h + 0.02), Vector3(0.0, upper_y, -hd + 0.004), upper_stylized, Vector3(PI * 0.5, 0.0, 0.0))
	# Modanature Nord sagomate (battiscopa a 2 gradini, cornicione dado con filetto ombra, cornice alta scalinata)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.135, 0.064), Vector3(0.0, 0.068, -hd + 0.032), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.038, 0.042), Vector3(0.0, 0.154, -hd + 0.021), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.072, 0.076), Vector3(0.0, dado_height + 0.028, -hd + 0.038), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.034, 0.046), Vector3(0.0, dado_height - 0.024, -hd + 0.023), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.13, 0.105), Vector3(0.0, 5.48, -hd + 0.052), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width - 0.12, 0.065, 0.062), Vector3(0.0, 5.38, -hd + 0.031), trim_stylized, Vector3.ZERO, false)

	# --- PARETE OVEST (x = -hw): blocco strutturale carbone dietro la parete interna (-hw - 0.26 -> faccia a -hw - 0.02, mai davanti a -hw + 0.006!) ---
	MeshKit.box(parent, Vector3(0.48, wall_height + 0.16, wall_len_z + 0.24), Vector3(-hw - 0.26, wall_height * 0.5 + 0.04, wall_cz), cut_edge_mat, Vector3.ZERO, false)
	MeshKit.plane(parent, Vector2(wall_len_z + 0.08, dado_height + 0.02), Vector3(-hw + 0.006, dado_height * 0.5, wall_cz), lower_stylized, Vector3(PI * 0.5, PI * 0.5, 0.0))
	MeshKit.plane(parent, Vector2(wall_len_z + 0.08, upper_h + 0.02), Vector3(-hw + 0.006, upper_y, wall_cz), upper_stylized, Vector3(PI * 0.5, PI * 0.5, 0.0))
	MeshKit.box(parent, Vector3(0.064, 0.135, wall_len_z - 0.12), Vector3(-hw + 0.032, 0.068, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.042, 0.038, wall_len_z - 0.12), Vector3(-hw + 0.021, 0.154, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.076, 0.072, wall_len_z - 0.12), Vector3(-hw + 0.038, dado_height + 0.028, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.046, 0.034, wall_len_z - 0.12), Vector3(-hw + 0.023, dado_height - 0.024, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.105, 0.13, wall_len_z - 0.12), Vector3(-hw + 0.052, 5.48, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.062, 0.065, wall_len_z - 0.12), Vector3(-hw + 0.031, 5.38, wall_cz), trim_stylized, Vector3.ZERO, false)

	# --- PARETE EST (x = +hw): blocco strutturale carbone dietro la parete interna (hw + 0.40 -> faccia a hw + 0.02, mai davanti a hw - 0.006!) ---
	if include_east_wall:
		MeshKit.box(parent, Vector3(0.76, wall_height + 0.18, wall_len_z + 0.24), Vector3(hw + 0.40, wall_height * 0.5 + 0.04, wall_cz), cut_edge_mat, Vector3.ZERO, false)
		# Cappello di taglio superiore e frontale destro in carbone opaco #0b0c10 (zero riflessi grigio chiaro dietro Audio/Stanze/Menu)
		MeshKit.box(parent, Vector3(0.86, 0.18, wall_len_z + 0.36), Vector3(hw + 0.44, wall_height + 0.06, wall_cz), cut_edge_mat, Vector3.ZERO, false)
		MeshKit.plane(parent, Vector2(wall_len_z + 0.08, dado_height + 0.02), Vector3(hw - 0.006, dado_height * 0.5, wall_cz), lower_stylized, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		MeshKit.plane(parent, Vector2(wall_len_z + 0.08, upper_h + 0.02), Vector3(hw - 0.006, upper_y, wall_cz), upper_stylized, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		MeshKit.box(parent, Vector3(0.064, 0.135, wall_len_z - 0.12), Vector3(hw - 0.032, 0.068, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.042, 0.038, wall_len_z - 0.12), Vector3(hw - 0.021, 0.154, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.076, 0.072, wall_len_z - 0.12), Vector3(hw - 0.038, dado_height + 0.028, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.046, 0.034, wall_len_z - 0.12), Vector3(hw - 0.023, dado_height - 0.024, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.105, 0.13, wall_len_z - 0.12), Vector3(hw - 0.052, 5.48, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.062, 0.065, wall_len_z - 0.12), Vector3(hw - 0.031, 5.38, wall_cz), trim_stylized, Vector3.ZERO, false)

	# --- LESENE / PILASTRINI D'ANGOLO 3D (Nord-Ovest e Nord-Est, puramente visivi, raccordo morbido tra pareti) ---
	var pilaster_h: float = 5.42
	var nw_pos := Vector3(-hw + 0.072, 0.0, -hd + 0.072)
	MeshKit.box(parent, Vector3(0.14, pilaster_h, 0.14), Vector3(nw_pos.x, pilaster_h * 0.5, nw_pos.z), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.19, 0.20, 0.19), Vector3(nw_pos.x, 0.10, nw_pos.z), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.19, 0.12, 0.19), Vector3(nw_pos.x, dado_height + 0.025, nw_pos.z), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.21, 0.16, 0.21), Vector3(nw_pos.x, pilaster_h - 0.08, nw_pos.z), trim_stylized, Vector3.ZERO, false)
	if include_east_wall:
		var ne_pos := Vector3(hw - 0.072, 0.0, -hd + 0.072)
		MeshKit.box(parent, Vector3(0.14, pilaster_h, 0.14), Vector3(ne_pos.x, pilaster_h * 0.5, ne_pos.z), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.19, 0.20, 0.19), Vector3(ne_pos.x, 0.10, ne_pos.z), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.19, 0.12, 0.19), Vector3(ne_pos.x, dado_height + 0.025, ne_pos.z), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.21, 0.16, 0.21), Vector3(ne_pos.x, pilaster_h - 0.08, ne_pos.z), trim_stylized, Vector3.ZERO, false)

	# --- DETTAGLI STORICI ANNI '50 A PARETE: interruttore rotativo in bachelite & prese d'epoca ---
	var bakelite_m := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.13, 0.10, 0.09), 0.42, 0.08), Color(0.56, 0.65, 0.78), 0.18, Color(0.08, 0.09, 0.11))
	var brass_det := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.76, 0.58, 0.24), 0.28, 0.88))
	_add_bakelite_switch(parent, Vector3(-1.35, 1.42, -hd + 0.020), 0.0, bakelite_m, brass_det)
	_add_vintage_outlet(parent, Vector3(2.85, 0.42, -hd + 0.020), 0.0, bakelite_m, brass_det)
	_add_vintage_outlet(parent, Vector3(-hw + 0.020, 0.42, 2.35), PI * 0.5, bakelite_m, brass_det)
	if include_east_wall:
		_add_bakelite_switch(parent, Vector3(hw - 0.020, 1.42, 0.42), -PI * 0.5, bakelite_m, brass_det)

	# --- FASCE PERIMETRALI E ANGOLI DI OCCLUSIONE AMBIENTALE (AO) (100% compatibili gl_compatibility!) ---
	_add_perimeter_ao_strips(parent, hw, hd, wall_len_z, wall_cz, wall_height, dado_height, include_east_wall)

	return {
		"floor_mat": floor_stylized,
		"lower_wall_mat": lower_stylized,
		"upper_wall_mat": upper_stylized,
		"trim_mat": trim_stylized,
		"cut_edge_mat": cut_edge_mat,
	}


static func _make_ao_strip_mat(fill_from: Vector2, fill_to: Vector2, peak_alpha: float = 0.42, is_horiz: bool = false) -> StandardMaterial3D:
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(0.051, 0.067, 0.094, peak_alpha),
		Color(0.051, 0.067, 0.094, peak_alpha * 0.46),
		Color(0.051, 0.067, 0.094, peak_alpha * 0.12),
		Color(0.051, 0.067, 0.094, 0.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = fill_from
	gtex.fill_to = fill_to
	gtex.width = 64 if is_horiz else 8
	gtex.height = 8 if is_horiz else 64

	var ao_mat := StandardMaterial3D.new()
	ao_mat.set_meta(&"glossy_category", "fx")
	ao_mat.albedo_texture = gtex
	ao_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ao_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return ao_mat


static func _add_perimeter_ao_strips(
	parent: Node3D,
	hw: float,
	hd: float,
	wall_len_z: float,
	wall_cz: float,
	wall_h: float,
	dado_height: float,
	include_east_wall: bool
) -> void:
	# Gradiente morbido 0.42 -> 0.0 su 0.35m (dark a uv.y=1 -> +Z locale; con rot.x=+PI/2 -> bordo inferiore)
	var ao_base := _make_ao_strip_mat(Vector2(0.5, 1.0), Vector2(0.5, 0.0), 0.42, false)
	# Gradiente inverso (dark a uv.y=0 -> -Z locale; con rot.x=+PI/2 -> bordo superiore per soffitto e dado)
	var ao_top := _make_ao_strip_mat(Vector2(0.5, 0.0), Vector2(0.5, 1.0), 0.34, false)
	var ao_dado := _make_ao_strip_mat(Vector2(0.5, 0.0), Vector2(0.5, 1.0), 0.22, false)
	# Gradiente orizzontale per gli spigoli verticali muro-muro (dark a sinistra uv.x=0 o destra uv.x=1)
	var ao_left := _make_ao_strip_mat(Vector2(0.0, 0.5), Vector2(1.0, 0.5), 0.42, true)
	var ao_right := _make_ao_strip_mat(Vector2(1.0, 0.5), Vector2(0.0, 0.5), 0.42, true)

	var strip_w: float = 0.35
	var room_w: float = room_w_safe(hw)
	var ceil_h: float = 0.44
	var ceil_top_y: float = minf(wall_h, 4.75)

	# 1) SPIGOLI MURO-PAVIMENTO (0.35m sul muro e 0.35m sul pavimento, dark esattamente sullo spigolo!)
	# Parete Nord
	var n_v := MeshKit.plane(parent, Vector2(room_w, strip_w), Vector3(0.0, strip_w * 0.5, -hd + 0.014), ao_base, Vector3(PI * 0.5, 0.0, 0.0))
	n_v.set_meta(&"is_ao_decal", true)
	var n_h := MeshKit.plane(parent, Vector2(room_w, strip_w), Vector3(0.0, 0.005, -hd + strip_w * 0.5), ao_base, Vector3(0.0, PI, 0.0))
	n_h.set_meta(&"is_ao_decal", true)
	# Parete Ovest
	var w_v := MeshKit.plane(parent, Vector2(wall_len_z, strip_w), Vector3(-hw + 0.014, strip_w * 0.5, wall_cz), ao_base, Vector3(PI * 0.5, PI * 0.5, 0.0))
	w_v.set_meta(&"is_ao_decal", true)
	var w_h := MeshKit.plane(parent, Vector2(wall_len_z, strip_w), Vector3(-hw + strip_w * 0.5, 0.005, wall_cz), ao_base, Vector3(0.0, -PI * 0.5, 0.0))
	w_h.set_meta(&"is_ao_decal", true)
	# Parete Est
	if include_east_wall:
		var e_v := MeshKit.plane(parent, Vector2(wall_len_z, strip_w), Vector3(hw - 0.014, strip_w * 0.5, wall_cz), ao_base, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		e_v.set_meta(&"is_ao_decal", true)
		var e_h := MeshKit.plane(parent, Vector2(wall_len_z, strip_w), Vector3(hw - strip_w * 0.5, 0.005, wall_cz), ao_base, Vector3(0.0, PI * 0.5, 0.0))
		e_h.set_meta(&"is_ao_decal", true)

	# 2) SPIGOLI VERTICALI MURO-MURO (angolo NW e angolo NE a tutta altezza, 0.35m su entrambi i lati)
	var nw_n := MeshKit.plane(parent, Vector2(strip_w, wall_h), Vector3(-hw + strip_w * 0.5, wall_h * 0.5, -hd + 0.015), ao_left, Vector3(PI * 0.5, 0.0, 0.0))
	nw_n.set_meta(&"is_ao_decal", true)
	var nw_w := MeshKit.plane(parent, Vector2(strip_w, wall_h), Vector3(-hw + 0.015, wall_h * 0.5, -hd + strip_w * 0.5), ao_right, Vector3(PI * 0.5, PI * 0.5, 0.0))
	nw_w.set_meta(&"is_ao_decal", true)
	if include_east_wall:
		var ne_n := MeshKit.plane(parent, Vector2(strip_w, wall_h), Vector3(hw - strip_w * 0.5, wall_h * 0.5, -hd + 0.015), ao_right, Vector3(PI * 0.5, 0.0, 0.0))
		ne_n.set_meta(&"is_ao_decal", true)
		var ne_e := MeshKit.plane(parent, Vector2(strip_w, wall_h), Vector3(hw - 0.015, wall_h * 0.5, -hd + strip_w * 0.5), ao_left, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		ne_e.set_meta(&"is_ao_decal", true)

	# 3) OMBRA MORBIDA SOTTO CORNICIONE / SOFFITTO E SOTTO CORNICE BOISERIE (DADO)
	var dado_band: float = 0.14
	var n_ceil := MeshKit.plane(parent, Vector2(room_w, ceil_h), Vector3(0.0, ceil_top_y - ceil_h * 0.5, -hd + 0.014), ao_top, Vector3(PI * 0.5, 0.0, 0.0))
	n_ceil.set_meta(&"is_ao_decal", true)
	var w_ceil := MeshKit.plane(parent, Vector2(wall_len_z, ceil_h), Vector3(-hw + 0.014, ceil_top_y - ceil_h * 0.5, wall_cz), ao_top, Vector3(PI * 0.5, PI * 0.5, 0.0))
	w_ceil.set_meta(&"is_ao_decal", true)
	var n_dado := MeshKit.plane(parent, Vector2(room_w, dado_band), Vector3(0.0, dado_height - dado_band * 0.5, -hd + 0.014), ao_dado, Vector3(PI * 0.5, 0.0, 0.0))
	n_dado.set_meta(&"is_ao_decal", true)
	var w_dado := MeshKit.plane(parent, Vector2(wall_len_z, dado_band), Vector3(-hw + 0.014, dado_height - dado_band * 0.5, wall_cz), ao_dado, Vector3(PI * 0.5, PI * 0.5, 0.0))
	w_dado.set_meta(&"is_ao_decal", true)
	if include_east_wall:
		var e_ceil := MeshKit.plane(parent, Vector2(wall_len_z, ceil_h), Vector3(hw - 0.014, ceil_top_y - ceil_h * 0.5, wall_cz), ao_top, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		e_ceil.set_meta(&"is_ao_decal", true)
		var e_dado := MeshKit.plane(parent, Vector2(wall_len_z, dado_band), Vector3(hw - 0.014, dado_height - dado_band * 0.5, wall_cz), ao_dado, Vector3(PI * 0.5, -PI * 0.5, 0.0))
		e_dado.set_meta(&"is_ao_decal", true)


static func room_w_safe(hw: float) -> float:
	return maxf(hw * 2.0, 2.0)


static func _add_bakelite_switch(parent: Node3D, pos: Vector3, rot_y: float, bakelite_m: Material, brass_m: Material) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation.y = rot_y
	parent.add_child(grp)
	MeshKit.box(grp, Vector3(0.088, 0.118, 0.018), Vector3.ZERO, bakelite_m, Vector3.ZERO, false)
	MeshKit.cyl(grp, 0.032, 0.036, 0.026, Vector3(0.0, 0.0, 0.016), bakelite_m, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
	MeshKit.box(grp, Vector3(0.056, 0.014, 0.018), Vector3(0.0, 0.0, 0.032), brass_m, Vector3(0.0, 0.0, 0.35), false)
	MeshKit.sphere(grp, 0.006, Vector3(0.0, 0.044, 0.011), brass_m, Vector3.ONE, false)
	MeshKit.sphere(grp, 0.006, Vector3(0.0, -0.044, 0.011), brass_m, Vector3.ONE, false)


static func _add_vintage_outlet(parent: Node3D, pos: Vector3, rot_y: float, bakelite_m: Material, brass_m: Material) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation.y = rot_y
	parent.add_child(grp)
	MeshKit.box(grp, Vector3(0.082, 0.082, 0.018), Vector3.ZERO, bakelite_m, Vector3.ZERO, false)
	MeshKit.cyl(grp, 0.022, 0.024, 0.012, Vector3(0.0, 0.0, 0.010), bakelite_m, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
	MeshKit.sphere(grp, 0.006, Vector3(-0.010, 0.0, 0.017), brass_m, Vector3.ONE, false)
	MeshKit.sphere(grp, 0.006, Vector3(0.010, 0.0, 0.017), brass_m, Vector3.ONE, false)


static func _build_dust_color_ramp() -> Gradient:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.24, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.68),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	return grad


static func build_dust_particles(
	parent: Node3D,
	pos: Vector3,
	extents: Vector3,
	amount: int = 34,
	quad_size: float = 0.030
) -> Dictionary:
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	dust_mat.albedo_color = Color(0.94, 0.82, 0.58, 0.22)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dust_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dust_mat.vertex_color_use_as_albedo = true

	var particles := CPUParticles3D.new()
	particles.position = pos
	particles.amount = clampi(amount, 22, 40)
	particles.lifetime = 3.2
	particles.preprocess = 1.6
	particles.speed_scale = 0.64
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = extents
	particles.direction = Vector3(0.06, 0.18, 0.04)
	particles.spread = 36.0
	particles.gravity = Vector3(0.0, 0.005, 0.0)
	particles.initial_velocity_min = 0.014
	particles.initial_velocity_max = 0.038
	particles.scale_amount_min = 0.50
	particles.scale_amount_max = 0.95
	particles.color_ramp = _build_dust_color_ramp()

	var qm := QuadMesh.new()
	var safe_q := clampf(quad_size, 0.018, 0.032)
	qm.size = Vector2(safe_q, safe_q)
	particles.mesh = qm
	particles.material_override = dust_mat
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emitting = true
	parent.add_child(particles)
	return {"particles": particles, "mat": dust_mat}


static func update_dust_particles(rig: Dictionary, timeline_blend: float) -> void:
	var particles: CPUParticles3D = rig.get("particles")
	var mat: StandardMaterial3D = rig.get("mat")
	if particles != null:
		particles.emitting = true
		particles.speed_scale = lerpf(0.68, 0.52, timeline_blend)
	if mat != null:
		mat.albedo_color = Color(0.96, 0.82, 0.52, 0.22).lerp(Color(0.68, 0.82, 0.94, 0.20), timeline_blend)


static func build_recessed_window(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	width: float,
	height: float,
	ageable_list: Array[Dictionary],
	opts: Dictionary = {}
) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var frame_wood := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.24, 0.15, 0.10), 0.84, 0.0, ProcTextures.wood_grain(Color(0.28, 0.17, 0.11), Color(0.16, 0.10, 0.06))))
	var recess_dark := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.17, 0.12, 0.09), 0.90))
	var brass := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.76, 0.60, 0.26), 0.28, 0.88))

	var depth: float = 0.24
	var frame_t: float = 0.13
	var hw := width * 0.5
	var hh := height * 0.5

	# Cornice spessa e incasso profondo (zero ombre nette nere sul pavimento)
	MeshKit.box(root, Vector3(frame_t, height + frame_t * 2.0, depth), Vector3(-hw - frame_t * 0.5, 0.0, depth * 0.5 - 0.02), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(frame_t, height + frame_t * 2.0, depth), Vector3(hw + frame_t * 0.5, 0.0, depth * 0.5 - 0.02), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width + frame_t * 2.4, frame_t * 1.15, depth + 0.05), Vector3(0.0, hh + frame_t * 0.55, depth * 0.5), frame_wood, Vector3.ZERO, false)

	# Imbotte interno
	MeshKit.box(root, Vector3(0.05, height, depth * 0.85), Vector3(-hw + 0.02, 0.0, depth * 0.42), recess_dark, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(0.05, height, depth * 0.85), Vector3(hw - 0.02, 0.0, depth * 0.42), recess_dark, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width, 0.05, depth * 0.85), Vector3(0.0, hh - 0.02, depth * 0.42), recess_dark, Vector3.ZERO, false)

	# Davanzale sporgente profondo (0.20-0.22m reali) con labbro modanato e mensoline di sostegno
	MeshKit.box(root, Vector3(width + frame_t * 3.1, 0.095, depth + 0.28), Vector3(0.0, -hh - 0.05, depth * 0.5 + 0.11), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width + frame_t * 2.2, 0.08, 0.09), Vector3(0.0, -hh - 0.135, depth * 0.5 + 0.04), recess_dark, Vector3.ZERO, false)
	for corb_s in [-1.0, 1.0]:
		var cs: float = float(corb_s)
		MeshKit.box(root, Vector3(0.09, 0.16, 0.14), Vector3(cs * (hw - 0.08), -hh - 0.16, depth * 0.5 + 0.10), frame_wood, Vector3.ZERO, false)
	var sill_detail_mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.46, 0.38, 0.28), 0.82))
	var pot_mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.48, 0.30, 0.22), 0.90))
	MeshKit.cyl(root, 0.065, 0.085, 0.16, Vector3(hw * 0.64, -hh - 0.02, depth * 0.5 + 0.20), pot_mat, Vector3.ZERO, 12, false)
	MeshKit.box(root, Vector3(0.36, 0.055, 0.22), Vector3(-hw * 0.62, -hh - 0.015, depth * 0.5 + 0.19), sill_detail_mat, Vector3(0.0, -0.12, 0.05), false)

	# Unico vetro unshaded pulito (gradiente cielo/luna + rami + stelle, RGB <= 1.0)
	var glass_sh := load("res://shaders/window_glass.gdshader") as Shader
	var glass_mat := ShaderMaterial.new()
	if glass_sh != null:
		glass_mat.shader = glass_sh
		glass_mat.set_shader_parameter("timeline", 0.0)
		glass_mat.set_shader_parameter("brightness", 0.94)
		glass_mat.set_shader_parameter("show_moon", 1.0 if bool(opts.get("show_moon", true)) else 0.0)
	var glass_plane := MeshKit.plane(root, Vector2(width - 0.04, height - 0.04), Vector3(0.0, 0.0, 0.03), glass_mat, Vector3(PI * 0.5, 0.0, 0.0))
	glass_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lastra di vetro ottico interno (Fresnel reale, polvere, condensa e rivoli d'acqua lenti nel 2056)
	var opt_glass_mat := MeshKit.optical_glass_mat(Color(0.76, 0.86, 0.94), 1.0, 0.035, 0.44, 0.55, 1.0)
	var opt_glass_plane := MeshKit.plane(root, Vector2(width - 0.05, height - 0.05), Vector3(0.0, 0.0, 0.052), opt_glass_mat, Vector3(PI * 0.5, 0.0, 0.0))
	opt_glass_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Montanti / inglesina a croce in rilievo + cremonese/maniglia in ottone
	MeshKit.box(root, Vector3(0.068, height - 0.02, 0.078), Vector3(0.0, 0.0, 0.078), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width - 0.02, 0.058, 0.068), Vector3(0.0, height * 0.12, 0.076), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width - 0.02, 0.058, 0.068), Vector3(0.0, -height * 0.22, 0.076), frame_wood, Vector3.ZERO, false)
	# Maniglia/cremonese centrale in ottone
	MeshKit.box(root, Vector3(0.036, 0.14, 0.022), Vector3(0.0, -height * 0.06, 0.124), brass, Vector3.ZERO, false)
	MeshKit.cyl(root, 0.011, 0.011, 0.048, Vector3(0.0, -height * 0.06, 0.146), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	MeshKit.box(root, Vector3(0.022, 0.095, 0.020), Vector3(0.0, -height * 0.10, 0.168), brass, Vector3(0.0, 0.0, 0.08), false)

	# Piccoli tralci di edera scura + vetri scheggiati + montanti rotti e detriti sul davanzale (solo 2056)
	var ivy_2056 := Node3D.new()
	ivy_2056.visible = false
	root.add_child(ivy_2056)
	var rot_wood := MeshKit.mat(Color(0.16, 0.14, 0.13), 0.95)
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color(0.46, 0.60, 0.78, 0.34)
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shard_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shard_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Montanti inclinati/spezzati e assi rotte sul davanzale
	MeshKit.box(ivy_2056, Vector3(0.055, height * 0.42, 0.055), Vector3(0.12, -hh * 0.32, 0.10), rot_wood, Vector3(0.08, 0.12, 0.36), false)
	MeshKit.box(ivy_2056, Vector3(width * 0.44, 0.048, 0.055), Vector3(-hw * 0.24, -height * 0.18, 0.11), rot_wood, Vector3(0.04, -0.08, -0.24), false)
	MeshKit.box(ivy_2056, Vector3(0.32, 0.025, 0.08), Vector3(-hw * 0.18, -hh + 0.015, depth * 0.5 + 0.14), rot_wood, Vector3(0.0, 0.32, 0.04), false)
	MeshKit.box(ivy_2056, Vector3(0.22, 0.022, 0.065), Vector3(hw * 0.24, -hh + 0.014, depth * 0.5 + 0.16), rot_wood, Vector3(0.0, -0.48, -0.06), false)

	# Schegge triangolari spigolose di vetro rotto lungo i bordi del telaio
	var shard_specs := [
		[Vector3(-hw + 0.02, -hh * 0.12, 0.085), Vector3(0.28, 0.09, 0.04), Vector3(0.14, 0.34, 0.0)],
		[Vector3(-hw + 0.02, hh * 0.34, 0.085), Vector3(0.24, -0.14, 0.03), Vector3(0.06, -0.32, 0.0)],
		[Vector3(hw - 0.02, -hh * 0.36, 0.085), Vector3(-0.32, 0.16, 0.04), Vector3(-0.10, 0.38, 0.0)],
		[Vector3(hw - 0.02, hh * 0.14, 0.085), Vector3(-0.22, -0.16, 0.03), Vector3(-0.08, -0.28, 0.0)],
		[Vector3(-0.02, -hh + 0.02, 0.09), Vector3(0.22, 0.30, 0.04), Vector3(-0.18, 0.24, 0.02)],
	]
	for sspec in shard_specs:
		var st_sh := SurfaceTool.new()
		st_sh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p0: Vector3 = sspec[0] as Vector3
		var p1: Vector3 = p0 + (sspec[1] as Vector3)
		var p2: Vector3 = p0 + (sspec[2] as Vector3)
		st_sh.set_normal(Vector3(0.0, 0.0, 1.0))
		st_sh.add_vertex(p0)
		st_sh.add_vertex(p1)
		st_sh.add_vertex(p2)
		var smi := MeshInstance3D.new()
		smi.mesh = st_sh.commit()
		smi.material_override = shard_mat
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ivy_2056.add_child(smi)

	# Edera vera e muschio vellutato che invadono davanzale e stipiti nel 2056 (BotanyKit organico)
	var left_ivy_pts: Array[Vector3] = [
		Vector3(-hw + 0.04, hh + 0.04, depth * 0.70),
		Vector3(-hw + 0.12, hh * 0.28, depth * 0.80),
		Vector3(-hw + 0.06, -hh * 0.24, depth * 0.78),
		Vector3(-hw + 0.16, -hh + 0.04, depth * 0.86),
	]
	var top_ivy_pts: Array[Vector3] = [
		Vector3(-hw + 0.06, hh - 0.04, depth * 0.72),
		Vector3(-hw * 0.26, hh - 0.08, depth * 0.78),
		Vector3(hw * 0.34, hh - 0.05, depth * 0.76),
	]
	var right_ivy_pts: Array[Vector3] = [
		Vector3(hw - 0.06, hh + 0.02, depth * 0.72),
		Vector3(hw - 0.14, hh * 0.36, depth * 0.80),
		Vector3(hw - 0.08, -hh * 0.12, depth * 0.78),
	]
	BotanyKit.create_ivy_tendril(ivy_2056, left_ivy_pts, 0.022, 0.008, 7, "future", int(pos.x * 13.0) + 1)
	BotanyKit.create_ivy_tendril(ivy_2056, top_ivy_pts, 0.018, 0.007, 5, "future", int(pos.x * 7.0) + 5)
	BotanyKit.create_ivy_tendril(ivy_2056, right_ivy_pts, 0.018, 0.007, 5, "future", int(pos.z * 17.0) + 9)
	BotanyKit.create_moss_patch(ivy_2056, Vector3(-hw * 0.42, -hh + 0.01, depth * 0.5 + 0.16), Vector3.ZERO, Vector2(0.46, 0.24), true)
	BotanyKit.create_moss_patch(ivy_2056, Vector3(hw * 0.36, -hh + 0.01, depth * 0.5 + 0.15), Vector3(0.0, 0.4, 0.0), Vector2(0.36, 0.22), true)
	# Macchie d'umidita morbide sotto il davanzale e 2-3 lembi di carta da parati scollata nel 2056
	PostApocKit.add_damp_stain_2056(ivy_2056, Vector3(0.0, -hh - 0.34, depth + 0.012), 0.0, Vector2(width * 1.18, 0.88), 0.78)
	PostApocKit.add_damp_stain_2056(ivy_2056, Vector3(-hw - 0.36, -hh * 0.25, depth + 0.012), 0.0, Vector2(0.72, 0.92), 0.56)
	PostApocKit.add_peeling_wallpaper_strip_2056(ivy_2056, Vector3(-hw - 0.22, hh * 0.38, depth + 0.008), 0.0, 0.13, 0.48, -1.0, Color(0.24, 0.33, 0.44))
	PostApocKit.add_peeling_wallpaper_strip_2056(ivy_2056, Vector3(hw + 0.24, hh * 0.14, depth + 0.008), 0.0, 0.12, 0.42, 1.0, Color(0.22, 0.30, 0.41))
	PostApocKit.add_peeling_wallpaper_strip_2056(ivy_2056, Vector3(-hw - 0.14, -hh - 0.12, depth + 0.008), 0.0, 0.11, 0.34, 0.8, Color(0.20, 0.29, 0.38))

	# Tende laterali in lino pesante drappeggiato con pieghe asimmetriche profonde, embrasse e anelli sul bastone
	var curtain_pivots: Array[Node3D] = []
	var curtain_mats: Array[ShaderMaterial] = []
	if bool(opts.get("curtains", true)):
		var curtain_col: Color = opts.get("curtain_color", Color(0.68, 0.62, 0.52))
		var curtain_sh := load("res://shaders/curtain_sway.gdshader") as Shader
		var linen_tex: Texture2D = ProcTextures.linen_albedo()
		var linen_nor: Texture2D = ProcTextures.linen_normal()
		var linen_rgh: Texture2D = ProcTextures.linen_roughness()
		var rod_wood := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.32, 0.21, 0.14), 0.72), Color(0.56, 0.65, 0.78), 0.14, Color(0.14, 0.15, 0.18))
		var embrasse_mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(curtain_col.darkened(0.28), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.12, 0.14, 0.18))
		var rod_y := hh + frame_t + 0.14
		var rod_z := depth + 0.14
		var rod_len := width + 0.98
		# Bastone in legno tornito con terminali e mensole a parete in ottone
		MeshKit.cyl(root, 0.024, 0.024, rod_len, Vector3(0.0, rod_y, rod_z), rod_wood, Vector3(0.0, 0.0, PI * 0.5), 12)
		MeshKit.sphere(root, 0.046, Vector3(-rod_len * 0.5, rod_y, rod_z), brass)
		MeshKit.sphere(root, 0.046, Vector3(rod_len * 0.5, rod_y, rod_z), brass)
		for br_s in [-1.0, 1.0]:
			var br_x: float = float(br_s) * (hw + 0.30)
			MeshKit.box(root, Vector3(0.036, 0.048, rod_z - depth * 0.5 + 0.04), Vector3(br_x, rod_y, depth * 0.5 + (rod_z - depth * 0.5) * 0.5), brass, Vector3.ZERO, false)
			MeshKit.box(root, Vector3(0.056, 0.12, 0.022), Vector3(br_x, rod_y, depth + 0.012), brass, Vector3.ZERO, false)
		var drape_w := 0.66
		var drape_h := height + 0.72
		var c_fut := Color(
			clampf(curtain_col.r * 0.24 + 0.06, 0.08, 0.24),
			clampf(curtain_col.g * 0.28 + 0.08, 0.10, 0.28),
			clampf(curtain_col.b * 0.36 + 0.12, 0.14, 0.34),
			1.0
		)
		for side_i in range(2):
			var side_f: float = -1.0 if side_i == 0 else 1.0
			var pivot_x: float = side_f * (hw + 0.21)
			var cpiv := Node3D.new()
			cpiv.position = Vector3(pivot_x, rod_y - 0.03, rod_z)
			root.add_child(cpiv)
			curtain_pivots.append(cpiv)
			# 6 anelli in ottone/legno infilati sul bastone sopra ogni telo
			for ri in range(6):
				var rt: float = float(ri) / 5.0
				var rx: float = pivot_x + lerpf(-drape_w * 0.44, drape_w * 0.44, rt)
				MeshKit.cyl(root, 0.036, 0.036, 0.018, Vector3(rx, rod_y, rod_z), brass, Vector3(0.0, 0.0, PI * 0.5), 12, false)
			var cm := ShaderMaterial.new()
			if curtain_sh != null:
				cm.shader = curtain_sh
				cm.set_shader_parameter("albedo_texture", linen_tex)
				cm.set_shader_parameter("normal_texture", linen_nor)
				cm.set_shader_parameter("roughness_texture", linen_rgh)
				cm.set_shader_parameter("has_normal_tex", 1.0)
				cm.set_shader_parameter("has_roughness_tex", 1.0)
				cm.set_shader_parameter("tint_past", curtain_col)
				cm.set_shader_parameter("tint_future", c_fut)
				cm.set_shader_parameter("timeline", 0.0)
				cm.set_shader_parameter("wind_strength", 0.0)
				cm.set_shader_parameter("phase_offset", float(side_i) * 1.9 + pos.x * 0.35)
				cm.set_shader_parameter("side_sign", side_f)
			curtain_mats.append(cm)
			var mi := MeshInstance3D.new()
			mi.mesh = build_draped_curtain_mesh(drape_w, drape_h, side_f, 18, 24)
			mi.material_override = cm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cpiv.add_child(mi)
			# Embrasse (laccio in cordoncino di tessuto + gancio d'ottone a muro) che raccoglie la tenda verso l'esterno
			var tie_y: float = -drape_h * 0.62
			var tie_x: float = side_f * (drape_w * 0.24)
			MeshKit.box(cpiv, Vector3(drape_w * 0.44, 0.048, 0.14), Vector3(tie_x, tie_y, 0.015), embrasse_mat, Vector3(0.0, 0.0, -side_f * 0.18), false)
			MeshKit.cyl(cpiv, 0.018, 0.022, 0.08, Vector3(tie_x + side_f * (drape_w * 0.22), tie_y - 0.02, -0.04), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
			MeshKit.sphere(cpiv, 0.026, Vector3(tie_x + side_f * (drape_w * 0.23), tie_y - 0.02, 0.01), brass, Vector3.ONE, false)

	# --- UNICO SISTEMA VOLUMETRICO PURO UV (100% VISIBILE SU DESKTOP & ANDROID GLES3) ---
	var shaft_yaw_y: float = float(opts.get("shaft_yaw_y", 0.16))
	var pool_dist: float = float(opts.get("pool_dist", 3.15))
	var pool_y_local := -pos.y + 0.007
	var pool_target := Vector3(sin(shaft_yaw_y) * pool_dist, pool_y_local, cos(shaft_yaw_y) * pool_dist)

	var origin_local := Vector3(0.0, 0.14, 0.09)
	var delta := pool_target - origin_local
	var horiz_dist := maxf(0.5, sqrt(delta.x * delta.x + delta.z * delta.z))
	var beam_len := maxf(2.2, delta.length() * 1.08)
	var pitch_x := atan2(-delta.y, horiz_dist)
	var yaw_y := atan2(delta.x, delta.z)

	var shaft_pivot := Node3D.new()
	shaft_pivot.position = origin_local
	shaft_pivot.rotation = Vector3(pitch_x, yaw_y, 0.0)
	root.add_child(shaft_pivot)

	var shaft_sh := load("res://shaders/light_shaft.gdshader") as Shader
	var shaft_mats: Array[ShaderMaterial] = []
	# Base del fascio allargata del +40% verso il pavimento per apertura a ventaglio morbida fino alla pozza
	var beam_quad_a := _build_tapered_beam_mesh(width * 0.96, width * 2.18, beam_len)
	var beam_quad_b := _build_tapered_beam_mesh(width * 0.88, width * 1.98, beam_len * 0.97)
	var plane_configs := [
		{"mesh": beam_quad_a, "pos": Vector3(0.0, 0.14, 0.0), "rot": Vector3(0.0, 0.0, 0.16), "alpha_mul": 1.0, "rays": 3.4},
		{"mesh": beam_quad_b, "pos": Vector3(0.0, -0.10, 0.04), "rot": Vector3(0.0, 0.0, -0.44), "alpha_mul": 0.84, "rays": 4.2},
	]
	if shaft_sh != null:
		for cfg in plane_configs:
			var sm := ShaderMaterial.new()
			sm.shader = shaft_sh
			sm.set_shader_parameter("shaft_color", Color(0.96, 0.80, 0.46, 1.0))
			sm.set_shader_parameter("peak_alpha", 0.13 * float(cfg["alpha_mul"]))
			sm.set_shader_parameter("ray_density", float(cfg["rays"]))
			shaft_mats.append(sm)
			var smi := MeshInstance3D.new()
			smi.mesh = cfg["mesh"] as ArrayMesh
			smi.material_override = sm
			smi.position = cfg["pos"] as Vector3
			smi.rotation = cfg["rot"] as Vector3
			smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft_pivot.add_child(smi)

	# SpotLight3D direzionale morbido allineato al fascio (scolpisce chiaroscuro senza specchiare il parquet)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0.0, 0.12, 0.06)
	spot.rotation = Vector3(0.0, PI, 0.0)
	spot.light_color = Color(0.98, 0.84, 0.58)
	spot.light_energy = 1.25
	spot.light_specular = 0.30
	spot.set_meta(&"is_physical_source", true)
	spot.spot_range = beam_len + 3.8
	spot.spot_attenuation = 1.40
	spot.spot_angle = 46.0
	spot.spot_angle_attenuation = 1.35
	spot.shadow_enabled = bool(opts.get("cast_shadow", true))
	spot.shadow_blur = 2.6
	spot.shadow_bias = 0.05
	spot.shadow_normal_bias = 1.6
	spot.shadow_opacity = 0.82
	# Gobos finestra reali su Forward+ (desktop); su WebGL2/Android usa maschera leggera sul pavimento
	var is_desktop_fp := MeshKit.is_desktop_forward_plus()
	spot.light_volumetric_fog_energy = 2.6 if is_desktop_fp else 0.0
	var gobo_past := ProcTextures.window_gobo_tex(false)
	var gobo_fut := ProcTextures.window_gobo_tex(true)
	if is_desktop_fp:
		spot.light_projector = gobo_past
	shaft_pivot.add_child(spot)

	# Unica proiezione luminosa a terra allineata esattamente dove cade il fascio a ventaglio (y = +0.007)
	# Condivide la maschera morbida window_gobo_tex cosi i montanti e rami vivono anche su WebGL2/Android
	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_texture = gobo_past
	pool_mat.albedo_color = Color(0.98, 0.80, 0.46, 0.23)
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var pool_mesh := MeshKit.plane(
		root,
		Vector2(width * 1.72, height * 1.38),
		pool_target,
		pool_mat,
		Vector3(0.0, yaw_y, 0.0)
	)
	pool_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Pulviscolo atmosferico CPUParticles3D dentro il fascio luminoso
	var dust_center := origin_local.lerp(pool_target, 0.46)
	var dust_rig := build_dust_particles(
		root,
		dust_center,
		Vector3(maxf(0.45, width * 0.55), maxf(0.55, height * 0.45), maxf(0.75, pool_dist * 0.42)),
		int(opts.get("dust_amount", 34)),
		0.030
	)

	return {
		"root": root,
		"glass_mat": glass_mat,
		"optical_glass_mat": opt_glass_mat,
		"shaft_mats": shaft_mats,
		"shaft_alpha_muls": [1.0, 0.82],
		"dust_rig": dust_rig,
		"spot": spot,
		"spot_is_fp": is_desktop_fp,
		"gobo_past": gobo_past,
		"gobo_fut": gobo_fut,
		"pool_mat": pool_mat,
		"pool_mesh": pool_mesh,
		"pool_base_pos": pool_target,
		"win_phase": pos.x * 0.47 + pos.z * 0.31,
		"ivy_2056": ivy_2056,
		"curtain_pivots": curtain_pivots,
		"curtain_mats": curtain_mats,
		"shaft_strength": float(opts.get("shaft_strength", 1.0)),
		"pool_alpha_scale": float(opts.get("pool_alpha_scale", 1.0)),
		"shaft_origin_local": origin_local,
		"pool_local": pool_target,
	}


static func build_draped_curtain_mesh(
	width: float,
	height: float,
	side_sign: float = -1.0,
	segs_x: int = 18,
	segs_y: int = 24
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var grid: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var stride := segs_x + 1
	for iy in range(segs_y + 1):
		var v: float = float(iy) / float(segs_y)
		var y: float = -v * height
		# Raccolta morbida verso l'esterno all'altezza dell'embrasse (v ~ 0.62) + svasatura elegante in basso
		var tie_d: float = (v - 0.62) / 0.23
		var tie_bell: float = exp(-(tie_d * tie_d))
		var lower_flare: float = smoothstep(0.66, 1.0, v)
		var width_scale: float = 1.0 - tie_bell * 0.48 + lower_flare * 0.14
		var outward_pull: float = side_sign * (tie_bell * width * 0.24 + smoothstep(0.18, 0.58, v) * width * 0.06)
		for ix in range(segs_x + 1):
			var u: float = float(ix) / float(segs_x)
			var local_x: float = lerpf(-hw, hw, u) * width_scale
			# Il bordo esterno resta quasi verticale, il bordo interno disegna una curva drappeggiata naturale
			var inner_weight: float = (1.0 - u) if side_sign > 0.0 else u
			var x: float = local_x + outward_pull * (0.45 + 0.55 * inner_weight)
			# Pieghe asimmetriche profonde (3.5 onde principali + armonica asimmetrica + rilievo organico)
			var fold_amp: float = lerpf(0.056, 0.082, v) * (1.0 - tie_bell * 0.22)
			var primary_fold: float = sin(u * TAU * 3.25 + side_sign * 0.45) * fold_amp
			var secondary_fold: float = sin(u * TAU * 1.65 - v * 1.35 + side_sign * 1.1) * 0.022 * (0.35 + 0.65 * v)
			var waist_bulge: float = sin(clampf((v - 0.58) * 3.6, -PI * 0.5, PI * 0.5)) * 0.018 * tie_bell
			var z: float = primary_fold + secondary_fold + waist_bulge + lower_flare * 0.024 * inner_weight
			grid.append(Vector3(x, y, z))
			uvs.append(Vector2(u, v))
	for iy in range(segs_y):
		for ix in range(segs_x):
			var i0: int = iy * stride + ix
			var i1: int = i0 + 1
			var i2: int = i0 + stride
			var i3: int = i2 + 1
			st.set_uv(uvs[i0]); st.add_vertex(grid[i0])
			st.set_uv(uvs[i2]); st.add_vertex(grid[i2])
			st.set_uv(uvs[i1]); st.add_vertex(grid[i1])
			st.set_uv(uvs[i1]); st.add_vertex(grid[i1])
			st.set_uv(uvs[i2]); st.add_vertex(grid[i2])
			st.set_uv(uvs[i3]); st.add_vertex(grid[i3])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _build_tapered_beam_mesh(top_w: float, bot_w: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw0 := top_w * 0.5
	var hw1 := bot_w * 0.5
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(Vector3(-hw0, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(Vector3(hw0, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(Vector3(hw1, 0.0, length))

	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(Vector3(-hw0, 0.0, 0.0))
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(Vector3(hw1, 0.0, length))
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(Vector3(-hw1, 0.0, length))
	return st.commit()


static func add_lamp_halo(
	parent: Node3D,
	pos: Vector3,
	color: Color,
	radius: float = 0.85,
	alpha: float = 0.17
) -> Dictionary:
	# Alone radiale 3D morbido (UNSHADED, blend_mix, RGB <= 1.0, zero esplosioni su GLES3)
	var clamped_a := clampf(alpha, 0.08, 0.22)
	var safe_col := Color(
		clampf(color.r, 0.0, 0.98),
		clampf(color.g, 0.0, 0.96),
		clampf(color.b, 0.0, 0.94),
		clamped_a
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	mat.albedo_color = safe_col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.no_depth_test = false

	var qm := QuadMesh.new()
	var d := clampf(radius * 2.0, 0.65, 2.6)
	qm.size = Vector2(d, d)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return {
		"mesh": mi,
		"mat": mat,
		"color": Color(safe_col.r, safe_col.g, safe_col.b, 1.0),
		"base_alpha": clamped_a,
	}


static func update_window(
	rig: Dictionary,
	timeline_blend: float,
	elapsed: float,
	lightning_flash: float = 0.0,
	window_mood: Dictionary = {},
	volumetric_fog_active: bool = false
) -> void:
	var flash := clampf(lightning_flash, 0.0, 1.0)
	var past_sky_tint: Color = window_mood.get("past_sky_tint", Color(1.0, 1.0, 1.0, 1.0)) as Color
	var fut_sky_tint: Color = window_mood.get("fut_sky_tint", Color(1.0, 1.0, 1.0, 1.0)) as Color
	var rain_intensity: float = clampf(float(window_mood.get("rain_intensity", 1.0)), 0.0, 1.5)
	var moon_clarity: float = clampf(float(window_mood.get("moon_clarity", 1.0)), 0.5, 1.6)
	var past_night: float = clampf(float(window_mood.get("past_night", 0.0)), 0.0, 1.0)
	var extra_stars: float = clampf(float(window_mood.get("extra_stars", 0.0)), 0.0, 1.0)
	var shaft_past_col: Color = window_mood.get("shaft_past", Color(0.96, 0.79, 0.44, 1.0)) as Color
	var shaft_fut_col: Color = window_mood.get("shaft_fut", Color(0.60, 0.79, 0.98, 1.0)) as Color

	var gm: Material = rig.get("glass_mat")
	if gm is ShaderMaterial:
		var gsm := gm as ShaderMaterial
		gsm.set_shader_parameter("timeline", timeline_blend)
		# -25% luminosita finestra nel 2056 verso argento-azzurro lunare morbido (stop ritagli bianchi duri)
		gsm.set_shader_parameter("brightness", clampf(lerpf(0.94, 0.69, timeline_blend), 0.5, 1.0))
		gsm.set_shader_parameter("lightning_flash", flash)
		gsm.set_shader_parameter("past_sky_tint", past_sky_tint)
		gsm.set_shader_parameter("fut_sky_tint", fut_sky_tint)
		gsm.set_shader_parameter("rain_intensity", rain_intensity)
		gsm.set_shader_parameter("moon_clarity", moon_clarity)
		gsm.set_shader_parameter("past_night", past_night)
		gsm.set_shader_parameter("extra_stars", extra_stars)
	var ogm: Material = rig.get("optical_glass_mat")
	if ogm is ShaderMaterial:
		(ogm as ShaderMaterial).set_shader_parameter("timeline", timeline_blend)

	var ivy: Node3D = rig.get("ivy_2056")
	if ivy != null:
		ivy.visible = timeline_blend > 0.5

	# Brezza morbida sulle tende ancorate al bastone: 0.012m nel 1956, 0.048-0.064m nel 2056 (vetri rotti)
	var wind_f := smoothstep(0.25, 0.90, timeline_blend)
	var curtain_mats: Array = rig.get("curtain_mats", [])
	for cmi in range(curtain_mats.size()):
		var csm := curtain_mats[cmi] as ShaderMaterial
		if csm != null:
			var target_w: float = lerpf(0.012, 0.064 if cmi % 2 == 0 else 0.048, wind_f)
			csm.set_shader_parameter("timeline", timeline_blend)
			csm.set_shader_parameter("wind_strength", target_w)
	var curtain_pivots: Array = rig.get("curtain_pivots", [])
	for ci in range(curtain_pivots.size()):
		var cpiv := curtain_pivots[ci] as Node3D
		if cpiv != null:
			# Ancoraggio rigido al bastone: mai ruotare o scalare l'intero telo
			cpiv.rotation = Vector3.ZERO
			cpiv.scale = Vector3.ONE

	var str_mul := clampf(float(rig.get("shaft_strength", 1.0)), 0.55, 1.15)
	# 1956: fogliame esterno (±7% asimmetrico); 2056: passaggio lento nuvole davanti alla luna (±12% ~14s) + lampo lontano
	var sun_breath := 1.0 + sin(elapsed * 0.43) * 0.046 + sin(elapsed * 0.97 + 1.1) * 0.024
	var moon_breath := 1.0 + sin(elapsed * 0.44 + 0.6) * 0.12
	var breath := lerpf(sun_breath, moon_breath, timeline_blend) + flash * 0.35 * timeline_blend
	var shaft_col := shaft_past_col.lerp(shaft_fut_col, timeline_blend)
	shaft_col = shaft_col.lerp(Color(0.84, 0.91, 1.0, 1.0), flash * 0.42 * timeline_blend)
	# Riduce opacita dei vecchi coni mesh su Forward+ con nebbia volumetrica attiva (no doppio accumulo)
	var cone_vol_scale: float = 0.28 if volumetric_fog_active else 1.0
	var base_peak := lerpf(0.115, 0.155, timeline_blend) * str_mul * breath * lerpf(1.0, clampf(moon_clarity, 0.85, 1.25), timeline_blend) * cone_vol_scale

	var shaft_mats: Array = rig.get("shaft_mats", [])
	var alpha_muls: Array = rig.get("shaft_alpha_muls", [])
	for i in range(shaft_mats.size()):
		var sm := shaft_mats[i] as ShaderMaterial
		if sm != null:
			var mul: float = float(alpha_muls[i]) if i < alpha_muls.size() else 0.85
			sm.set_shader_parameter("shaft_color", shaft_col)
			sm.set_shader_parameter("peak_alpha", clampf(base_peak * mul, 0.018 if volumetric_fog_active else 0.075, 0.18))

	var dust_rig: Dictionary = rig.get("dust_rig", {})
	if not dust_rig.is_empty():
		update_dust_particles(dust_rig, timeline_blend)

	var win_phase: float = float(rig.get("win_phase", 0.0))
	var sway_wave: float = sin(elapsed * 0.84 + win_phase) * 0.72 + sin(elapsed * 1.41 + win_phase * 1.3) * 0.28
	var active_gobo: Texture2D = (rig.get("gobo_fut") as Texture2D) if timeline_blend > 0.5 else (rig.get("gobo_past") as Texture2D)

	var spot: SpotLight3D = rig.get("spot")
	if spot != null:
		spot.light_color = shaft_past_col.lerp(shaft_fut_col, timeline_blend).lerp(Color(0.84, 0.90, 1.0), flash * 0.45 * timeline_blend)
		spot.light_energy = clampf(lerpf(1.22, 1.12, timeline_blend) * str_mul * breath * lerpf(1.0, clampf(moon_clarity, 0.90, 1.24), timeline_blend), 0.0, 1.85)
		spot.light_specular = lerpf(0.30, 0.38, timeline_blend)
		spot.rotation.y = PI + sway_wave * 0.015
		spot.rotation.x = sin(elapsed * 0.58 + win_phase) * 0.008
		if bool(rig.get("spot_is_fp", false)) and active_gobo != null and spot.light_projector != active_gobo:
			spot.light_projector = active_gobo

	var pm: StandardMaterial3D = rig.get("pool_mat")
	if pm != null:
		if active_gobo != null and pm.albedo_texture != active_gobo:
			pm.albedo_texture = active_gobo
		var pool_scale := clampf(float(rig.get("pool_alpha_scale", 1.0)), 0.0, 1.0)
		var pool_col := shaft_past_col.lerp(shaft_fut_col, timeline_blend)
		var pool_a := lerpf(0.18, 0.115, timeline_blend) * str_mul * lerpf(1.0, pool_scale, timeline_blend) * (1.0 + flash * 0.25 * timeline_blend)
		pm.albedo_color = Color(pool_col.r, pool_col.g, pool_col.b, clampf(pool_a, 0.0, 0.28))

	var pool_mesh: MeshInstance3D = rig.get("pool_mesh") as MeshInstance3D
	if pool_mesh != null:
		var base_p: Vector3 = rig.get("pool_base_pos", pool_mesh.position) as Vector3
		pool_mesh.position = base_p + Vector3(sway_wave * 0.045, 0.0, sin(elapsed * 0.62 + win_phase) * 0.025)


static func add_framed_painting(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	size: Vector2,
	variant: int,
	ageable_list: Array[Dictionary],
	tilt_2056: float = 0.18
) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var frame_m := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.32, 0.21, 0.12), 0.78, 0.12))
	var gold_inlay := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.72, 0.56, 0.26), 0.38, 0.68))
	var canvas_m := MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.painting_tex(variant, false))

	MeshKit.box(root, Vector3(size.x + 0.14, size.y + 0.14, 0.045), Vector3.ZERO, frame_m, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(size.x + 0.05, size.y + 0.05, 0.052), Vector3.ZERO, gold_inlay, Vector3.ZERO, false)
	var canvas_mi := MeshKit.plane(root, size, Vector3(0.0, 0.0, 0.032), canvas_m, Vector3(PI * 0.5, 0.0, 0.0))
	var painting_glass := MeshKit.optical_glass_mat(Color(0.84, 0.86, 0.88), 0.0, 0.03, 0.28, 0.34, 1.0)
	var glass_mi := MeshKit.plane(root, size, Vector3(0.0, 0.0, 0.041), painting_glass, Vector3(PI * 0.5, 0.0, 0.0))
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return {
		"root": root,
		"canvas_mesh": canvas_mi,
		"canvas_mat": canvas_m,
		"variant": variant,
		"tilt_2056": tilt_2056,
	}


static func add_plaster_patch(parent: Node3D, pos: Vector3, rot_y: float, size: Vector2) -> MeshInstance3D:
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = ProcTextures.plaster_peel()
	pm.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 0.96
	pm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return MeshKit.plane(parent, size, pos, pm, Vector3(PI * 0.5, rot_y, 0.0))
