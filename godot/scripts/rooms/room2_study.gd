class_name Room2Study
extends RoomBase

## Stanza 2: Lo Studio (1956 / 2056)
## Enigma fisico "gatto + tempo" senza corde:
## Sol (1956) sposta la pila di grossi libri che blocca le rotelle della scala sul binario d'ottone ->
## la scala scorre dolcemente dalla campata Sinistra a Destra ->
## Nyx (2056) sale la scala a Destra e fa cadere il contrappeso dell'orologio per sbloccare la porta!

const BAY_TOP_Y: float = 2.04
const BOOKCASE_Z: float = -4.55
const LADDER_X: Dictionary = {"left": -3.36, "center": 0.0, "right": 3.36}

const BOOK_WEDGE_POS: Vector3 = Vector3(-2.68, 0.0, -3.22)
const CW_START_POS: Vector3 = Vector3(3.36, BAY_TOP_Y + 0.18, BOOKCASE_Z)

var _wall_mat: StandardMaterial3D
var _boiserie_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
var _desk_cone_mat: StandardMaterial3D
var _desk_cone_mesh: MeshInstance3D
var _ladder_node: Node3D
var _counterweight_pulley: Node3D
var _book_wedge_intact: Node3D
var _book_wedge_scattered: Node3D
var _notebook_node: Node3D
var _sagging_shelves_2056: Node3D
var _snagged_cw_2056: Node3D
var _pendulum_pivot: Node3D
var _ladder_edge_mat: StandardMaterial3D
var _cw_brass_mat: StandardMaterial3D
var _brass_rail_mesh: MeshInstance3D
var _rug_mesh: MeshInstance3D
var _ladder_cur_x: float = -3.36
var _state_initialized: bool = false
var _prev_books_cleared: bool = false
var _books_scattering: bool = false
var _books_tween: Tween
var _ladder_slide_delay: float = 0.0
var _prev_cw_freed: bool = false
var _cw_falling: bool = false
var _cw_tween: Tween
var _ladder_dust_timer: float = 0.0
var _draft_sheet_node: Node3D
var _cobwebs_2056: Array[Node3D] = []
var _clock_hit_1956_timer: float = 0.0
var _web_echo_timer: float = 0.0
var _prev_era_past: bool = true
var _secret_echo_pages: Array[Dictionary] = []
var _ruin_transforms: RuinTransforms = RuinTransforms.new()
var _ruin_kit_2056: Room2RuinKit = null
var _door_is_unlocked_cache: bool = false
var _ruin_top_books: Array[Node3D] = []
var _globe_ip_node: Node3D = null
var _bin_ip_node: Node3D = null
var _read_chair_ip_node: Node3D = null
var _case_ip_node: Node3D = null
var _studio_chest_key_2056: Node3D = null
var _studio_chest_key_glint: CPUParticles3D = null
var _ladder_climb_surf: ClimbableSurface = null
var _beam_bridges_2056: Dictionary = {}
var _prev_globe_dropped: bool = false
# Espansione Stanza 2: Finestra Dual-2056, libro-leva/mappamondo apribile, poltrona rossa, grata aerea
var _studio_2056_dry: Node3D = null
var _studio_2056_wet: Node3D = null
var _dry_note_node: Node3D = null
var _wet_drawer_sealed_node: Node3D = null
var _wet_drawer_open_node: Node3D = null
var _wet_relic_node: Node3D = null
var _wet_drawer_scratch: Scratchable = null
var _window_latch_indicator: Node3D = null
var _book_lever_node: Node3D = null
var _globe_upper_dome: Node3D = null
var _globe_gear_node: Node3D = null
var _chair_tear_overlay: Node3D = null
var _chair_coin_node: Node3D = null
var _chair_memory_node: Node3D = null
var _chair_scratch_past: Scratchable = null
var _chair_scratch_future: Scratchable = null
var _r2_air_vent_closed: Node3D = null
var _r2_air_vent_open: Node3D = null
var _r2_air_vent_scratch: Scratchable = null
var _prev_window_open: bool = false
var _prev_book_lever: bool = false
var _prev_air_vent_open_r2: bool = false
var _r2_hatch_closed: Node3D = null
var _r2_hatch_open: Node3D = null
var _r2_hatch_scratch: Scratchable = null
var _prev_hatch_open_r2: bool = false


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-2.05, 0.0, 2.55)
	spawn_nyx = Vector3(2.35, 0.0, 2.55)
	exit_door_pos = Vector3(5.58, 0.0, -1.65)
	return_entry_spawn_sol = Vector3(4.20, 0.0, -1.65)
	return_entry_spawn_nyx = Vector3(4.20, 0.0, -0.95)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	var floor_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 1.0, 0.0, ProcTextures.parquet()))
	floor_m.uv1_scale = Vector3(4.2, 5.6, 1.0)
	floor_m.roughness = 1.0
	floor_m.roughness_texture = ProcTextures.parquet_roughness()
	floor_m.normal_enabled = true
	floor_m.normal_texture = ProcTextures.parquet_normal()
	floor_m.normal_scale = 0.56
	floor_m.metallic = 0.0
	floor_m.metallic_specular = 0.14
	var walnut_tex := ProcTextures.wood_grain(Color(0.39, 0.275, 0.195), Color(0.25, 0.175, 0.12))
	var mahog_tex := ProcTextures.wood_grain(Color(0.36, 0.22, 0.165), Color(0.23, 0.14, 0.10))
	var bois_std := MeshKit.mat(Color(0.84, 0.72, 0.66), 1.0, 0.0, ProcTextures.boiserie_panels(false))
	bois_std.set_meta(&"textured_dark_wood_2056", true)
	_boiserie_mat = MeshKit.register_ageable(ageable_materials, bois_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.28, 0.31, 0.38))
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
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.92, 0.88), 1.0, 0.0, walnut_tex))
	walnut.normal_enabled = true
	walnut.normal_texture = ProcTextures.wood_walnut_normal()
	walnut.normal_scale = 0.36
	walnut.roughness = 1.0
	walnut.roughness_texture = ProcTextures.wood_walnut_roughness()
	walnut.metallic_specular = 0.18
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.91, 0.88), 1.0, 0.0, mahog_tex))
	mahog.normal_enabled = true
	mahog.normal_texture = ProcTextures.wood_walnut_normal()
	mahog.normal_scale = 0.36
	mahog.roughness = 1.0
	mahog.roughness_texture = ProcTextures.wood_walnut_roughness()
	mahog.metallic_specular = 0.18
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.20, 0.16), 0.78, 0.0), Color(0.56, 0.65, 0.78), 0.22, Color(0.105, 0.125, 0.160))
	dark_trim.metallic_specular = 0.18
	# Carta da parati Studio: blu-petrolio / verde biblioteca su intonaco PBR reale
	var wall_std := MeshKit.mat(Color(0.32, 0.49, 0.52), 1.0, 0.0, ProcTextures.wallpaper_1956(false))
	wall_std.set_meta(&"textured_wall_2056", true)
	_wall_mat = MeshKit.register_ageable(ageable_materials, wall_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.28, 0.42, 0.50))
	_wall_mat.uv1_scale = Vector3(3.4, 2.1, 1.0)
	_wall_mat.normal_enabled = true
	_wall_mat.normal_texture = ProcTextures.wallpaper_normal()
	_wall_mat.normal_scale = 0.38
	_wall_mat.roughness = 1.0
	_wall_mat.roughness_texture = ProcTextures.wallpaper_roughness()
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.80, 0.62, 0.25), 0.26, 0.88))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.16, 0.18), 0.68, 0.55))
	var green_blotter := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.10, 0.29, 0.20), 0.90), Color(0.56, 0.65, 0.78), 0.08, Color(0.09, 0.17, 0.14))
	var leather_seat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.38, 0.11, 0.16))), Color(0.56, 0.65, 0.78), 0.04, Color(0.19, 0.10, 0.13))
	leather_seat.normal_enabled = true
	leather_seat.normal_texture = ProcTextures.velvet_normal()
	leather_seat.normal_scale = 0.34
	leather_seat.roughness = 1.0
	leather_seat.roughness_texture = ProcTextures.textile_roughness()
	leather_seat.metallic_specular = 0.06
	leather_seat.set_meta(&"velvet_strength", 0.55)
	_lamp_shade_mat = MeshKit.mat(Color(0.22, 0.62, 0.36), 1.0, 0.0, ProcTextures.fabric_linen(Color(0.84, 0.96, 0.88)), Color(0.24, 0.78, 0.44), 1.06)
	_lamp_shade_mat.normal_enabled = true
	_lamp_shade_mat.normal_texture = ProcTextures.linen_normal()
	_lamp_shade_mat.normal_scale = 0.26
	_lamp_shade_mat.roughness = 1.0
	_lamp_shade_mat.roughness_texture = ProcTextures.linen_roughness()
	_lamp_shade_mat.backlight_enabled = true
	_lamp_shade_mat.backlight = Color(0.34, 0.86, 0.52)
	var ladder_tex := ProcTextures.wood_aged_grain(Color(0.50, 0.40, 0.30), Color(0.28, 0.21, 0.15))
	_ladder_edge_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 1.0, 0.0, ladder_tex))
	_ladder_edge_mat.normal_enabled = true
	_ladder_edge_mat.normal_texture = ProcTextures.wood_aged_normal()
	_ladder_edge_mat.normal_scale = 0.42
	_ladder_edge_mat.roughness = 1.0
	_ladder_edge_mat.roughness_texture = ProcTextures.wood_aged_roughness()
	_ladder_edge_mat.metallic_specular = 0.16

	# Guscio architettonico a tutta altezza (6.8u, zero bordi tagliati o vuoto esterno)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, floor_m, _boiserie_mat, _wall_mat, dark_trim, 1.24, 6.8, true, ageable_materials)
	var floor_sh := shell_mats.get("floor_mat") as ShaderMaterial
	if floor_sh != null:
		floor_sh.set_shader_parameter("wet_zone_center", Vector2(-4.45, -1.15))
		floor_sh.set_shader_parameter("wet_zone_radius", 2.85)

	# Finestra incassata Ovest dello Studio con tende drappeggiate in lino salvia-petrolio, davanzale e fascio di luce sulla scrivania
	_add_window(Vector3(-hw + 0.02, 2.75, -1.25), PI * 0.5, 1.92, 2.20, {
		"curtains": true,
		"curtain_color": Color(0.28, 0.38, 0.36),
		"shaft_yaw_y": 0.22,
		"pool_dist": 4.05,
		"dust_amount": 28,
		"shaft_strength": 0.86,
		"pool_alpha_scale": 0.44,
		"clean_ruin_window": true,
	})

	_add_painting(Vector3(0.0, 3.25, -hd + 0.03), 0.0, Vector2(1.05, 0.72), 1, 0.14)
	_add_painting(Vector3(hw - 0.03, 2.55, 1.35), -PI * 0.5, Vector2(0.86, 0.68), 0, -0.16)
	_add_plaster_patch(Vector3(-2.6, 3.55, -hd + 0.03), 0.0, Vector2(1.15, 0.90))
	_add_plaster_patch(Vector3(3.4, 3.45, -hd + 0.03), 0.0, Vector2(1.05, 0.85))

	var rug_std := MeshKit.mat(Color(0.94, 0.92, 0.90), 1.0, 0.0, ProcTextures.salon_rug(false, "study"))
	rug_std.set_meta(&"preserve_rug_tint_2056", true)
	var rug_m := MeshKit.register_ageable(ageable_materials, rug_std, Color(0.56, 0.65, 0.78), 0.0, Color(0.48, 0.52, 0.62))
	rug_m.normal_enabled = true
	rug_m.normal_texture = ProcTextures.rug_weave_normal()
	rug_m.normal_scale = 0.50
	rug_m.roughness = 1.0
	rug_m.roughness_texture = ProcTextures.rug_weave_roughness()
	rug_m.detail_enabled = true
	rug_m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	rug_m.detail_albedo = ProcTextures.rug_weave_detail()
	rug_m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	rug_m.metallic_specular = 0.04
	_rug_mesh = MeshKit.thick_rug(self, Vector2(5.1, 4.0), Vector3(0.2, 0.018, 1.32), rug_m, Vector3(0.0, 0.022, 0.0), 0.012)
	_rug_mesh.set_meta(&"skip_dust_2056", true)
	_rug_mesh.set_meta(&"is_rug", true)
	_add_rug_fringes(_rug_mesh, Vector2(5.1, 4.0))
	register_reactive_fabric(_rug_mesh, Vector2(2.55, 2.00), false)

	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, -1.65), -PI * 0.5, ageable_materials)
	# Porta aperta sul muro Ovest-Sud per il ritorno reale verso Stanza 1 (Il Salotto)
	_setup_return_door(Vector3(-hw + 0.08, 0.0, 2.75), PI * 0.5, Vector3(-5.55, 0.0, 2.75))

	# Chiave d'ottone antica del baule del Salotto (2056, sul ripiano superiore della libreria destra -> backtracking Stanza 2 -> Stanza 1)
	_studio_chest_key_2056 = MeshKit.build_key("brass", 1.50)
	_studio_chest_key_2056.name = "StudioChestKey2056"
	_studio_chest_key_2056.position = Vector3(2.15, BAY_TOP_Y + 0.14, -4.42)
	_studio_chest_key_2056.visible = false
	add_child(_studio_chest_key_2056)
	_studio_chest_key_glint = _attach_diegetic_glint(_studio_chest_key_2056, Vector3(0.0, 0.06, 0.0), Color(0.98, 0.84, 0.42), 5, 0.18, 0.056)

	# 1. Libreria a 3 campate Poly Haven coerente + divisori architettonici + libri reali sui ripiani
	_add_contact_shadow(Vector2(10.7, 1.45), Vector3(0.0, 0.006, BOOKCASE_Z + 0.06), 0.56)
	var book_specs: Array[Dictionary] = [
		{"past": Color(0.44, 0.15, 0.16), "fut": Color(0.145, 0.068, 0.088), "rough": 0.86}, # Bordeaux antico
		{"past": Color(0.16, 0.29, 0.20), "fut": Color(0.068, 0.125, 0.108), "rough": 0.86}, # Verde bosco
		{"past": Color(0.56, 0.38, 0.16), "fut": Color(0.165, 0.120, 0.075), "rough": 0.84}, # Ocra calda
		{"past": Color(0.16, 0.22, 0.36), "fut": Color(0.082, 0.114, 0.184), "rough": 0.86}, # Blu notte
		{"past": Color(0.60, 0.54, 0.43), "fut": Color(0.135, 0.142, 0.172), "rough": 0.88}, # Crema pergamena vecchia
		{"past": Color(0.28, 0.18, 0.13), "fut": Color(0.112, 0.082, 0.076), "rough": 0.85}, # Pelle scura brunita
		{"past": Color(0.48, 0.26, 0.17), "fut": Color(0.148, 0.092, 0.078), "rough": 0.86}, # Terra di Siena bruciata
		{"past": Color(0.30, 0.33, 0.20), "fut": Color(0.102, 0.122, 0.098), "rough": 0.88}, # Oliva d'archivio
		{"past": Color(0.34, 0.20, 0.29), "fut": Color(0.126, 0.084, 0.132), "rough": 0.87}, # Prugna spenta
	]
	var book_palette: Array[Material] = []
	for bs in book_specs:
		var bp: Color = bs["past"] as Color
		var bf_raw: Color = bs["fut"] as Color
		var bf := Color(clampf(bf_raw.r, 0.09, 0.20), clampf(bf_raw.g, 0.10, 0.20), clampf(bf_raw.b, 0.11, 0.21))
		var br: float = float(bs["rough"])
		var bmat := MeshKit.mat(bp, br)
		var bsh := SceneryKit.stylized_surface(bmat, bp, br, 0.025)
		ageable_materials.append({
			"mat": bmat,
			"shader_mat": bsh,
			"past_color": bp,
			"future_color": bf,
			"past_rough": br,
			"future_rough": clampf(br + 0.12, 0.94, 0.98),
		})
		book_palette.append(bsh)
	for bay_idx in range([-4.16, -2.62, -0.74, 0.74, 2.62, 4.16].size()):
		var bcx: float = float([-4.16, -2.62, -0.74, 0.74, 2.62, 4.16][bay_idx])
		ModelKit.place_polyhaven(self, "wooden_bookshelf_worn", Vector3(1.48, BAY_TOP_Y, 1.02), Vector3(bcx, 0.0, BOOKCASE_Z), 0.0, ageable_materials)
		var shelf_ys: Array[float] = [0.18, 0.68, 1.18, 1.60]
		for si in range(shelf_ys.size()):
			_populate_varied_bookshelf_bay(bcx, shelf_ys[si], BOOKCASE_Z + 0.16, bay_idx * 17 + si * 7, book_palette)
	MeshKit.box(self, Vector3(0.36, 2.02, 1.14), Vector3(-1.68, 1.01, BOOKCASE_Z + 0.02), walnut)
	MeshKit.box(self, Vector3(0.42, 0.045, 1.20), Vector3(-1.68, 2.035, BOOKCASE_Z + 0.02), dark_trim)
	MeshKit.box(self, Vector3(0.36, 2.02, 0.44), Vector3(1.68, 1.01, -4.88), walnut)
	MeshKit.box(self, Vector3(0.42, 0.045, 0.48), Vector3(1.68, 2.035, -4.88), dark_trim)
	# Piccoli oggetti credibili in cima alle campate centrali (lasciano 100% liberi quaderno -3.36, contrappeso +3.36 e binario scala)
	var top_urn_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.19, 0.16), 0.72, 0.24), Color(0.56, 0.65, 0.78), 0.14, Color(0.14, 0.17, 0.22))
	MeshKit.cyl(self, 0.12, 0.10, 0.04, Vector3(0.54, BAY_TOP_Y + 0.02, BOOKCASE_Z), dark_trim, Vector3.ZERO, 12, false)
	MeshKit.cyl(self, 0.11, 0.15, 0.24, Vector3(0.54, BAY_TOP_Y + 0.16, BOOKCASE_Z), top_urn_m, Vector3.ZERO, 12, false)
	MeshKit.cyl(self, 0.09, 0.11, 0.08, Vector3(0.54, BAY_TOP_Y + 0.30, BOOKCASE_Z), top_urn_m, Vector3.ZERO, 12, false)
	for top_stack in [
		{"pos": Vector3(-0.66, BAY_TOP_Y, BOOKCASE_Z + 0.04), "yaw": 0.12, "cols": [0, 1, 2]},
		{"pos": Vector3(1.94, BAY_TOP_Y, BOOKCASE_Z + 0.02), "yaw": -0.18, "cols": [3, 5]},
	]:
		var s_base: Vector3 = top_stack["pos"] as Vector3
		var s_yaw: float = float(top_stack["yaw"])
		var s_cols: Array = top_stack["cols"] as Array
		for ti in range(s_cols.size()):
			var b_idx: int = int(s_cols[ti]) % book_palette.size()
			var bw: float = 0.34 - float(ti) * 0.03
			var bd: float = 0.24 - float(ti) * 0.02
			var top_b := MeshKit.box(self, Vector3(bw, 0.055, bd), s_base + Vector3(0.0, 0.028 + float(ti) * 0.055, 0.0), book_palette[b_idx], Vector3(0.0, s_yaw + float(ti) * 0.14, 0.0), false)
			_ruin_top_books.append(top_b)

	# Binario d'ottone scorrevole ben visibile + staffe a parete + carrucola destra + contrappeso guidato
	_brass_rail_mesh = MeshKit.cyl(self, 0.036, 0.036, 9.8, Vector3(0.0, 1.98, -3.22), brass, Vector3(0, 0, PI * 0.5))
	for brx in [-4.55, -1.68, 1.68, 4.55]:
		MeshKit.box(self, Vector3(0.065, 0.065, 0.38), Vector3(brx, 1.98, -3.40), brass, Vector3.ZERO, false)
	MeshKit.cyl(self, 0.13, 0.13, 0.06, Vector3(4.82, 1.98, -3.22), brass, Vector3(PI * 0.5, 0, 0))
	_counterweight_pulley = Node3D.new()
	_counterweight_pulley.position = Vector3(4.82, 1.48, -3.22)
	add_child(_counterweight_pulley)
	MeshKit.cyl(_counterweight_pulley, 0.13, 0.15, 0.38, Vector3.ZERO, brass)

	# Scala di biblioteca scorrevole con ganci d'ottone sul binario e rotelle in ottone alla base (parte a sinistra!)
	_ladder_node = Node3D.new()
	_ladder_node.position = Vector3(-3.36, 0.0, -3.58)
	add_child(_ladder_node)
	for lx in [-0.36, 0.36]:
		MeshKit.box(_ladder_node, Vector3(0.075, 2.25, 0.09), Vector3(lx, 1.08, 0), walnut, Vector3(-0.34, 0, 0))
		MeshKit.cyl(_ladder_node, 0.046, 0.046, 0.07, Vector3(lx, 1.98, 0.36), brass, Vector3(0.0, 0.0, PI * 0.5), 10, false)
		# Rotella inferiore in ottone che poggia sul parquet
		MeshKit.cyl(_ladder_node, 0.055, 0.055, 0.042, Vector3(lx, 0.055, 0.36), brass, Vector3(0.0, 0.0, PI * 0.5), 12, false)
	for step in range(5):
		var t := float(step) / 4.0
		MeshKit.box(_ladder_node, Vector3(0.74, 0.05, 0.16), Vector3(0, 0.32 + t * 1.42, 0.32 - t * 0.68), walnut)
		MeshKit.box(_ladder_node, Vector3(0.66, 0.012, 0.10), Vector3(0, 0.356 + t * 1.42, 0.32 - t * 0.68), _ladder_edge_mat)

	# Pila instabile di grossi libri rilegati che blocca/incastra la rotella destra della scala (Enigma 1 · Sol 1956)
	var pages_m := MeshKit.mat(Color(0.66, 0.62, 0.54), 0.92)
	ageable_materials.append({
		"mat": pages_m,
		"shader_mat": null,
		"past_color": Color(0.66, 0.62, 0.54),
		"future_color": Color(0.16, 0.18, 0.22),
		"past_rough": 0.92,
		"future_rough": 0.98,
	})
	var wedge_cols: Array[Color] = [
		Color(0.48, 0.14, 0.15),
		Color(0.16, 0.30, 0.22),
		Color(0.20, 0.24, 0.38),
		Color(0.46, 0.28, 0.14),
		Color(0.56, 0.16, 0.16),
	]
	_book_wedge_intact = Node3D.new()
	_book_wedge_intact.position = BOOK_WEDGE_POS
	add_child(_book_wedge_intact)
	var wedge_specs := [
		{"pos": Vector3(0.0, 0.055, 0.0), "size": Vector3(0.46, 0.11, 0.36), "rot": Vector3(0.0, 0.08, 0.0)},
		{"pos": Vector3(-0.02, 0.160, 0.02), "size": Vector3(0.42, 0.10, 0.34), "rot": Vector3(0.0, -0.14, 0.02)},
		{"pos": Vector3(0.02, 0.258, -0.01), "size": Vector3(0.40, 0.096, 0.32), "rot": Vector3(0.03, 0.18, -0.04)},
		{"pos": Vector3(-0.03, 0.352, 0.01), "size": Vector3(0.38, 0.092, 0.30), "rot": Vector3(-0.02, -0.10, 0.08)},
		# Grosso tomo bordeaux inclinato a cuneo contro la base della scala
		{"pos": Vector3(-0.14, 0.22, 0.08), "size": Vector3(0.11, 0.36, 0.30), "rot": Vector3(0.06, 0.16, -0.34)},
	]
	for wi in range(wedge_specs.size()):
		var ws: Dictionary = wedge_specs[wi]
		var wmat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(wedge_cols[wi], 0.80))
		var bn := Node3D.new()
		bn.position = ws["pos"] as Vector3
		bn.rotation = ws["rot"] as Vector3
		_book_wedge_intact.add_child(bn)
		var bsz: Vector3 = ws["size"] as Vector3
		MeshKit.box(bn, bsz, Vector3.ZERO, wmat)
		MeshKit.box(bn, bsz - Vector3(0.04, 0.022, 0.04), Vector3(0.012, 0.0, 0.012), pages_m, Vector3.ZERO, false)
		MeshKit.box(bn, Vector3(bsz.x + 0.008, 0.016, bsz.z + 0.008), Vector3(0.0, 0.0, 0.0), brass, Vector3.ZERO, false)

	_book_wedge_scattered = Node3D.new()
	_book_wedge_scattered.position = BOOK_WEDGE_POS
	_book_wedge_scattered.visible = false
	add_child(_book_wedge_scattered)
	var scat_specs := [
		{"pos": Vector3(0.46, 0.055, 0.52), "size": Vector3(0.44, 0.10, 0.34), "rot": Vector3(0.0, 0.65, 0.0)},
		{"pos": Vector3(-0.18, 0.050, 0.78), "size": Vector3(0.40, 0.09, 0.32), "rot": Vector3(0.0, -0.48, 0.0)},
		{"pos": Vector3(0.84, 0.048, 0.24), "size": Vector3(0.38, 0.09, 0.30), "rot": Vector3(0.0, 1.12, 0.0)},
		{"pos": Vector3(0.28, 0.145, 0.44), "size": Vector3(0.36, 0.088, 0.28), "rot": Vector3(0.06, -0.22, 0.18)},
		{"pos": Vector3(-0.56, 0.055, 0.64), "size": Vector3(0.36, 0.095, 0.28), "rot": Vector3(0.0, 0.94, 0.0)},
	]
	for si in range(scat_specs.size()):
		var ss: Dictionary = scat_specs[si]
		var smat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(wedge_cols[si], 0.82))
		var sbn := Node3D.new()
		sbn.position = ss["pos"] as Vector3
		sbn.rotation = ss["rot"] as Vector3
		_book_wedge_scattered.add_child(sbn)
		var ssz: Vector3 = ss["size"] as Vector3
		MeshKit.box(sbn, ssz, Vector3.ZERO, smat)
		MeshKit.box(sbn, ssz - Vector3(0.04, 0.022, 0.04), Vector3(0.01, 0.0, 0.01), pages_m, Vector3.ZERO, false)

	# Quaderno aperto su Sinistra (invecchia nel 2056 ricevendo tinta bluastra notturna senza mai abbagliare)
	var nb_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.58, 0.50), 0.90, 0.0, ProcTextures.sheet_music(true)), Color(0.56, 0.65, 0.78), 0.06, Color(0.20, 0.23, 0.28))
	_notebook_node = Node3D.new()
	_notebook_node.position = Vector3(-3.36, BAY_TOP_Y + 0.02, BOOKCASE_Z)
	add_child(_notebook_node)
	MeshKit.box(_notebook_node, Vector3(0.56, 0.032, 0.40), Vector3.ZERO, nb_mat)

	# Pouf/panca di lettura Poly Haven a sinistra (-4.82, 0, -2.62, top 0.48)
	_add_contact_shadow(Vector2(1.05, 0.96), Vector3(-4.82, 0.006, -2.62), 0.40)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.88, 0.48, 0.78), Vector3(-4.82, 0.0, -2.62), 0.09, ageable_materials)

	# Gradini 2056 coerenti con lo Studio: sgabello da biblioteca in legno scuro con pila di tomi antichi + mensola in mogano
	# Allineati esattamente ai collider dinamici: (-4.52, -3.44, top_y=1.02) e (-4.22, -4.04, top_y=1.54)
	_sagging_shelves_2056 = Node3D.new()
	_sagging_shelves_2056.visible = false
	add_child(_sagging_shelves_2056)
	var stool_pos := Vector3(-4.52, 0.0, -3.44)
	var stool_root := Node3D.new()
	stool_root.position = stool_pos
	stool_root.rotation.y = 0.06
	_sagging_shelves_2056.add_child(stool_root)
	# Sgabello/tavolino basso da biblioteca in mogano scuro (y = 0.0..0.54)
	for lx in [-0.34, 0.34]:
		for lz in [-0.26, 0.26]:
			MeshKit.cyl(stool_root, 0.032, 0.024, 0.50, Vector3(lx, 0.25, lz), dark_trim, Vector3.ZERO, 10)
			MeshKit.cyl(stool_root, 0.028, 0.026, 0.045, Vector3(lx, 0.025, lz), brass, Vector3.ZERO, 10, false)
	# Traverse di rinforzo + ripiano intermedio + piano modanato superiore
	MeshKit.box(stool_root, Vector3(0.70, 0.036, 0.04), Vector3(0.0, 0.16, -0.26), dark_trim, Vector3.ZERO, false)
	MeshKit.box(stool_root, Vector3(0.70, 0.036, 0.04), Vector3(0.0, 0.16, 0.26), dark_trim, Vector3.ZERO, false)
	MeshKit.box(stool_root, Vector3(0.04, 0.036, 0.54), Vector3(-0.34, 0.16, 0.0), dark_trim, Vector3.ZERO, false)
	MeshKit.box(stool_root, Vector3(0.04, 0.036, 0.54), Vector3(0.34, 0.16, 0.0), dark_trim, Vector3.ZERO, false)
	MeshKit.box(stool_root, Vector3(0.74, 0.042, 0.58), Vector3(0.0, 0.20, 0.0), mahog)
	MeshKit.box(stool_root, Vector3(0.84, 0.056, 0.68), Vector3(0.0, 0.51, 0.0), walnut)
	MeshKit.box(stool_root, Vector3(0.88, 0.026, 0.72), Vector3(0.0, 0.545, 0.0), dark_trim)
	# Pila scolpita di 5 grossi tomi antichi rilegati in pelle e ottone (y = 0.56..1.00)
	var tome_pages := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.52, 0.44), 0.90), Color(0.56, 0.65, 0.78), 0.06, Color(0.14, 0.16, 0.20))
	var tome_specs := [
		{"w": 0.66, "h": 0.095, "d": 0.52, "yaw": -0.05, "col": Color(0.28, 0.11, 0.13)},
		{"w": 0.62, "h": 0.088, "d": 0.48, "yaw": 0.09, "col": Color(0.12, 0.22, 0.17)},
		{"w": 0.60, "h": 0.092, "d": 0.47, "yaw": -0.08, "col": Color(0.15, 0.19, 0.29)},
		{"w": 0.56, "h": 0.084, "d": 0.44, "yaw": 0.06, "col": Color(0.32, 0.21, 0.12)},
		{"w": 0.58, "h": 0.086, "d": 0.46, "yaw": -0.02, "col": Color(0.24, 0.12, 0.16)},
	]
	var cur_y := 0.558
	for ts in tome_specs:
		var tw := float(ts["w"])
		var th := float(ts["h"])
		var td := float(ts["d"])
		var tyaw := float(ts["yaw"])
		var tcol: Color = ts["col"] as Color
		var tmat := MeshKit.register_ageable(
			ageable_materials,
			MeshKit.mat(tcol, 0.84),
			Color(0.56, 0.65, 0.78),
			0.10,
			ModelMaterialAdapter.clamp_2056_color(tcol, "plum", false, 0.17)
		)
		var book_n := Node3D.new()
		book_n.position = Vector3(0.0, cur_y + th * 0.5, 0.0)
		book_n.rotation.y = tyaw
		stool_root.add_child(book_n)
		MeshKit.box(book_n, Vector3(tw, th, td), Vector3.ZERO, tmat)
		MeshKit.box(book_n, Vector3(tw - 0.05, th - 0.024, td - 0.04), Vector3(0.02, 0.0, 0.01), tome_pages, Vector3.ZERO, false)
		MeshKit.box(book_n, Vector3(0.018, th + 0.004, 0.06), Vector3(-tw * 0.5 - 0.004, 0.0, -td * 0.24), brass, Vector3.ZERO, false)
		MeshKit.box(book_n, Vector3(0.018, th + 0.004, 0.06), Vector3(-tw * 0.5 - 0.004, 0.0, td * 0.24), brass, Vector3.ZERO, false)
		cur_y += th

	# Gradino 2: mensola in mogano con staffe in ferro battuto poggiata sul montante della libreria (y = 1.00..1.52)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.92, 0.068, 0.76), Vector3(-4.22, 1.49, -4.04), mahog, Vector3(0.03, 0.0, -0.02))
	MeshKit.box(_sagging_shelves_2056, Vector3(0.94, 0.024, 0.78), Vector3(-4.22, 1.52, -4.04), dark_trim, Vector3(0.03, 0.0, -0.02), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.052, 0.56, 0.052), Vector3(-4.56, 1.24, -3.74), dark_trim, Vector3(-0.28, 0.0, 0.10), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.052, 0.56, 0.052), Vector3(-3.98, 1.24, -3.74), dark_trim, Vector3(-0.28, 0.0, -0.08), false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.04, 0.36, 0.52), Vector3(-4.58, 1.32, -4.22), iron, Vector3.ZERO, false)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.04, 0.36, 0.52), Vector3(-3.86, 1.32, -4.22), iron, Vector3.ZERO, false)

	# Contrappeso d'ottone dell'orologio in cima alla campata Destra (Enigma 2 · Nyx 2056: scende e sblocca la porta Est!)
	_cw_brass_mat = MeshKit.register_ageable(
		ageable_materials,
		MeshKit.mat(Color(0.76, 0.58, 0.26), 0.30, 0.80, null, Color(0.32, 0.24, 0.14), 0.08),
		Color(0.56, 0.65, 0.78),
		0.62,
		Color(0.14, 0.15, 0.18)
	)
	_snagged_cw_2056 = Node3D.new()
	_snagged_cw_2056.position = CW_START_POS
	add_child(_snagged_cw_2056)
	MeshKit.cyl(_snagged_cw_2056, 0.15, 0.17, 0.42, Vector3.ZERO, _cw_brass_mat)
	MeshKit.cyl(_snagged_cw_2056, 0.08, 0.08, 0.09, Vector3(0.0, 0.25, 0.0), _cw_brass_mat)
	# Catena metallica ad anelli verso l'alto (zero corde!)
	for li in range(5):
		MeshKit.box(_snagged_cw_2056, Vector3(0.032, 0.085, 0.018), Vector3(0.0, 0.34 + float(li) * 0.09, 0.0), iron, Vector3(0.0, float(li % 2) * PI * 0.5, 0.0), false)

	# 2. Scrivania anni '50 Poly Haven (0.75 m reale) — ogni oggetto sulla scrivania e' un InteractiveProp!
	_add_contact_shadow(Vector2(2.45, 1.40), Vector3(0.2, 0.021, 1.25), 0.44)
	ModelKit.place_polyhaven(self, "WoodenTable_03", Vector3(2.16, 0.75, 1.04), Vector3(0.2, 0.0, 1.25), 0.07, ageable_materials)
	var desk := Node3D.new()
	desk.position = Vector3(0.2, 0.0, 1.25)
	add_child(desk)
	MeshKit.box(desk, Vector3(0.88, 0.014, 0.54), Vector3(0.08, 0.754, 0.06), green_blotter, Vector3.ZERO, false)
	for bcx in [-0.34, 0.50]:
		for bcz in [-0.19, 0.31]:
			MeshKit.box(desk, Vector3(0.06, 0.018, 0.06), Vector3(bcx, 0.756, bcz), brass, Vector3.ZERO, false)

	# 2 Cassetti scorrevoli sulla scrivania che diventano veri gradini scalabili (con biglia nascosta!)
	for dr_x in [-0.48, 0.88]:
		var dr_ip := _create_prop(self, Vector3(dr_x, 0.62, 1.76), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
		dr_ip.toggle_kind = "drawer"
		dr_ip.slide_offset = Vector3(0.0, 0.0, 0.46)
		dr_ip.drawer_size = Vector3(0.56, 0.13, 0.46)
		dr_ip.drawer_top_offset_y = 0.075
		if dr_x > 0.0:
			dr_ip.drawer_toy_kind = "marble"
		dr_ip.toggle_node = dr_ip.visual_root
		dr_ip.paw_radius = 1.25
		dr_ip.allow_bump = false
		MeshKit.box(dr_ip.visual_root, Vector3(0.56, 0.13, 0.05), Vector3.ZERO, mahog, Vector3.ZERO, false)
		MeshKit.box(dr_ip.visual_root, Vector3(0.52, 0.025, 0.44), Vector3(0.0, -0.052, -0.22), walnut, Vector3.ZERO, false)
		MeshKit.box(dr_ip.visual_root, Vector3(0.03, 0.11, 0.44), Vector3(-0.25, 0.0, -0.22), walnut, Vector3.ZERO, false)
		MeshKit.box(dr_ip.visual_root, Vector3(0.03, 0.11, 0.44), Vector3(0.25, 0.0, -0.22), walnut, Vector3.ZERO, false)
		MeshKit.cyl(dr_ip.visual_root, 0.018, 0.018, 0.036, Vector3(0.0, 0.0, 0.036), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)

	# Scatolone archivio aperto a terra ("If I fits, I sits", CraftedMeshes archive_box_open)
	add_cat_box(Vector3(2.45, 0.0, 2.35), Vector3(0.68, 0.28, 0.54), "cardboard", -0.24, "both", null, true)
	add_contact_shadow(self, Vector2(0.98, 0.84), 0.44, Vector3(2.45, 0.021, 2.35))

	# Lampada da scrivania cliccabile (accende/spegne luce nel 1956, scintilla nel 2056)
	var desk_lamp_ip := _create_prop(self, Vector3(-0.54, 0.75, 1.05), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	desk_lamp_ip.toggle_kind = "lamp"
	desk_lamp_ip.paw_radius = 1.25
	desk_lamp_ip.allow_bump = false
	ModelKit.place_polyhaven(desk_lamp_ip.visual_root, "vintage_oil_lamp", Vector3(0.24, 0.42, 0.24), Vector3.ZERO, 0.0, ageable_materials, true, false)
	# Cavo intrecciato della lampada verde che scende discretamente dietro il bordo della scrivania
	PostApocKit.build_catenary_cable(self, Vector3(-0.54, 0.75, 0.88), Vector3(-0.54, 0.75, 0.68), 0.01, 0.0055, ageable_materials, false)
	PostApocKit.build_catenary_cable(self, Vector3(-0.54, 0.75, 0.68), Vector3(-0.58, 0.016, 0.72), 0.03, 0.0055, ageable_materials, false)
	PostApocKit.add_wall_outlet(self, Vector3(-hw + 0.05, 0.24, 0.65), PI * 0.5, ageable_materials)

	# Cono d'aria polverosa morbidissimo sotto il paralume smeraldo (alpha <= 0.08, solo 1956)
	_desk_cone_mat = StandardMaterial3D.new()
	_desk_cone_mat.set_meta(&"glossy_category", "fx")
	_desk_cone_mat.albedo_color = Color(0.84, 0.92, 0.72, 0.028)
	_desk_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_desk_cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_desk_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_desk_cone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_desk_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_desk_cone_mesh = MeshKit.cyl(self, 0.10, 0.38, 0.36, Vector3(-0.54, 0.94, 1.05), _desk_cone_mat, Vector3.ZERO, 16, false)
	_desk_cone_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Calamaio scuro in vetro sfaccettato con collare ottone, inchiostro e pennino con piuma (FRAGILE)
	var ink_ip := _create_prop(self, Vector3(-0.18, 0.75, 1.43), InteractiveProp.Behavior.FRAGILE, "both")
	ink_ip.prop_link_id = "r2_inkwell"
	ink_ip.fragile_kind = "glass"
	ink_ip.stain_kind = "ink"
	ink_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	ink_ip.collision_radius = 0.16
	ink_ip.shard_color = Color(0.26, 0.32, 0.38)
	ink_ip.stain_color = Color(0.05, 0.08, 0.18, 0.84)
	ink_ip.stain_radius = 0.48
	ink_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.75)
	ink_ip.bump_radius = 0.12
	var ink_mat := MeshKit.optical_glass_mat(Color(0.14, 0.18, 0.28), 0.0, 0.62, 0.86, 0.30, 1.5)
	var ink_core_m := MeshKit.mat(Color(0.06, 0.08, 0.14), 0.90)
	var quill_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.64, 0.56), 0.92), Color(0.56, 0.65, 0.78), 0.04, Color(0.19, 0.21, 0.26))
	MeshKit.cyl(ink_ip.visual_root, 0.048, 0.056, 0.068, Vector3(0.0, 0.034, 0.0), ink_mat, Vector3.ZERO, 8, false)
	MeshKit.cyl(ink_ip.visual_root, 0.034, 0.040, 0.044, Vector3(0.0, 0.026, 0.0), ink_core_m, Vector3.ZERO, 8, false)
	MeshKit.cyl(ink_ip.visual_root, 0.028, 0.032, 0.018, Vector3(0.0, 0.074, 0.0), brass, Vector3.ZERO, 10, false)
	# Cannuccia/pennino + barba della piuma scolpita a 3 lamelle leggere
	MeshKit.cyl(ink_ip.visual_root, 0.005, 0.003, 0.24, Vector3(0.068, 0.145, 0.012), brass, Vector3(0.04, 0.0, -0.46), 8, false)
	MeshKit.box(ink_ip.visual_root, Vector3(0.026, 0.135, 0.006), Vector3(0.102, 0.210, 0.016), quill_m, Vector3(0.04, 0.22, -0.48), false)
	MeshKit.box(ink_ip.visual_root, Vector3(0.018, 0.085, 0.005), Vector3(0.126, 0.265, 0.019), quill_m, Vector3(0.04, 0.22, -0.56), false)

	# Mappamondo da tavolo girevole (TOGGLE_MECHANISM globe)
	var globe_ip := _create_prop(self, Vector3(0.96, 0.75, 1.02), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	_globe_ip_node = globe_ip
	globe_ip.toggle_kind = "globe"
	globe_ip.paw_radius = 1.25
	globe_ip.allow_bump = false
	MeshKit.cyl(globe_ip.visual_root, 0.085, 0.105, 0.036, Vector3(0.0, 0.018, 0.0), dark_trim, Vector3.ZERO, 12, false)
	MeshKit.cyl(globe_ip.visual_root, 0.014, 0.018, 0.12, Vector3(0.0, 0.09, 0.0), brass, Vector3.ZERO, 8, false)
	var globe_spin_node := Node3D.new()
	globe_spin_node.position = Vector3(0.0, 0.24, 0.0)
	globe_ip.visual_root.add_child(globe_spin_node)
	globe_ip.toggle_node = globe_spin_node
	var globe_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.46, 0.52, 0.48), 0.62))
	MeshKit.sphere(globe_spin_node, 0.125, Vector3.ZERO, globe_m, Vector3.ONE, false)
	MeshKit.cyl(globe_spin_node, 0.128, 0.128, 0.014, Vector3.ZERO, brass, Vector3(0.0, 0.0, 0.28), 16, false)
	# Cupola superiore apribile del mappamondo (sbloccata dal libro-leva in cima alla libreria centrale)
	_globe_upper_dome = Node3D.new()
	_globe_upper_dome.name = "GlobeUpperDome"
	_globe_upper_dome.position = Vector3(0.0, 0.02, -0.09)
	globe_spin_node.add_child(_globe_upper_dome)
	MeshKit.cyl(_globe_upper_dome, 0.10, 0.126, 0.09, Vector3(0.0, 0.045, 0.09), brass, Vector3.ZERO, 14, false)
	_globe_gear_node = Node3D.new()
	_globe_gear_node.name = "GlobeGearReward"
	_globe_gear_node.position = Vector3(0.0, 0.055, 0.0)
	_globe_gear_node.visible = false
	globe_spin_node.add_child(_globe_gear_node)
	MeshKit.cyl(_globe_gear_node, 0.055, 0.055, 0.022, Vector3.ZERO, brass, Vector3(PI * 0.25, 0.0, 0.0), 10, false)
	MeshKit.box(_globe_gear_node, Vector3(0.135, 0.018, 0.022), Vector3.ZERO, brass, Vector3(PI * 0.25, 0.0, 0.0), false)
	MeshKit.box(_globe_gear_node, Vector3(0.022, 0.018, 0.135), Vector3.ZERO, brass, Vector3(PI * 0.25, 0.0, 0.0), false)

	# Tazzina caffe' fragile (1956) & tazza sbeccata (2056) sulla scrivania
	var desk_cup_ip := _create_prop(self, Vector3(0.68, 0.75, 0.94), InteractiveProp.Behavior.FRAGILE, "past")
	desk_cup_ip.prop_link_id = "r2_desk_cup"
	desk_cup_ip.fragile_kind = "ceramic"
	desk_cup_ip.shard_color = Color(0.64, 0.59, 0.52)
	desk_cup_ip.stain_color = Color(0.22, 0.13, 0.07, 0.62)
	desk_cup_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.75)
	desk_cup_ip.bump_radius = 0.12
	var porc2 := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.64, 0.59, 0.52), 0.50), Color(0.56, 0.65, 0.78), 0.28, Color(0.20, 0.23, 0.28))
	MeshKit.cyl(desk_cup_ip.visual_root, 0.072, 0.054, 0.014, Vector3(0.0, 0.007, 0.0), porc2, Vector3.ZERO, 12, false)
	MeshKit.cyl(desk_cup_ip.visual_root, 0.044, 0.034, 0.056, Vector3(0.0, 0.040, 0.0), porc2, Vector3.ZERO, 12, false)

	var desk_cup_2056 := _create_prop(self, Vector3(0.66, 0.75, 0.98), InteractiveProp.Behavior.FRAGILE, "future")
	desk_cup_2056.fragile_kind = "ceramic"
	desk_cup_2056.shard_color = Color(0.22, 0.24, 0.28)
	desk_cup_2056.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.75)
	desk_cup_2056.bump_radius = 0.12
	MeshKit.cyl(desk_cup_2056.visual_root, 0.044, 0.034, 0.056, Vector3(0.0, 0.028, 0.0), MeshKit.mat(Color(0.21, 0.23, 0.28), 0.92), Vector3.ZERO, 10, false)

	# Lettere, buste e fogli plananti + matita + pila libri spingibili sulla scrivania
	var desk_letter_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.57, 0.48), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.19, 0.22, 0.27))
	var desk_sheet_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.54, 0.46), 0.95), Color(0.56, 0.65, 0.78), 0.03, Color(0.18, 0.21, 0.26))
	for si in range(2):
		var sh_ip := _create_prop(self, Vector3(0.32 + float(si) * 0.24, 0.764, 1.32 + float(si) * 0.16), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		sh_ip.is_paper = true
		sh_ip.is_paper_pile = (si == 0)
		sh_ip.mass_tier = InteractiveProp.MassTier.LIGHT
		sh_ip.collision_radius = 0.22 if si == 0 else 0.16
		sh_ip.sound_kind = "paper"
		sh_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.764)
		sh_ip.bump_radius = 0.15
		var s_mat: Material = desk_letter_m if si == 0 else desk_sheet_m
		var s_yaw: float = -0.19 if si == 0 else 0.24
		MeshKit.box(sh_ip.visual_root, Vector3(0.24, 0.014 if si == 0 else 0.007, 0.28), Vector3.ZERO, s_mat, Vector3(0.0, s_yaw, 0.0), false)
		# Lembo del foglio leggermente incurvato verso l'alto per realismo tattile da scrivania vissuta
		var curl_pivot := Node3D.new()
		curl_pivot.rotation.y = s_yaw
		sh_ip.visual_root.add_child(curl_pivot)
		MeshKit.box(curl_pivot, Vector3(0.24, 0.005, 0.075), Vector3(0.0, 0.014, 0.148), s_mat, Vector3(-0.24 if si == 0 else -0.32, 0.0, 0.06), false)
		if si == 0:
			_draft_sheet_node = sh_ip.visual_root

	var pen_ip := _create_prop(self, Vector3(0.06, 0.762, 1.56), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	pen_ip.roll_mode = true
	pen_ip.sound_kind = "wood"
	pen_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.762)
	pen_ip.bump_radius = 0.11
	MeshKit.cyl(pen_ip.visual_root, 0.008, 0.008, 0.22, Vector3.ZERO, MeshKit.mat(Color(0.56, 0.38, 0.16), 0.72), Vector3(0.0, 0.24, PI * 0.5), 8, false)

	var desk_bks_ip := _create_prop(self, Vector3(0.22, 0.75, 0.95), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	desk_bks_ip.prop_link_id = "r2_desk_books"
	desk_bks_ip.mass_tier = InteractiveProp.MassTier.HEAVY
	desk_bks_ip.collision_radius = 0.22
	desk_bks_ip.sound_kind = "book"
	desk_bks_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.75)
	desk_bks_ip.bump_radius = 0.16
	ModelKit.place(desk_bks_ip.visual_root, "books", Vector3(0.26, 0.18, 0.20), Vector3.ZERO, -0.28, ageable_materials, {}, true, false)

	# 4 Libri sporgenti spingibili dai ripiani bassi della libreria Nord (cadono a terra!) + fermacarte ottone
	var shelf_xs: Array[float] = [-3.65, -1.75, 1.45, 3.65]
	var shelf_cols: Array[Color] = [Color(0.42, 0.16, 0.16), Color(0.18, 0.30, 0.24), Color(0.22, 0.26, 0.38), Color(0.44, 0.32, 0.18)]
	for sbi in range(shelf_xs.size()):
		var sb_ip := _create_prop(self, Vector3(shelf_xs[sbi], 0.68, -4.16), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		sb_ip.prop_link_id = "r2_shelf_book_%d" % sbi
		sb_ip.mass_tier = InteractiveProp.MassTier.MEDIUM
		sb_ip.collision_radius = 0.19
		sb_ip.sound_kind = "book"
		sb_ip.set_surface_rect(shelf_xs[sbi], -4.55, 0.45, 0.42, 0.68)
		sb_ip.bump_radius = 0.16
		sb_ip.paw_radius = 1.25
		MeshKit.box(sb_ip.visual_root, Vector3(0.16, 0.24, 0.26), Vector3(0.0, 0.12, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(shelf_cols[sbi], 0.88)), Vector3(0.0, 0.12 if sbi % 2 == 0 else -0.14, 0.0), false)

	var stat_ip := _create_prop(self, Vector3(-2.55, 0.68, -4.18), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	stat_ip.prop_link_id = "r2_paperweight"
	stat_ip.sound_kind = "tin"
	stat_ip.set_surface_rect(-2.55, -4.55, 0.45, 0.40, 0.68)
	stat_ip.paw_radius = 1.25
	MeshKit.box(stat_ip.visual_root, Vector3(0.12, 0.04, 0.12), Vector3(0.0, 0.02, 0.0), brass, Vector3.ZERO, false)
	MeshKit.cyl(stat_ip.visual_root, 0.045, 0.055, 0.16, Vector3(0.0, 0.12, 0.0), brass, Vector3.ZERO, 10, false)
	MeshKit.sphere(stat_ip.visual_root, 0.044, Vector3(0.0, 0.21, 0.0), brass, Vector3.ONE, false)

	# (Spazio davanti alla libreria lasciato pulito per far leggere subito la pila-cuneo e lo scorrimento della scala!)

	# 3. Sedia da studio Poly Haven proporzionata (schienale 0.92 m reale) + cestino carta con palline
	_add_contact_shadow(Vector2(0.86, 0.82), Vector3(0.22, 0.021, 2.26), 0.40)
	ModelKit.place_polyhaven(self, "GreenChair_01", Vector3(0.68, 0.92, 0.64), Vector3(0.22, 0.0, 2.26), PI + 0.16, ageable_materials)

	# Cestino gettacarte in metallo accanto alla scrivania (1.58, 0.0, 1.48) + 2 palline di carta spingibili
	var bin_ip := _create_prop(self, Vector3(1.58, 0.0, 1.48), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	_bin_ip_node = bin_ip
	bin_ip.sound_kind = "tin"
	bin_ip.bump_radius = 0.20
	MeshKit.cyl(bin_ip.visual_root, 0.17, 0.13, 0.30, Vector3(0.0, 0.15, 0.0), iron, Vector3.ZERO, 12)
	MeshKit.sphere(bin_ip.visual_root, 0.055, Vector3(-0.04, 0.26, 0.02), desk_sheet_m, Vector3(1.1, 0.85, 0.95), false)
	for pi in range(2):
		var pb_ip := _create_prop(self, Vector3(1.88 + float(pi) * 0.24, 0.05, 1.72 - float(pi) * 0.18), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		pb_ip.roll_mode = true
		pb_ip.sound_kind = "paper"
		pb_ip.bump_radius = 0.11
		MeshKit.sphere(pb_ip.visual_root, 0.052, Vector3.ZERO, desk_sheet_m, Vector3(1.15, 0.82, 0.94), false)

	# Angolo lettura Est: poltrona + tavolino laterale con bottiglia e bicchiere fragili + valigetta in pelle vicino alla porta
	_add_contact_shadow(Vector2(1.08, 1.08), Vector3(4.45, 0.006, 1.42), 0.48)
	var read_chair_ip := _create_prop(self, Vector3(4.45, 0.0, 1.42), InteractiveProp.Behavior.SOFT_CAT, "both")
	_read_chair_ip_node = read_chair_ip
	read_chair_ip.sound_kind = "scratch"
	read_chair_ip.shard_color = Color(0.28, 0.34, 0.26)
	read_chair_ip.paw_radius = 1.35
	read_chair_ip.allow_bump = false
	ModelKit.place_polyhaven(read_chair_ip.visual_root, "GreenChair_01", Vector3(0.84, 0.96, 0.80), Vector3.ZERO, -PI * 0.68, ageable_materials)

	var stbl2_sh := add_contact_shadow(self, Vector2(0.76, 0.68), 0.42, Vector3(3.46, 0.004, 1.92))
	if stbl2_sh != null:
		stbl2_sh.rotation.y = 0.26
	var stbl2 := CraftedMeshes.build_asset("side_table_vintage", ageable_materials)
	stbl2.position = Vector3(3.46, 0.0, 1.92)
	stbl2.rotation.y = 0.26
	stbl2.scale = Vector3(0.92, 0.926, 0.96)
	add_child(stbl2)

	var bottle_ip := _create_prop(self, Vector3(3.40, 0.50, 1.86), InteractiveProp.Behavior.FRAGILE, "both")
	bottle_ip.prop_link_id = "r2_bottle"
	bottle_ip.fragile_kind = "glass"
	bottle_ip.shard_color = Color(0.28, 0.44, 0.32)
	bottle_ip.stain_color = Color(0.26, 0.16, 0.08, 0.55)
	bottle_ip.set_surface_rect(3.46, 1.92, 0.28, 0.28, 0.50)
	bottle_ip.bump_radius = 0.12
	var bottle_m := MeshKit.optical_glass_mat(Color(0.22, 0.42, 0.30), 0.0, 0.46, 0.78, 0.30, 1.2)
	MeshKit.cyl(bottle_ip.visual_root, 0.044, 0.046, 0.16, Vector3(0.0, 0.08, 0.0), bottle_m, Vector3.ZERO, 10, false)
	MeshKit.cyl(bottle_ip.visual_root, 0.018, 0.036, 0.08, Vector3(0.0, 0.19, 0.0), bottle_m, Vector3.ZERO, 10, false)

	var glass_ip := _create_prop(self, Vector3(3.56, 0.50, 1.98), InteractiveProp.Behavior.FRAGILE, "both")
	glass_ip.fragile_kind = "glass"
	glass_ip.shard_color = Color(0.64, 0.74, 0.78)
	glass_ip.set_surface_rect(3.46, 1.92, 0.28, 0.28, 0.50)
	glass_ip.bump_radius = 0.10
	MeshKit.cyl(glass_ip.visual_root, 0.034, 0.028, 0.075, Vector3(0.0, 0.038, 0.0), MeshKit.optical_glass_mat(Color(0.76, 0.84, 0.88), 0.0, 0.16, 0.56, 0.24, 1.0), Vector3.ZERO, 10, false)

	# Valigetta / bauletto in pelle vicino alla porta Est (4.92, 0.0, -0.35)
	add_contact_shadow(self, Vector2(0.46, 0.62), 0.40, Vector3(4.92, 0.004, -0.35))
	var case_ip := _create_prop(self, Vector3(4.92, 0.0, -0.35), InteractiveProp.Behavior.SOFT_CAT, "both")
	_case_ip_node = case_ip
	case_ip.sound_kind = "wood"
	case_ip.shard_color = Color(0.36, 0.22, 0.14)
	case_ip.bump_radius = 0.26
	var leather_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.18, 0.12), 0.78))
	MeshKit.box(case_ip.visual_root, Vector3(0.18, 0.34, 0.46), Vector3(0.0, 0.17, 0.0), leather_m, Vector3(0.0, -0.18, 0.0), false)
	MeshKit.box(case_ip.visual_root, Vector3(0.06, 0.05, 0.14), Vector3(0.0, 0.36, 0.0), brass, Vector3(0.0, -0.18, 0.0), false)

	# 4. Orologio a pendolo vintage Poly Haven a Ovest (2.38 m) cliccabile (TOGGLE_MECHANISM clock)
	_add_contact_shadow(Vector2(0.86, 0.76), Vector3(-5.78, 0.006, 0.65), 0.44)
	ModelKit.place_polyhaven(self, "vintage_grandfather_clock_01", Vector3(0.68, 2.38, 0.48), Vector3(-5.78, 0.0, 0.65), PI * 0.5, ageable_materials, true)
	var dial_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.86, 0.80, 0.66), 0.76), Color(0.56, 0.65, 0.78), 0.18, Color(0.22, 0.25, 0.30))
	MeshKit.cyl(self, 0.19, 0.19, 0.024, Vector3(-5.51, 1.96, 0.65), brass, Vector3(0.0, 0.0, PI * 0.5), 18, false)
	MeshKit.cyl(self, 0.165, 0.165, 0.028, Vector3(-5.505, 1.96, 0.65), dial_mat, Vector3(0.0, 0.0, PI * 0.5), 18, false)
	MeshKit.box(self, Vector3(0.012, 0.095, 0.014), Vector3(-5.488, 1.99, 0.635), iron, Vector3(0.35, 0.0, 0.0), false)
	MeshKit.box(self, Vector3(0.012, 0.125, 0.012), Vector3(-5.486, 1.97, 0.695), iron, Vector3(-1.12, 0.0, 0.0), false)
	_pendulum_pivot = Node3D.new()
	_pendulum_pivot.position = Vector3(-5.50, 1.66, 0.65)
	add_child(_pendulum_pivot)
	MeshKit.cyl(_pendulum_pivot, 0.008, 0.008, 0.76, Vector3(0.0, -0.38, 0.0), brass, Vector3.ZERO, 8, false)
	MeshKit.cyl(_pendulum_pivot, 0.075, 0.075, 0.028, Vector3(0.0, -0.76, 0.0), brass, Vector3(0.0, 0.0, PI * 0.5), 14, false)
	var clock_glass_mi := MeshKit.plane(self, Vector2(0.96, 0.32), Vector3(-5.47, 1.24, 0.65), MeshKit.optical_glass_mat(Color(0.78, 0.84, 0.88), 0.0, 0.045, 0.36, 0.38, 1.0), Vector3(0.0, 0.0, -PI * 0.5))
	clock_glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var gclock_ip := _create_prop(self, Vector3(-5.50, 1.10, 0.65), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	gclock_ip.toggle_kind = "clock"
	gclock_ip.toggle_node = _pendulum_pivot
	gclock_ip.paw_radius = 1.45
	gclock_ip.allow_bump = false
	gclock_ip.clock_chimed.connect(func(is_fut: bool) -> void:
		if not is_fut:
			_clock_hit_1956_timer = 3.0
	)

	# 5. Contrasto Studio 1956: luce calda da finestra Ovest + cono smeraldo/oro della lampada da scrivania
	_add_warm_spot(Vector3(-0.35, 1.92, 1.05), Vector3(0.05, 0.0, 1.20), Color(0.96, 0.86, 0.54), 1.35, 4.8, 52.0, 1.40, true)
	var desk_lamp_light := _add_warm_light(Vector3(-0.52, 1.22, 1.06), Color(0.92, 0.88, 0.64), 0.92, 2.75, 1.50, false, 0.34)
	desk_lamp_ip.toggle_light = desk_lamp_light
	_add_lamp_moths_1956(Vector3(-0.54, 1.14, 1.05), desk_lamp_light, 4)

	_add_moon_spot(Vector3(-5.75, 3.35, -1.55), Vector3(0.15, 0.0, 0.55), Color(0.70, 0.86, 0.98), 1.12, 12.6, 56.0, 1.30, true)
	_add_moon_light(Vector3(-5.35, 2.65, -1.25), Color(0.56, 0.76, 0.98), 0.42, 6.6, 1.44, 0.0)
	_add_moon_light(Vector3(4.85, 1.05, -3.55), Color(0.24, 0.78, 0.62), 0.28, 4.4, 1.52, 0.0)

	_add_room_dust(Vector3(0.0, 1.9, 0.2), Vector3(3.8, 1.25, 2.8), 32)
	_add_dry_leaves_2056([
		Vector3(-4.55, 0.008, -1.55),
		Vector3(-3.85, 0.008, -0.95),
		Vector3(-5.25, 0.008, -2.05),
		Vector3(4.65, 0.008, -3.35),
		Vector3(-4.85, 0.008, 3.05),
	])
	# 4 sottili ragnatele 3D radiali negli angoli finestra/librerie (solo 2056, fremito lieve nello spiffero, alpha <= 0.28, zero ombre)
	for web_def in [
		{"pos": Vector3(-hw + 0.08, 3.65, -2.55), "rot": Vector3(0.0, PI * 0.25, 0.0), "size": 0.78, "var": 0},
		{"pos": Vector3(-5.05, 2.28, -hd + 0.22), "rot": Vector3(0.0, -0.18, 0.0), "size": 0.72, "var": 1},
		{"pos": Vector3(-1.68, 2.08, -hd + 0.62), "rot": Vector3(0.0, 0.28, 0.0), "size": 0.64, "var": 2},
		{"pos": Vector3(1.68, 2.06, -hd + 0.62), "rot": Vector3(0.0, -0.32, 0.0), "size": 0.62, "var": 0},
	]:
		var wroot := PostApocKit.add_cobweb_3d(self, web_def["pos"] as Vector3, web_def["rot"] as Vector3, float(web_def["size"]), int(web_def["var"]))
		_cobwebs_2056.append(wroot)

	# 6. Environmental Storytelling 1956 <-> Rovine Stylizzate 2056 (Room2RuinKit + RuinTransforms)
	_ensure_era_roots()
	var ruin_kit_scene: PackedScene = load("res://scenes/ruin_kit/room2_ruin_kit.tscn") as PackedScene
	if ruin_kit_scene != null:
		_ruin_kit_2056 = ruin_kit_scene.instantiate() as Room2RuinKit
	else:
		_ruin_kit_2056 = Room2RuinKit.new()
	future_ruin_root.add_child(_ruin_kit_2056)
	_ruin_kit_2056.build_kit()

	# --- 1956: Studio caldo e abitato (con candelabro, plaid e pianta reattivi) ---
	PostApocKit.add_book_stack(past_decor_root, Vector3(-5.18, 0.0, 2.15), 0.35, ageable_materials)
	PostApocKit.add_book_stack(past_decor_root, Vector3(4.82, 0.0, 2.75), -0.42, ageable_materials)
	var desk_cdl_ip := _create_prop(past_decor_root, Vector3(1.10, 0.75, 1.52), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	desk_cdl_ip.sound_kind = "tin"
	desk_cdl_ip.set_surface_rect(0.20, 1.25, 1.05, 0.50, 0.75)
	var dcdl_vis := PostApocKit.add_candlestick(desk_cdl_ip.visual_root, Vector3.ZERO, ageable_materials)
	var dcdl_fp := dcdl_vis.get_node_or_null("FlamePivot") as Node3D
	register_reactive_flame(dcdl_fp, desk_lamp_light)
	PostApocKit.add_extinguished_candlestick_2056(future_ruin_root, Vector3(1.10, 0.75, 1.52), 0.85)
	PostApocKit.add_door_mat(past_decor_root, Vector3(5.20, 0.0, -1.65), PI * 0.5, Vector2(1.42, 0.68), Color(0.22, 0.24, 0.25), ageable_materials)
	var throw2_ip := _create_prop(past_decor_root, Vector3(0.22, 0.44, 2.26), InteractiveProp.Behavior.SOFT_CAT, "past")
	throw2_ip.sound_kind = "cushion"
	throw2_ip.shard_color = Color(0.42, 0.30, 0.20)
	PostApocKit.add_folded_throw(throw2_ip.visual_root, Vector3.ZERO, 0.16, Color(0.42, 0.30, 0.20), ageable_materials)
	var plant2_ip := _create_prop(past_decor_root, Vector3(5.25, 0.0, 3.45), InteractiveProp.Behavior.SWAY_TILT, "past")
	plant2_ip.sound_kind = "foliage"
	plant2_ip.bump_radius = 0.36
	BotanyKit.create_potted_plant(plant2_ip.visual_root, Vector3.ZERO, 1.02, false, ageable_materials, 21)

	# 2 Mappe/quadri d'epoca extra su pareti Est e Ovest
	_add_painting(Vector3(hw - 0.07, 2.28, 1.45), -PI * 0.5, Vector2(1.06, 0.78), 2, -0.14)
	_add_painting(Vector3(-hw + 0.07, 2.22, 2.45), PI * 0.5, Vector2(0.86, 0.68), 0, 0.15)

	# --- 2056: Elementi interattivi preservati (il grosso della rovina visiva ora e' in Room2RuinKit) ---
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(5.25, 0.0, 3.45), -0.45)
	_add_interactive_fern_2056(Vector3(-5.48, 0.0, -2.05), 1.02)
	_add_interactive_fern_2056(Vector3(-5.35, 0.0, -3.62), 0.92)
	_add_interactive_fern_2056(Vector3(4.92, 0.0, -3.55), 0.96)
	_add_interactive_fern_2056(Vector3(-4.95, 0.0, 3.15), 0.90)
	_add_interactive_fern_2056(Vector3(4.65, 0.0, 3.55), 0.88)
	var pn1 := _add_interactive_pages_2056(Vector3(-2.55, 0.0, -3.15), 6)
	var pn2 := _add_interactive_pages_2056(Vector3(2.95, 0.0, 2.55), 5)
	for pn in [pn1, pn2]:
		if pn != null:
			for ch in pn.get_children():
				if ch is MeshInstance3D:
					var mch := ch as MeshInstance3D
					_secret_echo_pages.append({
						"mesh": mch,
						"base_pos": mch.position,
						"base_rot": mch.rotation,
						"flutter_t": 0.0,
						"dur": 1.65,
						"seed": float(_secret_echo_pages.size()) * 1.37,
					})

	# --- Oggetti leggeri spingibili & azioni Zampa da gatto ---
	ambient_interactables.add_pushable_prop("yarn_ball", Vector3(-1.45, 0.0, 1.75), "past", Color(0.72, 0.52, 0.22))
	ambient_interactables.add_pushable_prop("book", Vector3(-2.85, 0.0, 0.45), "both", Color(0.46, 0.16, 0.18))
	ambient_interactables.add_pushable_prop("book", Vector3(2.65, 0.0, -1.45), "both", Color(0.20, 0.28, 0.42))
	ambient_interactables.add_pushable_prop("cup", Vector3(1.85, 0.0, 1.95), "future")
	ambient_interactables.add_pushable_prop("brick_shard", Vector3(4.45, 0.0, -3.55), "future")
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(0.20, 0.0, 1.32), 2.25, "both")
	ambient_interactables.add_paw_spot("scratch_chair", Vector3(0.22, 0.0, 2.26), 1.15, "both")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(-4.82, 0.0, -2.62), 1.25, "past")
	ambient_interactables.add_paw_spot("clock_case", Vector3(-5.42, 0.0, 0.65), 1.45, "both", _pendulum_pivot)

	era_props = EraProps.new()
	era_props.build_for_room("room2", ageable_materials)
	add_child(era_props)
	# Dettagli architettonici & studio vissuto anni '50 (zero collisioni, 1956 <-> 2056 via ageable_materials)
	LivedInKit.add_cast_iron_radiator(self, Vector3(-hw + 0.14, 0.0, -1.25), PI * 0.5, 1.38, ageable_materials)
	LivedInKit.add_wall_switch(self, Vector3(hw - 0.03, 1.28, -0.45), -PI * 0.5, ageable_materials)
	LivedInKit.add_wastebasket_with_paper(self, Vector3(-0.88, 0.0, 1.05), ageable_materials)
	LivedInKit.add_umbrella_stand(self, Vector3(hw - 0.48, 0.0, -0.78), ageable_materials)
	LivedInKit.add_filing_cabinet(self, Vector3(4.95, 0.0, 1.85), -PI * 0.5, ageable_materials)

	_wire_default_room_props()

	# Signifier discreti sui soli oggetti attivi dell'enigma
	_register_puzzle_signifier("study_book_wedge", _book_wedge_intact, Vector3(0.0, 0.54, 0.0), "past")
	_register_puzzle_signifier("study_notebook", _notebook_node, Vector3(0.0, 0.22, 0.0), "both")
	_register_puzzle_signifier("study_counterweight", _snagged_cw_2056, Vector3(0.0, 0.36, 0.0), "future")

	_build_parkour_islands_r2()
	_build_study_verticality()
	_register_room2_ruin_transforms()


