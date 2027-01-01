class_name RoomBase
extends Node3D

## Classe base per tutte e 4 le stanze diorama di Nyx & Sol.
## Gestisce luci locali calibrate (spente a 0.0 nel 2056), ombre di contatto morbide,
## foglie secche discrete nel 2056, pulviscolo CPUParticles3D e materiali invecchiabili.

signal camera_shake_requested(intensity: float, duration: float)
signal fragile_shattered()
signal loud_sound_emitted(world_pos: Vector3, is_shatter: bool)

var room_width: float = 12.6
var room_depth: float = 10.4
var spawn_sol: Vector3 = Vector3(-1.2, 0.0, 2.4)
var spawn_nyx: Vector3 = Vector3(2.0, 0.0, 2.4)
var exit_door_pos: Vector3 = Vector3(0.0, 0.0, -4.5)
var has_return_door: bool = false
var return_door_pos: Vector3 = Vector3.ZERO
var return_entry_spawn_sol: Vector3 = Vector3.ZERO
var return_entry_spawn_nyx: Vector3 = Vector3.ZERO
var return_door_rig: Dictionary = {}

static var _rug_fringe_tex: ImageTexture = null

var ageable_materials: Array[Dictionary] = []
var warm_lights: Array[Light3D] = []
var warm_light_energies: Array[float] = []
var warm_light_is_fire: Array[bool] = []
var warm_light_base_pos: Array[Vector3] = []
var _reactive_fireflies_2056: Array[Dictionary] = []
var moon_lights: Array[Light3D] = []
var moon_light_energies: Array[float] = []
var bounce_lights: Array[OmniLight3D] = []
var bounce_kinds: Array[String] = []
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
var _rug_curls_2056: Array[Node3D] = []
var _puzzle_signifiers: Array[Dictionary] = []
var shell_mats: Dictionary = {}
var exit_door_rig: Dictionary = {}
var era_props: EraProps
var interactive_props: Array[InteractiveProp] = []
var room_id_tag: String = ""
var _lamp_moths: Array[Dictionary] = []
var _drifting_leaves: Array[Dictionary] = []
var _window_light_centers: Array[Vector3] = []
var _spawned_sheet_count: int = 0
var cat_boxes: Array[Dictionary] = []
var _spawned_toy_count: int = 0
var _last_era_is_future: bool = false
var _last_painting_tex_is_future: int = -1
var _reactive_flames: Array[Dictionary] = []
var _reactive_fabrics: Array[Dictionary] = []
var _prev_cat_pos_r: Vector3 = Vector3.ZERO
var _prev_cat_speed_r: float = 0.0
var _prev_cat_valid_r: bool = false
var _dust_wake_cd: float = 0.0
var _room_reflection_probe: ReflectionProbe = null
var _probe_is_fp: bool = false
var _probe_quality_ok: bool = true
var _cobwebs_base_2056: Array[Dictionary] = []
var climbable_surfaces: Array[ClimbableSurface] = []
var high_perches: Dictionary = {}
var scratchables: Array[Scratchable] = []
var pushable_props: Array[PushableProp] = []


func register_climbable_surface(surf: ClimbableSurface) -> ClimbableSurface:
	if surf != null and not climbable_surfaces.has(surf):
		climbable_surfaces.append(surf)
	return surf


func register_scratchable(sc: Scratchable) -> Scratchable:
	if sc != null and not scratchables.has(sc):
		scratchables.append(sc)
	return sc


func register_pushable(pp: PushableProp) -> PushableProp:
	if pp != null and not pushable_props.has(pp):
		pushable_props.append(pp)
	return pp


func find_active_scratchable(cat_pos: Vector3, is_future: bool) -> Scratchable:
	var best: Scratchable = null
	var best_d: float = 999.0
	for sc in scratchables:
		if sc == null or not is_instance_valid(sc):
			continue
		if sc.can_scratch(cat_pos, is_future):
			var d := Vector2(cat_pos.x - sc.global_position.x, cat_pos.z - sc.global_position.z).length()
			if d < best_d:
				best_d = d
				best = sc
	return best


func find_active_pushable(cat_pos: Vector3, is_future: bool) -> PushableProp:
	var best: PushableProp = null
	var best_d: float = 999.0
	for pp in pushable_props:
		if pp == null or not is_instance_valid(pp):
			continue
		if pp.can_push(cat_pos, is_future):
			var d := Vector2(cat_pos.x - pp.position.x, cat_pos.z - pp.position.z).length()
			if d < best_d:
				best_d = d
				best = pp
	return best


func register_high_perch(
	perch_id: String,
	pos: Vector3,
	era_mask: String = "both",
	radius: float = 0.95,
	height_tol: float = 0.58
) -> HighPerch:
	var p := HighPerch.new()
	p.name = "Perch_" + perch_id
	p.perch_id = perch_id
	p.position = pos
	p.era_mask = era_mask
	p.radius = radius
	p.height_tolerance = height_tol
	add_child(p)
	high_perches[perch_id] = p
	return p


func connect_perch(
	from_id: String,
	to_id: String,
	max_jump_dist: float = 3.2,
	arc_height: float = 0.65,
	duration: float = 0.42,
	era_mask: String = "both",
	predicate: Callable = Callable()
) -> void:
	var src: HighPerch = high_perches.get(from_id, null) as HighPerch
	var dst: HighPerch = high_perches.get(to_id, null) as HighPerch
	if src == null or dst == null:
		return
	src.add_link(to_id, dst.position, max_jump_dist, arc_height, duration, era_mask, predicate)


func find_climb_entry(cat_pos: Vector3, is_future: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = 999.0
	for surf in climbable_surfaces:
		if surf == null:
			continue
		var entry: Dictionary = surf.find_entry(cat_pos, is_future)
		if entry.is_empty():
			continue
		var sc: float = float(entry.get("score", 999.0))
		if sc < best_score:
			best_score = sc
			best = entry
	return best


func find_reachable_perch_link(cat_pos: Vector3, move_dir: Vector2, is_future: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -999.0
	for k in high_perches.keys():
		var p: HighPerch = high_perches[k] as HighPerch
		if p == null:
			continue
		var lnk: Dictionary = p.find_best_link(cat_pos, move_dir, is_future)
		if lnk.is_empty():
			continue
		var sc: float = float(lnk.get("score", -999.0))
		if sc > best_score:
			best_score = sc
			best = lnk
	return best


func register_cobweb_2056(node: Node3D) -> void:
	if node == null:
		return
	_cobwebs_base_2056.append({"node": node, "base_rot_z": node.rotation.z, "phase": float(_cobwebs_base_2056.size()) * 1.45})


func setup_reflection_probe(is_desktop_forward: bool) -> void:
	_probe_is_fp = is_desktop_forward
	if room_id_tag == "room1":
		_probe_quality_ok = false
		if _room_reflection_probe != null:
			_room_reflection_probe.visible = false
			_room_reflection_probe.intensity = 0.0
		return
	if _room_reflection_probe == null:
		_room_reflection_probe = ReflectionProbe.new()
		_room_reflection_probe.name = "RoomReflectionProbe"
		add_child(_room_reflection_probe)
	# Dimensionato esattamente sul volume interno della stanza (zero riflessi esterni / cielo)
	_room_reflection_probe.position = Vector3(0.0, 2.35, 0.0)
	_room_reflection_probe.size = Vector3(maxf(4.0, room_width - 0.16), 5.2, maxf(4.0, room_depth - 0.16))
	_room_reflection_probe.box_projection = true
	_room_reflection_probe.interior = true
	_room_reflection_probe.enable_shadows = false
	_room_reflection_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_room_reflection_probe.max_distance = 16.0
	# Esclude il layer 2 (gatti Sol/Nyx e relative ombre) affinche' nessun gatto resti impresso nel riflesso statico
	_room_reflection_probe.cull_mask = 0xFFFFD
	_room_reflection_probe.intensity = 0.28 if is_desktop_forward else 0.22
	_room_reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_room_reflection_probe.visible = _probe_quality_ok


func set_reflection_probe_quality(enabled: bool) -> void:
	if room_id_tag == "room1":
		_probe_quality_ok = false
		if _room_reflection_probe != null:
			_room_reflection_probe.visible = false
		return
	_probe_quality_ok = enabled
	if _room_reflection_probe != null:
		_room_reflection_probe.visible = enabled
		if enabled:
			_room_reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE


func refresh_reflection_probe() -> void:
	if _room_reflection_probe == null or not _probe_quality_ok:
		return
	# Re-trigger sicuro di UPDATE_ONCE in Godot 4.3 senza costi per-frame
	_room_reflection_probe.visible = false
	_room_reflection_probe.visible = true
	_room_reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE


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


func register_reactive_flame(flame_pivot: Node3D, flame_light: Light3D = null) -> void:
	if flame_pivot == null:
		return
	_reactive_flames.append({
		"node": flame_pivot,
		"light": flame_light,
		"base_rot": flame_pivot.rotation,
		"tilt_x": 0.0,
		"tilt_z": 0.0,
		"boost_t": 0.0,
	})


func register_reactive_fabric(mesh_node: Node3D, half_extents: Vector2 = Vector2(1.4, 1.0), is_cloth: bool = false) -> void:
	if mesh_node == null:
		return
	var curl_node := mesh_node.get_node_or_null("RugCurl2056") as Node3D
	_reactive_fabrics.append({
		"node": mesh_node,
		"half": half_extents,
		"is_cloth": is_cloth,
		"base_y": mesh_node.position.y,
		"base_scale": mesh_node.scale,
		"curl_node": curl_node,
		"curl_base_y": curl_node.position.y if curl_node != null else 0.0,
		"timer": 0.0,
		"dur": 0.24,
		"cd": 0.0,
	})


func spawn_water_wash_puff(world_pos: Vector3) -> void:
	_spawn_micro_puff_fx(world_pos + Vector3(0.0, 0.08, 0.0), Color(0.82, 0.92, 0.98, 0.85), 8, 0.42, 0.95)


func _spawn_dust_ripple_puff(world_pos: Vector3, col: Color = Color(0.86, 0.80, 0.68, 0.24)) -> void:
	_spawn_micro_puff_fx(world_pos + Vector3(0.0, 0.03, 0.0), Color(col.r, col.g, col.b, minf(col.a, 0.25)), 4, 0.36, 0.32)


func _spawn_micro_puff_fx(world_pos: Vector3, col: Color, amt: int, life: float, vel_max: float) -> void:
	if get_tree() == null:
		return
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.amount = amt
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.10
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 78.0
	p.gravity = Vector3(0.0, -2.4, 0.0)
	p.initial_velocity_min = vel_max * 0.45
	p.initial_velocity_max = vel_max
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), clampf(col.a, 0.1, 0.9))
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(life + 0.18)
	tw.tween_callback(p.queue_free)


func _register_puzzle_signifier(id: String, node: Node3D, sparkle_offset: Vector3, era: String) -> void:
	if node == null:
		return
	var p := CPUParticles3D.new()
	p.position = sparkle_offset
	p.amount = 2
	p.lifetime = 2.4
	p.speed_scale = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 28.0
	p.gravity = Vector3(0.0, 0.02, 0.0)
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.10
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.15
	var qm := QuadMesh.new()
	qm.size = Vector2(0.085, 0.085)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(1.0, 0.84, 0.44, 0.72) if era == "past" else Color(0.62, 0.90, 1.0, 0.74)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.visible = false
	node.add_child(p)
	_puzzle_signifiers.append({
		"id": id,
		"node": node,
		"particles": p,
		"mat": sm,
		"era": era,
		"phase": float(_puzzle_signifiers.size()) * 0.65,
	})


