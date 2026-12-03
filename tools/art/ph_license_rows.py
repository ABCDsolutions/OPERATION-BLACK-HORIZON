"""Prints the docs/ASSET_LICENSES.md rows for every Poly Haven asset used under assets/, with the
authors taken from the Poly Haven API metadata saved next to the downloads (ph_info.json).

    python3 tools/art/ph_license_rows.py <polyhaven_dir>
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PH = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/ph")
INFO = json.load(open(os.path.join(PH, "ph_info.json")))
KIND = {"vegetation": "Vegetación (modelo 3D + texturas PBR)", "rocks": "Roca (modelo 3D + texturas PBR)",
        "props": "Objeto (modelo 3D + texturas PBR)"}
NOTE = {"vegetation": "Triángulos reducidos (tarjetas de hoja aclaradas), texturas a 1K, alfa empaquetado y engrosado "
                      "en el difuso, alpha-test (`tools/art/prepare_ph.py`)",
        "rocks": "Decimado, texturas a 1K (`tools/art/prepare_ph.py`)",
        "props": "Texturas a 1K (`tools/art/prepare_ph.py`)"}


def authors(asset: str) -> str:
    a = INFO.get(asset, {}).get("authors", {})
    return ", ".join(a.keys()) if a else "Poly Haven"


def row(path: str, kind: str, asset: str, note: str) -> str:
    return f"| `{path}` | {kind} | Poly Haven, «{INFO.get(asset, {}).get('name', asset)}» | {authors(asset)} | CC0 1.0 | " \
           f"https://polyhaven.com/a/{asset} | {note} |"


def main() -> None:
    for cat in ("vegetation", "rocks", "props"):
        for d in sorted(glob.glob(os.path.join(ROOT, "assets", "models", cat, "*"))):
            asset = os.path.basename(d)
            rel = os.path.relpath(d, ROOT)
            print(row(f"{rel}/*", KIND[cat], asset, NOTE[cat]))
            print(row(f"{rel}/textures/*", "Texturas del anterior", asset, "Ídem"))
    used = set()
    for f in glob.glob(os.path.join(ROOT, "assets", "models", "buildings", "textures", "*.jpg")):
        used.add(os.path.basename(f).rsplit("_", 2)[0].replace("_nor", "").replace("_diff", "").replace("_arm", ""))
    for asset in sorted(used):
        print(row(f"assets/models/buildings/textures/{asset}_*", "Textura PBR (1K)", asset,
                  "Reescalada a 1K para las casas y el pozo (`tools/art/build_houses.py`)"))
    for f in sorted(glob.glob(os.path.join(ROOT, "assets", "terrain", "*_albedo_h.png"))):
        asset = os.path.basename(f).replace("_albedo_h.png", "")
        print(row(f"assets/terrain/{asset}_*", "Textura de terreno (albedo+altura, normal+rugosidad, 1K)", asset,
                  "Reempaquetada para Terrain3D"))
    for f in sorted(glob.glob(os.path.join(ROOT, "assets", "sky", "*.exr"))):
        asset = os.path.basename(f).replace("_2k.exr", "")
        print(row(os.path.relpath(f, ROOT), "Cielo HDRI", asset,
                  "Reducido a 2K y con el sol recortado a 16 (el sol lo pone la DirectionalLight3D)"))


if __name__ == "__main__":
    main()