func _register_room2_ruin_transforms() -> void:
	_ruin_transforms = RuinTransforms.new()

	# 1) Anta sinistra della porta Est socchiusa e leggermente fuori asse nel 2056 (solo se non sbloccata)
	var left_leaf: Node3D = exit_door_rig.get("left_pivot") as Node3D
	if left_leaf != null:
		_ruin_transforms.register_offset(
			"east_door_left_leaf",
			left_leaf,
			Vector3(-0.025, -0.012, 0.014),
			Vector3(0.016, -0.52, -0.022),
			func() -> bool: return not _door_is_unlocked_cache
		)

	# 2) Quadri e mappe appesi storti nel 2056 (zero mesh tagliate)
	var painting_tilts: Array[float] = [0.24, -0.22, -0.18, 0.21]
	for pi in range(mini(paintings.size(), painting_tilts.size())):
		var p_root: Node3D = paintings[pi].get("root") as Node3D
		if p_root != null:
			_ruin_transforms.register_offset(
				"painting_%d" % pi,
				p_root,
				Vector3(0.0, -0.04, 0.0),
				Vector3(0.0, 0.0, painting_tilts[pi])
			)

	# 3) Cestino metallico ribaltato su un fianco accanto alla scrivania
	if _bin_ip_node != null:
		_ruin_transforms.register_node(
			"wastebasket",
			_bin_ip_node,
			Vector3(1.66, 0.145, 1.54),
			Vector3(0.18, 0.56, 1.50)
		)

	# 4) Valigetta in pelle vicino alla porta Est caduta di lato
	if _case_ip_node != null:
		_ruin_transforms.register_node(
			"briefcase",
			_case_ip_node,
			Vector3(4.84, 0.09, -0.28),
			Vector3(0.08, -0.44, 1.52)
		)

	# 5) Mappamondo sulla scrivania leggermente inclinato fuori asse
	if _globe_ip_node != null:
		_ruin_transforms.register_offset(
			"desk_globe",
			_globe_ip_node,
			Vector3(0.05, 0.0, -0.03),
			Vector3(0.16, 0.34, -0.24),
			func() -> bool: return not bool(GameState.room_state.get("globe_dropped", false))
		)

	# 6) Poltrona lettura Est leggermente spostata e ruotata
	if _read_chair_ip_node != null:
		_ruin_transforms.register_offset(
			"reading_chair_east",
			_read_chair_ip_node,
			Vector3(-0.18, 0.0, 0.14),
			Vector3(0.0, 0.24, 0.0)
		)

	# 7) Alcuni libri decorativi in cima alla libreria spostati leggermente storti (non puzzle)
	var top_offsets: Array = [
		[Vector3(0.04, 0.0, 0.06), Vector3(0.0, 0.32, 0.0)],
		[Vector3(-0.08, -0.02, 0.08), Vector3(0.10, -0.28, -0.14)],
		[Vector3(0.09, -0.05, 0.11), Vector3(-0.08, 0.44, 0.16)],
		[Vector3(-0.05, 0.0, 0.05), Vector3(0.0, -0.26, 0.0)],
		[Vector3(0.06, -0.02, 0.08), Vector3(0.08, 0.38, -0.12)],
	]
	for ti in range(mini(_ruin_top_books.size(), top_offsets.size())):
		var tb: Node3D = _ruin_top_books[ti]
		var td: Array = top_offsets[ti] as Array
		_ruin_transforms.register_offset("top_book_%d" % ti, tb, td[0] as Vector3, td[1] as Vector3)


