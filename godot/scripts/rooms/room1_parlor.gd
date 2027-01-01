class_name Room1Parlor
extends RoomBase

## Stanza 1: Il Salotto (1956 / 2056)
## Enigma fisico "gatto + tempo" senza corde:
## Sol (1956) spinge il vaso d'edera sulla crepa -> nel 2056 cresce un rampicante secolare organico ->
## Nyx (2056) sale in cima alla libreria e spinge il pesante busto di bronzo sul lucchetto arrugginito del baule ->
## il lucchetto si spezza, il baule si spalanca e rivela la chiave d'ottone per la doppia porta Nord!

const POT_START_POS: Vector3 = Vector3(-5.45, 0.56, -0.18)
const POT_IMPACT_POS: Vector3 = Vector3(-5.54, 0.0, -0.78)
const CHEST_POS: Vector3 = Vector3(-3.76, 0.0, -1.38)
const STATUE_START_POS: Vector3 = Vector3(-5.54, 2.04, -1.38)
const CHEST_IMPACT_POS: Vector3 = Vector3(-3.62, 0.70, -1.38)
const STATUE_REST_POS: Vector3 = Vector3(-3.06, 0.0, -1.78)
const PADLOCK_BROKEN_POS: Vector3 = Vector3(-3.14, 0.04, -1.16)

