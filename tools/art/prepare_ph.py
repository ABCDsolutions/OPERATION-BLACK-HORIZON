"""Converts the downloaded Poly Haven models (glTF 2k + alpha maps) into game-ready GLB files:
reduced triangle counts, 1k textures, alpha packed into the diffuse, one file per variant.

    python tools/art/prepare_ph.py <polyhaven_dir>

<polyhaven_dir>/models/<asset>/<asset>_2k.gltf (or _1k) and <polyhaven_dir>/alpha/<asset>/*_alpha_2k.png,
as fetched by the scripts listed in docs/ASSET_LICENSES.md. Output in assets/models/{vegetation,rocks,props}/.
"""
import glob
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402

from bpy_common import export_gltf_separate, gltf_alpha_to_mask, import_gltf, reset  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PH = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/ph")
TEX = 1024

# asset: (category, {variant node name or "*": target triangles}, split variants into files)
ASSETS = {
    "island_tree_02": ("vegetation", {"*": 90000}, False),
    "searsia_burchellii": ("vegetation", {"searsia_burchellii_large_LOD0": 60000,
                                          "searsia_burchellii_medium_LOD0": 40000,
                                          "searsia_burchellii_small_LOD0": 18000}, True),
    "searsia_lucida": ("vegetation", {"searsia_lucida_c_LOD0": 30000, "searsia_lucida_e_LOD0": 27701,
                                      "searsia_lucida_f_LOD0": 7232}, True),
    "dead_tree_trunk_02": ("vegetation", {"*": 15000}, False),
    "shrub_01": ("vegetation", {"*": 30000}, False),
    "shrub_02": ("vegetation", {"*": 0}, True),
    "shrub_03": ("vegetation", {"*": 0}, True),
    "shrub_04": ("vegetation", {"*": 0}, False),
    "wild_rooibos_bush": ("vegetation", {"*": 0}, True),
    "nettle_plant": ("vegetation", {"*": 0}, True),
    "weed_plant_02": ("vegetation", {"*": 0}, True),
    "grass_medium_01": ("vegetation", {"*": 0}, True),
    "grass_bermuda_01": ("vegetation", {"*": 0}, True),
    "dandelion_01": ("vegetation", {"dandelion_01_c_LOD0": 0, "dandelion_01_d_LOD0": 0, "dandelion_01_e_LOD0": 0}, True),
    "fern_02": ("vegetation", {"*": 0}, False),
    "dry_branches_medium_01": ("vegetation", {"*": 0}, True),
    "rock_07": ("rocks", {"*": 6000}, False),
    "rock_09": ("rocks", {"*": 6000}, False),
    "boulder_01": ("rocks", {"*": 9000}, False),
    "namaqualand_boulder_02": ("rocks", {"*": 9000}, False),
    "namaqualand_boulder_04": ("rocks", {"*": 9000}, False),
    "stone_01": ("rocks", {"*": 5000}, False),
    "rock_face_01": ("rocks", {"*": 8000}, False),
    "rock_moss_set_02": ("rocks", {"*": 4000}, True),
    "namaqualand_stones_01": ("rocks", {"*": 3000}, True),
}
PROPS = """Barrel_01 barrel_03 wooden_crate_01 wooden_crate_02 wooden_military_crate old_military_crate ammo_box
metal_jerrycan_green plastic_crate_01 concrete_road_barrier_02 old_tyre wooden_barrels_01 metal_trash_can
utility_box_01 wooden_bucket_02 wicker_basket_01 planter_pot_clay ceramic_vase_01 jug_01 wooden_ladder
rusted_wheel_rim_01 propane_tank street_lamp_02 modular_electricity_poles portable_generator hand_truck
medical_box compost_bag_02 cardboard_box_01 rollershutter_door rollershutter_window_01 modular_chainlink_fence
steel_frame_shelves_01 gate_latch_01 metal_toolbox old_gas_mask russian_food_cans_01 small_lpg_tank covered_car
WoodenTable_01 WoodenTable_02 painted_wooden_chair_01 painted_wooden_cabinet painted_wooden_table
painted_wooden_shelves painted_wooden_stool folding_wooden_stool old_bed_frame wooden_bookshelf_worn
plastic_monobloc_chair_01 vintage_wooden_drawer_01 Shelf_01 painted_wooden_bench wooden_stool_01""".split()


def tri_count(ob) -> int:
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def islands(bm, faces) -> list:
    """Connected face groups (by shared vertices) among [faces]."""
    fset = set(faces)
    seen = set()
    out = []
    for f in faces:
        if f in seen:
            continue
        stack, isl = [f], []
        seen.add(f)
        while stack:
            cur = stack.pop()
            isl.append(cur)
            for v in cur.verts:
                for nf in v.link_faces:
                    if nf in fset and nf not in seen:
                        seen.add(nf)
                        stack.append(nf)
        out.append(isl)
    return out


def is_foliage(mat) -> bool:
    n = mat.name.lower()
    return any(k in n for k in ("leaves", "leaf", "twig", "foliage")) or mat.get("alpha_packed", False)


