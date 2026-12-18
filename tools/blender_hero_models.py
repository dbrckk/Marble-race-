"""Author the three hero biome landmarks in Blender (headless, original art).

Run:
  LD_LIBRARY_PATH=<blender libs>:/path/to/blender \
    blender --background --factory-startup --python tools/blender_hero_models.py -- <out_dir>

Each landmark is built from beveled Blender primitives (cones, cylinders,
boxes, icospheres, torus), joined into ONE mesh with per-part materials named
`hex_RRGGBB` (the Godot-side baker reads the name as the sRGB vertex colour,
so every part keeps its authored tint through a single opaque vertex-coloured
surface).  Coordinates are authored in Godot space (Y up, +Z = course front);
the glTF exporter converts to Y-up.  Writes:
  hero_woodworks.glb  hero_glacier.glb  hero_forge.glb
Local extents match scripts/biome_signature.gd HERO_HEIGHTS [4.6, 5.8, 5.0]
and stay under the 5000-vertex / 5.4 m landmark test budgets.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector, Quaternion

OUT = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else Path(".")
OUT.mkdir(parents=True, exist_ok=True)


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_material(code):
    code = code.lstrip("#")
    name = "hex_" + code
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    rgb = [int(code[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [srgb_to_linear(c) for c in rgb]
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.45
    m.diffuse_color = (*lin, 1.0)
    return m


def g2b(v):
    return Vector((v[0], -v[2], v[1]))


def finish(obj, hexcode, bevel=0.0, smooth=False):
    obj.data.materials.clear()
    obj.data.materials.append(hex_material(hexcode))
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(40)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    return obj


def box(parts, size, loc, hexcode, rz=0.0, bevel=0.045, rx=0.0):
    """Axis-aligned beveled box; size/loc are Godot (x, y up, z). rz = yaw
    about the vertical, rx = pitch about Godot X (diagonal braces)."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=g2b(loc))
    o = bpy.context.active_object
    # Blender local axes: x = Godot x, y = -Godot z, z = Godot y.
    o.scale = (size[0], size[2], size[1])
    o.rotation_mode = "XYZ"
    o.rotation_euler = (rx, 0.0, rz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(o, hexcode, bevel)
    parts.append(o)
    return o


def prism(parts, r_bottom, r_top, height, loc, hexcode, sides=12, rz=0.0,
          direction=None, smooth=False, bevel=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r_bottom, radius2=r_top,
                                    depth=height, location=g2b(loc))
    o = bpy.context.active_object
    if direction is not None:
        d = g2b(direction).normalized()
        q = Vector((0, 0, 1)).rotation_difference(d)
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = q @ Quaternion((0, 0, 1), rz)
    else:
        o.rotation_mode = "XYZ"
        o.rotation_euler = (0.0, 0.0, rz)
    finish(o, hexcode, bevel, smooth)
    parts.append(o)
    return o


def cyl(parts, radius, height, loc, hexcode, sides=12, direction=None, rz=0.0,
        smooth=True):
    return prism(parts, radius, radius, height, loc, hexcode, sides=sides, rz=rz,
                 direction=direction, smooth=smooth)


def sphere(parts, radius, loc, hexcode, subdiv=1, scale=(1, 1, 1), smooth=True):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=radius, location=g2b(loc))
    o = bpy.context.active_object
    if scale != (1, 1, 1):
        o.scale = (scale[0], scale[2], scale[1])
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(o, hexcode, 0.0, smooth)
    parts.append(o)
    return o


def torus(parts, major, minor, loc, hexcode, major_seg=12, minor_seg=6, direction=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=major_seg, minor_segments=minor_seg,
                                     location=g2b(loc))
    o = bpy.context.active_object
    if direction is not None:
        d = g2b(direction).normalized()
        q = Vector((0, 0, 1)).rotation_difference(d)
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = q
    finish(o, hexcode, 0.0, True)
    parts.append(o)
    return o


def radial(angle, radius):
    return (math.sin(angle) * radius, math.cos(angle) * radius)