var _pot_intact: Node3D
var _pot_broken: Node3D
var _vine_2056: Node3D
var _statue_top: Node3D
var _statue_fallen: Node3D
var _chest_padlock: Node3D
var _padlock_broken: Node3D
var _padlock_mat: StandardMaterial3D
var _chest_lid_pivot: Node3D
var _door_key_world: Node3D
var _fire_group_1956: Node3D
var _ash_group_2056: Node3D
var _flame_nodes: Array[MeshInstance3D] = []
var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _boiserie_mat: StandardMaterial3D
var _brick_mat: StandardMaterial3D
var _brick_chimney_mat: StandardMaterial3D
var _ember_mat: StandardMaterial3D
var _ember_log_mat: StandardMaterial3D
var _flame_mat: ShaderMaterial
var _vine_ledge_highlight_mat: StandardMaterial3D
var _fire_sparks: CPUParticles3D
var _fire_heat_trail: CPUParticles3D
var _flame_core_mat: ShaderMaterial
var _flame_outer_mat: ShaderMaterial
var _flame_core_nodes: Array[MeshInstance3D] = []
var _flame_outer_nodes: Array[MeshInstance3D] = []
var _teapot_ip: InteractiveProp
var _tea_steam_particles: CPUParticles3D
var _tea_steam_mat: StandardMaterial3D
var _radio_dial_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
var _rug_mesh: MeshInstance3D
var _chest_open_t: float = 0.0
var _state_initialized: bool = false
var _prev_water_spilled: bool = false
var _pot_falling: bool = false
var _pot_tween: Tween
var _prev_statue_dropped: bool = false
var _statue_falling: bool = false
var _statue_tween: Tween
var _vine_grow_played: bool = false
var _fire_wind_tilt: Vector2 = Vector2.ZERO
var _prev_cat_pos_r1: Vector3 = Vector3.ZERO
var _prev_cat_valid_r1: bool = false
var _hearth_secret_timer: float = 0.0
var secret_hearth_waltz_active: bool = false
var _tea_steam_wake: Vector2 = Vector2.ZERO


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.15, 0.0, 2.35)
	spawn_nyx = Vector3(1.95, 0.0, 2.35)
	exit_door_pos = Vector3(0.0, 0.0, -4.48)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# Pavimento parquet rovere/noce PBR reale (CC0) con listoni a scala realistica e roughness guidata da mappa
	_floor_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 1.0, 0.0, ProcTextures.parquet()))
	_floor_mat.uv1_scale = Vector3(4.2, 5.6, 1.0)
	_floor_mat.roughness = 1.0
	_floor_mat.roughness_texture = ProcTextures.parquet_roughness()
	_floor_mat.normal_enabled = true
	_floor_mat.normal_texture = ProcTextures.parquet_normal()
	_floor_mat.normal_scale = 0.56
	_floor_mat.metallic = 0.0
	_floor_mat.metallic_specular = 0.14
	# Carta da parati Salotto: intonaco PBR reale + stampa salvia leggerissima
	var wall_std := MeshKit.mat(Color(0.58, 0.66, 0.59), 1.0, 0.0, ProcTextures.wallpaper_1956(false))
	wall_std.set_meta(&"textured_wall_2056", true)
	_wall_mat = MeshKit.register_ageable(ageable_materials, wall_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.18, 0.24, 0.22))
	_wall_mat.uv1_scale = Vector3(3.2, 2.1, 1.0)
	_wall_mat.normal_enabled = true
	_wall_mat.normal_texture = ProcTextures.wallpaper_normal()
	_wall_mat.normal_scale = 0.38
	_wall_mat.roughness = 1.0
	_wall_mat.roughness_texture = ProcTextures.wallpaper_roughness()

	var wood_walnut_tex := ProcTextures.wood_grain(Color(0.42, 0.295, 0.21), Color(0.27, 0.185, 0.13))
	var wood_mahog_tex := ProcTextures.wood_grain(Color(0.39, 0.245, 0.18), Color(0.25, 0.15, 0.11))
	var bois_std := MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, ProcTextures.boiserie_panels(false))
	bois_std.set_meta(&"textured_dark_wood_2056", true)
	_boiserie_mat = MeshKit.register_ageable(ageable_materials, bois_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.28, 0.31, 0.37))
	_boiserie_mat.uv1_scale = Vector3(6.5, 1.0, 1.0)
	_boiserie_mat.normal_enabled = true
	_boiserie_mat.normal_texture = ProcTextures.boiserie_normal()
	_boiserie_mat.normal_scale = 0.52
	_boiserie_mat.roughness = 1.0
	_boiserie_mat.roughness_texture = ProcTextures.wood_walnut_roughness()
	_boiserie_mat.metallic_specular = 0.18
	_boiserie_mat.ao_enabled = true
	_boiserie_mat.ao_texture = ProcTextures.boiserie_ao()
	_boiserie_mat.ao_light_affect = 0.58
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, wood_walnut_tex))
	walnut.normal_enabled = true
	walnut.normal_texture = ProcTextures.wood_walnut_normal()
	walnut.normal_scale = 0.36
	walnut.roughness = 1.0
	walnut.roughness_texture = ProcTextures.wood_walnut_roughness()
	walnut.metallic_specular = 0.18
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, wood_mahog_tex))
	mahog.normal_enabled = true
	mahog.normal_texture = ProcTextures.wood_walnut_normal()
	mahog.normal_scale = 0.36
	mahog.roughness = 1.0
	mahog.roughness_texture = ProcTextures.wood_walnut_roughness()
	mahog.metallic_specular = 0.18
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.31, 0.215, 0.155), 0.78, 0.0), Color(0.56, 0.65, 0.78), 0.22, Color(0.110, 0.130, 0.165))
	dark_trim.metallic_specular = 0.18
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.62, 0.26), 0.26, 0.88))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.16, 0.18), 0.68, 0.55))
	var sofa_fabric := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.17, 0.36, 0.30))), Color(0.56, 0.65, 0.78), 0.04, Color(0.11, 0.18, 0.17))
	sofa_fabric.normal_enabled = true
	sofa_fabric.normal_texture = ProcTextures.velvet_normal()
	sofa_fabric.normal_scale = 0.36
	sofa_fabric.roughness = 1.0
	sofa_fabric.roughness_texture = ProcTextures.textile_roughness()
	sofa_fabric.metallic_specular = 0.05
	sofa_fabric.set_meta(&"velvet_strength", 0.76)
	var cushion_fabric := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.80, 0.72, 0.54))), Color(0.56, 0.65, 0.78), 0.04, Color(0.20, 0.21, 0.19))
	cushion_fabric.normal_enabled = true
	cushion_fabric.normal_texture = ProcTextures.velvet_normal()
	cushion_fabric.normal_scale = 0.34
	cushion_fabric.roughness = 1.0
	cushion_fabric.roughness_texture = ProcTextures.textile_roughness()
	cushion_fabric.metallic_specular = 0.05
	cushion_fabric.set_meta(&"velvet_strength", 0.72)

	# Guscio architettonico a tutta altezza (6.8u, pavimento esteso a Sud, zero bordi tagliati o vuoto esterno)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, _floor_mat, _boiserie_mat, _wall_mat, dark_trim, 1.24, 6.8, true, ageable_materials)
	var floor_sh := shell_mats.get("floor_mat") as ShaderMaterial
	if floor_sh != null:
		floor_sh.set_shader_parameter("wet_zone_center", Vector2(-3.35, -3.45))
		floor_sh.set_shader_parameter("wet_zone_radius", 2.95)

	# Finestra incassata Nord-Ovest con davanzale, tende drappeggiate, fascio diagonale netto sul pavimento e baule
	_add_window(Vector3(-3.65, 2.75, -hd + 0.02), 0.0, 1.88, 2.18, {
		"curtains": true,
		"curtain_color": Color(0.54, 0.62, 0.50),
		"shaft_length": 6.6,
		"shaft_tilt_x": 0.52,
		"shaft_yaw_y": 0.22,
		"pool_dist": 3.35,
		"dust_amount": 38,
		"shaft_strength": 1.15,
		"pool_alpha_scale": 1.0,
		"pool_alpha_scale_past": 2.20,
		"spot_energy_past_mul": 1.85,
	})

	# Quadri incorniciati (dritti nel 1956, leggermente storti nel 2056) + chiazze d'intonaco scrostato 2056
	_add_painting(Vector3(1.75, 2.62, -hd + 0.03), 0.0, Vector2(0.86, 0.66), 0, -0.15)
	_add_painting(Vector3(-hw + 0.03, 2.75, 0.95), PI * 0.5, Vector2(0.82, 0.64), 1, 0.18)
	_add_painting(Vector3(hw - 0.03, 2.55, -2.35), -PI * 0.5, Vector2(0.76, 0.96), 2, -0.14)
	_add_plaster_patch(Vector3(-2.1, 3.65, -hd + 0.03), 0.0, Vector2(1.15, 0.95))
	_add_plaster_patch(Vector3(4.95, 3.35, -hd + 0.03), 0.0, Vector2(1.05, 0.88))
	_add_plaster_patch(Vector3(-hw + 0.03, 3.55, -2.85), PI * 0.5, Vector2(1.10, 0.92))

	# Tappeto persiano spesso (~1.2 cm) in lana intrecciata PBR con bordi smussati, frange e piena ricezione ombre
	var rug_std := MeshKit.mat(Color(0.94, 0.92, 0.90), 1.0, 0.0, ProcTextures.salon_rug(false, "parlor"))
	rug_std.set_meta(&"preserve_rug_tint_2056", true)
	var rug_mat := MeshKit.register_ageable(ageable_materials, rug_std, Color(0.56, 0.65, 0.78), 0.0, Color(0.48, 0.52, 0.62))
	rug_mat.normal_enabled = true
	rug_mat.normal_texture = ProcTextures.rug_weave_normal()
	rug_mat.normal_scale = 0.50
	rug_mat.roughness = 1.0
	rug_mat.roughness_texture = ProcTextures.rug_weave_roughness()
	rug_mat.metallic_specular = 0.04
	_rug_mesh = MeshKit.thick_rug(self, Vector2(5.4, 4.4), Vector3(0.35, 0.018, 1.15), rug_mat, Vector3(0.0, 0.025, 0.0), 0.012)
	_rug_mesh.set_meta(&"skip_dust_2056", true)
	_rug_mesh.set_meta(&"is_rug", true)
	_add_rug_fringes(_rug_mesh, Vector2(5.4, 4.4))
	register_reactive_fabric(_rug_mesh, Vector2(2.70, 2.20), false)

	# Piccola passatoia discreta davanti alla doppia porta Nord / libreria Ovest per spezzare il parquet vuoto
	var runner_mesh := MeshKit.thick_rug(self, Vector2(2.35, 1.05), Vector3(-1.35, 0.015, -3.55), rug_mat, Vector3(0.0, -0.02, 0.0), 0.010)
	runner_mesh.set_meta(&"skip_dust_2056", true)
	runner_mesh.set_meta(&"is_rug", true)

	# Doppia porta d'uscita sul muro Nord
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(0.0, 0.0, -hd + 0.08), 0.0, ageable_materials)

	# 1. Libreria Poly Haven sul muro Ovest (-5.82, -1.42, top 2.04, profondità realistica) + libri proporzionati
	_add_contact_shadow(Vector2(0.95, 2.45), Vector3(-5.82, 0.006, -1.42), 0.44)
	ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.12, 2.04, 0.44), Vector3(-5.94, 0.0, -1.98), PI * 0.5, ageable_materials)
	ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.12, 2.04, 0.44), Vector3(-5.94, 0.0, -0.86), PI * 0.5, ageable_materials)
	var shelf_ys: Array[float] = [0.18, 0.68, 1.18, 1.62]
	var book_zs: Array[float] = [-2.22, -1.72, -1.14, -0.64]
	for s_idx in range(shelf_ys.size()):
		var shelf_y: float = shelf_ys[s_idx]
		for b_idx in range(book_zs.size()):
			var book_z: float = book_zs[b_idx]
			var bh_seed: int = (s_idx * 31 + b_idx * 17 + 11) % 100
			var z_j: float = (float(bh_seed % 30) - 15.0) * 0.001
			var h_sc: float = 0.90 + float(bh_seed % 22) * 0.01
			var lean: float = 0.0
			if b_idx == 3 and (s_idx == 1 or s_idx == 3):
				lean = deg_to_rad(14.0 if s_idx == 1 else -18.0)
			var b_node := Node3D.new()
			b_node.position = Vector3(-5.86, shelf_y, book_z + z_j)
			b_node.rotation = Vector3(lean, PI * 0.5, 0.0)
			b_node.scale = Vector3(1.0, h_sc, 1.0)
			add_child(b_node)
			ModelKit.place(b_node, "books", Vector3(0.28, 0.22, 0.22), Vector3.ZERO, 0.0, ageable_materials, {}, true)

	# Crepa umida alla base della libreria (allineata al millimetro al punto di caduta del vaso e alle radici 2056)
	MeshKit.box(self, Vector3(0.40, 0.014, 0.58), Vector3(-5.54, 0.008, -0.78), MeshKit.mat(Color(0.10, 0.11, 0.10), 0.96), Vector3.ZERO, false)

	# 2. Tavolino basso Poly Haven accanto alla libreria (-5.45, -0.18, top 0.56)
	_add_contact_shadow(Vector2(1.06, 1.02), Vector3(-5.45, 0.006, -0.18), 0.40)
	ModelKit.place_polyhaven(self, "side_table_01", Vector3(0.76, 0.56, 0.72), Vector3(-5.45, 0.0, -0.18), PI * 0.5, ageable_materials)

	# Pianta in vaso di terracotta opaca (BotanyKit) -> caduta fisica animata sulla crepa quando spinta da Sol
	var terra := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.28, 0.18), 0.90))
	_pot_intact = Node3D.new()
	_pot_intact.position = POT_START_POS
	add_child(_pot_intact)
	BotanyKit.create_potted_plant(_pot_intact, Vector3.ZERO, 0.56, false, ageable_materials, 101)

	_pot_broken = Node3D.new()
	_pot_broken.position = POT_IMPACT_POS
	_pot_broken.visible = false
	add_child(_pot_broken)
	MeshKit.box(_pot_broken, Vector3(0.19, 0.065, 0.15), Vector3(0.10, 0.032, 0.06), terra, Vector3(0.22, 0.5, 0.4))
	MeshKit.box(_pot_broken, Vector3(0.17, 0.055, 0.14), Vector3(-0.11, 0.030, -0.06), terra, Vector3(-0.3, -0.4, 0.2))
	MeshKit.box(_pot_broken, Vector3(0.13, 0.045, 0.11), Vector3(0.02, 0.024, -0.14), terra, Vector3(0.18, 1.1, -0.24))
	MeshKit.cyl(_pot_broken, 0.28, 0.28, 0.022, Vector3(0, 0.012, 0), MeshKit.mat(Color(0.18, 0.13, 0.10), 0.96))
	BotanyKit.create_fallen_leaves(_pot_broken, Vector3.ZERO, 4, 0.28, "past", 102)

	# 3. Rampicante secolare organico del 2056 (zero abeti conici, rami sinuosi, radici sul parquet e fogliame fitto)
	_vine_2056 = Node3D.new()
	_vine_2056.visible = false
	add_child(_vine_2056)
	_build_organic_vine_2056(_vine_2056)

	# Pesante busto/statuetta in bronzo sul bordo superiore della libreria (Enigma 2 · Nyx 2056: cade sul lucchetto del baule!)
	var bronze_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.41, 0.22), 0.36, 0.78))
	var bronze_dark := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.18, 0.12), 0.54, 0.62))
	_statue_top = Node3D.new()
	_statue_top.position = STATUE_START_POS
	_statue_top.rotation.y = PI * 0.5
	add_child(_statue_top)
	_build_bronze_bust(_statue_top, bronze_m, bronze_dark)

	_statue_fallen = Node3D.new()
	_statue_fallen.position = STATUE_REST_POS
	_statue_fallen.rotation = Vector3(0.22, 0.74, 1.38)
	_statue_fallen.visible = false
	add_child(_statue_fallen)
	_build_bronze_bust(_statue_fallen, bronze_m, bronze_dark)

	# 4. Baule antico chiuso da grosso lucchetto in ferro/ottone (direttamente sotto la traiettoria del busto di bronzo!)
	var chest := Node3D.new()
	chest.position = CHEST_POS
	chest.rotation.y = PI * 0.5
	add_child(chest)
	_add_contact_shadow(Vector2(1.16, 1.64), Vector3(CHEST_POS.x, 0.006, CHEST_POS.z), 0.48)
	MeshKit.box(chest, Vector3(1.26, 0.56, 0.76), Vector3(0, 0.28, 0), mahog)
	MeshKit.box(chest, Vector3(1.30, 0.06, 0.80), Vector3(0, 0.05, 0), iron)
	# Doghe smussate orizzontali sul fronte + borchie in ottone agli angoli + bocchetta serratura
	for slat_y in [0.18, 0.34, 0.48]:
		MeshKit.box(chest, Vector3(1.20, 0.014, 0.78), Vector3(0.0, slat_y, 0.0), dark_trim, Vector3.ZERO, false)
	for strap_x in [-0.54, 0.54]:
		MeshKit.box(chest, Vector3(0.075, 0.56, 0.79), Vector3(strap_x, 0.28, 0), iron)
		for riv_y in [0.14, 0.30, 0.46]:
			MeshKit.sphere(chest, 0.016, Vector3(strap_x, riv_y, 0.40), brass, Vector3.ONE, false)
	# Staffa/occhiello serratura ben visibile sul fronte Est del baule
	MeshKit.box(chest, Vector3(0.18, 0.16, 0.045), Vector3(0, 0.49, 0.39), brass)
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

	# Grosso lucchetto in ferro/ottone (lucido nel 1956, arrugginito nel 2056 -> spezzato dalla caduta del busto!)
	_padlock_mat = MeshKit.mat(Color(0.76, 0.58, 0.24), 0.28, 0.84)
	_chest_padlock = Node3D.new()
	_chest_padlock.position = Vector3(0.0, 0.44, 0.44)
	chest.add_child(_chest_padlock)
	MeshKit.box(_chest_padlock, Vector3(0.18, 0.19, 0.085), Vector3(0.0, -0.07, 0.0), _padlock_mat)
	MeshKit.box(_chest_padlock, Vector3(0.028, 0.068, 0.092), Vector3(0.0, -0.07, 0.004), iron, Vector3.ZERO, false)
	# Arco metallico a U agganciato alla staffa del baule
	MeshKit.cyl(_chest_padlock, 0.020, 0.020, 0.12, Vector3(-0.055, 0.075, 0.0), iron, Vector3.ZERO, 8, false)
	MeshKit.cyl(_chest_padlock, 0.020, 0.020, 0.12, Vector3(0.055, 0.075, 0.0), iron, Vector3.ZERO, 8, false)
	MeshKit.box(_chest_padlock, Vector3(0.14, 0.036, 0.038), Vector3(0.0, 0.13, 0.0), iron, Vector3.ZERO, false)

	_padlock_broken = Node3D.new()
	_padlock_broken.position = PADLOCK_BROKEN_POS
	_padlock_broken.visible = false
	add_child(_padlock_broken)
	MeshKit.box(_padlock_broken, Vector3(0.16, 0.075, 0.16), Vector3(-0.06, 0.035, 0.0), _padlock_mat, Vector3(0.18, 0.65, 0.12), false)
	MeshKit.box(_padlock_broken, Vector3(0.12, 0.032, 0.09), Vector3(0.12, 0.022, 0.06), iron, Vector3(0.0, -0.52, 0.24), false)

	# Grande chiave d'ottone della porta Nord (brilla dentro il baule spalancato!)
	_door_key_world = MeshKit.build_key("brass", 1.55)
	_door_key_world.position = Vector3(CHEST_POS.x, 0.68, CHEST_POS.z)
	_door_key_world.visible = false
	add_child(_door_key_world)

	# 5. Camino scultoreo in mattoni PBR reali con cornice in pietra, mensola modanata, alari e ceppi scolpiti
	var fp := Node3D.new()
	fp.position = Vector3(3.6, 0.0, -hd + 0.34)
	add_child(fp)
	_add_contact_shadow(Vector2(2.86, 1.24), Vector3(3.6, 0.005, -hd + 0.52), 0.58)
	_brick_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, ProcTextures.brick_wall(false)))
	_brick_mat.uv1_scale = Vector3(1.5, 1.7, 1.0)
	_brick_mat.normal_enabled = true
	_brick_mat.normal_texture = ProcTextures.brick_wall_normal()
	_brick_mat.normal_scale = 0.92
	_brick_mat.roughness = 1.0
	_brick_mat.roughness_texture = ProcTextures.brick_wall_roughness()
	_brick_mat.metallic_specular = 0.10
	var soot_mat := MeshKit.mat(Color(0.07, 0.06, 0.06), 0.96)
	var hearth_stone := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.48, 0.44, 0.40), 1.0, 0.0, ProcTextures.stone_albedo()))
	hearth_stone.uv1_scale = Vector3(2.4, 1.6, 1.0)
	hearth_stone.normal_enabled = true
	hearth_stone.normal_texture = ProcTextures.stone_normal()
	hearth_stone.normal_scale = 0.68
	hearth_stone.roughness = 1.0
	hearth_stone.roughness_texture = ProcTextures.stone_roughness()
	hearth_stone.metallic_specular = 0.10
	var stone_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.52, 0.47), 1.0, 0.0, ProcTextures.stone_albedo()))
	stone_trim.uv1_scale = Vector3(1.4, 1.8, 1.0)
	stone_trim.normal_enabled = true
	stone_trim.normal_texture = ProcTextures.stone_normal()
	stone_trim.normal_scale = 0.64
	stone_trim.roughness = 1.0
	stone_trim.roughness_texture = ProcTextures.stone_roughness()
	stone_trim.metallic_specular = 0.10
	# Lastra del focolare in pietra serena a doppio gradino
	MeshKit.box(fp, Vector3(2.50, 0.075, 1.04), Vector3(0.0, 0.038, 0.18), hearth_stone)
	MeshKit.box(fp, Vector3(2.34, 0.038, 0.92), Vector3(0.0, 0.092, 0.14), stone_trim, Vector3.ZERO, false)
	# Corpo in mattoni con rilievo radente
	MeshKit.box(fp, Vector3(0.58, 1.48, 0.62), Vector3(-0.82, 0.80, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(0.58, 1.48, 0.62), Vector3(0.82, 0.80, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(1.12, 0.56, 0.62), Vector3(0.0, 1.26, 0.0), _brick_mat)
	MeshKit.box(fp, Vector3(1.10, 0.96, 0.14), Vector3(0.0, 0.54, -0.22), soot_mat)
	# Cornice scolpita in pietra attorno alla bocca del focolare (stipiti, architrave e chiave di volta!)
	MeshKit.box(fp, Vector3(0.14, 0.96, 0.14), Vector3(-0.56, 0.58, 0.28), stone_trim)
	MeshKit.box(fp, Vector3(0.14, 0.96, 0.14), Vector3(0.56, 0.58, 0.28), stone_trim)
	MeshKit.box(fp, Vector3(0.18, 0.10, 0.18), Vector3(-0.56, 0.15, 0.28), stone_trim, Vector3.ZERO, false)
	MeshKit.box(fp, Vector3(0.18, 0.10, 0.18), Vector3(0.56, 0.15, 0.28), stone_trim, Vector3.ZERO, false)
	MeshKit.box(fp, Vector3(1.30, 0.15, 0.16), Vector3(0.0, 1.05, 0.29), stone_trim)
	MeshKit.box(fp, Vector3(0.22, 0.22, 0.20), Vector3(0.0, 1.06, 0.31), stone_trim, Vector3.ZERO, false)
	_brick_chimney_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, ProcTextures.brick_wall(false)))
	_brick_chimney_mat.uv1_scale = Vector3(2.2, 5.2, 1.0)
	_brick_chimney_mat.normal_enabled = true
	_brick_chimney_mat.normal_texture = ProcTextures.brick_wall_normal()
	_brick_chimney_mat.normal_scale = 0.88
	_brick_chimney_mat.roughness = 1.0
	_brick_chimney_mat.roughness_texture = ProcTextures.brick_wall_roughness()
	_brick_chimney_mat.metallic_specular = 0.10
	# Cappa che sale fino al soffitto con cornice di raccordo
	MeshKit.box(fp, Vector3(1.66, 5.10, 0.44), Vector3(0.0, 4.18, -0.08), _brick_chimney_mat, Vector3.ZERO, false)
	# Mensola in legno spessa a tripla modanatura (cornicione sporgente + fregio + sottocornice)
	MeshKit.box(fp, Vector3(2.58, 0.11, 0.86), Vector3(0.0, 1.66, 0.07), dark_trim)
	MeshKit.box(fp, Vector3(2.44, 0.085, 0.78), Vector3(0.0, 1.56, 0.04), walnut)
	MeshKit.box(fp, Vector3(2.30, 0.075, 0.70), Vector3(0.0, 1.48, 0.02), dark_trim)
	# Mensoloni/corbel scolpiti a gradini sotto la mensola
	for corbel_x in [-0.96, 0.96]:
		MeshKit.box(fp, Vector3(0.16, 0.14, 0.24), Vector3(corbel_x, 1.40, 0.32), dark_trim, Vector3(0.16, 0.0, 0.0), false)
		MeshKit.box(fp, Vector3(0.13, 0.18, 0.17), Vector3(corbel_x, 1.27, 0.29), walnut, Vector3(0.24, 0.0, 0.0), false)
		MeshKit.box(fp, Vector3(0.10, 0.10, 0.12), Vector3(corbel_x, 1.15, 0.27), dark_trim, Vector3.ZERO, false)
	# Alari e griglia/cesto portalegna in ferro battuto scuro con pomoli in ottone
	for gx in [-0.36, -0.12, 0.12, 0.36]:
		MeshKit.box(fp, Vector3(0.036, 0.042, 0.38), Vector3(gx, 0.17, 0.06), iron)
	MeshKit.box(fp, Vector3(0.88, 0.044, 0.044), Vector3(0.0, 0.16, 0.24), iron)
	MeshKit.box(fp, Vector3(0.84, 0.032, 0.034), Vector3(0.0, 0.29, 0.24), iron, Vector3.ZERO, false)
	for bar_x in [-0.38, -0.24, -0.10, 0.04, 0.18, 0.32]:
		MeshKit.cyl(fp, 0.012, 0.012, 0.24, Vector3(bar_x, 0.24, 0.24), iron, Vector3.ZERO, 8, false)
	for andiron_x in [-0.42, 0.42]:
		MeshKit.box(fp, Vector3(0.052, 0.048, 0.42), Vector3(andiron_x, 0.13, 0.14), iron)
		MeshKit.cyl(fp, 0.022, 0.028, 0.32, Vector3(andiron_x, 0.27, 0.30), iron, Vector3.ZERO, 10)
		MeshKit.sphere(fp, 0.038, Vector3(andiron_x, 0.44, 0.30), brass, Vector3.ONE, false)
		MeshKit.box(fp, Vector3(0.11, 0.034, 0.08), Vector3(andiron_x, 0.115, 0.30), iron, Vector3.ZERO, false)

	# Fuliggine morbida sopra l'apertura del camino
	var opening_soot_mat := MeshKit.mat(Color(0.075, 0.055, 0.045), 0.98)
	MeshKit.box(fp, Vector3(0.88, 0.04, 0.12), Vector3(0.0, 0.92, 0.20), opening_soot_mat, Vector3(0.0, 0.0, 0.03), false)

	# Ceppi di legna scolpiti con corteccia/venatura (diventano anneriti e cenere fredda nel 2056)
	var log_bark := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.21, 0.14), 1.0, 0.0, ProcTextures.wood_aged_grain(Color(0.34, 0.22, 0.14), Color(0.18, 0.12, 0.08))), Color(0.56, 0.65, 0.78), 0.04, Color(0.09, 0.10, 0.12))
	log_bark.normal_enabled = true
	log_bark.normal_texture = ProcTextures.wood_aged_normal()
	log_bark.normal_scale = 0.72
	log_bark.roughness_texture = ProcTextures.wood_aged_roughness()
	var log_split := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.52, 0.38, 0.24), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.12, 0.13, 0.15))
	MeshKit.cyl(fp, 0.068, 0.076, 0.62, Vector3(-0.06, 0.23, 0.05), log_bark, Vector3(0.12, 0.20, PI * 0.48), 10)
	MeshKit.cyl(fp, 0.058, 0.068, 0.56, Vector3(0.09, 0.29, 0.02), log_bark, Vector3(-0.16, -0.28, PI * 0.44), 10)
	MeshKit.cyl(fp, 0.048, 0.056, 0.46, Vector3(-0.02, 0.27, 0.12), log_bark, Vector3(0.24, 0.52, PI * 0.46), 9)
	MeshKit.box(fp, Vector3(0.08, 0.05, 0.08), Vector3(-0.34, 0.23, 0.09), log_split, Vector3(0.12, 0.20, 0.0), false)
	MeshKit.box(fp, Vector3(0.07, 0.045, 0.07), Vector3(0.32, 0.28, -0.02), log_split, Vector3(-0.16, -0.28, 0.0), false)

	# Gruppo fuoco 1956 (ciocchi leggermente incandescenti alla base, braci pulsanti morbide, fiamme multistrato, faville e scia calore lentissima)
	_fire_group_1956 = Node3D.new()
	fp.add_child(_fire_group_1956)
	_ember_mat = MeshKit.mat(Color(0.76, 0.32, 0.10), 0.78, 0.0, null, Color(0.92, 0.38, 0.10), 0.85)
	_ember_log_mat = MeshKit.mat(Color(0.24, 0.11, 0.07), 0.90, 0.0, null, Color(0.88, 0.30, 0.08), 0.64)
	MeshKit.cyl(_fire_group_1956, 0.34, 0.38, 0.04, Vector3(0.0, 0.13, 0.04), _ember_mat, Vector3.ZERO, 12)
	# 3 nuclei scolpiti leggermente incandescenti sotto i ciocchi principali + 5 tizzoni/braci morbide pulsanti (zero flare piatto)
	MeshKit.cyl(_fire_group_1956, 0.044, 0.052, 0.44, Vector3(-0.07, 0.215, 0.065), _ember_log_mat, Vector3(0.10, 0.20, PI * 0.47), 10, false)
	MeshKit.cyl(_fire_group_1956, 0.040, 0.048, 0.40, Vector3(0.09, 0.235, 0.028), _ember_log_mat, Vector3(-0.14, -0.26, PI * 0.45), 10, false)
	MeshKit.cyl(_fire_group_1956, 0.032, 0.038, 0.34, Vector3(-0.01, 0.220, 0.115), _ember_log_mat, Vector3(0.22, 0.48, PI * 0.46), 8, false)
	for coal_p in [
		Vector3(-0.18, 0.155, 0.11),
		Vector3(-0.06, 0.162, 0.15),
		Vector3(0.07, 0.158, 0.13),
		Vector3(0.19, 0.152, 0.09),
		Vector3(0.01, 0.165, 0.03),
	]:
		var coal_m := MeshKit.sphere(_fire_group_1956, 0.038, coal_p, _ember_mat, Vector3(1.25, 0.56, 0.95), false)
		coal_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fiamma stilizzata cel-shaded a 3 bande nette coerente con l'Uber-Shader (lingue affiancate non occluse, 1956 vivo, 2056 spento)
	var flame_sh := load("res://shaders/stylized_flame.gdshader") as Shader
	_flame_core_mat = ShaderMaterial.new()
	_flame_core_mat.shader = flame_sh
	_flame_core_mat.set_shader_parameter("core_color", Color(1.00, 0.99, 0.84))
	_flame_core_mat.set_shader_parameter("mid_color", Color(1.00, 0.86, 0.34))
	_flame_core_mat.set_shader_parameter("outer_color", Color(0.98, 0.54, 0.14))
	_flame_core_mat.set_shader_parameter("sway_speed", 5.2)
	_flame_core_mat.set_shader_parameter("phase_offset", 0.4)

	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = flame_sh
	_flame_mat.set_shader_parameter("core_color", Color(1.00, 0.97, 0.72))
	_flame_mat.set_shader_parameter("mid_color", Color(1.00, 0.72, 0.20))
	_flame_mat.set_shader_parameter("outer_color", Color(0.94, 0.36, 0.10))
	_flame_mat.set_shader_parameter("sway_speed", 4.6)
	_flame_mat.set_shader_parameter("phase_offset", 2.1)

	_flame_outer_mat = ShaderMaterial.new()
	_flame_outer_mat.shader = flame_sh
	_flame_outer_mat.set_shader_parameter("core_color", Color(1.00, 0.92, 0.52))
	_flame_outer_mat.set_shader_parameter("mid_color", Color(0.99, 0.60, 0.16))
	_flame_outer_mat.set_shader_parameter("outer_color", Color(0.90, 0.30, 0.09))
	_flame_outer_mat.set_shader_parameter("sway_speed", 3.9)
	_flame_outer_mat.set_shader_parameter("phase_offset", 4.2)

	for fl_pos in [
		Vector3(-0.14, 0.37, 0.04),
		Vector3(0.00, 0.46, 0.01),
		Vector3(0.14, 0.38, 0.05),
	]:
		# Lingue posteriori ambrate + lingue centrali luminose + nuclei crema in primo piano (zero auto-occlusione!)
		var fl_outer := MeshKit.cyl(_fire_group_1956, 0.010, 0.095, 0.46, fl_pos + Vector3(0.0, 0.04, -0.045), _flame_outer_mat, Vector3.ZERO, 10)
		fl_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_outer_nodes.append(fl_outer)
		var fl := MeshKit.cyl(_fire_group_1956, 0.008, 0.082, 0.38, fl_pos + Vector3(0.0, -0.01, 0.018), _flame_mat, Vector3.ZERO, 10)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_nodes.append(fl)
		var fl_core := MeshKit.cyl(_fire_group_1956, 0.005, 0.056, 0.25, fl_pos + Vector3(0.0, -0.07, 0.068), _flame_core_mat, Vector3.ZERO, 8)
		fl_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_core_nodes.append(fl_core)

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	spark_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var spark_grad := Gradient.new()
	spark_grad.offsets = PackedFloat32Array([0.0, 0.16, 0.70, 1.0])
	spark_grad.colors = PackedColorArray([
		Color(0.98, 0.72, 0.28, 0.0),
		Color(0.98, 0.68, 0.24, 0.86),
		Color(0.94, 0.46, 0.16, 0.48),
		Color(0.86, 0.34, 0.12, 0.0),
	])
	_fire_sparks = CPUParticles3D.new()
	_fire_sparks.position = Vector3(0.0, 0.34, 0.04)
	_fire_sparks.amount = 6
	_fire_sparks.lifetime = 2.4
	_fire_sparks.speed_scale = 0.52
	_fire_sparks.color_ramp = spark_grad
	_fire_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire_sparks.emission_box_extents = Vector3(0.20, 0.05, 0.10)
	_fire_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_fire_sparks.spread = 16.0
	_fire_sparks.gravity = Vector3(0.0, -0.02, 0.0)
	_fire_sparks.initial_velocity_min = 0.11
	_fire_sparks.initial_velocity_max = 0.20
	_fire_sparks.scale_amount_min = 0.70
	_fire_sparks.scale_amount_max = 1.15
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.024, 0.024)
	_fire_sparks.mesh = spark_mesh
	_fire_sparks.material_override = spark_mat
	_fire_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_sparks.emitting = true
	_fire_group_1956.add_child(_fire_sparks)

	# Sottile scia di calore/faville lentissime che sale morbida verso la cappa (solo 1956)
	var heat_grad := Gradient.new()
	heat_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.75, 1.0])
	heat_grad.colors = PackedColorArray([
		Color(0.96, 0.62, 0.26, 0.0),
		Color(0.94, 0.58, 0.24, 0.16),
		Color(0.88, 0.54, 0.28, 0.09),
		Color(0.80, 0.52, 0.30, 0.0),
	])
	var heat_mesh := QuadMesh.new()
	heat_mesh.size = Vector2(0.16, 0.16)
	_fire_heat_trail = CPUParticles3D.new()
	_fire_heat_trail.position = Vector3(0.0, 0.52, 0.02)
	_fire_heat_trail.amount = 5
	_fire_heat_trail.lifetime = 3.4
	_fire_heat_trail.speed_scale = 0.36
	_fire_heat_trail.color_ramp = heat_grad
	_fire_heat_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire_heat_trail.emission_box_extents = Vector3(0.18, 0.04, 0.06)
	_fire_heat_trail.direction = Vector3(0.0, 1.0, 0.0)
	_fire_heat_trail.spread = 11.0
	_fire_heat_trail.gravity = Vector3(0.0, 0.015, 0.0)
	_fire_heat_trail.initial_velocity_min = 0.07
	_fire_heat_trail.initial_velocity_max = 0.14
	_fire_heat_trail.scale_amount_min = 0.75
	_fire_heat_trail.scale_amount_max = 1.45
	_fire_heat_trail.mesh = heat_mesh
	_fire_heat_trail.material_override = spark_mat
	_fire_heat_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_heat_trail.emitting = true
	_fire_group_1956.add_child(_fire_heat_trail)

	# Gruppo cenere spenta 2056 (solo cenere grigio-fredda e tizzoni spenti)
	_ash_group_2056 = Node3D.new()
	_ash_group_2056.visible = false
	fp.add_child(_ash_group_2056)
	var ash_mat := MeshKit.mat(Color(0.24, 0.25, 0.28), 0.98)
	var char_mat := MeshKit.mat(Color(0.10, 0.10, 0.12), 0.98)
	MeshKit.cyl(_ash_group_2056, 0.42, 0.48, 0.05, Vector3(0.0, 0.115, 0.04), ash_mat, Vector3.ZERO, 14, false)
	for ap in [Vector3(-0.16, 0.15, 0.06), Vector3(0.02, 0.16, 0.03), Vector3(0.16, 0.14, 0.07)]:
		MeshKit.sphere(_ash_group_2056, 0.055, ap, char_mat, Vector3(1.2, 0.5, 0.9), false)

	# Radio a valvole anni '50 cliccabile sulla mensola + orologio + foto incorniciata + candelabri + lampada olio
	_radio_dial_mat = MeshKit.mat(Color(0.84, 0.66, 0.34), 0.32, 0.0, null, Color(0.92, 0.68, 0.26), 0.65)
	var radio_ip := _create_prop(self, Vector3(3.14, 1.645, -hd + 0.42), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	radio_ip.toggle_kind = "radio"
	radio_ip.paw_radius = 1.45
	radio_ip.height_tolerance = 1.90
	radio_ip.allow_bump = false
	radio_ip.radio_station_changed.connect(func(st_idx: int, _is_fut: bool) -> void:
		set_meta(&"radio_station_idx", st_idx)
	)
	ModelKit.place(radio_ip.visual_root, "radio", Vector3(0.58, 0.38, 0.28), Vector3.ZERO, 0.14, ageable_materials, {"wood": mahog, "metal": _radio_dial_mat, "metalMedium": brass}, true)
	# Cavo intrecciato della radio dal retro mensola camino alla presa in bachelite a parete
	PostApocKit.add_wall_outlet(self, Vector3(2.26, 0.28, -hd + 0.05), 0.0, ageable_materials)
	PostApocKit.build_catenary_cable(self, Vector3(2.92, 1.62, -hd + 0.07), Vector3(2.26, 0.28, -hd + 0.06), 0.02, 0.0065, ageable_materials, false)
	ModelKit.place_polyhaven(fp, "vintage_oil_lamp", Vector3(0.24, 0.42, 0.24), Vector3(0.96, 1.645, 0.16), 0.0, ageable_materials, true)

	# Orologio da camino centrale cliccabile
	var mclock_ip := _create_prop(self, Vector3(3.64, 1.645, -hd + 0.36), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	mclock_ip.toggle_kind = "clock"
	mclock_ip.paw_radius = 1.40
	mclock_ip.height_tolerance = 1.90
	mclock_ip.allow_bump = false
	MeshKit.box(mclock_ip.visual_root, Vector3(0.32, 0.26, 0.14), Vector3(0.0, 0.13, 0.0), mahog, Vector3.ZERO, false)
	MeshKit.cyl(mclock_ip.visual_root, 0.095, 0.095, 0.025, Vector3(0.0, 0.15, 0.072), MeshKit.mat(Color(0.76, 0.72, 0.62), 0.72), Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.box(mclock_ip.visual_root, Vector3(0.012, 0.06, 0.012), Vector3(0.0, 0.17, 0.088), iron, Vector3.ZERO, false)

	# Portafoto fragile sulla mensola (puo scivolare e rompersi a terra!)
	var photo_ip := _create_prop(self, Vector3(4.14, 1.645, -hd + 0.46), InteractiveProp.Behavior.FRAGILE, "both")
	photo_ip.fragile_kind = "glass"
	photo_ip.shard_color = Color(0.64, 0.70, 0.74)
	photo_ip.set_surface_rect(3.60, -hd + 0.38, 1.18, 0.36, 1.645)
	photo_ip.paw_radius = 1.40
	photo_ip.height_tolerance = 1.90
	MeshKit.box(photo_ip.visual_root, Vector3(0.20, 0.24, 0.03), Vector3(0.0, 0.12, 0.0), brass, Vector3(-0.14, -0.22, 0.0), false)
	MeshKit.box(photo_ip.visual_root, Vector3(0.15, 0.19, 0.034), Vector3(0.0, 0.12, 0.004), MeshKit.mat(Color(0.58, 0.52, 0.44), 0.78), Vector3(-0.14, -0.22, 0.0), false)

	# Braci del camino interattive nel 1956 (sbuffo scintille calde)
	var embers_ip := _create_prop(self, Vector3(3.60, 0.20, -hd + 0.55), InteractiveProp.Behavior.SPLASH_SPORE, "past")
	embers_ip.splash_kind = "embers"
	embers_ip.paw_radius = 1.45
	embers_ip.allow_bump = false

	# 6. Cuccia morbida (SOFT_CAT) e ciotola croccantini (SPLASH_SPORE) ben separate dal poggiapiedi vicino al tepore del camino
	_add_contact_shadow(Vector2(1.02, 0.94), Vector3(2.26, 0.006, -3.65), 0.42)
	var bed_ip := _create_prop(self, Vector3(2.26, 0.0, -3.65), InteractiveProp.Behavior.SOFT_CAT, "both")
	bed_ip.sound_kind = "scratch"
	bed_ip.shard_color = Color(0.46, 0.22, 0.18)
	bed_ip.bump_radius = 0.38
	bed_ip.paw_radius = 1.25
	var bed_cushion := CraftedMeshes.build_asset("cat_cushion_low", ageable_materials)
	bed_cushion.rotation.y = 0.22
	bed_ip.visual_root.add_child(bed_cushion)

	var bowl_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.60, 0.54, 0.46), 0.68), Color(0.56, 0.65, 0.78), 0.24, Color(0.17, 0.19, 0.23))
	var kibble_mat := MeshKit.mat(Color(0.36, 0.23, 0.13), 0.92)
	var bowl_ip := _create_prop(self, Vector3(1.48, 0.0, -3.72), InteractiveProp.Behavior.SPLASH_SPORE, "both")
	bowl_ip.splash_kind = "kibble"
	bowl_ip.bump_radius = 0.22
	bowl_ip.paw_radius = 1.15
	MeshKit.cyl(bowl_ip.visual_root, 0.13, 0.15, 0.065, Vector3(0.0, 0.032, 0.0), bowl_mat, Vector3.ZERO, 14)
	MeshKit.cyl(bowl_ip.visual_root, 0.105, 0.105, 0.018, Vector3(0.0, 0.055, 0.0), kibble_mat, Vector3.ZERO, 10, false)

	# 7. Divano anni '50 Poly Haven sul lato Est + 2 cuscini soffici + tavolino rotondo laterale con vaso di fiori
	_add_contact_shadow(Vector2(1.48, 2.58), Vector3(4.72, 0.006, 1.25), 0.56)
	ModelKit.place_polyhaven(self, "sofa_02", Vector3(2.22, 0.86, 0.94), Vector3(4.72, 0.0, 1.25), -PI * 0.5 + 0.06, ageable_materials)
	var cush_cols: Array[Color] = [Color(0.50, 0.24, 0.20), Color(0.34, 0.40, 0.32)]
	var cush_zs: Array[float] = [0.68, 1.68]
	for ci in range(2):
		var c_ip := _create_prop(self, Vector3(4.62, 0.46, cush_zs[ci]), InteractiveProp.Behavior.SOFT_CAT, "both")
		c_ip.sound_kind = "cushion"
		c_ip.shard_color = cush_cols[ci]
		c_ip.paw_radius = 1.30
		c_ip.bump_radius = 0.26
		var c_future_col := Color(0.17, 0.12, 0.17) if ci == 0 else Color(0.12, 0.17, 0.16)
		var c_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(cush_cols[ci], 0.94, 0.0, ProcTextures.fabric_weave(cush_cols[ci])), Color(0.56, 0.65, 0.78), 0.05, c_future_col)
		MeshKit.box(c_ip.visual_root, Vector3(0.28, 0.24, 0.34), Vector3(0.0, 0.10, 0.0), c_mat, Vector3(0.14 if ci == 0 else -0.14, 0.12, -0.22), false)

	# Tavolino vintage anni '50 accanto al divano (4.76, 0.0, 2.78, top_y = 0.52) con vaso fragile + libretto
	var side_r_sh := add_contact_shadow(self, Vector2(0.88, 0.76), 0.44, Vector3(4.76, 0.004, 2.78))
	if side_r_sh != null:
		side_r_sh.rotation.y = -0.18
	var side_r := CraftedMeshes.build_asset("side_table_vintage", ageable_materials)
	side_r.position = Vector3(4.76, 0.0, 2.78)
	side_r.rotation.y = -0.18
	side_r.scale = Vector3(1.06, 0.963, 1.08)
	add_child(side_r)

	var vase_ip := _create_prop(self, Vector3(4.74, 0.52, 2.72), InteractiveProp.Behavior.FRAGILE, "both")
	vase_ip.prop_link_id = "r1_vase"
	vase_ip.fragile_kind = "ceramic"
	vase_ip.shard_color = Color(0.46, 0.52, 0.48)
	vase_ip.stain_color = Color(0.26, 0.40, 0.52, 0.52)
	vase_ip.set_surface_rect(4.76, 2.78, 0.34, 0.34, 0.52)
	vase_ip.bump_radius = 0.14
	vase_ip.paw_radius = 1.25
	var vase_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.49, 0.46), 0.46))
	MeshKit.cyl(vase_ip.visual_root, 0.068, 0.056, 0.18, Vector3(0.0, 0.09, 0.0), vase_m, Vector3.ZERO, 12, false)
	MeshKit.cyl(vase_ip.visual_root, 0.042, 0.064, 0.07, Vector3(0.0, 0.20, 0.0), vase_m, Vector3.ZERO, 12, false)
	var stem_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.22, 0.36, 0.20), 0.90))
	var petal_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.46, 0.36), 0.84))
	for fl_i in range(3):
		var fa: float = float(fl_i) * 2.1
		MeshKit.cyl(vase_ip.visual_root, 0.008, 0.008, 0.16, Vector3(cos(fa) * 0.025, 0.28, sin(fa) * 0.025), stem_m, Vector3(sin(fa) * 0.24, 0.0, -cos(fa) * 0.24), 6, false)
		MeshKit.sphere(vase_ip.visual_root, 0.032, Vector3(cos(fa) * 0.052, 0.35, sin(fa) * 0.052), petal_m, Vector3(1.1, 0.72, 1.1), false)

	var side_book_ip := _create_prop(self, Vector3(4.84, 0.52, 2.94), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	side_book_ip.sound_kind = "book"
	side_book_ip.set_surface_rect(4.76, 2.78, 0.34, 0.34, 0.52)
	side_book_ip.bump_radius = 0.14
	MeshKit.box(side_book_ip.visual_root, Vector3(0.22, 0.032, 0.16), Vector3(0.0, 0.016, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.22, 0.18), 0.88)), Vector3(0.0, 0.28, 0.0), false)

	# 8. Tavolino basso Poly Haven davanti al divano (0.44 m reale) — ogni singolo oggetto e' InteractiveProp!
	add_contact_shadow(self, Vector2(1.12, 1.68), 0.48, Vector3(3.18, 0.021, 1.25))
	ModelKit.place_polyhaven(self, "CoffeeTable_01", Vector3(1.28, 0.44, 0.72), Vector3(3.18, 0.0, 1.25), PI * 0.5 + 0.08, ageable_materials)
	var porcelain := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.64, 0.59, 0.53), 0.52), Color(0.56, 0.65, 0.78), 0.24, Color(0.21, 0.24, 0.29))
	var clay_tea := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.54, 0.42, 0.34), 0.58), Color(0.56, 0.65, 0.78), 0.20, Color(0.18, 0.21, 0.26))
	var tea_liq := MeshKit.mat(Color(0.22, 0.11, 0.06), 0.30)

	# Teiera in gres smorzato (mai giallo acceso!) fragile e spingibile giu' dal tavolino
	var teapot_ip := _create_prop(self, Vector3(3.10, 0.44, 0.90), InteractiveProp.Behavior.FRAGILE, "past")
	teapot_ip.prop_link_id = "r1_teapot"
	teapot_ip.fragile_kind = "ceramic"
	teapot_ip.stain_kind = "tea"
	teapot_ip.mass_tier = InteractiveProp.MassTier.MEDIUM
	teapot_ip.collision_radius = 0.22
	teapot_ip.shard_color = Color(0.58, 0.48, 0.40)
	teapot_ip.stain_color = Color(0.44, 0.24, 0.10, 0.68)
	teapot_ip.stain_radius = 0.48
	teapot_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44)
	teapot_ip.bump_radius = 0.16
	MeshKit.sphere(teapot_ip.visual_root, 0.090, Vector3(0.0, 0.082, 0.0), clay_tea, Vector3(1.0, 0.82, 1.0), false)
	MeshKit.cyl(teapot_ip.visual_root, 0.044, 0.052, 0.032, Vector3(0.0, 0.148, 0.0), clay_tea, Vector3.ZERO, 12, false)
	MeshKit.sphere(teapot_ip.visual_root, 0.018, Vector3(0.0, 0.172, 0.0), brass, Vector3.ONE, false)
	MeshKit.cyl(teapot_ip.visual_root, 0.012, 0.022, 0.092, Vector3(0.088, 0.096, 0.0), clay_tea, Vector3(0.0, 0.0, -0.82), 8, false)
	MeshKit.cyl(teapot_ip.visual_root, 0.010, 0.010, 0.085, Vector3(-0.090, 0.088, 0.0), clay_tea, Vector3(0.0, 0.0, 0.32), 6, false)
	_teapot_ip = teapot_ip

	# Sottile filo di vapore caldo dalla teiera/tazzina (1956, si ferma subito se la teiera si rompe o cade)
	_tea_steam_mat = StandardMaterial3D.new()
	_tea_steam_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	_tea_steam_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_tea_steam_mat.vertex_color_use_as_albedo = true
	_tea_steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tea_steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tea_steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_tea_steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var tea_grad := Gradient.new()
	tea_grad.offsets = PackedFloat32Array([0.0, 0.24, 0.72, 1.0])
	tea_grad.colors = PackedColorArray([
		Color(0.96, 0.92, 0.86, 0.0),
		Color(0.96, 0.92, 0.86, 0.28),
		Color(0.94, 0.90, 0.84, 0.14),
		Color(0.94, 0.90, 0.84, 0.0),
	])
	var tea_quad := QuadMesh.new()
	tea_quad.size = Vector2(0.085, 0.085)
	_tea_steam_particles = CPUParticles3D.new()
	_tea_steam_particles.position = Vector3(3.18, 0.62, 0.90)
	_tea_steam_particles.amount = 4
	_tea_steam_particles.lifetime = 2.6
	_tea_steam_particles.speed_scale = 0.68
	_tea_steam_particles.color_ramp = tea_grad
	_tea_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_tea_steam_particles.emission_box_extents = Vector3(0.03, 0.02, 0.03)
	_tea_steam_particles.direction = Vector3(0.0, 1.0, 0.0)
	_tea_steam_particles.spread = 12.0
	_tea_steam_particles.gravity = Vector3(0.0, 0.012, 0.0)
	_tea_steam_particles.initial_velocity_min = 0.05
	_tea_steam_particles.initial_velocity_max = 0.09
	_tea_steam_particles.scale_amount_min = 0.75
	_tea_steam_particles.scale_amount_max = 1.35
	_tea_steam_particles.mesh = tea_quad
	_tea_steam_particles.material_override = _tea_steam_mat
	_tea_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tea_steam_particles)

	# 2 Tazzine con piattino fragili + zuccheriera sul tavolino
	var cup_positions: Array[Vector3] = [Vector3(3.32, 0.44, 0.98), Vector3(3.28, 0.44, 1.24)]
	for cup_idx in range(cup_positions.size()):
		var cp: Vector3 = cup_positions[cup_idx]
		var cup_ip := _create_prop(self, cp, InteractiveProp.Behavior.FRAGILE, "past")
		cup_ip.prop_link_id = "r1_cup_%d" % cup_idx
		cup_ip.fragile_kind = "ceramic"
		cup_ip.stain_kind = "tea"
		cup_ip.mass_tier = InteractiveProp.MassTier.LIGHT
		cup_ip.collision_radius = 0.17
		cup_ip.shard_color = Color(0.64, 0.59, 0.53)
		cup_ip.stain_color = Color(0.44, 0.24, 0.10, 0.62)
		cup_ip.stain_radius = 0.36
		cup_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44)
		cup_ip.bump_radius = 0.13
		MeshKit.cyl(cup_ip.visual_root, 0.078, 0.056, 0.014, Vector3(0.0, 0.008, 0.0), porcelain, Vector3.ZERO, 12, false)
		MeshKit.cyl(cup_ip.visual_root, 0.048, 0.036, 0.058, Vector3(0.0, 0.042, 0.0), porcelain, Vector3.ZERO, 12, false)
		MeshKit.cyl(cup_ip.visual_root, 0.041, 0.041, 0.005, Vector3(0.0, 0.062, 0.0), tea_liq, Vector3.ZERO, 10, false)

	var sugar_ip := _create_prop(self, Vector3(3.24, 0.44, 0.72), InteractiveProp.Behavior.FRAGILE, "past")
	sugar_ip.prop_link_id = "r1_sugar"
	sugar_ip.fragile_kind = "ceramic"
	sugar_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	sugar_ip.collision_radius = 0.16
	sugar_ip.shard_color = Color(0.64, 0.59, 0.53)
	sugar_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44)
	sugar_ip.bump_radius = 0.12
	MeshKit.sphere(sugar_ip.visual_root, 0.055, Vector3(0.0, 0.048, 0.0), porcelain, Vector3(1.0, 0.85, 1.0), false)
	MeshKit.sphere(sugar_ip.visual_root, 0.014, Vector3(0.0, 0.098, 0.0), brass, Vector3.ONE, false)

	# Giornale / rivista planante + pila di libri spingibili + posacenere in vetro sul tavolino
	var paper_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.60, 0.55, 0.46), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.19, 0.22, 0.27))
	var news_ip := _create_prop(self, Vector3(3.22, 0.446, 1.54), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	news_ip.prop_link_id = "r1_newspaper"
	news_ip.is_paper = true
	news_ip.sound_kind = "paper"
	news_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.446)
	news_ip.bump_radius = 0.16
	MeshKit.box(news_ip.visual_root, Vector3(0.26, 0.016, 0.34), Vector3.ZERO, paper_m, Vector3(0, 0.22, 0), false)
	MeshKit.box(news_ip.visual_root, Vector3(0.20, 0.006, 0.07), Vector3(0.0, 0.011, -0.08), MeshKit.mat(Color(0.18, 0.16, 0.15), 0.94), Vector3(0, 0.22, 0), false)

	var ash_ip := _create_prop(self, Vector3(3.38, 0.44, 1.72), InteractiveProp.Behavior.FRAGILE, "both")
	ash_ip.prop_link_id = "r1_ashtray"
	ash_ip.fragile_kind = "glass"
	ash_ip.shard_color = Color(0.54, 0.64, 0.62)
	ash_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44)
	ash_ip.bump_radius = 0.12
	MeshKit.cyl(ash_ip.visual_root, 0.068, 0.056, 0.028, Vector3(0.0, 0.014, 0.0), MeshKit.mat(Color(0.42, 0.54, 0.50), 0.28), Vector3.ZERO, 12, false)

	var book_colors: Array[Color] = [Color(0.36, 0.19, 0.14), Color(0.50, 0.42, 0.28), Color(0.20, 0.26, 0.23)]
	for bi in range(3):
		var bk_ip := _create_prop(self, Vector3(3.04 + float(bi) * 0.018, 0.44 + float(bi) * 0.032, 1.22), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		bk_ip.prop_link_id = "r1_book_%d" % bi
		bk_ip.sound_kind = "book"
		bk_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44 + float(bi) * 0.032)
		bk_ip.bump_radius = 0.15
		MeshKit.box(bk_ip.visual_root, Vector3(0.28 - float(bi) * 0.022, 0.030, 0.22), Vector3(0.0, 0.015, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(book_colors[bi], 0.92)), Vector3(0.0, float(bi) * 0.16 - 0.10, 0.0), false)

	# Libro aperto con pagine morbide e segnalibro + occhiali da lettura in ottone sul tavolino vicino al divano
	var open_bk := Node3D.new()
	open_bk.position = Vector3(3.04, 0.444, 1.44)
	open_bk.rotation.y = -0.32
	add_child(open_bk)
	var ob_cover := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.34, 0.14, 0.15), 0.90), Color(0.56, 0.65, 0.78), 0.05, Color(0.14, 0.08, 0.10))
	var ob_ribbon := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.18, 0.16), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.16, 0.08, 0.10))
	MeshKit.box(open_bk, Vector3(0.28, 0.008, 0.20), Vector3(0.0, 0.004, 0.0), ob_cover, Vector3.ZERO, false)
	MeshKit.box(open_bk, Vector3(0.132, 0.012, 0.184), Vector3(-0.068, 0.014, 0.0), paper_m, Vector3(0.0, 0.0, 0.09), false)
	MeshKit.box(open_bk, Vector3(0.132, 0.012, 0.184), Vector3(0.068, 0.014, 0.0), paper_m, Vector3(0.0, 0.0, -0.09), false)
	MeshKit.box(open_bk, Vector3(0.012, 0.004, 0.22), Vector3(0.004, 0.014, 0.025), ob_ribbon, Vector3(0.0, 0.14, 0.0), false)
	# Occhiali da lettura in ottone brunito ripiegati accanto al libro aperto
	var glasses := Node3D.new()
	glasses.position = Vector3(3.26, 0.444, 1.38)
	glasses.rotation.y = 0.58
	add_child(glasses)
	var lens_m := MeshKit.optical_glass_mat(Color(0.76, 0.80, 0.84), 0.0, 0.14, 0.42, 0.16, 1.5)
	for gx in [-0.026, 0.026]:
		MeshKit.cyl(glasses, 0.019, 0.019, 0.006, Vector3(gx, 0.006, 0.0), brass, Vector3.ZERO, 12, false)
		MeshKit.cyl(glasses, 0.015, 0.015, 0.007, Vector3(gx, 0.006, 0.0), lens_m, Vector3.ZERO, 12, false)
	MeshKit.box(glasses, Vector3(0.018, 0.005, 0.005), Vector3(0.0, 0.007, -0.002), brass, Vector3.ZERO, false)
	MeshKit.box(glasses, Vector3(0.004, 0.005, 0.095), Vector3(-0.044, 0.007, 0.046), brass, Vector3(0.0, 0.16, 0.0), false)
	MeshKit.box(glasses, Vector3(0.004, 0.005, 0.095), Vector3(0.044, 0.007, 0.046), brass, Vector3(0.0, -0.18, 0.0), false)

	# 2056: tazzina sbeccata sul bordo del tavolino pronta a cadere al tocco di Nyx
	var cup2056_ip := _create_prop(self, Vector3(3.02, 0.44, 1.62), InteractiveProp.Behavior.FRAGILE, "future")
	cup2056_ip.fragile_kind = "ceramic"
	cup2056_ip.shard_color = Color(0.50, 0.52, 0.55)
	cup2056_ip.set_surface_rect(3.18, 1.25, 0.38, 0.64, 0.44)
	cup2056_ip.bump_radius = 0.12
	MeshKit.cyl(cup2056_ip.visual_root, 0.048, 0.036, 0.056, Vector3(0.0, 0.028, 0.0), MeshKit.mat(Color(0.21, 0.23, 0.28), 0.92), Vector3.ZERO, 10, false)

	# Pantofole scivolabili vicino al divano
	var shoe_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.16, 0.12), 0.95))
	for si in range(2):
		var sp_ip := _create_prop(self, Vector3(3.92 + float(si) * 0.34, 0.0, 2.16 + float(si) * 0.08), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		sp_ip.prop_link_id = "r1_slipper_%d" % si
		sp_ip.sound_kind = "cushion"
		sp_ip.bump_radius = 0.18
		MeshKit.box(sp_ip.visual_root, Vector3(0.34, 0.10, 0.15), Vector3(0.0, 0.05, 0.0), shoe_mat, Vector3(0.0, 0.22 if si == 0 else -0.16, 0.0), false)

	# Cavo della piantana steso esattamente a terra (y = 0.012) verso il battiscopa Est
	var cord_mat := MeshKit.mat(Color(0.09, 0.09, 0.10), 0.96)
	MeshKit.cyl(self, 0.011, 0.011, 1.18, Vector3(5.54, 0.012, -0.65), cord_mat, Vector3(0.0, 0.0, PI * 0.5), 8)

	# 9. Piantana d'angolo cliccabile (accende/spegne luce nel 1956, paralume bordeaux polveroso spento nel 2056)
	_add_contact_shadow(Vector2(0.70, 0.70), Vector3(4.95, 0.006, -0.65), 0.48)
	_lamp_shade_mat = MeshKit.mat(Color(0.75, 0.62, 0.44), 1.0, 0.0, ProcTextures.fabric_linen(Color(0.76, 0.72, 0.66)), Color(0.84, 0.58, 0.26), 0.68)
	_lamp_shade_mat.normal_enabled = true
	_lamp_shade_mat.normal_texture = ProcTextures.linen_normal()
	_lamp_shade_mat.normal_scale = 0.28
	_lamp_shade_mat.roughness = 1.0
	_lamp_shade_mat.roughness_texture = ProcTextures.linen_roughness()
	_lamp_shade_mat.backlight_enabled = true
	_lamp_shade_mat.backlight = Color(0.96, 0.72, 0.34)
	var lamp_ip := _create_prop(self, Vector3(4.95, 0.0, -0.65), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	lamp_ip.toggle_kind = "lamp"
	lamp_ip.paw_radius = 1.40
	lamp_ip.allow_bump = false
	ModelKit.place(lamp_ip.visual_root, "lampRoundFloor", Vector3(0.56, 1.88, 0.56), Vector3.ZERO, 0.0, ageable_materials, {"metal": brass, "lamp": _lamp_shade_mat}, true)
	# Cavo elettrico intrecciato della piantana verso la presa a parete Est
	PostApocKit.add_wall_outlet(self, Vector3(hw - 0.05, 0.24, -1.02), -PI * 0.5, ageable_materials)
	PostApocKit.build_catenary_cable(self, Vector3(5.05, 0.02, -0.68), Vector3(hw - 0.07, 0.24, -1.02), 0.05, 0.0088, ageable_materials, false)

	# 10. Illuminazione 1956 semplificata a 2 protagoniste nette: finestra tardo pomeriggio + camino ambra caldo
	_add_warm_spot(Vector3(3.60, 0.96, -4.16), Vector3(2.45, 0.0, -1.75), Color(1.0, 0.68, 0.22), 3.85, 6.6, 64.0, 1.40, true, true)
	_add_warm_light(Vector3(3.60, 0.54, -4.45), Color(1.0, 0.72, 0.26), 2.55, 3.8, 1.75, false, 0.0, true)
	var floor_lamp_light := _add_warm_light(Vector3(4.78, 1.72, -0.62), Color(1.0, 0.78, 0.50), 0.16, 2.2, 2.0, false, 0.0)
	_add_lamp_halo(Vector3(3.60, 0.44, -4.64), Color(1.0, 0.76, 0.28), 1.15, 0.22)
	_add_lamp_halo(Vector3(4.95, 1.66, -0.65), Color(0.96, 0.78, 0.44), 0.62, 0.09)
	_add_lamp_halo(Vector3(4.56, 1.88, -4.70), Color(0.96, 0.70, 0.32), 0.42, 0.08)
	lamp_ip.toggle_light = floor_lamp_light
	if lamp_halos.size() >= 2:
		lamp_ip.toggle_halo = lamp_halos[1].get("mesh") as MeshInstance3D
	_add_lamp_moths_1956(Vector3(4.95, 1.72, -0.65), floor_lamp_light, 3)

	_add_moon_spot(Vector3(-3.35, 3.35, -4.65), Vector3(-0.65, 0.0, 0.75), Color(0.64, 0.80, 0.98), 1.92, 12.6, 54.0, 1.30, true)
	_add_moon_light(Vector3(-3.65, 2.65, -4.35), Color(0.46, 0.66, 0.94), 0.58, 6.4, 1.45, 0.0)
	_add_moon_light(Vector3(-5.25, 0.95, -4.15), Color(0.24, 0.78, 0.62), 0.36, 4.4, 1.55, 0.0)
	_add_moon_light(Vector3(-5.10, 1.05, -0.95), Color(0.24, 0.78, 0.64), 0.32, 3.8, 1.58, 0.0)
	_add_moon_light(Vector3(5.25, 0.95, -3.35), Color(0.24, 0.78, 0.62), 0.34, 4.2, 1.55, 0.0)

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
	_add_drifting_leaves_2056(Vector3(-3.35, 0.014, -4.18), Vector3(0.40, 0.0, 0.92), 3)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(-5.10, 1.48, -hd + 0.03), 0.0, Vector2(1.45, 0.96), 0.66)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(hw - 0.03, 1.42, -3.25), -PI * 0.5, Vector2(1.32, 0.88), 0.58)
	# --- 1956: Casa calda e abitata (con set dressing ricco e tutto reattivo) ---
	PostApocKit.add_firewood_and_poker(past_decor_root, Vector3(5.15, 0.0, -4.15), -0.35, ageable_materials)
	PostApocKit.add_book_stack(past_decor_root, Vector3(-4.85, 0.0, -2.55), 0.28, ageable_materials)
	# Fuliggine morbida sopra l'apertura del camino (1956 + 2056)
	PostApocKit.add_soot_decal(self, Vector3(3.60, 1.18, -hd + 0.67), 0.0, Vector2(1.24, 0.56), 0.52)
	PostApocKit.add_soot_decal(self, Vector3(3.60, 0.52, -hd + 0.67), 0.0, Vector2(1.08, 0.72), 0.44)
	# 2 Candelabri spingibili sulla mensola del camino (1956 vivi, 2056 spenti/mozzati/impolverati)
	for cx in [2.66, 4.44]:
		var cdl_ip := _create_prop(past_decor_root, Vector3(cx, 1.645, -4.74), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
		cdl_ip.sound_kind = "tin"
		cdl_ip.set_surface_rect(3.60, -4.82, 1.18, 0.36, 1.645)
		cdl_ip.paw_radius = 1.40
		cdl_ip.height_tolerance = 1.90
		var cdl_vis := PostApocKit.add_candlestick(cdl_ip.visual_root, Vector3.ZERO, ageable_materials)
		var cdl_fp := cdl_vis.get_node_or_null("FlamePivot") as Node3D
		register_reactive_flame(cdl_fp)
		PostApocKit.add_extinguished_candlestick_2056(future_ruin_root, Vector3(cx, 1.645, -4.74), 0.92 if cx < 3.5 else 1.28)
	# 2056: ragnatele fini 3D, carta scollata sotto finestra rotta, vetri scuri, 8 foglie curve e polvere al battiscopa
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(2.38, 1.64, -hd + 0.62), Vector3(0.0, 0.25, 0.0), 0.68, 0))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(4.82, 1.62, -hd + 0.62), Vector3(0.0, -PI * 0.5 - 0.22, 0.0), 0.64, 1))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(-hw + 0.08, 3.68, -hd + 0.08), Vector3(0.0, PI * 0.25, 0.0), 0.86, 2))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(hw - 0.12, 2.02, -0.58), Vector3(0.0, -PI * 0.72, 0.0), 0.62, 0))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(-4.52, 2.08, -hd + 0.04), 0.0, 0.15, 0.56, 1.0, Color(0.24, 0.31, 0.28))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(-2.72, 1.96, -hd + 0.04), 0.0, 0.13, 0.44, -1.0, Color(0.23, 0.30, 0.27))
	PostApocKit.add_glass_shards_2056(future_ruin_root, Vector3(-3.65, 0.0, -hd + 0.45), 8, 11)
	PostApocKit.add_curved_dry_leaves_2056(future_ruin_root, Vector3(-3.55, 0.0, -hd + 1.08), 1.95, 1.55, 8, 17)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-3.65, 0.008, -hd + 0.18), 0.0, 3.2)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(hw - 0.18, 0.008, -1.15), -PI * 0.5, 4.4)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-hw + 0.18, 0.008, 1.45), PI * 0.5, 3.6)
	# Contrasto caldo/freddo noir (2056): lieve rimbalzo ambra/sodio sullo stipite finestra + ombre liquide pioggia + telo antipolvere su metà divano
	var r1_sod := OmniLight3D.new()
	r1_sod.position = Vector3(-3.65, 2.55, -hd + 0.45)
	r1_sod.light_color = Color(0.86, 0.56, 0.28)
	r1_sod.light_energy = 0.13
	r1_sod.light_specular = 0.0
	r1_sod.omni_range = 2.6
	r1_sod.omni_attenuation = 1.9
	r1_sod.shadow_enabled = false
	future_ruin_root.add_child(r1_sod)
	PostApocKit.add_rain_caustics_2056(future_ruin_root, Vector3(-3.45, 0.016, -2.55), Vector2(2.45, 2.15), Vector3.ZERO, 0.11)
	PostApocKit.add_dust_sheet_2056(future_ruin_root, Vector3(4.72, 0.0, 0.72), -PI * 0.5 + 0.06, Vector3(1.16, 0.62, 0.96))
	PostApocKit.add_door_mat(past_decor_root, Vector3(0.0, 0.0, -4.12), 0.0, Vector2(1.48, 0.72), Color(0.28, 0.22, 0.19), ageable_materials)
	var throw_ip := _create_prop(past_decor_root, Vector3(4.56, 0.43, 1.76), InteractiveProp.Behavior.SOFT_CAT, "past")
	throw_ip.sound_kind = "cushion"
	throw_ip.shard_color = Color(0.46, 0.32, 0.22)
	PostApocKit.add_folded_throw(throw_ip.visual_root, Vector3.ZERO, 0.18, Color(0.46, 0.32, 0.22), ageable_materials)

	# Pianta in vaso viva che oscilla al tocco
	var plant1_ip := _create_prop(past_decor_root, Vector3(5.32, 0.0, 3.45), InteractiveProp.Behavior.SWAY_TILT, "past")
	plant1_ip.sound_kind = "foliage"
	plant1_ip.bump_radius = 0.36
	BotanyKit.create_potted_plant(plant1_ip.visual_root, Vector3.ZERO, 1.05, false, ageable_materials, 11)

	# Cesto in vimini con gomitoli vicino alla libreria + sgabello basso con libri e tazza
	var wicker_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.34, 0.22), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.18, 0.21, 0.26))
	var basket_ip := _create_prop(past_decor_root, Vector3(-4.42, 0.0, 1.18), InteractiveProp.Behavior.SOFT_CAT, "past")
	basket_ip.sound_kind = "scratch"
	basket_ip.shard_color = Color(0.68, 0.36, 0.26)
	basket_ip.bump_radius = 0.28
	MeshKit.cyl(basket_ip.visual_root, 0.24, 0.19, 0.24, Vector3(0.0, 0.12, 0.0), wicker_m, Vector3.ZERO, 12)
	MeshKit.sphere(basket_ip.visual_root, 0.085, Vector3(-0.06, 0.24, 0.03), MeshKit.mat(Color(0.68, 0.26, 0.22), 0.94), Vector3.ONE, false)
	MeshKit.sphere(basket_ip.visual_root, 0.078, Vector3(0.07, 0.23, -0.04), MeshKit.mat(Color(0.68, 0.56, 0.28), 0.94), Vector3.ONE, false)
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(-4.04, 0.0, 1.44), "past", Color(0.68, 0.54, 0.26))

	# Cesta in vimini aperta a terra ("If I fits, I sits", CraftedMeshes wicker_basket) + cassettiera bassa con cassetto-gradino e finta chiave
	add_cat_box(Vector3(-2.55, 0.0, 2.35), Vector3(0.68, 0.24, 0.56), "wicker", 0.22, "both", null, true)
	add_contact_shadow(self, Vector2(0.98, 0.86), 0.44, Vector3(-2.55, 0.021, 2.35))
	var low_cab := Node3D.new()
	low_cab.position = Vector3(1.55, 0.0, -4.65)
	add_child(low_cab)
	_add_contact_shadow(Vector2(0.86, 0.62), Vector3(1.55, 0.006, -4.65), 0.42)
	MeshKit.box(low_cab, Vector3(0.76, 0.52, 0.52), Vector3(0.0, 0.26, 0.0), walnut)
	MeshKit.box(low_cab, Vector3(0.80, 0.04, 0.56), Vector3(0.0, 0.53, 0.0), mahog)
	var r1_dr_ip := _create_prop(self, Vector3(1.55, 0.30, -4.38), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	r1_dr_ip.toggle_kind = "drawer"
	r1_dr_ip.slide_offset = Vector3(0.0, 0.0, 0.46)
	r1_dr_ip.drawer_size = Vector3(0.58, 0.14, 0.46)
	r1_dr_ip.drawer_top_offset_y = 0.08
	r1_dr_ip.drawer_toy_kind = "fake_key"
	r1_dr_ip.toggle_node = r1_dr_ip.visual_root
	r1_dr_ip.paw_radius = 1.25
	r1_dr_ip.allow_bump = false
	MeshKit.box(r1_dr_ip.visual_root, Vector3(0.58, 0.14, 0.045), Vector3.ZERO, mahog, Vector3.ZERO, false)
	MeshKit.box(r1_dr_ip.visual_root, Vector3(0.54, 0.025, 0.44), Vector3(0.0, -0.055, -0.22), walnut, Vector3.ZERO, false)
	MeshKit.box(r1_dr_ip.visual_root, Vector3(0.03, 0.12, 0.44), Vector3(-0.26, 0.0, -0.22), walnut, Vector3.ZERO, false)
	MeshKit.box(r1_dr_ip.visual_root, Vector3(0.03, 0.12, 0.44), Vector3(0.26, 0.0, -0.22), walnut, Vector3.ZERO, false)
	MeshKit.cyl(r1_dr_ip.visual_root, 0.020, 0.020, 0.038, Vector3(0.0, 0.0, 0.036), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)

	# Sgabello basso a Sud-Ovest (-4.92, 0.0, 2.48) con pila di libri e tazza fragile
	var low_stool := Node3D.new()
	low_stool.position = Vector3(-4.92, 0.0, 2.48)
	low_stool.rotation.y = deg_to_rad(11.0)
	add_child(low_stool)
	_add_contact_shadow(Vector2(0.58, 0.58), Vector3(-4.92, 0.006, 2.48), 0.38)
	MeshKit.cyl(low_stool, 0.24, 0.24, 0.04, Vector3(0.0, 0.40, 0.0), walnut, Vector3.ZERO, 12)
	for s_ang in [0.4, 2.5, 4.6]:
		MeshKit.cyl(low_stool, 0.022, 0.018, 0.40, Vector3(cos(s_ang) * 0.15, 0.20, sin(s_ang) * 0.15), dark_trim, Vector3.ZERO, 8)
	var stool_mug_ip := _create_prop(self, Vector3(-4.86, 0.42, 2.44), InteractiveProp.Behavior.FRAGILE, "both")
	stool_mug_ip.fragile_kind = "ceramic"
	stool_mug_ip.shard_color = Color(0.58, 0.46, 0.38)
	stool_mug_ip.set_surface_rect(-4.92, 2.48, 0.22, 0.22, 0.42)
	stool_mug_ip.bump_radius = 0.12
	MeshKit.cyl(stool_mug_ip.visual_root, 0.046, 0.040, 0.072, Vector3(0.0, 0.036, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.44, 0.36), 0.62)), Vector3.ZERO, 10, false)
	var stool_bk_ip := _create_prop(self, Vector3(-4.98, 0.42, 2.56), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	stool_bk_ip.sound_kind = "book"
	stool_bk_ip.set_surface_rect(-4.92, 2.48, 0.22, 0.22, 0.42)
	MeshKit.box(stool_bk_ip.visual_root, Vector3(0.24, 0.036, 0.18), Vector3(0.0, 0.018, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.26, 0.34, 0.28), 0.90)), Vector3(0.0, 0.32, 0.0), false)

	# Appendiabiti e portaombrelli vicino alla porta Nord (-1.75, 0.0, -4.62)
	add_contact_shadow(self, Vector2(0.56, 0.56), 0.42, Vector3(-1.75, 0.004, -4.62))
	var rack_ip := _create_prop(self, Vector3(-1.75, 0.0, -4.62), InteractiveProp.Behavior.SWAY_TILT, "both")
	rack_ip.sound_kind = "cushion"
	rack_ip.bump_radius = 0.24
	rack_ip.paw_radius = 1.30
	MeshKit.cyl(rack_ip.visual_root, 0.18, 0.22, 0.04, Vector3(0.0, 0.02, 0.0), dark_trim, Vector3.ZERO, 12)
	MeshKit.cyl(rack_ip.visual_root, 0.028, 0.034, 1.72, Vector3(0.0, 0.88, 0.0), walnut, Vector3.ZERO, 10)
	MeshKit.box(rack_ip.visual_root, Vector3(0.30, 0.62, 0.14), Vector3(0.06, 1.32, 0.04), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.26, 0.24), 0.94)), Vector3(0.0, 0.18, -0.06), false)
	MeshKit.cyl(rack_ip.visual_root, 0.16, 0.17, 0.03, Vector3(0.0, 1.76, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.22, 0.16), 0.92)), Vector3(0.08, 0.0, -0.10), 12, false)
	MeshKit.cyl(rack_ip.visual_root, 0.10, 0.09, 0.44, Vector3(0.28, 0.22, 0.06), brass, Vector3.ZERO, 10, false)

	# 3 Quadri extra sulle pareti Est e Ovest (tutti cablati automaticamente da _wire_default_room_props!)
	_add_painting(Vector3(hw - 0.07, 2.32, 1.25), -PI * 0.5, Vector2(1.18, 0.82), 1, 0.14)
	_add_painting(Vector3(hw - 0.07, 2.18, -2.25), -PI * 0.5, Vector2(0.76, 0.92), 3, -0.16)
	_add_painting(Vector3(-hw + 0.07, 2.62, -3.25), PI * 0.5, Vector2(0.84, 0.68), 2, 0.12)

	# --- 2056: Natura raggruppata lungo i perimetri (camino, finestra, angoli; centro pulito) ---
	PostApocKit.add_ash_wood_2056(future_ruin_root, Vector3(5.15, 0.0, -4.15), -0.35)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(3.45, 0.0, -3.72), 1.12, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.45, 0.0, -4.35), 0.95, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.35, 0.0, 3.45), 1.02, false)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(5.32, 0.0, 3.45), 0.65)
	# Edera e muschio discreti sull'angolo del camino spento nel 2056
	var hearth_ivy: Array[Vector3] = [
		Vector3(2.86, 1.66, -4.22),
		Vector3(2.74, 1.12, -4.18),
		Vector3(2.82, 0.56, -4.12),
		Vector3(2.96, 0.08, -3.96),
	]
	BotanyKit.create_ivy_tendril(future_ruin_root, hearth_ivy, 0.022, 0.008, 6, "future", 107)
	BotanyKit.create_moss_patch(future_ruin_root, Vector3(3.04, 1.66, -4.32), Vector3.ZERO, Vector2(0.52, 0.34), true)
	BotanyKit.create_moss_patch(future_ruin_root, Vector3(2.94, 0.02, -3.86), Vector3(0.0, 0.5, 0.0), Vector2(0.46, 0.38), true)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(1.55, 0.0, -4.85), 0.14, Vector2(0.74, 0.56))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(-4.58, 0.0, 3.35), 0.52)
	# Usura 2056: tazzina sbeccata caduta e libro semi-aperto accanto al tavolino da salotto
	var chipped_porc := MeshKit.mat(Color(0.21, 0.23, 0.28), 0.92)
	MeshKit.cyl(future_ruin_root, 0.044, 0.034, 0.054, Vector3(2.86, 0.036, 1.42), chipped_porc, Vector3(0.0, 0.42, PI * 0.46), 10, false)
	MeshKit.box(future_ruin_root, Vector3(0.28, 0.032, 0.22), Vector3(2.62, 0.016, 0.68), walnut, Vector3(0.0, 0.58, 0.06), false)
	# Micro-storia 2056: sbiaditi graffi d'artiglio sul legno basso accanto allo stipite della porta Nord
	var r1_claw_mat := StandardMaterial3D.new()
	r1_claw_mat.albedo_texture = ProcTextures.claw_scratches_decal()
	r1_claw_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r1_claw_mat.roughness = 0.94
	r1_claw_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var r1_claw := MeshKit.plane(future_ruin_root, Vector2(0.32, 0.42), Vector3(-1.46, 0.34, -hd + 0.115), r1_claw_mat, Vector3(PI * 0.5, 0.0, 0.0))
	r1_claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

	# --- Oggetti leggeri spingibili, macchia cenere camino 2056 & gomitolo vivente che si srotola ---
	ambient_interactables.add_stain_zone(Vector3(3.60, 0.0, -4.08), 0.74, "ash", Color(0.38, 0.40, 0.44, 0.72), "future", true)
	var yarn1_col := Color(0.46, 0.18, 0.20)
	var yarn1_ip := _create_prop(self, Vector3(-0.72, 0.115, 2.15), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	yarn1_ip.prop_link_id = "r1_living_yarn"
	yarn1_ip.is_yarn_ball = true
	yarn1_ip.yarn_color = yarn1_col
	yarn1_ip.roll_mode = true
	yarn1_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	yarn1_ip.collision_radius = 0.17
	yarn1_ip.bump_radius = 0.16
	yarn1_ip.floor_y = 0.115
	yarn1_ip.sound_kind = "cushion"
	var y1_m := StandardMaterial3D.new()
	y1_m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	y1_m.albedo_texture = ProcTextures.yarn_ball_tex(yarn1_col, false)
	y1_m.normal_enabled = true
	y1_m.normal_texture = ProcTextures.yarn_ball_normal()
	y1_m.normal_scale = 0.85
	y1_m.roughness = 0.94
	y1_m.metallic = 0.0
	MeshKit.sphere(yarn1_ip.visual_root, 0.115, Vector3.ZERO, y1_m, Vector3.ONE, false)
	ambient_interactables.add_pushable_prop("book", Vector3(-3.25, 0.0, 1.55), "both", Color(0.24, 0.34, 0.26))
	ambient_interactables.add_pushable_prop("cup", Vector3(2.45, 0.0, 2.15), "future")
	ambient_interactables.add_pushable_prop("brick_shard", Vector3(2.65, 0.0, -2.55), "future")
	ambient_interactables.add_pushable_prop("pot_shard", Vector3(4.65, 0.0, 3.05), "future")
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(0.35, 0.0, 1.15), 2.25, "both")
	ambient_interactables.add_paw_spot("scratch_chair", Vector3(4.30, 0.0, 1.25), 1.45, "both")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(2.26, 0.0, -3.65), 1.25, "past")
	ambient_interactables.add_paw_spot("cozy_hearth", Vector3(3.60, 0.0, -3.65), 1.55, "past")

	era_props = EraProps.new()
	era_props.build_for_room("room1", ageable_materials)
	add_child(era_props)
	# Dettagli architettonici & casa vissuta anni '50 (zero collisioni, 1956 <-> 2056 via ageable_materials)
	LivedInKit.add_cast_iron_radiator(self, Vector3(-3.65, 0.0, -hd + 0.14), 0.0, 1.32, ageable_materials)
	LivedInKit.add_wall_switch(self, Vector3(1.16, 1.28, -hd + 0.03), 0.0, ageable_materials)
	LivedInKit.add_fireplace_tools(self, Vector3(4.65, 0.0, -hd + 0.72), -0.35, ageable_materials)
	LivedInKit.add_firewood_basket(self, Vector3(2.45, 0.0, -hd + 0.85), 0.42, ageable_materials)
	LivedInKit.add_coat_rack(self, Vector3(-1.32, 0.0, -hd + 0.56), ageable_materials)
	LivedInKit.add_magazine_rack(self, Vector3(3.92, 0.0, 2.48), -0.58, ageable_materials)
	LivedInKit.add_gallery_wall(self, Vector3(-hw + 0.04, 2.48, 2.38), PI * 0.5, ageable_materials)

	_wire_default_room_props()

	# Signifier discreti sui soli oggetti attivi dell'enigma (si spengono a passo completato)
	_register_puzzle_signifier("water_pitcher", _pot_intact, Vector3(0.0, 0.46, 0.0), "past")
	_register_puzzle_signifier("bronze_statue", _statue_top, Vector3(0.0, 0.56, 0.0), "future")
	_register_puzzle_signifier("door_key_pickup", _door_key_world, Vector3(0.0, 0.24, 0.0), "future")
	_register_puzzle_signifier("parlor_door_unlock", exit_door_rig.get("root") as Node3D, Vector3(0.0, 1.15, 0.26), "future")

	_build_parkour_islands_r1()
	add_reactive_fireflies_2056([
		Vector3(-3.35, 1.15, -2.55),
		Vector3(-1.45, 0.85, -1.95),
		Vector3(0.85, 1.25, -2.15),
		Vector3(2.85, 0.92, -0.45),
		Vector3(-2.65, 1.05, 1.45),
	])


