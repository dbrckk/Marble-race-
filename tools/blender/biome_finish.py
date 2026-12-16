"""Marble Race finish wings. Blender Z up, negative Y forward; one mesh per biome.
Run: blender -b --python tools/blender/biome_finish.py -- assets/models
"""
import sys
from pathlib import Path
from math import sin, cos, tau, pi
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
import sector_common as kit

def sculpt(theme):
    kit.reset()
    for side in (-1,1):
        x0=side*6.78
        def block(name,x,z,front,size,color,bev=0,tilt=0):
            return kit.box(name,(x0+side*x,-front,z),size,color,0,(0,side*tilt,0))
        def plate(name,coords,back,front,color,bev=0):
            return kit.prism(name,[(x0+side*x,z) for x,z in coords],-front,-back,color,0)
        def disc(name,x,z,front,r,depth,color,n=12):
            return kit.cylinder(name,(x0+side*x,-front,z),r,depth,color,n,0,(pi/2,0,0))
        h=[3.38,3.54,3.68][theme]
        dark=['302626','192f42','30252e'][theme]
        metal=['a56c41','72bbcd','a25b3c'][theme]
        lamp=['f9ce82','b5f9ff','ffca7b'][theme]
        block('Anchor shoe',.18,.15,0,(1.60,.99,.30),dark,.045)
        block('Casing shoulder',.18,.33,.015,(1.34,.83,.11),metal,.024)
        if theme==0:
            plate('Laminated oak stile',[(-.5,.38),(.39,.38),(.36,2.4),(.45,4.6),(.76,5.25),(.44,5.62),(-.10,5.42),(-.38,4.65)],-.38,.40,'815139',.027)
            plate('Bentwood outer yoke',[(.62,.38),(1.18,.38),(1.17,2.45),(1.09,4.55),(1.40,5.51),(1.15,5.72),(.79,5.38),(.71,4.74)],-.33,.34,'543a35',.018)
            for x in [-.29,.08,.28,.90]:
                block('Vertical inlaid brass',x,1.43,.414 if x<.3 else .348,(.025,.052,1.84),metal)
            for z in [.72,2.34,4.47]:
                block('Brass frame ferrule',.06,z,.022, (1.0,.90,.104),metal,.012)
            disc('Stopwatch casing',.57,5.59,.083,.796,.71,metal,14)
            disc('Blackened bezel',.57,5.59,.459,.699,.095,dark,14)
            disc('Warm porcelain dial',.57,5.59,.517,.610,.044,'d8a76a',14)
            for i in range(8):
                a=tau*i/8
                block('Engraved dial index',.57+cos(a)*.507,5.59+sin(a)*.507,.552,(.084,.020,.034),dark,0,-a)
            block('Long stopwatch hand',.57+.16,5.59+.12,.571,(.46,.025,.060),'472c24',0,-.66)
            block('Short stopwatch hand',.57-.124,5.59+.04,.565,(.31,.025,.052),'f4dfaa',0,.28)
            disc('Brass movement axle',.57,5.59,.590,.063,.050,metal,8)
            block('Knurled winding knob',.57,6.42,.09,(.34,.38,.16),lamp,.018)
        elif theme==1:
            plate('Glacier victory needle',[(-.52,.38),(.50,.40),(.67,2.75),(.38,4.86),(-.11,6.48),(-.45,5.91),(-.55,3.95)],-.42,.42,'458cae',.029)
            plate('Silver cyan facet',[(-.50,3.99),(-.45,5.90),(-.11,6.48),(.26,5.02),(.13,4.43)],.37,.49,'a3e6ee')
            plate('Dusk mineral facet',[(.10,4.39),(.26,5.02),(-.11,6.48),(.37,4.89),(.60,3.87)],.37,.48,'246184')
            plate('Outward split needle',[(.49,.39),(1.04,.39),(1.63,2.77),(1.69,5.80),(1.23,5.23),(.94,3.78)],-.31,.37,'2d6084',.021)
            plate('Prismatic outer face',[(1.11,2.54),(1.55,4.21),(1.69,5.80),(1.18,5.07)],.345,.455,'72c4d6')
            for i in range(5):
                z=.76+i*.34
                plate('Cut mineral seam',[(-.42,z),(.39,z+.14),(.44,z+.17),(-.42,z+.05)],.396,.438,'82c5d9' if i%2 else '2b5878')
            for x,z in [(-.29,1.29),(.26,2.18),(.96,1.04),(1.24,2.19),(1.30,3.10)]:
                block('Brass expansion key',x,z,.44,(.14,.11,.09),'e5b16b',.009,-.15)
            disc('Upper mount bearing',-.15,4.75,.487,.18,.13,'c29b5d',10)
            disc('Cold cell',-.15,4.75,.557,.12,.038,lamp,8)
        else:
            plate('Cast pressure pedestal',[(-.51,.39),(.63,.39),(.60,2.26),(.43,3.45),(.45,5.58),(.12,6.20),(-.37,6.04),(-.46,4.32)],-.42,.42,'55434a',.038)
            plate('Copper return duct',[(.59,.43),(1.12,.43),(1.35,1.9),(1.32,4.59),(1.51,5.76),(1.16,6.02),(.99,4.76),(.91,2.16)],-.34,.30,'8a493b',.028)
            for z in [.78,1.19,1.60,2.01,2.42]:
                block('Cast cooling flange',.04,z,.405,(.95,.18,.115),dark,.017)
            for x in [-.28,.26]:
                block('Raised copper tube',x,4.67,.43,(.11,.22,1.11),metal,.021)
            plate('Floodlight armored hood',[(-.60,5.38),(1.42,5.38),(1.68,5.82),(1.47,6.17),(.97,6.34),(-.38,6.24),(-.71,5.89)],-.26,.47,metal,.027)
            block('Recessed floodlight grill',.48,5.81,.499,(1.88,.11,.70),dark,.018)
            for i in range(3):
                for j in range(2):
                    x=-.20+i*.69
                    z=5.64+j*.32
                    disc('Ceramic floodlight ring',x,z,.563,.158,.075,'b87e53',8)
                    disc('Frosted orange lamp',x,z,.609,.117,.038,lamp,8)
            for z in [4.52,4.83,5.14]:
                block('Copper duct strap',1.19,z,.327,(.38,.14,.08),'cc885e',.014)
        # Keep all trim outside the Label3D text area; text render plane is +.57.
        frame=[(-1.11,h-.22),(-.95,h-.423),(.96,h-.423),(1.11,h-.25),(1.11,h+.21),(.95,h+.412),(-.95,h+.412),(-1.11,h+.21)]
        plate('Chamfered timing plate mount',frame,.30,.491,'a9865b' if theme==1 else metal,.010)
        block('Matte timing sign back',0,h,.498,(1.98,.042,.57),dark,.010)
        for i in range(8):
            block('Timing checker inlay',(i-3.5)*.212,h-.349,.516,(.211,.026,.067),lamp if i%2==0 else dark)
        for x in [-1.025,1.025]:
            disc('Plaque face rivet',x,h,.520,.044,.030,lamp,6)

def emit(name,dst):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name='FinishWings'
    obj.data.name=name
    obj.data.materials.clear()
    obj.data.materials.append(kit.MATERIAL)
    for face in obj.data.polygons: face.material_index=0
    mod=obj.modifiers.new('Triangulated wing export','TRIANGULATE')
    mod.quad_method='BEAUTY'
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes['Paint']
    verts=[v.co for v in obj.data.vertices]
    assert all(5.65-.0001<=abs(v.x)<=8.85 and abs(v.y)<=.681 and -.0001<=v.z<=6.52 for v in verts)
    assert len(obj.data.polygons)<=1500,len(obj.data.polygons)
    path=dst/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,export_lights=False,
        export_normals=True,export_texcoords=False)
    print(f'FINISH_BLENDER_PASS {name}: {len(obj.data.polygons)} triangles, {path.stat().st_size} bytes')

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    output=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets/models'
    output.mkdir(parents=True,exist_ok=True)
    for variant,name in enumerate(('woodworks','glacier','forge')):
        sculpt(variant)
        emit('finish_wing_'+name,output)
