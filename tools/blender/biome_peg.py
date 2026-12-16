"""Marble Race physical peg art: two collocated, independently batched shells.
blender -b -t 2 --python biome_peg.py -- assets/models
Blender Z-up maps into Godot Y-up. Radius and -0.5..+0.5 height normalized.
"""
import json, math, struct, sys
from pathlib import Path
import bpy

def color(h):
    def linear(v):
        return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1.,)

def peg_part(name,n,rings,bands,top,bottom,center=None):
    """Flat painted bands occupy actual lathed surfaces, no decal or overlap."""
    pts=[]
    for r,z in rings:
        pts.extend([(r*math.cos(j*math.tau/n),r*math.sin(j*math.tau/n),z) for j in range(n)])
    f=[tuple(reversed(range(n)))]; paints=[bottom]
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            f.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            inks=bands[j]
            paints.append(inks[i%len(inks)] if isinstance(inks,tuple) else inks)
    start=(len(rings)-1)*n
    if isinstance(top,tuple):
        pts.append((0.,0.,center))
        tip=len(pts)-1
        for i in range(n):
            f.append((start+i,start+(i+1)%n,tip))
            paints.append(top[i%len(top)])
    else:
        f.append(tuple(range(start,start+n)))
        paints.append(top)
    verts=[]; polygons=[]
    for face in f:
        at=len(verts); verts.extend(pts[i] for i in face); polygons.append(tuple(range(at,len(verts))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],polygons); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    mesh.materials.append(MATERIAL)
    layer=mesh.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    mesh.color_attributes.active_color=layer
    for polygon,ink in zip(mesh.polygons,paints):
        c=color(ink)
        for v in polygon.vertices: layer.data[v].color=c
    modifier=obj.modifiers.new('Triangulate glTF','TRIANGULATE')
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    return obj

def wood():
    peg_part('PegBody',10,[(.88,-.5),(.97,-.43),(.91,-.31),(.90,.18),(.94,.29)],
       ['ac7842','654931',('bd8750','a66e3b','885236','bc8757','a67a47'),'795430'],'855938','513c30')
    peg_part('PegCrown',10,[(.94,.29),(1.,.365),(.98,.417),(.83,.465),(.45,.497),(.27,.5)],
       ['b7793b','f5c46e','dc9b51',('74908a','597672','668580','92794f','658982'),
        ('f1bc72','b9823d','dca557','ad773e','e6af59')],
       ('f1c47b','ba874e','e5b369','c48e4d','e3b56c'),'855938',.485)

def ice():
    peg_part('PegBody',10,[(.87,-.5),(.97,-.404),(.88,-.30),(.88,.16),(.94,.29)],
       ['769aa8','435b71',('648995','779eae','497086','638ea0','7692a7'),'517989'],'5f8295','405663')
    peg_part('PegCrown',10,[(.94,.29),(1.,.357),(.97,.421),(.81,.476),(.64,.496),(.31,.5)],
       ['ad9360','f0ca82','aec4c1','526e87',('92c0cc','accfd3','9ac8d0','bbdce0','83b4c3')],
       ('bfdbe1','def1ed','a9d2dc','d1e8e7','9cc8d3'),'5f8295',.49)

def forge():
    peg_part('PegBody',10,[(.89,-.5),(.98,-.40),(.89,-.29),(.89,.18),(.94,.29)],
       ['776257','965e42',('66535a','4c4145','745751','59494d','74564d'),
        ('b77a55','805344','ae795b','8e594c','c18562')],'725348','3a2f34')
    peg_part('PegCrown',10,[(.94,.29),(1.,.365),(.99,.42),(.83,.473),(.53,.492),(.32,.5)],
       ['ce965b','ffcd64','d48950',('5b4b4d','6e5c54','614d4f','7b6254','654e50'),
        ('b18256','866852','c18754','9f7657','9b7156')],
       ('846957','a88256','765d57','927362','7f6459'),'725348',.482)

def export(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    file=destination/(name+'.glb')
    for o in bpy.context.selected_objects:
        p=[v.co for v in o.data.vertices]
        zmin=min(z for x,y,z in p); zmax=max(z for x,y,z in p)
        assert max(math.hypot(x,y) for x,y,z in p)<=1.00001
        expected=(-.5,.29) if o.name=='PegBody' else (.29,.5)
        assert abs(zmin-expected[0])<1e-6 and abs(zmax-expected[1])<1e-6
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length])
    assert len(gltf['meshes'])==2 and not gltf.get('textures')
    assert set(o['name'] for o in gltf['nodes'])=={'PegBody','PegCrown'}
    assert all(not o.keys()&{'matrix','translation','rotation','scale'} for o in gltf['nodes'])
    tris=0
    for mesh in gltf['meshes']:
        p,=mesh['primitives']
        assert p['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'}
        tris+=gltf['accessors'][p['indices']]['count']//3
    assert tris<=230,(name,tris)
    print(f'PEG_PASS {name}: {tris} tris {len(data)} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',ice),('forge',forge)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        MATERIAL=bpy.data.materials.new('Lathed peg paint'); MATERIAL.use_nodes=True
        nodes=MATERIAL.node_tree.nodes
        paint=nodes.new('ShaderNodeVertexColor'); paint.layer_name='Paint'
        MATERIAL.node_tree.links.new(paint.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
        builder(); export('board_peg_'+name)
