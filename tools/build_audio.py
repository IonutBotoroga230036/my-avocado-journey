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
# =====================================================================================
# Version 0.2: the bow, the fridge, Mom, and two more tunes
# =====================================================================================
def string_pluck(f, sec, damp=.496, bright=3000):
    n = int(SR * sec); p = max(2, int(SR / f)); exc = np.zeros(n); exc[:p] = lp(rng.uniform(-1, 1, p), bright)
    return lfilter([1], np.concatenate(([1], np.zeros(p - 1), [-damp, -damp])), exc) * env(n, .001, sec * .8, 3)
def room(x, sec=1.4, wet=.25, bright=4200):
    n = int(SR * sec); ir = lp(rng.normal(0, 1, n), bright) * np.exp(-np.arange(n) / SR * 5.0 / sec); ir[:int(.012 * SR)] = 0
    size = len(x) + n; y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)
    y *= wet * np.max(np.abs(x)) / (np.max(np.abs(y)) + 1e-9); y[:len(x)] += x; return y

save("twang", mix((string_pluck(196, .5) * 1.3, 0), (string_pluck(294, .35) * .7, .004), (bp(noise(.12), 1800, 6000) * env(int(SR * .12), .001, .06) * .5, 0)), .6)
save("stick", mix((crack(500, 2800, .02) * 1.6, 0), (sweep(240, 90, .1, .5) * env(int(SR * .1), .001, .06), 0), (string_pluck(520, .18) * .3, .01)), .6)
save("tink", mix((ping(2900, .25, ((1, 1), (1.47, .6), (2.1, .4)), .35), 0), (crack(3000, 9000, .008), 0)), .45)
z = bp(noise(.5), 700, 2600); x = t(.5); save("zip", z * (.55 + .45 * np.abs(np.sin(2 * np.pi * 22 * x))) + .12 * np.sin(2 * np.pi * 210 * x), .5, True)
save("climb", mix((crack(300, 1600, .035), 0), (sweep(200, 420, .14, .8) * env(int(SR * .14), .01, .1) * .5, .03), (crack(400, 2000, .03) * .7, .13)), .45)
b = sweep(130, 420, .16, .6); c_ = sweep(420, 180, .34, .7); w_ = np.concatenate((b, c_)); save("boing", w_ * (1 + .35 * np.sin(2 * np.pi * 17 * np.arange(len(w_)) / SR)) * env(len(w_), .004, .36), .6)
save("splat", mix((lp(noise(.3), 1500) * env(int(SR * .3), .001, .12) * 1.6, 0), (bp(noise(.25), 300, 1300) * env(int(SR * .25), .02, .15), .03), (sweep(320, 80, .12) * env(int(SR * .12), .001, .08), 0)), .6)
save("pop", mix((sweep(300, 1100, .06, .6) * env(int(SR * .06), .001, .05), 0), (crack(900, 5000, .01) * .6, .045)), .6)
save("door", mix((sweep(90, 45, .35) * env(int(SR * .35), .004, .25) * 1.4, .28), (bp(noise(.4), 200, 900) * env(int(SR * .4), .05, .2) * .8, 0), (crack(150, 1200, .07) * 1.2, .28), (ping(620, .3, ((1, 1), (1.6, .5)), .4) * .12, .3)), .75)
save("knife", mix((ping(3300, .5, ((1, 1), (1.31, .7), (1.77, .5), (2.6, .3)), .9) * .5, 0), (bp(noise(.18), 3000, 11000) * np.linspace(0, 1, int(SR * .18)) ** 2, 0), (crack(250, 2200, .06) * 2.2, .19), (sweep(160, 60, .14) * env(int(SR * .14), .001, .1) * 1.5, .19)), .7)
save("crinkle", mix(*[(crack(1200, 9000, .006) * rng.uniform(.2, 1), rng.random() * .55) for _ in range(70)]), .5)
save("slide", bp(noise(.45), 500, 2200) * np.sin(np.linspace(0, np.pi, int(SR * .45))), .35)
save("power", mix(*[(ping(f, .7, ((1, 1), (2, .4), (3, .2)), 1.0), i * .055) for i, f in enumerate((440, 554, 659, 880, 1109, 1319))]), .55)
def mumble(p, sec=.13):
    v = voice(sec, [(0, 210 * p), (.5, 240 * p), (1, 195 * p)], [([(0, 420), (.5, 620), (1, 480)], 110, 1), ([(0, 1100), (1, 1300)], 160, .5)], .04, .01, 6)
    return v * np.sin(np.linspace(0, np.pi, len(v))) ** .7
save("mumble", mumble(1.0), .45)

# Mom's song. Sixteen bars of three. She hums it, the menu plays it, and one day the tree will.
SONG = [(69, 2), (74, 1), (73, 1), (71, 1), (69, 1), (66, 2), (69, 1), (67, 3), (67, 2), (71, 1), (69, 1), (66, 1), (64, 1), (62, 2), (64, 1), (66, 3),
        (69, 2), (74, 1), (76, 1), (74, 1), (71, 1), (73, 2), (69, 1), (71, 3), (71, 1), (73, 1), (74, 1), (69, 2), (66, 1), (64, 2), (61, 1), (62, 3)]
CHORDS = [(50, 57, 62, 66), (47, 54, 59, 62), (54, 57, 62), (43, 55, 59, 62), (40, 55, 59, 64), (45, 52, 57, 61), (47, 54, 59, 62), (50, 57, 62, 66),
          (50, 57, 62, 66), (43, 55, 59, 62), (45, 52, 57, 61), (47, 54, 59, 62), (43, 55, 59, 62), (45, 54, 57, 62), (45, 55, 57, 61), (50, 57, 62, 66)]
