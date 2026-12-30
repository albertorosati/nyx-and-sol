"""
Generatore procedurale headless Blender 4.0+ per Sol e Nyx (Nyx & Sol: Echi nel Tempo).

Esecuzione:
    blender --background --python tools/blender_gen/gen_cats.py

Output:
    godot/assets/models/sol.glb
    godot/assets/models/nyx.glb

Convenzioni (docs/context/models-pipeline.md):
    - 1 unita Blender = 1 metro Godot (Scala reale: ~0.30m al garrese, ~0.41m orecchie, ~0.58m muso-groppa)
    - In Blender: fronte = +Y, alto = +Z, sinistra = +X, base zampe = Z=0.0
    - Dopo export glTF Y-up: in Godot fronte = -Z, alto = +Y, base zampe = Y=0.0
    - Singola mesh organica continua (Subdivision Surface lv.1 applicata prima dello skinning)
    - Budget rigoroso: <= 2.200 triangoli, 2 slot materiale (mat_cat_coat, mat_cat_eyes), max 4 pesi/vertice
    - Armature completa + 11 azioni esportate via NLA tracks
"""

import math
import os
import struct
import zlib
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_MODELS_DIR = os.path.join(REPO_ROOT, "godot", "assets", "models")
TEX_CACHE_DIR = os.path.join(SCRIPT_DIR, "_tmp_textures")


# ---------------------------------------------------------------------------
# Pure-Python minimal PNG writer (zero PIL/numpy dependency issues in Blender)
# ---------------------------------------------------------------------------
def write_png_rgba(path: str, width: int, height: int, pixels: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        c = tag + data
        return struct.pack("!I", len(data)) + c + struct.pack("!I", zlib.crc32(c) & 0xFFFFFFFF)

    raw_rows = bytearray()
    stride = width * 4
    for y in range(height):
        raw_rows.append(0)
        start = y * stride
        raw_rows.extend(pixels[start : start + stride])

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw_rows), level=6)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def _clamp01(v: float) -> float:
    return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)


def _smoothstep(e0: float, e1: float, x: float) -> float:
    if e0 < e1:
        t = _clamp01((x - e0) / (e1 - e0))
        return t * t * (3.0 - 2.0 * t)
    elif e0 > e1:
        t = _clamp01((e0 - x) / (e0 - e1))
        return 1.0 - t * t * (3.0 - 2.0 * t)
    return 1.0 if x >= e0 else 0.0


def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def _lerp3(a, b, t: float):
    return (_lerp(a[0], b[0], t), _lerp(a[1], b[1], t), _lerp(a[2], b[2], t))


def _hash2(x: int, y: int) -> float:
    n = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