func verify_ruin_transforms_restored() -> Dictionary:
	return _ruin_transforms.verify_restored(0.002)


func _build_parkour_islands_r2() -> void:
	var oak := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.17, 0.11), 0.78, 0.0, ProcTextures.wood_grain(Color(0.32, 0.20, 0.12), Color(0.18, 0.11, 0.07))), Color(0.56, 0.65, 0.78), 0.12, Color(0.13, 0.14, 0.18))
	var leather := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.16, 0.14), 0.78), Color(0.56, 0.65, 0.78), 0.14, Color(0.14, 0.13, 0.17))
	var velvet_burgundy := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.84), 0.90, 0.0, ProcTextures.fabric_weave(Color(0.34, 0.12, 0.13))), Color(0.56, 0.65, 0.78), 0.06, Color(0.14, 0.11, 0.16))
	var cushion_plum := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.84), 0.92, 0.0, ProcTextures.fabric_weave(Color(0.40, 0.16, 0.16))), Color(0.56, 0.65, 0.78), 0.05, Color(0.16, 0.12, 0.18))
	var chair_seam := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.08, 0.09), 0.94), Color(0.56, 0.65, 0.78), 0.04, Color(0.09, 0.08, 0.12))
	var parchment := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.68, 0.54), 0.88), Color(0.56, 0.65, 0.78), 0.08, Color(0.15, 0.17, 0.21))

	# Secondo tappeto sovrapposto in diagonale che lega scrivania e angolo lettura
	var ov_rug_std := MeshKit.mat(Color(0.92, 0.90, 0.88), 0.96, 0.0, ProcTextures.fabric_weave(Color(0.44, 0.23, 0.20)))
	ov_rug_std.normal_enabled = true
	ov_rug_std.normal_texture = ProcTextures.rug_weave_normal()
	ov_rug_std.normal_scale = 0.18
	ov_rug_std.metallic_specular = 0.04
	ov_rug_std.set_meta(&"preserve_rug_tint_2056", true)
	var ov_rug_m := MeshKit.register_ageable(ageable_materials, ov_rug_std, Color(0.56, 0.65, 0.78), 0.0, Color(0.48, 0.52, 0.62))
	var ov_rug := MeshKit.plane(self, Vector2(2.35, 1.55), Vector3(-1.85, 0.011, -0.45), ov_rug_m)
	ov_rug.set_meta(&"skip_dust_2056", true)
	ov_rug.set_meta(&"is_rug", true)
	ov_rug.rotation.y = 0.28
	ov_rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	register_reactive_fabric(ov_rug, Vector2(1.18, 0.78), false)

	# 1 & 2. Poltrona avvolgente da lettura + poggiapiedi abbinato (CraftedMeshes armchair_reading, seduta top_y = 0.50, poggiapiedi 0.38)
	var chair_sh := add_contact_shadow(self, Vector2(1.16, 1.08), 0.46, Vector3(-3.02, 0.015, -0.27))
	if chair_sh != null:
		chair_sh.rotation.y = -1.06
	var ott_sh := add_contact_shadow(self, Vector2(0.76, 0.66), 0.42, Vector3(-2.32, 0.015, -0.66))
	if ott_sh != null:
		ott_sh.rotation.y = -1.06
	var chair := CraftedMeshes.build_asset("armchair_reading", ageable_materials)
	chair.position = Vector3(-3.02, 0.0, -0.27)
	chair.rotation.y = -1.06
	chair.scale = Vector3(1.12, 1.05, 1.18)
	add_child(chair)

	# Scatola d'archivio d'appoggio sul lato Ovest (lontana dal binario z <= -3.2 e dalla pendola)
	var side_arch_sh := add_contact_shadow(self, Vector2(0.72, 0.62), 0.42, Vector3(-4.85, 0.004, 1.48))
	if side_arch_sh != null:
		side_arch_sh.rotation.y = 0.36
	var side_arch := CraftedMeshes.build_asset("archive_box_open", ageable_materials)
	side_arch.position = Vector3(-4.85, 0.0, 1.48)
	side_arch.rotation.y = 0.36
	side_arch.scale = Vector3(0.80, 0.84, 0.80)
	add_child(side_arch)

	# 3. Cassa dogata in legno con staffe in ferro, valigetta vintage e mappe arrotolate (2.55, 0.0, -0.55), top_y = 0.44
	var crate_tex := ProcTextures.wood_aged_grain(Color(0.36, 0.24, 0.16), Color(0.20, 0.13, 0.09))
	var crate_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.82), 1.0, 0.0, crate_tex), Color(0.56, 0.65, 0.78), 0.10, Color(0.20, 0.23, 0.28))
	crate_wood.normal_enabled = true
	crate_wood.normal_texture = ProcTextures.wood_aged_normal()
	crate_wood.normal_scale = 0.46
	crate_wood.roughness = 1.0
	crate_wood.roughness_texture = ProcTextures.wood_aged_roughness()
	crate_wood.metallic_specular = 0.15
	var iron_br := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.17, 0.19), 0.56, 0.64))
	_add_contact_shadow(Vector2(1.04, 0.84), Vector3(2.55, 0.006, -0.55), 0.42)
	var crate := Node3D.new()
	crate.position = Vector3(2.55, 0.0, -0.55)
	crate.rotation.y = -0.18
	add_child(crate)
	# Corpo ribassato + doghe orizzontali frontali/posteriori e laterali
	MeshKit.box(crate, Vector3(0.84, 0.34, 0.64), Vector3(0.0, 0.17, 0.0), crate_wood)
	for sy in [0.075, 0.18, 0.285]:
		for sz in [-0.33, 0.33]:
			MeshKit.box(crate, Vector3(0.88, 0.075, 0.025), Vector3(0.0, float(sy), float(sz)), crate_wood)
		for sx in [-0.43, 0.43]:
			MeshKit.box(crate, Vector3(0.025, 0.075, 0.68), Vector3(float(sx), float(sy), 0.0), crate_wood)
	# Coperchio a listelli + staffe angolari in ferro
	for cz in [-0.23, 0.0, 0.23]:
		MeshKit.box(crate, Vector3(0.92, 0.052, 0.21), Vector3(0.0, 0.39, float(cz)), crate_wood)
	for bx in [-0.44, 0.44]:
		for bz in [-0.34, 0.34]:
			MeshKit.box(crate, Vector3(0.045, 0.40, 0.045), Vector3(float(bx), 0.20, float(bz)), iron_br, Vector3.ZERO, false)
	# Fascio di mappe arrotolate legato con spago e piccola valigia in pelle sul lato
	MeshKit.cyl(crate, 0.045, 0.045, 0.50, Vector3(-0.28, 0.455, 0.18), parchment, Vector3(0.0, 0.28, PI * 0.5), 10, false)
	MeshKit.cyl(crate, 0.036, 0.036, 0.44, Vector3(-0.24, 0.445, 0.24), parchment, Vector3(0.0, 0.16, PI * 0.5), 10, false)
	MeshKit.cyl(crate, 0.048, 0.048, 0.022, Vector3(-0.28, 0.455, 0.18), leather, Vector3(0.0, 0.28, PI * 0.5), 8, false)
	var book_ip := _create_prop(self, Vector3(2.74, 0.42, -0.60), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	book_ip.sound_kind = "book"
	book_ip.is_paper = true
	book_ip.set_surface_rect(2.55, -0.55, 0.44, 0.34, 0.44)
	MeshKit.box(book_ip.visual_root, Vector3(0.24, 0.05, 0.18), Vector3(0.0, 0.025, 0.0), leather)


func _populate_varied_bookshelf_bay(
	center_x: float,
	shelf_y: float,
	shelf_z: float,
	seed_val: int,
	palette: Array[Material]
) -> void:
	var cursor_x: float = center_x - 0.52
	var limit_x: float = center_x + 0.50
	var idx: int = 0
	while cursor_x < limit_x:
		var h_hash: int = (seed_val * 31 + idx * 17) % 100
		# Occasionale spazio vuoto per spezzare la ripetizione meccanica
		if h_hash > 84:
			cursor_x += 0.11
			idx += 1
			continue
		var bw: float = 0.042 + float((h_hash * 7) % 38) * 0.001
		var bh: float = 0.185 + float((h_hash * 13) % 120) * 0.001
		var bd: float = 0.21 + float((h_hash * 5) % 60) * 0.001
		var tilt_z: float = 0.0
		if h_hash < 18:
			tilt_z = deg_to_rad(lerpf(-10.0, 10.0, float((h_hash * 11) % 100) / 99.0))
		elif h_hash >= 74 and h_hash <= 84:
			# Volumi terminali appoggiati di sbieco (12-22 gradi) a reggere la fila
			var l_deg: float = 12.0 + float(h_hash % 11)
			tilt_z = deg_to_rad(l_deg if (idx % 2 == 0) else -l_deg)
		var mat_idx: int = (seed_val + idx * 5 + h_hash) % palette.size()
		# Raro dorso avorio invecchiato (indice 4): mantieni dominanti le rilegature scure vintage
		if mat_idx == 4 and (h_hash % 3) != 0:
			mat_idx = (mat_idx + 1) % palette.size()
		var bmat: Material = palette[mat_idx]
		var z_jitter: float = float((h_hash * 3) % 30) * 0.001 - 0.015
		MeshKit.box(
			self,
			Vector3(bw, bh, bd),
			Vector3(cursor_x + bw * 0.5, shelf_y + bh * 0.5, shelf_z + z_jitter),
			bmat,
			Vector3(0.0, 0.0, tilt_z),
			false
		)
		cursor_x += bw + (0.012 if absf(tilt_z) > 0.04 else 0.004)
		idx += 1


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 0.0, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 1.68, "z": -4.16, "w": 1.82, "d": 0.74, "top_y": BAY_TOP_Y},
		{"x": 0.2, "z": 1.25, "w": 2.26, "d": 1.18, "top_y": 0.74},
		{"x": 0.22, "z": 2.26, "w": 0.86, "d": 0.82, "top_y": 0.46},
		{"x": -4.82, "z": -2.62, "w": 0.92, "d": 0.84, "top_y": 0.48},
		# Isole lettura centrali (totalmente staccate dal binario z <= -3.2)
		{"x": -3.05, "z": -0.25, "w": 0.94, "d": 0.90, "top_y": 0.50},
		{"x": -2.15, "z": -0.75, "w": 0.78, "d": 0.74, "top_y": 0.38},
		{"x": 2.55, "z": -0.55, "w": 0.94, "d": 0.74, "top_y": 0.44},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var stop := String(state.get("ladder_stop", "left"))
	var lx := float(LADDER_X.get(stop, -3.36))
	var list: Array[Dictionary] = [
		{"x": lx, "z": -3.26, "w": 1.08, "d": 0.72, "top_y": 0.54},
		{"x": lx, "z": -3.58, "w": 1.08, "d": 0.72, "top_y": 1.08},
		{"x": lx, "z": -3.90, "w": 1.08, "d": 0.74, "top_y": 1.60},
		# Davanzale interno finestra Ovest (raggiungibile da poltrona/sgabello nel 1956)
		{"x": -5.68, "z": -1.25, "w": 0.92, "d": 1.85, "top_y": 1.28},
	]
	if cat_id == "nyx":
		list.append({"x": -4.52, "z": -3.44, "w": 0.98, "d": 0.84, "top_y": 1.02})
		list.append({"x": -4.22, "z": -4.04, "w": 0.98, "d": 0.84, "top_y": 1.54})
		# Doppio 2056: solo se la finestra e' chiusa (Asciutto), la torre di libri e casse e' intatta e scalabile!
		if not bool(state.get("studio_window_open", false)):
			list.append({"x": 4.45, "z": -3.15, "w": 0.92, "d": 0.86, "top_y": 0.62})
			list.append({"x": 4.55, "z": -3.55, "w": 0.84, "d": 0.80, "top_y": 1.24})
			list.append({"x": 4.68, "z": -3.95, "w": 0.84, "d": 0.78, "top_y": 1.88})
			list.append({"x": 4.82, "z": -4.22, "w": 0.98, "d": 0.84, "top_y": 2.42})
		else:
			# Mensola alta Est raggiungibile via liana umida nel 2056 Piovoso
			list.append({"x": 4.82, "z": -4.22, "w": 0.98, "d": 0.84, "top_y": 2.42})
	list.append_array(get_open_drawer_platforms())
	return list


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return [
		{"x": 0.0, "z": BOOKCASE_Z - 0.08, "w": 10.4, "d": 0.96, "max_y": BAY_TOP_Y - 0.16},
		{"x": -1.68, "z": BOOKCASE_Z + 0.02, "w": 0.46, "d": 1.24, "max_y": 2.06},
		{"x": 1.68, "z": -4.88, "w": 0.44, "d": 0.44, "max_y": 2.06},
		{"x": 0.2, "z": 1.25, "w": 2.18, "d": 1.10, "max_y": 0.58},
		{"x": -5.78, "z": 0.65, "w": 0.72, "d": 0.58, "max_y": 2.65},
		{"x": -3.05, "z": -0.25, "w": 0.84, "d": 0.80, "max_y": 0.42},
		{"x": -2.15, "z": -0.75, "w": 0.68, "d": 0.64, "max_y": 0.30},
		{"x": 2.55, "z": -0.55, "w": 0.84, "d": 0.64, "max_y": 0.36},
	]


