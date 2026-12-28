class_name SceneryKit
extends RefCounted

## Kit scenografico cinematografico per Nyx & Sol (Godot 4.3 WebGL2 Compatibility).
## Costruisce pareti alte a tutta inquadratura (zero effetto scatola galleggiante),
## boiserie modanate, finestre incassate con davanzale/tende, fasci volumetrici morbidi,
## pulviscolo animato, quadri che si inclinano nel 2056 e intonaco scrostato.


static func stylized_surface(source: Material, fallback_color: Color = Color(0.72, 0.64, 0.51), roughness: float = 0.88) -> ShaderMaterial:
	if source is ShaderMaterial:
		return source as ShaderMaterial
	if source is StandardMaterial3D:
		var sm := source as StandardMaterial3D
		return MeshKit.stylized_from_standard(sm)
	return MeshKit.stylized_material(fallback_color, roughness)


static func apply_stylized_palette(root: Node, timeline: float = 0.0) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var override_mat := mi.material_override
		if override_mat is StandardMaterial3D:
			var sm := override_mat as StandardMaterial3D
			if sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.emission_energy_multiplier <= 0.02 and sm.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				mi.material_override = MeshKit.stylized_from_standard(sm, timeline)
		var surface_count := mi.mesh.get_surface_count() if mi.mesh != null else 0
		for si in range(surface_count):
			var surf_mat := mi.get_surface_override_material(si)
			if surf_mat is StandardMaterial3D:
				var ss := surf_mat as StandardMaterial3D
				if ss.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and ss.emission_energy_multiplier <= 0.02 and ss.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
					mi.set_surface_override_material(si, MeshKit.stylized_from_standard(ss, timeline))
	for child in root.get_children():
		apply_stylized_palette(child, timeline)


