"""Woodworks bridge bent and open timber web, modeled in Blender 4.x."""
from pathlib import Path
import math
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from bridge_common import box,cylinder,rail,reset,export_bridge

FRONT=(math.pi*0.5,0,0)
WALNUT="613b2b"
TIMBER="b77b45"
OAK="e0b376"
BRONZE="b1824e"
IRON="534745"
BRASS="f0ca85"

reset()
box("Iron boot",(0,0,-.453),(.93,.88,.094),IRON,.026)
box("Cupped stone shoe",(0,0,-.381),(.76,.71,.084),"847268",.023)
box("Timber compression core",(0,0,-.01),(.45,.44,.69),TIMBER,.022)
for steel_y in [-.171,.171]:
    box("Vertical laminated stile",(-.16,steel_y,-.017),(.105,.10,.65),WALNUT,.013)
    box("Vertical laminated stile",(.16,steel_y,-.017),(.105,.10,.65),OAK,.013)
for face in [-1,1]:
    fore=.242*face
    rail("Cross scarf",(-.20,fore,-.31),(.20,fore,.23),.065,.047,WALNUT,.005)
    rail("Cross scarf",(.20,fore,-.31),(-.20,fore,.23),.062,.047,OAK,.005)
    for h in [-.25,.25]:
        cylinder("Bronze scarf pin",(0,face*.286,h),.045,.038,BRONZE,8,0,FRONT)
for h in [-.321,.337]:
    box("Dark bracket band",(0,0,h),(.64,.59,.056),IRON,.012)
    box("Bronze binding band",(0,0,h+.031),(.66,.62,.034),BRONZE,.007)
# Chamfered top cap physically seats against the same deck anchor.
box("Timber capital",(0,0,.411),(.75,.72,.093),TIMBER,.018)
box("Bearing plate",(0,0,.482),(.88,.82,.036),BRONZE,.012)
for x in [-.30,.30]:
    for y in [-.297,.297]:
        cylinder("Headed bearing bolt",(x,y,.489),.045,.022,IRON,6,0)
export_bridge("bridge_woodworks_pier")

reset()
for y in [-.29,.29]:
    box("Top chord",(0,y,.371),(1.0,.22,.21),TIMBER,.016)
    box("Lower chord",(0,y,-.365),(.97,.21,.17),WALNUT,.012)
    for x in [-.43,.43]:
        box("Bolted end stile",(x,y,0),(.116,.21,.7),TIMBER,0)
    for a,b in [(-.42,-.19),(-.19,0.0),(0.0,.19),(.19,.42)]:
        low = a in [-.42,0.0]
        rail("Angled load path",(a,y,-.33 if low else .33),(b,y,.33 if low else -.33),
             .08,.09,OAK,0)
    for x in [-.42,-.19,0.0,.19,.42]:
        z=.262 if x in [-.19,.19] else -.255
        box("Bronze load cleat",(x,y*1.35,z),(.11,.057,.12),BRONZE,0)
        cylinder("Recessed web rivet",(x,y*1.49,z),.029,.026,IRON,6,0,FRONT)
for x in [-.426,0,.426]:
    box("Transverse axle saddle",(x,0,.372),(.123,.73,.11),BRONZE,0)
    box("Lower cross pin bracket",(x,0,-.367),(.09,.71,.09),IRON,0)
export_bridge("bridge_woodworks_truss")
