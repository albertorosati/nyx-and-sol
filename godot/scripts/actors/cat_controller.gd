class_name CatController
extends Node3D

## Controller Felino 3D per Sol (1956) e Nyx (2056)
## Scala calibrata sul diorama (+27% protagonismo: ~0.91u lunghezza x 0.57u altezza rispetto a porte 2.4-2.8u),
## poggiati esattamente a terra (y = 0) con ombre attive, CollisionShape3D proporzionato e manti ricchi.

const CAT_SCALE_MULT: float = 1.27
const CAT_RADIUS: float = 0.33
const WALK_SPEED: float = 3.50
const SPRINT_SPEED: float = 5.05
const JUMP_VY: float = 5.75
const GRAVITY: float = 15.6

var cat_id: String = "sol"
var velocity: Vector3 = Vector3.ZERO
var grounded: bool = true
var horizontal_speed: float = 0.0
var is_spectral: bool = false
var is_scratching: bool = false
var is_napping: bool = false

var _visual_root: Node3D
var _head_pivot: Node3D
var _tail_segments: Array[Node3D] = []
var _eye_meshes: Array[MeshInstance3D] = []
var _accessory_meshes: Array[MeshInstance3D] = []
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
var _spine_bone_idx: int = -1
var _tail_bone_idx: int = -1
var _tail_bone_indices: Array[int] = []
var _tail_bone_rests: Array[Quaternion] = []
var _ear_bone_indices: Array[int] = []
var _ear_bone_rests: Array[Quaternion] = []
var _head_rest_pose: Transform3D = Transform3D.IDENTITY
var _spine_rest_pose: Transform3D = Transform3D.IDENTITY
var _tail_rest_pose: Transform3D = Transform3D.IDENTITY
var _has_head_rest: bool = false
var _has_spine_rest: bool = false
var _has_tail_rest: bool = false
var _head_yaw_cur: float = 0.0
var _head_pitch_cur: float = 0.0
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
var _jump_ear_timer: float = 0.0
var _land_ear_timer: float = 0.0
var _air_tail_blend: float = 0.0
var _tail_phase: float = 0.0
var _landing_dust_nodes: Array[Dictionary] = []
var _echo_particles: CPUParticles3D
var _local_light: OmniLight3D
var _shadow_base_alpha: float = 0.68
var _shadow_era_blend: float = 0.0
var _playful_scratch_timer: float = 0.0
var _cozy_stretch_timer: float = 0.0
var _paw_swipe_timer: float = 0.0
var _paw_windup_duration: float = 0.06
var _paw_total_duration: float = 0.28
var _paw_aim_timer: float = 0.0
var _paw_aim_yaw: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _ground_support_y: float = 0.0
var _curious_active: bool = false
var _curious_target: Vector3 = Vector3.ZERO
var _sit_blend: float = 0.0
var _wet_steps_remaining: int = 0
var _wet_step_side: bool = false
var _echo_gesture_timer: float = 6.4
var _echo_gesture_idx: int = 0
var _idle_behavior_timer: float = 3.8
var _idle_behavior_id: int = -1
var _idle_behavior_dur: float = 0.0
var _echo_look_active: bool = false
var _echo_look_target: Vector3 = Vector3.ZERO
var _landing_ring_mesh: MeshInstance3D
var _mantle_active: bool = false
var _mantle_timer: float = 0.0
var _mantle_dur: float = 0.16
var _mantle_start: Vector3 = Vector3.ZERO
var _mantle_end: Vector3 = Vector3.ZERO
var _run_streak_timer: float = 0.0
var _prev_move_dir: Vector2 = Vector2.ZERO
var _reversal_dust_cd: float = 0.0
var _jump_cut_applied: bool = false
var _paw_lunge_vel: Vector2 = Vector2.ZERO
var _meow_call_timer: float = 0.0
var _meow_glow_timer: float = 0.0
var _nap_blend: float = 0.0
var _nap_turn_t: float = 0.0
var _nap_start_yaw: float = 0.0
var _nap_target_yaw: float = 0.0


func set_echo_look_target(active: bool, target_pos: Vector3) -> void:
	_echo_look_active = active
	_echo_look_target = target_pos


func get_ground_support_y() -> float:
	return _ground_support_y


func reset_wet_steps() -> void:
	_wet_steps_remaining = 0


func setup(id: String) -> void:
	cat_id = id
	name = "Cat_%s" % id.to_upper()
	_breath_phase = 0.0 if id == "sol" else 1.9
	_blink_timer = 2.4 if id == "sol" else 3.7

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Collider fisico proporzionato al gatto ingrandito (+27%: ~0.36w x 0.53h x 0.86l) poggiato a y=0
	var body_col := StaticBody3D.new()
	body_col.collision_layer = 0
	body_col.collision_mask = 0
	var col_shape := CollisionShape3D.new()
	var box_sh := BoxShape3D.new()
	box_sh.size = Vector3(0.36, 0.53, 0.86)
	col_shape.shape = box_sh
	col_shape.position = Vector3(0.0, 0.265, 0.0)
	body_col.add_child(col_shape)
	add_child(body_col)

	# Ombra di contatto radiale morbida ancorata sempre alla superficie sotto il gatto
	_shadow_plane = MeshKit.contact_shadow(self, Vector2(0.96, 1.24), Vector3(0.0, 0.022, 0.0), _shadow_base_alpha)

	# Disco radiale morbido di atterraggio visibile solo durante i salti (ombra delicata + bordo etereo, alpha <= 0.42)
	var ring_quad := QuadMesh.new()
	ring_quad.size = Vector2(0.88, 0.88)
	_landing_ring_mesh = MeshInstance3D.new()
	_landing_ring_mesh.mesh = ring_quad
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_texture = ProcTextures.landing_disc_tex()
	disc_mat.albedo_color = Color(0.05, 0.04, 0.07, 0.38) if id == "sol" else Color(0.02, 0.04, 0.09, 0.38)
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_landing_ring_mesh.material_override = disc_mat
	_landing_ring_mesh.position = Vector3(0.0, 0.026, 0.0)
	_landing_ring_mesh.rotation.x = -PI * 0.5
	_landing_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_landing_ring_mesh.visible = false
	add_child(_landing_ring_mesh)

	# Micro-luce locale delicatissima per non creare mai un faretto sotto le zampe
	_local_light = OmniLight3D.new()
	_local_light.position = Vector3(0.0, 0.94, 0.10)
	_local_light.light_color = Color(1.0, 0.78, 0.46) if id == "sol" else Color(0.56, 0.78, 1.0)
	_local_light.light_energy = 0.18 if id == "sol" else 0.20
	_local_light.light_specular = 0.0
	_local_light.omni_range = 2.4
	_local_light.omni_attenuation = 1.0
	_local_light.shadow_enabled = false
	add_child(_local_light)

	# 4-6 particelle luminose sottili che si staccano lente dalla sagoma dell'eco (zero dischi sul pavimento)
	_echo_particles = CPUParticles3D.new()
	_echo_particles.position = Vector3(0.0, 0.36, 0.0)
	_echo_particles.amount = 5
	_echo_particles.lifetime = 2.8
	_echo_particles.speed_scale = 0.44
	_echo_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_echo_particles.emission_sphere_radius = 0.38
	_echo_particles.direction = Vector3(0.0, 0.85, 0.0)
	_echo_particles.spread = 28.0
	_echo_particles.gravity = Vector3(0.0, 0.022, 0.0)
	_echo_particles.initial_velocity_min = 0.020
	_echo_particles.initial_velocity_max = 0.052
	_echo_particles.scale_amount_min = 0.65
	_echo_particles.scale_amount_max = 1.15
	var echo_mesh := QuadMesh.new()
	echo_mesh.size = Vector2(0.030, 0.030)
	_echo_particles.mesh = echo_mesh
	var echo_mat := StandardMaterial3D.new()
	echo_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	echo_mat.albedo_color = Color(1.0, 0.84, 0.48, 0.68) if id == "sol" else Color(0.76, 0.88, 1.0, 0.62)
	echo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	echo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	echo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	echo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_echo_particles.material_override = echo_mat
	_echo_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_echo_particles.emitting = false
	_visual_root.add_child(_echo_particles)

	# Shader etereo dedicato per il gatto-eco (Fresnel puro: centro ~0.18, bordo ~0.65, zero alone a terra)
	var sh := load("res://shaders/echo_cat.gdshader") as Shader
	if sh == null:
		sh = load("res://shaders/spectral_ghost.gdshader") as Shader
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = sh
	if cat_id == "sol":
		_ghost_material.set_shader_parameter("echo_color", Color(0.84, 0.68, 0.44, 1.0))
		_ghost_material.set_shader_parameter("rim_color", Color(0.96, 0.84, 0.58, 1.0))
		_ghost_material.set_shader_parameter("center_alpha", 0.16)
		_ghost_material.set_shader_parameter("rim_alpha", 0.48)
		_ghost_material.set_shader_parameter("visibility_scale", 0.80)
	else:
		_ghost_material.set_shader_parameter("echo_color", Color(0.56, 0.68, 0.94, 1.0))
		_ghost_material.set_shader_parameter("rim_color", Color(0.82, 0.90, 0.99, 1.0))
		_ghost_material.set_shader_parameter("center_alpha", 0.16)
		_ghost_material.set_shader_parameter("rim_alpha", 0.48)
		_ghost_material.set_shader_parameter("visibility_scale", 0.80)

	_load_cat_mesh()

	# Supporto chiave trasportata in bocca (proporzionato alla scala diorama +27%)
	_mouth_key_holder = Node3D.new()
	_mouth_key_holder.position = Vector3(0.0, 0.46, 0.51)
	_visual_root.add_child(_mouth_key_holder)
	_brass_key_mesh = MeshKit.build_key("brass", 1.38)
	_brass_key_mesh.visible = false
	_iron_key_mesh = MeshKit.build_key("iron", 1.38)
	_iron_key_mesh.visible = false
	_mouth_key_holder.add_child(_brass_key_mesh)
	_mouth_key_holder.add_child(_iron_key_mesh)


