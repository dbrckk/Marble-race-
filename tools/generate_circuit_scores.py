#!/usr/bin/env python3
"""Original Marble Race circuit scores. No sampled instruments or third-party loops.

    python3 tools/generate_circuit_scores.py [destination]

Requires NumPy. Three ring-buffer compositions, exact 12 bars at 112 BPM,
mono 16-bit 22,050 Hz. Preserve the adaptive percussion's bar alignment.
"""
import argparse
from pathlib import Path
import wave
import numpy as np

SR, BPM, BARS = 22050, 112, 12
BEAT = 60.0 / BPM
N = round(SR * BEAT * 4 * BARS)
TAU = np.pi * 2.0

# Bar harmony is spelled as bass plus three/two independently voiced tones.
# The roads share tempo, not instrumentation, harmony or lead motif.
WOOD = [
    (43,55,59,62),(47,55,59,62),(45,57,60,64),(50,54,60,62),
    (43,55,59,62),(48,55,60,64),(45,55,60,64),(50,54,60,64),
    (40,55,59,64),(48,55,60,64),(45,55,60,64),(50,54,60,62)]
ICE = [
    (42,54,57,61),(38,54,57,64),(45,57,59,64),(40,54,59,63),
    (42,54,57,61),(38,54,57,64),(47,54,57,62),(40,56,59,63),
    (38,54,57,64),(45,56,59,64),(47,54,57,61),(40,54,59,63)]
FORGE = [
    (38,50,53,57),(38,50,53,58),(34,46,50,53),(36,48,52,55),
    (38,50,53,55),(38,50,53,58),(41,48,53,57),(36,48,52,55),
    (34,46,50,53),(36,48,52,55),(38,50,53,57),(33,45,49,55)]

# Handwritten phrases: (beat in bar, MIDI note, note length in beats).
WOOD_LEAD = [
    [(0,67,.53),(.75,71,.52),(1.5,74,.68),(2.65,71,.45)],
    [(.15,69,.65),(1.1,74,.72),(2.65,72,.80)],
    [(0,69,.42),(.65,72,.58),(1.56,76,.62),(2.65,74,.69)],
    [(.13,72,.51),(1.23,69,.43),(2.02,66,.66),(3.38,67,.50)],
    [(0,67,.60),(.75,71,.48),(1.5,74,.68),(2.78,79,.78)],
    [(0,76,.69),(1.08,72,.52),(2.25,74,.55),(3.01,76,.55)],
    [(0,76,.63),(.82,72,.55),(1.60,69,.70),(2.75,67,.60)],
    [(.3,66,.59),(1.18,69,.51),(2.29,72,.80),(3.40,74,.54)],
    [(0,76,.80),(1.18,79,.82),(2.50,83,.52),(3.32,79,.46)],
    [(0,76,.61),(.96,72,.50),(1.7,79,1.0),(3.1,76,.55)],
    [(0,74,.50),(.72,72,.55),(1.55,69,.55),(2.82,67,.57)],
    [(0,66,.69),(1.22,69,.56),(2.02,74,.81),(3.08,72,.44),(3.67,66,.44)]]
ICE_LEAD = [
    [(.50,73,1.10),(2.0,76,1.55)],[(.75,74,1.25),(2.85,69,1.20)],
    [(.50,71,1.22),(2.25,76,1.50)],[(.58,75,1.25),(2.84,73,1.15)],
    [(.52,73,1.10),(2.03,76,1.35)],[(.44,78,1.25),(2.75,74,1.00)],
    [(.55,74,1.08),(2.1,69,1.45)],[(.65,71,1.25),(2.65,75,1.20)],
    [(0,78,1.25),(2.45,81,1.0)],[(.48,80,1.10),(2.08,76,1.44)],
    [(.45,74,1.25),(2.54,73,1.27)],[(.65,71,1.15),(2.2,75,1.18),(3.5,73,.65)]]
FORGE_LEAD = [
    [(0,62,.63),(.74,65,.66),(2.01,60,.55),(2.77,62,.62)],
    [(.22,62,.42),(1.00,67,.56),(1.75,65,.50),(3,62,.55)],
    [(0,58,.68),(1.18,65,.44),(1.9,62,.60),(3.18,65,.56)],
    [(.36,60,.48),(1.75,64,.55),(2.81,67,.48),(3.44,60,.45)],
    [(0,62,.53),(.75,65,.54),(1.54,67,.60),(2.80,72,.52)],
    [(.2,70,.46),(.94,67,.60),(1.72,65,.40),(2.66,62,.63)],
    [(0,65,.60),(1.0,72,.64),(1.9,69,.56),(3.15,65,.52)],
    [(0,64,.62),(.81,67,.51),(1.82,72,.61),(3.14,64,.45)],
    [(.22,65,.47),(1.02,70,.58),(1.8,74,.50),(3.07,70,.53)],
    [(0,67,.53),(.77,72,.52),(1.67,76,.67),(2.89,67,.48)],
    [(.0,65,.54),(.75,67,.63),(1.68,65,.59),(3,62,.63)],
    [(.10,61,.64),(1.13,64,.58),(2.04,69,.71),(3.41,61,.45)]]

