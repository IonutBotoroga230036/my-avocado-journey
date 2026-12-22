"""Synthesises every placeholder sound.  python build_audio.py ../assets/audio
Nothing here is sampled. Replace any .wav with a real recording of the same name."""
import sys, os
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
from scipy.io import wavfile

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/audio"
SR = 32000
rng = np.random.default_rng(5)


def t(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
def env(n, attack, decay, curve=4.0):
    a = max(1, int(attack * SR)); e = np.ones(n); e[:a] = np.linspace(0, 1, a)
    x = np.arange(n - a) / SR; e[a:] = np.exp(-x * curve / decay); return e
def bp(x, lo, hi, order=2): return sosfilt(butter(order, [lo, min(hi, SR / 2 - 200)], "band", fs=SR, output="sos"), x)
def lp(x, f, order=2): return sosfilt(butter(order, min(f, SR / 2 - 200), "low", fs=SR, output="sos"), x)
def hp(x, f, order=2): return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)
def sweep(f0, f1, sec, curve=1.0):
    x = np.linspace(0, 1, int(SR * sec)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * x) / SR)
def mix(*parts):
    n = max(len(p) + int(o * SR) for p, o in parts); out = np.zeros(n)
    for p, o in parts:
        i = int(o * SR); out[i:i + len(p)] += p
    return out
def save(name, x, peak=0.8, loop=False):
    x = x - np.mean(x)
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 1.4)
    x = x / np.max(np.abs(x)) * peak
    if not loop:
        f = min(len(x), int(0.012 * SR)); x[-f:] *= np.linspace(1, 0, f); x[:32] *= np.linspace(0, 1, 32)
    wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype(np.int16))
def ping(f, sec, partials=((1, 1), (2.76, .5), (5.4, .25), (8.9, .12)), decay=1.0):
    x = t(sec); return sum(a * np.sin(2 * np.pi * f * m * x + rng.random() * 6) * np.exp(-x * (3 + m * 2.2) / decay) for m, a in partials)


# --- breaking things: many tiny cracks in a short time, coloured per material
def shatter(sec, grains, tone, body, spread=0.6):
    parts = [(body, 0)]
    for _ in range(grains):
        at = rng.random() ** 1.9 * sec * spread; parts.append((tone() * rng.uniform(.2, .8), at))
    return mix(*parts)
def crack(lo, hi, d): n = noise(d * 4); return bp(n, lo, hi) * env(len(n), .001, d)
for v in range(3):
    k = 1 + (v - 1) * .1
    thud = sweep(150 * k, 55, .22, .5) * env(int(SR * .22), .002, .16) * 1.4
    save(f"wood_{v}", shatter(.5, 22, lambda: crack(500 * k, 2600 * k, .025) * 1.3, mix((thud, 0), (crack(250, 1500, .09) * 1.6, 0))))
    save(f"metal_{v}", shatter(.5, 6, lambda: ping(rng.uniform(700, 1900) * k, .3, decay=.35) * .35, mix((ping(330 * k, .6, ((1, 1), (1.51, .7), (2.32, .5), (3.7, .35), (5.1, .2)), .8), 0), (crack(300, 3000, .05) * 1.5, 0), (thud * .7, 0))))
    save(f"glass_{v}", shatter(.6, 26, lambda: ping(rng.uniform(2200, 6800) * k, .22, ((1, 1), (1.7, .5)), .4) * .5, crack(2500, 11000, .06) * 1.2, .8), .6)
    save(f"paper_{v}", shatter(.35, 24, lambda: crack(700, 5000, .018), mix((sweep(120 * k, 60, .14) * env(int(SR * .14), .002, .1), 0), (crack(400, 3200, .08), 0))), .65)
    save(f"plant_{v}", shatter(.4, 26, lambda: crack(900, 6000, .02) * .8, mix((crack(300, 1600, .07), 0), (thud * .5, 0))), .65)
    save(f"stone_{v}", shatter(.5, 20, lambda: crack(300 * k, 1900 * k, .03) * 1.1, mix((thud * 1.3, 0), (crack(150, 900, .12) * 1.5, 0))))

