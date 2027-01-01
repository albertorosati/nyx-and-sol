class_name MeshKit
extends RefCounted

## Factory leggera per costruire diorami 3D in GDScript pulito (materiali opachi + ombre di contatto).

static var _radial_shadow_tex: GradientTexture2D = null
static var _rounded_rect_shadow_tex: ImageTexture = null


static func get_radial_shadow_texture() -> GradientTexture2D:
	if _radial_shadow_tex != null:
		return _radial_shadow_tex
	var grad := Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.26, 0.56, 0.82, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.88),
		Color(1.0, 1.0, 1.0, 0.44),
		Color(1.0, 1.0, 1.0, 0.11),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	_radial_shadow_tex = tex
	return _radial_shadow_tex


static func get_rounded_rect_shadow_texture() -> ImageTexture:
	if _rounded_rect_shadow_tex != null:
		return _rounded_rect_shadow_tex
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	# Rettangolo smussato centrato con sfumatura gaussiana morbida ai bordi (ideale per divani, librerie, isole, tavoli)
	var half_box := Vector2(0.28, 0.28)
	var corner_r: float = 0.09
	var inv_sz: float = 1.0 / float(sz - 1)
	for y in range(sz):
		var fy: float = float(y) * inv_sz - 0.5
		for x in range(sz):
			var fx: float = float(x) * inv_sz - 0.5
			var q := Vector2(absf(fx) - half_box.x, absf(fy) - half_box.y)
			var outside_d: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
			var inside_d: float = minf(maxf(q.x, q.y), 0.0)
			var sdf: float = outside_d + inside_d - corner_r
			var t: float = clampf(sdf / 0.16, 0.0, 1.0)
			# Nucleo denso sotto l'impronta + caduta gaussiana vellutata fino a 0.0 sul bordo quad
			var gauss: float = exp(-t * t * 4.4) * (1.0 - smoothstep(0.76, 1.0, t))
			var edge_guard: float = (1.0 - smoothstep(0.45, 0.50, absf(fx))) * (1.0 - smoothstep(0.45, 0.50, absf(fy)))
			var alpha: float = clampf(gauss * edge_guard, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_rounded_rect_shadow_tex = ImageTexture.create_from_image(img)
	return _rounded_rect_shadow_tex


static func is_desktop_forward_plus() -> bool:
	var has_rd: bool = RenderingServer.get_rendering_device() != null
	if not has_rd or OS.has_feature("android") or OS.has_feature("web"):
		return false
	var render_method: String = String(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	var cli_args: PackedStringArray = OS.get_cmdline_args()
	for i in range(cli_args.size()):
		if cli_args[i] == "--rendering-method" and i + 1 < cli_args.size():
			render_method = cli_args[i + 1]
		elif cli_args[i].begins_with("--rendering-method="):
			render_method = cli_args[i].get_slice("=", 1)
	return render_method == "forward_plus"


static func optical_glass_mat(
	tint: Color = Color(0.76, 0.84, 0.90),
	rain_mode: float = 0.0,
	base_alpha: float = 0.06,
	edge_alpha: float = 0.42,
	dust_strength: float = 0.50,
	uv_scale_val: float = 1.0
) -> ShaderMaterial:
	var sh := load("res://shaders/realistic_glass.gdshader") as Shader
	var sm := ShaderMaterial.new()
	sm.set_meta(&"glossy_category", "glass")
	if sh != null:
		sm.shader = sh
		sm.set_shader_parameter("tint_color", tint)
		sm.set_shader_parameter("timeline", 0.0)
		sm.set_shader_parameter("rain_mode", rain_mode)
		sm.set_shader_parameter("base_alpha", base_alpha)
		sm.set_shader_parameter("edge_alpha", edge_alpha)
		sm.set_shader_parameter("roughness_min", 0.04)
		sm.set_shader_parameter("roughness_max", 0.22)
		sm.set_shader_parameter("ior_fresnel", 4.2)
		sm.set_shader_parameter("dust_strength", dust_strength)
		sm.set_shader_parameter("uv_scale_val", uv_scale_val)
	return sm


static func set_subtree_layers(node: Node, layer_mask: int) -> void:
	if node == null:
		return
	if node is VisualInstance3D:
		var vi := node as VisualInstance3D
		vi.layers = layer_mask
	for child in node.get_children():
		set_subtree_layers(child, layer_mask)



static func stylized_material(
	base_color: Color,
	roughness: float = 0.88,
	tex: Texture2D = null,
	timeline: float = 0.0,
	uv_scale: Vector2 = Vector2.ONE,
	rim_strength: float = 0.055
) -> ShaderMaterial:
	var sh := load("res://shaders/stylized_diorama.gdshader") as Shader
	var sm := ShaderMaterial.new()
	if sh != null:
		sm.shader = sh
		sm.set_shader_parameter("albedo_color", base_color)
		sm.set_shader_parameter("timeline", timeline)
		sm.set_shader_parameter("uv_scale", uv_scale)
		sm.set_shader_parameter("roughness_value", clampf(roughness, 0.56, 1.0))
		sm.set_shader_parameter("painterly_strength", 0.032)
		sm.set_shader_parameter("rim_strength", rim_strength)
		sm.set_shader_parameter("is_floor", 0.0)
		if tex != null:
			sm.set_shader_parameter("albedo_texture", tex)
			sm.set_shader_parameter("texture_strength", 1.0)
		else:
			sm.set_shader_parameter("texture_strength", 0.0)
	return sm


static func stylized_from_standard(
	source: StandardMaterial3D,
	timeline: float = 0.0,
	rim_strength: float = 0.055
) -> ShaderMaterial:
	var uv_s := Vector2(source.uv1_scale.x, source.uv1_scale.y)
	if uv_s.length_squared() < 0.0001:
		uv_s = Vector2.ONE
	var sm := stylized_material(
		source.albedo_color,
		source.roughness,
		source.albedo_texture,
		timeline,
		uv_s,
		rim_strength
	)
	if source.roughness_texture != null:
		sm.set_shader_parameter("roughness_texture", source.roughness_texture)
		sm.set_shader_parameter("has_roughness_tex", 1.0)
	if source.normal_enabled and source.normal_texture != null:
		sm.set_shader_parameter("normal_texture", source.normal_texture)
		sm.set_shader_parameter("has_normal_tex", 1.0)
		sm.set_shader_parameter("normal_strength", clampf(source.normal_scale, 0.12, 1.2))
	if source.heightmap_enabled and source.heightmap_texture != null:
		sm.set_shader_parameter("height_texture", source.heightmap_texture)
		sm.set_shader_parameter("has_height_tex", 1.0)
		sm.set_shader_parameter("height_scale", clampf(source.heightmap_scale, 0.0, 0.032))
		sm.set_shader_parameter("parallax_enabled", 1.0 if is_desktop_forward_plus() else 0.0)
	if source.ao_enabled and source.ao_texture != null:
		sm.set_shader_parameter("ao_texture", source.ao_texture)
		sm.set_shader_parameter("has_ao_tex", 1.0)
		sm.set_shader_parameter("ao_strength", clampf(source.ao_light_affect if source.ao_light_affect > 0.05 else 0.55, 0.0, 1.0))
	var v_str: float = float(source.get_meta(&"velvet_strength", 0.0))
	if v_str > 0.01:
		sm.set_shader_parameter("velvet_strength", clampf(v_str, 0.0, 1.0))
	return sm


static func set_surface_albedo_tex(material: Material, tex: Texture2D) -> void:
	if material == null:
		return
	if material is ShaderMaterial:
		var sm := material as ShaderMaterial
		if sm.shader != null and (sm.shader.resource_path.ends_with("stylized_diorama.gdshader") or sm.shader.resource_path.ends_with("nyx_sol_surface.gdshader")):
			if tex != null:
				sm.set_shader_parameter("albedo_texture", tex)
				sm.set_shader_parameter("texture_strength", 1.0)
			else:
				sm.set_shader_parameter("texture_strength", 0.0)
	elif material is StandardMaterial3D:
		var std := material as StandardMaterial3D
		if std.albedo_texture != tex:
			std.albedo_texture = tex


static func set_surface_tint(material: Material, col: Color) -> void:
	if material == null:
		return
	if material is ShaderMaterial:
		var sm := material as ShaderMaterial
		if sm.shader != null and (sm.shader.resource_path.ends_with("stylized_diorama.gdshader") or sm.shader.resource_path.ends_with("nyx_sol_surface.gdshader")):
			sm.set_shader_parameter("albedo_color", col)
	elif material is StandardMaterial3D:
		(material as StandardMaterial3D).albedo_color = col


static func mat(
	color: Color,
	roughness: float = 0.86,
	metallic: float = 0.0,
	tex: Texture2D = null,
	emissive: Color = Color.BLACK,
	emissive_energy: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = clampf(roughness, 0.56, 0.98) if metallic < 0.25 else clampf(roughness, 0.14, 0.95)
	m.metallic = metallic
	if tex != null:
		m.albedo_texture = tex
	if emissive_energy > 0.0:
		m.emission_enabled = true
		m.emission = Color(
			clampf(emissive.r, 0.0, 0.95),
			clampf(emissive.g, 0.0, 0.95),
			clampf(emissive.b, 0.0, 0.95)
		)
		m.emission_energy_multiplier = minf(emissive_energy, 1.35)
	return m


static func register_ageable(
	list: Array[Dictionary],
	material: StandardMaterial3D,
	_future_tint: Color = Color(0.56, 0.65, 0.78),
	rough_delta: float = 0.10,
	future_override: Color = Color(-1.0, -1.0, -1.0)
) -> StandardMaterial3D:
	var base := material.albedo_color
	var lum := base.r * 0.299 + base.g * 0.587 + base.b * 0.114
	# Mantiene volume e leggibilita su toni scuri senza virarli al marrone/arancione (preserva petrolio, indaco, bosco)
	if lum < 0.20 and not material.clearcoat_enabled:
		base = base.lerp(Color(0.20, 0.22, 0.26), 0.28)
		material.albedo_color = base
		lum = base.r * 0.299 + base.g * 0.587 + base.b * 0.114
	var fut: Color
	var has_tex: bool = material.albedo_texture != null
	if future_override.r >= 0.0:
		var raw_ov := Color(future_override.r, future_override.g, future_override.b, base.a)
		var allow_high_mult: bool = material.has_meta(&"preserve_rug_tint_2056") or material.has_meta(&"textured_dark_wood_2056") or material.has_meta(&"textured_wall_2056")
		if (not allow_high_mult) and ModelMaterialAdapter.luminance(raw_ov) > ModelMaterialAdapter.MAX_2056_LUMA:
			fut = ModelMaterialAdapter.clamp_2056_color(raw_ov, "auto", has_tex)
		else:
			fut = raw_ov
	else:
		# Regola 2056 centralizzata: luminanza <= 0.26, roughness >= 0.84, saturazione fredda/polverosa
		fut = ModelMaterialAdapter.clamp_2056_color(base, "auto", has_tex)
	var past_met: float = material.metallic
	var is_real_metal: bool = past_met >= 0.35
	# Metalli veri: 1956 lucidi (metallic ~0.88, rough 0.24-0.34) -> 2056 ossidati realistici (metallic 0.55, rough 0.58)
	var fut_met: float = minf(past_met, 0.55) if is_real_metal else past_met
	var past_r: float = material.roughness if (is_real_metal or material.clearcoat_enabled) else clampf(material.roughness, 0.56, 0.98)
	var fut_r: float = clampf(maxf(material.roughness + 0.28, 0.58), 0.54, 0.66) if is_real_metal else ModelMaterialAdapter.clamp_2056_roughness(material.roughness, rough_delta)
	list.append({
		"mat": material,
		"shader_mat": null,
		"past_color": base,
		"future_color": fut,
		"past_rough": past_r,
		"future_rough": fut_r,
		"past_metallic": past_met,
		"future_metallic": fut_met,
	})
	return material


static func link_ageable_shader(list: Array[Dictionary], source: StandardMaterial3D, stylized: ShaderMaterial) -> void:
	for entry in list:
		if entry.get("mat") == source:
			entry["shader_mat"] = stylized


static func set_ageable_albedo_tex(list: Array[Dictionary], source: Material, tex: Texture2D) -> void:
	if source == null:
		return
	set_surface_albedo_tex(source, tex)
	for entry in list:
		if entry.get("mat") == source:
			var sm: ShaderMaterial = entry.get("shader_mat") as ShaderMaterial
			if sm != null:
				set_surface_albedo_tex(sm, tex)


static func apply_ageable(list: Array[Dictionary], blend: float) -> void:
	for entry in list:
		var col: Color = (entry["past_color"] as Color).lerp(entry["future_color"] as Color, blend)
		var rough: float = lerpf(float(entry["past_rough"]), float(entry["future_rough"]), blend)
		var m: Material = entry.get("mat")
		if m is StandardMaterial3D:
			var std := m as StandardMaterial3D
			std.albedo_color = col
			std.roughness = rough
			if entry.has("past_metallic") and entry.has("future_metallic"):
				std.metallic = lerpf(float(entry["past_metallic"]), float(entry["future_metallic"]), blend)
			if entry.has("past_clearcoat") and entry.has("future_clearcoat"):
				std.clearcoat = lerpf(float(entry["past_clearcoat"]), float(entry["future_clearcoat"]), blend)
			if entry.has("past_clearcoat_rough") and entry.has("future_clearcoat_rough"):
				std.clearcoat_roughness = lerpf(float(entry["past_clearcoat_rough"]), float(entry["future_clearcoat_rough"]), blend)
			if entry.has("future_rough_tex"):
				var want_tex: Texture2D = (entry.get("future_rough_tex") as Texture2D) if blend >= 0.45 else (entry.get("past_rough_tex") as Texture2D)
				if std.roughness_texture != want_tex:
					std.roughness_texture = want_tex
		elif m is ShaderMaterial:
			var sm0 := m as ShaderMaterial
			if sm0.shader != null and sm0.shader.resource_path.ends_with("stylized_diorama.gdshader"):
				sm0.set_shader_parameter("albedo_color", col)
				sm0.set_shader_parameter("roughness_value", clampf(rough, 0.42, 0.98))
		var sm: ShaderMaterial = entry.get("shader_mat")
		if sm != null and sm.shader != null and sm.shader.resource_path.ends_with("stylized_diorama.gdshader"):
			sm.set_shader_parameter("albedo_color", col)
			sm.set_shader_parameter("roughness_value", clampf(rough, 0.42, 0.98))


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
	radial_segments: int = 12,
	cast_shadow: bool = true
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
	# Disattiva automaticamente le ombre sui cilindri sottilissimi/micro (astine, fili, steli) per evitare righe nere seghettate
	var is_micro := maxf(top_r, bot_r) <= 0.045
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast_shadow and not is_micro) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func sphere(
	parent: Node3D,
	radius: float,
	pos: Vector3,
	material: Material,
	scale_vec: Vector3 = Vector3.ONE,
	cast_shadow: bool = true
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
	var is_micro := radius <= 0.075
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast_shadow and not is_micro) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


static func contact_shadow(
	parent: Node3D,
	size: Vector2,
	pos: Vector3,
	alpha: float = 0.54,
	rounded_rect: bool = false
) -> MeshInstance3D:
	var sm := StandardMaterial3D.new()
	sm.set_meta(&"glossy_category", "fx")
	sm.albedo_texture = get_rounded_rect_shadow_texture() if rounded_rect else get_radial_shadow_texture()
	# Ombra di contatto rasoterra color ombra stanza (#0d1118)
	sm.albedo_color = Color(0.051, 0.067, 0.094, clampf(alpha, 0.34, 0.68))
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sm.no_depth_test = false
	var p := Vector3(pos.x, maxf(pos.y, 0.005), pos.z)
	var mi := plane(parent, size, p, sm)
	mi.set_meta(&"is_contact_shadow", true)
	mi.set_meta(&"shadow_size_xz", size)
	return mi


static func thick_rug(
	parent: Node3D,
	size: Vector2,
	pos: Vector3,
	material: Material,
	rot: Vector3 = Vector3.ZERO,
	thickness: float = 0.012
) -> MeshInstance3D:
	# Tappeto 3D spesso (~1.2 cm) con bordi smussati morbidi che riceve tutte le ombre dei mobili e dei gatti
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = size.x * 0.5
	var hd: float = size.y * 0.5
	var bevel: float = minf(0.042, minf(hw, hd) * 0.14)
	var iw: float = maxf(0.05, hw - bevel)
	var id: float = maxf(0.05, hd - bevel)
	var y_top: float = 0.0
	var y_bot: float = -clampf(thickness, 0.008, 0.022)
	var xs: PackedFloat32Array = PackedFloat32Array([-hw, -iw, iw, hw])
	var zs: PackedFloat32Array = PackedFloat32Array([-hd, -id, id, hd])
	var us: PackedFloat32Array = PackedFloat32Array([0.0, bevel / maxf(size.x, 0.1), 1.0 - bevel / maxf(size.x, 0.1), 1.0])
	var vs: PackedFloat32Array = PackedFloat32Array([0.0, bevel / maxf(size.y, 0.1), 1.0 - bevel / maxf(size.y, 0.1), 1.0])
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for iz in range(4):
		for ix in range(4):
			var on_outer: bool = (ix == 0 or ix == 3 or iz == 0 or iz == 3)
			verts.append(Vector3(xs[ix], y_bot if on_outer else y_top, zs[iz]))
			uvs.append(Vector2(us[ix], vs[iz]))
	for iz in range(3):
		for ix in range(3):
			var i0: int = iz * 4 + ix
			var i1: int = i0 + 1
			var i2: int = i0 + 4
			var i3: int = i2 + 1
			st.set_uv(uvs[i0]); st.add_vertex(verts[i0])
			st.set_uv(uvs[i1]); st.add_vertex(verts[i1])
			st.set_uv(uvs[i2]); st.add_vertex(verts[i2])
			st.set_uv(uvs[i1]); st.add_vertex(verts[i1])
			st.set_uv(uvs[i3]); st.add_vertex(verts[i3])
			st.set_uv(uvs[i2]); st.add_vertex(verts[i2])
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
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
		Color(0.84, 0.66, 0.30) if is_brass else Color(0.42, 0.46, 0.52),
		0.24 if is_brass else 0.42,
		0.90,
		null,
		Color(0.40, 0.26, 0.06) if is_brass else Color(0.12, 0.18, 0.26),
		0.22
	)
	cyl(root, 0.055, 0.055, 0.022, Vector3(-0.08, 0.0, 0.0), kmat, Vector3(0, 0, 0), 12)
	cyl(root, 0.014, 0.014, 0.20, Vector3(0.04, 0.0, 0.0), kmat, Vector3(0, 0, PI * 0.5), 8)
	box(root, Vector3(0.022, 0.02, 0.05), Vector3(0.10, 0.0, 0.03), kmat)
	box(root, Vector3(0.022, 0.02, 0.04), Vector3(0.13, 0.0, 0.025), kmat)
	root.scale = Vector3.ONE * scale_val
	return root


static func build_exit_door(parent: Node3D, pos: Vector3, rot_y: float = 0.0, ageable_list: Array[Dictionary] = []) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var walnut_alb := ProcTextures.wood_walnut_albedo()
	var walnut_nrm := ProcTextures.wood_walnut_normal()
	var walnut_rgh := ProcTextures.wood_walnut_roughness()
	var frame_mat := mat(Color(0.68, 0.54, 0.43), 1.0, 0.0, walnut_alb)
	frame_mat.normal_enabled = true
	frame_mat.normal_texture = walnut_nrm
	frame_mat.normal_scale = 0.44
	frame_mat.roughness = 1.0
	frame_mat.roughness_texture = walnut_rgh
	frame_mat.metallic_specular = 0.16
	var leaf_mat := mat(Color(0.80, 0.66, 0.54), 1.0, 0.0, walnut_alb)
	leaf_mat.normal_enabled = true
	leaf_mat.normal_texture = walnut_nrm
	leaf_mat.normal_scale = 0.40
	leaf_mat.roughness = 1.0
	leaf_mat.roughness_texture = walnut_rgh
	leaf_mat.metallic_specular = 0.18
	var panel_mat := mat(Color(0.62, 0.49, 0.39), 1.0, 0.0, walnut_alb)
	panel_mat.normal_enabled = true
	panel_mat.normal_texture = walnut_nrm
	panel_mat.normal_scale = 0.46
	panel_mat.roughness = 1.0
	panel_mat.roughness_texture = walnut_rgh
	panel_mat.metallic_specular = 0.14
	var mold_hi_mat := mat(Color(0.52, 0.41, 0.32), 1.0, 0.0, walnut_alb)
	mold_hi_mat.normal_enabled = true
	mold_hi_mat.normal_texture = walnut_nrm
	mold_hi_mat.normal_scale = 0.36
	mold_hi_mat.roughness = 1.0
	mold_hi_mat.roughness_texture = walnut_rgh
	mold_hi_mat.metallic_specular = 0.16
	var brass := mat(Color(0.84, 0.66, 0.28), 0.26, 0.88)
	if not ageable_list.is_empty():
		# Nel 2056 stipiti, battenti e pannelli incassati restano coesi in noce/ardesia leggibile
		frame_mat.set_meta(&"textured_dark_wood_2056", true)
		leaf_mat.set_meta(&"textured_dark_wood_2056", true)
		panel_mat.set_meta(&"textured_dark_wood_2056", true)
		mold_hi_mat.set_meta(&"textured_dark_wood_2056", true)
		frame_mat = register_ageable(ageable_list, frame_mat, Color(0.56, 0.65, 0.78), 0.20, Color(0.125, 0.138, 0.165))
		leaf_mat = register_ageable(ageable_list, leaf_mat, Color(0.56, 0.65, 0.78), 0.22, Color(0.145, 0.158, 0.188))
		panel_mat = register_ageable(ageable_list, panel_mat, Color(0.56, 0.65, 0.78), 0.22, Color(0.112, 0.124, 0.150))
		mold_hi_mat = register_ageable(ageable_list, mold_hi_mat, Color(0.56, 0.65, 0.78), 0.24, Color(0.105, 0.118, 0.142))
		brass = register_ageable(ageable_list, brass)
	var glow_mat := mat(Color(0.88, 0.78, 0.56), 0.92, 0.0, null, Color(0.92, 0.76, 0.46), 0.0)
	glow_mat.metallic_specular = 0.08
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Stipiti & architrave con spessore e modanatura 3D incassata (ombre spente per non tagliare il pavimento)
	box(root, Vector3(0.26, 2.98, 0.34), Vector3(-1.14, 1.49, 0.0), frame_mat, Vector3.ZERO, false)
	box(root, Vector3(0.26, 2.98, 0.34), Vector3(1.14, 1.49, 0.0), frame_mat, Vector3.ZERO, false)
	box(root, Vector3(0.08, 2.90, 0.40), Vector3(-1.02, 1.45, 0.03), mold_hi_mat, Vector3.ZERO, false)
	box(root, Vector3(0.08, 2.90, 0.40), Vector3(1.02, 1.45, 0.03), mold_hi_mat, Vector3.ZERO, false)
	box(root, Vector3(2.64, 0.30, 0.40), Vector3(0.0, 2.99, 0.0), frame_mat, Vector3.ZERO, false)
	box(root, Vector3(2.48, 0.08, 0.45), Vector3(0.0, 3.12, 0.035), mold_hi_mat, Vector3.ZERO, false)
	box(root, Vector3(2.16, 0.07, 0.40), Vector3(0.0, 2.86, 0.02), mold_hi_mat, Vector3.ZERO, false)
	box(root, Vector3(2.24, 0.035, 0.40), Vector3(0.0, 0.018, 0.04), frame_mat, Vector3.ZERO, false)

	# Luce morbida del passaggio aperto (controllata, mai bruciata)
	var portal := plane(root, Vector2(1.96, 2.74), Vector3(0.0, 1.40, -0.06), glow_mat, Vector3(PI * 0.5, 0, 0))
	portal.visible = false

	# Lama di luce che si allunga sul pavimento davanti alla porta quando si apre
	var spill_mat := StandardMaterial3D.new()
	spill_mat.albedo_texture = get_radial_shadow_texture()
	spill_mat.albedo_color = Color(0.96, 0.82, 0.54, 0.0)
	spill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var floor_spill := plane(root, Vector2(2.35, 3.10), Vector3(0.0, 0.015, 1.35), spill_mat)
	floor_spill.visible = false

	# Pulviscolo luminoso dalla soglia aperta (CPUParticles3D leggero)
	var portal_dust := CPUParticles3D.new()
	portal_dust.position = Vector3(0.0, 1.15, 0.35)
	portal_dust.amount = 10
	portal_dust.lifetime = 1.9
	portal_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	portal_dust.emission_box_extents = Vector3(0.85, 0.95, 0.28)
	portal_dust.direction = Vector3(0.0, 0.35, 0.85)
	portal_dust.spread = 36.0
	portal_dust.gravity = Vector3(0.0, 0.04, 0.0)
	portal_dust.initial_velocity_min = 0.14
	portal_dust.initial_velocity_max = 0.34
	portal_dust.scale_amount_min = 0.72
	portal_dust.scale_amount_max = 1.25
	var pq := QuadMesh.new()
	pq.size = Vector2(0.075, 0.075)
	portal_dust.mesh = pq
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = get_radial_shadow_texture()
	pmat.albedo_color = Color(0.98, 0.86, 0.58, 0.72)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	portal_dust.material_override = pmat
	portal_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	portal_dust.emitting = false
	portal_dust.visible = false
	root.add_child(portal_dust)

	# Due ante incernierate in noce PBR con veri pannelli incassati 3D, montanti/traverse sporgenti e maniglie d'ottone con placca
	var left_pivot := Node3D.new()
	left_pivot.position = Vector3(-0.98, 0.0, 0.02)
	root.add_child(left_pivot)
	# Specchiatura centrale arretrata + montanti/traverse sporgenti in vero rilievo 3D (zero contorni piatti!)
	box(left_pivot, Vector3(0.94, 2.76, 0.072), Vector3(0.48, 1.38, -0.008), panel_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.14, 2.78, 0.116), Vector3(0.07, 1.39, 0.004), leaf_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.14, 2.78, 0.116), Vector3(0.89, 1.39, 0.004), leaf_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.70, 0.24, 0.116), Vector3(0.48, 0.12, 0.004), leaf_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.70, 0.22, 0.116), Vector3(0.48, 1.34, 0.004), leaf_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.70, 0.20, 0.116), Vector3(0.48, 2.68, 0.004), leaf_mat, Vector3.ZERO, false)
	# Sottile cornice smussata interna scura (scava la profondità del pannello senza bordi arancioni)
	box(left_pivot, Vector3(0.56, 0.98, 0.090), Vector3(0.48, 2.01, -0.002), mold_hi_mat, Vector3.ZERO, false)
	box(left_pivot, Vector3(0.56, 0.84, 0.090), Vector3(0.48, 0.72, -0.002), mold_hi_mat, Vector3.ZERO, false)
	# Placca + maniglia a leva in ottone brunito che cattura la luce laterale
	box(left_pivot, Vector3(0.052, 0.24, 0.016), Vector3(0.87, 1.18, 0.068), brass, Vector3.ZERO, false)
	cyl(left_pivot, 0.012, 0.012, 0.052, Vector3(0.87, 1.21, 0.092), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
	cyl(left_pivot, 0.013, 0.010, 0.125, Vector3(0.81, 1.21, 0.114), brass, Vector3(0.0, 0.0, PI * 0.5), 10, false)
	sphere(left_pivot, 0.015, Vector3(0.87, 1.21, 0.114), brass, Vector3.ONE, false)

	var right_pivot := Node3D.new()
	right_pivot.position = Vector3(0.98, 0.0, 0.02)
	root.add_child(right_pivot)
	box(right_pivot, Vector3(0.94, 2.76, 0.072), Vector3(-0.48, 1.38, -0.008), panel_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.14, 2.78, 0.116), Vector3(-0.07, 1.39, 0.004), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.14, 2.78, 0.116), Vector3(-0.89, 1.39, 0.004), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.70, 0.24, 0.116), Vector3(-0.48, 0.12, 0.004), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.70, 0.22, 0.116), Vector3(-0.48, 1.34, 0.004), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.70, 0.20, 0.116), Vector3(-0.48, 2.68, 0.004), leaf_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.56, 0.98, 0.090), Vector3(-0.48, 2.01, -0.002), mold_hi_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.56, 0.84, 0.090), Vector3(-0.48, 0.72, -0.002), mold_hi_mat, Vector3.ZERO, false)
	box(right_pivot, Vector3(0.052, 0.24, 0.016), Vector3(-0.87, 1.18, 0.068), brass, Vector3.ZERO, false)
	cyl(right_pivot, 0.012, 0.012, 0.052, Vector3(-0.87, 1.21, 0.092), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
	cyl(right_pivot, 0.013, 0.010, 0.125, Vector3(-0.81, 1.21, 0.114), brass, Vector3(0.0, 0.0, PI * 0.5), 10, false)
	sphere(right_pivot, 0.015, Vector3(-0.87, 1.21, 0.114), brass, Vector3.ONE, false)

	return {
		"root": root,
		"left_pivot": left_pivot,
		"right_pivot": right_pivot,
		"portal": portal,
		"glow_mat": glow_mat,
		"floor_spill": floor_spill,
		"spill_mat": spill_mat,
		"portal_dust": portal_dust,
		"open_t": 0.0,
	}


static func update_exit_door(door: Dictionary, unlocked: bool, dt: float) -> void:
	var target: float = 1.0 if unlocked else 0.0
	var cur: float = move_toward(float(door["open_t"]), target, dt * 1.35)
	door["open_t"] = cur
	var lp: Node3D = door["left_pivot"]
	var rp: Node3D = door["right_pivot"]
	lp.rotation.y = -cur * 0.62
	rp.rotation.y = cur * 0.62
	var portal: MeshInstance3D = door["portal"]
	portal.visible = cur > 0.08
	var gm: Material = door["glow_mat"]
	if gm is StandardMaterial3D:
		(gm as StandardMaterial3D).emission_energy_multiplier = cur * 0.86
	var fspill: MeshInstance3D = door.get("floor_spill") as MeshInstance3D
	var smat: StandardMaterial3D = door.get("spill_mat") as StandardMaterial3D
	if fspill != null and smat != null:
		fspill.visible = cur > 0.08
		fspill.scale = Vector3(lerpf(0.55, 1.15, cur), 1.0, lerpf(0.30, 1.25, cur))
		smat.albedo_color = Color(0.96, 0.82, 0.54, cur * 0.44)
	var pdust: CPUParticles3D = door.get("portal_dust") as CPUParticles3D
	if pdust != null:
		pdust.visible = cur > 0.16
		pdust.emitting = cur > 0.16