func get_comfort_spots() -> Array[Dictionary]:
	return [
		{"id": "r2_reading_chair", "pos": Vector3(-3.05, 0.50, -0.25), "radius": 0.85, "era": "both", "label": "Riposa"},
		{"id": "r2_rug_warm", "pos": Vector3(0.20, 0.0, 1.32), "radius": 1.05, "era": "both", "label": "Riposa"},
	]


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	var shared := detect_shared_surface(pos, cat_id, state)
	if not shared.is_empty():
		return shared
	if pos.y <= 0.06:
		if absf(pos.x - 0.2) < 2.52 and absf(pos.z - 1.32) < 2.0:
			return "carpet"
		var dp_ov := Vector2(pos.x + 1.85, pos.z + 0.45)
		var ca := cos(-0.28)
		var sa := sin(-0.28)
		var rx := dp_ov.x * ca - dp_ov.y * sa
		var rz := dp_ov.x * sa + dp_ov.y * ca
		if absf(rx) < 1.18 and absf(rz) < 0.78:
			return "carpet"
		return "parquet"
	if pos.y < 0.65:
		if Vector2(pos.x + 3.05, pos.z + 0.25).length() < 0.56:
			return "carpet"
		if Vector2(pos.x + 2.15, pos.z + 0.75).length() < 0.46:
			return "carpet"
		if Vector2(pos.x - 0.22, pos.z - 2.26).length() < 0.48:
			return "carpet"
		if Vector2(pos.x + 4.82, pos.z + 2.62).length() < 0.54:
			return "carpet"
	if pos.y > BAY_TOP_Y - 0.14 and absf(pos.x - -3.36) < 0.65 and absf(pos.z - BOOKCASE_Z) < 0.56:
		return "box_paper"
	return "wood_furniture"


