extends Node3D

## Controller Principale della Scena 3D di Nyx & Sol (Main.tscn)
## Gestisce diorama attivo, atmosfera 1956 <-> 2056, camera semi-isometrica,
## i due gatti (Sol & Nyx), interazioni fisiche spontanee (zero tasto E), pianoforte suonabile,
## onde di miagolio (Q), transizioni stanza e sincronizzazione Co-op ENet.

const BASE_CAMERA_FOV: float = 28.0

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_moon_light: DirectionalLight3D = $SunMoonLight
@onready var fill_light: DirectionalLight3D = $FillLight
@onready var camera: Camera3D = $DioramaCamera
@onready var rooms_root: Node3D = $RoomsRoot
@onready var cats_root: Node3D = $CatsRoot
@onready var vfx_root: Node3D = $VfxRoot
@onready var hud: CanvasLayer = $HudLayer

var _env: Environment
var _current_room: RoomBase
var _cat_sol: CatController
var _cat_nyx: CatController

var _elapsed: float = 0.0
var _contact_id: String = ""
var _contact_charge: float = 0.0
var _scratch_sfx_timer: float = 0.0
var _pose_send_timer: float = 0.0
var _is_transitioning: bool = false

# Stato remoto per Co-op ENet
var _remote_target_pos: Vector3 = Vector3.ZERO
var _remote_target_rot_y: float = 0.0
var _remote_speed: float = 0.0
var _remote_grounded: bool = true
var _has_remote_pose: bool = false

# Cooldown interazioni musicali fisiche (Stanza 4)
var _last_piano_key_idx: int = -1
var _piano_key_cooldown: float = 0.0
var _turntable_cooldown: float = 0.0

# Onde visive del miagolio (Q)
var _ripples: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _was_sprinting: bool = false
var _last_era_cat: String = "sol"
var _era_transition_t: float = 0.0
var _era_transition_dir: float = 1.0
var _era_overlay_mat: ShaderMaterial
var _whisper_shown: Dictionary = {}
var _heat_idle_timer: float = 0.0
var _purring_active: bool = false
var _creak_cooldown: float = 0.0
var _ash_cooldown: float = 0.0
var _paper_cooldown: float = 0.0
var _capture_native: bool = false
var _capture_wait_frames: int = 0
var _capture_room_index: int = 0
var _capture_epoch_index: int = 0
var _memory_nodes: Dictionary = {}
var _memory_dust: Array[Dictionary] = []
var _foreground_root: Node3D
var _foreground_top: MeshInstance3D
var _hint_idle_timer: float = 0.0
var _hint_trails: Array[Dictionary] = []
var _last_room_state_signature: String = ""
var _interaction_hint_nodes: Array[Dictionary] = []
var _interaction_success_nodes: Array[Dictionary] = []
var _footprints: Array[Dictionary] = []
var _footprint_timer: float = 0.0
var _cam_follow_x: float = 0.0
var _cam_follow_z: float = 0.0
var _puzzle_focus_ring: MeshInstance3D
var _puzzle_focus_mat: ShaderMaterial
var _touch_controls: TouchControls
var _shake_time: float = 0.0
var _shake_duration: float = 0.15
var _shake_intensity: float = 0.0
var _last_hint_whisper_id: String = ""
var _hint_whisper_cd: float = 0.0
var _hitstop_timer: float = 0.0
var _era_hint_pulse_cd: float = 0.0
var _in_epilogue: bool = false
var _epilogue_tween: Tween
var _epilogue_mote_timer: float = 0.0
var _epilogue_cam_blend: float = 0.0
const DailiesDirectorScript := preload("res://scripts/dailies_director.gd")
const ERA_TRANSITION_DUR: float = 0.38

var _advance_tween: Tween
var _cam_focus_weight: float = 0.0
var _cam_focus_pos: Vector3 = Vector3.ZERO
var _cam_focus_tween: Tween
var _meow_ripple_shader: Shader
var _dailies_mode: bool = false
var _dailies_director: Node = null
var _lightning_next_timer: float = 18.0
var _lightning_seq_timer: float = -1.0
var _lightning_flash: float = 0.0
var _thunder_delay_timer: float = -1.0
var _echo_res_spark_timer: float = 0.0
var _echo_res_sound_cd: float = 0.0



func _ready() -> void:
	_meow_ripple_shader = load("res://shaders/meow_ripple.gdshader") as Shader
	_setup_environment()
	_setup_era_overlay()
	_setup_cats()
	_setup_foreground_framing()
	_setup_puzzle_focus_ring()

	_capture_native = OS.get_cmdline_args().has("--capture-native-screenshots")
	_dailies_mode = GameState.is_dailies_mode() and not _capture_native
	if not _capture_native and not _dailies_mode:
		_touch_controls = TouchControls.new()
		add_child(_touch_controls)

	GameState.room_changed.connect(_on_room_changed)
	GameState.era_changed.connect(_on_era_changed)
	GameState.interaction_applied.connect(_on_interaction_applied)
	GameState.state_updated.connect(_on_state_updated)
	GameState.game_finished.connect(_on_game_finished)
	GameState.memory_collected.connect(_on_memory_collected)

	NetworkCoop.remote_pose_received.connect(_on_remote_pose_received)
	NetworkCoop.remote_meow_received.connect(_on_remote_meow_received)

	if hud != null:
		if hud.has_signal(&"epilogue_explore_requested"):
			hud.connect(&"epilogue_explore_requested", _on_epilogue_explore_requested)
		if hud.has_signal(&"epilogue_title_requested"):
			hud.connect(&"epilogue_title_requested", _on_epilogue_title_requested)

	if _capture_native:
		hud.visible = false
		_start_native_capture()
	elif _dailies_mode:
		_dailies_director = DailiesDirectorScript.new()
		_dailies_director.call("setup", self)
		add_child(_dailies_director)
		GameState.start_local_room("room1")
		_apply_era_visuals(0.0)
		AudioEngine.ensure_audio_started()
	else:
		_load_room("room1")
		_apply_era_visuals(0.0)


func get_active_cat_position() -> Vector3:
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	return active_ctrl.position if active_ctrl != null else Vector3.ZERO


func _setup_era_overlay() -> void:
	var sh := load("res://shaders/era_transition.gdshader") as Shader
	if sh == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 8
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_era_overlay_mat = ShaderMaterial.new()
	_era_overlay_mat.shader = sh
	_era_overlay_mat.set_shader_parameter("alpha", 0.0)
	_era_overlay_mat.set_shader_parameter("wave", 0.0)
	rect.material = _era_overlay_mat
	layer.add_child(rect)
	add_child(layer)


var _cinematic_grade_mat: ShaderMaterial
var _hemi_sky_mat: ProceduralSkyMaterial
var _is_desktop_forward: bool = false


func _setup_environment() -> void:
	_is_desktop_forward = RenderingServer.get_rendering_device() != null and not OS.has_feature("android") and not OS.has_feature("web")

	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.022, 0.015, 0.020)

	# Base condivisa: Hemisphere Sky vellutato + tonemap ACES + ambient moderata (0.22-0.30)
	# Il floor cromatico anti-nero e la Procedural Room AO sono dipinti direttamente nello shader.
	_hemi_sky_mat = ProceduralSkyMaterial.new()
	_hemi_sky_mat.sky_top_color = Color(0.46, 0.28, 0.19)
	_hemi_sky_mat.sky_horizon_color = Color(0.32, 0.18, 0.14)
	_hemi_sky_mat.ground_horizon_color = Color(0.22, 0.11, 0.13)
	_hemi_sky_mat.ground_bottom_color = Color(0.16, 0.08, 0.11)
	_hemi_sky_mat.sky_energy_multiplier = 1.0
	_hemi_sky_mat.ground_energy_multiplier = 1.0
	var sky := Sky.new()
	sky.sky_material = _hemi_sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_sky_contribution = 1.0
	_env.ambient_light_color = Color(0.38, 0.24, 0.19)
	_env.ambient_light_energy = 0.24

	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.05
	_env.tonemap_white = 6.0

	# Leggera foschia atmosferica condivisa (ambra scura 1956 | blu petrolio 2056)
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.14, 0.08, 0.065)
	_env.fog_density = 0.011
	_env.fog_aerial_perspective = 0.05

	if _is_desktop_forward:
		# Binario Desktop Forward+: SSAO morbido + Glow selettivo HDR + VolumetricFog leggerissima
		_env.ssao_enabled = true
		_env.ssao_radius = 0.8
		_env.ssao_intensity = 1.1
		_env.glow_enabled = true
		_env.glow_intensity = 0.25
		_env.glow_bloom = 0.08
		_env.glow_hdr_threshold = 0.92
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		_env.volumetric_fog_enabled = true
		_env.volumetric_fog_density = 0.012
		_env.volumetric_fog_albedo = Color(0.82, 0.62, 0.42)
		_env.volumetric_fog_emission = Color(0.14, 0.08, 0.04)
		_env.volumetric_fog_emission_energy = 0.08
	else:
		# Binario Android / Web (GLES3): zero SSAO/VolumetricFog/Bloom pesanti -> 60 fps e pulizia totale
		_env.ssao_enabled = false
		_env.glow_enabled = false
		_env.volumetric_fog_enabled = false

	world_env.environment = _env

	# Luce radente morbida coerente con le finestre (ombra ortogonale stretta = 100% risoluzione sulla stanza su Android)
	sun_moon_light.basis = Basis.looking_at(Vector3(0.62, -0.52, 0.58).normalized(), Vector3.UP)
	sun_moon_light.shadow_enabled = true
	sun_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_moon_light.directional_shadow_max_distance = 22.0
	sun_moon_light.shadow_bias = 0.08
	sun_moon_light.shadow_normal_bias = 2.0
	sun_moon_light.shadow_blur = 2.5
	sun_moon_light.shadow_opacity = 0.72

	if fill_light != null:
		fill_light.light_energy = 0.0
		fill_light.visible = false

	# Overlay 2D sicuro: grana 35mm fine e setosa (0.064-0.072) + fibra carta (0.025) + vignettatura morbida (max 0.30)
	var grade_sh := load("res://shaders/cinematic_grade.gdshader") as Shader
	if grade_sh != null:
		var grade_layer := CanvasLayer.new()
		grade_layer.layer = 0
		var grade_rect := ColorRect.new()
		grade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cinematic_grade_mat = ShaderMaterial.new()
		_cinematic_grade_mat.shader = grade_sh
		_cinematic_grade_mat.set_shader_parameter("timeline", 0.0)
		_cinematic_grade_mat.set_shader_parameter("grain_strength", 0.064)
		_cinematic_grade_mat.set_shader_parameter("paper_strength", 0.025)
		_cinematic_grade_mat.set_shader_parameter("vignette_strength", 0.27)
		grade_rect.material = _cinematic_grade_mat
		grade_layer.add_child(grade_rect)
		add_child(grade_layer)


func _start_native_capture() -> void:
	_capture_room_index = 0
	_capture_epoch_index = 0
	_capture_wait_frames = 25
	_begin_native_capture_room()


