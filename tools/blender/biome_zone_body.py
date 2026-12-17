"""Marble Race race-zone visual bodies, Blender Z-up to Godot Y-up.
blender -b -t 2 -noaudio --python-exit-code 1 --python tools/blender/biome_zone_body.py -- assets/models/zone_hardware
No physics, arrows, icons or UVs; existing separate race paint is not modeled.
"""
import json, math, struct, sys
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def face(vertices,ink):
    polys.append((vertices,ink))

def plate(columns, colors, height, bottom, edges):
    """Integral longitudinal chamfers and recessed channels across a contoured platen."""
    rows=(-3.25,-3.035,3.035,3.25)
    coordinates=[]
    for i,y in enumerate(rows):
        if i in (0,3):
            lane=[(x*.915,y,min(z,height*.50)) for x,z in columns]
        else:
            lane=[(x,y,z) for x,z in columns]
        coordinates.append(lane)
    n=len(columns)
    for row in range(len(rows)-1):
        a,b=coordinates[row:row+2]
        for j in range(len(columns)-1):
            face([a[j],a[j+1],b[j+1],b[j]],
                 colors[j] if row==1 else edges[j%len(edges)])
    outer=coordinates[0]+[r[-1] for r in coordinates[1:-1]]+coordinates[-1][::-1]+[r[0] for r in coordinates[-2:0:-1]]
    underneath=[(x,y,-height) for x,y,z in outer]
    face(underneath[::-1],bottom)
    for i in range(len(outer)):
        j=(i+1)%len(outer)
        face([underneath[i],underneath[j],outer[j],outer[i]],bottom)

def octagon(x,y,z,rx,ry,ink):
    face([(x+math.cos(math.tau*i/8)*rx,y+math.sin(math.tau*i/8)*ry,z) for i in range(8)],ink)

def wood():
    plate([(-1.70,.012),(-1.59,.022),(-1.23,.023),(-1.17,.020),(-.98,.006),
           (-.89,.006),(-.80,.019),(-.69,.019),(.69,.019),(.80,.019),
           (.89,.006),(.98,.006),(1.17,.020),(1.23,.023),(1.59,.022),(1.70,.012)],
        ['ad8355','8a664d','c1a17c','554740','3c3338','755844','a98464',
         '64504a','a98464','755844','3c3338','554740','c1a17c','8a664d','ad8355'],
        .0275,'544138',['8e6e52','b28d66','70533e','9a7554'])
    for side in (-1,1):
        for i in range(7):
            y=(i-3)*.89
            octagon(side*1.372,y,.0273,.075,.097,'d0b38c')
            # One broad straight fastener slot, not a directional glyph.
            x=side*1.372
            face([(x-.045,y-.012,.02750),(x+.045,y-.012,.02750),
                  (x+.045,y+.012,.02750),(x-.045,y+.012,.02750)],'795e4d')

def ice():
    plate([(-1.70,.002),(-1.60,.0042),(-1.46,.0044),(-1.34,.0042),(-1.20,.0033),
           (1.20,.0033),(1.34,.0042),(1.46,.0044),(1.60,.0042),(1.70,.002)],
        ['759fab','aed5d9','6598ad','598aa3','3d6483','598aa3','6598ad','aed5d9','759fab'],
        .007,'4a7289',['72a7b9','a8cbd1','4b7991'])
    # Shared fracture matrix gives a coherent main sheet, with large cropped
    # cleavage panels instead of isolated fake shards above the driving paint.
    ys=[-3.032,-2.36,-1.37,-.34,.70,1.77,2.52,3.032]
    paths=[
        (-1.198,-.69,.07,.63,1.198),(-1.198,-.75,-.21,.69,1.198),(-1.198,-.46,.28,.49,1.198),
        (-1.198,-.74,-.08,.82,1.198),(-1.198,-.59,.17,.59,1.198),(-1.198,-.68,-.28,.77,1.198),
        (-1.198,-.92,.17,.64,1.198),(-1.198,-.63,.02,.58,1.198)]
    blues=['507d97','4a7893','6d9db4','5486a0','81aebf','438099','6598b0','5d91ac']
    for i in range(len(ys)-1):
        for j in range(4):
            a,b=(paths[i][j],ys[i],.0060),(paths[i][j+1],ys[i],.0060)
            c,d=(paths[i+1][j+1],ys[i+1],.0060),(paths[i+1][j],ys[i+1],.0060)
            face([a,b,c],blues[(i*3+j)%len(blues)])
            face([a,c,d],blues[(i*2+j+3)%len(blues)])
    for j in (1,3):
        for i in range(len(ys)-1):
            a,b=paths[i][j],paths[i+1][j]
            w=.027 if (i+j)%3 else .047
            face([(a-w,ys[i],.007),(a+w,ys[i],.007),(b+w,ys[i+1],.007),(b-w,ys[i+1],.007)],
                 '88b7c8' if (i+j)%2 else 'b1d1d7')

