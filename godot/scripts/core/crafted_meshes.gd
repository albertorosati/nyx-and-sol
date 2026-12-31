class_name CraftedMeshes
extends RefCounted

## Libreria condivisa di asset 3D artigianali stop-motion cozy-noir costruiti con SurfaceTool.
## Ogni modello rispetta:
## - Base esatta a Y = 0.0, fronte rivolto a -Z, zero parti volanti e zero scatole nude a spigolo vivo.
## - Profili smussati/torniti (bevel reali, cuscini bombati, tubi curvi, tori intrecciati, silhouette estruse).
## - Winding verificato con normali uscenti garantite e UV pulite compatibili con ProcTextures/stylized_diorama.
## - Slot materiali semantici (mat_*) compatibili con ModelMaterialAdapter (1956 caldo <-> 2056 anti-grigio).

const ASSET_IDS: Array[String] = [
	"armchair_reading",
	"side_table_vintage",
	"kitchen_sink_1950s",
	"cello_case_open",
	"wicker_basket",
	"vintage_suitcase",
	"archive_box_open",
	"wood_crate_slats",
	"pouf_tufted",
]

const HERO_IDS: Array[String] = [
	"armchair_reading",
	"side_table_vintage",
	"kitchen_sink_1950s",
	"cello_case_open",
]

const PROP_IDS: Array[String] = [
	"wicker_basket",
	"vintage_suitcase",
	"archive_box_open",
	"wood_crate_slats",
	"pouf_tufted",
]

static var _mesh_cache: Dictionary = {}


# ==============================================================================
# PRIMITIVE GEOMETRICHE SURFACE-TOOL CON WINDING GARANTITO USCENTE
# ==============================================================================

static func _emit_tri(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	out_hint: Vector3
) -> void:
	var fn := (p2 - p0).cross(p1 - p0)
	if fn.length_squared() < 1e-10:
		return
	if out_hint != Vector3.ZERO and fn.dot(out_hint) < 0.0:
		st.set_uv(uv0)
		st.add_vertex(p0)
		st.set_uv(uv2)
		st.add_vertex(p2)
		st.set_uv(uv1)
		st.add_vertex(p1)
	else:
		st.set_uv(uv0)
		st.add_vertex(p0)
		st.set_uv(uv1)
		st.add_vertex(p1)
		st.set_uv(uv2)
		st.add_vertex(p2)


static func _emit_quad(
	st: SurfaceTool,
	p00: Vector3,
	p10: Vector3,
	p11: Vector3,
	p01: Vector3,
	uv00: Vector2,
	uv10: Vector2,
	uv11: Vector2,
	uv01: Vector2,
	out_hint: Vector3
) -> void:
	_emit_tri(st, p00, p10, p11, uv00, uv10, uv11, out_hint)
	_emit_tri(st, p00, p11, p01, uv00, uv11, uv01, out_hint)


static func _xform_pt(p: Vector3, basis_xf: Basis, offset: Vector3) -> Vector3:
	return offset + basis_xf * p


static func _xform_dir(d: Vector3, basis_xf: Basis) -> Vector3:
	return basis_xf * d


static func _append_beveled_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	bevel: float = 0.014,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var hx: float = maxf(0.004, size.x * 0.5)
	var hy: float = maxf(0.004, size.y * 0.5)
	var hz: float = maxf(0.004, size.z * 0.5)
	var b: float = clampf(bevel, 0.002, minf(hx, minf(hy, hz)) * 0.42)
	var bx := Basis.from_euler(rot)

	# 8 punti per anello ottagonale smussato (ordine orario visto da +Y)
	var ix: float = hx - b
	var iz: float = hz - b
	var inner_2d: Array[Vector2] = [
		Vector2(-ix, -iz), Vector2(ix, -iz),
		Vector2(ix, -iz), Vector2(ix, iz),
		Vector2(ix, iz), Vector2(-ix, iz),
		Vector2(-ix, iz), Vector2(-ix, -iz),
	]
	var outer_2d: Array[Vector2] = [
		Vector2(-ix, -hz), Vector2(ix, -hz),
		Vector2(hx, -iz), Vector2(hx, iz),
		Vector2(ix, hz), Vector2(-ix, hz),
		Vector2(-hx, iz), Vector2(-hx, -iz),
	]
	var ys: PackedFloat32Array = PackedFloat32Array([-hy, -hy + b, hy - b, hy])
	var rings: Array = []
	for ri in range(4):
		var pts_2d: Array[Vector2] = inner_2d if (ri == 0 or ri == 3) else outer_2d
		var ring: Array[Vector3] = []
		for k in range(8):
			var q: Vector2 = pts_2d[k]
			ring.append(_xform_pt(Vector3(q.x, ys[ri], q.y), bx, center))
		rings.append(ring)

	var bot_c := _xform_pt(Vector3(0.0, -hy, 0.0), bx, center)
	var top_c := _xform_pt(Vector3(0.0, hy, 0.0), bx, center)
	var down_d := _xform_dir(Vector3.DOWN, bx)
	var up_d := _xform_dir(Vector3.UP, bx)

	# Cap inferiore e superiore
	var r0: Array = rings[0] as Array
	var r3: Array = rings[3] as Array
	for k in range(8):
		var kn: int = (k + 1) % 8
		var a0: Vector3 = r0[k] as Vector3
		var a1: Vector3 = r0[kn] as Vector3
		var q0: Vector2 = inner_2d[k]
		var q1: Vector2 = inner_2d[kn]
		_emit_tri(
			st, bot_c, a1, a0,
			Vector2(0.5, 0.5),
			Vector2(0.5 + q1.x / maxf(0.01, size.x), 0.5 + q1.y / maxf(0.01, size.z)),
			Vector2(0.5 + q0.x / maxf(0.01, size.x), 0.5 + q0.y / maxf(0.01, size.z)),
			down_d
		)
		var t0: Vector3 = r3[k] as Vector3
		var t1: Vector3 = r3[kn] as Vector3
		_emit_tri(
			st, top_c, t0, t1,
			Vector2(0.5, 0.5),
			Vector2(0.5 + q0.x / maxf(0.01, size.x), 0.5 + q0.y / maxf(0.01, size.z)),
			Vector2(0.5 + q1.x / maxf(0.01, size.x), 0.5 + q1.y / maxf(0.01, size.z)),
			up_d
		)

	# 3 fasce laterali (bevel inferiore, fianco + smussi angolari, bevel superiore)
	var v_rings: PackedFloat32Array = PackedFloat32Array([0.0, 0.14, 0.86, 1.0])
	for ri in range(3):
		var ra: Array = rings[ri] as Array
		var rb: Array = rings[ri + 1] as Array
		for k in range(8):
			var kn: int = (k + 1) % 8
			var p00: Vector3 = ra[k] as Vector3
			var p10: Vector3 = ra[kn] as Vector3
			var p11: Vector3 = rb[kn] as Vector3
			var p01: Vector3 = rb[k] as Vector3
			var mid_local := ((p00 + p10 + p11 + p01) * 0.25) - center
			var u0: float = float(k) / 8.0
			var u1: float = float(k + 1) / 8.0
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(u0, v_rings[ri]), Vector2(u1, v_rings[ri]),
				Vector2(u1, v_rings[ri + 1]), Vector2(u0, v_rings[ri + 1]),
				mid_local
			)


static func _append_lathed_profile(
	st: SurfaceTool,
	center: Vector3,
	profile: Array[Vector2],
	sides: int = 16,
	scale_xz: Vector2 = Vector2.ONE,
	rot: Vector3 = Vector3.ZERO,
	cap_bottom: bool = true,
	cap_top: bool = true,
	pleat_count: int = 0,
	pleat_amp: float = 0.0
) -> void:
	if profile.size() < 2:
		return
	var bx := Basis.from_euler(rot)
	var n_prof: int = profile.size()
	var rings: Array = []
	for pi in range(n_prof):
		var pr: Vector2 = profile[pi]
		var r_base: float = maxf(0.001, pr.x)
		var y_val: float = pr.y
		var ring: Array[Vector3] = []
		for s in range(sides):
			var ang: float = (float(s) / float(sides)) * TAU
			var pleat: float = 1.0
			if pleat_count > 0 and pleat_amp > 0.0:
				pleat = 1.0 + pleat_amp * cos(ang * float(pleat_count))
			var px: float = cos(ang) * r_base * scale_xz.x * pleat
			var pz: float = sin(ang) * r_base * scale_xz.y * pleat
			ring.append(_xform_pt(Vector3(px, y_val, pz), bx, center))
		rings.append(ring)

	for pi in range(n_prof - 1):
		var ra: Array = rings[pi] as Array
		var rb: Array = rings[pi + 1] as Array
		var va: float = float(pi) / float(n_prof - 1)
		var vb: float = float(pi + 1) / float(n_prof - 1)
		var dr: float = profile[pi + 1].x - profile[pi].x
		var dy: float = profile[pi + 1].y - profile[pi].y
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = ra[s] as Vector3
			var p10: Vector3 = ra[sn] as Vector3
			var p11: Vector3 = rb[sn] as Vector3
			var p01: Vector3 = rb[s] as Vector3
			var mid_ang: float = (float(s) + 0.5) / float(sides) * TAU
			var rad_dir := Vector3(cos(mid_ang), 0.0, sin(mid_ang))
			var local_out := (rad_dir * dy - Vector3.UP * dr)
			if local_out.length_squared() < 1e-6:
				local_out = rad_dir
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(float(s) / float(sides), va),
				Vector2(float(s + 1) / float(sides), va),
				Vector2(float(s + 1) / float(sides), vb),
				Vector2(float(s) / float(sides), vb),
				_xform_dir(local_out, bx)
			)

	if cap_bottom and profile[0].x > 0.002:
		var bc := _xform_pt(Vector3(0.0, profile[0].y, 0.0), bx, center)
		var br: Array = rings[0] as Array
		var bd := _xform_dir(Vector3.DOWN, bx)
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var ang0: float = (float(s) / float(sides)) * TAU
			var ang1: float = (float(sn) / float(sides)) * TAU
			_emit_tri(
				st, bc, br[sn] as Vector3, br[s] as Vector3,
				Vector2(0.5, 0.5),
				Vector2(0.5 + cos(ang1) * 0.45, 0.5 + sin(ang1) * 0.45),
				Vector2(0.5 + cos(ang0) * 0.45, 0.5 + sin(ang0) * 0.45),
				bd
			)

	if cap_top and profile[n_prof - 1].x > 0.002:
		var tc := _xform_pt(Vector3(0.0, profile[n_prof - 1].y, 0.0), bx, center)
		var tr: Array = rings[n_prof - 1] as Array
		var td := _xform_dir(Vector3.UP, bx)
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var ang0: float = (float(s) / float(sides)) * TAU
			var ang1: float = (float(sn) / float(sides)) * TAU
			_emit_tri(
				st, tc, tr[s] as Vector3, tr[sn] as Vector3,
				Vector2(0.5, 0.5),
				Vector2(0.5 + cos(ang0) * 0.45, 0.5 + sin(ang0) * 0.45),
				Vector2(0.5 + cos(ang1) * 0.45, 0.5 + sin(ang1) * 0.45),
				td
			)