func _begin_native_capture_room() -> void:
	var room_ids: Array[String] = ["room1", "room2", "room3", "room4"]
	var room_id := room_ids[_capture_room_index]
	_capture_epoch_index = 0
	GameState.start_local_room(room_id)
	_set_native_capture_epoch(false)
	_position_native_capture_cats()
	_capture_wait_frames = 25


func _set_native_capture_epoch(is_future: bool) -> void:
	GameState.active_cat = "nyx" if is_future else "sol"
	GameState.target_blend = 1.0 if is_future else 0.0
	GameState.timeline_blend = 1.0 if is_future else 0.0
	GameState.era_changed.emit(GameState.active_cat)
	_apply_era_visuals(GameState.timeline_blend)
	_update_cat_spectral_and_keys()


func _position_native_capture_cats() -> void:
	var room_index := _capture_room_index + 1
	var positions: Dictionary = {
		1: {"sol": Vector3(-1.25, 0.0, 2.05), "nyx": Vector3(0.85, 0.0, 1.72)},
		2: {"sol": Vector3(-1.18, 0.0, 1.18), "nyx": Vector3(1.18, 0.0, 1.82)},
		3: {"sol": Vector3(-1.65, 0.0, 2.45), "nyx": Vector3(1.35, 0.0, 2.25)},
		4: {"sol": Vector3(-0.62, 0.0, 0.95), "nyx": Vector3(0.62, 0.0, 0.95)},
	}
	var cfg: Dictionary = positions.get(room_index, positions[1])
	_cat_sol.position = cfg["sol"]
	_cat_nyx.position = cfg["nyx"]
	_cat_sol.velocity = Vector3.ZERO
	_cat_nyx.velocity = Vector3.ZERO
	_cat_sol.grounded = true
	_cat_nyx.grounded = true
	_cat_sol.rotation.y = 0.72
	_cat_nyx.rotation.y = -0.72


func _process_native_capture(dt: float) -> void:
	_elapsed += dt
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	_apply_era_visuals(GameState.timeline_blend)
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _current_room != null:
		var cat_pos := active_ctrl.position if active_ctrl != null else Vector3.ZERO
		var feedback := {"active_cat_pos": cat_pos, "capture_native": true}
		_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, feedback)
	if _cat_sol != null:
		_cat_sol.update_idle_visual(dt)
	if _cat_nyx != null:
		_cat_nyx.update_idle_visual(dt)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.position = camera.position.lerp(Vector3(4.55, 8.45, 14.35), clampf(5.0 * dt, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, BASE_CAMERA_FOV, clampf(8.0 * dt, 0.0, 1.0))
	camera.look_at(Vector3(-0.22, 1.18, -0.72), Vector3.UP)

	if _capture_wait_frames > 0:
		_capture_wait_frames -= 1
		if _capture_wait_frames == 0:
			_capture_native_screenshot()
			_advance_native_capture()
		return


func _capture_native_screenshot() -> void:
	var room_num := _capture_room_index + 1
	var is_future := _capture_epoch_index == 1
	var filename := ""
	if is_future:
		filename = "stanza_%d_nyx_2056.png" % room_num
	else:
		filename = "stanza_%d_sol_1956.png" % room_num
	var output_dir := OS.get_environment("CAPTURE_OUTPUT_DIR")
	if output_dir.is_empty():
		output_dir = "native-screenshots"
	var absolute_dir := ProjectSettings.globalize_path(output_dir)
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/%s" % [absolute_dir, filename])


func _advance_native_capture() -> void:
	if _capture_epoch_index == 0:
		_capture_epoch_index = 1
		_set_native_capture_epoch(true)
		_position_native_capture_cats()
		_capture_wait_frames = 25
		return

	_capture_room_index += 1
	if _capture_room_index >= 4:
		get_tree().quit(0)
		return
	_begin_native_capture_room()


func _setup_foreground_framing() -> void:
	# Rimosse le colonne laterali che tagliavano i quadri: resta solo una cornice superiore discreta
	_foreground_root = Node3D.new()
	_foreground_root.name = "ForegroundFraming"
	add_child(_foreground_root)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.043, 0.047, 0.063)
	beam_mat.roughness = 1.0
	beam_mat.metallic = 0.0
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_foreground_top = MeshKit.box(_foreground_root, Vector3(14.4, 0.28, 0.22), Vector3(0.0, 6.25, -5.25), beam_mat, Vector3(-0.02, 0.0, 0.0), false)
	_foreground_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _update_foreground_framing(focus_pos: Vector3) -> void:
	if _foreground_root == null:
		return
	var px := clampf(focus_pos.x * 0.095, -0.38, 0.38)
	var pz := clampf(focus_pos.z * 0.070, -0.34, 0.34)
	_foreground_root.position = Vector3(px * 1.15, 0.0, pz * 1.18)


func _setup_puzzle_focus_ring() -> void:
	var sh := load("res://shaders/meow_ripple.gdshader") as Shader
	if sh == null:
		return
	_puzzle_focus_mat = ShaderMaterial.new()
	_puzzle_focus_mat.shader = sh
	_puzzle_focus_mat.set_shader_parameter("ring_color", Color(1.0, 0.78, 0.42, 0.44))
	_puzzle_focus_mat.set_shader_parameter("softness", 0.28)
	_puzzle_focus_mat.set_shader_parameter("progress", 0.54)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_puzzle_focus_ring = MeshInstance3D.new()
	_puzzle_focus_ring.mesh = quad
	_puzzle_focus_ring.material_override = _puzzle_focus_mat
	_puzzle_focus_ring.rotation.x = -PI * 0.5
	_puzzle_focus_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_puzzle_focus_ring.visible = false
	vfx_root.add_child(_puzzle_focus_ring)


func _setup_cats() -> void:
	_cat_sol = CatController.new()
	_cat_sol.setup("sol")
	cats_root.add_child(_cat_sol)

	_cat_nyx = CatController.new()
	_cat_nyx.setup("nyx")
	cats_root.add_child(_cat_nyx)


func _instantiate_room(room_id: String) -> RoomBase:
	match room_id:
		"room2":
			return Room2Study.new()
		"room3":
			return Room3Kitchen.new()
		"room4":
			return Room4Music.new()
		_:
			return Room1Parlor.new()


func _free_vfx_array(arr: Array[Dictionary]) -> void:
	for entry in arr:
		var node: Node = entry.get("mesh") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	arr.clear()


func _clear_transient_vfx() -> void:
	if _epilogue_tween != null and _epilogue_tween.is_valid():
		_epilogue_tween.kill()
	_epilogue_tween = null
	if _advance_tween != null and _advance_tween.is_valid():
		_advance_tween.kill()
	_advance_tween = null
	_in_epilogue = false
	_epilogue_mote_timer = 0.0
	_epilogue_cam_blend = 0.0
	_free_vfx_array(_ripples)
	_free_vfx_array(_dust_motes)
	_free_vfx_array(_hint_trails)
	_free_vfx_array(_memory_dust)
	_free_vfx_array(_interaction_hint_nodes)
	_free_vfx_array(_interaction_success_nodes)
	_free_vfx_array(_footprints)
	_interaction_hint_active = false
	_shake_time = 0.0
	_shake_intensity = 0.0
	_hitstop_timer = 0.0
	_era_transition_t = 0.0
	_heat_idle_timer = 0.0
	_purring_active = false
	_is_transitioning = false
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _era_overlay_mat != null:
		_era_overlay_mat.set_shader_parameter("alpha", 0.0)
	AudioEngine.set_purring(false)
	AudioEngine.set_turntable_paused(false)


func _load_room(room_id: String) -> void:
	_clear_transient_vfx()
	if _current_room != null:
		_current_room.queue_free()
		_current_room = null
	_clear_memory_nodes()
	_hint_idle_timer = 0.0
	_last_room_state_signature = JSON.stringify(GameState.room_state)

	_current_room = _instantiate_room(room_id)
	rooms_root.add_child(_current_room)
	_current_room.camera_shake_requested.connect(_on_camera_shake_requested)
	_current_room.build_room()
	var room_ext := Vector3(_current_room.room_width * 0.5, 3.4, _current_room.room_depth * 0.5)
	SceneryKit.apply_stylized_palette(_current_room, GameState.timeline_blend, _current_room.ageable_materials, {}, room_ext)
	_build_memory_node(room_id)

	_cat_sol.set_forced_sit(false)
	_cat_sol.set_purring(false)
	_cat_sol.reset_wet_steps()
	_cat_sol.position = _current_room.spawn_sol
	_cat_sol.velocity = Vector3.ZERO
	_cat_sol.rotation.y = PI
	_cat_sol.grounded = true

	_cat_nyx.set_forced_sit(false)
	_cat_nyx.set_purring(false)
	_cat_nyx.reset_wet_steps()
	_cat_nyx.position = _current_room.spawn_nyx
	_cat_nyx.velocity = Vector3.ZERO
	_cat_nyx.rotation.y = PI
	_cat_nyx.grounded = true

	if not GameState.is_playing:
		_cam_follow_x = 0.0
		_cam_follow_z = 0.0

	_contact_id = ""
	_contact_charge = 0.0
	_last_piano_key_idx = -1
	_has_remote_pose = false
	_last_era_cat = GameState.active_cat
	_update_cat_spectral_and_keys()
	AudioEngine.set_room_ambience(room_id, GameState.active_cat == "nyx")


func _on_room_changed(room_id: String) -> void:
	_load_room(room_id)
	if GameState.is_playing and hud.has_method("show_room_arrival"):
		hud.call("show_room_arrival", room_id)
	match room_id:
		"room3":
			_show_whisper_once("room3", "Le case non dimenticano chi le ha abitate.")
		"room4":
			_show_whisper_once("room4", "Due tempi diversi, la stessa nota.")


func _on_state_updated(_state: Dictionary) -> void:
	_hint_idle_timer = 0.0


func _on_era_changed(_active_cat: String) -> void:
	_contact_id = ""
	_contact_charge = 0.0
	_hint_idle_timer = 0.0
	_update_cat_spectral_and_keys()
	if _active_cat != _last_era_cat:
		# Ancora pulitamente il gatto uscente (eco) alla superficie sottostante per evitare sagome sospese o incastrate nei libri
		var outgoing: CatController = _cat_sol if _last_era_cat == "sol" else _cat_nyx
		if outgoing != null:
			outgoing.velocity = Vector3.ZERO
			outgoing.grounded = true
			outgoing.position.y = maxf(0.0, outgoing.get_ground_support_y())
			if GameState.get_room_id() == "room2" and bool(GameState.room_state.get("books_cleared", false)):
				var book_d := Vector2(outgoing.position.x + 2.68, outgoing.position.z + 3.22).length()
				if book_d < 0.62:
					outgoing.position.z = -2.55
		_trigger_era_transition(_active_cat == "nyx")
		_last_era_cat = _active_cat
		# Risonanza emotiva Nyx <-> Sol: se i due gatti sono vicini al cambio epoca, un arco di scintille oro-indaco li unisce
		if not _capture_native and _cat_sol != null and _cat_nyx != null:
			if _cat_sol.position.distance_to(_cat_nyx.position) < 2.4:
				_spawn_bond_spark_arc(
					_cat_sol.position + Vector3(0.0, 0.34, 0.0),
					_cat_nyx.position + Vector3(0.0, 0.34, 0.0)
				)
				AudioEngine.play_bond_resonance()
				_echo_res_sound_cd = 8.0
		if GameState.get_room_id() == "room1" and _active_cat == "nyx":
			_show_whisper_once("room1_2056", "Un secolo di silenzio, eppure l'aria ricorda ancora il tuo passo.")
	else:
		AudioEngine.set_era_audio(_active_cat == "nyx")


