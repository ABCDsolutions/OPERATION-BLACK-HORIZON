"""Builds the fictional weapons (AR-K7 Kestrel, CX-11 Lince, DMR-30 Halcón) as detailed hard-surface
GLB models. Run with a Python that has `bpy` (pip install bpy):

    python tools/art/build_weapons.py

Output: assets/weapons/<id>.glb (weapon without magazine) and assets/weapons/<id>_mag.glb.
Gun space: u = forward, v = up, w = right (metres). The origin is the pistol grip, where the
right hand holds. Exported empties: Grip, Support (left hand), Sight (eye line, rear),
Muzzle, MagSocket. Forward is Blender -Y (glTF/Godot +Z), like the character rig.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

from bpy_common import export_glb, reset  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "weapons")


def g2b(u: float, v: float, w: float) -> Vector:
    """Gun space -> Blender space (forward -Y, up +Z, right -X)."""
    return Vector((-w, -u, v))


class Gun:
    def __init__(self, gid: str):
        self.gid = gid
        self.parts: list = []
        self.mag_parts: list = []
        self.empties: dict = {}
        self.mats = {}

    # --- materials -----------------------------------------------------
    def mat(self, key: str):
        if key in self.mats:
            return self.mats[key]
        spec = {
            "metal": ((0.17, 0.17, 0.18, 1), 0.42, 0.65),
            "metal_worn": ((0.24, 0.24, 0.25, 1), 0.36, 0.8),
            "polymer": ((0.14, 0.14, 0.145, 1), 0.68, 0.0),
            "polymer_tan": ((0.62, 0.53, 0.4, 1), 0.68, 0.0),
            "polymer_od": ((0.36, 0.37, 0.28, 1), 0.7, 0.0),
            "glass": ((0.12, 0.16, 0.14, 1), 0.05, 0.2),
            "rubber": ((0.08, 0.08, 0.08, 1), 0.9, 0.0),
            "steel": ((0.55, 0.55, 0.56, 1), 0.3, 1.0),
        }[key]
        m = bpy.data.materials.new(f"{self.gid}_{key}")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = tuple(x ** 2.2 for x in spec[0][:3]) + (1.0,)
        b.inputs["Roughness"].default_value = spec[1]
        b.inputs["Metallic"].default_value = spec[2]
        self.mats[key] = m
        return m

    # --- primitives ----------------------------------------------------
    def _finish(self, name, bm, mat, bevel=0.0015, segs=2, mag=False, smooth=True):
        me = bpy.data.meshes.new(name)
        bm.normal_update()
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(f"{self.gid}_{name}", me)
        bpy.context.scene.collection.objects.link(ob)
        me.materials.append(self.mat(mat))
        if bevel > 0:
            mod = ob.modifiers.new("Bevel", "BEVEL")
            mod.width = bevel
            mod.segments = segs
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(35)
            mod.harden_normals = True
        if smooth:
            for p in me.polygons:
                p.use_smooth = True
            wn = ob.modifiers.new("WN", "WEIGHTED_NORMAL")
            wn.keep_sharp = True
        (self.mag_parts if mag else self.parts).append(ob)
        return ob

    def profile(self, name, pts_uv, w0, w1, mat, bevel=0.0015, mag=False):
        """Extrudes a side profile (list of (u, v)) between right offsets w0..w1."""
        bm = bmesh.new()
        a = [bm.verts.new(g2b(u, v, w0)) for u, v in pts_uv]
        b = [bm.verts.new(g2b(u, v, w1)) for u, v in pts_uv]
        n = len(pts_uv)
        bm.faces.new(a)
        bm.faces.new(list(reversed(b)))
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._finish(name, bm, mat, bevel, mag=mag)

    def box(self, name, c, size, mat, bevel=0.001, mag=False, rot_u=0.0):
        """Axis-aligned box in gun space: centre c=(u,v,w), size=(du,dv,dw); optional pitch about w."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if rot_u:
                r = math.radians(rot_u)
                co = Vector((co.x * math.cos(r) - co.y * math.sin(r), co.x * math.sin(r) + co.y * math.cos(r), co.z))
            v.co = g2b(c[0] + co.x, c[1] + co.y, c[2] + co.z)
        return self._finish(name, bm, mat, bevel, mag=mag)

    def tube(self, name, u0, u1, r, mat, v=0.0, w=0.0, segs=20, r1=None, bevel=0.0008, cap=True, mag=False):
        """Cylinder along the forward axis from u0 to u1 (optionally conical with end radius r1)."""
        bm = bmesh.new()
        r1 = r if r1 is None else r1
        ring0, ring1 = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring0.append(bm.verts.new(g2b(u0, v + r * math.sin(a), w + r * math.cos(a))))
            ring1.append(bm.verts.new(g2b(u1, v + r1 * math.sin(a), w + r1 * math.cos(a))))
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new([ring0[i], ring0[j], ring1[j], ring1[i]])
        if cap:
            bm.faces.new(list(reversed(ring0)))
            bm.faces.new(ring1)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._finish(name, bm, mat, bevel, mag=mag)

    def vtube(self, name, c, r, h, mat, segs=16, axis="w"):
        """Short cylinder along the right (w) or up (v) axis, centred at c."""
        bm = bmesh.new()
        top, bot = [], []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            p, q = r * math.cos(a), r * math.sin(a)
            if axis == "w":
                top.append(bm.verts.new(g2b(c[0] + p, c[1] + q, c[2] + h / 2)))
                bot.append(bm.verts.new(g2b(c[0] + p, c[1] + q, c[2] - h / 2)))
            else:
                top.append(bm.verts.new(g2b(c[0] + p, c[1] + h / 2, c[2] + q)))
                bot.append(bm.verts.new(g2b(c[0] + p, c[1] - h / 2, c[2] + q)))
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new([top[i], top[j], bot[j], bot[i]])
        bm.faces.new(top)
        bm.faces.new(list(reversed(bot)))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._finish(name, bm, mat, 0.0006)

    def empty(self, name, u, v, w=0.0):
        e = bpy.data.objects.new(name, None)
        e.location = g2b(u, v, w)
        e.empty_display_size = 0.02
        bpy.context.scene.collection.objects.link(e)
        self.empties[name] = e
        return e

    # --- compound parts ------------------------------------------------
    def rail(self, name, u0, u1, v, mat="metal"):
        """Picatinny-style rail: base plus slots every 10 mm."""
        self.box(name + "Base", ((u0 + u1) / 2, v + 0.004, 0), (u1 - u0, 0.008, 0.021), mat, 0.0008)
        n = int((u1 - u0) / 0.01)
        for i in range(n):
            u = u0 + 0.005 + i * 0.01
            self.box(f"{name}Tooth{i}", (u, v + 0.0105, 0), (0.0052, 0.005, 0.0158), mat, 0.0004)

    def handguard(self, u0, u1, r, mat, v=0.0, slots=True):
        self.tube("Handguard", u0, u1, r, mat, v=v, segs=8, bevel=0.0012)
        if slots:
            # M-LOK style slots on the 45° faces, as dark inset plates.
            for side in (-1, 1):
                for i in range(int((u1 - u0 - 0.04) / 0.045)):
                    u = u0 + 0.035 + i * 0.045
                    a = math.radians(-45) if side < 0 else math.radians(225)
                    vv, ww = v + r * 0.93 * math.sin(a), r * 0.93 * math.cos(a)
                    self.box(f"Slot{side}_{i}", (u, vv, ww), (0.032, 0.004, 0.008), "rubber", 0.0005)


