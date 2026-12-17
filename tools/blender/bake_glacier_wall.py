"""Pack Cycles-authored frozen-wall relief into the existing Glacier window's alpha.

Blender 4.3 / Python bundled with numpy. The first path is the original or
previously packed Glacier window (its RGB is kept byte-exact), the second is
a working or replacement image. Only the alpha channel is authored.
blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_glacier_wall.py -- \
    assets/textures/opening/opening_glacier.png /tmp/opening_glacier.png
"""
from pathlib import Path
import math
import struct
import sys
import zlib

import bpy
import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parent))
from bake_glacier_deck import Nodes

WIDTH, HEIGHT = 768, 384


def field():
    bpy.ops.mesh.primitive_plane_add(size=2)
    plane = bpy.context.object
    material = bpy.data.materials.new("Glacier chamber: compacted slate and rime")
    material.use_nodes = True
    plane.data.materials.append(material)
    g = Nodes(material.node_tree)
    g.n.clear()
    coords = g.n.new("ShaderNodeTexCoord")
    uv = g.n.new("ShaderNodeSeparateXYZ")
    g.join(coords.outputs["UV"],uv.inputs[0])
    a,b = (g.mul(uv.outputs[i],math.tau) for i in [0,1])
    ring = g.xyz(g.sum(g.op("COSINE",a),1.63),g.sum(g.op("SINE",a),-.53),
                 g.sum(g.op("COSINE",b),2.50))
    w = g.sum(g.op("SINE",b),0.38)
    broad = g.noise(ring,w,1.66,1.9,.51,.28)
    drift = g.noise(ring,w,3.54,2.1,.56)
    dust = g.noise(ring,w,26.8,1.2,.51)
    scar = g.noise(ring,w,8.0,1.5,.57)
    # Compaction bands tighten toward the lower edge of each stratum.
    compression = g.sum(g.mul(g.op("SINE",b),1.25),
                        g.mul(g.op("SINE",g.sum(g.mul(b,2.0),a)),.49))
    bow = g.sum(g.mul(g.op("SINE",a),.84),
                g.mul(g.op("SINE",g.sum(g.mul(a,2.0),g.mul(b,-1.0))),.39))
    crossed = g.sum(g.mul(b,3.0),a,compression,bow,g.mul(broad,1.56),g.mul(drift,.59))
    beds = g.op("COSINE",crossed)
    intact = g.smooth(scar,.28,.66,.30,.96)
    lamination = g.mul(g.smooth(beds,-.58,.78),intact)
    lips = g.mul(g.smooth(beds,.79,.99),g.smooth(drift,.29,.71,.12,.92))
    frost = g.mul(g.smooth(dust,.62,.81),g.mul(lamination,g.smooth(scar,.36,.72)))
    edge = g.smooth(g.cells(ring,w,8.0),0.017,.15,1.0,0.0)
    mineral = g.sum(.30,g.mul(broad,.265),g.mul(lamination,.27),g.mul(lips,.091),
                    g.mul(frost,.14),g.mul(g.mul(edge,scar),.061))
    emit = g.n.new("ShaderNodeEmission")
    sink = g.n.new("ShaderNodeOutputMaterial")
    g.join(mineral,emit.inputs["Color"])
    g.join(emit.outputs[0],sink.inputs["Surface"])
    target = g.n.new("ShaderNodeTexImage")
    baked = bpy.data.images.new("Glacial wall material alpha",WIDTH,HEIGHT,
                                float_buffer=True,alpha=False,is_data=True)
    target.image = baked
    g.n.active = target
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.render.bake.margin = 0
    bpy.ops.object.bake(type="EMIT")
    values = np.empty(WIDTH*HEIGHT*4,dtype=np.float32)
    baked.pixels.foreach_get(values)
    gray = values.reshape(HEIGHT,WIDTH,4)[::-1,:,0].copy()
    assert np.isfinite(gray).all() and gray.std()>.060
    # Keep alpha nonzero to preserve the original RGB through Godot's
    # default alpha-border fixer. Quantization favors a compact mip chain.
    gray = np.uint8(np.round(np.clip(.51+(gray-gray.mean())*1.03,.22,.85)*63.)*4)
    gray[:, -1] = gray[:, 0]
    gray[-1, :] = gray[0, :]
    return gray


def write(source,destination,coat):
    # Reading the existing PNG as non-color keeps the unmodified panorama
    # byte-exact rather than converting it through a display transform.
    source = bpy.data.images.load(str(source),check_existing=False)
    source.colorspace_settings.name = "Non-Color"
    assert tuple(source.size)==(WIDTH,HEIGHT)
    pixels = np.empty(WIDTH*HEIGHT*4,dtype=np.float32)
    source.pixels.foreach_get(pixels)
    rgba = np.uint8(np.round(np.clip(pixels.reshape(HEIGHT,WIDTH,4)[::-1],0.,1.)*255.))
    rgba[:,:,3] = coat
    def chunk(tag,body):
        return struct.pack(">I",len(body))+tag+body+struct.pack(">I",zlib.crc32(tag+body)&0xffffffff)
    rows = bytearray()
    last = np.zeros_like(rgba[0],dtype=np.int16)
    for scan in rgba:
        a = scan.astype(np.int16)
        left = np.vstack((np.zeros((1,4),dtype=np.int16),a[:-1]))
        left_up = np.vstack((np.zeros((1,4),dtype=np.int16),last[:-1]))
        p = left+last-left_up
        pa,pb,pc = abs(p-left),abs(p-last),abs(p-left_up)
        paeth = np.where((pa<=pb)&(pa<=pc),left,np.where(pb<=pc,last,left_up))
        encodings = [a,a-left,a-last,a-(left+last)//2,a-paeth]
        mode = min(range(5),key=lambda j: np.abs((encodings[j]+128)%256-128).sum())
        rows.append(mode)
        rows.extend(encodings[mode].astype(np.uint8).tobytes())
        last = a
    header = struct.pack(">IIBBBBB",WIDTH,HEIGHT,8,6,0,0,0)
    destination.parent.mkdir(parents=True,exist_ok=True)
    destination.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)
        +chunk(b"IDAT",zlib.compress(rows,9))+chunk(b"IEND",b""))
    print("GLACIER_WALL_BAKE_PASS",destination,destination.stat().st_size,
          "alpha minimum/maximum",int(coat.min()),int(coat.max()))


if __name__=="__main__":
    args = sys.argv[sys.argv.index("--")+1:]
    if len(args)!=2:
        raise SystemExit("Pass panorama input and output PNG after --")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    write(Path(args[0]).resolve(),Path(args[1]).resolve(),field())
