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
	var shadow_pos := Vector3(-6.18, 1.85, 2.8)
	var shadow_rot_y := PI * 0.5
	var slip_pos := Vector3(-0.6, 0.02, 2.1)
	var letters_pos := Vector3(0.0, 0.015, -4.65)
	var letters_rot_y := 0.0

	match room_id:
		"room2":
			cal_pos = Vector3(-5.15, 2.25, -5.08)
			shadow_pos = Vector3(-6.18, 1.85, 2.6)
			slip_pos = Vector3(1.45, 0.02, 1.85)
			letters_pos = Vector3(5.68, 0.015, -1.65)
			letters_rot_y = -PI * 0.5
		"room3":
			cal_pos = Vector3(-1.85, 2.32, -5.08)
			shadow_pos = Vector3(-6.18, 1.85, 2.65)
			slip_pos = Vector3(-1.55, 0.02, 2.05)
			letters_pos = Vector3(5.68, 0.015, 1.85)
			letters_rot_y = -PI * 0.5
		"room4":
			cal_pos = Vector3(-5.05, 2.28, -5.08)
			shadow_pos = Vector3(-6.18, 1.85, -3.72)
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

	# 2. Porta interna con vetro smerigliato (emissione morbida) e ombra umana in movimento nel 1956
	var door_grp := Node3D.new()
	door_grp.position = shadow_pos
	door_grp.rotation.y = shadow_rot_y
	add_child(door_grp)
	var wood_m := MeshKit.register_ageable(ageable_list, MeshKit.mat(Color(0.26, 0.15, 0.10), 0.84, 0.0, ProcTextures.wood_grain(Color(0.28, 0.17, 0.11), Color(0.18, 0.10, 0.06))))
	MeshKit.box(door_grp, Vector3(1.12, 2.02, 0.08), Vector3.ZERO, wood_m, Vector3.ZERO, false)
	_glass_mat = MeshKit.mat(Color(0.68, 0.58, 0.44), 0.28, 0.0, null, Color(0.86, 0.64, 0.34), 0.34)
	_glass_mat.set_meta(&"glossy_category", "glass")
	MeshKit.plane(door_grp, Vector2(0.94, 1.82), Vector3(0, 0, 0.048), _glass_mat, Vector3(PI * 0.5, 0, 0))
	MeshKit.box(door_grp, Vector3(0.96, 0.05, 0.06), Vector3(0, 0.0, 0.05), wood_m, Vector3.ZERO, false)
	MeshKit.box(door_grp, Vector3(0.05, 1.84, 0.06), Vector3(0, 0.0, 0.05), wood_m, Vector3.ZERO, false)

	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.albedo_color = Color(0.12, 0.08, 0.06, 0.34)
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mesh = MeshKit.sphere(door_grp, 0.32, Vector3(0, -0.15, 0.055), _shadow_mat, Vector3(0.85, 2.2, 0.1))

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

	# 4. Lettere ingiallite del 1958 infilate sotto la porta (visibili solo nel 2056)
	_future_letters = Node3D.new()
	_future_letters.position = letters_pos
	_future_letters.rotation.y = letters_rot_y
	var env_mat := MeshKit.mat(Color(0.74, 0.66, 0.50), 0.94)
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
	_cal_mat.albedo_color = Color(0.92, 0.90, 0.86).lerp(Color(0.56, 0.62, 0.72), timeline_blend)
	_future_letters.visible = not is_past

	if _glass_mat != null:
		_glass_mat.albedo_color = Color(0.68, 0.58, 0.44).lerp(Color(0.16, 0.22, 0.34), timeline_blend)
		_glass_mat.emission = Color(0.88, 0.66, 0.36).lerp(Color(0.20, 0.32, 0.56), timeline_blend)
		_glass_mat.emission_energy_multiplier = lerpf(0.36, 0.08, timeline_blend)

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
	_shadow_mesh.visible = is_past
	if is_past:
		var sway := sin(elapsed * 0.42) * 0.34
		if _human_reaction_timer > 0.0:
			sway = lerpf(sway, 0.0, 0.7)
		_shadow_mesh.position.x = sway
		_shadow_mat.albedo_color.a = (0.38 if _human_reaction_timer > 0.0 else 0.24) * (1.0 - timeline_blend * 1.4)

	if _memory_cooldown > 0.0:
		_memory_cooldown = maxf(0.0, _memory_cooldown - dt)
	if not is_past and _memory_cooldown <= 0.0:
		for node in _memory_nodes:
			if not bool(node["triggered"]) and active_cat_pos.distance_to(node["pos"] as Vector3) < float(node["radius"]):
				node["triggered"] = true
				_memory_cooldown = 8.0
				AudioEngine.play_memory_echo()