bt = 60 / 92
def humming(notes):
    total = sum(d for _, d in notes) * bt; n = int(SR * total); pitch = np.zeros(n); amp = np.zeros(n); at = 0
    for m, d in notes:
        k = int(SR * d * bt); pitch[at:at + k] = midi(m - 12); e = np.interp(np.linspace(0, 1, k), [0, .12, .75, 1], [.25, 1, .85, .3]); amp[at:at + k] = e[:len(amp[at:at + k])]; at += k
    pitch[at:] = pitch[at - 1]
    pitch = np.convolve(np.pad(pitch, 900, "edge"), np.ones(1801) / 1801, "valid")[:n]  # slide between the notes
    x = np.arange(n) / SR; ph = np.cumsum(pitch * (1 + .008 * np.sin(2 * np.pi * 5.1 * x))) / SR
    tone = np.sin(2 * np.pi * ph) + .32 * np.sin(4 * np.pi * ph) + .10 * np.sin(6 * np.pi * ph) + .03 * lp(rng.normal(0, 1, n), 900)
    return lp(tone * amp, 1500)
save("hum", room(humming(SONG[:8]), 1.0, .18, 2500), .5)

def felt(m, sec=2.6, g=1.0):
    x = t(sec); f = midi(m); y = sum(a * np.sin(2 * np.pi * f * k * (1 + .0004 * k * k) * x) * np.exp(-x * (1.1 + k * .9)) for k, a in ((1, 1), (2, .38), (3, .16), (4, .07), (5, .03)))
    return lp(y * env(len(x), .012, sec * 1.2, 2.2), 2600) * g
N2 = int(SR * bt * 48); home = np.zeros(N2 + SR * 4)
def put2(x, beat, g=1.0):
    i = int((beat * bt + rng.normal(0, .006)) * SR); i = max(i, 0); home[i:i + len(x)] += x[:len(home) - i] * g
beat = 0
for m, d in SONG:
    put2(felt(m, 2.8), beat, .62); put2(ping(midi(m + 12), 1.4, ((1, 1), (3.9, .18)), 1.5), beat, .10); beat += d
for bar, ch in enumerate(CHORDS):
    put2(felt(ch[0] - (12 if ch[0] > 48 else 0), 3.2), bar * 3, .5)
    for i, m in enumerate(ch[1:]): put2(felt(m, 2.2), bar * 3 + (1 if i < 2 else 2), .2); put2(felt(m, 2.0), bar * 3 + 2, .14)
tail2 = home[N2:].copy(); home = home[:N2]; home[:len(tail2)] += tail2; wet = room(home, 1.8, .3, 3000); home2 = wet[:N2]; home2[:len(wet) - N2] += wet[N2:]
save("music_home", home2, .7, True)

# The fridge: cold, curious, a little unsure of itself
BP = 60 / 104; bars3 = 8; N3 = int(SR * BP * 4 * bars3); cold = np.zeros(N3 + SR * 4)
def put3(x, beat, g=1.0):
    i = int(beat * BP * SR); cold[i:i + len(x)] += x[:len(cold) - i] * g
walk = [(38, 45, 50, 45), (38, 45, 53, 45), (36, 43, 48, 43), (34, 41, 46, 41), (38, 45, 50, 45), (41, 48, 53, 48), (43, 50, 46, 50), (45, 40, 45, 49)]
for b_, notes in enumerate(walk):
    for i, m in enumerate(notes): put3(string_pluck(midi(m), .5, .492, 1400), b_ * 4 + i, .8 if i == 0 else .5); put3(string_pluck(midi(m + 12), .3, .488, 2200), b_ * 4 + i + .5, .22)
for beat, m in ((0, 74), (1.5, 77), (2.5, 76), (4, 72), (5.5, 74), (8, 70), (9, 72), (10.5, 67), (12, 69), (16, 74), (17.5, 77), (18.5, 81), (20, 79), (21.5, 77), (22.5, 72), (24, 74), (25, 70), (26.5, 67), (28, 69), (29.5, 73), (30.5, 76)):
    put3(ping(midi(m), 1.6, ((1, 1), (2.75, .22), (5.4, .06)), 1.3), beat, .20)
for i in range(32): put3(brush(.05, 6000, 12000), i + .5, .06)
tail3 = cold[N3:].copy(); cold = cold[:N3]; cold[:len(tail3)] += tail3; wet = room(cold, 2.2, .4, 5200); cold2 = wet[:N3]; cold2[:len(wet) - N3] += wet[N3:]
xh = np.arange(N3) / SR; k50 = round(N3 / SR * 50) / (N3 / SR); cold2 += .035 * np.sin(2 * np.pi * k50 * xh) + .02 * np.sin(4 * np.pi * k50 * xh)
save("music_fridge", cold2, .65, True)
print(len(os.listdir(OUT)), "files", sum(os.path.getsize(f"{OUT}/{f}") for f in os.listdir(OUT)) // 1024, "KB")

# --- the receipt at the end
save("print", mix(*[(bp(noise(.016), 900, 4200) * env(int(SR * .016), .001, .012), i * .021) for i in range(5)], (bp(noise(.11), 300, 900) * .35, 0)), .32)
save("register", mix((crack(400, 3000, .03) * 1.4, 0), (ping(2093, .9, ((1, 1), (2.01, .6), (3.02, .3)), 1.6), .07), (ping(2637, 1.1, ((1, 1), (2.01, .6), (3.02, .3)), 1.8), .15), (bp(noise(.16), 200, 1200) * env(int(SR * .16), .01, .1), .02)), .5)
