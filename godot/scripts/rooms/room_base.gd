class_name RoomBase
extends Node3D

## Classe base per tutte e 4 le stanze diorama di Nyx & Sol.
## Gestisce luci locali calibrate (attenuazione 1.6, niente muri bruciati), materiali invecchiabili e ragnatele.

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
var exit_door_rig: Dictionary = {}
var era_props: EraProps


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


func _add_warm_light(pos: Vector3, color: Color, base_energy: float = 1.10, light_range: float = 5.4) -> OmniLight3D:
	var pl := OmniLight3D.new()
	pl.position = pos
	pl.light_color = color
	pl.light_energy = base_energy
	pl.light_specular = 0.0
	# Pozzanghere di luce calde, morbide e raccolte: guidano l'occhio lasciando gli angoli in penombra!
	pl.omni_range = clampf(light_range * 0.70, 4.0, 5.8)
	pl.omni_attenuation = 1.85
	add_child(pl)
	warm_lights.append(pl)
	warm_light_energies.append(base_energy)
	return pl


func _add_moon_light(pos: Vector3, color: Color, base_energy: float = 0.90, light_range: float = 7.8) -> OmniLight3D:
	var ml := OmniLight3D.new()
	ml.position = pos
	ml.light_color = color
	ml.light_energy = 0.0
	ml.light_specular = 0.0
	# Penombra blu-ardesia leggibile senza bruciare il pavimento
	ml.omni_range = clampf(light_range * 0.68, 5.6, 8.6)
	ml.omni_attenuation = 1.65
	add_child(ml)
	moon_lights.append(ml)
	moon_light_energies.append(base_energy * 0.92)
	return ml


func _add_lamp_halo(pos: Vector3, color: Color, radius: float = 0.48, intensity: float = 0.075) -> void:
	lamp_halos.append(SceneryKit.add_lamp_halo(self, pos, color, radius, intensity))


func _add_window(pos: Vector3, rot_y: float, width: float, height: float, opts: Dictionary = {}) -> Dictionary:
	var rig := SceneryKit.build_recessed_window(self, pos, rot_y, width, height, ageable_materials, opts)
	window_rigs.append(rig)
	return rig


func _add_painting(pos: Vector3, rot_y: float, size: Vector2, variant: int, tilt_2056: float = 0.16) -> void:
	paintings.append(SceneryKit.add_framed_painting(self, pos, rot_y, size, variant, ageable_materials, tilt_2056))


func _add_plaster_patch(pos: Vector3, rot_y: float, size: Vector2) -> void:
	plaster_patches.append(SceneryKit.add_plaster_patch(self, pos, rot_y, size))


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
	var warm_f := maxf(0.0, 1.0 - timeline_blend * 1.35)
	var moon_f := smoothstep(0.10, 0.90, timeline_blend)

	for i in range(warm_lights.size()):
		var wl := warm_lights[i]
		var base_e := warm_light_energies[i] if i < warm_light_energies.size() else 1.5
		var e := base_e * warm_f * (1.0 + sin(elapsed * 4.2 + float(i) * 1.3) * 0.045)
		e = clampf(e, 0.0, 1.65)
		wl.light_energy = e
		wl.visible = e > 0.005
	for h in lamp_halos:
		var hmi: MeshInstance3D = h["mesh"]
		var hmat: ShaderMaterial = h["mat"]
		var hbase: float = float(h["base_intensity"])
		hmi.visible = warm_f > 0.01
		if hmi.visible:
			hmat.set_shader_parameter("intensity", hbase * warm_f)
		else:
			hmat.set_shader_parameter("intensity", 0.0)
	for j in range(moon_lights.size()):
		var ml := moon_lights[j]
		var base_me := moon_light_energies[j] if j < moon_light_energies.size() else 1.55
		var me := base_me * moon_f
		ml.light_energy = me
		ml.visible = me > 0.005
	for cw in cobwebs:
		cw.visible = moon_f > 0.01
		var cm := cw.material_override as StandardMaterial3D
		if cm != null:
			cm.albedo_color.a = moon_f * 0.34
	for pp in plaster_patches:
		pp.visible = moon_f > 0.01
		var pm := pp.material_override as StandardMaterial3D
		if pm != null:
			pm.albedo_color.a = moon_f * 0.72
	for w_rig in window_rigs:
		SceneryKit.update_window(w_rig, timeline_blend, elapsed)
	for p_rig in paintings:
		var pr: Node3D = p_rig["root"]
		var target_tilt: float = 0.0 if is_past else float(p_rig["tilt_2056"])
		pr.rotation.z = lerpf(pr.rotation.z, target_tilt, clampf(4.5 * dt, 0.0, 1.0))
		var cmat: StandardMaterial3D = p_rig["canvas_mat"]
		var tex := ProcTextures.painting_tex(int(p_rig["variant"]), not is_past)
		if cmat.albedo_texture != tex:
			cmat.albedo_texture = tex

	if not exit_door_rig.is_empty():
		MeshKit.update_exit_door(exit_door_rig, bool(state.get("door_unlocked", false)), dt)

	if era_props != null:
		era_props.update_props(timeline_blend, elapsed, dt, feedback.get("active_cat_pos", Vector3.ZERO))


func _add_cobweb(pos: Vector3, rot_y: float) -> void:
	var cmat := StandardMaterial3D.new()
	cmat.albedo_texture = ProcTextures.cobweb()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.albedo_color = Color(0.75, 0.80, 0.88, 0.0)
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m := MeshKit.plane(self, Vector2(1.25, 1.25), pos, cmat, Vector3(PI * 0.5, rot_y, 0.0))
	cobwebs.append(m)