static func apply_stylized_timeline(root: Node, timeline: float) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		var override_mat := mi.material_override
		if override_mat is ShaderMaterial:
			var sm := override_mat as ShaderMaterial
			if sm.shader != null and sm.shader.resource_path.ends_with("stylized_diorama.gdshader"):
				sm.set_shader_parameter("timeline", timeline)
		var surface_count := mi.mesh.get_surface_count() if mi.mesh != null else 0
		for si in range(surface_count):
			var surf_mat := mi.get_surface_override_material(si)
			if surf_mat is ShaderMaterial:
				var ss := surf_mat as ShaderMaterial
				if ss.shader != null and ss.shader.resource_path.ends_with("stylized_diorama.gdshader"):
					ss.set_shader_parameter("timeline", timeline)
	for child in root.get_children():
		apply_stylized_timeline(child, timeline)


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
	include_east_wall: bool = true
) -> void:
	var hw := room_width * 0.5
	var hd := room_depth * 0.5
	var south_ext := 6.4
	var total_depth := room_depth + south_ext
	var floor_center_z := south_ext * 0.5
	var wall_len_z := total_depth + 0.8
	var wall_cz := floor_center_z
	var floor_stylized := stylized_surface(floor_mat, Color(0.42, 0.30, 0.20), 0.94)
	var lower_stylized := stylized_surface(lower_wall_mat, Color(0.78, 0.72, 0.62), 0.92)
	var upper_stylized := stylized_surface(upper_wall_mat, Color(0.38, 0.43, 0.51), 0.92)
	var trim_stylized := stylized_surface(trim_mat, Color(0.24, 0.15, 0.10), 0.88)

	# Pavimento esteso verso Sud (riempie sempre il bordo inferiore, zero vuoto esterno!)
	MeshKit.plane(parent, Vector2(room_width + 1.4, total_depth + 1.0), Vector3(0.0, 0.0, floor_center_z), floor_stylized)
	# Sottopavimento opaco senza ombre
	MeshKit.box(parent, Vector3(room_width + 1.6, 0.36, total_depth + 1.2), Vector3(0.0, -0.20, floor_center_z), trim_stylized, Vector3.ZERO, false)

	# Fake AO pittorico: giunzioni pavimento-muro e angoli verticali.
	var ao_mat := StandardMaterial3D.new()
	ao_mat.albedo_color = Color(0.08, 0.065, 0.055, 0.34)
	ao_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var ao_north := MeshKit.plane(parent, Vector2(room_width + 0.8, 0.56), Vector3(0.0, 0.28, -hd - 0.34), ao_mat, Vector3(PI * 0.5, 0.0, 0.0))
	ao_north.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for cx in [-hw - 0.14, hw + 0.14]:
		var corner := MeshKit.box(parent, Vector3(0.18, 5.8, 0.22), Vector3(cx, 3.0, -hd - 0.36), ao_mat, Vector3.ZERO, false)
		corner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ao_west := MeshKit.plane(parent, Vector2(wall_len_z, 0.56), Vector3(-hw - 0.34, 0.28, wall_cz), ao_mat, Vector3(PI * 0.5, PI * 0.5, 0.0))
	ao_west.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if include_east_wall:
		var ao_east := MeshKit.plane(parent, Vector2(wall_len_z, 0.56), Vector3(hw + 0.34, 0.28, wall_cz), ao_mat, Vector3(PI * 0.5, PI * 0.5, 0.0))
		ao_east.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var upper_h := wall_height - dado_height
	var upper_y := dado_height + upper_h * 0.5

	# --- PARETE NORD (z = -hd) ---
	MeshKit.box(parent, Vector3(room_width + 1.0, dado_height, 0.34), Vector3(0.0, dado_height * 0.5, -hd - 0.17), lower_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.14, 0.38), Vector3(0.0, 0.07, -hd - 0.14), trim_stylized, Vector3.ZERO, false) # Battiscopa
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.09, 0.42), Vector3(0.0, dado_height + 0.02, -hd - 0.14), trim_stylized, Vector3.ZERO, false) # Modanatura boiserie
	MeshKit.box(parent, Vector3(room_width + 1.0, upper_h, 0.34), Vector3(0.0, upper_y, -hd - 0.17), upper_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.18, 0.44), Vector3(0.0, 5.45, -hd - 0.13), trim_stylized, Vector3.ZERO, false) # Cornicione alto

	# --- PARETE OVEST (x = -hw) ---
	MeshKit.box(parent, Vector3(0.34, dado_height, wall_len_z), Vector3(-hw - 0.17, dado_height * 0.5, wall_cz), lower_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.38, 0.14, wall_len_z), Vector3(-hw - 0.14, 0.07, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.42, 0.09, wall_len_z), Vector3(-hw - 0.14, dado_height + 0.02, wall_cz), trim_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.34, upper_h, wall_len_z), Vector3(-hw - 0.17, upper_y, wall_cz), upper_stylized, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.44, 0.18, wall_len_z), Vector3(-hw - 0.13, 5.45, wall_cz), trim_stylized, Vector3.ZERO, false)

	# --- PARETE EST (x = +hw, vista dall'interno: camera sta a x < +5.2, zero occlusione e sigilla il lato destro!) ---
	if include_east_wall:
		MeshKit.box(parent, Vector3(0.34, dado_height, wall_len_z), Vector3(hw + 0.17, dado_height * 0.5, wall_cz), lower_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.38, 0.14, wall_len_z), Vector3(hw + 0.14, 0.07, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.42, 0.09, wall_len_z), Vector3(hw + 0.14, dado_height + 0.02, wall_cz), trim_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.34, upper_h, wall_len_z), Vector3(hw + 0.17, upper_y, wall_cz), upper_stylized, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.44, 0.18, wall_len_z), Vector3(hw + 0.13, 5.45, wall_cz), trim_stylized, Vector3.ZERO, false)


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

	var frame_wood := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.22, 0.14, 0.09), 0.84, 0.0, ProcTextures.wood_grain(Color(0.26, 0.16, 0.10), Color(0.15, 0.09, 0.06))))
	var recess_dark := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.16, 0.11, 0.08), 0.90))
	var brass := MeshKit.mat(Color(0.76, 0.60, 0.26), 0.26, 0.86)

	var depth: float = 0.22
	var frame_t: float = 0.12
	var hw := width * 0.5
	var hh := height * 0.5

	# Cornice spessa e incasso profondo (nessuna ombra nera sul pavimento)
	MeshKit.box(root, Vector3(frame_t, height + frame_t * 2.0, depth), Vector3(-hw - frame_t * 0.5, 0.0, depth * 0.5 - 0.02), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(frame_t, height + frame_t * 2.0, depth), Vector3(hw + frame_t * 0.5, 0.0, depth * 0.5 - 0.02), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width + frame_t * 2.4, frame_t * 1.15, depth + 0.04), Vector3(0.0, hh + frame_t * 0.55, depth * 0.5), frame_wood, Vector3.ZERO, false)

	# Imbotte interno (dà profondità reale alla finestra)
	MeshKit.box(root, Vector3(0.05, height, depth * 0.85), Vector3(-hw + 0.02, 0.0, depth * 0.42), recess_dark, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(0.05, height, depth * 0.85), Vector3(hw - 0.02, 0.0, depth * 0.42), recess_dark, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width, 0.05, depth * 0.85), Vector3(0.0, hh - 0.02, depth * 0.42), recess_dark, Vector3.ZERO, false)

	# Davanzale sporgente modanato
	MeshKit.box(root, Vector3(width + frame_t * 3.0, 0.09, depth + 0.24), Vector3(0.0, -hh - 0.05, depth * 0.5 + 0.09), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width + frame_t * 2.0, 0.08, 0.08), Vector3(0.0, -hh - 0.13, depth * 0.5 + 0.03), recess_dark, Vector3.ZERO, false)
	var sill_detail_mat := MeshKit.mat(Color(0.48, 0.40, 0.28), 0.76)
	var pot_mat := MeshKit.mat(Color(0.44, 0.46, 0.38), 0.94)
	MeshKit.cyl(root, 0.065, 0.085, 0.16, Vector3(hw * 0.64, -hh - 0.02, depth * 0.5 + 0.18), pot_mat, Vector3.ZERO, 12)
	MeshKit.box(root, Vector3(0.38, 0.055, 0.22), Vector3(-hw * 0.62, -hh - 0.015, depth * 0.5 + 0.17), sill_detail_mat, Vector3(0.0, -0.12, 0.05), false)

	# Vetro morbido (mai bianco bruciato)
	var glass_sh := load("res://shaders/window_glass.gdshader") as Shader
	var glass_mat := ShaderMaterial.new()
	if glass_sh != null:
		glass_mat.shader = glass_sh
	glass_mat.set_shader_parameter("timeline", 0.0)
	glass_mat.set_shader_parameter("elapsed", 0.0)
	glass_mat.set_shader_parameter("alpha", 0.20)
	MeshKit.plane(root, Vector2(width - 0.04, height - 0.04), Vector3(0.0, 0.0, 0.03), glass_mat, Vector3(PI * 0.5, 0.0, 0.0))

	# Ombra gobo mobile sul pavimento: montanti combinati con rami mossi dal vento.
	var gobo_sh := load("res://shaders/window_gobo.gdshader") as Shader
	var gobo_mat := ShaderMaterial.new()
	if gobo_sh != null:
		gobo_mat.shader = gobo_sh
		gobo_mat.set_shader_parameter("timeline", 0.0)
		gobo_mat.set_shader_parameter("elapsed", 0.0)
		gobo_mat.set_shader_parameter("strength", 0.055)
	var gobo_plane := MeshKit.plane(root, Vector2(width * 3.25, height * 2.25), Vector3(0.0, -hh - 0.20, 2.75), gobo_mat)
	gobo_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Parallasse esterno reale dietro il vetro: cielo, luna, foschia e rami.
	var world_sh := load("res://shaders/window_world.gdshader") as Shader
	var world_mat := ShaderMaterial.new()
	if world_sh != null:
		world_mat.shader = world_sh
		world_mat.set_shader_parameter("timeline", 0.0)
		world_mat.set_shader_parameter("elapsed", 0.0)
	var world_plane := MeshKit.plane(root, Vector2(width - 0.10, height - 0.10), Vector3(0.0, 0.0, -0.12), world_mat, Vector3(PI * 0.5, 0.0, 0.0))
	world_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var overlay_sh := load("res://shaders/window_glass_overlay.gdshader") as Shader
	var overlay_mat := ShaderMaterial.new()
	if overlay_sh != null:
		overlay_mat.shader = overlay_sh
		overlay_mat.set_shader_parameter("timeline", 0.0)
	var overlay_plane := MeshKit.plane(root, Vector2(width - 0.03, height - 0.03), Vector3(0.0, 0.0, 0.052), overlay_mat, Vector3(PI * 0.5, 0.0, 0.0))
	overlay_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Fasci di luce morbidi in-shader: nessun disco/alone geometrico, alpha sicura su GLES3.
	var shaft_sh := load("res://shaders/light_shaft.gdshader") as Shader
	var shaft_mat := ShaderMaterial.new()
	var shaft_mats: Array[ShaderMaterial] = []
	if shaft_sh != null:
		shaft_mat.shader = shaft_sh
		shaft_mat.set_shader_parameter("shaft_color", Color(1.0, 0.74, 0.42, 0.28))
		shaft_mat.set_shader_parameter("timeline", 0.0)
		shaft_mat.set_shader_parameter("fade_length", 1.45)
		shaft_mats.append(shaft_mat)
		for si in range(2):
			var extra_mat := ShaderMaterial.new()
			extra_mat.shader = shaft_sh
			extra_mat.set_shader_parameter("shaft_color", Color(1.0, 0.74, 0.42, 0.24 if si == 0 else 0.20))
			extra_mat.set_shader_parameter("timeline", 0.0)
			extra_mat.set_shader_parameter("fade_length", 1.60 + float(si) * 0.18)
			extra_mat.set_shader_parameter("phase", 0.85 + float(si) * 1.70)
			shaft_mats.append(extra_mat)

	var shaft_planes: Array[MeshInstance3D] = []
	for si in range(shaft_mats.size()):
		var sx := (float(si) - 1.0) * width * 0.18
		var sz := 1.05 + float(si) * 0.22
		var shaft_plane := MeshKit.plane(
			root,
			Vector2(width * (1.28 + float(si) * 0.12), height * (3.05 + float(si) * 0.18)),
			Vector3(sx, -height * 0.95, sz),
			shaft_mats[si],
			Vector3(PI * 0.5 + 0.14 + float(si) * 0.025, 0.0, 0.08 * (float(si) - 1.0))
		)
		shaft_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft_planes.append(shaft_plane)

	# Polvere viva compatibile con Android: CPU-only, quad billboard, alpha bassa e niente additiva.
	var dust_particle_mat := StandardMaterial3D.new()
	dust_particle_mat.albedo_color = Color(1.0, 0.86, 0.60, 0.65)
	dust_particle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_particle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_particle_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dust_particle_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dust_particle_mat.emission_enabled = true
	dust_particle_mat.emission = Color(1.0, 0.84, 0.58)
	dust_particle_mat.emission_energy_multiplier = 0.28
	var particles := CPUParticles3D.new()
	particles.position = Vector3(0.0, -0.10, 0.95)
	particles.amount = 44
	particles.lifetime = 5.2
	particles.speed_scale = 0.82
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(maxf(0.25, width * 0.38), maxf(0.25, height * 0.48), 0.42)
	particles.direction = Vector3(0.08, 0.28, 0.04)
	particles.spread = 18.0
	particles.gravity = Vector3(0.0, 0.018, 0.0)
	particles.initial_velocity_min = 0.025
	particles.initial_velocity_max = 0.075
	particles.scale_amount_min = 0.040
	particles.scale_amount_max = 0.055
	var particle_mesh := QuadMesh.new()
	particle_mesh.size = Vector2(0.040, 0.040)
	particles.mesh = particle_mesh
	particles.material_override = dust_particle_mat
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emitting = true
	root.add_child(particles)

	# Montanti / inglesina in legno scuro
	MeshKit.box(root, Vector3(0.055, height - 0.02, 0.06), Vector3(0.0, 0.0, 0.06), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width - 0.02, 0.055, 0.06), Vector3(0.0, height * 0.12, 0.06), frame_wood, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(width - 0.02, 0.055, 0.06), Vector3(0.0, -height * 0.22, 0.06), frame_wood, Vector3.ZERO, false)

	# Tende laterali in stoffa morbida (opzionali)
	if bool(opts.get("curtains", true)):
		var curtain_col: Color = opts.get("curtain_color", Color(0.68, 0.61, 0.50))
		var curtain_dark := curtain_col.darkened(0.16)
		var cmat1 := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color.WHITE, 0.94, 0.0, ProcTextures.fabric_weave(curtain_col)))
		var cmat2 := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color.WHITE, 0.95, 0.0, ProcTextures.fabric_weave(curtain_dark)))
		var rod_y := hh + frame_t + 0.14
		var rod_z := depth + 0.12
		var rod_len := width + 0.86
		MeshKit.cyl(root, 0.022, 0.022, rod_len, Vector3(0.0, rod_y, rod_z), brass, Vector3(0.0, 0.0, PI * 0.5), 10)
		MeshKit.sphere(root, 0.045, Vector3(-rod_len * 0.5, rod_y, rod_z), brass)
		MeshKit.sphere(root, 0.045, Vector3(rod_len * 0.5, rod_y, rod_z), brass)
		var drape_h := height + 0.62
		var drape_cy := rod_y - drape_h * 0.5 - 0.02
		for side_v in [-1.0, 1.0]:
			var side_f: float = float(side_v)
			for fi in range(4):
				var fx: float = side_f * (hw + 0.02 + float(fi) * 0.115)
				var fz: float = rod_z + sin(float(fi) * 1.45) * 0.032
				var fm: StandardMaterial3D = cmat1 if fi % 2 == 0 else cmat2
				var top_r: float = 0.052 + float(fi % 3) * 0.006
				var bot_r: float = 0.068 + sin(float(fi) * 1.17) * 0.012
				var mi := MeshKit.cyl(root, top_r, bot_r, drape_h, Vector3(fx, drape_cy, fz), fm, Vector3(0.0, 0.0, -side_f * 0.025), 10)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# --- VELO DI LUCE VOLUMETRICA APPENA SUSSURRATO (nessuna macchia lattiginosa!) ---
	var shaft_len: float = float(opts.get("shaft_length", 5.8))
	var shaft_tilt_x: float = float(opts.get("shaft_tilt_x", 0.54))
	var shaft_yaw_y: float = float(opts.get("shaft_yaw_y", 0.14))
	var shaft_pivot := Node3D.new()
	shaft_pivot.position = Vector3(0.0, 0.06, 0.14)
	shaft_pivot.rotation = Vector3(shaft_tilt_x, shaft_yaw_y, 0.0)
	root.add_child(shaft_pivot)

	var vsh := load("res://shaders/volumetric_beam.gdshader") as Shader
	var beam_sheet_mat := ShaderMaterial.new()
	beam_sheet_mat.shader = vsh
	beam_sheet_mat.set_shader_parameter("beam_color", Color(1.0, 0.78, 0.44, 1.0))
	beam_sheet_mat.set_shader_parameter("intensity", 0.095)
	beam_sheet_mat.set_shader_parameter("edge_softness", 1.85)
	beam_sheet_mat.set_shader_parameter("length_falloff", 1.65)
	beam_sheet_mat.set_shader_parameter("muntin_strength", 0.72)
	beam_sheet_mat.set_shader_parameter("noise_strength", 0.36)
	beam_sheet_mat.set_shader_parameter("is_shell", 0.0)

	var beam_shell_mat := ShaderMaterial.new()
	beam_shell_mat.shader = vsh
	beam_shell_mat.set_shader_parameter("beam_color", Color(1.0, 0.76, 0.42, 1.0))
	beam_shell_mat.set_shader_parameter("intensity", 0.055)
	beam_shell_mat.set_shader_parameter("edge_softness", 2.25)
	beam_shell_mat.set_shader_parameter("length_falloff", 1.85)
	beam_shell_mat.set_shader_parameter("muntin_strength", 0.48)
	beam_shell_mat.set_shader_parameter("noise_strength", 0.32)
	beam_shell_mat.set_shader_parameter("is_shell", 1.0)

	# 1. Guscio volumetrico conico aperto molto discreto
	var shell_mesh := CylinderMesh.new()
	shell_mesh.top_radius = width * 0.44
	shell_mesh.bottom_radius = width * 0.80
	shell_mesh.height = shaft_len
	shell_mesh.radial_segments = 18
	shell_mesh.rings = 2
	shell_mesh.cap_top = false
	shell_mesh.cap_bottom = false
	var shell_mi := MeshInstance3D.new()
	shell_mi.mesh = shell_mesh
	shell_mi.material_override = beam_shell_mat
	shell_mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	shell_mi.position = Vector3(0.0, 0.0, shaft_len * 0.5)
	shell_mi.scale = Vector3(1.0, 1.0, clampf(height / maxf(0.5, width), 0.72, 1.30) * 0.72)
	shell_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft_pivot.add_child(shell_mi)

	# 2. Due fogli sottili interni con tagli dei montanti
	var tapered_quad := _build_tapered_beam_mesh(width * 0.92, width * 1.68, shaft_len)
	for sheet_cfg in [
		[Vector3(0.0, 0.04, 0.0), Vector3(0.0, 0.0, 0.0)],
		[Vector3(0.0, 0.16, 0.0), Vector3(0.0, 0.0, 0.32)],
	]:
		var smi := MeshInstance3D.new()
		smi.mesh = tapered_quad
		smi.material_override = beam_sheet_mat
		smi.position = sheet_cfg[0] as Vector3
		smi.rotation = sheet_cfg[1] as Vector3
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft_pivot.add_child(smi)

	# 3. SpotLight3D morbido e contenuto (zero faro bianco!)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0.0, 0.16, 0.08)
	spot.rotation = Vector3(0.0, PI, 0.0)
	spot.light_color = Color(1.0, 0.78, 0.46)
	spot.light_energy = 0.62
	spot.light_specular = 0.0
	spot.spot_range = shaft_len + 2.5
	spot.spot_attenuation = 1.75
	spot.spot_angle = 38.0
	spot.spot_angle_attenuation = 1.55
	spot.shadow_enabled = bool(opts.get("cast_shadow", true))
	spot.shadow_blur = 3.8
	spot.shadow_bias = 0.045
	shaft_pivot.add_child(spot)

	# Lieve chiazza calda/lunare sul pavimento (mai bruciata!)
	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_texture = ProcTextures.window_floor_pool()
	pool_mat.albedo_color = Color(1.0, 0.80, 0.48, 0.24)
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var pool_dist: float = float(opts.get("pool_dist", 3.15))
	var pool_y_local := -pos.y + 0.017
	MeshKit.plane(root, Vector2(width * 1.48, height * 1.32), Vector3(sin(shaft_yaw_y) * pool_dist, pool_y_local, cos(shaft_yaw_y) * pool_dist), pool_mat, Vector3(0.0, shaft_yaw_y, 0.0))
	var pool_secondary := StandardMaterial3D.new()
	pool_secondary.albedo_texture = ProcTextures.window_floor_pool()
	pool_secondary.albedo_color = Color(0.68, 0.78, 1.0, 0.13)
	pool_secondary.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_secondary.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	pool_secondary.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_secondary.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	MeshKit.plane(root, Vector2(width * 1.16, height * 0.94), Vector3(sin(shaft_yaw_y) * pool_dist * 0.72, pool_y_local + 0.002, cos(shaft_yaw_y) * pool_dist * 0.72), pool_secondary, Vector3(0.0, shaft_yaw_y + 0.12, 0.0))

	# Pulviscolo finissimo e rado sospeso dentro il fascio (mai pallini sparati a terra)
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_texture = ProcTextures.soft_pool()
	dust_mat.albedo_color = Color(1.0, 0.88, 0.64, 0.20)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES

	var motes: Array[Dictionary] = []
	var mote_count: int = mini(int(opts.get("dust_count", 6)), 7)
	var mote_mesh := QuadMesh.new()
	mote_mesh.size = Vector2(0.026, 0.026)
	for i in range(mote_count):
		var fi := float(i)
		var base_p := Vector3(
			(fmod(fi * 0.618, 1.0) - 0.5) * width * 0.90,
			maxf(0.35, (fmod(fi * 0.371, 1.0) - 0.40) * 0.55),
			0.45 + fmod(fi * 0.731, 1.0) * (shaft_len * 0.65)
		)
		var sc := 0.55 + fmod(fi * 0.29, 0.55)
		var mi := MeshInstance3D.new()
		mi.mesh = mote_mesh
		mi.material_override = dust_mat
		mi.position = base_p
		mi.scale = Vector3.ONE * sc
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft_pivot.add_child(mi)
		motes.append({"mesh": mi, "base": base_p, "phase": fi * 1.73, "speed": 0.35 + fmod(fi * 0.19, 0.28), "base_sc": sc})

	return {
		"root": root,
		"glass_mat": glass_mat,
		"world_mat": world_mat,
		"glass_overlay_mat": overlay_mat,
		"gobo_mat": gobo_mat,
		"shaft_mat": shaft_mat,
		"shaft_mats": shaft_mats,
		"dust_particles": particles,
		"dust_particle_mat": dust_particle_mat,
		"beam_sheet_mat": beam_sheet_mat,
		"beam_shell_mat": beam_shell_mat,
		"spot": spot,
		"pool_mat": pool_mat,
		"dust_mat": dust_mat,
		"motes": motes,
		"shaft_strength": float(opts.get("shaft_strength", 1.0)),
	}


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
	radius: float = 0.48,
	intensity: float = 0.075
) -> Dictionary:
	var sh := load("res://shaders/lamp_halo.gdshader") as Shader
	var hmat := ShaderMaterial.new()
	hmat.shader = sh
	hmat.set_shader_parameter("halo_color", color)
	hmat.set_shader_parameter("intensity", clampf(intensity, 0.0, 0.075))
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = hmat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return {"mesh": mi, "mat": hmat, "base_intensity": intensity}


