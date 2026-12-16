"""Check the six mobile bridge GLBs without requiring a Blender install."""
from pathlib import Path
import math
import json
import struct
import sys


def validate(path):
    blob=path.read_bytes()
    magic,version,length=struct.unpack_from("<4sII",blob)
    assert (magic,version,length)==(b"glTF",2,len(blob)) and len(blob)<102400
    size,kind=struct.unpack_from("<I4s",blob,12)
    assert kind==b"JSON"
    doc=json.loads(blob[20:20+size])
    bsize,bkind=struct.unpack_from("<I4s",blob,20+size)
    assert bkind==b"BIN\0" and bsize==len(blob)-28-size
    buf=blob[28+size:]
    assert not any(doc.get(x) for x in ["skins","textures","images","animations","extensionsRequired"])
    assert len(doc["nodes"])==len(doc["meshes"])==len(doc["materials"])==1
    assert doc["nodes"][0]=={"mesh":0,"name":"BridgeModule"}
    prim,=doc["meshes"][0]["primitives"]
    assert set(prim["attributes"])=={"POSITION","NORMAL","COLOR_0"}
    assert prim.get("mode",4)==4
    assert doc["materials"][0].get("alphaMode","OPAQUE")=="OPAQUE"

    def data(index):
        a=doc["accessors"][index]
        view=doc["bufferViews"][a["bufferView"]]
        code={5121:"B",5123:"H",5125:"I",5126:"f"}[a["componentType"]]
        arity={"SCALAR":1,"VEC3":3,"VEC4":4}[a["type"]]
        fmt="<"+code*arity
        start=view.get("byteOffset",0)+a.get("byteOffset",0)
        stride=view.get("byteStride",struct.calcsize(fmt))
        return [struct.unpack_from(fmt,buf,start+i*stride) for i in range(a["count"])]

    pos=data(prim["attributes"]["POSITION"])
    color=data(prim["attributes"]["COLOR_0"])
    indexes=[v[0] for v in data(prim["indices"])]
    assert len(indexes)%3==0 and 1 <= len(indexes)//3 <= 1000
    assert min(indexes)>=0 and max(indexes)<len(pos)
    assert len(color)==len(pos) and len(set(color))>=4
    assert all(math.isfinite(x) and abs(x)<=.501 for v in pos for x in v)
    # glTF is Y-up, even though its Blender authoring scene is Z-up.
    axis=1 if path.stem.endswith("_pier") else 0
    assert min(v[axis] for v in pos)<=-.48 and max(v[axis] for v in pos)>=.48
    print(f"BRIDGE_GLB_PASS {path.name}: {len(indexes)//3} triangles, {len(blob)} bytes")


if __name__=="__main__":
    files=sys.argv[1:] or sorted((Path(__file__).resolve().parents[2]/"assets"/"models").glob("bridge_*.glb"))
    assert files and (len(files)==6 or len(sys.argv)>1)
    for file in files:
        validate(Path(file))
