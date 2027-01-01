class_name Room4Music
extends RoomBase

## Stanza 4: La Sala da Musica (1956 Sol <-> 2056 Nyx)
## Enigma musicale "gatto + tempo":
## Sol (1956) avvia il giradischi -> 4 tasti del pianoforte si illuminano d'oro ->
## Sol suona il motivo sui tasti -> nel 2056 i tasti brillano di un eco lunare ->
## Nyx (2056) completa l'accordo sui tasti illuminati e apre la porta finale verso il ricongiungimento!

const PIANO_X: float = -3.15
const PIANO_Z: float = -1.25
const NUM_WHITE_KEYS: int = 18
const MOTIF_KEY_INDICES: Array[int] = [4, 6, 8, 11]

var _wallpaper_mat: StandardMaterial3D
var _boiserie_mat: StandardMaterial3D
var _window_glass_mat: Material
var _transom_mat: StandardMaterial3D
var _lamp_shade_mat: StandardMaterial3D
var _piano_leg_mat: StandardMaterial3D
var _piano_soundboard_mat: StandardMaterial3D
var _piano_sheet_mat: StandardMaterial3D
var _piano_stand_bar_mat: StandardMaterial3D
var _score_mat: StandardMaterial3D
var _curtain_hanging: Node3D
var _west_curtain_mats: Array[ShaderMaterial] = []
var _bench_intact: Node3D
var _piano_lid_pivot: Node3D
var _piano_prop_rod: MeshInstance3D
var _metronome_node: Node3D
var _metronome_pendulum: Node3D
var _piano_key_meshes: Array[MeshInstance3D] = []
var _piano_key_press: Array[float] = []
var _motif_key_mats: Array[StandardMaterial3D] = []
var _piano_key_base_y: float = 0.96
var _piano_keys_anchor: Node3D
var _turntable_anchor: Node3D
var _vinyl_disc: MeshInstance3D
var _vinyl_label_disc: MeshInstance3D
var _turntable_need_glint: CPUParticles3D
var _turntable_tonearm: Node3D
var _vinyl_bump_t: float = 0.0
var _turntable_paused: bool = true
var _stand_1956: Node3D
var _stand_2056: Node3D
var _curtain_sway_t: float = 0.0
var _ficus_1956: Node3D
var _ficus_2056: Node3D
var _portrait_frame: Node3D
var _portrait_mat: StandardMaterial3D
var _poster_frame: Node3D
var _rug_mesh: MeshInstance3D
var _tea_steam_nodes: Array[MeshInstance3D] = []
var _state_initialized: bool = false
var _prev_vinyl_started: bool = false
var _prev_melody_played: bool = false
var _prev_echo_completed: bool = false
var _echo_spark_timer: float = 0.0
var _current_timeline: float = 0.0
var _piano_spark_mesh: QuadMesh = null
var _free_echo_playing: bool = false
var _mirror_root: Node3D
var _mirror_sheen_mesh: MeshInstance3D
var _mirror_sheen_mat: StandardMaterial3D
var _mirror_sheen_t: float = 0.0
var _mirror_sol_root: Node3D
var _mirror_sol_mats: Array[StandardMaterial3D] = []
var _mirror_sol_alpha: float = 0.0
var _mirror_sol_hold_t: float = 0.0
var _chord_pulse_t: float = 0.0
var _secret_lunar_fireflies: Node3D
var _secret_fireflies_data: Array[Dictionary] = []


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(1.2, 0.0, 2.6)
	spawn_nyx = Vector3(1.8, 0.0, 2.6)
	exit_door_pos = Vector3(5.56, 0.0, -0.85)
	return_entry_spawn_sol = Vector3(4.15, 0.0, -0.85)
	return_entry_spawn_nyx = Vector3(4.15, 0.0, -0.15)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	# 1. Pavimento parquet rovere/noce PBR reale (CC0) con listoni a scala realistica
	var floor_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.94, 0.90, 0.84), 1.0, 0.0, ProcTextures.parquet()))
	floor_mat.uv1_scale = Vector3(4.2, 5.6, 1.0)
	floor_mat.roughness = 1.0
	floor_mat.roughness_texture = ProcTextures.parquet_roughness()
	floor_mat.normal_enabled = true
	floor_mat.normal_texture = ProcTextures.parquet_normal()
	floor_mat.normal_scale = 0.56
	floor_mat.metallic = 0.0
	floor_mat.metallic_specular = 0.14

	# 2. Materiali nobili Sala Musica: indaco profondo su intonaco PBR + modanature avorio + ebano lucido
	var walnut_tex := ProcTextures.wood_grain(Color(0.41, 0.29, 0.22), Color(0.26, 0.18, 0.135))
	var bois_std := MeshKit.mat(Color(0.92, 0.91, 0.88), 1.0, 0.0, ProcTextures.boiserie_panels(false, "ivory"))
	bois_std.set_meta(&"textured_dark_wood_2056", true)
	_boiserie_mat = MeshKit.register_ageable(ageable_materials, bois_std, Color(0.56, 0.65, 0.78), 0.10, Color(0.12, 0.145, 0.19))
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
	var trim_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.56, 0.52), 0.82, 0.0), Color(0.56, 0.65, 0.78), 0.12, Color(0.102, 0.118, 0.155))
	trim_mat.metallic_specular = 0.18
	# Carta da parati Sala da Musica: blu notte desaturato / indaco-perla su intonaco PBR
	var wall_std := MeshKit.mat(Color(0.32, 0.36, 0.50), 1.0, 0.0, ProcTextures.wallpaper_1956(false))
	wall_std.set_meta(&"textured_wall_2056", true)
	_wallpaper_mat = MeshKit.register_ageable(ageable_materials, wall_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.15, 0.18, 0.28))
	_wallpaper_mat.uv1_scale = Vector3(3.4, 2.2, 1.0)
	_wallpaper_mat.normal_enabled = true
	_wallpaper_mat.normal_texture = ProcTextures.wallpaper_normal()
	_wallpaper_mat.normal_scale = 0.38
	_wallpaper_mat.roughness = 1.0
	_wallpaper_mat.roughness_texture = ProcTextures.wallpaper_roughness()

	# Pianoforte a coda: ebano laccato PBR con clearcoat reale (lucido a specchio 1956 <-> polvere a chiazze con riflessi lunari 2056)
	var ebony := StandardMaterial3D.new()
	ebony.set_meta(&"glossy_category", "piano_lacquer")
	ebony.albedo_color = Color(0.055, 0.052, 0.068)
	ebony.roughness = 0.20
	ebony.metallic = 0.08
	ebony.metallic_specular = 0.68
	ebony.clearcoat_enabled = true
	ebony.clearcoat = 0.85
	ebony.clearcoat_roughness = 0.16
	ageable_materials.append({
		"mat": ebony,
		"shader_mat": null,
		"past_color": Color(0.055, 0.052, 0.068),
		"future_color": Color(0.075, 0.086, 0.118),
		"past_rough": 0.20,
		"future_rough": 0.52,
		"past_metallic": 0.08,
		"future_metallic": 0.06,
		"past_clearcoat": 0.85,
		"future_clearcoat": 0.42,
		"past_clearcoat_rough": 0.16,
		"future_clearcoat_rough": 0.34,
		"past_rough_tex": null,
		"future_rough_tex": ProcTextures.piano_dust_roughness(),
	})
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.82, 0.64, 0.26), 0.24, 0.88))
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, walnut_tex))
	walnut.normal_enabled = true
	walnut.normal_texture = ProcTextures.wood_walnut_normal()
	walnut.normal_scale = 0.36
	walnut.roughness = 1.0
	walnut.roughness_texture = ProcTextures.wood_walnut_roughness()
	walnut.metallic_specular = 0.18
	var velvet := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.34, 0.12, 0.22))), Color(0.56, 0.65, 0.78), 0.04, Color(0.18, 0.11, 0.18))
	velvet.normal_enabled = true
	velvet.normal_texture = ProcTextures.velvet_normal()
	velvet.normal_scale = 0.36
	velvet.roughness = 1.0
	velvet.roughness_texture = ProcTextures.textile_roughness()
	velvet.metallic_specular = 0.05
	velvet.set_meta(&"velvet_strength", 0.78)
	var velvet_deep := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.24, 0.08, 0.16))), Color(0.56, 0.65, 0.78), 0.04, Color(0.14, 0.08, 0.15))
	velvet_deep.normal_enabled = true
	velvet_deep.normal_texture = ProcTextures.velvet_normal()
	velvet_deep.normal_scale = 0.36
	velvet_deep.roughness = 1.0
	velvet_deep.roughness_texture = ProcTextures.textile_roughness()
	velvet_deep.metallic_specular = 0.05
	velvet_deep.set_meta(&"velvet_strength", 0.78)
	var pillow_ochre := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 1.0, 0.0, ProcTextures.fabric_weave(Color(0.72, 0.66, 0.50))), Color(0.56, 0.65, 0.78), 0.04, Color(0.22, 0.21, 0.22))
	pillow_ochre.normal_enabled = true
	pillow_ochre.normal_texture = ProcTextures.velvet_normal()
	pillow_ochre.normal_scale = 0.34
	pillow_ochre.roughness = 1.0
	pillow_ochre.roughness_texture = ProcTextures.textile_roughness()
	pillow_ochre.metallic_specular = 0.05
	pillow_ochre.set_meta(&"velvet_strength", 0.72)
	var ivory := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.75, 0.72, 0.66), 0.72), Color(0.58, 0.66, 0.78), 0.10, Color(0.44, 0.43, 0.42))
	ivory.emission_enabled = false

	# Guscio architettonico a tutta altezza (6.8u, pavimento esteso a Sud, parete Est con porta incassata)
	shell_mats = SceneryKit.build_room_shell(self, room_width, room_depth, floor_mat, _boiserie_mat, _wallpaper_mat, trim_mat, 1.24, 6.8, true, ageable_materials)
	var floor_sh := shell_mats.get("floor_mat") as ShaderMaterial
	if floor_sh != null:
		floor_sh.set_shader_parameter("wet_zone_center", Vector2(-4.35, 0.05))
		floor_sh.set_shader_parameter("wet_zone_radius", 2.95)

	var rug_std := MeshKit.mat(Color(0.94, 0.92, 0.90), 1.0, 0.0, ProcTextures.salon_rug(false, "music"))
	rug_std.set_meta(&"preserve_rug_tint_2056", true)
	var rug_mat := MeshKit.register_ageable(ageable_materials, rug_std, Color(0.56, 0.65, 0.78), 0.0, Color(0.48, 0.52, 0.62))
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
	_rug_mesh = MeshKit.thick_rug(self, Vector2(6.4, 5.0), Vector3(-1.55, 0.018, 0.25), rug_mat, Vector3(0.0, 0.018, 0.0), 0.012)
	_rug_mesh.set_meta(&"skip_dust_2056", true)
	_rug_mesh.set_meta(&"is_rug", true)
	_add_rug_fringes(_rug_mesh, Vector2(6.4, 5.0))
	register_reactive_fabric(_rug_mesh, Vector2(3.20, 2.50), false)

	# Porta d'uscita Est incassata nella parete Est
	_transom_mat = MeshKit.mat(Color(0.68, 0.58, 0.44), 0.22, 0.0, null, Color(0.86, 0.66, 0.36), 0.36)
	_transom_mat.set_meta(&"glossy_category", "glass")
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, -0.85), -PI * 0.5, ageable_materials)
	# Porta aperta sul muro Ovest-Nord per il ritorno reale verso Stanza 3 (La Cucina)
	_setup_return_door(Vector3(-hw + 0.08, 0.0, -3.20), PI * 0.5, Vector3(-5.55, 0.0, -3.20))

	# 3. Grande finestra incassata Ovest con davanzale, fascio volumetrico, pulviscolo e tende drappeggiate scultoree
	var west_win_rig := _add_window(Vector3(-hw + 0.02, 2.48, -0.65), PI * 0.5, 2.28, 2.60, {
		"curtains": false,
		"shaft_yaw_y": 0.12,
		"pool_dist": 3.65,
		"dust_amount": 42,
		"shaft_strength": 0.84,
		"show_moon": true,
	})
	_window_glass_mat = west_win_rig["glass_mat"]

	# Bastone tornito in noce e ottone con mensole a muro e anelli reali
	MeshKit.cyl(self, 0.028, 0.028, 3.16, Vector3(-5.90, 3.86, -0.65), walnut, Vector3(PI * 0.5, 0.0, 0.0), 12)
	MeshKit.sphere(self, 0.055, Vector3(-5.90, 3.86, -2.23), brass)
	MeshKit.sphere(self, 0.055, Vector3(-5.90, 3.86, 0.93), brass)
	for rbz in [-2.00, 0.70]:
		MeshKit.box(self, Vector3(0.36, 0.055, 0.055), Vector3(-6.08, 3.86, rbz), brass, Vector3.ZERO, false)
		MeshKit.box(self, Vector3(0.04, 0.16, 0.10), Vector3(-6.22, 3.86, rbz), brass, Vector3.ZERO, false)

	_curtain_hanging = Node3D.new()
	_curtain_hanging.position = Vector3(0.0, 3.86, 0.0)
	add_child(_curtain_hanging)
	var west_curt_local := Node3D.new()
	west_curt_local.position = Vector3(-5.90, -0.03, -0.65)
	west_curt_local.rotation.y = PI * 0.5
	_curtain_hanging.add_child(west_curt_local)
	var w_curt_sh := load("res://shaders/curtain_sway.gdshader") as Shader
	var w_linen_tex: Texture2D = ProcTextures.linen_albedo()
	var w_linen_nor: Texture2D = ProcTextures.linen_normal()
	var w_linen_rgh: Texture2D = ProcTextures.linen_roughness()
	var w_drape_w: float = 0.88
	var w_drape_h: float = 3.64
	var w_tint_past := Color(0.46, 0.21, 0.27, 1.0)
	var w_tint_fut := Color(0.15, 0.14, 0.22, 1.0)
	for side_i in range(2):
		var side_f: float = -1.0 if side_i == 0 else 1.0
		var px: float = side_f * 1.16
		var panel_piv := Node3D.new()
		panel_piv.position = Vector3(px, 0.0, 0.0)
		west_curt_local.add_child(panel_piv)
		for ri in range(6):
			var rt: float = float(ri) / 5.0
			var rx: float = px + lerpf(-w_drape_w * 0.44, w_drape_w * 0.44, rt)
			MeshKit.cyl(west_curt_local, 0.042, 0.042, 0.020, Vector3(rx, 0.03, 0.0), brass, Vector3(0.0, 0.0, PI * 0.5), 12, false)
		var cm := ShaderMaterial.new()
		if w_curt_sh != null:
			cm.shader = w_curt_sh
			cm.set_shader_parameter("albedo_texture", w_linen_tex)
			cm.set_shader_parameter("normal_texture", w_linen_nor)
			cm.set_shader_parameter("roughness_texture", w_linen_rgh)
			cm.set_shader_parameter("has_normal_tex", 1.0)
			cm.set_shader_parameter("has_roughness_tex", 1.0)
			cm.set_shader_parameter("tint_past", w_tint_past)
			cm.set_shader_parameter("tint_future", w_tint_fut)
			cm.set_shader_parameter("timeline", 0.0)
			cm.set_shader_parameter("wind_strength", 0.0)
			cm.set_shader_parameter("phase_offset", float(side_i) * 2.1 + 0.6)
			cm.set_shader_parameter("side_sign", side_f)
		_west_curtain_mats.append(cm)
		var cmi := MeshInstance3D.new()
		cmi.mesh = SceneryKit.build_draped_curtain_mesh(w_drape_w, w_drape_h, side_f, 18, 24)
		cmi.material_override = cm
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel_piv.add_child(cmi)
		# Embrasse in tessuto bordeaux e gancio d'ottone
		var tie_y: float = -w_drape_h * 0.62
		var tie_x: float = side_f * (w_drape_w * 0.24)
		MeshKit.box(panel_piv, Vector3(w_drape_w * 0.44, 0.056, 0.16), Vector3(tie_x, tie_y, 0.015), velvet_deep, Vector3(0.0, 0.0, -side_f * 0.18), false)
		MeshKit.cyl(panel_piv, 0.020, 0.024, 0.09, Vector3(tie_x + side_f * (w_drape_w * 0.22), tie_y - 0.02, -0.04), brass, Vector3(PI * 0.5, 0.0, 0.0), 10, false)
		MeshKit.sphere(panel_piv, 0.030, Vector3(tie_x + side_f * (w_drape_w * 0.23), tie_y - 0.02, 0.01), brass, Vector3.ONE, false)

	# (Tende drappeggiate scultoree che ondeggiano morbidamente nella brezza notturna del 2056)

	# 4. Pianoforte a coda lucido al centro-sinistra (-3.15, 0, -1.25)
	# Ombre di contatto sopra il tappeto (y = 0.021..0.023 > 0.018) + gambe in ebano satinato leggibile anche nel 2056
	var piano_root := Node3D.new()
	piano_root.position = Vector3(PIANO_X, 0.0, PIANO_Z)
	add_child(piano_root)
	_add_contact_shadow(Vector2(2.85, 3.35), Vector3(PIANO_X - 0.05, 0.021, PIANO_Z - 0.15), 0.54)
	_piano_leg_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.085, 0.080, 0.092), 0.54, 0.08), Color(0.56, 0.65, 0.78), 0.16, Color(0.071, 0.090, 0.125))
	MeshKit.box(piano_root, Vector3(2.38, 0.36, 1.68), Vector3(0.0, 0.86, 0.36), ebony)
	MeshKit.cyl(piano_root, 1.08, 1.08, 0.36, Vector3(-0.14, 0.86, -0.82), ebony, Vector3.ZERO, 24)
	_piano_soundboard_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.54, 0.24), 0.34, 0.55), Color(0.56, 0.65, 0.78), 0.54, Color(0.15, 0.17, 0.22))
	MeshKit.box(piano_root, Vector3(2.10, 0.04, 1.48), Vector3(0.0, 1.03, 0.28), _piano_soundboard_mat)
	MeshKit.cyl(piano_root, 0.92, 0.92, 0.04, Vector3(-0.14, 1.03, -0.76), _piano_soundboard_mat, Vector3.ZERO, 18)
	for lp in [Vector3(-1.02, 0.34, 1.02), Vector3(1.02, 0.34, 1.02), Vector3(-0.14, 0.34, -1.56)]:
		MeshKit.cyl(piano_root, 0.088, 0.062, 0.68, lp, _piano_leg_mat)
		MeshKit.cyl(piano_root, 0.050, 0.050, 0.055, Vector3(lp.x, 0.028, lp.z), brass)
		_add_contact_shadow(Vector2(0.46, 0.46), Vector3(PIANO_X + lp.x, 0.023, PIANO_Z + lp.z), 0.64)
	MeshKit.box(piano_root, Vector3(0.46, 0.10, 0.14), Vector3(0.0, 0.14, 0.68), _piano_leg_mat)
	MeshKit.cyl(piano_root, 0.034, 0.034, 0.58, Vector3(-0.12, 0.42, 0.68), _piano_leg_mat)
	MeshKit.cyl(piano_root, 0.034, 0.034, 0.58, Vector3(0.12, 0.42, 0.68), _piano_leg_mat)
	_add_contact_shadow(Vector2(0.68, 0.44), Vector3(PIANO_X, 0.023, PIANO_Z + 0.72), 0.56)
	for px in [-0.11, 0.0, 0.11]:
		MeshKit.box(piano_root, Vector3(0.05, 0.03, 0.18), Vector3(px, 0.08, 0.78), brass)

	# Tastiera suonabile (18 tasti bianchi + 13 tasti neri; i 4 tasti del motivo hanno materiale emissivo dedicato)
	MeshKit.box(piano_root, Vector3(2.38, 0.16, 0.62), Vector3(0.0, 0.86, 1.36), ebony)
	var key_span := 2.12
	var kw := key_span / float(NUM_WHITE_KEYS)
	for ki in range(NUM_WHITE_KEYS):
		var kx := -key_span * 0.5 + (float(ki) + 0.5) * kw
		var kmat: Material = ivory
		if MOTIF_KEY_INDICES.has(ki):
			var mkm := MeshKit.mat(Color(0.847, 0.820, 0.761), 0.42, 0.0, null, Color(0.96, 0.78, 0.36), 0.0)
			_motif_key_mats.append(mkm)
			kmat = mkm
		var kmesh := MeshKit.box(piano_root, Vector3(kw - 0.012, 0.055, 0.44), Vector3(kx, _piano_key_base_y, 1.38), kmat)
		_piano_key_meshes.append(kmesh)
		_piano_key_press.append(0.0)
		var mod7 := ki % 7
		if mod7 != 2 and mod7 != 6 and ki < NUM_WHITE_KEYS - 1:
			MeshKit.box(piano_root, Vector3(kw * 0.62, 0.055, 0.27), Vector3(kx + kw * 0.5, _piano_key_base_y + 0.025, 1.29), ebony)

	_piano_keys_anchor = Node3D.new()
	_piano_keys_anchor.position = Vector3(PIANO_X, 1.06, 0.10)
	add_child(_piano_keys_anchor)

	_piano_sheet_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.74, 0.64), 0.90, 0.0, ProcTextures.sheet_music(false)), Color(0.56, 0.65, 0.78), 0.06, Color(0.17, 0.19, 0.24))
	_piano_stand_bar_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.78, 0.62, 0.28), 0.28, 0.78), Color(0.56, 0.65, 0.78), 0.58, Color(0.16, 0.17, 0.21))
	MeshKit.box(piano_root, Vector3(0.84, 0.42, 0.03), Vector3(0.0, 1.24, 0.98), ebony, Vector3(-0.24, 0.0, 0.0))
	MeshKit.box(piano_root, Vector3(0.88, 0.032, 0.055), Vector3(0.0, 1.05, 1.04), _piano_stand_bar_mat, Vector3.ZERO, false)
	MeshKit.plane(piano_root, Vector2(0.72, 0.34), Vector3(0.0, 1.25, 1.00), _piano_sheet_mat, Vector3(PI * 0.5 - 0.24, 0.0, 0.0))

	_piano_lid_pivot = Node3D.new()
	_piano_lid_pivot.position = Vector3(-1.16, 1.05, 0.0)
	piano_root.add_child(_piano_lid_pivot)
	MeshKit.box(_piano_lid_pivot, Vector3(2.38, 0.05, 1.68), Vector3(1.16, 0.025, 0.36), ebony)
	MeshKit.cyl(_piano_lid_pivot, 1.08, 1.08, 0.05, Vector3(1.02, 0.025, -0.82), ebony, Vector3.ZERO, 24)
	for hz in [-0.36, 0.62]:
		MeshKit.cyl(piano_root, 0.018, 0.018, 0.14, Vector3(-1.17, 1.05, hz), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	_piano_prop_rod = MeshKit.cyl(piano_root, 0.02, 0.02, 1.15, Vector3(0.95, 1.56, 0.16), brass, Vector3(0.0, 0.0, 0.24))

	# Spartiti sparsi piatti a terra (raffreddati nel 2056) e custodia violino
	_score_mat = MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.62, 0.56, 0.45), 0.94), Color(0.56, 0.65, 0.78), 0.02, Color(0.14, 0.16, 0.21))
	for si in range(6):
		var sx := -2.20 + fmod(float(si) * 0.43, 1.55)
		var sz := 0.34 + fmod(float(si) * 0.29, 0.78)
		MeshKit.box(self, Vector3(0.36, 0.010, 0.25), Vector3(sx, 0.017, sz), _score_mat, Vector3(0.0, float(si) * 0.43 - 0.30, 0.0), false)
	_add_contact_shadow(Vector2(0.86, 0.40), Vector3(3.92, 0.006, -2.18), 0.36)
	var vcase := CraftedMeshes.build_asset("violin_case_closed", ageable_materials)
	vcase.position = Vector3(3.92, 0.0, -2.18)
	vcase.rotation.y = -0.38
	add_child(vcase)

	_metronome_node = Node3D.new()
	_metronome_node.position = Vector3(-2.62, 1.04, -0.36)
	add_child(_metronome_node)
	MeshKit.cyl(_metronome_node, 0.07, 0.15, 0.36, Vector3(0.0, 0.18, 0.0), walnut, Vector3.ZERO, 4)
	MeshKit.box(_metronome_node, Vector3(0.11, 0.28, 0.02), Vector3(0.0, 0.17, 0.10), brass)
	var metro_piv := Node3D.new()
	metro_piv.position = Vector3(0.0, 0.05, 0.125)
	_metronome_node.add_child(metro_piv)
	MeshKit.cyl(metro_piv, 0.008, 0.008, 0.27, Vector3(0.0, 0.135, 0.0), brass)
	MeshKit.box(metro_piv, Vector3(0.032, 0.032, 0.018), Vector3(0.0, 0.19, 0.005), ebony, Vector3.ZERO, false)
	_metronome_pendulum = metro_piv

	# Panca del pianoforte (solida e salibile in entrambe le epoche: invecchia nel 2056 ma resta accessibile!)
	add_contact_shadow(self, Vector2(1.40, 0.82), 0.42, Vector3(PIANO_X, 0.021, 1.08))
	_bench_intact = Node3D.new()
	_bench_intact.position = Vector3(PIANO_X, 0.0, 1.08)
	_bench_intact.rotation.y = deg_to_rad(4.5)
	add_child(_bench_intact)
	for blx in [-0.36, 0.36]:
		for blz in [-0.14, 0.14]:
			MeshKit.cyl(_bench_intact, 0.026, 0.018, 0.40, Vector3(blx, 0.20, blz), ebony, Vector3.ZERO, 10)
			MeshKit.cyl(_bench_intact, 0.019, 0.019, 0.03, Vector3(blx, 0.015, blz), brass, Vector3.ZERO, 10)
	MeshKit.box(_bench_intact, Vector3(0.84, 0.06, 0.38), Vector3(0.0, 0.40, 0.0), ebony)
	MeshKit.box(_bench_intact, Vector3(0.80, 0.055, 0.34), Vector3(0.0, 0.455, 0.0), velvet)
	for btx in [-0.24, 0.0, 0.24]:
		MeshKit.sphere(_bench_intact, 0.014, Vector3(btx, 0.484, 0.0), brass, Vector3(1.0, 0.45, 1.0), false)

	# 5. Credenza giradischi in noce scuro GothicCommode_01 a sinistra + poggiapiedi proporzionato
	_add_contact_shadow(Vector2(1.24, 1.62), Vector3(-5.50, 0.006, 2.55), 0.44)
	ModelKit.place_polyhaven(self, "GothicCommode_01", Vector3(1.44, 0.78, 0.80), Vector3(-5.50, 0.0, 2.55), PI * 0.5, ageable_materials)
	MeshKit.box(self, Vector3(0.54, 0.09, 0.54), Vector3(-5.48, 0.825, 2.52), ebony)
	# Piatto strobo d'ottone + cerniere posteriori del giradischi + manopola velocità
	MeshKit.cyl(self, 0.222, 0.226, 0.012, Vector3(-5.48, 0.870, 2.52), brass, Vector3.ZERO, 20, false)
	MeshKit.cyl(self, 0.022, 0.022, 0.024, Vector3(-5.26, 0.880, 2.72), brass, Vector3.ZERO, 10, false)
	for thz in [2.34, 2.70]:
		MeshKit.box(self, Vector3(0.032, 0.032, 0.048), Vector3(-5.74, 0.875, thz), brass, Vector3.ZERO, false)
	_vinyl_disc = MeshKit.cyl(self, 0.21, 0.21, 0.015, Vector3(-5.48, 0.878, 2.52), MeshKit.mat(Color(0.05, 0.05, 0.06), 0.24, 0.1), Vector3.ZERO, 20)
	_vinyl_disc.visible = false
	_vinyl_label_disc = MeshKit.cyl(self, 0.06, 0.06, 0.018, Vector3(-5.48, 0.880, 2.52), MeshKit.mat(Color(0.56, 0.18, 0.14), 0.66))
	_vinyl_label_disc.visible = false
	_turntable_tonearm = Node3D.new()
	_turntable_tonearm.position = Vector3(-5.26, 0.89, 2.30)
	add_child(_turntable_tonearm)
	MeshKit.cyl(_turntable_tonearm, 0.010, 0.010, 0.28, Vector3(-0.08, 0.01, 0.10), brass, Vector3(PI * 0.5, -0.62, 0.0))
	_turntable_anchor = Node3D.new()
	_turntable_anchor.position = Vector3(-5.48, 0.90, 2.52)
	add_child(_turntable_anchor)
	_turntable_need_glint = _attach_diegetic_glint(_turntable_anchor, Vector3(0.0, 0.08, 0.0), Color(0.98, 0.80, 0.42), 5, 0.22, 0.052)
	# Cavo intrecciato del giradischi verso la presa a parete Ovest
	PostApocKit.add_wall_outlet(self, Vector3(-hw + 0.05, 0.24, 2.86), PI * 0.5, ageable_materials)
	PostApocKit.build_catenary_cable(self, Vector3(-5.68, 0.88, 2.66), Vector3(-hw + 0.07, 0.24, 2.86), 0.14, 0.0080, ageable_materials, false)

	# Cassetta vinili dogata in legno accanto al giradischi (-4.68, 0.0, 1.76) + 2 dischi/copertine spingibili sul pavimento
	_add_contact_shadow(Vector2(0.56, 0.48), Vector3(-4.68, 0.006, 1.76), 0.36)
	var crate_ip := _create_prop(self, Vector3(-4.68, 0.0, 1.76), InteractiveProp.Behavior.SOFT_CAT, "both")
	crate_ip.sound_kind = "wood"
	crate_ip.shard_color = Color(0.38, 0.26, 0.18)
	crate_ip.bump_radius = 0.26
	var crate_vis := CraftedMeshes.build_asset("wood_crate_slats", ageable_materials)
	crate_vis.scale = Vector3(0.60, 0.80, 0.66)
	crate_vis.rotation.y = 0.18
	crate_ip.visual_root.add_child(crate_vis)
	for vi in range(4):
		var sl_col: Color = [Color(0.48, 0.20, 0.18), Color(0.20, 0.30, 0.38), Color(0.56, 0.44, 0.22), Color(0.26, 0.34, 0.24)][vi]
		MeshKit.box(crate_ip.visual_root, Vector3(0.34, 0.34, 0.018), Vector3(0.0, 0.22, -0.10 + float(vi) * 0.065), MeshKit.register_ageable(ageable_materials, MeshKit.mat(sl_col, 0.86)), Vector3(0.08, 0.18, 0.0), false)
	for vd_i in range(2):
		var vd_ip := _create_prop(self, Vector3(-4.16 + float(vd_i) * 0.24, 0.016, 1.66 + float(vd_i) * 0.28), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		vd_ip.prop_link_id = "r4_vinyl_%d" % vd_i
		vd_ip.sound_kind = "paper"
		vd_ip.bump_radius = 0.16
		MeshKit.cyl(vd_ip.visual_root, 0.155, 0.155, 0.012, Vector3.ZERO, MeshKit.mat(Color(0.06, 0.06, 0.07), 0.28, 0.10), Vector3.ZERO, 16, false)
		MeshKit.cyl(vd_ip.visual_root, 0.048, 0.048, 0.014, Vector3.ZERO, MeshKit.mat(Color(0.58, 0.22, 0.16), 0.72), Vector3.ZERO, 12, false)

	# Tavolino basso anni '50 in noce scuro con 4 gambe affusolate (sostituisce il vecchio cubo grigio in primo piano, top_y = 0.42 esatto!)
	_add_contact_shadow(Vector2(0.88, 0.74), Vector3(-4.50, 0.006, 2.96), 0.44)
	var low_tbl := CraftedMeshes.build_asset("side_table_vintage", ageable_materials)
	low_tbl.position = Vector3(-4.50, 0.0, 2.96)
	low_tbl.rotation.y = 0.35
	low_tbl.scale = Vector3(1.12, 0.778, 1.00)
	add_child(low_tbl)

	# 6. Poltrona bordeaux armonizzata (0.92 m) + tavolino tè anni '50 in noce scuro (top_y = 0.50 esatto!) con oggetti fragili/spingibili
	_add_contact_shadow(Vector2(1.20, 1.16), Vector3(-4.92, 0.006, 4.30), 0.44)
	ModelKit.place_polyhaven(self, "ArmChair_01", Vector3(0.92, 0.92, 0.86), Vector3(-4.92, 0.0, 4.30), 0.62, ageable_materials)

	_add_contact_shadow(Vector2(0.92, 0.88), Vector3(-3.55, 0.006, 4.35), 0.48)
	var tea_tbl := CraftedMeshes.build_asset("side_table_vintage", ageable_materials)
	tea_tbl.position = Vector3(-3.55, 0.0, 4.35)
	tea_tbl.scale = Vector3(1.08, 0.926, 1.12)
	add_child(tea_tbl)
	var m_porc := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.64, 0.59, 0.53), 0.50), Color(0.56, 0.65, 0.78), 0.34, Color(0.21, 0.24, 0.29))
	var tea4_ip := _create_prop(self, Vector3(-3.42, 0.50, 4.38), InteractiveProp.Behavior.FRAGILE, "past")
	tea4_ip.prop_link_id = "r4_teacup"
	tea4_ip.fragile_kind = "ceramic"
	tea4_ip.shard_color = Color(0.64, 0.59, 0.53)
	tea4_ip.stain_color = Color(0.24, 0.14, 0.08, 0.60)
	tea4_ip.set_surface_rect(-3.55, 4.35, 0.36, 0.31, 0.50)
	tea4_ip.bump_radius = 0.12
	MeshKit.cyl(tea4_ip.visual_root, 0.075, 0.055, 0.014, Vector3(0.0, 0.007, 0.0), m_porc, Vector3.ZERO, 12, false)
	MeshKit.cyl(tea4_ip.visual_root, 0.046, 0.036, 0.058, Vector3(0.0, 0.040, 0.0), m_porc, Vector3.ZERO, 12, false)

	var tin4_ip := _create_prop(self, Vector3(-3.68, 0.50, 4.24), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	tin4_ip.prop_link_id = "r4_tin"
	tin4_ip.sound_kind = "tin"
	tin4_ip.set_surface_rect(-3.55, 4.35, 0.36, 0.31, 0.50)
	MeshKit.cyl(tin4_ip.visual_root, 0.078, 0.078, 0.076, Vector3(0.0, 0.038, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.52, 0.24, 0.20), 0.42, 0.48)), Vector3.ZERO, 14, false)
	MeshKit.cyl(tin4_ip.visual_root, 0.081, 0.081, 0.018, Vector3(0.0, 0.078, 0.0), brass, Vector3.ZERO, 14, false)

	var jar4_ip := _create_prop(self, Vector3(-3.62, 0.50, 4.52), InteractiveProp.Behavior.FRAGILE, "both")
	jar4_ip.prop_link_id = "r4_jar"
	jar4_ip.fragile_kind = "glass"
	jar4_ip.shard_color = Color(0.70, 0.64, 0.54)
	jar4_ip.set_surface_rect(-3.55, 4.35, 0.36, 0.31, 0.50)
	MeshKit.cyl(jar4_ip.visual_root, 0.042, 0.042, 0.095, Vector3(0.0, 0.048, 0.0), MeshKit.mat(Color(0.76, 0.68, 0.56), 0.34), Vector3.ZERO, 12, false)

	var steam_m := StandardMaterial3D.new()
	steam_m.albedo_color = Color(0.90, 0.86, 0.82, 0.18)
	steam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ti in range(3):
		_tea_steam_nodes.append(MeshKit.sphere(self, 0.036, Vector3(-3.41, 0.66 + float(ti) * 0.16, 4.39), steam_m))

	# 7. Due finestre incassate Nord con davanzali, tende morbide e fasci volumetrici morbidi
	for wx in [-2.85, 2.25]:
		_add_window(Vector3(wx, 2.68, -hd + 0.02), 0.0, 1.78, 2.18, {
			"curtains": true,
			"curtain_color": Color(0.36, 0.13, 0.16),
			"shaft_yaw_y": 0.14,
			"pool_dist": 3.15,
			"dust_amount": 32,
			"shaft_strength": 0.85,
			"cast_shadow": false,
			"show_moon": wx > 0.0,
		})
	_add_plaster_patch(Vector3(-0.35, 3.85, -hd + 0.03), 0.0, Vector2(1.05, 0.86))
	_add_plaster_patch(Vector3(4.55, 3.65, -hd + 0.03), 0.0, Vector2(1.00, 0.85))
	_add_painting(Vector3(hw - 0.03, 2.58, 1.85), -PI * 0.5, Vector2(0.84, 0.66), 0, -0.15)
	_add_painting(Vector3(hw - 0.07, 2.35, -2.55), -PI * 0.5, Vector2(0.92, 0.72), 3, 0.14)

	# Credenza/console classica importante tra le due finestre (2.16w x 0.94h x 0.56d) con libri spingibili, metronomo ticchettante e lampada cliccabile
	_add_contact_shadow(Vector2(2.45, 0.84), Vector3(-0.30, 0.006, -4.80), 0.44)
	ModelKit.place_polyhaven(self, "ClassicConsole_01", Vector3(2.16, 0.94, 0.56), Vector3(-0.30, 0.0, -4.80), 0.0, ageable_materials)
	for bbx in [-1.02, -0.56]:
		var cb_ip := _create_prop(self, Vector3(bbx, 0.94, -4.78), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		cb_ip.sound_kind = "book"
		cb_ip.set_surface_rect(-0.30, -4.80, 1.04, 0.28, 0.94)
		cb_ip.paw_radius = 1.35
		ModelKit.place(cb_ip.visual_root, "books", Vector3(0.26, 0.20, 0.22), Vector3.ZERO, 0.0, ageable_materials, {}, true)

	# Metronomo da tavolo secondario cliccabile sulla console (avvia/ferma ticchettio, distinto dall'enigma sul piano!)
	var metro2_ip := _create_prop(self, Vector3(-0.08, 0.94, -4.74), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	metro2_ip.toggle_kind = "metronome"
	metro2_ip.paw_radius = 1.35
	metro2_ip.allow_bump = false
	MeshKit.cyl(metro2_ip.visual_root, 0.045, 0.095, 0.24, Vector3(0.0, 0.12, 0.0), walnut, Vector3.ZERO, 4, false)
	var m2_pend := Node3D.new()
	m2_pend.position = Vector3(0.0, 0.06, 0.065)
	metro2_ip.visual_root.add_child(m2_pend)
	metro2_ip.toggle_node = m2_pend
	MeshKit.cyl(m2_pend, 0.008, 0.008, 0.18, Vector3(0.0, 0.09, 0.0), brass, Vector3.ZERO, 6, false)
	MeshKit.box(m2_pend, Vector3(0.032, 0.024, 0.018), Vector3(0.0, 0.14, 0.0), brass, Vector3.ZERO, false)

	var shade_mat := MeshKit.mat(Color(0.92, 0.78, 0.56), 1.0, 0.0, ProcTextures.fabric_linen(Color(0.96, 0.92, 0.84)), Color(0.84, 0.58, 0.26), 0.68)
	shade_mat.normal_enabled = true
	shade_mat.normal_texture = ProcTextures.linen_normal()
	shade_mat.normal_scale = 0.26
	shade_mat.roughness = 1.0
	shade_mat.roughness_texture = ProcTextures.linen_roughness()
	shade_mat.backlight_enabled = true
	shade_mat.backlight = Color(0.96, 0.72, 0.34)
	_lamp_shade_mat = MeshKit.register_ageable(ageable_materials, shade_mat)
	var console_lamp_ip := _create_prop(self, Vector3(0.46, 0.94, -4.78), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	console_lamp_ip.toggle_kind = "lamp"
	console_lamp_ip.paw_radius = 1.35
	console_lamp_ip.allow_bump = false
	ModelKit.place_polyhaven(console_lamp_ip.visual_root, "vintage_oil_lamp", Vector3(0.24, 0.42, 0.24), Vector3.ZERO, 0.0, ageable_materials, true)

	_portrait_frame = Node3D.new()
	_portrait_frame.position = Vector3(-0.30, 2.52, -5.04)
	add_child(_portrait_frame)
	MeshKit.cyl(_portrait_frame, 0.42, 0.42, 0.05, Vector3.ZERO, brass, Vector3(PI * 0.5, 0.0, 0.0), 20)
	var port_std := MeshKit.mat(Color(0.94, 0.91, 0.86), 0.88, 0.0, ProcTextures.painting_tex(3, false))
	port_std.set_meta(&"textured_wall_2056", true)
	_portrait_mat = MeshKit.register_ageable(ageable_materials, port_std, Color(0.56, 0.65, 0.78), 0.08, Color(0.24, 0.27, 0.33))
	MeshKit.cyl(_portrait_frame, 0.35, 0.35, 0.06, Vector3(0, 0, 0.01), _portrait_mat, Vector3(PI * 0.5, 0.0, 0.0), 20)
	var port_ip := InteractiveProp.new()
	port_ip.prop_link_id = "r4_portrait"
	port_ip.position = _portrait_frame.position
	port_ip.behavior = InteractiveProp.Behavior.SWAY_TILT
	port_ip.sway_is_painting = true
	port_ip.toggle_node = _portrait_frame
	port_ip.paw_radius = 1.55
	port_ip.height_tolerance = 2.55
	port_ip.allow_bump = false
	add_child(port_ip)
	_register_interactive_prop(port_ip)

	_poster_frame = Node3D.new()
	_poster_frame.position = Vector3(4.32, 2.38, -5.04)
	add_child(_poster_frame)
	MeshKit.box(_poster_frame, Vector3(0.82, 1.08, 0.04), Vector3.ZERO, trim_mat, Vector3.ZERO, false)
	MeshKit.plane(_poster_frame, Vector2(0.70, 0.94), Vector3(0, 0, 0.03), _piano_sheet_mat, Vector3(PI * 0.5, 0.0, 0.0))
	var post_ip := InteractiveProp.new()
	post_ip.prop_link_id = "r4_poster"
	post_ip.position = _poster_frame.position
	post_ip.behavior = InteractiveProp.Behavior.SWAY_TILT
	post_ip.sway_is_painting = true
	post_ip.toggle_node = _poster_frame
	post_ip.paw_radius = 1.55
	post_ip.height_tolerance = 2.55
	post_ip.allow_bump = false
	add_child(post_ip)
	_register_interactive_prop(post_ip)

	# 8. Violoncello + Violino pizzicabile su supporto + leggio con spartiti plananti + ficus + piantana + appendiabiti
	_add_contact_shadow(Vector2(0.84, 0.84), Vector3(3.65, 0.008, -3.55), 0.54)
	_build_stylized_cello(Vector3(3.65, 0.0, -3.55), -0.58, ebony, brass, walnut)
	var cello_ip := _create_prop(self, Vector3(3.65, 0.65, -3.55), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	cello_ip.toggle_kind = "violin"
	cello_ip.string_instrument = "cello"
	cello_ip.paw_radius = 1.35
	cello_ip.allow_bump = false

	# Violino classico su supporto (2.05, 0.0, -3.65): Zampa pizzica vere note armoniche (G3/D4/A4/E5)!
	_add_contact_shadow(Vector2(0.54, 0.54), Vector3(2.05, 0.008, -3.65), 0.50)
	var violin_ip := _create_prop(self, Vector3(2.05, 0.0, -3.65), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	violin_ip.toggle_kind = "violin"
	violin_ip.paw_radius = 1.35
	violin_ip.bump_radius = 0.22
	var v_wood := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.22, 0.15), 0.42))
	MeshKit.box(violin_ip.visual_root, Vector3(0.28, 0.036, 0.28), Vector3(0.0, 0.018, 0.0), _piano_leg_mat, Vector3.ZERO, false)
	MeshKit.cyl(violin_ip.visual_root, 0.016, 0.018, 0.82, Vector3(0.0, 0.41, -0.045), _piano_leg_mat, Vector3.ZERO, 8, false)
	# Braccetti di appoggio che collegano l'asta alla cassa e al manico del violino (zero effetto sospeso)
	MeshKit.box(violin_ip.visual_root, Vector3(0.14, 0.022, 0.08), Vector3(0.0, 0.40, -0.008), brass, Vector3.ZERO, false)
	MeshKit.box(violin_ip.visual_root, Vector3(0.06, 0.022, 0.08), Vector3(0.0, 0.80, -0.008), brass, Vector3.ZERO, false)
	MeshKit.cyl(violin_ip.visual_root, 0.11, 0.11, 0.05, Vector3(0.0, 0.52, 0.02), v_wood, Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.cyl(violin_ip.visual_root, 0.088, 0.088, 0.05, Vector3(0.0, 0.70, 0.02), v_wood, Vector3(PI * 0.5, 0.0, 0.0), 14, false)
	MeshKit.box(violin_ip.visual_root, Vector3(0.034, 0.32, 0.026), Vector3(0.0, 0.90, 0.02), ebony, Vector3.ZERO, false)

	_stand_1956 = Node3D.new()
	_stand_1956.position = Vector3(2.75, 0.0, -2.55)
	add_child(_stand_1956)
	MeshKit.contact_shadow(_stand_1956, Vector2(0.58, 0.58), Vector3(0.0, 0.008, 0.0), 0.50)
	MeshKit.cyl(_stand_1956, 0.16, 0.19, 0.034, Vector3(0.0, 0.017, 0.0), _piano_leg_mat, Vector3.ZERO, 14)
	for ft_i in range(3):
		var fa := float(ft_i) * (TAU / 3.0) + 0.35
		MeshKit.box(_stand_1956, Vector3(0.036, 0.026, 0.22), Vector3(sin(fa) * 0.14, 0.013, cos(fa) * 0.14), _piano_leg_mat, Vector3(0.0, fa, 0.0), false)
	MeshKit.cyl(_stand_1956, 0.022, 0.03, 1.12, Vector3(0.0, 0.58, 0.0), _piano_leg_mat)
	MeshKit.box(_stand_1956, Vector3(0.54, 0.36, 0.03), Vector3(0.0, 1.16, 0.0), walnut, Vector3(-0.35, 0.0, 0.0))

	# Spartiti musicali sciolti che planano giu' dal leggio e sul pavimento (esplodono in 4-6 fogli svolazzanti!)
	var sheet_stand_ip := _create_prop(self, Vector3(2.75, 1.18, -2.48), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	sheet_stand_ip.prop_link_id = "r4_sheet_stand"
	sheet_stand_ip.is_paper = true
	sheet_stand_ip.is_paper_pile = true
	sheet_stand_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	sheet_stand_ip.collision_radius = 0.22
	sheet_stand_ip.sound_kind = "paper"
	sheet_stand_ip.set_surface_rect(2.75, -2.55, 0.24, 0.14, 1.18)
	sheet_stand_ip.paw_radius = 1.35
	sheet_stand_ip.height_tolerance = 1.45
	MeshKit.box(sheet_stand_ip.visual_root, Vector3(0.42, 0.012, 0.30), Vector3.ZERO, _piano_sheet_mat, Vector3(-0.32, 0.06, 0.0), false)

	for fl_s in range(2):
		var fl_sheet_ip := _create_prop(self, Vector3(-1.55 + float(fl_s) * 0.42, 0.012, 1.55 - float(fl_s) * 0.22), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
		fl_sheet_ip.prop_link_id = "r4_floor_sheet_%d" % fl_s
		fl_sheet_ip.is_paper = true
		fl_sheet_ip.is_paper_pile = (fl_s == 0)
		fl_sheet_ip.mass_tier = InteractiveProp.MassTier.LIGHT
		fl_sheet_ip.collision_radius = 0.20 if fl_s == 0 else 0.15
		fl_sheet_ip.sound_kind = "paper"
		fl_sheet_ip.bump_radius = 0.16
		MeshKit.box(fl_sheet_ip.visual_root, Vector3(0.32, 0.014 if fl_s == 0 else 0.006, 0.24), Vector3.ZERO, _piano_sheet_mat, Vector3(0.0, 0.35 - float(fl_s) * 0.62, 0.0), false)

	_stand_2056 = Node3D.new()
	_stand_2056.position = Vector3(2.85, 0.0, -2.42)
	add_child(_stand_2056)
	var stand_sh := MeshKit.contact_shadow(_stand_2056, Vector2(0.44, 1.02), Vector3(0.20, 0.008, 0.44), 0.15)
	stand_sh.rotation.y = 0.52
	var stand_fallen := Node3D.new()
	stand_fallen.position = Vector3(0.0, 0.032, 0.0)
	stand_fallen.rotation = Vector3(1.52, 0.52, 0.08)
	_stand_2056.add_child(stand_fallen)
	for ft_f in range(3):
		var faf := float(ft_f) * (TAU / 3.0) + 0.35
		MeshKit.box(stand_fallen, Vector3(0.034, 0.024, 0.20), Vector3(sin(faf) * 0.12, 0.012, cos(faf) * 0.12), _piano_leg_mat, Vector3(0.0, faf, 0.0), false)
	MeshKit.cyl(stand_fallen, 0.022, 0.03, 1.12, Vector3(0.0, 0.58, 0.0), _piano_leg_mat)
	MeshKit.box(stand_fallen, Vector3(0.54, 0.36, 0.03), Vector3(0.0, 1.16, 0.0), walnut, Vector3(-0.35, 0.0, 0.0))
	_stand_2056.visible = false

	# Pianta in vaso di terracotta organica (SWAY_TILT)
	_add_contact_shadow(Vector2(0.84, 0.84), Vector3(4.62, 0.006, -4.42), 0.42)
	_ficus_1956 = Node3D.new()
	_ficus_1956.position = Vector3(4.62, 0.0, -4.42)
	add_child(_ficus_1956)
	BotanyKit.create_potted_plant(_ficus_1956, Vector3.ZERO, 1.18, false, ageable_materials, 41)
	var ficus_ip1 := InteractiveProp.new()
	ficus_ip1.position = _ficus_1956.position
	ficus_ip1.behavior = InteractiveProp.Behavior.SWAY_TILT
	ficus_ip1.era_mode = "past"
	ficus_ip1.sound_kind = "foliage"
	ficus_ip1.toggle_node = _ficus_1956
	ficus_ip1.bump_radius = 0.38
	add_child(ficus_ip1)
	_register_interactive_prop(ficus_ip1)

	_ficus_2056 = Node3D.new()
	_ficus_2056.position = Vector3(4.62, 0.0, -4.42)
	add_child(_ficus_2056)
	BotanyKit.create_potted_plant(_ficus_2056, Vector3.ZERO, 1.16, true, [], 41)
	_ficus_2056.visible = false
	var ficus_ip2 := InteractiveProp.new()
	ficus_ip2.position = _ficus_2056.position
	ficus_ip2.behavior = InteractiveProp.Behavior.SWAY_TILT
	ficus_ip2.era_mode = "future"
	ficus_ip2.sound_kind = "foliage"
	ficus_ip2.toggle_node = _ficus_2056
	ficus_ip2.bump_radius = 0.38
	add_child(ficus_ip2)
	_register_interactive_prop(ficus_ip2)

	# Piantana cliccabile + appendiabiti con cappello e sciarpa oscillante
	_add_contact_shadow(Vector2(0.62, 0.62), Vector3(4.78, 0.008, -2.85), 0.28)
	var flamp4_ip := _create_prop(self, Vector3(4.78, 0.0, -2.85), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	flamp4_ip.toggle_kind = "lamp"
	flamp4_ip.paw_radius = 1.40
	flamp4_ip.allow_bump = false
	ModelKit.place(flamp4_ip.visual_root, "lampRoundFloor", Vector3(0.58, 1.92, 0.58), Vector3.ZERO, 0.0, ageable_materials, {"metal": brass, "lamp": _lamp_shade_mat}, true)
	# Cavo elettrico della piantana verso il battiscopa Est (nel 2056 si presenta staccato vicino alla presa!)
	PostApocKit.add_wall_outlet(self, Vector3(hw - 0.05, 0.24, -2.98), -PI * 0.5, ageable_materials)
	_ensure_era_roots()
	PostApocKit.build_catenary_cable(past_decor_root, Vector3(4.86, 0.02, -2.88), Vector3(hw - 0.07, 0.24, -2.98), 0.04, 0.0085, ageable_materials, false)
	PostApocKit.build_catenary_cable(future_ruin_root, Vector3(4.86, 0.02, -2.88), Vector3(hw - 0.07, 0.24, -2.98), 0.06, 0.0085, [], true)

	_add_contact_shadow(Vector2(0.64, 0.64), Vector3(5.38, 0.008, 1.52), 0.28)
	var rack4_ip := _create_prop(self, Vector3(5.38, 0.0, 1.52), InteractiveProp.Behavior.SWAY_TILT, "both")
	rack4_ip.sound_kind = "cushion"
	rack4_ip.bump_radius = 0.28
	ModelKit.place(rack4_ip.visual_root, "coatRackStanding", Vector3(0.62, 1.88, 0.62), Vector3.ZERO, 0.4, ageable_materials, {"wood": walnut}, true, false)
	MeshKit.cyl(rack4_ip.visual_root, 0.16, 0.18, 0.04, Vector3(0.0, 1.88, 0.0), MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.18, 0.16), 0.92)), Vector3(0.10, 0.0, -0.08), 12, false)
	MeshKit.box(rack4_ip.visual_root, Vector3(0.12, 0.56, 0.08), Vector3(-0.12, 1.38, 0.06), velvet, Vector3(0.0, 0.2, 0.12), false)

	_add_dry_leaves_2056([
		Vector3(-2.4, 0.008, -4.1),
		Vector3(-3.1, 0.008, -3.7),
		Vector3(1.9, 0.008, -4.0),
		Vector3(2.5, 0.008, -3.6),
		Vector3(-5.1, 0.008, -1.2),
		Vector3(0.85, 0.008, 1.85),
	])

	# 9. Luce Sala Musica 1956: pomeriggio soleggiato caldo dalle finestre Ovest/Nord + piantana e lampada consolle
	_add_warm_spot(Vector3(-5.55, 3.45, -0.75), Vector3(-0.75, 0.10, 0.35), Color(1.0, 0.86, 0.56), 3.15, 14.2, 64.0, 1.20, true, false)
	_add_warm_light(Vector3(-0.35, 2.55, -0.25), Color(1.0, 0.88, 0.64), 0.84, 10.4, 1.58, false, 0.0)
	_add_warm_spot(Vector3(4.55, 2.38, -2.65), Vector3(3.05, 0.0, -2.10), Color(1.0, 0.82, 0.50), 2.10, 5.2, 54.0, 1.50, true)
	var flamp4_light := _add_warm_light(Vector3(4.58, 1.82, -2.72), Color(1.0, 0.80, 0.48), 1.32, 4.2, 1.52, false, 0.34)
	var console_light := _add_warm_light(Vector3(-0.45, 1.75, -3.55), Color(1.0, 0.78, 0.46), 1.48, 4.4, 1.52, false, 0.32)
	_add_warm_light(Vector3(-3.35, 2.05, -0.45), Color(1.0, 0.80, 0.48), 1.05, 4.4, 1.50, true, 0.30)
	_add_warm_light(Vector3(-5.05, 1.60, 2.35), Color(0.98, 0.76, 0.44), 0.72, 3.8, 1.52, true, 0.30)
	_add_lamp_halo(Vector3(4.78, 1.72, -2.85), Color(0.96, 0.76, 0.40), 0.94, 0.17)
	_add_lamp_halo(Vector3(0.46, 1.24, -4.78), Color(0.96, 0.68, 0.30), 0.76, 0.16)
	flamp4_ip.toggle_light = flamp4_light
	console_lamp_ip.toggle_light = console_light
	if lamp_halos.size() >= 2:
		flamp4_ip.toggle_halo = lamp_halos[0].get("mesh") as MeshInstance3D
		console_lamp_ip.toggle_halo = lamp_halos[1].get("mesh") as MeshInstance3D
	_add_lamp_moths_1956(Vector3(4.78, 1.78, -2.85), flamp4_light, 3)

	# 2056: tagli lunari dalle finestre + riempimento blu-ardesia leggibile + bagliori morbidi ciano su cassa/tastiera piano
	_add_moon_spot(Vector3(-5.55, 3.55, -0.95), Vector3(-1.15, 0.15, 0.25), Color(0.70, 0.85, 0.99), 3.15, 14.2, 60.0, 1.22, true)
	_add_moon_light(Vector3(-5.25, 2.55, -0.65), Color(0.52, 0.72, 0.96), 0.92, 7.8, 1.42, 0.0)
	_add_moon_light(Vector3(1.85, 2.45, -2.55), Color(0.54, 0.74, 0.96), 0.82, 9.6, 1.45, 0.0)
	_add_moon_light(Vector3(-0.65, 2.25, 0.95), Color(0.50, 0.70, 0.94), 0.68, 8.8, 1.48, 0.0)
	_add_moon_light(Vector3(PIANO_X + 0.05, 1.44, PIANO_Z + 1.38), Color(0.46, 0.84, 0.96), 0.92, 5.0, 1.52, 0.0)
	_add_moon_light(Vector3(PIANO_X - 1.12, 0.72, PIANO_Z + 0.68), Color(0.24, 0.84, 0.76), 0.62, 4.2, 1.54, 0.0)
	_add_moon_light(Vector3(5.15, 1.05, -3.55), Color(0.24, 0.82, 0.72), 0.58, 4.8, 1.54, 0.0)

	_add_room_dust(Vector3(-0.3, 1.9, 0.0), Vector3(3.8, 1.25, 2.8), 36)

	# 10. Environmental Storytelling 1956 <-> Rovine Post-Apocalittiche 2056 (clustering perimetrale)
	_ensure_era_roots()
	# --- 1956: Sala da Musica calda e abitata ---
	PostApocKit.add_book_stack(past_decor_root, Vector3(0.85, 0.0, -3.65), 0.25, ageable_materials)
	PostApocKit.add_book_stack(past_decor_root, Vector3(-0.35, 0.0, 2.95), -0.30, ageable_materials)
	var mcdl_ip := _create_prop(past_decor_root, Vector3(-3.95, 1.04, -1.72), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	mcdl_ip.sound_kind = "tin"
	mcdl_ip.set_surface_rect(PIANO_X, -1.25, 1.05, 0.88, 1.04)
	var mcdl_vis := PostApocKit.add_candlestick(mcdl_ip.visual_root, Vector3.ZERO, ageable_materials)
	var mcdl_fp := mcdl_vis.get_node_or_null("FlamePivot") as Node3D
	register_reactive_flame(mcdl_fp)
	_build_antique_oval_mirror_r4(brass, walnut)
	_build_secret_lunar_fireflies_r4()
	# Plaid morbido sulla poltrona (SOFT_CAT)
	var throw4_ip := _create_prop(past_decor_root, Vector3(-4.88, 0.42, 4.26), InteractiveProp.Behavior.SOFT_CAT, "past")
	throw4_ip.sound_kind = "cushion"
	throw4_ip.shard_color = Color(0.42, 0.18, 0.20)
	PostApocKit.add_folded_throw(throw4_ip.visual_root, Vector3.ZERO, 0.52, Color(0.42, 0.18, 0.20), ageable_materials)
	PostApocKit.add_door_mat(past_decor_root, Vector3(5.15, 0.0, -0.85), PI * 0.5, Vector2(1.44, 0.72), Color(0.28, 0.17, 0.18), ageable_materials)

	# --- 2056: Natura raggruppata lungo i perimetri (finestra Ovest, angoli Nord-Est/Nord-Ovest; centro pulito) ---
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(-5.35, 0.0, -4.15), 1.05, true)
	PostApocKit.add_rubble_pile(future_ruin_root, Vector3(5.32, 0.0, -3.75), 1.02, true)
	PostApocKit.add_broken_pot_2056(future_ruin_root, Vector3(3.88, 0.0, -4.22), 0.35)
	PostApocKit.add_fallen_frame(future_ruin_root, Vector3(2.15, 0.0, -4.82), -0.18, Vector2(0.76, 0.58))
	PostApocKit.add_overturned_stool(future_ruin_root, Vector3(4.15, 0.0, 3.15), -0.42)
	# Radici aderenti al battiscopa Ovest (mai dritte attraverso la pozzanghera)
	PostApocKit.add_creeping_root(future_ruin_root, [
		Vector3(-6.08, 0.32, -1.55),
		Vector3(-5.90, 0.042, -1.94),
		Vector3(-5.78, 0.032, -2.68),
		Vector3(-5.58, 0.022, -3.45),
	], 0.052, 0.016)
	_add_rain_puddle_2056(Vector3(-4.52, 0.0, 0.18), 1.08, 0.90, Vector2(-1.0, 0.0))
	_add_interactive_fern_2056(Vector3(-5.35, 0.0, -2.45), 1.02)
	_add_interactive_fern_2056(Vector3(-5.15, 0.0, -3.65), 0.92)
	_add_interactive_fern_2056(Vector3(4.05, 0.0, -3.95), 0.96)
	_add_interactive_fern_2056(Vector3(4.85, 0.0, 3.25), 0.90)
	_add_interactive_fern_2056(Vector3(0.75, 0.0, -4.55), 0.88)
	_add_interactive_pages_2056(Vector3(-1.45, 0.0, 2.35), 6)
	_add_interactive_pages_2056(Vector3(2.85, 0.0, -3.15), 5)
	_add_hanging_vines_2056(Vector3(-2.25, 4.75, -4.88), 2.4, 1.20)
	_add_hanging_vines_2056(Vector3(2.45, 4.75, -4.88), 2.4, 1.12)
	_add_interactive_mushrooms_2056(Vector3(-5.78, 0.0, -4.55), 0.88)
	_add_interactive_mushrooms_2056(Vector3(5.42, 0.0, -3.55), 0.98)
	_add_interactive_mushrooms_2056(Vector3(PIANO_X - 1.18, 0.0, PIANO_Z + 0.72), 0.90)
	_add_interactive_mushrooms_2056(Vector3(PIANO_X + 1.08, 0.0, PIANO_Z + 0.34), 0.82)
	_add_drifting_leaves_2056(Vector3(-5.18, 0.014, -1.05), Vector3(0.92, 0.0, 0.36), 3)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(-hw + 0.03, 1.45, -3.35), PI * 0.5, Vector2(1.42, 0.92), 0.64)
	PostApocKit.add_damp_stain_2056(future_ruin_root, Vector3(4.25, 1.44, -hd + 0.03), 0.0, Vector2(1.36, 0.88), 0.58)
	# Candelabro spento/mozzato 2056, 4 ragnatele fini 3D (sotto coperchio/gambe piano, finestra, giradischi), carta scollata, vetri e foglie curve
	PostApocKit.add_extinguished_candlestick_2056(future_ruin_root, Vector3(-3.95, 1.04, -1.72), 1.05)
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(PIANO_X - 0.82, 1.56, PIANO_Z - 0.42), Vector3(0.0, 0.35, 0.0), 0.72, 0))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(PIANO_X + 0.58, 0.72, PIANO_Z + 0.68), Vector3(0.0, -0.58, 0.0), 0.58, 1))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(-hw + 0.08, 3.65, -1.72), Vector3(0.0, PI * 0.28, 0.0), 0.80, 2))
	register_cobweb_2056(PostApocKit.add_cobweb_3d(future_ruin_root, Vector3(-hw + 0.12, 1.45, 2.28), Vector3(0.0, PI * 0.34, 0.0), 0.60, 0))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(-3.72, 2.02, -hd + 0.04), 0.0, 0.14, 0.52, 1.0, Color(0.20, 0.22, 0.33))
	PostApocKit.add_peeling_wallpaper_strip_2056(future_ruin_root, Vector3(3.08, 1.96, -hd + 0.04), 0.0, 0.13, 0.44, -1.0, Color(0.19, 0.21, 0.32))
	PostApocKit.add_glass_shards_2056(future_ruin_root, Vector3(-2.85, 0.0, -hd + 0.52), 7, 53)
	PostApocKit.add_glass_shards_2056(future_ruin_root, Vector3(2.25, 0.0, -hd + 0.52), 6, 61)
	PostApocKit.add_curved_dry_leaves_2056(future_ruin_root, Vector3(-2.65, 0.0, -hd + 1.15), 2.10, 1.60, 8, 67)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-2.85, 0.008, -hd + 0.18), 0.0, 3.6)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(hw - 0.18, 0.008, -1.85), -PI * 0.5, 4.2)
	PostApocKit.add_baseboard_dust_2056(future_ruin_root, Vector3(-hw + 0.18, 0.008, 0.45), PI * 0.5, 4.0)
	var r4_sod := OmniLight3D.new()
	r4_sod.position = Vector3(-hw + 0.45, 2.65, -2.35)
	r4_sod.light_color = Color(0.86, 0.56, 0.28)
	r4_sod.light_energy = 0.12
	r4_sod.light_specular = 0.0
	r4_sod.omni_range = 2.6
	r4_sod.omni_attenuation = 1.9
	r4_sod.shadow_enabled = false
	future_ruin_root.add_child(r4_sod)
	PostApocKit.add_dust_sheet_2056(future_ruin_root, Vector3(4.35, 0.0, 1.85), -0.45, Vector3(0.92, 0.64, 0.88))

	# --- Oggetti leggeri spingibili, secondo gomitolo/nastro vivente che si srotola & azioni Zampa ---
	var yarn4_col := Color(0.58, 0.16, 0.24)
	var yarn4_ip := _create_prop(self, Vector3(0.25, 0.115, 1.85), InteractiveProp.Behavior.TUMBLE_ROLL, "past")
	yarn4_ip.prop_link_id = "r4_living_yarn"
	yarn4_ip.is_yarn_ball = true
	yarn4_ip.yarn_color = yarn4_col
	yarn4_ip.roll_mode = true
	yarn4_ip.mass_tier = InteractiveProp.MassTier.LIGHT
	yarn4_ip.collision_radius = 0.17
	yarn4_ip.bump_radius = 0.16
	yarn4_ip.floor_y = 0.115
	yarn4_ip.sound_kind = "cushion"
	var y4_m := StandardMaterial3D.new()
	y4_m.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	y4_m.albedo_texture = ProcTextures.yarn_ball_tex(yarn4_col, false)
	y4_m.normal_enabled = true
	y4_m.normal_texture = ProcTextures.yarn_ball_normal()
	y4_m.normal_scale = 0.85
	y4_m.roughness = 0.94
	y4_m.metallic = 0.0
	MeshKit.sphere(yarn4_ip.visual_root, 0.115, Vector3.ZERO, y4_m, Vector3.ONE, false)
	ambient_interactables.add_pushable_prop("book", Vector3(2.15, 0.0, 1.25), "both", Color(0.18, 0.34, 0.36))
	ambient_interactables.add_pushable_prop("cup", Vector3(-3.85, 0.0, 2.55), "future")
	ambient_interactables.add_pushable_prop("brick_shard", Vector3(4.65, 0.0, -3.25), "future")
	ambient_interactables.add_pushable_prop("pot_shard", Vector3(3.35, 0.0, -3.55), "future")
	ambient_interactables.add_paw_spot("scratch_rug", Vector3(-1.55, 0.0, 0.25), 2.45, "both")
	ambient_interactables.add_paw_spot("scratch_chair", Vector3(-5.10, 0.0, 3.45), 1.35, "both")
	ambient_interactables.add_paw_spot("cozy_bed", Vector3(-4.95, 0.0, 3.35), 1.30, "past")
	ambient_interactables.add_paw_spot("piano_keys", Vector3(PIANO_X, 0.96, 0.10), 1.45, "both")
	ambient_interactables.add_paw_spot("turntable", Vector3(-5.48, 0.78, 2.52), 1.35, "both")

	era_props = EraProps.new()
	era_props.build_for_room("room4", ageable_materials)
	add_child(era_props)
	# Unico tocco architettonico minimo in Stanza 4 (layout e composizione preservati intatti)
	LivedInKit.add_cast_iron_radiator(self, Vector3(-hw + 0.14, 0.0, -0.65), PI * 0.5, 1.48, ageable_materials)
	LivedInKit.add_wall_switch(self, Vector3(hw - 0.03, 1.28, -0.85), -PI * 0.5, ageable_materials)

	_wire_default_room_props()

	# Signifier discreti sui soli oggetti attivi dell'enigma musicale
	_register_puzzle_signifier("music_turntable_play", _turntable_anchor, Vector3(0.0, 0.34, 0.0), "past")
	_register_puzzle_signifier("music_piano_1956", _piano_keys_anchor, Vector3(0.0, 0.34, 0.0), "past")
	_register_puzzle_signifier("music_piano_2056", _piano_keys_anchor, Vector3(0.0, 0.34, 0.0), "future")

	_build_parkour_islands_r4()
	add_reactive_fireflies_2056([
		Vector3(-4.15, 1.25, -0.95),
		Vector3(-1.35, 1.05, -1.85),
		Vector3(0.75, 0.95, 0.65),
		Vector3(2.85, 1.15, -1.25),
		Vector3(-2.35, 0.98, 2.15),
	])