func update_room(state: Dictionary, timeline_blend: float, elapsed: float, dt: float, feedback: Dictionary) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	_door_is_unlocked_cache = bool(state.get("door_unlocked", false))
	_ruin_transforms.apply(not is_past)
	if _ruin_kit_2056 != null:
		_ruin_kit_2056.update_kit(_door_is_unlocked_cache, not is_past, elapsed)
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	var bois_tex := ProcTextures.boiserie_panels(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	MeshKit.set_surface_albedo_tex(_boiserie_mat, bois_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("lower_wall_mat"), bois_tex)
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	_lamp_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.80, 0.0, 0.84)
	if _desk_cone_mesh != null and _desk_cone_mat != null:
		_desk_cone_mesh.visible = warm_f > 0.08
		_desk_cone_mat.albedo_color = Color(0.84, 0.92, 0.72, clampf(warm_f * (0.026 + 0.004 * sin(elapsed * 2.1)), 0.0, 0.032))
	if _brass_rail_mesh != null:
		var rail_mat: Material = _brass_rail_mesh.material_override
		if rail_mat == null and _brass_rail_mesh.get_surface_override_material_count() > 0:
			rail_mat = _brass_rail_mesh.get_surface_override_material(0)
		if rail_mat is ShaderMaterial:
			(rail_mat as ShaderMaterial).set_shader_parameter("albedo_color", Color(0.80, 0.62, 0.25).lerp(Color(0.24, 0.29, 0.36), timeline_blend))
	if _cw_brass_mat != null:
		var cw_col := Color(0.76, 0.58, 0.26).lerp(Color(0.22, 0.27, 0.34), timeline_blend)
		_cw_brass_mat.albedo_color = cw_col
		_cw_brass_mat.metallic = lerpf(0.80, 0.18, timeline_blend)
		_cw_brass_mat.emission = Color(0.32, 0.24, 0.14).lerp(Color(0.16, 0.24, 0.34), timeline_blend)
		_cw_brass_mat.emission_energy_multiplier = lerpf(0.08, 0.025, timeline_blend)
		if _snagged_cw_2056 != null:
			for ch in _snagged_cw_2056.get_children():
				if ch is MeshInstance3D:
					var cw_mi := ch as MeshInstance3D
					var cw_m: Material = cw_mi.material_override
					if cw_m == null and cw_mi.get_surface_override_material_count() > 0:
						cw_m = cw_mi.get_surface_override_material(0)
					if cw_m is ShaderMaterial:
						(cw_m as ShaderMaterial).set_shader_parameter("albedo_color", cw_col)

	var stop := String(state.get("ladder_stop", "left"))
	var target_x := float(LADDER_X.get(stop, -3.36))
	var books_cleared := bool(state["books_cleared"])
	var cw_freed := bool(state["counterweight_freed"])
	var nb_read := bool(state["notebook_read"])

	if not _state_initialized:
		_state_initialized = true
		_prev_books_cleared = books_cleared
		_prev_cw_freed = cw_freed
		_ladder_cur_x = target_x
		_ladder_node.position.x = _ladder_cur_x
		_book_wedge_intact.visible = not books_cleared
		_book_wedge_intact.position = BOOK_WEDGE_POS
		_book_wedge_intact.rotation = Vector3.ZERO
		_book_wedge_intact.scale = Vector3.ONE
		_book_wedge_scattered.visible = books_cleared
		_snagged_cw_2056.position = CW_START_POS
		_snagged_cw_2056.rotation = Vector3.ZERO
	else:
		if books_cleared and not _prev_books_cleared:
			_start_books_scatter_anim()
		elif not books_cleared and _prev_books_cleared:
			if _books_tween != null and _books_tween.is_valid():
				_books_tween.kill()
			_books_scattering = false
			_ladder_slide_delay = 0.0
			_book_wedge_intact.position = BOOK_WEDGE_POS
			_book_wedge_intact.rotation = Vector3.ZERO
			_book_wedge_intact.scale = Vector3.ONE
			_book_wedge_intact.visible = true
			_book_wedge_scattered.visible = false
		_prev_books_cleared = books_cleared

		if cw_freed and not _prev_cw_freed:
			_start_cw_plunge_anim()
		elif not cw_freed and _prev_cw_freed:
			if _cw_tween != null and _cw_tween.is_valid():
				_cw_tween.kill()
			_cw_falling = false
			_snagged_cw_2056.position = CW_START_POS
			_snagged_cw_2056.rotation = Vector3.ZERO
		_prev_cw_freed = cw_freed

	if _ladder_slide_delay > 0.0:
		_ladder_slide_delay = maxf(0.0, _ladder_slide_delay - dt)
	else:
		var prev_lx := _ladder_cur_x
		_ladder_cur_x = lerpf(_ladder_cur_x, target_x, clampf(dt * 3.2, 0.0, 1.0))
		_ladder_node.position.x = _ladder_cur_x
		# Sbuffi di polvere sotto le rotelle mentre la scala scorre sul binario d'ottone
		if absf(_ladder_cur_x - target_x) > 0.08 and absf(_ladder_cur_x - prev_lx) > 0.002:
			_ladder_dust_timer -= dt
			if _ladder_dust_timer <= 0.0:
				_ladder_dust_timer = 0.14
				_spawn_dust_puff(Vector3(_ladder_cur_x, 0.08, -3.24), Color(0.66, 0.62, 0.56, 0.16), 5, 0.65)

	if _ladder_climb_surf != null:
		_ladder_climb_surf.exit_bottom_pos = Vector3(_ladder_cur_x, 0.0, -2.78)
		_ladder_climb_surf.exit_top_pos = Vector3(_ladder_cur_x, BAY_TOP_Y, BOOKCASE_Z)
		_ladder_climb_surf.set_points([
			Vector3(_ladder_cur_x, 0.12, -3.14),
			Vector3(_ladder_cur_x, BAY_TOP_Y, -4.16),
		])

	for bkey in _beam_bridges_2056.keys():
		var bn: Node3D = _beam_bridges_2056[bkey] as Node3D
		if bn != null:
			bn.visible = (not is_past) and (stop == String(bkey))

	var globe_down: bool = bool(state.get("globe_dropped", false))
	if globe_down and not _prev_globe_dropped:
		_prev_globe_dropped = true
		AudioEngine.play_metal_clank()
		_spawn_impact_burst(Vector3(1.18, 0.14, 1.48), Color(0.46, 0.52, 0.48), Color(0.76, 0.68, 0.46, 0.8), 14, 1.8)
	elif not globe_down:
		_prev_globe_dropped = false
	if _globe_ip_node != null:
		if globe_down:
			_globe_ip_node.position = Vector3(1.18, 0.12, 1.48)
			_globe_ip_node.rotation = Vector3(0.45, 0.82, 1.48)
		elif is_past:
			_globe_ip_node.position = Vector3(0.96, 0.75, 1.02)

	var slide_t := clampf((_ladder_cur_x + 3.36) / 6.72, 0.0, 1.0)
	_counterweight_pulley.position.y = lerpf(1.48, 0.48, slide_t)

	if not _books_scattering:
		_book_wedge_intact.visible = not books_cleared
		_book_wedge_scattered.visible = books_cleared
	_sagging_shelves_2056.visible = not is_past

	if not _cw_falling:
		_snagged_cw_2056.visible = not cw_freed

	var key_taken: bool = bool(state.get("studio_chest_key_taken", false))
	if _studio_chest_key_2056 != null:
		_studio_chest_key_2056.visible = (not is_past) and (not key_taken)
		if _studio_chest_key_2056.visible:
			_studio_chest_key_2056.position = Vector3(2.15, BAY_TOP_Y + 0.14 + 0.03 * sin(elapsed * 2.8), -4.42)
			_studio_chest_key_2056.rotation.y = elapsed * 1.15
	if _studio_chest_key_glint != null:
		_studio_chest_key_glint.emitting = _studio_chest_key_2056 != null and _studio_chest_key_2056.visible

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"study_book_wedge": not books_cleared,
		"study_notebook": not nb_read,
		"study_counterweight": books_cleared and (not cw_freed),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)
	# Segreto Stanza 2: colpisci la pendola nel 1956 e salta al 2056 entro 3s -> rintocco cavernoso + ragnatele + 4 pagine sollevate
	if _clock_hit_1956_timer > 0.0:
		_clock_hit_1956_timer = maxf(0.0, _clock_hit_1956_timer - dt)
	if _web_echo_timer > 0.0:
		_web_echo_timer = maxf(0.0, _web_echo_timer - dt)
	if _prev_era_past and (not is_past) and _clock_hit_1956_timer > 0.0:
		_clock_hit_1956_timer = 0.0
		_web_echo_timer = 2.6
		if not capture_native:
			AudioEngine.play_pendulum_echo_reverb()
		var woke: int = 0
		for pi in range(_secret_echo_pages.size()):
			if woke >= 4:
				break
			var pd: Dictionary = _secret_echo_pages[pi]
			pd["flutter_t"] = 1.65
			pd["dur"] = 1.65 + float(woke) * 0.12
			_secret_echo_pages[pi] = pd
			woke += 1
	_prev_era_past = is_past

	# Pendolo sincronizzato ~1 Hz (un battito al secondo) nel 1956, fermo storto nel 2056
	_pendulum_pivot.rotation.x = sin(elapsed * PI) * 0.24 if is_past else 0.16
	# Sottile fremito delle ragnatele negli angoli (solo 2056, amplificato sull'eco della pendola)
	var web_boost: float = clampf(_web_echo_timer / 2.6, 0.0, 1.0)
	for wi in range(_cobwebs_2056.size()):
		var wn := _cobwebs_2056[wi]
		wn.visible = not is_past
		if not is_past:
			var amp_w := 0.045 + web_boost * 0.16
			wn.rotation.z = sin(elapsed * (2.1 + web_boost * 4.5) + float(wi) * 1.9) * amp_w + sin(elapsed * (4.8 + web_boost * 6.0) + float(wi)) * (0.014 + web_boost * 0.04)
	for pi in range(_secret_echo_pages.size()):
		var pd: Dictionary = _secret_echo_pages[pi]
		var ft: float = float(pd.get("flutter_t", 0.0))
		if ft <= 0.0:
			continue
		var pm := pd.get("mesh") as MeshInstance3D
		if pm == null or not is_instance_valid(pm):
			continue
		var dur: float = float(pd.get("dur", 1.65))
		ft = maxf(0.0, ft - dt)
		var bpos: Vector3 = pd.get("base_pos", Vector3.ZERO) as Vector3
		var brot: Vector3 = pd.get("base_rot", Vector3.ZERO) as Vector3
		var sd: float = float(pd.get("seed", 0.0))
		var u: float = 1.0 - (ft / maxf(0.01, dur))
		var lift: float = sin(u * PI)
		pm.position = bpos + Vector3(sin(u * 5.0 + sd) * 0.08 * lift, lift * 0.22, cos(u * 4.2 + sd) * 0.06 * lift)
		pm.rotation = brot + Vector3(sin(u * 7.2 + sd) * 0.28 * lift, lift * 0.45, cos(u * 6.4 + sd) * 0.26 * lift)
		if ft <= 0.0:
			pm.position = bpos
			pm.rotation = brot
		pd["flutter_t"] = ft
		_secret_echo_pages[pi] = pd
	# Lieve sollevamento periodico del bordo di un foglio sulla scrivania nello spiffero della finestra (1956)
	if _draft_sheet_node != null:
		var draft_wave := maxf(0.0, sin(elapsed * 0.72) * sin(elapsed * 0.29 + 0.8))
		_draft_sheet_node.rotation.z = draft_wave * 0.085 if is_past else 0.0

	# --- ESPANSIONE STANZA 2: Finestra Dual-2056, Libro-Leva/Mappamondo, Poltrona Rossa, Grata Aerea ---
	var win_open: bool = bool(state.get("studio_window_open", false))
	if win_open != _prev_window_open:
		_prev_window_open = win_open
		if not capture_native:
			AudioEngine.play_lock_click()
	if _window_latch_indicator != null:
		_window_latch_indicator.rotation.z = 0.72 if win_open else 0.0
	if _studio_2056_dry != null:
		_studio_2056_dry.visible = (not is_past) and (not win_open)
	if _studio_2056_wet != null:
		_studio_2056_wet.visible = (not is_past) and win_open
	if _dry_note_node != null:
		_dry_note_node.visible = (not is_past) and (not win_open) and (not GameState.has_secret("dry_note"))
	var wet_dr_open: bool = bool(state.get("wet_drawer_opened", false))
	if _wet_drawer_sealed_node != null:
		_wet_drawer_sealed_node.visible = not wet_dr_open
	if _wet_drawer_open_node != null:
		_wet_drawer_open_node.visible = wet_dr_open
	if _wet_relic_node != null:
		_wet_relic_node.visible = (not is_past) and win_open and wet_dr_open and (not GameState.has_secret("wet_relic"))
		if _wet_relic_node.visible:
			_wet_relic_node.rotation.y = elapsed * 1.4
	if _wet_drawer_scratch != null:
		_wet_drawer_scratch.is_scratched = wet_dr_open

	var lever_pulled: bool = bool(state.get("book_lever_pulled", false))
	if lever_pulled and not _prev_book_lever:
		_prev_book_lever = true
		if not capture_native:
			AudioEngine.play_lock_click()
	elif not lever_pulled:
		_prev_book_lever = false
	if _book_lever_node != null:
		_book_lever_node.position.z = lerpf(_book_lever_node.position.z, (BOOKCASE_Z + 0.24) if lever_pulled else (BOOKCASE_Z + 0.42), clampf(dt * 8.0, 0.0, 1.0))
	var globe_unl: bool = bool(state.get("globe_unlocked", false))
	if _globe_upper_dome != null:
		_globe_upper_dome.rotation.x = lerpf(_globe_upper_dome.rotation.x, -1.25 if globe_unl else 0.0, clampf(dt * 6.0, 0.0, 1.0))
	if _globe_gear_node != null:
		_globe_gear_node.visible = globe_unl and (not bool(state.get("globe_gear_taken", false)))
		if _globe_gear_node.visible:
			_globe_gear_node.rotation.y = elapsed * 1.6

	var chair_scr: bool = bool(state.get("study_chair_scratched", false))
	var chair_mem: bool = bool(state.get("study_chair_memory_found", false))
	if _chair_tear_overlay != null:
		_chair_tear_overlay.visible = chair_scr
	if _chair_coin_node != null:
		_chair_coin_node.visible = chair_scr and is_past and (not GameState.has_secret("chair_coin"))
	if _chair_memory_node != null:
		_chair_memory_node.visible = chair_scr and (not is_past) and (not chair_mem)
		if _chair_memory_node.visible:
			_chair_memory_node.position.y = 0.58 + 0.025 * sin(elapsed * 2.6)
	if _chair_scratch_past != null:
		_chair_scratch_past.is_scratched = chair_scr
	if _chair_scratch_future != null:
		_chair_scratch_future.is_scratched = chair_mem

	var vent_open_r2: bool = GameState.air_vent_opened_global
	if vent_open_r2 and not _prev_air_vent_open_r2:
		_prev_air_vent_open_r2 = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not vent_open_r2:
		_prev_air_vent_open_r2 = false
	if _r2_air_vent_closed != null:
		_r2_air_vent_closed.visible = not vent_open_r2
	if _r2_air_vent_open != null:
		_r2_air_vent_open.visible = vent_open_r2
	if _r2_air_vent_scratch != null:
		_r2_air_vent_scratch.is_scratched = vent_open_r2

	var hatch_open_r2: bool = GameState.kitchen_studio_hatch_open
	if hatch_open_r2 and not _prev_hatch_open_r2:
		_prev_hatch_open_r2 = true
		if not capture_native:
			AudioEngine.play_metal_clank()
	elif not hatch_open_r2:
		_prev_hatch_open_r2 = false
	if _r2_hatch_closed != null:
		_r2_hatch_closed.visible = not hatch_open_r2
	if _r2_hatch_open != null:
		_r2_hatch_open.visible = hatch_open_r2
	if _r2_hatch_scratch != null:
		_r2_hatch_scratch.is_scratched = hatch_open_r2


