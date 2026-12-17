"""Marble Race compact results trophies (original Blender scene per biome).
blender -b -t 6 -noaudio --python-exit-code 1 --python tools/blender/bake_podium_trophies.py -- assets/textures
Outputs transparent 320x320 sRGB PNG, no external dependencies besides Blender.
"""
from pathlib import Path
import math,sys,struct,zlib
import bpy
from mathutils import Vector

def color(h):
    def linear(v):return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1.,)

def material(name,h,metal,rough):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=color(h)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    return m

def fit(obj,mat,width=.0):
    obj.data.materials.append(mat)
    if width:
        b=obj.modifiers.new('Machined highlight bevel','BEVEL');b.width=width;b.segments=2
        try:
            n=obj.modifiers.new('Weighted interior normals','WEIGHTED_NORMAL');n.keep_sharp=True
        except RuntimeError: pass
    return obj

def box(name,at,dim,mat,b=.04,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at)
    o=bpy.context.object;o.name=name;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler=rot;return fit(o,mat,b)

def disc(name,at,r,d,mat,n=36,rot=(0,0,0),b=.028):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=d,location=at)
    o=bpy.context.object;o.name=name;o.rotation_euler=rot
    return fit(o,mat,b)

def rail(name,a,b,w,d,mat,bevel=.024):
    a,b=Vector(a),Vector(b)
    r=(b-a).to_track_quat('Z','Y').to_euler()
    return box(name,(a+b)*.5,(w,d,(b-a).length),mat,bevel,r)

def annulus(name,at,r,w,mat,n=46):
    bpy.ops.mesh.primitive_torus_add(major_segments=n,minor_segments=12,
        major_radius=r,minor_radius=w,location=at,rotation=(math.pi/2,0,0))
    o=bpy.context.object;o.name=name
    for p in o.data.polygons:p.use_smooth=True
    return fit(o,mat)

def plinth(mat,rim,plate):
    box('Trophy pedestal wide foot',(0,0,.165),(2.38,1.76,.33),mat,.099)
    box('Wide exposed signature metal seam',(0,0,.342),(2.24,1.63,.105),rim,.035)
    box('Top plinth casting',(0,0,.454),(2.03,1.52,.185),mat,.056)
    box('Blank decorative nameplate (no lettering)',(0,-.887,.187),(.84,.079,.123),plate,.026)

def wood():
    oak=material('Oiled walnut low-polish','885139',.16,.33)
    deep=material('Deep copper patina','593738',.48,.37)
    gold=material('Brass milled stopwatch alloy','ddaa63',.64,.24)
    light=material('Inlaid pale brass','f5d399',.46,.24)
    teal=material('Deep blue-green enamel dial','27595b',.36,.22)
    plinth(oak,gold,light)
    for side in (-1,1):
        rail('Split trophy cradle arm',(side*.67,.15,.46),(side*.95,.03,1.97),.25,.285,deep,.042)
        rail('Bright brass girder face',(side*.67,-.013,.55),(side*.91,-.085,1.84),.13,.14,gold,.025)
    rot=(math.pi/2,0,0)
    disc('Heavy stopwatch case',(0,.04,1.99),1.01,.37,deep,44,rot,.065)
    disc('Beveled enamel dial',(0,-.19,1.99),.884,.105,teal,48,rot,.023)
    annulus('Inlaid brass stopwatch glass bezel',(0,-.236,1.99),.875,.068,gold)
    annulus('Fine pale outer steel fillet',(0,-.166,1.99),.974,.025,light)
    for i in range(12):
        t=i*math.tau/12
        box('Embossed dial tick',(math.sin(t)*.712,-.251,1.99+math.cos(t)*.712),
            (.041,.040,.076 if i%3 else .129),light,.013,(0,t,0))
    rail('Minute hand crosses face',(0,-.286,1.99),(.361,-.286,2.52),.104,.061,light,.016)
    rail('Hour hand crosses face',(0,-.301,1.99),(-.389,-.301,2.09),.13,.059,gold,.018)
    disc('Hand bearing',(0,-.344,1.99),.107,.11,gold,20,rot,.022)
    box('Knurled chronograph stop button',(0,.04,3.01),(.40,.30,.264),deep,.049)
    disc('Broad brass winding knob',(0,.04,3.16),.276,.144,gold,16,b=.021)

