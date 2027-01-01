class_name BotanyKit
extends RefCounted

## Libreria botanica procedurale nativa per Nyx & Sol (Godot 4.3 · Forward+ & GLES3).
## Genera una sola volta (cache statica) texture botaniche dipinte a mano (foglie vere,
## fronde di felce, corteccia fessurata, muschio vellutato, cappelli di funghi) e costruisce
## geometria organica tramite SurfaceTool: tronchi affusolati Catmull-Rom, card fogliari
## arcuate 3x2, chiome stratificate, funghi a campana ondulata, polipori a mensola e piante in vaso.
## Zero asset esterni, zero sfere/coni/dischi geometrici grezzi.

const BOTANY_SHADER_PATH := "res://shaders/botany_foliage.gdshader"

static var _tex_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _shader_cache: Shader = null


static func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ ((x + 31) * 1274126177)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


static func _hash1(i: int) -> float:
	return _hash2(i * 19 + 7, i * 37 + 13)


static func _get_shader() -> Shader:
	if _shader_cache == null:
		_shader_cache = load(BOTANY_SHADER_PATH) as Shader
	return _shader_cache


static func _blend_pixel(img: Image, x: int, y: int, src: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height() or src.a <= 0.004:
		return
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.001:
		return
	var r := (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a
	var g := (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a
	var b := (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a
	img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), clampf(out_a, 0.0, 1.0)))


static func _paint_botanical_leaf(
	img: Image,
	base_pt: Vector2,
	angle: float,
	length_px: float,
	width_px: float,
	base_col: Color,
	tip_col: Color,
	lobe_style: float,
	seed_i: int
) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var perp := Vector2(-dir.y, dir.x)
	var pad := int(ceilf(maxf(length_px, width_px) + 6.0))
	var cx := int(base_pt.x + dir.x * length_px * 0.5)
	var cy := int(base_pt.y + dir.y * length_px * 0.5)
	var min_x := maxi(0, cx - pad)
	var max_x := mini(img.get_width() - 1, cx + pad)
	var min_y := maxi(0, cy - pad)
	var max_y := mini(img.get_height() - 1, cy + pad)

	# Picciolo sottile che aggancia la foglia al rametto
	var petiole_len := maxf(4.0, length_px * 0.14)
	for py in range(min_y, max_y + 1):
		for px in range(min_x, max_x + 1):
			var rel := Vector2(float(px), float(py)) - base_pt
			var u := rel.dot(dir)
			var v := rel.dot(perp)
			if u >= -3.0 and u <= petiole_len + 2.0 and absf(v) < 2.2:
				var pa := clampf(1.0 - absf(v) / 2.2, 0.0, 1.0)
				_blend_pixel(img, px, py, Color(0.16, 0.14, 0.10, pa))

			# Corpo della foglia: curva botanica a goccia/cuore lobato (mai triangolo o cerchio!)
			var t := (u - petiole_len * 0.55) / maxf(1.0, length_px)
			if t < -0.05 or t > 1.04:
				continue
			# Leggera curvatura naturale dell'asse fogliare
			var axis_bend := sin(clampf(t, 0.0, 1.0) * PI) * width_px * 0.08 * (1.0 if (seed_i % 2 == 0) else -1.0)
			var v_adj := v - axis_bend
			var tc := clampf(t, 0.0, 1.0)
			# Profilo foglia reale: base arrotondata a cuore/ovale + pancia morbida + punta affusolata
			var oval_w := pow(sin(tc * PI), 0.72) * pow(1.0 - tc * 0.36, 0.65)
			var ivy_lobe := 1.0 + lobe_style * (0.24 * exp(-pow((tc - 0.30) * 5.2, 2.0)) - 0.10 * exp(-pow((tc - 0.56) * 6.0, 2.0)))
			var half_w := maxf(1.2, width_px * 0.5 * oval_w * ivy_lobe)
			var dist := absf(v_adj) / half_w
			if dist > 1.08:
				continue
			# Bordo organico morbido
			var edge_a := 1.0 - smoothstep(0.84, 1.05, dist)
			if t < 0.0:
				edge_a *= 1.0 - smoothstep(0.0, 0.05, -t)
			if t > 1.0:
				edge_a *= 1.0 - smoothstep(0.0, 0.04, t - 1.0)
			if edge_a <= 0.01:
				continue

			# Sfumatura base->punta + asimmetria di luce fra le due meta della foglia
			var shade := base_col.lerp(tip_col, smoothstep(0.08, 0.92, tc))
			var half_light := 1.05 if v_adj >= 0.0 else 0.93
			var fine_n := (_hash2(px + seed_i * 7, py + seed_i * 13) - 0.5) * 0.045
			var col := Color(
				shade.r * half_light + fine_n,
				shade.g * half_light + fine_n,
				shade.b * half_light + fine_n,
				edge_a
			)

			# Nervatura centrale (midrib) + nervature laterali arcuate
			var midrib_w := lerpf(2.2, 0.75, tc)
			var midrib_mask := 1.0 - smoothstep(midrib_w * 0.45, midrib_w, absf(v_adj))
			var vein_coord := (tc * 7.5 - absf(v_adj) / maxf(4.0, width_px * 0.52) * 2.15)
			var vein_line := 1.0 - smoothstep(0.04, 0.14, absf(fposmod(vein_coord, 1.0) - 0.5))
			var vein_mask := vein_line * smoothstep(0.08, 0.22, tc) * (1.0 - smoothstep(0.76, 0.95, tc)) * (1.0 - smoothstep(0.62, 0.92, dist)) * 0.42
			var vein_col := tip_col.lightened(0.18)
			col = col.lerp(Color(vein_col.r, vein_col.g, vein_col.b, edge_a), clampf(midrib_mask * 0.58 + vein_mask, 0.0, 0.72))

			# Bordo appena piu scuro per definizione contro lo sfondo
			if dist > 0.76:
				col = Color(col.r * 0.88, col.g * 0.88, col.b * 0.88, edge_a)

			_blend_pixel(img, px, py, col)


# =============================================================================
# 1. TEXTURE BOTANICHE PROCEDURALI (CACHE STATICA UNICA)
# =============================================================================

static func get_leaf_cluster_tex() -> ImageTexture:
	if _tex_cache.has("leaf_cluster"):
		return _tex_cache["leaf_cluster"] as ImageTexture
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Rametto centrale organico leggermente sinuoso dalla base (y=252) verso l'alto (y=46)
	for y in range(44, 254):
		var ty := float(254 - y) / 210.0
		var cx := 128.0 + sin(ty * PI * 1.45) * 9.5 - ty * 3.0
		var rad := lerpf(4.4, 1.6, ty)
		for dx in range(-6, 7):
			var px := int(roundf(cx)) + dx
			var d := absf(float(px) - cx)
			if d <= rad + 0.8:
				var a := 1.0 - smoothstep(rad * 0.65, rad + 0.8, d)
				var bark_v := (_hash2(px, y) - 0.5) * 0.05
				_blend_pixel(img, px, y, Color(0.22 + bark_v, 0.17 + bark_v, 0.12 + bark_v, a))

	# 7 foglie vere a goccia/edera disposte organicamente lungo il rametto con variazioni di tono
	var leaves: Array[Dictionary] = [
		{"y": 218.0, "ang": -2.38, "len": 78.0, "w": 56.0, "tone": 0.88, "lobe": 0.72},
		{"y": 204.0, "ang": -0.76, "len": 80.0, "w": 58.0, "tone": 0.94, "lobe": 0.68},
		{"y": 168.0, "ang": -2.26, "len": 88.0, "w": 64.0, "tone": 0.98, "lobe": 0.85},
		{"y": 154.0, "ang": -0.88, "len": 86.0, "w": 62.0, "tone": 1.04, "lobe": 0.80},
		{"y": 116.0, "ang": -2.14, "len": 78.0, "w": 56.0, "tone": 1.08, "lobe": 0.65},
		{"y": 102.0, "ang": -1.00, "len": 76.0, "w": 54.0, "tone": 1.12, "lobe": 0.60},
		{"y": 72.0,  "ang": -1.56, "len": 74.0, "w": 54.0, "tone": 1.16, "lobe": 0.75},
	]
	for i in range(leaves.size()):
		var ld := leaves[i]
		var ly: float = float(ld["y"])
		var ty := float(254.0 - ly) / 210.0
		var lx := 128.0 + sin(ty * PI * 1.45) * 9.5 - ty * 3.0
		var tone: float = float(ld["tone"])
		# Base verde-oliva naturale neutro-ricco (modulabile pulitamente da tint_color 1956/2056)
		var b_col := Color(0.24 * tone, 0.42 * tone, 0.25 * tone)
		var t_col := Color(0.40 * tone, 0.62 * tone, 0.34 * tone)
		_paint_botanical_leaf(
			img,
			Vector2(lx, ly),
			float(ld["ang"]),
			float(ld["len"]),
			float(ld["w"]),
			b_col,
			t_col,
			float(ld["lobe"]),
			i + 11
		)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["leaf_cluster"] = tex
	return tex


static func get_fern_frond_tex() -> ImageTexture:
	if _tex_cache.has("fern_frond"):
		return _tex_cache["fern_frond"] as ImageTexture
	var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Rachide centrale elegante dalla base (y=252) alla punta (y=14)
	for y in range(14, 254):
		var ty := float(254 - y) / 240.0
		var cx := 64.0 + sin(ty * PI * 1.1) * 3.6
		var rad := lerpf(2.8, 0.9, ty)
		for dx in range(-4, 5):
			var px := int(roundf(cx)) + dx
			var d := absf(float(px) - cx)
			if d <= rad + 0.6:
				var a := 1.0 - smoothstep(rad * 0.5, rad + 0.6, d)
				_blend_pixel(img, px, y, Color(0.24, 0.38, 0.22, a))

	# 12 coppie di foglioline opposte rastremate verso la punta + pinna apicale
	var pairs := 12
	for p in range(pairs):
		var frac := float(p) / float(pairs)
		var y_base := lerpf(232.0, 36.0, frac)
		var ty := float(254.0 - y_base) / 240.0
		var cx := 64.0 + sin(ty * PI * 1.1) * 3.6
		# Larghezza massima nel terzo inferiore-medio, poi affusolamento verso l'apice
		var envelope := sin(clampf(frac * 0.85 + 0.14, 0.0, 1.0) * PI) * lerpf(1.08, 0.45, frac)
		var pinna_len := clampf(54.0 * envelope, 12.0, 56.0)
		var pinna_w := clampf(15.5 * (1.0 - frac * 0.42), 7.0, 16.0)
		var shade_mul := lerpf(0.84, 1.14, frac)
		var b_col := Color(0.22 * shade_mul, 0.44 * shade_mul, 0.24 * shade_mul)
		var t_col := Color(0.42 * shade_mul, 0.66 * shade_mul, 0.34 * shade_mul)
		var spread := lerpf(0.42, 0.72, frac)
		# Sinistra e destra leggermente sfalsate come in natura
		_paint_botanical_leaf(img, Vector2(cx - 1.0, y_base), -PI + spread, pinna_len, pinna_w, b_col, t_col, 0.12, p * 2 + 3)
		_paint_botanical_leaf(img, Vector2(cx + 1.0, y_base - 3.5), -spread, pinna_len * 0.98, pinna_w, b_col, t_col, 0.12, p * 2 + 4)

	# Pinna apicale
	_paint_botanical_leaf(img, Vector2(64.0, 34.0), -PI * 0.5, 24.0, 11.0, Color(0.32, 0.54, 0.28), Color(0.48, 0.70, 0.38), 0.08, 99)

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["fern_frond"] = tex
	return tex


static func get_bark_tex() -> ImageTexture:
	if _tex_cache.has("bark"):
		return _tex_cache["bark"] as ImageTexture
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in range(128):
		var v := float(y) / 128.0
		for x in range(128):
			var u := float(x) / 128.0
			# Solchi verticali fessurati tileable (TAU periodico su u e v)
			var warp := sin(v * TAU * 2.0 + sin(u * TAU * 3.0) * 1.4) * 0.055 + cos(v * TAU * 5.0) * 0.018
			var ridge1 := sin((u + warp) * TAU * 9.0)
			var ridge2 := sin((u - warp * 0.7) * TAU * 19.0 + sin(v * TAU * 3.0) * 1.6)
			var fissure := smoothstep(-0.68, 0.35, ridge1 * 0.65 + ridge2 * 0.35)
			var fine := (_hash2(x, y) - 0.5) * 0.055

			# Nodi scuri organici nella corteccia
			var k1 := Vector2(fposmod(u - 0.28 + 0.5, 1.0) - 0.5, fposmod(v - 0.34 + 0.5, 1.0) - 0.5)
			var k2 := Vector2(fposmod(u - 0.74 + 0.5, 1.0) - 0.5, fposmod(v - 0.76 + 0.5, 1.0) - 0.5)
			var knot := maxf(exp(-(k1.x * k1.x * 95.0 + k1.y * k1.y * 28.0)), exp(-(k2.x * k2.x * 110.0 + k2.y * k2.y * 32.0)))

			var deep_col := Color(0.10, 0.078, 0.062)
			var high_col := Color(0.28, 0.215, 0.165)
			var col := deep_col.lerp(high_col, fissure)
			col = col.lerp(Color(0.08, 0.06, 0.048), knot * 0.65)

			# Chiazze sottili di muschio oliva scuro nelle fessure
			var moss_f := sin(u * TAU * 2.0 + 0.6) * cos(v * TAU * 2.0 - 0.4) + 0.45 * sin((u + v) * TAU * 3.0)
			if moss_f > 0.58 and fissure < 0.58:
				var m_str := clampf((moss_f - 0.58) * 1.45, 0.0, 0.68)
				col = col.lerp(Color(0.11, 0.20, 0.13), m_str)

			img.set_pixel(x, y, Color(
				clampf(col.r + fine, 0.02, 0.85),
				clampf(col.g + fine * 0.9, 0.02, 0.85),
				clampf(col.b + fine * 0.8, 0.02, 0.85)
			))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["bark"] = tex
	return tex


static func get_moss_patch_tex() -> ImageTexture:
	if _tex_cache.has("moss_patch"):
		return _tex_cache["moss_patch"] as ImageTexture
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		var vy := (float(y) - 64.0) / 58.0
		for x in range(128):
			var vx := (float(x) - 64.0) / 58.0
			var r := sqrt(vx * vx + vy * vy)
			var ang := atan2(vy, vx)
			# Contorno organico frastagliato a ciuffi (mai disco!)
			var boundary := 0.72 + 0.15 * sin(ang * 3.0 + 0.5) + 0.10 * cos(ang * 5.0 - 1.1) + 0.07 * sin(ang * 9.0 + 2.0)
			var tuft := (_hash2(x / 2, y / 2) - 0.5) * 0.12
			var edge := boundary + tuft
			if r > edge + 0.08:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var alpha := 1.0 - smoothstep(edge - 0.14, edge + 0.06, r)
			var micro := _hash2(x, y)
			var clumping := 0.5 + 0.5 * sin(vx * 11.0 + sin(vy * 9.0)) * cos(vy * 10.0)
			var inner_col := Color(0.18, 0.34, 0.22)
			var outer_col := Color(0.09, 0.20, 0.15)
			var col := inner_col.lerp(outer_col, clampf(r / maxf(0.1, boundary), 0.0, 1.0))
			col = col.lerp(Color(0.28, 0.44, 0.26), clumping * 0.35 + micro * 0.18)
			img.set_pixel(x, y, Color(clampf(col.r, 0.0, 0.85), clampf(col.g, 0.0, 0.85), clampf(col.b, 0.0, 0.85), clampf(alpha, 0.0, 1.0)))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["moss_patch"] = tex
	return tex


static func get_mushroom_cap_tex() -> ImageTexture:
	if _tex_cache.has("mushroom_cap"):
		return _tex_cache["mushroom_cap"] as ImageTexture
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in range(128):
		var v := float(y) / 127.0 # 0 = sommita del cappello, 1 = bordo inferiore
		for x in range(128):
			var u := float(x) / 127.0 # angolo attorno al cappello
			var striation := sin(u * TAU * 18.0 + sin(v * PI * 3.0) * 0.8) * 0.032
			var rings := sin(v * PI * 7.0) * 0.024
			var speck := (_hash2(x, y) - 0.5) * 0.032
			# Centro avorio/sabbia/salvia opaco -> fascia media grigio-salvia -> bordo ciano-petrolio morbido
			var center_c := Color(0.46, 0.45, 0.38)
			var mid_c := Color(0.28, 0.36, 0.34)
			var rim_c := Color(0.16, 0.40, 0.39)
			var col := center_c.lerp(mid_c, smoothstep(0.08, 0.62, v)).lerp(rim_c, smoothstep(0.60, 0.96, v))
			var delta := striation * smoothstep(0.2, 0.9, v) + rings + speck
			img.set_pixel(x, y, Color(
				clampf(col.r + delta, 0.04, 0.82),
				clampf(col.g + delta, 0.04, 0.82),
				clampf(col.b + delta * 0.9, 0.04, 0.82)
			))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache["mushroom_cap"] = tex
	return tex


# =============================================================================
# 2. MATERIALI CACHED (CORTECCIA, FOGLIAME 1956/2056, FUNGHI, MUSCHIO)
# =============================================================================

static func get_bark_material(mossy: bool = false) -> StandardMaterial3D:
	var key := "bark_mossy" if mossy else "bark_base"
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = get_bark_tex()
	m.albedo_color = Color(0.62, 0.72, 0.64) if mossy else Color(0.86, 0.80, 0.74)
	m.roughness = 0.93
	m.metallic = 0.0
	m.metallic_specular = 0.08
	_mat_cache[key] = m
	return m


static func _get_foliage_mat(palette: String, tex_kind: String = "leaf", sway: float = 0.032) -> Material:
	var use_std_compat: bool = not MeshKit.is_desktop_forward_plus()
	var key := "fol_%s_%s_%d_%s" % [palette, tex_kind, int(roundf(sway * 1000.0)), "std" if use_std_compat else "sh"]
	if _mat_cache.has(key):
		return _mat_cache[key] as Material
	var fol_tex: Texture2D
	if tex_kind == "fern":
		fol_tex = get_fern_frond_tex()
	elif tex_kind == "moss":
		fol_tex = get_moss_patch_tex()
	else:
		var pbr_leaf: Texture2D = ProcTextures.try_load_pbr("leaf_foliage", "albedo")
		fol_tex = pbr_leaf if pbr_leaf != null else get_leaf_cluster_tex()

	var tint := Color(0.28, 0.56, 0.44)
	var trans := Color(0.14, 0.38, 0.30)
	var amb := 0.048
	var bio_vein := 0.0
	match palette:
		"past":
			tint = Color(0.239, 0.369, 0.243) # #3d5e3e naturale
			trans = Color(0.14, 0.24, 0.14)
			amb = 0.036
		"past_dark":
			tint = Color(0.176, 0.290, 0.192) # #2d4a31 profondo
			trans = Color(0.10, 0.18, 0.11)
			amb = 0.032
		"past_light":
			tint = Color(0.28, 0.42, 0.27)
			trans = Color(0.16, 0.28, 0.15)
			amb = 0.040
		"future_dark":
			tint = Color(0.18, 0.42, 0.34)
			trans = Color(0.10, 0.28, 0.24)
			amb = 0.050
			bio_vein = 0.42
		"future_light":
			tint = Color(0.34, 0.66, 0.52)
			trans = Color(0.18, 0.46, 0.40)
			amb = 0.056
			bio_vein = 0.62
		"future_aged":
			tint = Color(0.26, 0.46, 0.38)
			trans = Color(0.14, 0.28, 0.24)
			amb = 0.048
			bio_vein = 0.32
		"dry":
			tint = Color(0.46, 0.36, 0.24)
			trans = Color(0.24, 0.18, 0.12)
			amb = 0.040
		_:
			tint = Color(0.28, 0.56, 0.44)
			trans = Color(0.14, 0.38, 0.30)
			amb = 0.052
			bio_vein = 0.50

	if use_std_compat:
		# Percorso ultra-stabile WebGL2/GLES3: StandardMaterial3D alpha-scissor nativo
		# (zero custom void light(), zero FRONT_FACING, resa botanica coerente con Desktop).
		var std := StandardMaterial3D.new()
		std.albedo_texture = fol_tex
		std.albedo_color = Color(clampf(tint.r * 1.15, 0.05, 0.90), clampf(tint.g * 1.15, 0.05, 0.90), clampf(tint.b * 1.15, 0.05, 0.90), 1.0)
		std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		std.alpha_scissor_threshold = 0.42
		std.cull_mode = BaseMaterial3D.CULL_DISABLED
		std.roughness = 0.90
		std.metallic = 0.0
		std.metallic_specular = 0.0
		if bio_vein > 0.01:
			std.emission_enabled = true
			std.emission = Color(0.16, 0.44, 0.38).lerp(tint, 0.35)
			std.emission_energy_multiplier = clampf(0.12 + bio_vein * 0.14, 0.10, 0.24)
		else:
			std.emission_enabled = true
			std.emission = tint
			std.emission_energy_multiplier = clampf(amb, 0.02, 0.06)
		_mat_cache[key] = std
		return std

	var sm := ShaderMaterial.new()
	sm.shader = _get_shader()
	sm.set_shader_parameter("albedo_texture", fol_tex)
	sm.set_shader_parameter("tint_color", tint)
	sm.set_shader_parameter("translucency_tint", trans)
	sm.set_shader_parameter("bio_vein_strength", bio_vein)
	sm.set_shader_parameter("sway_strength", sway)
	sm.set_shader_parameter("ambient_floor", amb)
	sm.set_shader_parameter("roughness_val", 0.88)
	_mat_cache[key] = sm
	return sm


static func _get_mushroom_cap_mat() -> StandardMaterial3D:
	if _mat_cache.has("mush_cap"):
		return _mat_cache["mush_cap"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = get_mushroom_cap_tex()
	m.albedo_color = Color(0.92, 0.94, 0.92)
	m.roughness = 0.74
	m.metallic = 0.0
	if MeshKit.is_desktop_forward_plus():
		m.backlight_enabled = true
		m.backlight = Color(0.24, 0.62, 0.56)
	_mat_cache["mush_cap"] = m
	return m


static func _get_mushroom_gill_mat() -> StandardMaterial3D:
	if _mat_cache.has("mush_gill"):
		return _mat_cache["mush_gill"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.24, 0.48, 0.44)
	m.roughness = 0.82
	m.emission_enabled = true
	m.emission = Color(0.20, 0.64, 0.56)
	m.emission_energy_multiplier = 0.40
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache["mush_gill"] = m
	return m


static func _get_mushroom_stem_mat() -> StandardMaterial3D:
	if _mat_cache.has("mush_stem"):
		return _mat_cache["mush_stem"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.45, 0.42)
	m.roughness = 0.88
	_mat_cache["mush_stem"] = m
	return m


static func _get_bracket_top_mat() -> StandardMaterial3D:
	if _mat_cache.has("bracket_top"):
		return _mat_cache["bracket_top"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = get_bark_tex()
	m.albedo_color = Color(0.48, 0.62, 0.50)
	m.roughness = 0.88
	m.metallic = 0.0
	if MeshKit.is_desktop_forward_plus():
		m.backlight_enabled = true
		m.backlight = Color(0.20, 0.54, 0.46)
	_mat_cache["bracket_top"] = m
	return m


static func _get_bracket_gill_mat() -> StandardMaterial3D:
	if _mat_cache.has("bracket_gill"):
		return _mat_cache["bracket_gill"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.18, 0.36, 0.32)
	m.roughness = 0.84
	m.emission_enabled = true
	m.emission = Color(0.18, 0.58, 0.50)
	m.emission_energy_multiplier = 0.32
	_mat_cache["bracket_gill"] = m
	return m


# =============================================================================
# 3. BUILDER 3D ORGANICI (SurfaceTool — ZERO SFERE / CONI / DISCHI PIATTI)
# =============================================================================

static func _sample_catmull_rom(points: Array[Vector3], subdivs: int = 4) -> Array[Vector3]:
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


static func create_tapered_branch(
	points: Array[Vector3],
	r_start: float,
	r_end: float,
	sides: int = 8,
	root_flare: float = 1.0
) -> ArrayMesh:
	var smooth := _sample_catmull_rom(points, 4)
	var n := smooth.size()
	if n < 2:
		return ArrayMesh.new()
	var segs := maxi(5, sides)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array[Array] = []
	var v_coords: Array[float] = []
	var accum_len := 0.0
	var prev_right := Vector3.RIGHT
	var prev_tan := (smooth[1] - smooth[0]).normalized()
	if prev_tan.length_squared() < 0.0001:
		prev_tan = Vector3.UP
	var init_ref := Vector3.RIGHT if absf(prev_tan.dot(Vector3.UP)) > 0.92 else Vector3.UP
	prev_right = prev_tan.cross(init_ref).normalized()

	for i in range(n):
		if i > 0:
			accum_len += smooth[i].distance_to(smooth[i - 1])
		var t := float(i) / float(n - 1)
		var tan_v: Vector3
		if i == 0:
			tan_v = (smooth[1] - smooth[0]).normalized()
		elif i == n - 1:
			tan_v = (smooth[n - 1] - smooth[n - 2]).normalized()
		else:
			tan_v = (smooth[i + 1] - smooth[i - 1]).normalized()
		if tan_v.length_squared() < 0.0001:
			tan_v = prev_tan

		# Parallel transport del frame per evitare torsioni brusche
		var right := (prev_right - tan_v * prev_right.dot(tan_v))
		if right.length_squared() < 0.0001:
			var alt := Vector3.RIGHT if absf(tan_v.dot(Vector3.UP)) > 0.92 else Vector3.UP
			right = tan_v.cross(alt)
		right = right.normalized()
		var fwd := right.cross(tan_v).normalized()
		prev_right = right
		prev_tan = tan_v

		# Rastremazione fluida + nodosita organica + allargamento radici alla base (root_flare)
		var base_r := lerpf(r_start, r_end, pow(t, 0.88))
		var flare := 1.0 + maxf(0.0, root_flare - 1.0) * pow(maxf(0.0, 1.0 - t / 0.16), 2.0)
		var knot := 1.0 + 0.085 * sin(t * TAU * 3.2 + 0.7) + 0.045 * cos(t * TAU * 6.5)
		var r_ring := maxf(0.004, base_r * flare * knot)
		var twist := t * 1.45

		var ring: Array[Vector3] = []
		for s in range(segs + 1):
			var ang := (float(s) / float(segs)) * TAU + twist
			# Costolature radicali naturali alla base quando root_flare > 1.05
			var flute := 1.0
			if root_flare > 1.05 and t < 0.22:
				flute = 1.0 + 0.18 * (1.0 - t / 0.22) * sin(ang * 4.0)
			var local_r := r_ring * flute * (1.0 + 0.05 * sin(ang * 3.0 + t * 8.0))
			var p := smooth[i] + (right * cos(ang) + fwd * sin(ang)) * local_r
			ring.append(p)
		rings.append(ring)
		v_coords.append(accum_len * 1.65)

	for i in range(n - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var v0 := v_coords[i]
		var v1 := v_coords[i + 1]
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var p00 := r0[s] as Vector3
			var p01 := r0[s + 1] as Vector3
			var p10 := r1[s] as Vector3
			var p11 := r1[s + 1] as Vector3

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p01)

	# Chiusura punta superiore (leggero offset lungo tangente per evitare triangoli degeneri con normale nulla su WebGL2)
	var tip_c := smooth[n - 1] + prev_tan * 0.004
	var last_r: Array = rings[n - 1]
	for s in range(segs):
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(tip_c)
		st.set_uv(Vector2(float(s + 1) / float(segs), 1.0))
		st.add_vertex(last_r[s + 1] as Vector3)
		st.set_uv(Vector2(float(s) / float(segs), 1.0))
		st.add_vertex(last_r[s] as Vector3)

	st.generate_normals()
	return st.commit()


static func add_tapered_branch(
	parent: Node3D,
	points: Array[Vector3],
	r_start: float,
	r_end: float,
	mat: Material = null,
	sides: int = 8,
	root_flare: float = 1.0,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = create_tapered_branch(points, r_start, r_end, sides, root_flare)
	mi.material_override = mat if mat != null else get_bark_material(false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if r_start < 0.04 and not MeshKit.is_desktop_forward_plus():
		mi.set_meta(&"no_outline", true)
	parent.add_child(mi)
	return mi


static func create_arched_leaf_card(width: float, length: float, arch_drop: float) -> ArrayMesh:
	var key := "card_%d_%d_%d" % [int(roundf(width * 100.0)), int(roundf(length * 100.0)), int(roundf(arch_drop * 100.0))]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	# Griglia 3x2 suddivisa: base ancorata a (0,0,0) (UV.y=0), punta a +Z (UV.y=1),
	# curvatura naturale verso il basso per gravita + lieve piega a V sulla nervatura centrale
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 3
	var cols := 2
	var verts: Array[Array] = []
	for r in range(rows + 1):
		var v := float(r) / float(rows)
		var z := v * length
		# Sale dolcemente dallo stelo poi ricade arcuata sotto la gravita
		var y_arch := sin(v * PI * 0.72) * (arch_drop * 0.28) - pow(v, 1.85) * arch_drop
		var row_pts: Array[Vector3] = []
		for c in range(cols + 1):
			var u := float(c) / float(cols)
			var x := (u - 0.5) * width
			# Piega a V lungo la nervatura centrale (dona volume da tutte le angolazioni)
			var v_fold := absf(u - 0.5) * width * 0.20 * sin(v * PI * 0.85)
			row_pts.append(Vector3(x, y_arch + v_fold, z))
		verts.append(row_pts)

	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			# UV.y = 0 alla base del rametto (y=256 in texture), UV.y = 1 in punta (y=0 in texture)
			# Nel shader vertex() UV.y=0 e' ancorato, quindi mappiamo texture V = 1.0 - v in modo coerente
			var p00 := verts[r][c] as Vector3
			var p01 := verts[r][c + 1] as Vector3
			var p10 := verts[r + 1][c] as Vector3
			var p11 := verts[r + 1][c + 1] as Vector3
			# Nota: la texture leaf_cluster / fern_frond ha la base in basso (tex_v = 1.0) e la punta in alto (tex_v = 0.0).
			# Per tenere UV.y = 0 alla base nel shader vertex(), invertiamo v solo nella costruzione? No:
			# usiamo uv_v = 1.0 - v e nel shader tip = smoothstep(0.06, 1.0, 1.0 - UV.y)?
			# Meglio ancora: disegniamo la texture con base a y=254 (UV.y=1.0) -> no! Nel shader
			# tip = smoothstep(0.06, 1.0, UV.y) si aspetta UV.y = 0 alla base e UV.y = 1 alla punta.
			# Quindi mappiamo correttamente: se invertiamo verticalmente le UV in modo che UV.y=0 sia in alto?
			# NO: controlliamo! In Image Godot y=0 e' top (UV.y=0), y=255 e' bottom (UV.y=1).
			# Nella nostra texture leaf_cluster_tex / fern_frond_tex: base e' y=252 (UV.y=1.0), punta e' y=34 (UV.y=0.0)!
			# Quindi per far combaciare base=stelo con UV.y=1.0, mettiamo base del card a UV.y=1.0 e punta a UV.y=0.0!
			var tv0 := 1.0 - v0
			var tv1 := 1.0 - v1

			st.set_uv(Vector2(u0, tv0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, tv0))
			st.add_vertex(p01)
			st.set_uv(Vector2(u1, tv1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, tv0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, tv1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, tv1))
			st.add_vertex(p10)

	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func populate_foliage_cluster(
	parent: Node3D,
	tip_pos: Vector3,
	direction: Vector3,
	count: int,
	palette: String = "future",
	scale_v: float = 1.0,
	seed_i: int = 0
) -> Node3D:
	var grp := Node3D.new()
	grp.position = tip_pos
	parent.add_child(grp)

	var dir := direction.normalized() if direction.length_squared() > 0.001 else Vector3.UP
	var mat_dark: Material = _get_foliage_mat("past_dark" if palette == "past" else "future_dark", "leaf", 0.028)
	var mat_light: Material = _get_foliage_mat("past_light" if palette == "past" else "future_light", "leaf", 0.036)
	var card_mesh := create_arched_leaf_card(0.36 * scale_v, 0.42 * scale_v, 0.14 * scale_v)

	var total := clampi(count, 4, 16)
	for i in range(total):
		var frac := float(i) / float(total)
		var is_outer := i >= total / 2
		var h1 := _hash1(seed_i * 31 + i * 7 + 3)
		var h2 := _hash1(seed_i * 17 + i * 13 + 9)
		var h3 := _hash1(seed_i * 23 + i * 19 + 5)

		var yaw := frac * TAU + (h1 - 0.5) * 0.72
		var pitch := lerpf(-0.48, 0.34, h2) + (0.14 if is_outer else -0.10)
		var roll := (h3 - 0.5) * 0.65
		var s := lerpf(0.76, 1.24, h1) * (1.06 if is_outer else 0.88)

		var mi := MeshInstance3D.new()
		mi.mesh = card_mesh
		mi.material_override = mat_light if is_outer else mat_dark
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var offset := dir * lerpf(-0.04, 0.09, h2) * scale_v + Vector3(cos(yaw), (h3 - 0.5) * 0.5, sin(yaw)) * (0.045 * scale_v)
		mi.position = offset
		mi.rotation = Vector3(pitch, yaw, roll)
		mi.scale = Vector3(s, s, s)
		grp.add_child(mi)
	return grp


static func _create_mushroom_cap_mesh(radius: float, height: float, wavy: float, seed_i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 14
	var grid: Array[Array] = []
	for r in range(rings + 1):
		var rv := float(r) / float(rings) # 0 = apice, 1 = orlo
		var ring_pts: Array[Vector3] = []
		for s in range(segs + 1):
			var su := float(s) / float(segs)
			var ang := su * TAU
			# Profilo a campana/ombrello organico con bordo lievemente ondulato (mai sfera liscia!)
			var rim_wave := 1.0 + wavy * pow(rv, 1.6) * (0.16 * sin(ang * 3.0 + float(seed_i)) + 0.09 * cos(ang * 5.0 - float(seed_i) * 0.7))
			var rad := maxf(0.002, radius * sin(rv * PI * 0.54) * rim_wave)
			var y_bell := height * cos(rv * PI * 0.52)
			var y_lip := height * 0.14 * pow(rv, 2.4) * sin(ang * 4.0 + float(seed_i) * 1.3)
			ring_pts.append(Vector3(cos(ang) * rad, y_bell + y_lip, sin(ang) * rad))
		grid.append(ring_pts)

	for r in range(rings):
		var v0 := float(r) / float(rings)
		var v1 := float(r + 1) / float(rings)
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var p00 := grid[r][s] as Vector3
			var p01 := grid[r][s + 1] as Vector3
			var p10 := grid[r + 1][s] as Vector3
			var p11 := grid[r + 1][s + 1] as Vector3

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(p01)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(p10)

	st.generate_normals()
	return st.commit()


static func _create_mushroom_gill_mesh(radius: float, height: float, wavy: float, seed_i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var center := Vector3(0.0, height * 0.18, 0.0)
	var rim: Array[Vector3] = []
	for s in range(segs + 1):
		var ang := (float(s) / float(segs)) * TAU
		var rim_wave := 1.0 + wavy * (0.16 * sin(ang * 3.0 + float(seed_i)) + 0.09 * cos(ang * 5.0 - float(seed_i) * 0.7))
		var rad := radius * 0.96 * rim_wave
		var y_lip := height * 0.02 + height * 0.12 * sin(ang * 4.0 + float(seed_i) * 1.3)
		rim.append(Vector3(cos(ang) * rad, y_lip, sin(ang) * rad))

	for s in range(segs):
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(center)
		st.set_uv(Vector2(float(s) / float(segs), 1.0))
		st.add_vertex(rim[s])
		st.set_uv(Vector2(float(s + 1) / float(segs), 1.0))
		st.add_vertex(rim[s + 1])

	st.generate_normals()
	return st.commit()


static func create_mushroom_cluster(
	parent: Node3D,
	pos: Vector3,
	scale_v: float = 1.0,
	with_light: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Letto di muschio vellutato irregolare alla base
	create_moss_patch(root, Vector3(0.0, 0.012, 0.0), Vector3.ZERO, Vector2(0.42 * scale_v, 0.36 * scale_v), true)

	var cap_mat := _get_mushroom_cap_mat()
	var gill_mat := _get_mushroom_gill_mat()
	var stem_mat := _get_mushroom_stem_mat()

	# 4 funghi asimmetrici con gambi curvi affusolati e cappelli a campana ondulata
	var specs: Array[Dictionary] = [
		{"off": Vector3(-0.07, 0.0, -0.04), "lean": Vector3(-0.05, 0.0, -0.03), "h": 0.21, "r": 0.095, "ch": 0.068},
		{"off": Vector3(0.08,  0.0, -0.03), "lean": Vector3(0.06,  0.0,  0.02), "h": 0.16, "r": 0.076, "ch": 0.054},
		{"off": Vector3(-0.01, 0.0,  0.08), "lean": Vector3(-0.02, 0.0,  0.05), "h": 0.125, "r": 0.060, "ch": 0.044},
		{"off": Vector3(0.12,  0.0,  0.07), "lean": Vector3(0.04,  0.0,  0.04), "h": 0.092, "r": 0.044, "ch": 0.034},
	]
	for i in range(specs.size()):
		var sd := specs[i]
		var off := (sd["off"] as Vector3) * scale_v
		var lean := (sd["lean"] as Vector3) * scale_v
		var h := float(sd["h"]) * scale_v
		var r := float(sd["r"]) * scale_v
		var ch := float(sd["ch"]) * scale_v

		var p0 := off
		var p1 := off + lean * 0.45 + Vector3(0.0, h * 0.45, 0.0)
		var p2 := off + lean + Vector3(0.0, h, 0.0)
		var stem_pts: Array[Vector3] = [p0, p1, p2]
		add_tapered_branch(root, stem_pts, r * 0.26, r * 0.15, stem_mat, 7, 1.35, false)

		var cap_grp := Node3D.new()
		cap_grp.position = p2 - Vector3(0.0, ch * 0.22, 0.0)
		cap_grp.rotation = Vector3(lean.z * 2.2, float(i) * 1.45, -lean.x * 2.2)
		root.add_child(cap_grp)

		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = _create_mushroom_cap_mesh(r, ch, 1.0, i * 7 + int(pos.x * 10.0))
		cap_mi.material_override = cap_mat
		cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap_grp.add_child(cap_mi)

		var gill_mi := MeshInstance3D.new()
		gill_mi.mesh = _create_mushroom_gill_mesh(r, ch, 1.0, i * 7 + int(pos.x * 10.0))
		gill_mi.material_override = gill_mat
		gill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap_grp.add_child(gill_mi)

	if with_light:
		var glow := OmniLight3D.new()
		glow.position = Vector3(0.0, 0.22 * scale_v, 0.0)
		glow.light_color = Color(0.24, 0.72, 0.62)
		glow.light_energy = 0.40
		glow.light_specular = 0.0
		glow.omni_range = 2.1 * maxf(0.85, scale_v)
		glow.omni_attenuation = 1.75
		glow.shadow_enabled = false
		root.add_child(glow)
	return root


static func _create_shelf_polypore_mesh(width: float, depth: float, thickness: float, is_underside: bool, seed_i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var segs := 14
	var grid: Array[Array] = []
	for r in range(rings + 1):
		var rv := float(r) / float(rings)
		var ring_pts: Array[Vector3] = []
		for s in range(segs + 1):
			var su := float(s) / float(segs)
			# Ventaglio semicircolare (-PI*0.60 .. +PI*0.60) con orlo lobato ondulato
			var ang := lerpf(-PI * 0.62, PI * 0.62, su)
			var lobe := 1.0 + pow(rv, 1.3) * (0.14 * sin(ang * 4.0 + float(seed_i)) + 0.08 * cos(ang * 7.0 - float(seed_i)))
			var rx := sin(ang) * (width * 0.54) * rv * lobe
			var rz := (cos(ang) * depth * 0.68 - depth * 0.14) * rv * lobe
			var y: float
			if not is_underside:
				# Dorso piatto-convesso leggermente zigrinato a gradini concentrici (ideale come mensola di salto)
				var step_ring := sin(rv * PI * 5.0) * thickness * 0.06 * rv
				y = thickness * 0.42 * (1.0 - pow(rv, 2.2)) + step_ring
			else:
				# Ventre arrotondato verso il tronco d'attacco
				y = -thickness * 0.62 * (1.0 - pow(rv, 1.65)) - thickness * 0.05
			ring_pts.append(Vector3(rx, y, rz))
		grid.append(ring_pts)

	for r in range(rings):
		var v0 := float(r) / float(rings)
		var v1 := float(r + 1) / float(rings)
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var p00 := grid[r][s] as Vector3
			var p01 := grid[r][s + 1] as Vector3
			var p10 := grid[r + 1][s] as Vector3
			var p11 := grid[r + 1][s + 1] as Vector3
			if not is_underside:
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(p01)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(p10)
			else:
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(p01)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)

	st.generate_normals()
	return st.commit()


static func create_bracket_fungus_platform(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	width: float,
	depth: float,
	thickness: float
) -> Node3D:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation.y = rot_y
	parent.add_child(grp)

	var top_mat := _get_bracket_top_mat()
	var gill_mat := _get_bracket_gill_mat()
	var seed_i := int(roundf((pos.x * 13.0 + pos.y * 19.0 + pos.z * 7.0)))

	# Mensola principale + 2 lobi secondari stratificati (poliporo reale da corteccia)
	var layers: Array[Dictionary] = [
		{"off": Vector3(0.0, 0.0, 0.0), "yaw": 0.0, "w": width, "d": depth, "t": thickness},
		{"off": Vector3(-width * 0.24, -thickness * 0.52, -depth * 0.04), "yaw": -0.36, "w": width * 0.68, "d": depth * 0.72, "t": thickness * 0.78},
		{"off": Vector3(width * 0.22, -thickness * 0.36, depth * 0.04), "yaw": 0.32, "w": width * 0.62, "d": depth * 0.68, "t": thickness * 0.74},
	]
	for i in range(layers.size()):
		var ld := layers[i]
		var sub := Node3D.new()
		sub.position = ld["off"] as Vector3
		sub.rotation.y = float(ld["yaw"])
		grp.add_child(sub)

		var lw := float(ld["w"])
		var ld_v := float(ld["d"])
		var lt := float(ld["t"])

		var top_mi := MeshInstance3D.new()
		top_mi.mesh = _create_shelf_polypore_mesh(lw, ld_v, lt, false, seed_i + i * 5)
		top_mi.material_override = top_mat
		top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sub.add_child(top_mi)

		var bot_mi := MeshInstance3D.new()
		bot_mi.mesh = _create_shelf_polypore_mesh(lw * 0.98, ld_v * 0.98, lt, true, seed_i + i * 5)
		bot_mi.material_override = gill_mat
		bot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sub.add_child(bot_mi)

	# Piccolo ciuffo di muschio vellutato sul dorso d'attacco
	create_moss_patch(grp, Vector3(0.0, thickness * 0.34, -depth * 0.08), Vector3(0.0, 0.4, 0.0), Vector2(width * 0.56, depth * 0.44), true)
	return grp


static func create_moss_patch(
	parent: Node3D,
	pos: Vector3,
	rot: Vector3,
	size: Vector2,
	is_future: bool = true
) -> MeshInstance3D:
	var key := "moss_quad_%d_%d" % [int(roundf(size.x * 100.0)), int(roundf(size.y * 100.0))]
	var mesh: ArrayMesh
	if _mesh_cache.has(key):
		mesh = _mesh_cache[key] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 2
		var nz := 2
		var pts: Array[Array] = []
		for iz in range(nz + 1):
			var v := float(iz) / float(nz)
			var row: Array[Vector3] = []
			for ix in range(nx + 1):
				var u := float(ix) / float(nx)
				var x := (u - 0.5) * size.x
				var z := (v - 0.5) * size.y
				# Leggera bombatura vellutata al centro
				var bump := sin(u * PI) * sin(v * PI) * minf(size.x, size.y) * 0.09
				row.append(Vector3(x, bump, z))
			pts.append(row)
		for iz in range(nz):
			for ix in range(nx):
				var u0 := float(ix) / float(nx)
				var u1 := float(ix + 1) / float(nx)
				var v0 := float(iz) / float(nz)
				var v1 := float(iz + 1) / float(nz)
				var p00 := pts[iz][ix] as Vector3
				var p01 := pts[iz][ix + 1] as Vector3
				var p10 := pts[iz + 1][ix] as Vector3
				var p11 := pts[iz + 1][ix + 1] as Vector3
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(p01)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(p10)
		st.generate_normals()
		mesh = st.commit()
		_mesh_cache[key] = mesh

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _get_foliage_mat("future_dark" if is_future else "past_dark", "moss", 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func create_fern_cluster(
	parent: Node3D,
	pos: Vector3,
	scale_v: float = 1.0,
	seed_i: int = 0
) -> Node3D:
	var grp := Node3D.new()
	grp.position = pos
	parent.add_child(grp)

	create_moss_patch(grp, Vector3(0.0, 0.012, 0.0), Vector3.ZERO, Vector2(0.46 * scale_v, 0.44 * scale_v), true)

	var mat_outer := _get_foliage_mat("future_dark", "fern", 0.036)
	var mat_inner := _get_foliage_mat("future_light", "fern", 0.042)
	var outer_mesh := create_arched_leaf_card(0.28 * scale_v, 0.62 * scale_v, 0.24 * scale_v)
	var inner_mesh := create_arched_leaf_card(0.22 * scale_v, 0.46 * scale_v, 0.14 * scale_v)

	# Anello esterno: 7 fronde ampie e ricadenti
	for i in range(7):
		var h1 := _hash1(seed_i * 19 + i * 11 + 5)
		var h2 := _hash1(seed_i * 29 + i * 7 + 2)
		var yaw := (float(i) / 7.0) * TAU + (h1 - 0.5) * 0.35
		var mi := MeshInstance3D.new()
		mi.mesh = outer_mesh
		mi.material_override = mat_outer
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(yaw) * 0.03 * scale_v, 0.02, sin(yaw) * 0.03 * scale_v)
		mi.rotation = Vector3(lerpf(-0.46, -0.24, h2), yaw, (h1 - 0.5) * 0.22)
		var s := lerpf(0.86, 1.16, h2)
		mi.scale = Vector3(s, s, s)
		grp.add_child(mi)

	# Anello interno: 4 fronde piu erette e giovani
	for j in range(4):
		var h3 := _hash1(seed_i * 37 + j * 13 + 11)
		var yaw := (float(j) / 4.0) * TAU + 0.42 + (h3 - 0.5) * 0.35
		var mi := MeshInstance3D.new()
		mi.mesh = inner_mesh
		mi.material_override = mat_inner
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0.0, 0.03, 0.0)
		mi.rotation = Vector3(lerpf(-0.92, -0.66, h3), yaw, (h3 - 0.5) * 0.18)
		grp.add_child(mi)
	return grp


static func create_ivy_tendril(
	parent: Node3D,
	points: Array[Vector3],
	r_start: float,
	r_end: float,
	leaf_count: int = 6,
	palette: String = "future",
	seed_i: int = 0
) -> Node3D:
	var grp := Node3D.new()
	parent.add_child(grp)

	add_tapered_branch(grp, points, r_start, r_end, get_bark_material(true), 6, 1.0, false)
	var smooth := _sample_catmull_rom(points, 3)
	var n := smooth.size()
	if n < 2:
		return grp

	var mat_d := _get_foliage_mat("past_dark" if palette == "past" else "future_dark", "leaf", 0.038)
	var mat_l := _get_foliage_mat("past_light" if palette == "past" else "future_light", "leaf", 0.044)
	var card := create_arched_leaf_card(0.24, 0.28, 0.09)

	var xfs_l: Array[Transform3D] = []
	var xfs_d: Array[Transform3D] = []
	for i in range(leaf_count):
		var frac := lerpf(0.14, 0.96, float(i) / maxf(1.0, float(leaf_count - 1)))
		var idx := clampi(int(frac * float(n - 1)), 0, n - 2)
		var pt := smooth[idx]
		var tan_v := (smooth[idx + 1] - smooth[idx]).normalized()
		var side := 1.0 if (i % 2 == 0) else -1.0
		var h := _hash1(seed_i * 17 + i * 23 + 3)

		var base_yaw := atan2(tan_v.x, tan_v.z) + side * lerpf(0.65, 1.35, h)
		var rot := Vector3(lerpf(-0.22, 0.42, h), base_yaw, side * 0.25)
		var sc := lerpf(0.74, 1.15, h)
		var xf := Transform3D(Basis.from_euler(rot).scaled(Vector3(sc, sc, sc)), pt)
		if i % 2 == 0:
			xfs_l.append(xf)
		else:
			xfs_d.append(xf)

	var tendril_aabb := AABB(Vector3(-4.0, -4.0, -4.0), Vector3(8.0, 8.0, 8.0))
	if not xfs_l.is_empty():
		var mm_l := MultiMesh.new()
		mm_l.transform_format = MultiMesh.TRANSFORM_3D
		mm_l.mesh = card
		mm_l.instance_count = xfs_l.size()
		mm_l.custom_aabb = tendril_aabb
		for li in range(xfs_l.size()):
			mm_l.set_instance_transform(li, xfs_l[li])
		var mmi_l := MultiMeshInstance3D.new()
		mmi_l.multimesh = mm_l
		mmi_l.material_override = mat_l
		mmi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_l.set_meta(&"no_outline", true)
		grp.add_child(mmi_l)
	if not xfs_d.is_empty():
		var mm_d := MultiMesh.new()
		mm_d.transform_format = MultiMesh.TRANSFORM_3D
		mm_d.mesh = card
		mm_d.instance_count = xfs_d.size()
		mm_d.custom_aabb = tendril_aabb
		for di in range(xfs_d.size()):
			mm_d.set_instance_transform(di, xfs_d[di])
		var mmi_d := MultiMeshInstance3D.new()
		mmi_d.multimesh = mm_d
		mmi_d.material_override = mat_d
		mmi_d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_d.set_meta(&"no_outline", true)
		grp.add_child(mmi_d)
	return grp


static func create_fallen_leaves(
	parent: Node3D,
	center: Vector3,
	count: int,
	radius: float,
	palette: String = "dry",
	seed_i: int = 0
) -> void:
	if count <= 0:
		return
	var card := create_arched_leaf_card(0.16, 0.20, 0.03)
	var mat := _get_foliage_mat(palette, "leaf", 0.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = card
	mm.instance_count = count
	var pad: float = radius + 0.45
	mm.custom_aabb = AABB(center - Vector3(pad, 0.25, pad), Vector3(pad * 2.0, 0.65, pad * 2.0))
	for i in range(count):
		var h1 := _hash1(seed_i * 29 + i * 11 + 1)
		var h2 := _hash1(seed_i * 17 + i * 19 + 7)
		var h3 := _hash1(seed_i * 41 + i * 7 + 5)
		var ang := (float(i) / maxf(1.0, float(count))) * TAU + h1 * 0.85
		var dist := lerpf(radius * 0.35, radius, h2)
		var pos := center + Vector3(cos(ang) * dist, 0.012 + h3 * 0.008, sin(ang) * dist)
		var rot := Vector3(lerpf(-0.08, 0.14, h3), ang + h1 * 2.4, lerpf(-0.14, 0.14, h2))
		var sc := lerpf(0.72, 1.15, h1)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(rot).scaled(Vector3(sc, sc, sc)), pos))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta(&"no_outline", true)
	parent.add_child(mmi)


static func _create_terracotta_pot_mesh(base_r: float, top_r: float, height: float) -> ArrayMesh:
	var key := "pot_%d_%d_%d" % [int(roundf(base_r * 100.0)), int(roundf(top_r * 100.0)), int(roundf(height * 100.0))]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	# Profilo tornito a mano: base solida, pancia terracotta, labbro sporgente arrotondato, cavita interna
	var profile: Array[Vector2] = [
		Vector2(base_r * 0.96, 0.0),
		Vector2(base_r, 0.03 * height),
		Vector2(lerpf(base_r, top_r, 0.45) * 1.04, 0.45 * height),
		Vector2(top_r * 0.98, 0.84 * height),
		Vector2(top_r * 1.08, 0.88 * height),
		Vector2(top_r * 1.09, 0.98 * height),
		Vector2(top_r * 1.00, height),
		Vector2(top_r * 0.88, 0.96 * height),
		Vector2(top_r * 0.85, 0.82 * height),
	]
	var segs := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile.size() - 1):
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var v0 := float(i) / float(profile.size() - 1)
		var v1 := float(i + 1) / float(profile.size() - 1)
		for s in range(segs):
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var q00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var q01 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var q10 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var q11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			st.set_uv(Vector2(u0, v0))
			st.add_vertex(q00)
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(q10)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(q11)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(q00)
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(q11)
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(q01)
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func _create_soil_mound_mesh(radius: float, mound_h: float) -> ArrayMesh:
	var key := "soil_%d_%d" % [int(roundf(radius * 100.0)), int(roundf(mound_h * 100.0))]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 12
	var rings := 3
	var grid: Array[Array] = []
	for r in range(rings + 1):
		var rv := float(r) / float(rings)
		var row: Array[Vector3] = []
		for s in range(segs + 1):
			var ang := (float(s) / float(segs)) * TAU
			var lum := 1.0 + 0.08 * sin(ang * 4.0 + rv * 5.0)
			var rad := radius * rv
			var y := mound_h * (1.0 - rv * rv) * lum
			row.append(Vector3(cos(ang) * rad, y, sin(ang) * rad))
		grid.append(row)
	for r in range(rings):
		for s in range(segs):
			var p00 := grid[r][s] as Vector3
			var p01 := grid[r][s + 1] as Vector3
			var p10 := grid[r + 1][s] as Vector3
			var p11 := grid[r + 1][s + 1] as Vector3
			st.set_uv(Vector2(float(s) / float(segs), float(r) / float(rings)))
			st.add_vertex(p00)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r) / float(rings)))
			st.add_vertex(p01)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r + 1) / float(rings)))
			st.add_vertex(p11)

			st.set_uv(Vector2(float(s) / float(segs), float(r) / float(rings)))
			st.add_vertex(p00)
			st.set_uv(Vector2(float(s + 1) / float(segs), float(r + 1) / float(rings)))
			st.add_vertex(p11)
			st.set_uv(Vector2(float(s) / float(segs), float(r + 1) / float(rings)))
			st.add_vertex(p10)
	st.generate_normals()
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


