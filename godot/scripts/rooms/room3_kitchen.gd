class_name Room3Kitchen
extends RoomBase

## Stanza 3: La Cucina (1956 Sol <-> 2056 Nyx)
## Enigma 100% fisico:
## 1) Sol sale sulla mensola a parete Ovest (con staffe di supporto reali) e apre il gancio della finestrella sopra la dispensa.
## 2) In 100 anni la pioggia/umidità marcisce la grata in ferro della dispensa, liberando la chiave d'ottone a terra per Nyx.
## 3) Sol sale sulla mensola delle conserve a Nord-Est e spinge 2 barattoli pesanti nel cestello del montavivande manuale.
## 4) Il peso dei barattoli abbassa il montavivande a mezza altezza, formando il ponte per Nyx verso la finestrella di servizio alta.

var _wall_mat: StandardMaterial3D
var _win_glass_mat: Material
var _window_pane_pivot: Node3D
var _latch_mesh: Node3D
var _grate_intact: Node3D
var _grate_rotted: Node3D
var _damp_moss_patch: MeshInstance3D
var _pantry_key: Node3D
var _jar_1: Node3D
var _jar_2: Node3D
var _dumbwaiter_basket: Node3D
var _dumbwaiter_rope: MeshInstance3D
var _service_window_pivot: Node3D
var _service_glow_mat: StandardMaterial3D
var _kettle_steam_nodes: Array[MeshInstance3D] = []
var _kettle_steam_particles: CPUParticles3D
var _stove_fire_mat: StandardMaterial3D
var _stove_flame_mat: StandardMaterial3D
var _stove_flame_nodes: Array[MeshInstance3D] = []
var _rug_mesh: MeshInstance3D
var _basket_y: float = 2.02
var _service_open_t: float = 0.0


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.2, 0.0, 2.8)
	spawn_nyx = Vector3(2.2, 0.0, 2.8)
	exit_door_pos = Vector3(5.18, 2.08, -4.60)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# 1. Pavimento in cotto scuro vissuto a basso contrasto interno (si fonde con la notte ardesia nel 2056)
	var tile_tex := ProcTextures.kitchen_tile()
	var floor_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.56, 0.50), 0.94, 0.0, tile_tex))
	floor_mat.roughness = 0.96
	floor_mat.metallic = 0.0
	floor_mat.metallic_specular = 0.04
	floor_mat.uv1_scale = Vector3(5.6, 7.4, 1.0)

	var oak_tex := ProcTextures.wood_grain(Color(0.42, 0.28, 0.17), Color(0.28, 0.18, 0.11))
	var dark_wood_tex := ProcTextures.wood_grain(Color(0.24, 0.15, 0.10), Color(0.14, 0.09, 0.06))
	var oak := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.90, 0.84), 0.86, 0.0, oak_tex))
	var dark_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.90, 0.86, 0.82), 0.88, 0.0, dark_wood_tex))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.14, 0.14, 0.15), 0.68, 0.55))
	var copper := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.36, 0.19), 0.26, 0.86))
	var brass := MeshKit.mat(Color(0.78, 0.60, 0.26), 0.26, 0.88)
	var steel := MeshKit.mat(Color(0.68, 0.68, 0.70), 0.28, 0.82)

	# 2. Guscio cucina a tutta altezza (6.8u, maioliche in basso, intonaco pulito in alto, zero bordi tagliati)
	_wall_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.82), 0.94, 0.0, ProcTextures.wallpaper_1956(false)))
	_wall_mat.uv1_scale = Vector3(3.6, 2.2, 1.0)
	var dado_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.88, 0.85, 0.78), 0.80, 0.0, ProcTextures.kitchen_dado_tile()))
	dado_mat.uv1_scale = Vector3(6.2, 1.6, 1.0)

	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, floor_mat, dado_mat, _wall_mat, dark_wood, 1.34, 6.8, true, ageable_materials)

	# Finestra incassata Nord della cucina con tendine, davanzale e fascio di luce sul tavolo
	_add_window(Vector3(-1.55, 2.76, -hd + 0.02), 0.0, 1.78, 1.92, {
		"curtains": true,
		"curtain_color": Color(0.76, 0.70, 0.58),
		"shaft_yaw_y": -0.08,
		"pool_dist": 3.55,
		"dust_amount": 40,
		"shaft_strength": 1.08,
	})
	_add_painting(Vector3(hw - 0.03, 2.55, 0.85), -PI * 0.5, Vector2(0.80, 0.62), 1, 0.16)
	_add_plaster_patch(Vector3(-3.8, 3.65, -hd + 0.03), 0.0, Vector2(1.10, 0.88))
	_add_plaster_patch(Vector3(0.4, 3.72, -hd + 0.03), 0.0, Vector2(0.95, 0.82))

	# 3. Grande tavolo da preparazione Poly Haven (0.75 m reale) con tagliere e ciotola (-2.25, 0, 1.05, top 0.76)
	var cloth_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.94, 0.0, ProcTextures.fabric_weave(Color(0.60, 0.54, 0.46))))
	_add_contact_shadow(Vector2(3.05, 1.65), Vector3(-2.25, 0.006, 1.05), 0.44)
	ModelKit.place_polyhaven(self, "WoodenTable_03", Vector3(2.68, 0.75, 1.32), Vector3(-2.25, 0.0, 1.05), 0.0, ageable_materials)
	var prep_tbl := Node3D.new()
	prep_tbl.position = Vector3(-2.25, 0.0, 1.05)
	add_child(prep_tbl)
	MeshKit.box(prep_tbl, Vector3(0.54, 0.032, 0.36), Vector3(-0.32, 0.768, -0.10), dark_wood)
	MeshKit.cyl(prep_tbl, 0.16, 0.11, 0.12, Vector3(-0.98, 0.81, 0.12), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.50, 0.30, 0.19), 0.88)))

	# Pouf/sgabello in pelle scura accanto al tavolo (-0.52, 1.62, top=0.44)
	_add_contact_shadow(Vector2(0.86, 0.78), Vector3(-0.52, 0.006, 1.62), 0.40)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.70, 0.44, 0.58), Vector3(-0.52, 0.0, 1.62), 0.0, ageable_materials)

	# 4. Credenza in noce scuro GothicCommode_01 Sud-Ovest (-5.55, 0, 2.55, top 0.74)
	_add_contact_shadow(Vector2(1.38, 1.32), Vector3(-5.55, 0.006, 2.55), 0.44)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.18, 0.74, 0.90), Vector3(-5.55, 0.0, 2.55), PI * 0.5, ageable_materials)

	# 5. Mensole muro Ovest con bordi smussati, staffe sagomate in ferro e stoviglie tornite
	var ceramic_cream := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.82, 0.78, 0.70), 0.36))
	var ceramic_sage := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.44, 0.56, 0.46), 0.38))
	MeshKit.box(self, Vector3(1.46, 0.075, 1.24), Vector3(-5.40, 1.198, 1.18), oak)
	MeshKit.cyl(self, 0.036, 0.036, 1.24, Vector3(-4.66, 1.198, 1.18), dark_wood, Vector3(PI * 0.5, 0.0, 0.0), 10)
	MeshKit.box(self, Vector3(1.42, 0.04, 1.20), Vector3(-5.42, 1.155, 1.18), dark_wood)
	for bz in [0.68, 1.68]:
		MeshKit.box(self, Vector3(0.95, 0.055, 0.055), Vector3(-5.70, 1.12, bz), iron)
		MeshKit.box(self, Vector3(0.055, 0.42, 0.055), Vector3(-6.14, 0.95, bz), iron)
		MeshKit.cyl(self, 0.022, 0.022, 0.68, Vector3(-5.88, 0.97, bz), iron, Vector3(0.0, 0.0, 0.98), 8)
		MeshKit.cyl(self, 0.042, 0.042, 0.04, Vector3(-5.88, 0.97, bz), brass, Vector3(PI * 0.5, 0.0, 0.0), 10)
	# Pila di piatti e brocca in ceramica smaltata sulla mensola bassa
	for pi in range(3):
		MeshKit.cyl(self, 0.145, 0.11, 0.022, Vector3(-5.72, 1.25 + float(pi) * 0.022, 1.56), ceramic_cream, Vector3.ZERO, 16)
	MeshKit.cyl(self, 0.07, 0.11, 0.22, Vector3(-5.74, 1.35, 0.88), ceramic_sage, Vector3.ZERO, 14)
	MeshKit.cyl(self, 0.082, 0.065, 0.07, Vector3(-5.74, 1.48, 0.88), ceramic_sage, Vector3.ZERO, 14)

	MeshKit.box(self, Vector3(1.18, 0.075, 0.96), Vector3(-5.58, 1.578, 0.44), oak)
	MeshKit.cyl(self, 0.036, 0.036, 0.96, Vector3(-4.98, 1.578, 0.44), dark_wood, Vector3(PI * 0.5, 0.0, 0.0), 10)
	for bz2 in [0.06, 0.82]:
		MeshKit.box(self, Vector3(0.84, 0.055, 0.055), Vector3(-5.76, 1.50, bz2), iron)
		MeshKit.box(self, Vector3(0.055, 0.36, 0.055), Vector3(-6.14, 1.36, bz2), iron)
		MeshKit.cyl(self, 0.020, 0.020, 0.54, Vector3(-5.90, 1.38, bz2), iron, Vector3(0.0, 0.0, 0.95), 8)

	MeshKit.cyl(self, 0.022, 0.022, 1.48, Vector3(-5.82, 2.28, 1.12), iron, Vector3(PI * 0.5, 0.0, 0.0))
	for rbz in [0.46, 1.78]:
		MeshKit.box(self, Vector3(0.38, 0.06, 0.06), Vector3(-6.00, 2.28, rbz), iron)
		MeshKit.box(self, Vector3(0.06, 0.18, 0.10), Vector3(-6.15, 2.28, rbz), iron)
	for pz in [0.76, 1.12, 1.48]:
		MeshKit.cyl(self, 0.008, 0.008, 0.22, Vector3(-5.82, 2.16, pz), iron)
		MeshKit.cyl(self, 0.14, 0.14, 0.06, Vector3(-5.82, 1.98, pz), copper, Vector3(0.0, 0.0, PI * 0.5), 16)

	# 6. Dispensa bassa Ovest con interno scuro profondo e grata in ferro ben leggibile
	_add_contact_shadow(Vector2(1.42, 1.62), Vector3(-5.60, 0.006, -0.44), 0.44)
	MeshKit.box(self, Vector3(1.16, 0.09, 1.36), Vector3(-5.64, 1.895, -0.44), oak)
	MeshKit.box(self, Vector3(0.08, 1.84, 1.24), Vector3(-6.16, 0.92, -0.44), MeshKit.mat(Color(0.08, 0.07, 0.07), 0.96))
	for pside in [-1.08, 0.20]:
		MeshKit.box(self, Vector3(1.16, 1.88, 0.10), Vector3(-5.64, 0.94, pside), dark_wood)
	MeshKit.box(self, Vector3(0.88, 0.05, 1.18), Vector3(-5.72, 1.12, -0.44), dark_wood)

	_grate_intact = Node3D.new()
	_grate_intact.position = Vector3(-5.08, 0.94, -0.44)
	add_child(_grate_intact)
	var grate_iron := MeshKit.mat(Color(0.22, 0.23, 0.25), 0.54, 0.72)
	MeshKit.box(_grate_intact, Vector3(0.06, 1.82, 0.06), Vector3(0.0, 0.0, -0.58), grate_iron)
	MeshKit.box(_grate_intact, Vector3(0.06, 1.82, 0.06), Vector3(0.0, 0.0, 0.58), grate_iron)
	for gi in range(-4, 5):
		MeshKit.cyl(_grate_intact, 0.020, 0.020, 1.78, Vector3(0.0, 0.0, float(gi) * 0.125), grate_iron)
	for gy in [-0.72, -0.18, 0.36, 0.84]:
		MeshKit.box(_grate_intact, Vector3(0.055, 0.055, 1.20), Vector3(0.0, gy, 0.0), grate_iron)

	_grate_rotted = Node3D.new()
	_grate_rotted.position = Vector3(-5.08, 0.0, -0.44)
	add_child(_grate_rotted)
	var rust := MeshKit.mat(Color(0.34, 0.18, 0.11), 0.94, 0.36)
	MeshKit.cyl(_grate_rotted, 0.020, 0.020, 0.72, Vector3(0.0, 1.48, -0.45), rust, Vector3(0.18, 0.0, 0.12))
	MeshKit.cyl(_grate_rotted, 0.020, 0.020, 0.64, Vector3(0.0, 1.52, 0.42), rust, Vector3(-0.22, 0.0, -0.10))
	MeshKit.box(_grate_rotted, Vector3(0.06, 0.04, 0.85), Vector3(0.32, 0.03, 0.28), rust, Vector3(0.0, 0.42, 0.0))
	_grate_rotted.visible = false

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_texture = ProcTextures.soft_pool()
	moss_mat.albedo_color = Color(0.16, 0.28, 0.16, 0.82)
	moss_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	moss_mat.roughness = 0.95
	_damp_moss_patch = MeshKit.plane(self, Vector2(1.55, 1.65), Vector3(-5.48, 0.012, -0.44), moss_mat)
	_damp_moss_patch.visible = false

	var win_frame := Node3D.new()
	win_frame.position = Vector3(-6.14, 2.52, -0.44)
	add_child(win_frame)
	MeshKit.box(win_frame, Vector3(0.20, 1.24, 1.24), Vector3.ZERO, dark_wood, Vector3.ZERO, false)
	MeshKit.box(win_frame, Vector3(0.34, 0.08, 1.38), Vector3(0.08, -0.62, 0.0), dark_wood, Vector3.ZERO, false)
	_window_pane_pivot = Node3D.new()
	_window_pane_pivot.position = Vector3(0.08, 0.0, -0.50)
	win_frame.add_child(_window_pane_pivot)
	var pantry_glass_sh := load("res://shaders/window_glass.gdshader") as Shader
	var pantry_glass_sm := ShaderMaterial.new()
	if pantry_glass_sh != null:
		pantry_glass_sm.shader = pantry_glass_sh
		pantry_glass_sm.set_shader_parameter("timeline", 0.0)
		pantry_glass_sm.set_shader_parameter("brightness", 0.88)
		pantry_glass_sm.set_shader_parameter("show_moon", 0.0)
	_win_glass_mat = pantry_glass_sm
	var pantry_pane := MeshKit.plane(_window_pane_pivot, Vector2(0.98, 0.98), Vector3(0.02, 0.0, 0.50), _win_glass_mat, Vector3(PI * 0.5, PI * 0.5, 0.0))
	pantry_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.box(_window_pane_pivot, Vector3(0.06, 0.98, 0.05), Vector3(0.04, 0.0, 0.50), dark_wood, Vector3.ZERO, false)
	MeshKit.box(_window_pane_pivot, Vector3(0.06, 0.05, 0.98), Vector3(0.04, 0.0, 0.50), dark_wood, Vector3.ZERO, false)
	_latch_mesh = Node3D.new()
	_latch_mesh.position = Vector3(-6.02, 2.05, -0.44)
	add_child(_latch_mesh)
	MeshKit.box(_latch_mesh, Vector3(0.12, 0.06, 0.24), Vector3.ZERO, brass)

	_pantry_key = MeshKit.build_key("brass", 1.25)
	_pantry_key.position = Vector3(-5.56, 0.08, -0.44)
	add_child(_pantry_key)

	# 7. Stufa in ghisa GLB con tubo, brace calda (RGB <= 1.0), bollitore di rame e moka (-4.25, 0, -4.48)
	var stove := Node3D.new()
	stove.position = Vector3(-4.25, 0.0, -4.48)
	add_child(stove)
	_add_contact_shadow(Vector2(2.15, 1.40), Vector3(-4.25, 0.006, -4.48), 0.45)
	_stove_fire_mat = MeshKit.mat(Color(0.84, 0.34, 0.10), 0.68, 0.0, null, Color(0.90, 0.36, 0.10), 0.82)
	ModelKit.place(stove, "kitchenStove", Vector3(1.78, 0.94, 1.08), Vector3.ZERO, 0.0, ageable_materials, {"metal": iron, "wood": iron, "metalDark": iron, "glass": _stove_fire_mat})
	_stove_flame_mat = StandardMaterial3D.new()
	_stove_flame_mat.albedo_color = Color(0.96, 0.54, 0.16, 0.84)
	_stove_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stove_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stove_flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for fi in range(3):
		var fp := Vector3(-0.34 + float(fi) * 0.10, 0.58, -0.14)
		var fm := MeshKit.cyl(stove, 0.016, 0.050, 0.18, fp, _stove_flame_mat, Vector3.ZERO, 8)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stove_flame_nodes.append(fm)
	MeshKit.cyl(stove, 0.115, 0.115, 2.75, Vector3(-0.56, 2.30, -0.30), iron)
	MeshKit.cyl(stove, 0.15, 0.15, 0.08, Vector3(-0.56, 0.97, -0.30), iron)
	MeshKit.cyl(stove, 0.115, 0.115, 0.52, Vector3(-0.56, 3.62, -0.52), iron, Vector3(PI * 0.5, 0, 0))
	MeshKit.cyl(stove, 0.14, 0.19, 0.22, Vector3(0.32, 1.05, 0.04), copper)
	MeshKit.cyl(stove, 0.026, 0.036, 0.18, Vector3(0.50, 1.11, 0.04), copper, Vector3(0.0, 0.0, -0.75))
	MeshKit.cyl(stove, 0.09, 0.06, 0.11, Vector3(-0.34, 1.00, 0.08), steel, Vector3.ZERO, 8)
	MeshKit.cyl(stove, 0.06, 0.09, 0.11, Vector3(-0.34, 1.11, 0.08), steel, Vector3.ZERO, 8)
	MeshKit.box(stove, Vector3(0.03, 0.11, 0.07), Vector3(-0.44, 1.08, 0.08), iron)

	# Micro-clutter cucina ben poggiato: canovaccio sulla stufa, ciotole e candela sul tavolo da preparazione
	var towel_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.62, 0.50), 0.95, 0.0, ProcTextures.fabric_weave(Color(0.68, 0.62, 0.50))))
	MeshKit.box(stove, Vector3(0.38, 0.018, 0.28), Vector3(0.60, 0.950, 0.22), towel_mat, Vector3(0.0, 0.16, 0.0), false)
	var bowl_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.50, 0.42), 0.72))
	for ci in range(3):
		MeshKit.cyl(prep_tbl, 0.10 - float(ci) * 0.010, 0.12 - float(ci) * 0.010, 0.05, Vector3(0.38 + float(ci) * 0.22, 0.775, 0.22), bowl_mat, Vector3(0.0, float(ci) * 0.31, 0.0), 14, false)
	var candle_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.68, 0.52), 0.74))
	MeshKit.cyl(prep_tbl, 0.034, 0.034, 0.15, Vector3(0.96, 0.825, -0.18), candle_mat, Vector3.ZERO, 12, false)
	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.72), 0.96, 0.0, ProcTextures.salon_rug(false)))
	_rug_mesh = MeshKit.plane(self, Vector2(1.50, 0.58), Vector3(-4.25, 0.018, -3.68), rug_mat, Vector3(0.0, 0.032, 0.0))

	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.92, 0.90, 0.88, 0.18)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_kettle_steam_particles = CPUParticles3D.new()
	_kettle_steam_particles.position = Vector3(-3.72, 1.18, -4.42)
	_kettle_steam_particles.amount = 5
	_kettle_steam_particles.lifetime = 3.8
	_kettle_steam_particles.speed_scale = 0.72
	_kettle_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_kettle_steam_particles.emission_box_extents = Vector3(0.10, 0.05, 0.10)
	_kettle_steam_particles.direction = Vector3(0.0, 1.0, 0.0)
	_kettle_steam_particles.spread = 12.0
	_kettle_steam_particles.gravity = Vector3(0.0, 0.02, 0.0)
	_kettle_steam_particles.initial_velocity_min = 0.025
	_kettle_steam_particles.initial_velocity_max = 0.065
	_kettle_steam_particles.scale_amount_min = 0.018
	_kettle_steam_particles.scale_amount_max = 0.032
	var steam_mesh := QuadMesh.new()
	steam_mesh.size = Vector2(0.04, 0.04)
	_kettle_steam_particles.mesh = steam_mesh
	_kettle_steam_particles.material_override = steam_mat
	_kettle_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_kettle_steam_particles)

	# 8. Percorso di arrampicata Nord-Est in stile coerente anni '50 (pouf pelle + credenze noce scuro + mensole + 2 barattoli)
	_add_contact_shadow(Vector2(0.92, 0.84), Vector3(0.62, 0.006, -3.48), 0.40)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.76, 0.46, 0.60), Vector3(0.62, 0.0, -3.48), 0.10, ageable_materials)

	_add_contact_shadow(Vector2(2.35, 1.25), Vector3(1.78, 0.006, -4.28), 0.44)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.08, 0.80, 0.86), Vector3(1.24, 0.0, -4.28), 0.0, ageable_materials)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.08, 0.80, 0.86), Vector3(2.32, 0.0, -4.28), 0.0, ageable_materials)

	# Mensole conserve Nord-Est con bordo frontale arrotondato, staffe sagomate e barattoli torniti
	MeshKit.box(self, Vector3(1.20, 0.075, 0.90), Vector3(0.88, 1.338, -4.64), oak)
	MeshKit.cyl(self, 0.036, 0.036, 1.20, Vector3(0.88, 1.338, -4.18), dark_wood, Vector3(0.0, 0.0, PI * 0.5), 10)
	MeshKit.box(self, Vector3(1.40, 0.075, 0.92), Vector3(2.04, 1.878, -4.64), oak)
	MeshKit.cyl(self, 0.036, 0.036, 1.40, Vector3(2.04, 1.878, -4.17), dark_wood, Vector3(0.0, 0.0, PI * 0.5), 10)
	for sx in [0.46, 1.30, 1.56, 2.52]:
		var sy := 1.25 if sx < 1.4 else 1.79
		MeshKit.box(self, Vector3(0.05, 0.34, 0.05), Vector3(sx, sy - 0.14, -5.04), iron)
		MeshKit.box(self, Vector3(0.05, 0.05, 0.66), Vector3(sx, sy, -4.72), iron)
		MeshKit.cyl(self, 0.018, 0.018, 0.44, Vector3(sx, sy - 0.14, -4.86), iron, Vector3(-0.92, 0.0, 0.0), 8)
		MeshKit.cyl(self, 0.034, 0.034, 0.036, Vector3(sx, sy - 0.14, -4.86), brass, Vector3(0.0, 0.0, PI * 0.5), 10)
	# Piccoli barattoli decorativi di spezie sulla mensola bassa
	var honey_m := MeshKit.mat(Color(0.76, 0.54, 0.18), 0.24, 0.05)
	var olive_m := MeshKit.mat(Color(0.32, 0.42, 0.20), 0.26, 0.05)
	MeshKit.cyl(self, 0.075, 0.082, 0.18, Vector3(0.56, 1.465, -4.80), honey_m, Vector3.ZERO, 14)
	MeshKit.cyl(self, 0.068, 0.068, 0.035, Vector3(0.56, 1.565, -4.80), brass, Vector3.ZERO, 12)
	MeshKit.cyl(self, 0.072, 0.078, 0.16, Vector3(0.76, 1.455, -4.82), olive_m, Vector3.ZERO, 14)
	MeshKit.cyl(self, 0.064, 0.064, 0.032, Vector3(0.76, 1.545, -4.82), brass, Vector3.ZERO, 12)

	var jar_glass := MeshKit.mat(Color(0.68, 0.26, 0.16), 0.20, 0.08)
	var jar_label := MeshKit.mat(Color(0.86, 0.80, 0.66), 0.86)
	var lid_mat := MeshKit.mat(Color(0.74, 0.66, 0.52), 0.34, 0.62)
	_jar_1 = Node3D.new()
	_jar_1.position = Vector3(2.42, 1.92, -4.44)
	_build_preserve_jar(_jar_1, jar_glass, jar_label, lid_mat, brass)
	add_child(_jar_1)

	_jar_2 = Node3D.new()
	_jar_2.position = Vector3(2.56, 1.92, -4.78)
	_build_preserve_jar(_jar_2, jar_glass, jar_label, lid_mat, brass)
	add_child(_jar_2)

	# 9. Montavivande manuale rifinito incassato a muro + panca Poly Haven sotto
	_add_contact_shadow(Vector2(1.52, 1.15), Vector3(3.04, 0.006, -3.62), 0.42)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(1.26, 0.74, 0.88), Vector3(3.04, 0.0, -3.62), 0.0, ageable_materials)

	MeshKit.box(self, Vector3(1.28, 3.60, 0.08), Vector3(3.68, 1.80, -5.06), MeshKit.mat(Color(0.06, 0.05, 0.05), 0.96))
	MeshKit.box(self, Vector3(0.14, 3.64, 1.12), Vector3(2.98, 1.82, -4.54), dark_wood)
	MeshKit.box(self, Vector3(0.14, 3.64, 1.12), Vector3(4.38, 1.82, -4.54), dark_wood)
	MeshKit.box(self, Vector3(1.58, 0.20, 1.18), Vector3(3.68, 3.64, -4.54), dark_wood)
	MeshKit.cyl(self, 0.14, 0.14, 0.10, Vector3(3.68, 3.44, -4.44), iron, Vector3(PI * 0.5, 0.0, 0.0))
	MeshKit.cyl(self, 0.05, 0.05, 0.16, Vector3(3.68, 3.44, -4.44), brass, Vector3(PI * 0.5, 0.0, 0.0))

	_dumbwaiter_basket = Node3D.new()
	_dumbwaiter_basket.position = Vector3(3.68, _basket_y, -4.44)
	add_child(_dumbwaiter_basket)
	MeshKit.box(_dumbwaiter_basket, Vector3(1.22, 0.09, 1.00), Vector3(0.0, -0.045, 0.0), oak)
	MeshKit.box(_dumbwaiter_basket, Vector3(1.22, 0.26, 0.06), Vector3(0.0, 0.11, -0.47), dark_wood)
	MeshKit.box(_dumbwaiter_basket, Vector3(0.06, 0.26, 1.00), Vector3(-0.58, 0.11, 0.0), dark_wood)
	MeshKit.box(_dumbwaiter_basket, Vector3(0.06, 0.26, 1.00), Vector3(0.58, 0.11, 0.0), dark_wood)
	MeshKit.box(_dumbwaiter_basket, Vector3(1.20, 0.04, 0.04), Vector3(0.0, 0.24, 0.46), iron)
	_dumbwaiter_rope = MeshKit.cyl(self, 0.022, 0.022, 1.4, Vector3(3.68, 2.75, -4.44), MeshKit.mat(Color(0.58, 0.48, 0.30), 0.94))

	# 10. Finestrella di servizio alta (uscita)
	MeshKit.box(self, Vector3(1.32, 0.12, 1.02), Vector3(5.18, 2.02, -4.60), oak)
	MeshKit.box(self, Vector3(0.16, 1.42, 0.24), Vector3(4.54, 2.74, -5.02), dark_wood)
	MeshKit.box(self, Vector3(0.16, 1.42, 0.24), Vector3(5.82, 2.74, -5.02), dark_wood)
	MeshKit.box(self, Vector3(1.44, 0.16, 0.24), Vector3(5.18, 3.44, -5.02), dark_wood)
	_service_glow_mat = MeshKit.mat(Color(0.88, 0.76, 0.54), 0.28, 0.0, null, Color(0.92, 0.76, 0.46), 0.0)
	MeshKit.plane(self, Vector2(1.16, 1.24), Vector3(5.18, 2.74, -5.04), _service_glow_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_service_window_pivot = Node3D.new()
	_service_window_pivot.position = Vector3(4.62, 2.74, -4.96)
	add_child(_service_window_pivot)
	MeshKit.box(_service_window_pivot, Vector3(1.12, 1.22, 0.07), Vector3(0.56, 0.0, 0.0), dark_wood)
	MeshKit.sphere(_service_window_pivot, 0.045, Vector3(0.96, -0.05, 0.06), brass)

	# 11. Chiaroscuro scenografico 1956 (key stufa + lampada tavolo + rimbalzo centrale pesca-ambra) + 2056 (luna radente + rimbalzo pavimento)
	_add_warm_spot(Vector3(-4.15, 1.05, -4.10), Vector3(-1.45, 0.0, -0.85), Color(1.0, 0.54, 0.20), 2.55, 6.4, 62.0, 1.50, true)
	_add_warm_light(Vector3(-4.05, 0.86, -3.65), Color(1.0, 0.56, 0.22), 1.50, 4.4, 1.50, false, 0.44)
	_add_warm_light(Vector3(-1.65, 2.25, 0.75), Color(1.0, 0.74, 0.38), 1.70, 4.8, 1.50, false, 0.40)
	_add_warm_light(Vector3(-0.85, 1.65, 0.35), Color(1.0, 0.74, 0.46), 0.62, 9.0, 1.45, false, 0.14)
	_add_lamp_halo(Vector3(-4.25, 0.65, -4.08), Color(0.96, 0.54, 0.18), 0.95, 0.18)
	_add_lamp_halo(Vector3(-2.25, 1.25, 0.92), Color(0.96, 0.74, 0.38), 0.80, 0.15)

	_add_moon_spot(Vector3(-1.45, 3.35, -4.65), Vector3(-0.25, 0.0, 1.15), Color(0.62, 0.79, 1.0), 1.92, 12.6, 54.0, 1.30, true)
	_add_moon_light(Vector3(-1.85, 0.85, -1.75), Color(0.43, 0.66, 0.94), 0.47, 9.5, 1.45, 0.24)

	_add_room_dust(Vector3(-0.2, 1.9, 0.3), Vector3(3.8, 1.25, 2.8), 36)
	_add_dry_leaves_2056([
		Vector3(-2.35, 0.008, -3.65),
		Vector3(-1.12, 0.008, -3.85),
		Vector3(-4.82, 0.008, -0.68),
		Vector3(4.65, 0.008, -2.55),
		Vector3(4.35, 0.008, 2.85),
	])

	# 12. Environmental Storytelling 1956 <-> Rovine Post-Apocalittiche 2056 (clustering perimetrale)
	_ensure_era_roots()
	# --- 1956: Cucina calda e viva ---
	PostApocKit.add_firewood_and_poker(past_decor_root, Vector3(-2.85, 0.0, -4.45), 0.18, ageable_materials)
	PostApocKit.add_tea_set(past_decor_root, Vector3(-1.48, 0.76, 0.92), 0.32, ageable_materials)
	PostApocKit.add_candlestick(past_decor_root, Vector3(-2.75, 0.76, 0.88), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(0.45, 0.0, 2.45), 0.04, Vector2(1.68, 0.88), Color(0.30, 0.24, 0.20), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(-3.85, 0.0, -2.95), 0.0, Vector2(1.42, 0.76), Color(0.24, 0.25, 0.23), ageable_materials)
	PostApocKit.add_folded_throw(past_decor_root, Vector3(-5.45, 0.75, 2.55), 0.4, Color(0.46, 0.26, 0.22), ageable_materials)
	ModelKit.place_polyhaven(past_decor_root, "potted_plant_04", Vector3(0.72, 1.12, 0.72), Vector3(4.95, 0.0, 3.15), 0.3, ageable_materials, true)

	# --- 2056: Natura raggruppata lungo i perimetri (finestra Nord, dispensa umida, angoli Est) ---
	PostApocKit.add_ash_wood_2056(future_ruin_root, Vector3(-2.85, 0.0, -4.45), 0.18)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.35, 0.0, -2.65), 1.08, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.15, 0.0, 3.25), 0.98, true)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(4.78, 0.0, 2.65), 0.48)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(5.65, 0.0, 0.85), -PI * 0.5 - 0.14, Vector2(0.72, 0.56))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(4.15, 0.0, 3.25), 0.78)
	# Radici aderenti al battiscopa Nord (mai dritte attraverso la pozzanghera)
	PostApocKit.add_creeping_root(future_ruin_root, [
		Vector3(-2.35, 0.26, -5.06),
		Vector3(-2.62, 0.042, -4.82),
		Vector3(-3.18, 0.032, -4.64),
		Vector3(-3.62, 0.022, -4.18),
	], 0.050, 0.015)
	_add_rain_puddle_2056(Vector3(-1.42, 0.0, -3.32), 1.12, 0.85, Vector2(0.0, -1.0))
	_add_interactive_fern_2056(Vector3(-2.55, 0.0, -4.35), 1.02)
	_add_interactive_fern_2056(Vector3(-0.35, 0.0, -4.55), 0.90)
	_add_interactive_fern_2056(Vector3(5.05, 0.0, -1.85), 0.96)
	_add_interactive_fern_2056(Vector3(-4.65, 0.0, 3.55), 0.90)
	_add_interactive_fern_2056(Vector3(4.45, 0.0, 3.55), 0.88)
	_add_interactive_pages_2056(Vector3(2.85, 0.0, 2.25), 5)
	_add_interactive_pages_2056(Vector3(-4.55, 0.0, -1.65), 4)
	_add_hanging_vines_2056(Vector3(-1.55, 4.75, -4.88), 2.3, 1.18)
	_add_hanging_vines_2056(Vector3(3.65, 4.75, -4.88), 2.2, 1.05)
	_add_interactive_mushrooms_2056(Vector3(-5.38, 0.0, -3.45), 1.08)
	_add_interactive_mushrooms_2056(Vector3(5.45, 0.0, -2.05), 0.96)

	# --- Oggetti leggeri spingibili & azioni Zampa da gatto ---
	ambient_interactables.add_pushable_prop("tin_can", Vector3(1.35, 0.0, 1.55), "both", Color(0.68, 0.24, 0.18))
	ambient_interactables.add_pushable_prop("tin_can", Vector3(-0.35, 0.0, -0.85), "future", Color(0.34, 0.42, 0.30))
	ambient_interactables.add_pushable_prop("cup", Vector3(-3.35, 0.0, 2.45), "both")
	ambient_interactables.add_pushable_prop("pot_shard", Vector3(4.15, 0.0, 2.10), "future")
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(0.55, 0.0, 2.35), "past", Color(0.76, 0.56, 0.24))
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(0.45, 0.0, 2.45), 1.55, "both")
	ambient_interactables.add_paw_spot("cozy_hearth", Vector3(-4.05, 0.0, -3.55), 1.55, "past")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(-0.52, 0.0, 1.62), 1.10, "past")

	era_props = EraProps.new()
	era_props.build_for_room("room3", ageable_materials)
	add_child(era_props)