def tower_woodworks():
    """13 m timber windmill tower: plinth, plank body, gallery, tiered copper roof."""
    p = []
    # Carved stone plinth + snow/cream lip.
    prism(p, 1.06, 0.96, 0.42, (0, -2.09, 0), "8d8270", 10, bevel=0.03)
    prism(p, 0.985, 0.985, 0.10, (0, -1.86, 0), "d9bd8e", 10)
    # Tower body (two timber sections) with hoop bands and corner posts.
    prism(p, 0.88, 0.82, 0.32, (0, -1.62, 0), "6b4a32", 10)
    prism(p, 0.80, 0.70, 1.35, (0, -0.80, 0), "b28a58", 10)
    prism(p, 0.69, 0.60, 1.22, (0, 0.48, 0), "a37b4d", 10)
    for (y, r) in [(-1.38, 0.83), (-0.52, 0.75), (0.42, 0.67), (0.86, 0.64)]:
        prism(p, r + 0.035, r + 0.035, 0.105, (0, y, 0), "735234", 10)
    for k in range(4):
        a = k * math.pi * 0.5
        x, z = radial(a, 0.73)
        box(p, (0.13, 2.35, 0.11), (x, -0.38, z), "684a30", rz=-a, bevel=0.03)
    # Front door: cream frame, dark leaf, brass handle, stone step.
    box(p, (0.52, 0.86, 0.12), (0, -1.18, 0.71), "d9bd8e", bevel=0.035)
    box(p, (0.38, 0.72, 0.13), (0, -1.18, 0.745), "5a3d29", bevel=0.035)
    sphere(p, 0.032, (0.11, -1.20, 0.82), "e0b45c", 1)
    box(p, (0.66, 0.10, 0.30), (0, -1.72, 0.82), "8d8270", bevel=0.03)
    # Arched door top (half-round lintel).
    cyl(p, 0.27, 0.14, (0, -0.72, 0.725), "d9bd8e", 12, direction=(0, 0, 1))
    # Warm lit windows with cream mullions on the four faces (one tall
    # upper window per face plus a single copper shutter keeps the vertex
    # budget under the 5000-vertex landmark test).
    for k in range(4):
        a = k * math.pi * 0.5
        wy, wr = 0.02, 0.66
        x, z = radial(a, wr + 0.02)
        box(p, (0.34, 0.56, 0.10), (x, wy, z), "6b4a32", rz=-a, bevel=0.03)
        x2, z2 = radial(a, wr + 0.075)
        box(p, (0.23, 0.42, 0.06), (x2, wy, z2), "f7d794", rz=-a, bevel=0.0)
        x3, z3 = radial(a, wr + 0.10)
        box(p, (0.035, 0.44, 0.035), (x3, wy, z3), "735234", rz=-a, bevel=0.0)
        box(p, (0.25, 0.035, 0.035), (x3, wy, z3), "735234", rz=-a, bevel=0.0)
        sx, sz = radial(a, wr + 0.015)
        px, pz = radial(a + math.pi * 0.5, 0.27)
        box(p, (0.11, 0.54, 0.06), (sx + px, wy, sz + pz), "bc8758", rz=-a, bevel=0.0)
    # Timber gallery with posts and rail.
    prism(p, 0.96, 0.93, 0.10, (0, 0.93, 0), "8a6845", 12)
    prism(p, 0.965, 0.965, 0.055, (0, 1.21, 0), "c79e64", 12)
    for k in range(8):
        a = k * math.tau / 8.0
        x, z = radial(a, 0.90)
        box(p, (0.065, 0.27, 0.065), (x, 1.07, z), "6b4a32", rz=-a, bevel=0.0)
    # Tiered copper roof (three stacked faceted tiers + eave ring + finial).
    prism(p, 1.055, 0.99, 0.10, (0, 1.015, 0), "bc8758", 10)
    prism(p, 1.02, 0.72, 0.36, (0, 1.22, 0), "9a6c50", 10)
    prism(p, 0.82, 0.46, 0.40, (0, 1.56, 0), "795746", 10)
    prism(p, 0.55, 0.02, 0.78, (0, 1.97, 0), "8b6350", 10)
    sphere(p, 0.095, (0, 2.25, 0), "e0b45c", 1)
    prism(p, 0.038, 0.0, 0.24, (0, 2.42, 0), "d1a26e", 6)
    # Front axle + hub for the animated paired blades (blade centre local z=0.65).
    cyl(p, 0.085, 0.96, (0, 2.42, 0.17), "bc8758", 8, direction=(0, 0, 1))
    cyl(p, 0.19, 0.13, (0, 2.42, 0.64), "d9bd8e", 12, direction=(0, 0, 1))
    sphere(p, 0.08, (0, 2.42, 0.725), "e0b45c", 1)
    for k in range(4):
        a = k * math.tau / 4.0 + 0.4
        hx, hz = radial(a, 0.19)
        sphere(p, 0.04, (hx, 2.42 + hz, 0.705), "8a6845", 1)
    return p


