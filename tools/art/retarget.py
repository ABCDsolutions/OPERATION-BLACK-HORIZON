"""Retargets Quaternius' Universal Animation Library (Rigify DEF- bones) onto the Universal Base
Characters skeleton (UE-style names). Both rest poses are T-poses, so a per-bone constant
rotation offset in world space is enough. Run inside bpy."""
import bpy
from mathutils import Matrix, Quaternion, Vector

SIDE = {"L": "l", "R": "r"}
MAP = {
    "DEF-hips": "pelvis", "DEF-spine.001": "spine_01", "DEF-spine.002": "spine_02",
    "DEF-spine.003": "spine_03", "DEF-neck": "neck_01", "DEF-head": "Head",
}
for s, t in SIDE.items():
    MAP.update({
        f"DEF-shoulder.{s}": f"clavicle_{t}", f"DEF-upper_arm.{s}": f"upperarm_{t}",
        f"DEF-forearm.{s}": f"lowerarm_{t}", f"DEF-hand.{s}": f"hand_{t}",
        f"DEF-thigh.{s}": f"thigh_{t}", f"DEF-shin.{s}": f"calf_{t}",
        f"DEF-foot.{s}": f"foot_{t}", f"DEF-toe.{s}": f"ball_{t}",
    })
    for f in ["index", "middle", "ring", "pinky"]:
        for i in (1, 2, 3):
            MAP[f"DEF-f_{f}.0{i}.{s}"] = f"{f}_0{i}_{t}"
    for i in (1, 2, 3):
        MAP[f"DEF-thumb.0{i}.{s}"] = f"thumb_0{i}_{t}"


def assign_action(ob, act) -> None:
    ad = ob.animation_data or ob.animation_data_create()
    ad.action = act
    if hasattr(ad, "action_slot") and ad.action_slot is None and len(getattr(act, "slots", [])) > 0:
        ad.action_slot = act.slots[0]


def ordered_bones(arm) -> list:
    out = []
    def walk(b):
        out.append(b)
        for c in b.children:
            walk(c)
    for b in arm.data.bones:
        if b.parent is None:
            walk(b)
    return out


def write_pose(dst, pose_mats: dict, frame: int) -> None:
    """pose_mats: armature-space matrices for every bone of dst. Keys the basis of each bone."""
    for b in ordered_bones(dst):
        pm = pose_mats[b.name]
        if b.parent:
            ref = pose_mats[b.parent.name] @ b.parent.matrix_local.inverted() @ b.matrix_local
        else:
            ref = b.matrix_local
        basis = ref.inverted() @ pm
        pb = dst.pose.bones[b.name]
        pb.rotation_mode = "QUATERNION"
        loc, rot, _ = basis.decompose()
        pb.location = loc
        pb.rotation_quaternion = rot
        pb.keyframe_insert("rotation_quaternion", frame=frame, group=b.name)
        if b.parent is None or b.name in ("pelvis", "weapon", "magazine"):
            pb.keyframe_insert("location", frame=frame, group=b.name)


def retarget(src, dst, action, new_name: str):
    """Bakes [param action] (on [param src]) onto [param dst] as a new action."""
    assign_action(src, action)
    start, end = (int(x) for x in action.frame_range)
    inv_dst = dst.matrix_world.inverted()
    offsets = {}
    for sb, db in MAP.items():
        rs = (src.matrix_world @ src.data.bones[sb].matrix_local).to_quaternion()
        rd = (dst.matrix_world @ dst.data.bones[db].matrix_local).to_quaternion()
        offsets[db] = (sb, rs.inverted() @ rd)
    hips_src = (src.matrix_world @ src.data.bones["DEF-hips"].head_local)
    hips_dst = (dst.matrix_world @ dst.data.bones["pelvis"].head_local)
    scale = hips_dst.z / hips_src.z
    new = bpy.data.actions.new(new_name)
    new.use_fake_user = True
    assign_action(dst, new)
    by_name = {v[0]: k for k, v in offsets.items()}
    for f in range(start, end + 1):
        bpy.context.scene.frame_set(f)
        pose = {}
        for b in ordered_bones(dst):
            if b.name in offsets:
                sb, off = offsets[b.name]
                pw = src.matrix_world @ src.pose.bones[sb].matrix
                rot = (pw.to_quaternion() @ off)
                if b.name == "pelvis":
                    pos = hips_dst + (pw.translation - hips_src) * scale
                else:
                    parent = pose[b.parent.name]
                    pos = (parent @ b.parent.matrix_local.inverted() @ b.matrix_local).translation
                    pos = dst.matrix_world @ pos
                m = Matrix.Translation(pos) @ rot.to_matrix().to_4x4()
                pose[b.name] = inv_dst @ m
            elif b.parent:
                pose[b.name] = pose[b.parent.name] @ b.parent.matrix_local.inverted() @ b.matrix_local
            else:
                pose[b.name] = b.matrix_local.copy()
        write_pose(dst, pose, f - start)
    return new
