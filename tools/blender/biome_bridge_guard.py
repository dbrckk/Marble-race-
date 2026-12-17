"""Marble Race bypass guard molding; original square anchor, textured by vertex paint.
Blender Z-up maps to Godot Y-up, Blender Y maps to -Godot Z.
blender -b -t 2 --python biome_bridge_guard.py -- assets/models
"""
import json,struct,sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

# Right-side mould profile, bottom to top. The other side mirrors the
# section, so identical inner and outer rails present a finished face.
# Keep the extrusion's palette independent of length for clean joins.
PROFILES={
 'woodworks':(
    [(.355,-.50),(.449,-.423),(.495,-.35),(.495,-.270),(.471,-.209),
     (.464,.170),(.468,.220),(.50,.305),(.50,.391),
     (.429,.468),(.316,.50)],
    ['604536','b48955','cda767','895833','a36f44','654c3a','d2a269',
     'daa766','b18b5c','cc9f62'], 'b1885e','593e34'),
 'glacier':(
    [(.329,-.50),(.448,-.438),(.494,-.363),(.494,-.254),(.435,-.175),
     (.472,.045),(.465,.195),(.50,.262),(.50,.356),
     (.409,.462),(.305,.50)],
    ['587f91','8aafb9','badbdd','526f89','50849a','6a9eb2','72b2c3',
     'b2dfdf','71a0b7','b5dce2'], 'abd4de','4f7186'),
 'forge':(
    [(.382,-.50),(.477,-.447),(.493,-.375),(.493,-.281),(.436,-.213),
     (.474,.121),(.442,.203),(.50,.279),(.50,.386),
     (.454,.465),(.34,.50)],
    ['79554d','a47155','cf9467','6e4c49','624d52','443740','9a614a',
     'bf825a','875d54','ba845e'], '9d6c55','624b4b')}

def mesh_for(stem, section,bands,top,bottom):
    xy=section+[(-x,y) for x,y in reversed(section)]
    colors=bands+[top]+list(reversed(bands))+[bottom]
    n=len(xy)
    points=[(x,long,y) for long in (-.5,.5) for x,y in xy]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    inks=[bottom,bottom]
    for i in range(n):
        k=(i+1)%n
        faces.append((k,i,i+n,k+n))
        inks.append(colors[i])
    verts=[]; polygons=[]
    for f in faces:
        start=len(verts); verts.extend(points[i] for i in f); polygons.append(tuple(range(start,len(verts))))
    mesh=bpy.data.meshes.new(stem); mesh.from_pydata(verts,[],polygons); mesh.update()
    obj=bpy.data.objects.new('BridgeGuard',mesh); bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    kit._finish(obj,'BridgeGuard',bottom,0)
    paint=mesh.color_attributes['Paint'].data
    for polygon,h in zip(mesh.polygons,inks):
        c=kit._rgba(h)
        for i in polygon.vertices: paint[i].color=c
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    mesh.color_attributes.active_color=mesh.color_attributes['Paint']
    bounds=[(min(v.co[i] for v in mesh.vertices),max(v.co[i] for v in mesh.vertices)) for i in range(3)]
    assert bounds==[(-.5,.5)]*3,bounds
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=120 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures')
    print(f'BRIDGE_GUARD_PASS {file.name}: {tris} triangles; {len(data)} bytes; full unit extents')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,args in PROFILES.items():
        kit.reset(); kit.MATERIAL.name='Bypass guard painted profile'
        mesh_for('bridge_guard_'+name,*args)
