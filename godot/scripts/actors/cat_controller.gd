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
var napping_on_comfort: bool = false
var nap_comfort_active: bool = false

var _visual_root: Node3D
var _head_pivot: Node3D
var _tail_segments: Array[Node3D] = []
var _eye_meshes: Array[MeshInstance3D] = []
var _accessory_meshes: Array[MeshInstance3D] = []
var _mouth_key_holder: Node3D
var _brass_key_mesh: Node3D
var _iron_key_mesh: Node3D
var _carried_vinyl_mesh: Node3D
var _shadow_plane: MeshInstance3D
var _solid_meshes: Array[MeshInstance3D] = []
var _solid_surface_mats: Array[Array] = []
var _ghost_material: ShaderMaterial
var _anim_player: AnimationPlayer
var _anim_tree: AnimationTree
var _anim_sm: AnimationNodeStateMachinePlayback
var _model_pivot: Node3D
var _uses_new_rig: bool = false
var _cur_sm_state: StringName = &""
var _land_anim_timer: float = 0.0
var _was_grounded_anim: bool = true
var _anim_idle: StringName = &""
var _anim_walk: StringName = &""
var _anim_run: StringName = &""
var _current_anim: StringName = &""
var _skeleton: Skeleton3D
var _hips_bone_idx: int = -1
var _head_bone_idx: int = -1
var _spine_bone_idx: int = -1
var _chest_bone_idx: int = -1
var _neck_bone_idx: int = -1
var _tail_bone_idx: int = -1
var _tail_bone_indices: Array[int] = []
var _tail_bone_rests: Array[Quaternion] = []
var _ear_bone_indices: Array[int] = []
var _ear_l_bone_idx: int = -1
var _ear_r_bone_idx: int = -1
var _ear_bone_rests: Array[Quaternion] = []
var _leg_bone_targets: Array[Dictionary] = []
var _fb_leg_pivots: Array[Dictionary] = []
var _hips_rest_pose: Transform3D = Transform3D.IDENTITY
var _head_rest_pose: Transform3D = Transform3D.IDENTITY
var _spine_rest_pose: Transform3D = Transform3D.IDENTITY
var _chest_rest_pose: Transform3D = Transform3D.IDENTITY
var _neck_rest_pose: Transform3D = Transform3D.IDENTITY
var _tail_rest_pose: Transform3D = Transform3D.IDENTITY
var _has_hips_rest: bool = false
var _has_head_rest: bool = false
var _has_spine_rest: bool = false
var _has_chest_rest: bool = false
var _has_neck_rest: bool = false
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
var _stain_steps_total: int = 0
var _stain_color: Color = Color(0.76, 0.88, 0.98, 0.76)
var _stain_kind: String = ""
var _wet_step_side: bool = false
var _echo_gesture_timer: float = 6.4
var _echo_gesture_idx: int = 0
var _idle_behavior_timer: float = 3.8
var _idle_behavior_id: int = -1
var _idle_behavior_dur: float = 0.0
var _echo_look_active: bool = false
var _echo_look_target: Vector3 = Vector3.ZERO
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
var _nap_comfort_timer: float = 0.0
var _nap_warmth_spawned: bool = false
var _breath_time: float = 0.0
var _pounce_charging: bool = false
var _pounce_charge: float = 0.0
var _pounce_target_active: bool = false
var _pounce_target_pos: Vector3 = Vector3.ZERO
var _pounce_blend: float = 0.0
var _pounce_air_timer: float = 0.0
var _wiggle_phase: float = 0.0
var _free_scratch_timer: float = 0.0
var _free_scratch_fx_cd: float = 0.0
var _free_scratch_is_wood: bool = false
var _rub_timer: float = 0.0
var _rub_side: float = 1.0
var _rub_target_pos: Vector3 = Vector3.ZERO
var _in_cat_box: bool = false
var _box_rim_y: float = 0.24
var _box_blend: float = 0.0
var _wet_paw_timer: float = 0.0
var _wet_paw_cd: float = 0.0
var _echo_shared_nap: bool = false
var _echo_nap_blend: float = 0.0
var _echo_play_dip_timer: float = 0.0
var _edge_teeter_watch: bool = false
var _sound_ear_active: bool = false
var _sound_ear_pos: Vector3 = Vector3.ZERO
var _startle_timer: float = 0.0
var _bristle_tail_timer: float = 0.0
var _startle_recoil_z: float = -1.0
var _mirror_curious: bool = false
var _mirror_tilt_rad: float = 0.0
var _mirror_look_pos: Vector3 = Vector3.ZERO
var _mirror_head_roll: float = 0.0
var _occluded_mat: ShaderMaterial = null
var _ink_outline_mat: Material = null
var _occluded_alpha: float = 0.0
var is_climbing: bool = false
var _climb_anchor: Vector3 = Vector3.ZERO
var _climb_min_y: float = 0.0
var _climb_max_y: float = 3.05
var _climb_facing_yaw: float = PI
var _climb_vel_y: float = 0.0
var _climb_phase: float = 0.0
var _climb_step_timer: float = 0.0
var _climb_mount_grace: float = 0.0
var _climb_surface: ClimbableSurface = null
var _climb_dist: float = 0.0
var _climb_total_len: float = 1.0
var _climb_material: String = "wood"
var _climb_is_slope: bool = false
var _perch_leap_active: bool = false
var _perch_start: Vector3 = Vector3.ZERO
var _perch_end: Vector3 = Vector3.ZERO
var _perch_arc_h: float = 0.65
var _perch_dur: float = 0.42
var _perch_t: float = 0.0
var _occluded_target: float = 0.0
var _occluded_check_timer: float = 0.0
var _occluded_pass_attached: bool = false
var _occluded_ray_query: PhysicsRayQueryParameters3D = null
var _sintonia_active: bool = false
var _sintonia_partner_pos: Vector3 = Vector3.ZERO
var _sintonia_blend: float = 0.0
var _sintonia_head_roll: float = 0.0
var _prev_yaw: float = 0.0
var _prev_yaw_valid: bool = false
var _bank_roll: float = 0.0
var _jump_elastic_t: float = 0.0
var _jump_elastic_dur: float = 0.09
var _jump_elastic_kind: int = 0 # 1 = stretch decollo, 2 = squash atterraggio da alto


func set_sintonia_pose(active: bool, partner_pos: Vector3 = Vector3.ZERO) -> void:
	_sintonia_active = active
	if active:
		_sintonia_partner_pos = partner_pos


func _ensure_occluded_material() -> void:
	if _occluded_mat != null:
		return
	var sh := load("res://shaders/cat_occluded_silhouette.gdshader") as Shader
	if sh == null:
		return
	_occluded_mat = ShaderMaterial.new()
	_occluded_mat.shader = sh
	var rim_col := Color(0.96, 0.78, 0.42) if cat_id == "sol" else Color(0.68, 0.84, 0.98)
	_occluded_mat.set_shader_parameter("rim_color", rim_col)
	_occluded_mat.set_shader_parameter("alpha_scale", 0.0)
	_occluded_mat.set_shader_parameter("rim_power", 2.35)


func set_ink_outline_material(outline_mat: Material) -> void:
	_ink_outline_mat = outline_mat
	_apply_solid_next_pass()


func _apply_solid_next_pass() -> void:
	var pass_mat: Material = null
	if _occluded_pass_attached and _occluded_mat != null:
		if _ink_outline_mat != null:
			_ink_outline_mat.next_pass = _occluded_mat
			pass_mat = _ink_outline_mat
		else:
			pass_mat = _occluded_mat
	else:
		if _ink_outline_mat != null:
			_ink_outline_mat.next_pass = null
			pass_mat = _ink_outline_mat
	for i in range(_solid_surface_mats.size()):
		var surf_mats: Array = _solid_surface_mats[i]
		for si in range(surf_mats.size()):
			var m: Material = surf_mats[si] as Material
			if m != null:
				# Salta gli occhi lucidi per non sporcare la pupilla col contorno
				if String(m.get_meta(&"glossy_category", "")) == "cat_eyes":
					m.next_pass = _occluded_mat if (_occluded_pass_attached and _occluded_mat != null) else null
				else:
					m.next_pass = pass_mat


func _set_occluded_next_pass(enabled: bool) -> void:
	if _occluded_pass_attached == enabled:
		return
	if enabled:
		_ensure_occluded_material()
		if _occluded_mat == null:
			return
	_occluded_pass_attached = enabled
	_apply_solid_next_pass()


func _ray_hits_aabb_segment(ray_origin: Vector3, ray_dir: Vector3, seg_len: float, box_min: Vector3, box_max: Vector3) -> bool:
	var tmin: float = 0.05
	var tmax: float = seg_len - 0.24
	if tmax <= tmin:
		return false
	for axis in range(3):
		var o: float = ray_origin[axis]
		var d: float = ray_dir[axis]
		var bmin: float = box_min[axis]
		var bmax: float = box_max[axis]
		if absf(d) < 0.00001:
			if o < bmin or o > bmax:
				return false
		else:
			var inv_d: float = 1.0 / d
			var t1: float = (bmin - o) * inv_d
			var t2: float = (bmax - o) * inv_d
			if t1 > t2:
				var tmp: float = t1
				t1 = t2
				t2 = tmp
			if t1 > tmin:
				tmin = t1
			if t2 < tmax:
				tmax = t2
			if tmin > tmax:
				return false
	return tmax >= tmin


func update_occlusion(dt: float, cam: Camera3D, room: RoomBase, state: Dictionary, suppress: bool = false) -> void:
	if suppress or is_spectral or cam == null or room == null or not visible:
		_occluded_target = 0.0
		_occluded_check_timer = 0.0
	else:
		_occluded_check_timer -= dt
		if _occluded_check_timer <= 0.0:
			_occluded_check_timer = 0.08
			var origin: Vector3 = cam.global_position
			var target: Vector3 = global_position + Vector3(0.0, 0.28, 0.0)
			var delta_v: Vector3 = target - origin
			var seg_len: float = delta_v.length()
			var occluded: bool = false
			if seg_len > 0.65:
				var ray_dir: Vector3 = delta_v / seg_len
				# 1) Controllo analitico zero-alloc sui collider arredi alti della stanza
				var solids: Array[Dictionary] = room.get_solid_colliders(cat_id, state)
				var min_cover_y: float = global_position.y + 0.36
				for ci in range(solids.size()):
					var col: Dictionary = solids[ci]
					var max_y: float = float(col.get("max_y", 0.0))
					if max_y < min_cover_y:
						continue
					var cx: float = float(col.get("x", 0.0))
					var cz: float = float(col.get("z", 0.0))
					var hw: float = float(col.get("w", 0.0)) * 0.5
					var hd: float = float(col.get("d", 0.0)) * 0.5
					var bmin := Vector3(cx - hw, 0.0, cz - hd)
					var bmax := Vector3(cx + hw, max_y, cz + hd)
					if _ray_hits_aabb_segment(origin, ray_dir, seg_len, bmin, bmax):
						occluded = true
						break
				# 2) Controllo raycast fisico su eventuali StaticBody3D con query riusata (zero allocazioni a regime)
				if not occluded and get_world_3d() != null:
					var space_state := get_world_3d().direct_space_state
					if space_state != null:
						if _occluded_ray_query == null:
							_occluded_ray_query = PhysicsRayQueryParameters3D.new()
							_occluded_ray_query.collide_with_areas = false
							_occluded_ray_query.collide_with_bodies = true
						_occluded_ray_query.from = origin
						_occluded_ray_query.to = origin + ray_dir * (seg_len - 0.24)
						var hit: Dictionary = space_state.intersect_ray(_occluded_ray_query)
						if not hit.is_empty():
							occluded = true
			_occluded_target = 0.38 if occluded else 0.0

	var fade_step: float = (0.38 / 0.15) * dt
	_occluded_alpha = move_toward(_occluded_alpha, _occluded_target, fade_step)
	if _occluded_alpha > 0.004 and not is_spectral:
		_set_occluded_next_pass(true)
		if _occluded_mat != null:
			_occluded_mat.set_shader_parameter("alpha_scale", clampf(_occluded_alpha, 0.0, 0.42))
	else:
		if _occluded_mat != null:
			_occluded_mat.set_shader_parameter("alpha_scale", 0.0)
		_set_occluded_next_pass(false)



func set_body_language_context(edge_teeter: bool, sound_active: bool, sound_pos: Vector3) -> void:
	if is_spectral:
		_edge_teeter_watch = false
		_sound_ear_active = false
		return
	_edge_teeter_watch = edge_teeter
	_sound_ear_active = sound_active
	_sound_ear_pos = sound_pos


func trigger_startle_recoil(source_pos: Vector3) -> void:
	if is_spectral or _startle_timer > 0.02:
		return
	if is_napping:
		wake_from_nap(false)
	var lp := to_local(source_pos)
	_startle_recoil_z = -1.0 if lp.z >= -0.05 else 0.75
	_startle_timer = 0.18
	_bristle_tail_timer = 1.05
	_jump_ear_timer = maxf(_jump_ear_timer, 0.24)
	trigger_squash(0.16)


func set_echo_look_target(active: bool, target_pos: Vector3) -> void:
	_echo_look_active = active
	_echo_look_target = target_pos


func trigger_echo_play_bat(target_pos: Vector3) -> void:
	if not is_spectral:
		return
	var diff := Vector2(target_pos.x - position.x, target_pos.z - position.z)
	if diff.length_squared() > 0.004:
		rotation.y = atan2(diff.x, diff.y)
	_meow_turn_target = target_pos + Vector3(0.0, 0.14, 0.0)
	_meow_turn_timer = 0.65
	_meow_glow_timer = 0.85
	_jump_ear_timer = 0.25
	_echo_play_dip_timer = 0.34
	rotation.x = 0.0
	rotation.z = 0.0


func set_echo_shared_nap(_active: bool) -> void:
	# L'eco spettrale resta sempre in piedi in idle pulita (mai curl_rest/sdraiata sul fianco)
	_echo_shared_nap = false


func get_ground_support_y() -> float:
	return _ground_support_y


func reset_wet_steps() -> void:
	_wet_steps_remaining = 0
	_stain_steps_total = 0
	_stain_kind = ""


func get_stain_kind() -> String:
	return _stain_kind if _wet_steps_remaining > 0 else ""


