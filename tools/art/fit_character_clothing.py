"""Tailor the exported clothing in glTF rest space, keeping the original skin and UVs."""
import json
import math
import struct
from pathlib import Path


def fit_vertex(name, x, y, z):
    if name == "Shirt":
        # Overlap the waistband and hands even when adjacent bones bend apart.
        hem = max(0.0, min(1.0, (1.25 - y) / 0.18))
        cuff = max(0.0, min(1.0, (abs(x) - 0.52) / 0.17))
        return x * (1.0 + 0.055 * hem) + math.copysign(0.095 * cuff, x), y - 0.12 * hem, z
    # Taper the lower pack and bring its load closer to the vest.
    return x * (0.82 + 0.16 * min(1.0, max(0.0, (y - 1.1) / 0.24))), y, z * 0.85


def fit_clothing(path):
    path = Path(path)
    source = path.read_bytes()
    json_size = struct.unpack_from("<I", source, 12)[0]
    doc = json.loads(source[20:20 + json_size])
    binary = bytearray(source[28 + json_size:])
    edited = set()
    for node in doc["nodes"]:
        name = node["name"]
        if name != "Shirt" and not (name == "Pack" and path.stem == "soldier_horizon"):
            continue
        for primitive in doc["meshes"][node["mesh"]]["primitives"]:
            index = primitive["attributes"]["POSITION"]
            if index in edited:
                continue
            edited.add(index)
            accessor = doc["accessors"][index]
            assert accessor["type"] == "VEC3" and accessor["componentType"] == 5126
            view = doc["bufferViews"][accessor["bufferView"]]
            start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            points = []
            for i in range(accessor["count"]):
                offset = start + i * view.get("byteStride", 12)
                point = fit_vertex(name, *struct.unpack_from("<3f", binary, offset))
                struct.pack_into("<3f", binary, offset, *point)
                points.append(struct.unpack_from("<3f", binary, offset))
            accessor["min"] = list(map(min, zip(*points)))
            accessor["max"] = list(map(max, zip(*points)))
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    path.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(header) + len(binary),
                                 len(header), 0x4E4F534A) + header
                     + struct.pack("<I4s", len(binary), b"BIN\0") + binary)
