class_name PushableProp
extends Node3D

## Componente riusabile per arredi spingibili su ancoraggi/snap point sicuri (zero fisica RigidBody su WASM).
## Mantiene lo stesso indice di posizione tra 1956 e 2056 tramite GameState.

signal position_index_changed(prop_id: String, new_index: int)

var prop_id: String = ""
var snap_positions: Array[Vector3] = []
var current_index: int = 0
var target_index: int = 0
var move_speed: float = 3.2
var footprint_w: float = 0.86
var footprint_d: float = 0.86
var top_y: float = 0.42
var solid_max_y: float = 0.34
var interact_radius: float = 1.65
var height_tolerance: float = 0.85
var era_mode: String = "past" # Di norma Sol (1956) spinge, Nyx (2056) eredita la posizione


func is_active_for_era(is_future: bool) -> bool:
	if era_mode == "past" and is_future:
		return false
	if era_mode == "future" and not is_future:
		return false
	return true


func set_index_immediate(idx: int) -> void:
	if snap_positions.is_empty():
		return
	var clamped: int = clampi(idx, 0, snap_positions.size() - 1)
	current_index = clamped
	target_index = clamped
	position = snap_positions[clamped]


func can_push(cat_pos: Vector3, is_future: bool) -> bool:
	if snap_positions.size() < 2 or not is_active_for_era(is_future):
		return false
	if absf(cat_pos.y - position.y) > height_tolerance:
		return false
	var d := Vector2(cat_pos.x - position.x, cat_pos.z - position.z).length()
	return d <= interact_radius


func choose_next_index(cat_facing: Vector2) -> int:
	if snap_positions.size() < 2:
		return current_index
	if snap_positions.size() == 2:
		return 1 - current_index
	var cur_p: Vector3 = snap_positions[current_index]
	var f_dir: Vector2 = cat_facing.normalized() if cat_facing.length_squared() > 0.001 else Vector2.ZERO
	if f_dir.length_squared() > 0.5:
		var best_idx: int = -1
		var best_dot: float = 0.38
		for i in range(snap_positions.size()):
			if i == current_index:
				continue
			var dv := Vector2(snap_positions[i].x - cur_p.x, snap_positions[i].z - cur_p.z)
			if dv.length_squared() < 0.01:
				continue
			var dp := f_dir.dot(dv.normalized())
			if dp > best_dot:
				best_dot = dp
				best_idx = i
		if best_idx >= 0:
			return best_idx
	return (current_index + 1) % snap_positions.size()


func push_to_index(new_idx: int) -> bool:
	if snap_positions.is_empty():
		return false
	var clamped: int = clampi(new_idx, 0, snap_positions.size() - 1)
	if clamped == current_index and clamped == target_index:
		return false
	current_index = clamped
	target_index = clamped
	AudioEngine.play_object_nudge()
	position_index_changed.emit(prop_id, clamped)
	return true


func step_visual(dt: float) -> void:
	if snap_positions.is_empty():
		return
	var goal: Vector3 = snap_positions[clampi(target_index, 0, snap_positions.size() - 1)]
	if position.distance_squared_to(goal) > 0.0001:
		position = position.move_toward(goal, move_speed * dt)
	else:
		position = goal


func get_platform_dict() -> Dictionary:
	return {
		"x": position.x,
		"z": position.z,
		"w": footprint_w,
		"d": footprint_d,
		"top_y": top_y,
	}


func get_solid_dict() -> Dictionary:
	return {
		"x": position.x,
		"z": position.z,
		"w": maxf(0.32, footprint_w - 0.08),
		"d": maxf(0.32, footprint_d - 0.08),
		"max_y": solid_max_y,
	}
