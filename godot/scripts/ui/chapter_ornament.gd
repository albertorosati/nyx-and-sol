extends Control
class_name ChapterOrnament

## Cornice procedurale in filigrana d'ottone per le tavole di capitolo (Stanze I-IV)
## e le schermate illustrate d'epoca. Zero texture esterne, mouse_filter = IGNORE.

var room_id: String = "room1"
var reveal: float = 1.0:
	set(v):
		reveal = clampf(v, 0.0, 1.0)
		queue_redraw()
var brass_color: Color = Color(0.84, 0.70, 0.45, 0.56)
var accent_color: Color = Color(0.94, 0.82, 0.56, 0.78)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_room_id: String, p_brass: Color = Color(0.84, 0.70, 0.45, 0.56), p_accent: Color = Color(0.94, 0.82, 0.56, 0.78)) -> void:
	room_id = p_room_id
	brass_color = p_brass
	accent_color = p_accent
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 120.0 or h < 90.0 or reveal <= 0.01:
		return

	var pad_x: float = clampf(w * 0.08, 28.0, 96.0)
	var pad_y: float = clampf(h * 0.11, 24.0, 74.0)
	var rect := Rect2(Vector2(pad_x, pad_y), Vector2(w - pad_x * 2.0, h - pad_y * 2.0))
	var inner := rect.grow(-8.0)

	var col := Color(brass_color.r, brass_color.g, brass_color.b, brass_color.a * reveal)
	var col_soft := Color(brass_color.r, brass_color.g, brass_color.b, brass_color.a * 0.46 * reveal)
	var col_acc := Color(accent_color.r, accent_color.g, accent_color.b, accent_color.a * reveal)

	# Doppio filetto in ottone sottile
	draw_rect(rect, col, false, 1.2)
	draw_rect(inner, col_soft, false, 0.8)

	# Ornamenti angolari simmetrici (staffe Art-Deco + rombi + archetti)
	var c_len: float = 22.0
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.position.x, rect.end.y),
		rect.end,
	]
	var dirs: Array[Vector2] = [
		Vector2(1.0, 1.0),
		Vector2(-1.0, 1.0),
		Vector2(1.0, -1.0),
		Vector2(-1.0, -1.0),
	]
	for i in range(4):
		var cp: Vector2 = corners[i]
		var dv: Vector2 = dirs[i]
		# Staffe a L esterna + interna
		draw_line(cp + Vector2(0.0, dv.y * 2.0), cp + Vector2(dv.x * c_len, dv.y * 2.0), col_acc, 1.5)
		draw_line(cp + Vector2(dv.x * 2.0, 0.0), cp + Vector2(dv.x * 2.0, dv.y * c_len), col_acc, 1.5)
		# Piccolo arco floreale d'angolo
		var arc_center := cp + Vector2(dv.x * 16.0, dv.y * 16.0)
		var base_ang: float = atan2(-dv.y, -dv.x)
		draw_arc(arc_center, 9.0, base_ang - 0.72, base_ang + 0.72, 12, col, 1.0)
		# Rombo d'ottone sull'angolo interno
		var dpt := cp + Vector2(dv.x * 8.0, dv.y * 8.0)
		_draw_diamond(dpt, 3.2, col_acc)

	# Medaglione / stemma botanico o musicale distinto per stanza in alto
	var cx: float = w * 0.5
	var top_y: float = rect.position.y
	var bot_y: float = rect.end.y

	# Piccolo spazio vuoto attorno al fregio centrale superiore (decorato con rombi laterali)
	_draw_crest_flanks(cx, top_y, 56.0, col, col_acc)
	_draw_room_crest(Vector2(cx, top_y), col_acc, col)

	# Fregio speculare discreto sul bordo inferiore
	_draw_crest_flanks(cx, bot_y, 38.0, col_soft, col_acc)
	_draw_diamond(Vector2(cx, bot_y), 4.0, col_acc)
	draw_arc(Vector2(cx, bot_y), 9.0, 0.0, TAU, 16, col_soft, 0.9)


func _draw_diamond(center: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r, 0.0),
	])
	draw_colored_polygon(pts, col)


