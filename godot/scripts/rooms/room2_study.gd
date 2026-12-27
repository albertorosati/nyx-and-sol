class_name Room2Study
extends RoomBase

## Stanza 2: Lo Studio (1956 / 2056)
## Meccanismo 100% realistico a contrappeso:
## Sol (1956) graffia la corda di canapa alla base sinistra -> il contrappeso d'ottone trascina
## la scala dalla campata Centro a Destra -> Sol spinge il libro rosso ->
## Nyx (2056) sale su Sinistra via mensole imbarcate (quaderno), poi sale su Destra/Centro e libera il contrappeso!

const BAY_TOP_Y: float = 2.04
const BOOKCASE_Z: float = -4.55
const LADDER_X: Dictionary = {"left": -3.36, "center": 0.0, "right": 3.36}

var _ladder_node: Node3D
var _counterweight_pulley: Node3D
var _tether_rope: Node3D
var _red_book_top: Node3D
var _red_book_floor: Node3D
var _sagging_shelves_2056: Node3D
var _folio_stack_1956: Node3D
var _snagged_cw_2056: Node3D
var _pendulum_pivot: Node3D
var _ladder_cur_x: float = 0.0


func build_room() -> void:
	room_width = 12.6
	room_depth = 10.4
	spawn_sol = Vector3(-2.05, 0.0, 2.55)
	spawn_nyx = Vector3(2.35, 0.0, 2.55)
	exit_door_pos = Vector3(5.58, 0.0, -1.65)

	var hw := room_width * 0.5
	var hd := room_depth * 0.5

	var floor_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.72, 0.52, 0.34), 0.58, 0.04, ProcTextures.parquet()))
	floor_m.uv1_scale = Vector3(4.0, 3.2, 1.0)
	var walnut := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.36, 0.21, 0.13), 0.56))
	var mahog := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.28, 0.14, 0.09), 0.48))
	var wall_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.42, 0.36, 0.28), 0.88))
	var brass := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color(0.84, 0.66, 0.28), 0.28, 0.86))
	var green_lamp := MeshKit.mat(Color(0.18, 0.62, 0.34), 0.22, 0.05, null, Color(0.20, 0.78, 0.38), 0.9)

	MeshKit.plane(self, Vector2(room_width, room_depth), Vector3.ZERO, floor_m)
	MeshKit.box(self, Vector3(room_width + 0.72, 0.36, room_depth + 0.72), Vector3(0, -0.21, 0), walnut)
	MeshKit.box(self, Vector3(room_width + 0.6, 4.15, 0.36), Vector3(0, 2.075, -hd - 0.18), wall_m)
	MeshKit.box(self, Vector3(0.36, 4.15, room_depth + 0.4), Vector3(-hw - 0.18, 2.075, 0), wall_m)
	MeshKit.box(self, Vector3(room_width + 0.72, 0.34, 0.36), Vector3(0, 0.17, hd + 0.18), walnut)
	MeshKit.box(self, Vector3(0.36, 0.34, room_depth + 0.5), Vector3(hw + 0.18, 0.17, 0), walnut)

	# Tappeto dello studio
	var rug_m := MeshKit.register_ageable(ageable_materials, MeshKit.mat(Color.WHITE, 0.92, 0.0, ProcTextures.salon_rug()))
	MeshKit.plane(self, Vector2(5.1, 4.0), Vector3(0.2, 0.015, 1.32), rug_m)

	# Doppia porta d'uscita sul lato Est
	exit_door_rig = MeshKit.build_exit_door(self, Vector3(hw - 0.08, 0.0, -1.65), -PI * 0.5)

	# Libreria a 3 campate (Sinistra -3.36, Centro 0.0, Destra +3.36)
	MeshKit.box(self, Vector3(10.3, BAY_TOP_Y, 1.06), Vector3(0.0, BAY_TOP_Y * 0.5, BOOKCASE_Z), mahog)
	# Pilastri divisori
	MeshKit.box(self, Vector3(0.38, 3.6, 1.18), Vector3(-1.68, 1.8, BOOKCASE_Z + 0.02), walnut)
	MeshKit.box(self, Vector3(0.38, 3.6, 0.44), Vector3(1.68, 1.8, -4.88), walnut)

	# Binario d'ottone scorrevole + carrucola destra + pesante contrappeso d'ottone
	MeshKit.cyl(self, 0.028, 0.028, 9.6, Vector3(0.0, 1.98, -3.22), brass, Vector3(0, 0, PI * 0.5))
	MeshKit.cyl(self, 0.12, 0.12, 0.06, Vector3(4.78, 1.98, -3.22), brass, Vector3(PI * 0.5, 0, 0))
	_counterweight_pulley = Node3D.new()
	_counterweight_pulley.position = Vector3(4.78, 1.48, -3.22)
	add_child(_counterweight_pulley)
	MeshKit.cyl(_counterweight_pulley, 0.14, 0.16, 0.42, Vector3.ZERO, brass)

	# Scala di legno mobile (parte al Centro, scorre a Destra quando la corda viene recisa!)
	_ladder_node = Node3D.new()
	_ladder_node.position = Vector3(0.0, 0.0, -3.58)
	add_child(_ladder_node)
	for lx in [-0.36, 0.36]:
		MeshKit.box(_ladder_node, Vector3(0.07, 2.25, 0.09), Vector3(lx, 1.08, 0), walnut, Vector3(-0.34, 0, 0))
	for step in range(5):
		var t := float(step) / 4.0
		MeshKit.box(_ladder_node, Vector3(0.74, 0.05, 0.16), Vector3(0, 0.32 + t * 1.42, 0.32 - t * 0.68), walnut)

	# Corda di canapa tesa alla base sinistra della campata centrale (-1.35, -3.16)
	_tether_rope = Node3D.new()
	add_child(_tether_rope)
	var hemp := MeshKit.mat(Color(0.78, 0.65, 0.42), 0.92)
	MeshKit.cyl(_tether_rope, 0.022, 0.022, 1.35, Vector3(-0.68, 0.48, -3.16), hemp, Vector3(0, 0, PI * 0.5))
	MeshKit.sphere(_tether_rope, 0.06, Vector3(-1.35, 0.48, -3.16), brass)

	# Quaderno aperto su Sinistra (-3.36, 2.05, -4.55)
	var nb_mat := MeshKit.mat(Color.WHITE, 0.85, 0.0, ProcTextures.sheet_music(true))
	MeshKit.box(self, Vector3(0.54, 0.03, 0.38), Vector3(-3.36, BAY_TOP_Y + 0.02, BOOKCASE_Z), nb_mat)

	# Sgabello di lettura a sinistra + mensole imbarcate 2056 per salire su Sinistra
	MeshKit.box(self, Vector3(0.86, 0.48, 0.78), Vector3(-4.82, 0.24, -2.62), walnut)
	_sagging_shelves_2056 = Node3D.new()
	_sagging_shelves_2056.visible = false
	add_child(_sagging_shelves_2056)
	MeshKit.box(_sagging_shelves_2056, Vector3(0.92, 0.08, 0.78), Vector3(-4.52, 0.98, -3.44), walnut, Vector3(0.06, 0, -0.05))
	MeshKit.box(_sagging_shelves_2056, Vector3(0.92, 0.08, 0.78), Vector3(-4.22, 1.50, -4.04), walnut, Vector3(0.05, 0, -0.04))

	# Pile di fascicoli 1956 sul cornicione Destra-Centro
	_folio_stack_1956 = Node3D.new()
	add_child(_folio_stack_1956)
	MeshKit.box(_folio_stack_1956, Vector3(0.58, 0.56, 0.62), Vector3(1.68, BAY_TOP_Y + 0.28, -4.12), mahog)

	# Libro rosso evidenziato su Destra (+3.36, 2.04, -4.55) -> cade a terra
	var red_book_m := MeshKit.mat(Color(0.76, 0.16, 0.18), 0.52, 0.05, null, Color(0.35, 0.06, 0.06), 0.25)
	_red_book_top = Node3D.new()
	_red_book_top.position = Vector3(3.36, BAY_TOP_Y + 0.14, BOOKCASE_Z)
	add_child(_red_book_top)
	MeshKit.box(_red_book_top, Vector3(0.28, 0.28, 0.36), Vector3.ZERO, red_book_m)

	_red_book_floor = Node3D.new()
	_red_book_floor.position = Vector3(3.36, 0.06, -3.15)
	_red_book_floor.visible = false
	add_child(_red_book_floor)
	MeshKit.box(_red_book_floor, Vector3(0.34, 0.08, 0.28), Vector3.ZERO, red_book_m, Vector3(0, 0.42, 0))

	# Contrappeso incastrato sulla campata Centro nel 2056
	_snagged_cw_2056 = Node3D.new()
	_snagged_cw_2056.position = Vector3(0.0, BAY_TOP_Y + 0.18, BOOKCASE_Z)
	_snagged_cw_2056.visible = false
	add_child(_snagged_cw_2056)
	MeshKit.cyl(_snagged_cw_2056, 0.13, 0.15, 0.34, Vector3.ZERO, brass)

	# Scrivania centrale con lampada verde da banchiere + poltrona
	MeshKit.box(self, Vector3(2.22, 0.74, 1.14), Vector3(0.2, 0.37, 1.25), mahog)
	MeshKit.cyl(self, 0.08, 0.10, 0.28, Vector3(-0.55, 0.88, 1.05), brass)
	MeshKit.box(self, Vector3(0.34, 0.14, 0.22), Vector3(-0.55, 1.04, 1.05), green_lamp)
	MeshKit.box(self, Vector3(0.82, 0.46, 0.78), Vector3(0.22, 0.23, 2.26), walnut)

	# Orologio a pendolo alto a Ovest
	MeshKit.box(self, Vector3(0.68, 2.65, 0.54), Vector3(-5.78, 1.325, 0.65), mahog)
	MeshKit.cyl(self, 0.22, 0.22, 0.06, Vector3(-5.42, 2.15, 0.65), brass, Vector3(0, 0, PI * 0.5))
	_pendulum_pivot = Node3D.new()
	_pendulum_pivot.position = Vector3(-5.44, 1.65, 0.65)
	add_child(_pendulum_pivot)
	MeshKit.cyl(_pendulum_pivot, 0.014, 0.014, 0.82, Vector3(0, -0.41, 0), brass)
	MeshKit.sphere(_pendulum_pivot, 0.085, Vector3(0, -0.82, 0), brass)

	# Luci
	for lp in [Vector3(-0.55, 1.45, 1.05), Vector3(2.2, 2.6, -2.0)]:
		var pl := OmniLight3D.new()
		pl.position = lp
		pl.light_color = Color(0.85, 1.0, 0.72) if lp.x < 0.0 else Color(1.0, 0.76, 0.44)
		pl.omni_range = 10.0
		add_child(pl)
		warm_lights.append(pl)

	var ml := OmniLight3D.new()
	ml.position = Vector3(-1.8, 3.1, -2.5)
	ml.light_color = Color(0.52, 0.74, 1.0)
	ml.omni_range = 13.0
	add_child(ml)
	moon_lights.append(ml)

	_add_cobweb(Vector3(-hw + 0.65, 3.35, -hd + 0.65), PI * 0.25)
	_add_cobweb(Vector3(4.8, 3.35, -hd + 0.55), -0.35)

	era_props = EraProps.new()
	era_props.build_for_room("room2", ageable_materials)
	add_child(era_props)