func _on_game_finished() -> void:
	if _capture_native:
		return
	_start_cinematic_epilogue()


func _start_cinematic_epilogue() -> void:
	if _in_epilogue:
		return
	if _epilogue_tween != null and _epilogue_tween.is_valid():
		_epilogue_tween.kill()
	_in_epilogue = true
	_is_transitioning = false
	_epilogue_mote_timer = 0.0
	GameState.is_playing = false
	GameState.is_paused = false
	_heat_idle_timer = 0.0
	_purring_active = false
	AudioEngine.set_purring(false)
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if hud != null and hud.has_method("update_world_prompt"):
		hud.call("update_world_prompt", false, Vector2.ZERO, "", false, false)
	if hud != null and hud.has_method("begin_epilogue_moment"):
		hud.call("begin_epilogue_moment")

	# Entrambi i gatti diventano pienamente solidi e si incontrano sul tappeto davanti al pianoforte
	_cat_sol.set_spectral(false)
	_cat_nyx.set_spectral(false)
	_cat_sol.set_carried_key("")
	_cat_nyx.set_carried_key("")
	_cat_sol.set_purring(false)
	_cat_nyx.set_purring(false)
	_cat_sol.velocity = Vector3.ZERO
	_cat_nyx.velocity = Vector3.ZERO
	_cat_sol.grounded = true
	_cat_nyx.grounded = true

	# I due secoli si sfiorano: luce dorata del 1956 e bagliore lunare del 2056 convivono insieme
	GameState.target_blend = 0.42
	var sol_target := Vector3(-2.05, 0.0, 1.55)
	var nyx_target := Vector3(-1.15, 0.0, 1.55)
	_spawn_epilogue_duet_motes(14)
	_spawn_bond_spark_arc(sol_target + Vector3(0.0, 0.34, 0.0), nyx_target + Vector3(0.0, 0.34, 0.0))

	_epilogue_tween = create_tween()
	_epilogue_tween.set_parallel(true)
	_epilogue_tween.tween_property(_cat_sol, "position", sol_target, 0.85).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_sol, "rotation:y", 0.48, 0.85).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_nyx, "position", nyx_target, 0.85).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_nyx, "rotation:y", -0.48, 0.85).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.set_parallel(false)

	# Quando si fermano fianco a fianco, si siedono e si guardano calmi mentre suona la cadenza finale
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		_cat_sol.set_forced_sit(true)
		_cat_nyx.set_forced_sit(true)
		AudioEngine.play_piano_note(0.41, true)
		AudioEngine.play_bond_resonance()
	)
	_epilogue_tween.tween_interval(0.55)
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		AudioEngine.play_piano_note(0.65, false)
	)
	_epilogue_tween.tween_interval(0.55)
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		AudioEngine.play_piano_note(0.88, true)
		_spawn_epilogue_duet_motes(10)
	)
	_epilogue_tween.tween_interval(0.55)
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		AudioEngine.play_memory_echo()
		AudioEngine.play_piano_note(0.82, false)
	)
	_epilogue_tween.tween_interval(0.55)
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		if hud != null and hud.has_method("show_ending_screen"):
			hud.call("show_ending_screen")
	)


func _spawn_epilogue_duet_motes(count: int) -> void:
	var center := Vector3(-1.60, 0.42, 1.45)
	for i in range(count):
		var is_future_mote: bool = (i % 2 == 1)
		var col := Color(0.56, 0.88, 0.82, 0.78) if is_future_mote else Color(1.0, 0.82, 0.44, 0.80)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.55
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		var sz := randf_range(0.022, 0.044)
		quad.size = Vector2(sz, sz)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = center + Vector3(randf_range(-1.45, 1.45), randf_range(-0.18, 1.35), randf_range(-0.95, 0.85))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_memory_dust.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": randf_range(1.6, 2.5),
			"drift": Vector3(randf_range(-0.10, 0.10), randf_range(0.14, 0.28), randf_range(-0.08, 0.08)),
		})


func _on_epilogue_explore_requested() -> void:
	if _epilogue_tween != null and _epilogue_tween.is_valid():
		_epilogue_tween.kill()
	_epilogue_tween = null
	_in_epilogue = false
	_cat_sol.set_forced_sit(false)
	_cat_nyx.set_forced_sit(false)
	GameState.active_cat = "sol"
	GameState.timeline_blend = 0.0
	GameState.target_blend = 0.0
	GameState.is_playing = true
	GameState.is_paused = false
	_last_era_cat = "sol"
	_update_cat_spectral_and_keys()
	AudioEngine.set_era_audio(false)
	GameState.era_changed.emit("sol")


func _on_epilogue_title_requested() -> void:
	if _epilogue_tween != null and _epilogue_tween.is_valid():
		_epilogue_tween.kill()
	_epilogue_tween = null
	_in_epilogue = false
	_cat_sol.set_forced_sit(false)
	_cat_nyx.set_forced_sit(false)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if _capture_native or GameState.reduce_camera_motion:
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(0.08, duration)
	_shake_time = _shake_duration


func _get_interaction_world_pos(target_id: String, fallback: Vector3) -> Vector3:
	match target_id:
		"water_pitcher":
			return Vector3(-5.50, 0.35, -0.58)
		"bronze_statue":
			return Vector3(-3.62, 0.72, -1.38)
		"door_key_pickup":
			return Vector3(-3.76, 0.74, -1.38)
		"parlor_door_unlock":
			return Vector3(0.0, 0.72, -4.48)
		"study_book_wedge":
			return Vector3(-2.68, 0.34, -3.22)
		"study_notebook":
			return Vector3(-3.36, 2.15, -4.55)
		"study_counterweight":
			return Vector3(3.36, 2.24, -4.55)
		"kitchen_seeds_jar":
			return Vector3(1.88, 0.16, -0.35)
		"kitchen_pantry_crank":
			return Vector3(5.22, 2.15, -2.65)
		"music_turntable_play":
			return Vector3(-5.48, 0.92, 2.52)
		"music_piano_1956", "music_piano_2056":
			return Vector3(-3.15, 1.08, 0.10)
		_:
			return fallback


func _on_interaction_applied(cat_id: String, target_id: String) -> void:
	_update_cat_spectral_and_keys()
	var is_future := (GameState.active_cat == "nyx")
	var is_door_unlock := target_id in ["parlor_door_unlock", "study_counterweight", "kitchen_pantry_crank", "music_piano_2056"]
	if not _capture_native:
		AudioEngine.trigger_haptic(35 if is_door_unlock else 25)
	AudioEngine.play_interaction_confirm(is_future)
	var active_pos := _cat_sol.position if cat_id == "sol" else _cat_nyx.position
	var fx_pos := _get_interaction_world_pos(target_id, active_pos)
	_spawn_interaction_success(fx_pos)

	var affects_other_era := false
	var cause_msg := ""

	match target_id:
		"water_pitcher":
			affects_other_era = true
			cause_msg = "Il vaso è caduto sulla crepa: chissà cosa crescerà lì tra cent'anni..."
		"bronze_statue":
			AudioEngine.play_lock_click()
			cause_msg = "Il busto di bronzo ha spezzato il lucchetto arrugginito: il baule è aperto!"
		"door_key_pickup":
			AudioEngine.play_key_chime()
			cause_msg = "Chiave d'ottone raccolta! Portala alla doppia porta sul fondo."
		"parlor_door_unlock":
			AudioEngine.play_door_unlock(is_future)
			cause_msg = "La porta del Salotto è aperta: attraversala verso Lo Studio!"
		"study_book_wedge":
			affects_other_era = true
			cause_msg = "I libri sono crollati: la scala è scivolata sul binario fino alla libreria destra!"
		"study_notebook":
			AudioEngine.play_paper_rustle()
			cause_msg = "Appunto sul quaderno: il contrappeso in alto a destra apre la porta dello Studio."
		"study_counterweight":
			AudioEngine.play_door_unlock(is_future)
			cause_msg = "Contrappeso sganciato! La porta dello Studio verso La Cucina è aperta."
		"kitchen_seeds_jar":
			affects_other_era = true
			cause_msg = "Il barattolo di semi si è rotto nella pozza: chissà cosa crescerà nel 2056..."
		"kitchen_pantry_crank":
			AudioEngine.play_door_unlock(is_future)
			cause_msg = "Manovella abbassata! Il catenaccio è scattato: la porta per la Sala da Musica è aperta."
		"music_turntable_play":
			AudioEngine.play_vinyl_scratch()
			cause_msg = "Il vinile gira: quattro tasti dorati del pianoforte richiamano il motivo!"
		"music_piano_1956":
			affects_other_era = true
			AudioEngine.play_piano_note(0.55, true)
			cause_msg = "Il motivo risuona nella sala: un secolo dopo la sua eco attende Nyx."
		"music_piano_2056":
			AudioEngine.play_door_unlock(is_future)
			cause_msg = "L'accordo attraversa il secolo! La porta della Sala da Musica è aperta."
		_:
			AudioEngine.play_pawstep("wood_furniture", true)

	if target_id in ["water_pitcher", "bronze_statue", "study_book_wedge", "study_counterweight", "kitchen_seeds_jar", "kitchen_pantry_crank", "music_turntable_play", "music_piano_1956", "music_piano_2056", "parlor_door_unlock"]:
		if target_id != "music_turntable_play":
			_hitstop_timer = 0.036
		_trigger_camera_micro_focus(fx_pos)
	if affects_other_era and not _capture_native:
		_spawn_time_echo_ripple(fx_pos, cat_id == "sol")
		if _touch_controls != null:
			_touch_controls.pulse_era_button()
		if hud.has_method("pulse_era_hint"):
			hud.call("pulse_era_hint")
	if not cause_msg.is_empty() and not _capture_native and hud.has_method("show_ambient_whisper"):
		hud.call("show_ambient_whisper", cause_msg)