func _build_parkour_islands_r4() -> void:
	var ebony := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.14, 0.13, 0.15), 0.42, 0.08), Color(0.56, 0.65, 0.78), 0.46, Color(0.09, 0.10, 0.13))
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.32, 0.20, 0.14), 0.78), Color(0.56, 0.65, 0.78), 0.14, Color(0.14, 0.14, 0.18))
	var velvet := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.14, 0.18), 0.92), Color(0.56, 0.65, 0.78), 0.05, Color(0.15, 0.10, 0.15))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.80, 0.64, 0.28), 0.30, 0.84), Color(0.56, 0.65, 0.78), 0.56, Color(0.18, 0.17, 0.14))
	var vinyl_col := MeshKit.mat(Color(0.10, 0.10, 0.12), 0.34, 0.10)
	var sleeve_a := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.56, 0.44, 0.28), 0.86), Color(0.56, 0.65, 0.78), 0.08, Color(0.15, 0.16, 0.20))
	var sleeve_b := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.24, 0.30, 0.38), 0.86), Color(0.56, 0.65, 0.78), 0.08, Color(0.12, 0.14, 0.19))

	# 1. Custodia di violoncello sagomata aperta in velluto sul tappeto (0.45, 0.0, 1.15), top_y = 0.28
	var ccase_sh := add_contact_shadow(self, Vector2(1.56, 0.78), 0.44, Vector3(0.45, 0.021, 1.15))
	ccase_sh.rotation.y = -0.16
	var ccase := Node3D.new()
	ccase.position = Vector3(0.45, 0.0, 1.15)
	ccase.rotation.y = -0.16
	add_child(ccase)
	var cello_mesh := CraftedMeshes.build_asset("cello_case_open", ageable_materials)
	cello_mesh.rotation.y = PI
	cello_mesh.scale = Vector3(1.04, 1.18, 1.06)
	ccase.add_child(cello_mesh)
	# Registra la custodia di velluto come cuccia felina "If I fits, I sits"
	add_cat_box(Vector3(0.45, 0.0, 1.15), Vector3(1.22, 0.28, 0.50), "velvet", -0.16, "both", ccase, false)

	# Cassetto del mobile giradischi apribile come gradino scalabile (con campanellino nascosto!)
	var r4_dr_ip := _create_prop(self, Vector3(-5.00, 0.44, 2.55), InteractiveProp.Behavior.TOGGLE_MECHANISM, "both")
	r4_dr_ip.toggle_kind = "drawer"
	r4_dr_ip.slide_offset = Vector3(0.46, 0.0, 0.0)
	r4_dr_ip.drawer_size = Vector3(0.44, 0.13, 0.52)
	r4_dr_ip.drawer_top_offset_y = 0.075
	r4_dr_ip.drawer_toy_kind = "bell"
	r4_dr_ip.toggle_node = r4_dr_ip.visual_root
	r4_dr_ip.paw_radius = 1.25
	r4_dr_ip.allow_bump = false
	MeshKit.box(r4_dr_ip.visual_root, Vector3(0.045, 0.13, 0.52), Vector3.ZERO, walnut, Vector3.ZERO, false)
	MeshKit.box(r4_dr_ip.visual_root, Vector3(0.42, 0.025, 0.48), Vector3(-0.21, -0.052, 0.0), ebony, Vector3.ZERO, false)
	MeshKit.box(r4_dr_ip.visual_root, Vector3(0.42, 0.11, 0.03), Vector3(-0.21, 0.0, -0.23), ebony, Vector3.ZERO, false)
	MeshKit.box(r4_dr_ip.visual_root, Vector3(0.42, 0.11, 0.03), Vector3(-0.21, 0.0, 0.23), ebony, Vector3.ZERO, false)
	MeshKit.cyl(r4_dr_ip.visual_root, 0.018, 0.018, 0.036, Vector3(0.036, 0.0, 0.0), brass, Vector3(0.0, 0.0, PI * 0.5), 8, false)

	# 2. Tavolino porta-vinili anni '50 vicino al giradischi (-2.25, 0.0, 2.95), top_y = 0.44
	var vcrate_sh := add_contact_shadow(self, Vector2(0.98, 0.78), 0.44, Vector3(-2.25, 0.004, 2.95))
	vcrate_sh.rotation.y = 0.20
	var vcrate := Node3D.new()
	vcrate.position = Vector3(-2.25, 0.0, 2.95)
	vcrate.rotation.y = 0.20
	add_child(vcrate)
	var vtable_mesh := CraftedMeshes.build_asset("side_table_vintage", ageable_materials)
	vtable_mesh.scale = Vector3(1.26, 0.815, 1.18)
	vcrate.add_child(vtable_mesh)
	for vi in range(4):
		var sx := -0.18 + float(vi) * 0.12
		var sm: Material = sleeve_a if vi % 2 == 0 else sleeve_b
		MeshKit.box(vcrate, Vector3(0.028, 0.20, 0.24), Vector3(sx, 0.268, -0.02), sm, Vector3(0.0, 0.0, 0.14), false)
	var disc_ip := _create_prop(self, Vector3(-2.12, 0.44, 2.96), InteractiveProp.Behavior.TUMBLE_ROLL, "both")
	disc_ip.sound_kind = "wood"
	disc_ip.set_surface_rect(-2.25, 2.95, 0.44, 0.34, 0.44)
	MeshKit.cyl(disc_ip.visual_root, 0.14, 0.14, 0.014, Vector3(0.0, 0.008, 0.0), vinyl_col, Vector3.ZERO, 18, false)
	MeshKit.cyl(disc_ip.visual_root, 0.042, 0.042, 0.016, Vector3(0.0, 0.010, 0.0), velvet, Vector3.ZERO, 12, false)

	# 3. Pouf capitonné tra poltrona e pianoforte (-4.45, 0.0, 1.35), top_y = 0.42
	add_contact_shadow(self, Vector2(0.90, 0.88), 0.42, Vector3(-4.45, 0.021, 1.35))
	var pouf := CraftedMeshes.build_asset("pouf_tufted", ageable_materials)
	pouf.position = Vector3(-4.45, 0.0, 1.35)
	pouf.scale = Vector3(0.94, 1.0, 0.94)
	add_child(pouf)