func _build_parkour_islands_r1() -> void:
	_ensure_era_roots()
	var velvet := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.16, 0.18), 0.92), Color(0.56, 0.65, 0.78), 0.05, Color(0.15, 0.10, 0.15))
	velvet.normal_enabled = true
	velvet.normal_texture = ProcTextures.velvet_normal()
	velvet.normal_scale = 0.34
	velvet.set_meta(&"velvet_strength", 0.74)
	var velvet_alt := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.30, 0.32), 0.92), Color(0.56, 0.65, 0.78), 0.05, Color(0.11, 0.15, 0.17))
	velvet_alt.normal_enabled = true
	velvet_alt.normal_texture = ProcTextures.velvet_normal()
	velvet_alt.normal_scale = 0.34
	velvet_alt.set_meta(&"velvet_strength", 0.74)
	var leather_a := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.22, 0.13), 0.78, 0.06), Color(0.56, 0.65, 0.78), 0.14, Color(0.12, 0.13, 0.17))
	var leather_b := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.50, 0.32, 0.18), 0.80, 0.05), Color(0.56, 0.65, 0.78), 0.14, Color(0.14, 0.15, 0.19))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.80, 0.64, 0.28), 0.28, 0.88), Color(0.56, 0.65, 0.78), 0.30, Color(0.20, 0.19, 0.15))
	var plank_tex := ProcTextures.wood_grain(Color(0.28, 0.19, 0.13), Color(0.16, 0.11, 0.08))
	var plank_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.84), 0.90, 0.0, plank_tex), Color(0.56, 0.65, 0.78), 0.06, Color(0.16, 0.18, 0.22))
	var iron_batten := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.17, 0.17, 0.19), 0.62, 0.56))

	# 1. Pouf/ottomano capitonne' raccolto accanto al salottino/tappeto (1.42, 0.0, 0.42), top_y = 0.42 (CraftedMeshes pouf_tufted)
	add_contact_shadow(self, Vector2(0.98, 0.96), 0.44, Vector3(1.42, 0.004, 0.42))
	for pouf_is_fut in [false, true]:
		var pf := CraftedMeshes.build_asset("pouf_tufted", ageable_materials)
		pf.position = Vector3(1.42, 0.0, 0.42)
		if pouf_is_fut:
			pf.rotation = Vector3(0.04, 0.22, -0.03)
			future_ruin_root.add_child(pf)
			BotanyKit.create_moss_patch(pf, Vector3(0.14, 0.418, 0.08), Vector3.ZERO, Vector2(0.28, 0.22), true)
		else:
			past_decor_root.add_child(pf)

	# 2. Pila stabile di 2 valigie vintage smussate vicino alla libreria sinistra (-3.95, 0.0, 0.95), top_y = 0.46
	var suit_sh := add_contact_shadow(self, Vector2(1.08, 0.84), 0.46, Vector3(-3.95, 0.004, 0.95))
	if suit_sh != null:
		suit_sh.rotation.y = 0.18
	var suit_base := CraftedMeshes.build_asset("vintage_suitcase", ageable_materials)
	suit_base.position = Vector3(-3.95, 0.0, 0.95)
	suit_base.rotation.y = 0.18
	suit_base.scale = Vector3(1.02, 0.94, 1.04)
	add_child(suit_base)
	var suit_top_56 := CraftedMeshes.build_asset("vintage_suitcase", ageable_materials)
	suit_top_56.position = Vector3(-3.95, 0.238, 0.95)
	suit_top_56.rotation.y = -0.16
	suit_top_56.scale = Vector3(0.86, 0.88, 0.84)
	past_decor_root.add_child(suit_top_56)
	var suit_top_56f := CraftedMeshes.build_asset("vintage_suitcase", ageable_materials)
	suit_top_56f.position = Vector3(-3.95, 0.238, 0.95)
	suit_top_56f.rotation = Vector3(0.03, 0.28, -0.04)
	suit_top_56f.scale = Vector3(0.86, 0.88, 0.84)
	future_ruin_root.add_child(suit_top_56f)

	# 3. Poggiapiedi rettangolare basso raccolto davanti al divano (2.68, 0.0, 1.88), top_y = 0.24
	var stool_sh := add_contact_shadow(self, Vector2(0.86, 0.64), 0.38, Vector3(2.68, 0.008, 1.88))
	if stool_sh != null:
		stool_sh.rotation.y = -0.18
	var fs_root := Node3D.new()
	fs_root.position = Vector3(2.68, 0.0, 1.88)
	fs_root.rotation.y = -0.18
	add_child(fs_root)
	var fs_walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.265, 0.19), 0.78))
	var fs_cream := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.80), 0.95, 0.0, ProcTextures.fabric_weave(Color(0.56, 0.48, 0.38))), Color(0.56, 0.65, 0.78), 0.04, Color(0.18, 0.20, 0.24))
	fs_cream.normal_enabled = true
	fs_cream.normal_texture = ProcTextures.velvet_normal()
	fs_cream.normal_scale = 0.30
	fs_cream.metallic_specular = 0.04
	MeshKit.box(fs_root, Vector3(0.68, 0.055, 0.46), Vector3(0.0, 0.135, 0.0), fs_walnut)
	for fs_x in [-0.27, 0.27]:
		for fs_z in [-0.17, 0.17]:
			MeshKit.cyl(fs_root, 0.026, 0.020, 0.125, Vector3(fs_x, 0.062, fs_z), fs_walnut, Vector3.ZERO, 8)
	var cush_ip := _create_prop(self, Vector3(2.68, 0.16, 1.88), InteractiveProp.Behavior.SOFT_CAT, "both")
	cush_ip.sound_kind = "cushion"
	cush_ip.shard_color = Color(0.74, 0.68, 0.58)
	cush_ip.visual_root.rotation.y = -0.18
	MeshKit.box(cush_ip.visual_root, Vector3(0.66, 0.08, 0.44), Vector3(0.0, 0.04, 0.0), fs_cream, Vector3.ZERO, false)

	# 4. Solo 2056: piccoli detriti organici naturali vicino al focolare spento (zero assi dritte sul bordo del tappeto!)
	var hearth_debris := Node3D.new()
	hearth_debris.position = Vector3(2.92, 0.0, -3.55)
	future_ruin_root.add_child(hearth_debris)
	var soot_brick_m := MeshKit.mat(Color(0.16, 0.15, 0.18), 0.96)
	var charred_twig_m := MeshKit.mat(Color(0.12, 0.11, 0.14), 0.97)
	# Piccoli frammenti di mattone annerito e legno carbonizzato vicini al camino
	MeshKit.box(hearth_debris, Vector3(0.14, 0.042, 0.095), Vector3(0.28, 0.021, -0.18), soot_brick_m, Vector3(0.08, 0.42, -0.06), false)
	MeshKit.box(hearth_debris, Vector3(0.095, 0.036, 0.078), Vector3(0.46, 0.018, -0.04), soot_brick_m, Vector3(-0.06, -0.68, 0.10), false)
	MeshKit.box(hearth_debris, Vector3(0.11, 0.032, 0.068), Vector3(0.12, 0.016, -0.28), soot_brick_m, Vector3(0.05, 1.15, 0.04), false)
	MeshKit.cyl(hearth_debris, 0.022, 0.028, 0.28, Vector3(0.36, 0.022, 0.14), charred_twig_m, Vector3(0.06, 0.52, PI * 0.48), 7, false)
	MeshKit.cyl(hearth_debris, 0.016, 0.022, 0.22, Vector3(0.18, 0.018, 0.06), plank_m, Vector3(-0.05, -0.84, PI * 0.49), 7, false)
	# Libro aperto rovesciato e muschio vellutato vicino al bordo del camino
	var ob_cover := MeshKit.mat(Color(0.17, 0.13, 0.16), 0.95)
	var ob_pages := MeshKit.mat(Color(0.24, 0.26, 0.31), 0.96)
	var open_book := Node3D.new()
	open_book.position = Vector3(-0.18, 0.008, 0.22)
	open_book.rotation = Vector3(0.02, 0.58, -0.04)
	hearth_debris.add_child(open_book)
	MeshKit.box(open_book, Vector3(0.15, 0.012, 0.22), Vector3(-0.072, 0.020, 0.0), ob_cover, Vector3(0.0, 0.0, 0.30), false)
	MeshKit.box(open_book, Vector3(0.15, 0.012, 0.22), Vector3(0.072, 0.020, 0.0), ob_cover, Vector3(0.0, 0.0, -0.30), false)
	MeshKit.box(open_book, Vector3(0.13, 0.014, 0.20), Vector3(-0.065, 0.009, 0.0), ob_pages, Vector3(0.0, 0.0, 0.28), false)
	MeshKit.box(open_book, Vector3(0.13, 0.014, 0.20), Vector3(0.065, 0.009, 0.0), ob_pages, Vector3(0.0, 0.0, -0.28), false)
	BotanyKit.create_moss_patch(hearth_debris, Vector3(0.32, 0.012, -0.08), Vector3(0.0, 0.35, 0.0), Vector2(0.34, 0.30), true)
	BotanyKit.create_moss_patch(hearth_debris, Vector3(-0.04, 0.012, -0.22), Vector3(0.0, -0.5, 0.0), Vector2(0.24, 0.22), true)


