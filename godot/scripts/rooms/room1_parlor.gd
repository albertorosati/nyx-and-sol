class_name Room1Parlor
extends RoomBase

## Stanza 1: Il Salotto (1956 / 2056)
## Enigma 100% fisico: vaso col rampicante spinto sulla crepa -> rampicante secolare organico nel 2056 ->
## Nyx sale in cima alla libreria -> scatola cade e libera chiave ottone -> Sol taglia la corda del baule ->
## Nyx apre il baule e porta la chiave di ferro alla doppia porta Nord.

const POT_START_POS: Vector3 = Vector3(-5.45, 0.56, -0.18)
const POT_IMPACT_POS: Vector3 = Vector3(-5.54, 0.0, -0.78)
const BOX_START_POS: Vector3 = Vector3(-5.70, 2.04, -1.42)
const BOX_IMPACT_POS: Vector3 = Vector3(-4.25, 0.0, -1.16)
const BRASS_KEY_REST_POS: Vector3 = Vector3(-3.62, 0.06, -0.92)

var _pot_intact: Node3D
var _pot_broken: Node3D
var _vine_2056: Node3D
var _box_top: Node3D
var _box_fallen: Node3D
var _brass_key_world: Node3D
var _chest_rope: Node3D
var _chest_lid_pivot: Node3D
var _iron_key_world: Node3D
var _fire_group_1956: Node3D
var _ash_group_2056: Node3D
var _flame_nodes: Array[MeshInstance3D] = []
var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _brick_mat: StandardMaterial3D
var _ember_mat: StandardMaterial3D
var _flame_mat: StandardMaterial3D
var _vine_ledge_highlight_mat: StandardMaterial3D
var _fire_sparks: CPUParticles3D
var _radio_dial_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
var _rug_mesh: MeshInstance3D
var _box_anim_t: float = 0.0
var _chest_open_t: float = 0.0
var _state_initialized: bool = false
var _prev_water_spilled: bool = false
var _pot_falling: bool = false
var _pot_tween: Tween
var _prev_box_dropped: bool = false
var _box_falling: bool = false
var _box_tween: Tween
var _prev_rope_cut: bool = false
var _rope_snapping: bool = false
var _rope_tween: Tween
var _prev_chest_opened: bool = false
var _vine_grow_played: bool = false


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.15, 0.0, 2.35)
	spawn_nyx = Vector3(1.95, 0.0, 2.35)
	exit_door_pos = Vector3(0.0, 0.0, -4.48)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# Pavimento parquet a tavole larghe noce ricco (1956) e legno scuro ardesia (2056)
	_floor_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 0.90, 0.0, ProcTextures.parquet()))
	_floor_mat.uv1_scale = Vector3(2.8, 3.0, 1.0)
	_floor_mat.roughness = 0.90
	_floor_mat.metallic = 0.0
	_floor_mat.metallic_specular = 0.06
	_wall_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.96, 0.86, 0.72), 0.92, 0.0, ProcTextures.wallpaper_1956(false)))
	_wall_mat.uv1_scale = Vector3(3.2, 2.1, 1.0)

	var wood_walnut_tex := ProcTextures.wood_grain(Color(0.28, 0.17, 0.11), Color(0.16, 0.09, 0.06))
	var wood_mahog_tex := ProcTextures.wood_grain(Color(0.26, 0.14, 0.10), Color(0.16, 0.08, 0.05))
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.72), 0.84, 0.0, wood_walnut_tex))
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.82, 0.0, wood_mahog_tex))
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.12, 0.08), 0.88, 0.0))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.58, 0.24), 0.26, 0.86))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.15, 0.16), 0.68, 0.55))
	var hemp := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.56, 0.36), 0.94))
	var sofa_fabric := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.92, 0.0, ProcTextures.fabric_weave(Color(0.42, 0.17, 0.16))))
	var cushion_fabric := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.92, 0.0, ProcTextures.fabric_weave(Color(0.56, 0.44, 0.28))))

	# Guscio architettonico a tutta altezza (6.8u, pavimento esteso a Sud, zero bordi tagliati o vuoto esterno)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, _floor_mat, walnut, _wall_mat, dark_trim, 1.24, 6.8, true, ageable_materials)

	# Finestra incassata Nord-Ovest con davanzale, tende morbide, fascio volumetrico e pulviscolo
	_add_window(Vector3(-3.65, 2.75, -hd + 0.02), 0.0, 1.88, 2.18, {
		"curtains": true,
		"curtain_color": Color(0.66, 0.56, 0.44),
		"shaft_length": 6.4,
		"shaft_tilt_x": 0.52,
		"shaft_yaw_y": 0.20,
		"pool_dist": 3.45,
		"dust_count": 12,
		"shaft_strength": 1.15,
	})

	# Quadri incorniciati (dritti nel 1956, leggermente storti nel 2056) + chiazze d'intonaco scrostato 2056
	_add_painting(Vector3(1.75, 2.62, -hd + 0.03), 0.0, Vector2(0.86, 0.66), 0, -0.15)
	_add_painting(Vector3(-hw + 0.03, 2.75, 0.95), PI * 0.5, Vector2(0.82, 0.64), 1, 0.18)
	_add_painting(Vector3(hw - 0.03, 2.55, -2.35), -PI * 0.5, Vector2(0.76, 0.96), 2, -0.14)
	_add_plaster_patch(Vector3(-2.1, 3.65, -hd + 0.03), 0.0, Vector2(1.15, 0.95))
	_add_plaster_patch(Vector3(4.95, 3.35, -hd + 0.03), 0.0, Vector2(1.05, 0.88))
	_add_plaster_patch(Vector3(-hw + 0.03, 3.55, -2.85), PI * 0.5, Vector2(1.10, 0.92))

	# Tappeto persiano geometrico sobrio (y = +0.018 pulito sopra il parquet, zero z-fighting)
	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.90, 0.86, 0.82), 0.95, 0.0, ProcTextures.salon_rug(false)))
	_rug_mesh = MeshKit.plane(self, Vector2(5.4, 4.4), Vector3(0.35, 0.018, 1.15), rug_mat, Vector3(0.0, 0.025, 0.0))

	# Doppia porta d'uscita sul muro Nord
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(0.0, 0.0, -hd + 0.08), 0.0)

	# 1. Libreria Poly Haven sul muro Ovest (-5.82, -1.42, top 2.04, profondità realistica) + libri proporzionati
	_add_contact_shadow(Vector2(0.95, 2.45), Vector3(-5.82, 0.006, -1.42), 0.44)
	ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.12, 2.04, 0.44), Vector3(-5.94, 0.0, -1.98), PI * 0.5, ageable_materials)
	ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.12, 2.04, 0.44), Vector3(-5.94, 0.0, -0.86), PI * 0.5, ageable_materials)
	for shelf_y in [0.18, 0.68, 1.18, 1.62]:
		for book_z in [-2.22, -1.72, -1.14, -0.64]:
			ModelKit.place(self, "books", Vector3(0.28, 0.22, 0.22), Vector3(-5.86, shelf_y, book_z), PI * 0.5, ageable_materials, {}, true)

	# Crepa umida alla base della libreria (allineata al millimetro al punto di caduta del vaso e alle radici 2056)
	MeshKit.box(self, Vector3(0.40, 0.014, 0.58), Vector3(-5.54, 0.008, -0.78), MeshKit.mat(Color(0.10, 0.11, 0.10), 0.96), Vector3.ZERO, false)

	# 2. Tavolino basso Poly Haven accanto alla libreria (-5.45, -0.18, top 0.56)
	_add_contact_shadow(Vector2(1.06, 1.02), Vector3(-5.45, 0.006, -0.18), 0.40)
	ModelKit.place_polyhaven(self, "side_table_01", Vector3(0.76, 0.56, 0.72), Vector3(-5.45, 0.0, -0.18), PI * 0.5, ageable_materials)

	# Pianta in vaso di terracotta opaca -> caduta fisica animata sulla crepa quando spinta da Sol
	var terra := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.28, 0.18), 0.90))
	_pot_intact = Node3D.new()
	_pot_intact.position = POT_START_POS
	add_child(_pot_intact)
	ModelKit.place_polyhaven(_pot_intact, "potted_plant_04", Vector3(0.46, 0.56, 0.46), Vector3.ZERO, 0.4, ageable_materials, true)

	_pot_broken = Node3D.new()
	_pot_broken.position = POT_IMPACT_POS
	_pot_broken.visible = false
	add_child(_pot_broken)
	MeshKit.box(_pot_broken, Vector3(0.19, 0.065, 0.15), Vector3(0.10, 0.032, 0.06), terra, Vector3(0.22, 0.5, 0.4))
	MeshKit.box(_pot_broken, Vector3(0.17, 0.055, 0.14), Vector3(-0.11, 0.030, -0.06), terra, Vector3(-0.3, -0.4, 0.2))
	MeshKit.box(_pot_broken, Vector3(0.13, 0.045, 0.11), Vector3(0.02, 0.024, -0.14), terra, Vector3(0.18, 1.1, -0.24))
	MeshKit.cyl(_pot_broken, 0.28, 0.28, 0.022, Vector3(0, 0.012, 0), MeshKit.mat(Color(0.18, 0.13, 0.10), 0.96))
	var fallen_leaf_m := MeshKit.mat(Color(0.20, 0.34, 0.18), 0.90)
	MeshKit.box(_pot_broken, Vector3(0.18, 0.012, 0.10), Vector3(0.14, 0.024, -0.05), fallen_leaf_m, Vector3(0.1, 0.65, 0.08), false)
	MeshKit.box(_pot_broken, Vector3(0.16, 0.012, 0.09), Vector3(-0.12, 0.022, 0.09), fallen_leaf_m, Vector3(-0.08, -0.45, 0.12), false)

	# 3. Rampicante secolare organico del 2056 (zero abeti conici, rami sinuosi, radici sul parquet e fogliame fitto)
	_vine_2056 = Node3D.new()
	_vine_2056.visible = false
	add_child(_vine_2056)
	_build_organic_vine_2056(_vine_2056)

	# Scatola di legno GLB in cima alla libreria -> cade e rivela chiave d'ottone
	_box_top = Node3D.new()
	_box_top.position = Vector3(-5.70, 2.04, -1.42)
	add_child(_box_top)
	ModelKit.place(_box_top, "cardboardBoxClosed", Vector3(0.46, 0.32, 0.42), Vector3.ZERO, 0.18, ageable_materials, {"wood": walnut, "woodDark": dark_trim}, true)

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

	# 4. Baule antico centrale legato da corda di canapa (0.35, 1.15)
	var chest := Node3D.new()
	chest.position = Vector3(0.35, 0.0, 1.15)
	add_child(chest)
	_add_contact_shadow(Vector2(1.64, 1.16), Vector3(0.35, 0.021, 1.15), 0.46)
	MeshKit.box(chest, Vector3(1.26, 0.56, 0.76), Vector3(0, 0.28, 0), mahog)
	MeshKit.box(chest, Vector3(1.30, 0.06, 0.80), Vector3(0, 0.05, 0), iron)
	# Doghe smussate orizzontali sul fronte + borchie in ottone agli angoli + bocchetta serratura
	for slat_y in [0.18, 0.34, 0.48]:
		MeshKit.box(chest, Vector3(1.20, 0.014, 0.78), Vector3(0.0, slat_y, 0.0), dark_trim, Vector3.ZERO, false)
	for strap_x in [-0.54, 0.54]:
		MeshKit.box(chest, Vector3(0.075, 0.56, 0.79), Vector3(strap_x, 0.28, 0), iron)
		for riv_y in [0.14, 0.30, 0.46]:
			MeshKit.sphere(chest, 0.016, Vector3(strap_x, riv_y, 0.40), brass, Vector3.ONE, false)
	# Placca serratura sagomata e bocchetta scura
	MeshKit.box(chest, Vector3(0.16, 0.14, 0.04), Vector3(0, 0.47, 0.39), brass)
	MeshKit.box(chest, Vector3(0.024, 0.055, 0.048), Vector3(0, 0.46, 0.395), iron, Vector3.ZERO, false)
	# Maniglie laterali in ferro battuto
	for side_x in [-0.65, 0.65]:
		MeshKit.cyl(chest, 0.014, 0.014, 0.22, Vector3(side_x, 0.34, 0.0), iron, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	_chest_lid_pivot = Node3D.new()
	_chest_lid_pivot.position = Vector3(0, 0.56, -0.38)
	chest.add_child(_chest_lid_pivot)
	MeshKit.box(_chest_lid_pivot, Vector3(1.28, 0.14, 0.78), Vector3(0, 0.07, 0.38), walnut)
	MeshKit.box(_chest_lid_pivot, Vector3(1.22, 0.04, 0.68), Vector3(0, 0.145, 0.38), mahog, Vector3.ZERO, false)
	for strap_x in [-0.54, 0.54]:
		MeshKit.box(_chest_lid_pivot, Vector3(0.075, 0.17, 0.80), Vector3(strap_x, 0.08, 0.38), iron)
		MeshKit.sphere(_chest_lid_pivot, 0.016, Vector3(strap_x, 0.09, 0.79), brass, Vector3.ONE, false)

	_chest_rope = Node3D.new()
	chest.add_child(_chest_rope)
	for rx in [-0.36, 0.36]:
		MeshKit.box(_chest_rope, Vector3(0.055, 0.74, 0.82), Vector3(rx, 0.37, 0), hemp)

	_iron_key_world = MeshKit.build_key("iron", 1.35)
	_iron_key_world.position = Vector3(0.35, 0.62, 1.15)
	_iron_key_world.visible = false
	add_child(_iron_key_world)

	# 5. Camino reale in mattoni scuri: acceso nel 1956, COMPLETAMENTE SPENTO con cenere fredda e legna annerita nel 2056
	var fp := Node3D.new()
	fp.position = Vector3(3.6, 0.0, -hd + 0.34)
	add_child(fp)
	_add_contact_shadow(Vector2(2.75, 1.15), Vector3(3.6, 0.006, -hd + 0.52), 0.46)
	_brick_mat = MeshKit.register_ageable(ageable_materials, ProcTextures.polyhaven_pbr_mat("brick_wall_001", Color(0.92, 0.86, 0.80), 0.92, Vector3(1.6, 1.8, 1.0), 0.90, ProcTextures.brick_wall(false)))
	var soot_mat := MeshKit.mat(Color(0.07, 0.06, 0.06), 0.96)
	var hearth_stone := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.24, 0.22), 0.90))
	MeshKit.box(fp, Vector3(2.42, 0.09, 0.96), Vector3(0.0, 0.045, 0.16), hearth_stone)
	MeshKit.box(fp, Vector3(0.56, 1.48, 0.62), Vector3(-0.82, 0.78, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(0.56, 1.48, 0.62), Vector3(0.82, 0.78, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(1.12, 0.56, 0.62), Vector3(0.0, 1.24, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(1.10, 0.94, 0.12), Vector3(0.0, 0.52, -0.22), soot_mat)
	# Cappa che sale fino al soffitto (non finisce mai a mezz'aria!)
	MeshKit.box(fp, Vector3(1.62, 5.10, 0.44), Vector3(0.0, 4.15, -0.08), _brick_mat, Vector3.ZERO, false)
	MeshKit.box(fp, Vector3(2.46, 0.13, 0.78), Vector3(0.0, 1.58, 0.04), dark_trim)
	MeshKit.box(fp, Vector3(2.30, 0.07, 0.70), Vector3(0.0, 1.49, 0.02), walnut)
	# Mensole/mensoloni scolpiti sotto la mensola del camino + alari e sbarre in ferro battuto
	for corbel_x in [-0.94, 0.94]:
		MeshKit.box(fp, Vector3(0.14, 0.24, 0.20), Vector3(corbel_x, 1.36, 0.32), dark_trim, Vector3(0.22, 0.0, 0.0), false)
	for gx in [-0.34, 0.0, 0.34]:
		MeshKit.box(fp, Vector3(0.04, 0.05, 0.34), Vector3(gx, 0.16, 0.06), iron)
	MeshKit.box(fp, Vector3(0.84, 0.04, 0.04), Vector3(0.0, 0.14, 0.22), iron)
	for bar_x in [-0.38, -0.22, -0.06, 0.10, 0.26, 0.38]:
		MeshKit.cyl(fp, 0.011, 0.011, 0.22, Vector3(bar_x, 0.23, 0.22), iron, Vector3.ZERO, 6, false)
	for finial_x in [-0.40, 0.40]:
		MeshKit.sphere(fp, 0.028, Vector3(finial_x, 0.36, 0.22), brass, Vector3.ONE, false)

	# Fuliggine morbida sopra l'apertura del camino.
	var opening_soot_mat := MeshKit.mat(Color(0.075, 0.055, 0.045), 0.98)
	MeshKit.box(fp, Vector3(0.82, 0.035, 0.12), Vector3(0.0, 0.52, 0.10), opening_soot_mat, Vector3(0.0, 0.0, 0.04), false)

	# Legna sempre presente (annerita e spenta nel 2056)
	var log_mat := MeshKit.mat(Color(0.11, 0.09, 0.09), 0.97)
	MeshKit.cyl(fp, 0.065, 0.07, 0.58, Vector3(-0.04, 0.22, 0.04), log_mat, Vector3(0.12, 0.18, PI * 0.48))
	MeshKit.cyl(fp, 0.055, 0.065, 0.52, Vector3(0.08, 0.27, 0.00), log_mat, Vector3(-0.14, -0.26, PI * 0.44))

	# Gruppo fuoco 1956 (3-4 lingue stilizzate unshaded RGB <= 1.0, max 7 scintille leggere, spento nel 2056)
	_fire_group_1956 = Node3D.new()
	fp.add_child(_fire_group_1956)
	_ember_mat = MeshKit.mat(Color(0.86, 0.34, 0.10), 0.78, 0.0, null, Color(0.92, 0.38, 0.10), 0.85)
	MeshKit.cyl(_fire_group_1956, 0.34, 0.38, 0.04, Vector3(0.0, 0.13, 0.04), _ember_mat, Vector3.ZERO, 12)
	_flame_mat = StandardMaterial3D.new()
	_flame_mat.albedo_color = Color(0.96, 0.56, 0.16, 0.88)
	_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for fl_pos in [
		Vector3(-0.12, 0.33, 0.04),
		Vector3(-0.01, 0.39, 0.02),
		Vector3(0.11, 0.34, 0.05),
		Vector3(0.03, 0.31, 0.09),
	]:
		var fl := MeshKit.cyl(_fire_group_1956, 0.005, 0.058, 0.27, fl_pos, _flame_mat, Vector3.ZERO, 8)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_nodes.append(fl)

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(0.96, 0.60, 0.20, 0.85)
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_fire_sparks = CPUParticles3D.new()
	_fire_sparks.position = Vector3(0.0, 0.34, 0.04)
	_fire_sparks.amount = 9
	_fire_sparks.lifetime = 2.2
	_fire_sparks.speed_scale = 0.58
	_fire_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire_sparks.emission_box_extents = Vector3(0.18, 0.05, 0.10)
	_fire_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_fire_sparks.spread = 14.0
	_fire_sparks.gravity = Vector3(0.0, -0.04, 0.0)
	_fire_sparks.initial_velocity_min = 0.12
	_fire_sparks.initial_velocity_max = 0.24
	_fire_sparks.scale_amount_min = 0.75
	_fire_sparks.scale_amount_max = 1.20
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.024, 0.024)
	_fire_sparks.mesh = spark_mesh
	_fire_sparks.material_override = spark_mat
	_fire_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_sparks.emitting = true
	_fire_group_1956.add_child(_fire_sparks)

	# Gruppo cenere spenta 2056 (solo cenere grigio-fredda e tizzoni spenti)
	_ash_group_2056 = Node3D.new()
	_ash_group_2056.visible = false
	fp.add_child(_ash_group_2056)
	var ash_mat := MeshKit.mat(Color(0.24, 0.25, 0.28), 0.98)
	var char_mat := MeshKit.mat(Color(0.10, 0.10, 0.12), 0.98)
	MeshKit.cyl(_ash_group_2056, 0.42, 0.48, 0.05, Vector3(0.0, 0.115, 0.04), ash_mat, Vector3.ZERO, 14, false)
	for ap in [Vector3(-0.16, 0.15, 0.06), Vector3(0.02, 0.16, 0.03), Vector3(0.16, 0.14, 0.07)]:
		MeshKit.sphere(_ash_group_2056, 0.055, ap, char_mat, Vector3(1.2, 0.5, 0.9), false)

	# Radio a valvole anni '50 sulla mensola del camino + lampada a olio vintage Poly Haven
	_radio_dial_mat = MeshKit.mat(Color(0.90, 0.72, 0.36), 0.28, 0.0, null, Color(1.0, 0.74, 0.28), 0.75)
	ModelKit.place(fp, "radio", Vector3(0.58, 0.38, 0.28), Vector3(-0.46, 1.645, 0.08), 0.14, ageable_materials, {"wood": mahog, "metal": _radio_dial_mat, "metalMedium": brass}, true)
	ModelKit.place_polyhaven(fp, "vintage_oil_lamp", Vector3(0.24, 0.42, 0.24), Vector3(0.96, 1.645, 0.16), 0.0, ageable_materials, true)

	# 6. Cuccia morbida e ciotola di Sol vicino al tepore del camino (2.05, 0, -3.55)
	_add_contact_shadow(Vector2(0.95, 0.95), Vector3(2.05, 0.006, -3.55), 0.38)
	var bed_rim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.28, 0.18), 0.92))
	MeshKit.cyl(self, 0.42, 0.44, 0.11, Vector3(2.05, 0.055, -3.55), bed_rim, Vector3.ZERO, 16)
	MeshKit.cyl(self, 0.34, 0.34, 0.12, Vector3(2.05, 0.065, -3.55), cushion_fabric, Vector3.ZERO, 16)
	var bowl_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.56, 0.48), 0.68))
	MeshKit.cyl(self, 0.13, 0.15, 0.065, Vector3(1.42, 0.032, -3.35), bowl_mat, Vector3.ZERO, 14)

	# 7. Divano anni '50 Poly Haven sul lato Est (pulito, senza sfere/assi galleggianti)
	_add_contact_shadow(Vector2(1.48, 2.58), Vector3(4.72, 0.006, 1.25), 0.56)
	ModelKit.place_polyhaven(self, "sofa_02", Vector3(2.22, 0.86, 0.94), Vector3(4.72, 0.0, 1.25), -PI * 0.5 + 0.06, ageable_materials)

	# 8. Tavolino basso Poly Haven davanti al divano (0.44 m reale) con tazzina, giornale e libri ben poggiati
	_add_contact_shadow(Vector2(1.02, 1.58), Vector3(3.18, 0.006, 1.25), 0.52)
	ModelKit.place_polyhaven(self, "CoffeeTable_01", Vector3(1.28, 0.44, 0.72), Vector3(3.18, 0.0, 1.25), PI * 0.5 + 0.08, ageable_materials)
	var ctbl := Node3D.new()
	ctbl.position = Vector3(3.18, 0.0, 1.25)
	add_child(ctbl)
	var porcelain := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.74, 0.69, 0.62), 0.48))
	MeshKit.cyl(ctbl, 0.085, 0.065, 0.016, Vector3(0.10, 0.448, -0.28), porcelain, Vector3.ZERO, 12, false)
	MeshKit.cyl(ctbl, 0.052, 0.040, 0.062, Vector3(0.10, 0.484, -0.28), porcelain, Vector3.ZERO, 12, false)
	var paper_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.60, 0.55, 0.46), 0.94))
	MeshKit.box(ctbl, Vector3(0.26, 0.018, 0.34), Vector3(0.06, 0.449, 0.26), paper_m, Vector3(0, 0.22, 0), false)
	MeshKit.box(ctbl, Vector3(0.20, 0.006, 0.07), Vector3(0.06, 0.460, 0.18), MeshKit.mat(Color(0.18, 0.16, 0.15), 0.94), Vector3(0, 0.22, 0), false)
	var book_colors: Array[Color] = [Color(0.36, 0.19, 0.14), Color(0.50, 0.42, 0.28), Color(0.20, 0.26, 0.23)]
	for bi in range(3):
		var book_col: Color = book_colors[bi]
		MeshKit.box(ctbl, Vector3(0.28 - float(bi) * 0.022, 0.030, 0.22), Vector3(-0.12 + float(bi) * 0.018, 0.455 + float(bi) * 0.031, -0.06), MeshKit.register_ageable(ageable_materials, MeshKit.mat(book_col, 0.92)), Vector3(0.0, float(bi) * 0.16 - 0.10, 0.0), false)
	var shoe_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.16, 0.12), 0.95))
	MeshKit.box(self, Vector3(0.36, 0.11, 0.16), Vector3(3.92, 0.055, 2.16), shoe_mat, Vector3(0.0, 0.22, 0.0), false)
	MeshKit.box(self, Vector3(0.36, 0.11, 0.16), Vector3(4.26, 0.055, 2.24), shoe_mat, Vector3(0.0, -0.16, 0.0), false)
	# Cavo della piantana steso esattamente a terra (y = 0.012) verso il battiscopa Est
	var cord_mat := MeshKit.mat(Color(0.09, 0.09, 0.10), 0.96)
	MeshKit.cyl(self, 0.011, 0.011, 1.18, Vector3(5.54, 0.012, -0.65), cord_mat, Vector3(0.0, 0.0, PI * 0.5), 8)

	# 9. Piantana d'angolo vicino al divano (1.88 m reale, paralume caldo traslucido RGB <= 0.85)
	_add_contact_shadow(Vector2(0.70, 0.70), Vector3(4.95, 0.006, -0.65), 0.48)
	_lamp_shade_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.68, 0.46), 0.86, 0.0, null, Color(0.84, 0.58, 0.26), 0.68))
	ModelKit.place(self, "lampRoundFloor", Vector3(0.56, 1.88, 0.56), Vector3(4.95, 0.0, -0.65), 0.0, ageable_materials, {"metal": brass, "lamp": _lamp_shade_mat}, true)

	# 10. Chiaroscuro scenografico 1956 (key camino con tremolio lento +/-8% + wall-wash + lampada) + 2056 (luna + finestra/funghi)
	_add_warm_spot(Vector3(3.60, 0.98, -4.12), Vector3(2.15, 0.0, -0.65), Color(1.0, 0.56, 0.20), 2.65, 6.8, 62.0, 1.50, true, true)
	_add_warm_light(Vector3(3.60, 0.78, -3.72), Color(1.0, 0.58, 0.22), 1.65, 4.4, 1.50, false, 0.45, true)
	_add_warm_light(Vector3(3.60, 2.45, -4.25), Color(1.0, 0.62, 0.26), 1.25, 6.4, 1.48, false, 0.12, true)
	_add_warm_light(Vector3(4.78, 1.72, -0.62), Color(1.0, 0.74, 0.38), 2.15, 5.0, 1.50, false, 0.42)
	_add_warm_light(Vector3(-2.65, 2.45, -4.05), Color(0.98, 0.74, 0.42), 0.92, 6.4, 1.48, false, 0.12)
	_add_warm_light(Vector3(0.35, 1.45, 0.85), Color(1.0, 0.74, 0.46), 0.64, 9.0, 1.45, false, 0.14)
	_add_lamp_halo(Vector3(3.60, 0.48, -4.58), Color(0.96, 0.58, 0.22), 1.05, 0.18)
	_add_lamp_halo(Vector3(4.95, 1.66, -0.65), Color(0.96, 0.78, 0.44), 0.92, 0.17)
	_add_lamp_halo(Vector3(4.56, 1.88, -4.70), Color(0.96, 0.70, 0.32), 0.56, 0.14)

	_add_moon_spot(Vector3(-3.35, 3.35, -4.65), Vector3(-0.65, 0.0, 0.75), Color(0.64, 0.80, 0.98), 1.92, 12.6, 54.0, 1.30, true)
	_add_moon_light(Vector3(-3.65, 2.65, -4.35), Color(0.46, 0.66, 0.94), 0.58, 6.4, 1.45, 0.12)
	_add_moon_light(Vector3(-2.95, 0.85, -1.85), Color(0.44, 0.58, 0.78), 0.26, 9.0, 1.50, 0.18)
	_add_moon_light(Vector3(-5.25, 0.95, -4.15), Color(0.24, 0.78, 0.62), 0.36, 4.4, 1.55, 0.10)
	_add_moon_light(Vector3(-5.10, 1.05, -0.95), Color(0.24, 0.78, 0.64), 0.32, 3.8, 1.58, 0.10)
	_add_moon_light(Vector3(5.25, 0.95, -3.35), Color(0.24, 0.78, 0.62), 0.34, 4.2, 1.55, 0.10)

	_add_room_dust(Vector3(0.3, 1.9, 0.4), Vector3(3.8, 1.25, 2.8), 36)
	_add_dry_leaves_2056([
		Vector3(-3.85, 0.008, -3.85),
		Vector3(-3.12, 0.008, -3.52),
		Vector3(-4.52, 0.008, -2.98),
		Vector3(2.85, 0.008, -3.45),
		Vector3(4.65, 0.008, -3.65),
	])

	# 11. Environmental Storytelling 1956 <-> Rovine Post-Apocalittiche 2056 (clustering perimetrale)
	_ensure_era_roots()
	# --- 1956: Casa calda e abitata ---
	PostApocKit.add_firewood_and_poker(past_decor_root, Vector3(5.15, 0.0, -4.15), -0.35, ageable_materials)
	PostApocKit.add_book_stack(past_decor_root, Vector3(-4.85, 0.0, -2.55), 0.28, ageable_materials)
	PostApocKit.add_tea_set(past_decor_root, Vector3(3.18, 0.44, 0.92), 0.18, ageable_materials)
	PostApocKit.add_candlestick(past_decor_root, Vector3(2.95, 1.65, -4.38), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(0.0, 0.0, -4.12), 0.0, Vector2(1.48, 0.72), Color(0.28, 0.22, 0.19), ageable_materials)
	PostApocKit.add_folded_throw(past_decor_root, Vector3(4.56, 0.43, 1.76), 0.18, Color(0.46, 0.32, 0.22), ageable_materials)
	ModelKit.place_polyhaven(past_decor_root, "potted_plant_04", Vector3(0.76, 1.18, 0.76), Vector3(5.32, 0.0, 3.45), 0.4, ageable_materials, true)

	# --- 2056: Natura raggruppata lungo i perimetri (camino, finestra, angoli; centro pulito) ---
	PostApocKit.add_ash_wood_2056(future_ruin_root, Vector3(5.15, 0.0, -4.15), -0.35)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(3.45, 0.0, -3.72), 1.12, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.45, 0.0, -4.35), 0.95, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.35, 0.0, 3.45), 1.02, false)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(5.32, 0.0, 3.45), 0.65)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(1.55, 0.0, -4.85), 0.14, Vector2(0.74, 0.56))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(-4.58, 0.0, 3.35), 0.52)
	# Usura 2056: tazzina sbeccata caduta e libro semi-aperto accanto al tavolino da salotto
	var chipped_porc := MeshKit.mat(Color(0.56, 0.56, 0.58), 0.88)
	MeshKit.cyl(future_ruin_root, 0.044, 0.034, 0.054, Vector3(2.86, 0.036, 1.42), chipped_porc, Vector3(0.0, 0.42, PI * 0.46), 10, false)
	MeshKit.box(future_ruin_root, Vector3(0.28, 0.032, 0.22), Vector3(2.62, 0.016, 0.68), walnut, Vector3(0.0, 0.58, 0.06), false)
	# Radici aderenti al battiscopa Nord-Ovest (mai dritte attraverso la pozzanghera)
	PostApocKit.add_creeping_root(future_ruin_root, [
		Vector3(-4.42, 0.26, -5.06),
		Vector3(-4.72, 0.044, -4.78),
		Vector3(-5.38, 0.034, -4.46),
		Vector3(-5.88, 0.024, -3.72),
		Vector3(-5.96, 0.018, -2.92),
	], 0.052, 0.016)
	_add_rain_puddle_2056(Vector3(-3.35, 0.0, -3.45), 1.08, 0.84, Vector2(-0.18, -0.98))
	_add_interactive_fern_2056(Vector3(-4.72, 0.0, -4.55), 1.04)
	_add_interactive_fern_2056(Vector3(-2.35, 0.0, -4.65), 0.90)
	_add_interactive_fern_2056(Vector3(4.92, 0.0, -3.78), 0.96)
	_add_interactive_fern_2056(Vector3(-5.25, 0.0, 2.75), 0.92)
	_add_interactive_fern_2056(Vector3(4.75, 0.0, 3.65), 0.88)
	_add_interactive_pages_2056(Vector3(-4.65, 0.0, -2.42), 5)
	_add_interactive_pages_2056(Vector3(3.15, 0.0, 3.05), 4)
	_add_hanging_vines_2056(Vector3(-3.35, 4.75, -4.88), 2.2, 1.22)
	_add_hanging_vines_2056(Vector3(3.45, 4.75, -4.88), 2.4, 1.08)
	_add_interactive_mushrooms_2056(Vector3(-5.48, 0.0, -4.35), 1.08)
	_add_interactive_mushrooms_2056(Vector3(5.48, 0.0, -3.35), 0.96)

	# --- Oggetti leggeri spingibili & azioni Zampa da gatto ---
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(-0.72, 0.0, 2.15), "past", Color(0.76, 0.28, 0.22))
	ambient_interactables.add_pushable_prop("book", Vector3(-3.25, 0.0, 1.55), "both", Color(0.24, 0.34, 0.26))
	ambient_interactables.add_pushable_prop("cup", Vector3(2.45, 0.0, 2.15), "future")
	ambient_interactables.add_pushable_prop("brick_shard", Vector3(2.65, 0.0, -2.55), "future")
	ambient_interactables.add_pushable_prop("pot_shard", Vector3(4.65, 0.0, 3.05), "future")
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(0.35, 0.0, 1.15), 2.25, "both")
	ambient_interactables.add_paw_spot("scratch_chair", Vector3(4.30, 0.0, 1.25), 1.45, "both")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(2.05, 0.0, -3.55), 1.25, "past")
	ambient_interactables.add_paw_spot("cozy_hearth", Vector3(3.60, 0.0, -3.65), 1.55, "past")

	era_props = EraProps.new()
	era_props.build_for_room("room1", ageable_materials)
	add_child(era_props)

	# Signifier discreti sui soli oggetti attivi dell'enigma (si spengono a passo completato)
	_register_puzzle_signifier("water_pitcher", _pot_intact, Vector3(0.0, 0.46, 0.0), "past")
	_register_puzzle_signifier("chest_rope", _chest_rope, Vector3(0.0, 0.72, 0.0), "past")
	_register_puzzle_signifier("wooden_box", _box_top, Vector3(0.0, 0.34, 0.0), "future")
	_register_puzzle_signifier("brass_key_pickup", _brass_key_world, Vector3(0.0, 0.18, 0.0), "future")
	_register_puzzle_signifier("chest_unlock", _chest_lid_pivot, Vector3(0.0, 0.22, 0.42), "future")
	_register_puzzle_signifier("door_key_pickup", _iron_key_world, Vector3(0.0, 0.20, 0.0), "future")
	_register_puzzle_signifier("parlor_door_unlock", exit_door_rig.get("root") as Node3D, Vector3(0.0, 1.15, 0.26), "future")


