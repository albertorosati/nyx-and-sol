class_name SceneryKit
extends RefCounted

## Kit scenografico cinematografico per Nyx & Sol (Godot 4.3 WebGL2 Compatibility).
## Costruisce pareti alte a tutta inquadratura (zero effetto scatola galleggiante),
## boiserie modanate, finestre incassate con davanzale/tende, fasci volumetrici morbidi,
## pulviscolo animato, quadri che si inclinano nel 2056 e intonaco scrostato.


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

	# Pavimento esteso verso Sud (riempie sempre il bordo inferiore, zero vuoto esterno!)
	MeshKit.plane(parent, Vector2(room_width + 1.4, total_depth + 1.0), Vector3(0.0, 0.0, floor_center_z), floor_mat)
	# Sottopavimento opaco senza ombre
	MeshKit.box(parent, Vector3(room_width + 1.6, 0.36, total_depth + 1.2), Vector3(0.0, -0.20, floor_center_z), trim_mat, Vector3.ZERO, false)

	var upper_h := wall_height - dado_height
	var upper_y := dado_height + upper_h * 0.5
	var wall_len_z := total_depth + 0.8
	var wall_cz := floor_center_z

	# --- PARETE NORD (z = -hd) ---
	MeshKit.box(parent, Vector3(room_width + 1.0, dado_height, 0.34), Vector3(0.0, dado_height * 0.5, -hd - 0.17), lower_wall_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.14, 0.38), Vector3(0.0, 0.07, -hd - 0.14), trim_mat, Vector3.ZERO, false) # Battiscopa
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.09, 0.42), Vector3(0.0, dado_height + 0.02, -hd - 0.14), trim_mat, Vector3.ZERO, false) # Modanatura boiserie
	MeshKit.box(parent, Vector3(room_width + 1.0, upper_h, 0.34), Vector3(0.0, upper_y, -hd - 0.17), upper_wall_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(room_width + 1.04, 0.18, 0.44), Vector3(0.0, 5.45, -hd - 0.13), trim_mat, Vector3.ZERO, false) # Cornicione alto

	# --- PARETE OVEST (x = -hw) ---
	MeshKit.box(parent, Vector3(0.34, dado_height, wall_len_z), Vector3(-hw - 0.17, dado_height * 0.5, wall_cz), lower_wall_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.38, 0.14, wall_len_z), Vector3(-hw - 0.14, 0.07, wall_cz), trim_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.42, 0.09, wall_len_z), Vector3(-hw - 0.14, dado_height + 0.02, wall_cz), trim_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.34, upper_h, wall_len_z), Vector3(-hw - 0.17, upper_y, wall_cz), upper_wall_mat, Vector3.ZERO, false)
	MeshKit.box(parent, Vector3(0.44, 0.18, wall_len_z), Vector3(-hw - 0.13, 5.45, wall_cz), trim_mat, Vector3.ZERO, false)

	# --- PARETE EST (x = +hw, vista dall'interno: camera sta a x < +5.2, zero occlusione e sigilla il lato destro!) ---
	if include_east_wall:
		MeshKit.box(parent, Vector3(0.34, dado_height, wall_len_z), Vector3(hw + 0.17, dado_height * 0.5, wall_cz), lower_wall_mat, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.38, 0.14, wall_len_z), Vector3(hw + 0.14, 0.07, wall_cz), trim_mat, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.42, 0.09, wall_len_z), Vector3(hw + 0.14, dado_height + 0.02, wall_cz), trim_mat, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.34, upper_h, wall_len_z), Vector3(hw + 0.17, upper_y, wall_cz), upper_wall_mat, Vector3.ZERO, false)
		MeshKit.box(parent, Vector3(0.44, 0.18, wall_len_z), Vector3(hw + 0.13, 5.45, wall_cz), trim_mat, Vector3.ZERO, false)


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

	# Vetro con gradiente cielo dipinto caldo 1956 <-> lunare 2056 (unshaded: mai bruciato dalle luci interne!)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_texture = ProcTextures.window_glass(false)
	glass_mat.albedo_color = Color(0.98, 0.90, 0.74)
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(root, Vector2(width - 0.04, height - 0.04), Vector3(0.0, 0.0, 0.03), glass_mat, Vector3(PI * 0.5, 0.0, 0.0))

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
				var top_r: float = 0.062
				var bot_r: float = 0.078
				var mi := MeshKit.cyl(root, top_r, bot_r, drape_h, Vector3(fx, drape_cy, fz), fm, Vector3(0.0, 0.0, -side_f * 0.025), 10)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Fasci di luce volumetrici obliqui (piani morbide a gradiente sfumato a 0 su tutti i bordi)
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.albedo_texture = ProcTextures.light_shaft()
	shaft_mat.albedo_color = Color(1.0, 0.84, 0.54, 0.16)
	shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shaft_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shaft_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shaft_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var shaft_len: float = float(opts.get("shaft_length", 5.6))
	var shaft_tilt_x: float = float(opts.get("shaft_tilt_x", 0.56))
	var shaft_yaw_y: float = float(opts.get("shaft_yaw_y", 0.14))
	var shaft_pivot := Node3D.new()
	shaft_pivot.position = Vector3(0.0, 0.05, 0.18)
	shaft_pivot.rotation = Vector3(shaft_tilt_x, shaft_yaw_y, 0.0)
	root.add_child(shaft_pivot)
	# Due piani ampi sovrapposti leggermente sfalsati in altezza (mai visti di taglio -> zero riga sottile netta!)
	MeshKit.plane(shaft_pivot, Vector2(width * 1.32, shaft_len), Vector3(0.0, 0.0, shaft_len * 0.48), shaft_mat, Vector3(0.0, 0.0, 0.0))
	MeshKit.plane(shaft_pivot, Vector2(width * 1.12, shaft_len * 0.94), Vector3(0.0, 0.24, shaft_len * 0.46), shaft_mat, Vector3(0.0, 0.0, 0.12))

	# Macchia di luce morbida proiettata sul pavimento
	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_texture = ProcTextures.window_floor_pool()
	pool_mat.albedo_color = Color(1.0, 0.84, 0.52, 0.22)
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var pool_dist: float = float(opts.get("pool_dist", 2.95))
	var pool_y_local := -pos.y + 0.016
	MeshKit.plane(root, Vector2(width * 1.42, height * 1.25), Vector3(sin(shaft_yaw_y) * pool_dist, pool_y_local, cos(shaft_yaw_y) * pool_dist), pool_mat, Vector3(0.0, shaft_yaw_y, 0.0))

	# Pulviscolo lento sospeso nel fascio di luce
	var dust_mat := StandardMaterial3D.new()
	dust_mat.albedo_color = Color(1.0, 0.90, 0.70, 0.48)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var motes: Array[Dictionary] = []
	var mote_count: int = int(opts.get("dust_count", 10))
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.018
	mote_mesh.height = 0.036
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 3
	for i in range(mote_count):
		var fi := float(i)
		var base_p := Vector3(
			(fmod(fi * 0.618, 1.0) - 0.5) * width * 0.95,
			(fmod(fi * 0.371, 1.0) - 0.45) * 0.55,
			0.45 + fmod(fi * 0.731, 1.0) * (shaft_len * 0.78)
		)
		var sc := 0.75 + fmod(fi * 0.29, 0.65)
		var mi := MeshInstance3D.new()
		mi.mesh = mote_mesh
		mi.material_override = dust_mat
		mi.position = base_p
		mi.scale = Vector3.ONE * sc
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shaft_pivot.add_child(mi)
		motes.append({"mesh": mi, "base": base_p, "phase": fi * 1.73, "speed": 0.45 + fmod(fi * 0.19, 0.35)})

	return {
		"root": root,
		"glass_mat": glass_mat,
		"shaft_mat": shaft_mat,
		"pool_mat": pool_mat,
		"dust_mat": dust_mat,
		"motes": motes,
		"shaft_strength": float(opts.get("shaft_strength", 1.0)),
	}


