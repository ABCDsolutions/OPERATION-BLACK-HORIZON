"""Builds the detailed village houses of the vertical slice as glTF models (visual only: the map
generator adds invisible colliders that match these openings exactly). Run with a Python that has `bpy`:

    python tools/art/build_houses.py <polyhaven_dir>

Shell: the Valle Seco house (8 x 6 x 3 m on wall centre lines, 0.3 m walls, one 1.2 x 2.1 m door on +X,
1.2 x 1.0 m windows with a 1.0 m sill on the other three sides). Local frame is Godot's: +X east (door),
+Y up, +Z south. Variants:
  house_a: plaster over stone, rubble plinth, gabled clay-tile roof with rafters, plank ceiling.
  house_b: weathered plaster over brick, concrete plinth, flat roof with parapet, spouts, tin awning.
Output: assets/models/buildings/<variant>.gltf (+ shared textures/).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402

from bpy_common import export_gltf_separate, reset  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PH = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/ph")
OUT = os.path.join(ROOT, "assets", "models", "buildings")
TEX = 1024

W, D, H, T = 8.0, 6.0, 3.0, 0.3  # wall centre-line footprint, wall height and thickness
OX, OZ = W / 2 + T / 2, D / 2 + T / 2  # outer half extents
IX, IZ = W / 2 - T / 2, D / 2 - T / 2  # inner half extents
DOOR_W, DOOR_H = 1.2, 2.1
WIN_W, WIN_H, SILL = 1.2, 1.0, 1.0

# material key: (Poly Haven texture, metres covered by one texture repeat, tint)
MATS = {
    "plaster_a": ("plaster_stone_wall_01", 3.0, (1.0, 0.97, 0.92)),
    "plaster_b": ("damaged_plaster", 2.5, (1.0, 1.0, 1.0)),
    "interior_a": ("plastered_wall_02", 2.5, (0.95, 0.93, 0.88)),
    "interior_b": ("worn_plaster_wall", 2.5, (0.95, 0.95, 0.93)),
    "stone": ("rustic_stone_wall", 1.6, (1.0, 1.0, 1.0)),
    "concrete": ("rough_concrete", 2.0, (0.9, 0.9, 0.88)),
    "tiles": ("roof_tiles", 2.0, (1.0, 1.0, 1.0)),
    "planks": ("roof_planks", 2.0, (1.0, 1.0, 1.0)),
    "ceiling": ("old_planks_02", 2.0, (1.0, 1.0, 1.0)),
    "wood": ("weathered_planks", 1.5, (0.9, 0.85, 0.8)),
    "shutter": ("wood_peeling_paint_weathered", 1.2, (1.0, 1.0, 1.0)),
    "floor_a": ("brick_villa_floor", 2.0, (1.0, 1.0, 1.0)),
    "floor_b": ("old_wooden_floor_01", 2.0, (1.0, 1.0, 1.0)),
    "tin": ("rusty_corrugated_iron", 1.5, (1.0, 1.0, 1.0)),
    "metal": ("rusty_metal_02", 1.0, (1.0, 1.0, 1.0)),
}


def gv(x: float, y: float, z: float) -> Vector:
    """Godot space -> Blender space (the glTF exporter maps it back)."""
    return Vector((x, -z, y))


class Builder:
    def __init__(self, name: str):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.keys: list = []
        self.mats = {}

    # --- materials -----------------------------------------------------
    def mat_index(self, key: str) -> int:
        if key not in self.keys:
            self.keys.append(key)
        return self.keys.index(key)

    @staticmethod
    def _img(tex: str, kind: str, data: bool):
        path = os.path.join(PH, "textures", tex, f"{tex}_{kind}_2k.jpg")
        name = f"{tex}_{kind}"
        if name in bpy.data.images:
            return bpy.data.images[name]
        img = bpy.data.images.load(path)
        img.name = name
        if data:
            img.colorspace_settings.name = "Non-Color"
        img.scale(TEX, TEX)
        img.pack()
        return img

    def material(self, key: str):
        tex, _, tint = MATS[key]
        m = bpy.data.materials.get("bld_" + key)
        if m:
            return m
        m = bpy.data.materials.new("bld_" + key)
        m.use_nodes = True
        nt = m.node_tree
        b = nt.nodes["Principled BSDF"]
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = self._img(tex, "diff", False)
        if tint != (1.0, 1.0, 1.0):
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            nt.links.new(t.outputs["Color"], mix.inputs["A"])
            mix.inputs["B"].default_value = tuple(c ** 2.2 for c in tint) + (1.0,)
            nt.links.new(mix.outputs["Result"], b.inputs["Base Color"])
        else:
            nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
        n_img = nt.nodes.new("ShaderNodeTexImage")
        n_img.image = self._img(tex, "nor_gl", True)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n_img.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
        a_img = nt.nodes.new("ShaderNodeTexImage")
        a_img.image = self._img(tex, "arm", True)
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(a_img.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], b.inputs["Metallic"])
        return m

    # --- geometry ------------------------------------------------------
    def poly(self, pts: list, mat: str, normal: Vector = None, uv: list = None) -> None:
        """Polygon from Godot-space points. UVs: given, or world box projection scaled by the material."""
        p = [Vector(q) for q in pts]
        n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
        if normal is not None and n.dot(normal) < 0:
            p.reverse()
            if uv:
                uv = list(reversed(uv))
            n = -n
        verts = [self.bm.verts.new(gv(*q)) for q in p]
        f = self.bm.faces.new(verts)
        f.material_index = self.mat_index(mat)
        scale = MATS[mat][1]
        ax = max(range(3), key=lambda i: abs(n[i]))
        for i, loop in enumerate(f.loops):
            if uv:
                u, v = uv[i]
            else:
                q = p[i]
                if ax == 1:
                    u, v = q.x, q.z
                elif ax == 0:
                    u, v = q.z * (-1 if n.x > 0 else 1), q.y
                else:
                    u, v = q.x * (1 if n.z > 0 else -1), q.y
                u, v = u / scale, v / scale
            loop[self.uv].uv = (u, v)

    def box(self, lo, hi, mat, rot_y: float = 0.0, pivot=(0, 0, 0)) -> None:
        """Axis-aligned box [lo, hi] (optionally turned by rot_y about pivot). [mat] is a key or a
        function (face centre, outward normal) -> key."""
        lo, hi = Vector(lo), Vector(hi)
        c = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
        faces = [((0, 1, 3, 2), (-1, 0, 0)), ((4, 6, 7, 5), (1, 0, 0)), ((0, 4, 5, 1), (0, -1, 0)),
                 ((2, 3, 7, 6), (0, 1, 0)), ((0, 2, 6, 4), (0, 0, -1)), ((1, 5, 7, 3), (0, 0, 1))]
        pv = Vector(pivot)
        cs, sn = math.cos(rot_y), math.sin(rot_y)

        def tr(v: Vector) -> Vector:
            d = v - pv
            return pv + Vector((d.x * cs + d.z * sn, d.y, -d.x * sn + d.z * cs))

        for idx, nrm in faces:
            pts = [c[i] for i in idx]
            nv = Vector(nrm)
            centre = sum(pts, Vector()) / 4
            key = mat(centre, nv) if callable(mat) else mat
            if key is None:
                continue
            tn = Vector((nv.x * cs + nv.z * sn, nv.y, -nv.x * sn + nv.z * cs))
            self.poly([tr(q) for q in pts], key, tn)

    def oriented_box(self, origin: Vector, u: Vector, v: Vector, w: Vector, mat: str, y0: float = 0.0) -> None:
        """Box spanned by edge vectors u, v, w from origin (+ y0 up)."""
        o = origin + Vector((0, y0, 0))
        c = [o + u * i + v * j + w * k for i in (0, 1) for j in (0, 1) for k in (0, 1)]
        centre = o + (u + v + w) / 2
        for idx in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            pts = [c[i] for i in idx]
            fc = sum(pts, Vector()) / 4
            self.poly(pts, mat, fc - centre)

    def finish(self) -> object:
        me = bpy.data.meshes.new(self.name)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for k in self.keys:
            me.materials.append(self.material(k))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# --- wall shell --------------------------------------------------------------
def wall_side(ext: str, inner: str, top: str = None):
    """Face rule for wall pieces: outward faces get [ext], faces inside the room get [inner]."""

    def rule(c: Vector, n: Vector):
        if n.y > 0.5:
            return top
        if n.y < -0.5:
            return ext if (abs(c.x) > IX + 0.01 or abs(c.z) > IZ + 0.01) else inner
        inside = abs(c.x) < IX + 0.001 and abs(c.z) < IZ + 0.001
        facing_in = (c.x * n.x + c.z * n.z) < 0
        return inner if inside and facing_in else ext

    return rule


def walls(b: Builder, ext: str, inner: str, plinth: str, top: str = None) -> None:
    rule = wall_side(ext, inner, top)
    # side: (axis along the wall, fixed coordinate, outward sign, opening)
    for side in ("S", "N", "E", "W"):
        along_x = side in ("S", "N")
        length = W + T if along_x else D - T  # S/N walls run past the corners, E/W fit between
        fixed = (D / 2 if side == "S" else -D / 2) if along_x else (W / 2 if side == "E" else -W / 2)
        door = side == "E"
        ow, oh, sill = (DOOR_W, DOOR_H, 0.0) if door else (WIN_W, WIN_H, SILL)
        half = length / 2
        segs = [(-half, -ow / 2, 0.0, H), (ow / 2, half, 0.0, H), (-ow / 2, ow / 2, sill + oh, H)]
        if sill > 0:
            segs.append((-ow / 2, ow / 2, 0.0, sill))
        for a0, a1, y0, y1 in segs:
            if along_x:
                b.box((a0, y0, fixed - T / 2), (a1, y1, fixed + T / 2), rule)
            else:
                b.box((fixed - T / 2, y0, a0), (fixed + T / 2, y1, a1), rule)
        # plinth: 3 cm proud of the outer face, 0.5 m tall, broken by the door
        po = T / 2 + 0.03
        ph = 0.5
        pl = [(-half - (0.03 if along_x else -0.0), -ow / 2), (ow / 2, half + (0.03 if along_x else 0.0))] if door \
            else [(-half - (0.03 if along_x else 0.0), half + (0.03 if along_x else 0.0))]
        sign = 1 if side in ("S", "E") else -1
        for a0, a1 in pl:
            if along_x:
                z0, z1 = sorted((fixed + sign * (T / 2), fixed + sign * po))
                b.box((a0, 0.0, z0), (a1, ph, z1), plinth)
            else:
                x0, x1 = sorted((fixed + sign * (T / 2), fixed + sign * po))
                b.box((x0, 0.0, a0 - 0.0), (x1, ph, a1), plinth)
    # plinth corner pieces for the E/W ends (fill the 3 cm corners)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.box((min(sx * OX, sx * (OX + 0.03)), 0.0, min(sz * (OZ + 0.03), sz * OZ)),
                  (max(sx * OX, sx * (OX + 0.03)), 0.5, max(sz * (OZ + 0.03), sz * OZ)), plinth)


def opening_frame(b: Builder, side: str, ow: float, oh: float, sill: float, shutters: bool, frame_mat: str,
                  sill_mat: str) -> None:
    """Wooden frame set 8 cm into the opening, stone sill and lintel, and open shutters."""
    along_x = side in ("S", "N")
    sign = 1 if side in ("S", "E") else -1
    fixed = (D / 2 if side == "S" else -D / 2) if along_x else (W / 2 if side == "E" else -W / 2)

    def put(a0, a1, y0, y1, d0, d1, mat):
        """a: along the wall, d: depth measured outwards from the wall centre line."""
        c0, c1 = sorted((fixed + sign * d0, fixed + sign * d1))
        if along_x:
            b.box((a0, y0, c0), (a1, y1, c1), mat)
        else:
            b.box((c0, y0, a0), (c1, y1, a1), mat)

    fw, fd = 0.07, 0.09  # frame width and depth
    d0, d1 = T / 2 - 0.08 - fd, T / 2 - 0.08
    hw = ow / 2
    put(-hw, -hw + fw, sill, sill + oh, d0, d1, frame_mat)
    put(hw - fw, hw, sill, sill + oh, d0, d1, frame_mat)
    put(-hw + fw, hw - fw, sill + oh - fw, sill + oh, d0, d1, frame_mat)
    if sill > 0:
        put(-hw + fw, hw - fw, sill, sill + fw * 0.6, d0, d1, frame_mat)
        put(-hw - 0.08, hw + 0.08, sill - 0.06, sill, -T / 2 + 0.02, T / 2 + 0.06, sill_mat)
    else:  # door threshold step
        put(-hw - 0.2, hw + 0.2, 0.0, 0.12, T / 2 - 0.02, T / 2 + 0.5, sill_mat)
    # lintel band over the opening
    put(-hw - 0.12, hw + 0.12, sill + oh, sill + oh + 0.16, T / 2 - 0.01, T / 2 + 0.02, sill_mat)
    if shutters:
        axis = Vector((1, 0, 0)) if along_x else Vector((0, 0, 1))
        out = (Vector((0, 0, 1)) if along_x else Vector((1, 0, 0))) * sign
        base = (Vector((0, 0, fixed)) if along_x else Vector((fixed, 0, 0))) + out * (T / 2 + 0.01)
        for s in (-1, 1):  # leaves hinged at the outer reveal corners, swung open against the wall
            ang = math.radians(162 if s > 0 else 150)
            hinge = base + axis * (s * hw)
            leaf = -s * axis * math.cos(ang) + out * math.sin(ang)
            thick = leaf.cross(Vector((0, 1, 0))).normalized() * 0.035
            b.oriented_box(hinge, leaf * hw, Vector((0, oh - 0.04, 0)), thick, "shutter", y0=sill + 0.02)


def floor_and_ceiling(b: Builder, floor: str, ceiling: str, beams: bool) -> None:
    b.box((-IX, 0.0, -IZ), (IX, 0.03, IZ), lambda c, n: floor if n.y > 0.5 else None)
    b.box((-IX, H - 0.06, -IZ), (IX, H, IZ), lambda c, n: ceiling if n.y < -0.5 else None)
    if beams:
        x = -IX + 0.9
        while x < IX - 0.5:
            b.box((x - 0.07, H - 0.24, -IZ), (x + 0.07, H - 0.06, IZ), "wood")
            x += 1.1


# --- roofs --------------------------------------------------------------------
def gable_roof(b: Builder, wall_mat: str) -> None:
    pitch = math.radians(24)
    over_side, over_end = 0.45, 0.35
    rise = OZ * math.tan(pitch)
    ridge_y = H + rise + 0.05
    th = 0.12
    x0, x1 = -OX - over_end, OX + over_end
    for s in (-1, 1):  # s = +1 south slope
        ze = s * (OZ + over_side)
        ye = H - over_side * math.tan(pitch)
        slope_len = math.hypot(OZ + over_side, ridge_y - ye)
        # top (tiles), UV v along the slope
        top = [(x0, ye + th, ze), (x1, ye + th, ze), (x1, ridge_y + th, 0.0), (x0, ridge_y + th, 0.0)]
        uv = [(x0 / 2.0, 0), (x1 / 2.0, 0), (x1 / 2.0, slope_len / 2.0), (x0 / 2.0, slope_len / 2.0)]
        b.poly(top, "tiles", Vector((0, 1, s * 0.4)), uv)
        bot = [(x0, ye, ze), (x1, ye, ze), (x1, ridge_y, 0.0), (x0, ridge_y, 0.0)]
        b.poly(bot, "planks", Vector((0, -1, -s * 0.4)), [(u, v) for u, v in uv])
        # fascia along the eave and barge boards at the ends
        b.poly([(x0, ye, ze), (x1, ye, ze), (x1, ye + th, ze), (x0, ye + th, ze)], "wood", Vector((0, 0, s)))
        for ex in (x0, x1):
            b.poly([(ex, ye, ze), (ex, ye + th, ze), (ex, ridge_y + th, 0.0), (ex, ridge_y, 0.0)], "wood",
                   Vector((1 if ex > 0 else -1, 0, 0)))
        # rafter tails under the eave
        x = x0 + 0.25
        while x < x1 - 0.1:
            zi, zo = s * OZ, s * (OZ + over_side - 0.05)
            yi = H + (OZ - OZ) * math.tan(pitch)
            yo = H - (over_side - 0.05) * math.tan(pitch)
            b.box((x - 0.04, min(yi, yo) - 0.12, min(zi, zo)), (x + 0.04, max(yi, yo) - 0.0, max(zi, zo)), "wood")
            x += 0.6
    # ridge capping
    b.box((x0 - 0.02, ridge_y + th - 0.04, -0.13), (x1 + 0.02, ridge_y + th + 0.09, 0.13), "tiles")
    # gable walls (E and W) up to the roof
    for sx in (-1, 1):
        xo, xi = sx * OX, sx * IX
        tri = [(-OZ, H), (OZ, H), (0.0, H + rise)]
        for xx, nx in ((xo, sx), (xi, -sx)):
            mat = wall_mat if xx == xo else None
            if mat:
                b.poly([(xx, y, z) for z, y in tri], mat, Vector((nx, 0, 0)))
    # wall plate along the top of the long walls (hides the wall tops under the eaves)
    for s in (-1, 1):
        b.box((-OX, H, min(s * IZ, s * OZ)), (OX, H + 0.1, max(s * IZ, s * OZ)), "wood")


def flat_roof(b: Builder, wall_mat: str) -> None:
    slab = 0.25
    b.box((-OX - 0.06, H, -OZ - 0.06), (OX + 0.06, H + slab, OZ + 0.06), "concrete")
    ph, pt = 0.5, 0.2
    y0, y1 = H + slab, H + slab + ph
    b.box((-OX, y0, OZ - pt), (OX, y1, OZ), wall_mat)
    b.box((-OX, y0, -OZ), (OX, y1, -OZ + pt), wall_mat)
    b.box((-OX, y0, -OZ + pt), (-OX + pt, y1, OZ - pt), wall_mat)
    b.box((OX - pt, y0, -OZ + pt), (OX, y1, OZ - pt), wall_mat)
    # coping on the parapet
    c = 0.04
    b.box((-OX - c, y1, OZ - pt - c), (OX + c, y1 + 0.06, OZ + c), "concrete")
    b.box((-OX - c, y1, -OZ - c), (OX + c, y1 + 0.06, -OZ + pt + c), "concrete")
    b.box((-OX - c, y1, -OZ + pt + c), (-OX + pt + c, y1 + 0.06, OZ - pt - c), "concrete")
    b.box((OX - pt - c, y1, -OZ + pt + c), (OX + c, y1 + 0.06, OZ - pt - c), "concrete")
    # rain spouts through the north parapet
    for x in (-2.5, 2.5):
        b.box((x - 0.06, y0 + 0.02, -OZ - 0.45), (x + 0.06, y0 + 0.1, -OZ + pt), "metal")
    # tin awning over the door on two posts
    ax0, ax1 = OX, OX + 1.6
    z0, z1 = -1.4, 1.4
    yw, yo = 2.75, 2.45
    for zp in (z0 + 0.1, z1 - 0.1):
        b.box((ax1 - 0.16, 0.0, zp - 0.06), (ax1 - 0.04, yo, zp + 0.06), "wood")
    b.box((ax1 - 0.18, yo - 0.14, z0), (ax1 - 0.02, yo, z1), "wood")
    b.box((ax0, yw - 0.14, z0), (ax0 + 0.08, yw, z1), "wood")
    sl = math.hypot(ax1 - ax0 + 0.15, yw - yo)
    top = [(ax0, yw + 0.02, z0), (ax0, yw + 0.02, z1), (ax1 + 0.15, yo - 0.03, z1), (ax1 + 0.15, yo - 0.03, z0)]
    uv = [(z0 / 1.5, 0), (z1 / 1.5, 0), (z1 / 1.5, sl / 1.5), (z0 / 1.5, sl / 1.5)]
    b.poly(top, "tin", Vector((0.3, 1, 0)), uv)
    b.poly([(x, y - 0.015, z) for x, y, z in top], "tin", Vector((-0.3, -1, 0)), uv)


def stone_wall(b: Builder, length: float = 4.0, height: float = 1.0, thick: float = 0.5) -> None:
    """Dry-stone garden wall along X centred on the origin, with an uneven, rounded top."""
    import random
    rnd = random.Random(7)
    n = int(length / 0.25)
    xs = [-length / 2 + i * length / n for i in range(n + 1)]
    tops = [height + rnd.uniform(-0.05, 0.05) for _ in xs]
    tops[0] = tops[-1] = height
    hz = thick / 2
    for i in range(n):
        x0, x1, y0, y1 = xs[i], xs[i + 1], tops[i], tops[i + 1]
        for sz in (-1, 1):
            b.poly([(x0, 0, sz * hz), (x1, 0, sz * hz), (x1, y1 - 0.08, sz * hz), (x0, y0 - 0.08, sz * hz)], "stone",
                   Vector((0, 0, sz)))
            b.poly([(x0, y0 - 0.08, sz * hz), (x1, y1 - 0.08, sz * hz), (x1, y1, sz * hz * 0.6),
                    (x0, y0, sz * hz * 0.6)], "stone", Vector((0, 0.6, sz)))
        b.poly([(x0, y0, -hz * 0.6), (x1, y1, -hz * 0.6), (x1, y1, hz * 0.6), (x0, y0, hz * 0.6)], "stone",
               Vector((0, 1, 0)))
    for ex in (-length / 2, length / 2):
        sx = 1 if ex > 0 else -1
        b.poly([(ex, 0, -hz), (ex, 0, hz), (ex, height - 0.08, hz), (ex, height, hz * 0.6), (ex, height, -hz * 0.6),
                (ex, height - 0.08, -hz)], "stone", Vector((sx, 0, 0)))


def well(b: Builder) -> None:
    """Village well: round stone curb with a concrete coping, wooden frame and windlass."""
    seg = 20
    r_out, r_in, hgt = 0.9, 0.68, 0.8
    for i in range(seg):
        a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
        c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        mid = Vector((math.cos((a0 + a1) / 2), 0, math.sin((a0 + a1) / 2)))
        arc = 2 * math.pi * r_out / seg
        u0 = i * arc / 1.6
        b.poly([(c0 * r_out, 0, s0 * r_out), (c1 * r_out, 0, s1 * r_out), (c1 * r_out, hgt, s1 * r_out),
                (c0 * r_out, hgt, s0 * r_out)], "stone", mid,
               [(u0, 0), (u0 + arc / 1.6, 0), (u0 + arc / 1.6, hgt / 1.6), (u0, hgt / 1.6)])
        b.poly([(c0 * r_in, -0.8, s0 * r_in), (c1 * r_in, -0.8, s1 * r_in), (c1 * r_in, hgt, s1 * r_in),
                (c0 * r_in, hgt, s0 * r_in)], "stone", -mid,
               [(u0, -0.5), (u0 + arc / 1.6, -0.5), (u0 + arc / 1.6, hgt / 1.6), (u0, hgt / 1.6)])
        ro, ri, yc = r_out + 0.04, r_in - 0.02, hgt + 0.08
        b.poly([(c0 * ri, yc, s0 * ri), (c1 * ri, yc, s1 * ri), (c1 * ro, yc, s1 * ro), (c0 * ro, yc, s0 * ro)],
               "concrete", Vector((0, 1, 0)))
        b.poly([(c0 * ro, hgt, s0 * ro), (c1 * ro, hgt, s1 * ro), (c1 * ro, yc, s1 * ro), (c0 * ro, yc, s0 * ro)],
               "concrete", mid)
        b.poly([(c0 * ri, hgt, s0 * ri), (c1 * ri, hgt, s1 * ri), (c1 * ri, yc, s1 * ri), (c0 * ri, yc, s0 * ri)],
               "concrete", -mid)
        b.poly([(0, -0.8, 0), (c0 * r_in, -0.8, s0 * r_in), (c1 * r_in, -0.8, s1 * r_in)], "metal", Vector((0, 1, 0)))
    for sx in (-1, 1):
        b.box((sx * 0.78 - 0.06, 0.3, -0.06), (sx * 0.78 + 0.06, 1.9, 0.06), "wood")
    b.box((-0.9, 1.9, -0.07), (0.9, 2.02, 0.07), "wood")
    b.box((-0.55, 1.35, -0.07), (0.55, 1.49, 0.07), "wood")
    b.box((0.55, 1.39, -0.02), (0.72, 1.45, 0.02), "metal")
    b.box((0.69, 1.25, -0.02), (0.72, 1.45, 0.02), "metal")


def build(variant: str) -> None:
    reset()
    b = Builder(variant)
    if variant in ("stone_wall", "well"):
        (stone_wall if variant == "stone_wall" else well)(b)
        ob = b.finish()
        os.makedirs(OUT, exist_ok=True)
        export_gltf_separate(os.path.join(OUT, variant + ".gltf"), [ob])
        return
    if variant == "house_a":
        walls(b, "plaster_a", "interior_a", "stone")
        floor_and_ceiling(b, "floor_a", "ceiling", True)
        gable_roof(b, "plaster_a")
        sill = "stone"
    else:
        walls(b, "plaster_b", "interior_b", "concrete", top=None)
        floor_and_ceiling(b, "floor_b", "concrete", False)
        flat_roof(b, "plaster_b")
        sill = "concrete"
    for side in ("S", "N", "W"):
        opening_frame(b, side, WIN_W, WIN_H, SILL, True, "wood", sill)
    opening_frame(b, "E", DOOR_W, DOOR_H, 0.0, False, "wood", sill)
    ob = b.finish()
    os.makedirs(OUT, exist_ok=True)
    export_gltf_separate(os.path.join(OUT, variant + ".gltf"), [ob])
    print(variant, len(ob.data.polygons), "faces")


if __name__ == "__main__":
    for v in sys.argv[2:] or ["house_a", "house_b", "stone_wall", "well"]:
        build(v)