func _build_bronze_bust(root: Node3D, bronze: Material, dark_bronze: Material) -> void:
	# Busto scultoreo in bronzo antico su piedistallo a gradoni (silhouette pesante e inconfondibile dall'alto!)
	MeshKit.box(root, Vector3(0.28, 0.075, 0.26), Vector3(0.0, 0.038, 0.0), dark_bronze)
	MeshKit.cyl(root, 0.085, 0.115, 0.09, Vector3(0.0, 0.115, 0.0), dark_bronze, Vector3.ZERO, 12)
	# Spalle / busto classico
	var torso := MeshKit.sphere(root, 0.16, Vector3(0.0, 0.24, 0.0), bronze, Vector3(1.18, 0.72, 0.78))
	torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Collo e testa scolpita
	MeshKit.cyl(root, 0.048, 0.056, 0.08, Vector3(0.0, 0.34, 0.0), bronze, Vector3.ZERO, 10)
	MeshKit.sphere(root, 0.095, Vector3(0.0, 0.44, 0.01), bronze, Vector3(0.92, 1.12, 0.98))
	# Corona d'alloro / fascia frontale in bronzo scuro
	MeshKit.cyl(root, 0.098, 0.098, 0.022, Vector3(0.0, 0.48, 0.01), dark_bronze, Vector3(0.18, 0.0, 0.0), 14, false)