func _trigger_camera_micro_focus(world_pos: Vector3) -> void:
	if _capture_native or GameState.reduce_camera_motion or _in_epilogue:
		return
	if _cam_focus_tween != null and _cam_focus_tween.is_valid():
		_cam_focus_tween.kill()
	_cam_focus_pos = world_pos
	_cam_focus_tween = create_tween()
	# Micro-focus cinematografico non bloccante (0.90s): avvicina FOV ~5% e sposta lo sguardo 22% verso l'evento
	_cam_focus_tween.tween_property(self, "_cam_focus_weight", 1.0, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_cam_focus_tween.tween_interval(0.20)
	_cam_focus_tween.tween_property(self, "_cam_focus_weight", 0.0, 0.44).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func _on_memory_collected(_memory_id: String, phrase: String) -> void:
	AudioEngine.play_memory_chime()
	if not _capture_native:
		AudioEngine.trigger_haptic(10)
	if hud.has_method("show_ambient_whisper"):
		hud.call("show_ambient_whisper", phrase)


func _on_remote_pose_received(cat_id: String, pos: Vector3, rot_y: float, speed: float, grounded: bool) -> void:
	if cat_id == GameState.active_cat:
		return
	_remote_target_pos = pos
	_remote_target_rot_y = rot_y
	_remote_speed = speed
	_remote_grounded = grounded
	_has_remote_pose = true


func _on_remote_meow_received(cat_id: String, pos: Vector3) -> void:
	var is_sol := (cat_id == "sol")
	AudioEngine.play_meow(is_sol)
	_spawn_meow_ripple(pos, is_sol)
	var local_partner := _cat_sol if cat_id == "nyx" else _cat_nyx
	if local_partner != null:
		local_partner.react_to_meow(pos)


func _update_cat_spectral_and_keys() -> void:
	var sol_active := (GameState.active_cat == "sol")
	_cat_sol.set_spectral(not sol_active)
	_cat_nyx.set_spectral(sol_active)

	var st := GameState.room_state
	var nyx_key := "brass" if bool(st.get("has_door_key", false)) else ""
	_cat_sol.set_carried_key("")
	_cat_nyx.set_carried_key(nyx_key)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _capture_native:
		_process_native_capture(dt)
		return
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		_update_camera(dt, _cat_sol.position if GameState.active_cat == "sol" else _cat_nyx.position)
		return
	_elapsed += dt
	_update_era_transition(dt)
	_update_dust_motes(dt)
	_update_hint_trails(dt)
	_update_memory_dust(dt)
	_update_interaction_hints(dt)
	_update_interaction_success(dt)
	_update_footprints(dt)
	if _creak_cooldown > 0.0:
		_creak_cooldown = maxf(0.0, _creak_cooldown - dt)
	if _ash_cooldown > 0.0:
		_ash_cooldown = maxf(0.0, _ash_cooldown - dt)
	if _paper_cooldown > 0.0:
		_paper_cooldown = maxf(0.0, _paper_cooldown - dt)
	if _era_hint_pulse_cd > 0.0:
		_era_hint_pulse_cd = maxf(0.0, _era_hint_pulse_cd - dt)

	# Sequenza epilogo in-engine ("Incontro dei due secoli")
	if _in_epilogue:
		GameState.timeline_blend = lerpf(GameState.timeline_blend, GameState.target_blend, clampf(1.6 * dt, 0.0, 1.0))
		_apply_era_visuals(GameState.timeline_blend)
		_epilogue_mote_timer += dt
		if _epilogue_mote_timer >= 0.24:
			_epilogue_mote_timer = 0.0
			_spawn_epilogue_duet_motes(2)
		if _current_room != null:
			var epi_feedback: Dictionary = {
				"active_cat_pos": Vector3(-1.60, 0.0, 1.55),
				"active_cat_speed": 0.0,
				"active_cat_grounded": true,
				"proximity_id": "",
				"hint_boost_id": "",
				"contact_id": "",
				"contact_ratio": 0.0,
				"capture_native": false,
			}
			_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, epi_feedback)
		_cat_sol.update_idle_visual(dt, _cat_nyx.position)
		_cat_nyx.update_idle_visual(dt, _cat_sol.position)
		_update_camera(dt, Vector3(-1.60, 0.45, 1.45))
		_update_ripples(dt)
		return

	# Transizione morbida tra 1956 (0.0) e 2056 (1.0)
	GameState.timeline_blend = lerpf(GameState.timeline_blend, GameState.target_blend, clampf(5.5 * dt, 0.0, 1.0))
	_apply_era_visuals(GameState.timeline_blend)

	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	var partner_ctrl: CatController = _cat_nyx if GameState.active_cat == "sol" else _cat_sol
	_process_feline_heat_and_ambient(dt, active_ctrl)
	_process_memories_and_hint_timer(dt, active_ctrl)
	if _current_room != null and _current_room.has_method("react_to_cat"):
		_current_room.react_to_cat(active_ctrl.position)

	if _hint_whisper_cd > 0.0:
		_hint_whisper_cd = maxf(0.0, _hint_whisper_cd - dt)

	# Hint diegetico morbido dopo 36s senza progressi: intensifica lo shimmer del solo oggetto necessario
	var hint_boost_id := ""
	if GameState.is_playing and not GameState.is_paused and _hint_idle_timer >= 36.0:
		var next_step := PuzzleLogic.get_next_required_step(GameState.room_state)
		if not next_step.is_empty():
			if String(next_step.get("cat", "")) == GameState.active_cat:
				hint_boost_id = String(next_step.get("id", ""))
			elif _era_hint_pulse_cd <= 0.0:
				_era_hint_pulse_cd = 8.5
				if _touch_controls != null:
					_touch_controls.pulse_era_button()
				if hud.has_method("pulse_era_hint"):
					hud.call("pulse_era_hint")

	_update_distant_lightning_and_thunder(dt)
	_update_echo_proximity_resonance(dt, active_ctrl, partner_ctrl)

	var feedback: Dictionary = {
		"active_cat_pos": active_ctrl.position,
		"active_cat_speed": active_ctrl.horizontal_speed,
		"active_cat_grounded": active_ctrl.grounded,
		"proximity_id": "",
		"hint_boost_id": hint_boost_id,
		"contact_id": _contact_id,
		"contact_ratio": 0.0,
		"capture_native": _capture_native,
		"lightning_flash": _lightning_flash,
	}

	var shown_world_prompt := false
	if GameState.is_playing and not GameState.is_paused and _current_room != null and not _is_transitioning:
		# Cambio epoca locale con Tab (o pulsante touch su Android / regista dailies)
		var wants_era: bool = Input.is_action_just_pressed(&"switch_era") or (_touch_controls != null and _touch_controls.consume_era_switch()) or (_dailies_director != null and bool(_dailies_director.call("consume_era_switch")))
		if wants_era:
			GameState.toggle_local_era()

		# Zampa / Miagolio (E/F/Invio, touch Zampa o regista dailies): Gerarchia a 3 livelli
		var wants_meow: bool = Input.is_action_just_pressed(&"meow") or (_touch_controls != null and _touch_controls.consume_meow()) or (_dailies_director != null and bool(_dailies_director.call("consume_meow")))
		if wants_meow:
			var is_sol := (GameState.active_cat == "sol")
			var puzzle_prox := PuzzleLogic.find_proximity_interactable(GameState.room_state, GameState.active_cat, active_ctrl.position)
			var handled_action := false
			if not puzzle_prox.is_empty():
				var p_world: Vector3 = puzzle_prox["world"] as Vector3
				var p_mode := String(puzzle_prox.get("mode", "push"))
				if p_mode == "scratch":
					active_ctrl.rotation.y = atan2(p_world.x - active_ctrl.position.x, p_world.z - active_ctrl.position.z)
					active_ctrl.trigger_playful_scratch(0.48)
				else:
					active_ctrl.trigger_paw_swipe(p_world, true)
				NetworkCoop.request_interaction(GameState.active_cat, String(puzzle_prox["id"]))
				handled_action = true
			elif _try_collect_memory_with_paw(active_ctrl):
				handled_action = true
			else:
				var paw_res := _current_room.try_paw_interaction(active_ctrl.position, active_ctrl.rotation.y, GameState.timeline_blend)
				if bool(paw_res.get("handled", false)):
					handled_action = true
					var pkind := String(paw_res.get("kind", ""))
					var ppos: Vector3 = paw_res.get("pos", active_ctrl.position) as Vector3
					match pkind:
						"bat_prop", "mushrooms", "clock_case", "prop_swipe", "prop_toggle", "prop_sway", "prop_splash":
							active_ctrl.trigger_paw_swipe(ppos, true)
						"piano_keys":
							active_ctrl.trigger_paw_swipe(ppos, true)
							if _current_room is Room4Music:
								(_current_room as Room4Music).press_piano_key_at_x(active_ctrl.position.x)
						"turntable":
							active_ctrl.trigger_paw_swipe(ppos, true)
							if _current_room is Room4Music and _current_room.has_method("toggle_turntable_pause"):
								_current_room.call("toggle_turntable_pause")
						"scratch", "prop_soft":
							active_ctrl.trigger_playful_scratch(0.50)
						"stretch":
							active_ctrl.trigger_cozy_stretch(0.80)
				else:
					var ctx_hint := PuzzleLogic.find_context_prompt(GameState.room_state, GameState.active_cat, active_ctrl.position)
					if not ctx_hint.is_empty() and not bool(ctx_hint.get("can_act", false)):
						var cworld: Vector3 = ctx_hint["world"] as Vector3
						active_ctrl.trigger_paw_swipe(cworld, true)
						_current_room.rattle_puzzle_object(String(ctx_hint.get("id", "")), cworld)
						AudioEngine.play_blocked_knock()
						if not _capture_native:
							AudioEngine.trigger_haptic(10)
						var wtxt := String(ctx_hint.get("whisper", ""))
						if not wtxt.is_empty() and hud.has_method("show_ambient_whisper"):
							hud.call("show_ambient_whisper", wtxt)
						handled_action = true
			if not handled_action:
				AudioEngine.play_meow(is_sol)
				_spawn_meow_ripple(active_ctrl.position, is_sol)
				if _hint_idle_timer >= 40.0:
					_spawn_hint_trail(active_ctrl.position, not is_sol)
					_hint_idle_timer = 0.0
				if partner_ctrl != null:
					partner_ctrl.react_to_meow(active_ctrl.position)
				GameState.meow_emitted.emit(GameState.active_cat, active_ctrl.position)
				NetworkCoop.send_meow(GameState.active_cat, active_ctrl.position)
				if is_sol and _current_room.era_props != null:
					_current_room.era_props.trigger_human_reaction()

		# Lettura input movimento proiettato sull'inquadratura a 45° della camera (o world-space dal regista dailies)
		var move_vec := Vector2.ZERO
		if _dailies_director != null:
			move_vec = _dailies_director.get("world_move_vector") as Vector2
			if move_vec.length() > 1.0:
				move_vec = move_vec.normalized()
		else:
			var raw_move := Vector2(
				Input.get_axis(&"move_left", &"move_right"),
				Input.get_axis(&"move_forward", &"move_back")
			)
			if _touch_controls != null and _touch_controls.move_vector.length_squared() > 0.0001:
				raw_move = _touch_controls.move_vector
			if raw_move.length_squared() > 0.0001:
				var cam_fwd := -camera.global_transform.basis.z
				cam_fwd.y = 0.0
				cam_fwd = cam_fwd.normalized()
				var cam_right := camera.global_transform.basis.x
				cam_right.y = 0.0
				cam_right = cam_right.normalized()
				var world_dir := cam_right * raw_move.x - cam_fwd * raw_move.y
				move_vec = Vector2(world_dir.x, world_dir.z)
				if move_vec.length() > 1.0:
					move_vec = move_vec.normalized()
		var sprinting: bool = Input.is_action_pressed(&"sprint") or (_touch_controls != null and _touch_controls.is_sprinting) or (_dailies_director != null and bool(_dailies_director.get("is_sprinting")))
		var jump_pressed: bool = Input.is_action_just_pressed(&"jump") or (_touch_controls != null and _touch_controls.consume_jump()) or (_dailies_director != null and bool(_dailies_director.call("consume_jump")))
		if GameState.active_cat == "nyx" and GameState.timeline_blend >= 0.5 and active_ctrl.grounded and active_ctrl.horizontal_speed > 0.30:
			_footprint_timer -= dt
			if _footprint_timer <= 0.0:
				_footprint_timer = 0.42
				_spawn_nyx_footprint(active_ctrl.position)

		# Prossimità curiosa + badge contestuale in-world sopra l'oggetto enigma
		var prox := PuzzleLogic.find_proximity_interactable(GameState.room_state, GameState.active_cat, active_ctrl.position)
		var ctx := prox if not prox.is_empty() else PuzzleLogic.find_context_prompt(GameState.room_state, GameState.active_cat, active_ctrl.position)
		var has_cur := not prox.is_empty()
		var cur_world: Vector3 = prox.get("world", Vector3.ZERO) if has_cur else Vector3.ZERO
		if has_cur:
			feedback["proximity_id"] = String(prox["id"])
			_spawn_interaction_hint(cur_world)
		if not ctx.is_empty() and hud.has_method("update_world_prompt"):
			var anchor_world: Vector3 = (ctx["world"] as Vector3) + Vector3(0.0, 0.32, 0.0)
			if not camera.is_position_behind(anchor_world):
				var screen_pt := camera.unproject_position(anchor_world)
				var lbl := String(ctx.get("label", ""))
				var can_act := bool(ctx.get("can_act", false))
				hud.call("update_world_prompt", true, screen_pt, lbl, can_act, GameState.active_cat == "nyx")
				shown_world_prompt = true
		if _puzzle_focus_ring != null and _puzzle_focus_mat != null:
			if has_cur:
				var ring_pulse := 0.90 + 0.12 * sin(_elapsed * 3.8)
				_puzzle_focus_ring.visible = true
				_puzzle_focus_ring.position = Vector3(cur_world.x, maxf(0.016, cur_world.y - 0.12), cur_world.z)
				_puzzle_focus_ring.scale = Vector3(0.92 * ring_pulse, 0.92 * ring_pulse, 0.92 * ring_pulse)
				var fcol := Color(1.0, 0.78, 0.42, 0.42) if GameState.active_cat == "sol" else Color(0.58, 0.84, 1.0, 0.44)
				_puzzle_focus_mat.set_shader_parameter("ring_color", fcol)
			else:
				_puzzle_focus_ring.visible = false

		var phys := active_ctrl.step_physics(
			dt, move_vec, sprinting, jump_pressed,
			_current_room, GameState.room_state,
			cur_world, has_cur
		)
		var just_landed := bool(phys.get("just_landed", false))
		if just_landed:
			_spawn_dust_motes(active_ctrl.position)
			if not _capture_native:
				AudioEngine.trigger_haptic(15)
		elif sprinting and not _was_sprinting and active_ctrl.grounded:
			_spawn_dust_motes(active_ctrl.position)
		_was_sprinting = sprinting

		# Interazioni fisiche spontanee (spinta, graffio, raccolta naturale)
		var contact := PuzzleLogic.evaluate_spontaneous_contact(
			GameState.room_state, GameState.active_cat,
			active_ctrl.position, move_vec, active_ctrl.horizontal_speed, just_landed
		)
		if contact.is_empty():
			_contact_id = ""
			_contact_charge = 0.0
			active_ctrl.is_scratching = false
		else:
			var cid := String(contact["id"])
			var req := float(contact.get("required_sec", 0.35))
			var mode := String(contact.get("mode", "push"))
			if cid != _contact_id:
				_contact_id = cid
				_contact_charge = 0.0
			_contact_charge += dt
			active_ctrl.is_scratching = (mode == "scratch")
			if mode == "scratch":
				_scratch_sfx_timer -= dt
				if _scratch_sfx_timer <= 0.0:
					_scratch_sfx_timer = 0.24
					AudioEngine.play_scratch()
			feedback["contact_id"] = cid
			feedback["contact_ratio"] = clampf(_contact_charge / maxf(0.05, req), 0.0, 1.0)
			if bool(contact.get("immediate", false)) or _contact_charge >= req:
				active_ctrl.trigger_squash(0.20)
				active_ctrl.is_scratching = false
				_contact_id = ""
				_contact_charge = 0.0
				NetworkCoop.request_interaction(GameState.active_cat, cid)

		# Interazioni sensoriali fisiche della Stanza 4 (tastiera pianoforte e giradischi)
		_process_music_room_touches(dt, active_ctrl, just_landed)

		# Sincronizzazione pose Co-op a 20 Hz
		if NetworkCoop.is_connected_coop:
			_pose_send_timer -= dt
			if _pose_send_timer <= 0.0:
				_pose_send_timer = 0.05
				NetworkCoop.send_pose(
					GameState.active_cat,
					active_ctrl.position,
					active_ctrl.rotation.y,
					active_ctrl.horizontal_speed,
					active_ctrl.grounded
				)
			if _has_remote_pose:
				partner_ctrl.update_remote_visual(dt, _remote_target_pos, _remote_target_rot_y, _remote_speed, _remote_grounded)

		# Passaggio porta d'uscita aperta -> stanza successiva con dissolvenza morbida
		if _current_room.is_cat_at_open_exit(active_ctrl.position, GameState.room_state):
			_begin_room_advance()

	if not shown_world_prompt and hud.has_method("update_world_prompt"):
		hud.call("update_world_prompt", false, Vector2.ZERO, "", false, GameState.active_cat == "nyx")
	if (not GameState.is_playing or GameState.is_paused) and _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false

	if _current_room != null:
		_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, feedback)

	if not GameState.is_playing and active_ctrl != null and partner_ctrl != null:
		active_ctrl.update_idle_visual(dt, partner_ctrl.position)
	if partner_ctrl != null:
		partner_ctrl.update_idle_visual(dt, active_ctrl.position)
	_update_camera(dt, active_ctrl.position)
	_update_ripples(dt)


