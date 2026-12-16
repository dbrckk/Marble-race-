"""Marble Race studio reflection rooms, Blender 4.3 Cycles.
blender -b -t 4 --python bake_marble_rooms.py -- assets/textures
Equirectangular sRGB PNG, 512x256, U=.5 faces Blender +Y (Godot -Z),
V=.5 horizon, upper row zenith, Blender +Z converts to Godot +Y.
"""
import math
from pathlib import Path
import sys
import bpy

def srgb(h):
    def linear(x):
        return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    return tuple(linear(int(h[i:i+2],16)/255) for i in [0,2,4])+(1,)

def paint(name,h,energy=0):
    m=bpy.data.materials.new(name); m.use_nodes=True
    nodes=m.node_tree.nodes; links=m.node_tree.links
    bs=nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=srgb(h)
    bs.inputs['Roughness'].default_value=.73
    if energy:
        bs.inputs['Emission Color'].default_value=srgb(h)
        bs.inputs['Emission Strength'].default_value=energy
    return m

def box(name,loc,dimensions,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=dimensions; o.data.materials.append(mat)
    return o

def setup(theme):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wall,timber,muted,light,bright,floor=theme
    s=bpy.context.scene
    s.world=bpy.data.worlds.new('Studio ambient black'); s.world.use_nodes=True
    s.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=0.
    W=paint('Walls',wall); B=paint('Structural ribs',timber); F=paint('Floor',floor)
    M=paint('Tinted luminous bays',muted,1.05); L=paint('Skylight warm fill',light,1.2); H=paint('Broad luminous key',bright,1.35)
    box('Floor',(0,0,-1.7),(15,18,.2),F)
    box('Ceiling',(0,0,4.7),(15,18,.18),W)
    for side in (-1,1):
        box('Lateral wall',(side*6.7,0,1.5),(.2,17,6.6),W)
        box('Endwall',(0,side*8.15,1.5),(13.5,.20,6.6),W)
        box('Lower wall skirting',(side*6.48,0,-.96),(.27,17,1.09),B)
        for j in (-7,-4,-1,2,5,8):
            box('Lateral structural mullion',(side*6.46,j,1.24),(.48,.16,5.9),B)
        for x in (-5.8,-2.9,0,2.9,5.8):
            box('Endwall ribs',(x,side*7.95,1.24),(.13,.41,5.9),B)
    bpy.ops.object.camera_add(location=(0,0,0))
    camera=bpy.context.object; camera.rotation_euler=(math.pi/2,0,0); camera.data.type='PANO'
    camera.data.panorama_type='EQUIRECTANGULAR'; s.camera=camera
    return s,B,M,L,H

def wood():
    s,B,M,L,H=setup(('705348','513c31','c79058','f0c797','fff0d6','46332e'))
    box('Cream overhead silkbox',(-1.2,0,4.22),(2.62,13,.08),H)
    for j in range(3):
        box('Amber softbox length slat',(-2.87+j*.28,0,4.19),(.11,12.25,.11),M)
    for y in (-5.,-1.6,1.8,5.2):
        box('Lacquered roof cross rib',(0,y,4.11),(13,.18,.18),B)
        for dz in (-.57,.57):
            box('Amber bay pane',(6.34,y,1.54+dz),(.04,2.17,1.02),L)
            box('Divided amber bay pane',(6.31,y-.46,1.54+dz),(.08,.15,1.02),B)
    box('Left warm-lit gallery band',(-6.34,1.1,.47),(.03,9.3,.56),M)
    box('Far pale window',(-1.7,7.77,2.2),(4.5,.06,2.8),L)
    for x in (-3.03,-1.57,-.11):
        box('Far inset wood mullion',(x,7.70,2.2),(.11,.12,2.86),B)
    return s

def ice():
    s,B,M,L,H=setup(('365a71','2a4158','3aabb8','a8e1e9','def8ff','254255'))
    for x,y in [(-2.50,-3.3),(2.40,-3.3),(-2.50,3.55),(2.40,3.55)]:
        box('Frosted rectangular daylight cell',(x,y,4.23),(2.28,5.0,.07),H)
        for t in [-.88,.88]:
            box('Cold cell overhead edge rail',(x+t,y,4.17),(.11,5.1,.07),M)
    for side in (-1,1):
        box('Blue lab upper continuous horizon tube',(side*6.29,-.15,2.6),(.07,14,.305),L)
        box('Cyan service edge tube',(side*6.32,.1,.76),(.07,13.8,.15),M)
        for y in (-5.3,-1.95,1.45,4.85):
            box('Icy inset side window',(side*6.33,y,1.62),(.051,1.80,.92),M)
    box('Endwall cold diffuser',(-1.25,7.75,2.05),(3.25,.04,2.05),L)
    return s

def forge():
    s,B,M,L,H=setup(('563a3c','392d35','b05d38','f6b366','ffe0a6','33272b'))
    for side in (-1,1):
        for y in (-5.1,-.60,3.9):
            box('Copper hot high rail',(side*3.35,y,4.22),(.64,3.10,.08),L)
            box('Secondary hot rail',(side*3.93,y,4.19),(.18,3.10,.08),M)
            box('Furnace bay',(side*6.32,y,1.12),(.04,1.45,1.25),M)
            for z in (.72,1.12,1.48):
                box('Furnace slatted grille',(side*6.24,y,z),(.14,1.54,.12),B)
    for y in (-4.65,.50,5.25):
        for x in (-.85,.85):
            box('Paired warm daylight package',(x,y,4.34),(1.24,2.38,.08),H)
        box('Opaque gap between twin reflector packages',(0,y,4.15),(.28,2.64,.18),B)
    for x in [-2.3,1.7]:
        box('Near backlit rectangular maintenance door',(x,-7.76,1.55),(1.52,.05,1.93),L)
    return s

def garage():
    s,B,M,L,H=setup(('3f5e64','2f3e43','66919c','b9d1da','f0f7ff','303e47'))
    box('Key light: photographic large square',(-2.8,-1.45,4.3),(3.4,5.7,.075),H)
    box('Key light: long slim strip',(2.75,.65,4.25),(.86,12.9,.075),H)
    box('Key light: rear rectangular silver softbox',(.1,7.74,2.0),(6,.045,2.80),L)
    box('Rear softbox framing top border',(.1,7.68,3.32),(6.1,.058,.17),B)
    for y in (-5.3,-1.25,2.8,6.85):
        box('Soft teal gallery doorway',(-6.34,y,1.35),(.042,2.35,1.63),M)
    box('Right accent broad strip',(6.32,-1.1,2.05),(.043,8.75,.40),L)
    return s

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    destination=Path(args[0]).resolve() if args else Path(__file__).resolve().parents[2]/'assets'/'textures'
    destination.mkdir(parents=True,exist_ok=True)
    for name,builder in [('woodworks',wood),('glacier',ice),('forge',forge),('garage',garage)]:
        s=builder()
        s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.use_denoising=False
        s.cycles.max_bounces=2; s.cycles.diffuse_bounces=1
        s.render.resolution_x=512; s.render.resolution_y=256; s.render.resolution_percentage=100
        s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGB'
        s.view_settings.view_transform='Standard'; s.view_settings.look='None'; s.view_settings.exposure=-.25
        s.render.filepath=str(destination/f'marble_reflection_{name}.png')
        bpy.ops.render.render(write_still=True)
        print(f'REFLECTION_PASS {name}: {Path(s.render.filepath).stat().st_size} bytes')