def crystal_glacier():
    """15.5 m ice monument: faceted main spire, flanking crystals, snow base."""
    p = []
    # Dark frozen plinth + snow lip.
    prism(p, 1.20, 0.86, 0.46, (0, -2.67, 0), "345a75", 8, bevel=0.04)
    prism(p, 1.02, 0.94, 0.14, (0, -2.36, 0), "d1f6ff", 8)
    # Base crags (flattened ice boulders).
    for (x, y, z, r, sc, col) in [(-0.78, -2.05, 0.35, 0.42, (1.25, 0.55, 0.95), "406f8b"),
                                  (0.72, -2.02, -0.28, 0.38, (1.1, 0.6, 1.0), "589aba"),
                                  (0.12, -2.12, 0.72, 0.30, (1.2, 0.5, 0.8), "73c3dc")]:
        sphere(p, r, (x, y, z), col, 1, sc, smooth=False)
    # Main spire: prism -> taper -> needle (hexagonal facets).
    prism(p, 0.72, 0.60, 1.85, (0, -1.355, 0), "5fa4c2", 6)
    prism(p, 0.60, 0.45, 1.55, (0, 0.30, 0), "86d5ea", 6)
    prism(p, 0.45, 0.015, 1.475, (0, 1.8125, 0), "c4f4ff", 6)
    prism(p, 0.16, 0.0, 0.55, (0, 2.625, 0), "e6fbff", 6)
    # Snow collars hugging the tower.
    prism(p, 0.78, 0.70, 0.10, (0, -1.86, 0), "d1f6ff", 6)
    prism(p, 0.66, 0.58, 0.09, (0, -0.50, 0), "bfeefc", 6)
    # Flanking spires + base shards leaning outward.
    spires = [(0.82, -2.42, 0.30, 0.26, 2.85, 0.34, "a3e6f4"),
              (-0.72, -2.42, 0.48, 0.23, 2.30, 0.20, "589aba"),
              (0.18, -2.42, -0.86, 0.30, 2.45, 0.16, "73c3dc"),
              (-0.18, -2.45, -0.62, 0.21, 1.75, 0.18, "a3e6f4"),
              (0.95, -2.45, 0.25, 0.17, 1.45, 0.50, "5598bb"),
              (-0.92, -2.45, -0.30, 0.18, 1.65, 0.45, "a3e6f4"),
              (0.30, -2.45, -0.95, 0.15, 1.25, 0.40, "c4f4ff"),
              (-0.42, -2.45, 0.88, 0.15, 1.30, 0.44, "73c3dc")]
    snow_sources = []
    for si, (x, y, z, r, h, lean, col) in enumerate(spires):
        out = Vector((x, 0.0, z))
        if out.length > 0.001:
            out = out.normalized() * lean
        direction = Vector((out.x, 1.0, out.z))
        axis = direction.normalized()
        center = Vector((x, y, z)) + axis * (h * 0.5)
        prism(p, r, 0.008, h, tuple(center), col, 6, direction=tuple(direction))
        if si < 3:
            snow_sources.append((center, axis, r, h))
    # Crystals budding directly out of the main spire (bases embedded in
    # the tower so nothing floats).
    def spire_radius(y):
        if y <= 1.075:
            return 0.45 + max(0.0, 1.075 - y) * 0.125
        return max(0.02, 0.45 * (2.55 - y) / 1.475)

    buds = [(0.05, 0.40, 0.20, 1.15, "a3e6f4"), (0.55, 2.30, 0.18, 1.00, "73c3dc"),
            (1.15, 4.10, 0.16, 0.86, "c4f4ff"), (1.70, 0.90, 0.15, 0.72, "c4f4ff"),
            (-0.05, 4.80, 0.19, 1.05, "589aba"), (0.95, 5.20, 0.15, 0.80, "a3e6f4")]
    for (y, angle, r, h, col) in buds:
        rr = max(0.05, spire_radius(y) - 0.09)
        bx, bz = math.sin(angle) * rr, math.cos(angle) * rr
        out = Vector((math.sin(angle), 0.0, math.cos(angle)))
        direction = Vector((out.x * 1.05, 1.0, out.z * 1.05))
        center = Vector((bx, y, bz)) + direction.normalized() * (h * 0.5)
        prism(p, r, 0.004, h, tuple(center), col, 5, direction=tuple(direction))
    # White snow tips ride the exact spire axes (their lower half is buried
    # inside the spire cone so they can never read as detached shards).
    for (center, axis, r, h) in snow_sources:
        tip_center = center + axis * (h * 0.34)
        prism(p, r * 0.64, 0.004, h * 0.34, tuple(tip_center), "e6fbff", 6, direction=tuple(axis))
    return p