func notify_clock_case_hit(is_future: bool) -> void:
	if not is_future:
		_clock_hit_1956_timer = 3.0


func rattle_puzzle_object(target_id: String, world_pos: Vector3) -> void:
	if target_id.contains("ladder") and _ladder_node != null:
		var base_x := _ladder_node.position.x
		var tw := _ladder_node.create_tween()
		tw.tween_property(_ladder_node, "position:x", base_x + 0.08, 0.05)
		tw.tween_property(_ladder_node, "position:x", base_x - 0.05, 0.06)
		tw.tween_property(_ladder_node, "position:x", base_x + 0.04, 0.05)
		tw.tween_property(_ladder_node, "position:x", base_x, 0.05)
		_spawn_impact_burst(Vector3(base_x + 0.32, 0.12, -3.22), Color(0.54, 0.42, 0.30), Color(0.76, 0.70, 0.58, 0.70), 8, 1.1)
		return
	super.rattle_puzzle_object(target_id, world_pos)


func _start_books_scatter_anim() -> void:
	if _books_tween != null and _books_tween.is_valid():
		_books_tween.kill()
	_books_scattering = true
	_ladder_slide_delay = 0.22
	_book_wedge_intact.visible = true
	_book_wedge_scattered.visible = false
	_book_wedge_intact.position = BOOK_WEDGE_POS
	_book_wedge_intact.rotation = Vector3.ZERO
	_book_wedge_intact.scale = Vector3.ONE
	AudioEngine.play_object_nudge()

	_books_tween = create_tween()
	# 1. Spinta laterale: la pila di libri si inclina e crolla lontano dalle rotelle (0.24s)
	_books_tween.tween_property(_book_wedge_intact, "position", BOOK_WEDGE_POS + Vector3(0.28, 0.08, 0.44), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_books_tween.parallel().tween_property(_book_wedge_intact, "rotation", Vector3(0.78, 0.35, -0.62), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_books_tween.parallel().tween_property(_book_wedge_intact, "scale", Vector3(1.12, 0.64, 1.12), 0.24)
	# 2. Libri sparsi sul parquet + sbuffo carta + avvio scorrimento scala sul binario d'ottone
	_books_tween.tween_callback(func() -> void:
		_books_scattering = false
		_book_wedge_intact.visible = false
		_book_wedge_scattered.visible = true
		_book_wedge_scattered.scale = Vector3(0.86, 0.68, 0.86)
		var pop := create_tween()
		pop.tween_property(_book_wedge_scattered, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_impact_burst(BOOK_WEDGE_POS + Vector3(0.24, 0.12, 0.46), Color(0.56, 0.18, 0.18), Color(0.86, 0.80, 0.68, 0.84), 18, 2.0)
		_spawn_dust_puff(Vector3(_ladder_cur_x + 0.6, 0.35, -3.25), Color(0.82, 0.76, 0.64, 0.22), 9, 1.45)
		AudioEngine.play_book_thud()
		AudioEngine.play_ladder_slide()
		_request_camera_shake(0.065, 0.16, 30)
	)


func _start_cw_plunge_anim() -> void:
	if _cw_tween != null and _cw_tween.is_valid():
		_cw_tween.kill()
	_cw_falling = true
	_snagged_cw_2056.visible = true
	_snagged_cw_2056.position = CW_START_POS
	_snagged_cw_2056.rotation = Vector3.ZERO
	AudioEngine.play_lock_click()

	_cw_tween = create_tween()
	# 1. Scatto di sblocco in cima alla campata destra (0.10s)
	_cw_tween.tween_property(_snagged_cw_2056, "position", CW_START_POS + Vector3(0.08, 0.06, 0.22), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cw_tween.parallel().tween_property(_snagged_cw_2056, "rotation", Vector3(0.28, 0.0, -0.22), 0.10)
	_cw_tween.tween_callback(func() -> void:
		AudioEngine.play_fall_whoosh()
	)
	# 2. Precipitazione metallica (0.44s)
	_cw_tween.tween_property(_snagged_cw_2056, "position:y", 0.20, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cw_tween.parallel().tween_property(_snagged_cw_2056, "position:z", BOOKCASE_Z + 0.60, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cw_tween.parallel().tween_property(_snagged_cw_2056, "rotation", Vector3(1.15, 0.25, -0.75), 0.44)
	# 3. Tonfo metallico + rintocco pendolo + scintille ottone (la porta Est si sblocca!)
	_cw_tween.tween_callback(func() -> void:
		_cw_falling = false
		_snagged_cw_2056.visible = false
		_spawn_impact_burst(Vector3(3.36, 0.26, BOOKCASE_Z + 0.60), Color(0.88, 0.70, 0.28), Color(0.96, 0.88, 0.62, 0.85), 22, 2.6)
		AudioEngine.play_metal_clank()
		AudioEngine.play_clock_knock(true)
		_request_camera_shake(0.09, 0.18, 35)
	)


func get_resonance_points(state: Dictionary, is_future: bool) -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	if not is_future:
		if not bool(state.get("books_cleared", false)):
			pts.append({"pos": Vector3(-0.35, 0.45, -3.55), "color": Color(0.96, 0.78, 0.42)})
		elif not bool(state.get("counterweight_freed", false)):
			pts.append({"pos": Vector3(3.15, 2.25, -4.35), "color": Color(0.96, 0.78, 0.42)})
	else:
		if bool(state.get("books_cleared", false)) and not bool(state.get("counterweight_freed", false)):
			pts.append({"pos": Vector3(3.36, 2.28, -4.40), "color": Color(0.38, 0.78, 0.94)})
		if bool(state.get("books_cleared", false)) and not bool(state.get("studio_chest_key_taken", false)):
			pts.append({"pos": Vector3(2.15, 2.26, -4.42), "color": Color(0.96, 0.78, 0.42)})
		if bool(state.get("counterweight_freed", false)):
			pts.append({"pos": exit_door_pos + Vector3(0.0, 0.85, 0.0), "color": Color(0.38, 0.78, 0.94)})
	# Punti risonanza opzionali (espansione Stanza 2)
	if not is_future:
		if not bool(state.get("book_lever_pulled", false)):
			pts.append({"pos": Vector3(0.25, BAY_TOP_Y + 0.22, BOOKCASE_Z + 0.42), "color": Color(0.96, 0.78, 0.42)})
		if not bool(state.get("study_chair_scratched", false)):
			pts.append({"pos": Vector3(-3.02, 0.55, -0.27), "color": Color(0.96, 0.78, 0.42)})
		pts.append({"pos": Vector3(-5.75, 1.55, -1.25), "color": Color(0.96, 0.78, 0.42)})
	else:
		if not bool(state.get("studio_window_open", false)) and not GameState.has_secret("dry_note"):
			pts.append({"pos": Vector3(4.82, 2.48, -4.22), "color": Color(0.38, 0.78, 0.94)})
		elif bool(state.get("studio_window_open", false)) and not GameState.has_secret("wet_relic"):
			pts.append({"pos": Vector3(-1.05, 0.65, 1.25), "color": Color(0.38, 0.78, 0.94)})
		if bool(state.get("study_chair_scratched", false)) and not bool(state.get("study_chair_memory_found", false)):
			pts.append({"pos": Vector3(-3.02, 0.58, -0.27), "color": Color(0.38, 0.78, 0.94)})
		if not GameState.air_vent_opened_global:
			pts.append({"pos": Vector3(0.0, 2.72, -5.00), "color": Color(0.38, 0.78, 0.94)})
	return pts


func _build_study_verticality() -> void:
	_ensure_era_roots()
	# 1. Scala scorrevole registrata come ClimbableSurface ("wood")
	_ladder_climb_surf = ClimbableSurface.new()
	_ladder_climb_surf.name = "ClimbSlidingLadder"
	_ladder_climb_surf.surface_id = "r2_sliding_ladder"
	_ladder_climb_surf.is_slope = true
	_ladder_climb_surf.era_mask = "both"
	_ladder_climb_surf.material_kind = "wood"
	_ladder_climb_surf.facing_yaw = PI
	_ladder_climb_surf.entry_radius = 1.42
	_ladder_climb_surf.climb_speed = 2.60
	_ladder_climb_surf.has_bottom_exit = true
	_ladder_climb_surf.exit_bottom_pos = Vector3(-3.36, 0.0, -2.78)
	_ladder_climb_surf.has_top_exit = true
	_ladder_climb_surf.exit_top_pos = Vector3(-3.36, BAY_TOP_Y, BOOKCASE_Z)
	_ladder_climb_surf.set_points([Vector3(-3.36, 0.12, -3.14), Vector3(-3.36, BAY_TOP_Y, -4.16)])
	add_child(_ladder_climb_surf)
	register_climbable_surface(_ladder_climb_surf)

	# 2. Tre ponti inclinati distinti su travi crollate del 2056 coerenti con ladder_stop ("left", "center", "right")
	var beam_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.19, 0.15), 0.92))
	for stop_name in ["left", "center", "right"]:
		var bx: float = float(LADDER_X.get(stop_name, 0.0)) + 0.62
		var p_lo := Vector3(bx, 0.06, -2.35)
		var p_hi := Vector3(bx - 0.35, BAY_TOP_Y, -4.18)
		var bridge_root := Node3D.new()
		bridge_root.name = "CollapsedBeamBridge2056_" + String(stop_name)
		bridge_root.visible = false
		future_ruin_root.add_child(bridge_root)
		var mid_b := (p_lo + p_hi) * 0.5
		var b_len := (p_hi - p_lo).length()
		var bm := MeshKit.box(bridge_root, Vector3(0.28, 0.09, b_len), mid_b, beam_mat)
		bm.look_at_from_position(mid_b, p_hi, Vector3.UP)
		_beam_bridges_2056[stop_name] = bridge_root

		var b_surf := ClimbableSurface.new()
		b_surf.name = "ClimbBeamBridge_" + String(stop_name)
		b_surf.surface_id = "r2_beam_" + String(stop_name)
		b_surf.is_slope = true
		b_surf.era_mask = "future"
		b_surf.material_kind = "wood"
		b_surf.entry_radius = 1.38
		b_surf.climb_speed = 2.65
		b_surf.has_bottom_exit = true
		b_surf.exit_bottom_pos = Vector3(bx, 0.0, -2.05)
		b_surf.has_top_exit = true
		b_surf.exit_top_pos = Vector3(float(LADDER_X.get(stop_name, 0.0)), BAY_TOP_Y, BOOKCASE_Z)
		b_surf.set_points([p_lo, p_hi])
		var captured_stop: String = String(stop_name)
		b_surf.active_predicate = func() -> bool:
			return String(GameState.room_state.get("ladder_stop", "left")) == captured_stop
		add_child(b_surf)
		register_climbable_surface(b_surf)

	# 3. Ancoraggi HighPerch sulle campate alte della libreria, scrivania, poltrona e cassa
	register_high_perch("r2_bay_left", Vector3(-3.36, BAY_TOP_Y, BOOKCASE_Z), "both", 1.25, 0.58)
	register_high_perch("r2_bay_center", Vector3(0.0, BAY_TOP_Y, BOOKCASE_Z), "both", 1.25, 0.58)
	register_high_perch("r2_bay_right", Vector3(3.36, BAY_TOP_Y, BOOKCASE_Z), "both", 1.25, 0.58)
	register_high_perch("r2_desk_top", Vector3(0.20, 0.74, 1.25), "both", 1.35, 0.54)
	register_high_perch("r2_armchair", Vector3(-3.05, 0.50, -0.25), "both", 0.95, 0.52)
	register_high_perch("r2_crate", Vector3(2.55, 0.44, -0.55), "both", 0.95, 0.52)

	connect_perch("r2_bay_left", "r2_bay_center", 3.8, 0.64, 0.44, "both")
	connect_perch("r2_bay_center", "r2_bay_left", 3.8, 0.64, 0.44, "both")
	connect_perch("r2_bay_center", "r2_bay_right", 3.8, 0.64, 0.44, "both")
	connect_perch("r2_bay_right", "r2_bay_center", 3.8, 0.64, 0.44, "both")
	connect_perch("r2_desk_top", "r2_armchair", 3.8, 0.62, 0.44, "both")
	connect_perch("r2_armchair", "r2_desk_top", 3.8, 0.66, 0.44, "both")
	connect_perch("r2_desk_top", "r2_crate", 3.2, 0.56, 0.40, "both")
	connect_perch("r2_crate", "r2_desk_top", 3.2, 0.62, 0.42, "both")
	_build_room2_expansions()


func _build_room2_expansions() -> void:
	_ensure_era_roots()
	var brass_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.58, 0.26), 0.32, 0.82), Color(0.56, 0.65, 0.78), 0.25, Color(0.18, 0.18, 0.16))
	var wood_dark_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.19, 0.14), 0.88), Color(0.56, 0.65, 0.78), 0.08, Color(0.12, 0.14, 0.18))
	var iron_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.21, 0.23), 0.64, 0.58), Color(0.45, 0.48, 0.52), 0.35, Color(0.14, 0.15, 0.17))
	var note_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.66, 0.52), 0.88, 0.0, ProcTextures.sheet_music(true)), Color(0.56, 0.65, 0.78), 0.05, Color(0.20, 0.24, 0.30))
	var damp_wood_m := MeshKit.mat(Color(0.14, 0.18, 0.15), 0.94)
	var moss_m := MeshKit.mat(Color(0.18, 0.34, 0.22), 0.92)
	var spore_glow_m := MeshKit.mat(Color(0.26, 0.78, 0.66), 0.42, 0.0, null, Color(0.18, 0.62, 0.54), 0.48)
	var puddle_m := MeshKit.mat(Color(0.12, 0.20, 0.26, 0.72), 0.18, 0.10)
	puddle_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# 1. Indicatore chiavistello finestra Ovest (toggle libero studio_window_open nel 1956)
	_window_latch_indicator = Node3D.new()
	_window_latch_indicator.name = "WestWindowLatch"
	_window_latch_indicator.position = Vector3(-5.98, 1.85, -1.25)
	add_child(_window_latch_indicator)
	MeshKit.box(_window_latch_indicator, Vector3(0.06, 0.22, 0.05), Vector3.ZERO, brass_m, Vector3.ZERO, false)
	MeshKit.box(_window_latch_indicator, Vector3(0.14, 0.04, 0.04), Vector3(0.05, 0.0, 0.0), brass_m, Vector3.ZERO, false)

	# 2. Doppio 2056: Studio2056_Dry (torre asciutta scalabile) vs Studio2056_Wet (crollo + liana + funghi + cassetto gonfio)
	_studio_2056_dry = Node3D.new()
	_studio_2056_dry.name = "Studio2056_Dry"
	_studio_2056_dry.visible = false
	future_ruin_root.add_child(_studio_2056_dry)
	# Torre di casse e grossi tomi asciutti sulla parete Est (porta alla mensola alta Est y=2.42)
	MeshKit.box(_studio_2056_dry, Vector3(0.86, 0.62, 0.78), Vector3(4.45, 0.31, -3.15), wood_dark_m)
	MeshKit.box(_studio_2056_dry, Vector3(0.76, 0.62, 0.70), Vector3(4.55, 0.93, -3.55), wood_dark_m, Vector3(0.0, 0.08, 0.0))
	MeshKit.box(_studio_2056_dry, Vector3(0.72, 0.64, 0.68), Vector3(4.68, 1.56, -3.95), MeshKit.mat(Color(0.24, 0.12, 0.14), 0.88), Vector3(0.0, -0.06, 0.0))
	# Mensola alta Est condivisa tra Dry e Wet
	MeshKit.box(self, Vector3(1.12, 0.06, 0.66), Vector3(4.82, 2.39, -4.22), wood_dark_m)
	_dry_note_node = Node3D.new()
	_dry_note_node.name = "DryShelfNote"
	_dry_note_node.position = Vector3(4.82, 2.45, -4.22)
	_studio_2056_dry.add_child(_dry_note_node)
	MeshKit.box(_dry_note_node, Vector3(0.32, 0.022, 0.24), Vector3.ZERO, note_m, Vector3(0.0, 0.25, 0.0), false)
	MeshKit.cyl(_dry_note_node, 0.036, 0.036, 0.028, Vector3(0.08, 0.015, 0.04), brass_m, Vector3.ZERO, 10, false)

	_studio_2056_wet = Node3D.new()
	_studio_2056_wet.name = "Studio2056_Wet"
	_studio_2056_wet.visible = false
	future_ruin_root.add_child(_studio_2056_wet)
	# Macerie crollate NON scalabili
	MeshKit.box(_studio_2056_wet, Vector3(0.68, 0.18, 0.56), Vector3(4.42, 0.09, -3.12), damp_wood_m, Vector3(0.14, 0.35, -0.18), false)
	MeshKit.box(_studio_2056_wet, Vector3(0.52, 0.12, 0.44), Vector3(4.86, 0.06, -3.48), damp_wood_m, Vector3(-0.08, -0.52, 0.22), false)
	# Pozzanghere e funghi bioluminescenti
	MeshKit.cyl(_studio_2056_wet, 0.92, 0.92, 0.012, Vector3(-4.15, 0.008, -1.18), puddle_m, Vector3.ZERO, 16, false)
	MeshKit.cyl(_studio_2056_wet, 0.68, 0.68, 0.012, Vector3(3.65, 0.008, -2.65), puddle_m, Vector3.ZERO, 14, false)
	for fpos in [Vector3(-4.62, 0.06, -1.42), Vector3(-4.48, 0.05, -1.28), Vector3(4.25, 0.06, -3.65), Vector3(4.55, 0.05, -3.95)]:
		MeshKit.cyl(_studio_2056_wet, 0.025, 0.032, 0.09, fpos, damp_wood_m, Vector3.ZERO, 8, false)
		MeshKit.sphere(_studio_2056_wet, 0.065, fpos + Vector3(0.0, 0.065, 0.0), spore_glow_m, Vector3(1.15, 0.62, 1.15), false)
	# Liana rampicante umida sulla parete Est che collega pavimento -> mensola alta Est
	var vine_pts: Array[Vector3] = [
		Vector3(5.35, 0.05, -3.65),
		Vector3(5.26, 0.85, -3.86),
		Vector3(5.16, 1.65, -4.06),
		Vector3(5.04, 2.42, -4.22),
	]
	for vi in range(vine_pts.size() - 1):
		var a: Vector3 = vine_pts[vi]
		var b: Vector3 = vine_pts[vi + 1]
		var mid := (a + b) * 0.5
		var seg := MeshKit.cyl(_studio_2056_wet, 0.065, 0.085, (b - a).length() + 0.08, mid, moss_m, Vector3.ZERO, 8, false)
		seg.look_at_from_position(mid, b, Vector3.UP)
		seg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var wet_vine_surf := ClimbableSurface.new()
	wet_vine_surf.name = "ClimbWetVineEast"
	wet_vine_surf.surface_id = "r2_wet_vine"
	wet_vine_surf.is_slope = false
	wet_vine_surf.era_mask = "future"
	wet_vine_surf.material_kind = "ivy"
	wet_vine_surf.entry_radius = 1.48
	wet_vine_surf.climb_speed = 2.55
	wet_vine_surf.has_bottom_exit = true
	wet_vine_surf.exit_bottom_pos = Vector3(4.92, 0.0, -3.42)
	wet_vine_surf.has_top_exit = true
	wet_vine_surf.exit_top_pos = Vector3(4.82, 2.42, -4.22)
	wet_vine_surf.set_points(vine_pts)
	wet_vine_surf.active_predicate = func() -> bool:
		return bool(GameState.room_state.get("studio_window_open", false))
	add_child(wet_vine_surf)
	register_climbable_surface(wet_vine_surf)

	# Cassetto laterale della scrivania gonfiato dall'umidita' (grattabile SOLO in 2056 Piovoso)
	_wet_drawer_sealed_node = Node3D.new()
	_wet_drawer_sealed_node.name = "WetSwollenDrawerSealed"
	_wet_drawer_sealed_node.position = Vector3(-0.92, 0.58, 1.25)
	_studio_2056_wet.add_child(_wet_drawer_sealed_node)
	MeshKit.box(_wet_drawer_sealed_node, Vector3(0.08, 0.24, 0.56), Vector3.ZERO, damp_wood_m, Vector3.ZERO, false)
	MeshKit.box(_wet_drawer_sealed_node, Vector3(0.09, 0.05, 0.14), Vector3(-0.02, 0.0, 0.0), iron_m, Vector3.ZERO, false)
	_wet_drawer_open_node = Node3D.new()
	_wet_drawer_open_node.name = "WetSwollenDrawerOpen"
	_wet_drawer_open_node.position = Vector3(-1.08, 0.58, 1.25)
	_wet_drawer_open_node.visible = false
	_studio_2056_wet.add_child(_wet_drawer_open_node)
	MeshKit.box(_wet_drawer_open_node, Vector3(0.32, 0.20, 0.52), Vector3.ZERO, damp_wood_m, Vector3.ZERO, false)
	_wet_relic_node = Node3D.new()
	_wet_relic_node.name = "WetDrawerRelic"
	_wet_relic_node.position = Vector3(-1.12, 0.68, 1.25)
	_wet_relic_node.visible = false
	_studio_2056_wet.add_child(_wet_relic_node)
	MeshKit.sphere(_wet_relic_node, 0.068, Vector3.ZERO, spore_glow_m, Vector3.ONE, false)
	MeshKit.cyl(_wet_relic_node, 0.075, 0.075, 0.018, Vector3.ZERO, brass_m, Vector3(0.0, 0.0, PI * 0.5), 12, false)

	_wet_drawer_scratch = Scratchable.new()
	_wet_drawer_scratch.name = "ScratchWetDrawer"
	_wet_drawer_scratch.scratch_id = "r2_wet_drawer"
	_wet_drawer_scratch.surface_kind = "wood"
	_wet_drawer_scratch.era_mode = "future"
	_wet_drawer_scratch.interact_radius = 1.68
	_wet_drawer_scratch.height_tolerance = 1.25
	_wet_drawer_scratch.particle_color = Color(0.24, 0.34, 0.26)
	_wet_drawer_scratch.position = Vector3(-1.05, 0.45, 1.25)
	_wet_drawer_scratch.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("studio_window_open", false)) and not bool(GameState.room_state.get("wet_drawer_opened", false))
	_wet_drawer_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_wet_drawer_scratch)
	register_scratchable(_wet_drawer_scratch)

	# 3. Libro-Leva sporgente in cima alla libreria centrale (Sol 1956 -> sblocca mappamondo)
	_book_lever_node = Node3D.new()
	_book_lever_node.name = "ProtrudingBookLever"
	_book_lever_node.position = Vector3(0.25, BAY_TOP_Y + 0.14, BOOKCASE_Z + 0.42)
	add_child(_book_lever_node)
	var lever_book_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.16, 0.14), 0.78), Color(0.56, 0.65, 0.78), 0.08, Color(0.18, 0.12, 0.14))
	MeshKit.box(_book_lever_node, Vector3(0.11, 0.28, 0.34), Vector3.ZERO, lever_book_m, Vector3(0.16, 0.0, 0.0), false)
	MeshKit.box(_book_lever_node, Vector3(0.116, 0.022, 0.35), Vector3(0.0, 0.0, 0.0), brass_m, Vector3(0.16, 0.0, 0.0), false)

	# 4. Poltrona rossa grattabile (Sol 1956 -> moneta + strappo -> Nyx 2056 -> Ricordo opzionale)
	_chair_tear_overlay = Node3D.new()
	_chair_tear_overlay.name = "ArmchairTearOverlay"
	_chair_tear_overlay.position = Vector3(-3.02, 0.50, -0.27)
	_chair_tear_overlay.visible = false
	add_child(_chair_tear_overlay)
	MeshKit.box(_chair_tear_overlay, Vector3(0.26, 0.02, 0.09), Vector3(0.0, 0.02, 0.06), MeshKit.mat(Color(0.68, 0.60, 0.46), 0.96), Vector3(0.0, 0.24, 0.0), false)
	MeshKit.box(_chair_tear_overlay, Vector3(0.22, 0.018, 0.06), Vector3(0.04, 0.022, -0.04), MeshKit.mat(Color(0.18, 0.08, 0.09), 0.98), Vector3(0.0, -0.18, 0.0), false)
	_chair_coin_node = Node3D.new()
	_chair_coin_node.position = Vector3(-2.72, 0.06, -0.10)
	_chair_coin_node.visible = false
	add_child(_chair_coin_node)
	MeshKit.cyl(_chair_coin_node, 0.042, 0.042, 0.014, Vector3.ZERO, brass_m, Vector3.ZERO, 12, false)
	_chair_memory_node = Node3D.new()
	_chair_memory_node.position = Vector3(-3.02, 0.58, -0.27)
	_chair_memory_node.visible = false
	add_child(_chair_memory_node)
	MeshKit.sphere(_chair_memory_node, 0.06, Vector3.ZERO, spore_glow_m, Vector3.ONE, false)

	_chair_scratch_past = Scratchable.new()
	_chair_scratch_past.name = "ScratchRedChairPast"
	_chair_scratch_past.scratch_id = "r2_chair_scratch_past"
	_chair_scratch_past.surface_kind = "cloth"
	_chair_scratch_past.era_mode = "past"
	_chair_scratch_past.interact_radius = 1.65
	_chair_scratch_past.height_tolerance = 1.25
	_chair_scratch_past.particle_color = Color(0.62, 0.20, 0.22)
	_chair_scratch_past.position = Vector3(-3.02, 0.45, -0.27)
	_chair_scratch_past.enabled_condition = func() -> bool:
		return not bool(GameState.room_state.get("study_chair_scratched", false))
	_chair_scratch_past.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_chair_scratch_past)
	register_scratchable(_chair_scratch_past)

	_chair_scratch_future = Scratchable.new()
	_chair_scratch_future.name = "ScratchRedChairFuture"
	_chair_scratch_future.scratch_id = "r2_chair_scratch_future"
	_chair_scratch_future.surface_kind = "cloth"
	_chair_scratch_future.era_mode = "future"
	_chair_scratch_future.interact_radius = 1.65
	_chair_scratch_future.height_tolerance = 1.25
	_chair_scratch_future.particle_color = Color(0.46, 0.42, 0.48)
	_chair_scratch_future.position = Vector3(-3.02, 0.45, -0.27)
	_chair_scratch_future.enabled_condition = func() -> bool:
		return bool(GameState.room_state.get("study_chair_scratched", false)) and not bool(GameState.room_state.get("study_chair_memory_found", false))
	_chair_scratch_future.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_chair_scratch_future)
	register_scratchable(_chair_scratch_future)

	# 5. Grata di aerazione aerea sulla parete Nord sopra la libreria centrale (shortcut bidirezionale <-> Stanza 1)
	var vent_pos := Vector3(0.0, 2.72, -5.08)
	var vent_frame := Node3D.new()
	vent_frame.name = "AirVentFrameR2"
	vent_frame.position = vent_pos
	add_child(vent_frame)
	MeshKit.box(vent_frame, Vector3(0.68, 0.48, 0.08), Vector3.ZERO, iron_m, Vector3.ZERO, false)
	_r2_air_vent_closed = Node3D.new()
	_r2_air_vent_closed.name = "AirVentClosedR2"
	vent_frame.add_child(_r2_air_vent_closed)
	for vi in range(4):
		MeshKit.box(_r2_air_vent_closed, Vector3(0.56, 0.036, 0.09), Vector3(0.0, -0.14 + float(vi) * 0.095, 0.02), iron_m, Vector3(0.28, 0.0, 0.0), false)
	_r2_air_vent_open = Node3D.new()
	_r2_air_vent_open.name = "AirVentOpenR2"
	_r2_air_vent_open.visible = false
	vent_frame.add_child(_r2_air_vent_open)
	MeshKit.box(_r2_air_vent_open, Vector3(0.54, 0.36, 0.04), Vector3(0.0, 0.0, 0.03), MeshKit.mat(Color(0.04, 0.06, 0.09), 0.96), Vector3.ZERO, false)
	MeshKit.box(_r2_air_vent_open, Vector3(0.56, 0.38, 0.05), Vector3(0.0, -0.26, 0.14), iron_m, Vector3(1.15, 0.0, 0.0), false)

	_r2_air_vent_scratch = Scratchable.new()
	_r2_air_vent_scratch.name = "ScratchAirVentR2"
	_r2_air_vent_scratch.scratch_id = "r2_air_vent"
	_r2_air_vent_scratch.surface_kind = "metal"
	_r2_air_vent_scratch.era_mode = "future"
	_r2_air_vent_scratch.interact_radius = 1.65
	_r2_air_vent_scratch.height_tolerance = 1.35
	_r2_air_vent_scratch.particle_color = Color(0.58, 0.36, 0.24)
	_r2_air_vent_scratch.position = Vector3(0.0, BAY_TOP_Y + 0.18, BOOKCASE_Z)
	_r2_air_vent_scratch.enabled_condition = func() -> bool:
		return not GameState.air_vent_opened_global
	_r2_air_vent_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_r2_air_vent_scratch)
	register_scratchable(_r2_air_vent_scratch)

	# 6. Passavivande / Shortcut Aereo con Stanza 3 sulla parete Est in quota (6.18, 2.76, -4.22)
	var kh_frame := Node3D.new()
	kh_frame.name = "StudioKitchenHatchR2"
	kh_frame.position = Vector3(6.18, 2.76, -4.22)
	kh_frame.rotation.y = -PI * 0.5
	add_child(kh_frame)
	MeshKit.box(kh_frame, Vector3(0.76, 0.62, 0.08), Vector3.ZERO, wood_dark_m, Vector3.ZERO, false)
	_r2_hatch_closed = Node3D.new()
	kh_frame.add_child(_r2_hatch_closed)
	MeshKit.box(_r2_hatch_closed, Vector3(0.64, 0.50, 0.06), Vector3(0.0, 0.0, 0.02), iron_m, Vector3.ZERO, false)
	_r2_hatch_open = Node3D.new()
	_r2_hatch_open.visible = false
	kh_frame.add_child(_r2_hatch_open)
	MeshKit.box(_r2_hatch_open, Vector3(0.62, 0.48, 0.04), Vector3(0.0, 0.0, 0.03), MeshKit.mat(Color(0.04, 0.06, 0.09), 0.98), Vector3.ZERO, false)
	MeshKit.box(_r2_hatch_open, Vector3(0.64, 0.48, 0.05), Vector3(0.0, -0.28, 0.18), iron_m, Vector3(1.22, 0.0, 0.0), false)

	_r2_hatch_scratch = Scratchable.new()
	_r2_hatch_scratch.name = "ScratchKitchenHatchR2"
	_r2_hatch_scratch.scratch_id = "r2_kitchen_hatch"
	_r2_hatch_scratch.surface_kind = "metal"
	_r2_hatch_scratch.era_mode = "future"
	_r2_hatch_scratch.interact_radius = 1.65
	_r2_hatch_scratch.height_tolerance = 1.35
	_r2_hatch_scratch.particle_color = Color(0.58, 0.36, 0.24)
	_r2_hatch_scratch.position = Vector3(5.05, 2.52, -4.22)
	_r2_hatch_scratch.enabled_condition = func() -> bool:
		return not GameState.kitchen_studio_hatch_open
	_r2_hatch_scratch.scratched.connect(func(cat_id: String, sid: String) -> void:
		GameState.apply_interaction(cat_id, sid)
	)
	add_child(_r2_hatch_scratch)
	register_scratchable(_r2_hatch_scratch)

	register_high_perch("r2_east_shelf", Vector3(4.82, 2.42, -4.22), "both", 1.05, 0.58)
	connect_perch("r2_bay_right", "r2_east_shelf", 2.4, 0.65, 0.40, "both")
	connect_perch("r2_east_shelf", "r2_bay_right", 2.4, 0.45, 0.36, "both")



