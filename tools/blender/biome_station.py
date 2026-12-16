"""Marble Race Glacier research/Forge foundry workstations, original Blender geometry.
blender -b -t 2 --python biome_station.py -- assets/models
Blender Z-up maps to Godot Y-up, negative Y is the race-facing side.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit
from bridge_common import rail

def loft(name,center,rings,n,colors,axis=(0,0,1),phase=0.):
    """Faceted axial profile, including interior lips and deflected mineral strata."""
    t=Vector(axis).normalized(); u=Vector((1,0,0)); v=t.cross(u)
    points=[]
    for r,h,*offset in rings:
        x,y=offset if offset else (0.,0.)
        points.extend([Vector(center)+t*h+u*(x+r*math.cos(phase+i*math.tau/n))+v*(y+r*math.sin(phase+i*math.tau/n))
                       for i in range(n)])
    faces=[tuple(reversed(range(n)))]; inks=[colors[0]]
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            ink=colors[j]; inks.append(ink[i%len(ink)] if isinstance(ink,tuple) else ink)
    faces.append(tuple(range((len(rings)-1)*n,len(rings)*n))); inks.append(colors[-1])
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(points[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    kit._finish(o,name,colors[0],0)
    layer=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,inks):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c

def base(ice):
    kit.box('Machined anchor bed',(0,0,.12),(2.62,1.66,.27),'3e6278' if ice else '53414c',.060)
    kit.box('Upper bolted bearing plate',(0,0,.315),(2.29,1.46,.17),'739bab' if ice else '997255',.035)

def bar(name,a,b,w,d,color,bevel=.012):
    return rail(name,a,b,w,d,color,bevel)

def ice_scope():
    base(True)
    for x,y in [(-.98,-.38),(.98,-.38),(0,.57)]:
        bar('Nickel survey tripod leg',(x,y,.39),(x*.24,y*.20,3.54),.23,.29,'74a7b8',.027)
        bar('Inner dark tripod belt',(x*.86,y*.86,.78),(x*.73,y*.73,1.37),.29,.34,'3e6e90',0)
    for p,q in [((-.67,-.29,1.31),(.67,-.29,1.31)),((-.67,-.29,1.31),(0,.38,1.31)),((.67,-.29,1.31),(0,.38,1.31))]:
        bar('Triangular stabilization spokes',p,q,.094,.10,'95bfca',0)
    kit.box('Faceted optical yoke',(0,0,3.50),(.83,.71,.40),'4b6c8b',.046)
    loft('Frosted survey objective, recessed dark pupil',(0,0,4.14),
         [(.66,-.48),(.82,-.38),(.83,-.17),(.81,.25),(.85,.45),(.72,.57),(.72,.75),(.57,.84),(.55,.74),(.43,.64),(.18,.65)],
         12,['527c95','5b88a5','78afc0','a6d0d5','3c6080','789fb1','d0e2e4',
            '56849b','29455f',('689fb8','9cc8d2','4e779e','6b91b6'),'415c81'],(0,-1,0))
    kit.box('Side instrument calibration boss',(.82,-.22,4.06),(.21,.30,.34),'adc6cc',.022)

def ice_sample():
    base(True)
    loft('Pressure cleaved opal specimen',(0,0,0),[(.39,.40),(.67,.58),(.70,1.98),(.61,3.03,-.12,.025),
            (.55,3.94,.085,-.04),(.43,4.65,.18,-.07),(.19,5.25,.25,-.11),(.019,5.79,.30,-.10)],
        6,['578699',('5d9bb4','8bc1ce','3d769a','88b4bf','549bb2','73b5c3'),
            ('92cbd1','a9d8db','5a8fae','74b4c6','5f98ac','84bcce'),
            ('64a6bd','b9dbe0','4c93aa','7fb4c4','5090a4','c0e0df'),
            ('afdae1','cce6e9','85b9cf','a6d6d9','89bfce','d2e8e4'),
            ('b1d5e0','d9ecef','92c4d6','abd7dd','99cee0','dae8ec'),
            'bbdfe3','cce8eb'],phase=.22)
    loft('Secondary calved shard',(-.55,.14,0),[(.25,.38),(.36,.6),(.27,2.1,-.12,0),(.14,3.25,-.18,.08),(.01,4.21,-.19,.079)],
        5,['466d87','7bb7c8','518ea5','a3d1d8','c5e1e4'])
    for side in (-1,1):
        bar('Inclined titanium triangular jig',(side*1.12,-.54,.45),(side*.46,-.50,3.66),.182,.23,'8ab7c8',.020)
        bar('Rear carbon steel sampling support',(side*.97,.50,.45),(side*.47,-.37,3.63),.19,.23,'496b83',.016)
        bar('Clamping shoe at pressure station',(side*.61,-.58,2.91),(side*.43,-.58,3.45),.263,.29,'b3ced3',.015)
    kit.box('Banded front bracing stay',(0,-.55,1.33),(1.72,.21,.162),'8aafbf',.023)

def ice_coolant():
    base(True)
    for side in (-1,1):
        x=side*.62
        loft('Ceramic-titanium coolant pressure vessel',(x,0,0),[(.36,.41),(.49,.54),(.52,.75),(.49,.99),(.49,3.58),
                (.51,3.78),(.48,4.05),(.39,4.23),(.25,4.40),(.19,4.55)],
            10,['5c839d','91b5c0','587f9b','6d9da9','5b88a1','9ac5d0','739aaa','a9c9cf','c3e0e1','819eac'])
        for z in [1.32,3.20]:
            loft('Bright machined ring shoulder',(x,0,z),[(.48,-.063),(.518,.006),(.48,.082)],
                8,['8fb5c3','d3e7e5','abcbd1'])
        bar('Outer tank saddle',(side*1.12,-.48,.44),(side*.48,-.47,1.68),.25,.27,'54758e',.016)
    kit.box('Shared square-bore coolant header',(0,0,4.44),(1.66,.42,.26),'8db9c4',.037)
    kit.box('Frost blue bench valve',(0,0,4.59),(.31,.52,.33),'a7cdd5',.030)

def forge_crucible():
    base(False)
    for side in (-1,1):
        bar('Primary dark cast tipping frame',(side*1.10,-.27,.41),(side*.78,.14,4.40),.28,.34,'755652',.021)
        bar('Upper copper hook shoulder',(side*.83,.14,3.79),(side*.46,0,4.72),.24,.39,'b67b50',.028)
        bar('Lower diagonal support',(side*1.09,-.26,.54),(side*.72,.51,1.83),.17,.23,'63474b',0)
        loft('Pivotal crucible clamp',(side*.64,.22,2.87),
            [(.19,-.56),(.27,-.41),(.27,-.21),(.20,-.16)],8,
            ['93614d','d09665','884f43','b37553'],(0,-1,0))
    kit.box('Overhead forged tension crosshead',(0,0,4.72),(1.70,.47,.32),'9e694c',.045)
    loft('Hollow copper-lined melting pot',(0,0,0),[
        (.303,1.62),(.438,1.70),(.67,1.92),(.865,2.37),(.97,2.91),(.986,3.28),
        (1.04,3.38),(1.03,3.52),(.885,3.56),(.80,3.41),(.755,3.11),(.36,2.43)],
        12,['6c4a49','a26448','765655',('75534e','5b4249','91654f','63464d'),
            '78534f','cb8857','a46848','edaa6b','ac6c48','633e3b','492d35','52333a'])
    kit.box('Dark inspection nameplate casting',(0,-.919,2.66),(.66,.16,.29),'93674f',.019)

def forge_quench():
    base(False)
    kit.box('Quench radiator pressure shell',(0,.07,1.98),(1.58,.85,2.61),'725557',.080)
    kit.box('Coolant-dark face pocket',(0,-.402,1.97),(1.41,.148,2.19),'463742',.032)
    for z in [1.12,1.44,1.76,2.08,2.40,2.72]:
        kit.box('Broad actual quench plate vane',(0,-.56,z),(1.26,.27,.112),'c28c63',.019,(.16,0,0))
    for side in [-1,1]:
        bar('Bronze high pressure return column',(side*1.07,-.04,.41),(side*1.07,-.034,3.92),.285,.36,'a87557',.033)
        bar('Angular crown pipe elbow',(side*1.07,-.034,3.92),(side*.59,-.033,4.55),.254,.34,'b5845d',.019)
        for z in [1.04,3.19]:
            kit.box('Bolted pipe collar',(side*1.07,-.038,z),(.39,.45,.16),'b08b73',0)
    kit.box('Top bronze pressure header',(0,-.033,4.55),(1.26,.36,.29),'b38663',.035)

def forge_stacks():
    base(False)
    for side,top in [(-1,4.27),(1,5.53)]:
        x=side*.64
        loft('Unequal hollow cast exhaust stack',(x,0,0),[
            (.40,.40),(.563,.43),(.553,.61),(.425,.77),(.355,top-1.11),(.386,top-.87),
            (.479,top-.77),(.504,top-.60),(.472,top-.42),(.485,top-.08),(.437,top),
            (.292,top),(.28,top-.35),(.265,top-.53)],8,[
            '6e514e','90674e','a57654','674e53',('755556','60464e','835c54','634950','957361'),
            '96644b','ba8259','835752','91654e','ab825f','d6a77a','6e4b46','3f2f36','3f333d'])
        for z in [1.32,2.02]:
            loft('Machined copper jacket collar',(x,0,z),[(.42,-.084),(.457,-.036),(.457,.055),(.414,.09)],
                8,['8d5847','bb7f54','895848','a47155'])
    kit.box('Cast interstack structural yoke',(0,-.29,2.60),(1.60,.53,.30),'a57756',.033)
    kit.box('Forward herald-free mounting key',(0,-.61,2.59),(1.15,.22,.141),'654951',0)

def export(name,height):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name='BiomeStation';o.data.name=name
    o.data.materials.clear();o.data.materials.append(kit.MATERIAL)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    pts=[v.co for v in o.data.vertices]
    assert all(abs(x)<=1.32001 and abs(y)<=1.09001 and math.hypot(x,y)<=1.95 and -.01501<=z<=height+.00001 for x,y,z in pts),(name,[(round(min(v[i] for v in pts),4),round(max(v[i] for v in pts),4)) for i in range(3)])
    file=destination/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=850 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(name,tris)
    print(f'STATION_PASS {file.name}: {tris} tris {len(data)} bytes; height {max(v.z for v in pts):.3f}, radius {max(math.hypot(v.x,v.y) for v in pts):.3f}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,height,builder in [('glacier_0',4.99,ice_scope),('glacier_1',5.79,ice_sample),('glacier_2',4.755,ice_coolant),
                                ('forge_0',4.88,forge_crucible),('forge_1',4.70,forge_quench),('forge_2',5.53,forge_stacks)]:
        kit.reset();kit.MATERIAL.name='Environmental station baked paint'
        builder();export('station_'+name,height)
