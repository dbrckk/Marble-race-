#!/usr/bin/env python3
"""Bake original seamless glacier and forged-alloy road tiles.

R = scalar pigment; G/B = signed tangent normal X/Y packed to [0,1].
The Godot material reconstructs Z. No online assets or licensed textures.
"""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 256
DEST = Path(__file__).resolve().parents[1] / "assets/textures"
rng = np.random.default_rng(20261216)
v, u = np.mgrid[:SIZE, :SIZE] / SIZE
tau = 2 * np.pi


def tile(name, pigment, height, strength):
    gx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    gy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    normal = np.stack((-gx * strength, -gy * strength, np.ones_like(gx)), axis=2)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    packed = np.stack((pigment, 0.5 + 0.5 * normal[:, :, 0],
                       0.5 + 0.5 * normal[:, :, 1]), axis=2)
    Image.fromarray(np.uint8(np.round(np.clip(packed, 0, 1) * 255))).save(DEST / name, optimize=True)


# An irregular mineral map with hairline pale seams. Tile distances across
# every border so a repeated texture is continuous in every direction.
points = rng.random((15, 2))
distance = np.stack([
    (np.mod(u-x+0.5, 1)-0.5)**2 + (np.mod(v-y+0.5, 1)-0.5)**2
    for x, y in points
])
nearest = np.partition(distance, 1, axis=0)[:2]
edge = np.sqrt(nearest[1]) - np.sqrt(nearest[0])
frost = np.exp(-(edge / 0.030)**2)
cloud = (np.sin(tau*(u+2*v)) + 0.5*np.cos(tau*(3*u-v)) + 0.3*np.sin(tau*(5*u+3*v)))/1.8
flake = np.sin(tau*(17*u+13*v))*np.cos(tau*(12*u-19*v))
ice_height = 0.32*cloud + 0.23*frost + 0.027*flake
tile("glacier_frost.png", 0.46 + 0.19*cloud + 0.26*frost + 0.033*flake, ice_height, 3.0)

# Dark brushed steel with longitudinal tool marks, temper bands and broad
# satin highlights instead of timber grain tinted orange.
brush = (np.sin(tau*23*u + 0.23*np.sin(tau*v))
         + 0.43*np.sin(tau*(39*u+v)) + 0.15*np.cos(tau*(62*u-v)))/1.58
bloom = 0.60*np.sin(tau*(u-v)) + 0.40*np.cos(tau*(3*u+2*v))
scratches = np.maximum(0, brush)**5 * (0.60+0.40*np.cos(tau*(2*v+u)))
alloy_height = 0.053*brush+0.036*bloom+0.018*scratches
tile("forge_brush.png", 0.51 + 0.14*bloom + 0.12*brush + 0.10*scratches, alloy_height, 1.45)