static func update_window(rig: Dictionary, timeline_blend: float, elapsed: float) -> void:
	var is_past := timeline_blend < 0.5
	var glass_tex := ProcTextures.window_glass(not is_past)
	var gm: Material = rig["glass_mat"]
	if gm is ShaderMaterial:
		var gsm: ShaderMaterial = gm as ShaderMaterial
		gsm.set_shader_parameter("timeline", timeline_blend)
		gsm.set_shader_parameter("elapsed", elapsed)
		gsm.set_shader_parameter("alpha", lerpf(0.20, 0.14, timeline_blend))
	elif gm is StandardMaterial3D:
		var sm := gm as StandardMaterial3D
		if sm.albedo_texture != glass_tex:
			sm.albedo_texture = glass_tex
		sm.albedo_color = Color(0.86, 0.76, 0.58).lerp(Color(0.58, 0.74, 0.94), timeline_blend)
		sm.albedo_color.a = lerpf(0.22, 0.14, timeline_blend)

	var world_mat: ShaderMaterial = rig.get("world_mat")
	if world_mat != null:
		world_mat.set_shader_parameter("timeline", timeline_blend)
		world_mat.set_shader_parameter("elapsed", elapsed)

	var overlay_mat: ShaderMaterial = rig.get("glass_overlay_mat")
	if overlay_mat != null:
		overlay_mat.set_shader_parameter("timeline", timeline_blend)

	var gobo_mat: ShaderMaterial = rig.get("gobo_mat")
	if gobo_mat != null:
		gobo_mat.set_shader_parameter("timeline", timeline_blend)
		gobo_mat.set_shader_parameter("elapsed", elapsed)

	var shaft_mat: ShaderMaterial = rig.get("shaft_mat")
	if shaft_mat != null:
		shaft_mat.set_shader_parameter("timeline", timeline_blend)
		shaft_mat.set_shader_parameter("shaft_color", Color(1.0, 0.74, 0.42, lerpf(0.28, 0.0, timeline_blend)).lerp(Color(0.50, 0.68, 1.0, lerpf(0.0, 0.30, timeline_blend)), timeline_blend))
	var shaft_mats: Array = rig.get("shaft_mats", [])
	for mi in range(shaft_mats.size()):
		var sm: ShaderMaterial = shaft_mats[mi]
		sm.set_shader_parameter("timeline", timeline_blend)
		var peak := lerpf(0.24 - float(mi) * 0.015, 0.30 - float(mi) * 0.015, timeline_blend)
		sm.set_shader_parameter(
			"shaft_color",
			Color(1.0, 0.74, 0.42, lerpf(peak, 0.0, timeline_blend)).lerp(
				Color(0.50, 0.68, 1.0, lerpf(0.0, peak, timeline_blend)),
				timeline_blend
			)
		)

	var dust_particles: CPUParticles3D = rig.get("dust_particles")
	var dust_particle_mat: StandardMaterial3D = rig.get("dust_particle_mat")
	if dust_particles != null:
		dust_particles.emitting = true
		dust_particles.speed_scale = lerpf(0.82, 0.68, timeline_blend)
	if dust_particle_mat != null:
		var particle_col := Color(1.0, 0.86, 0.60, 0.65).lerp(Color(0.72, 0.86, 1.0, 0.72), timeline_blend)
		dust_particle_mat.albedo_color = particle_col
		dust_particle_mat.emission = Color(1.0, 0.84, 0.58).lerp(Color(0.66, 0.82, 1.0), timeline_blend)

	var str_mul := float(rig.get("shaft_strength", 1.0))
	var breath := 0.95 + 0.05 * sin(elapsed * 0.52)
	var beam_col := Color(1.0, 0.76, 0.42).lerp(Color(0.46, 0.68, 0.96), timeline_blend)

	var sheet_mat: ShaderMaterial = rig.get("beam_sheet_mat")
	if sheet_mat != null:
		sheet_mat.set_shader_parameter("beam_color", beam_col)
		sheet_mat.set_shader_parameter("intensity", lerpf(0.095, 0.105, timeline_blend) * str_mul * breath)

	var shell_mat: ShaderMaterial = rig.get("beam_shell_mat")
	if shell_mat != null:
		shell_mat.set_shader_parameter("beam_color", beam_col)
		shell_mat.set_shader_parameter("intensity", lerpf(0.055, 0.062, timeline_blend) * str_mul * breath)

	var spot: SpotLight3D = rig.get("spot")
	if spot != null:
		spot.light_color = Color(1.0, 0.78, 0.46).lerp(Color(0.50, 0.72, 0.98), timeline_blend)
		spot.light_energy = lerpf(0.64, 0.58, timeline_blend) * str_mul * breath
		spot.light_specular = 0.0

	var pm: StandardMaterial3D = rig["pool_mat"]
	var pool_col := Color(1.0, 0.80, 0.46).lerp(Color(0.48, 0.68, 0.94), timeline_blend)
	pm.albedo_color = Color(pool_col.r, pool_col.g, pool_col.b, lerpf(0.24, 0.28, timeline_blend) * str_mul)

	var dm: StandardMaterial3D = rig["dust_mat"]
	var dust_col := Color(1.0, 0.88, 0.64).lerp(Color(0.70, 0.84, 1.0), timeline_blend)
	dm.albedo_color = Color(dust_col.r, dust_col.g, dust_col.b, lerpf(0.26, 0.30, timeline_blend))

	var motes: Array = rig["motes"]
	for m in motes:
		var mi: MeshInstance3D = m["mesh"]
		var bp: Vector3 = m["base"]
		var ph: float = float(m["phase"])
		var sp: float = float(m["speed"])
		var bsc: float = float(m.get("base_sc", 1.0))
		mi.position = bp + Vector3(
			sin(elapsed * sp + ph) * 0.14,
			cos(elapsed * sp * 0.75 + ph * 1.3) * 0.10,
			sin(elapsed * sp * 0.48 + ph * 0.7) * 0.12
		)
		mi.position.y = maxf(0.35, mi.position.y)
		var twinkle := 0.76 + 0.24 * sin(elapsed * sp * 2.4 + ph * 2.1)
		mi.scale = Vector3.ONE * (bsc * twinkle)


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

	var frame_m := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.32, 0.21, 0.12), 0.74, 0.15))
	var gold_inlay := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.72, 0.56, 0.26), 0.36, 0.72))
	var canvas_m := MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.painting_tex(variant, false))

	MeshKit.box(root, Vector3(size.x + 0.14, size.y + 0.14, 0.045), Vector3.ZERO, frame_m, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(size.x + 0.05, size.y + 0.05, 0.052), Vector3.ZERO, gold_inlay, Vector3.ZERO, false)
	MeshKit.plane(root, size, Vector3(0.0, 0.0, 0.032), canvas_m, Vector3(PI * 0.5, 0.0, 0.0))

	return {
		"root": root,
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