func get_static_platforms() -> Array[Dictionary]:
	return [
		{"x": -3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 0.0, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 3.36, "z": BOOKCASE_Z, "w": 2.68, "d": 1.16, "top_y": BAY_TOP_Y},
		{"x": 1.68, "z": -4.16, "w": 1.82, "d": 0.74, "top_y": BAY_TOP_Y},
		{"x": 0.2, "z": 1.25, "w": 2.26, "d": 1.18, "top_y": 0.74},
		{"x": 0.22, "z": 2.26, "w": 0.86, "d": 0.82, "top_y": 0.46},
		{"x": -4.82, "z": -2.62, "w": 0.92, "d": 0.84, "top_y": 0.48},
	]


func get_dynamic_platforms(cat_id: String, state: Dictionary) -> Array[Dictionary]:
	var stop := String(state.get("ladder_stop", "center"))
	var lx := float(LADDER_X.get(stop, 0.0))
	var list: Array[Dictionary] = [
		{"x": lx, "z": -3.26, "w": 1.08, "d": 0.72, "top_y": 0.54},
		{"x": lx, "z": -3.58, "w": 1.08, "d": 0.72, "top_y": 1.08},
		{"x": lx, "z": -3.90, "w": 1.08, "d": 0.74, "top_y": 1.60},
	]
	if cat_id == "nyx":
		list.append({"x": -4.52, "z": -3.44, "w": 0.98, "d": 0.84, "top_y": 1.02})
		list.append({"x": -4.22, "z": -4.04, "w": 0.98, "d": 0.84, "top_y": 1.54})
	return list


