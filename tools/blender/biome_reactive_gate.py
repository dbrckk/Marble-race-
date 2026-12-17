"""Marble Race removable physics-mounted hazard shells plus state lens.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_reactive_gate.py -- assets/models
Godot collider stays 1.65 x .82 x .76 m. Blender Z-up to Godot Y-up.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def painted(name,pts,faces,inks):
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(pts[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;kit._finish(o,name,inks[0],0)
    layer=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,inks):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c
    return o

def banded_case(name,levels,cutx,cuty,paints):
    """Contiguous octagonal contact hull with color-separated real bevels."""
    n=12;points=[];faces=[];inks=[]
    for z,x,y in levels:
        inner=(x-cutx)*.86
        pocket=min(y,.344)
        points.extend([(-x+cutx,-y,z),(-inner,-pocket,z),(inner,-pocket,z),
                       (x-cutx,-y,z),(x,-y+cuty,z),(x,y-cuty,z),(x-cutx,y,z),
                       (inner,pocket,z),(-inner,pocket,z),(-x+cutx,y,z),(-x,y-cuty,z),(-x,-y+cuty,z)])
    faces.append(tuple(reversed(range(n))));inks.append(paints[0][0])
    for j in range(len(levels)-1):
        for i in range(n):
            k=(i+1)%n;faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            inks.append(paints[j][i%len(paints[j])])
    cap=(len(levels)-1)*n
    faces.append(tuple(range(cap,cap+n)));inks.append(paints[-1][-1])
    return painted(name,points,faces,inks)

def plate(name,x,y,z,w,d,h,ink):
    return kit.box(name,(x,y,z),(w,d,h),ink,0.)

def xz_prism(name,outline,side,near,far,ink):
    face_a,face_b=sorted([side*near,side*far])
    return kit.prism(name,outline,face_a,face_b,ink,0.)

def lamp_tile(name,x,z,w,h,near=.365,far=.378,ink='ffffff'):
    # Eight-sided wide signal lens, mirrored across the moving body. The
    # renderer can multiply or emit the real phase tint separately.
    dx=w*.5; dy=h*.5
    contour=[(x-dx+.038,z-dy),(x+dx-.038,z-dy),(x+dx,z-dy+.025),(x+dx,z+dy-.025),
             (x+dx-.038,z+dy),(x-dx+.038,z+dy),(x-dx,z+dy-.025),(x-dx,z-dy+.025)]
    for side in (-1,1):
        xz_prism(name,contour,side,near,far,ink)

def top_tile(name,x,y,w,d,h,ink='ffffff'):
    plate(name,x,y,h,w,d,.009,ink)

def join(objects,label):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name=label;o.data.name=label
    o.data.materials.clear();o.data.materials.append(kit.MATERIAL)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    return o

def wood():
    banded_case('Laminated oak deck sweeper',
        [(-.41,.63,.24),(-.37,.75,.30),(-.285,.825,.38),(.21,.825,.38),(.33,.79,.34),(.392,.70,.255)],
        .134,.091,[['56382c'],['a17457','8b5a3f','775041','a37958'],['966441','674637','b47c51','694736'],
         ['78503c','ae8056','644739','886047'],['bb8757','b37848','9e704b','c49a68'],['b78d59','927050']])
    for side in (-1,1):
        lampbase=[(-.57,-.086),(.57,-.086),(.64,.015),(.57,.199),(-.57,.199),(-.64,.015)]
        xz_prism('Dark recessed driven strip ferrule',lampbase,side,.349,.365,'3d3437')
        for x in (-.644,.644):
            outline=[(x-.039,-.260),(x+.043,-.246),(x+.056,.21),(x-.013,.231),(x-.056,.156)]
            xz_prism('Machined soft-brass upright collar',outline,side,.35,.377,'bb9365')
    for x in (-.51,.51):
        plate('Short broad beveled end-grip face on top',x,0,.394,.198,.39,.032,'785548')
    shell=join(list(bpy.context.scene.objects),'ReactiveShell')
    for x in (-.338,.0,.338):
        lamp_tile('Wide segmented signal on actual sweeping body',x,.054,.306,.141)
    for x in (-.27,.0,.27):
        top_tile('Wood crest lens strip',x,0,.224,.103,.405)
    return shell

def glacier():
    banded_case('Asymmetric cold-lab shutter crown',
        [(-.41,.60,.25),(-.36,.74,.31),(-.22,.825,.38),(.068,.825,.38),(.20,.80,.36),
         (.329,.71,.29),(.392,.60,.208)],.133,.096,
        [['2b475e'],['355e7a','56849c','3a657e','54869f'],['5d98af','669fb3','427e96','81aebf'],
         ['7fadb9','406f8b','659ab1','619cad'],['5d8ca6','9ec6cd','5388a5','85b4c4'],
         ['9fc3cd','86b1c2','b8d5d9','8bbac8'],['a7c7d0']])
    for side in (-1,1):
        outline=[(-.58,-.252),(.56,-.252),(.64,-.183),(.55,.012),(-.57,.012),(-.64,-.09)]
        xz_prism('Deep graphite face of frost status gallery',outline,side,.349,.365,'2d465f')
        for x in (-.550,.550):
            outline=[(x-.07,.122),(x+.05,.143),(x+.091,.255),(x-.06,.232)]
            xz_prism('White pressure cleavage facet',outline,side,.301,.348,'b8dce2')
    for x in (-.535,.535):
        plate('Short ice crown landing bearing',x,0,.395,.101,.242,.030,'a8cdd5')
    shell=join(list(bpy.context.scene.objects),'ReactiveShell')
    for x in (-.294,.294):
        lamp_tile('Pair of broad molecular frosted lenses',x,-.115,.49,.145)
    for x in (-.28,.28):
        top_tile('Split crystal lip light',x,0,.35,.137,.405)
    return shell

def forge():
    banded_case('Heavy cast active piston hood',
        [(-.41,.59,.22),(-.35,.67,.28),(-.23,.66,.29),(.087,.70,.32),(.19,.825,.38),(.317,.825,.38),(.392,.71,.283)],
        .12,.075,[['3e3541'],['6a534f','5f4b51','775752','523f48'],['785652','926652','654a50','8c6358'],
         ['a5795a','775749','896555','81594d'],['6a5558','8b6a61','745a56','816459'],
         ['8b7770','a88771','927565','b09477'],['836b61']])
    for side in (-1,1):
        outline=[(-.62,.147),(.62,.147),(.69,.188),(.66,.302),(.58,.350),(-.57,.350),(-.68,.288),(-.68,.203)]
        xz_prism('Dark oxide power lens slot',outline,side,.362,.369,'433641')
    for x in (-.637,.637):
        plate('Cast brass striking face shoulder on top',x,0,.392,.145,.49,.036,'b28f72')
    shell=join(list(bpy.context.scene.objects),'ReactiveShell')
    for x in (-.446,-.15,.15,.446):
        lamp_tile('Four molten piston power status cells',x,.245,.254,.130,.369,.378)
        top_tile('Crown bright slot',x,0,.19,.146,.405)
    return shell

def export(name,shell):
    signal=join([o for o in bpy.context.scene.objects if o.type=='MESH' and o!=shell],'ReactiveSignal')
    bpy.ops.object.select_all(action='SELECT')
    assert all(abs(v.co.x)<=.82501 and abs(v.co.y)<=.38001 and abs(v.co.z)<=.41001
               for o in (shell,signal) for v in o.data.vertices)
    file=destination/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    assert len(gl['meshes'])==2 and {n['name'] for n in gl['nodes']}=={'ReactiveShell','ReactiveSignal'}
    assert not gl.get('textures') and all(not n.keys()&{'translation','rotation','scale','matrix'} for n in gl['nodes'])
    tris=[]
    for mesh in gl['meshes']:
        p,=mesh['primitives'];assert p['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'}
        tris.append(gl['accessors'][p['indices']]['count']//3)
    assert sum(tris)<=760,(name,tris)
    print(f'REACTIVE_GATE_PASS {file.name}: {tris} tris {len(data)} bytes; within 1.65 x .82 x .76')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'reactive_gates'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        kit.reset();kit.MATERIAL.name='Reactive obstacle baked paint'
        export('reactive_gate_'+name,builder())
