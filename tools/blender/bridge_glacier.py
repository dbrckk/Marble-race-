"""Original Switchback bridge bent modules. Blender Z-up, normalized XYZ.

blender -b -t 2 -noaudio --python-exit-code 1 \
    --python tools/blender/bridge_glacier.py -- assets/models
"""
import math
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).parent))
from bridge_common import box, cylinder, export_bridge, prism, reset

DEEP = "#24415b"
STEEL = "#567c96"
TITANIUM = "#aac9d9"
WHITE = "#dcf2f6"
OPAL = "#8cd7e4"
ICE = "#64adc2"
SEAM = "#377a9e"


def opposing_face(minimum, maximum, flank):
    return (minimum, maximum) if flank > 0 else (-maximum, -minimum)


def pier():
    box("rubberized plinth", (0, 0, -.463), (.97, .94, .074), DEEP, bevel=.016)
    box("flared frost foot", (0, 0, -.402), (.85, .83, .067), TITANIUM, bevel=.023)
    prism("low foot shoulders", [
        (-.40, -.398), (.40, -.398), (.335, -.323), (.27, -.303),
        (-.27, -.303), (-.335, -.323)
    ], -.355, .355, STEEL, bevel=.016)
    prism("prismatic central compression member", [
        (-.228, -.384), (.216, -.384), (.298, -.212), (.244, .170),
        (.314, .321), (.220, .421), (-.240, .421), (-.286, .257),
        (-.232, -.052), (-.295, -.265)
    ], -.302, .302, ICE, bevel=.026)
    box("upper load spreader", (0, 0, .468), (.96, .97, .064), TITANIUM, bevel=.016)
    box("graphite bearing isolation pad", (0, 0, .417), (.81, .825, .053), DEEP, bevel=.012)
    box("cold cast bearing skirt", (0, 0, .365), (.73, .77, .078), STEEL, bevel=.018)
    box("lower cast socket", (0, 0, -.299), (.738, .755, .091), STEEL, bevel=.02)
    box("lower opal reveal", (0, 0, -.247), (.669, .69, .034), TITANIUM, bevel=.009)

    for flank in (-1, 1):
        yf = opposing_face(.286, .343, flank)
        prism("large angular opal veneer", [
            (-.232, -.238), (-.105, -.237), (.191, .28),
            (.073, .321), (-.051, .114), (-.212, -.048)
        ], *yf, OPAL, bevel=.006)
        prism("narrow milled highlight spine", [
            (-.23, -.235), (-.196, -.238), (.097, .30),
            (.068, .314), (-.054, .115)
        ], *opposing_face(.339, .352, flank), WHITE, bevel=.0)
        prism("dark complementary fracture wedge", [
            (.018, -.238), (.184, -.196), (.229, .074), (.175, .203)
        ], *opposing_face(.291, .328, flank), SEAM, bevel=.0)
        for z, y, x in [(.365, .389, .236), (-.294, .387, .222)]:
            for sign in (-1, 1):
                bolt = cylinder("baked hex bolt", (x*sign, y*flank, z), .040, .028,
                         WHITE, vertices=6, bevel=.0,
                         rotation=(math.pi*.5, 0, 0))
                # Engine stretches pier height about 4x more than width.
                # Local Y becomes model-up after bolt rotation.
                bolt.scale.y = .27


def truss():
    # Actual cut-through voids. The deck sits above the continuous top chord.
    box("full transverse upper bearing", (0, 0, .425), (1.0, .81, .150),
        TITANIUM, bevel=.017)
    box("lower tension chord", (0, 0, -.429), (.79, .64, .142),
        DEEP, bevel=.014)
    for side in (-1, 1):
        prism("deep welded bearing shoe", [
            (side*.325, .405), (side*.475, .405), (side*.487, .265),
            (side*.419, -.403), (side*.319, -.403), (side*.375, .205)
        ], -.419, .419, STEEL, bevel=.013)
        box("lower corner insulating cleat", (side*.357, 0, -.399),
            (.112, .83, .125), DEEP, bevel=.011)
    # Front and rear open frames spaced apart across the physical bent.
    # In the game this bar is 4.9m wide but only 0.38m deep vertically;
    # broad, legible struts matter more than microscopic fasteners.
    for flank in (-1, 1):
        y_front = opposing_face(.198, .363, flank)
        prism("wide diagonal brace outer left", [
            (-.383, .389), (-.257, .389), (-.099, -.397),
            (-.215, -.397)
        ], *y_front, TITANIUM, bevel=.016)
        prism("wide diagonal brace outer right", [
            (.383, .389), (.257, .389), (.099, -.397),
            (.215, -.397)
        ], *y_front, TITANIUM, bevel=.016)
        prism("center chevron ascending left", [
            (-.206, -.391), (-.092, -.391), (.060, .402), (-.057, .402)
        ], *opposing_face(.184, .347, flank), ICE, bevel=.0)
        prism("center chevron descending right", [
            (.206, -.391), (.092, -.391), (-.060, .402), (.057, .402)
        ], *opposing_face(.184, .347, flank), ICE, bevel=.0)
        for side in (-1, 1):
            prism("beveled eye plate flanking the diamond", [
                (side*.267, .381), (side*.409, .381), (side*.393, .207),
                (side*.323, .163)
            ], *opposing_face(.351, .430, flank), DEEP, bevel=.009)
            cylinder("six-point truss rivet", (side*.345, flank*.434, .296),
                     .035, .020, WHITE, vertices=6, bevel=.0,
                     rotation=(math.pi*.5, 0, 0))
        box("opal stripe on outside upper chord", (0, flank*.407, .424),
            (.77, .021, .055), OPAL, bevel=.004)
        box("steel edge on outside lower chord", (0, flank*.325, -.432),
            (.57, .025, .049), STEEL, bevel=.004)


if __name__ == "__main__":
    reset()
    pier()
    export_bridge("bridge_glacier_pier")
    reset()
    truss()
    export_bridge("bridge_glacier_truss")
