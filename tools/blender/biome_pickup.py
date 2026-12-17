"""Marble Race authored physical pickup shells. Original six profiles, no glyphs.
blender -b -t 2 --python biome_pickup.py -- assets/models
The compositor's two original glyphs at Godot z ±.394 remain separate.
"""
import json, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

# Godot projected X/-Y points from rare_item_art.gd, in original order.
PROFILES=[
 [(0,-.73),(.59,-.10),(.59,.11),(0,.73),(-.59,.11),(-.59,-.10)],
 [(0,-.86),(.46,-.19),(.46,.37),(.25,.60),(-.25,.60),(-.46,.37),(-.46,-.19)],
 [(-.46,-.50),(.46,-.50),(.74,-.25),(.74,.25),(.46,.50),(-.46,.50),(-.74,.25),(-.74,-.25)],
 [(-.55,-.57),(.55,-.57),(.70,-.22),(.57,.27),(0,.65),(-.57,.27),(-.70,-.22)],
 [(0,-.80),(.65,-.38),(.48,.50),(0,.73),(-.48,.50),(-.65,-.38)],
 [(-.66,-.50),(0,-.76),(.66,-.50),(.55,.27),(0,.78),(-.55,.27)]]
# Per-effect: jacket, ribs, outer glint, contrasting joint, inner glint, two dark glass pigments.
THEMES={
 'turbo':('224151','2e8193','9ce1e4','39798b','66b9c6','183045','122335'),
 'spring':('574532','a5854a','f6e2a5','936848','d0ab71','36271f','211d27'),
 'pulse':('43415f','795ca6','ddc4f6','8050a0','9a69bd','322544','211c38'),
 'stabilizer':('304d49','448e78','c2e8cc','427d6d','64ad91','1d3c3a','152b31'),
 'slingshot':('513c43','aa6750','edc09f','915844','d28265','3f2a32','2d222d'),
 'aegis':('314b72','537fb8','c5dbef','5173a1','6f9acb','1d2c49','161f34'),
}
# Rubbed hardware joints are facets on the actual shoulder plate, not extra
# sticker planes. A different sequence of reflective sectors suggests the
# component: turbine blades, brackets, staggered crystal, or shield armor.
PATTERNS={
 'turbo': 'LDRDLLDRDLLD',
 'spring': 'LRRDLRDLRRDLRD',
 'pulse': 'LDRDLDRDLDRDLDRD',
 'stabilizer': 'RLDLDLRRLDLDLR',
 'slingshot': 'LLDRDLDRDLLD',
 'aegis': 'RLLDRDRLLDRD',
}

def sculpt(name,poly,ink,pattern):
    jacket, ribs, glint, joint, rim, glass, core=ink
    # Keep one vertex per original silhouette corner on each contour.
    # Facet paint changes by corner interval and bevel, not subdivided strips.
    base=[(x,-y) for x,y in poly]
    n=len(base)
    # Wedge pleats start after the extreme 98%-scaled legacy outside
    # footprint. An interior wide charcoal plate keeps the glyph legible.
    rings=[(.674,-.354),(.746,-.374),(.814,-.346),(.899,-.293),
           (.98,-.161),(.98,.161),(.899,.293),(.814,.346),(.746,.374),(.674,.354)]
    points=[(x*scale,depth,z*scale) for scale,depth in rings for x,z in base]
    ordering=sum(base[i][0]*base[(i+1)%n][1]-base[(i+1)%n][0]*base[i][1] for i in range(n))
    faces=[]; paints=[]
    for j in range(len(rings)-1):
        for i in range(n):
            k=(i+1)%n
            faces.append((j*n+k,j*n+i,(j+1)*n+i,(j+1)*n+k))
            row=min(j,len(rings)-2-j)
            signal=pattern[(i*2+i%2)%len(pattern)]
            paint = (
                rim if row==0 else
                glint if row==1 and signal!='D' else rim if row==1 else
                {'L':ribs,'D':joint,'R':jacket}[signal] if row==2 else
                ribs if row==3 and i%3==0 else
                jacket
            )
            paints.append(paint)
    for end,sign in [(0,-1),(len(rings)-1,1)]:
        cap=len(points)
        points.append((0.,sign*.341,0.))
        for i in range(n):
            face=(end*n+i,end*n+(i+1)%n,cap)
            faces.append(face if sign==-1 else face[::-1])
            paints.append(glass if (i%4 in [1,2]) else core)
    if ordering<0: faces=[tuple(reversed(f)) for f in faces]
    v=[]; indices=[]
    for f in faces:
        at=len(v); v.extend(points[i] for i in f); indices.append(tuple(range(at,len(v))))
    m=bpy.data.meshes.new(name);m.from_pydata(v,[],indices);m.update()
    o=bpy.data.objects.new('PickupShell',m);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    kit._finish(o,'PickupShell',jacket,0)
    layer=m.color_attributes['Paint'].data
    for polygon,h in zip(m.polygons,paints):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    m.color_attributes.active_color=m.color_attributes['Paint']
    file=destination/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=380 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures')
    vertices=gl['accessors'][prim['attributes']['POSITION']]['count']
    assert vertices<=390,(name,vertices)
    print(f'PICKUP_SHELL_PASS {file.name}: {tris} triangles; {vertices} indexed vertices; {len(data)} bytes; shape scaled .98; abs Z <= .374m')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'
    destination.mkdir(parents=True,exist_ok=True)
    for name,profile in zip(THEMES,PROFILES):
        kit.reset();kit.MATERIAL.name='Pickup component painted bevels'
        sculpt('pickup_'+name,profile,THEMES[name],PATTERNS[name])
