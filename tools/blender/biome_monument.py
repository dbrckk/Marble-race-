"""Marble Race sculpted principal monuments, Blender Z-up to Godot Y-up.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_monument.py -- assets/models/signature
Uses the common vertex-paint tools, without textures or physics geometry.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit
from bridge_common import rail
from biome_station import loft

def block(name,xyz,dimensions,ink,bevel=0,rot=(0,0,0)):
    return kit.box(name,xyz,dimensions,ink,bevel,rot)

def square_loft(name,sections,inks):
    points=[]
    for z,x,fr,back in sections:
        points.extend([(-x,-fr,z),(x,-fr,z),(x,back,z),(-x,back,z)])
    faces=[(3,2,1,0)]; colors=[inks[0]]
    for j in range(len(sections)-1):
        for i in range(4):
            k=(i+1)%4
            faces.append((j*4+i,j*4+k,(j+1)*4+k,(j+1)*4+i))
            tint=inks[j]
            colors.append(tint[i%len(tint)] if isinstance(tint,tuple) else tint)
    p=(len(sections)-1)*4
    faces.append((p,p+1,p+2,p+3));colors.append(inks[-1])
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(points[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o
    kit._finish(o,name,inks[0],0)
    colors_data=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,colors):
        c=kit._rgba(h)
        for i in polygon.vertices: colors_data[i].color=c

def mill():
    square_loft('Battered heritage stone cellar',[(-5.8,.87,.82,.84),(-5.38,.95,.89,.93),
        (-4.94,.87,.84,.83),(-3.00,.79,.78,.85),(-2.66,.93,.91,.98),(-2.30,.98,.89,1.03),(-2.15,.85,.82,1.02)],
        ['897f6f','a29378',('827466','8b7d67','7a7063','938474'),'aa9b80','817264','a2937a','786855'])
    square_loft('Square oak mill taper and eave boards',[(-2.16,.85,.79,.99),(-1.78,.87,.82,1.03),
        (-1.53,.81,.76,.98),(-.28,.74,.62,.94),(.62,.67,.462,.94),(1.38,.62,.427,.93),
        (1.55,.65,.442,.97)],['634637','936445','aa784d',('ae8258','a47b53','996b45','bd8b5a'),
        ('9f7456','74513c','956d4a','9e7044'),'8d5f42','b1855c'])
    kit.prism('True pitched Dutch copper roof',[(-.92,1.54),(-.89,1.70),(-.47,2.38),(0,2.93),(.44,2.44),(.87,1.67),(.92,1.54)],
        -.445,1.04,'6b594a',.017)
    for side in (-1,1):
        rail('Copper standing seam gable edge',(side*.86,-.45,1.63),(0,-.45,2.92),
            .069,.06,'d29a65',0)
        rail('Copper standing seam rear edge',(side*.86,1.04,1.63),(0,1.04,2.92),
            .054,.06,'b3825d',0)
        for y in (.16,.65):
            rail('Copper sloped roofing seam',(side*.86,y,1.64),(0,y,2.91),.046,.043,'a87752',0)
        rail('X-braced oak timber', (side*.62,-.772,-1.62),(-side*.50,-.595,-.32),.14,.11,'6e4836',.018)
        block('Vertical shutter edge',(side*.35,-.653,-.66),(.105,.14,.56),'c38b54',.014)
    block('Deep bay glass and window muntin',(0,-.662,-.63),(.64,.165,.53),'496361',.035)
    block('Brass central sash',(.0,-.754,-.64),(.056,.035,.43),'b69b6b')
    block('Sheltering copper lintel',(0,-.84,-.297),(1.14,.65,.12),'bd8e57',.029,(.27,0,0))
    block('Tall timber door mounted at foundation',(0,-.825,-1.51),(.50,.125,1.18),'6c4a35',.021)
    block('Pale timber bollard frame',(0,-.852,-2.16),(.61,.26,.115),'cfa576',.022)
    block('Flat glazed hub bearing, clear of rotating blades',(0,-.414,2.47),(.47,.118,.47),'a58259',.022)
    for side in (-1,1):
        block('Side ochre window casing',(side*.76,.38,-.47),(.12,.52,.56),'be975c',.015)
        block('Side dark window recess',(side*.825,.39,-.47),(.032,.383,.407),'4d5e60')

def glacier():
    loft('Layered host rock pedestal',(0,0,0),[(.88,-6.38),(.98,-5.95,-.04,.02),(.81,-5.17,-.08,-.03),
        (.85,-4.88,.01,.04),(.70,-3.82,-.09,.025),(.99,-3.33,-.01,.03), (1.16,-2.82,.03,0),
        (1.33,-2.49,.08,.08),(1.08,-2.22,-.03,.095)],8,
        ['3d596f','526b85','89a8b7','4a627d','6e8f9e','5a788d','8caeb8','547487','abbec1'],phase=.18)
    loft('Leaning primary cleavage slab',(0,0,0),[(.62,-2.60,-.15,.13),(.67,-2.19,-.25,.126),(.68,-1.62,-.29,.10),
        (.65,-1.39,-.34,.08),(.54,-.62,-.40,.01),(.49,-.14,-.43,-.02),
        (.48,.23,-.46,-.08),(.41,.70,-.47,-.15),(.39,1.15,-.52,-.18),(.30,2.23,-.56,-.22),(.019,3.04,-.61,-.27)],
       7,['496d84','568ba7',('badddf','bae0e6','75b4cc','cae8e9'),
        ('74abc2','548eab','73b0c1','8bb8c5'),'5390ad',('b5dbde','bfcde6','9dced8','cef0e9'),
        '6da7bd','a0cfd6','abcfd9','d1edf1','dff0f4'],phase=.23)
    loft('Split pale crown on uphill flank',(0,0,0),[(.48,-2.58,.44,.28),(.52,-1.87,.55,.31),(.57,-1.31,.58,.34),
        (.52,-.73,.63,.36),(.44,-.38,.70,.38),(.40,-.05,.72,.39),(.32,.43,.83,.44),
        (.27,1.26,.90,.48),(.026,2.49,.97,.45)],6,
        ['496f8a','5b88a6',('98bfd4','8bbdd1','a0cbdb','4c93af'),
        '9cc6d5','bbdce3','72a9c5','90bacd','c8e5e9','deecee'],phase=.12)
    loft('Small tilted blue-violet vein',(0,0,0),[(.31,-2.47,-.03,-.69),(.31,-1.76,-.06,-.70),(.26,-1.25,0,-.81),
        (.20,-.77,.04,-.92),(.12,.01,.13,-.98),(.015,.72,.20,-1.03)],5,
        ['506e92','7d9bb8','a2c9d7','7488b1','b1dbe5','bedbe4'],phase=.3)
    loft('Cyan mineral fan shoulders',(0,0,0),[(.31,-2.48,1.02,-.35),(.34,-2.25,1.04,-.38),
        (.27,-1.79,1.10,-.44),(.017,-.90,1.19,-.45)],5,
        ['4a6982','74adc1','99d1db','bad7e5'],phase=.12)

def forge():
    square_loft('Cast anvil load-bearing mount',[(-6.,.90,.82,.90),(-5.55,.98,.92,.95),
        (-5.2,.88,.84,.88),(-3.12,.78,.77,.78),(-2.68,.99,.90,1.02),(-2.34,1.13,.91,1.07)],
        ['594951','75564e','574750','a36e56','6b5150','906f5b'])
    square_loft('Split main cast service bay',[(-2.34,1.05,.84,1.02),(-1.91,1.12,.86,.98),
        (-1.76,1.06,.87,.90),(-.82,.98,.80,.85),(-.60,.79,.66,.72)],
        ['6e5151','b17656',('795550','674955','674655','936458'),'a26e56','705451'])
    block('Service bay dark interior',(0,-.801,-1.42),(1.11,.204,1.11),'39313b',.066)
    for side in (-1,1):
        rail('Angled copper service frame',(side*.67,-.873,-1.98),(side*.53,-.90,-.88),.17,.23,'c68c62',.029)
        block('Massive lateral slide plate',(side*.91,-.529,-2.13),(.34,.60,.21),'9f6b55',.026)
    block('Recessed top of mouth',(0,-.961,-.89),(1.24,.23,.139),'b78360',.023)
    for z in (-1.80,-1.57,-1.34,-1.11):
        block('Wide dark copper service vent slat',(0,-.965,z),(.91,.17,.082),'bf8559',0,(.27,0,0))
    loft('Centered hot vertical stack with narrow band sockets',(0,0,0),[(.49,-.71),(.623,-.475),(.598,-.34),(.585,.08),
        (.59,.40),(.68,.58),(.66,1.66),(.60,1.77),(.584,2.23),(.631,2.29),
        (.644,2.465),(.494,2.465),(.44,2.23),(.42,2.06)],10,
        ['725252','9f6d54','785353','655259','ad7755',('6a535c','835e56','644c56','795850','88645f'),
         'a67859','715359','b38461','795a56','ce986d','664751','3e323b','342e37'])
    loft('Offset secondary hollow exhaust',(1.115,.32,0),[(.22,-1.73),(.30,-1.58),(.245,-1.23),
        (.245,.29),(.29,.50),(.275,.76),(.267,.93),(.167,.93),(.145,.65)],8,
        ['8b5c4c','b68059','745454','6d4d50','ba805e','8a5f59','c99169','67464a','453743'])
    loft('Small pressure dial on service eyebrow',(0,0,-.58),[(.20,.46),(.215,.50),(.198,.568),(.167,.582),(.149,.554)],8,
        ['5d4249','b17a56','bf9067','ead0a6','9f785c'],(0,-1,0))

def export(stem,floor):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name='MonumentCore';o.data.name=stem
    o.data.materials.clear();o.data.materials.append(kit.MATERIAL)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    pts=[v.co for v in o.data.vertices]
    radius=max(math.hypot(v.x,v.y) for v in pts)
    assert radius<=1.65001 and abs(min(v.z for v in pts)-floor)<1e-5,(stem,radius)
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=1000 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(stem,tris)
    print(f'MONUMENT_PASS {file.name}: {tris} tris {len(data)} bytes; base {floor:.2f}, roof {max(v.z for v in pts):.3f}, radius {radius:.3f}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'signature'
    destination.mkdir(parents=True,exist_ok=True)
    for name,floor,builder in [('woodworks',-5.8,mill),('glacier',-6.38,glacier),('forge',-6.,forge)]:
        kit.reset();kit.MATERIAL.name='Signature monument baked paint'
        builder();export('monument_core_'+name,floor)