func get_solid_colliders(cat_id: String, _state: Dictionary) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = [
		{"x": 0.0, "z": BOOKCASE_Z - 0.08, "w": 10.4, "d": 0.96, "max_y": BAY_TOP_Y - 0.16},
		{"x": -1.68, "z": BOOKCASE_Z + 0.02, "w": 0.46, "d": 1.24, "max_y": 4.1},
		{"x": 1.68, "z": -4.88, "w": 0.44, "d": 0.44, "max_y": 4.1},
		{"x": 0.2, "z": 1.25, "w": 2.18, "d": 1.10, "max_y": 0.58},
		{"x": -5.78, "z": 0.65, "w": 0.72, "d": 0.58, "max_y": 2.65},
	]
	if cat_id == "sol":
		boxes.append({"x": 1.68, "z": -4.12, "w": 0.72, "d": 0.84, "max_y": 3.1})
	return boxes


func detect_surface(pos: Vector3, _cat_id: String, _state: Dictionary) -> String:
	if pos.y <= 0.06:
		if absf(pos.x - 0.2) < 2.52 and absf(pos.z - 1.32) < 2.0:
			return "carpet"
		return "parquet"
	if pos.y > BAY_TOP_Y - 0.14 and absf(pos.x - -3.36) < 0.65 and absf(pos.z - BOOKCASE_Z) < 0.56:
		return "paper"
	return "wood_furniture"


func update_room(state: Dictionary, timeline_blend: float, elapsed: float, dt: float, feedback: Dictionary) -> void:
	super.update_room(state, timeline_blend, elapsed, dt, feedback)
	var is_past := timeline_blend < 0.5

	var stop := String(state.get("ladder_stop", "center"))
	var target_x := float(LADDER_X.get(stop, 0.0))
	_ladder_cur_x = lerpf(_ladder_cur_x, target_x, clampf(dt * 3.8, 0.0, 1.0))
	_ladder_node.position.x = _ladder_cur_x
	_counterweight_pulley.position.y = lerpf(1.48, 0.42, clampf(_ladder_cur_x / 3.36, 0.0, 1.0))

	_tether_rope.visible = not bool(state["rope_cut"])
	_sagging_shelves_2056.visible = not is_past
	_folio_stack_1956.visible = is_past

	var book_dropped := bool(state["red_book_dropped"])
	_red_book_top.visible = not book_dropped
	_red_book_floor.visible = book_dropped

	_snagged_cw_2056.visible = (not is_past) and book_dropped and (not bool(state["counterweight_freed"]))
	_pendulum_pivot.rotation.x = sin(elapsed * 2.2) * 0.22 if is_past else 0.06