func _process_music_room_touches(dt: float, cat: CatController, just_landed: bool) -> void:
	if not (_current_room is Room4Music):
		return
	var r4 := _current_room as Room4Music
	var pos := cat.position
	var is_past := (GameState.active_cat == "sol")

	if _piano_key_cooldown > 0.0:
		_piano_key_cooldown = maxf(0.0, _piano_key_cooldown - dt)
	if _turntable_cooldown > 0.0:
		_turntable_cooldown = maxf(0.0, _turntable_cooldown - dt)

	# 1. Tastiera del pianoforte (18 tasti suonabili con le zampe!)
	var on_keys := cat.grounded and pos.y >= 0.86 and absf(pos.z - 0.10) < 0.36 and absf(pos.x - Room4Music.PIANO_X) < 1.12
	if on_keys:
		var norm := clampf((pos.x - Room4Music.PIANO_X + 1.06) / 2.12, 0.0, 1.0)
		var key_idx := clampi(int(round(norm * float(Room4Music.NUM_WHITE_KEYS - 1))), 0, Room4Music.NUM_WHITE_KEYS - 1)
		if (key_idx != _last_piano_key_idx or just_landed) and _piano_key_cooldown <= 0.0:
			_last_piano_key_idx = key_idx
			_piano_key_cooldown = 0.09
			var pressed_norm := r4.press_piano_key_at_x(pos.x)
			AudioEngine.play_piano_note(pressed_norm, is_past)
			if not _capture_native:
				AudioEngine.trigger_haptic(15)
	else:
		_last_piano_key_idx = -1

	# 2. Giradischi anni '50 nel 1956 (Sol fa saltare la puntina)
	if is_past and pos.y >= 0.68 and _turntable_cooldown <= 0.0 and Vector2(pos.x + 5.48, pos.z - 2.52).length() < 0.48:
		_turntable_cooldown = 2.6
		r4.trigger_turntable_bump()
		AudioEngine.play_vinyl_scratch()


func _process_feline_heat_and_ambient(dt: float, cat: CatController) -> void:
	if GameState.is_paused or not GameState.is_playing:
		_heat_idle_timer = 0.0
		if _purring_active:
			_purring_active = false
			cat.set_purring(false)
			AudioEngine.set_purring(false)
		return

	var near_heat := false
	if cat.cat_id == "sol" and GameState.timeline_blend < 0.5:
		if GameState.get_room_id() == "room1":
			# Camino acceso a (3.6, -4.86) oppure pozza di luce calda della finestra sul tappeto
			near_heat = Vector2(cat.position.x - 3.60, cat.position.z + 4.86).length() < 1.85
			if not near_heat:
				near_heat = Vector2(cat.position.x + 2.40, cat.position.z + 1.95).length() < 1.65
		elif GameState.get_room_id() == "room3":
			near_heat = Vector2(cat.position.x + 3.85, cat.position.z + 4.42).length() < 1.85
	if cat.horizontal_speed < 0.16 and near_heat:
		_heat_idle_timer += dt
	else:
		_heat_idle_timer = 0.0
	var should_purr := cat.cat_id == "sol" and near_heat and _heat_idle_timer >= 2.2
	if should_purr != _purring_active:
		_purring_active = should_purr
		cat.set_purring(should_purr)
		AudioEngine.set_purring(should_purr)

	var paper_spots: Array[Vector2] = []
	if GameState.get_room_id() == "room1":
		paper_spots = [Vector2(-0.2, 1.1), Vector2(2.8, -0.8)]
	elif GameState.get_room_id() == "room2":
		paper_spots = [Vector2(-3.36, -4.55), Vector2(0.2, 1.25)]
	elif GameState.get_room_id() == "room3":
		paper_spots = [Vector2(-1.2, -2.2), Vector2(2.5, -3.0)]
	elif GameState.get_room_id() == "room4":
		paper_spots = [Vector2(-2.6, -0.5), Vector2(3.0, 1.0)]
	for point in paper_spots:
		if cat.horizontal_speed > 0.45 and Vector2(cat.position.x, cat.position.z).distance_to(point) < 0.48 and _paper_cooldown <= 0.0:
			_paper_cooldown = 2.2
			AudioEngine.play_paper_rustle()
			break

	if cat.cat_id == "nyx" and GameState.timeline_blend >= 0.5:
		var in_old_heat_spot := false
		if GameState.get_room_id() == "room1":
			in_old_heat_spot = Vector2(cat.position.x - 3.60, cat.position.z + 4.86).length() < 1.15
		elif GameState.get_room_id() == "room3":
			in_old_heat_spot = Vector2(cat.position.x + 3.85, cat.position.z + 4.42).length() < 1.15
		if in_old_heat_spot and cat.horizontal_speed > 0.45 and _ash_cooldown <= 0.0:
			_ash_cooldown = 1.2
			_spawn_cold_dust_motes(cat.position)

		var creak_points: Array[Vector2] = []
		if GameState.get_room_id() == "room1":
			creak_points = [Vector2(-2.1, -1.8), Vector2(2.2, 0.8)]
		elif GameState.get_room_id() == "room4":
			creak_points = [Vector2(-2.6, -1.0), Vector2(2.8, 1.2)]
		for point in creak_points:
			if cat.horizontal_speed > 0.55 and Vector2(cat.position.x, cat.position.z).distance_to(point) < 0.42 and _creak_cooldown <= 0.0:
				_creak_cooldown = 1.8
				AudioEngine.play_floor_creak()
				break


