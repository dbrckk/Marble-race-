"""Blender 4.3 Cycles: bake three indirect-free overhead lamp masks to linear PNG.
blender -b -t 4 --python bake_lamp_gobos.py -- assets/textures
Map U=side-to-side, V=along the road. Each mask is 192 square, R only.
"""
import math
from pathlib import Path
import struct
import sys
import tempfile
import zlib

import bpy
import numpy as np

N=192

def block(x,y,sx,sy,rot=0,z=3.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x,y,z))
    obj=bpy.context.object
    obj.dimensions=(sx,sy,.06)
    obj.rotation_euler.z=rot
    obj.visible_camera=False

def pattern(i):
    if i==0:
        # Wooden diffuser slats with overlapping branches of shadow.
        for j in range(-4,5):
            block(j*.59,.15+.30*math.sin(j*1.1),.115+.034*(j%3),2.1, .30+.16*math.cos(j))
        for x,y,turn in [(-1.6,.64,-.42),(-.78,-.53,.81),(.26,.65,-.67),(1.05,-.28,.53),(1.72,.44,-.58)]:
            block(x,y,.23,.70,turn,z=3.06)
            block(x+.15,y-.30,.15,.61,turn-.47,z=3.13)
    elif i==1:
        # Precise frosted prism tiles, with interrupted diagonal joins.
        for j in range(-4,5):
            block(j*.63,0,.065,3.8,.18)
        for j in range(-3,4):
            block(0,j*.57,3.9,.070,-.24,z=3.08)
        for x,y in [(-.72,.7),(.41,-.5),(1.55,.3)]:
            block(x,y,.085,.77,-.65,z=3.14)
    else:
        # Open metal honeycomb honey cells form a diffuser; keep cross bars narrow.
        r=.365
        for row in range(-3,4):
            for col in range(-4,5):
                x=(col+.5*(row%2))*r*math.sqrt(3)
                y=row*1.5*r
                for a in range(3):
                    t=math.pi*(a/3+1/6)
                    block(x+math.cos(t)*r*.865,y+math.sin(t)*r*.865,r*1.025,.064,t+math.pi*.5)
        for j in [-1,1]:
            block(j*.9,0,.072,3.5,-.35,z=3.13)

def save_png(path, p):
    def chunk(tag, data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    scan=b''.join(b'\x00'+row.tobytes() for row in p)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,0,0,0,0))+chunk(b'IDAT',zlib.compress(scan,9))+chunk(b'IEND',b''))

def bake(i, path, temp):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.world=bpy.data.worlds.new('No ambient light for diffuser')
    s.world.use_nodes=True
    s.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=0.
    bpy.ops.mesh.primitive_plane_add(size=28)
    obj=bpy.context.object
    m=bpy.data.materials.new('Unit diffuse receiver')
    m.use_nodes=True
    nodes=m.node_tree.nodes
    surface=nodes.new('ShaderNodeBsdfDiffuse')
    surface.inputs['Color'].default_value=(1,1,1,1)
    m.node_tree.links.new(surface.outputs[0],nodes.get('Material Output').inputs[0])
    obj.data.materials.append(m)
    bpy.ops.object.camera_add(location=(0,0,10))
    s.camera=bpy.context.object
    s.camera.rotation_euler=(0,0,0)
    s.camera.data.type='ORTHO'
    s.camera.data.ortho_scale=9.0
    bpy.ops.object.light_add(type='AREA',location=([.16,-.16,.08][i],0,6.8))
    light=bpy.context.object
    light.rotation_euler=(0,0,0)
    light.data.energy=3600
    light.data.shape='DISK'
    light.data.size=[.23,.20,.25][i]
    pattern(i)
    s.render.engine='CYCLES'
    s.cycles.samples=96
    s.cycles.use_denoising=False
    s.cycles.max_bounces=0
    s.render.resolution_x=s.render.resolution_y=N
    s.render.resolution_percentage=100
    s.render.image_settings.file_format='OPEN_EXR'
    s.render.image_settings.color_depth='32'
    s.render.filepath=str(temp)
    bpy.ops.render.render(write_still=True)
    image=bpy.data.images.load(str(temp),check_existing=False)
    rgba=np.empty(N*N*4,dtype=np.float32)
    image.pixels.foreach_get(rgba)
    p=rgba.reshape(N,N,4)[::-1,:,0].copy()
    assert p.max()>0.05, p.max()
    x,z=np.meshgrid(np.linspace(-1,1,N),np.linspace(-1,1,N))
    # Measured spotlight diaphragm and smooth, zero-bordered attenuation;
    # broad source stays readable after filtering by the runtime mip chain.
    radius=np.sqrt((x*1.05)**2+(z*1.05)**2)
    feather=np.clip((1-radius)/.54,0,1)
    feather=feather**2*(3-2*feather)
    p=np.clip(p/np.quantile(p[feather>.7],.97),0,1)*feather
    q=np.round(255*p).astype(np.uint8)
    save_png(path,q)
    assert np.max([q[0].max(),q[-1].max(),q[:,0].max(),q[:,-1].max()])==0
    print(f'LAMP_BAKE_PASS {path.name} {N}x{N} mean={q.mean()/255:.3f} footprint={np.count_nonzero(q)} bytes={path.stat().st_size}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    output=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'
    output.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        for i,name in enumerate(('woodworks','glacier','forge')):
            bake(i,output/f'overhead_gobo_{name}.png',Path(work)/'linear.exr')
