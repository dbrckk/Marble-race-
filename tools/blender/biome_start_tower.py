"""Original Marble Race paired starting towers, Blender 4.3 Z up, negative Y front.
Run: blender -b --python biome_start_tower.py -- assets/models
"""
import json, struct, sys
from pathlib import Path
import math
import bpy

sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def profile(name, side, outline, front, back, bevel, face, side_paint, rim):
    # Corresponding offset rings give a bright controlled chamfer without UV seams.
    cx=sum(x for x,z in outline)/len(outline)
    cz=sum(z for x,z in outline)/len(outline)
    m=len(outline)
    points=[]
    for y,inset in [(front,bevel),(front+bevel,0),(back-bevel,0),(back,bevel)]:
        for x,z in outline:
            d=max(math.hypot(cx-x,cz-z),.06)
            points.append((side*(6.10+x+(cx-x)*inset/d),y,z+(cz-z)*inset/d))
    # With a positive CCW x/z outline, its front outward normal points -Y.
    orientation=sum(outline[i][0]*outline[(i+1)%m][1]-outline[(i+1)%m][0]*outline[i][1] for i in range(m))
    faces=[tuple(range(m)),tuple(reversed(range(3*m,4*m)))]; colors=[face,face]
    for j in range(3):
        for i in range(m):
            k=(i+1)%m
            faces.append((j*m+k,j*m+i,(j+1)*m+i,(j+1)*m+k))
            colors.append(rim if j!=1 else side_paint)
    if orientation*side<0:
        faces=[tuple(reversed(f)) for f in faces]
    verts=[]; polygons=[]
    for f in faces:
        start=len(verts); verts.extend(points[i] for i in f)
        polygons.append(tuple(range(start,len(verts))))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],polygons); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    kit._finish(obj,name,face,0)
    paint=mesh.color_attributes['Paint'].data
    for polygon,color in zip(mesh.polygons,colors):
        for i in polygon.vertices:
            paint[i].color=kit._rgba(color)

def block(name,side,x,z,depth,w,height,thickness,color,bevel=0,angle=0):
    return kit.box(name,(side*(6.10+x),-depth,z),(w,thickness,height),color,bevel,(0,side*angle,0))

def badge(name,side,x,z,depth,r,thickness,color,sides):
    return kit.cylinder(name,(side*(6.10+x),-depth,z),r,thickness,color,sides,0,(math.pi/2,0,0))

def annulus(name,side,x,z,depth,r,ir,color,sides):
    points=[]
    for rad in [r,ir]:
        points+= [(side*(6.10+x)+rad*math.cos(j*math.tau/sides),-depth,z+rad*math.sin(j*math.tau/sides)) for j in range(sides)]
    faces=[(j,(j+1)%sides,(j+1)%sides+sides,j+sides) for j in range(sides)]
    m=bpy.data.meshes.new(name); m.from_pydata(points,[],faces);m.update()
    o=bpy.data.objects.new(name,m); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    kit._finish(o,name,color,0)

def socket(side,edge,trim):
    profile('Contrasting timing pocket, behind lens bottoms',side,[(-.29,2.18),(.29,2.18),(.39,2.33),(.39,3.32),(.28,3.51),(-.28,3.51),(-.39,3.33),(-.39,2.33)],-.341,-.137,.034,'292631','3d3340',edge)
    for z in [3.17,2.83,2.49]:
        annulus('No-collision timing lens receiver',side,0,z,.366,.188,.161,trim,10)
    for x in [-.27,.27]:
        block('Tall pod outline inlay',side,x,2.83,.347,.047,.92,.026,edge)

def wood(side):
    profile('Laminated oak clockworks, carved outer upright',side,[(-.45,0),(.93,0),(1.21,.23),(1.25,1.15),(1.20,2.1),(1.46,3.47),(1.40,4.52),(1.05,4.82),(-.19,4.74),(-.43,4.21),(-.40,3.38),(-.28,2.0),(-.40,.74)],-.283,.39,.072,'ad7649','51382b','d29258')
    profile('Contrasting angled timber crown bracket',side,[(-.18,3.58),(.04,3.70),(.65,3.75),(1.30,4.42),(1.40,4.32),(.91,3.59),(.22,3.52)],-.324,-.24,.031,'7b533a','523725','d39d67')
    block('Deep foot socket',side,.39,.16,.03,1.56,.31,.93,'624330',.050)
    block('Bright lower mullion',side,.45,1.23,.322,.11,1.50,.057,'d7a364',.012,-.18)
    block('Deep lower recessed channel',side,.80,1.4,.314,.32,1.83,.038,'655240',.017,-.12)
    center=(.53,4.37)
    gear=[]
    for i in range(10):
        for j in range(4):
            t=(i+j*.25)*math.tau/10
            r=.87 if j in [1,2] else .75
            gear.append((center[0]+r*math.cos(t),center[1]+r*math.sin(t)))
    kit.prism('Forged brass10-tooth clock bezel',[(side*(6.1+x),z) for x,z in gear],-.433,-.22,'ce9350',0)
    badge('Deep blue-black enamel dial',side,*center,.449,.665,.044,'385557',16)
    annulus('Wide gold machined dial lip',side,*center,.477,.652,.551,'f0c07e',16)
    annulus('Narrow copper datum ring',side,*center,.478,.50,.470,'c28a4f',14)
    block('Dial hand minutes',side,.61,4.50,.495,.059,.36,.038,'f3c878',0,.52)
    block('Dial hand hours',side,.46,4.40,.501,.068,.25,.057,'f3c878',0,-1.16)
    badge('Dial hand pin',side,*center,.527,.095,.044,'eed098',8)
    for x in (-.19,.96):
        badge('Brass fastening ends',side,x,.22,.465,.083,.045,'dfab69',6)
    socket(side,'976845','e6ba76')

