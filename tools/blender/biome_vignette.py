"""Marble Race landmark scenes, originally modeled for the course-side bank.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_vignette.py -- assets/models/vignettes
Blender (x,-depth,z) is Godot (x,z,depth). One opaque indexed surface.
"""
from pathlib import Path
import math,json,struct,sys
import bpy
from mathutils import Vector

def color(h):
    def linear(v):return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1.,)

def painted(name,pts,faces,inks):
    v=[]; indices=[]
    for f in faces:
        at=len(v);v.extend(pts[i] for i in f);indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o
    m.materials.append(MAT)
    layer=m.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    m.color_attributes.active_color=layer
    for polygon,h in zip(m.polygons,inks):
        c=color(h)
        for i in polygon.vertices:layer.data[i].color=c
    return o

def box(name,xyz,size,h,rotation=None):
    hx,hy,hz=[v*.5 for v in size]
    v=[(a,b,c) for c in (-hz,hz) for a,b in [(-hx,-hy),(hx,-hy),(hx,hy),(-hx,hy)]]
    f=[(3,2,1,0),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]
    o=painted(name,v,f,[h]*len(f))
    o.location=xyz
    if rotation is not None:o.rotation_euler=rotation
    return o

def rail(name,a,b,w,d,h):
    a,b=Vector(a),Vector(b)
    r=(b-a).to_track_quat('Z','Y').to_euler()
    return box(name,(a+b)*.5,(w,d,(b-a).length),h,r)

def loft(name,center,rings,n,colors,axis=(0,0,1),phase=0., caps=True):
    """Turned metal, bevel extrusion, or assymmetric mineral cleave along actual axis."""
    t=Vector(axis).normalized();u=Vector((1,0,0));v=t.cross(u)
    points=[]
    for r,h,*delta in rings:
        x,y=delta if delta else (0.,0.)
        points.extend([Vector(center)+t*h+u*(x+r*math.cos(phase+i*math.tau/n))+v*(y+r*math.sin(phase+i*math.tau/n))
                       for i in range(n)])
    faces=[];inks=[]
    if caps:faces.append(tuple(reversed(range(n))));inks.append(colors[0])
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i))
            ink=colors[j];inks.append(ink[i%len(ink)] if isinstance(ink,tuple) else ink)
    if caps:faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)));inks.append(colors[-1])
    return painted(name,points,faces,inks)

def flow(name,sections,inks):
    """A wide, gently folded opaque stream ribbon fed into a modeled basin."""
    pts=[]
    for x,y,z,width in sections:
        pts.extend([(x-width*.5,y,z),(x-width*.10,y-.048,z+.035),(x+width*.50,y+.032,z)])
    faces=[]; colors=[]
    for i in range(len(sections)-1):
        for j in range(2):
            a=i*3+j;faces.append((a+3,a+4,a+1,a));colors.append(inks[(i+j)%len(inks)])
    # Different sides readable if player looks across the ribbon while in motion.
    vert=[]; idx=[]
    for p in faces:
        at=len(vert);vert.extend(pts[j] for j in p);idx.append(tuple(range(at,len(vert))))
    return painted(name,vert,idx,colors)