# ---------------------------------------------------------------------------
# Generazione texture mantello 3D-coerente direttamente sulle UV del gatto
# (campionamento proiettato in spazio modello: zero cuciture visibili!)
# ---------------------------------------------------------------------------
def _sample_coat_color(cat_id: str, p: Vector, n: Vector):
    x, y, z = p.x, p.y, p.z
    # Fine fur directional grain (strictly subtle, matte cozy-noir look)
    ix = int(x * 220.0 + y * 120.0)
    iy = int(y * 220.0 + z * 200.0)
    fine = (_hash2(ix, iy) - 0.5) * 0.032
    strand = math.sin(y * 118.0 + z * 78.0 + _hash2(ix // 2, iy // 2) * 2.5) * 0.012

    if cat_id == "sol":
        # Tono miele-zenzero caldo con tigrature cannella morbide e organiche (niente bande da zebra!)
        base = (0.68, 0.40, 0.16)       # miele-ambra caldo
        ginger = (0.52, 0.25, 0.09)     # arancio-cannella morbido
        cinnamon = (0.34, 0.14, 0.05)   # ombreggiatura tigrata scura
        cream = (0.84, 0.72, 0.54)      # petto, pancia, musetto, calzini crema caldo
        nose = (0.62, 0.30, 0.26)       # tartufo rosa-mattone caldo

        # Armoniche spezzate + lieve ondulazione laterale per tigrature pittoriche irregolari
        warp = math.sin(x * 24.0 + y * 9.0) * 0.75 + math.cos(z * 26.0 - y * 11.0) * 0.55
        s1 = math.sin(y * 36.0 + warp * 1.4 + abs(x) * 9.0)
        s2 = math.sin(y * 62.0 - warp * 1.1 + z * 10.0)
        raw_stripe = _clamp01(0.5 + 0.34 * s1 + 0.22 * s2)
        stripe = _smoothstep(0.46, 0.88, raw_stripe)
        dorsal = _smoothstep(0.14, 0.30, z) * _smoothstep(-0.30, 0.24, y)

        if y < -0.20:
            # Anelli coda sfumati
            ring = _smoothstep(0.28, 0.86, 0.5 + 0.5 * math.sin(y * 62.0 + z * 24.0 + math.sin(x * 20.0) * 0.5))
            col = _lerp3(base, cinnamon, ring * 0.56)
            tip_m = 1.0 - _smoothstep(-0.48, -0.39, y)
            col = _lerp3(col, cinnamon, tip_m * 0.55)
        else:
            # Sfuma prima verso ginger poi lievemente cinnamon solo sul dorso
            col = _lerp3(base, ginger, stripe * (0.28 + 0.44 * dorsal))
            col = _lerp3(col, cinnamon, (stripe * stripe) * 0.36 * dorsal)
            # Riga dorsale molto morbida lungo la spina
            spine_line = (1.0 - _smoothstep(0.010, 0.056, abs(x))) * _smoothstep(0.20, 0.31, z) * _smoothstep(-0.20, 0.22, y)
            col = _lerp3(col, cinnamon, spine_line * 0.32)

        # Lieve maschera fianchi caldi/morbida sfumatura inferiore
        flank_warm = (1.0 - _smoothstep(0.16, 0.27, z)) * _smoothstep(-0.18, 0.18, y)
        col = _lerp3(col, (0.74, 0.48, 0.24), flank_warm * 0.28)

        # Petto / gola crema caldo
        chest = _smoothstep(0.06, 0.21, y) * (1.0 - _smoothstep(0.14, 0.27, z)) * (1.0 - _smoothstep(0.020, 0.072, abs(x)))
        # Pancia morbida chiara
        belly = (1.0 - _smoothstep(0.12, 0.19, z)) * _smoothstep(-0.14, 0.16, y) * (1.0 - _smoothstep(0.012, 0.056, abs(x)))
        # Calzini crema corti e sfumati sulle zampine
        socks = 1.0 - _smoothstep(0.016, 0.058, z)
        # Musetto crema attorno ai baffi (guance morbide)
        muzzle_mask = _smoothstep(0.288, 0.332, y) * (1.0 - _smoothstep(0.268, 0.312, z)) * (1.0 - _smoothstep(0.016, 0.052, abs(x)))
        cream_amt = _clamp01(max(chest * 0.80, belly * 0.56, socks * 0.82, muzzle_mask * 0.82))
        col = _lerp3(col, cream, cream_amt)

        # Piccola "M" tigrata morbida sulla fronte
        if y > 0.25 and z > 0.332 and z < 0.398:
            fh = (1.0 - _smoothstep(0.010, 0.044, abs(x))) * _smoothstep(0.332, 0.362, z)
            fh_stripe = _smoothstep(0.28, 0.86, math.cos(x * 155.0))
            col = _lerp3(col, cinnamon, fh * fh_stripe * 0.42)

        # Punte orecchie leggermente piu scure + interno orecchio rosa-ocra morbido
        if z > 0.360 and y > 0.190 and y < 0.318:
            tip = _smoothstep(0.390, 0.434, z)
            col = _lerp3(col, cinnamon, tip * 0.46)
            inner_ear = _smoothstep(0.228, 0.275, y) * _smoothstep(0.022, 0.052, abs(x)) * (1.0 - _smoothstep(0.398, 0.426, z)) * max(0.0, n.y)
            col = _lerp3(col, (0.72, 0.48, 0.40), inner_ear * 0.72)

        # Nasino triangolare alla punta del muso (rosa-mattone pulito)
        if y > 0.318 and z > 0.272 and z < 0.312:
            t_tri = _clamp01((z - 0.282) / 0.022)
            half_w = 0.004 + t_tri * 0.013
            nose_m = (1.0 - _smoothstep(half_w * 0.55, half_w + 0.004, abs(x))) * _smoothstep(0.320, 0.340, y) * (1.0 - _smoothstep(0.008, 0.016, abs(z - 0.295)))
            col = _lerp3(col, nose, nose_m * 0.94)

    else:
        # Nyx (2056): velluto blu-notte/ardesia profondo senza bande nette, petto & calzini argento-perla
        deep = (0.068, 0.098, 0.186)
        mid = (0.140, 0.196, 0.330)
        silver = (0.58, 0.67, 0.80)
        dark_tip = (0.046, 0.066, 0.128)
        nose = (0.19, 0.22, 0.32)

        # Gradiente vellutato continuo (zero seno periodico netto)
        dorsal = _smoothstep(0.10, 0.31, z)
        sheen = _smoothstep(-0.26, 0.28, y) * 0.18 + dorsal * 0.62
        col = _lerp3(deep, mid, sheen)
        # Lievissima trama organica quasi impercettibile sul dorso
        soft_var = _smoothstep(0.45, 0.92, 0.5 + 0.5 * math.sin(y * 32.0 + math.cos(x * 16.0)))
        col = _lerp3(col, dark_tip, soft_var * 0.18 * dorsal)

        # Medaglione sul petto & calzini argento-perla morbidi
        chest = _smoothstep(0.08, 0.21, y) * (1.0 - _smoothstep(0.14, 0.26, z)) * (1.0 - _smoothstep(0.014, 0.056, abs(x)))
        socks = 1.0 - _smoothstep(0.015, 0.054, z)
        tail_tip = (1.0 - _smoothstep(-0.48, -0.40, y)) if y < -0.35 else 0.0
        muzzle_mask = _smoothstep(0.292, 0.332, y) * (1.0 - _smoothstep(0.270, 0.312, z)) * (1.0 - _smoothstep(0.012, 0.044, abs(x)))
        silver_amt = _clamp01(max(chest * 0.72, socks * 0.80, tail_tip * 0.58, muzzle_mask * 0.30))
        col = _lerp3(col, silver, silver_amt)

        if z > 0.360 and y > 0.190 and y < 0.318:
            inner_ear = _smoothstep(0.228, 0.275, y) * _smoothstep(0.022, 0.052, abs(x)) * (1.0 - _smoothstep(0.398, 0.426, z)) * max(0.0, n.y)
            col = _lerp3(col, (0.30, 0.36, 0.50), inner_ear * 0.68)

        if y > 0.318 and z > 0.272 and z < 0.312:
            t_tri = _clamp01((z - 0.282) / 0.022)
            half_w = 0.004 + t_tri * 0.013
            nose_m = (1.0 - _smoothstep(half_w * 0.55, half_w + 0.004, abs(x))) * _smoothstep(0.320, 0.340, y) * (1.0 - _smoothstep(0.008, 0.016, abs(z - 0.295)))
            col = _lerp3(col, nose, nose_m * 0.94)

    r = _clamp01(col[0] + fine + strand)
    g = _clamp01(col[1] + (fine + strand) * 0.90)
    b = _clamp01(col[2] + (fine + strand) * 0.85)
    # Garantisce RGB <= 0.88 (zero clipping su GLES3/WebGL2)
    return (min(r, 0.88), min(g, 0.88), min(b, 0.88))


def bake_eye_texture(cat_id: str, size: int = 256) -> str:
    """Genera texture occhi 256x256: contorno palpebra scura, iride con fibre, pupilla verticale e catchlight."""
    os.makedirs(TEX_CACHE_DIR, exist_ok=True)
    out_path = os.path.join(TEX_CACHE_DIR, f"{cat_id}_eye.png")

    if cat_id == "sol":
        iris_outer = (0.48, 0.24, 0.04)   # ambra scura calda
        iris_inner = (0.86, 0.58, 0.14)   # miele dorato profondo (no fluo!)
        eyelid = (0.14, 0.08, 0.05)       # contorno palpebrale scuro
        sclera = (0.28, 0.16, 0.06)
    else:
        iris_outer = (0.18, 0.38, 0.58)   # azzurro ardesia profondo
        iris_inner = (0.58, 0.82, 0.94)   # azzurro-ghiaccio morbido (no bianco bruciato)
        eyelid = (0.04, 0.06, 0.12)
        sclera = (0.10, 0.18, 0.30)

    pixels = bytearray(size * size * 4)
    for py in range(size):
        v = (py / (size - 1)) * 2.0 - 1.0  # -1 top, +1 bottom
        for px in range(size):
            u = (px / (size - 1)) * 2.0 - 1.0
            r = math.sqrt(u * u + v * v)
            ang = math.atan2(v, u)

            # Iris radial fibers
            fiber = 0.5 + 0.5 * math.sin(ang * 22.0 + math.sin(r * 14.0) * 1.2)
            t_iris = _clamp01((r - 0.18) / 0.62)
            col = _lerp3(iris_inner, iris_outer, t_iris)
            col = _lerp3(col, iris_outer, (1.0 - fiber) * 0.22)

            # Soft outer limbal ring & dark eyelid outline
            limbal = _smoothstep(0.68, 0.92, r)
            col = _lerp3(col, sclera, limbal * 0.65)
            lid_ring = _smoothstep(0.84, 0.98, max(r, abs(v) * 1.12))
            col = _lerp3(col, eyelid, lid_ring)

            # Crisp vertical feline slit pupil (centered, slightly narrower at poles)
            pupil_w = 0.21 * (1.0 - 0.35 * min(1.0, (v / 0.68) ** 2))
            pupil_h = 0.66
            pd = math.sqrt((u / max(0.02, pupil_w)) ** 2 + (v / pupil_h) ** 2)
            pupil_m = 1.0 - _smoothstep(0.76, 1.04, pd)
            col = _lerp3(col, (0.025, 0.020, 0.028), pupil_m)

            # Upper-left delicate specular catchlight dot
            cdx = u + 0.24
            cdy = v + 0.26
            cd = math.sqrt(cdx * cdx + cdy * cdy)
            catch = 1.0 - _smoothstep(0.055, 0.125, cd)
            col = _lerp3(col, (0.94, 0.93, 0.90), catch * 0.90)

            o = (py * size + px) * 4
            pixels[o] = int(_clamp01(col[0]) * 255.0 + 0.5)
            pixels[o + 1] = int(_clamp01(col[1]) * 255.0 + 0.5)
            pixels[o + 2] = int(_clamp01(col[2]) * 255.0 + 0.5)
            pixels[o + 3] = 255

    write_png_rgba(out_path, size, size, bytes(pixels))
    return out_path


def bake_coat_texture_from_uv(obj: bpy.types.Object, cat_id: str, size: int = 256) -> str:
    """Rasterizza la palette del mantello nello spazio UV con dilatamento bordi (zero seam bleeding)."""
    os.makedirs(TEX_CACHE_DIR, exist_ok=True)
    out_path = os.path.join(TEX_CACHE_DIR, f"{cat_id}_coat.png")

    mesh = obj.data
    uv_layer = mesh.uv_layers.active.data

    # Initialize buffers
    buf_r = [0.0] * (size * size)
    buf_g = [0.0] * (size * size)
    buf_b = [0.0] * (size * size)
    filled = [False] * (size * size)

    # Base fallback color so empty texels match dominant fur
    base_fill = (0.64, 0.36, 0.15) if cat_id == "sol" else (0.09, 0.13, 0.23)

    def raster_tri(u0, v0, p0, n0, u1, v1, p1, n1, u2, v2, p2, n2):
        # Convert UV (v=0 bottom in Blender -> y=height-1 in PNG)
        x0, y0 = u0 * (size - 1), (1.0 - v0) * (size - 1)
        x1, y1 = u1 * (size - 1), (1.0 - v1) * (size - 1)
        x2, y2 = u2 * (size - 1), (1.0 - v2) * (size - 1)
        min_x = max(0, int(math.floor(min(x0, x1, x2))) - 1)
        max_x = min(size - 1, int(math.ceil(max(x0, x1, x2))) + 1)
        min_y = max(0, int(math.floor(min(y0, y1, y2))) - 1)
        max_y = min(size - 1, int(math.ceil(max(y0, y1, y2))) + 1)

        denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(denom) < 1e-8:
            return
        inv_d = 1.0 / denom

        for py in range(min_y, max_y + 1):
            for px in range(min_x, max_x + 1):
                w0 = ((y1 - y2) * (px - x2) + (x2 - x1) * (py - y2)) * inv_d
                w1 = ((y2 - y0) * (px - x2) + (x0 - x2) * (py - y2)) * inv_d
                w2 = 1.0 - w0 - w1
                if w0 >= -0.05 and w1 >= -0.05 and w2 >= -0.05:
                    # Clamp barycentrics softly for slightly dilated coverage
                    cw0 = max(0.0, w0)
                    cw1 = max(0.0, w1)
                    cw2 = max(0.0, w2)
                    s = cw0 + cw1 + cw2
                    if s > 1e-6:
                        cw0 /= s
                        cw1 /= s
                        cw2 /= s
                    pos = p0 * cw0 + p1 * cw1 + p2 * cw2
                    nrm = (n0 * cw0 + n1 * cw1 + n2 * cw2)
                    if nrm.length > 1e-6:
                        nrm.normalize()
                    r, g, b = _sample_coat_color(cat_id, pos, nrm)
                    idx = py * size + px
                    if (w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0) or not filled[idx]:
                        buf_r[idx] = r
                        buf_g[idx] = g
                        buf_b[idx] = b
                        filled[idx] = True

    verts = mesh.vertices
    for poly in mesh.polygons:
        if poly.material_index != 0:
            # Eye slot stays in its own material, still fill with base tone if ever sampled
            continue
        li = poly.loop_indices
        if len(li) < 3:
            continue
        v_ids = poly.vertices
        u_coords = [uv_layer[i].uv for i in li]
        p_coords = [verts[vi].co for vi in v_ids]
        n_coords = [verts[vi].normal for vi in v_ids]
        # Fan triangulate polygon
        for k in range(1, len(li) - 1):
            raster_tri(
                u_coords[0].x, u_coords[0].y, p_coords[0], n_coords[0],
                u_coords[k].x, u_coords[k].y, p_coords[k], n_coords[k],
                u_coords[k + 1].x, u_coords[k + 1].y, p_coords[k + 1], n_coords[k + 1],
            )

    # 6-pass dilation to eliminate any dark/pale seam borders under mipmaps
    for _ in range(6):
        new_filled = filled[:]
        nr, ng, nb = buf_r[:], buf_g[:], buf_b[:]
        for y in range(size):
            for x in range(size):
                idx = y * size + x
                if filled[idx]:
                    continue
                sr = sg = sb = 0.0
                cnt = 0
                for dy in (-1, 0, 1):
                    ny = y + dy
                    if ny < 0 or ny >= size:
                        continue
                    for dx in (-1, 0, 1):
                        nx = x + dx
                        if nx < 0 or nx >= size:
                            continue
                        nidx = ny * size + nx
                        if filled[nidx]:
                            sr += buf_r[nidx]
                            sg += buf_g[nidx]
                            sb += buf_b[nidx]
                            cnt += 1
                if cnt > 0:
                    inv_c = 1.0 / cnt
                    nr[idx] = sr * inv_c
                    ng[idx] = sg * inv_c
                    nb[idx] = sb * inv_c
                    new_filled[idx] = True
        buf_r, buf_g, buf_b, filled = nr, ng, nb, new_filled

    pixels = bytearray(size * size * 4)
    for idx in range(size * size):
        if filled[idx]:
            r, g, b = buf_r[idx], buf_g[idx], buf_b[idx]
        else:
            r, g, b = base_fill
        o = idx * 4
        pixels[o] = int(_clamp01(r) * 255.0 + 0.5)
        pixels[o + 1] = int(_clamp01(g) * 255.0 + 0.5)
        pixels[o + 2] = int(_clamp01(b) * 255.0 + 0.5)
        pixels[o + 3] = 255

    write_png_rgba(out_path, size, size, bytes(pixels))
    return out_path


# ---------------------------------------------------------------------------
# Costruzione mesh organica continua in bmesh (zero sfere/cilindri scollegati)
# ---------------------------------------------------------------------------
def _clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _extrude_chain(bm: bmesh.types.BMesh, face, steps):
    """Estrude una faccia quad lungo una lista di (center_offset_world_pos, rx, ry_or_rz, roll_vec) restando 100% connessa."""
    cur_face = face
    rings_verts = []
    for target_pos, scale_x, scale_y, tilt_x in steps:
        res = bmesh.ops.extrude_face_region(bm, geom=[cur_face])
        ext_geom = res["geom"]
        new_verts = [g for g in ext_geom if isinstance(g, bmesh.types.BMVert)]
        new_faces = [g for g in ext_geom if isinstance(g, bmesh.types.BMFace)]
        # Compute centroid of new ring
        old_c = sum((v.co for v in new_verts), Vector()) / max(1, len(new_verts))
        # Reshape verts symmetrically around target_pos keeping their relative quadrant
        for v in new_verts:
            d = v.co - old_c
            # Normalize direction in the local ring plane robustly
            dx = 1.0 if d.x >= 0.0 else -1.0
            dy_or_z = d.y if abs(d.y) >= abs(d.z) else d.z
            # Preserve exact ordering while applying sleek taper
            v.co = Vector((
                target_pos.x + (d.x / max(1e-4, abs(d.x)) if abs(d.x) > 1e-4 else 0.0) * scale_x,
                target_pos.y + (d.y / max(1e-4, abs(d.y)) if abs(d.y) > 1e-4 else 0.0) * scale_y,
                target_pos.z + (d.z / max(1e-4, abs(d.z)) if abs(d.z) > 1e-4 else 0.0) * scale_y,
            ))
            if tilt_x != 0.0:
                v.co.y += tilt_x * (1.0 if d.z >= 0 else -1.0)
        cur_face = new_faces[0]
        rings_verts.append(new_verts)
    return cur_face, rings_verts


def _extrude_leg(bm: bmesh.types.BMesh, face, waypoints):
    """Estrude una zampa continua verso il basso lungo waypoints [(center, rx, ry)] con base piatta e ZERO facce interne."""
    cur_face = face
    for idx, (pos, rx, ry) in enumerate(waypoints):
        res = bmesh.ops.extrude_face_region(bm, geom=[cur_face])
        ext_geom = res["geom"]
        new_verts = [g for g in ext_geom if isinstance(g, bmesh.types.BMVert)]
        new_faces = [g for g in ext_geom if isinstance(g, bmesh.types.BMFace)]
        # Elimina la faccia interna precedente (risolve 100% gli edge non-manifold e le cuciture Fresnel!)
        bmesh.ops.delete(bm, geom=[cur_face], context="FACES_ONLY")
        c = sum((v.co for v in new_verts), Vector()) / len(new_verts)
        for v in new_verts:
            d = v.co - c
            sx = 1.0 if d.x >= 0.0 else -1.0
            sy = 1.0 if d.y >= 0.0 else -1.0
            v.co = Vector((pos.x + sx * rx, pos.y + sy * ry, pos.z))
        cur_face = new_faces[0]
    return cur_face


def _extrude_tail(bm: bmesh.types.BMesh, face, waypoints):
    """Estrude la coda continua lungo una curva a S morbida in vista laterale con ZERO facce interne."""
    cur_face = face
    for i, (pos, r_x, r_z) in enumerate(waypoints):
        res = bmesh.ops.extrude_face_region(bm, geom=[cur_face])
        ext_geom = res["geom"]
        new_verts = [g for g in ext_geom if isinstance(g, bmesh.types.BMVert)]
        new_faces = [g for g in ext_geom if isinstance(g, bmesh.types.BMFace)]
        bmesh.ops.delete(bm, geom=[cur_face], context="FACES_ONLY")
        c = sum((v.co for v in new_verts), Vector()) / len(new_verts)
        if i + 1 < len(waypoints):
            tan = (waypoints[i + 1][0] - pos).normalized()
        else:
            tan = (pos - waypoints[i - 1][0]).normalized()
        up = tan.cross(Vector((1.0, 0.0, 0.0)))
        if up.length < 1e-4:
            up = Vector((0.0, 0.0, 1.0))
        else:
            up.normalize()
        for v in new_verts:
            d = v.co - c
            sx = 1.0 if d.x >= 0.0 else -1.0
            prev_up = d.dot(up)
            su = 1.0 if prev_up >= 0.0 else -1.0
            if abs(prev_up) < 1e-4:
                su = 1.0 if d.z >= 0.0 else -1.0
            v.co = pos + Vector((sx * r_x, 0.0, 0.0)) + up * (su * r_z)
        cur_face = new_faces[0]
    return cur_face


def _extrude_ear(bm: bmesh.types.BMesh, face, side: float):
    """Estrude un orecchio felino piu largo alla base, con lieve incavo frontale e ZERO facce interne."""
    steps = [
        (Vector((side * 0.056, 0.258, 0.398)), 0.023, 0.015, 0.012),
        (Vector((side * 0.062, 0.264, 0.432)), 0.008, 0.006, 0.004),
    ]
    cur_face = face
    for idx, (pos, rx, ry, lean_fwd) in enumerate(steps):
        res = bmesh.ops.extrude_face_region(bm, geom=[cur_face])
        ext_geom = res["geom"]
        new_verts = [g for g in ext_geom if isinstance(g, bmesh.types.BMVert)]
        new_faces = [g for g in ext_geom if isinstance(g, bmesh.types.BMFace)]
        bmesh.ops.delete(bm, geom=[cur_face], context="FACES_ONLY")
        c = sum((v.co for v in new_verts), Vector()) / len(new_verts)
        for v in new_verts:
            d = v.co - c
            sx = 1.0 if d.x >= 0.0 else -1.0
            sy = 1.0 if d.y >= 0.0 else -1.0
            # Slight concave front cup at ear base/mid for authentic cat silhouette
            cup = -0.004 if (idx == 0 and sy > 0) else 0.0
            y_off = sy * ry + (lean_fwd if sy < 0 else 0.0) + cup
            v.co = Vector((pos.x + sx * rx, pos.y + y_off, pos.z))
        cur_face = new_faces[0]
    return cur_face


def build_cat_mesh(cat_id: str) -> bpy.types.Object:
    """
    Costruisce una singola mesh quad continua (torso + collo + testa + musetto + 2 orecchie + 4 zampe + coda),
    applica Subdivision Surface level 1 (risultato ~1.950-2.050 triangoli), modella occhi integrati
    ed esegue unwrap UV pulito con texture procedurale del mantello.
    """
    bm = bmesh.new()

    # Profilo sezione 8-goni (0=top, 1=top-L, 2=side-L, 3=bot-L, 4=bot, 5=bot-R, 6=side-R, 7=top-R)
    # Angoli studiati per avere esattamente 1 quad piatta sotto-sinistra/destra per le 4 zampe
    # e 1 quad piatta sopra-sinistra/destra per le orecchie!
    ring_angles = [
        math.radians(90.0),   # 0 top
        math.radians(45.0),   # 1 top-L (+X,+Z)
        math.radians(0.0),    # 2 side-L (+X)
        math.radians(-45.0),  # 3 bot-L (+X,-Z)
        math.radians(-90.0),  # 4 bot (-Z)
        math.radians(-135.0), # 5 bot-R (-X,-Z)
        math.radians(180.0),  # 6 side-R (-X)
        math.radians(135.0),  # 7 top-R (-X,+Z)
    ]

    # (y, center_z, half_width_x, half_height_z, dorsal_boost, belly_flat)
    # Silhouette felina morbida e proporzionata (testa tonda espressiva, musetto corto da gatto!)
    spine_profile = [
        (-0.225, 0.236, 0.038, 0.035, 0.000, 0.000),  # 0 rump tip
        (-0.194, 0.236, 0.070, 0.062, 0.005, 0.000),  # 1 rear rump
        (-0.145, 0.232, 0.086, 0.079, 0.008, 0.004),  # 2 hips (rear leg socket!)
        (-0.085, 0.224, 0.081, 0.076, 0.004, 0.005),  # 3 loin / rear flank
        (-0.015, 0.218, 0.075, 0.073, 0.000, 0.006),  # 4 sleek waist
        ( 0.060, 0.220, 0.083, 0.079, 0.004, 0.005),  # 5 ribcage
        ( 0.130, 0.228, 0.088, 0.083, 0.010, 0.004),  # 6 chest/shoulders (front leg socket!)
        ( 0.184, 0.246, 0.074, 0.070, 0.006, 0.000),  # 7 chest front taper
        ( 0.212, 0.282, 0.058, 0.056, 0.000, 0.000),  # 8 neck
        ( 0.236, 0.314, 0.082, 0.076, 0.006, 0.000),  # 9 cranium back (ear base rear)
        ( 0.270, 0.322, 0.096, 0.082, 0.005, 0.002),  # 10 head widest / cute plump cheeks!
        ( 0.304, 0.310, 0.076, 0.064, 0.002, 0.004),  # 11 brow / eye zone
        ( 0.328, 0.296, 0.045, 0.036, 0.000, 0.004),  # 12 short cute feline muzzle
        ( 0.344, 0.294, 0.022, 0.018, 0.000, 0.002),  # 13 nose tip
    ]

    # Slightly slimmer, sleeker silhouette for Nyx
    if cat_id == "nyx":
        adjusted = []
        for y, cz, wx, hz, db, bf in spine_profile:
            adjusted.append((y, cz + 0.002, wx * 0.94, hz * 0.96, db, bf))
        spine_profile = adjusted

    rings = []
    for y, cz, wx, hz, db, bf in spine_profile:
        ring = []
        for ai, ang in enumerate(ring_angles):
            cx = math.cos(ang)
            sz = math.sin(ang)
            px = cx * wx
            pz = cz + sz * hz
            if sz > 0.5:
                pz += db * sz
            elif sz < -0.5:
                pz += bf * abs(sz)
            ring.append(bm.verts.new(Vector((px, y, pz))))
        rings.append(ring)

    # Connect longitudinal quad strips
    for ri in range(len(rings) - 1):
        r0 = rings[ri]
        r1 = rings[ri + 1]
        for ai in range(8):
            an = (ai + 1) % 8
            # Outward-facing winding
            bm.faces.new((r0[ai], r0[an], r1[an], r1[ai]))

    # Cap rump (with small center hub) & nose tip
    rump_c = bm.verts.new(Vector((0.0, spine_profile[0][0] - 0.008, spine_profile[0][1])))
    for ai in range(8):
        an = (ai + 1) % 8
        bm.faces.new((rings[0][an], rings[0][ai], rump_c))

    nose_c = bm.verts.new(Vector((0.0, spine_profile[-1][0] + 0.009, spine_profile[-1][1] - 0.001)))
    for ai in range(8):
        an = (ai + 1) % 8
        bm.faces.new((rings[-1][ai], rings[-1][an], nose_c))

    bm.faces.ensure_lookup_table()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def find_face_by_center(target: Vector):
        best_f = None
        best_d = 1e9
        for f in bm.faces:
            c = f.calc_center_median()
            d = (c - target).length_squared
            if d < best_d:
                best_d = d
                best_f = f
        return best_f

    # --- 1) Estrusione coda continua morbida a S dal dorso posteriore ---
    tail_face = find_face_by_center(Vector((0.0, -0.212, 0.278)))
    if tail_face is not None:
        tail_pts = [
            (Vector((0.0, -0.256, 0.296)), 0.028, 0.026),
            (Vector((0.0, -0.312, 0.324)), 0.025, 0.024),
            (Vector((0.0, -0.366, 0.366)), 0.023, 0.022),
            (Vector((0.0, -0.408, 0.412)), 0.021, 0.020),
            (Vector((0.0, -0.436, 0.448)), 0.017, 0.017),
            (Vector((0.0, -0.460, 0.462)), 0.012, 0.012),
        ]
        _extrude_tail(bm, tail_face, tail_pts)

    # --- 2) Estrusione orecchie simmetriche (quad top-L & top-R tra ring 9 e 10) ---
    for side in (1.0, -1.0):
        ear_target = Vector((side * 0.036, 0.254, 0.386))
        ef = find_face_by_center(ear_target)
        if ef is not None:
            _extrude_ear(bm, ef, side)

    # --- 3) Estrusione 4 zampe continue (anteriori da chest ring 5..6, posteriori da hips ring 1..2) ---
    hip_x = 0.056 if cat_id == "sol" else 0.053
    sh_x = 0.054 if cat_id == "sol" else 0.051
    for side in (1.0, -1.0):
        ff = find_face_by_center(Vector((side * 0.044, 0.098, 0.165)))
        if ff is not None:
            fl_pts = [
                (Vector((side * sh_x, 0.106, 0.132)), 0.027, 0.032),
                (Vector((side * (sh_x * 0.96), 0.112, 0.082)), 0.022, 0.023),
                (Vector((side * (sh_x * 0.95), 0.120, 0.032)), 0.020, 0.022),
                (Vector((side * (sh_x * 0.96), 0.140, 0.002)), 0.024, 0.032),
            ]
            _extrude_leg(bm, ff, fl_pts)

        rf = find_face_by_center(Vector((side * 0.044, -0.166, 0.172)))
        if rf is not None:
            rl_pts = [
                (Vector((side * hip_x, -0.156, 0.134)), 0.029, 0.036),
                (Vector((side * (hip_x * 0.96), -0.188, 0.080)), 0.022, 0.024),
                (Vector((side * (hip_x * 0.95), -0.166, 0.032)), 0.020, 0.022),
                (Vector((side * (hip_x * 0.96), -0.144, 0.002)), 0.024, 0.032),
            ]
            _extrude_leg(bm, rf, rl_pts)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Convert to Blender Mesh & apply Subdivision Surface level 1 for organic stop-motion smoothness
    mesh = bpy.data.meshes.new(f"CatMesh_{cat_id}")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(f"Cat_{cat_id}", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    sub = obj.modifiers.new(name="Subsurf", type="SUBSURF")
    sub.levels = 1
    sub.render_levels = 1
    sub.quality = 3
    bpy.ops.object.modifier_apply(modifier=sub.name)

    # Post-subsurf sculpting touches: flatten paw bottoms flush to Z=0.0, pinch ear tips slightly
    bm2 = bmesh.new()
    bm2.from_mesh(obj.data)
    bm2.verts.ensure_lookup_table()
    bm2.faces.ensure_lookup_table()

    min_z = min(v.co.z for v in bm2.verts)
    for v in bm2.verts:
        v.co.z -= min_z
        if v.co.z < 0.007:
            v.co.z *= 0.25
        if v.co.z > 0.375 and v.co.y > 0.230 and v.co.y < 0.305:
            v.co.z += 0.009 * _smoothstep(0.375, 0.425, v.co.z)
            t_ear = _smoothstep(0.382, 0.432, v.co.z)
            ear_cx = 0.056 if v.co.x > 0 else -0.056
            v.co.x = _lerp(v.co.x, ear_cx, t_ear * 0.28)
        if v.co.y > 0.320 and v.co.z > 0.270 and v.co.z < 0.316:
            v.co.y += 0.004 * _smoothstep(0.320, 0.348, v.co.y)

    min_z2 = min(v.co.z for v in bm2.verts)
    for v in bm2.verts:
        v.co.z -= min_z2

    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    bm2.to_mesh(obj.data)
    bm2.free()

    # Verifica topologia 100% manifold (zero cuciture/creste Fresnel su Nyx e Nyx-eco!)
    bm_chk = bmesh.new()
    bm_chk.from_mesh(obj.data)
    nm_cnt = sum(1 for e in bm_chk.edges if len(e.link_faces) > 2)
    bd_cnt = sum(1 for e in bm_chk.edges if len(e.link_faces) == 1)
    bm_chk.free()
    print(f"[gen_cats] {cat_id} manifold check: nonmanifold={nm_cnt} boundary={bd_cnt}")

    # Smooth shading (Blender 4.0+ compliant, zero use_auto_smooth)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.data.update()

    # Clean minimal UV unwrap ONLY for body coat (slot 0) — minimal seams along belly & under-tail
    bm_uv = bmesh.new()
    bm_uv.from_mesh(obj.data)
    bm_uv.edges.ensure_lookup_table()
    for e in bm_uv.edges:
        v0, v1 = e.verts[0].co, e.verts[1].co
        mid = (v0 + v1) * 0.5
        if abs(mid.x) < 0.008 and mid.z < 0.19 and mid.y > -0.22 and mid.y < 0.25:
            e.seam = True
        elif mid.y < -0.22 and abs(mid.x) < 0.008 and mid.z < (0.28 + (-0.22 - mid.y) * 0.45):
            e.seam = True
    bm_uv.to_mesh(obj.data)
    bm_uv.free()

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.024)
    bpy.ops.uv.pack_islands(margin=0.028)
    bpy.ops.object.mode_set(mode="OBJECT")

    # Bake clean 512px UV coat texture (zero seam bleeding, 8-pass dilation)
    coat_png = bake_coat_texture_from_uv(obj, cat_id, size=512)
    eye_png = bake_eye_texture(cat_id, size=256)

    # --- Aggiunge 2 piccoli emisferi/mandorle oculari ancorati esattamente sulla superficie del muso (ray_cast) ---
    # Costruiti nello stesso bmesh con UV planare frontale dedicata [0, 1] x [0, 1].
    obj.data.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    bm_eyes = bmesh.new()
    bm_eyes.from_mesh(obj.data)
    uv_lay = bm_eyes.loops.layers.uv.verify()

    for side in (1.0, -1.0):
        # Lancia un raggio dall'esterno frontale-laterale verso il centro della zona orbita
        ray_target = Vector((side * 0.022, 0.278, 0.312))
        ray_origin = Vector((side * 0.115, 0.440, 0.362))
        ray_dir = (ray_target - ray_origin).normalized()
        hit, hit_loc, hit_nrm, _ = obj.ray_cast(ray_origin, ray_dir, depsgraph=depsgraph)
        if hit:
            fwd = hit_nrm.normalized()
            center = hit_loc - fwd * 0.0025
        else:
            fwd = Vector((side * 0.46, 0.86, 0.20)).normalized()
            center = Vector((side * 0.048, 0.318, 0.324))
        print(f"[gen_cats] {cat_id} eye side={side:+.0f} hit={hit} pos=({center.x:+.3f},{center.y:+.3f},{center.z:+.3f})")

        # Base destrorsa: right x up = +fwd -> normali esterne (zero backface culling in Godot!)
        right = Vector((0.0, 0.0, 1.0)).cross(fwd).normalized()
        up = fwd.cross(right).normalized()

        rx = 0.0205   # semiasse orizzontale (occhio felino espressivo)
        rz = 0.0200   # semiasse verticale
        ry = 0.0145   # bombatura morbida ben visibile fuori dalla guancia

        n_seg = 12
        apex = bm_eyes.verts.new(center + fwd * ry)
        ring1 = []
        ring2 = []
        for i in range(n_seg):
            ang = (i / n_seg) * math.tau
            ca = math.cos(ang)
            sa = math.sin(ang)
            p1 = center + right * (ca * rx * 0.64) + up * (sa * rz * 0.64) + fwd * (ry * 0.72)
            p2 = center + right * (ca * rx) + up * (sa * rz) - fwd * (ry * 0.26)
            ring1.append(bm_eyes.verts.new(p1))
            ring2.append(bm_eyes.verts.new(p2))

        def assign_eye_uv(face):
            face.material_index = 1
            face.smooth = True
            for loop in face.loops:
                d = loop.vert.co - center
                lu = 0.5 + (d.dot(right) / (rx * 2.0))
                lv = 0.5 + (d.dot(up) / (rz * 2.0))
                loop[uv_lay].uv = Vector((_clamp01(lu), _clamp01(lv)))

        for i in range(n_seg):
            ni = (i + 1) % n_seg
            f_cap = bm_eyes.faces.new((apex, ring1[i], ring1[ni]))
            assign_eye_uv(f_cap)
            f_mid = bm_eyes.faces.new((ring1[i], ring2[i], ring2[ni], ring1[ni]))
            assign_eye_uv(f_mid)

    bm_eyes.normal_update()
    bm_eyes.to_mesh(obj.data)
    bm_eyes.free()

    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.data.update()

    # Materials: slot 0 = mat_cat_coat, slot 1 = mat_cat_eyes (con texture iride/pupilla/catchlight!)
    mat_coat = bpy.data.materials.new(name="mat_cat_coat")
    mat_coat.use_nodes = True
    nt = mat_coat.node_tree
    nt.nodes.clear()
    out_n = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.80
    bsdf.inputs["Metallic"].default_value = 0.0
    tex_node = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(coat_png, check_existing=False)
    img.pack()
    tex_node.image = img
    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])

    mat_eyes = bpy.data.materials.new(name="mat_cat_eyes")
    mat_eyes.use_nodes = True
    ent = mat_eyes.node_tree
    ent.nodes.clear()
    eout = ent.nodes.new("ShaderNodeOutputMaterial")
    ebsdf = ent.nodes.new("ShaderNodeBsdfPrincipled")
    etex = ent.nodes.new("ShaderNodeTexImage")
    eimg = bpy.data.images.load(eye_png, check_existing=False)
    eimg.pack()
    etex.image = eimg
    ent.links.new(etex.outputs["Color"], ebsdf.inputs["Base Color"])
    if "Emission Color" in ebsdf.inputs:
        ent.links.new(etex.outputs["Color"], ebsdf.inputs["Emission Color"])
        ebsdf.inputs["Emission Strength"].default_value = 0.16 if cat_id == "sol" else 0.24
    ebsdf.inputs["Roughness"].default_value = 0.14
    ebsdf.inputs["Metallic"].default_value = 0.04
    ent.links.new(ebsdf.outputs["BSDF"], eout.inputs["Surface"])

    # Preserve material indices before clearing/appending slots
    saved_mat_indices = [p.material_index for p in obj.data.polygons]
    obj.data.materials.clear()
    obj.data.materials.append(mat_coat)
    obj.data.materials.append(mat_eyes)
    for p, mi in zip(obj.data.polygons, saved_mat_indices):
        p.material_index = mi
    print(f"[gen_cats] {cat_id} eye_polys_slot1: {sum(1 for mi in saved_mat_indices if mi == 1)}")

    # Check triangle budget
    tri_count = sum(max(1, len(p.vertices) - 2) for p in obj.data.polygons)
    print(f"[gen_cats] {cat_id}: verts={len(obj.data.vertices)} polys={len(obj.data.polygons)} tris={tri_count}")
    if tri_count > 2200:
        raise RuntimeError(f"Budget triangoli superato per {cat_id}: {tri_count} > 2200!")

    return obj


