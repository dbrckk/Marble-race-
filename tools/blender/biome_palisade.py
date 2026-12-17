"""Marble Race midground silhouettes. Blender 4.3: -b --python this.py -- output_folder."""
from pathlib import Path
import math, sys, json, struct
import bpy
from mathutils import Vector

sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

TAU=math.tau

def shell(name, rings, sides, ink, phase=0., caps=True):
    """Faceted loft: rings are center X/Y, Z, XY radius, optional depth factor.
    Split corners keep the art-directable face pigment independent."""
    pts=[]
    for ring in rings:
        x,y,z,r,*depth=ring
        for i in range(sides):
            a=phase+TAU*i/sides
            wav=1.+.08*math.sin(3*a+.9)+.06*math.cos(5*a+.1)
            pts.append((x+r*wav*math.cos(a),y+r*wav*math.sin(a)*(depth[0] if depth else 1.),z))
    faces=[]; shades=[]
    for j in range(len(rings)-1):
        for i in range(sides):
            nxt=(i+1)%sides
            faces.append((j*sides+i,j*sides+nxt,(j+1)*sides+nxt,(j+1)*sides+i))
            shades.append(ink[j%len(ink)][i%len(ink[j%len(ink)])])
    if caps:
        faces.extend([tuple(reversed(range(sides))),tuple(range((len(rings)-1)*sides,len(rings)*sides))])
        shades.extend([ink[0][0],ink[-1][-1]])
    draw(name,pts,faces,shades)

def draw(name, points, faces, shades):
    verts=[]; polygons=[]
    for face in faces:
        start=len(verts)
        verts.extend(points[v] for v in face)
        polygons.append(tuple(range(start,len(verts))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],polygons)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    kit._finish(obj,name,shades[0],0)
    colors=mesh.color_attributes['Paint'].data
    for polygon, color in zip(mesh.polygons,shades):
        for i in polygon.vertices:
            colors[i].color=kit._rgba(color)

def tube(name, points, radius, sides, inks):
    """Bent tube with unsealed ends, actual annular lip separate."""
    pts=[]
    for j, p in enumerate(points):
        tangent=(Vector(points[min(j+1,len(points)-1)])-Vector(points[max(0,j-1)])).normalized()
        a=tangent.cross(Vector((0,1,0))).normalized()
        b=tangent.cross(a).normalized()
        for i in range(sides):
            t=TAU*i/sides
            pts.append(Vector(p)+radius*(math.cos(t)*a+math.sin(t)*b))
    faces=[]; shades=[]
    for j in range(len(points)-1):
        for i in range(sides):
            nxt=(i+1)%sides
            faces.append((j*sides+i,j*sides+nxt,(j+1)*sides+nxt,(j+1)*sides+i))
            shades.append(inks[i%len(inks)])
    draw(name,pts,faces,shades)

def woodworks():
    shell('Amber cedar trunk',[(0,0,-1.90,.35),(0,0,-1.63,.24),(.08,-.02,.52,.11),(.14,-.07,1.56,.04)],8,
          [['492818','734429','92583a','583121','372313','674126','8e572a','684428']])
    for i,(cx,cy,z,r) in enumerate([(-.10,.01,-.68,1.02),(.12,-.06,-.12,.91),(-.17,.085,.38,.76),(.16,.06,.82,.59),(.04,-.11,1.21,.43),(.12,-.09,1.54,.24)]):
        shade=[['123124','204132','234c3a','112e27','2b5a40','183828','3a6740','174033','355b3c'],
               ['39714d','517d51','315d42','264e3e','3e7652','527c4a','67884f','305b45','4f7853'],
               ['5f8c56','769457','497449','3f7a5e','568a68','628a55','798f57','497555','568353']]
        shell(f'Asymmetric cedar whorl {i}',[(cx,cy,z-.12,r*.68,.90),(cx,cy,z,r,.90),(cx-.08,cy+.025,z+.21,r*.56,.85),(.12+(cx-.12)*.30,-.06,z+.52 if i<5 else 1.90,.035,.92)],9,shade,i*.52)
    shell('Old root buttress',[(-.21,-.19,-1.90,.24),(-.25,-.20,-1.76,.22),(.015,-.05,-1.24,.095)],5,[['714521','886038','653924','5d3520','a26b36']],.4)

