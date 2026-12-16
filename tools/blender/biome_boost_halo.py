"""Marble Race boost halo profiles in Blender surface coordinates.
blender -b -t 2 --python biome_boost_halo.py -- assets/models
Z is up in Blender, Y is up in Godot; mount at origin, no filled center.
"""
import math,json,struct,sys
from pathlib import Path
import bpy
def rgba(hex_color):
    def linear(v):
        return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(hex_color[i:i+2],16)/255) for i in [0,2,4])+(1.,)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat=bpy.data.materials.new('Boost halo vertex paint')
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bs=nodes.get('Principled BSDF')
    paint=nodes.new('ShaderNodeVertexColor')
    paint.layer_name='Paint'
    mat.node_tree.links.new(paint.outputs['Color'],bs.inputs['Base Color'])
    return mat

TAU=math.tau
def radians(deg): return deg*TAU/360

def ribbon(name,angle_a,angle_b,n,curve,colors):
    """Continuous strip with separately painted outer/exterior bevels and core."""
    vertices=[]; faces=[]; bands=[]
    lanes=(0.,.20,.80,1.)
    for j in range(n+1):
        f=j/n
        theta=radians(angle_a+(angle_b-angle_a)*f)
        r,w,h=curve(f)
        for k,across in enumerate(lanes):
            radius=r+w*across
            height=h+(0.012 if k in (1,2) else 0)
            vertices.append((radius*math.cos(theta),radius*math.sin(theta),height))
    for j in range(n):
        for k in range(3):
            i=j*4+k
            faces.append((i,i+1,i+5,i+4))
            bands.append(k)
    layer=[]; polygons=[]
    for f in faces:
        start=len(layer); layer.extend(vertices[i] for i in f)
        polygons.append(tuple(range(start,len(layer))))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(layer,[],polygons); mesh.update()
    obj=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    mesh.materials.append(MATERIAL)
    mesh.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    paint=mesh.color_attributes['Paint'].data
    for polygon,band in zip(mesh.polygons,bands):
        for i in polygon.vertices:
            paint[i].color=rgba(colors[band])

def woodworks():
    # Three broad interleaved turbine blades, lighter pinstriped rims.
    for i,angle in enumerate([8,128,248]):
        def curve(f):
            v=math.sin(math.pi*f)
            return (.51+.055*(1-f)-.035*v,.044+.116*v,.024*math.sin(TAU*f+i*.58))
        ribbon('Curved brass turbine band',angle,angle+104,14,curve,
               ('ffe9a8','d6a54e','fff2bf'))
        def hairline(f):
            return (.645+.015*math.sin(math.pi*f),.021+.012*math.sin(math.pi*f),-.030)
        ribbon('Twin outboard hairline inlay',angle+27,angle+70,7,hairline,
               ('efbd64','fff0b0','ffda83'))

def glacier():
    # Hand-authored radial breakpoints give sharply stepped split facets.
    for i,angle in enumerate([7,97,187,277]):
        def curve(f):
            p=[(.55,.073,-.03),(.49,.145,-.015),(.48,.181,.024),
               (.53,.153,.049),(.46,.157,-.012),(.51,.116,-.036),(.58,.062,-.01)]
            return p[min(6,round(f*6))]
        ribbon('Fractured ice aurora arc',angle,angle+67,6,curve,
               ('8bdded','ccf6fa','f7ffff'))
        def facet(f):
            return (.57-.055*math.sin(math.pi*f),.038+.092*math.sin(math.pi*f),.018)
        ribbon('Floating diamond flare',angle+73,angle+83,4,facet,
               ('62cbdc','bbf4f3','ebffff'))

def forge():
    for i,angle in enumerate([12,132,252]):
        def curve(f):
            return (.53-.045*math.sin(math.pi*f)+.018*f,.057+.127*math.sin(math.pi*f),
                    -.042+.078*f)
        ribbon('Swept copper plasma band',angle,angle+92,11,curve,
               ('eb8041','ffbc67','ffe1a3'))
        def fin(f):
            return (.590+.034*f,.033+.038*math.sin(math.pi*f),-.048)
        ribbon('Offset exhaust fin',angle+98,angle+113,4,fin,
               ('d86633','ffaa57','ffd08c'))
        def filament(f):
            return (.436+.028*f,.028+.013*math.sin(math.pi*f),.041)
        ribbon('Short internal plasma filament',angle+37,angle+69,5,filament,
               ('e78743','ffc584','fff0bf'))

def export(name):
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join(); obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='BoostHalo'; obj.data.name=name
    obj.data.materials.clear(); obj.data.materials.append(MATERIAL)
    for p in obj.data.polygons: p.material_index=0
    modifier=obj.modifiers.new('Triangulation','TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    pts=[v.co for v in obj.data.vertices]
    rmin=min(math.hypot(x,y) for x,y,z in pts); rmax=max(math.hypot(x,y) for x,y,z in pts)
    assert .43<=rmin<rmax<=.70001 and max(abs(z) for x,y,z in pts)<=.11,(name,rmin,rmax)
    out=destination/f'{name}.glb'
    bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False)
    data=out.read_bytes(); length=struct.unpack_from('<I',data,12)[0]; gltf=json.loads(data[20:20+length]); prim,=gltf['meshes'][0]['primitives']
    tris=gltf['accessors'][prim['indices']]['count']//3
    assert tris<=650 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gltf.get('textures'),(name,tris)
    print(f'BOOST_PASS {name}: {tris} tris {len(data)} bytes radial [{rmin:.3f},{rmax:.3f}]')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',woodworks),('glacier',glacier),('forge',forge)]:
        MATERIAL=reset()
        builder(); export('boost_halo_'+name)
