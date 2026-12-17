"""Marble Race authored bridge checkpoints, Blender 4.3 Z up, negative Y front.
Run: blender -b --python biome_portal.py -- assets/models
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
            points.append((side*(2.52+x+(cx-x)*inset/d),y,z+(cz-z)*inset/d))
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

def timber(side):
    profile('Laminated bent cedar',side,[(-.29,.40),(.34,.40),(.37,1.29),(.34,2.14),(.21,2.97),(-.17,3.55),(-.72,3.84),(-.945,3.64),(-.45,3.33),(-.19,2.87),(-.14,2.11),(-.21,1.20)],-.295,.295,.050,'a36a38','623920','d29351')
    profile('Dark laminated inlay',side,[(-.125,.61),(-.01,.60),(.05,1.44),(.12,2.20),(.06,2.78),(-.10,3.14),(-.55,3.54),(-.62,3.57),(-.55,3.44),(-.19,3.09),(-.055,2.71),(-.007,2.12),(-.07,1.39)],-.316,-.292,.009,'704327','5b351f','cb9252')
    profile('Brass angled scarf',side,[(-.17,2.50),(.27,2.62),(.27,2.83),(-.19,2.70)],-.355,.355,.029,'c89a55','815432','ebbd76')
    profile('Bronzed shoe',side,[(-.38,.27),(.40,.27),(.36,.60),(-.32,.62)],-.421,.421,.047,'81573c','503a32','b98653')
    for x,z in [(-.14,.45),(.20,.45),(-.06,2.64),(.14,2.69)]:
        kit.cylinder('Dowel head',(side*(2.52+x),-.416 if z<1 else -.354,z),.065,.024,'e7b66b',6,0.0,(math.pi/2,0,0))

def crystal(side):
    profile('Glacier titanium boot',side,[(-.38,.27),(.48,.27),(.44,.67),(.27,.80),(-.25,.78)],-.426,.426,.051,'5b858f','2b4a61','92b7b7')
    profile('Calved ice wing',side,[(-.30,.52),(.36,.50),(.58,1.20),(.38,2.13),(.10,3.10),(-.67,4.14),(-.58,3.17),(-.52,2.34),(-.34,1.23)],-.24,.26,.061,'62b5c3','317288','9edfe6')
    profile('Compressed shoulder crystal',side,[(.10,.59),(.19,1.35),(.68,2.04),(.76,1.73),(.71,1.17),(.53,.61)],-.182,.184,.050,'479baf','32768e','8ad5dd')
    profile('Pale longitudinal cleave',side,[(-.58,3.94),(-.33,3.48),(-.06,3.03),(.05,2.50),(-.13,2.60),(-.38,3.07),(-.51,3.40)],-.321,-.235,.026,'a9e3e3','59a6b8','d6eaf0')
    profile('Shadowed fracture',side,[(-.26,.64),(-.09,.75),(.07,1.43),(.02,1.86),(-.22,1.33)],-.311,-.235,.021,'276d86','194b66','66a7ba')
    profile('Boot locking face',side,[(-.27,.41),(.31,.41),(.25,.55),(-.26,.53)],-.429,-.415,.005,'82b6bb','4c818b','aadddc')

def forge(side):
    profile('Cast bearing',side,[(-.41,.27),(.51,.27),(.44,.61),(-.39,.59)],-.427,.427,.054,'745443','433235','ae7652')
    profile('Copper inner stress bow',side,[(-.29,.53),(.02,.53),(.08,1.30),(.03,2.12),(-.15,2.84),(-.45,3.36),(-.91,3.56),(-.93,3.78),(-.37,3.67),(.04,3.18),(.31,2.36),(.30,1.13),(.20,.52)],-.321,.320,.033,'b6754b','583a34','d7955e')
    profile('Cast outer stress bow',side,[(.20,.53),(.52,.53),(.60,1.49),(.70,2.57),(.71,3.17),(.50,3.82),(.16,4.02),(-.61,4.03),(-.83,3.80),(-.56,3.65),(.14,3.72),(.34,3.44),(.39,2.85),(.36,1.99),(.26,1.43)],-.302,.295,.036,'986046','503941','d08a5a')
    profile('Exposed upper copper saddle',side,[(-.72,3.74),(-.57,3.95),(.19,3.96),(.46,3.81),(.40,3.64),(.13,3.78),(-.56,3.75)],-.392,.388,.031,'c28a63','66606a','e7a573')
    profile('Bearing brace',side,[(-.25,.71),(.49,.75),(.53,.92),(-.22,.91)],-.343,.342,.022,'976748','664340','c98d5a')
    for x,z in [(-.20,.44),(.30,.44)]:
        kit.cylinder('Forged flange plug',(side*(2.52+x),-.418,z),.075,.020,'c18c63',6,0.0,(math.pi/2,0,0))

def export(stem):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='BridgeCheckpoint'
    obj.data.name=stem
    obj.data.materials.clear(); obj.data.materials.append(kit.MATERIAL)
    for p in obj.data.polygons:
        p.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    for p in obj.data.polygons:
        points=[obj.data.vertices[i].co for i in p.vertices]
        assert all(v.x>0 for v in points) or all(v.x<0 for v in points)
        assert all(1.55<=abs(v.x)<=3.31 and .2699<=v.z<=4.15 and abs(v.y)<=.43001 for v in points),points
    out=destination/f'{stem}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=out.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length])
    prim,=gltf['meshes'][0]['primitives']
    tris=gltf['accessors'][prim['indices']]['count']//3
    assert tris<950 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gltf.get('textures'),tris
    print(f'PORTAL_PASS {stem}: {tris} triangles; {len(data)} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',timber),('glacier',crystal),('forge',forge)]:
        kit.reset(); kit.MATERIAL.name='Checkpoint baked paint'
        for side in (-1,1):
            builder(side)
        export('portal_'+name)
