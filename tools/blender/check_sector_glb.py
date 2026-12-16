"""Verify the runtime budgets and unobstructed label on Blender GLB exports."""
from pathlib import Path
import json
import struct
import sys


def clip(poly,axis,limit,keep_positive):
    result=[]
    for a,b in zip(poly,poly[1:]+poly[:1]):
        ap=(a[axis]-limit)*(1 if keep_positive else -1)
        bp=(b[axis]-limit)*(1 if keep_positive else -1)
        if ap>=0:
            result.append(a)
        if (ap>=0)!=(bp>=0):
            t=ap/(ap-bp)
            result.append(tuple(a[i]+(b[i]-a[i])*t for i in range(3)))
    return result


def weight(a,b,c):
    u=tuple(b[i]-a[i] for i in range(3))
    v=tuple(c[i]-a[i] for i in range(3))
    return sum((u[i]*v[(i+1)%3]-u[(i+1)%3]*v[i])**2 for i in range(3))


def validate(path):
    blob=path.read_bytes()
    magic,version,length=struct.unpack_from("<4sII",blob)
    assert (magic,version,length)==(b"glTF",2,len(blob)) and len(blob)<153600
    size,kind=struct.unpack_from("<I4s",blob,12)
    assert kind==b"JSON"
    doc=json.loads(blob[20:20+size])
    bsize,bkind=struct.unpack_from("<I4s",blob,20+size)
    assert bkind==b"BIN\0" and bsize==len(blob)-28-size
    buf=blob[28+size:]
    assert not any(doc.get(x) for x in ["skins","textures","images","animations","extensionsRequired"])
    assert len(doc["nodes"])==len(doc["meshes"])==len(doc["materials"])==1
    assert doc["nodes"][0]=={"mesh":0,"name":"SectorPylon"}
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
    assert len(indexes)%3==0 and 1 <= len(indexes)//3 <= 1800
    assert len(color)==len(pos) and len(set(color))>=8
    for x,y,z in pos:
        assert abs(x)<=.741 and -0.003<=y<=3.101 and abs(z)<=.436
    for i in range(0,len(indexes),3):
        triangle=[pos[k] for k in indexes[i:i+3]]
        if max(z for _,_,z in triangle)<.13:
            continue
        for axis,limit,positive in [(0,-.62,True),(0,.62,False),
                                     (1,2.19,True),(1,2.57,False),(2,.13,True)]:
            if not triangle:
                break
            triangle=clip(triangle,axis,limit,positive)
        assert not any(weight(triangle[0],triangle[j],triangle[j+1])>1e-13
                       for j in range(1,len(triangle)-1)), (path,triangle)
    print(f"SECTOR_GLB_PASS {path.name}: {len(indexes)//3} triangles, {len(blob)} bytes, clear label")


if __name__=="__main__":
    files=sys.argv[1:] or sorted((Path(__file__).resolve().parents[2]/"assets"/"models").glob("sector_*.glb"))
    for file in files:
        validate(Path(file))