func _build_stylized_cello(pos: Vector3, rot_y: float, ebony: Material, brass: Material, walnut: Material) -> void:
	var cello := Node3D.new()
	cello.position = pos
	cello.rotation.y = rot_y
	add_child(cello)

	# Supporto in legno scuro da terra (appoggiato a y=0 con piedino puntale ben ancorato)
	MeshKit.box(cello, Vector3(0.36, 0.04, 0.36), Vector3(0.0, 0.02, -0.04), _piano_leg_mat)
	MeshKit.cyl(cello, 0.026, 0.032, 0.022, Vector3(0.0, 0.011, 0.0), brass, Vector3.ZERO, 10, false)
	MeshKit.box(cello, Vector3(0.04, 0.46, 0.04), Vector3(-0.14, 0.25, -0.14), _piano_leg_mat, Vector3(0.14, 0.0, 0.0))
	MeshKit.box(cello, Vector3(0.04, 0.46, 0.04), Vector3(0.14, 0.25, -0.14), _piano_leg_mat, Vector3(0.14, 0.0, 0.0))

	var body := Node3D.new()
	body.position = Vector3(0.0, 0.0, 0.0)
	body.rotation.x = -0.12
	cello.add_child(body)

	var spruce := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.38, 0.05, ProcTextures.wood_grain(Color(0.38, 0.24, 0.16), Color(0.24, 0.15, 0.10))))
	var maple_rib := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.18, 0.12), 0.48, 0.04))
	var fhole_mat := MeshKit.mat(Color(0.06, 0.04, 0.03), 0.96)
	var bridge_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.58, 0.46, 0.30), 0.78), Color(0.56, 0.65, 0.78), 0.14, Color(0.19, 0.22, 0.27))

	# Puntale d'ottone appoggiato al piedino a terra (y = 0)
	MeshKit.cyl(body, 0.010, 0.010, 0.28, Vector3(0.0, 0.14, 0.0), brass, Vector3.ZERO, 8)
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
	# 4 fili armonici sottili tesi dal capotasto alla cordiera
	for si in range(4):
		var sx := -0.018 + float(si) * 0.012
		MeshKit.cyl(body, 0.0022, 0.0022, 1.02, Vector3(sx, 0.94, 0.082), brass, Vector3.ZERO, 6)

	# Archetto appoggiato di lato allo strumento
	var bow := Node3D.new()
	bow.position = Vector3(0.24, 0.58, 0.06)
	bow.rotation = Vector3(0.04, 0.0, 0.16)
	cello.add_child(bow)
	MeshKit.cyl(bow, 0.007, 0.009, 1.12, Vector3.ZERO, walnut, Vector3.ZERO, 8)
	var bow_hair_mat := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.44, 0.40, 0.32), 0.88), Color(0.56, 0.65, 0.78), 0.08, Color(0.16, 0.19, 0.24))
	MeshKit.box(bow, Vector3(0.008, 1.06, 0.006), Vector3(-0.018, 0.0, 0.0), bow_hair_mat, Vector3.ZERO, false)


