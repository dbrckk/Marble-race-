"""Marble Race: authored Gauntlet hammer jaw and spinner paddle.

Blender meters are normalized to ±.5 on X/Y/Z; Z is up and X follows
the real longest collision axis. Solid faces preserve the silhouette
inside the current hitbox. The game's hazard inlays are separate.
"""
from math import pi
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from machine_common import box, cylinder, prism, reset, export_machine

GUNMETAL = "#655660"
GRAPHITE = "#443942"
ARMOR = "#815e61"
STEEL = "#a18a88"
COPPER = "#c98a61"
BRONZE = "#96624e"
DARK = "#302831"
RIVET = "#e2b581"
SIDE_AXIS = (pi/2, 0, 0)


def hammer():
    # Deep forged body with broad top rack. The small chip at each
    # upper corner retains the box's height and knockback silhouette.
    prism("Forged striking hammer body", [
        (-.48,-.335),(-.39,-.47),(.39,-.47),(.48,-.335),
        (.48,.32),(.39,.48),(-.39,.48),(-.48,.32),
    ], -.441,.441,GUNMETAL,.010)
    for wing in (-1,1):
        # Replaceable cold-forged end shoes with no thin horn outside
        # the real collision volume. End faces and flanges have depth.
        cheek = [(wing*x,z) for x,z in [(.288,-.445),(.453,-.445),(.5,-.294),
            (.5,.307),(.446,.498),(.295,.498)]]
        prism(f"Chamfered strike shoe {wing:+}",cheek,-.476,.476,ARMOR,.014)
        box(f"Raised hammer shoe key {wing:+}",(wing*.420,0,-.331),
            (.106,.779,.126),STEEL,0)
    # Large central grooved receiver contrasts with the copper forks.
    # Insets lie wholly in front of solid shell, not holes in a hitbox.
    for face in (-1,1):
        lo,hi = sorted((face*.440,face*.486))
        gasket = [(-.301,-.295),(.301,-.295),(.277,.245),(-.277,.245)]
        prism(f"Receiver case plate {face:+}",gasket,lo,hi,GRAPHITE,0)
        box(f"Horizontal copper seal {face:+}",(0,face*.491,.223),
            (.55,.018,.062),COPPER,0)
        box(f"Recessed relief seat {face:+}",(0,face*.491,-.138),
            (.31,.017,.12),DARK,0)
        for end in (-1,1):
            # Two large hex heads retain a small but clear material
            # contrast at normal chase distance.
            stud = cylinder(f"Captive key bolt {face:+} {end:+}",
                     (end*.364,face*.488,.090),.071,.024,RIVET,
                     vertices=6,bevel=0,rotation=SIDE_AXIS)
            stud.scale.x = .26  # Match actual 2.25m x / .52m height.


def paddle():
    # Sleek, closed core with blunt crumple corners and a fully supported
    # broad top at the same height as the existing timing stripe inlay.
    prism("Forged twin-ended paddle",[
        (-.50,-.29),(-.36,-.50),(.36,-.50),
        (.50,-.29),(.50,.26),(.464,.42),(.378,.50),(-.378,.50),
        (-.464,.42),(-.50,.26),
    ],-.439,.439,GUNMETAL,.012)
    for face in (-1,1):
        lo,hi = sorted((face*.435,face*.489))
        # Folded bronze long flange is continuous and never masquerades
        # as a floor arrow. The side profile reads as a manufactured part.
        flange = [(-.475,.281),(-.401,.390),(.401,.390),(.475,.281),
                  (.391,.218),(-.391,.218)]
        prism(f"Rolled copper leading flange {face:+}",flange,lo,hi,COPPER,0)
        wear = [(-.452,-.24),(-.391,-.329),(.391,-.329),(.452,-.24),
                (.390,-.178),(-.390,-.178)]
        prism(f"Graphite wear strip {face:+}",wear,lo,hi,GRAPHITE,0)
        for wing in (-1,1):
            vent = [(wing*x,z) for x,z in [(.105,-.095),(.325,-.095),
                (.296,.119),(.122,.119)]]
            prism(f"Heat slot bezel {face:+} {wing:+}",vent,lo,hi,ARMOR,0)
            for vent_row in (-1,1):
                box(f"Machined dark slot {face:+} {wing:+} {vent_row:+}",
                    (wing*.210,face*.491,float(vent_row)*.042),
                    (.142,.017,.047),DARK,0)
            stud = cylinder(f"Terminal hub stud {face:+} {wing:+}",
                (wing*.392,face*.488,-.041),.062,.024,RIVET,
                vertices=6,bevel=0,rotation=SIDE_AXIS)
            stud.scale.x = .09  # Remain hexagonal on long 4.8/7.1m blades.


if __name__ == "__main__":
    reset()
    hammer()
    export_machine("machine_forge_hammer")
    reset()
    paddle()
    export_machine("machine_forge_paddle")
