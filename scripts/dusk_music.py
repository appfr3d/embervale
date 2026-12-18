"""Render Embervale's original Dusk arrangements. Run from the repository root."""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal as sg

rng = np.random.default_rng(532)
sr = 24000
b = 2 / 3
dur = 64 * b
x = np.zeros((round(dur * sr), 2))

def t(sec):
    return np.arange(round(sec * sr)) / sr

def filt(n, f, h='lowpass'):
    return sg.sosfilt(sg.butter(2, f, fs=sr, btype=h, output='sos'), rng.normal(size=n))

def add(at, s, pan=0):
    a = round(sr * at)
    if a >= len(x):
        return
    stereo = s[:, None] * np.sqrt([0.5 - 0.46 * pan, 0.5 + 0.46 * pan])
    n = min(len(s), len(x) - a)
    x[a:a+n] += stereo[:n]
    if n < len(s):
        x[:len(s)-n] += stereo[n:]

def env(z, a, r):
    return (1 - np.exp(-z / a)) * np.minimum(1, (z[-1] - z) / r) ** 1.3

def freq(m):
    return 440 * 2 ** ((m - 69) / 12)

def lute(i, m, v, p):
    z = t(2.65)
    w = 2 * np.pi * freq(m) * z
    y = sum((1 / h ** 1.4 * np.sin(w * h * (1 + 4.5e-05 * h * h) + 0.18 * h) * np.exp(-(1.75 + h * 0.62) * z) for h in range(1, 10)))
    y += 0.06 * filt(len(z), 4000) * np.exp(-90 * z)
    add(i * b + rng.uniform(0.01, 0.032), v * y * env(z, 0.003, 0.18), p)

def pad(i, m, v):
    z = t(b * 4 + 1.3)
    for side in [-1, 1]:
        w = 2 * np.pi * freq(m) * z * (1 + 0.0018 * side) + 0.13 * np.sin(2 * np.pi * 4.7 * z) + rng.random() * 6
        y = sum((np.sin(w * k + 0.1 * k) / k ** 1.65 for k in range(1, 6)))
        add(i * b, v * y * env(z, 0.56, 1.26) * (0.92 + 0.08 * np.sin(3 * z)), side * 0.8)

def flute(i, m, length, v=0.086):
    z = t(b * length + 0.06)
    f = freq(m) * (1 - 0.02 * np.exp(-40 * z) + 0.003 * np.sin(2 * np.pi * 5.1 * z) * np.minimum(z * 3, 1))
    w = 2 * np.pi * np.cumsum(f) / sr
    y = np.sin(w) + 0.17 * np.sin(2 * w) + 0.065 * np.sin(3 * w) + 0.038 * filt(len(z), [1000, 3400], 'bandpass')
    add(i * b, y * env(z, 0.035, 0.133) * v * (0.94 + 0.06 * np.sin(z * 5)), 0.18)
# Four beats per bar, pitches in MIDI note numbers.
chords = [[38, 45, 50, 53, 57, 64],
          [34, 41, 50, 53, 57, 62],
          [41, 48, 53, 57, 60, 65],
          [36, 43, 50, 52, 55, 62],
          [38, 45, 50, 53, 57, 64],
          [43, 50, 55, 59, 62, 65],
          [34, 41, 50, 53, 57, 62],
          [33, 40, 48, 52, 55, 60],
          [38, 45, 50, 53, 57, 62],
          [36, 43, 48, 52, 55, 60],
          [34, 41, 50, 53, 57, 62],
          [33, 40, 49, 52, 57, 61],
          [38, 45, 50, 53, 57, 62],
          [43, 50, 55, 59, 62, 65],
          [36, 43, 48, 52, 55, 60],
          [33, 40, 49, 52, 57, 61]]

melody = [(3.5, 69, 0.45),
                (4, 74, 1.4),
                (5.5, 77, 0.45),
                (6, 76, 0.82),
                (7, 74, 0.5),
                (7.5, 72, 0.4),
                (8, 69, 1.9),
                (10, 67, 0.45),
                (10.5, 69, 0.38),
                (11, 72, 0.86),
                (12, 67, 2.45),
                (15.5, 64, 0.4),
                (16, 65, 1.4),
                (17.5, 69, 0.38),
                (18, 74, 1.65),
                (20, 71, 1.3),
                (21.5, 69, 0.42),
                (22, 67, 1.5),
                (24, 65, 1.45),
                (25.5, 64, 0.35),
                (26, 62, 1.94),
                (31.5, 69, 0.4),
                (32, 74, 1.4),
                (33.5, 77, 0.38),
                (34, 76, 0.78),
                (35, 74, 0.86),
                (36, 79, 1.48),
                (37.5, 76, 0.44),
                (38, 72, 1.77),
                (40, 77, 1.48),
                (41.5, 76, 0.42),
                (42, 74, 1.66),
                (44, 69, 1.33),
                (45.5, 73, 1.75),
                (48, 74, 2.33)]

out = Path("audio")
out.mkdir(exist_ok=True)