func apply_paw_stain(kind: String, col: Color, steps: int = 8) -> void:
	if is_spectral:
		return
	_wet_steps_remaining = maxi(1, steps)
	_stain_steps_total = _wet_steps_remaining
	_stain_color = col
	_stain_kind = kind


func set_mirror_curiosity(active: bool, target_pos: Vector3 = Vector3.ZERO, tilt_rad: float = 0.28) -> void:
	if is_spectral:
		_mirror_curious = false
		_mirror_tilt_rad = 0.0
		return
	_mirror_curious = active
	_mirror_look_pos = target_pos
	_mirror_tilt_rad = tilt_rad if active else 0.0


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

	# Ombra di contatto radiale morbida ancorata sempre alla superficie sotto il gatto (nessun cerchio/anello in salto)
	_shadow_plane = MeshKit.contact_shadow(self, Vector2(0.96, 1.24), Vector3(0.0, 0.022, 0.0), _shadow_base_alpha)

	# Luce di contorno dinamica ultra-discreta SOLO nel 2056 (specular 0.0, range 1.15, energy 0.075) senza schiarire il dorso di Nyx
	_local_light = OmniLight3D.new()
	_local_light.position = Vector3(0.0, 0.56, -0.14)
	_local_light.light_color = Color(0.68, 0.80, 0.96)
	_local_light.light_energy = 0.0
	_local_light.light_specular = 0.0
	_local_light.omni_range = 1.15
	_local_light.omni_attenuation = 1.35
	_local_light.shadow_enabled = false
	_local_light.visible = false
	add_child(_local_light)

	# 4-5 minuscole particelle eteree attorno alla sagoma dell'eco (nessun pallino bianco sul pelo)
	_echo_particles = CPUParticles3D.new()
	_echo_particles.position = Vector3(0.0, 0.34, 0.0)
	_echo_particles.amount = 5
	_echo_particles.lifetime = 2.6
	_echo_particles.speed_scale = 0.40
	_echo_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_echo_particles.emission_sphere_radius = 0.42
	_echo_particles.direction = Vector3(0.0, 0.85, 0.0)
	_echo_particles.spread = 32.0
	_echo_particles.gravity = Vector3(0.0, 0.018, 0.0)
	_echo_particles.initial_velocity_min = 0.016
	_echo_particles.initial_velocity_max = 0.042
	_echo_particles.scale_amount_min = 0.55
	_echo_particles.scale_amount_max = 0.90
	var echo_ramp := Gradient.new()
	echo_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	echo_ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.70),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	_echo_particles.color_ramp = echo_ramp
	var echo_mesh := QuadMesh.new()
	echo_mesh.size = Vector2(0.018, 0.018)
	_echo_particles.mesh = echo_mesh
	var echo_mat := StandardMaterial3D.new()
	echo_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	echo_mat.albedo_color = Color(1.0, 0.80, 0.44, 0.26) if id == "sol" else Color(0.74, 0.88, 1.0, 0.26)
	echo_mat.vertex_color_use_as_albedo = true
	echo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	echo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	echo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	echo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_echo_particles.material_override = echo_mat
	_echo_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_echo_particles.emitting = false
	_visual_root.add_child(_echo_particles)

	# Shader etereo dedicato per il gatto-eco (centro diafano trasparente ~0.12-0.14, bagliore solo sul bordo Fresnel)
	var sh := load("res://shaders/echo_cat.gdshader") as Shader
	if sh == null:
		sh = load("res://shaders/spectral_ghost.gdshader") as Shader
	_ghost_material = ShaderMaterial.new()
	_ghost_material.shader = sh
	if cat_id == "sol":
		_ghost_material.set_shader_parameter("echo_color", Color(0.56, 0.40, 0.22, 1.0))
		_ghost_material.set_shader_parameter("rim_color", Color(0.98, 0.78, 0.44, 1.0))
		_ghost_material.set_shader_parameter("center_alpha", 0.12)
		_ghost_material.set_shader_parameter("rim_alpha", 0.44)
		_ghost_material.set_shader_parameter("visibility_scale", 0.74)
	else:
		_ghost_material.set_shader_parameter("echo_color", Color(0.52, 0.64, 0.92, 1.0))
		_ghost_material.set_shader_parameter("rim_color", Color(0.82, 0.90, 0.99, 1.0))
		_ghost_material.set_shader_parameter("center_alpha", 0.14)
		_ghost_material.set_shader_parameter("rim_alpha", 0.46)
		_ghost_material.set_shader_parameter("visibility_scale", 0.76)

	_load_cat_mesh()

	# Supporto chiave trasportata in bocca (proporzionato alla scala diorama +27%)
	_mouth_key_holder = Node3D.new()
	_mouth_key_holder.position = Vector3(0.0, 0.46, 0.51)
	_visual_root.add_child(_mouth_key_holder)
	_brass_key_mesh = MeshKit.build_key("brass", 1.38)
	_brass_key_mesh.visible = false
	_iron_key_mesh = MeshKit.build_key("iron", 1.38)
	_iron_key_mesh.visible = false
	_carried_vinyl_mesh = Node3D.new()
	_carried_vinyl_mesh.visible = false
	_carried_vinyl_mesh.position = Vector3(0.0, -0.02, 0.08)
	_carried_vinyl_mesh.rotation = Vector3(0.24, 0.0, 0.14)
	var vinyl_disc_mat := MeshKit.mat(Color(0.07, 0.07, 0.09), 0.78, 0.08)
	vinyl_disc_mat.metallic_specular = 0.16
	var vinyl_lbl_mat := MeshKit.mat(Color(0.68, 0.20, 0.18), 0.86, 0.0)
	vinyl_lbl_mat.metallic_specular = 0.10
	MeshKit.cyl(_carried_vinyl_mesh, 0.135, 0.135, 0.012, Vector3.ZERO, vinyl_disc_mat, Vector3.ZERO, 18, false)
	MeshKit.cyl(_carried_vinyl_mesh, 0.044, 0.044, 0.015, Vector3.ZERO, vinyl_lbl_mat, Vector3.ZERO, 14, false)
	_mouth_key_holder.add_child(_brass_key_mesh)
	_mouth_key_holder.add_child(_iron_key_mesh)
	_mouth_key_holder.add_child(_carried_vinyl_mesh)