# ---------------------------------------------------------------------------
# Costruzione Armature completa & skinning pulito (max 4 influenze/vertice)
# ---------------------------------------------------------------------------
def build_cat_armature(cat_id: str) -> bpy.types.Object:
    arm_data = bpy.data.armatures.new(f"CatArmature_{cat_id}")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)

    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    hip_x = 0.056 if cat_id == "sol" else 0.053
    sh_x = 0.054 if cat_id == "sol" else 0.051

    def add_bone(name, head, tail, parent=None, connect=False):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.use_connect = connect
        if parent is not None:
            b.parent = eb[parent]
        return b

    # Core spine & head
    add_bone("Root", (0.0, 0.0, 0.0), (0.0, 0.10, 0.0))
    add_bone("Pelvis", (0.0, -0.145, 0.228), (0.0, -0.045, 0.222), "Root", False)
    add_bone("Spine1", (0.0, -0.045, 0.222), (0.0, 0.068, 0.224), "Pelvis", True)
    add_bone("Spine2", (0.0, 0.068, 0.224), (0.0, 0.172, 0.244), "Spine1", True)
    add_bone("Neck", (0.0, 0.172, 0.244), (0.0, 0.228, 0.296), "Spine2", True)
    add_bone("Head", (0.0, 0.228, 0.296), (0.0, 0.340, 0.312), "Neck", True)

    # Ears
    add_bone("Ear_L", (0.044, 0.256, 0.374), (0.062, 0.264, 0.432), "Head", False)
    add_bone("Ear_R", (-0.044, 0.256, 0.374), (-0.062, 0.264, 0.432), "Head", False)

    # Front legs (parented to Spine2)
    for label, s in (("L", 1.0), ("R", -1.0)):
        add_bone(f"Shoulder_{label}", (s * sh_x, 0.108, 0.195), (s * sh_x, 0.110, 0.095), "Spine2", False)
        add_bone(f"Forearm_{label}", (s * sh_x, 0.110, 0.095), (s * (sh_x * 0.95), 0.118, 0.022), f"Shoulder_{label}", True)
        add_bone(f"Paw_F{label}", (s * (sh_x * 0.95), 0.118, 0.022), (s * (sh_x * 0.95), 0.156, 0.008), f"Forearm_{label}", True)

    # Rear legs (parented to Pelvis)
    for label, s in (("L", 1.0), ("R", -1.0)):
        add_bone(f"Thigh_{label}", (s * hip_x, -0.148, 0.205), (s * hip_x, -0.184, 0.092), "Pelvis", False)
        add_bone(f"Shin_{label}", (s * hip_x, -0.184, 0.092), (s * (hip_x * 0.95), -0.165, 0.022), f"Thigh_{label}", True)
        add_bone(f"Paw_B{label}", (s * (hip_x * 0.95), -0.165, 0.022), (s * (hip_x * 0.95), -0.128, 0.008), f"Shin_{label}", True)

    # 5-bone tail (parented to Pelvis)
    tail_nodes = [
        (0.0, -0.205, 0.270),
        (0.0, -0.262, 0.298),
        (0.0, -0.322, 0.322),
        (0.0, -0.382, 0.354),
        (0.0, -0.440, 0.392),
        (0.0, -0.506, 0.440),
    ]
    for i in range(5):
        parent = "Pelvis" if i == 0 else f"Tail{i}"
        add_bone(f"Tail{i+1}", tail_nodes[i], tail_nodes[i+1], parent, i > 0)

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def _point_to_seg_dist(p: Vector, a: Vector, b: Vector) -> float:
    ab = b - a
    denom = ab.length_squared
    if denom < 1e-8:
        return (p - a).length
    t = _clamp01((p - a).dot(ab) / denom)
    return (p - (a + ab * t)).length


