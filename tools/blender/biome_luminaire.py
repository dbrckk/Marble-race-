"""Original Marble Race luminaire meshes: Blender Z up, Godot Y up.
blender -b -t 2 --python biome_luminaire.py -- assets/models
"""
import math,json,struct,sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def profile(label,x,y,rings,n,colors,phase=0.):
    """Turned housing rings high to low; each band retains its own pigment."""
    points=[(x+r*math.cos(phase+i*math.tau/n),y+r*math.sin(phase+i*math.tau/n),z)
            for r,z in rings for i in range(n)]
    faces=[tuple(range(n))]; paints=[colors[0]]
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+k,j*n+i,(j+1)*n+i,(j+1)*n+k))
            colorset=colors[j%len(colors)]
            paints.append(colorset[i%len(colorset)] if isinstance(colorset,tuple) else colorset)
    faces.append(tuple(reversed(range((len(rings)-1)*n,len(rings)*n))))
    paints.append(colors[-1])
    v=[]; indices=[]
    for f in faces:
        start=len(v); v.extend(points[i] for i in f); indices.append(tuple(range(start,len(v))))
    m=bpy.data.meshes.new(label); m.from_pydata(v,[],indices); m.update()
    o=bpy.data.objects.new(label,m); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o
    kit._finish(o,label,colors[0],0)
    paint=m.color_attributes['Paint'].data
    for polygon,color in zip(m.polygons,paints):
        for i in polygon.vertices:
            paint[i].color=kit._rgba(color)

def beam(ink):
    kit.box('Original 33 metre overhead suspension', (0,0,.94),(33,.21,.18),ink,0.)

def mount(dark,metal):
    kit.box('Square suspension lug',(0,0,.66),(.45,.44,.47),dark,.033)
    kit.box('Bracket collar',(0,0,.48),(.56,.47,.12),metal,.024)

def wood():
    beam('544031')
    profile('Spun enamel, rolled brass flange and fixed centered amber lens',0,0,
        [( .24,.85),(.36,.74),(.34,.61),(.43,.58),(.43,.49),(.61,.44),
         (.86,.33),(1.105,.18),(1.198,.08),(1.195,.025),(1.034,.015),
         (1.004,.055),(.958,.031),(.935,-.057),(.61,-.085),(.34,-.096),(.29,-.15)],
        18,['665347','b28556','77563e','bc965f','715236','5b7772','486d68',
         '39534f','cfab75','806348','614b35','c2a075','ffe0a2','ffe8ba',
         'f0c687','ad844a','d9a966'])
    for j in range(8):
        a=j*math.tau/8
        kit.cylinder('Brass seat screw',(.986*math.cos(a),.986*math.sin(a),.002),.041,.037,'d9b677',6,0.)

def ice():
    beam('3e586c'); mount('435f70','85acba')
    kit.box('Chamfered ceramic housing',(0,0,.295),(2.36,1.29,.29),'6592a6',.06)
    kit.box('Blue underside frame',(0,0,.132),(2.43,1.36,.108),'426c85',.022)
    for side in (-1,1):
        kit.box('Glacial outer runner',(0,side*.655,.097),(2.45,.144,.158),'91b7c8',.027)
        kit.box('Metallic conduction endcap',(side*1.14,0,.228),(.224,1.26,.22),'7899ad',.038)
    for x in (-.71,-.24,.24,.71):
        profile('Four exact recessed frost-cell axes',x,0,
            [(.315,.18),(.358,.065),(.345,-.033),(.306,-.061),(.262,-.043),(.251,-.075),(.153,-.086)],
            6,['688c9c','345873','8fb9c9','557c99','b3dfec',('ddf6f7','c3e8ec','e8fafa'),'dff9f8'],math.pi/6)
    for x in (-.96,-.48,0,.48,.96):
        for y in (-.52,.52):
            kit.cylinder('Recess mount rivet',(x,y,.062),.033,.032,'b4dde6',5,0.)

def forge():
    beam('604b42'); mount('66514e','ab7858')
    kit.box('Pair support crossbar',(0,0,.44),(2.60,.53,.19),'835c4a',.040)
    for x in (-.65,.65):
        kit.box('Armoured lamp upper ballast',(x,0,.26),(1.29,1.22,.28),'624a46',.059)
        profile('Dual copper cooling stack',x,0,
            [(.568,.29),(.649,.19),(.639,.131),(.586,.105),(.649,.084),(.629,.025),(.583,-.027),
             (.534,-.044),(.497,-.019),(.479,-.068),(.397,-.094),(.261,-.103)],
            10,['8e6655','cb956b','433638','91644b','cf9569','735146','b88463','4a3839',
               'd99a64','f1bd86','ffe6ba','f7d6a5'])
        for delta in (-.23,0,.23):
            dy=.414 if delta else .470
            kit.box('Protective reflector louvre',(x+delta,0,-.116),(.043,2*dy,.045),'946957',.009)

def export(name,xb,yb):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join(); obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='ShowroomLuminaire'; obj.data.name=name
    obj.data.materials.clear(); obj.data.materials.append(kit.MATERIAL)
    for p in obj.data.polygons: p.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    for v in obj.data.vertices:
        x,y,z=v.co
        assert -.19001<=z<=1.03001
        if abs(x)>xb+.00001:
            assert abs(x)<=16.50001 and abs(y)<=.10501 and .84999<=z<=1.03001,(name,v.co)
        else:
            assert abs(y)<=yb+.00001,(name,v.co)
    out=destination/f'{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=out.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length]); prim,=gltf['meshes'][0]['primitives']
    tris=gltf['accessors'][prim['indices']]['count']//3
    assert tris<=1000 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gltf.get('textures'),(name,tris)
    print(f'LUMINAIRE_PASS {name}: {tris} triangles; {len(data)} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder,x,z in [('woodworks',wood,1.33,1.21),('glacier',ice,1.26,.80),('forge',forge,1.38,.67)]:
        kit.reset(); kit.MATERIAL.name='Luminaire baked paint'
        builder(); export('luminaire_'+name,x,z)