func _spawn_cold_dust_motes(world_pos: Vector3) -> void:
	for i in range(3):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.44, 0.43, randf_range(0.10, 0.16))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(randf_range(0.018, 0.030), randf_range(0.018, 0.030))
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = world_pos + Vector3(randf_range(-0.12, 0.12), 0.10, randf_range(-0.12, 0.12))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_dust_motes.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": randf_range(0.55, 0.82),
			"drift": Vector3(randf_range(-0.08, 0.08), randf_range(0.05, 0.12), randf_range(-0.08, 0.08)),
		})


func _clear_memory_nodes() -> void:
	for id in _memory_nodes.keys():
		var entry: Dictionary = _memory_nodes[id]
		var node: Node = entry.get("node") as Node
		if node != null:
			node.queue_free()
	_memory_nodes.clear()


func _build_memory_node(room_id: String) -> void:
	var id := ""
	var pos := Vector3.ZERO
	var era_visible := false

	match room_id:
		"room1":
			id = "memory_room1"
			pos = Vector3(-5.18, 0.42, -2.42)
			era_visible = GameState.active_cat == "nyx"
		"room2":
			id = "memory_room2"
			pos = Vector3(3.36, 2.06, -4.40)
			era_visible = GameState.active_cat == "nyx"
		"room3":
			id = "memory_room3"
			pos = Vector3(-2.65, 0.06, -3.55)
			era_visible = GameState.active_cat == "sol"
		"room4":
			id = "memory_room4"
			pos = Vector3(-3.15, 0.98, -0.15)
			era_visible = GameState.active_cat == "nyx"

	if id.is_empty() or GameState.memories_found.has(id):
		return

	var root := Node3D.new()
	root.name = id
	root.position = pos
	rooms_root.add_child(root)

	# Oggetto ricordo scolpito e riconoscibile per ogni stanza (mai invasivo, nascosto in screenshot capture)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.76, 0.70, 0.56, 0.98)
	glow.roughness = 0.62
	glow.emission_enabled = true
	glow.emission = Color(0.82, 0.64, 0.34) if room_id == "room3" else Color(0.46, 0.68, 0.92)
	glow.emission_energy_multiplier = 0.24
	var brass_m := MeshKit.mat(Color(0.82, 0.64, 0.26), 0.28, 0.85, null, Color(0.68, 0.50, 0.18), 0.16)
	var seal_mat := MeshKit.mat(Color(0.62, 0.20, 0.16), 0.72)

	match room_id:
		"room1":
			# Mini cornice d'ottone capovolta con foto d'epoca
			MeshKit.box(root, Vector3(0.34, 0.026, 0.26), Vector3.ZERO, brass_m, Vector3(0.0, 0.28, 0.0), false)
			MeshKit.box(root, Vector3(0.27, 0.030, 0.19), Vector3(0.0, 0.004, 0.0), glow, Vector3(0.0, 0.28, 0.0), false)
		"room2":
			# Lettera piegata con sigillo di ceralacca + piuma d'oca
			MeshKit.box(root, Vector3(0.28, 0.020, 0.20), Vector3.ZERO, glow, Vector3(0.0, 0.22, 0.0), false)
			MeshKit.cyl(root, 0.028, 0.028, 0.010, Vector3(0.0, 0.014, 0.0), seal_mat, Vector3.ZERO, 10, false)
			MeshKit.cyl(root, 0.006, 0.010, 0.24, Vector3(0.11, 0.025, -0.02), brass_m, Vector3(0.0, 0.4, PI * 0.46), 6, false)
		"room3":
			# Tazzina di porcellana sbeccata con piattino e manico
			MeshKit.cyl(root, 0.135, 0.105, 0.018, Vector3(0.0, 0.01, 0.0), glow, Vector3.ZERO, 12, false)
			MeshKit.cyl(root, 0.088, 0.064, 0.085, Vector3(0.0, 0.056, 0.0), glow, Vector3.ZERO, 12, false)
			MeshKit.cyl(root, 0.089, 0.089, 0.012, Vector3(0.0, 0.095, 0.0), brass_m, Vector3.ZERO, 12, false)
			MeshKit.box(root, Vector3(0.045, 0.045, 0.014), Vector3(0.088, 0.062, 0.0), glow, Vector3.ZERO, false)
		"room4":
			# Spartito ripiegato con fermaglio in ottone
			MeshKit.box(root, Vector3(0.36, 0.016, 0.26), Vector3.ZERO, glow, Vector3(0.0, -0.18, 0.0), false)
			MeshKit.box(root, Vector3(0.32, 0.010, 0.22), Vector3(0.01, 0.012, 0.0), glow, Vector3(0.0, -0.12, 0.0), false)
			MeshKit.box(root, Vector3(0.055, 0.014, 0.028), Vector3(-0.11, 0.020, -0.08), brass_m, Vector3(0.0, -0.15, 0.0), false)

	root.visible = era_visible and not _capture_native
	_memory_nodes[id] = {"node": root, "pos": pos, "era_visible": era_visible}


func _try_collect_memory_with_paw(cat: CatController) -> bool:
	for id in _memory_nodes.keys():
		var entry: Dictionary = _memory_nodes[id]
		var visible_in_era := (GameState.active_cat == "sol") if String(id) == "memory_room3" else (GameState.active_cat == "nyx")
		if not visible_in_era:
			continue
		var pos: Vector3 = entry["pos"] as Vector3
		if Vector2(cat.position.x - pos.x, cat.position.z - pos.z).length() < 1.35 and absf(cat.position.y - pos.y) < 0.95:
			cat.trigger_paw_swipe(pos, true)
			if GameState.collect_memory(String(id)):
				var node: Node3D = entry.get("node") as Node3D
				if node != null:
					_spawn_memory_dissolve(pos, GameState.active_cat == "nyx")
					node.queue_free()
				_memory_nodes.erase(id)
				return true
	return false


func _spawn_bond_spark_arc(from_pos: Vector3, to_pos: Vector3) -> void:
	for i in range(10):
		var t := float(i) / 9.0
		var col := Color(1.0, 0.78, 0.36, 0.82).lerp(Color(0.54, 0.78, 1.0, 0.82), t)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = MeshKit.get_radial_shadow_texture()
		mat.albedo_color = col
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.055, 0.055)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		var arc_p := from_pos.lerp(to_pos, t) + Vector3(0.0, sin(t * PI) * 0.42, 0.0)
		mi.position = arc_p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_memory_dust.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": 0.72 + float(i % 3) * 0.12,
			"drift": Vector3(randf_range(-0.14, 0.14), randf_range(0.18, 0.34), randf_range(-0.14, 0.14)),
		})


func _process_memories_and_hint_timer(dt: float, cat: CatController) -> void:
	if not GameState.is_playing or GameState.is_paused or _is_transitioning:
		return

	var signature := JSON.stringify(GameState.room_state)
	if signature != _last_room_state_signature:
		_last_room_state_signature = signature
		_hint_idle_timer = 0.0
	else:
		_hint_idle_timer += dt

	for id in _memory_nodes.keys():
		var entry: Dictionary = _memory_nodes[id]
		var visible_in_era := false
		match String(id):
			"memory_room1", "memory_room2", "memory_room4":
				visible_in_era = GameState.active_cat == "nyx"
			"memory_room3":
				visible_in_era = GameState.active_cat == "sol"
		var node: Node3D = entry.get("node") as Node3D
		if node != null:
			node.visible = visible_in_era and not _capture_native
		if not visible_in_era:
			continue
		var pos: Vector3 = entry["pos"]
		if Vector2(cat.position.x - pos.x, cat.position.z - pos.z).length() < 0.56 and absf(cat.position.y - pos.y) < 0.86:
			if GameState.collect_memory(String(id)):
				if node != null:
					_spawn_memory_dissolve(pos, GameState.active_cat == "nyx")
					node.queue_free()
					_memory_nodes.erase(id)


func _spawn_memory_dissolve(world_pos: Vector3, is_future: bool) -> void:
	for i in range(8):
		var mat := StandardMaterial3D.new()
		var col := Color(0.48, 0.70, 1.0, 0.72) if is_future else Color(1.0, 0.72, 0.38, 0.72)
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.55
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.030, 0.030)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = world_pos + Vector3(randf_range(-0.12, 0.12), randf_range(0.0, 0.18), randf_range(-0.12, 0.12))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_memory_dust.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": randf_range(0.75, 1.20),
			"drift": Vector3(randf_range(-0.10, 0.10), randf_range(0.16, 0.28), randf_range(-0.10, 0.10)),
		})


func _spawn_hint_trail(from_pos: Vector3, is_future: bool) -> void:
	var target := _get_hint_target(GameState.get_room_id(), GameState.active_cat)
	var col := Color(0.48, 0.70, 1.0, 0.78) if is_future else Color(1.0, 0.72, 0.38, 0.78)
	for i in range(12):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.58
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.018 + float(i % 3) * 0.004, 0.018 + float(i % 3) * 0.004)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = from_pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_hint_trails.append({
			"mesh": mi,
			"mat": mat,
			"start": from_pos,
			"target": target,
			"age": -float(i) * 0.055,
			"dur": 2.0,
			"offset": float(i % 5) * 0.07,
		})


func _get_hint_target(room_id: String, cat_id: String) -> Vector3:
	var prox := PuzzleLogic.find_proximity_interactable(GameState.room_state, cat_id, _cat_sol.position if cat_id == "sol" else _cat_nyx.position)
	if not prox.is_empty():
		return prox["world"]
	match room_id:
		"room1":
			return Vector3(0.0, 0.72, -4.48)
		"room2":
			return Vector3(3.36, 2.18, -4.55)
		"room3":
			return Vector3(0.84, 0.96, 0.15) if cat_id == "sol" else Vector3(5.22, 2.25, -2.65)
		_:
			return Vector3(-3.15, 1.12, -0.15)


func _update_hint_trails(dt: float) -> void:
	var i := _hint_trails.size() - 1
	while i >= 0:
		var item := _hint_trails[i]
		var age := float(item["age"]) + dt
		var dur := float(item["dur"])
		item["age"] = age
		if age >= dur:
			(item.get("mesh") as Node).queue_free()
			_hint_trails.remove_at(i)
			i -= 1
			continue
		if age < 0.0:
			i -= 1
			continue
		var t := clampf(age / dur, 0.0, 1.0)
		var start: Vector3 = item["start"]
		var target: Vector3 = item["target"]
		var base_pos := start.lerp(target, t)
		base_pos.y += sin(t * PI * 3.0 + float(item["offset"]) * 5.0) * 0.10
		var mi: MeshInstance3D = item.get("mesh")
		mi.position = base_pos
		mi.scale = Vector3.ONE * lerpf(0.70, 1.35, sin(t * PI))
		i -= 1


