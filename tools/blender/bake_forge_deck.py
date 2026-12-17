"""Marble Race Forge rolled-alloy deck: original Blender Cycles material bake.

Run:
  blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_forge_deck.py -- assets/textures/forge_deck_baked.png
  blender -b -t 4 --python-exit-code 1 --python tools/blender/bake_forge_deck.py -- assets/textures/forge_main_deck_baked.png --main-track

R: linear pigment scalar. G/B: tangent normal X/Y, 0.5 neutral. No UV
borders, added shader samples, hazard markings, or external source assets.
"""
from pathlib import Path
import math
import struct
import sys
import zlib

import bpy
import numpy as np

SIZE = 512
TAU = 2.0 * math.pi


class Graph:
    def __init__(self, tree):
        self.nodes = tree.nodes
        self.links = tree.links
        self.nodes.clear()

    def node(self, kind, name):
        node = self.nodes.new(kind)
        node.label = name
        return node

    def assign(self, socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.links.new(value, socket)
        else:
            socket.default_value = value

    def calc(self, op, a, b=0.0, label=""):
        node = self.node("ShaderNodeMath", label or op.title())
        node.operation = op
        self.assign(node.inputs[0], a)
        self.assign(node.inputs[1], b)
        return node.outputs[0]

    def product(self, a, b):
        return self.calc("MULTIPLY", a, b)

    def transfer(self, value, low, high, label):
        node = self.node("ShaderNodeMapRange", label)
        node.interpolation_type = "SMOOTHSTEP"
        node.clamp = True
        self.assign(node.inputs["Value"], value)
        node.inputs["From Min"].default_value = low
        node.inputs["From Max"].default_value = high
        return node.outputs["Result"]

    def sum(self, base, *terms):
        value = base
        for term in terms:
            value = self.calc("ADD", value, term)
        return value

    def signed(self, signal, amount):
        return self.product(self.calc("SUBTRACT", signal, 0.5), amount)

    def periodic(self, torus, radius_x, radius_y, phase_w, finer, label):
        # A circle for U and V in 4D gives exact periodic C1 gradients.
        # Highly anisotropic radius_x/y elongates marks down-track (V).
        xyz = self.node("ShaderNodeCombineXYZ", label+" / torus")
        for idx, radius in enumerate((radius_x,radius_x,radius_y)):
            self.assign(xyz.inputs[idx], self.product(torus[idx],radius))
        node = self.node("ShaderNodeTexNoise",label)
        node.noise_dimensions = "4D"
        self.assign(node.inputs["Vector"],xyz.outputs[0])
        arc = self.product(torus[3],radius_y)
        self.assign(node.inputs["W"], self.calc("ADD",arc,phase_w))
        node.inputs["Scale"].default_value=1.0
        node.inputs["Detail"].default_value=finer
        node.inputs["Roughness"].default_value=0.52
        return node.outputs["Fac"]


def bake_professional_inputs(main_track=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new("One UV unit / seamless production swatch")
    mesh.from_pydata([(0,0,0),(1,0,0),(1,1,0),(0,1,0)],[],[(0,1,2,3)])
    mesh.update()
    uv = mesh.uv_layers.new(name="DeckUV")
    for loop in mesh.loops:
        uv.data[loop.index].uv = mesh.vertices[loop.vertex_index].co[:2]
    plane = bpy.data.objects.new("Forge brushed alloy bake plane",mesh)
    bpy.context.collection.objects.link(plane)
    plane.select_set(True)
    bpy.context.view_layer.objects.active = plane
    material = bpy.data.materials.new("Forge alloy / temporal bake graph")
    material.use_nodes = True
    plane.data.materials.append(material)
    g = Graph(material.node_tree)
    uv_node = g.node("ShaderNodeUVMap","Forge swatch UV")
    uv_node.uv_map = "DeckUV"
    axis = g.node("ShaderNodeSeparateXYZ","Turn normalized UV into closed coordinates")
    g.assign(axis.inputs[0],uv_node.outputs[0])
    u = g.product(axis.outputs["X"],TAU)
    v = g.product(axis.outputs["Y"],TAU)
    ring = tuple(g.calc(op,angle) for angle in (u,v) for op in ("COSINE","SINE"))
    temper = g.periodic(ring,1.58,2.56,1.17,2.4,"Coarse annealed grain")
    runners = g.periodic(ring,4.2,0.39,7.23,1.8,"Soft lengthwise roller passes")
    brushed = g.periodic(ring,13.7,0.31,17.41,1.65,"Fine straight belt grinding")
    scuff_mask = g.periodic(ring,3.8,2.01,-4.73,2.1,"Sparse wheel-polished areas")
    grit = g.periodic(ring,24.3,17.8,8.04,0.7,"Dust-sized oxide stipple")
    oxides = g.product(g.transfer(scuff_mask,0.52,0.76,"Broken temper stains"),
                       g.transfer(grit,0.45,0.77,"Oxide grains"))
    polished = g.product(g.transfer(brushed,0.57,0.82,"Shallow grinding peaks"),
                         g.transfer(scuff_mask,0.42,0.73,"Uneven burnish mask"))
    pigment = g.sum(0.555,g.signed(temper,.285),g.signed(runners,.20),
                    g.signed(brushed,.124),g.signed(grit,.031),
                    g.product(polished,.057),g.product(oxides,-.062))
    height = g.sum(0.50,g.signed(temper,.087),g.signed(runners,.151),
                   g.signed(brushed,.252),g.signed(grit,.019),
                   g.product(polished,.044),g.product(oxides,-.026))
    if main_track:
        # Primary route: visibly broad temper patches and elongated worn
        # roller lobes under nearly-flat fine grind. No artificial warnings.
        roller = g.periodic(ring,2.38,0.38,11.06,1.8,"Main deck / long flattened roller passes")
        quench = g.periodic(ring,1.19,1.79,-7.77,2.0,"Main deck / broad quench oxide")
        irregular = g.periodic(ring,4.59,1.11,4.24,2.3,"Main deck / interrupted abrasion")
        worn = g.product(g.transfer(irregular,0.41,0.71,"Broken polish"),
                         g.transfer(runners,0.43,0.72,"Wear from grinding direction"))
        scale = g.product(g.transfer(quench,0.48,0.73,"Retained oxide"),
                          g.transfer(temper,0.32,0.71,"Mottled heat exposure"))
        pigment = g.sum(0.55,g.signed(roller,.39),g.signed(quench,.55),
                        g.signed(temper,.09),g.signed(brushed,.09),
                        g.product(worn,.16),g.product(scale,-.19))
        height = g.sum(0.5,g.signed(roller,.135),g.signed(quench,.10),
                       g.signed(brushed,.235),g.product(worn,.05),g.signed(grit,.010))
    pack = g.node("ShaderNodeCombineColor","Bake independent pigment and height")
    pack.mode = "RGB"
    g.assign(pack.inputs["Red"],pigment)
    g.assign(pack.inputs["Green"],height)
    emitter = g.node("ShaderNodeEmission","Unlit linear material data")
    g.assign(emitter.inputs["Color"], pack.outputs[0])
    output = g.node("ShaderNodeOutputMaterial","Return data rather than scene lighting")
    g.assign(output.inputs["Surface"],emitter.outputs[0])

    img = bpy.data.images.new("Linear pigment+height (Cycles bake)", SIZE, SIZE,
                              alpha=True,float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    target = g.node("ShaderNodeTexImage","Active float bake buffer")
    target.image = img
    g.nodes.active = target
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.cycles.seed = 318927
    scene.render.bake.margin = 0
    bpy.ops.object.bake(type="EMIT", use_clear=True)
    raw = np.empty(SIZE*SIZE*4,dtype=np.float32)
    img.pixels.foreach_get(raw)
    # Blender pixels start at the bottom, but Godot's source texture
    # UV convention is shared with the existing packed race textures.
    baked = raw.reshape(SIZE,SIZE,4)[::-1]
    assert np.isfinite(baked).all() and np.min(baked[:,:,3]) > .99
    assert np.min(np.std(baked[:,:,:2],axis=(0,1)))>.018
    return baked[:,:,0],baked[:,:,1]


def filtered(data):
    # Axially wrapped [1,2,1] eliminates single-texel aliasing without
    # adding discontinuities or blurring the actual longitudinal grind.
    return (np.roll(data,1,0)+2.0*data+np.roll(data,-1,0))*0.25


def pack_pigment_and_normal(pigment, height, main_track=False):
    pigment = np.clip(.566+(pigment-pigment.mean())*(.085 if main_track else .061)/pigment.std(),.32 if main_track else .35,.81 if main_track else .76)
    height = filtered(height)
    dx = (np.roll(height,-1,1)-np.roll(height,1,1))*0.5
    dy = (np.roll(height,-1,0)-np.roll(height,1,0))*0.5
    nx = np.clip(-dx*.113/max(dx.std(),1e-5),-.40,.40)
    ny = np.clip(-dy*.036/max(dy.std(),1e-5),-.15,.15)
    scale = 1.0/np.sqrt(1.0+nx*nx+ny*ny)
    channels = np.stack((pigment,.5+.5*nx*scale,.5+.5*ny*scale),axis=-1)
    return np.uint8(np.round(channels*255.0))


def write_linear_png(path, rgb):
    def chunk(name, data):
        return (struct.pack(">I",len(data))+name+data+
                struct.pack(">I",zlib.crc32(name+data)))
    # Linear packed data: no sRGB, gAMA, ICC profile or display transform.
    # Row-wise bytewise adaptive filtering is fully lossless.
    oscan = []
    previous = np.zeros(SIZE*3,dtype=np.int16)
    for row in rgb.reshape(SIZE,-1).astype(np.int16):
        left = np.pad(row[:-3],(3,0))
        options = [row,row-left,row-previous,row-((left+previous)//2)]
        weights = [np.abs((x+128)%256-128).sum() for x in options]
        i = int(np.argmin(weights))
        oscan.append(bytes([i])+(options[i]%256).astype(np.uint8).tobytes())
        previous = row
    header = struct.pack(">IIBBBBB",SIZE,SIZE,8,2,0,0,0)
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)
        +chunk(b"IDAT",zlib.compress(b"".join(oscan),9))+chunk(b"IEND",b""))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    main_track = "--main-track" in args
    paths = [arg for arg in args if arg != "--main-track"]
    if len(paths) > 1:
        raise SystemExit("Pass one output path and optional --main-track")
    default_name = "forge_main_deck_baked.png" if main_track else "forge_deck_baked.png"
    default = Path(__file__).resolve().parents[2]/"assets/textures"/default_name
    if main_track:
        # One inexpensive dedicated RGB swatch. The original 512px bridge
        # texture and workflow are unchanged.
        SIZE = 256
    output = Path(paths[0]).resolve() if paths else default
    rgb = pack_pigment_and_normal(*bake_professional_inputs(main_track),main_track=main_track)
    stats = rgb.astype(np.float32)/255
    assert .50<stats[:,:,0].mean()<.62
    assert np.all(np.abs(stats[:,:,1:].mean(axis=(0,1))-.5)<.004)
    write_linear_png(output,rgb)
    print("FORGE_DECK_CYCLES_BAKE_PASS",tuple(rgb.shape),output.stat().st_size,
          "mean",stats.mean(axis=(0,1)),"stddev",stats.std(axis=(0,1)))
