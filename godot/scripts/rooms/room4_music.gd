class_name Room4Music
extends RoomBase

## Stanza 4: La Sala da Musica (1956 Sol <-> 2056 Nyx)
## Scenografia completa anni '50 (boiserie, carta da parati, finestra ad arco Ovest con tenda di velluto,
## giradischi, poltrona, libreria spartiti, violoncello, porta incorniciata Est) + tastiera suonabile (18 tasti).
## Enigma 100% fisico:
## 1) Sol graffia la nappa della tenda di velluto sulla finestra Ovest -> il drappo cade sul fianco del piano creando una rampa per Nyx nel 2056.
## 2) Sol sale dallo sgabello sulla tastiera (suonando note vere!) e spinge il metronomo d'ottone sotto il coperchio del pianoforte.
## 3) Nel 2056 lo sgabello è crollato e l'asta del coperchio è spezzata: Nyx sale dalla tenda di velluto, trova il coperchio bloccato aperto dal metronomo, raccoglie la chiave tra le corde spezzate e apre la porta Est.

const PIANO_X: float = -3.15
const PIANO_Z: float = -1.25
const NUM_WHITE_KEYS: int = 18

var _wallpaper_mat: StandardMaterial3D
var _curtain_hanging: Node3D
var _curtain_fallen: Node3D
var _tassel_node: Node3D
var _bench_intact: Node3D
var _bench_rotted: Node3D
var _piano_lid_pivot: Node3D
var _piano_prop_rod: MeshInstance3D
var _metronome_node: Node3D
var _metronome_pendulum: MeshInstance3D
var _piano_key_meshes: Array[MeshInstance3D] = []
var _piano_key_press: Array[float] = []
var _piano_key_base_y: float = 0.96
var _broken_strings_grp: Node3D
var _string_twang_t: float = 0.0
var _harp_key: Node3D
var _vinyl_disc: MeshInstance3D
var _turntable_tonearm: Node3D
var _vinyl_bump_t: float = 0.0
var _stand_1956: Node3D
var _stand_2056: Node3D
var _ficus_1956: Node3D
var _ficus_2056: Node3D
var _portrait_frame: Node3D
var _poster_frame: Node3D
var _sunbeam_mat: StandardMaterial3D
var _moon_pool_mat: StandardMaterial3D
var _leaves_2056: Node3D
var _tea_steam_nodes: Array[MeshInstance3D] = []


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(1.2, 0.0, 2.6)
	spawn_nyx = Vector3(1.8, 0.0, 2.6)
	exit_door_pos = Vector3(5.56, 0.0, -0.85)

	# 1. Pavimento parquet caldo + tappeto persiano da salotto
	var pq_tex := ProcTextures.parquet()
	var floor_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.88, 0.78), 0.56, 0.05, pq_tex))
	floor_mat.uv1_scale = Vector3(6.0, 5.0, 1.0)
	MeshKit.box(self, Vector3(room_width, 0.24, room_depth), Vector3(0.0, -0.12, 0.0), floor_mat, Vector3.ZERO, false)

	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.96, 0.92, 0.88), 0.90, 0.0, ProcTextures.salon_rug()))
	MeshKit.plane(self, Vector2(6.4, 5.0), Vector3(-1.55, 0.012, 0.25), rug_mat)

	# 2. Pareti con boiserie in legno caldo + carta da parati anni '50 (integra 1956 / strappata 2056)
	var boiserie_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.38, 0.23, 0.14), 0.58))
	var trim_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.16, 0.09), 0.54))
	_wallpaper_mat = MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.wallpaper_1956(false))
	_wallpaper_mat.uv1_scale = Vector3(4.0, 1.8, 1.0)

	# Parete Nord
	MeshKit.box(self, Vector3(room_width, 1.18, 0.26), Vector3(0.0, 0.59, -5.2), boiserie_mat)
	MeshKit.box(self, Vector3(room_width, 0.10, 0.30), Vector3(0.0, 1.20, -5.18), trim_mat)
	MeshKit.box(self, Vector3(room_width, 3.25, 0.24), Vector3(0.0, 2.86, -5.22), _wallpaper_mat)

	# Parete Ovest
	MeshKit.box(self, Vector3(0.26, 1.18, room_depth), Vector3(-6.3, 0.59, 0.0), boiserie_mat)
	MeshKit.box(self, Vector3(0.30, 0.10, room_depth), Vector3(-6.28, 1.20, 0.0), trim_mat)
	MeshKit.box(self, Vector3(0.24, 3.25, room_depth), Vector3(-6.32, 2.86, 0.0), _wallpaper_mat)

	# Parete Est incorniciata per la porta d'uscita reale (con sopraluce a vetro)
	MeshKit.box(self, Vector3(0.26, 4.4, 3.2), Vector3(6.3, 2.2, -3.6), boiserie_mat)
	MeshKit.box(self, Vector3(0.26, 4.4, 4.8), Vector3(6.3, 2.2, 2.8), boiserie_mat)
	MeshKit.box(self, Vector3(0.28, 1.3, 2.5), Vector3(6.3, 3.78, -0.85), trim_mat)
	var transom_mat := MeshKit.mat(Color(0.95, 0.86, 0.68), 0.18, 0.0, null, Color(1.0, 0.82, 0.52), 0.65)
	MeshKit.plane(self, Vector2(1.90, 0.55), Vector3(6.14, 3.44, -0.85), transom_mat, Vector3(PI * 0.5, -PI * 0.5, 0.0))

	# Porta d'uscita Est
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(6.12, 0.0, -0.85), -PI * 0.5)

	# Materiali nobili
	var ebony := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.09, 0.08, 0.09), 0.16, 0.12))
	var brass := MeshKit.mat(Color(0.86, 0.68, 0.30), 0.24, 0.90)
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.21, 0.12), 0.54))
	var velvet := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.11, 0.15), 0.92))
	var ivory := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.95, 0.93, 0.86), 0.34))

	# 3. Grande finestra ad arco sulla parete Ovest con bastone in ottone fissato al muro (ZERO pali isolati!)
	var west_win := Node3D.new()
	west_win.position = Vector3(-6.16, 2.35, -0.65)
	add_child(west_win)
	MeshKit.box(west_win, Vector3(0.14, 2.85, 2.55), Vector3.ZERO, trim_mat)
	var glass_mat := MeshKit.mat(Color(0.92, 0.86, 0.74), 0.14, 0.04, null, Color(0.95, 0.82, 0.58), 0.45)
	MeshKit.plane(west_win, Vector2(2.26, 2.56), Vector3(0.09, 0.0, 0.0), glass_mat, Vector3(PI * 0.5, PI * 0.5, 0.0))
	# Traversi finestra
	MeshKit.box(west_win, Vector3(0.06, 2.6, 0.07), Vector3(0.10, 0.0, 0.0), trim_mat)
	MeshKit.box(west_win, Vector3(0.06, 0.07, 2.3), Vector3(0.10, 0.35, 0.0), trim_mat)
	# Bastone tenda montato a parete con due staffe reali
	MeshKit.cyl(self, 0.03, 0.03, 2.95, Vector3(-5.96, 3.88, -0.65), brass, Vector3(PI * 0.5, 0.0, 0.0))
	for rbz in [-1.96, 0.66]:
		MeshKit.box(self, Vector3(0.32, 0.06, 0.06), Vector3(-6.12, 3.88, rbz), brass)

	# Tenda di velluto rosso appesa + nappa d'oro (-5.54, 0.56, 0.54)
	_curtain_hanging = Node3D.new()
	add_child(_curtain_hanging)
	MeshKit.box(_curtain_hanging, Vector3(0.34, 3.65, 0.84), Vector3(-5.88, 2.02, -1.58), velvet)
	MeshKit.box(_curtain_hanging, Vector3(0.42, 3.65, 0.92), Vector3(-5.78, 2.02, 0.32), velvet, Vector3(0.0, 0.0, -0.05))
	_tassel_node = Node3D.new()
	_tassel_node.position = Vector3(-5.54, 0.56, 0.54)
	add_child(_tassel_node)
	MeshKit.cyl(_tassel_node, 0.03, 0.03, 0.64, Vector3(0.0, 0.42, 0.0), brass)
	MeshKit.cyl(_tassel_node, 0.055, 0.085, 0.22, Vector3(0.0, 0.06, 0.0), brass)

	# Drappo di velluto caduto sul fianco sinistro del pianoforte (rampa organica scalabile per Nyx!)
	_curtain_fallen = Node3D.new()
	add_child(_curtain_fallen)
	MeshKit.box(_curtain_fallen, Vector3(1.18, 0.48, 1.24), Vector3(-5.18, 0.24, 0.12), velvet, Vector3(0.04, 0.08, -0.14))
	MeshKit.box(_curtain_fallen, Vector3(1.08, 0.44, 1.12), Vector3(-4.46, 0.62, 0.12), velvet, Vector3(-0.03, -0.06, -0.18))
	MeshKit.box(_curtain_fallen, Vector3(0.74, 0.14, 1.02), Vector3(-4.04, 0.92, 0.06), velvet, Vector3(0.0, 0.04, -0.08))
	_curtain_fallen.visible = false

	# 4. Pianoforte a coda lucido al centro-sinistra (-3.15, 0, -1.25)
	var piano_root := Node3D.new()
	piano_root.position = Vector3(PIANO_X, 0.0, PIANO_Z)
	add_child(piano_root)
	# Cassa armonica + coda arrotondata
	MeshKit.box(piano_root, Vector3(2.38, 0.36, 1.68), Vector3(0.0, 0.86, 0.36), ebony)
	MeshKit.cyl(piano_root, 1.08, 1.08, 0.36, Vector3(-0.14, 0.86, -0.82), ebony, Vector3.ZERO, 20)
	# Tavola armonica dorata interna + arpa
	var soundboard_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.76, 0.58, 0.26), 0.34, 0.55))
	MeshKit.box(piano_root, Vector3(2.10, 0.04, 1.48), Vector3(0.0, 1.03, 0.28), soundboard_mat)
	MeshKit.cyl(piano_root, 0.92, 0.92, 0.04, Vector3(-0.14, 1.03, -0.76), soundboard_mat, Vector3.ZERO, 16)
	# 3 gambe tornite + pedaliera d'ottone
	for lp in [Vector3(-1.02, 0.34, 1.02), Vector3(1.02, 0.34, 1.02), Vector3(-0.14, 0.34, -1.56)]:
		MeshKit.cyl(piano_root, 0.085, 0.06, 0.68, lp, ebony)
	MeshKit.box(piano_root, Vector3(0.46, 0.10, 0.14), Vector3(0.0, 0.14, 0.68), ebony)
	MeshKit.cyl(piano_root, 0.03, 0.03, 0.58, Vector3(-0.12, 0.42, 0.68), ebony)
	MeshKit.cyl(piano_root, 0.03, 0.03, 0.58, Vector3(0.12, 0.42, 0.68), ebony)
	for px in [-0.11, 0.0, 0.11]:
		MeshKit.box(piano_root, Vector3(0.05, 0.03, 0.18), Vector3(px, 0.08, 0.78), brass)

	# Tastiera suonabile (18 tasti bianchi reali + 13 tasti neri) a z = PIANO_Z + 1.35 = 0.10
	MeshKit.box(piano_root, Vector3(2.38, 0.16, 0.62), Vector3(0.0, 0.86, 1.36), ebony)
	var key_span := 2.12
	var kw := key_span / float(NUM_WHITE_KEYS)
	for ki in range(NUM_WHITE_KEYS):
		var kx := -key_span * 0.5 + (float(ki) + 0.5) * kw
		var kmesh := MeshKit.box(piano_root, Vector3(kw - 0.012, 0.055, 0.44), Vector3(kx, _piano_key_base_y, 1.38), ivory)
		_piano_key_meshes.append(kmesh)
		_piano_key_press.append(0.0)
		var mod7 := ki % 7
		if mod7 != 2 and mod7 != 6 and ki < NUM_WHITE_KEYS - 1:
			MeshKit.box(piano_root, Vector3(kw * 0.62, 0.055, 0.27), Vector3(kx + kw * 0.5, _piano_key_base_y + 0.025, 1.29), ebony)

	# Leggio con spartito aperto
	var sheet_mat := MeshKit.mat(Color.WHITE, 0.84, 0.0, ProcTextures.sheet_music(false))
	MeshKit.box(piano_root, Vector3(0.84, 0.42, 0.03), Vector3(0.0, 1.24, 0.98), ebony, Vector3(-0.24, 0.0, 0.0))
	MeshKit.plane(piano_root, Vector2(0.72, 0.34), Vector3(0.0, 1.25, 1.00), sheet_mat, Vector3(PI * 0.5 - 0.24, 0.0, 0.0))

	# Coperchio incernierato a sinistra + asta sottile (1956)
	_piano_lid_pivot = Node3D.new()
	_piano_lid_pivot.position = Vector3(-1.16, 1.05, 0.0)
	piano_root.add_child(_piano_lid_pivot)
	MeshKit.box(_piano_lid_pivot, Vector3(2.38, 0.05, 1.68), Vector3(1.16, 0.025, 0.36), ebony)
	MeshKit.cyl(_piano_lid_pivot, 1.08, 1.08, 0.05, Vector3(1.02, 0.025, -0.82), ebony, Vector3.ZERO, 20)
	_piano_prop_rod = MeshKit.cyl(piano_root, 0.02, 0.02, 1.15, Vector3(0.95, 1.56, 0.16), brass, Vector3(0.0, 0.0, 0.24))

	# Corde di bronzo spezzate (2056)
	_broken_strings_grp = Node3D.new()
	_broken_strings_grp.position = Vector3(PIANO_X, 1.06, PIANO_Z)
	add_child(_broken_strings_grp)
	for si in range(6):
		var sx := -0.65 + float(si) * 0.26
		MeshKit.cyl(_broken_strings_grp, 0.008, 0.008, 1.45, Vector3(sx, 0.02, -0.18), brass, Vector3(PI * 0.5 + 0.06, float(si) * 0.04, 0.0))
	_broken_strings_grp.visible = false

	# Chiave d'ottone nascosta nell'arpa (-3.26, 1.08, -1.20)
	_harp_key = MeshKit.build_key("brass", 1.25)
	_harp_key.position = Vector3(-3.26, 1.08, -1.20)
	add_child(_harp_key)

	# Pesante metronomo piramidale in ottone (-2.62, 1.04, -0.36) -> incastrato a (-2.16, 1.04, -0.50)
	_metronome_node = Node3D.new()
	_metronome_node.position = Vector3(-2.62, 1.04, -0.36)
	add_child(_metronome_node)
	MeshKit.cyl(_metronome_node, 0.07, 0.15, 0.36, Vector3(0.0, 0.18, 0.0), walnut, Vector3.ZERO, 4)
	MeshKit.box(_metronome_node, Vector3(0.11, 0.28, 0.02), Vector3(0.0, 0.17, 0.10), brass)
	_metronome_pendulum = MeshKit.cyl(_metronome_node, 0.01, 0.01, 0.28, Vector3(0.0, 0.18, 0.12), brass)

	# Sgabello imbottito davanti alla tastiera (-3.15, 1.08, top=0.50)
	_bench_intact = Node3D.new()
	_bench_intact.position = Vector3(PIANO_X, 0.0, 1.08)
	add_child(_bench_intact)
	MeshKit.box(_bench_intact, Vector3(1.16, 0.10, 0.58), Vector3(0.0, 0.45, 0.0), velvet)
	for bx in [-0.48, 0.48]:
		for bz in [-0.22, 0.22]:
			MeshKit.box(_bench_intact, Vector3(0.07, 0.42, 0.07), Vector3(bx, 0.21, bz), ebony)

	_bench_rotted = Node3D.new()
	_bench_rotted.position = Vector3(PIANO_X, 0.0, 1.08)
	add_child(_bench_rotted)
	MeshKit.box(_bench_rotted, Vector3(0.56, 0.08, 0.54), Vector3(-0.26, 0.14, 0.04), walnut, Vector3(0.14, 0.12, -0.45))
	MeshKit.box(_bench_rotted, Vector3(0.52, 0.08, 0.50), Vector3(0.28, 0.10, -0.06), walnut, Vector3(-0.18, -0.22, 0.38))
	_bench_rotted.visible = false

	# 5. Credenza giradischi a sinistra (-5.50, 2.55, top=0.76) + pouf gradino (-4.50, 2.96, top=0.42)
	MeshKit.box(self, Vector3(1.06, 0.76, 1.44), Vector3(-5.50, 0.38, 2.55), walnut)
	MeshKit.box(self, Vector3(0.62, 0.12, 0.62), Vector3(-5.48, 0.82, 2.52), ebony)
	_vinyl_disc = MeshKit.cyl(self, 0.24, 0.24, 0.015, Vector3(-5.48, 0.89, 2.52), MeshKit.mat(Color(0.06, 0.06, 0.07), 0.18, 0.1), Vector3.ZERO, 20)
	MeshKit.cyl(self, 0.07, 0.07, 0.018, Vector3(-5.48, 0.892, 2.52), MeshKit.mat(Color(0.76, 0.24, 0.18), 0.45))
	_turntable_tonearm = Node3D.new()
	_turntable_tonearm.position = Vector3(-5.24, 0.90, 2.28)
	add_child(_turntable_tonearm)
	MeshKit.cyl(_turntable_tonearm, 0.012, 0.012, 0.32, Vector3(-0.10, 0.01, 0.12), brass, Vector3(PI * 0.5, -0.62, 0.0))

	# Pouf imbottito
	MeshKit.cyl(self, 0.44, 0.46, 0.42, Vector3(-4.50, 0.21, 2.96), velvet, Vector3.ZERO, 16)

	# 6. Angolo lettura/relax Sud-Ovest: poltrona (-4.92, 4.30) + tavolino tondo da tè (-3.55, 4.35, top=0.56)
	var armchair := Node3D.new()
	armchair.position = Vector3(-4.92, 0.0, 4.30)
	armchair.rotation.y = 0.62
	add_child(armchair)
	MeshKit.box(armchair, Vector3(1.12, 0.42, 1.02), Vector3(0.0, 0.21, 0.0), velvet)
	MeshKit.box(armchair, Vector3(1.12, 0.98, 0.24), Vector3(0.0, 0.68, -0.40), velvet)
	MeshKit.box(armchair, Vector3(0.20, 0.62, 1.00), Vector3(-0.48, 0.44, 0.0), velvet)
	MeshKit.box(armchair, Vector3(0.20, 0.62, 1.00), Vector3(0.48, 0.44, 0.0), velvet)

	MeshKit.cyl(self, 0.46, 0.46, 0.05, Vector3(-3.55, 0.535, 4.35), walnut, Vector3.ZERO, 16)
	MeshKit.cyl(self, 0.06, 0.14, 0.52, Vector3(-3.55, 0.26, 4.35), walnut)
	MeshKit.cyl(self, 0.07, 0.055, 0.09, Vector3(-3.52, 0.60, 4.32), ivory)
	var steam_m := StandardMaterial3D.new()
	steam_m.albedo_color = Color(0.96, 0.94, 0.92, 0.26)
	steam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ti in range(3):
		_tea_steam_nodes.append(MeshKit.sphere(self, 0.05, Vector3(-3.52, 0.72 + float(ti) * 0.16, 4.32), steam_m))

	# 7. Finestre incassate Nord (-2.85 e +2.25) + libreria bassa spartiti (-0.30, -4.80) + quadri/poster
	for wx in [-2.85, 2.25]:
		MeshKit.box(self, Vector3(1.96, 2.35, 0.16), Vector3(wx, 2.48, -5.06), trim_mat)
		MeshKit.plane(self, Vector2(1.74, 2.12), Vector3(wx, 2.48, -4.96), glass_mat, Vector3(PI * 0.5, 0.0, 0.0))

	# Libreria bassa spartiti + lampada calda
	MeshKit.box(self, Vector3(2.26, 0.96, 0.66), Vector3(-0.30, 0.48, -4.80), walnut)
	for bi in range(9):
		var col := Color.from_hsv(fmod(float(bi) * 0.13 + 0.06, 1.0), 0.42, 0.52)
		MeshKit.box(self, Vector3(0.14, 0.30, 0.28), Vector3(-1.12 + float(bi) * 0.22, 0.64, -4.62), MeshKit.register_ageable(ageable_materials, MeshKit.mat(col, 0.82)))
	# Lampada da tavolo
	MeshKit.cyl(self, 0.08, 0.12, 0.26, Vector3(0.42, 1.09, -4.78), brass)
	var shade_mat := MeshKit.mat(Color(0.95, 0.84, 0.62), 0.72, 0.0, null, Color(1.0, 0.76, 0.36), 0.75)
	MeshKit.cyl(self, 0.12, 0.24, 0.28, Vector3(0.42, 1.32, -4.78), shade_mat)

	# Ritratto ovale + poster da concerto sulla parete Nord (dritti nel 1956, storti/caduti nel 2056)
	_portrait_frame = Node3D.new()
	_portrait_frame.position = Vector3(-0.30, 2.52, -5.04)
	add_child(_portrait_frame)
	MeshKit.cyl(_portrait_frame, 0.42, 0.42, 0.05, Vector3.ZERO, brass, Vector3(PI * 0.5, 0.0, 0.0), 20)
	MeshKit.cyl(_portrait_frame, 0.35, 0.35, 0.06, Vector3(0, 0, 0.01), MeshKit.mat(Color(0.46, 0.38, 0.30), 0.8), Vector3(PI * 0.5, 0.0, 0.0), 20)

	_poster_frame = Node3D.new()
	_poster_frame.position = Vector3(4.32, 2.38, -5.04)
	add_child(_poster_frame)
	MeshKit.box(_poster_frame, Vector3(0.82, 1.08, 0.04), Vector3.ZERO, trim_mat)
	MeshKit.plane(_poster_frame, Vector2(0.70, 0.94), Vector3(0, 0, 0.03), sheet_mat, Vector3(PI * 0.5, 0.0, 0.0))

	# 8. Violoncello (3.65, -3.55), leggio (2.75, -2.55), ficus (4.62, -4.42), piantana (4.78, -2.85), appendiabiti (5.38, 1.52)
	var cello_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.24, 0.10), 0.28, 0.08))
	var cello := Node3D.new()
	cello.position = Vector3(3.65, 0.0, -3.55)
	cello.rotation.y = -0.58
	add_child(cello)
	MeshKit.cyl(cello, 0.012, 0.012, 0.32, Vector3(0.0, 0.16, 0.0), brass)
	MeshKit.sphere(cello, 0.24, Vector3(0.0, 0.58, 0.0), cello_mat, Vector3(1.1, 1.35, 0.45))
	MeshKit.sphere(cello, 0.18, Vector3(0.0, 0.94, 0.0), cello_mat, Vector3(1.0, 1.15, 0.42))
	MeshKit.box(cello, Vector3(0.07, 0.62, 0.05), Vector3(0.0, 1.40, 0.02), ebony)

	# Leggio dritto (1956) vs rovesciato (2056)
	_stand_1956 = Node3D.new()
	_stand_1956.position = Vector3(2.75, 0.0, -2.55)
	add_child(_stand_1956)
	MeshKit.cyl(_stand_1956, 0.022, 0.03, 1.12, Vector3(0.0, 0.56, 0.0), ebony)
	MeshKit.box(_stand_1956, Vector3(0.54, 0.36, 0.03), Vector3(0.0, 1.16, 0.0), walnut, Vector3(-0.35, 0.0, 0.0))

	_stand_2056 = Node3D.new()
	_stand_2056.position = Vector3(2.85, 0.06, -2.42)
	_stand_2056.rotation = Vector3(1.48, 0.52, 0.18)
	add_child(_stand_2056)
	MeshKit.cyl(_stand_2056, 0.022, 0.03, 1.12, Vector3(0.0, 0.56, 0.0), ebony)
	MeshKit.box(_stand_2056, Vector3(0.54, 0.36, 0.03), Vector3(0.0, 1.16, 0.0), walnut, Vector3(-0.35, 0.0, 0.0))
	_stand_2056.visible = false

	# Pianta ficus in vaso (rigogliosa 1956 / secca 2056)
	var pot_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.66, 0.34, 0.22), 0.84))
	MeshKit.cyl(self, 0.34, 0.24, 0.48, Vector3(4.62, 0.24, -4.42), pot_mat)
	_ficus_1956 = Node3D.new()
	_ficus_1956.position = Vector3(4.62, 0.48, -4.42)
	add_child(_ficus_1956)
	var leaf_green := MeshKit.mat(Color(0.20, 0.42, 0.20), 0.78)
	MeshKit.cyl(_ficus_1956, 0.04, 0.06, 0.92, Vector3(0, 0.46, 0), walnut)
	MeshKit.sphere(_ficus_1956, 0.44, Vector3(0, 1.05, 0), leaf_green)
	MeshKit.sphere(_ficus_1956, 0.32, Vector3(-0.24, 0.88, 0.18), leaf_green)
	MeshKit.sphere(_ficus_1956, 0.30, Vector3(0.22, 0.92, -0.14), leaf_green)

	_ficus_2056 = Node3D.new()
	_ficus_2056.position = Vector3(4.62, 0.48, -4.42)
	add_child(_ficus_2056)
	var dry_wood := MeshKit.mat(Color(0.32, 0.26, 0.20), 0.96)
	MeshKit.cyl(_ficus_2056, 0.025, 0.055, 0.92, Vector3(0, 0.46, 0), dry_wood)
	MeshKit.cyl(_ficus_2056, 0.012, 0.025, 0.44, Vector3(-0.16, 0.86, 0.10), dry_wood, Vector3(0.3, 0.0, 0.58))
	MeshKit.cyl(_ficus_2056, 0.012, 0.025, 0.40, Vector3(0.16, 0.82, -0.08), dry_wood, Vector3(-0.25, 0.0, -0.52))
	_ficus_2056.visible = false

	# Lampada piantana (4.78, -2.85) + appendiabiti (5.38, 1.52)
	MeshKit.cyl(self, 0.22, 0.24, 0.06, Vector3(4.78, 0.03, -2.85), brass)
	MeshKit.cyl(self, 0.028, 0.032, 1.85, Vector3(4.78, 0.95, -2.85), brass)
	MeshKit.cyl(self, 0.18, 0.32, 0.38, Vector3(4.78, 1.92, -2.85), shade_mat)

	MeshKit.cyl(self, 0.22, 0.26, 0.08, Vector3(5.38, 0.04, 1.52), walnut)
	MeshKit.cyl(self, 0.035, 0.045, 1.92, Vector3(5.38, 1.00, 1.52), walnut)
	for ai in range(4):
		var ang := float(ai) * PI * 0.5
		MeshKit.cyl(self, 0.014, 0.018, 0.24, Vector3(5.38 + cos(ang) * 0.10, 1.82, 1.52 + sin(ang) * 0.10), brass, Vector3(0.0, -ang, 0.72))

	# Fascio di sole caldo (1956) / luna morbida e foglie autunnali (2056)
	_sunbeam_mat = StandardMaterial3D.new()
	_sunbeam_mat.albedo_texture = ProcTextures.soft_pool()
	_sunbeam_mat.albedo_color = Color(1.0, 0.84, 0.54, 0.22)
	_sunbeam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sunbeam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(self, Vector2(3.8, 3.2), Vector3(-2.6, 0.018, -3.1), _sunbeam_mat)
	MeshKit.plane(self, Vector2(3.4, 3.0), Vector3(2.2, 0.018, -3.0), _sunbeam_mat)

	_moon_pool_mat = StandardMaterial3D.new()
	_moon_pool_mat.albedo_texture = ProcTextures.soft_pool()
	_moon_pool_mat.albedo_color = Color(0.56, 0.72, 0.96, 0.0)
	_moon_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(self, Vector2(4.4, 3.8), Vector3(-2.6, 0.016, -2.6), _moon_pool_mat)

	_leaves_2056 = Node3D.new()
	add_child(_leaves_2056)
	var autumn_m := MeshKit.mat(Color(0.56, 0.30, 0.14), 0.90)
	for lpos in [Vector3(-2.4, 0.02, -4.1), Vector3(-3.1, 0.02, -3.7), Vector3(1.9, 0.02, -4.0), Vector3(2.5, 0.02, -3.6), Vector3(-5.1, 0.02, -1.2)]:
		MeshKit.box(_leaves_2056, Vector3(0.14, 0.012, 0.09), lpos, autumn_m, Vector3(0.0, lpos.x * 1.4, 0.0))
	_leaves_2056.visible = false

	# Luci calde (1956) e fredde (2056)
	var warm_lamp := OmniLight3D.new()
	warm_lamp.position = Vector3(0.42, 1.85, -4.3)
	warm_lamp.light_color = Color(1.0, 0.76, 0.44)
	warm_lamp.omni_range = 8.5
	add_child(warm_lamp)
	warm_lights.append(warm_lamp)

	var floor_lamp_light := OmniLight3D.new()
	floor_lamp_light.position = Vector3(4.5, 2.25, -2.7)
	floor_lamp_light.light_color = Color(1.0, 0.78, 0.48)
	floor_lamp_light.omni_range = 8.5
	add_child(floor_lamp_light)
	warm_lights.append(floor_lamp_light)

	var moon_win := OmniLight3D.new()
	moon_win.position = Vector3(-4.2, 3.2, -1.2)
	moon_win.light_color = Color(0.54, 0.72, 0.98)
	moon_win.omni_range = 11.5
	add_child(moon_win)
	moon_lights.append(moon_win)

	_add_cobweb(Vector3(-5.8, 3.6, -4.8), 0.7)
	_add_cobweb(Vector3(5.8, 3.6, -4.8), -0.7)

	era_props = EraProps.new()
	era_props.build_for_room("room4", ageable_materials)
	add_child(era_props)


