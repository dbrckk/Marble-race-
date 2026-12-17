"""Validate the exported boost-effect ribbons and the clear central sphere."""
import json
import math
from pathlib import Path
import struct
import sys

from check_palisade_glb import accessors

DEFAULT_DIRECTORY = Path(__file__).resolve().parents[2] / "assets" / "models"


def verify(path):
    blob = path.read_bytes()
    assert len(blob) < 70_000, path
    assert struct.unpack_from("<4sII",blob) == (b"glTF",2,len(blob))
    n,label = struct.unpack_from("<I4s",blob,12)
    assert label == b"JSON"
    doc = json.loads(blob[20:20+n])
    bin_n,label = struct.unpack_from("<I4s",blob,20+n)
    assert (bin_n,label) == (len(blob)-28-n,b"BIN\0")
    bin_data = blob[28+n:]
    assert len(doc["meshes"]) == len(doc["nodes"]) == 1
    assert not any(key in doc for key in ("textures","images","skins","animations"))
    node = doc["nodes"][0]
    assert node.get("translation",[0,0,0]) == [0,0,0]
    assert node.get("scale",[1,1,1]) == [1,1,1]
    assert node.get("rotation",[0,0,0,1]) == [0,0,0,1]
    assert "matrix" not in node
    prims = doc["meshes"][0]["primitives"]
    assert len(prims) == 1 and prims[0].get("mode",4) == 4
    assert not doc.get("materials") or doc["materials"][0].get("alphaMode","OPAQUE") == "OPAQUE"
    prim = prims[0]
    fields = prim["attributes"]
    assert set(fields) == {"POSITION","NORMAL","COLOR_0"}
    points = accessors(doc,bin_data,fields["POSITION"])
    normal = accessors(doc,bin_data,fields["NORMAL"])
    colors = accessors(doc,bin_data,fields["COLOR_0"])
    indexes = [i[0] for i in accessors(doc,bin_data,prim["indices"])]
    assert 60 < len(points) < 1450 and len(points) == len(normal) == len(colors)
    assert indexes and len(indexes)%3 == 0 and len(indexes)//3 <= 650
    assert all(0 <= i < len(points) for i in indexes)
    assert len(set(colors)) >= 3
    assert all(abs(math.sqrt(sum(v*v for v in no))-1)<0.002 for no in normal)
    assert all(math.isfinite(x) and math.isfinite(y) and math.isfinite(z)
               and .429 <= math.hypot(x,z) <= .701 and abs(y)<=.111
               for x,y,z in points)
    # Interior edges must not turn a valid pair of outside vertices into a
    # chord that crosses the marble.
    for j in range(0,len(indexes),3):
        triangle = [points[indexes[j+u]] for u in range(3)]
        for a,b in zip(triangle,triangle[1:]+triangle[:1]):
            dx,dz = b[0]-a[0],b[2]-a[2]
            length_sq = dx*dx+dz*dz
            t = max(0.0,min(1.0,-(a[0]*dx+a[2]*dz)/length_sq)) if length_sq>0 else 0
            assert math.hypot(a[0]+t*dx,a[2]+t*dz) > .419
    print("BOOST_HALO_GLB_PASS",path.name,len(indexes)//3,len(points),len(blob))


if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv)>1 else DEFAULT_DIRECTORY
    for theme in ("woodworks","glacier","forge"):
        verify(directory/f"boost_halo_{theme}.glb")
