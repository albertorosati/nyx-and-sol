class_name Room1Parlor
extends RoomBase

## Stanza 1: Il Salotto (1956 / 2056)
## Enigma 100% fisico: vaso col rampicante spinto sulla crepa -> rampicante secolare nel 2056 ->
## Nyx sale in cima alla libreria -> scatola cade e libera chiave ottone -> Sol taglia la corda del baule ->
## Nyx apre il baule e porta la chiave di ferro alla doppia porta Nord.

var _pot_intact: Node3D
var _pot_broken: Node3D
var _vine_2056: Node3D
var _box_top: Node3D
var _box_fallen: Node3D
var _brass_key_world: Node3D
var _chest_rope: Node3D
var _chest_lid_pivot: Node3D
var _iron_key_world: Node3D
var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _box_anim_t: float = 0.0
var _chest_open_t: float = 0.0


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.15, 0.0, 2.35)
	spawn_nyx = Vector3(1.95, 0.0, 2.35)
	exit_door_pos = Vector3(0.0, 0.0, -4.48)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	_floor_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.58, 0.39), 0.58, 0.04, ProcTextures.parquet()))
	_floor_mat.uv1_scale = Vector3(4.0, 3.4, 1.0)
	_wall_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.86, 0.78, 0.64), 0.90, 0.02, ProcTextures.wallpaper_1956(false)))
	_wall_mat.uv1_scale = Vector3(3.4, 1.4, 1.0)

	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.23, 0.14), 0.56))
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.30, 0.16, 0.10), 0.48))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.65, 0.28), 0.30, 0.85))
	var hemp := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.64, 0.42), 0.92))

	# Pavimento + basamento (top sotto y=0 per zero z-fighting)
	MeshKit.plane(self, Vector2(room_width, room_depth), Vector3.ZERO, _floor_mat)
	MeshKit.box(self, Vector3(room_width + 0.72, 0.36, room_depth + 0.72), Vector3(0, -0.21, 0), walnut)

	# Muri Nord e Ovest con boiserie + carta da parati + cordoli bassi Sud/Est
	MeshKit.box(self, Vector3(room_width + 0.6, 1.22, 0.36), Vector3(0, 0.61, -hd - 0.18), walnut)
	MeshKit.box(self, Vector3(room_width + 0.6, 2.93, 0.36), Vector3(0, 2.685, -hd - 0.18), _wall_mat)
	MeshKit.box(self, Vector3(0.36, 1.22, room_depth + 0.4), Vector3(-hw - 0.18, 0.61, 0), walnut)
	MeshKit.box(self, Vector3(0.36, 2.93, room_depth + 0.4), Vector3(-hw - 0.18, 2.685, 0), _wall_mat)
	MeshKit.box(self, Vector3(room_width + 0.72, 0.34, 0.36), Vector3(0, 0.17, hd + 0.18), walnut)
	MeshKit.box(self, Vector3(0.36, 0.34, room_depth + 0.5), Vector3(hw + 0.18, 0.17, 0), walnut)

	# Tappeto borgogna centrale
	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.92, 0.0, ProcTextures.salon_rug()))
	MeshKit.plane(self, Vector2(5.4, 4.4), Vector3(0.35, 0.015, 1.15), rug_mat)

	# Doppia porta d'uscita sul muro Nord
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(0.0, 0.0, -hd + 0.08), 0.0)

	# Libreria dritta e solida sul muro Ovest (-5.82, -1.42, top 2.04)
	var shelf := Node3D.new()
	shelf.position = Vector3(-5.82, 0.0, -1.42)
	add_child(shelf)
	MeshKit.box(shelf, Vector3(0.86, 2.04, 2.24), Vector3(0, 1.02, 0), mahog)
	var book_cols := [Color(0.54, 0.16, 0.20), Color(0.18, 0.34, 0.24), Color(0.18, 0.26, 0.42), Color(0.74, 0.56, 0.26)]
	for r in range(3):
		for b in range(7):
			var bm := MeshKit.register_ageable(ageable_materials, MeshKit.mat(book_cols[(r + b) % book_cols.size()], 0.78))
			MeshKit.box(shelf, Vector3(0.24, 0.36, 0.22), Vector3(0.34, 0.46 + r * 0.56, -0.84 + b * 0.28), bm)

	# Crepa umida alla base della libreria
	MeshKit.box(self, Vector3(0.36, 0.016, 0.55), Vector3(-5.56, 0.01, -0.82), MeshKit.mat(Color(0.12, 0.14, 0.12), 0.96))

	# Tavolino basso accanto alla libreria (-5.45, -0.18, top 0.56)
	var tbl := Node3D.new()
	tbl.position = Vector3(-5.45, 0.0, -0.18)
	add_child(tbl)
	MeshKit.box(tbl, Vector3(0.92, 0.08, 0.88), Vector3(0, 0.52, 0), walnut)
	for lx in [-0.36, 0.36]:
		for lz in [-0.34, 0.34]:
			MeshKit.cyl(tbl, 0.03, 0.025, 0.50, Vector3(lx, 0.25, lz), walnut)

	# Vaso di terracotta con giovane rampicante (integro -> rotto sulla crepa)
	var terra := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.34, 0.20), 0.72))
	var leaf_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.48, 0.24), 0.68))
	_pot_intact = Node3D.new()
	_pot_intact.position = Vector3(-5.45, 0.56, -0.18)
	add_child(_pot_intact)
	MeshKit.cyl(_pot_intact, 0.16, 0.11, 0.26, Vector3(0, 0.13, 0), terra)
	MeshKit.sphere(_pot_intact, 0.16, Vector3(0, 0.34, 0), leaf_m)
	MeshKit.sphere(_pot_intact, 0.12, Vector3(0.10, 0.28, 0.06), leaf_m)

	_pot_broken = Node3D.new()
	_pot_broken.position = Vector3(-5.54, 0.0, -0.78)
	_pot_broken.visible = false
	add_child(_pot_broken)
	MeshKit.box(_pot_broken, Vector3(0.18, 0.06, 0.14), Vector3(0.08, 0.03, 0.05), terra, Vector3(0.2, 0.5, 0.4))
	MeshKit.box(_pot_broken, Vector3(0.16, 0.05, 0.14), Vector3(-0.10, 0.03, -0.06), terra, Vector3(-0.3, -0.4, 0.2))
	MeshKit.cyl(_pot_broken, 0.24, 0.24, 0.02, Vector3(0, 0.012, 0), MeshKit.mat(Color(0.24, 0.17, 0.12), 0.96))

	# Pianta rampicante secolare nel 2056 (3 rami robusti scalabili sulla libreria!)
	_vine_2056 = Node3D.new()
	_vine_2056.visible = false
	add_child(_vine_2056)
	var bark := MeshKit.mat(Color(0.26, 0.22, 0.16), 0.92)
	var ivy := MeshKit.mat(Color(0.18, 0.36, 0.22), 0.82)
	MeshKit.cyl(_vine_2056, 0.11, 0.16, 2.2, Vector3(-5.30, 1.05, -1.10), bark, Vector3(0.16, 0, -0.14))
	for ledge in [Vector3(-5.12, 0.92, -0.82), Vector3(-5.08, 1.34, -1.36), Vector3(-5.10, 1.70, -1.88)]:
		MeshKit.box(_vine_2056, Vector3(0.76, 0.11, 0.64), ledge, bark)
		MeshKit.sphere(_vine_2056, 0.20, ledge + Vector3(0.24, 0.08, 0.18), ivy)
		MeshKit.sphere(_vine_2056, 0.18, ledge + Vector3(-0.20, 0.10, -0.18), ivy)

	# Scatola di legno in cima alla libreria -> cade e rivela chiave d'ottone
	_box_top = Node3D.new()
	_box_top.position = Vector3(-5.70, 2.04, -1.42)
	add_child(_box_top)
	MeshKit.box(_box_top, Vector3(0.46, 0.30, 0.40), Vector3(0, 0.15, 0), walnut)
	MeshKit.box(_box_top, Vector3(0.48, 0.05, 0.06), Vector3(0, 0.15, 0.20), brass)

	_box_fallen = Node3D.new()
	_box_fallen.position = Vector3(-4.25, 0.0, -1.16)
	_box_fallen.visible = false
	add_child(_box_fallen)
	MeshKit.box(_box_fallen, Vector3(0.42, 0.14, 0.36), Vector3(0, 0.07, 0), walnut, Vector3(0.15, 0.4, 0.12))
	MeshKit.box(_box_fallen, Vector3(0.36, 0.06, 0.32), Vector3(0.32, 0.03, 0.18), walnut, Vector3(0.0, -0.6, 0.18))

	_brass_key_world = MeshKit.build_key("brass", 1.35)
	_brass_key_world.position = Vector3(-3.62, 0.06, -0.92)
	_brass_key_world.visible = false
	add_child(_brass_key_world)

	# Baule antico centrale legato da corda di canapa (0.35, 1.15)
	var chest := Node3D.new()
	chest.position = Vector3(0.35, 0.0, 1.15)
	add_child(chest)
	MeshKit.box(chest, Vector3(1.26, 0.56, 0.76), Vector3(0, 0.28, 0), mahog)
	MeshKit.box(chest, Vector3(1.28, 0.06, 0.78), Vector3(0, 0.05, 0), brass)
	_chest_lid_pivot = Node3D.new()
	_chest_lid_pivot.position = Vector3(0, 0.56, -0.38)
	chest.add_child(_chest_lid_pivot)
	MeshKit.box(_chest_lid_pivot, Vector3(1.28, 0.16, 0.78), Vector3(0, 0.08, 0.38), walnut)

	_chest_rope = Node3D.new()
	chest.add_child(_chest_rope)
	for rx in [-0.36, 0.36]:
		MeshKit.box(_chest_rope, Vector3(0.055, 0.74, 0.82), Vector3(rx, 0.37, 0), hemp)

	_iron_key_world = MeshKit.build_key("iron", 1.35)
	_iron_key_world.position = Vector3(0.35, 0.62, 1.15)
	_iron_key_world.visible = false
	add_child(_iron_key_world)

	# Caminetto caldo e divano d'atmosfera sul lato Est-Nord
	var fp_stone := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.40, 0.36), 0.86))
	MeshKit.box(self, Vector3(2.2, 1.65, 0.62), Vector3(3.6, 0.825, -hd + 0.32), fp_stone)
	var fire_glow := MeshKit.mat(Color(1.0, 0.62, 0.24), 0.3, 0.0, null, Color(1.0, 0.52, 0.14), 1.4)
	MeshKit.sphere(self, 0.26, Vector3(3.6, 0.28, -hd + 0.45), fire_glow)

	# Luci calde 1956 e luce lunare 2056
	for lp in [Vector3(3.6, 1.2, -3.8), Vector3(-2.6, 2.6, -2.0), Vector3(0.5, 2.5, 2.4)]:
		var pl := OmniLight3D.new()
		pl.position = lp
		pl.light_color = Color(1.0, 0.74, 0.42)
		pl.omni_range = 10.5
		add_child(pl)
		warm_lights.append(pl)

	var ml := OmniLight3D.new()
	ml.position = Vector3(-1.5, 3.2, -1.8)
	ml.light_color = Color(0.55, 0.76, 1.0)
	ml.omni_range = 13.0
	add_child(ml)
	moon_lights.append(ml)

	_add_cobweb(Vector3(-hw + 0.65, 3.35, -hd + 0.65), PI * 0.25)
	_add_cobweb(Vector3(4.8, 3.35, -hd + 0.55), -0.35)

	era_props = EraProps.new()
	era_props.build_for_room("room1", ageable_materials)
	add_child(era_props)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -5.82, "z": -1.42, "w": 0.96, "d": 2.30, "top_y": 2.04},
		{"x": -5.45, "z": -0.18, "w": 0.98, "d": 0.94, "top_y": 0.56},
		{"x": 0.35, "z": 1.15, "w": 1.32, "d": 0.84, "top_y": 0.72},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	if cat_id == "nyx" and bool(state["water_spilled"]):
		return [
			{"x": -5.12, "z": -0.82, "w": 0.92, "d": 0.82, "top_y": 0.96},
			{"x": -5.08, "z": -1.36, "w": 0.92, "d": 0.82, "top_y": 1.38},
			{"x": -5.10, "z": -1.88, "w": 0.92, "d": 0.82, "top_y": 1.74},
		]
	return []


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return [
		{"x": -5.82, "z": -1.42, "w": 0.86, "d": 2.24, "max_y": 1.88},
		{"x": -5.45, "z": -0.18, "w": 0.88, "d": 0.84, "max_y": 0.44},
		{"x": 0.35, "z": 1.15, "w": 1.24, "d": 0.76, "max_y": 0.60},
		{"x": 3.6, "z": -4.85, "w": 2.2, "d": 0.66, "max_y": 1.65},
	]


