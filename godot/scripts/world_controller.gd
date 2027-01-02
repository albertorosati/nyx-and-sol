extends Node3D

## Controller Principale della Scena 3D di Nyx & Sol (Main.tscn)
## Gestisce diorama attivo, atmosfera 1956 <-> 2056, camera semi-isometrica,
## i due gatti (Sol & Nyx), interazioni fisiche spontanee (zero tasto E), pianoforte suonabile,
## onde di miagolio (Q), transizioni stanza e sincronizzazione Co-op ENet.

const BASE_CAMERA_FOV: float = 35.0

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
var _heat_idle_timer: float = 0.0
var _purring_active: bool = false
var _creak_cooldown: float = 0.0
var _ash_cooldown: float = 0.0
var _paper_cooldown: float = 0.0
var _capture_native: bool = false
var _capture_workbench: bool = false
var _workbench_runner: WorkbenchRunner = null
var _capture_stanza1: bool = false
var _stanza1_capture_runner: CaptureStanza1 = null
var _capture_wait_frames: int = 0
var _capture_room_index: int = 0
var _capture_epoch_index: int = 0
var _memory_nodes: Dictionary = {}
var _memory_dust: Array[Dictionary] = []
var _foreground_root: Node3D
var _foreground_top: MeshInstance3D
var _foreground_cam_root: Node3D
var _foreground_corner_l: Node3D
var _foreground_corner_r: Node3D
var _foreground_ivy_2056: Node3D
var _cam_land_dip_t: float = 0.0
var _cam_land_dip_amp: float = 0.0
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
var _puzzle_focus_mat: StandardMaterial3D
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
const ERA_TRANSITION_DUR: float = 0.55
const ERA_FOV_BREATH_DUR: float = 0.45
const TIME_RIPPLE_MAX_RADIUS: float = 12.0
var _time_ripple_mesh: MeshInstance3D = null
var _time_ripple_mat: ShaderMaterial = null
var _time_ripple_origin: Vector3 = Vector3.ZERO
var _time_ripple_sparks: Array[Dictionary] = []
var _era_fov_t: float = 0.0
var _in_credits: bool = false
var _credits_stop_idx: int = 0
var _credits_stop_timer: float = 0.0
var _credits_elapsed: float = 0.0
const CREDITS_STOP_DUR: float = 9.5
var _capture_steam_kit: bool = false
var _steam_kit_idx: int = 0
var _steam_kit_wait: int = 0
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
var _cam_look_ahead_x: float = 0.0
var _cam_look_ahead_z: float = 0.0
var _title_cam_blend: float = 0.0
var _title_entry_tween: Tween
var _echo_guide_cd: float = 0.0
var _echo_guide_look_timer: float = 0.0
var _echo_guide_target: Vector3 = Vector3.ZERO
var _first_echo_pulsed: bool = false
var _epilogue_rain_calm: float = 0.0
var _epilogue_elapsed: float = 0.0
var _epilogue_nose_touched: bool = false
var _cat_call_cd: float = 0.0
var _echo_reply_timer: float = -1.0
var _echo_reply_is_sol: bool = false
var _echo_reply_pos: Vector3 = Vector3.ZERO
var _observe_mode: bool = false
var _observe_pan: Vector2 = Vector2.ZERO
var _echo_toy_cd: float = 0.0
var _piano_echo_cd: float = 0.0
var _shared_nap_timer: float = 0.0
var _shared_nap_spark_cd: float = 0.0
var _shared_nap_active: bool = false
var _comfort_idle_timer: float = 0.0
var _cat_call_hold_timer: float = 0.0
var _nap_cam_blend: float = 0.0
var _high_cam_blend: float = 0.0
var _nap_purring: bool = false
var _onb_move_timer: float = 0.0
var _onb_echo_unlocked: bool = false
var _observe_zoom: float = 1.0
var _observe_drag_active: bool = false
var _observe_last_drag: Vector2 = Vector2.ZERO
var _paw_hold_active: bool = false
var _paw_hold_timer: float = 0.0
var _paw_hold_fired: bool = false
var _paw_hold_target: Dictionary = {}
var _paw_last_tap_time: float = -10.0
var _era_switch_cooldown: float = 0.0
var _dropped_item_nodes: Array[Node3D] = []
var _dropped_items_signature: String = ""
const PAW_HOLD_THRESHOLD: float = 0.40
const ERA_SWITCH_COOLDOWN: float = 0.35
var _rub_cooldown: float = 0.0
var _last_sound_pos: Vector3 = Vector3.ZERO
var _last_sound_timer: float = 0.0
var _r4_consec_notes: Array[int] = []
var _r4_chord_secret_fired: bool = false
var _mirror_meow_pulse: float = 0.0
var _verify_playthrough: bool = false
var _audit_materials: bool = false
var _sintonia_active: bool = false
var _sintonia_timer: float = 0.0
var _sintonia_cooldown: float = 0.0
var _sintonia_idle_timer: float = 0.0
var _sintonia_particles: CPUParticles3D = null
var _sintonia_glow_tex: ImageTexture = null
var _volumetric_fog_active: bool = false
var _door_reentry_cooldown: float = 0.0
var _resonance_waves: Array[Dictionary] = []
var _resonance_halos: Array[Dictionary] = []
var _last_resonance_count: int = 0
var _probe_last_era_fut: bool = false
var _probe_settle_tween: Tween = null



func _ready() -> void:
	_capture_workbench = GameState.is_workbench_mode()
	if _capture_workbench:
		if hud != null:
			hud.visible = false
		if world_env != null:
			world_env.queue_free()
		if sun_moon_light != null:
			sun_moon_light.visible = false
		if fill_light != null:
			fill_light.visible = false
		if camera != null:
			camera.current = false
		if rooms_root != null:
			rooms_root.visible = false
		if cats_root != null:
			cats_root.visible = false
		if vfx_root != null:
			vfx_root.visible = false
		_workbench_runner = WorkbenchRunner.new()
		add_child(_workbench_runner)
		_workbench_runner.setup()
		return

	_meow_ripple_shader = load("res://shaders/meow_ripple.gdshader") as Shader
	_setup_environment()
	_setup_era_overlay()
	_setup_cats()
	_setup_foreground_framing()
	_setup_puzzle_focus_ring()

	var cmd_args := OS.get_cmdline_args()
	var usr_args := OS.get_cmdline_user_args()
	_capture_native = cmd_args.has("--capture-native-screenshots") or usr_args.has("--capture-native-screenshots")
	_capture_workbench = (
		cmd_args.has("--capture-workbench")
		or usr_args.has("--capture-workbench")
		or WorkbenchRunner.is_workbench_props_requested()
	)
	_verify_playthrough = GameState.is_verify_playthrough_mode()
	_audit_materials = GameState.is_audit_materials_mode()
	_capture_steam_kit = GameState.is_steam_kit_mode()
	_capture_stanza1 = GameState.is_capture_stanza1_mode()
	_dailies_mode = GameState.is_dailies_mode() and not _capture_native and not _capture_workbench and not _verify_playthrough and not _audit_materials and not _capture_steam_kit and not _capture_stanza1
	if not _capture_native and not _dailies_mode and not _capture_workbench and not _verify_playthrough and not _audit_materials and not _capture_steam_kit and not _capture_stanza1:
		_touch_controls = TouchControls.new()
		add_child(_touch_controls)

	GameState.room_changed.connect(_on_room_changed)
	GameState.era_changed.connect(_on_era_changed)
	GameState.interaction_applied.connect(_on_interaction_applied)
	GameState.state_updated.connect(_on_state_updated)
	GameState.game_finished.connect(_on_game_finished)
	GameState.memory_collected.connect(_on_memory_collected)
	SettingsManager.settings_changed.connect(_apply_graphics_quality)

	NetworkCoop.remote_pose_received.connect(_on_remote_pose_received)
	NetworkCoop.remote_meow_received.connect(_on_remote_meow_received)

	if hud != null:
		if hud.has_signal(&"title_play_requested"):
			hud.connect(&"title_play_requested", _on_title_play_requested)
		if hud.has_signal(&"epilogue_explore_requested"):
			hud.connect(&"epilogue_explore_requested", _on_epilogue_explore_requested)
		if hud.has_signal(&"epilogue_title_requested"):
			hud.connect(&"epilogue_title_requested", _on_epilogue_title_requested)
		if hud.has_signal(&"observe_mode_changed"):
			hud.connect(&"observe_mode_changed", _on_observe_mode_changed)
		if hud.has_signal(&"credits_requested"):
			hud.connect(&"credits_requested", _on_credits_requested)
		if hud.has_signal(&"credits_finished"):
			hud.connect(&"credits_finished", _on_credits_finished)

	if WorkbenchRunner.is_workbench_props_requested():
		if hud != null:
			hud.visible = false
		if _cat_sol != null:
			_cat_sol.visible = false
		if _cat_nyx != null:
			_cat_nyx.visible = false
		var wb := WorkbenchRunner.new()
		add_child(wb)
		wb.setup_stage(camera, sun_moon_light, _env)
		set_process(false)
		set_physics_process(false)
		return
	elif _capture_stanza1:
		if hud != null:
			hud.visible = false
		_start_stanza1_capture()
	elif _capture_steam_kit:
		if hud != null:
			hud.visible = false
		_start_steam_kit_capture()
	elif _capture_native:
		hud.visible = false
		_start_native_capture()
	elif _verify_playthrough or _audit_materials:
		if hud != null:
			hud.visible = false
		_load_room("room1")
		_apply_era_visuals(0.0)
		var verifier := PlaythroughVerifier.new()
		add_child(verifier)
		verifier.start(self, _audit_materials and not _verify_playthrough)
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
	_apply_graphics_quality()
	if _dailies_mode or _capture_native:
		var mode_tag: String = "dailies" if _dailies_mode else "native-screenshots"
		var rend_tag: String = "forward_plus" if _is_desktop_forward else "gl_compatibility"
		var gpu_name: String = RenderingServer.get_video_adapter_name()
		print("[RENDERER] mode=%s renderer=%s adapter=%s filmic_lut=on dof=%s vol_fog=%s ao_strips=on pbr=on" % [
			mode_tag,
			rend_tag,
			gpu_name,
			"on" if (_cam_attrs != null and _is_desktop_forward) else "off",
			"on" if _volumetric_fog_active else "off",
		])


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

	# Sfera 3D espansiva Time-Ripple centrata sul gatto attivo (blend_add, cull_front, cast_shadow OFF)
	var ripple_sh := load("res://shaders/time_ripple.gdshader") as Shader
	if ripple_sh != null:
		var sph := SphereMesh.new()
		sph.radius = 1.0
		sph.height = 2.0
		sph.radial_segments = 28
		sph.rings = 16
		_time_ripple_mesh = MeshInstance3D.new()
		_time_ripple_mesh.name = "TimeRippleSphere"
		_time_ripple_mesh.mesh = sph
		_time_ripple_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_time_ripple_mesh.visible = false
		_time_ripple_mat = ShaderMaterial.new()
		_time_ripple_mat.shader = ripple_sh
		_time_ripple_mat.set_shader_parameter("progress", 0.0)
		_time_ripple_mat.set_shader_parameter("intensity", 1.0)
		_time_ripple_mesh.material_override = _time_ripple_mat
		vfx_root.add_child(_time_ripple_mesh)


var _cinematic_grade_mat: ShaderMaterial
var _hemi_sky_mat: ProceduralSkyMaterial
var _is_desktop_forward: bool = false
var _cam_attrs: CameraAttributesPractical = null
var _filmic_lut_img: Image = null
var _filmic_lut_tex: ImageTexture = null
var _last_lut_blend: float = -1.0


func _ensure_filmic_lut(blend: float) -> void:
	# Su gl_compatibility (WebGL2 / Android / GLES3) aggiornare a runtime una ImageTexture 256x1
	# assegnata a Environment.adjustment_color_correction puo corrompere il tonemapper post-process
	# (schermo nero + solo vignette/grana 2D). Lo stile 1956/2056 e' gia calibrato in nyx_sol_surface.gdshader
	# e LightingDirector, quindi la LUT dinamica resta attiva solo su Desktop Forward+ (Vulkan, RGBA8).
	if not _is_desktop_forward:
		if _env != null and _env.adjustment_color_correction != null:
			_env.adjustment_color_correction = null
		return
	var b: float = clampf(blend, 0.0, 1.0)
	if _filmic_lut_tex != null and absf(b - _last_lut_blend) < 0.018:
		return
	_last_lut_blend = b
	if _filmic_lut_img == null:
		_filmic_lut_img = Image.create(256, 1, false, Image.FORMAT_RGBA8)
	# Filmic Lift (stampa pellicola opaca): solleva il nero #000000 a ~0.025-0.035 con split-toning discreto
	# 1956: nero petrolio-carbone (0.026, 0.029, 0.034), ombre leggermente petrolio, alte luci avorio caldo
	# 2056: nero blu-notte profondo (0.022, 0.030, 0.046), medi smeraldo nitidi, alte luci argento-perla
	var lift_r: float = lerpf(0.026, 0.022, b)
	var lift_g: float = lerpf(0.029, 0.030, b)
	var lift_b: float = lerpf(0.034, 0.046, b)
	var sh_r: float = lerpf(-0.008, -0.010, b)
	var sh_g: float = lerpf(0.002, -0.001, b)
	var sh_b: float = lerpf(0.011, 0.015, b)
	var mid_r: float = lerpf(0.000, -0.004, b)
	var mid_g: float = lerpf(0.000, 0.009, b)
	var mid_b: float = lerpf(0.000, 0.004, b)
	var hi_r: float = lerpf(0.014, -0.008, b)
	var hi_g: float = lerpf(0.005, 0.004, b)
	var hi_b: float = lerpf(-0.015, 0.016, b)
	for i in range(256):
		var x: float = float(i) / 255.0
		var inv_x: float = 1.0 - x
		# Toe cubico: solleva solo i neri profondi senza mai rendere grigi i mezzitoni
		var toe_w: float = inv_x * inv_x * inv_x
		var shadow_bell: float = sin(clampf(x / 0.45, 0.0, 1.0) * PI)
		var mid_bell: float = sin(clampf((x - 0.18) / 0.56, 0.0, 1.0) * PI)
		var high_bell: float = sin(clampf((x - 0.52) / 0.48, 0.0, 1.0) * PI)
		var r: float = x + lift_r * toe_w + sh_r * shadow_bell + mid_r * mid_bell + hi_r * high_bell
		var g: float = x + lift_g * toe_w + sh_g * shadow_bell + mid_g * mid_bell + hi_g * high_bell
		var bl: float = x + lift_b * toe_w + sh_b * shadow_bell + mid_b * mid_bell + hi_b * high_bell
		# Spalla morbida da stampa fotografica opaca (evita bianchi digitali taglienti)
		if r > 0.96:
			r = 0.96 + (r - 0.96) * 0.55
		if g > 0.96:
			g = 0.96 + (g - 0.96) * 0.55
		if bl > 0.96:
			bl = 0.96 + (bl - 0.96) * 0.55
		_filmic_lut_img.set_pixel(i, 0, Color(clampf(r, 0.0, 0.992), clampf(g, 0.0, 0.992), clampf(bl, 0.0, 0.992), 1.0))
	if _filmic_lut_tex == null:
		_filmic_lut_tex = ImageTexture.create_from_image(_filmic_lut_img)
	else:
		_filmic_lut_tex.update(_filmic_lut_img)
	if _env != null and _env.adjustment_color_correction != _filmic_lut_tex:
		_env.adjustment_color_correction = _filmic_lut_tex


func _setup_environment() -> void:
	var has_rd: bool = RenderingServer.get_rendering_device() != null
	var render_method: String = String(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	var cli_args: PackedStringArray = OS.get_cmdline_args()
	for i in range(cli_args.size()):
		if cli_args[i] == "--rendering-method" and i + 1 < cli_args.size():
			render_method = cli_args[i + 1]
		elif cli_args[i].begins_with("--rendering-method="):
			render_method = cli_args[i].get_slice("=", 1)
	_is_desktop_forward = has_rd and render_method == "forward_plus" and not OS.has_feature("android") and not OS.has_feature("web")

	_env = Environment.new()
	_hemi_sky_mat = null
	_env.sky = null
	LightingDirector.setup_environment(_env, _hemi_sky_mat, sun_moon_light, fill_light, _is_desktop_forward)

	# Pellicola opaca d'autore con Filmic Lift + split-toning 1D LUT (compatibile Forward+ & GLES3)
	_ensure_filmic_lut(0.0)

	if _is_desktop_forward:
		# Binario Desktop Forward+: Tilt-Shift diorama; SSAO/SSIL/Glow/Fog sono di LightingDirector.
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		_env.set_glow_level(0, 0.0)
		_env.set_glow_level(1, 0.85)
		_env.set_glow_level(2, 0.65)
		_env.set_glow_level(3, 0.35)
		_volumetric_fog_active = true

		_cam_attrs = CameraAttributesPractical.new()
		_cam_attrs.dof_blur_far_enabled = not _capture_workbench
		_cam_attrs.dof_blur_near_enabled = not _capture_workbench
		_cam_attrs.dof_blur_amount = 0.045
		_cam_attrs.dof_blur_far_distance = 17.5
		_cam_attrs.dof_blur_far_transition = 6.2
		_cam_attrs.dof_blur_near_distance = 7.4
		_cam_attrs.dof_blur_near_transition = 3.4
		camera.attributes = _cam_attrs
	else:
		# Binario Android / Web (gl_compatibility): ACES + nebbia pulita, zero post-FX pesanti (60 fps garantiti)
		_env.ssao_enabled = false
		_env.ssil_enabled = false
		_env.glow_enabled = false
		_env.volumetric_fog_enabled = false
		_volumetric_fog_active = false
		_cam_attrs = null
		camera.attributes = null
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED

	world_env.environment = _env

	# Rotazione della key finestra: colore/energia/specular/shadow sono di LightingDirector.
	sun_moon_light.basis = Basis.looking_at(Vector3(0.76, -0.58, 0.44).normalized(), Vector3.UP)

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
		_cinematic_grade_mat.set_shader_parameter("grain_strength", 0.024)
		_cinematic_grade_mat.set_shader_parameter("paper_strength", 0.015)
		_cinematic_grade_mat.set_shader_parameter("halation_strength", 0.010)
		_cinematic_grade_mat.set_shader_parameter("grain_enabled", 1.0 if GameState.film_grain_enabled else 0.0)
		_cinematic_grade_mat.set_shader_parameter("vignette_strength", 0.21)
		grade_rect.material = _cinematic_grade_mat
		grade_layer.add_child(grade_rect)
		add_child(grade_layer)


func _start_stanza1_capture() -> void:
	GameState.reduce_camera_motion = true
	var target_room: String = GameState.get_capture_room_arg()
	if target_room.is_empty():
		target_room = "room1"
	GameState.start_local_room(target_room)
	_stanza1_capture_runner = CaptureStanza1.new()
	add_child(_stanza1_capture_runner)
	_stanza1_capture_runner.start(self, target_room)


func prepare_stanza1_capture_era(is_future: bool) -> void:
	GameState.is_playing = true
	GameState.active_cat = "nyx" if is_future else "sol"
	GameState.target_blend = 1.0 if is_future else 0.0
	GameState.timeline_blend = 1.0 if is_future else 0.0
	_last_era_cat = GameState.active_cat
	_title_cam_blend = 1.0
	_era_transition_t = 0.0
	_era_fov_t = 0.0
	if _era_overlay_mat != null:
		_era_overlay_mat.set_shader_parameter("alpha", 0.0)
	if _time_ripple_mesh != null:
		_time_ripple_mesh.visible = false
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _current_room != null:
		_cat_sol.position = _current_room.spawn_sol
		_cat_nyx.position = _current_room.spawn_sol if is_future else _current_room.spawn_nyx
		_cat_sol.velocity = Vector3.ZERO
		_cat_nyx.velocity = Vector3.ZERO
		_cat_sol.grounded = true
		_cat_nyx.grounded = true
		_cat_sol.rotation = Vector3(0.0, 0.72, 0.0)
		_cat_nyx.rotation = Vector3(0.0, 0.72, 0.0) if is_future else Vector3(0.0, -0.72, 0.0)
	_apply_era_visuals(GameState.timeline_blend)
	_update_cat_spectral_and_keys()
	# In cattura 2056 Nyx occupa esattamente la posa di Sol: evita la sovrapposizione del fantasma di Sol su Nyx
	if is_future and _cat_sol != null:
		_cat_sol.visible = false
	elif not is_future and _cat_sol != null:
		_cat_sol.visible = true
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	var focus_pos: Vector3 = active_ctrl.position if active_ctrl != null else Vector3.ZERO
	_cam_look_ahead_x = 0.0
	_cam_look_ahead_z = 0.0
	_cam_follow_x = clampf(focus_pos.x * 0.56, -2.75, 2.75)
	_cam_follow_z = clampf(focus_pos.z * 0.50, -1.95, 2.05)
	var look_at_pt := Vector3(-0.18 + _cam_follow_x, 1.02, -0.46 + _cam_follow_z)
	var viewport_aspect: float = get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.y)
	var ultrawide: bool = viewport_aspect > 1.85
	var play_offset := Vector3(2.28, 3.04 + (0.10 if ultrawide else 0.0), 7.16 + (0.20 if ultrawide else 0.0))
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = BASE_CAMERA_FOV
	camera.position = look_at_pt + play_offset
	camera.look_at(look_at_pt, Vector3.UP)


func step_stanza1_capture_frame(dt: float) -> void:
	_elapsed += dt
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	_apply_era_visuals(GameState.timeline_blend)
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _current_room != null:
		var cat_pos: Vector3 = active_ctrl.position if active_ctrl != null else Vector3.ZERO
		var cur_rid: String = GameState.get_room_id()
		var arc := _get_room_lighting_arc(cur_rid)
		var feedback := {"active_cat_pos": cat_pos, "capture_native": true, "window_mood": arc, "volumetric_fog_active": _volumetric_fog_active}
		_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, feedback)
	if _cat_sol != null:
		_cat_sol.update_idle_visual(dt)
	if _cat_nyx != null:
		_cat_nyx.update_idle_visual(dt)
	_update_camera(dt, active_ctrl.position if active_ctrl != null else Vector3.ZERO)