func _build_organic_vine_2056(root: Node3D) -> void:
	# Albero/rampicante reale con corteccia fessurata, radici ancorate, chiome fogliari vere e polipori a mensola (BotanyKit)
	var bark := BotanyKit.get_bark_material(false)
	var bark_moss := BotanyKit.get_bark_material(true)
	_vine_ledge_highlight_mat = BotanyKit._get_bracket_gill_mat()

	# 1. Base radicata nella fessura sotto la libreria (-5.54, 0.0, -0.82): radici affusolate + muschio + grappolo di funghi veri
	BotanyKit.create_moss_patch(root, Vector3(-5.42, 0.016, -0.86), Vector3.ZERO, Vector2(0.86, 0.78), true)
	BotanyKit.create_moss_patch(root, Vector3(-5.18, 0.014, -1.32), Vector3(0.0, 0.7, 0.0), Vector2(0.68, 0.62), true)
	var root_a: Array[Vector3] = [
		Vector3(-5.56, 0.08, -0.80),
		Vector3(-5.28, 0.036, -0.68),
		Vector3(-4.96, 0.020, -0.56),
		Vector3(-4.64, 0.012, -0.44),
	]
	var root_b: Array[Vector3] = [
		Vector3(-5.54, 0.07, -0.86),
		Vector3(-5.24, 0.030, -1.16),
		Vector3(-4.88, 0.018, -1.48),
		Vector3(-4.56, 0.012, -1.72),
	]
	var root_c: Array[Vector3] = [
		Vector3(-5.56, 0.06, -0.90),
		Vector3(-5.34, 0.026, -1.56),
		Vector3(-5.08, 0.016, -2.08),
		Vector3(-4.84, 0.012, -2.42),
	]
	BotanyKit.add_tapered_branch(root, root_a, 0.082, 0.014, bark, 8, 1.35)
	BotanyKit.add_tapered_branch(root, root_b, 0.072, 0.013, bark_moss, 8, 1.30)
	BotanyKit.add_tapered_branch(root, root_c, 0.064, 0.012, bark, 7, 1.25)
	BotanyKit.create_mushroom_cluster(root, Vector3(-5.24, 0.0, -0.78), 0.72, false)

	# 2. Due tronchi intrecciati aderenti al fianco della libreria e al muro Ovest/Nord con root_flare alla base
	var main_trunk_1: Array[Vector3] = [
		Vector3(-5.56, 0.0, -0.82),
		Vector3(-5.42, 0.48, -0.78),
		Vector3(-5.30, 0.92, -0.86),
		Vector3(-5.28, 1.34, -1.34),
		Vector3(-5.30, 1.72, -1.86),
		Vector3(-5.54, 2.06, -2.22),
		Vector3(-5.94, 2.48, -2.68),
		Vector3(-6.10, 3.04, -3.48),
		Vector3(-6.08, 3.58, -4.42),
		Vector3(-5.54, 3.86, -5.04),
		Vector3(-4.72, 3.74, -5.04),
	]
	var main_trunk_2: Array[Vector3] = [
		Vector3(-5.48, 0.0, -0.90),
		Vector3(-5.34, 0.52, -1.04),
		Vector3(-5.24, 0.94, -0.94),
		Vector3(-5.22, 1.38, -1.42),
		Vector3(-5.36, 1.78, -1.96),
		Vector3(-5.78, 2.10, -1.72),
		Vector3(-6.10, 2.72, -1.26),
		Vector3(-6.12, 3.38, -1.88),
		Vector3(-6.10, 3.92, -2.85),
	]
	BotanyKit.add_tapered_branch(root, main_trunk_1, 0.125, 0.024, bark, 9, 1.55)
	BotanyKit.add_tapered_branch(root, main_trunk_2, 0.105, 0.020, bark_moss, 8, 1.48)

	# 4 rami secondari che si allungano sul ripiano superiore, lungo la parete Ovest e verso la finestra Nord-Ovest
	var branch_1: Array[Vector3] = [
		Vector3(-5.54, 2.06, -2.20),
		Vector3(-5.92, 2.22, -2.90),
		Vector3(-6.10, 2.54, -3.86),
		Vector3(-6.06, 2.94, -4.90),
		Vector3(-5.32, 3.12, -5.02),
		Vector3(-4.62, 2.82, -5.02),
	]
	var branch_2: Array[Vector3] = [
		Vector3(-5.42, 0.48, -0.76),
		Vector3(-5.38, 0.78, -0.52),
		Vector3(-5.56, 1.18, -0.46),
		Vector3(-5.86, 1.70, -0.52),
		Vector3(-5.94, 2.10, -0.80),
		Vector3(-5.74, 2.12, -1.42),
	]
	var branch_3: Array[Vector3] = [
		Vector3(-5.96, 2.52, -2.72),
		Vector3(-5.84, 2.88, -2.24),
		Vector3(-5.68, 3.24, -1.84),
	]
	var branch_4: Array[Vector3] = [
		Vector3(-6.06, 3.52, -4.36),
		Vector3(-5.76, 3.42, -4.84),
		Vector3(-5.18, 3.36, -4.96),
	]
	BotanyKit.add_tapered_branch(root, branch_1, 0.064, 0.014, bark, 7, 1.0)
	BotanyKit.add_tapered_branch(root, branch_2, 0.058, 0.014, bark_moss, 7, 1.0)
	BotanyKit.add_tapered_branch(root, branch_3, 0.044, 0.010, bark, 6, 1.0)
	BotanyKit.add_tapered_branch(root, branch_4, 0.042, 0.010, bark_moss, 6, 1.0)

	# 3. Tre gradoni polipori a mensola (allineati ESATTAMENTE ai collider dinamici: (-5.12, 0.96, -0.82), (-5.08, 1.38, -1.36), (-5.10, 1.74, -1.88))
	var ledges: Array[Dictionary] = [
		{"pos": Vector3(-5.12, 0.93, -0.82), "yaw": PI * 0.50},
		{"pos": Vector3(-5.08, 1.35, -1.36), "yaw": PI * 0.46},
		{"pos": Vector3(-5.10, 1.71, -1.88), "yaw": PI * 0.52},
	]
	for li in range(ledges.size()):
		var lp: Vector3 = ledges[li]["pos"] as Vector3
		var lyaw: float = float(ledges[li]["yaw"])
		var brace_a: Array[Vector3] = [lp + Vector3(-0.28, -0.14, -0.14), lp + Vector3(-0.08, -0.04, -0.05), lp + Vector3(0.14, -0.05, 0.02)]
		var brace_b: Array[Vector3] = [lp + Vector3(-0.26, -0.12, 0.16), lp + Vector3(-0.04, -0.04, 0.06), lp + Vector3(0.16, -0.05, -0.04)]
		BotanyKit.add_tapered_branch(root, brace_a, 0.052, 0.018, bark, 6, 1.0, false)
		BotanyKit.add_tapered_branch(root, brace_b, 0.046, 0.016, bark_moss, 6, 1.0, false)
		BotanyKit.create_bracket_fungus_platform(root, lp, lyaw, 0.78, 0.66, 0.10)
		BotanyKit.populate_foliage_cluster(root, lp + Vector3(-0.20, 0.04, -0.14), Vector3(0.5, 0.6, 0.1), 6, "future", 0.78, li * 13 + 7)

	# 4. Chiome fitte di foglie vere (card 3x2 arcuate con shader botanico) lungo rami, sommita libreria e parete
	var canopy_nodes: Array[Dictionary] = [
		{"pos": Vector3(-5.40, 0.56, -0.78), "dir": Vector3(0.7, 0.4, 0.2), "c": 7, "s": 0.85},
		{"pos": Vector3(-5.34, 1.18, -1.08), "dir": Vector3(0.7, 0.5, 0.1), "c": 7, "s": 0.88},
		{"pos": Vector3(-5.32, 1.56, -1.62), "dir": Vector3(0.7, 0.5, 0.0), "c": 8, "s": 0.90},
		{"pos": Vector3(-5.58, 2.12, -2.18), "dir": Vector3(0.5, 0.8, 0.2), "c": 10, "s": 1.02},
		{"pos": Vector3(-5.82, 2.14, -1.42), "dir": Vector3(0.6, 0.7, 0.2), "c": 8, "s": 0.92},
		{"pos": Vector3(-5.88, 2.12, -0.78), "dir": Vector3(0.6, 0.7, 0.3), "c": 8, "s": 0.90},
		{"pos": Vector3(-5.68, 3.24, -1.84), "dir": Vector3(0.5, 0.7, 0.2), "c": 10, "s": 1.04},
		{"pos": Vector3(-6.04, 3.04, -3.48), "dir": Vector3(0.7, 0.5, 0.1), "c": 10, "s": 1.06},
		{"pos": Vector3(-6.02, 3.58, -4.40), "dir": Vector3(0.5, 0.6, 0.4), "c": 11, "s": 1.08},
		{"pos": Vector3(-5.52, 3.84, -4.96), "dir": Vector3(0.2, 0.4, 0.8), "c": 10, "s": 1.02},
		{"pos": Vector3(-4.72, 3.74, -4.96), "dir": Vector3(0.3, 0.3, 0.8), "c": 9, "s": 0.96},
		{"pos": Vector3(-5.26, 3.12, -4.94), "dir": Vector3(0.2, 0.3, 0.9), "c": 8, "s": 0.92},
		{"pos": Vector3(-4.62, 2.82, -4.94), "dir": Vector3(0.3, 0.2, 0.9), "c": 8, "s": 0.88},
		{"pos": Vector3(-6.04, 3.88, -2.82), "dir": Vector3(0.7, 0.5, 0.1), "c": 9, "s": 0.98},
	]
	for ci in range(canopy_nodes.size()):
		var cn := canopy_nodes[ci]
		BotanyKit.populate_foliage_cluster(
			root,
			cn["pos"] as Vector3,
			cn["dir"] as Vector3,
			int(cn["c"]),
			"future",
			float(cn["s"]),
			ci * 17 + 3
		)

	# 5. Tralci pendenti d'edera dalla sommita della libreria e dalla parete Nord-Ovest
	var hang_1: Array[Vector3] = [Vector3(-5.56, 2.08, -1.96), Vector3(-5.48, 1.66, -1.92), Vector3(-5.44, 1.24, -1.86)]
	var hang_2: Array[Vector3] = [Vector3(-5.86, 3.44, -4.88), Vector3(-5.78, 2.84, -4.82), Vector3(-5.72, 2.28, -4.78)]
	var hang_3: Array[Vector3] = [Vector3(-4.84, 3.68, -4.90), Vector3(-4.78, 3.14, -4.84), Vector3(-4.82, 2.58, -4.80)]
	BotanyKit.create_ivy_tendril(root, hang_1, 0.016, 0.006, 5, "future", 201)
	BotanyKit.create_ivy_tendril(root, hang_2, 0.018, 0.006, 6, "future", 202)
	BotanyKit.create_ivy_tendril(root, hang_3, 0.016, 0.006, 5, "future", 203)

	# Piccoli polipori secondari sugli snodi dei tronchi + foglie cadute vere sul parquet
	BotanyKit.create_bracket_fungus_platform(root, Vector3(-5.34, 0.56, -0.82), PI * 0.45, 0.30, 0.24, 0.055)
	BotanyKit.create_bracket_fungus_platform(root, Vector3(-5.44, 1.98, -2.10), PI * 0.55, 0.28, 0.22, 0.052)
	BotanyKit.create_fallen_leaves(root, Vector3(-4.76, 0.0, -1.18), 10, 0.88, "dry", 311)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -5.82, "z": -1.42, "w": 0.96, "d": 2.30, "top_y": 2.04},
		{"x": -5.45, "z": -0.18, "w": 0.98, "d": 0.94, "top_y": 0.56},
		{"x": CHEST_POS.x, "z": CHEST_POS.z, "w": 0.84, "d": 1.32, "top_y": 0.72},
		{"x": 3.18, "z": 1.25, "w": 0.80, "d": 1.36, "top_y": 0.42},
		{"x": 4.65, "z": 1.25, "w": 0.96, "d": 2.20, "top_y": 0.50},
		# Isole di parkour felino centrali (lasciano 100% libere caduta vaso/busto e rampa edera)
		{"x": -0.35, "z": -1.85, "w": 0.86, "d": 0.86, "top_y": 0.42},
		{"x": -3.95, "z": 0.95, "w": 0.92, "d": 0.70, "top_y": 0.46},
		{"x": 1.32, "z": -1.96, "w": 0.74, "d": 0.54, "top_y": 0.24},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if cat_id == "nyx":
		list.append({"x": 0.28, "z": -1.02, "w": 0.68, "d": 1.48, "top_y": 0.18})
	if cat_id == "nyx" and bool(state["water_spilled"]):
		list.append({"x": -5.12, "z": -0.82, "w": 0.92, "d": 0.82, "top_y": 0.96})
		list.append({"x": -5.08, "z": -1.36, "w": 0.92, "d": 0.82, "top_y": 1.38})
		list.append({"x": -5.10, "z": -1.88, "w": 0.92, "d": 0.82, "top_y": 1.74})
	list.append_array(get_open_drawer_platforms())
	return list


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return [
		{"x": -5.82, "z": -1.42, "w": 0.86, "d": 2.24, "max_y": 1.88},
		{"x": -5.45, "z": -0.18, "w": 0.88, "d": 0.84, "max_y": 0.44},
		{"x": CHEST_POS.x, "z": CHEST_POS.z, "w": 0.76, "d": 1.24, "max_y": 0.60},
		{"x": 3.6, "z": -4.85, "w": 2.40, "d": 0.92, "max_y": 1.65},
		{"x": 4.72, "z": 1.25, "w": 1.06, "d": 2.38, "max_y": 0.42},
		{"x": 3.18, "z": 1.25, "w": 0.72, "d": 1.28, "max_y": 0.34},
		{"x": -0.35, "z": -1.85, "w": 0.78, "d": 0.78, "max_y": 0.34},
		{"x": -3.95, "z": 0.95, "w": 0.82, "d": 0.60, "max_y": 0.38},
	]