func _draw_crest_flanks(cx: float, y: float, span: float, col: Color, col_acc: Color) -> void:
	draw_line(Vector2(cx - span, y), Vector2(cx - 24.0, y), col, 1.1)
	draw_line(Vector2(cx + 24.0, y), Vector2(cx + span, y), col, 1.1)
	_draw_diamond(Vector2(cx - span - 5.0, y), 2.4, col_acc)
	_draw_diamond(Vector2(cx + span + 5.0, y), 2.4, col_acc)


func _draw_room_crest(center: Vector2, col_acc: Color, col_soft: Color) -> void:
	# Medaglione ovale leggero
	draw_circle(center, 15.0, Color(0.055, 0.058, 0.078, 0.92 * reveal))
	draw_arc(center, 15.0, 0.0, TAU, 24, col_soft, 1.0)
	match room_id:
		"room1":
			# Salotto: fiamma del focolare + due foglie d'edera simmetriche
			var flame := PackedVector2Array([
				center + Vector2(0.0, -8.5),
				center + Vector2(4.5, -1.5),
				center + Vector2(3.2, 5.2),
				center + Vector2(0.0, 6.8),
				center + Vector2(-3.2, 5.2),
				center + Vector2(-4.5, -1.5),
			])
			draw_polyline(flame, col_acc, 1.3)
			draw_line(flame[flame.size() - 1], flame[0], col_acc, 1.3)
			_draw_diamond(center + Vector2(0.0, 1.8), 2.0, col_acc)
			draw_arc(center + Vector2(-7.5, 2.0), 4.5, -1.2, 0.9, 8, col_soft, 1.0)
			draw_arc(center + Vector2(7.5, 2.0), 4.5, PI - 0.9, PI + 1.2, 8, col_soft, 1.0)
		"room2":
			# Studio: libro aperto + piuma stilizzata
			draw_arc(center + Vector2(-4.5, 4.5), 6.2, PI + 0.35, TAU - 0.25, 10, col_acc, 1.2)
			draw_arc(center + Vector2(4.5, 4.5), 6.2, PI + 0.25, TAU - 0.35, 10, col_acc, 1.2)
			draw_line(center + Vector2(0.0, -1.5), center + Vector2(0.0, 6.2), col_acc, 1.1)
			draw_line(center + Vector2(-5.5, -8.2), center + Vector2(4.2, -1.2), col_soft, 1.1)
			draw_arc(center + Vector2(-2.2, -5.2), 5.0, -2.5, -0.8, 8, col_acc, 1.0)
		"room3":
			# Cucina: rametto botanico + piccole foglie gemelle
			draw_line(center + Vector2(0.0, 8.0), center + Vector2(0.0, -8.0), col_acc, 1.2)
			for i in range(3):
				var ly: float = 4.0 - float(i) * 4.5
				draw_line(center + Vector2(0.0, ly), center + Vector2(-5.5, ly - 3.2), col_acc, 1.1)
				draw_line(center + Vector2(0.0, ly), center + Vector2(5.5, ly - 3.2), col_acc, 1.1)
				_draw_diamond(center + Vector2(-6.2, ly - 3.8), 1.4, col_soft)
				_draw_diamond(center + Vector2(6.2, ly - 3.8), 1.4, col_soft)
		"room4":
			# Sala Musica: lira/pentagramma + mini tasti di pianoforte
			for s in range(3):
				var sy: float = -4.8 + float(s) * 3.0
				draw_line(center + Vector2(-8.0, sy), center + Vector2(8.0, sy), col_soft, 0.85)
			draw_line(center + Vector2(-4.2, 6.5), center + Vector2(-4.2, -7.2), col_acc, 1.2)
			draw_line(center + Vector2(4.2, 6.5), center + Vector2(4.2, -4.5), col_acc, 1.2)
			draw_line(center + Vector2(-4.2, -7.2), center + Vector2(4.2, -4.5), col_acc, 1.35)
			draw_circle(center + Vector2(-5.4, 6.2), 2.1, col_acc)
			draw_circle(center + Vector2(3.0, 6.2), 2.1, col_acc)
		_:
			_draw_diamond(center, 5.2, col_acc)
			draw_arc(center, 9.0, 0.0, TAU, 16, col_soft, 0.9)