def wood():
    box('Mill floodwall base',(0,0,.25),(6.45,3.98,.66),'665647')
    box('Stonework under the waterwheel',(.38,.48,.67),(5.5,2.38,.26),'91816a')
    box('Triangular stone buttress slab',(-2.01,.5,2.79),(1.72,2.57,4.14),'745745')
    box('Broad yellow oak siding',(0,1.30,3.46),(5.99,.64,5.08),'9a7253')
    for x in (-2.66,-1.27,.09,1.37,2.71):
        box('Structural black edged oak stud',(x,.89,3.38),(.25,.33,5.56),'624638')
    for z in (1.29,5.70):
        box('Horizontal pegged timber tie',(0,.79,z),(6.30,.55,.37),'754f3a')
    for side in (-1,1):
        for y in (-.98,1.42):
            rail('Copper standing-seam gable edge',(side*3.04,y,5.62),(0,y,7.0),.19,.25,'bc845e')
        roof=box('Dark pitched copper roof skin',(side*1.52,.23,6.31),(3.36,2.78,.17),'78594d',(0,side*.43,0))
        box('Projecting folded eave',(side*3.09,.21,5.76),(.23,2.76,.18),'ab7454')
    for z in (2.1,3.05,4.0,4.97):
        box('Window-height vertical cedar panel',(-1.91,-.80,z),(.97,.24,.68),'9b7350')
    # Genuine open-slotted wheel, with a second support rim and castellated scoops.
    C=(.38,-1.12,2.96)
    for offset in (-.29,.29):
        loft('Mechanical waterwheel iron and wood hoops',C,[(2.15,offset-.078),(2.28,offset-.056),(2.28,offset+.056),
             (2.16,offset+.078),(2.03,offset+.078),(2.03,offset-.078),(2.15,offset-.078)],18,
             ['9e6845','d4a46f','684a38','b88154','835a41','75503a'],(0,-1,0),caps=False)
    for i in range(12):
        t=i*math.tau/12
        def at(r,y):return (.38+r*math.cos(t),y,2.96+r*math.sin(t))
        rail('Radial mortised kiln oak spoke',at(.32,-1.28),at(2.12,-1.28),.21,.25,'ad7c55')
        box('Broad dark water scoop',at(2.21,-1.10),(.55,.65,.16),'986147',(0,math.pi/2-t,0))
    loft('Broad turned brass axle cap',C,[(.29,-.39),(.43,-.29),(.43,.34),(.39,.46),(.26,.65),(.20,.68)],
        12,['835946','705145','a87855','c49162','ddb07d','b58d64'],(0,-1,0))
    rail('Upslope dark wooden water chute',(-2.94,-1.04,5.28),(-.95,-1.03,4.46),.68,.73,'724d41')
    flow('Clear turquoise water feeding the turning buckets',[
        (-2.96,-1.48,5.38,.49),(-2.45,-1.52,5.18,.54),(-1.92,-1.54,4.97,.56),
        (-1.30,-1.54,4.70,.57),(-.93,-1.57,4.39,.51),(-1.06,-1.59,3.78,.41),
        (-1.25,-1.54,3.15,.22)],['8dbfc2','67a5ad','54a5ae','acd4d2'])
    box('Millrace headwater visible beyond the wheel',(.15,-1.36,.63),(5.47,1.25,.083),'4e8e99')
    for x in (-1.86,-.77,.41,1.55):
        box('Pale stream seam in the millrace',(x,-1.78,.684),(.64,.052,.035),'94bec0')