def skin_and_clean_weights(mesh_obj: bpy.types.Object, arm_obj: bpy.types.Object) -> None:
    """Automatic Weights + pulizia programmatica (zero bleed L/R, testa rigida, max 4 influenze)."""
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")

    # Gather bone segments in object space
    bone_segs = {}
    for b in arm_obj.data.bones:
        if b.name == "Root":
            continue
        bone_segs[b.name] = (b.head_local.copy(), b.tail_local.copy())

    vg_map = {vg.name: vg.index for vg in mesh_obj.vertex_groups}
    for bname in bone_segs:
        if bname not in vg_map:
            vg_map[bname] = mesh_obj.vertex_groups.new(name=bname).index

    left_bones = {"Ear_L", "Shoulder_L", "Forearm_L", "Paw_FL", "Thigh_L", "Shin_L", "Paw_BL"}
    right_bones = {"Ear_R", "Shoulder_R", "Forearm_R", "Paw_FR", "Thigh_R", "Shin_R", "Paw_BR"}
    limb_bones = left_bones | right_bones

    for v in mesh_obj.data.vertices:
        p = v.co
        # Extract current automatic weights
        w_dict = {}
        for g in v.groups:
            bname = mesh_obj.vertex_groups[g.group].name
            if bname == "Root":
                continue
            if g.weight > 1e-4:
                w_dict[bname] = g.weight

        # Fallback if Automatic Weights missed a vertex
        if not w_dict:
            dists = sorted(
                ((_point_to_seg_dist(p, s[0], s[1]), bn) for bn, s in bone_segs.items()),
                key=lambda x: x[0],
            )[:3]
            for d, bn in dists:
                w_dict[bn] = 1.0 / max(1e-4, d * d + 0.0005)

        # Remove L/R cross-bleed cleanly
        if p.x > 0.008:
            for rb in right_bones:
                w_dict.pop(rb, None)
        elif p.x < -0.008:
            for lb in left_bones:
                w_dict.pop(lb, None)

        # Keep head/muzzle firmly driven by Head so cheeks & eyes never rubber-stretch
        if p.y > 0.258 and p.z > 0.255 and p.z < 0.376:
            # Blend near base of ears slightly
            w_dict = {"Head": 1.0}
        # Ears solidly follow Ear_L / Ear_R
        elif p.y > 0.235 and p.z >= 0.382:
            ear_b = "Ear_L" if p.x >= 0 else "Ear_R"
            t_e = _smoothstep(0.376, 0.402, p.z)
            w_dict = {ear_b: t_e, "Head": 1.0 - t_e}
        # Lower paws solidly anchored to Paw_* so pads keep clean contact
        elif p.z < 0.024:
            if p.y > 0.0:
                pb = "Paw_FL" if p.x >= 0 else "Paw_FR"
            else:
                pb = "Paw_BL" if p.x >= 0 else "Paw_BR"
            w_dict = {pb: 1.0}
        # Tail verts cleanly ignore legs/spine beyond Tail1
        elif p.y < -0.228 and p.z > 0.245:
            tail_d = sorted(
                ((_point_to_seg_dist(p, bone_segs[f"Tail{k}"][0], bone_segs[f"Tail{k}"][1]), f"Tail{k}") for k in range(1, 6)),
                key=lambda x: x[0],
            )[:2]
            w_dict = {bn: 1.0 / max(1e-4, d * d + 0.0002) for d, bn in tail_d}

        # Re-check fallback
        if not w_dict:
            w_dict = {"Spine1": 1.0}

        # Clamp strictly to max 4 bone influences per vertex (WebGL2/GLES3 safe) & normalize
        top4 = sorted(w_dict.items(), key=lambda x: x[1], reverse=True)[:4]
        total = sum(val for _, val in top4)
        inv = 1.0 / max(1e-6, total)

        # Clear vertex groups for this vertex, then assign normalized top4
        for g in list(v.groups):
            mesh_obj.vertex_groups[g.group].remove([v.index])
        for bn, val in top4:
            nw = val * inv
            if nw > 0.001:
                mesh_obj.vertex_groups[bn].add([v.index], nw, "REPLACE")


