class_name Room3Kitchen
extends RoomBase

## Stanza 3: La Cucina (1956 Sol <-> 2056 Nyx)
## Enigma 100% fisico:
## 1) Sol sale sulla mensola a parete Ovest (con staffe di supporto reali) e apre il gancio della finestrella sopra la dispensa.
## 2) In 100 anni la pioggia/umidità marcisce la grata in ferro della dispensa, liberando la chiave d'ottone a terra per Nyx.
## 3) Sol sale sulla mensola delle conserve a Nord-Est e spinge 2 barattoli pesanti nel cestello del montavivande manuale.
## 4) Il peso dei barattoli abbassa il montavivande a mezza altezza, formando il ponte per Nyx verso la finestrella di servizio alta.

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
var _stove_fire_mat: StandardMaterial3D
var _skylight_pool_mat: StandardMaterial3D
var _basket_y: float = 2.02
var _service_open_t: float = 0.0


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.2, 0.0, 2.8)
	spawn_nyx = Vector3(2.2, 0.0, 2.8)
	exit_door_pos = Vector3(5.18, 2.08, -4.60)

	# Pavimento a piastrelle cotto caldo
	var tile_tex := ProcTextures.kitchen_tile()
	var floor_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.86, 0.78), 0.72, 0.04, tile_tex))
	floor_mat.uv1_scale = Vector3(5.5, 4.5, 1.0)
	MeshKit.box(self, Vector3(room_width, 0.24, room_depth), Vector3(0.0, -0.12, 0.0), floor_mat, Vector3.ZERO, false)

	# Pareti intonaco caldo anni '50 (Nord, Ovest, Est parziale)
	var wall_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.67), 0.86))
	var dado_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.62, 0.54), 0.74))
	MeshKit.box(self, Vector3(room_width, 4.4, 0.28), Vector3(0.0, 2.2, -5.2), wall_mat)
	MeshKit.box(self, Vector3(room_width, 1.35, 0.32), Vector3(0.0, 0.675, -5.18), dado_mat)
	MeshKit.box(self, Vector3(0.28, 4.4, room_depth), Vector3(-6.3, 2.2, 0.0), wall_mat)
	MeshKit.box(self, Vector3(0.32, 1.35, room_depth), Vector3(-6.28, 0.675, 0.0), dado_mat)
	MeshKit.box(self, Vector3(0.28, 4.4, 4.8), Vector3(6.3, 2.2, -2.8), wall_mat)

	# Materiali condivisi
	var oak := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.52, 0.34, 0.20), 0.64))
	var dark_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.20, 0.12), 0.66))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.18, 0.19, 0.21), 0.48, 0.72))
	var copper := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.42, 0.22), 0.26, 0.88))
	var brass := MeshKit.mat(Color(0.85, 0.68, 0.32), 0.26, 0.88)

	# 1. Grande tavolo da preparazione centrale + sgabello
	MeshKit.box(self, Vector3(2.76, 0.10, 1.38), Vector3(-2.25, 0.71, 1.05), oak)
	for lx in [-3.48, -1.02]:
		for lz in [0.46, 1.64]:
			MeshKit.box(self, Vector3(0.10, 0.66, 0.10), Vector3(lx, 0.33, lz), dark_wood)
	# Tagliere e pane sul tavolo
	MeshKit.box(self, Vector3(0.52, 0.03, 0.34), Vector3(-2.55, 0.775, 0.95), dark_wood)
	MeshKit.sphere(self, 0.14, Vector3(-2.55, 0.85, 0.95), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.56, 0.32), 0.88)), Vector3(1.4, 0.65, 0.9))

	# Sgabello accanto al tavolo (-0.52, 1.62, top=0.44)
	MeshKit.box(self, Vector3(0.80, 0.07, 0.80), Vector3(-0.52, 0.405, 1.62), oak)
	for slx in [-0.82, -0.22]:
		for slz in [1.32, 1.92]:
			MeshKit.box(self, Vector3(0.07, 0.37, 0.07), Vector3(slx, 0.185, slz), dark_wood)

	# 2. Cassapanca farina Sud-Ovest (-5.55, 2.55, top=0.74)
	MeshKit.box(self, Vector3(1.18, 0.74, 1.18), Vector3(-5.55, 0.37, 2.55), oak)
	MeshKit.box(self, Vector3(1.24, 0.07, 1.24), Vector3(-5.55, 0.72, 2.55), dark_wood)

	# 3. Mensole muro Ovest con staffe di supporto fisiche e asta pentole ancorata a parete
	MeshKit.box(self, Vector3(1.50, 0.09, 1.26), Vector3(-5.38, 1.195, 1.18), oak)
	for bz in [0.68, 1.68]:
		MeshKit.box(self, Vector3(0.95, 0.07, 0.07), Vector3(-5.70, 1.12, bz), iron)
		MeshKit.box(self, Vector3(0.07, 0.42, 0.07), Vector3(-6.14, 0.95, bz), iron)
		MeshKit.box(self, Vector3(0.66, 0.06, 0.06), Vector3(-5.88, 0.97, bz), iron, Vector3(0.0, 0.0, 0.58))

	MeshKit.box(self, Vector3(1.22, 0.09, 0.98), Vector3(-5.56, 1.575, 0.44), oak)
	for bz2 in [0.06, 0.82]:
		MeshKit.box(self, Vector3(0.84, 0.07, 0.07), Vector3(-5.76, 1.50, bz2), iron)
		MeshKit.box(self, Vector3(0.07, 0.36, 0.07), Vector3(-6.14, 1.36, bz2), iron)

	# Asta pentole di rame ancorata con due staffe reali al muro Ovest (mai sospesa)
	MeshKit.cyl(self, 0.022, 0.022, 1.48, Vector3(-5.82, 2.28, 1.12), iron, Vector3(PI * 0.5, 0.0, 0.0))
	for rbz in [0.46, 1.78]:
		MeshKit.box(self, Vector3(0.38, 0.06, 0.06), Vector3(-6.00, 2.28, rbz), iron)
		MeshKit.box(self, Vector3(0.06, 0.18, 0.10), Vector3(-6.15, 2.28, rbz), iron)
	for pz in [0.76, 1.12, 1.48]:
		MeshKit.cyl(self, 0.008, 0.008, 0.22, Vector3(-5.82, 2.16, pz), iron)
		MeshKit.cyl(self, 0.14, 0.14, 0.06, Vector3(-5.82, 1.98, pz), copper, Vector3(0.0, 0.0, PI * 0.5))

	# 4. Dispensa bassa Ovest con grata in ferro + piccola finestrella apribile sopra (-5.64, -0.44)
	MeshKit.box(self, Vector3(1.16, 0.09, 1.36), Vector3(-5.64, 1.895, -0.44), oak)
	for pside in [-1.08, 0.20]:
		MeshKit.box(self, Vector3(1.16, 1.88, 0.10), Vector3(-5.64, 0.94, pside), dark_wood)

	# Grata in ferro integra (1956 o se il gancio non è stato aperto)
	_grate_intact = Node3D.new()
	_grate_intact.position = Vector3(-5.08, 0.94, -0.44)
	add_child(_grate_intact)
	MeshKit.box(_grate_intact, Vector3(0.06, 1.84, 1.24), Vector3.ZERO, MeshKit.mat(Color(0.16, 0.17, 0.19, 0.0), 0.5), Vector3.ZERO, false).visible = false
	for gi in range(-4, 5):
		MeshKit.cyl(_grate_intact, 0.018, 0.018, 1.78, Vector3(0.0, 0.0, float(gi) * 0.13), iron)
	for gy in [-0.60, 0.0, 0.60]:
		MeshKit.box(_grate_intact, Vector3(0.05, 0.05, 1.20), Vector3(0.0, gy, 0.0), iron)

	# Grata arrugginita e spezzata (2056 dopo che Sol apre la finestrella)
	_grate_rotted = Node3D.new()
	_grate_rotted.position = Vector3(-5.08, 0.0, -0.44)
	add_child(_grate_rotted)
	var rust := MeshKit.mat(Color(0.36, 0.20, 0.12), 0.92, 0.42)
	MeshKit.cyl(_grate_rotted, 0.018, 0.018, 0.72, Vector3(0.0, 1.48, -0.45), rust, Vector3(0.18, 0.0, 0.12))
	MeshKit.cyl(_grate_rotted, 0.018, 0.018, 0.64, Vector3(0.0, 1.52, 0.42), rust, Vector3(-0.22, 0.0, -0.10))
	MeshKit.box(_grate_rotted, Vector3(0.06, 0.04, 0.85), Vector3(0.32, 0.03, 0.28), rust, Vector3(0.0, 0.42, 0.0))
	_grate_rotted.visible = false

	# Macchia di muschio umido nella dispensa (2056)
	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_texture = ProcTextures.soft_pool()
	moss_mat.albedo_color = Color(0.20, 0.34, 0.20, 0.82)
	moss_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	moss_mat.roughness = 0.95
	_damp_moss_patch = MeshKit.plane(self, Vector2(1.55, 1.65), Vector3(-5.48, 0.012, -0.44), moss_mat)
	_damp_moss_patch.visible = false

	# Finestrella apribile + gancio (-6.02, 2.02, -0.44)
	var win_frame := Node3D.new()
	win_frame.position = Vector3(-6.12, 2.52, -0.44)
	add_child(win_frame)
	MeshKit.box(win_frame, Vector3(0.14, 1.12, 1.12), Vector3.ZERO, dark_wood)
	_window_pane_pivot = Node3D.new()
	_window_pane_pivot.position = Vector3(0.06, 0.0, -0.50)
	win_frame.add_child(_window_pane_pivot)
	var glass := MeshKit.mat(Color(0.76, 0.86, 0.94), 0.12, 0.05, null, Color(0.65, 0.80, 0.95), 0.35)
	MeshKit.box(_window_pane_pivot, Vector3(0.05, 0.98, 0.98), Vector3(0.0, 0.0, 0.50), glass)
	_latch_mesh = Node3D.new()
	_latch_mesh.position = Vector3(-6.02, 2.05, -0.44)
	add_child(_latch_mesh)
	MeshKit.box(_latch_mesh, Vector3(0.12, 0.06, 0.24), Vector3.ZERO, brass)

	# Chiave d'ottone nascosta nella dispensa (-5.56, 0.08, -0.44)
	_pantry_key = MeshKit.build_key("brass", 1.25)
	_pantry_key.position = Vector3(-5.56, 0.08, -0.44)
	add_child(_pantry_key)

	# 5. Stufa in ghisa (-4.25, -4.48, top=0.94) + bollitore fumante nel 1956
	MeshKit.box(self, Vector3(1.78, 0.94, 1.08), Vector3(-4.25, 0.47, -4.48), iron)
	MeshKit.cyl(self, 0.12, 0.12, 3.2, Vector3(-4.82, 2.54, -4.78), iron)
	_stove_fire_mat = MeshKit.mat(Color(1.0, 0.46, 0.12), 0.3, 0.0, null, Color(1.0, 0.45, 0.10), 1.8)
	MeshKit.box(self, Vector3(0.56, 0.24, 0.06), Vector3(-4.25, 0.52, -3.93), _stove_fire_mat)
	# Bollitore di rame
	MeshKit.cyl(self, 0.15, 0.20, 0.24, Vector3(-3.95, 1.06, -4.42), copper)
	MeshKit.cyl(self, 0.03, 0.04, 0.18, Vector3(-3.76, 1.12, -4.42), copper, Vector3(0.0, 0.0, -0.75))
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.95, 0.95, 0.98, 0.28)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for si in range(4):
		var sm := MeshKit.sphere(self, 0.08 + float(si) * 0.02, Vector3(-3.72, 1.28 + float(si) * 0.26, -4.42), steam_mat)
		_kettle_steam_nodes.append(sm)

	# 6. Percorso di arrampicata Nord-Est verso le conserve + 2 barattoli pesanti
	MeshKit.box(self, Vector3(0.90, 0.46, 0.86), Vector3(0.62, 0.23, -3.48), oak)
	MeshKit.box(self, Vector3(2.12, 0.80, 1.16), Vector3(1.78, 0.40, -4.28), dark_wood)
	MeshKit.box(self, Vector3(2.18, 0.08, 1.22), Vector3(1.78, 0.78, -4.28), oak)
	MeshKit.box(self, Vector3(1.20, 0.09, 0.92), Vector3(0.88, 1.335, -4.62), oak)
	MeshKit.box(self, Vector3(1.40, 0.09, 0.94), Vector3(2.04, 1.875, -4.62), oak)
	# Staffe sotto le mensole Nord-Est
	for sx in [0.46, 1.30, 1.56, 2.52]:
		var sy := 1.24 if sx < 1.4 else 1.78
		MeshKit.box(self, Vector3(0.06, 0.34, 0.06), Vector3(sx, sy - 0.14, -5.04), iron)
		MeshKit.box(self, Vector3(0.06, 0.06, 0.62), Vector3(sx, sy, -4.74), iron)

	# 2 Barattoli pesanti di conserve sulla mensola
	var jar_glass := MeshKit.mat(Color(0.82, 0.36, 0.22), 0.18, 0.08)
	var lid_mat := MeshKit.mat(Color(0.74, 0.68, 0.56), 0.36, 0.65)
	_jar_1 = Node3D.new()
	_jar_1.position = Vector3(2.42, 1.92, -4.44)
	MeshKit.cyl(_jar_1, 0.13, 0.14, 0.32, Vector3(0, 0.16, 0), jar_glass)
	MeshKit.cyl(_jar_1, 0.12, 0.12, 0.05, Vector3(0, 0.34, 0), lid_mat)
	add_child(_jar_1)

	_jar_2 = Node3D.new()
	_jar_2.position = Vector3(2.56, 1.92, -4.78)
	MeshKit.cyl(_jar_2, 0.13, 0.14, 0.32, Vector3(0, 0.16, 0), jar_glass)
	MeshKit.cyl(_jar_2, 0.12, 0.12, 0.05, Vector3(0, 0.34, 0), lid_mat)
	add_child(_jar_2)

	# 7. Montavivande manuale incassato a muro (3.68, -4.44) + panca sotto (3.04, -3.62, top=0.74)
	MeshKit.box(self, Vector3(1.28, 0.74, 0.92), Vector3(3.04, 0.37, -3.62), oak)
	# Vano montavivande incassato
	MeshKit.box(self, Vector3(0.14, 3.6, 1.12), Vector3(2.98, 1.8, -4.54), dark_wood)
	MeshKit.box(self, Vector3(0.14, 3.6, 1.12), Vector3(4.38, 1.8, -4.54), dark_wood)
	MeshKit.box(self, Vector3(1.54, 0.18, 1.14), Vector3(3.68, 3.62, -4.54), dark_wood)
	MeshKit.cyl(self, 0.14, 0.14, 0.10, Vector3(3.68, 3.44, -4.44), iron, Vector3(PI * 0.5, 0.0, 0.0))

	_dumbwaiter_basket = Node3D.new()
	_dumbwaiter_basket.position = Vector3(3.68, _basket_y, -4.44)
	add_child(_dumbwaiter_basket)
	MeshKit.box(_dumbwaiter_basket, Vector3(1.22, 0.09, 1.00), Vector3(0.0, -0.045, 0.0), oak)
	MeshKit.box(_dumbwaiter_basket, Vector3(1.22, 0.24, 0.06), Vector3(0.0, 0.10, -0.47), dark_wood)
	MeshKit.box(_dumbwaiter_basket, Vector3(0.06, 0.24, 1.00), Vector3(-0.58, 0.10, 0.0), dark_wood)
	MeshKit.box(_dumbwaiter_basket, Vector3(0.06, 0.24, 1.00), Vector3(0.58, 0.10, 0.0), dark_wood)
	_dumbwaiter_rope = MeshKit.cyl(self, 0.022, 0.022, 1.4, Vector3(3.68, 2.75, -4.44), MeshKit.mat(Color(0.62, 0.52, 0.34), 0.92))

	# 8. Finestrella di servizio alta (uscita Stanza 3 -> Stanza 4) a (5.18, 2.08, -4.60)
	MeshKit.box(self, Vector3(1.32, 0.12, 1.02), Vector3(5.18, 2.02, -4.60), oak)
	MeshKit.box(self, Vector3(0.16, 1.42, 0.24), Vector3(4.54, 2.74, -5.02), dark_wood)
	MeshKit.box(self, Vector3(0.16, 1.42, 0.24), Vector3(5.82, 2.74, -5.02), dark_wood)
	MeshKit.box(self, Vector3(1.44, 0.16, 0.24), Vector3(5.18, 3.44, -5.02), dark_wood)
	_service_glow_mat = MeshKit.mat(Color(1.0, 0.88, 0.62), 0.2, 0.0, null, Color(1.0, 0.84, 0.54), 0.0)
	MeshKit.plane(self, Vector2(1.16, 1.24), Vector3(5.18, 2.74, -5.04), _service_glow_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_service_window_pivot = Node3D.new()
	_service_window_pivot.position = Vector3(4.62, 2.74, -4.96)
	add_child(_service_window_pivot)
	MeshKit.box(_service_window_pivot, Vector3(1.12, 1.22, 0.07), Vector3(0.56, 0.0, 0.0), dark_wood)
	MeshKit.sphere(_service_window_pivot, 0.045, Vector3(0.96, -0.05, 0.06), brass)

	# Luce morbida e sfumata del lucernario sul pavimento (2056, ZERO cerchi netti o croci dure)
	_skylight_pool_mat = StandardMaterial3D.new()
	_skylight_pool_mat.albedo_texture = ProcTextures.soft_pool()
	_skylight_pool_mat.albedo_color = Color(0.62, 0.76, 0.94, 0.0)
	_skylight_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_skylight_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(self, Vector2(5.4, 4.6), Vector3(0.4, 0.015, 0.2), _skylight_pool_mat)

	# Luci d'atmosfera
	var kitchen_lamp := OmniLight3D.new()
	kitchen_lamp.position = Vector3(-1.4, 3.5, 0.2)
	kitchen_lamp.light_color = Color(1.0, 0.78, 0.48)
	kitchen_lamp.omni_range = 10.5
	add_child(kitchen_lamp)
	warm_lights.append(kitchen_lamp)

	var stove_glow := OmniLight3D.new()
	stove_glow.position = Vector3(-4.2, 0.8, -3.5)
	stove_glow.light_color = Color(1.0, 0.48, 0.16)
	stove_glow.omni_range = 4.6
	add_child(stove_glow)
	warm_lights.append(stove_glow)

	var skylight := OmniLight3D.new()
	skylight.position = Vector3(0.4, 4.4, 0.2)
	skylight.light_color = Color(0.54, 0.72, 0.96)
	skylight.omni_range = 11.0
	add_child(skylight)
	moon_lights.append(skylight)

	_add_cobweb(Vector3(-5.8, 3.5, -4.8), 0.65)
	_add_cobweb(Vector3(5.8, 3.5, -4.8), -0.65)

	era_props = EraProps.new()
	era_props.build_for_room("room3", ageable_materials)
	add_child(era_props)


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
	# La grata in ferro blocca la dispensa nel 1956 o se Sol non ha aperto la finestrella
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

	# Finestrella dispensa + gancio
	var win_target_rot := -1.15 if latch_open else 0.0
	_window_pane_pivot.rotation.y = lerpf(_window_pane_pivot.rotation.y, win_target_rot, clampf(5.0 * dt, 0.0, 1.0))
	_latch_mesh.rotation.x = 0.85 if latch_open else 0.0

	# Grata intatta vs marcita dopo 100 anni di umidità
	var pantry_rotted := (not is_past) and latch_open
	_grate_intact.visible = not pantry_rotted
	_grate_rotted.visible = pantry_rotted
	_damp_moss_patch.visible = pantry_rotted

	# Chiave d'ottone visibile nella dispensa finché Nyx non la raccoglie
	_pantry_key.visible = (not bool(state["has_kitchen_key"])) and (not unlocked)
	if _pantry_key.visible:
		_pantry_key.rotation.y = elapsed * 1.1

	# Montavivande + barattoli che cadono nel cestello e lo abbassano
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

	# Finestrella di servizio alta (uscita)
	_service_open_t = move_toward(_service_open_t, 1.0 if unlocked else 0.0, dt * 1.4)
	_service_window_pivot.rotation.y = -_service_open_t * 1.32
	_service_glow_mat.emission_energy_multiplier = _service_open_t * 1.4

	# Stufa accesa + vapore bollitore nel 1956 (spenti nel 2056)
	var warm_f := maxf(0.0, 1.0 - timeline_blend * 1.2)
	_stove_fire_mat.emission_energy_multiplier = warm_f * (1.5 + sin(elapsed * 8.0) * 0.25)
	for i in range(_kettle_steam_nodes.size()):
		var sn := _kettle_steam_nodes[i]
		sn.visible = is_past
		if is_past:
			var cycle := fmod(elapsed * 0.55 + float(i) * 0.25, 1.0)
			sn.position = Vector3(-3.72 + sin(elapsed * 1.6 + float(i)) * 0.06, 1.24 + cycle * 1.15, -4.42)
			sn.scale = Vector3.ONE * (0.7 + cycle * 0.9)

	# Penombra sfumata del lucernario nel 2056
	var moon_f := smoothstep(0.18, 0.95, timeline_blend)
	_skylight_pool_mat.albedo_color.a = moon_f * 0.18
