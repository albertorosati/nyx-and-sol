class_name CaptureStanza1
extends Node

## Cattura ripetibile di qualunque stanza (Giorno 1956 + Notte 2056) dalla camera reale di gioco.
## Avvio CLI:
##   godot --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 1280x720 --path godot -- --capture-room=room2
##   godot --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 1280x720 --path godot -- --capture-stanza1  (alias room1)
## Output:
##   tmp/renders/stanza<N>_1956.png
##   tmp/renders/stanza<N>_2056.png

const SETTLE_FRAMES: int = 8

var _world: Node = null
var _room_id: String = "room1"
var _stanza_slug: String = "stanza1"
var _phase: int = 0
var _wait_frames: int = SETTLE_FRAMES
var _output_dir: String = ""
var _active: bool = false


func start(world_controller: Node, room_id: String = "room1") -> void:
	_world = world_controller
	_room_id = room_id if not room_id.is_empty() else "room1"
	var room_num: int = int(GameState.ROOM_NUMBERS.get(_room_id, 1))
	_stanza_slug = "stanza%d" % room_num

	var env_dir: String = OS.get_environment("CAPTURE_OUTPUT_DIR")
	if not env_dir.is_empty():
		_output_dir = ProjectSettings.globalize_path(env_dir)
	else:
		_output_dir = ProjectSettings.globalize_path("res://").path_join("../tmp/renders").simplify_path()
	var mk_err: int = DirAccess.make_dir_recursive_absolute(_output_dir)
	if mk_err != OK:
		push_error("[CaptureRoom] Impossibile creare directory '%s' (err=%d)" % [_output_dir, mk_err])
		get_tree().quit(2)
		return

	_phase = 0
	_wait_frames = SETTLE_FRAMES
	_active = true
	_world.call("prepare_stanza1_capture_era", false)


func step(dt: float) -> void:
	if not _active or _world == null:
		return
	_world.call("step_stanza1_capture_frame", dt)
	if _wait_frames > 0:
		_wait_frames -= 1
		if _wait_frames > 0:
			return

	if _phase == 2:
		var res: Dictionary = _world.call("verify_room1_ruin_toggle_restored") as Dictionary
		if bool(res.get("skipped", false)):
			_active = false
			print("[CaptureRoom] %s cattura completata (nessun RuinTransforms registrato)." % _room_id)
			get_tree().quit(0)
			return
		if not bool(res.get("ok", false)):
			push_error("[CaptureRoom] Toggle 1956->2056->1956 NON reversibile su %s: %s" % [_room_id, JSON.stringify(res)])
			get_tree().quit(2)
			return
		_active = false
		print("[CaptureRoom] %s toggle 1956->2056->1956 reversibilita' OK (%d nodi ripristinati a 0 residui)." % [_room_id, int(res.get("count", 0))])
		print("[CaptureRoom] Cattura %s completata con successo (1956 + 2056)." % _stanza_slug)
		get_tree().quit(0)
		return

	var is_future: bool = _phase == 1
	var era_label: String = "2056" if is_future else "1956"
	var ok_integrity: bool = bool(_world.call("verify_room_integrity", _room_id, "capture-%s-%s" % [_stanza_slug, era_label]))
	if not ok_integrity:
		push_error("[CaptureRoom] Verifica integrita %s fallita in %s." % [_room_id, era_label])
		get_tree().quit(2)
		return

	var filename: String = "%s_2056.png" % _stanza_slug if is_future else "%s_1956.png" % _stanza_slug
	var full_path: String = "%s/%s" % [_output_dir, filename]
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.get_width() <= 0 or img.get_height() <= 0:
		push_error("[CaptureRoom] Viewport non valido per %s (usa finestra/Xvfb, non --headless)." % filename)
		get_tree().quit(2)
		return

	var save_err: int = img.save_png(full_path)
	if save_err != OK:
		push_error("[CaptureRoom] Salvataggio fallito per %s (err=%d)." % [full_path, save_err])
		get_tree().quit(2)
		return

	print("[CaptureRoom] Salvato %s (%dx%d)" % [full_path, img.get_width(), img.get_height()])

	if _phase == 0:
		_phase = 1
		_wait_frames = SETTLE_FRAMES
		_world.call("prepare_stanza1_capture_era", true)
	else:
		_phase = 2
		_wait_frames = 4
		_world.call("prepare_stanza1_capture_era", false)