func _load_cat_mesh() -> void:
	var loaded_ok := false
	_uses_new_rig = false
	var rig_path: String = "res://assets/models/%s.glb" % cat_id
	if ResourceLoader.exists(rig_path):
		var packed_new := load(rig_path) as PackedScene
		if packed_new != null:
			var inst_new := packed_new.instantiate()
			# sol.glb/nyx.glb: scala metrica reale (1u=1m, fronte -Z, base Y=0) -> wrapper PI verso +Z e CAT_SCALE_MULT
			_model_pivot = Node3D.new()
			_model_pivot.name = "ModelPivot"
			_model_pivot.rotation.y = PI
			_model_pivot.scale = Vector3(CAT_SCALE_MULT, CAT_SCALE_MULT, CAT_SCALE_MULT)
			_model_pivot.position = Vector3.ZERO
			_visual_root.add_child(_model_pivot)
			_model_pivot.add_child(inst_new)
			_collect_meshes(inst_new)
			_anim_player = _find_anim_player(inst_new)
			_skeleton = _find_skeleton(inst_new)
			if _skeleton != null:
				_hips_bone_idx = _find_bone_fuzzy(_skeleton, ["Pelvis", "Hips", "Root"])
				_head_bone_idx = _find_bone_fuzzy(_skeleton, ["Head", "head"])
				_neck_bone_idx = _find_bone_fuzzy(_skeleton, ["Neck", "neck"])
				_spine_bone_idx = _find_bone_fuzzy(_skeleton, ["Spine1", "Spine"])
				_chest_bone_idx = _find_bone_fuzzy(_skeleton, ["Spine2", "Chest"])
				_tail_bone_idx = _find_bone_fuzzy(_skeleton, ["Tail1", "Tail"])
				_ear_l_bone_idx = _find_bone_fuzzy(_skeleton, ["Ear_L", "ear_l"])
				_ear_r_bone_idx = _find_bone_fuzzy(_skeleton, ["Ear_R", "ear_r"])
				if _head_bone_idx >= 0:
					_head_rest_pose = _skeleton.get_bone_rest(_head_bone_idx)
					_has_head_rest = true
			_uses_new_rig = _solid_meshes.size() > 0
			if _uses_new_rig:
				_setup_animation_tree(inst_new)
				loaded_ok = true

	if not loaded_ok and ResourceLoader.exists("res://assets/models/cat.glb"):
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
				_hips_bone_idx = _find_bone_fuzzy(_skeleton, ["Hips", "hips", "Pelvis", "Root"])
				_head_bone_idx = _find_bone_fuzzy(_skeleton, ["Head", "head"])
				_neck_bone_idx = _find_bone_fuzzy(_skeleton, ["Neck", "neck"])
				_spine_bone_idx = _find_bone_fuzzy(_skeleton, ["Spine", "spine"])
				_chest_bone_idx = _find_bone_fuzzy(_skeleton, ["Chest", "chest", "Torso", "torso"])
				_tail_bone_idx = _find_bone_fuzzy(_skeleton, ["Tail", "tail", "Tail1", "tail_01"])
				if _hips_bone_idx >= 0:
					_hips_rest_pose = _skeleton.get_bone_rest(_hips_bone_idx)
					_has_hips_rest = true
				if _head_bone_idx >= 0:
					_head_rest_pose = _skeleton.get_bone_rest(_head_bone_idx)
					_has_head_rest = true
				if _neck_bone_idx >= 0:
					_neck_rest_pose = _skeleton.get_bone_rest(_neck_bone_idx)
					_has_neck_rest = true
				if _spine_bone_idx >= 0:
					_spine_rest_pose = _skeleton.get_bone_rest(_spine_bone_idx)
					_has_spine_rest = true
				if _chest_bone_idx >= 0:
					_chest_rest_pose = _skeleton.get_bone_rest(_chest_bone_idx)
					_has_chest_rest = true
				if _tail_bone_idx >= 0:
					_tail_rest_pose = _skeleton.get_bone_rest(_tail_bone_idx)
					_has_tail_rest = true
				_tail_bone_indices.clear()
				_tail_bone_rests.clear()
				_ear_bone_indices.clear()
				_ear_bone_rests.clear()
				_leg_bone_targets.clear()
				for bi in range(_skeleton.get_bone_count()):
					var bname := _skeleton.get_bone_name(bi).to_lower()
					if bname.contains("tail"):
						_tail_bone_indices.append(bi)
						_tail_bone_rests.append(_skeleton.get_bone_rest(bi).basis.orthonormalized().get_rotation_quaternion())
					elif bname.contains("ear"):
						_ear_bone_indices.append(bi)
						_ear_bone_rests.append(_skeleton.get_bone_rest(bi).basis.orthonormalized().get_rotation_quaternion())
				var leg_specs: Array[Dictionary] = [
					{"name": "LeftFrontUpLeg", "euler": Vector3(1.15, 0.0, 0.08)},
					{"name": "LeftFrontElbow", "euler": Vector3(-2.05, 0.0, -0.06)},
					{"name": "LeftFrontLeg", "euler": Vector3(-0.35, -0.14, 0.0)},
					{"name": "LeftFrontFoot", "euler": Vector3(1.15, 0.0, 0.0)},
					{"name": "RightFrontUpLeg", "euler": Vector3(1.15, 0.0, -0.08)},
					{"name": "RightFrontElbow", "euler": Vector3(-2.05, 0.0, 0.06)},
					{"name": "RightFrontLeg", "euler": Vector3(-0.35, 0.14, 0.0)},
					{"name": "RightFrontFoot", "euler": Vector3(1.15, 0.0, 0.0)},
					{"name": "LeftHindUpLeg", "euler": Vector3(-1.25, 0.0, -0.10)},
					{"name": "LeftHindLeg", "euler": Vector3(2.10, 0.0, 0.05)},
					{"name": "LeftHindHock", "euler": Vector3(-1.55, 0.0, 0.0)},
					{"name": "LeftHindFoot", "euler": Vector3(0.70, 0.0, 0.0)},
					{"name": "RightHindUpLeg", "euler": Vector3(-1.25, 0.0, 0.10)},
					{"name": "RightHindLeg", "euler": Vector3(2.10, 0.0, -0.05)},
					{"name": "RightHindHock", "euler": Vector3(-1.55, 0.0, 0.0)},
					{"name": "RightHindFoot", "euler": Vector3(0.70, 0.0, 0.0)},
				]
				for ls in leg_specs:
					var l_name: String = String(ls["name"])
					var l_idx: int = _skeleton.find_bone(l_name)
					if l_idx >= 0:
						_leg_bone_targets.append({
							"idx": l_idx,
							"rest_q": _skeleton.get_bone_rest(l_idx).basis.orthonormalized().get_rotation_quaternion(),
							"nap_euler": ls["euler"] as Vector3,
						})
			_setup_animations()
			loaded_ok = _solid_meshes.size() > 0

	if not loaded_ok:
		_build_procedural_cat_fallback()

	# Preserva i materiali/texture originali di sol.glb/nyx.glb (slot 0: mantello UV, slot 1: occhi) o cat.glb legacy.
	var sol_sh: Shader = load("res://shaders/sol_coat.gdshader") as Shader if cat_id == "sol" else null
	var nyx_sh: Shader = load("res://shaders/nyx_coat.gdshader") as Shader if cat_id != "sol" else null
	var front_s: float = -1.0 if _uses_new_rig else 1.0

	_solid_surface_mats.clear()
	for mi in _solid_meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_override = null
		var surf_mats: Array = []
		var scount := mini(mi.mesh.get_surface_count(), mi.get_surface_override_material_count()) if mi.mesh != null else 0
		if scount == 0 and mi.mesh != null:
			scount = mi.mesh.get_surface_count()
		for si in range(scount):
			var orig := mi.mesh.surface_get_material(si)
			if orig == null:
				orig = mi.get_active_material(si)
			var orig_name: String = orig.resource_name.to_lower() if orig != null else ""
			# Slot occhi dedicato per i nuovi sol.glb/nyx.glb (preserva texture iride+pupilla+catchlight!)
			if _uses_new_rig and (si == 1 or orig_name.contains("eye")):
				var eye_m := StandardMaterial3D.new()
				if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
					var eye_tex: Texture2D = (orig as StandardMaterial3D).albedo_texture
					eye_m.albedo_texture = eye_tex
					eye_m.albedo_color = Color.WHITE
					eye_m.emission_enabled = true
					eye_m.emission_texture = eye_tex
					eye_m.emission = Color(0.96, 0.88, 0.72) if cat_id == "sol" else Color(0.74, 0.90, 0.96)
					eye_m.emission_energy_multiplier = 0.22 if cat_id == "sol" else 0.42
				else:
					var ecol: Color = Color(0.88, 0.62, 0.20) if cat_id == "sol" else Color(0.74, 0.90, 0.96)
					eye_m.albedo_color = ecol
					eye_m.emission_enabled = true
					eye_m.emission = ecol
					eye_m.emission_energy_multiplier = 0.22 if cat_id == "sol" else 0.42
				eye_m.set_meta(&"glossy_category", "cat_eyes")
				eye_m.roughness = 0.18 if cat_id == "sol" else 0.10
				eye_m.metallic = 0.04
				eye_m.metallic_specular = 0.64
				eye_m.clearcoat_enabled = true
				eye_m.clearcoat = 1.0
				eye_m.clearcoat_roughness = 0.05
				if si < mi.get_surface_override_material_count():
					mi.set_surface_override_material(si, eye_m)
				surf_mats.append(eye_m)
				continue
			if cat_id == "sol":
				var sm_out: Material
				if sol_sh != null:
					var sol_mat := ShaderMaterial.new()
					sol_mat.shader = sol_sh
					sol_mat.set_shader_parameter("front_sign", front_s)
					var use_new_tint := Color(0.93, 0.88, 0.80, 1.0) if _uses_new_rig else (Color(0.82, 0.88, 0.84, 1.0) if loaded_ok else Color(0.92, 0.84, 0.72, 1.0))
					sol_mat.set_shader_parameter("coat_tint", use_new_tint)
					sol_mat.set_shader_parameter("rim_color", Color(0.96, 0.86, 0.64, 1.0))
					sol_mat.set_shader_parameter("eye_glow_color", Color(0.96, 0.82, 0.38, 1.0))
					sol_mat.set_shader_parameter("rim_strength", 0.24 if _uses_new_rig else 0.22)
					sol_mat.set_shader_parameter("rim_power", 2.8)
					sol_mat.set_shader_parameter("fur_tex", ProcTextures.cat_coat_sol())
					sol_mat.set_shader_parameter("detail_normal_tex", ProcTextures.cat_fur_detail_normal())
					sol_mat.set_shader_parameter("has_detail_normal", true)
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
					sm.roughness = 0.86
					sm.metallic = 0.0
					sm_out = sm
				if si < mi.get_surface_override_material_count():
					mi.set_surface_override_material(si, sm_out)
				elif si == 0:
					mi.material_override = sm_out
				surf_mats.append(sm_out)
			else:
				var nm: Material
				if nyx_sh != null:
					var solid_nyx_mat := ShaderMaterial.new()
					solid_nyx_mat.shader = nyx_sh
					solid_nyx_mat.set_shader_parameter("front_sign", front_s)
					solid_nyx_mat.set_shader_parameter("spirit_deep", Color(0.106, 0.133, 0.188, 1.0))
					solid_nyx_mat.set_shader_parameter("spirit_mid", Color(0.173, 0.220, 0.306, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_color", Color(0.54, 0.72, 0.92, 1.0))
					solid_nyx_mat.set_shader_parameter("eye_glow_color", Color(0.76, 0.92, 0.98, 1.0))
					solid_nyx_mat.set_shader_parameter("rim_power", 2.4)
					solid_nyx_mat.set_shader_parameter("rim_strength", 0.24)
					solid_nyx_mat.set_shader_parameter("fur_tex", ProcTextures.cat_coat_nyx())
					solid_nyx_mat.set_shader_parameter("detail_normal_tex", ProcTextures.cat_fur_detail_normal())
					solid_nyx_mat.set_shader_parameter("has_detail_normal", true)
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
				if si < mi.get_surface_override_material_count():
					mi.set_surface_override_material(si, nm)
				elif si == 0:
					mi.material_override = nm
				surf_mats.append(nm)
		_solid_surface_mats.append(surf_mats)

	# Accessorio distintivo scolpito: Sol ha il collare di cuoio/ottone con medaglietta dorata
	_build_signature_accessories(loaded_ok)


func _setup_animation_tree(inst_root: Node) -> void:
	if _anim_player == null:
		return
	var loop_names: Array[String] = ["idle", "walk", "run", "fall", "curl_rest", "pounce_charge", "scratch"]
	for raw_name in _anim_player.get_animation_list():
		var anim_res := _anim_player.get_animation(raw_name)
		if anim_res != null:
			var low := String(raw_name).to_lower()
			anim_res.loop_mode = Animation.LOOP_LINEAR if loop_names.has(low) else Animation.LOOP_NONE

	var bt := AnimationNodeBlendTree.new()
	var sm := AnimationNodeStateMachine.new()

	var state_map: Array[Dictionary] = [
		{"state": &"idle",          "clip": &"idle"},
		{"state": &"walk",          "clip": &"walk"},
		{"state": &"run",           "clip": &"run"},
		{"state": &"jump_up",       "clip": &"jump_up"},
		{"state": &"fall",          "clip": &"fall"},
		{"state": &"land",          "clip": &"land"},
		{"state": &"rest",          "clip": &"curl_rest"},
		{"state": &"pounce_charge", "clip": &"pounce_charge"},
		{"state": &"pounce",        "clip": &"pounce"},
		{"state": &"scratch",       "clip": &"scratch"},
		{"state": &"meow",          "clip": &"meow"},
	]
	for entry in state_map:
		var st_name: StringName = entry["state"] as StringName
		var clip_name: StringName = entry["clip"] as StringName
		if not _anim_player.has_animation(clip_name):
			clip_name = &"idle"
		var anim_node := AnimationNodeAnimation.new()
		anim_node.animation = clip_name
		sm.add_node(st_name, anim_node)

	# Transizione iniziale Start -> idle
	var start_tr := AnimationNodeStateMachineTransition.new()
	start_tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition(&"Start", &"idle", start_tr)

	# Hub bidirezionale su idle (garantisce un percorso valido da qualunque stato) + crossfade diretti 0.12-0.22s
	var hub_pairs: Array[Dictionary] = [
		{"s": &"walk",          "xf": 0.16},
		{"s": &"run",           "xf": 0.14},
		{"s": &"jump_up",       "xf": 0.12},
		{"s": &"fall",          "xf": 0.16},
		{"s": &"land",          "xf": 0.14},
		{"s": &"rest",          "xf": 0.22},
		{"s": &"pounce_charge", "xf": 0.14},
		{"s": &"pounce",        "xf": 0.12},
		{"s": &"scratch",       "xf": 0.14},
		{"s": &"meow",          "xf": 0.14},
	]
	for hp in hub_pairs:
		var sn: StringName = hp["s"] as StringName
		var xf: float = float(hp["xf"])
		var t_to := AnimationNodeStateMachineTransition.new()
		t_to.xfade_time = xf
		sm.add_transition(&"idle", sn, t_to)
		var t_back := AnimationNodeStateMachineTransition.new()
		t_back.xfade_time = xf
		sm.add_transition(sn, &"idle", t_back)

	# Crossfade diretti ad alta frequenza (reattivita immediata senza passare da idle)
	var direct_pairs: Array[Array] = [
		[&"walk", &"run", 0.14], [&"run", &"walk", 0.14],
		[&"walk", &"jump_up", 0.12], [&"run", &"jump_up", 0.12],
		[&"jump_up", &"fall", 0.18], [&"fall", &"land", 0.12],
		[&"land", &"walk", 0.14], [&"land", &"run", 0.14],
		[&"walk", &"rest", 0.22], [&"rest", &"walk", 0.16],
		[&"walk", &"pounce_charge", 0.14], [&"run", &"pounce_charge", 0.14],
		[&"pounce_charge", &"pounce", 0.12], [&"pounce", &"fall", 0.14], [&"pounce", &"land", 0.12],
		[&"walk", &"scratch", 0.14], [&"walk", &"meow", 0.14],
	]
	for dp in direct_pairs:
		var tr := AnimationNodeStateMachineTransition.new()
		tr.xfade_time = float(dp[2])
		sm.add_transition(dp[0] as StringName, dp[1] as StringName, tr)

	var speed_node := AnimationNodeTimeScale.new()
	bt.add_node(&"sm", sm)
	bt.add_node(&"speed", speed_node)
	bt.connect_node(&"speed", 0, &"sm")
	bt.connect_node(&"output", 0, &"speed")

	_anim_tree = AnimationTree.new()
	_anim_tree.name = "CatAnimTree"
	_anim_tree.tree_root = bt
	_anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	inst_root.add_child(_anim_tree)
	_anim_tree.anim_player = _anim_tree.get_path_to(_anim_player)
	_anim_tree.active = true
	_anim_sm = _anim_tree.get("parameters/sm/playback") as AnimationNodeStateMachinePlayback
	if _anim_sm != null:
		_anim_sm.start(&"idle")
		_cur_sm_state = &"idle"
	_anim_tree.set("parameters/speed/scale", 1.0)
	_anim_tree.advance(0.0 if cat_id == "sol" else 0.45)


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
	if _uses_new_rig and _skeleton != null and _neck_bone_idx >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = _skeleton.get_bone_name(_neck_bone_idx)
		_skeleton.add_child(ba)
		collar_anchor.position = Vector3(0.0, 0.022, 0.0)
		collar_anchor.rotation = Vector3(-0.18, 0.0, 0.0)
		collar_anchor.scale = Vector3(0.86, 0.86, 0.86)
		ba.add_child(collar_anchor)
	else:
		collar_anchor.position = Vector3(0.0, 0.388, 0.235)
		collar_anchor.rotation = Vector3(0.42, 0.0, 0.0)
		collar_anchor.scale = Vector3(CAT_SCALE_MULT, CAT_SCALE_MULT, CAT_SCALE_MULT)
		_visual_root.add_child(collar_anchor)

	var leather_m := MeshKit.mat(Color(0.44, 0.16, 0.10), 0.88, 0.0)
	leather_m.metallic_specular = 0.12
	var brass_m := MeshKit.mat(Color(0.86, 0.68, 0.26), 0.32, 0.84, null, Color(0.76, 0.56, 0.18), 0.16)
	brass_m.set_meta(&"glossy_category", "metal")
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
	var eye_mat := MeshKit.mat(eye_col, 0.08, 0.04, null, eye_col, 0.38)
	eye_mat.set_meta(&"glossy_category", "cat_eyes")
	eye_mat.metallic_specular = 0.68
	eye_mat.clearcoat_enabled = true
	eye_mat.clearcoat = 1.0
	eye_mat.clearcoat_roughness = 0.04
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

	# Zampe scolpite con pivot all'anca/spalla per raccolta pulita in accoccolamento
	_fb_leg_pivots.clear()
	for lx in [-0.076, 0.076]:
		for lz in [-0.185, 0.165]:
			var lpiv := Node3D.new()
			lpiv.position = Vector3(float(lx), 0.21, float(lz))
			fb_root.add_child(lpiv)
			_solid_meshes.append(MeshKit.cyl(lpiv, 0.036, 0.026, 0.115, Vector3(0.0, -0.045, 0.0), coat, Vector3.ZERO, 10))
			_solid_meshes.append(MeshKit.cyl(lpiv, 0.024, 0.020, 0.115, Vector3(0.0, -0.142, 0.012 if lz > 0.0 else -0.012), coat, Vector3.ZERO, 10))
			_solid_meshes.append(MeshKit.sphere(lpiv, 0.026, Vector3(0.0, -0.192, 0.024), coat, Vector3(0.95, 0.62, 1.25), false))
			_fb_leg_pivots.append({"pivot": lpiv, "is_front": lz > 0.0, "side": -1.0 if lx < 0.0 else 1.0})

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
		var collar := MeshKit.mat(Color(0.46, 0.17, 0.10), 0.88, 0.0)
		collar.metallic_specular = 0.12
		var brass := MeshKit.mat(Color(0.86, 0.68, 0.26), 0.32, 0.84)
		brass.set_meta(&"glossy_category", "metal")
		_accessory_meshes.append(MeshKit.cyl(fb_root, 0.078, 0.080, 0.026, Vector3(0.0, 0.33, 0.16), collar, Vector3(0.48, 0.0, 0.0), 14, false))
		_accessory_meshes.append(MeshKit.cyl(fb_root, 0.020, 0.020, 0.008, Vector3(0.0, 0.295, 0.235), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false))


func set_shadow_alpha(alpha: float) -> void:
	_shadow_base_alpha = clampf(alpha, 0.0, 0.74)
	_refresh_contact_shadow()


func update_era_shadow(blend: float) -> void:
	_shadow_era_blend = clampf(blend, 0.0, 1.0)
	_refresh_contact_shadow()
	_refresh_contour_light()
	for surf_mats in _solid_surface_mats:
		for m in surf_mats:
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				if sm.shader != null:
					var sp: String = sm.shader.resource_path
					if sp.ends_with("sol_coat.gdshader") or sp.ends_with("nyx_coat.gdshader"):
						sm.set_shader_parameter("era_blend", _shadow_era_blend)


func set_room_key_light_dir(dir: Vector3) -> void:
	var n_dir: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3(-0.56, 0.56, -0.61)
	for surf_mats in _solid_surface_mats:
		for m in surf_mats:
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				if sm.shader != null:
					var sp: String = sm.shader.resource_path
					if sp.ends_with("sol_coat.gdshader") or sp.ends_with("nyx_coat.gdshader"):
						sm.set_shader_parameter("key_light_dir", n_dir)


func _refresh_contour_light() -> void:
	if _local_light == null:
		return
	var night_k: float = smoothstep(0.25, 0.85, _shadow_era_blend)
	if is_spectral and cat_id == "sol":
		var show_sol_warm: bool = visible and night_k > 0.05
		_local_light.visible = show_sol_warm
		_local_light.light_color = Color(0.96, 0.72, 0.36)
		_local_light.omni_range = 1.8
		_local_light.omni_attenuation = 2.0
		_local_light.light_energy = 0.24 * night_k if show_sol_warm else 0.0
		_local_light.light_specular = 0.0
		return
	var show_contour: bool = (not is_spectral) and night_k > 0.01
	_local_light.visible = show_contour
	_local_light.light_color = Color(0.68, 0.80, 0.96)
	_local_light.omni_range = 1.15
	_local_light.omni_attenuation = 1.35
	_local_light.light_energy = 0.075 * night_k if show_contour else 0.0
	_local_light.light_specular = 0.0


func _refresh_contact_shadow() -> void:
	if _shadow_plane == null:
		return
	# Il gatto-eco non proietta mai ombra/disco/alone sul pavimento
	_shadow_plane.visible = not is_spectral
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
		var col := Color(0.051, 0.067, 0.094).lerp(Color(0.032, 0.044, 0.072), _shadow_era_blend)
		shadow_mat.albedo_color = Color(col.r, col.g, col.b, _shadow_base_alpha * height_fade)


func set_spectral(spectral: bool) -> void:
	if is_spectral == spectral:
		return
	is_spectral = spectral
	if spectral:
		# Ripristina subito l'assetto dritto sulle zampe (evita eco sdraiati/inclinati se il cambio epoca avviene in salto, riposo o zampata)
		velocity = Vector3.ZERO
		horizontal_speed = 0.0
		grounded = true
		is_scratching = false
		is_napping = false
		napping_on_comfort = false
		nap_comfort_active = false
		_nap_comfort_timer = 0.0
		_nap_warmth_spawned = false
		_nap_blend = 0.0
		_pounce_charging = false
		_pounce_charge = 0.0
		_pounce_blend = 0.0
		_pounce_air_timer = 0.0
		_free_scratch_timer = 0.0
		_rub_timer = 0.0
		_forced_sit = false
		_sit_blend = 0.0
		_mantle_active = false
		_playful_scratch_timer = 0.0
		_paw_swipe_timer = 0.0
		_cozy_stretch_timer = 0.0
		_echo_shared_nap = false
		_echo_nap_blend = 0.0
		_echo_play_dip_timer = 0.0
		_edge_teeter_watch = false
		_sound_ear_active = false
		_startle_timer = 0.0
		_bristle_tail_timer = 0.0
		_squash_val = 0.0
		_squash_vel = 0.0
		_bank_roll = 0.0
		_land_anim_timer = 0.0
		_meow_call_timer = 0.0
		_meow_glow_timer = 0.0
		_curious_active = false
		_head_yaw_cur = 0.0
		_head_pitch_cur = 0.0
		_sintonia_head_roll = 0.0
		_mirror_head_roll = 0.0
		_jump_elastic_t = 0.0
		_jump_elastic_kind = 0
		_in_cat_box = false
		_box_blend = 0.0
		_was_grounded_anim = true
		_idle_timer = 0.0
		_nap_turn_t = 0.0
		rotation.x = 0.0
		rotation.z = 0.0
		for seg in _tail_segments:
			if seg != null:
				seg.scale = Vector3.ONE
		if _visual_root != null:
			_visual_root.rotation = Vector3.ZERO
			_visual_root.position = Vector3.ZERO
	if spectral:
		if is_climbing:
			stop_climbing(false)
		if _visual_root != null:
			_visual_root.scale = Vector3.ONE
		if _model_pivot != null:
			_model_pivot.position = Vector3.ZERO
			_model_pivot.rotation = Vector3(0.0, PI, 0.0)
			_model_pivot.scale = Vector3(CAT_SCALE_MULT, CAT_SCALE_MULT, CAT_SCALE_MULT)
		if _skeleton != null:
			_skeleton.reset_bone_poses()
		if _anim_tree != null and _anim_sm != null:
			_anim_tree.active = true
			_anim_sm.start(&"idle", true)
			_cur_sm_state = &"idle"
			_anim_tree.set("parameters/speed/scale", 0.85)
			_anim_tree.advance(0.05)
		elif _anim_player != null:
			_anim_player.active = true
			if _anim_idle != &"":
				_anim_player.play(_anim_idle, 0.0)
				_current_anim = _anim_idle
	else:
		_echo_shared_nap = false
		_echo_nap_blend = 0.0
		_echo_play_dip_timer = 0.0
	if _echo_particles != null:
		_echo_particles.emitting = spectral
	_refresh_contour_light()
	for i in range(_solid_meshes.size()):
		var mi := _solid_meshes[i]
		if spectral:
			mi.material_override = _ghost_material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = null
			if i < _solid_surface_mats.size():
				var surf_mats: Array = _solid_surface_mats[i]
				var ov_count := mi.get_surface_override_material_count()
				for si in range(mini(surf_mats.size(), ov_count)):
					mi.set_surface_override_material(si, surf_mats[si] as Material)
				if ov_count == 0 and not surf_mats.is_empty():
					mi.material_override = surf_mats[0] as Material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for acc in _accessory_meshes:
		if acc != null:
			acc.visible = not spectral
	if spectral:
		_occluded_target = 0.0
		_occluded_alpha = 0.0
		_set_occluded_next_pass(false)
	_sintonia_active = false
	_sintonia_blend = 0.0
	if _shadow_plane != null:
		_shadow_plane.visible = not spectral


func set_carried_key(kind: String) -> void:
	_brass_key_mesh.visible = (kind in ["brass", "chimney_keys", "studio_chest_key", "studio_exit_key", "clock_winding_key", "radiator_valve", "brass_winding_key", "niche_brass_key", "ladder_crank", "brass_medallion", "coat_pin", "globe_gear", "golden_needle"])
	_iron_key_mesh.visible = (kind == "iron")
	if _carried_vinyl_mesh != null:
		_carried_vinyl_mesh.visible = (kind == "parlor_vinyl")


func trigger_squash(amount: float = 0.22) -> void:
	_squash_vel -= amount * 8.0


func trigger_playful_scratch(duration: float = 0.55) -> void:
	_playful_scratch_timer = maxf(_playful_scratch_timer, duration)
	trigger_squash(0.14)


func trigger_free_scratch(duration: float = 1.2, target_pos: Vector3 = Vector3.ZERO, has_target: bool = false, is_wood: bool = false) -> void:
	if is_spectral:
		return
	if is_napping:
		wake_from_nap(false)
	_pounce_charging = false
	_rub_timer = 0.0
	_idle_timer = 0.0
	_free_scratch_timer = duration
	_free_scratch_fx_cd = 0.04
	_free_scratch_is_wood = is_wood
	if has_target:
		var dx := target_pos.x - position.x
		var dz := target_pos.z - position.z
		if dx * dx + dz * dz > 0.0025:
			_paw_aim_yaw = atan2(dx, dz)
			_paw_aim_timer = 0.25
	trigger_squash(0.14)
	AudioEngine.play_scratch()


func cancel_postures_smooth() -> void:
	if is_napping:
		wake_from_nap(false)
	if _free_scratch_timer > 0.0:
		_free_scratch_timer = 0.0
	if _pounce_charging:
		_pounce_charging = false
		_pounce_charge = 0.0


func set_pounce_charge(active: bool, charge_01: float, target_pos: Vector3 = Vector3.ZERO, has_target: bool = false) -> void:
	if is_spectral:
		_pounce_charging = false
		_pounce_charge = 0.0
		return
	if active and is_napping:
		wake_from_nap(false)
	_pounce_charging = active
	_pounce_charge = clampf(charge_01, 0.0, 1.0)
	_pounce_target_active = active and has_target
	_pounce_target_pos = target_pos
	if active:
		_idle_timer = 0.0
		if has_target:
			var dx := target_pos.x - position.x
			var dz := target_pos.z - position.z
			if dx * dx + dz * dz > 0.0025:
				_paw_aim_yaw = atan2(dx, dz)
				_paw_aim_timer = 0.14


func trigger_pounce_release(charge_01: float, target_pos: Vector3 = Vector3.ZERO, has_target: bool = false) -> float:
	_pounce_charging = false
	_pounce_charge = 0.0
	_pounce_target_active = false
	if is_spectral:
		return 1.0
	var c := clampf(charge_01, 0.15, 1.0)
	var fwd := Vector2(sin(rotation.y), cos(rotation.y))
	if has_target:
		var dx := target_pos.x - position.x
		var dz := target_pos.z - position.z
		var d2 := dx * dx + dz * dz
		if d2 > 0.004:
			var inv_d := 1.0 / sqrt(d2)
			fwd = Vector2(dx * inv_d, dz * inv_d)
			_paw_aim_yaw = atan2(fwd.x, fwd.y)
			_paw_aim_timer = 0.28
			rotation.y = _paw_aim_yaw
	if grounded:
		velocity.y = lerpf(2.95, 3.65, c)
		grounded = false
		_coyote_timer = 0.0
		_jump_cut_applied = true
	var launch_spd := lerpf(5.05, 6.85, c)
	velocity.x = fwd.x * launch_spd
	velocity.z = fwd.y * launch_spd
	_paw_lunge_vel = fwd * lerpf(1.4, 2.3, c)
	_pounce_air_timer = 0.36
	_paw_swipe_timer = _paw_total_duration
	_jump_ear_timer = 0.32
	_idle_timer = 0.0
	trigger_squash(-0.24)
	_spawn_landing_dust(position, 4)
	AudioEngine.play_jump_takeoff("parquet", cat_id == "sol")
	return lerpf(1.38, 2.05, c)


func trigger_affection_rub(side: float, target_pos: Vector3) -> void:
	if is_spectral or is_napping or _pounce_charging or _free_scratch_timer > 0.0:
		return
	_rub_timer = 0.72
	_rub_side = 1.0 if side >= 0.0 else -1.0
	_rub_target_pos = target_pos
	_meow_call_timer = 0.38


func _spawn_scratch_particles(is_wood: bool) -> void:
	var p := CPUParticles3D.new()
	var fwd := Vector3(sin(rotation.y) * 0.34, 0.14, cos(rotation.y) * 0.34)
	p.position = fwd
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 4
	p.lifetime = 0.42
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.06
	p.direction = Vector3(0.0, 0.75, 0.0)
	p.spread = 58.0
	p.gravity = Vector3(0.0, -4.5, 0.0)
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 1.05
	var bm := BoxMesh.new()
	bm.size = Vector3(0.018, 0.008, 0.042) if not is_wood else Vector3(0.022, 0.014, 0.032)
	p.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.46, 0.28) if is_wood else Color(0.84, 0.78, 0.66)
	m.roughness = 0.92
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var cleanup := create_tween()
	cleanup.tween_interval(0.55)
	cleanup.tween_callback(p.queue_free)


func _spawn_warmth_puffs() -> void:
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0, 0.28, 0.0)
	p.one_shot = true
	p.explosiveness = 0.42
	p.amount = 3
	p.lifetime = 1.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 28.0
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.initial_velocity_min = 0.14
	p.initial_velocity_max = 0.26
	var qm := QuadMesh.new()
	qm.size = Vector2(0.085, 0.085)
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeshKit.get_radial_shadow_texture()
	m.albedo_color = Color(0.96, 0.78, 0.46, 0.56) if cat_id == "sol" else Color(0.62, 0.84, 0.98, 0.54)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var cleanup := create_tween()
	cleanup.tween_interval(1.65)
	cleanup.tween_callback(p.queue_free)


