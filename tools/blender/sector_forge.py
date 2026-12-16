"""Marble Race: authored Gauntlet sector pressure-telemetry pedestal.

blender --background --python tools/blender/sector_forge.py -- assets/models/sector_forge.glb
Local axes: X across track, -Y towards chase camera, Z up.
"""
from math import pi
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sector_common import box, cylinder, export_sector, prism, reset

CASE = "#463b47"
CAST = "#61505a"
EDGE = "#8d7171"
COPPER = "#c17e55"
BRONZE = "#795044"
BRIGHT = "#e7ae73"
BOLT = "#bca193"
RECESS = "#24212c"
GLASS = "#dec29b"
AXIS = (pi / 2, 0, 0)


def build():
    # A two-step cast mounting foot, bolt shoes and a bolted-back taper.
    box("Anchored cast sole", (0, 0.015, 0.0725), (1.11, 0.73, 0.145), CAST, 0.055)
    box("Welded middle footing", (0, 0.03, 0.199), (0.89, 0.60, 0.125), BRONZE, 0.035)
    prism("Tall armored pedestal", [
        (-0.38, 0.21), (0.38, 0.21), (0.36, 0.55), (0.28, 1.72),
        (0.33, 2.12), (-0.33, 2.12), (-0.28, 1.72), (-0.36, 0.55),
    ], -0.220, 0.28, CASE, 0.025)
    box("Recessed air intake", (0, -0.232, 0.713), (0.44, 0.048, 0.67), RECESS, 0.019)
    box("Vent lower copper sill", (0, -0.264, 0.412), (0.52, 0.12, 0.080), COPPER, 0.014)
    for i in range(4):
        # Four stepped, angled gill faces, with real shadow gaps.
        box(f"Intake gill {i+1}", (0, -0.271, 0.504 + 0.126*i),
            (0.405, 0.098, 0.056), COPPER if i % 2 == 0 else BRONZE,
            0.010 if i % 2 == 0 else 0, (0.31, 0, 0))
    for side in (-1, 1):
        box(f"Foot anchor ear {side:+}", (side*0.461, -0.24, 0.15),
            (0.117, 0.15, 0.105), EDGE, 0.013)
        cylinder(f"Hex anchor nut {side:+}", (side*0.461, -0.24, 0.211),
                 0.042, 0.035, BOLT, vertices=6, bevel=0)
        box(f"Armored cheek rib {side:+}", (side*0.268, -0.218, 1.25),
            (0.097, 0.105, 0.77), CAST, 0)
        # Exposed copper pressure feed, collars and tall companion relief.
        cylinder(f"Pressure feed {side:+}", (side*0.385, -0.146, 1.196),
                 0.057, 1.61, COPPER, vertices=8, bevel=0.010)
        for z in (0.45, 1.46, 1.925):
            cylinder(f"Pipe union {side:+} {z}", (side*0.385, -0.146, z),
                     0.082, 0.085, BRONZE if z == 1.46 else EDGE,
                     vertices=8, bevel=0)
    # Large analog gauge, a visible in-world detail that never crowds
    # the real Godot sector label. Its white dial makes the station read
    # as a measuring device rather than an anonymous roadside obstacle.
    box("Meter shield housing", (0, -0.18, 1.56), (0.60, 0.28, 0.55),
        CAST, 0.055)
    cylinder("Copper dial bezel", (0, -0.324, 1.61), 0.205, 0.095,
             BRONZE, vertices=12, bevel=0.012, rotation=AXIS)
    cylinder("Ivory pressure dial", (0, -0.377, 1.61), 0.158, 0.026,
             GLASS, vertices=12, bevel=0, rotation=AXIS)
    box("Dial needle", (0.031, -0.392, 1.644), (0.125, 0.014, 0.025),
        RECESS, 0, (0, -0.77, 0))
    box("Danger sector dial mark", (0.105, -0.393, 1.666), (0.038, 0.012, 0.036),
        COPPER, 0, (0, 0.55, 0))
    box("Dial index below housing", (0, -0.325, 1.348), (0.225, 0.026, 0.032),
        BRIGHT, 0.005)

    # Real timing label sits at Blender Y=-0.148, Z=2.38. The entire
    # face and amber capsule stay behind Y=-0.13 in its reserved area.
    prism("Octagonal timing head", [
        (-0.60, 2.086), (0.60, 2.086), (0.704, 2.225), (0.704, 2.554),
        (0.590, 2.694), (-0.590, 2.694), (-0.704, 2.554), (-0.704, 2.225),
    ], -0.098, 0.27, EDGE, 0.025)
    prism("Dark recessed sector enamel", [
        (-0.509, 2.148), (0.509, 2.148), (0.630, 2.249), (0.630, 2.526),
        (0.531, 2.623), (-0.531, 2.623), (-0.630, 2.526), (-0.630, 2.249),
    ], -0.122, -0.084, RECESS, 0.011)
    box("Copper lower timing sill", (0, -0.162, 2.103), (1.18, 0.14, 0.068),
        COPPER, 0.019)
    box("Upper armored brow", (0, -0.128, 2.665), (1.27, 0.17, 0.073),
        BRONZE, 0.016)
    box("Gold upper sightline", (0, -0.207, 2.669), (0.97, 0.024, 0.031),
        BRIGHT, 0.006)
    for side in (-1, 1):
        box(f"Temple riveted knuckle {side:+}", (side*0.666, -0.107, 2.397),
            (0.066, 0.17, 0.22), COPPER, 0.014)
        cylinder(f"Timing head rivet {side:+}", (side*0.663, -0.20, 2.396),
                 0.026, 0.037, BOLT, vertices=6, bevel=0, rotation=AXIS)

    # The crenellated casting at the crown doubles as a recognizable
    # foundry silhouette, separate from the workshop's carved trim.
    prism("Ribbed upper pressure manifold", [
        (-0.49, 2.716), (0.49, 2.716), (0.474, 2.873),
        (0.369, 3.038), (-0.369, 3.038), (-0.474, 2.873),
    ], -0.110, 0.252, CASE, 0.026)
    box("Copper pressure conduit cover", (0, 0.071, 3.052), (0.63, 0.28, 0.078),
        COPPER, 0.023)
    for index in range(3):
        box(f"Manifold vent ridge {index + 1}", (0, -0.119, 2.763+index*0.057),
            (0.52-index*0.050, 0.058, 0.025), BRONZE, 0)


if __name__ == "__main__":
    reset()
    build()
    export_sector("sector_forge")
