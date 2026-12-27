class_name CatController
extends Node3D

## Controller Felino 3D per Sol (1956) e Nyx (2056)
## Carica res://assets/models/cat.glb (con fallback procedurale pulito),
## gestisce shader fantasma spettrale, fisica di salto, sguardo curioso, graffio e chiave in bocca.

const CAT_RADIUS: float = 0.27
const WALK_SPEED: float = 3.25
const SPRINT_SPEED: float = 4.65
const JUMP_VY: float = 5.45
const GRAVITY: float = 15.8

var cat_id: String = "sol"
var velocity: Vector3 = Vector3.ZERO
var grounded: bool = true
var horizontal_speed: float = 0.0
var is_spectral: bool = false
var is_scratching: bool = false

var _visual_root: Node3D
var _head_pivot: Node3D
var _mouth_key_holder: Node3D
var _brass_key_mesh: Node3D
var _iron_key_mesh: Node3D
var _solid_meshes: Array[MeshInstance3D] = []
var _solid_materials: Array[Material] = []
var _ghost_material: ShaderMaterial
var _anim_player: AnimationPlayer
var _step_timer: float = 0.0
var _gait_phase: float = 0.0
var _squash_vel: float = 0.0
var _squash_val: float = 0.0


func setup(id: String) -> void:
	cat_id = id
	name = "Cat_%s" % id.to_upper()

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Shader spettrale per quando il partner appartiene all'altra epoca
	var sh := load("res://shaders/spectral_ghost.gdshader") as Shader
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = sh
	if cat_id == "sol":
		_ghost_material.set_shader_parameter("ghost_color", Color(1.0, 0.74, 0.34, 1.0))
	else:
		_ghost_material.set_shader_parameter("ghost_color", Color(0.45, 0.72, 1.0, 1.0))

	_load_cat_mesh()

	# Supporto chiave trasportata in bocca
	_mouth_key_holder = Node3D.new()
	_mouth_key_holder.position = Vector3(0.0, 0.30, 0.32)
	_visual_root.add_child(_mouth_key_holder)
	_brass_key_mesh = MeshKit.build_key("brass", 0.85)
	_brass_key_mesh.visible = false
	_iron_key_mesh = MeshKit.build_key("iron", 0.85)
	_iron_key_mesh.visible = false
	_mouth_key_holder.add_child(_brass_key_mesh)
	_mouth_key_holder.add_child(_iron_key_mesh)


func _load_cat_mesh() -> void:
	var loaded_ok := false
	if ResourceLoader.exists("res://assets/models/cat.glb"):
		var packed := load("res://assets/models/cat.glb") as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			inst.scale = Vector3.ONE * 0.46
			_visual_root.add_child(inst)
			_collect_meshes(inst)
			_anim_player = _find_anim_player(inst)
			loaded_ok = _solid_meshes.size() > 0

	if not loaded_ok:
		_build_procedural_cat_fallback()

	# Applica manto Sol (arancione caldo) o Nyx (nero lucido)
	var coat_color := Color(0.84, 0.45, 0.16) if cat_id == "sol" else Color(0.11, 0.11, 0.14)
	var coat_mat := MeshKit.mat(coat_color, 0.62 if cat_id == "sol" else 0.44, 0.05)
	for mi in _solid_meshes:
		if mi.material_override == null:
			mi.material_override = coat_mat
		_solid_materials.append(mi.material_override)


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_solid_meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null


func _build_procedural_cat_fallback() -> void:
	var coat_col := Color(0.84, 0.45, 0.16) if cat_id == "sol" else Color(0.11, 0.11, 0.14)
	var coat := MeshKit.mat(coat_col, 0.58, 0.04)
	var eye_mat := MeshKit.mat(Color(0.95, 0.78, 0.22), 0.18, 0.1, null, Color(0.95, 0.76, 0.20), 0.35)

	var body := MeshKit.sphere(_visual_root, 0.16, Vector3(0, 0.22, 0), coat, Vector3(0.85, 0.85, 1.55))
	_solid_meshes.append(body)

	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 0.32, 0.22)
	_visual_root.add_child(_head_pivot)
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.115, Vector3.ZERO, coat))
	_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.005, 0.04, 0.09, Vector3(-0.06, 0.11, -0.01), coat))
	_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.005, 0.04, 0.09, Vector3(0.06, 0.11, -0.01), coat))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.018, Vector3(-0.042, 0.02, 0.098), eye_mat))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.018, Vector3(0.042, 0.02, 0.098), eye_mat))

	# Zampe + coda
	for lx in [-0.075, 0.075]:
		for lz in [-0.14, 0.14]:
			_solid_meshes.append(MeshKit.cyl(_visual_root, 0.028, 0.022, 0.18, Vector3(lx, 0.09, lz), coat))
	_solid_meshes.append(MeshKit.cyl(_visual_root, 0.018, 0.024, 0.30, Vector3(0, 0.30, -0.26), coat, Vector3(-0.55, 0, 0)))