func _update_puzzle_signifiers(
	active_ids: Dictionary,
	prox_id: String,
	timeline_blend: float,
	elapsed: float,
	capture_native: bool,
	hint_boost_id: String = ""
) -> void:
	var is_past := timeline_blend < 0.5
	for entry in _puzzle_signifiers:
		var sid := String(entry["id"])
		var node := entry["node"] as Node3D
		var p := entry["particles"] as CPUParticles3D
		var sm := entry["mat"] as StandardMaterial3D
		var era := String(entry["era"])
		var era_ok := (era == "both") or (era == "past" and is_past) or (era == "future" and not is_past)
		var is_active := (not capture_native) and era_ok and bool(active_ids.get(sid, false))
		var is_boosted := is_active and (hint_boost_id != "" and (sid == hint_boost_id or hint_boost_id.begins_with(sid)))
		if p != null:
			p.visible = is_active
			p.emitting = is_active
			p.speed_scale = 1.25 if is_boosted else 0.75
		if sm != null and era == "both":
			sm.albedo_color = Color(1.0, 0.84, 0.44, 0.72) if is_past else Color(0.62, 0.90, 1.0, 0.74)
		if node != null:
			if not is_active:
				SceneryKit.set_subtree_hover_highlight(node, 0.0)
			else:
				var period := 1.45 if is_boosted else 2.5
				var beat := pow(maxf(0.0, sin(((elapsed + float(entry["phase"])) / period) * TAU)), 4.0 if is_boosted else 6.0)
				var base_hl := (0.34 + 0.56 * beat) if is_boosted else (0.14 + 0.34 * beat)
				if prox_id == sid:
					var prox_pulse := 0.76 + 0.24 * sin(elapsed * 4.2)
					base_hl = maxf(base_hl, 0.94 * prox_pulse)
				SceneryKit.set_subtree_hover_highlight(node, base_hl)


func rattle_puzzle_object(target_id: String, world_pos: Vector3) -> void:
	# Breve vibrazione/rattle fisico sull'oggetto bloccato + micro-sbuffo polvere quando un'azione e' bloccata
	var target_node: Node3D = null
	for entry in _puzzle_signifiers:
		var sid := String(entry["id"])
		if sid == target_id or target_id.contains(sid):
			target_node = entry["node"] as Node3D
			break
	if target_node == null and not exit_door_rig.is_empty() and target_id.contains("door"):
		target_node = exit_door_rig.get("root") as Node3D
	if target_node != null:
		var orig_rot := target_node.rotation
		var tw := target_node.create_tween()
		tw.tween_property(target_node, "rotation", orig_rot + Vector3(0.0, 0.045, 0.035), 0.045)
		tw.tween_property(target_node, "rotation", orig_rot + Vector3(0.0, -0.045, -0.035), 0.055)
		tw.tween_property(target_node, "rotation", orig_rot + Vector3(0.0, 0.025, 0.018), 0.045)
		tw.tween_property(target_node, "rotation", orig_rot, 0.055)
	_spawn_impact_burst(world_pos, Color(0.56, 0.52, 0.46), Color(0.76, 0.72, 0.64, 0.65), 6, 0.9)
	loud_sound_emitted.emit(world_pos, false)



func _spawn_impact_burst(
	world_pos: Vector3,
	col_primary: Color,
	col_secondary: Color = Color(0.76, 0.68, 0.54, 0.85),
	amount: int = 16,
	up_speed: float = 2.2
) -> void:
	for pass_i in range(2):
		var p := CPUParticles3D.new()
		p.position = world_pos
		p.one_shot = true
		p.explosiveness = 0.88
		p.amount = maxi(4, amount / 2)
		p.lifetime = 0.65 if pass_i == 0 else 0.85
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.14
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 72.0 if pass_i == 0 else 85.0
		p.gravity = Vector3(0.0, -7.8, 0.0) if pass_i == 0 else Vector3(0.0, -1.8, 0.0)
		p.initial_velocity_min = up_speed * 0.55
		p.initial_velocity_max = up_speed * (1.15 if pass_i == 0 else 0.75)
		p.scale_amount_min = 0.65
		p.scale_amount_max = 1.35
		if pass_i == 0:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.055, 0.036, 0.048)
			p.mesh = bm
		else:
			var qm := QuadMesh.new()
			qm.size = Vector2(0.11, 0.11)
			p.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_color = col_primary if pass_i == 0 else col_secondary
		if pass_i == 1:
			m.albedo_texture = MeshKit.get_radial_shadow_texture()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		else:
			m.roughness = 0.88
		p.material_override = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		p.emitting = true
		var cleanup := create_tween()
		cleanup.tween_interval(1.15)
		cleanup.tween_callback(p.queue_free)


func _spawn_dust_puff(
	world_pos: Vector3,
	tint: Color = Color(0.84, 0.76, 0.62, 0.22),
	amount: int = 9,
	life: float = 1.45
) -> void:
	var safe_life := clampf(life, 0.55, 1.55)
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.72
	p.amount = clampi(amount, 6, 10)
	p.lifetime = safe_life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3(0.0, 0.85, 0.0)
	p.spread = 64.0
	p.gravity = Vector3(0.0, 0.008, 0.0)
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.12
	p.scale_amount_min = 0.45
	p.scale_amount_max = 0.90
	var qm := QuadMesh.new()
	qm.size = Vector2(0.030, 0.030)
	p.mesh = qm
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.16, Color(1.0, 1.0, 1.0, 0.92))
	grad.add_point(0.55, Color(1.0, 1.0, 1.0, 0.38))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = grad
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeshKit.get_radial_shadow_texture()
	m.albedo_color = Color(clampf(tint.r, 0.0, 0.92), clampf(tint.g, 0.0, 0.88), clampf(tint.b, 0.0, 0.86), clampf(tint.a, 0.08, 0.24))
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var cleanup := create_tween()
	cleanup.tween_interval(safe_life + 0.25)
	cleanup.tween_callback(p.queue_free)


func _request_camera_shake(intensity: float = 0.08, duration: float = 0.16, haptic_ms: int = 0) -> void:
	camera_shake_requested.emit(intensity, duration)
	if haptic_ms > 0:
		AudioEngine.trigger_haptic(haptic_ms)


static func _get_rug_fringe_texture() -> ImageTexture:
	if _rug_fringe_tex != null:
		return _rug_fringe_tex
	var w: int = 64
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		# Strands run along X (from inner edge x=0 to frayed tip x=w-1); each y is a thin cotton tassel
		var strand_wave: float = sin(float(y) * 1.45) * 0.5 + 0.5
		var sub_wave: float = sin(float(y) * 4.2 + 0.7) * 0.5 + 0.5
		var gap_mask: float = smoothstep(0.18, 0.56, strand_wave * 0.72 + sub_wave * 0.28)
		var tip_len: float = 0.66 + 0.28 * (sin(float(y) * 0.73 + 1.1) * 0.5 + 0.5)
		for x in range(w):
			var u: float = float(x) / float(w - 1)
			var base_weave: float = 1.0 - smoothstep(0.04, 0.18, u)
			var tip_fade: float = 1.0 - smoothstep(tip_len - 0.22, tip_len, u)
			var alpha: float = clampf(maxf(base_weave * 0.90, gap_mask * tip_fade * 0.86), 0.0, 0.92)
			var shade: float = clampf(0.84 + 0.12 * strand_wave - u * 0.16, 0.55, 0.96)
			img.set_pixel(x, y, Color(shade, shade * 0.95, shade * 0.86, alpha))
	_rug_fringe_tex = ImageTexture.create_from_image(img)
	return _rug_fringe_tex


func _add_rug_fringes(rug_mesh: MeshInstance3D, rug_size: Vector2) -> void:
	if rug_mesh == null:
		return
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = _get_rug_fringe_texture()
	fmat.albedo_color = Color(0.76, 0.67, 0.54, 0.92)
	fmat.roughness = 0.96
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	MeshKit.register_ageable(ageable_materials, fmat, Color(0.56, 0.65, 0.78), 0.02, Color(0.14, 0.16, 0.21))
	# Spessore reale del bordo tessuto (1.2 cm) + ombra di contatto perimetrale morbida sotto il tappeto
	var edge_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.20, 0.17), 0.96), Color(0.56, 0.65, 0.78), 0.03, Color(0.12, 0.13, 0.18))
	var thick: float = 0.012
	var hw: float = rug_size.x * 0.5
	var hd: float = rug_size.y * 0.5
	MeshKit.box(rug_mesh, Vector3(rug_size.x, thick, 0.026), Vector3(0.0, -thick * 0.5, hd - 0.008), edge_mat, Vector3.ZERO, false)
	MeshKit.box(rug_mesh, Vector3(rug_size.x, thick, 0.026), Vector3(0.0, -thick * 0.5, -hd + 0.008), edge_mat, Vector3.ZERO, false)
	MeshKit.box(rug_mesh, Vector3(0.026, thick, rug_size.y), Vector3(hw - 0.008, -thick * 0.5, 0.0), edge_mat, Vector3.ZERO, false)
	MeshKit.box(rug_mesh, Vector3(0.026, thick, rug_size.y), Vector3(-hw + 0.008, -thick * 0.5, 0.0), edge_mat, Vector3.ZERO, false)
	# Ombra morbida rasoterra sotto il perimetro del tappeto per ancorarlo al parquet
	var rug_under_sh := MeshKit.contact_shadow(rug_mesh, rug_size + Vector2(0.16, 0.16), Vector3(0.0, -thick - 0.001, 0.0), 0.44, true)
	rug_under_sh.position.y = -thick - 0.001
	var rug_under_sm := rug_under_sh.material_override as StandardMaterial3D
	if rug_under_sm != null:
		contact_shadow_mats.append({
			"mat": rug_under_sm,
			"past_alpha": 0.42,
			"future_alpha": 0.50,
		})
	# Frange sottili ai lati corti
	var fringe_w: float = 0.12
	var fringe_d: float = rug_size.y * 0.985
	for side_f in [-1.0, 1.0]:
		var s: float = float(side_f)
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(fringe_w, fringe_d)
		mi.mesh = pm
		mi.material_override = fmat
		mi.position = Vector3(s * (hw + fringe_w * 0.46), -0.001, 0.0)
		mi.rotation = Vector3(0.0, PI if s < 0.0 else 0.0, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rug_mesh.add_child(mi)
	# Angolo anteriore destro leggermente sollevato/arricciato nel 2056 (dettaglio vissuto)
	var curl_root := Node3D.new()
	curl_root.name = "RugCurl2056"
	curl_root.visible = false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cx: float = hw
	var cz: float = hd
	var cs_l: float = 0.42
	st.set_normal(Vector3(-0.35, 0.88, -0.32).normalized())
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(Vector3(cx - cs_l, 0.004, cz))
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(Vector3(cx, 0.004, cz - cs_l))
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(Vector3(cx - 0.03, 0.056, cz - 0.03))
	var curl_mi := MeshInstance3D.new()
	curl_mi.mesh = st.commit()
	var curl_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.18, 0.17), 0.96), Color(0.56, 0.65, 0.78), 0.04, Color(0.14, 0.16, 0.22))
	curl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	curl_mi.material_override = curl_mat
	curl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curl_root.add_child(curl_mi)
	rug_mesh.add_child(curl_root)
	_rug_curls_2056.append(curl_root)


func build_room() -> void:
	pass


func get_static_platforms() -> Array[Dictionary]:
	return []


func get_dynamic_platforms(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return []


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return []


func detect_shared_surface(pos: Vector3, cat_id: String, _state: Dictionary) -> String:
	var fut_now := cat_id == "nyx" or _last_era_is_future
	# 1. Scatole-trappola / ceste / custodia violoncello
	for b in cat_boxes:
		var b_era: String = String(b.get("era_mode", "both"))
		if b_era == "past" and fut_now:
			continue
		if b_era == "future" and not fut_now:
			continue
		var bpos: Vector3 = b.get("pos", Vector3.ZERO) as Vector3
		var isz: Vector3 = b.get("inner_size", Vector3(0.68, 0.24, 0.54)) as Vector3
		var tipped: bool = bool(b.get("tipped", false))
		var max_y: float = (bpos.y + isz.y + 0.16) if not tipped else (bpos.y + isz.z + 0.16)
		if pos.y <= max_y and absf(pos.x - bpos.x) <= isz.x * 0.56 + 0.08 and absf(pos.z - bpos.z) <= isz.z * 0.56 + 0.08:
			var kind: String = String(b.get("kind", "cardboard"))
			if kind == "velvet":
				return "carpet"
			elif kind == "wicker" or kind == "cardboard":
				return "box_paper"
			else:
				return "wood_furniture"
	# 2. Fogli sparsi / spartiti / giornali a terra o sui mobili
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip) or not ip.visible or ip._broken:
			continue
		if not ip.is_active_in_era(fut_now):
			continue
		if ip.is_paper or ip.sound_kind == "paper":
			var dp := Vector2(pos.x - ip.position.x, pos.z - ip.position.z)
			if dp.length() < 0.36 and absf(pos.y - ip.position.y) < 0.20:
				return "box_paper"
	# 3. Pozzanghere del 2056
	if fut_now and pos.y < 0.14 and ambient_interactables != null and ambient_interactables.is_pos_in_puddle(pos):
		return "puddle"
	return ""


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	var shared := detect_shared_surface(pos, cat_id, state)
	if not shared.is_empty():
		return shared
	if pos.y > 0.08:
		return "wood_furniture"
	return "parquet"


