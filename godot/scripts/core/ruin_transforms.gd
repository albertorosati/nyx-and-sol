class_name RuinTransforms
extends RefCounted

## Sistema reversibile di trasformazioni 1956 <-> 2056 su nodi gia' esistenti della stanza.
## Salva la posa esatta del 1956 al momento della registrazione e applica posizione/rotazione/scala
## del 2056 senza mai tagliare, bucare o rimodellare alcuna mesh dei mobili originali.

var entries: Dictionary = {}
var _last_applied_ruin: bool = false
var _has_applied: bool = false


func register_node(
	id: String,
	node: Node3D,
	ruin_pos: Vector3,
	ruin_rot: Vector3,
	ruin_scale: Vector3 = Vector3.ZERO,
	guard: Callable = Callable()
) -> void:
	if node == null or not is_instance_valid(node):
		return
	var target_scale: Vector3 = node.scale if ruin_scale == Vector3.ZERO else ruin_scale
	entries[id] = {
		"node": node,
		"past_pos": node.position,
		"past_rot": node.rotation,
		"past_scale": node.scale,
		"ruin_pos": ruin_pos,
		"ruin_rot": ruin_rot,
		"ruin_scale": target_scale,
		"guard": guard,
	}


func register_offset(
	id: String,
	node: Node3D,
	pos_delta: Vector3,
	rot_delta: Vector3,
	guard: Callable = Callable()
) -> void:
	if node == null or not is_instance_valid(node):
		return
	register_node(
		id,
		node,
		node.position + pos_delta,
		node.rotation + rot_delta,
		node.scale,
		guard
	)


func apply(is_ruin: bool) -> void:
	_last_applied_ruin = is_ruin
	_has_applied = true
	for id_key in entries.keys():
		var entry: Dictionary = entries[id_key] as Dictionary
		var node: Node3D = entry.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var guard_v: Variant = entry.get("guard")
		if guard_v is Callable:
			var guard_cb: Callable = guard_v as Callable
			if guard_cb.is_valid() and not bool(guard_cb.call()):
				continue
		if is_ruin:
			node.position = entry["ruin_pos"] as Vector3
			node.rotation = entry["ruin_rot"] as Vector3
			node.scale = entry["ruin_scale"] as Vector3
		else:
			node.position = entry["past_pos"] as Vector3
			node.rotation = entry["past_rot"] as Vector3
			node.scale = entry["past_scale"] as Vector3


func verify_restored(eps: float = 0.001) -> Dictionary:
	var mismatches: Array[String] = []
	for id_key in entries.keys():
		var entry: Dictionary = entries[id_key] as Dictionary
		var node: Node3D = entry.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			mismatches.append("%s:invalid" % String(id_key))
			continue
		var guard_v: Variant = entry.get("guard")
		if guard_v is Callable:
			var guard_cb: Callable = guard_v as Callable
			if guard_cb.is_valid() and not bool(guard_cb.call()):
				continue
		var past_pos: Vector3 = entry["past_pos"] as Vector3
		var past_rot: Vector3 = entry["past_rot"] as Vector3
		var past_scale: Vector3 = entry["past_scale"] as Vector3
		if node.position.distance_to(past_pos) > eps or node.rotation.distance_to(past_rot) > eps or node.scale.distance_to(past_scale) > eps:
			mismatches.append("%s:pos=%s/%s rot=%s/%s" % [String(id_key), str(node.position), str(past_pos), str(node.rotation), str(past_rot)])
	return {
		"ok": mismatches.is_empty(),
		"count": entries.size(),
		"mismatches": mismatches,
	}
