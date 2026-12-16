"""Marble Race glass inclusions, Cycles linear RGB8 data (not sRGB).
blender -b -t 4 --python tools/blender/bake_marble_inclusions.py -- assets/textures/glass
R broad ribbons; G sparse air seeds and soft veins; B large foil facets.
"""
from pathlib import Path
import math, struct, sys, tempfile, zlib
import bpy
import numpy as np

W,H=256,128
def wire(a,s):
    if isinstance(a,bpy.types.NodeSocket): links.new(a,s)
    else: s.default_value=a
def calc(op,a,b=0.):
    n=nodes.new('ShaderNodeMath');n.operation=op
    wire(a,n.inputs[0]);wire(b,n.inputs[1]);return n.outputs[0]
def add(a,b):return calc('ADD',a,b)
def mul(a,b):return calc('MULTIPLY',a,b)
def sub(a,b):return calc('SUBTRACT',a,b)
def sin(a):return calc('SINE',a)
def smooth(a,lo,hi):
    n=nodes.new('ShaderNodeMapRange');n.clamp=True;n.interpolation_type='SMOOTHSTEP'
    wire(a,n.inputs['Value']);n.inputs['From Min'].default_value=lo;n.inputs['From Max'].default_value=hi
    return n.outputs[0]
def xyz(*a):
    n=nodes.new('ShaderNodeCombineXYZ')
    for s,x in zip(n.inputs,a):wire(x,s)
    return n.outputs[0]
def split(a):
    n=nodes.new('ShaderNodeSeparateXYZ');wire(a,n.inputs[0]);return tuple(n.outputs)
def noise(p,scale,detail):
    n=nodes.new('ShaderNodeTexNoise');n.noise_dimensions='3D';wire(p,n.inputs['Vector']);n.inputs['Scale'].default_value=scale;n.inputs['Detail'].default_value=detail
    return n.outputs['Fac']
def cells(p,scale,edge=False):
    n=nodes.new('ShaderNodeTexVoronoi');n.voronoi_dimensions='3D';n.feature='DISTANCE_TO_EDGE' if edge else 'F1'
    wire(p,n.inputs['Vector']);n.inputs['Scale'].default_value=scale
    return n.outputs

def material():
    u,v,_=split(nodes.new('ShaderNodeTexCoord').outputs['UV'])
    t=mul(u,math.tau)
    p=xyz(mul(calc('COSINE',t),.93),mul(sin(t),.93),mul(sub(v,.5),2.18))
    bulk=noise(p,1.94,1.2); medium=noise(p,4.2,2.1)
    helix=add(mul(v,10.2),add(mul(sin(add(t,mul(v,5.1))),1.8),mul(sub(bulk,.45),4.6)))
    dye=mul(.5,add(1.,sin(helix)))
    shear=mul(.5,add(1.,sin(add(mul(helix,1.68),mul(medium,3.8)))))
    red=add(.085,add(mul(smooth(dye,.1,.91),.70),mul(shear,.14)))
    seeds=cells(p,11.8)
    distance=seeds['Distance']
    selection=smooth(split(seeds['Color'])[1],.37,.69)
    beads=sub(1.,smooth(distance,.045,.147))
    edgeRing=sub(1.,smooth(calc('ABSOLUTE',sub(distance,.11)),.009,.030))
    bubbles=mul(selection,add(mul(beads,.77),mul(edgeRing,.18)))
    fracture=cells(p,6.7,True)['Distance']
    trace=mul(sub(1.,smooth(fracture,.009,.038)),smooth(medium,.53,.73))
    green=mul(2.5,add(mul(bubbles,.82),mul(trace,.30)))
    _,f1,f2=split(cells(p,2.63)['Color'])
    border=cells(p,2.63,True)['Distance']
    broadFacet=add(mul(f1,.51),mul(f2,.105))
    brightLine=sub(1.,smooth(border,.016,.081))
    blue=add(.13,add(broadFacet,add(mul(bulk,.21),mul(brightLine,.085))))
    poles=smooth(calc('MINIMUM',v,sub(1.,v)),.028,.137)
    def settle(inside,neutral):return add(neutral,mul(sub(inside,neutral),poles))
    return xyz(settle(red,.48),settle(green,0.),settle(blue,.44))

def png(path,px):
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    scan=b''.join(b'\x00'+row.tobytes() for row in px)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))
                     +chunk(b'IDAT',zlib.compress(scan,9))+chunk(b'IEND',b''))

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    dest=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'/'glass'
    dest.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=2)
    obj=bpy.context.object;obj.scale.y=.5
    m=bpy.data.materials.new('Procedural glass inclusion fields')
    m.use_nodes=True;obj.data.materials.append(m)
    nodes=m.node_tree.nodes;links=m.node_tree.links
    em=nodes.new('ShaderNodeEmission')
    wire(material(),em.inputs[0]);wire(em.outputs[0],nodes.get('Material Output').inputs[0])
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
    q[[0,-1]]=(.48,0.,.44)
    px=np.round(np.clip(q,0,1)*255).astype(np.uint8)
    assert np.array_equal(px[:,0],px[:,-1]) and np.array_equal(px[0],px[-1])
    output=dest/'marble_inclusions.png'
    png(output,px);assert output.stat().st_size<120000
    print(f'INCLUSIONS_PASS {W}x{H} linear RGB, {output.stat().st_size} bytes')
    for i,c in enumerate('RGB'):
        field=px[:,:,i]/255
        print(c,float(field.min()),float(field.max()),float(field.mean()),float(field.std()))