func _build_organic_vine_2056(root: Node3D) -> void:
	# Corteccia umida scura (zero rami grigi spigolosi!) + muschio petrolio e funghi a mensola bioluminescenti
	var bark_tex := ProcTextures.wood_grain(Color(0.20, 0.14, 0.10), Color(0.09, 0.07, 0.05))
	var bark := MeshKit.mat(Color(0.42, 0.36, 0.30), 0.94, 0.0, bark_tex)
	var bark_dark := MeshKit.mat(Color(0.14, 0.11, 0.09), 0.96)
	var bark_moss := MeshKit.mat(Color(0.09, 0.16, 0.13), 0.95)
	var shelf_cap_dark := MeshKit.mat(Color(0.10, 0.15, 0.12), 0.88)
	var shelf_cap_mid := MeshKit.mat(Color(0.13, 0.21, 0.17), 0.86)
	_vine_ledge_highlight_mat = MeshKit.mat(Color(0.14, 0.28, 0.24), 0.84, 0.0, null, Color(0.22, 0.64, 0.56), 0.0)
	var cap_glow := MeshKit.mat(Color(0.18, 0.42, 0.36), 0.76, 0.0, null, Color(0.24, 0.72, 0.62), 0.42)
	var stem_glow := MeshKit.mat(Color(0.28, 0.34, 0.30), 0.88)
	var foliage_mats: Array[StandardMaterial3D] = [
		MeshKit.mat(Color(0.065, 0.138, 0.118), 0.92), # Verde petrolio scuro
		MeshKit.mat(Color(0.088, 0.172, 0.146), 0.91), # Muschio salvia notturno
		MeshKit.mat(Color(0.058, 0.120, 0.110), 0.94), # Edera scura umida
		MeshKit.mat(Color(0.105, 0.188, 0.160), 0.90), # Muschio fogliare compatto
	]

	# 1. Ceppo muschiato scuro e radici morbide aderenti alla base della libreria (-5.54, 0.0, -0.82)
	MeshKit.sphere(root, 0.26, Vector3(-5.54, 0.06, -0.82), bark_moss, Vector3(1.32, 0.42, 1.24))
	MeshKit.sphere(root, 0.18, Vector3(-5.42, 0.04, -0.96), bark_dark, Vector3(1.18, 0.34, 1.12))
	_add_vine_curve(root, [
		Vector3(-5.56, 0.05, -0.80),
		Vector3(-5.30, 0.036, -0.70),
		Vector3(-5.00, 0.022, -0.58),
		Vector3(-4.68, 0.014, -0.44),
	], 0.085, 0.018, bark)
	_add_vine_curve(root, [
		Vector3(-5.54, 0.04, -0.84),
		Vector3(-5.26, 0.030, -1.16),
		Vector3(-4.92, 0.020, -1.48),
		Vector3(-4.58, 0.014, -1.72),
	], 0.076, 0.016, bark_moss)
	_add_vine_curve(root, [
		Vector3(-5.56, 0.035, -0.88),
		Vector3(-5.34, 0.026, -1.56),
		Vector3(-5.08, 0.018, -2.08),
		Vector3(-4.84, 0.014, -2.42),
	], 0.066, 0.015, bark_dark)

	# Piccoli funghi luminosi raccolti alla base della libreria
	var base_mushrooms: Array[Dictionary] = [
		{"pos": Vector3(-5.26, 0.0, -0.66), "h": 0.11, "r": 0.052},
		{"pos": Vector3(-5.16, 0.0, -0.74), "h": 0.08, "r": 0.038},
		{"pos": Vector3(-5.34, 0.0, -1.04), "h": 0.12, "r": 0.056},
		{"pos": Vector3(-5.22, 0.0, -1.12), "h": 0.07, "r": 0.034},
		{"pos": Vector3(-5.42, 0.0, -0.58), "h": 0.09, "r": 0.042},
	]
	for bm in base_mushrooms:
		var bp: Vector3 = bm["pos"] as Vector3
		var bh: float = float(bm["h"])
		var br: float = float(bm["r"])
		MeshKit.cyl(root, br * 0.24, br * 0.34, bh, bp + Vector3(0.0, bh * 0.5, 0.0), stem_glow, Vector3.ZERO, 8, false)
		MeshKit.sphere(root, br, bp + Vector3(0.0, bh, 0.0), cap_glow, Vector3(1.22, 0.54, 1.18))

	# 2. Tralci fluidi e avvolgenti ben aderenti al fianco della libreria e al muro Ovest (curva Catmull-Rom)
	var main_trunk_1: Array[Vector3] = [
		Vector3(-5.56, 0.02, -0.82),
		Vector3(-5.44, 0.48, -0.78),
		Vector3(-5.32, 0.92, -0.86),
		Vector3(-5.30, 1.34, -1.34),
		Vector3(-5.32, 1.72, -1.86),
		Vector3(-5.56, 2.06, -2.24),
		Vector3(-5.96, 2.48, -2.68),
		Vector3(-6.12, 3.04, -3.48),
		Vector3(-6.12, 3.58, -4.42),
		Vector3(-5.56, 3.86, -5.06),
		Vector3(-4.72, 3.76, -5.06),
	]
	_add_vine_curve(root, main_trunk_1, 0.132, 0.034, bark)

	var main_trunk_2: Array[Vector3] = [
		Vector3(-5.50, 0.04, -0.88),
		Vector3(-5.36, 0.52, -1.04),
		Vector3(-5.26, 0.94, -0.92),
		Vector3(-5.24, 1.38, -1.42),
		Vector3(-5.38, 1.78, -1.96),
		Vector3(-5.80, 2.10, -1.72),
		Vector3(-6.12, 2.72, -1.26),
		Vector3(-6.14, 3.38, -1.88),
		Vector3(-6.14, 3.96, -2.85),
	]
	_add_vine_curve(root, main_trunk_2, 0.112, 0.028, bark_moss)

	# Tralcio scuro intrecciato lungo il fianco libreria + parete Ovest
	var wall_runner: Array[Vector3] = [
		Vector3(-5.54, 2.06, -2.20),
		Vector3(-5.94, 2.22, -2.90),
		Vector3(-6.14, 2.54, -3.86),
		Vector3(-6.10, 2.94, -4.92),
		Vector3(-5.34, 3.12, -5.06),
		Vector3(-4.64, 2.82, -5.06),
		Vector3(-4.28, 2.34, -5.06),
	]
	_add_vine_curve(root, wall_runner, 0.072, 0.022, bark_dark)

	var lower_wrap: Array[Vector3] = [
		Vector3(-5.44, 0.44, -0.76),
		Vector3(-5.38, 0.74, -0.52),
		Vector3(-5.56, 1.14, -0.46),
		Vector3(-5.86, 1.66, -0.52),
		Vector3(-5.98, 2.08, -0.76),
		Vector3(-5.78, 2.08, -1.36),
	]
	_add_vine_curve(root, lower_wrap, 0.068, 0.024, bark_moss)

	# 3. Tre gradoni scultorei a fungo a mensola stratificato e foglie petrolio scure
	# (allineati esattamente ai collider dinamici: (-5.12, 0.96, -0.82), (-5.08, 1.38, -1.36), (-5.10, 1.74, -1.88))
	var ledges: Array[Vector3] = [
		Vector3(-5.12, 0.92, -0.82),
		Vector3(-5.08, 1.34, -1.36),
		Vector3(-5.10, 1.70, -1.88),
	]
	for li in range(ledges.size()):
		var lp := ledges[li]
		# Due rami di sostegno curvi e scuri ancorati dentro il tronco e il fianco della libreria
		_add_vine_curve(root, [
			lp + Vector3(-0.34, -0.15, -0.16),
			lp + Vector3(-0.10, -0.03, -0.08),
			lp + Vector3(0.20, -0.04, 0.04),
		], 0.068, 0.032, bark_dark)
		_add_vine_curve(root, [
			lp + Vector3(-0.32, -0.13, 0.18),
			lp + Vector3(-0.02, -0.02, 0.10),
			lp + Vector3(0.22, -0.04, -0.05),
		], 0.060, 0.028, bark_moss)
		# Mensola organica a strati irregolari (cappello scuro + mensole secondarie + lamelle luminescenti sotto)
		MeshKit.sphere(root, 0.25, lp + Vector3(-0.02, 0.014, 0.0), shelf_cap_dark, Vector3(1.36, 0.20, 1.18))
		MeshKit.sphere(root, 0.19, lp + Vector3(0.14, 0.022, -0.10), shelf_cap_mid, Vector3(1.14, 0.16, 1.02))
		MeshKit.sphere(root, 0.17, lp + Vector3(0.08, 0.016, 0.14), foliage_mats[0], Vector3(1.08, 0.15, 0.96))
		MeshKit.sphere(root, 0.14, lp + Vector3(-0.08, -0.065, 0.06), shelf_cap_dark, Vector3(1.22, 0.16, 1.04))
		# Sottile profilo luminescente sotto-mensola (guida visiva 2056 discreta)
		MeshKit.sphere(root, 0.23, lp + Vector3(0.04, -0.016, 0.02), _vine_ledge_highlight_mat, Vector3(1.30, 0.10, 1.10))
		# Ciuffo fitto di foglie petrolio aderente allo snodo
		_add_leaf_cluster(root, lp + Vector3(-0.22, 0.02, -0.16), 0.21, foliage_mats, li * 7 + 3)

	# 4. Ciuffi di fogliame verde petrolio compatti e aderenti ai tronchi e al cornicione
	var leaf_anchors: Array[Vector3] = [
		Vector3(-5.38, 0.52, -0.80),
		Vector3(-5.34, 1.16, -1.08),
		Vector3(-5.32, 1.56, -1.62),
		Vector3(-5.58, 2.06, -2.18),
		Vector3(-5.86, 2.08, -1.56),
		Vector3(-5.86, 2.08, -0.82),
		Vector3(-5.98, 2.52, -2.72),
		Vector3(-6.12, 3.04, -3.48),
		Vector3(-6.10, 3.56, -4.40),
		Vector3(-5.56, 3.84, -5.02),
		Vector3(-4.84, 3.74, -5.02),
		Vector3(-5.34, 3.10, -5.02),
		Vector3(-4.56, 2.72, -5.02),
		Vector3(-6.10, 3.16, -1.68),
	]
	for idx in range(leaf_anchors.size()):
		var scale_f := 0.20 + fmod(float(idx) * 0.29, 0.10)
		_add_leaf_cluster(root, leaf_anchors[idx], scale_f, foliage_mats, idx * 5 + 1)

	# Piccoli funghi a mensola bioluminescenti sugli snodi del tronco
	var joint_fungi: Array[Vector3] = [
		Vector3(-5.34, 0.56, -0.82),
		Vector3(-5.26, 1.14, -1.16),
		Vector3(-5.44, 1.98, -2.10),
		Vector3(-5.94, 2.60, -2.85),
	]
	for jf in joint_fungi:
		MeshKit.sphere(root, 0.10, jf + Vector3(0.06, 0.0, 0.04), shelf_cap_dark, Vector3(1.25, 0.22, 1.05))
		MeshKit.sphere(root, 0.088, jf + Vector3(0.07, -0.014, 0.05), _vine_ledge_highlight_mat, Vector3(1.18, 0.14, 0.98))

	# 5. Foglie cadute sul parquet sotto la libreria e attorno alle radici
	var fallen_pts: Array[Vector3] = [
		Vector3(-4.68, 0.012, -0.62), Vector3(-4.42, 0.012, -0.96), Vector3(-4.85, 0.012, -1.34),
		Vector3(-4.24, 0.012, -1.52), Vector3(-4.58, 0.012, -1.94), Vector3(-4.96, 0.012, -2.36),
		Vector3(-4.36, 0.012, -0.22), Vector3(-5.08, 0.012, 0.06),
	]
	for fi in range(fallen_pts.size()):
		var fp := fallen_pts[fi]
		var fmat := foliage_mats[fi % foliage_mats.size()]
		var leaf := MeshKit.box(root, Vector3(0.14, 0.008, 0.09), fp, fmat, Vector3(0.0, float(fi) * 1.15, 0.0), false)
		leaf.scale = Vector3(1.0 + fmod(float(fi) * 0.23, 0.35), 1.0, 0.8 + fmod(float(fi) * 0.41, 0.4))