func verify_room1_ruin_toggle_restored() -> Dictionary:
	if _current_room != null and _current_room.has_method("verify_ruin_transforms_restored"):
		return _current_room.call("verify_ruin_transforms_restored") as Dictionary
	return {"ok": true, "skipped": true, "count": 0, "mismatches": []}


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
		var arc := _get_room_lighting_arc(GameState.get_room_id())
		var feedback := {"active_cat_pos": cat_pos, "capture_native": true, "window_mood": arc, "volumetric_fog_active": _volumetric_fog_active}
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


func verify_room_integrity(room_id: String, context_label: String) -> bool:
	if _current_room == null:
		push_error("[ANTI-BLACKOUT] %s: stanza '%s' nulla (_current_room == null)." % [context_label, room_id])
		return false
	var visible_meshes: int = 0
	var active_lights: int = 0
	var stack: Array[Node] = [_current_room]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Node3D and not (node as Node3D).is_visible_in_tree():
			continue
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null and mi.visible:
				visible_meshes += 1
		elif node is Light3D:
			var lt := node as Light3D
			if lt.visible and lt.light_energy > 0.01:
				active_lights += 1
		for ch in node.get_children():
			stack.append(ch)
	if sun_moon_light != null and sun_moon_light.visible and sun_moon_light.light_energy > 0.01:
		active_lights += 1
	if visible_meshes <= 10 or active_lights <= 0:
		push_error("[ANTI-BLACKOUT] %s: stanza '%s' vuota o buia (mesh visibili=%d, luci attive=%d)." % [context_label, room_id, visible_meshes, active_lights])
		return false
	return true


func _capture_native_screenshot() -> void:
	var room_id := GameState.get_room_id()
	if not verify_room_integrity(room_id, "capture-native-screenshots"):
		get_tree().quit(2)
		return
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


func _apply_graphics_quality() -> void:
	if _env == null or sun_moon_light == null:
		return
	var q: int = SettingsManager.graphics_quality if not (_capture_native or _capture_steam_kit or _capture_stanza1) else 3
	if _cinematic_grade_mat != null:
		var use_grain: bool = true if (_capture_native or _capture_steam_kit or _capture_stanza1) else SettingsManager.film_grain_enabled
		_cinematic_grade_mat.set_shader_parameter("grain_enabled", 1.0 if use_grain else 0.0)
	match q:
		0: # Bassa
			sun_moon_light.shadow_enabled = false
			_env.ssao_enabled = false
			_env.ssil_enabled = false
			_env.glow_enabled = false
			_env.volumetric_fog_enabled = false
			_volumetric_fog_active = false
			if _cinematic_grade_mat != null:
				_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.0)
			if _cam_attrs != null:
				_cam_attrs.dof_blur_far_enabled = false
				_cam_attrs.dof_blur_near_enabled = false
		1: # Media
			sun_moon_light.shadow_enabled = true
			sun_moon_light.shadow_blur = 2.2
			_env.ssao_enabled = false
			_env.ssil_enabled = false
			_env.glow_enabled = false
			_env.volumetric_fog_enabled = false
			_volumetric_fog_active = false
			if _cinematic_grade_mat != null:
				_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.0)
			if _cam_attrs != null:
				_cam_attrs.dof_blur_far_enabled = false
				_cam_attrs.dof_blur_near_enabled = false
		2: # Alta
			sun_moon_light.shadow_enabled = true
			sun_moon_light.shadow_blur = 2.6
			if _is_desktop_forward:
				_env.ssao_enabled = true
				_env.ssao_intensity = 1.35
				_env.ssil_enabled = false
				_env.glow_enabled = true
				_env.volumetric_fog_enabled = true
				_volumetric_fog_active = true
				if _cinematic_grade_mat != null:
					_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.008)
				if _cam_attrs != null:
					_cam_attrs.dof_blur_far_enabled = not _capture_workbench
					_cam_attrs.dof_blur_near_enabled = not _capture_workbench
					_cam_attrs.dof_blur_amount = 0.040
			else:
				_volumetric_fog_active = false
				if _cinematic_grade_mat != null:
					_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.0)
		_: # Ultra
			sun_moon_light.shadow_enabled = true
			sun_moon_light.shadow_blur = 3.0
			if _is_desktop_forward:
				_env.ssao_enabled = true
				_env.ssao_intensity = 1.55
				_env.ssil_enabled = true
				_env.ssil_intensity = 0.42
				_env.glow_enabled = true
				_env.volumetric_fog_enabled = true
				_volumetric_fog_active = true
				if _cinematic_grade_mat != null:
					_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.012)
				if _cam_attrs != null:
					_cam_attrs.dof_blur_far_enabled = not _capture_workbench
					_cam_attrs.dof_blur_near_enabled = not _capture_workbench
					_cam_attrs.dof_blur_amount = 0.050
			else:
				_volumetric_fog_active = false
				if _cinematic_grade_mat != null:
					_cinematic_grade_mat.set_shader_parameter("lens_aberration", 0.0)
	if _current_room != null:
		_current_room.set_reflection_probe_quality(q >= 1)


func _get_steam_kit_shots() -> Array[Dictionary]:
	return [
		{
			"file": "01_parlor_1956.png",
			"room": "room1",
			"blend": 0.0,
			"sol": Vector3(-0.95, 0.0, 1.55), "sol_rot": 0.85,
			"nyx": Vector3(1.15, 0.0, 1.35), "nyx_rot": -0.85,
			"cam": Vector3(4.10, 7.15, 12.60),
			"look": Vector3(-0.20, 1.05, -0.75),
			"fov": 28.0,
			"ripple": false,
		},
		{
			"file": "02_study_twilight.png",
			"room": "room2",
			"blend": 0.0,
			"sol": Vector3(-1.35, 0.0, 1.15), "sol_rot": 0.65,
			"nyx": Vector3(1.10, 0.0, 1.55), "nyx_rot": -0.75,
			"cam": Vector3(4.25, 7.45, 13.05),
			"look": Vector3(-0.15, 1.25, -0.70),
			"fov": 28.0,
			"ripple": false,
		},
		{
			"file": "03_kitchen_2056_bloom.png",
			"room": "room3",
			"blend": 1.0,
			"sol": Vector3(-1.45, 0.0, 1.90), "sol_rot": 0.90,
			"nyx": Vector3(1.05, 0.0, 1.65), "nyx_rot": -0.65,
			"cam": Vector3(4.15, 7.20, 12.80),
			"look": Vector3(-0.10, 1.05, -0.55),
			"fov": 28.0,
			"ripple": false,
		},
		{
			"file": "04_music_room_moonlight.png",
			"room": "room4",
			"blend": 1.0,
			"sol": Vector3(-1.05, 0.0, 0.85), "sol_rot": 0.72,
			"nyx": Vector3(0.75, 0.0, 0.95), "nyx_rot": -0.80,
			"cam": Vector3(3.95, 6.85, 12.10),
			"look": Vector3(-0.20, 1.05, -0.55),
			"fov": 28.0,
			"ripple": false,
		},
		{
			"file": "05_timeshift_ripple.png",
			"room": "room1",
			"blend": 0.48,
			"sol": Vector3(-0.55, 0.0, 1.05), "sol_rot": 0.95,
			"nyx": Vector3(0.95, 0.0, 1.25), "nyx_rot": -0.95,
			"cam": Vector3(3.85, 6.45, 11.45),
			"look": Vector3(-0.10, 1.00, -0.40),
			"fov": 29.5,
			"ripple": true,
		},
		{
			"file": "06_capsule_clean.png",
			"room": "room4",
			"blend": 0.42,
			"sol": Vector3(-0.78, 0.0, 1.15), "sol_rot": 0.58,
			"nyx": Vector3(0.68, 0.0, 1.05), "nyx_rot": -0.62,
			"cam": Vector3(3.25, 5.55, 9.85),
			"look": Vector3(-0.10, 0.98, -0.35),
			"fov": 26.5,
			"ripple": false,
		},
	]


func _start_steam_kit_capture() -> void:
	_steam_kit_idx = 0
	_setup_steam_kit_shot()


func _setup_steam_kit_shot() -> void:
	var shots := _get_steam_kit_shots()
	if _steam_kit_idx >= shots.size():
		get_tree().quit(0)
		return
	var s: Dictionary = shots[_steam_kit_idx]
	var rid: String = String(s.get("room", "room1"))
	var blend: float = float(s.get("blend", 0.0))
	GameState.start_local_room(rid)
	GameState.active_cat = "nyx" if blend >= 0.5 else "sol"
	GameState.timeline_blend = blend
	GameState.target_blend = blend
	_update_cat_spectral_and_keys()
	_apply_era_visuals(blend)
	_cat_sol.position = s.get("sol", Vector3.ZERO) as Vector3
	_cat_sol.rotation.y = float(s.get("sol_rot", 0.7))
	_cat_sol.grounded = true
	_cat_nyx.position = s.get("nyx", Vector3.ZERO) as Vector3
	_cat_nyx.rotation.y = float(s.get("nyx_rot", -0.7))
	_cat_nyx.grounded = true
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.position = s.get("cam", Vector3(4.1, 7.1, 12.6)) as Vector3
	camera.fov = float(s.get("fov", 28.0))
	camera.look_at(s.get("look", Vector3(-0.2, 1.05, -0.7)) as Vector3, Vector3.UP)
	var show_ripple: bool = bool(s.get("ripple", false))
	if _time_ripple_mesh != null and _time_ripple_mat != null:
		_time_ripple_mesh.visible = show_ripple
		if show_ripple:
			var orig: Vector3 = _cat_sol.position + Vector3(0.0, 0.35, 0.0)
			_time_ripple_mesh.position = orig
			_time_ripple_mesh.scale = Vector3.ONE * 5.2
			_time_ripple_mat.set_shader_parameter("origin_world", orig)
			_time_ripple_mat.set_shader_parameter("color_from", Color(0.95, 0.68, 0.30, 1.0))
			_time_ripple_mat.set_shader_parameter("color_to", Color(0.46, 0.64, 0.94, 1.0))
			_time_ripple_mat.set_shader_parameter("progress", 0.45)
			_time_ripple_mat.set_shader_parameter("intensity", 1.0)
	_steam_kit_wait = 22


func _process_steam_kit_capture(dt: float) -> void:
	_elapsed += dt
	var shots := _get_steam_kit_shots()
	if _steam_kit_idx >= shots.size():
		get_tree().quit(0)
		return
	var s: Dictionary = shots[_steam_kit_idx]
	var blend: float = float(s.get("blend", 0.0))
	_apply_era_visuals(blend)
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _current_room != null:
		var arc := _get_room_lighting_arc(GameState.get_room_id())
		var fb: Dictionary = {"active_cat_pos": _cat_sol.position, "capture_native": true, "window_mood": arc, "volumetric_fog_active": _volumetric_fog_active}
		_current_room.update_room(GameState.room_state, blend, _elapsed, dt, fb)
	if _cat_sol != null:
		_cat_sol.update_idle_visual(dt)
	if _cat_nyx != null:
		_cat_nyx.update_idle_visual(dt)
	_steam_kit_wait -= 1
	if _steam_kit_wait <= 0:
		var fname: String = String(s.get("file", "shot.png"))
		var env_dir: String = OS.get_environment("STEAM_KIT_DIR")
		var abs_dir: String = env_dir if not env_dir.is_empty() else ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join("steam_kit")
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png("%s/%s" % [abs_dir, fname])
		_steam_kit_idx += 1
		_setup_steam_kit_shot()


func _setup_foreground_framing() -> void:
	# Cornice superiore discreta sul bordo del set (rimosse le quinte scure negli angoli superiori della viewport)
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
	_foreground_cam_root = null
	_foreground_corner_r = null
	_foreground_corner_l = null
	_foreground_ivy_2056 = null


func _update_foreground_framing(focus_pos: Vector3) -> void:
	if _foreground_root == null:
		return
	var hide_framing: bool = _capture_workbench
	_foreground_root.visible = not hide_framing
	var px := clampf(focus_pos.x * 0.095, -0.38, 0.38)
	var pz := clampf(focus_pos.z * 0.070, -0.34, 0.34)
	_foreground_root.position = Vector3(px * 1.15, 0.0, pz * 1.18)


func _setup_puzzle_focus_ring() -> void:
	_puzzle_focus_mat = StandardMaterial3D.new()
	_puzzle_focus_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	_puzzle_focus_mat.albedo_color = Color(1.0, 0.78, 0.42, 0.24)
	_puzzle_focus_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puzzle_focus_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puzzle_focus_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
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
	# Layer 2: i gatti restano pienamente visibili a camera/luci ma non vengono mai cotti nei ReflectionProbe
	MeshKit.set_subtree_layers(_cat_sol, 2)

	_cat_nyx = CatController.new()
	_cat_nyx.setup("nyx")
	cats_root.add_child(_cat_nyx)
	MeshKit.set_subtree_layers(_cat_nyx, 2)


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
	if _title_entry_tween != null and _title_entry_tween.is_valid():
		_title_entry_tween.kill()
	_title_entry_tween = null
	_in_epilogue = false
	_epilogue_mote_timer = 0.0
	_epilogue_cam_blend = 0.0
	_epilogue_rain_calm = 0.0
	_epilogue_elapsed = 0.0
	_epilogue_nose_touched = false
	_echo_guide_cd = 0.0
	_echo_guide_look_timer = 0.0
	_free_vfx_array(_ripples)
	_free_vfx_array(_dust_motes)
	_free_vfx_array(_hint_trails)
	_free_vfx_array(_memory_dust)
	_free_vfx_array(_interaction_hint_nodes)
	_free_vfx_array(_interaction_success_nodes)
	_free_vfx_array(_footprints)
	_free_vfx_array(_time_ripple_sparks)
	_free_vfx_array(_resonance_waves)
	_free_vfx_array(_resonance_halos)
	_interaction_hint_active = false
	_shake_time = 0.0
	_shake_intensity = 0.0
	_hitstop_timer = 0.0
	_era_transition_t = 0.0
	_era_fov_t = 0.0
	_heat_idle_timer = 0.0
	_last_sound_timer = 0.0
	_purring_active = false
	_is_transitioning = false
	if _time_ripple_mesh != null and is_instance_valid(_time_ripple_mesh):
		_time_ripple_mesh.visible = false
	if _puzzle_focus_ring != null:
		_puzzle_focus_ring.visible = false
	if _era_overlay_mat != null:
		_era_overlay_mat.set_shader_parameter("alpha", 0.0)
	_stop_sintonia(true)
	AudioEngine.set_purring(false)
	AudioEngine.set_turntable_paused(false)
	AudioEngine.stop_radio()
	AudioEngine.set_faucet_running(false)
	AudioEngine.stop_all_haptics()


func _load_room(room_id: String) -> void:
	_clear_transient_vfx()
	if _current_room != null:
		_current_room.queue_free()
		_current_room = null
	_clear_memory_nodes()
	_hint_idle_timer = 0.0
	_last_room_state_signature = JSON.stringify(GameState.room_state)

	_current_room = _instantiate_room(room_id)
	_current_room.room_id_tag = room_id
	rooms_root.add_child(_current_room)
	_current_room.camera_shake_requested.connect(_on_camera_shake_requested)
	_current_room.fragile_shattered.connect(_on_fragile_shattered)
	_current_room.loud_sound_emitted.connect(_on_room_loud_sound)
	_current_room.build_room()
	LightingDirector.setup_room_bounces(_current_room, room_id)
	ModelMaterialAdapter.enforce_2056_guardrail(_current_room.ageable_materials)
	if not _capture_native and not _dailies_mode and not _capture_workbench and not _audit_materials and not _capture_stanza1:
		_current_room.apply_saved_prop_traces(GameState.timeline_blend >= 0.5)
	var era_idx_init: int = 1 if GameState.timeline_blend >= 0.5 else 0
	var room_ext := Vector3(_current_room.room_width * 0.5, 3.4, _current_room.room_depth * 0.5)
	var is_stylized_room: bool = room_id in ["room1", "room2"]
	if is_stylized_room:
		var style_stats := NyxSolStyleApplier.apply_to_room(_current_room, room_ext, _current_room.ageable_materials, _current_room.shell_mats)
		if _capture_stanza1:
			print("[NyxSolStyleApplier] %s stats=%s" % [room_id, JSON.stringify(style_stats)])
	else:
		AntiPlasticPass.apply(_current_room, era_idx_init, _current_room.ageable_materials)
		SceneryKit.apply_stylized_palette(_current_room, GameState.timeline_blend, _current_room.ageable_materials, {}, room_ext)
	var wz_c := Vector2(-3.35, -3.45)
	var wz_r: float = 2.95
	var win_key_dir := Vector3(-0.56, 0.56, -0.61)
	match room_id:
		"room2":
			wz_c = Vector2(-4.45, -1.15)
			wz_r = 2.85
			win_key_dir = Vector3(-0.78, 0.54, -0.32)
		"room3":
			wz_c = Vector2(1.65, -0.85)
			wz_r = 3.05
			win_key_dir = Vector3(0.18, 0.58, -0.79)
		"room4":
			wz_c = Vector2(-4.35, 0.05)
			wz_r = 2.95
			win_key_dir = Vector3(-0.80, 0.52, -0.30)
		_:
			wz_c = Vector2(-3.35, -3.45)
			wz_r = 2.95
			win_key_dir = Vector3(-0.56, 0.56, -0.61)
	ModelMaterialAdapter.apply_directional_aging_uniforms(_current_room, wz_c, wz_r, 0.18)
	AntiPlasticPass.apply_auto_contact_shadows(_current_room, _current_room.room_width, _current_room.room_depth, _current_room.contact_shadow_mats)
	if not is_stylized_room:
		AntiPlasticPass.apply(_current_room, era_idx_init, _current_room.ageable_materials)
	_current_room.setup_reflection_probe(_is_desktop_forward)
	var probe_q: int = SettingsManager.graphics_quality if not (_capture_native or _capture_steam_kit or _capture_stanza1) else 3
	_current_room.set_reflection_probe_quality(probe_q >= 1 and not is_stylized_room)
	_probe_last_era_fut = GameState.timeline_blend >= 0.5
	if not is_stylized_room:
		_current_room.call_deferred("refresh_reflection_probe")
	_build_memory_nodes(room_id)
	_rebuild_dropped_item_nodes()

	_comfort_idle_timer = 0.0
	_cat_call_hold_timer = 0.0
	_nap_cam_blend = 0.0
	if _nap_purring:
		_nap_purring = false
		AudioEngine.set_music_volume(GameState.music_volume)
		AudioEngine.set_purring(false)
	_door_reentry_cooldown = 1.2
	var from_return: bool = (GameState.pending_entry_side == "return")
	GameState.pending_entry_side = "start"
	var spawn_ovr: Dictionary = GameState.consume_spawn_override()
	var use_return_spawn: bool = from_return and _current_room.return_entry_spawn_sol.length_squared() > 0.01
	var sol_spawn_pos: Vector3 = _current_room.return_entry_spawn_sol if use_return_spawn else _current_room.spawn_sol
	var nyx_spawn_pos: Vector3 = _current_room.return_entry_spawn_nyx if use_return_spawn else _current_room.spawn_nyx
	if bool(spawn_ovr.get("has", false)):
		var ovr_p: Vector3 = spawn_ovr.get("pos", Vector3.ZERO) as Vector3
		sol_spawn_pos = ovr_p
		nyx_spawn_pos = ovr_p
	var entry_rot_y: float = 0.0 if use_return_spawn else PI

	_cat_sol.wake_from_nap(false)
	_cat_sol.set_forced_sit(false)
	_cat_sol.set_purring(false)
	_cat_sol.reset_wet_steps()
	_cat_sol.position = sol_spawn_pos
	_cat_sol.velocity = Vector3.ZERO
	_cat_sol.rotation.y = entry_rot_y
	_cat_sol.grounded = true
	_cat_sol.set_room_key_light_dir(win_key_dir)

	_cat_nyx.wake_from_nap(false)
	_cat_nyx.set_forced_sit(false)
	_cat_nyx.set_purring(false)
	_cat_nyx.reset_wet_steps()
	_cat_nyx.position = nyx_spawn_pos
	_cat_nyx.velocity = Vector3.ZERO
	_cat_nyx.rotation.y = entry_rot_y
	_cat_nyx.grounded = true
	_cat_nyx.set_room_key_light_dir(win_key_dir)
	var cat_outline: Material = NyxSolStyleApplier.get_cat_outline_material() if is_stylized_room else null
	_cat_sol.set_ink_outline_material(cat_outline)
	_cat_nyx.set_ink_outline_material(cat_outline)

	if not GameState.is_playing and not _capture_native and not _dailies_mode and room_id == "room1":
		_apply_title_live_staging()
	elif not GameState.is_playing:
		_cam_follow_x = 0.0
		_cam_follow_z = 0.0
		_title_cam_blend = 0.0
	else:
		_title_cam_blend = 1.0

	_contact_id = ""
	_contact_charge = 0.0
	_last_piano_key_idx = -1
	_has_remote_pose = false
	_last_era_cat = GameState.active_cat
	_update_cat_spectral_and_keys()
	AudioEngine.set_room_ambience(room_id, GameState.active_cat == "nyx")


func _apply_title_live_staging() -> void:
	_cam_follow_x = 0.0
	_cam_follow_z = 0.0
	_title_cam_blend = 0.0
	if _cat_sol != null:
		_cat_sol.position = Vector3(3.15, 0.0, -3.25)
		_cat_sol.velocity = Vector3.ZERO
		_cat_sol.rotation.y = -2.35
		_cat_sol.grounded = true
		_cat_sol.set_forced_sit(true)
	if _cat_nyx != null:
		_cat_nyx.position = Vector3(-3.85, 0.0, 0.55)
		_cat_nyx.velocity = Vector3.ZERO
		_cat_nyx.rotation.y = 1.65
		_cat_nyx.grounded = true
		_cat_nyx.set_forced_sit(false)