func get_comfort_spots() -> Array[Dictionary]:
	return []


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if not bool(state.get("door_unlocked", false)):
		return false
	return Vector2(pos.x - exit_door_pos.x, pos.z - exit_door_pos.z).length() < 1.18


func is_cat_at_return_door(pos: Vector3) -> bool:
	if not has_return_door:
		return false
	return Vector2(pos.x - return_door_pos.x, pos.z - return_door_pos.z).length() < 1.12


func get_resonance_points(_state: Dictionary, _is_future: bool) -> Array[Dictionary]:
	return []


func _setup_return_door(wall_pos: Vector3, yaw: float, trigger_pos: Vector3) -> void:
	has_return_door = true
	return_door_pos = trigger_pos
	return_door_rig = MeshKit.build_exit_door(self, wall_pos, yaw, ageable_materials)
	MeshKit.update_exit_door(return_door_rig, true, 2.0)


func _attach_diegetic_glint(parent: Node3D, offset: Vector3, col: Color, amount: int = 5, spread_r: float = 0.22, quad_sz: float = 0.055) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = offset
	p.amount = amount
	p.lifetime = 1.9
	p.speed_scale = 0.72
	p.randomness = 0.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = spread_r
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 38.0
	p.gravity = Vector3(0.0, 0.04, 0.0)
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.12
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(col.r, col.g, col.b, 0.0),
		Color(col.r, col.g, col.b, 0.58),
		Color(col.r, col.g, col.b, 0.28),
		Color(col.r, col.g, col.b, 0.0),
	])
	p.color_ramp = grad
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_sz, quad_sz)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.emitting = false
	p.visible = false
	p.fixed_fps = 30
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


func _register_interactive_prop(prop: InteractiveProp) -> InteractiveProp:
	if prop == null:
		return null
	if not interactive_props.has(prop):
		interactive_props.append(prop)
		if not prop.shake_requested.is_connected(_on_prop_shake_requested):
			prop.shake_requested.connect(_on_prop_shake_requested)
		if not prop.fragile_shattered.is_connected(_on_prop_fragile_shattered):
			prop.fragile_shattered.connect(_on_prop_fragile_shattered)
		if not prop.prop_loud_sound.is_connected(_on_prop_loud_sound):
			prop.prop_loud_sound.connect(_on_prop_loud_sound)
		if not prop.prop_state_changed.is_connected(_on_prop_state_changed):
			prop.prop_state_changed.connect(_on_prop_state_changed)
		if not prop.stain_created.is_connected(_on_prop_stain_created):
			prop.stain_created.connect(_on_prop_stain_created)
		if not prop.paper_burst_requested.is_connected(_on_prop_paper_burst):
			prop.paper_burst_requested.connect(_on_prop_paper_burst)
		if not prop.drawer_toy_spawned.is_connected(_on_prop_drawer_toy_spawned):
			prop.drawer_toy_spawned.connect(_on_prop_drawer_toy_spawned)
	return prop


func _on_prop_stain_created(world_pos: Vector3, kind: String, color: Color, radius: float, era_mode: String) -> void:
	if ambient_interactables == null:
		return
	var spawn_patch: bool = (kind == "flour" or kind == "ash")
	ambient_interactables.add_stain_zone(world_pos, radius, kind, color, era_mode, spawn_patch)


func _on_prop_paper_burst(world_pos: Vector3, count: int, is_future: bool) -> void:
	var max_allowed: int = maxi(0, 18 - _spawned_sheet_count)
	var to_spawn: int = mini(clampi(count, 4, 6), max_allowed)
	if to_spawn <= 0:
		return
	var sheet_mat := MeshKit.mat(Color(0.72, 0.68, 0.60) if not is_future else Color(0.50, 0.54, 0.60), 0.94)
	for i in range(to_spawn):
		_spawned_sheet_count += 1
		var ang: float = float(i) * (TAU / float(to_spawn)) + randf_range(-0.35, 0.35)
		var spd: float = randf_range(1.25, 2.35)
		var sh := _create_prop(self, world_pos + Vector3(cos(ang) * 0.12, 0.12, sin(ang) * 0.12), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		sh.is_paper = true
		sh.is_spawned_sheet = true
		sh.mass_tier = InteractiveProp.MassTier.LIGHT
		sh.sound_kind = "paper"
		sh.collision_radius = 0.14
		sh.bump_radius = 0.18
		sh.floor_y = 0.012
		var qmi := MeshKit.box(sh.visual_root, Vector3(0.24, 0.006, 0.18), Vector3.ZERO, sheet_mat, Vector3(0.0, randf() * TAU, 0.0), false)
		if qmi != null:
			qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.launch_flutter_sheet(Vector2(cos(ang) * spd, sin(ang) * spd), randf_range(1.9, 2.9))


func trigger_flour_scratch_near(world_pos: Vector3, is_future: bool) -> bool:
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip) or ip.stain_kind != "flour":
			continue
		if Vector2(ip.global_position.x - world_pos.x, ip.global_position.z - world_pos.z).length() <= 1.25:
			ip.trigger_flour_burst(is_future)
			return true
	return false


func _on_prop_drawer_toy_spawned(world_pos: Vector3, toy_kind: String, out_dir: Vector3) -> void:
	if _spawned_toy_count >= 12:
		return
	_spawned_toy_count += 1
	var toy := _create_prop(self, world_pos, InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	toy.roll_mode = true
	toy.mass_tier = InteractiveProp.MassTier.LIGHT
	toy.collision_radius = 0.12
	toy.bump_radius = 0.16
	toy.paw_radius = 1.05
	toy.floor_y = 0.055
	match toy_kind:
		"marble":
			toy.sound_kind = "glass"
			var m_mat := MeshKit.mat(Color(0.28, 0.56, 0.72), 0.16, 0.25)
			var m_mi := MeshKit.sphere(toy.visual_root, 0.048, Vector3.ZERO, m_mat, Vector3.ONE, false)
			if m_mi != null:
				m_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"bell":
			toy.sound_kind = "tin"
			var b_mat := MeshKit.mat(Color(0.84, 0.66, 0.24), 0.24, 0.85)
			var b_mi := MeshKit.sphere(toy.visual_root, 0.052, Vector3.ZERO, b_mat, Vector3.ONE, false)
			if b_mi != null:
				b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"fake_key":
			toy.sound_kind = "tin"
			toy.floor_y = 0.025
			var k_mat := MeshKit.mat(Color(0.76, 0.60, 0.28), 0.30, 0.82)
			MeshKit.cyl(toy.visual_root, 0.036, 0.036, 0.014, Vector3(-0.045, 0.0, 0.0), k_mat, Vector3.ZERO, 10, false)
			MeshKit.box(toy.visual_root, Vector3(0.095, 0.012, 0.020), Vector3(0.02, 0.0, 0.0), k_mat, Vector3.ZERO, false)
		_:
			# "cork"
			toy.sound_kind = "wood"
			var c_mat := MeshKit.mat(Color(0.62, 0.44, 0.26), 0.92)
			var c_mi := MeshKit.cyl(toy.visual_root, 0.034, 0.038, 0.078, Vector3.ZERO, c_mat, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
			if c_mi != null:
				c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir_xz := Vector2(out_dir.x, out_dir.z)
	if dir_xz.length_squared() < 0.001:
		dir_xz = Vector2(0.0, 1.0)
	else:
		dir_xz = dir_xz.normalized()
	toy.launch_flutter_sheet(dir_xz * randf_range(1.35, 1.95), randf_range(1.1, 1.6))
	toy.is_paper = false
	toy.is_spawned_sheet = false
	toy.roll_mode = true


func get_open_drawer_platforms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip):
			continue
		if ip.toggle_kind != "drawer":
			continue
		var plat: Dictionary = ip.get_drawer_platform()
		if not plat.is_empty():
			out.append(plat)
	return out


func add_cat_box(
	box_pos: Vector3,
	inner_size: Vector3,
	kind: String,
	rot_y: float = 0.0,
	era_mode: String = "both",
	existing_root: Node3D = null,
	can_tip: bool = true
) -> Node3D:
	var root: Node3D = existing_root
	var rim_y: float = box_pos.y + inner_size.y
	if root == null:
		root = Node3D.new()
		root.name = "CatBox_%s" % kind
		root.position = box_pos
		root.rotation.y = rot_y
		add_child(root)
		var sh_mi := add_contact_shadow(self, Vector2(inner_size.x + 0.30, inner_size.z + 0.30), 0.44, Vector3(box_pos.x, 0.004, box_pos.z))
		if sh_mi != null:
			sh_mi.rotation.y = rot_y
		var hx: float = inner_size.x * 0.5
		var hz: float = inner_size.z * 0.5
		var h: float = inner_size.y
		match kind:
			"wicker":
				var basket := CraftedMeshes.build_asset("wicker_basket", ageable_materials)
				basket.scale = Vector3(
					clampf(inner_size.x / 0.68, 0.85, 1.15),
					clampf(inner_size.y / 0.34, 0.85, 1.15),
					clampf(inner_size.z / 0.56, 0.85, 1.15)
				)
				root.add_child(basket)
			"wood":
				var crate := CraftedMeshes.build_asset("wood_crate_slats", ageable_materials)
				crate.scale = Vector3(
					clampf(inner_size.x / 0.72, 0.88, 1.16),
					clampf(inner_size.y / 0.37, 0.88, 1.14),
					clampf(inner_size.z / 0.56, 0.88, 1.16)
				)
				root.add_child(crate)
			"cardboard":
				var arch := CraftedMeshes.build_asset("archive_box_open", ageable_materials)
				arch.scale = Vector3(
					clampf(inner_size.x / 0.60, 0.90, 1.18),
					clampf(inner_size.y / 0.34, 0.92, 1.12),
					clampf(inner_size.z / 0.50, 0.90, 1.18)
				)
				root.add_child(arch)
			_:
				var outer_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.44, 0.30), 0.92), Color(0.56, 0.65, 0.78), 0.08, Color(0.20, 0.23, 0.28))
				var inner_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.32, 0.22), 0.94), Color(0.56, 0.65, 0.78), 0.06, Color(0.15, 0.17, 0.21))
				var t: float = 0.042
				MeshKit.box(root, Vector3(inner_size.x + t * 2.0, 0.036, inner_size.z + t * 2.0), Vector3(0.0, 0.018, 0.0), outer_m)
				var floor_mi := MeshKit.box(root, Vector3(inner_size.x, 0.022, inner_size.z), Vector3(0.0, 0.042, 0.0), inner_m, Vector3.ZERO, false)
				if floor_mi != null:
					floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				MeshKit.box(root, Vector3(inner_size.x + t * 2.0, h, t), Vector3(0.0, h * 0.5, hz + t * 0.5), outer_m)
				MeshKit.box(root, Vector3(inner_size.x + t * 2.0, h, t), Vector3(0.0, h * 0.5, -hz - t * 0.5), outer_m)
				MeshKit.box(root, Vector3(t, h, inner_size.z), Vector3(hx + t * 0.5, h * 0.5, 0.0), outer_m)
				MeshKit.box(root, Vector3(t, h, inner_size.z), Vector3(-hx - t * 0.5, h * 0.5, 0.0), outer_m)
	var rid_b: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	var box_id: String = "%s_box_%d_%s" % [rid_b, cat_boxes.size(), kind]
	var moss_box := Node3D.new()
	moss_box.name = "BoxMoss2056"
	moss_box.visible = false
	var mb_mat := StandardMaterial3D.new()
	mb_mat.albedo_color = Color(0.19, 0.32, 0.16, 0.94)
	mb_mat.roughness = 0.96
	var mb_cyl := CylinderMesh.new()
	mb_cyl.top_radius = minf(inner_size.x, inner_size.z) * 0.30
	mb_cyl.bottom_radius = minf(inner_size.x, inner_size.z) * 0.34
	mb_cyl.height = 0.028
	mb_cyl.radial_segments = 10
	var moss_y: float = 0.105 if (kind == "wicker" or kind == "wood") else 0.062
	for mi_b in range(2):
		var mmi_b := MeshInstance3D.new()
		mmi_b.mesh = mb_cyl
		mmi_b.material_override = mb_mat
		mmi_b.position = Vector3(-0.08 + float(mi_b) * 0.15, moss_y, -0.05 + float(mi_b) * 0.11)
		mmi_b.scale = Vector3(1.0, 1.0, 0.82) if mi_b == 0 else Vector3(0.76, 1.35, 0.72)
		mmi_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moss_box.add_child(mmi_b)
	root.add_child(moss_box)
	cat_boxes.append({
		"box_id": box_id,
		"root": root,
		"moss_2056": moss_box,
		"pos": box_pos,
		"inner_size": inner_size,
		"rim_y": rim_y,
		"kind": kind,
		"rot_y": rot_y,
		"era_mode": era_mode,
		"tipped": false,
		"can_tip": can_tip,
		"base_scale": root.scale,
		"cooldown": 0.0,
	})
	return root


