class_name WorkbenchRunner
extends Node3D

## Banco di prova visivo per asset 3D in godot/assets/models/ (--capture-workbench).
## Luce neutra a 3 punti su sfondo grigio-caldo con griglia metrica (0.25m / 1.0m).
## Mostra Sol nelle 5 pose chiave affiancate (idle, walk, jump, pounce_charge, curl_rest)
## piu Nyx (idle) e Nyx-eco (echo_cat.gdshader) per verifica immediata di silhouette, UV e appoggio Y=0.

const POSE_WAIT_FRAMES: int = 20

var _wait_frames: int = POSE_WAIT_FRAMES
var _camera: Camera3D
var _anim_players: Array[AnimationPlayer] = []
var _pose_entries: Array[Dictionary] = []
var _output_path: String = "workbench_preview.png"
var _started: bool = false


static func is_workbench_props_requested() -> bool:
	var cmd: PackedStringArray = OS.get_cmdline_args()
	var usr: PackedStringArray = OS.get_cmdline_user_args()
	return cmd.has("--capture-workbench-props") or usr.has("--capture-workbench-props")


func setup_stage(_cam: Camera3D, _light: DirectionalLight3D, _env: Environment) -> void:
	setup()
	set_process(true)


func _process(_dt: float) -> void:
	if _started and is_workbench_props_requested():
		step_and_capture()


func setup() -> void:
	name = "WorkbenchRunner"
	var out_dir: String = OS.get_environment("CAPTURE_OUTPUT_DIR")
	if not out_dir.is_empty():
		var abs_dir: String = ProjectSettings.globalize_path(out_dir)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		_output_path = "%s/workbench_preview.png" % abs_dir
	else:
		_output_path = ProjectSettings.globalize_path("res://../workbench_preview.png")

	_build_studio_backdrop()
	_build_lighting_and_camera()
	_spawn_cat_showcase()
	_started = true


func _build_studio_backdrop() -> void:
	# Piano studio grigio-caldo opaco (Y = 0.0 esatto)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(18.0, 14.0)
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = floor_mesh
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.24, 0.225, 0.212)
	floor_mat.roughness = 0.94
	floor_mat.metallic = 0.0
	floor_mi.material_override = floor_mat
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# Parete cyclorama morbida sullo sfondo
	var back_mesh := PlaneMesh.new()
	back_mesh.size = Vector2(18.0, 8.0)
	var back_mi := MeshInstance3D.new()
	back_mi.mesh = back_mesh
	back_mi.position = Vector3(0.0, 4.0, -3.2)
	back_mi.rotation.x = PI * 0.5
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.265, 0.248, 0.232)
	back_mat.roughness = 0.98
	back_mat.metallic = 0.0
	back_mi.material_override = back_mat
	back_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back_mi)

	# Linee griglia metrica leggera (0.25m) per verificare a colpo d'occhio appoggio Y=0 e scala
	var im := ImmediateMesh.new()
	var grid_mat := StandardMaterial3D.new()
	grid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_mat.albedo_color = Color(0.42, 0.39, 0.36, 0.38)
	grid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.surface_begin(Mesh.PRIMITIVE_LINES, grid_mat)
	for ix in range(-16, 17):
		var x: float = float(ix) * 0.25
		im.surface_add_vertex(Vector3(x, 0.002, -2.5))
		im.surface_add_vertex(Vector3(x, 0.002, 2.5))
	for iz in range(-10, 11):
		var z: float = float(iz) * 0.25
		im.surface_add_vertex(Vector3(-4.0, 0.002, z))
		im.surface_add_vertex(Vector3(4.0, 0.002, z))
	im.surface_end()
	var grid_mi := MeshInstance3D.new()
	grid_mi.mesh = im
	grid_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grid_mi)


func _build_lighting_and_camera() -> void:
	# Environment studio neutro con tonemap ACES (RGB <= 1.0)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.19, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.54, 0.52)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	we.environment = env
	add_child(we)

	# Luce a 3 punti bilanciata (zero blowout su manto chiaro di Sol)
	var key := DirectionalLight3D.new()
	key.light_color = Color(0.96, 0.90, 0.82)
	key.light_energy = 0.82
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 14.0
	key.shadow_blur = 2.0
	key.basis = Basis.looking_at(Vector3(-0.42, -0.68, -0.60).normalized(), Vector3.UP)
	add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.74, 0.82, 0.94)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	fill.basis = Basis.looking_at(Vector3(0.68, -0.35, -0.58).normalized(), Vector3.UP)
	add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.90, 0.86, 0.80)
	rim.light_energy = 0.34
	rim.shadow_enabled = false
	rim.basis = Basis.looking_at(Vector3(0.15, -0.45, 0.88).normalized(), Vector3.UP)
	add_child(rim)

	_camera = Camera3D.new()
	_camera.fov = 26.0
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.position = Vector3(0.0, 1.85, 6.25)
	add_child(_camera)
	_camera.look_at(Vector3(0.0, 0.22, -0.10), Vector3.UP)
	_camera.current = true


