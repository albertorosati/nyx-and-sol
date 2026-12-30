extends Node

## Diario degli Obiettivi "Tracce di Zampa" (Autoload: AchievementsManager).
## 12 milestone Steam-ready persistite in modo retrocompatibile dentro save_nyx_sol.json
## (tramite campi opzionali) con hook astratto _sync_platform_achievement(id) per futuro GodotSteam.

const ACHIEVEMENT_IDS: Array[String] = [
	"first_shift",
	"if_i_fits",
	"all_boxes",
	"ink_time",
	"domino_chaos",
	"echo_duet",
	"piano_composer",
	"cozy_nap",
	"postcard_maker",
	"curious_paws",
	"all_memories",
	"century_reunited",
]

signal achievement_unlocked(id: String)
signal achievements_updated()

var unlocked_ids: Array[String] = []
var visited_boxes: Array[String] = []
var _cli_suppressed: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	var uargs: PackedStringArray = OS.get_cmdline_user_args()
	_cli_suppressed = (
		args.has("--capture-native-screenshots")
		or uargs.has("--capture-native-screenshots")
		or args.has("--capture-dailies-video")
		or uargs.has("--capture-dailies-video")
		or args.has("--capture-workbench")
		or uargs.has("--capture-workbench")
		or args.has("--verify-playthrough")
		or uargs.has("--verify-playthrough")
		or args.has("--capture-steam-kit")
		or uargs.has("--capture-steam-kit")
	)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_signal("era_changed"):
			gs.connect("era_changed", _on_era_changed)
		if gs.has_signal("memory_collected"):
			gs.connect("memory_collected", _on_memory_collected)
		if gs.has_signal("game_finished"):
			gs.connect("game_finished", _on_game_finished)


func load_from_save_dict(d: Dictionary) -> void:
	unlocked_ids.clear()
	var raw_ach: Variant = d.get("achievements_unlocked", [])
	if raw_ach is Array:
		for item in (raw_ach as Array):
			var sid: String = String(item)
			if ACHIEVEMENT_IDS.has(sid) and not unlocked_ids.has(sid):
				unlocked_ids.append(sid)
	visited_boxes.clear()
	var raw_boxes: Variant = d.get("visited_boxes", [])
	if raw_boxes is Array:
		for b in (raw_boxes as Array):
			var bid: String = String(b)
			if not bid.is_empty() and not visited_boxes.has(bid):
				visited_boxes.append(bid)
	achievements_updated.emit()


func reset_all() -> void:
	unlocked_ids.clear()
	visited_boxes.clear()
	achievements_updated.emit()


func is_unlocked(id: String) -> bool:
	return unlocked_ids.has(id)


func unlocked_count() -> int:
	return unlocked_ids.size()


func total_count() -> int:
	return ACHIEVEMENT_IDS.size()


func get_title(id: String) -> String:
	return Loc.t("ach_%s_t" % id, id)


func get_description(id: String) -> String:
	return Loc.t("ach_%s_d" % id, "")


func unlock(id: String) -> void:
	if _cli_suppressed:
		return
	if not ACHIEVEMENT_IDS.has(id) or unlocked_ids.has(id):
		return
	unlocked_ids.append(id)
	_sync_platform_achievement(id)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("save_progress"):
		gs.call("save_progress", false)
	achievement_unlocked.emit(id)
	achievements_updated.emit()


## Hook astratto pronto per eventuale binding futuro GodotSteam (Steam.setAchievement)
func _sync_platform_achievement(_id: String) -> void:
	pass


func record_box_visit(room_id: String) -> void:
	if _cli_suppressed or room_id.is_empty():
		return
	unlock("if_i_fits")
	if not visited_boxes.has(room_id):
		visited_boxes.append(room_id)
		var gs: Node = get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("save_progress"):
			gs.call("save_progress", false)
	if visited_boxes.size() >= 4:
		unlock("all_boxes")


func record_ink_fossil_seen() -> void:
	unlock("ink_time")


func record_domino_chain(chain_depth: int) -> void:
	# chain_depth 0 = oggetto mosso dal gatto, 1 = secondo oggetto colpito, >= 2 = catena di 3+
	if chain_depth >= 2:
		unlock("domino_chaos")


func record_echo_duet() -> void:
	unlock("echo_duet")


func record_piano_secret() -> void:
	unlock("piano_composer")


func record_cozy_nap() -> void:
	unlock("cozy_nap")


func record_postcard_taken() -> void:
	unlock("postcard_maker")


func check_mischief_count(count: int) -> void:
	if count >= 20:
		unlock("curious_paws")


func _on_era_changed(_cat: String) -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and bool(gs.get("is_playing")):
		unlock("first_shift")


func _on_memory_collected(_mid: String, _phrase: String) -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var found: Variant = gs.get("memories_found")
	if found is Array and (found as Array).size() >= 8:
		unlock("all_memories")


func _on_game_finished() -> void:
	unlock("century_reunited")
