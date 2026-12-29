class_name RoomBase
extends Node3D

## Classe base per tutte e 4 le stanze diorama di Nyx & Sol.
## Gestisce luci locali calibrate (spente a 0.0 nel 2056), ombre di contatto morbide,
## foglie secche discrete nel 2056, pulviscolo CPUParticles3D e materiali invecchiabili.

signal camera_shake_requested(intensity: float, duration: float)
signal fragile_shattered()

var room_width: float = 12.6
var room_depth: float = 10.4
var spawn_sol: Vector3 = Vector3(-1.2, 0.0, 2.4)
var spawn_nyx: Vector3 = Vector3(2.0, 0.0, 2.4)
var exit_door_pos: Vector3 = Vector3(0.0, 0.0, -4.5)

var ageable_materials: Array[Dictionary] = []
var warm_lights: Array[Light3D] = []
var warm_light_energies: Array[float] = []
var warm_light_is_fire: Array[bool] = []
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
var _puzzle_signifiers: Array[Dictionary] = []
var shell_mats: Dictionary = {}
var exit_door_rig: Dictionary = {}
var era_props: EraProps
var interactive_props: Array[InteractiveProp] = []
var room_id_tag: String = ""
var _lamp_moths: Array[Dictionary] = []
var _drifting_leaves: Array[Dictionary] = []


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
	tint: Color = Color(0.84, 0.76, 0.62, 0.34),
	amount: int = 11,
	life: float = 2.4
) -> void:
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.explosiveness = 0.72
	p.amount = clampi(amount, 8, 12)
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3(0.0, 0.85, 0.0)
	p.spread = 68.0
	p.gravity = Vector3(0.0, 0.03, 0.0)
	p.initial_velocity_min = 0.06
	p.initial_velocity_max = 0.18
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.08
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	p.mesh = qm
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.18, Color(1.0, 1.0, 1.0, 0.90))
	grad.add_point(0.58, Color(1.0, 1.0, 1.0, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = grad
	var m := StandardMaterial3D.new()
	m.albedo_texture = MeshKit.get_radial_shadow_texture()
	m.albedo_color = Color(clampf(tint.r, 0.0, 0.92), clampf(tint.g, 0.0, 0.88), clampf(tint.b, 0.0, 0.86), clampf(tint.a, 0.10, 0.32))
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
	cleanup.tween_interval(life + 0.35)
	cleanup.tween_callback(p.queue_free)


func _request_camera_shake(intensity: float = 0.08, duration: float = 0.16, haptic_ms: int = 0) -> void:
	camera_shake_requested.emit(intensity, duration)
	if haptic_ms > 0:
		AudioEngine.trigger_haptic(haptic_ms)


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


func get_comfort_spots() -> Array[Dictionary]:
	return []


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if not bool(state.get("door_unlocked", false)):
		return false
	return Vector2(pos.x - exit_door_pos.x, pos.z - exit_door_pos.z).length() < 1.18


func _register_interactive_prop(prop: InteractiveProp) -> InteractiveProp:
	if prop == null:
		return null
	if not interactive_props.has(prop):
		interactive_props.append(prop)
		if not prop.shake_requested.is_connected(_on_prop_shake_requested):
			prop.shake_requested.connect(_on_prop_shake_requested)
		if not prop.fragile_shattered.is_connected(_on_prop_fragile_shattered):
			prop.fragile_shattered.connect(_on_prop_fragile_shattered)
		if not prop.prop_state_changed.is_connected(_on_prop_state_changed):
			prop.prop_state_changed.connect(_on_prop_state_changed)
	return prop


func _on_prop_state_changed(link_id: String, record: Dictionary) -> void:
	if link_id.is_empty():
		return
	var rid: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	GameState.set_prop_trace(rid, link_id, record)


func apply_saved_prop_traces(is_future: bool) -> void:
	var rid: String = room_id_tag if not room_id_tag.is_empty() else GameState.get_room_id()
	var saved: Dictionary = GameState.get_room_prop_traces(rid)
	if saved.is_empty():
		return
	for ip in interactive_props:
		if ip == null or not is_instance_valid(ip) or ip.prop_link_id.is_empty():
			continue
		if saved.has(ip.prop_link_id):
			var rec: Variant = saved.get(ip.prop_link_id, {})
			if rec is Dictionary:
				ip.apply_trace_record(rec as Dictionary, is_future)


func _on_prop_shake_requested(intensity: float, duration: float) -> void:
	_request_camera_shake(intensity, duration, 0)


func _on_prop_fragile_shattered() -> void:
	fragile_shattered.emit()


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


func try_paw_interaction(cat_pos: Vector3, cat_rot_y: float, timeline_blend: float) -> Dictionary:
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
			# Favorisce bersagli davanti al gatto (riduce la distanza percepita fino a 0.35m)
			var score: float = d - maxf(0.0, align) * 0.35
			if score < best_ip_score:
				best_ip_score = score
				best_ip = ip

	if best_ip != null:
		var res := best_ip.trigger_paw(cat_pos, cat_rot_y, is_future)
		if bool(res.get("handled", false)):
			return res

	if ambient_interactables == null:
		return {"handled": false}
	return ambient_interactables.try_paw_action(cat_pos, cat_rot_y, is_future)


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
	warm_light_is_fire.append(is_fire)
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
	warm_light_is_fire.append(is_fire)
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
			"light": light_node,
			"rad_x": 0.24 + fi * 0.075,
			"rad_z": 0.22 + (2.0 - fi) * 0.065,
			"speed": 1.35 + fi * 0.34,
			"phase": fi * 2.18 + center.x * 0.7,
			"y_off": -0.06 + fi * 0.08,
			"y_amp": 0.065 + fi * 0.018,
			"flap_hz": 20.0 + fi * 3.8,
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

	# Micro-falene attorno alle lampade accese SOLO nel 1956 (zero allocazioni)
	for mi in range(_lamp_moths.size()):
		var md: Dictionary = _lamp_moths[mi]
		var mroot: Node3D = md["root"] as Node3D
		if mroot == null:
			continue
		var lnode: Light3D = md["light"] as Light3D
		var lamp_on: bool = is_past and (lnode == null or float(lnode.get_meta(&"user_dim", 1.0)) > 0.10)
		mroot.visible = lamp_on
		if not lamp_on:
			continue
		var ph: float = float(md["phase"])
		var spd: float = float(md["speed"])
		var ang: float = elapsed * spd + ph + sin(elapsed * 0.72 + ph) * 0.55
		var rx: float = float(md["rad_x"]) * (0.86 + 0.18 * sin(elapsed * 1.15 + ph * 1.3))
		var rz: float = float(md["rad_z"]) * (0.86 + 0.18 * cos(elapsed * 0.94 + ph))
		var ctr: Vector3 = md["center"] as Vector3
		var nx: float = ctr.x + cos(ang) * rx
		var nz: float = ctr.z + sin(ang) * rz
		var ny: float = ctr.y + float(md["y_off"]) + sin(elapsed * 2.1 + ph) * float(md["y_amp"])
		var prev_p: Vector3 = mroot.position
		mroot.position = Vector3(nx, ny, nz)
		var dx: float = nx - prev_p.x
		var dz: float = nz - prev_p.z
		if dx * dx + dz * dz > 0.000001:
			mroot.rotation.y = atan2(dx, dz)
		var flap: float = sin(elapsed * float(md["flap_hz"]) + ph) * 0.62
		var wl: Node3D = md["wing_l"] as Node3D
		var wr: Node3D = md["wing_r"] as Node3D
		if wl != null:
			wl.rotation.z = 0.25 + flap
		if wr != null:
			wr.rotation.z = -0.25 - flap

	# Foglie secche leggere che scivolano sul pavimento con gli spifferi SOLO nel 2056
	if not is_past:
		for li in range(_drifting_leaves.size()):
			var ld: Dictionary = _drifting_leaves[li]
			var lmesh: MeshInstance3D = ld["mesh"] as MeshInstance3D
			if lmesh == null:
				continue
			var period: float = float(ld["period"])
			var cyc: float = fmod(elapsed + float(ld["phase"]), period)
			var orig: Vector3 = ld["origin"] as Vector3
			var dvec: Vector3 = ld["dir"] as Vector3
			var pvec: Vector3 = ld["perp"] as Vector3
			var dist: float = float(ld["dist"])
			var byaw: float = float(ld["base_yaw"])
			if cyc < 2.6:
				# Folata: la foglia scivola dolcemente e si solleva di pochi centimetri
				var u: float = smoothstep(0.0, 2.6, cyc)
				var lift: float = sin(u * PI) * 0.042
				var sway: float = sin(u * TAU * 1.5 + byaw) * 0.14
				lmesh.position = orig + dvec * (u * dist) + pvec * sway + Vector3(0.0, lift, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5 + sin(u * TAU) * 0.22, byaw + u * 2.4, sin(u * PI) * 0.18)
			elif cyc < 6.4:
				# Posa a terra con lieve fremito
				var tremble: float = sin(elapsed * 3.2 + byaw) * 0.025
				lmesh.position = orig + dvec * dist + Vector3(0.0, 0.0, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5, byaw + 2.4 + tremble, 0.0)
			else:
				# Ritorno morbido verso la corrente vicino alla finestra
				var u_back: float = smoothstep(6.4, period, cyc)
				var lift_b: float = sin(u_back * PI) * 0.020
				lmesh.position = orig + dvec * ((1.0 - u_back) * dist) + pvec * (sin(u_back * PI) * 0.09) + Vector3(0.0, lift_b, 0.0)
				lmesh.rotation = Vector3(-PI * 0.5, byaw + (1.0 - u_back) * 2.4, 0.0)

	var cat_pos: Vector3 = feedback.get("active_cat_pos", Vector3.ZERO) as Vector3
	var cat_speed: float = float(feedback.get("active_cat_speed", 0.0))
	var cat_grounded: bool = bool(feedback.get("active_cat_grounded", true))

	# Aggiorna interazioni fisiche ambientali dei gatti (spinte, felci, fogli, pozzanghere)
	if ambient_interactables != null:
		ambient_interactables.step(dt, cat_pos, cat_speed, cat_grounded, not is_past, room_width, room_depth)

	# Aggiorna prop fisici unificati InteractiveProp
	var half_w: float = room_width * 0.5
	var half_d: float = room_depth * 0.5
	for ip in interactive_props:
		if ip != null and is_instance_valid(ip):
			ip.step_prop(dt, cat_pos, cat_speed, not is_past, half_w, half_d)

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

	var sh_tint := Color(0.042, 0.020, 0.016).lerp(Color(0.014, 0.024, 0.062), timeline_blend)
	for entry in contact_shadow_mats:
		var sm := entry.get("mat") as StandardMaterial3D
		if sm != null:
			sm.albedo_color = Color(sh_tint.r, sh_tint.g, sh_tint.b, float(entry.get("alpha", 0.58)))

	for dr in room_dust_rigs:
		SceneryKit.update_dust_particles(dr, timeline_blend)

	var lightning_flash: float = clampf(float(feedback.get("lightning_flash", 0.0)), 0.0, 1.0)
	var window_mood: Dictionary = feedback.get("window_mood", {}) as Dictionary
	for w_rig in window_rigs:
		SceneryKit.update_window(w_rig, timeline_blend, elapsed, lightning_flash, window_mood)

	for p_rig in paintings:
		var pr: Node3D = p_rig["root"]
		var cat_tilt: float = float(pr.get_meta(&"cat_tilt_z", 0.0))
		var target_tilt: float = (0.0 if is_past else float(p_rig["tilt_2056"])) + cat_tilt
		pr.rotation.z = lerpf(pr.rotation.z, target_tilt, clampf(4.5 * dt, 0.0, 1.0))
		var cmi := p_rig.get("canvas_mesh") as MeshInstance3D
		var cmat: Material = cmi.material_override if cmi != null else (p_rig.get("canvas_mat") as Material)
		var tex := ProcTextures.painting_tex(int(p_rig["variant"]), not is_past)
		MeshKit.set_surface_albedo_tex(cmat, tex)

	if not exit_door_rig.is_empty():
		MeshKit.update_exit_door(exit_door_rig, bool(state.get("door_unlocked", false)), dt)

	if era_props != null:
		era_props.update_props(timeline_blend, elapsed, dt, cat_pos)


func _add_cobweb(_pos: Vector3, _rot_y: float) -> void:
	# Niente ragnatele geometriche a bersaglio nel 2056.
	pass