func _build_preserve_jar(parent: Node3D, glass_m: Material, label_m: Material, lid_m: Material, clasp_m: Material) -> void:
	MeshKit.cyl(parent, 0.132, 0.125, 0.22, Vector3(0.0, 0.11, 0.0), glass_m, Vector3.ZERO, 16)
	MeshKit.cyl(parent, 0.098, 0.132, 0.065, Vector3(0.0, 0.252, 0.0), glass_m, Vector3.ZERO, 16)
	MeshKit.cyl(parent, 0.102, 0.098, 0.04, Vector3(0.0, 0.30, 0.0), glass_m, Vector3.ZERO, 16)
	MeshKit.cyl(parent, 0.135, 0.135, 0.09, Vector3(0.0, 0.12, 0.0), label_m, Vector3.ZERO, 16)
	MeshKit.cyl(parent, 0.112, 0.112, 0.038, Vector3(0.0, 0.335, 0.0), lid_m, Vector3.ZERO, 16)
	MeshKit.cyl(parent, 0.108, 0.108, 0.016, Vector3(0.0, 0.312, 0.0), clasp_m, Vector3.ZERO, 16)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -2.25, "z": 1.05, "w": 2.76, "d": 1.38, "top_y": 0.76},
		{"x": -0.52, "z": 1.62, "w": 0.80, "d": 0.80, "top_y": 0.44},
		{"x": -5.55, "z": 2.55, "w": 1.18, "d": 1.18, "top_y": 0.74},
		{"x": -5.38, "z": 1.18, "w": 1.50, "d": 1.26, "top_y": 1.24},
		{"x": -5.56, "z": 0.44, "w": 1.22, "d": 0.98, "top_y": 1.62},
		{"x": -5.64, "z": -0.44, "w": 1.16, "d": 1.36, "top_y": 1.94},
		{"x": -4.25, "z": -4.48, "w": 1.78, "d": 1.08, "top_y": 0.94},
		{"x": 0.62, "z": -3.48, "w": 0.90, "d": 0.86, "top_y": 0.46},
		{"x": 1.78, "z": -4.28, "w": 2.12, "d": 1.16, "top_y": 0.80},
		{"x": 0.88, "z": -4.62, "w": 1.20, "d": 0.92, "top_y": 1.38},
		{"x": 2.04, "z": -4.62, "w": 1.40, "d": 0.94, "top_y": 1.92},
		{"x": 3.04, "z": -3.62, "w": 1.28, "d": 0.92, "top_y": 0.74},
		{"x": 5.18, "z": -4.60, "w": 1.32, "d": 1.02, "top_y": 2.08},
	]