def mineral(name,at,tops,n,mats):
    points=[]
    for z,r,x,y in tops:
        points.extend([(at[0]+x+r*math.cos(j*math.tau/n),at[1]+y+r*math.sin(j*math.tau/n),z) for j in range(n)])
    faces=[tuple(reversed(range(n)))]; inks=[0]
    for j in range(len(tops)-1):
        for i in range(n):
            k=(i+1)%n;faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            inks.append((j*2+i*3)%len(mats))
    at_n=(len(tops)-1)*n
    faces.append(tuple(range(at_n,at_n+n)));inks.append(len(mats)-1)
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(points,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
    for m in mats:mesh.materials.append(m)
    for p,i in zip(mesh.polygons,inks):p.material_index=i

def glacier():
    blue=material('Cold metallic cobalt pedestal','375f76',.51,.25)
    steel=material('Pale laboratory titanium','96c4ce',.48,.21)
    a=material('Frosted turquoise cleave','a7e0e3',.24,.19)
    b=material('Deep teal mineral','3889aa',.33,.26)
    c=material('Soft blue opal veil','6fbfd2',.21,.19)
    d=material('Struck white glacier mineral','d4f3ec',.17,.23)
    e=material('Dark sapphire facet','3a638b',.43,.23)
    plinth(blue,steel,a)
    disc('Tall octagonal trophy socket',(0,0,.66),.83,.33,blue,8,b=.044)
    disc('Titanium mineral cradle lock ring',(0,0,.82),.79,.141,steel,8,b=.038)
    mineral('Main blue white scalene cleavage trophy',(-.21,0),[(.79,.45,0,0),(1.15,.59,-.06,0),
         (1.66,.59,-.10,.043),(2.30,.52,-.19,.01),(2.52,.42,-.22,.01),(3.10,.29,-.28,.022),(3.355,.018,-.40,.07)],
         6,[b,c,e,a,d])
    mineral('Secondary open split mineral fin',(.41,.20),[(.78,.41,0,0),(1.33,.40,.03,0),
         (1.89,.36,.19,.05),(2.29,.26,.23,.070),(2.62,.02,.30,.10)],5,[b,a,e,c,d])
    mineral('Near glinting short crystal',(.29,-.41),[(.81,.20,0,0),(1.26,.27,.12,0),
         (1.79,.18,.18,-.045),(1.98,.02,.27,-.04)],5,[e,c,b,d,a])
    for side in (-1,1):
        rail('Prism support legs',(side*.73,.03,.69),(side*.52,.085,1.39),.104,.125,steel,.033)

def forge():
    iron=material('Gunmetal cast body','42434c',.66,.26)
    warm=material('Hammered rose bronze','bd7955',.57,.23)
    amber=material('Copper polished medallion edge','e5aa66',.51,.22)
    black=material('Deep steel enamel recess','42323a',.48,.24)
    brass=material('Satin brass cast emblem','f3bf78',.44,.22)
    plinth(iron,warm,amber)
    for side in (-1,1):
        rail('Dark cast angled medallion support',(side*.79,.04,.48),(side*.64,.05,1.65),.37,.38,iron,.05)
        rail('Copper stress band on medallion support',(side*.79,-.205,.56),(side*.63,-.225,1.54),.146,.092,warm,.024)
    r=(math.pi/2,0,0)
    disc('Deep twelve-cast-facet medallion plate',(0,.08,2.01),1.077,.405,warm,16,r,.071)
    disc('Large deep oxidized steel medallion backing',(0,-.177,2.01),.936,.121,black,20,r,.029)
    annulus('Thick polished copper outer rim',(0,-.234,2.01),.914,.080,amber)
    annulus('Forged dark inner rim',(0,-.239,2.01),.762,.035,warm)
    for i in range(10):
        t=i*math.tau/10
        disc('Ten cast metal rivets following beveled rim',(math.sin(t)*.839,-.292,2.01+math.cos(t)*.839),.044,.067,amber,12,r,.014)
    # A dimensional emblem rather than baked text projected onto the front.
    box('Raised anvil base',(0,-.323,1.54),(.94,.26,.139),brass,.044)
    box('Raised anvil waist',(0,-.316,1.775),(.39,.24,.397),warm,.083)
    box('Raised anvil main working surface',(-.095,-.329,2.115),(1.13,.24,.31),brass,.066)
    rail('Beveled forward anvil horn',(.35,-.32,2.08),(.712,-.32,2.20),.19,.21,brass,.047)
    box('Furnace sipe along base',(0,-.309,.53),(1.24,.16,.154),warm,.04)

def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()

def stage(name,out):
    s=bpy.context.scene
    bpy.ops.object.camera_add(location=(4.5,-11.6,6.1))
    camera=bpy.context.object;aim(camera,(0,0,1.50))
    camera.data.type='ORTHO';camera.data.ortho_scale=3.97
    s.camera=camera
    for origin,energy,tint,size in [((-3.9,-4.8,6.3),740,(1,.89,.75),4.7),
             ((5.5,-2.8,4.4),865,(.74,.90,1),3.7),((0.,4.7,5.1),1040,(.88,.97,1),5.2),
             ((-3.8,-1.7,1.8),240,(1,.92,.79),2.6)]:
        bpy.ops.object.light_add(type='AREA',location=origin);o=bpy.context.object
        o.data.energy=energy;o.data.color=tint;o.data.shape='DISK';o.data.size=size
        aim(o,(0.,0.,1.40))
    s.world=bpy.data.worlds.new('Studio fill');s.world.use_nodes=True
    s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.24,.28,.31,1)
    s.world.node_tree.nodes.get('Background').inputs[1].default_value=.65
    s.render.engine='CYCLES';s.cycles.samples=48;s.cycles.use_denoising=False;s.cycles.max_bounces=4
    s.render.film_transparent=True
    s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.render.image_settings.compression=87
    s.render.resolution_x=s.render.resolution_y=320;s.render.resolution_percentage=100
    s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
    s.view_settings.exposure=.35
    file=out/f'podium_{name}.png';s.render.filepath=str(file)
    bpy.ops.render.render(write_still=True)
    print(f'PODIUM_PASS {name}: {file.stat().st_size} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    output=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'ui'/'result_trophies'
    output.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        builder();stage(name,output)
