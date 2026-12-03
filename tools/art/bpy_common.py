"""Shared helpers for the offline Blender (bpy) art pipeline. Run with a Python that has `bpy`."""
import bpy
import bmesh
from mathutils import Matrix, Vector, Quaternion


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_gltf(path: str) -> list:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def armature_of(objs: list):
    return next(o for o in objs if o.type == "ARMATURE")


def bone_world_rest(arm, name: str) -> Matrix:
    return arm.matrix_world @ arm.data.bones[name].matrix_local


def mesh_from_bmesh(name: str, bm, mat=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if mat:
        me.materials.append(mat)
    return ob


def principled(name: str, color=(0.5, 0.5, 0.5, 1.0), rough=0.8, metal=0.0, img=None, nrm=None, arm_img=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if img:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if nrm:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = nrm
        t.image.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t.outputs["Color"], n.inputs["Color"])
        nt.links.new(n.outputs["Normal"], b.inputs["Normal"])
    if arm_img:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = arm_img
        t.image.colorspace_settings.name = "Non-Color"
        s = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(t.outputs["Color"], s.inputs["Color"])
        nt.links.new(s.outputs["Green"], b.inputs["Roughness"])
        nt.links.new(s.outputs["Blue"], b.inputs["Metallic"])
    return m


def image_from_array(name: str, arr, non_color=False):
    """arr: numpy float array (h, w, 4) in 0..1, row 0 = top."""
    import numpy as np
    h, w = arr.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True, is_data=non_color)
    if non_color:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.ascontiguousarray(arr[::-1]).astype(np.float32).ravel())
    img.update()
    img.pack()
    return img


def export_gltf_separate(path: str, objs: list, texture_dir: str = "textures") -> None:
    """.gltf + .bin with textures in a shared folder, so variants of one asset share images."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path, use_selection=True, export_format="GLTF_SEPARATE", export_texture_dir=texture_dir,
        export_animations=False, export_apply=True, export_yup=True, export_image_format="AUTO",
        export_jpeg_quality=88,
    )
    import os
    strip_jpeg_comments(os.path.join(os.path.dirname(path), texture_dir))


def export_glb(path: str, objs: list, animations=True) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=path, use_selection=True, export_format="GLB", export_animations=animations,
        export_apply=True, export_yup=True, export_image_format="AUTO", export_jpeg_quality=88,
        export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=True,
    )


def gltf_alpha_to_mask(path: str, cutoff: float = 0.3) -> None:
    """Blender exports any connected alpha as BLEND; foliage cards need alpha testing (no sorting, shadows)."""
    import json
    with open(path) as f:
        d = json.load(f)
    for m in d.get("materials", []):
        if m.get("alphaMode") == "BLEND":
            m["alphaMode"] = "MASK"
            m["alphaCutoff"] = cutoff
            m["doubleSided"] = True
    with open(path, "w") as f:
        json.dump(d, f, separators=(",", ":"))


def strip_jpeg_comments(folder: str) -> None:
    """Blender writes COM segments (colour-space notes) that Godot's JPEG importer rejects: drop them."""
    import glob
    import os
    for f in glob.glob(os.path.join(folder, "**", "*.jpg"), recursive=True):
        with open(f, "rb") as fh:
            d = fh.read()
        out = bytearray(d[:2])
        i = 2
        while i + 4 <= len(d) and d[i] == 0xFF and d[i + 1] != 0xDA:
            seg_len = int.from_bytes(d[i + 2:i + 4], "big")
            if d[i + 1] != 0xFE:
                out += d[i:i + 2 + seg_len]
            i += 2 + seg_len
        out += d[i:]
        if len(out) != len(d):
            with open(f, "wb") as fh:
                fh.write(bytes(out))