func press_piano_key_at_x(world_x: float) -> float:
	var local_x := world_x - PIANO_X
	var norm := clampf((local_x + 1.06) / 2.12, 0.0, 1.0)
	var idx := clampi(int(round(norm * float(NUM_WHITE_KEYS - 1))), 0, NUM_WHITE_KEYS - 1)
	_piano_key_press[idx] = 1.0
	return norm


func trigger_turntable_bump() -> void:
	_vinyl_bump_t = 0.85
	if era_props != null:
		era_props.trigger_human_reaction()


func trigger_broken_string_brush() -> void:
	_string_twang_t = 0.65


func get_static_platforms() -> Array[Dictionary]:
	return [
		# Tastiera e corpo pianoforte
		{"x": PIANO_X, "z": 0.10, "w": 2.26, "d": 0.68, "top_y": 0.96},
		{"x": PIANO_X, "z": -1.10, "w": 2.18, "d": 1.65, "top_y": 1.04},
		# Credenza giradischi + pouf
		{"x": -5.50, "z": 2.55, "w": 1.06, "d": 1.44, "top_y": 0.76},
		{"x": -4.50, "z": 2.96, "w": 0.88, "d": 0.88, "top_y": 0.42},
		# Tavolino da tè + libreria bassa spartiti
		{"x": -3.55, "z": 4.35, "w": 0.92, "d": 0.92, "top_y": 0.56},
		{"x": -0.30, "z": -4.80, "w": 2.26, "d": 0.66, "top_y": 0.96},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cat_id == "sol":
		# Nel 1956 lo sgabello imbottito è integro e permette a Sol di salire sulla tastiera
		out.append({"x": PIANO_X, "z": 1.08, "w": 1.24, "d": 0.68, "top_y": 0.50})
	if bool(state["music_curtain_dropped"]):
		# La tenda di velluto caduta sul fianco del pianoforte offre 2 gradini organici a Nyx
		out.append({"x": -5.18, "z": 0.12, "w": 1.18, "d": 1.24, "top_y": 0.48})
		out.append({"x": -4.46, "z": 0.12, "w": 1.08, "d": 1.12, "top_y": 0.84})
	return out


func get_solid_colliders(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var cols: Array[Dictionary] = [
		{"x": PIANO_X, "z": -1.15, "w": 2.24, "d": 1.72, "max_y": 0.94},
		{"x": -5.50, "z": 2.55, "w": 0.98, "d": 1.36, "max_y": 0.68},
		{"x": -4.92, "z": 4.30, "w": 1.08, "d": 1.02, "max_y": 0.96},
		{"x": -0.30, "z": -4.80, "w": 2.18, "d": 0.60, "max_y": 0.88},
		{"x": 4.62, "z": -4.42, "w": 0.68, "d": 0.68, "max_y": 1.40},
		{"x": 3.65, "z": -3.55, "w": 0.58, "d": 0.58, "max_y": 1.40},
	]
	# Nel 2056 lo sgabello marcio crollato blocca l'accesso frontale alla tastiera
	if cat_id == "nyx":
		cols.append({"x": PIANO_X, "z": 1.08, "w": 1.16, "d": 0.64, "max_y": 0.58})
		if not bool(state["music_metronome_wedged"]):
			# Se il coperchio è chiuso nel 2056 non si può entrare sull'arpa
			cols.append({"x": PIANO_X, "z": -1.20, "w": 2.16, "d": 1.56, "max_y": 1.65})
	return cols


func detect_surface(pos: Vector3, _cat_id: String, _state: Dictionary) -> String:
	if pos.y > 0.08:
		return "wood_furniture"
	if absf(pos.x + 1.55) < 3.2 and absf(pos.z - 0.25) < 2.5:
		return "carpet"
	return "parquet"


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5
	var curtain_dropped := bool(state["music_curtain_dropped"])
	var metro_wedged := bool(state["music_metronome_wedged"])

	# Carta da parati 1956 integra vs 2056 macchiata/strappata
	_wallpaper_mat.albedo_texture = ProcTextures.wallpaper_1956(not is_past)

	# Tenda appesa vs caduta sul fianco del piano
	_curtain_hanging.visible = not curtain_dropped
	_tassel_node.visible = not curtain_dropped
	_curtain_fallen.visible = curtain_dropped

	# Sgabello integro (1956) vs crollato (2056)
	_bench_intact.visible = is_past
	_bench_rotted.visible = not is_past

	# Coperchio pianoforte: 1956 aperto dall'asta, 2056 aperto solo se bloccato dal metronomo
	var lid_target_z: float = 0.66 if is_past else (0.52 if metro_wedged else 0.03)
	_piano_lid_pivot.rotation.z = lerpf(_piano_lid_pivot.rotation.z, lid_target_z, clampf(4.8 * dt, 0.0, 1.0))
	_piano_prop_rod.visible = is_past

	# Metronomo: oscilla nel 1956, scivola incastrato sotto il coperchio quando Sol lo spinge
	var target_m_pos := Vector3(-2.16, 1.04, -0.50) if metro_wedged else Vector3(-2.62, 1.04, -0.36)
	_metronome_node.position = _metronome_node.position.lerp(target_m_pos, clampf(5.0 * dt, 0.0, 1.0))
	_metronome_node.rotation.z = lerpf(_metronome_node.rotation.z, -0.26 if metro_wedged else 0.0, clampf(5.0 * dt, 0.0, 1.0))
	_metronome_pendulum.rotation.z = sin(elapsed * 4.4) * 0.42 if (is_past and not metro_wedged) else 0.14

	# Tasti del pianoforte che tornano su dolcemente dopo essere stati premuti
	for i in range(_piano_key_meshes.size()):
		if _piano_key_press[i] > 0.0:
			_piano_key_press[i] = maxf(0.0, _piano_key_press[i] - dt * 3.8)
		_piano_key_meshes[i].position.y = _piano_key_base_y - _piano_key_press[i] * 0.024

	# Corde spezzate + vibrazione al passaggio nel 2056
	_broken_strings_grp.visible = not is_past
	if _string_twang_t > 0.0:
		_string_twang_t = maxf(0.0, _string_twang_t - dt)
		_broken_strings_grp.position.y = 1.06 + sin(elapsed * 48.0) * 0.012 * _string_twang_t
	else:
		_broken_strings_grp.position.y = 1.06

	# Chiave d'ottone nell'arpa
	_harp_key.visible = (not bool(state["has_music_key"])) and (not bool(state["door_unlocked"])) and (is_past or metro_wedged)
	if _harp_key.visible:
		_harp_key.rotation.y = elapsed * 1.15

	# Giradischi anni '50 che ruota nel 1956 (con salto puntina se urtato da Sol)
	if _vinyl_bump_t > 0.0:
		_vinyl_bump_t = maxf(0.0, _vinyl_bump_t - dt)
	if is_past:
		_vinyl_disc.rotation.y += dt * (2.6 if _vinyl_bump_t <= 0.0 else -1.2)
		_turntable_tonearm.rotation.y = sin(elapsed * 22.0) * 0.18 if _vinyl_bump_t > 0.0 else 0.0
	else:
		_turntable_tonearm.rotation.y = -0.35

	# Oggetti vissuti 1956 vs decaduti 2056
	_stand_1956.visible = is_past
	_stand_2056.visible = not is_past
	_ficus_1956.visible = is_past
	_ficus_2056.visible = not is_past
	_portrait_frame.rotation.z = 0.0 if is_past else -0.24
	_poster_frame.rotation.z = 0.0 if is_past else 0.34
	_poster_frame.position.y = 2.38 if is_past else 1.78
	_leaves_2056.visible = not is_past

	for i in range(_tea_steam_nodes.size()):
		var tn := _tea_steam_nodes[i]
		tn.visible = is_past
		if is_past:
			var cyc := fmod(elapsed * 0.45 + float(i) * 0.33, 1.0)
			tn.position = Vector3(-3.52 + sin(elapsed * 1.4 + float(i)) * 0.03, 0.66 + cyc * 0.48, 4.32)

	# Fascio di sole caldo vs luce lunare morbida
	var warm_f := maxf(0.0, 1.0 - timeline_blend * 1.2)
	var moon_f := smoothstep(0.18, 0.95, timeline_blend)
	_sunbeam_mat.albedo_color.a = warm_f * 0.22
	_moon_pool_mat.albedo_color.a = moon_f * 0.20
