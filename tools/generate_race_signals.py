#!/usr/bin/env python3
"""Original menu/start/result motifs and pursuit wind. Requires NumPy and FFmpeg."""
from pathlib import Path
import subprocess
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/audio/sfx"
RATE = 32000
TWO_PI = 2*np.pi
RNG = np.random.default_rng(126417)

def hz(note):
    return 440*2**((note-69)/12)

def bell(note, seconds, decay, brightness=1.0, struck=True):
    t = np.arange(round(seconds*RATE))/RATE
    phase = TWO_PI*hz(note)*t
    core = np.sin(phase + .34*np.exp(-18*t)*np.sin(2.01*phase))
    brass = .30*np.sin(2.005*phase)*np.exp(-7*t)
    glass = .16*np.sin(3.013*phase)*np.exp(-16*t)
    body = (core+brightness*(brass+glass))*np.exp(-decay*t)
    if struck:
        body += .07*RNG.normal(size=len(t))*np.exp(-145*t)
    return body*(1-np.exp(-420*t))*np.minimum(1, (seconds-t)/.018)

def phrase(seconds, notes):
    x = np.zeros(round(seconds*RATE))
    for start,note,gain,decay,tone in notes:
        at = round(start*RATE)
        length = seconds-start
        a = bell(note,length,decay,tone)
        x[at:at+len(a)] += gain*a[:len(x)-at]
    return x

def soften(x, peak):
    return x*(10**(peak/20)/max(np.max(np.abs(x)),1e-8))

def write(name,x):
    data = np.round(x*32767).astype('<i2').tobytes()
    target = OUT / (name+'.ogg')
    subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-f","s16le","-ar",str(RATE),
        "-ac","1","-i","pipe:0","-c:a","libvorbis","-q:a","4",
        "-fflags","+bitexact",str(target)],input=data,check=True)
    # Ogg's serial does not affect decoded audio; canonicalize it and checksums for byte-identical builds.
    b = bytearray(target.read_bytes())
    table = []
    for value in range(256):
        crc = value << 24
        for _ in range(8):
            crc = ((crc << 1) ^ (0x04C11DB7 if crc & 0x80000000 else 0)) & 0xffffffff
        table.append(crc)
    start = 0
    while start < len(b):
        assert b[start:start+4] == b'OggS'
        head = start+27+b[start+26]
        end = head+sum(b[start+27:head])
        b[start+14:start+18] = (0x4d525332).to_bytes(4,'little')
        b[start+22:start+26] = bytes(4)
        crc = 0
        for v in b[start:end]:
            crc = ((crc << 8) & 0xffffffff) ^ table[(crc >> 24) ^ v]
        b[start+22:start+26] = crc.to_bytes(4,'little')
        start = end
    target.write_bytes(b)

# Same four-note family: restrained navigation, focused countdown, clear launch,
# and a full harmonic payoff for a true podium. No victory chord for DNF.
write("ui_click",soften(phrase(.13,[(0,73,.8,52,.65),(.014,60,.32,46,.24)]),-17))
write("ui_select",soften(phrase(.22,[(0,69,1,29,.58),(.045,76,.58,20,.62)]),-13))
write("count",soften(phrase(.21,[(0,69,1,25,.75),(0,57,.22,31,.32)]),-11))
write("start",soften(phrase(.49,[(0,69,.62,22,.55),(.072,73,.82,13,.80),
    (.147,76,.90,10,.88),(.155,57,.24,10,.21),(.217,81,.45,10,.69)]),-8.5))
write("finish",soften(phrase(.53,[(0,76,1,14,.62),(.075,73,.54,10,.48),
    (.153,69,.68,9,.42),(.153,57,.22,12,.20)]),-11))
write("fanfare",soften(phrase(1.94,[(0,57,.36,7,.2),(0,69,.90,10,.54),
    (.145,73,.85,9,.60),(.284,76,.86,8,.70),(.465,81,1,5.3,.77),
    (.466,64,.55,5.4,.22),(.528,73,.52,5.2,.40),(.599,76,.50,5.0,.37),
    (.723,85,.36,4.7,.55),(.82,81,.21,5.0,.37),(.87,57,.28,4.7,.26)]),-6.5))
# Circularly filtered noise, no copied tail or bass modulation discontinuity.
n = round(RATE*5.6)
f = np.fft.rfftfreq(n,1/RATE)
cloud = np.fft.rfft(RNG.normal(size=n))
flow = np.fft.irfft(cloud*(1-np.exp(-(f/180)**2))*np.exp(-(f/1900)**1.4)/
    np.sqrt(1+(f/740)**2),n=n)
outer = np.fft.irfft(cloud*np.exp(-((f-1900)/680)**2),n=n)
t = np.arange(n)/n
air = flow*(.74+.12*np.sin(TWO_PI*5*t)+.06*np.cos(TWO_PI*9*t))+.15*outer
# Keep broadband RMS modest; the in-game speed envelope drives the apparent force.
air *= 10**(-32/20)/np.sqrt(np.mean(air**2))
write("airrush",air)

def grains(seconds, seed):
    rng = np.random.default_rng(seed)
    n = round(seconds*RATE)
    return rng, np.fft.rfft(rng.normal(size=n)), np.fft.rfftfreq(n,1/RATE)

def band(spec, f, center, width, n):
    return np.fft.irfft(spec*np.exp(-.5*((f-center)/width)**2),n=n)

for i,(name,weight,top,mode) in enumerate((
        ("timber",310,1120,176),("stone",510,1580,246),("alloy",284,1800,370))):
    rng, spec, f = grains(3.0,720+i)
    n = RATE*3
    t = np.arange(n)/RATE
    rumble = band(spec,f,weight,190,n)
    grains_hi = band(spec,f,top,400,n)
    # Independent textures: resonant timber chatter, granular polished
    # stone and a finer, stronger metal overtone on the Forge main deck.
    envelope = .78+.11*np.sin(TWO_PI*(9+2*i)*t)+.07*np.cos(TWO_PI*(17-2*i)*t)
    ringing = band(spec,f,mode,28,n)
    ground = envelope*(rumble+.35*grains_hi+.35*ringing)
    ground *= 10**(-32/20)/np.sqrt(np.mean(ground**2))
    write("road_"+name+"_roll",ground)

for i,(name,fund,rate) in enumerate((("clockwork",93,4),("shutter",166,3.5),("piston",68,2.5))):
    rng, spec, f = grains(2.0,918+i)
    n = RATE*2
    t = np.arange(n)/RATE
    motor = .66*np.sin(TWO_PI*fund*t)+.26*np.sin(TWO_PI*(fund*2)*t)+.12*np.sin(TWO_PI*(fund*4)*t)
    grit = band(spec,f,[710,1260,610][i],[230,490,300][i],n)
    pulse = np.maximum(0,np.cos(TWO_PI*rate*t))**(10+2*i)
    signal = motor*(.28+(.29+.06*i)*pulse)+grit*(.10+.18*pulse)
    signal *= 10**(-33/20)/np.sqrt(np.mean(signal**2))
    write("motor_"+name,signal)
