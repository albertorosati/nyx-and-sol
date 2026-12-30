extends PanelContainer
class_name AchievementsToast

## Toast cozy-noir a comparsa dall'angolo in alto a destra per lo sblocco obiettivi.
## mouse_filter = MOUSE_FILTER_IGNORE, durata 3.8s, silenzioso nelle modalita CLI.

const CN_BG := Color(0.063, 0.075, 0.102, 0.94)
const CN_BORDER := Color(0.92, 0.76, 0.44, 0.88)
const CN_TEXT := Color(0.95, 0.90, 0.82)
const CN_MUTED := Color(0.80, 0.74, 0.66)
const CN_ACCENT := Color(0.95, 0.80, 0.46)

var _tag_lbl: Label
var _title_lbl: Label
var _desc_lbl: Label
var _tween: Tween
var _queue: Array[String] = []
var _showing: bool = false
var _base_top: float = 22.0
var _font: Font = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(editorial_font: Font = null) -> void:
	_font = editorial_font
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -332.0
	offset_right = -18.0
	offset_top = -110.0
	offset_bottom = -20.0
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = CN_BG
	sb.border_color = CN_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 11
	sb.content_margin_bottom = 11
	add_theme_stylebox_override(&"panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	var badge := _PawBadge.new()
	badge.custom_minimum_size = Vector2(36, 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	_tag_lbl = Label.new()
	_tag_lbl.add_theme_font_size_override(&"font_size", 10)
	_tag_lbl.add_theme_color_override(&"font_color", CN_ACCENT)
	_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_tag_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override(&"font_size", 15)
	_title_lbl.add_theme_color_override(&"font_color", CN_TEXT)
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font != null:
		_title_lbl.add_theme_font_override(&"font", _font)
	col.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.add_theme_font_size_override(&"font_size", 11)
	_desc_lbl.add_theme_color_override(&"font_color", CN_MUTED)
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_desc_lbl)


func enqueue(achievement_id: String) -> void:
	_queue.append(achievement_id)
	if not _showing:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		visible = false
		return
	_showing = true
	var aid: String = _queue.pop_front()
	_tag_lbl.text = Loc.t("ach_toast_tag")
	_title_lbl.text = AchievementsManager.get_title(aid)
	_desc_lbl.text = AchievementsManager.get_description(aid)
	visible = true
	modulate.a = 0.0
	position.y = -98.0
	AudioEngine.play_achievement_chime()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position:y", _base_top, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(3.8)
	_tween.tween_property(self, "position:y", -98.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_show_next)


class _PawBadge extends Control:
	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 16.0, Color(0.14, 0.12, 0.10, 0.95))
		draw_arc(c, 16.0, 0.0, TAU, 24, Color(0.92, 0.76, 0.44, 0.90), 1.4)
		var g := Color(0.95, 0.80, 0.46, 0.96)
		# Cuscinetto centrale + 3 dita stilizzate
		draw_circle(c + Vector2(0.0, 3.2), 5.0, g)
		draw_circle(c + Vector2(-5.8, -3.2), 2.5, g)
		draw_circle(c + Vector2(0.0, -6.2), 2.7, g)
		draw_circle(c + Vector2(5.8, -3.2), 2.5, g)