func _sample_catmull_rom(points: Array[Vector3], subdivs: int = 3) -> Array[Vector3]:
	var n := points.size()
	if n < 3 or subdivs <= 1:
		return points
	var out: Array[Vector3] = []
	for i in range(n - 1):
		var p0 := points[maxi(0, i - 1)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(n - 1, i + 2)]
		for s in range(subdivs):
			var t := float(s) / float(subdivs)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	out.append(points[n - 1])
	return out


func _add_vine_curve(parent: Node3D, points: Array[Vector3], start_r: float, end_r: float, mat: Material) -> void:
	var smooth_pts := _sample_catmull_rom(points, 3)
	var n := smooth_pts.size()
	if n < 2:
		return
	for i in range(n - 1):
		var a := smooth_pts[i]
		var b := smooth_pts[i + 1]
		var diff := b - a
		var seg_len := diff.length()
		if seg_len < 0.005:
			continue
		var t0 := float(i) / float(n - 1)
		var t1 := float(i + 1) / float(n - 1)
		var gnarl0 := 1.0 + sin(t0 * TAU * 3.5) * 0.08
		var gnarl1 := 1.0 + sin(t1 * TAU * 3.5) * 0.08
		var r0 := lerpf(start_r, end_r, t0) * gnarl0
		var r1 := lerpf(start_r, end_r, t1) * gnarl1

		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = r0
		cm.top_radius = r1
		cm.height = seg_len + minf(r0, r1) * 0.85
		cm.radial_segments = 10
		mi.mesh = cm
		mi.material_override = mat
		var up_dir := diff.normalized()
		var ref_axis := Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
		var x_axis := ref_axis.cross(up_dir).normalized()
		var z_axis := up_dir.cross(x_axis).normalized()
		mi.transform = Transform3D(Basis(x_axis, up_dir, z_axis), (a + b) * 0.5)
		parent.add_child(mi)