# ---------------------------------------------------------------------------
# Animazioni keyframate (esportate come tracce NLA in glTF 2.0)
# ---------------------------------------------------------------------------
def _reset_pose(arm_obj: bpy.types.Object):
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.scale = Vector((1.0, 1.0, 1.0))


def _kf_rot(pb, frame: int, rx: float = 0.0, ry: float = 0.0, rz: float = 0.0):
    pb.rotation_euler = Euler((rx, ry, rz), "XYZ")
    pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def _kf_loc(pb, frame: int, lx: float = 0.0, ly: float = 0.0, lz: float = 0.0):
    pb.location = Vector((lx, ly, lz))
    pb.keyframe_insert(data_path="location", frame=frame)


def _bone_local_rot(pb, wx: float, wy: float, wz: float):
    """
    Converte una rotazione desiderata in spazio armatura (X=pitch, Y=roll, Z=yaw)
    nello spazio locale dell'osso, cosi le pose (specie curl_rest!) sono 100% prevedibili.
    """
    rest_mat = pb.bone.matrix_local.to_3x3()
    world_rot = Euler((wx, wy, wz), "XYZ").to_matrix()
    local_rot = rest_mat.inverted() @ world_rot @ rest_mat
    return local_rot.to_euler("XYZ")


def _kf_wrot(pb, frame: int, wx: float = 0.0, wy: float = 0.0, wz: float = 0.0):
    e = _bone_local_rot(pb, wx, wy, wz)
    pb.rotation_euler = e
    pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def _kf_wloc(pb, frame: int, wx: float = 0.0, wy: float = 0.0, wz: float = 0.0):
    rest_mat = pb.bone.matrix_local.to_3x3()
    pb.location = rest_mat.inverted() @ Vector((wx, wy, wz))
    pb.keyframe_insert(data_path="location", frame=frame)


