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
var _sconce_shade_mat: StandardMaterial3D

var _state_initialized: bool = false
var _prev_seeds_dropped: bool = false
var _jar_falling: bool = false
var _jar_tween: Tween
var _vine_grow_played: bool = false
var _prev_crank_pulled: bool = false
var _crank_animating: bool = false
var _crank_tween: Tween


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-1.85, 0.0, 2.55)
	spawn_nyx = Vector3(1.55, 0.0, 2.55)
	exit_door_pos = Vector3(5.56, 0.0, 1.85)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# 1. Pavimento a piastrelle a scacchiera vintage (bordeaux/crema calda 1956 <-> ardesia/blu-grigio crepato 2056)
	_floor_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.86), 0.92, 0.0, ProcTextures.kitchen_tile(false)))
	_floor_mat.roughness = 0.92
	_floor_mat.metallic = 0.0
	_floor_mat.metallic_specular = 0.05
	_floor_mat.uv1_scale = Vector3(4.6, 4.0, 1.0)

	var oak_tex := ProcTextures.wood_grain(Color(0.46, 0.30, 0.18), Color(0.30, 0.19, 0.11))
	var walnut_tex := ProcTextures.wood_grain(Color(0.30, 0.19, 0.12), Color(0.18, 0.11, 0.07))
	var oak := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.96, 0.92, 0.86), 0.82, 0.0, oak_tex))
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.84), 0.84, 0.0, walnut_tex))
	var dark_trim := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.20, 0.13, 0.09), 0.88, 0.0))
	var iron := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.15, 0.15, 0.16), 0.66, 0.56))
	var copper := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.38, 0.20), 0.24, 0.86))
	var brass := MeshKit.mat(Color(0.84, 0.66, 0.28), 0.22, 0.88)
	var ceramic_cream := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.80, 0.72), 0.34))
	var ceramic_sage := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.56, 0.46), 0.38))
	var stone_sink := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.68, 0.64, 0.58), 0.72))

	# 2. Guscio architettonico a tutta altezza (6.8u, maioliche chiare in basso, carta/intonaco caldo sopra)
	_wall_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.89, 0.78), 0.92, 0.0, ProcTextures.wallpaper_1956(false)))
	_wall_mat.uv1_scale = Vector3(3.4, 2.1, 1.0)
	var dado_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.80, 0.72), 0.82, 0.0, ProcTextures.kitchen_dado_tile()))
	dado_mat.uv1_scale = Vector3(6.4, 1.6, 1.0)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, _floor_mat, dado_mat, _wall_mat, dark_trim, 1.32, 6.8, true, ageable_materials)

	# 3. Finestra principale incassata sul muro Nord (fascio di luce verso la pozzanghera a (1.88, 0, -0.35))
	_add_window(Vector3(0.95, 2.74, -hd + 0.02), 0.0, 2.08, 2.16, {
		"curtains": true,
		"curtain_color": Color(0.74, 0.66, 0.52),
		"shaft_length": 6.6,
		"shaft_tilt_x": 0.50,
		"shaft_yaw_y": 0.22,
		"pool_dist": 4.25,
		"dust_count": 14,
		"shaft_strength": 1.15,
	})
	_add_painting(Vector3(-5.95 + 0.03, 2.62, -1.65), PI * 0.5, Vector2(0.86, 0.66), 1, 0.16)
	_add_painting(Vector3(3.45, 2.72, -hd + 0.03), 0.0, Vector2(0.82, 0.64), 0, -0.15)
	_add_plaster_patch(Vector3(-2.35, 3.65, -hd + 0.03), 0.0, Vector2(1.05, 0.88))
	_add_plaster_patch(Vector3(3.15, 3.85, -hd + 0.03), 0.0, Vector2(0.98, 0.82))

	# 4. Doppia porta d'uscita sul muro Est a livello pavimento (chiarissima e mai sospesa!)
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, 1.85), -PI * 0.5)

	# =========================================================================
	# ZONA FOCALE 1: Isola / Tavolo rustico centrale + Sgabello + Barattolo Semi
	# =========================================================================
	_add_contact_shadow(Vector2(2.96, 1.62), Vector3(-0.35, 0.006, 0.55), 0.48)
	ModelKit.place_polyhaven(self, "WoodenTable_03", Vector3(2.60, 0.78, 1.28), Vector3(-0.35, 0.0, 0.55), 0.0, ageable_materials)
	var island := Node3D.new()
	island.position = Vector3(-0.35, 0.0, 0.55)
	add_child(island)
	var linen_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.94, 0.0, ProcTextures.fabric_weave(Color(0.68, 0.60, 0.48))))
	MeshKit.box(island, Vector3(0.92, 0.012, 1.18), Vector3(-0.56, 0.786, 0.0), linen_mat, Vector3.ZERO, false)
	MeshKit.box(island, Vector3(0.56, 0.030, 0.36), Vector3(-0.62, 0.805, 0.14), oak, Vector3(0.0, 0.06, 0.0), false)
	MeshKit.cyl(island, 0.16, 0.11, 0.11, Vector3(-0.08, 0.835, -0.22), copper, Vector3.ZERO, 16, false)
	for pi in range(2):
		MeshKit.cyl(island, 0.135, 0.105, 0.022, Vector3(-0.98, 0.802 + float(pi) * 0.022, -0.26), ceramic_cream, Vector3.ZERO, 16, false)
	# Ripiano inferiore a doghe sotto l'isola + ciotola in ceramica e cucchiaio di legno
	for slz in [-0.36, -0.18, 0.0, 0.18, 0.36]:
		MeshKit.box(island, Vector3(2.12, 0.026, 0.12), Vector3(0.0, 0.24, slz), oak, Vector3.ZERO, false)
	MeshKit.cyl(island, 0.19, 0.12, 0.14, Vector3(-0.42, 0.32, 0.08), ceramic_cream, Vector3.ZERO, 16, false)
	MeshKit.cyl(island, 0.012, 0.010, 0.32, Vector3(-0.34, 0.38, 0.12), oak, Vector3(0.28, 0.4, -0.58), 8, false)

	# Sgabello solido a sinistra dell'isola per salire comodamente (-2.15, 0, 0.85, top 0.44)
	_add_contact_shadow(Vector2(0.90, 0.84), Vector3(-2.15, 0.006, 0.85), 0.42)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.76, 0.44, 0.72), Vector3(-2.15, 0.0, 0.85), 0.08, ageable_materials)

	# Oggetto Enigma 1 (Sol 1956): Barattolo di vetro con semi & ghiande sul bordo Est dell'isola
	var jar_glass := MeshKit.mat(Color(0.84, 0.62, 0.28), 0.16, 0.08, null, Color(0.52, 0.36, 0.12), 0.16)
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

	# Cocci di vetro, terra e semi sparsi esattamente nel punto d'impatto (1.88, 0.0, -0.35)
	_seeds_jar_broken = Node3D.new()
	_seeds_jar_broken.position = JAR_IMPACT_POS
	_seeds_jar_broken.visible = false
	add_child(_seeds_jar_broken)
	MeshKit.cyl(_seeds_jar_broken, 0.34, 0.34, 0.018, Vector3(0.0, 0.010, 0.0), MeshKit.mat(Color(0.20, 0.14, 0.10), 0.96), Vector3.ZERO, 14, false)
	MeshKit.box(_seeds_jar_broken, Vector3(0.18, 0.032, 0.14), Vector3(0.14, 0.020, 0.08), jar_glass, Vector3(0.16, 0.55, 0.22), false)
	MeshKit.box(_seeds_jar_broken, Vector3(0.16, 0.028, 0.12), Vector3(-0.15, 0.018, -0.07), jar_glass, Vector3(-0.18, -0.42, 0.15), false)
	MeshKit.cyl(_seeds_jar_broken, 0.11, 0.11, 0.036, Vector3(0.24, 0.022, -0.14), copper, Vector3(0.24, 0.4, 0.35), 14, false)
	for si in range(5):
		var sang := float(si) * 1.26 + 0.3
		var sr := 0.10 + float(si % 3) * 0.075
		MeshKit.sphere(_seeds_jar_broken, 0.036, Vector3(cos(sang) * sr, 0.026, sin(sang) * sr), acorn_mat, Vector3(1.0, 0.85, 1.2), false)

	# =========================================================================
	# ZONA FOCALE 2: Stufa a legna iconica in ghisa + canna fumaria (Nord-Ovest)
	# =========================================================================
	var stove := Node3D.new()
	stove.position = Vector3(-3.85, 0.0, -4.42)
	add_child(stove)
	_add_contact_shadow(Vector2(2.30, 1.48), Vector3(-3.85, 0.006, -4.42), 0.50)
	_stove_fire_mat = MeshKit.mat(Color(0.88, 0.36, 0.10), 0.65, 0.0, null, Color(0.94, 0.38, 0.10), 0.86)
	ModelKit.place(stove, "kitchenStove", Vector3(1.92, 0.96, 1.12), Vector3.ZERO, 0.0, ageable_materials, {
		"metal": iron,
		"wood": iron,
		"metalDark": iron,
		"glass": _stove_fire_mat,
	})
	# Canna fumaria in ghisa che sale pulita fino al soffitto (mai interrotta!)
	MeshKit.cyl(stove, 0.125, 0.125, 5.55, Vector3(-0.56, 3.70, -0.32), iron, Vector3.ZERO, 14)
	MeshKit.cyl(stove, 0.165, 0.165, 0.09, Vector3(-0.56, 0.99, -0.32), brass, Vector3.ZERO, 14)
	MeshKit.cyl(stove, 0.155, 0.155, 0.08, Vector3(-0.56, 2.85, -0.32), iron, Vector3.ZERO, 14)
	# Piastre circolari della stufa + bollitore in rame lucido con manico ad arco + pentola con manici
	for bpx in [-0.46, 0.36]:
		MeshKit.cyl(stove, 0.22, 0.23, 0.018, Vector3(bpx, 0.968, 0.06), iron, Vector3.ZERO, 16, false)
	MeshKit.box(stove, Vector3(0.56, 0.34, 0.025), Vector3(-0.22, 0.56, 0.56), brass, Vector3.ZERO, false)
	MeshKit.box(stove, Vector3(0.46, 0.24, 0.032), Vector3(-0.22, 0.56, 0.565), _stove_fire_mat, Vector3.ZERO, false)
	MeshKit.cyl(stove, 0.15, 0.20, 0.22, Vector3(0.36, 1.07, 0.05), copper, Vector3.ZERO, 16)
	MeshKit.sphere(stove, 0.028, Vector3(0.36, 1.20, 0.05), brass, Vector3.ONE, false)
	MeshKit.cyl(stove, 0.012, 0.012, 0.22, Vector3(0.36, 1.24, 0.05), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	MeshKit.cyl(stove, 0.026, 0.036, 0.18, Vector3(0.55, 1.13, 0.05), copper, Vector3(0.0, 0.0, -0.75), 10)
	MeshKit.cyl(stove, 0.18, 0.18, 0.16, Vector3(-0.18, 1.04, 0.12), iron, Vector3.ZERO, 16)
	MeshKit.cyl(stove, 0.19, 0.19, 0.03, Vector3(-0.18, 1.13, 0.12), copper, Vector3.ZERO, 16)
	MeshKit.sphere(stove, 0.024, Vector3(-0.18, 1.16, 0.12), brass, Vector3.ONE, false)
	for phx in [-0.39, 0.03]:
		MeshKit.cyl(stove, 0.012, 0.012, 0.08, Vector3(phx, 1.08, 0.12), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)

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

	# Vapore leggero dal bollitore (solo 1956)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	steam_mat.albedo_color = Color(0.94, 0.90, 0.84, 0.24)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_kettle_steam_particles = CPUParticles3D.new()
	_kettle_steam_particles.position = Vector3(-3.32, 1.24, -4.36)
	_kettle_steam_particles.amount = 6
	_kettle_steam_particles.lifetime = 3.2
	_kettle_steam_particles.speed_scale = 0.65
	_kettle_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_kettle_steam_particles.emission_box_extents = Vector3(0.08, 0.04, 0.08)
	_kettle_steam_particles.direction = Vector3(0.0, 1.0, 0.0)
	_kettle_steam_particles.spread = 14.0
	_kettle_steam_particles.gravity = Vector3(0.0, 0.02, 0.0)
	_kettle_steam_particles.initial_velocity_min = 0.06
	_kettle_steam_particles.initial_velocity_max = 0.14
	var steam_mesh := QuadMesh.new()
	steam_mesh.size = Vector2(0.14, 0.14)
	_kettle_steam_particles.mesh = steam_mesh
	_kettle_steam_particles.material_override = steam_mat
	_kettle_steam_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_kettle_steam_particles)

	# Gruppo cenere fredda 2056 davanti alla stufa
	_stove_ash_group_2056 = Node3D.new()
	_stove_ash_group_2056.visible = false
	stove.add_child(_stove_ash_group_2056)
	var ash_m := MeshKit.mat(Color(0.24, 0.25, 0.28), 0.98)
	MeshKit.cyl(_stove_ash_group_2056, 0.36, 0.44, 0.035, Vector3(0.0, 0.018, 0.64), ash_m, Vector3.ZERO, 12, false)

	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.78, 0.72), 0.95, 0.0, ProcTextures.salon_rug(false)))
	_rug_mesh = MeshKit.plane(self, Vector2(1.95, 0.82), Vector3(-3.85, 0.018, -3.28), rug_mat, Vector3(0.0, 0.024, 0.0))

	# =========================================================================
	# ZONA FOCALE 3: Lavello rustico e piano da lavoro sotto la finestra Nord
	# =========================================================================
	var sink_root := Node3D.new()
	sink_root.position = Vector3(0.95, 0.0, -4.52)
	add_child(sink_root)
	_add_contact_shadow(Vector2(2.48, 1.16), Vector3(0.95, 0.006, -4.52), 0.46)
	# Base credenza con ante incassate e piano in pietra chiara
	MeshKit.box(sink_root, Vector3(2.20, 0.76, 0.90), Vector3(0.0, 0.38, 0.0), oak)
	for dx in [-0.66, 0.0, 0.66]:
		MeshKit.box(sink_root, Vector3(0.56, 0.56, 0.04), Vector3(dx, 0.38, 0.45), walnut)
		MeshKit.sphere(sink_root, 0.026, Vector3(dx + 0.16, 0.42, 0.49), brass, Vector3.ONE, false)
	MeshKit.box(sink_root, Vector3(2.26, 0.08, 0.96), Vector3(0.0, 0.80, 0.0), stone_sink)
	# Vasca lavello in ceramica + rubinetto d'ottone a collo di cigno
	MeshKit.box(sink_root, Vector3(0.84, 0.06, 0.56), Vector3(0.0, 0.85, -0.02), ceramic_cream)
	MeshKit.box(sink_root, Vector3(0.72, 0.03, 0.44), Vector3(0.0, 0.87, -0.02), MeshKit.mat(Color(0.24, 0.28, 0.30), 0.55), Vector3.ZERO, false)
	MeshKit.cyl(sink_root, 0.024, 0.028, 0.34, Vector3(0.0, 1.02, -0.34), brass, Vector3.ZERO, 10)
	MeshKit.cyl(sink_root, 0.020, 0.020, 0.22, Vector3(0.0, 1.18, -0.24), brass, Vector3(PI * 0.5, 0.0, 0.0), 10)
	MeshKit.cyl(sink_root, 0.018, 0.018, 0.09, Vector3(0.0, 1.14, -0.14), brass, Vector3.ZERO, 10)
	# Scolapiatti con piatti e brocca in ceramica
	for dsi in range(4):
		MeshKit.cyl(sink_root, 0.14, 0.14, 0.020, Vector3(-0.78 + float(dsi) * 0.07, 0.96, -0.06), ceramic_cream, Vector3(0.0, 0.0, PI * 0.5), 14, false)
	MeshKit.cyl(sink_root, 0.075, 0.11, 0.24, Vector3(0.76, 0.96, -0.10), ceramic_sage, Vector3.ZERO, 14, false)
	# Secchio in legno sul pavimento vicino al lavello
	MeshKit.cyl(self, 0.19, 0.15, 0.30, Vector3(-0.48, 0.15, -4.35), oak, Vector3.ZERO, 14)
	MeshKit.cyl(self, 0.194, 0.194, 0.025, Vector3(-0.48, 0.22, -4.35), iron, Vector3.ZERO, 14, false)
	MeshKit.cyl(self, 0.168, 0.168, 0.025, Vector3(-0.48, 0.08, -4.35), iron, Vector3.ZERO, 14, false)

	# Credenza bassa decorativa lungo il muro Ovest (chiara, solida, zero mensole buie)
	_add_contact_shadow(Vector2(1.24, 1.98), Vector3(-5.52, 0.006, 0.55), 0.44)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.66, 0.76, 0.96), Vector3(-5.52, 0.0, 0.55), PI * 0.5, ageable_materials)
	MeshKit.cyl(self, 0.15, 0.11, 0.025, Vector3(-5.48, 0.775, 0.18), ceramic_cream, Vector3.ZERO, 14, false)
	MeshKit.cyl(self, 0.14, 0.18, 0.22, Vector3(-5.52, 0.87, 0.88), copper, Vector3.ZERO, 14, false)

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
	var spice_amber := MeshKit.mat(Color(0.76, 0.44, 0.16), 0.26, 0.06)
	var spice_herb := MeshKit.mat(Color(0.34, 0.48, 0.28), 0.34, 0.04)
	for sj_idx in range(3):
		var sjz := -0.05 + float(sj_idx) * 0.22
		var sjm: Material = spice_amber if sj_idx % 2 == 0 else spice_herb
		MeshKit.cyl(pantry, 0.052, 0.052, 0.14 + float(sj_idx % 2) * 0.03, Vector3(-0.22, 1.07, sjz), sjm, Vector3.ZERO, 10, false)
		MeshKit.cyl(pantry, 0.055, 0.055, 0.024, Vector3(-0.22, 1.16 + float(sj_idx % 2) * 0.015, sjz), copper, Vector3.ZERO, 10, false)

	# Piccolo sgabello rustico ai piedi della dispensa
	_add_contact_shadow(Vector2(0.80, 0.76), Vector3(4.18, 0.006, -1.65), 0.38)
	ModelKit.place_polyhaven(self, "Ottoman_01", Vector3(0.68, 0.44, 0.64), Vector3(4.18, 0.0, -1.65), -0.22, ageable_materials)

	# Applique calda a muro sopra la dispensa (illumina la credenza nel 1956)
	_sconce_shade_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.88, 0.72, 0.46), 0.78, 0.0, null, Color(0.88, 0.62, 0.28), 0.74))
	MeshKit.box(self, Vector3(0.06, 0.22, 0.14), Vector3(hw - 0.08, 2.75, -0.45), brass, Vector3.ZERO, false)
	MeshKit.cyl(self, 0.10, 0.18, 0.18, Vector3(hw - 0.26, 2.78, -0.45), _sconce_shade_mat, Vector3.ZERO, 12, false)

	# Oggetto Enigma 2 (Nyx 2056): Manovella d'ottone in cima alla dispensa + contrappeso e catena verso la porta Est!
	var crank_base := Node3D.new()
	crank_base.position = Vector3(5.22, 2.02, -2.65)
	add_child(crank_base)
	var crank_brass := MeshKit.mat(Color(0.90, 0.72, 0.30), 0.20, 0.88, null, Color(0.55, 0.42, 0.16), 0.22)
	var handle_red := MeshKit.mat(Color(0.68, 0.18, 0.16), 0.62)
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
	# 5. ILLUMINAZIONE SCENOGRAFICA BILANCIATA (1956 stufa +/-8% + wall-wash | 2056 luna + finestra/funghi)
	# =========================================================================
	_add_warm_spot(Vector3(-3.65, 1.25, -3.95), Vector3(-1.15, 0.0, -0.55), Color(1.0, 0.56, 0.20), 2.55, 6.8, 62.0, 1.50, true, true)
	_add_warm_light(Vector3(-3.65, 0.92, -3.55), Color(1.0, 0.58, 0.22), 1.48, 4.6, 1.50, false, 0.42, true)
	_add_warm_light(Vector3(-3.65, 2.40, -4.25), Color(1.0, 0.62, 0.26), 1.20, 6.4, 1.48, false, 0.12, true)
	_add_warm_light(Vector3(-0.35, 2.20, 0.55), Color(1.0, 0.76, 0.42), 1.65, 5.8, 1.45, false, 0.36)
	_add_warm_light(Vector3(4.25, 2.45, -1.65), Color(1.0, 0.74, 0.38), 1.55, 5.4, 1.48, false, 0.38)
	_add_warm_light(Vector3(0.45, 1.55, 0.35), Color(1.0, 0.74, 0.46), 0.58, 9.2, 1.45, false, 0.14)
	_add_lamp_halo(Vector3(-3.85, 0.62, -4.05), Color(0.96, 0.54, 0.20), 0.98, 0.18)
	_add_lamp_halo(Vector3(hw - 0.30, 2.75, -0.45), Color(0.96, 0.76, 0.40), 0.82, 0.17)

	_add_moon_spot(Vector3(0.95, 3.40, -4.65), Vector3(2.35, 0.0, -0.55), Color(0.64, 0.80, 0.98), 1.94, 12.8, 56.0, 1.30, true)
	_add_moon_light(Vector3(0.95, 2.65, -4.35), Color(0.46, 0.66, 0.94), 0.56, 6.4, 1.45, 0.12)
	_add_moon_light(Vector3(3.15, 1.35, -1.65), Color(0.44, 0.60, 0.80), 0.30, 9.2, 1.48, 0.18)
	_add_moon_light(Vector3(-4.65, 1.00, -3.75), Color(0.24, 0.78, 0.62), 0.36, 4.4, 1.55, 0.10)
	_add_moon_light(Vector3(3.65, 1.25, -2.25), Color(0.22, 0.74, 0.60), 0.36, 4.6, 1.55, 0.10)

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
	# --- 1956: Cucina calda e vissuta ---
	PostApocKit.add_firewood_and_poker(past_decor_root, Vector3(-2.45, 0.0, -4.35), 0.18, ageable_materials)
	PostApocKit.add_tea_set(past_decor_root, Vector3(0.18, 0.78, 0.76), 0.28, ageable_materials)
	PostApocKit.add_candlestick(past_decor_root, Vector3(-0.98, 0.78, 0.82), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(5.12, 0.0, 1.85), PI * 0.5, Vector2(1.48, 0.74), Color(0.30, 0.22, 0.18), ageable_materials)
	PostApocKit.add_folded_throw(past_decor_root, Vector3(-2.15, 0.44, 0.85), 0.25, Color(0.48, 0.26, 0.22), ageable_materials)
	ModelKit.place_polyhaven(past_decor_root, "potted_plant_04", Vector3(0.72, 1.12, 0.72), Vector3(3.65, 0.0, -4.45), 0.35, ageable_materials, true)

	# --- 2056: Natura & umidita dalla finestra Nord che alimenta i semi! ---
	PostApocKit.add_ash_wood_2056(future_ruin_root, Vector3(-2.45, 0.0, -4.35), 0.18)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.25, 0.0, -3.55), 1.04, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(4.95, 0.0, 3.55), 0.96, true)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(3.65, 0.0, -4.45), 0.45)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(3.45, 0.0, -4.82), -0.14, Vector2(0.74, 0.56))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(-4.15, 0.0, 3.25), 0.62)
	# Usura 2056: sportello scardinato appoggiato di sbieco alla base della dispensa
	MeshKit.box(future_ruin_root, Vector3(0.05, 0.66, 0.64), Vector3(4.66, 0.34, -3.26), walnut, Vector3(0.18, 0.32, -0.24), false)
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

	# Signifier discreti sui soli oggetti attivi dell'enigma
	_register_puzzle_signifier("kitchen_seeds_jar", _seeds_jar_intact, Vector3(0.0, 0.40, 0.0), "past")
	_register_puzzle_signifier("kitchen_pantry_crank", _pantry_crank_pivot, Vector3(0.0, 0.38, 0.0), "future")


