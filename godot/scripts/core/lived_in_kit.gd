class_name LivedInKit
extends RefCounted

## Kit di dettagli architettonici e set-dressing domestico anni '50 ("casa vissuta da umani").
## - Puramente visivo (zero collisioni, nessun intralcio a enigmi o parkour).
## - Materiali opachi fisici (DIFFUSE_BURLEY, rim_enabled = false, metallic_specular <= 0.16).
## - Piena coerenza 1956 <-> 2056 via ageable_materials (2056 scuro <= 0.22, mai bianco/lilla).

static func _matte_wood(col: Color, fut_col: Color, ageable: Array[Dictionary], rough: float = 0.80) -> StandardMaterial3D:
	var m := MeshKit.mat(col, rough, 0.0)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.rim_enabled = false
	m.metallic_specular = 0.16
	return MeshKit.register_ageable(ageable, m, Color(0.56, 0.65, 0.78), 0.12, fut_col)


static func _matte_metal(col: Color, fut_col: Color, ageable: Array[Dictionary], metal: float = 0.82, rough: float = 0.36) -> StandardMaterial3D:
	var m := MeshKit.mat(col, rough, metal)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.rim_enabled = false
	return MeshKit.register_ageable(ageable, m, Color(0.56, 0.65, 0.78), 0.28, fut_col)


static func _matte_ceramic(col: Color, fut_col: Color, ageable: Array[Dictionary], rough: float = 0.78) -> StandardMaterial3D:
	var m := MeshKit.mat(col, rough, 0.0)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.rim_enabled = false
	m.metallic_specular = 0.14
	return MeshKit.register_ageable(ageable, m, Color(0.56, 0.65, 0.78), 0.14, fut_col)