func press_piano_key_at_x(world_x: float) -> float:
	var local_x := world_x - PIANO_X
	var norm := clampf((local_x + 1.06) / 2.12, 0.0, 1.0)
	var idx := clampi(int(round(norm * float(NUM_WHITE_KEYS - 1))), 0, NUM_WHITE_KEYS - 1)
	_piano_key_press[idx] = 1.0
	_spawn_piano_note_sparkles(clampf(world_x, PIANO_X - 1.02, PIANO_X + 1.02))
	return norm


func _spawn_piano_note_sparkles(world_x: float) -> void:
	if _piano_spark_mesh == null:
		_piano_spark_mesh = QuadMesh.new()
		_piano_spark_mesh.size = Vector2(0.068, 0.068)
	var is_past := _current_timeline < 0.5
	var spark_col := Color(1.0, 0.84, 0.44, 0.85) if is_past else Color(0.64, 0.86, 1.0, 0.85)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = spark_col
	mat.albedo_texture = ProcTextures.soft_pool()

	var p := CPUParticles3D.new()
	p.position = Vector3(world_x, 1.08, PIANO_Z + 0.36)
	p.mesh = _piano_spark_mesh
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.amount = 5
	p.lifetime = 1.1
	p.explosiveness = 0.78
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.08, 0.02, 0.08)
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 26.0
	p.gravity = Vector3(0.0, 0.08, 0.0)
	p.initial_velocity_min = 0.24
	p.initial_velocity_max = 0.46
	p.damping_min = 0.25
	p.damping_max = 0.45
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.15
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.16, Color(1.0, 1.0, 1.0, 0.95))
	grad.add_point(0.70, Color(1.0, 1.0, 1.0, 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(1.25)
	tw.tween_callback(p.queue_free)


func trigger_turntable_bump() -> void:
	_vinyl_bump_t = 0.85
	if era_props != null:
		era_props.trigger_human_reaction()


func toggle_turntable_pause() -> void:
	_turntable_paused = not _turntable_paused
	_vinyl_bump_t = 0.55
	AudioEngine.set_turntable_paused(_turntable_paused)
	if era_props != null:
		era_props.trigger_human_reaction()


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": PIANO_X, "z": 1.08, "w": 1.24, "d": 0.68, "top_y": 0.50},
		{"x": PIANO_X, "z": 0.24, "w": 2.26, "d": 0.48, "top_y": 1.01},
		{"x": PIANO_X, "z": -1.10, "w": 2.18, "d": 1.65, "top_y": 1.04},
		{"x": -5.50, "z": 2.55, "w": 1.06, "d": 1.44, "top_y": 0.76},
		{"x": -4.50, "z": 2.96, "w": 0.88, "d": 0.88, "top_y": 0.42},
		{"x": -3.55, "z": 4.35, "w": 0.92, "d": 0.92, "top_y": 0.56},
		{"x": -0.30, "z": -4.80, "w": 2.26, "d": 0.66, "top_y": 0.96},
		# Isole parkour sala da musica
		{"x": 0.45, "z": 1.15, "w": 1.44, "d": 0.76, "top_y": 0.28},
		{"x": -2.25, "z": 2.95, "w": 0.92, "d": 0.72, "top_y": 0.44},
		{"x": -4.45, "z": 1.35, "w": 0.78, "d": 0.78, "top_y": 0.42},
	]


func get_dynamic_platforms(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return get_open_drawer_platforms()


func get_solid_colliders(_cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	return [
		{"x": PIANO_X, "z": -1.15, "w": 2.24, "d": 1.72, "max_y": 0.94},
		# Leggio del pianoforte solido alto: impedisce sempre di salire sullo spartito lasciando libera la fascia frontale dei tasti
		{"x": PIANO_X, "z": PIANO_Z + 1.00, "w": 1.48, "d": 0.40, "max_y": 2.80},
		{"x": -5.50, "z": 2.55, "w": 0.98, "d": 1.36, "max_y": 0.68},
		{"x": -4.92, "z": 4.30, "w": 1.08, "d": 1.02, "max_y": 0.96},
		{"x": -0.30, "z": -4.80, "w": 2.18, "d": 0.60, "max_y": 0.88},
		{"x": 4.62, "z": -4.42, "w": 0.68, "d": 0.68, "max_y": 1.40},
		{"x": 3.65, "z": -3.55, "w": 0.58, "d": 0.58, "max_y": 1.40},
		{"x": 0.45, "z": 1.15, "w": 1.36, "d": 0.66, "max_y": 0.22},
		{"x": -2.25, "z": 2.95, "w": 0.82, "d": 0.62, "max_y": 0.36},
		{"x": -4.45, "z": 1.35, "w": 0.70, "d": 0.70, "max_y": 0.34},
	]


func get_comfort_spots() -> Array[Dictionary]:
	return [
		{"id": "r4_piano_rug", "pos": Vector3(-1.35, 0.0, 0.95), "radius": 1.10, "era": "both", "label": "Riposa"},
		{"id": "r4_velvet_pouf", "pos": Vector3(-4.45, 0.42, 1.35), "radius": 0.82, "era": "both", "label": "Riposa"},
	]


func detect_surface(pos: Vector3, cat_id: String, state: Dictionary) -> String:
	var shared := detect_shared_surface(pos, cat_id, state)
	if not shared.is_empty():
		return shared
	if pos.y > 0.25:
		if Vector2(pos.x + 4.45, pos.z - 1.35).length() < 0.48:
			return "carpet"
		if Vector2(pos.x + 4.50, pos.z - 2.96).length() < 0.48:
			return "carpet"
		if Vector2(pos.x + 4.92, pos.z - 4.30).length() < 0.58:
			return "carpet"
		return "wood_furniture"
	if pos.y > 0.08:
		return "wood_furniture"
	if absf(pos.x + 1.55) < 3.2 and absf(pos.z - 0.25) < 2.5:
		return "carpet"
	return "parquet"


func react_to_cat(pos: Vector3) -> void:
	if Vector2(pos.x + 5.2, pos.z - 0.1).length() < 1.05:
		_curtain_sway_t = 1.0


func update_room(
	state: Dictionary,
	timeline_blend: float,
	elapsed: float,
	dt: float,
	feedback: Dictionary
) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	_current_timeline = timeline_blend
	var is_past := timeline_blend < 0.5
	var vinyl_started := bool(state["music_vinyl_started"])
	var melody_played := bool(state["music_melody_played"])
	var echo_done := bool(state["music_echo_completed"])

	var wp_tex := ProcTextures.wallpaper_1956(not is_past)
	var bois_tex := ProcTextures.boiserie_panels(not is_past, "ivory")
	MeshKit.set_surface_albedo_tex(_wallpaper_mat, wp_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("upper_wall_mat"), wp_tex)
	MeshKit.set_surface_albedo_tex(_boiserie_mat, bois_tex)
	MeshKit.set_surface_albedo_tex(shell_mats.get("lower_wall_mat"), bois_tex)
	if _portrait_mat != null:
		MeshKit.set_ageable_albedo_tex(ageable_materials, _portrait_mat, ProcTextures.painting_tex(3, not is_past))

	var warm_f := clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)
	if _window_glass_mat is ShaderMaterial:
		(_window_glass_mat as ShaderMaterial).set_shader_parameter("rain_calm", float(feedback.get("rain_calm", 0.0)))
	_transom_mat.albedo_color = Color(0.68, 0.58, 0.44).lerp(Color(0.24, 0.34, 0.54), timeline_blend)
	_transom_mat.emission = Color(0.86, 0.66, 0.36).lerp(Color(0.32, 0.50, 0.80), timeline_blend)
	_transom_mat.emission_energy_multiplier = lerpf(0.36, 0.24, timeline_blend)
	_lamp_shade_mat.emission_energy_multiplier = clampf(warm_f * 0.72, 0.0, 0.76)

	if not _state_initialized:
		_state_initialized = true
		_prev_vinyl_started = vinyl_started
		_prev_melody_played = melody_played
		_prev_echo_completed = echo_done
		_turntable_paused = not vinyl_started
	else:
		if vinyl_started and not _prev_vinyl_started:
			_turntable_paused = false
			_vinyl_bump_t = 0.42
			AudioEngine.set_turntable_paused(false)
			AudioEngine.play_vinyl_scratch()
			_spawn_impact_burst(Vector3(-5.48, 0.96, 2.52), Color(0.96, 0.78, 0.36), Color(0.98, 0.88, 0.58, 0.82), 14, 1.5)
		elif not vinyl_started and _prev_vinyl_started:
			_turntable_paused = true
		_prev_vinyl_started = vinyl_started

		if melody_played and not _prev_melody_played:
			_play_motif_sequence(true)
		_prev_melody_played = melody_played

		if echo_done and not _prev_echo_completed:
			_play_motif_sequence(false)
		_prev_echo_completed = echo_done

	# Brezza notturna lenta SOLO nel 2056 sulle tende drappeggiate Ovest (timeline + wind shader)
	var west_wind: float = smoothstep(0.35, 0.90, timeline_blend)
	for wcm in _west_curtain_mats:
		if wcm != null:
			wcm.set_shader_parameter("timeline", timeline_blend)
			wcm.set_shader_parameter("wind_strength", maxf(west_wind, clampf(_curtain_sway_t, 0.0, 1.0)))
	_curtain_hanging.scale = Vector3.ONE
	if _curtain_sway_t > 0.0:
		_curtain_sway_t = maxf(0.0, _curtain_sway_t - dt)
		_curtain_hanging.rotation.z = sin(elapsed * 4.8) * 0.014 * _curtain_sway_t
	else:
		var wind_f := west_wind
		var gust_cyc := 0.5 + 0.5 * sin(elapsed * 0.84 + 0.8)
		var gust := 0.42 + 0.58 * pow(maxf(gust_cyc, 0.0001), 2.1)
		var base_sway := (0.004 + sin(elapsed * 1.18) * 0.010 + sin(elapsed * 0.64 + 1.2) * 0.006 * gust) * wind_f
		_curtain_hanging.rotation.z = lerpf(_curtain_hanging.rotation.z, clampf(base_sway, -0.018, 0.018), clampf(dt * 2.4, 0.0, 1.0))

	var lid_target_z: float = 0.66 if is_past else 0.44
	_piano_lid_pivot.rotation.z = lerpf(_piano_lid_pivot.rotation.z, lid_target_z, clampf(4.8 * dt, 0.0, 1.0))
	_piano_prop_rod.visible = is_past
	_metronome_pendulum.rotation.z = sin(elapsed * 4.4) * 0.42 if (is_past and vinyl_started) else 0.14
	if _piano_sheet_mat != null:
		MeshKit.set_ageable_albedo_tex(ageable_materials, _piano_sheet_mat, ProcTextures.sheet_music(not is_past))

	# Tasti fisici + bagliore dei 4 tasti del motivo (oro caldo 1956, eco lunare 2056)
	for i in range(_piano_key_meshes.size()):
		if _piano_key_press[i] > 0.0:
			_piano_key_press[i] = maxf(0.0, _piano_key_press[i] - dt * 3.8)
		_piano_key_meshes[i].position.y = _piano_key_base_y - _piano_key_press[i] * 0.024

	var show_gold_keys := is_past and vinyl_started and (not melody_played)
	var show_lunar_keys := (not is_past) and melody_played and (not echo_done)
	for mi in range(_motif_key_mats.size()):
		var mkm := _motif_key_mats[mi]
		var wave := 0.58 + 0.42 * sin(elapsed * 3.6 - float(mi) * 0.72)
		if show_gold_keys:
			mkm.emission = Color(0.98, 0.78, 0.34)
			mkm.emission_energy_multiplier = 0.58 * wave
		elif show_lunar_keys:
			mkm.emission = Color(0.56, 0.84, 1.0)
			mkm.emission_energy_multiplier = 0.72 * wave
		elif echo_done:
			mkm.emission = Color(0.96, 0.84, 0.56).lerp(Color(0.62, 0.86, 1.0), timeline_blend)
			mkm.emission_energy_multiplier = 0.22
		else:
			mkm.emission_energy_multiplier = 0.0

	# Scintille lunari sospese sopra i tasti del pianoforte nel 2056 mentre l'eco attende Nyx;
	# quando Nyx si avvicina, i tasti del motivo si abbassano leggermente da soli emettendo scintille
	if show_lunar_keys:
		_echo_spark_timer -= dt
		var cat_p: Vector3 = feedback.get("active_cat_pos", Vector3(99.0, 0.0, 99.0)) as Vector3
		var nyx_near_piano: bool = Vector2(cat_p.x - PIANO_X, cat_p.z - 0.10).length() < 2.65
		if _echo_spark_timer <= 0.0:
			_echo_spark_timer = 0.46 if nyx_near_piano else 0.56
			var k_idx := MOTIF_KEY_INDICES[int(elapsed * 2.0) % MOTIF_KEY_INDICES.size()]
			if nyx_near_piano and k_idx >= 0 and k_idx < _piano_key_press.size():
				_piano_key_press[k_idx] = 0.68
			var norm := float(k_idx) / float(NUM_WHITE_KEYS - 1)
			var wx := PIANO_X - 1.06 + norm * 2.12
			_spawn_piano_note_sparkles(wx)

	var vinyl_placed: bool = bool(state.get("music_vinyl_placed", false))
	if _vinyl_disc != null:
		_vinyl_disc.visible = vinyl_placed
	if _vinyl_label_disc != null:
		_vinyl_label_disc.visible = vinyl_placed
	if _turntable_need_glint != null:
		_turntable_need_glint.emitting = is_past and (not vinyl_placed) and GameState.mouth_item == "parlor_vinyl"

	if _vinyl_bump_t > 0.0:
		_vinyl_bump_t = maxf(0.0, _vinyl_bump_t - dt)
	if is_past:
		if vinyl_placed and vinyl_started and (not _turntable_paused):
			_vinyl_disc.rotation.y += dt * (3.45 if _vinyl_bump_t <= 0.0 else -1.2)
			_turntable_tonearm.rotation.y = lerpf(_turntable_tonearm.rotation.y, sin(elapsed * 22.0) * 0.16 if _vinyl_bump_t > 0.0 else 0.0, clampf(dt * 8.0, 0.0, 1.0))
		else:
			_turntable_tonearm.rotation.y = lerpf(_turntable_tonearm.rotation.y, -0.34, clampf(dt * 6.0, 0.0, 1.0))
	else:
		_turntable_tonearm.rotation.y = -0.35

	_stand_1956.visible = is_past
	_stand_2056.visible = not is_past
	_ficus_1956.visible = is_past
	_ficus_2056.visible = not is_past
	_portrait_frame.rotation.z = (0.0 if is_past else -0.20) + float(_portrait_frame.get_meta(&"cat_tilt_z", 0.0))
	_poster_frame.rotation.z = (0.0 if is_past else 0.16) + float(_poster_frame.get_meta(&"cat_tilt_z", 0.0))
	_poster_frame.position.y = 2.38 if is_past else 2.26

	for i in range(_tea_steam_nodes.size()):
		var tn := _tea_steam_nodes[i]
		tn.visible = is_past
		if is_past:
			var cyc := fmod(elapsed * 0.45 + float(i) * 0.33, 1.0)
			tn.position = Vector3(-3.41 + sin(elapsed * 1.4 + float(i)) * 0.03, 0.62 + cyc * 0.48, 4.39)

	var prox_id := String(feedback.get("proximity_id", ""))
	var capture_native := bool(feedback.get("capture_native", false))
	var hint_boost_id := String(feedback.get("hint_boost_id", ""))
	var active_signifiers := {
		"music_turntable_play": vinyl_placed and (not vinyl_started),
		"music_piano_1956": vinyl_started and (not melody_played),
		"music_piano_2056": melody_played and (not echo_done),
	}
	_update_puzzle_signifiers(active_signifiers, prox_id, timeline_blend, elapsed, capture_native, hint_boost_id)

	if _chord_pulse_t > 0.0:
		_chord_pulse_t = maxf(0.0, _chord_pulse_t - dt)
		var cu: float = 1.0 - (_chord_pulse_t / 2.4)
		var cboost: float = 0.36 * sin(cu * PI * 2.0) * (1.0 - cu * 0.4)
		for wl in warm_lights:
			if wl != null and is_instance_valid(wl) and wl.visible:
				wl.light_energy = minf(3.0, maxf(0.0, wl.light_energy * (1.0 + cboost)))

	if _secret_lunar_fireflies != null:
		var show_ff: bool = (not is_past) and _secret_lunar_fireflies.visible
		if show_ff:
			for fi in range(_secret_fireflies_data.size()):
				var fd: Dictionary = _secret_fireflies_data[fi]
				var fm := fd.get("mesh") as MeshInstance3D
				if fm != null:
					var bpos: Vector3 = fd.get("base", Vector3.ZERO) as Vector3
					var ph: float = float(fd.get("phase", 0.0))
					var drift: float = fmod(elapsed * 0.22 + ph * 0.14, 1.0)
					fm.position = bpos.lerp(Vector3(-5.95, 2.55 + sin(ph) * 0.35, -0.65 + cos(ph) * 0.45), drift) + Vector3(0.0, sin(elapsed * 2.2 + ph) * 0.12, cos(elapsed * 1.9 + ph) * 0.10)
					var sc: float = 0.72 + 0.32 * sin(elapsed * 3.4 + ph)
					fm.scale = Vector3(sc, sc, sc)


func _build_antique_oval_mirror_r4(brass: Material, walnut: Material) -> void:
	_mirror_root = Node3D.new()
	_mirror_root.position = Vector3(1.12, 0.0, -4.88)
	_mirror_root.rotation.y = -0.22
	add_child(_mirror_root)
	_add_contact_shadow(Vector2(0.84, 0.42), Vector3(1.12, 0.006, -4.85), 0.36)
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.82, 0.0)
	holder.rotation.x = -0.09
	_mirror_root.add_child(holder)
	# Cornice ovale in noce + ottone brunito
	var rim := MeshKit.cyl(holder, 0.46, 0.46, 0.045, Vector3(0.0, 0.0, -0.015), brass, Vector3(PI * 0.5, 0.0, 0.0), 20, true)
	rim.scale = Vector3(0.84, 1.0, 1.48)
	var back := MeshKit.cyl(holder, 0.43, 0.43, 0.052, Vector3(0.0, 0.0, -0.020), walnut, Vector3(PI * 0.5, 0.0, 0.0), 20, false)
	back.scale = Vector3(0.82, 1.0, 1.46)
	var glass_mat := MeshKit.mat(Color(0.24, 0.27, 0.33), 0.08, 0.52)
	var glass := MeshKit.cyl(holder, 0.39, 0.39, 0.020, Vector3(0.0, 0.0, 0.005), glass_mat, Vector3(PI * 0.5, 0.0, 0.0), 20, false)
	glass.scale = Vector3(0.80, 1.0, 1.44)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Riflesso diagonale animato
	_mirror_sheen_mat = StandardMaterial3D.new()
	_mirror_sheen_mat.albedo_color = Color(0.92, 0.94, 0.98, 0.08)
	_mirror_sheen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mirror_sheen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mirror_sheen_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mirror_sheen_mesh = MeshKit.box(holder, Vector3(0.11, 0.94, 0.008), Vector3(0.0, 0.0, 0.020), _mirror_sheen_mat, Vector3(0.0, 0.0, 0.38), false)
	_mirror_sheen_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sagoma eterea dorata di Sol dentro lo specchio (visibile solo nel 2056)
	_mirror_sol_root = Node3D.new()
	_mirror_sol_root.position = Vector3(0.0, -0.22, 0.024)
	holder.add_child(_mirror_sol_root)
	var s_mat := StandardMaterial3D.new()
	s_mat.albedo_color = Color(0.98, 0.80, 0.42, 0.0)
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mirror_sol_mats.append(s_mat)
	for sm_part in [
		MeshKit.sphere(_mirror_sol_root, 0.11, Vector3(0.0, 0.08, 0.0), s_mat, Vector3(0.85, 1.15, 0.25), false),
		MeshKit.sphere(_mirror_sol_root, 0.075, Vector3(0.0, 0.23, 0.0), s_mat, Vector3(0.95, 0.88, 0.25), false),
		MeshKit.box(_mirror_sol_root, Vector3(0.045, 0.06, 0.015), Vector3(-0.045, 0.30, 0.0), s_mat, Vector3(0.0, 0.0, 0.22), false),
		MeshKit.box(_mirror_sol_root, Vector3(0.045, 0.06, 0.015), Vector3(0.045, 0.30, 0.0), s_mat, Vector3(0.0, 0.0, -0.22), false),
	]:
		(sm_part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_secret_lunar_fireflies_r4() -> void:
	_secret_lunar_fireflies = Node3D.new()
	_secret_lunar_fireflies.visible = false
	add_child(_secret_lunar_fireflies)
	var ff_mat := StandardMaterial3D.new()
	ff_mat.albedo_texture = MeshKit.get_radial_shadow_texture()
	ff_mat.albedo_color = Color(0.66, 0.88, 1.0, 0.84)
	ff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var qm := QuadMesh.new()
	qm.size = Vector2(0.075, 0.075)
	for i in range(7):
		var fm := MeshInstance3D.new()
		fm.mesh = qm
		fm.material_override = ff_mat
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp := Vector3(PIANO_X + randf_range(-0.9, 0.9), randf_range(1.15, 1.65), randf_range(-0.9, 0.6))
		fm.position = bp
		_secret_lunar_fireflies.add_child(fm)
		_secret_fireflies_data.append({"mesh": fm, "base": bp, "phase": float(i) * 1.15})


func update_mirror_reaction(dt: float, elapsed: float, cat_pos: Vector3, cat_speed: float, is_future: bool, meow_near: bool) -> Dictionary:
	if _mirror_root == null:
		return {"curious": false, "mirror_pos": Vector3.ZERO, "tilt_rad": 0.0}
	var mpos: Vector3 = _mirror_root.global_position
	var front := Vector2(sin(_mirror_root.rotation.y), cos(_mirror_root.rotation.y))
	var to_cat := Vector2(cat_pos.x - mpos.x, cat_pos.z - mpos.z)
	var d_xz: float = to_cat.length()
	var in_front: bool = d_xz < 1.32 and cat_pos.y < 0.45 and (to_cat.normalized().dot(front) > 0.25 if d_xz > 0.05 else true)
	var paused_front: bool = in_front and cat_speed < 0.24
	if meow_near and d_xz < 1.55:
		_mirror_sheen_t = 0.85
		if is_future:
			_mirror_sol_hold_t = 1.95
	elif paused_front and _mirror_sheen_t <= 0.0:
		_mirror_sheen_t = 0.65
		if is_future:
			_mirror_sol_hold_t = maxf(_mirror_sol_hold_t, 1.65)
	if _mirror_sheen_t > 0.0:
		_mirror_sheen_t = maxf(0.0, _mirror_sheen_t - dt)
	if _mirror_sheen_mesh != null and _mirror_sheen_mat != null:
		var sx: float = sin(elapsed * 2.4) * 0.14 if paused_front else lerp(-0.18, 0.18, 1.0 - clampf(_mirror_sheen_t / 0.85, 0.0, 1.0))
		_mirror_sheen_mesh.position.x = clampf(sx, -0.18, 0.18)
		_mirror_sheen_mat.albedo_color.a = 0.24 if (_mirror_sheen_t > 0.0 or paused_front) else 0.06
	if _mirror_sol_hold_t > 0.0 and is_future:
		_mirror_sol_hold_t = maxf(0.0, _mirror_sol_hold_t - dt)
	elif not is_future:
		_mirror_sol_hold_t = 0.0
	var target_sol_a: float = 0.46 if (is_future and _mirror_sol_hold_t > 0.0) else 0.0
	_mirror_sol_alpha = lerpf(_mirror_sol_alpha, target_sol_a, clampf(4.2 * dt, 0.0, 1.0))
	for sm in _mirror_sol_mats:
		sm.albedo_color = Color(0.98, 0.80, 0.42, _mirror_sol_alpha)
	if _mirror_sol_root != null:
		_mirror_sol_root.visible = _mirror_sol_alpha > 0.01
		_mirror_sol_root.rotation.z = sin(elapsed * 2.2) * 0.06
	return {"curious": paused_front, "mirror_pos": mpos + Vector3(0.0, 0.45, 0.0), "tilt_rad": 0.28}


func trigger_secret_chord_harmony() -> void:
	_chord_pulse_t = 2.4
	if _secret_lunar_fireflies != null:
		_secret_lunar_fireflies.visible = true
	var p := CPUParticles3D.new()
	p.position = Vector3(PIANO_X, 1.24, 0.10)
	p.amount = 14
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.65
	p.direction = Vector3(-0.75, 0.55, -0.18).normalized()
	p.spread = 24.0
	p.gravity = Vector3(0.0, 0.08, 0.0)
	p.initial_velocity_min = 0.95
	p.initial_velocity_max = 1.65
	var qm := QuadMesh.new()
	qm.size = Vector2(0.095, 0.095)
	p.mesh = qm
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = MeshKit.get_radial_shadow_texture()
	sm.albedo_color = Color(0.98, 0.84, 0.42, 0.88)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(1.85)
	tw.tween_callback(p.queue_free)


func _play_motif_sequence(is_past_motif: bool) -> void:
	var step_delay := 0.20 if is_past_motif else 0.09
	var tw := create_tween()
	for i in range(MOTIF_KEY_INDICES.size()):
		var k_idx := MOTIF_KEY_INDICES[i]
		var norm := float(k_idx) / float(NUM_WHITE_KEYS - 1)
		var wx := PIANO_X - 1.06 + norm * 2.12
		if i > 0:
			tw.tween_interval(step_delay)
		tw.tween_callback(func() -> void:
			_piano_key_press[k_idx] = 1.0
			_spawn_piano_note_sparkles(wx)
			AudioEngine.play_piano_note(norm, is_past_motif)
		)
	if not is_past_motif:
		tw.tween_callback(func() -> void:
			AudioEngine.play_bond_resonance()
			_spawn_impact_burst(Vector3(PIANO_X, 1.24, 0.10), Color(0.96, 0.80, 0.42), Color(0.60, 0.86, 1.0, 0.90), 26, 2.2)
			_request_camera_shake(0.055, 0.18, 35)
		)


func play_free_echo_melody(notes: Array[int]) -> void:
	if _free_echo_playing or notes.is_empty():
		return
	_free_echo_playing = true
	var tw := create_tween()
	for i in range(notes.size()):
		var k_idx: int = clampi(int(notes[i]), 0, NUM_WHITE_KEYS - 1)
		var norm: float = float(k_idx) / float(NUM_WHITE_KEYS - 1)
		var wx: float = PIANO_X - 1.06 + norm * 2.12
		if i > 0:
			tw.tween_interval(0.28)
		tw.tween_callback(func() -> void:
			if k_idx >= 0 and k_idx < _piano_key_press.size():
				_piano_key_press[k_idx] = 0.92
			_spawn_piano_note_sparkles(wx)
			AudioEngine.play_piano_note(norm, false)
		)
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		_free_echo_playing = false
	)


func get_resonance_points(state: Dictionary, is_future: bool) -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	var vinyl_placed := bool(state.get("music_vinyl_placed", false))
	var vinyl_started := bool(state.get("music_vinyl_started", false))
	var melody_played := bool(state.get("music_melody_played", false))
	var echo_done := bool(state.get("music_echo_completed", false))
	if not is_future:
		if not vinyl_placed or not vinyl_started:
			pts.append({"id": "music_turntable", "pos": Vector3(-5.48, 0.92, 2.52)})
		elif not melody_played:
			pts.append({"id": "music_piano_1956", "pos": Vector3(-3.15, 1.06, 0.10)})
	else:
		if melody_played and not echo_done:
			pts.append({"id": "music_piano_2056", "pos": Vector3(-3.15, 1.06, 0.10)})
		elif echo_done:
			pts.append({"id": "exit_door", "pos": exit_door_pos + Vector3(0.0, 0.90, 0.0)})
		else:
			pts.append({"id": "music_piano_silent", "pos": Vector3(-3.15, 1.06, 0.10)})
	return pts