def _finalize_action_to_nla(arm_obj: bpy.types.Object, action: bpy.types.Action):
    """Spinge ogni Action su una traccia NLA dedicata con nome esatto per l'exporter glTF."""
    action.use_fake_user = True
    # Smooth bezier interpolation everywhere
    for fc in action.fcurves:
        for kp in fc.keyframe_points:
            kp.interpolation = "BEZIER"
            kp.handle_left_type = "AUTO_CLAMPED"
            kp.handle_right_type = "AUTO_CLAMPED"
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = action.name
    strip = track.strips.new(action.name, int(action.frame_range[0]), action)
    strip.name = action.name
    arm_obj.animation_data.action = None


def _start_action(arm_obj: bpy.types.Object, name: str) -> bpy.types.Action:
    act = bpy.data.actions.new(name=name)
    arm_obj.animation_data.action = act
    _reset_pose(arm_obj)
    return act


def build_cat_actions(arm_obj: bpy.types.Object, fps: int = 24):
    """Genera le 11 azioni canoniche e le inserisce nelle tracce NLA per l'export glTF."""
    bpy.context.scene.render.fps = fps
    arm_obj.animation_data_create()
    pbs = arm_obj.pose.bones

    # 1. idle (cyclic, 2.4s = 58 frames): respiro calmo + ondeggio morbido coda + orecchie
    act = _start_action(arm_obj, "idle")
    frames = [0, 14, 28, 42, 56]
    for i, f in enumerate(frames):
        t = i / 4.0 * math.tau
        breath = math.sin(t)
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, breath * 0.004)
        _kf_wrot(pbs["Spine1"], f, breath * 0.032, 0.0, math.sin(t * 0.5) * 0.025)
        _kf_wrot(pbs["Spine2"], f, -breath * 0.026, 0.0, math.sin(t * 0.5) * 0.02)
        _kf_wrot(pbs["Neck"], f, -0.04 + breath * 0.02, 0.0, math.sin(t * 0.5) * 0.04)
        _kf_wrot(pbs["Head"], f, 0.02 - breath * 0.02, math.sin(t * 0.5) * 0.03, math.sin(t * 0.5) * 0.07)
        ear_tw = 0.09 if i == 3 else 0.0
        _kf_wrot(pbs["Ear_L"], f, ear_tw, 0.0, 0.03)
        _kf_wrot(pbs["Ear_R"], f, 0.0, 0.0, -0.03)
        for ti in range(1, 6):
            frac = ti / 5.0
            sway_z = math.sin(t - ti * 0.55) * (0.14 + frac * 0.16)
            lift_x = math.cos(t - ti * 0.4) * 0.06 * frac + (0.04 if ti == 1 else -0.02)
            _kf_wrot(pbs[f"Tail{ti}"], f, lift_x, 0.0, sway_z)
    _finalize_action_to_nla(arm_obj, act)

    # 2. walk (cyclic, 0.83s = 20 frames): ciclo quadrupede 4 tempi morbido
    act = _start_action(arm_obj, "walk")
    cycle = 20
    # Phase offsets: FL=0, BR=0.25, FR=0.5, BL=0.75
    leg_phases = [
        ("FL", "Shoulder_L", "Forearm_L", "Paw_FL", 0.00, True),
        ("FR", "Shoulder_R", "Forearm_R", "Paw_FR", 0.50, True),
        ("BL", "Thigh_L", "Shin_L", "Paw_BL", 0.75, False),
        ("BR", "Thigh_R", "Shin_R", "Paw_BR", 0.25, False),
    ]
    for f in range(0, cycle + 1, 2):
        u = f / cycle
        a = u * math.tau
        bob = abs(math.sin(a * 2.0)) * 0.011
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, bob - 0.005)
        _kf_wrot(pbs["Pelvis"], f, math.sin(a * 2.0) * 0.03, math.sin(a) * 0.035, math.sin(a) * 0.04)
        _kf_wrot(pbs["Spine1"], f, math.cos(a * 2.0) * 0.035, 0.0, -math.sin(a) * 0.045)
        _kf_wrot(pbs["Spine2"], f, -math.cos(a * 2.0) * 0.03, -math.sin(a) * 0.03, -math.sin(a) * 0.035)
        _kf_wrot(pbs["Neck"], f, -0.05 + math.sin(a * 2.0) * 0.04, 0.0, math.sin(a) * 0.02)
        _kf_wrot(pbs["Head"], f, 0.04 - math.sin(a * 2.0) * 0.03, 0.0, 0.0)
        for _, b_up, b_mid, b_paw, ph, is_front in leg_phases:
            lp = (u + ph) % 1.0
            la = lp * math.tau
            swing = math.sin(la) * 0.42  # forward/back
            lift = max(0.0, math.cos(la))
            if is_front:
                _kf_wrot(pbs[b_up], f, swing, 0.0, 0.0)
                _kf_wrot(pbs[b_mid], f, -lift * 0.62, 0.0, 0.0)
                _kf_wrot(pbs[b_paw], f, -swing * 0.45 + lift * 0.35, 0.0, 0.0)
            else:
                _kf_wrot(pbs[b_up], f, -swing * 0.92, 0.0, 0.0)
                _kf_wrot(pbs[b_mid], f, lift * 0.68, 0.0, 0.0)
                _kf_wrot(pbs[b_paw], f, swing * 0.4 - lift * 0.32, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, 0.08 if ti == 1 else -0.03, 0.0, math.sin(a - ti * 0.5) * 0.16)
    _finalize_action_to_nla(arm_obj, act)

    # 3. run (cyclic, 0.5s = 12 frames): galoppo felino agile con flessione/estensione spina
    act = _start_action(arm_obj, "run")
    rcycle = 12
    for f in range(0, rcycle + 1, 2):
        u = f / rcycle
        a = u * math.tau
        ext = math.sin(a)  # +1 extended, -1 gathered
        z_bob = max(0.0, math.sin(a - 0.5)) * 0.055 - 0.014
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, z_bob)
        _kf_wrot(pbs["Pelvis"], f, -ext * 0.24, 0.0, 0.0)
        _kf_wrot(pbs["Spine1"], f, ext * 0.28, 0.0, 0.0)
        _kf_wrot(pbs["Spine2"], f, ext * 0.18, 0.0, 0.0)
        _kf_wrot(pbs["Neck"], f, -0.14 - ext * 0.10, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, 0.10 + ext * 0.08, 0.0, 0.0)
        _kf_wrot(pbs["Ear_L"], f, -0.22, 0.0, 0.14)
        _kf_wrot(pbs["Ear_R"], f, -0.22, 0.0, -0.14)
        # Front pair & rear pair alternate powerfully
        for s_name, f_name, p_name, off in (
            ("Shoulder_L", "Forearm_L", "Paw_FL", 0.0),
            ("Shoulder_R", "Forearm_R", "Paw_FR", 0.12),
        ):
            ea = (u + off) * math.tau
            sw = math.sin(ea) * 0.72
            _kf_wrot(pbs[s_name], f, sw, 0.0, 0.0)
            _kf_wrot(pbs[f_name], f, -max(0.0, math.cos(ea)) * 0.85, 0.0, 0.0)
            _kf_wrot(pbs[p_name], f, -sw * 0.35, 0.0, 0.0)
        for s_name, f_name, p_name, off in (
            ("Thigh_L", "Shin_L", "Paw_BL", 0.50),
            ("Thigh_R", "Shin_R", "Paw_BR", 0.62),
        ):
            ea = (u + off) * math.tau
            sw = math.sin(ea) * 0.78
            _kf_wrot(pbs[s_name], f, -sw, 0.0, 0.0)
            _kf_wrot(pbs[f_name], f, max(0.0, math.cos(ea)) * 0.90, 0.0, 0.0)
            _kf_wrot(pbs[p_name], f, sw * 0.35, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, -0.16 if ti == 1 else math.sin(a - ti * 0.4) * 0.08, 0.0, math.sin(a - ti * 0.5) * 0.10)
    _finalize_action_to_nla(arm_obj, act)

    # 4. jump_up (one-shot, 0.42s = 10 frames): spinta elastica verso l'alto
    act = _start_action(arm_obj, "jump_up")
    jump_keys = [
        (0, -0.055,  0.22, -0.14,  0.48, -0.78, -0.58,  0.90,  0.10),  # coil crouch
        (4,  0.045, -0.32,  0.22, -0.72, -0.25,  0.82,  0.18, -0.22),  # explosive launch
        (10, 0.068, -0.26,  0.14, -0.82, -0.38,  0.92,  0.24, -0.16),  # airborne stretch
    ]
    for f, dz, p_rx, sp_rx, fl_u, fl_m, bl_u, bl_m, t_rx in jump_keys:
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, dz)
        _kf_wrot(pbs["Pelvis"], f, p_rx, 0.0, 0.0)
        _kf_wrot(pbs["Spine1"], f, sp_rx, 0.0, 0.0)
        _kf_wrot(pbs["Spine2"], f, sp_rx * 0.7, 0.0, 0.0)
        _kf_wrot(pbs["Neck"], f, -sp_rx * 0.6, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, -0.18 if f > 0 else 0.08, 0.0, 0.0)
        _kf_wrot(pbs["Ear_L"], f, -0.18 if f > 0 else -0.3, 0.0, 0.08)
        _kf_wrot(pbs["Ear_R"], f, -0.18 if f > 0 else -0.3, 0.0, -0.08)
        for s_n, m_n in (("Shoulder_L", "Forearm_L"), ("Shoulder_R", "Forearm_R")):
            _kf_wrot(pbs[s_n], f, fl_u, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, fl_m, 0.0, 0.0)
        for s_n, m_n in (("Thigh_L", "Shin_L"), ("Thigh_R", "Shin_R")):
            _kf_wrot(pbs[s_n], f, bl_u, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, bl_m, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, t_rx, 0.0, 0.0)
    _finalize_action_to_nla(arm_obj, act)

    # 5. fall (cyclic, 0.58s = 14 frames): zampe aperte pronte ad atterrare, coda a timone
    act = _start_action(arm_obj, "fall")
    for f in (0, 7, 14):
        s = math.sin(f / 14.0 * math.tau)
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, 0.02 + s * 0.008)
        _kf_wrot(pbs["Pelvis"], f, 0.16, 0.0, 0.0)
        _kf_wrot(pbs["Spine1"], f, -0.14, 0.0, 0.0)
        _kf_wrot(pbs["Neck"], f, 0.10, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, 0.14, 0.0, 0.0)
        for s_n, m_n in (("Shoulder_L", "Forearm_L"), ("Shoulder_R", "Forearm_R")):
            _kf_wrot(pbs[s_n], f, -0.62 + s * 0.06, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, -0.24, 0.0, 0.0)
        for s_n, m_n in (("Thigh_L", "Shin_L"), ("Thigh_R", "Shin_R")):
            _kf_wrot(pbs[s_n], f, -0.45 - s * 0.05, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, 0.34, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, 0.22 if ti == 1 else 0.08, 0.0, s * 0.14)
    _finalize_action_to_nla(arm_obj, act)

    # 6. land (one-shot, 0.33s = 8 frames): assorbimento morbido e ritorno in piedi
    act = _start_action(arm_obj, "land")
    for f, dz, dip, bend in ((0, -0.01, 0.05, 0.25), (3, -0.062, 0.18, 0.85), (8, 0.0, 0.0, 0.0)):
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, dz)
        _kf_wrot(pbs["Spine1"], f, dip, 0.0, 0.0)
        _kf_wrot(pbs["Spine2"], f, -dip * 0.6, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, -dip * 0.5, 0.0, 0.0)
        for s_n, m_n in (("Shoulder_L", "Forearm_L"), ("Shoulder_R", "Forearm_R")):
            _kf_wrot(pbs[s_n], f, bend * 0.55, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, -bend * 0.92, 0.0, 0.0)
        for s_n, m_n in (("Thigh_L", "Shin_L"), ("Thigh_R", "Shin_R")):
            _kf_wrot(pbs[s_n], f, -bend * 0.52, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, bend * 0.88, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, 0.16 * bend, 0.0, 0.0)
    _finalize_action_to_nla(arm_obj, act)

    # 7. curl_rest (cyclic, 3.0s = 72 frames): VERA CIAMBELLA BASSA ORIZZONTALE A FILO TERRA!
    def _kf_wrot_zx(pb, frame: int, wx: float, wy: float, wz: float):
        rest_mat = pb.bone.matrix_local.to_3x3()
        world_rot = (
            Euler((0.0, 0.0, wz), "XYZ").to_matrix()
            @ Euler((0.0, wy, 0.0), "XYZ").to_matrix()
            @ Euler((wx, 0.0, 0.0), "XYZ").to_matrix()
        )
        local_rot = rest_mat.inverted() @ world_rot @ rest_mat
        pb.rotation_euler = local_rot.to_euler("XYZ")
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    act = _start_action(arm_obj, "curl_rest")
    for fi, f in enumerate((0, 18, 36, 54, 72)):
        breath = math.sin((fi / 4.0) * math.tau)
        # Drop pelvis low flush to ground so BOTH hips and shoulders sit low (~0.095-0.125m center)
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, -0.145 + breath * 0.004)
        _kf_wrot(pbs["Pelvis"], f, 0.02, 0.04, -0.22)
        # Coherent C-curve turning +Y forward -> +X left (negative Z yaw!)
        _kf_wrot(pbs["Spine1"], f, 0.02 + breath * 0.022, 0.02, -0.58)
        _kf_wrot(pbs["Spine2"], f, 0.04 - breath * 0.015, 0.00, -0.62)
        # Neck & Head curve further toward +X and dip gently DOWN near tucked front paws
        _kf_wrot(pbs["Neck"], f, -0.34 + breath * 0.012, -0.06, -0.52)
        _kf_wrot(pbs["Head"], f, -0.24 + breath * 0.014, -0.12, -0.28)
        _kf_wrot(pbs["Ear_L"], f, -0.16, 0.0, 0.20)
        _kf_wrot(pbs["Ear_R"], f, -0.16, 0.0, -0.20)

        # Tuck BOTH front legs neatly backward/inward flat beneath chest
        _kf_wrot_zx(pbs["Shoulder_L"], f, -1.32, 0.26, 0.22)
        _kf_wrot_zx(pbs["Forearm_L"], f, -0.24, 0.0, 0.0)
        _kf_wrot(pbs["Paw_FL"], f, 0.12, 0.0, 0.0)

        _kf_wrot_zx(pbs["Shoulder_R"], f, -1.36, -0.28, -0.32)
        _kf_wrot_zx(pbs["Forearm_R"], f, -0.22, 0.0, 0.0)
        _kf_wrot(pbs["Paw_FR"], f, 0.12, 0.0, 0.0)

        # Tuck BOTH rear legs tightly FORWARD/INWARD flush against belly (NO leg sticking out!)
        _kf_wrot_zx(pbs["Thigh_L"], f, 1.38, 0.28, -0.28)
        _kf_wrot_zx(pbs["Shin_L"], f, 0.16, 0.0, 0.0)
        _kf_wrot(pbs["Paw_BL"], f, -0.10, 0.0, 0.0)

        _kf_wrot_zx(pbs["Thigh_R"], f, 1.38, -0.28, 0.34)
        _kf_wrot_zx(pbs["Shin_R"], f, 0.16, 0.0, 0.0)
        _kf_wrot(pbs["Paw_BR"], f, -0.10, 0.0, 0.0)

        # Tail points -Y, so POSITIVE Z yaw wraps it toward +X (SAME side as head!) flat along the floor!
        tail_x_flat = [0.76, 0.42, 0.14, 0.04, 0.00]
        tail_z_wrap = [0.68, 0.64, 0.58, 0.52, 0.42]
        for ti in range(1, 6):
            _kf_wrot_zx(pbs[f"Tail{ti}"], f, tail_x_flat[ti - 1], 0.0, tail_z_wrap[ti - 1] + breath * 0.012)
    _finalize_action_to_nla(arm_obj, act)

    # 8. pounce_charge (cyclic, 0.58s = 14 frames): accucciato basso sulle spalle + BUTT-WIGGLE!
    act = _start_action(arm_obj, "pounce_charge")
    for f in range(0, 15, 2):
        u = f / 14.0
        a = u * math.tau * 2.0
        wiggle = math.sin(a)
        _kf_wloc(pbs["Pelvis"], f, wiggle * 0.024, -0.022, -0.056 + abs(wiggle) * 0.006)
        _kf_wrot(pbs["Pelvis"], f, 0.18, wiggle * 0.12, wiggle * 0.18)
        _kf_wrot(pbs["Spine1"], f, 0.12, -wiggle * 0.07, -wiggle * 0.15)
        _kf_wrot(pbs["Spine2"], f, -0.08, 0.0, -wiggle * 0.08)
        _kf_wrot(pbs["Neck"], f, -0.34, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, 0.14, 0.0, 0.0)
        _kf_wrot(pbs["Ear_L"], f, -0.52, 0.0, 0.36)
        _kf_wrot(pbs["Ear_R"], f, -0.52, 0.0, -0.36)
        for s_n, m_n, p_n in (("Shoulder_L", "Forearm_L", "Paw_FL"), ("Shoulder_R", "Forearm_R", "Paw_FR")):
            _kf_wrot(pbs[s_n], f, 0.88, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, -1.42, 0.0, 0.0)
            _kf_wrot(pbs[p_n], f, 0.54, 0.0, 0.0)
        for s_n, m_n, p_n in (("Thigh_L", "Shin_L", "Paw_BL"), ("Thigh_R", "Shin_R", "Paw_BR")):
            _kf_wrot(pbs[s_n], f, -0.74, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, 1.26, 0.0, 0.0)
            _kf_wrot(pbs[p_n], f, -0.52, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, 0.42 if ti == 1 else 0.04, 0.0, wiggle * (0.15 + ti * 0.06))
    _finalize_action_to_nla(arm_obj, act)

    # 9. pounce (one-shot, 0.42s = 10 frames): balzo orizzontale esplosivo rasoterra
    act = _start_action(arm_obj, "pounce")
    for f, dz, pitch, reach in ((0, -0.06, 0.14, 0.25), (4, 0.05, -0.18, 1.0), (10, 0.02, 0.04, 0.72)):
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.03 * reach, dz)
        _kf_wrot(pbs["Pelvis"], f, pitch, 0.0, 0.0)
        _kf_wrot(pbs["Spine1"], f, -pitch * 0.6, 0.0, 0.0)
        _kf_wrot(pbs["Spine2"], f, -pitch * 0.4, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, -0.10, 0.0, 0.0)
        _kf_wrot(pbs["Ear_L"], f, -0.25, 0.0, 0.18)
        _kf_wrot(pbs["Ear_R"], f, -0.25, 0.0, -0.18)
        for s_n, m_n in (("Shoulder_L", "Forearm_L"), ("Shoulder_R", "Forearm_R")):
            _kf_wrot(pbs[s_n], f, -1.05 * reach, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, -0.12, 0.0, 0.0)
        for s_n, m_n in (("Thigh_L", "Shin_L"), ("Thigh_R", "Shin_R")):
            _kf_wrot(pbs[s_n], f, 0.98 * reach, 0.0, 0.0)
            _kf_wrot(pbs[m_n], f, 0.14, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, 0.22 if ti == 1 else 0.06, 0.0, 0.0)
    _finalize_action_to_nla(arm_obj, act)

    # 10. scratch (cyclic, 0.67s = 16 frames): zampate alternate giocose davanti
    act = _start_action(arm_obj, "scratch")
    for f in range(0, 17, 2):
        u = f / 16.0
        a = u * math.tau * 2.0
        sw_l = math.sin(a)
        sw_r = math.sin(a + math.pi)
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, -0.025 + abs(sw_l) * 0.008)
        _kf_wrot(pbs["Spine1"], f, 0.22, sw_l * 0.05, sw_l * 0.06)
        _kf_wrot(pbs["Spine2"], f, 0.16, 0.0, -sw_l * 0.05)
        _kf_wrot(pbs["Neck"], f, -0.22, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, 0.12, 0.0, sw_l * 0.04)
        _kf_wrot(pbs["Shoulder_L"], f, -0.78 + sw_l * 0.48, 0.0, 0.0)
        _kf_wrot(pbs["Forearm_L"], f, -0.45 - max(0.0, -sw_l) * 0.55, 0.0, 0.0)
        _kf_wrot(pbs["Shoulder_R"], f, -0.78 + sw_r * 0.48, 0.0, 0.0)
        _kf_wrot(pbs["Forearm_R"], f, -0.45 - max(0.0, -sw_r) * 0.55, 0.0, 0.0)
        for ti in range(1, 6):
            _kf_wrot(pbs[f"Tail{ti}"], f, -0.08, 0.0, math.sin(a * 0.5 - ti * 0.5) * 0.22)
    _finalize_action_to_nla(arm_obj, act)

    # 11. meow (one-shot, 0.75s = 18 frames): testa sollevata, orecchie tese, vibrazione punta coda
    act = _start_action(arm_obj, "meow")
    for f, k in ((0, 0.0), (5, 1.0), (11, 0.88), (18, 0.0)):
        _kf_wloc(pbs["Pelvis"], f, 0.0, 0.0, -0.012 * k)
        _kf_wrot(pbs["Spine1"], f, -0.08 * k, 0.0, 0.0)
        _kf_wrot(pbs["Spine2"], f, -0.09 * k, 0.0, 0.0)
        _kf_wrot(pbs["Neck"], f, -0.18 * k, 0.0, 0.0)
        _kf_wrot(pbs["Head"], f, -0.26 * k, 0.0, 0.0)
        _kf_wrot(pbs["Ear_L"], f, 0.22 * k, 0.0, -0.05 * k)
        _kf_wrot(pbs["Ear_R"], f, 0.22 * k, 0.0, 0.05 * k)
        for ti in range(1, 6):
            quiv = math.sin(f * 1.4 - ti) * 0.14 * k * (ti / 5.0)
            _kf_wrot(pbs[f"Tail{ti}"], f, -0.18 * k if ti == 1 else -0.05 * k, 0.0, quiv)
    _finalize_action_to_nla(arm_obj, act)

    _reset_pose(arm_obj)


