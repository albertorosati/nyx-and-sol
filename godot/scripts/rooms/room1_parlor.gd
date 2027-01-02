class_name Room1Parlor
extends RoomBase

## Stanza 1: Il Salotto (1956 / 2056) — Puzzle a 4 Fasi Causa-Effetto
## Fase 1 (Sol 1956): spinge vasetto sul davanzale NW -> cade sulla fessura parquet -> rovescia ciotola d'acqua -> has_planted_ivy
## Fase 2 (Nyx 2056): edera gigante cresciuta dalla fessura -> arrampicata verticale [A] -> afferra chiavi tra le travi -> cadono nel camino
## Fase 3 (Sol 1956): sale sulla mensola del camino -> spinge orologio di bronzo -> blocca meccanismo a molla con cuneo/gomitolo
## Fase 4 (Nyx 2056): raccoglie chiavi d'ottone in bocca -> entra nella botola crollata (Tana Segreta) -> Stanza 2

const POT_START_POS: Vector3 = Vector3(-2.96, 1.66, -4.90)
const POT_IMPACT_POS: Vector3 = Vector3(-2.75, 0.0, -4.15)
const WATER_BOWL_POS: Vector3 = Vector3(-2.02, 0.0, -4.18)
const CEILING_KEYS_POS: Vector3 = Vector3(-2.65, 3.22, -3.95)
const HEARTH_KEYS_POS: Vector3 = Vector3(3.60, 0.16, -4.52)
const MANTEL_CLOCK_POS: Vector3 = Vector3(3.64, 1.72, -4.68)
const CLOCK_IMPACT_POS: Vector3 = Vector3(3.60, 0.14, -4.50)
const CHEST_POS: Vector3 = Vector3(-3.76, 0.0, -1.38)
const STATUE_START_POS: Vector3 = Vector3(-5.54, 2.04, -1.38)
const CHEST_IMPACT_POS: Vector3 = Vector3(-3.62, 0.70, -1.38)
const STATUE_REST_POS: Vector3 = Vector3(-3.06, 0.0, -1.78)
const PADLOCK_BROKEN_POS: Vector3 = Vector3(-3.14, 0.04, -1.16)

