#!/usr/bin/env python3
"""Deterministic original oak albedo/normal maps.
Requires numpy and Pillow. Never downloads copyrighted media.
Soundtrack and loop audio live in tools/generate_soundtracks.py.
"""
from pathlib import Path
import tempfile, wave, subprocess
import numpy as np
from PIL import Image
import imageio_ffmpeg

ROOT=Path(__file__).resolve().parents[1]
TEX=ROOT/"assets/textures"
MUSIC=ROOT/"assets/audio/music"
TEX.mkdir(parents=True,exist_ok=True)
MUSIC.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(35731)

# Repeatable longitudinal grain with irregular concentric growth rings,
# tiny pores, knots and soft fiber dispersion.
w,h=512,1024
X,Y=np.meshgrid(np.linspace(0,1,w,endpoint=False),np.linspace(0,1,h,endpoint=False))
turb=np.zeros((h,w),np.float32)
for amp, sx,sy in [(0.030,9,3),(0.015,26,5),(0.007,72,11),(0.004,175,15)]:
    ph=float(rng.uniform(-3,3))
    turb += amp*np.sin(X*sx+np.sin(Y*sy+ph)*2.1+ph)
wood_ring=X*31 + turb*20 + 0.8*np.sin(Y*2.8+X*9)
v=np.sin(wood_ring)+0.28*np.sin(wood_ring*2.35)+0.14*np.sin(wood_ring*5.4)
for cx,cy,rx,ry in [(0.29,0.21,0.065,0.12),(0.73,0.77,0.043,0.065)]:
    radial=np.sqrt(((X-cx)/rx)**2+((Y-cy)/ry)**2)
    mod=np.exp(-radial**2*0.7)
    v+=mod*np.sin(radial*8.7)*0.34
grain_noise=rng.normal(0,0.032,(h,w))
tiny_pores=np.abs(np.sin(X*1570 + np.sin(Y*12)*8))*0.022
value=np.clip(0.79 + v*0.086 + grain_noise + tiny_pores,0,1)
base=np.array([226,171,111],np.float32)
rgb=np.clip(base[None,None,:]*value[:,:,None],0,255).astype(np.uint8)
Image.fromarray(rgb,"RGB").save(TEX/"oak_albedo.png",optimize=True)
# Fine normal map: 2D gradients of real generated growth-ring height.
gy,gx=np.gradient(value)
normal=np.stack((-gx*2.4,-gy*1.25,np.ones_like(gx)),axis=2)
normal/=np.linalg.norm(normal,axis=2,keepdims=True)
normal_rgb=np.clip((normal*0.5+0.5)*255,0,255).astype(np.uint8)
Image.fromarray(normal_rgb,"RGB").save(TEX/"oak_normal.png",optimize=True)


# The procedural soundtrack, loop beds and tonal cues now live in
# tools/generate_soundtracks.py so every loop shares one mastering chain
# (EBU R128 calibrated, circular seamless loops, soft limiter under -1 dBFS).
print("Generated original procedural PBR-albedo maps (oak_albedo, oak_normal)")