func get_comfort_spots() -> Array[Dictionary]:
	return [
		{"id": "r1_hearth_bed", "pos": Vector3(2.26, 0.0, -3.65), "radius": 1.05, "era": "both", "label": "Riposa"},
		{"id": "r1_sofa_cushion", "pos": Vector3(4.56, 0.50, 1.25), "radius": 0.95, "era": "both", "label": "Riposa"},
	]


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	var shared := detect_shared_surface(pos, cat_id, state)
	if not shared.is_empty():
		return shared
	if cat_id == "nyx" and pos.y > 0.65 and pos.x < -4.45 and pos.z > -2.40 and pos.z < -0.45:
		return "damp_moss"
	if pos.y > 0.25:
		if Vector2(pos.x + 0.35, pos.z + 1.85).length() < 0.54:
			return "carpet"
		if absf(pos.x - 4.65) < 0.62 and absf(pos.z - 1.25) < 1.25:
			return "carpet"
		return "wood_furniture"
	if pos.y > 0.08:
		if Vector2(pos.x - 1.32, pos.z + 1.96).length() < 0.52:
			return "carpet"
		if absf(pos.x - 3.60) < 1.26 and absf(pos.z + 4.70) < 0.56 and pos.y < 0.20:
			return "stone_tile"
		return "wood_furniture"
	if absf(pos.x - 0.35) < 2.65 and absf(pos.z - 1.15) < 2.15:
		return "carpet"
	if Vector2(pos.x - 1.32, pos.z + 1.96).length() < 0.68:
		return "carpet"
	return "parquet"


