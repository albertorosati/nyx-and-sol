class_name RoomBase
extends Node3D

## Classe base per tutte e 4 le stanze diorama di Nyx & Sol.
## Gestisce luci locali calibrate (spente a 0.0 nel 2056), ombre di contatto morbide,
## foglie secche discrete nel 2056, pulviscolo CPUParticles3D e materiali invecchiabili.

var room_width: float = 12.6
var room_depth: float = 10.4
var spawn_sol: Vector3 = Vector3(-1.2, 0.0, 2.4)
var spawn_nyx: Vector3 = Vector3(2.0, 0.0, 2.4)
var exit_door_pos: Vector3 = Vector3(0.0, 0.0, -4.5)

var ageable_materials: Array[Dictionary] = []
var warm_lights: Array[Light3D] = []
var warm_light_energies: Array[float] = []
var moon_lights: Array[Light3D] = []
var moon_light_energies: Array[float] = []
var lamp_halos: Array[Dictionary] = []
var cobwebs: Array[MeshInstance3D] = []
var plaster_patches: Array[MeshInstance3D] = []
var window_rigs: Array[Dictionary] = []
var paintings: Array[Dictionary] = []
var room_dust_rigs: Array[Dictionary] = []
var contact_shadow_mats: Array[Dictionary] = []
var dry_leaves_root: Node3D
var past_decor_root: Node3D
var future_ruin_root: Node3D
var ambient_interactables: AmbientInteractables
var _spores_ash_rig: Dictionary = {}
var _hanging_vines: Array[Node3D] = []
var shell_mats: Dictionary = {}
var exit_door_rig: Dictionary = {}
var era_props: EraProps


func _ensure_era_roots() -> void:
	if past_decor_root == null:
		past_decor_root = Node3D.new()
		past_decor_root.name = "PastDecor1956"
		add_child(past_decor_root)
	if future_ruin_root == null:
		future_ruin_root = Node3D.new()
		future_ruin_root.name = "FutureRuins2056"
		future_ruin_root.visible = false
		add_child(future_ruin_root)
	if ambient_interactables == null:
		ambient_interactables = AmbientInteractables.new()
		ambient_interactables.name = "AmbientInteractables"
		add_child(ambient_interactables)


func build_room() -> void:
	pass


func get_static_platforms() -> Array[Dictionary]:
	return []


