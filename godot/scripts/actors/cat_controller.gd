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
var _solid_surface_mats: Array[Array] = []
var _ghost_material: ShaderMaterial
var _anim_player: AnimationPlayer
var _anim_idle: StringName = &""
var _anim_walk: StringName = &""
var _anim_run: StringName = &""
var _current_anim: StringName = &""
var _skeleton: Skeleton3D
var _head_bone_idx: int = -1
var _tail_bone_idx: int = -1
var _head_yaw_cur: float = 0.0
var _breath_phase: float = 0.0
var _step_timer: float = 0.0
var _gait_phase: float = 0.0
var _squash_vel: float = 0.0
var _squash_val: float = 0.0
var _idle_timer: float = 0.0
var _meow_turn_timer: float = 0.0
var _meow_turn_target: Vector3 = Vector3.ZERO
var purring: bool = false
var _blink_timer: float = 0.0
var _ear_twitch_timer: float = 0.0
var _tail_phase: float = 0.0
var _landing_dust_nodes: Array[Dictionary] = []
var _echo_particles: CPUParticles3D
var _local_light: OmniLight3D
var _shadow_base_alpha: float = 0.68
var _shadow_era_blend: float = 0.0
var _playful_scratch_timer: float = 0.0
var _cozy_stretch_timer: float = 0.0
var _paw_swipe_timer: float = 0.0