func _build_kitchen_vine_ramp_2056(root: Node3D) -> void:
	# Corteccia umida scura + radici nodose muschiate + funghi a mensola scultorei (zero palo dritto o dischi piatti!)
	var bark_tex := ProcTextures.wood_grain(Color(0.18, 0.13, 0.09), Color(0.08, 0.06, 0.05))
	var bark := MeshKit.mat(Color(0.40, 0.34, 0.28), 0.94, 0.0, bark_tex)
	var bark_moss := MeshKit.mat(Color(0.09, 0.17, 0.13), 0.95)
	var bark_dark := MeshKit.mat(Color(0.11, 0.09, 0.08), 0.96)
	var shelf_wood := MeshKit.mat(Color(0.12, 0.15, 0.12), 0.88)
	var moss_cap_dark := MeshKit.mat(Color(0.070, 0.142, 0.118), 0.90)
	var moss_cap_sage := MeshKit.mat(Color(0.095, 0.182, 0.150), 0.88)
	var leaf_dark := MeshKit.mat(Color(0.062, 0.132, 0.112), 0.91)
	var cap_glow := MeshKit.mat(Color(0.18, 0.42, 0.36), 0.76, 0.0, null, Color(0.22, 0.72, 0.62), 0.42)
	var stem_glow := MeshKit.mat(Color(0.26, 0.32, 0.28), 0.88)
	_vine_step_mat = MeshKit.mat(Color(0.13, 0.28, 0.24), 0.82, 0.0, null, Color(0.20, 0.68, 0.58), 0.26)

	# 1. Ceppo muschiato nodoso e radici radiali avvinghiate alla pozzanghera (1.88, 0.0, -0.35)
	MeshKit.sphere(root, 0.34, Vector3(1.88, 0.07, -0.36), bark_moss, Vector3(1.36, 0.44, 1.24))
	MeshKit.sphere(root, 0.24, Vector3(2.04, 0.05, -0.52), moss_cap_dark, Vector3(1.20, 0.36, 1.14))
	MeshKit.sphere(root, 0.20, Vector3(1.74, 0.05, -0.24), bark_dark, Vector3(1.16, 0.34, 1.10))
	_add_vine_curve(root, [
		Vector3(1.88, 0.06, -0.35),
		Vector3(1.50, 0.036, -0.20),
		Vector3(1.16, 0.018, -0.02),
		Vector3(0.92, 0.012, 0.12),
	], 0.092, 0.018, bark)
	_add_vine_curve(root, [
		Vector3(1.88, 0.06, -0.35),
		Vector3(2.14, 0.034, 0.08),
		Vector3(2.38, 0.018, 0.48),
		Vector3(2.58, 0.012, 0.74),
	], 0.080, 0.016, bark_moss)
	_add_vine_curve(root, [
		Vector3(1.84, 0.05, -0.40),
		Vector3(1.56, 0.030, -0.80),
		Vector3(1.38, 0.016, -1.18),
	], 0.072, 0.015, bark_dark)
	_add_vine_curve(root, [
		Vector3(1.94, 0.05, -0.32),
		Vector3(2.44, 0.030, -0.36),
		Vector3(2.92, 0.016, -0.48),
	], 0.068, 0.015, bark)

	# Piccolo grappolo di funghetti bioluminescenti attorno al ceppo nella pozzanghera
	var stump_fungi: Array[Dictionary] = [
		{"pos": Vector3(1.58, 0.0, -0.44), "h": 0.11, "r": 0.054},
		{"pos": Vector3(1.66, 0.0, -0.54), "h": 0.08, "r": 0.038},
		{"pos": Vector3(2.16, 0.0, -0.18), "h": 0.10, "r": 0.048},
		{"pos": Vector3(2.24, 0.0, -0.28), "h": 0.07, "r": 0.034},
	]
	for sf_d in stump_fungi:
		var sfp: Vector3 = sf_d["pos"] as Vector3
		var sfh: float = float(sf_d["h"])
		var sfr: float = float(sf_d["r"])
		MeshKit.cyl(root, sfr * 0.24, sfr * 0.34, sfh, sfp + Vector3(0.0, sfh * 0.5, 0.0), stem_glow, Vector3.ZERO, 8, false)
		MeshKit.sphere(root, sfr, sfp + Vector3(0.0, sfh, 0.0), cap_glow, Vector3(1.22, 0.54, 1.18))

	# 2. Tre grossi tronchi/radici contorti e intrecciati ad arco morbido (curva Catmull-Rom) fino al tetto dispensa
	_add_vine_curve(root, [
		Vector3(1.88, 0.04, -0.35),
		Vector3(2.10, 0.34, -0.54),
		Vector3(2.46, 0.48, -0.88),
		Vector3(2.86, 0.72, -1.24),
		Vector3(3.32, 0.98, -1.26),
		Vector3(3.74, 1.32, -1.68),
		Vector3(4.14, 1.48, -1.86),
		Vector3(4.56, 1.82, -2.18),
		Vector3(4.94, 2.02, -2.40),
		Vector3(5.26, 2.04, -2.65),
	], 0.165, 0.056, bark)
	_add_vine_curve(root, [
		Vector3(1.74, 0.04, -0.46),
		Vector3(2.16, 0.28, -0.82),
		Vector3(2.42, 0.58, -0.68),
		Vector3(2.84, 0.86, -1.00),
		Vector3(3.18, 1.04, -1.52),
		Vector3(3.64, 1.28, -1.46),
		Vector3(4.02, 1.60, -2.02),
		Vector3(4.52, 1.78, -2.02),
		Vector3(4.98, 2.04, -2.50),
	], 0.132, 0.048, bark_moss)
	_add_vine_curve(root, [
		Vector3(2.02, 0.04, -0.24),
		Vector3(2.38, 0.42, -0.58),
		Vector3(2.64, 0.52, -1.02),
		Vector3(3.08, 0.80, -1.32),
		Vector3(3.42, 1.10, -1.16),
		Vector3(3.88, 1.30, -1.78),
		Vector3(4.26, 1.58, -1.70),
		Vector3(4.78, 1.92, -2.30),
		Vector3(5.16, 2.04, -2.58),
	], 0.105, 0.038, bark_dark)

	# 3. Tre gradoni scultorei a fungo a mensola stratificato e foglie fitte scure
	# Allineati esattamente ai collider dinamici: (2.48, 0.56, -0.82), (3.28, 1.08, -1.32), (4.10, 1.56, -1.82)
	var step_centers: Array[Vector3] = [
		Vector3(2.48, 0.52, -0.82),
		Vector3(3.28, 1.04, -1.32),
		Vector3(4.10, 1.52, -1.82),
	]
	for si in range(step_centers.size()):
		var sp := step_centers[si]
		var step_yaw := -0.58 + float(si) * 0.14
		var step_n := Node3D.new()
		step_n.position = sp
		step_n.rotation.y = step_yaw
		root.add_child(step_n)

		# Culla organica di radici nodose che abbracciano il fungo a mensola
		_add_vine_curve(step_n, [
			Vector3(-0.38, -0.18, -0.12),
			Vector3(-0.06, -0.05, -0.04),
			Vector3(0.30, -0.07, 0.06),
		], 0.072, 0.034, bark_dark)
		_add_vine_curve(step_n, [
			Vector3(-0.32, -0.14, 0.16),
			Vector3(0.02, -0.04, 0.08),
			Vector3(0.28, -0.06, -0.06),
		], 0.062, 0.028, bark_moss)

		# Fungo a mensola multi-strato scuro e irregolare (cappello superiore + lobi sfalsati + strato inferiore)
		MeshKit.sphere(step_n, 0.30, Vector3(-0.03, 0.016, 0.0), shelf_wood, Vector3(1.38, 0.20, 1.16))
		MeshKit.sphere(step_n, 0.23, Vector3(0.18, 0.024, -0.12), moss_cap_dark, Vector3(1.18, 0.16, 1.02))
		MeshKit.sphere(step_n, 0.21, Vector3(-0.16, 0.020, 0.14), moss_cap_sage, Vector3(1.14, 0.15, 0.96))
		# Secondo strato di mensole piu piccole innestate sotto il gradone
		MeshKit.sphere(step_n, 0.18, Vector3(-0.14, -0.068, -0.06), shelf_wood, Vector3(1.24, 0.17, 1.02))
		MeshKit.sphere(step_n, 0.15, Vector3(0.16, -0.078, 0.08), moss_cap_dark, Vector3(1.16, 0.16, 0.94))
		# Venatura/lamella ciano-smeraldo morbida sotto il bordo (guida visiva 2056)
		MeshKit.sphere(step_n, 0.28, Vector3(0.03, -0.015, 0.02), _vine_step_mat, Vector3(1.32, 0.09, 1.10))
		# Grappolo fitto di foglie petrolio/muschio scuro attorno allo snodo
		for li in range(5):
			var ang := float(si * 5 + li) * 1.28 + 0.25
			var rad_l := 0.28 + fmod(float(li) * 0.11, 0.12)
			var lpos := Vector3(cos(ang) * rad_l, -0.035 + float(li % 2) * 0.025, sin(ang) * rad_l * 0.88)
			var lmat: Material = leaf_dark if li % 2 == 0 else moss_cap_sage
			var leaf_mi := MeshKit.sphere(step_n, 0.15, lpos, lmat, Vector3(1.42, 0.14, 0.74))
			leaf_mi.rotation = Vector3(0.22, ang + 0.4, 0.16)
			leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Mensole secondarie e grappoli di muschio scuro lungo i tronchi per silhouette continua e organica
	var side_fungi: Array[Vector3] = [
		Vector3(2.14, 0.32, -0.62),
		Vector3(2.88, 0.78, -1.10),
		Vector3(3.68, 1.30, -1.60),
		Vector3(4.56, 1.80, -2.14),
		Vector3(4.92, 1.98, -2.42),
	]
	for idx in range(side_fungi.size()):
		var sf := side_fungi[idx]
		MeshKit.sphere(root, 0.14, sf + Vector3(0.0, 0.01, 0.0), shelf_wood, Vector3(1.30, 0.22, 1.06))
		MeshKit.sphere(root, 0.12, sf + Vector3(0.01, -0.014, 0.01), _vine_step_mat, Vector3(1.22, 0.12, 0.96))
		var leaf_m := MeshKit.sphere(root, 0.13, sf + Vector3(-0.08, 0.04, 0.08), leaf_dark if idx % 2 == 0 else moss_cap_dark, Vector3(1.35, 0.24, 0.92))
		leaf_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
		var gnarl0 := 1.0 + sin(t0 * TAU * 4.0) * 0.09
		var gnarl1 := 1.0 + sin(t1 * TAU * 4.0) * 0.09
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


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -0.35, "z": 0.55, "w": 2.66, "d": 1.34, "top_y": 0.78},
		{"x": -2.15, "z": 0.85, "w": 0.86, "d": 0.82, "top_y": 0.44},
		{"x": -3.85, "z": -4.42, "w": 1.94, "d": 1.14, "top_y": 0.96},
		{"x": 0.95, "z": -4.52, "w": 2.24, "d": 0.96, "top_y": 0.84},
		{"x": -5.52, "z": 0.55, "w": 1.06, "d": 1.76, "top_y": 0.76},
		{"x": 4.18, "z": -1.65, "w": 0.78, "d": 0.76, "top_y": 0.44},
		{"x": 5.38, "z": -2.55, "w": 1.28, "d": 2.54, "top_y": 2.02},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	if cat_id == "nyx" and bool(state.get("kitchen_seeds_dropped", false)):
		return [
			{"x": 2.48, "z": -0.82, "w": 1.18, "d": 1.08, "top_y": 0.56},
			{"x": 3.28, "z": -1.32, "w": 1.18, "d": 1.08, "top_y": 1.08},
			{"x": 4.10, "z": -1.82, "w": 1.22, "d": 1.10, "top_y": 1.56},
		]
	return []


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return [
		{"x": -0.35, "z": 0.55, "w": 2.52, "d": 1.20, "max_y": 0.68},
		{"x": -2.15, "z": 0.85, "w": 0.74, "d": 0.70, "max_y": 0.34},
		{"x": -3.85, "z": -4.42, "w": 1.86, "d": 1.06, "max_y": 0.86},
		{"x": 0.95, "z": -4.52, "w": 2.16, "d": 0.88, "max_y": 0.74},
		{"x": -5.52, "z": 0.55, "w": 0.96, "d": 1.66, "max_y": 0.66},
		{"x": 4.18, "z": -1.65, "w": 0.66, "d": 0.64, "max_y": 0.34},
		{"x": 5.38, "z": -2.55, "w": 1.18, "d": 2.46, "max_y": 1.88},
	]