def freq(midi):
    return 440.0 * 2.0**((midi-69)/12)

def envelope(t, rise, release, exponent=1.0):
    u = np.maximum(0.0, t[-1]-t)
    return (np.clip(t/rise,0,1)*np.clip(u/release,0,1))**exponent

def voice(name, pitch, length, rng):
    n = max(4, round(length*BEAT*SR))
    t = np.arange(n)/SR
    p = TAU*freq(pitch)*t
    if name == "marimba":
        v=(np.sin(p)*np.exp(-2.35*t)+.21*np.sin(p*4.01)*np.exp(-11.0*t)
           +.10*np.sin(p*9.98)*np.exp(-28*t)
           +.04*rng.normal(size=n)*np.exp(-115*t))
        return v*envelope(t,.006,.12)
    if name == "woodstring":
        v=np.sin(p+.13*np.sin(2*p))+.18*np.sin(2.01*p)+.09*np.sin(3.00*p)
        v += .054*rng.normal(size=n)*np.exp(-130*t)
        return v*np.exp(-4.9*t)*envelope(t,.005,.090)
    if name == "felt":
        v=.85*np.sin(p)+.21*np.sin(p*2.00)+.09*np.sin(p*2.997+.35)
        return v*np.exp(-2.25*t)*envelope(t,.009,.13)
    if name == "bow":
        v=.70*np.sin(p)+.22*np.sin(p*1.003+np.sin(17*t)*.13)+.18*np.sin(2*p)
        return v*envelope(t,.21,.33,1.6)
    if name == "crystal":
        v=(np.sin(p)*np.exp(-1.85*t)+.25*np.sin(p*2.751)*np.exp(-4.2*t)
            +.13*np.sin(p*3.969+.23)*np.exp(-7.3*t))
        return v*envelope(t,.013,.21)
    if name == "orbit":
        v=.62*np.sin(p)+.31*np.sin(p*1.005+1.12)+.14*np.sin(2.0*p+.21*np.sin(16*t))
        return v*envelope(t,.19,.28,1.35)
    if name == "reed":
        a=(np.sin(p+.29*np.sin(p*2)*np.exp(-5.4*t))
            +.21*np.sin(p*2.004)+.12*np.sin(p*3.003)+.06*np.sin(p*5.01))
        return np.tanh(1.16*a)*np.exp(-1.88*t)*envelope(t,.009,.10)
    if name == "iron":
        a=np.sin(p)+.38*np.sin(p*3.13)*np.exp(-13*t)+.15*np.sin(p*5.18)*np.exp(-20*t)
        return a*np.exp(-4.0*t)*envelope(t,.003,.075)
    if name == "drum":
        x=rng.normal(size=n)
        x=np.convolve(x,np.hanning(12)/np.hanning(12).sum(),"same")
        a=.70*np.sin(TAU*(freq(pitch)*t+2.7*(1-np.exp(-19*t))))+.3*x
        return a*np.exp(-19*t)*envelope(t,.004,.06)
    raise ValueError(name)

def add(buf, at, instrument, pitch, length, gain, rng):
    wave=voice(instrument,pitch,length,rng)*gain
    first=round(at*BEAT*SR)%N
    hair=min(N-first,len(wave))
    buf[first:first+hair]+=wave[:hair]
    if hair<len(wave):
        buf[:len(wave)-hair]+=wave[hair:]

def wood(rng):
    bed=np.zeros(N);lead=np.zeros(N)
    for i,(r,a,b,c) in enumerate(WOOD):
        at=i*4
        for beat, note, gain in [(0,r,.96),(1.5,r+12,.58),(2.25,r,.81),(3.3,r+7,.48)]:
            add(bed,at+beat,"felt",note,.92,gain*.095,rng)
        for k, beat in enumerate([.48,1.22,1.98,2.52,3.04,3.57]):
            notes=[b,c,a,c,b,a]
            add(bed,at+beat,"woodstring",notes[k],.60,.044 if k%2 else .038,rng)
        if i in (0,2,4,6,8,9,10):
            for note in (a,b,c):
                add(bed,at+.08,"bow",note,3.81,.016,rng)
        if i in (3,7,11):
            add(bed,at+2.72,"woodstring",a+12,.74,.055,rng)
        for beat,note,hold in WOOD_LEAD[i]:
            add(lead,at+beat,"marimba",note,hold+.20,.125 if beat<1.6 else .113,rng)
    return bed,lead