func setup(id: String) -> void:
	cat_id = id
	name = "Cat_%s" % id.to_upper()
	_breath_phase = 0.0 if id == "sol" else 1.9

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

	# Ombra di contatto radiale morbida e ben radicata sotto le zampe (y = +0.022, sopra pavimento e tappeti +0.018)
	_shadow_plane = MeshKit.contact_shadow(self, Vector2(0.76, 0.98), Vector3(0.0, 0.022, 0.0), _shadow_base_alpha)

	# Micro-luce locale delicatissima (-60% energia, alzata con attenuazione 1.0) per non creare mai un faretto sotto le zampe
	# La leggibilita di Sol e Nyx e affidata principalmente al rim-light Fresnel sui loro shader
	_local_light = OmniLight3D.new()
	_local_light.position = Vector3(0.0, 0.78, 0.08)
	_local_light.light_color = Color(1.0, 0.78, 0.46) if id == "sol" else Color(0.56, 0.78, 1.0)
	_local_light.light_energy = 0.16 if id == "sol" else 0.18
	_local_light.light_specular = 0.0
	_local_light.omni_range = 2.2
	_local_light.omni_attenuation = 1.0
	_local_light.shadow_enabled = false
	add_child(_local_light)

	_echo_particles = CPUParticles3D.new()
	_echo_particles.amount = 6 if id == "sol" else 4
	_echo_particles.lifetime = 2.6
	_echo_particles.speed_scale = 0.48
	_echo_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_echo_particles.emission_sphere_radius = 0.42
	_echo_particles.direction = Vector3(0.0, 0.20, 0.0)
	_echo_particles.gravity = Vector3(0.0, 0.012, 0.0)
	_echo_particles.initial_velocity_min = 0.015
	_echo_particles.initial_velocity_max = 0.048
	_echo_particles.scale_amount_min = 0.72
	_echo_particles.scale_amount_max = 1.25
	var echo_mesh := QuadMesh.new()
	echo_mesh.size = Vector2(0.044, 0.044)
	_echo_particles.mesh = echo_mesh
	var echo_mat := StandardMaterial3D.new()
	echo_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	echo_mat.albedo_color = Color(0.98, 0.78, 0.36, 0.62) if id == "sol" else Color(0.56, 0.80, 1.0, 0.44)
	echo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	echo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	echo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	echo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_echo_particles.material_override = echo_mat
	_echo_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_echo_particles.emitting = false
	_visual_root.add_child(_echo_particles)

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
			_skeleton = _find_skeleton(inst)
			if _skeleton != null:
				_head_bone_idx = _skeleton.find_bone("Head")
				_tail_bone_idx = _skeleton.find_bone("Tail")
			_setup_animations()
			loaded_ok = _solid_meshes.size() > 0

	if not loaded_ok:
		_build_procedural_cat_fallback()

	# Preserva i materiali/vertex-color/texture originali di cat.glb.
	# Sol usa manto fulvo caldo con rim-light Fresnel dorato-crema (sol_coat.gdshader).
	# Nyx usa manto ardesia/blu-notte con rim-light argento-lunare e occhi luminosi (nyx_coat.gdshader).
	var sol_sh: Shader = load("res://shaders/sol_coat.gdshader") as Shader if cat_id == "sol" else null
	var nyx_sh: Shader = load("res://shaders/nyx_coat.gdshader") as Shader if cat_id != "sol" else null

	_solid_surface_mats.clear()
	for mi in _solid_meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_override = null
		var surf_mats: Array = []
		var scount := mi.mesh.get_surface_count() if mi.mesh != null else 0
		for si in range(scount):
			var orig := mi.mesh.surface_get_material(si)
			if orig == null:
				orig = mi.get_active_material(si)
			if cat_id == "sol":
				var sm_out: Material
				if sol_sh != null:
					var sol_mat := ShaderMaterial.new()
					sol_mat.shader = sol_sh
					sol_mat.set_shader_parameter("coat_tint", Color(0.76, 0.88, 0.88, 1.0) if loaded_ok else Color(0.96, 0.86, 0.72, 1.0))
					sol_mat.set_shader_parameter("rim_color", Color(1.0, 0.86, 0.56, 1.0))
					sol_mat.set_shader_parameter("rim_strength", 0.74)
					sol_mat.set_shader_parameter("rim_power", 2.20)
					if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
						sol_mat.set_shader_parameter("albedo_tex", (orig as StandardMaterial3D).albedo_texture)
						sol_mat.set_shader_parameter("has_albedo_tex", true)
					else:
						sol_mat.set_shader_parameter("has_albedo_tex", false)
					sm_out = sol_mat
				else:
					var sm: StandardMaterial3D
					if orig is StandardMaterial3D:
						sm = (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
					else:
						sm = StandardMaterial3D.new()
					if loaded_ok:
						sm.vertex_color_use_as_albedo = true
						sm.vertex_color_is_srgb = false
						if sm.albedo_texture == null:
							sm.albedo_color = Color(0.58, 0.80, 0.86)
						else:
							sm.albedo_color = sm.albedo_color * Color(0.62, 0.84, 0.88)
					sm.roughness = 0.84
					sm.metallic = 0.0
					sm.emission_enabled = true
					sm.emission = Color(0.56, 0.46, 0.26)
					sm.emission_energy_multiplier = 0.08
					sm_out = sm
				mi.set_surface_override_material(si, sm_out)
				surf_mats.append(sm_out)
			else:
				var nm: Material
				if nyx_sh != null:
					var solid_nyx_mat := ShaderMaterial.new()
					solid_nyx_mat.shader = nyx_sh
					solid_nyx_mat.set_shader_parameter("spirit_deep", Color(0.085, 0.135, 0.245, 1.0))
					solid_nyx_mat.set_shader_parameter("spirit_mid", Color(0.195, 0.290, 0.455, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_color", Color(0.74, 0.90, 1.0, 1.0))
					solid_nyx_mat.set_shader_parameter("eye_glow_color", Color(0.76, 0.92, 1.0, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_power", 2.15)
					solid_nyx_mat.set_shader_parameter("rim_strength", 0.88)
					solid_nyx_mat.set_shader_parameter("spirit_alpha", 0.98)
					if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
						solid_nyx_mat.set_shader_parameter("albedo_tex", (orig as StandardMaterial3D).albedo_texture)
						solid_nyx_mat.set_shader_parameter("has_albedo_tex", true)
					else:
						solid_nyx_mat.set_shader_parameter("has_albedo_tex", false)
					nm = solid_nyx_mat
				else:
					var fallback_sm := StandardMaterial3D.new()
					fallback_sm.albedo_color = Color(0.095, 0.14, 0.24)
					fallback_sm.roughness = 0.82
					fallback_sm.metallic = 0.0
					nm = fallback_sm
				mi.set_surface_override_material(si, nm)
				surf_mats.append(nm)
		_solid_surface_mats.append(surf_mats)


func _setup_animations() -> void:
	if _anim_player == null:
		return
	var anims := _anim_player.get_animation_list()
	for raw_name in anims:
		var lower := String(raw_name).to_lower()
		var anim := _anim_player.get_animation(raw_name)
		if anim != null and (lower.contains("idle") or lower.contains("walk") or lower.contains("run") or lower.contains("trot") or lower.contains("loop")):
			anim.loop_mode = Animation.LOOP_LINEAR
		if _anim_idle == &"" and lower.contains("idle"):
			_anim_idle = raw_name
		elif _anim_walk == &"" and lower.contains("walk"):
			_anim_walk = raw_name
		elif _anim_run == &"" and (lower.contains("run") or lower.contains("gallop") or lower.contains("sprint")):
			_anim_run = raw_name
	if _anim_idle == &"" and anims.size() > 0:
		_anim_idle = anims[0]
		var first_anim := _anim_player.get_animation(_anim_idle)
		if first_anim != null:
			first_anim.loop_mode = Animation.LOOP_LINEAR
	if _anim_walk == &"":
		_anim_walk = _anim_idle
	if _anim_run == &"":
		_anim_run = _anim_walk
	if _anim_idle != &"":
		_current_anim = _anim_idle
		_anim_player.play(_anim_idle)
		# Sfasa la fase di Idle tra Sol e Nyx così non si muovono mai in perfetta sincronia robotica
		var idle_a := _anim_player.get_animation(_anim_idle)
		if idle_a != null and idle_a.length > 0.5:
			_anim_player.seek(0.0 if cat_id == "sol" else idle_a.length * 0.43, true)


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


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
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
	_solid_meshes.append(MeshKit.cyl(_visual_root, 0.018, 0.026, 0.20, Vector3(0.0, 0.38, -0.34), coat, Vector3(-0.42, 0.0, 0.0)))
	_solid_meshes.append(MeshKit.cyl(_visual_root, 0.012, 0.020, 0.18, Vector3(0.0, 0.30, -0.49), coat, Vector3(-0.78, 0.0, 0.05)))
	_solid_meshes.append(MeshKit.cyl(_visual_root, 0.008, 0.014, 0.14, Vector3(0.02, 0.20, -0.60), coat, Vector3(-1.04, 0.0, 0.10)))
	if cat_id == "sol":
		var collar := MeshKit.mat(Color(0.52, 0.20, 0.12), 0.72, 0.06)
		_solid_meshes.append(MeshKit.cyl(_visual_root, 0.075, 0.075, 0.025, Vector3(0.0, 0.34, 0.12), collar, Vector3(PI * 0.5, 0.0, 0.0), 14))
	else:
		var moon_band := MeshKit.mat(Color(0.58, 0.74, 0.88), 0.34, 0.12, null, Color(0.48, 0.72, 1.0), 0.20)
		_solid_meshes.append(MeshKit.cyl(_visual_root, 0.018, 0.018, 0.025, Vector3(0.0, 0.30, -0.49), moon_band, Vector3(-0.78, 0.0, 0.05), 12))


func set_shadow_alpha(alpha: float) -> void:
	_shadow_base_alpha = clampf(alpha, 0.0, 0.74)
	_refresh_contact_shadow()


func update_era_shadow(blend: float) -> void:
	_shadow_era_blend = clampf(blend, 0.0, 1.0)
	_refresh_contact_shadow()


func _refresh_contact_shadow() -> void:
	if _shadow_plane == null:
		return
	var jump_h := 0.0 if grounded else maxf(0.0, velocity.y * 0.08 + 0.18)
	var height_fade := clampf(1.0 - jump_h * 0.62, 0.34, 1.0)
	var sc := lerpf(0.70, 1.0, height_fade)
	_shadow_plane.scale = Vector3(sc, 1.0, sc)
	_shadow_plane.position.y = 0.022
	if _shadow_plane.material_override is StandardMaterial3D:
		var shadow_mat := _shadow_plane.material_override as StandardMaterial3D
		var col := Color(0.042, 0.020, 0.016).lerp(Color(0.014, 0.024, 0.062), _shadow_era_blend)
		shadow_mat.albedo_color = Color(col.r, col.g, col.b, _shadow_base_alpha * height_fade)


func set_spectral(spectral: bool) -> void:
	if is_spectral == spectral:
		return
	is_spectral = spectral
	if _echo_particles != null:
		_echo_particles.emitting = spectral
	if _local_light != null:
		_local_light.visible = not spectral
	for i in range(_solid_meshes.size()):
		var mi := _solid_meshes[i]
		if spectral:
			mi.material_override = _ghost_material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = null
			if i < _solid_surface_mats.size():
				var surf_mats: Array = _solid_surface_mats[i]
				for si in range(surf_mats.size()):
					mi.set_surface_override_material(si, surf_mats[si] as Material)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _shadow_plane != null:
		_shadow_plane.visible = not spectral


func set_carried_key(kind: String) -> void:
	_brass_key_mesh.visible = (kind == "brass")
	_iron_key_mesh.visible = (kind == "iron")


func trigger_squash(amount: float = 0.22) -> void:
	_squash_vel -= amount * 8.0


func trigger_playful_scratch(duration: float = 0.55) -> void:
	_playful_scratch_timer = maxf(_playful_scratch_timer, duration)
	trigger_squash(0.14)


func trigger_cozy_stretch(duration: float = 0.80) -> void:
	_cozy_stretch_timer = maxf(_cozy_stretch_timer, duration)


func trigger_paw_swipe() -> void:
	_paw_swipe_timer = 0.26
	trigger_squash(0.18)


func _update_landing_dust(dt: float) -> void:
	var i := _landing_dust_nodes.size() - 1
	while i >= 0:
		var item: Dictionary = _landing_dust_nodes[i]
		var age := float(item["age"]) + dt
		if age >= float(item["dur"]):
			(item["mesh"] as Node).queue_free()
			_landing_dust_nodes.remove_at(i)
		else:
			item["age"] = age
			var mi: MeshInstance3D = item["mesh"]
			mi.position += (item["drift"] as Vector3) * dt
			var mat: StandardMaterial3D = item["mat"]
			if mat != null:
				var fade := 1.0 - age / float(item["dur"])
				mat.albedo_color.a = 0.24 * fade
		i -= 1


func _spawn_landing_dust(pos: Vector3) -> void:
	for i in range(3):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.58, 0.48, 0.24)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.018, 0.018)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos + Vector3(randf_range(-0.12, 0.12), 0.055, randf_range(-0.12, 0.12))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_landing_dust_nodes.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": 0.36 + float(i) * 0.08,
			"drift": Vector3(randf_range(-0.08, 0.08), randf_range(0.05, 0.12), randf_range(-0.08, 0.08)),
		})


func react_to_meow(source_pos: Vector3) -> void:
	_meow_turn_timer = 1.05
	_meow_turn_target = source_pos


func set_purring(active: bool) -> void:
	purring = active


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
	if horizontal_speed < 0.16:
		_idle_timer += dt
	else:
		_idle_timer = 0.0

	if jump_pressed and grounded:
		velocity.y = JUMP_VY
		grounded = false
		trigger_squash(-0.18)
		var launch_surf := room.detect_surface(position, cat_id, state)
		AudioEngine.play_pawstep(launch_surf, false, cat_id == "sol")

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
			AudioEngine.play_pawstep(land_surf, true, cat_id == "sol")
			_spawn_landing_dust(Vector3(next_x, support_y, next_z))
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
			AudioEngine.play_pawstep(surf, false, cat_id == "sol")

	_update_visual_motion(dt)
	_update_landing_dust(dt)
	return {"just_landed": just_landed}


func update_remote_visual(dt: float, target_pos: Vector3, target_rot_y: float, remote_speed: float, remote_grounded: bool) -> void:
	position = position.lerp(target_pos, clampf(12.0 * dt, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_rot_y, clampf(12.0 * dt, 0.0, 1.0))
	horizontal_speed = remote_speed
	grounded = remote_grounded
	_update_visual_motion(dt)


func update_idle_visual(dt: float) -> void:
	if horizontal_speed < 0.16:
		_idle_timer += dt
	else:
		_idle_timer = 0.0
	_update_visual_motion(dt)


func _update_visual_motion(dt: float) -> void:
	_breath_phase += dt * 2.1
	if is_spectral and _ghost_material != null:
		var alpha_wave := 0.055 * sin(_breath_phase * 0.72)
		var base_alpha := 0.22 if cat_id == "sol" else 0.26
		_ghost_material.set_shader_parameter("base_alpha", clampf(base_alpha + alpha_wave, 0.18, 0.32))
	_tail_phase += dt * (1.15 if horizontal_speed < 0.16 else 2.30)
	_blink_timer -= dt
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(3.0, 5.0)
	_ear_twitch_timer -= dt
	if _ear_twitch_timer <= 0.0:
		_ear_twitch_timer = randf_range(5.0, 9.0)

	# Molla morbida squash & stretch (salto / atterraggio / graffio)
	_squash_vel += (-_squash_val * 55.0 - _squash_vel * 9.5) * dt
	_squash_val += _squash_vel * dt

	var bob_y: float = 0.0
	var pitch: float = 0.0
	var stretch_z: float = 1.0
	var breath_sy: float = 1.0 + sin(_breath_phase) * (0.008 if purring else 0.014)
	if _playful_scratch_timer > 0.0:
		_playful_scratch_timer = maxf(0.0, _playful_scratch_timer - dt)
	if _cozy_stretch_timer > 0.0:
		_cozy_stretch_timer = maxf(0.0, _cozy_stretch_timer - dt)
	if _paw_swipe_timer > 0.0:
		_paw_swipe_timer = maxf(0.0, _paw_swipe_timer - dt)

	var active_scratch := is_scratching or _playful_scratch_timer > 0.0
	if active_scratch:
		_gait_phase += dt * 22.0
		pitch = -0.20 + sin(_gait_phase) * 0.12
	elif _cozy_stretch_timer > 0.0:
		var st_phase := sin(clampf(_cozy_stretch_timer / 0.80, 0.0, 1.0) * PI)
		pitch = 0.22 * st_phase
		stretch_z = 1.0 + 0.18 * st_phase
		breath_sy = 1.0 - 0.10 * st_phase
	elif _paw_swipe_timer > 0.0:
		var sw := sin((_paw_swipe_timer / 0.26) * PI)
		pitch = -0.26 * sw
	elif not grounded:
		pitch = clampf(-velocity.y * 0.042, -0.30, 0.30)
	elif horizontal_speed > 0.22:
		_gait_phase += dt * (7.2 + horizontal_speed * 1.9)
		# Leggero rimbalzo secondario (la camminata vera arriva dalle animazioni scheletriche di cat.glb)
		bob_y = absf(sin(_gait_phase)) * (0.010 if _anim_player != null else 0.032)
		breath_sy = 1.0

	_visual_root.position.y = bob_y
	_visual_root.rotation.x = lerpf(_visual_root.rotation.x, pitch, clampf(12.0 * dt, 0.0, 1.0))
	if _head_pivot != null:
		var blink_phase := fmod(_blink_timer, 0.18)
		var blink_closed := blink_phase < 0.07
		_head_pivot.scale.y = lerpf(_head_pivot.scale.y, 0.72 if blink_closed else 1.0, clampf(22.0 * dt, 0.0, 1.0))
		if _ear_twitch_timer < 0.12:
			_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, sin(_ear_twitch_timer * 35.0) * 0.055, clampf(14.0 * dt, 0.0, 1.0))
		else:
			_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.0, clampf(8.0 * dt, 0.0, 1.0))
	var sy := clampf((1.0 + _squash_val) * breath_sy, 0.78, 1.24)
	var sxz := 1.0 / sqrt(sy)
	_visual_root.scale = Vector3(sxz, sy, sxz * stretch_z)
	_refresh_contact_shadow()

	if _skeleton != null and _tail_bone_idx >= 0:
		var tail_pose: Transform3D = _skeleton.get_bone_pose(_tail_bone_idx)
		var tail_rot := sin(_tail_phase) * (0.08 if horizontal_speed < 0.16 else 0.16)
		tail_pose = tail_pose.rotated(Vector3.UP, tail_rot)
		_skeleton.set_bone_pose(_tail_bone_idx, tail_pose)

	if _meow_turn_timer > 0.0:
		_meow_turn_timer = maxf(0.0, _meow_turn_timer - dt)
		if _head_pivot != null:
			var local_dir := to_local(_meow_turn_target)
			var turn_yaw := clampf(atan2(local_dir.x, maxf(0.1, local_dir.z)), -0.72, 0.72)
			_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, turn_yaw, clampf(9.0 * dt, 0.0, 1.0))
			_head_pivot.rotation.x = sin(_breath_phase * 8.0) * 0.025
		_visual_root.rotation.z = sin(_breath_phase * 11.0) * 0.018
	elif _idle_timer >= 4.5:
		if _head_pivot != null:
			_head_pivot.rotation.y = sin(_breath_phase * 0.28) * 0.16
			_head_pivot.rotation.x = sin(_breath_phase * 0.20) * 0.025
		_visual_root.rotation.z = sin(_breath_phase * 0.32) * 0.012
	else:
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, clampf(5.0 * dt, 0.0, 1.0))

	if _anim_player != null:
		var target_anim := _anim_idle
		var target_speed := 1.0
		if not grounded:
			target_anim = _anim_run if _anim_run != &"" else _anim_walk
			target_speed = 0.62
		elif is_scratching:
			target_anim = _anim_walk if _anim_walk != &"" else _anim_idle
			target_speed = 1.65
		elif horizontal_speed > 3.15:
			target_anim = _anim_run
			target_speed = clampf(horizontal_speed / 3.9, 0.85, 1.45)
		elif horizontal_speed > 0.20:
			target_anim = _anim_walk
			target_speed = clampf(horizontal_speed / 2.2, 0.68, 1.55)
		else:
			target_anim = _anim_idle
			target_speed = 1.0

		if target_anim != &"" and (target_anim != _current_anim or not _anim_player.is_playing()):
			_current_anim = target_anim
			_anim_player.play(target_anim, 0.2)
		_anim_player.speed_scale = target_speed
