class_name Room3Kitchen
extends RoomBase

## Stanza 3: La Cucina (1956 Sol <-> 2056 Nyx) — Rifacimento architettonico e di game design completo.
## 4 zone focali scolpite, leggibili e ben illuminate (zero mensole scure sospese, zero finestre tagliate):
##   1) Isola/tavolo rustico centrale con sgabello e barattolo di semi/ghiande sul bordo Est
##   2) Stufa a legna in ghisa iconica sul fondo Nord-Ovest con canna fumaria, brace/bollitore (1956) o cenere/funghi (2056)
##   3) Finestra principale incassata Nord sopra il lavello rustico + pozzanghera di pioggia nel 2056
##   4) Alta credenza/dispensa solida a destra (ben illuminata) con manovella d'ottone e contrappeso collegati alla doppia porta Est
## Enigma fisico in 3 passi nitidi:
##   Passo 1 (Sol 1956): Salta sull'isola e spinge il barattolo di semi -> caduta parabolica e rottura sul punto della pozzanghera.
##   Passo 2 (Nyx 2056): Dai semi bagnati cresce una rampa solida di radici/rampicanti fino in cima alla dispensa -> tira la manovella.
##   Passo 3: Il contrappeso precipita e sblocca la doppia porta Est verso la Sala da Musica!

const JAR_START_POS: Vector3 = Vector3(0.84, 0.78, 0.15)
const JAR_IMPACT_POS: Vector3 = Vector3(1.88, 0.0, -0.35)
const WEIGHT_UP_Y: float = 2.48
const WEIGHT_DOWN_Y: float = 0.44

var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _rug_mesh: MeshInstance3D
var _tablecloth_mesh: MeshInstance3D
var _seeds_jar_intact: Node3D
var _seeds_jar_broken: Node3D
var _vine_ramp_2056: Node3D
var _vine_step_mat: StandardMaterial3D
var _pantry_crank_pivot: Node3D
var _pantry_weight_node: Node3D
var _pantry_chain_mesh: MeshInstance3D
var _door_bolt_rod: MeshInstance3D
var _stove_fire_group_1956: Node3D
var _stove_ash_group_2056: Node3D
var _stove_fire_mat: StandardMaterial3D
var _stove_flame_mat: StandardMaterial3D
var _stove_flame_nodes: Array[MeshInstance3D] = []
var _kettle_steam_particles: CPUParticles3D
var _pot_steam_particles: CPUParticles3D
var _sconce_shade_mat: StandardMaterial3D
var _stove_floor_glow_mat: StandardMaterial3D
var _stove_floor_glow_mesh: MeshInstance3D
var _sink_drip_particles: CPUParticles3D