func _load_cat_mesh() -> void:
	var loaded_ok := false
	if ResourceLoader.exists("res://assets/models/cat.glb"):
		var packed := load("res://assets/models/cat.glb") as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			# cat.glb nativo: 0.123w x 0.331h x 0.460l con min.y = 0 -> scala +27% (~0.91 lunghezza x 0.57 altezza)
			inst.scale = Vector3(1.98, 1.73, 1.98)
			inst.position = Vector3.ZERO
			_visual_root.add_child(inst)
			_collect_meshes(inst)
			_anim_player = _find_anim_player(inst)
			_skeleton = _find_skeleton(inst)
			if _skeleton != null:
				_head_bone_idx = _find_bone_fuzzy(_skeleton, ["Head", "head", "Neck", "neck"])
				_spine_bone_idx = _find_bone_fuzzy(_skeleton, ["Spine", "spine", "Chest", "chest", "Torso", "torso"])
				_tail_bone_idx = _find_bone_fuzzy(_skeleton, ["Tail", "tail", "Tail1", "tail_01"])
				if _head_bone_idx >= 0:
					_head_rest_pose = _skeleton.get_bone_rest(_head_bone_idx)
					_has_head_rest = true
				if _spine_bone_idx >= 0:
					_spine_rest_pose = _skeleton.get_bone_rest(_spine_bone_idx)
					_has_spine_rest = true
				if _tail_bone_idx >= 0:
					_tail_rest_pose = _skeleton.get_bone_rest(_tail_bone_idx)
					_has_tail_rest = true
				_tail_bone_indices.clear()
				_tail_bone_rests.clear()
				_ear_bone_indices.clear()
				_ear_bone_rests.clear()
				for bi in range(_skeleton.get_bone_count()):
					var bname := _skeleton.get_bone_name(bi).to_lower()
					if bname.contains("tail"):
						_tail_bone_indices.append(bi)
						_tail_bone_rests.append(_skeleton.get_bone_rest(bi).basis.orthonormalized().get_rotation_quaternion())
					elif bname.contains("ear"):
						_ear_bone_indices.append(bi)
						_ear_bone_rests.append(_skeleton.get_bone_rest(bi).basis.orthonormalized().get_rotation_quaternion())
			_setup_animations()
			loaded_ok = _solid_meshes.size() > 0

	if not loaded_ok:
		_build_procedural_cat_fallback()

	# Preserva i materiali/vertex-color/texture originali di cat.glb.
	# Sol: manto fulvo/ocra caldo con rim-light dorato-crema.
	# Nyx: manto ardesia/blu-notte vellutato con rim-light lunare e occhi leggibili.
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
					sol_mat.set_shader_parameter("coat_tint", Color(0.78, 0.90, 0.89, 1.0) if loaded_ok else Color(0.96, 0.86, 0.72, 1.0))
					sol_mat.set_shader_parameter("rim_color", Color(1.0, 0.84, 0.50, 1.0))
					sol_mat.set_shader_parameter("eye_glow_color", Color(1.0, 0.85, 0.36, 1.0))
					sol_mat.set_shader_parameter("rim_strength", 0.82)
					sol_mat.set_shader_parameter("rim_power", 2.05)
					sol_mat.set_shader_parameter("fur_tex", ProcTextures.cat_coat_sol())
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
					solid_nyx_mat.set_shader_parameter("spirit_deep", Color(0.092, 0.145, 0.260, 1.0))
					solid_nyx_mat.set_shader_parameter("spirit_mid", Color(0.210, 0.310, 0.480, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_color", Color(0.76, 0.93, 1.0, 1.0))
					solid_nyx_mat.set_shader_parameter("eye_glow_color", Color(0.84, 0.96, 1.0, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_power", 2.00)
					solid_nyx_mat.set_shader_parameter("rim_strength", 0.95)
					solid_nyx_mat.set_shader_parameter("spirit_alpha", 0.98)
					solid_nyx_mat.set_shader_parameter("fur_tex", ProcTextures.cat_coat_nyx())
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

	# Accessorio distintivo scolpito: Sol ha il collare di cuoio/ottone con medaglietta dorata
	_build_signature_accessories(loaded_ok)


func _find_bone_fuzzy(skel: Skeleton3D, candidates: Array[String]) -> int:
	for cname in candidates:
		var exact := skel.find_bone(cname)
		if exact >= 0:
			return exact
	for bi in range(skel.get_bone_count()):
		var bname := skel.get_bone_name(bi).to_lower()
		for cname in candidates:
			if bname.contains(cname.to_lower()):
				return bi
	return -1


func _build_signature_accessories(loaded_ok: bool) -> void:
	if cat_id != "sol" or not loaded_ok:
		return
	var collar_anchor := Node3D.new()
	collar_anchor.position = Vector3(0.0, 0.388, 0.235)
	collar_anchor.rotation = Vector3(0.42, 0.0, 0.0)
	collar_anchor.scale = Vector3(CAT_SCALE_MULT, CAT_SCALE_MULT, CAT_SCALE_MULT)
	_visual_root.add_child(collar_anchor)

	var leather_m := MeshKit.mat(Color(0.44, 0.16, 0.10), 0.72, 0.06)
	var brass_m := MeshKit.mat(Color(0.86, 0.68, 0.26), 0.24, 0.88, null, Color(0.76, 0.56, 0.18), 0.16)
	var strap := MeshKit.cyl(collar_anchor, 0.072, 0.076, 0.026, Vector3.ZERO, leather_m, Vector3.ZERO, 16, false)
	var tag := MeshKit.cyl(collar_anchor, 0.021, 0.021, 0.008, Vector3(0.0, -0.026, 0.074), brass_m, Vector3(PI * 0.5, 0.0, 0.0), 12, false)
	var clasp := MeshKit.sphere(collar_anchor, 0.011, Vector3(0.0, -0.004, 0.074), brass_m, Vector3.ONE, false)
	for acc in [strap, tag, clasp]:
		_accessory_meshes.append(acc)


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
	# Silhouette felina scolpita ad alta leggibilita (petto, vita, fianchi, muso, orecchie bicolore, coda articolata 4 segmenti)
	var coat := MeshKit.mat(Color.WHITE, 0.82, 0.0, ProcTextures.cat_coat_sol() if cat_id == "sol" else ProcTextures.cat_coat_nyx())
	var inner_ear := MeshKit.mat(Color(0.76, 0.52, 0.44) if cat_id == "sol" else Color(0.28, 0.36, 0.52), 0.90)
	var nose_mat := MeshKit.mat(Color(0.56, 0.34, 0.30) if cat_id == "sol" else Color(0.20, 0.24, 0.34), 0.55)
	var eye_col := Color(0.94, 0.76, 0.24) if cat_id == "sol" else Color(0.76, 0.92, 1.0)
	var eye_mat := MeshKit.mat(eye_col, 0.16, 0.05, null, eye_col, 0.42)
	var fb_root := Node3D.new()
	fb_root.scale = Vector3(CAT_SCALE_MULT, CAT_SCALE_MULT, CAT_SCALE_MULT)
	_visual_root.add_child(fb_root)

	# Torso rastremato in 3 volumi organici (petto, vita flessuosa, fianchi)
	_solid_meshes.append(MeshKit.sphere(fb_root, 0.125, Vector3(0.0, 0.255, 0.14), coat, Vector3(0.92, 0.94, 1.12)))
	_solid_meshes.append(MeshKit.sphere(fb_root, 0.112, Vector3(0.0, 0.242, -0.02), coat, Vector3(0.84, 0.86, 1.24)))
	_solid_meshes.append(MeshKit.sphere(fb_root, 0.128, Vector3(0.0, 0.252, -0.17), coat, Vector3(0.95, 0.96, 1.15)))

	# Testa scolpita con muso, guance, orecchie triangolari bicolore e occhi luminosi
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.365, 0.265)
	fb_root.add_child(_head_pivot)
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.115, Vector3.ZERO, coat, Vector3(1.04, 0.94, 1.02)))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.056, Vector3(0.0, -0.024, 0.095), coat, Vector3(1.06, 0.78, 0.92)))
	_solid_meshes.append(MeshKit.sphere(_head_pivot, 0.016, Vector3(0.0, -0.012, 0.140), nose_mat, Vector3(1.1, 0.75, 0.8), false))
	for sx_v in [-1.0, 1.0]:
		var sx: float = float(sx_v)
		var ear_x: float = sx * 0.068
		_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.008, 0.044, 0.105, Vector3(ear_x, 0.110, -0.012), coat, Vector3(0.08, 0.0, -sx * 0.18), 8))
		_solid_meshes.append(MeshKit.cyl(_head_pivot, 0.005, 0.026, 0.072, Vector3(ear_x, 0.104, 0.006), inner_ear, Vector3(0.10, 0.0, -sx * 0.18), 6, false))
		var eye := MeshKit.sphere(_head_pivot, 0.022, Vector3(sx * 0.048, 0.018, 0.096), eye_mat, Vector3(1.0, 1.05, 0.75), false)
		_eye_meshes.append(eye)
		_solid_meshes.append(eye)

	# Zampe scolpite con coscia superiore + stinco + piedino morbido
	for lx in [-0.076, 0.076]:
		for lz in [-0.185, 0.165]:
			_solid_meshes.append(MeshKit.cyl(fb_root, 0.036, 0.026, 0.115, Vector3(lx, 0.165, lz), coat, Vector3.ZERO, 10))
			_solid_meshes.append(MeshKit.cyl(fb_root, 0.024, 0.020, 0.115, Vector3(lx, 0.068, lz + (0.012 if lz > 0.0 else -0.012)), coat, Vector3.ZERO, 10))
			_solid_meshes.append(MeshKit.sphere(fb_root, 0.026, Vector3(lx, 0.018, lz + 0.024), coat, Vector3(0.95, 0.62, 1.25), false))

	# Coda articolata a 4 segmenti animabili in base allo stato del gatto
	_tail_segments.clear()
	var prev_parent: Node3D = fb_root
	var tail_specs := [
		{"pos": Vector3(0.0, 0.30, -0.28), "len": 0.14, "r0": 0.026, "r1": 0.022, "pitch": -0.52},
		{"pos": Vector3(0.0, 0.13, 0.0), "len": 0.13, "r0": 0.022, "r1": 0.018, "pitch": -0.26},
		{"pos": Vector3(0.0, 0.12, 0.0), "len": 0.12, "r0": 0.018, "r1": 0.014, "pitch": -0.18},
		{"pos": Vector3(0.0, 0.11, 0.0), "len": 0.10, "r0": 0.014, "r1": 0.008, "pitch": 0.12},
	]
	for spec in tail_specs:
		var seg_root := Node3D.new()
		seg_root.position = spec["pos"] as Vector3
		seg_root.rotation.x = float(spec["pitch"])
		prev_parent.add_child(seg_root)
		var slen := float(spec["len"])
		_solid_meshes.append(MeshKit.cyl(seg_root, float(spec["r1"]), float(spec["r0"]), slen, Vector3(0.0, slen * 0.5, 0.0), coat, Vector3.ZERO, 8))
		_tail_segments.append(seg_root)
		prev_parent = seg_root

	if cat_id == "sol":
		var collar := MeshKit.mat(Color(0.46, 0.17, 0.10), 0.72, 0.06)
		var brass := MeshKit.mat(Color(0.86, 0.68, 0.26), 0.24, 0.88)
		_accessory_meshes.append(MeshKit.cyl(fb_root, 0.078, 0.080, 0.026, Vector3(0.0, 0.33, 0.16), collar, Vector3(0.48, 0.0, 0.0), 14, false))
		_accessory_meshes.append(MeshKit.cyl(fb_root, 0.020, 0.020, 0.008, Vector3(0.0, 0.295, 0.235), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false))


