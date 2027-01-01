class_name HighPerch
extends Node3D

## Ancoraggio in quota sui mobili principali per salti parabolici affidabili ("Cat Parkour").
## Collega sporgenze vicine (davanzale, bastone tende, cima libreria, architrave, mensola, scrivania).

@export var perch_id: String = ""
@export var era_mask: String = "both" # "both" | "past" | "future"
@export var radius: float = 0.95
@export var height_tolerance: float = 0.58

var links: Array[Dictionary] = []


func matches_era(is_future: bool) -> bool:
	if era_mask == "both":
		return true
	if era_mask == "past":
		return not is_future
	if era_mask == "future":
		return is_future
	return true


func add_link(
	target_id: String,
	target_pos: Vector3,
	max_jump_dist: float = 3.2,
	arc_height: float = 0.65,
	duration: float = 0.42,
	link_era_mask: String = "both",
	predicate: Callable = Callable()
) -> void:
	links.append({
		"target_id": target_id,
		"target_pos": target_pos,
		"max_jump_dist": max_jump_dist,
		"arc_height": arc_height,
		"duration": duration,
		"era_mask": link_era_mask,
		"predicate": predicate,
	})


func _link_matches_era(link_era: String, is_future: bool) -> bool:
	if link_era == "both":
		return true
	if link_era == "past":
		return not is_future
	if link_era == "future":
		return is_future
	return true


func is_cat_on_perch(cat_pos: Vector3, is_future: bool) -> bool:
	if not matches_era(is_future):
		return false
	var d_xz: float = Vector2(cat_pos.x - position.x, cat_pos.z - position.z).length()
	var d_y: float = absf(cat_pos.y - position.y)
	return d_xz <= radius and d_y <= height_tolerance


func find_best_link(cat_pos: Vector3, move_dir: Vector2, is_future: bool) -> Dictionary:
	if not is_cat_on_perch(cat_pos, is_future):
		return {}
	var best: Dictionary = {}
	var best_score: float = -999.0
	var has_input: bool = move_dir.length_squared() > 0.04
	var input_n: Vector2 = move_dir.normalized() if has_input else Vector2.ZERO

	for lnk in links:
		var l_era: String = str(lnk.get("era_mask", "both"))
		if not _link_matches_era(l_era, is_future):
			continue
		var pred: Variant = lnk.get("predicate", Callable())
		if pred is Callable and (pred as Callable).is_valid():
			if not bool((pred as Callable).call()):
				continue
		var target_pos: Vector3 = lnk.get("target_pos", Vector3.ZERO) as Vector3
		var to_target_xz: Vector2 = Vector2(target_pos.x - cat_pos.x, target_pos.z - cat_pos.z)
		var dist_xz: float = to_target_xz.length()
		var max_d: float = float(lnk.get("max_jump_dist", 3.2))
		if dist_xz > max_d or dist_xz < 0.25:
			continue

		var align_score: float = 0.0
		if has_input:
			var dot_val: float = input_n.dot(to_target_xz.normalized())
			# Se il giocatore preme nella direzione opposta al link, ignoralo.
			if dot_val < -0.15:
				continue
			align_score = dot_val * 2.5
		else:
			# Senza direzione premuta, privilegia il link piu' vicino.
			align_score = 1.0 - clampf(dist_xz / maxf(0.5, max_d), 0.0, 1.0)

		var score: float = align_score - dist_xz * 0.12
		if score > best_score:
			best_score = score
			best = {
				"source_id": perch_id,
				"target_id": str(lnk.get("target_id", "")),
				"target_pos": target_pos,
				"prompt_pos": cat_pos.lerp(target_pos, 0.35) + Vector3(0.0, 0.85, 0.0),
				"arc_height": float(lnk.get("arc_height", 0.65)),
				"duration": float(lnk.get("duration", 0.42)),
				"score": score,
			}
	return best