func set_spectral(spectral: bool) -> void:
	if is_spectral == spectral:
		return
	is_spectral = spectral
	for i in range(_solid_meshes.size()):
		var mi := _solid_meshes[i]
		mi.material_override = _ghost_material if spectral else _solid_materials[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if spectral else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func set_carried_key(kind: String) -> void:
	_brass_key_mesh.visible = (kind == "brass")
	_iron_key_mesh.visible = (kind == "iron")


func trigger_squash(amount: float = 0.22) -> void:
	_squash_vel -= amount * 8.0


func step_physics(
	dt: float,
	move_input: Vector2,
	sprinting: bool,
	jump_pressed: bool,
	room: RoomBase,
	state: Dictionary,
	curiosity_target: Vector3,
	has_curiosity: bool
) -> Dictionary:
	var just_landed := false
	var target_speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var wish := Vector2(move_input.x, move_input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()

	var accel := 18.0 if grounded else 9.0
	velocity.x = lerpf(velocity.x, wish.x * target_speed, clampf(accel * dt, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, wish.y * target_speed, clampf(accel * dt, 0.0, 1.0))
	horizontal_speed = Vector2(velocity.x, velocity.z).length()

	if jump_pressed and grounded:
		velocity.y = JUMP_VY
		grounded = false
		trigger_squash(-0.18)
		var launch_surf := room.detect_surface(position, cat_id, state)
		AudioEngine.play_pawstep(launch_surf, false)

	velocity.y -= GRAVITY * dt

	var next_x := position.x + velocity.x * dt
	var next_z := position.z + velocity.z * dt
	var next_y := position.y + velocity.y * dt

	# Limiti perimetro interno stanza
	var max_x := room.room_width * 0.5 - CAT_RADIUS - 0.14
	var max_z := room.room_depth * 0.5 - CAT_RADIUS - 0.14
	next_x = clampf(next_x, -max_x, max_x)
	next_z = clampf(next_z, -max_z, max_z)

	# Risoluzione collider solidi della stanza
	for col in room.get_solid_colliders(cat_id, state):
		if position.y >= float(col["max_y"]) - 0.06:
			continue
		var res := PuzzleLogic.resolve_circle_rect(
			next_x, next_z, CAT_RADIUS,
			float(col["x"]), float(col["z"]), float(col["w"]), float(col["d"])
		)
		if res["hit"]:
			next_x = float(res["x"])
			next_z = float(res["z"])

	# Calcolo altezza superficie camminabile (pavimento + piattaforme statiche e dinamiche)
	var support_y: float = 0.0
	var all_plats: Array[Dictionary] = room.get_static_platforms()
	all_plats.append_array(room.get_dynamic_platforms(cat_id, state))
	for p in all_plats:
		var top_y := float(p["top_y"])
		if position.y + 0.24 < top_y:
			continue
		if absf(next_x - float(p["x"])) <= float(p["w"]) * 0.5 + CAT_RADIUS * 0.42 and absf(next_z - float(p["z"])) <= float(p["d"]) * 0.5 + CAT_RADIUS * 0.42:
			support_y = maxf(support_y, top_y)

	if next_y <= support_y:
		if not grounded and velocity.y < -1.8:
			just_landed = true
			trigger_squash(0.24)
			var land_surf := room.detect_surface(Vector3(next_x, support_y, next_z), cat_id, state)
			AudioEngine.play_pawstep(land_surf, true)
		next_y = support_y
		velocity.y = 0.0
		grounded = true
	else:
		grounded = false

	position = Vector3(next_x, next_y, next_z)

	# Orientamento corpo + sguardo curioso verso oggetti interagibili
	if horizontal_speed > 0.16:
		var target_yaw := atan2(velocity.x, velocity.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(11.0 * dt, 0.0, 1.0))
	elif has_curiosity:
		var look_yaw := atan2(curiosity_target.x - position.x, curiosity_target.z - position.z)
		rotation.y = lerp_angle(rotation.y, look_yaw, clampf(3.8 * dt, 0.0, 1.0))

	if _head_pivot != null:
		if has_curiosity:
			var local_dir := to_local(curiosity_target)
			var head_yaw := clampf(atan2(local_dir.x, maxf(0.1, local_dir.z)), -0.65, 0.65)
			_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, head_yaw, clampf(7.0 * dt, 0.0, 1.0))
		else:
			_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, clampf(6.0 * dt, 0.0, 1.0))

	# Passi foley legati alla superficie
	if grounded and horizontal_speed > 0.32 and not is_spectral:
		_step_timer -= dt * (1.45 if sprinting else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.28
			var surf := room.detect_surface(position, cat_id, state)
			AudioEngine.play_pawstep(surf, false)

	_update_visual_motion(dt)
	return {"just_landed": just_landed}


func update_remote_visual(dt: float, target_pos: Vector3, target_rot_y: float, remote_speed: float, remote_grounded: bool) -> void:
	position = position.lerp(target_pos, clampf(12.0 * dt, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_rot_y, clampf(12.0 * dt, 0.0, 1.0))
	horizontal_speed = remote_speed
	grounded = remote_grounded
	_update_visual_motion(dt)


func _update_visual_motion(dt: float) -> void:
	# Molla morbida squash & stretch (salto / atterraggio / graffio)
	_squash_vel += (-_squash_val * 55.0 - _squash_vel * 9.5) * dt
	_squash_val += _squash_vel * dt

	var bob_y: float = 0.0
	var pitch: float = 0.0
	if is_scratching:
		_gait_phase += dt * 22.0
		pitch = -0.22 + sin(_gait_phase) * 0.14
	elif not grounded:
		pitch = clampf(-velocity.y * 0.045, -0.32, 0.32)
	elif horizontal_speed > 0.2:
		_gait_phase += dt * (7.5 + horizontal_speed * 2.2)
		bob_y = absf(sin(_gait_phase)) * 0.032

	_visual_root.position.y = bob_y
	_visual_root.rotation.x = lerpf(_visual_root.rotation.x, pitch, clampf(12.0 * dt, 0.0, 1.0))
	var sy := clampf(1.0 + _squash_val, 0.78, 1.24)
	var sxz := 1.0 / sqrt(sy)
	_visual_root.scale = Vector3(sxz, sy, sxz)

	if _anim_player != null:
		var anims := _anim_player.get_animation_list()
		if anims.size() > 0:
			if not _anim_player.is_playing():
				_anim_player.play(anims[0])
			_anim_player.speed_scale = clampf(horizontal_speed * 0.55, 0.15, 2.2) if grounded else 0.35
