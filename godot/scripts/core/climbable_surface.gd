class_name ClimbableSurface
extends Node3D

## Superficie o rampa inclinata arrampicabile riutilizzabile in tutta la casa.
## Supporta sia tracciati verticali (tende, edera, scala) sia rampe strette inclinate (travi crollate).

@export var surface_id: String = ""
@export var is_slope: bool = false
@export var era_mask: String = "both" # "both" | "past" | "future"
@export var material_kind: String = "wood" # "cloth" | "bark" | "wood"
@export var facing_yaw: float = 0.0
@export var entry_radius: float = 1.35
@export var climb_speed: float = 2.45
@export var has_top_exit: bool = false
@export var exit_top_pos: Vector3 = Vector3.ZERO
@export var has_bottom_exit: bool = false
@export var exit_bottom_pos: Vector3 = Vector3.ZERO
@export var allow_top_entry: bool = true
@export var allow_bottom_entry: bool = true

var points: PackedVector3Array = PackedVector3Array()
var _cum_dists: PackedFloat32Array = PackedFloat32Array()
var _total_len: float = 0.0
var active_predicate: Callable = Callable()


func set_points(pts: Array[Vector3]) -> void:
	points = PackedVector3Array()
	for p in pts:
		points.append(p)
	_recompute_distances()


func set_vertical_segment(anchor_xz: Vector3, min_y: float, max_y: float) -> void:
	points = PackedVector3Array([
		Vector3(anchor_xz.x, min_y, anchor_xz.z),
		Vector3(anchor_xz.x, max_y, anchor_xz.z),
	])
	is_slope = false
	_recompute_distances()


func _recompute_distances() -> void:
	_cum_dists = PackedFloat32Array()
	_total_len = 0.0
	if points.is_empty():
		return
	_cum_dists.append(0.0)
	for i in range(1, points.size()):
		_total_len += points[i - 1].distance_to(points[i])
		_cum_dists.append(_total_len)


func total_length() -> float:
	return _total_len


func is_active(is_future: bool) -> bool:
	if not visible:
		return false
	if not matches_era(is_future):
		return false
	if active_predicate.is_valid():
		return bool(active_predicate.call())
	return true


func matches_era(is_future: bool) -> bool:
	if era_mask == "both":
		return true
	if era_mask == "past":
		return not is_future
	if era_mask == "future":
		return is_future
	return true


func sample_at_dist(dist: float) -> Dictionary:
	if points.is_empty():
		return {"pos": global_position, "tangent": Vector3.UP}
	if points.size() == 1 or _total_len <= 0.0001:
		return {"pos": points[0], "tangent": Vector3.UP}
	var clamped: float = clampf(dist, 0.0, _total_len)
	for i in range(1, points.size()):
		var d0: float = _cum_dists[i - 1]
		var d1: float = _cum_dists[i]
		if clamped <= d1 or i == points.size() - 1:
			var seg_len: float = maxf(0.0001, d1 - d0)
			var t: float = clampf((clamped - d0) / seg_len, 0.0, 1.0)
			var pos: Vector3 = points[i - 1].lerp(points[i], t)
			var tan_vec: Vector3 = (points[i] - points[i - 1]).normalized()
			return {"pos": pos, "tangent": tan_vec}
	return {"pos": points[points.size() - 1], "tangent": Vector3.UP}


func find_entry(cat_pos: Vector3, is_future: bool) -> Dictionary:
	if not is_active(is_future) or points.size() < 2:
		return {}
	var p_bot: Vector3 = points[0]
	var p_top: Vector3 = points[points.size() - 1]

	var best: Dictionary = {}
	var best_score: float = 999.0

	if allow_bottom_entry:
		var bot_anchor: Vector3 = exit_bottom_pos if has_bottom_exit else p_bot
		var bot_xz: float = Vector2(cat_pos.x - bot_anchor.x, cat_pos.z - bot_anchor.z).length()
		var bot_dy: float = absf(cat_pos.y - bot_anchor.y)
		if bot_xz <= entry_radius and bot_dy <= 0.85:
			var score: float = bot_xz + bot_dy * 0.65
			if score < best_score:
				best_score = score
				best = {
					"surface": self,
					"from_top": false,
					"label": "Sali",
					"prompt_pos": bot_anchor + Vector3(0.0, 0.82, 0.0),
					"dist": 0.0,
					"score": score,
				}

	if allow_top_entry:
		var top_anchor: Vector3 = exit_top_pos if has_top_exit else p_top
		var top_xz: float = Vector2(cat_pos.x - top_anchor.x, cat_pos.z - top_anchor.z).length()
		var top_dy: float = absf(cat_pos.y - top_anchor.y)
		if top_xz <= entry_radius and top_dy <= 0.85:
			var score_top: float = top_xz + top_dy * 0.65
			if score_top < best_score:
				best = {
					"surface": self,
					"from_top": true,
					"label": "Scendi",
					"prompt_pos": top_anchor + Vector3(0.0, 0.82, 0.0),
					"dist": _total_len,
					"score": score_top,
				}

	return best