var _state_initialized: bool = false
var _prev_seeds_dropped: bool = false
var _jar_falling: bool = false
var _jar_tween: Tween
var _vine_grow_played: bool = false
var _prev_crank_pulled: bool = false
var _crank_animating: bool = false
var _crank_tween: Tween
var _ramp_fireflies: Array[Dictionary] = []
var _stove_steam_wake: Vector2 = Vector2.ZERO
var _prev_cat_pos_r3: Vector3 = Vector3.ZERO
var _prev_cat_valid_r3: bool = false
var _prev_steam_active: bool = true
var _faucet_ip: InteractiveProp = null
# Espansione Stanza 3: Sgabello deviatore, percorsi acqua, arbusto/liana 2 stadi, grata Stanza 4, incudine/astuccio, dispensa/sottolavello, passavivande
var _stool_pushable: PushableProp = null
var _stool_past_mesh: Node3D = null
var _stool_future_mesh: Node3D = null
var _water_stream_main: Node3D = null
var _water_stream_seeds: Node3D = null
var _water_stream_grate: Node3D = null
var _water_damp_seeds_2056: Node3D = null
var _water_damp_grate_2056: Node3D = null
var _dry_shrub_2056: Node3D = null
var _service_grate_closed: Node3D = null
var _service_grate_open: Node3D = null
var _service_grate_scratch: Scratchable = null
var _anvil_pot_stove: Node3D = null
var _anvil_pot_floor: Node3D = null
var _tin_case_intact: Node3D = null
var _tin_case_cracked: Node3D = null
var _golden_needle_node: Node3D = null
var _tin_bounce_tween: Tween = null
var _pantry_mesh_intact: Node3D = null
var _pantry_mesh_torn: Node3D = null
var _pantry_cork_node: Node3D = null
var _pantry_mesh_scratch: Scratchable = null
var _under_sink_sealed: Node3D = null
var _under_sink_open: Node3D = null
var _under_sink_mem_node: Node3D = null
var _under_sink_scratch: Scratchable = null
var _high_memory_node: Node3D = null
var _r3_hatch_closed: Node3D = null
var _r3_hatch_open: Node3D = null
var _r3_hatch_scratch: Scratchable = null
var _prev_anvil_placed: bool = false
var _prev_tin_cracked: bool = false
var _prev_grate_opened: bool = false
var _prev_hatch_open_r3: bool = false


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.85, 0.0, 2.55)
	spawn_nyx = Vector3(1.55, 0.0, 2.55)
	exit_door_pos = Vector3(5.56, 0.0, 1.85)
	return_entry_spawn_sol = Vector3(4.15, 0.0, 1.85)
	return_entry_spawn_nyx = Vector3(4.15, 0.0, 1.15)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# 1. Pavimento a piastrelle pietra/ceramica vintage PBR reale (CC0) con fughe morbide
	_floor_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.86), 1.0, 0.0, ProcTextures.kitchen_tile(false)))
	_floor_mat.roughness = 1.0
	_floor_mat.roughness_texture = ProcTextures.kitchen_tile_roughness()
	_floor_mat.normal_enabled = true
	_floor_mat.normal_texture = ProcTextures.kitchen_tile_normal()
	_floor_mat.normal_scale = 0.56
	_floor_mat.metallic = 0.0
	_floor_mat.metallic_specular = 0.12
	_floor_mat.uv1_scale = Vector3(7.5, 10.0, 1.0)

	var oak_tex := ProcTextures.wood_grain(Color(0.46, 0.30, 0.18), Color(0.30, 0.19, 0.11))
	var walnut_tex := ProcTextures.wood_grain(Color(0.42, 0.285, 0.20), Color(0.27, 0.18, 0.125))
	var oak := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.96, 0.92, 0.86), 1.0, 0.0, oak_tex), Color(0.56, 0.65, 0.78), 0.12, Color(0.20, 0.23, 0.28))
	oak.normal_enabled = true
	oak.normal_texture = ProcTextures.wood_walnut_normal()
	oak.normal_scale = 0.36
	oak.roughness = 1.0
	oak.roughness_texture = ProcTextures.wood_walnut_roughness()
	oak.metallic_specular = 0.18
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, walnut_tex), Color(0.56, 0.65, 0.78), 0.10, Color(0.17, 0.20, 0.25))
	walnut.normal_enabled = true
	walnut.normal_texture = ProcTextures.wood_walnut_normal()
	walnut.normal_scale = 0.36
	walnut.roughness = 1.0
	walnut.roughness_texture = ProcTextures.wood_walnut_roughness()
	walnut.metallic_specular = 0.18
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.31, 0.215, 0.155), 0.78, 0.0), Color(0.56, 0.65, 0.78), 0.22, Color(0.095, 0.112, 0.145))
	dark_trim.metallic_specular = 0.18
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.15, 0.15, 0.16), 0.66, 0.56))
	var copper := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.40, 0.21), 0.26, 0.88))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.66, 0.28), 0.24, 0.88))
	var ceramic_cream := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.80, 0.83, 0.85), 0.48), Color(0.56, 0.65, 0.78), 0.38, Color(0.14, 0.16, 0.20))
	var ceramic_sage := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.34, 0.64), 0.40), Color(0.56, 0.65, 0.78), 0.42, Color(0.11, 0.18, 0.28))
	var stone_sink := MeshKit.mat(Color(0.54, 0.56, 0.58), 1.0, 0.0, ProcTextures.stone_albedo())
	stone_sink.uv1_scale = Vector3(2.2, 2.2, 1.0)
	stone_sink.normal_enabled = true
	stone_sink.normal_texture = ProcTextures.stone_normal()
	stone_sink.normal_scale = 0.56
	stone_sink.roughness = 1.0
	stone_sink.roughness_texture = ProcTextures.stone_roughness()
	stone_sink.metallic_specular = 0.10
	ageable_materials.append({
		"mat": stone_sink,
		"shader_mat": null,
		"past_color": Color(0.54, 0.56, 0.58),
		"future_color": Color(0.14, 0.17, 0.21),
		"past_rough": 1.0,
		"future_rough": 1.0,
	})

	# 2. Guscio architettonico Cucina: intonaco PBR carta da zucchero + fascia maioliche bianco latte & blu-grigio
	var wall_std := MeshKit.mat(Color(0.60, 0.70, 0.78), 1.0, 0.0, ProcTextures.wallpaper_1956(false))
	wall_std.set_meta(&"textured_wall_2056", true)
	_wall_mat = MeshKit.register_ageable(ageable_materials, wall_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.16, 0.22, 0.29))
	_wall_mat.uv1_scale = Vector3(3.4, 2.1, 1.0)
	_wall_mat.normal_enabled = true
	_wall_mat.normal_texture = ProcTextures.wallpaper_normal()
	_wall_mat.normal_scale = 0.38
	_wall_mat.roughness = 1.0
	_wall_mat.roughness_texture = ProcTextures.wallpaper_roughness()
	var dado_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.88, 0.91, 0.94), 1.0, 0.0, ProcTextures.kitchen_dado_tile()), Color(0.56, 0.65, 0.78), 0.10, Color(0.15, 0.19, 0.25))
	dado_mat.uv1_scale = Vector3(6.4, 1.6, 1.0)
	dado_mat.normal_enabled = true
	dado_mat.normal_texture = ProcTextures.plaster_grain_normal()
	dado_mat.normal_scale = 0.34
	dado_mat.roughness = 1.0
	dado_mat.roughness_texture = ProcTextures.plaster_grain_roughness()
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, _floor_mat, dado_mat, _wall_mat, dark_trim, 1.32, 6.8, true, ageable_materials)
	var floor_sh := shell_mats.get("floor_mat") as ShaderMaterial
	if floor_sh != null:
		floor_sh.set_shader_parameter("wet_zone_center", Vector2(1.65, -0.85))
		floor_sh.set_shader_parameter("wet_zone_radius", 3.05)

	# 3. Finestra principale incassata sul muro Nord con tende drappeggiate in lino carta da zucchero slavata
	_add_window(Vector3(0.95, 2.74, -hd + 0.02), 0.0, 2.08, 2.16, {
		"curtains": true,
		"curtain_color": Color(0.58, 0.64, 0.66),
		"shaft_length": 6.6,
		"shaft_tilt_x": 0.50,
		"shaft_yaw_y": 0.22,
		"pool_dist": 4.25,
		"dust_amount": 36,
		"shaft_strength": 1.15,
	})
	_add_painting(Vector3(-5.95 + 0.03, 2.62, -1.65), PI * 0.5, Vector2(0.86, 0.66), 1, 0.16)
	_add_painting(Vector3(3.45, 2.72, -hd + 0.03), 0.0, Vector2(0.82, 0.64), 2, -0.15)
	_add_plaster_patch(Vector3(-2.35, 3.65, -hd + 0.03), 0.0, Vector2(1.05, 0.88))
	_add_plaster_patch(Vector3(3.15, 3.85, -hd + 0.03), 0.0, Vector2(0.98, 0.82))

	# 4. Doppia porta d'uscita sul muro Est a livello pavimento (chiarissima e mai sospesa!)
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, 1.85), -PI * 0.5, ageable_materials)
	# Porta aperta sul muro Ovest per il ritorno reale verso Stanza 2 (Lo Studio)
	_setup_return_door(Vector3(-hw + 0.08, 0.0, 2.55), PI * 0.5, Vector3(-5.55, 0.0, 2.55))

	# =========================================================================
	# ZONA FOCALE 1: Isola / Tavolo rustico centrale + Sgabelli + Oggetti Interattivi + Barattolo Semi
	# =========================================================================
	_add_contact_shadow(Vector2(2.96, 1.62), Vector3(-0.35, 0.006, 0.55), 0.48)
	ModelKit.place_polyhaven(self, "WoodenTable_03", Vector3(2.60, 0.78, 1.28), Vector3(-0.35, 0.0, 0.55), 0.0, ageable_materials)
	var island := Node3D.new()
	island.position = Vector3(-0.35, 0.0, 0.55)
	add_child(island)
	var linen_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_linen(Color(0.68, 0.60, 0.48))), Color(0.56, 0.65, 0.78), 0.04, Color(0.095, 0.115, 0.150))
	linen_mat.uv1_scale = Vector3(2.4, 2.8, 1.0)
	linen_mat.normal_enabled = true
	linen_mat.normal_texture = ProcTextures.linen_normal()
	linen_mat.normal_scale = 0.34
	linen_mat.roughness = 1.0
	linen_mat.roughness_texture = ProcTextures.linen_roughness()
	linen_mat.metallic_specular = 0.04
	_tablecloth_mesh = MeshKit.box(island, Vector3(0.92, 0.012, 1.18), Vector3(-0.56, 0.786, 0.0), linen_mat, Vector3.ZERO, false)
	register_reactive_fabric(_tablecloth_mesh, Vector2(0.46, 0.59), true)
	var board_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.74, 0.62, 0.46), 0.86, 0.0, walnut_tex), Color(0.56, 0.65, 0.78), 0.08, Color(0.11, 0.125, 0.155))
	MeshKit.box(island, Vector3(0.56, 0.030, 0.36), Vector3(-0.62, 0.805, 0.14), board_wood, Vector3(0.0, 0.06, 0.0), false)
	# Manico scolpito del tagliere + briciole di pane ed erbe fresche aromatiche (1956)
	MeshKit.box(island, Vector3(0.12, 0.022, 0.09), Vector3(-0.30, 0.804, 0.12), board_wood, Vector3(0.0, 0.06, 0.0), false)
	var crumb_m := MeshKit.mat(Color(0.68, 0.54, 0.34), 0.95)
	var herb_m := MeshKit.mat(Color(0.24, 0.40, 0.22), 0.92)
	for cr_p in [Vector3(-0.74, 0.822, 0.22), Vector3(-0.66, 0.822, 0.26), Vector3(-0.56, 0.822, 0.20), Vector3(-0.48, 0.822, 0.24), Vector3(-0.60, 0.822, 0.04)]:
		MeshKit.box(past_decor_root, Vector3(0.018, 0.008, 0.014), Vector3(-0.35, 0.0, 0.55) + cr_p, crumb_m, Vector3(0.0, cr_p.x * 5.0, 0.0), false)
	for hb_i in range(3):
		var hb_ang: float = 0.35 + float(hb_i) * 0.48
		MeshKit.cyl(past_decor_root, 0.004, 0.003, 0.12, Vector3(-0.82 + float(hb_i) * 0.032, 0.824, 0.58 + float(hb_i) * 0.025), herb_m, Vector3(0.04, hb_ang, PI * 0.48), 6, false)
	# Canovaccio piegato che pende morbidamente dal bordo Sud dell'isola
	var island_towel_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.74, 0.70, 0.64), 1.0, 0.0, ProcTextures.gingham_cloth()), Color(0.56, 0.65, 0.78), 0.04, Color(0.14, 0.17, 0.22))
	island_towel_mat.normal_enabled = true
	island_towel_mat.normal_texture = ProcTextures.linen_normal()
	island_towel_mat.normal_scale = 0.36
	island_towel_mat.roughness = 1.0
	island_towel_mat.roughness_texture = ProcTextures.linen_roughness()
	island_towel_mat.metallic_specular = 0.04
	MeshKit.box(island, Vector3(0.32, 0.012, 0.20), Vector3(0.18, 0.786, 0.53), island_towel_mat, Vector3(0.0, 0.08, 0.0), false)
	MeshKit.box(island, Vector3(0.31, 0.26, 0.018), Vector3(0.18, 0.652, 0.642), island_towel_mat, Vector3(0.08, 0.08, 0.0), false)
	MeshKit.box(island, Vector3(0.28, 0.20, 0.014), Vector3(0.20, 0.665, 0.656), island_towel_mat, Vector3(0.12, 0.04, 0.0), false)
	# Ripiano inferiore a doghe sotto l'isola + ciotola in ceramica e cucchiaio di legno
	for slz in [-0.36, -0.18, 0.0, 0.18, 0.36]:
		MeshKit.box(island, Vector3(2.12, 0.026, 0.12), Vector3(0.0, 0.24, slz), oak, Vector3.ZERO, false)
	MeshKit.cyl(island, 0.19, 0.12, 0.14, Vector3(-0.42, 0.32, 0.08), ceramic_cream, Vector3.ZERO, 16, false)
	MeshKit.cyl(island, 0.012, 0.010, 0.32, Vector3(-0.34, 0.38, 0.12), oak, Vector3(0.28, 0.4, -0.58), 8, false)

	# Piatti impilati fragili sull'isola (ben lontani dal barattolo semi a x=0.84)
	for pi in range(2):
		var plt_ip := _create_prop(self, Vector3(-1.33, 0.785 + float(pi) * 0.024, 0.29), InteractiveProp.Behavior.FRAGILE, "both")
		plt_ip.fragile_kind = "ceramic"
		plt_ip.mass_tier = InteractiveProp.MassTier.LIGHT
		plt_ip.collision_radius = 0.18
		plt_ip.shard_color = Color(0.76, 0.72, 0.64)
		plt_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.785 + float(pi) * 0.024)
		plt_ip.bump_radius = 0.15
		MeshKit.cyl(plt_ip.visual_root, 0.135, 0.105, 0.022, Vector3(0.0, 0.011, 0.0), ceramic_cream, Vector3.ZERO, 16, false)

	# Caraffa d'acqua in vetro fragile (1956) e barattolo di latta (2056)
	var carafe_ip := _create_prop(self, Vector3(-0.82, 0.78, 0.22), InteractiveProp.Behavior.FRAGILE, "past")
	carafe_ip.fragile_kind = "glass"
	carafe_ip.stain_kind = "water"
	carafe_ip.mass_tier = InteractiveProp.MassTier.MEDIUM
	carafe_ip.collision_radius = 0.19
	carafe_ip.shard_color = Color(0.62, 0.74, 0.78)
	carafe_ip.stain_color = Color(0.46, 0.68, 0.84, 0.58)
	carafe_ip.stain_radius = 0.48
	carafe_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	carafe_ip.bump_radius = 0.12
	var glass_k := MeshKit.mat(Color(0.58, 0.70, 0.74), 0.20)
	MeshKit.cyl(carafe_ip.visual_root, 0.068, 0.078, 0.15, Vector3(0.0, 0.075, 0.0), glass_k, Vector3.ZERO, 12, false)
	MeshKit.cyl(carafe_ip.visual_root, 0.044, 0.060, 0.08, Vector3(0.0, 0.185, 0.0), glass_k, Vector3.ZERO, 12, false)

	var can_island_ip := _create_prop(self, Vector3(-0.82, 0.78, 0.24), InteractiveProp.Behavior.TUMBLE_ROLL, "future")
	can_island_ip.roll_mode = true
	can_island_ip.sound_kind = "tin"
	can_island_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	MeshKit.cyl(can_island_ip.visual_root, 0.062, 0.062, 0.14, Vector3(0.0, 0.07, 0.0), MeshKit.mat(Color(0.24, 0.27, 0.32), 0.76, 0.36), Vector3.ZERO, 10, false)

	# Ciotola di rame con frutta + 2 mele/agrumi che rotolano via!
	var fbowl_ip := _create_prop(self, Vector3(-0.42, 0.78, 0.32), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	fbowl_ip.sound_kind = "tin"
	fbowl_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	MeshKit.cyl(fbowl_ip.visual_root, 0.16, 0.11, 0.11, Vector3(0.0, 0.055, 0.0), copper, Vector3.ZERO, 14, false)
	var apple_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.64, 0.20, 0.16), 0.58))
	var orange_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.44, 0.14), 0.62))
	MeshKit.sphere(fbowl_ip.visual_root, 0.052, Vector3(-0.04, 0.11, 0.02), apple_m, Vector3.ONE, false)
	MeshKit.sphere(fbowl_ip.visual_root, 0.050, Vector3(0.05, 0.11, -0.03), orange_m, Vector3.ONE, false)
	for fi_i in range(2):
		var fr_ip := _create_prop(self, Vector3(-0.18 - float(fi_i) * 0.08, 0.78 + 0.048, 0.38 - float(fi_i) * 0.14), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
		fr_ip.roll_mode = true
		fr_ip.mass_tier = InteractiveProp.MassTier.LIGHT
		fr_ip.collision_radius = 0.14
		fr_ip.sound_kind = "wood"
		fr_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78 + 0.048)
		fr_ip.bump_radius = 0.10
		MeshKit.sphere(fr_ip.visual_root, 0.048, Vector3.ZERO, apple_m if fi_i == 0 else orange_m, Vector3.ONE, false)

	# Pagnotta e cucchiaio di legno spingibili sul tagliere
	var bread_ip := _create_prop(self, Vector3(-0.96, 0.82, 0.69), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	bread_ip.sound_kind = "cushion"
	bread_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.82)
	MeshKit.sphere(bread_ip.visual_root, 0.11, Vector3(0.0, 0.055, 0.0), MeshKit.mat(Color(0.64, 0.44, 0.22), 0.90), Vector3(1.45, 0.68, 0.92), false)

	var spoon_ip := _create_prop(self, Vector3(-0.62, 0.80, 0.82), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	spoon_ip.sound_kind = "wood"
	spoon_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.80)
	MeshKit.cyl(spoon_ip.visual_root, 0.011, 0.010, 0.28, Vector3.ZERO, oak, Vector3(0.0, 0.35, PI * 0.5), 8, false)
	MeshKit.sphere(spoon_ip.visual_root, 0.032, Vector3(0.14, 0.0, 0.05), oak, Vector3(1.3, 0.42, 0.9), false)

	# Tazza in ceramica fragile sul lato Sud-Est dell'isola (lontana dal barattolo semi)
	var kcup_ip := _create_prop(self, Vector3(0.18, 0.78, 0.86), InteractiveProp.Behavior.FRAGILE, "both")
	kcup_ip.fragile_kind = "ceramic"
	kcup_ip.stain_kind = "tea"
	kcup_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	kcup_ip.collision_radius = 0.16
	kcup_ip.shard_color = Color(0.72, 0.68, 0.60)
	kcup_ip.stain_color = Color(0.44, 0.24, 0.10, 0.60)
	kcup_ip.stain_radius = 0.38
	kcup_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	kcup_ip.bump_radius = 0.12
	MeshKit.cyl(kcup_ip.visual_root, 0.050, 0.038, 0.072, Vector3(0.0, 0.036, 0.0), ceramic_cream, Vector3.ZERO, 12, false)

	# 3 oggetti gratuiti di caos felino persistente sull'isola (tracciati in GameState.room_prop_traces -> rotti/sparsi nel 2056!)
	var spice_ip := _create_prop(self, Vector3(-0.08, 0.78, 0.02), InteractiveProp.Behavior.FRAGILE, "both")
	spice_ip.prop_link_id = "r3_spice_shaker"
	spice_ip.fragile_kind = "glass"
	spice_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	spice_ip.collision_radius = 0.14
	spice_ip.shard_color = Color(0.76, 0.42, 0.18)
	spice_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	spice_ip.bump_radius = 0.12
	MeshKit.cyl(spice_ip.visual_root, 0.036, 0.038, 0.11, Vector3(0.0, 0.055, 0.0), MeshKit.mat(Color(0.74, 0.36, 0.16), 0.34), Vector3.ZERO, 10, false)
	MeshKit.cyl(spice_ip.visual_root, 0.038, 0.038, 0.020, Vector3(0.0, 0.12, 0.0), brass, Vector3.ZERO, 10, false)

	var saucer_ip := _create_prop(self, Vector3(0.46, 0.785, 0.96), InteractiveProp.Behavior.FRAGILE, "both")
	saucer_ip.prop_link_id = "r3_island_saucer"
	saucer_ip.fragile_kind = "ceramic"
	saucer_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	saucer_ip.collision_radius = 0.16
	saucer_ip.shard_color = Color(0.76, 0.74, 0.68)
	saucer_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.785)
	saucer_ip.bump_radius = 0.14
	MeshKit.cyl(saucer_ip.visual_root, 0.11, 0.082, 0.018, Vector3(0.0, 0.009, 0.0), ceramic_sage, Vector3.ZERO, 14, false)

	var ladle_ip := _create_prop(self, Vector3(-0.38, 0.80, 1.06), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	ladle_ip.prop_link_id = "r3_copper_ladle"
	ladle_ip.sound_kind = "tin"
	ladle_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	ladle_ip.collision_radius = 0.15
	ladle_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.80)
	MeshKit.cyl(ladle_ip.visual_root, 0.010, 0.010, 0.28, Vector3.ZERO, copper, Vector3(0.0, -0.25, PI * 0.5), 8, false)
	MeshKit.sphere(ladle_ip.visual_root, 0.044, Vector3(0.14, 0.0, -0.04), copper, Vector3(1.1, 0.65, 1.1), false)

	# Sgabello solido a sinistra dell'isola (-2.15, 0, 0.85, top 0.44) + 2° sgabello rustico a Sud-Ovest (-1.15, 0, 1.78)
	_add_contact_shadow(Vector2(0.90, 0.84), Vector3(-2.15, 0.006, 0.85), 0.42)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.76, 0.44, 0.72), Vector3(-2.15, 0.0, 0.85), 0.08, ageable_materials)

	var stool2 := Node3D.new()
	stool2.position = Vector3(-1.15, 0.0, 1.78)
	stool2.rotation.y = deg_to_rad(-12.0)
	add_child(stool2)
	_add_contact_shadow(Vector2(0.62, 0.62), Vector3(-1.15, 0.006, 1.78), 0.38)
	var stool2_seat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.82, 0.74, 0.66), 0.88, 0.0, oak_tex), Color(0.56, 0.65, 0.78), 0.08, Color(0.105, 0.120, 0.150))
	MeshKit.cyl(stool2, 0.23, 0.23, 0.045, Vector3(0.0, 0.42, 0.0), stool2_seat, Vector3.ZERO, 14)
	for s2_a in [0.4, 2.0, 3.6, 5.2]:
		MeshKit.cyl(stool2, 0.032, 0.026, 0.42, Vector3(cos(s2_a) * 0.15, 0.21, sin(s2_a) * 0.15), walnut, Vector3.ZERO, 8)

	# Oggetto Enigma 1 (Sol 1956): Barattolo di vetro con semi & ghiande sul bordo Est dell'isola
	var jar_glass := MeshKit.optical_glass_mat(Color(0.86, 0.64, 0.30), 0.0, 0.34, 0.68, 0.36, 1.2)
	var acorn_mat := MeshKit.mat(Color(0.38, 0.22, 0.11), 0.72)
	var seed_label := MeshKit.mat(Color(0.88, 0.82, 0.68), 0.88)
	_seeds_jar_intact = Node3D.new()
	_seeds_jar_intact.position = JAR_START_POS
	add_child(_seeds_jar_intact)
	MeshKit.cyl(_seeds_jar_intact, 0.145, 0.138, 0.25, Vector3(0.0, 0.125, 0.0), jar_glass, Vector3.ZERO, 16)
	MeshKit.cyl(_seeds_jar_intact, 0.105, 0.145, 0.065, Vector3(0.0, 0.28, 0.0), jar_glass, Vector3.ZERO, 16)
	MeshKit.cyl(_seeds_jar_intact, 0.115, 0.115, 0.042, Vector3(0.0, 0.33, 0.0), copper, Vector3.ZERO, 16)
	MeshKit.cyl(_seeds_jar_intact, 0.148, 0.148, 0.095, Vector3(0.0, 0.13, 0.0), seed_label, Vector3.ZERO, 16)
	MeshKit.cyl(_seeds_jar_intact, 0.115, 0.115, 0.022, Vector3(0.0, 0.305, 0.0), brass, Vector3.ZERO, 14)
	# Ghiande visibili nel barattolo
	for ai in range(3):
		var ang := float(ai) * 2.1
		MeshKit.sphere(_seeds_jar_intact, 0.042, Vector3(cos(ang) * 0.05, 0.09, sin(ang) * 0.05), acorn_mat, Vector3(1.0, 1.2, 1.0), false)

	# Cocci di vetro scuri (<= 0.25 nel 2056), terra e semi sparsi esattamente nel punto d'impatto (1.88, 0.0, -0.35)
	_seeds_jar_broken = Node3D.new()
	_seeds_jar_broken.position = JAR_IMPACT_POS
	_seeds_jar_broken.visible = false
	add_child(_seeds_jar_broken)
	var broken_soil_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.14, 0.10), 0.96), Color(0.56, 0.65, 0.78), 0.04, Color(0.09, 0.10, 0.13))
	var broken_shard_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.34, 0.20), 0.42), Color(0.56, 0.65, 0.78), 0.44, Color(0.14, 0.17, 0.21))
	var broken_acorn_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.22, 0.11), 0.76), Color(0.56, 0.65, 0.78), 0.16, Color(0.13, 0.12, 0.14))
	MeshKit.cyl(_seeds_jar_broken, 0.34, 0.34, 0.018, Vector3(0.0, 0.010, 0.0), broken_soil_mat, Vector3.ZERO, 14, false)
	MeshKit.box(_seeds_jar_broken, Vector3(0.16, 0.026, 0.12), Vector3(0.14, 0.016, 0.08), broken_shard_mat, Vector3(0.16, 0.55, 0.22), false)
	MeshKit.box(_seeds_jar_broken, Vector3(0.14, 0.022, 0.10), Vector3(-0.15, 0.014, -0.07), broken_shard_mat, Vector3(-0.18, -0.42, 0.15), false)
	MeshKit.cyl(_seeds_jar_broken, 0.11, 0.11, 0.036, Vector3(0.24, 0.022, -0.14), copper, Vector3(0.24, 0.4, 0.35), 14, false)
	for si in range(5):
		var sang := float(si) * 1.26 + 0.3
		var sr := 0.10 + float(si % 3) * 0.075
		MeshKit.sphere(_seeds_jar_broken, 0.036, Vector3(cos(sang) * sr, 0.026, sin(sang) * sr), broken_acorn_mat, Vector3(1.0, 0.85, 1.2), false)

	# =========================================================================
	# ZONA FOCALE 2: Stufa a legna iconica in ghisa + canna fumaria (Nord-Ovest)
	# =========================================================================
	var stove := Node3D.new()
	stove.position = Vector3(-3.85, 0.0, -4.42)
	add_child(stove)
	_add_contact_shadow(Vector2(2.42, 1.56), Vector3(-3.85, 0.005, -4.42), 0.58)
	# Basamento in pietra serena scolpita sotto la stufa + cornice para-braci in ferro battuto
	var stove_stone := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.44, 0.42, 0.40), 1.0, 0.0, ProcTextures.stone_albedo()))
	stove_stone.uv1_scale = Vector3(2.0, 1.4, 1.0)
	stove_stone.normal_enabled = true
	stove_stone.normal_texture = ProcTextures.stone_normal()
	stove_stone.normal_scale = 0.62
	stove_stone.roughness = 1.0
	stove_stone.roughness_texture = ProcTextures.stone_roughness()
	stove_stone.metallic_specular = 0.10
	MeshKit.box(stove, Vector3(2.26, 0.055, 1.38), Vector3(0.0, 0.028, 0.04), stove_stone)
	MeshKit.box(stove, Vector3(2.02, 0.036, 0.036), Vector3(0.0, 0.94, 0.58), brass, Vector3.ZERO, false)
	for rail_x in [-0.94, 0.94]:
		MeshKit.box(stove, Vector3(0.032, 0.032, 0.10), Vector3(rail_x, 0.94, 0.54), brass, Vector3.ZERO, false)
	_stove_fire_mat = MeshKit.mat(Color(0.74, 0.30, 0.10), 0.68, 0.0, null, Color(0.94, 0.38, 0.10), 0.86)
	ModelKit.place(stove, "kitchenStove", Vector3(1.92, 0.96, 1.12), Vector3(0.0, 0.045, 0.0), 0.0, ageable_materials, {
		"metal": iron,
		"wood": iron,
		"metalDark": iron,
		"glass": _stove_fire_mat,
	})
	# Canna fumaria in ghisa che sale pulita fino al soffitto (mai interrotta!)
	MeshKit.cyl(stove, 0.125, 0.125, 5.55, Vector3(-0.56, 3.70, -0.32), iron, Vector3.ZERO, 14)
	MeshKit.cyl(stove, 0.165, 0.165, 0.09, Vector3(-0.56, 1.03, -0.32), brass, Vector3.ZERO, 14)
	MeshKit.cyl(stove, 0.155, 0.155, 0.08, Vector3(-0.56, 2.85, -0.32), iron, Vector3.ZERO, 14)
	# Tubicino storico in rame a parete vicino alla stufa (collari in ottone e gomito verso il dado)
	MeshKit.cyl(stove, 0.022, 0.022, 2.42, Vector3(1.12, 1.56, -0.72), copper, Vector3.ZERO, 10, false)
	MeshKit.cyl(stove, 0.022, 0.022, 0.42, Vector3(0.92, 0.42, -0.72), copper, Vector3(0.0, 0.0, PI * 0.5), 10, false)
	MeshKit.sphere(stove, 0.030, Vector3(1.12, 0.42, -0.72), brass, Vector3.ONE, false)
	for clamp_y in [0.85, 1.65, 2.42]:
		MeshKit.box(stove, Vector3(0.072, 0.026, 0.078), Vector3(1.12, clamp_y, -0.74), brass, Vector3.ZERO, false)
	MeshKit.cyl(stove, 0.044, 0.044, 0.032, Vector3(1.12, 2.76, -0.74), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
	# Piastre circolari della stufa + sportello fuoco con griglia in ferro battuto + bollitore in rame
	for bpx in [-0.46, 0.36]:
		MeshKit.cyl(stove, 0.22, 0.23, 0.018, Vector3(bpx, 1.01, 0.06), iron, Vector3.ZERO, 16, false)
	MeshKit.box(stove, Vector3(0.58, 0.36, 0.030), Vector3(-0.22, 0.60, 0.56), brass, Vector3.ZERO, false)
	MeshKit.box(stove, Vector3(0.46, 0.24, 0.036), Vector3(-0.22, 0.60, 0.565), _stove_fire_mat, Vector3.ZERO, false)
	for sbar_x in [-0.36, -0.22, -0.08]:
		MeshKit.box(stove, Vector3(0.020, 0.24, 0.018), Vector3(sbar_x, 0.60, 0.586), iron, Vector3.ZERO, false)
	# Fuliggine morbida attorno allo sportello della stufa e al tubo fumario a parete
	PostApocKit.add_soot_decal(stove, Vector3(-0.22, 0.84, 0.585), 0.0, Vector2(0.84, 0.42), 0.48)
	PostApocKit.add_soot_decal(stove, Vector3(-0.56, 1.98, -0.52), 0.0, Vector2(0.68, 0.92), 0.44)
	MeshKit.cyl(stove, 0.15, 0.20, 0.22, Vector3(0.36, 1.07, 0.05), copper, Vector3.ZERO, 16)
	MeshKit.sphere(stove, 0.028, Vector3(0.36, 1.20, 0.05), brass, Vector3.ONE, false)
	MeshKit.cyl(stove, 0.012, 0.012, 0.22, Vector3(0.36, 1.24, 0.05), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	MeshKit.cyl(stove, 0.026, 0.036, 0.18, Vector3(0.55, 1.13, 0.05), copper, Vector3(0.0, 0.0, -0.75), 10)
	MeshKit.cyl(stove, 0.18, 0.18, 0.16, Vector3(-0.18, 1.04, 0.12), iron, Vector3.ZERO, 16)
	# Coperchio pentola interattivo sulla stufa (salta con suono metallico + sbuffo vapore!)
	var lid_ip := _create_prop(self, Vector3(-4.03, 1.13, -4.30), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	lid_ip.toggle_kind = "pot_lid"
	lid_ip.toggle_node = lid_ip.visual_root
	lid_ip.paw_radius = 1.45
	lid_ip.allow_bump = false
	MeshKit.cyl(lid_ip.visual_root, 0.19, 0.19, 0.03, Vector3.ZERO, copper, Vector3.ZERO, 16)
	MeshKit.sphere(lid_ip.visual_root, 0.024, Vector3(0.0, 0.03, 0.0), brass, Vector3.ONE, false)
	for phx in [-0.39, 0.03]:
		MeshKit.cyl(stove, 0.012, 0.012, 0.08, Vector3(phx, 1.08, 0.12), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	# Braci stufa interattive nel 1956
	var stove_embers_ip := _create_prop(self, Vector3(-4.07, 0.52, -3.82), InteractiveProp.Behavior.SPLASH_SPORE, "past")
	stove_embers_ip.splash_kind = "embers"
	stove_embers_ip.paw_radius = 1.35
	stove_embers_ip.allow_bump = false

	# Gruppo fuoco 1956 (spento completamente nel 2056)
	_stove_fire_group_1956 = Node3D.new()
	stove.add_child(_stove_fire_group_1956)
	_stove_flame_mat = StandardMaterial3D.new()
	_stove_flame_mat.albedo_color = Color(0.96, 0.54, 0.16, 0.86)
	_stove_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stove_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stove_flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for fi in range(3):
		var fl := MeshKit.cyl(_stove_fire_group_1956, 0.016, 0.054, 0.20, Vector3(-0.34 + float(fi) * 0.11, 0.58, -0.10), _stove_flame_mat, Vector3.ZERO, 8)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stove_flame_nodes.append(fl)

	# Riflesso caldo della brace che lambisce le piastrelle davanti allo sportello della stufa nel 1956
	_stove_floor_glow_mat = StandardMaterial3D.new()
	_stove_floor_glow_mat.set_meta(&"glossy_category", "fx")
	_stove_floor_glow_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	_stove_floor_glow_mat.albedo_color = Color(0.94, 0.44, 0.14, 0.22)
	_stove_floor_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stove_floor_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_stove_floor_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stove_floor_glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_stove_floor_glow_mesh = MeshKit.plane(_stove_fire_group_1956, Vector2(1.45, 1.15), Vector3(-0.18, 0.012, 1.02), _stove_floor_glow_mat)
	_stove_floor_glow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Vapore morbido avorio semitrasparente dal bollitore e dalla pentola in rame (fade-in/fade-out, solo 1956)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	steam_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	steam_mat.vertex_color_use_as_albedo = true
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var steam_grad := Gradient.new()
	steam_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.68, 1.0])
	steam_grad.colors = PackedColorArray([
		Color(0.95, 0.91, 0.84, 0.0),
		Color(0.95, 0.91, 0.84, 0.34),
		Color(0.94, 0.90, 0.84, 0.20),
		Color(0.94, 0.90, 0.84, 0.0),
	])
	var steam_mesh := QuadMesh.new()
	steam_mesh.size = Vector2(0.22, 0.22)

	_kettle_steam_particles = CPUParticles3D.new()
	_kettle_steam_particles.position = Vector3(-3.32, 1.24, -4.36)
	_kettle_steam_particles.amount = 7
	_kettle_steam_particles.lifetime = 3.4
	_kettle_steam_particles.speed_scale = 0.62
	_kettle_steam_particles.color_ramp = steam_grad
	_kettle_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_kettle_steam_particles.emission_box_extents = Vector3(0.06, 0.03, 0.06)
	_kettle_steam_particles.direction = Vector3(0.0, 1.0, 0.0)
	_kettle_steam_particles.spread = 16.0
	_kettle_steam_particles.gravity = Vector3(0.0, 0.015, 0.0)
	_kettle_steam_particles.initial_velocity_min = 0.06
	_kettle_steam_particles.initial_velocity_max = 0.13
	_kettle_steam_particles.scale_amount_min = 0.75
	_kettle_steam_particles.scale_amount_max = 1.35
	_kettle_steam_particles.mesh = steam_mesh
	_kettle_steam_particles.material_override = steam_mat
	_kettle_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_kettle_steam_particles)

	_pot_steam_particles = CPUParticles3D.new()
	_pot_steam_particles.position = Vector3(-4.03, 1.18, -4.30)
	_pot_steam_particles.amount = 6
	_pot_steam_particles.lifetime = 3.6
	_pot_steam_particles.speed_scale = 0.56
	_pot_steam_particles.color_ramp = steam_grad
	_pot_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pot_steam_particles.emission_box_extents = Vector3(0.11, 0.03, 0.11)
	_pot_steam_particles.direction = Vector3(0.0, 1.0, 0.0)
	_pot_steam_particles.spread = 18.0
	_pot_steam_particles.gravity = Vector3(0.0, 0.012, 0.0)
	_pot_steam_particles.initial_velocity_min = 0.05
	_pot_steam_particles.initial_velocity_max = 0.11
	_pot_steam_particles.scale_amount_min = 0.85
	_pot_steam_particles.scale_amount_max = 1.50
	_pot_steam_particles.mesh = steam_mesh
	_pot_steam_particles.material_override = steam_mat
	_pot_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pot_steam_particles)

	# Gruppo cenere fredda 2056 davanti alla stufa
	_stove_ash_group_2056 = Node3D.new()
	_stove_ash_group_2056.visible = false
	stove.add_child(_stove_ash_group_2056)
	var ash_m := MeshKit.mat(Color(0.24, 0.25, 0.28), 0.98)
	MeshKit.cyl(_stove_ash_group_2056, 0.36, 0.44, 0.035, Vector3(0.0, 0.018, 0.64), ash_m, Vector3.ZERO, 12, false)

	var rug_std := MeshKit.mat(Color(0.94, 0.92, 0.90), 1.0, 0.0, ProcTextures.salon_rug(false, "kitchen"))
	rug_std.set_meta(&"preserve_rug_tint_2056", true)
	var rug_mat := MeshKit.register_ageable(ageable_materials, rug_std, Color(0.56, 0.65, 0.78), 0.0, Color(0.32, 0.36, 0.44))
	rug_mat.normal_enabled = true
	rug_mat.normal_texture = ProcTextures.rug_weave_normal()
	rug_mat.normal_scale = 0.50
	rug_mat.roughness = 1.0
	rug_mat.roughness_texture = ProcTextures.rug_weave_roughness()
	rug_mat.detail_enabled = true
	rug_mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	rug_mat.detail_albedo = ProcTextures.rug_weave_detail()
	rug_mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	rug_mat.metallic_specular = 0.04
	_rug_mesh = MeshKit.thick_rug(self, Vector2(1.95, 0.82), Vector3(-3.85, 0.018, -3.28), rug_mat, Vector3(0.0, 0.024, 0.0), 0.012)
	_rug_mesh.set_meta(&"skip_dust_2056", true)
	_rug_mesh.set_meta(&"is_rug", true)
	_add_rug_fringes(_rug_mesh, Vector2(1.95, 0.82))
	register_reactive_fabric(_rug_mesh, Vector2(0.98, 0.42), false)

	# =========================================================================
	# ZONA FOCALE 3: Vero acquaio anni '50 (CraftedMeshes kitchen_sink_1950s: legno salvia, pietra serena, collo d'oca)
	# =========================================================================
	var sink_root := Node3D.new()
	sink_root.position = Vector3(0.95, 0.0, -4.52)
	add_child(sink_root)
	add_contact_shadow(self, Vector2(2.44, 1.12), 0.48, Vector3(0.95, 0.004, -4.52))
	var sink_crafted := CraftedMeshes.build_asset("kitchen_sink_1950s", ageable_materials)
	sink_crafted.rotation.y = PI
	sink_root.add_child(sink_crafted)
	var sink_wood_mi := sink_crafted.get_node_or_null("mat_wood") as MeshInstance3D
	var sink_wood: Material = sink_wood_mi.material_override if sink_wood_mi != null else oak
	var sink_brass_mi := sink_crafted.get_node_or_null("mat_brass") as MeshInstance3D
	var sink_brass: Material = sink_brass_mi.material_override if sink_brass_mi != null else brass
	set_meta(&"sink_brass_mat", sink_brass)
	var stoneware_m := MeshKit.mat(Color(0.48, 0.44, 0.38), 0.74)
	ageable_materials.append({
		"mat": stoneware_m,
		"shader_mat": null,
		"past_color": Color(0.48, 0.44, 0.38),
		"future_color": Color(0.14, 0.17, 0.21),
		"past_rough": 0.74,
		"future_rough": 0.94,
	})
	var faucet_ip := _create_prop(self, Vector3(0.95, 0.98, -4.78), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	_faucet_ip = faucet_ip
	faucet_ip.toggle_kind = "faucet"
	faucet_ip.toggle_node = faucet_ip.visual_root
	faucet_ip.paw_radius = 1.45
	faucet_ip.allow_bump = false
	MeshKit.cyl(faucet_ip.visual_root, 0.018, 0.022, 0.022, Vector3(0.0, -0.05, -0.08), sink_brass, Vector3.ZERO, 8, false)
	faucet_ip.faucet_toggled.connect(func(is_open: bool, _is_fut: bool) -> void:
		set_meta(&"faucet_running", is_open)
	)
	var stream_m := StandardMaterial3D.new()
	stream_m.albedo_color = Color(0.56, 0.78, 0.94, 0.62)
	stream_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stream_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var f_stream := MeshKit.cyl(sink_root, 0.013, 0.020, 0.40, Vector3(0.0, 0.81, -0.10), stream_m, Vector3.ZERO, 10, false)
	f_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_stream.visible = false
	f_stream.name = "FaucetWaterStream"
	set_meta(&"faucet_stream_node", f_stream)
	var rip_m := StandardMaterial3D.new()
	rip_m.albedo_color = Color(0.72, 0.88, 0.98, 0.58)
	rip_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rip_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var f_rip := MeshKit.cyl(sink_root, 0.11, 0.11, 0.006, Vector3(0.0, 0.616, -0.10), rip_m, Vector3.ZERO, 14, false)
	f_rip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f_rip.visible = false
	f_rip.name = "FaucetWaterRipple"
	set_meta(&"faucet_ripple_node", f_rip)

	# 2056: scie umide scure e gocce lente che colano dal bordo della vasca in pietra dell'acquaio
	var drip_streak_m := StandardMaterial3D.new()
	drip_streak_m.set_meta(&"glossy_category", "water")
	drip_streak_m.albedo_color = Color(0.10, 0.15, 0.22, 0.46)
	drip_streak_m.roughness = 0.16
	drip_streak_m.metallic_specular = 0.48
	drip_streak_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_streak_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for ds_x in [0.78, 1.14]:
		var streak := MeshKit.box(future_ruin_root, Vector3(0.022, 0.26, 0.008), Vector3(ds_x, 0.68, -4.01), drip_streak_m, Vector3.ZERO, false)
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drip_p_mat := StandardMaterial3D.new()
	drip_p_mat.set_meta(&"glossy_category", "fx")
	drip_p_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	drip_p_mat.albedo_color = Color(0.28, 0.42, 0.58, 0.68)
	drip_p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drip_p_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drip_p_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var drip_quad := QuadMesh.new()
	drip_quad.size = Vector2(0.022, 0.042)
	_sink_drip_particles = CPUParticles3D.new()
	_sink_drip_particles.position = Vector3(0.96, 0.78, -4.01)
	_sink_drip_particles.amount = 4
	_sink_drip_particles.lifetime = 1.45
	_sink_drip_particles.speed_scale = 0.72
	_sink_drip_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sink_drip_particles.emission_box_extents = Vector3(0.24, 0.02, 0.02)
	_sink_drip_particles.direction = Vector3(0.0, -1.0, 0.0)
	_sink_drip_particles.spread = 3.0
	_sink_drip_particles.gravity = Vector3(0.0, -1.65, 0.0)
	_sink_drip_particles.initial_velocity_min = 0.04
	_sink_drip_particles.initial_velocity_max = 0.12
	_sink_drip_particles.mesh = drip_quad
	_sink_drip_particles.material_override = drip_p_mat
	_sink_drip_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sink_drip_particles.emitting = false
	future_ruin_root.add_child(_sink_drip_particles)

	# Cassetto credenza apribile come gradino scalabile (con tappo di sughero nascosto!)
	var r3_dr_ip := _create_prop(self, Vector3(1.62, 0.52, -4.04), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	r3_dr_ip.toggle_kind = "drawer"
	r3_dr_ip.slide_offset = Vector3(0.0, 0.0, 0.44)
	r3_dr_ip.drawer_size = Vector3(0.56, 0.14, 0.44)
	r3_dr_ip.drawer_top_offset_y = 0.08
	r3_dr_ip.drawer_toy_kind = "cork"
	r3_dr_ip.toggle_node = r3_dr_ip.visual_root
	r3_dr_ip.paw_radius = 1.25
	r3_dr_ip.allow_bump = false
	MeshKit.box(r3_dr_ip.visual_root, Vector3(0.56, 0.14, 0.045), Vector3.ZERO, sink_wood, Vector3.ZERO, false)
	MeshKit.box(r3_dr_ip.visual_root, Vector3(0.52, 0.025, 0.42), Vector3(0.0, -0.055, -0.21), oak, Vector3.ZERO, false)
	MeshKit.box(r3_dr_ip.visual_root, Vector3(0.03, 0.12, 0.42), Vector3(-0.25, 0.0, -0.21), oak, Vector3.ZERO, false)
	MeshKit.box(r3_dr_ip.visual_root, Vector3(0.03, 0.12, 0.42), Vector3(0.25, 0.0, -0.21), oak, Vector3.ZERO, false)
	MeshKit.cyl(r3_dr_ip.visual_root, 0.020, 0.020, 0.036, Vector3(0.0, 0.0, 0.036), sink_brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)

	# Cassa a doghe in legno aperta lungo la parete Ovest vicino a credenza e stufa ("If I fits, I sits")
	add_cat_box(Vector3(-5.02, 0.0, -1.48), Vector3(0.70, 0.24, 0.56), "wood", 0.22, "both", null, true)

	# Strofinaccio appeso davanti all'acquaio (SWAY_TILT)
	var towel_ip := _create_prop(self, Vector3(0.32, 0.64, -4.02), InteractiveProp.Behavior.SWAY_TILT, "both")
	towel_ip.sound_kind = "cushion"
	towel_ip.bump_radius = 0.20
	MeshKit.box(towel_ip.visual_root, Vector3(0.30, 0.38, 0.028), Vector3(0.0, -0.18, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.80, 0.76), 0.95, 0.0, ProcTextures.gingham_cloth()), Color(0.56, 0.65, 0.78), 0.04, Color(0.13, 0.16, 0.20)), Vector3.ZERO, false)

	# Scolapiatti in legno scuro con piatti in terracotta smaltata opaca e brocca salvia
	MeshKit.box(sink_root, Vector3(0.42, 0.028, 0.34), Vector3(-0.74, 0.855, -0.12), walnut, Vector3.ZERO, false)
	for rx_s in [-0.93, -0.55]:
		MeshKit.box(sink_root, Vector3(0.028, 0.24, 0.32), Vector3(rx_s, 0.96, -0.12), walnut, Vector3.ZERO, false)
	MeshKit.cyl(sink_root, 0.010, 0.010, 0.40, Vector3(-0.74, 1.04, -0.24), dark_trim, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	MeshKit.cyl(sink_root, 0.010, 0.010, 0.40, Vector3(-0.74, 0.94, 0.01), dark_trim, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	for dsi in range(4):
		MeshKit.cyl(sink_root, 0.13, 0.13, 0.018, Vector3(-0.86 + float(dsi) * 0.078, 0.97, -0.12), stoneware_m, Vector3(0.08, 0.0, PI * 0.5), 14, false)
	var sink_pitcher_ip := _create_prop(self, Vector3(1.71, 0.84, -4.62), InteractiveProp.Behavior.FRAGILE, "both")
	sink_pitcher_ip.fragile_kind = "ceramic"
	sink_pitcher_ip.stain_kind = "water"
	sink_pitcher_ip.mass_tier = InteractiveProp.MassTier.MEDIUM
	sink_pitcher_ip.collision_radius = 0.19
	sink_pitcher_ip.shard_color = Color(0.36, 0.46, 0.38)
	sink_pitcher_ip.stain_color = Color(0.42, 0.64, 0.80, 0.56)
	sink_pitcher_ip.stain_radius = 0.46
	sink_pitcher_ip.set_surface_rect(0.95, -4.52, 1.12, 0.48, 0.84)
	sink_pitcher_ip.paw_radius = 1.35
	MeshKit.cyl(sink_pitcher_ip.visual_root, 0.075, 0.11, 0.24, Vector3(0.0, 0.12, 0.0), ceramic_sage, Vector3.ZERO, 14, false)

	# 2 Vasetti di erbe aromatiche sul davanzale Nord (SWAY_TILT)
	for hx in [0.52, 1.38]:
		var herb_ip := _create_prop(self, Vector3(hx, 1.66, -hd + 0.22), InteractiveProp.Behavior.SWAY_TILT, "past")
		herb_ip.sound_kind = "foliage"
		herb_ip.paw_radius = 1.40
		herb_ip.height_tolerance = 1.85
		herb_ip.allow_bump = false
		MeshKit.cyl(herb_ip.visual_root, 0.075, 0.056, 0.12, Vector3(0.0, 0.06, 0.0), MeshKit.mat(Color(0.56, 0.30, 0.20), 0.90), Vector3.ZERO, 10, false)
		MeshKit.sphere(herb_ip.visual_root, 0.085, Vector3(0.0, 0.16, 0.0), MeshKit.mat(Color(0.22, 0.40, 0.20), 0.88), Vector3(1.1, 0.85, 1.1), false)

	# Barra con mestoli e padella in rame appesi sulla parete Nord (SWAY_TILT metallico)
	var rail_ip := _create_prop(self, Vector3(-1.75, 2.02, -hd + 0.18), InteractiveProp.Behavior.SWAY_TILT, "both")
	rail_ip.sound_kind = "tin"
	rail_ip.paw_radius = 1.45
	rail_ip.height_tolerance = 2.25
	rail_ip.allow_bump = false
	MeshKit.cyl(self, 0.014, 0.014, 1.18, Vector3(-1.75, 2.04, -hd + 0.14), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	for ri in range(3):
		var rx: float = -0.34 + float(ri) * 0.34
		MeshKit.cyl(rail_ip.visual_root, 0.008, 0.008, 0.30, Vector3(rx, -0.15, 0.0), copper, Vector3.ZERO, 6, false)
		MeshKit.cyl(rail_ip.visual_root, 0.085 if ri == 1 else 0.048, 0.085 if ri == 1 else 0.048, 0.024, Vector3(rx, -0.32, 0.0), copper, Vector3(PI * 0.5, 0.0, 0.0), 12, false)

	# Secchio in legno/metallo interattivo sul pavimento vicino al lavello (SPLASH_SPORE water)
	add_contact_shadow(self, Vector2(0.46, 0.46), 0.40, Vector3(-0.48, 0.004, -4.35))
	var bucket_ip := _create_prop(self, Vector3(-0.48, 0.0, -4.35), InteractiveProp.Behavior.SPLASH_SPORE, "both")
	bucket_ip.splash_kind = "water"
	bucket_ip.bump_radius = 0.24
	MeshKit.cyl(bucket_ip.visual_root, 0.19, 0.15, 0.30, Vector3(0.0, 0.15, 0.0), oak, Vector3.ZERO, 14)
	MeshKit.cyl(bucket_ip.visual_root, 0.194, 0.194, 0.025, Vector3(0.0, 0.22, 0.0), iron, Vector3.ZERO, 14, false)
	MeshKit.cyl(bucket_ip.visual_root, 0.168, 0.168, 0.025, Vector3(0.0, 0.08, 0.0), iron, Vector3.ZERO, 14, false)

	# Credenza bassa decorativa lungo il muro Ovest + barattoli conserve/spezie fragili + pentolino rame
	_add_contact_shadow(Vector2(1.24, 1.98), Vector3(-5.52, 0.006, 0.55), 0.44)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.66, 0.76, 0.96), Vector3(-5.52, 0.0, 0.55), PI * 0.5, ageable_materials)
	var comm_plate_ip := _create_prop(self, Vector3(-5.48, 0.76, 0.18), InteractiveProp.Behavior.FRAGILE, "both")
	comm_plate_ip.prop_link_id = "r3_commode_plate"
	comm_plate_ip.fragile_kind = "ceramic"
	comm_plate_ip.shard_color = Color(0.74, 0.70, 0.62)
	comm_plate_ip.set_surface_rect(-5.52, 0.55, 0.48, 0.82, 0.76)
	MeshKit.cyl(comm_plate_ip.visual_root, 0.14, 0.10, 0.025, Vector3(0.0, 0.012, 0.0), ceramic_cream, Vector3.ZERO, 14, false)
	var comm_jar_ip := _create_prop(self, Vector3(-5.44, 0.76, 0.54), InteractiveProp.Behavior.FRAGILE, "both")
	comm_jar_ip.prop_link_id = "r3_commode_jar"
	comm_jar_ip.fragile_kind = "glass"
	comm_jar_ip.shard_color = Color(0.72, 0.44, 0.22)
	comm_jar_ip.set_surface_rect(-5.52, 0.55, 0.48, 0.82, 0.76)
	var comm_jar_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.38, 0.18), 0.32), Color(0.56, 0.65, 0.78), 0.66, Color(0.18, 0.17, 0.21))
	MeshKit.cyl(comm_jar_ip.visual_root, 0.056, 0.056, 0.15, Vector3(0.0, 0.075, 0.0), comm_jar_mat, Vector3.ZERO, 10, false)
	MeshKit.cyl(comm_jar_ip.visual_root, 0.060, 0.060, 0.022, Vector3(0.0, 0.16, 0.0), copper, Vector3.ZERO, 10, false)
	var comm_pot_ip := _create_prop(self, Vector3(-5.50, 0.76, 0.90), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	comm_pot_ip.prop_link_id = "r3_commode_pot"
	comm_pot_ip.sound_kind = "tin"
	comm_pot_ip.set_surface_rect(-5.52, 0.55, 0.48, 0.82, 0.76)
	MeshKit.cyl(comm_pot_ip.visual_root, 0.13, 0.16, 0.20, Vector3(0.0, 0.10, 0.0), copper, Vector3.ZERO, 14, false)

	# =========================================================================
	# ZONA FOCALE 4: Alta Credenza/Dispensa solida a Destra + Manovella + Contrappeso
	# =========================================================================
	var pantry := Node3D.new()
	pantry.position = Vector3(5.38, 0.0, -2.55)
	add_child(pantry)
	_add_contact_shadow(Vector2(1.48, 2.78), Vector3(5.38, 0.006, -2.55), 0.50)
	# Corpo base solido poggiato a terra (no scatola nera: noce caldo + cornice in rovere + piatti chiari in vista!)
	MeshKit.box(pantry, Vector3(1.16, 0.94, 2.48), Vector3(0.0, 0.47, 0.0), oak)
	for pdz in [-0.78, 0.0, 0.78]:
		MeshKit.box(pantry, Vector3(0.05, 0.68, 0.68), Vector3(-0.58, 0.48, pdz), walnut)
		MeshKit.box(pantry, Vector3(0.03, 0.52, 0.52), Vector3(-0.60, 0.48, pdz), oak, Vector3.ZERO, false)
		MeshKit.sphere(pantry, 0.030, Vector3(-0.64, 0.52, pdz + 0.18), brass, Vector3.ONE, false)
	# Piano intermedio sporgente e parte superiore a vetrina aperta con stoviglie illuminate
	MeshKit.box(pantry, Vector3(1.24, 0.07, 2.54), Vector3(-0.02, 0.96, 0.0), dark_trim)
	MeshKit.box(pantry, Vector3(0.10, 1.02, 2.44), Vector3(0.52, 1.48, 0.0), walnut)
	MeshKit.box(pantry, Vector3(1.12, 1.02, 0.10), Vector3(0.0, 1.48, -1.19), oak)
	MeshKit.box(pantry, Vector3(1.12, 1.02, 0.10), Vector3(0.0, 1.48, 1.19), oak)
	MeshKit.box(pantry, Vector3(1.06, 0.055, 2.30), Vector3(0.0, 1.46, 0.0), oak)
	# Tetto calpestabile della dispensa (y = 2.02)
	MeshKit.box(pantry, Vector3(1.24, 0.08, 2.54), Vector3(-0.02, 1.98, 0.0), oak)
	MeshKit.box(pantry, Vector3(1.28, 0.04, 2.58), Vector3(-0.02, 2.01, 0.0), dark_trim)
	# Piatti, barattoli di spezie e stoviglie ben leggibili nei ripiani aperti della credenza
	for psz in [-0.82, -0.34, 0.20, 0.74]:
		MeshKit.cyl(pantry, 0.16, 0.16, 0.022, Vector3(0.24, 1.16, psz), ceramic_cream, Vector3(0.0, 0.0, PI * 0.5 - 0.18), 14, false)
		MeshKit.cyl(pantry, 0.15, 0.15, 0.022, Vector3(0.24, 1.66, psz), ceramic_sage if psz > 0.0 else ceramic_cream, Vector3(0.0, 0.0, PI * 0.5 - 0.18), 14, false)
	MeshKit.cyl(pantry, 0.12, 0.15, 0.24, Vector3(-0.14, 1.12, -0.60), copper, Vector3.ZERO, 14, false)
	MeshKit.cyl(pantry, 0.10, 0.13, 0.22, Vector3(-0.14, 1.60, 0.55), copper, Vector3.ZERO, 14, false)
	var spice_amber := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.70, 0.40, 0.16), 0.28, 0.06), Color(0.56, 0.65, 0.78), 0.62, Color(0.18, 0.19, 0.23))
	var spice_herb := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.44, 0.26), 0.36, 0.04), Color(0.56, 0.65, 0.78), 0.68, Color(0.14, 0.19, 0.20))
	for sj_idx in range(3):
		var sjz := -0.05 + float(sj_idx) * 0.22
		var sjm: Material = spice_amber if sj_idx % 2 == 0 else spice_herb
		MeshKit.cyl(pantry, 0.052, 0.052, 0.14 + float(sj_idx % 2) * 0.03, Vector3(-0.22, 1.07, sjz), sjm, Vector3.ZERO, 10, false)
		MeshKit.cyl(pantry, 0.055, 0.055, 0.024, Vector3(-0.22, 1.16 + float(sj_idx % 2) * 0.015, sjz), copper, Vector3.ZERO, 10, false)

	# Piccolo sgabello rustico ai piedi della dispensa
	_add_contact_shadow(Vector2(0.80, 0.76), Vector3(4.18, 0.006, -1.65), 0.38)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.68, 0.44, 0.64), Vector3(4.18, 0.0, -1.65), -0.22, ageable_materials)

	# Applique calda a muro cliccabile sopra la dispensa
	var sconce_mat := MeshKit.mat(Color(0.92, 0.78, 0.54), 1.0, 0.0, ProcTextures.fabric_linen(Color(0.96, 0.92, 0.84)), Color(0.88, 0.62, 0.28), 0.74)
	sconce_mat.normal_enabled = true
	sconce_mat.normal_texture = ProcTextures.linen_normal()
	sconce_mat.normal_scale = 0.26
	sconce_mat.roughness = 1.0
	sconce_mat.roughness_texture = ProcTextures.linen_roughness()
	sconce_mat.backlight_enabled = true
	sconce_mat.backlight = Color(0.96, 0.72, 0.34)
	_sconce_shade_mat = MeshKit.register_ageable(ageable_materials, sconce_mat)
	var sconce_ip := _create_prop(self, Vector3(hw - 0.26, 2.75, -0.45), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	sconce_ip.toggle_kind = "lamp"
	sconce_ip.paw_radius = 1.50
	sconce_ip.height_tolerance = 2.65
	sconce_ip.allow_bump = false
	MeshKit.box(self, Vector3(0.06, 0.22, 0.14), Vector3(hw - 0.08, 2.75, -0.45), brass, Vector3.ZERO, false)
	MeshKit.cyl(sconce_ip.visual_root, 0.10, 0.18, 0.18, Vector3(0.0, 0.03, 0.0), _sconce_shade_mat, Vector3.ZERO, 12, false)

	# Sacco di farina in iuta vera accanto alla dispensa (4.42, 0.0, -3.95, base larga a terra, pieghe, spago e collo svasato)
	_add_contact_shadow(Vector2(0.76, 0.70), Vector3(4.42, 0.006, -3.95), 0.38)
	var sack_ip := _create_prop(self, Vector3(4.42, 0.0, -3.95), InteractiveProp.Behavior.SOFT_CAT, "both")
	sack_ip.sound_kind = "cushion"
	sack_ip.stain_kind = "flour"
	sack_ip.mass_tier = InteractiveProp.MassTier.HEAVY
	sack_ip.collision_radius = 0.28
	sack_ip.shard_color = Color(0.88, 0.85, 0.78)
	sack_ip.bump_radius = 0.26
	var burlap_tex := ProcTextures.fabric_weave(Color(0.54, 0.44, 0.30))
	var burlap_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.82), 0.96, 0.0, burlap_tex), Color(0.56, 0.65, 0.78), 0.02, Color(0.19, 0.22, 0.26))
	var burlap_fold := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.70), 0.97, 0.0, burlap_tex), Color(0.56, 0.65, 0.78), 0.01, Color(0.15, 0.17, 0.21))
	var twine_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.29, 0.16), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.15, 0.17, 0.21))
	var flour_dust_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.74, 0.66), 0.96), Color(0.56, 0.65, 0.78), 0.02, Color(0.24, 0.26, 0.30))
	# Base schiacciata ben appoggiata a y=0 + pancia morbida + pieghe laterali d'appoggio
	var sack_base := MeshKit.cyl(sack_ip.visual_root, 0.225, 0.265, 0.25, Vector3(0.0, 0.125, 0.0), burlap_m, Vector3(0.03, 0.0, -0.02), 14, false)
	sack_base.scale = Vector3(1.06, 1.0, 0.90)
	for ear_x in [-0.21, 0.21]:
		MeshKit.box(sack_ip.visual_root, Vector3(0.11, 0.075, 0.16), Vector3(float(ear_x), 0.038, 0.01), burlap_fold, Vector3(0.0, 0.22 * signf(float(ear_x)), -0.18 * signf(float(ear_x))), false)
	for pl_i in range(4):
		var pa: float = float(pl_i) * (PI * 0.5) + 0.35
		MeshKit.box(sack_ip.visual_root, Vector3(0.035, 0.18, 0.065), Vector3(cos(pa) * 0.19, 0.18, sin(pa) * 0.16), burlap_fold, Vector3(0.0, -pa, 0.12), false)
	# Spalla strozzata + cordino di spago + colletto aperto di tela svasata con spolverata di farina
	var sack_neck := MeshKit.cyl(sack_ip.visual_root, 0.122, 0.225, 0.11, Vector3(0.0, 0.295, 0.0), burlap_m, Vector3(0.04, 0.0, -0.02), 14, false)
	sack_neck.scale = Vector3(1.04, 1.0, 0.90)
	MeshKit.cyl(sack_ip.visual_root, 0.132, 0.132, 0.026, Vector3(0.0, 0.348, 0.005), twine_m, Vector3(0.04, 0.0, -0.02), 12, false)
	var sack_lip := MeshKit.cyl(sack_ip.visual_root, 0.175, 0.122, 0.095, Vector3(0.0, 0.402, 0.01), burlap_fold, Vector3(0.06, 0.0, -0.03), 14, false)
	sack_lip.scale = Vector3(1.06, 1.0, 0.92)
	MeshKit.cyl(sack_ip.visual_root, 0.135, 0.115, 0.022, Vector3(0.0, 0.388, 0.01), flour_dust_m, Vector3(0.06, 0.0, -0.03), 12, false)

	# Oggetto Enigma 2 (Nyx 2056): Manovella d'ottone in cima alla dispensa + contrappeso e catena verso la porta Est!
	var crank_base := Node3D.new()
	crank_base.position = Vector3(5.22, 2.02, -2.65)
	add_child(crank_base)
	var crank_brass := MeshKit.mat(Color(0.90, 0.72, 0.30), 0.20, 0.88, null, Color(0.55, 0.42, 0.16), 0.22)
	var handle_red := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.18, 0.16), 0.62), Color(0.56, 0.65, 0.78), 0.84, Color(0.18, 0.14, 0.18))
	MeshKit.box(crank_base, Vector3(0.32, 0.14, 0.34), Vector3(0.0, 0.07, 0.0), iron)
	MeshKit.cyl(crank_base, 0.12, 0.12, 0.08, Vector3(0.0, 0.16, 0.0), crank_brass, Vector3(0.0, 0.0, PI * 0.5), 14)
	_pantry_crank_pivot = Node3D.new()
	_pantry_crank_pivot.position = Vector3(0.0, 0.16, 0.0)
	crank_base.add_child(_pantry_crank_pivot)
	MeshKit.box(_pantry_crank_pivot, Vector3(0.05, 0.42, 0.05), Vector3(0.0, 0.21, 0.0), crank_brass)
	MeshKit.cyl(_pantry_crank_pivot, 0.045, 0.045, 0.18, Vector3(-0.08, 0.42, 0.0), handle_red, Vector3(0.0, 0.0, PI * 0.5), 12)

	# Cavo/asta d'ottone lungo il muro Est che collega visivamente la manovella -> contrappeso -> chiavistello porta!
	MeshKit.cyl(self, 0.022, 0.022, 1.85, Vector3(5.96, 2.95, -1.80), brass, Vector3(PI * 0.5, 0.0, 0.0), 10)
	MeshKit.cyl(self, 0.12, 0.12, 0.06, Vector3(5.96, 2.95, -0.92), brass, Vector3(0.0, 0.0, PI * 0.5), 14)
	_pantry_chain_mesh = MeshKit.cyl(self, 0.018, 0.018, 1.0, Vector3(5.96, 2.70, -0.92), iron, Vector3.ZERO, 8)
	_pantry_weight_node = Node3D.new()
	_pantry_weight_node.position = Vector3(5.96, WEIGHT_UP_Y, -0.92)
	add_child(_pantry_weight_node)
	MeshKit.cyl(_pantry_weight_node, 0.14, 0.17, 0.42, Vector3.ZERO, crank_brass, Vector3.ZERO, 14)
	MeshKit.cyl(_pantry_weight_node, 0.06, 0.06, 0.08, Vector3(0.0, 0.24, 0.0), iron, Vector3.ZERO, 10)
	# Chiavistello orizzontale che scorre aprendosi verso la porta Est
	_door_bolt_rod = MeshKit.cyl(self, 0.026, 0.026, 2.35, Vector3(6.02, 1.48, 0.36), crank_brass, Vector3(PI * 0.5, 0.0, 0.0), 10)

	# =========================================================================
	# RAMPA DI RADICI/RAMPICANTI 2056 (da (1.88, 0, -0.35) fino in cima alla dispensa!)
	# =========================================================================
	_vine_ramp_2056 = Node3D.new()
	_vine_ramp_2056.visible = false
	add_child(_vine_ramp_2056)
	_build_kitchen_vine_ramp_2056(_vine_ramp_2056)

	# =========================================================================
	# 5. Luce Cucina 1956: pomeriggio soleggiato caldo dalla finestra Nord + stufa a legna calda e applique
	_add_warm_spot(Vector3(0.95, 3.35, -4.65), Vector3(-0.35, 0.0, 0.55), Color(1.0, 0.86, 0.56), 2.95, 13.5, 62.0, 1.25, true, false)
	_add_warm_light(Vector3(0.35, 2.55, -1.65), Color(1.0, 0.88, 0.62), 0.78, 9.6, 1.60, false, 0.0)
	_add_warm_spot(Vector3(-3.65, 1.25, -3.95), Vector3(-1.15, 0.0, -0.55), Color(1.0, 0.58, 0.22), 2.45, 5.6, 54.0, 1.50, true, true)
	_add_warm_light(Vector3(-3.65, 0.92, -3.55), Color(1.0, 0.678, 0.40), 1.65, 4.2, 1.85, false, 0.28, true)
	var sconce_light := _add_warm_light(Vector3(4.25, 2.45, -1.65), Color(1.0, 0.745, 0.478), 1.15, 4.4, 1.85, false, 0.28)
	_add_lamp_halo(Vector3(-3.85, 0.62, -4.05), Color(0.98, 0.52, 0.18), 1.04, 0.20)
	_add_lamp_halo(Vector3(hw - 0.30, 2.75, -0.45), Color(0.96, 0.74, 0.38), 0.76, 0.15)
	sconce_ip.toggle_light = sconce_light
	if lamp_halos.size() >= 2:
		sconce_ip.toggle_halo = lamp_halos[1].get("mesh") as MeshInstance3D

	# 2056: taglio lunare dalla finestra Nord + riempimento blu-ardesia leggibile + funghi ciano su rampicante e dispensa
	_add_moon_spot(Vector3(0.95, 3.40, -4.65), Vector3(1.85, 0.0, -0.25), Color(0.68, 0.84, 0.99), 2.75, 13.8, 60.0, 1.22, true)
	_add_moon_light(Vector3(0.95, 2.65, -4.25), Color(0.50, 0.70, 0.96), 0.88, 7.6, 1.42, 0.0)
	_add_moon_light(Vector3(-1.95, 2.55, -2.65), Color(0.50, 0.70, 0.96), 0.62, 8.6, 1.48, 0.0)
	_add_moon_light(Vector3(-1.45, 2.35, 0.45), Color(0.50, 0.70, 0.96), 0.58, 8.6, 1.48, 0.0)
	_add_moon_light(Vector3(-4.65, 1.00, -3.75), Color(0.24, 0.82, 0.72), 0.52, 4.8, 1.55, 0.0)
	_add_moon_light(Vector3(2.45, 0.96, -1.05), Color(0.24, 0.84, 0.76), 0.72, 5.0, 1.52, 0.0)
	_add_moon_light(Vector3(3.65, 1.35, -2.25), Color(0.24, 0.80, 0.72), 0.66, 5.2, 1.52, 0.0)

	_add_room_dust(Vector3(0.2, 1.9, 0.2), Vector3(3.8, 1.25, 2.8), 34)
	_add_dry_leaves_2056([
		Vector3(0.65, 0.008, -3.55),
		Vector3(1.55, 0.008, -2.95),
		Vector3(-2.65, 0.008, -3.55),
		Vector3(4.35, 0.008, 0.25),
		Vector3(-4.25, 0.008, 2.65),
	])

	# =========================================================================
	# 6. ENVIRONMENTAL STORYTELLING 1956 <-> ROVINE 2056
	# =========================================================================
	_ensure_era_roots()
	# --- 1956: Cucina calda e vissuta (con tutti i dettagli interattivi) ---
	PostApocKit.add_firewood_and_poker(past_decor_root, Vector3(-2.45, 0.0, -4.35), 0.18, ageable_materials)
	var kcdl_ip := _create_prop(past_decor_root, Vector3(-0.98, 0.78, 0.96), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	kcdl_ip.sound_kind = "tin"
	kcdl_ip.set_surface_rect(-0.35, 0.55, 1.28, 0.62, 0.78)
	PostApocKit.add_candlestick(kcdl_ip.visual_root, Vector3.ZERO, ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(5.12, 0.0, 1.85), PI * 0.5, Vector2(1.48, 0.74), Color(0.30, 0.22, 0.18), ageable_materials)
	var kthrow_ip := _create_prop(past_decor_root, Vector3(-2.15, 0.44, 0.85), InteractiveProp.Behavior.SOFT_CAT, "past")
	kthrow_ip.sound_kind = "cushion"
	kthrow_ip.shard_color = Color(0.48, 0.26, 0.22)
	PostApocKit.add_folded_throw(kthrow_ip.visual_root, Vector3.ZERO, 0.25, Color(0.48, 0.26, 0.22), ageable_materials)
	var plant3_ip := _create_prop(past_decor_root, Vector3(3.65, 0.0, -4.45), InteractiveProp.Behavior.SWAY_TILT, "past")
	plant3_ip.sound_kind = "foliage"
	plant3_ip.bump_radius = 0.34
	BotanyKit.create_potted_plant(plant3_ip.visual_root, Vector3.ZERO, 0.96, false, ageable_materials, 31)

	# Quadretto natura morta cucina extra su parete Est
	_add_painting(Vector3(hw - 0.07, 2.38, 3.35), -PI * 0.5, Vector2(0.84, 0.66), 2, -0.14)

	# --- 2056: Natura & umidita dalla finestra Nord che alimenta i semi! ---
	PostApocKit.add_ash_wood_2056(future_ruin_root, Vector3(-2.45, 0.0, -4.35), 0.18)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.25, 0.0, -3.55), 1.04, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(4.95, 0.0, 3.55), 0.96, true)
	BotanyKit.create_potted_plant(future_ruin_root, Vector3(3.65, 0.0, -4.45), 0.94, true, [], 31)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(3.45, 0.0, -4.82), -0.14, Vector2(0.74, 0.56))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(-4.15, 0.0, 3.25), 0.62)
	# Edera, muschio e macchie di umidita/ruggine sull'acquaio umido nel 2056 (pianta da seme resta l'eroe brillante)
	var sink_ivy: Array[Vector3] = [
		Vector3(0.86, 0.70, -4.44),
		Vector3(0.74, 0.88, -4.24),
		Vector3(0.62, 0.76, -4.08),
		Vector3(0.56, 0.38, -4.00),
		Vector3(0.52, 0.08, -3.96),
	]
	BotanyKit.create_ivy_tendril(future_ruin_root, sink_ivy, 0.018, 0.007, 6, "future", 307)
	BotanyKit.create_moss_patch(future_ruin_root, Vector3(1.52, 0.845, -4.34), Vector3.ZERO, Vector2(0.54, 0.34), true)
	BotanyKit.create_moss_patch(future_ruin_root, Vector3(0.54, 0.845, -4.40), Vector3(0.0, 0.5, 0.0), Vector2(0.40, 0.28), true)
	BotanyKit.create_moss_patch(future_ruin_root, Vector3(1.12, 0.616, -4.46), Vector3(0.0, -0.3, 0.0), Vector2(0.38, 0.28), true)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(0.95, 0.50, -4.04), 0.0, Vector2(1.42, 0.72), 0.58)
	var rust_m := MeshKit.mat(Color(0.24, 0.14, 0.09), 0.94)
	MeshKit.box(future_ruin_root, Vector3(0.28, 0.008, 0.22), Vector3(1.22, 0.846, -4.58), rust_m, Vector3(0.0, 0.42, 0.0), false)
	MeshKit.box(future_ruin_root, Vector3(0.22, 0.008, 0.18), Vector3(0.68, 0.614, -4.48), rust_m, Vector3(0.0, -0.28, 0.0), false)
	# Usura 2056: sportello scardinato appoggiato di sbieco alla base della dispensa + vecchio alone di tazza sul legno dell'isola
	MeshKit.box(future_ruin_root, Vector3(0.05, 0.66, 0.64), Vector3(4.66, 0.34, -3.26), walnut, Vector3(0.18, 0.32, -0.24), false)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_texture = ProcTextures.cup_ring_stain()
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.roughness = 0.96
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var ring_decal := MeshKit.plane(future_ruin_root, Vector2(0.36, 0.36), Vector3(0.38, 0.785, 0.36), ring_mat, Vector3(0.0, 0.42, 0.0))
	ring_decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pozzanghera di pioggia esattamente centrata sul punto d'impatto dei semi (1.88, 0.0, -0.35)!
	_add_rain_puddle_2056(JAR_IMPACT_POS, 1.06, 0.88, Vector2(0.18, -0.98))
	_add_interactive_fern_2056(Vector3(2.85, 0.0, -4.35), 0.98)
	_add_interactive_fern_2056(Vector3(-1.35, 0.0, -4.55), 0.92)
	_add_interactive_fern_2056(Vector3(-5.15, 0.0, -2.55), 0.96)
	_add_interactive_fern_2056(Vector3(4.55, 0.0, 3.35), 0.88)
	_add_interactive_pages_2056(Vector3(-2.85, 0.0, 2.35), 5)
	_add_interactive_pages_2056(Vector3(2.85, 0.0, 2.45), 4)
	_add_hanging_vines_2056(Vector3(0.95, 4.75, -4.88), 2.3, 1.18)
	_add_hanging_vines_2056(Vector3(-3.85, 4.75, -4.88), 2.1, 1.04)
	_add_interactive_mushrooms_2056(Vector3(-4.85, 0.0, -3.75), 1.12)
	_add_interactive_mushrooms_2056(Vector3(4.35, 0.0, -3.85), 0.98)
	_add_interactive_mushrooms_2056(Vector3(2.08, 0.0, -0.84), 0.94)
	_add_interactive_mushrooms_2056(Vector3(3.72, 0.0, -1.96), 0.86)
	_add_drifting_leaves_2056(Vector3(0.95, 0.014, -3.72), Vector3(0.28, 0.0, 0.96), 3)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(-hw + 0.03, 1.45, -2.65), PI * 0.5, Vector2(1.40, 0.92), 0.64)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(hw - 0.03, 1.45, -0.25), -PI * 0.5, Vector2(1.36, 0.90), 0.58)
	# 2056: 4 ragnatele fini 3D (dispensa/muro, stufa, finestra), carta scollata, vetri scuri, foglie curve e polvere
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(4.82, 2.04, -3.76), Vector3(0.0, -PI * 0.25, 0.0), 0.66, 0))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(4.82, 2.02, -1.28), Vector3(0.0, -PI * 0.72, 0.0), 0.62, 1))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(-4.58, 3.35, -hd + 0.16), Vector3(0.0, 0.22, 0.0), 0.78, 2))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(-hw + 0.08, 3.55, -hd + 0.08), Vector3(0.0, PI * 0.25, 0.0), 0.80, 0))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(-0.08, 2.05, -hd + 0.04), 0.0, 0.14, 0.50, 1.0, Color(0.24, 0.32, 0.39))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(1.96, 1.98, -hd + 0.04), 0.0, 0.12, 0.42, -1.0, Color(0.22, 0.30, 0.36))
	PostApocKit.add_glass_shards_2056(future_ruin_root, Vector3(0.95, 0.0, -hd + 0.52), 7, 37)
	PostApocKit.add_curved_dry_leaves_2056(future_ruin_root, Vector3(0.95, 0.0, -hd + 1.18), 1.85, 1.65, 8, 41)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-2.65, 0.008, -hd + 0.18), 0.0, 3.6)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-hw + 0.18, 0.008, 1.25), PI * 0.5, 4.0)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(hw - 0.18, 0.008, -0.45), -PI * 0.5, 3.2)
	PostApocKit.add_rain_caustics_2056(future_ruin_root, Vector3(0.95, 0.016, -2.55), Vector2(2.55, 2.10), Vector3.ZERO, 0.11)

	# --- Oggetti leggeri spingibili & azioni Zampa da gatto ---
	ambient_interactables.add_pushable_prop("tin_can", Vector3(1.15, 0.0, 2.15), "both", Color(0.68, 0.24, 0.18))
	ambient_interactables.add_pushable_prop("cup", Vector3(-3.15, 0.0, 2.15), "both")
	ambient_interactables.add_pushable_prop("pot_shard", Vector3(3.65, 0.0, 2.75), "future")
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(-0.35, 0.0, 2.35), "past", Color(0.76, 0.56, 0.24))
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(-3.85, 0.0, -3.28), 1.45, "both")
	ambient_interactables.add_paw_spot("cozy_hearth", Vector3(-3.85, 0.0, -3.45), 1.65, "past")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(-2.15, 0.0, 0.85), 1.15, "past")

	era_props = EraProps.new()
	era_props.build_for_room("room3", ageable_materials)
	add_child(era_props)
	# Dettagli architettonici & cucina vissuta anni '50 (zero collisioni, 1956 <-> 2056 via ageable_materials)
	LivedInKit.add_cast_iron_radiator(self, Vector3(0.95, 0.0, -hd + 0.14), 0.0, 1.44, ageable_materials)
	LivedInKit.add_wall_switch(self, Vector3(hw - 0.03, 1.28, 0.45), -PI * 0.5, ageable_materials)
	LivedInKit.add_wall_pot_rack(self, Vector3(-3.85, 2.32, -hd + 0.06), 0.0, ageable_materials)
	LivedInKit.add_kitchen_wall_shelves(self, Vector3(-1.35, 2.02, -hd + 0.14), 0.0, ageable_materials)
	LivedInKit.add_kitchen_wall_clock(self, Vector3(-hw + 0.06, 2.68, -1.65), PI * 0.5, ageable_materials)
	LivedInKit.add_fruit_bowl(self, Vector3(-0.35, 0.85, 0.12), ageable_materials)
	LivedInKit.add_moka_pot(self, Vector3(-4.15, 0.96, -4.18), ageable_materials)

	_wire_default_room_props()
	add_reactive_fireflies_2056([
		Vector3(-2.65, 1.05, -2.55),
		Vector3(0.45, 0.98, -2.85),
		Vector3(2.55, 1.22, -1.65),
		Vector3(1.45, 0.88, 1.15),
		Vector3(-1.85, 1.10, 1.65),
	])

	# Signifier discreti sui soli oggetti attivi dell'enigma
	_register_puzzle_signifier("kitchen_seeds_jar", _seeds_jar_intact, Vector3(0.0, 0.40, 0.0), "past")
	_register_puzzle_signifier("kitchen_pantry_crank", _pantry_crank_pivot, Vector3(0.0, 0.38, 0.0), "future")

	_build_parkour_islands_r3()
	_build_kitchen_verticality_and_expansions()