def furnace_forge():
    """13.4 m forge furnace: plinth, riveted copper-banded boiler, firebox, stack."""
    p = []
    # Bolted gunmetal plinth.
    prism(p, 1.10, 1.04, 0.34, (0, -2.33, 0), "3a3c43", 8, bevel=0.03)
    prism(p, 1.02, 1.00, 0.10, (0, -2.11, 0), "5c5e66", 8)
    for k in range(8):
        a = k * math.tau / 8.0 + math.tau / 16.0
        x, z = radial(a, 0.95)
        cyl(p, 0.055, 0.09, (x, -2.02, z), "b8aa9a", 6, smooth=False)
    # Boiler body with skirt and copper hoops + rivet studs.
    prism(p, 0.90, 0.86, 0.26, (0, -1.90, 0), "45464e", 10)
    prism(p, 0.84, 0.80, 2.85, (0, -0.50, 0), "74737c", 10)
    for (y, r, col) in [(-1.28, 0.875, "b17c4e"), (-0.18, 0.84, "c78d56"), (0.88, 0.805, "b17c4e")]:
        prism(p, r, r, 0.15, (0, y, 0), col, 10)
        for k in range(9):
            a = k * math.tau / 9.0
            x, z = radial(a, r + 0.015)
            box(p, (0.07, 0.07, 0.07), (x, y, z), "b8aa9a", rz=-a, bevel=0.0)
    # Firebox door: dark frame, glowing grate slats, brass hinges.
    box(p, (0.68, 0.98, 0.12), (0, -0.56, 0.79), "31333b", bevel=0.05)
    box(p, (0.52, 0.80, 0.08), (0, -0.56, 0.855), "ff9d58", bevel=0.03)
    for s in range(4):
        box(p, (0.56, 0.085, 0.08), (0, -0.88 + s * 0.21, 0.885), "2b2d34", bevel=0.0)
    box(p, (0.055, 0.92, 0.09), (0, -0.56, 0.89), "31333b", bevel=0.0)
    for s in (-1.0, 1.0):
        box(p, (0.10, 0.12, 0.10), (s * 0.31, -0.56, 0.88), "c78d56", bevel=0.025)
    # Side vent stacks and footing struts.
    for s in (-1.0, 1.0):
        box(p, (0.26, 0.66, 0.12), (s * 0.77, -1.05, 0.10), "31333b", rz=s * 0.55, bevel=0.04)
        for slat in range(3):
            box(p, (0.19, 0.075, 0.10), (s * 0.79, -1.29 + slat * 0.24, 0.12), "d3985b",
                rz=s * 0.55, bevel=0.0)
        # Diagonal braces around the base.
        bx = s * 0.72
        box(p, (0.14, 1.05, 0.13), (bx, -1.62, 0.35), "53555c", bevel=0.035, rx=s * 0.9)
        box(p, (0.14, 1.05, 0.13), (bx, -1.62, -0.35), "53555c", bevel=0.035, rx=s * 0.9)
    # Pressure gauge and upper heat vents break up the plain barrel front.
    cyl(p, 0.19, 0.10, (0, 0.42, 0.83), "c78d56", 12, direction=(0, 0, 1))
    cyl(p, 0.145, 0.07, (0, 0.42, 0.885), "25313a", 12, direction=(0, 0, 1))
    cyl(p, 0.115, 0.05, (0, 0.42, 0.915), "d8e4e6", 12, direction=(0, 0, 1))
    box(p, (0.035, 0.16, 0.03), (0.035, 0.47, 0.945), "c0552e", bevel=0.0, rz=0.0)
    sphere(p, 0.035, (0, 0.42, 0.95), "c78d56", 1)
    for s in (-1.0, 1.0):
        box(p, (0.28, 0.42, 0.10), (s * 0.42, 0.50, 0.71), "31333b", rz=s * 0.55, bevel=0.03)
        for slat in range(2):
            box(p, (0.20, 0.07, 0.08), (s * 0.44, 0.40 + slat * 0.18, 0.735), "d3985b",
                rz=s * 0.55, bevel=0.0)
    # Shoulder flange and chimney stack with copper lip, dark throat and cap.
    prism(p, 0.76, 0.70, 0.16, (0, 1.02, 0), "c78d56", 10)
    prism(p, 0.52, 0.47, 1.12, (0, 1.60, 0), "53555c", 10)
    prism(p, 0.61, 0.61, 0.13, (0, 2.10, 0), "c78d56", 10)
    prism(p, 0.44, 0.40, 0.34, (0, 2.32, 0), "45464e", 10)
    prism(p, 0.33, 0.29, 0.10, (0, 2.50, 0), "30323a", 10)
    # Exhaust pipes: two vertical runs with elbow collars at the back.
    for s in (-1.0, 1.0):
        cyl(p, 0.095, 1.9, (s * 0.38, 0.40, -0.80), "6a6a72", 8)
        cyl(p, 0.145, 0.12, (s * 0.38, 1.30, -0.80), "b17c4e", 8)
        cyl(p, 0.14, 0.34, (s * 0.38, -0.52, -0.80), "45464e", 8)
        torus(p, 0.135, 0.04, (s * 0.38, 0.42, -0.80), "c78d56", 8, 5,
              direction=(0, 1, 0))
    return p


def windmill_sail():
    """Timber windmill sail pair (4.0 m span): tapered spar, copper hub with
    bolts, framed cream canvas sails on two-tone panels, ribs and end caps.
    Instanced twice per tower by the game as the rotating rotor detail."""
    p = []
    # Tapered main spar + spear tips.
    box(p, (0.15, 3.30, 0.16), (0, 0, 0), "7a5536", bevel=0.035)
    prism(p, 0.11, 0.0, 0.26, (0, 1.78, 0), "8a6242", 4, direction=(0, 1, 0))
    prism(p, 0.11, 0.0, 0.26, (0, -1.78, 0), "8a6242", 4, direction=(0, -1, 0))
    box(p, (0.95, 0.11, 0.13), (0, 0, -0.02), "684a30", bevel=0.03)
    # Copper hub, brass boss and four bolts facing +Z (the course front).
    cyl(p, 0.215, 0.22, (0, 0, 0.02), "c78d56", 12, direction=(0, 0, 1))
    cyl(p, 0.125, 0.30, (0, 0, 0.03), "e0b45c", 10, direction=(0, 0, 1))
    for k in range(4):
        a = k * math.tau / 4.0 + 0.5
        sphere(p, 0.045, (math.sin(a) * 0.165, math.cos(a) * 0.165, 0.145), "6b4a32", 1)
    for side in (-1.0, 1.0):
        # Frame rails around each canvas.
        box(p, (0.52, 0.07, 0.09), (0.30, side * 0.35, 0.0), "7a5536", bevel=0.022)
        box(p, (0.52, 0.07, 0.09), (0.30, side * 1.59, 0.0), "7a5536", bevel=0.022)
        box(p, (0.07, 1.31, 0.09), (0.575, side * 0.97, 0.0), "8a6242", bevel=0.022)
        # Two-tone cream canvas rows.
        box(p, (0.43, 0.58, 0.055), (0.30, side * 0.66, 0.025), "ead3a3", bevel=0.0)
        box(p, (0.43, 0.58, 0.055), (0.30, side * 1.28, 0.025), "dcc18c", bevel=0.0)
        # Spar-side canvas list and three ribs over the cloth.
        box(p, (0.06, 1.24, 0.07), (0.075, side * 0.97, 0.03), "684a30", bevel=0.0)
        for rib_y in (0.62, 0.97, 1.32):
            box(p, (0.47, 0.05, 0.085), (0.30, side * rib_y, 0.045), "8a6242", bevel=0.0)
        # Small corner gusset blocks at the sail tip.
        box(p, (0.10, 0.10, 0.09), (0.55, side * 1.56, 0.0), "c78d56", bevel=0.0)
    return p