func set_shadow_alpha(alpha: float) -> void:
	_shadow_base_alpha = clampf(alpha, 0.0, 0.74)
	_refresh_contact_shadow()


func update_era_shadow(blend: float) -> void:
	_shadow_era_blend = clampf(blend, 0.0, 1.0)
	_refresh_contact_shadow()


func _refresh_contact_shadow() -> void:
	if _shadow_plane == null:
		return
	# Il gatto-eco non proietta mai ombra/disco/alone sul pavimento
	_shadow_plane.visible = not is_spectral
	if _landing_ring_mesh != null:
		# Usa solo la pura ombra di contatto radiale soffice (_shadow_plane): nessuna linea/cerchio sottile in salto
		_landing_ring_mesh.visible = false
	if is_spectral:
		return
	var height_above := maxf(0.0, position.y - _ground_support_y)
	var height_fade := clampf(1.0 - height_above * 0.44, 0.30, 1.0)
	var sc := lerpf(0.62, 1.0, height_fade)
	_shadow_plane.scale = Vector3(sc, 1.0, sc)
	# Mantiene l'ombra ancorata esattamente sulla superficie sottostante (pavimento o mobile) durante i salti!
	_shadow_plane.position.y = (_ground_support_y - position.y) + 0.022
	if _shadow_plane.material_override is StandardMaterial3D:
		var shadow_mat := _shadow_plane.material_override as StandardMaterial3D
		var col := Color(0.042, 0.020, 0.016).lerp(Color(0.014, 0.024, 0.062), _shadow_era_blend)
		shadow_mat.albedo_color = Color(col.r, col.g, col.b, _shadow_base_alpha * height_fade)


