class_name Room4Music
extends RoomBase

## Stanza 4: La Sala da Musica (1956 Sol <-> 2056 Nyx)
## Scenografia completa anni '50 (boiserie, carta da parati, finestra ad arco Ovest con tenda di velluto a pieghe morbide,
## giradischi, poltrona borgogna con cuscini e gambe, libreria spartiti, violoncello, porta incorniciata Est) + tastiera suonabile (18 tasti).

const PIANO_X: float = -3.15
const PIANO_Z: float = -1.25
const NUM_WHITE_KEYS: int = 18

var _wallpaper_mat: StandardMaterial3D
var _window_glass_mat: StandardMaterial3D
var _transom_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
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

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# 1. Pavimento parquet scuro caldo + tappeto persiano sobrio
	var pq_tex := ProcTextures.parquet()
	var floor_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.86, 0.76, 0.64), 0.84, 0.0, pq_tex))
	floor_mat.uv1_scale = Vector3(4.8, 6.4, 1.0)

	# 2. Materiali nobili
	var walnut_tex := ProcTextures.wood_grain(Color(0.30, 0.18, 0.12), Color(0.18, 0.10, 0.07))
	var boiserie_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.84, 0.0, walnut_tex))
	var trim_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.18, 0.11, 0.07), 0.84))
	_wallpaper_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.92, 0.88, 0.82), 0.92, 0.0, ProcTextures.wallpaper_1956(false)))
	_wallpaper_mat.uv1_scale = Vector3(3.4, 2.2, 1.0)

	var ebony := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.06, 0.055, 0.065), 0.16, 0.12))
	var brass := MeshKit.mat(Color(0.80, 0.62, 0.26), 0.22, 0.90)
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.84, 0.0, walnut_tex))
	var velvet := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.93, 0.0, ProcTextures.fabric_weave(Color(0.32, 0.09, 0.12))))
	var velvet_deep := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.94, 0.0, ProcTextures.fabric_weave(Color(0.24, 0.07, 0.09))))
	var pillow_ochre := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.92, 0.0, ProcTextures.fabric_weave(Color(0.56, 0.42, 0.24))))
	var ivory := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.91, 0.84), 0.28))

	# Guscio architettonico a tutta altezza (6.8u, pavimento esteso a Sud, parete Est con porta incassata)
	SceneryKit.build_room_shell(self, room_width, room_depth, floor_mat, boiserie_mat, _wallpaper_mat, trim_mat, 1.24, 6.8, true)

	var rug_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.90, 0.86, 0.82), 0.94, 0.0, ProcTextures.salon_rug()))
	MeshKit.plane(self, Vector2(6.4, 5.0), Vector3(-1.55, 0.012, 0.25), rug_mat)

	# Porta d'uscita Est incassata nella parete Est
	_transom_mat = MeshKit.mat(Color(0.68, 0.58, 0.44), 0.22, 0.0, null, Color(0.86, 0.66, 0.36), 0.36)
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, -0.85), -PI * 0.5)

	# 3. Grande finestra incassata Ovest con davanzale, fascio volumetrico, pulviscolo e tenda di velluto interattiva
	var west_win_rig := _add_window(Vector3(-hw + 0.02, 2.48, -0.65), PI * 0.5, 2.28, 2.60, {
		"curtains": false,
		"shaft_length": 7.2,
		"shaft_tilt_x": 0.52,
		"shaft_yaw_y": 0.10,
		"pool_dist": 3.55,
		"dust_count": 14,
		"shaft_strength": 1.15,
	})
	_window_glass_mat = west_win_rig["glass_mat"]

	MeshKit.cyl(self, 0.028, 0.028, 3.05, Vector3(-5.92, 3.86, -0.65), brass, Vector3(PI * 0.5, 0.0, 0.0))
	MeshKit.sphere(self, 0.055, Vector3(-5.92, 3.86, -2.18), brass)
	MeshKit.sphere(self, 0.055, Vector3(-5.92, 3.86, 0.88), brass)
	for rbz in [-1.96, 0.66]:
		MeshKit.box(self, Vector3(0.36, 0.055, 0.055), Vector3(-6.10, 3.86, rbz), brass)
		MeshKit.box(self, Vector3(0.04, 0.16, 0.10), Vector3(-6.22, 3.86, rbz), brass)

	_curtain_hanging = Node3D.new()
	add_child(_curtain_hanging)
	for vi in range(11):
		var vz := -2.02 + float(vi) * 0.275
		MeshKit.cyl(_curtain_hanging, 0.12, 0.14, 0.34, Vector3(-5.86, 3.72, vz), velvet_deep if vi % 2 == 0 else velvet, Vector3.ZERO, 12)
	for fi in range(6):
		var fz := -1.96 + float(fi) * 0.165
		var fx := -5.88 + sin(float(fi) * 1.4) * 0.045
		var fmat := velvet if fi % 2 == 0 else velvet_deep
		MeshKit.cyl(_curtain_hanging, 0.095, 0.115, 3.62, Vector3(fx, 2.02, fz), fmat, Vector3(0.0, 0.0, -0.015), 12)
		MeshKit.cyl(_curtain_hanging, 0.042, 0.042, 0.03, Vector3(-5.92, 3.86, fz), brass, Vector3(PI * 0.5, 0, 0), 10)
	for fj in range(6):
		var fz2 := -0.08 + float(fj) * 0.165
		var fx2 := -5.84 + cos(float(fj) * 1.3) * 0.05
		var fmat2 := velvet if fj % 2 == 0 else velvet_deep
		MeshKit.cyl(_curtain_hanging, 0.095, 0.125, 3.62, Vector3(fx2, 2.02, fz2), fmat2, Vector3(0.0, 0.0, -0.04), 12)
		MeshKit.cyl(_curtain_hanging, 0.042, 0.042, 0.03, Vector3(-5.92, 3.86, fz2), brass, Vector3(PI * 0.5, 0, 0), 10)

	_tassel_node = Node3D.new()
	_tassel_node.position = Vector3(-5.54, 0.56, 0.54)
	add_child(_tassel_node)
	MeshKit.cyl(_tassel_node, 0.025, 0.025, 0.64, Vector3(0.0, 0.42, 0.0), brass)
	MeshKit.cyl(_tassel_node, 0.052, 0.082, 0.22, Vector3(0.0, 0.06, 0.0), brass)

	_curtain_fallen = Node3D.new()
	add_child(_curtain_fallen)
	for fold_idx in range(5):
		var fz := -0.32 + float(fold_idx) * 0.22
		var fm := velvet if fold_idx % 2 == 0 else velvet_deep
		MeshKit.cyl(_curtain_fallen, 0.20, 0.24, 1.18, Vector3(-5.16, 0.24 + sin(float(fold_idx)) * 0.04, fz), fm, Vector3(0.0, 0.08, PI * 0.44), 12)
		MeshKit.cyl(_curtain_fallen, 0.18, 0.22, 1.08, Vector3(-4.46, 0.60 + cos(float(fold_idx)) * 0.03, fz), fm, Vector3(0.0, -0.06, PI * 0.40), 12)
	MeshKit.box(_curtain_fallen, Vector3(0.76, 0.14, 1.06), Vector3(-4.04, 0.90, 0.08), velvet, Vector3(0.0, 0.04, -0.08))
	_curtain_fallen.visible = false

	# 4. Pianoforte a coda lucido al centro-sinistra (-3.15, 0, -1.25)
	var piano_root := Node3D.new()
	piano_root.position = Vector3(PIANO_X, 0.0, PIANO_Z)
	add_child(piano_root)
	MeshKit.contact_shadow(self, Vector2(2.85, 3.35), Vector3(PIANO_X - 0.05, 0.014, PIANO_Z - 0.15), 0.62)
	MeshKit.box(piano_root, Vector3(2.38, 0.36, 1.68), Vector3(0.0, 0.86, 0.36), ebony)
	MeshKit.cyl(piano_root, 1.08, 1.08, 0.36, Vector3(-0.14, 0.86, -0.82), ebony, Vector3.ZERO, 24)
	var soundboard_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.54, 0.24), 0.34, 0.55))
	MeshKit.box(piano_root, Vector3(2.10, 0.04, 1.48), Vector3(0.0, 1.03, 0.28), soundboard_mat)
	MeshKit.cyl(piano_root, 0.92, 0.92, 0.04, Vector3(-0.14, 1.03, -0.76), soundboard_mat, Vector3.ZERO, 18)
	for lp in [Vector3(-1.02, 0.34, 1.02), Vector3(1.02, 0.34, 1.02), Vector3(-0.14, 0.34, -1.56)]:
		MeshKit.cyl(piano_root, 0.085, 0.058, 0.68, lp, ebony)
		MeshKit.cyl(piano_root, 0.045, 0.045, 0.05, Vector3(lp.x, 0.025, lp.z), brass)
	MeshKit.box(piano_root, Vector3(0.46, 0.10, 0.14), Vector3(0.0, 0.14, 0.68), ebony)
	MeshKit.cyl(piano_root, 0.03, 0.03, 0.58, Vector3(-0.12, 0.42, 0.68), ebony)
	MeshKit.cyl(piano_root, 0.03, 0.03, 0.58, Vector3(0.12, 0.42, 0.68), ebony)
	for px in [-0.11, 0.0, 0.11]:
		MeshKit.box(piano_root, Vector3(0.05, 0.03, 0.18), Vector3(px, 0.08, 0.78), brass)

	# Tastiera suonabile (18 tasti bianchi + 13 tasti neri)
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

	var sheet_mat := MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.sheet_music(false))
	MeshKit.box(piano_root, Vector3(0.84, 0.42, 0.03), Vector3(0.0, 1.24, 0.98), ebony, Vector3(-0.24, 0.0, 0.0))
	MeshKit.plane(piano_root, Vector2(0.72, 0.34), Vector3(0.0, 1.25, 1.00), sheet_mat, Vector3(PI * 0.5 - 0.24, 0.0, 0.0))

	_piano_lid_pivot = Node3D.new()
	_piano_lid_pivot.position = Vector3(-1.16, 1.05, 0.0)
	piano_root.add_child(_piano_lid_pivot)
	MeshKit.box(_piano_lid_pivot, Vector3(2.38, 0.05, 1.68), Vector3(1.16, 0.025, 0.36), ebony)
	MeshKit.cyl(_piano_lid_pivot, 1.08, 1.08, 0.05, Vector3(1.02, 0.025, -0.82), ebony, Vector3.ZERO, 24)
	_piano_prop_rod = MeshKit.cyl(piano_root, 0.02, 0.02, 1.15, Vector3(0.95, 1.56, 0.16), brass, Vector3(0.0, 0.0, 0.24))

	_broken_strings_grp = Node3D.new()
	_broken_strings_grp.position = Vector3(PIANO_X, 1.06, PIANO_Z)
	add_child(_broken_strings_grp)
	for si in range(6):
		var sx := -0.65 + float(si) * 0.26
		MeshKit.cyl(_broken_strings_grp, 0.008, 0.008, 1.45, Vector3(sx, 0.02, -0.18), brass, Vector3(PI * 0.5 + 0.06, float(si) * 0.04, 0.0))
	_broken_strings_grp.visible = false

	_harp_key = MeshKit.build_key("brass", 1.25)
	_harp_key.position = Vector3(-3.26, 1.08, -1.20)
	add_child(_harp_key)

	_metronome_node = Node3D.new()
	_metronome_node.position = Vector3(-2.62, 1.04, -0.36)
	add_child(_metronome_node)
	MeshKit.cyl(_metronome_node, 0.07, 0.15, 0.36, Vector3(0.0, 0.18, 0.0), walnut, Vector3.ZERO, 4)
	MeshKit.box(_metronome_node, Vector3(0.11, 0.28, 0.02), Vector3(0.0, 0.17, 0.10), brass)
	_metronome_pendulum = MeshKit.cyl(_metronome_node, 0.01, 0.01, 0.28, Vector3(0.0, 0.18, 0.12), brass)

	MeshKit.contact_shadow(self, Vector2(1.40, 0.82), Vector3(PIANO_X, 0.014, 1.08), 0.45)
	_bench_intact = Node3D.new()
	_bench_intact.position = Vector3(PIANO_X, 0.0, 1.08)
	add_child(_bench_intact)
	ModelKit.place(_bench_intact, "benchCushion", Vector3(1.18, 0.50, 0.58), Vector3.ZERO, 0.0, ageable_materials, {"wood": ebony, "carpet": velvet})

	_bench_rotted = Node3D.new()
	_bench_rotted.position = Vector3(PIANO_X, 0.0, 1.08)
	add_child(_bench_rotted)
	MeshKit.box(_bench_rotted, Vector3(0.56, 0.08, 0.54), Vector3(-0.26, 0.14, 0.04), walnut, Vector3(0.14, 0.12, -0.45))
	MeshKit.box(_bench_rotted, Vector3(0.52, 0.08, 0.50), Vector3(0.28, 0.10, -0.06), walnut, Vector3(-0.18, -0.22, 0.38))
	_bench_rotted.visible = false

	# 5. Credenza giradischi GLB a sinistra + pouf GLB gradino
	MeshKit.contact_shadow(self, Vector2(1.36, 1.72), Vector3(-5.50, 0.006, 2.55), 0.52)
	ModelKit.place(self, "sideTableDrawers", Vector3(1.44, 0.78, 1.06), Vector3(-5.50, 0.0, 2.55), PI * 0.5, ageable_materials, {"wood": walnut, "metal": brass})
	MeshKit.box(self, Vector3(0.62, 0.10, 0.62), Vector3(-5.48, 0.83, 2.52), ebony)
	_vinyl_disc = MeshKit.cyl(self, 0.24, 0.24, 0.015, Vector3(-5.48, 0.89, 2.52), MeshKit.mat(Color(0.05, 0.05, 0.06), 0.18, 0.1), Vector3.ZERO, 20)
	MeshKit.cyl(self, 0.07, 0.07, 0.018, Vector3(-5.48, 0.892, 2.52), MeshKit.mat(Color(0.62, 0.20, 0.15), 0.62))
	_turntable_tonearm = Node3D.new()
	_turntable_tonearm.position = Vector3(-5.24, 0.90, 2.28)
	add_child(_turntable_tonearm)
	MeshKit.cyl(_turntable_tonearm, 0.012, 0.012, 0.32, Vector3(-0.10, 0.01, 0.12), brass, Vector3(PI * 0.5, -0.62, 0.0))

	MeshKit.contact_shadow(self, Vector2(1.05, 1.05), Vector3(-4.50, 0.006, 2.96), 0.45)
	ModelKit.place(self, "loungeSofaOttoman", Vector3(0.88, 0.42, 0.88), Vector3(-4.50, 0.0, 2.96), 0.35, ageable_materials, {"wood": trim_mat, "carpet": velvet})

	# 6. Poltrona borgogna scuro GLB + tavolino tè GLB
	MeshKit.contact_shadow(self, Vector2(1.42, 1.38), Vector3(-4.92, 0.006, 4.30), 0.52)
	ModelKit.place(self, "loungeChair", Vector3(1.12, 0.96, 1.04), Vector3(-4.92, 0.0, 4.30), 0.62, ageable_materials, {"carpet": velvet, "wood": trim_mat})

	MeshKit.contact_shadow(self, Vector2(1.05, 1.05), Vector3(-3.55, 0.006, 4.35), 0.45)
	ModelKit.place(self, "sideTable", Vector3(0.88, 0.56, 0.88), Vector3(-3.55, 0.0, 4.35), 0.0, ageable_materials, {"wood": walnut})
	MeshKit.cyl(self, 0.07, 0.055, 0.09, Vector3(-3.52, 0.60, 4.32), ivory)
	var steam_m := StandardMaterial3D.new()
	steam_m.albedo_color = Color(0.94, 0.92, 0.90, 0.22)
	steam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ti in range(3):
		_tea_steam_nodes.append(MeshKit.sphere(self, 0.045, Vector3(-3.52, 0.72 + float(ti) * 0.16, 4.32), steam_m))

	# 7. Due finestre incassate Nord con davanzali, tende morbide, fasci di luce e pulviscolo
	for wx in [-2.85, 2.25]:
		_add_window(Vector3(wx, 2.68, -hd + 0.02), 0.0, 1.78, 2.18, {
			"curtains": true,
			"curtain_color": Color(0.36, 0.13, 0.16),
			"shaft_length": 6.0,
			"shaft_tilt_x": 0.54,
			"shaft_yaw_y": 0.14,
			"pool_dist": 3.10,
			"dust_count": 9,
			"shaft_strength": 0.95,
		})
	_add_plaster_patch(Vector3(-0.35, 3.85, -hd + 0.03), 0.0, Vector2(1.05, 0.86))
	_add_plaster_patch(Vector3(4.55, 3.65, -hd + 0.03), 0.0, Vector2(1.00, 0.85))
	_add_painting(Vector3(hw - 0.03, 2.58, 1.85), -PI * 0.5, Vector2(0.84, 0.66), 0, -0.15)

	MeshKit.contact_shadow(self, Vector2(2.55, 0.96), Vector3(-0.30, 0.006, -4.80), 0.50)
	ModelKit.place(self, "bookcaseOpenLow", Vector3(1.12, 0.96, 0.66), Vector3(-0.86, 0.0, -4.80), 0.0, ageable_materials, {"wood": walnut})
	ModelKit.place(self, "bookcaseOpenLow", Vector3(1.12, 0.96, 0.66), Vector3(0.26, 0.0, -4.80), 0.0, ageable_materials, {"wood": walnut})
	for bbx in [-1.06, -0.62, 0.06, 0.46]:
		ModelKit.place(self, "books", Vector3(0.32, 0.24, 0.26), Vector3(bbx, 0.52, -4.74), 0.0, ageable_materials, {}, true)
	_lamp_shade_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.80, 0.68, 0.48), 0.82, 0.0, null, Color(0.96, 0.72, 0.34), 0.62))
	ModelKit.place(self, "lampRoundTable", Vector3(0.38, 0.46, 0.38), Vector3(0.42, 0.96, -4.78), 0.0, ageable_materials, {"metal": brass, "lamp": _lamp_shade_mat}, true)

	_portrait_frame = Node3D.new()
	_portrait_frame.position = Vector3(-0.30, 2.52, -5.04)
	add_child(_portrait_frame)
	MeshKit.cyl(_portrait_frame, 0.42, 0.42, 0.05, Vector3.ZERO, brass, Vector3(PI * 0.5, 0.0, 0.0), 20)
	MeshKit.cyl(_portrait_frame, 0.35, 0.35, 0.06, Vector3(0, 0, 0.01), MeshKit.mat(Color.WHITE, 0.88, 0.0, ProcTextures.painting_tex(1, false)), Vector3(PI * 0.5, 0.0, 0.0), 20)

	_poster_frame = Node3D.new()
	_poster_frame.position = Vector3(4.32, 2.38, -5.04)
	add_child(_poster_frame)
	MeshKit.box(_poster_frame, Vector3(0.82, 1.08, 0.04), Vector3.ZERO, trim_mat, Vector3.ZERO, false)
	MeshKit.plane(_poster_frame, Vector2(0.70, 0.94), Vector3(0, 0, 0.03), sheet_mat, Vector3(PI * 0.5, 0.0, 0.0))

	# 8. Violoncello classico scolpito e proporzionato (ZERO sfere rosse!), leggio, ficus, piantana, appendiabiti
	MeshKit.contact_shadow(self, Vector2(0.76, 0.76), Vector3(3.65, 0.006, -3.55), 0.42)
	_build_stylized_cello(Vector3(3.65, 0.0, -3.55), -0.58, ebony, brass, walnut)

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

	# Pianta in vaso GLB (zero sfere verdi!) -> rami secchi nel 2056
	MeshKit.contact_shadow(self, Vector2(0.88, 0.88), Vector3(4.62, 0.006, -4.42), 0.48)
	var pot_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.28, 0.18), 0.88))
	var leaf_green := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.16, 0.34, 0.17), 0.86))
	_ficus_1956 = Node3D.new()
	_ficus_1956.position = Vector3(4.62, 0.0, -4.42)
	add_child(_ficus_1956)
	ModelKit.place(_ficus_1956, "pottedPlant", Vector3(1.05, 1.72, 1.05), Vector3.ZERO, 0.4, ageable_materials, {"wood": pot_mat, "woodDark": trim_mat, "plant": leaf_green}, true)

	_ficus_2056 = Node3D.new()
	_ficus_2056.position = Vector3(4.62, 0.0, -4.42)
	add_child(_ficus_2056)
	MeshKit.cyl(_ficus_2056, 0.30, 0.22, 0.46, Vector3(0, 0.23, 0), pot_mat)
	var dry_wood := MeshKit.mat(Color(0.26, 0.21, 0.16), 0.96)
	MeshKit.cyl(_ficus_2056, 0.025, 0.055, 0.92, Vector3(0, 0.92, 0), dry_wood)
	MeshKit.cyl(_ficus_2056, 0.012, 0.025, 0.44, Vector3(-0.16, 1.32, 0.10), dry_wood, Vector3(0.3, 0.0, 0.58))
	MeshKit.cyl(_ficus_2056, 0.012, 0.025, 0.40, Vector3(0.16, 1.28, -0.08), dry_wood, Vector3(-0.25, 0.0, -0.52))
	_ficus_2056.visible = false

	# Piantana GLB + appendiabiti GLB
	MeshKit.contact_shadow(self, Vector2(0.65, 0.65), Vector3(4.78, 0.006, -2.85), 0.40)
	ModelKit.place(self, "lampRoundFloor", Vector3(0.66, 2.08, 0.66), Vector3(4.78, 0.0, -2.85), 0.0, ageable_materials, {"metal": brass, "lamp": _lamp_shade_mat}, true)

	MeshKit.contact_shadow(self, Vector2(0.68, 0.68), Vector3(5.38, 0.006, 1.52), 0.36)
	ModelKit.place(self, "coatRackStanding", Vector3(0.66, 1.98, 0.66), Vector3(5.38, 0.0, 1.52), 0.4, ageable_materials, {"wood": walnut}, true)

	_sunbeam_mat = StandardMaterial3D.new()
	_sunbeam_mat.albedo_texture = ProcTextures.soft_pool()
	_sunbeam_mat.albedo_color = Color(0.96, 0.78, 0.48, 0.16)
	_sunbeam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sunbeam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(self, Vector2(3.8, 3.2), Vector3(-2.6, 0.018, -3.1), _sunbeam_mat)
	MeshKit.plane(self, Vector2(3.4, 3.0), Vector3(2.2, 0.018, -3.0), _sunbeam_mat)

	_moon_pool_mat = StandardMaterial3D.new()
	_moon_pool_mat.albedo_texture = ProcTextures.soft_pool()
	_moon_pool_mat.albedo_color = Color(0.50, 0.66, 0.90, 0.0)
	_moon_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	MeshKit.plane(self, Vector2(4.4, 3.8), Vector3(-2.6, 0.016, -2.6), _moon_pool_mat)

	_leaves_2056 = Node3D.new()
	add_child(_leaves_2056)
	var autumn_m := MeshKit.mat(Color(0.46, 0.24, 0.12), 0.92)
	for lpos in [Vector3(-2.4, 0.02, -4.1), Vector3(-3.1, 0.02, -3.7), Vector3(1.9, 0.02, -4.0), Vector3(2.5, 0.02, -3.6), Vector3(-5.1, 0.02, -1.2)]:
		MeshKit.box(_leaves_2056, Vector3(0.14, 0.012, 0.09), lpos, autumn_m, Vector3(0.0, lpos.x * 1.4, 0.0))
	_leaves_2056.visible = false

	# 9. Luci calde accoglienti (1956) + luce lunare azzurro-argento ben leggibile (2056)
	_add_warm_light(Vector3(0.42, 1.80, -4.25), Color(1.0, 0.76, 0.44), 1.25, 8.2)
	_add_warm_light(Vector3(4.5, 2.20, -2.65), Color(1.0, 0.78, 0.48), 1.18, 8.2)
	_add_warm_light(Vector3(-3.4, 2.35, 1.4), Color(0.98, 0.78, 0.50), 0.96, 8.0)

	_add_moon_light(Vector3(-3.8, 3.2, -1.1), Color(0.494, 0.659, 0.859), 1.60, 13.8)
	_add_moon_light(Vector3(2.8, 3.0, 1.0), Color(0.46, 0.64, 0.88), 1.30, 12.8)
	_add_moon_light(Vector3(0.0, 2.8, -2.6), Color(0.44, 0.62, 0.86), 1.00, 11.5)

	_add_cobweb(Vector3(-5.8, 3.75, -4.8), 0.7)
	_add_cobweb(Vector3(5.6, 3.75, -4.8), -0.7)

	era_props = EraProps.new()
	era_props.build_for_room("room4", ageable_materials)
	add_child(era_props)


