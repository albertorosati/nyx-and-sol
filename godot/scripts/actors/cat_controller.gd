class_name CatController
extends Node3D

## Controller Felino 3D per Sol (1956) e Nyx (2056)
## Scala calibrata sul diorama (~0.72u lunghezza x 0.45u altezza rispetto a porte 2.4-2.8u),
## poggiati esattamente a terra (y = 0) con ombre attive, CollisionShape3D proporzionato e manti ricchi.

const CAT_RADIUS: float = 0.28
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
var _shadow_plane: MeshInstance3D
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

	# Collider fisico proporzionato al gatto (~0.28w x 0.42h x 0.68l) poggiato a y=0
	var body_col := StaticBody3D.new()
	body_col.collision_layer = 0
	body_col.collision_mask = 0
	var col_shape := CollisionShape3D.new()
	var box_sh := BoxShape3D.new()
	box_sh.size = Vector3(0.28, 0.42, 0.68)
	col_shape.shape = box_sh
	col_shape.position = Vector3(0.0, 0.21, 0.0)
	body_col.add_child(col_shape)
	add_child(body_col)

	# Ombra di contatto morbida sotto le zampe
	_shadow_plane = MeshKit.contact_shadow(self, Vector2(0.56, 0.82), Vector3(0.0, 0.012, 0.0), 0.50)

	# Shader spettrale discreto (non esplode mai in bianco!)
	var sh := load("res://shaders/spectral_ghost.gdshader") as Shader
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = sh
	if cat_id == "sol":
		_ghost_material.set_shader_parameter("ghost_color", Color(0.88, 0.60, 0.28, 1.0))
		_ghost_material.set_shader_parameter("base_alpha", 0.22)
	else:
		_ghost_material.set_shader_parameter("ghost_color", Color(0.32, 0.48, 0.80, 1.0))
		_ghost_material.set_shader_parameter("base_alpha", 0.26)

	_load_cat_mesh()

	# Supporto chiave trasportata in bocca (proporzionato alla nuova scala)
	_mouth_key_holder = Node3D.new()
	_mouth_key_holder.position = Vector3(0.0, 0.36, 0.40)
	_visual_root.add_child(_mouth_key_holder)
	_brass_key_mesh = MeshKit.build_key("brass", 1.15)
	_brass_key_mesh.visible = false
	_iron_key_mesh = MeshKit.build_key("iron", 1.15)
	_iron_key_mesh.visible = false
	_mouth_key_holder.add_child(_brass_key_mesh)
	_mouth_key_holder.add_child(_iron_key_mesh)


func _load_cat_mesh() -> void:
	var loaded_ok := false
	if ResourceLoader.exists("res://assets/models/cat.glb"):
		var packed := load("res://assets/models/cat.glb") as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			# cat.glb nativo: 0.123w x 0.331h x 0.460l con min.y = 0 -> scala a ~0.72 lunghezza x 0.45 altezza
			inst.scale = Vector3(1.56, 1.36, 1.56)
			inst.position = Vector3.ZERO
			_visual_root.add_child(inst)
			_collect_meshes(inst)
			_anim_player = _find_anim_player(inst)
			loaded_ok = _solid_meshes.size() > 0

	if not loaded_ok:
		_build_procedural_cat_fallback()

	# Manto caldo fulvo/tigrato per Sol; tono blu-indaco scuro con rim-light/fresnel azzurro-argento per Nyx
	var coat_mat: Material
	if cat_id == "sol":
		coat_mat = MeshKit.mat(Color.WHITE, 0.82, 0.0, ProcTextures.cat_coat_sol())
	else:
		var nyx_sh := load("res://shaders/nyx_coat.gdshader") as Shader
		if nyx_sh != null:
			var nsm := ShaderMaterial.new()
			nsm.shader = nyx_sh
			nsm.set_shader_parameter("coat_tex", ProcTextures.cat_coat_nyx())
			nsm.set_shader_parameter("rim_color", Color(0.55, 0.78, 1.0, 1.0))
			nsm.set_shader_parameter("rim_power", 2.4)
			nsm.set_shader_parameter("rim_strength", 0.86)
			coat_mat = nsm
		else:
			coat_mat = MeshKit.mat(Color(0.92, 0.95, 1.0), 0.74, 0.04, ProcTextures.cat_coat_nyx(), Color(0.24, 0.42, 0.74), 0.28)
	for mi in _solid_meshes:
		mi.material_override = coat_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_solid_materials.append(coat_mat)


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
	var coat := MeshKit.mat(Color.WHITE, 0.82, 0.0, ProcTextures.cat_coat_sol() if cat_id == "sol" else ProcTextures.cat_coat_nyx())
	var eye_mat := MeshKit.mat(Color(0.92, 0.74, 0.22), 0.20, 0.05, null, Color(0.90, 0.72, 0.20), 0.28)

	var body := MeshKit.sphere(_visual_root, 0.18, Vector3(0, 0.24, 0), coat, Vector3(0.88, 0.88, 1.85))
	_solid_meshes.append(body)

	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 0.36, 0.28)
	_visual_root.add_child(_head_pivot)
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.13, Vector3.ZERO, coat))
	_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.008, 0.048, 0.11, Vector3(-0.07, 0.12, -0.01), coat))
	_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.008, 0.048, 0.11, Vector3(0.07, 0.12, -0.01), coat))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.020, Vector3(-0.048, 0.02, 0.11), eye_mat))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.020, Vector3(0.048, 0.02, 0.11), eye_mat))

	for lx in [-0.085, 0.085]:
		for lz in [-0.18, 0.18]:
			_solid_meshes.append(MeshKit.cyl(_visual_root, 0.032, 0.024, 0.20, Vector3(lx, 0.10, lz), coat))
	_solid_meshes.append(MeshKit.cyl(_visual_root, 0.020, 0.028, 0.36, Vector3(0, 0.34, -0.32), coat, Vector3(-0.55, 0, 0)))


func set_spectral(spectral: bool) -> void:
	if is_spectral == spectral:
		return
	is_spectral = spectral
	for i in range(_solid_meshes.size()):
		var mi := _solid_meshes[i]
		mi.material_override = _ghost_material if spectral else _solid_materials[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if spectral else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _shadow_plane != null:
		_shadow_plane.visible = not spectral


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