func _on_title_play_requested() -> void:
	if _capture_native or _dailies_mode:
		return
	if _title_entry_tween != null and _title_entry_tween.is_valid():
		_title_entry_tween.kill()
	if _cat_sol != null:
		_cat_sol.set_forced_sit(false)
		_cat_sol.trigger_cozy_stretch(0.75)
	_title_cam_blend = 0.0
	_title_entry_tween = create_tween()
	_title_entry_tween.tween_property(self, "_title_cam_blend", 1.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _on_room_changed(room_id: String) -> void:
	_load_room(room_id)
	if GameState.is_playing and hud.has_method("show_room_arrival"):
		hud.call("show_room_arrival", room_id)


func _on_state_updated(_state: Dictionary) -> void:
	_hint_idle_timer = 0.0
	if bool(_state.get("water_spilled", false)) or bool(_state.get("books_cleared", false)) or bool(_state.get("kitchen_seeds_dropped", false)) or bool(_state.get("music_melody_played", false)):
		_onb_echo_unlocked = true


func _on_era_changed(_active_cat: String) -> void:
	_contact_id = ""
	_contact_charge = 0.0
	_hint_idle_timer = 0.0
	_comfort_idle_timer = 0.0
	if _nap_purring:
		_nap_purring = false
		AudioEngine.set_music_volume(GameState.music_volume)
		AudioEngine.set_purring(false)
	if _cat_sol != null:
		_cat_sol.cancel_postures_smooth()
	if _cat_nyx != null:
		_cat_nyx.cancel_postures_smooth()
	_stop_sintonia(true)
	_paw_hold_active = false
	_paw_hold_timer = 0.0
	_update_cat_spectral_and_keys()
	if _active_cat != _last_era_cat:
		if not _capture_native and not _dailies_mode and GameState.is_playing:
			GameState.mark_onboarding_done("era")
		# Ancora pulitamente il gatto uscente (eco) alla superficie sottostante per evitare sagome sospese o incastrate nei libri
		var outgoing: CatController = _cat_sol if _last_era_cat == "sol" else _cat_nyx
		var incoming: CatController = _cat_sol if _active_cat == "sol" else _cat_nyx
		if outgoing != null:
			if outgoing.is_climbing:
				outgoing.stop_climbing(false)
			outgoing.velocity = Vector3.ZERO
			outgoing.grounded = true
			outgoing.rotation.x = 0.0
			outgoing.rotation.z = 0.0
			var sup_y: float = outgoing.get_ground_support_y()
			outgoing.position.y = 0.0 if sup_y < 0.14 else sup_y
			if GameState.get_room_id() == "room2" and bool(GameState.room_state.get("books_cleared", false)):
				var book_d := Vector2(outgoing.position.x + 2.68, outgoing.position.z + 2.88).length()
				if book_d < 1.15:
					outgoing.position = Vector3(-2.02, 0.0, -2.12)
					outgoing.rotation = Vector3(0.0, 0.62, 0.0)
			elif GameState.get_room_id() == "room4":
				if outgoing.position.y >= 0.70 and absf(outgoing.position.x + 3.15) < 1.35 and outgoing.position.z > -0.60 and outgoing.position.z < 0.75:
					outgoing.position = Vector3(clampf(outgoing.position.x, -3.95, -2.55), 1.01, 0.29)
					outgoing.rotation.y = PI * 0.5
				elif outgoing.position.y < 0.40 and absf(outgoing.position.x + 3.15) < 1.45 and absf(outgoing.position.z + 0.28) < 0.85:
					outgoing.position = Vector3(outgoing.position.x, 0.0, 1.42)
			outgoing.update_idle_visual(0.04)
		if incoming != null and _current_room != null:
			incoming.resolve_era_unstuck(_current_room, GameState.room_state)
		_trigger_era_transition(_active_cat == "nyx")
		_last_era_cat = _active_cat
		if _probe_settle_tween != null and _probe_settle_tween.is_valid():
			_probe_settle_tween.kill()
		if _current_room != null:
			_probe_settle_tween = create_tween()
			_probe_settle_tween.tween_interval(0.62)
			_probe_settle_tween.tween_callback(func() -> void:
				if _current_room != null:
					_current_room.refresh_reflection_probe()
			)
		# Risonanza emotiva Nyx <-> Sol: se i due gatti sono vicini al cambio epoca, un arco di scintille oro-indaco li unisce
		if not _capture_native and _cat_sol != null and _cat_nyx != null:
			if _cat_sol.position.distance_to(_cat_nyx.position) < 2.4:
				_spawn_bond_spark_arc(
					_cat_sol.position + Vector3(0.0, 0.34, 0.0),
					_cat_nyx.position + Vector3(0.0, 0.34, 0.0)
				)
				AudioEngine.play_bond_resonance()
				_echo_res_sound_cd = 8.0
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
	_epilogue_elapsed = 0.0
	_epilogue_rain_calm = 0.0
	_epilogue_nose_touched = false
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

	# I due secoli si fondono in 3.5s: luce calda del 1956 dentro il 2056 e pioggia che si calma
	GameState.target_blend = 0.42
	var sol_target := Vector3(-1.92, 0.0, 1.55)
	var nyx_target := Vector3(-1.28, 0.0, 1.55)
	_spawn_epilogue_duet_motes(14)
	_spawn_bond_spark_arc(sol_target + Vector3(0.0, 0.34, 0.0), nyx_target + Vector3(0.0, 0.34, 0.0))

	_epilogue_tween = create_tween()
	_epilogue_tween.set_parallel(true)
	_epilogue_tween.tween_property(self, "_epilogue_rain_calm", 1.0, 3.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_sol, "position", sol_target, 1.15).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_sol, "rotation:y", 1.12, 1.15).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_nyx, "position", nyx_target, 1.15).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.tween_property(_cat_nyx, "rotation:y", -1.12, 1.15).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_epilogue_tween.set_parallel(false)

	# Si siedono di fronte sul tappeto mentre parte la frase calda a 7 note
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		_cat_sol.set_forced_sit(true)
		_cat_nyx.set_forced_sit(true)
		AudioEngine.play_epilogue_phrase()
		AudioEngine.play_bond_resonance()
	)
	_epilogue_tween.tween_interval(1.15)
	# Si sfiorano brevemente col musetto
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue or _epilogue_nose_touched:
			return
		_epilogue_nose_touched = true
		var touch_t := create_tween()
		touch_t.set_parallel(true)
		touch_t.tween_property(_cat_sol, "position:x", -1.79, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		touch_t.tween_property(_cat_nyx, "position:x", -1.41, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_spawn_bond_spark_arc(Vector3(-1.60, 0.36, 1.55), Vector3(-1.60, 0.44, 1.55))
		_spawn_epilogue_duet_motes(12)
	)
	_epilogue_tween.tween_interval(1.10)
	_epilogue_tween.tween_callback(func() -> void:
		if not _in_epilogue:
			return
		AudioEngine.play_memory_echo()
	)
	_epilogue_tween.tween_interval(1.25)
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
	_epilogue_rain_calm = 0.0
	_epilogue_elapsed = 0.0
	_epilogue_nose_touched = false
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
	_epilogue_rain_calm = 0.0
	_epilogue_elapsed = 0.0
	_epilogue_nose_touched = false
	_cat_sol.set_forced_sit(false)
	_cat_nyx.set_forced_sit(false)


func _get_credits_stops() -> Array[Dictionary]:
	return [
		{"room": "room1", "era": 0.0, "sol_pos": Vector3(3.15, 0.0, -3.25), "sol_rot": -2.35, "nyx_pos": Vector3(-3.85, 0.0, 0.55), "nyx_rot": 1.65, "look": Vector3(0.45, 0.90, -1.35)},
		{"room": "room2", "era": 1.0, "sol_pos": Vector3(-2.60, 0.0, 0.45), "sol_rot": 0.75, "nyx_pos": Vector3(1.15, 0.0, -0.85), "nyx_rot": -1.45, "look": Vector3(-0.20, 1.15, -0.80)},
		{"room": "room3", "era": 1.0, "sol_pos": Vector3(-1.80, 0.0, 1.10), "sol_rot": 1.10, "nyx_pos": Vector3(1.45, 0.0, 0.65), "nyx_rot": -0.85, "look": Vector3(0.0, 0.95, -0.45)},
		{"room": "room4", "era": 1.0, "sol_pos": Vector3(-2.25, 0.0, 0.85), "sol_rot": 0.85, "nyx_pos": Vector3(0.85, 0.0, -0.60), "nyx_rot": -1.80, "look": Vector3(0.10, 1.05, -0.55)},
	]


func _on_credits_requested() -> void:
	if _capture_native or _dailies_mode or _verify_playthrough:
		return
	if _epilogue_tween != null and _epilogue_tween.is_valid():
		_epilogue_tween.kill()
	_epilogue_tween = null
	_in_epilogue = false
	_in_credits = true
	_credits_stop_idx = 0
	_credits_stop_timer = 0.0
	_credits_elapsed = 0.0
	GameState.is_playing = false
	GameState.is_paused = false
	_apply_credits_stop(0)


func _on_credits_finished() -> void:
	if not _in_credits:
		return
	_in_credits = false
	_credits_stop_idx = 0
	_credits_stop_timer = 0.0
	GameState.is_playing = false
	GameState.is_paused = false
	GameState.active_cat = "sol"
	GameState.timeline_blend = 0.0
	GameState.target_blend = 0.0
	_load_room("room1")
	_apply_era_visuals(0.0)


func _apply_credits_stop(idx: int) -> void:
	var stops := _get_credits_stops()
	if stops.is_empty():
		return
	var safe_idx: int = idx % stops.size()
	var stop: Dictionary = stops[safe_idx]
	var rid: String = String(stop.get("room", "room1"))
	var era_val: float = float(stop.get("era", 0.0))
	GameState.active_cat = "nyx" if era_val >= 0.5 else "sol"
	GameState.timeline_blend = era_val
	GameState.target_blend = era_val
	_load_room(rid)
	_apply_era_visuals(era_val)
	if _cat_sol != null:
		_cat_sol.position = stop.get("sol_pos", _current_room.spawn_sol) as Vector3
		_cat_sol.rotation.y = float(stop.get("sol_rot", PI))
		_cat_sol.set_forced_sit(true)
	if _cat_nyx != null:
		_cat_nyx.position = stop.get("nyx_pos", _current_room.spawn_nyx) as Vector3
		_cat_nyx.rotation.y = float(stop.get("nyx_rot", PI))
		_cat_nyx.set_forced_sit(era_val >= 0.5)
	_update_cat_spectral_and_keys()
	AudioEngine.set_room_ambience(rid, era_val >= 0.5)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if _capture_native or GameState.reduce_camera_motion:
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(0.08, duration)
	_shake_time = _shake_duration


func _on_fragile_shattered() -> void:
	if _capture_native or _verify_playthrough:
		return
	_hitstop_timer = maxf(_hitstop_timer, 0.035)
	AudioEngine.trigger_haptic_impact()
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	if active_ctrl != null:
		active_ctrl.trigger_squash(0.18)


func _on_room_loud_sound(world_pos: Vector3, is_shatter: bool) -> void:
	_last_sound_pos = world_pos
	_last_sound_timer = 1.65
	if _capture_native or not is_shatter:
		return
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	if active_ctrl != null and active_ctrl.position.distance_to(world_pos) <= 2.2:
		active_ctrl.trigger_startle_recoil(world_pos)


func _get_interaction_world_pos(target_id: String, fallback: Vector3) -> Vector3:
	match target_id:
		"window_ivy_pot":
			return Vector3(-2.75, 0.24, -4.15)
		"water_bowl":
			return Vector3(-2.55, 0.16, -4.15)
		"ceiling_keys":
			return Vector3(-2.65, 3.22, -3.95)
		"mantel_clock":
			return Vector3(3.60, 0.35, -4.55)
		"curtain_climb_left":
			return Vector3(-4.52, 0.50, -4.88)
		"curtain_climb_right":
			return Vector3(-2.78, 0.50, -4.88)
		"bookcase_pot_push":
			return Vector3(-5.68, 2.18, -1.92)
		"winding_key_pickup":
			return Vector3(-5.78, 2.18, -0.95)
		"r1_high_letter_read":
			return Vector3(-5.78, 2.16, -1.42)
		"niche_painting_drop":
			return Vector3(1.75, 2.48, -4.86)
		"niche_brass_key_pickup":
			return Vector3(1.75, 2.34, -4.86)
		"chimney_keys_pickup":
			return Vector3(3.60, 0.24, -4.42)
		"secret_den_enter":
			return Vector3(3.60, 0.52, -4.75)
		"parlor_chest_unlock", "parlor_vinyl_pickup", "r1_trunk_padlock_unlock", "r1_studio_exit_key_pickup":
			return Vector3(-3.76, 0.62, -1.38)
		"r1_trunk_latch_scratch":
			return Vector3(-3.76, 0.44, -2.04)
		"r1_suitcase_scratch":
			return Vector3(-3.95, 0.48, 0.95)
		"r1_radiator_valve_pickup":
			return Vector3(-3.55, 0.14, 1.32)
		"r1_radiator_mount", "r1_radiator_open":
			return Vector3(-3.10, 0.62, -4.85)
		"r1_calendar_niche_scratch":
			return Vector3(-2.32, 2.38, -4.96)
		"r1_door_cabinet_scratch":
			return Vector3(1.55, 0.34, -4.42)
		"r1_clock_key_pickup":
			return Vector3(2.18, 0.10, 1.48)
		"r1_clock_wind":
			return Vector3(3.64, 1.96, -4.68)
		"r1_exit_unlock":
			return Vector3(0.0, 0.85, -4.62)
		"r1_tea_cup1_push":
			return Vector3(3.42, 0.56, 0.98)
		"r1_tea_cup2_push":
			return Vector3(3.40, 0.56, 1.26)
		"r1_tea_pot_push":
			return Vector3(2.86, 0.62, 0.92)
		"r1_tea_book_push":
			return Vector3(2.82, 0.54, 1.42)
		"studio_chest_key_pickup":
			return Vector3(2.15, 2.26, -4.42)
		"water_pitcher":
			return Vector3(-2.75, 0.24, -4.15)
		"study_book_wedge":
			return Vector3(-2.68, 0.34, -3.22)
		"study_ladder_move_left":
			return Vector3(-3.36, 0.45, -3.22)
		"study_ladder_move_center":
			return Vector3(0.0, 0.45, -3.22)
		"study_ladder_move_right":
			return Vector3(3.36, 0.45, -3.22)
		"study_ladder_install_crank":
			return Vector3(-3.36, 0.52, -3.22)
		"study_globe_drop":
			return Vector3(0.96, 0.92, 1.02)
		"study_notebook":
			return Vector3(-3.36, 2.15, -4.55)
		"study_counterweight":
			return Vector3(3.36, 2.24, -4.55)
		"kitchen_seeds_jar":
			return Vector3(1.88, 0.16, -0.35)
		"kitchen_pantry_crank":
			return Vector3(5.22, 2.15, -2.65)
		"music_place_vinyl", "music_turntable_play":
			return Vector3(-5.48, 0.92, 2.52)
		"music_piano_1956", "music_piano_2056":
			return Vector3(-3.15, 1.08, 0.10)
		"r1_rug_corner", "r1_floor_stash", "r1_medallion_pickup":
			return Vector3(-2.15, 0.14, 3.02)
		"r1_coat_rack_tilt", "r1_coat_pin_pickup":
			return Vector3(-1.60, 0.65, -4.55)
		"r1_stone_bust_push":
			return Vector3(-5.24, 0.72, 0.05)
		"r1_bust_crack_scratch":
			return Vector3(-3.36, 0.18, 1.08)
		"r1_air_vent", "r1_vent_travel":
			return Vector3(-5.78, 2.38, -1.95)
		"r2_window_toggle":
			return Vector3(-5.68, 1.55, -1.25)
		"r2_dry_item_pickup":
			return Vector3(4.82, 2.48, -4.22)
		"r2_wet_drawer", "r2_wet_item_pickup":
			return Vector3(-1.12, 0.72, 1.25)
		"r2_book_lever":
			return Vector3(0.25, 2.18, -4.13)
		"r2_globe_gear_pickup":
			return Vector3(0.96, 0.92, 1.02)
		"r2_chair_scratch_past", "r2_chair_scratch_future":
			return Vector3(-3.02, 0.55, -0.27)
		"r2_air_vent", "r2_vent_travel":
			return Vector3(0.0, 2.38, -4.65)
		"r2_kitchen_hatch", "r2_hatch_travel":
			return Vector3(5.05, 2.52, -4.22)
		"kitchen_faucet_toggle":
			return Vector3(0.95, 0.98, -4.62)
		"kitchen_grate_scratch":
			return Vector3(5.95, 0.30, 0.55)
		"kitchen_anvil_push":
			return Vector3(-3.05, 1.04, -4.15)
		"kitchen_tin_case_push", "kitchen_tin_case_bounce":
			return Vector3(4.78, 2.12, -1.85)
		"kitchen_golden_needle_pickup":
			return Vector3(4.15, 0.34, -1.75)
		"r3_pantry_mesh", "r3_pantry_secret_pickup":
			return Vector3(4.55, 0.38, -2.55)
		"r3_under_sink_door", "r3_under_sink_memory_pickup":
			return Vector3(0.95, 0.32, -3.96)
		"r3_high_memory_pickup":
			return Vector3(2.65, 2.34, -4.86)
		"r3_studio_hatch", "r3_hatch_travel":
			return Vector3(-5.68, 2.02, -0.85)
		_:
			return fallback


func _on_interaction_applied(cat_id: String, target_id: String) -> void:
	_update_cat_spectral_and_keys()
	var is_future := (GameState.active_cat == "nyx")
	var is_door_unlock := target_id in ["secret_den_enter", "r1_exit_unlock", "r1_trunk_padlock_unlock", "parlor_door_unlock", "parlor_chest_unlock", "study_counterweight", "kitchen_pantry_crank", "kitchen_grate_scratch", "music_piano_2056"]
	if not _capture_native and not _verify_playthrough:
		if is_door_unlock:
			AudioEngine.trigger_haptic_impact()
		else:
			AudioEngine.trigger_haptic_paw()
	AudioEngine.play_interaction_confirm(is_future)
	var active_pos := _cat_sol.position if cat_id == "sol" else _cat_nyx.position
	var fx_pos := _get_interaction_world_pos(target_id, active_pos)
	_spawn_interaction_success(fx_pos)

	var affects_other_era := false

	match target_id:
		"window_ivy_pot":
			AudioEngine.play_lock_click()
			affects_other_era = bool(GameState.room_state.get("has_planted_ivy", false))
		"water_bowl":
			AudioEngine.play_faucet_splash(false)
			affects_other_era = bool(GameState.room_state.get("has_planted_ivy", false))
		"curtain_climb_left", "curtain_climb_right":
			AudioEngine.play_climb_step("cloth", cat_id == "sol")
			affects_other_era = true
		"bookcase_pot_push":
			AudioEngine.play_lock_click()
		"winding_key_pickup", "niche_brass_key_pickup", "r1_radiator_valve_pickup", "r1_clock_key_pickup", "r1_studio_exit_key_pickup":
			AudioEngine.play_key_chime()
		"r1_suitcase_scratch":
			AudioEngine.play_scratch_surface("cloth")
		"r1_radiator_mount":
			AudioEngine.play_metal_clank()
		"r1_radiator_open":
			AudioEngine.play_faucet_splash(false)
			affects_other_era = true
		"r1_calendar_niche_scratch", "r1_door_cabinet_scratch":
			AudioEngine.play_scratch_surface("wood")
		"r1_clock_wind":
			AudioEngine.play_lock_click()
		"r1_trunk_padlock_unlock":
			AudioEngine.play_metal_clank()
			AudioEngine.play_door_creak()
		"r1_trunk_latch_scratch":
			AudioEngine.play_scratch_surface("wood")
			if bool(GameState.room_state.get("trunk_opened", false)):
				AudioEngine.play_door_creak()
		"r1_exit_unlock":
			AudioEngine.play_door_unlock(is_future)
		"r1_tea_cup1_push", "r1_tea_cup2_push", "r1_tea_pot_push", "r1_tea_book_push":
			AudioEngine.play_object_nudge()
			affects_other_era = true
		"r1_high_letter_read":
			AudioEngine.play_paper_rustle()
		"niche_painting_drop", "study_globe_drop":
			AudioEngine.play_object_nudge()
		"ceiling_keys":
			AudioEngine.play_key_chime()
			affects_other_era = true
		"mantel_clock":
			AudioEngine.play_lock_click()
			affects_other_era = true
		"chimney_keys_pickup":
			AudioEngine.play_key_chime()
		"secret_den_enter":
			AudioEngine.play_door_unlock(is_future)
			if not _verify_playthrough and not _capture_native:
				_begin_room_advance()
		"parlor_chest_unlock":
			AudioEngine.play_metal_clank()
			AudioEngine.play_door_creak()
		"parlor_vinyl_pickup", "studio_chest_key_pickup":
			AudioEngine.play_key_chime()
		"r1_rug_corner", "r1_coat_rack_tilt", "r1_stone_bust_push", "r2_window_toggle", "r2_chair_scratch_past":
			AudioEngine.play_object_nudge()
			affects_other_era = true
		"r1_floor_stash", "r1_bust_crack_scratch", "r2_wet_drawer", "r2_chair_scratch_future":
			AudioEngine.play_scratch_surface("wood")
		"r1_medallion_pickup", "r1_coat_pin_pickup", "r2_globe_gear_pickup", "r2_dry_item_pickup", "r2_wet_item_pickup":
			AudioEngine.play_key_chime()
		"r2_book_lever":
			AudioEngine.play_lock_click()
			affects_other_era = true
		"r1_air_vent", "r2_air_vent", "r3_studio_hatch", "r2_kitchen_hatch":
			AudioEngine.play_metal_clank()
		"kitchen_faucet_toggle":
			AudioEngine.play_faucet_splash(false)
			affects_other_era = true
		"kitchen_grate_scratch":
			AudioEngine.play_door_unlock(is_future)
		"kitchen_anvil_push":
			AudioEngine.play_metal_clank()
			affects_other_era = true
		"kitchen_tin_case_push":
			AudioEngine.play_metal_clank()
		"kitchen_tin_case_bounce":
			if _current_room is Room3Kitchen:
				(_current_room as Room3Kitchen).trigger_tin_case_bounce()
			else:
				AudioEngine.play_metal_clank()
		"kitchen_golden_needle_pickup", "r3_pantry_secret_pickup", "r3_under_sink_memory_pickup", "r3_high_memory_pickup":
			AudioEngine.play_key_chime()
		"r3_pantry_mesh":
			AudioEngine.play_scratch_surface("cloth")
		"r3_under_sink_door":
			AudioEngine.play_scratch_surface("wood")
		"water_pitcher":
			affects_other_era = true
		"study_book_wedge":
			affects_other_era = true
		"study_ladder_move_left", "study_ladder_move_center", "study_ladder_move_right":
			AudioEngine.play_ladder_slide()
		"study_ladder_install_crank":
			AudioEngine.play_lock_click()
		"study_notebook":
			AudioEngine.play_paper_rustle()
		"study_counterweight":
			AudioEngine.play_door_unlock(is_future)
		"kitchen_seeds_jar":
			affects_other_era = true
		"kitchen_pantry_crank":
			AudioEngine.play_door_unlock(is_future)
		"music_place_vinyl":
			AudioEngine.play_lock_click()
		"music_turntable_play":
			AudioEngine.play_vinyl_scratch()
		"music_piano_1956":
			affects_other_era = true
			AudioEngine.play_piano_note(0.55, true)
		"music_piano_2056":
			AudioEngine.play_door_unlock(is_future)
		_:
			AudioEngine.play_pawstep("wood_furniture", true)

	if target_id in ["window_ivy_pot", "water_bowl", "ceiling_keys", "mantel_clock", "secret_den_enter", "parlor_chest_unlock", "r1_radiator_open", "r1_clock_wind", "r1_trunk_padlock_unlock", "r1_trunk_latch_scratch", "r1_exit_unlock", "water_pitcher", "study_book_wedge", "study_counterweight", "kitchen_seeds_jar", "kitchen_pantry_crank", "music_place_vinyl", "music_turntable_play", "music_piano_1956", "music_piano_2056"]:
		if target_id != "music_turntable_play" and not _verify_playthrough and not _capture_native and not _audit_materials:
			_hitstop_timer = 0.036
		_trigger_camera_micro_focus(fx_pos)
	if affects_other_era and not _capture_native:
		_spawn_time_echo_ripple(fx_pos, cat_id == "sol")
		if cat_id == "sol":
			_spawn_future_echo_trail(fx_pos, target_id)
			if not _first_echo_pulsed:
				_first_echo_pulsed = true
				if _touch_controls != null:
					_touch_controls.pulse_era_button(true)
				if hud.has_method("pulse_era_hint"):
					hud.call("pulse_era_hint")


func _spawn_future_echo_trail(world_pos: Vector3, target_id: String) -> void:
	var col_base := Color(0.76, 0.80, 0.96, 0.82)
	var is_rail := (target_id == "study_book_wedge")
	for i in range(9):
		var t := float(i) / 8.0
		var col := col_base.lerp(Color(0.46, 0.58, 0.92, 0.80), t)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.42
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var quad := QuadMesh.new()
		var sz := lerpf(0.032, 0.056, sin(t * PI))
		quad.size = Vector2(sz, sz)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		var start_p := world_pos + Vector3(randf_range(-0.10, 0.10), 0.14 + t * 0.25, randf_range(-0.10, 0.10))
		mi.position = start_p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vfx_root.add_child(mi)
		var drift := Vector3(1.15, 0.12, -0.18) if is_rail else Vector3(randf_range(-0.14, 0.14), 0.92 + float(i % 3) * 0.14, randf_range(-0.10, 0.10))
		_memory_dust.append({
			"mesh": mi,
			"mat": mat,
			"age": -float(i) * 0.045,
			"dur": 1.10,
			"drift": drift,
		})


func _spawn_echo_guide_sparks(from_pos: Vector3, target_pos: Vector3) -> void:
	for i in range(5):
		var t := float(i) / 4.0
		var col := Color(0.84, 0.80, 0.96, 0.82).lerp(Color(0.56, 0.78, 1.0, 0.82), t)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.48
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var quad := QuadMesh.new()
		quad.size = Vector2(0.036, 0.036)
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
			"target": target_pos,
			"age": -float(i) * 0.09,
			"dur": 1.35,
			"offset": float(i) * 0.12,
		})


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

	var held_item: String = GameState.mouth_item
	if held_item.is_empty():
		var st := GameState.room_state
		var keys_dropped: bool = false
		for entry in GameState.get_room_dropped_items():
			if entry is Dictionary and String((entry as Dictionary).get("item", "")) == "chimney_keys":
				keys_dropped = true
				break
		if bool(st.get("has_chimney_keys", false)) and not bool(st.get("secret_den_entered", false)) and not bool(st.get("trunk_padlock_unlocked", false)) and not bool(st.get("trunk_opened", false)) and not keys_dropped:
			held_item = "chimney_keys"
	_cat_sol.set_carried_key(held_item if sol_active else "")
	_cat_nyx.set_carried_key(held_item if not sol_active else "")
	if hud != null and hud.has_method("update_mouth_slot"):
		hud.call("update_mouth_slot", not held_item.is_empty(), held_item, not sol_active)