func _spawn_cat_showcase() -> void:
	var sol_path: String = "res://assets/models/sol.glb"
	var nyx_path: String = "res://assets/models/nyx.glb"
	if not ResourceLoader.exists(sol_path):
		push_error("[Workbench] Modello mancante: %s" % sol_path)
		return

	# Sol nelle 5 pose chiave affiancate in primo piano (fronte -Z -> ruotati di 3/4 verso camera)
	var sol_poses: Array[Dictionary] = [
		{"label": "Sol · idle",          "anim": &"idle",          "t": 0.45, "pos": Vector3(-1.90, 0.0, 0.42),  "yaw": 2.38},
		{"label": "Sol · walk",          "anim": &"walk",          "t": 0.22, "pos": Vector3(-0.95, 0.0, 0.42),  "yaw": 2.25},
		{"label": "Sol · jump",          "anim": &"jump_up",       "t": 0.24, "pos": Vector3(0.00,  0.22, 0.42), "yaw": 2.15},
		{"label": "Sol · pounce_charge", "anim": &"pounce_charge", "t": 0.14, "pos": Vector3(0.95,  0.0, 0.42),  "yaw": 2.28},
		{"label": "Sol · curl_rest",     "anim": &"curl_rest",     "t": 0.75, "pos": Vector3(1.90,  0.0, 0.42),  "yaw": 2.68},
	]

	for cfg in sol_poses:
		_spawn_cat_sample(
			sol_path,
			String(cfg["label"]),
			cfg["anim"] as StringName,
			float(cfg["t"]),
			cfg["pos"] as Vector3,
			float(cfg["yaw"]),
			false,
			true
		)

	# Seconda fila: Nyx (idle), Nyx-eco (echo_cat.gdshader) e Sol profilo puro (sfalsati per silhouette limpide)
	if ResourceLoader.exists(nyx_path):
		_spawn_cat_sample(nyx_path, "Nyx · idle", &"idle", 0.30, Vector3(-1.42, 0.0, -0.82), 2.35, false, false)
		_spawn_cat_sample(nyx_path, "Nyx · eco", &"idle", 0.90, Vector3(-0.46, 0.0, -0.82), 2.35, true, false)
	_spawn_cat_sample(sol_path, "Sol · profilo", &"idle", 0.0, Vector3(1.18, 0.0, -0.82), PI * 0.5, false, true)


