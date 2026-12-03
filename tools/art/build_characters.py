"""Builds the NPC characters and the first-person arms from CC0 sources (see docs/ASSET_LICENSES.md):

- Body and skeleton: Quaternius "Universal Base Characters" (superhero male, realistic textures).
- Animations: Quaternius "Universal Animation Library" (glTF for Godot), retargeted offline (retarget.py).
- Uniforms, gear, rifle-hold poses, reloads and the first-person arms are generated here.

Usage (Python with `bpy` and Pillow):
    python tools/art/build_characters.py <sources_dir> <polyhaven_dir> [all|viewmodel|horizon|dorrak|civilian]
sources_dir holds: q-basechars-*.glb (shooter-asset-library) and AnimationLibrary_Godot_Standard.gltf/.bin.
Outputs in assets/characters/: soldier_horizon.glb, soldier_dorrak.glb, civilian.glb, viewmodel_horizon.glb
(the third argument rebuilds only that output).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Quaternion, Vector  # noqa: E402
from PIL import Image  # noqa: E402

from fit_character_clothing import fit_clothing
import retarget  # noqa: E402
from bpy_common import export_glb, image_from_array, import_gltf, reset  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters")
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/dl/charsrc")
PH = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/ph")
rng = np.random.default_rng(7)

# Retargeted clips: (source action, exported name)
CLIPS = [
    ("Idle_Loop", "idle"), ("Walk_Loop", "walk"), ("Jog_Fwd_Loop", "run"), ("Sprint_Loop", "sprint"),
    ("Crouch_Idle_Loop", "crouch_idle"), ("Crouch_Fwd_Loop", "crouch_walk"), ("Death01", "death"),
    ("Hit_Chest", "hit_chest"), ("Hit_Head", "hit_head"), ("Interact", "interact"),
    ("Idle_Talking_Loop", "talk"), ("Fixing_Kneeling", "kneel_work"), ("Sitting_Idle_Loop", "sit"),
]
# Rifle variants built from retargeted clips: (base clip, name, pose)
RIFLE = [
    ("idle", "rifle_idle", "low"), ("walk", "rifle_walk", "low"), ("run", "rifle_run", "low"),
    ("sprint", "rifle_sprint", "sprint"), ("crouch_idle", "rifle_crouch_idle", "low"),
    ("crouch_walk", "rifle_crouch_walk", "low"), ("idle", "rifle_aim", "aim"),
    ("crouch_idle", "rifle_crouch_aim", "aim"), ("idle", "rifle_reload", "reload"),
    ("hit_chest", "rifle_hit", "low"),
]
WEAPONS = ["ar_k7", "cx11", "dmr30"]


# ---------------------------------------------------------------------------------------------
# Textures
# ---------------------------------------------------------------------------------------------
def noise(size: int, cells: int, seed: int) -> np.ndarray:
    r = np.random.default_rng(seed).random((cells, cells)).astype(np.float32)
    img = Image.fromarray((r * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def fbm(size: int, seed: int, base: int = 6, octaves: int = 4) -> np.ndarray:
    out = np.zeros((size, size), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += noise(size, base * 2 ** o, seed + o) * amp
        tot += amp
        amp *= 0.5
    return out / tot


def load_rgb(path: str, size: int) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255.0


def tiled(path: str, size: int, reps: int) -> np.ndarray:
    tile = load_rgb(path, size // reps)
    return np.tile(tile, (reps, reps, 1))


def camo(size: int, palette: list, seed: int, scale: int = 5) -> np.ndarray:
    """Layered blotch camouflage: each colour covers where its noise passes a threshold."""
    img = np.ones((size, size, 3), np.float32) * np.array(palette[0])
    for i, (col, thr) in enumerate(palette[1:]):
        n = fbm(size, seed + 11 * i, scale, 4)
        mask = np.clip((n - thr) * 18.0, 0, 1)[..., None]
        img = img * (1 - mask) + np.array(col) * mask
    return img


def fabric_maps(name: str, base_rgb: np.ndarray, size: int = 2048, rough=0.85):
    """Albedo modulated by a linen weave + grime; normal from the Poly Haven linen."""
    weave_d = tiled(os.path.join(PH, "textures/rough_linen/rough_linen_diff_2k.jpg"), size, 8)
    weave_n = tiled(os.path.join(PH, "textures/rough_linen/rough_linen_nor_gl_2k.jpg"), size, 8)
    lum = weave_d.mean(axis=2, keepdims=True)
    grime = fbm(size, hash(name) % 1000, 4, 4)[..., None]
    alb = base_rgb * (0.78 + 0.45 * (lum - lum.mean())) * (0.88 + 0.2 * grime)
    alb = np.clip(alb, 0, 1)
    a = np.concatenate([alb, np.ones((size, size, 1), np.float32)], axis=2)
    n = np.concatenate([weave_n, np.ones((size, size, 1), np.float32)], axis=2)
    return image_from_array(name + "_albedo", a), image_from_array(name + "_normal", n, True)


def lin(c):
    """sRGB colour (as picked by eye) -> linear, which is what Blender material inputs expect."""
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c[:3]) + tuple(c[3:])


def material(name: str, albedo=None, normal=None, color=(0.5, 0.5, 0.5, 1), rough=0.85, metal=0.0):
    color = lin(color)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if albedo:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = albedo
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if normal:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = normal
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.8
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m


# ---------------------------------------------------------------------------------------------
# Geometry helpers
# ---------------------------------------------------------------------------------------------
HEAD = {"Head", "neck_01"}
HAND_PREFIX = ("hand_", "index_", "middle_", "ring_", "pinky_", "thumb_")
FOOT = {"foot_l", "foot_r", "ball_l", "ball_r", "ball_leaf_l", "ball_leaf_r"}
UPPER = {"spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r",
         "lowerarm_l", "lowerarm_r"}
LOWER = {"pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"}


def dominant_groups(ob) -> list:
    names = {g.index: g.name for g in ob.vertex_groups}
    out = []
    for v in ob.data.vertices:
        best, bw = None, -1.0
        for g in v.groups:
            if g.weight > bw:
                best, bw = names[g.group], g.weight
        out.append(best)
    return out


def shell(body, name: str, keep, offset: float, mat, solid=0.004, smooth=0):
    """Copies the body, keeps vertices where keep(index, group, co) is true and pushes them out."""
    ob = body.copy()
    ob.data = body.data.copy()
    ob.name = name
    bpy.context.scene.collection.objects.link(ob)
    dom = dominant_groups(ob)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    bm.normal_update()
    kill = [v for v in bm.verts if not keep(v.index, dom[v.index], v.co)]
    for v in bm.verts:
        v.co = v.co + v.normal * offset
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    if solid > 0:
        s = ob.modifiers.new("Solidify", "SOLIDIFY")
        s.thickness = solid
        s.offset = -1.0
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
    if smooth > 0:  # cloth hides the body's muscle definition
        sm = ob.modifiers.new("Smooth", "SMOOTH")
        sm.factor = 0.9
        sm.iterations = smooth
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
    return ob


def rigid(name: str, bm, mat, arm, bone: str, bevel=0.004):
    """Mesh bound 100 % to one bone."""
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    if bevel:
        b = ob.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = 2
        b.limit_method = "ANGLE"
        b.harden_normals = True
    g = ob.vertex_groups.new(name=bone)
    g.add(list(range(len(me.vertices))), 1.0, "REPLACE")
    ob.parent = arm
    m = ob.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    return ob


def bm_box(bm, c, size, rot: Matrix = None):
    geom = bmesh.ops.create_cube(bm, size=1.0)
    for v in geom["verts"]:
        co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if rot:
            co = rot @ co
        v.co = co + Vector(c)
    return geom


def body_bounds(body, zmin, zmax):
    pts = [body.matrix_world @ v.co for v in body.data.vertices if zmin <= (body.matrix_world @ v.co).z <= zmax]
    xs, ys = [p.x for p in pts], [p.y for p in pts]
    return min(xs), max(xs), min(ys), max(ys)


# ---------------------------------------------------------------------------------------------
# Rifle hold (IK) and baking
# ---------------------------------------------------------------------------------------------
def add_bone(arm, name: str, head: Vector, tail: Vector, parent: str, roll_up=Vector((0, 0, 1))) -> None:
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones.new(name)
    eb.head, eb.tail = head, tail
    eb.align_roll(roll_up)
    eb.parent = arm.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")


def frame_from(fwd: Vector, up: Vector) -> Matrix:
    """Rotation whose local -Y is fwd and +Z is up (matches gun space)."""
    y = -fwd.normalized()
    x = y.cross(up).normalized()
    z = x.cross(y).normalized()
    return Matrix((x, y, z)).transposed()


def hand_frame(arm, bone: str, fingers: Vector, palm: Vector) -> Matrix:
    """World rotation for a hand bone so its fingers point along [fingers] and palm faces [palm]."""
    rest = (arm.matrix_world @ arm.data.bones[bone].matrix_local).to_3x3()
    local_palm = rest.inverted() @ Vector((0, 0, -1))  # T-pose palms face down
    local_y = Vector((0, 1, 0))
    # Orthonormal frames in local and world, then map one onto the other.
    lp = (local_palm - local_y * local_palm.dot(local_y)).normalized()
    lf = Matrix((local_y, lp, local_y.cross(lp))).transposed()
    f = fingers.normalized()
    p = (palm - f * palm.dot(f)).normalized()
    wf = Matrix((f, p, f.cross(p))).transposed()
    return (wf @ lf.inverted()).to_4x4()


def bake_constraints(arm, src_action, new_name: str, frames: range, setup, teardown):
    """Evaluates the armature with temporary constraints on each frame and keys the result."""
    retarget.assign_action(arm, src_action)
    setup()
    mats = []
    for f in frames:
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        mats.append({pb.name: pb.matrix.copy() for pb in arm.pose.bones})
    teardown()
    new = bpy.data.actions.new(new_name)
    new.use_fake_user = True
    retarget.assign_action(arm, new)
    for i, pose in enumerate(mats):
        retarget.write_pose(arm, pose, i)
    return new


def curl_fingers(arm, action, amount: dict) -> None:
    """Adds a constant curl to finger bones on every key of [action] (local X rotation)."""
    retarget.assign_action(arm, action)
    start, end = (int(x) for x in action.frame_range)
    for f in range(start, end + 1):
        bpy.context.scene.frame_set(f)
        for bname, ang in amount.items():
            pb = arm.pose.bones.get(bname)
            if pb is None:
                continue
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(CURL_AXIS[bname], math.radians(ang))
            pb.keyframe_insert("rotation_quaternion", frame=f, group=bname)


CURL_AXIS = {}


def detect_curl_axes(arm) -> None:
    """Finds, per finger bone, the local axis that bends it towards the palm."""
    for pb in arm.pose.bones:
        n = pb.name
        if not n.startswith(("index_", "middle_", "ring_", "pinky_", "thumb_")) or "leaf" in n:
            continue
        side = n[-1]
        hand = arm.data.bones["hand_" + side]
        palm = (arm.matrix_world.to_3x3() @ hand.matrix_local.to_3x3()) @ \
            ((hand.matrix_local.to_3x3()).inverted() @ Vector((0, 0, -1)))
        bone = arm.data.bones[n]
        rest = bone.matrix_local.to_3x3()
        tail = bone.tail_local - bone.head_local
        best, bd = None, -9
        for ax in (Vector((1, 0, 0)), Vector((-1, 0, 0)), Vector((0, 0, 1)), Vector((0, 0, -1))):
            rot = rest @ Matrix.Rotation(math.radians(40), 3, ax) @ rest.inverted()
            d = (rot @ tail - tail).dot(palm)
            if d > bd:
                best, bd = ax, d
        CURL_AXIS[n] = best


# ---------------------------------------------------------------------------------------------
# Main build
# ---------------------------------------------------------------------------------------------
def load_base():
    reset()
    objs = import_gltf(os.path.join(SRC, "q-basechars-superhero-male-fullbody.glb"))
    for o in list(objs):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    arm.name = "Rig"
    body = bpy.data.objects["SuperHero_Male"]
    body.name = "Body"
    return arm, body


def retarget_all(arm) -> dict:
    src_objs = import_gltf(os.path.join(SRC, "AnimationLibrary_Godot_Standard.gltf"))
    src = next(o for o in src_objs if o.type == "ARMATURE")
    out = {}
    for s, n in CLIPS:
        out[n] = retarget.retarget(src, arm, bpy.data.actions[s], n)
    for o in src_objs:
        bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        if a.name not in out:
            bpy.data.actions.remove(a)
    return out


GUN = {}  # weapon id -> dict of empties (gun space, metres) read from the weapon glb


def load_guns(arm) -> dict:
    """Imports the weapon models and binds them (and their magazines) to the weapon/magazine bones."""
    objs_by = {}
    for gid in WEAPONS:
        objs = import_gltf(os.path.join(ROOT, "assets", "weapons", f"{gid}.glb"))
        mag = import_gltf(os.path.join(ROOT, "assets", "weapons", f"{gid}_mag.glb"))
        empt = {o.name.split(".")[0]: o for o in objs if o.type == "EMPTY"}
        GUN[gid] = {k: v.matrix_world.translation.copy() for k, v in empt.items()}
        meshes = [o for o in objs if o.type == "MESH"]
        objs_by[gid] = (meshes, mag, [o for o in objs if o.type == "EMPTY"])
    return objs_by


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        for m in list(o.modifiers):
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def parent_to_bone(ob, arm, bone: str) -> None:
    """Keeps the object's current world transform relative to the bone's rest pose."""
    mw = ob.matrix_world.copy()
    b = arm.data.bones[bone]
    tail = arm.matrix_world @ b.matrix_local @ Matrix.Translation(Vector((0, b.length, 0)))
    ob.parent = arm
    ob.parent_type = "BONE"
    ob.parent_bone = bone
    ob.matrix_parent_inverse = Matrix()
    ob.matrix_basis = tail.inverted() @ mw


POSES = {
    # grip position (world, rest scale) and gun direction for each hold.
    "low": dict(grip=Vector((-0.12, -0.27, 1.06)), pitch=30, yaw=24, roll=-8),
    "sprint": dict(grip=Vector((-0.08, -0.22, 1.12)), pitch=40, yaw=55, roll=-25),
    "aim": dict(grip=Vector((-0.1, -0.33, 1.43)), pitch=0, yaw=2, roll=0),
    "reload": dict(grip=Vector((-0.08, -0.3, 1.18)), pitch=12, yaw=30, roll=-35),
}


def gun_world(pose: str) -> Matrix:
    p = POSES[pose]
    fwd = Vector((0, -1, 0))
    rot = (Matrix.Rotation(math.radians(p["yaw"]), 3, "Z") @ Matrix.Rotation(math.radians(p["pitch"]), 3, "X"))
    rot = rot @ Matrix.Rotation(math.radians(p["roll"]), 3, "Y")
    return Matrix.Translation(p["grip"]) @ rot.to_4x4()


def setup_rig_bones(arm, gid: str) -> None:
    """weapon bone at the grip (gun space frame at rest), magazine bone at the magazine socket."""
    g0 = Vector((0, 0, 0))
    add_bone(arm, "weapon", g0, g0 + Vector((0, -0.1, 0)), "root")
    sock = GUN[gid]["MagSocket"]
    add_bone(arm, "magazine", sock, sock + Vector((0, 0, -0.06)), "root")


def build_rifle_clips(arm, clips: dict, gid: str) -> dict:
    g = GUN[gid]
    sup = g["Support"]
    sock = g["MagSocket"]
    spine = arm.pose.bones["spine_03"]
    made = {}
    for base, name, pose in RIFLE:
        act = clips[base]
        start, end = (int(x) for x in act.frame_range)
        if pose == "reload":
            end = start + 75  # 2.5 s at 30 fps
        frames = range(start, end + 1)
        empties = []

        def E(n, parent=None, mw=None):
            e = bpy.data.objects.new(n, None)
            bpy.context.scene.collection.objects.link(e)
            if parent is not None:
                e.parent = arm
                e.parent_type = "BONE"
                e.parent_bone = parent
            if mw is not None:
                e.matrix_world = mw
            empties.append(e)
            return e

        def setup():
            bpy.context.scene.frame_set(start)
            gw = gun_world(pose)
            anchor = E("GunAnchor", "spine_03", gw)
            gr = gw.to_3x3()
            fwd, up, right = gr @ Vector((0, -1, 0)), gr @ Vector((0, 0, 1)), gr @ Vector((-1, 0, 0))
            # Right hand on the grip: knuckles forward-down, palm facing the gun's left side.
            rh = hand_frame(arm, "hand_r", fwd * 0.75 - up * 0.65, -right)
            rpos = gw @ Vector((0, 0, 0)) - (rh.to_3x3() @ Vector((0, 0.045, 0))) + right * 0.02 - up * 0.035
            rt = E("RT", None, Matrix.Translation(rpos) @ rh)
            rt.parent = anchor
            rt.matrix_parent_inverse = anchor.matrix_world.inverted()
            lh = hand_frame(arm, "hand_l", fwd * 0.55 + right * 0.6 + up * 0.25, up * 0.6 + right * 0.8)
            lpos = gw @ sup - (lh.to_3x3() @ Vector((0, 0.05, 0))) - right * 0.035 - up * 0.03
            lt = E("LT", None, Matrix.Translation(lpos) @ lh)
            lt.parent = anchor
            lt.matrix_parent_inverse = anchor.matrix_world.inverted()
            mrest = arm.data.bones["magazine"].matrix_local.to_3x3().to_4x4()
            mg = E("MG", None, gw @ Matrix.Translation(sock) @ mrest)
            mg.parent = anchor
            mg.matrix_parent_inverse = anchor.matrix_world.inverted()
            pr = E("PoleR", "spine_03", Matrix.Translation(Vector((-0.55, 0.15, 0.95))))
            pl = E("PoleL", "spine_03", Matrix.Translation(Vector((0.45, -0.1, 0.9))))
            if pose == "reload":
                _key_reload(anchor, lt, mg, gw, start)
            for side, tgt, pole in (("r", rt, pr), ("l", lt, pl)):
                c = arm.pose.bones[f"lowerarm_{side}"].constraints.new("IK")
                c.target, c.pole_target, c.chain_count = tgt, pole, 2
                c.pole_angle = math.radians(-90)
                c2 = arm.pose.bones[f"hand_{side}"].constraints.new("COPY_ROTATION")
                c2.target = tgt
            wrest = arm.data.bones["weapon"].matrix_local.to_3x3().to_4x4()
            wb = E("WB", None, gw @ wrest)
            wb.parent = anchor
            wb.matrix_parent_inverse = anchor.matrix_world.inverted()
            c = arm.pose.bones["weapon"].constraints.new("COPY_TRANSFORMS")
            c.target = wb
            c = arm.pose.bones["magazine"].constraints.new("COPY_TRANSFORMS")
            c.target = mg
            if pose == "aim":
                c = arm.pose.bones["Head"].constraints.new("DAMPED_TRACK")
                c.target = E("LookAt", None, gw @ Matrix.Translation(Vector((0, -3, 0.1))))
                c.track_axis = "TRACK_Y"
                c.influence = 0.35

        def teardown():
            for pb in arm.pose.bones:
                for c in list(pb.constraints):
                    pb.constraints.remove(c)
            for e in empties:
                bpy.data.objects.remove(e)

        made[name] = bake_constraints(arm, act, name, frames, setup, teardown)
        curl_fingers(arm, made[name], GRIP_CURL)
    return made


GRIP_CURL = {}
for s in ("l", "r"):
    for f in ("index", "middle", "ring", "pinky"):
        GRIP_CURL.update({f"{f}_01_{s}": 45, f"{f}_02_{s}": 55, f"{f}_03_{s}": 35})
    GRIP_CURL.update({f"thumb_02_{s}": 20, f"thumb_03_{s}": 25})


def _key_reload(anchor, lt, mg, gw, start) -> None:
    """Magazine change: support hand drops to the magazine, pulls it out, fetches a new one."""
    sock = mg.matrix_world.copy()
    base_rot = anchor.rotation_euler.copy()
    lt_rest = lt.matrix_world.copy()
    mag_hand = sock @ Matrix.Translation(Vector((0, 0, -0.06))) @ Matrix.Rotation(math.radians(90), 4, "Y")
    pouch = Matrix.Translation(Vector((0.05, -0.2, 0.95))) @ mag_hand.to_3x3().to_4x4()
    keys = [  # (frame offset, left hand target, magazine target, anchor roll)
        (0, lt_rest, sock, 0), (10, mag_hand, sock, 10), (20, mag_hand.copy(), None, 15),
        (32, pouch, None, 15), (42, pouch, None, 15), (55, mag_hand, None, 10), (62, mag_hand, sock, 8),
        (68, lt_rest, sock, 0), (75, lt_rest, sock, 0),
    ]
    for fo, lh, mag, roll in keys:
        f = start + fo
        lt.matrix_world = lh
        lt.keyframe_insert("location", frame=f)
        lt.keyframe_insert("rotation_euler", frame=f)
        if mag is None:  # magazine follows the hand
            mg.matrix_world = lh @ Matrix.Translation(Vector((0, 0.06, 0.02)))
        else:
            mg.matrix_world = mag
        mg.keyframe_insert("location", frame=f)
        mg.keyframe_insert("rotation_euler", frame=f)
        anchor.rotation_euler = base_rot.copy()
        anchor.rotation_euler.y = base_rot.y + math.radians(-roll)
        anchor.keyframe_insert("rotation_euler", frame=f)


def dress(arm, body, faction: str) -> list:
    """Builds clothes and gear. Returns the new mesh objects."""
    dom = None
    pal = {
        "horizon": dict(top=[(0.47, 0.41, 0.31), ((0.34, 0.33, 0.24), 0.5), ((0.55, 0.48, 0.36), 0.56),
                             ((0.25, 0.22, 0.17), 0.62)],
                        bottom=None, vest=(0.4, 0.34, 0.25), helmet=True, gloves=(0.18, 0.16, 0.13)),
        "dorrak": dict(top=[(0.25, 0.27, 0.19)], bottom=[(0.33, 0.31, 0.22), ((0.22, 0.24, 0.16), 0.5),
                                                          ((0.15, 0.14, 0.1), 0.6)],
                       vest=(0.24, 0.25, 0.18), helmet=False, gloves=None),
        "civilian": dict(top=[(0.62, 0.6, 0.55)], bottom=[(0.25, 0.27, 0.33)], vest=None, helmet=False,
                         gloves=None),
    }[faction]
    out = []
    top_rgb = camo(2048, pal["top"], 3) if len(pal["top"]) > 1 else np.ones((2048, 2048, 3)) * pal["top"][0]
    bot_pal = pal["bottom"] or pal["top"]
    bot_rgb = camo(2048, bot_pal, 5) if len(bot_pal) > 1 else np.ones((2048, 2048, 3)) * bot_pal[0]
    ta, tn = fabric_maps(f"{faction}_top", top_rgb)
    ba, bn = fabric_maps(f"{faction}_bottom", bot_rgb)
    mtop = material(f"{faction}_top", ta, tn, rough=0.9)
    mbot = material(f"{faction}_bottom", ba, bn, rough=0.9)
    world = body.matrix_world

    def z(co):
        return (world @ co).z

    out.append(shell(body, "Shirt", lambda i, g, co: g in UPPER or (g == "neck_01" and z(co) < 1.5), 0.016, mtop, 0.004, 4))
    # Trousers are tucked into the boots: the boot shaft sits outside the cuff and overlaps it by
    # ~12 cm, so smoothing the open edges can never leave a gap at the ankle.
    out.append(shell(body, "Trousers", lambda i, g, co: g in LOWER and z(co) > 0.2, 0.016, mbot, 0.004, 4))
    boots = material(f"{faction}_boots", color=(0.12, 0.1, 0.08, 1) if faction != "horizon" else (0.36, 0.29, 0.2, 1),
                     rough=0.7)
    out.append(shell(body, "Boots", lambda i, g, co: g in FOOT or (g in {"calf_l", "calf_r"} and z(co) <= 0.32),
                     0.026, boots, 0.012, 3))
    if pal["gloves"]:
        gm = material(f"{faction}_gloves", color=(*pal["gloves"], 1), rough=0.8)
        out.append(shell(body, "Gloves", lambda i, g, co: g.startswith(HAND_PREFIX), 0.004, gm, 0.0))
    # Belt
    x0, x1, y0, y1 = body_bounds(body, 0.98, 1.0)
    bm = bmesh.new()
    seg = 24
    for i in range(seg):
        pass
    bmesh.ops.create_cone(bm, cap_ends=False, segments=seg, radius1=1.0, radius2=1.0, depth=0.045)
    for v in bm.verts:
        v.co = Vector(((x0 + x1) / 2 + v.co.x * ((x1 - x0) / 2 + 0.03), (y0 + y1) / 2 + v.co.y * ((y1 - y0) / 2 + 0.03),
                       0.99 + v.co.z))
    belt = material(f"{faction}_belt", color=(0.16, 0.14, 0.1, 1), rough=0.75)
    out.append(rigid("Belt", bm, belt, arm, "pelvis", 0.003))
    if pal["vest"]:
        vm = material(f"{faction}_vest", *fabric_maps(f"{faction}_vest",
                                                     np.ones((1024, 1024, 3)) * pal["vest"], 1024), rough=0.85)
        vest = shell(body, "Vest",
                     lambda i, g, co: g in {"spine_02", "spine_03", "spine_01"} and 1.08 < z(co) < 1.43
                     and abs((world @ co).x) < 0.19, 0.04 if faction == "horizon" else 0.028, vm, 0.012)
        out.append(vest)
        # Pouches on the front, a radio on the back.
        bx0, bx1, by0, by1 = body_bounds(body, 1.1, 1.2)
        bm = bmesh.new()
        front = by0 - 0.06
        for i, x in enumerate((-0.1, -0.035, 0.035, 0.1)):
            bm_box(bm, (x, front - 0.02, 1.15), (0.058, 0.04, 0.11))
            bm_box(bm, (x, front - 0.022, 1.205), (0.062, 0.044, 0.02))
        out.append(rigid("Pouches", bm, vm, arm, "spine_02", 0.006))
        bm = bmesh.new()
        if faction == "horizon":
            bm_box(bm, (0, by1 + 0.11, 1.28), (0.3, 0.14, 0.36))
            bm_box(bm, (0, by1 + 0.19, 1.2), (0.24, 0.04, 0.16))
            bm_box(bm, (0.1, by1 + 0.06, 1.42), (0.06, 0.04, 0.12))
        else:
            bm_box(bm, (0.08, by1 + 0.07, 1.2), (0.1, 0.06, 0.16))
        out.append(rigid("Pack", bm, vm, arm, "spine_03", 0.012))
    if pal["helmet"]:
        hb = arm.data.bones["Head"]
        c = arm.matrix_world @ hb.head_local
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1.0)
        cut = [v for v in bm.verts if v.co.z < -0.05 - 0.25 * max(0.0, -v.co.y)]
        bmesh.ops.delete(bm, geom=cut, context="VERTS")
        for v in bm.verts:
            v.co = Vector((v.co.x * 0.128, v.co.y * 0.142, v.co.z * 0.125)) + c + Vector((0, 0.008, 0.115))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.01)
        hm = material(f"{faction}_helmet", *fabric_maps(f"{faction}_helmet",
                                                       camo(1024, pal["top"], 9, 4), 1024), rough=0.8)
        out.append(rigid("Helmet", bm, hm, arm, "Head", 0.0))
        bm = bmesh.new()
        bm_box(bm, c + Vector((0, -0.135, 0.17)), (0.045, 0.012, 0.035))
        bm_box(bm, c + Vector((0.13, 0.0, 0.14)), (0.012, 0.08, 0.02))
        bm_box(bm, c + Vector((-0.13, 0.0, 0.14)), (0.012, 0.08, 0.02))
        out.append(rigid("HelmetParts", bm, material(f"{faction}_hw", color=(0.08, 0.08, 0.08, 1), rough=0.6), arm,
                         "Head", 0.003))
    elif faction == "dorrak":
        hb = arm.data.bones["Head"]
        c = arm.matrix_world @ hb.head_local
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=1.0)
        cut = [v for v in bm.verts if v.co.z < 0.05]
        bmesh.ops.delete(bm, geom=cut, context="VERTS")
        for v in bm.verts:
            v.co = Vector((v.co.x * 0.112, v.co.y * 0.122, v.co.z * 0.07)) + c + Vector((0, 0.01, 0.13))
        bm_box(bm, c + Vector((0, -0.14, 0.135)), (0.17, 0.07, 0.008))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
        out.append(rigid("Cap", bm, material("dorrak_cap", *fabric_maps("dorrak_cap", camo(1024, pal["bottom"], 4), 1024)),
                         arm, "Head", 0.0))
    hide_covered(body, bool(pal["gloves"]))
    return out


def hide_covered(body, gloves: bool) -> None:
    """Deletes the body faces that clothes cover entirely, so skin never pokes through."""
    world = body.matrix_world
    dom = dominant_groups(body)
    covered = set()
    for v in body.data.vertices:
        g = dom[v.index] or ""
        z = (world @ v.co).z
        if (g in UPPER or g in LOWER or g in FOOT or (g in {"calf_l", "calf_r"})) or (gloves and g.startswith(HAND_PREFIX)):
            covered.add(v.index)
        if g == "neck_01" and z < 1.48:
            covered.add(v.index)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    # Delete only faces whose vertices are all covered: border rows stay, hiding seams.
    kill = [f for f in bm.faces if all(v.index in covered for v in f.verts)]
    bmesh.ops.delete(bm, geom=kill, context="FACES_ONLY")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(body.data)
    bm.free()


HAIR_TINT = (0.22, 0.16, 0.11)


def add_hair(arm, files: list) -> list:
    out = []
    for f in files:
        objs = import_gltf(os.path.join(SRC, f))
        for o in objs:
            if o.type == "MESH" and not o.name.startswith("Icosphere"):
                mw = o.matrix_world.copy()
                o.parent = arm
                o.matrix_world = mw
                for m in list(o.modifiers):
                    o.modifiers.remove(m)
                o.vertex_groups.clear()
                g = o.vertex_groups.new(name="Head")
                g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
                mod = o.modifiers.new("Armature", "ARMATURE")
                mod.object = arm
                for mat in o.data.materials:
                    for n in mat.node_tree.nodes:
                        if n.type == "TEX_IMAGE" and n.image and "BaseColor" in n.image.name \
                                and not n.image.get("tinted"):
                            px = np.array(n.image.pixels[:], np.float32).reshape(-1, 4)
                            px[:, :3] *= np.array(HAIR_TINT, np.float32)
                            n.image.pixels.foreach_set(px.ravel())
                            n.image["tinted"] = True
                            n.image.pack()
                out.append(o)
            elif o.type != "MESH" or o.name.startswith("Icosphere"):
                bpy.data.objects.remove(o)
    return out


def build(faction: str, hair: list) -> None:
    arm, body = load_base()
    detect_curl_axes(arm)
    clips = retarget_all(arm)
    guns = load_guns(arm)
    gid = {"horizon": "ar_k7", "dorrak": "cx11", "civilian": "ar_k7"}[faction]
    setup_rig_bones(arm, gid)
    if faction != "civilian":
        build_rifle_clips(arm, clips, gid)
    gear = dress(arm, body, faction)
    gear += add_hair(arm, hair)
    keep = [arm, body] + gear + [o for o in bpy.data.objects if o.name in ("Eyes", "Eyebrows")]
    # Guns: bound to the weapon bone (all three, the game shows the equipped one).
    for w, (meshes, mag, empt) in guns.items():
        if faction == "civilian":
            for o in meshes + mag + empt:
                bpy.data.objects.remove(o)
            continue
        gun = join(meshes, f"Weapon_{w}")
        m = join(mag, f"Magazine_{w}")
        gun.matrix_world = Matrix()
        m.matrix_world = Matrix()
        bpy.context.view_layer.update()
        rest_w = arm.matrix_world @ arm.data.bones["weapon"].matrix_local
        gun.matrix_world = rest_w @ arm.data.bones["weapon"].matrix_local.inverted() @ Matrix()
        parent_to_bone(gun, arm, "weapon")
        mag_rest = arm.matrix_world @ arm.data.bones["magazine"].matrix_local
        m.matrix_world = Matrix.Translation(arm.data.bones["magazine"].head_local)  # mag mesh is socket-relative
        parent_to_bone(m, arm, "magazine")
        keep += [gun, m]
        for e in empt:
            bpy.data.objects.remove(e)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, {"horizon": "soldier_horizon", "dorrak": "soldier_dorrak",
                                  "civilian": "civilian"}[faction] + ".glb")
    export_glb(path, keep)
    fit_clothing(path)
    print("built", faction, len(bpy.data.actions), "actions")


# ---------------------------------------------------------------------------------------------
# First-person viewmodel: gloved arms in Horizon sleeves holding each rifle, sight on the eye line
# ---------------------------------------------------------------------------------------------
ARMS = {"clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"}


def eye_point(arm) -> Vector:
    hb = arm.data.bones["Head"]
    return arm.matrix_world @ (hb.head_local + Vector((0, -0.09, 0.075)))


def build_fp_clips(arm, clips: dict, gid: str, eye: Vector) -> None:
    """fp_idle_<gid> and fp_reload_<gid>: hands on the gun, whose sight sits on [eye] (fixed in rig space)."""
    g = GUN[gid]
    sup, sock, sight = g["Support"], g["MagSocket"], g["Sight"]
    gw = Matrix.Translation(eye - sight + Vector((0, 0, 0))) @ Matrix()
    for name, src, n in ((f"fp_idle_{gid}", "idle", 30), (f"fp_reload_{gid}", "idle", 75)):
        act = clips[src]
        start = int(act.frame_range[0])
        frames = range(start, start + n + 1)
        empties = []

        def E(nm, mw):
            e = bpy.data.objects.new(nm, None)
            bpy.context.scene.collection.objects.link(e)
            e.matrix_world = mw
            empties.append(e)
            return e

        def setup():
            bpy.context.scene.frame_set(start)
            # The clip only drives the hips/spine; pin them at rest so the arms are camera-locked.
            for pb in arm.pose.bones:
                if pb.name not in ARMS and not pb.name.startswith(HAND_PREFIX):
                    c = pb.constraints.new("COPY_TRANSFORMS")
                    c.target = arm
                    c.subtarget = pb.name
                    c.influence = 0.0
            anchor = E("GunAnchor", gw)
            gr = gw.to_3x3()
            fwd, up, right = gr @ Vector((0, -1, 0)), gr @ Vector((0, 0, 1)), gr @ Vector((-1, 0, 0))
            rh = hand_frame(arm, "hand_r", fwd * 0.75 - up * 0.65, -right)
            rpos = gw @ Vector((0, 0, 0)) - (rh.to_3x3() @ Vector((0, 0.045, 0))) + right * 0.02 - up * 0.035
            rt = E("RT", Matrix.Translation(rpos) @ rh)
            rt.parent = anchor
            rt.matrix_parent_inverse = anchor.matrix_world.inverted()
            lh = hand_frame(arm, "hand_l", fwd * 0.55 + right * 0.6 + up * 0.25, up * 0.6 + right * 0.8)
            lpos = gw @ sup - (lh.to_3x3() @ Vector((0, 0.05, 0))) - right * 0.035 - up * 0.03
            lt = E("LT", Matrix.Translation(lpos) @ lh)
            lt.parent = anchor
            lt.matrix_parent_inverse = anchor.matrix_world.inverted()
            mrest = arm.data.bones["magazine"].matrix_local.to_3x3().to_4x4()
            mg = E("MG", gw @ Matrix.Translation(sock) @ mrest)
            mg.parent = anchor
            mg.matrix_parent_inverse = anchor.matrix_world.inverted()
            # Elbows out and down, like a shouldered rifle
            pr = E("PoleR", Matrix.Translation(eye + Vector((-0.6, 0.1, -0.55))))
            pl = E("PoleL", Matrix.Translation(eye + Vector((0.55, -0.1, -0.6))))
            if name.startswith("fp_reload"):
                _key_reload(anchor, lt, mg, gw, start)
                # keep the left hand low and out of the way while it fetches a magazine
            for side, tgt, pole in (("r", rt, pr), ("l", lt, pl)):
                c = arm.pose.bones[f"lowerarm_{side}"].constraints.new("IK")
                c.target, c.pole_target, c.chain_count = tgt, pole, 2
                c.pole_angle = math.radians(-90)
                c2 = arm.pose.bones[f"hand_{side}"].constraints.new("COPY_ROTATION")
                c2.target = tgt
            wrest = arm.data.bones["weapon"].matrix_local.to_3x3().to_4x4()
            wb = E("WB", gw @ wrest)
            wb.parent = anchor
            wb.matrix_parent_inverse = anchor.matrix_world.inverted()
            c = arm.pose.bones["weapon"].constraints.new("COPY_TRANSFORMS")
            c.target = wb
            c = arm.pose.bones["magazine"].constraints.new("COPY_TRANSFORMS")
            c.target = mg

        def teardown():
            for pb in arm.pose.bones:
                for c in list(pb.constraints):
                    pb.constraints.remove(c)
            for e in empties:
                bpy.data.objects.remove(e)

        made = bake_constraints(arm, act, name, frames, setup, teardown)
        curl_fingers(arm, made, GRIP_CURL)


def build_viewmodel() -> None:
    arm, body = load_base()
    detect_curl_axes(arm)
    clips = retarget_all(arm)
    guns = load_guns(arm)
    setup_rig_bones(arm, "ar_k7")
    eye = eye_point(arm)
    for gid in WEAPONS:
        build_fp_clips(arm, clips, gid, eye)
    for a in list(bpy.data.actions):
        if not a.name.startswith("fp_"):
            bpy.data.actions.remove(a)
    gear = dress(arm, body, "horizon")
    keep = [arm]
    for o in gear:
        if o.name.split(".")[0] not in ("Shirt", "Gloves"):
            bpy.data.objects.remove(o)
            continue
        # Only the arms: drop every vertex whose main bone is not an arm, hand or finger bone.
        dom = dominant_groups(o)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        keep_bones = ARMS - {"clavicle_l", "clavicle_r"}  # shoulders sit at the camera: never drawn
        kill = [v for v in bm.verts if not ((dom[v.index] or "") in keep_bones or (dom[v.index] or "").startswith(HAND_PREFIX))]
        # keep a little of the shoulder so the sleeve does not end in the air
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        keep.append(o)
    for w, (meshes, mag, empt) in guns.items():
        gun = join(meshes, f"Weapon_{w}")
        m = join(mag, f"Magazine_{w}")
        gun.matrix_world = Matrix()
        m.matrix_world = Matrix()
        bpy.context.view_layer.update()
        parent_to_bone(gun, arm, "weapon")
        m.matrix_world = Matrix.Translation(arm.data.bones["magazine"].head_local)
        parent_to_bone(m, arm, "magazine")
        keep += [gun, m]
        for e in empt:
            nm = e.name.split(".")[0]
            if nm in ("Muzzle",):
                # one muzzle marker per gun, in rig space at the aiming pose
                me = bpy.data.objects.new(f"Muzzle_{w}", None)
                bpy.context.scene.collection.objects.link(me)
                me.matrix_world = Matrix.Translation(eye - GUN[w]["Sight"] + GUN[w]["Muzzle"])
                keep.append(me)
            bpy.data.objects.remove(e)
    ey = bpy.data.objects.new("Eye", None)
    bpy.context.scene.collection.objects.link(ey)
    ey.matrix_world = Matrix.Translation(eye)
    keep.append(ey)
    for o in bpy.data.objects:
        if o.type == "MESH" and o not in keep:
            bpy.data.objects.remove(o)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "viewmodel_horizon.glb")
    export_glb(path, keep)
    fit_clothing(path)
    print("built viewmodel", [a.name for a in bpy.data.actions])


if __name__ == "__main__":
    which = sys.argv[3] if len(sys.argv) > 3 else "all"
    if which in ("all", "viewmodel"):
        build_viewmodel()
    if which in ("all", "horizon"):
        build("horizon", ["q-basechars-hair-buzzed.glb", "q-basechars-eyebrows-regular.glb"])
    if which in ("all", "dorrak"):
        build("dorrak", ["q-basechars-hair-beard.glb", "q-basechars-eyebrows-regular.glb"])
    if which in ("all", "civilian"):
        build("civilian", ["q-basechars-hair-simpleparted.glb", "q-basechars-eyebrows-regular.glb"])
