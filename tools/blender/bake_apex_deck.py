"""Marble Race banked-apex coatings, authored and baked in Blender Cycles 4.x.
blender -b -t 4 -noaudio --python-exit-code 1 --python tools/blender/bake_apex_deck.py -- assets/textures/apex
Packed RGBA PNG: RGB sRGB pigment; A linear normalized material relief.
The V edge repeats by reflection of longitudinal coordinates, preserving seams
between the two physical board halves. A pilot texture is never read by this bake.
"""
import math
from pathlib import Path
import struct
import sys
import tempfile
import zlib
import bpy
import numpy as np

W,H=512,256

def rgb(h):
    def linear(v):
        return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1.,)

class Graph:
    def __init__(self,m):
        self.nodes=m.node_tree.nodes; self.links=m.node_tree.links
    def node(self,key):
        return self.nodes.new(key)
    def wire(self,x,socket):
        if isinstance(x,bpy.types.NodeSocket): self.links.new(x,socket)
        else: socket.default_value=x
    def m(self,op,a,b=0.):
        n=self.node('ShaderNodeMath');n.operation=op
        self.wire(a,n.inputs[0]);self.wire(b,n.inputs[1]);return n.outputs[0]
    def add(self,a,b):return self.m('ADD',a,b)
    def mul(self,a,b):return self.m('MULTIPLY',a,b)
    def sub(self,a,b):return self.m('SUBTRACT',a,b)
    def fract(self,a):return self.m('FRACT',a)
    def abs(self,a):return self.m('ABSOLUTE',a)
    def smooth(self,value,a,b):
        n=self.node('ShaderNodeMapRange'); n.clamp=True;n.interpolation_type='SMOOTHSTEP'
        self.wire(value,n.inputs['Value'])
        n.inputs['From Min'].default_value=a;n.inputs['From Max'].default_value=b
        return n.outputs[0]
    def mix(self,a,b,f):
        n=self.node('ShaderNodeMixRGB')
        self.wire(f,n.inputs[0])
        self.wire(rgb(a) if isinstance(a,str) else a,n.inputs[1]);self.wire(rgb(b) if isinstance(b,str) else b,n.inputs[2])
        return n.outputs[0]
    def scale_rgb(self,a,f):
        n=self.node('ShaderNodeVectorMath');n.operation='SCALE'
        self.wire(a,n.inputs[0]); self.wire(f,n.inputs['Scale']);return n.outputs[0]
    def xyz(self,x,y,z=0.):
        n=self.node('ShaderNodeCombineXYZ')
        for s,v in zip(n.inputs,(x,y,z)):self.wire(v,s)
        return n.outputs[0]
    def noise(self,x,y,scale,detail=2.):
        n=self.node('ShaderNodeTexNoise'); n.noise_dimensions='2D'
        self.wire(self.xyz(x,y),n.inputs['Vector']);n.inputs['Scale'].default_value=scale;n.inputs['Detail'].default_value=detail
        return n.outputs['Fac']
    def cells(self,x,y,scale,distance=False):
        n=self.node('ShaderNodeTexVoronoi'); n.voronoi_dimensions='2D'
        n.feature='DISTANCE_TO_EDGE' if distance else 'F1'
        self.wire(self.xyz(x,y),n.inputs['Vector']);n.inputs['Scale'].default_value=scale
        return n.outputs['Distance' if distance else 'Color']
    def p_line(self,x,center,width):
        return self.sub(1.,self.smooth(self.abs(self.sub(x,center)),width*.48,width))
    def seam(self,x,width):
        p=self.fract(x)
        return self.sub(1.,self.smooth(self.m('MINIMUM',p,self.sub(1.,p)),width*.35,width))

def fields(g):
    uv=g.node('ShaderNodeTexCoord').outputs['UV']
    s=g.node('ShaderNodeSeparateXYZ');g.wire(uv,s.inputs[0])
    x,y=s.outputs['X'],s.outputs['Y']
    phase=g.m('COSINE',g.mul(y,math.tau))
    # Symmetric ends and derivative: both halves can meet without a harsh edge.
    v=g.mul(.5,g.sub(1.,phase))
    d=g.abs(g.sub(x,.5))
    return x,v,d