func trigger_cozy_stretch(duration: float = 0.80) -> void:
	_cozy_stretch_timer = maxf(_cozy_stretch_timer, duration)


func set_box_nestle(active: bool, rim_y: float = 0.24) -> void:
	_in_cat_box = active
	_box_rim_y = rim_y


func trigger_wet_paw_shake(away_dir: Vector3 = Vector3.BACK) -> bool:
	if is_spectral or _wet_paw_cd > 0.0:
		return false
	_wet_paw_cd = 2.6
	_wet_paw_timer = 0.56
	_idle_timer = 0.0
	var d := Vector2(away_dir.x, away_dir.z)
	if d.length_squared() < 0.001:
		d = Vector2(0.0, 1.0)
	else:
		d = d.normalized()
	_paw_lunge_vel = d * 1.45
	if grounded:
		velocity.y = 2.65
		grounded = false
	trigger_squash(-0.14)
	# Piccole gocce d'acqua attorno alla zampa scossa
	var p := CPUParticles3D.new()
	p.position = Vector3(0.0, 0.16, 0.18)
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 6
	p.lifetime = 0.42
	p.direction = Vector3(0.0, 1.0, 0.35)
	p.spread = 58.0
	p.gravity = Vector3(0.0, -7.8, 0.0)
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.7
	var qm := QuadMesh.new()
	qm.size = Vector2(0.035, 0.035)
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeshKit.get_radial_shadow_texture()
	m.albedo_color = Color(0.58, 0.82, 0.96, 0.78)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.65)
	tw.tween_callback(p.queue_free)
	return true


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

	for _pass in range(2):
		for col in solids:
			var max_y := float(col["max_y"])
			if py >= max_y - 0.04:
				continue
			var cx := float(col["x"])
			var cz := float(col["z"])
			var cw := float(col["w"])
			var cd := float(col["d"])
			var res := PuzzleLogic.resolve_circle_rect(px, pz, CAT_RADIUS, cx, cz, cw, cd)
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
					var cand_x := clampf(float(res["x"]), -max_x, max_x)
					var cand_z := clampf(float(res["z"]), -max_z, max_z)
					# Se il clamp contro la parete ha respinto il gatto dentro un mobile a muro, spingi verso l'interno della stanza
					var check_after := PuzzleLogic.resolve_circle_rect(cand_x, cand_z, CAT_RADIUS, cx, cz, cw, cd)
					if bool(check_after["hit"]):
						var pad := CAT_RADIUS + 0.06
						var cands: Array[Vector2] = [
							Vector2(cx + cw * 0.5 + pad, pz),
							Vector2(cx - cw * 0.5 - pad, pz),
							Vector2(px, cz + cd * 0.5 + pad),
							Vector2(px, cz - cd * 0.5 - pad),
						]
						var best_c := Vector2(cand_x, cand_z)
						var best_score := 9999.0
						for c in cands:
							if absf(c.x) <= max_x and absf(c.y) <= max_z:
								var still := PuzzleLogic.resolve_circle_rect(c.x, c.y, CAT_RADIUS, cx, cz, cw, cd)
								if not bool(still["hit"]):
									var sc := c.distance_to(Vector2(px, pz))
									if sc < best_score:
										best_score = sc
										best_c = c
						cand_x = best_c.x
						cand_z = best_c.y
					px = cand_x
					pz = cand_z

	position = Vector3(px, py, pz)
	_ground_support_y = py if grounded else 0.0
	_mantle_active = false
	_refresh_contact_shadow()