func _build_stylized_cello(pos: Vector3, rot_y: float, ebony: Material, brass: Material, walnut: Material) -> void:
	var cello := Node3D.new()
	cello.position = pos
	cello.rotation.y = rot_y
	add_child(cello)

	# Supporto in legno scuro da terra (regge il violoncello in posizione naturale e inclinata)
	MeshKit.box(cello, Vector3(0.34, 0.04, 0.34), Vector3(0.0, 0.02, -0.04), ebony)
	MeshKit.box(cello, Vector3(0.04, 0.46, 0.04), Vector3(-0.14, 0.25, -0.14), ebony, Vector3(0.14, 0.0, 0.0))
	MeshKit.box(cello, Vector3(0.04, 0.46, 0.04), Vector3(0.14, 0.25, -0.14), ebony, Vector3(0.14, 0.0, 0.0))

	var body := Node3D.new()
	body.position = Vector3(0.0, 0.0, 0.0)
	body.rotation.x = -0.12
	cello.add_child(body)

	var spruce := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.34, 0.06, ProcTextures.wood_grain(Color(0.58, 0.30, 0.14), Color(0.42, 0.20, 0.09))))
	var maple_rib := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.18, 0.09), 0.44, 0.04))
	var fhole_mat := MeshKit.mat(Color(0.06, 0.04, 0.03), 0.96)
	var bridge_mat := MeshKit.mat(Color(0.80, 0.68, 0.48), 0.78)

	# Puntale d'ottone
	MeshKit.cyl(body, 0.009, 0.009, 0.28, Vector3(0.0, 0.14, 0.0), brass, Vector3.ZERO, 8)
	# Cassa armonica sagomata a 8 piatto (fascia inferiore + vita a C + fascia superiore) — ZERO sfere!
	var lower_bout := MeshKit.cyl(body, 0.23, 0.23, 0.115, Vector3(0.0, 0.50, 0.0), spruce, Vector3(PI * 0.5, 0.0, 0.0), 20)
	lower_bout.scale = Vector3(1.06, 1.0, 1.12)
	var waist := MeshKit.box(body, Vector3(0.24, 0.28, 0.112), Vector3(0.0, 0.74, 0.0), maple_rib)
	waist.scale = Vector3(1.0, 1.0, 1.0)
	var upper_bout := MeshKit.cyl(body, 0.185, 0.185, 0.112, Vector3(0.0, 0.94, 0.0), spruce, Vector3(PI * 0.5, 0.0, 0.0), 20)
	upper_bout.scale = Vector3(1.02, 1.0, 1.05)

	# Fori a effe (f-holes) simmetrici sulla tavola armonica
	for side_v in [-1.0, 1.0]:
		var side_f: float = float(side_v)
		MeshKit.box(body, Vector3(0.016, 0.16, 0.010), Vector3(side_f * 0.082, 0.72, 0.058), fhole_mat, Vector3(0.0, 0.0, -side_f * 0.14), false)

	# Cordiera, ponticello in acero, tastiera in ebano, manico e riccio con 4 piroli
	MeshKit.box(body, Vector3(0.056, 0.21, 0.018), Vector3(0.0, 0.43, 0.068), ebony)
	MeshKit.box(body, Vector3(0.092, 0.052, 0.014), Vector3(0.0, 0.67, 0.072), bridge_mat)
	MeshKit.box(body, Vector3(0.052, 0.56, 0.022), Vector3(0.0, 1.08, 0.068), ebony)
	MeshKit.box(body, Vector3(0.044, 0.36, 0.036), Vector3(0.0, 1.30, 0.036), walnut)
	MeshKit.box(body, Vector3(0.048, 0.15, 0.040), Vector3(0.0, 1.54, 0.032), ebony)
	MeshKit.cyl(body, 0.032, 0.032, 0.044, Vector3(0.0, 1.63, 0.030), ebony, Vector3(0.0, 0.0, PI * 0.5), 12)
	for py_v in [1.49, 1.56]:
		var py_f: float = float(py_v)
		for ps_v in [-1.0, 1.0]:
			var ps_f: float = float(ps_v)
			MeshKit.cyl(body, 0.008, 0.012, 0.075, Vector3(ps_f * 0.048, py_f, 0.032), ebony, Vector3(0.0, 0.0, PI * 0.5), 8)
	# 4 corde sottili tese dal capotasto alla cordiera
	for si in range(4):
		var sx := -0.018 + float(si) * 0.012
		MeshKit.cyl(body, 0.0022, 0.0022, 1.02, Vector3(sx, 0.94, 0.082), brass, Vector3.ZERO, 6)

	# Archetto appoggiato di lato allo strumento
	var bow := Node3D.new()
	bow.position = Vector3(0.24, 0.58, 0.06)
	bow.rotation = Vector3(0.04, 0.0, 0.16)
	cello.add_child(bow)
	MeshKit.cyl(bow, 0.007, 0.009, 1.12, Vector3.ZERO, walnut, Vector3.ZERO, 8)
	MeshKit.box(bow, Vector3(0.008, 1.06, 0.006), Vector3(-0.018, 0.0, 0.0), MeshKit.mat(Color(0.88, 0.86, 0.80), 0.72), Vector3.ZERO, false)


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
		{"x": PIANO_X, "z": 0.10, "w": 2.26, "d": 0.68, "top_y": 0.96},
		{"x": PIANO_X, "z": -1.10, "w": 2.18, "d": 1.65, "top_y": 1.04},
		{"x": -5.50, "z": 2.55, "w": 1.06, "d": 1.44, "top_y": 0.76},
		{"x": -4.50, "z": 2.96, "w": 0.88, "d": 0.88, "top_y": 0.42},
		{"x": -3.55, "z": 4.35, "w": 0.92, "d": 0.92, "top_y": 0.56},
		{"x": -0.30, "z": -4.80, "w": 2.26, "d": 0.66, "top_y": 0.96},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cat_id == "sol":
		out.append({"x": PIANO_X, "z": 1.08, "w": 1.24, "d": 0.68, "top_y": 0.50})
	if bool(state["music_curtain_dropped"]):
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
	if cat_id == "nyx":
		cols.append({"x": PIANO_X, "z": 1.08, "w": 1.16, "d": 0.64, "max_y": 0.58})
		if not bool(state["music_metronome_wedged"]):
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

	_wallpaper_mat.albedo_texture = ProcTextures.wallpaper_1956(not is_past)

	var warm_f := maxf(0.0, 1.0 - timeline_blend * 1.35)
	var moon_f := smoothstep(0.14, 0.92, timeline_blend)
	_transom_mat.albedo_color = Color(0.68, 0.58, 0.44).lerp(Color(0.24, 0.34, 0.54), timeline_blend)
	_transom_mat.emission = Color(0.86, 0.66, 0.36).lerp(Color(0.32, 0.50, 0.80), timeline_blend)
	_transom_mat.emission_energy_multiplier = lerpf(0.36, 0.24, timeline_blend)
	_lamp_shade_mat.emission_energy_multiplier = warm_f * 0.62

	_curtain_hanging.visible = not curtain_dropped
	_tassel_node.visible = not curtain_dropped
	_curtain_fallen.visible = curtain_dropped

	_bench_intact.visible = is_past
	_bench_rotted.visible = not is_past

	var lid_target_z: float = 0.66 if is_past else (0.52 if metro_wedged else 0.03)
	_piano_lid_pivot.rotation.z = lerpf(_piano_lid_pivot.rotation.z, lid_target_z, clampf(4.8 * dt, 0.0, 1.0))
	_piano_prop_rod.visible = is_past

	var target_m_pos := Vector3(-2.16, 1.04, -0.50) if metro_wedged else Vector3(-2.62, 1.04, -0.36)
	_metronome_node.position = _metronome_node.position.lerp(target_m_pos, clampf(5.0 * dt, 0.0, 1.0))
	_metronome_node.rotation.z = lerpf(_metronome_node.rotation.z, -0.26 if metro_wedged else 0.0, clampf(5.0 * dt, 0.0, 1.0))
	_metronome_pendulum.rotation.z = sin(elapsed * 4.4) * 0.42 if (is_past and not metro_wedged) else 0.14

	for i in range(_piano_key_meshes.size()):
		if _piano_key_press[i] > 0.0:
			_piano_key_press[i] = maxf(0.0, _piano_key_press[i] - dt * 3.8)
		_piano_key_meshes[i].position.y = _piano_key_base_y - _piano_key_press[i] * 0.024

	_broken_strings_grp.visible = not is_past
	if _string_twang_t > 0.0:
		_string_twang_t = maxf(0.0, _string_twang_t - dt)
		_broken_strings_grp.position.y = 1.06 + sin(elapsed * 48.0) * 0.012 * _string_twang_t
	else:
		_broken_strings_grp.position.y = 1.06

	_harp_key.visible = (not bool(state["has_music_key"])) and (not bool(state["door_unlocked"])) and (is_past or metro_wedged)
	if _harp_key.visible:
		_harp_key.rotation.y = elapsed * 1.15

	if _vinyl_bump_t > 0.0:
		_vinyl_bump_t = maxf(0.0, _vinyl_bump_t - dt)
	if is_past:
		_vinyl_disc.rotation.y += dt * (2.6 if _vinyl_bump_t <= 0.0 else -1.2)
		_turntable_tonearm.rotation.y = sin(elapsed * 22.0) * 0.18 if _vinyl_bump_t > 0.0 else 0.0
	else:
		_turntable_tonearm.rotation.y = -0.35

	_stand_1956.visible = is_past
	_stand_2056.visible = not is_past
	_ficus_1956.visible = is_past
	_ficus_2056.visible = not is_past
	_portrait_frame.rotation.z = 0.0 if is_past else -0.20
	_poster_frame.rotation.z = 0.0 if is_past else 0.16
	_poster_frame.position.y = 2.38 if is_past else 2.26
	_leaves_2056.visible = not is_past

	for i in range(_tea_steam_nodes.size()):
		var tn := _tea_steam_nodes[i]
		tn.visible = is_past
		if is_past:
			var cyc := fmod(elapsed * 0.45 + float(i) * 0.33, 1.0)
			tn.position = Vector3(-3.52 + sin(elapsed * 1.4 + float(i)) * 0.03, 0.66 + cyc * 0.48, 4.32)

	_sunbeam_mat.albedo_color.a = warm_f * 0.16
	_moon_pool_mat.albedo_color.a = moon_f * 0.18