func _process(delta: float) -> void:
	if _capture_workbench:
		if _workbench_runner != null:
			_workbench_runner.step_and_capture()
		return
	var dt := minf(delta, 0.05)
	if _capture_stanza1:
		if _stanza1_capture_runner != null:
			_stanza1_capture_runner.step(dt)
		return
	if _capture_steam_kit:
		_process_steam_kit_capture(dt)
		return
	if _capture_native:
		_process_native_capture(dt)
		return
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		_update_camera(dt, _cat_sol.position if GameState.active_cat == "sol" else _cat_nyx.position)
		return
	_elapsed += dt
	if _dailies_mode and _dailies_director != null:
		if hud != null and hud.has_method("set_dailies_fade"):
			hud.call("set_dailies_fade", float(_dailies_director.call("get_veil_alpha")))
		AudioEngine.set_dailies_master_fade(float(_dailies_director.call("get_master_fade_linear")))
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
	if _echo_guide_cd > 0.0:
		_echo_guide_cd = maxf(0.0, _echo_guide_cd - dt)
	if _echo_guide_look_timer > 0.0:
		_echo_guide_look_timer = maxf(0.0, _echo_guide_look_timer - dt)
	if _cat_call_cd > 0.0:
		_cat_call_cd = maxf(0.0, _cat_call_cd - dt)
	if _era_switch_cooldown > 0.0:
		_era_switch_cooldown = maxf(0.0, _era_switch_cooldown - dt)
	if _last_sound_timer > 0.0:
		_last_sound_timer = maxf(0.0, _last_sound_timer - dt)
	_sync_dropped_item_nodes(_elapsed)
	if _echo_reply_timer > 0.0:
		_echo_reply_timer -= dt
		if _echo_reply_timer <= 0.0:
			_echo_reply_timer = -1.0
			var reply_partner: CatController = _cat_sol if _echo_reply_is_sol else _cat_nyx
			if reply_partner != null and not _capture_native:
				reply_partner.react_to_meow(_echo_reply_pos)
				reply_partner.trigger_expressive_meow(true)
				AudioEngine.play_cat_call(_echo_reply_is_sol, true)
				_spawn_meow_ripple(reply_partner.position, _echo_reply_is_sol, 1.85, 0.36)
				AchievementsManager.record_echo_duet()

	# Sequenza epilogo in-engine ("Incontro dei due secoli")
	if _in_epilogue:
		_epilogue_elapsed += dt
		GameState.timeline_blend = lerpf(GameState.timeline_blend, GameState.target_blend, clampf(0.95 * dt, 0.0, 1.0))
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
				"rain_calm": _epilogue_rain_calm,
				"window_mood": _get_room_lighting_arc(GameState.get_room_id()),
				"volumetric_fog_active": _volumetric_fog_active,
			}
			_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, epi_feedback)
		_cat_sol.update_idle_visual(dt, _cat_nyx.position)
		_cat_nyx.update_idle_visual(dt, _cat_sol.position)
		_update_camera(dt, Vector3(-1.60, 0.45, 1.45))
		_update_ripples(dt)
		return

	# Vetrina silenziosa dei titoli di coda: 4 diorami vivi alternando 1956 e 2056
	if _in_credits:
		_credits_elapsed += dt
		_credits_stop_timer += dt
		if _credits_stop_timer >= CREDITS_STOP_DUR:
			_credits_stop_timer = 0.0
			_credits_stop_idx += 1
			_apply_credits_stop(_credits_stop_idx)
		_apply_era_visuals(GameState.timeline_blend)
		if _current_room != null:
			var cr_feedback: Dictionary = {
				"active_cat_pos": Vector3.ZERO,
				"active_cat_speed": 0.0,
				"active_cat_grounded": true,
				"proximity_id": "",
				"hint_boost_id": "",
				"contact_id": "",
				"contact_ratio": 0.0,
				"capture_native": false,
				"rain_calm": 0.0,
				"window_mood": _get_room_lighting_arc(GameState.get_room_id()),
				"volumetric_fog_active": _volumetric_fog_active,
			}
			_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, dt, cr_feedback)
		if _cat_sol != null and _cat_nyx != null:
			_cat_sol.update_idle_visual(dt, _cat_nyx.position)
			_cat_nyx.update_idle_visual(dt, _cat_sol.position)
		var stops := _get_credits_stops()
		var cur_stop: Dictionary = stops[_credits_stop_idx % stops.size()]
		var base_look: Vector3 = cur_stop.get("look", Vector3(-0.18, 1.05, -0.48)) as Vector3
		var sway_amp: float = 0.0 if GameState.reduce_camera_motion else 1.0
		var glide_x: float = sin(_credits_elapsed * 0.22) * 0.65 * sway_amp
		var glide_z: float = cos(_credits_elapsed * 0.17) * 0.28 * sway_amp
		var cr_look := base_look + Vector3(glide_x * 0.45, 0.0, glide_z * 0.45)
		var cr_offset := Vector3(3.85 + glide_x, 6.45, 11.45 + glide_z)
		camera.position = camera.position.lerp(cr_look + cr_offset, clampf(1.8 * dt, 0.0, 1.0))
		camera.fov = lerpf(camera.fov, BASE_CAMERA_FOV, clampf(4.0 * dt, 0.0, 1.0))
		camera.look_at(cr_look, Vector3.UP)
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

	# Guida silenziosa tramite il Gatto-Eco dopo 35s fermo senza progressi (ripetibile ogni 30s, zero popup)
	var hint_boost_id := ""
	if GameState.is_playing and not GameState.is_paused and _hint_idle_timer >= 35.0:
		var next_step := PuzzleLogic.get_next_required_step(GameState.room_state)
		if not next_step.is_empty():
			var step_world: Vector3 = next_step.get("world", Vector3.ZERO) as Vector3
			if String(next_step.get("cat", "")) == GameState.active_cat:
				hint_boost_id = String(next_step.get("id", ""))
			elif _era_hint_pulse_cd <= 0.0:
				_era_hint_pulse_cd = 30.0
				if _touch_controls != null:
					_touch_controls.pulse_era_button(true)
				if hud.has_method("pulse_era_hint"):
					hud.call("pulse_era_hint")
			if _echo_guide_cd <= 0.0 and partner_ctrl != null and not _capture_native:
				_echo_guide_cd = 30.0
				_echo_guide_look_timer = 2.8
				_echo_guide_target = step_world
				AudioEngine.play_echo_mrrp()
				_spawn_echo_guide_sparks(partner_ctrl.position + Vector3(0.0, 0.36, 0.0), step_world)

	_update_distant_lightning_and_thunder(dt)
	_update_echo_proximity_resonance(dt, active_ctrl, partner_ctrl)
	_update_century_echo_play(dt, active_ctrl, partner_ctrl)
	_update_sintonia_tra_i_secoli(dt, active_ctrl, partner_ctrl)

	var feedback: Dictionary = {
		"active_cat_pos": active_ctrl.position,
		"active_cat_speed": active_ctrl.horizontal_speed,
		"active_cat_grounded": active_ctrl.grounded,
		"active_cat_napping": active_ctrl.is_napping,
		"just_landed": false,
		"proximity_id": "",
		"hint_boost_id": hint_boost_id,
		"contact_id": _contact_id,
		"contact_ratio": 0.0,
		"capture_native": _capture_native,
		"lightning_flash": _lightning_flash,
		"window_mood": _get_room_lighting_arc(GameState.get_room_id()),
		"volumetric_fog_active": _volumetric_fog_active,
	}

	var shown_world_prompt := false
	if _observe_mode and GameState.is_playing and not GameState.is_paused and _current_room != null:
		var pan_in := Vector2(
			Input.get_axis(&"move_left", &"move_right"),
			Input.get_axis(&"move_up", &"move_down")
		)
		if pan_in.length_squared() > 0.001:
			_observe_pan.x = clampf(_observe_pan.x + pan_in.x * 3.0 * dt, -3.1, 3.1)
			_observe_pan.y = clampf(_observe_pan.y + pan_in.y * 2.6 * dt, -2.5, 2.5)
	elif GameState.is_playing and not GameState.is_paused and _current_room != null and not _is_transitioning:
		# 1. Cambio epoca locale (era_switch: Tab / Gamepad RB / touch) con cooldown anti-spam 0.35s
		var wants_era: bool = Input.is_action_just_pressed(&"era_switch") or (_touch_controls != null and _touch_controls.consume_era_switch()) or (_dailies_director != null and bool(_dailies_director.call("consume_era_switch")))
		if wants_era and _era_switch_cooldown <= 0.0:
			_era_switch_cooldown = ERA_SWITCH_COOLDOWN
			GameState.toggle_local_era()

		# 2. Miagolio di Risonanza (cat_meow: Q / RMB / Gamepad Y / touch)
		var wants_cat_call: bool = Input.is_action_just_pressed(&"cat_meow") or (_touch_controls != null and _touch_controls.consume_cat_call())
		if wants_cat_call:
			_trigger_expressive_cat_call(active_ctrl, partner_ctrl)
		if Input.is_action_pressed(&"cat_meow") and not _capture_native and not _dailies_mode:
			_cat_call_hold_timer += dt
		else:
			_cat_call_hold_timer = 0.0

		var active_comfort: Dictionary = _find_comfort_spot(active_ctrl.position, GameState.active_cat) if (not _capture_native and not _dailies_mode and active_ctrl.grounded) else {}
		var dailies_rest: bool = (_dailies_director != null and _dailies_director.has_method("consume_rest") and bool(_dailies_director.call("consume_rest")))
		if active_ctrl.grounded and (dailies_rest or (not _capture_native and not _dailies_mode and _touch_controls != null and _touch_controls.consume_rest())):
			if active_ctrl.is_napping:
				_wake_active_cat_from_nap(active_ctrl)
			else:
				_start_active_cat_nap(active_ctrl, active_comfort)

		# 3. Movimento proiettato sulla camera a 45° (move_left/right/up/down)
		var move_vec := Vector2.ZERO
		var raw_move_y: float = 0.0
		if _dailies_director != null:
			move_vec = _dailies_director.get("world_move_vector") as Vector2
			if move_vec.length() > 1.0:
				move_vec = move_vec.normalized()
		else:
			var raw_move := Vector2(
				Input.get_axis(&"move_left", &"move_right"),
				Input.get_axis(&"move_up", &"move_down")
			)
			if _touch_controls != null and _touch_controls.move_vector.length_squared() > 0.0001:
				raw_move = _touch_controls.move_vector
			raw_move_y = raw_move.y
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
		var sprinting: bool = (_touch_controls != null and _touch_controls.is_sprinting) or (_dailies_director != null and bool(_dailies_director.get("is_sprinting")))

		# 4. Agilita' felina unificata (cat_agility: Space / Gamepad A / touch -> salto, ClimbableSurface, HighPerch)
		var jump_pressed: bool = Input.is_action_just_pressed(&"cat_agility") or (_touch_controls != null and _touch_controls.consume_jump()) or (_dailies_director != null and bool(_dailies_director.call("consume_jump")))
		var jump_held: bool = Input.is_action_pressed(&"cat_agility") or (_touch_controls != null and _touch_controls.is_jump_held) or (_dailies_director != null)

		var is_fut_cat: bool = (GameState.active_cat == "nyx")
		var climb_entry: Dictionary = {}
		var perch_link: Dictionary = {}
		if _current_room != null and not active_ctrl.is_climbing and not active_ctrl.is_perch_leaping():
			climb_entry = _current_room.find_climb_entry(active_ctrl.position, is_fut_cat)
			if climb_entry.is_empty() and active_ctrl.grounded:
				perch_link = _current_room.find_reachable_perch_link(active_ctrl.position, move_vec, is_fut_cat)
		var near_climb: bool = not climb_entry.is_empty()
		var near_perch: bool = not perch_link.is_empty()
		if near_climb and jump_pressed:
			var surf_obj: ClimbableSurface = climb_entry.get("surface", null) as ClimbableSurface
			if surf_obj != null:
				active_ctrl.start_climb_surface(surf_obj, bool(climb_entry.get("from_top", false)))
				if _current_room.has_method("notify_climb_started"):
					_current_room.call("notify_climb_started", surf_obj.surface_id, is_fut_cat)
				jump_pressed = false
				near_climb = false
		elif near_perch and jump_pressed:
			var dst_pos: Vector3 = perch_link.get("target_pos", active_ctrl.position) as Vector3
			active_ctrl.start_perch_leap(dst_pos, float(perch_link.get("arc_height", 0.65)), float(perch_link.get("duration", 0.42)))
			jump_pressed = false
			near_perch = false

		# Interruzione immediata e fluida di riposo, graffio e agguato appena ci si muove o salta
		if move_vec.length_squared() > 0.02 or jump_pressed:
			if active_ctrl.is_napping:
				_wake_active_cat_from_nap(active_ctrl)
			else:
				active_ctrl.cancel_postures_smooth()
			_paw_hold_active = false
			_paw_hold_timer = 0.0
			_paw_hold_fired = false
			_paw_hold_target.clear()

		# 5. InteractionResolver unico: seleziona AL MASSIMO UN bersaglio frontale (priorita' rigida 1..4)
		var mem_prox := _find_proximity_memory(active_ctrl.position)
		var resolved: Dictionary = InteractionResolver.resolve(
			_current_room,
			GameState.room_state,
			GameState.active_cat,
			active_ctrl.position,
			active_ctrl.rotation.y,
			active_ctrl.grounded,
			GameState.mouth_item,
			mem_prox,
			active_comfort,
			GameState.get_room_dropped_items()
		)

		# 6. Zampa contestuale unificata (cat_paw: E / LMB / Gamepad X / touch) — tocco rapido vs pressione 0.4s
		var dailies_meow: bool = (_dailies_director != null and bool(_dailies_director.call("consume_meow")))
		var paw_just_pressed: bool = Input.is_action_just_pressed(&"cat_paw") or (_touch_controls != null and _touch_controls.consume_meow())
		var paw_held_now: bool = Input.is_action_pressed(&"cat_paw") or (_touch_controls != null and _touch_controls.is_paw_held)
		var paw_just_released: bool = Input.is_action_just_released(&"cat_paw") or (_touch_controls != null and _touch_controls.consume_paw_released())

		if dailies_meow:
			if active_ctrl.is_napping:
				_wake_active_cat_from_nap(active_ctrl)
			elif not resolved.is_empty():
				_execute_resolved_interaction(resolved, active_ctrl)
			else:
				_execute_paw_fallback(active_ctrl, partner_ctrl, 1.0, false)
		elif paw_just_pressed:
			if active_ctrl.is_napping:
				_wake_active_cat_from_nap(active_ctrl)
			elif not resolved.is_empty() and not bool(resolved.get("hold_required", false)):
				_execute_resolved_interaction(resolved, active_ctrl)
			else:
				_paw_hold_active = true
				_paw_hold_timer = 0.0
				_paw_hold_fired = false
				_paw_hold_target = resolved.duplicate() if (not resolved.is_empty() and bool(resolved.get("hold_required", false))) else {}
		elif _paw_hold_active:
			if paw_held_now and active_ctrl.grounded:
				_paw_hold_timer += dt
				if not _paw_hold_target.is_empty():
					if not _paw_hold_fired and _paw_hold_timer >= PAW_HOLD_THRESHOLD:
						_paw_hold_fired = true
						_execute_resolved_interaction(_paw_hold_target, active_ctrl)
						_paw_hold_active = false
						_paw_hold_timer = 0.0
						_paw_hold_target.clear()
				elif not GameState.mouth_item.is_empty():
					if not _paw_hold_fired and _paw_hold_timer >= PAW_HOLD_THRESHOLD:
						_paw_hold_fired = true
						var fwd_drop := Vector3(sin(active_ctrl.rotation.y), 0.0, cos(active_ctrl.rotation.y))
						var drop_pos := active_ctrl.position + fwd_drop * 0.42
						var dropped_ok: bool = GameState.drop_mouth_item_at(drop_pos)
						if dropped_ok:
							active_ctrl.trigger_paw_swipe(drop_pos, false)
							AudioEngine.play_object_nudge()
							_update_cat_spectral_and_keys()
							_rebuild_dropped_item_nodes()
						_paw_hold_active = false
						_paw_hold_timer = 0.0
				elif _paw_hold_timer >= 0.25:
					var charge_01 := clampf((_paw_hold_timer - 0.25) / 0.45, 0.0, 1.0)
					var ptgt := _current_room.find_pounce_target(active_ctrl.position, active_ctrl.rotation.y, GameState.timeline_blend)
					active_ctrl.set_pounce_charge(true, 0.35 + charge_01 * 0.65, ptgt.get("pos", Vector3.ZERO) as Vector3, bool(ptgt.get("found", false)))
			if _paw_hold_active and (paw_just_released or not paw_held_now):
				var held_dur: float = _paw_hold_timer
				var was_fired: bool = _paw_hold_fired
				var had_hold_target: bool = not _paw_hold_target.is_empty()
				_paw_hold_active = false
				_paw_hold_timer = 0.0
				_paw_hold_fired = false
				_paw_hold_target.clear()
				if not was_fired:
					if not had_hold_target and GameState.mouth_item.is_empty() and held_dur >= 0.25 and active_ctrl.grounded:
						var p_charge := clampf((held_dur - 0.25) / 0.45, 0.0, 1.0)
						var ptgt_rel := _current_room.find_pounce_target(active_ctrl.position, active_ctrl.rotation.y, GameState.timeline_blend)
						var has_ptgt := bool(ptgt_rel.get("found", false))
						var ptgt_pos := ptgt_rel.get("pos", Vector3.ZERO) as Vector3
						var p_pow: float = active_ctrl.trigger_pounce_release(p_charge, ptgt_pos, has_ptgt)
						var pounce_spot: Vector3 = ptgt_pos if has_ptgt else active_ctrl.position
						_current_room.scare_moths_near(pounce_spot, 2.2)
						_current_room.scare_leaves_near(pounce_spot, 2.5)
						_current_room.try_tip_box_pounce(active_ctrl.position, active_ctrl.rotation.y, GameState.timeline_blend >= 0.5)
						_execute_paw_fallback(active_ctrl, partner_ctrl, p_pow, true)
					else:
						active_ctrl.set_pounce_charge(false, 0.0)
						if not had_hold_target:
							var dt_tap := _elapsed - _paw_last_tap_time
							_paw_last_tap_time = _elapsed
							var sc_near := _current_room.find_scratchable_surface(active_ctrl.position, active_ctrl.rotation.y, GameState.room_state, GameState.timeline_blend)
							if dt_tap <= 0.30 and bool(sc_near.get("found", false)) and active_ctrl.grounded:
								active_ctrl.trigger_free_scratch(1.2, sc_near.get("pos", Vector3.ZERO) as Vector3, true, bool(sc_near.get("is_wood", false)))
								_current_room.trigger_flour_scratch_near(active_ctrl.position, GameState.timeline_blend >= 0.5)
							else:
								_execute_paw_fallback(active_ctrl, partner_ctrl, 1.0, false)

		# Trigger automatico pisolino su comfort spot dopo 3.5s fermo o tenendo premuto Miao (0.45s)
		if not active_comfort.is_empty() and not active_ctrl.is_napping and move_vec.length_squared() < 0.01 and not jump_pressed:
			_comfort_idle_timer += dt
			if _comfort_idle_timer >= 3.5 or _cat_call_hold_timer >= 0.45:
				_start_active_cat_nap(active_ctrl, active_comfort)
		elif active_comfort.is_empty() and not active_ctrl.is_napping and active_ctrl.grounded and _cat_call_hold_timer >= 0.45 and move_vec.length_squared() < 0.01:
			_start_active_cat_nap(active_ctrl, {})
		else:
			_comfort_idle_timer = 0.0

		# Strusciata affettuosa automatica camminando piano vicino a gambe mobili, spigoli o Gatto-Eco
		if _rub_cooldown > 0.0:
			_rub_cooldown = maxf(0.0, _rub_cooldown - dt)
		elif not _capture_native and not _dailies_mode and active_ctrl.grounded and active_ctrl.horizontal_speed > 0.22 and active_ctrl.horizontal_speed < 1.80 and not active_ctrl.is_napping:
			var rub_found := false
			var rub_pos := Vector3.ZERO
			if partner_ctrl != null and active_ctrl.position.distance_to(partner_ctrl.position) < 0.72:
				rub_found = true
				rub_pos = partner_ctrl.position
			else:
				var r_surf := _current_room.find_rub_surface(active_ctrl.position, GameState.active_cat, GameState.room_state)
				if bool(r_surf.get("found", false)):
					rub_found = true
					rub_pos = r_surf["pos"] as Vector3
			if rub_found:
				var local_r := active_ctrl.to_local(rub_pos)
				var side := 1.0 if local_r.x >= 0.0 else -1.0
				active_ctrl.trigger_affection_rub(side, rub_pos)
				AudioEngine.play_echo_mrrp()
				_rub_cooldown = 4.6

		# Avanzamento milestone onboarding diegetico auto-pulente
		if not _capture_native and not _dailies_mode:
			if move_vec.length_squared() > 0.04:
				_onb_move_timer += dt
				if _onb_move_timer >= 1.5:
					GameState.mark_onboarding_done("move")
			if jump_pressed:
				GameState.mark_onboarding_done("jump")

		if GameState.active_cat == "nyx" and GameState.timeline_blend >= 0.5 and active_ctrl.grounded and active_ctrl.horizontal_speed > 0.30:
			_footprint_timer -= dt
			if _footprint_timer <= 0.0:
				_footprint_timer = 0.42
				_spawn_nyx_footprint(active_ctrl.position)

		# Prompt contestuale singolo in-world (AL MASSIMO UNO: priorita' InteractionResolver -> Climb -> Perch -> Lascia)
		var has_resolved: bool = not resolved.is_empty()
		var resolved_kind: String = String(resolved.get("kind", "")) if has_resolved else ""
		var has_cur: bool = has_resolved and (resolved_kind == "puzzle" or resolved_kind == "dropped_item")
		var cur_world: Vector3 = (resolved.get("world", Vector3.ZERO) as Vector3) if has_resolved else Vector3.ZERO
		if resolved_kind == "puzzle":
			feedback["proximity_id"] = String(resolved.get("id", ""))
			_spawn_interaction_hint(cur_world)
		var suppress_world_ui := _capture_native or _dailies_mode or _capture_workbench or _verify_playthrough
		if not suppress_world_ui and hud.has_method("update_world_prompt"):
			if has_resolved:
				var prompt_lbl: String = String(resolved.get("verb", "Usa"))
				var prompt_action: String = String(resolved.get("action", "cat_paw"))
				var hold_req: bool = bool(resolved.get("hold_required", false))
				var hold_prog: float = clampf(_paw_hold_timer / PAW_HOLD_THRESHOLD, 0.0, 1.0) if (hold_req and _paw_hold_active and not _paw_hold_target.is_empty()) else 0.0
				var anchor_world: Vector3 = cur_world + Vector3(0.0, 0.36, 0.0)
				if not camera.is_position_behind(anchor_world):
					var screen_pt := camera.unproject_position(anchor_world)
					if get_viewport().get_visible_rect().grow(-12.0).has_point(screen_pt):
						hud.call("update_world_prompt", true, screen_pt, prompt_lbl, true, is_fut_cat, "", prompt_action, false, hold_prog)
						shown_world_prompt = true
			elif near_climb:
				var climb_anchor: Vector3 = climb_entry.get("prompt_pos", active_ctrl.position + Vector3(0.0, 0.85, 0.0)) as Vector3
				var climb_lbl: String = String(climb_entry.get("label", "Sali"))
				if not camera.is_position_behind(climb_anchor):
					var climb_pt := camera.unproject_position(climb_anchor)
					if get_viewport().get_visible_rect().grow(-12.0).has_point(climb_pt):
						hud.call("update_world_prompt", true, climb_pt, climb_lbl, true, is_fut_cat, "", "cat_agility", true, 0.0)
						shown_world_prompt = true
			elif near_perch:
				var perch_anchor: Vector3 = perch_link.get("prompt_pos", active_ctrl.position + Vector3(0.0, 0.85, 0.0)) as Vector3
				if not camera.is_position_behind(perch_anchor):
					var perch_pt := camera.unproject_position(perch_anchor)
					if get_viewport().get_visible_rect().grow(-12.0).has_point(perch_pt):
						hud.call("update_world_prompt", true, perch_pt, "Salta", true, is_fut_cat, "", "cat_agility", false, 0.0)
						shown_world_prompt = true
			elif _paw_hold_active and not GameState.mouth_item.is_empty() and _paw_hold_timer > 0.06:
				var drop_anchor: Vector3 = active_ctrl.position + Vector3(0.0, 0.72, 0.0)
				if not camera.is_position_behind(drop_anchor):
					var drop_pt := camera.unproject_position(drop_anchor)
					if get_viewport().get_visible_rect().grow(-12.0).has_point(drop_pt):
						var drop_prog: float = clampf(_paw_hold_timer / PAW_HOLD_THRESHOLD, 0.0, 1.0)
						hud.call("update_world_prompt", true, drop_pt, "Lascia", true, is_fut_cat, "", "cat_paw", false, drop_prog)
						shown_world_prompt = true
		if hud.has_method("update_mouth_slot"):
			var held_now: String = GameState.mouth_item
			hud.call("update_mouth_slot", not held_now.is_empty(), held_now, GameState.active_cat == "nyx")
		if hud.has_method("update_onboarding_context"):
			var near_any_paw: bool = has_resolved or near_climb or near_perch or _is_near_any_interactive_prop(active_ctrl.position)
			hud.call("update_onboarding_context", near_any_paw, _onb_echo_unlocked)
		if _puzzle_focus_ring != null and _puzzle_focus_mat != null:
			if has_cur and not suppress_world_ui and SettingsManager.highlight_key_objects:
				var ring_pulse := 0.90 + 0.12 * sin(_elapsed * 3.8)
				_puzzle_focus_ring.visible = true
				_puzzle_focus_ring.position = Vector3(cur_world.x, maxf(0.016, cur_world.y - 0.12), cur_world.z)
				_puzzle_focus_ring.scale = Vector3(0.92 * ring_pulse, 0.92 * ring_pulse, 0.92 * ring_pulse)
				var fcol := Color(1.0, 0.78, 0.42, 0.22) if GameState.active_cat == "sol" else Color(0.58, 0.84, 1.0, 0.22)
				_puzzle_focus_mat.albedo_color = fcol
			else:
				_puzzle_focus_ring.visible = false

		var look_active := has_resolved
		var look_pos := cur_world
		var edge_watch := false
		if not look_active and not mem_prox.is_empty():
			look_active = true
			look_pos = mem_prox.get("pos", Vector3.ZERO) as Vector3
		elif not look_active and _current_room != null and _current_room.has_method("find_feline_interest_target"):
			var interest: Dictionary = _current_room.call("find_feline_interest_target", active_ctrl.position, GameState.timeline_blend) as Dictionary
			look_active = bool(interest.get("found", false))
			look_pos = interest.get("pos", Vector3.ZERO) as Vector3
			edge_watch = bool(interest.get("edge_teeter", false))
		active_ctrl.set_body_language_context(edge_watch, _last_sound_timer > 0.0, _last_sound_pos)

		# Segreto Stanza 3 (prima di step_physics per cogliere subito la farina prima che sample_stain_at sovrascriva in water)
		var fut_pre := GameState.timeline_blend >= 0.5
		if _current_room is Room3Kitchen and active_ctrl.get_stain_kind() == "flour":
			var r3k := _current_room as Room3Kitchen
			var near_sink_w: bool = r3k.is_cat_near_faucet_stream(active_ctrl.position, fut_pre)
			var in_puddle_w: bool = fut_pre and r3k.ambient_interactables != null and r3k.ambient_interactables.is_pos_in_puddle(active_ctrl.position)
			if near_sink_w or in_puddle_w:
				active_ctrl.reset_wet_steps()
				active_ctrl.trigger_wet_paw_shake(Vector3(0.0, 0.0, 1.0))
				AudioEngine.play_faucet_splash(fut_pre)
				r3k.spawn_water_wash_puff(active_ctrl.position)

		var phys: Dictionary = {}
		if active_ctrl.is_climbing:
			var climb_y: float = -raw_move_y
			if absf(climb_y) < 0.15 and jump_held and not jump_pressed:
				climb_y = 0.85
			phys = active_ctrl.step_climbing(dt, climb_y, jump_pressed, look_pos, look_active)
		else:
			phys = active_ctrl.step_physics(
				dt, move_vec, sprinting, jump_pressed,
				_current_room, GameState.room_state,
				look_pos, look_active, jump_held
			)
		var just_landed := bool(phys.get("just_landed", false))
		feedback["just_landed"] = just_landed
		if just_landed:
			_spawn_dust_motes(active_ctrl.position)
			var impact_vy := float(phys.get("impact_vy", 0.0))
			if impact_vy >= 5.0 and not _capture_native and not GameState.reduce_camera_motion:
				_cam_land_dip_t = 0.18
				_cam_land_dip_amp = clampf((impact_vy - 4.2) * 0.0085, 0.015, 0.022)
			if not _capture_native and not _verify_playthrough:
				AudioEngine.trigger_haptic_landing()
		elif sprinting and not _was_sprinting and active_ctrl.grounded:
			_spawn_dust_motes(active_ctrl.position)
		_was_sprinting = sprinting

		# Interazioni fisiche spontanee (spinta, graffio, raccolta naturale)
		var contact := PuzzleLogic.evaluate_spontaneous_contact(
			GameState.room_state, GameState.active_cat,
			active_ctrl.position, move_vec, active_ctrl.horizontal_speed, just_landed, GameState.mouth_item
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

		# "If I fits, I sits": ingresso/riposo dentro scatole, ceste, casse e custodia di velluto
		var fut_now := GameState.timeline_blend >= 0.5
		var active_box: Dictionary = _current_room.find_active_cat_box(active_ctrl.position, fut_now)
		if not active_box.is_empty():
			_current_room.notify_box_entered(active_box)
			active_ctrl.set_box_nestle(true, float(active_box.get("rim_y", 0.24)))
			AchievementsManager.record_box_visit(GameState.get_room_id())
		else:
			active_ctrl.set_box_nestle(false, 0.24)

		# Reazione zampa bagnata vicino al rubinetto aperto in Cucina (1956)
		if _current_room is Room3Kitchen and (_current_room as Room3Kitchen).is_cat_near_faucet_stream(active_ctrl.position, fut_now):
			if active_ctrl.trigger_wet_paw_shake(Vector3(0.0, 0.0, 1.0)):
				AudioEngine.play_faucet_splash(false)

		# Reazione specchio ovale antico in Stanza 4
		if _mirror_meow_pulse > 0.0:
			_mirror_meow_pulse = maxf(0.0, _mirror_meow_pulse - dt)
		if _current_room is Room4Music:
			var m_res: Dictionary = (_current_room as Room4Music).update_mirror_reaction(dt, _elapsed, active_ctrl.position, active_ctrl.horizontal_speed, fut_now, _mirror_meow_pulse > 0.0)
			active_ctrl.set_mirror_curiosity(bool(m_res.get("curious", false)), m_res.get("mirror_pos", Vector3.ZERO) as Vector3, float(m_res.get("tilt_rad", 0.28)))
		else:
			active_ctrl.set_mirror_curiosity(false)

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

		# Passaggio porte bidirezionali (uscita verso stanza successiva o rientro verso stanza precedente)
		if _door_reentry_cooldown > 0.0:
			_door_reentry_cooldown = maxf(0.0, _door_reentry_cooldown - dt)
		elif _current_room.is_cat_at_open_exit(active_ctrl.position, GameState.room_state):
			_begin_room_advance()
		elif _current_room.is_cat_at_return_door(active_ctrl.position):
			_begin_room_return()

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
	var suppress_occ: bool = _capture_native or _dailies_mode or _capture_workbench or _verify_playthrough or _audit_materials or _in_epilogue or not GameState.is_playing
	if active_ctrl != null:
		active_ctrl.update_occlusion(dt, camera, _current_room, GameState.room_state, suppress_occ)
	if partner_ctrl != null:
		partner_ctrl.update_occlusion(dt, camera, _current_room, GameState.room_state, true)
	_update_ripples(dt)
	_update_resonance_vfx(dt)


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
			_last_sound_pos = Vector3(pos.x, pos.y, 0.10)
			_last_sound_timer = 1.35
			if is_past:
				GameState.record_piano_echo_note(key_idx)
				if not _r4_consec_notes.has(key_idx):
					_r4_consec_notes.append(key_idx)
				if _r4_consec_notes.size() >= 4 and not _r4_chord_secret_fired:
					_r4_chord_secret_fired = true
					r4.trigger_secret_chord_harmony()
					AchievementsManager.record_piano_secret()
					if not _capture_native:
						AudioEngine.play_secret_chord_shimmer()
			if not _capture_native:
				AudioEngine.trigger_haptic(15)
	else:
		_last_piano_key_idx = -1
		_r4_consec_notes.clear()
		_r4_chord_secret_fired = false

	# 1b. Duetto libero nel 2056: quando Nyx si avvicina al pianoforte, i tasti ripetono l'ultima melodia di Sol (1956)
	if _piano_echo_cd > 0.0:
		_piano_echo_cd = maxf(0.0, _piano_echo_cd - dt)
	if not is_past and not _capture_native and not _in_epilogue and _piano_echo_cd <= 0.0:
		if not GameState.room4_piano_echo_notes.is_empty():
			var nyx_dist_piano: float = Vector2(pos.x - Room4Music.PIANO_X, pos.z - 0.10).length()
			if nyx_dist_piano < 2.75:
				_piano_echo_cd = 7.5
				r4.play_free_echo_melody(GameState.room4_piano_echo_notes)
				_last_sound_pos = Vector3(Room4Music.PIANO_X, 1.0, 0.10)
				_last_sound_timer = 1.65

	# 2. Giradischi anni '50 nel 1956 (Sol fa saltare la puntina)
	if is_past and pos.y >= 0.68 and _turntable_cooldown <= 0.0 and Vector2(pos.x + 5.48, pos.z - 2.52).length() < 0.48:
		_turntable_cooldown = 2.6
		r4.trigger_turntable_bump()
		AudioEngine.play_vinyl_scratch()
		_last_sound_pos = Vector3(-5.48, 0.92, 2.52)
		_last_sound_timer = 1.50


func _update_century_echo_play(dt: float, active_ctrl: CatController, partner_ctrl: CatController) -> void:
	if _echo_toy_cd > 0.0:
		_echo_toy_cd = maxf(0.0, _echo_toy_cd - dt)
	if active_ctrl == null or partner_ctrl == null or _current_room == null or not GameState.is_playing or GameState.is_paused or _capture_native or _dailies_mode:
		_shared_nap_timer = 0.0
		_shared_nap_active = false
		if partner_ctrl != null:
			partner_ctrl.set_echo_shared_nap(false)
		return
	var fut_now: bool = GameState.timeline_blend >= 0.5
	# 1. Passarsi i giochi attraverso il secolo (l'Eco-Gatto rimanda il gioco verso il giocatore attivo)
	if _echo_toy_cd <= 0.0:
		var play_hit: Dictionary = _current_room.try_echo_play_with_toys(partner_ctrl.position, active_ctrl.position, fut_now)
		if bool(play_hit.get("hit", false)):
			_echo_toy_cd = 1.6
			var toy_pos: Vector3 = play_hit.get("pos", partner_ctrl.position) as Vector3
			partner_ctrl.trigger_echo_play_bat(toy_pos)
			AudioEngine.play_echo_mrrp()
			AchievementsManager.record_echo_duet()
			_spawn_time_echo_ripple(toy_pos, GameState.active_cat == "nyx")
	# 1b. Segreto Stanza 1: valzer radio + pisolino al camino -> Nyx-eco si siede calma sotto la finestra Nord-Ovest ad ascoltare
	if _current_room is Room1Parlor and (_current_room as Room1Parlor).secret_hearth_waltz_active and not NetworkCoop.is_connected_coop:
		_shared_nap_timer = 0.0
		_shared_nap_active = false
		partner_ctrl.set_echo_shared_nap(false)
		var waltz_spot := Vector3(-3.05, 0.0, -3.05)
		partner_ctrl.position = partner_ctrl.position.lerp(waltz_spot, clampf(dt * 1.45, 0.0, 1.0))
		partner_ctrl.rotation.x = 0.0
		partner_ctrl.rotation.z = 0.0
		var face_yaw: float = atan2(active_ctrl.position.x - partner_ctrl.position.x, active_ctrl.position.z - partner_ctrl.position.z)
		partner_ctrl.rotation.y = lerp_angle(partner_ctrl.rotation.y, face_yaw, clampf(dt * 3.8, 0.0, 1.0))
		partner_ctrl.set_echo_look_target(true, active_ctrl.position + Vector3(0.0, 0.16, 0.0))
		return
	# 2. Pisolino condiviso tra i due secoli (dopo 2.0s di ciambella vicino all'Eco)
	var dist_e: float = active_ctrl.position.distance_to(partner_ctrl.position)
	if active_ctrl.is_napping and (dist_e <= 2.6 or _shared_nap_active):
		_shared_nap_timer += dt
		if _shared_nap_timer >= 2.0:
			_shared_nap_active = true
			var side_dir := Vector2(partner_ctrl.position.x - active_ctrl.position.x, partner_ctrl.position.z - active_ctrl.position.z)
			if side_dir.length_squared() < 0.01:
				side_dir = Vector2(1.0, 0.0)
			else:
				side_dir = side_dir.normalized()
			var lim_x: float = _current_room.room_width * 0.5 - 0.8
			var lim_z: float = _current_room.room_depth * 0.5 - 0.8
			var tgt_x: float = clampf(active_ctrl.position.x + side_dir.x * 0.68, -lim_x, lim_x)
			var tgt_z: float = clampf(active_ctrl.position.z + side_dir.y * 0.68, -lim_z, lim_z)
			var tgt_pos := Vector3(tgt_x, active_ctrl.position.y, tgt_z)
			partner_ctrl.position = partner_ctrl.position.lerp(tgt_pos, clampf(dt * 1.65, 0.0, 1.0))
			partner_ctrl.rotation.x = 0.0
			partner_ctrl.rotation.z = 0.0
			if partner_ctrl.position.distance_to(tgt_pos) <= 0.30:
				partner_ctrl.set_echo_shared_nap(true)
				_shared_nap_spark_cd -= dt
				if _shared_nap_spark_cd <= 0.0:
					_shared_nap_spark_cd = 2.2
					_spawn_bond_spark_arc(
						active_ctrl.position + Vector3(0.0, 0.24, 0.0),
						partner_ctrl.position + Vector3(0.0, 0.24, 0.0)
					)
			else:
				partner_ctrl.set_echo_shared_nap(false)
				var move_yaw: float = atan2(tgt_pos.x - partner_ctrl.position.x, tgt_pos.z - partner_ctrl.position.z)
				partner_ctrl.rotation.y = lerp_angle(partner_ctrl.rotation.y, move_yaw, clampf(dt * 4.5, 0.0, 1.0))
	else:
		_shared_nap_timer = 0.0
		_shared_nap_active = false
		_shared_nap_spark_cd = 0.4
		partner_ctrl.set_echo_shared_nap(false)


func _process_feline_heat_and_ambient(dt: float, cat: CatController) -> void:
	if GameState.is_paused or not GameState.is_playing:
		_heat_idle_timer = 0.0
		if _purring_active:
			_purring_active = false
			cat.set_purring(false)
			AudioEngine.set_purring(false)
		AudioEngine.update_purr_haptic(false, dt)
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
	var should_purr := cat.nap_comfort_active or (cat.cat_id == "sol" and near_heat and _heat_idle_timer >= 2.2)
	if should_purr != _purring_active:
		_purring_active = should_purr
		cat.set_purring(should_purr)
		AudioEngine.set_purring(should_purr)
		if cat.nap_comfort_active:
			AudioEngine.set_music_volume(GameState.music_volume * 0.72)
			AchievementsManager.record_cozy_nap()
		elif not cat.is_napping:
			AudioEngine.set_music_volume(GameState.music_volume)
	AudioEngine.update_purr_haptic(cat.nap_comfort_active and not _capture_native and not _verify_playthrough, dt)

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


func _build_memory_nodes(room_id: String) -> void:
	# 8 Ricordi opzionali della Casa: 2 per stanza (1 nel 1956, 1 nel 2056) in punti raggiungibili via parkour
	var specs: Array[Dictionary] = []
	match room_id:
		"room1":
			specs = [
				{"id": "memory_room1_past", "pos": Vector3(-3.95, 0.46, 0.95)},
				{"id": "memory_room1_future", "pos": Vector3(3.60, 1.645, -4.46)},
			]
		"room2":
			specs = [
				{"id": "memory_room2_past", "pos": Vector3(-3.05, 0.50, -0.25)},
				{"id": "memory_room2_future", "pos": Vector3(2.55, 0.44, -0.55)},
			]
		"room3":
			specs = [
				{"id": "memory_room3_past", "pos": Vector3(-4.25, 0.54, 2.15)},
				{"id": "memory_room3_future", "pos": Vector3(5.28, 2.02, -3.15)},
			]
		"room4":
			specs = [
				{"id": "memory_room4_past", "pos": Vector3(0.45, 0.28, 1.15)},
				{"id": "memory_room4_future", "pos": Vector3(-5.50, 0.76, 2.12)},
			]

	for spec in specs:
		var id := String(spec["id"])
		if GameState.memories_found.has(id):
			continue
		var info: Dictionary = GameState.MEMORY_CATALOG.get(id, {}) as Dictionary
		var era := String(info.get("era", "nyx"))
		var pos: Vector3 = spec["pos"] as Vector3
		var is_past := (era == "sol")

		var root := Node3D.new()
		root.name = id
		root.position = pos
		rooms_root.add_child(root)

		var paper_m := MeshKit.mat(Color(0.84, 0.76, 0.62), 0.66, 0.0, null, Color(0.88, 0.68, 0.34) if is_past else Color(0.50, 0.70, 0.94), 0.24)
		var brass_m := MeshKit.mat(Color(0.82, 0.64, 0.28), 0.30, 0.82, null, Color(0.72, 0.52, 0.18), 0.18)
		var leather_m := MeshKit.mat(Color(0.44, 0.20, 0.14), 0.74, 0.0, null, Color(0.58, 0.30, 0.20), 0.14)
		var accent_m := MeshKit.mat(Color(0.56, 0.18, 0.16), 0.68)

		match id:
			"memory_room1_past":
				# Vecchia cartolina da una città di mare
				MeshKit.box(root, Vector3(0.24, 0.016, 0.16), Vector3.ZERO, paper_m, Vector3(0.0, 0.32, 0.0), false)
				MeshKit.box(root, Vector3(0.06, 0.018, 0.05), Vector3(0.07, 0.004, -0.04), accent_m, Vector3(0.0, 0.32, 0.0), false)
			"memory_room1_future":
				# Collare di pelle sbiadito con medaglietta d'ottone
				MeshKit.cyl(root, 0.095, 0.095, 0.022, Vector3(0.0, 0.012, 0.0), leather_m, Vector3.ZERO, 14, false)
				MeshKit.cyl(root, 0.068, 0.068, 0.026, Vector3(0.0, 0.014, 0.0), MeshKit.mat(Color(0.10, 0.10, 0.12), 0.85), Vector3.ZERO, 12, false)
				MeshKit.cyl(root, 0.026, 0.026, 0.010, Vector3(0.0, 0.016, 0.095), brass_m, Vector3.ZERO, 10, false)
			"memory_room2_past":
				# Biglietto di treno piegato
				MeshKit.box(root, Vector3(0.22, 0.018, 0.11), Vector3.ZERO, paper_m, Vector3(0.0, -0.26, 0.0), false)
				MeshKit.box(root, Vector3(0.18, 0.010, 0.022), Vector3(0.0, 0.012, 0.022), accent_m, Vector3(0.0, -0.26, 0.0), false)
			"memory_room2_future":
				# Lente d'ingrandimento incrinata
				MeshKit.cyl(root, 0.088, 0.088, 0.018, Vector3(-0.02, 0.016, 0.0), brass_m, Vector3.ZERO, 14, false)
				MeshKit.cyl(root, 0.072, 0.072, 0.022, Vector3(-0.02, 0.016, 0.0), MeshKit.mat(Color(0.62, 0.78, 0.90), 0.18, 0.15, null, Color(0.46, 0.68, 0.92), 0.24), Vector3.ZERO, 12, false)
				MeshKit.cyl(root, 0.016, 0.020, 0.16, Vector3(0.10, 0.016, 0.03), leather_m, Vector3(0.0, 0.28, PI * 0.5), 8, false)
			"memory_room3_past":
				# Ricettario aperto con macchia di tè
				MeshKit.box(root, Vector3(0.28, 0.022, 0.20), Vector3.ZERO, leather_m, Vector3(0.0, 0.18, 0.0), false)
				MeshKit.box(root, Vector3(0.25, 0.018, 0.17), Vector3(0.0, 0.012, 0.0), paper_m, Vector3(0.0, 0.18, 0.0), false)
				MeshKit.cyl(root, 0.030, 0.030, 0.006, Vector3(0.055, 0.024, 0.02), leather_m, Vector3.ZERO, 10, false)
			"memory_room3_future":
				# Cucchiaino d'argento
				MeshKit.cyl(root, 0.040, 0.030, 0.014, Vector3(-0.08, 0.014, 0.0), brass_m, Vector3.ZERO, 10, false)
				MeshKit.box(root, Vector3(0.18, 0.012, 0.022), Vector3(0.03, 0.014, 0.0), brass_m, Vector3(0.0, 0.0, 0.0), false)
			"memory_room4_past":
				# Spartito dedicato a "Sol"
				MeshKit.box(root, Vector3(0.32, 0.014, 0.22), Vector3.ZERO, paper_m, Vector3(0.0, -0.18, 0.0), false)
				MeshKit.box(root, Vector3(0.055, 0.016, 0.026), Vector3(-0.09, 0.016, -0.07), brass_m, Vector3(0.0, -0.18, 0.0), false)
			"memory_room4_future":
				# Puntina posata sul solco
				MeshKit.box(root, Vector3(0.14, 0.022, 0.06), Vector3.ZERO, brass_m, Vector3(0.0, 0.24, 0.0), false)
				MeshKit.cyl(root, 0.008, 0.022, 0.07, Vector3(-0.05, 0.022, 0.0), paper_m, Vector3(0.0, 0.0, -0.55), 8, false)

		# Pulviscolo stellare lento e discreto (distinto dallo shimmer degli enigmi)
		var star_p := CPUParticles3D.new()
		star_p.amount = 4
		star_p.lifetime = 2.6
		star_p.preprocess = 1.2
		star_p.randomness = 0.45
		star_p.position = Vector3(0.0, 0.14, 0.0)
		star_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		star_p.emission_sphere_radius = 0.16
		star_p.direction = Vector3(0.0, 1.0, 0.0)
		star_p.spread = 22.0
		star_p.gravity = Vector3.ZERO
		star_p.initial_velocity_min = 0.03
		star_p.initial_velocity_max = 0.07
		star_p.scale_amount_min = 0.65
		star_p.scale_amount_max = 1.15
		star_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm := QuadMesh.new()
		sm.size = Vector2(0.026, 0.026)
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = MeshKit.get_radial_shadow_texture()
		smat.albedo_color = Color(0.96, 0.84, 0.56, 0.72) if is_past else Color(0.72, 0.84, 0.98, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		sm.material = smat
		star_p.mesh = sm
		root.add_child(star_p)

		var era_visible := (GameState.active_cat == era)
		root.visible = era_visible and not _capture_native
		_memory_nodes[id] = {"node": root, "pos": pos, "era": era}


func _find_proximity_memory(cat_pos: Vector3) -> Dictionary:
	for id in _memory_nodes.keys():
		var entry: Dictionary = _memory_nodes[id]
		var era := String(entry.get("era", "nyx"))
		if GameState.active_cat != era:
			continue
		var pos: Vector3 = entry["pos"] as Vector3
		var v_tol := 1.15 if String(id) == "memory_room1_future" else 0.95
		if Vector2(cat_pos.x - pos.x, cat_pos.z - pos.z).length() < 1.35 and absf(cat_pos.y - pos.y) < v_tol:
			return {"id": String(id), "pos": pos, "label": "Ricordo"}
	return {}


func _try_collect_memory_with_paw(cat: CatController) -> bool:
	for id in _memory_nodes.keys():
		var entry: Dictionary = _memory_nodes[id]
		var era := String(entry.get("era", "nyx"))
		if GameState.active_cat != era:
			continue
		var pos: Vector3 = entry["pos"] as Vector3
		var v_tol := 1.15 if String(id) == "memory_room1_future" else 0.95
		if Vector2(cat.position.x - pos.x, cat.position.z - pos.z).length() < 1.35 and absf(cat.position.y - pos.y) < v_tol:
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
		var era := String(entry.get("era", "nyx"))
		var visible_in_era := (GameState.active_cat == era)
		var node: Node3D = entry.get("node") as Node3D
		if node != null:
			node.visible = visible_in_era and not _capture_native
		if not visible_in_era:
			continue
		var pos: Vector3 = entry["pos"] as Vector3
		var v_tol := 1.15 if String(id) == "memory_room1_future" else 0.86
		if Vector2(cat.position.x - pos.x, cat.position.z - pos.z).length() < 0.62 and absf(cat.position.y - pos.y) < v_tol:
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
	var prox := PuzzleLogic.find_proximity_interactable(GameState.room_state, cat_id, _cat_sol.position if cat_id == "sol" else _cat_nyx.position, GameState.mouth_item)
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
			if age >= 0.0:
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
		var next_room_id := "room2"
		if cur_room_id == "room2":
			next_room_id = "room3"
		elif cur_room_id == "room3":
			next_room_id = "room4"
		_advance_tween.tween_callback(func() -> void:
			if hud != null and hud.has_method("show_chapter_transition"):
				hud.call("show_chapter_transition", next_room_id, func() -> void:
					GameState.advance_to_next_room()
					NetworkCoop.sync_room_advance()
					_is_transitioning = false
				)
			elif hud != null and hud.has_method("play_fade_transition"):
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


func _begin_room_return() -> void:
	if _is_transitioning or _in_epilogue:
		return
	if GameState.ROOM_ORDER.find(GameState.get_room_id()) <= 0:
		return
	_is_transitioning = true
	AudioEngine.play_door_creak()
	if _current_room != null:
		_spawn_memory_dissolve(_current_room.return_door_pos + Vector3(0.0, 0.85, 0.0), GameState.active_cat == "nyx")
	if _advance_tween != null and _advance_tween.is_valid():
		_advance_tween.kill()
	_advance_tween = create_tween()
	_advance_tween.tween_interval(0.28)
	_advance_tween.tween_callback(func() -> void:
		if hud != null and hud.has_method("play_fade_transition"):
			hud.call("play_fade_transition", func() -> void:
				GameState.retreat_to_previous_room()
				_is_transitioning = false
			)
		else:
			GameState.retreat_to_previous_room()
			_is_transitioning = false
	)


func _trigger_era_transition(is_future: bool) -> void:
	if _capture_native or _verify_playthrough:
		_era_transition_t = 0.0
		_era_fov_t = 0.0
		if _era_overlay_mat != null:
			_era_overlay_mat.set_shader_parameter("alpha", 0.0)
		if _time_ripple_mesh != null:
			_time_ripple_mesh.visible = false
		return
	_era_transition_t = ERA_TRANSITION_DUR
	_era_fov_t = ERA_FOV_BREATH_DUR
	_era_transition_dir = 1.0 if is_future else -1.0
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	_time_ripple_origin = (active_ctrl.position if active_ctrl != null else Vector3.ZERO) + Vector3(0.0, 0.35, 0.0)
	if _time_ripple_mesh != null and _time_ripple_mat != null:
		var warm_gold := Color(0.95, 0.68, 0.30, 1.0)
		var silver_indigo := Color(0.46, 0.64, 0.94, 1.0)
		_time_ripple_mat.set_shader_parameter("color_from", warm_gold if is_future else silver_indigo)
		_time_ripple_mat.set_shader_parameter("color_to", silver_indigo if is_future else warm_gold)
		_time_ripple_mat.set_shader_parameter("origin_world", _time_ripple_origin)
		_time_ripple_mat.set_shader_parameter("progress", 0.0)
		_time_ripple_mat.set_shader_parameter("intensity", 1.0)
		_time_ripple_mesh.position = _time_ripple_origin
		_time_ripple_mesh.scale = Vector3.ONE * 0.2
		_time_ripple_mesh.visible = true
	_spawn_time_ripple_sparks(_time_ripple_origin, is_future)
	AudioEngine.play_era_shift(is_future)
	AudioEngine.trigger_haptic_era_shift()


func _spawn_time_ripple_sparks(origin: Vector3, is_future: bool) -> void:
	_free_vfx_array(_time_ripple_sparks)
	var count: int = 12
	var base_col := Color(0.94, 0.72, 0.36, 0.88) if not is_future else Color(0.56, 0.76, 0.96, 0.88)
	var alt_col := Color(0.56, 0.74, 0.95, 0.82) if not is_future else Color(0.94, 0.76, 0.42, 0.82)
	for i in range(count):
		var ang: float = TAU * float(i) / float(count) + randf_range(-0.14, 0.14)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var mat := StandardMaterial3D.new()
		var c := base_col if (i % 2 == 0) else alt_col
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = Color(c.r, c.g, c.b, 1.0)
		mat.emission_energy_multiplier = 0.85
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var sph := SphereMesh.new()
		sph.radius = randf_range(0.026, 0.044)
		sph.height = sph.radius * 2.0
		sph.radial_segments = 8
		sph.rings = 5
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(origin.x, maxf(0.06, origin.y - 0.25), origin.z) + dir * 0.22
		vfx_root.add_child(mi)
		_time_ripple_sparks.append({
			"mesh": mi,
			"mat": mat,
			"origin": Vector3(origin.x, maxf(0.06, origin.y - 0.25), origin.z),
			"dir": dir,
			"speed": randf_range(2.6, 4.1),
			"lift": randf_range(0.32, 0.78),
			"phase": randf_range(0.0, TAU),
			"age": 0.0,
			"dur": 0.56,
		})


func _update_era_transition(dt: float) -> void:
	if _era_fov_t > 0.0:
		_era_fov_t = maxf(0.0, _era_fov_t - dt)
	# Aggiorna anello di pollini/scintille lungo il pavimento anche se la sfera e appena terminata
	var idx: int = _time_ripple_sparks.size() - 1
	while idx >= 0:
		var sp: Dictionary = _time_ripple_sparks[idx]
		var age: float = float(sp.get("age", 0.0)) + dt
		var dur: float = float(sp.get("dur", 0.56))
		var mi: MeshInstance3D = sp.get("mesh") as MeshInstance3D
		if age >= dur or mi == null or not is_instance_valid(mi):
			if mi != null and is_instance_valid(mi):
				mi.queue_free()
			_time_ripple_sparks.remove_at(idx)
		else:
			sp["age"] = age
			var t: float = clampf(age / dur, 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.4)
			var orig: Vector3 = sp.get("origin", Vector3.ZERO) as Vector3
			var dir: Vector3 = sp.get("dir", Vector3.RIGHT) as Vector3
			var spd: float = float(sp.get("speed", 3.2))
			var lift: float = float(sp.get("lift", 0.5))
			var ph: float = float(sp.get("phase", 0.0))
			mi.position = orig + dir * (0.22 + ease_t * spd) + Vector3(0.0, sin(t * PI) * lift + sin(age * 16.0 + ph) * 0.04, 0.0)
			mi.scale = Vector3.ONE * lerpf(1.25, 0.25, t)
			var smat: StandardMaterial3D = sp.get("mat") as StandardMaterial3D
			if smat != null:
				smat.albedo_color.a = (1.0 - t) * (1.0 - t) * 0.90
		idx -= 1

	if _capture_native or _era_transition_t <= 0.0:
		_era_transition_t = 0.0
		if _era_overlay_mat != null:
			_era_overlay_mat.set_shader_parameter("alpha", 0.0)
		if _time_ripple_mesh != null:
			_time_ripple_mesh.visible = false
		return
	_era_transition_t = maxf(0.0, _era_transition_t - dt)
	var progress := clampf(1.0 - (_era_transition_t / ERA_TRANSITION_DUR), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - progress, 3.0)
	var pulse := sin(progress * PI)
	if _time_ripple_mesh != null and _time_ripple_mat != null:
		var r_cur: float = lerpf(0.2, TIME_RIPPLE_MAX_RADIUS, ease_out)
		_time_ripple_mesh.visible = true
		_time_ripple_mesh.position = _time_ripple_origin
		_time_ripple_mesh.scale = Vector3.ONE * r_cur
		_time_ripple_mat.set_shader_parameter("progress", progress)
		_time_ripple_mat.set_shader_parameter("intensity", 0.95)
	if _era_overlay_mat != null:
		var warm_amber := Color(0.95, 0.67, 0.30, 1.0)
		var lunar_indigo := Color(0.32, 0.52, 0.92, 1.0)
		var tint_from := warm_amber if _era_transition_dir > 0.0 else lunar_indigo
		var tint_to := lunar_indigo if _era_transition_dir > 0.0 else warm_amber
		_era_overlay_mat.set_shader_parameter("tint_from", tint_from)
		_era_overlay_mat.set_shader_parameter("tint_to", tint_to)
		# Velo 2D molto piu discreto ora che la protagonista e l'onda sferica 3D
		_era_overlay_mat.set_shader_parameter("alpha", pulse * 0.19)
		_era_overlay_mat.set_shader_parameter("wave", progress)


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
	mat.albedo_color = Color(0.44, 0.56, 0.72, 0.18)
	mat.albedo_texture = ProcTextures.wet_pawprint()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.085, 0.085)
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
			mat.albedo_color.a = lerpf(0.18, 0.0, age / float(item["dur"]))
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


func _get_room_lighting_arc(room_id: String) -> Dictionary:
	return LightingDirector.room_profile(room_id)


func _apply_era_visuals(blend: float) -> void:
	RenderingServer.global_shader_parameter_set(&"era_decay", clampf(blend, 0.0, 1.0))
	var cur_room_id: String = GameState.get_room_id()
	LightingDirector.apply_room_environment(
		_env,
		_hemi_sky_mat,
		sun_moon_light,
		fill_light,
		cur_room_id,
		blend,
		_is_desktop_forward
	)
	if cur_room_id == "room1" and sun_moon_light != null:
		# Luce diagonale netta dalla finestra NO su pavimento, travi/macerie e baule (1956 sole caldo, 2056 luce lunare fredda)
		var dir_1956 := Vector3(0.58, -0.54, 0.61).normalized()
		var dir_2056 := Vector3(0.56, -0.52, 0.64).normalized()
		sun_moon_light.basis = Basis.looking_at(dir_1956.lerp(dir_2056, blend).normalized(), Vector3.UP)
		sun_moon_light.shadow_blur = lerpf(1.35, 1.55, blend)
	elif cur_room_id == "room2" and sun_moon_light != null:
		# Luce diagonale netta dalla finestra Ovest dello Studio verso scrivania, tappeto e libreria
		var dir_r2_1956 := Vector3(0.72, -0.52, 0.45).normalized()
		var dir_r2_2056 := Vector3(0.70, -0.50, 0.48).normalized()
		sun_moon_light.basis = Basis.looking_at(dir_r2_1956.lerp(dir_r2_2056, blend).normalized(), Vector3.UP)
		sun_moon_light.shadow_blur = lerpf(1.35, 1.55, blend)
	elif cur_room_id == "room3" and sun_moon_light != null:
		# Luce diagonale dalla finestra Nord della Cucina verso isola centrale, pavimento e rampicante
		var dir_r3_1956 := Vector3(-0.22, -0.56, 0.80).normalized()
		var dir_r3_2056 := Vector3(0.24, -0.54, 0.81).normalized()
		sun_moon_light.basis = Basis.looking_at(dir_r3_1956.lerp(dir_r3_2056, blend).normalized(), Vector3.UP)
		sun_moon_light.shadow_blur = lerpf(1.50, 1.65, blend)
	elif cur_room_id == "room4" and sun_moon_light != null:
		# Luce diagonale dalla finestra Ovest della Sala Musica verso pianoforte, tappeto e parquet
		var dir_r4_1956 := Vector3(0.74, -0.52, 0.42).normalized()
		var dir_r4_2056 := Vector3(0.72, -0.50, 0.46).normalized()
		sun_moon_light.basis = Basis.looking_at(dir_r4_1956.lerp(dir_r4_2056, blend).normalized(), Vector3.UP)
		sun_moon_light.shadow_blur = lerpf(1.50, 1.65, blend)
	# Pellicola opaca d'autore: Filmic Lift (~0.025-0.035) + split-toning 1956/2056 senza contrasti digitali grezzi
	_ensure_filmic_lut(blend)
	var is_era_fut: bool = blend >= 0.5
	if is_era_fut != _probe_last_era_fut:
		_probe_last_era_fut = is_era_fut
		if _current_room != null:
			_current_room.call_deferred("refresh_reflection_probe")

	if _cat_sol != null:
		_cat_sol.update_era_shadow(blend)
	if _cat_nyx != null:
		_cat_nyx.update_era_shadow(blend)
	if _cinematic_grade_mat != null:
		_cinematic_grade_mat.set_shader_parameter("timeline", blend)
		_cinematic_grade_mat.set_shader_parameter("grain_strength", lerpf(0.024, 0.028, blend))
		_cinematic_grade_mat.set_shader_parameter("paper_strength", lerpf(0.014, 0.017, blend))
		_cinematic_grade_mat.set_shader_parameter("halation_strength", lerpf(0.010, 0.009, blend))
		_cinematic_grade_mat.set_shader_parameter("grain_enabled", 1.0 if GameState.film_grain_enabled else 0.0)
		_cinematic_grade_mat.set_shader_parameter("vignette_strength", lerpf(0.20, 0.26, blend))


func _update_camera(dt: float, focus_pos: Vector3) -> void:
	# Ottica teleobiettivo morbida (FOV 28°, KEEP_HEIGHT): elimina distorsione grandangolare su 20:9
	# e ingrandisce gatti e mobili (~30% piu presenti) con follow morbido e clampato ai muri.
	if not focus_pos.is_finite():
		focus_pos = Vector3.ZERO
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var viewport_aspect := get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.y)
	var ultrawide := viewport_aspect > 1.85

	_epilogue_cam_blend = lerpf(_epilogue_cam_blend, 1.0 if _in_epilogue else 0.0, clampf(2.2 * dt, 0.0, 1.0))

	# Respiro laterale/orbitale della camera sul titolo vivo (si azzera con moto ridotto)
	var title_breath_x := 0.0 if GameState.reduce_camera_motion else sin(_elapsed * 0.24) * 0.40
	var title_breath_z := 0.0 if GameState.reduce_camera_motion else cos(_elapsed * 0.18) * 0.18
	var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	var ahead_tx := 0.0
	var ahead_tz := 0.0
	if GameState.is_playing and not GameState.reduce_camera_motion and active_ctrl != null and active_ctrl.horizontal_speed > 0.25:
		var vel_xz := Vector2(active_ctrl.velocity.x, active_ctrl.velocity.z)
		var vdir := vel_xz.normalized()
		ahead_tx = vdir.x * 0.60
		ahead_tz = vdir.y * 0.56
	var ahead_k := 1.0 - exp(-4.2 * dt)
	_cam_look_ahead_x = lerpf(_cam_look_ahead_x, ahead_tx, ahead_k)
	_cam_look_ahead_z = lerpf(_cam_look_ahead_z, ahead_tz, ahead_k)

	var high_target: float = clampf((focus_pos.y - 1.05) / 2.2, 0.0, 1.0) if (GameState.is_playing and not GameState.reduce_camera_motion and not _observe_mode and not _in_epilogue) else 0.0
	_high_cam_blend = lerpf(_high_cam_blend, high_target, 1.0 - exp(-3.6 * dt))

	var target_fx := clampf(focus_pos.x * 0.56 + _cam_look_ahead_x, -2.75, 2.75) if GameState.is_playing else title_breath_x
	var target_fz := clampf(focus_pos.z * 0.50 + _cam_look_ahead_z, -1.95, 2.05) if GameState.is_playing else title_breath_z
	var follow_lerp := 1.0 - exp(-4.8 * dt)
	_cam_follow_x = lerpf(_cam_follow_x, target_fx, follow_lerp)
	_cam_follow_z = lerpf(_cam_follow_z, target_fz, follow_lerp)

	var look_at_pt := Vector3(
		-0.18 + _cam_follow_x,
		1.02 + _high_cam_blend * 0.65,
		-0.46 + _cam_follow_z
	)
	var focus_w := 0.0 if (_capture_native or GameState.reduce_camera_motion or _in_epilogue or not GameState.is_playing) else _cam_focus_weight
	if focus_w > 0.001:
		var event_look := Vector3(
			clampf(_cam_focus_pos.x, -4.8, 4.8),
			clampf(_cam_focus_pos.y + 0.35, 0.75, 2.25),
			clampf(_cam_focus_pos.z, -4.2, 3.2)
		)
		look_at_pt = look_at_pt.lerp(event_look, focus_w * 0.23)

	# Inquadratura intima in gameplay (-11% distanza media, follow_smoothing fluido, piattaforme alte sempre leggibili)
	var nap_target := 1.0 if (active_ctrl != null and active_ctrl.nap_comfort_active and not GameState.reduce_camera_motion and not _observe_mode and not _in_epilogue) else 0.0
	_nap_cam_blend = lerpf(_nap_cam_blend, nap_target, 1.0 - exp(-3.0 * dt))
	var play_offset := (Vector3(
		2.28,
		3.04 + (0.10 if ultrawide else 0.0),
		7.16 + (0.20 if ultrawide else 0.0)
	) + Vector3(0.18, 0.42, 0.95) * _high_cam_blend) * lerpf(1.0, 0.94, _nap_cam_blend)
	var title_offset := Vector3(
		3.28,
		4.56 + (0.12 if ultrawide else 0.0),
		10.48 + (0.24 if ultrawide else 0.0)
	)
	var cam_offset := title_offset.lerp(play_offset, clampf(_title_cam_blend, 0.0, 1.0)) if not _in_epilogue else play_offset
	if not GameState.is_playing and not _in_epilogue:
		cam_offset = title_offset
	if _epilogue_cam_blend > 0.001:
		var epi_look := Vector3(-1.60, 0.72, 1.05)
		var epi_offset := Vector3(2.04, 2.86 + (0.09 if ultrawide else 0.0), 6.58 + (0.16 if ultrawide else 0.0))
		look_at_pt = look_at_pt.lerp(epi_look, _epilogue_cam_blend)
		cam_offset = cam_offset.lerp(epi_offset, _epilogue_cam_blend)

	var d_cam_active: bool = false
	var d_cam_blend: float = 0.0
	var d_cam_zoom: float = 1.0
	var d_cam_offset_scale := Vector3.ONE
	var d_cam_speed: float = 3.2
	var d_cam_snap: bool = false
	if _dailies_mode and _dailies_director != null and not _observe_mode and not _in_epilogue and _dailies_director.has_method("get_camera_override"):
		var cam_ov: Dictionary = _dailies_director.call("get_camera_override") as Dictionary
		if bool(cam_ov.get("active", false)):
			d_cam_active = true
			var d_target: Vector3 = cam_ov.get("look_target", look_at_pt) as Vector3
			d_cam_blend = clampf(float(cam_ov.get("look_blend", 0.0)), 0.0, 1.0)
			d_cam_zoom = clampf(float(cam_ov.get("zoom_scale", 1.0)), 0.64, 1.35)
			var raw_off_scale: Vector3 = cam_ov.get("offset_scale", Vector3.ONE) as Vector3
			d_cam_offset_scale = Vector3(
				clampf(raw_off_scale.x, 0.65, 1.35),
				clampf(raw_off_scale.y, 0.65, 1.30),
				clampf(raw_off_scale.z, 0.65, 1.35)
			)
			d_cam_speed = clampf(float(cam_ov.get("pan_speed", 2.4)), 0.5, 10.0)
			d_cam_snap = bool(cam_ov.get("snap", false))
			look_at_pt = look_at_pt.lerp(d_target, d_cam_blend)

	var effective_offset: Vector3 = Vector3(
		cam_offset.x * d_cam_offset_scale.x,
		cam_offset.y * d_cam_offset_scale.y,
		cam_offset.z * d_cam_offset_scale.z
	) * (d_cam_zoom if d_cam_active else 1.0)
	var target_cam := look_at_pt + effective_offset
	if _observe_mode:
		look_at_pt = Vector3(
			clampf(-0.18 + _observe_pan.x, -3.4, 3.2),
			1.10,
			clampf(-0.48 + _observe_pan.y, -2.9, 2.4)
		)
		var obs_offset := play_offset * clampf(_observe_zoom, 0.72, 1.32)
		target_cam = look_at_pt + obs_offset
	elif not GameState.is_playing and not _in_epilogue:
		target_cam += Vector3(0.20, 0.35, 0.65)
	if not target_cam.is_finite():
		target_cam = Vector3(2.10, 4.06, 6.70)
	if not look_at_pt.is_finite():
		look_at_pt = Vector3(-0.18, 1.02, -0.46)
	if d_cam_snap or not camera.position.is_finite():
		camera.position = target_cam
	else:
		var follow_speed: float = d_cam_speed if d_cam_active else 4.2
		camera.position = camera.position.lerp(target_cam, 1.0 - exp(-follow_speed * dt))
	if not camera.position.is_finite():
		camera.position = target_cam

	var target_fov := BASE_CAMERA_FOV - focus_w * (BASE_CAMERA_FOV * 0.052)
	if _era_fov_t > 0.0 and not _capture_native:
		var fov_prog := clampf(1.0 - (_era_fov_t / ERA_FOV_BREATH_DUR), 0.0, 1.0)
		var fov_pulse := sin(fov_prog * PI)
		var motion_scale := 0.0 if GameState.reduce_camera_motion else 1.0
		camera.fov = target_fov + fov_pulse * 1.6 * motion_scale
	else:
		camera.fov = lerpf(camera.fov, target_fov, clampf(9.0 * dt, 0.0, 1.0))
	if not is_finite(camera.fov):
		camera.fov = BASE_CAMERA_FOV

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

	# Micro-respiro organico impercettibile in gameplay + abbassamento elastico atterraggio alto (1.5-2.2cm, 0.18s)
	var breath_off := Vector3.ZERO
	if GameState.is_playing and not GameState.reduce_camera_motion and not _capture_native and not _capture_workbench and not _observe_mode:
		breath_off = Vector3(
			sin(_elapsed * 0.42) * 0.015,
			cos(_elapsed * 0.31) * 0.012,
			0.0
		)
	var land_dip_y: float = 0.0
	if _cam_land_dip_t > 0.0:
		_cam_land_dip_t = maxf(0.0, _cam_land_dip_t - dt)
		var dip_prog: float = clampf(1.0 - (_cam_land_dip_t / 0.18), 0.0, 1.0)
		land_dip_y = -_cam_land_dip_amp * sin(dip_prog * PI) * (1.0 - dip_prog * 0.45)
		if _cam_land_dip_t <= 0.0:
			_cam_land_dip_amp = 0.0

	_update_foreground_framing(focus_pos)
	var final_look := look_at_pt + shake_off + breath_off + Vector3(0.0, land_dip_y, 0.0)
	if not final_look.is_finite():
		final_look = Vector3(-0.18, 1.02, -0.46)
	if camera.position.distance_squared_to(final_look) > 0.0001:
		camera.look_at(final_look, Vector3.UP)
	if _cam_attrs != null and _is_desktop_forward:
		var dof_active := not _capture_workbench
		_cam_attrs.dof_blur_far_enabled = dof_active
		_cam_attrs.dof_blur_near_enabled = dof_active
		if dof_active:
			var subject_pt := look_at_pt if (_observe_mode or not GameState.is_playing or (d_cam_active and d_cam_blend > 0.30)) else (focus_pos + Vector3(0.0, 0.35, 0.0))
			var focus_dist := camera.position.distance_to(subject_pt)
			# Lente diorama macro: sfocatura delicata in campo medio, leggermente piu intima nei dolly-in ravvicinati
			var closeup_k: float = clampf((0.96 - d_cam_zoom) / 0.28, 0.0, 1.0) if d_cam_active else 0.0
			_cam_attrs.dof_blur_far_distance = focus_dist + lerpf(4.2, 2.8, closeup_k)
			_cam_attrs.dof_blur_far_transition = lerpf(5.8, 4.4, closeup_k)
			_cam_attrs.dof_blur_near_distance = maxf(2.4, focus_dist - lerpf(3.9, 2.6, closeup_k))
			_cam_attrs.dof_blur_near_transition = lerpf(3.2, 2.4, closeup_k)
			_cam_attrs.dof_blur_amount = lerpf(0.044, 0.062, closeup_k)


func _on_observe_mode_changed(active: bool) -> void:
	_observe_mode = active
	_observe_drag_active = false
	if _touch_controls != null:
		_touch_controls.observe_mode_active = active
	if active:
		_observe_pan = Vector2(_cam_follow_x, _cam_follow_z)
		_observe_zoom = 1.06


func _unhandled_input(event: InputEvent) -> void:
	if _capture_native or _dailies_mode:
		return
	if _observe_mode:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_observe_zoom = clampf(_observe_zoom - 0.07, 0.72, 1.32)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_observe_zoom = clampf(_observe_zoom + 0.07, 0.72, 1.32)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				_observe_drag_active = mb.pressed
				_observe_last_drag = mb.position
		elif event is InputEventMouseMotion and _observe_drag_active:
			var mm := event as InputEventMouseMotion
			var d := mm.position - _observe_last_drag
			_observe_last_drag = mm.position
			_observe_pan.x = clampf(_observe_pan.x - d.x * 0.0085, -3.1, 3.1)
			_observe_pan.y = clampf(_observe_pan.y - d.y * 0.0085, -2.5, 2.5)
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			_observe_pan.x = clampf(_observe_pan.x - sd.relative.x * 0.0085, -3.1, 3.1)
			_observe_pan.y = clampf(_observe_pan.y - sd.relative.y * 0.0085, -2.5, 2.5)
		return
	# Quick tap touch diretto sul gatto attivo per il miao espressivo su mobile/tablet
	if GameState.is_playing and not GameState.is_paused and not _is_transitioning and not _in_epilogue:
		var tap_pos := Vector2.INF
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			tap_pos = (event as InputEventScreenTouch).position
		if tap_pos.is_finite() and camera != null:
			var active_ctrl: CatController = _cat_sol if GameState.active_cat == "sol" else _cat_nyx
			var partner_ctrl: CatController = _cat_nyx if GameState.active_cat == "sol" else _cat_sol
			if active_ctrl != null:
				var cat_head := active_ctrl.position + Vector3(0.0, 0.28, 0.0)
				if not camera.is_position_behind(cat_head):
					var scr := camera.unproject_position(cat_head)
					if scr.distance_to(tap_pos) <= 58.0:
						_trigger_expressive_cat_call(active_ctrl, partner_ctrl)


func _execute_resolved_interaction(resolved: Dictionary, active_ctrl: CatController) -> void:
	if resolved.is_empty() or active_ctrl == null:
		return
	var kind: String = String(resolved.get("kind", ""))
	var handled_action: bool = false
	match kind:
		"puzzle":
			var pid_now: String = String(resolved.get("id", ""))
			var p_world: Vector3 = resolved.get("world", active_ctrl.position) as Vector3
			var p_mode: String = String(resolved.get("mode", "paw"))
			if pid_now == "r1_yarn_push":
				if _current_room is Room1Parlor:
					var yarn_dir := Vector2(p_world.x - active_ctrl.position.x, p_world.z - active_ctrl.position.z)
					if yarn_dir.length_squared() < 0.02:
						yarn_dir = Vector2(sin(active_ctrl.rotation.y), cos(active_ctrl.rotation.y))
					active_ctrl.trigger_paw_swipe(p_world, true)
					(_current_room as Room1Parlor).push_yarn_ball(yarn_dir)
					handled_action = true
			elif pid_now == "r1_vent_travel":
				AudioEngine.play_metal_clank()
				GameState.travel_via_air_vent("room2", Vector3(0.0, 2.04, -4.55))
				handled_action = true
			elif pid_now == "r2_vent_travel":
				AudioEngine.play_metal_clank()
				GameState.travel_via_air_vent("room1", Vector3(-5.78, 2.04, -1.42))
				handled_action = true
			elif pid_now == "r3_hatch_travel":
				AudioEngine.play_metal_clank()
				GameState.travel_via_air_vent("room2", Vector3(4.82, 2.42, -4.22))
				handled_action = true
			elif pid_now == "r2_hatch_travel":
				AudioEngine.play_metal_clank()
				GameState.travel_via_air_vent("room3", Vector3(-5.68, 1.88, -0.85))
				handled_action = true
			else:
				if p_mode == "scratch":
					active_ctrl.rotation.y = atan2(p_world.x - active_ctrl.position.x, p_world.z - active_ctrl.position.z)
					active_ctrl.trigger_playful_scratch(0.48)
				else:
					active_ctrl.trigger_paw_swipe(p_world, true)
				NetworkCoop.request_interaction(GameState.active_cat, pid_now)
				handled_action = true
		"dropped_item":
			var drop_idx: int = int(resolved.get("drop_index", -1))
			var d_world: Vector3 = resolved.get("world", active_ctrl.position) as Vector3
			var picked: String = GameState.pickup_dropped_item(drop_idx)
			if not picked.is_empty():
				active_ctrl.trigger_paw_swipe(d_world, true)
				AudioEngine.play_key_chime()
				_update_cat_spectral_and_keys()
				_rebuild_dropped_item_nodes()
				handled_action = true
		"memory":
			if _try_collect_memory_with_paw(active_ctrl):
				handled_action = true
		"scratch":
			var sc_node: Scratchable = resolved.get("node", null) as Scratchable
			if sc_node != null and is_instance_valid(sc_node):
				active_ctrl.rotation.y = atan2(sc_node.global_position.x - active_ctrl.position.x, sc_node.global_position.z - active_ctrl.position.z)
				active_ctrl.trigger_playful_scratch(0.50)
				sc_node.trigger_scratch(GameState.active_cat, GameState.timeline_blend >= 0.5)
				handled_action = true
		"push":
			var push_node: PushableProp = resolved.get("node", null) as PushableProp
			if push_node != null and is_instance_valid(push_node):
				var facing_2d := Vector2(sin(active_ctrl.rotation.y), cos(active_ctrl.rotation.y))
				var next_idx: int = push_node.choose_next_index(facing_2d)
				if push_node.push_to_index(next_idx):
					active_ctrl.trigger_paw_swipe(push_node.global_position + Vector3(0.0, 0.25, 0.0), true)
					handled_action = true
		"purr":
			var spot: Dictionary = resolved.get("spot", {}) as Dictionary
			_start_active_cat_nap(active_ctrl, spot)
			handled_action = true
	if handled_action and not _capture_native and not _dailies_mode:
		GameState.mark_onboarding_done("paw")


func _execute_paw_fallback(active_ctrl: CatController, _partner_ctrl: CatController, paw_power: float, paw_from_pounce: bool) -> void:
	if _current_room == null or active_ctrl == null:
		return
	var handled_action: bool = false
	var paw_res := _current_room.try_paw_interaction(active_ctrl.position, active_ctrl.rotation.y, GameState.timeline_blend, paw_power)
	if bool(paw_res.get("handled", false)):
		handled_action = true
		if not _capture_native and not _verify_playthrough:
			AudioEngine.trigger_haptic_paw()
		var pkind := String(paw_res.get("kind", ""))
		var ppos: Vector3 = paw_res.get("pos", active_ctrl.position) as Vector3
		match pkind:
			"bat_prop", "mushrooms", "clock_case", "prop_swipe", "prop_toggle", "prop_sway", "prop_splash":
				active_ctrl.trigger_paw_swipe(ppos, true)
				if pkind == "clock_case" and _current_room is Room2Study:
					(_current_room as Room2Study).notify_clock_case_hit(GameState.timeline_blend >= 0.5)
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
				if pkind == "prop_soft" and _current_room is Room3Kitchen and Vector2(ppos.x - 4.42, ppos.z + 3.95).length() < 1.15:
					active_ctrl.apply_paw_stain("flour", Color(0.92, 0.89, 0.82, 0.76), 8)
			"stretch":
				active_ctrl.trigger_cozy_stretch(0.80)
	elif not paw_from_pounce:
		var ctx_hint := PuzzleLogic.find_context_prompt(GameState.room_state, GameState.active_cat, active_ctrl.position, GameState.mouth_item)
		if not ctx_hint.is_empty() and not bool(ctx_hint.get("can_act", false)):
			var cworld: Vector3 = ctx_hint["world"] as Vector3
			active_ctrl.trigger_paw_swipe(cworld, true)
			_current_room.rattle_puzzle_object(String(ctx_hint.get("id", "")), cworld)
			AudioEngine.play_blocked_knock()
			if not _capture_native:
				AudioEngine.trigger_haptic(10)
			handled_action = true
		else:
			var swipe_pt := active_ctrl.position + Vector3(sin(active_ctrl.rotation.y) * 0.42, 0.18, cos(active_ctrl.rotation.y) * 0.42)
			active_ctrl.trigger_paw_swipe(swipe_pt, false)
	if handled_action and not _capture_native and not _dailies_mode:
		GameState.mark_onboarding_done("paw")


func _clear_dropped_item_nodes() -> void:
	for n in _dropped_item_nodes:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_dropped_item_nodes.clear()
	_dropped_items_signature = ""


func _rebuild_dropped_item_nodes() -> void:
	_clear_dropped_item_nodes()
	if rooms_root == null:
		return
	var items: Array = GameState.get_room_dropped_items()
	_dropped_items_signature = JSON.stringify(items)
	if items.is_empty():
		return
	var brass_m: StandardMaterial3D = MeshKit.mat(Color(0.84, 0.66, 0.28), 0.34, 0.80, null, Color(0.80, 0.62, 0.24), 0.20)
	var valve_m: StandardMaterial3D = MeshKit.mat(Color(0.68, 0.18, 0.16), 0.56, 0.22, null, Color(0.56, 0.16, 0.14), 0.16)
	var vinyl_m: StandardMaterial3D = MeshKit.mat(Color(0.11, 0.11, 0.13), 0.42, 0.15)
	var label_m: StandardMaterial3D = MeshKit.mat(Color(0.76, 0.30, 0.20), 0.64)
	for entry in items:
		if not (entry is Dictionary):
			continue
		var d: Dictionary = entry as Dictionary
		var item_id: String = String(d.get("item", ""))
		var pos := Vector3(float(d.get("x", 0.0)), float(d.get("y", 0.0)), float(d.get("z", 0.0)))
		var holder := Node3D.new()
		holder.name = "Dropped_%s" % item_id
		holder.position = pos + Vector3(0.0, 0.06, 0.0)
		holder.set_meta(&"base_y", pos.y + 0.06)
		rooms_root.add_child(holder)
		if item_id == "radiator_valve":
			MeshKit.cyl(holder, 0.088, 0.088, 0.022, Vector3.ZERO, valve_m, Vector3.ZERO, 12, false)
			MeshKit.cyl(holder, 0.026, 0.026, 0.032, Vector3.ZERO, brass_m, Vector3.ZERO, 10, false)
		elif item_id == "parlor_vinyl":
			MeshKit.cyl(holder, 0.135, 0.135, 0.014, Vector3.ZERO, vinyl_m, Vector3.ZERO, 16, false)
			MeshKit.cyl(holder, 0.044, 0.044, 0.016, Vector3.ZERO, label_m, Vector3.ZERO, 12, false)
		else:
			MeshKit.box(holder, Vector3(0.16, 0.024, 0.034), Vector3(0.02, 0.0, 0.0), brass_m, Vector3.ZERO, false)
			MeshKit.cyl(holder, 0.046, 0.046, 0.022, Vector3(-0.07, 0.0, 0.0), brass_m, Vector3.ZERO, 10, false)
			MeshKit.box(holder, Vector3(0.028, 0.022, 0.046), Vector3(0.08, 0.0, 0.022), brass_m, Vector3.ZERO, false)
		_dropped_item_nodes.append(holder)


func _sync_dropped_item_nodes(elapsed_t: float) -> void:
	var sig: String = JSON.stringify(GameState.get_room_dropped_items())
	if sig != _dropped_items_signature:
		_rebuild_dropped_item_nodes()
	for i in range(_dropped_item_nodes.size()):
		var n: Node3D = _dropped_item_nodes[i]
		if n != null and is_instance_valid(n):
			var by: float = float(n.get_meta(&"base_y", n.position.y))
			n.position.y = by + sin(elapsed_t * 2.8 + float(i) * 1.1) * 0.012
			n.rotation.y = elapsed_t * 0.75 + float(i) * 0.6


func _trigger_expressive_cat_call(active_ctrl: CatController, partner_ctrl: CatController) -> void:
	if active_ctrl == null or _cat_call_cd > 0.0 or _capture_native:
		return
	_cat_call_cd = 1.1
	var is_sol := (GameState.active_cat == "sol")
	var muffled := not GameState.mouth_item.is_empty()
	_mirror_meow_pulse = 0.55
	active_ctrl.trigger_expressive_meow(false)
	AudioEngine.play_cat_call(is_sol, false, muffled)
	_spawn_meow_ripple(active_ctrl.position, is_sol, 1.65, 0.34)
	_spawn_resonance_wave(active_ctrl.position, not is_sol)
	if is_sol and _current_room != null and _current_room.era_props != null:
		_current_room.era_props.trigger_human_reaction()
	if partner_ctrl != null and active_ctrl.position.distance_to(partner_ctrl.position) <= 4.5:
		_echo_reply_timer = 0.45
		_echo_reply_is_sol = not is_sol
		_echo_reply_pos = active_ctrl.position
		if not _verify_playthrough and not _dailies_mode and active_ctrl.position.distance_to(partner_ctrl.position) <= 0.95 and _sintonia_cooldown <= 0.0 and not _sintonia_active:
			_start_sintonia(active_ctrl, partner_ctrl)
	if not _capture_native and not _dailies_mode:
		GameState.mark_onboarding_done("meow")
	GameState.meow_emitted.emit(GameState.active_cat, active_ctrl.position)
	NetworkCoop.send_meow(GameState.active_cat, active_ctrl.position)


func trigger_resonance_for_verify() -> int:
	_cat_call_cd = 0.0
	var active_ctrl := _cat_sol if GameState.active_cat == "sol" else _cat_nyx
	var partner_ctrl := _cat_nyx if GameState.active_cat == "sol" else _cat_sol
	_trigger_expressive_cat_call(active_ctrl, partner_ctrl)
	return _last_resonance_count


func _spawn_resonance_wave(origin: Vector3, is_future: bool) -> void:
	if vfx_root == null:
		return
	var wave_col: Color = Color(0.38, 0.78, 0.96, 0.62) if is_future else Color(0.96, 0.76, 0.40, 0.62)

	# 1. Onda circolare che scorre sul pavimento
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.92
	ring_mesh.outer_radius = 1.00
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = wave_col
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring_mesh
	ring_mi.material_override = ring_mat
	ring_mi.position = Vector3(origin.x, maxf(0.05, origin.y + 0.06), origin.z)
	ring_mi.scale = Vector3(0.35, 0.25, 0.35)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_mi.set_meta(&"no_outline", true)
	vfx_root.add_child(ring_mi)
	_resonance_waves.append({
		"mesh": ring_mi,
		"mat": ring_mat,
		"age": 0.0,
		"dur": 2.0,
		"max_r": 9.5,
		"base_alpha": 0.62,
		"is_wall": false,
	})

	# 2. Velo cilindrico tenue che spazza pareti e spigoli mobili
	var wall_mesh := CylinderMesh.new()
	wall_mesh.top_radius = 1.0
	wall_mesh.bottom_radius = 1.0
	wall_mesh.height = 1.45
	wall_mesh.radial_segments = 32
	wall_mesh.cap_top = false
	wall_mesh.cap_bottom = false
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(wave_col.r, wave_col.g, wave_col.b, 0.16)
	wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wall_mi := MeshInstance3D.new()
	wall_mi.mesh = wall_mesh
	wall_mi.material_override = wall_mat
	wall_mi.position = Vector3(origin.x, maxf(0.75, origin.y + 0.72), origin.z)
	wall_mi.scale = Vector3(0.35, 1.0, 0.35)
	wall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_mi.set_meta(&"no_outline", true)
	vfx_root.add_child(wall_mi)
	_resonance_waves.append({
		"mesh": wall_mi,
		"mat": wall_mat,
		"age": 0.0,
		"dur": 1.9,
		"max_r": 9.2,
		"base_alpha": 0.16,
		"is_wall": true,
	})

	# 3. Aloni diegetici sui punti attivi di collegamento tra epoche (zero testo)
	_last_resonance_count = 0
	if _current_room == null:
		return
	var pts: Array[Dictionary] = _current_room.get_resonance_points(GameState.room_state, is_future)
	_last_resonance_count = pts.size()
	for p in pts:
		var pt_pos: Vector3 = p.get("pos", Vector3.ZERO) as Vector3
		var pt_col: Color = p.get("color", wave_col) as Color
		var dist_xz: float = Vector2(pt_pos.x - origin.x, pt_pos.z - origin.z).length()
		var delay: float = clampf(dist_xz / 4.8, 0.04, 1.15)
		var halo_root := Node3D.new()
		halo_root.position = pt_pos
		halo_root.visible = false
		vfx_root.add_child(halo_root)

		var h_mat := StandardMaterial3D.new()
		h_mat.albedo_color = Color(pt_col.r, pt_col.g, pt_col.b, 0.0)
		h_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		h_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		h_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		h_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		h_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		h_mat.no_depth_test = true

		var h_ring := TorusMesh.new()
		h_ring.inner_radius = 0.24
		h_ring.outer_radius = 0.30
		h_ring.rings = 24
		h_ring.ring_segments = 8
		var h_ring_mi := MeshInstance3D.new()
		h_ring_mi.mesh = h_ring
		h_ring_mi.material_override = h_mat
		h_ring_mi.rotation = Vector3(0.45, 0.0, 0.0)
		h_ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h_ring_mi.set_meta(&"no_outline", true)
		halo_root.add_child(h_ring_mi)

		var h_orb := SphereMesh.new()
		h_orb.radius = 0.11
		h_orb.height = 0.22
		h_orb.radial_segments = 12
		h_orb.rings = 6
		var h_orb_mi := MeshInstance3D.new()
		h_orb_mi.mesh = h_orb
		h_orb_mi.material_override = h_mat
		h_orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h_orb_mi.set_meta(&"no_outline", true)
		halo_root.add_child(h_orb_mi)

		_resonance_halos.append({
			"mesh": halo_root,
			"ring": h_ring_mi,
			"mat": h_mat,
			"color": pt_col,
			"age": -delay,
			"dur": 2.2,
		})


func _update_resonance_vfx(dt: float) -> void:
	var i: int = _resonance_waves.size() - 1
	while i >= 0:
		var w: Dictionary = _resonance_waves[i]
		var age: float = float(w["age"]) + dt
		var dur: float = float(w["dur"])
		if age >= dur:
			var m_node: Node = w.get("mesh") as Node
			if m_node != null and is_instance_valid(m_node):
				m_node.queue_free()
			_resonance_waves.remove_at(i)
		else:
			w["age"] = age
			var t: float = clampf(age / dur, 0.0, 1.0)
			var ease_t: float = 1.0 - pow(1.0 - t, 2.2)
			var r: float = lerpf(0.35, float(w["max_r"]), ease_t)
			var mi: MeshInstance3D = w["mesh"] as MeshInstance3D
			if mi != null and is_instance_valid(mi):
				if bool(w["is_wall"]):
					mi.scale = Vector3(r, 1.0 + t * 0.35, r)
				else:
					mi.scale = Vector3(r, 0.25, r)
			var mat: StandardMaterial3D = w["mat"] as StandardMaterial3D
			if mat != null:
				var fade: float = sin(minf(t * 4.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.4)
				mat.albedo_color.a = float(w["base_alpha"]) * fade
		i -= 1

	var j: int = _resonance_halos.size() - 1
	while j >= 0:
		var h: Dictionary = _resonance_halos[j]
		var age: float = float(h["age"]) + dt
		var dur: float = float(h["dur"])
		h["age"] = age
		var root_node: Node3D = h.get("mesh") as Node3D
		if age >= dur:
			if root_node != null and is_instance_valid(root_node):
				root_node.queue_free()
			_resonance_halos.remove_at(j)
		elif age >= 0.0:
			var t: float = clampf(age / dur, 0.0, 1.0)
			if root_node != null and is_instance_valid(root_node):
				root_node.visible = true
				var pulse: float = 0.88 + 0.22 * sin(age * 5.2)
				root_node.scale = Vector3.ONE * pulse
				var ring_mi: MeshInstance3D = h.get("ring") as MeshInstance3D
				if ring_mi != null and is_instance_valid(ring_mi):
					ring_mi.rotation.y += dt * 1.4
			var mat: StandardMaterial3D = h["mat"] as StandardMaterial3D
			if mat != null:
				var col: Color = h["color"] as Color
				var env: float = sin(minf(t * 5.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.35)
				mat.albedo_color = Color(col.r, col.g, col.b, 0.62 * env)
		j -= 1


func _find_comfort_spot(cat_pos: Vector3, cat_id: String) -> Dictionary:
	if _current_room == null:
		return {}
	var is_future := (cat_id == "nyx")
	for spot in _current_room.get_comfort_spots():
		var era: String = String(spot.get("era", "both"))
		if era == "past" and is_future:
			continue
		if era == "future" and not is_future:
			continue
		var sp: Vector3 = spot.get("pos", Vector3.ZERO) as Vector3
		var rad: float = float(spot.get("radius", 0.95))
		var dxz: float = Vector2(cat_pos.x - sp.x, cat_pos.z - sp.z).length()
		if dxz <= rad and absf(cat_pos.y - sp.y) < 0.36:
			return spot
	return {}


func _start_active_cat_nap(cat: CatController, spot: Dictionary) -> void:
	if cat == null or cat.is_napping:
		return
	var on_comfort := not spot.is_empty()
	var sp: Vector3 = spot.get("pos", cat.position) as Vector3 if on_comfort else cat.position
	cat.start_nap(sp, on_comfort, on_comfort)
	_comfort_idle_timer = 0.0
	_cat_call_hold_timer = 0.0
	_nap_purring = on_comfort


func _wake_active_cat_from_nap(cat: CatController) -> void:
	if cat == null or not cat.is_napping:
		return
	cat.wake_from_nap(false)
	_comfort_idle_timer = 0.0
	_cat_call_hold_timer = 0.0
	if _nap_purring or _purring_active:
		_nap_purring = false
		_purring_active = false
		AudioEngine.set_purring(false)
		AudioEngine.set_music_volume(GameState.music_volume)


func _is_near_any_interactive_prop(cat_pos: Vector3) -> bool:
	if _current_room == null:
		return false
	var is_future := (GameState.timeline_blend >= 0.5)
	for ip in _current_room.interactive_props:
		if ip != null and is_instance_valid(ip) and ip.can_interact_with_paw(cat_pos, is_future):
			return true
	return false


func _spawn_meow_ripple(world_pos: Vector3, is_sol: bool, max_scale: float = 5.2, base_alpha: float = 0.78) -> void:
	var col := Color(1.0, 0.76, 0.34, base_alpha) if is_sol else Color(0.48, 0.74, 1.0, base_alpha)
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
	_ripples.append({"mesh": mi, "mat": rmat, "age": 0.0, "dur": 0.85 if max_scale < 2.5 else 1.05, "max_scale": max_scale, "col_start": col, "col_end": col})


func _spawn_time_echo_ripple(world_pos: Vector3, from_past: bool) -> void:
	var sh := _meow_ripple_shader
	if sh == null:
		sh = load("res://shaders/meow_ripple.gdshader") as Shader
		_meow_ripple_shader = sh
	if sh == null:
		return
	var col_a := Color(1.0, 0.82, 0.44, 0.36) if from_past else Color(0.58, 0.82, 1.0, 0.36)
	var col_b := Color(0.52, 0.76, 1.0, 0.30) if from_past else Color(1.0, 0.80, 0.42, 0.30)
	var rmat := ShaderMaterial.new()
	rmat.shader = sh
	rmat.set_shader_parameter("ring_color", col_a)
	rmat.set_shader_parameter("softness", 0.36)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = rmat
	mi.position = Vector3(world_pos.x, maxf(0.04, world_pos.y + 0.05), world_pos.z)
	mi.rotation.x = -PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vfx_root.add_child(mi)
	_ripples.append({"mesh": mi, "mat": rmat, "age": 0.0, "dur": 0.75, "max_scale": 2.2, "col_start": col_a, "col_end": col_b})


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
		if _echo_guide_look_timer > 0.0:
			partner_ctrl.set_echo_look_target(true, _echo_guide_target)
		else:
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


# ==============================================================================
# SINTONIA TRA I SECOLI (MOMENTO POETICO LIBERO A CONTATTO COL GATTO-ECO)
# ==============================================================================
func _update_sintonia_tra_i_secoli(dt: float, active_ctrl: CatController, partner_ctrl: CatController) -> void:
	if _sintonia_cooldown > 0.0:
		_sintonia_cooldown = maxf(0.0, _sintonia_cooldown - dt)
	if (
		active_ctrl == null
		or partner_ctrl == null
		or not GameState.is_playing
		or GameState.is_paused
		or _capture_native
		or _dailies_mode
		or _verify_playthrough
		or _in_epilogue
		or _observe_mode
	):
		if _sintonia_active:
			_stop_sintonia(true)
		_sintonia_idle_timer = 0.0
		return

	var dist: float = active_ctrl.position.distance_to(partner_ctrl.position)
	if _sintonia_active:
		if dist > 0.90 or active_ctrl.horizontal_speed > 0.45:
			_stop_sintonia(true)
			return
		_sintonia_timer -= dt
		var mid_pos: Vector3 = (active_ctrl.position + partner_ctrl.position) * 0.5
		if _sintonia_particles != null and is_instance_valid(_sintonia_particles):
			_sintonia_particles.position = Vector3(mid_pos.x, maxf(0.04, mid_pos.y + 0.05), mid_pos.z)
		active_ctrl.set_sintonia_pose(true, partner_ctrl.position)
		partner_ctrl.set_sintonia_pose(true, active_ctrl.position)
		if _sintonia_timer <= 0.0:
			_stop_sintonia(false)
		return

	# Attivazione spontanea: fermo o acciambellato a <= 0.65m dall'Eco-Gatto
	var calm_close: bool = (dist <= 0.65 and active_ctrl.grounded and (active_ctrl.is_napping or active_ctrl.horizontal_speed < 0.12))
	if calm_close and _sintonia_cooldown <= 0.0:
		_sintonia_idle_timer += dt
		if _sintonia_idle_timer >= 0.65:
			_sintonia_idle_timer = 0.0
			_start_sintonia(active_ctrl, partner_ctrl)
	else:
		_sintonia_idle_timer = 0.0


func _start_sintonia(active_ctrl: CatController, partner_ctrl: CatController) -> void:
	if active_ctrl == null or partner_ctrl == null:
		return
	_sintonia_active = true
	_sintonia_timer = 2.5
	_sintonia_cooldown = 12.0
	_sintonia_idle_timer = 0.0
	active_ctrl.set_sintonia_pose(true, partner_ctrl.position)
	partner_ctrl.set_sintonia_pose(true, active_ctrl.position)
	AudioEngine.trigger_sintonia_duet(2.5)
	AudioEngine.play_bond_resonance()
	AudioEngine.trigger_haptic(16, 0.14, 0.0)
	var mid_pos: Vector3 = (active_ctrl.position + partner_ctrl.position) * 0.5
	_spawn_sintonia_particles(Vector3(mid_pos.x, maxf(0.04, mid_pos.y + 0.05), mid_pos.z))


func _stop_sintonia(cancel_audio: bool) -> void:
	var was_active: bool = _sintonia_active
	_sintonia_active = false
	_sintonia_timer = 0.0
	_sintonia_idle_timer = 0.0
	if _cat_sol != null:
		_cat_sol.set_sintonia_pose(false, Vector3.ZERO)
	if _cat_nyx != null:
		_cat_nyx.set_sintonia_pose(false, Vector3.ZERO)
	if _sintonia_particles != null and is_instance_valid(_sintonia_particles):
		_sintonia_particles.emitting = false
		var old_p: CPUParticles3D = _sintonia_particles
		_sintonia_particles = null
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if is_instance_valid(old_p):
				old_p.queue_free()
		)
	if was_active and cancel_audio:
		AudioEngine.cancel_sintonia_duet()


func _get_sintonia_glow_texture() -> ImageTexture:
	if _sintonia_glow_tex != null:
		return _sintonia_glow_tex
	var sz: int = 32
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.1)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_sintonia_glow_tex = ImageTexture.create_from_image(img)
	return _sintonia_glow_tex


func _spawn_sintonia_particles(world_pos: Vector3) -> void:
	if _sintonia_particles != null and is_instance_valid(_sintonia_particles):
		_sintonia_particles.queue_free()
		_sintonia_particles = null
	var p := CPUParticles3D.new()
	p.position = world_pos
	p.amount = 12
	p.lifetime = 1.45
	p.preprocess = 0.15
	p.one_shot = false
	p.emitting = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.24
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 28.0
	p.gravity = Vector3(0.0, 0.12, 0.0)
	p.initial_velocity_min = 0.14
	p.initial_velocity_max = 0.30
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(0.96, 0.78, 0.44, 0.0))
	grad.add_point(0.28, Color(0.96, 0.78, 0.44, 0.56))
	grad.add_point(0.68, Color(0.66, 0.82, 0.98, 0.48))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(0.66, 0.82, 0.98, 0.0))
	p.color_ramp = grad

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_sintonia_glow_texture()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	qm.material = mat
	p.mesh = qm
	vfx_root.add_child(p)
	_sintonia_particles = p


