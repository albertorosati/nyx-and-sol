class_name EraProps
extends Node3D

## Presenza umana silenziosa "ad altezza di gatto" (1956 vivo <-> 2056 fermo all'Ottobre 1958).
## Calendario leggibile, porta a vetro smerigliato con ombra che passa nel 1956,
## pantofole, lettere mai ritirate sotto la porta nel 2056 e nodi memoria sonora.

var _cal_root: Node3D
var _cal_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _shadow_mesh: MeshInstance3D
var _shadow_mat: StandardMaterial3D
var _slippers_left: Node3D
var _slippers_right: Node3D
var _slipper_base_l: Vector3
var _slipper_base_r: Vector3
var _future_letters: Node3D
var _memory_nodes: Array[Dictionary] = []
var _memory_cooldown: float = 0.0
var _human_reaction_timer: float = 0.0


func build_for_room(room_id: String, ageable_list: Array[Dictionary]) -> void:
	var cal_pos := Vector3(-1.78, 2.25, -5.08)
	var shadow_pos := Vector3(-6.22, 0.0, 2.8)
	var shadow_rot_y := PI * 0.5
	var slip_pos := Vector3(-0.6, 0.02, 2.1)
	var letters_pos := Vector3(0.0, 0.015, -4.65)
	var letters_rot_y := 0.0

	match room_id:
		"room2":
			cal_pos = Vector3(-5.15, 2.25, -5.08)
			shadow_pos = Vector3(-6.22, 0.0, 2.6)
			slip_pos = Vector3(1.45, 0.02, 1.85)
			letters_pos = Vector3(5.68, 0.015, -1.65)
			letters_rot_y = -PI * 0.5
		"room3":
			cal_pos = Vector3(-1.85, 2.32, -5.08)
			shadow_pos = Vector3(-6.22, 0.0, 2.65)
			slip_pos = Vector3(-1.55, 0.02, 2.05)
			letters_pos = Vector3(5.68, 0.015, 1.85)
			letters_rot_y = -PI * 0.5
		"room4":
			cal_pos = Vector3(-5.05, 2.28, -5.08)
			shadow_pos = Vector3(-6.22, 0.0, -3.78)
			slip_pos = Vector3(-2.35, 0.02, 0.56)
			letters_pos = Vector3(5.68, 0.015, -0.85)
			letters_rot_y = -PI * 0.5

	# 1. Calendario a muro (Settembre 1956 <-> ingiallito Ottobre 1958) con pivot per oscillazione
	_cal_root = Node3D.new()
	_cal_root.position = cal_pos
	add_child(_cal_root)
	var cal_frame := MeshKit.mat(Color(0.24, 0.15, 0.09), 0.82)
	MeshKit.box(_cal_root, Vector3(0.46, 0.58, 0.03), Vector3.ZERO, cal_frame, Vector3.ZERO, false)
	_cal_mat = MeshKit.mat(Color(0.84, 0.81, 0.76), 0.92, 0.0, ProcTextures.calendar_tex(false))
	MeshKit.plane(_cal_root, Vector2(0.40, 0.50), Vector3(0, 0, 0.02), _cal_mat, Vector3(PI * 0.5, 0, 0))

	# 2. Porta interna a terra in noce scuro con modanature 3D incassate (in Stanza 4 totalmente lignea opaca, zero rettangolo giallo-arancio!)
	var door_grp := Node3D.new()
	door_grp.position = shadow_pos
	door_grp.rotation.y = shadow_rot_y
	add_child(door_grp)
	var wood_std := MeshKit.mat(Color(0.54, 0.44, 0.36), 1.0, 0.0, ProcTextures.wood_walnut_albedo())
	wood_std.normal_enabled = true
	wood_std.normal_texture = ProcTextures.wood_walnut_normal()
	wood_std.normal_scale = 0.42
	wood_std.roughness = 1.0
	wood_std.roughness_texture = ProcTextures.wood_walnut_roughness()
	wood_std.metallic_specular = 0.16
	wood_std.set_meta(&"textured_dark_wood_2056", true)
	var wood_m := MeshKit.register_ageable(ageable_list, wood_std, Color(0.54, 0.63, 0.76), 0.18, Color(0.24, 0.27, 0.33))
	var panel_std := MeshKit.mat(Color(0.40, 0.32, 0.26), 1.0, 0.0, ProcTextures.wood_walnut_albedo())
	panel_std.normal_enabled = true
	panel_std.normal_texture = ProcTextures.wood_walnut_normal()
	panel_std.normal_scale = 0.46
	panel_std.roughness = 1.0
	panel_std.roughness_texture = ProcTextures.wood_walnut_roughness()
	panel_std.metallic_specular = 0.12
	panel_std.set_meta(&"textured_dark_wood_2056", true)
	var panel_m := MeshKit.register_ageable(ageable_list, panel_std, Color(0.54, 0.63, 0.76), 0.20, Color(0.18, 0.21, 0.26))
	var handle_brass := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.76, 0.58, 0.24), 0.28, 0.86))

	# Stipiti, architrave e pannello arretrato a filo pavimento (altezza 2.38m)
	MeshKit.box(door_grp, Vector3(0.10, 2.38, 0.13), Vector3(-0.56, 1.19, 0.03), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.10, 2.38, 0.13), Vector3(0.56, 1.19, 0.03), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(1.24, 0.12, 0.15), Vector3(0.0, 2.40, 0.035), wood_m, Vector3.ZERO, false)
	# Anima arretrata del battente
	MeshKit.box(door_grp, Vector3(1.02, 2.32, 0.045), Vector3(0.0, 1.16, 0.022), panel_m, Vector3.ZERO, false)
	# Montanti e traverse 3D in rilievo (incassano realmente le specchiature!)
	MeshKit.box(door_grp, Vector3(0.12, 2.32, 0.075), Vector3(-0.45, 1.16, 0.038), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.12, 2.32, 0.075), Vector3(0.45, 1.16, 0.038), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.84, 0.16, 0.075), Vector3(0.0, 0.08, 0.038), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.84, 0.14, 0.075), Vector3(0.0, 1.06, 0.038), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.84, 0.13, 0.075), Vector3(0.0, 2.25, 0.038), wood_m, Vector3.ZERO, false)
	# Placca e maniglia in ottone brunito
	MeshKit.box(door_grp, Vector3(0.045, 0.20, 0.014), Vector3(0.43, 1.06, 0.082), handle_brass, Vector3.ZERO, false)
	MeshKit.cyl(door_grp, 0.011, 0.011, 0.055, Vector3(0.43, 1.07, 0.105), handle_brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	MeshKit.cyl(door_grp, 0.011, 0.009, 0.11, Vector3(0.38, 1.07, 0.125), handle_brass, Vector3(0.0, 0.0, PI * 0.5), 8, false)

	if room_id == "room4":
		# Stanza 4: porta interna tutta legno scuro con doppia specchiatura 3D incassata (nessun rettangolo giallo acceso!)
		MeshKit.box(door_grp, Vector3(0.07, 0.86, 0.068), Vector3(0.0, 0.57, 0.036), wood_m, Vector3.ZERO, false)
		MeshKit.box(door_grp, Vector3(0.07, 1.08, 0.068), Vector3(0.0, 1.66, 0.036), wood_m, Vector3.ZERO, false)
		_glass_mat = null
		_shadow_mat = null
		_shadow_mesh = null
	else:
		# Stanze 1-3: sopraluce superiore smerigliato tenue (solo meta alta, nessuna emissione gialla sparata)
		_glass_mat = MeshKit.mat(Color(0.34, 0.28, 0.22), 0.36, 0.0, null, Color(0.46, 0.34, 0.18), 0.14)
		_glass_mat.set_meta(&"glossy_category", "glass")
		MeshKit.plane(door_grp, Vector2(0.78, 1.04), Vector3(0.0, 1.66, 0.052), _glass_mat, Vector3(PI * 0.5, 0.0, 0.0))
		MeshKit.box(door_grp, Vector3(0.78, 0.036, 0.058), Vector3(0.0, 1.66, 0.052), wood_m, Vector3.ZERO, false)
		MeshKit.box(door_grp, Vector3(0.036, 1.04, 0.058), Vector3(0.0, 1.66, 0.052), wood_m, Vector3.ZERO, false)
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.albedo_color = Color(0.12, 0.08, 0.06, 0.28)
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mesh = MeshKit.sphere(door_grp, 0.24, Vector3(0.0, 1.58, 0.058), _shadow_mat, Vector3(0.82, 1.55, 0.08))

	# 3. Pantofole anni '50 (ordinate nel 1956 -> spostate e scomposte nel 2056)
	var slip_mat := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.42, 0.16, 0.17), 0.92, 0.0, ProcTextures.fabric_weave(Color(0.46, 0.18, 0.19))))
	var slip_sole := MeshKit.mat(Color(0.18, 0.12, 0.09), 0.92)
	_slippers_left = Node3D.new()
	_slipper_base_l = slip_pos + Vector3(-0.11, 0.0, 0.0)
	_slippers_left.position = _slipper_base_l
	MeshKit.box(_slippers_left, Vector3(0.11, 0.02, 0.26), Vector3(0, 0.01, 0), slip_sole)
	MeshKit.box(_slippers_left, Vector3(0.105, 0.045, 0.16), Vector3(0, 0.036, 0.04), slip_mat)
	add_child(_slippers_left)

	_slippers_right = Node3D.new()
	_slipper_base_r = slip_pos + Vector3(0.11, 0.0, 0.02)
	_slippers_right.position = _slipper_base_r
	MeshKit.box(_slippers_right, Vector3(0.11, 0.02, 0.26), Vector3(0, 0.01, 0), slip_sole)
	MeshKit.box(_slippers_right, Vector3(0.105, 0.045, 0.16), Vector3(0, 0.036, 0.04), slip_mat)
	add_child(_slippers_right)

	_memory_nodes.append({"pos": slip_pos, "radius": 1.45, "triggered": false})

	# 4. Lettere ingiallite del 1958 infilate sotto la porta (visibili solo nel 2056, tono carta notturna mai bianco-gesso)
	_future_letters = Node3D.new()
	_future_letters.position = letters_pos
	_future_letters.rotation.y = letters_rot_y
	var env_mat := MeshKit.mat(Color(0.24, 0.26, 0.31), 0.96)
	MeshKit.box(_future_letters, Vector3(0.24, 0.012, 0.16), Vector3(-0.14, 0.008, 0.08), env_mat, Vector3(0, 0.28, 0))
	MeshKit.box(_future_letters, Vector3(0.22, 0.012, 0.15), Vector3(0.16, 0.010, -0.04), env_mat, Vector3(0, -0.42, 0))
	MeshKit.box(_future_letters, Vector3(0.20, 0.012, 0.14), Vector3(0.02, 0.012, 0.18), env_mat, Vector3(0, 0.14, 0))
	_future_letters.visible = false
	add_child(_future_letters)