# --- the avocado
save("throw", bp(noise(.32), 500, 2600) * np.sin(np.linspace(0, np.pi, int(SR * .32))) ** 1.5 + .5 * sweep(260, 620, .32) * env(int(SR * .32), .01, .14), .6)
save("catch", mix((sweep(300, 760, .09) * env(int(SR * .09), .002, .07), 0), (sweep(620, 940, .12) * env(int(SR * .12), .002, .09), .05)), .6)
save("jump", sweep(250, 560, .16, .7) * env(int(SR * .16), .004, .12), .42)
save("jump2", sweep(380, 860, .18, .7) * env(int(SR * .18), .004, .13), .42)
save("land", mix((sweep(140, 60, .1) * env(int(SR * .1), .001, .07), 0), (crack(200, 1200, .03) * .6, 0)), .4)
save("dash", bp(noise(.24), 900, 5200) * np.sin(np.linspace(0, np.pi, int(SR * .24))) ** 2, .42)
save("slam", mix((sweep(130, 34, .5, .5) * env(int(SR * .5), .001, .34) * 1.6, 0), (crack(120, 1500, .12) * 1.4, 0), (lp(noise(.5), 500) * env(int(SR * .5), .002, .25), 0)))
save("seed_hit", mix((ping(410, .2, ((1, 1), (2.1, .5), (3.3, .2)), .3), 0), (crack(700, 3500, .015), 0)), .5)
save("hurt", mix((sweep(560, 240, .26, .7) * (1 + .4 * np.sin(2 * np.pi * 26 * t(.26))) * env(int(SR * .26), .003, .2), 0), (bp(noise(.2), 300, 1500) * env(int(SR * .2), .001, .1) * 1.2, 0)), .6)
save("lose_seed", mix((sweep(900, 260, .3, .6) * env(int(SR * .3), .003, .25), 0), (sweep(500, 180, .3, .6) * env(int(SR * .3), .003, .25), .16)), .5)
save("heal", mix(*[(ping(f, .5, ((1, 1), (2, .4), (3, .15)), .8), i * .07) for i, f in enumerate((523, 659, 784, 1047))]), .5)
save("call", mix(*[(sweep(700 + 80 * i, 1150 + 80 * i, .1) * env(int(SR * .1), .01, .09), i * .13) for i in range(2)]), .4)
save("ui", ping(880, .2, ((1, 1), (2, .3)), .4), .35)
save("win", mix(*[(ping(f, .9, ((1, 1), (2, .45), (3, .2), (4, .1)), 1.4), o) for f, o in ((392, 0), (523, .14), (659, .28), (784, .42), (1047, .62), (659, .62), (523, .62))]), .6)
save("lose", mix(*[(ping(f, .8, ((1, 1), (2, .4), (3, .2)), 1.2), o) for f, o in ((392, 0), (370, .22), (349, .44), (311, .66), (155, .66))]), .55)


# --- the cat: a buzzing voice pushed through three moving mouth resonances
def voice(sec, pitch, formants, breath=.05, rough=0.0, vib=5.5):
    n = int(SR * sec); x = np.linspace(0, 1, n)
    f0 = np.interp(x, *zip(*pitch)) * (1 + .012 * np.sin(2 * np.pi * vib * x * sec)) * (1 + rough * lp(rng.normal(0, 1, n), 60) * 3)
    ph = np.cumsum(f0) / SR
    src = 2 * (ph % 1) - 1; src = lp(src, 5200) + rng.normal(0, breath, n)
    out = np.zeros(n); block = 160
    for fi, (track, bw, gain) in enumerate(formants):
        zi = np.zeros(2); fr = np.interp(x, *zip(*track))
        for i in range(0, n, block):
            r = np.exp(-np.pi * bw / SR); c = 2 * r * np.cos(2 * np.pi * fr[i] / SR)
            y, zi = lfilter([1 - r], [1, -c, r * r], src[i:i + block], zi=zi); out[i:i + block] += y * gain
    return out
def meow(sec, p, open_=1.0):
    pitch = [(0, 430 * p), (.18, 640 * p), (.45, 690 * p), (.8, 560 * p), (1, 420 * p)]
    f = [([(0, 330), (.35, 950 * open_), (.7, 820 * open_), (1, 420)], 110, 1.0), ([(0, 2300), (.35, 1750), (.7, 1250), (1, 850)], 170, .75), ([(0, 3200), (.5, 2900), (1, 2600)], 260, .3)]
    v = voice(sec, pitch, f, .05); n = len(v); e = np.interp(np.linspace(0, 1, n), [0, .1, .55, .85, 1], [0, .8, 1, .55, 0]); return v * e
save("meow_0", meow(.75, 1.0)); save("meow_1", meow(.55, 1.12, .9)); save("meow_2", meow(.95, .9, 1.1))
save("chirp", voice(.26, [(0, 480), (.5, 700), (1, 980)], [([(0, 500), (1, 800)], 120, 1), ([(0, 1900), (1, 2300)], 200, .8)], .03, 0, 28) * np.interp(np.linspace(0, 1, int(SR * .26)), [0, .15, .8, 1], [0, 1, .8, 0]) * (1 + .5 * np.sin(2 * np.pi * 30 * t(.26))), .6)
y = voice(1.1, [(0, 380), (.3, 760), (.6, 820), (1, 520)], [([(0, 600), (.4, 1100), (1, 700)], 130, 1), ([(0, 1700), (.5, 1500), (1, 1200)], 180, .8), ([(0, 3000), (1, 2800)], 300, .4)], .12, .05, 9)
save("yowl", y * np.interp(np.linspace(0, 1, len(y)), [0, .12, .8, 1], [0, 1, .9, 0]))
h = noise(.6); h = bp(h, 2500, 9000) + .6 * bp(h, 900, 2200); save("hiss", h * np.interp(np.linspace(0, 1, len(h)), [0, .08, .6, 1], [0, 1, .7, 0]), .5)
save("cat_hurt", mix((meow(.38, 1.35, 1.1), 0), (h[:int(SR * .3)] * env(int(SR * .3), .01, .2) * .5, .1)))
L = 2.4; x = t(L); pur = np.zeros(len(x))
for half, (r, g) in enumerate(((25, 1.0), (22, .75))):  # breathing in, breathing out
    m = np.sin(np.pi * np.clip((x - half * L / 2) / (L / 2), 0, 1)) ** .5; buzz = (np.abs(np.sin(np.pi * r * x)) ** 9)
    pur += m * g * (buzz * lp(rng.normal(0, 1, len(x)), 420) * 6 + .5 * buzz * np.sin(2 * np.pi * 68 * x))