func start_climbing(anchor: Vector3, min_y: float, max_y: float, facing_yaw: float) -> void:
	if is_spectral:
		return
	cancel_postures_smooth()
	is_climbing = true
	_climb_surface = null
	_climb_material = "bark"
	_climb_is_slope = false
	_climb_anchor = anchor
	_climb_min_y = min_y
	_climb_max_y = max_y
	_climb_facing_yaw = facing_yaw
	_climb_vel_y = 0.0
	_climb_phase = 0.0
	_climb_step_timer = 0.05
	_climb_mount_grace = 0.15
	_jump_buffer_timer = 0.0
	_mantle_active = false
	_perch_leap_active = false
	velocity = Vector3.ZERO
	grounded = false
	position.y = clampf(maxf(position.y, min_y + 0.18), min_y, max_y)
	rotation.y = facing_yaw
	trigger_squash(-0.14)
	AudioEngine.play_climb_step("bark", cat_id == "sol")


func start_climb_surface(surf: ClimbableSurface, from_top: bool = false) -> void:
	if is_spectral or surf == null or surf.points.size() < 2:
		return
	cancel_postures_smooth()
	is_climbing = true
	_climb_surface = surf
	_climb_total_len = maxf(0.2, surf.total_length())
	_climb_material = surf.material_kind
	_climb_is_slope = surf.is_slope
	_climb_min_y = surf.points[0].y
	_climb_max_y = surf.points[surf.points.size() - 1].y
	_climb_facing_yaw = surf.facing_yaw
	_climb_vel_y = 0.0
	_climb_phase = 0.0
	_climb_step_timer = 0.04
	_climb_mount_grace = 0.15
	_jump_buffer_timer = 0.0
	_mantle_active = false
	_perch_leap_active = false
	var step_in: float = minf(_climb_total_len * 0.14, 0.28)
	_climb_dist = (_climb_total_len - step_in) if from_top else step_in
	var samp: Dictionary = surf.sample_at_dist(_climb_dist)
	var p0: Vector3 = samp.get("pos", position) as Vector3
	_climb_anchor = p0
	position = p0
	if surf.is_slope:
		var tan_v: Vector3 = samp.get("tangent", Vector3.FORWARD) as Vector3
		var horiz_v := Vector2(tan_v.x, tan_v.z)
		if horiz_v.length_squared() > 0.002:
			_climb_facing_yaw = atan2(-tan_v.x, -tan_v.z) if from_top else atan2(tan_v.x, tan_v.z)
	rotation.y = _climb_facing_yaw
	velocity = Vector3.ZERO
	grounded = false
	trigger_squash(-0.14)
	AudioEngine.play_climb_step(_climb_material, cat_id == "sol")


func is_perch_leaping() -> bool:
	return _perch_leap_active


func start_perch_leap(target_pos: Vector3, arc_height: float = 0.65, duration: float = 0.42) -> void:
	if is_spectral:
		return
	cancel_postures_smooth()
	if is_climbing:
		stop_climbing(false)
	_jump_buffer_timer = 0.0
	_perch_leap_active = true
	_perch_start = position
	_perch_end = target_pos
	_perch_arc_h = maxf(0.28, arc_height)
	_perch_dur = clampf(duration, 0.24, 0.72)
	_perch_t = 0.0
	_mantle_active = false
	var dx: float = target_pos.x - position.x
	var dz: float = target_pos.z - position.z
	if dx * dx + dz * dz > 0.004:
		rotation.y = atan2(dx, dz)
	grounded = false
	_ground_support_y = target_pos.y
	_jump_ear_timer = 0.28
	trigger_squash(-0.20)
	_spawn_landing_dust(position, 3)
	AudioEngine.play_jump_takeoff("wood_furniture", cat_id == "sol")


func stop_climbing(hop_off: bool = false, explicit_exit_pos: Vector3 = Vector3.ZERO, use_explicit_exit: bool = false) -> void:
	if not is_climbing:
		return
	var prev_surf: ClimbableSurface = _climb_surface
	is_climbing = false
	_climb_surface = null
	_climb_is_slope = false
	_climb_vel_y = 0.0
	if _visual_root != null:
		_visual_root.rotation.x = 0.0
		_visual_root.position.z = 0.0
	if use_explicit_exit:
		position = explicit_exit_pos
		velocity = Vector3.ZERO
		grounded = true
		_ground_support_y = explicit_exit_pos.y
		trigger_squash(0.16)
		_spawn_landing_dust(position, 3)
		AudioEngine.play_pawstep("wood_furniture", true, cat_id == "sol", 0.85)
		_refresh_contact_shadow()
		return
	if hop_off:
		var back_yaw: float = _climb_facing_yaw + PI
		velocity = Vector3(sin(back_yaw) * 1.85, 2.35, cos(back_yaw) * 1.85)
		grounded = false
		_coyote_timer = 0.0
		_jump_cut_applied = true
		trigger_squash(-0.16)
	else:
		if prev_surf != null and prev_surf.has_bottom_exit:
			position = prev_surf.exit_bottom_pos
		else:
			var back_yaw: float = _climb_facing_yaw + PI
			position = Vector3(_climb_anchor.x + sin(back_yaw) * 0.36, _climb_min_y, _climb_anchor.z + cos(back_yaw) * 0.36)
		velocity = Vector3.ZERO
		grounded = true
		_ground_support_y = position.y
		trigger_squash(0.14)
	_refresh_contact_shadow()