func _build_parkour_islands_r3() -> void:
	var pine_tex := ProcTextures.wood_grain(Color(0.38, 0.26, 0.16), Color(0.22, 0.14, 0.09))
	var pine := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.88, 0.84, 0.78), 1.0, 0.0, pine_tex), Color(0.56, 0.65, 0.78), 0.12, Color(0.115, 0.130, 0.160))
	pine.normal_enabled = true
	pine.normal_texture = ProcTextures.wood_walnut_normal()
	pine.normal_scale = 0.36
	pine.roughness = 1.0
	pine.roughness_texture = ProcTextures.wood_walnut_roughness()
	pine.metallic_specular = 0.18
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.17, 0.19), 0.56, 0.62))
	var crate_tex := ProcTextures.wood_aged_grain(Color(0.42, 0.29, 0.19), Color(0.24, 0.16, 0.11))
	var crate_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.70), 1.0, 0.0, crate_tex), Color(0.56, 0.65, 0.78), 0.08, Color(0.110, 0.125, 0.155))
	crate_m.normal_enabled = true
	crate_m.normal_texture = ProcTextures.wood_aged_normal()
	crate_m.normal_scale = 0.44
	crate_m.roughness = 1.0
	crate_m.roughness_texture = ProcTextures.wood_aged_roughness()
	crate_m.metallic_specular = 0.15
	var glass_m := MeshKit.optical_glass_mat(Color(0.42, 0.66, 0.44), 0.0, 0.38, 0.72, 0.34, 1.2)
	var terracotta_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.48, 0.27, 0.20), 0.84))
	var tin_lid_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.41, 0.44), 0.46, 0.58))

	# 1a. Sgabello fisso a Sud dell'isola (top_y = 0.48)
	var p_static := Vector3(-0.35, 0.0, 2.05)
	_add_contact_shadow(Vector2(0.72, 0.72), p_static + Vector3(0.0, 0.006, 0.0), 0.40)
	var stool := Node3D.new()
	stool.position = p_static
	add_child(stool)
	MeshKit.cyl(stool, 0.28, 0.28, 0.06, Vector3(0.0, 0.45, 0.0), pine, Vector3.ZERO, 16)
	for lx in [-0.15, 0.15]:
		for lz in [-0.15, 0.15]:
			MeshKit.cyl(stool, 0.025, 0.032, 0.44, Vector3(float(lx), 0.22, float(lz)), pine, Vector3(float(lz) * 0.18, 0.0, -float(lx) * 0.18), 8)
	MeshKit.box(stool, Vector3(0.32, 0.03, 0.03), Vector3(0.0, 0.16, 0.0), iron)

	# 1b. Sgabello deviatore mobile (PushableProp a 3 snap-zone: A=Lavandino, B=Semi, C=Grata Stanza 4)
	_stool_pushable = PushableProp.new()
	_stool_pushable.name = "KitchenDivertingStool"
	_stool_pushable.prop_id = "r3_stool"
	_stool_pushable.snap_positions = [
		Vector3(0.95, 0.0, -3.55),  # A: sotto il lavandino (default)
		Vector3(1.52, 0.0, -2.05),  # B: argine tra lavandino e semi ("seeds")
		Vector3(3.45, 0.0, -3.45),  # C: deviazione lungo il battiscopa verso grata Stanza 4 ("grate")
	]
	_stool_pushable.footprint_w = 0.72
	_stool_pushable.footprint_d = 0.72
	_stool_pushable.top_y = 0.48
	_stool_pushable.solid_max_y = 0.40
	_stool_pushable.interact_radius = 1.65
	_stool_pushable.era_mode = "past"
	_stool_pushable.set_index_immediate(0)
	_stool_pushable.position_index_changed.connect(func(_pid: String, new_idx: int) -> void:
		GameState.set_kitchen_stool_pos_idx(new_idx)
	)
	add_child(_stool_pushable)
	register_pushable(_stool_pushable)
	_stool_past_mesh = Node3D.new()
	_stool_pushable.add_child(_stool_past_mesh)
	MeshKit.cyl(_stool_past_mesh, 0.29, 0.29, 0.06, Vector3(0.0, 0.45, 0.0), pine, Vector3.ZERO, 16)
	for lx in [-0.15, 0.15]:
		for lz in [-0.15, 0.15]:
			MeshKit.cyl(_stool_past_mesh, 0.025, 0.032, 0.44, Vector3(float(lx), 0.22, float(lz)), pine, Vector3(float(lz) * 0.18, 0.0, -float(lx) * 0.18), 8)
	MeshKit.box(_stool_past_mesh, Vector3(0.32, 0.03, 0.03), Vector3(0.0, 0.16, 0.0), iron)
	_stool_future_mesh = Node3D.new()
	_stool_future_mesh.rotation = Vector3(0.03, 0.18, -0.02)
	_stool_future_mesh.visible = false
	_stool_pushable.add_child(_stool_future_mesh)
	MeshKit.cyl(_stool_future_mesh, 0.29, 0.29, 0.06, Vector3(0.0, 0.45, 0.0), crate_m, Vector3.ZERO, 16)
	for lx in [-0.15, 0.15]:
		for lz in [-0.15, 0.15]:
			MeshKit.cyl(_stool_future_mesh, 0.025, 0.032, 0.44, Vector3(float(lx), 0.22, float(lz)), crate_m, Vector3(float(lz) * 0.18, 0.0, -float(lx) * 0.18), 8)
	MeshKit.box(_stool_future_mesh, Vector3(0.32, 0.03, 0.03), Vector3(0.0, 0.16, 0.0), iron)
	add_contact_shadow(_stool_pushable, Vector2(0.74, 0.74), 0.40, Vector3(0.0, 0.006, 0.0))

	# 2. Cassa dogata in legno scuro con staffe in ferro, fiasca e barattolo in terracotta/latta (-2.15, 0.0, -1.85), top_y = 0.44
	_add_contact_shadow(Vector2(1.06, 0.88), Vector3(-2.15, 0.006, -1.85), 0.44)
	var crate := Node3D.new()
	crate.position = Vector3(-2.15, 0.0, -1.85)
	crate.rotation.y = 0.12
	add_child(crate)
	MeshKit.box(crate, Vector3(0.88, 0.36, 0.68), Vector3(0.0, 0.18, 0.0), crate_m)
	for sy in [0.08, 0.19, 0.30]:
		for sz in [-0.35, 0.35]:
			MeshKit.box(crate, Vector3(0.92, 0.075, 0.024), Vector3(0.0, float(sy), float(sz)), pine)
		for sx in [-0.45, 0.45]:
			MeshKit.box(crate, Vector3(0.024, 0.075, 0.72), Vector3(float(sx), float(sy), 0.0), pine)
	for cz in [-0.24, 0.0, 0.24]:
		MeshKit.box(crate, Vector3(0.96, 0.044, 0.22), Vector3(0.0, 0.42, float(cz)), pine)
	for bx in [-0.45, 0.45]:
		for bz in [-0.35, 0.35]:
			MeshKit.box(crate, Vector3(0.042, 0.41, 0.042), Vector3(float(bx), 0.205, float(bz)), iron, Vector3.ZERO, false)
	var flask_ip := _create_prop(self, Vector3(-2.40, 0.44, -1.78), InteractiveProp.Behavior.FRAGILE, "both")
	flask_ip.prop_link_id = "r3_flask"
	flask_ip.fragile_kind = "glass"
	flask_ip.shard_color = Color(0.44, 0.62, 0.42)
	flask_ip.set_surface_rect(-2.15, -1.85, 0.48, 0.38, 0.44)
	MeshKit.cyl(flask_ip.visual_root, 0.038, 0.072, 0.22, Vector3(0.0, 0.11, 0.0), glass_m, Vector3.ZERO, 10, false)
	var veg_ip := _create_prop(self, Vector3(-1.90, 0.44, -1.92), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	veg_ip.prop_link_id = "r3_terracotta_jar"
	veg_ip.sound_kind = "tin"
	veg_ip.set_surface_rect(-2.15, -1.85, 0.48, 0.38, 0.44)
	# Barattolo in terracotta satinata con coperchio in latta (sostituisce il disco arancione piatto)
	MeshKit.cyl(veg_ip.visual_root, 0.068, 0.078, 0.16, Vector3(0.0, 0.08, 0.0), terracotta_m, Vector3.ZERO, 12, false)
	MeshKit.cyl(veg_ip.visual_root, 0.074, 0.074, 0.026, Vector3(0.0, 0.168, 0.0), tin_lid_m, Vector3.ZERO, 12, false)
	MeshKit.sphere(veg_ip.visual_root, 0.016, Vector3(0.0, 0.188, 0.0), tin_lid_m, Vector3.ONE, false)

	# 3. Carrello/panca bassa da cucina vicino alla parete Ovest (-4.25, 0.0, 2.15), top_y = 0.54
	_add_contact_shadow(Vector2(1.22, 0.80), Vector3(-4.25, 0.006, 2.15), 0.44)
	var cart := Node3D.new()
	cart.position = Vector3(-4.25, 0.0, 2.15)
	add_child(cart)
	MeshKit.box(cart, Vector3(1.08, 0.06, 0.66), Vector3(0.0, 0.51, 0.0), pine)
	MeshKit.box(cart, Vector3(1.00, 0.04, 0.58), Vector3(0.0, 0.20, 0.0), crate_m)
	for lx in [-0.46, 0.46]:
		for lz in [-0.25, 0.25]:
			MeshKit.box(cart, Vector3(0.055, 0.44, 0.055), Vector3(float(lx), 0.28, float(lz)), pine)
			MeshKit.cyl(cart, 0.05, 0.05, 0.035, Vector3(float(lx), 0.05, float(lz)), iron, Vector3(PI * 0.5, 0.0, 0.0), 10, false)


func _build_kitchen_vine_ramp_2056(root: Node3D) -> void:
	# Rampa vegetale reale dai semi caduti (1.88, 0, -0.35) fino in cima alla dispensa (BotanyKit organico, zero sfere/dischi!)
	var bark_base: StandardMaterial3D = BotanyKit.get_bark_material(false).duplicate() as StandardMaterial3D
	bark_base.albedo_color = Color(0.102, 0.141, 0.114) # #1a241d corteccia umida scura
	bark_base.roughness = 0.94
	bark_base.metallic_specular = 0.08
	var bark: StandardMaterial3D = bark_base
	var bark_moss_base: StandardMaterial3D = BotanyKit.get_bark_material(true).duplicate() as StandardMaterial3D
	bark_moss_base.albedo_color = Color(0.095, 0.155, 0.118)
	bark_moss_base.roughness = 0.94
	bark_moss_base.metallic_specular = 0.08
	var bark_moss: StandardMaterial3D = bark_moss_base
	_vine_step_mat = BotanyKit._get_bracket_gill_mat()

	# 1. Cespuglio basale ricco nella pozzanghera: muschio vellutato, radici radiali affusolate, felci arcuate e funghi veri
	BotanyKit.create_moss_patch(root, Vector3(1.88, 0.016, -0.36), Vector3.ZERO, Vector2(1.18, 1.02), true)
	BotanyKit.create_moss_patch(root, Vector3(2.26, 0.014, -0.62), Vector3(0.0, 0.6, 0.0), Vector2(0.74, 0.66), true)
	BotanyKit.create_fern_cluster(root, Vector3(1.56, 0.0, -0.58), 0.92, 41)
	BotanyKit.create_fern_cluster(root, Vector3(2.14, 0.0, 0.02), 0.84, 43)
	BotanyKit.create_mushroom_cluster(root, Vector3(1.68, 0.0, -0.22), 0.72, false)

	var r_a: Array[Vector3] = [Vector3(1.88, 0.08, -0.35), Vector3(1.48, 0.036, -0.20), Vector3(1.14, 0.018, -0.02), Vector3(0.90, 0.010, 0.12)]
	var r_b: Array[Vector3] = [Vector3(1.88, 0.08, -0.35), Vector3(2.14, 0.034, 0.08), Vector3(2.38, 0.018, 0.48), Vector3(2.58, 0.010, 0.74)]
	var r_c: Array[Vector3] = [Vector3(1.84, 0.07, -0.40), Vector3(1.56, 0.030, -0.80), Vector3(1.38, 0.014, -1.18)]
	var r_d: Array[Vector3] = [Vector3(1.94, 0.07, -0.32), Vector3(2.44, 0.030, -0.36), Vector3(2.92, 0.014, -0.48)]
	BotanyKit.add_tapered_branch(root, r_a, 0.088, 0.014, bark, 8, 1.35)
	BotanyKit.add_tapered_branch(root, r_b, 0.078, 0.013, bark_moss, 8, 1.30)
	BotanyKit.add_tapered_branch(root, r_c, 0.068, 0.012, bark, 7, 1.25)
	BotanyKit.add_tapered_branch(root, r_d, 0.064, 0.012, bark_moss, 7, 1.25)

	# 2. Tre tronchi/radici realmente intrecciati ad arco-S ed elica organica con forte rastremazione (base possente -> cime sottili)
	# Preservano i 3 gradoni polipori (2.48,0.53,-0.82), (3.28,1.05,-1.32), (4.10,1.53,-1.82) ma eliminano l'effetto trave dritta
	var trunk_1: Array[Vector3] = []
	var trunk_2: Array[Vector3] = []
	var trunk_3: Array[Vector3] = []
	var p_start := Vector3(1.88, 0.0, -0.35)
	var p_end := Vector3(5.24, 2.04, -2.62)
	var spine_dir := (p_end - p_start)
	var horiz_perp := Vector3(spine_dir.z, 0.0, -spine_dir.x).normalized()
	var seg_count: int = 16
	for ki in range(seg_count + 1):
		var u: float = float(ki) / float(seg_count)
		# Spina dorsale curva ad arco-S organico (s'incurva in avanti in basso, si inarca dolcemente sotto i polipori)
		var base_p: Vector3 = p_start.lerp(p_end, u)
		var s_lat: float = sin(u * PI * 1.85) * 0.34 - sin(u * PI) * 0.16
		var arch_y: float = -sin(u * PI) * 0.14 + sin(u * PI * 2.0) * 0.09
		var center_p: Vector3 = base_p + horiz_perp * s_lat + Vector3(0.0, arch_y, 0.0)
		var env: float = sin(u * PI)
		var braid_r1: float = lerpf(0.16, 0.06, u) * (0.45 + 0.55 * env)
		var braid_r2: float = lerpf(0.22, 0.08, u) * (0.50 + 0.50 * env)
		var ang1: float = u * TAU * 1.65
		var ang2: float = u * TAU * 1.65 + 2.15
		var ang3: float = -u * TAU * 1.35 + 4.20
		var pt1: Vector3 = center_p + horiz_perp * (cos(ang1) * braid_r1) + Vector3(0.0, sin(ang1) * braid_r1 * 0.65, 0.0)
		var pt2: Vector3 = center_p + horiz_perp * (cos(ang2) * braid_r2) + Vector3(0.0, sin(ang2) * braid_r2 * 0.62, 0.0)
		var pt3: Vector3 = center_p + horiz_perp * (cos(ang3) * (braid_r2 * 0.92)) + Vector3(0.0, sin(ang3) * braid_r1 * 0.72, 0.0)
		if ki == 0:
			pt1 = Vector3(1.86, 0.0, -0.34)
			pt2 = Vector3(1.64, 0.0, -0.52)
			pt3 = Vector3(2.10, 0.0, -0.20)
		elif ki == seg_count:
			pt1 = Vector3(5.26, 2.04, -2.65)
			pt2 = Vector3(5.02, 2.04, -2.44)
			pt3 = Vector3(5.16, 2.04, -2.82)
		else:
			pt1.y = maxf(0.04, pt1.y)
			pt2.y = maxf(0.04, pt2.y)
			pt3.y = maxf(0.04, pt3.y)
		trunk_1.append(pt1)
		trunk_2.append(pt2)
		trunk_3.append(pt3)
	BotanyKit.add_tapered_branch(root, trunk_1, 0.215, 0.042, bark, 10, 1.85)
	BotanyKit.add_tapered_branch(root, trunk_2, 0.165, 0.032, bark_moss, 9, 1.75)
	BotanyKit.add_tapered_branch(root, trunk_3, 0.128, 0.024, bark, 8, 1.65)

	# Rami secondari fogliosi che abbracciano l'arco centrale, il fianco e il cornicione della dispensa
	var pantry_wrap_1: Array[Vector3] = [
		Vector3(4.56, 1.82, -2.18),
		Vector3(4.74, 2.18, -2.86),
		Vector3(4.94, 2.38, -3.52),
	]
	var pantry_wrap_2: Array[Vector3] = [
		Vector3(4.94, 2.02, -2.40),
		Vector3(4.76, 1.96, -1.74),
		Vector3(4.84, 1.52, -1.42),
	]
	var mid_branch: Array[Vector3] = [
		Vector3(2.86, 0.72, -1.24),
		Vector3(2.68, 1.04, -1.68),
		Vector3(2.58, 1.32, -2.02),
	]
	var mid_arch_wrap: Array[Vector3] = [
		Vector3(2.74, 0.68, -1.12),
		Vector3(3.30, 1.04, -1.36),
		Vector3(3.92, 1.40, -1.72),
	]
	BotanyKit.add_tapered_branch(root, pantry_wrap_1, 0.056, 0.014, bark_moss, 7, 1.0)
	BotanyKit.add_tapered_branch(root, pantry_wrap_2, 0.048, 0.012, bark, 6, 1.0)
	BotanyKit.add_tapered_branch(root, mid_branch, 0.052, 0.014, bark_moss, 6, 1.0)
	BotanyKit.add_tapered_branch(root, mid_arch_wrap, 0.072, 0.028, bark_moss, 7, 1.0)

	# 3. Tre gradoni polipori a mensola larghi e stratificati (allineati ESATTAMENTE ai collider dinamici!)
	# (2.48, 0.56, -0.82), (3.28, 1.08, -1.32), (4.10, 1.56, -1.82)
	var step_defs: Array[Dictionary] = [
		{"pos": Vector3(2.48, 0.53, -0.82), "yaw": -0.64, "w": 0.90, "d": 0.78},
		{"pos": Vector3(3.28, 1.05, -1.32), "yaw": -0.52, "w": 0.92, "d": 0.78},
		{"pos": Vector3(4.10, 1.53, -1.82), "yaw": -0.42, "w": 0.96, "d": 0.80},
	]
	for si in range(step_defs.size()):
		var sd := step_defs[si]
		var sp := sd["pos"] as Vector3
		var syaw := float(sd["yaw"])
		var brace_a: Array[Vector3] = [sp + Vector3(-0.30, -0.18, 0.14), sp + Vector3(-0.04, -0.06, 0.02), sp + Vector3(0.24, -0.07, -0.08)]
		var brace_b: Array[Vector3] = [sp + Vector3(-0.24, -0.15, -0.16), sp + Vector3(0.02, -0.05, -0.04), sp + Vector3(0.24, -0.07, 0.08)]
		BotanyKit.add_tapered_branch(root, brace_a, 0.058, 0.020, bark, 6, 1.0, false)
		BotanyKit.add_tapered_branch(root, brace_b, 0.050, 0.018, bark_moss, 6, 1.0, false)
		BotanyKit.create_bracket_fungus_platform(root, sp, syaw, float(sd["w"]), float(sd["d"]), 0.11)
		BotanyKit.populate_foliage_cluster(root, sp + Vector3(-0.28, -0.02, 0.24), Vector3(-0.5, 0.6, 0.5), 7, "future", 0.88, si * 19 + 5)

	# 4. Chiome fitte lungo l'arco centrale e la rampa + edera ricadente sotto l'arco e sulla dispensa
	var ramp_canopies: Array[Dictionary] = [
		{"pos": Vector3(2.14, 0.36, -0.62), "dir": Vector3(-0.4, 0.7, 0.4), "c": 8, "s": 0.90},
		{"pos": Vector3(2.58, 1.32, -2.02), "dir": Vector3(-0.5, 0.8, -0.3), "c": 9, "s": 0.96},
		{"pos": Vector3(2.86, 0.88, -1.12), "dir": Vector3(-0.4, 0.6, 0.5), "c": 9, "s": 0.94},
		{"pos": Vector3(3.48, 1.24, -1.46), "dir": Vector3(-0.5, 0.5, 0.4), "c": 9, "s": 0.98},
		{"pos": Vector3(3.68, 1.32, -1.62), "dir": Vector3(-0.4, 0.6, 0.5), "c": 8, "s": 0.92},
		{"pos": Vector3(4.18, 1.66, -1.86), "dir": Vector3(-0.5, 0.5, 0.4), "c": 8, "s": 0.92},
		{"pos": Vector3(4.56, 1.84, -2.14), "dir": Vector3(-0.6, 0.6, 0.4), "c": 9, "s": 0.96},
		{"pos": Vector3(4.94, 2.38, -3.52), "dir": Vector3(-0.7, 0.5, 0.1), "c": 10, "s": 1.02},
		{"pos": Vector3(5.06, 2.08, -2.56), "dir": Vector3(-0.6, 0.7, 0.3), "c": 9, "s": 0.94},
	]
	for ri in range(ramp_canopies.size()):
		var rc := ramp_canopies[ri]
		BotanyKit.populate_foliage_cluster(root, rc["pos"] as Vector3, rc["dir"] as Vector3, int(rc["c"]), "future", float(rc["s"]), ri * 23 + 11)

	var arch_hang_1: Array[Vector3] = [Vector3(3.04, 0.94, -1.32), Vector3(3.02, 0.64, -1.26), Vector3(2.98, 0.36, -1.22)]
	var arch_hang_2: Array[Vector3] = [Vector3(3.84, 1.44, -1.72), Vector3(3.80, 1.08, -1.66), Vector3(3.78, 0.76, -1.60)]
	var pantry_hang_1: Array[Vector3] = [Vector3(4.78, 1.98, -2.96), Vector3(4.68, 1.48, -2.92), Vector3(4.64, 1.02, -2.86)]
	var pantry_hang_2: Array[Vector3] = [Vector3(4.84, 1.54, -1.44), Vector3(4.76, 1.12, -1.38), Vector3(4.72, 0.70, -1.34)]
	BotanyKit.create_ivy_tendril(root, arch_hang_1, 0.015, 0.005, 5, "future", 398)
	BotanyKit.create_ivy_tendril(root, arch_hang_2, 0.016, 0.006, 5, "future", 399)
	BotanyKit.create_ivy_tendril(root, pantry_hang_1, 0.016, 0.006, 6, "future", 401)
	BotanyKit.create_ivy_tendril(root, pantry_hang_2, 0.015, 0.006, 5, "future", 402)
	BotanyKit.create_bracket_fungus_platform(root, Vector3(2.88, 0.80, -1.10), -0.58, 0.34, 0.28, 0.06)
	BotanyKit.create_bracket_fungus_platform(root, Vector3(4.56, 1.82, -2.14), -0.45, 0.36, 0.28, 0.06)
	BotanyKit.create_fallen_leaves(root, Vector3(1.88, 0.0, -0.35), 9, 0.92, "dry", 419)

	# 5 minuscole lucciole/spore luminose che fluttuano attorno alla rampa vegetale (zero allocazioni a frame)
	_ramp_fireflies.clear()
	var ff_mat := StandardMaterial3D.new()
	ff_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	ff_mat.albedo_color = Color(0.70, 0.94, 0.78, 0.82)
	ff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var ff_quad := QuadMesh.new()
	ff_quad.size = Vector2(0.055, 0.055)
	var ff_anchors: Array[Vector3] = [
		Vector3(2.22, 0.58, -0.68),
		Vector3(2.88, 1.02, -1.16),
		Vector3(3.52, 1.38, -1.52),
		Vector3(4.24, 1.84, -1.96),
		Vector3(4.82, 2.26, -2.42),
	]
	for fi in range(ff_anchors.size()):
		var fmi := MeshInstance3D.new()
		fmi.mesh = ff_quad
		fmi.material_override = ff_mat
		fmi.position = ff_anchors[fi]
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fmi)
		_ramp_fireflies.append({
			"mesh": fmi,
			"base": ff_anchors[fi],
			"phase": float(fi) * 1.45,
			"speed": 0.85 + float(fi % 3) * 0.24,
		})


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -0.35, "z": 0.55, "w": 2.66, "d": 1.34, "top_y": 0.78},
		{"x": -2.15, "z": 0.85, "w": 0.86, "d": 0.82, "top_y": 0.44},
		{"x": -3.85, "z": -4.42, "w": 1.94, "d": 1.14, "top_y": 0.96},
		{"x": 0.95, "z": -4.52, "w": 2.24, "d": 0.96, "top_y": 0.84},
		{"x": -5.52, "z": 0.55, "w": 1.06, "d": 1.76, "top_y": 0.76},
		{"x": 4.18, "z": -1.65, "w": 0.78, "d": 0.76, "top_y": 0.44},
		{"x": 5.38, "z": -2.55, "w": 1.28, "d": 2.54, "top_y": 2.02},
		# Autostrada alta della Cucina: davanzale Nord, mensole alte, cappa stufa, ripiano alto lavandino, mensola passavivande Ovest
		{"x": 0.95, "z": -4.88, "w": 1.98, "d": 0.62, "top_y": 1.66},
		{"x": -1.35, "z": -4.82, "w": 1.68, "d": 0.58, "top_y": 2.02},
		{"x": -3.85, "z": -4.65, "w": 1.76, "d": 0.72, "top_y": 2.12},
		{"x": 2.65, "z": -4.86, "w": 1.06, "d": 0.56, "top_y": 2.28},
		{"x": -5.68, "z": -0.85, "w": 0.92, "d": 1.04, "top_y": 1.88},
		# Isole di parkour (traiettoria semi e rampa vegetale 100% libere)
		{"x": -0.35, "z": 2.05, "w": 0.66, "d": 0.66, "top_y": 0.48},
		{"x": -2.15, "z": -1.85, "w": 0.96, "d": 0.78, "top_y": 0.44},
		{"x": -4.25, "z": 2.15, "w": 1.12, "d": 0.70, "top_y": 0.54},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _stool_pushable != null:
		list.append(_stool_pushable.get_platform_dict())
	if cat_id == "nyx" and bool(state.get("kitchen_seeds_dropped", false)):
		var route: String = GameState.get_kitchen_water_route(state)
		if route == "seeds":
			list.append_array([
				{"x": 2.48, "z": -0.82, "w": 1.18, "d": 1.08, "top_y": 0.56},
				{"x": 3.28, "z": -1.32, "w": 1.18, "d": 1.08, "top_y": 1.08},
				{"x": 4.10, "z": -1.82, "w": 1.22, "d": 1.10, "top_y": 1.56},
			])
		else:
			# Arbusto corto e secco: ferma Nyx a meta' altezza rispetto alla credenza
			list.append({"x": 2.35, "z": -0.68, "w": 0.96, "d": 0.88, "top_y": 0.72})
	list.append_array(get_open_drawer_platforms())
	return list


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if bool(state.get("kitchen_grate_opened", false)):
		if Vector2(pos.x - 5.75, pos.z - 0.55).length() < 1.35:
			return true
	return super.is_cat_at_open_exit(pos, state)


