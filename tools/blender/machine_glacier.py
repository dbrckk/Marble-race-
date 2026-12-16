"""Original Switchback obstacle casings. Blender Z-up, long axis +X.

blender -b -t 2 -noaudio --python-exit-code 1 \
    --python tools/blender/machine_glacier.py -- assets/models
"""
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).parent))
import sector_common as stock
from machine_common import export_machine, prism, reset

DARK = "#1b394f"
GASKET = "#274b63"
COBALT = "#34718b"
ICE = "#69a8be"
BLUE_GLASS = "#88cfe4"
TITANIUM = "#b9d1d9"
WHITE = "#dcf3f5"
PALE = "#9cbece"
STEEL = "#518096"


def shell(name, sections, face_paints, cap_color):
    """Loft solid octagonal cross-sections, baking seam color per face corner."""
    vertices = []
    for x, depth, height, bevel_d, bevel_h in sections:
        ring = [(-depth+bevel_d, height), (depth-bevel_d, height),
                (depth, height-bevel_h), (depth, -height+bevel_h),
                (depth-bevel_d, -height), (-depth+bevel_d, -height),
                (-depth, -height+bevel_h), (-depth, height-bevel_h)]
        vertices.extend((x, y, z) for y, z in ring)
    faces = [list(range(8))]
    paints = [cap_color]
    for i, palette in enumerate(face_paints):
        for j in range(8):
            k = (j+1) % 8
            faces.append((8*i+j, 8*(i+1)+j, 8*(i+1)+k, 8*i+k))
            paints.append(palette[j])
    faces.append(list(reversed(range(8*(len(sections)-1), 8*len(sections)))))
    paints.append(cap_color)
    # Match the shared primitives' POINT paint domain. Coincident face
    # loops carry different enamel/steel inks without interpolating seams.
    points = []
    loops = []
    ink = []
    for face, color in zip(faces, paints, strict=True):
        first = len(points)
        points.extend(vertices[i] for i in face)
        loops.append(list(range(first, len(points))))
        ink.extend([stock._rgba(color)] * len(face))
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], loops)
    data.update()
    body = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(body)
    body.data.materials.append(stock.MATERIAL)
    layer = body.data.color_attributes.new(name="Paint", type="FLOAT_COLOR", domain="POINT")
    body.data.color_attributes.active_color = layer
    for datum, rgba in zip(layer.data, ink, strict=True):
        datum.color = rgba
    return body


def side_prism(name, shape, absolute_depth, thickness, flank, color):
    front = (absolute_depth, absolute_depth+thickness)
    lo, hi = front if flank > 0 else (-front[1], -front[0])
    prism(name, shape, lo, hi, color, bevel=0.0)


def bolt(name, x, z, flank, depth):
    # Explicit aspect corrects the elongated x-scale of the moving body.
    silhouette = [(-.017, 0), (-.009, -.046), (.009, -.046),
                  (.017, 0), (.009, .046), (-.009, .046)]
    side_prism(name, [(x+u, z+v) for u, v in silhouette], depth, .012, flank, WHITE)


def hammer():
    sections = [
        (-.500, .413, .410, .097, .112), (-.468, .497, .491, .091, .105),
        (-.360, .497, .491, .091, .105), (-.340, .464, .474, .089, .101),
        (.340, .464, .474, .089, .101), (.360, .497, .491, .091, .105),
        (.468, .497, .491, .091, .105), (.500, .413, .410, .097, .112)]
    lip = [TITANIUM, WHITE, PALE, STEEL, GASKET, STEEL, PALE, WHITE]
    cuff = [PALE, WHITE, TITANIUM, ICE, COBALT, ICE, TITANIUM, WHITE]
    gasket = [GASKET, DARK, GASKET, DARK, DARK, DARK, GASKET, DARK]
    core = [STEEL, BLUE_GLASS, COBALT, DARK, GASKET, DARK, COBALT, BLUE_GLASS]
    shell("solid machined octagonal striking blocks", sections,
          [lip, cuff, gasket, core, gasket, cuff, lip], DARK)
    for flank in (-1, 1):
        # The asymmetric ice fracture belongs to the compression chamber,
        # not to the existing danger paint and not a directional arrow.
        side_prism("lower opaque bedding of optical pane",
                   [(-.306, -.181), (.308, -.181), (.298, .182), (-.306, .182)],
                   .460, .013, flank, DARK)
        side_prism("broad cold-forged compression panel",
                   [(-.286, -.038), (.235, -.081), (.291, .028),
                    (.253, .147), (-.278, .129)],
                   .469, .014, flank, ICE)
        side_prism("diagonal cleavage across the chamber",
                   [(-.218, -.026), (-.098, -.038), (.051, .132), (-.062, .135)],
                   .479, .014, flank, WHITE)
        side_prism("dark core shadow under the glass",
                   [(.089, -.062), (.265, -.040), (.275, .022), (.151, .023)],
                   .479, .012, flank, COBALT)
        for end in (-1, 1):
            bolt("bright shoulder hardware", .410*end, .00, flank, .484)


def paddle():
    sections = [
        (-.500, .422, .445, .086, .105), (-.477, .499, .499, .086, .095),
        (-.426, .499, .499, .086, .095), (-.408, .479, .499, .087, .095),
        (.408, .479, .499, .087, .095), (.426, .499, .499, .086, .095),
        (.477, .499, .499, .086, .095), (.500, .422, .445, .086, .105)]
    head = [PALE, TITANIUM, WHITE, PALE, STEEL, PALE, WHITE, TITANIUM]
    cap = [STEEL, TITANIUM, PALE, COBALT, GASKET, COBALT, PALE, TITANIUM]
    seam = [GASKET, ICE, DARK, GASKET, DARK, GASKET, DARK, ICE]
    main = [DARK, COBALT, ICE, STEEL, GASKET, STEEL, ICE, COBALT]
    shell("full-length titanium paddle body with impact caps", sections,
          [head, cap, seam, main, seam, cap, head], "#305c73")
    for flank in (-1, 1):
        for wing in (-1, 1):
            # Two low, continuous reflective ledges leaving an open central
            # hub region. The originals' yellow top stripes remain untouched.
            side_prism("long white lower ledge",
                       [(wing*.080, -.31), (wing*.402, -.31),
                        (wing*.408, -.216), (wing*.092, -.216)],
                       .475, .020, flank, TITANIUM)
            side_prism("dark milled seam along ledge",
                       [(wing*.090, -.185), (wing*.405, -.185),
                        (wing*.405, -.124), (wing*.101, -.124)],
                       .476, .014, flank, GASKET)
            side_prism("low cold relief strip",
                       [(wing*.121, .059), (wing*.397, .059),
                        (wing*.397, .128), (wing*.112, .128)],
                       .476, .014, flank, BLUE_GLASS)
            bolt("machined cap fastener", wing*.447, .024, flank, .488)


if __name__ == "__main__":
    reset()
    hammer()
    export_machine("machine_glacier_hammer")
    reset()
    paddle()
    export_machine("machine_glacier_paddle")