def ice_branch():
    """Glacier detail: faceted frost spur cluster (replaces the plain cone
    shard multiplied around each crystal landmark; centred on its origin)."""
    p = []
    # Main five-sided spire with a darker mineral sleeve and snow ring base.
    prism(p, 0.34, 0.004, 2.90, (0, 0, 0), "86d5ea", 5)
    prism(p, 0.37, 0.31, 0.98, (0, -0.93, 0), "589aba", 5)
    prism(p, 0.42, 0.44, 0.12, (0, -1.38, 0), "d1f6ff", 7)
    prism(p, 0.315, 0.275, 0.10, (0, -0.44, 0), "bfeefc", 5)
    # Bright frost cap over the tip with a lumpy snow shoulder so it reads
    # as accumulated frost rather than a clean arrowhead.
    prism(p, 0.20, 0.155, 0.10, (0, 1.02, 0), "d1f6ff", 6)
    sphere(p, 0.105, (0.045, 1.04, 0.05), "e6fbff", 1, (1.35, 0.68, 1.15), smooth=False)
    prism(p, 0.15, 0.0, 0.46, (0, 1.24, 0), "e6fbff", 5)
    # Two side buds growing out of the spire (bases buried inside it).
    prism(p, 0.15, 0.004, 1.00, (0.21, -0.18, 0.06), "a3e6f4", 5, direction=(0.55, 0.90, 0.20))
    prism(p, 0.12, 0.004, 0.82, (-0.18, 0.22, -0.07), "c4f4ff", 5, direction=(-0.50, 0.95, -0.15))
    return p


def forge_collar():
    """Forge detail: layered hot collar ring (replaces the plain torus that
    lifts and settles around each furnace stack; centred on its origin)."""
    p = []
    # Layered rings: soot steel base, copper band, glowing amber lip, brass rim.
    torus(p, 0.745, 0.100, (0, 0.0, 0), "45464e", 14, 6)
    torus(p, 0.700, 0.050, (0, -0.075, 0), "b17c4e", 14, 5)
    torus(p, 0.760, 0.055, (0, 0.080, 0), "ff9d58", 14, 5)
    torus(p, 0.860, 0.032, (0, 0.035, 0), "e0b45c", 14, 4)
    # Riveted clamp blocks around the rim.
    for k in range(3):
        a = k * math.tau / 3.0 + 0.5
        x, z = radial(a, 0.76)
        box(p, (0.20, 0.17, 0.13), (x, 0.0, z), "c78d56", rz=a, bevel=0.03)
    # Bold bolt studs between the clamps (clearly legible at game distance)
    # plus a second row of smaller studs on the copper band below.
    for k in range(9):
        a = k * math.tau / 9.0 + 2.0 / 9.0 * math.pi
        x, z = radial(a, 0.79)
        sphere(p, 0.078, (x, 0.015, z), "f2dcb8", 1, smooth=False)
    for k in range(12):
        a = k * math.tau / 12.0
        x, z = radial(a, 0.72)
        sphere(p, 0.052, (x, -0.075, z), "ffd9a8", 1, smooth=False)
    return p


def bumper_band():
    """Peg bumper band (unit radius 1.12, replaces TorusMesh inner .94 /
    outer 1.12). Instance colour gives the brass upper or slate lower tint;
    vertex tones keep bright machined faces and darker lower lip."""
    p = []
    torus(p, 1.02, 0.085, (0, 0.015, 0), "ffffff", 18, 6)
    torus(p, 1.070, 0.040, (0, -0.088, 0), "bdbdbd", 16, 5)
    torus(p, 0.980, 0.030, (0, 0.098, 0), "d2d2d2", 16, 5)
    for k in range(8):
        a = (float(k) + 0.5) * math.tau / 8.0
        dx, dz = radial(a, 1.088)
        build_dir = (dx, 0.0, dz)
        prism(p, 0.050, 0.020, 0.062, (dx, 0.015, dz), "fafafa", 4,
              rz=math.pi * 0.25, direction=build_dir)
    return p


def bumper_cap():
    """Peg top cap (radius 0.80, replaces CylinderMesh r .80 h .17): drafted
    cap, bright outer lip, recessed ring, domed centre boss and six radial
    ticks. Instance colour keeps the per-peg pastel tint."""
    p = []
    prism(p, 0.742, 0.792, 0.155, (0, -0.005, 0), "e6e6e6", 20, smooth=True)
    torus(p, 0.752, 0.030, (0, 0.070, 0), "ffffff", 18, 5)
    torus(p, 0.500, 0.060, (0, 0.080, 0), "8f8f8f", 16, 5)
    prism(p, 0.285, 0.200, 0.085, (0, 0.112, 0), "f8f8f8", 14, smooth=True)
    for k in range(6):
        a = float(k) * math.tau / 6.0 + 0.26
        dx, dz = radial(a, 0.63)
        prism(p, 0.070, 0.026, 0.070, (dx, 0.096, dz), "747474", 4, rz=a)
    return p


