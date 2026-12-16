"""Original Switchback sector timing pylon; authored geometry in Blender metres.

Run via Blender -b -t 2 -P tools/blender/sector_glacier.py -- path/model.glb.
The race-facing side is -Y. Keep the existing game label plane in front of it.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from sector_common import box, cylinder, export_sector, prism, reset

DARK = "#152e44"
POWDER = "#345772"
COBALT = "#347ca0"
FROST = "#8ee5fa"
GLACIER = "#bcf4f8"
TITANIUM = "#b9d1db"
BONE = "#e3f7fa"


def shoe():
    prism("low angular titanium foot", [
        (-.41, .0), (.41, .0), (.445, .065), (.41, .17),
        (.31, .224), (-.31, .224), (-.41, .17), (-.445, .065)
    ], -.372, .372, DARK, bevel=.0)
    prism("two-tone slab collar", [
        (-.35, .145), (.35, .145), (.39, .186), (.315, .248),
        (-.315, .248), (-.39, .186)
    ], -.354, .354, TITANIUM, bevel=.0)
    box("visible rubberized foot bumper", (0, -.346, .114), (.56, .046, .105), POWDER, bevel=.012)
    for side in (-1, 1):
        cylinder("inset top anchor", (side*.307, -.227, .244), .043, .020,
                 BONE, vertices=8, bevel=.0)


def spine():
    prism("airfoil titanium load spine", [
        (-.145, .232), (.145, .232), (.173, .44), (.132, 1.87),
        (.22, 2.101), (-.22, 2.101), (-.132, 1.87), (-.173, .44)
    ], -.194, .222, TITANIUM, bevel=.012)
    prism("blue lower instrument spine", [
        (-.096, .337), (.096, .337), (.122, .434), (.092, 1.74),
        (.044, 1.915), (-.058, 1.87), (-.088, 1.74), (-.122, .434)
    ], -.242, -.175, COBALT, bevel=.0)
    prism("twin-facing sliver in milled front", [
        (-.016, .51), (.018, .55), (.052, 1.41), (.020, 1.77),
        (-.017, 1.60), (-.045, .78)
    ], -.254, -.240, GLACIER, bevel=.0)
    for side in (-1, 1):
        # Converging, deep support fins, not paper decals.
        prism("swept cold-forged support", [
            (side*.132, .405), (side*.29, .385), (side*.24, .69),
            (side*.18, 1.49), (side*.28, 1.945), (side*.113, 1.83),
            (side*.115, 1.49)
        ], -.08, .257, POWDER, bevel=.009)
        prism("machined bevel on the supporting fin", [
            (side*.18, .49), (side*.25, .48), (side*.18, 1.29),
            (side*.15, 1.38)
        ], -.104, -.074, FROST, bevel=.0)
    for i in range(3):
        box("front calibration tick", (.074, -.254, .71+i*.29), (.059, .019, .025), BONE, bevel=.0)


def head():
    # The label plane at y=-.148 floats in front of this inky bezel.
    prism("wide titanium instrument head", [
        (-.67, 2.12), (.64, 2.12), (.728, 2.27), (.728, 2.493),
        (.57, 2.695), (-.57, 2.695), (-.728, 2.493), (-.728, 2.27)
    ], -.079, .254, TITANIUM, bevel=.012)
    prism("recessed label cassette", [
        (-.57, 2.177), (.57, 2.177), (.656, 2.265), (.656, 2.491),
        (.56, 2.57), (-.56, 2.57), (-.656, 2.491), (-.656, 2.265)
    ], -.107, -.055, DARK, bevel=.006)
    prism("recessed navy badge backplate", [
        (-.54, 2.205), (.54, 2.205), (.595, 2.272), (.595, 2.474),
        (.54, 2.54), (-.54, 2.54), (-.595, 2.474), (-.595, 2.272)
    ], -.121, -.105, POWDER, bevel=.0)
    for side in (-1, 1):
        prism("outer protective ice cheek", [
            (side*.642, 2.22), (side*.702, 2.244), (side*.735, 2.289),
            (side*.729, 2.485), (side*.695, 2.558), (side*.653, 2.522)
        ], -.116, .053, COBALT, bevel=.004)
        prism("frost ridge catching key light", [
            (side*.683, 2.259), (side*.718, 2.292), (side*.713, 2.481),
            (side*.690, 2.512)
        ], -.128, -.113, GLACIER, bevel=.0)
    # Analogue slit and two cast bars are above the label keep-out.
    prism("wide top calibrated cyan waveguide", [
        (-.529, 2.607), (.521, 2.607), (.571, 2.648), (.473, 2.690),
        (-.476, 2.690), (-.567, 2.650)
    ], -.24, -.074, COBALT, bevel=.005)
    prism("wide bright inner waveguide", [
        (-.451, 2.628), (.450, 2.628), (.498, 2.65), (.423, 2.666),
        (-.421, 2.666), (-.488, 2.65)
    ], -.249, -.238, FROST, bevel=.0)
    prism("lower polished readout trim", [
        (-.512, 2.106), (.512, 2.106), (.574, 2.157), (.494, 2.182),
        (-.493, 2.182), (-.574, 2.157)
    ], -.193, -.075, TITANIUM, bevel=.003)


def crown():
    # The asymmetrical two-prong optical head gives Switchback its silhouette.
    prism("large fluted ice crystal", [
        (-.56, 2.657), (-.187, 2.668), (-.116, 2.786),
        (-.317, 3.081), (-.526, 2.95), (-.608, 2.749)
    ], -.151, .212, COBALT, bevel=.013)
    prism("large mineral face", [
        (-.534, 2.929), (-.317, 3.081), (-.299, 2.819), (-.557, 2.706)
    ], -.167, -.148, FROST, bevel=.0)
    prism("large adjoining white mineral facet", [
        (-.317, 3.081), (-.116, 2.786), (-.252, 2.715), (-.299, 2.819)
    ], -.171, -.150, BONE, bevel=.0)
    prism("small broken cap prism", [
        (.05, 2.674), (.408, 2.677), (.522, 2.763),
        (.318, 2.98), (.147, 2.887)
    ], -.120, .185, POWDER, bevel=.011)
    prism("light speck of the secondary prism", [
        (.097, 2.706), (.318, 2.98), (.33, 2.778), (.235, 2.706)
    ], -.135, -.117, GLACIER, bevel=.0)


if __name__ == "__main__":
    reset()
    shoe()
    spine()
    head()
    crown()
    export_sector("sector_glacier")
