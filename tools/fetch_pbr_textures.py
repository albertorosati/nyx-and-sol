#!/usr/bin/env python3
"""
Scarica, converte (OpenGL +Y normal) e ottimizza i 10 set PBR CC0 (Public Domain)
da Poly Haven in `godot/assets/textures/pbr/` per Nyx & Sol: Echi nel Tempo.

- 100% CC0 commercial/Steam-safe (genera `godot/assets/textures/pbr/CREDITS_CC0.md`).
- Ottimizza risoluzione (512-1024px JPG) restando sotto il budget totale di 6-8 MB.
- Calibra i canali albedo/roughness per la disciplina matte/anti-plastica del diorama
  mantenendo intatta la micro-variazione fotografica reale.
- Supporta `--force` per riscaricare e rigenerare tutte le mappe.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "godot" / "assets" / "textures" / "pbr"
CREDITS_PATH = OUT_DIR / "CREDITS_CC0.md"
USER_AGENT = "NyxSolPBRFetcher/1.0 (CC0 asset pipeline)"

# 10 set PBR reali CC0 (Poly Haven) selezionati per Nyx & Sol (1956 / 2056)
# Ogni voce specifica:
#   id: Poly Haven asset ID (100% CC0)
#   size: lato finale (512 o 1024)
#   neutralize_albedo: se True, rimuove la tinta cromatica originale (es. velluto rosso / lino blu)
#                      preservando 100% della grana fotografica per il tinting per-stanza
#   albedo_target_mean: luminanza media target per basi neutre o warm-calibrated
#   rough_range: (min_pct, max_pct) in 0..100 per preservare micro-variazione reale in fascia matte/satin
TEXTURE_SETS = [
    {
        "slot": "parquet",
        "source": "polyhaven",
        "id": "old_wooden_floor_01",
        "size": 1024,
        "neutralize_albedo": False,
        "albedo_modulate": "92,90,100",
        "albedo_level": "0%,118%,0.95",
        "rough_range": (68, 92),
        "usage": "Pavimento parquet in legno vissuto (Stanze 1, 2, 4)",
    },
    {
        "slot": "brick_fireplace",
        "source": "polyhaven",
        "id": "red_brick_03",
        "size": 1024,
        "neutralize_albedo": False,
        "albedo_modulate": "92,86,100",
        "albedo_level": "0%,112%,0.96",
        "rough_range": (80, 97),
        "usage": "Mattoni irregolari con malta scavata per il camino (Stanza 1)",
    },
    {
        "slot": "wood_walnut",
        "source": "polyhaven",
        "id": "dark_wood",
        "size": 1024,
        "neutralize_albedo": False,
        "albedo_modulate": "104,95,100",
        "albedo_level": "0%,106%,1.05",
        "rough_range": (66, 88),
        "usage": "Legno noce satinato con pori e venatura naturale (mobili, porte, scrivania, boiserie)",
    },
    {
        "slot": "wood_aged",
        "source": "polyhaven",
        "id": "old_planks_02",
        "size": 1024,
        "neutralize_albedo": False,
        "albedo_modulate": "90,82,100",
        "albedo_level": "0%,115%,0.96",
        "rough_range": (78, 96),
        "usage": "Legno vecchio opaco/scrostato (casse, scala, varianti 2056)",
    },
    {
        "slot": "plaster_wall",
        "source": "polyhaven",
        "id": "painted_plaster_wall",
        "size": 1024,
        "neutralize_albedo": True,
        "neutral_lift": (68, 90),
        "rough_range": (84, 97),
        "usage": "Intonaco storico con micro-grana (base pareti e carte da parati Stanze 1-4)",
    },
    {
        "slot": "kitchen_tiles",
        "source": "polyhaven",
        "id": "floor_tiles_06",
        "size": 1024,
        "neutralize_albedo": False,
        "albedo_modulate": "88,78,100",
        "albedo_level": "8%,118%,0.94",
        "rough_range": (68, 94),
        "usage": "Piastrelle pietra/ceramica vintage consumate a scacchiera con fughe morbide (Stanza 3)",
    },
    {
        "slot": "fabric_velvet",
        "source": "polyhaven",
        "id": "velour_velvet",
        "size": 512,
        "neutralize_albedo": True,
        "neutral_lift": (62, 92),
        "rough_range": (90, 98),
        "usage": "Velluto/tessuto pesante con trama visibile (divano, poltrone, pouf, cuscini)",
    },
    {
        "slot": "fabric_linen",
        "source": "polyhaven",
        "id": "rough_linen",
        "size": 512,
        "neutralize_albedo": True,
        "neutral_lift": (68, 94),
        "rough_range": (88, 98),
        "usage": "Lino/cotone pesante a trama naturale (tende, tovaglie, copertine, paralumi)",
    },
    {
        "slot": "rug_woven",
        "source": "polyhaven",
        "id": "dirty_carpet",
        "size": 512,
        "neutralize_albedo": True,
        "neutral_lift": (72, 98),
        "rough_range": (92, 98),
        "usage": "Trama tappeto intrecciato in lana (normal + roughness + detail albedo sui tappeti persiani)",
    },
    {
        "slot": "stone_sink",
        "source": "polyhaven",
        "id": "concrete_floor_worn_001",
        "size": 512,
        "neutralize_albedo": True,
        "neutral_lift": (46, 74),
        "rough_range": (76, 95),
        "usage": "Pietra naturale opaca e porosa (acquaio Stanza 3 e soglia camino Stanza 1)",
    },
]


def http_get_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_file(url: str, dst: Path) -> None:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=30) as resp, open(dst, "wb") as f:
        shutil.copyfileobj(resp, f)


def pick_polyhaven_url(files_json: dict, map_keys: list[str], res: str = "1k") -> tuple[str, str]:
    for mk in map_keys:
        node = files_json.get(mk)
        if not isinstance(node, dict):
            continue
        res_node = node.get(res) or node.get("2k")
        if not isinstance(res_node, dict):
            continue
        for fmt in ("png", "jpg"):
            fmt_node = res_node.get(fmt)
            if isinstance(fmt_node, dict) and fmt_node.get("url"):
                return mk, str(fmt_node["url"])
    raise RuntimeError(f"Mappa non trovata per chiavi {map_keys}")


def run_convert(args: list[str]) -> None:
    cmd = ["convert"] + args
    subprocess.run(cmd, check=True)


def process_albedo(src: Path, dst: Path, spec: dict) -> None:
    sz = int(spec["size"])
    args = [str(src), "-resize", f"{sz}x{sz}!", "-strip"]
    if spec.get("neutralize_albedo"):
        lo, hi = spec.get("neutral_lift", (64, 92))
        args += [
            "-colorspace", "Gray",
            "-auto-level",
            "+level", f"{lo}%,{hi}%",
            "-colorspace", "sRGB",
            "-type", "TrueColor",
        ]
    else:
        if spec.get("albedo_modulate"):
            args += ["-modulate", str(spec["albedo_modulate"])]
        if spec.get("albedo_level"):
            args += ["-level", str(spec["albedo_level"])]
        args += ["-colorspace", "sRGB", "-type", "TrueColor"]
    args += ["-sampling-factor", "4:2:0", "-quality", "84", str(dst)]
    run_convert(args)


def process_normal(src: Path, dst: Path, spec: dict, is_directx: bool = False) -> None:
    sz = int(spec["size"])
    args = [str(src), "-resize", f"{sz}x{sz}!", "-strip"]
    if is_directx:
        # Conversione DirectX (-Y) -> OpenGL (+Y) per Godot 4.3
        args += ["-channel", "G", "-negate", "+channel"]
    # Normal map sempre alta qualita senza subsampling chroma per evitare artefatti tangenti
    args += ["-colorspace", "sRGB", "-type", "TrueColor", "-sampling-factor", "4:4:4", "-quality", "90", str(dst)]
    run_convert(args)


def process_roughness(src: Path, dst: Path, spec: dict) -> None:
    sz = int(spec["size"])
    rmin, rmax = spec.get("rough_range", (70, 95))
    # Preserva la distribuzione fotografica relativa, rimappandola nella fascia fisica anti-plastica
    args = [
        str(src),
        "-resize", f"{sz}x{sz}!",
        "-strip",
        "-colorspace", "Gray",
        "-contrast-stretch", "1%x1%",
        "+level", f"{rmin}%,{rmax}%",
        "-quality", "82",
        str(dst),
    ]
    run_convert(args)


def fetch_polyhaven_set(spec: dict, tmp_dir: Path) -> dict:
    asset_id = spec["id"]
    slot = spec["slot"]
    info = http_get_json(f"https://api.polyhaven.com/info/{asset_id}")
    files = http_get_json(f"https://api.polyhaven.com/files/{asset_id}")

    alb_key, alb_url = pick_polyhaven_url(files, ["Diffuse", "diff", "albedo", "col"])
    nor_key, nor_url = pick_polyhaven_url(files, ["nor_gl", "nor_dx"])
    rgh_key, rgh_url = pick_polyhaven_url(files, ["Rough", "rough_ao", "arm"])

    is_dx = (nor_key == "nor_dx")

    raw_alb = tmp_dir / f"{slot}_alb_raw{Path(alb_url).suffix}"
    raw_nor = tmp_dir / f"{slot}_nor_raw{Path(nor_url).suffix}"
    raw_rgh = tmp_dir / f"{slot}_rgh_raw{Path(rgh_url).suffix}"

    download_file(alb_url, raw_alb)
    download_file(nor_url, raw_nor)
    download_file(rgh_url, raw_rgh)

    out_alb = OUT_DIR / f"{slot}_albedo.jpg"
    out_nor = OUT_DIR / f"{slot}_normal.jpg"
    out_rgh = OUT_DIR / f"{slot}_roughness.jpg"

    process_albedo(raw_alb, out_alb, spec)
    process_normal(raw_nor, out_nor, spec, is_directx=is_dx)
    process_roughness(raw_rgh, out_rgh, spec)

    authors = info.get("authors", {})
    author_str = ", ".join(authors.keys()) if isinstance(authors, dict) else "Poly Haven"
    return {
        "slot": slot,
        "id": asset_id,
        "name": info.get("name", asset_id),
        "authors": author_str,
        "url": f"https://polyhaven.com/a/{asset_id}",
        "size": spec["size"],
        "maps": (alb_key, nor_key, rgh_key),
        "bytes": out_alb.stat().st_size + out_nor.stat().st_size + out_rgh.stat().st_size,
        "usage": spec["usage"],
    }


def write_credits(records: list[dict], total_bytes: int) -> None:
    lines = [
        "# PBR Texture Credits (CC0 / Public Domain) — *Nyx & Sol: Echi nel Tempo*",
        "",
        "Tutte le mappe fotografiche PBR presenti in `godot/assets/textures/pbr/` sono rilasciate sotto licenza **CC0 1.0 Universal (Public Domain)** da **Poly Haven** (`https://polyhaven.com/textures`), 100% sicure per distribuzione commerciale (Steam, Desktop, Android, Web).",
        "",
        f"- **Set completi**: {len(records)} materiali × 3 canali (`albedo`, `normal` OpenGL `+Y`, `roughness`)",
        f"- **Peso totale ottimizzato**: `{total_bytes / 1048576:.2f} MB`",
        "- **Script riproducibile**: `python3 tools/fetch_pbr_textures.py`",
        "",
        "| Slot (`pbr/<slot>_*.jpg`) | ID CC0 Poly Haven | Nome & Autori | Risoluzione | Uso in gioco |",
        "|---|---|---|---|---|",
    ]
    for r in records:
        lines.append(
            f"| `{r['slot']}` | [`{r['id']}`]({r['url']}) | {r['name']} ({r['authors']}) | `{r['size']}×{r['size']}` | {r['usage']} |"
        )
    lines.append("")
    CREDITS_PATH.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Scarica e ottimizza i 10 set PBR CC0 in godot/assets/textures/pbr/")
    parser.add_argument("--force", action="store_true", help="Riscarica e rigenera tutti i file anche se presenti")
    args = parser.parse_args()

    if shutil.which("convert") is None:
        print("[ERROR] ImageMagick 'convert' non trovato nel PATH.", file=sys.stderr)
        return 1

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    records: list[dict] = []
    total_bytes = 0

    with tempfile.TemporaryDirectory(prefix="nyxsol_pbr_") as tmp:
        tmp_dir = Path(tmp)
        for spec in TEXTURE_SETS:
            slot = spec["slot"]
            expected = [
                OUT_DIR / f"{slot}_albedo.jpg",
                OUT_DIR / f"{slot}_normal.jpg",
                OUT_DIR / f"{slot}_roughness.jpg",
            ]
            if not args.force and all(p.exists() and p.stat().st_size > 1024 for p in expected):
                b = sum(p.stat().st_size for p in expected)
                total_bytes += b
                print(f"[SKIP] {slot:16s} gia' presente ({b / 1024:.1f} KB)")
                records.append({
                    "slot": slot,
                    "id": spec["id"],
                    "name": spec["id"],
                    "authors": "Poly Haven",
                    "url": f"https://polyhaven.com/a/{spec['id']}",
                    "size": spec["size"],
                    "maps": ("Diffuse", "nor_gl", "Rough"),
                    "bytes": b,
                    "usage": spec["usage"],
                })
                continue

            print(f"[FETCH] {slot:16s} <- Poly Haven CC0 '{spec['id']}' ({spec['size']}px)...")
            rec = fetch_polyhaven_set(spec, tmp_dir)
            total_bytes += rec["bytes"]
            records.append(rec)
            print(f"   ✓ {slot:16s}: {rec['bytes'] / 1024:.1f} KB (maps={rec['maps']})")

    write_credits(records, total_bytes)
    print(f"\n[DONE] 10 set PBR CC0 pronti in {OUT_DIR.relative_to(ROOT)} — totale {total_bytes / 1048576:.2f} MB")
    if total_bytes > 8 * 1024 * 1024:
        print("[WARN] Peso totale > 8 MB, ridurre qualita'/risoluzione.", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