var _pot_intact: Node3D
var _pot_broken: Node3D
var _water_puddle_fissure: Node3D
var _water_bowl_intact: Node3D
var _water_bowl_tipped: Node3D
var _vine_2056: Node3D
var _ceiling_keys_2056: Node3D
var _chimney_keys_hearth: Node3D
var _mantel_clock_intact: Node3D
var _mantel_clock_fallen: Node3D
var _hearth_spring_plate: Node3D
var _hearth_jam_wedge: Node3D
var _secret_trapdoor_2056: Node3D
var _secret_den_glow_2056: Node3D
var _statue_top: Node3D
var _statue_fallen: Node3D
var _chest_padlock: Node3D
var _padlock_broken: Node3D
var _padlock_mat: StandardMaterial3D
var _chest_lid_pivot: Node3D
var _door_key_world: Node3D
var _chest_vinyl_world: Node3D
var _keys_glint_ceiling: CPUParticles3D
var _keys_glint_hearth: CPUParticles3D
var _ivy_spore_aura: CPUParticles3D
var _den_spore_aura: CPUParticles3D
var _chest_glint: CPUParticles3D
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
var _last_wall_tex_is_future: int = -1
var _prev_pot_pushed: bool = false
var _prev_bowl_tipped: bool = false
var _prev_keys_fallen: bool = false
var _prev_mech_unlocked: bool = false
var _pot_falling: bool = false
var _pot_tween: Tween
var _bowl_tipping: bool = false
var _bowl_tween: Tween
var _keys_falling: bool = false
var _keys_tween: Tween
var _clock_falling: bool = false
var _clock_tween: Tween
var _vine_grow_played: bool = false
var _fire_wind_tilt: Vector2 = Vector2.ZERO
var _prev_cat_pos_r1: Vector3 = Vector3.ZERO
var _prev_cat_valid_r1: bool = false
var _hearth_secret_timer: float = 0.0
var secret_hearth_waltz_active: bool = false
var _tea_steam_wake: Vector2 = Vector2.ZERO
var _ruin_transforms: RuinTransforms = RuinTransforms.new()
var _ruin_kit_2056: Room1RuinKit = null
var _side_table_bust: Node3D = null
var _bottom_right_stool_root: Node3D = null
var _bookcase_ruin_books: Array[Node3D] = []
var _coffee_cup_0: InteractiveProp = null
var _coat_rack_ip: InteractiveProp = null
var _coat_rack_extra: Node3D = null
var _door_is_unlocked_cache: bool = false
var _curtain_torn_left_2056: Node3D = null
var _curtain_torn_right_2056: Node3D = null
var _bookcase_pot_intact: Node3D = null
var _bookcase_pot_fallen: Node3D = null
var _winding_key_1956: Node3D = null
var _high_letter_2056: Node3D = null
var _niche_brass_key_node: Node3D = null
var _niche_recess_mesh: Node3D = null
var _beam_slope_2056: Node3D = null
var _prev_bookcase_pot_moved: bool = false
var _prev_niche_dropped: bool = false
# Espansione Stanza 1: Pouf mobile, tappeto/botola, attaccapanni arrampicabile, busto pietra, grata aerea
var _pouf_pushable: PushableProp = null
var _pouf_past_mesh: Node3D = null
var _pouf_future_mesh: Node3D = null
var _rug_corner_flat: Node3D = null
var _rug_corner_lifted_node: Node3D = null
var _floor_stash_sealed: Node3D = null
var _floor_stash_open_node: Node3D = null
var _medallion_node: Node3D = null
var _rug_corner_scratch: Scratchable = null
var _floor_stash_scratch: Scratchable = null
var _coat_rack_hat_node: Node3D = null
var _coat_rack_pin_node: Node3D = null
var _coat_rack_base_pos: Vector3 = Vector3(-1.75, 0.0, -4.62)
var _bust_crack_intact: Node3D = null
var _bust_crack_open: Node3D = null
var _bust_crack_scratch: Scratchable = null
var _r1_air_vent_closed: Node3D = null
var _r1_air_vent_open: Node3D = null
var _r1_air_vent_scratch: Scratchable = null
var _prev_bust_dropped: bool = false
var _prev_coat_rack_tilted: bool = false
var _prev_air_vent_open_r1: bool = false
# Puzzle-Box Stanza 1 (Ramo Vapore, Gomitolo + Orologio, Convergenza Baule, Servito da Te' 1956->2056)
var _suit_top_56: Node3D = null
var _suitcase_scratch: Scratchable = null
var _radiator_valve_node: Node3D = null
var _radiator_valve_glint: CPUParticles3D = null
var _radiator_valve_mounted_node: Node3D = null
var _radiator_steam_particles: CPUParticles3D = null
var _radiator_damp_trail_2056: Node3D = null
var _calendar_1956: Node3D = null
var _calendar_pages_1956: Node3D = null
var _calendar_hook_1956: Node3D = null
var _calendar_2056_rotten: Node3D = null
var _calendar_niche_open_2056: Node3D = null
var _calendar_niche_scratch: Scratchable = null
var _trunk_latch_intact: Node3D = null
var _trunk_latch_broken_node: Node3D = null
var _trunk_latch_mat: StandardMaterial3D = null
var _trunk_latch_scratch: Scratchable = null
var _door_cabinet_damp_2056: Node3D = null
var _door_cabinet_open_2056: Node3D = null
var _door_cabinet_scratch: Scratchable = null
var _studio_exit_key_node: Node3D = null
var _studio_exit_key_glint: CPUParticles3D = null
var _yarn_ball_node: Node3D = null
var _yarn_ball_mat: StandardMaterial3D = null
var _yarn_trail_root: Node3D = null
var _yarn_trail_mat: StandardMaterial3D = null
var _yarn_waypoints_hash: String = ""
var _yarn_roll_tween: Tween = null
var _clock_winding_key_node: Node3D = null
var _clock_key_glint: CPUParticles3D = null
var _prev_clock_wound: bool = false
var _prev_radiator_on: bool = false
var _prev_trunk_opened: bool = false
var _tea_cup2_intact: InteractiveProp = null
var _tea_book_intact: Node3D = null
var _tea_cup1_shards: Node3D = null
var _tea_cup2_shards: Node3D = null
var _tea_pot_shards: Node3D = null
var _tea_book_fallen: Node3D = null
var _prev_tea_cup1: bool = false
var _prev_tea_cup2: bool = false
var _prev_tea_pot: bool = false
var _prev_tea_book: bool = false


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.15, 0.0, 2.35)
	spawn_nyx = Vector3(1.95, 0.0, 2.35)
	exit_door_pos = Vector3(0.0, 0.0, -4.48)
	return_entry_spawn_sol = Vector3(2.90, 0.0, -2.95)
	return_entry_spawn_nyx = Vector3(3.45, 0.0, -2.95)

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
		"clean_ruin_window": true,
		"shaft_length": 6.6,
		"shaft_tilt_x": 0.52,
		"shaft_yaw_y": 0.22,
		"pool_dist": 3.35,
		"dust_amount": 38,
		"shaft_strength": 1.15,
		"pool_alpha_scale": 1.0,
		"pool_alpha_scale_past": 2.20,
		"pool_alpha_scale_future": 2.35,
		"spot_energy_past_mul": 1.85,
		"spot_energy_future_mul": 1.70,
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
			if (s_idx == 0 and b_idx == 0) or (s_idx == 1 and (b_idx == 1 or b_idx == 3)) or (s_idx == 2 and b_idx == 2) or (s_idx == 3 and b_idx == 1):
				_bookcase_ruin_books.append(b_node)

	# Fessura netta tra le assi del parquet accanto al termosifone (Fase 1 -> radici edera Fase 2!)
	var fissure_mat := MeshKit.mat(Color(0.08, 0.07, 0.06), 0.96)
	MeshKit.box(self, Vector3(0.56, 0.014, 0.14), Vector3(POT_IMPACT_POS.x, 0.008, POT_IMPACT_POS.z), fissure_mat, Vector3(0.0, 0.22, 0.0), false)
	MeshKit.box(self, Vector3(0.32, 0.012, 0.07), Vector3(POT_IMPACT_POS.x + 0.14, 0.007, POT_IMPACT_POS.z + 0.11), fissure_mat, Vector3(0.0, -0.45, 0.0), false)
	MeshKit.box(self, Vector3(0.28, 0.012, 0.06), Vector3(POT_IMPACT_POS.x - 0.18, 0.007, POT_IMPACT_POS.z - 0.09), fissure_mat, Vector3(0.0, 0.62, 0.0), false)

	# 2. Tavolino basso Poly Haven accanto alla libreria (-5.45, -0.18, top 0.56)
	_add_contact_shadow(Vector2(1.06, 1.02), Vector3(-5.45, 0.006, -0.18), 0.40)
	ModelKit.place_polyhaven(self, "side_table_01", Vector3(0.76, 0.56, 0.72), Vector3(-5.45, 0.0, -0.18), PI * 0.5, ageable_materials)

	# Busto classico in gesso/pietra sul bordo del tavolino sinistro (integro nel 1956, caduto a terra nel 2056 via ruin_transforms)
	var stone_bust_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.74, 0.71, 0.65), 0.92), Color(0.58, 0.68, 0.80), 0.06, Color(0.54, 0.62, 0.70))
	var stone_base_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.55, 0.50), 0.94), Color(0.54, 0.64, 0.76), 0.06, Color(0.42, 0.48, 0.56))
	_side_table_bust = Node3D.new()
	_side_table_bust.name = "SideTableClassicalBust"
	_side_table_bust.position = Vector3(-5.24, 0.56, 0.05)
	_side_table_bust.rotation = Vector3(0.0, 0.78, 0.0)
	_side_table_bust.scale = Vector3.ONE * 0.74
	add_child(_side_table_bust)
	_build_bronze_bust(_side_table_bust, stone_bust_mat, stone_base_mat)

	# FASE 1 (1956): Vasetto di terracotta con terra e semi d'edera sul davanzale Nord-Ovest
	var terra := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.66, 0.34, 0.20), 0.90))
	var soil_m := MeshKit.mat(Color(0.20, 0.14, 0.10), 0.96)
	var seed_m := MeshKit.mat(Color(0.62, 0.50, 0.26), 0.88)
	_pot_intact = Node3D.new()
	_pot_intact.name = "WindowIvyPotIntact"
	_pot_intact.position = POT_START_POS
	add_child(_pot_intact)
	BotanyKit.create_potted_plant(_pot_intact, Vector3.ZERO, 0.66, false, ageable_materials, 101)

	# Vasetto rotto esattamente sopra la fessura del parquet con terra e semi sparsi
	_pot_broken = Node3D.new()
	_pot_broken.name = "WindowIvyPotBroken"
	_pot_broken.position = POT_IMPACT_POS
	_pot_broken.visible = false
	add_child(_pot_broken)
	MeshKit.box(_pot_broken, Vector3(0.21, 0.068, 0.15), Vector3(0.12, 0.034, 0.07), terra, Vector3(0.22, 0.5, 0.4))
	MeshKit.box(_pot_broken, Vector3(0.18, 0.058, 0.14), Vector3(-0.13, 0.030, -0.06), terra, Vector3(-0.3, -0.4, 0.2))
	MeshKit.box(_pot_broken, Vector3(0.14, 0.048, 0.11), Vector3(0.03, 0.024, -0.15), terra, Vector3(0.18, 1.1, -0.24))
	MeshKit.cyl(_pot_broken, 0.30, 0.34, 0.030, Vector3(0.0, 0.015, 0.0), soil_m)
	for seed_off in [Vector3(-0.08, 0.032, 0.03), Vector3(0.04, 0.034, -0.04), Vector3(0.10, 0.030, 0.02), Vector3(-0.02, 0.033, 0.08), Vector3(0.00, 0.035, 0.00)]:
		MeshKit.sphere(_pot_broken, 0.018, seed_off, seed_m, Vector3(1.2, 0.7, 0.9), false)
	BotanyKit.create_fallen_leaves(_pot_broken, Vector3.ZERO, 5, 0.30, "past", 102)

	# Pozzanghera lucida sulla fessura quando Sol rovescia la ciotola d'acqua
	_water_puddle_fissure = Node3D.new()
	_water_puddle_fissure.name = "FissureWaterPuddle"
	_water_puddle_fissure.position = POT_IMPACT_POS + Vector3(0.18, 0.012, 0.0)
	_water_puddle_fissure.visible = false
	add_child(_water_puddle_fissure)
	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.albedo_color = Color(0.32, 0.62, 0.78, 0.68)
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_mat.roughness = 0.18
	puddle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pud_a := MeshKit.cyl(_water_puddle_fissure, 0.42, 0.44, 0.006, Vector3(-0.14, 0.002, 0.0), puddle_mat, Vector3.ZERO, 16, false)
	pud_a.set_meta(&"no_outline", true)
	var pud_b := MeshKit.cyl(_water_puddle_fissure, 0.24, 0.26, 0.006, Vector3(0.28, 0.002, -0.02), puddle_mat, Vector3.ZERO, 14, false)
	pud_b.set_meta(&"no_outline", true)

	# Ciotola d'acqua in ceramica accanto alla fessura (intatta / rovesciata)
	var bowl_ceramic := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.80, 0.70), 0.76))
	var bowl_rim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.30, 0.48, 0.58), 0.72))
	var bowl_water := StandardMaterial3D.new()
	bowl_water.albedo_color = Color(0.36, 0.68, 0.84, 0.85)
	bowl_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bowl_water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water_bowl_intact = Node3D.new()
	_water_bowl_intact.name = "WaterBowlIntact"
	_water_bowl_intact.position = WATER_BOWL_POS
	add_child(_water_bowl_intact)
	MeshKit.cyl(_water_bowl_intact, 0.21, 0.17, 0.11, Vector3(0.0, 0.055, 0.0), bowl_ceramic, Vector3.ZERO, 14)
	MeshKit.cyl(_water_bowl_intact, 0.215, 0.215, 0.022, Vector3(0.0, 0.105, 0.0), bowl_rim, Vector3.ZERO, 14, false)
	var w_surf := MeshKit.cyl(_water_bowl_intact, 0.185, 0.185, 0.010, Vector3(0.0, 0.095, 0.0), bowl_water, Vector3.ZERO, 14, false)
	w_surf.set_meta(&"no_outline", true)

	_water_bowl_tipped = Node3D.new()
	_water_bowl_tipped.name = "WaterBowlTipped"
	_water_bowl_tipped.position = WATER_BOWL_POS + Vector3(-0.22, 0.10, 0.02)
	_water_bowl_tipped.rotation = Vector3(0.12, 0.24, 1.48)
	_water_bowl_tipped.visible = false
	add_child(_water_bowl_tipped)
	MeshKit.cyl(_water_bowl_tipped, 0.21, 0.17, 0.11, Vector3(0.0, 0.0, 0.0), bowl_ceramic, Vector3.ZERO, 14)
	MeshKit.cyl(_water_bowl_tipped, 0.215, 0.215, 0.022, Vector3(0.0, 0.05, 0.0), bowl_rim, Vector3.ZERO, 14, false)

	# FASE 2 (2056): Edera gigante rampicante radicata nella fessura (VISIBILE SOLO se has_planted_ivy == true!)
	_vine_2056 = Node3D.new()
	_vine_2056.name = "GiantClimbingIvy2056"
	_vine_2056.visible = false
	add_child(_vine_2056)
	_build_organic_vine_2056(_vine_2056)
	_ivy_spore_aura = _attach_diegetic_glint(_vine_2056, Vector3(-2.72, 0.34, -4.08), Color(0.46, 0.86, 0.96), 7, 0.42, 0.052)

	# Mazzo di chiavi d'ottone antiche incastrato tra le travi crollate in cima all'edera (Fase 2)
	_ceiling_keys_2056 = _build_antique_key_bunch()
	_ceiling_keys_2056.name = "CeilingKeys2056"
	_ceiling_keys_2056.position = CEILING_KEYS_POS
	_ceiling_keys_2056.visible = false
	add_child(_ceiling_keys_2056)
	_keys_glint_ceiling = _attach_diegetic_glint(_ceiling_keys_2056, Vector3(0.0, 0.05, 0.0), Color(0.98, 0.84, 0.42), 5, 0.18, 0.058)

	# Chiavi cadute nel focolare spento (Fase 4 -> raccoglibili in bocca da Nyx dopo Fase 3)
	_chimney_keys_hearth = _build_antique_key_bunch()
	_chimney_keys_hearth.name = "ChimneyKeysHearth"
	_chimney_keys_hearth.position = HEARTH_KEYS_POS
	_chimney_keys_hearth.visible = false
	add_child(_chimney_keys_hearth)
	_keys_glint_hearth = _attach_diegetic_glint(_chimney_keys_hearth, Vector3(0.0, 0.06, 0.0), Color(0.98, 0.84, 0.42), 5, 0.18, 0.058)

	# Pesante busto/statuetta in bronzo sul bordo superiore della libreria (arredo d'epoca)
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

	# Grande chiave d'ottone della porta Nord (legacy, nascosta)
	_door_key_world = MeshKit.build_key("brass", 1.55)
	_door_key_world.position = Vector3(CHEST_POS.x, 0.68, CHEST_POS.z)
	_door_key_world.visible = false
	add_child(_door_key_world)

	# Vinile d'epoca 1956 custodito nel baule (rivelato dopo apertura con chiave dallo Studio!)
	_chest_vinyl_world = Node3D.new()
	_chest_vinyl_world.name = "ParlorChestVinyl1956"
	_chest_vinyl_world.position = Vector3(CHEST_POS.x, 0.68, CHEST_POS.z)
	_chest_vinyl_world.visible = false
	add_child(_chest_vinyl_world)
	MeshKit.cyl(_chest_vinyl_world, 0.21, 0.21, 0.016, Vector3.ZERO, MeshKit.mat(Color(0.06, 0.06, 0.08), 0.26, 0.10), Vector3(0.32, 0.0, 0.18), 20, false)
	MeshKit.cyl(_chest_vinyl_world, 0.065, 0.065, 0.020, Vector3.ZERO, MeshKit.mat(Color(0.70, 0.20, 0.18), 0.52), Vector3(0.32, 0.0, 0.18), 16, false)
	_chest_glint = _attach_diegetic_glint(_chest_vinyl_world, Vector3(0.0, 0.08, 0.0), Color(0.98, 0.80, 0.42), 5, 0.20, 0.055)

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

	# FASE 3 (1956): Orologio pesante da mensola in bronzo/noce (spinto da Sol sul focolare per sbloccare la molla)
	_mantel_clock_intact = _build_mantel_clock(walnut, brass, iron)
	_mantel_clock_intact.name = "MantelClockIntact"
	_mantel_clock_intact.position = MANTEL_CLOCK_POS
	add_child(_mantel_clock_intact)

	_mantel_clock_fallen = _build_mantel_clock(walnut, brass, iron)
	_mantel_clock_fallen.name = "MantelClockFallen"
	_mantel_clock_fallen.position = CLOCK_IMPACT_POS + Vector3(-0.34, 0.04, 0.18)
	_mantel_clock_fallen.rotation = Vector3(0.32, 0.65, 1.38)
	_mantel_clock_fallen.visible = false
	add_child(_mantel_clock_fallen)

	# Piastra a molla sul focolare + cuneo/gomitolo che inceppa il meccanismo (Fase 3 -> apre botola Fase 4)
	_hearth_spring_plate = Node3D.new()
	_hearth_spring_plate.name = "HearthSpringPlate"
	_hearth_spring_plate.position = Vector3(0.0, 0.115, 0.22)
	fp.add_child(_hearth_spring_plate)
	MeshKit.box(_hearth_spring_plate, Vector3(0.46, 0.028, 0.26), Vector3.ZERO, iron)
	MeshKit.box(_hearth_spring_plate, Vector3(0.10, 0.042, 0.08), Vector3(0.16, 0.02, 0.0), brass, Vector3.ZERO, false)

	_hearth_jam_wedge = Node3D.new()
	_hearth_jam_wedge.name = "HearthJamWedge"
	_hearth_jam_wedge.position = Vector3(-0.22, 0.155, 0.16)
	_hearth_jam_wedge.visible = false
	fp.add_child(_hearth_jam_wedge)
	var jam_yarn_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.18, 0.20), 0.94))
	MeshKit.sphere(_hearth_jam_wedge, 0.075, Vector3.ZERO, jam_yarn_mat, Vector3(1.1, 0.85, 1.0), false)
	MeshKit.box(_hearth_jam_wedge, Vector3(0.12, 0.045, 0.08), Vector3(0.08, -0.02, -0.03), walnut, Vector3(0.0, 0.25, 0.35), false)

	# FASE 4 (2056): Botola interna del camino che crolla/si spalanca rivelando la Tana Segreta verso Stanza 2
	_secret_trapdoor_2056 = Node3D.new()
	_secret_trapdoor_2056.name = "SecretTrapdoor2056"
	_secret_trapdoor_2056.position = Vector3(0.0, 0.14, -0.13)
	fp.add_child(_secret_trapdoor_2056)
	var hatch_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.15, 0.16), 0.88, 0.28))
	MeshKit.box(_secret_trapdoor_2056, Vector3(0.76, 0.68, 0.055), Vector3(0.0, 0.34, 0.0), hatch_mat)
	MeshKit.box(_secret_trapdoor_2056, Vector3(0.72, 0.055, 0.072), Vector3(0.0, 0.16, 0.008), iron, Vector3.ZERO, false)
	MeshKit.box(_secret_trapdoor_2056, Vector3(0.72, 0.055, 0.072), Vector3(0.0, 0.52, 0.008), iron, Vector3.ZERO, false)
	MeshKit.cyl(_secret_trapdoor_2056, 0.042, 0.042, 0.03, Vector3(0.22, 0.36, 0.045), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)

	_secret_den_glow_2056 = Node3D.new()
	_secret_den_glow_2056.name = "SecretDenPassage2056"
	_secret_den_glow_2056.position = Vector3(0.0, 0.46, -0.17)
	_secret_den_glow_2056.visible = false
	fp.add_child(_secret_den_glow_2056)
	var den_void_mat := StandardMaterial3D.new()
	den_void_mat.albedo_color = Color(0.05, 0.07, 0.10)
	den_void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var den_void := MeshKit.box(_secret_den_glow_2056, Vector3(0.72, 0.64, 0.04), Vector3(0.0, 0.0, -0.02), den_void_mat, Vector3.ZERO, false)
	den_void.set_meta(&"no_outline", true)
	var den_glow_mat := StandardMaterial3D.new()
	den_glow_mat.albedo_color = Color(0.54, 0.78, 0.94, 0.34)
	den_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	den_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var den_glow := MeshKit.box(_secret_den_glow_2056, Vector3(0.62, 0.54, 0.02), Vector3(0.0, -0.02, 0.01), den_glow_mat, Vector3.ZERO, false)
	den_glow.set_meta(&"no_outline", true)
	_den_spore_aura = _attach_diegetic_glint(_secret_den_glow_2056, Vector3(0.0, 0.04, 0.18), Color(0.56, 0.86, 0.98), 6, 0.34, 0.052)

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

	# Gruppo cenere spenta 2056 (cenere scura e ceppi freddi carbonizzati)
	_ash_group_2056 = Node3D.new()
	_ash_group_2056.visible = false
	fp.add_child(_ash_group_2056)
	var ash_mat := MeshKit.mat(Color(0.30, 0.34, 0.40), 0.98)
	var char_mat := MeshKit.mat(Color(0.18, 0.20, 0.24), 0.98)
	MeshKit.cyl(_ash_group_2056, 0.46, 0.54, 0.06, Vector3(0.0, 0.115, 0.05), ash_mat, Vector3.ZERO, 12, false)
	MeshKit.cyl(_ash_group_2056, 0.055, 0.062, 0.56, Vector3(-0.08, 0.175, 0.05), char_mat, Vector3(0.08, 0.28, PI * 0.48), 8, false)
	MeshKit.cyl(_ash_group_2056, 0.048, 0.056, 0.48, Vector3(0.10, 0.185, 0.02), char_mat, Vector3(-0.10, -0.42, PI * 0.46), 8, false)
	for ap in [Vector3(-0.18, 0.15, 0.08), Vector3(0.02, 0.16, 0.09), Vector3(0.20, 0.14, 0.08)]:
		MeshKit.sphere(_ash_group_2056, 0.06, ap, char_mat, Vector3(1.2, 0.55, 0.9), false)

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

	# Teiera in gres smorzato (spingibile con E in 1956 -> cocci + macchia persistenti nel 2056)
	var teapot_ip := _create_prop(self, Vector3(3.10, 0.44, 0.90), InteractiveProp.Behavior.FRAGILE, "both")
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
	teapot_ip.allow_bump = false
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

	# 2 Tazzine con piattino fragili + zuccheriera sul tavolino (tazzina 0 rovesciata sul fianco nel 2056 via ruin_transforms)
	var cup_positions: Array[Vector3] = [Vector3(3.32, 0.44, 0.98), Vector3(3.28, 0.44, 1.24)]
	for cup_idx in range(cup_positions.size()):
		var cp: Vector3 = cup_positions[cup_idx]
		var cup_ip := _create_prop(self, cp, InteractiveProp.Behavior.FRAGILE, "both")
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
		cup_ip.allow_bump = false
		MeshKit.cyl(cup_ip.visual_root, 0.078, 0.056, 0.014, Vector3(0.0, 0.008, 0.0), porcelain, Vector3.ZERO, 12, false)
		MeshKit.cyl(cup_ip.visual_root, 0.048, 0.036, 0.058, Vector3(0.0, 0.042, 0.0), porcelain, Vector3.ZERO, 12, false)
		MeshKit.cyl(cup_ip.visual_root, 0.041, 0.041, 0.005, Vector3(0.0, 0.062, 0.0), tea_liq, Vector3.ZERO, 10, false)
		if cup_idx == 0:
			_coffee_cup_0 = cup_ip
		elif cup_idx == 1:
			_tea_cup2_intact = cup_ip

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

	# Libro aperto con pagine morbide e segnalibro (spingibile giu' in 1956 -> pagine a terra nel 2056)
	var open_bk := Node3D.new()
	open_bk.position = Vector3(3.04, 0.444, 1.44)
	open_bk.rotation.y = -0.32
	add_child(open_bk)
	_tea_book_intact = open_bk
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

	# (Tazzina 0 del 1956 si rovescia sul fianco nel 2056 via ruin_transforms, nessuna tazzina duplicata)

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

	_add_moon_spot(Vector3(-3.35, 3.35, -4.65), Vector3(-0.65, 0.0, 0.75), Color(0.66, 0.82, 0.98), 2.32, 13.2, 58.0, 1.25, true)
	_add_moon_light(Vector3(-3.65, 2.65, -4.35), Color(0.48, 0.68, 0.95), 0.74, 6.8, 1.42, 0.0)
	_add_moon_light(Vector3(-1.45, 2.25, 0.20), Color(0.50, 0.70, 0.94), 0.48, 7.6, 1.50, 0.0)
	_add_moon_light(Vector3(-5.25, 0.95, -4.15), Color(0.24, 0.78, 0.62), 0.38, 4.4, 1.55, 0.0)
	_add_moon_light(Vector3(-5.10, 1.05, -0.95), Color(0.24, 0.78, 0.64), 0.34, 4.0, 1.56, 0.0)
	_add_moon_light(Vector3(5.25, 0.95, -3.35), Color(0.24, 0.78, 0.62), 0.36, 4.2, 1.55, 0.0)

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
	# (La trasformazione 2056 di Stanza 1 e' gestita dal kit modulare Room1RuinKit + RuinTransforms reversibili)
	PostApocKit.add_door_mat(self, Vector3(0.0, 0.0, -4.12), 0.0, Vector2(1.48, 0.72), Color(0.28, 0.22, 0.19), ageable_materials)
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

	# Appendiabiti e portaombrelli vicino alla porta Nord (-1.75, 0.0, -4.62) -> inclinato di lato nel 2056 via ruin_transforms
	add_contact_shadow(self, Vector2(0.56, 0.56), 0.42, Vector3(-1.75, 0.004, -4.62))
	var rack_ip := _create_prop(self, Vector3(-1.75, 0.0, -4.62), InteractiveProp.Behavior.SWAY_TILT, "both")
	rack_ip.sound_kind = "cushion"
	rack_ip.bump_radius = 0.24
	rack_ip.paw_radius = 1.30
	_coat_rack_ip = rack_ip
	MeshKit.cyl(rack_ip.visual_root, 0.18, 0.22, 0.04, Vector3(0.0, 0.02, 0.0), dark_trim, Vector3.ZERO, 12)
	MeshKit.cyl(rack_ip.visual_root, 0.028, 0.034, 1.72, Vector3(0.0, 0.88, 0.0), walnut, Vector3.ZERO, 10)
	MeshKit.box(rack_ip.visual_root, Vector3(0.30, 0.62, 0.14), Vector3(0.06, 1.32, 0.04), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.26, 0.24), 0.94)), Vector3(0.0, 0.18, -0.06), false)
	_coat_rack_hat_node = MeshKit.cyl(rack_ip.visual_root, 0.16, 0.17, 0.03, Vector3(0.0, 1.76, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.22, 0.16), 0.92)), Vector3(0.08, 0.0, -0.10), 12, false)
	MeshKit.cyl(rack_ip.visual_root, 0.10, 0.09, 0.44, Vector3(0.28, 0.22, 0.06), brass, Vector3.ZERO, 10, false)
	_coat_rack_pin_node = MeshKit.build_key("brass", 0.72)
	_coat_rack_pin_node.name = "CoatRackBrassPin"
	_coat_rack_pin_node.position = Vector3(-1.38, 0.055, -4.34)
	_coat_rack_pin_node.visible = false
	add_child(_coat_rack_pin_node)

	# 3 Quadri extra sulle pareti Est e Ovest (tutti cablati automaticamente da _wire_default_room_props!)
	_add_painting(Vector3(hw - 0.07, 2.32, 1.25), -PI * 0.5, Vector2(1.18, 0.82), 1, 0.14)
	_add_painting(Vector3(hw - 0.07, 2.18, -2.25), -PI * 0.5, Vector2(0.76, 0.92), 3, -0.16)
	_add_painting(Vector3(-hw + 0.07, 2.62, -3.25), PI * 0.5, Vector2(0.84, 0.68), 2, 0.12)

	# --- 2056: Kit modulare low-poly in scenes/ruin_kit/ (travi, MultiMesh macerie, edera/muschio/radici, funghi ciano, pozzanghere, decal, nebbia porta) ---
	var ruin_kit_scene: PackedScene = load("res://scenes/ruin_kit/room1_ruin_kit.tscn") as PackedScene
	if ruin_kit_scene != null:
		_ruin_kit_2056 = ruin_kit_scene.instantiate() as Room1RuinKit
	else:
		_ruin_kit_2056 = Room1RuinKit.new()
	future_ruin_root.add_child(_ruin_kit_2056)
	_ruin_kit_2056.build_kit()

	# --- Oggetti leggeri spingibili, macchia cenere camino 2056 & gomitolo srotolabile (Ramo Fisico) ---
	ambient_interactables.add_stain_zone(Vector3(3.60, 0.0, -4.08), 0.74, "ash", Color(0.38, 0.40, 0.44, 0.72), "future", true)
	var yarn1_col := Color(0.68, 0.18, 0.20)
	_yarn_ball_node = Node3D.new()
	_yarn_ball_node.name = "RollableYarnBallR1"
	_yarn_ball_node.position = Vector3(-0.72, 0.118, 2.15)
	add_child(_yarn_ball_node)
	_yarn_ball_mat = StandardMaterial3D.new()
	_yarn_ball_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_yarn_ball_mat.albedo_texture = ProcTextures.yarn_ball_tex(yarn1_col, false)
	_yarn_ball_mat.normal_enabled = true
	_yarn_ball_mat.normal_texture = ProcTextures.yarn_ball_normal()
	_yarn_ball_mat.normal_scale = 0.85
	_yarn_ball_mat.roughness = 0.94
	_yarn_ball_mat.metallic = 0.0
	MeshKit.sphere(_yarn_ball_node, 0.118, Vector3.ZERO, _yarn_ball_mat, Vector3.ONE, false)
	_yarn_trail_root = Node3D.new()
	_yarn_trail_root.name = "YarnTrailRootR1"
	add_child(_yarn_trail_root)
	_yarn_trail_mat = StandardMaterial3D.new()
	_yarn_trail_mat.albedo_color = Color(0.72, 0.18, 0.20)
	_yarn_trail_mat.roughness = 0.95
	_yarn_trail_mat.metallic = 0.0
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
	_coat_rack_extra = LivedInKit.add_coat_rack(self, Vector3(-1.32, 0.0, -hd + 0.56), ageable_materials)
	LivedInKit.add_magazine_rack(self, Vector3(3.92, 0.0, 2.48), -0.58, ageable_materials)
	LivedInKit.add_gallery_wall(self, Vector3(-hw + 0.04, 2.48, 2.38), PI * 0.5, ageable_materials)

	_wire_default_room_props()

	# Signifier discreti sui soli oggetti attivi delle 4 fasi dell'enigma (si spengono a passo completato)
	_register_puzzle_signifier("window_ivy_pot", _pot_intact, Vector3(0.0, 0.38, 0.0), "past")
	_register_puzzle_signifier("water_bowl", _water_bowl_intact, Vector3(0.0, 0.24, 0.0), "past")
	_register_puzzle_signifier("ceiling_keys", _ceiling_keys_2056, Vector3(0.0, 0.18, 0.0), "future")
	_register_puzzle_signifier("mantel_clock", _mantel_clock_intact, Vector3(0.0, 0.42, 0.0), "past")
	_register_puzzle_signifier("chimney_keys_pickup", _chimney_keys_hearth, Vector3(0.0, 0.26, 0.0), "future")
	_register_puzzle_signifier("secret_den_enter", _secret_den_glow_2056, Vector3(0.0, 0.18, 0.34), "future")

	_build_parkour_islands_r1()
	_build_parlor_parkour_and_verticality(walnut, mahog, dark_trim, brass, terra)
	_register_room1_ruin_transforms()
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

	# 1. Pouf bordeaux mobile a 3 posizioni (PushableProp, persistente tra 1956 e 2056)
	#    A = centro tappeto (default), B = libreria sinistra/busto, C = vicino al camino/destra
	_pouf_pushable = PushableProp.new()
	_pouf_pushable.name = "MovableBurgundyPouf"
	_pouf_pushable.prop_id = "r1_pouf"
	_pouf_pushable.snap_positions = [
		Vector3(1.42, 0.0, 0.42),
		Vector3(-4.58, 0.0, 0.25),
		Vector3(2.85, 0.0, -3.15),
	]
	_pouf_pushable.footprint_w = 0.86
	_pouf_pushable.footprint_d = 0.86
	_pouf_pushable.top_y = 0.42
	_pouf_pushable.solid_max_y = 0.34
	_pouf_pushable.interact_radius = 1.65
	_pouf_pushable.era_mode = "past"
	_pouf_pushable.set_index_immediate(0)
	_pouf_pushable.position_index_changed.connect(func(_pid: String, new_idx: int) -> void:
		GameState.set_pouf_pos_idx(new_idx)
	)
	add_child(_pouf_pushable)
	register_pushable(_pouf_pushable)
	_pouf_past_mesh = CraftedMeshes.build_asset("pouf_tufted", ageable_materials)
	_pouf_pushable.add_child(_pouf_past_mesh)
	_pouf_future_mesh = CraftedMeshes.build_asset("pouf_tufted", ageable_materials)
	_pouf_future_mesh.rotation = Vector3(0.03, 0.16, -0.02)
	_pouf_future_mesh.visible = false
	_pouf_pushable.add_child(_pouf_future_mesh)
	add_contact_shadow(_pouf_pushable, Vector2(0.98, 0.96), 0.44, Vector3(0.0, 0.004, 0.0))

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
	_suit_top_56 = suit_top_56
	var suit_top_56f := CraftedMeshes.build_asset("vintage_suitcase", ageable_materials)
	suit_top_56f.position = Vector3(-3.95, 0.238, 0.95)
	suit_top_56f.rotation = Vector3(0.03, 0.28, -0.04)
	suit_top_56f.scale = Vector3(0.86, 0.88, 0.84)
	future_ruin_root.add_child(suit_top_56f)

	# 3. Poggiapiedi rettangolare basso raccolto davanti al divano (2.68, 0.0, 1.88), top_y = 0.24
	#    Nel 2056 l'intero sgabello esistente si ribalta su un fianco tramite RuinTransforms (nessuna rimodellazione!)
	var stool_sh := add_contact_shadow(self, Vector2(0.86, 0.64), 0.38, Vector3(2.68, 0.008, 1.88))
	if stool_sh != null:
		stool_sh.rotation.y = -0.18
	_bottom_right_stool_root = Node3D.new()
	_bottom_right_stool_root.name = "BottomRightFootstool"
	_bottom_right_stool_root.position = Vector3(2.68, 0.0, 1.88)
	_bottom_right_stool_root.rotation.y = -0.18
	add_child(_bottom_right_stool_root)
	var fs_walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.265, 0.19), 0.78))
	var fs_cream := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.80), 0.95, 0.0, ProcTextures.fabric_weave(Color(0.56, 0.48, 0.38))), Color(0.56, 0.65, 0.78), 0.04, Color(0.18, 0.20, 0.24))
	fs_cream.normal_enabled = true
	fs_cream.normal_texture = ProcTextures.velvet_normal()
	fs_cream.normal_scale = 0.30
	fs_cream.metallic_specular = 0.04
	MeshKit.box(_bottom_right_stool_root, Vector3(0.68, 0.055, 0.46), Vector3(0.0, 0.135, 0.0), fs_walnut)
	for fs_x in [-0.27, 0.27]:
		for fs_z in [-0.17, 0.17]:
			MeshKit.cyl(_bottom_right_stool_root, 0.026, 0.020, 0.125, Vector3(fs_x, 0.062, fs_z), fs_walnut, Vector3.ZERO, 8)
	var cush_ip := _create_prop(_bottom_right_stool_root, Vector3(0.0, 0.16, 0.0), InteractiveProp.Behavior.SOFT_CAT, "both")
	cush_ip.sound_kind = "cushion"
	cush_ip.shard_color = Color(0.74, 0.68, 0.58)
	MeshKit.box(cush_ip.visual_root, Vector3(0.66, 0.08, 0.44), Vector3(0.0, 0.04, 0.0), fs_cream, Vector3.ZERO, false)