func get_dynamic_platforms(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return []


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return []


func detect_surface(pos: Vector3, _cat_id: String, _state: Dictionary) -> String:
	if pos.y > 0.08:
		return "wood_furniture"
	return "parquet"


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if not bool(state.get("door_unlocked", false)):
		return false
	return Vector2(pos.x - exit_door_pos.x, pos.z - exit_door_pos.z).length() < 1.18


func try_paw_interaction(cat_pos: Vector3, cat_rot_y: float, timeline_blend: float) -> Dictionary:
	if ambient_interactables == null:
		return {"handled": false}
	return ambient_interactables.try_paw_action(cat_pos, cat_rot_y, timeline_blend >= 0.5)


func _add_warm_light(
	pos: Vector3,
	color: Color,
	base_energy: float = 2.00,
	light_range: float = 4.6,
	attenuation: float = 1.50,
	cast_shadow: bool = false,
	specular: float = 0.42
) -> OmniLight3D:
	var pl := OmniLight3D.new()
	pl.position = pos
	pl.light_color = color
	var clamped_e := clampf(base_energy, 0.0, 2.85)
	pl.light_energy = clamped_e
	pl.light_specular = clampf(specular, 0.0, 0.65)
	pl.omni_range = clampf(light_range, 2.4, 10.5)
	pl.omni_attenuation = clampf(attenuation, 1.25, 2.25)
	pl.shadow_enabled = cast_shadow
	if cast_shadow:
		pl.shadow_bias = 0.08
		pl.shadow_normal_bias = 1.8
		pl.shadow_blur = 2.5
		pl.shadow_opacity = 0.72
	add_child(pl)
	warm_lights.append(pl)
	warm_light_energies.append(clamped_e)
	return pl


func _add_warm_spot(
	pos: Vector3,
	target: Vector3,
	color: Color,
	base_energy: float = 2.50,
	light_range: float = 6.4,
	spot_angle: float = 64.0,
	attenuation: float = 1.50,
	cast_shadow: bool = true
) -> SpotLight3D:
	var sl := SpotLight3D.new()
	sl.position = pos
	sl.light_color = color
	var clamped_e := clampf(base_energy, 0.0, 3.0)
	sl.light_energy = clamped_e
	sl.light_specular = 0.48
	sl.spot_range = clampf(light_range, 3.8, 9.6)
	sl.spot_attenuation = clampf(attenuation, 1.25, 2.05)
	sl.spot_angle = clampf(spot_angle, 28.0, 74.0)
	sl.spot_angle_attenuation = 1.35
	sl.shadow_enabled = cast_shadow
	if cast_shadow:
		sl.shadow_bias = 0.08
		sl.shadow_normal_bias = 1.8
		sl.shadow_blur = 2.5
		sl.shadow_opacity = 0.72
	var dir := target - pos
	if dir.length_squared() > 0.0001:
		sl.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	add_child(sl)
	warm_lights.append(sl)
	warm_light_energies.append(clamped_e)
	return sl


func _add_moon_light(
	pos: Vector3,
	color: Color,
	base_energy: float = 0.95,
	light_range: float = 10.0,
	attenuation: float = 1.42,
	specular: float = 0.36
) -> OmniLight3D:
	var ml := OmniLight3D.new()
	ml.position = pos
	ml.light_color = color
	ml.light_energy = 0.0
	ml.light_specular = clampf(specular, 0.0, 0.65)
	ml.omni_range = clampf(light_range, 3.4, 11.0)
	ml.omni_attenuation = clampf(attenuation, 1.20, 2.15)
	ml.shadow_enabled = false
	add_child(ml)
	moon_lights.append(ml)
	moon_light_energies.append(clampf(base_energy, 0.0, 1.45))
	return ml


func _add_moon_spot(
	pos: Vector3,
	target: Vector3,
	color: Color,
	base_energy: float = 1.95,
	light_range: float = 12.2,
	spot_angle: float = 52.0,
	attenuation: float = 1.32,
	cast_shadow: bool = true
) -> SpotLight3D:
	var sl := SpotLight3D.new()
	sl.position = pos
	sl.light_color = color
	sl.light_energy = 0.0
	sl.light_specular = 0.52
	sl.spot_range = clampf(light_range, 5.5, 14.0)
	sl.spot_attenuation = clampf(attenuation, 1.15, 2.0)
	sl.spot_angle = clampf(spot_angle, 24.0, 64.0)
	sl.spot_angle_attenuation = 1.35
	sl.shadow_enabled = cast_shadow
	if cast_shadow:
		sl.shadow_bias = 0.08
		sl.shadow_normal_bias = 1.8
		sl.shadow_blur = 2.5
		sl.shadow_opacity = 0.72
	var dir := target - pos
	if dir.length_squared() > 0.0001:
		sl.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
	add_child(sl)
	moon_lights.append(sl)
	moon_light_energies.append(clampf(base_energy, 0.0, 2.60))
	return sl


func _add_lamp_halo(pos: Vector3, color: Color, radius: float = 0.85, alpha: float = 0.17) -> void:
	var halo := SceneryKit.add_lamp_halo(self, pos, color, radius, alpha)
	if not halo.is_empty():
		lamp_halos.append(halo)


func _add_window(pos: Vector3, rot_y: float, width: float, height: float, opts: Dictionary = {}) -> Dictionary:
	var rig := SceneryKit.build_recessed_window(self, pos, rot_y, width, height, ageable_materials, opts)
	window_rigs.append(rig)
	return rig


func _add_painting(pos: Vector3, rot_y: float, size: Vector2, variant: int, tilt_2056: float = 0.16) -> void:
	paintings.append(SceneryKit.add_framed_painting(self, pos, rot_y, size, variant, ageable_materials, tilt_2056))


func _add_plaster_patch(pos: Vector3, rot_y: float, size: Vector2) -> void:
	_ensure_era_roots()
	PostApocKit.add_wall_crack_patch(future_ruin_root, pos, rot_y, size.x, size.y)


func _add_contact_shadow(size: Vector2, pos: Vector3, alpha: float = 0.56) -> MeshInstance3D:
	var boosted := clampf(alpha + 0.14, 0.54, 0.72)
	var mi := MeshKit.contact_shadow(self, size * 1.12, pos, boosted)
	var sm := mi.material_override as StandardMaterial3D
	if sm != null:
		contact_shadow_mats.append({"mat": sm, "alpha": boosted})
	return mi


func _add_room_dust(center: Vector3, extents: Vector3, amount: int = 38) -> void:
	room_dust_rigs.append(SceneryKit.build_dust_particles(self, center, extents, amount, 0.042))
	_ensure_era_roots()
	if _spores_ash_rig.is_empty():
		_spores_ash_rig = PostApocKit.add_spores_and_ash(self, center, extents)
	_setup_ground_mist_2056()


func _setup_ground_mist_2056() -> void:
	if future_ruin_root == null or future_ruin_root.has_node("GroundMist2056"):
		return
	var mist_sh := load("res://shaders/ground_mist.gdshader") as Shader
	if mist_sh == null:
		return
	var mist_root := Node3D.new()
	mist_root.name = "GroundMist2056"
	future_ruin_root.add_child(mist_root)
	# 3 veli sottilissimi rasoterra (y = 0.14..0.32, blend_mix, alpha 0.085-0.11, blu-petrolio tenue)
	var layers := [
		{"y": 0.14, "scale": Vector2(room_width * 0.88, room_depth * 0.86), "pos": Vector2(0.0, 0.15), "alpha": 0.090, "dir": Vector2(0.88, 0.30), "phase": 0.0},
		{"y": 0.23, "scale": Vector2(room_width * 0.80, room_depth * 0.78), "pos": Vector2(-0.35, -0.25), "alpha": 0.105, "dir": Vector2(-0.65, 0.55), "phase": 1.7},
		{"y": 0.32, "scale": Vector2(room_width * 0.72, room_depth * 0.70), "pos": Vector2(0.30, 0.35), "alpha": 0.085, "dir": Vector2(0.42, -0.78), "phase": 3.4},
	]
	for cfg in layers:
		var sm := ShaderMaterial.new()
		sm.shader = mist_sh
		sm.set_shader_parameter("mist_color", Color(0.18, 0.34, 0.48, 1.0))
		sm.set_shader_parameter("peak_alpha", float(cfg["alpha"]))
		sm.set_shader_parameter("flow_dir", cfg["dir"] as Vector2)
		sm.set_shader_parameter("phase_offset", float(cfg["phase"]))
		var off := cfg["pos"] as Vector2
		var mi := MeshKit.plane(mist_root, cfg["scale"] as Vector2, Vector3(off.x, float(cfg["y"]), off.y), sm)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_interactive_fern_2056(pos: Vector3, scale_v: float = 1.0) -> Node3D:
	_ensure_era_roots()
	var fn := PostApocKit.add_fern_cluster(future_ruin_root, pos, scale_v)
	ambient_interactables.add_sway_cluster(fn, pos, 0.42 * scale_v, "fern", "future")
	return fn


func _add_interactive_mushrooms_2056(pos: Vector3, scale_v: float = 1.0) -> Node3D:
	_ensure_era_roots()
	var mn := PostApocKit.add_mushroom_cluster(future_ruin_root, pos, scale_v)
	ambient_interactables.add_paw_spot("mushrooms", pos, 1.25, "future", mn)
	return mn


func _add_rain_puddle_2056(pos: Vector3, rx: float = 0.92, rz: float = 0.72, reflect_dir: Vector2 = Vector2(0.0, -1.0)) -> void:
	_ensure_era_roots()
	var pd := PostApocKit.add_rain_puddle(future_ruin_root, pos, rx, rz, reflect_dir)
	ambient_interactables.add_puddle(pd["pos"] as Vector3, float(pd["radius"]))


func _add_interactive_pages_2056(pos: Vector3, count: int = 5) -> Node3D:
	_ensure_era_roots()
	var pn := PostApocKit.add_scattered_pages_2056(future_ruin_root, pos, count)
	ambient_interactables.add_sway_cluster(pn, pos, 0.48, "papers", "future")
	return pn


func _add_hanging_vines_2056(pos: Vector3, span_x: float = 2.4, drop_len: float = 1.15) -> Node3D:
	_ensure_era_roots()
	var vn := PostApocKit.add_hanging_vines(future_ruin_root, pos, span_x, drop_len)
	_hanging_vines.append(vn)
	return vn


func _add_dry_leaves_2056(leaf_spots: Array) -> void:
	_ensure_era_roots()
	if dry_leaves_root == null:
		dry_leaves_root = Node3D.new()
		dry_leaves_root.visible = false
		add_child(dry_leaves_root)
	var leaf_mat_a := MeshKit.mat(Color(0.32, 0.22, 0.16), 0.94)
	var leaf_mat_b := MeshKit.mat(Color(0.24, 0.18, 0.15), 0.95)
	for i in range(leaf_spots.size()):
		var spot := leaf_spots[i] as Vector3
		var lm: Material = leaf_mat_a if i % 2 == 0 else leaf_mat_b
		var leaf_cluster := Node3D.new()
		leaf_cluster.position = Vector3(spot.x, 0.008, spot.z)
		dry_leaves_root.add_child(leaf_cluster)
		for sub in range(3):
			var sz := Vector3(0.11 + float((i + sub) % 3) * 0.025, 0.005, 0.068 + float((i + sub + 1) % 3) * 0.015)
			var yaw := float(i * 3 + sub) * 1.18 + 0.35
			var off := Vector3(cos(yaw) * 0.12 * float(sub), 0.002 * float(sub), sin(yaw) * 0.12 * float(sub))
			MeshKit.box(leaf_cluster, sz, off, lm, Vector3(0.0, yaw, 0.0), false)
		ambient_interactables.add_sway_cluster(leaf_cluster, Vector3(spot.x, 0.0, spot.z), 0.38, "leaves", "future")


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	MeshKit.apply_ageable(ageable_materials, timeline_blend)
	SceneryKit.apply_stylized_timeline(self, timeline_blend)
	var is_past := timeline_blend < 0.5
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	var moon_f := smoothstep(0.08, 0.88, timeline_blend)

	# FIX CRITICO: scala sempre per warm_f DOPO il clamp del flicker, cosi nel 2056 si spengono a 0.0!
	for i in range(warm_lights.size()):
		var wl := warm_lights[i]
		var base_e := warm_light_energies[i] if i < warm_light_energies.size() else 1.80
		var flicker := 1.0 + sin(elapsed * 4.2 + float(i) * 1.3) * 0.045
		var active_e := clampf(base_e * flicker, 0.0, 3.20)
		var e := active_e * warm_f
		wl.light_energy = e
		wl.visible = e > 0.005

	for j in range(moon_lights.size()):
		var ml := moon_lights[j]
		var base_me := moon_light_energies[j] if j < moon_light_energies.size() else 1.20
		var me := base_me * moon_f
		ml.light_energy = me
		ml.visible = me > 0.005

	for cw in cobwebs:
		cw.visible = false
	for pp in plaster_patches:
		pp.visible = false

	if dry_leaves_root != null:
		dry_leaves_root.visible = not is_past
	if past_decor_root != null:
		past_decor_root.visible = is_past
	if future_ruin_root != null:
		future_ruin_root.visible = not is_past

	# Spore bioluminescenti e cenere sospesa nel 2056
	if not _spores_ash_rig.is_empty():
		var show_2056 := timeline_blend > 0.35
		var sp_p: CPUParticles3D = _spores_ash_rig.get("spores") as CPUParticles3D
		var ash_p: CPUParticles3D = _spores_ash_rig.get("ash") as CPUParticles3D
		if sp_p != null:
			sp_p.visible = show_2056
			sp_p.emitting = show_2056
		if ash_p != null:
			ash_p.visible = show_2056
			ash_p.emitting = show_2056

	# Leggera brezza sui rampicanti appesi in alto nel 2056
	if not is_past:
		for vi in range(_hanging_vines.size()):
			var vn := _hanging_vines[vi]
			if vn != null:
				vn.rotation.z = sin(elapsed * 0.95 + float(vi) * 1.7) * 0.045

	# Aggiorna interazioni fisiche ambientali dei gatti (spinte, felci, fogli, pozzanghere)
	if ambient_interactables != null:
		var cat_pos: Vector3 = feedback.get("active_cat_pos", Vector3.ZERO) as Vector3
		var cat_speed: float = float(feedback.get("active_cat_speed", 0.0))
		var cat_grounded: bool = bool(feedback.get("active_cat_grounded", true))
		ambient_interactables.step(dt, cat_pos, cat_speed, cat_grounded, not is_past, room_width, room_depth)

	for hi in range(lamp_halos.size()):
		var h := lamp_halos[hi]
		var h_mesh := h.get("mesh") as MeshInstance3D
		var h_mat := h.get("mat") as StandardMaterial3D
		if h_mesh != null and h_mat != null:
			var h_col: Color = h.get("color", Color(0.96, 0.74, 0.42)) as Color
			var base_a := float(h.get("base_alpha", 0.17))
			var pulse := 0.94 + 0.06 * sin(elapsed * 3.1 + float(hi) * 1.4)
			var a := base_a * pulse * warm_f
			h_mat.albedo_color = Color(h_col.r, h_col.g, h_col.b, a)
			h_mesh.visible = a > 0.004

	var sh_tint := Color(0.042, 0.020, 0.016).lerp(Color(0.014, 0.024, 0.062), timeline_blend)
	for entry in contact_shadow_mats:
		var sm := entry.get("mat") as StandardMaterial3D
		if sm != null:
			sm.albedo_color = Color(sh_tint.r, sh_tint.g, sh_tint.b, float(entry.get("alpha", 0.58)))

	for dr in room_dust_rigs:
		SceneryKit.update_dust_particles(dr, timeline_blend)

	for w_rig in window_rigs:
		SceneryKit.update_window(w_rig, timeline_blend, elapsed)

	for p_rig in paintings:
		var pr: Node3D = p_rig["root"]
		var target_tilt: float = 0.0 if is_past else float(p_rig["tilt_2056"])
		pr.rotation.z = lerpf(pr.rotation.z, target_tilt, clampf(4.5 * dt, 0.0, 1.0))
		var cmi := p_rig.get("canvas_mesh") as MeshInstance3D
		var cmat: Material = cmi.material_override if cmi != null else (p_rig.get("canvas_mat") as Material)
		var tex := ProcTextures.painting_tex(int(p_rig["variant"]), not is_past)
		MeshKit.set_surface_albedo_tex(cmat, tex)

	if not exit_door_rig.is_empty():
		MeshKit.update_exit_door(exit_door_rig, bool(state.get("door_unlocked", false)), dt)

	if era_props != null:
		era_props.update_props(timeline_blend, elapsed, dt, feedback.get("active_cat_pos", Vector3.ZERO))


func _add_cobweb(_pos: Vector3, _rot_y: float) -> void:
	# Niente ragnatele geometriche a bersaglio nel 2056.
	pass
