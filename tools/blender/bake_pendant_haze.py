"""Marble Race lens haze silhouettes from real Blender Cycles spot/volume renders.
blender -b -t 4 -noaudio --python-exit-code 1 --python tools/blender/bake_pendant_haze.py -- assets/textures/pendant_haze
Outputs 256x256 L8 linear luminance, with the lamp at V=0 and depth 5.2m at V=1.
U spans -4.4..+4.4m. Use the channel as additive intensity, never white RGB alpha.
"""
import math
from pathlib import Path
import struct
import sys
import tempfile
import zlib
import bpy
import numpy as np
from mathutils import Vector

W=256
H_RAW=152
H=256

def save_png(path,p):
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    scan=b''.join(b'\x00'+row.tobytes() for row in p)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,0,0,0,0))
                     +chunk(b'IDAT',zlib.compress(scan,9))+chunk(b'IEND',b''))

def spotlight(name,x,z,energy,angle,blend,soft,x_lean=0):
    bpy.ops.object.light_add(type='SPOT',location=(x,0,z))
    o=bpy.context.object;o.name=name
    o.rotation_euler=Vector((x_lean,0,-1)).to_track_quat('-Z','Y').to_euler()
    data=o.data
    data.energy=energy
    data.spot_size=math.radians(angle)
    data.spot_blend=blend
    data.shadow_soft_size=soft

def wood():
    spotlight('Warm single hemispherical pendant',0,1.04,2050,83,.70,.28)

def glacier():
    for i,x in enumerate((-.71,-.24,.24,.71)):
        spotlight('Partitioned prismatic cold bulb',x,.465,720 if i in (0,3) else 640,
                  32 if i in (0,3) else 28,.66,.095,x*.25)

def forge():
    for x in (-.65,.65):
        spotlight('Copper hooded paired pendant',x,.63,1520,46,.58,.13,x*.18)

def gaussian(p,sigma=1.38):
    radius=math.ceil(sigma*3)
    steps=np.arange(-radius,radius+1)
    w=np.exp(-.5*(steps/sigma)**2)
    w=(w/w.sum()).astype(np.float32)
    return np.apply_along_axis(lambda line: np.convolve(line,w,'same'),0,
           np.apply_along_axis(lambda line: np.convolve(line,w,'same'),1,p))

def smooth(t):
    t=np.clip(t,0.,1.); return t*t*(3.-2.*t)

def bake(name,builder,temp,out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.world=bpy.data.worlds.new('Black no-ambient light studio'); s.world.use_nodes=True
    s.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=0.
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,-2.61))
    atmosphere=bpy.context.object;atmosphere.name='Finite dust-filled hall'
    atmosphere.dimensions=(11.6,6.6,5.30)
    m=bpy.data.materials.new('Homogeneous suspended fine atmosphere')
    m.use_nodes=True
    nodes=m.node_tree.nodes; output=nodes.get('Material Output')
    scattering=nodes.new('ShaderNodeVolumeScatter')
    scattering.inputs['Density'].default_value=.173
    scattering.inputs['Anisotropy'].default_value=.37
    scattering.inputs['Color'].default_value=(.82,.82,.82,1)
    for link in list(output.inputs['Surface'].links):m.node_tree.links.remove(link)
    m.node_tree.links.new(scattering.outputs['Volume'],output.inputs['Volume'])
    atmosphere.data.materials.append(m)
    builder()
    bpy.ops.object.camera_add(location=(0,-16,-2.6))
    s.camera=bpy.context.object
    s.camera.rotation_euler=(math.pi/2,0,0)
    s.camera.data.type='ORTHO'
    s.camera.data.ortho_scale=8.8
    s.render.engine='CYCLES';s.cycles.samples=192;s.cycles.use_denoising=False
    s.cycles.max_bounces=2
    s.cycles.volume_bounces=1
    s.render.resolution_x=W;s.render.resolution_y=H_RAW;s.render.resolution_percentage=100
    s.render.image_settings.file_format='OPEN_EXR';s.render.image_settings.color_depth='32'
    s.render.filepath=str(temp)
    bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(str(temp),check_existing=False)
    rgba=np.empty(W*H_RAW*4,np.float32);im.pixels.foreach_get(rgba)
    q=rgba.reshape(H_RAW,W,4)[::-1,:,0].copy()
    assert q.max()>1e-4
    q=gaussian(q)
    q=np.stack([np.interp(np.linspace(0,H_RAW-1,H),np.arange(H_RAW),v) for v in q.T],axis=1)
    u,v=np.meshgrid(np.linspace(-1,1,W),np.linspace(0,1,H))
    # Art diaphragm shaping: mostly physical cone, with velvet falloff for
    # a closed game billboard and optically lifted lower half.
    vignette=1-smooth((np.abs(u)-.74)/.26)
    sink=1-smooth((v-.52)/.48)
    seal=smooth(v/.017)
    linear=np.power(np.maximum(q,0.),.72)*vignette*sink*seal
    robust=np.quantile(linear,.997)
    linear=np.clip(linear/(robust*1.14),0,1)
    mask=np.round(linear*255).astype(np.uint8)
    assert np.max([mask[:,0].max(),mask[:,-1].max(),mask[-1].max()])==0
    file=out/f'pendant_haze_{name}.png'
    save_png(file,mask)
    print(f'PENDANT_HAZE_PASS {name}: {W}x{H} L8 {file.stat().st_size} bytes, peak {mask.max()} mean {mask.mean():.2f}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    output=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'/'pendant_haze'
    output.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
            bake(name,builder,Path(work)/'volume.exr',output)