func find_active_cat_box(cat_pos: Vector3, is_future: bool) -> Dictionary:
	for b in cat_boxes:
		var era_m: String = String(b.get("era_mode", "both"))
		if (era_m == "past" and is_future) or (era_m == "future" and not is_future):
			continue
		if bool(b.get("tipped", false)):
			continue
		var bp: Vector3 = b["pos"] as Vector3
		var isz: Vector3 = b["inner_size"] as Vector3
		var rot_y: float = float(b.get("rot_y", 0.0))
		var dx: float = cat_pos.x - bp.x
		var dz: float = cat_pos.z - bp.z
		var c: float = cos(-rot_y)
		var s: float = sin(-rot_y)
		var lx: float = dx * c - dz * s
		var lz: float = dx * s + dz * c
		if absf(lx) <= isz.x * 0.52 and absf(lz) <= isz.z * 0.52 and absf(cat_pos.y - bp.y) <= float(b.get("rim_y", 0.30)) + 0.24:
			return b
	return {}


func notify_box_entered(box_dict: Dictionary) -> void:
	if box_dict.is_empty():
		return
	if float(box_dict.get("cooldown", 0.0)) > 0.0:
		return
	box_dict["cooldown"] = 0.75
	var kind: String = String(box_dict.get("kind", "cardboard"))
	AudioEngine.play_box_rustle(kind)
	var r: Node3D = box_dict.get("root") as Node3D
	if r != null and is_instance_valid(r):
		var bs: Vector3 = box_dict.get("base_scale", Vector3.ONE) as Vector3
		var tw := r.create_tween()
		tw.tween_property(r, "scale", Vector3(bs.x * 1.09, bs.y * 0.88, bs.z * 1.09), 0.10).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "scale", bs, 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func try_tip_box_pounce(cat_pos: Vector3, cat_rot_y: float, is_future: bool) -> bool:
	var fwd := Vector2(sin(cat_rot_y), cos(cat_rot_y))
	for b in cat_boxes:
		if not bool(b.get("can_tip", false)) or bool(b.get("tipped", false)):
			continue
		var era_m: String = String(b.get("era_mode", "both"))
		if (era_m == "past" and is_future) or (era_m == "future" and not is_future):
			continue
		var bp: Vector3 = b["pos"] as Vector3
		var diff := Vector2(bp.x - cat_pos.x, bp.z - cat_pos.z)
		var d: float = diff.length()
		if d < 0.20 or d > 1.75:
			continue
		if fwd.dot(diff.normalized()) < 0.10:
			continue
		var r: Node3D = b.get("root") as Node3D
		if r == null or not is_instance_valid(r):
			continue
		b["tipped"] = true
		var rid_t: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
		GameState.set_box_trace(rid_t, String(b.get("box_id", "")), true)
		var mb_n := b.get("moss_2056") as Node3D
		if mb_n != null:
			mb_n.visible = is_future
		var kind: String = String(b.get("kind", "cardboard"))
		AudioEngine.play_box_rustle(kind)
		_spawn_dust_puff(bp + Vector3(0.0, 0.16, 0.0), Color(0.76, 0.70, 0.58, 0.28), 8, 1.2)
		var isz: Vector3 = b["inner_size"] as Vector3
		var tw := r.create_tween()
		tw.tween_property(r, "rotation:z", PI * 0.5, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(r, "position:y", bp.y + isz.x * 0.5, 0.28).set_ease(Tween.EASE_OUT)
		return true
	return false


func _on_prop_state_changed(link_id: String, record: Dictionary) -> void:
	if link_id.is_empty():
		return
	var rid: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	GameState.set_prop_trace(rid, link_id, record)


func apply_saved_prop_traces(is_future: bool) -> void:
	var rid: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	var saved: Dictionary = GameState.get_room_prop_traces(rid)
	if not saved.is_empty():
		for ip in interactive_props:
			if ip == null or not is_instance_valid(ip) or ip.prop_link_id.is_empty():
				continue
			if saved.has(ip.prop_link_id):
				var rec: Variant = saved.get(ip.prop_link_id, {})
				if rec is Dictionary:
					ip.apply_trace_record(rec as Dictionary, is_future)
	var saved_boxes: Dictionary = GameState.get_room_box_traces(rid)
	if not saved_boxes.is_empty():
		for bi in range(cat_boxes.size()):
			var b: Dictionary = cat_boxes[bi]
			var bid: String = String(b.get("box_id", ""))
			if bid.is_empty() or not saved_boxes.has(bid):
				continue
			var brec_v: Variant = saved_boxes.get(bid, {})
			if brec_v is Dictionary and bool((brec_v as Dictionary).get("tipped", false)):
				b["tipped"] = true
				var r_n := b.get("root") as Node3D
				if r_n != null and is_instance_valid(r_n):
					var bp: Vector3 = b["pos"] as Vector3
					var isz: Vector3 = b["inner_size"] as Vector3
					r_n.rotation.z = PI * 0.5
					r_n.position.y = bp.y + isz.x * 0.5
				var mb_n := b.get("moss_2056") as Node3D
				if mb_n != null:
					mb_n.visible = is_future
	if ambient_interactables != null:
		var fossils: Array = GameState.get_room_fossil_prints(rid)
		if not fossils.is_empty():
			ambient_interactables.restore_fossil_ink_prints(fossils, is_future)
			if is_future:
				AchievementsManager.record_ink_fossil_seen()


func try_echo_play_with_toys(echo_pos: Vector3, player_pos: Vector3, is_future: bool) -> Dictionary:
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip):
			continue
		if ip.try_echo_bounce_toward(echo_pos, player_pos, is_future):
			return {"hit": true, "pos": ip.global_position}
	if ambient_interactables != null:
		return ambient_interactables.try_echo_passback_pushables(echo_pos, player_pos, is_future)
	return {"hit": false}


func _on_prop_shake_requested(intensity: float, duration: float) -> void:
	_request_camera_shake(intensity, duration, 0)


func _on_prop_fragile_shattered() -> void:
	fragile_shattered.emit()


func _on_prop_loud_sound(world_pos: Vector3, is_shatter: bool) -> void:
	loud_sound_emitted.emit(world_pos, is_shatter)


func _create_prop(
	parent: Node3D,
	prop_pos: Vector3,
	beh: int,
	era_m: String = "both"
) -> InteractiveProp:
	var ip := InteractiveProp.new()
	ip.position = prop_pos
	ip.behavior = beh
	ip.era_mode = era_m
	var vis := Node3D.new()
	vis.name = "Visual"
	ip.add_child(vis)
	ip.visual_root = vis
	parent.add_child(ip)
	_register_interactive_prop(ip)
	return ip


func _wire_default_room_props() -> void:
	# Collega automaticamente tutti i quadri della stanza (SWAY_TILT) e il calendario/pantofole di EraProps
	var rid_prefix: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	for pi in range(paintings.size()):
		var p_rig: Dictionary = paintings[pi]
		var pr: Node3D = p_rig.get("root") as Node3D
		if pr != null and not pr.has_meta(&"prop_wired"):
			pr.set_meta(&"prop_wired", true)
			var ip := InteractiveProp.new()
			ip.prop_link_id = "%s_painting_%d" % [rid_prefix, pi]
			ip.position = pr.position
			ip.behavior = InteractiveProp.Behavior.SWAY_TILT
			ip.era_mode = "both"
			ip.sway_is_painting = true
			ip.toggle_node = pr
			ip.paw_radius = 1.55
			ip.height_tolerance = 2.45
			ip.allow_bump = false
			add_child(ip)
			_register_interactive_prop(ip)
	if era_props != null:
		var cal_n: Node3D = era_props.get_calendar_root()
		if cal_n != null and not cal_n.has_meta(&"prop_wired"):
			cal_n.set_meta(&"prop_wired", true)
			var ip_cal := InteractiveProp.new()
			ip_cal.prop_link_id = "%s_calendar" % rid_prefix
			ip_cal.position = cal_n.position
			ip_cal.behavior = InteractiveProp.Behavior.SWAY_TILT
			ip_cal.era_mode = "both"
			ip_cal.sound_kind = "paper"
			ip_cal.toggle_node = cal_n
			ip_cal.paw_radius = 1.45
			ip_cal.height_tolerance = 2.45
			ip_cal.allow_bump = false
			add_child(ip_cal)
			_register_interactive_prop(ip_cal)
	var drawer_idx: int = 0
	var yarn_idx: int = 0
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip):
			continue
		if ip.behavior == InteractiveProp.Behavior.TOGGLE_MECHANISM and ip.toggle_kind == "drawer":
			if ip.prop_link_id.is_empty():
				ip.prop_link_id = "%s_drawer_%d" % [rid_prefix, drawer_idx]
			drawer_idx += 1
			ip.ensure_drawer_nature_2056()
		if ip.is_yarn_ball:
			if ip.prop_link_id.is_empty():
				ip.prop_link_id = "%s_yarn_%d" % [rid_prefix, yarn_idx]
			yarn_idx += 1


func find_pounce_target(cat_pos: Vector3, cat_rot_y: float, timeline_blend: float) -> Dictionary:
	var is_future := timeline_blend >= 0.5
	var fwd := Vector2(sin(cat_rot_y), cos(cat_rot_y))
	var best_pos := Vector3.ZERO
	var best_score := 99.0
	var found := false
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip) or not ip.is_active_in_era(is_future):
			continue
		if ip.behavior != InteractiveProp.Behavior.FRAGILE and ip.behavior != InteractiveProp.Behavior.TUMBLE_ROLL:
			continue
		var diff := Vector2(ip.global_position.x - cat_pos.x, ip.global_position.z - cat_pos.z)
		var d := diff.length()
		if d > 2.95 or d < 0.16 or absf(cat_pos.y - ip.global_position.y) > 0.72:
			continue
		var align := fwd.dot(diff.normalized())
		if align < -0.15:
			continue
		var score := d - maxf(0.0, align) * 0.55
		if score < best_score:
			best_score = score
			best_pos = ip.global_position
			found = true
	if ambient_interactables != null:
		var push_t: Dictionary = ambient_interactables.find_nearest_pushable(cat_pos, cat_rot_y, is_future, 2.95)
		if bool(push_t.get("found", false)) and float(push_t.get("score", 99.0)) < best_score:
			best_score = float(push_t["score"])
			best_pos = push_t["pos"] as Vector3
			found = true
	for mi in range(_lamp_moths.size()):
		var md: Dictionary = _lamp_moths[mi]
		var mroot: Node3D = md["root"] as Node3D
		if mroot == null or not mroot.visible:
			continue
		var diff_m := Vector2(mroot.global_position.x - cat_pos.x, mroot.global_position.z - cat_pos.z)
		var d_m := diff_m.length()
		if d_m > 2.85:
			continue
		var align_m := fwd.dot(diff_m.normalized()) if d_m > 0.05 else 1.0
		if align_m < -0.10:
			continue
		var score_m := d_m - maxf(0.0, align_m) * 0.45
		if score_m < best_score:
			best_score = score_m
			best_pos = mroot.global_position
			found = true
	return {"found": found, "pos": best_pos}