def reduce(ob, target: int) -> None:
    """Thins leaf cards (keeping and enlarging a random subset) and decimates the rest."""
    tris = tri_count(ob)
    if target <= 0 or tris <= target:
        return
    mats = ob.data.materials
    leaf_idx = {i for i, m in enumerate(mats) if m and is_foliage(m)}
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    leaf_faces = [f for f in bm.faces if f.material_index in leaf_idx]
    leaf_tris = sum(len(f.verts) - 2 for f in leaf_faces)
    other = tris - leaf_tris
    if leaf_faces and leaf_tris > target * 0.6:
        keep_frac = max(0.03, (target * 0.75) / leaf_tris)
        rnd = random.Random(1)
        kill = []
        grow = 1.0 / math.sqrt(keep_frac) ** 0.6
        for isl in islands(bm, leaf_faces):
            if rnd.random() > keep_frac:
                kill.extend(isl)
            else:
                verts = list({v for f in isl for v in f.verts})
                c = verts[0].co.copy()
                for v in verts[1:]:
                    c += v.co
                c /= len(verts)
                for v in verts:
                    v.co = c + (v.co - c) * grow
        bmesh.ops.delete(bm, geom=kill, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    tris = tri_count(ob)
    if tris > target:
        budget_other = max(target - (tris - other), int(target * 0.25))
        ratio = max(0.02, min(1.0, budget_other / max(1, other)))
        if not leaf_idx:
            ratio = target / tris
        d = ob.modifiers.new("Decimate", "DECIMATE")
        d.ratio = ratio
        if leaf_idx:  # leave leaf cards alone: decimating them punches holes
            g = ob.vertex_groups.new(name="dec")
            ids = [p.vertices for p in ob.data.polygons if p.material_index not in leaf_idx]
            g.add(sorted({i for vs in ids for i in vs}), 1.0, "REPLACE")
            d.vertex_group = "dec"
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=d.name)


def pack_alpha(asset: str) -> None:
    """Puts the Poly Haven alpha map into the diffuse alpha channel of the matching material."""
    adir = os.path.join(PH, "alpha", asset)
    if not os.path.isdir(adir):
        return
    alphas = glob.glob(os.path.join(adir, "*_alpha_2k.png"))
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        tex = next((n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image and "diff" in n.image.name), None)
        if not bsdf or not tex:
            continue
        base = mat.name
        cand = [a for a in alphas if os.path.basename(a).startswith(base + "_alpha")]
        if not cand and len(alphas) == 1:
            cand = alphas
        if not cand:
            continue
        img = tex.image
        img.scale(TEX, TEX)
        a_img = bpy.data.images.load(cand[0])
        a_img.scale(TEX, TEX)
        px = np.array(img.pixels[:], np.float32).reshape(-1, 4)
        ap = np.array(a_img.pixels[:], np.float32).reshape(-1, 4)
        # Thicken the blades a little so alpha-tested cards survive mipmapping at a distance.
        a = ap[:, 0].reshape(TEX, TEX)
        r = 2 if "grass" in asset else 1
        grown = a.copy()
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                grown = np.maximum(grown, np.roll(np.roll(a, dy, 0), dx, 1))
        px[:, 3] = np.maximum(a, grown * 0.85).ravel()
        new = bpy.data.images.new(img.name + "_a", TEX, TEX, alpha=True)
        new.pixels.foreach_set(px.ravel())
        new.file_format = "PNG"
        new.pack()
        tex.image = new
        mat.node_tree.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
        mat["alpha_packed"] = True


def shrink_textures() -> None:
    for img in bpy.data.images:
        if img.size[0] > TEX and not img.name.endswith("_a"):
            img.scale(TEX, TEX)
            img.pack()


def process(asset: str, cat: str, targets: dict, split: bool) -> None:
    reset()
    files = glob.glob(os.path.join(PH, "models", asset, "*.gltf"))
    if not files:
        print("missing", asset)
        return
    objs = import_gltf(files[0])
    pack_alpha(asset)
    shrink_textures()
    meshes = [o for o in objs if o.type == "MESH"]
    out_dir = os.path.join(ROOT, "assets", "models", cat, asset)
    os.makedirs(out_dir, exist_ok=True)
    chosen = [o for o in meshes if "*" in targets or o.name in targets]
    for o in chosen:
        reduce(o, targets.get(o.name, targets.get("*", 0)))
    if split:
        for o in chosen:
            o.parent = None
            o.location = (0, 0, 0)
            name = o.name.replace("_LOD0", "")
            export_gltf_separate(os.path.join(out_dir, name + ".gltf"), [o])
            gltf_alpha_to_mask(os.path.join(out_dir, name + ".gltf"))
            print(f"  {name}: {tri_count(o)} tris")
    else:
        export_gltf_separate(os.path.join(out_dir, asset + ".gltf"),
                             [o for o in objs if o in chosen or o.type == "EMPTY"])
        gltf_alpha_to_mask(os.path.join(out_dir, asset + ".gltf"))
        print(f"  {asset}: {sum(tri_count(o) for o in chosen)} tris")


if __name__ == "__main__":
    only = set(sys.argv[2:])
    for a, (cat, t, split) in ASSETS.items():
        if not only or a in only:
            process(a, cat, t, split)
    for a in PROPS:
        if not only or a in only:
            process(a, "props", {"*": 0}, False)