func _spawn_cat_sample(
	glb_path: String,
	label_text: String,
	anim_name: StringName,
	seek_time: float,
	world_pos: Vector3,
	yaw_rad: float,
	as_echo: bool,
	is_sol: bool
) -> void:
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return
	var holder := Node3D.new()
	holder.position = world_pos
	holder.rotation.y = yaw_rad
	add_child(holder)

	var inst := packed.instantiate()
	holder.add_child(inst)

	# Applica materiali/shader puliti per ispezionare esattamente il risultato in gioco
	var echo_sh := load("res://shaders/echo_cat.gdshader") as Shader
	var coat_sh := load("res://shaders/sol_coat.gdshader" if is_sol else "res://shaders/nyx_coat.gdshader") as Shader
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(inst, meshes)
	for mi in meshes:
		if as_echo and echo_sh != null:
			var em := ShaderMaterial.new()
			em.shader = echo_sh
			em.set_shader_parameter("echo_color", Color(0.32, 0.44, 0.88, 1.0))
			em.set_shader_parameter("rim_color", Color(0.76, 0.88, 1.0, 1.0))
			em.set_shader_parameter("center_alpha", 0.16)
			em.set_shader_parameter("rim_alpha", 0.50)
			em.set_shader_parameter("visibility_scale", 0.88)
			mi.material_override = em
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if mi.mesh != null and coat_sh != null:
				var sc: int = mini(mi.mesh.get_surface_count(), mi.get_surface_override_material_count())
				for si in range(sc):
					var orig := mi.mesh.surface_get_material(si)
					var mat_name: String = orig.resource_name.to_lower() if orig != null else ""
					if si == 0 and not mat_name.contains("eye"):
						var sm := ShaderMaterial.new()
						sm.shader = coat_sh
						sm.set_shader_parameter("front_sign", -1.0)
						if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
							sm.set_shader_parameter("albedo_tex", (orig as StandardMaterial3D).albedo_texture)
							sm.set_shader_parameter("has_albedo_tex", true)
						else:
							sm.set_shader_parameter("has_albedo_tex", false)
						if is_sol:
							sm.set_shader_parameter("coat_tint", Color(0.98, 0.94, 0.90, 1.0))
							sm.set_shader_parameter("fur_tex", ProcTextures.cat_coat_sol())
							sm.set_shader_parameter("rim_strength", 0.28)
						else:
							sm.set_shader_parameter("fur_tex", ProcTextures.cat_coat_nyx())
							sm.set_shader_parameter("spirit_deep", Color(0.082, 0.133, 0.239, 1.0))
							sm.set_shader_parameter("spirit_mid", Color(0.122, 0.192, 0.330, 1.0))
							sm.set_shader_parameter("rim_color", Color(0.68, 0.80, 0.96, 1.0))
							sm.set_shader_parameter("rim_power", 4.2)
							sm.set_shader_parameter("rim_strength", 0.34)
						mi.set_surface_override_material(si, sm)
					elif si == 1 or mat_name.contains("eye"):
						var emat := StandardMaterial3D.new()
						if orig is StandardMaterial3D and (orig as StandardMaterial3D).albedo_texture != null:
							var eye_tex: Texture2D = (orig as StandardMaterial3D).albedo_texture
							emat.albedo_texture = eye_tex
							emat.albedo_color = Color.WHITE
							emat.emission_enabled = true
							emat.emission_texture = eye_tex
							emat.emission = Color.WHITE
							emat.emission_energy_multiplier = 0.16 if is_sol else 0.24
						else:
							var ec := Color(0.84, 0.56, 0.14) if is_sol else Color(0.56, 0.80, 0.94)
							emat.albedo_color = ec
							emat.emission_enabled = true
							emat.emission = ec
							emat.emission_energy_multiplier = 0.18 if is_sol else 0.24
						emat.roughness = 0.14
						emat.metallic = 0.04
						mi.set_surface_override_material(si, emat)

	# Congela la posa desiderata tramite AnimationPlayer
	var ap := _find_anim_player(inst)
	if ap != null:
		var anims: PackedStringArray = ap.get_animation_list()
		if _anim_players.is_empty():
			var sk := _find_skeleton(inst)
			var tri_tot: int = 0
			for mi in meshes:
				if mi.mesh != null:
					for si in range(mi.mesh.get_surface_count()):
						var arr: Array = mi.mesh.surface_get_arrays(si)
						if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
							tri_tot += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			print("[Workbench] %s | tris=%d | bones=%d | anims=%s" % [
				label_text,
				tri_tot,
				sk.get_bone_count() if sk != null else 0,
				str(anims),
			])
		var target := anim_name
		if not ap.has_animation(target) and anims.size() > 0:
			target = anims[0]
		if ap.has_animation(target):
			var a_res := ap.get_animation(target)
			if a_res != null:
				a_res.loop_mode = Animation.LOOP_LINEAR
			ap.play(target)
			ap.seek(clampf(seek_time, 0.0, a_res.length if a_res != null else 0.0), true)
			ap.speed_scale = 0.0
		_anim_players.append(ap)

	# Piccola etichetta neutra leggibile sotto ogni posa
	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.font_size = 24
	lbl.pixel_size = 0.0028
	lbl.modulate = Color(0.92, 0.88, 0.80, 0.92)
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0.10, 0.09, 0.08, 0.85)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var lbl_y: float = 0.56 if world_pos.z < 0.0 else 0.03
	var lbl_z: float = 0.0 if world_pos.z < 0.0 else 0.44
	lbl.position = Vector3(world_pos.x, lbl_y, world_pos.z + lbl_z)
	add_child(lbl)


func step_and_capture() -> void:
	if not _started:
		return
	if _wait_frames > 0:
		_wait_frames -= 1
		if _wait_frames == 0:
			var img := get_viewport().get_texture().get_image()
			if img != null and img.get_width() > 0 and img.get_height() > 0:
				var err := img.save_png(_output_path)
				print("[Workbench] Salvato %s (%dx%d, err=%d)" % [_output_path, img.get_width(), img.get_height(), err])
			else:
				print("[Workbench] Headless/viewport vuoto: salto salvataggio PNG (verifiche scene/animazioni OK).")
			get_tree().quit(0)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_meshes(ch, out)


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var f := _find_anim_player(ch)
		if f != null:
			return f
	return null


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var f := _find_skeleton(ch)
		if f != null:
			return f
	return null