def ice(rng):
    bed=np.zeros(N);lead=np.zeros(N)
    arps=[0,2,1,3,2,0,3]
    for i,(r,a,b,c) in enumerate(ICE):
        at=i*4
        for j,note in enumerate([r,a,b,c]):
            add(bed,at+.11*j,"orbit",note,4.0,.085 if j==0 else .024,rng)
        add(bed,at+2.55,"felt",r+12,1.21,.046,rng)
        notes=[a,b,c,c+12] if i in (4,5,8,9) else [a,b,c,b+12]
        for j,beat in enumerate([.13,.77,1.40,2.12,2.81,3.25,3.68]):
            add(bed,at+beat,"crystal",notes[arps[j]],.67,.031 if j not in (2,4) else .043,rng)
        for j,(beat,note,hold) in enumerate(ICE_LEAD[i]):
            add(lead,at+beat,"crystal",note,hold+.25,.13 if j==0 else .116,rng)
        if i in (3,7,11):
            add(lead,at+3.26,"orbit",c+12,1.55,.025,rng)
    return bed,lead

def forge(rng):
    bed=np.zeros(N);lead=np.zeros(N)
    for i,(r,a,b,c) in enumerate(FORGE):
        at=i*4
        root_beats=[(0,r,.66),(.74,r,.59),(1.51,r+12,.51),(2.24,r,.65),(3.05,r+7,.55)]
        for beat,note,hold in root_beats:
            add(bed,at+beat,"reed",note,hold,.094 if beat<2 else .071,rng)
        for j,beat in enumerate([.54,1.23,2.55,3.46]):
            add(bed,at+beat,"iron",[a,b,c,b][j],.48,.052 if j%2 else .063,rng)
        for beat in [0.0,2.0,3.28] if i%2==0 else [0.0,1.48,2.72]:
            add(bed,at+beat,"drum",35,.34,.037 if beat else .055,rng)
        if i in (1,5,8,9,11):
            add(bed,at+.12,"bow",b,3.55,.026,rng)
        for beat,note,hold in FORGE_LEAD[i]:
            add(lead,at+beat,"reed",note,hold+.14,.119 if beat<2 else .103,rng)
            if i>=8:
                add(lead,at+beat+.012,"iron",note+12,hold,.022,rng)
    return bed,lead

def master(bed, lead, wet, rms_db, wood_air=False):
    # Circular early reflections keep the musical room across the seam.
    mix=bed+lead
    for delay, gain in wet:
        mix+=np.roll(lead,round(delay*SR))*gain
    fft=np.fft.rfft(mix)
    hz=np.fft.rfftfreq(N,1.0/SR)
    # Music rather than the alerts makes room. Soft score-only carving
    # around warning fundamentals and wind; no game cue changes.
    eq=(1-np.exp(-(hz/35)**2))*(1-.18*np.exp(-((hz-1030)/500)**2))
    eq *= 1-.105*np.exp(-((hz-2600)/920)**2)
    eq *= np.exp(-.32*(hz/7000)**4)
    if wood_air:
        # Keep warmth in the low marimba body while its bright mallets
        # leave more speaker-band space for the wooden two-knock warning.
        attack_band=(1-np.exp(-(hz/425)**4))*np.exp(-(hz/2650)**4)
        eq *= 1-.34*attack_band
    mix=np.fft.irfft(fft*eq,n=N)
    target=10**(rms_db/20)
    mix*=target/max(np.std(mix),1.e-6)
    mix=np.tanh(mix*1.9)/1.9
    mix*=min(target/max(np.std(mix),1.e-6),.418/max(np.max(np.abs(mix)),1.e-6))
    # Render a tiny waveform seam ramp, not an audible fade of the bar.
    # A roll tail is already periodic; this only removes an isolated PCM step.
    seam=(mix[0]+mix[-1])*.5
    k=56
    w=(1+np.cos(np.arange(k)*np.pi/(k-1)))*.5
    mix[:k]+=(seam-mix[0])*w
    mix[-k:]+=(seam-mix[-1])*w[::-1]
    return np.round(mix*32767).astype("<i2")

def write(path, samples):
    with wave.open(str(path),"wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(samples.tobytes())

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    default=Path(__file__).resolve().parents[1]/"assets"/"audio"/"music"
    parser.add_argument("destination",type=Path,nargs="?",default=default)
    dest=parser.parse_args().destination
    dest.mkdir(parents=True,exist_ok=True)
    scores=[
        ("woodland_overture",wood,[(.079,.070),(.137,.032),(.225,.052)],-21.9),
        ("glacier_prism",ice,[(.137,.086),(.267,.124),(.404,.074),(.536,.045)],-22.0),
        ("forge_velocity",forge,[(.062,.085),(.137,.041),(.268,.046)],-21.35)]
    for index,(name,build,wet,rms) in enumerate(scores):
        samples=master(*build(np.random.default_rng(2026121701+index)),wet,rms,wood_air=index==0)
        assert len(samples)==N and samples[0]==samples[-1]
        write(dest/f"{name}.wav",samples)
        x=samples.astype(np.float64)/32768.
        print(f"{name}: {len(x)} frames, {len(x)/SR:.6f}s, "
              f"RMS {20*np.log10(np.std(x)):.2f} dBFS, peak {20*np.log10(np.max(np.abs(x))):.2f} dBFS, seamless boundary")

if __name__=="__main__":
    main()