static func _append_pillowed_cushion(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	rot: Vector3 = Vector3.ZERO,
	segs_u: int = 8,
	segs_v: int = 8,
	crown: float = 0.28,
	tuft_dimple: float = 0.0
) -> void:
	# Cuscino bombato organico a super-ellissoide morbido (zero spigoli vivi)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var bx := Basis.from_euler(rot)
	var rings_lat: int = 6
	var sides: int = maxf(12.0, float(segs_u + segs_v)) as int
	var grid: Array = []

	for li in range(rings_lat + 1):
		var v_f: float = float(li) / float(rings_lat)
		var phi: float = (v_f - 0.5) * PI
		var cphi: float = cos(phi)
		var sphi: float = sin(phi)
		var ring: Array[Vector3] = []
		for si in range(sides):
			var u_f: float = float(si) / float(sides)
			var theta: float = u_f * TAU
			var ct: float = cos(theta)
			var st_a: float = sin(theta)
			# Super-ellisse morbida (squircle) sul piano XZ per angoli morbidi e pieno volume
			var sx: float = signf(ct) * pow(absf(ct), 0.72)
			var sz: float = signf(st_a) * pow(absf(st_a), 0.72)
			var r_h: float = pow(maxf(0.0, cphi), 0.62)
			var y_s: float = signf(sphi) * pow(absf(sphi), 0.76) * hy
			# Lieve bombatura al centro + fossetta opzionale da bottone capitonne
			var rad_sq: float = clampf(r_h * r_h, 0.0, 1.0)
			if sphi > 0.0:
				y_s += (1.0 - rad_sq) * hy * crown
				if tuft_dimple > 0.0:
					y_s -= exp(-rad_sq * 18.0) * hy * tuft_dimple
			var local_p := Vector3(sx * hx * r_h, y_s, sz * hz * r_h)
			ring.append(_xform_pt(local_p, bx, center))
		grid.append(ring)

	for li in range(rings_lat):
		var ra: Array = grid[li] as Array
		var rb: Array = grid[li + 1] as Array
		var va: float = float(li) / float(rings_lat)
		var vb: float = float(li + 1) / float(rings_lat)
		for si in range(sides):
			var sn: int = (si + 1) % sides
			var p00: Vector3 = ra[si] as Vector3
			var p10: Vector3 = ra[sn] as Vector3
			var p11: Vector3 = rb[sn] as Vector3
			var p01: Vector3 = rb[si] as Vector3
			var mid := ((p00 + p10 + p11 + p01) * 0.25) - center
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(float(si) / float(sides), va),
				Vector2(float(si + 1) / float(sides), va),
				Vector2(float(si + 1) / float(sides), vb),
				Vector2(float(si) / float(sides), vb),
				mid
			)


static func _append_torus_ring(
	st: SurfaceTool,
	center: Vector3,
	rx: float,
	rz: float,
	tube_r: float,
	major_segs: int = 24,
	minor_segs: int = 8,
	rot: Vector3 = Vector3.ZERO,
	braid_amp: float = 0.0,
	braid_freq: float = 12.0
) -> void:
	var bx := Basis.from_euler(rot)
	var rings: Array = []
	for i in range(major_segs):
		var u: float = float(i) / float(major_segs)
		var ang: float = u * TAU
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var c_pt := Vector3(ca * rx, 0.0, sa * rz)
		var radial := Vector3(ca * rz, 0.0, sa * rx).normalized()
		var ring: Array[Vector3] = []
		for j in range(minor_segs):
			var v: float = float(j) / float(minor_segs)
			var phi: float = v * TAU
			var eff_r: float = tube_r * (1.0 + braid_amp * sin(ang * braid_freq + phi * 2.0))
			var local_p := c_pt + radial * (cos(phi) * eff_r) + Vector3.UP * (sin(phi) * eff_r)
			ring.append(_xform_pt(local_p, bx, center))
		rings.append(ring)

	for i in range(major_segs):
		var inx: int = (i + 1) % major_segs
		var ra: Array = rings[i] as Array
		var rb: Array = rings[inx] as Array
		var ang_m: float = (float(i) + 0.5) / float(major_segs) * TAU
		var c_mid := _xform_pt(Vector3(cos(ang_m) * rx, 0.0, sin(ang_m) * rz), bx, center)
		for j in range(minor_segs):
			var jnx: int = (j + 1) % minor_segs
			var p00: Vector3 = ra[j] as Vector3
			var p10: Vector3 = rb[j] as Vector3
			var p11: Vector3 = rb[jnx] as Vector3
			var p01: Vector3 = ra[jnx] as Vector3
			var out_v := ((p00 + p10 + p11 + p01) * 0.25) - c_mid
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(float(i) / float(major_segs), float(j) / float(minor_segs)),
				Vector2(float(i + 1) / float(major_segs), float(j) / float(minor_segs)),
				Vector2(float(i + 1) / float(major_segs), float(j + 1) / float(minor_segs)),
				Vector2(float(i) / float(major_segs), float(j + 1) / float(minor_segs)),
				out_v
			)


static func _append_swept_tube(
	st: SurfaceTool,
	points: Array[Vector3],
	radii: PackedFloat32Array,
	sides: int = 8,
	cap_start: bool = true,
	cap_end: bool = true
) -> void:
	var n: int = points.size()
	if n < 2:
		return
	var rings: Array = []
	var prev_r := Vector3.RIGHT
	for i in range(n):
		var tan_v: Vector3
		if i == 0:
			tan_v = (points[1] - points[0]).normalized()
		elif i == n - 1:
			tan_v = (points[n - 1] - points[n - 2]).normalized()
		else:
			tan_v = (points[i + 1] - points[i - 1]).normalized()
		if tan_v.length_squared() < 1e-6:
			tan_v = Vector3.UP
		var ref := prev_r
		if absf(ref.dot(tan_v)) > 0.92:
			ref = Vector3.FORWARD if absf(tan_v.z) < 0.85 else Vector3.UP
		var right := (ref - tan_v * ref.dot(tan_v)).normalized()
		var fwd := tan_v.cross(right).normalized()
		prev_r = right
		var r_cur: float = radii[mini(i, radii.size() - 1)]
		var ring: Array[Vector3] = []
		for s in range(sides):
			var ang: float = (float(s) / float(sides)) * TAU
			ring.append(points[i] + (right * cos(ang) + fwd * sin(ang)) * r_cur)
		rings.append(ring)

	for i in range(n - 1):
		var ra: Array = rings[i] as Array
		var rb: Array = rings[i + 1] as Array
		var c_mid: Vector3 = (points[i] + points[i + 1]) * 0.5
		var va: float = float(i) / float(n - 1)
		var vb: float = float(i + 1) / float(n - 1)
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = ra[s] as Vector3
			var p10: Vector3 = ra[sn] as Vector3
			var p11: Vector3 = rb[sn] as Vector3
			var p01: Vector3 = rb[s] as Vector3
			var out_v := ((p00 + p10 + p11 + p01) * 0.25) - c_mid
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(float(s) / float(sides), va),
				Vector2(float(s + 1) / float(sides), va),
				Vector2(float(s + 1) / float(sides), vb),
				Vector2(float(s) / float(sides), vb),
				out_v
			)

	if cap_start:
		var t0 := (points[0] - points[1]).normalized()
		var r0: Array = rings[0] as Array
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_emit_tri(st, points[0], r0[sn] as Vector3, r0[s] as Vector3, Vector2(0.5, 0.5), Vector2(1.0, 0.0), Vector2(0.0, 0.0), t0)
	if cap_end:
		var t1 := (points[n - 1] - points[n - 2]).normalized()
		var r1: Array = rings[n - 1] as Array
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_emit_tri(st, points[n - 1], r1[s] as Vector3, r1[sn] as Vector3, Vector2(0.5, 0.5), Vector2(0.0, 1.0), Vector2(1.0, 1.0), t1)


static func _append_extruded_polygon(
	st: SurfaceTool,
	poly_xz: Array[Vector2],
	y_bottom: float,
	y_top: float,
	bevel: float = 0.012,
	offset: Vector3 = Vector3.ZERO,
	rot: Vector3 = Vector3.ZERO,
	cap_top: bool = true,
	cap_bottom: bool = true
) -> void:
	var n: int = poly_xz.size()
	if n < 3:
		return
	var bx := Basis.from_euler(rot)
	var centroid := Vector2.ZERO
	for q in poly_xz:
		centroid += q
	centroid /= float(n)

	var h: float = maxf(0.004, y_top - y_bottom)
	var b: float = clampf(bevel, 0.0, h * 0.34)
	var inset_poly: Array[Vector2] = []
	for q in poly_xz:
		var d := q - centroid
		var dl: float = d.length()
		if dl > b * 1.4:
			inset_poly.append(q - (d / dl) * b)
		else:
			inset_poly.append(centroid.lerp(q, 0.72))

	var ys: PackedFloat32Array = PackedFloat32Array([y_bottom, y_bottom + b, y_top - b, y_top])
	var rings: Array = []
	for ri in range(4):
		var src: Array[Vector2] = inset_poly if (ri == 0 or ri == 3) else poly_xz
		var ring: Array[Vector3] = []
		for q in src:
			ring.append(_xform_pt(Vector3(q.x, ys[ri], q.y), bx, offset))
		rings.append(ring)

	var center_y: float = (y_bottom + y_top) * 0.5
	var center_3d := _xform_pt(Vector3(centroid.x, center_y, centroid.y), bx, offset)

	var v_rings: PackedFloat32Array = PackedFloat32Array([0.0, 0.14, 0.86, 1.0])
	for ri in range(3):
		var ra: Array = rings[ri] as Array
		var rb: Array = rings[ri + 1] as Array
		for i in range(n):
			var inx: int = (i + 1) % n
			var p00: Vector3 = ra[i] as Vector3
			var p10: Vector3 = ra[inx] as Vector3
			var p11: Vector3 = rb[inx] as Vector3
			var p01: Vector3 = rb[i] as Vector3
			var mid := ((p00 + p10 + p11 + p01) * 0.25) - center_3d
			_emit_quad(
				st, p00, p10, p11, p01,
				Vector2(float(i) / float(n), v_rings[ri]),
				Vector2(float(i + 1) / float(n), v_rings[ri]),
				Vector2(float(i + 1) / float(n), v_rings[ri + 1]),
				Vector2(float(i) / float(n), v_rings[ri + 1]),
				mid
			)

	if cap_bottom:
		var bc := _xform_pt(Vector3(centroid.x, y_bottom, centroid.y), bx, offset)
		var bd := _xform_dir(Vector3.DOWN, bx)
		var r0: Array = rings[0] as Array
		for i in range(n):
			var inx: int = (i + 1) % n
			_emit_tri(st, bc, r0[inx] as Vector3, r0[i] as Vector3, Vector2(0.5, 0.5), Vector2(0.5 + inset_poly[inx].x, 0.5 + inset_poly[inx].y), Vector2(0.5 + inset_poly[i].x, 0.5 + inset_poly[i].y), bd)
	if cap_top:
		var tc := _xform_pt(Vector3(centroid.x, y_top, centroid.y), bx, offset)
		var td := _xform_dir(Vector3.UP, bx)
		var r3: Array = rings[3] as Array
		for i in range(n):
			var inx: int = (i + 1) % n
			_emit_tri(st, tc, r3[i] as Vector3, r3[inx] as Vector3, Vector2(0.5, 0.5), Vector2(0.5 + inset_poly[i].x, 0.5 + inset_poly[i].y), Vector2(0.5 + inset_poly[inx].x, 0.5 + inset_poly[inx].y), td)


static func _make_rounded_rect_poly(hx: float, hz: float, corner_r: float, arc_segs: int = 3) -> Array[Vector2]:
	var r: float = clampf(corner_r, 0.005, minf(hx, hz) * 0.85)
	var out: Array[Vector2] = []
	var corners: Array[Vector2] = [
		Vector2(hx - r, -hz + r),
		Vector2(hx - r, hz - r),
		Vector2(-hx + r, hz - r),
		Vector2(-hx + r, -hz + r),
	]
	var start_angs: PackedFloat32Array = PackedFloat32Array([-PI * 0.5, 0.0, PI * 0.5, PI])
	for ci in range(4):
		var cc: Vector2 = corners[ci]
		var a0: float = start_angs[ci]
		for si in range(arc_segs + 1):
			var ang: float = a0 + (float(si) / float(arc_segs)) * (PI * 0.5)
			out.append(cc + Vector2(cos(ang) * r, sin(ang) * r))
	return out