def wood(g,x,v,d):
    plank=g.mul(x,11.)
    bank=g.m('FLOOR',plank)
    longgrain=g.noise(g.mul(x,36.),g.mul(v,.81),5.4)
    longwaves=g.m('SINE',g.add(g.mul(x,97.),g.mul(g.noise(g.mul(x,25.),v,2.4),7.)))
    timber=g.add(g.mul(longgrain,.66),g.mul(.17,g.add(1.,longwaves)))
    lacquer=g.mix('73513a','bc8a61',g.smooth(timber,.18,.84))
    donor=g.noise(g.mul(bank,.43),.2,1.3,1.)
    lacquer=g.mix(lacquer,'674638',g.mul(g.smooth(donor,.24,.68),.34))
    divisions=g.seam(plank,.038)
    offset=g.fract(g.mul(bank,.471))
    cross=g.seam(g.add(g.mul(v,1.78),offset),.026)
    frame=g.smooth(d,.404,.489)
    boards=g.mix(lacquer,'432e2b',g.mul(g.m('MAXIMUM',divisions,cross),.58))
    herringbone=g.seam(g.add(g.mul(d,42.),g.mul(v,3.8)),.19)
    border=g.mix('533c36','9d734f',g.mul(herringbone,.76))
    pigment=g.mix(boards,border,frame)
    brass=g.m('MAXIMUM',g.p_line(d,.429,.0044),g.p_line(d,.475,.0037))
    pigment=g.mix(pigment,'d3ae7e',g.mul(brass,.92))
    relief=g.add(.41,g.add(g.mul(timber,.12),g.mul(brass,.18)))
    relief=g.sub(relief,g.mul(g.m('MAXIMUM',divisions,cross),.10))
    return pigment,relief

def glacier(g,x,v,d):
    nx=g.mul(x,1.40); ny=g.mul(v,.83)
    cracks=g.cells(nx,ny,6.1,True)
    chisel=g.cells(g.mul(x,2.2),g.mul(v,.95),4.3)
    broad=g.noise(x,g.mul(v,.78),6.3,2.)
    pigment=g.mix('20384f','4f7b92',g.smooth(broad,.16,.84))
    pigment=g.mix(pigment,chisel,.09)
    snow=g.sub(1.,g.smooth(cracks,.012,.075))
    tight=g.sub(1.,g.smooth(cracks,.004,.019))
    pigment=g.mix(pigment,'9ac1ca',g.mul(snow,.34))
    pigment=g.mix(pigment,'1d324a',g.mul(tight,.70))
    frost=g.smooth(d,.405,.498)
    snow_steps=g.seam(g.add(g.mul(d,39.),g.mul(v,3.0)),.25)
    frost_ink=g.mix('456d83','92bdc7',g.add(.20,g.mul(snow_steps,.47)))
    pigment=g.mix(pigment,frost_ink,g.mul(frost,.88))
    rail=g.p_line(d,.450,.0044)
    pigment=g.mix(pigment,'b4d6db',g.mul(rail,.84))
    relief=g.add(.49,g.add(g.mul(broad,.16),g.mul(rail,.11)))
    relief=g.sub(relief,g.mul(tight,.20))
    return pigment,relief

