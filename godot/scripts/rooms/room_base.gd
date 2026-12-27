class_name RoomBase
extends Node3D

## Classe base per tutte e 4 le stanze diorama di Nyx & Sol.
## Espone una API uniforme per piattaforme camminabili, collider solidi, superfici foley e aggiornamento epoca.

var room_width: float = 12.6
var room_depth: float = 10.4
var spawn_sol: Vector3 = Vector3(-1.2, 0.0, 2.4)
var spawn_nyx: Vector3 = Vector3(2.0, 0.0, 2.4)
var exit_door_pos: Vector3 = Vector3(0.0, 0.0, -4.5)

var ageable_materials: Array[Dictionary] = []
var warm_lights: Array[Light3D] = []
var moon_lights: Array[Light3D] = []
var cobwebs: Array[MeshInstance3D] = []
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


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	MeshKit.apply_ageable(ageable_materials, timeline_blend)
	var warm_f := maxf(0.0, 1.0 - timeline_blend * 1.15)
	var moon_f := smoothstep(0.12, 0.95, timeline_blend)

	for i in range(warm_lights.size()):
		var wl := warm_lights[i]
		wl.light_energy = 2.4 * warm_f * (1.0 + sin(elapsed * 4.2 + float(i)) * 0.03)
	for ml in moon_lights:
		ml.light_energy = lerpf(0.05, 3.6, moon_f)
	for cw in cobwebs:
		var cm := cw.material_override as StandardMaterial3D
		if cm != null:
			cm.albedo_color.a = moon_f * 0.55

	if not exit_door_rig.is_empty():
		MeshKit.update_exit_door(exit_door_rig, bool(state.get("door_unlocked", false)), dt)

	if era_props != null:
		era_props.update_props(timeline_blend, elapsed, dt, feedback.get("active_cat_pos", Vector3.ZERO))


func _add_cobweb(pos: Vector3, rot_y: float) -> void:
	var cmat := StandardMaterial3D.new()
	cmat.albedo_texture = ProcTextures.cobweb()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.albedo_color = Color(0.85, 0.90, 0.96, 0.0)
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m := MeshKit.plane(self, Vector2(1.25, 1.25), pos, cmat, Vector3(PI * 0.5, rot_y, 0.0))
	cobwebs.append(m)