def glacier():
    box('Dark glacial bedrock foundation',(0,0,.29),(6.42,3.62,.74),'425b75')
    loft('Host rock rising left face',(-1.52,.63,0),[(1.36,.29),(1.42,1.17),(.97,2.22,-.07,0),
         (1.08,3.0,.07,0),(.93,4.37,-.04,0),(1.15,5.75,-.10,.10),(.95,7.26,-.12,.11),(.37,7.99,-.48,.13)],
         7,['496a88','678a9f','405f7d','557b98',('638da7','80abbf','4e7795','88abbc'),
         '557996','819fac','a3c7d0'],phase=.22)
    loft('Right rising cleft wall',(1.32,.68,0),[(1.45,.31),(1.48,1.39),(1.27,2.32,.13,.06),
         (1.22,3.36,.09,.06),(1.07,5.,.04,.105),(.95,6.18,.07,.08),(.44,7.12,.34,.10),(.11,7.62,.30,.15)],
         8,['486985','66869d','384d6d','55849f','6088a6','729cb5','a1c4cf','b3d4d7'],phase=.30)
    for i,(x,y,top,rad,shift) in enumerate([(-2.12,-.98,6.52,.73,-.37),(-1.25,-.64,5.12,.49,-.41),
           (.71,-.62,5.52,.53,.27),(1.60,-.79,7.16,.65,.36),(2.37,-.73,3.95,.49,.30),
           (-2.60,-1.27,2.55,.37,-.23)]):
        loft('Oblique layered sapphire cleft blade',(x,y,0),[
              (rad*.69,.42),(rad,.87),(rad*.93,top*.34,shift*.24,0),
              (rad*.89,top*.45,shift*.34,-.03),(rad*.79,top*.51,shift*.39,-.06),
              (rad*.7,top*.72,shift*.65,-.09),(rad*.65,top*.82,shift*.72,-.08),(.024,top,shift,-.13)],6,
              ['5c87a1',('74a9bc','a6c5d5','4b84a9','7aa5c0'),
               ('679eb8','5b94b7','9ccdde','688faf'),'a8ccda',
               ('76a9c5','a0c9d4','6da5c2','8fbace'),'8bb8d1',
               ('c3e1e7','92bfd5','b5dce1','a9cbdc'),'cadfe6'],phase=i*.41)
    flow('Frozen turquoise water cascading visibly through the cleft',[
        (-.37,-1.16,7.37,.51),(-.40,-1.31,6.81,.67),(-.29,-1.44,6.02,.83),
        (-.37,-1.53,5.06,.92),(-.19,-1.65,3.96,1.05),(-.05,-1.81,2.86,1.23),
        (.05,-1.92,1.78,1.48),(.21,-2.05,.79,1.89)],['3caed4','3bbadf','72dce8','4ccde8'])
    box('Blue frozen plunge pool',(0,-1.33,.58),(5.09,1.59,.18),'56bed1')
    for i,x in enumerate((-1.63,-.83,-.63,.37,1.05,1.77)):
        box('Shallow pale pool crease',(x,-1.78+i*.11,.682),(.65,.064,.043),'a9e3e5')

def forge():
    box('Dark loadbearing foundry foundation',(0,0,.24),(6.55,3.90,.64),'56464c')
    for side in (-1,1):
        x=side*2.50
        rail('Stout angled crucible crane upright',(x,-.32,.48),(side*2.19,.40,7.16),.49,.72,'735b57')
        rail('Diagonal braced service bay stand',(side*2.61,.62,1.06),(side*1.35,.76,4.10),.28,.49,'80635b')
        for z in (1.16,3.07,5.76):
            box('Oxidized copper sheet collars',(x-(.05+.037*z)*side,-.16,z),(.69,1.02,.22),'aa7c62')
    box('Twin-metal crane upper bridge',(0,.52,7.20),(5.88,.80,.62),'805d55')
    box('Structural upper copper sight edge',(0,.07,7.20),(5.62,.16,.135),'c89269')
    for x in (-1.36,.66):
        rail('Actual suspended steel sling',(x,.40,6.92),(x-.30,-.10,5.11),.116,.11,'b1937e')
    # Wide open copper lip tilted toward the viewer, backed by a dark cast bowl.
    loft('Tilted suspended smelting crucible',(-.48,.40,3.70),[
         (.43,0),(.72,.195),(1.02,.55),(1.19,1.14),(1.25,1.48),(1.225,1.64),(1.12,1.73),
         (.95,1.73),(.91,1.57),(.80,1.24),(.64,.78),(.48,.43)],14,
         ['694b50','a1725b','825653','755450','af7c5c','ad7757','dca975','9a614c',
          '734449','755050','b77551','7d514d'],(0,.40,.9165),phase=.10)
    box('Dross catch basin industrial floor',(.47,-.84,.70),(4.65,2.20,.32),'6d5553')
    for y in (-1.84,.16):
        box('Wide cast copper trough rim',(.47,y,.93),(4.82,.33,.41),'9a6c54')
    for x in (-1.77,2.74):
        box('Hollow trough cast end rim',(x,-.84,.93),(.27,2.19,.39),'8a6150')
    box('Trough warm internal metal pool',(.45,-.84,.87),(4.32,1.68,.08),'a97849')
    flow('Broad bronze-orange descending molten stream',[
        (.20,-.41,5.41,.76),(.47,-.84,5.16,.71),(.68,-1.06,4.76,.66),(.89,-1.33,4.14,.55),
        (1.05,-1.43,3.56,.47),(1.15,-1.49,2.87,.44),(1.21,-1.54,2.24,.46),
        (1.29,-1.59,1.53,.57),(1.38,-1.65,.95,.92)],['e99a2f','ffbb46','ffcd68','f5a939'])
    for i,x in enumerate((-1.00,-.55,.15,1.17,1.76)):
        box('Molten pool surface glints',(x,-1.02+i*.06,.921),(.58,.14,.026),'e5a450')