save("purr", pur, .55, True)
save("bell", mix((ping(2350, .35, ((1, 1), (1.5, .6), (2.7, .4)), .7), 0), (ping(2510, .3, ((1, 1), (1.6, .5)), .6), .05)), .22)
save("crash", mix((sweep(110, 30, .8, .5) * env(int(SR * .8), .001, .5) * 1.8, 0), (lp(noise(.9), 900) * env(int(SR * .9), .002, .4) * 1.3, 0), *[(crack(500, 4200, .03) * rng.uniform(.4, 1), rng.random() ** 1.6 * .6) for _ in range(40)], *[(ping(rng.uniform(1500, 5000), .2, decay=.3) * .25, rng.random() * .5) for _ in range(10)]), .9)
save("dizzy", mix(*[(sweep(900 + 200 * np.sin(i), 1300 + 200 * np.cos(i), .12) * env(int(SR * .12), .01, .1) * .7, i * .11) for i in range(9)]), .3)

# --- music: a sneaking double bass, brushes and a shy vibraphone. 92 bpm, 8 bars, swung
BPM = 92; B = 60 / BPM; bars = 8; N = int(SR * B * 4 * bars); music = np.zeros(N + SR * 3)
def put(x, beat, g=1.0):
    i = int(beat * B * SR); music[i:i + len(x)] += x[:len(music) - i] * g
def bass(f, sec=.75):  # plucked string
    n = int(SR * sec); p = int(SR / f); buf = lp(rng.uniform(-1, 1, p), 900); out = np.zeros(n)
    exc = np.zeros(n); exc[:p] = buf; out = lfilter([1], np.concatenate(([1], np.zeros(p - 1), [-.497, -.497])), exc)
    return lp(out, 750) * env(n, .004, sec * .9, 3) + .35 * np.sin(2 * np.pi * f * t(sec)) * env(n, .006, sec * .6, 3)
def midi(m): return 440 * 2 ** ((m - 69) / 12)
line = [[38, 41, 43, 44], [45, 44, 43, 41], [38, 40, 41, 43], [45, 48, 46, 45], [43, 46, 48, 49], [50, 48, 46, 43], [45, 44, 43, 40], [41, 40, 39, 45]]
for b, notes in enumerate(line):
    for i, m in enumerate(notes):
        put(bass(midi(m)), b * 4 + i, .95)
        if i == 3 and b % 2: put(bass(midi(m + 1), .3), b * 4 + i + .66, .5)
def brush(d, lo, hi): return bp(noise(d), lo, hi) * env(int(SR * d), .012, d * .55)
for b in range(bars):
    for i in range(4):
        put(brush(.13, 5000, 11000), b * 4 + i, .10 if i % 2 == 0 else .05)
        if i % 2: put(brush(.2, 2200, 9000), b * 4 + i, .17); put(brush(.08, 6000, 12000), b * 4 + i + .66, .08)
def vibe(m, sec=1.6): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) + .22 * np.sin(2 * np.pi * f * 4 * x) * np.exp(-x * 9)) * np.exp(-x * 2.4) * (1 + .22 * np.sin(2 * np.pi * 5.2 * x)) * env(len(x), .004, 5)
chords = {0: (65, 69, 72), 1: (64, 67, 72), 2: (65, 69, 74), 3: (67, 70, 74), 4: (65, 70, 74), 5: (67, 70, 76), 6: (64, 67, 73), 7: (63, 67, 73)}
for b, ch in chords.items():
    for off, g in ((1.66, .10), (3.0, .07)) if b % 2 == 0 else ((.66, .09),):
        for m in ch: put(vibe(m), b * 4 + off, g)
for beat, m in ((12, 77), (12.66, 76), (13, 74), (13.66, 72), (28, 74), (28.66, 73), (29, 72), (29.66, 69), (30.66, 67)): put(vibe(m, 1.2), beat, .12)
tail = music[N:N + SR * 3].copy(); music = music[:N]; music[:len(tail)] += tail  # wrap the tail so the loop is seamless
save("music_sneak", music, .7, True)
print(len(os.listdir(OUT)), "files", sum(os.path.getsize(f"{OUT}/{f}") for f in os.listdir(OUT)) // 1024, "KB")