var _shared_leaf_mesh: SphereMesh = null


func _add_leaf_cluster(parent: Node3D, center: Vector3, radius: float, mats: Array[StandardMaterial3D], seed_i: int) -> void:
	if _shared_leaf_mesh == null:
		_shared_leaf_mesh = SphereMesh.new()
		_shared_leaf_mesh.radius = 0.5
		_shared_leaf_mesh.height = 1.0
		_shared_leaf_mesh.radial_segments = 8
		_shared_leaf_mesh.rings = 4
	# Ciuffo compatto di 3 cuscinetti fogliari scuri aderenti al tronco (mai schegge sospese)
	for k in range(3):
		var ang := float(seed_i * 2 + k) * 2.094 + sin(float(seed_i + k)) * 0.25
		var elev := (float(k) - 1.0) * 0.24
		var off := Vector3(cos(ang) * radius * 0.26, elev * radius * 0.28, sin(ang) * radius * 0.26)
		var lw := radius * (0.95 + fmod(float(seed_i + k * 5) * 0.17, 0.28))
		var ll := lw * 1.18
		var rot := Vector3(
			0.18 + sin(float(seed_i + k)) * 0.22,
			ang,
			cos(float(seed_i + k)) * 0.20
		)
		var m := mats[(seed_i + k) % mats.size()]
		var leaf := MeshInstance3D.new()
		leaf.mesh = _shared_leaf_mesh
		leaf.material_override = m
		leaf.position = center + off
		leaf.scale = Vector3(lw, radius * 0.28, ll)
		leaf.rotation = rot
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(leaf)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -5.82, "z": -1.42, "w": 0.96, "d": 2.30, "top_y": 2.04},
		{"x": -5.45, "z": -0.18, "w": 0.98, "d": 0.94, "top_y": 0.56},
		{"x": 0.35, "z": 1.15, "w": 1.32, "d": 0.84, "top_y": 0.72},
		{"x": 3.18, "z": 1.25, "w": 0.80, "d": 1.36, "top_y": 0.42},
		{"x": 4.65, "z": 1.25, "w": 0.96, "d": 2.20, "top_y": 0.50},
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
		{"x": 3.6, "z": -4.85, "w": 2.40, "d": 0.92, "max_y": 1.65},
		{"x": 4.72, "z": 1.25, "w": 1.06, "d": 2.38, "max_y": 0.42},
		{"x": 3.18, "z": 1.25, "w": 0.72, "d": 1.28, "max_y": 0.34},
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
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	if _rug_mesh != null:
		MeshKit.set_surface_albedo_tex(_rug_mesh.material_override, ProcTextures.salon_rug(not is_past))
	var moon_f := smoothstep(0.12, 0.92, timeline_blend)
	if _vine_ledge_highlight_mat != null:
		_vine_ledge_highlight_mat.emission_energy_multiplier = moon_f * 0.24

	# Camino: vivo e caldo nel 1956 (RGB <= 1.0, scale 0.85..1.15), COMPLETAMENTE spento nel 2056
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	_fire_group_1956.visible = warm_f > 0.02
	_ash_group_2056.visible = not is_past
	if _fire_sparks != null:
		_fire_sparks.emitting = warm_f > 0.02
	_ember_mat.emission_energy_multiplier = clampf(warm_f * (0.86 + sin(elapsed * 7.2) * 0.07), 0.0, 0.94)
	_flame_mat.albedo_color = Color(0.96, 0.54 + 0.06 * sin(elapsed * 8.4), 0.16, warm_f * 0.88)
	for fi in range(_flame_nodes.size()):
		var fl := _flame_nodes[fi]
		var flicker := 0.98 + 0.14 * sin(elapsed * 9.5 + float(fi) * 2.1)
		var sx := clampf(0.96 + 0.10 * cos(elapsed * 7.0 + float(fi)), 0.85, 1.15)
		var sz := clampf(0.96 + 0.10 * sin(elapsed * 6.2 + float(fi)), 0.85, 1.15)
		var sy := clampf(flicker, 0.85, 1.15)
		fl.scale = Vector3(sx, sy, sz)
	_radio_dial_mat.emission_energy_multiplier = clampf(warm_f * 0.68, 0.0, 0.72)
	_lamp_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.82, 0.0, 0.85)

	var spilled := bool(state["water_spilled"])
	var dropped := bool(state["wooden_box_dropped"])
	var rope_cut := bool(state["chest_rope_cut"])
	var opened := bool(state["chest_opened"])

	if not _state_initialized:
		_state_initialized = true
		_prev_water_spilled = spilled
		_prev_box_dropped = dropped
		_prev_rope_cut = rope_cut
		_prev_chest_opened = opened
		_pot_intact.position = POT_START_POS
		_pot_intact.rotation = Vector3.ZERO
		_pot_intact.visible = not spilled
		_pot_broken.visible = spilled
		_box_top.position = BOX_START_POS
		_box_top.rotation = Vector3.ZERO
		_box_top.visible = not dropped
		_box_fallen.visible = dropped
		_chest_rope.visible = not rope_cut
		_chest_rope.position = Vector3.ZERO
		_chest_rope.scale = Vector3.ONE
	else:
		if spilled and not _prev_water_spilled:
			_start_pot_fall_anim()
		elif not spilled and _prev_water_spilled:
			if _pot_tween != null and _pot_tween.is_valid():
				_pot_tween.kill()
			_pot_falling = false
			_pot_intact.position = POT_START_POS
			_pot_intact.rotation = Vector3.ZERO
			_pot_intact.visible = true
			_pot_broken.visible = false
		_prev_water_spilled = spilled

		if dropped and not _prev_box_dropped:
			_start_box_fall_anim()
		elif not dropped and _prev_box_dropped:
			if _box_tween != null and _box_tween.is_valid():
				_box_tween.kill()
			_box_falling = false
			_box_top.position = BOX_START_POS
			_box_top.rotation = Vector3.ZERO
			_box_top.visible = true
			_box_fallen.visible = false
			_brass_key_world.position = BRASS_KEY_REST_POS
		_prev_box_dropped = dropped

		if rope_cut and not _prev_rope_cut:
			_start_rope_snap_anim()
		elif not rope_cut and _prev_rope_cut:
			if _rope_tween != null and _rope_tween.is_valid():
				_rope_tween.kill()
			_rope_snapping = false
			_chest_rope.position = Vector3.ZERO
			_chest_rope.scale = Vector3.ONE
			_chest_rope.visible = true
		_prev_rope_cut = rope_cut

		if opened and not _prev_chest_opened:
			_spawn_impact_burst(Vector3(0.35, 0.72, 1.15), Color(0.86, 0.68, 0.30), Color(0.96, 0.86, 0.56, 0.80), 14, 1.8)
			AudioEngine.play_chest_creak()
			_request_camera_shake(0.045, 0.12, 25)
		_prev_chest_opened = opened

	if not _pot_falling:
		_pot_intact.visible = not spilled
		_pot_broken.visible = spilled
	var show_vine: bool = (not is_past) and spilled
	if not spilled:
		_vine_grow_played = false
	elif show_vine and not _vine_grow_played and not bool(feedback.get("capture_native", false)):
		_vine_grow_played = true
		AudioEngine.play_vine_grow()
	_vine_2056.visible = show_vine

	if not _box_falling:
		_box_top.visible = not dropped
		_box_fallen.visible = dropped
	if dropped:
		_box_anim_t = minf(1.0, _box_anim_t + dt * 2.6)
	else:
		_box_anim_t = 0.0

	_brass_key_world.visible = dropped and (not _box_falling) and (not bool(state["has_chest_key"])) and (not opened) and (not is_past)
	_brass_key_world.rotation.y = elapsed * 1.4

	if not _rope_snapping:
		_chest_rope.visible = not rope_cut
	_chest_open_t = move_toward(_chest_open_t, 1.0 if opened else 0.0, dt * 2.2)
	_chest_lid_pivot.rotation.x = -_chest_open_t * 1.15
	_iron_key_world.visible = opened and (not bool(state["has_door_key"])) and (not bool(state["door_unlocked"])) and (not is_past)
	_iron_key_world.position.y = 0.62 + 0.05 * sin(elapsed * 2.8)
	_iron_key_world.rotation.y = -elapsed * 1.6

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"water_pitcher": not spilled,
		"chest_rope": not rope_cut,
		"wooden_box": spilled and (not dropped),
		"brass_key_pickup": dropped and (not _box_falling) and (not bool(state["has_chest_key"])) and (not opened),
		"chest_unlock": rope_cut and bool(state["has_chest_key"]) and (not opened),
		"door_key_pickup": opened and (not bool(state["has_door_key"])) and (not bool(state["door_unlocked"])),
		"parlor_door_unlock": bool(state["has_door_key"]) and (not bool(state["door_unlocked"])),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)