func _register_room1_ruin_transforms() -> void:
	_ruin_transforms = RuinTransforms.new()

	# 1) Anta sinistra della doppia porta socchiusa e leggermente fuori asse (solo se la porta non e' gia' sbloccata)
	var left_leaf: Node3D = exit_door_rig.get("left_pivot") as Node3D
	if left_leaf != null:
		_ruin_transforms.register_offset(
			"left_door_leaf",
			left_leaf,
			Vector3(0.014, -0.012, 0.025),
			Vector3(0.016, -0.56, -0.028),
			func() -> bool: return not _door_is_unlocked_cache
		)

	# 2) Attaccapanni inclinato appoggiato di lato al muro (entrambi i montanti si inclinano coerentemente)
	if _coat_rack_ip != null:
		_ruin_transforms.register_node(
			"coat_rack",
			_coat_rack_ip,
			Vector3(-1.98, 0.03, -4.64),
			Vector3(0.04, 0.10, 0.36)
		)
	if _coat_rack_extra != null:
		_ruin_transforms.register_node(
			"coat_rack_extra",
			_coat_rack_extra,
			Vector3(-1.62, 0.02, -4.64),
			Vector3(0.03, 0.08, 0.32)
		)

	# 3) Busto caduto a terra dal tavolino sinistro (accanto alle valigie, proprio come nel target 2056)
	if _side_table_bust != null:
		_ruin_transforms.register_node(
			"side_table_bust",
			_side_table_bust,
			Vector3(-3.36, 0.12, 1.08),
			Vector3(0.14, 0.88, 1.50),
			Vector3.ONE * 0.78
		)

	# 4) Quadro sopra/accanto al camino appeso vistosamente storto
	if not paintings.is_empty():
		var fp_painting: Node3D = paintings[0].get("root") as Node3D
		if fp_painting != null:
			_ruin_transforms.register_offset(
				"fireplace_painting",
				fp_painting,
				Vector3(0.04, -0.07, 0.006),
				Vector3(0.0, 0.0, 0.27)
			)

	# 5) Sgabello in basso a destra ribaltato su un fianco
	if _bottom_right_stool_root != null:
		_ruin_transforms.register_node(
			"bottom_right_stool",
			_bottom_right_stool_root,
			Vector3(2.60, 0.25, 2.02),
			Vector3(0.14, -0.44, 1.52)
		)

	# 6) Alcuni libri della libreria spostati a terra in piccoli mucchi ordinati
	var book_piles := [
		[Vector3(-4.72, 0.05, -1.62), Vector3(0.06, 0.42, 1.54)],
		[Vector3(-4.48, 0.05, -1.16), Vector3(-0.08, -0.58, 1.52)],
		[Vector3(-4.52, 0.16, -1.18), Vector3(0.04, 0.22, 1.56)],
		[Vector3(-4.66, 0.05, -0.68), Vector3(0.10, 1.15, 1.50)],
		[Vector3(-4.92, 0.05, -0.94), Vector3(-0.06, -0.25, 1.54)],
	]
	for bi in range(mini(_bookcase_ruin_books.size(), book_piles.size())):
		var b_node: Node3D = _bookcase_ruin_books[bi]
		var spec: Array = book_piles[bi] as Array
		_ruin_transforms.register_node(
			"bookcase_books_%d" % bi,
			b_node,
			spec[0] as Vector3,
			spec[1] as Vector3
		)

	# 7) Una tazzina rovesciata sul fianco sul tavolino (solo se non rotta dal giocatore)
	if _coffee_cup_0 != null:
		_ruin_transforms.register_node(
			"coffee_table_cup",
			_coffee_cup_0,
			Vector3(3.30, 0.486, 1.02),
			Vector3(0.14, 0.56, 1.48),
			Vector3.ONE,
			func() -> bool: return _coffee_cup_0 != null and is_instance_valid(_coffee_cup_0) and not _coffee_cup_0._broken
		)


func verify_ruin_transforms_restored() -> Dictionary:
	return _ruin_transforms.verify_restored(0.002)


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


func _build_antique_key_bunch() -> Node3D:
	var root := Node3D.new()
	var brass_ring := MeshKit.mat(Color(0.86, 0.68, 0.26), 0.30, 0.82)
	MeshKit.cyl(root, 0.055, 0.055, 0.014, Vector3(0.0, 0.06, 0.0), brass_ring, Vector3(PI * 0.5, 0.0, 0.0), 12, false)
	var k1 := MeshKit.build_key("brass", 1.18)
	k1.position = Vector3(-0.025, -0.02, 0.0)
	k1.rotation = Vector3(0.18, 0.12, 0.28)
	root.add_child(k1)
	var k2 := MeshKit.build_key("brass", 1.04)
	k2.position = Vector3(0.032, -0.03, 0.018)
	k2.rotation = Vector3(-0.14, -0.45, -0.24)
	root.add_child(k2)
	# Lieve alone dorato morbido per leggibilità immediata (no_outline, unshaded)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.98, 0.82, 0.38, 0.24)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var halo := MeshKit.sphere(root, 0.22, Vector3(0.0, -0.01, 0.0), halo_mat, Vector3.ONE, false)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.set_meta(&"no_outline", true)
	return root


func _build_mantel_clock(walnut: Material, brass: Material, iron: Material) -> Node3D:
	var root := Node3D.new()
	var face_mat := MeshKit.mat(Color(0.90, 0.86, 0.76), 0.88)
	# Base sagomata + corpo ad arco in noce e ottone
	MeshKit.box(root, Vector3(0.42, 0.06, 0.20), Vector3(0.0, 0.03, 0.0), walnut)
	MeshKit.box(root, Vector3(0.32, 0.26, 0.16), Vector3(0.0, 0.18, 0.0), walnut)
	MeshKit.cyl(root, 0.14, 0.14, 0.16, Vector3(0.0, 0.29, 0.0), walnut, Vector3(PI * 0.5, 0.0, 0.0), 14)
	# Quadrante crema + cornice in ottone + lancette
	MeshKit.cyl(root, 0.105, 0.105, 0.022, Vector3(0.0, 0.24, 0.082), brass, Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.cyl(root, 0.090, 0.090, 0.026, Vector3(0.0, 0.24, 0.084), face_mat, Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.box(root, Vector3(0.012, 0.065, 0.012), Vector3(0.0, 0.265, 0.098), iron, Vector3(0.0, 0.0, -0.35), false)
	MeshKit.box(root, Vector3(0.012, 0.048, 0.012), Vector3(0.018, 0.24, 0.098), iron, Vector3(0.0, 0.0, 1.15), false)
	# Piedini e pinnacoli in ottone
	for sx in [-0.17, 0.17]:
		MeshKit.sphere(root, 0.024, Vector3(sx, 0.016, 0.07), brass, Vector3.ONE, false)
		MeshKit.sphere(root, 0.022, Vector3(sx * 0.85, 0.32, 0.0), brass, Vector3.ONE, false)
	return root


func _build_organic_vine_2056(root: Node3D) -> void:
	# FASE 2 (2056): Massiccio albero/edera rampicante che esplode dalla fessura accanto al termosifone (-2.75, 0.0, -4.15)
	# e sale fino alle travi crollate del soffitto (y = 3.65), fedele a docs/gameplay_stanza1_2056_nyx.jpg!
	var bark := BotanyKit.get_bark_material(false)
	var bark_moss := BotanyKit.get_bark_material(true)
	_vine_ledge_highlight_mat = BotanyKit._get_bracket_gill_mat()
	var beam_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.22, 0.18), 0.94))
	var base := Vector3(-2.75, 0.0, -4.15)

	# 1. Base radicata nella fessura sul parquet con radici nodose che si estendono verso il centro e il termosifone
	BotanyKit.create_moss_patch(root, base + Vector3(0.0, 0.016, 0.04), Vector3.ZERO, Vector2(1.05, 0.92), true)
	BotanyKit.create_moss_patch(root, base + Vector3(0.45, 0.014, 0.28), Vector3(0.0, 0.5, 0.0), Vector2(0.72, 0.64), true)
	var root_paths: Array = [
		[base + Vector3(-0.04, 0.16, 0.02), base + Vector3(-0.34, 0.06, 0.26), base + Vector3(-0.68, 0.022, 0.56), base + Vector3(-0.98, 0.010, 0.80)],
		[base + Vector3(0.06, 0.16, 0.04), base + Vector3(0.36, 0.065, 0.30), base + Vector3(0.72, 0.024, 0.54), base + Vector3(1.04, 0.010, 0.72)],
		[base + Vector3(0.00, 0.14, 0.08), base + Vector3(-0.06, 0.055, 0.42), base + Vector3(0.08, 0.020, 0.76), base + Vector3(0.18, 0.010, 1.04)],
		[base + Vector3(-0.08, 0.12, -0.04), base + Vector3(-0.46, 0.045, -0.18), base + Vector3(-0.84, 0.016, -0.32)],
	]
	for ri in range(root_paths.size()):
		var rp: Array[Vector3] = []
		for pt in (root_paths[ri] as Array):
			rp.append(pt as Vector3)
		BotanyKit.add_tapered_branch(root, rp, 0.095 - float(ri) * 0.01, 0.014, bark if ri % 2 == 0 else bark_moss, 8, 1.45)
	BotanyKit.create_mushroom_cluster(root, base + Vector3(0.36, 0.0, 0.22), 0.76, false)

	# 2. Tre grossi tronchi contorti e intrecciati che salgono verticalmente fino al soffitto (y = 0.0 -> 3.68)
	var trunk_a: Array[Vector3] = [
		base + Vector3(-0.06, 0.0, 0.02),
		base + Vector3(0.10, 0.58, 0.06),
		base + Vector3(-0.08, 1.18, 0.04),
		base + Vector3(0.09, 1.82, 0.02),
		base + Vector3(-0.07, 2.46, -0.02),
		base + Vector3(0.05, 3.06, -0.06),
		base + Vector3(-0.18, 3.62, -0.22),
	]
	var trunk_b: Array[Vector3] = [
		base + Vector3(0.08, 0.0, -0.04),
		base + Vector3(-0.09, 0.62, -0.02),
		base + Vector3(0.11, 1.24, 0.06),
		base + Vector3(-0.08, 1.88, 0.04),
		base + Vector3(0.10, 2.52, -0.02),
		base + Vector3(-0.04, 3.12, 0.04),
		base + Vector3(0.42, 3.66, -0.18),
	]
	var trunk_c: Array[Vector3] = [
		base + Vector3(0.0, 0.0, 0.08),
		base + Vector3(-0.04, 0.74, 0.12),
		base + Vector3(0.06, 1.50, 0.10),
		base + Vector3(-0.06, 2.26, 0.08),
		base + Vector3(0.08, 2.98, 0.08),
		base + Vector3(0.16, 3.52, 0.16),
	]
	BotanyKit.add_tapered_branch(root, trunk_a, 0.145, 0.048, bark, 9, 1.55)
	BotanyKit.add_tapered_branch(root, trunk_b, 0.122, 0.040, bark_moss, 8, 1.48)
	BotanyKit.add_tapered_branch(root, trunk_c, 0.092, 0.028, bark, 7, 1.35)

	# 3. Travi lignee crollate del soffitto sopra l'edera (dove sono incastrate le chiavi antiche!)
	MeshKit.box(root, Vector3(2.35, 0.16, 0.18), Vector3(-2.78, 3.44, -4.18), beam_wood, Vector3(0.08, 0.22, -0.16))
	MeshKit.box(root, Vector3(1.92, 0.14, 0.16), Vector3(-2.22, 3.58, -3.72), beam_wood, Vector3(-0.12, -0.34, 0.20))
	MeshKit.box(root, Vector3(1.45, 0.12, 0.15), Vector3(-3.36, 3.26, -4.46), beam_wood, Vector3(0.14, 0.42, -0.24))

	# Rami superiori avvolti attorno alle travi e verso la finestra NW
	var upper_b1: Array[Vector3] = [
		base + Vector3(0.05, 3.06, -0.06),
		Vector3(-2.15, 3.38, -3.90),
		Vector3(-1.45, 3.56, -3.65),
	]
	var upper_b2: Array[Vector3] = [
		base + Vector3(-0.07, 2.46, -0.02),
		Vector3(-3.35, 2.95, -4.55),
		Vector3(-4.25, 3.30, -4.85),
	]
	BotanyKit.add_tapered_branch(root, upper_b1, 0.068, 0.016, bark, 7, 1.0)
	BotanyKit.add_tapered_branch(root, upper_b2, 0.062, 0.014, bark_moss, 7, 1.0)

	# 4. Ricche chiome fogliari d'edera lungo il tronco e intorno alle travi crollate
	var canopy_nodes: Array[Dictionary] = [
		{"pos": base + Vector3(0.14, 0.65, 0.12), "dir": Vector3(0.4, 0.5, 0.7), "c": 8, "s": 0.90},
		{"pos": base + Vector3(-0.16, 1.25, 0.10), "dir": Vector3(-0.4, 0.5, 0.7), "c": 9, "s": 0.95},
		{"pos": base + Vector3(0.18, 1.92, 0.12), "dir": Vector3(0.5, 0.5, 0.6), "c": 9, "s": 0.98},
		{"pos": base + Vector3(-0.16, 2.55, 0.08), "dir": Vector3(-0.4, 0.6, 0.6), "c": 10, "s": 1.04},
		{"pos": base + Vector3(0.08, 3.18, 0.06), "dir": Vector3(0.2, 0.7, 0.6), "c": 12, "s": 1.12},
		{"pos": Vector3(-2.15, 3.44, -3.86), "dir": Vector3(0.5, 0.4, 0.7), "c": 10, "s": 1.06},
		{"pos": Vector3(-3.36, 3.22, -4.42), "dir": Vector3(-0.4, 0.5, 0.7), "c": 10, "s": 1.02},
		{"pos": Vector3(-4.15, 3.30, -4.78), "dir": Vector3(-0.2, 0.4, 0.8), "c": 8, "s": 0.92},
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
			ci * 17 + 9
		)

	# 5. Tralci pendenti d'edera dalle travi superiori + foglie secche alla base
	var hang_1: Array[Vector3] = [Vector3(-2.18, 3.42, -3.72), Vector3(-2.14, 2.86, -3.68), Vector3(-2.18, 2.34, -3.66)]
	var hang_2: Array[Vector3] = [Vector3(-3.32, 3.24, -4.28), Vector3(-3.26, 2.66, -4.22), Vector3(-3.30, 2.12, -4.18)]
	BotanyKit.create_ivy_tendril(root, hang_1, 0.018, 0.006, 6, "future", 205)
	BotanyKit.create_ivy_tendril(root, hang_2, 0.018, 0.006, 6, "future", 206)
	BotanyKit.create_fallen_leaves(root, base + Vector3(0.18, 0.0, 0.36), 12, 1.05, "dry", 315)


