"""Marble Race continuous painted checkpoint strips, original Blender geometry.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_split_deck.py -- assets/models/split_decks
Blender Z-up maps to Godot Y-up, +Godot Z is approach, timing center is local Z=0.
"""
import json, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def poly(coords,height,ink):
    signed=sum(x*coords[(i+1)%len(coords)][1]-coords[(i+1)%len(coords)][0]*y for i,(x,y) in enumerate(coords))
    if signed<0: coords=coords[::-1]
    shapes.append(([(x,y,height) for x,y in coords],ink))

def rect(x0,x1,y0,y1,z,ink):
    poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],z,ink)

def substrate(top,edge,border):
    outer=[(-5.39,-.27),(-5.24,-.33),(5.24,-.33),(5.39,-.27),
           (5.39,.27),(5.24,.33),(-5.24,.33),(-5.39,.27)]
    inset=[(-5.36,-.263),(-5.23,-.315),(5.23,-.315),(5.36,-.263),
           (5.36,.263),(5.23,.315),(-5.23,.315),(-5.36,.263)]
    poly(inset,.003,top)
    # Opaque backed, shallow inlay carrier, not a physical speed bump.
    shapes.append(([(x,y,-.014) for x,y in outer[::-1]],border))
    for j in range(len(outer)):
        k=(j+1)%len(outer)
        shapes.append(([(*outer[j],-.014),(*outer[k],-.014),(*inset[k],.003),(*inset[j],.003)],edge))

def strip_core(mid,pale,low):
    rect(-5.33,5.33,-.076,.076,.010,mid)
    rect(-5.31,5.31,-.033,.033,.014,pale)
    for sign in (-1,1):
        ya,yb=sorted((sign*.080,sign*.109))
        rect(-5.32,5.32,ya,yb,.009,low)

def wood():
    substrate('403732','4f423a','271f20')
    strip_core('bb8956','f5dec0','896751')
    # Large bookmatched alternating marquetry inlays, central seam uninterrupted.
    for sign in (-1,1):
        for i in range(12):
            x=-4.89+i*.888
            for side in (-1,1):
                poly([(x+side*.015,sign*.118),(x+side*.399,sign*.178),
                      (x+side*.385,sign*.266),(x+side*.016,sign*.211)],.008,
                     ['a98061','cc9f75','e6bc94','916b54'][(i+int(side>0)+int(sign>0))%4])
            poly([(x-.11,sign*.182),(x,sign*.14),(x+.11,sign*.182),(x,sign*.224)],.011,'f5ddbf')
        a,b=sorted((sign*.277,sign*.296))
        rect(-5.22,5.22,a,b,.007,'a58064')

def glacier():
    substrate('263c4d','405970','24313e')
    strip_core('7dacc5','d7f0f3','5b879c')
    for sign in (-1,1):
        for i in range(11):
            x=-4.74+i*.948
            poly([(x-.43,sign*.196),(x-.14,sign*.119),(x+.36,sign*.187),(x+.16,sign*.264)],.007,
                ['789eae','5b879f','8cb4c6'][i%3])
            poly([(x+.08,sign*.187),(x+.22,sign*.139),(x+.39,sign*.184),(x+.23,sign*.232)],.008,'b8dfe5')
            poly([(x-.29,sign*.19),(x-.11,sign*.134),(x+.10,sign*.188),(x-.08,sign*.238)],.009,'a1c9d5')
            poly([(x-.137,sign*.187),(x-.06,sign*.16),(x+.07,sign*.188),(x-.039,sign*.221)],.010,'deeff0')
        a,b=sorted((sign*.274,sign*.295))
        rect(-5.24,5.24,a,b,.007,'759cad')

def forge():
    substrate('392f38','55454b','2c242b')
    strip_core('b28e73','f3dfc5','876751')
    for sign in (-1,1):
        for i in range(12):
            x=-5.15+i*.875
            # Repeated engraved analogue gauge tick lengths, no words or arrows.
            a,b=sorted((sign*.119,sign*.290))
            rect(x,x+.635,a,b,.006,'684c4b' if i%2 else '745958')
            for j,len_y in enumerate([.088,.114,.145,.108,.086]):
                x0=x+.07+j*.114
                a,b=sorted((sign*.133,sign*(.133+len_y)))
                rect(x0,x0+(.056 if j==2 else .038),a,b,.011,'e1c0a1' if j==2 else 'b28b76')
        a,b=sorted((sign*.281,sign*.303))
        rect(-5.18,5.19,a,b,.008,'987863')

def export(stem):
    points=[];polys=[]
    for coords,ink in shapes:
        i=len(points); points.extend(coords); polys.append(tuple(range(i,len(points))))
    m=bpy.data.meshes.new(stem);m.from_pydata(points,[],polys);m.update()
    o=bpy.data.objects.new('SplitDeck',m);bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    kit._finish(o,'SplitDeck','645658',0)
    layer=m.color_attributes['Paint'].data
    for polygon,(_,h) in zip(m.polygons,shapes):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    m.color_attributes.active_color=m.color_attributes['Paint']
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    access=gl['accessors'][prim['attributes']['POSITION']]
    assert all(abs(a-b)<.00001 for a,b in zip(access['max'],[5.39,.014,.33]))
    assert all(abs(a+b)<.00001 for a,b in zip(access['min'],[5.39,.014,.33]))
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=600 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(stem,tris)
    print(f'SPLIT_DECK_PASS {file.name}: {tris} tris {len(data)} bytes; 10.78 x .028 x .660 m')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'split_decks'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',glacier),('forge',forge)]:
        kit.reset();kit.MATERIAL.name='Timing strip baked paint'; shapes=[]
        builder();export('split_deck_'+name)