def forge(g,x,v,d):
    coarse=g.noise(g.mul(x,1.7),v,9.1,2.4)
    metal=g.mix('292b34','575355',g.smooth(coarse,.19,.85))
    # Physical long ribs in each darker casting insert, subtle rather than racing arrows.
    ribs=g.add(.5,g.mul(.5,g.m('SINE',g.mul(x,math.tau*43))))
    lanes=g.seam(g.mul(x,9.),.055)
    cut=g.seam(g.add(g.mul(v,2.),g.mul(g.m('FLOOR',g.mul(x,9.)),.43)),.036)
    tint=g.mix(metal,'211f2b',g.mul(g.m('MAXIMUM',lanes,cut),.73))
    tint=g.mix(tint,'676369',g.mul(g.smooth(ribs,.52,.92),.27))
    flange=g.smooth(d,.414,.497)
    orange=g.p_line(d,.470,.0048)
    radial_n=g.fract(g.mul(v,8.4))
    bolt=g.mul(g.p_line(d,.452,.009),g.p_line(radial_n,.4,.10))
    trim=g.mix('54474a','624d46',g.mul(coarse,.77))
    pigment=g.mix(tint,trim,g.mul(flange,.81))
    pigment=g.mix(pigment,'a58064',g.m('MAXIMUM',g.mul(orange,.70),g.mul(bolt,.90)))
    relief=g.add(.42,g.add(g.mul(ribs,.105),g.mul(bolt,.17)))
    relief=g.sub(relief,g.mul(g.m('MAXIMUM',lanes,cut),.11))
    return pigment,relief

def write_png(path,array):
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    # Choose PNG's Sub versus previous-row prediction for each filter row.
    rows=[]; previous=np.zeros_like(array[0])
    for row in array:
        sub=np.subtract(row,np.vstack((np.zeros((1,4),dtype=np.uint8),row[:-1])))
        up=np.subtract(row,previous)
        scores=[np.abs(data.view(np.int8).astype(np.int16)).sum() for data in (sub,up)]
        rows.append((b'\x01'+sub.tobytes()) if scores[0]<scores[1] else (b'\x02'+up.tobytes()))
        previous=row
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,6,0,0,0))
                     +chunk(b'sRGB',b'\x00')+chunk(b'IDAT',zlib.compress(b''.join(rows),9))+chunk(b'IEND',b''))

def bake(builder,name,temp,out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=2)
    obj=bpy.context.object;obj.scale.y=.5
    m=bpy.data.materials.new('Procedural rolled banked turn coating');m.use_nodes=True
    obj.data.materials.append(m)
    g=Graph(m)
    pigment,height=builder(g,*fields(g))
    emission=g.node('ShaderNodeEmission')
    g.wire(emission.outputs[0],g.nodes.get('Material Output').inputs[0])
    bpy.ops.object.camera_add(location=(0,0,2))
    s.camera=bpy.context.object;s.camera.rotation_euler=(0,0,0);s.camera.data.type='ORTHO';s.camera.data.ortho_scale=2.
    s.render.engine='CYCLES';s.cycles.samples=6;s.cycles.use_denoising=False;s.cycles.max_bounces=0
    s.render.resolution_x=W;s.render.resolution_y=H;s.render.resolution_percentage=100
    s.render.image_settings.file_format='OPEN_EXR';s.render.image_settings.color_depth='32'
    outputs=[]
    for field in [pigment,height]:
        g.wire(field,emission.inputs[0])
        s.render.filepath=str(temp);bpy.ops.render.render(write_still=True)
        im=bpy.data.images.load(str(temp),check_existing=False)
        rgba=np.empty(W*H*4,np.float32);im.pixels.foreach_get(rgba)
        outputs.append(rgba.reshape(H,W,4)[::-1].copy())
        bpy.data.images.remove(im)
    albedo=np.clip(outputs[0][:,:,:3],0,1)
    srgb=np.where(albedo<=.0031308,albedo*12.92,1.055*np.power(albedo,1/2.4)-.055)
    height=np.clip(outputs[1][:,:,0],0,1)
    # First/last texels duplicate a matched boundary row so no GPU filtering
    # discontinuity even when mipmapping a reflected copy at the board edge.
    srgb[[0,-1]]=srgb[[0,-1]].mean(axis=0)
    height[[0,-1]]=height[[0,-1]].mean(axis=0)
    rgba=np.round(np.dstack((srgb,height))*255).astype(np.uint8)
    assert np.array_equal(rgba[0],rgba[-1])
    path=out/f'apex_deck_{name}.png'
    write_png(path,rgba)
    print(f'APEX_BAKE_PASS {name}: {W}x{H} RGBA {path.stat().st_size} bytes, height [{height.min():.3f},{height.max():.3f}]')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    output=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'/'apex'
    output.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as work:
        for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
            bake(builder,name,Path(work)/'linear.exr',output)