func detect_surface(pos: Vector3, cat_id: String, _state: Dictionary) -> String:
	if pos.y > 0.08:
		return "wood_furniture"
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
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	var moon_f := smoothstep(0.10, 0.90, timeline_blend)

	# Aggiorna piastrelle a scacchiera e carta da parati tra 1956 e 2056
	var tile_tex := ProcTextures.kitchen_tile(not is_past)
	MeshKit.set_surface_albedo_tex(_floor_mat, tile_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("floor_mat"), tile_tex)
	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	MeshKit.set_surface_albedo_tex(_wall_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	if _rug_mesh != null:
		MeshKit.set_surface_albedo_tex(_rug_mesh.material_override, ProcTextures.salon_rug(not is_past))
	if _sconce_shade_mat != null:
		_sconce_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.78, 0.0, 0.82)
	if _vine_step_mat != null:
		_vine_step_mat.emission_energy_multiplier = moon_f * 0.30

	# Stufa: viva e scoppiettante nel 1956, completamente spenta con cenere fredda nel 2056
	_stove_fire_group_1956.visible = warm_f > 0.02
	_stove_ash_group_2056.visible = not is_past
	_stove_fire_mat.albedo_color = Color(0.88, 0.36, 0.10).lerp(Color(0.09, 0.09, 0.11), timeline_blend)
	_stove_fire_mat.emission_energy_multiplier = clampf(warm_f * (0.82 + sin(elapsed * 7.8) * 0.08), 0.0, 0.90)
	_stove_flame_mat.albedo_color = Color(0.96, 0.54 + 0.06 * sin(elapsed * 8.4), 0.16, warm_f * 0.86)
	for fi in range(_stove_flame_nodes.size()):
		var fn := _stove_flame_nodes[fi]
		var fsx := clampf(0.95 + 0.10 * cos(elapsed * 7.2 + float(fi)), 0.85, 1.15)
		var fsy := clampf(0.98 + 0.12 * sin(elapsed * 8.4 + float(fi) * 1.4), 0.85, 1.15)
		fn.scale = Vector3(fsx, fsy, fsx)
	if _kettle_steam_particles != null:
		_kettle_steam_particles.emitting = warm_f > 0.05

	var seeds_dropped := bool(state.get("kitchen_seeds_dropped", false))
	var crank_pulled := bool(state.get("kitchen_crank_pulled", false))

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
	var show_vine_ramp: bool = (not is_past) and seeds_dropped
	if not seeds_dropped:
		_vine_grow_played = false
	elif show_vine_ramp and not _vine_grow_played and not bool(feedback.get("capture_native", false)):
		_vine_grow_played = true
		AudioEngine.play_vine_grow()
	_vine_ramp_2056.visible = show_vine_ramp

	# Aggiorna lunghezza della catena verticale tra carrucola (y=2.95) e contrappeso
	var chain_len := maxf(0.18, 2.95 - _pantry_weight_node.position.y)
	_pantry_chain_mesh.scale.y = chain_len
	_pantry_chain_mesh.position.y = _pantry_weight_node.position.y + chain_len * 0.5

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"kitchen_seeds_jar": not seeds_dropped,
		"kitchen_pantry_crank": seeds_dropped and (not crank_pulled),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)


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
