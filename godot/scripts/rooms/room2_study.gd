class_name Room2Study
extends RoomBase

## Stanza 2: Lo Studio (1956 / 2056)
## Meccanismo 100% realistico a contrappeso:
## Sol (1956) graffia la corda di canapa alla base sinistra -> il contrappeso d'ottone trascina
## la scala dalla campata Centro a Destra -> Sol spinge il libro rosso ->
## Nyx (2056) sale su Sinistra via mensole imbarcate (quaderno), poi sale su Destra/Centro e libera il contrappeso!

const BAY_TOP_Y: float = 2.04
const BOOKCASE_Z: float = -4.55
const LADDER_X: Dictionary = {"left": -3.36, "center": 0.0, "right": 3.36}

var _wall_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
var _ladder_node: Node3D
var _counterweight_pulley: Node3D
var _tether_rope: Node3D
var _red_book_top: Node3D
var _red_book_floor: Node3D
var _sagging_shelves_2056: Node3D
var _folio_stack_1956: Node3D
var _snagged_cw_2056: Node3D
var _pendulum_pivot: Node3D
var _ladder_edge_mat: StandardMaterial3D
var _rug_mesh: MeshInstance3D
var _ladder_cur_x: float = 0.0


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-2.05, 0.0, 2.55)
	spawn_nyx = Vector3(2.35, 0.0, 2.55)
	exit_door_pos = Vector3(5.58, 0.0, -1.65)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	var floor_m := MeshKit.register_ageable(ageable_materials, ProcTextures.polyhaven_pbr_mat("herringbone_parquet", Color(0.42, 0.34, 0.27), 0.96, Vector3(4.0, 5.2, 1.0), 0.18, ProcTextures.parquet()))
	floor_m.roughness = 0.94
	floor_m.metallic = 0.0
	floor_m.metallic_specular = 0.04
	var walnut_tex := ProcTextures.wood_grain(Color(0.30, 0.19, 0.12), Color(0.18, 0.11, 0.07))
	var mahog_tex := ProcTextures.wood_grain(Color(0.24, 0.13, 0.09), Color(0.14, 0.07, 0.05))
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 0.84, 0.0, walnut_tex))
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.90, 0.86, 0.82), 0.82, 0.0, mahog_tex))
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.18, 0.11, 0.07), 0.88, 0.0))
	_wall_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.90, 0.85, 0.78), 0.92, 0.0, ProcTextures.wallpaper_1956(false)))
	_wall_mat.uv1_scale = Vector3(3.4, 2.1, 1.0)
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.60, 0.24), 0.26, 0.88))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.16, 0.18), 0.68, 0.55))
	var green_blotter := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.11, 0.26, 0.17), 0.90))
	var leather_seat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.fabric_weave(Color(0.34, 0.16, 0.12))))
	_lamp_shade_mat = MeshKit.mat(Color(0.18, 0.48, 0.28), 0.36, 0.04, null, Color(0.22, 0.62, 0.34), 0.68)
	_ladder_edge_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.38, 0.28), 0.82, 0.0))

	# Guscio architettonico a tutta altezza (6.8u, zero bordi tagliati o vuoto esterno)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, floor_m, walnut, _wall_mat, dark_trim, 1.24, 6.8, true, ageable_materials)

	# Finestra incassata Ovest dello Studio con tende, davanzale e fascio di luce sulla scrivania
	_add_window(Vector3(-hw + 0.02, 2.75, -1.25), PI * 0.5, 1.92, 2.20, {
		"curtains": true,
		"curtain_color": Color(0.24, 0.32, 0.28),
		"shaft_yaw_y": 0.22,
		"pool_dist": 4.05,
		"dust_amount": 42,
		"shaft_strength": 1.08,
	})

	_add_painting(Vector3(0.0, 3.25, -hd + 0.03), 0.0, Vector2(1.05, 0.72), 2, 0.14)
	_add_painting(Vector3(hw - 0.03, 2.55, 1.35), -PI * 0.5, Vector2(0.86, 0.68), 0, -0.16)
	_add_plaster_patch(Vector3(-2.6, 3.55, -hd + 0.03), 0.0, Vector2(1.15, 0.90))
	_add_plaster_patch(Vector3(3.4, 3.45, -hd + 0.03), 0.0, Vector2(1.05, 0.85))

	var rug_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.88, 0.84, 0.78), 0.95, 0.0, ProcTextures.salon_rug(false)))
	_rug_mesh = MeshKit.plane(self, Vector2(5.1, 4.0), Vector3(0.2, 0.018, 1.32), rug_m, Vector3(0.0, 0.022, 0.0))

	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, -1.65), -PI * 0.5)

	# 1. Libreria a 3 campate Poly Haven coerente + divisori architettonici + libri reali sui ripiani
	_add_contact_shadow(Vector2(10.7, 1.45), Vector3(0.0, 0.006, BOOKCASE_Z + 0.06), 0.56)
	for bcx in [-4.16, -2.62, -0.74, 0.74, 2.62, 4.16]:
		ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.48, BAY_TOP_Y, 1.02), Vector3(bcx, 0.0, BOOKCASE_Z), 0.0, ageable_materials)
		for sy in [0.18, 0.68, 1.18, 1.60]:
			ModelKit.place(self, "books", Vector3(0.42, 0.24, 0.32), Vector3(bcx - 0.32, sy, BOOKCASE_Z + 0.16), 0.0, ageable_materials, {}, true)
			ModelKit.place(self, "books", Vector3(0.42, 0.24, 0.32), Vector3(bcx + 0.28, sy, BOOKCASE_Z + 0.16), 0.12, ageable_materials, {}, true)
	MeshKit.box(self, Vector3(0.36, 2.58, 1.14), Vector3(-1.68, 1.29, BOOKCASE_Z + 0.02), walnut)
	MeshKit.box(self, Vector3(0.44, 0.09, 1.22), Vector3(-1.68, 2.60, BOOKCASE_Z + 0.02), dark_trim)
	MeshKit.box(self, Vector3(0.36, 2.58, 0.44), Vector3(1.68, 1.29, -4.88), walnut)
	MeshKit.box(self, Vector3(0.44, 0.09, 0.50), Vector3(1.68, 2.60, -4.88), dark_trim)

	# Binario d'ottone scorrevole + carrucola destra + contrappeso
	MeshKit.cyl(self, 0.028, 0.028, 9.6, Vector3(0.0, 1.98, -3.22), brass, Vector3(0, 0, PI * 0.5))
	MeshKit.cyl(self, 0.12, 0.12, 0.06, Vector3(4.78, 1.98, -3.22), brass, Vector3(PI * 0.5, 0, 0))
	_counterweight_pulley = Node3D.new()
	_counterweight_pulley.position = Vector3(4.78, 1.48, -3.22)
	add_child(_counterweight_pulley)
	MeshKit.cyl(_counterweight_pulley, 0.14, 0.16, 0.42, Vector3.ZERO, brass)

	# Scala di legno mobile
	_ladder_node = Node3D.new()
	_ladder_node.position = Vector3(0.0, 0.0, -3.58)
	add_child(_ladder_node)
	for lx in [-0.36, 0.36]:
		MeshKit.box(_ladder_node, Vector3(0.07, 2.25, 0.09), Vector3(lx, 1.08, 0), walnut, Vector3(-0.34, 0, 0))
	for step in range(5):
		var t := float(step) / 4.0
		MeshKit.box(_ladder_node, Vector3(0.74, 0.05, 0.16), Vector3(0, 0.32 + t * 1.42, 0.32 - t * 0.68), walnut)
		MeshKit.box(_ladder_node, Vector3(0.66, 0.012, 0.10), Vector3(0, 0.356 + t * 1.42, 0.32 - t * 0.68), _ladder_edge_mat)

	# Corda di canapa
	_tether_rope = Node3D.new()
	add_child(_tether_rope)
	var hemp := MeshKit.mat(Color(0.68, 0.56, 0.36), 0.94)
	MeshKit.cyl(_tether_rope, 0.022, 0.022, 1.35, Vector3(-0.68, 0.48, -3.16), hemp, Vector3(0, 0, PI * 0.5))
	MeshKit.sphere(_tether_rope, 0.06, Vector3(-1.35, 0.48, -3.16), brass)

	# Quaderno aperto su Sinistra (invecchia nel 2056 ricevendo tinta bluastra notturna)
	var nb_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.80, 0.74), 0.90, 0.0, ProcTextures.sheet_music(true)))
	MeshKit.box(self, Vector3(0.54, 0.03, 0.38), Vector3(-3.36, BAY_TOP_Y + 0.02, BOOKCASE_Z), nb_mat)

	# Pouf/panca di lettura Poly Haven a sinistra (-4.82, 0, -2.62, top 0.48)
	_add_contact_shadow(Vector2(1.05, 0.96), Vector3(-4.82, 0.006, -2.62), 0.40)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.88, 0.48, 0.78), Vector3(-4.82, 0.0, -2.62), 0.09, ageable_materials)

	# Gradini 2056 fisicamente ancorati a terra (cassa d'archivio crollata + mensola con staffe in ferro)
	# Allineati esattamente ai collider dinamici: (-4.52, -3.44, top_y=1.02) e (-4.22, -4.04, top_y=1.54)
	_sagging_shelves_2056 = Node3D.new()
	_sagging_shelves_2056.visible = false
	add_child(_sagging_shelves_2056)
	var crate_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.44, 0.34), 0.90, 0.0, walnut_tex))
	crate_wood.uv1_scale = Vector3(1.5, 1.5, 1.0)
	# Gradino 1: cassa d'archivio in legno scuro e ferro poggiata saldamente sul pavimento (y = 0.0..1.00)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.86, 0.92, 0.72), Vector3(-4.52, 0.46, -3.44), crate_wood, Vector3(0.0, 0.05, 0.0))
	MeshKit.box(_sagging_shelves_2056, Vector3(0.92, 0.075, 0.78), Vector3(-4.52, 0.96, -3.44), walnut, Vector3(0.02, 0.04, -0.02))
	for band_x in [-0.36, 0.36]:
		MeshKit.box(_sagging_shelves_2056, Vector3(0.045, 0.94, 0.74), Vector3(-4.52 + band_x, 0.47, -3.44), iron, Vector3(0.0, 0.05, 0.0), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.88, 0.045, 0.74), Vector3(-4.52, 0.12, -3.44), iron, Vector3(0.0, 0.05, 0.0), false)
	# Gradino 2: mensola staccata dalla libreria e sorretta da montanti inclinati poggiati sulla cassa (y = 0.96..1.52)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.92, 0.075, 0.78), Vector3(-4.22, 1.49, -4.04), walnut, Vector3(0.04, 0.0, -0.03))
	MeshKit.box(_sagging_shelves_2056, Vector3(0.06, 0.62, 0.06), Vector3(-4.56, 1.22, -3.72), dark_trim, Vector3(-0.34, 0.0, 0.14), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.06, 0.62, 0.06), Vector3(-3.98, 1.22, -3.72), dark_trim, Vector3(-0.34, 0.0, -0.10), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.05, 0.42, 0.56), Vector3(-4.58, 1.32, -4.22), iron, Vector3(0.0, 0.0, 0.0), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.05, 0.42, 0.56), Vector3(-3.86, 1.32, -4.22), iron, Vector3(0.0, 0.0, 0.0), false)

	# Pile di fascicoli 1956 (ben centrate sul bordo libreria)
	_folio_stack_1956 = Node3D.new()
	add_child(_folio_stack_1956)
	var folio_p := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.60, 0.54, 0.45), 0.94))
	MeshKit.box(_folio_stack_1956, Vector3(0.56, 0.16, 0.54), Vector3(1.68, BAY_TOP_Y + 0.08, -4.26), mahog)
	MeshKit.box(_folio_stack_1956, Vector3(0.52, 0.18, 0.50), Vector3(1.66, BAY_TOP_Y + 0.25, -4.24), folio_p, Vector3(0, 0.08, 0))
	MeshKit.box(_folio_stack_1956, Vector3(0.50, 0.16, 0.48), Vector3(1.70, BAY_TOP_Y + 0.42, -4.28), walnut, Vector3(0, -0.06, 0))

	# Libro rosso su Destra -> cade a terra
	var red_book_m := MeshKit.mat(Color(0.64, 0.14, 0.16), 0.78, 0.0, null, Color(0.28, 0.05, 0.05), 0.18)
	_red_book_top = Node3D.new()
	_red_book_top.position = Vector3(3.36, BAY_TOP_Y + 0.14, BOOKCASE_Z)
	add_child(_red_book_top)
	MeshKit.box(_red_book_top, Vector3(0.28, 0.28, 0.36), Vector3.ZERO, red_book_m)

	_red_book_floor = Node3D.new()
	_red_book_floor.position = Vector3(3.36, 0.06, -3.15)
	_red_book_floor.visible = false
	add_child(_red_book_floor)
	MeshKit.box(_red_book_floor, Vector3(0.34, 0.08, 0.28), Vector3.ZERO, red_book_m, Vector3(0, 0.42, 0))

	# Contrappeso incastrato 2056
	_snagged_cw_2056 = Node3D.new()
	_snagged_cw_2056.position = Vector3(0.0, BAY_TOP_Y + 0.18, BOOKCASE_Z)
	_snagged_cw_2056.visible = false
	add_child(_snagged_cw_2056)
	MeshKit.cyl(_snagged_cw_2056, 0.13, 0.15, 0.34, Vector3.ZERO, brass)

	# 2. Scrivania anni '50 Poly Haven (0.75 m reale) con sottomano verde, lettera, libri e lampada a olio vintage
	_add_contact_shadow(Vector2(2.45, 1.40), Vector3(0.2, 0.021, 1.25), 0.44)
	ModelKit.place_polyhaven(self, "WoodenTable_03", Vector3(2.16, 0.75, 1.04), Vector3(0.2, 0.0, 1.25), 0.07, ageable_materials)
	var desk := Node3D.new()
	desk.position = Vector3(0.2, 0.0, 1.25)
	add_child(desk)
	MeshKit.box(desk, Vector3(0.88, 0.014, 0.54), Vector3(0.08, 0.754, 0.06), green_blotter, Vector3.ZERO, false)
	var desk_letter_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.57, 0.48), 0.94))
	var desk_sheet_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.54, 0.46), 0.95))
	MeshKit.box(desk, Vector3(0.22, 0.012, 0.30), Vector3(0.18, 0.764, 0.04), desk_letter_m, Vector3(0, -0.14, 0), false)
	ModelKit.place(desk, "books", Vector3(0.28, 0.20, 0.22), Vector3(0.72, 0.75, -0.22), -0.35, ageable_materials, {}, true, false)
	ModelKit.place_polyhaven(desk, "vintage_oil_lamp", Vector3(0.24, 0.42, 0.24), Vector3(-0.74, 0.75, -0.20), 0.0, ageable_materials, true, false)
	var ink_mat := MeshKit.mat(Color(0.08, 0.10, 0.12), 0.52, 0.18)
	MeshKit.cyl(desk, 0.055, 0.050, 0.085, Vector3(-0.38, 0.795, 0.18), ink_mat, Vector3.ZERO, 12, false)
	MeshKit.cyl(desk, 0.006, 0.006, 0.28, Vector3(-0.26, 0.795, 0.22), MeshKit.mat(Color(0.48, 0.34, 0.16), 0.48), Vector3(0.0, 0.0, PI * 0.62), 8, false)
	for fi in range(4):
		MeshKit.box(desk, Vector3(0.48, 0.008, 0.34), Vector3(0.28 + float(fi) * 0.025, 0.774 - float(fi) * 0.004, 0.22), desk_sheet_m, Vector3(0.0, float(fi) * 0.11 - 0.16, 0.0), false)
	for bi in range(5):
		var bx := -3.15 + fmod(float(bi) * 0.37, 1.2)
		MeshKit.box(self, Vector3(0.38, 0.08, 0.24), Vector3(bx, 0.04 + float(bi) * 0.045, -3.72 + fmod(float(bi) * 0.31, 0.36)), MeshKit.mat([Color(0.38, 0.20, 0.14), Color(0.54, 0.48, 0.32), Color(0.22, 0.30, 0.26)][bi % 3], 0.92), Vector3(0.0, float(bi) * 0.24, 0.0), false)

	# 3. Sedia da studio Poly Haven proporzionata (schienale 0.92 m reale)
	_add_contact_shadow(Vector2(0.86, 0.82), Vector3(0.22, 0.021, 2.26), 0.40)
	ModelKit.place_polyhaven(self, "GreenChair_01", Vector3(0.68, 0.92, 0.64), Vector3(0.22, 0.0, 2.26), PI + 0.16, ageable_materials)

	# 4. Orologio a pendolo vintage Poly Haven a Ovest (2.38 m realistico accanto alla libreria)
	_add_contact_shadow(Vector2(0.86, 0.76), Vector3(-5.78, 0.006, 0.65), 0.44)
	ModelKit.place_polyhaven(self, "vintage_grandfather_clock_01", Vector3(0.68, 2.38, 0.48), Vector3(-5.78, 0.0, 0.65), PI * 0.5, ageable_materials, true)
	_pendulum_pivot = Node3D.new()
	_pendulum_pivot.position = Vector3(-5.43, 1.72, 0.65)
	add_child(_pendulum_pivot)

	# 5. Chiaroscuro scenografico 1956 (key lampada scrivania + rimbalzo centrale pesca-ambra) + 2056 (luna radente + rimbalzo pavimento)
	_add_warm_spot(Vector3(-0.35, 1.92, 1.05), Vector3(0.05, 0.0, 1.20), Color(1.0, 0.74, 0.38), 2.55, 6.4, 60.0, 1.50, true)
	_add_warm_light(Vector3(-0.52, 1.22, 1.06), Color(1.0, 0.72, 0.36), 1.60, 4.4, 1.50, false, 0.44)
	_add_warm_light(Vector3(0.20, 1.55, 0.65), Color(1.0, 0.74, 0.46), 0.62, 9.0, 1.45, false, 0.14)
	_add_lamp_halo(Vector3(-0.54, 1.04, 1.05), Color(0.96, 0.78, 0.44), 0.88, 0.18)

	_add_moon_spot(Vector3(-5.75, 3.35, -1.55), Vector3(0.15, 0.0, 0.55), Color(0.62, 0.79, 1.0), 1.96, 12.8, 56.0, 1.30, true)
	_add_moon_light(Vector3(-2.45, 0.85, -0.55), Color(0.43, 0.66, 0.94), 0.49, 9.5, 1.45, 0.24)

	_add_room_dust(Vector3(0.0, 1.9, 0.2), Vector3(3.8, 1.25, 2.8), 36)
	_add_dry_leaves_2056([
		Vector3(-4.55, 0.008, -1.55),
		Vector3(-3.85, 0.008, -0.95),
		Vector3(-5.25, 0.008, -2.05),
		Vector3(4.65, 0.008, -3.35),
		Vector3(-4.85, 0.008, 3.05),
	])

	# 6. Environmental Storytelling 1956 <-> Rovine Post-Apocalittiche 2056 (clustering perimetrale)
	_ensure_era_roots()
	# --- 1956: Studio caldo e abitato ---
	PostApocKit.add_book_stack(past_decor_root, Vector3(-5.18, 0.0, 2.15), 0.35, ageable_materials)
	PostApocKit.add_book_stack(past_decor_root, Vector3(4.82, 0.0, 2.75), -0.42, ageable_materials)
	PostApocKit.add_tea_set(past_decor_root, Vector3(0.82, 0.75, 0.96), -0.25, ageable_materials)
	PostApocKit.add_candlestick(past_decor_root, Vector3(1.02, 0.75, 1.48), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(5.20, 0.0, -1.65), PI * 0.5, Vector2(1.42, 0.68), Color(0.22, 0.24, 0.25), ageable_materials)
	PostApocKit.add_folded_throw(past_decor_root, Vector3(0.22, 0.44, 2.26), 0.16, Color(0.42, 0.30, 0.20), ageable_materials)
	ModelKit.place_polyhaven(past_decor_root, "potted_plant_04", Vector3(0.74, 1.16, 0.74), Vector3(5.25, 0.0, 3.45), 0.2, ageable_materials, true)

	# --- 2056: Natura raggruppata lungo i perimetri (finestra Ovest, base librerie, angoli; centro pulito) ---
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.45, 0.0, -4.05), 1.05, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.35, 0.0, 3.35), 1.02, false)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(5.25, 0.0, 3.45), -0.45)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(5.65, 0.0, 1.35), -PI * 0.5 + 0.15, Vector2(0.76, 0.58))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(4.35, 0.0, 3.15), -0.64)
	# Radici aderenti al battiscopa Ovest (mai dritte attraverso la pozzanghera)
	PostApocKit.add_creeping_root(future_ruin_root, [
		Vector3(-6.08, 0.32, -1.68),
		Vector3(-5.90, 0.044, -2.02),
		Vector3(-5.76, 0.034, -2.65),
		Vector3(-5.58, 0.024, -3.28),
		Vector3(-5.35, 0.018, -3.72),
	], 0.052, 0.016)
	_add_rain_puddle_2056(Vector3(-4.28, 0.0, -0.92), 1.05, 0.88, Vector2(-1.0, 0.0))
	_add_interactive_fern_2056(Vector3(-5.48, 0.0, -2.05), 1.02)
	_add_interactive_fern_2056(Vector3(-5.35, 0.0, -3.62), 0.92)
	_add_interactive_fern_2056(Vector3(4.92, 0.0, -3.55), 0.96)
	_add_interactive_fern_2056(Vector3(-4.95, 0.0, 3.15), 0.90)
	_add_interactive_fern_2056(Vector3(4.65, 0.0, 3.55), 0.88)
	_add_interactive_pages_2056(Vector3(-2.55, 0.0, -3.15), 6)
	_add_interactive_pages_2056(Vector3(2.95, 0.0, 2.55), 5)
	_add_hanging_vines_2056(Vector3(-3.15, 4.75, -4.88), 2.4, 1.15)
	_add_hanging_vines_2056(Vector3(3.15, 4.75, -4.88), 2.4, 1.10)
	_add_interactive_mushrooms_2056(Vector3(-5.28, 0.0, -3.72), 1.02)
	_add_interactive_mushrooms_2056(Vector3(5.48, 0.0, -3.65), 0.96)

	# --- Oggetti leggeri spingibili & azioni Zampa da gatto ---
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(-1.45, 0.0, 1.75), "past", Color(0.72, 0.52, 0.22))
	ambient_interactables.add_pushable_prop("book", Vector3(-2.85, 0.0, 0.45), "both", Color(0.46, 0.16, 0.18))
	ambient_interactables.add_pushable_prop("book", Vector3(2.65, 0.0, -1.45), "both", Color(0.20, 0.28, 0.42))
	ambient_interactables.add_pushable_prop("cup", Vector3(1.85, 0.0, 1.95), "future")
	ambient_interactables.add_pushable_prop("brick_shard", Vector3(4.45, 0.0, -3.55), "future")
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(0.20, 0.0, 1.32), 2.25, "both")
	ambient_interactables.add_paw_spot("scratch_chair", Vector3(0.22, 0.0, 2.26), 1.15, "both")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(-4.82, 0.0, -2.62), 1.25, "past")

	era_props = EraProps.new()
	era_props.build_for_room("room2", ageable_materials)
	add_child(era_props)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 0.0, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 1.68, "z": -4.16, "w": 1.82, "d": 0.74, "top_y": BAY_TOP_Y},
		{"x": 0.2, "z": 1.25, "w": 2.26, "d": 1.18, "top_y": 0.74},
		{"x": 0.22, "z": 2.26, "w": 0.86, "d": 0.82, "top_y": 0.46},
		{"x": -4.82, "z": -2.62, "w": 0.92, "d": 0.84, "top_y": 0.48},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var stop := String(state.get("ladder_stop", "center"))
	var lx := float(LADDER_X.get(stop, 0.0))
	var list: Array[Dictionary] = [
		{"x": lx, "z": -3.26, "w": 1.08, "d": 0.72, "top_y": 0.54},
		{"x": lx, "z": -3.58, "w": 1.08, "d": 0.72, "top_y": 1.08},
		{"x": lx, "z": -3.90, "w": 1.08, "d": 0.74, "top_y": 1.60},
	]
	if cat_id == "nyx":
		list.append({"x": -4.52, "z": -3.44, "w": 0.98, "d": 0.84, "top_y": 1.02})
		list.append({"x": -4.22, "z": -4.04, "w": 0.98, "d": 0.84, "top_y": 1.54})
	return list