static func _append_curved_wall_strip(
	st: SurfaceTool,
	outer_arc: Array[Vector2],
	inner_arc: Array[Vector2],
	y_bottom: float,
	y_top: float,
	bevel: float = 0.022
) -> void:
	var n: int = mini(outer_arc.size(), inner_arc.size())
	if n < 2:
		return
	var h: float = maxf(0.01, y_top - y_bottom)
	var b: float = clampf(bevel, 0.003, h * 0.28)
	var ys: PackedFloat32Array = PackedFloat32Array([y_bottom, y_bottom + b, y_top - b, y_top])

	# Anelli smussati: su y_bottom e y_top gli archi convergono leggermente verso la mezzeria
	var outer_rings: Array = []
	var inner_rings: Array = []
	for ri in range(4):
		var inset_t: float = 0.22 if (ri == 0 or ri == 3) else 0.0
		var oring: Array[Vector3] = []
		var iring: Array[Vector3] = []
		for i in range(n):
			var qo: Vector2 = outer_arc[i]
			var qi: Vector2 = inner_arc[i]
			var po2: Vector2 = qo.lerp(qi, inset_t)
			var pi2: Vector2 = qi.lerp(qo, inset_t)
			oring.append(Vector3(po2.x, ys[ri], po2.y))
			iring.append(Vector3(pi2.x, ys[ri], pi2.y))
		outer_rings.append(oring)
		inner_rings.append(iring)

	var v_rings: PackedFloat32Array = PackedFloat32Array([0.0, 0.14, 0.86, 1.0])
	# Parete esterna e parete interna (3 fasce verticali per ciascuna)
	for ri in range(3):
		var oa: Array = outer_rings[ri] as Array
		var ob: Array = outer_rings[ri + 1] as Array
		var ia: Array = inner_rings[ri] as Array
		var ib: Array = inner_rings[ri + 1] as Array
		for i in range(n - 1):
			var u0: float = float(i) / float(n - 1)
			var u1: float = float(i + 1) / float(n - 1)
			var out_mid2: Vector2 = ((outer_arc[i] + outer_arc[i + 1]) - (inner_arc[i] + inner_arc[i + 1])) * 0.5
			var out_hint := Vector3(out_mid2.x, 0.0, out_mid2.y)
			if out_hint.length_squared() < 1e-6:
				out_hint = Vector3(0.0, 0.0, 1.0)
			# Esterno
			_emit_quad(
				st, oa[i] as Vector3, oa[i + 1] as Vector3, ob[i + 1] as Vector3, ob[i] as Vector3,
				Vector2(u0, v_rings[ri]), Vector2(u1, v_rings[ri]),
				Vector2(u1, v_rings[ri + 1]), Vector2(u0, v_rings[ri + 1]),
				out_hint
			)
			# Interno
			_emit_quad(
				st, ia[i + 1] as Vector3, ia[i] as Vector3, ib[i] as Vector3, ib[i + 1] as Vector3,
				Vector2(u1, v_rings[ri]), Vector2(u0, v_rings[ri]),
				Vector2(u0, v_rings[ri + 1]), Vector2(u1, v_rings[ri + 1]),
				-out_hint
			)

	# Cap superiore e inferiore a strisce quad tra arco esterno e arco interno (zero bridge su concavità!)
	var o_bot: Array = outer_rings[0] as Array
	var i_bot: Array = inner_rings[0] as Array
	var o_top: Array = outer_rings[3] as Array
	var i_top: Array = inner_rings[3] as Array
	for i in range(n - 1):
		var u0: float = float(i) / float(n - 1)
		var u1: float = float(i + 1) / float(n - 1)
		_emit_quad(
			st, o_top[i] as Vector3, o_top[i + 1] as Vector3, i_top[i + 1] as Vector3, i_top[i] as Vector3,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0),
			Vector3.UP
		)
		_emit_quad(
			st, i_bot[i] as Vector3, i_bot[i + 1] as Vector3, o_bot[i + 1] as Vector3, o_bot[i] as Vector3,
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0),
			Vector3.DOWN
		)

	# Chiusura estremità sinistra (i = 0) e destra (i = n - 1)
	var tang0: Vector2 = (outer_arc[0] - outer_arc[1])
	var cap0_hint := Vector3(tang0.x, 0.0, tang0.y)
	var tang1: Vector2 = (outer_arc[n - 1] - outer_arc[n - 2])
	var cap1_hint := Vector3(tang1.x, 0.0, tang1.y)
	for ri in range(3):
		var oa: Array = outer_rings[ri] as Array
		var ob: Array = outer_rings[ri + 1] as Array
		var ia: Array = inner_rings[ri] as Array
		var ib: Array = inner_rings[ri + 1] as Array
		_emit_quad(
			st, ia[0] as Vector3, oa[0] as Vector3, ob[0] as Vector3, ib[0] as Vector3,
			Vector2(0.0, v_rings[ri]), Vector2(1.0, v_rings[ri]),
			Vector2(1.0, v_rings[ri + 1]), Vector2(0.0, v_rings[ri + 1]),
			cap0_hint
		)
		_emit_quad(
			st, oa[n - 1] as Vector3, ia[n - 1] as Vector3, ib[n - 1] as Vector3, ob[n - 1] as Vector3,
			Vector2(0.0, v_rings[ri]), Vector2(1.0, v_rings[ri]),
			Vector2(1.0, v_rings[ri + 1]), Vector2(0.0, v_rings[ri + 1]),
			cap1_hint
		)


static func _commit_mesh(st: SurfaceTool, cache_key: String, slot_name: String) -> ArrayMesh:
	st.generate_normals()
	var m := st.commit()
	if m != null and m.get_surface_count() > 0:
		m.surface_set_name(0, slot_name)
	_mesh_cache[cache_key] = m
	return m