func _update_memory_dust(dt: float) -> void:
	var i := _memory_dust.size() - 1
	while i >= 0:
		var item := _memory_dust[i]
		var age := float(item["age"]) + dt
		var dur := float(item["dur"])
		if age >= dur:
			(item.get("mesh") as Node).queue_free()
			_memory_dust.remove_at(i)
		else:
			item["age"] = age
			var mi: MeshInstance3D = item.get("mesh")
			mi.position += (item["drift"] as Vector3) * dt
			var mat: StandardMaterial3D = item["mat"] as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = lerpf(mat.albedo_color.a, 0.0, clampf(dt * 2.8, 0.0, 1.0))
		i -= 1


func _begin_room_advance() -> void:
	if _is_transitioning or _in_epilogue:
		return
	_is_transitioning = true
	var cur_room_id: String = GameState.get_room_id()
	GameState.room_completed.emit(cur_room_id)
	AudioEngine.play_door_creak()
	if _current_room != null:
		_spawn_memory_dissolve(_current_room.exit_door_pos + Vector3(0.0, 0.85, 0.0), GameState.active_cat == "nyx")
	if _advance_tween != null and _advance_tween.is_valid():
		_advance_tween.kill()
	# Breve respiro scenografico prima del cambio stanza (o avvio diretto dell'epilogo su Stanza 4)
	_advance_tween = create_tween()
	_advance_tween.tween_interval(0.45)
	if cur_room_id == "room4":
		_advance_tween.tween_callback(func() -> void:
			_is_transitioning = false
			GameState.advance_to_next_room()
			NetworkCoop.sync_room_advance()
		)
	else:
		_advance_tween.tween_callback(func() -> void:
			if hud != null and hud.has_method("play_fade_transition"):
				hud.call("play_fade_transition", func() -> void:
					GameState.advance_to_next_room()
					NetworkCoop.sync_room_advance()
					_is_transitioning = false
				)
			else:
				GameState.advance_to_next_room()
				NetworkCoop.sync_room_advance()
				_is_transitioning = false
		)


func _trigger_era_transition(is_future: bool) -> void:
	if _capture_native:
		_era_transition_t = 0.0
		if _era_overlay_mat != null:
			_era_overlay_mat.set_shader_parameter("alpha", 0.0)
		return
	_era_transition_t = ERA_TRANSITION_DUR
	_era_transition_dir = 1.0 if is_future else -1.0
	AudioEngine.play_era_shift(is_future)
	AudioEngine.trigger_haptic(25)


func _update_era_transition(dt: float) -> void:
	if _capture_native or _era_transition_t <= 0.0:
		_era_transition_t = 0.0
		if _era_overlay_mat != null:
			_era_overlay_mat.set_shader_parameter("alpha", 0.0)
		return
	_era_transition_t = maxf(0.0, _era_transition_t - dt)
	var progress := clampf(1.0 - (_era_transition_t / ERA_TRANSITION_DUR), 0.0, 1.0)
	var pulse := sin(progress * PI)
	if _era_overlay_mat != null:
		var warm_amber := Color(0.96, 0.67, 0.30, 1.0)
		var lunar_indigo := Color(0.32, 0.52, 0.92, 1.0)
		var tint_from := warm_amber if _era_transition_dir > 0.0 else lunar_indigo
		var tint_to := lunar_indigo if _era_transition_dir > 0.0 else warm_amber
		_era_overlay_mat.set_shader_parameter("tint_from", tint_from)
		_era_overlay_mat.set_shader_parameter("tint_to", tint_to)
		_era_overlay_mat.set_shader_parameter("alpha", pulse * 0.35)
		_era_overlay_mat.set_shader_parameter("wave", progress)


func _show_whisper_once(key: String, text: String) -> void:
	if bool(_whisper_shown.get(key, false)):
		return
	_whisper_shown[key] = true
	if hud.has_method("show_ambient_whisper"):
		hud.call("show_ambient_whisper", text)


var _interaction_hint_last_pos: Vector3 = Vector3.ZERO
var _interaction_hint_active: bool = false


func _spawn_interaction_success(world_pos: Vector3) -> void:
	var col := Color(1.0, 0.68, 0.34, 0.62) if GameState.active_cat == "sol" else Color(0.62, 0.78, 1.0, 0.66)
	for i in range(6):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.32
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.022, 0.022)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = world_pos + Vector3(randf_range(-0.12, 0.12), 0.10 + float(i) * 0.04, randf_range(-0.12, 0.12))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_interaction_success_nodes.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": 0.45,
		})


func _update_interaction_success(dt: float) -> void:
	var i := _interaction_success_nodes.size() - 1
	while i >= 0:
		var item: Dictionary = _interaction_success_nodes[i]
		var age := float(item["age"]) + dt
		if age >= float(item["dur"]):
			(item.get("mesh") as Node).queue_free()
			_interaction_success_nodes.remove_at(i)
		else:
			item["age"] = age
			var mi: MeshInstance3D = item.get("mesh")
			mi.position.y += dt * 0.20
			mi.scale = Vector3.ONE * lerpf(0.70, 1.30, age / float(item["dur"]))
			var mat: StandardMaterial3D = item["mat"]
			mat.albedo_color.a = (1.0 - age / float(item["dur"])) * 0.62
		i -= 1


func _spawn_interaction_hint(world_pos: Vector3) -> void:
	if _interaction_hint_active:
		return
	_interaction_hint_active = true
	var col := Color(1.0, 0.68, 0.34, 0.54) if GameState.active_cat == "sol" else Color(0.62, 0.78, 1.0, 0.58)
	for i in range(4):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.28
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.028 + float(i) * 0.008, 0.028 + float(i) * 0.008)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = world_pos + Vector3(randf_range(-0.10, 0.10), 0.18 + float(i) * 0.08, randf_range(-0.10, 0.10))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_interaction_hint_nodes.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": 0.62,
		})


func _update_interaction_hints(dt: float) -> void:
	var i := _interaction_hint_nodes.size() - 1
	while i >= 0:
		var item: Dictionary = _interaction_hint_nodes[i]
		var age := float(item["age"]) + dt
		if age >= float(item["dur"]):
			(item.get("mesh") as Node).queue_free()
			_interaction_hint_nodes.remove_at(i)
			i -= 1
		else:
			item["age"] = age
			var mi: MeshInstance3D = item.get("mesh")
			mi.position.y += dt * 0.12
			var mat: StandardMaterial3D = item["mat"]
			mat.albedo_color.a = (1.0 - age / float(item["dur"])) * 0.50
			i -= 1
	if _interaction_hint_nodes.is_empty():
		_interaction_hint_active = false


func _spawn_nyx_footprint(world_pos: Vector3) -> void:
	if _footprints.size() >= 12:
		var oldest: Dictionary = _footprints.pop_front()
		(oldest.get("mesh") as Node).queue_free()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.48, 0.58, 0.26)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.10, 0.055)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(world_pos.x, 0.012, world_pos.z)
	mi.rotation.x = -PI * 0.5
	mi.rotation.z = _cat_nyx.rotation.y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx_root.add_child(mi)
	_footprints.append({"mesh": mi, "mat": mat, "age": 0.0, "dur": 2.5})


func _update_footprints(dt: float) -> void:
	var i := _footprints.size() - 1
	while i >= 0:
		var item: Dictionary = _footprints[i]
		var age := float(item["age"]) + dt
		if age >= float(item["dur"]):
			(item.get("mesh") as Node).queue_free()
			_footprints.remove_at(i)
		else:
			item["age"] = age
			var mat: StandardMaterial3D = item["mat"]
			mat.albedo_color.a = lerpf(0.26, 0.0, age / float(item["dur"]))
		i -= 1


func _spawn_dust_motes(world_pos: Vector3) -> void:
	var count := 4
	for i in range(count):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.52, 0.48, 0.40, randf_range(0.12, 0.20))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(randf_range(0.018, 0.034), randf_range(0.018, 0.034))
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = world_pos + Vector3(randf_range(-0.18, 0.18), 0.06, randf_range(-0.16, 0.16))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		_dust_motes.append({
			"mesh": mi,
			"mat": mat,
			"age": 0.0,
			"dur": randf_range(0.38, 0.58),
			"drift": Vector3(randf_range(-0.12, 0.12), randf_range(0.10, 0.18), randf_range(-0.12, 0.12)),
		})


func _update_dust_motes(dt: float) -> void:
	var i := _dust_motes.size() - 1
	while i >= 0:
		var item := _dust_motes[i]
		var age := float(item["age"]) + dt
		var dur := float(item["dur"])
		if age >= dur:
			(item.get("mesh") as Node).queue_free()
			_dust_motes.remove_at(i)
		else:
			item["age"] = age
			var t := age / dur
			var mi: MeshInstance3D = item.get("mesh")
			mi.position += (item["drift"] as Vector3) * dt
			mi.scale = Vector3.ONE * lerpf(0.65, 1.35, t)
			var mat: StandardMaterial3D = item["mat"] as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = lerpf(mat.albedo_color.a, 0.0, clampf(dt * 3.8, 0.0, 1.0))
		i -= 1


func _apply_era_visuals(blend: float) -> void:
	var bg_past := Color(0.022, 0.015, 0.020)
	var bg_fut := Color(0.012, 0.022, 0.044)
	_env.background_color = bg_past.lerp(bg_fut, blend)
	# Ombre ricche e leggibili: prugna/cacao nel 1956, blu petrolio/indaco lunare nel 2056
	if _hemi_sky_mat != null:
		_hemi_sky_mat.sky_top_color = Color(0.46, 0.28, 0.19).lerp(Color(0.16, 0.28, 0.46), blend)
		_hemi_sky_mat.sky_horizon_color = Color(0.32, 0.18, 0.14).lerp(Color(0.11, 0.21, 0.36), blend)
		_hemi_sky_mat.ground_horizon_color = Color(0.22, 0.11, 0.13).lerp(Color(0.07, 0.13, 0.24), blend)
		_hemi_sky_mat.ground_bottom_color = Color(0.16, 0.08, 0.11).lerp(Color(0.05, 0.09, 0.18), blend)
	_env.ambient_light_color = Color(0.38, 0.24, 0.19).lerp(Color(0.14, 0.24, 0.40), blend)
	_env.ambient_light_energy = lerpf(0.24, 0.28, blend)
	_env.fog_light_color = Color(0.14, 0.08, 0.065).lerp(Color(0.055, 0.105, 0.175), blend)
	_env.fog_density = lerpf(0.011, 0.014, blend)
	_env.tonemap_exposure = 1.05
	if _is_desktop_forward:
		_env.volumetric_fog_albedo = Color(0.84, 0.62, 0.42).lerp(Color(0.36, 0.56, 0.80), blend)
		_env.volumetric_fog_emission = Color(0.14, 0.08, 0.04).lerp(Color(0.04, 0.09, 0.16), blend)

	# Luce radente morbida: accompagna il chiaroscuro lasciando scure le ombre del pavimento 2056
	sun_moon_light.light_color = Color(0.98, 0.78, 0.48).lerp(Color(0.68, 0.80, 0.96), blend)
	sun_moon_light.light_energy = lerpf(0.24, 0.42, blend)
	sun_moon_light.light_specular = lerpf(0.32, 0.30, blend)
	sun_moon_light.shadow_enabled = true
	if fill_light != null:
		fill_light.light_energy = 0.0
		fill_light.visible = false
	if _cat_sol != null:
		_cat_sol.update_era_shadow(blend)
	if _cat_nyx != null:
		_cat_nyx.update_era_shadow(blend)
	if _cinematic_grade_mat != null:
		_cinematic_grade_mat.set_shader_parameter("timeline", blend)
		_cinematic_grade_mat.set_shader_parameter("grain_strength", lerpf(0.064, 0.072, blend))
		_cinematic_grade_mat.set_shader_parameter("paper_strength", 0.025)
		_cinematic_grade_mat.set_shader_parameter("vignette_strength", lerpf(0.26, 0.30, blend))


