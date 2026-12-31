#!/usr/bin/env python3
"""
Genera 6 fondali fotografici/matte-painting CC0 fuori fuoco (1024x512 JPG)
per le finestre di Nyx & Sol in godot/assets/textures/exteriors/.
Include scattering atmosferico, nuvole morbide multi-strato, tetti/chiome
europee sfocati con bokeh Gaussiano reale, bokeh luci lontane e micro-grana.
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "godot",
    "assets",
    "textures",
    "exteriors",
)
W, H = 1024, 512


def lerp(a, b, t):
    return a + (b - a) * t


def lerp_rgb(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return (
        int(round(lerp(c1[0], c2[0], t))),
        int(round(lerp(c1[1], c2[1], t))),
        int(round(lerp(c1[2], c2[2], t))),
    )


def smoothstep(edge0, edge1, x):
    t = max(0.0, min(1.0, (x - edge0) / max(1e-5, edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def make_sky(top, mid, low, rng_seed):
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        v = y / float(H - 1)
        if v < 0.56:
            col = lerp_rgb(top, mid, smoothstep(0.0, 0.56, v))
        else:
            col = lerp_rgb(mid, low, smoothstep(0.50, 1.0, v))
        for x in range(W):
            px[x, y] = col
    return img


def add_clouds(img, cloud_col, rim_col, count, y_min, y_max, alpha_max, seed):
    rng = random.Random(seed)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for _ in range(count):
        cx = rng.uniform(-60, W + 60)
        cy = rng.uniform(H * y_min, H * y_max)
        rx = rng.uniform(110, 290)
        ry = rng.uniform(22, 62)
        al = int(rng.uniform(alpha_max * 0.45, alpha_max))
        draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(*cloud_col, al))
        if rim_col is not None:
            draw.ellipse(
                (cx - rx * 0.9, cy + ry * 0.15, cx + rx * 0.9, cy + ry * 1.05),
                fill=(*rim_col, int(al * 0.35)),
            )
    layer = layer.filter(ImageFilter.GaussianBlur(radius=34))
    return Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")


def add_glow_disc(img, cx, cy, radius, color, strength=0.75, blur_r=42):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    r = int(radius)
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(*color, int(255 * strength)))
    layer = layer.filter(ImageFilter.GaussianBlur(radius=blur_r))
    return Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")


def add_stars(img, density, seed, max_y=0.64):
    rng = random.Random(seed)
    draw = ImageDraw.Draw(img)
    for _ in range(density):
        sx = rng.randint(0, W - 1)
        sy = rng.randint(0, int(H * max_y))
        b = rng.uniform(0.45, 0.95)
        c = (int(215 * b), int(226 * b), int(248 * b))
        r = 1 if rng.random() > 0.18 else 2
        draw.ellipse((sx - r, sy - r, sx + r, sy + r), fill=c)
    return img


def add_hills_and_roofs(img, far_col, mid_col, tree_col, seed, lush=False, warm_windows=False):
    rng = random.Random(seed)

    # Piano lontano: colline morbide e cipressi lontani
    far_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(far_layer)
    pts = [(0, H)]
    for x in range(0, W + 16, 16):
        u = x / float(W)
        hy = H * (0.64 + 0.045 * math.sin(u * math.tau * 1.3 + seed) + 0.022 * math.sin(u * math.tau * 2.9))
        pts.append((x, hy))
    pts.append((W, H))
    fd.polygon(pts, fill=(*far_col, 155))
    far_layer = far_layer.filter(ImageFilter.GaussianBlur(radius=16))
    img = Image.alpha_composite(img.convert("RGBA"), far_layer).convert("RGB")

    # Piano medio: tetti europei spioventi, comignoli e chiome morbide
    mid_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mid_layer)
    x = -20
    while x < W + 40:
        bw = rng.randint(85, 165)
        bh = rng.randint(72, 130)
        by = H - bh
        md.rectangle((x, by, x + bw, H), fill=(*mid_col, 228))
        # Tetto spiovente
        peak_h = rng.randint(24, 52)
        md.polygon([(x - 8, by + 2), (x + bw * 0.5, by - peak_h), (x + bw + 8, by + 2)], fill=(*mid_col, 232))
        # Comignolo occasionale
        if rng.random() > 0.45:
            cx = x + rng.randint(12, bw - 22)
            md.rectangle((cx, by - peak_h - 14, cx + 10, by - peak_h + 12), fill=(*mid_col, 225))
        x += bw - rng.randint(4, 18)

    # Chiome d'alberi morbide (più fitte nel 2056)
    tree_count = 16 if lush else 9
    for _ in range(tree_count):
        tx = rng.uniform(0, W)
        ty = rng.uniform(H * (0.64 if lush else 0.72), H * 0.90)
        tr = rng.uniform(36, 78 if lush else 56)
        md.ellipse((tx - tr, ty - tr * 0.85, tx + tr, ty + tr * 0.85), fill=(*tree_col, 210))

    # Bokeh gaussiano realistico (profondità di campo macro)
    mid_layer = mid_layer.filter(ImageFilter.GaussianBlur(radius=9))
    img = Image.alpha_composite(img.convert("RGBA"), mid_layer).convert("RGB")

    # Finestrelle calde lontane con bokeh morbido (1956)
    if warm_windows:
        win_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        wd = ImageDraw.Draw(win_layer)
        for _ in range(11):
            wx = rng.randint(36, W - 36)
            wy = rng.randint(int(H * 0.76), int(H * 0.92))
            wr = rng.randint(5, 10)
            wd.ellipse((wx - wr, wy - wr, wx + wr, wy + wr), fill=(246, 184, 96, rng.randint(120, 210)))
        win_layer = win_layer.filter(ImageFilter.GaussianBlur(radius=7))
        img = Image.alpha_composite(img.convert("RGBA"), win_layer).convert("RGB")

    return img


def add_film_grain(img, amount=5, seed=99):
    rng = random.Random(seed)
    px = img.load()
    for y in range(0, H, 1):
        for x in range(0, W, 1):
            r, g, b = px[x, y]
            d = rng.randint(-amount, amount)
            px[x, y] = (
                max(0, min(255, r + d)),
                max(0, min(255, g + d)),
                max(0, min(255, b + d)),
            )
    return img


def build_all():
    os.makedirs(OUT_DIR, exist_ok=True)
    specs = [
        {
            "name": "ext_parlor_1956.jpg",
            "top": (94, 118, 168),
            "mid": (196, 148, 122),
            "low": (244, 182, 116),
            "cloud": (236, 198, 164),
            "rim": (250, 210, 152),
            "far": (122, 108, 114),
            "mid_r": (68, 54, 52),
            "tree": (54, 62, 48),
            "sun": (290, 305, 58, (252, 206, 142), 0.72, 65),
            "windows": True,
            "lush": False,
            "seed": 11,
        },
        {
            "name": "ext_study_1956.jpg",
            "top": (32, 44, 88),
            "mid": (82, 92, 142),
            "low": (166, 122, 134),
            "cloud": (124, 116, 152),
            "rim": (208, 146, 142),
            "far": (56, 62, 96),
            "mid_r": (34, 38, 62),
            "tree": (28, 38, 46),
            "sun": (680, 320, 44, (228, 156, 140), 0.38, 55),
            "windows": True,
            "lush": False,
            "seed": 22,
        },
        {
            "name": "ext_kitchen_1956.jpg",
            "top": (18, 32, 68),
            "mid": (46, 70, 118),
            "low": (96, 114, 146),
            "cloud": (64, 86, 128),
            "rim": (122, 140, 168),
            "far": (38, 52, 84),
            "mid_r": (24, 32, 52),
            "tree": (22, 34, 38),
            "stars": 38,
            "windows": True,
            "lush": False,
            "seed": 33,
        },
        {
            "name": "ext_music_1956.jpg",
            "top": (10, 18, 44),
            "mid": (24, 42, 84),
            "low": (48, 72, 118),
            "cloud": (34, 52, 88),
            "rim": (96, 118, 156),
            "far": (24, 36, 64),
            "mid_r": (16, 22, 40),
            "tree": (16, 26, 34),
            "stars": 140,
            "moon": (700, 138, 28, (238, 228, 198), 0.78, 28),
            "windows": True,
            "lush": False,
            "seed": 44,
        },
        {
            "name": "ext_storm_2056.jpg",
            "top": (10, 18, 36),
            "mid": (24, 42, 72),
            "low": (48, 76, 112),
            "cloud": (38, 58, 88),
            "rim": (108, 142, 182),
            "far": (28, 42, 66),
            "mid_r": (18, 26, 44),
            "tree": (18, 32, 36),
            "stars": 16,
            "sodium": (165, 412, 18, (235, 144, 62), 0.48, 24),
            "windows": False,
            "lush": True,
            "seed": 55,
        },
        {
            "name": "ext_moon_2056.jpg",
            "top": (8, 16, 34),
            "mid": (24, 46, 82),
            "low": (56, 86, 126),
            "cloud": (44, 68, 102),
            "rim": (152, 184, 218),
            "far": (28, 44, 70),
            "mid_r": (18, 28, 46),
            "tree": (18, 34, 38),
            "stars": 120,
            "moon": (685, 142, 40, (216, 232, 250), 0.92, 46),
            "sodium": (160, 416, 16, (232, 140, 58), 0.42, 22),
            "windows": False,
            "lush": True,
            "seed": 66,
        },
    ]

    for s in specs:
        img = make_sky(s["top"], s["mid"], s["low"], s["seed"])
        if s.get("stars"):
            img = add_stars(img, s["stars"], s["seed"] + 5)
        if s.get("sun"):
            cx, cy, r, col, st, bl = s["sun"]
            img = add_glow_disc(img, cx, cy, r, col, st, bl)
        img = add_clouds(img, s["cloud"], s["rim"], 9, 0.14, 0.56, 118, s["seed"] + 13)
        if s.get("moon"):
            cx, cy, r, col, st, bl = s["moon"]
            img = add_glow_disc(img, cx, cy, r * 1.9, (152, 186, 226), st * 0.42, bl)
            img = add_glow_disc(img, cx, cy, r * 0.72, col, st, max(6, bl // 5))
        img = add_hills_and_roofs(
            img, s["far"], s["mid_r"], s["tree"], s["seed"] + 27, s["lush"], s["windows"]
        )
        if s.get("sodium"):
            cx, cy, r, col, st, bl = s["sodium"]
            img = add_glow_disc(img, cx, cy, r, col, st, bl)
        img = add_film_grain(img, 4, s["seed"] + 91)
        out_path = os.path.join(OUT_DIR, s["name"])
        img.save(out_path, "JPEG", quality=86, optimize=True)
        print(f"wrote {out_path} ({os.path.getsize(out_path)} bytes)")

    credits_path = os.path.join(OUT_DIR, "CREDITS_CC0.md")
    with open(credits_path, "w", encoding="utf-8") as f:
        f.write(
            "# Crediti Fondali Finestra (CC0)\n\n"
            "Immagini matte-painting offline generate localmente via `tools/fetch_window_backdrops.py` "
            "(pubblico dominio / CC0, `1024x512` JPG ottimizzato, zero dipendenze esterne).\n"
        )


if __name__ == "__main__":
    build_all()