static func _attach_part(
	parent: Node3D,
	part_name: String,
	mesh: ArrayMesh,
	mat: Material,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# MATERIALI SEMANTICI 1956 <-> 2056 VIA MODELMATERIALADAPTER
# ==============================================================================

static func _make_slot_mat(
	ageable: Array[Dictionary],
	base_col: Color,
	rough: float,
	metallic: float,
	tex: Texture2D,
	palette_hint: String,
	max_2056_luma: float = 0.21
) -> StandardMaterial3D:
	var past_met: float = 0.88 if metallic >= 0.70 else metallic
	var norm: Dictionary = ModelMaterialAdapter.normalize_1956(base_col, rough, past_met)
	var past_c: Color = norm["color"] as Color
	var past_r: float = clampf(rough, 0.24, 0.34) if past_met >= 0.70 else float(norm["rough"])
	var std := MeshKit.mat(past_c, past_r, past_met, tex)
	var is_velvet := past_met < 0.10 and (palette_hint == "plum" or palette_hint == "terracotta" or palette_hint == "fabric" or palette_hint == "velvet" or (tex != null and rough >= 0.90))
	if is_velvet:
		std.normal_enabled = true
		std.normal_texture = ProcTextures.velvet_normal()
		std.normal_scale = 0.34
		std.set_meta(&"velvet_strength", 0.72)
	var has_tex: bool = tex != null
	var fut_c: Color = ModelMaterialAdapter.clamp_2056_color(past_c, palette_hint, has_tex, max_2056_luma)
	var is_real_metal: bool = past_met >= 0.35
	var fut_r: float = clampf(maxf(past_r + 0.28, 0.58), 0.54, 0.64) if is_real_metal else maxf(0.86, ModelMaterialAdapter.clamp_2056_roughness(past_r, 0.14))
	var fut_met: float = minf(past_met, 0.55) if is_real_metal else past_met
	ageable.append({
		"mat": std,
		"shader_mat": null,
		"past_color": past_c,
		"future_color": fut_c,
		"past_rough": past_r,
		"future_rough": fut_r,
		"past_metallic": past_met,
		"future_metallic": fut_met,
		"palette_hint": palette_hint,
	})
	return std


# ==============================================================================
# API PUBBLICA UNIFICATA
# ==============================================================================

static func build_asset(asset_id: String, ageable_materials: Array[Dictionary]) -> Node3D:
	match asset_id:
		"armchair_reading":
			return build_armchair_reading(ageable_materials)
		"side_table_vintage":
			return build_side_table_vintage(ageable_materials)
		"kitchen_sink_1950s":
			return build_kitchen_sink_1950s(ageable_materials)
		"cello_case_open":
			return build_cello_case_open(ageable_materials)
		"wicker_basket":
			return build_wicker_basket(ageable_materials)
		"vintage_suitcase":
			return build_vintage_suitcase(ageable_materials)
		"archive_box_open":
			return build_archive_box_open(ageable_materials)
		"wood_crate_slats":
			return build_wood_crate_slats(ageable_materials)
		"pouf_tufted":
			return build_pouf_tufted(ageable_materials)
		"cat_cushion_low":
			return build_cat_cushion_low(ageable_materials)
		"violin_case_closed":
			return build_violin_case_closed(ageable_materials)
		_:
			push_warning("CraftedMeshes: asset_id sconosciuto '%s'" % asset_id)
			var empty := Node3D.new()
			empty.name = asset_id
			return empty


# ==============================================================================
# 1. ARMCHAIR_READING (STANZA 2 — POLTRONA AVVOLGENTE + POGGIAPIEDI ABBINATO)
# ==============================================================================

static func build_armchair_reading(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "armchair_reading"

	var walnut_tex := ProcTextures.wood_grain(Color(0.28, 0.16, 0.10), Color(0.14, 0.08, 0.05))
	var fab_tex := ProcTextures.fabric_weave(Color(0.38, 0.13, 0.15))
	var mat_wood := _make_slot_mat(ageable, Color(0.82, 0.76, 0.70), 0.82, 0.0, walnut_tex, "walnut", 0.15)
	var mat_fabric := _make_slot_mat(ageable, Color(0.88, 0.84, 0.80), 0.92, 0.0, fab_tex, "slate", 0.15)
	var mat_trim := _make_slot_mat(ageable, Color(0.22, 0.08, 0.10), 0.94, 0.0, null, "slate", 0.11)
	var mat_brass := _make_slot_mat(ageable, Color(0.74, 0.56, 0.24), 0.30, 0.82, null, "brass_aged", 0.15)

	# --- 1A. Legno: 4 piedini torniti poltrona + telaio continuo + 4 piedini e telaio poggiapiedi ---
	var m_wood: ArrayMesh
	if _mesh_cache.has("armchair_wood_v3"):
		m_wood = _mesh_cache["armchair_wood_v3"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var foot_prof: Array[Vector2] = [
			Vector2(0.022, 0.0), Vector2(0.026, 0.025), Vector2(0.020, 0.055),
			Vector2(0.032, 0.095), Vector2(0.038, 0.145), Vector2(0.036, 0.172),
		]
		for fx in [-0.34, 0.34]:
			for fz in [-0.31, 0.31]:
				_append_lathed_profile(st, Vector3(float(fx), 0.0, float(fz)), foot_prof, 8)
		# Telaio inferiore smussato unico che abbraccia tutti i piedini senza fessure
		_append_beveled_box(st, Vector3(0.0, 0.188, 0.0), Vector3(0.84, 0.082, 0.78), 0.016)
		# Poggiapiedi abbinato davanti (-Z = -0.68)
		var ott_prof: Array[Vector2] = [
			Vector2(0.018, 0.0), Vector2(0.022, 0.030), Vector2(0.030, 0.095), Vector2(0.032, 0.140),
		]
		for ox in [-0.19, 0.19]:
			for oz in [-0.14, 0.14]:
				_append_lathed_profile(st, Vector3(float(ox), 0.0, -0.68 + float(oz)), ott_prof, 8)
		_append_beveled_box(st, Vector3(0.0, 0.158, -0.68), Vector3(0.48, 0.062, 0.38), 0.014)
		m_wood = _commit_mesh(st, "armchair_wood_v3", "mat_wood")
	_attach_part(root, "mat_wood", m_wood, mat_wood)

	# --- 1B. Tessuto imbottito: seduta bombata, schienale curvo avvolgente continuo, braccioli arrotolati uniti ---
	var m_fab: ArrayMesh
	if _mesh_cache.has("armchair_fabric_v3"):
		m_fab = _mesh_cache["armchair_fabric_v3"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Base imbottita sotto-cuscino continua
		_append_beveled_box(st, Vector3(0.0, 0.258, 0.0), Vector3(0.83, 0.11, 0.77), 0.026)
		# Cuscino seduta bombato incassato (y = 0.29..0.48)
		_append_pillowed_cushion(st, Vector3(0.0, 0.388, -0.05), Vector3(0.62, 0.180, 0.63), Vector3.ZERO, 8, 8, 0.26)
		# Schienale curvo avvolgente continuo che si raccorda in avanti con le fiancate dei braccioli (zero stacchi!)
		var outer_arc: Array[Vector2] = [
			Vector2(-0.425, -0.06), Vector2(-0.425, 0.14), Vector2(-0.40, 0.31), Vector2(-0.32, 0.40),
			Vector2(-0.17, 0.435), Vector2(0.0, 0.445), Vector2(0.17, 0.435),
			Vector2(0.32, 0.40), Vector2(0.40, 0.31), Vector2(0.425, 0.14), Vector2(0.425, -0.06),
		]
		var inner_arc: Array[Vector2] = [
			Vector2(-0.305, -0.06), Vector2(-0.30, 0.12), Vector2(-0.27, 0.24), Vector2(-0.21, 0.285),
			Vector2(-0.11, 0.305), Vector2(0.0, 0.312), Vector2(0.11, 0.305),
			Vector2(0.21, 0.285), Vector2(0.27, 0.24), Vector2(0.30, 0.12), Vector2(0.305, -0.06),
		]
		_append_curved_wall_strip(st, outer_arc, inner_arc, 0.21, 0.89, 0.038)
		# Cuscino schienale lombare morbido incassato a filo nello schienale curvo
		_append_pillowed_cushion(st, Vector3(0.0, 0.61, 0.22), Vector3(0.58, 0.44, 0.18), Vector3(-0.13, 0.0, 0.0), 8, 8, 0.24, 0.12)
		# 2 braccioli avvolgenti a fiancata continua compenetrata nello schienale + rotolo superiore continuo
		for side_f in [-1.0, 1.0]:
			var sx: float = float(side_f) * 0.365
			_append_beveled_box(st, Vector3(sx, 0.415, -0.04), Vector3(0.135, 0.365, 0.72), 0.030)
			var arm_pts: Array[Vector3] = [
				Vector3(sx, 0.60, 0.33),
				Vector3(sx, 0.60, 0.14),
				Vector3(sx, 0.59, -0.10),
				Vector3(sx, 0.58, -0.36),
			]
			var arm_r := PackedFloat32Array([0.078, 0.082, 0.085, 0.088])
			_append_swept_tube(st, arm_pts, arm_r, 8, true, true)
		# Cuscino bombato del poggiapiedi abbinato (y = 0.17..0.35)
		_append_pillowed_cushion(st, Vector3(0.0, 0.262, -0.68), Vector3(0.49, 0.175, 0.39), Vector3.ZERO, 8, 8, 0.24, 0.16)
		m_fab = _commit_mesh(st, "armchair_fabric_v3", "mat_fabric")
	_attach_part(root, "mat_fabric", m_fab, mat_fabric)

	# --- 1C. Bordini piping + bottoni capitonné ---
	var m_trim: ArrayMesh
	if _mesh_cache.has("armchair_trim_v3"):
		m_trim = _mesh_cache["armchair_trim_v3"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_torus_ring(st, Vector3(0.0, 0.388, -0.05), 0.305, 0.305, 0.011, 16, 6)
		_append_torus_ring(st, Vector3(0.0, 0.258, -0.68), 0.240, 0.190, 0.010, 16, 6)
		# Bottone centrale sul poggiapiedi + 2 bottoni sullo schienale
		_append_pillowed_cushion(st, Vector3(0.0, 0.344, -0.68), Vector3(0.042, 0.020, 0.042), Vector3.ZERO, 5, 5, 0.2)
		_append_pillowed_cushion(st, Vector3(-0.14, 0.63, 0.135), Vector3(0.036, 0.036, 0.022), Vector3.ZERO, 5, 5, 0.2)
		_append_pillowed_cushion(st, Vector3(0.14, 0.63, 0.135), Vector3(0.036, 0.036, 0.022), Vector3.ZERO, 5, 5, 0.2)
		m_trim = _commit_mesh(st, "armchair_trim_v3", "mat_trim")
	_attach_part(root, "mat_trim", m_trim, mat_trim, false)

	# --- 1D. Puntali ottone sui piedini anteriori ---
	var m_brass: ArrayMesh
	if _mesh_cache.has("armchair_brass_v2"):
		m_brass = _mesh_cache["armchair_brass_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tip_p: Array[Vector2] = [Vector2(0.023, 0.0), Vector2(0.025, 0.024)]
		for fx in [-0.34, 0.34]:
			_append_lathed_profile(st, Vector3(float(fx), 0.0, -0.31), tip_p, 8)
		m_brass = _commit_mesh(st, "armchair_brass_v2", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 2. SIDE_TABLE_VINTAGE (STANZE 1 E 4 — TAVOLINO ANNI '50 GAMBE AFFUSOLATE)
# ==============================================================================

static func build_side_table_vintage(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "side_table_vintage"

	var walnut_tex := ProcTextures.wood_grain(Color(0.32, 0.20, 0.12), Color(0.18, 0.10, 0.06))
	var dark_tex := ProcTextures.wood_grain(Color(0.22, 0.13, 0.08), Color(0.12, 0.07, 0.05))
	var mat_wood := _make_slot_mat(ageable, Color(0.86, 0.80, 0.74), 0.78, 0.0, walnut_tex, "walnut", 0.19)
	var mat_wood_dark := _make_slot_mat(ageable, Color(0.76, 0.70, 0.64), 0.84, 0.0, dark_tex, "walnut", 0.15)
	var mat_brass := _make_slot_mat(ageable, Color(0.80, 0.62, 0.26), 0.28, 0.84, null, "brass_aged", 0.18)
	for entry in ageable:
		if entry.get("mat") == mat_wood:
			entry["future_color"] = Color(0.165, 0.145, 0.175)
		elif entry.get("mat") == mat_wood_dark:
			entry["future_color"] = Color(0.135, 0.125, 0.158)

	# Piano arrotondato smussato + sottopiano fascia leggera
	var m_top: ArrayMesh
	if _mesh_cache.has("side_table_top_v1"):
		m_top = _mesh_cache["side_table_top_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top_poly := _make_rounded_rect_poly(0.34, 0.28, 0.095, 3)
		_append_extruded_polygon(st, top_poly, 0.495, 0.540, 0.014)
		var apron_poly := _make_rounded_rect_poly(0.27, 0.21, 0.065, 2)
		_append_extruded_polygon(st, apron_poly, 0.455, 0.498, 0.008)
		m_top = _commit_mesh(st, "side_table_top_v1", "mat_wood")
	_attach_part(root, "mat_wood", m_top, mat_wood)

	# 4 gambe affusolate inclinate anni '50 + ripiano inferiore leggero
	var m_legs: ArrayMesh
	if _mesh_cache.has("side_table_legs_v1"):
		m_legs = _mesh_cache["side_table_legs_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for lx in [-1.0, 1.0]:
			for lz in [-1.0, 1.0]:
				var bot := Vector3(float(lx) * 0.295, 0.032, float(lz) * 0.235)
				var mid := Vector3(float(lx) * 0.255, 0.250, float(lz) * 0.200)
				var top := Vector3(float(lx) * 0.215, 0.485, float(lz) * 0.165)
				_append_swept_tube(st, [bot, mid, top], PackedFloat32Array([0.015, 0.021, 0.026]), 8, true, true)
		var shelf_poly := _make_rounded_rect_poly(0.245, 0.185, 0.055, 2)
		_append_extruded_polygon(st, shelf_poly, 0.175, 0.202, 0.008)
		# 2 traverse leggere sotto il ripiano
		_append_beveled_box(st, Vector3(0.0, 0.170, 0.0), Vector3(0.50, 0.022, 0.028), 0.005)
		_append_beveled_box(st, Vector3(0.0, 0.170, 0.0), Vector3(0.028, 0.022, 0.38), 0.005)
		m_legs = _commit_mesh(st, "side_table_legs_v1", "mat_wood_dark")
	_attach_part(root, "mat_wood_dark", m_legs, mat_wood_dark)

	# 4 puntali torniti in ottone perfettamente appoggiati a Y = 0.000
	var m_brass: ArrayMesh
	if _mesh_cache.has("side_table_brass_v2"):
		m_brass = _mesh_cache["side_table_brass_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ferr_prof: Array[Vector2] = [
			Vector2(0.013, 0.0), Vector2(0.015, 0.010), Vector2(0.017, 0.044), Vector2(0.016, 0.050),
		]
		for lx in [-1.0, 1.0]:
			for lz in [-1.0, 1.0]:
				_append_lathed_profile(st, Vector3(float(lx) * 0.296, 0.0, float(lz) * 0.236), ferr_prof, 8)
		m_brass = _commit_mesh(st, "side_table_brass_v2", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 3. KITCHEN_SINK_1950S (STANZA 3 — ACQUAIO ANNI '50 CON VASCA & COLLO D'OCA)
# ==============================================================================

static func build_kitchen_sink_1950s(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "kitchen_sink_1950s"

	# Legno verniciato liscio (stop moire wood_grain sulle antine): salvia scuro 1956 -> ardesia scura scrostata 2056
	var mat_wood_sage := _make_slot_mat(ageable, Color(0.19, 0.30, 0.25), 0.80, 0.0, null, "slate", 0.12)
	var mat_wood_dark := _make_slot_mat(ageable, Color(0.13, 0.21, 0.18), 0.86, 0.0, null, "slate", 0.09)
	var mat_stone := _make_slot_mat(ageable, Color(0.56, 0.58, 0.60), 1.0, 0.0, ProcTextures.stone_albedo(), "slate", 0.14)
	mat_stone.normal_enabled = true
	mat_stone.normal_texture = ProcTextures.stone_normal()
	mat_stone.normal_scale = 0.58
	mat_stone.roughness = 1.0
	mat_stone.roughness_texture = ProcTextures.stone_roughness()
	mat_stone.metallic_specular = 0.10
	mat_stone.uv1_scale = Vector3(2.2, 2.2, 1.0)
	var mat_stone_inner := _make_slot_mat(ageable, Color(0.34, 0.36, 0.38), 1.0, 0.0, ProcTextures.stone_albedo(), "slate", 0.10)
	mat_stone_inner.normal_enabled = true
	mat_stone_inner.normal_texture = ProcTextures.stone_normal()
	mat_stone_inner.normal_scale = 0.48
	mat_stone_inner.roughness = 1.0
	mat_stone_inner.roughness_texture = ProcTextures.stone_roughness()
	mat_stone_inner.metallic_specular = 0.10
	mat_stone_inner.uv1_scale = Vector3(2.0, 2.0, 1.0)
	var mat_brass := _make_slot_mat(ageable, Color(0.66, 0.49, 0.22), 0.32, 0.78, null, "brass_aged", 0.13)
	# Forza tonalita 2056 scura e fredda (mai lavello chiaro sotto la finestra nel 2056)
	for entry in ageable:
		var em: Material = entry.get("mat") as Material
		if em == mat_wood_sage:
			entry["future_color"] = Color(0.092, 0.122, 0.156)
		elif em == mat_wood_dark:
			entry["future_color"] = Color(0.068, 0.092, 0.124)
		elif em == mat_stone:
			entry["future_color"] = Color(0.095, 0.118, 0.148)
		elif em == mat_stone_inner:
			entry["future_color"] = Color(0.068, 0.085, 0.112)

	# Mobile in legno salvia liscio con 2 ampie antine incorniciate a telaio sul fronte -Z
	var m_cab: ArrayMesh
	if _mesh_cache.has("sink_cabinet_v2"):
		m_cab = _mesh_cache["sink_cabinet_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(0.0, 0.425, 0.0), Vector3(2.16, 0.69, 0.88), 0.016)
		# 2 cornici ante ampie e pulite sul fronte (-Z = -0.44)
		for dx in [-0.46, 0.46]:
			var x_c: float = float(dx)
			_append_beveled_box(st, Vector3(x_c - 0.36, 0.42, -0.445), Vector3(0.085, 0.56, 0.028), 0.008)
			_append_beveled_box(st, Vector3(x_c + 0.36, 0.42, -0.445), Vector3(0.085, 0.56, 0.028), 0.008)
			_append_beveled_box(st, Vector3(x_c, 0.665, -0.445), Vector3(0.81, 0.082, 0.028), 0.008)
			_append_beveled_box(st, Vector3(x_c, 0.175, -0.445), Vector3(0.81, 0.082, 0.028), 0.008)
		m_cab = _commit_mesh(st, "sink_cabinet_v2", "mat_wood")
	_attach_part(root, "mat_wood", m_cab, mat_wood_sage)

	# Zoccolo rientrato a Y = 0.0 + specchiature centrali incassate lisce delle 2 ante
	var m_dark: ArrayMesh
	if _mesh_cache.has("sink_dark_v2"):
		m_dark = _mesh_cache["sink_dark_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(0.0, 0.042, 0.02), Vector3(2.08, 0.084, 0.80), 0.010)
		for dx in [-0.46, 0.46]:
			_append_beveled_box(st, Vector3(float(dx), 0.42, -0.438), Vector3(0.64, 0.41, 0.018), 0.006)
		m_dark = _commit_mesh(st, "sink_dark_v2", "mat_wood_dark")
	_attach_part(root, "mat_wood_dark", m_dark, mat_wood_dark)

	# Piano in pietra serena con bordatura morbida (y = 0.77..0.84) + alzatina posteriore + fascia incavata
	var m_stone: ArrayMesh
	if _mesh_cache.has("sink_stone_v1"):
		m_stone = _mesh_cache["sink_stone_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(-0.76, 0.805, 0.0), Vector3(0.72, 0.072, 0.96), 0.015)
		_append_beveled_box(st, Vector3(0.76, 0.805, 0.0), Vector3(0.72, 0.072, 0.96), 0.015)
		_append_beveled_box(st, Vector3(0.0, 0.805, 0.355), Vector3(0.84, 0.072, 0.25), 0.014)
		_append_beveled_box(st, Vector3(0.0, 0.805, -0.375), Vector3(0.84, 0.072, 0.21), 0.014)
		_append_beveled_box(st, Vector3(0.0, 0.868, 0.435), Vector3(2.24, 0.076, 0.09), 0.012)
		m_stone = _commit_mesh(st, "sink_stone_v1", "mat_stone")
	_attach_part(root, "mat_stone", m_stone, mat_stone)

	# Vasca profonda realmente incavata (4 pareti interne + fondo)
	var m_basin: ArrayMesh
	if _mesh_cache.has("sink_basin_v1"):
		m_basin = _mesh_cache["sink_basin_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(0.0, 0.59, -0.02), Vector3(0.82, 0.036, 0.54), 0.008)
		_append_beveled_box(st, Vector3(-0.405, 0.695, -0.02), Vector3(0.036, 0.22, 0.54), 0.006)
		_append_beveled_box(st, Vector3(0.405, 0.695, -0.02), Vector3(0.036, 0.22, 0.54), 0.006)
		_append_beveled_box(st, Vector3(0.0, 0.695, 0.245), Vector3(0.82, 0.22, 0.036), 0.006)
		_append_beveled_box(st, Vector3(0.0, 0.695, -0.285), Vector3(0.82, 0.22, 0.036), 0.006)
		m_basin = _commit_mesh(st, "sink_basin_v1", "mat_stone_inner")
	_attach_part(root, "mat_stone_inner", m_basin, mat_stone_inner, false)

	# Rubinetto curvo a collo d'oca + 2 manopole a croce + piletta scarico + 2 pomelli ante
	var m_brass: ArrayMesh
	if _mesh_cache.has("sink_brass_v2"):
		m_brass = _mesh_cache["sink_brass_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var neck_pts: Array[Vector3] = [
			Vector3(0.0, 0.84, 0.34),
			Vector3(0.0, 0.96, 0.34),
			Vector3(0.0, 1.07, 0.31),
			Vector3(0.0, 1.12, 0.23),
			Vector3(0.0, 1.09, 0.14),
			Vector3(0.0, 1.01, 0.10),
		]
		var neck_r := PackedFloat32Array([0.028, 0.020, 0.017, 0.016, 0.015, 0.018])
		_append_swept_tube(st, neck_pts, neck_r, 10, true, true)
		for tx in [-0.12, 0.12]:
			var xf: float = float(tx)
			_append_lathed_profile(st, Vector3(xf, 0.84, 0.34), [Vector2(0.024, 0.0), Vector2(0.016, 0.055)], 8)
			_append_beveled_box(st, Vector3(xf, 0.905, 0.34), Vector3(0.072, 0.016, 0.016), 0.004)
			_append_beveled_box(st, Vector3(xf, 0.905, 0.34), Vector3(0.016, 0.016, 0.072), 0.004)
		_append_lathed_profile(st, Vector3(0.0, 0.608, -0.02), [Vector2(0.044, 0.0), Vector2(0.044, 0.009)], 12)
		# 2 pomelli torniti simmetrici vicino al centro
		for hx in [-0.16, 0.16]:
			_append_swept_tube(st, [Vector3(float(hx), 0.44, -0.452), Vector3(float(hx), 0.44, -0.486)], PackedFloat32Array([0.012, 0.022]), 8)
		m_brass = _commit_mesh(st, "sink_brass_v2", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 4. CELLO_CASE_OPEN (STANZA 4 — CUSTODIA SAGOMATA A VIOLONCELLO APERTA)
# ==============================================================================

static func _cello_silhouette_2d(scale_f: float = 1.0) -> Array[Vector2]:
	# Profilo simmetrico a 8 di violoncello lungo asse X (cassa a -X..+0.30, manico a +0.30..+0.72)
	var half_pts: Array[Vector2] = [
		Vector2(-0.68, 0.0),
		Vector2(-0.64, 0.19),
		Vector2(-0.50, 0.31),
		Vector2(-0.30, 0.32),
		Vector2(-0.14, 0.20),
		Vector2(-0.04, 0.17),
		Vector2(0.06, 0.24),
		Vector2(0.20, 0.24),
		Vector2(0.32, 0.14),
		Vector2(0.42, 0.095),
		Vector2(0.68, 0.082),
		Vector2(0.72, 0.0),
	]
	var out: Array[Vector2] = []
	for p in half_pts:
		out.append(p * scale_f)
	for i in range(half_pts.size() - 2, 0, -1):
		var q: Vector2 = half_pts[i]
		out.append(Vector2(q.x, -q.y) * scale_f)
	return out


static func build_cello_case_open(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "cello_case_open"

	var mat_shell := _make_slot_mat(ageable, Color(0.15, 0.11, 0.12), 0.72, 0.06, null, "walnut", 0.10)
	var mat_velvet := _make_slot_mat(ageable, Color(0.38, 0.11, 0.15), 0.94, 0.0, ProcTextures.fabric_weave(Color(0.38, 0.11, 0.15)), "plum", 0.11)
	var mat_trim := _make_slot_mat(ageable, Color(0.22, 0.14, 0.09), 0.86, 0.0, null, "walnut", 0.10)
	var mat_brass := _make_slot_mat(ageable, Color(0.76, 0.59, 0.26), 0.30, 0.82, null, "brass_aged", 0.13)
	for entry in ageable:
		if entry.get("mat") == mat_shell:
			entry["future_color"] = Color(0.115, 0.105, 0.142)
		elif entry.get("mat") == mat_velvet:
			entry["future_color"] = Color(0.168, 0.092, 0.165)
		elif entry.get("mat") == mat_trim:
			entry["future_color"] = Color(0.122, 0.112, 0.148)

	# Guscio inferiore sagomato + coperchio aperto inclinato su cerniere posteriori (+Z)
	var m_shell: ArrayMesh
	if _mesh_cache.has("cello_shell_v1"):
		m_shell = _mesh_cache["cello_shell_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var outer_p := _cello_silhouette_2d(1.0)
		# Fondo pieno inferiore (y = 0.014..0.11) + bordo perimetrale rialzato (y = 0.10..0.21)
		_append_extruded_polygon(st, outer_p, 0.014, 0.115, 0.014)
		# Parete perimetrale scavata ottenuta con anello spesso lungo il contorno sagomato
		var inner_p := _cello_silhouette_2d(0.84)
		var np: int = outer_p.size()
		for i in range(np):
			var inx: int = (i + 1) % np
			var oa: Vector2 = outer_p[i]
			var ob: Vector2 = outer_p[inx]
			var ia: Vector2 = inner_p[i]
			var ib: Vector2 = inner_p[inx]
			var wall_mid := Vector3((oa.x + ob.x) * 0.5, 0.165, (oa.y + ob.y) * 0.5)
			var out_n := Vector3(oa.x + ob.x, 0.0, oa.y + ob.y).normalized()
			# Esterno parete
			_emit_quad(
				st,
				Vector3(oa.x, 0.105, oa.y), Vector3(ob.x, 0.105, ob.y),
				Vector3(ob.x, 0.215, ob.y), Vector3(oa.x, 0.215, oa.y),
				Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
				out_n
			)
			# Cresta superiore del bordo
			_emit_quad(
				st,
				Vector3(oa.x, 0.215, oa.y), Vector3(ob.x, 0.215, ob.y),
				Vector3(ib.x, 0.215, ib.y), Vector3(ia.x, 0.215, ia.y),
				Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
				Vector3.UP
			)
			# Interno parete (rivolto verso il centro)
			_emit_quad(
				st,
				Vector3(ib.x, 0.105, ib.y), Vector3(ia.x, 0.105, ia.y),
				Vector3(ia.x, 0.215, ia.y), Vector3(ib.x, 0.215, ib.y),
				Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
				-out_n
			)
		# Coperchio sagomato aperto inclinato di ~52 gradi sul lato posteriore (+Z = 0.27)
		var lid_rot := Vector3(0.92, 0.0, 0.0)
		var lid_pivot := Vector3(0.0, 0.215, 0.26)
		var lid_bx := Basis.from_euler(lid_rot)
		var lid_center_off := lid_pivot + lid_bx * Vector3(0.0, 0.0, -0.26)
		_append_extruded_polygon(st, outer_p, 0.0, 0.068, 0.015, lid_center_off, lid_rot)
		m_shell = _commit_mesh(st, "cello_shell_v1", "mat_leather")
	_attach_part(root, "mat_leather", m_shell, mat_shell)

	# Rivestimento interno scavato in velluto scuro + poggiatesta manico + interno coperchio
	var m_vel: ArrayMesh
	if _mesh_cache.has("cello_velvet_v1"):
		m_vel = _mesh_cache["cello_velvet_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner_bed := _cello_silhouette_2d(0.84)
		_append_extruded_polygon(st, inner_bed, 0.108, 0.150, 0.010)
		# Culla sagomata per il manico
		_append_beveled_box(st, Vector3(0.38, 0.172, 0.0), Vector3(0.11, 0.056, 0.14), 0.012)
		# Interno velluto sul coperchio aperto
		var lid_rot := Vector3(0.92, 0.0, 0.0)
		var lid_pivot := Vector3(0.0, 0.215, 0.26)
		var lid_bx := Basis.from_euler(lid_rot)
		var lid_center_off := lid_pivot + lid_bx * Vector3(0.0, -0.012, -0.26)
		_append_extruded_polygon(st, _cello_silhouette_2d(0.84), 0.0, 0.022, 0.006, lid_center_off, lid_rot)
		m_vel = _commit_mesh(st, "cello_velvet_v1", "mat_velvet")
	_attach_part(root, "mat_velvet", m_vel, mat_velvet, false)

	# Cinghie interne sottili in cuoio + maniglia laterale
	var m_trim: ArrayMesh
	if _mesh_cache.has("cello_trim_v1"):
		m_trim = _mesh_cache["cello_trim_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(-0.34, 0.156, 0.0), Vector3(0.038, 0.010, 0.44), 0.003)
		_append_beveled_box(st, Vector3(0.38, 0.203, 0.0), Vector3(0.034, 0.010, 0.16), 0.003)
		# Maniglia in cuoio sul fronte (-Z)
		var h_pts: Array[Vector3] = [
			Vector3(-0.08, 0.12, -0.21),
			Vector3(-0.07, 0.12, -0.265),
			Vector3(0.07, 0.12, -0.265),
			Vector3(0.08, 0.12, -0.21),
		]
		_append_swept_tube(st, h_pts, PackedFloat32Array([0.013, 0.015, 0.015, 0.013]), 6)
		m_trim = _commit_mesh(st, "cello_trim_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_trim, mat_trim, false)

	# 4 piedini bassi a Y = 0.0, 2 cerniere posteriori e 3 chiusure in ottone
	var m_brass: ArrayMesh
	if _mesh_cache.has("cello_brass_v1"):
		m_brass = _mesh_cache["cello_brass_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stud_p: Array[Vector2] = [Vector2(0.022, 0.0), Vector2(0.024, 0.018)]
		for sp in [Vector3(-0.48, 0.0, -0.20), Vector3(-0.48, 0.0, 0.20), Vector3(0.18, 0.0, -0.16), Vector3(0.18, 0.0, 0.16)]:
			_append_lathed_profile(st, sp as Vector3, stud_p, 8)
		# 2 cerniere posteriori
		for hx in [-0.36, 0.14]:
			_append_beveled_box(st, Vector3(float(hx), 0.215, 0.27), Vector3(0.068, 0.028, 0.024), 0.005)
		# 3 fibbie anteriori
		for cx in [-0.42, 0.08, 0.50]:
			var cz: float = -0.31 if cx < -0.2 else (-0.23 if cx < 0.3 else -0.09)
			_append_beveled_box(st, Vector3(float(cx), 0.175, cz), Vector3(0.044, 0.048, 0.022), 0.005)
		m_brass = _commit_mesh(st, "cello_brass_v1", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 5. WICKER_BASKET (STANZA 1 — CESTA IN VIMINI CON BORDO TOROIDALE & COPERTINA)
# ==============================================================================

static func build_wicker_basket(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "wicker_basket"

	var w_tex := ProcTextures.wicker_weave(Color(0.56, 0.39, 0.22))
	var mat_wicker := _make_slot_mat(ageable, Color(0.92, 0.86, 0.78), 0.90, 0.0, w_tex, "walnut", 0.18)
	var mat_rim := _make_slot_mat(ageable, Color(0.46, 0.31, 0.17), 0.92, 0.0, w_tex, "walnut", 0.15)
	var mat_blanket := _make_slot_mat(ageable, Color(0.86, 0.80, 0.74), 0.94, 0.0, ProcTextures.fabric_weave(Color(0.54, 0.25, 0.22)), "plum", 0.17)

	# Parete cesta svasata ovale con base a Y = 0.0 + cavità interna reale
	var m_body: ArrayMesh
	if _mesh_cache.has("wicker_body_v1"):
		m_body = _mesh_cache["wicker_body_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var basket_prof: Array[Vector2] = [
			Vector2(0.28, 0.0),
			Vector2(0.31, 0.055),
			Vector2(0.34, 0.140),
			Vector2(0.36, 0.235),
			Vector2(0.33, 0.245),
			Vector2(0.30, 0.140),
			Vector2(0.26, 0.042),
		]
		_append_lathed_profile(st, Vector3.ZERO, basket_prof, 18, Vector2(1.06, 0.88), Vector3.ZERO, true, true, 18, 0.016)
		m_body = _commit_mesh(st, "wicker_body_v1", "mat_wicker")
	_attach_part(root, "mat_wicker", m_body, mat_wicker)

	# Bordo intrecciato toroidale spesso + 2 manici laterali ad arco
	var m_rim: ArrayMesh
	if _mesh_cache.has("wicker_rim_v1"):
		m_rim = _mesh_cache["wicker_rim_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_torus_ring(st, Vector3(0.0, 0.242, 0.0), 0.365, 0.305, 0.032, 22, 7, Vector3.ZERO, 0.12, 16.0)
		for side_f in [-1.0, 1.0]:
			var sx: float = float(side_f) * 0.365
			var h_pts: Array[Vector3] = [
				Vector3(sx, 0.245, -0.095),
				Vector3(sx * 1.06, 0.315, -0.060),
				Vector3(sx * 1.08, 0.345, 0.0),
				Vector3(sx * 1.06, 0.315, 0.060),
				Vector3(sx, 0.245, 0.095),
			]
			_append_swept_tube(st, h_pts, PackedFloat32Array([0.018, 0.020, 0.022, 0.020, 0.018]), 7)
		m_rim = _commit_mesh(st, "wicker_rim_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_rim, mat_rim)

	# Copertina morbida piegata sul fondo
	var m_blanket: ArrayMesh
	if _mesh_cache.has("wicker_blanket_v1"):
		m_blanket = _mesh_cache["wicker_blanket_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_pillowed_cushion(st, Vector3(0.0, 0.095, 0.0), Vector3(0.54, 0.105, 0.44), Vector3(0.0, 0.14, 0.0), 8, 8, 0.25)
		_append_pillowed_cushion(st, Vector3(-0.08, 0.140, -0.04), Vector3(0.32, 0.062, 0.28), Vector3(0.04, -0.32, 0.06), 6, 6, 0.22)
		m_blanket = _commit_mesh(st, "wicker_blanket_v1", "mat_blanket")
	_attach_part(root, "mat_blanket", m_blanket, mat_blanket, false)

	return root


# ==============================================================================
# 6. VINTAGE_SUITCASE (STANZA 1 — VALIGIA SMUSSATA CON ANGOLARI & CINGHIE)
# ==============================================================================

static func build_vintage_suitcase(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "vintage_suitcase"

	var l_tex := ProcTextures.fabric_weave(Color(0.36, 0.20, 0.12))
	var mat_leather := _make_slot_mat(ageable, Color(0.78, 0.70, 0.62), 0.82, 0.04, l_tex, "walnut", 0.12)
	var mat_strap := _make_slot_mat(ageable, Color(0.20, 0.11, 0.07), 0.86, 0.02, null, "walnut", 0.09)
	var mat_brass := _make_slot_mat(ageable, Color(0.76, 0.59, 0.26), 0.30, 0.82, null, "brass_aged", 0.15)

	# Corpo valigia smussato (metà inferiore + coperchio bombato)
	var m_body: ArrayMesh
	if _mesh_cache.has("suitcase_body_v1"):
		m_body = _mesh_cache["suitcase_body_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(0.0, 0.092, 0.0), Vector3(0.82, 0.160, 0.56), 0.026)
		_append_beveled_box(st, Vector3(0.0, 0.202, 0.0), Vector3(0.81, 0.086, 0.55), 0.024)
		m_body = _commit_mesh(st, "suitcase_body_v1", "mat_leather")
	_attach_part(root, "mat_leather", m_body, mat_leather)

	# 2 cinghie avvolgenti in cuoio scuro + bordino giunzione + maniglia sagomata sul fronte -Z
	var m_strap: ArrayMesh
	if _mesh_cache.has("suitcase_strap_v1"):
		m_strap = _mesh_cache["suitcase_strap_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx in [-0.25, 0.25]:
			_append_beveled_box(st, Vector3(float(sx), 0.130, 0.0), Vector3(0.046, 0.246, 0.574), 0.008)
		_append_beveled_box(st, Vector3(0.0, 0.166, 0.0), Vector3(0.826, 0.016, 0.566), 0.004)
		# Maniglia sagomata sul fronte -Z
		var h_pts: Array[Vector3] = [
			Vector3(-0.105, 0.132, -0.278),
			Vector3(-0.092, 0.134, -0.335),
			Vector3(0.0, 0.136, -0.348),
			Vector3(0.092, 0.134, -0.335),
			Vector3(0.105, 0.132, -0.278),
		]
		_append_swept_tube(st, h_pts, PackedFloat32Array([0.013, 0.017, 0.020, 0.017, 0.013]), 7)
		m_strap = _commit_mesh(st, "suitcase_strap_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_strap, mat_strap, false)

	# 8 angolari rinforzati, 2 fibbie, 2 chiusure frontali e 4 piedini a Y = 0.0
	var m_brass: ArrayMesh
	if _mesh_cache.has("suitcase_brass_v1"):
		m_brass = _mesh_cache["suitcase_brass_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# 4 piedini esatti a Y = 0.0
		for fx in [-0.32, 0.32]:
			for fz in [-0.20, 0.20]:
				_append_lathed_profile(st, Vector3(float(fx), 0.0, float(fz)), [Vector2(0.020, 0.0), Vector2(0.022, 0.016)], 8)
		# 8 angolari rinforzati smussati
		for cx in [-0.392, 0.392]:
			for cz in [-0.262, 0.262]:
				for cy in [0.032, 0.228]:
					_append_beveled_box(st, Vector3(float(cx), float(cy), float(cz)), Vector3(0.056, 0.044, 0.056), 0.012)
		# 2 fibbie sulle cinghie (sopra e fronte -Z) + 2 ganci maniglia
		for sx in [-0.25, 0.25]:
			_append_beveled_box(st, Vector3(float(sx), 0.252, -0.09), Vector3(0.062, 0.016, 0.046), 0.004)
			_append_beveled_box(st, Vector3(float(sx), 0.164, -0.292), Vector3(0.058, 0.052, 0.022), 0.005)
		for hx in [-0.105, 0.105]:
			_append_beveled_box(st, Vector3(float(hx), 0.132, -0.284), Vector3(0.028, 0.032, 0.020), 0.004)
		m_brass = _commit_mesh(st, "suitcase_brass_v1", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 7. ARCHIVE_BOX_OPEN (STANZA 2 — SCATOLA D'ARCHIVIO PARETI SOTTILI & 4 ALETTE)
# ==============================================================================

static func build_archive_box_open(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "archive_box_open"

	var mat_card := _make_slot_mat(ageable, Color(0.48, 0.36, 0.22), 0.94, 0.0, ProcTextures.fabric_weave(Color(0.46, 0.34, 0.21)), "walnut", 0.13)
	var mat_tape := _make_slot_mat(ageable, Color(0.32, 0.23, 0.14), 0.92, 0.0, null, "walnut", 0.10)
	var mat_label := _make_slot_mat(ageable, Color(0.66, 0.60, 0.50), 0.92, 0.0, null, "slate", 0.12)

	# Fondo + 4 pareti sottili reali (cavo dentro!) + 4 alette piegate ad angoli variati
	var m_box: ArrayMesh
	if _mesh_cache.has("archive_box_body_v2"):
		m_box = _mesh_cache["archive_box_body_v2"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bw: float = 0.56
		var bd: float = 0.46
		var bh: float = 0.34
		var t: float = 0.022
		# Fondo esatto a Y = 0.0
		_append_beveled_box(st, Vector3(0.0, t * 0.5, 0.0), Vector3(bw, t, bd), 0.004)
		# 4 pareti sottili giuntate sul fondo
		_append_beveled_box(st, Vector3(0.0, bh * 0.5, -bd * 0.5 + t * 0.5), Vector3(bw, bh, t), 0.004)
		_append_beveled_box(st, Vector3(0.0, bh * 0.5, bd * 0.5 - t * 0.5), Vector3(bw, bh, t), 0.004)
		_append_beveled_box(st, Vector3(-bw * 0.5 + t * 0.5, bh * 0.5, 0.0), Vector3(t, bh, bd - t * 1.6), 0.004)
		_append_beveled_box(st, Vector3(bw * 0.5 - t * 0.5, bh * 0.5, 0.0), Vector3(t, bh, bd - t * 1.6), 0.004)

		# 4 alette superiori piegate verso l'esterno con spessore netto (0.018m) e angoli variati
		var fl_len_z: float = bd * 0.46
		var ang_f: float = deg_to_rad(112.0)
		var bf := Basis.from_euler(Vector3(-ang_f, 0.0, 0.0))
		_append_beveled_box(st, Vector3(0.0, bh, -bd * 0.5 + t * 0.4) + bf * Vector3(0.0, fl_len_z * 0.5, 0.0), Vector3(bw - 0.014, fl_len_z, 0.018), 0.004, Vector3(-ang_f, 0.0, 0.0))
		var ang_b: float = deg_to_rad(126.0)
		var bb := Basis.from_euler(Vector3(ang_b, 0.0, 0.0))
		_append_beveled_box(st, Vector3(0.0, bh, bd * 0.5 - t * 0.4) + bb * Vector3(0.0, fl_len_z * 0.5, 0.0), Vector3(bw - 0.014, fl_len_z, 0.018), 0.004, Vector3(ang_b, 0.0, 0.0))
		var fl_len_x: float = bw * 0.40
		var ang_l: float = deg_to_rad(98.0)
		var bl := Basis.from_euler(Vector3(0.0, 0.0, ang_l))
		_append_beveled_box(st, Vector3(-bw * 0.5 + t * 0.4, bh, 0.0) + bl * Vector3(0.0, fl_len_x * 0.5, 0.0), Vector3(0.018, fl_len_x, bd - 0.022), 0.004, Vector3(0.0, 0.0, ang_l))
		var ang_r: float = deg_to_rad(118.0)
		var br := Basis.from_euler(Vector3(0.0, 0.0, -ang_r))
		_append_beveled_box(st, Vector3(bw * 0.5 - t * 0.4, bh, 0.0) + br * Vector3(0.0, fl_len_x * 0.5, 0.0), Vector3(0.018, fl_len_x, bd - 0.022), 0.004, Vector3(0.0, 0.0, -ang_r))

		m_box = _commit_mesh(st, "archive_box_body_v2", "mat_cardboard")
	_attach_part(root, "mat_cardboard", m_box, mat_card)

	# Nastri di rinforzo angolari e giuntura inferiore
	var m_tape: ArrayMesh
	if _mesh_cache.has("archive_box_tape_v1"):
		m_tape = _mesh_cache["archive_box_tape_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cx in [-0.278, 0.278]:
			for cz in [-0.228, 0.228]:
				_append_beveled_box(st, Vector3(float(cx), 0.17, float(cz)), Vector3(0.024, 0.33, 0.024), 0.004)
		m_tape = _commit_mesh(st, "archive_box_tape_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_tape, mat_tape, false)

	# Etichetta d'archivio sul fronte (-Z)
	var m_lbl: ArrayMesh
	if _mesh_cache.has("archive_box_label_v1"):
		m_lbl = _mesh_cache["archive_box_label_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_beveled_box(st, Vector3(0.0, 0.18, -0.233), Vector3(0.22, 0.11, 0.008), 0.002)
		m_lbl = _commit_mesh(st, "archive_box_label_v1", "mat_cloth")
	_attach_part(root, "mat_cloth", m_lbl, mat_label, false)

	return root


# ==============================================================================
# 8. WOOD_CRATE_SLATS (STANZA 3 — CASSETTA A DOGHE REALI CON CANOVACCIO)
# ==============================================================================

static func build_wood_crate_slats(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "wood_crate_slats"

	var plank_tex := ProcTextures.wood_aged_grain(Color(0.46, 0.31, 0.19), Color(0.26, 0.17, 0.10))
	var dark_tex := ProcTextures.wood_aged_grain(Color(0.30, 0.19, 0.12), Color(0.18, 0.11, 0.07))
	var mat_wood := _make_slot_mat(ageable, Color(0.88, 0.82, 0.74), 1.0, 0.0, plank_tex, "walnut", 0.18)
	mat_wood.normal_enabled = true
	mat_wood.normal_texture = ProcTextures.wood_aged_normal()
	mat_wood.normal_scale = 0.46
	mat_wood.roughness = 1.0
	mat_wood.roughness_texture = ProcTextures.wood_aged_roughness()
	mat_wood.metallic_specular = 0.15
	var mat_posts := _make_slot_mat(ageable, Color(0.76, 0.70, 0.64), 1.0, 0.0, dark_tex, "walnut", 0.14)
	mat_posts.normal_enabled = true
	mat_posts.normal_texture = ProcTextures.wood_aged_normal()
	mat_posts.normal_scale = 0.46
	mat_posts.roughness = 1.0
	mat_posts.roughness_texture = ProcTextures.wood_aged_roughness()
	mat_posts.metallic_specular = 0.15
	var mat_cloth := _make_slot_mat(ageable, Color(0.86, 0.82, 0.76), 1.0, 0.0, ProcTextures.gingham_cloth(), "slate", 0.17)
	mat_cloth.normal_enabled = true
	mat_cloth.normal_texture = ProcTextures.linen_normal()
	mat_cloth.normal_scale = 0.32
	mat_cloth.roughness = 1.0
	mat_cloth.roughness_texture = ProcTextures.linen_roughness()
	mat_cloth.metallic_specular = 0.04

	# 4 montanti angolari a Y = 0.0 + listelli di fondo
	var m_posts: ArrayMesh
	if _mesh_cache.has("crate_posts_v1"):
		m_posts = _mesh_cache["crate_posts_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cx in [-0.315, 0.315]:
			for cz in [-0.235, 0.235]:
				_append_beveled_box(st, Vector3(float(cx), 0.185, float(cz)), Vector3(0.056, 0.370, 0.056), 0.008)
		# 4 assicelle sul fondo con aria reale
		for bz in [-0.18, -0.06, 0.06, 0.18]:
			_append_beveled_box(st, Vector3(0.0, 0.022, float(bz)), Vector3(0.64, 0.022, 0.092), 0.004)
		m_posts = _commit_mesh(st, "crate_posts_v1", "mat_wood_dark")
	_attach_part(root, "mat_wood_dark", m_posts, mat_posts)

	# 3 file di doghe orizzontali reali spaziate sui 4 lati
	var m_slats: ArrayMesh
	if _mesh_cache.has("crate_slats_v1"):
		m_slats = _mesh_cache["crate_slats_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sy in [0.068, 0.192, 0.316]:
			var yf: float = float(sy)
			# Doghe fronte (-Z) e retro (+Z)
			_append_beveled_box(st, Vector3(0.0, yf, -0.268), Vector3(0.71, 0.088, 0.022), 0.005)
			_append_beveled_box(st, Vector3(0.0, yf, 0.268), Vector3(0.71, 0.088, 0.022), 0.005)
			# Doghe sinistra (-X) e destra (+X)
			_append_beveled_box(st, Vector3(-0.348, yf, 0.0), Vector3(0.022, 0.088, 0.52), 0.005)
			_append_beveled_box(st, Vector3(0.348, yf, 0.0), Vector3(0.022, 0.088, 0.52), 0.005)
		m_slats = _commit_mesh(st, "crate_slats_v1", "mat_wood")
	_attach_part(root, "mat_wood", m_slats, mat_wood)

	# Canovaccio morbido piegato sul fondo della cassetta
	var m_cloth: ArrayMesh
	if _mesh_cache.has("crate_cloth_v1"):
		m_cloth = _mesh_cache["crate_cloth_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_pillowed_cushion(st, Vector3(0.0, 0.062, 0.0), Vector3(0.56, 0.056, 0.40), Vector3(0.0, 0.08, 0.0), 8, 8, 0.22)
		_append_pillowed_cushion(st, Vector3(0.10, 0.090, -0.04), Vector3(0.26, 0.036, 0.24), Vector3(0.03, -0.26, -0.05), 6, 6, 0.20)
		m_cloth = _commit_mesh(st, "crate_cloth_v1", "mat_cloth")
	_attach_part(root, "mat_cloth", m_cloth, mat_cloth, false)

	return root


# ==============================================================================
# 9. POUF_TUFTED (STANZE 1 E 4 — POUF CAPITONNÉ CON PIPING, BOTTONE & PIEDINI)
# ==============================================================================

static func build_pouf_tufted(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "pouf_tufted"

	var fab_tex := ProcTextures.fabric_weave(Color(0.48, 0.17, 0.19))
	var mat_fabric := _make_slot_mat(ageable, Color(0.90, 0.86, 0.82), 0.92, 0.0, fab_tex, "plum", 0.17)
	var mat_trim := _make_slot_mat(ageable, Color(0.28, 0.10, 0.12), 0.94, 0.0, null, "plum", 0.12)
	var mat_wood := _make_slot_mat(ageable, Color(0.24, 0.14, 0.09), 0.84, 0.0, null, "walnut", 0.13)
	var mat_brass := _make_slot_mat(ageable, Color(0.80, 0.64, 0.28), 0.30, 0.82, null, "brass_aged", 0.18)

	# 4 piedini torniti bassi a Y = 0.0
	var m_wood: ArrayMesh
	if _mesh_cache.has("pouf_wood_v1"):
		m_wood = _mesh_cache["pouf_wood_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var p_foot: Array[Vector2] = [Vector2(0.024, 0.0), Vector2(0.032, 0.032), Vector2(0.042, 0.072)]
		for fx in [-0.23, 0.23]:
			for fz in [-0.23, 0.23]:
				_append_lathed_profile(st, Vector3(float(fx), 0.0, float(fz)), p_foot, 10)
		m_wood = _commit_mesh(st, "pouf_wood_v1", "mat_wood_dark")
	_attach_part(root, "mat_wood_dark", m_wood, mat_wood)

	# Corpo bombato imbottito con pieghe morbide + cuscino superiore con fossetta centrale
	var m_fab: ArrayMesh
	if _mesh_cache.has("pouf_fabric_v1"):
		m_fab = _mesh_cache["pouf_fabric_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var body_prof: Array[Vector2] = [
			Vector2(0.355, 0.068),
			Vector2(0.395, 0.115),
			Vector2(0.418, 0.205),
			Vector2(0.412, 0.305),
			Vector2(0.392, 0.345),
			Vector2(0.325, 0.395),
			Vector2(0.180, 0.418),
			Vector2(0.052, 0.396),
			Vector2(0.008, 0.388),
		]
		_append_lathed_profile(st, Vector3.ZERO, body_prof, 22, Vector2.ONE, Vector3.ZERO, true, true, 12, 0.015)
		m_fab = _commit_mesh(st, "pouf_fabric_v1", "mat_fabric")
	_attach_part(root, "mat_fabric", m_fab, mat_fabric)

	# Doppio piping perimetrale + bottone centrale affondato + 8 nervature radiali
	var m_trim: ArrayMesh
	if _mesh_cache.has("pouf_trim_v1"):
		m_trim = _mesh_cache["pouf_trim_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_torus_ring(st, Vector3(0.0, 0.075, 0.0), 0.375, 0.375, 0.013, 22, 6)
		_append_torus_ring(st, Vector3(0.0, 0.340, 0.0), 0.402, 0.402, 0.014, 22, 6)
		# Bottone capitonné affondato al centro
		_append_pillowed_cushion(st, Vector3(0.0, 0.396, 0.0), Vector3(0.068, 0.026, 0.068), Vector3.ZERO, 8, 8, 0.25)
		# 8 piccole pieghe radiali
		for pi in range(8):
			var ang: float = float(pi) * (PI * 0.25)
			var p0 := Vector3(cos(ang) * 0.045, 0.398, sin(ang) * 0.045)
			var p1 := Vector3(cos(ang) * 0.210, 0.412, sin(ang) * 0.210)
			var p2 := Vector3(cos(ang) * 0.370, 0.362, sin(ang) * 0.370)
			_append_swept_tube(st, [p0, p1, p2], PackedFloat32Array([0.006, 0.007, 0.006]), 5)
		m_trim = _commit_mesh(st, "pouf_trim_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_trim, mat_trim, false)

	# 4 puntali ottone a Y = 0.0
	var m_brass: ArrayMesh
	if _mesh_cache.has("pouf_brass_v1"):
		m_brass = _mesh_cache["pouf_brass_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bp: Array[Vector2] = [Vector2(0.024, 0.0), Vector2(0.027, 0.016)]
		for fx in [-0.23, 0.23]:
			for fz in [-0.23, 0.23]:
				_append_lathed_profile(st, Vector3(float(fx), 0.0, float(fz)), bp, 8)
		m_brass = _commit_mesh(st, "pouf_brass_v1", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# 10. CAT_CUSHION_LOW (STANZA 1 — CUCCIA MORBIDA SCULPTED DAVANTI AL CAMINO)
# ==============================================================================

static func build_cat_cushion_low(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "cat_cushion_low"

	# Palette cuccia morbida: bordeaux/ocra 1956 -> blu-antracite polveroso 2056
	var outer_tex := ProcTextures.fabric_weave(Color(0.38, 0.14, 0.15))
	var inner_tex := ProcTextures.fabric_weave(Color(0.56, 0.42, 0.24))
	var mat_bolster := _make_slot_mat(ageable, Color(0.86, 0.80, 0.76), 0.94, 0.0, outer_tex, "slate", 0.13)
	var mat_pad := _make_slot_mat(ageable, Color(0.86, 0.80, 0.74), 0.94, 0.0, inner_tex, "slate", 0.12)
	var mat_trim := _make_slot_mat(ageable, Color(0.24, 0.10, 0.11), 0.95, 0.0, null, "slate", 0.10)
	for entry in ageable:
		var cm: Material = entry.get("mat") as Material
		if cm == mat_bolster:
			entry["future_color"] = Color(0.14, 0.17, 0.23)
		elif cm == mat_pad:
			entry["future_color"] = Color(0.19, 0.23, 0.30)
		elif cm == mat_trim:
			entry["future_color"] = Color(0.10, 0.12, 0.17)

	# Bordo imbottito morbido ovale a Y = 0.0 con morbide pieghe perimetrali
	var m_bolster: ArrayMesh
	if _mesh_cache.has("cat_cushion_bolster_v1"):
		m_bolster = _mesh_cache["cat_cushion_bolster_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim_prof: Array[Vector2] = [
			Vector2(0.38, 0.0),
			Vector2(0.44, 0.025),
			Vector2(0.455, 0.072),
			Vector2(0.425, 0.122),
			Vector2(0.355, 0.136),
			Vector2(0.295, 0.108),
			Vector2(0.275, 0.068),
		]
		_append_lathed_profile(st, Vector3.ZERO, rim_prof, 22, Vector2(1.06, 0.94), Vector3.ZERO, true, false, 14, 0.012)
		m_bolster = _commit_mesh(st, "cat_cushion_bolster_v1", "mat_fabric")
	_attach_part(root, "mat_fabric", m_bolster, mat_bolster)

	# Cuscino centrale morbido leggermente avvallato al centro
	var m_pad: ArrayMesh
	if _mesh_cache.has("cat_cushion_pad_v1"):
		m_pad = _mesh_cache["cat_cushion_pad_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_pillowed_cushion(st, Vector3(0.0, 0.062, 0.0), Vector3(0.68, 0.092, 0.60), Vector3.ZERO, 10, 10, 0.24, 0.18)
		m_pad = _commit_mesh(st, "cat_cushion_pad_v1", "mat_cloth")
	_attach_part(root, "mat_cloth", m_pad, mat_pad, false)

	# Bordino piping cucito + piccolo bottone centrale morbido
	var m_trim: ArrayMesh
	if _mesh_cache.has("cat_cushion_trim_v1"):
		m_trim = _mesh_cache["cat_cushion_trim_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_torus_ring(st, Vector3(0.0, 0.118, 0.0), 0.420, 0.372, 0.010, 22, 6)
		_append_pillowed_cushion(st, Vector3(0.0, 0.096, 0.0), Vector3(0.048, 0.018, 0.048), Vector3.ZERO, 6, 6, 0.20)
		m_trim = _commit_mesh(st, "cat_cushion_trim_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_trim, mat_trim, false)

	return root


# ==============================================================================
# 11. VIOLIN_CASE_CLOSED (STANZA 4 — CUSTODIA VIOLINO SAGOMATA CHIUSA)
# ==============================================================================

static func build_violin_case_closed(ageable: Array[Dictionary]) -> Node3D:
	var root := Node3D.new()
	root.name = "violin_case_closed"

	var mat_shell := _make_slot_mat(ageable, Color(0.16, 0.12, 0.12), 0.78, 0.05, null, "walnut", 0.11)
	var mat_trim := _make_slot_mat(ageable, Color(0.24, 0.15, 0.10), 0.86, 0.02, null, "walnut", 0.10)
	var mat_brass := _make_slot_mat(ageable, Color(0.76, 0.59, 0.26), 0.30, 0.82, null, "brass_aged", 0.15)

	var m_shell: ArrayMesh
	if _mesh_cache.has("violin_case_shell_v1"):
		m_shell = _mesh_cache["violin_case_shell_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v_poly := _cello_silhouette_2d(0.56)
		_append_extruded_polygon(st, v_poly, 0.008, 0.088, 0.012)
		# Coperchio leggermente bombato e sagomato
		var lid_poly := _cello_silhouette_2d(0.52)
		_append_extruded_polygon(st, lid_poly, 0.082, 0.124, 0.014)
		m_shell = _commit_mesh(st, "violin_case_shell_v1", "mat_leather")
	_attach_part(root, "mat_leather", m_shell, mat_shell)

	var m_trim: ArrayMesh
	if _mesh_cache.has("violin_case_trim_v1"):
		m_trim = _mesh_cache["violin_case_trim_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h_pts: Array[Vector3] = [
			Vector3(-0.06, 0.068, -0.145),
			Vector3(-0.05, 0.068, -0.185),
			Vector3(0.05, 0.068, -0.185),
			Vector3(0.06, 0.068, -0.145),
		]
		_append_swept_tube(st, h_pts, PackedFloat32Array([0.009, 0.011, 0.011, 0.009]), 6)
		m_trim = _commit_mesh(st, "violin_case_trim_v1", "mat_trim")
	_attach_part(root, "mat_trim", m_trim, mat_trim, false)

	var m_brass: ArrayMesh
	if _mesh_cache.has("violin_case_brass_v1"):
		m_brass = _mesh_cache["violin_case_brass_v1"] as ArrayMesh
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var stud_p: Array[Vector2] = [Vector2(0.012, 0.0), Vector2(0.014, 0.010)]
		for sp in [Vector3(-0.24, 0.0, -0.10), Vector3(-0.24, 0.0, 0.10), Vector3(0.14, 0.0, -0.07), Vector3(0.14, 0.0, 0.07)]:
			_append_lathed_profile(st, sp as Vector3, stud_p, 6)
		for cx in [-0.22, 0.04, 0.24]:
			var cz: float = -0.175 if cx < -0.1 else (-0.125 if cx < 0.15 else -0.055)
			_append_beveled_box(st, Vector3(float(cx), 0.082, cz), Vector3(0.028, 0.026, 0.016), 0.003)
		m_brass = _commit_mesh(st, "violin_case_brass_v1", "mat_brass")
	_attach_part(root, "mat_brass", m_brass, mat_brass, false)

	return root


# ==============================================================================
# AUDIT GEOMETRICO & ANTI-GRIGIO 2056 (USATO DA WORKBENCH_RUNNER)
# ==============================================================================

static func audit_asset(root: Node3D, ageable_list: Array[Dictionary]) -> Dictionary:
	var tris: int = 0
	var verts: int = 0
	var bad_normals: int = 0
	var min_pt := Vector3(INF, INF, INF)
	var max_pt := Vector3(-INF, -INF, -INF)
	var slots: Array[String] = []

	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.mesh
			if m != null:
				for si in range(m.get_surface_count()):
					var sname: String = m.surface_get_name(si)
					if not sname.is_empty() and not slots.has(sname):
						slots.append(sname)
					var arr: Array = m.surface_get_arrays(si)
					if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
						var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
						verts += pv.size()
						tris += int(pv.size() / 3)
						for v in pv:
							min_pt.x = minf(min_pt.x, v.x)
							min_pt.y = minf(min_pt.y, v.y)
							min_pt.z = minf(min_pt.z, v.z)
							max_pt.x = maxf(max_pt.x, v.x)
							max_pt.y = maxf(max_pt.y, v.y)
							max_pt.z = maxf(max_pt.z, v.z)
					if arr.size() > Mesh.ARRAY_NORMAL and arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
						var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
						for nv in pn:
							if nv.length_squared() < 0.25 or is_nan(nv.x) or is_nan(nv.y) or is_nan(nv.z):
								bad_normals += 1
		for ch in n.get_children():
			stack.append(ch)

	var max_2056_luma: float = 0.0
	var min_2056_rough: float = 1.0
	for entry in ageable_list:
		var fc: Color = entry.get("future_color", Color.BLACK) as Color
		max_2056_luma = maxf(max_2056_luma, ModelMaterialAdapter.luminance(fc))
		min_2056_rough = minf(min_2056_rough, float(entry.get("future_rough", 1.0)))

	var size_v := (max_pt - min_pt) if min_pt.x < INF else Vector3.ZERO
	var grounded_ok: bool = min_pt.x < INF and absf(min_pt.y) <= 0.015
	var material_ok: bool = max_2056_luma <= ModelMaterialAdapter.MAX_2056_LUMA + 0.005 and min_2056_rough >= ModelMaterialAdapter.MIN_2056_ROUGH - 0.005
	return {
		"name": root.name,
		"tris": tris,
		"verts": verts,
		"bad_normals": bad_normals,
		"min_y": min_pt.y if min_pt.x < INF else 999.0,
		"size": size_v,
		"slots": slots,
		"max_2056_luma": max_2056_luma,
		"min_2056_rough": min_2056_rough,
		"grounded_ok": grounded_ok,
		"material_ok": material_ok,
		"ok": tris > 0 and bad_normals == 0 and grounded_ok and material_ok,
	}


static func clear_cache() -> void:
	_mesh_cache.clear()

