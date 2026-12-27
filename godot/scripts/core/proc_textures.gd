class_name ProcTextures
extends RefCounted

## Generatore procedurale di ImageTexture per Nyx & Sol (zero file esterni mancanti).
## Produce parquet, piastrelle cotto, carta da parati anni '50 (integra e strappata),
## tappeto da salotto, spartiti, poster da concerto, calendario 1956/1958 e ragnatele.

static var _cache: Dictionary = {}


static func _cached(key: String, builder: Callable) -> ImageTexture:
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var tex: ImageTexture = builder.call()
	_cache[key] = tex
	return tex


static func parquet() -> ImageTexture:
	return _cached("parquet", func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.54, 0.36, 0.21))
		for y in range(256):
			var row: int = y / 32
			var offset: int = (row % 2) * 64
			for x in range(256):
				var seam_y := (y % 32) == 0
				var seam_x := ((x + offset) % 128) == 0
				var grain: float = sin(float(x) * 0.11 + float(row) * 1.9) * 0.035 + sin(float(y) * 0.45) * 0.015
				var col := Color(0.56 + grain, 0.37 + grain * 0.7, 0.22 + grain * 0.5)
				if (row + ((x + offset) / 128)) % 2 == 0:
					col = col.darkened(0.06)
				if seam_x or seam_y:
					col = Color(0.24, 0.15, 0.09)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func kitchen_tile() -> ImageTexture:
	return _cached("kitchen_tile", func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			for x in range(256):
				var tx: int = x / 64
				var ty: int = y / 64
				var grout := (x % 64) < 3 or (y % 64) < 3
				var col := Color(0.68, 0.38, 0.25) if (tx + ty) % 2 == 0 else Color(0.74, 0.46, 0.31)
				if grout:
					col = Color(0.38, 0.32, 0.27)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func wallpaper_1956(aged: bool) -> ImageTexture:
	var key := "wp_2056" if aged else "wp_1956"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var base := Color(0.55, 0.51, 0.45) if aged else Color(0.88, 0.81, 0.69)
		img.fill(base)
		for y in range(256):
			for x in range(256):
				var col := base
				if (x % 24) < 7:
					col = col.darkened(0.07 if not aged else 0.10)
				# Motivo romboidale anni '50
				var gx: int = (x % 32) - 16
				var gy: int = (y % 32) - 16
				if absi(gx) + absi(gy) == 10:
					col = col.darkened(0.14)
				if aged:
					# Macchie di umidità dall'alto
					var drip: float = sin(float(x) * 0.08) * 28.0 + 54.0
					if float(y) < drip:
						col = col.lerp(Color(0.24, 0.22, 0.19), 0.45 * (1.0 - float(y) / maxf(1.0, drip)))
					# Strappo con intonaco grezzo scoperto
					var dx1 := float(x - 84)
					var dy1 := float(y - 122)
					var dx2 := float(x - 196)
					var dy2 := float(y - 178)
					if dx1 * dx1 + dy1 * dy1 < 640.0 or dx2 * dx2 + dy2 * dy2 < 480.0:
						col = Color(0.42, 0.41, 0.39)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func salon_rug() -> ImageTexture:
	return _cached("salon_rug", func() -> ImageTexture:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		for y in range(256):
			for x in range(256):
				var edge := mini(mini(x, 255 - x), mini(y, 255 - y))
				var col := Color(0.44, 0.13, 0.17)
				if edge < 10:
					col = Color(0.55, 0.18, 0.22)
				elif edge < 20:
					col = Color(0.78, 0.61, 0.34)
				elif edge < 28:
					col = Color(0.16, 0.20, 0.27)
				elif edge < 32:
					col = Color(0.82, 0.68, 0.40)
				else:
					var dx := (float(x) - 128.0) / 68.0
					var dy := (float(y) - 128.0) / 50.0
					var d := dx * dx + dy * dy
					if d < 0.18:
						col = Color(0.32, 0.10, 0.14)
					elif d < 0.42:
						col = Color(0.74, 0.54, 0.28)
					elif d < 0.95:
						col = Color(0.56, 0.18, 0.22)
					elif d < 1.08:
						col = Color(0.83, 0.67, 0.39)
				img.set_pixel(x, y, col)
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	)


static func sheet_music(aged: bool) -> ImageTexture:
	var key := "sheet_2056" if aged else "sheet_1956"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 96, false, Image.FORMAT_RGBA8)
		var bg := Color(0.76, 0.68, 0.52) if aged else Color(0.96, 0.93, 0.86)
		img.fill(bg)
		var ink := Color(0.30, 0.24, 0.17) if aged else Color(0.14, 0.11, 0.09)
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


static func calendar_tex(is_1958: bool) -> ImageTexture:
	var key := "cal_1958" if is_1958 else "cal_1956"
	return _cached(key, func() -> ImageTexture:
		var img := Image.create(128, 160, false, Image.FORMAT_RGBA8)
		var paper := Color(0.80, 0.72, 0.54) if is_1958 else Color(0.96, 0.92, 0.84)
		var header := Color(0.55, 0.24, 0.22) if is_1958 else Color(0.72, 0.18, 0.20)
		img.fill(paper)
		for y in range(44):
			for x in range(128):
				img.set_pixel(x, y, header)
		# Griglia giorni
		for row in range(5):
			for col in range(7):
				var x0 := 12 + col * 15
				var y0 := 56 + row * 18
				for dy in range(6):
					for dx in range(6):
						img.set_pixel(x0 + dx, y0 + dy, Color(0.22, 0.18, 0.15))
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
					var alpha: float = (1.0 - r / 64.0) * 0.72
					img.set_pixel(x, y, Color(0.82, 0.86, 0.92, alpha))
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