static func add_cast_iron_radiator(parent: Node3D, pos: Vector3, rot_y: float, width: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "Radiator1950s"
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)

	var iron := _matte_metal(Color(0.24, 0.25, 0.27), Color(0.11, 0.12, 0.14), ageable, 0.65, 0.62)
	var brass := _matte_metal(Color(0.76, 0.58, 0.26), Color(0.20, 0.18, 0.14), ageable, 0.86, 0.34)
	var cols: int = clampi(int(round(width / 0.13)), 6, 12)
	var rad_h: float = 0.66
	for i in range(cols):
		var lx: float = lerpf(-width * 0.44, width * 0.44, float(i) / float(cols - 1))
		MeshKit.box(root, Vector3(0.055, rad_h, 0.12), Vector3(lx, 0.12 + rad_h * 0.5, 0.0), iron, Vector3.ZERO, false)
	# Collettori orizzontali superiore e inferiore + piedini + tubi nel muro + valvola in ottone
	MeshKit.cyl(root, 0.028, 0.028, width * 0.94, Vector3(0.0, 0.16, 0.0), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	MeshKit.cyl(root, 0.028, 0.028, width * 0.94, Vector3(0.0, 0.12 + rad_h - 0.04, 0.0), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	for fx in [-width * 0.38, width * 0.38]:
		MeshKit.box(root, Vector3(0.06, 0.12, 0.14), Vector3(fx, 0.06, 0.0), iron, Vector3.ZERO, false)
	MeshKit.cyl(root, 0.014, 0.014, 0.16, Vector3(width * 0.50, 0.12 + rad_h - 0.04, -0.05), iron, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	MeshKit.cyl(root, 0.024, 0.024, 0.04, Vector3(width * 0.50, 0.12 + rad_h + 0.02, 0.0), brass, Vector3.ZERO, 10, false)
	return root


static func add_wall_switch(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var plate := _matte_wood(Color(0.20, 0.16, 0.14), Color(0.09, 0.10, 0.12), ageable, 0.62)
	var brass := _matte_metal(Color(0.76, 0.60, 0.28), Color(0.19, 0.17, 0.14), ageable, 0.86, 0.36)
	MeshKit.box(root, Vector3(0.085, 0.12, 0.016), Vector3.ZERO, plate, Vector3.ZERO, false)
	MeshKit.cyl(root, 0.014, 0.014, 0.022, Vector3(0.0, 0.0, 0.014), brass, Vector3(PI * 0.5, 0.0, 0.0), 8, false)
	return root


static func add_fireplace_tools(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var iron := _matte_metal(Color(0.15, 0.15, 0.17), Color(0.09, 0.10, 0.12), ageable, 0.72, 0.56)
	var brass := _matte_metal(Color(0.78, 0.62, 0.28), Color(0.18, 0.17, 0.14), ageable, 0.86, 0.34)
	MeshKit.cyl(root, 0.11, 0.13, 0.026, Vector3(0.0, 0.013, 0.0), iron, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.012, 0.014, 0.70, Vector3(0.0, 0.36, 0.0), iron, Vector3.ZERO, 8, false)
	MeshKit.sphere(root, 0.026, Vector3(0.0, 0.72, 0.0), brass, Vector3.ONE, false)
	for i in range(3):
		var a: float = float(i) * (TAU / 3.0) + 0.4
		var ox: float = cos(a) * 0.065
		var oz: float = sin(a) * 0.065
		MeshKit.cyl(root, 0.008, 0.008, 0.56, Vector3(ox, 0.34, oz), iron, Vector3.ZERO, 6, false)
		MeshKit.sphere(root, 0.018, Vector3(ox, 0.63, oz), brass, Vector3.ONE, false)
	# Paletta sul primo attrezzo
	MeshKit.box(root, Vector3(0.065, 0.095, 0.008), Vector3(cos(0.4) * 0.065, 0.09, sin(0.4) * 0.065), iron, Vector3.ZERO, false)
	return root


static func add_firewood_basket(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var wicker := _matte_wood(Color(0.42, 0.30, 0.19), Color(0.14, 0.13, 0.15), ageable, 0.94)
	var bark := _matte_wood(Color(0.24, 0.16, 0.11), Color(0.10, 0.10, 0.12), ageable, 0.95)
	MeshKit.cyl(root, 0.25, 0.21, 0.28, Vector3(0.0, 0.14, 0.0), wicker, Vector3.ZERO, 12, false)
	var logs := [
		Vector3(-0.06, 0.24, -0.02),
		Vector3(0.07, 0.26, 0.04),
		Vector3(0.01, 0.32, -0.04),
		Vector3(-0.08, 0.30, 0.06),
	]
	for i in range(logs.size()):
		MeshKit.cyl(root, 0.052, 0.048, 0.34, logs[i], bark, Vector3(0.22 * (i % 2 - 0.5), float(i) * 0.7, PI * 0.42), 8, false)
	return root


static func add_coat_rack(parent: Node3D, pos: Vector3, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var walnut := _matte_wood(Color(0.28, 0.19, 0.13), Color(0.11, 0.12, 0.15), ageable, 0.78)
	var coat := _matte_wood(Color(0.17, 0.21, 0.24), Color(0.09, 0.11, 0.14), ageable, 0.92)
	var hat := _matte_wood(Color(0.24, 0.18, 0.14), Color(0.10, 0.11, 0.14), ageable, 0.90)
	MeshKit.cyl(root, 0.026, 0.040, 1.76, Vector3(0.0, 0.88, 0.0), walnut, Vector3.ZERO, 10, false)
	for i in range(4):
		var a: float = float(i) * (PI * 0.5) + 0.35
		MeshKit.box(root, Vector3(0.036, 0.045, 0.32), Vector3(sin(a) * 0.14, 0.06, cos(a) * 0.14), walnut, Vector3(0.24, a, 0.0), false)
		MeshKit.cyl(root, 0.010, 0.012, 0.18, Vector3(sin(a) * 0.08, 1.62, cos(a) * 0.08), walnut, Vector3(0.65, a, 0.0), 6, false)
	# Cappotto scuro e cappello appoggiato
	MeshKit.cyl(root, 0.09, 0.15, 0.68, Vector3(-0.08, 1.24, 0.04), coat, Vector3(0.06, 0.0, 0.10), 10, false)
	MeshKit.cyl(root, 0.16, 0.16, 0.018, Vector3(0.04, 1.76, 0.02), hat, Vector3(0.12, 0.0, -0.14), 12, false)
	MeshKit.cyl(root, 0.095, 0.105, 0.095, Vector3(0.04, 1.81, 0.02), hat, Vector3(0.12, 0.0, -0.14), 12, false)
	return root


static func add_magazine_rack(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var walnut := _matte_wood(Color(0.32, 0.22, 0.15), Color(0.11, 0.12, 0.15), ageable, 0.78)
	var mag1 := _matte_ceramic(Color(0.62, 0.56, 0.46), Color(0.16, 0.17, 0.20), ageable, 0.90)
	var mag2 := _matte_ceramic(Color(0.46, 0.28, 0.22), Color(0.15, 0.14, 0.18), ageable, 0.90)
	MeshKit.box(root, Vector3(0.38, 0.03, 0.22), Vector3(0.0, 0.06, 0.0), walnut, Vector3.ZERO, false)
	for sz in [-0.10, 0.10]:
		MeshKit.box(root, Vector3(0.38, 0.24, 0.016), Vector3(0.0, 0.18, sz), walnut, Vector3(sz * 0.8, 0.0, 0.0), false)
	MeshKit.box(root, Vector3(0.24, 0.28, 0.018), Vector3(-0.04, 0.20, -0.02), mag1, Vector3(0.08, 0.0, 0.08), false)
	MeshKit.box(root, Vector3(0.22, 0.26, 0.016), Vector3(0.05, 0.19, 0.03), mag2, Vector3(-0.06, 0.0, -0.06), false)
	return root


static func add_gallery_wall(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var frame := _matte_wood(Color(0.30, 0.21, 0.14), Color(0.11, 0.12, 0.15), ageable, 0.78)
	var specs := [
		{"off": Vector3(-0.42, 0.20, 0.0), "size": Vector2(0.42, 0.54), "col": Color(0.42, 0.48, 0.40)},
		{"off": Vector3(0.14, 0.34, 0.0), "size": Vector2(0.52, 0.38), "col": Color(0.56, 0.46, 0.36)},
		{"off": Vector3(0.18, -0.18, 0.0), "size": Vector2(0.40, 0.48), "col": Color(0.38, 0.42, 0.46)},
	]
	for sp in specs:
		var o: Vector3 = sp["off"] as Vector3
		var sz: Vector2 = sp["size"] as Vector2
		var pm := _matte_ceramic(sp["col"] as Color, Color(0.15, 0.17, 0.21), ageable, 0.90)
		MeshKit.box(root, Vector3(sz.x, sz.y, 0.032), o, frame, Vector3.ZERO, false)
		MeshKit.box(root, Vector3(sz.x - 0.06, sz.y - 0.06, 0.014), o + Vector3(0.0, 0.0, 0.016), pm, Vector3.ZERO, false)
	return root


static func add_wastebasket_with_paper(parent: Node3D, pos: Vector3, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var wicker := _matte_wood(Color(0.40, 0.28, 0.18), Color(0.13, 0.13, 0.16), ageable, 0.92)
	var paper := _matte_ceramic(Color(0.76, 0.72, 0.64), Color(0.18, 0.19, 0.22), ageable, 0.94)
	MeshKit.cyl(root, 0.15, 0.12, 0.32, Vector3(0.0, 0.16, 0.0), wicker, Vector3.ZERO, 12, false)
	MeshKit.sphere(root, 0.052, Vector3(-0.03, 0.28, 0.02), paper, Vector3(1.1, 0.85, 0.9), false)
	MeshKit.sphere(root, 0.044, Vector3(0.04, 0.26, -0.03), paper, Vector3(0.9, 1.0, 1.1), false)
	return root


static func add_umbrella_stand(parent: Node3D, pos: Vector3, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var brass := _matte_metal(Color(0.68, 0.52, 0.24), Color(0.18, 0.16, 0.13), ageable, 0.82, 0.38)
	var cloth := _matte_wood(Color(0.14, 0.16, 0.19), Color(0.09, 0.10, 0.13), ageable, 0.92)
	MeshKit.cyl(root, 0.13, 0.11, 0.48, Vector3(0.0, 0.24, 0.0), brass, Vector3.ZERO, 12, false)
	MeshKit.cyl(root, 0.032, 0.016, 0.78, Vector3(0.03, 0.48, 0.02), cloth, Vector3(0.12, 0.0, -0.10), 8, false)
	MeshKit.cyl(root, 0.012, 0.012, 0.16, Vector3(0.07, 0.88, -0.02), brass, Vector3(0.12, 0.0, -0.10), 6, false)
	return root


static func add_filing_cabinet(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var walnut := _matte_wood(Color(0.29, 0.19, 0.13), Color(0.11, 0.12, 0.15), ageable, 0.80)
	var brass := _matte_metal(Color(0.76, 0.60, 0.28), Color(0.19, 0.17, 0.14), ageable, 0.86, 0.34)
	MeshKit.box(root, Vector3(0.56, 1.08, 0.44), Vector3(0.0, 0.54, 0.0), walnut, Vector3.ZERO, false)
	for i in range(4):
		var dy: float = 0.20 + float(i) * 0.24
		MeshKit.box(root, Vector3(0.48, 0.19, 0.024), Vector3(0.0, dy, 0.22), walnut, Vector3.ZERO, false)
		MeshKit.box(root, Vector3(0.11, 0.035, 0.018), Vector3(0.0, dy + 0.02, 0.236), brass, Vector3.ZERO, false)
	return root


static func add_wall_pot_rack(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var iron := _matte_metal(Color(0.18, 0.18, 0.20), Color(0.10, 0.11, 0.13), ageable, 0.72, 0.52)
	var copper := _matte_metal(Color(0.74, 0.42, 0.24), Color(0.20, 0.14, 0.12), ageable, 0.86, 0.36)
	MeshKit.cyl(root, 0.014, 0.014, 1.18, Vector3(0.0, 0.0, 0.0), iron, Vector3(0.0, 0.0, PI * 0.5), 8, false)
	var xs := [-0.42, -0.14, 0.16, 0.42]
	var radii := [0.13, 0.11, 0.095, 0.045]
	for i in range(xs.size()):
		MeshKit.cyl(root, 0.008, 0.008, 0.24, Vector3(xs[i], -0.12, 0.02), iron, Vector3.ZERO, 6, false)
		MeshKit.cyl(root, radii[i], radii[i] * 0.88, 0.042, Vector3(xs[i], -0.32, 0.025), copper, Vector3(PI * 0.5, 0.0, 0.0), 12, false)
	return root


static func add_kitchen_wall_shelves(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var wood := _matte_wood(Color(0.38, 0.28, 0.20), Color(0.12, 0.13, 0.16), ageable, 0.82)
	var ceramic := _matte_ceramic(Color(0.78, 0.75, 0.68), Color(0.19, 0.20, 0.22), ageable, 0.78)
	var bottle := _matte_ceramic(Color(0.18, 0.30, 0.20), Color(0.09, 0.13, 0.11), ageable, 0.46)
	var jar := _matte_ceramic(Color(0.62, 0.48, 0.30), Color(0.16, 0.15, 0.16), ageable, 0.68)
	for sy in [0.0, 0.38]:
		MeshKit.box(root, Vector3(1.56, 0.036, 0.26), Vector3(0.0, sy, 0.0), wood, Vector3.ZERO, false)
		for bx in [-0.62, 0.62]:
			MeshKit.box(root, Vector3(0.032, 0.14, 0.20), Vector3(bx, sy - 0.08, -0.02), wood, Vector3.ZERO, false)
	# Piatti impilati, barattoli e bottiglie scure
	for pi in range(4):
		MeshKit.cyl(root, 0.12, 0.10, 0.018, Vector3(-0.50, 0.03 + float(pi) * 0.020, 0.0), ceramic, Vector3.ZERO, 12, false)
	for ji in range(3):
		MeshKit.cyl(root, 0.048, 0.048, 0.14, Vector3(-0.10 + float(ji) * 0.14, 0.09, 0.02), jar, Vector3.ZERO, 10, false)
	MeshKit.cyl(root, 0.045, 0.045, 0.26, Vector3(0.46, 0.52, 0.0), bottle, Vector3.ZERO, 10, false)
	MeshKit.cyl(root, 0.042, 0.042, 0.24, Vector3(0.60, 0.51, 0.02), bottle, Vector3.ZERO, 10, false)
	for ji in range(2):
		MeshKit.cyl(root, 0.055, 0.055, 0.15, Vector3(-0.46 + float(ji) * 0.16, 0.46, 0.0), jar, Vector3.ZERO, 10, false)
	return root


static func add_kitchen_wall_clock(parent: Node3D, pos: Vector3, rot_y: float, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	var rim := _matte_metal(Color(0.28, 0.42, 0.38), Color(0.11, 0.14, 0.15), ageable, 0.35, 0.52)
	var face := _matte_ceramic(Color(0.82, 0.78, 0.70), Color(0.20, 0.21, 0.23), ageable, 0.80)
	var hand := _matte_metal(Color(0.12, 0.12, 0.14), Color(0.08, 0.09, 0.11), ageable, 0.55, 0.55)
	MeshKit.cyl(root, 0.21, 0.21, 0.048, Vector3.ZERO, rim, Vector3(PI * 0.5, 0.0, 0.0), 18, false)
	MeshKit.cyl(root, 0.175, 0.175, 0.020, Vector3(0.0, 0.0, 0.022), face, Vector3(PI * 0.5, 0.0, 0.0), 18, false)
	MeshKit.box(root, Vector3(0.012, 0.10, 0.008), Vector3(0.0, 0.04, 0.036), hand, Vector3.ZERO, false)
	MeshKit.box(root, Vector3(0.09, 0.012, 0.008), Vector3(0.038, 0.0, 0.038), hand, Vector3(0.0, 0.0, -0.35), false)
	return root


static func add_fruit_bowl(parent: Node3D, pos: Vector3, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var bowl := _matte_ceramic(Color(0.72, 0.68, 0.60), Color(0.18, 0.19, 0.21), ageable, 0.76)
	var apple := _matte_ceramic(Color(0.58, 0.22, 0.18), Color(0.16, 0.11, 0.12), ageable, 0.74)
	var lemon := _matte_ceramic(Color(0.72, 0.62, 0.22), Color(0.17, 0.16, 0.12), ageable, 0.78)
	MeshKit.cyl(root, 0.16, 0.09, 0.085, Vector3(0.0, 0.042, 0.0), bowl, Vector3.ZERO, 14, false)
	MeshKit.sphere(root, 0.044, Vector3(-0.045, 0.095, 0.02), apple, Vector3.ONE, false)
	MeshKit.sphere(root, 0.042, Vector3(0.045, 0.092, -0.02), apple, Vector3.ONE, false)
	MeshKit.sphere(root, 0.038, Vector3(0.01, 0.105, 0.045), lemon, Vector3(1.18, 0.90, 0.90), false)
	return root


static func add_moka_pot(parent: Node3D, pos: Vector3, ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var alum := _matte_metal(Color(0.66, 0.68, 0.70), Color(0.19, 0.20, 0.22), ageable, 0.80, 0.42)
	var handle := _matte_wood(Color(0.12, 0.12, 0.14), Color(0.08, 0.09, 0.10), ageable, 0.72)
	MeshKit.cyl(root, 0.046, 0.058, 0.085, Vector3(0.0, 0.042, 0.0), alum, Vector3.ZERO, 8, false)
	MeshKit.cyl(root, 0.056, 0.040, 0.095, Vector3(0.0, 0.132, 0.0), alum, Vector3.ZERO, 8, false)
	MeshKit.box(root, Vector3(0.018, 0.085, 0.026), Vector3(-0.068, 0.12, 0.0), handle, Vector3.ZERO, false)
	MeshKit.sphere(root, 0.014, Vector3(0.0, 0.192, 0.0), handle, Vector3.ONE, false)
	return root