def export(stem):
    if stem == 'vignette_woodworks':
        # Mark rotor-only vertices temporarily using paint alpha while
        # joining the separate sculpt parts. The turned axle stays fixed.
        rotor_prefixes=('Mechanical waterwheel iron and wood hoops',
                        'Radial mortised kiln oak spoke','Broad dark water scoop')
        for part in bpy.context.scene.objects:
            if part.type=='MESH' and part.name.startswith(rotor_prefixes):
                for ink in part.data.color_attributes['Paint'].data:
                    ink.color=(ink.color[0],ink.color[1],ink.color[2],0.0)
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o.name='SceneryVignette';o.data.name=stem
    o.data.materials.clear();o.data.materials.append(MAT)
    for p in o.data.polygons:p.material_index=0
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    o.data.color_attributes.active_color=o.data.color_attributes['Paint']
    if stem == 'vignette_woodworks':
        # The material stays opaque. Export this flag in the otherwise
        # unused UV slot; glTF strips alpha from opaque vertex paint.
        data=o.data.color_attributes['Paint'].data
        flags=o.data.uv_layers.new(name='MillRotor')
        for loop in o.data.loops:
            flags.data[loop.index].uv=(1.0 if data[loop.vertex_index].color[3]<0.5 else 0.0,0.0)
        for ink in data: ink.color=(*ink.color[:3],1.0)
    # Preserve the measured play-side contract even if an artist increases a
    # local projection. The original motifs and geometry remain fully intact.
    points=[v.co for v in o.data.vertices]
    xfit=min(1.,3.34/max(abs(v.x) for v in points))
    yfit=min(1.,2.14/max(abs(v.y) for v in points))
    for v in points:v.x*=xfit;v.y*=yfit
    assert stem!='vignette_woodworks' or xfit==1., 'Rotor axle X must match the shader'
    assert all(abs(x)<=3.35001 and abs(y)<=2.15001 and -.10001<=z<=8.20001 for x,y,z in points),(stem,[(min(v[i] for v in points),max(v[i] for v in points)) for i in range(3)])
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=(stem=='vignette_woodworks'))
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    channels={'POSITION','NORMAL','COLOR_0'}
    if stem=='vignette_woodworks': channels.add('TEXCOORD_0')
    assert tris<=1800 and prim['attributes'].keys()==channels and not gl.get('textures'),(stem,tris)
    print(f'VIGNETTE_PASS {file.name}: {tris} tris {len(data)} bytes; height {max(v.z for v in points):.3f}, X/Z {max(abs(v.x) for v in points):.3f}/{max(abs(v.y) for v in points):.3f}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'vignettes'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        if len(args)>1 and name not in args[1:]: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        MAT=bpy.data.materials.new('Scenery baked paint');MAT.use_nodes=True
        nodes=MAT.node_tree.nodes; paint=nodes.new('ShaderNodeVertexColor');paint.layer_name='Paint'
        p=nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.58
        MAT.node_tree.links.new(paint.outputs['Color'],p.inputs['Base Color'])
        builder();export('vignette_'+name)
