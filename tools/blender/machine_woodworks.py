"""Clockwork Woodworks striking head and paddle, modeled in Blender."""
from pathlib import Path
import math
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from machine_common import box,cylinder,prism,reset,export_machine

FRONT=(math.pi*0.5,0,0)
CIDER="965a38"
OAK="ae794b"
WALNUT="664230"
BRONZE="b88251"
BRASS="e5b57b"
IRON="42302b"

reset()
# The moving object reads as a weighted laminate between cast bronze
# contact shoes; each face stays inside the original hitbox.
box("Octagonal striking body",(0,0,0),(.89,.82,.865),OAK,.067)
for side in [-1,1]:
    box("Bronze contact shoe",(side*.416,0,0),(.168,.976,1.0),BRONZE,.040)
    box("Lapped contact cheek",(side*.324,0,0),(.073,1.0,.925),WALNUT,0)
    box("Recessed shoe crown",(side*.439,0,.470),(.097,.79,.06),BRASS,0)
for side in [-1,1]:
    y=side*.429
    for z,col in [(-.22,WALNUT),(.01,CIDER),(.235,BRASS)]:
        box("Staggered wood lamina",(0,y,z),(.595,.051,.056),col,0)
    for x in [-.301,.301]:
        cylinder("Pressed rail pin",(x,side*.469,-.041),.062,.030,IRON,6,0,FRONT).scale.x = 0.24
box("Center upper saddle",(0,0,.442),(.172,.82,.094),BRONZE,.020)
export_machine("machine_woodworks_hammer")

reset()
# A slender carrying beam with shallow contrasting web sections, and
# broad shoulder blocks that still fill the authoritative sweep extent.
prism("Tapered drive spar",
      [(-.5,-.33),(-.42,-.45),(.42,-.45),(.5,-.33),(.5,.31),
       (.41,.45),(-.41,.45),(-.5,.31)],-.43,.43,WALNUT,.027)
box("Laminated upper rib",(0,0,.376),(.872,.79,.221),OAK,.016)
for side in [-1,1]:
    box("Filed drive shoe",(side*.452,0,0),(.096,1.0,.92),BRONZE,.022)
    box("Brass knee bracket",(side*.32,0,-.441),(.151,.88,.118),BRASS,0)
    box("Steel top anchor",(side*.139,0,.449),(.108,.71,.102),IRON,.014)
for side in [-1,1]:
    y=.453*side
    box("Baked copper ledge",(0,y,.19),(.634,.044,.123),BRONZE,0)
    for x in [-.275,.275]:
        cylinder("Copper ledge rivet",(x,side*.486,.17),.060,.027,BRASS,6,0,FRONT).scale.x = 0.10
export_machine("machine_woodworks_paddle")