def build_rifle(gid: str, cfg: dict) -> None:
    reset()
    g = Gun(gid)
    furn = cfg["furniture"]
    rl = cfg["receiver"]           # receiver length
    hg = cfg["handguard"]          # handguard length
    bl = cfg["barrel_extra"]       # barrel beyond handguard
    up_v = 0.055                   # bore line height above grip origin
    rear = -0.07                   # receiver rear u
    front = rear + rl
    # Upper receiver (side profile) with ejection port cover and forward assist.
    g.profile("Upper", [(rear, up_v - 0.018), (front, up_v - 0.018), (front, up_v + 0.02), (rear + 0.02, up_v + 0.02),
                        (rear, up_v + 0.012)], -0.0135, 0.0135, "metal")
    g.box("PortCover", (rear + rl * 0.45, up_v - 0.002, 0.0145), (0.06, 0.018, 0.002), "metal_worn", 0.0004)
    g.vtube("ForwardAssist", (rear + 0.03, up_v + 0.006, 0.017), 0.006, 0.012, "metal_worn")
    g.box("ChargingHandle", (rear - 0.006, up_v + 0.016, 0), (0.014, 0.008, 0.042), "metal", 0.001)
    g.rail("TopRail", rear + 0.005, front + hg - 0.01, up_v + 0.02)
    # Lower receiver with magazine well and trigger guard.
    lo = up_v - 0.018
    g.profile("Lower", [(rear, lo), (front - 0.01, lo), (front - 0.01, lo - 0.03), (front - 0.075, lo - 0.045),
                        (front - 0.08, lo - 0.03), (rear + 0.05, lo - 0.03), (rear + 0.02, lo - 0.022), (rear, lo - 0.01)],
              -0.0125, 0.0125, "metal")
    g.profile("Magwell", [(front - 0.075, lo - 0.03), (front - 0.012, lo - 0.03), (front - 0.016, lo - 0.07),
                          (front - 0.071, lo - 0.07)], -0.015, 0.015, "metal")
    g.profile("TriggerGuard", [(0.005, lo - 0.03), (0.07, lo - 0.03), (0.07, lo - 0.048), (0.012, lo - 0.05),
                               (0.012, lo - 0.045), (0.064, lo - 0.043), (0.064, lo - 0.034), (0.005, lo - 0.034)],
              -0.004, 0.004, "metal", 0.0006)
    g.profile("Trigger", [(0.03, lo - 0.03), (0.036, lo - 0.03), (0.04, lo - 0.042), (0.033, lo - 0.044)],
              -0.0025, 0.0025, "steel", 0.0004)
    g.box("Selector", (0.0, lo - 0.008, -0.014), (0.016, 0.005, 0.003), "metal_worn", 0.0004, rot_u=-25)
    g.vtube("MagRelease", (front - 0.08, lo - 0.02, -0.014), 0.004, 0.005, "metal_worn")
    # Pistol grip with finger grooves.
    g.profile("Grip", [(-0.012, lo - 0.028), (0.016, lo - 0.028), (0.002, lo - 0.06), (-0.004, lo - 0.075),
                       (-0.012, lo - 0.09), (-0.03, lo - 0.118), (-0.05, lo - 0.112), (-0.042, lo - 0.08),
                       (-0.03, lo - 0.05)], -0.0145, 0.0145, furn, 0.003)
    # Handguard, barrel, gas block, muzzle device.
    g.handguard(front, front + hg, 0.022, furn if cfg.get("hg_furn") else "metal", v=up_v - 0.002)
    g.tube("Barrel", front, front + hg + bl, 0.0085, "metal", v=up_v - 0.002, segs=18)
    g.tube("GasBlock", front + hg + 0.005, front + hg + 0.025, 0.012, "metal", v=up_v - 0.002, segs=18)
    mz0 = front + hg + bl
    g.tube("Muzzle", mz0, mz0 + cfg["muzzle_len"], 0.0115, "metal", v=up_v - 0.002, segs=18)
    for i in range(3):
        g.box(f"MuzzlePort{i}", (mz0 + 0.012 + i * 0.012, up_v + 0.008, 0), (0.005, 0.004, 0.016), "rubber", 0.0003)
    g.empty("Muzzle", mz0 + cfg["muzzle_len"] + 0.005, up_v - 0.002)
    # Buffer tube and stock.
    g.tube("BufferTube", rear - cfg["stock_len"], rear, 0.0145, "metal", v=up_v - 0.006, segs=18)
    sb = rear - cfg["stock_len"]
    g.profile("Stock", [(sb - 0.01, up_v + 0.02), (sb + 0.13, up_v + 0.012), (sb + 0.15, up_v - 0.012),
                        (sb + 0.12, up_v - 0.03), (sb + 0.05, up_v - 0.05), (sb - 0.01, up_v - 0.09),
                        (sb - 0.022, up_v - 0.09), (sb - 0.022, up_v + 0.02)], -0.02, 0.02, furn, 0.004)
    g.box("ButtPad", (sb - 0.026, up_v - 0.035, 0), (0.01, 0.112, 0.042), "rubber", 0.003)
    g.vtube("SlingSwivel", (sb + 0.02, up_v - 0.06, 0.0), 0.005, 0.044, "metal_worn")
    # Sights / optics. Sight empty = eye line at the rear of the sight.
    if cfg["optic"] == "reddot":
        ov = up_v + 0.038
        g.box("OpticMount", (rear + 0.07, up_v + 0.03, 0), (0.05, 0.012, 0.024), "metal", 0.0012)
        g.tube("OpticBody", rear + 0.05, rear + 0.11, 0.018, "metal", v=ov + 0.012, segs=24, cap=False)
        g.tube("OpticLens", rear + 0.104, rear + 0.106, 0.0155, "glass", v=ov + 0.012, segs=24)
        g.vtube("OpticTurret", (rear + 0.08, ov + 0.034, 0), 0.007, 0.012, "metal", axis="v")
        g.vtube("OpticKnob", (rear + 0.08, ov + 0.012, -0.021), 0.007, 0.01, "metal")
        g.empty("Sight", rear + 0.04, ov + 0.012)
        # Folding backup front sight.
        g.box("FrontSightBase", (front + hg - 0.02, up_v + 0.03, 0), (0.02, 0.012, 0.018), "metal", 0.001)
    else:  # scope
        sv = up_v + 0.055
        g.box("ScopeRingA", (rear + 0.05, up_v + 0.035, 0), (0.016, 0.03, 0.03), "metal", 0.002)
        g.box("ScopeRingB", (rear + 0.17, up_v + 0.035, 0), (0.016, 0.03, 0.03), "metal", 0.002)
        g.tube("ScopeTube", rear + 0.0, rear + 0.24, 0.015, "metal", v=sv, segs=24)
        g.tube("ScopeEye", rear - 0.05, rear + 0.0, 0.019, "metal", v=sv, segs=24, r1=0.015)
        g.tube("ScopeObj", rear + 0.24, rear + 0.31, 0.015, "metal", v=sv, segs=24, r1=0.024)
        g.tube("ScopeLens", rear + 0.308, rear + 0.31, 0.022, "glass", v=sv, segs=24)
        g.vtube("TurretTop", (rear + 0.11, sv + 0.022, 0), 0.011, 0.016, "metal", axis="v")
        g.vtube("TurretSide", (rear + 0.11, sv, -0.022), 0.011, 0.016, "metal")
        g.empty("Sight", rear - 0.05, sv)
        g.box("Bipod", (front + hg - 0.04, -0.018, 0), (0.03, 0.016, 0.03), "metal", 0.002)
    # Magazine: curved box magazine with ribs.
    mu0, mu1 = front - 0.073, front - 0.014
    mag_len = cfg["mag_len"]
    pts_front, pts_back = [], []
    for i in range(9):
        t = i / 8
        curve = cfg["mag_curve"] * t * t
        v = lo - 0.035 - mag_len * t
        pts_back.append((mu0 + curve, v))
        pts_front.append((mu1 + curve + 0.004 * t, v))
    g.profile("Magazine", pts_back + list(reversed(pts_front)), -0.012, 0.012, cfg.get("mag_mat", "polymer"), 0.0015,
              mag=True)
    for i in range(4):
        t = 0.2 + i * 0.18
        curve = cfg["mag_curve"] * t * t
        v = lo - 0.035 - mag_len * t
        g.box(f"MagRib{i}", ((mu0 + mu1) / 2 + curve, v, 0), (0.05, 0.003, 0.0255), "polymer", 0.0006, mag=True)
    tcurve = cfg["mag_curve"]
    g.box("MagBase", ((mu0 + mu1) / 2 + tcurve + 0.002, lo - 0.035 - mag_len - 0.004, 0), (0.07, 0.008, 0.028),
          "polymer", 0.0015, mag=True)
    g.empty("MagSocket", (mu0 + mu1) / 2, lo - 0.035)
    g.empty("Grip", 0.0, 0.0)
    g.empty("Support", front + hg * 0.45, up_v - 0.024)

    # Magazines are exported relative to their socket, so they can be attached anywhere.
    sock = g.empties["MagSocket"].location.copy()
    for ob in g.mag_parts:
        ob.data.transform(Matrix.Translation(-sock))
    os.makedirs(OUT, exist_ok=True)
    export_glb(os.path.join(OUT, f"{gid}_mag.glb"), g.mag_parts, animations=False)
    for ob in g.mag_parts:
        ob.data.transform(Matrix.Translation(sock))
    export_glb(os.path.join(OUT, f"{gid}.glb"), g.parts + list(g.empties.values()), animations=False)
    tris = sum(len(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.loop_triangles) if False else 0
               for o in g.parts)
    print(f"built {gid}: {len(g.parts)} parts, {tris}")


WEAPONS = {
    "ar_k7": dict(furniture="polymer", receiver=0.2, handguard=0.3, barrel_extra=0.06, muzzle_len=0.055,
                  stock_len=0.17, optic="reddot", mag_len=0.165, mag_curve=0.035),
    "cx11": dict(furniture="polymer_tan", receiver=0.2, handguard=0.2, barrel_extra=0.03, muzzle_len=0.05,
                 stock_len=0.14, optic="reddot", mag_len=0.165, mag_curve=0.035, hg_furn=True, mag_mat="polymer_tan"),
    "dmr30": dict(furniture="polymer_od", receiver=0.23, handguard=0.36, barrel_extra=0.12, muzzle_len=0.065,
                  stock_len=0.19, optic="scope", mag_len=0.11, mag_curve=0.006),
}

if __name__ == "__main__":
    for gid, cfg in WEAPONS.items():
        build_rifle(gid, cfg)
