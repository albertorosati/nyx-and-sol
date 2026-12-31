class_name ProcTextures
extends RefCounted

## Generatore procedurale di ImageTexture opache e ricche per Nyx & Sol (palette matura anni '50 / 2056).
## Compatibile 100% con Godot 4.3 Compatibility (WebGL2).

static var _cache: Dictionary = {}
static var _src_img_cache: Dictionary = {}
static var _pbr_miss_cache: Dictionary = {}


static func _cached(key: String, builder: Callable) -> ImageTexture:
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var tex: ImageTexture = builder.call()
	_cache[key] = tex
	return tex


static func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ ((x + 17) * 1274126177)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# Drop-in PBR override architecture: carica automaticamente res://assets/textures/pbr/<slot>_<channel>.(jpg|png)
# 10 set CC0 ufficiali: parquet, brick_fireplace, wood_walnut, wood_aged, plaster_wall,
# kitchen_tiles, fabric_velvet, fabric_linen, rug_woven, stone_sink (canali: albedo, normal, roughness).
const PBR_OVERRIDE_DIR := "res://assets/textures/pbr/"

static func try_load_pbr(slot_name: String, channel: String = "albedo") -> Texture2D:
	var key := "pbr_ov_%s_%s" % [slot_name, channel]
	if _cache.has(key):
		return _cache[key] as Texture2D
	if _pbr_miss_cache.has(key):
		return null
	for ext in ["jpg", "png"]:
		var path := "%s%s_%s.%s" % [PBR_OVERRIDE_DIR, slot_name, channel, ext]
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				_cache[key] = tex
				return tex
	_pbr_miss_cache[key] = true
	return null


static func _load_pbr_source_image(slot_name: String, channel: String = "albedo", target_sz: int = 256) -> Image:
	var key := "pbr_src_%s_%s_%d" % [slot_name, channel, target_sz]
	if _src_img_cache.has(key):
		return _src_img_cache[key] as Image
	var tex: Texture2D = try_load_pbr(slot_name, channel)
	if tex == null:
		return null
	var src: Image = tex.get_image()
	if src == null or src.is_empty():
		return null
	var img: Image = src.duplicate() as Image
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if target_sz > 0 and (img.get_width() != target_sz or img.get_height() != target_sz):
		img.resize(target_sz, target_sz, Image.INTERPOLATE_BILINEAR)
	_src_img_cache[key] = img
	return img


static func apply_pbr_slot(
	mat: StandardMaterial3D,
	slot_name: String,
	fallback_albedo: Texture2D = null,
	fallback_normal: Texture2D = null,
	fallback_rough: Texture2D = null,
	normal_scale: float = 0.65
) -> void:
	if mat == null:
		return
	var alb: Texture2D = try_load_pbr(slot_name, "albedo")
	mat.albedo_texture = alb if alb != null else fallback_albedo
	var nor: Texture2D = try_load_pbr(slot_name, "normal")
	var chosen_nor: Texture2D = nor if nor != null else fallback_normal
	if chosen_nor != null:
		mat.normal_enabled = true
		mat.normal_texture = chosen_nor
		mat.normal_scale = normal_scale
	var rgh: Texture2D = try_load_pbr(slot_name, "roughness")
	var chosen_rgh: Texture2D = rgh if rgh != null else fallback_rough
	if chosen_rgh != null:
		mat.roughness_texture = chosen_rgh
		mat.roughness = 1.0