# ==============================================================================
# HELPER PER AUDIT AUTOMATICO (--verify-playthrough)
# ==============================================================================
func get_current_room() -> RoomBase:
	return _current_room


func get_cat_sol() -> CatController:
	return _cat_sol


func get_cat_nyx() -> CatController:
	return _cat_nyx


func get_memory_nodes() -> Dictionary:
	return _memory_nodes


func is_in_epilogue() -> bool:
	return _in_epilogue


func load_room_for_verify(room_id: String) -> void:
	_hitstop_timer = 0.0
	GameState.start_local_room(room_id)
	_apply_era_visuals(0.0)
	if _current_room != null:
		var active_p: Vector3 = _cat_sol.position if _cat_sol != null else Vector3.ZERO
		_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, 0.016, {"active_cat_pos": active_p, "capture_native": true, "window_mood": _get_room_lighting_arc(GameState.get_room_id()), "volumetric_fog_active": _volumetric_fog_active})


func set_era_for_verify(is_future: bool) -> void:
	_hitstop_timer = 0.0
	var target_cat: String = "nyx" if is_future else "sol"
	if GameState.active_cat != target_cat:
		GameState.active_cat = target_cat
		GameState.target_blend = 1.0 if is_future else 0.0
		GameState.timeline_blend = GameState.target_blend
		GameState.era_changed.emit(target_cat)
	else:
		GameState.target_blend = 1.0 if is_future else 0.0
		GameState.timeline_blend = GameState.target_blend
	_apply_era_visuals(GameState.timeline_blend)
	if _current_room != null:
		var active_ctrl: CatController = _cat_nyx if is_future else _cat_sol
		var active_p: Vector3 = active_ctrl.position if active_ctrl != null else Vector3.ZERO
		_current_room.update_room(GameState.room_state, GameState.timeline_blend, _elapsed, 0.016, {"active_cat_pos": active_p, "capture_native": true, "window_mood": _get_room_lighting_arc(GameState.get_room_id()), "volumetric_fog_active": _volumetric_fog_active})