func update_room(state: Dictionary, timeline_blend: float, elapsed: float, dt: float, feedback: Dictionary) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	var bois_tex := ProcTextures.boiserie_panels(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	MeshKit.set_surface_albedo_tex(_boiserie_mat, bois_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("lower_wall_mat"), bois_tex)
	var brick_tex := ProcTextures.brick_wall(not is_past)
	if _brick_mat != null:
		MeshKit.set_surface_albedo_tex(_brick_mat, brick_tex)
	if _brick_chimney_mat != null:
		MeshKit.set_surface_albedo_tex(_brick_chimney_mat, brick_tex)
	var moon_f := smoothstep(0.12, 0.92, timeline_blend)
	if _vine_ledge_highlight_mat != null:
		_vine_ledge_highlight_mat.emission_energy_multiplier = moon_f * 0.24

	# Camino: vivo e caldo nel 1956 (RGB <= 1.0, scale 0.85..1.15), COMPLETAMENTE spento nel 2056
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	_fire_group_1956.visible = warm_f > 0.02
	_ash_group_2056.visible = not is_past
	if _fire_sparks != null:
		_fire_sparks.emitting = warm_f > 0.02
		_fire_sparks.visible = warm_f > 0.02
	if _fire_heat_trail != null:
		_fire_heat_trail.emitting = warm_f > 0.02
		_fire_heat_trail.visible = warm_f > 0.02
	_ember_mat.emission_energy_multiplier = clampf(warm_f * (0.84 + sin(elapsed * 6.8) * 0.08 + cos(elapsed * 3.1) * 0.04), 0.0, 0.94)
	if _ember_log_mat != null:
		_ember_log_mat.emission_energy_multiplier = clampf(warm_f * (0.58 + sin(elapsed * 4.4 + 0.9) * 0.11), 0.0, 0.72)
	if _brick_mat != null:
		var brick_glow := warm_f * (0.04 + 0.025 * sin(elapsed * 5.1) + 0.015 * sin(elapsed * 8.3))
		_brick_mat.emission_enabled = warm_f > 0.05
		_brick_mat.emission = Color(0.82, 0.36, 0.14)
		_brick_mat.emission_energy_multiplier = brick_glow
	if _flame_core_mat != null:
		_flame_core_mat.set_shader_parameter("flame_alpha", clampf(warm_f, 0.0, 1.0))
	if _flame_mat != null:
		_flame_mat.set_shader_parameter("flame_alpha", clampf(warm_f, 0.0, 1.0))
	if _flame_outer_mat != null:
		_flame_outer_mat.set_shader_parameter("flame_alpha", clampf(warm_f, 0.0, 1.0))
	var cat_pos_r1: Vector3 = feedback.get("active_cat_pos", Vector3.ZERO) as Vector3
	var cat_speed_r1: float = float(feedback.get("active_cat_speed", 0.0))
	var cat_grounded_r1: bool = bool(feedback.get("active_cat_grounded", true))
	var cat_napping_r1: bool = bool(feedback.get("active_cat_napping", false))
	var move_dir_r1 := Vector2(cat_pos_r1.x - _prev_cat_pos_r1.x, cat_pos_r1.z - _prev_cat_pos_r1.z) if _prev_cat_valid_r1 else Vector2.ZERO
	if move_dir_r1.length_squared() > 0.00001:
		move_dir_r1 = move_dir_r1.normalized()
	_prev_cat_pos_r1 = cat_pos_r1
	_prev_cat_valid_r1 = true
	if is_past and (cat_speed_r1 > 2.0 or not cat_grounded_r1):
		var fire_xz := Vector2(3.60 - cat_pos_r1.x, -4.82 - cat_pos_r1.z)
		if fire_xz.length() < 1.38 and cat_pos_r1.y < 1.35:
			var wf := move_dir_r1 if move_dir_r1.length_squared() > 0.1 else (fire_xz.normalized() if fire_xz.length_squared() > 0.001 else Vector2(1.0, 0.0))
			_fire_wind_tilt = Vector2(clampf(wf.y * 0.42, -0.44, 0.44), clampf(-wf.x * 0.42, -0.44, 0.44))
	_fire_wind_tilt = _fire_wind_tilt.lerp(Vector2.ZERO, clampf(4.6 * dt, 0.0, 1.0))

	for fi in range(_flame_nodes.size()):
		var fl := _flame_nodes[fi]
		var ph := float(fi) * 1.95
		var flicker := 0.98 + 0.13 * sin(elapsed * 5.4 + ph) + 0.06 * sin(elapsed * 8.9 + ph * 1.6)
		var sx := clampf(0.96 + 0.09 * cos(elapsed * 4.8 + ph), 0.84, 1.15)
		var sz := clampf(0.96 + 0.09 * sin(elapsed * 4.2 + ph), 0.84, 1.15)
		var sy := clampf(flicker, 0.80, 1.20)
		fl.scale = Vector3(sx, sy, sz)
		fl.rotation.z = sin(elapsed * 3.9 + ph) * 0.12 + cos(elapsed * 6.4 + ph * 0.8) * 0.05 + _fire_wind_tilt.y
		fl.rotation.x = cos(elapsed * 3.3 + ph * 1.2) * 0.07 + _fire_wind_tilt.x
		if fi < _flame_core_nodes.size():
			var fc := _flame_core_nodes[fi]
			fc.scale = Vector3(0.95 + 0.08 * sin(elapsed * 6.9 + ph), 0.96 + 0.14 * cos(elapsed * 7.5 + ph), 0.95)
			fc.rotation.z = sin(elapsed * 5.1 + ph + 0.6) * 0.09 + _fire_wind_tilt.y * 0.85
		if fi < _flame_outer_nodes.size():
			var fo := _flame_outer_nodes[fi]
			fo.scale = Vector3(0.96 + 0.11 * sin(elapsed * 3.8 + ph), 0.98 + 0.15 * sin(elapsed * 4.4 + ph + 1.1), 0.96)
			fo.rotation.z = cos(elapsed * 3.2 + ph) * 0.14 + _fire_wind_tilt.y * 1.1

	# Segreto Stanza 1: radio sul valzer (stazione 1) + pisolino vicino al camino >= 3s
	var rst: int = int(get_meta(&"radio_station_idx", 0))
	var near_hearth_nap: bool = is_past and rst == 1 and cat_napping_r1 and Vector2(cat_pos_r1.x - 3.60, cat_pos_r1.z + 3.80).length() <= 2.65
	if near_hearth_nap:
		_hearth_secret_timer += dt
	else:
		_hearth_secret_timer = maxf(0.0, _hearth_secret_timer - dt * 1.6)
	secret_hearth_waltz_active = is_past and rst == 1 and _hearth_secret_timer >= 3.0
	if _fire_sparks != null:
		_fire_sparks.speed_scale = (0.25 + 0.04 * sin(elapsed * 2.1)) if secret_hearth_waltz_active else 0.52

	if _tea_steam_particles != null:
		var tea_intact: bool = _teapot_ip != null and not _teapot_ip._broken and _teapot_ip.position.distance_to(Vector3(3.10, 0.44, 0.90)) < 0.18
		var show_steam: bool = warm_f > 0.10 and tea_intact
		_tea_steam_particles.visible = show_steam
		_tea_steam_particles.emitting = show_steam
		if show_steam and cat_speed_r1 > 0.35 and cat_pos_r1.y < 1.15:
			var tea_xz := Vector2(3.18 - cat_pos_r1.x, 0.90 - cat_pos_r1.z)
			if tea_xz.length() < 1.15:
				var wake_dir := move_dir_r1 if move_dir_r1.length_squared() > 0.1 else (tea_xz.normalized() if tea_xz.length_squared() > 0.001 else Vector2(1.0, 0.0))
				var strength := clampf(cat_speed_r1 / 4.0, 0.35, 1.0)
				_tea_steam_wake = Vector2(wake_dir.x * 0.85 * strength, wake_dir.y * 0.85 * strength)
		_tea_steam_wake = _tea_steam_wake.lerp(Vector2.ZERO, clampf(2.8 * dt, 0.0, 1.0))
		_tea_steam_particles.direction = Vector3(_tea_steam_wake.x, 1.0, _tea_steam_wake.y).normalized()
		_tea_steam_particles.spread = 12.0 + _tea_steam_wake.length() * 24.0
		_tea_steam_particles.gravity = Vector3(_tea_steam_wake.x * 0.18, 0.012, _tea_steam_wake.y * 0.18)
	var r_boost: float = (0.30 + 0.14 * sin(elapsed * 5.2)) if (is_past and rst > 0) else 0.0
	_radio_dial_mat.emission_energy_multiplier = clampf(warm_f * 0.68 + r_boost, 0.0, 0.96)
	# Nel 2056 il paralume si spegne e si raffredda in un bordeaux polveroso molto scuro coerente col chiarore lunare
	_lamp_shade_mat.albedo_color = Color(0.74, 0.60, 0.40).lerp(Color(0.17, 0.11, 0.14), timeline_blend)
	_lamp_shade_mat.roughness = lerpf(0.92, 0.96, timeline_blend)
	_lamp_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.82, 0.0, 0.85)

	# Il lucchetto invecchia visibilmente: ottone lucido (0.88) nel 1956 -> ottone ossidato metallico (0.55) nel 2056
	if _padlock_mat != null:
		_padlock_mat.albedo_color = Color(0.78, 0.60, 0.24).lerp(Color(0.36, 0.22, 0.14), timeline_blend)
		_padlock_mat.roughness = lerpf(0.26, 0.58, timeline_blend)
		_padlock_mat.metallic = lerpf(0.88, 0.55, timeline_blend)

	var spilled := bool(state["water_spilled"])
	var statue_dropped := bool(state["bronze_statue_dropped"])
	var opened := bool(state["chest_opened"])

	if not _state_initialized:
		_state_initialized = true
		_prev_water_spilled = spilled
		_prev_statue_dropped = statue_dropped
		_pot_intact.position = POT_START_POS
		_pot_intact.rotation = Vector3.ZERO
		_pot_intact.visible = not spilled
		_pot_broken.visible = spilled
		_statue_top.position = STATUE_START_POS
		_statue_top.rotation = Vector3(0.0, PI * 0.5, 0.0)
		_statue_top.visible = not statue_dropped
		_statue_fallen.visible = statue_dropped
		_chest_padlock.visible = not opened
		_padlock_broken.visible = opened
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

		if statue_dropped and not _prev_statue_dropped:
			_start_statue_fall_anim()
		elif not statue_dropped and _prev_statue_dropped:
			if _statue_tween != null and _statue_tween.is_valid():
				_statue_tween.kill()
			_statue_falling = false
			_statue_top.position = STATUE_START_POS
			_statue_top.rotation = Vector3(0.0, PI * 0.5, 0.0)
			_statue_top.visible = true
			_statue_fallen.visible = false
			_chest_padlock.visible = true
			_padlock_broken.visible = false
		_prev_statue_dropped = statue_dropped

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

	if not _statue_falling:
		_statue_top.visible = not statue_dropped
		_statue_fallen.visible = statue_dropped
		_chest_padlock.visible = not opened
		_padlock_broken.visible = opened

	var lid_target := 1.0 if (opened and not _statue_falling) else 0.0
	_chest_open_t = move_toward(_chest_open_t, lid_target, dt * 2.6)
	_chest_lid_pivot.rotation.x = -_chest_open_t * 1.18
	_door_key_world.visible = opened and (not _statue_falling) and (not bool(state["has_door_key"])) and (not bool(state["door_unlocked"])) and (not is_past)
	_door_key_world.position.y = 0.68 + 0.05 * sin(elapsed * 2.8)
	_door_key_world.rotation.y = -elapsed * 1.6

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"water_pitcher": not spilled,
		"bronze_statue": spilled and (not statue_dropped),
		"door_key_pickup": opened and (not _statue_falling) and (not bool(state["has_door_key"])) and (not bool(state["door_unlocked"])),
		"parlor_door_unlock": bool(state["has_door_key"]) and (not bool(state["door_unlocked"])),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)


