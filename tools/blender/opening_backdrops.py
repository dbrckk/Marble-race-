"""Original modelled panorama plates for the Marble Race opening apertures.

blender --background --threads 4 --python-exit-code 1 \
    --python opening_backdrops.py -- /tmp/mr-intro/art
"""
import bpy
import math
import random
import sys
from pathlib import Path
from mathutils import Vector

OUT = Path(sys.argv[sys.argv.index("--")+1]) if "--" in sys.argv else Path(__file__).resolve().parents[2]/"assets"/"textures"/"opening"
WIDTH, HEIGHT = 768, 384
MATS={}


def linear(value):
    return value/12.92 if value<=.04045 else ((value+.055)/1.055)**2.4


def color(code):
    return tuple(linear(int(code[i:i+2],16)/255) for i in [0,2,4])+(1,)


def mix(a,b,t):
    return "".join(f"{round(int(a[i:i+2],16)*(1-t)+int(b[i:i+2],16)*t):02x}" for i in [0,2,4])


def material(code):
    if code not in MATS:
        m=bpy.data.materials.new(code);m.use_nodes=True
        n=m.node_tree.nodes;n.clear()
        e=n.new("ShaderNodeEmission");e.inputs[0].default_value=color(code)
        m.node_tree.links.new(e.outputs[0],n.new("ShaderNodeOutputMaterial").inputs[0])
        MATS[code]=m
    return MATS[code]


def mesh(name,verts,faces,code):
    m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o)
    m.materials.append(material(code));return o


def slab(name, profile, y, depth, code):
    count=len(profile)
    v=[(x,z_y,z) for z_y in (y,y+depth) for x,z in profile]
    f=[list(range(count)),list(reversed(range(count,2*count)))]+[
        (i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count)]
    return mesh(name,v,f,code)


def box(name,x,y,width,depth,base,h,code):
    return slab(name,[(x-width/2,base),(x+width/2,base),(x+width/2,base+h),(x-width/2,base+h)],y,depth,code)


