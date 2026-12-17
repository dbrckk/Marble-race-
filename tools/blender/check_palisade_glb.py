"""Validate the three authored Blender foreground sculpts as exported binary."""
import json
from pathlib import Path
import math
import struct
import sys

BOUNDS = {"woodworks": (1.15, 1.90), "glacier": (0.87, 2.60), "forge": (0.92, 2.55)}
DEFAULT_DIRECTORY = Path(__file__).resolve().parents[2] / "assets" / "models"


def accessors(doc, data, index):
    view = doc["accessors"][index]
    buffer = doc["bufferViews"][view["bufferView"]]
    code = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[view["componentType"]]
    count = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[view["type"]]
    fmt = struct.Struct("<"+code*count)
    start = buffer.get("byteOffset", 0) + view.get("byteOffset", 0)
    stride = buffer.get("byteStride", fmt.size)
    assert start+(view["count"]-1)*stride+fmt.size <= len(data)
    return [fmt.unpack_from(data, start+i*stride) for i in range(view["count"])]


def validate(path, radius, height):
    content = path.read_bytes()
    assert len(content) <= 235_000, path
    magic, version, byte_length = struct.unpack_from("<4sII", content)
    assert (magic, version, byte_length) == (b"glTF", 2, len(content))
    json_size, label = struct.unpack_from("<I4s", content, 12)
    assert label == b"JSON"
    doc = json.loads(content[20:20+json_size])
    bin_size, label = struct.unpack_from("<I4s", content, 20+json_size)
    assert label == b"BIN\0" and bin_size == len(content)-28-json_size
    data = content[28+json_size:]
    assert len(doc["meshes"]) == 1 and len(doc["nodes"]) == 1
    assert not any(key in doc for key in ("textures","images","skins","animations"))
    node = doc["nodes"][0]
    assert node.get("translation", [0,0,0]) == [0,0,0]
    assert node.get("scale", [1,1,1]) == [1,1,1]
    assert node.get("rotation", [0,0,0,1]) == [0,0,0,1]
    assert "matrix" not in node
    prims = doc["meshes"][0]["primitives"]
    assert len(prims) == 1 and prims[0].get("mode",4) == 4
    p = prims[0]
    assert not doc.get("materials") or doc["materials"][0].get("alphaMode","OPAQUE") == "OPAQUE"
    attributes = p["attributes"]
    assert set(attributes) == {"POSITION", "NORMAL", "COLOR_0"}
    points = accessors(doc, data, attributes["POSITION"])
    normal = accessors(doc, data, attributes["NORMAL"])
    colors = accessors(doc, data, attributes["COLOR_0"])
    indexes = accessors(doc, data, p["indices"])
    assert 100 < len(points) < 1300 and len(points) == len(normal) == len(colors)
    assert indexes and len(indexes) % 3 == 0 and len(indexes)//3 <= 900
    assert all(0 <= i[0] < len(points) for i in indexes)
    assert len(set(colors)) >= 5
    assert all(abs(math.sqrt(sum(v*v for v in no))-1.0)<0.002 for no in normal)
    assert all(math.isfinite(x) and math.isfinite(y) and math.isfinite(z)
               and math.hypot(x,z) <= radius+0.001 and abs(y)<=height+0.001
               for x,y,z in points)
    assert abs(min(y for x,y,z in points)+height) <= 0.0001
    print("PALISADE_GLB_PASS",path.name,len(indexes)//3,len(points),len(content))


if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv)>1 else DEFAULT_DIRECTORY
    for theme, (radius, height) in BOUNDS.items():
        validate(directory / f"palisade_{theme}.glb",radius,height)