func rattle_puzzle_object(target_id: String, world_pos: Vector3) -> void:
	if target_id.contains("padlock") and _chest_padlock != null and _chest_padlock.visible:
		var base_rot := _chest_padlock.rotation
		var tw := _chest_padlock.create_tween()
		tw.tween_property(_chest_padlock, "rotation:z", base_rot.z + 0.24, 0.045)
		tw.tween_property(_chest_padlock, "rotation:z", base_rot.z - 0.22, 0.055)
		tw.tween_property(_chest_padlock, "rotation:z", base_rot.z + 0.14, 0.045)
		tw.tween_property(_chest_padlock, "rotation:z", base_rot.z, 0.05)
		_spawn_impact_burst(Vector3(CHEST_POS.x + 0.44, 0.46, CHEST_POS.z), Color(0.56, 0.34, 0.18), Color(0.76, 0.68, 0.56, 0.72), 8, 1.1)
		return
	super.rattle_puzzle_object(target_id, world_pos)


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
		_spawn_dust_puff(POT_IMPACT_POS + Vector3(0.0, 0.16, 0.0), Color(0.84, 0.72, 0.56, 0.34), 11, 2.4)
		AudioEngine.play_pot_shatter()
		_request_camera_shake(0.085, 0.16, 35)
	)


func _start_statue_fall_anim() -> void:
	if _statue_tween != null and _statue_tween.is_valid():
		_statue_tween.kill()
	_statue_falling = true
	_statue_top.visible = true
	_statue_fallen.visible = false
	_chest_padlock.visible = true
	_padlock_broken.visible = false
	_statue_top.position = STATUE_START_POS
	_statue_top.rotation = Vector3(0.0, PI * 0.5, 0.0)
	AudioEngine.play_object_nudge()

	_statue_tween = create_tween()
	# 1. Spinta decisa dal bordo della libreria verso il baule sottostante (0.12s)
	_statue_tween.tween_property(_statue_top, "position", STATUE_START_POS + Vector3(0.32, 0.05, 0.0), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_statue_tween.parallel().tween_property(_statue_top, "rotation", Vector3(0.08, PI * 0.5, -0.44), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_statue_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Arco parabolico pesante sul lucchetto arrugginito del baule (0.44s)
	_statue_tween.tween_property(_statue_top, "position:x", CHEST_IMPACT_POS.x, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_statue_tween.parallel().tween_property(_statue_top, "position:z", CHEST_IMPACT_POS.z, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_statue_tween.parallel().tween_property(_statue_top, "position:y", CHEST_IMPACT_POS.y, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_statue_tween.parallel().tween_property(_statue_top, "rotation", Vector3(0.45, PI * 0.5 + 0.36, -2.05), 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Impatto metallico: il lucchetto arrugginito si spezza, il coperchio si spalanca, il busto rotola a terra!
	_statue_tween.tween_callback(func() -> void:
		_statue_falling = false
		_statue_top.visible = false
		_statue_fallen.visible = true
		_chest_padlock.visible = false
		_padlock_broken.visible = true
		_statue_fallen.position = CHEST_IMPACT_POS
		var roll_tw := create_tween()
		roll_tw.tween_property(_statue_fallen, "position:x", STATUE_REST_POS.x, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		roll_tw.parallel().tween_property(_statue_fallen, "position:z", STATUE_REST_POS.z, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		roll_tw.parallel().tween_property(_statue_fallen, "position:y", STATUE_REST_POS.y, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_padlock_broken.position = Vector3(CHEST_POS.x + 0.42, 0.44, CHEST_POS.z)
		var pad_tw := create_tween()
		pad_tw.tween_property(_padlock_broken, "position:x", PADLOCK_BROKEN_POS.x, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		pad_tw.parallel().tween_property(_padlock_broken, "position:z", PADLOCK_BROKEN_POS.z, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		pad_tw.parallel().tween_property(_padlock_broken, "position:y", PADLOCK_BROKEN_POS.y, 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(CHEST_IMPACT_POS + Vector3(0.24, -0.06, 0.0), Color(0.86, 0.62, 0.26), Color(0.64, 0.40, 0.22, 0.88), 24, 2.6)
		_spawn_dust_puff(CHEST_POS + Vector3(0.0, 0.48, 0.0), Color(0.82, 0.74, 0.58, 0.32), 12, 2.5)
		AudioEngine.play_metal_clank()
		AudioEngine.play_chest_creak()
		_request_camera_shake(0.10, 0.20, 45)
	)

