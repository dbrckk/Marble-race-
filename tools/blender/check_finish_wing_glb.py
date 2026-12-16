"""Validate the new timing wings without allowing a cross-track arch."""
import json
import math
from pathlib import Path
import struct
import sys
from check_palisade_glb import accessors

DEFAULT_DIRECTORY = Path(__file__).resolve().parents[2] / "assets" / "models"
SIGN_HEIGHT = {"woodworks":3.38,"glacier":3.54,"forge":3.68}


def verify(path, sign_y):
    blob = path.read_bytes()
    assert len(blob)<205000, path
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
    assert 180 < len(points) < 3700 and len(points) == len(normal) == len(colors)
    assert indexes and len(indexes)%3 == 0 and len(indexes)//3 <= 1500
    assert all(0 <= i < len(points) for i in indexes)
    assert len(set(colors)) >= 5
    assert all(abs(math.sqrt(sum(v*v for v in no))-1)<0.002 for no in normal)
    assert all(math.isfinite(x) and math.isfinite(y) and math.isfinite(z)
               and 5.649 <= abs(x) <= 8.851 and -.001 <= y <= 6.521 and abs(z) <= .681
               for x,y,z in points)
    assert min(y for x,y,z in points) < .14 and max(y for x,y,z in points)>4.4
    for pos in range(0,len(indexes),3):
        triangle = [points[indexes[pos+i]] for i in range(3)]
        assert all(v[0] >= 5.649 for v in triangle) or all(v[0] <= -5.649 for v in triangle)
        # The real Label3D sits at z .57. Raised trim outside the text can
        # protrude, but no triangle may cover its inner text rectangle.
        if (min(abs(v[0]-math.copysign(6.78,v[0])) for v in triangle) < .65 and
                min(abs(v[1]-sign_y) for v in triangle) < .18):
            assert min(v[2] for v in triangle) <= .551
    print("FINISH_WING_GLB_PASS",path.name,len(indexes)//3,len(points),len(blob))


if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv)>1 else DEFAULT_DIRECTORY
    for theme,y in SIGN_HEIGHT.items():
        verify(directory/f"finish_wing_{theme}.glb",y)