func is_cat_near_faucet_stream(cat_pos: Vector3, is_future: bool) -> bool:
	if is_future or not bool(get_meta(&"faucet_running", false)):
		return false
	return Vector2(cat_pos.x - 0.95, cat_pos.z + 4.66).length() < 0.78 and cat_pos.y >= 0.62


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	var solids: Array[Dictionary] = [
		{"x": -0.35, "z": 0.55, "w": 2.52, "d": 1.20, "max_y": 0.68},
		{"x": -2.15, "z": 0.85, "w": 0.74, "d": 0.70, "max_y": 0.34},
		{"x": -3.85, "z": -4.42, "w": 1.86, "d": 1.06, "max_y": 0.86},
		{"x": 0.95, "z": -4.52, "w": 2.16, "d": 0.88, "max_y": 0.74},
		{"x": -5.52, "z": 0.55, "w": 0.96, "d": 1.66, "max_y": 0.66},
		{"x": 4.18, "z": -1.65, "w": 0.66, "d": 0.64, "max_y": 0.34},
		{"x": 5.38, "z": -2.55, "w": 1.18, "d": 2.46, "max_y": 1.88},
		{"x": -0.35, "z": 2.05, "w": 0.56, "d": 0.56, "max_y": 0.40},
		{"x": -2.15, "z": -1.85, "w": 0.86, "d": 0.68, "max_y": 0.36},
		{"x": -4.25, "z": 2.15, "w": 1.02, "d": 0.60, "max_y": 0.46},
	]
	if _stool_pushable != null:
		solids.append(_stool_pushable.get_solid_dict())
	return solids