static func polyhaven_pbr_mat(
	tex_id: String,
	tint: Color = Color.WHITE,
	roughness: float = 0.88,
	uv_scale: Vector3 = Vector3.ONE,
	normal_scale: float = 0.85,
	fallback_tex: Texture2D = null
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = roughness
	m.uv1_scale = uv_scale
	var base_dir := "res://assets/textures/polyhaven/%s" % tex_id
	var albedo_path := "%s/albedo.jpg" % base_dir
	if ResourceLoader.exists(albedo_path):
		m.albedo_texture = load(albedo_path) as Texture2D
		var nor_path := "%s/normal.jpg" % base_dir
		if ResourceLoader.exists(nor_path):
			m.normal_enabled = true
			m.normal_texture = load(nor_path) as Texture2D
			m.normal_scale = normal_scale
		var rough_path := "%s/roughness.jpg" % base_dir
		if ResourceLoader.exists(rough_path):
			m.roughness_texture = load(rough_path) as Texture2D
			m.roughness = 1.0
	elif fallback_tex != null:
		m.albedo_texture = fallback_tex
	return m


static func parquet() -> Texture2D:
	var pbr_p: Texture2D = try_load_pbr("parquet", "albedo")
	if pbr_p != null:
		return pbr_p
	return _cached("parquet_narrow_satin_v6", func() -> ImageTexture:
		var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
		# 8 file ordinate di listoni stretti (64px) con venatura diritta sobria e fughe morbide
		var row_offsets: Array[int] = [0, 128, 256, 384, 96, 320, 192, 416]
		for y in range(512):
			var row: int = y / 64
			var ly: int = y % 64
			var off: int = row_offsets[row % 8]
			for x in range(512):
				var sx: int = (x + off) % 512
				var col_idx: int = sx / 256
				var lx: int = sx % 256
				var seam_y := ly == 0 or ly == 63
				var seam_x := lx == 0 or lx == 255
				var bevel_hi := (ly == 1 or lx == 1) and not (seam_x or seam_y)
				var bevel_lo := (ly == 62 or lx == 254) and not (seam_x or seam_y)
				var plank_seed := _hash2(col_idx + 17, row * 7 + 11)
				var hue_seed := _hash2(col_idx * 5 + 3, row * 13 + 29)
				var drift := sin(float(sx) * 0.012 + plank_seed * 9.0) * 0.85
				var grain_main := sin((float(ly) + drift) * 0.42 + plank_seed * 6.0) * 0.018
				var grain_fine := sin((float(ly) + drift * 0.5) * 1.15 + hue_seed * 5.0) * 0.008
				var fine_n := (_hash2(x, y) - 0.5) * 0.010
				var shade := 0.82 + plank_seed * 0.30
				var warmth := (hue_seed - 0.5) * 0.032
				var r := clampf((0.405 + grain_main + grain_fine + fine_n + warmth) * shade, 0.22, 0.58)
				var g := clampf((0.275 + grain_main * 0.78 + grain_fine * 0.72 + fine_n + warmth * 0.4) * shade, 0.145, 0.41)
				var b := clampf((0.175 + grain_main * 0.56 + grain_fine * 0.52 + fine_n - warmth * 0.25) * shade, 0.090, 0.27)
				var col := Color(r, g, b)
				if bevel_hi:
					col = col.lightened(0.05)
				elif bevel_lo:
					col = col.darkened(0.08)
				if seam_x or seam_y:
					col = Color(0.11, 0.072, 0.048)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wood_walnut_albedo() -> Texture2D:
	var pbr_w: Texture2D = try_load_pbr("wood_walnut", "albedo")
	if pbr_w != null:
		return pbr_w
	return wood_grain(Color(0.40, 0.27, 0.19), Color(0.24, 0.16, 0.11))


static func wood_walnut_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("wood_walnut", "normal")
	if pbr_n != null:
		return pbr_n
	return parquet_normal()


static func wood_walnut_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("wood_walnut", "roughness")
	if pbr_r != null:
		return pbr_r
	return wood_wear_roughness()


static func wood_aged_albedo() -> Texture2D:
	var pbr_w: Texture2D = try_load_pbr("wood_aged", "albedo")
	if pbr_w != null:
		return pbr_w
	return wood_grain(Color(0.32, 0.24, 0.18), Color(0.18, 0.13, 0.10))


static func wood_aged_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("wood_aged", "normal")
	if pbr_n != null:
		return pbr_n
	return wood_walnut_normal()


static func wood_aged_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("wood_aged", "roughness")
	if pbr_r != null:
		return pbr_r
	return wood_wear_roughness()


static func wood_grain(base: Color, dark: Color) -> Texture2D:
	var key := "wood_pbr_v2_%s_%s" % [base.to_html(false), dark.to_html(false)]
	return _cached(key, func() -> ImageTexture:
		var src_img: Image = _load_pbr_source_image("wood_walnut", "albedo", 256)
		if src_img != null:
			var sz: int = src_img.get_width()
			var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
			for y in range(sz):
				for x in range(sz):
					var sc: Color = src_img.get_pixel(x, y)
					var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
					# Rimappa la gamma reale dei pori di dark_wood (lum ~0.07..0.42) tra dark e base
					var t: float = clampf((lum - 0.08) / 0.30, 0.0, 1.0)
					var mapped: Color = dark.lerp(base, t)
					# Preserva la micro-variazione calda/fredda della venatura reale
					var warm_delta: float = (sc.r - sc.b) * 0.16 - 0.015
					img.set_pixel(x, y, Color(
						clampf(mapped.r + warm_delta * 0.5, 0.02, 0.88),
						clampf(mapped.g + warm_delta * 0.2, 0.02, 0.88),
						clampf(mapped.b - warm_delta * 0.2, 0.02, 0.88),
						1.0
					))
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
		var img_fb := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var wave := 0.5 + 0.5 * sin(float(y) * 0.32 + sin(float(x) * 0.09) * 2.2)
				var n := (_hash2(x, y) - 0.5) * 0.12
				var t := clampf(wave * 0.65 + n, 0.0, 1.0)
				img_fb.set_pixel(x, y, dark.lerp(base, t))
		img_fb.generate_mipmaps()
		return ImageTexture.create_from_image(img_fb)
	)


static func wood_aged_grain(base: Color, dark: Color) -> Texture2D:
	var key := "wood_aged_pbr_v1_%s_%s" % [base.to_html(false), dark.to_html(false)]
	return _cached(key, func() -> ImageTexture:
		var src_img: Image = _load_pbr_source_image("wood_aged", "albedo", 256)
		if src_img != null:
			var sz: int = src_img.get_width()
			var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
			for y in range(sz):
				for x in range(sz):
					var sc: Color = src_img.get_pixel(x, y)
					var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
					var t: float = clampf((lum - 0.10) / 0.42, 0.0, 1.0)
					var mapped: Color = dark.lerp(base, t)
					img.set_pixel(x, y, Color(
						clampf(mapped.r, 0.02, 0.85),
						clampf(mapped.g, 0.02, 0.85),
						clampf(mapped.b, 0.02, 0.85),
						1.0
					))
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
		return wood_grain(base, dark) as ImageTexture
	)


static func boiserie_panels(aged: bool = false, variant: String = "walnut") -> Texture2D:
	var key := "boiserie_panels_%s_%s_v5_pbr" % [variant, "2056" if aged else "1956"]
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var wood_src: Image = _load_pbr_source_image("wood_walnut", "albedo", 256)
		var rail_col: Color
		var recess_col: Color
		var trim_hi: Color
		var trim_lo: Color
		if variant == "ivory":
			rail_col = Color(0.195, 0.212, 0.258) if aged else Color(0.685, 0.668, 0.628)
			recess_col = Color(0.168, 0.184, 0.228) if aged else Color(0.585, 0.568, 0.532)
			trim_hi = Color(0.232, 0.248, 0.292) if aged else Color(0.815, 0.798, 0.752)
			trim_lo = Color(0.128, 0.140, 0.178) if aged else Color(0.395, 0.382, 0.352)
		else:
			rail_col = Color(0.205, 0.218, 0.242) if aged else Color(0.365, 0.268, 0.196)
			recess_col = Color(0.155, 0.168, 0.192) if aged else Color(0.278, 0.202, 0.146)
			trim_hi = Color(0.295, 0.310, 0.338) if aged else Color(0.495, 0.382, 0.288)
			trim_lo = Color(0.082, 0.092, 0.112) if aged else Color(0.182, 0.128, 0.092)
		var grain_amp: float = 0.09 if variant == "ivory" else 0.22
		for y in range(256):
			for x in range(256):
				var px: int = x % 128
				var shade_mul: float = 1.0
				if wood_src != null:
					# Campiona wood_walnut ruotato di 90° così le fibre corrono verticalmente lungo i pannelli
					var wc: Color = wood_src.get_pixel(y, x)
					var w_lum: float = wc.r * 0.299 + wc.g * 0.587 + wc.b * 0.114
					shade_mul = clampf(1.0 + (w_lum - 0.23) * (grain_amp * 4.5), 1.0 - grain_amp, 1.0 + grain_amp)
				else:
					var grain_v := sin(float(x) * 0.24 + sin(float(y) * 0.032) * 1.65) * 0.04
					shade_mul = 1.0 + grain_v
				var in_panel_x := px >= 16 and px <= 111
				var in_panel_y := y >= 28 and y <= 223
				var col := rail_col
				if in_panel_x and in_panel_y:
					var d_left := px - 16
					var d_right := 111 - px
					var d_top := y - 28
					var d_bot := 223 - y
					var d_edge := mini(mini(d_left, d_right), mini(d_top, d_bot))
					if d_edge < 5:
						col = trim_lo if (d_left < 5 or d_top < 5) else trim_hi
					elif d_edge < 10:
						col = trim_hi if (d_left < 10 or d_top < 10) else trim_lo
					elif d_edge < 13:
						col = recess_col.darkened(0.14)
					else:
						var vy := float(y - 28) / 195.0
						var lift := 0.06 * (1.0 - absf(vy - 0.45) * 1.2)
						col = Color(
							recess_col.r * (1.06 + lift),
							recess_col.g * (1.06 + lift),
							recess_col.b * (1.06 + lift)
						)
				elif y < 14:
					col = trim_hi if y < 6 else (trim_lo if y >= 11 else rail_col)
				elif y > 236:
					col = trim_lo if y < 241 else rail_col.darkened(0.16)
				elif px < 4 or px > 123:
					col = trim_lo
				if aged and y > 188:
					var damp := (float(y - 188) / 68.0) * 0.28
					col = col.lerp(Color(0.068, 0.098, 0.132), damp)
				img.set_pixel(x, y, Color(
					clampf(col.r * shade_mul, 0.03, 0.85),
					clampf(col.g * shade_mul, 0.03, 0.85),
					clampf(col.b * shade_mul, 0.03, 0.85)
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)



static func kitchen_tile(aged: bool = false) -> Texture2D:
	if not aged:
		var pbr_k: Texture2D = try_load_pbr("kitchen_tiles", "albedo")
		if pbr_k != null:
			return pbr_k
	else:
		var src_k: Image = _load_pbr_source_image("kitchen_tiles", "albedo", 512)
		if src_k != null:
			return _cached("kitchen_tiles_pbr_2056_v1", func() -> ImageTexture:
				var sz: int = src_k.get_width()
				var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
				for y in range(sz):
					for x in range(sz):
						var sc: Color = src_k.get_pixel(x, y)
						var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
						# Patina notturna blu-ardesia preservando lo scacchiere fotografico e le fughe
						var c := Color(
							clampf(lerpf(lum, sc.r, 0.35) * 0.44 + 0.04, 0.04, 0.44),
							clampf(lerpf(lum, sc.g, 0.35) * 0.48 + 0.06, 0.05, 0.48),
							clampf(lerpf(lum, sc.b, 0.35) * 0.56 + 0.09, 0.07, 0.56),
							1.0
						)
						img.set_pixel(x, y, c)
				img.generate_mipmaps()
				return ImageTexture.create_from_image(img)
			)
	var key := "kitchen_checker_2056_v10" if aged else "kitchen_checker_1956_v10"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var dark_tile := Color(0.132, 0.162, 0.210) if aged else Color(0.180, 0.204, 0.239)
		var light_tile := Color(0.305, 0.342, 0.394) if aged else Color(0.761, 0.714, 0.624)
		var grout_col := Color(0.112, 0.134, 0.168) if aged else Color(0.415, 0.395, 0.365)
		for y in range(256):
			for x in range(256):
				var tx: int = x / 64
				var ty: int = y / 64
				var lx: int = x % 64
				var ly: int = y % 64
				var grout := lx < 2 or ly < 2 or lx == 63 or ly == 63
				var is_dark := ((tx + ty) % 2 == 0)
				var tv := (_hash2(tx + 7, ty + 19) - 0.5) * 0.084
				var speck := (_hash2(x, y) - 0.5) * 0.026
				var wear_d := float(mini(mini(lx, 63 - lx), mini(ly, 63 - ly)))
				var edge_blend := clampf(1.0 - wear_d / 8.0, 0.0, 1.0)
				var base := dark_tile if is_dark else light_tile
				var col := Color(base.r + tv + speck, base.g + tv * 0.94 + speck, base.b + tv * 0.86 + speck)
				col = col.lerp(grout_col.lerp(col, 0.58), edge_blend * 0.48)
				if grout:
					col = grout_col
				img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0)))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func kitchen_dado_tile() -> Texture2D:
	return _cached("kitchen_dado_blue_grey_v5_pbr", func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var pl_src: Image = _load_pbr_source_image("plaster_wall", "albedo", 256)
		for y in range(256):
			var vy := float(y) / 255.0
			var vert_wear := 1.0 - 0.075 * pow(vy, 1.4)
			for x in range(256):
				var tx: int = x / 64
				var ty: int = y / 64
				var lx: int = x % 64
				var ly: int = y % 64
				var grout := lx < 3 or ly < 3 or lx == 63 or ly == 63
				var tv := (_hash2(tx + 5, ty + 13) - 0.5) * 0.042
				var glaze_mul: float = 1.0
				if pl_src != null:
					var pc: Color = pl_src.get_pixel(x, y)
					var pl: float = pc.r * 0.299 + pc.g * 0.587 + pc.b * 0.114
					glaze_mul = clampf(0.88 + (pl - 0.68) * 0.48, 0.80, 1.08)
				var is_accent := ((tx + ty) % 4 == 0)
				var base_a := Color(0.65, 0.69, 0.72)
				var base_b := Color(0.75, 0.76, 0.75)
				var col := base_a if is_accent else base_b
				if ty == 0:
					col = Color(0.55, 0.60, 0.65)
				col = Color(
					(col.r + tv) * vert_wear * glaze_mul,
					(col.g + tv) * vert_wear * glaze_mul,
					(col.b + tv) * vert_wear * glaze_mul
				)
				if grout:
					col = Color(0.47, 0.49, 0.51) * glaze_mul
				img.set_pixel(x, y, Color(clampf(col.r, 0.0, 0.90), clampf(col.g, 0.0, 0.90), clampf(col.b, 0.0, 0.90)))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func brick_wall(aged: bool) -> Texture2D:
	if not aged:
		var src_b1956: Image = _load_pbr_source_image("brick_fireplace", "albedo", 512)
		if src_b1956 != null:
			return _cached("brick_pbr_1956_soft_v1", func() -> ImageTexture:
				var sz: int = src_b1956.get_width()
				var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
				var mid := Color(0.46, 0.34, 0.27)
				for y in range(sz):
					for x in range(sz):
						var sc: Color = src_b1956.get_pixel(x, y)
						var soft := sc.lerp(mid, 0.22)
						img.set_pixel(x, y, Color(clampf(soft.r, 0.06, 0.72), clampf(soft.g, 0.05, 0.68), clampf(soft.b, 0.05, 0.64), 1.0))
				img.generate_mipmaps()
				return ImageTexture.create_from_image(img)
			)
		var pbr_b: Texture2D = try_load_pbr("brick_fireplace", "albedo")
		if pbr_b != null:
			return pbr_b
	else:
		var src_b: Image = _load_pbr_source_image("brick_fireplace", "albedo", 512)
		if src_b != null:
			return _cached("brick_pbr_2056_v2", func() -> ImageTexture:
				var sz: int = src_b.get_width()
				var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
				for y in range(sz):
					for x in range(sz):
						var sc: Color = src_b.get_pixel(x, y)
						var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
						# Mattoni reali anneriti dalla fuliggine e raffreddati nel 2056
						var desat := Color(
							lerpf(lum, sc.r, 0.36),
							lerpf(lum, sc.g, 0.36),
							lerpf(lum, sc.b, 0.36)
						)
						var c := desat.lerp(Color(0.19, 0.21, 0.25), 0.48) * 0.76
						img.set_pixel(x, y, Color(clampf(c.r, 0.04, 0.55), clampf(c.g, 0.04, 0.55), clampf(c.b, 0.05, 0.58), 1.0))
				img.generate_mipmaps()
				return ImageTexture.create_from_image(img)
			)
	var key := "brick_2056_v4" if aged else "brick_1956_v4"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			var row: int = y / 16
			var ly: int = y % 16
			var off: int = (row % 2) * 24
			for x in range(256):
				var sx: int = (x + off) % 256
				var bx: int = sx / 48
				var lx: int = sx % 48
				var mortar := ly < 2 or lx < 2
				var bv := _hash2(bx + 7, row + 31)
				var speck := (_hash2(x, y) - 0.5) * 0.022
				var col: Color
				if aged:
					col = Color(0.285 + bv * 0.055 + speck, 0.245 + bv * 0.042 + speck, 0.240 + bv * 0.042 + speck)
				else:
					col = Color(0.495 + bv * 0.072 + speck, 0.330 + bv * 0.048 + speck, 0.262 + bv * 0.038 + speck)
				if mortar:
					col = Color(0.28, 0.29, 0.32) if aged else Color(0.52, 0.46, 0.40)
				img.set_pixel(x, y, Color(clampf(col.r, 0.0, 0.88), clampf(col.g, 0.0, 0.88), clampf(col.b, 0.0, 0.88)))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wallpaper_1956(aged: bool) -> Texture2D:
	var key := "wp_pbr_2056_v11" if aged else "wp_pbr_1956_v11"
	return _cached(key, func() -> ImageTexture:
		var sz: int = 512
		var pl_src: Image = _load_pbr_source_image("plaster_wall", "albedo", sz)
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		# Base neutra-perla fusa con la vera fotografia di intonaco storico (plaster_wall)
		var base := Color(0.42, 0.48, 0.56) if aged else Color(0.84, 0.83, 0.80)
		for y in range(sz):
			var vy := float(y) / float(sz - 1)
			# Leggero oscuramento morbido verso soffitto e angoli/fascia bassa
			var vert_tone := 1.0 - 0.135 * pow(absf(vy - 0.52) * 2.0, 1.35)
			for x in range(sz):
				var plaster_mul: float = 1.0
				if pl_src != null:
					var pc: Color = pl_src.get_pixel(x, y)
					var pl_luma: float = pc.r * 0.299 + pc.g * 0.587 + pc.b * 0.114
					# Grana fisica reale dell'intonaco (escursione fotografica calibrata attorno alla media 0.80)
					plaster_mul = clampf(0.98 + (pl_luma - 0.80) * 1.45, 0.76, 1.14)
				else:
					plaster_mul = 1.0 + (_hash2(x, y) - 0.5) * 0.05
				var col := Color(
					base.r * plaster_mul * vert_tone,
					base.g * plaster_mul * vert_tone,
					base.b * plaster_mul * vert_tone
				)
				# Motivo carta da parati fuso nell'intonaco: contrasto ridotto del 55% (zero effetto rombi/righe invadente)
				var sx_pat: int = x % 64
				var pat_mod: float = 1.0
				if sx_pat < 22:
					pat_mod -= 0.037 if not aged else 0.014
				elif sx_pat == 22 or sx_pat == 63:
					pat_mod += 0.014 if not aged else 0.006
				# Damascato a rombo morbido fuso nell'intonaco (attenuato dove l'intonaco e' ruvido)
				var gx: int = (x % 128) - 64
				var gy: int = (y % 128) - 64
				var md: int = absi(gx) + absi(gy)
				if md >= 26 and md <= 31:
					pat_mod -= 0.031 if not aged else 0.012
				elif md <= 9:
					pat_mod += 0.017 if not aged else 0.006
				# L'irregolarita' dell'intonaco "mangia" leggermente la stampa come vera carta incollata
				var print_wear: float = clampf(1.0 - absf(plaster_mul - 1.0) * 1.8, 0.44, 1.0)
				var eff_pat: float = lerpf(1.0, pat_mod, print_wear)
				col = Color(col.r * eff_pat, col.g * eff_pat, col.b * eff_pat)
				if aged:
					# Colature d'umidita organiche dall'alto e patina sbiadita guidata dalla grana dell'intonaco (zero macchie tonde ripetute!)
					var drip: float = sin(float(x) * 0.0245) * 44.0 + cos(float(x) * 0.0122) * 32.0 + 112.0
					if float(y) < drip:
						var drip_f: float = clampf((1.0 - float(y) / maxf(1.0, drip)) * (0.34 + (1.0 - plaster_mul) * 0.55), 0.0, 0.52)
						col = col.lerp(Color(0.18, 0.25, 0.35) * plaster_mul, drip_f)
					# Chiazze naturali molto morbide guidate dalla porosita' dell'intonaco fotografico
					var pore_damp: float = clampf((0.92 - plaster_mul) * 2.4, 0.0, 0.42)
					col = col.lerp(Color(0.24, 0.31, 0.41) * plaster_mul, pore_damp)
				img.set_pixel(x, y, Color(clampf(col.r, 0.0, 0.96), clampf(col.g, 0.0, 0.96), clampf(col.b, 0.0, 0.96), 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func fabric_weave(base: Color) -> Texture2D:
	var key := "fab_velvet_pbr_v2_%s" % base.to_html(false)
	return _cached(key, func() -> ImageTexture:
		var src_img: Image = _load_pbr_source_image("fabric_velvet", "albedo", 256)
		if src_img != null:
			var sz: int = src_img.get_width()
			var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
			for y in range(sz):
				for x in range(sz):
					var sc: Color = src_img.get_pixel(x, y)
					var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
					# Trama morbida del velluto fotografico (mantiene il pigmento esatto di ogni divano/cuscino)
					var mult: float = clampf(0.96 + (lum - 0.68) * 1.25, 0.64, 1.28)
					img.set_pixel(x, y, Color(
						clampf(base.r * mult, 0.02, 0.94),
						clampf(base.g * mult, 0.02, 0.94),
						clampf(base.b * mult, 0.02, 0.94),
						1.0
					))
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
		var img_fb := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var weave: float = 0.05 if ((x / 2 + y / 2) % 2 == 0) else -0.05
				var n: float = (_hash2(x, y) - 0.5) * 0.04
				img_fb.set_pixel(x, y, Color(
					clampf(base.r + weave + n, 0.02, 0.95),
					clampf(base.g + weave * 0.8 + n, 0.02, 0.95),
					clampf(base.b + weave * 0.8 + n, 0.02, 0.95)
				))
		img_fb.generate_mipmaps()
		return ImageTexture.create_from_image(img_fb)
	)


static func linen_albedo() -> Texture2D:
	var pbr_l: Texture2D = try_load_pbr("fabric_linen", "albedo")
	if pbr_l != null:
		return pbr_l
	return fabric_weave(Color(0.84, 0.81, 0.76))


static func linen_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("fabric_linen", "normal")
	if pbr_n != null:
		return pbr_n
	return velvet_normal()


static func linen_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("fabric_linen", "roughness")
	if pbr_r != null:
		return pbr_r
	return textile_roughness()


static func fabric_linen(base: Color) -> Texture2D:
	var key := "fab_linen_pbr_v1_%s" % base.to_html(false)
	return _cached(key, func() -> ImageTexture:
		var src_img: Image = _load_pbr_source_image("fabric_linen", "albedo", 256)
		if src_img != null:
			var sz: int = src_img.get_width()
			var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
			for y in range(sz):
				for x in range(sz):
					var sc: Color = src_img.get_pixel(x, y)
					var lum: float = sc.r * 0.299 + sc.g * 0.587 + sc.b * 0.114
					var mult: float = clampf(0.96 + (lum - 0.68) * 1.35, 0.60, 1.30)
					img.set_pixel(x, y, Color(
						clampf(base.r * mult, 0.02, 0.94),
						clampf(base.g * mult, 0.02, 0.94),
						clampf(base.b * mult, 0.02, 0.94),
						1.0
					))
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
		return fabric_weave(base) as ImageTexture
	)


static func wicker_weave(base: Color = Color(0.56, 0.40, 0.24)) -> ImageTexture:
	var key := "wicker_%s_v1" % base.to_html(false)
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var cx: int = x / 16
				var cy: int = y / 16
				var lx: int = x % 16
				var ly: int = y % 16
				var horiz: bool = (cx + cy) % 2 == 0
				var u: float = float(ly) / 15.0 if horiz else float(lx) / 15.0
				var along: float = float(lx) / 15.0 if horiz else float(ly) / 15.0
				var reed_arch: float = sin(u * PI)
				var tuck_shadow: float = 0.78 + 0.22 * sin(along * PI)
				var tone_var: float = (_hash2(cx * 7 + 3, cy * 11 + 5) - 0.5) * 0.09
				var grain: float = (_hash2(x, y) - 0.5) * 0.045
				var shade: float = clampf((0.68 + 0.38 * reed_arch) * tuck_shadow + tone_var + grain, 0.36, 1.12)
				if (horiz and (ly == 0 or ly == 15)) or (not horiz and (lx == 0 or lx == 15)):
					shade *= 0.62
				img.set_pixel(x, y, Color(
					clampf(base.r * shade, 0.02, 0.90),
					clampf(base.g * shade, 0.02, 0.90),
					clampf(base.b * shade, 0.02, 0.90)
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func gingham_cloth(
	col_a: Color = Color(0.68, 0.62, 0.52),
	col_b: Color = Color(0.50, 0.22, 0.19)
) -> Texture2D:
	var key := "gingham_linen_pbr_%s_%s_v2" % [col_a.to_html(false), col_b.to_html(false)]
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		var lin_src: Image = _load_pbr_source_image("fabric_linen", "albedo", 128)
		var col_mid: Color = col_a.lerp(col_b, 0.52)
		for y in range(128):
			var row_b: bool = (y / 16) % 2 == 1
			for x in range(128):
				var col_is_b: bool = (x / 16) % 2 == 1
				var c: Color = col_a
				if row_b and col_is_b:
					c = col_b
				elif row_b or col_is_b:
					c = col_mid
				var lin_mul: float = 1.0
				if lin_src != null:
					var lc: Color = lin_src.get_pixel(x, y)
					var ll: float = lc.r * 0.299 + lc.g * 0.587 + lc.b * 0.114
					lin_mul = clampf(0.96 + (ll - 0.68) * 1.20, 0.66, 1.24)
				else:
					lin_mul = 1.03 if ((x / 2 + y / 2) % 2 == 0) else 0.97
				img.set_pixel(x, y, Color(
					clampf(c.r * lin_mul, 0.02, 0.88),
					clampf(c.g * lin_mul, 0.02, 0.88),
					clampf(c.b * lin_mul, 0.02, 0.88)
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func _age_rug_color(c: Color) -> Color:
	# Desatura dolcemente in blu-ardesia/prugna spento (luminanza 0.14..0.24) preservando leggibilita' del disegno persiano
	var l := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var desat := Color(
		lerpf(l, c.r, 0.34),
		lerpf(l, c.g, 0.34),
		lerpf(l, c.b, 0.34)
	)
	var plum_slate := Color(0.165, 0.156, 0.212)
	var aged_c := desat.lerp(plum_slate, 0.38)
	var target_l := clampf(0.14 + l * 0.14, 0.14, 0.24)
	var cur_l := maxf(aged_c.r * 0.299 + aged_c.g * 0.587 + aged_c.b * 0.114, 0.001)
	var scale_k := target_l / cur_l
	return Color(
		clampf(aged_c.r * scale_k, 0.095, 0.29),
		clampf(aged_c.g * scale_k, 0.090, 0.27),
		clampf(aged_c.b * scale_k, 0.115, 0.32)
	)


static func salon_rug(aged: bool = false, variant: String = "parlor") -> Texture2D:
	var key := "salon_rug_pbr_%s_%s_v10" % [variant, "2056" if aged else "1956"]
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
		var wool_src: Image = _load_pbr_source_image("rug_woven", "albedo", 256)
		var field_col: Color
		var field_inner: Color
		var gold_col: Color
		var navy_col: Color
		var border_col: Color
		var trim_col: Color
		match variant:
			"study":
				field_col = Color(0.135, 0.205, 0.355)
				field_inner = Color(0.105, 0.162, 0.295)
				gold_col = Color(0.560, 0.475, 0.295)
				navy_col = Color(0.720, 0.700, 0.635)
				border_col = Color(0.785, 0.768, 0.708)
				trim_col = Color(0.112, 0.168, 0.285)
			"kitchen":
				field_col = Color(0.225, 0.295, 0.375)
				field_inner = Color(0.188, 0.250, 0.325)
				gold_col = Color(0.625, 0.618, 0.585)
				navy_col = Color(0.145, 0.198, 0.270)
				border_col = Color(0.765, 0.760, 0.728)
				trim_col = Color(0.168, 0.222, 0.292)
			"music":
				field_col = Color(0.255, 0.128, 0.242)
				field_inner = Color(0.198, 0.102, 0.205)
				gold_col = Color(0.635, 0.565, 0.388)
				navy_col = Color(0.112, 0.138, 0.255)
				border_col = Color(0.715, 0.685, 0.618)
				trim_col = Color(0.215, 0.112, 0.212)
			_:
				field_col = Color(0.315, 0.098, 0.128)
				field_inner = Color(0.248, 0.082, 0.108)
				gold_col = Color(0.545, 0.445, 0.275)
				navy_col = Color(0.118, 0.155, 0.245)
				border_col = Color(0.685, 0.642, 0.558)
				trim_col = Color(0.345, 0.125, 0.148)
		if aged:
			field_col = _age_rug_color(field_col)
			field_inner = _age_rug_color(field_inner)
			gold_col = _age_rug_color(gold_col)
			navy_col = _age_rug_color(navy_col)
			border_col = _age_rug_color(border_col)
			trim_col = _age_rug_color(trim_col)
		for y in range(512):
			for x in range(512):
				# Campionamento lana intrecciata PBR prima del motivo per ammorbidire i bordi come veri nodi tessili
				var wool_mul: float = 1.0
				var knot_jit: int = 0
				if wool_src != null:
					var wx: int = (x * 2) % 256
					var wy: int = (y * 2) % 256
					var wc: Color = wool_src.get_pixel(wx, wy)
					var w_lum: float = wc.r * 0.299 + wc.g * 0.587 + wc.b * 0.114
					wool_mul = clampf(0.92 + (w_lum - 0.84) * 2.35, 0.56, 1.18)
					knot_jit = int(round((w_lum - 0.84) * 7.0))
				var edge := clampi(mini(mini(x, 511 - x), mini(y, 511 - y)) + knot_jit, 0, 255)
				var col := field_col
				if edge < 10:
					col = trim_col
				elif edge < 16:
					col = border_col
				elif edge < 28:
					col = gold_col
				elif edge < 46:
					col = navy_col
					if ((x / 16 + y / 16) % 2 == 0) and edge >= 33 and edge <= 41:
						col = gold_col.lerp(navy_col, 0.36)
				elif edge < 52:
					col = border_col
				elif edge < 60:
					col = gold_col
				elif edge < 66:
					col = trim_col
				else:
					var dx := absi(x - 256 + knot_jit)
					var dy := absi(y - 256 - knot_jit)
					var mx := maxi(dx, int(float(dy) * 1.15))
					if mx < 64:
						col = field_inner
						if mx > 56:
							col = gold_col
						elif (dx + dy) < 38 and (dx + dy) > 29:
							col = border_col.lerp(gold_col, 0.5)
						elif (dx + dy) < 16:
							col = gold_col
					elif mx < 118:
						col = field_col
						if mx > 110:
							col = gold_col
						elif mx > 103:
							col = navy_col
						elif ((dx / 14 + dy / 14) % 2 == 0) and mx > 82 and mx < 94:
							col = gold_col.lerp(field_col, 0.44)
				if wool_src == null:
					wool_mul = 1.0 + (_hash2(x, y) - 0.5) * 0.04
				if aged and edge < 48:
					var edge_f := clampf(1.0 - float(edge) / 48.0, 0.0, 1.0)
					col = col.darkened(0.08 * edge_f)
				var edge_shade := 1.0 - 0.14 * clampf(1.0 - float(edge) / 36.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(
					clampf(col.r * wool_mul * edge_shade, 0.0, 0.94),
					clampf(col.g * wool_mul * edge_shade, 0.0, 0.94),
					clampf(col.b * wool_mul * edge_shade, 0.0, 0.94),
					1.0
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func sheet_music(aged: bool) -> ImageTexture:
	var key := "sheet_2056_v4" if aged else "sheet_1956_v4"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 96, false, Image.FORMAT_RGBA8)
		# 2056: pergamena spenta notturna (luminanza <= 0.34, zero bianco fosforescente sul leggio)
		var bg := Color(0.24, 0.27, 0.32) if aged else Color(0.84, 0.80, 0.72)
		img.fill(bg)
		var ink := Color(0.11, 0.13, 0.16) if aged else Color(0.14, 0.11, 0.09)
		for staff in range(4):
			var y0 := 14 + staff * 20
			for line in range(5):
				for x in range(8, 120):
					if x > 60 and x < 68:
						continue
					img.set_pixel(x, y0 + line * 2, ink.lerp(bg, 0.35))
			for n in range(9):
				var nx := 14 + n * 12
				if abs(nx - 64) < 6:
					continue
				var ny := y0 + ((n * 3 + staff) % 5) * 2
				img.set_pixel(nx, ny, ink)
				img.set_pixel(nx + 1, ny, ink)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func window_gobo_tex(aged: bool = false) -> ImageTexture:
	var key := "window_gobo_2056_v2" if aged else "window_gobo_1956_v2"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			var fy := (float(y) / 255.0) * 2.0 - 1.0
			for x in range(256):
				var fx := (float(x) / 255.0) * 2.0 - 1.0
				# Maschera finestra con bordi molto morbidi (stop rettangolo netto rigido)
				var edge_x := 1.0 - clampf((absf(fx) - 0.56) / 0.42, 0.0, 1.0)
				var edge_y := 1.0 - clampf((absf(fy) - 0.58) / 0.40, 0.0, 1.0)
				var v := edge_x * edge_y
				v = v * v * (3.0 - 2.0 * v)
				# Montanti a croce leggibili e sfumati (coerenti in Salotto, Studio e Sala Musica)
				var mx := clampf((absf(fx) - 0.055) / 0.060, 0.0, 1.0)
				var my := clampf((absf(fy + 0.05) - 0.055) / 0.060, 0.0, 1.0)
				var mullion := mx * my
				v *= (0.12 + 0.88 * mullion)
				# Sottile silhouette di rami esterni in diagonale
				var b1_y := -0.45 + fx * 0.42 + sin(fx * 5.2) * 0.07
				var b1 := 1.0 - clampf(1.0 - absf(fy - b1_y) / 0.085, 0.0, 1.0)
				var b2_y := 0.24 - (fx - 0.30) * 0.65 + cos(fx * 6.8) * 0.045
				var b2 := 1.0 if fx < 0.05 else (1.0 - clampf(1.0 - absf(fy - b2_y) / 0.060, 0.0, 1.0))
				v *= (0.38 + 0.62 * b1) * (0.46 + 0.54 * b2)
				if aged:
					# Vetro scheggiato / fessure oblique e una traversa sbrecciata nel 2056
					var shard_line := fx * 0.78 + fy * 0.55 - 0.14
					var jagged := sin(fy * 11.0) * 0.06 + cos(fx * 9.0) * 0.04
					var crack := clampf(absf(shard_line + jagged) / 0.038, 0.0, 1.0)
					var broken_corner := 1.0
					if fx > 0.18 and fy < -0.18:
						broken_corner = 0.64 + 0.36 * clampf((fx - fy - 0.50) / 0.32, 0.0, 1.0)
					v *= (0.28 + 0.72 * crack) * broken_corner
				v = clampf(v, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, v))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)



static func calendar_tex(is_1958: bool) -> ImageTexture:
	var key := "cal_1958_v3" if is_1958 else "cal_1956_v3"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 160, false, Image.FORMAT_RGBA8)
		var paper := Color(0.44, 0.43, 0.42) if is_1958 else Color(0.78, 0.73, 0.64)
		var header := Color(0.30, 0.16, 0.18) if is_1958 else Color(0.50, 0.15, 0.16)
		img.fill(paper)
		for y in range(44):
			for x in range(128):
				img.set_pixel(x, y, header)
		for row in range(5):
			for col in range(7):
				var x0 := 12 + col * 15
				var y0 := 56 + row * 18
				for dy in range(6):
					for dx in range(6):
						img.set_pixel(x0 + dx, y0 + dy, Color(0.20, 0.16, 0.13))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func cobweb() -> ImageTexture:
	return _cached("cobweb", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in range(128):
			for x in range(128):
				var dx := float(x - 64)
				var dy := float(y - 64)
				var r := sqrt(dx * dx + dy * dy)
				if r > 62.0:
					continue
				var ang := atan2(dy, dx)
				var spoke: bool = absf(sin(ang * 4.0)) < 0.055
				var ring: bool = fmod(r, 12.0) < 1.35 and r > 8.0
				if spoke or ring:
					var alpha: float = (1.0 - r / 64.0) * 0.62
					img.set_pixel(x, y, Color(0.76, 0.80, 0.86, alpha))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func soft_pool() -> ImageTexture:
	return _cached("soft_pool", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var dx := (float(x) - 64.0) / 62.0
				var dy := (float(y) - 64.0) / 62.0
				var d := sqrt(dx * dx + dy * dy)
				var a := clampf(pow(maxf(0.0, 1.0 - d), 1.8), 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		return ImageTexture.create_from_image(img)
	)


static func contact_shadow() -> ImageTexture:
	return _cached("contact_shadow", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var dx := absf((float(x) - 64.0) / 60.0)
				var dy := absf((float(y) - 64.0) / 60.0)
				# Sfumatura morbida arrotondata tipo ombra di contatto sotto i mobili
				var d := maxf(dx, dy) * 0.65 + sqrt(dx * dx + dy * dy) * 0.35
				var a := clampf(pow(maxf(0.0, 1.0 - d), 1.75), 0.0, 1.0)
				img.set_pixel(x, y, Color(0.03, 0.02, 0.04, a))
		return ImageTexture.create_from_image(img)
	)


static func cat_coat_sol() -> ImageTexture:
	return _cached("cat_coat_sol_v3", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			var v := float(y) / 128.0
			var va := v * TAU
			for x in range(128):
				var u := float(x) / 128.0
				var ua := u * TAU
				# Grana vellutata miele-cannella 100% seamless (solo onde periodiche TAU, zero bande chiare sui bordi)
				var soft_wave: float = 0.5 + 0.5 * sin(ua * 2.0 + sin(va * 2.0) * 0.65)
				var strand_a: float = sin(va * 12.0 + sin(ua * 3.0) * 0.8) * 0.018
				var strand_b: float = cos(va * 20.0 - ua * 4.0) * 0.010
				var fine_fur: float = (_hash2(x % 128, y % 128) - 0.5) * 0.036
				var base := Color(0.84, 0.57, 0.29)
				var cinnamon := Color(0.70, 0.41, 0.19)
				var c := base.lerp(cinnamon, soft_wave * 0.34)
				var delta := fine_fur + strand_a + strand_b
				img.set_pixel(x, y, Color(
					clampf(c.r + delta, 0.0, 0.94),
					clampf(c.g + delta * 0.84, 0.0, 0.90),
					clampf(c.b + delta * 0.68, 0.0, 0.84)
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func cat_coat_nyx() -> ImageTexture:
	return _cached("cat_coat_nyx_v3", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			var v := float(y) / 128.0
			var va := v * TAU
			for x in range(128):
				var u := float(x) / 128.0
				var ua := u * TAU
				# Blu-notte vellutato uniforme 100% seamless (zero macchie o righe chiare ripetute)
				var sheen: float = 0.5 + 0.5 * sin(va * 2.0 + ua * 1.0)
				var strand: float = sin(va * 14.0 + cos(ua * 3.0) * 0.7) * 0.012
				var fine_fur: float = (_hash2(x % 128, y % 128) - 0.5) * 0.026
				var c := Color(0.095, 0.140, 0.245).lerp(Color(0.155, 0.218, 0.355), sheen * 0.42)
				var delta := fine_fur + strand
				img.set_pixel(x, y, Color(
					clampf(c.r + delta * 0.85, 0.0, 0.82),
					clampf(c.g + delta * 0.92, 0.0, 0.86),
					clampf(c.b + delta, 0.0, 0.92)
				))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func window_glass(aged: bool) -> ImageTexture:
	var key := "win_glass_2056" if aged else "win_glass_1956"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 160, false, Image.FORMAT_RGBA8)
		for y in range(160):
			var v := float(y) / 159.0
			for x in range(128):
				var u := float(x) / 127.0
				var edge_vignette := 1.0 - 0.22 * pow(absf(u - 0.5) * 2.0, 2.0)
				var col: Color
				if not aged:
					# Pomeriggio dorato 1956: cielo morbido crema-miele in alto, bagliore caldo in basso
					var top_c := Color(0.68, 0.66, 0.62)
					var mid_c := Color(0.92, 0.78, 0.54)
					var bot_c := Color(0.98, 0.85, 0.58)
					col = top_c.lerp(mid_c, smoothstep(0.0, 0.55, v)).lerp(bot_c, smoothstep(0.5, 1.0, v))
					# Leggero bagliore solare obliquo
					var sx := u - 0.32
					var sy := v - 0.36
					var glow := exp(-(sx * sx + sy * sy) * 5.2) * 0.22
					col = Color(clampf(col.r + glow, 0.0, 1.0), clampf(col.g + glow * 0.85, 0.0, 1.0), clampf(col.b + glow * 0.55, 0.0, 1.0))
				else:
					# Notte lunare 2056: cielo blu notte argenteo con alone lunare morbido
					var top_n := Color(0.14, 0.22, 0.38)
					var mid_n := Color(0.28, 0.42, 0.64)
					var bot_n := Color(0.46, 0.62, 0.84)
					col = top_n.lerp(mid_n, smoothstep(0.0, 0.55, v)).lerp(bot_n, smoothstep(0.55, 1.0, v))
					var mx := u - 0.64
					var my := v - 0.28
					var moon := exp(-(mx * mx + my * my) * 18.0) * 0.45
					var halo := exp(-(mx * mx + my * my) * 3.8) * 0.24
					col = Color(
						clampf(col.r + moon * 0.85 + halo * 0.55, 0.0, 1.0),
						clampf(col.g + moon * 0.92 + halo * 0.72, 0.0, 1.0),
						clampf(col.b + moon + halo * 0.90, 0.0, 1.0)
					)
				col = Color(col.r * edge_vignette, col.g * edge_vignette, col.b * edge_vignette)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func light_shaft() -> ImageTexture:
	return _cached("light_shaft_v1", func() -> ImageTexture:
		var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			var v := float(y) / 255.0 # 0 = vicino finestra, 1 = fondo stanza
			# Sfumatura morbida in testa (no bordo duro alla finestra) e lunga coda a zero verso il pavimento
			var fade_top := smoothstep(0.0, 0.14, v)
			var fade_bot := pow(maxf(0.0, 1.0 - v), 1.65)
			var v_alpha := fade_top * fade_bot
			for x in range(128):
				var u := float(x) / 127.0
				var dist_x := absf(u - 0.5) * 2.0
				var u_alpha := pow(maxf(0.0, 1.0 - dist_x), 2.1)
				# Leggeri raggi interni (striature morbide come luce tra infissi)
				var rays := 0.82 + 0.18 * sin(u * PI * 5.0)
				var a := clampf(v_alpha * u_alpha * rays, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func window_floor_pool() -> ImageTexture:
	return _cached("win_floor_pool_v2", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			var v := float(y) / 127.0
			for x in range(128):
				var u := float(x) / 127.0
				var fx := smoothstep(0.0, 0.34, u) * smoothstep(0.0, 0.34, 1.0 - u)
				var fy := smoothstep(0.0, 0.34, v) * smoothstep(0.0, 0.38, 1.0 - v)
				var radial := smoothstep(0.76, 0.24, Vector2(u - 0.5, v - 0.5).length())
				# Ombre sfumate dei montanti della finestra proiettate a terra
				var muntin_x := 1.0 - 0.30 * exp(-pow((u - 0.5) * 9.5, 2.0))
				var muntin_y := 1.0 - 0.30 * exp(-pow((v - 0.5) * 9.5, 2.0))
				var a := clampf(fx * fy * (0.45 + 0.55 * radial) * muntin_x * muntin_y * (1.0 - v * 0.32), 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func painting_tex(variant: int, aged: bool) -> ImageTexture:
	var v_id := absi(variant) % 4
	var key := "paint_v2_%d_%s" % [v_id, "2056" if aged else "1956"]
	return _cached(key, func() -> ImageTexture:
		var w := 144
		var h := 108
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in range(h):
			var v := float(y) / float(h - 1)
			for x in range(w):
				var u := float(x) / float(w - 1)
				var grain := (_hash2(x, y) - 0.5) * 0.04
				var col := Color(0.20, 0.18, 0.16)
				if v_id == 0:
					# 0: Costa marina al tramonto (richiama la cartolina del Salotto)
					var hor := 0.54
					if v < hor:
						var sky_t := clampf(v / hor, 0.0, 1.0)
						col = Color(0.32, 0.24, 0.34).lerp(Color(0.88, 0.58, 0.34), pow(sky_t, 0.85))
						var sd := Vector2(u - 0.62, (v - 0.38) * 1.25).length()
						col = col.lerp(Color(0.98, 0.86, 0.58), exp(-sd * sd * 28.0) * 0.72)
						if sd < 0.078:
							col = Color(0.98, 0.90, 0.68)
					else:
						var sea_t := clampf((v - hor) / (1.0 - hor), 0.0, 1.0)
						col = Color(0.16, 0.26, 0.36).lerp(Color(0.10, 0.16, 0.24), sea_t)
						var refl := exp(-pow((u - 0.62) / (0.04 + sea_t * 0.09), 2.0)) * (0.45 + 0.35 * sin(v * 68.0 + u * 8.0))
						col = col.lerp(Color(0.94, 0.74, 0.42), clampf(refl * 0.62, 0.0, 0.65))
					# Promontorio a sinistra + faro bianco e vela all'orizzonte
					var cliff_h := 0.44 + (u - 0.08) * 0.68 + sin(u * 22.0) * 0.025
					if u < 0.42 and v > cliff_h:
						col = Color(0.14, 0.12, 0.11).lerp(Color(0.22, 0.18, 0.14), clampf((v - cliff_h) * 2.0, 0.0, 1.0))
					if absf(u - 0.24) < 0.014 and v > 0.38 and v < 0.55:
						col = Color(0.86, 0.82, 0.76) if v > 0.42 else Color(0.96, 0.78, 0.40)
					if absf(u - 0.78) < 0.026 and v > 0.47 and v < 0.54 and (u - 0.76) < (0.54 - v) * 0.65:
						col = Color(0.90, 0.86, 0.78)
				elif v_id == 1:
					# 1: Mappa stellare / geografica antica (Studio)
					col = Color(0.74, 0.65, 0.49).lerp(Color(0.64, 0.54, 0.39), clampf(absf(u - 0.5) * 0.7 + absf(v - 0.5) * 0.6, 0.0, 1.0))
					var c1 := Vector2((u - 0.32) * 1.25, v - 0.50).length()
					var c2 := Vector2((u - 0.68) * 1.25, v - 0.50).length()
					if c1 < 0.27:
						col = Color(0.16, 0.22, 0.34)
						if sin(u * 34.0 + v * 12.0) * cos(v * 26.0) > 0.55:
							col = Color(0.46, 0.48, 0.52)
						if c1 > 0.255:
							col = Color(0.32, 0.22, 0.14)
					elif c2 < 0.27:
						col = Color(0.58, 0.50, 0.36)
						var land_n := sin(u * 19.0 + 0.6) * cos(v * 15.0 - 0.4) + 0.4 * sin(u * 31.0 - v * 21.0)
						if land_n > 0.15:
							col = Color(0.44, 0.36, 0.22)
						if c2 > 0.255:
							col = Color(0.32, 0.22, 0.14)
					if absf(u - 0.5) < 0.006 or absf(v - 0.5) < 0.006:
						col = col.lerp(Color(0.28, 0.20, 0.14), 0.32)
					if u < 0.05 or u > 0.95 or v < 0.06 or v > 0.94:
						col = Color(0.28, 0.20, 0.13)
				elif v_id == 2:
					# 2: Natura morta di agrumi in ciotola (Cucina)
					col = Color(0.20, 0.17, 0.15).lerp(Color(0.30, 0.24, 0.19), 1.0 - v)
					if v > 0.68:
						col = Color(0.38, 0.24, 0.14).lerp(Color(0.24, 0.15, 0.09), (v - 0.68) * 2.5)
					# Foglie verdi dietro la ciotola
					for lf in [Vector2(0.34, 0.44), Vector2(0.64, 0.43), Vector2(0.50, 0.38)]:
						if Vector2((u - lf.x) * 1.4, v - lf.y).length() < 0.085:
							col = Color(0.20, 0.36, 0.18)
					# Arance e limoni
					for fr in [[0.42, 0.49, 0.075, Color(0.84, 0.44, 0.12)], [0.56, 0.48, 0.072, Color(0.88, 0.68, 0.18)], [0.49, 0.44, 0.068, Color(0.86, 0.48, 0.14)]]:
						var fd := Vector2((u - float(fr[0])) * 1.15, v - float(fr[1])).length()
						if fd < float(fr[2]):
							col = (fr[3] as Color).lerp(Color(0.96, 0.80, 0.36), clampf(1.0 - fd / float(fr[2]), 0.0, 1.0) * 0.35)
					# Ciotola terracotta
					if v >= 0.52 and v < 0.72 and absf(u - 0.49) < 0.18 - (v - 0.52) * 0.38:
						col = Color(0.56, 0.28, 0.18).lerp(Color(0.36, 0.18, 0.11), absf(u - 0.49) * 2.4)
					# Mezzo agrume sul tavolo a destra
					var slice_d := Vector2((u - 0.74) * 1.2, v - 0.73).length()
					if slice_d < 0.055:
						col = Color(0.92, 0.62, 0.18) if slice_d < 0.042 else Color(0.90, 0.84, 0.70)
				else:
					# 3: Silhouette pianista a lume di finestra con gatto rosso ai piedi (Sala Musica)
					col = Color(0.14, 0.13, 0.16).lerp(Color(0.24, 0.18, 0.16), v)
					# Finestra ambrata sullo sfondo sinistro
					if u > 0.14 and u < 0.44 and v > 0.16 and v < 0.58:
						var wg := 1.0 - Vector2(u - 0.29, v - 0.37).length() * 2.4
						col = Color(0.76, 0.54, 0.28).lerp(Color(0.94, 0.80, 0.50), clampf(wg, 0.0, 1.0))
						if absf(u - 0.29) < 0.010 or absf(v - 0.37) < 0.012:
							col = Color(0.18, 0.14, 0.14)
					# Pavimento scuro
					if v > 0.76:
						col = Color(0.12, 0.10, 0.10)
					# Pianoforte verticale a sinistra + panca + silhouette pianista + gatto rosso Sol
					if (u > 0.20 and u < 0.46 and v > 0.36 and v < 0.78) or (u > 0.50 and u < 0.66 and v > 0.62 and v < 0.78):
						col = Color(0.08, 0.07, 0.08)
					var head_d := Vector2((u - 0.55) * 1.25, v - 0.35).length()
					if head_d < 0.052 or (absf(u - 0.56) < 0.065 and v >= 0.40 and v < 0.68):
						col = Color(0.08, 0.07, 0.08)
					if u >= 0.44 and u <= 0.56 and v > 0.44 and v < 0.49:
						col = Color(0.08, 0.07, 0.08)
					# Gatto rosso acciambellato ai piedi della pianista
					var cat_d := Vector2((u - 0.73) * 0.85, (v - 0.74) * 1.45).length()
					if cat_d < 0.058:
						col = Color(0.84, 0.46, 0.20)
					elif Vector2(u - 0.69, v - 0.70).length() < 0.025:
						col = Color(0.86, 0.50, 0.22)
				if aged:
					# Sbiadimento polveroso 2056 + macchia d'umidita ai bordi bassi
					var damp_corner := exp(-pow((u - 0.18) * 3.8, 2.0) - pow((v - 0.88) * 4.5, 2.0)) * 0.42 + exp(-pow((u - 0.86) * 4.2, 2.0) - pow((v - 0.84) * 4.0, 2.0)) * 0.34
					col = col.lerp(Color(0.28, 0.32, 0.38), 0.48)
					col = col.lerp(Color(0.14, 0.16, 0.20), clampf(damp_corner, 0.0, 0.55))
				img.set_pixel(x, y, Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0)))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func plaster_peel() -> ImageTexture:
	return _cached("plaster_peel_pbr_v2", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		var br_src: Image = _load_pbr_source_image("brick_fireplace", "albedo", 128)
		for y in range(128):
			var v := (float(y) - 64.0) / 58.0
			for x in range(128):
				var u := (float(x) - 64.0) / 58.0
				var ang := atan2(v, u)
				var wobble := 0.72 + 0.22 * sin(ang * 3.0 + 0.7) + 0.12 * cos(ang * 5.0)
				var r := sqrt(u * u + v * v)
				if r < wobble:
					var col: Color
					if br_src != null:
						var bc: Color = br_src.get_pixel(x, y)
						col = Color(bc.r * 0.62, bc.g * 0.58, bc.b * 0.60, 0.86)
					else:
						var n := (_hash2(x, y) - 0.5) * 0.08
						col = Color(0.28 + n, 0.24 + n, 0.23 + n, 0.85)
					if r > wobble - 0.10:
						col = Color(0.16, 0.17, 0.20, 0.72)
					img.set_pixel(x, y, col)
				else:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wall_crack_decal(variant: int = 0) -> ImageTexture:
	var v_idx: int = absi(variant) % 3
	return _cached("wall_crack_decal_v2_%d" % v_idx, func() -> ImageTexture:
		var w: int = 256
		var h: int = 256
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.0, 0.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 205601 + v_idx * 917
		# Blu-ardesia scuro (#121b28) con opacita <= 0.44 + bordo polveroso schiarito sottile
		var crack_col := Color(0.070, 0.106, 0.157, 1.0)
		var dust_edge := Color(0.46, 0.52, 0.60, 1.0)
		# Traccia 1 fessura capillare principale + 3 diramazioni sottili organiche
		var start_x: float = 128.0 + rng.randf_range(-26.0, 26.0)
		var start_y: float = 28.0 + rng.randf_range(0.0, 18.0)
		var branches: Array[Dictionary] = [
			{"x": start_x, "y": start_y, "ang": PI * 0.5 + rng.randf_range(-0.22, 0.22), "steps": 92, "alpha": 0.42, "thick": 1.0},
		]
		for bi in range(4):
			if bi >= branches.size():
				break
			var br: Dictionary = branches[bi]
			var cx: float = float(br["x"])
			var cy: float = float(br["y"])
			var ang: float = float(br["ang"])
			var steps: int = int(br["steps"])
			var base_a: float = float(br["alpha"])
			var thick: float = float(br["thick"])
			for s in range(steps):
				var frac: float = float(s) / maxf(1.0, float(steps - 1))
				var taper: float = sin(frac * PI)
				var step_a: float = clampf(base_a * (0.35 + 0.65 * taper), 0.0, 0.44)
				ang += rng.randf_range(-0.24, 0.24)
				cx += cos(ang) * 2.15
				cy += sin(ang) * 2.15
				var ix: int = int(round(cx))
				var iy: int = int(round(cy))
				if ix < 6 or ix >= w - 6 or iy < 6 or iy >= h - 6:
					break
				# Alone polveroso leggerissimo adiacente alla fessura
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var dist: float = sqrt(float(dx * dx + dy * dy))
						if dist > 2.3:
							continue
						var px: int = ix + dx
						var py: int = iy + dy
						var prev: Color = img.get_pixel(px, py)
						if dist <= thick:
							var ca: float = step_a * (1.0 - dist * 0.28)
							if ca > prev.a:
								img.set_pixel(px, py, Color(crack_col.r, crack_col.g, crack_col.b, minf(ca, 0.44)))
						elif dx > 0 and prev.a < 0.08:
							var da: float = step_a * 0.34 * (1.0 - dist * 0.36)
							img.set_pixel(px, py, Color(dust_edge.r, dust_edge.g, dust_edge.b, maxf(prev.a, da)))
				# Genera 2-3 diramazioni capillari sottili dalla vena principale
				if bi == 0 and (s == 22 or s == 48 or s == 68) and branches.size() < 4:
					var side: float = 1.0 if (s % 4 == 0) else -1.0
					branches.append({
						"x": cx,
						"y": cy,
						"ang": ang + side * rng.randf_range(0.48, 0.92),
						"steps": rng.randi_range(26, 44),
						"alpha": 0.32,
						"thick": 0.75,
					})
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func damp_stain_decal() -> ImageTexture:
	return _cached("damp_stain_decal_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var v: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
			for x in range(sz):
				var u: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
				# Forma organica a bassa frequenza piu intensa in alto/centro (umidita colata)
				var ang: float = atan2(v, u)
				var organic: float = 0.74 + 0.14 * sin(ang * 3.0 + 0.8) + 0.09 * cos(ang * 5.0 - 0.5)
				var r: float = sqrt(u * u * 1.15 + (v - 0.08) * (v - 0.08) * 0.95)
				var mask: float = smoothstep(organic, organic * 0.18, r)
				var mottle: float = 0.72 + 0.28 * sin(u * 4.2 + v * 3.1) * cos(u * 2.7 - v * 4.4)
				var grain: float = (_hash2(x / 2, y / 2) - 0.5) * 0.08
				var a: float = clampf(mask * mottle * 0.42 + grain * mask, 0.0, 0.42)
				# Tono ardesia-muschio desaturato pittorico
				var moss_mix: float = clampf(0.35 + 0.45 * sin(u * 2.4 - v * 3.2), 0.0, 1.0)
				var col := Color(0.11, 0.15, 0.20).lerp(Color(0.14, 0.21, 0.18), moss_mix)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wet_pawprint() -> ImageTexture:
	return _cached("wet_pawprint_v1", func() -> ImageTexture:
		var sz: int = 64
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.0, 0.0))
		# Impronta felina umida: cuscinetto centrale + 4 polpastrelli ovali
		var pads: Array = [
			[Vector2(0.50, 0.62), Vector2(0.165, 0.145)], # cuscinetto centrale
			[Vector2(0.28, 0.40), Vector2(0.072, 0.095)], # dito esterno sx
			[Vector2(0.43, 0.29), Vector2(0.074, 0.102)], # dito interno sx
			[Vector2(0.57, 0.29), Vector2(0.074, 0.102)], # dito interno dx
			[Vector2(0.72, 0.40), Vector2(0.072, 0.095)], # dito esterno dx
		]
		for y in range(sz):
			var v: float = float(y) / float(sz - 1)
			for x in range(sz):
				var u: float = float(x) / float(sz - 1)
				var best: float = 0.0
				for pad in pads:
					var c: Vector2 = pad[0] as Vector2
					var rad: Vector2 = pad[1] as Vector2
					var dx: float = (u - c.x) / rad.x
					var dy: float = (v - c.y) / rad.y
					var d: float = sqrt(dx * dx + dy * dy)
					var s: float = smoothstep(1.08, 0.52, d)
					if s > best:
						best = s
				if best > 0.01:
					# Bordo scuro bagnato + riflesso lunare freddo al centro del cuscinetto
					var sheen: float = smoothstep(0.45, 0.95, best)
					var col := Color(0.18, 0.26, 0.36).lerp(Color(0.54, 0.70, 0.88), sheen * 0.65)
					img.set_pixel(x, y, Color(col.r, col.g, col.b, best * 0.74))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func landing_disc_tex() -> ImageTexture:
	return _cached("landing_disc_soft_v2", func() -> ImageTexture:
		var sz: int = 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.0, 0.0))
		for y in range(sz):
			var dy := (float(y) - float(sz) * 0.5) / (float(sz) * 0.48)
			for x in range(sz):
				var dx := (float(x) - float(sz) * 0.5) / (float(sz) * 0.48)
				var d := sqrt(dx * dx + dy * dy)
				if d >= 1.0:
					continue
				# Pura ombra di contatto circolare soffice a gradiente radiale (zero anelli/linee UI)
				var falloff := smoothstep(1.0, 0.0, d)
				var alpha := clampf(pow(falloff, 1.65) * 0.95, 0.0, 0.95)
				img.set_pixel(x, y, Color(0.04, 0.04, 0.06, alpha))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func mix_color_helper(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, clampf(t, 0.0, 1.0))


static func _draw_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + rh)):
		for x in range(maxi(0, x0), mini(iw, x0 + rw)):
			img.set_pixel(x, y, col)


static func _draw_disc(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var x0 := maxi(0, int(cx - rx - 1.0))
	var x1 := mini(iw - 1, int(cx + rx + 1.0))
	var y0 := maxi(0, int(cy - ry - 1.0))
	var y1 := mini(ih - 1, int(cy + ry + 1.0))
	for y in range(y0, y1 + 1):
		var ny := (float(y) - cy) / maxf(1.0, ry)
		for x in range(x0, x1 + 1):
			var nx := (float(x) - cx) / maxf(1.0, rx)
			if nx * nx + ny * ny <= 1.0:
				img.set_pixel(x, y, col)


static func _draw_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var x0 := maxi(0, int(cx - r_out - 1.0))
	var x1 := mini(iw - 1, int(cx + r_out + 1.0))
	var y0 := maxi(0, int(cy - r_out - 1.0))
	var y1 := mini(ih - 1, int(cy + r_out + 1.0))
	for y in range(y0, y1 + 1):
		var dy := float(y) - cy
		for x in range(x0, x1 + 1):
			var dx := float(x) - cx
			var d := sqrt(dx * dx + dy * dy)
			if d >= r_in and d <= r_out:
				img.set_pixel(x, y, col)


static func memory_postcard_tex(memory_id: String, found: bool) -> ImageTexture:
	var key := "mem_card_%s_%s_v1" % [memory_id, "ok" if found else "lock"]
	return _cached(key, func() -> ImageTexture:
		var w := 96
		var h := 64
		var is_fut := memory_id.ends_with("future")
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var bg_top := Color(0.11, 0.16, 0.27) if is_fut else Color(0.28, 0.19, 0.13)
		var bg_bot := Color(0.06, 0.10, 0.18) if is_fut else Color(0.16, 0.11, 0.08)
		if not found:
			bg_top = Color(0.075, 0.092, 0.128) if is_fut else Color(0.115, 0.096, 0.086)
			bg_bot = Color(0.048, 0.058, 0.082)
		for y in range(h):
			var v := float(y) / float(h - 1)
			var row_c := bg_top.lerp(bg_bot, v)
			for x in range(w):
				var gr := (_hash2(x + 17, y + 31) - 0.5) * 0.032
				var border := x < 2 or y < 2 or x >= w - 2 or y >= h - 2
				var bcol := Color(0.32, 0.42, 0.56) if is_fut else Color(0.68, 0.54, 0.36)
				if not found:
					bcol = Color(0.22, 0.25, 0.30)
				if border:
					img.set_pixel(x, y, bcol)
				else:
					img.set_pixel(x, y, Color(clampf(row_c.r + gr, 0.0, 1.0), clampf(row_c.g + gr, 0.0, 1.0), clampf(row_c.b + gr, 0.0, 1.0)))

		var ink := Color(0.84, 0.72, 0.52) if not is_fut else Color(0.66, 0.80, 0.94)
		var accent := Color(0.92, 0.64, 0.32) if not is_fut else Color(0.42, 0.82, 0.78)
		var dark_ink := Color(0.18, 0.12, 0.08) if not is_fut else Color(0.09, 0.14, 0.24)
		if not found:
			ink = Color(0.16, 0.19, 0.24)
			accent = Color(0.22, 0.26, 0.32)
			dark_ink = Color(0.09, 0.10, 0.13)

		match memory_id:
			"memory_room1_past":
				# Cartolina tramonto marino + francobollo
				_draw_rect(img, 12, 10, 72, 44, ink if found else dark_ink)
				if found:
					_draw_rect(img, 14, 12, 68, 22, Color(0.86, 0.56, 0.34))
					_draw_disc(img, 42.0, 31.0, 10.0, 10.0, Color(0.96, 0.82, 0.48))
					_draw_rect(img, 14, 32, 68, 20, Color(0.22, 0.34, 0.46))
					_draw_rect(img, 69, 14, 10, 12, Color(0.68, 0.24, 0.20))
				else:
					_draw_disc(img, 42.0, 31.0, 10.0, 10.0, accent)
			"memory_room1_future":
				# Collare in pelle con campanellino
				_draw_ring(img, 48.0, 30.0, 15.0, 21.0, ink)
				_draw_disc(img, 48.0, 48.0, 7.0, 7.0, accent)
				_draw_rect(img, 47, 46, 2, 7, dark_ink)
			"memory_room2_past":
				# Biglietto di treno piegato vintage
				_draw_rect(img, 18, 18, 60, 28, ink)
				_draw_rect(img, 22, 23, 28, 3, dark_ink)
				_draw_rect(img, 22, 30, 36, 2, dark_ink)
				_draw_rect(img, 22, 36, 22, 2, accent)
				_draw_rect(img, 62, 21, 12, 22, dark_ink)
			"memory_room2_future":
				# Lente d'ingrandimento incrinata
				_draw_ring(img, 42.0, 28.0, 12.0, 16.0, ink)
				for i in range(18):
					_draw_rect(img, 54 + i, 40 + i / 2, 4, 4, accent)
				if found:
					for i in range(14):
						_draw_rect(img, 36 + i / 2, 20 + i, 1, 2, Color(0.84, 0.92, 0.98))
			"memory_room3_past":
				# Ricettario aperto con macchia di te
				_draw_rect(img, 16, 14, 30, 36, ink)
				_draw_rect(img, 50, 14, 30, 36, ink)
				for ry in [22, 28, 34, 40]:
					_draw_rect(img, 21, ry, 20, 2, dark_ink)
					_draw_rect(img, 55, ry, 18, 2, dark_ink)
				_draw_ring(img, 66.0, 38.0, 5.0, 8.0, accent)
			"memory_room3_future":
				# Cucchiaino d'argento tra il muschio
				_draw_disc(img, 30.0, 32.0, 11.0, 7.0, ink)
				_draw_rect(img, 38, 30, 34, 4, ink)
				_draw_disc(img, 58.0, 38.0, 9.0, 6.0, accent)
				_draw_disc(img, 42.0, 26.0, 6.0, 5.0, accent)
			"memory_room4_past":
				# Pentagramma dedicato a Sol
				_draw_rect(img, 12, 14, 72, 36, ink)
				for sy in [21, 26, 31, 36, 41]:
					_draw_rect(img, 16, sy, 64, 1, dark_ink)
				for n in [[28, 36], [42, 31], [56, 26], [68, 21]]:
					_draw_disc(img, float(n[0]), float(n[1]), 3.5, 2.8, accent)
					_draw_rect(img, int(n[0]) + 2, int(n[1]) - 11, 2, 11, accent)
			_:
				# Disco in vinile con puntina
				_draw_disc(img, 44.0, 32.0, 22.0, 22.0, dark_ink if found else ink)
				_draw_ring(img, 44.0, 32.0, 14.0, 15.0, ink if found else dark_ink)
				_draw_ring(img, 44.0, 32.0, 19.0, 20.0, ink if found else dark_ink)
				_draw_disc(img, 44.0, 32.0, 7.0, 7.0, accent)
				_draw_rect(img, 62, 14, 12, 3, ink)
				_draw_rect(img, 60, 16, 3, 20, ink)
		return ImageTexture.create_from_image(img)
	)


static func claw_scratches_decal() -> ImageTexture:
	return _cached("claw_scratches_2056_v1", func() -> ImageTexture:
		var sz := 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.0, 0.0))
		for s_idx in range(4):
			var x0 := 22.0 + float(s_idx) * 16.0
			var curve := -0.04 + float(s_idx) * 0.025
			for step in range(56):
				var t := float(step) / 55.0
				var sy := int(lerpf(14.0, 82.0, t))
				var sx := int(x0 + sin(t * PI) * 8.0 * curve * 18.0 + t * 5.0)
				var taper := sin(t * PI)
				for ox in range(-1, 2):
					var px := clampi(sx + ox, 0, sz - 1)
					var py := clampi(sy, 0, sz - 1)
					var groove_a := (0.62 if ox == 0 else 0.28) * taper
					var col := Color(0.50, 0.46, 0.40, groove_a) if ox == 0 else Color(0.14, 0.14, 0.17, groove_a)
					img.set_pixel(px, py, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func cup_ring_stain() -> ImageTexture:
	return _cached("cup_ring_stain_2056_v1", func() -> ImageTexture:
		var sz := 96
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var v := (float(y) - 48.0) / 42.0
			for x in range(sz):
				var u := (float(x) - 48.0) / 42.0
				var r := sqrt(u * u + v * v)
				var ang := atan2(v, u)
				var ring_r := 0.68 + 0.03 * sin(ang * 3.0)
				var band := exp(-pow((r - ring_r) / 0.068, 2.0))
				var smudge := exp(-pow((r - 0.52) / 0.22, 2.0)) * (0.28 + 0.20 * cos(ang - 0.8))
				var n := 0.80 + 0.20 * _hash2(x, y)
				var alpha := clampf((band * 0.58 + smudge * 0.20) * n, 0.0, 0.62)
				img.set_pixel(x, y, Color(0.16, 0.11, 0.08, alpha))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func parquet_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("parquet", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("parquet_rough_satin_v3", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var row_offsets: Array[int] = [0, 64, 128, 192, 48, 160, 96, 208]
		for y in range(sz):
			var row: int = y / 32
			var ly: int = y % 32
			var off: int = row_offsets[row % 8]
			for x in range(sz):
				var sx: int = (x + off) % sz
				var col_idx: int = sx / 128
				var lx: int = sx % 128
				var seam := ly == 0 or ly == 31 or lx == 0 or lx == 127
				var plank_seed := _hash2(col_idx + 17, row * 7 + 11)
				var rv := clampf(0.68 + plank_seed * 0.18 + (_hash2(x, y) - 0.5) * 0.04, 0.64, 0.88)
				if seam:
					rv = 0.94
				img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func parquet_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("parquet", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("parquet_normal_satin_v3", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var row_offsets: Array[int] = [0, 64, 128, 192, 48, 160, 96, 208]
		for y in range(sz):
			var row: int = y / 32
			var ly: int = y % 32
			var off: int = row_offsets[row % 8]
			for x in range(sz):
				var sx: int = (x + off) % sz
				var col_idx: int = sx / 128
				var lx: int = sx % 128
				var nx := (_hash2(x, y) - 0.5) * 0.04
				var ny := (_hash2(x + 11, y + 7) - 0.5) * 0.04
				if ly == 0 or ly == 1:
					ny -= 0.35
				elif ly == 30 or ly == 31:
					ny += 0.35
				if lx == 0 or lx == 1:
					nx -= 0.30
				elif lx == 126 or lx == 127:
					nx += 0.30
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func parquet_height() -> ImageTexture:
	return _cached("parquet_height_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 1.0))
		return ImageTexture.create_from_image(img)
	)


static func rug_weave_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("rug_woven", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("rug_weave_normal_v2", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var nx := (_hash2(x, y) - 0.5) * 0.05
				var ny := (_hash2(x + 17, y + 43) - 0.5) * 0.05
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func rug_weave_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("rug_woven", "roughness")
	if pbr_r != null:
		return pbr_r
	return textile_roughness()


static func rug_weave_detail() -> Texture2D:
	var pbr_d: Texture2D = try_load_pbr("rug_woven", "albedo")
	if pbr_d != null:
		return pbr_d
	return painterly_detail_albedo()


static func kitchen_tile_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("kitchen_tiles", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("kitchen_tile_rough_pbr_v2", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var lx: int = x % 64
				var ly: int = y % 64
				var grout := lx < 2 or ly < 2 or lx == 63 or ly == 63
				var rv := 0.92 if grout else clampf(0.76 + (_hash2(x / 4, y / 4) - 0.5) * 0.12, 0.68, 0.88)
				img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func kitchen_tile_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("kitchen_tiles", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("kitchen_tile_normal_pbr_v2", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var lx: int = x % 64
				var ly: int = y % 64
				var nx := (_hash2(x / 3, y / 3) - 0.5) * 0.05
				var ny := (_hash2(x / 3 + 19, y / 3 + 7) - 0.5) * 0.05
				if lx <= 3:
					nx -= 0.35
				elif lx >= 61:
					nx += 0.35
				if ly <= 3:
					ny -= 0.35
				elif ly >= 61:
					ny += 0.35
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func kitchen_tile_height() -> ImageTexture:
	return _cached("kitchen_tile_height_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 1.0))
		return ImageTexture.create_from_image(img)
	)


static func piano_dust_roughness() -> ImageTexture:
	return _cached("piano_dust_rough_2056_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var v := float(y) / float(sz)
			for x in range(sz):
				var u := float(x) / float(sz)
				var dust_wave := 0.5 + 0.5 * sin(u * TAU * 2.0 + sin(v * TAU * 2.0) * 1.4)
				var wipe_arc := exp(-pow((v - 0.42 - sin(u * TAU) * 0.14) * 5.2, 2.0))
				var smudge := 0.5 + 0.5 * cos(u * TAU * 3.0 - v * TAU * 2.0)
				var grain := (_hash2(x / 2, y / 2) - 0.5) * 0.08
				var dust := clampf(dust_wave * 0.58 + smudge * 0.34 - wipe_arc * 0.68 + grain, 0.0, 1.0)
				var rv := lerpf(0.20, 0.86, dust)
				img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func velvet_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("fabric_velvet", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("velvet_micro_normal_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var nx := (_hash2(x, y) - 0.5) * 0.16 + sin(float(x) * 0.75) * 0.05
				var ny := (_hash2(x + 31, y + 17) - 0.5) * 0.16 + cos(float(y) * 0.75) * 0.05
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func _clamp_aged_luminance(c: Color, max_lum: float) -> Color:
	var lum: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	if lum > max_lum and lum > 0.0001:
		var k: float = max_lum / lum
		return Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), 1.0)
	return Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0), 1.0)


static func yarn_ball_tex(base_col: Color, aged: bool = false) -> ImageTexture:
	var key := "yarn_ball_%d_%d_%d_%s_v1" % [
		int(round(base_col.r * 255.0)),
		int(round(base_col.g * 255.0)),
		int(round(base_col.b * 255.0)),
		"aged" if aged else "fresh"
	]
	return _cached(key, func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var tint: Color = base_col
		if aged:
			tint = base_col.lerp(Color(0.28, 0.22, 0.24), 0.58)
		var bands: Array[Vector3] = [
			Vector3(2.0, 1.0, 0.2),
			Vector3(-1.0, 3.0, 1.4),
			Vector3(3.0, -2.0, 2.7),
			Vector3(1.0, -2.0, 0.9),
			Vector3(-2.0, -1.0, 3.8),
		]
		for y in range(sz):
			var v: float = float(y) / float(sz)
			for x in range(sz):
				var u: float = float(x) / float(sz)
				var ridge: float = 0.0
				var strand_shade: float = 0.0
				var band_pick: float = 0.0
				for bi in range(bands.size()):
					var b: Vector3 = bands[bi]
					var phase: float = (u * b.x + v * b.y) * TAU + b.z
					var bundle: float = pow(maxf(0.0, 0.5 + 0.5 * sin(phase * 3.0)), 1.35)
					var fine: float = 0.5 + 0.5 * sin(phase * 15.0 + float(bi) * 1.1)
					var h_val: float = bundle * (0.76 + 0.24 * fine)
					if h_val > ridge:
						ridge = h_val
						strand_shade = 0.58 + 0.44 * bundle + (fine - 0.5) * 0.14
						band_pick = float(bi) / float(bands.size())
				var fuzz: float = (_hash2(x, y) - 0.5) * 0.10
				var warm_shift: float = (band_pick - 0.4) * 0.07
				var mult: float = clampf(strand_shade + fuzz, 0.38, 1.08)
				var c := Color(
					clampf((tint.r + warm_shift * 0.8) * mult, 0.0, 0.94),
					clampf((tint.g - warm_shift * 0.25) * mult, 0.0, 0.94),
					clampf((tint.b - warm_shift * 0.35) * mult, 0.0, 0.94),
					1.0
				)
				if aged:
					c = _clamp_aged_luminance(c, 0.24)
				img.set_pixel(x, y, c)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func yarn_ball_normal() -> ImageTexture:
	return _cached("yarn_ball_normal_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var bands: Array[Vector3] = [
			Vector3(2.0, 1.0, 0.2),
			Vector3(-1.0, 3.0, 1.4),
			Vector3(3.0, -2.0, 2.7),
			Vector3(1.0, -2.0, 0.9),
			Vector3(-2.0, -1.0, 3.8),
		]
		var heights: PackedFloat32Array = PackedFloat32Array()
		heights.resize(sz * sz)
		for y in range(sz):
			var v: float = float(y) / float(sz)
			for x in range(sz):
				var u: float = float(x) / float(sz)
				var ridge: float = 0.0
				for bi in range(bands.size()):
					var b: Vector3 = bands[bi]
					var phase: float = (u * b.x + v * b.y) * TAU + b.z
					var bundle: float = pow(maxf(0.0, 0.5 + 0.5 * sin(phase * 3.0)), 1.35)
					var fine: float = 0.5 + 0.5 * sin(phase * 15.0 + float(bi) * 1.1)
					var h_val: float = bundle * (0.76 + 0.24 * fine)
					if h_val > ridge:
						ridge = h_val
				ridge += (_hash2(x, y) - 0.5) * 0.06
				heights[y * sz + x] = ridge
		for y in range(sz):
			var ym: int = (y - 1 + sz) % sz
			var yp: int = (y + 1) % sz
			for x in range(sz):
				var xm: int = (x - 1 + sz) % sz
				var xp: int = (x + 1) % sz
				var dx: float = (heights[y * sz + xp] - heights[y * sz + xm]) * 2.1
				var dy: float = (heights[yp * sz + x] - heights[ym * sz + x]) * 2.1
				var nvec := Vector3(-dx, -dy, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func yarn_cord_tex(base_col: Color, aged: bool = false) -> ImageTexture:
	var key := "yarn_cord_%d_%d_%d_%s_v1" % [
		int(round(base_col.r * 255.0)),
		int(round(base_col.g * 255.0)),
		int(round(base_col.b * 255.0)),
		"aged" if aged else "fresh"
	]
	return _cached(key, func() -> ImageTexture:
		var w := 128
		var h := 64
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var tint: Color = base_col
		if aged:
			# Rosa impolverato/spento con luminanza controllata <= 0.24 nel 2056
			tint = base_col.lerp(Color(0.28, 0.19, 0.21), 0.62)
		for y in range(h):
			var v: float = float(y) / float(h)
			for x in range(w):
				var u: float = float(x) / float(w)
				# Torcitura elicoidale a 2 capi ripetibile lungo u e circonferenza v
				var ply_phase: float = (u * 4.0 + v * 1.0) * TAU
				var ply_ridge: float = pow(maxf(0.0, 0.5 + 0.5 * sin(ply_phase * 2.0)), 0.72)
				var micro_twist: float = 0.5 + 0.5 * sin((u * 12.0 - v * 2.0) * TAU)
				var fuzz: float = (_hash2(x, y) - 0.5) * 0.14
				var shade: float = clampf(0.46 + 0.48 * ply_ridge + 0.12 * micro_twist + fuzz, 0.28, 1.04)
				var c := Color(
					clampf(tint.r * shade, 0.0, 0.92),
					clampf(tint.g * shade, 0.0, 0.92),
					clampf(tint.b * shade, 0.0, 0.92),
					1.0
				)
				if aged:
					c = _clamp_aged_luminance(c, 0.24)
				img.set_pixel(x, y, c)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func brick_wall_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("brick_fireplace", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("brick_normal_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var ly: int = y % 16
			for x in range(sz):
				var lx: int = x % 48
				var nx := (_hash2(x / 2, y / 2) - 0.5) * 0.22
				var ny := (_hash2(x / 2 + 17, y / 2 + 31) - 0.5) * 0.22
				if ly == 2:
					ny -= 0.45
				elif ly == 15:
					ny += 0.45
				if lx == 2:
					nx -= 0.45
				elif lx == 47:
					nx += 0.45
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func brick_wall_height() -> ImageTexture:
	return _cached("brick_height_v1", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 1.0))
		return ImageTexture.create_from_image(img)
	)


static func brick_wall_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("brick_fireplace", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("brick_rough_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var rv := clampf(0.84 + (_hash2(x / 2, y / 2) - 0.5) * 0.12, 0.74, 0.96)
				img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func stone_albedo() -> Texture2D:
	var pbr_a: Texture2D = try_load_pbr("stone_sink", "albedo")
	if pbr_a != null:
		return pbr_a
	return painterly_detail_albedo()


static func stone_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("stone_sink", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("stone_normal_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var pore_x := (_hash2(x / 2, y / 2) - 0.5) * 0.24
				var pore_y := (_hash2(x / 2 + 13, y / 2 + 23) - 0.5) * 0.24
				var nvec := Vector3(pore_x, pore_y, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func stone_height() -> ImageTexture:
	return _cached("stone_height_v1", func() -> ImageTexture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 1.0))
		return ImageTexture.create_from_image(img)
	)


static func stone_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("stone_sink", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("stone_rough_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var rv := clampf(0.84 + (_hash2(x / 3, y / 3) - 0.5) * 0.14, 0.72, 0.96)
				img.set_pixel(x, y, Color(rv, rv, rv, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wallpaper_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("plaster_wall", "normal")
	if pbr_n != null:
		return pbr_n
	return plaster_grain_normal()


static func wallpaper_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("plaster_wall", "roughness")
	if pbr_r != null:
		return pbr_r
	return plaster_grain_roughness()


static func boiserie_normal() -> ImageTexture:
	return _cached("boiserie_normal_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var px: int = x % 128
				var nx := cos(float(x) * 0.24 + sin(float(y) * 0.032) * 1.65) * 0.06
				var ny := (_hash2(x, y) - 0.5) * 0.04
				if px >= 16 and px <= 111 and y >= 28 and y <= 223:
					var d_left := px - 16
					var d_right := 111 - px
					var d_top := y - 28
					var d_bot := 223 - y
					var d_edge := mini(mini(d_left, d_right), mini(d_top, d_bot))
					if d_edge < 6:
						if d_left < 6:
							nx -= 0.42
						elif d_right < 6:
							nx += 0.42
						if d_top < 6:
							ny -= 0.42
						elif d_bot < 6:
							ny += 0.42
					elif d_edge < 11:
						if d_left < 11:
							nx += 0.34
						elif d_right < 11:
							nx -= 0.34
						if d_top < 11:
							ny += 0.34
						elif d_bot < 11:
							ny -= 0.34
				elif y < 14:
					ny += 0.34 if y < 6 else (-0.34 if y >= 11 else 0.0)
				elif y > 236:
					ny -= 0.36 if y < 241 else 0.0
				elif px < 4 or px > 123:
					nx += -0.30 if px < 4 else 0.30
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func boiserie_ao() -> ImageTexture:
	return _cached("boiserie_ao_v1", func() -> ImageTexture:
		var sz := 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var px: int = x % 128
				var ao := 1.0
				if px >= 16 and px <= 111 and y >= 28 and y <= 223:
					var d_left := px - 16
					var d_right := 111 - px
					var d_top := y - 28
					var d_bot := 223 - y
					var d_edge := mini(mini(d_left, d_right), mini(d_top, d_bot))
					if d_edge < 5:
						ao = 0.68
					elif d_edge < 13:
						ao = 0.80
					else:
						ao = 0.96
				elif px < 4 or px > 123:
					ao = 0.72
				elif y > 236:
					ao = 0.76
				elif y < 14 and y >= 10:
					ao = 0.78
				img.set_pixel(x, y, Color(ao, ao, ao, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func cat_fur_detail_normal() -> ImageTexture:
	return _cached("cat_fur_detail_normal_v1", func() -> ImageTexture:
		var sz := 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var v := float(y) / float(sz)
			var va := v * TAU
			for x in range(sz):
				var u := float(x) / float(sz)
				var ua := u * TAU
				# Ciuffi direzionali di pelo 100% seamless (frequenze intere TAU, zero stacchi UV)
				var nx := sin(ua * 16.0 + sin(va * 6.0) * 1.1) * 0.16 + sin(ua * 28.0 - va * 4.0) * 0.08
				var ny := cos(va * 10.0 + sin(ua * 16.0) * 0.7) * 0.06 + (_hash2(x, y) - 0.5) * 0.10
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func cobweb_radial_tex(variant: int = 0) -> ImageTexture:
	var v_idx: int = absi(variant) % 3
	return _cached("cobweb_radial_v1_%d" % v_idx, func() -> ImageTexture:
		var sz: int = 256
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.0, 0.0, 0.0, 0.0))
		var origin := Vector2(0.08, 0.08)
		if v_idx == 1:
			origin = Vector2(0.14, 0.06)
		elif v_idx == 2:
			origin = Vector2(0.06, 0.14)
		var spokes: int = 11 + v_idx
		var base_ang_start: float = 0.04
		var base_ang_end: float = PI * 0.49
		var rings: int = 12
		# Raggi di seta finissimi con lieve variazione di polvere
		var spoke_angs: PackedFloat32Array = PackedFloat32Array()
		for si in range(spokes):
			var t := float(si) / float(maxi(1, spokes - 1))
			var jitter := (sin(float(si) * 4.7 + float(v_idx) * 2.1) * 0.032)
			spoke_angs.append(clampf(lerpf(base_ang_start, base_ang_end, t) + jitter, 0.02, PI * 0.49))
		for y in range(sz):
			var vy := float(y) / float(sz - 1)
			for x in range(sz):
				var vx := float(x) / float(sz - 1)
				var dp := Vector2(vx, vy) - origin
				var dist := dp.length()
				if dist < 0.015 or dist > 0.94:
					continue
				var ang := atan2(dp.y, dp.x)
				if ang < -0.02 or ang > PI * 0.52:
					continue
				var a_val: float = 0.0
				# Fili radiali
				for si in range(spoke_angs.size()):
					var sang := spoke_angs[si]
					var perp_d := absf(ang - sang) * dist
					if perp_d < 0.0046:
						var s_w := 1.0 - smoothstep(0.0008, 0.0042, perp_d)
						a_val = maxf(a_val, s_w * 0.85)
				# Archi catenari tra raggi adiacenti
				for ri in range(rings):
					var rr := 0.09 + pow(float(ri) / float(rings - 1), 1.32) * 0.78
					# Trova il settore tra raggi
					for si in range(spoke_angs.size() - 1):
						var a0 := spoke_angs[si]
						var a1 := spoke_angs[si + 1]
						if ang >= a0 and ang <= a1:
							var u_sec := (ang - a0) / maxf(0.001, a1 - a0)
							var sag := sin(u_sec * PI) * (0.018 + rr * 0.048)
							var r_target := rr - sag
							var ring_d := absf(dist - r_target)
							if ring_d < 0.0044:
								var r_w := 1.0 - smoothstep(0.0007, 0.0040, ring_d)
								var gap_skip := _hash2(si * 13 + ri * 7, v_idx + 11)
								var broken_mask := 1.0 if (gap_skip > 0.14 or ri < 4) else 0.0
								a_val = maxf(a_val, r_w * 0.72 * broken_mask)
							break
				if a_val <= 0.002:
					continue
				var edge_fade := 1.0 - smoothstep(0.68, 0.93, dist)
				var dust_mod := 0.72 + 0.28 * _hash2(x / 3, y / 3 + v_idx * 41)
				var final_a := clampf(a_val * edge_fade * dust_mod * 0.28, 0.0, 0.28)
				var tone := 0.76 + 0.08 * _hash2(x, y)
				img.set_pixel(x, y, Color(tone * 0.96, tone, clampf(tone * 1.05, 0.0, 0.92), final_a))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func soot_stain_decal() -> ImageTexture:
	return _cached("soot_stain_decal_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var vy := float(y) / float(sz - 1) # 0=alto, 1=basso
			for x in range(sz):
				var vx := float(x) / float(sz - 1)
				var dx := (vx - 0.5) * 2.0
				var up_t := 1.0 - vy
				# Fumo morbido che sale e si allarga leggermente verso l'alto
				var plume_w := 0.48 + up_t * 0.42
				var radial := absf(dx) / plume_w
				var n1 := _hash2(int(vx * 18.0), int(vy * 22.0))
				var n2 := sin(vx * 14.0 + n1 * 2.4) * 0.5 + 0.5
				var vert := smoothstep(0.0, 0.16, vy) * (1.0 - smoothstep(0.32, 0.98, up_t))
				var horiz := 1.0 - smoothstep(0.28, 1.0, radial + (n2 - 0.5) * 0.24)
				var soft_a := clampf(vert * horiz * (0.68 + n1 * 0.32) * 0.62, 0.0, 0.62)
				img.set_pixel(x, y, Color(0.045, 0.042, 0.046, soft_a))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wood_wear_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("wood_walnut", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("antiplastic_wood_wear_rough_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var vy: float = (float(y) / float(sz)) * TAU
			for x in range(sz):
				var vx: float = (float(x) / float(sz)) * TAU
				var streak: float = sin(vy * 7.0 + sin(vx * 2.0) * 1.4) * 0.045 + cos(vy * 15.0 - vx * 1.0) * 0.025
				var fine: float = (_hash2(x, y) - 0.5) * 0.045
				var r: float = clampf(0.80 + streak + fine, 0.68, 0.92)
				img.set_pixel(x, y, Color(r, r, r, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func plaster_grain_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("plaster_wall", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("antiplastic_plaster_grain_rough_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var sand: float = (_hash2(x / 2, y / 2) - 0.5) * 0.065 + (_hash2(x, y) - 0.5) * 0.045
				var r: float = clampf(0.90 + sand, 0.80, 0.97)
				img.set_pixel(x, y, Color(r, r, r, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func plaster_grain_normal() -> Texture2D:
	var pbr_n: Texture2D = try_load_pbr("plaster_wall", "normal")
	if pbr_n != null:
		return pbr_n
	return _cached("antiplastic_plaster_grain_normal_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var nx: float = (_hash2(x / 2, y / 2) - 0.5) * 0.16 + (_hash2(x, y) - 0.5) * 0.10
				var ny: float = (_hash2(x / 2 + 31, y / 2 + 17) - 0.5) * 0.16 + (_hash2(x + 13, y + 29) - 0.5) * 0.10
				var nvec := Vector3(nx, ny, 1.0).normalized()
				img.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func textile_roughness() -> Texture2D:
	var pbr_r: Texture2D = try_load_pbr("fabric_velvet", "roughness")
	if pbr_r != null:
		return pbr_r
	return _cached("antiplastic_textile_rough_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			for x in range(sz):
				var fine: float = (_hash2(x, y) - 0.5) * 0.036
				var r: float = clampf(0.94 + fine, 0.88, 0.98)
				img.set_pixel(x, y, Color(r, r, r, 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func painterly_detail_albedo() -> ImageTexture:
	return _cached("antiplastic_painterly_detail_v1", func() -> ImageTexture:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		for y in range(sz):
			var vy: float = (float(y) / float(sz)) * TAU
			for x in range(sz):
				var vx: float = (float(x) / float(sz)) * TAU
				var wash: float = sin(vx * 2.0 + sin(vy * 3.0) * 0.8) * 0.024 + cos(vy * 2.0 - vx * 1.0) * 0.018
				var grain: float = (_hash2(x / 2, y / 2) - 0.5) * 0.028 + (_hash2(x, y) - 0.5) * 0.020
				var base_v: float = clampf(0.955 + wash + grain, 0.89, 1.0)
				img.set_pixel(x, y, Color(base_v, base_v * 0.996, clampf(base_v * 0.992, 0.88, 1.0), 1.0))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)