func get_static_platforms() -> Array[Dictionary]:
	return [
		# Percorso Fase 1 (Sol 1956): Termosifone -> Davanzale finestra NW + Bastone tende
		{"x": -3.65, "z": -4.84, "w": 1.48, "d": 0.68, "top_y": 0.84},
		{"x": -3.65, "z": -4.90, "w": 1.98, "d": 0.72, "top_y": 1.64},
		{"x": -3.65, "z": -4.88, "w": 2.10, "d": 0.44, "top_y": 3.78},
		# Architrave doppia porta + Mensolina nicchia quadro camino
		{"x": 0.0, "z": -4.90, "w": 1.78, "d": 0.46, "top_y": 2.66},
		{"x": 1.75, "z": -4.86, "w": 1.08, "d": 0.44, "top_y": 2.18},
		# Percorso Fase 3 (Sol 1956): Mobiletto basso -> Cesta legna -> Mensola del camino
		{"x": 1.55, "z": -4.65, "w": 0.86, "d": 0.64, "top_y": 0.55},
		{"x": 2.45, "z": -4.35, "w": 0.78, "d": 0.68, "top_y": 0.98},
		{"x": 3.60, "z": -4.78, "w": 2.58, "d": 0.90, "top_y": 1.72},
		# Arredi e isole parkour esistenti
		{"x": -5.82, "z": -1.42, "w": 0.96, "d": 2.30, "top_y": 2.04},
		{"x": -5.45, "z": -0.18, "w": 0.98, "d": 0.94, "top_y": 0.56},
		{"x": CHEST_POS.x, "z": CHEST_POS.z, "w": 0.84, "d": 1.32, "top_y": 0.72},
		{"x": 3.18, "z": 1.25, "w": 0.80, "d": 1.36, "top_y": 0.42},
		{"x": 4.65, "z": 1.25, "w": 0.96, "d": 2.20, "top_y": 0.50},
		{"x": -0.35, "z": -1.85, "w": 0.86, "d": 0.86, "top_y": 0.42},
		{"x": -3.95, "z": 0.95, "w": 0.92, "d": 0.70, "top_y": 0.46},
		{"x": 1.32, "z": -1.96, "w": 0.74, "d": 0.54, "top_y": 0.24},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _pouf_pushable != null:
		list.append(_pouf_pushable.get_platform_dict())
	if cat_id == "nyx":
		list.append({"x": 0.28, "z": -1.02, "w": 0.68, "d": 1.48, "top_y": 0.18})
		if bool(state.get("has_planted_ivy", false)):
			list.append({"x": -2.95, "z": -4.18, "w": 1.45, "d": 0.95, "top_y": 3.22})
	list.append_array(get_open_drawer_platforms())
	return list


func get_solid_colliders(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var fp_open_for_nyx: bool = (cat_id == "nyx") and bool(state.get("fireplace_mechanism_unlocked", false))
	var fp_z: float = -5.02 if fp_open_for_nyx else -4.85
	var fp_d: float = 0.54 if fp_open_for_nyx else 0.92
	var solids: Array[Dictionary] = [
		{"x": -5.82, "z": -1.42, "w": 0.86, "d": 2.24, "max_y": 1.88},
		{"x": -5.45, "z": -0.18, "w": 0.88, "d": 0.84, "max_y": 0.44},
		{"x": CHEST_POS.x, "z": CHEST_POS.z, "w": 0.76, "d": 1.24, "max_y": 0.60},
		{"x": 3.6, "z": fp_z, "w": 2.40, "d": fp_d, "max_y": 1.65},
		{"x": 4.72, "z": 1.25, "w": 1.06, "d": 2.38, "max_y": 0.42},
		{"x": 3.18, "z": 1.25, "w": 0.72, "d": 1.28, "max_y": 0.34},
		{"x": -0.35, "z": -1.85, "w": 0.78, "d": 0.78, "max_y": 0.34},
		{"x": -3.95, "z": 0.95, "w": 0.82, "d": 0.60, "max_y": 0.38},
	]
	if _pouf_pushable != null:
		solids.append(_pouf_pushable.get_solid_dict())
	return solids


func is_cat_at_open_exit(pos: Vector3, state: Dictionary) -> bool:
	if not bool(state.get("door_unlocked", false)):
		return false
	if Vector2(pos.x - 3.60, pos.z - (-4.38)).length() < 1.55:
		return true
	return super.is_cat_at_open_exit(pos, state)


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
	_door_is_unlocked_cache = bool(state.get("door_unlocked", false))
	_ruin_transforms.apply(not is_past)
	if _ruin_kit_2056 != null:
		_ruin_kit_2056.update_kit(_door_is_unlocked_cache, not is_past, elapsed)
	var wall_era_flag: int = 0 if is_past else 1
	if wall_era_flag != _last_wall_tex_is_future:
		_last_wall_tex_is_future = wall_era_flag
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

	var pot_pushed: bool = bool(state.get("pot_pushed", false))
	var bowl_tipped: bool = bool(state.get("water_bowl_tipped", false))
	var ivy_planted: bool = bool(state.get("has_planted_ivy", false))
	var keys_fallen: bool = bool(state.get("keys_fallen_in_chimney", false))
	var mech_unlocked: bool = bool(state.get("fireplace_mechanism_unlocked", false))
	var has_keys: bool = bool(state.get("has_chimney_keys", false))

	if not _state_initialized:
		_state_initialized = true
		_prev_pot_pushed = pot_pushed
		_prev_bowl_tipped = bowl_tipped
		_prev_keys_fallen = keys_fallen
		_prev_mech_unlocked = mech_unlocked
		_pot_intact.position = POT_START_POS
		_pot_intact.rotation = Vector3.ZERO
		_pot_intact.visible = not pot_pushed
		_pot_broken.visible = pot_pushed
		_water_bowl_intact.position = WATER_BOWL_POS
		_water_bowl_intact.rotation = Vector3.ZERO
		_water_bowl_intact.visible = not bowl_tipped
		_water_bowl_tipped.visible = bowl_tipped
		_water_puddle_fissure.visible = bowl_tipped
		_mantel_clock_intact.position = MANTEL_CLOCK_POS
		_mantel_clock_intact.rotation = Vector3.ZERO
		_mantel_clock_intact.visible = not mech_unlocked
		_mantel_clock_fallen.visible = mech_unlocked
		_hearth_jam_wedge.visible = mech_unlocked
		_hearth_spring_plate.position.x = 0.24 if mech_unlocked else 0.0
	else:
		if pot_pushed and not _prev_pot_pushed:
			_start_pot_fall_anim()
		elif not pot_pushed and _prev_pot_pushed:
			if _pot_tween != null and _pot_tween.is_valid():
				_pot_tween.kill()
			_pot_falling = false
			_pot_intact.position = POT_START_POS
			_pot_intact.rotation = Vector3.ZERO
			_pot_intact.visible = true
			_pot_broken.visible = false
		_prev_pot_pushed = pot_pushed

		if bowl_tipped and not _prev_bowl_tipped:
			_start_water_bowl_tip_anim()
		elif not bowl_tipped and _prev_bowl_tipped:
			if _bowl_tween != null and _bowl_tween.is_valid():
				_bowl_tween.kill()
			_bowl_tipping = false
			_water_bowl_intact.position = WATER_BOWL_POS
			_water_bowl_intact.rotation = Vector3.ZERO
			_water_bowl_intact.visible = true
			_water_bowl_tipped.visible = false
			_water_puddle_fissure.visible = false
		_prev_bowl_tipped = bowl_tipped

		if keys_fallen and not _prev_keys_fallen:
			_start_keys_fall_anim()
		elif not keys_fallen and _prev_keys_fallen:
			if _keys_tween != null and _keys_tween.is_valid():
				_keys_tween.kill()
			_keys_falling = false
			_ceiling_keys_2056.position = CEILING_KEYS_POS
			_ceiling_keys_2056.rotation = Vector3.ZERO
		_prev_keys_fallen = keys_fallen

		if mech_unlocked and not _prev_mech_unlocked:
			_start_clock_fall_anim()
		elif not mech_unlocked and _prev_mech_unlocked:
			if _clock_tween != null and _clock_tween.is_valid():
				_clock_tween.kill()
			_clock_falling = false
			_mantel_clock_intact.position = MANTEL_CLOCK_POS
			_mantel_clock_intact.rotation = Vector3.ZERO
			_mantel_clock_intact.visible = true
			_mantel_clock_fallen.visible = false
			_hearth_jam_wedge.visible = false
			_hearth_spring_plate.position.x = 0.0
		_prev_mech_unlocked = mech_unlocked

	# Fase 1: vasetto + ciotola d'acqua
	if not _pot_falling:
		_pot_intact.visible = is_past and (not pot_pushed)
		_pot_broken.visible = pot_pushed and is_past
	if not _bowl_tipping:
		_water_bowl_intact.visible = is_past and (not bowl_tipped)
		_water_bowl_tipped.visible = is_past and bowl_tipped
		_water_puddle_fissure.visible = is_past and bowl_tipped

	# Fase 2: CAUSA-EFFETTO RIGOROSA — l'edera gigante 2056 esiste SOLO se has_planted_ivy == true!
	var show_vine: bool = (not is_past) and ivy_planted
	if not ivy_planted:
		_vine_grow_played = false
	elif show_vine and not _vine_grow_played and not bool(feedback.get("capture_native", false)):
		_vine_grow_played = true
		AudioEngine.play_vine_grow()
	_vine_2056.visible = show_vine

	# Chiavi appese in cima all'edera (2056) e chiavi cadute nel focolare spento
	if not _keys_falling:
		_ceiling_keys_2056.visible = (not is_past) and ivy_planted and (not keys_fallen)
		_ceiling_keys_2056.position = CEILING_KEYS_POS + Vector3(0.0, 0.04 * sin(elapsed * 2.6), 0.0)
		_ceiling_keys_2056.rotation.y = elapsed * 1.15
	else:
		_ceiling_keys_2056.visible = not is_past

	_chimney_keys_hearth.visible = (not is_past) and keys_fallen and (not _keys_falling) and (not has_keys)
	_chimney_keys_hearth.position = HEARTH_KEYS_POS + Vector3(0.0, 0.03 * sin(elapsed * 3.1), 0.0)
	_chimney_keys_hearth.rotation.y = -elapsed * 1.3

	# Fase 3: orologio da mensola + piastra a molla + cuneo/gomitolo
	if not _clock_falling:
		_mantel_clock_intact.visible = not mech_unlocked
		_mantel_clock_fallen.visible = mech_unlocked
		_hearth_jam_wedge.visible = mech_unlocked
		var plate_target_x: float = 0.24 if mech_unlocked else 0.0
		_hearth_spring_plate.position.x = move_toward(_hearth_spring_plate.position.x, plate_target_x, dt * 1.8)

	# Fase 4: botola interna crollata del camino (Tana Segreta nel 2056 quando mech_unlocked == true)
	var hatch_open_2056: bool = (not is_past) and mech_unlocked
	var target_hatch_rx: float = 1.28 if hatch_open_2056 else 0.0
	_secret_trapdoor_2056.rotation.x = move_toward(_secret_trapdoor_2056.rotation.x, target_hatch_rx, dt * 3.2)
	_secret_trapdoor_2056.visible = not is_past
	_secret_den_glow_2056.visible = hatch_open_2056

	# Baule antico sul lato Ovest (convergenza: lucchetto + fermo laterale arrugginito -> Chiave Studio + Vinile!)
	_statue_top.visible = true
	_statue_fallen.visible = false
	var padlock_unlocked: bool = bool(state.get("trunk_padlock_unlocked", false)) or bool(state.get("parlor_chest_unlocked", false))
	var latch_broken: bool = bool(state.get("trunk_latch_broken", false))
	var trunk_open: bool = bool(state.get("trunk_opened", false)) or (padlock_unlocked and latch_broken)
	var exit_key_taken: bool = bool(state.get("studio_exit_key_taken", false))
	var vinyl_taken: bool = bool(state.get("parlor_vinyl_taken", false))
	if trunk_open and not _prev_trunk_opened:
		_prev_trunk_opened = true
		if not bool(feedback.get("capture_native", false)):
			AudioEngine.play_chest_creak()
	elif not trunk_open:
		_prev_trunk_opened = false
	_chest_padlock.visible = not padlock_unlocked
	_padlock_broken.visible = padlock_unlocked
	_chest_open_t = move_toward(_chest_open_t, 1.0 if trunk_open else 0.0, dt * 3.0)
	_chest_lid_pivot.rotation.x = lerpf(0.0, -1.16, _chest_open_t)
	_door_key_world.visible = false
	if _studio_exit_key_node != null:
		var show_exit_k: bool = trunk_open and (not exit_key_taken)
		_studio_exit_key_node.visible = show_exit_k
		if show_exit_k:
			_studio_exit_key_node.position = Vector3(CHEST_POS.x, 0.72 + 0.035 * sin(elapsed * 3.0), CHEST_POS.z + 0.14)
			_studio_exit_key_node.rotation.y = elapsed * 1.4
	if _studio_exit_key_glint != null:
		var skg: bool = _studio_exit_key_node != null and _studio_exit_key_node.visible
		_studio_exit_key_glint.visible = skg
		_studio_exit_key_glint.emitting = skg
	if _chest_vinyl_world != null:
		_chest_vinyl_world.visible = trunk_open and (not vinyl_taken)
		if _chest_vinyl_world.visible:
			_chest_vinyl_world.position = Vector3(CHEST_POS.x, 0.68 + 0.03 * sin(elapsed * 2.6), CHEST_POS.z - 0.18)
			_chest_vinyl_world.rotation.y = elapsed * 1.1
	if _keys_glint_ceiling != null:
		var kgc_on: bool = _ceiling_keys_2056.visible
		_keys_glint_ceiling.visible = kgc_on
		_keys_glint_ceiling.emitting = kgc_on
	if _keys_glint_hearth != null:
		var kgh_on: bool = _chimney_keys_hearth.visible
		_keys_glint_hearth.visible = kgh_on
		_keys_glint_hearth.emitting = kgh_on
	if _ivy_spore_aura != null:
		var isa_on: bool = _vine_2056.visible
		_ivy_spore_aura.visible = isa_on
		_ivy_spore_aura.emitting = isa_on
	if _den_spore_aura != null:
		var dsa_on: bool = _secret_den_glow_2056.visible
		_den_spore_aura.visible = dsa_on
		_den_spore_aura.emitting = dsa_on
	if _chest_glint != null:
		var cg_on: bool = _chest_vinyl_world != null and _chest_vinyl_world.visible
		_chest_glint.visible = cg_on
		_chest_glint.emitting = cg_on

	# Verticalita' Salotto: tende strappate nel 2056, vaso/chiavetta libreria, nicchia quadro & trave crollata 2056
	if _curtain_torn_left_2056 != null:
		_curtain_torn_left_2056.visible = (not is_past) and bool(state.get("curtain_torn_left", false))
	if _curtain_torn_right_2056 != null:
		_curtain_torn_right_2056.visible = (not is_past) and bool(state.get("curtain_torn_right", false))
	var pot_bc_moved: bool = bool(state.get("bookcase_pot_moved", false))
	if pot_bc_moved and not _prev_bookcase_pot_moved:
		_prev_bookcase_pot_moved = true
		AudioEngine.play_pot_shatter()
		_spawn_impact_burst(Vector3(-4.95, 0.12, -1.92), Color(0.62, 0.34, 0.20), Color(0.32, 0.38, 0.24, 0.8), 14, 1.8)
	elif not pot_bc_moved:
		_prev_bookcase_pot_moved = false
	if _bookcase_pot_intact != null:
		_bookcase_pot_intact.visible = not pot_bc_moved
	if _bookcase_pot_fallen != null:
		_bookcase_pot_fallen.visible = pot_bc_moved
	if _winding_key_1956 != null:
		_winding_key_1956.visible = is_past and not bool(state.get("winding_key_taken", false))
		if _winding_key_1956.visible:
			_winding_key_1956.rotation.y = elapsed * 1.25
	if _high_letter_2056 != null:
		_high_letter_2056.visible = (not is_past) and not bool(state.get("r1_high_letter_found", false))
	if _beam_slope_2056 != null:
		_beam_slope_2056.visible = not is_past
	var niche_dropped: bool = bool(state.get("niche_painting_dropped", false))
	if niche_dropped and not _prev_niche_dropped:
		_prev_niche_dropped = true
		AudioEngine.play_book_thud()
	elif not niche_dropped:
		_prev_niche_dropped = false
	var clock_wound: bool = bool(state.get("clock_wound", false))
	if clock_wound and not _prev_clock_wound:
		_prev_clock_wound = true
		if not bool(feedback.get("capture_native", false)):
			_trigger_clock_chime_anim()
	elif not clock_wound:
		_prev_clock_wound = false
	if not paintings.is_empty():
		var fp_paint: Node3D = paintings[0].get("root") as Node3D
		if fp_paint != null:
			fp_paint.visible = not niche_dropped
			if not niche_dropped and is_past and clock_wound:
				fp_paint.rotation.z = lerpf(fp_paint.rotation.z, 0.24, clampf(dt * 8.0, 0.0, 1.0))
	if _niche_recess_mesh != null:
		_niche_recess_mesh.visible = niche_dropped
	if _niche_brass_key_node != null:
		_niche_brass_key_node.visible = niche_dropped and not bool(state.get("niche_brass_key_taken", false))
		if _niche_brass_key_node.visible:
			_niche_brass_key_node.rotation.y = elapsed * 1.2

	# --- PUZZLE-BOX STANZA 1: Ramo Vapore, Gomitolo + Chiavetta, Servito da Te' ---
	var suit_scratched: bool = bool(state.get("suitcase_scratched", false))
	var valve_taken: bool = bool(state.get("radiator_valve_taken", false))
	var valve_mounted: bool = bool(state.get("radiator_valve_mounted", false))
	var rad_on: bool = bool(state.get("radiator_on", false))
	var cal_steamed: bool = bool(state.get("calendar_steamed", false))
	var cab_scratched: bool = bool(state.get("door_cabinet_scratched", false))
	var cal_niche_done: bool = bool(state.get("calendar_niche_scratched", false))
	if rad_on and not _prev_radiator_on:
		_prev_radiator_on = true
		if not bool(feedback.get("capture_native", false)):
			_spawn_dust_puff(Vector3(-3.15, 0.85, -4.85), Color(0.92, 0.90, 0.86, 0.36), 10, 2.2)
	elif not rad_on:
		_prev_radiator_on = false
	if _suit_top_56 != null:
		var target_suit_rot: Vector3 = Vector3(0.06, -0.34, -0.14) if suit_scratched else Vector3(0.0, -0.16, 0.0)
		_suit_top_56.rotation = _suit_top_56.rotation.lerp(target_suit_rot, clampf(dt * 8.0, 0.0, 1.0))
	if _suitcase_scratch != null:
		_suitcase_scratch.is_scratched = suit_scratched
	if _radiator_valve_node != null:
		var show_valve_drop: bool = is_past and suit_scratched and (not valve_taken)
		_radiator_valve_node.visible = show_valve_drop
		if show_valve_drop:
			_radiator_valve_node.rotation.y = elapsed * 1.4
	if _radiator_valve_glint != null:
		var rvg: bool = _radiator_valve_node != null and _radiator_valve_node.visible
		_radiator_valve_glint.visible = rvg
		_radiator_valve_glint.emitting = rvg
	if _radiator_valve_mounted_node != null:
		_radiator_valve_mounted_node.visible = valve_mounted
		if valve_mounted and rad_on and is_past:
			_radiator_valve_mounted_node.rotation.z = lerpf(_radiator_valve_mounted_node.rotation.z, 1.55, clampf(dt * 5.0, 0.0, 1.0))
	if _radiator_steam_particles != null:
		var show_rad_steam: bool = is_past and rad_on
		_radiator_steam_particles.visible = show_rad_steam
		_radiator_steam_particles.emitting = show_rad_steam
	if _radiator_damp_trail_2056 != null:
		_radiator_damp_trail_2056.visible = (not is_past) and rad_on
	if _calendar_1956 != null:
		_calendar_1956.visible = is_past and (not cal_steamed)
	if _calendar_pages_1956 != null:
		_calendar_pages_1956.visible = is_past and cal_steamed
	if _calendar_hook_1956 != null:
		_calendar_hook_1956.visible = is_past and cal_steamed
	if _calendar_2056_rotten != null:
		_calendar_2056_rotten.visible = (not is_past) and (not cal_niche_done)
	if _calendar_niche_open_2056 != null:
		_calendar_niche_open_2056.visible = (not is_past) and cal_niche_done
	if _calendar_niche_scratch != null:
		_calendar_niche_scratch.is_scratched = cal_niche_done
	if _trunk_latch_mat != null:
		if is_past:
			_trunk_latch_mat.albedo_color = Color(0.68, 0.56, 0.28)
			_trunk_latch_mat.roughness = 0.34
		elif rad_on:
			_trunk_latch_mat.albedo_color = Color(0.46, 0.20, 0.10)
			_trunk_latch_mat.roughness = 0.88
		else:
			_trunk_latch_mat.albedo_color = Color(0.28, 0.30, 0.34)
			_trunk_latch_mat.roughness = 0.62
	if _trunk_latch_intact != null:
		_trunk_latch_intact.visible = not latch_broken
	if _trunk_latch_broken_node != null:
		_trunk_latch_broken_node.visible = latch_broken
	if _trunk_latch_scratch != null:
		_trunk_latch_scratch.is_scratched = latch_broken
	if _door_cabinet_damp_2056 != null:
		_door_cabinet_damp_2056.visible = (not is_past) and rad_on and (not cab_scratched)
	if _door_cabinet_open_2056 != null:
		_door_cabinet_open_2056.visible = (not is_past) and cab_scratched
	if _door_cabinet_scratch != null:
		_door_cabinet_scratch.is_scratched = cab_scratched

	# Gomitolo srotolabile + scia rossa persistente 1956 -> 2056 + Chiavetta orologio
	_sync_yarn_visuals(state, timeline_blend, elapsed)
	var clk_key_rev: bool = bool(state.get("clock_key_revealed", false))
	var clk_key_taken: bool = bool(state.get("clock_key_taken", false))
	if _clock_winding_key_node != null:
		var show_ck: bool = is_past and clk_key_rev and (not clk_key_taken)
		_clock_winding_key_node.visible = show_ck
		if show_ck:
			_clock_winding_key_node.position = Vector3(2.18, 0.08 + 0.024 * sin(elapsed * 3.1), 1.48)
			_clock_winding_key_node.rotation.y = elapsed * 1.5
	if _clock_key_glint != null:
		var ckg: bool = _clock_winding_key_node != null and _clock_winding_key_node.visible
		_clock_key_glint.visible = ckg
		_clock_key_glint.emitting = ckg

	# Servito da te' + libro sul tavolino in basso a destra (1956 -> cocci/pagine nel 2056)
	var c1_tip: bool = bool(state.get("tea_cup1_tipped", false))
	var c2_tip: bool = bool(state.get("tea_cup2_tipped", false))
	var tp_tip: bool = bool(state.get("tea_pot_tipped", false))
	var bk_tip: bool = bool(state.get("tea_book_tipped", false))
	if c1_tip and not _prev_tea_cup1:
		_prev_tea_cup1 = true
		if not bool(feedback.get("capture_native", false)):
			_spawn_impact_burst(Vector3(3.68, 0.06, 0.88), Color(0.72, 0.68, 0.62), Color(0.46, 0.26, 0.14, 0.78), 10, 1.5)
	elif not c1_tip:
		_prev_tea_cup1 = false
	if c2_tip and not _prev_tea_cup2:
		_prev_tea_cup2 = true
		if not bool(feedback.get("capture_native", false)):
			_spawn_impact_burst(Vector3(3.62, 0.06, 1.34), Color(0.72, 0.68, 0.62), Color(0.46, 0.26, 0.14, 0.78), 10, 1.5)
	elif not c2_tip:
		_prev_tea_cup2 = false
	if tp_tip and not _prev_tea_pot:
		_prev_tea_pot = true
		if not bool(feedback.get("capture_native", false)):
			_spawn_impact_burst(Vector3(2.52, 0.08, 0.82), Color(0.58, 0.46, 0.38), Color(0.46, 0.24, 0.12, 0.82), 14, 1.8)
	elif not tp_tip:
		_prev_tea_pot = false
	if bk_tip and not _prev_tea_book:
		_prev_tea_book = true
		if not bool(feedback.get("capture_native", false)):
			_spawn_dust_puff(Vector3(2.46, 0.10, 1.56), Color(0.86, 0.82, 0.74, 0.32), 7, 1.6)
	elif not bk_tip:
		_prev_tea_book = false
	if _coffee_cup_0 != null:
		_coffee_cup_0.visible = not c1_tip
	if _tea_cup1_shards != null:
		_tea_cup1_shards.visible = c1_tip
	if _tea_cup2_intact != null:
		_tea_cup2_intact.visible = not c2_tip
	if _tea_cup2_shards != null:
		_tea_cup2_shards.visible = c2_tip
	if _teapot_ip != null:
		_teapot_ip.visible = not tp_tip
	if _tea_pot_shards != null:
		_tea_pot_shards.visible = tp_tip
	if _tea_book_intact != null:
		_tea_book_intact.visible = not bk_tip
	if _tea_book_fallen != null:
		_tea_book_fallen.visible = bk_tip
	if tp_tip and _tea_steam_particles != null:
		_tea_steam_particles.visible = false
		_tea_steam_particles.emitting = false

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"window_ivy_pot": not pot_pushed,
		"water_bowl": not bowl_tipped,
		"ceiling_keys": ivy_planted and (not keys_fallen),
		"mantel_clock": clock_wound and (not mech_unlocked),
		"chimney_keys_pickup": keys_fallen and mech_unlocked and (not has_keys),
		"secret_den_enter": false,
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)

	# --- ESPANSIONE STANZA 1: Pouf mobile, Tappeto/Botola, Attaccapanni, Busto Pietra, Grata Aerea ---
	if _pouf_pushable != null:
		var target_pouf_idx: int = clampi(int(state.get("pouf_pos_idx", 0)), 0, 2)
		if _pouf_pushable.target_index != target_pouf_idx:
			_pouf_pushable.target_index = target_pouf_idx
			_pouf_pushable.current_index = target_pouf_idx
		_pouf_pushable.step_visual(dt)
		if _pouf_past_mesh != null:
			_pouf_past_mesh.visible = is_past
		if _pouf_future_mesh != null:
			_pouf_future_mesh.visible = not is_past

	var rug_lifted: bool = bool(state.get("rug_corner_lifted", false))
	var stash_open: bool = bool(state.get("floor_stash_opened", false))
	var med_found: bool = bool(state.get("medallion_found", false))
	if _rug_corner_flat != null:
		_rug_corner_flat.visible = not rug_lifted
	if _rug_corner_lifted_node != null:
		_rug_corner_lifted_node.visible = rug_lifted
	if _floor_stash_sealed != null:
		_floor_stash_sealed.visible = rug_lifted and (not stash_open)
	if _floor_stash_open_node != null:
		_floor_stash_open_node.visible = rug_lifted and stash_open
	if _medallion_node != null:
		_medallion_node.visible = (not is_past) and rug_lifted and stash_open and (not med_found)
		if _medallion_node.visible:
			_medallion_node.rotation.y = elapsed * 1.4
	if _rug_corner_scratch != null:
		_rug_corner_scratch.is_scratched = rug_lifted
	if _floor_stash_scratch != null:
		_floor_stash_scratch.is_scratched = stash_open

	var rack_tilted: bool = bool(state.get("coat_rack_tilted", false))
	if rack_tilted and not _prev_coat_rack_tilted:
		_prev_coat_rack_tilted = true
		if not capture_native:
			AudioEngine.play_object_nudge()
	elif not rack_tilted:
		_prev_coat_rack_tilted = false
	if _coat_rack_hat_node != null:
		_coat_rack_hat_node.visible = not rack_tilted
	if _coat_rack_pin_node != null:
		_coat_rack_pin_node.visible = rack_tilted and (not bool(state.get("coat_rack_pin_found", false)))
		if _coat_rack_pin_node.visible:
			_coat_rack_pin_node.rotation.y = elapsed * 1.3
	if _coat_rack_ip != null and is_past and rack_tilted:
		_coat_rack_ip.rotation.z = lerpf(_coat_rack_ip.rotation.z, -0.34, clampf(dt * 6.0, 0.0, 1.0))

	var bust_drop: bool = bool(state.get("stone_bust_dropped", false))
	if bust_drop and not _prev_bust_dropped:
		_prev_bust_dropped = true
		if not capture_native:
			AudioEngine.play_book_thud()
	elif not bust_drop:
		_prev_bust_dropped = false
	if _side_table_bust != null and is_past and bust_drop:
		_side_table_bust.position = Vector3(-3.36, 0.12, 1.08)
		_side_table_bust.rotation = Vector3(0.14, 0.88, 1.50)
	var bust_crack_open: bool = bool(state.get("stone_bust_crack_opened", false))
	if _bust_crack_intact != null:
		_bust_crack_intact.visible = (not is_past) and bust_drop and (not bust_crack_open)
	if _bust_crack_open != null:
		_bust_crack_open.visible = (not is_past) and bust_drop and bust_crack_open
	if _bust_crack_scratch != null:
		_bust_crack_scratch.is_scratched = bust_crack_open

	var vent_open_r1: bool = GameState.air_vent_opened_global
	if vent_open_r1 and not _prev_air_vent_open_r1:
		_prev_air_vent_open_r1 = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not vent_open_r1:
		_prev_air_vent_open_r1 = false
	if _r1_air_vent_closed != null:
		_r1_air_vent_closed.visible = not vent_open_r1
	if _r1_air_vent_open != null:
		_r1_air_vent_open.visible = vent_open_r1
	if _r1_air_vent_scratch != null:
		_r1_air_vent_scratch.is_scratched = vent_open_r1


func get_resonance_points(state: Dictionary, is_future: bool) -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	var pot_pushed: bool = bool(state.get("pot_pushed", false))
	var bowl_tipped: bool = bool(state.get("water_bowl_tipped", false))
	var ivy_planted: bool = bool(state.get("has_planted_ivy", false))
	var keys_fallen: bool = bool(state.get("keys_fallen_in_chimney", false))
	var mech_unlocked: bool = bool(state.get("fireplace_mechanism_unlocked", false))
	var has_keys: bool = bool(state.get("has_chimney_keys", false))
	var suit_scratched: bool = bool(state.get("suitcase_scratched", false))
	var valve_taken: bool = bool(state.get("radiator_valve_taken", false))
	var rad_on: bool = bool(state.get("radiator_on", false))
	var cal_steamed: bool = bool(state.get("calendar_steamed", false))
	var clock_key_rev: bool = bool(state.get("clock_key_revealed", false))
	var clock_key_taken: bool = bool(state.get("clock_key_taken", false))
	var clock_wound: bool = bool(state.get("clock_wound", false))
	var padlock_open: bool = bool(state.get("trunk_padlock_unlocked", false))
	var latch_broken: bool = bool(state.get("trunk_latch_broken", false))
	var trunk_open: bool = bool(state.get("trunk_opened", false))
	var exit_key_taken: bool = bool(state.get("studio_exit_key_taken", false))
	var door_open: bool = bool(state.get("door_unlocked", false))
	var vinyl_taken: bool = bool(state.get("parlor_vinyl_taken", false))

	if not is_future:
		# Ramo Edera
		if not pot_pushed:
			pts.append({"id": "window_ivy_pot", "pos": POT_START_POS})
		if not bowl_tipped:
			pts.append({"id": "water_bowl", "pos": WATER_BOWL_POS})
		# Ramo Vapore (Valigie -> Termosifone)
		if not suit_scratched:
			pts.append({"id": "r1_suitcase_scratch", "pos": Vector3(-3.95, 0.48, 0.95)})
		elif not valve_taken:
			pts.append({"id": "r1_radiator_valve_pickup", "pos": Vector3(-3.55, 0.16, 1.32)})
		elif not rad_on:
			pts.append({"id": "r1_radiator_open", "pos": Vector3(-3.10, 0.62, -4.85)})
		# Ramo Fisico (Gomitolo -> Sotto tavolino -> Orologio)
		if not clock_key_rev:
			var y_raw: Variant = state.get("yarn_pos", [-0.72, 2.15])
			var y_pos := Vector3(-0.72, 0.14, 2.15)
			if y_raw is Array and (y_raw as Array).size() >= 2:
				y_pos = Vector3(float((y_raw as Array)[0]), 0.14, float((y_raw as Array)[1]))
			pts.append({"id": "r1_yarn_push", "pos": y_pos})
			pts.append({"id": "r1_under_table_hint", "pos": Vector3(2.45, 0.12, 1.35)})
		elif not clock_key_taken:
			pts.append({"id": "r1_clock_key_pickup", "pos": Vector3(2.18, 0.12, 1.48)})
		elif not clock_wound or not mech_unlocked:
			pts.append({"id": "mantel_clock", "pos": MANTEL_CLOCK_POS})
		# Convergenza Baule & Uscita (se Sol tiene chiave/ha aperto baule)
		if (not padlock_open and GameState.mouth_item == "chimney_keys") or (trunk_open and (not exit_key_taken or not vinyl_taken)):
			pts.append({"id": "r1_trunk", "pos": CHEST_POS + Vector3(0.0, 0.65, 0.0)})
		if not door_open and GameState.mouth_item == "studio_exit_key":
			pts.append({"id": "r1_exit_unlock", "pos": Vector3(0.0, 0.85, -4.75)})
	else:
		# Ramo Edera 2056
		if not ivy_planted:
			pts.append({"id": "fissure_echo", "pos": POT_IMPACT_POS + Vector3(0.0, 0.14, 0.0)})
		elif not keys_fallen:
			pts.append({"id": "vine_base", "pos": POT_IMPACT_POS + Vector3(0.0, 0.35, 0.0)})
			pts.append({"id": "ceiling_keys", "pos": CEILING_KEYS_POS})
		elif not mech_unlocked:
			pts.append({"id": "hearth_jammed", "pos": HEARTH_KEYS_POS + Vector3(0.0, 0.20, 0.0)})
		elif not has_keys:
			pts.append({"id": "chimney_keys_pickup", "pos": HEARTH_KEYS_POS})
		# Ramo Vapore 2056 (Fermo Baule, Mobiletto, Nicchia Calendario)
		if rad_on and not latch_broken:
			pts.append({"id": "r1_trunk_latch_scratch", "pos": Vector3(-3.76, 0.44, -2.04)})
		if rad_on and not bool(state.get("door_cabinet_scratched", false)):
			pts.append({"id": "r1_door_cabinet_scratch", "pos": Vector3(1.55, 0.34, -4.42)})
		if cal_steamed and not bool(state.get("calendar_niche_scratched", false)):
			pts.append({"id": "r1_calendar_niche_scratch", "pos": Vector3(-2.32, 2.38, -4.96)})
		# Convergenza Baule & Uscita
		if (not padlock_open and has_keys) or (trunk_open and (not exit_key_taken or not vinyl_taken)):
			pts.append({"id": "r1_trunk", "pos": CHEST_POS + Vector3(0.0, 0.65, 0.0)})
		if not door_open and (exit_key_taken or GameState.mouth_item == "studio_exit_key"):
			pts.append({"id": "r1_exit_unlock", "pos": Vector3(0.0, 0.85, -4.75)})
	# Punti risonanza opzionali (tappeto/scomparto, attaccapanni, busto, grata)
	if not is_future:
		if not bool(state.get("rug_corner_lifted", false)):
			pts.append({"id": "r1_rug_corner", "pos": Vector3(-2.15, 0.08, 3.02)})
		if not bool(state.get("coat_rack_tilted", false)):
			pts.append({"id": "r1_coat_rack", "pos": Vector3(-1.75, 0.95, -4.55)})
		if not bool(state.get("stone_bust_dropped", false)):
			pts.append({"id": "r1_stone_bust_push", "pos": Vector3(-5.24, 0.72, 0.05)})
	else:
		if bool(state.get("rug_corner_lifted", false)) and not bool(state.get("floor_stash_opened", false)):
			pts.append({"id": "r1_floor_stash", "pos": Vector3(-2.15, 0.08, 3.02)})
		if bool(state.get("stone_bust_dropped", false)) and not bool(state.get("stone_bust_crack_opened", false)):
			pts.append({"id": "r1_bust_crack_scratch", "pos": Vector3(-3.36, 0.18, 1.08)})
		if not GameState.air_vent_opened_global:
			pts.append({"id": "r1_air_vent", "pos": Vector3(-6.05, 2.58, -2.05)})
	return pts


func rattle_puzzle_object(target_id: String, world_pos: Vector3) -> void:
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
	# 1. Zampata sul bordo del davanzale Nord-Ovest (0.12s)
	_pot_tween.tween_property(_pot_intact, "position", POT_START_POS + Vector3(0.06, 0.05, 0.24), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "rotation", Vector3(0.45, 0.12, -0.22), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Caduta parabolica dal davanzale direttamente sulla fessura del parquet accanto al termosifone (0.46s)
	_pot_tween.tween_property(_pot_intact, "position:x", POT_IMPACT_POS.x, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "position:z", POT_IMPACT_POS.z, 0.46).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pot_tween.parallel().tween_property(_pot_intact, "position:y", 0.06, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_pot_tween.parallel().tween_property(_pot_intact, "rotation", Vector3(1.85, 0.42, -0.78), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3. Impatto: il vasetto si rompe spargendo terra e semi nella fessura!
	_pot_tween.tween_callback(func() -> void:
		_pot_falling = false
		var past_now: bool = GameState.timeline_blend < 0.5
		_pot_intact.visible = false
		_pot_broken.visible = past_now
		_pot_broken.scale = Vector3(0.76, 0.64, 0.76)
		var pop := create_tween()
		pop.tween_property(_pot_broken, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(POT_IMPACT_POS + Vector3(0.0, 0.12, 0.0), Color(0.64, 0.32, 0.18), Color(0.24, 0.34, 0.18, 0.84), 20, 2.4)
		_spawn_dust_puff(POT_IMPACT_POS + Vector3(0.0, 0.16, 0.0), Color(0.84, 0.72, 0.56, 0.34), 11, 2.4)
		AudioEngine.play_pot_shatter()
		if bool(GameState.room_state.get("has_planted_ivy", false)):
			AudioEngine.play_vine_grow()
		_request_camera_shake(0.085, 0.16, 35)
	)


func _start_water_bowl_tip_anim() -> void:
	if _bowl_tween != null and _bowl_tween.is_valid():
		_bowl_tween.kill()
	_bowl_tipping = true
	_water_bowl_intact.visible = true
	_water_bowl_tipped.visible = false
	_water_bowl_intact.position = WATER_BOWL_POS
	_water_bowl_intact.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()

	_bowl_tween = create_tween()
	_bowl_tween.tween_property(_water_bowl_intact, "position", WATER_BOWL_POS + Vector3(-0.22, 0.10, 0.02), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bowl_tween.parallel().tween_property(_water_bowl_intact, "rotation", Vector3(0.12, 0.24, 1.48), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bowl_tween.tween_callback(func() -> void:
		_bowl_tipping = false
		var past_now: bool = GameState.timeline_blend < 0.5
		_water_bowl_intact.visible = false
		_water_bowl_tipped.visible = past_now
		_water_puddle_fissure.visible = past_now
		_water_puddle_fissure.scale = Vector3(0.35, 1.0, 0.35)
		var spread := create_tween()
		spread.tween_property(_water_puddle_fissure, "scale", Vector3.ONE, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(POT_IMPACT_POS + Vector3(0.15, 0.08, 0.0), Color(0.42, 0.74, 0.90), Color(0.70, 0.88, 0.96, 0.78), 18, 1.9)
		AudioEngine.play_faucet_splash(false)
		# Segnale diegetico temporale: se anche i semi sono gia nella fessura, un crepitio di radici echeggia dal 2056
		if bool(GameState.room_state.get("has_planted_ivy", false)):
			AudioEngine.play_vine_grow()
	)


func _start_keys_fall_anim() -> void:
	if _keys_tween != null and _keys_tween.is_valid():
		_keys_tween.kill()
	_keys_falling = true
	_ceiling_keys_2056.visible = true
	_chimney_keys_hearth.visible = false
	_ceiling_keys_2056.position = CEILING_KEYS_POS
	AudioEngine.play_key_chime()

	var mid_pos := Vector3(0.55, 3.35, -4.35)
	_keys_tween = create_tween()
	# Arco ampio dalle travi NW verso la cappa / focolare del camino a destra
	_keys_tween.tween_property(_ceiling_keys_2056, "position:x", mid_pos.x, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "position:y", mid_pos.y, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "position:z", mid_pos.z, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "rotation", Vector3(2.2, 3.8, 1.6), 0.30)
	_keys_tween.tween_property(_ceiling_keys_2056, "position:x", HEARTH_KEYS_POS.x, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "position:y", HEARTH_KEYS_POS.y, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "position:z", HEARTH_KEYS_POS.z, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_keys_tween.parallel().tween_property(_ceiling_keys_2056, "rotation", Vector3(4.8, 7.2, 3.4), 0.44)
	_keys_tween.tween_callback(func() -> void:
		_keys_falling = false
		var future_now: bool = GameState.timeline_blend >= 0.5
		_ceiling_keys_2056.visible = false
		_chimney_keys_hearth.visible = future_now and not bool(GameState.room_state.get("has_chimney_keys", false)) and not bool(GameState.room_state.get("door_unlocked", false))
		_spawn_impact_burst(HEARTH_KEYS_POS + Vector3(0.0, 0.08, 0.0), Color(0.92, 0.74, 0.28), Color(0.86, 0.78, 0.52, 0.85), 16, 2.0)
		AudioEngine.play_metal_clank()
		_request_camera_shake(0.065, 0.14, 28)
	)


func _start_clock_fall_anim() -> void:
	if _clock_tween != null and _clock_tween.is_valid():
		_clock_tween.kill()
	_clock_falling = true
	_mantel_clock_intact.visible = true
	_mantel_clock_fallen.visible = false
	_hearth_jam_wedge.visible = false
	_mantel_clock_intact.position = MANTEL_CLOCK_POS
	_mantel_clock_intact.rotation = Vector3.ZERO
	AudioEngine.play_object_nudge()

	_clock_tween = create_tween()
	_clock_tween.tween_property(_mantel_clock_intact, "position", MANTEL_CLOCK_POS + Vector3(0.0, 0.06, 0.24), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_clock_tween.parallel().tween_property(_mantel_clock_intact, "rotation", Vector3(0.42, 0.14, 0.26), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_clock_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	_clock_tween.tween_property(_mantel_clock_intact, "position:x", CLOCK_IMPACT_POS.x, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_clock_tween.parallel().tween_property(_mantel_clock_intact, "position:z", CLOCK_IMPACT_POS.z, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_clock_tween.parallel().tween_property(_mantel_clock_intact, "position:y", CLOCK_IMPACT_POS.y, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_clock_tween.parallel().tween_property(_mantel_clock_intact, "rotation", Vector3(1.55, 0.65, 1.38), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_clock_tween.tween_callback(func() -> void:
		_clock_falling = false
		var past_now: bool = GameState.timeline_blend < 0.5
		_mantel_clock_intact.visible = false
		_mantel_clock_fallen.visible = past_now
		_hearth_jam_wedge.visible = past_now
		var slide_tw := create_tween()
		slide_tw.tween_property(_hearth_spring_plate, "position:x", 0.24, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(CLOCK_IMPACT_POS + Vector3(0.0, 0.10, 0.0), Color(0.86, 0.64, 0.28), Color(0.74, 0.52, 0.26, 0.88), 22, 2.5)
		_spawn_dust_puff(CLOCK_IMPACT_POS + Vector3(0.0, 0.14, 0.0), Color(0.82, 0.72, 0.58, 0.34), 12, 2.4)
		AudioEngine.play_metal_clank()
		AudioEngine.play_chest_creak()
		_request_camera_shake(0.10, 0.20, 45)
	)


func _build_parlor_parkour_and_verticality(walnut: Material, mahog: Material, dark_trim: Material, brass: Material, terra: Material) -> void:
	_ensure_era_roots()
	# 1. Tende NW arrampicabili nel 1956 (materiale "cloth" -> lasciano tracce strappate nel 2056)
	var c_left := ClimbableSurface.new()
	c_left.name = "ClimbCurtainNWLeft"
	c_left.surface_id = "curtain_climb_left"
	c_left.era_mask = "past"
	c_left.material_kind = "cloth"
	c_left.facing_yaw = PI
	c_left.entry_radius = 1.38
	c_left.has_top_exit = true
	c_left.exit_top_pos = Vector3(-4.30, 3.78, -4.88)
	c_left.has_bottom_exit = true
	c_left.exit_bottom_pos = Vector3(-4.52, 0.0, -4.40)
	c_left.set_points([Vector3(-4.52, 0.22, -4.92), Vector3(-4.52, 3.68, -4.88)])
	add_child(c_left)
	register_climbable_surface(c_left)

	var c_right := ClimbableSurface.new()
	c_right.name = "ClimbCurtainNWRight"
	c_right.surface_id = "curtain_climb_right"
	c_right.era_mask = "past"
	c_right.material_kind = "cloth"
	c_right.facing_yaw = PI
	c_right.entry_radius = 1.38
	c_right.has_top_exit = true
	c_right.exit_top_pos = Vector3(-2.95, 3.78, -4.88)
	c_right.has_bottom_exit = true
	c_right.exit_bottom_pos = Vector3(-2.78, 0.0, -4.40)
	c_right.set_points([Vector3(-2.78, 0.22, -4.92), Vector3(-2.78, 3.68, -4.88)])
	add_child(c_right)
	register_climbable_surface(c_right)

	var torn_cloth_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.24, 0.24), 0.94))
	_curtain_torn_left_2056 = Node3D.new()
	_curtain_torn_left_2056.name = "TornCurtainLeft2056"
	_curtain_torn_left_2056.visible = false
	future_ruin_root.add_child(_curtain_torn_left_2056)
	MeshKit.box(_curtain_torn_left_2056, Vector3(0.46, 0.05, 0.34), Vector3(-4.52, 0.025, -4.74), torn_cloth_m, Vector3(0.0, 0.24, 0.06), false)

	_curtain_torn_right_2056 = Node3D.new()
	_curtain_torn_right_2056.name = "TornCurtainRight2056"
	_curtain_torn_right_2056.visible = false
	future_ruin_root.add_child(_curtain_torn_right_2056)
	MeshKit.box(_curtain_torn_right_2056, Vector3(0.46, 0.05, 0.34), Vector3(-2.78, 0.025, -4.74), torn_cloth_m, Vector3(0.0, -0.22, -0.06), false)

	# 2. Edera Gigante 2056 registrata come ClimbableSurface ("bark", attiva solo se has_planted_ivy == true)
	var ivy_surf := ClimbableSurface.new()
	ivy_surf.name = "ClimbGiantIvy2056"
	ivy_surf.surface_id = "r1_giant_ivy"
	ivy_surf.era_mask = "future"
	ivy_surf.material_kind = "bark"
	ivy_surf.facing_yaw = PI
	ivy_surf.entry_radius = 1.45
	ivy_surf.has_top_exit = true
	ivy_surf.exit_top_pos = Vector3(-2.85, 3.22, -4.15)
	ivy_surf.has_bottom_exit = true
	ivy_surf.exit_bottom_pos = Vector3(-2.75, 0.0, -3.35)
	ivy_surf.set_points([Vector3(-2.75, 0.0, -3.72), Vector3(-2.75, 3.08, -3.78)])
	ivy_surf.active_predicate = func() -> bool:
		return bool(GameState.room_state.get("has_planted_ivy", false))
	add_child(ivy_surf)
	register_climbable_surface(ivy_surf)

	# 3. Trave crollata inclinata 2056 tra le travi superiori (-3.45, 3.22, -4.35) e cima libreria Ovest (-5.65, 2.04, -2.15)
	var beam_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.19, 0.16), 0.92))
	_beam_slope_2056 = Node3D.new()
	_beam_slope_2056.name = "FallenBeamSlope2056"
	_beam_slope_2056.visible = false
	future_ruin_root.add_child(_beam_slope_2056)
	var p_hi := Vector3(-3.45, 3.20, -4.35)
	var p_lo := Vector3(-5.65, 2.04, -2.15)
	var mid_beam := (p_hi + p_lo) * 0.5
	var b_dir := p_hi - p_lo
	var b_len := b_dir.length()
	var beam_mesh := MeshKit.box(_beam_slope_2056, Vector3(0.32, 0.11, b_len), mid_beam, beam_wood)
	beam_mesh.look_at_from_position(mid_beam, p_hi, Vector3.UP)

	var beam_climb := ClimbableSurface.new()
	beam_climb.name = "ClimbFallenBeam2056"
	beam_climb.surface_id = "r1_beam_slope"
	beam_climb.is_slope = true
	beam_climb.era_mask = "future"
	beam_climb.material_kind = "wood"
	beam_climb.facing_yaw = atan2(-b_dir.x, -b_dir.z)
	beam_climb.entry_radius = 1.40
	beam_climb.climb_speed = 2.65
	beam_climb.has_top_exit = true
	beam_climb.exit_top_pos = Vector3(-3.15, 3.22, -4.22)
	beam_climb.has_bottom_exit = true
	beam_climb.exit_bottom_pos = Vector3(-5.78, 2.04, -1.85)
	beam_climb.set_points([p_lo, p_hi])
	add_child(beam_climb)
	register_climbable_surface(beam_climb)

	# 4. Cima libreria Ovest: vasetto spingibile, chiavetta d'ottone 1956 e lettera ricordo alta 2056
	_bookcase_pot_intact = Node3D.new()
	_bookcase_pot_intact.name = "BookcasePotIntact"
	_bookcase_pot_intact.position = Vector3(-5.68, 2.04, -1.92)
	add_child(_bookcase_pot_intact)
	BotanyKit.create_potted_plant(_bookcase_pot_intact, Vector3.ZERO, 0.56, false, ageable_materials, 108)

	_bookcase_pot_fallen = Node3D.new()
	_bookcase_pot_fallen.name = "BookcasePotFallen"
	_bookcase_pot_fallen.position = Vector3(-4.95, 0.0, -1.92)
	_bookcase_pot_fallen.visible = false
	add_child(_bookcase_pot_fallen)
	MeshKit.box(_bookcase_pot_fallen, Vector3(0.18, 0.06, 0.14), Vector3(0.08, 0.03, 0.04), terra, Vector3(0.2, 0.4, 0.3), false)
	MeshKit.box(_bookcase_pot_fallen, Vector3(0.15, 0.05, 0.12), Vector3(-0.09, 0.025, -0.05), terra, Vector3(-0.2, -0.3, 0.2), false)

	_winding_key_1956 = MeshKit.build_key("brass", 1.25)
	_winding_key_1956.name = "WindingKey1956"
	_winding_key_1956.position = Vector3(-5.78, 2.16, -0.95)
	add_child(_winding_key_1956)

	var paper_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.62, 0.70), 0.90, 0.0, ProcTextures.sheet_music(true)))
	_high_letter_2056 = Node3D.new()
	_high_letter_2056.name = "HighBookcaseLetter2056"
	_high_letter_2056.position = Vector3(-5.78, 2.06, -1.42)
	_high_letter_2056.visible = false
	add_child(_high_letter_2056)
	MeshKit.box(_high_letter_2056, Vector3(0.32, 0.016, 0.24), Vector3.ZERO, paper_m, Vector3(0.0, 0.22, 0.0), false)

	# 5. Architrave porta + Mensolina nicchia quadro camino con chiave nascosta in ottone
	MeshKit.box(self, Vector3(1.76, 0.08, 0.38), Vector3(0.0, 2.62, -4.90), dark_trim)
	MeshKit.box(self, Vector3(1.06, 0.07, 0.38), Vector3(1.75, 2.14, -4.86), walnut)
	_niche_recess_mesh = Node3D.new()
	_niche_recess_mesh.name = "PaintingWallNiche"
	_niche_recess_mesh.position = Vector3(1.75, 2.52, -5.12)
	_niche_recess_mesh.visible = false
	add_child(_niche_recess_mesh)
	MeshKit.box(_niche_recess_mesh, Vector3(0.62, 0.44, 0.08), Vector3.ZERO, mahog, Vector3.ZERO, false)
	MeshKit.box(_niche_recess_mesh, Vector3(0.52, 0.34, 0.04), Vector3(0.0, 0.0, 0.025), MeshKit.mat(Color(0.06, 0.07, 0.09), 0.96), Vector3.ZERO, false)

	_niche_brass_key_node = MeshKit.build_key("brass", 1.38)
	_niche_brass_key_node.name = "NicheBrassKey"
	_niche_brass_key_node.position = Vector3(1.75, 2.34, -4.86)
	_niche_brass_key_node.visible = false
	add_child(_niche_brass_key_node)

	# 6. Ancoraggi HighPerch ("Autostrada alta" del Salotto)
	register_high_perch("r1_sill", Vector3(-3.65, 1.64, -4.90), "both", 1.08, 0.55)
	register_high_perch("r1_rod_left", Vector3(-4.30, 3.78, -4.88), "past", 0.95, 0.55)
	register_high_perch("r1_rod_right", Vector3(-2.95, 3.78, -4.88), "past", 0.95, 0.55)
	register_high_perch("r1_beam_hub", Vector3(-3.05, 3.22, -4.18), "future", 1.08, 0.58)
	register_high_perch("r1_bookcase_top", Vector3(-5.78, 2.04, -1.42), "both", 1.38, 0.58)
	register_high_perch("r1_chest_top", Vector3(CHEST_POS.x, 0.72, CHEST_POS.z), "both", 1.05, 0.52)
	register_high_perch("r1_door_lintel", Vector3(0.0, 2.66, -4.90), "both", 1.12, 0.58)
	register_high_perch("r1_niche", Vector3(1.75, 2.18, -4.86), "both", 0.96, 0.58)
	register_high_perch("r1_mantel", Vector3(3.60, 1.72, -4.78), "both", 1.40, 0.58)

	connect_perch("r1_sill", "r1_door_lintel", 4.1, 0.88, 0.50, "both")
	connect_perch("r1_rod_left", "r1_rod_right", 2.0, 0.35, 0.32, "past")
	connect_perch("r1_rod_right", "r1_rod_left", 2.0, 0.35, 0.32, "past")
	connect_perch("r1_rod_left", "r1_bookcase_top", 3.9, 0.70, 0.48, "past")
	connect_perch("r1_bookcase_top", "r1_rod_left", 3.9, 0.95, 0.52, "past")
	connect_perch("r1_rod_right", "r1_door_lintel", 3.4, 0.60, 0.44, "past")
	connect_perch("r1_door_lintel", "r1_rod_right", 3.4, 0.85, 0.48, "past")
	connect_perch("r1_beam_hub", "r1_door_lintel", 3.6, 0.65, 0.46, "future", func() -> bool: return bool(GameState.room_state.get("has_planted_ivy", false)))
	connect_perch("r1_door_lintel", "r1_beam_hub", 3.6, 0.82, 0.48, "future", func() -> bool: return bool(GameState.room_state.get("has_planted_ivy", false)))
	connect_perch("r1_bookcase_top", "r1_chest_top", 2.4, 0.45, 0.38, "both")
	connect_perch("r1_chest_top", "r1_bookcase_top", 2.4, 0.95, 0.48, "both")
	connect_perch("r1_door_lintel", "r1_niche", 2.2, 0.48, 0.36, "both")
	connect_perch("r1_niche", "r1_door_lintel", 2.2, 0.68, 0.40, "both")
	connect_perch("r1_niche", "r1_mantel", 2.2, 0.45, 0.36, "both")
	connect_perch("r1_mantel", "r1_niche", 2.2, 0.68, 0.40, "both")
	connect_perch("r1_door_lintel", "r1_mantel", 4.0, 0.62, 0.46, "both")
	_build_room1_expansions()


func _build_room1_expansions() -> void:
	_ensure_era_roots()
	var brass_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.58, 0.26), 0.30, 0.84), Color(0.56, 0.65, 0.78), 0.28, Color(0.18, 0.18, 0.16))
	var rug_edge_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.16, 0.18), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.16, 0.11, 0.16))
	var plank_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.22, 0.14), 0.90), Color(0.56, 0.65, 0.78), 0.05, Color(0.14, 0.15, 0.18))
	var rot_plank_m := MeshKit.mat(Color(0.16, 0.13, 0.11), 0.96)
	var iron_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.21, 0.23), 0.62, 0.58), Color(0.45, 0.48, 0.52), 0.32, Color(0.14, 0.15, 0.17))
	var spore_glow_m := MeshKit.mat(Color(0.78, 0.64, 0.28), 0.40, 0.25, null, Color(0.62, 0.48, 0.18), 0.38)

	# 1. Angolo del tappeto grattabile (-2.15, 0.02, 3.02) -> asse parquet marcita -> medaglione d'ottone
	var corner_pos := Vector3(-2.15, 0.022, 3.02)
	_rug_corner_flat = Node3D.new()
	_rug_corner_flat.name = "RugCornerFlat"
	_rug_corner_flat.position = corner_pos
	add_child(_rug_corner_flat)
	MeshKit.box(_rug_corner_flat, Vector3(0.48, 0.018, 0.46), Vector3.ZERO, rug_edge_m, Vector3(0.04, 0.0, -0.05), false)

	_rug_corner_lifted_node = Node3D.new()
	_rug_corner_lifted_node.name = "RugCornerLifted"
	_rug_corner_lifted_node.position = corner_pos + Vector3(0.24, 0.08, -0.22)
	_rug_corner_lifted_node.visible = false
	add_child(_rug_corner_lifted_node)
	MeshKit.box(_rug_corner_lifted_node, Vector3(0.46, 0.018, 0.42), Vector3.ZERO, rug_edge_m, Vector3(-0.32, 0.22, 0.26), false)

	_floor_stash_sealed = Node3D.new()
	_floor_stash_sealed.name = "FloorStashSealed"
	_floor_stash_sealed.position = corner_pos + Vector3(0.0, -0.008, 0.0)
	_floor_stash_sealed.visible = false
	add_child(_floor_stash_sealed)
	MeshKit.box(_floor_stash_sealed, Vector3(0.42, 0.018, 0.38), Vector3.ZERO, plank_m, Vector3(0.0, 0.02, 0.0), false)
	for nx in [-0.14, 0.14]:
		MeshKit.cyl(_floor_stash_sealed, 0.016, 0.016, 0.016, Vector3(nx, 0.012, 0.0), iron_m, Vector3.ZERO, 8, false)

	_floor_stash_open_node = Node3D.new()
	_floor_stash_open_node.name = "FloorStashOpen"
	_floor_stash_open_node.position = corner_pos + Vector3(0.0, -0.012, 0.0)
	_floor_stash_open_node.visible = false
	add_child(_floor_stash_open_node)
	MeshKit.box(_floor_stash_open_node, Vector3(0.38, 0.022, 0.34), Vector3.ZERO, MeshKit.mat(Color(0.04, 0.04, 0.06), 0.98), Vector3.ZERO, false)
	MeshKit.box(_floor_stash_open_node, Vector3(0.18, 0.02, 0.06), Vector3(-0.16, 0.03, 0.22), rot_plank_m, Vector3(0.08, 0.35, -0.14), false)

	_medallion_node = Node3D.new()
	_medallion_node.name = "FloorBrassMedallion"
	_medallion_node.position = corner_pos + Vector3(0.0, 0.09, 0.0)
	_medallion_node.visible = false
	add_child(_medallion_node)
	MeshKit.cyl(_medallion_node, 0.072, 0.072, 0.020, Vector3.ZERO, spore_glow_m, Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.cyl(_medallion_node, 0.038, 0.038, 0.024, Vector3.ZERO, brass_m, Vector3(PI * 0.5, 0.0, 0.0), 10, false)

	_rug_corner_scratch = Scratchable.new()
	_rug_corner_scratch.name = "ScratchRugCorner"
	_rug_corner_scratch.scratch_id = "r1_rug_corner"
	_rug_corner_scratch.surface_kind = "cloth"
	_rug_corner_scratch.era_mode = "past"
	_rug_corner_scratch.interact_radius = 1.65
	_rug_corner_scratch.height_tolerance = 1.15
	_rug_corner_scratch.particle_color = Color(0.56, 0.22, 0.24)
	_rug_corner_scratch.position = corner_pos
	_rug_corner_scratch.enabled_condition = func() -> bool:
		return not bool(GameState.room_state.get("rug_corner_lifted", false))
	_rug_corner_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_rug_corner_scratch)
	register_scratchable(_rug_corner_scratch)

	_floor_stash_scratch = Scratchable.new()
	_floor_stash_scratch.name = "ScratchFloorStash"
	_floor_stash_scratch.scratch_id = "r1_floor_stash"
	_floor_stash_scratch.surface_kind = "wood"
	_floor_stash_scratch.era_mode = "future"
	_floor_stash_scratch.interact_radius = 1.65
	_floor_stash_scratch.height_tolerance = 1.15
	_floor_stash_scratch.particle_color = Color(0.32, 0.24, 0.18)
	_floor_stash_scratch.position = corner_pos
	_floor_stash_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("rug_corner_lifted", false)) and not bool(GameState.room_state.get("floor_stash_opened", false))
	_floor_stash_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_floor_stash_scratch)
	register_scratchable(_floor_stash_scratch)

	# 2. Attaccapanni arrampicabile (1956 verticale -> fa cadere cappello + spilla + inclina verso porta; 2056 mini-rampa verso architrave)
	var rack_climb_56 := ClimbableSurface.new()
	rack_climb_56.name = "ClimbCoatRack1956"
	rack_climb_56.surface_id = "coat_rack_climb_1956"
	rack_climb_56.is_slope = false
	rack_climb_56.era_mask = "past"
	rack_climb_56.material_kind = "wood"
	rack_climb_56.facing_yaw = 0.0
	rack_climb_56.entry_radius = 1.38
	rack_climb_56.climb_speed = 2.45
	rack_climb_56.has_bottom_exit = true
	rack_climb_56.exit_bottom_pos = Vector3(-1.75, 0.0, -4.18)
	rack_climb_56.has_top_exit = true
	rack_climb_56.exit_top_pos = Vector3(-1.62, 1.72, -4.55)
	rack_climb_56.set_points([Vector3(-1.75, 0.10, -4.60), Vector3(-1.75, 1.72, -4.60)])
	add_child(rack_climb_56)
	register_climbable_surface(rack_climb_56)

	var rack_climb_2056 := ClimbableSurface.new()
	rack_climb_2056.name = "ClimbCoatRack2056"
	rack_climb_2056.surface_id = "coat_rack_climb_2056"
	rack_climb_2056.is_slope = true
	rack_climb_2056.era_mask = "future"
	rack_climb_2056.material_kind = "wood"
	rack_climb_2056.entry_radius = 1.48
	rack_climb_2056.climb_speed = 2.65
	rack_climb_2056.has_bottom_exit = true
	rack_climb_2056.exit_bottom_pos = Vector3(-1.98, 0.0, -4.22)
	rack_climb_2056.has_top_exit = true
	rack_climb_2056.exit_top_pos = Vector3(-0.35, 2.66, -4.90)
	rack_climb_2056.set_points([Vector3(-1.98, 0.14, -4.60), Vector3(-0.75, 2.62, -4.86)])
	rack_climb_2056.active_predicate = func() -> bool:
		return bool(GameState.room_state.get("coat_rack_tilted", false))
	add_child(rack_climb_2056)
	register_climbable_surface(rack_climb_2056)

	# 3. Cassetta crepata sotto il punto d'impatto del busto di pietra (2056, sbloccata se Sol spinge giu' il busto)
	var impact_pos := Vector3(-3.36, 0.0, 1.08)
	_bust_crack_intact = Node3D.new()
	_bust_crack_intact.name = "BustCrackBoxIntact"
	_bust_crack_intact.position = impact_pos
	_bust_crack_intact.visible = false
	add_child(_bust_crack_intact)
	MeshKit.box(_bust_crack_intact, Vector3(0.46, 0.16, 0.34), Vector3(0.0, 0.08, 0.0), rot_plank_m, Vector3(0.04, 0.22, -0.05), false)
	MeshKit.box(_bust_crack_intact, Vector3(0.48, 0.025, 0.05), Vector3(0.0, 0.10, 0.0), iron_m, Vector3(0.04, 0.22, -0.05), false)

	_bust_crack_open = Node3D.new()
	_bust_crack_open.name = "BustCrackBoxOpen"
	_bust_crack_open.position = impact_pos
	_bust_crack_open.visible = false
	add_child(_bust_crack_open)
	MeshKit.box(_bust_crack_open, Vector3(0.24, 0.06, 0.18), Vector3(-0.18, 0.03, 0.12), rot_plank_m, Vector3(0.1, 0.65, -0.22), false)
	MeshKit.box(_bust_crack_open, Vector3(0.22, 0.05, 0.16), Vector3(0.16, 0.025, -0.10), rot_plank_m, Vector3(-0.08, -0.45, 0.18), false)
	MeshKit.box(_bust_crack_open, Vector3(0.20, 0.014, 0.14), Vector3(0.0, 0.02, 0.0), MeshKit.mat(Color(0.68, 0.60, 0.44), 0.90), Vector3(0.0, 0.18, 0.0), false)

	_bust_crack_scratch = Scratchable.new()
	_bust_crack_scratch.name = "ScratchBustCrack"
	_bust_crack_scratch.scratch_id = "r1_bust_crack_scratch"
	_bust_crack_scratch.surface_kind = "wood"
	_bust_crack_scratch.era_mode = "future"
	_bust_crack_scratch.interact_radius = 1.65
	_bust_crack_scratch.height_tolerance = 1.15
	_bust_crack_scratch.particle_color = Color(0.32, 0.24, 0.18)
	_bust_crack_scratch.position = impact_pos
	_bust_crack_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("stone_bust_dropped", false)) and not bool(GameState.room_state.get("stone_bust_crack_opened", false))
	_bust_crack_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_bust_crack_scratch)
	register_scratchable(_bust_crack_scratch)

	# 4. Grata di aerazione aerea sulla parete Ovest sopra la libreria (shortcut bidirezionale <-> Stanza 2)
	var vent_pos := Vector3(-6.18, 2.68, -2.15)
	var vent_frame := Node3D.new()
	vent_frame.name = "AirVentFrameR1"
	vent_frame.position = vent_pos
	vent_frame.rotation.y = PI * 0.5
	add_child(vent_frame)
	MeshKit.box(vent_frame, Vector3(0.68, 0.48, 0.08), Vector3.ZERO, iron_m, Vector3.ZERO, false)
	_r1_air_vent_closed = Node3D.new()
	_r1_air_vent_closed.name = "AirVentClosedR1"
	vent_frame.add_child(_r1_air_vent_closed)
	for vi in range(4):
		MeshKit.box(_r1_air_vent_closed, Vector3(0.56, 0.036, 0.09), Vector3(0.0, -0.14 + float(vi) * 0.095, 0.02), iron_m, Vector3(0.28, 0.0, 0.0), false)
	_r1_air_vent_open = Node3D.new()
	_r1_air_vent_open.name = "AirVentOpenR1"
	_r1_air_vent_open.visible = false
	vent_frame.add_child(_r1_air_vent_open)
	MeshKit.box(_r1_air_vent_open, Vector3(0.54, 0.36, 0.04), Vector3(0.0, 0.0, 0.03), MeshKit.mat(Color(0.04, 0.06, 0.09), 0.96), Vector3.ZERO, false)
	MeshKit.box(_r1_air_vent_open, Vector3(0.56, 0.38, 0.05), Vector3(0.0, -0.26, 0.14), iron_m, Vector3(1.15, 0.0, 0.0), false)

	_r1_air_vent_scratch = Scratchable.new()
	_r1_air_vent_scratch.name = "ScratchAirVentR1"
	_r1_air_vent_scratch.scratch_id = "r1_air_vent"
	_r1_air_vent_scratch.surface_kind = "metal"
	_r1_air_vent_scratch.era_mode = "future"
	_r1_air_vent_scratch.interact_radius = 1.65
	_r1_air_vent_scratch.height_tolerance = 1.35
	_r1_air_vent_scratch.particle_color = Color(0.58, 0.36, 0.24)
	_r1_air_vent_scratch.position = Vector3(-5.78, 2.22, -1.95)
	_r1_air_vent_scratch.enabled_condition = func() -> bool:
		return not GameState.air_vent_opened_global
	_r1_air_vent_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_r1_air_vent_scratch)
	register_scratchable(_r1_air_vent_scratch)

	_build_room1_puzzle_box(brass_m, iron_m, rot_plank_m, spore_glow_m)


