class_name Scratchable
extends Node3D

## Componente riusabile per superfici grattabili (stoffa, tappeto, legno marcio, muschio, grata arrugginita).
## Nessun RigidBody3D / GPUParticles3D: usa CPUParticles3D compatibili con GLES3/WebGL2 e desktop.

signal scratched(cat_id: String, scratch_id: String)

var scratch_id: String = ""
var surface_kind: String = "cloth" # "cloth" | "wood" | "metal" | "moss"
var era_mode: String = "both" # "past" | "future" | "both"
var interact_radius: float = 1.65
var height_tolerance: float = 1.15
var prompt_verb: String = "Gratta"
var particle_color: Color = Color(0.84, 0.78, 0.66)
var is_scratched: bool = false
var one_shot: bool = true
var enabled_condition: Callable = Callable()


func is_active_for_era(is_future: bool) -> bool:
	if era_mode == "past" and is_future:
		return false
	if era_mode == "future" and not is_future:
		return false
	return true


func can_scratch(cat_pos: Vector3, is_future: bool) -> bool:
	if one_shot and is_scratched:
		return false
	if not is_active_for_era(is_future):
		return false
	if enabled_condition.is_valid() and not bool(enabled_condition.call()):
		return false
	if absf(cat_pos.y - global_position.y) > height_tolerance:
		return false
	var d := Vector2(cat_pos.x - global_position.x, cat_pos.z - global_position.z).length()
	return d <= interact_radius


func trigger_scratch(cat_id: String, is_future: bool) -> bool:
	if not is_active_for_era(is_future):
		return false
	if one_shot and is_scratched:
		return false
	if enabled_condition.is_valid() and not bool(enabled_condition.call()):
		return false
	is_scratched = true
	AudioEngine.play_scratch_surface(surface_kind)
	_spawn_burst()
	scratched.emit(cat_id, scratch_id)
	return true


func _spawn_burst() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var p := CPUParticles3D.new()
	p.position = position + Vector3(0.0, 0.14, 0.0)
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = 10
	p.lifetime = 0.52
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3(0.0, 0.85, 0.0)
	p.spread = 68.0
	p.gravity = Vector3(0.0, -4.8, 0.0)
	p.initial_velocity_min = 0.55
	p.initial_velocity_max = 1.45
	var bm := BoxMesh.new()
	match surface_kind:
		"metal":
			bm.size = Vector3(0.022, 0.022, 0.022)
		"wood":
			bm.size = Vector3(0.032, 0.014, 0.056)
		"moss":
			bm.size = Vector3(0.030, 0.026, 0.030)
		_:
			bm.size = Vector3(0.018, 0.010, 0.048)
	p.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(clampf(particle_color.r, 0.0, 1.0), clampf(particle_color.g, 0.0, 1.0), clampf(particle_color.b, 0.0, 1.0))
	mat.roughness = 0.90 if surface_kind != "metal" else 0.48
	mat.metallic = 0.0 if surface_kind != "metal" else 0.65
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_node.add_child(p)
	p.emitting = true
	var tw := parent_node.create_tween()
	tw.tween_interval(0.70)
	tw.tween_callback(p.queue_free)