func _update_camera(dt: float, focus_pos: Vector3) -> void:
	# Ottica teleobiettivo morbida (FOV 28°, KEEP_HEIGHT): elimina distorsione grandangolare su 20:9
	# e ingrandisce gatti e mobili (~30% piu presenti) con follow morbido e clampato ai muri.
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var viewport_aspect := get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.y)
	var ultrawide := viewport_aspect > 1.85

	_epilogue_cam_blend = lerpf(_epilogue_cam_blend, 1.0 if _in_epilogue else 0.0, clampf(2.2 * dt, 0.0, 1.0))

	# Respiro impercettibile della camera sul titolo vivo (si azzera morbido entrando in gioco o con moto ridotto)
	var title_breath_x := 0.0 if GameState.reduce_camera_motion else sin(_elapsed * 0.22) * 0.18
	var title_breath_z := 0.0 if GameState.reduce_camera_motion else cos(_elapsed * 0.17) * 0.12
	var target_fx := clampf(focus_pos.x * 0.42, -1.75, 1.75) if GameState.is_playing else title_breath_x
	var target_fz := clampf(focus_pos.z * 0.36, -1.25, 1.35) if GameState.is_playing else title_breath_z
	var follow_lerp := clampf(2.8 * dt, 0.0, 1.0)
	_cam_follow_x = lerpf(_cam_follow_x, target_fx, follow_lerp)
	_cam_follow_z = lerpf(_cam_follow_z, target_fz, follow_lerp)

	var look_at_pt := Vector3(
		-0.20 + _cam_follow_x,
		1.15 if GameState.is_playing else 1.06,
		-0.55 + _cam_follow_z
	)
	var focus_w := 0.0 if (_capture_native or GameState.reduce_camera_motion or _in_epilogue or not GameState.is_playing) else _cam_focus_weight
	if focus_w > 0.001:
		var event_look := Vector3(
			clampf(_cam_focus_pos.x, -4.8, 4.8),
			clampf(_cam_focus_pos.y + 0.35, 0.75, 2.25),
			clampf(_cam_focus_pos.z, -4.2, 3.2)
		)
		look_at_pt = look_at_pt.lerp(event_look, focus_w * 0.23)

	var cam_offset := Vector3(
		4.25,
		7.55 + (0.14 if ultrawide else 0.0),
		13.45 + (0.28 if ultrawide else 0.0)
	)
	if _epilogue_cam_blend > 0.001:
		var epi_look := Vector3(-1.60, 0.72, 1.05)
		var epi_offset := Vector3(3.10, 5.45 + (0.10 if ultrawide else 0.0), 9.85 + (0.22 if ultrawide else 0.0))
		look_at_pt = look_at_pt.lerp(epi_look, _epilogue_cam_blend)
		cam_offset = cam_offset.lerp(epi_offset, _epilogue_cam_blend)

	var target_cam := look_at_pt + cam_offset
	if not GameState.is_playing and not _in_epilogue:
		target_cam += Vector3(0.20, 0.35, 0.65)
	camera.position = camera.position.lerp(target_cam, clampf(3.0 * dt, 0.0, 1.0))

	var target_fov := BASE_CAMERA_FOV - focus_w * (BASE_CAMERA_FOV * 0.052)
	if _era_transition_t > 0.0 and not _capture_native:
		var era_prog := clampf(1.0 - (_era_transition_t / ERA_TRANSITION_DUR), 0.0, 1.0)
		var era_pulse := sin(era_prog * PI)
		var motion_scale := 0.0 if GameState.reduce_camera_motion else 1.0
		camera.fov = target_fov + era_pulse * _era_transition_dir * 0.95 * motion_scale
	else:
		camera.fov = lerpf(camera.fov, target_fov, clampf(9.0 * dt, 0.0, 1.0))

	var shake_off := Vector3.ZERO
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - dt)
		var decay := _shake_time / maxf(0.01, _shake_duration)
		var amp := _shake_intensity * decay
		shake_off = Vector3(
			sin(_elapsed * 64.0) * amp,
			cos(_elapsed * 52.0) * amp * 0.72,
			sin(_elapsed * 44.0) * amp * 0.40
		)
		if _shake_time <= 0.0:
			_shake_intensity = 0.0
	_update_foreground_framing(focus_pos)
	camera.look_at(look_at_pt + shake_off, Vector3.UP)


func _spawn_meow_ripple(world_pos: Vector3, is_sol: bool) -> void:
	var col := Color(1.0, 0.76, 0.34, 0.78) if is_sol else Color(0.48, 0.74, 1.0, 0.78)
	var sh := _meow_ripple_shader
	if sh == null:
		sh = load("res://shaders/meow_ripple.gdshader") as Shader
		_meow_ripple_shader = sh
	if sh == null:
		return
	var rmat := ShaderMaterial.new()
	rmat.shader = sh
	rmat.set_shader_parameter("ring_color", col)
	rmat.set_shader_parameter("softness", 0.16)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = rmat
	mi.position = Vector3(world_pos.x, world_pos.y + 0.035, world_pos.z)
	mi.rotation.x = -PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx_root.add_child(mi)
	_ripples.append({"mesh": mi, "mat": rmat, "age": 0.0, "dur": 1.05, "max_scale": 5.2, "col_start": col, "col_end": col})


func _spawn_time_echo_ripple(world_pos: Vector3, from_past: bool) -> void:
	var sh := _meow_ripple_shader
	if sh == null:
		sh = load("res://shaders/meow_ripple.gdshader") as Shader
		_meow_ripple_shader = sh
	if sh == null:
		return
	var col_a := Color(1.0, 0.80, 0.36, 0.88) if from_past else Color(0.56, 0.82, 1.0, 0.88)
	var col_b := Color(0.48, 0.74, 1.0, 0.88) if from_past else Color(1.0, 0.78, 0.38, 0.88)
	var rmat := ShaderMaterial.new()
	rmat.shader = sh
	rmat.set_shader_parameter("ring_color", col_a)
	rmat.set_shader_parameter("softness", 0.22)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = rmat
	mi.position = Vector3(world_pos.x, maxf(0.04, world_pos.y + 0.05), world_pos.z)
	mi.rotation.x = -PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx_root.add_child(mi)
	_ripples.append({"mesh": mi, "mat": rmat, "age": 0.0, "dur": 0.65, "max_scale": 4.2, "col_start": col_a, "col_end": col_b})


func _update_distant_lightning_and_thunder(dt: float) -> void:
	if _capture_native or not GameState.is_playing or GameState.is_paused or GameState.timeline_blend < 0.55:
		_lightning_flash = 0.0
		_lightning_seq_timer = -1.0
		_thunder_delay_timer = -1.0
		return
	if _thunder_delay_timer >= 0.0:
		_thunder_delay_timer -= dt
		if _thunder_delay_timer <= 0.0:
			_thunder_delay_timer = -1.0
			AudioEngine.play_distant_thunder()
	if _lightning_seq_timer >= 0.0:
		_lightning_seq_timer += dt
		# Doppio respiro blu-argento (0.12s + breve pausa + 0.12s)
		if _lightning_seq_timer < 0.12:
			_lightning_flash = sin((_lightning_seq_timer / 0.12) * PI)
		elif _lightning_seq_timer < 0.21:
			_lightning_flash = 0.0
		elif _lightning_seq_timer < 0.33:
			_lightning_flash = sin(((_lightning_seq_timer - 0.21) / 0.12) * PI) * 0.85
		else:
			_lightning_flash = 0.0
			_lightning_seq_timer = -1.0
	else:
		_lightning_flash = 0.0
		_lightning_next_timer -= dt
		if _lightning_next_timer <= 0.0:
			_lightning_next_timer = randf_range(16.0, 24.0)
			_lightning_seq_timer = 0.0
			_thunder_delay_timer = 1.4


func _update_echo_proximity_resonance(dt: float, active_ctrl: CatController, partner_ctrl: CatController) -> void:
	if _echo_res_sound_cd > 0.0:
		_echo_res_sound_cd = maxf(0.0, _echo_res_sound_cd - dt)
	if active_ctrl == null or partner_ctrl == null or not GameState.is_playing or GameState.is_paused:
		if active_ctrl != null:
			active_ctrl.set_echo_look_target(false, Vector3.ZERO)
		if partner_ctrl != null:
			partner_ctrl.set_echo_look_target(false, Vector3.ZERO)
		return
	var dist := active_ctrl.position.distance_to(partner_ctrl.position)
	if dist <= 2.0:
		active_ctrl.set_echo_look_target(true, partner_ctrl.position + Vector3(0.0, 0.28, 0.0))
		partner_ctrl.set_echo_look_target(true, active_ctrl.position + Vector3(0.0, 0.28, 0.0))
		if not _capture_native:
			_echo_res_spark_timer -= dt
			if _echo_res_spark_timer <= 0.0:
				_echo_res_spark_timer = 2.4
				_spawn_bond_spark_arc(
					active_ctrl.position + Vector3(0.0, 0.34, 0.0),
					partner_ctrl.position + Vector3(0.0, 0.34, 0.0)
				)
			if _echo_res_sound_cd <= 0.0:
				_echo_res_sound_cd = 8.0
				AudioEngine.play_bond_resonance()
	else:
		active_ctrl.set_echo_look_target(false, Vector3.ZERO)
		partner_ctrl.set_echo_look_target(false, Vector3.ZERO)
		_echo_res_spark_timer = 0.3


func _update_ripples(dt: float) -> void:
	var i := _ripples.size() - 1
	while i >= 0:
		var r := _ripples[i]
		var age: float = float(r["age"]) + dt
		var dur: float = float(r["dur"])
		if age >= dur:
			(r["mesh"] as Node).queue_free()
			_ripples.remove_at(i)
		else:
			r["age"] = age
			var t := age / dur
			var mi: MeshInstance3D = r["mesh"]
			var max_sc := float(r.get("max_scale", 5.2))
			mi.scale = Vector3.ONE * lerpf(0.65, max_sc, t)
			var smat: ShaderMaterial = r["mat"] as ShaderMaterial
			if smat != null:
				var c0: Color = r.get("col_start", Color.WHITE) as Color
				var c1: Color = r.get("col_end", c0) as Color
				var cur_c := c0.lerp(c1, t)
				cur_c.a = (1.0 - t) * 0.82
				smat.set_shader_parameter("ring_color", cur_c)
				smat.set_shader_parameter("alpha", (1.0 - t) * 0.78)
		i -= 1
