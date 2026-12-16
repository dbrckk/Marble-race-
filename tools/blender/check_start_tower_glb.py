"""Verify the authored start tower envelope and all original lamp apertures."""
import json
import math
from pathlib import Path
import struct
import sys


def check(path: Path) -> None:
    data = path.read_bytes()
    magic, version, byte_length, json_length, kind = struct.unpack_from("<4sIIII", data)
    assert (magic, version, byte_length, kind) == (b"glTF", 2, len(data), 0x4E4F534A)
    gltf = json.loads(data[20:20 + json_length])
    bin_offset = 28 + json_length
    mesh, = gltf["meshes"]
    part, = mesh["primitives"]
    root, = gltf["nodes"]
    assert part.get("mode", 4) == 4 and root["mesh"] == 0
    assert not root.keys() & {"translation", "rotation", "scale", "matrix"}
    assert part["attributes"].keys() == {"POSITION", "NORMAL", "COLOR_0"}
    assert gltf["materials"][part["material"]].get("alphaMode", "OPAQUE") == "OPAQUE"
    assert not gltf.get("textures") and not gltf.get("images")

    def read(index, fmt):
        accessor = gltf["accessors"][index]
        view = gltf["bufferViews"][accessor["bufferView"]]
        base = bin_offset + accessor.get("byteOffset", 0) + view.get("byteOffset", 0)
        stride = view.get("byteStride", struct.calcsize(fmt))
        return [struct.unpack_from(fmt, data, base + i * stride)
                for i in range(accessor["count"])]

    vertices = read(part["attributes"]["POSITION"], "<fff")
    fmt = {5123: "<H", 5125: "<I"}[gltf["accessors"][part["indices"]]["componentType"]]
    indices = [index for index, in read(part["indices"], fmt)]
    assert 0 < len(indices) <= 1600 * 3 and len(indices) % 3 == 0
    assert all(5.60 <= abs(x) <= 7.70 and 0 <= y <= 5.401
               for x, y, _ in vertices), path
    assert min(y for _, y, _ in vertices) <= 0.02, path

    # Compare against a conservatively full cylinder of radius .138. Any
    # tower triangle on the visible side of the lens's rear plane must
    # clear the sampled point set on the original six discs.
    triangles = []
    for i in range(0, len(indices), 3):
        a, b, c = (vertices[index] for index in indices[i:i + 3])
        assert all(v[0] > 0 for v in (a, b, c)) or all(v[0] < 0 for v in (a, b, c))
        if max(v[2] for v in (a, b, c)) < 0.3575:
            continue
        x1, y1 = b[1] - c[1], c[0] - b[0]
        x2, y2 = c[1] - a[1], a[0] - c[0]
        det = x1 * (a[0] - c[0]) + y1 * (a[1] - c[1])
        if abs(det) > 1e-10:
            triangles.append((a, b, c, x1, y1, x2, y2, det))
    rays = 0
    for side in (-1, 1):
        for height in (3.17, 2.83, 2.49):
            for ix in range(-16, 17):
                for iy in range(-16, 17):
                    dx, dy = ix * 0.138 / 16, iy * 0.138 / 16
                    if math.hypot(dx, dy) > 0.138:
                        continue
                    x, y = side * 6.10 + dx, height + dy
                    for a, b, c, x1, y1, x2, y2, det in triangles:
                        p = (x1 * (x - c[0]) + y1 * (y - c[1])) / det
                        q = (x2 * (x - c[0]) + y2 * (y - c[1])) / det
                        r = 1 - p - q
                        if min(p, q, r) >= -1e-8:
                            z = p * a[2] + q * b[2] + r * c[2]
                            assert z < 0.3575, (path, side, height, x, y, z)
                    rays += 1
    print(f"TOWER_RAYS_PASS: {path.name}, {len(indices)//3} triangles, {rays} clear rays")


if __name__ == "__main__":
    directory = (Path(sys.argv[1]) if len(sys.argv) > 1 else
                 Path(__file__).resolve().parents[2] / "assets" / "models")
    for theme in ("woodworks", "glacier", "forge"):
        check(directory / f"start_tower_{theme}.glb")