func _build_room1_puzzle_box(brass_m: Material, iron_m: Material, rot_plank_m: Material, spore_glow_m: Material) -> void:
	# 1. RAMO VAPORE: Cinghie valigie grattabili -> Volantino -> Termosifone -> Vapore -> Calendario & Condensa 2056
	_suitcase_scratch = Scratchable.new()
	_suitcase_scratch.name = "ScratchSuitcaseStraps"
	_suitcase_scratch.scratch_id = "r1_suitcase_scratch"
	_suitcase_scratch.surface_kind = "cloth"
	_suitcase_scratch.era_mode = "past"
	_suitcase_scratch.interact_radius = 1.68
	_suitcase_scratch.height_tolerance = 1.15
	_suitcase_scratch.particle_color = Color(0.54, 0.34, 0.20)
	_suitcase_scratch.position = Vector3(-3.95, 0.36, 0.95)
	_suitcase_scratch.enabled_condition = func() -> bool:
		return not bool(GameState.room_state.get("suitcase_scratched", false))
	_suitcase_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_suitcase_scratch)
	register_scratchable(_suitcase_scratch)

	var valve_red_m := MeshKit.mat(Color(0.68, 0.16, 0.14), 0.42, 0.32)
	_radiator_valve_node = Node3D.new()
	_radiator_valve_node.name = "RadiatorValveDrop1956"
	_radiator_valve_node.position = Vector3(-3.55, 0.14, 1.32)
	_radiator_valve_node.visible = false
	add_child(_radiator_valve_node)
	MeshKit.cyl(_radiator_valve_node, 0.105, 0.105, 0.026, Vector3.ZERO, valve_red_m, Vector3.ZERO, 12, false)
	MeshKit.cyl(_radiator_valve_node, 0.036, 0.036, 0.044, Vector3.ZERO, brass_m, Vector3.ZERO, 10, false)
	MeshKit.box(_radiator_valve_node, Vector3(0.18, 0.018, 0.022), Vector3.ZERO, valve_red_m, Vector3.ZERO, false)
	MeshKit.box(_radiator_valve_node, Vector3(0.022, 0.018, 0.18), Vector3.ZERO, valve_red_m, Vector3.ZERO, false)
	_radiator_valve_glint = _attach_diegetic_glint(_radiator_valve_node, Vector3(0.0, 0.06, 0.0), Color(0.98, 0.78, 0.38), 4, 0.16, 0.048)

	_radiator_valve_mounted_node = Node3D.new()
	_radiator_valve_mounted_node.name = "RadiatorValveMounted"
	_radiator_valve_mounted_node.position = Vector3(-2.96, 0.62, -4.96)
	_radiator_valve_mounted_node.visible = false
	add_child(_radiator_valve_mounted_node)
	MeshKit.cyl(_radiator_valve_mounted_node, 0.095, 0.095, 0.024, Vector3.ZERO, valve_red_m, Vector3(PI * 0.5, 0.0, 0.0), 12, false)
	MeshKit.cyl(_radiator_valve_mounted_node, 0.032, 0.032, 0.042, Vector3.ZERO, brass_m, Vector3(PI * 0.5, 0.0, 0.0), 10, false)

	# Vapore caldo CPUParticles3D dal termosifone (RGB <= 1.0, no_outline, zero GPUParticles3D)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	steam_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	steam_mat.vertex_color_use_as_albedo = true
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var steam_grad := Gradient.new()
	steam_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	steam_grad.colors = PackedColorArray([
		Color(0.95, 0.92, 0.88, 0.0),
		Color(0.95, 0.92, 0.88, 0.26),
		Color(0.92, 0.90, 0.86, 0.14),
		Color(0.90, 0.88, 0.84, 0.0),
	])
	var steam_quad := QuadMesh.new()
	steam_quad.size = Vector2(0.28, 0.28)
	_radiator_steam_particles = CPUParticles3D.new()
	_radiator_steam_particles.name = "RadiatorSteam1956"
	_radiator_steam_particles.position = Vector3(-3.35, 0.82, -4.92)
	_radiator_steam_particles.amount = 10
	_radiator_steam_particles.lifetime = 2.8
	_radiator_steam_particles.speed_scale = 0.72
	_radiator_steam_particles.color_ramp = steam_grad
	_radiator_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_radiator_steam_particles.emission_box_extents = Vector3(0.55, 0.06, 0.10)
	_radiator_steam_particles.direction = Vector3(0.22, 1.0, 0.06).normalized()
	_radiator_steam_particles.spread = 16.0
	_radiator_steam_particles.gravity = Vector3(0.05, 0.04, 0.0)
	_radiator_steam_particles.initial_velocity_min = 0.34
	_radiator_steam_particles.initial_velocity_max = 0.56
	_radiator_steam_particles.scale_amount_min = 0.75
	_radiator_steam_particles.scale_amount_max = 1.65
	_radiator_steam_particles.mesh = steam_quad
	_radiator_steam_particles.material_override = steam_mat
	_radiator_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_radiator_steam_particles.visible = false
	_radiator_steam_particles.emitting = false
	add_child(_radiator_steam_particles)

	# Scia di condensa estesa nel 2056 (dal termosifone fino alla base del baule e al mobiletto accanto alla porta)
	_radiator_damp_trail_2056 = Node3D.new()
	_radiator_damp_trail_2056.name = "RadiatorDampTrail2056"
	_radiator_damp_trail_2056.visible = false
	add_child(_radiator_damp_trail_2056)
	var damp_mat := StandardMaterial3D.new()
	damp_mat.albedo_color = Color(0.16, 0.28, 0.36, 0.54)
	damp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	damp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	damp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var damp_spots: Array = [
		[Vector3(-3.60, 0.011, -4.55), 0.78, 0.56],
		[Vector3(-3.68, 0.011, -3.55), 0.56, 0.92],
		[Vector3(-3.72, 0.011, -2.42), 0.64, 0.78],
		[Vector3(-2.45, 0.011, -4.58), 0.85, 0.42],
		[Vector3(-0.75, 0.011, -4.52), 1.05, 0.36],
		[Vector3(0.95, 0.011, -4.48), 0.88, 0.48],
	]
	for ds in damp_spots:
		var arr: Array = ds as Array
		var dm := MeshKit.cyl(_radiator_damp_trail_2056, float(arr[1]), float(arr[1]), 0.004, arr[0] as Vector3, damp_mat, Vector3.ZERO, 14, false)
		dm.scale = Vector3(1.0, 1.0, float(arr[2]) / maxf(0.1, float(arr[1])))
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dm.set_meta(&"no_outline", true)

	# Calendario murale accanto alla finestra NW (-2.28, 2.38, -5.14) -> vapore scolla pagine 1956 -> nicchia 2056
	var cal_pos := Vector3(-2.28, 2.38, -5.14)
	var cal_paper_m := MeshKit.mat(Color(0.88, 0.84, 0.76), 0.92)
	var cal_head_m := MeshKit.mat(Color(0.62, 0.20, 0.18), 0.86)
	_calendar_1956 = Node3D.new()
	_calendar_1956.name = "WallCalendar1956"
	_calendar_1956.position = cal_pos
	add_child(_calendar_1956)
	MeshKit.box(_calendar_1956, Vector3(0.36, 0.46, 0.022), Vector3.ZERO, cal_paper_m, Vector3.ZERO, false)
	MeshKit.box(_calendar_1956, Vector3(0.36, 0.11, 0.026), Vector3(0.0, 0.175, 0.003), cal_head_m, Vector3.ZERO, false)

	_calendar_hook_1956 = Node3D.new()
	_calendar_hook_1956.name = "WallCalendarHook1956"
	_calendar_hook_1956.position = cal_pos
	_calendar_hook_1956.visible = false
	add_child(_calendar_hook_1956)
	MeshKit.box(_calendar_hook_1956, Vector3(0.28, 0.34, 0.014), Vector3.ZERO, MeshKit.mat(Color(0.36, 0.30, 0.24), 0.95), Vector3.ZERO, false)
	MeshKit.cyl(_calendar_hook_1956, 0.016, 0.016, 0.05, Vector3(0.0, 0.14, 0.022), brass_m, Vector3(PI * 0.5, 0.0, 0.0), 8, false)

	_calendar_pages_1956 = Node3D.new()
	_calendar_pages_1956.name = "CalendarFallenPages1956"
	_calendar_pages_1956.position = Vector3(-2.32, 0.015, -4.82)
	_calendar_pages_1956.visible = false
	add_child(_calendar_pages_1956)
	MeshKit.box(_calendar_pages_1956, Vector3(0.28, 0.008, 0.22), Vector3(-0.08, 0.0, 0.04), cal_paper_m, Vector3(0.0, 0.35, 0.0), false)
	MeshKit.box(_calendar_pages_1956, Vector3(0.26, 0.008, 0.20), Vector3(0.14, 0.005, -0.05), cal_paper_m, Vector3(0.0, -0.52, 0.0), false)

	_calendar_2056_rotten = Node3D.new()
	_calendar_2056_rotten.name = "CalendarRottenBacking2056"
	_calendar_2056_rotten.position = cal_pos
	_calendar_2056_rotten.visible = false
	add_child(_calendar_2056_rotten)
	MeshKit.box(_calendar_2056_rotten, Vector3(0.32, 0.38, 0.026), Vector3.ZERO, rot_plank_m, Vector3(0.0, 0.0, 0.08), false)

	_calendar_niche_open_2056 = Node3D.new()
	_calendar_niche_open_2056.name = "CalendarNicheOpen2056"
	_calendar_niche_open_2056.position = cal_pos
	_calendar_niche_open_2056.visible = false
	add_child(_calendar_niche_open_2056)
	MeshKit.box(_calendar_niche_open_2056, Vector3(0.28, 0.30, 0.022), Vector3.ZERO, MeshKit.mat(Color(0.05, 0.06, 0.09), 0.98), Vector3.ZERO, false)
	MeshKit.box(_calendar_niche_open_2056, Vector3(0.16, 0.12, 0.016), Vector3(0.0, -0.06, 0.016), spore_glow_m, Vector3(0.0, 0.0, -0.10), false)

	_calendar_niche_scratch = Scratchable.new()
	_calendar_niche_scratch.name = "ScratchCalendarNiche2056"
	_calendar_niche_scratch.scratch_id = "r1_calendar_niche_scratch"
	_calendar_niche_scratch.surface_kind = "wood"
	_calendar_niche_scratch.era_mode = "future"
	_calendar_niche_scratch.interact_radius = 1.95
	_calendar_niche_scratch.height_tolerance = 1.25
	_calendar_niche_scratch.particle_color = Color(0.36, 0.30, 0.24)
	_calendar_niche_scratch.position = Vector3(-2.32, 2.38, -4.92)
	_calendar_niche_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("calendar_steamed", false)) and not bool(GameState.room_state.get("calendar_niche_scratched", false))
	_calendar_niche_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_calendar_niche_scratch)
	register_scratchable(_calendar_niche_scratch)

	# Fermo laterale del Baule (-3.76, 0.44, -2.04) arrugginito dalla condensa 2056 -> grattabile da Nyx
	_trunk_latch_mat = MeshKit.mat(Color(0.68, 0.56, 0.28), 0.34, 0.72)
	_trunk_latch_intact = Node3D.new()
	_trunk_latch_intact.name = "TrunkSideLatchIntact"
	_trunk_latch_intact.position = Vector3(CHEST_POS.x, 0.48, CHEST_POS.z - 0.65)
	add_child(_trunk_latch_intact)
	MeshKit.box(_trunk_latch_intact, Vector3(0.18, 0.22, 0.06), Vector3.ZERO, _trunk_latch_mat, Vector3.ZERO, false)
	MeshKit.box(_trunk_latch_intact, Vector3(0.08, 0.28, 0.08), Vector3(0.0, 0.04, -0.02), iron_m, Vector3.ZERO, false)

	_trunk_latch_broken_node = Node3D.new()
	_trunk_latch_broken_node.name = "TrunkSideLatchBroken"
	_trunk_latch_broken_node.position = Vector3(CHEST_POS.x + 0.14, 0.03, CHEST_POS.z - 0.86)
	_trunk_latch_broken_node.visible = false
	add_child(_trunk_latch_broken_node)
	MeshKit.box(_trunk_latch_broken_node, Vector3(0.16, 0.04, 0.10), Vector3.ZERO, _trunk_latch_mat, Vector3(0.12, 0.48, 0.22), false)

	_trunk_latch_scratch = Scratchable.new()
	_trunk_latch_scratch.name = "ScratchTrunkSideLatch"
	_trunk_latch_scratch.scratch_id = "r1_trunk_latch_scratch"
	_trunk_latch_scratch.surface_kind = "metal"
	_trunk_latch_scratch.era_mode = "future"
	_trunk_latch_scratch.interact_radius = 1.72
	_trunk_latch_scratch.height_tolerance = 1.05
	_trunk_latch_scratch.particle_color = Color(0.56, 0.26, 0.14)
	_trunk_latch_scratch.position = Vector3(CHEST_POS.x, 0.34, CHEST_POS.z - 0.72)
	_trunk_latch_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("radiator_on", false)) and not bool(GameState.room_state.get("trunk_latch_broken", false))
	_trunk_latch_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_trunk_latch_scratch)
	register_scratchable(_trunk_latch_scratch)

	# Mobiletto accanto alla doppia porta (1.55, 0.0, -4.65): legno fradicio nel 2056 -> Ricordo #1
	_door_cabinet_damp_2056 = Node3D.new()
	_door_cabinet_damp_2056.name = "DoorCabinetDamp2056"
	_door_cabinet_damp_2056.position = Vector3(1.55, 0.22, -4.37)
	_door_cabinet_damp_2056.visible = false
	add_child(_door_cabinet_damp_2056)
	MeshKit.box(_door_cabinet_damp_2056, Vector3(0.56, 0.30, 0.032), Vector3.ZERO, rot_plank_m, Vector3(0.0, 0.0, 0.04), false)

	_door_cabinet_open_2056 = Node3D.new()
	_door_cabinet_open_2056.name = "DoorCabinetOpen2056"
	_door_cabinet_open_2056.position = Vector3(1.55, 0.22, -4.37)
	_door_cabinet_open_2056.visible = false
	add_child(_door_cabinet_open_2056)
	MeshKit.box(_door_cabinet_open_2056, Vector3(0.46, 0.24, 0.024), Vector3.ZERO, MeshKit.mat(Color(0.05, 0.06, 0.08), 0.98), Vector3.ZERO, false)
	MeshKit.box(_door_cabinet_open_2056, Vector3(0.22, 0.04, 0.14), Vector3(-0.18, -0.18, 0.24), rot_plank_m, Vector3(0.12, 0.45, -0.18), false)
	MeshKit.cyl(_door_cabinet_open_2056, 0.055, 0.055, 0.018, Vector3(0.0, -0.02, 0.04), spore_glow_m, Vector3(PI * 0.5, 0.0, 0.0), 12, false)

	_door_cabinet_scratch = Scratchable.new()
	_door_cabinet_scratch.name = "ScratchDoorCabinet2056"
	_door_cabinet_scratch.scratch_id = "r1_door_cabinet_scratch"
	_door_cabinet_scratch.surface_kind = "wood"
	_door_cabinet_scratch.era_mode = "future"
	_door_cabinet_scratch.interact_radius = 1.65
	_door_cabinet_scratch.height_tolerance = 0.95
	_door_cabinet_scratch.particle_color = Color(0.28, 0.22, 0.16)
	_door_cabinet_scratch.position = Vector3(1.55, 0.28, -4.32)
	_door_cabinet_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("radiator_on", false)) and not bool(GameState.room_state.get("door_cabinet_scratched", false))
	_door_cabinet_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_door_cabinet_scratch)
	register_scratchable(_door_cabinet_scratch)

	# 2. RAMO FISICO: Chiavetta di carica che rotola fuori da sotto il tavolino
	_clock_winding_key_node = MeshKit.build_key("brass", 1.15)
	_clock_winding_key_node.name = "ClockWindingKey1956"
	_clock_winding_key_node.position = Vector3(2.18, 0.08, 1.48)
	_clock_winding_key_node.visible = false
	add_child(_clock_winding_key_node)
	_clock_key_glint = _attach_diegetic_glint(_clock_winding_key_node, Vector3(0.0, 0.06, 0.0), Color(0.98, 0.84, 0.42), 5, 0.16, 0.048)

	# 3. CONVERGENZA BAULE: Chiave Studio (sblocca uscita verso Stanza 2)
	_studio_exit_key_node = MeshKit.build_key("brass", 1.48)
	_studio_exit_key_node.name = "StudioExitKeyTrunk"
	_studio_exit_key_node.position = Vector3(CHEST_POS.x, 0.72, CHEST_POS.z + 0.14)
	_studio_exit_key_node.visible = false
	add_child(_studio_exit_key_node)
	_studio_exit_key_glint = _attach_diegetic_glint(_studio_exit_key_node, Vector3(0.0, 0.08, 0.0), Color(0.98, 0.88, 0.46), 6, 0.22, 0.056)

	# 4. CHAOS FELINO SERVITO DA TE' (cocci persistenti 1956 -> 2056 nei punti esatti di caduta)
	var shard_porc := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.64, 0.58), 0.58), Color(0.56, 0.65, 0.78), 0.24, Color(0.24, 0.26, 0.30))
	var shard_clay := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.54, 0.42, 0.34), 0.62), Color(0.56, 0.65, 0.78), 0.20, Color(0.20, 0.22, 0.26))
	var stain_tea_m := StandardMaterial3D.new()
	stain_tea_m.albedo_color = Color(0.36, 0.22, 0.12, 0.52)
	stain_tea_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stain_tea_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stain_tea_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_tea_cup1_shards = _build_ceramic_shards(Vector3(3.68, 0.012, 0.88), shard_porc, stain_tea_m, 0.24)
	_tea_cup2_shards = _build_ceramic_shards(Vector3(3.62, 0.012, 1.34), shard_porc, stain_tea_m, 0.22)
	_tea_pot_shards = _build_ceramic_shards(Vector3(2.52, 0.012, 0.82), shard_clay, stain_tea_m, 0.36)

	var fallen_page_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.66, 0.60, 0.50), 0.94), Color(0.56, 0.65, 0.78), 0.05, Color(0.22, 0.25, 0.30))
	var fallen_cov_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.16, 0.16), 0.92), Color(0.56, 0.65, 0.78), 0.05, Color(0.14, 0.09, 0.11))
	_tea_book_fallen = Node3D.new()
	_tea_book_fallen.name = "TeaBookFallenFloor"
	_tea_book_fallen.position = Vector3(2.46, 0.018, 1.56)
	_tea_book_fallen.visible = false
	add_child(_tea_book_fallen)
	MeshKit.box(_tea_book_fallen, Vector3(0.30, 0.012, 0.22), Vector3.ZERO, fallen_cov_m, Vector3(0.0, 0.42, 0.05), false)
	MeshKit.box(_tea_book_fallen, Vector3(0.22, 0.008, 0.18), Vector3(0.18, 0.004, 0.12), fallen_page_m, Vector3(0.0, -0.35, 0.0), false)
	MeshKit.box(_tea_book_fallen, Vector3(0.18, 0.008, 0.16), Vector3(-0.16, 0.006, -0.10), fallen_page_m, Vector3(0.0, 0.78, 0.0), false)


