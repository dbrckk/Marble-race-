"""Marble Race pinball spring kicker shells, generated in Blender.
Run: blender -b -t 2 --python biome_bumper_shell.py -- assets/models
Z-up Blender becomes Y-up Godot; maximum .67 m radius and +/- .67 m height.
"""
import json, math, struct, sys
from pathlib import Path
import bpy

def color(h):
    def linear(v):
        return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1.,)

# Shell bands run bottom to top. Crown trim and radially laid facets occupy
# actual sloped surfaces, not floating decals or partially transparent paint.
MODELS={
 'woodworks':(
    14,[(.522,-.67),(.609,-.613),(.64,-.534),(.607,-.47),(.667,-.365),
        (.647,-.307),(.67,-.134),(.67,.16),(.640,.261),
        (.667,.365),(.629,.481),(.576,.544),(.459,.610),(.391,.626),
        (.292,.609),(.146,.658),(.082,.67)],
    ['a37348','664633','d4a266','674636','b38a5e','9b653d',
     ('b68552','a6734b','925f3e','af7c54','a47451','b78354','946747'),
     '80593e','a8835d','ba8851','845c3e','e0b475','735840',
     ('c8965c','526961','bc915d','526961','c89c69','526961','b68552'),
     ('d4a568','e4c28a','ba8d5b','dcaf71','d3ab76','c89d60','d4b481'),'eac78b'],
    ('f1ce91','d3aa72','ecc48a','e1b273','f0ca94','ddba80','dcc284'),'50382f','614833'),
 'glacier':(
    12,[(.511,-.67),(.613,-.625),(.635,-.536),(.599,-.471),(.667,-.366),
        (.646,-.304),(.67,-.164),(.67,.15),(.657,.244),(.668,.362),
        (.646,.479),(.590,.534),(.484,.599),(.432,.632),(.342,.620),(.248,.608),(.116,.67)],
    ['587b91','5d8195','9bb8c2','496985','8dacbf','73a0b0',
     ('5a8ea4','a9ccd1','77a9b5','548098','b5d3d9','7aa5b5'),
     '83b5c5','496e86','78abba','a9cfda','537d93','9ac5d1','c6dde2',
     ('80aebf','d4e6e5','a1c6d0','709db2','d1e8e7','a9cacf'),'b7dbe0'],
    ('d3ebed','a5c9d3','c7e4ea','80aebe','d4ecea','9ac4ce'),'48677b','85acba'),
 'forge':(
    12,[(.573,-.67),(.635,-.615),(.648,-.536),(.621,-.465),(.668,-.364),
        (.661,-.286),(.647,-.233),(.67,-.159),(.67,.152),(.646,.228),
        (.661,.269),(.667,.363),(.641,.483),(.603,.544),(.520,.596),
        (.452,.625),(.333,.614),(.183,.665),(.115,.67)],
    ['815a4b','b2805f','95664e','504149','925f46','765249','b78764',
     ('5e4d53','784e4c','604b53','936250','5d4751','a27460'),
     '644850','bc895e','6b4c4a','9a694f','c18a61','865751','d6a278','5e4649',
     ('9e6d57','bf916c','704f51','ad7653','624d52','ca9870'),'c39169'],
    ('a17964','bb906d','8b6663','c29168','8d695e','b88665'),'503d40','937064'),
}

def sculpt(name,n,rings,bands,top,bottom,disc):
    points=[]
    for r,z in rings:
        points.extend([(r*math.cos(j*math.tau/n),r*math.sin(j*math.tau/n),z) for j in range(n)])
    faces=[tuple(reversed(range(n)))]; inks=[bottom]
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            tint=bands[j]
            inks.append(tint[i%len(tint)] if isinstance(tint,tuple) else tint)
    start=(len(rings)-1)*n; points.append((0.,0.,.67)); center=len(points)-1
    for i in range(n):
        faces.append((start+i,start+(i+1)%n,center))
        inks.append(top[i%len(top)] if i%2==0 else disc)
    v=[]; indices=[]
    for f in faces:
        at=len(v); v.extend(points[i] for i in f); indices.append(tuple(range(at,len(v))))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(v,[],indices);mesh.update()
    obj=bpy.data.objects.new('BumperShell',mesh); bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj; obj.select_set(True)
    mat=bpy.data.materials.new('Spring kicker baked paint'); mat.use_nodes=True
    nodes=mat.node_tree.nodes
    vertex=nodes.new('ShaderNodeVertexColor'); vertex.layer_name='Paint'
    mat.node_tree.links.new(vertex.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
    mesh.materials.append(mat)
    layer=mesh.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    mesh.color_attributes.active_color=layer
    for polygon,h in zip(mesh.polygons,inks):
        c=color(h)
        for i in polygon.vertices:layer.data[i].color=c
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    pts=[v.co for v in mesh.vertices]
    assert max(math.hypot(x,y) for x,y,z in pts)<=.67001
    assert abs(min(v.z for v in pts)+.67)<1e-6 and abs(max(v.z for v in pts)-.67)<1e-6
    file=destination/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=500 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(name,tris)
    print(f'BUMPER_PASS {file.name}: {tris} triangles; {len(data)} bytes; radius .67m and height 1.34m')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,args in MODELS.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sculpt('bumper_shell_'+name,*args)
