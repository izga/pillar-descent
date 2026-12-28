"""Generates every sound in assets/audio. Needs numpy, scipy and ffmpeg.
Run from the project folder: python3 tools/make_audio.py"""
import numpy as np, subprocess, os
from scipy.io import wavfile
from scipy.signal import lfilter, butter
SR = 44100
OUT = "assets/audio"
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(SR * d)) / SR
def env(t, a, d): return np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)
def fade(x, s=0.01):
    n = int(SR * s); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x
def save(name, x, peak=0.8):
    x = fade(x); x = x / np.abs(x).max() * peak
    wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype(np.int16))
def lp(x, f): b, a = butter(2, f / (SR / 2)); return lfilter(b, a, x)
def bp(x, f, bw):
    r = np.exp(-np.pi * bw / SR); th = 2 * np.pi * f / SR
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)
def phase(f): return 2 * np.pi * np.cumsum(f) / SR
def bell(f, d=0.6):
    t = T(d); return (np.sin(2*np.pi*f*t)*np.exp(-t/(d*.3)) + .35*np.sin(2*np.pi*f*3.0*t)*np.exp(-t/(d*.09))
                      + .12*np.sin(2*np.pi*f*5.4*t)*np.exp(-t/(d*.04))) * np.minimum(t/.003, 1)
VOW = {"a": (850, 1300, 2700), "o": (480, 900, 2500), "u": (330, 800, 2300), "i": (320, 2400, 3200), "e": (520, 1900, 2700)}
def voice(d, pitch, v0, v1, vib=0.02, amp=None):
    """A tiny cartoon voice: buzzy source through moving vowel formants."""
    t = T(d); n = len(t); u = t / d
    f = np.interp(u, *zip(*pitch)) * (1 + vib * np.sin(2*np.pi*7*t))
    ph = phase(f); src = sum(np.sin(k*ph)/k for k in range(1, 22)) + .02*rng.standard_normal(n)
    a = sum(bp(src, F, 90 + i*40) * g for i, (F, g) in enumerate(zip(VOW[v0], (1, .7, .35))))
    b = sum(bp(src, F, 90 + i*40) * g for i, (F, g) in enumerate(zip(VOW[v1], (1, .7, .35))))
    x = a / np.abs(a).max() * (1-u) + b / np.abs(b).max() * u
    e = np.interp(u, *zip(*(amp or [(0, 0), (.08, 1), (.7, .9), (1, 0)])))
    return x * e
# --- Plop's voice
save("voice_whee", voice(.62, [(0, 420), (.35, 760), (1, 620)], "u", "i", .03))
save("voice_oof", voice(.2, [(0, 400), (1, 210)], "u", "u"), .7)
save("voice_yay", voice(.6, [(0, 430), (.3, 640), (.55, 860), (1, 760)], "e", "a", .03))
save("voice_uhoh", np.concatenate([voice(.15, [(0, 480), (1, 470)], "a", "a"), np.zeros(int(.07*SR)), voice(.28, [(0, 360), (1, 300)], "o", "o")]))
save("voice_ow", voice(.42, [(0, 620), (.2, 900), (1, 330)], "a", "u", .05))
save("voice_yawn", voice(1.0, [(0, 300), (.35, 430), (1, 170)], "a", "o", .02, [(0, 0), (.3, 1), (.7, .8), (1, 0)]), .6)
save("voice_ooh", voice(.4, [(0, 380), (1, 620)], "o", "u"))
# --- Effects
t = T(.16); save("land", np.sin(phase(150 + 210*np.exp(-t/.02))) * env(t, .002, .035) + .25*lp(rng.standard_normal(len(t)), 1800)*np.exp(-t/.012), .7)
save("note", bell(523.25, .8), .6)
save("coin", np.concatenate([bell(1318.5, .07), bell(1975.5, .4)]), .5)
t = T(.5); f = 170 + 330*t/.5 + 60*np.sin(2*np.pi*(26 - 18*t)*t)
save("boing", (np.sin(phase(f)) + .4*np.sin(2*phase(f)) + .2*np.sin(3*phase(f))) * env(t, .004, .16))
t = T(.36); g = np.zeros(len(t))
for s in rng.uniform(0, .22, 26):
    i = int(s*SR); m = min(700, len(t)-i); g[i:i+m] += rng.standard_normal(m)*np.exp(-np.arange(m)/110)*rng.uniform(.4, 1)
save("crunch", bp(g, 1500, 1400) + .5*lp(g, 900))
t = T(.4); save("pop", np.sin(phase(300 + 900*np.exp(-t/.03))) * env(t, .001, .05) + .5*lp(rng.standard_normal(len(t)), 3500)*np.exp(-t/.03) , .85)
t = T(.07); save("click", np.sin(phase(700 + 500*t/.07)) * env(t, .002, .02), .5)
t = T(.5); w = rng.standard_normal(len(t)); save("whoosh", bp(w, 900, 700)*np.sin(np.pi*t/.5)**2, .4)
save("splash", np.concatenate([lp(rng.standard_normal(int(.5*SR)), 1300)*np.exp(-T(.5)/.09)]) + np.sin(phase(90 + 260*np.exp(-T(.5)/.04)))*np.exp(-T(.5)/.09)*1.2, .85)
def seq(notes, step, d, fn=bell):
    x = np.zeros(int(SR*(step*len(notes) + d)))
    for i, n in enumerate(notes):
        for m in (n if isinstance(n, tuple) else (n,)):
            y = fn(440*2**((m-69)/12), d); s = int(i*step*SR); x[s:s+len(y)] += y
    return x