func detect_surface(pos: Vector3, _cat_id: String, _state: Dictionary) -> String:
	if pos.y > 0.08:
		return "wood_furniture"
	if absf(pos.x - 0.35) < 2.65 and absf(pos.z - 1.15) < 2.15:
		return "carpet"
	return "parquet"


func update_room(state: Dictionary, timeline_blend: float, elapsed: float, dt: float, feedback: Dictionary) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	_wall_mat.albedo_texture = ProcTextures.wallpaper_1956(not is_past)

	var spilled := bool(state["water_spilled"])
	_pot_intact.visible = not spilled
	_pot_broken.visible = spilled
	_vine_2056.visible = (not is_past) and spilled

	var dropped := bool(state["wooden_box_dropped"])
	_box_top.visible = not dropped
	_box_fallen.visible = dropped
	if dropped:
		_box_anim_t = minf(1.0, _box_anim_t + dt * 2.6)
	else:
		_box_anim_t = 0.0

	_brass_key_world.visible = dropped and (not bool(state["has_chest_key"])) and (not bool(state["chest_opened"])) and (not is_past)
	_brass_key_world.rotation.y = elapsed * 1.4

	_chest_rope.visible = not bool(state["chest_rope_cut"])
	var opened := bool(state["chest_opened"])
	_chest_open_t = move_toward(_chest_open_t, 1.0 if opened else 0.0, dt * 2.2)
	_chest_lid_pivot.rotation.x = -_chest_open_t * 1.15
	_iron_key_world.visible = opened and (not bool(state["has_door_key"])) and (not bool(state["door_unlocked"])) and (not is_past)
	_iron_key_world.rotation.y = -elapsed * 1.6
