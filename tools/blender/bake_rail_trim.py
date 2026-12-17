"""Marble Race ornamental rail trim sheets, authored Blender 4.3 Cycles.

blender -b -t 4 --python-exit-code 1 --python bake_rail_trim.py -- art
512 x 256, untagged linear RGB PNG. U is rail length, V is across its profile.
R = pigment/finish; G/B = tangent slope X/Y encoded about .5. No dependencies
beyond Blender's bundled numpy. Inputs are modeled procedural material nodes.
"""
from pathlib import Path
import math
import struct
import sys
import zlib

import bpy
import numpy as np


W, H = 512, 256
THEMES = ("woodworks", "glacier", "forge")
DEST = Path(sys.argv[sys.argv.index("--")+1]) if "--" in sys.argv else Path(__file__).resolve().parents[2]/"assets"/"textures"


class Nodes:
    def __init__(self, tree):
        self.nodes = tree.nodes
        self.link = tree.links.new

    def put(self, socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.link(value,socket)
        else:
            socket.default_value = value

    def fn(self, op, a, b=None):
        n = self.nodes.new("ShaderNodeMath"); n.operation = op
        self.put(n.inputs[0], a)
        if b is not None:
            self.put(n.inputs[1], b)
        return n.outputs[0]

    def sum(self, *terms):
        value = terms[0]
        for x in terms[1:]:
            value = self.fn("ADD",value,x)
        return value

    def mul(self, a, b):
        return self.fn("MULTIPLY",a,b)

    def smooth(self, value, low, high, floor=0.0, ceil=1.0):
        n = self.nodes.new("ShaderNodeMapRange")
        n.clamp = True
        n.interpolation_type = "SMOOTHSTEP"
        for k, item in zip(("Value","From Min","From Max","To Min","To Max"),
                           (value,low,high,floor,ceil),strict=True):
            self.put(n.inputs[k],item)
        return n.outputs[0]

    def xyz(self, x, y, z):
        n = self.nodes.new("ShaderNodeCombineXYZ")
        for a,b in zip("XYZ",(x,y,z),strict=True):
            self.put(n.inputs[a],b)
        return n.outputs[0]

    def noise(self, coord, w, scale, detail, roughness=.56, distortion=0.0):
        n = self.nodes.new("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        for k,item in zip(("Vector","W","Scale","Detail","Roughness","Distortion"),
                          (coord,w,scale,detail,roughness,distortion),strict=True):
            self.put(n.inputs[k],item)
        return n.outputs["Fac"]

    def frost(self, coord, w, scale):
        n = self.nodes.new("ShaderNodeTexVoronoi")
        n.voronoi_dimensions = "4D"
        n.feature = "DISTANCE_TO_EDGE"
        for k,item in zip(("Vector","W","Scale","Randomness"),(coord,w,scale,.89),strict=True):
            self.put(n.inputs[k],item)
        return self.smooth(n.outputs["Distance"],.022,.123,1.0,0.0)

    def band(self, across, center, width, drift=0.0):
        # True periodic profile, without mirroring or padded edge texels.
        theta = self.sum(across, -math.tau*center, drift)
        d = self.fn("SUBTRACT",1.0,self.fn("COSINE",theta))
        low = 1-math.cos(math.tau*width*.38)
        high = 1-math.cos(math.tau*width)
        return self.smooth(d,low,high,1.0,0.0)


def authored_fields(g, uv, theme):
    separate = g.nodes.new("ShaderNodeSeparateXYZ")
    g.link(uv,separate.inputs[0])
    u = g.mul(separate.outputs["X"],math.tau)
    v = g.mul(separate.outputs["Y"],math.tau)
    torus = g.xyz(g.sum(g.fn("COSINE",u),.19+theme*.83),g.sum(g.fn("SINE",u),.29),
                 g.sum(g.fn("COSINE",v),1.44))
    w = g.sum(g.fn("SINE",v),-.39)
    cloud = g.noise(torus,w,2.4,2.1,distortion=.19)
    fleck = g.noise(torus,w,20.0,.8)
    fine = g.noise(torus,w,43.0,.53)

    left = g.band(v,.22,.022)
    right = g.band(v,.73,.021)
    highlights = g.sum(left,right)
    groove = g.sum(g.band(v,.178,.035),g.band(v,.778,.034))
    cap = g.band(v,.46,.225)
    scratch_wave = g.fn("COSINE",g.sum(g.mul(v,25.0),g.mul(u,2.0),
                            g.mul(g.fn("SINE",g.mul(u,2.0)),.34),g.mul(cloud,3.8)))
    scratches = g.mul(g.smooth(scratch_wave,.822,.997),g.smooth(cloud,.40,.73))

    if theme == 0:
        # Brass thread engraved into darker rail-cap timber. Two repeating
        # hairline filigrees run beside the gold inlay, not through the deck.
        braid = g.mul(g.fn("SINE",g.mul(u,9.0)),.070)
        gold = g.sum(g.band(v,.249,.012,braid),g.band(v,.704,.013,g.mul(braid,-1.0)))
        ribbons = g.fn("COSINE",g.sum(g.mul(v,8.0),g.mul(g.fn("SINE",u),.73),
                                     g.mul(cloud,1.94)))
        pigment = g.sum(.395,g.mul(cloud,.105),g.mul(fleck,.061),g.mul(cap,.027),
                        g.mul(ribbons,.027),g.mul(highlights,.185),g.mul(gold,.071),
                        g.mul(groove,-.119),g.mul(scratches,-.031))
        height = g.sum(.43,g.mul(ribbons,.023),g.mul(cloud,.025),g.mul(fleck,.023),
                      g.mul(highlights,.091),g.mul(gold,-.037),g.mul(groove,-.092),
                      g.mul(scratches,-.022))
    elif theme == 1:
        crystal = g.mul(g.frost(torus,w,10.6),g.smooth(cloud,.30,.71,.24,1.0))
        pearl = g.mul(g.smooth(fine,.665,.84),g.smooth(fleck,.40,.76,.14,.95))
        pigment = g.sum(.447,g.mul(cloud,.093),g.mul(fleck,.065),g.mul(cap,.053),
                        g.mul(highlights,.150),g.mul(groove,-.101),g.mul(crystal,.109),
                        g.mul(pearl,.14),g.mul(scratches,-.018))
        height = g.sum(.41,g.mul(cloud,.035),g.mul(fleck,.024),g.mul(highlights,.078),
                      g.mul(groove,-.084),g.mul(crystal,.087),g.mul(pearl,.063))
    else:
        # Foundry: tempering leaves irregular oxide patches below the worn
        # copper shoulders, with smaller hammer and draw marks in the web.
        # Both safety-cap bands are intentionally kept uninterrupted.
        swale = g.noise(torus,w,2.1,2.2,.53,.27)
        hammer = g.noise(torus,w,9.0,1.5,.51)
        web = g.band(v,.49,.282)
        scale = g.smooth(swale,.28,.70,.13,.91)
        broken_oxide = g.mul(web,g.mul(scale,g.smooth(hammer,.31,.74,.32,1.0)))
        hammered = g.smooth(hammer,.26,.74,.09,.94)
        axis = g.sum(g.mul(v,23.0),g.mul(u,2.0),g.mul(cloud,2.3))
        brushed = g.fn("COSINE",axis)
        wear_drift = g.sum(g.mul(g.fn("SINE",u),.087),g.mul(cloud,.095))
        burnish = g.sum(g.band(v,.255,.047,wear_drift),
                        g.band(v,.695,.058,g.mul(wear_drift,-1.0)))
        eaten_edge = g.mul(burnish,g.smooth(swale,.28,.70,.23,.96))
        pigment = g.sum(.395,g.mul(hammered,.094),g.mul(fleck,.036),
                        g.mul(highlights,.176),g.mul(groove,-.142),
                        g.mul(brushed,.023),g.mul(broken_oxide,-.238),
                        g.mul(eaten_edge,.173),g.mul(scratches,-.051))
        height = g.sum(.38,g.mul(hammered,.083),g.mul(fleck,.022),
                       g.mul(highlights,.097),g.mul(groove,-.104),
                       g.mul(broken_oxide,-.054),g.mul(eaten_edge,.064),
                       g.mul(brushed,.022),g.mul(scratches,-.029))
    return pigment,height


def bake(theme):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.device="CPU"
    scene.cycles.samples=2
    scene.render.bake.margin=0
    bpy.ops.mesh.primitive_plane_add(size=2)
    tile=bpy.context.object
    tile.name=f"Periodic {THEMES[theme]} rail UV fixture"
    m=bpy.data.materials.new(f"{THEMES[theme]} rail trim master")
    m.use_nodes=True;tile.data.materials.append(m)
    g=Nodes(m.node_tree);g.nodes.clear()
    tex=g.nodes.new("ShaderNodeTexCoord")
    pigment,height=authored_fields(g,tex.outputs["UV"],theme)
    c=g.nodes.new("ShaderNodeCombineColor")
    for slot,item in enumerate((pigment,height,0.5)):
        g.put(c.inputs[slot],item)
    e=g.nodes.new("ShaderNodeEmission")
    sink=g.nodes.new("ShaderNodeOutputMaterial")
    g.link(c.outputs[0],e.inputs[0]);g.link(e.outputs[0],sink.inputs["Surface"])
    im=bpy.data.images.new("Linear source bake",W,H,alpha=False,float_buffer=True,is_data=True)
    tag=g.nodes.new("ShaderNodeTexImage");tag.image=im;g.nodes.active=tag
    bpy.ops.object.bake(type="EMIT")
    pixels=np.empty(W*H*4,np.float32)
    im.pixels.foreach_get(pixels)
    rgba=pixels.reshape(H,W,4)[::-1].copy()
    pigment=rgba[:,:,0]
    detail=rgba[:,:,1]
    assert np.isfinite(rgba).all() and pigment.std()>.025
    return pigment,detail


def pack(pigment,height,theme):
    pigment=np.clip(.54+(pigment-pigment.mean())*((.108 if theme==2 else .092)/pigment.std()),.27,.87)
    for axis in (0,1):
        height=(np.roll(height,-1,axis)+2*height+np.roll(height,1,axis))*.25
    dx=(np.roll(height,-1,1)-np.roll(height,1,1))*.5
    dy=(np.roll(height,-1,0)-np.roll(height,1,0))*.5
    length=np.hypot(dx,dy)
    gain=(.29 if theme==1 else .27)/np.percentile(length,93)
    weight=gain/np.sqrt(1+(length*gain/.44)**2)
    nx,ny=-dx*weight,-dy*weight
    inverse=1/np.sqrt(1+nx**2+ny**2)
    return np.uint8(np.round(255*np.stack((pigment,.5+.5*nx*inverse,.5+.5*ny*inverse),axis=2)))


def chunk(tag,data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)


def write_rgb(p,rgb):
    prior=np.zeros_like(rgb[0],dtype=np.int16)
    rows=[]
    for row in rgb:
        v=row.astype(np.int16)
        l=np.concatenate((np.zeros((1,3),dtype=np.int16),v[:-1]),axis=0)
        tl=np.concatenate((np.zeros((1,3),dtype=np.int16),prior[:-1]),axis=0)
        pred=l+prior-tl
        a,b,c=abs(pred-l),abs(pred-prior),abs(pred-tl)
        paeth=np.where((a<=b)&(a<=c),l,np.where(b<=c,prior,tl))
        options=[v,v-l,v-prior,v-(l+prior)//2,v-paeth]
        best=min(range(5),key=lambda j:np.abs((options[j]+128)%256-128).sum())
        rows.append(bytes([best])+options[best].astype(np.uint8).tobytes())
        prior=v
    header=struct.pack(">IIBBBBB",W,H,8,2,0,0,0)
    p.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+
        chunk(b"IDAT",zlib.compress(b"".join(rows),9))+chunk(b"IEND",b""))


if __name__=="__main__":
    DEST.mkdir(parents=True,exist_ok=True)
    for i,name in enumerate(THEMES):
        sheet=pack(*bake(i),i)
        path=DEST/f"rail_trim_{name}.png"
        write_rgb(path,sheet)
        print("CYCLES_RAIL_TRIM_PASS",name,sheet.shape,
            np.round(sheet.mean(axis=(0,1))/255,5),path.stat().st_size)
