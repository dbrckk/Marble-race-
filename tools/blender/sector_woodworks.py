"""Woodworks split station: an original brass escapement in a timber case."""
from pathlib import Path
import math
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from sector_common import box, cylinder, prism, export_sector, reset

reset()
FRONT = (math.pi*0.5, 0, 0)
WALNUT = "6a3b25"
HONEY = "b4773d"
BRASS = "e9bf76"
IRON = "30282a"
COPPER = "97633e"
IVORY = "fff0bd"

# Stacked foot deliberately stays behind the track guard. The two
# uprights lean inward along the wooden casing, not into the road.
box("Cast foundation", (0,0,0.07), (1.29,0.67,0.14), IRON,0.045)
box("Stepped walnut plinth", (0,0,0.205), (1.10,0.60,0.16), WALNUT,0.042)
box("Cast brass toe", (0,-0.16,0.27),(1.02,0.29,0.077),COPPER,0.018)
prism("Tapered hardwood case",[(-.47,.24),(.48,.24),(.36,1.08),(.30,2.14),
      (-.31,2.14),(-.39,1.08)],-.245,.255,WALNUT,.045)
for sign in [-1,1]:
    prism("Tongued timber brace",[(sign*.47,.35),(sign*.31,.40),
          (sign*.22,1.99),(sign*.32,2.07)],-.272,-.185,HONEY,.016)
    box("Side copper rail",(sign*.38,-.287,.97),(.049,.070,1.06),COPPER,0)
    for z in [.45,.85,1.26]:
        cylinder("Rivet",(sign*.38,-.330,z),.036,.025,BRASS,6,0,FRONT)
box("Recessed escapement window",(0,-.268,1.27),(.51,.092,.82),IRON,.026)
for x in [-.288,.288]:
    box("Window mullion",(x,-.313,1.27),(.067,.041,.88),HONEY,0)
for z in [.85,1.692]:
    box("Sill",(0,-.323,z),(.596,.058,.068),BRASS,0)
# Toothed arbor is visible through the case; broad discs stay readable
# at race scale and fine teeth show when seen nearby.
for z,r in [(1.13,.142),(1.44,.125)]:
    cylinder("Recessed wheel",(0,-.322,z),r,.034,COPPER,10,0,FRONT)
    for k in range(8):
        a=k*math.tau/8
        box("Gear tooth",((r+.014)*math.sin(a),-.336,z+(r+.014)*math.cos(a)),
            (.043,.032,.066),BRASS,0,(0,a,0))
    cylinder("Brass arbor",(0,-.355,z),r*.24,.020,IVORY,6,0,FRONT)
box("Pendulum stem",(0,-.328,.683),(.045,.037,.24),COPPER,.008)
cylinder("Pendulum bob",(0,-.337,.547),.097,.046,BRASS,10,0,FRONT)

# The game's SECTOR label remains free in front of this plaque.
box("Plaque liner",(0,.013,2.38),(1.38,.235,.45),IRON,.056)
box("Raised plaque edge",(0,-.091,2.38),(1.31,.074,.40),BRASS,.026)
box("Dark enamel plaque",(0,-.112,2.38),(1.21,.029,.301),WALNUT,.022)
for axis in [-1,1]:
    box("Plaque edge rivet",(axis*.624,-.108,2.38),(.043,.029,.073),IVORY,0)

prism("Gabled upper housing",[(-.43,2.58),(.43,2.58),(.34,2.84),
      (.22,3.05),(-.22,3.05),(-.34,2.84)],-.224,.243,WALNUT,.028)
box("Roof crossbar",(0,-.052,3.059),(.55,.53,.069),HONEY,.019)
cylinder("Crown time dial",(0,-.248,2.823),.198,.071,BRASS,16,.014,FRONT)
cylinder("Crown enamel face",(0,-.296,2.823),.159,.030,IRON,12,0,FRONT)
for k in range(8):
    a=k*math.tau/8
    box("Minute index",(.125*math.sin(a),-.318,2.823+.125*math.cos(a)),
        (.029,.012,.030),IVORY,0,(0,a,0))
box("Long dial hand",(0.025,-.327,2.855),(.027,.014,.112),IVORY,0,(0,.57,0))
box("Short dial hand",(-.027,-.330,2.823),(.095,.014,.029),BRASS,0,(0,.48,0))
cylinder("Dial hub",(0,-.341,2.823),.031,.017,COPPER,6,0,FRONT)

export_sector("sector_woodworks")