func step_climbing(
	dt: float,
	vertical_input: float,
	jump_pressed: bool,
	curiosity_target: Vector3 = Vector3.ZERO,
	has_curiosity: bool = false
) -> Dictionary:
	_curious_active = has_curiosity
	_curious_target = curiosity_target
	_idle_timer = 0.0
	grounded = false
	_ground_support_y = _climb_min_y
	_climb_mount_grace = maxf(0.0, _climb_mount_grace - dt)

	if _climb_surface != null:
		var is_fut: bool = cat_id == "nyx"
		if not _climb_surface.is_active(is_fut):
			stop_climbing(false)
			_update_visual_motion(dt)
			_update_landing_dust(dt)
			return {"dismounted": true, "hop_off": false, "just_landed": true}

		if jump_pressed and _climb_mount_grace <= 0.0:
			stop_climbing(true)
			_update_visual_motion(dt)
			_update_landing_dust(dt)
			return {"dismounted": true, "hop_off": true, "just_landed": false}

		var surf_speed: float = _climb_surface.climb_speed
		var target_v: float = clampf(vertical_input, -1.0, 1.0) * surf_speed
		_climb_vel_y = lerpf(_climb_vel_y, target_v, clampf(14.0 * dt, 0.0, 1.0))
		_climb_dist = clampf(_climb_dist + _climb_vel_y * dt, 0.0, _climb_total_len)
		var samp: Dictionary = _climb_surface.sample_at_dist(_climb_dist)
		var target_p: Vector3 = samp.get("pos", position) as Vector3
		var tan_v: Vector3 = samp.get("tangent", Vector3.UP) as Vector3
		if not _climb_is_slope and _climb_material == "bark":
			target_p.x += sin(target_p.y * 1.35) * 0.06
		_climb_anchor = target_p
		position = position.lerp(target_p, clampf(18.0 * dt, 0.0, 1.0))
		var desired_yaw: float = _climb_facing_yaw
		if _climb_is_slope and Vector2(tan_v.x, tan_v.z).length_squared() > 0.002:
			desired_yaw = atan2(-tan_v.x, -tan_v.z) if _climb_vel_y < -0.15 else atan2(tan_v.x, tan_v.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(14.0 * dt, 0.0, 1.0))
		velocity = tan_v * _climb_vel_y
		horizontal_speed = absf(_climb_vel_y)

		if absf(_climb_vel_y) > 0.22:
			_climb_phase += dt * absf(_climb_vel_y) * 4.4
			_climb_step_timer -= dt
			if _climb_step_timer <= 0.0:
				_climb_step_timer = 0.24
				AudioEngine.play_climb_step(_climb_material, cat_id == "sol")

		if vertical_input > 0.25 and _climb_dist >= _climb_total_len - 0.05 and _climb_surface.has_top_exit:
			stop_climbing(false, _climb_surface.exit_top_pos, true)
			_update_visual_motion(dt)
			_update_landing_dust(dt)
			return {"dismounted": true, "hop_off": false, "just_landed": true, "exited_top": true}

		if vertical_input < -0.25 and _climb_dist <= 0.05:
			if _climb_surface.has_bottom_exit:
				stop_climbing(false, _climb_surface.exit_bottom_pos, true)
			else:
				stop_climbing(false)
			_update_visual_motion(dt)
			_update_landing_dust(dt)
			return {"dismounted": true, "hop_off": false, "just_landed": true}

		_update_visual_motion(dt)
		_update_landing_dust(dt)
		return {
			"dismounted": false,
			"hop_off": false,
			"just_landed": false,
			"at_top": _climb_dist >= _climb_total_len - 0.22,
		}

	if jump_pressed and _climb_mount_grace <= 0.0:
		stop_climbing(true)
		_update_visual_motion(dt)
		_update_landing_dust(dt)
		return {"dismounted": true, "hop_off": true, "just_landed": false}

	var climb_speed: float = 2.45
	var target_vy: float = clampf(vertical_input, -1.0, 1.0) * climb_speed
	_climb_vel_y = lerpf(_climb_vel_y, target_vy, clampf(14.0 * dt, 0.0, 1.0))
	position.y = clampf(position.y + _climb_vel_y * dt, _climb_min_y, _climb_max_y)
	var trunk_sway_x: float = sin(position.y * 1.35) * 0.08
	position.x = lerpf(position.x, _climb_anchor.x + trunk_sway_x, clampf(14.0 * dt, 0.0, 1.0))
	position.z = lerpf(position.z, _climb_anchor.z, clampf(14.0 * dt, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _climb_facing_yaw, clampf(14.0 * dt, 0.0, 1.0))
	velocity = Vector3(0.0, _climb_vel_y, 0.0)
	horizontal_speed = absf(_climb_vel_y)

	if absf(_climb_vel_y) > 0.22:
		_climb_phase += dt * absf(_climb_vel_y) * 4.4
		_climb_step_timer -= dt
		if _climb_step_timer <= 0.0:
			_climb_step_timer = 0.24
			AudioEngine.play_climb_step("bark", cat_id == "sol")

	if vertical_input < -0.25 and position.y <= _climb_min_y + 0.06:
		stop_climbing(false)
		_update_visual_motion(dt)
		_update_landing_dust(dt)
		return {"dismounted": true, "hop_off": false, "just_landed": true}

	_update_visual_motion(dt)
	_update_landing_dust(dt)
	return {
		"dismounted": false,
		"hop_off": false,
		"just_landed": false,
		"at_top": position.y >= _climb_max_y - 0.16,
	}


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
	var land_impact_vy: float = 0.0
	_curious_active = has_curiosity
	_curious_target = curiosity_target
	if _reversal_dust_cd > 0.0:
		_reversal_dust_cd = maxf(0.0, _reversal_dust_cd - dt)

	# Salto parabolico affidabile tra HighPerch in quota
	if _perch_leap_active:
		_perch_t += dt
		var u_p: float = clampf(_perch_t / maxf(0.08, _perch_dur), 0.0, 1.0)
		var pos_xz: Vector3 = _perch_start.lerp(_perch_end, u_p)
		var arc_p: float = 4.0 * u_p * (1.0 - u_p) * _perch_arc_h
		position = Vector3(pos_xz.x, pos_xz.y + arc_p, pos_xz.z)
		var inv_d: float = 1.0 / maxf(0.08, _perch_dur)
		velocity = Vector3(
			(_perch_end.x - _perch_start.x) * inv_d,
			(1.0 - 2.0 * u_p) * 4.0 * _perch_arc_h * inv_d,
			(_perch_end.z - _perch_start.z) * inv_d
		)
		horizontal_speed = Vector2(velocity.x, velocity.z).length()
		grounded = false
		_ground_support_y = _perch_end.y
		if u_p >= 1.0:
			_perch_leap_active = false
			position = _perch_end
			velocity = Vector3.ZERO
			horizontal_speed = 0.0
			grounded = true
			just_landed = true
			land_impact_vy = 2.8
			_land_ear_timer = 0.24
			trigger_squash(0.22)
			_spawn_landing_dust(position, 4)
		_update_visual_motion(dt)
		_update_landing_dust(dt)
		_refresh_contact_shadow()
		return {"just_landed": just_landed, "impact_vy": land_impact_vy}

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
		return {"just_landed": just_landed, "impact_vy": land_impact_vy}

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
		_jump_elastic_kind = 1
		_jump_elastic_dur = 0.14
		_jump_elastic_t = _jump_elastic_dur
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
				return {"just_landed": false, "impact_vy": 0.0}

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
			land_impact_vy = absf(velocity.y)
			_land_ear_timer = 0.26
			trigger_squash(0.28)
			if land_impact_vy > 4.2:
				_jump_elastic_kind = 2
				_jump_elastic_dur = 0.09
				_jump_elastic_t = _jump_elastic_dur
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

	# Zampe sporche/umide (acqua, inchiostro, te', farina, cenere) per Sol e Nyx su pavimenti, tappeti e tavoli
	var in_stain_source: bool = false
	if grounded and not is_spectral and room.ambient_interactables != null:
		var stain_hit: Dictionary = room.ambient_interactables.sample_stain_at(position, cat_id == "nyx")
		if bool(stain_hit.get("found", false)):
			in_stain_source = true
			_wet_steps_remaining = int(stain_hit.get("steps", 6))
			_stain_steps_total = _wet_steps_remaining
			_stain_color = stain_hit.get("color", Color(0.76, 0.88, 0.98, 0.76)) as Color
			_stain_kind = String(stain_hit.get("kind", "water"))

	# Passi foley legati alla superficie + impronte feline colorate in dissolvenza (6-8 passi)
	if grounded and horizontal_speed > 0.32 and not is_spectral:
		_step_timer -= dt * (1.45 if sprinting else 1.0)
		if _step_timer <= 0.0:
			_step_timer = 0.28
			var surf := room.detect_surface(position, cat_id, state)
			AudioEngine.play_pawstep(surf, false, cat_id == "sol")
			if not in_stain_source and _wet_steps_remaining > 0 and room.ambient_interactables != null:
				var fade_t: float = float(_wet_steps_remaining) / maxf(1.0, float(_stain_steps_total))
				var alpha_scale: float = lerpf(0.28, 1.0, fade_t)
				_wet_steps_remaining -= 1
				room.ambient_interactables.spawn_wet_pawprint(position, rotation.y, _wet_step_side, _stain_color, alpha_scale, _stain_kind == "water")
				if cat_id == "sol" and _stain_kind == "ink":
					var frec: Dictionary = room.ambient_interactables.add_fossil_ink_print(position, rotation.y, _wet_step_side, false)
					if not frec.is_empty():
						GameState.add_fossil_ink_print(GameState.get_room_id(), frec)
				_wet_step_side = not _wet_step_side

	_update_visual_motion(dt)
	_update_landing_dust(dt)
	return {"just_landed": just_landed, "impact_vy": land_impact_vy}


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


func start_nap(spot_pos: Vector3 = Vector3.ZERO, on_comfort: bool = false, has_spot_pos: bool = false) -> void:
	if is_napping or is_spectral or not grounded:
		return
	is_napping = true
	napping_on_comfort = on_comfort
	nap_comfort_active = false
	_nap_comfort_timer = 0.0
	_nap_warmth_spawned = false
	_pounce_charging = false
	_free_scratch_timer = 0.0
	_rub_timer = 0.0
	velocity = Vector3.ZERO
	horizontal_speed = 0.0
	is_scratching = false
	_idle_timer = 5.0
	_nap_turn_t = 0.0
	_nap_start_yaw = rotation.y
	# Vero giro da ciambella felina (~210° in 0.55s) mentre abbassa baricentro
	_nap_target_yaw = rotation.y + deg_to_rad(210.0)
	if has_spot_pos:
		var dx := clampf(spot_pos.x - position.x, -0.22, 0.22)
		var dz := clampf(spot_pos.z - position.z, -0.22, 0.22)
		position.x += dx
		position.z += dz
	set_purring(false)


func wake_from_nap(play_stretch: bool = false) -> void:
	if not is_napping:
		return
	is_napping = false
	napping_on_comfort = false
	nap_comfort_active = false
	_nap_comfort_timer = 0.0
	_nap_warmth_spawned = false
	_idle_timer = 0.0
	_nap_turn_t = 0.0
	set_purring(false)
	if play_stretch and not is_spectral:
		trigger_cozy_stretch(0.46)


func update_idle_visual(dt: float, other_cat_pos: Vector3 = Vector3.INF) -> void:
	# Garantisce che l'eco spettrale resti sempre dritto sulle zampe (solo yaw Y) e mai capovolto/inclinato
	rotation.x = 0.0
	rotation.z = 0.0
	if is_spectral:
		_echo_shared_nap = false
		if _visual_root != null:
			_visual_root.rotation = Vector3.ZERO
			_visual_root.position = Vector3.ZERO
			_visual_root.scale = Vector3.ONE
		if _model_pivot != null:
			_model_pivot.rotation.x = 0.0
			_model_pivot.rotation.z = 0.0
			_model_pivot.position = Vector3.ZERO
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
	if _sintonia_active and _sintonia_partner_pos.is_finite():
		var s_dx: float = _sintonia_partner_pos.x - position.x
		var s_dz: float = _sintonia_partner_pos.z - position.z
		if s_dx * s_dx + s_dz * s_dz > 0.0025:
			var s_yaw: float = atan2(s_dx, s_dz)
			rotation.y = lerp_angle(rotation.y, s_yaw, clampf(dt * 3.4, 0.0, 1.0))
	_update_visual_motion(dt)


func _update_visual_motion(dt: float) -> void:
	_breath_time += dt
	_breath_phase += dt * 2.1
	if _meow_call_timer > 0.0:
		_meow_call_timer = maxf(0.0, _meow_call_timer - dt)
	if _meow_glow_timer > 0.0:
		_meow_glow_timer = maxf(0.0, _meow_glow_timer - dt)
	if _pounce_air_timer > 0.0:
		_pounce_air_timer = maxf(0.0, _pounce_air_timer - dt)
	if _rub_timer > 0.0:
		_rub_timer = maxf(0.0, _rub_timer - dt)
	if _wet_paw_cd > 0.0:
		_wet_paw_cd = maxf(0.0, _wet_paw_cd - dt)
	if _wet_paw_timer > 0.0:
		_wet_paw_timer = maxf(0.0, _wet_paw_timer - dt)
	if _echo_play_dip_timer > 0.0:
		_echo_play_dip_timer = maxf(0.0, _echo_play_dip_timer - dt)
	if _startle_timer > 0.0:
		_startle_timer = maxf(0.0, _startle_timer - dt)
	if _bristle_tail_timer > 0.0:
		_bristle_tail_timer = maxf(0.0, _bristle_tail_timer - dt)
	var want_echo_nap: float = 1.0 if (is_spectral and _echo_shared_nap) else 0.0
	_echo_nap_blend = lerpf(_echo_nap_blend, want_echo_nap, clampf(4.2 * dt, 0.0, 1.0))
	var want_box: float = 1.0 if (_in_cat_box and not is_spectral and horizontal_speed < 0.25) else 0.0
	_box_blend = lerpf(_box_blend, want_box, clampf(6.5 * dt, 0.0, 1.0))
	if is_spectral and _ghost_material != null:
		var breath_vis := 0.70 + 0.05 * sin(_breath_phase * 0.65)
		var echo_boost := sin(clampf(_meow_glow_timer / 0.95, 0.0, 1.0) * PI) * 0.10 + _echo_nap_blend * 0.06
		_ghost_material.set_shader_parameter("visibility_scale", clampf(breath_vis + echo_boost, 0.0, 0.86))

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
	if _jump_elastic_t > 0.0:
		_jump_elastic_t = maxf(0.0, _jump_elastic_t - dt)
		if _jump_elastic_t <= 0.0:
			_jump_elastic_kind = 0

	# Transizione ciambella felina: ingresso fluido, risveglio rapido e morbido (~0.12s)
	var want_nap := 1.0 if (is_napping and not is_spectral) else 0.0
	var nap_rate := 4.4 if want_nap > _nap_blend else 20.0
	_nap_blend = lerpf(_nap_blend, want_nap, clampf(nap_rate * dt, 0.0, 1.0))
	if is_napping and not is_spectral:
		if _nap_turn_t < 0.55:
			_nap_turn_t = minf(0.55, _nap_turn_t + dt)
			var turn_u := smoothstep(0.0, 0.55, _nap_turn_t)
			rotation.y = lerp_angle(_nap_start_yaw, _nap_target_yaw, turn_u)
		if napping_on_comfort:
			_nap_comfort_timer += dt
			if _nap_comfort_timer >= 0.8 and not nap_comfort_active:
				nap_comfort_active = true
				set_purring(true)
				if not _nap_warmth_spawned:
					_nap_warmth_spawned = true
					_spawn_warmth_puffs()
	else:
		_nap_comfort_timer = 0.0
		nap_comfort_active = false

	# Agguato (crouch + butt-wiggle)
	var want_pounce := _pounce_charge if (_pounce_charging and not is_spectral) else 0.0
	_pounce_blend = lerpf(_pounce_blend, want_pounce, clampf(16.0 * dt, 0.0, 1.0))
	if _pounce_charging and not is_spectral:
		_wiggle_phase += dt * 28.0

	var is_calm_idle := (_idle_timer >= 2.2 and grounded and not _curious_active and _paw_swipe_timer <= 0.0 and not is_scratching and _free_scratch_timer <= 0.0 and not _pounce_charging and horizontal_speed < 0.08)
	var want_sit := 1.0 if ((_forced_sit or is_calm_idle) and not is_napping) else 0.0
	var sit_rate := 2.6 if want_sit > _sit_blend else 14.0
	_sit_blend = lerpf(_sit_blend, want_sit, clampf(sit_rate * dt, 0.0, 1.0))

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
						_ear_twitch_timer = 0.01
						_idle_behavior_dur = 0.95
					1:
						_idle_behavior_dur = 1.65
					2:
						_idle_behavior_dur = 1.85
					_:
						_cozy_stretch_timer = 0.78
						_idle_behavior_dur = 1.05
	else:
		_idle_behavior_id = -1
		_idle_behavior_dur = 0.0
		if horizontal_speed >= 0.08 or _paw_swipe_timer > 0.0 or not grounded:
			_idle_behavior_timer = randf_range(3.5, 6.0)

	# Respiro visibile lento da riposo (0.35 Hz sinusoidale +-3.5% sulla schiena); dorso sempre orizzontale a filo pavimento
	var donut_breath := sin(_breath_time * TAU * 0.35)
	var purr_tuck := 0.016 if purring else 0.0
	var box_sink := -clampf(_box_rim_y * 0.28, 0.06, 0.14) * _box_blend * (1.0 - _nap_blend * 0.5)
	var nap_bob_y: float = (donut_breath * 0.004) if _skeleton != null else (-0.145 + donut_breath * 0.004)
	var bob_y: float = (-0.042 - purr_tuck) * _sit_blend * (1.0 - _nap_blend) + nap_bob_y * _nap_blend + box_sink
	var pitch: float = (0.085 + (0.03 if purring else 0.0)) * _sit_blend * (1.0 - _nap_blend) - 0.12 * _box_blend
	var roll_z: float = 0.03 * _nap_blend + (sin(_breath_time * 36.0) * 0.14 if _wet_paw_timer > 0.0 else 0.0)
	var lunge_z: float = 0.0
	var stretch_z: float = (1.0 - (0.06 + (0.04 if purring else 0.0)) * _sit_blend * (1.0 - _nap_blend)) * (1.0 - 0.08 * _nap_blend) * (1.0 - 0.12 * _box_blend)
	var breath_sy: float = 1.0 + sin(_breath_phase) * (0.010 if purring else 0.016) * (1.0 - _nap_blend) + donut_breath * 0.035 * _nap_blend - (0.07 + (0.03 if purring else 0.0)) * _sit_blend * (1.0 - _nap_blend) - 0.10 * _box_blend

	if _playful_scratch_timer > 0.0:
		_playful_scratch_timer = maxf(0.0, _playful_scratch_timer - dt)
	if _free_scratch_timer > 0.0:
		_free_scratch_timer = maxf(0.0, _free_scratch_timer - dt)
		_free_scratch_fx_cd -= dt
		if _free_scratch_fx_cd <= 0.0:
			_free_scratch_fx_cd = 0.26
			_spawn_scratch_particles(_free_scratch_is_wood)
	if _cozy_stretch_timer > 0.0:
		_cozy_stretch_timer = maxf(0.0, _cozy_stretch_timer - dt)
	if _paw_swipe_timer > 0.0:
		_paw_swipe_timer = maxf(0.0, _paw_swipe_timer - dt)

	var active_scratch := is_scratching or _playful_scratch_timer > 0.0 or _free_scratch_timer > 0.0
	var gait_undulate := 0.0
	var rub_w := sin(clampf(_rub_timer / 0.72, 0.0, 1.0) * PI) if (_rub_timer > 0.0 and not is_spectral) else 0.0
	var wiggle_val := 0.0

	if _pounce_blend > 0.02:
		wiggle_val = sin(_wiggle_phase) * _pounce_blend
		bob_y -= 0.085 * _pounce_blend
		pitch = -0.18 * _pounce_blend
		stretch_z = 1.0 + 0.14 * _pounce_blend
		breath_sy = 1.0 - 0.22 * _pounce_blend
		roll_z = wiggle_val * 0.095
		lunge_z = -0.06 * _pounce_blend
	elif active_scratch:
		_gait_phase += dt * 24.0
		pitch = -0.26 + sin(_gait_phase) * 0.14
		roll_z = sin(_gait_phase * 0.5) * 0.09
		stretch_z = 1.18
		bob_y = -0.032 + absf(sin(_gait_phase)) * 0.018
		lunge_z = 0.055 + sin(_gait_phase) * 0.045
	elif _cozy_stretch_timer > 0.0:
		var st_phase := sin(clampf(_cozy_stretch_timer / 0.80, 0.0, 1.0) * PI)
		pitch = 0.22 * st_phase
		stretch_z = 1.0 + 0.18 * st_phase
		breath_sy = 1.0 - 0.10 * st_phase
	elif _paw_swipe_timer > 0.0:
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
		stretch_z = 1.0 + clampf(absf(velocity.y) * 0.018, 0.0, 0.09) + (0.14 if _pounce_air_timer > 0.0 else 0.0)
	elif horizontal_speed > 0.22:
		_gait_phase += dt * (7.2 + horizontal_speed * 1.9)
		gait_undulate = clampf((horizontal_speed - 0.22) / 3.4, 0.0, 1.0)
		bob_y = absf(sin(_gait_phase)) * (0.013 if _anim_player != null else 0.034)
		pitch = sin(_gait_phase * 2.0 - 0.45) * 0.032 * gait_undulate
		roll_z = sin(_gait_phase) * 0.026 * gait_undulate + _rub_side * 0.16 * rub_w
		breath_sy = 1.0

	if rub_w > 0.01 and horizontal_speed <= 0.22:
		roll_z += _rub_side * 0.16 * rub_w

	if not is_spectral and _startle_timer > 0.0:
		var startle_u := sin((_startle_timer / 0.18) * PI)
		lunge_z += startle_u * 0.11 * _startle_recoil_z
		pitch += startle_u * 0.14

	if is_spectral:
		pitch = 0.0
		roll_z = 0.0
		bob_y = 0.0
		lunge_z = 0.0
		rotation.x = 0.0
		rotation.z = 0.0
		_visual_root.position.y = 0.0
		_visual_root.position.z = 0.0
		_visual_root.rotation.x = 0.0
		_visual_root.rotation.z = 0.0
	else:
		_visual_root.position.y = lerpf(_visual_root.position.y, bob_y, clampf(14.0 * dt, 0.0, 1.0))
		_visual_root.position.z = lerpf(_visual_root.position.z, lunge_z, clampf(22.0 * dt, 0.0, 1.0))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, pitch, clampf(14.0 * dt, 0.0, 1.0))

	# Calcolo target sguardo testa (agguato -> pisolino a ciambella -> strusciata -> miagolio -> curiosita -> idle)
	var target_head_yaw := 0.0
	var target_head_pitch := 0.0
	if _pounce_blend > 0.05 and not is_spectral:
		if _pounce_target_active:
			var local_p := to_local(_pounce_target_pos)
			target_head_yaw = clampf(atan2(local_p.x, maxf(0.12, local_p.z)), -0.58, 0.58)
			target_head_pitch = clampf(atan2(local_p.y - 0.22, maxf(0.4, Vector2(local_p.x, local_p.z).length())), -0.18, 0.28)
		else:
			target_head_pitch = 0.14 * _pounce_blend
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(20.0 * dt, 0.0, 1.0))
	elif _nap_blend > 0.20 and not is_spectral:
		# Testa curvata lateralmente (~38 deg) appoggiata morbidamente verso le zampe anteriori
		target_head_yaw = 0.66 * _nap_blend
		target_head_pitch = (0.24 + donut_breath * 0.025) * _nap_blend
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(10.0 * dt, 0.0, 1.0))
	elif rub_w > 0.02 and not is_spectral:
		target_head_yaw = -_rub_side * 0.34 * rub_w
		target_head_pitch = 0.10 * rub_w
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(12.0 * dt, 0.0, 1.0))
	elif _meow_turn_timer > 0.0:
		_meow_turn_timer = maxf(0.0, _meow_turn_timer - dt)
		var local_m := to_local(_meow_turn_target)
		target_head_yaw = clampf(atan2(local_m.x, maxf(0.1, local_m.z)), -0.72, 0.72)
		target_head_pitch = sin(_breath_phase * 8.0) * 0.03
		if not is_spectral:
			_visual_root.rotation.z = sin(_breath_phase * 11.0) * 0.018
	elif _mirror_curious and not is_spectral:
		var local_mr := to_local(_mirror_look_pos)
		target_head_yaw = clampf(atan2(local_mr.x, maxf(0.12, local_mr.z)), -0.68, 0.68)
		target_head_pitch = clampf(atan2(local_mr.y - 0.34, maxf(0.35, Vector2(local_mr.x, local_mr.z).length())), -0.22, 0.26)
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(8.5 * dt, 0.0, 1.0))
	elif _curious_active:
		var local_c := to_local(_curious_target)
		target_head_yaw = clampf(atan2(local_c.x, maxf(0.12, local_c.z)), -0.61, 0.61)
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
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, roll_z, clampf(10.5 * dt, 0.0, 1.0))

	# Reattivita testa e orecchie su salto, atterraggio, miao espressivo, gioco eco e agguato
	var jump_perk := sin(clampf(_jump_ear_timer / 0.28, 0.0, 1.0) * PI)
	var land_dip := sin(clampf(_land_ear_timer / 0.26, 0.0, 1.0) * PI)
	var meow_lift := sin(clampf(_meow_call_timer / 0.54, 0.0, 1.0) * PI)
	var play_dip := sin(clampf(_echo_play_dip_timer / 0.34, 0.0, 1.0) * PI)
	target_head_pitch += jump_perk * 0.12 - land_dip * 0.15 + meow_lift * 0.24 - play_dip * 0.22 - _echo_nap_blend * 0.34

	var want_sintonia: float = 1.0 if _sintonia_active else 0.0
	_sintonia_blend = lerpf(_sintonia_blend, want_sintonia, clampf(4.8 * dt, 0.0, 1.0))
	if _sintonia_blend > 0.02 and _sintonia_partner_pos.is_finite():
		var local_sin := to_local(_sintonia_partner_pos + Vector3(0.0, 0.28, 0.0))
		var sin_yaw: float = clampf(atan2(local_sin.x, maxf(0.12, local_sin.z)), -0.64, 0.64)
		var sin_pitch: float = clampf(atan2(local_sin.y - 0.32, maxf(0.32, Vector2(local_sin.x, local_sin.z).length())), -0.18, 0.24)
		target_head_yaw = lerpf(target_head_yaw, sin_yaw, _sintonia_blend)
		target_head_pitch = lerpf(target_head_pitch, sin_pitch, _sintonia_blend)
		if not is_spectral and not is_napping and horizontal_speed < 0.14:
			var s_dx_a: float = _sintonia_partner_pos.x - position.x
			var s_dz_a: float = _sintonia_partner_pos.z - position.z
			if s_dx_a * s_dx_a + s_dz_a * s_dz_a > 0.0025:
				rotation.y = lerp_angle(rotation.y, atan2(s_dx_a, s_dz_a), clampf(dt * 2.8, 0.0, 1.0))

	if _sound_ear_active and not is_spectral and not is_napping and not _echo_shared_nap and _nap_blend < 0.25 and _sound_ear_pos.is_finite():
		var local_snd := to_local(_sound_ear_pos)
		var snd_yaw: float = clampf(atan2(local_snd.x, maxf(0.14, local_snd.z)), -0.62, 0.62)
		var snd_pitch: float = clampf(atan2(local_snd.y - 0.34, maxf(0.35, Vector2(local_snd.x, local_snd.z).length())), -0.18, 0.22)
		target_head_yaw = lerpf(target_head_yaw, snd_yaw, 0.72)
		target_head_pitch = lerpf(target_head_pitch, snd_pitch, 0.55)

	_head_yaw_cur = lerpf(_head_yaw_cur, target_head_yaw, clampf(10.0 * dt, 0.0, 1.0))
	_head_pitch_cur = lerpf(_head_pitch_cur, target_head_pitch, clampf(10.0 * dt, 0.0, 1.0))

	var blink_closed := _blink_timer < 0.11 or _nap_blend > 0.32 or _echo_nap_blend > 0.35
	var ear_sound_yaw := 0.0
	if _sound_ear_active and not is_spectral and _nap_blend < 0.3:
		var local_s := to_local(_sound_ear_pos)
		ear_sound_yaw = clampf(atan2(local_s.x, maxf(0.14, local_s.z)), -0.68, 0.68)
	var ear_react_roll := ear_sound_yaw * 0.09
	if _ear_twitch_timer < 0.14:
		ear_react_roll = sin(_ear_twitch_timer * 38.0) * 0.062
	elif _land_ear_timer > 0.0:
		ear_react_roll = sin(_land_ear_timer * 28.0) * 0.050
	elif _jump_ear_timer > 0.0:
		ear_react_roll = sin(_jump_ear_timer * 24.0) * 0.036
	var target_m_roll: float = _mirror_tilt_rad if (_mirror_curious and not is_spectral and _nap_blend < 0.2) else 0.0
	_mirror_head_roll = lerpf(_mirror_head_roll, target_m_roll, clampf(9.0 * dt, 0.0, 1.0))
	var sintonia_dir: float = 1.0 if cat_id == "sol" else -1.0
	_sintonia_head_roll = lerpf(_sintonia_head_roll, 0.18 * sintonia_dir * _sintonia_blend, clampf(7.5 * dt, 0.0, 1.0))
	ear_react_roll += _mirror_head_roll + _sintonia_head_roll

	if _head_pivot != null:
		_head_pivot.rotation.y = _head_yaw_cur
		_head_pivot.rotation.x = _head_pitch_cur
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, ear_react_roll, clampf(16.0 * dt, 0.0, 1.0))
	for em in _eye_meshes:
		if em != null:
			var eye_target: float = 0.10 if blink_closed else (1.18 if _box_blend > 0.3 else 1.05)
			em.scale.y = lerpf(em.scale.y, eye_target, clampf(26.0 * dt, 0.0, 1.0))

	# Coda procedurale articolata: S morbida, tesa in agguato, avvolta a ciambella, guizzo punta su bordo o arruffata su spavento
	var curl_amt: float = maxf(_nap_blend, _echo_nap_blend)
	var bristle_w: float = clampf(_bristle_tail_timer / 0.28, 0.0, 1.0) if (_bristle_tail_timer > 0.0 and not is_spectral) else 0.0
	var teeter_w: float = 1.0 if (_edge_teeter_watch and not is_spectral and curl_amt < 0.1 and _pounce_blend < 0.1 and bristle_w < 0.1) else 0.0
	if not _tail_segments.is_empty():
		var walk_amp := 0.26 if (_curious_active or _paw_swipe_timer > 0.0) else (0.14 if horizontal_speed < 0.16 else 0.23)
		var amp := lerpf(walk_amp, 0.11, _air_tail_blend) * (1.0 - curl_amt * 0.92) * (1.0 - _pounce_blend * 0.55) * (1.0 - teeter_w * 0.55)
		var base_pitches: PackedFloat32Array = PackedFloat32Array([-0.52, -0.26, -0.18, 0.12])
		for ti in range(_tail_segments.size()):
			var seg := _tail_segments[ti]
			var is_tip := (ti >= _tail_segments.size() - 2)
			var sit_tail_scale := (1.0 if is_tip else 0.36) if _sit_blend > 0.4 else 1.0
			var tip_flick := sin(_tail_phase * 2.1 - float(ti)) * (0.24 if _box_blend > 0.3 else 0.14) * maxf(_sit_blend, _box_blend) * (1.0 - curl_amt) if is_tip else 0.0
			var teeter_whip := sin(_breath_time * 4.4 - float(ti)) * 0.34 * teeter_w if is_tip else 0.0
			var meow_vib := sin(_breath_phase * 22.0 - float(ti)) * 0.16 * meow_lift if is_tip else 0.0
			var wiggle_tail := wiggle_val * 0.28 * (1.0 if ti >= 1 else 0.5)
			var nap_curl := (0.68 if ti >= 1 else 0.52) * curl_amt
			var s_wave := sin(_tail_phase - float(ti) * 0.72) * amp * (1.0 + float(ti) * 0.20) * sit_tail_scale + tip_flick + teeter_whip + meow_vib + nap_curl + wiggle_tail
			seg.rotation.z = s_wave
			var base_pitch: float = base_pitches[mini(ti, 3)]
			var walk_lift := (-0.12 if ti == 0 else 0.09) * gait_undulate
			var sit_wrap := (0.28 if ti == 0 else 0.16) * _sit_blend + (0.22 if ti == 0 else 0.14) * curl_amt
			var pounce_low := (0.28 if ti == 0 else 0.08) * _pounce_blend
			var bristle_raise := (-0.42 if ti == 0 else -0.18) * bristle_w
			var rub_qmark := (-0.34 if ti == 0 else (0.28 if is_tip else -0.08)) * rub_w
			var air_extend := (0.44 if ti == 0 else 0.14) * _air_tail_blend
			seg.rotation.x = lerpf(seg.rotation.x, base_pitch + walk_lift + sit_wrap + pounce_low + bristle_raise + air_extend + rub_qmark - 0.10 * meow_lift - 0.26 * _box_blend * (1.0 if ti == 0 else 0.4), clampf(10.0 * dt, 0.0, 1.0))
			var target_puff: Vector3 = Vector3(1.0 + 0.42 * bristle_w, 1.0, 1.0 + 0.42 * bristle_w)
			seg.scale = seg.scale.lerp(target_puff, clampf(16.0 * dt, 0.0, 1.0))

	if not _fb_leg_pivots.is_empty():
		for lp in _fb_leg_pivots:
			var lpiv := lp["pivot"] as Node3D
			var is_front: bool = bool(lp["is_front"])
			var tuck_rx := (1.35 if is_front else -1.35) * _nap_blend
			lpiv.rotation.x = lerpf(lpiv.rotation.x, tuck_rx, clampf(12.0 * dt, 0.0, 1.0))

	var echo_tuck_sy: float = 1.0 - 0.10 * _echo_nap_blend
	var sy := clampf((1.0 + _squash_val) * breath_sy * echo_tuck_sy, 0.72, 1.24)
	var sxz := (1.0 / sqrt(maxf(0.65, sy))) * (1.0 + 0.05 * _nap_blend + 0.04 * _echo_nap_blend)
	_visual_root.scale = Vector3(sxz, sy, sxz * stretch_z)
	_refresh_contact_shadow()

	# Nuovo rig sol.glb / nyx.glb guidato interamente da AnimationTree (crossfade 0.12-0.22s) + Head look-at additivo
	if _uses_new_rig and _anim_tree != null and _anim_sm != null:
		if not _was_grounded_anim and grounded and not is_spectral:
			_land_anim_timer = 0.26
		_was_grounded_anim = grounded
		if _land_anim_timer > 0.0:
			_land_anim_timer = maxf(0.0, _land_anim_timer - dt)

		var target_state: StringName = &"idle"
		var target_speed: float = 1.0
		if is_spectral:
			target_state = &"idle"
			target_speed = 0.85
			_echo_shared_nap = false
			rotation.x = 0.0
			rotation.z = 0.0
			_visual_root.position = Vector3.ZERO
			_visual_root.rotation = Vector3.ZERO
			_visual_root.scale = Vector3.ONE
			if _model_pivot != null:
				_model_pivot.rotation.x = 0.0
				_model_pivot.rotation.z = 0.0
				_model_pivot.position = Vector3.ZERO
		elif is_climbing:
			if absf(_climb_vel_y) > 0.18:
				target_state = &"walk"
				target_speed = clampf(absf(_climb_vel_y) / 1.55, 0.85, 1.58)
			else:
				target_state = &"idle"
				target_speed = 0.85
		elif is_napping:
			target_state = &"rest"
			target_speed = 1.0
		elif _pounce_charging:
			target_state = &"pounce_charge"
			target_speed = 0.85 + _pounce_charge * 0.70
		elif _pounce_air_timer > 0.0 and not grounded:
			target_state = &"pounce"
			target_speed = 1.0
		elif not grounded:
			target_state = &"jump_up" if velocity.y > 0.35 else &"fall"
			target_speed = 1.0
		elif _land_anim_timer > 0.0:
			target_state = &"land"
			target_speed = 1.15
		elif active_scratch:
			target_state = &"scratch"
			target_speed = 1.15
		elif _meow_call_timer > 0.08:
			target_state = &"meow"
			target_speed = 1.0
		elif horizontal_speed > 3.15:
			target_state = &"run"
			target_speed = clampf(horizontal_speed / 4.2, 0.85, 1.38)
		elif horizontal_speed > 0.20:
			target_state = &"walk"
			target_speed = clampf(horizontal_speed / 2.2, 0.72, 1.48)
		else:
			target_state = &"idle"
			target_speed = 0.90 if _sit_blend > 0.5 else 1.0

		if is_spectral:
			if _cur_sm_state != &"idle" or _anim_sm.get_current_node() != &"idle" or _anim_sm.get_fading_from_node() != &"":
				if _skeleton != null:
					_skeleton.reset_bone_poses()
				_anim_sm.start(&"idle", true)
				_cur_sm_state = &"idle"
		elif target_state != _cur_sm_state:
			_anim_sm.travel(target_state)
			_cur_sm_state = target_state
		_anim_tree.set("parameters/speed/scale", target_speed)
		_anim_tree.advance(dt)

		# Peso dinamico felino sopra il rig sol.glb/nyx.glb (banking ±8° in curva, stretch decollo, micro-squash atterraggio da alto)
		var el_u: float = 0.0
		if _jump_elastic_t > 0.0 and _jump_elastic_dur > 0.001:
			el_u = sin(clampf(_jump_elastic_t / _jump_elastic_dur, 0.0, 1.0) * PI)
		if not is_spectral:
			var yaw_rate: float = 0.0
			if _prev_yaw_valid and dt > 0.0005:
				yaw_rate = wrapf(rotation.y - _prev_yaw, -PI, PI) / dt
			_prev_yaw = rotation.y
			_prev_yaw_valid = true
			var allow_bank: bool = (not is_climbing) and (not is_napping) and (_nap_blend < 0.1) and (_sit_blend < 0.25) and (_box_blend < 0.2) and grounded and horizontal_speed > 2.2
			var target_bank: float = clampf(-yaw_rate * clampf((horizontal_speed - 2.0) * 0.45, 0.0, 1.0) * 0.036, -0.14, 0.14) if allow_bank else 0.0
			_bank_roll = lerpf(_bank_roll, target_bank, clampf(11.0 * dt, 0.0, 1.0))
			if is_climbing:
				var target_climb_rx: float = -0.38 if _climb_is_slope else -1.12
				_visual_root.rotation.x = lerpf(_visual_root.rotation.x, target_climb_rx, clampf(14.0 * dt, 0.0, 1.0))
				_visual_root.rotation.z = sin(_climb_phase) * (0.05 if _climb_is_slope else 0.09)
				_visual_root.position.y = 0.0
				_visual_root.position.z = 0.02 if _climb_is_slope else 0.08
			else:
				_visual_root.rotation.x = 0.0
				_visual_root.rotation.z = 0.0 if (is_napping or _nap_blend >= 0.15) else _bank_roll
				_visual_root.position.y = 0.0
				_visual_root.position.z = 0.0
			var base_sy := clampf(1.0 + _squash_val * 0.55, 0.82, 1.18)
			var base_sxz := 1.0 / sqrt(maxf(0.75, base_sy))
			var el_sx: float = 1.0
			var el_sy: float = 1.0
			var el_sz: float = 1.0
			if not is_napping and _nap_blend < 0.15:
				if _jump_elastic_kind == 1:
					el_sy = lerpf(1.0, 1.06, el_u)
					el_sz = lerpf(1.0, 1.05, el_u)
					el_sx = lerpf(1.0, 0.96, el_u)
				elif _jump_elastic_kind == 2:
					el_sy = lerpf(1.0, 0.90, el_u)
					el_sx = lerpf(1.0, 1.05, el_u)
					el_sz = lerpf(1.0, 1.05, el_u)
			_visual_root.scale = Vector3(base_sxz * el_sx, base_sy * el_sy, base_sxz * el_sz)
		else:
			_prev_yaw = rotation.y
			_prev_yaw_valid = true
			_bank_roll = 0.0
			_visual_root.rotation = Vector3.ZERO
			_visual_root.position = Vector3.ZERO
			_visual_root.scale = Vector3.ONE

		# Lieve Head look-at additivo sopra la posa valutata dall'AnimationTree (disabilitato per eco/riposo)
		if _skeleton != null and _head_bone_idx >= 0 and not is_spectral and not is_napping and not _echo_shared_nap and _nap_blend < 0.25:
			var look_yaw: float = clampf(-_head_yaw_cur * 0.62, -0.48, 0.48)
			var look_pitch: float = clampf(_head_pitch_cur * 0.52, -0.26, 0.26)
			var look_roll: float = clampf(_sintonia_head_roll + _mirror_head_roll * 0.75, -0.28, 0.28)
			var cur_q: Quaternion = _skeleton.get_bone_pose_rotation(_head_bone_idx)
			var add_q: Quaternion = Quaternion.from_euler(Vector3(look_pitch, look_roll, look_yaw))
			_skeleton.set_bone_pose_rotation(_head_bone_idx, (cur_q * add_q).normalized())
		_update_coat_anatomical_anchors()
		return

	# Animazione procedurale legacy su ossa di cat.glb (usata solo se sol.glb/nyx.glb mancano)
	if _skeleton != null:
		if _hips_bone_idx >= 0 and _has_hips_rest:
			var rest_hip_pos := _hips_rest_pose.origin
			var nap_hip_pos := Vector3(0.0, 0.072, -0.040)
			_skeleton.set_bone_pose_position(_hips_bone_idx, rest_hip_pos.lerp(nap_hip_pos, _nap_blend))
			var hip_q := Quaternion.from_euler(Vector3(0.0, 0.08 * _nap_blend, 0.04 * _nap_blend))
			_skeleton.set_bone_pose_rotation(_hips_bone_idx, _hips_rest_pose.basis.orthonormalized().get_rotation_quaternion() * hip_q)
		for lt in _leg_bone_targets:
			var l_idx: int = int(lt["idx"])
			var rest_q: Quaternion = lt["rest_q"] as Quaternion
			var nap_e: Vector3 = lt["nap_euler"] as Vector3
			if _nap_blend > 0.01:
				var leg_q := Quaternion.from_euler(nap_e * _nap_blend)
				_skeleton.set_bone_pose_rotation(l_idx, rest_q * leg_q)
			elif _anim_player != null and not _anim_player.active:
				_skeleton.set_bone_pose_rotation(l_idx, rest_q)
		if _spine_bone_idx >= 0 and _has_spine_rest:
			var spine_pitch := sin(_gait_phase * 2.0) * 0.045 * gait_undulate - land_dip * 0.08 + jump_perk * 0.07 - 0.16 * _pounce_blend + 0.08 * _nap_blend
			var spine_yaw := sin(_gait_phase) * 0.040 * gait_undulate + 0.30 * _nap_blend + wiggle_val * 0.18
			var spine_roll := 0.06 * _nap_blend + _rub_side * 0.18 * rub_w
			var spine_q := Quaternion.from_euler(Vector3(spine_pitch, spine_yaw, spine_roll))
			_skeleton.set_bone_pose_rotation(_spine_bone_idx, _spine_rest_pose.basis.orthonormalized().get_rotation_quaternion() * spine_q)
		if _chest_bone_idx >= 0 and _has_chest_rest:
			var chest_q := Quaternion.from_euler(Vector3(0.10 * _nap_blend, 0.30 * _nap_blend, 0.04 * _nap_blend))
			_skeleton.set_bone_pose_rotation(_chest_bone_idx, _chest_rest_pose.basis.orthonormalized().get_rotation_quaternion() * chest_q)
		if _neck_bone_idx >= 0 and _has_neck_rest:
			var neck_q := Quaternion.from_euler(Vector3((0.16 + donut_breath * 0.015) * _nap_blend, 0.32 * _nap_blend, -0.06 * _nap_blend))
			_skeleton.set_bone_pose_rotation(_neck_bone_idx, _neck_rest_pose.basis.orthonormalized().get_rotation_quaternion() * neck_q)
		if _head_bone_idx >= 0 and _has_head_rest:
			var head_rot := Quaternion.from_euler(Vector3(_head_pitch_cur * 0.85, clampf(_head_yaw_cur * 0.55, -0.61, 0.61), ear_react_roll - 0.14 * _nap_blend))
			_skeleton.set_bone_pose_rotation(_head_bone_idx, _head_rest_pose.basis.orthonormalized().get_rotation_quaternion() * head_rot)
		for ei in range(_ear_bone_indices.size()):
			var ear_side := -1.0 if (ei % 2 == 0) else 1.0
			var ear_perk_s := 0.14 if _sound_ear_active else 0.0
			var ear_pitch := jump_perk * 0.24 - land_dip * 0.28 - 0.42 * _pounce_blend + ear_perk_s - 0.22 * _nap_blend
			var ear_yaw := ear_sound_yaw * 0.52
			var ear_roll := (ear_react_roll * 2.2 + 0.26 * _pounce_blend + 0.22 * _nap_blend) * ear_side
			var ear_q := Quaternion.from_euler(Vector3(ear_pitch, ear_yaw, ear_roll))
			_skeleton.set_bone_pose_rotation(_ear_bone_indices[ei], _ear_bone_rests[ei] * ear_q)
		if not _tail_bone_indices.is_empty():
			var walk_tail_amp := 0.25 if (_curious_active or _paw_swipe_timer > 0.0) else (0.14 if horizontal_speed < 0.16 else 0.24)
			var tail_amp := lerpf(walk_tail_amp, 0.10, _air_tail_blend) * (1.0 - _nap_blend * 0.94) * (1.0 - teeter_w * 0.55)
			for ti in range(_tail_bone_indices.size()):
				var frac := float(ti) / float(maxi(1, _tail_bone_indices.size() - 1))
				var meow_vib_b := sin(_breath_phase * 24.0 - float(ti)) * 0.14 * meow_lift * frac
				var teeter_whip_b := sin(_breath_time * 4.4 - float(ti)) * 0.30 * teeter_w * frac
				# Coda avvolta aderente lungo il fianco (+X) verso le zampe anteriori (~126 deg complessivi)
				var nap_wrap_y := -lerpf(0.95, 1.25, frac) * _nap_blend
				var s_yaw := sin(_tail_phase - float(ti) * 0.78) * tail_amp * (0.85 + frac * 0.45) + meow_vib_b + teeter_whip_b + nap_wrap_y + wiggle_val * 0.24 * frac
				var s_roll := cos(_tail_phase * 0.75 - float(ti) * 0.55) * tail_amp * 0.30 * (1.0 - _nap_blend)
				var walk_lift := lerpf(0.26, -0.14, frac) * maxf(gait_undulate, 0.45 if _curious_active else 0.20)
				var sit_drop := -0.14 * _sit_blend * (1.0 - frac * 0.5)
				var rub_lift := lerpf(0.54, -0.28, frac) * rub_w
				var air_balance := lerpf(-0.32, 0.06, frac) * _air_tail_blend
				var nap_lift_t := lerpf(0.42, 0.18, frac) * _nap_blend
				var tail_pitch := lerpf(walk_lift + sit_drop + rub_lift, air_balance, _air_tail_blend) * (1.0 - _nap_blend) + 0.14 * meow_lift * (1.0 - frac * 0.4) * (1.0 - _nap_blend) + nap_lift_t - 0.22 * _pounce_blend + 0.40 * bristle_w * (1.0 - frac * 0.35)
				var tq := Quaternion.from_euler(Vector3(tail_pitch, s_yaw, s_roll))
				_skeleton.set_bone_pose_rotation(_tail_bone_indices[ti], _tail_bone_rests[ti] * tq)
		elif _tail_bone_idx >= 0 and _has_tail_rest:
			var tail_amp := 0.24 if (_curious_active or _paw_swipe_timer > 0.0) else (0.13 if horizontal_speed < 0.16 else 0.22)
			var tail_lift := lerpf(0.22 if (_curious_active or gait_undulate > 0.2 or rub_w > 0.1) else (-0.14 * _sit_blend), -0.26, _air_tail_blend) * (1.0 - _nap_blend) + 0.38 * _nap_blend + 0.12 * meow_lift + 0.28 * rub_w + 0.38 * bristle_w - 0.22 * _pounce_blend
			var tail_q := Quaternion.from_euler(Vector3(tail_lift, sin(_tail_phase) * tail_amp * (1.0 - _nap_blend) + sin(_breath_time * 4.4) * 0.24 * teeter_w + sin(_breath_phase * 22.0) * 0.12 * meow_lift - 1.05 * _nap_blend, cos(_tail_phase * 0.75) * tail_amp * 0.35))
			_skeleton.set_bone_pose_rotation(_tail_bone_idx, _tail_rest_pose.basis.orthonormalized().get_rotation_quaternion() * tail_q)

	if _anim_player != null:
		if _nap_blend > 0.55 and _skeleton != null:
			_anim_player.active = false
		else:
			if not _anim_player.active:
				_anim_player.active = true
				_current_anim = &""
			var target_anim := _anim_idle
			var target_speed := 1.0
			if not grounded:
				target_anim = _anim_run if _anim_run != &"" else _anim_walk
				target_speed = 0.62
			elif active_scratch:
				target_anim = _anim_walk if _anim_walk != &"" else _anim_idle
				target_speed = 1.95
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
				_anim_player.play(target_anim, 0.12)
			_anim_player.speed_scale = target_speed