func get_comfort_spots() -> Array[Dictionary]:
	return [
		{"id": "r3_stove_rug", "pos": Vector3(-3.85, 0.0, -3.28), "radius": 1.05, "era": "both", "label": "Riposa"},
		{"id": "r3_cushion_seat", "pos": Vector3(-2.15, 0.44, 0.85), "radius": 0.85, "era": "both", "label": "Riposa"},
	]


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	var shared := detect_shared_surface(pos, cat_id, state)
	if not shared.is_empty():
		return shared
	if cat_id == "nyx" and pos.y > 0.35 and pos.x > 1.95 and pos.x < 4.75 and pos.z > -2.45 and pos.z < 0.10:
		return "damp_moss"
	if pos.y > 0.60 and absf(pos.x - 0.95) < 1.18 and absf(pos.z + 4.52) < 0.54:
		return "stone_tile"
	if pos.y > 0.68 and absf(pos.x + 0.91) < 0.48 and absf(pos.z - 0.55) < 0.60:
		return "carpet"
	if pos.y > 0.25 and Vector2(pos.x + 2.15, pos.z - 0.85).length() < 0.48:
		return "carpet"
	if pos.y > 0.08:
		return "wood_furniture"
	if absf(pos.x + 3.85) < 1.02 and absf(pos.z + 3.28) < 0.46:
		return "carpet"
	if cat_id == "nyx" and Vector2(pos.x - JAR_IMPACT_POS.x, pos.z - JAR_IMPACT_POS.z).length() < 1.10:
		return "damp_moss"
	return "tile"


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	var f_state_open: bool = bool(state.get("kitchen_faucet_open", false))
	if _faucet_ip != null:
		_faucet_ip.faucet_open = f_state_open
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	var moon_f := smoothstep(0.10, 0.90, timeline_blend)
	set_meta(&"faucet_running", f_state_open)
	var f_running: bool = is_past and f_state_open
	var f_stream_n: MeshInstance3D = get_meta(&"faucet_stream_node", null) as MeshInstance3D
	var f_rip_n: MeshInstance3D = get_meta(&"faucet_ripple_node", null) as MeshInstance3D
	if f_stream_n != null:
		f_stream_n.visible = f_running
		if f_running:
			var jw: float = 0.92 + 0.16 * sin(elapsed * 26.0)
			f_stream_n.scale = Vector3(jw, 1.0, jw)
	if f_rip_n != null:
		f_rip_n.visible = f_running
		if f_running:
			var rs: float = 0.65 + fmod(elapsed * 1.8, 1.0) * 1.25
			f_rip_n.scale = Vector3(rs, 1.0, rs)

	# Aggiorna piastrelle a scacchiera e carta da parati tra 1956 e 2056
	var tile_tex := ProcTextures.kitchen_tile(not is_past)
	MeshKit.set_surface_albedo_tex(_floor_mat, tile_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("floor_mat"), tile_tex)
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	if _sconce_shade_mat != null:
		_sconce_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.78, 0.0, 0.82)
	if _vine_step_mat != null:
		_vine_step_mat.emission_energy_multiplier = moon_f * 0.30
	var sb_mat: StandardMaterial3D = get_meta(&"sink_brass_mat", null) as StandardMaterial3D
	if sb_mat != null:
		sb_mat.metallic = lerpf(0.88, 0.55, timeline_blend)
		sb_mat.roughness = lerpf(0.28, 0.58, timeline_blend)

	# Stufa: viva e scoppiettante nel 1956, spenta ISTANTANEAMENTE al frame 0 nel 2056 (zero ritardo di 1s)
	_stove_fire_group_1956.visible = is_past and warm_f > 0.02
	_stove_ash_group_2056.visible = not is_past
	if _stove_floor_glow_mat != null:
		_stove_floor_glow_mat.albedo_color = Color(0.94, 0.44 + 0.05 * sin(elapsed * 5.2), 0.14, clampf(warm_f * (0.20 + 0.04 * sin(elapsed * 6.4)), 0.0, 0.24) if is_past else 0.0)
	if _sink_drip_particles != null:
		var drip_on: bool = not is_past
		_sink_drip_particles.emitting = drip_on
		_sink_drip_particles.visible = drip_on
	_stove_fire_mat.albedo_color = Color(0.74, 0.30, 0.10) if is_past else Color(0.09, 0.09, 0.11)
	_stove_fire_mat.emission_energy_multiplier = clampf(warm_f * (0.88 + sin(elapsed * 5.8) * 0.09), 0.0, 0.96) if is_past else 0.0
	_stove_flame_mat.albedo_color = Color(0.96, 0.54 + 0.06 * sin(elapsed * 8.4), 0.16, warm_f * 0.86 if is_past else 0.0)
	for fi in range(_stove_flame_nodes.size()):
		var fn := _stove_flame_nodes[fi]
		var fsx := clampf(0.95 + 0.10 * cos(elapsed * 7.2 + float(fi)), 0.85, 1.15)
		var fsy := clampf(0.98 + 0.12 * sin(elapsed * 8.4 + float(fi) * 1.4), 0.85, 1.15)
		fn.scale = Vector3(fsx, fsy, fsx)
	var cat_pos_r3: Vector3 = feedback.get("active_cat_pos", Vector3.ZERO) as Vector3
	var cat_speed_r3: float = float(feedback.get("active_cat_speed", 0.0))
	var move_dir_r3 := Vector2(cat_pos_r3.x - _prev_cat_pos_r3.x, cat_pos_r3.z - _prev_cat_pos_r3.z) if _prev_cat_valid_r3 else Vector2.ZERO
	if move_dir_r3.length_squared() > 0.00001:
		move_dir_r3 = move_dir_r3.normalized()
	_prev_cat_pos_r3 = cat_pos_r3
	_prev_cat_valid_r3 = true
	var steam_active: bool = is_past and warm_f > 0.05
	if steam_active and cat_speed_r3 > 0.35 and cat_pos_r3.y >= 0.45:
		var stove_xz := Vector2(-3.68 - cat_pos_r3.x, -4.33 - cat_pos_r3.z)
		if stove_xz.length() < 1.35:
			var wake_dir3 := move_dir_r3 if move_dir_r3.length_squared() > 0.1 else (stove_xz.normalized() if stove_xz.length_squared() > 0.001 else Vector2(1.0, 0.0))
			var st3 := clampf(cat_speed_r3 / 4.0, 0.35, 1.0)
			_stove_steam_wake = Vector2(wake_dir3.x * 0.85 * st3, wake_dir3.y * 0.85 * st3)
	_stove_steam_wake = _stove_steam_wake.lerp(Vector2.ZERO, clampf(2.8 * dt, 0.0, 1.0))
	var steam_just_off: bool = (not steam_active) and _prev_steam_active
	_prev_steam_active = steam_active
	if _kettle_steam_particles != null:
		if steam_just_off:
			_kettle_steam_particles.restart()
		_kettle_steam_particles.emitting = steam_active
		_kettle_steam_particles.visible = steam_active
		if steam_active:
			_kettle_steam_particles.direction = Vector3(_stove_steam_wake.x, 1.0, _stove_steam_wake.y).normalized()
			_kettle_steam_particles.spread = 16.0 + _stove_steam_wake.length() * 24.0
			_kettle_steam_particles.gravity = Vector3(_stove_steam_wake.x * 0.16, 0.015, _stove_steam_wake.y * 0.16)
	if _pot_steam_particles != null:
		if steam_just_off:
			_pot_steam_particles.restart()
		_pot_steam_particles.emitting = steam_active
		_pot_steam_particles.visible = steam_active
		if steam_active:
			_pot_steam_particles.direction = Vector3(_stove_steam_wake.x, 1.0, _stove_steam_wake.y).normalized()
			_pot_steam_particles.spread = 18.0 + _stove_steam_wake.length() * 24.0
			_pot_steam_particles.gravity = Vector3(_stove_steam_wake.x * 0.16, 0.012, _stove_steam_wake.y * 0.16)

	var seeds_dropped := bool(state.get("kitchen_seeds_dropped", false))
	var crank_pulled := bool(state.get("kitchen_crank_pulled", false))
	if not is_past and seeds_dropped:
		for ffi in range(_ramp_fireflies.size()):
			var fd: Dictionary = _ramp_fireflies[ffi]
			var fmi: MeshInstance3D = fd["mesh"] as MeshInstance3D
			var fb: Vector3 = fd["base"] as Vector3
			var fp: float = float(fd["phase"])
			var fsp: float = float(fd["speed"])
			fmi.position = fb + Vector3(sin(elapsed * fsp + fp) * 0.22, sin(elapsed * fsp * 1.3 + fp) * 0.14, cos(elapsed * fsp * 0.85 + fp) * 0.20)
			var fsc := 0.72 + 0.34 * (0.5 + 0.5 * sin(elapsed * 2.4 + fp))
			fmi.scale = Vector3(fsc, fsc, fsc)

	if not _state_initialized:
		_state_initialized = true
		_prev_seeds_dropped = seeds_dropped
		_prev_crank_pulled = crank_pulled
		_seeds_jar_intact.position = JAR_START_POS
		_seeds_jar_intact.rotation = Vector3.ZERO
		_seeds_jar_intact.visible = not seeds_dropped
		_seeds_jar_broken.visible = seeds_dropped
		_pantry_crank_pivot.rotation.z = -2.25 if crank_pulled else 0.0
		_pantry_weight_node.position.y = WEIGHT_DOWN_Y if crank_pulled else WEIGHT_UP_Y
		_door_bolt_rod.position.z = -0.25 if crank_pulled else 0.36
	else:
		if seeds_dropped and not _prev_seeds_dropped:
			_start_jar_fall_anim()
		elif not seeds_dropped and _prev_seeds_dropped:
			if _jar_tween != null and _jar_tween.is_valid():
				_jar_tween.kill()
			_jar_falling = false
			_seeds_jar_intact.position = JAR_START_POS
			_seeds_jar_intact.rotation = Vector3.ZERO
			_seeds_jar_intact.visible = true
			_seeds_jar_broken.visible = false
		_prev_seeds_dropped = seeds_dropped

		if crank_pulled and not _prev_crank_pulled:
			_start_crank_anim()
		elif not crank_pulled and _prev_crank_pulled:
			if _crank_tween != null and _crank_tween.is_valid():
				_crank_tween.kill()
			_crank_animating = false
			_pantry_crank_pivot.rotation.z = 0.0
			_pantry_weight_node.position.y = WEIGHT_UP_Y
			_door_bolt_rod.position.z = 0.36
		_prev_crank_pulled = crank_pulled

	if not _jar_falling:
		_seeds_jar_intact.visible = not seeds_dropped
		_seeds_jar_broken.visible = seeds_dropped
	var water_route: String = GameState.get_kitchen_water_route(state)
	var show_vine_ramp: bool = (not is_past) and seeds_dropped and (water_route == "seeds")
	var show_dry_shrub: bool = (not is_past) and seeds_dropped and (water_route != "seeds")
	if not seeds_dropped or water_route != "seeds":
		_vine_grow_played = false
	elif show_vine_ramp and not _vine_grow_played and not bool(feedback.get("capture_native", false)):
		_vine_grow_played = true
		AudioEngine.play_vine_grow()
	_vine_ramp_2056.visible = show_vine_ramp
	if _dry_shrub_2056 != null:
		_dry_shrub_2056.visible = show_dry_shrub

	# Aggiorna lunghezza della catena verticale tra carrucola (y=2.95) e contrappeso
	var chain_len := maxf(0.18, 2.95 - _pantry_weight_node.position.y)
	_pantry_chain_mesh.scale.y = chain_len
	_pantry_chain_mesh.position.y = _pantry_weight_node.position.y + chain_len * 0.5

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"kitchen_seeds_jar": not seeds_dropped,
		"kitchen_pantry_crank": seeds_dropped and (water_route == "seeds") and (not crank_pulled),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)

	# --- ESPANSIONE STANZA 3: Sgabello deviatore, acqua, grata, incudine/astuccio, dispensa/sottolavello, passavivande ---
	if _stool_pushable != null:
		var target_stool_idx: int = clampi(int(state.get("kitchen_stool_pos_idx", 0)), 0, 2)
		if _stool_pushable.target_index != target_stool_idx:
			_stool_pushable.target_index = target_stool_idx
			_stool_pushable.current_index = target_stool_idx
		_stool_pushable.step_visual(dt)
		if _stool_past_mesh != null:
			_stool_past_mesh.visible = is_past
		if _stool_future_mesh != null:
			_stool_future_mesh.visible = not is_past

	if _water_stream_main != null:
		_water_stream_main.visible = f_running
	if _water_stream_seeds != null:
		_water_stream_seeds.visible = f_running and (water_route == "seeds")
	if _water_stream_grate != null:
		_water_stream_grate.visible = f_running and (water_route == "grate")
	if _water_damp_seeds_2056 != null:
		_water_damp_seeds_2056.visible = (not is_past) and (water_route == "seeds")
	if _water_damp_grate_2056 != null:
		_water_damp_grate_2056.visible = (not is_past) and (water_route == "grate")

	var grate_open: bool = bool(state.get("kitchen_grate_opened", false))
	if grate_open and not _prev_grate_opened:
		_prev_grate_opened = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not grate_open:
		_prev_grate_opened = false
	if _service_grate_closed != null:
		_service_grate_closed.visible = not grate_open
	if _service_grate_open != null:
		_service_grate_open.visible = grate_open
	if _service_grate_scratch != null:
		_service_grate_scratch.is_scratched = grate_open

	var anvil_placed: bool = bool(state.get("kitchen_anvil_placed", false))
	if anvil_placed and not _prev_anvil_placed:
		_prev_anvil_placed = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not anvil_placed:
		_prev_anvil_placed = false
	if _anvil_pot_stove != null:
		_anvil_pot_stove.visible = not anvil_placed
	if _anvil_pot_floor != null:
		_anvil_pot_floor.visible = anvil_placed

	var tin_cracked: bool = bool(state.get("kitchen_tin_case_cracked", false))
	if tin_cracked and not _prev_tin_cracked:
		_prev_tin_cracked = true
		if not capture_native:
			AudioEngine.play_metal_clank()
			_spawn_impact_burst(Vector3(4.15, 0.16, -1.75), Color(0.86, 0.72, 0.28), Color(0.55, 0.42, 0.24, 0.85), 18, 2.2)
	elif not tin_cracked:
		_prev_tin_cracked = false
	if _tin_case_intact != null:
		_tin_case_intact.visible = (not is_past) and (not tin_cracked)
	if _tin_case_cracked != null:
		_tin_case_cracked.visible = (not is_past) and tin_cracked
	if _golden_needle_node != null:
		_golden_needle_node.visible = (not is_past) and tin_cracked and (not bool(state.get("kitchen_golden_needle_taken", false))) and (not GameState.has_secret("golden_needle"))
		if _golden_needle_node.visible:
			_golden_needle_node.rotation.y = elapsed * 1.6

	var pm_scratched: bool = bool(state.get("pantry_mesh_scratched", false))
	if _pantry_mesh_intact != null:
		_pantry_mesh_intact.visible = not pm_scratched
	if _pantry_mesh_torn != null:
		_pantry_mesh_torn.visible = pm_scratched
	if _pantry_cork_node != null:
		_pantry_cork_node.visible = pm_scratched and (not bool(state.get("pantry_secret_taken", false)))
		if _pantry_cork_node.visible:
			_pantry_cork_node.rotation.y = elapsed * 1.2
	if _pantry_mesh_scratch != null:
		_pantry_mesh_scratch.is_scratched = pm_scratched

	var sink_open: bool = bool(state.get("under_sink_opened", false))
	if _under_sink_sealed != null:
		_under_sink_sealed.visible = (not is_past) and (not sink_open)
	if _under_sink_open != null:
		_under_sink_open.visible = (not is_past) and sink_open
	if _under_sink_mem_node != null:
		_under_sink_mem_node.visible = (not is_past) and sink_open and (not bool(state.get("under_sink_memory_found", false)))
		if _under_sink_mem_node.visible:
			_under_sink_mem_node.position.y = 0.22 + 0.025 * sin(elapsed * 2.5)
	if _under_sink_scratch != null:
		_under_sink_scratch.is_scratched = sink_open

	if _high_memory_node != null:
		_high_memory_node.visible = (not is_past) and (not bool(state.get("kitchen_high_memory_found", false)))
		if _high_memory_node.visible:
			_high_memory_node.rotation.y = elapsed * 0.9

	var hatch_open: bool = GameState.kitchen_studio_hatch_open
	if hatch_open and not _prev_hatch_open_r3:
		_prev_hatch_open_r3 = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not hatch_open:
		_prev_hatch_open_r3 = false
	if _r3_hatch_closed != null:
		_r3_hatch_closed.visible = not hatch_open
	if _r3_hatch_open != null:
		_r3_hatch_open.visible = hatch_open
	if _r3_hatch_scratch != null:
		_r3_hatch_scratch.is_scratched = hatch_open