def glacier(side):
    block('Reinforced ice lab boot',side,.45,.16,.025,1.69,.31,.97,'496780',.048)
    profile('Deep massive quartz core',side,[(-.43,.30),(.68,.30),(.91,1.53),(.71,2.80),(.72,3.57),(.42,4.79),(-.08,5.30),(-.40,4.58),(-.47,3.67),(-.38,1.69)],-.253,.42,.089,'6ba9b9','38627d','a1d9e2')
    profile('Hollow-looking outer separated crystal fin',side,[(.71,.31),(1.29,.48),(1.56,1.80),(1.52,3.62),(1.19,4.92),(.96,4.33),(1.07,3.31),(.95,1.60)],-.231,.367,.094,'4a8ba6','355773','79bfd1')
    profile('Pale calved ice face',side,[(-.40,4.35),(-.08,5.20),(.29,4.71),(.40,3.91),(.08,3.61),(-.14,3.84)],-.452,-.246,.050,'b6dfe5','5ca1b4','d8ebef')
    profile('Blue cut into crown',side,[(.22,3.73),(.49,3.85),(.36,4.72),(.19,4.88),(.28,4.33)],-.442,-.244,.031,'67adbe','5a8eac','b6dce5')
    profile('Dark fractured vertical face',side,[(.93,1.21),(1.42,1.75),(1.43,3.30),(1.22,4.47),(1.19,3.17),(1.25,2.29)],-.369,-.226,.036,'396d8a','426a88','6aabc0')
    profile('Pearlescent compressed foot',side,[(-.29,.55),(.39,.57),(.50,1.72),(.32,1.97),(-.14,1.31)],-.337,-.249,.025,'a2c6cd','577f97','b0d7e1')
    for x in [-.23,1.10]:
        badge('Cold boot fastener',side,x,.18,.472,.083,.05,'a3ccd7',6)
    socket(side,'56869c','c0e0e5')

def forge(side):
    block('Cast oxidized frame foot',side,.51,.17,.03,1.91,.34,1.04,'6b514b',.060)
    profile('Dark broad armour under the main exhaust',side,[(-.43,.30),(.59,.30),(.67,1.68),(.62,2.69),(.64,3.63),(.52,4.56),(.34,4.72),(-.28,4.71),(-.41,4.47),(-.42,3.58),(-.34,2.50)],-.267,.445,.069,'93634f','523f46','bc8b65')
    profile('Outer copper radiator frame',side,[(.55,.29),(1.25,.34),(1.47,1.49),(1.41,2.74),(1.53,3.99),(1.49,5.03),(.83,5.03),(.74,4.67),(.80,3.62),(.68,2.71),(.73,1.77)],-.234,.417,.047,'7c584b','5b3e40','c19269')
    block('Upper cast chimney head',side,1.136,4.98,.055,.87,.23,.90,'ac7352',.044)
    block('Lower stacked duct collar',side,.10,4.48,.078,1.17,.23,.87,'af7759',.045)
    block('Dark open-looking gas grille backing',side,.087,3.995,.315,.79,.64,.161,'3c3438',.029)
    for x in [-.20,-.059,.082,.223,.364]:
        block('Chamfered hanging metal grille fin',side,x,3.995,.41,.074,.526,.075,'c98966',0,-.08)
    for z in (.72,1.06,1.4,1.74):
        block('Heavy forged copper stiffeners',side,.19,z,.322,.64,.105,.102,'be8761',0,.12)
    block('Axial copper feed on outer stack',side,1.12,3.61,.290,.127,2.18,.115,'d09669',.020,.039)
    for x in [-.22,1.17]:
        badge('Round steel flange bolt',side,x,.22,.531,.078,.050,'e1a777',6)
    socket(side,'916147','e6ad76')

def export(stem):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='StartTowerPair'
    obj.data.name=stem
    obj.data.materials.clear(); obj.data.materials.append(kit.MATERIAL)
    for p in obj.data.polygons: p.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    for p in obj.data.polygons:
        pts=[obj.data.vertices[i].co for i in p.vertices]
        assert all(v.x>0 for v in pts) or all(v.x<0 for v in pts)
        assert all(5.59999<=abs(v.x)<=7.70001 and -.00001<=v.z<=5.40001 for v in pts),(stem,pts)
    out=destination/f'{stem}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=out.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length]); prim,=gltf['meshes'][0]['primitives']
    tris=gltf['accessors'][prim['indices']]['count']//3
    assert tris<=1600 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gltf.get('textures'),(stem,tris)
    print(f'START_TOWER_PASS {stem}: {tris} triangles; {len(data)} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        kit.reset(); kit.MATERIAL.name='Start gantry paint'
        for side in (-1,1): builder(side)
        export('start_tower_'+name)