func _update_coat_anatomical_anchors() -> void:
	if not _uses_new_rig or _skeleton == null or _head_bone_idx < 0 or _ear_l_bone_idx < 0 or _ear_r_bone_idx < 0:
		return
	var skel_xf: Transform3D = _skeleton.global_transform
	var hp: Transform3D = _skeleton.get_bone_global_pose(_head_bone_idx)
	var elp: Transform3D = _skeleton.get_bone_global_pose(_ear_l_bone_idx)
	var erp: Transform3D = _skeleton.get_bone_global_pose(_ear_r_bone_idx)
	var nose_w: Vector3 = skel_xf * (hp.origin + hp.basis.y.normalized() * 0.115)
	var ear_l_w: Vector3 = skel_xf * (elp.origin + elp.basis.y.normalized() * 0.056)
	var ear_r_w: Vector3 = skel_xf * (erp.origin + erp.basis.y.normalized() * 0.056)
	for surf_mats in _solid_surface_mats:
		for m in surf_mats:
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				if sm.shader != null:
					var sp := sm.shader.resource_path
					if sp.ends_with("sol_coat.gdshader") or sp.ends_with("nyx_coat.gdshader"):
						sm.set_shader_parameter("has_anatomical_anchors", true)
						sm.set_shader_parameter("ear_l_world", ear_l_w)
						sm.set_shader_parameter("ear_r_world", ear_r_w)
						sm.set_shader_parameter("nose_world", nose_w)