static func create_potted_plant(
	parent: Node3D,
	pos: Vector3,
	scale_v: float = 1.0,
	is_future: bool = false,
	ageable_list: Array[Dictionary] = [],
	seed_i: int = 0
) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var pot_h := 0.42 * scale_v
	var base_r := 0.17 * scale_v
	var top_r := 0.25 * scale_v

	# Vaso in terracotta scolpita + terriccio scuro modellato
	var pot_col := Color(0.36, 0.28, 0.24) if is_future else Color(0.54, 0.29, 0.18)
	var pot_mat := MeshKit.mat(pot_col, 0.90)
	if not is_future and ageable_list.size() >= 0:
		pot_mat = MeshKit.register_ageable(ageable_list, pot_mat)
	var pot_mi := MeshInstance3D.new()
	pot_mi.mesh = _create_terracotta_pot_mesh(base_r, top_r, pot_h)
	pot_mi.material_override = pot_mat
	root.add_child(pot_mi)

	var soil_mat := MeshKit.mat(Color(0.11, 0.085, 0.068) if not is_future else Color(0.09, 0.10, 0.09), 0.97)
	var soil_mi := MeshInstance3D.new()
	soil_mi.mesh = _create_soil_mound_mesh(top_r * 0.86, 0.045 * scale_v)
	soil_mi.position = Vector3(0.0, pot_h * 0.86, 0.0)
	soil_mi.material_override = soil_mat
	soil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(soil_mi)

	var soil_top := Vector3(0.0, pot_h * 0.90, 0.0)
	if not is_future:
		# 1956: Pianta rigogliosa da salotto — corona inferiore di fronde arcuate + 3 rami legnosi con chioma calda
		var frond_mesh := create_arched_leaf_card(0.24 * scale_v, 0.56 * scale_v, 0.22 * scale_v)
		var frond_d := _get_foliage_mat("past_dark", "fern", 0.022)
		var frond_l := _get_foliage_mat("past_light", "fern", 0.026)
		for i in range(8):
			var h := _hash1(seed_i * 19 + i * 7 + 1)
			var yaw := (float(i) / 8.0) * TAU + h * 0.35
			var mi := MeshInstance3D.new()
			mi.mesh = frond_mesh
			mi.material_override = frond_l if (i % 2 == 0) else frond_d
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = soil_top + Vector3(cos(yaw) * 0.04 * scale_v, 0.01, sin(yaw) * 0.04 * scale_v)
			mi.rotation = Vector3(lerpf(-0.56, -0.24, h), yaw, (h - 0.5) * 0.22)
			var sc := lerpf(0.84, 1.14, h)
			mi.scale = Vector3(sc, sc, sc)
			root.add_child(mi)

		# 3 fusti legnosi ricurvi con chiome dense di foglie ovali/ficus calde
		var stem_defs: Array[Dictionary] = [
			{"dir": Vector3(0.06, 1.0, 0.04), "h": 0.68, "c": 8},
			{"dir": Vector3(-0.22, 0.88, -0.14), "h": 0.52, "c": 6},
			{"dir": Vector3(0.18, 0.86, -0.18), "h": 0.48, "c": 6},
		]
		var bark_m := get_bark_material(false)
		for si in range(stem_defs.size()):
			var sd := stem_defs[si]
			var d := (sd["dir"] as Vector3).normalized()
			var sh := float(sd["h"]) * scale_v
			var p0 := soil_top
			var p1 := soil_top + d * (sh * 0.52) + Vector3(0.03 * float(si - 1), 0.0, 0.02) * scale_v
			var p2 := soil_top + d * sh
			var stem_pts: Array[Vector3] = [p0, p1, p2]
			add_tapered_branch(root, stem_pts, 0.024 * scale_v, 0.008 * scale_v, bark_m, 6, 1.2, false)
			populate_foliage_cluster(root, p2, d, int(sd["c"]), "past", 0.78 * scale_v, seed_i + si * 13 + 7)
	else:
		# 2056: Pianta inselvatichita/appassita — muschio sul bordo del vaso, fronde rade salvia-ardesia, rami piegati e foglie cadute
		create_moss_patch(root, Vector3(0.0, pot_h * 0.94, 0.0), Vector3(0.08, 0.4, 0.06), Vector2(top_r * 2.15, top_r * 2.05), true)
		create_moss_patch(root, Vector3(top_r * 0.88, pot_h * 0.74, 0.04), Vector3(0.0, 0.0, -1.15), Vector2(0.20 * scale_v, 0.24 * scale_v), true)

		var frond_mesh := create_arched_leaf_card(0.20 * scale_v, 0.48 * scale_v, 0.28 * scale_v)
		var frond_aged := _get_foliage_mat("future_aged", "fern", 0.024)
		for i in range(4):
			var h := _hash1(seed_i * 23 + i * 11 + 4)
			var yaw := (float(i) / 4.0) * TAU + h * 0.6
			var mi := MeshInstance3D.new()
			mi.mesh = frond_mesh
			mi.material_override = frond_aged
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = soil_top
			mi.rotation = Vector3(lerpf(-0.18, 0.14, h), yaw, (h - 0.5) * 0.35)
			root.add_child(mi)

		# 2 rami contorti con pochi ciuffi superstiti di foglie salvia-ardesia
		var bark_m := get_bark_material(true)
		var p_a: Array[Vector3] = [soil_top, soil_top + Vector3(-0.08, 0.34, 0.05) * scale_v, soil_top + Vector3(-0.22, 0.56, 0.12) * scale_v]
		var p_b: Array[Vector3] = [soil_top, soil_top + Vector3(0.10, 0.26, -0.06) * scale_v, soil_top + Vector3(0.26, 0.40, -0.14) * scale_v]
		add_tapered_branch(root, p_a, 0.026 * scale_v, 0.008 * scale_v, bark_m, 6, 1.25, false)
		add_tapered_branch(root, p_b, 0.022 * scale_v, 0.007 * scale_v, bark_m, 6, 1.15, false)
		populate_foliage_cluster(root, p_a[2], Vector3(-0.4, 0.6, 0.2), 5, "future", 0.58 * scale_v, seed_i + 41)
		populate_foliage_cluster(root, p_b[2], Vector3(0.5, 0.4, -0.3), 4, "future", 0.52 * scale_v, seed_i + 67)

		# Foglie secche cadute attorno alla base del vaso
		create_fallen_leaves(root, Vector3.ZERO, 6, 0.52 * scale_v, "dry", seed_i + 91)

	return root
