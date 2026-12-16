"""Marble Race Cycles-baked linear RGB paint tools for road-side running inlays.
blender -b -t 4 -noaudio --python-exit-code 1 --python tools/blender/bake_road_edge.py -- assets/textures
U = periodic longitudinal coordinate; V = width across shoulder toward track.
R relief/grain; G keyline strength; B broad pigment/highlight. Not sRGB.
"""
import math
from pathlib import Path
import struct
import sys
import tempfile
import zlib
import bpy
import numpy as np
W,H=256,64

def wire(a,s):
    if isinstance(a,bpy.types.NodeSocket): links.new(a,s)
    else:s.default_value=a
def f(op,a,b=0.):
    n=nodes.new('ShaderNodeMath');n.operation=op
    wire(a,n.inputs[0]);wire(b,n.inputs[1]);return n.outputs[0]
def add(a,b):return f('ADD',a,b)
def mul(a,b):return f('MULTIPLY',a,b)
def sub(a,b):return f('SUBTRACT',a,b)
def sine(a):return f('SINE',a)
def cosine(a):return f('COSINE',a)
def fract(a):return f('FRACT',a)
def ab(a):return f('ABSOLUTE',a)
def max2(a,b):return f('MAXIMUM',a,b)
def smooth(a,lo,hi):
    n=nodes.new('ShaderNodeMapRange'); n.clamp=True;n.interpolation_type='SMOOTHSTEP'
    wire(a,n.inputs['Value'])
    n.inputs['From Min'].default_value=lo;n.inputs['From Max'].default_value=hi
    return n.outputs[0]
def band(value,center,inner,outer):
    return sub(1.,smooth(ab(sub(value,center)),inner,outer))
def xyz(*a):
    n=nodes.new('ShaderNodeCombineXYZ')
    for s,x in zip(n.inputs,a):wire(x,s)
    return n.outputs[0]
def split(a):
    n=nodes.new('ShaderNodeSeparateXYZ');wire(a,n.inputs[0]);return tuple(n.outputs)
def noise(a,scale,detail):
    n=nodes.new('ShaderNodeTexNoise');n.noise_dimensions='3D';wire(a,n.inputs['Vector']);n.inputs['Scale'].default_value=scale;n.inputs['Detail'].default_value=detail
    return n.outputs['Fac']
def wave(t):
    return add(.5,mul(.5,sine(t)))
def pulse(u,count,offset):
    return fract(add(mul(u,float(count)),offset))
def periodic(u,center,start,end):
    d=ab(sub(u,center))
    return sub(1.,smooth(f('MINIMUM',d,sub(1.,d)),start,end))

def masks(name):
    u,v,_=split(nodes.new('ShaderNodeTexCoord').outputs['UV'])
    # Blender UV V increases upwards; exported sample V=0 is top.
    v=sub(1.,v)
    theta=mul(u,math.tau)
    p=xyz(mul(cosine(theta),.78),mul(sine(theta),.78),mul(v,1.9))
    grain=noise(p,7.1,2.1)
    broad=noise(p,2.7,1.)
    shoulder=band(v,.635,.224,.260)
    pocket=max2(periodic(u,.243,.017,.041),periodic(u,.718,.013,.028))
    line=mul(shoulder,sub(.88,mul(pocket,.72)))
    if name=='woodworks':
        # Burnished brass with broad braided wood marquetry on both shoulders.
        h=ab(sub(v,.635))
        braid=wave(add(mul(theta,3.),mul(h,21.)))
        eye=wave(add(mul(theta,6.),mul(h,12.)))
        ornament=mul(smooth(braid,.38,.79),smooth(eye,.30,.68))
        r=add(.35,add(mul(grain,.21),mul(ornament,.15)))
        g=mul(line,add(.94,mul(broad,.06)))
        b=add(.105,add(mul(shoulder,.14),mul(mul(ornament,sub(1.,shoulder)),.32)))
        b=add(b,mul(band(v,.354,.012,.038),.24))
    elif name=='glacier':
        # Soften the eye lenses into the enamel, away from safety markings.
        phase=pulse(u,5,.235)
        lens=mul(band(phase,.5,.16,.37),band(v,.61,.09,.26))
        etched=noise(xyz(mul(cosine(theta),1.2),mul(sine(theta),1.2),mul(v,3.8)),5.4,1.8)
        r=add(.35,add(mul(etched,.21),mul(lens,.16)))
        g=mul(line,add(.86,mul(lens,.14)))
        b=add(.115,add(mul(lens,.30),mul(band(v,.83,.041,.093),.14)))
    else:
        # Broad dark enamel carrier under a brushed steel keyline.
        fine=wave(add(mul(v,89.0),mul(grain,5.1)))
        indent=mul(band(pulse(u,4,.285),.5,.12,.19),band(v,.35,.035,.092))
        r=add(.34,add(mul(fine,.15),mul(grain,.17)))
        g=mul(line,add(.88,mul(broad,.12)))
        b=add(.10,add(mul(indent,.25),mul(band(v,.805,.066,.132),.18)))
        b=add(b,mul(broad,.09))
    return xyz(r,g,b)

def png(path,px):
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    scan=b''.join(b'\x00'+row.tobytes() for row in px)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))
                     +chunk(b'IDAT',zlib.compress(scan,9))+chunk(b'IEND',b''))

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    dest=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'/'road_edge'
    dest.mkdir(parents=True,exist_ok=True)
    for name in ['woodworks','glacier','forge']:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s=bpy.context.scene
        bpy.ops.mesh.primitive_plane_add(size=2)
        obj=bpy.context.object;obj.scale.y=.25
        m=bpy.data.materials.new('Procedural shoulder inlay');m.use_nodes=True;obj.data.materials.append(m)
        nodes=m.node_tree.nodes;links=m.node_tree.links
        em=nodes.new('ShaderNodeEmission')
        wire(masks(name),em.inputs[0]);wire(em.outputs[0],nodes.get('Material Output').inputs[0])
        bpy.ops.object.camera_add(location=(0,0,2))
        s.camera=bpy.context.object;s.camera.rotation_euler=(0,0,0);s.camera.data.type='ORTHO';s.camera.data.ortho_scale=2.
        s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=False;s.cycles.max_bounces=0
        s.render.resolution_x=W;s.render.resolution_y=H;s.render.resolution_percentage=100
        s.render.image_settings.file_format='OPEN_EXR';s.render.image_settings.color_depth='32'
        with tempfile.TemporaryDirectory() as work:
            s.render.filepath=str(Path(work)/'linear.exr');bpy.ops.render.render(write_still=True)
            im=bpy.data.images.load(s.render.filepath,check_existing=False)
            rgba=np.empty(W*H*4,np.float32);im.pixels.foreach_get(rgba)
            q=rgba.reshape(H,W,4)[::-1,:,:3].copy()
        q[:,[0,-1]]=q[:,[0,-1]].mean(axis=1,keepdims=True)
        px=np.round(np.clip(q,0,1)*255).astype(np.uint8)
        assert np.array_equal(px[:,0],px[:,-1]) and (px[0,:,1]==0).all() and (px[-1,:,1]==0).all()
        file=dest/f'road_edge_inlay_{name}.png'
        png(file,px);assert file.stat().st_size<47000
        solid=(px[:,:,1]>127)
        print(f'ROAD_EDGE_PASS {name}: {W}x{H} linear RGB, {file.stat().st_size} bytes, peak G {px[:,:,1].max()}, mean lit width {solid.sum(axis=0).max()/H:.3f}, G duty {solid.any(axis=0).mean():.3f}')
