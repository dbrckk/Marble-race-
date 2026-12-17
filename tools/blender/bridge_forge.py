"""Marble Race: authored cast-steel Forge bridge understructure.

Normalized mesh envelopes are ±.5m in Blender X,Y,Z. Engine MultiMesh
transforms supply the real span and pier height. All geometry is visual;
existing bridge bearing elevations and collision bodies are authoritative.
"""
from math import hypot, pi
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sector_common import box, cylinder, prism, reset
from bridge_common import export_bridge

CAST = "#67505a"
ARMOR = "#4b424b"
WEB = "#795963"
FOLDED = "#98716b"
RECESS = "#373039"
COPPER = "#c17a51"
BRONZE = "#956451"
RIVET = "#e9ab72"
AXIS = (pi / 2, 0, 0)


def strut(name, start, end, width, lo_y, hi_y, ink, bevel=0):
    """Prismatic folded web following a chord in normalized X/Z."""
    dx = end[0] - start[0]
    dz = end[1] - start[1]
    scale = width * .5 / hypot(dx, dz)
    rx, rz = -dz*scale, dx*scale
    prism(name, [(start[0]+rx, start[1]+rz), (end[0]+rx, end[1]+rz),
                 (end[0]-rx, end[1]-rz), (start[0]-rx, start[1]-rz)],
          lo_y, hi_y, ink, bevel)


def pier():
    box("Chamfered foundation shoe", (0, 0, -.454), (1, .95, .092),
        ARMOR, .023)
    box("Cast compression flange", (0, 0, -.388), (.84, .83, .092),
        WEB, .019)
    box("Upper bridge bearing", (0, 0, .456), (.96, .91, .088),
        ARMOR, .019)
    box("Copper bearing gasket", (0, 0, .391), (.89, .78, .033),
        COPPER, .009)
    for side in (-1, 1):
        # Tapered channel frame; the front and back folds read as separate
        # edge returns around a deeper single cast web.
        profile = [(side*x,z) for x,z in [( .215,-.397),(.44,-.397),(.366,.388),(.166,.388)]]
        prism(f"Cast web {side:+}", profile, -.279, .279, CAST, .018)
        for flank in (-1, 1):
            lo,hi = sorted((flank*.255, flank*.327))
            fold = [(side*x,z) for x,z in [(.208,-.381),(.312,-.381),(.263,.382),(.166,.382)]]
            prism(f"Folded lip {side:+} {flank:+}", fold, lo, hi, FOLDED, .009)
            # Forged heel and clevis plates keep silhouettes legible at
            # race distance, rather than relying solely on tiny bolts.
            shoe = [(side*x,z) for x,z in [(.18,-.376),(.417,-.376),(.377,-.271),(.23,-.261)]]
            lo,hi = sorted((flank*.299, flank*.381))
            prism(f"Shoe plate {side:+} {flank:+}", shoe, lo, hi, ARMOR, .010)
            for x,z in ((.274,-.32),(.242,.323)):
                cylinder(f"Copper hexcaps {side:+} {flank:+} {z}", (side*x,flank*.371,z),
                         .033, .031, RIVET, 6, 0, AXIS)
    # Real diagonals form an open X. They occupy alternate depths and
    # their different metal face values keep the structural gap clear.
    strut("Front folded diagonal", (-.29,-.34), (.23,.337), .134, -.309, -.198, WEB, .011)
    strut("Front diagonal copper edge", (-.306,-.31), (.206,.322), .036, -.326, -.301, BRONZE)
    strut("Back folded diagonal", (.29,-.34), (-.23,.337), .134, .198, .309, WEB, .011)
    strut("Back diagonal copper edge", (.306,-.31), (-.206,.322), .036, .301, .326, BRONZE)
    box("Reinforced central cross pin", (0, 0, -.012), (.193, .66, .101),
        ARMOR, .016)


def truss():
    # Closed, flush bearing chord meets the original deck underside.
    box("Wide steel top flange", (0, 0, .436), (1, .91, .128), ARMOR, .017)
    box("Lower spreader flange", (0, 0, -.444), (.953, .92, .112), CAST, .016)
    for side in (-1, 1):
        # Outside shoe aligns with the pier centers. It never shifts
        # the deck or protrudes beyond the normalized span.
        profile = [(side*x,z) for x,z in [(.409,-.444),(.493,-.414),(.49,.448),(.432,.447)]]
        prism(f"Boxed end bearing {side:+}", profile, -.474, .474, WEB, .013)
        box(f"Armored end saddle {side:+}", (side*.450, 0, .324),
            (.094, .974, .122), ARMOR, .010)
    for flank in (-1, 1):
        # Beveled I-beam lip outside open truss web; opposing depths
        # give a readable real aperture, without a transparent texture.
        lo,hi = sorted((flank*.409,flank*.479))
        box(f"Copper shear band {flank:+}", (0,flank*.451,.319), (.927,.047,.061),
            COPPER, .008)
        box(f"Dark lower web flange {flank:+}", (0,flank*.464,-.355), (.884,.057,.091),
            RECESS, .013)
        web_lo,web_hi = sorted((flank*.262,flank*.422))
        pts = [(-.450,.295),(-.239,-.361), (0,.298),(.239,-.361),(.450,.295)]
        for idx in range(4):
            strut(f"Live lattice face {flank:+} bay {idx}", pts[idx],pts[idx+1],
                  .091, web_lo,web_hi, WEB if idx%2 else FOLDED)
        for idx, (x,z) in enumerate(pts[1:4],1):
            # Spaced gussets and large copper caps retain contrast across
            # the full scaled width even in a low mobile chase view.
            low = z < 0
            plate_z = z+(.067 if low else -.067)
            poly = [(x-.046,plate_z-.080),(x+.046,plate_z-.080),
                    (x+.057,plate_z+.077),(x-.057,plate_z+.077)]
            prism(f"Clevis gusset face {flank:+} {idx}", poly,lo,hi,
                  ARMOR, .005)
            cylinder(f"Copper pin face {flank:+} {idx}", (x,flank*.481,plate_z),
                     .026,.032,RIVET,6,0,AXIS)
    box("Midspan floor load block", (0, 0, .311), (.161, .64, .19),
        ARMOR, .014)


if __name__ == "__main__":
    reset()
    pier()
    export_bridge("bridge_forge_pier")
    reset()
    truss()
    export_bridge("bridge_forge_truss")
