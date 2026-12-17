"""Marble Race midcourse room shells: one render surface per biome.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_chamber.py -- assets/models/chambers
Blender (x,-depth,z) maps to Godot (x,z,depth). Anchor the room at course z=-71.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit
from bridge_common import rail

def box(name,xyz,size,tint,b=0.):
    return kit.box(name,xyz,size,tint,b)

def beam(name,a,b,width,depth,tint,bevel=0.):
    return rail(name,a,b,width,depth,tint,bevel)

def sculpt(name,points,faces,inks):
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(points[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;kit._finish(o,name,inks[0],0)
    layer=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,inks):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c

def ice_blade(name,side,sections,phase,shades):
    """Large, visibly angular ice extrusion pointing down/inward from a high wall."""
    n=6; pts=[]; faces=[]; inks=[]
    for x,y,z,rx,ry in sections:
        pts.extend([(side*x+rx*math.cos(phase+i*math.tau/n),y+ry*math.sin(phase+i*math.tau/n),z)
                    for i in range(n)])
    faces.append(tuple(reversed(range(n)))); inks.append(shades[0][0])
    for j in range(len(sections)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            row=shades[j%len(shades)]
            inks.append(row[(i+j)%len(row)])
    cap=(len(sections)-1)*n
    faces.append(tuple(range(cap,cap+n))); inks.append(shades[-1][-1])
    sculpt(name,pts,faces,inks)

def wood():
    for side in (-1,1):
        x=side*15.25
        beam('Lengthwise amber structural knee wall stringer',(x,-18.50,8.48),(x,18.50,8.48),
             1.16,.85,'8f6049',.095)
        beam('Tall double dark oak wall ledger',(side*15.65,-18.45,12.12),(side*15.65,18.45,12.12),
             .73,.64,'624637',.06)
        beam('Secondary internal copper longitudinal gable mid-rail',(side*7.7,-18.35,12.72),(side*7.7,18.35,12.72),
             .47,.42,'ae7955',.041)
        for y in (-14.4,-5.1,4.7,13.55):
            box('Wall attached shouldered timber pier',(side*15.55,y,8.50),(.88,.96,7.40),'795640',.07)
            box('Amber scarfed timber pier capital',(side*15.56,y,10.56),(1.00,1.29,.48),'b0825b',.041)
    for y,peak in [(-14.35,15.46),(-4.9,15.73),(4.65,15.74),(13.55,15.42)]:
        beam('Long bold dark-brow gable tie',(-15.53,y,9.04),(15.53,y,9.04),.86,.75,'704f3c',.07)
        beam('Warm lower edge timber band',(-15.58,y-.43,8.92),(15.58,y-.43,8.92),
             .16,.19,'c29365')
        for side in (-1,1):
            beam('Massive kingpost rafter',(side*15.52,y,9.20),(0,y,peak),
                 .88,.75,'9a6f52',.064)
            beam('Inlaid rafter runner',(side*15.3,y-.43,9.22),(0,y-.43,peak-.03),
                 .16,.17,'d1a26d')
            beam('Oak queenpost sail brace',(0,y,9.33),(side*7.8,y,12.13),.50,.52,'b0825e',.05)
            beam('Angled external truss knee',(side*15.40,y,7.95),(side*10.4,y,9.33),
                 .48,.58,'825944',.04)
        beam('Center open gable iron dovetail',(0,y,9.1),(0,y,peak),.62,.66,'785643',.049)
        box('Copper fascia meeting cap',(0,y-.46,9.24),(1.38,.29,1.06),'ac7d58',.076)
    for side in (-1,1):
        beam('Sawmill roof rebated ridge spine',(side*2.35,-18.5,15.03),(side*2.35,18.5,15.03),
             .42,.49,'91664a',.038)

def glacier():
    shades=[['4e7692','74a4b8','466786','7bafc0','527f9a','8dbbc7'],
            ['6ca6bf','abe0e2','638dab','b3d6e0','74a5bd','55829f'],
            ['8ec0cf','c1dfdf','84adc7','9dc6d2','c9e6e5','8eb4c9']]
    for side in (-1,1):
        for i,(y,tip,rx,ry,min_z) in enumerate([(-15.1,8.0,2.1,3.2,8.00),(-9.45,5.9,2.4,3.1,8.47),
                (-3.57,7.1,1.85,3.6,8.05),(3.3,4.54,2.2,3.12,8.76),(8.64,6.6,2.4,3.57,7.96),
                (14.1,7.4,2.4,3.1,8.08)]):
            drift=(i%3-1)*.84
            if side<0 and i in (0,2,4):tip+=1.46;min_z+=.53
            if side>0 and i in (1,3):tip+=.55
            ice_blade('Large suspended fractured blue ceiling blade',side,[
                (tip,y+drift,min_z,.059,.127),
                (tip+1.02,y+drift+.09,min_z+1.14,rx*.41,ry*.59),
                (tip+2.42,y+drift+.21,11.44,rx*.67,ry*.88),
                (tip+3.45,y+drift*.51,12.30,rx*.91,ry),
                (tip+4.40,y,13.48,rx,ry*.93),
                (min(13.13,tip+5.25),y+.14,15.85,rx*.82,ry*.87),
                (min(13.36,tip+5.75),y+.15,17.33,rx*.67,ry*.70),
            ],.37+i*.34,shades if i%2 else list(reversed(shades)))
        beam('Dark blue upper wall across cleft transition',(side*15.58,-18.0,12.26),(side*15.58,18.0,12.26),
             1.22,1.25,'405f7a',.1)
        for y in (-12.7,-1.7,8.7,14.4):
            ice_blade('Wall-bound compression crystalline bulwark',side,[
                (15.25,y,6.23,.56,.58),(15.27,y,7.25,.65,1.12),(15.22,y,9.3,.65,1.52),
                (15.13,y+.22,12.45,.92,1.55),(15.34,y+.28,14.10,.66,1.24)],.37,shades)

def forge():
    for side in (-1,1):
        x=side*15.45
        beam('Industrial wall service chassis',(x,-18.64,10.62),(x,18.64,10.62),1.25,1.13,'67515c',.10)
        beam('Continuous copper service duct',(side*14.8,-18.60,12.80),(side*14.8,18.60,12.80),.81,.68,'a7795b',.075)
        for y in (-14.05,-5.80,2.4,10.7,16.3):
            box('Edge-mounted structural gantry leg',(x,y,8.78),(1.24,1.16,7.32),'57454c',.076)
            box('Ribbed outer oxblood foot clamp',(x,y,5.56),(1.30,1.54,.71),'8d665a',0)
            box('Bronze wall flange at girder yoke',(x,y,10.98),(1.39,1.79,1.0),'a06d57',0)
    for sign in (-1,1):
        x=sign*5.45
        beam('Lengthwise forged chassis overhead',(x,-17.85,12.38),(x,17.85,12.38),
             1.58,1.31,'6a5258',.106)
        beam('Linear broad copper power bus arc',(x,-17.87,11.87),(x,17.87,11.87),.43,.47,'b67b54',.051)
        for y in (-14.3,-5.84,2.62,11.08):
            box('Wide cast cooling ribs on conductor rails',(x,y,12.17),(2.43,.43,1.54),'8e665c',0)
    # Crane gantries define an unmistakable room instead of an evenly repeated
    # ceiling grid. The first is a massive transfer portal; the other two taper
    # in value and mass so the eye follows the real road to the back of the bay.
    for y, iron, copper, weight in [
            (-9.1,'67525e','ae795b',1.0),(1.85,'5f4e59','966c58',.76),
            (12.55,'574954','805e53',.59)]:
        beam('Heavy upper crane crown',(-12.95,y,12.95),(12.95,y,12.95),
             .75+weight*.65,1.10,iron,.075)
        beam('Continuous copper-faced track',(-9.0,y-.59,11.38),(9.0,y-.59,11.38),
             .35+weight*.36,.50,copper,.035)
        beam('Dark load channel',(-9.4,y,11.62),(9.4,y,11.62),.69,.75,'4d414e',.05)
        for side in (-1,1):
            beam('Splayed crane haunch', (side*15.46,y,8.15),(side*9.45,y,12.95),
                 1.10+weight*.56,1.45,iron,.088 if weight==1.0 else 0.)
            beam('Interior copper brace face',(side*15.27,y-.72,8.22),(side*9.52,y-.72,12.65),
                 .24,.35,copper,.03)
            beam('Shear web under crane crown',(side*8.95,y,11.5),(side*6.37,y,12.90),
                 .50,.62,iron)
            beam('Short outer web',(side*10.2,y,12.90),(side*8.95,y,11.5),
                 .48,.53,iron)
            box('Cast riveted shoulder clamp',(side*10.10,y,12.38),
                (1.14,1.52,1.20), copper if weight==1.0 else iron,.06)
        if weight==1.0:
            # One large machinery silhouette at the first arch, not a row of
            # details duplicated into the receding perspective.
            box('Crane trolley main carriage',(0,y-.12,11.75),(3.36,1.82,1.52),'56444f',.09)
            box('Horizontal bronze bevel breastplate',(0,y-1.0,11.53),
                (2.84,.26,.56),'b48161',.06)
            for x in (-1.20,1.20):
                box('Carriage counterweight endblock',(x,y-.45,11.13),
                    (.67,.93,.91),'725760',.05)
            for x in (-.68,0,.68):
                box('Wide cast trolley vent',(x,y-1.15,11.56),(.38,.12,.27),'4d414e')
        else:
            box('Receding gantry carriage',(0,y,11.70),
                (2.6*weight,1.10,.96),'594952',.055)

def export(stem):
    high_wood=('Long bold','Warm lower','Massive kingpost','Inlaid rafter','Oak queenpost',
        'Center open','Copper fascia','Sawmill roof')
    high_forge=('Lengthwise forged','Linear broad','Wide cast cooling','Dark metal base',
        'Cross-course massive','Warm thin face','Centered exposed','Amber cross')
    for item in bpy.context.scene.objects:
        if stem.endswith('woodworks') and item.name.startswith(high_wood):
            item.location.z+=1.80
        if stem.endswith('forge') and item.name.startswith(high_forge):
            item.location.z+=1.22
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name='MidcourseChamber';o.data.name=stem
    o.data.materials.clear();o.data.materials.append(kit.MATERIAL)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    pts=[v.co for v in o.data.vertices]
    if stem.endswith('glacier'):
        for v in pts:
            # Lift the central overhang while retaining the flanking bedrock feet.
            alpha=min(1.,max(0.,(14.55-abs(v.x))/3.90))
            v.z+=max(0.,min(2.50,(17.99-v.z)*.92))*alpha
        o.data.update()
    assert all(abs(x)<=16.2001 and abs(y)<=18.8001 and 4.800-1e-4<=z<=18.20 for x,y,z in pts), (stem,[(min(v[i] for v in pts),max(v[i] for v in pts)) for i in range(3)])
    # Check below-clearance triangles, not only isolated vertices: a wide
    # primitive spanning opposite flanks would cross the track between them.
    def clip_x(poly,edge,left):
        out=[]
        for a,b in zip(poly,poly[1:]+poly[:1]):
            a_in=left*(a.x-edge)>=0
            b_in=left*(b.x-edge)>=0
            if a_in:out.append(a)
            if a_in!=b_in:out.append(a.lerp(b,(edge-a.x)/(b.x-a.x)))
        return out
    center_min=99.
    for p in o.data.polygons:
        region=clip_x(clip_x([o.data.vertices[i].co for i in p.vertices],-8.2,1),8.2,-1)
        if region:center_min=min(center_min,min(v.z for v in region))
        under=[o.data.vertices[i].co for i in p.vertices if o.data.vertices[i].co.z<7.50]
        if under:
            sign=1 if under[0].x>0 else -1
            assert all(sign*o.data.vertices[i].co.x>=14.549 for i in p.vertices),(stem,[tuple(o.data.vertices[i].co) for i in p.vertices])
    assert center_min>=10.3,(stem,center_min)
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=3800 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(stem,tris)
    print(f'CHAMBER_PASS {file.name}: {tris} tris {len(data)} bytes; center min Y {center_min:.3f}; maximum {gl["accessors"][prim["attributes"]["POSITION"]]["max"]}; minimum {gl["accessors"][prim["attributes"]["POSITION"]]["min"]}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'chambers'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        kit.reset();kit.MATERIAL.name='Midcourse chamber baked paint'
        builder();export('chamber_'+name)