func _start_pot_fall_anim() -> void:
	if _pot_tween != null and _pot_tween.is_valid():
		_pot_tween.kill()
	_pot_falling = true
	_pot_intact.visible = true
	_pot_broken.visible = false
	_pot_intact.position = POT_START_POS
	_pot_intact.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()

	_pot_tween = create_tween()
	# 1. Bilico sul bordo Nord-Ovest del tavolino (0.12s)
	_pot_tween.tween_property(_pot_intact, "position", POT_START_POS + Vector3(-0.04, 0.03, -0.18), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "rotation", Vector3(-0.34, 0.08, 0.16), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Caduta parabolica con accelerazione di gravita fino alla crepa (0.44s)
	_pot_tween.tween_property(_pot_intact, "position:x", POT_IMPACT_POS.x, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "position:z", POT_IMPACT_POS.z, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "position:y", 0.06, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_pot_tween.parallel().tween_property(_pot_intact, "rotation", Vector3(-1.62, 0.38, 0.72), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Impatto: cocci, terra, foglie, micro-shake camera + audio/aptica sincronizzati
	_pot_tween.tween_callback(func() -> void:
		_pot_falling = false
		_pot_intact.visible = false
		_pot_broken.visible = true
		_pot_broken.scale = Vector3(0.76, 0.64, 0.76)
		var pop := create_tween()
		pop.tween_property(_pot_broken, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(POT_IMPACT_POS + Vector3(0.0, 0.12, 0.0), Color(0.58, 0.28, 0.16), Color(0.24, 0.34, 0.18, 0.84), 20, 2.4)
		AudioEngine.play_pot_shatter()
		_request_camera_shake(0.085, 0.16, 35)
	)


func _start_box_fall_anim() -> void:
	if _box_tween != null and _box_tween.is_valid():
		_box_tween.kill()
	_box_falling = true
	_box_top.visible = true
	_box_fallen.visible = false
	_box_top.position = BOX_START_POS
	_box_top.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()

	_box_tween = create_tween()
	# 1. Spinta sul bordo destro della libreria (0.11s)
	_box_tween.tween_property(_box_top, "position", BOX_START_POS + Vector3(0.26, 0.04, 0.06), 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_box_tween.parallel().tween_property(_box_top, "rotation", Vector3(0.10, 0.08, -0.36), 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_box_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Caduta parabolica verso il pavimento (0.48s)
	_box_tween.tween_property(_box_top, "position:x", BOX_IMPACT_POS.x, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_box_tween.parallel().tween_property(_box_top, "position:z", BOX_IMPACT_POS.z, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_box_tween.parallel().tween_property(_box_top, "position:y", 0.08, 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_box_tween.parallel().tween_property(_box_top, "rotation", Vector3(0.55, 0.42, -2.15), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Schianto cassa + rimbalzo chiave d'ottone
	_box_tween.tween_callback(func() -> void:
		_box_falling = false
		_box_top.visible = false
		_box_fallen.visible = true
		_box_fallen.scale = Vector3(1.16, 0.72, 1.16)
		var pop := create_tween()
		pop.tween_property(_box_fallen, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_brass_key_world.position = BOX_IMPACT_POS + Vector3(0.10, 0.22, 0.06)
		var ktw := create_tween()
		ktw.tween_property(_brass_key_world, "position:x", BRASS_KEY_REST_POS.x, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ktw.parallel().tween_property(_brass_key_world, "position:z", BRASS_KEY_REST_POS.z, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ktw.parallel().tween_property(_brass_key_world, "position:y", 0.36, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ktw.chain().tween_property(_brass_key_world, "position:y", BRASS_KEY_REST_POS.y, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(BOX_IMPACT_POS + Vector3(0.0, 0.12, 0.0), Color(0.40, 0.26, 0.16), Color(0.76, 0.70, 0.56, 0.82), 18, 2.35)
		AudioEngine.play_box_crash()
		_request_camera_shake(0.08, 0.15, 35)
	)


func _start_rope_snap_anim() -> void:
	if _rope_tween != null and _rope_tween.is_valid():
		_rope_tween.kill()
	_rope_snapping = true
	_chest_rope.visible = true
	_spawn_impact_burst(Vector3(0.35, 0.56, 1.15), Color(0.68, 0.56, 0.36), Color(0.84, 0.76, 0.58, 0.78), 12, 1.6)
	_request_camera_shake(0.045, 0.12)
	_rope_tween = create_tween()
	_rope_tween.tween_property(_chest_rope, "scale", Vector3(1.16, 0.14, 1.14), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_rope_tween.parallel().tween_property(_chest_rope, "position:y", -0.24, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_rope_tween.tween_callback(func() -> void:
		_rope_snapping = false
		_chest_rope.visible = false
	)