def save(name, peak, looping=True):
    if looping:
        # Carry the decay of the last notes through the first bar.
        for channel in range(2):
            z = t(2.8)
            ir = filt(len(z), 4900) * np.exp(-2.7*z) * (z > .025)
            ir /= np.linalg.norm(ir)
            wet = sg.fftconvolve(x[:, channel], ir)
            x[:, channel] += .29 * wet[:len(x)]
            x[:len(wet)-len(x), channel] += .29 * wet[len(x):]
    else:
        x[:] *= np.minimum(1, np.arange(len(x))[::-1]/(1.7*sr))[:, None]
    pcm = (x * (peak / np.max(np.abs(x)))).astype("<f4")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le",
                    "-ar", str(sr), "-ac", "2", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "1", "-fflags", "+bitexact", str(out/(name+".ogg"))],
                   input=pcm.tobytes(), check=True)
    x.fill(0)


def drum(beat, volume):
    z = t(.95)
    skin = np.sin(2*np.pi*(65*z - 1.7*np.exp(-20*z))) * np.exp(-6*z)
    edge = .52*filt(len(z),880)*np.exp(-13*z)
    add(beat*b, (skin+edge)*env(z,.002,.25)*volume, -.18)


for name in ("menu", "day", "night", "battle", "crown", "final"):
    strong = name in ("battle", "final")
    for j, c in enumerate(chords):
        for k in (0,1,3,4):
            gain = .04 if k == 0 else .018
            pad(4*j, c[k], gain*(1.45 if strong or name == "night" else 1))
        patterns = ([0,2,4,3,1,3,5,4], [0,3,4,5,2,4,3,1], [0,2,3,4,1,5,4,3])
        for l, k in enumerate(patterns[j%3]):
            if name == "night" and l not in (0,3,6):
                continue
            if name == "day" and j%4 in (2,3) and l%2:
                continue
            if name == "battle" and l%2:
                continue
            pitch = c[k] + (12 if k >= 2 and name != "night" else 0)
            volume = .16 if l == 0 else .088 if l%2 == 0 else .055
            lute(4*j+.5*l, pitch, volume*rng.uniform(.88,1.08), -.42 if l%2==0 else .38)
        if strong or name == "crown":
            drum(4*j, .21 if strong else .13)
            if strong or j%2: drum(4*j+2,.12)
            if strong and j%2: drum(4*j+1.5,.115)
            if name == "final":
                drum(4*j+3,.13)
                drum(4*j+3.5,.095)
                for k in range(4):
                    lute(4*j+k,c[k%2],.15,0)
    for beat, pitch, length in melody:
        if name == "day" and 13 < beat < 31: continue
        if name == "night" and not 15 < beat < 29: continue
        if name == "battle" and beat < 31: continue
        flute(beat,pitch-(12 if name in ("night","battle") else 0),length,
              .042 if name=="night" else .08)
        if name in ("final","crown"):
            flute(beat,pitch-12,length,.076)
    if name in ("menu","day","crown"):
        for beat,pitch in [(53,71),(54,67),(56,72),(57,76),(58,72),(60,69),(61,73)]:
            lute(beat,pitch,.132,.25)
    save(name,.23 if strong else .18 if name!="night" else .115)

x = np.zeros((sr*11,2))
for name in ("victory","defeat"):
    win = name=="victory"
    for j, c in enumerate([chords[0],chords[6],chords[11],chords[0]]):
        for k in (0,1,3,4): pad(3*j,c[k],.047)
    for i, note in enumerate([69,74,77,76,74,72,69,73,76,74]):
        flute(i,note if win else note-12,2.3 if i==9 else .92)
        if win: lute(i,note,.13,-.3)
    if win: drum(9,.25)
    save(name,.23 if win else .14,False)

for name, length in [("river",11),("birds",29),("crickets",23)]:
    x = np.zeros((sr*length,2))
    z = t(length)
    for side in [-1,1]:
        wind = .038*filt(len(z),[70,460],"bandpass")
        water = .006*filt(len(z),[800,5200],"bandpass")
        bed = wind*.3 + water*3 if name=="river" else wind+water*.4
        add(0,bed*(1+.3*np.sin(z*1.17+side))*env(z,.16,.21),side)
    if name=="birds":
        for a in [.45,1.39,6.7,9.4,16.8,22.1,25.6]:
            for j in range(3):
                u = t(.17)
                v = np.sin(2*np.pi*((1820+j*195+9*a)*u+1250*u*u-1.8*np.sin(30*u)))
                add(a+.232*j,v*np.sin(np.pi*u/.17)**3*.017,(-1)**int(a)*.75)
    if name=="crickets":
        for a in np.arange(.4,22,.66):
            if rng.random()<.21: continue
            for j in range(4):
                u=t(.039)
                add(a+j*.052,np.sin(2*np.pi*(4010+a*8)*u)*np.sin(np.pi*u/.039)**2*.009,np.sin(a*3))
    save(name,.05)