def block_top_plate():
    """Unit-space top plate (scaled 0.79w x 0.043 x 0.72d per obstacle):
    rounded slab, raised border frame, darker inset panel, four corner studs
    and a centre boss. Instance colour multiplies the near-white palette."""
    p = []
    box(p, (0.992, 0.62, 0.992), (0, -0.12, 0), "eeeeee", bevel=0.035)
    box(p, (0.700, 0.34, 0.700), (0, 0.26, 0), "9c9c9c", bevel=0.02)
    for side in (-1.0, 1.0):
        box(p, (0.90, 0.48, 0.085), (0, 0.44, side * 0.440), "ffffff", bevel=0.02)
        box(p, (0.085, 0.48, 0.90), (side * 0.440, 0.44, 0), "ffffff", bevel=0.02)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            prism(p, 0.100, 0.070, 0.24, (sx * 0.368, 0.54, sz * 0.368),
                  "ffffff", 6, smooth=True)
    prism(p, 0.230, 0.165, 0.26, (0, 0.54, 0), "c6c6c6", 10, smooth=True)
    prism(p, 0.080, 0.052, 0.12, (0, 0.70, 0), "ffffff", 6, smooth=True)
    return p


def block_foot():
    """Unit-space rubber footing (scaled 0.92w x 0.13 x 0.90d per obstacle):
    beveled plinth, narrower top lip, two moulded groove bands and four
    corner pads. Instance colour keeps the dark rubber tint."""
    p = []
    box(p, (0.990, 0.86, 0.990), (0, -0.07, 0), "f2f2f2", bevel=0.04)
    box(p, (0.860, 0.17, 0.860), (0, 0.415, 0), "ffffff", bevel=0.03)
    box(p, (0.998, 0.120, 0.998), (0, -0.205, 0), "565656", bevel=0.0)
    box(p, (0.998, 0.090, 0.998), (0, 0.070, 0), "666666", bevel=0.0)
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            box(p, (0.175, 0.38, 0.175), (sx * 0.402, -0.02, sz * 0.402),
                "e2e2e2", bevel=0.02)
    return p


def _shard(p, base, direction, height, radius, col, sides=6):
    """Cone rooted at `base` pointing along `direction` (base buried)."""
    d = Vector(direction)
    dn = d.normalized()
    center = Vector(base) + dn * (height * 0.5)
    prism(p, radius, 0.012, height, tuple(center), col, sides, direction=direction)


def spire_woodworks():
    """Near-track forest pine (normalized to the old 3.8 m cone envelope):
    root flare, bark trunk, five overlapping evergreen tiers and a pale tip."""
    p = []
    prism(p, 0.34, 0.20, 0.30, (0, -1.75, 0), "4e3623", 8)
    prism(p, 0.21, 0.13, 1.15, (0, -1.30, 0), "5e422c", 7)
    prism(p, 0.82, 0.18, 0.84, (0, -0.88, 0), "2c5a40", 8)
    prism(p, 0.70, 0.12, 0.80, (0, -0.32, 0), "3a7049", 8)
    prism(p, 0.58, 0.09, 0.76, (0, 0.22, 0), "478152", 8)
    prism(p, 0.45, 0.05, 0.72, (0, 0.70, 0), "56925b", 7)
    prism(p, 0.31, 0.0, 0.70, (0, 1.15, 0), "6da36c", 7)
    prism(p, 0.18, 0.0, 0.52, (0, 1.60, 0), "8fc484", 6)
    return p


def shrub_woodworks():
    """Low Woodworks shrub for the secondary batch (within r 0.45, y 1.1)."""
    p = []
    prism(p, 0.11, 0.07, 0.80, (0, -0.70, 0), "5e422c", 6)
    sphere(p, 0.34, (0.0, -0.42, 0.0), "2c5a40", 1, (1.05, 0.80, 1.0))
    sphere(p, 0.27, (0.10, -0.10, 0.05), "3a7049", 1, (1.0, 0.85, 1.0))
    sphere(p, 0.24, (-0.13, 0.05, -0.05), "4b8855", 1, (1.0, 0.90, 1.05))
    sphere(p, 0.20, (0.04, 0.30, 0.03), "5f9860", 1)
    sphere(p, 0.14, (0.02, 0.56, 0.0), "7fb376", 1, (1.0, 1.05, 1.0))
    return p


def spire_glacier():
    """Near-track glacier crystal cluster (within the old 3.8 m envelope)."""
    p = []
    prism(p, 0.46, 0.03, 3.55, (0, 0.03, 0), "86d5ea", 6)
    prism(p, 0.53, 0.42, 0.90, (0, -1.40, 0), "589aba", 6)
    prism(p, 0.62, 0.65, 0.16, (0, -1.82, 0), "d1f6ff", 7)
    prism(p, 0.44, 0.39, 0.12, (0, -0.28, 0), "bfeefc", 6)
    prism(p, 0.16, 0.0, 0.62, (0, 1.57, 0), "e6fbff", 6)
    _shard(p, (0.16, -1.42, 0.04), (0.30, 1.0, 0.08), 1.60, 0.24, "73c3dc")
    _shard(p, (-0.20, -1.45, -0.06), (-0.26, 1.0, -0.10), 1.35, 0.18, "a3e6f4")
    _shard(p, (0.02, -1.50, 0.26), (0.08, 1.0, 0.42), 1.20, 0.16, "c4f4ff")
    return p


