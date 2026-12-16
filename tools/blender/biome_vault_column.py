"""Marble Race gateway columns, Blender Z-up to Godot Y-up.
blender -b -t 2 --python biome_vault_column.py -- assets/models
Uses the project's sector_common.py vertex-paint helper.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def column(name,rings,inks):
    """Octagonal carved/cast bearing with individually painted bevels."""
    n=8; points=[]; faces=[]; paints=[]
    for z, x, y, cut, *center in rings:
        cx,cy=center if center else (0.,0.)
        points.extend([(cx+a,cy+b,z) for a,b in
            [(-x+cut,-y),(x-cut,-y),(x,-y+cut),(x,y-cut),
             (x-cut,y),(-x+cut,y),(-x,y-cut),(-x,-y+cut)]])
    faces.append(tuple(reversed(range(n)))); paints.append(inks[0])
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            tint=inks[j]
            paints.append(tint[i%len(tint)] if isinstance(tint,tuple) else tint)
    faces.append(tuple(range((len(rings)-1)*n,len(rings)*n))); paints.append(inks[-1])
    verts=[]; polygons=[]
    for f in faces:
        start=len(verts); verts.extend(points[i] for i in f)
        polygons.append(tuple(range(start,len(verts))))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(verts,[],polygons); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    kit._finish(obj,name,inks[0],0)
    paint=mesh.color_attributes['Paint'].data
    for polygon,h in zip(mesh.polygons,paints):
        c=kit._rgba(h)
        for i in polygon.vertices: paint[i].color=c
    return obj

def wood():
    column('Sculpted timber pedestal and brass abacus',[
        (-.50,.410,.39,.08),(-.468,.462,.439,.10),(-.412,.415,.40,.10),
        (-.365,.355,.335,.09),(-.293,.344,.324,.085),(-.247,.307,.277,.07),
        (.217,.295,.274,.068),(.317,.347,.324,.09),(.374,.408,.375,.106),
        (.416,.455,.428,.109),(.50,.452,.423,.10)],
        ['795031','9d6c44','4e3934','b78d59','755131',
         ('af7951','6f4930','946341','d09860','a46e45','6f4a35','996b45','bd8552'),
         'a6754e','d3a469','775133','be995c','d0ab71'])
    for side in (-1,1):
        kit.box('Dark vertical timber inlay',(0,side*.286,-.025),(.145,.055,.451),'674936',.015)
        kit.box('Continuous brass pinstripe',(0,side*.324,-.025),(.058,.024,.401),'d7b780',.008)
    for x in (-.20,.20):
        kit.cylinder('Cupped brass floor shoe bolt',(x,-.416,-.434),.058,.040,'edbd75',6,0.0,(math.pi/2,0,0))

def crystal():
    column('Layered glacial quartz in a titanium cradle',[
        (-.50,.430,.426,.09),(-.466,.482,.478,.13),(-.412,.441,.437,.14),
        (-.349,.361,.357,.10),(-.23,.339,.349,.115,-.018,.0),
        (-.08,.324,.314,.11,.025,-.014),(.073,.34,.338,.15,-.027,0.),
        (.205,.318,.305,.114,.018,-.015),(.332,.376,.361,.12),
        (.397,.448,.443,.13),(.449,.478,.474,.11),(.5,.444,.443,.11)],
        ['8cb5c1','8bb2bf','446a84','c0dfe3',
         ('8ec2d0','427c95','5c9db1','b1e0e1'),('6aafc3','b7dfe3','3d7c99','87bcca'),
         ('a6d9db','397c98','6aacbf','badde3'),('89bfcb','4387a2','b3dce2','7baab9'),
         'cadae0','588199','aad6dc','9ac5d1'])
    for side in (-1,1):
        kit.box('Indented blue ceramic seam clasp',(0,side*.340,.0),(.116,.055,.397),'64aebf',.018)
        kit.box('Silver bottom lock plate',(0,side*.441,-.405),(.301,.048,.077),'96bec7',.015)
    for x in (-.15,.15):
        kit.cylinder('Titanium cap rivet',(x,-.465,.455),.045,.027,'bfdae0',6,0,(math.pi/2,0,0))

def forge():
    column('Riveted forged manganese column',[
        (-.5,.445,.419,.09),(-.465,.495,.474,.095),(-.41,.462,.436,.091),
        (-.36,.391,.369,.073),(-.290,.386,.362,.068),(-.243,.316,.311,.064),
        (.237,.318,.306,.068),(.293,.377,.363,.078),(.363,.398,.374,.081),
        (.417,.492,.462,.091),(.5,.466,.437,.10)],
        ['9b7a64','b9835d','574750','a36c51','634750',
         ('685258','927064','745d61','52454f','74565b','8e665c','553d43','936e5e'),
         '835d4e','c49267','503d43','a87358','b0856c'])
    for side in (-1,1):
        for x in (-.19,.19):
            kit.box('Copper flat tension strap',(x,side*.321,.005),(.113,.087,.572),'bd8158',.012)
    for x in (-.25,.25):
        for z,y in [(-.351,-.364),(.361,-.373)]:
            kit.cylinder('Forged manganese rivet',(x,y,z),.062,.062,'d69d70',6,0,(math.pi/2,0,0))

def export(stem,max_x,max_z):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join(); obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='VaultColumn'; obj.data.name=stem
    obj.data.materials.clear(); obj.data.materials.append(kit.MATERIAL)
    for p in obj.data.polygons: p.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    pts=[v.co for v in obj.data.vertices]
    assert all(abs(x)<=max_x+.00001 and abs(y)<=max_z+.00001 and abs(z)<=.50001 for x,y,z in pts)
    assert min(v.z for v in pts)==-.5 and max(v.z for v in pts)==.5
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=file.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length]); prim,=gltf['meshes'][0]['primitives']
    tris=gltf['accessors'][prim['indices']]['count']//3
    assert tris<=450 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gltf.get('textures'),(stem,tris)
    print(f'VAULT_COLUMN_PASS {stem}: {tris} triangles; {len(data)} bytes; maximum abs engine X/Z {max(abs(v.x) for v in pts):.3f}/{max(abs(v.y) for v in pts):.3f}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder,x,z in [('woodworks',wood,.465,.44),('glacier',crystal,.485,.485),('forge',forge,.5,.475)]:
        kit.reset(); kit.MATERIAL.name='Gateway column paint'
        builder(); export('vault_column_'+name,x,z)