func find_feline_interest_target(cat_pos: Vector3, timeline_blend: float) -> Dictionary:
	var is_future := timeline_blend >= 0.5
	var best_pos := Vector3.ZERO
	var best_score := 99.0
	var found := false
	var edge_teeter := false
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip) or ip._broken or not ip.is_active_in_era(is_future):
			continue
		if not ip.is_visible_in_tree():
			continue
		var ip_pos: Vector3 = ip.global_position
		var d: float = Vector2(ip_pos.x - cat_pos.x, ip_pos.z - cat_pos.z).length()
		if d > 2.85 or d < 0.16 or absf(cat_pos.y - ip_pos.y) > 1.35:
			continue
		var score: float = d
		var is_edge: bool = false
		if ip.is_teetering():
			score -= 2.85
			is_edge = true
		elif ip.is_moving_for_chain():
			score -= 2.4
		elif ip.is_near_surface_edge(0.24):
			score -= 1.65
			is_edge = true
		elif (ip.toggle_kind == "drawer" and ip.drawer_open_progress > 0.25) or (ip.toggle_kind == "metronome" and ip._toggled) or (ip.toggle_kind == "globe" and absf(ip._globe_ang_vel) > 0.2):
			score -= 0.95
		elif ip.behavior != InteractiveProp.Behavior.FRAGILE and ip.behavior != InteractiveProp.Behavior.TUMBLE_ROLL:
			score += 0.45
		if score < best_score:
			best_score = score
			best_pos = ip_pos
			edge_teeter = is_edge
			found = true
	if ambient_interactables != null:
		var amb: Dictionary = ambient_interactables.find_nearest_interest(cat_pos, is_future, 2.75)
		if bool(amb.get("found", false)) and float(amb.get("score", 99.0)) < best_score:
			best_score = float(amb["score"])
			best_pos = amb["pos"] as Vector3
			edge_teeter = false
			found = true
	if not is_future:
		for mi in range(_lamp_moths.size()):
			var md: Dictionary = _lamp_moths[mi]
			var mroot: Node3D = md["root"] as Node3D
			if mroot == null or not mroot.visible:
				continue
			var dm: float = Vector2(mroot.global_position.x - cat_pos.x, mroot.global_position.z - cat_pos.z).length()
			if dm > 2.65:
				continue
			var sm: float = dm - (1.1 if float(md.get("dart_timer", 0.0)) > 0.0 else 0.40)
			if sm < best_score:
				best_score = sm
				best_pos = mroot.global_position
				edge_teeter = false
				found = true
	return {"found": found, "pos": best_pos, "edge_teeter": edge_teeter}


func scare_moths_near(world_pos: Vector3, radius: float = 2.0) -> void:
	for mi in range(_lamp_moths.size()):
		var md: Dictionary = _lamp_moths[mi]
		var mroot: Node3D = md["root"] as Node3D
		if mroot == null or not mroot.visible:
			continue
		if Vector2(mroot.global_position.x - world_pos.x, mroot.global_position.z - world_pos.z).length() <= radius:
			md["phase"] = float(md["phase"]) + 1.85
			md["y_amp"] = minf(0.32, float(md["y_amp"]) + 0.14)
			md["rad_x"] = minf(0.92, float(md["rad_x"]) + 0.24)
			md["rad_z"] = minf(0.92, float(md["rad_z"]) + 0.24)
			md["dart_timer"] = 1.15
			md["dart_y"] = 0.72 + randf_range(0.08, 0.30)
			_spawn_dust_puff(mroot.global_position, Color(0.92, 0.84, 0.62, 0.26), 8, 1.1)


func scare_leaves_near(world_pos: Vector3, radius: float = 2.4) -> void:
	for li in range(_drifting_leaves.size()):
		var ld: Dictionary = _drifting_leaves[li]
		var lmesh: MeshInstance3D = ld["mesh"] as MeshInstance3D
		if lmesh == null or not lmesh.is_visible_in_tree():
			continue
		var diff := Vector2(lmesh.position.x - world_pos.x, lmesh.position.z - world_pos.z)
		var d: float = diff.length()
		if d <= radius:
			var push_dir := diff.normalized() if d > 0.01 else Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
			ld["scatter_t"] = 1.15
			ld["scatter_vel"] = push_dir * randf_range(1.65, 2.75)
			ld["scatter_vy"] = randf_range(0.95, 1.65)
			ld["scatter_spin"] = randf_range(5.5, 9.5) * (1.0 if li % 2 == 0 else -1.0)
			_drifting_leaves[li] = ld


func find_scratchable_surface(cat_pos: Vector3, cat_rot_y: float, state: Dictionary, timeline_blend: float) -> Dictionary:
	var surf := detect_surface(cat_pos, "sol" if timeline_blend < 0.5 else "nyx", state)
	if surf == "carpet":
		return {"found": true, "pos": cat_pos + Vector3(sin(cat_rot_y) * 0.35, 0.0, cos(cat_rot_y) * 0.35), "is_wood": false}
	var solids: Array[Dictionary] = get_solid_colliders("sol" if timeline_blend < 0.5 else "nyx", state)
	for col in solids:
		var cx := float(col["x"])
		var cz := float(col["z"])
		var hw := float(col["w"]) * 0.5
		var hd := float(col["d"]) * 0.5
		var max_y := float(col["max_y"])
		if cat_pos.y > max_y + 0.10:
			continue
		var nx := clampf(cat_pos.x, cx - hw, cx + hw)
		var nz := clampf(cat_pos.z, cz - hd, cz + hd)
		var d := Vector2(cat_pos.x - nx, cat_pos.z - nz).length()
		if d <= 0.92:
			return {"found": true, "pos": Vector3(nx, cat_pos.y + 0.16, nz), "is_wood": true}
	return {"found": false, "pos": Vector3.ZERO, "is_wood": false}


func find_rub_surface(cat_pos: Vector3, cat_id: String, state: Dictionary) -> Dictionary:
	var solids: Array[Dictionary] = get_solid_colliders(cat_id, state)
	for col in solids:
		var cx := float(col["x"])
		var cz := float(col["z"])
		var hw := float(col["w"]) * 0.5
		var hd := float(col["d"]) * 0.5
		var max_y := float(col["max_y"])
		if cat_pos.y > max_y - 0.10:
			continue
		var nx := clampf(cat_pos.x, cx - hw, cx + hw)
		var nz := clampf(cat_pos.z, cz - hd, cz + hd)
		var d := Vector2(cat_pos.x - nx, cat_pos.z - nz).length()
		if d <= 0.48:
			return {"found": true, "pos": Vector3(nx, cat_pos.y + 0.25, nz)}
	return {"found": false, "pos": Vector3.ZERO}


func try_paw_interaction(cat_pos: Vector3, cat_rot_y: float, timeline_blend: float, power: float = 1.0) -> Dictionary:
	var is_future := timeline_blend >= 0.5
	# 1) Controlla prima i prop fisici unificati InteractiveProp con cono magnetico frontale generoso (~1.2m)
	var fwd := Vector2(sin(cat_rot_y), cos(cat_rot_y))
	var best_ip: InteractiveProp = null
	var best_ip_score: float = 99.0
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip):
			continue
		if ip.can_interact_with_paw(cat_pos, is_future):
			var d: float = ip.get_paw_distance(cat_pos)
			var to_ip := Vector2(ip.global_position.x - cat_pos.x, ip.global_position.z - cat_pos.z)
			var align := 0.0
			if to_ip.length_squared() > 0.001:
				align = fwd.dot(to_ip.normalized())
			var score: float = d - maxf(0.0, align) * 0.35
			if score < best_ip_score:
				best_ip_score = score
				best_ip = ip

	if best_ip != null:
		var res := best_ip.trigger_paw(cat_pos, cat_rot_y, is_future, power)
		if bool(res.get("handled", false)):
			return res

	if ambient_interactables == null:
		return {"handled": false}
	return ambient_interactables.try_paw_action(cat_pos, cat_rot_y, is_future, power)


func _add_warm_light(
	pos: Vector3,
	color: Color,
	base_energy: float = 2.00,
	light_range: float = 4.6,
	attenuation: float = 1.50,
	cast_shadow: bool = false,
	specular: float = 0.42,
	is_fire: bool = false
) -> OmniLight3D:
	var pl := OmniLight3D.new()
	pl.position = pos
	pl.light_color = color
	var clamped_e := clampf(base_energy, 0.0, 2.85)
	pl.light_energy = clamped_e
	var clamped_spec: float = 0.28 if specular > 0.0 else 0.0
	LightingDirector.calibrate_warm_light(pl, color, is_fire, clamped_spec)
	if clamped_spec > 0.0:
		pl.set_meta(&"is_physical_source", true)
	pl.omni_range = clampf(light_range, 2.4, 10.5)
	pl.omni_attenuation = clampf(attenuation, 1.8, 2.2)
	pl.shadow_enabled = cast_shadow
	if is_fire:
		pl.light_volumetric_fog_energy = 1.9 if MeshKit.is_desktop_forward_plus() else 0.0
	else:
		pl.light_volumetric_fog_energy = 0.65 if (MeshKit.is_desktop_forward_plus() and base_energy >= 1.2) else 0.0
	if cast_shadow:
		pl.shadow_bias = 0.08
		pl.shadow_normal_bias = 1.8
		pl.shadow_blur = 2.5
		pl.shadow_opacity = 0.72
	add_child(pl)
	warm_lights.append(pl)
	warm_light_energies.append(clamped_e)
	warm_light_is_fire.append(is_fire)
	warm_light_base_pos.append(pos)
	return pl


func _add_warm_spot(
	pos: Vector3,
	target: Vector3,
	color: Color,
	base_energy: float = 2.50,
	light_range: float = 6.4,
	spot_angle: float = 64.0,
	attenuation: float = 1.50,
	cast_shadow: bool = true,
	is_fire: bool = false
) -> SpotLight3D:
	var sl := SpotLight3D.new()
	sl.position = pos
	sl.light_color = LightingDirector.PRACTICAL_FIRE_COLOR.lerp(color, 0.18) if is_fire else color
	var clamped_e := clampf(base_energy, 0.0, 3.0)
	sl.light_energy = clamped_e
	LightingDirector.calibrate_warm_light(sl, sl.light_color, is_fire, 0.28)
	sl.set_meta(&"is_physical_source", true)
	sl.spot_range = clampf(light_range, 3.8, 9.6)
	sl.spot_attenuation = clampf(attenuation, 1.8, 2.2)
	sl.spot_angle = clampf(spot_angle, 28.0, 74.0)
	sl.spot_angle_attenuation = 1.35
	sl.shadow_enabled = cast_shadow and MeshKit.is_desktop_forward_plus()
	sl.light_volumetric_fog_energy = (2.4 if is_fire else 1.85) if MeshKit.is_desktop_forward_plus() else 0.0
	if sl.shadow_enabled:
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
	warm_light_is_fire.append(is_fire)
	warm_light_base_pos.append(pos)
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
	var clamped_spec: float = clampf(specular, 0.0, 0.48)
	ml.light_specular = clamped_spec
	if clamped_spec > 0.0:
		ml.set_meta(&"is_physical_source", true)
	ml.omni_range = clampf(light_range, 3.4, 11.0)
	ml.omni_attenuation = clampf(attenuation, 1.8, 2.2)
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
	sl.light_specular = 0.28
	sl.set_meta(&"is_physical_source", true)
	sl.spot_range = clampf(light_range, 5.5, 14.0)
	sl.spot_attenuation = clampf(attenuation, 1.8, 2.2)
	sl.spot_angle = clampf(spot_angle, 24.0, 64.0)
	sl.spot_angle_attenuation = 1.35
	sl.shadow_enabled = cast_shadow and MeshKit.is_desktop_forward_plus()
	sl.light_volumetric_fog_energy = 2.4 if MeshKit.is_desktop_forward_plus() else 0.0
	if sl.shadow_enabled:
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
	_window_light_centers.append(pos + Vector3(0.0, 0.2, 0.0))
	return rig


