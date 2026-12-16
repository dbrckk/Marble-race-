"""Validate the unchanged cylindrical envelope of all three Blender pegs."""
import json
import math
from pathlib import Path
import struct
import sys
from check_palisade_glb import accessors

DEFAULT_DIRECTORY = Path(__file__).resolve().parents[2] / "assets" / "models"


def verify(path):
    blob = path.read_bytes()
    assert len(blob) < 40000, path
    assert struct.unpack_from("<4sII",blob) == (b"glTF",2,len(blob))
    n,label = struct.unpack_from("<I4s",blob,12)
    assert label == b"JSON"
    doc = json.loads(blob[20:20+n])
    bin_n,label = struct.unpack_from("<I4s",blob,20+n)
    assert (bin_n,label) == (len(blob)-28-n,b"BIN\0")
    bin_data = blob[28+n:]
    assert len(doc["meshes"]) == len(doc["nodes"]) == 2
    assert not any(key in doc for key in ("textures","images","skins","animations"))
    total = 0
    rings = {}
    for node in doc["nodes"]:
        name = node["name"]
        assert name in ("PegBody","PegCrown")
        assert node.get("translation",[0,0,0]) == [0,0,0]
        assert node.get("scale",[1,1,1]) == [1,1,1]
        assert node.get("rotation",[0,0,0,1]) == [0,0,0,1]
        assert "matrix" not in node
        prims = doc["meshes"][node["mesh"]]["primitives"]
        assert len(prims) == 1 and prims[0].get("mode",4) == 4
        prim = prims[0]
        material = prim.get("material")
        assert material is None or doc["materials"][material].get("alphaMode","OPAQUE") == "OPAQUE"
        fields = prim["attributes"]
        assert set(fields) == {"POSITION","NORMAL","COLOR_0"}
        points = accessors(doc,bin_data,fields["POSITION"])
        normal = accessors(doc,bin_data,fields["NORMAL"])
        colors = accessors(doc,bin_data,fields["COLOR_0"])
        indexes = [i[0] for i in accessors(doc,bin_data,prim["indices"])]
        assert 40 < len(points) < 550 and len(points) == len(normal) == len(colors)
        assert indexes and len(indexes)%3 == 0
        assert all(0 <= i < len(points) for i in indexes)
        assert len(set(colors)) >= 3
        assert all(abs(math.sqrt(sum(v*v for v in no))-1)<0.002 for no in normal)
        low,high = (-.5,.29) if name=="PegBody" else (.29,.5)
        assert all(math.isfinite(x) and math.isfinite(y) and math.isfinite(z)
                   and low-.001 <= y <= high+.001 and math.hypot(x,z) <= 1.001
                   for x,y,z in points)
        assert abs(min(y for x,y,z in points)-low)<.0002
        assert abs(max(y for x,y,z in points)-high)<.0002
        # Both sets must meet at the existing crown seam.
        rings[name] = {(round(x,4),round(z,4)) for x,y,z in points if abs(y-.29)<.0002}
        total += len(indexes)//3
    assert 180 <= total <= 230
    assert len(rings["PegBody"] & rings["PegCrown"]) >= 8, path
    print("BOARD_PEG_GLB_PASS",path.name,total,len(blob))

if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv)>1 else DEFAULT_DIRECTORY
    for theme in ("woodworks","glacier","forge"):
        verify(directory/f"board_peg_{theme}.glb")