# ---------------------------------------------------------------------------
# Export GLB & verifica rapida AABB/curl_rest
# ---------------------------------------------------------------------------
def build_and_export_cat(cat_id: str) -> None:
    _clear_scene()
    mesh_obj = build_cat_mesh(cat_id)
    arm_obj = build_cat_armature(cat_id)
    skin_and_clean_weights(mesh_obj, arm_obj)
    build_cat_actions(arm_obj)

    # Diagnostic check: ensure curl_rest stays well flush to ground (compute min Z in pose)
    bpy.context.scene.frame_set(18)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    # Temporarily activate curl_rest to measure lowest Z
    curl_act = bpy.data.actions.get("curl_rest")
    if curl_act is not None:
        arm_obj.animation_data.action = curl_act
        bpy.context.view_layer.update()
        eval_obj = mesh_obj.evaluated_get(depsgraph)
        eval_m = eval_obj.to_mesh()
        zs = [v.co.z for v in eval_m.vertices]
        min_curl_z = min(zs)
        max_curl_z = max(zs)
        eval_obj.to_mesh_clear()
        print(f"[gen_cats] {cat_id} curl_rest Z range: [{min_curl_z:.4f}, {max_curl_z:.4f}] m")
        # Gently lift curl_rest pelvis keyframes if sinking noticeably below floor
        if abs(min_curl_z) > 0.008:
            z_corr = -min_curl_z
            pb_p = arm_obj.pose.bones["Pelvis"]
            rest_mat = pb_p.bone.matrix_local.to_3x3()
            loc_delta = rest_mat.inverted() @ Vector((0.0, 0.0, z_corr))
            for fc in curl_act.fcurves:
                if fc.data_path == 'pose.bones["Pelvis"].location':
                    delta_val = loc_delta[fc.array_index]
                    for kp in fc.keyframe_points:
                        kp.co.y += delta_val
                        kp.handle_left.y += delta_val
                        kp.handle_right.y += delta_val
            print(f"[gen_cats] {cat_id} curl_rest corrected by {z_corr:+.4f} m -> floor flush!")
        arm_obj.animation_data.action = None

    _reset_pose(arm_obj)
    bpy.context.view_layer.update()

    os.makedirs(OUT_MODELS_DIR, exist_ok=True)
    out_glb = os.path.join(OUT_MODELS_DIR, f"{cat_id}.glb")

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj

    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_force_sampling=True,
        export_optimize_animation_size=True,
        export_image_format="AUTO",
    )
    fsize = os.path.getsize(out_glb)
    print(f"[gen_cats] Exported {out_glb} ({fsize / 1024.0:.1f} KB)")


def main():
    for cid in ("sol", "nyx"):
        build_and_export_cat(cid)
    print("[gen_cats] DONE.")


if __name__ == "__main__":
    main()