save("win", seq([72, 76, 79, (84, 76, 79)], .11, .9), .7)
save("star", seq([(84, 88)], .1, .6), .5)
save("unlock", seq([67, 72, 76, 79, 84, (88, 84, 79)], .075, .9), .65)
save("fever", seq([79, 83, 86, (91, 86)], .06, .6), .6)
def tromb(f, d):
    t = T(d); ff = f*(1 + .025*np.sin(2*np.pi*6*t)*np.minimum(t/.2, 1)); p = phase(ff)
    return lp(sum(np.sin(k*p)/k for k in range(1, 10)), 1500)*np.minimum(t/.03, 1)*np.minimum((d-t)/.05, 1)
save("sad", np.concatenate([tromb(311, .22), tromb(294, .22), tromb(277, .22), tromb(262, .7)]), .5)
# --- Music: 16 bars at 112 BPM, two layers that stay in sync
BPM = 112; b = 60/BPM; bars = 16; N = int(round(bars*4*b*SR))
base = np.zeros(N); groove = np.zeros(N)
def put(buf, x, beat, g=1.0):
    i = int(beat*b*SR) % N; idx = (i + np.arange(len(x))) % N; np.add.at(buf, idx, x*g)
hz = lambda m: 440*2**((m-69)/12)
def pluck(m, d=.5):
    t = T(d); f = hz(m); return (np.sin(2*np.pi*f*t) + .5*np.sin(4*np.pi*f*t)*np.exp(-t/.06) + .2*np.sin(8*np.pi*f*t)*np.exp(-t/.02))*np.exp(-t/.13)*np.minimum(t/.003, 1)
def pad(ms, d):
    t = T(d); return sum(np.sin(2*np.pi*hz(m)*(1+dt)*t) for m in ms for dt in (-.002, .002))*np.minimum(t/.3, 1)*np.minimum((d-t)/.3, 1)
def bass(m, d=.32):
    t = T(d); f = hz(m); return (np.sin(2*np.pi*f*t)+.4*np.sin(4*np.pi*f*t))*np.exp(-t/.16)*np.minimum(t/.005, 1)
C = [(60, 64, 67), (57, 60, 64), (65, 69, 72), (67, 71, 74)]
D = [(65, 69, 72), (67, 71, 74), (64, 67, 71), (57, 60, 64)]
prog = C + C + D + [C[0], C[1], (62, 65, 69), C[3]]
mel = {0: [(0, 76), (.5, 79), (1.5, 76), (2.5, 72), (3, 74)], 1: [(0, 76), (1, 72), (1.5, 69), (3, 72)], 2: [(0, 77), (.5, 81), (1.5, 77), (2.5, 72), (3, 74)], 3: [(0, 79), (1, 74), (2, 71), (3, 74), (3.5, 76)]}
mel2 = {0: [(0, 81), (.75, 79), (1.5, 77), (2.5, 72)], 1: [(0, 79), (.75, 77), (1.5, 74), (2.5, 71)], 2: [(0, 79), (.5, 76), (1.5, 71), (2.5, 74)], 3: [(0, 76), (1, 72), (2, 69), (2.5, 72), (3, 74), (3.5, 76)]}
for i, ch in enumerate(prog):
    B = i*4
    put(base, pad(ch, 4*b), B, .045)
    r = ch[0]-24
    for q, m in [(0, r), (1.5, r), (2, r+7), (3, r+12)]: put(base, bass(m), B+q, .38)
    for q in (.5, 1.5, 2.5, 3.5):
        for m in ch: put(base, pluck(m, .25), B+q, .09)
    M = (mel2 if 8 <= i < 12 else mel)[i % 4]
    for q, m in M: put(base, pluck(m), B+q, .3)
    for q in range(8): put(base, bp(rng.standard_normal(1600), 7500, 3000)*np.exp(-np.arange(1600)/300), B+q/2+ (.04 if q % 2 else 0), .10 if q % 2 else .05)
    for q in range(4):
        t = T(.22); put(groove, np.sin(phase(48+110*np.exp(-t/.025)))*np.exp(-t/.08), B+q, .6)
        if q % 2: n = 5000; put(groove, bp(rng.standard_normal(n), 1800, 1500)*np.exp(-np.arange(n)/900), B+q, .8)
    for q in range(16): put(groove, bp(rng.standard_normal(900), 9000, 3000)*np.exp(-np.arange(900)/160), B+q/4, .16 if q % 4 == 2 else .07)
    for q in range(8): put(groove, bell(hz(ch[q % 3]+24), .3), B+q/2+.25, .07)
for name, x in (("music", base), ("music_groove", groove)):
    x = np.tanh(x*1.1); x = x/np.abs(x).max()*.75
    wavfile.write("/tmp/m.wav", SR, (x*32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "/tmp/m.wav", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)
