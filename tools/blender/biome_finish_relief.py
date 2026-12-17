"""Marble Race sculpted arrival trophies, original Blender geometry.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_finish_relief.py -- assets/models/finish_relief
Blender (x,-depth,z) maps to Godot (x,z,depth); origin is finish wall face.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit
from biome_station import loft

def shield(name,outline,back,front,color,bevel=.025):
    return kit.prism(name,outline,-front,-back,color,bevel)

def block(name,x,z,depth,sx,sz,dy,color,bevel=0,angle=0):
    return kit.box(name,(x,-depth,z),(sx,dy,sz),color,bevel,(0,angle,0))

def mirror(outline,side):
    return [(x*side,z) for x,z in outline]

def gems(name,outline,apex,base,shoulder,glass):
    """Vertex-colored actual cut plane facets on the front of the trophy."""
    n=len(outline)
    x0,z0,depth=apex
    points=[(x,-base,z) for x,z in outline]+[
        (x0+(x-x0)*.72,-shoulder,z0+(z-z0)*.72) for x,z in outline]+[(x0,-depth,z0)]
    faces=[tuple(reversed(range(n)))]; inks=[glass[0]]
    for i in range(n):
        k=(i+1)%n
        faces.append((i,k,k+n,i+n));inks.append(glass[i%len(glass)])
        faces.append((i+n,k+n,2*n));inks.append(glass[(i+2)%len(glass)])
    area=sum(outline[i][0]*outline[(i+1)%n][1]-outline[(i+1)%n][0]*outline[i][1] for i in range(n))
    if area<0:faces=[f[::-1] for f in faces]
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(points[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o
    kit._finish(o,name,glass[0],0)
    layer=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,inks):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c

def wood():
    back=[(-5.17,-.37),(-4.83,-.76),(-3.17,-1.03),(-1.78,-1.80),(-1.03,-2.14),
          (1.03,-2.14),(1.78,-1.8),(3.17,-1.03),(4.83,-.76),(5.17,-.37),
          (4.91,.46),(3.16,1.04),(1.62,1.36),(.92,1.94),(-.92,1.94),
          (-1.62,1.36),(-3.16,1.04),(-4.91,.46)]
    shield('Scrolled oak and walnut trophy crest',back,.055,.207,'5e473f',.080)
    for side in (-1,1):
        wing=[(1.46,1.31),(3.03,1.07),(4.79,.53),(4.98,.15),(4.65,.23),(3.08,.79),(1.51,1.06)]
        shield('Long brushed brass upper mantle',mirror(wing,side),.195,.402,'b6885e',.047)
        wing=[(1.57,-1.61),(2.93,-.95),(4.79,-.67),(4.84,-.45),(3.0,-.71),(1.60,-1.40)]
        shield('Lower laminated bronze fillet',mirror(wing,side),.185,.304,'a27657',.033)
        for j in range(3):
            block('Walnut radial wing recess',side*(2.85+j*.52),.06+j*.062,.23,.39,.41-j*.06,.102,
                '81624d',0,.18*side)
    loft('Milled brass stopwatch case',(0,0,-.08),[
        (1.49,.18),(1.68,.275),(1.76,.380),(1.714,.469),(1.58,.535),
        (1.43,.563),(1.37,.499),(1.30,.483)],24,
        ['7d624b','aa7f55','c69a66','8d654b','d7ad73','af8257','62534e','426563'],(0,-1,0))
    block('Stopwatch knurled crown',0,1.95,.375,.63,.54,.39,'a77f59',0)
    block('Stopwatch polished extension',0,2.14,.433,.72,.28,.42,'d4a871',0)
    for i in range(12):
        t=i*math.tau/12
        block('Dial tick embossed onto actual outer plate',math.sin(t)*1.045,-.08+math.cos(t)*1.045,.512,
              .077 if i%3 else .132,.14 if i%3 else .232,.038,'d8bd8e',0,t)
    for xy,ang,long,w,ink in [((.23,.25),.57,.79,.119,'f2d3a1'),((-.232,.025),-1.11,.63,.155,'deb07c')]:
        block('Cast analog chronograph hand',xy[0],xy[1],.583,w,long,.060,ink,0,ang)
    loft('Stopwatch central riveted hand axle',(0,0,-.08),[(.11,.52),(.18,.56),(.16,.655),(.12,.67)],10,
         ['87654e','b28c64','e6c691','edcb97'],(0,-1,0))

def glacier():
    back=[(-5,-.29),(-4.53,-.78),(-2.87,-1.02),(-1.96,-1.65),(-.93,-2.12),(0,-2.38),
          (.93,-2.12),(1.96,-1.65),(2.87,-1.02),(4.53,-.78),(5,-.29),(4.84,.60),
          (3.17,1.07),(1.81,1.54),(.77,2.0),(0,2.34),(-.77,2.0),(-1.81,1.54),(-3.17,1.07),(-4.84,.60)]
    shield('Layered glacial trophy with deeply tinted base',back,.056,.214,'30485d',.070)
    inner=[(0,-2.02),(1.55,-1.19),(2.12,-.14),(1.67,1.03),(0,1.87),
           (-1.67,1.03),(-2.12,-.14),(-1.55,-1.19)]
    shield('Fractured polar metal face frame',inner,.183,.346,'6995ad',.062)
    inner=[(x*.867,z*.867) for x,z in inner]
    shield('Dark blue inner focal field',inner,.339,.40,'36546d',.041)
    for side in (-1,1):
        for j in range(3):
            x=2.14+j*.81
            profile=[(x,-.66+j*.09),(x+.34,-.14+j*.11),(x+.82,.52+j*.02),
                     (x+.26,.25+j*.03),(x-.19,.06)]
            gems('Outboard cut crystal fragments',mirror(profile,side),(side*(x+.28),.04+j*.102,.471),.19,.33,
                ('73acc0','5592b2','98c3ce','6399b6','aad5d9'))
    for i in range(6):
        angle=i*math.tau/6
        s,c=math.sin(angle),math.cos(angle)
        def twist(p):
            x,z=p
            return x*c+z*s,z*c-x*s
        clip=[(-.18,.27),(-.27,.85),(-.17,1.19),(0,1.71),(.19,1.19),(.31,.91),(.185,.29)]
        x,z=twist((.014,.82))
        gems('White calved facet on six-ray ice flowering flake',
             [twist(p) for p in clip],(x,z,.684),.387,.534,
             ('8bbdcc','d1edf1','a3d8e3','4f8eab','c0e0e6','74b4cd','b8e3e5'))
        for direction in (-1,1):
            wing=[(direction*.12,.59),(direction*.52,.91),(direction*.59,1.18),(direction*.42,1.13),(direction*.21,.92)]
            x,z=twist((direction*.31,.91))
            gems('Split crystalline branch',[twist(p) for p in wing],(x,z,.582),.40,.474,
                 ('548ba9','a8d5df','b6e0e1','7bb3c5','7fbac8'))
    gems('Cut hexagonal snow center',[(-.36,-.20),(0,-.46),(.36,-.20),(.36,.20),(0,.46),(-.36,.2)],
         (0,.05,.730),.45,.65,('96cfdb','c2e9ed','568aa8','c7e9ed','b1deea','d6eef0'))

def forge():
    back=[(-5.11,-.74),(-4.77,-1.05),(-3.12,-1.07),(-2.32,-1.66),(-1.55,-2.06),
          (1.57,-2.06),(2.32,-1.66),(3.12,-1.07),(4.77,-1.05),(5.11,-.74),
          (5.11,.64),(4.77,.97),(2.85,1.29),(1.54,1.82),(-1.54,1.82),(-2.85,1.29),(-4.77,.97),(-5.11,.64)]
    shield('Foundry cast backing layer',back,.06,.214,'4e4149',.088)
    for side in (-1,1):
        profile=[(2.28,-.73),(4.62,-.80),(4.84,-.55),(4.84,.49),(4.60,.71),(2.48,1.03),(2.21,.79)]
        shield('Beveled forced induction vent with offset wing',mirror(profile,side),.19,.439,'9e6d55',.049)
        profile=[(2.43,-.52),(4.47,-.60),(4.64,-.42),(4.64,.35),(4.49,.50),(2.59,.78),(2.43,.63)]
        shield('Vented stock dark cavity',mirror(profile,side),.422,.486,'3a323a',.033)
        for j in range(4):
            block('Copper lamellar register wing fins',side*(3.52+.036*j),-.40+.243*j,.518,
                 1.89-.064*j,.080,.098,['bb8a6c','956452','bb886b','ce9973'][j],0,.045*side)
        for x,z in [(4.76,-.60),(4.71,.53),(2.52,.83)]:
            block('Cast visible hex insert housing',side*x,z,.47,.13,.14,.12,'d0ad88',0)
    footing=[(-1.54,-1.82),(1.54,-1.82),(1.77,-1.52),(1.22,-1.36),(-1.22,-1.36),(-1.77,-1.52)]
    shield('Anvil plinth with sculpted foot',footing,.207,.506,'9d735d',.070)
    shape=[(-1.71,-1.51),(1.77,-1.51),(1.73,-1.31),(.95,-1.15),(.66,-.83),
           (.61,-.58),(1.10,-.27),(1.87,.01),(2.18,.44),(2.14,.73),(.49,.74),
           (.32,1.12),(-1.92,1.12),(-2.22,.93),(-2.20,.46),(-1.87,.23),(-.96,.16),
           (-.66,-.33),(-.61,-.78),(-.86,-1.10),(-1.62,-1.30)]
    shield('Solid forged anvil main sculpture',shape,.311,.715,'ad795f',.079)
    shape=[(-2.16,.83),(-1.87,1.09),(.30,1.10),(.45,.76),(2.13,.718),(2.09,.555),(.27,.58),(.17,.79),(-1.98,.77)]
    shield('Polished copper anvil working top',shape,.709,.743,'d5a580',.010)
    shape=[(-.71,-1.07),(.72,-1.06),(1.03,-1.32),(-.98,-1.34)]
    shield('Dark mark on foot of anvil',shape,.712,.734,'78534f',.010)

def export(stem):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name='FinishRelief';o.data.name=stem
    o.data.materials.clear();o.data.materials.append(kit.MATERIAL)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    pts=[v.co for v in o.data.vertices]
    assert all(abs(x)<=5.5 and .0<=-y<=.75001 and abs(z)<=2.45001 for x,y,z in pts),(stem,[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)])
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=1200 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(stem,tris)
    print(f'FINISH_RELIEF_PASS {file.name}: {tris} tris {len(data)} bytes; thickness {max(-v.y for v in pts):.3f}m')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'finish_relief'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        kit.reset();kit.MATERIAL.name='Arrival trophy baked paint'
        builder();export('finish_relief_'+name)