def xy(radius,ang,z):
    return radius*math.cos(ang),radius*math.sin(ang),z

def band(a,b,from_r,to_r,low,high,ink):
    face([xy(from_r,a,low),xy(to_r,a,high),xy(to_r,b,high),xy(from_r,b,low)],ink)

def forge():
    outside=math.sqrt(2.45)-.000002
    sides=24
    da=math.tau/sides
    face([xy(outside,i*da,-.0275) for i in range(sides)][::-1],'40363c')
    for j in range(sides):
        a,b=j*da,(j+1)*da
        face([xy(outside,a,-.0275),xy(outside,b,-.0275),xy(outside,b,.010),xy(outside,a,.010)],'574349')
        # Steel lip and bronze collar share the same top; no new visible warning ring.
        band(a,b,1.37,outside,.021,.010,'88705f' if j%3 else '9b7c67')
        band(a,b,1.26,1.37,.024,.021,'70564c' if j%2 else '826252')
        band(a,b,1.14,1.26,.022,.024,'55474b')
        # Open recessed slot into the actual dark and warm inner plate.
        band(a,b,.36,1.147,-.018,-.015,'51373a' if j%3 else '805741')
        band(a+.021,b-.032,.36,.91,-.017,-.014,'81543f' if j%2 else 'a17754')
        band(a,b,.24,.36,.012,.022,'73605a')
        # Heavy 3D cast ribs spanning each vent slot, narrow top ledge.
        lip=a+da*.49
        band(a,lip,.32,1.15,.023,.024,'645057' if j%2 else '70575d')
        face([xy(.32,lip,.023),xy(1.15,lip,.024),xy(1.15,lip,-.014),xy(.32,lip,-.018)],'49393d')
        face([xy(.32,a,-.018),xy(1.15,a,-.014),xy(1.15,a,.024),xy(.32,a,.023)],'4a3a3f')
    face([xy(.255,i*da,.0275) for i in range(sides)],'825b4a')

def export(stem):
    coords=[]; polygons=[]
    for v,h in polys:
        k=len(coords);coords.extend(v);polygons.append(tuple(range(k,len(coords))))
    m=bpy.data.meshes.new(stem);m.from_pydata(coords,[],polygons);m.update()
    o=bpy.data.objects.new('ZoneBody',m);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True)
    kit._finish(o,'ZoneBody','624a45',0)
    layer=m.color_attributes['Paint'].data
    for polygon,(_,h) in zip(m.polygons,polys):
        c=kit._rgba(h)
        for i in polygon.vertices:layer[i].color=c
    modifier=o.modifiers.new('Triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=modifier.name)
    m.color_attributes.active_color=m.color_attributes['Paint']
    file=destination/(stem+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_normals=True,export_texcoords=False)
    data=file.read_bytes(); size=struct.unpack_from('<I',data,12)[0]; gl=json.loads(data[20:20+size])
    prim,=gl['meshes'][0]['primitives']; node,=gl['nodes']
    assert not node.keys()&{'translation','rotation','scale','matrix'}
    access=gl['accessors'][prim['attributes']['POSITION']]
    max_y=.007 if stem.endswith('glacier') else .0275
    assert abs(access['max'][1]-max_y)<1e-5 and abs(access['min'][1]+max_y)<1e-5
    if stem.endswith('forge'):
        assert max(math.hypot(v.co.x,v.co.y) for v in m.vertices)<=math.sqrt(2.45)+1e-6
    else:
        assert all(abs(access['max'][i]-target)<1e-5 and abs(access['min'][i]+target)<1e-5 for i,target in [(0,1.70),(2,3.25)])
    tris=gl['accessors'][prim['indices']]['count']//3
    assert tris<=700 and prim['attributes'].keys()=={'POSITION','NORMAL','COLOR_0'} and not gl.get('textures'),(stem,tris)
    print(f'ZONE_BODY_PASS {file.name}: {tris} tris {len(data)} bytes; maximum {access["max"]}')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]) if args else Path(__file__).resolve().parents[2]/'assets'/'models'/'zone_hardware'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',ice),('forge',forge)]:
        kit.reset();kit.MATERIAL.name='Zone body baked paint';polys=[]
        builder();export('zone_body_'+name)
