"""Bake the Switchback main road's polish, frost and microcrystalline relief.

Blender 4.3 / Cycles (CPU), authored procedural nodes; no external textures.
blender -b -t 4 --python-exit-code 1 \
    --python tools/blender/bake_glacier_deck.py -- assets/textures/glacier_deck_baked.png

The emission bake stores pigment and material height. Wrapped finite
differences from the same height produce the two tangent coordinates in GB.
RGB PNG is intentionally neither sRGB-tagged nor RGBA (shader reads it as data).
"""
import argparse
import math
from pathlib import Path
import struct
import sys
import zlib

import bpy
import numpy as np


SIZE = 512


class Nodes:
    """Small expression builder for an actual Cycles-baked material."""
    def __init__(self, tree):
        self.tree = tree
        self.n = tree.nodes
        self.join = tree.links.new

    def assign(self, socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.join(value, socket)
        else:
            socket.default_value = value

    def op(self, kind, a, b=None):
        n = self.n.new("ShaderNodeMath")
        n.operation = kind
        self.assign(n.inputs[0], a)
        if b is not None:
            self.assign(n.inputs[1], b)
        return n.outputs[0]

    def sum(self, *terms):
        out = terms[0]
        for term in terms[1:]:
            out = self.op("ADD", out, term)
        return out

    def mul(self, a, b):
        return self.op("MULTIPLY", a, b)

    def smooth(self, value, low, high, from_value=0.0, to_value=1.0):
        n = self.n.new("ShaderNodeMapRange")
        n.interpolation_type = "SMOOTHSTEP"
        n.clamp = True
        for key, v in [("Value", value), ("From Min", low), ("From Max", high),
                       ("To Min", from_value), ("To Max", to_value)]:
            self.assign(n.inputs[key], v)
        return n.outputs["Result"]

    def xyz(self, x, y, z):
        n = self.n.new("ShaderNodeCombineXYZ")
        for k, v in zip("XYZ", (x, y, z), strict=True):
            self.assign(n.inputs[k], v)
        return n.outputs["Vector"]

    def noise(self, coord, w, scale, detail, roughness, distortion=0.0):
        n = self.n.new("ShaderNodeTexNoise")
        n.noise_dimensions = "4D"
        for k, v in [("Vector", coord), ("W", w), ("Scale", scale), ("Detail", detail),
                     ("Roughness", roughness), ("Distortion", distortion)]:
            self.assign(n.inputs[k], v)
        return n.outputs["Fac"]

    def cells(self, coord, w):
        n = self.n.new("ShaderNodeTexVoronoi")
        n.voronoi_dimensions = "4D"
        n.feature = "DISTANCE_TO_EDGE"
        for k, v in [("Vector", coord), ("W", w), ("Scale", 8.6), ("Randomness", 0.91)]:
            self.assign(n.inputs[k], v)
        return n.outputs["Distance"]


def bake_seed_material():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 2
    scene.render.bake.margin = 0

    bpy.ops.mesh.primitive_plane_add(size=2)
    tile = bpy.context.object
    tile.name = "UV fixture for periodic Switchback coating"
    material = bpy.data.materials.new("Switchback glacier - toroidal frost master")
    material.use_nodes = True
    tile.data.materials.append(material)

    g = Nodes(material.node_tree)
    g.n.clear()
    uv = g.n.new("ShaderNodeTexCoord")
    separate = g.n.new("ShaderNodeSeparateXYZ")
    g.join(uv.outputs["UV"], separate.inputs[0])
    u = separate.outputs["X"]
    v = separate.outputs["Y"]
    a = g.mul(u, math.tau)
    b = g.mul(v, math.tau)
    # A two-torus in 4D gives exact modulo-1 continuity at both repeats.
    # No edge duplication, painted padding or post-hoc crossfade.
    torus = g.xyz(g.sum(g.op("COSINE", a), 1.37), g.sum(g.op("SINE", a), -0.51),
                  g.sum(g.op("COSINE", b), 2.42))
    w = g.sum(g.op("SINE", b), 0.33)
    cloud = g.noise(torus, w, 1.7, 2.3, 0.52, 0.22)
    mist = g.noise(torus, w, 4.6, 2.0, 0.55)
    grain = g.noise(torus, w, 15.7, 1.1, 0.62)
    powder = g.noise(torus, w, 34.0, 0.60, 0.52)
    abrasions = g.noise(torus, w, 7.9, 1.5, 0.61)

    polish_wave = g.op("COSINE", g.sum(g.mul(a, 5.0),
                     g.mul(g.op("SINE", b), 0.39), g.mul(mist, 1.45)))
    polish = g.smooth(polish_wave, -0.38, 0.91)
    matte = g.op("SUBTRACT", 1.0, g.mul(polish, 0.88))
    facet = g.smooth(g.cells(torus, w), 0.025, 0.148, 1.0, 0.0)
    frost = g.mul(g.mul(facet, matte), g.smooth(mist, 0.27, 0.70, 0.18, 1.0))
    flakes = g.mul(g.smooth(powder, 0.66, 0.79), g.mul(
        g.smooth(mist, 0.37, 0.68, 0.16, 1.0), matte))

    # Thin interrupted strokes follow the roller direction. Avoid bright
    # directional symbols and low-frequency fissures that look like hazards.
    scratch_wave = g.op("COSINE", g.sum(g.mul(a, 39.0), g.mul(b, 3.0),
                      g.mul(mist, 2.9), g.mul(g.op("SINE", b), 1.0)))
    scratch = g.mul(g.smooth(scratch_wave, 0.87, 0.998),
                   g.smooth(abrasions, 0.52, 0.77))

    pigment = g.sum(0.451, g.mul(cloud, 0.150), g.mul(mist, 0.058),
                    g.mul(grain, 0.041), g.mul(polish, 0.061),
                    g.mul(frost, 0.115), g.mul(flakes, 0.29),
                    g.mul(scratch, -0.022))
    height = g.sum(0.336, g.mul(cloud, 0.065), g.mul(mist, 0.034),
                   g.mul(polish, -0.020), g.mul(frost, 0.12),
                   g.mul(flakes, 0.055), g.mul(grain, 0.044),
                   g.mul(scratch, -0.033))

    color = g.n.new("ShaderNodeCombineColor")
    for slot, term in enumerate((pigment, height, frost)):
        g.assign(color.inputs[slot], term)
    emission = g.n.new("ShaderNodeEmission")
    sink = g.n.new("ShaderNodeOutputMaterial")
    g.join(color.outputs[0], emission.inputs[0])
    g.join(emission.outputs[0], sink.inputs["Surface"])

    # Do NOT connect this target to the shader graph. It is the active bake
    # destination and both authored channels remain linear float here.
    image = bpy.data.images.new("Switchback Cycles 512 emission bake", SIZE, SIZE,
                                alpha=False, float_buffer=True, is_data=True)
    target = g.n.new("ShaderNodeTexImage")
    target.image = image
    g.n.active = target
    bpy.ops.object.bake(type="EMIT")
    pixels = np.empty(SIZE*SIZE*4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    rgba = pixels.reshape(SIZE, SIZE, 4)[::-1].copy()
    assert np.isfinite(rgba).all() and np.std(rgba[:, :, 0]) > 0.018
    return rgba[:, :, 0], rgba[:, :, 1]


def wrap_blur(a):
    for axis in (0, 1):
        a = (np.roll(a, -1, axis)+2*a+np.roll(a, 1, axis))*0.25
    return a


def pack(pigment, height):
    # Keep useful near-camera color contrast and a neutral distance mip.
    pigment = np.clip(0.562+(pigment-np.mean(pigment))*
                      (0.071/np.std(pigment)), 0.365, 0.825)
    height = wrap_blur(height)
    dx = (np.roll(height, -1, axis=1)-np.roll(height, 1, axis=1))*0.5
    dy = (np.roll(height, -1, axis=0)-np.roll(height, 1, axis=0))*0.5
    length = np.hypot(dx, dy)
    assert np.percentile(length, 94.0)>0.001
    gain = 0.302/np.percentile(length, 94.0)
    # Limit isolated steep crystal faces. Most slopes remain well below
    # this before Godot's quality fade and NormalMapDepth are applied.
    weight = gain/(np.sqrt(1.0+(length*gain/0.55)**2))
    nx, ny = -dx*weight, -dy*weight
    normals = np.sqrt(1.0+nx**2+ny**2)
    return np.uint8(np.round(255.0*np.stack(
        (pigment, 0.5+0.5*nx/normals, 0.5+0.5*ny/normals), axis=2)))


def chunk(tag, data):
    return struct.pack(">I", len(data))+tag+data+struct.pack(">I", zlib.crc32(tag+data)&0xffffffff)


def write_linear_png(path, rgb):
    # PNG with only IHDR, IDAT and IEND. No view transform, profile, gamma
    # metadata or alpha. Standard-library writer avoids optional pip deps.
    prev = np.zeros_like(rgb[0], dtype=np.int16)
    rows = []
    for row in rgb:
        v = row.astype(np.int16)
        l = np.concatenate((np.zeros((1, 3), dtype=np.int16), v[:-1]), axis=0)
        tl = np.concatenate((np.zeros((1, 3), dtype=np.int16), prev[:-1]), axis=0)
        pred = l+prev-tl
        left_d, up_d, upperleft_d = abs(pred-l), abs(pred-prev), abs(pred-tl)
        paeth = np.where((left_d<=up_d)&(left_d<=upperleft_d), l,
                         np.where(up_d<=upperleft_d, prev, tl))
        gradients = [v, v-l, v-prev, v-(l+prev)//2, v-paeth]
        best = min(range(5), key=lambda k: np.abs((gradients[k]+128)%256-128).sum())
        rows.append(bytes([best])+gradients[best].astype(np.uint8).tobytes())
        prev = v
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR", header)+
                     chunk(b"IDAT", zlib.compress(b"".join(rows), 9))+chunk(b"IEND", b""))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default = Path(__file__).resolve().parents[2]/"assets"/"textures"/"glacier_deck_baked.png"
    parser.add_argument("destination", type=Path, default=default, nargs="?")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    result = pack(*bake_seed_material())
    write_linear_png(args.destination, result)
    print("GLACIER_CYCLES_BAKE_PASS", args.destination, result.shape,
          np.round(np.mean(result, axis=(0, 1))/255.0, 4), args.destination.stat().st_size)


if __name__ == "__main__":
    main()