func _build_ceramic_shards(pos: Vector3, mat: Material, stain_mat: Material, stain_rad: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.visible = false
	add_child(root)
	var st := MeshKit.cyl(root, stain_rad, stain_rad, 0.004, Vector3.ZERO, stain_mat, Vector3.ZERO, 12, false)
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.set_meta(&"no_outline", true)
	var offs: Array = [
		[Vector3(-0.08, 0.014, 0.05), Vector3(0.09, 0.022, 0.06), Vector3(0.22, 0.5, -0.18)],
		[Vector3(0.09, 0.012, -0.04), Vector3(0.08, 0.018, 0.07), Vector3(-0.18, -0.7, 0.24)],
		[Vector3(0.01, 0.010, 0.11), Vector3(0.06, 0.015, 0.05), Vector3(0.14, 1.1, 0.12)],
		[Vector3(-0.05, 0.010, -0.09), Vector3(0.07, 0.016, 0.05), Vector3(-0.12, 0.85, -0.22)],
	]
	for o in offs:
		var oa: Array = o as Array
		MeshKit.box(root, oa[1] as Vector3, oa[0] as Vector3, mat, oa[2] as Vector3, false)
	return root


func push_yarn_ball(dir_2d: Vector2) -> void:
	if _yarn_ball_node == null:
		return
	var d := dir_2d.normalized() if dir_2d.length_squared() > 0.001 else Vector2(1.0, 0.0)
	var cur := Vector2(_yarn_ball_node.position.x, _yarn_ball_node.position.z)
	var step_len: float = 1.45
	var target := Vector2(
		clampf(cur.x + d.x * step_len, -4.85, 4.05),
		clampf(cur.y + d.y * step_len, -3.55, 3.35)
	)
	# Evita incastramento dentro il baule/divano
	if target.x < -3.20 and target.y < -0.55 and target.y > -2.25:
		target.x = -3.15
	if target.x > 3.95 and target.y > 0.0 and target.y < 2.55:
		target.x = 3.90
	# Verifica se il gomitolo urta la fessura sotto il tavolino basso (3.18, 1.25) o libreria sinistra (-5.0, -1.42)
	var near_table: bool = target.distance_to(Vector2(3.18, 1.25)) < 1.45
	var near_bookcase: bool = target.x < -4.45 and target.y < -0.20 and target.y > -2.60
	var reveal_key: bool = near_table or near_bookcase
	# Se urta il tavolino, rimbalza dolcemente sul bordo libero così rimane sempre raggiungibile
	if target.x > 2.62 and target.x < 3.74 and target.y > 0.48 and target.y < 2.02:
		target.x = 2.55 if cur.x <= 3.18 else 3.80

	AudioEngine.play_object_nudge()
	if _yarn_roll_tween != null and _yarn_roll_tween.is_valid():
		_yarn_roll_tween.kill()
	_yarn_roll_tween = create_tween()
	var end_pos := Vector3(target.x, 0.118, target.y)
	var roll_axis_rot := Vector3(d.y * 5.2, 0.0, -d.x * 5.2)
	_yarn_roll_tween.tween_property(_yarn_ball_node, "position", end_pos, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_yarn_roll_tween.parallel().tween_property(_yarn_ball_node, "rotation", _yarn_ball_node.rotation + roll_axis_rot, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var was_revealed: bool = bool(GameState.room_state.get("clock_key_revealed", false))
	GameState.push_room1_yarn(target, reveal_key)
	if reveal_key and not was_revealed:
		AudioEngine.play_key_chime()
		_spawn_impact_burst(Vector3(2.18, 0.12, 1.48), Color(0.92, 0.76, 0.34), Color(0.86, 0.74, 0.42, 0.85), 12, 1.6)


func _sync_yarn_visuals(state: Dictionary, timeline_blend: float, _elapsed: float) -> void:
	if _yarn_ball_node == null:
		return
	var is_rolling: bool = _yarn_roll_tween != null and _yarn_roll_tween.is_valid() and _yarn_roll_tween.is_running()
	var y_raw: Variant = state.get("yarn_pos", [-0.72, 2.15])
	if not is_rolling and y_raw is Array and (y_raw as Array).size() >= 2:
		_yarn_ball_node.position = Vector3(float((y_raw as Array)[0]), 0.118, float((y_raw as Array)[1]))
	if _yarn_ball_mat != null:
		_yarn_ball_mat.albedo_color = Color(1.0, 1.0, 1.0).lerp(Color(0.46, 0.44, 0.48), timeline_blend)
	if _yarn_trail_mat != null:
		_yarn_trail_mat.albedo_color = Color(0.74, 0.18, 0.20).lerp(Color(0.32, 0.25, 0.28), timeline_blend)
	var wp_raw: Variant = state.get("yarn_waypoints", [[-0.72, 2.15]])
	var hash_str: String = str(wp_raw)
	if hash_str != _yarn_waypoints_hash and _yarn_trail_root != null:
		_yarn_waypoints_hash = hash_str
		for ch in _yarn_trail_root.get_children():
			ch.queue_free()
		if wp_raw is Array:
			var arr: Array = wp_raw as Array
			for i in range(arr.size() - 1):
				var a_v: Variant = arr[i]
				var b_v: Variant = arr[i + 1]
				if not (a_v is Array and b_v is Array):
					continue
				var pa := Vector3(float((a_v as Array)[0]), 0.024, float((a_v as Array)[1]))
				var pb := Vector3(float((b_v as Array)[0]), 0.024, float((b_v as Array)[1]))
				var seg := pb - pa
				var slen: float = seg.length()
				if slen < 0.04:
					continue
				var mid := (pa + pb) * 0.5
				var thread_m := MeshKit.box(_yarn_trail_root, Vector3(0.018, 0.010, slen), mid, _yarn_trail_mat, Vector3.ZERO, false)
				thread_m.look_at_from_position(mid, pb, Vector3.UP)
				thread_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				thread_m.set_meta(&"no_outline", true)


func _trigger_clock_chime_anim() -> void:
	if _mantel_clock_intact == null:
		return
	var tw := create_tween()
	tw.tween_property(_mantel_clock_intact, "rotation:z", 0.14, 0.07)
	tw.tween_property(_mantel_clock_intact, "rotation:z", -0.14, 0.09)
	tw.tween_property(_mantel_clock_intact, "rotation:z", 0.09, 0.08)
	tw.tween_property(_mantel_clock_intact, "rotation:z", 0.0, 0.09)
	_spawn_impact_burst(MANTEL_CLOCK_POS + Vector3(0.0, 0.24, 0.08), Color(0.96, 0.80, 0.36), Color(0.90, 0.72, 0.32, 0.85), 14, 1.8)
	_request_camera_shake(0.075, 0.18, 35)


func notify_climb_started(surf_id: String, is_future: bool) -> void:
	if not is_future and (surf_id == "curtain_climb_left" or surf_id == "curtain_climb_right"):
		GameState.apply_interaction("sol", surf_id)
	elif not is_future and surf_id == "coat_rack_climb_1956":
		GameState.apply_interaction("sol", "r1_coat_rack_tilt")