func _add_painting(pos: Vector3, rot_y: float, size: Vector2, variant: int, tilt_2056: float = 0.16) -> void:
	paintings.append(SceneryKit.add_framed_painting(self, pos, rot_y, size, variant, ageable_materials, tilt_2056))


func _add_plaster_patch(pos: Vector3, rot_y: float, size: Vector2) -> void:
	_ensure_era_roots()
	PostApocKit.add_wall_crack_patch(future_ruin_root, pos, rot_y, size.x, size.y)


func add_contact_shadow(
	parent: Node3D,
	size_xz: Vector2,
	strength: float = 0.54,
	local_pos: Vector3 = Vector3(0.0, 0.005, 0.0)
) -> MeshInstance3D:
	var past_a: float = clampf(maxf(strength, 0.52), 0.52, 0.64)
	var fut_a: float = clampf(maxf(strength + 0.06, 0.58), 0.58, 0.68)
	var use_rect: bool = maxf(size_xz.x, size_xz.y) >= 1.15 and minf(size_xz.x, size_xz.y) >= 0.45
	var mi := MeshKit.contact_shadow(parent, size_xz, local_pos, past_a, use_rect)
	var sm := mi.material_override as StandardMaterial3D
	if sm != null:
		contact_shadow_mats.append({
			"mat": sm,
			"past_alpha": past_a,
			"future_alpha": fut_a,
		})
	return mi


func _add_contact_shadow(size: Vector2, pos: Vector3, alpha: float = 0.54) -> MeshInstance3D:
	var y_val: float = 0.005 if pos.y <= 0.009 else pos.y
	return add_contact_shadow(self, size * 1.10, alpha, Vector3(pos.x, y_val, pos.z))


func _add_room_dust(center: Vector3, extents: Vector3, amount: int = 34) -> void:
	room_dust_rigs.append(SceneryKit.build_dust_particles(self, center, extents, amount, 0.030))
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
	# 3 veli sottili rasoterra (desaturati e discreti: lasciano leggibile il parquet scuro 2056)
	var layers := [
		{"y": 0.14, "scale": Vector2(room_width * 0.88, room_depth * 0.86), "pos": Vector2(0.0, 0.15), "alpha": 0.036, "dir": Vector2(0.88, 0.30), "phase": 0.0},
		{"y": 0.23, "scale": Vector2(room_width * 0.80, room_depth * 0.78), "pos": Vector2(-0.35, -0.25), "alpha": 0.042, "dir": Vector2(-0.65, 0.55), "phase": 1.7},
		{"y": 0.32, "scale": Vector2(room_width * 0.72, room_depth * 0.70), "pos": Vector2(0.30, 0.35), "alpha": 0.032, "dir": Vector2(0.42, -0.78), "phase": 3.4},
	]
	for cfg in layers:
		var sm := ShaderMaterial.new()
		sm.shader = mist_sh
		sm.set_shader_parameter("mist_color", Color(0.13, 0.20, 0.30, 1.0))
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
	for i in range(leaf_spots.size()):
		var spot := leaf_spots[i] as Vector3
		var leaf_cluster := Node3D.new()
		leaf_cluster.position = Vector3(spot.x, 0.004, spot.z)
		dry_leaves_root.add_child(leaf_cluster)
		BotanyKit.create_fallen_leaves(leaf_cluster, Vector3.ZERO, 4, 0.24, "dry", i * 13 + int(spot.x * 7.0))
		ambient_interactables.add_sway_cluster(leaf_cluster, Vector3(spot.x, 0.0, spot.z), 0.38, "leaves", "future")


func _add_lamp_moths_1956(center: Vector3, light_node: Light3D, count: int = 3) -> void:
	# 2-3 micro-falene procedurali attorno alle lampade accese del 1956 (zero allocazioni a runtime, ombre OFF)
	var wing_mat := StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.95, 0.88, 0.72, 0.84)
	wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.32, 0.24, 0.16, 0.90)
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var wing_qm := QuadMesh.new()
	wing_qm.size = Vector2(0.024, 0.017)
	var body_bm := BoxMesh.new()
	body_bm.size = Vector3(0.008, 0.007, 0.018)

	var safe_count: int = clampi(count, 2, 3)
	for i in range(safe_count):
		var mroot := Node3D.new()
		mroot.position = center
		add_child(mroot)

		var bmi := MeshInstance3D.new()
		bmi.mesh = body_bm
		bmi.material_override = body_mat
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mroot.add_child(bmi)

		var wl := Node3D.new()
		wl.position = Vector3(-0.003, 0.002, 0.0)
		mroot.add_child(wl)
		var wl_mi := MeshInstance3D.new()
		wl_mi.mesh = wing_qm
		wl_mi.material_override = wing_mat
		wl_mi.position = Vector3(-0.012, 0.0, 0.0)
		wl_mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		wl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wl.add_child(wl_mi)

		var wr := Node3D.new()
		wr.position = Vector3(0.003, 0.002, 0.0)
		mroot.add_child(wr)
		var wr_mi := MeshInstance3D.new()
		wr_mi.mesh = wing_qm
		wr_mi.material_override = wing_mat
		wr_mi.position = Vector3(0.012, 0.0, 0.0)
		wr_mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		wr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wr.add_child(wr_mi)

		var fi: float = float(i)
		_lamp_moths.append({
			"root": mroot,
			"wing_l": wl,
			"wing_r": wr,
			"center": center,
			"target_center": center,
			"light": light_node,
			"rad_x": 0.24 + fi * 0.075,
			"rad_z": 0.22 + (2.0 - fi) * 0.065,
			"speed": 1.35 + fi * 0.34,
			"phase": fi * 2.18 + center.x * 0.7,
			"y_off": -0.06 + fi * 0.08,
			"y_amp": 0.065 + fi * 0.018,
			"flap_hz": 20.0 + fi * 3.8,
			"dart_timer": 0.0,
			"dart_y": 0.0,
		})


func _add_drifting_leaves_2056(origin: Vector3, drift_dir: Vector3, count: int = 3) -> void:
	# 2-3 foglie secche leggere vicino alle finestre rotte che scivolano ogni tanto con gli spifferi del 2056
	_ensure_era_roots()
	var dir_n := Vector3(drift_dir.x, 0.0, drift_dir.z)
	if dir_n.length_squared() < 0.0001:
		dir_n = Vector3(0.0, 0.0, 1.0)
	else:
		dir_n = dir_n.normalized()
	var perp := Vector3(-dir_n.z, 0.0, dir_n.x)

	var leaf_qm := QuadMesh.new()
	leaf_qm.size = Vector2(0.095, 0.062)
	var tints: Array[Color] = [
		Color(0.36, 0.27, 0.19),
		Color(0.28, 0.24, 0.17),
		Color(0.40, 0.30, 0.20),
	]
	var safe_count: int = clampi(count, 2, 3)
	for i in range(safe_count):
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = tints[i % tints.size()]
		lmat.roughness = 0.92
		lmat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var lmi := MeshInstance3D.new()
		lmi.mesh = leaf_qm
		lmi.material_override = lmat
		lmi.rotation = Vector3(-PI * 0.5, float(i) * 1.15, 0.0)
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var start_p := origin + perp * (float(i) - 1.0) * 0.42 + dir_n * (float(i) * 0.22)
		start_p.y = 0.014
		lmi.position = start_p
		future_ruin_root.add_child(lmi)

		_drifting_leaves.append({
			"mesh": lmi,
			"origin": start_p,
			"dir": dir_n,
			"perp": perp,
			"period": 9.2 + float(i) * 2.4,
			"phase": float(i) * 3.1 + origin.x * 0.4,
			"dist": 0.78 + float(i) * 0.22,
			"base_yaw": float(i) * 1.35,
			"scatter_t": 0.0,
			"scatter_vel": Vector2.ZERO,
			"scatter_vy": 0.0,
			"scatter_spin": 0.0,
		})