def glacier():
    shell('Bedrock fractured foot',[(0,0,-2.60,.55),(-.04,.02,-2.44,.76),(.02,.02,-2.04,.65),(-.02,.01,-1.90,.56)],8,
          [['335663','477884','4f7982','264656','375b70','61868d','354d65','466965'],['4c7180','77adb3','5e879e','46687c','729da9','a8ced0','786991','598697']],.12)
    ice=[['4d97a7','79b5bc','28758f','2b647e','79a6bd','497385'],
         ['8acdd0','b3e1dd','61abba','438aa4','a4cddc','4a8ba9'],
         ['a0e9e9','def3ef','79cbd5','528baa','bcdfe8','70afc3'],
         ['c1f0ef','e9f7f3','b7e3ed','8dc9df','d9edef','abcfdc']]
    shell('Pressure split main prism',[(-.07,.03,-2.20,.46),(-.12,.04,-1.45,.54),(-.08,.04,.55,.49),(.06,.04,1.72,.38),(.23,.075,2.60,.011)],6,ice,.13)
    for i,(x,y,zt,tilt,r) in enumerate([(.47,.02,1.08,.13,.22),(-.45,-.08,1.48,-.10,.28),(-.16,-.43,.44,-.09,.22),(.13,.41,.13,.08,.28),(.42,-.33,-.40,.07,.17)]):
        shell(f'Calved flake {i}',[(x*.63,y*.64,-2.13,r*.73),(x,y,-1.35,r),(x+tilt,y,zt-.35,r*.77),(x+tilt*1.13,y+.065,zt,.012)],5,ice[i%2:],i*.61)

def forge():
    metal=['c98454','df9e65','a46143','f0bb78','965b43','af795d','eab076','b9714e']
    shell('Cast firebrick plinth',[(0,0,-2.55,.59),(0,0,-2.39,.76),(0,0,-2.26,.69)],10,
          [['553734','774941','6f4f41','463231','875443','4d3934'],['874e39','a86c4b','583d36','7c4c39']],.15)
    shell('Riveted copper pressure vessel',[(0,0,-2.31,.53),(0,0,-2.03,.652),(0,0,1.74,.652),(0,0,1.99,.53)],8,
          [metal,['655050','79564a','453746','886455','604648','66534d','a57962','704f49'],metal],.12)
    for z in [-1.65,-.95,-.25,.45,1.15]:
        shell('Hammered pressure rib',[(0,0,z-.055,.643),(0,0,z,.729),(0,0,z+.075,.643)],6,[metal],.12,caps=False)
    for s, high in [(-1,1.10),(1,1.56)]:
        path=[(s*.34,-.08,-1.92),(s*.66,-.13,-1.76),(s*.74,-.13,-1.47),
              (s*.74,-.13,high-.48),(s*.69,-.13,high-.28),(s*.62,-.13,high-.09),(s*.62,-.13,high+.11)]
        tube('Exposed return manifold',path,.116,6,metal)
        x,y=s*.62,-.13
        shell('Open-pitted crown',[(x,y,high-.03,.12),(x,y,high+.04,.195),(x,y,high+.11,.188),(x,y,high+.11,.104),(x,y,high-.05,.109)],8,
              [metal,['5c3c33','bb8760','704934','d2a375'],['3d2725','593933','694137','4c2e2a'],['382526','684038']],.15,caps=False)
    shell('Open annular heat grille',[(0,0,1.72,.56),(0,0,2.13,.77),(0,0,2.55,.73),(0,0,2.55,.50),(0,0,2.21,.46)],8,[metal,metal,['754b41','b37c54','a46e4e','d19561'],['3d2725','593933','694137','4c2e2a']],.12,caps=False)
    for x in [-.48,.46]:
        kit.box('Cast floor shoe',(x,.02,-2.34),(.21,.56,.27),'8c5950',0.0)

def export(name, h, r):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='TracksidePalisade'
    obj.data.name=name
    obj.data.materials.clear()
    obj.data.materials.append(kit.MATERIAL)
    for polygon in obj.data.polygons:
        polygon.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    coords=[v.co for v in obj.data.vertices]
    minz=min(v.z for v in coords); maxz=max(v.z for v in coords)
    scale=min(1.,r/max(math.hypot(v.x,v.y) for v in coords))
    for v in coords:
        v.x*=scale; v.y*=scale
        v.z=(v.z-minz)/(maxz-minz)*2*h-h
    obj.data.update()
    out=destination/f'{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', use_selection=True, export_yup=True,
        export_animations=False, export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=out.read_bytes(); length=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+length]); primitives=doc['meshes'][0]['primitives']; assert len(primitives)==1
    prim=primitives[0]; tri=doc['accessors'][prim['indices']]['count']//3
    verts=doc['accessors'][prim['attributes']['POSITION']]['count']
    assert {'POSITION','NORMAL','COLOR_0'}<=prim['attributes'].keys() and tri<=800 and verts<1300, (name,tri,verts)
    print(f'PALISADE_PASS {name} {tri} triangles {verts} vertices {len(data)} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name, builder, height, radius in [
        ('woodworks',woodworks,1.90,1.15),('glacier',glacier,2.60,.87),('forge',forge,2.55,.92)]:
        kit.reset()
        kit.MATERIAL.name='Palisade vertex paint'
        builder()
        export('palisade_'+name,height,radius)