func get_solid_colliders(cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = [
		{"x": 0.0, "z": BOOKCASE_Z - 0.08, "w": 10.4, "d": 0.96, "max_y": BAY_TOP_Y - 0.16},
		{"x": -1.68, "z": BOOKCASE_Z + 0.02, "w": 0.46, "d": 1.24, "max_y": 4.1},
		{"x": 1.68, "z": -4.88, "w": 0.44, "d": 0.44, "max_y": 4.1},
		{"x": 0.2, "z": 1.25, "w": 2.18, "d": 1.10, "max_y": 0.58},
		{"x": -5.78, "z": 0.65, "w": 0.72, "d": 0.58, "max_y": 2.65},
	]
	if cat_id == "sol":
		boxes.append({"x": 1.68, "z": -4.12, "w": 0.72, "d": 0.84, "max_y": 3.1})
	return boxes


func detect_surface(pos: Vector3, _cat_id: String, _state: Dictionary) -> String:
	if pos.y <= 0.06:
		if absf(pos.x - 0.2) < 2.52 and absf(pos.z - 1.32) < 2.0:
			return "carpet"
		return "parquet"
	if pos.y > BAY_TOP_Y - 0.14 and absf(pos.x - -3.36) < 0.65 and absf(pos.z - BOOKCASE_Z) < 0.56:
		return "paper"
	return "wood_furniture"


func update_room(state: Dictionary, timeline_blend: float, elapsed: float, dt: float, feedback: Dictionary) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	if _rug_mesh != null:
		MeshKit.set_surface_albedo_tex(_rug_mesh.material_override, ProcTextures.salon_rug(not is_past))
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	_lamp_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.80, 0.0, 0.84)

	var stop := String(state.get("ladder_stop", "center"))
	var target_x := float(LADDER_X.get(stop, 0.0))
	_ladder_cur_x = lerpf(_ladder_cur_x, target_x, clampf(dt * 3.8, 0.0, 1.0))
	_ladder_node.position.x = _ladder_cur_x
	_counterweight_pulley.position.y = lerpf(1.48, 0.42, clampf(_ladder_cur_x / 3.36, 0.0, 1.0))

	_tether_rope.visible = not bool(state["rope_cut"])
	_sagging_shelves_2056.visible = not is_past
	_folio_stack_1956.visible = is_past

	var book_dropped := bool(state["red_book_dropped"])
	_red_book_top.visible = not book_dropped
	_red_book_floor.visible = book_dropped

	_snagged_cw_2056.visible = (not is_past) and book_dropped and (not bool(state["counterweight_freed"]))

	# Highlight interattivo sottile sugli elementi puzzle della Stanza 2 quando il gatto e vicino
	var prox_id := String(feedback.get("proximity_id", ""))
	var pulse := 0.72 + 0.28 * sin(elapsed * 3.6)
	SceneryKit.set_subtree_hover_highlight(_tether_rope, 0.88 * pulse if prox_id == "study_rope" else 0.0)
	SceneryKit.set_subtree_hover_highlight(_red_book_top, 0.88 * pulse if prox_id == "study_red_book" else 0.0)
	SceneryKit.set_subtree_hover_highlight(_snagged_cw_2056, 0.88 * pulse if prox_id == "study_counterweight" else 0.0)
	_pendulum_pivot.rotation.x = sin(elapsed * 2.2) * 0.22 if is_past else 0.06