func add_reactive_fireflies_2056(positions: Array[Vector3]) -> void:
	_ensure_era_roots()
	var sph := SphereMesh.new()
	sph.radius = 0.020
	sph.height = 0.040
	sph.radial_segments = 6
	sph.rings = 4
	for i in range(positions.size()):
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.68, 0.86, 0.94, 0.0)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var fmi := MeshInstance3D.new()
		fmi.mesh = sph
		fmi.material_override = fmat
		fmi.position = positions[i]
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.visible = false
		future_ruin_root.add_child(fmi)
		_reactive_fireflies_2056.append({
			"mesh": fmi,
			"mat": fmat,
			"base_pos": positions[i],
			"offset": Vector3.ZERO,
			"phase": float(i) * 1.47 + positions[i].x * 0.35,
		})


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
	LightingDirector.update_room_bounces(self, room_id_tag, timeline_blend)

	# FIX CRITICO: scala sempre per warm_f DOPO il clamp del flicker, cosi nel 2056 si spengono a 0.0!
	for i in range(warm_lights.size()):
		var wl := warm_lights[i]
		var base_e := warm_light_energies[i] if i < warm_light_energies.size() else 1.80
		var is_fire := warm_light_is_fire[i] if i < warm_light_is_fire.size() else false
		var phase := float(i) * 1.35
		# Fuoco (camino/stufa): tremolio lento organico +/-8% con due seni lenti; lampade: respiro quasi fermo (+/-2%)
		var flicker := (1.0 + sin(elapsed * 2.15 + phase) * 0.052 + sin(elapsed * 3.65 + phase * 1.7) * 0.028) if is_fire else (1.0 + sin(elapsed * 1.65 + phase) * 0.020)
		var active_e := clampf(base_e * flicker, 0.0, 3.20)
		var user_dim: float = float(wl.get_meta(&"user_dim", 1.0))
		var e := active_e * warm_f * user_dim
		var spark_e: float = float(wl.get_meta(&"spark_energy", 0.0))
		if spark_e > 0.01:
			e = maxf(e, spark_e)
		wl.light_energy = e
		wl.visible = e > 0.005
		# Danza organica del fuoco (±2cm) su camino, stufa e candelabri nel 1956
		if is_fire and i < warm_light_base_pos.size():
			var bpos: Vector3 = warm_light_base_pos[i]
			if warm_f > 0.01:
				var ox := (sin(elapsed * 3.17 + phase) * 0.62 + sin(elapsed * 5.41 + phase * 1.9) * 0.38) * 0.020
				var oy := (cos(elapsed * 4.03 + phase * 0.7) * 0.60 + sin(elapsed * 6.23 + phase) * 0.40) * 0.018
				var oz := (sin(elapsed * 2.71 + phase * 1.4) * 0.58 + cos(elapsed * 4.87 + phase) * 0.42) * 0.020
				wl.position = bpos + Vector3(ox, oy, oz)
			else:
				wl.position = bpos

	# Polline / lucciole lunari 2056 che si scostano dolcemente al passaggio di Nyx (< 1.15m)
	if not _reactive_fireflies_2056.is_empty():
		var show_ff := timeline_blend > 0.42
		var ff_fade := smoothstep(0.42, 0.85, timeline_blend)
		var cat_p: Vector3 = feedback.get("active_cat_pos", Vector3(999.0, 999.0, 999.0)) as Vector3
		var safe_dt := clampf(dt, 0.001, 0.05)
		for fi in range(_reactive_fireflies_2056.size()):
			var fd: Dictionary = _reactive_fireflies_2056[fi]
			var fm := fd.get("mesh") as MeshInstance3D
			var fmat := fd.get("mat") as StandardMaterial3D
			if fm == null:
				continue
			fm.visible = show_ff
			if not show_ff:
				continue
			var fbase: Vector3 = fd["base_pos"] as Vector3
			var foff: Vector3 = fd["offset"] as Vector3
			var fph: float = float(fd["phase"])
			var drift := Vector3(
				sin(elapsed * 0.68 + fph) * 0.16,
				sin(elapsed * 0.94 + fph * 1.4) * 0.11 + 0.03,
				cos(elapsed * 0.56 + fph * 0.9) * 0.15
			)
			var cur_world := fbase + foff + drift
			var delta_cat := cur_world - cat_p
			var dist_cat := delta_cat.length()
			if dist_cat < 1.15 and dist_cat > 0.001:
				var push_dir := delta_cat / dist_cat
				var push_amt := (1.15 - dist_cat) * 0.85
				foff = foff.lerp(push_dir * (0.48 + push_amt), clampf(safe_dt * 3.2, 0.0, 1.0))
			else:
				foff = foff.lerp(Vector3.ZERO, clampf(safe_dt * 1.05, 0.0, 1.0))
			fd["offset"] = foff
			fm.position = fbase + foff + drift
			if fmat != null:
				var pulse := 0.58 + 0.42 * sin(elapsed * 1.85 + fph * 2.1)
				fmat.albedo_color = Color(0.68, 0.86, 0.94, 0.72 * ff_fade * pulse)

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

	for rc in _rug_curls_2056:
		if rc != null:
			rc.visible = not is_past

	# Brezza sincronizzata a raffiche morbide (~7.5s) sui rampicanti appesi in alto nel 2056
	if not is_past:
		var gust_cyc_v := 0.5 + 0.5 * sin(elapsed * 0.84 + 0.7)
		var gust_v := 0.52 + 0.48 * pow(maxf(gust_cyc_v, 0.0001), 2.2)
		for vi in range(_hanging_vines.size()):
			var vn := _hanging_vines[vi]
			if vn != null:
				vn.rotation.z = sin(elapsed * 0.98 + float(vi) * 1.7) * 0.056 * gust_v
				vn.rotation.x = cos(elapsed * 0.76 + float(vi) * 1.2) * 0.022 * gust_v

	# Micro-falene attorno alle lampade accese SOLO nel 1956: se una lampada si spegne, volano verso la luce attiva piu vicina!
	for mi in range(_lamp_moths.size()):
		var md: Dictionary = _lamp_moths[mi]
		var mroot: Node3D = md["root"] as Node3D
		if mroot == null:
			continue
		mroot.visible = is_past
		if not is_past:
			continue
		var lnode: Light3D = md["light"] as Light3D
		var cur_on: bool = (lnode == null or float(lnode.get_meta(&"user_dim", 1.0)) > 0.10)
		var ctr: Vector3 = md["center"] as Vector3
		var tgt_ctr: Vector3 = md.get("target_center", ctr) as Vector3
		if not cur_on:
			var best_pos: Vector3 = tgt_ctr
			var best_light: Light3D = null
			var best_d: float = 999.0
			for wi in range(warm_lights.size()):
				var wl_c: Light3D = warm_lights[wi]
				if wl_c == null or not wl_c.visible or float(wl_c.get_meta(&"user_dim", 1.0)) <= 0.10:
					continue
				if wl_c == lnode:
					continue
				var dc: float = ctr.distance_to(wl_c.position)
				if dc < best_d:
					best_d = dc
					best_pos = wl_c.position
					best_light = wl_c
			for w_ctr in _window_light_centers:
				var dw: float = ctr.distance_to(w_ctr)
				if dw < best_d:
					best_d = dw
					best_pos = w_ctr
					best_light = null
			md["target_center"] = best_pos
			md["light"] = best_light
			tgt_ctr = best_pos
		ctr = ctr.lerp(tgt_ctr, clampf(1.85 * dt, 0.0, 1.0))
		md["center"] = ctr
		var dart_t: float = maxf(0.0, float(md.get("dart_timer", 0.0)) - dt)
		md["dart_timer"] = dart_t
		var dart_lift: float = float(md.get("dart_y", 0.0)) * clampf(dart_t / 0.85, 0.0, 1.0)
		var ph: float = float(md["phase"])
		var spd: float = float(md["speed"]) * (1.8 if dart_t > 0.0 else 1.0)
		var ang: float = elapsed * spd + ph + sin(elapsed * 0.72 + ph) * 0.55
		var rx: float = float(md["rad_x"]) * (0.86 + 0.18 * sin(elapsed * 1.15 + ph * 1.3))
		var rz: float = float(md["rad_z"]) * (0.86 + 0.18 * cos(elapsed * 0.94 + ph))
		var nx: float = ctr.x + cos(ang) * rx
		var nz: float = ctr.z + sin(ang) * rz
		var ny: float = ctr.y + float(md["y_off"]) + sin(elapsed * 2.1 + ph) * float(md["y_amp"]) + dart_lift
		var prev_p: Vector3 = mroot.position
		mroot.position = Vector3(nx, ny, nz)
		var dx: float = nx - prev_p.x
		var dz: float = nz - prev_p.z
		if dx * dx + dz * dz > 0.000001:
			mroot.rotation.y = atan2(dx, dz)
		var flap_mult: float = 2.1 if dart_t > 0.0 else 1.0
		var flap: float = sin(elapsed * float(md["flap_hz"]) * flap_mult + ph) * 0.62
		var wl: Node3D = md["wing_l"] as Node3D
		var wr: Node3D = md["wing_r"] as Node3D
		if wl != null:
			wl.rotation.z = 0.25 + flap
		if wr != null:
			wr.rotation.z = -0.25 - flap
		_lamp_moths[mi] = md

	# Foglie secche leggere che scivolano sul pavimento con gli spifferi SOLO nel 2056 (+ scatter su Agguato!)
	if not is_past:
		for li in range(_drifting_leaves.size()):
			var ld: Dictionary = _drifting_leaves[li]
			var lmesh: MeshInstance3D = ld["mesh"] as MeshInstance3D
			if lmesh == null:
				continue
			var sc_t: float = float(ld.get("scatter_t", 0.0))
			if sc_t > 0.0:
				sc_t = maxf(0.0, sc_t - dt)
				var svel: Vector2 = ld.get("scatter_vel", Vector2.ZERO) as Vector2
				var svy: float = float(ld.get("scatter_vy", 0.0)) - 2.6 * dt
				var sspin: float = float(ld.get("scatter_spin", 0.0))
				lmesh.position.x = clampf(lmesh.position.x + svel.x * dt, -room_width * 0.45, room_width * 0.45)
				lmesh.position.z = clampf(lmesh.position.z + svel.y * dt, -room_depth * 0.45, room_depth * 0.45)
				lmesh.position.y = maxf(0.014, lmesh.position.y + svy * dt)
				lmesh.rotation.y += sspin * dt
				lmesh.rotation.x = -PI * 0.5 + sin(sc_t * 11.0) * 0.45
				svel *= exp(-2.4 * dt)
				ld["scatter_t"] = sc_t
				ld["scatter_vel"] = svel
				ld["scatter_vy"] = svy
				if sc_t <= 0.001:
					ld["origin"] = Vector3(lmesh.position.x, 0.014, lmesh.position.z)
				_drifting_leaves[li] = ld
				continue
			var period: float = float(ld["period"])
			var cyc: float = fmod(elapsed + float(ld["phase"]), period)
			var orig: Vector3 = ld["origin"] as Vector3
			var dvec: Vector3 = ld["dir"] as Vector3
			var pvec: Vector3 = ld["perp"] as Vector3
			var dist: float = float(ld["dist"])
			var byaw: float = float(ld["base_yaw"])
			if cyc < 2.6:
				var u: float = smoothstep(0.0, 2.6, cyc)
				var lift: float = sin(u * PI) * 0.042
				var sway: float = sin(u * TAU * 1.5 + byaw) * 0.14
				lmesh.position = orig + dvec * (u * dist) + pvec * sway + Vector3(0.0, lift, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5 + sin(u * TAU) * 0.22, byaw + u * 2.4, sin(u * PI) * 0.18)
			elif cyc < 6.4:
				var tremble: float = sin(elapsed * 3.2 + byaw) * 0.025
				lmesh.position = orig + dvec * dist + Vector3(0.0, 0.0, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5, byaw + 2.4 + tremble, 0.0)
			else:
				var u_back: float = smoothstep(6.4, period, cyc)
				var lift_b: float = sin(u_back * PI) * 0.020
				lmesh.position = orig + dvec * ((1.0 - u_back) * dist) + pvec * (sin(u_back * PI) * 0.09) + Vector3(0.0, lift_b, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5, byaw + (1.0 - u_back) * 2.4, 0.0)

	var cat_pos: Vector3 = feedback.get("active_cat_pos", Vector3.ZERO) as Vector3
	var cat_speed: float = float(feedback.get("active_cat_speed", 0.0))
	var cat_grounded: bool = bool(feedback.get("active_cat_grounded", true))
	var just_landed: bool = bool(feedback.get("just_landed", false))
	var speed_delta: float = absf(cat_speed - _prev_cat_speed_r) if _prev_cat_valid_r else 0.0
	var cat_move_dir := Vector2(cat_pos.x - _prev_cat_pos_r.x, cat_pos.z - _prev_cat_pos_r.z)
	if cat_move_dir.length_squared() > 0.00001:
		cat_move_dir = cat_move_dir.normalized()
	_prev_cat_pos_r = cat_pos
	_prev_cat_speed_r = cat_speed
	_prev_cat_valid_r = true

	# Scia d'aria su fiamme candele (1956)
	for fi in range(_reactive_flames.size()):
		var fl: Dictionary = _reactive_flames[fi]
		var fnode := fl.get("node") as Node3D
		if fnode == null or not is_instance_valid(fnode):
			continue
		var boost_t: float = maxf(0.0, float(fl.get("boost_t", 0.0)) - dt)
		var tx: float = lerpf(float(fl.get("tilt_x", 0.0)), 0.0, clampf(4.6 * dt, 0.0, 1.0))
		var tz: float = lerpf(float(fl.get("tilt_z", 0.0)), 0.0, clampf(4.6 * dt, 0.0, 1.0))
		if is_past and fnode.is_visible_in_tree() and (cat_speed > 2.0 or not cat_grounded):
			var fg: Vector3 = fnode.global_position
			var diff_f := Vector2(fg.x - cat_pos.x, fg.z - cat_pos.z)
			if diff_f.length() < 1.12 and absf(fg.y - cat_pos.y) < 1.45:
				var push_f := cat_move_dir if cat_move_dir.length_squared() > 0.1 else (diff_f.normalized() if diff_f.length_squared() > 0.001 else Vector2(1.0, 0.0))
				tx = clampf(push_f.y * 0.44, -0.48, 0.48)
				tz = clampf(-push_f.x * 0.44, -0.48, 0.48)
				boost_t = 0.50
		var base_rot: Vector3 = fl.get("base_rot", Vector3.ZERO) as Vector3
		fnode.rotation.x = base_rot.x + tx
		fnode.rotation.z = base_rot.z + tz
		var flight := fl.get("light") as Light3D
		if flight != null and is_instance_valid(flight) and is_past and boost_t > 0.01:
			var jitter: float = 0.14 * (boost_t / 0.50) * (0.5 + 0.5 * sin(elapsed * 26.0 + float(fi)))
			flight.light_energy = minf(3.0, flight.light_energy + jitter)
		fl["tilt_x"] = tx
		fl["tilt_z"] = tz
		fl["boost_t"] = boost_t
		_reactive_flames[fi] = fl

	# Reazione tattile sicura su tappeti & tovaglie: ZERO scaling e ZERO spostamento X/Z
	# Solo soffio di polvere leggero (4 particelle alpha <= 0.25) + lieve sussulto Y del lembo libero (<= 1.2 cm)
	var dash_or_land: bool = just_landed or speed_delta > 0.55 or (cat_grounded and cat_speed > 3.10)
	for ri in range(_reactive_fabrics.size()):
		var fab: Dictionary = _reactive_fabrics[ri]
		var mnode := fab.get("node") as Node3D
		if mnode == null or not is_instance_valid(mnode) or not mnode.is_visible_in_tree():
			continue
		var cd: float = maxf(0.0, float(fab.get("cd", 0.0)) - dt)
		var rtimer: float = float(fab.get("timer", 0.0))
		var rdur: float = float(fab.get("dur", 0.24))
		var half: Vector2 = fab.get("half", Vector2(1.4, 1.0)) as Vector2
		var is_cloth: bool = bool(fab.get("is_cloth", false))
		var curl_node := fab.get("curl_node") as Node3D
		var curl_base_y: float = float(fab.get("curl_base_y", 0.0))
		if dash_or_land and cd <= 0.0 and rtimer <= 0.0:
			var mg: Vector3 = mnode.global_position
			if absf(cat_pos.y - mg.y) < (0.42 if is_cloth else 0.34):
				var rel := Vector2(cat_pos.x - mg.x, cat_pos.z - mg.z)
				var ry: float = -mnode.global_rotation.y
				var lx: float = rel.x * cos(ry) - rel.y * sin(ry)
				var lz: float = rel.x * sin(ry) + rel.y * cos(ry)
				if absf(lx) <= half.x and absf(lz) <= half.y:
					rtimer = rdur
					cd = 0.36
					_spawn_dust_ripple_puff(Vector3(cat_pos.x, mg.y + 0.02, cat_pos.z))
		if rtimer > 0.0:
			rtimer = maxf(0.0, rtimer - dt)
			if curl_node != null and is_instance_valid(curl_node) and curl_node.visible:
				var u: float = 1.0 - (rtimer / maxf(0.01, rdur))
				var env: float = 1.0 - u
				var wave: float = absf(sin(u * PI * 1.5)) * env
				curl_node.position.y = curl_base_y + wave * 0.012
				if rtimer <= 0.0:
					curl_node.position.y = curl_base_y
		elif curl_node != null and is_instance_valid(curl_node):
			curl_node.position.y = curl_base_y
		fab["timer"] = rtimer
		fab["cd"] = cd
		_reactive_fabrics[ri] = fab

	# Scia vorticosa di granelli luminosi (6-8 particelle) attraversando i fasci di luce finestra
	_dust_wake_cd = maxf(0.0, _dust_wake_cd - dt)
	if _dust_wake_cd <= 0.0 and (cat_speed > 0.55 or not cat_grounded or just_landed) and cat_pos.y >= 0.0 and cat_pos.y <= 2.35:
		for w_rig in window_rigs:
			var w_root := w_rig.get("root") as Node3D
			if w_root == null or not is_instance_valid(w_root):
				continue
			var orig_w: Vector3 = w_root.to_global(w_rig.get("shaft_origin_local", Vector3.ZERO) as Vector3)
			var pool_w: Vector3 = w_root.to_global(w_rig.get("pool_local", Vector3(0.0, -2.5, 3.0)) as Vector3)
			var seg: Vector3 = pool_w - orig_w
			var seg_len_sq: float = maxf(0.01, seg.length_squared())
			var proj_t: float = clampf((cat_pos + Vector3(0.0, 0.22, 0.0) - orig_w).dot(seg) / seg_len_sq, 0.12, 1.0)
			var closest: Vector3 = orig_w + seg * proj_t
			var beam_dist_xz: float = Vector2(cat_pos.x - closest.x, cat_pos.z - closest.z).length()
			if beam_dist_xz < 1.05 and absf((cat_pos.y + 0.20) - closest.y) < 1.15:
				_dust_wake_cd = 0.28
				_spawn_light_shaft_dust_wake(cat_pos + Vector3(0.0, 0.26, 0.0), cat_move_dir, is_past)
				break

	# Aggiorna interazioni fisiche ambientali dei gatti (spinte, felci, fogli, pozzanghere)
	if ambient_interactables != null:
		ambient_interactables.step(dt, cat_pos, cat_speed, cat_grounded, not is_past, room_width, room_depth)
		var snd_hit: Dictionary = ambient_interactables.consume_recent_sound()
		if bool(snd_hit.get("active", false)):
			loud_sound_emitted.emit(snd_hit.get("pos", cat_pos) as Vector3, false)

	# Aggiorna prop fisici unificati InteractiveProp + propagazione d'urto a catena "Domino Felino" (max 5 rimbalzi)
	var half_w: float = room_width * 0.5
	var half_d: float = room_depth * 0.5
	var fut_now: bool = not is_past
	_last_era_is_future = fut_now
	for bi in range(cat_boxes.size()):
		var b: Dictionary = cat_boxes[bi]
		if float(b.get("cooldown", 0.0)) > 0.0:
			b["cooldown"] = maxf(0.0, float(b["cooldown"]) - dt)
		var b_era: String = String(b.get("era_mode", "both"))
		var b_root: Node3D = b.get("root") as Node3D
		if b_root != null and b_era != "both":
			b_root.visible = (b_era == "past" and is_past) or (b_era == "future" and fut_now)
		var b_moss: Node3D = b.get("moss_2056") as Node3D
		if b_moss != null:
			b_moss.visible = bool(b.get("tipped", false)) and fut_now
	for ip in interactive_props:
		if ip != null and is_instance_valid(ip):
			ip.step_prop(dt, cat_pos, cat_speed, fut_now, half_w, half_d)

	var n_ip: int = interactive_props.size()
	for i in range(n_ip):
		var a: InteractiveProp = interactive_props[i]
		if a == null or not is_instance_valid(a) or not a.is_moving_for_chain() or a.chain_depth >= 5:
			continue
		var a_pos: Vector3 = a.global_position
		var a_mass: float = a.get_mass_value()
		for j in range(n_ip):
			if i == j:
				continue
			var b: InteractiveProp = interactive_props[j]
			if b == null or not is_instance_valid(b) or b._broken or b._hit_cd > 0.0 or not b.is_active_in_era(fut_now):
				continue
			if b.behavior != InteractiveProp.Behavior.FRAGILE and b.behavior != InteractiveProp.Behavior.TUMBLE_ROLL and not (b.behavior == InteractiveProp.Behavior.SOFT_CAT and b.stain_kind == "flour"):
				continue
			var b_pos: Vector3 = b.global_position
			var dy: float = absf(a_pos.y - b_pos.y)
			if dy > (0.48 if a._falling else 0.30):
				continue
			var diff_xz := Vector2(b_pos.x - a_pos.x, b_pos.z - a_pos.z)
			var sum_r: float = a.collision_radius + b.collision_radius
			var dist_sq: float = diff_xz.length_squared()
			if dist_sq < sum_r * sum_r and dist_sq > 0.0001:
				var hit_dir: Vector2 = diff_xz.normalized()
				var rel_spd: float = maxf(a._vel_xz.dot(hit_dir), a._vel_xz.length() * 0.65)
				if a._falling:
					rel_spd = maxf(rel_spd, 1.85)
				if rel_spd < 0.25:
					continue
				var b_mass: float = b.get_mass_value()
				var transfer: float = clampf((a_mass / (a_mass + b_mass)) * 1.45, 0.45, 1.30)
				b.apply_chain_impulse(hit_dir * rel_spd * transfer, a.chain_depth, fut_now)
				a._vel_xz *= 0.48
				a._hit_cd = 0.14
				break

	for hi in range(lamp_halos.size()):
		var h := lamp_halos[hi]
		var h_mesh := h.get("mesh") as MeshInstance3D
		var h_mat := h.get("mat") as StandardMaterial3D
		if h_mesh != null and h_mat != null:
			var h_col: Color = h.get("color", Color(0.96, 0.74, 0.42)) as Color
			var base_a := float(h.get("base_alpha", 0.17))
			var pulse := 0.94 + 0.06 * sin(elapsed * 3.1 + float(hi) * 1.4)
			var h_dim: float = float(h_mesh.get_meta(&"user_dim", 1.0))
			var a := base_a * pulse * warm_f * h_dim
			h_mat.albedo_color = Color(h_col.r, h_col.g, h_col.b, a)
			h_mesh.visible = a > 0.004

	var sh_tint := Color(0.051, 0.067, 0.094).lerp(Color(0.032, 0.044, 0.072), timeline_blend)
	for entry in contact_shadow_mats:
		var sm := entry.get("mat") as StandardMaterial3D
		if sm != null:
			var pa: float = float(entry.get("past_alpha", 0.54))
			var fa: float = float(entry.get("future_alpha", 0.62))
			sm.albedo_color = Color(sh_tint.r, sh_tint.g, sh_tint.b, lerpf(pa, fa, timeline_blend))

	for dr in room_dust_rigs:
		SceneryKit.update_dust_particles(dr, timeline_blend)

	var lightning_flash: float = clampf(float(feedback.get("lightning_flash", 0.0)), 0.0, 1.0)
	var window_mood: Dictionary = feedback.get("window_mood", {}) as Dictionary
	var vol_fog_on: bool = bool(feedback.get("volumetric_fog_active", false))
	for w_rig in window_rigs:
		SceneryKit.update_window(w_rig, timeline_blend, elapsed, lightning_flash, window_mood, vol_fog_on)

	var paint_era_flag: int = 0 if is_past else 1
	var swap_painting_tex: bool = paint_era_flag != _last_painting_tex_is_future
	if swap_painting_tex:
		_last_painting_tex_is_future = paint_era_flag
	for p_rig in paintings:
		var pr: Node3D = p_rig["root"]
		var cat_tilt: float = float(pr.get_meta(&"cat_tilt_z", 0.0))
		var raw_t: float = float(p_rig["tilt_2056"])
		# Inclinazione naturale 2-6 gradi nel 2056 (0.035..0.105 rad) senza angoli da fumetto
		var nat_sign: float = -1.0 if raw_t < 0.0 else 1.0
		var nat_tilt: float = nat_sign * clampf(absf(raw_t) * 0.62, 0.038, 0.104)
		var target_tilt: float = (0.0 if is_past else nat_tilt) + cat_tilt
		pr.rotation.z = lerpf(pr.rotation.z, target_tilt, clampf(4.5 * dt, 0.0, 1.0))
		if swap_painting_tex:
			var cmi := p_rig.get("canvas_mesh") as MeshInstance3D
			var cmat: Material = cmi.material_override if cmi != null else (p_rig.get("canvas_mat") as Material)
			var tex := ProcTextures.painting_tex(int(p_rig["variant"]), not is_past)
			MeshKit.set_surface_albedo_tex(cmat, tex)

	for cw_entry in _cobwebs_base_2056:
		var cw_node := cw_entry.get("node") as Node3D
		if cw_node == null:
			continue
		cw_node.visible = not is_past
		if not is_past:
			var base_z: float = float(cw_entry.get("base_rot_z", 0.0))
			var ph: float = float(cw_entry.get("phase", 0.0))
			cw_node.rotation.z = base_z + sin(elapsed * 1.45 + ph) * 0.022 + sin(elapsed * 3.1 + ph * 0.7) * 0.008

	if not exit_door_rig.is_empty():
		MeshKit.update_exit_door(exit_door_rig, bool(state.get("door_unlocked", false)), dt)
	if not return_door_rig.is_empty():
		MeshKit.update_exit_door(return_door_rig, true, dt)

	if era_props != null:
		era_props.update_props(timeline_blend, elapsed, dt, cat_pos)