def shrub_glacier():
    """Small frost crystal cluster for the secondary glacier batch."""
    p = []
    prism(p, 0.26, 0.02, 2.10, (0, -0.05, 0), "86d5ea", 6)
    prism(p, 0.30, 0.25, 0.62, (0, -0.77, 0), "589aba", 6)
    prism(p, 0.36, 0.38, 0.12, (0, -1.04, 0), "d1f6ff", 6)
    _shard(p, (0.12, -1.04, 0.03), (0.30, 1.0, 0.10), 0.86, 0.13, "a3e6f4")
    _shard(p, (-0.10, -1.04, -0.08), (-0.24, 1.0, -0.10), 0.74, 0.11, "73c3dc")
    prism(p, 0.10, 0.0, 0.36, (0, 0.90, 0), "e6fbff", 6)
    return p


def spire_forge():
    """Near-track foundry stack (within the old 3.8 m envelope): riveted
    plinth, banded shaft with glowing ports, copper rim and dark throat."""
    p = []
    prism(p, 0.82, 0.72, 0.42, (0, -1.69, 0), "3a3f47", 8)
    prism(p, 0.62, 0.60, 0.62, (0, -1.18, 0), "4a515a", 10, smooth=True)
    torus(p, 0.615, 0.055, (0, -1.12, 0), "b17c4e", 12, 5)
    prism(p, 0.60, 0.50, 0.95, (0, -0.42, 0), "5a636e", 10, smooth=True)
    torus(p, 0.545, 0.060, (0, -0.58, 0), "ff9d58", 12, 5)
    for k in range(4):
        a = 0.40 + float(k) * math.tau / 4.0
        dx, dz = radial(a, 0.560)
        prism(p, 0.100, 0.084, 0.09, (dx, -0.18, dz), "ffcf85", 8, direction=(dx, 0.0, dz))
    prism(p, 0.50, 0.38, 0.95, (0, 0.72, 0), "68717c", 10, smooth=True)
    torus(p, 0.40, 0.060, (0, 1.19, 0), "c78d56", 12, 5)
    prism(p, 0.38, 0.31, 0.46, (0, 1.48, 0), "4a515a", 9)
    torus(p, 0.335, 0.045, (0, 1.70, 0), "9a5c3d", 12, 5)
    prism(p, 0.285, 0.24, 0.16, (0, 1.79, 0), "1b2025", 9)
    return p


def crown_forge():
    """Foundry stack crown for the secondary forge batch: flared collar,
    copper brim, hot rim with glowing louvers and dark open throat."""
    p = []
    prism(p, 0.30, 0.34, 0.50, (0, -0.55, 0), "4a515a", 9)
    torus(p, 0.345, 0.050, (0, -0.28, 0), "c78d56", 12, 5)
    prism(p, 0.30, 0.42, 0.55, (0, 0.22, 0), "5a636e", 9)
    torus(p, 0.39, 0.045, (0, 0.50, 0), "ff9d58", 12, 5)
    prism(p, 0.30, 0.24, 0.34, (0, 0.68, 0), "1b2025", 9)
    torus(p, 0.285, 0.045, (0, 0.86, 0), "9a5c3d", 12, 5)
    for k in range(4):
        a = 0.50 + float(k) * math.tau / 4.0
        dx, dz = radial(a, 0.395)
        prism(p, 0.075, 0.060, 0.08, (dx, 0.16, dz), "ffb066", 8, direction=(dx, 0.0, dz))
    return p


def bumper_column():
    """Arcade pinball kicker post (replaces the plain r 0.67 x 1.34 column
    collider): stepped plinth, lacquer barrel with chrome collars and
    machined grooves, domed shoulder, crown cap, centre stud and six top
    bolts. Stays inside the physical cylinder envelope (r <= 0.67, y ±0.67);
    near-white vertex tones are multiplied by the biome lacquer tint."""
    p = []
    prism(p, 0.62, 0.54, 0.21, (0, -0.555, 0), "e6e6e6", 16, smooth=True)
    torus(p, 0.560, 0.040, (0, -0.420, 0), "ffffff", 16, 5)
    prism(p, 0.560, 0.500, 0.70, (0, -0.080, 0), "bcbcbc", 16, smooth=True)
    torus(p, 0.545, 0.028, (0, -0.180, 0), "888888", 16, 4)
    torus(p, 0.520, 0.026, (0, 0.100, 0), "969696", 16, 4)
    torus(p, 0.490, 0.045, (0, 0.255, 0), "ffffff", 16, 5)
    prism(p, 0.480, 0.340, 0.22, (0, 0.365, 0), "f2f2f2", 16, smooth=True)
    prism(p, 0.320, 0.220, 0.13, (0, 0.510, 0), "ededed", 14, smooth=True)
    prism(p, 0.150, 0.095, 0.09, (0, 0.605, 0), "ffffff", 10, smooth=True)
    for k in range(6):
        a = float(k) * math.tau / 6.0 + 0.3
        dx, dz = radial(a, 0.265)
        prism(p, 0.062, 0.038, 0.062, (dx, 0.565, dz), "ffffff", 6, smooth=True)
    return p