func get_calendar_root() -> Node3D:
	return _cal_root


func trigger_human_reaction() -> void:
	_human_reaction_timer = 3.2


func update_props(timeline_blend: float, elapsed: float, dt: float, active_cat_pos: Vector3) -> void:
	var is_past := timeline_blend < 0.5
	_cal_mat.albedo_texture = ProcTextures.calendar_tex(not is_past)
	_cal_mat.albedo_color = Color(0.92, 0.90, 0.86).lerp(Color(0.46, 0.52, 0.62), timeline_blend)
	_future_letters.visible = not is_past

	if _glass_mat != null:
		_glass_mat.albedo_color = Color(0.34, 0.28, 0.22).lerp(Color(0.09, 0.13, 0.19), timeline_blend)
		_glass_mat.emission = Color(0.46, 0.34, 0.18).lerp(Color(0.12, 0.20, 0.34), timeline_blend)
		_glass_mat.emission_energy_multiplier = lerpf(0.14, 0.025, timeline_blend)

	if is_past:
		_slippers_left.position = _slipper_base_l
		_slippers_left.rotation.y = 0.04
		_slippers_right.position = _slipper_base_r
		_slippers_right.rotation.y = -0.05
	else:
		_slippers_left.position = _slipper_base_l + Vector3(-0.08, 0.0, 0.08)
		_slippers_left.rotation.y = 0.48
		_slippers_right.position = _slipper_base_r + Vector3(0.14, 0.0, -0.06)
		_slippers_right.rotation.y = -0.62

	if _human_reaction_timer > 0.0:
		_human_reaction_timer = maxf(0.0, _human_reaction_timer - dt)
	if _shadow_mesh != null and _shadow_mat != null:
		_shadow_mesh.visible = is_past
		if is_past:
			var sway := sin(elapsed * 0.42) * 0.22
			if _human_reaction_timer > 0.0:
				sway = lerpf(sway, 0.0, 0.7)
			_shadow_mesh.position.x = sway
			_shadow_mat.albedo_color.a = (0.30 if _human_reaction_timer > 0.0 else 0.20) * (1.0 - timeline_blend * 1.4)

	if _memory_cooldown > 0.0:
		_memory_cooldown = maxf(0.0, _memory_cooldown - dt)
	if not is_past and _memory_cooldown <= 0.0:
		for node in _memory_nodes:
			if not bool(node["triggered"]) and active_cat_pos.distance_to(node["pos"] as Vector3) < float(node["radius"]):
				node["triggered"] = true
				_memory_cooldown = 8.0
				AudioEngine.play_memory_echo()