func _spawn_light_shaft_dust_wake(pos: Vector3, move_dir: Vector2, is_past: bool) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 7
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 0.72
	p.randomness = 0.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	var dir_v := Vector3(-move_dir.x * 0.32, 0.85, -move_dir.y * 0.32) if move_dir.length_squared() > 0.05 else Vector3(0.0, 1.0, 0.0)
	p.direction = dir_v.normalized()
	p.spread = 58.0
	p.gravity = Vector3(0.0, 0.14, 0.0)
	p.initial_velocity_min = 0.14
	p.initial_velocity_max = 0.30
	p.tangential_accel_min = 0.18
	p.tangential_accel_max = 0.42
	p.damping_min = 0.28
	p.damping_max = 0.45
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.05
	var grad := Gradient.new()
	var mote_col := Color(0.98, 0.84, 0.54) if is_past else Color(0.74, 0.88, 1.0)
	grad.offsets = PackedFloat32Array([0.0, 0.20, 0.70, 1.0])
	grad.colors = PackedColorArray([
		Color(mote_col.r, mote_col.g, mote_col.b, 0.0),
		Color(mote_col.r, mote_col.g, mote_col.b, 0.34),
		Color(mote_col.r, mote_col.g, mote_col.b, 0.18),
		Color(mote_col.r, mote_col.g, mote_col.b, 0.0),
	])
	p.color_ramp = grad
	var qm := QuadMesh.new()
	qm.size = Vector2(0.036, 0.036)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(1.65)
	tw.tween_callback(p.queue_free)


func _add_cobweb(_pos: Vector3, _rot_y: float) -> void:
	# Niente ragnatele geometriche a bersaglio nel 2056.
	pass