func get_dynamic_platforms(_cat_id: String, state: Dictionary) -> Array[Dictionary]:
	if bool(state["kitchen_jar1_dropped"]) and bool(state["kitchen_jar2_dropped"]):
		return [{"x": 3.68, "z": -4.44, "w": 1.26, "d": 1.04, "top_y": 1.42}]
	return []


func get_solid_colliders(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var cols: Array[Dictionary] = [
		{"x": -2.25, "z": 1.05, "w": 2.60, "d": 1.22, "max_y": 0.68},
		{"x": -5.55, "z": 2.55, "w": 1.08, "d": 1.08, "max_y": 0.68},
		{"x": -4.25, "z": -4.48, "w": 1.70, "d": 1.02, "max_y": 0.86},
		{"x": 1.78, "z": -4.28, "w": 2.00, "d": 1.06, "max_y": 0.72},
		{"x": 3.04, "z": -3.62, "w": 1.18, "d": 0.84, "max_y": 0.66},
	]
	if cat_id == "sol" or not bool(state["kitchen_latch_opened"]):
		cols.append({"x": -5.56, "z": -0.44, "w": 1.12, "d": 1.26, "max_y": 1.84})
	return cols


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	if pos.y > 0.08:
		return "wood_furniture"
	if cat_id == "nyx" and bool(state["kitchen_latch_opened"]) and Vector2(pos.x + 5.48, pos.z + 0.44).length() < 1.25:
		return "damp_moss"
	return "tile"


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if not bool(state.get("door_unlocked", false)):
		return false
	return pos.y >= 1.75 and Vector2(pos.x - 5.18, pos.z + 4.60).length() < 1.15


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var latch_open := bool(state["kitchen_latch_opened"])
	var jar1_drop := bool(state["kitchen_jar1_dropped"])
	var jar2_drop := bool(state["kitchen_jar2_dropped"])
	var both_jars := jar1_drop and jar2_drop
	var unlocked := bool(state["door_unlocked"])

	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	if _rug_mesh != null:
		MeshKit.set_surface_albedo_tex(_rug_mesh.material_override, ProcTextures.salon_rug(not is_past))
	if _win_glass_mat is ShaderMaterial:
		var wg_sm := _win_glass_mat as ShaderMaterial
		wg_sm.set_shader_parameter("timeline", timeline_blend)
		wg_sm.set_shader_parameter("brightness", lerpf(0.88, 0.84, timeline_blend))

	var win_target_rot := -1.15 if latch_open else 0.0
	_window_pane_pivot.rotation.y = lerpf(_window_pane_pivot.rotation.y, win_target_rot, clampf(5.0 * dt, 0.0, 1.0))
	_latch_mesh.rotation.x = 0.85 if latch_open else 0.0

	var pantry_rotted := (not is_past) and latch_open
	_grate_intact.visible = not pantry_rotted
	_grate_rotted.visible = pantry_rotted
	_damp_moss_patch.visible = pantry_rotted

	_pantry_key.visible = (not bool(state["has_kitchen_key"])) and (not unlocked)
	if _pantry_key.visible:
		_pantry_key.rotation.y = elapsed * 1.1

	var target_basket_y := 1.42 if both_jars else (1.76 if (jar1_drop or jar2_drop) else 2.02)
	_basket_y = lerpf(_basket_y, target_basket_y, clampf(4.2 * dt, 0.0, 1.0))
	_dumbwaiter_basket.position.y = _basket_y
	var rope_len := maxf(0.25, 3.44 - _basket_y)
	_dumbwaiter_rope.scale.y = rope_len / 1.4
	_dumbwaiter_rope.position.y = _basket_y + rope_len * 0.5

	if jar1_drop:
		_jar_1.position = _jar_1.position.lerp(Vector3(3.48, _basket_y + 0.02, -4.34), clampf(6.0 * dt, 0.0, 1.0))
	else:
		_jar_1.position = Vector3(2.42, 1.92, -4.44)

	if jar2_drop:
		_jar_2.position = _jar_2.position.lerp(Vector3(3.88, _basket_y + 0.02, -4.56), clampf(6.0 * dt, 0.0, 1.0))
	else:
		_jar_2.position = Vector3(2.56, 1.92, -4.78)

	_service_open_t = move_toward(_service_open_t, 1.0 if unlocked else 0.0, dt * 1.4)
	_service_window_pivot.rotation.y = -_service_open_t * 1.32
	_service_glow_mat.emission_energy_multiplier = _service_open_t * 0.72

	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	_stove_fire_mat.albedo_color = Color(0.84, 0.34, 0.10).lerp(Color(0.09, 0.09, 0.11), timeline_blend)
	_stove_fire_mat.emission_energy_multiplier = clampf(warm_f * (0.76 + sin(elapsed * 8.0) * 0.08), 0.0, 0.86)
	_stove_flame_mat.albedo_color = Color(0.96, 0.52 + 0.06 * sin(elapsed * 8.2), 0.16, warm_f * 0.84)
	for fi in range(_stove_flame_nodes.size()):
		var fn := _stove_flame_nodes[fi]
		fn.visible = warm_f > 0.02
		var fsx := clampf(0.95 + 0.10 * cos(elapsed * 7.4 + float(fi)), 0.85, 1.15)
		var fsy := clampf(0.98 + 0.12 * sin(elapsed * 8.2 + float(fi) * 1.3), 0.85, 1.15)
		fn.scale = Vector3(fsx, fsy, fsx)
	for i in range(_kettle_steam_nodes.size()):
		var sn := _kettle_steam_nodes[i]
		sn.visible = is_past
		if is_past:
			var cycle := fmod(elapsed * 0.55 + float(i) * 0.25, 1.0)
			sn.position = Vector3(-3.72 + sin(elapsed * 1.6 + float(i)) * 0.06, 1.24 + cycle * 1.15, -4.42)
			sn.scale = Vector3.ONE * (0.7 + cycle * 0.9)
	if _kettle_steam_particles != null:
		_kettle_steam_particles.emitting = is_past