def sky(top, horizon, glow, sun_x, sun_z, strength=.65):
    panel=slab("Nontransparent sky behind the miniature",[(-20,-8),(20,-8),(20,17),(-20,17)],28,.08,top)
    m=bpy.data.materials.new("Graded sky");m.use_nodes=True;panel.data.materials[0]=m
    n=m.node_tree.nodes; n.clear(); l=m.node_tree.links
    pos=n.new("ShaderNodeNewGeometry"); split=n.new("ShaderNodeSeparateXYZ"); l.new(pos.outputs["Position"],split.inputs[0])
    remap=n.new("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value=1.1; remap.inputs["From Max"].default_value=11
    l.new(split.outputs["Z"],remap.inputs["Value"])
    gradient=n.new("ShaderNodeMixRGB"); gradient.inputs[1].default_value=color(horizon); gradient.inputs[2].default_value=color(top)
    l.new(remap.outputs[0],gradient.inputs[0])
    dist=n.new("ShaderNodeVectorMath");dist.operation="DISTANCE";dist.inputs[1].default_value=(sun_x,28,sun_z)
    l.new(pos.outputs["Position"],dist.inputs[0])
    halo=n.new("ShaderNodeMapRange"); halo.interpolation_type="SMOOTHSTEP"
    halo.inputs["From Min"].default_value=.08;halo.inputs["From Max"].default_value=7.8
    halo.inputs["To Min"].default_value=strength;halo.inputs["To Max"].default_value=0
    l.new(dist.outputs["Value"],halo.inputs["Value"])
    blend=n.new("ShaderNodeMixRGB");blend.inputs[2].default_value=color(glow)
    l.new(gradient.outputs[0],blend.inputs[1]);l.new(halo.outputs[0],blend.inputs[0])
    light=n.new("ShaderNodeEmission");l.new(blend.outputs[0],light.inputs[0])
    l.new(light.outputs[0],n.new("ShaderNodeOutputMaterial").inputs[0])


def profile(h,phase,amp):
    return [(x,h+amp*(math.sin(.31*x+phase)+.43*math.sin(.63*x-phase))) for x in range(-16,17)]


def ridge(name, y, h, phase, amp, tone):
    crest=profile(h,phase,amp)
    slab(name,[(-16,-5),(16,-5)]+list(reversed(crest)),y,2,tone)


def cedar(x,y,ground,h,w,tone):
    # Three tapered solid branches in a continuous recognisable silhouette.
    box("Cedar trunk",x,y,w*.18,.23,ground,h*.37,mix(tone,"382a23",.21))
    levels=[(.19,.57,.60),(.34,.50,.76),(.52,.38,1)]
    for i,(base,half,top) in enumerate(levels):
        dx=w*(i-1)*.063
        slab("Cedar bough",[(x-w*half,ground+h*base),(x+dx-h*.019,ground+h*top),
             (x+w*half,ground+h*(base+.04)),(x,ground+h*(base+.085))],y-.02*i,.15,tone)


def wood():
    sky("61483a","bd8858","d0a06c",-5.3,6.9,.68)
    ridge("Copper distant ridge",18,4.0,1.3,1.0,"956e4e")
    ridge("Amber middle ridge",13,3.55,3.0,.62,"786047")
    rng=random.Random(826)
    for index,(y,h,phase,amp,tone) in enumerate([(10.8,2.14,1.54,.34,"605039"),(6.6,1.24,2.37,.52,"4c4934"),(2.4,.61,.8,.39,"393c2c")]):
        ridge("Forest floor",y+.55,h,phase,amp,tone)
        for i in range(25 if index<2 else 17):
            x=-14+i*(28/(24 if index<2 else 16))+rng.uniform(-.35,.35)
            base=h+amp*(math.sin(.31*x+phase)+.43*math.sin(.63*x-phase))-.15
            height=rng.uniform(1.0,2.55)+index*.34
            if index==2 and abs(x)<4: height*=.63
            cedar(x,y+rng.uniform(-.22,.25),base,height,rng.uniform(.61,1.14),
                  mix(tone,"817052",rng.uniform(.02,.24)))
    ridge("Foreground low hill",.6,.01,2.9,.39,"303429")


def peak(y, x, z, width, body, light, shade, snow):
    h=z-1.6
    verts=[(x-width,y+.55,-2),(x-width*.62,y+.19,1.3),(x-width*.31,y,2.82),
           (x-width*.17,y+.17,1.10+h*.69),(x,y+.32,z),
           (x+width*.29,y+.20,1.30+h*.52),(x+width*.58,y,2.36),
           (x+width,y+.3,-2),(x-.33,y-.42,1.10),(x+.42,y-.72,2.41+h*.29)]
    o=mesh("Asymmetrical glacial ridge",verts,
           [(0,1,2,8),(2,3,4,8),(4,5,9,8),(5,6,9),(6,7,8,9),(7,0,8)],body)
    for c in [light,shade]:o.data.materials.append(material(c))
    for poly,index in zip(o.data.polygons,[0,1,2,0,1,2],strict=True):poly.material_index=index
    # Snowline models the exposed ridge rather than a glowing white outline.
    slab("Wind-carved snow rib",[(x-width*.169,1.10+h*.69),(x,z),
        (x+width*.29,1.30+h*.52),(x+width*.13,2.30+h*.45),
        (x-.19,2.02+h*.58),(x-width*.109,2.42+h*.48)],y-.11,.06,snow)


def glacier():
    sky("34526e","799fba","a0bacb",4.0,7.3,.42)
    ridge("Pale glacial horizon",22,4.55,3.1,.71,"7291a8")
    peak(16,-8.4,8.2,6.5,"647f9b","7f9bb1","55718d","9bb5c7")
    peak(15,1.5,8.93,8.5,"537591","7e9eb3","476a87","9ebccd")
    peak(12,9.9,6.32,7.7,"486981","63859c","3d5d78","7c9daf")
    peak(8,-5.17,6.75,7.7,"3d6581","6a96ac","36546e","91b7c8")
    peak(5,6.8,5.63,9.7,"355d77","517c95","2e4963","769eb3")
    ridge("Low windswept snowbank",2.5,1.4,3.9,.66,"3a5f75")
    ridge("Foreground glacial valley",.4,.42,1.7,.45,"314b63")


def building(x,y,w,b,h,body,cap,variant):
    profile=[(x-w/2,b),(x+w/2,b),(x+w/2,b+h*.79),(x+w*.21,b+h),(x-w*.29,b+h),(x-w/2,b+h*.84)]
    slab("Pressed furnace hall",profile,y,.85,body)
    if variant%2==0:
        box("Squared air shaft",x-w*.13,y+.24,w*.38,.41,b+h*.8,h*.68,body)
        box("Air shaft cowl",x-w*.13,y+.16,w*.49,.64,b+h*1.41,h*.10,cap)
    else:
        width=w*.26
        for sign in (-1,1):
            box("Casting stack",x+sign*w*.23,y+.15,width,.38,b+h*.73,h*.77,body)
            box("Stack collar",x+sign*w*.23,y+.08,width*1.37,.49,b+h*1.47,h*.13,cap)
    for i in range(3):
        at=x+w*(i*.21-.21)
        box("Muted furnace window",at,y-.022,w*.097,.022,b+h*.21,h*.13,cap)


def forge():
    sky("553b43","ad6346","c2784b",3.9,6.5,.75)
    ridge("Industrial haze",25,4.36,3.2,.51,"926158")
    rng=random.Random(327)
    for idx,(y,b,body,cap) in enumerate([(20,1.6,"79504c","895a4f"),(14,1.12,"694449","9d614d"),(8,.63,"53373f","995e48"),(3,.25,"42303a","81513e")]):
        for i in range(8):
            x=-14.6+i*4.12+rng.uniform(-.85,.85)
            width=rng.uniform(2.4,3.8);h=rng.uniform(1.68,3.44)
            if idx==3 and abs(x)<4: h*=.67
            height=b+rng.uniform(-.23,.23)
            building(x,y+rng.uniform(-.15,.22),width,height,h,
                     mix(body,cap,rng.uniform(0,.14)),cap,idx+i)
    ridge("Low charcoal silhouette",.24,-.03,1.1,.23,"362931")


def render(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=6
    scene.cycles.use_denoising=False
    scene.cycles.max_bounces=1
    scene.view_settings.view_transform="Standard"
    scene.render.resolution_x=WIDTH;scene.render.resolution_y=HEIGHT
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.image_settings.color_mode="RGB"
    scene.render.image_settings.compression=87
    cam=bpy.data.cameras.new("Panoramic plate")
    obj=bpy.data.objects.new("Panoramic plate",cam)
    scene.collection.objects.link(obj)
    scene.camera=obj
    obj.location=(0,-20,5.4)
    obj.rotation_euler=Vector((0,1,0)).to_track_quat("-Z","Y").to_euler()
    cam.type="ORTHO";cam.ortho_scale=24
    build()
    OUT.mkdir(parents=True,exist_ok=True)
    scene.render.filepath=str(OUT/f"opening_{name}.png")
    bpy.ops.render.render(write_still=True)
    print("MARBLE_OPENING_BACKDROP_PASS",name,len(scene.objects),scene.render.filepath)


if __name__=="__main__":
    for name,build in [("woodworks",wood),("glacier",glacier),("forge",forge)]:
        render(name,build)