func _start_jar_fall_anim() -> void:
	if _jar_tween != null and _jar_tween.is_valid():
		_jar_tween.kill()
	_jar_falling = true
	_seeds_jar_intact.visible = true
	_seeds_jar_broken.visible = false
	_seeds_jar_intact.position = JAR_START_POS
	_seeds_jar_intact.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()

	_jar_tween = create_tween()
	# 1. Bilico sul bordo Est dell'isola (0.12s)
	_jar_tween.tween_property(_seeds_jar_intact, "position", JAR_START_POS + Vector3(0.22, 0.03, -0.08), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_jar_tween.parallel().tween_property(_seeds_jar_intact, "rotation", Vector3(-0.14, 0.08, -0.38), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_jar_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Caduta parabolica verso il punto della pozzanghera (0.46s)
	_jar_tween.tween_property(_seeds_jar_intact, "position:x", JAR_IMPACT_POS.x, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_jar_tween.parallel().tween_property(_seeds_jar_intact, "position:z", JAR_IMPACT_POS.z, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_jar_tween.parallel().tween_property(_seeds_jar_intact, "position:y", 0.06, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_jar_tween.parallel().tween_property(_seeds_jar_intact, "rotation", Vector3(-0.62, 0.45, -2.05), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Rottura del barattolo con vetri, semi e micro-shake camera
	_jar_tween.tween_callback(func() -> void:
		_jar_falling = false
		_seeds_jar_intact.visible = false
		_seeds_jar_broken.visible = true
		_seeds_jar_broken.scale = Vector3(0.76, 0.64, 0.76)
		var pop := create_tween()
		pop.tween_property(_seeds_jar_broken, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(JAR_IMPACT_POS + Vector3(0.0, 0.12, 0.0), Color(0.86, 0.64, 0.28), Color(0.46, 0.30, 0.16, 0.85), 22, 2.5)
		_spawn_dust_puff(JAR_IMPACT_POS + Vector3(0.0, 0.16, 0.0), Color(0.76, 0.72, 0.60, 0.34), 11, 2.4)
		AudioEngine.play_glass_shatter()
		_request_camera_shake(0.085, 0.16, 35)
	)


func _start_crank_anim() -> void:
	if _crank_tween != null and _crank_tween.is_valid():
		_crank_tween.kill()
	_crank_animating = true
	AudioEngine.play_lock_click()
	_crank_tween = create_tween()
	# 1. Rotazione decisa della manovella d'ottone (0.48s)
	_crank_tween.tween_property(_pantry_crank_pivot, "rotation:z", -2.25, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 2. Discesa a gravita del contrappeso sul muro Est + sblocco chiavistello porta
	_crank_tween.parallel().tween_property(_pantry_weight_node, "position:y", WEIGHT_DOWN_Y, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_crank_tween.parallel().tween_property(_door_bolt_rod, "position:z", -0.25, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_crank_tween.tween_callback(func() -> void:
		_crank_animating = false
		_spawn_impact_burst(Vector3(5.86, 0.56, -0.92), Color(0.90, 0.72, 0.30), Color(0.96, 0.88, 0.62, 0.84), 20, 2.4)
		AudioEngine.play_metal_clank()
		_request_camera_shake(0.085, 0.16, 35)
	)


func get_resonance_points(state: Dictionary, is_future: bool) -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	var seeds_dropped := bool(state.get("kitchen_seeds_dropped", false))
	var crank_pulled := bool(state.get("kitchen_crank_pulled", false))
	var route: String = GameState.get_kitchen_water_route(state)
	if not is_future:
		if not seeds_dropped:
			pts.append({"id": "kitchen_seeds_jar", "pos": Vector3(0.28, 0.96, -0.35)})
		if not bool(state.get("kitchen_faucet_open", false)):
			pts.append({"id": "kitchen_faucet", "pos": Vector3(0.95, 1.02, -4.65)})
		if not bool(state.get("kitchen_anvil_placed", false)):
			pts.append({"id": "kitchen_anvil", "pos": Vector3(-3.05, 1.06, -4.15)})
		if not bool(state.get("pantry_mesh_scratched", false)):
			pts.append({"id": "r3_pantry_mesh", "pos": Vector3(4.72, 0.52, -2.55)})
	else:
		if not seeds_dropped:
			pts.append({"id": "kitchen_puddle_echo", "pos": Vector3(1.85, 0.15, -3.35)})
		elif route != "seeds":
			pts.append({"id": "kitchen_dry_shrub", "pos": Vector3(1.88, 0.55, -0.35)})
		elif not crank_pulled:
			pts.append({"id": "kitchen_pantry_crank", "pos": Vector3(5.22, 2.32, -2.65)})
		else:
			pts.append({"id": "exit_door", "pos": exit_door_pos + Vector3(0.0, 0.90, 0.0)})
		if route == "grate" and not bool(state.get("kitchen_grate_opened", false)):
			pts.append({"id": "kitchen_grate", "pos": Vector3(6.02, 0.34, 0.55)})
		if not bool(state.get("kitchen_tin_case_cracked", false)):
			pts.append({"id": "kitchen_tin_case", "pos": Vector3(4.78, 2.12, -1.85)})
		if not bool(state.get("under_sink_opened", false)):
			pts.append({"id": "r3_under_sink_door", "pos": Vector3(0.95, 0.35, -3.98)})
		if not bool(state.get("kitchen_high_memory_found", false)):
			pts.append({"id": "r3_high_memory", "pos": Vector3(2.65, 2.38, -4.86)})
		if not GameState.kitchen_studio_hatch_open:
			pts.append({"id": "r3_studio_hatch", "pos": Vector3(-6.05, 2.24, -0.85)})
	return pts


func trigger_tin_case_bounce() -> void:
	if _tin_case_intact == null or not _tin_case_intact.visible:
		return
	if _tin_bounce_tween != null and _tin_bounce_tween.is_valid():
		_tin_bounce_tween.kill()
	var start_p := Vector3(4.78, 2.05, -1.85)
	var floor_p := Vector3(4.15, 0.08, -1.75)
	_tin_case_intact.position = start_p
	_tin_case_intact.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()
	_tin_bounce_tween = create_tween()
	_tin_bounce_tween.tween_property(_tin_case_intact, "position", floor_p, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tin_bounce_tween.parallel().tween_property(_tin_case_intact, "rotation", Vector3(0.45, 0.35, -1.2), 0.32)
	_tin_bounce_tween.tween_callback(func() -> void:
		AudioEngine.play_metal_clank()
		_spawn_dust_puff(floor_p, Color(0.58, 0.54, 0.48, 0.32), 6, 0.85)
	)
	_tin_bounce_tween.tween_property(_tin_case_intact, "position:y", 0.38, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tin_bounce_tween.tween_property(_tin_case_intact, "position:y", 0.08, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tin_bounce_tween.tween_interval(0.32)
	_tin_bounce_tween.tween_callback(func() -> void:
		_tin_case_intact.position = start_p
		_tin_case_intact.rotation = Vector3.ZERO
	)


func _build_kitchen_verticality_and_expansions() -> void:
	_ensure_era_roots()
	var iron_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.18, 0.19, 0.21), 0.62, 0.58), Color(0.42, 0.44, 0.48), 0.34, Color(0.13, 0.14, 0.16))
	var rust_m := MeshKit.mat(Color(0.28, 0.15, 0.10), 0.90, 0.28)
	var gold_m := MeshKit.mat(Color(0.92, 0.76, 0.26), 0.22, 0.92, null, Color(0.68, 0.54, 0.18), 0.36)
	var wood_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.24, 0.16), 0.88), Color(0.56, 0.65, 0.78), 0.08, Color(0.13, 0.15, 0.19))
	var rot_wood_m := MeshKit.mat(Color(0.15, 0.16, 0.14), 0.96)
	var moss_m := MeshKit.mat(Color(0.18, 0.34, 0.22), 0.92)
	var dry_bark_m := MeshKit.mat(Color(0.22, 0.19, 0.15), 0.95)
	var spore_glow_m := MeshKit.mat(Color(0.26, 0.80, 0.68), 0.42, 0.0, null, Color(0.18, 0.64, 0.56), 0.48)
	var water_m := StandardMaterial3D.new()
	water_m.set_meta(&"glossy_category", "water")
	water_m.albedo_color = Color(0.42, 0.70, 0.90, 0.56)
	water_m.roughness = 0.18
	water_m.metallic_specular = 0.42
	water_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var damp_2056_m := StandardMaterial3D.new()
	damp_2056_m.set_meta(&"glossy_category", "water")
	damp_2056_m.albedo_color = Color(0.12, 0.24, 0.28, 0.48)
	damp_2056_m.roughness = 0.22
	damp_2056_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	damp_2056_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# 1. Rigagnoli d'acqua visivi sul pavimento (1956) e tracce umide (2056) — zero testo!
	_water_stream_main = Node3D.new()
	_water_stream_main.name = "WaterStreamMain1956"
	_water_stream_main.visible = false
	add_child(_water_stream_main)
	var wm1 := MeshKit.plane(_water_stream_main, Vector2(0.36, 1.55), Vector3(0.98, 0.015, -3.28), water_m)
	wm1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_water_stream_seeds = Node3D.new()
	_water_stream_seeds.name = "WaterStreamToSeeds1956"
	_water_stream_seeds.visible = false
	add_child(_water_stream_seeds)
	var ws1 := MeshKit.plane(_water_stream_seeds, Vector2(0.32, 2.25), Vector3(1.52, 0.015, -1.45), water_m, Vector3(0.0, -0.24, 0.0))
	ws1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_water_stream_grate = Node3D.new()
	_water_stream_grate.name = "WaterStreamToGrate1956"
	_water_stream_grate.visible = false
	add_child(_water_stream_grate)
	var wg1 := MeshKit.plane(_water_stream_grate, Vector2(2.65, 0.30), Vector3(2.45, 0.015, -3.65), water_m)
	wg1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wg2 := MeshKit.plane(_water_stream_grate, Vector2(2.45, 0.30), Vector3(4.85, 0.015, -1.55), water_m, Vector3(0.0, -0.82, 0.0))
	wg2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_water_damp_seeds_2056 = Node3D.new()
	_water_damp_seeds_2056.name = "WaterDampSeeds2056"
	_water_damp_seeds_2056.visible = false
	future_ruin_root.add_child(_water_damp_seeds_2056)
	var wds := MeshKit.plane(_water_damp_seeds_2056, Vector2(0.46, 2.35), Vector3(1.52, 0.014, -1.45), damp_2056_m, Vector3(0.0, -0.24, 0.0))
	wds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_water_damp_grate_2056 = Node3D.new()
	_water_damp_grate_2056.name = "WaterDampGrate2056"
	_water_damp_grate_2056.visible = false
	future_ruin_root.add_child(_water_damp_grate_2056)
	var wdg := MeshKit.plane(_water_damp_grate_2056, Vector2(2.55, 0.42), Vector3(4.85, 0.014, -1.55), damp_2056_m, Vector3(0.0, -0.82, 0.0))
	wdg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Stadio 1 Semi (senza acqua): arbusto corto e secco che ferma Nyx a meta' altezza (y = 0.72..0.92)
	_dry_shrub_2056 = Node3D.new()
	_dry_shrub_2056.name = "KitchenDryShrub2056"
	_dry_shrub_2056.visible = false
	add_child(_dry_shrub_2056)
	var dry_pts: Array[Vector3] = [
		Vector3(1.88, 0.0, -0.35),
		Vector3(2.12, 0.42, -0.52),
		Vector3(2.42, 0.88, -0.76),
	]
	BotanyKit.add_tapered_branch(_dry_shrub_2056, dry_pts, 0.11, 0.025, dry_bark_m, 7, 1.2)
	MeshKit.box(_dry_shrub_2056, Vector3(0.62, 0.08, 0.56), Vector3(2.35, 0.68, -0.68), dry_bark_m, Vector3(0.06, -0.35, -0.04), false)

	# 3. Grata di servizio bassa sul muro Est verso Stanza 4 (arrugginita e grattabile SOLO con water_route == "grate")
	var grate_root := Node3D.new()
	grate_root.name = "ServiceGrateRoom4"
	grate_root.position = Vector3(6.18, 0.32, 0.55)
	grate_root.rotation.y = -PI * 0.5
	add_child(grate_root)
	MeshKit.box(grate_root, Vector3(0.84, 0.64, 0.08), Vector3.ZERO, iron_m, Vector3.ZERO, false)
	_service_grate_closed = Node3D.new()
	grate_root.add_child(_service_grate_closed)
	for gi in range(5):
		MeshKit.box(_service_grate_closed, Vector3(0.042, 0.54, 0.09), Vector3(-0.32 + float(gi) * 0.16, 0.0, 0.02), rust_m, Vector3.ZERO, false)
	_service_grate_open = Node3D.new()
	_service_grate_open.visible = false
	grate_root.add_child(_service_grate_open)
	MeshKit.box(_service_grate_open, Vector3(0.72, 0.52, 0.04), Vector3(0.0, 0.0, 0.03), MeshKit.mat(Color(0.04, 0.05, 0.08), 0.98), Vector3.ZERO, false)
	MeshKit.box(_service_grate_open, Vector3(0.72, 0.50, 0.05), Vector3(0.0, -0.26, 0.22), rust_m, Vector3(1.38, 0.0, 0.0), false)

	_service_grate_scratch = Scratchable.new()
	_service_grate_scratch.name = "ScratchServiceGrateR3"
	_service_grate_scratch.scratch_id = "kitchen_grate_scratch"
	_service_grate_scratch.surface_kind = "metal"
	_service_grate_scratch.era_mode = "future"
	_service_grate_scratch.interact_radius = 1.65
	_service_grate_scratch.height_tolerance = 1.15
	_service_grate_scratch.particle_color = Color(0.56, 0.30, 0.18)
	_service_grate_scratch.position = Vector3(5.95, 0.28, 0.55)
	_service_grate_scratch.enabled_condition = func() -> bool:
		return GameState.get_kitchen_water_route(GameState.room_state) == "grate" and not bool(GameState.room_state.get("kitchen_grate_opened", false))
	_service_grate_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_service_grate_scratch)
	register_scratchable(_service_grate_scratch)

	# 4. Pentola di ghisa pesante (1956 sulla stufa -> spinta da Sol sulla mattonella sotto la credenza -> incudine 2056)
	_anvil_pot_stove = Node3D.new()
	_anvil_pot_stove.name = "HeavyCastIronPotStove"
	_anvil_pot_stove.position = Vector3(-3.05, 0.98, -4.15)
	add_child(_anvil_pot_stove)
	MeshKit.cyl(_anvil_pot_stove, 0.22, 0.20, 0.22, Vector3(0.0, 0.11, 0.0), iron_m, Vector3.ZERO, 14)
	MeshKit.cyl(_anvil_pot_stove, 0.24, 0.24, 0.03, Vector3(0.0, 0.22, 0.0), iron_m, Vector3.ZERO, 14, false)

	_anvil_pot_floor = Node3D.new()
	_anvil_pot_floor.name = "HeavyCastIronPotAnvilFloor"
	_anvil_pot_floor.position = Vector3(4.15, 0.0, -1.75)
	_anvil_pot_floor.visible = false
	add_child(_anvil_pot_floor)
	MeshKit.cyl(_anvil_pot_floor, 0.24, 0.22, 0.24, Vector3(0.0, 0.12, 0.0), iron_m, Vector3(0.12, 0.4, 0.08), 14)
	MeshKit.cyl(_anvil_pot_floor, 0.25, 0.25, 0.03, Vector3(0.0, 0.24, 0.0), rust_m, Vector3(0.12, 0.4, 0.08), 14, false)

	# Astuccio arrugginito in cima alla credenza (2056) + versione spaccata + puntina d'oro
	_tin_case_intact = Node3D.new()
	_tin_case_intact.name = "RustedTinCaseIntact"
	_tin_case_intact.position = Vector3(4.78, 2.05, -1.85)
	_tin_case_intact.visible = false
	add_child(_tin_case_intact)
	MeshKit.box(_tin_case_intact, Vector3(0.24, 0.12, 0.18), Vector3(0.0, 0.06, 0.0), rust_m, Vector3(0.0, 0.22, 0.0), false)
	MeshKit.box(_tin_case_intact, Vector3(0.25, 0.024, 0.19), Vector3(0.0, 0.11, 0.0), iron_m, Vector3(0.0, 0.22, 0.0), false)

	_tin_case_cracked = Node3D.new()
	_tin_case_cracked.name = "RustedTinCaseCracked"
	_tin_case_cracked.position = Vector3(4.15, 0.24, -1.75)
	_tin_case_cracked.visible = false
	add_child(_tin_case_cracked)
	MeshKit.box(_tin_case_cracked, Vector3(0.14, 0.06, 0.14), Vector3(-0.14, 0.03, 0.08), rust_m, Vector3(0.2, 0.6, -0.35), false)
	MeshKit.box(_tin_case_cracked, Vector3(0.14, 0.05, 0.13), Vector3(0.16, 0.03, -0.06), rust_m, Vector3(-0.2, -0.5, 0.28), false)

	_golden_needle_node = Node3D.new()
	_golden_needle_node.name = "GoldenTurntableNeedle"
	_golden_needle_node.position = Vector3(4.15, 0.34, -1.75)
	_golden_needle_node.visible = false
	add_child(_golden_needle_node)
	MeshKit.cyl(_golden_needle_node, 0.018, 0.052, 0.16, Vector3.ZERO, gold_m, Vector3(0.35, 0.0, 0.45), 10, false)
	MeshKit.sphere(_golden_needle_node, 0.045, Vector3(0.0, 0.06, 0.0), gold_m, Vector3.ONE, false)

	# 5. Rete/tenda dispensa grattabile nel 1956 (Sol -> tappo/chiavetta) & anta marcia sottolavello nel 2056 (Nyx -> Ricordo)
	_pantry_mesh_intact = Node3D.new()
	_pantry_mesh_intact.position = Vector3(4.74, 0.48, -2.55)
	add_child(_pantry_mesh_intact)
	MeshKit.box(_pantry_mesh_intact, Vector3(0.03, 0.62, 0.64), Vector3.ZERO, MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.64, 0.58, 0.48), 0.94)), Vector3.ZERO, false)
	_pantry_mesh_torn = Node3D.new()
	_pantry_mesh_torn.position = Vector3(4.74, 0.48, -2.55)
	_pantry_mesh_torn.visible = false
	add_child(_pantry_mesh_torn)
	MeshKit.box(_pantry_mesh_torn, Vector3(0.03, 0.24, 0.62), Vector3(0.0, 0.18, 0.0), MeshKit.mat(Color(0.46, 0.40, 0.32), 0.95), Vector3(0.0, 0.0, 0.18), false)
	_pantry_cork_node = MeshKit.build_key("brass", 0.78)
	_pantry_cork_node.name = "PantryCorkKey"
	_pantry_cork_node.position = Vector3(4.28, 0.06, -2.55)
	_pantry_cork_node.visible = false
	add_child(_pantry_cork_node)

	_pantry_mesh_scratch = Scratchable.new()
	_pantry_mesh_scratch.name = "ScratchPantryMesh"
	_pantry_mesh_scratch.scratch_id = "r3_pantry_mesh"
	_pantry_mesh_scratch.surface_kind = "cloth"
	_pantry_mesh_scratch.era_mode = "past"
	_pantry_mesh_scratch.interact_radius = 1.65
	_pantry_mesh_scratch.height_tolerance = 1.15
	_pantry_mesh_scratch.particle_color = Color(0.70, 0.64, 0.52)
	_pantry_mesh_scratch.position = Vector3(4.62, 0.45, -2.55)
	_pantry_mesh_scratch.enabled_condition = func() -> bool:
		return not bool(GameState.room_state.get("pantry_mesh_scratched", false))
	_pantry_mesh_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_pantry_mesh_scratch)
	register_scratchable(_pantry_mesh_scratch)

	_under_sink_sealed = Node3D.new()
	_under_sink_sealed.position = Vector3(0.95, 0.34, -4.02)
	_under_sink_sealed.visible = false
	add_child(_under_sink_sealed)
	MeshKit.box(_under_sink_sealed, Vector3(0.66, 0.56, 0.05), Vector3.ZERO, rot_wood_m, Vector3.ZERO, false)
	_under_sink_open = Node3D.new()
	_under_sink_open.position = Vector3(0.95, 0.34, -4.02)
	_under_sink_open.visible = false
	add_child(_under_sink_open)
	MeshKit.box(_under_sink_open, Vector3(0.62, 0.52, 0.04), Vector3(0.0, 0.0, -0.04), MeshKit.mat(Color(0.04, 0.06, 0.08), 0.98), Vector3.ZERO, false)
	for moff in [Vector3(-0.18, -0.18, 0.04), Vector3(0.14, -0.20, 0.06), Vector3(0.0, -0.16, 0.02)]:
		MeshKit.sphere(_under_sink_open, 0.055, moff, spore_glow_m, Vector3(1.15, 0.65, 1.15), false)
	_under_sink_mem_node = Node3D.new()
	_under_sink_mem_node.position = Vector3(0.95, 0.22, -3.96)
	_under_sink_mem_node.visible = false
	add_child(_under_sink_mem_node)
	MeshKit.sphere(_under_sink_mem_node, 0.062, Vector3.ZERO, spore_glow_m, Vector3.ONE, false)

	_under_sink_scratch = Scratchable.new()
	_under_sink_scratch.name = "ScratchUnderSinkDoor"
	_under_sink_scratch.scratch_id = "r3_under_sink_door"
	_under_sink_scratch.surface_kind = "wood"
	_under_sink_scratch.era_mode = "future"
	_under_sink_scratch.interact_radius = 1.65
	_under_sink_scratch.height_tolerance = 1.15
	_under_sink_scratch.particle_color = Color(0.24, 0.34, 0.26)
	_under_sink_scratch.position = Vector3(0.95, 0.32, -3.96)
	_under_sink_scratch.enabled_condition = func() -> bool:
		return not bool(GameState.room_state.get("under_sink_opened", false))
	_under_sink_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_under_sink_scratch)
	register_scratchable(_under_sink_scratch)

	# 6. Ripiano alto sopra lavandino/radici 2056 + Ricordo opzionale (tazza scheggiata) + mensola cappa stufa + mensola passavivande Ovest
	MeshKit.box(self, Vector3(1.06, 0.06, 0.56), Vector3(2.65, 2.25, -4.86), wood_m)
	MeshKit.box(self, Vector3(1.76, 0.07, 0.72), Vector3(-3.85, 2.09, -4.65), iron_m)
	MeshKit.box(self, Vector3(0.92, 0.06, 1.04), Vector3(-5.68, 1.85, -0.85), wood_m)
	_high_memory_node = Node3D.new()
	_high_memory_node.name = "KitchenHighShelfMemory"
	_high_memory_node.position = Vector3(2.65, 2.34, -4.86)
	_high_memory_node.visible = false
	add_child(_high_memory_node)
	MeshKit.cyl(_high_memory_node, 0.056, 0.044, 0.078, Vector3.ZERO, spore_glow_m, Vector3.ZERO, 12, false)

	# Radici visive parete lavandino (2056)
	var sink_root_pts: Array[Vector3] = [
		Vector3(1.68, 0.84, -4.62),
		Vector3(2.12, 1.56, -4.78),
		Vector3(2.58, 2.26, -4.86),
	]
	BotanyKit.add_tapered_branch(future_ruin_root, sink_root_pts, 0.075, 0.025, moss_m, 7, 1.2)

	# 7. Passavivande / Shortcut Aereo con Stanza 2 sulla parete Ovest in quota (-6.18, 2.28, -0.85)
	var hatch_frame := Node3D.new()
	hatch_frame.name = "StudioKitchenHatchR3"
	hatch_frame.position = Vector3(-6.18, 2.28, -0.85)
	hatch_frame.rotation.y = PI * 0.5
	add_child(hatch_frame)
	MeshKit.box(hatch_frame, Vector3(0.76, 0.62, 0.08), Vector3.ZERO, wood_m, Vector3.ZERO, false)
	_r3_hatch_closed = Node3D.new()
	hatch_frame.add_child(_r3_hatch_closed)
	MeshKit.box(_r3_hatch_closed, Vector3(0.64, 0.50, 0.06), Vector3(0.0, 0.0, 0.02), iron_m, Vector3.ZERO, false)
	_r3_hatch_open = Node3D.new()
	_r3_hatch_open.visible = false
	hatch_frame.add_child(_r3_hatch_open)
	MeshKit.box(_r3_hatch_open, Vector3(0.62, 0.48, 0.04), Vector3(0.0, 0.0, 0.03), MeshKit.mat(Color(0.04, 0.06, 0.09), 0.98), Vector3.ZERO, false)
	MeshKit.box(_r3_hatch_open, Vector3(0.64, 0.48, 0.05), Vector3(0.0, -0.28, 0.18), rust_m, Vector3(1.22, 0.0, 0.0), false)

	_r3_hatch_scratch = Scratchable.new()
	_r3_hatch_scratch.name = "ScratchStudioHatchR3"
	_r3_hatch_scratch.scratch_id = "r3_studio_hatch"
	_r3_hatch_scratch.surface_kind = "metal"
	_r3_hatch_scratch.era_mode = "future"
	_r3_hatch_scratch.interact_radius = 1.65
	_r3_hatch_scratch.height_tolerance = 1.35
	_r3_hatch_scratch.particle_color = Color(0.58, 0.36, 0.24)
	_r3_hatch_scratch.position = Vector3(-5.68, 2.02, -0.85)
	_r3_hatch_scratch.enabled_condition = func() -> bool:
		return not GameState.kitchen_studio_hatch_open
	_r3_hatch_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_r3_hatch_scratch)
	register_scratchable(_r3_hatch_scratch)

	# 8. Superfici arrampicabili (ClimbableSurface) 1956 e 2056
	var pantry_climb_56 := ClimbableSurface.new()
	pantry_climb_56.name = "ClimbPantrySide1956"
	pantry_climb_56.surface_id = "r3_pantry_side_climb"
	pantry_climb_56.is_slope = false
	pantry_climb_56.era_mask = "past"
	pantry_climb_56.material_kind = "wood"
	pantry_climb_56.entry_radius = 1.45
	pantry_climb_56.climb_speed = 2.50
	pantry_climb_56.has_bottom_exit = true
	pantry_climb_56.exit_bottom_pos = Vector3(4.55, 0.0, -1.25)
	pantry_climb_56.has_top_exit = true
	pantry_climb_56.exit_top_pos = Vector3(5.22, 2.02, -1.65)
	pantry_climb_56.set_points([Vector3(4.78, 0.10, -1.32), Vector3(4.95, 2.02, -1.52)])
	add_child(pantry_climb_56)
	register_climbable_surface(pantry_climb_56)

	var curtain_climb_56 := ClimbableSurface.new()
	curtain_climb_56.name = "ClimbKitchenCurtain1956"
	curtain_climb_56.surface_id = "r3_window_curtain_climb"
	curtain_climb_56.is_slope = false
	curtain_climb_56.era_mask = "past"
	curtain_climb_56.material_kind = "cloth"
	curtain_climb_56.entry_radius = 1.42
	curtain_climb_56.climb_speed = 2.45
	curtain_climb_56.has_bottom_exit = true
	curtain_climb_56.exit_bottom_pos = Vector3(0.15, 0.84, -4.45)
	curtain_climb_56.has_top_exit = true
	curtain_climb_56.exit_top_pos = Vector3(0.95, 1.66, -4.88)
	curtain_climb_56.set_points([Vector3(0.05, 0.84, -4.88), Vector3(0.05, 1.68, -4.88)])
	add_child(curtain_climb_56)
	register_climbable_surface(curtain_climb_56)

	var dry_shrub_climb := ClimbableSurface.new()
	dry_shrub_climb.name = "ClimbDryShrub2056"
	dry_shrub_climb.surface_id = "r3_dry_shrub_2056"
	dry_shrub_climb.is_slope = true
	dry_shrub_climb.era_mask = "future"
	dry_shrub_climb.material_kind = "bark"
	dry_shrub_climb.entry_radius = 1.45
	dry_shrub_climb.climb_speed = 2.25
	dry_shrub_climb.has_bottom_exit = true
	dry_shrub_climb.exit_bottom_pos = Vector3(1.65, 0.0, -0.20)
	dry_shrub_climb.has_top_exit = true
	dry_shrub_climb.exit_top_pos = Vector3(2.35, 0.72, -0.68)
	dry_shrub_climb.set_points([Vector3(1.88, 0.08, -0.35), Vector3(2.35, 0.72, -0.68)])
	dry_shrub_climb.active_predicate = func() -> bool:
		return bool(GameState.room_state.get("kitchen_seeds_dropped", false)) and GameState.get_kitchen_water_route(GameState.room_state) != "seeds"
	add_child(dry_shrub_climb)
	register_climbable_surface(dry_shrub_climb)

	var full_vine_climb := ClimbableSurface.new()
	full_vine_climb.name = "ClimbFullVine2056"
	full_vine_climb.surface_id = "r3_full_vine_2056"
	full_vine_climb.is_slope = true
	full_vine_climb.era_mask = "future"
	full_vine_climb.material_kind = "ivy"
	full_vine_climb.entry_radius = 1.52
	full_vine_climb.climb_speed = 2.75
	full_vine_climb.has_bottom_exit = true
	full_vine_climb.exit_bottom_pos = Vector3(1.65, 0.0, -0.20)
	full_vine_climb.has_top_exit = true
	full_vine_climb.exit_top_pos = Vector3(5.22, 2.02, -2.55)
	full_vine_climb.set_points([Vector3(1.88, 0.08, -0.35), Vector3(3.28, 1.08, -1.32), Vector3(5.02, 2.02, -2.55)])
	full_vine_climb.active_predicate = func() -> bool:
		return bool(GameState.room_state.get("kitchen_seeds_dropped", false)) and GameState.get_kitchen_water_route(GameState.room_state) == "seeds"
	add_child(full_vine_climb)
	register_climbable_surface(full_vine_climb)

	var stove_pipe_climb := ClimbableSurface.new()
	stove_pipe_climb.name = "ClimbStovePipe2056"
	stove_pipe_climb.surface_id = "r3_stove_pipe_2056"
	stove_pipe_climb.is_slope = true
	stove_pipe_climb.era_mask = "future"
	stove_pipe_climb.material_kind = "wood"
	stove_pipe_climb.entry_radius = 1.42
	stove_pipe_climb.climb_speed = 2.50
	stove_pipe_climb.has_bottom_exit = true
	stove_pipe_climb.exit_bottom_pos = Vector3(-3.85, 0.96, -4.25)
	stove_pipe_climb.has_top_exit = true
	stove_pipe_climb.exit_top_pos = Vector3(-3.85, 2.12, -4.65)
	stove_pipe_climb.set_points([Vector3(-3.85, 0.98, -4.42), Vector3(-3.85, 2.12, -4.65)])
	add_child(stove_pipe_climb)
	register_climbable_surface(stove_pipe_climb)

	var sink_roots_climb := ClimbableSurface.new()
	sink_roots_climb.name = "ClimbSinkRoots2056"
	sink_roots_climb.surface_id = "r3_sink_roots_2056"
	sink_roots_climb.is_slope = false
	sink_roots_climb.era_mask = "future"
	sink_roots_climb.material_kind = "ivy"
	sink_roots_climb.entry_radius = 1.42
	sink_roots_climb.climb_speed = 2.50
	sink_roots_climb.has_bottom_exit = true
	sink_roots_climb.exit_bottom_pos = Vector3(1.55, 0.84, -4.45)
	sink_roots_climb.has_top_exit = true
	sink_roots_climb.exit_top_pos = Vector3(2.65, 2.28, -4.86)
	sink_roots_climb.set_points(sink_root_pts)
	add_child(sink_roots_climb)
	register_climbable_surface(sink_roots_climb)

	# 9. Autostrada alta HighPerch della Cucina
	register_high_perch("r3_island", Vector3(-0.35, 0.78, 0.55), "both", 1.38, 0.54)
	register_high_perch("r3_sink", Vector3(0.95, 0.84, -4.52), "both", 1.25, 0.54)
	register_high_perch("r3_sill", Vector3(0.95, 1.66, -4.88), "both", 1.15, 0.56)
	register_high_perch("r3_wall_shelves", Vector3(-1.35, 2.02, -4.82), "both", 1.12, 0.58)
	register_high_perch("r3_stove_hood", Vector3(-3.85, 2.12, -4.65), "both", 1.18, 0.58)
	register_high_perch("r3_pantry_top", Vector3(5.38, 2.02, -2.55), "both", 1.32, 0.58)
	register_high_perch("r3_sink_high_shelf", Vector3(2.65, 2.28, -4.86), "both", 1.05, 0.58)
	register_high_perch("r3_west_hatch_perch", Vector3(-5.68, 1.88, -0.85), "both", 1.08, 0.58)

	connect_perch("r3_sink", "r3_sill", 2.4, 0.65, 0.40, "both")
	connect_perch("r3_sill", "r3_wall_shelves", 3.0, 0.55, 0.40, "both")
	connect_perch("r3_wall_shelves", "r3_sill", 3.0, 0.50, 0.38, "both")
	connect_perch("r3_wall_shelves", "r3_stove_hood", 3.2, 0.52, 0.42, "both")
	connect_perch("r3_stove_hood", "r3_wall_shelves", 3.2, 0.52, 0.42, "both")
	connect_perch("r3_sill", "r3_sink_high_shelf", 2.6, 0.68, 0.42, "both")
	connect_perch("r3_sink_high_shelf", "r3_sill", 2.6, 0.48, 0.38, "both")
	connect_perch("r3_sink_high_shelf", "r3_pantry_top", 4.0, 0.62, 0.46, "both")
	connect_perch("r3_pantry_top", "r3_sink_high_shelf", 4.0, 0.68, 0.48, "both")
	connect_perch("r3_stove_hood", "r3_west_hatch_perch", 4.4, 0.65, 0.48, "both")
	connect_perch("r3_west_hatch_perch", "r3_stove_hood", 4.4, 0.72, 0.50, "both")