func set_spectral(spectral: bool) -> void:
	if is_spectral == spectral:
		return
	is_spectral = spectral
	if spectral:
		# Ripristina subito l'assetto dritto sulle zampe (evita eco sdraiati/inclinati se il cambio epoca avviene in salto o zampata)
		velocity = Vector3.ZERO
		horizontal_speed = 0.0
		grounded = true
		is_scratching = false
		is_napping = false
		_nap_blend = 0.0
		_forced_sit = false
		_sit_blend = 0.0
		_mantle_active = false
		_playful_scratch_timer = 0.0
		_paw_swipe_timer = 0.0
		_cozy_stretch_timer = 0.0
		rotation.x = 0.0
		rotation.z = 0.0
		if _visual_root != null:
			_visual_root.rotation = Vector3.ZERO
			_visual_root.position = Vector3.ZERO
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
	for acc in _accessory_meshes:
		if acc != null:
			acc.visible = not spectral
	if _shadow_plane != null:
		_shadow_plane.visible = not spectral
	if _landing_ring_mesh != null:
		_landing_ring_mesh.visible = false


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


func trigger_paw_swipe(target_pos: Vector3 = Vector3.ZERO, has_target: bool = false) -> void:
	_paw_swipe_timer = _paw_total_duration
	_idle_timer = 0.0
	if has_target:
		var dx := target_pos.x - position.x
		var dz := target_pos.z - position.z
		var dist_sq := dx * dx + dz * dz
		if dist_sq > 0.0025:
			_paw_aim_yaw = atan2(dx, dz)
			_paw_aim_timer = 0.24
			var inv_d := 1.0 / sqrt(dist_sq)
			# Micro-slancio felino morbido verso il bersaglio della zampata
			_paw_lunge_vel = Vector2(dx * inv_d, dz * inv_d) * (1.85 if grounded else 0.75)
	trigger_squash(0.16)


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
				mat.albedo_color.a = float(item.get("base_a", 0.24)) * fade
		i -= 1


func _spawn_landing_dust(pos: Vector3, count: int = 4) -> void:
	for i in range(count):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = MeshKit.get_radial_shadow_texture()
		mat.albedo_color = Color(0.76, 0.70, 0.58, 0.30)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var mesh := QuadMesh.new()
		var sz := randf_range(0.036, 0.056)
		mesh.size = Vector2(sz, sz)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		var ang := float(i) * (TAU / float(maxi(1, count))) + randf_range(-0.35, 0.35)
		mi.position = Vector3(cos(ang) * 0.14, (pos.y - position.y) + 0.045, sin(ang) * 0.14)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_landing_dust_nodes.append({
			"mesh": mi,
			"mat": mat,
			"base_a": 0.30,
			"age": 0.0,
			"dur": 0.34 + float(i) * 0.05,
			"drift": Vector3(cos(ang) * 0.36, randf_range(0.08, 0.18), sin(ang) * 0.36),
		})


func react_to_meow(source_pos: Vector3) -> void:
	_meow_turn_timer = 1.05
	_meow_turn_target = source_pos


func trigger_expressive_meow(is_echo: bool = false) -> void:
	_meow_call_timer = 0.56 if is_echo else 0.52
	_jump_ear_timer = maxf(_jump_ear_timer, 0.30)
	_ear_twitch_timer = 0.04
	trigger_squash(0.08 if is_echo else 0.12)
	if is_echo:
		_meow_glow_timer = 0.95


func set_purring(active: bool) -> void:
	purring = active


func resolve_era_unstuck(room: RoomBase, state: Dictionary) -> void:
	if room == null:
		return
	var solids: Array[Dictionary] = room.get_solid_colliders(cat_id, state)
	var all_plats: Array[Dictionary] = room.get_static_platforms()
	all_plats.append_array(room.get_dynamic_platforms(cat_id, state))
	var max_x := room.room_width * 0.5 - CAT_RADIUS - 0.14
	var max_z := room.room_depth * 0.5 - CAT_RADIUS - 0.14
	var px := clampf(position.x, -max_x, max_x)
	var py := maxf(0.0, position.y)
	var pz := clampf(position.z, -max_z, max_z)

	for col in solids:
		var max_y := float(col["max_y"])
		if py >= max_y - 0.04:
			continue
		var res := PuzzleLogic.resolve_circle_rect(
			px, pz, CAT_RADIUS,
			float(col["x"]), float(col["z"]), float(col["w"]), float(col["d"])
		)
		if bool(res["hit"]):
			# Se sopra esiste una piattaforma raggiungibile vicina, appoggia dolcemente il gatto sopra; altrimenti scosta di lato
			var lifted := false
			for p in all_plats:
				var top_y := float(p["top_y"])
				if absf(px - float(p["x"])) <= float(p["w"]) * 0.5 + CAT_RADIUS * 0.35 and absf(pz - float(p["z"])) <= float(p["d"]) * 0.5 + CAT_RADIUS * 0.35:
					if top_y >= py and top_y - py <= 0.65:
						py = top_y
						velocity.y = 0.0
						grounded = true
						lifted = true
						break
			if not lifted:
				px = clampf(float(res["x"]), -max_x, max_x)
				pz = clampf(float(res["z"]), -max_z, max_z)

	position = Vector3(px, py, pz)
	_ground_support_y = py if grounded else 0.0
	_mantle_active = false
	_refresh_contact_shadow()