def sector_sign():
    """Roadside sector board (replaces the raw billboard text): a beveled
    steel plaque with dark inset slate face, two trim ribs, copper corner
    rivets, crown block, mounting post with shoe and back bracket. Local +Z
    is the readable face; origin is the board centre, post reaches -1.83."""
    p = []
    box(p, (0.12, 1.48, 0.12), (0, -1.16, -0.045), "4a535c", bevel=0.025)
    box(p, (0.36, 0.16, 0.36), (0, -1.74, -0.045), "39414a", bevel=0.035)
    box(p, (0.42, 0.10, 0.14), (0, -0.50, -0.045), "5a646f", bevel=0.025)
    box(p, (2.66, 0.90, 0.09), (0, 0, 0), "5c6772", bevel=0.045)
    box(p, (2.36, 0.62, 0.05), (0, 0, 0.06), "232f3c", bevel=0.02)
    box(p, (2.15, 0.06, 0.07), (0, 0.36, 0.062), "97a3ae", bevel=0.02)
    box(p, (2.15, 0.06, 0.07), (0, -0.36, 0.062), "97a3ae", bevel=0.02)
    box(p, (0.40, 0.09, 0.26), (0, 0.485, -0.02), "6a7683", bevel=0.02)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            cyl(p, 0.058, 0.05, (sx * 1.25, sy * 0.39, 0.085), "d8b070", 10,
                direction=(0, 0, 1))
    return p


def sector_post():
    """Checkpoint flank post (ground origin, readable face +Z, replaces the
    merged pillar/plaque/lip boxes): stepped footing, banded pillar with
    front flute, moulded plaque frame with inset face and corner rivets,
    top cap and a sconce cradle where the pulsing beacon lens sits."""
    p = []
    box(p, (0.56, 0.24, 0.62), (0, 0.12, 0), "d2d2d2", bevel=0.03)
    box(p, (0.44, 0.10, 0.50), (0, 0.30, 0), "bfbfbf", bevel=0.02)
    box(p, (0.28, 1.64, 0.40), (0, 1.14, 0), "ededed", bevel=0.025)
    box(p, (0.33, 0.08, 0.45), (0, 0.62, 0), "d6d6d6", bevel=0.015)
    box(p, (0.33, 0.08, 0.45), (0, 1.80, 0), "d6d6d6", bevel=0.015)
    box(p, (0.06, 1.06, 0.035), (0, 1.18, 0.212), "c8c8c8", bevel=0.01)
    box(p, (0.18, 0.10, 0.10), (0, 1.95, 0), "d0d0d0", bevel=0.02)
    box(p, (1.58, 0.92, 0.20), (0, 2.38, 0), "e6e6e6", bevel=0.04)
    box(p, (1.30, 0.66, 0.07), (0, 2.38, 0.105), "9c9c9c", bevel=0.015)
    for side in (-1.0, 1.0):
        box(p, (0.10, 0.84, 0.11), (side * 0.725, 2.38, 0.055), "cfcfcf", bevel=0.02)
    box(p, (1.68, 0.075, 0.32), (0, 2.845, 0.01), "f4f4f4", bevel=0.02)
    torus(p, 0.155, 0.026, (0, 2.905, 0.01), "dcdcdc", 12, 5)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            cyl(p, 0.046, 0.05, (sx * 0.705, 2.38 + sy * 0.34, 0.115), "f6f6f6", 8,
                direction=(0, 0, 1))
    return p


def build(name, parts):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    pre_verts = sum(len(o.data.vertices) for o in parts)
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    print(f"HERO_PARTS {name}: parts={len(parts)} pre_verts={pre_verts}")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    verts = len(obj.data.vertices)
    dims = tuple(round(d, 2) for d in obj.dimensions)
    obj.select_set(True)
    path = OUT / f"{name}.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True,
                              export_tangents=False, export_texcoords=False,
                              export_materials="EXPORT")
    print(f"HERO_MODEL {name}: verts={verts} tris~={len(obj.data.polygons)} dims={dims} -> {path}")
    bpy.data.objects.remove(obj, do_unlink=True)


def main():
    # Clean default scene.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, builder in [("hero_woodworks", tower_woodworks),
                          ("hero_glacier", crystal_glacier),
                          ("hero_forge", furnace_forge),
                          ("sail_woodworks", windmill_sail),
                          ("detail_ice_branch", ice_branch),
                          ("detail_forge_collar", forge_collar),
                          ("detail_bumper_band", bumper_band),
                          ("detail_bumper_cap", bumper_cap),
                          ("detail_block_top", block_top_plate),
                          ("detail_block_foot", block_foot),
                          ("spire_woodworks", spire_woodworks),
                          ("shrub_woodworks", shrub_woodworks),
                          ("spire_glacier", spire_glacier),
                          ("shrub_glacier", shrub_glacier),
                          ("spire_forge", spire_forge),
                          ("crown_forge", crown_forge),
                          ("bumper_column", bumper_column),
                          ("sector_sign", sector_sign),
                          ("sector_post", sector_post)]:
        parts = builder()
        build(name, parts)
    print("HERO_MODELS_DONE")


main()
