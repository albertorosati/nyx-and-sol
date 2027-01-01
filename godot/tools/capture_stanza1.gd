class_name CaptureStanza1
extends Node

## Cattura ripetibile di Stanza 1 (Il Salotto) dalla camera reale di gioco.
## Avvio CLI:
##   godot --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 1280x720 --path godot -- --capture-stanza1
## Output:
##   tmp/renders/stanza1_1956.png
##   tmp/renders/stanza1_2056.png

const SETTLE_FRAMES: int = 8

var _world: Node = null
var _phase: int = 0
var _wait_frames: int = SETTLE_FRAMES
var _output_dir: String = ""
var _active: bool = false


func start(world_controller: Node) -> void:
	_world = world_controller
	var env_dir: String = OS.get_environment("CAPTURE_OUTPUT_DIR")
	if not env_dir.is_empty():
		_output_dir = ProjectSettings.globalize_path(env_dir)
	else:
		_output_dir = ProjectSettings.globalize_path("res://").path_join("../tmp/renders").simplify_path()
	var mk_err: int = DirAccess.make_dir_recursive_absolute(_output_dir)
	if mk_err != OK:
		push_error("[CaptureStanza1] Impossibile creare directory '%s' (err=%d)" % [_output_dir, mk_err])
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
		if not bool(res.get("ok", false)):
			push_error("[CaptureStanza1] Toggle 1956->2056->1956 NON reversibile: %s" % JSON.stringify(res))
			get_tree().quit(2)
			return
		_active = false
		print("[CaptureStanza1] Toggle 1956->2056->1956 reversibilita' OK (%d nodi ripristinati a 0 residui)." % int(res.get("count", 0)))
		print("[CaptureStanza1] Cattura completata con successo (1956 + 2056).")
		get_tree().quit(0)
		return

	var is_future: bool = _phase == 1
	var era_label: String = "2056" if is_future else "1956"
	var ok_integrity: bool = bool(_world.call("verify_room_integrity", "room1", "capture-stanza1-%s" % era_label))
	if not ok_integrity:
		push_error("[CaptureStanza1] Verifica integrita Stanza 1 fallita in %s." % era_label)
		get_tree().quit(2)
		return

	var filename: String = "stanza1_2056.png" if is_future else "stanza1_1956.png"
	var full_path: String = "%s/%s" % [_output_dir, filename]
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.get_width() <= 0 or img.get_height() <= 0:
		push_error("[CaptureStanza1] Viewport non valido per %s (usa finestra/Xvfb, non --headless)." % filename)
		get_tree().quit(2)
		return

	var save_err: int = img.save_png(full_path)
	if save_err != OK:
		push_error("[CaptureStanza1] Salvataggio fallito per %s (err=%d)." % [full_path, save_err])
		get_tree().quit(2)
		return

	print("[CaptureStanza1] Salvato %s (%dx%d)" % [full_path, img.get_width(), img.get_height()])

	if _phase == 0:
		_phase = 1
		_wait_frames = SETTLE_FRAMES
		_world.call("prepare_stanza1_capture_era", true)
	else:
		_phase = 2
		_wait_frames = 4
		_world.call("prepare_stanza1_capture_era", false)