func step_physics(
	dt: float,
	move_input: Vector2,
	sprinting: bool,
	jump_pressed: bool,
	room: RoomBase,
	state: Dictionary,
	curiosity_target: Vector3,
	has_curiosity: bool,
	jump_held: bool = true
) -> Dictionary:
	var just_landed := false
	_curious_active = has_curiosity
	_curious_target = curiosity_target
	if _reversal_dust_cd > 0.0:
		_reversal_dust_cd = maxf(0.0, _reversal_dust_cd - dt)

	# Auto-mantle morbido (0.16s): scavalca il bordo invece di rimbalzare
	if _mantle_active:
		_mantle_timer += dt
		var u := clampf(_mantle_timer / maxf(0.05, _mantle_dur), 0.0, 1.0)
		var ease_u := 1.0 - pow(1.0 - u, 3.0)
		var arc_y := sin(u * PI) * 0.14
		position = _mantle_start.lerp(_mantle_end, ease_u) + Vector3(0.0, arc_y, 0.0)
		_ground_support_y = _mantle_end.y
		grounded = false
		if u >= 1.0:
			_mantle_active = false
			position = _mantle_end
			velocity.y = 0.0
			grounded = true
			just_landed = true
			_land_ear_timer = 0.22
			trigger_squash(0.20)
			_spawn_landing_dust(position, 4)
		_update_visual_motion(dt)
		_update_landing_dust(dt)
		return {"just_landed": just_landed}

	var wish := Vector2(move_input.x, move_input.y)
	var wish_len := wish.length()
	if wish_len > 1.0:
		wish = wish / wish_len
		wish_len = 1.0

	# Corsa progressiva: dopo ~0.6s di movimento continuo accelera morbidamente fino a +18%
	if wish_len > 0.25:
		_run_streak_timer = minf(1.25, _run_streak_timer + dt)
		var wish_dir := wish / wish_len
		if _prev_move_dir.length_squared() > 0.25 and grounded and horizontal_speed > 2.2 and _reversal_dust_cd <= 0.0:
			if _prev_move_dir.dot(wish_dir) < -0.45:
				_spawn_landing_dust(position, 3)
				_reversal_dust_cd = 0.24
				_run_streak_timer = 0.0
		_prev_move_dir = wish_dir
	else:
		_run_streak_timer = maxf(0.0, _run_streak_timer - dt * 2.5)
		if wish_len < 0.05:
			_prev_move_dir = Vector2.ZERO

	var streak_bonus := 1.0 + smoothstep(0.60, 1.05, _run_streak_timer) * 0.18
	var target_speed := (SPRINT_SPEED if sprinting else WALK_SPEED) * streak_bonus

	var accel := 18.5 if grounded else 10.0
	velocity.x = lerpf(velocity.x, wish.x * target_speed, clampf(accel * dt, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, wish.y * target_speed, clampf(accel * dt, 0.0, 1.0))
	if _paw_lunge_vel.length_squared() > 0.01:
		velocity.x += _paw_lunge_vel.x * dt * 10.0
		velocity.z += _paw_lunge_vel.y * dt * 10.0
		_paw_lunge_vel *= exp(-12.0 * dt)
	else:
		_paw_lunge_vel = Vector2.ZERO
	horizontal_speed = Vector2(velocity.x, velocity.z).length()
	if horizontal_speed < 0.16 and grounded and _paw_swipe_timer <= 0.0:
		_idle_timer += dt
	else:
		_idle_timer = 0.0

	# Coyote time (0.13s) + Jump buffer (0.13s) per salti generosi e responsivi in stato di flow
	if grounded:
		_coyote_timer = 0.13
		_jump_cut_applied = false
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - dt)

	if jump_pressed:
		_jump_buffer_timer = 0.13
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - dt)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_VY
		grounded = false
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_jump_cut_applied = false
		_idle_timer = 0.0
		_jump_ear_timer = 0.28
		trigger_squash(-0.22)
		_spawn_landing_dust(position, 3)
		var launch_surf := room.detect_surface(position, cat_id, state)
		AudioEngine.play_jump_takeoff(launch_surf, cat_id == "sol")

	# Salto ad altezza variabile: rilasciando Salta in anticipo si ottiene un balzo corto preciso
	if not grounded and not jump_held and not _jump_cut_applied and velocity.y > 2.2:
		velocity.y *= 0.54
		_jump_cut_applied = true

	velocity.y -= GRAVITY * dt

	var next_x := position.x + velocity.x * dt
	var next_z := position.z + velocity.z * dt
	var next_y := position.y + velocity.y * dt

	# Limiti perimetro interno stanza
	var max_x := room.room_width * 0.5 - CAT_RADIUS - 0.14
	var max_z := room.room_depth * 0.5 - CAT_RADIUS - 0.14
	next_x = clampf(next_x, -max_x, max_x)
	next_z = clampf(next_z, -max_z, max_z)

	var all_plats: Array[Dictionary] = room.get_static_platforms()
	all_plats.append_array(room.get_dynamic_platforms(cat_id, state))

	# Auto-mantle geometrico: se in volo vicino a un bordo leggermente sopra le zampe (0.26..0.44m)
	if not grounded and wish_len > 0.25 and velocity.y > -3.8 and velocity.y < 3.5:
		for p in all_plats:
			var top_y := float(p["top_y"])
			var dy_ledge := top_y - position.y
			if dy_ledge < 0.24 or dy_ledge > 0.44:
				continue
			var px := float(p["x"])
			var pz := float(p["z"])
			var hw := float(p["w"]) * 0.5
			var hd := float(p["d"]) * 0.5
			var cur_out := maxf(absf(position.x - px) - hw, absf(position.z - pz) - hd)
			var next_in := maxf(absf(next_x - px) - hw, absf(next_z - pz) - hd)
			if cur_out > -0.02 and cur_out <= CAT_RADIUS + 0.24 and next_in <= CAT_RADIUS * 0.85:
				var end_x := clampf(px + clampf(position.x - px, -hw + 0.22, hw - 0.22), -max_x, max_x)
				var end_z := clampf(pz + clampf(position.z - pz, -hd + 0.22, hd - 0.22), -max_z, max_z)
				# Evita auto-mantle dentro pareti o ostacoli piu alti del bordo
				var blocked_top := false
				for col_m in room.get_solid_colliders(cat_id, state):
					if float(col_m["max_y"]) <= top_y + 0.22:
						continue
					var mres := PuzzleLogic.resolve_circle_rect(
						end_x, end_z, CAT_RADIUS * 0.82,
						float(col_m["x"]), float(col_m["z"]), float(col_m["w"]), float(col_m["d"])
					)
					if bool(mres["hit"]):
						blocked_top = true
						break
				if blocked_top:
					continue
				_mantle_active = true
				_mantle_timer = 0.0
				_mantle_dur = 0.16
				_mantle_start = position
				_mantle_end = Vector3(end_x, top_y, end_z)
				_jump_ear_timer = 0.24
				rotation.y = atan2(end_x - position.x, end_z - position.z)
				trigger_squash(-0.14)
				AudioEngine.play_jump_takeoff("wood_furniture", cat_id == "sol")
				_update_visual_motion(dt)
				_update_landing_dust(dt)
				return {"just_landed": false}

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
	for p in all_plats:
		var top_y := float(p["top_y"])
		if position.y + 0.24 < top_y:
			continue
		if absf(next_x - float(p["x"])) <= float(p["w"]) * 0.5 + CAT_RADIUS * 0.42 and absf(next_z - float(p["z"])) <= float(p["d"]) * 0.5 + CAT_RADIUS * 0.42:
			support_y = maxf(support_y, top_y)
	_ground_support_y = support_y

	if next_y <= support_y:
		if not grounded and velocity.y < -1.8:
			just_landed = true
			_land_ear_timer = 0.26
			trigger_squash(0.28)
			var land_surf := room.detect_surface(Vector3(next_x, support_y, next_z), cat_id, state)
			var impact_str: float = clampf(absf(velocity.y) / 6.0, 0.75, 1.35)
			AudioEngine.play_pawstep(land_surf, true, cat_id == "sol", impact_str)
			_spawn_landing_dust(Vector3(next_x, support_y, next_z), 5)
		next_y = support_y
		velocity.y = 0.0
		grounded = true
	else:
		grounded = false

	position = Vector3(next_x, next_y, next_z)

	# Orientamento corpo + soft auto-aim su Zampa + sguardo curioso verso oggetti interagibili
	if _paw_aim_timer > 0.0:
		_paw_aim_timer = maxf(0.0, _paw_aim_timer - dt)
		rotation.y = lerp_angle(rotation.y, _paw_aim_yaw, clampf(18.0 * dt, 0.0, 1.0))
	elif horizontal_speed > 0.16:
		var target_yaw := atan2(velocity.x, velocity.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(11.5 * dt, 0.0, 1.0))
	elif has_curiosity:
		var look_yaw := atan2(curiosity_target.x - position.x, curiosity_target.z - position.z)
		rotation.y = lerp_angle(rotation.y, look_yaw, clampf(3.8 * dt, 0.0, 1.0))

	# Zampe umide di Nyx nel 2056 dopo il passaggio in pozzanghera (lascia 5 impronte a pavimento)
	var nyx_in_puddle: bool = false
	if cat_id == "nyx" and grounded and not is_spectral and position.y < 0.08 and room.ambient_interactables != null:
		nyx_in_puddle = room.ambient_interactables.is_pos_in_puddle(position)
		if nyx_in_puddle:
			_wet_steps_remaining = 5

	# Passi foley legati alla superficie
	if grounded and horizontal_speed > 0.32 and not is_spectral:
		_step_timer -= dt * (1.45 if sprinting else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.28
			var surf := room.detect_surface(position, cat_id, state)
			AudioEngine.play_pawstep(surf, false, cat_id == "sol")
			if cat_id == "nyx" and position.y < 0.08 and not nyx_in_puddle and _wet_steps_remaining > 0 and room.ambient_interactables != null:
				_wet_steps_remaining -= 1
				room.ambient_interactables.spawn_wet_pawprint(position, rotation.y, _wet_step_side)
				_wet_step_side = not _wet_step_side

	_update_visual_motion(dt)
	_update_landing_dust(dt)
	return {"just_landed": just_landed}


func update_remote_visual(dt: float, target_pos: Vector3, target_rot_y: float, remote_speed: float, remote_grounded: bool) -> void:
	position = position.lerp(target_pos, clampf(12.0 * dt, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, target_rot_y, clampf(12.0 * dt, 0.0, 1.0))
	horizontal_speed = remote_speed
	grounded = remote_grounded
	_ground_support_y = position.y if grounded else 0.0
	_update_visual_motion(dt)


var _forced_sit: bool = false


func set_forced_sit(enabled: bool) -> void:
	_forced_sit = enabled
	if enabled:
		_idle_timer = 5.0
	else:
		_idle_timer = 0.0


func start_nap(spot_pos: Vector3) -> void:
	if is_napping or is_spectral:
		return
	is_napping = true
	velocity = Vector3.ZERO
	horizontal_speed = 0.0
	is_scratching = false
	_idle_timer = 5.0
	_nap_turn_t = 0.0
	_nap_start_yaw = rotation.y
	_nap_target_yaw = rotation.y + PI
	var dx := clampf(spot_pos.x - position.x, -0.22, 0.22)
	var dz := clampf(spot_pos.z - position.z, -0.22, 0.22)
	position.x += dx
	position.z += dz
	set_purring(true)


func wake_from_nap(play_stretch: bool = true) -> void:
	if not is_napping:
		return
	is_napping = false
	_idle_timer = 0.0
	_nap_turn_t = 0.0
	set_purring(false)
	if play_stretch and not is_spectral:
		trigger_cozy_stretch(0.58)


func update_idle_visual(dt: float, other_cat_pos: Vector3 = Vector3.INF) -> void:
	# Garantisce che l'eco spettrale resti sempre dritto sulle zampe (solo yaw Y) e mai capovolto/inclinato
	rotation.x = 0.0
	rotation.z = 0.0
	if is_spectral and _visual_root != null:
		_visual_root.rotation.x = 0.0
		_visual_root.rotation.z = 0.0
	if _forced_sit:
		horizontal_speed = 0.0
		_idle_timer = maxf(_idle_timer + dt, 5.0)
	elif horizontal_speed < 0.16:
		_idle_timer += dt
	else:
		_idle_timer = 0.0
	_ground_support_y = position.y if grounded else 0.0
	if is_spectral:
		if _shadow_plane != null:
			_shadow_plane.visible = false
		if _landing_ring_mesh != null:
			_landing_ring_mesh.visible = false
		if _local_light != null:
			_local_light.visible = false
	# L'eco spettrale respira, segue dolcemente con lo sguardo il gatto attivo (< 2.8m) e compie piccoli gesti dritti
	if (is_spectral or _forced_sit) and other_cat_pos.is_finite() and position.distance_to(other_cat_pos) < 2.8:
		_curious_active = true
		_curious_target = other_cat_pos + Vector3(0.0, 0.30, 0.0)
	else:
		_curious_active = false
	if is_spectral:
		_echo_gesture_timer -= dt
		if _echo_gesture_timer <= 0.0:
			_echo_gesture_timer = randf_range(6.0, 8.0)
			if _echo_gesture_idx % 2 == 0:
				_blink_timer = 0.11
			else:
				_ear_twitch_timer = 0.14
			_echo_gesture_idx += 1
	_update_visual_motion(dt)


func _update_visual_motion(dt: float) -> void:
	_breath_phase += dt * 2.1
	if _meow_call_timer > 0.0:
		_meow_call_timer = maxf(0.0, _meow_call_timer - dt)
	if _meow_glow_timer > 0.0:
		_meow_glow_timer = maxf(0.0, _meow_glow_timer - dt)
	if is_spectral and _ghost_material != null:
		var breath_vis := 0.78 + 0.06 * sin(_breath_phase * 0.65)
		var echo_boost := sin(clampf(_meow_glow_timer / 0.95, 0.0, 1.0) * PI) * 0.16
		_ghost_material.set_shader_parameter("visibility_scale", clampf(breath_vis + echo_boost, 0.0, 0.96))

	var move_factor := clampf(horizontal_speed / WALK_SPEED, 0.0, 1.35)
	var tail_rate := lerpf(1.30, 3.05, clampf(move_factor, 0.0, 1.0))
	if _curious_active or _paw_swipe_timer > 0.0:
		tail_rate = 3.25
	elif not grounded:
		tail_rate = 2.1
	_tail_phase += dt * tail_rate
	_air_tail_blend = lerpf(_air_tail_blend, 0.0 if grounded else 1.0, clampf(10.0 * dt, 0.0, 1.0))

	if _jump_ear_timer > 0.0:
		_jump_ear_timer = maxf(0.0, _jump_ear_timer - dt)
	if _land_ear_timer > 0.0:
		_land_ear_timer = maxf(0.0, _land_ear_timer - dt)

	_blink_timer -= dt
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(3.2, 5.4)
	_ear_twitch_timer -= dt
	if _ear_twitch_timer <= 0.0:
		_ear_twitch_timer = randf_range(4.8, 8.6)

	# Molla morbida squash & stretch (0.12s reattivi su decollo/atterraggio/zampata)
	_squash_vel += (-_squash_val * 64.0 - _squash_vel * 10.5) * dt
	_squash_val += _squash_vel * dt

	var want_nap := 1.0 if (is_napping and not is_spectral) else 0.0
	_nap_blend = lerpf(_nap_blend, want_nap, clampf(4.0 * dt, 0.0, 1.0))
	if is_napping and not is_spectral and _nap_turn_t < 0.45:
		_nap_turn_t = minf(0.45, _nap_turn_t + dt)
		var turn_u := smoothstep(0.0, 0.45, _nap_turn_t)
		rotation.y = lerp_angle(_nap_start_yaw, _nap_target_yaw, turn_u)

	var is_calm_idle := (_idle_timer >= 2.2 and grounded and not _curious_active and _paw_swipe_timer <= 0.0 and not is_scratching and horizontal_speed < 0.08)
	var want_sit := 1.0 if (_forced_sit or is_calm_idle or is_napping) else 0.0
	_sit_blend = lerpf(_sit_blend, want_sit, clampf(2.6 * dt, 0.0, 1.0))

	# Ciclo organico di micro-comportamenti felini ogni 3.5–6.0s quando seduto (interrotto subito dall'input)
	if is_calm_idle and not is_spectral and not is_napping and _cozy_stretch_timer <= 0.0:
		if _idle_behavior_dur > 0.0:
			_idle_behavior_dur = maxf(0.0, _idle_behavior_dur - dt)
			if _idle_behavior_dur <= 0.0:
				_idle_behavior_id = -1
				_idle_behavior_timer = randf_range(3.5, 6.0)
		else:
			_idle_behavior_timer -= dt
			if _idle_behavior_timer <= 0.0:
				_idle_behavior_id = randi() % 4
				match _idle_behavior_id:
					0:
						# Scatto rapido orecchie verso il suono della stanza
						_ear_twitch_timer = 0.01
						_idle_behavior_dur = 0.95
					1:
						# Breve sguardo in alto seguendo pulviscolo/falena
						_idle_behavior_dur = 1.65
					2:
						# Breve cenno di toeletta
						_idle_behavior_dur = 1.85
					_:
						# Piccolo stiracchiamento prima di tornare seduto
						_cozy_stretch_timer = 0.78
						_idle_behavior_dur = 1.05
	else:
		_idle_behavior_id = -1
		_idle_behavior_dur = 0.0
		if horizontal_speed >= 0.08 or _paw_swipe_timer > 0.0 or not grounded:
			_idle_behavior_timer = randf_range(3.5, 6.0)

	var purr_tuck := 0.018 if purring else 0.0
	var bob_y: float = (-0.042 - purr_tuck) * _sit_blend - 0.048 * _nap_blend
	var pitch: float = (0.085 + (0.03 if purring else 0.0)) * _sit_blend * (1.0 - _nap_blend * 0.65)
	var roll_z: float = 0.065 * _nap_blend
	var lunge_z: float = 0.0
	var stretch_z: float = (1.0 - (0.06 + (0.04 if purring else 0.0)) * _sit_blend) * (1.0 - 0.16 * _nap_blend)
	var nap_breath := sin(_breath_phase * 0.55) * 0.024 * _nap_blend
	var breath_sy: float = 1.0 + sin(_breath_phase) * (0.010 if purring else 0.016) * (1.0 - _nap_blend) + nap_breath - (0.07 + (0.03 if purring else 0.0)) * _sit_blend - 0.14 * _nap_blend

	if _playful_scratch_timer > 0.0:
		_playful_scratch_timer = maxf(0.0, _playful_scratch_timer - dt)
	if _cozy_stretch_timer > 0.0:
		_cozy_stretch_timer = maxf(0.0, _cozy_stretch_timer - dt)
	if _paw_swipe_timer > 0.0:
		_paw_swipe_timer = maxf(0.0, _paw_swipe_timer - dt)

	var active_scratch := is_scratching or _playful_scratch_timer > 0.0
	var gait_undulate := 0.0
	if active_scratch:
		_gait_phase += dt * 22.0
		pitch = -0.20 + sin(_gait_phase) * 0.12
	elif _cozy_stretch_timer > 0.0:
		var st_phase := sin(clampf(_cozy_stretch_timer / 0.80, 0.0, 1.0) * PI)
		pitch = 0.22 * st_phase
		stretch_z = 1.0 + 0.18 * st_phase
		breath_sy = 1.0 - 0.10 * st_phase
	elif _paw_swipe_timer > 0.0:
		# Anticipazione 0.06s (carica indietro) + arco leggibile della zampata in avanti
		var elapsed_paw := _paw_total_duration - _paw_swipe_timer
		if elapsed_paw < _paw_windup_duration:
			var w_t := elapsed_paw / maxf(0.001, _paw_windup_duration)
			pitch = 0.16 * w_t
			lunge_z = -0.055 * w_t
			breath_sy = 1.0 - 0.08 * w_t
		else:
			var sw_t := clampf((elapsed_paw - _paw_windup_duration) / maxf(0.001, _paw_total_duration - _paw_windup_duration), 0.0, 1.0)
			var arc := sin(sw_t * PI)
			pitch = -0.28 * arc
			lunge_z = 0.095 * arc
			stretch_z = 1.0 + 0.08 * arc
	elif not grounded:
		pitch = clampf(-velocity.y * 0.044, -0.32, 0.30)
		stretch_z = 1.0 + clampf(absf(velocity.y) * 0.018, 0.0, 0.09)
	elif horizontal_speed > 0.22:
		_gait_phase += dt * (7.2 + horizontal_speed * 1.9)
		gait_undulate = clampf((horizontal_speed - 0.22) / 3.4, 0.0, 1.0)
		bob_y = absf(sin(_gait_phase)) * (0.013 if _anim_player != null else 0.034)
		# Leggera ondulazione organica della schiena durante camminata e corsa
		pitch = sin(_gait_phase * 2.0 - 0.45) * 0.032 * gait_undulate
		roll_z = sin(_gait_phase) * 0.026 * gait_undulate
		breath_sy = 1.0

	if is_spectral:
		pitch = 0.0
		roll_z = 0.0
		bob_y = 0.0
		lunge_z = 0.0
		_visual_root.position.y = 0.0
		_visual_root.position.z = 0.0
		_visual_root.rotation.x = 0.0
		_visual_root.rotation.z = 0.0
	else:
		_visual_root.position.y = bob_y
		_visual_root.position.z = lerpf(_visual_root.position.z, lunge_z, clampf(22.0 * dt, 0.0, 1.0))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, pitch, clampf(14.0 * dt, 0.0, 1.0))

	# Calcolo target sguardo testa (miagolio -> curiosita enigma/eco -> pisolino -> toeletta/idle vivo + ondulazione andatura)
	var target_head_yaw := 0.0
	var target_head_pitch := 0.0
	if _nap_blend > 0.35 and not is_spectral:
		target_head_yaw = 0.56 * _nap_blend
		target_head_pitch = (-0.28 + sin(_breath_phase * 0.55) * 0.022) * _nap_blend
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(5.5 * dt, 0.0, 1.0))
	elif _meow_turn_timer > 0.0:
		_meow_turn_timer = maxf(0.0, _meow_turn_timer - dt)
		var local_m := to_local(_meow_turn_target)
		target_head_yaw = clampf(atan2(local_m.x, maxf(0.1, local_m.z)), -0.72, 0.72)
		target_head_pitch = sin(_breath_phase * 8.0) * 0.03
		if not is_spectral:
			_visual_root.rotation.z = sin(_breath_phase * 11.0) * 0.018
	elif _curious_active:
		var local_c := to_local(_curious_target)
		target_head_yaw = clampf(atan2(local_c.x, maxf(0.12, local_c.z)), -0.68, 0.68)
		target_head_pitch = clampf(atan2(local_c.y - 0.34, maxf(0.35, Vector2(local_c.x, local_c.z).length())), -0.22, 0.32)
		if not is_spectral:
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(7.5 * dt, 0.0, 1.0))
	elif _echo_look_active:
		var local_e := to_local(_echo_look_target)
		target_head_yaw = clampf(atan2(local_e.x, maxf(0.12, local_e.z)), -0.68, 0.68)
		target_head_pitch = clampf(atan2(local_e.y - 0.34, maxf(0.35, Vector2(local_e.x, local_e.z).length())), -0.18, 0.24)
		if not is_spectral:
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(7.0 * dt, 0.0, 1.0))
	elif _idle_timer >= 2.2:
		# Idle vivo dopo 2.2s: comportamento scelto (scatto orecchie / sguardo in alto / toeletta / respiro calmo)
		match _idle_behavior_id:
			1:
				target_head_yaw = sin(_breath_phase * 0.65) * 0.28
				target_head_pitch = 0.28 + sin(_breath_phase * 1.1) * 0.05
			2:
				target_head_yaw = 0.26
				target_head_pitch = -0.24 + sin(_breath_phase * 5.6) * 0.09
			0:
				target_head_yaw = 0.32 if int(_breath_phase * 2.0) % 2 == 0 else -0.32
				target_head_pitch = 0.06
			_:
				target_head_yaw = sin(_breath_phase * 0.34) * 0.22
				target_head_pitch = sin(_breath_phase * 0.22) * 0.05
		if not is_spectral:
			_visual_root.rotation.z = sin(_breath_phase * 0.35) * 0.014
	else:
		if gait_undulate > 0.02:
			target_head_yaw = sin(_gait_phase) * 0.045 * gait_undulate
			target_head_pitch = -sin(_gait_phase * 2.0) * 0.042 * gait_undulate
		if not is_spectral:
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(8.5 * dt, 0.0, 1.0))

	# Reattivita testa e orecchie su salto, atterraggio e miao espressivo
	var jump_perk := sin(clampf(_jump_ear_timer / 0.28, 0.0, 1.0) * PI)
	var land_dip := sin(clampf(_land_ear_timer / 0.26, 0.0, 1.0) * PI)
	var meow_lift := sin(clampf(_meow_call_timer / 0.54, 0.0, 1.0) * PI)
	target_head_pitch += jump_perk * 0.12 - land_dip * 0.15 + meow_lift * 0.24

	_head_yaw_cur = lerpf(_head_yaw_cur, target_head_yaw, clampf(8.5 * dt, 0.0, 1.0))
	_head_pitch_cur = lerpf(_head_pitch_cur, target_head_pitch, clampf(8.5 * dt, 0.0, 1.0))

	var blink_closed := _blink_timer < 0.11 or _nap_blend > 0.42
	var ear_react_roll := 0.0
	if _ear_twitch_timer < 0.14:
		ear_react_roll = sin(_ear_twitch_timer * 38.0) * 0.062
	elif _land_ear_timer > 0.0:
		ear_react_roll = sin(_land_ear_timer * 28.0) * 0.050
	elif _jump_ear_timer > 0.0:
		ear_react_roll = sin(_jump_ear_timer * 24.0) * 0.036

	if _head_pivot != null:
		_head_pivot.rotation.y = _head_yaw_cur
		_head_pivot.rotation.x = _head_pitch_cur
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, ear_react_roll, clampf(16.0 * dt, 0.0, 1.0))
	for em in _eye_meshes:
		if em != null:
			em.scale.y = lerpf(em.scale.y, 0.14 if blink_closed else 1.05, clampf(26.0 * dt, 0.0, 1.0))

	# Coda procedurale articolata a S continua (alta e curva camminando, estesa in equilibrio in salto, avvolta nel pisolino)
	if not _tail_segments.is_empty():
		var walk_amp := 0.26 if (_curious_active or _paw_swipe_timer > 0.0) else (0.14 if horizontal_speed < 0.16 else 0.23)
		var amp := lerpf(walk_amp, 0.11, _air_tail_blend) * (1.0 - _nap_blend * 0.85)
		var base_pitches: PackedFloat32Array = PackedFloat32Array([-0.52, -0.26, -0.18, 0.12])
		for ti in range(_tail_segments.size()):
			var seg := _tail_segments[ti]
			var is_tip := (ti >= _tail_segments.size() - 2)
			var sit_tail_scale := (1.0 if is_tip else 0.36) if _sit_blend > 0.4 else 1.0
			var tip_flick := sin(_tail_phase * 2.1 - float(ti)) * 0.14 * _sit_blend * (1.0 - _nap_blend) if is_tip else 0.0
			var meow_vib := sin(_breath_phase * 22.0 - float(ti)) * 0.16 * meow_lift if is_tip else 0.0
			var nap_curl := 0.42 * _nap_blend
			var s_wave := sin(_tail_phase - float(ti) * 0.72) * amp * (1.0 + float(ti) * 0.20) * sit_tail_scale + tip_flick + meow_vib + nap_curl
			seg.rotation.z = s_wave
			var base_pitch: float = base_pitches[mini(ti, 3)]
			var walk_lift := (-0.12 if ti == 0 else 0.09) * gait_undulate
			var sit_wrap := (0.28 if ti == 0 else 0.16) * _sit_blend + 0.16 * _nap_blend
			var air_extend := (0.44 if ti == 0 else 0.14) * _air_tail_blend
			seg.rotation.x = lerpf(seg.rotation.x, base_pitch + walk_lift + sit_wrap + air_extend - 0.10 * meow_lift, clampf(10.0 * dt, 0.0, 1.0))

	var sy := clampf((1.0 + _squash_val) * breath_sy, 0.68, 1.24)
	var sxz := (1.0 / sqrt(sy)) * (1.0 + 0.08 * _nap_blend)
	_visual_root.scale = Vector3(sxz, sy, sxz * stretch_z)
	_refresh_contact_shadow()

	# Animazione procedurale fluida su ossa reali di cat.glb (Spine + Head + Ears + catena coda S-curve)
	if _skeleton != null:
		if _spine_bone_idx >= 0 and _has_spine_rest:
			var spine_pitch := sin(_gait_phase * 2.0) * 0.045 * gait_undulate - land_dip * 0.08 + jump_perk * 0.07
			var spine_yaw := sin(_gait_phase) * 0.040 * gait_undulate
			var spine_q := Quaternion.from_euler(Vector3(spine_pitch, spine_yaw, 0.0))
			_skeleton.set_bone_pose_rotation(_spine_bone_idx, _spine_rest_pose.basis.orthonormalized().get_rotation_quaternion() * spine_q)
		if _head_bone_idx >= 0 and _has_head_rest:
			var head_rot := Quaternion.from_euler(Vector3(_head_pitch_cur * 0.60, _head_yaw_cur * 0.68, ear_react_roll))
			_skeleton.set_bone_pose_rotation(_head_bone_idx, _head_rest_pose.basis.orthonormalized().get_rotation_quaternion() * head_rot)
		for ei in range(_ear_bone_indices.size()):
			var ear_side := -1.0 if (ei % 2 == 0) else 1.0
			var ear_pitch := jump_perk * 0.24 - land_dip * 0.28
			var ear_roll := ear_react_roll * 2.2 * ear_side
			var ear_q := Quaternion.from_euler(Vector3(ear_pitch, 0.0, ear_roll))
			_skeleton.set_bone_pose_rotation(_ear_bone_indices[ei], _ear_bone_rests[ei] * ear_q)
		if not _tail_bone_indices.is_empty():
			var walk_tail_amp := 0.25 if (_curious_active or _paw_swipe_timer > 0.0) else (0.14 if horizontal_speed < 0.16 else 0.24)
			var tail_amp := lerpf(walk_tail_amp, 0.10, _air_tail_blend)
			for ti in range(_tail_bone_indices.size()):
				var frac := float(ti) / float(maxi(1, _tail_bone_indices.size() - 1))
				var meow_vib_b := sin(_breath_phase * 24.0 - float(ti)) * 0.14 * meow_lift * frac
				var s_yaw := sin(_tail_phase - float(ti) * 0.78) * tail_amp * (0.85 + frac * 0.45) + meow_vib_b
				var s_roll := cos(_tail_phase * 0.75 - float(ti) * 0.55) * tail_amp * 0.30
				# Alta e curva a S camminando; distesa in equilibrio durante il salto
				var walk_lift := lerpf(0.26, -0.14, frac) * maxf(gait_undulate, 0.45 if _curious_active else 0.20)
				var sit_drop := -0.14 * _sit_blend * (1.0 - frac * 0.5)
				var air_balance := lerpf(-0.32, 0.06, frac) * _air_tail_blend
				var tail_pitch := lerpf(walk_lift + sit_drop, air_balance, _air_tail_blend) + 0.14 * meow_lift * (1.0 - frac * 0.4)
				var tq := Quaternion.from_euler(Vector3(tail_pitch, s_yaw, s_roll))
				_skeleton.set_bone_pose_rotation(_tail_bone_indices[ti], _tail_bone_rests[ti] * tq)
		elif _tail_bone_idx >= 0 and _has_tail_rest:
			var tail_amp := 0.24 if (_curious_active or _paw_swipe_timer > 0.0) else (0.13 if horizontal_speed < 0.16 else 0.22)
			var tail_lift := lerpf(0.22 if (_curious_active or gait_undulate > 0.2) else (-0.14 * _sit_blend), -0.26, _air_tail_blend) + 0.12 * meow_lift
			var tail_q := Quaternion.from_euler(Vector3(tail_lift, sin(_tail_phase) * tail_amp + sin(_breath_phase * 22.0) * 0.12 * meow_lift, cos(_tail_phase * 0.75) * tail_amp * 0.35))
			_skeleton.set_bone_pose_rotation(_tail_bone_idx, _tail_rest_pose.basis.orthonormalized().get_rotation_quaternion() * tail_q)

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
			target_speed = 0.82 if _sit_blend > 0.5 else 1.0

		if target_anim != &"" and (target_anim != _current_anim or not _anim_player.is_playing()):
			_current_anim = target_anim
			_anim_player.play(target_anim, 0.2)
		_anim_player.speed_scale = target_speed