static func update_window(rig: Dictionary, timeline_blend: float, elapsed: float) -> void:
	var is_past := timeline_blend < 0.5
	var glass_tex := ProcTextures.window_glass(not is_past)
	var gm: StandardMaterial3D = rig["glass_mat"]
	if gm.albedo_texture != glass_tex:
		gm.albedo_texture = glass_tex
	gm.albedo_color = Color(0.98, 0.90, 0.74).lerp(Color(0.84, 0.92, 1.0), timeline_blend)

	var str_mul := float(rig.get("shaft_strength", 1.0))
	var sm: StandardMaterial3D = rig["shaft_mat"]
	var shaft_col := Color(1.0, 0.84, 0.52).lerp(Color(0.50, 0.70, 0.96), timeline_blend)
	var shaft_alpha := lerpf(0.115, 0.110, timeline_blend) * str_mul * (0.94 + 0.06 * sin(elapsed * 0.65))
	sm.albedo_color = Color(shaft_col.r, shaft_col.g, shaft_col.b, shaft_alpha)

	var pm: StandardMaterial3D = rig["pool_mat"]
	var pool_col := Color(1.0, 0.84, 0.50).lerp(Color(0.48, 0.68, 0.95), timeline_blend)
	pm.albedo_color = Color(pool_col.r, pool_col.g, pool_col.b, lerpf(0.20, 0.22, timeline_blend) * str_mul)

	var dm: StandardMaterial3D = rig["dust_mat"]
	var dust_col := Color(1.0, 0.90, 0.68).lerp(Color(0.72, 0.86, 1.0), timeline_blend)
	dm.albedo_color = Color(dust_col.r, dust_col.g, dust_col.b, lerpf(0.42, 0.50, timeline_blend))

	var motes: Array = rig["motes"]
	for m in motes:
		var mi: MeshInstance3D = m["mesh"]
		var bp: Vector3 = m["base"]
		var ph: float = float(m["phase"])
		var sp: float = float(m["speed"])
		mi.position = bp + Vector3(
			sin(elapsed * sp + ph) * 0.14,
			cos(elapsed * sp * 0.8 + ph * 1.3) * 0.10,
			sin(elapsed * sp * 0.5 + ph * 0.7) * 0.12
		)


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
