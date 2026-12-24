"""Version 0.5 and later: boss music and the sounds of the new places.  python build_more_audio.py ../assets/audio
Placeholders, like everything else here. Replace any .wav with a real recording of the same name."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_kit import *
OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/audio"
def out(name, x, peak=0.8, loop=False): save(OUT, name, x, peak, loop); print(name, "%.1f s" % (len(x) / SR))
def bass(f, sec=.4): return lp(pluck(f, sec, .497, 900), 750) + .4 * np.sin(2 * np.pi * f * t(sec)) * env(int(SR * sec), .005, sec * .7, 3)
def brush(d, lo, hi): return bp(noise(d), lo, hi) * env(int(SR * d), .008, d * .5)
def reed(m, sec, bend=0.0):  # a clarinet with a cold
    x = t(sec + .06); vib = .10 * np.sin(2 * np.pi * 5.6 * x) * np.clip((x - .14) * 6, 0, 1); f = 440 * 2 ** ((m + vib - bend * np.exp(-x * 34) - 69) / 12)
    ph = 2 * np.pi * np.cumsum(f) / SR; y = sum(a * np.sin(k * ph) for k, a in ((1, 1), (2, .10), (3, .42), (4, .06), (5, .20), (7, .09), (9, .03)))
    n = len(x); e = np.minimum(1, np.arange(n) / (.014 * SR)) * np.minimum(1, (n - np.arange(n)) / (.05 * SR)) * (.75 + .25 * np.exp(-x * 5))
    return lp(y * e, 3600)
def block(f): return ping(f, .12, ((1, 1), (2.4, .4)), .25)

# --- The cat. The bass line of the sneaking tune, but this time somebody is running. 152 bpm.
s = Song(152, 16)
chords = ["Dm", "Dm", "Gm", "A7", "Dm", "Bb", "A7", "Dm", "Gm", "C7", "F", "Bb", "Em", "A7", "Dm", "A7"]
V = {"Dm": (38, 45, (62, 65, 69)), "Gm": (43, 38, (62, 67, 70)), "A7": (45, 40, (61, 64, 67)), "Bb": (46, 41, (62, 65, 68)), "C7": (36, 43, (60, 64, 70)), "F": (41, 36, (60, 65, 69)), "Em": (40, 46, (62, 64, 70))}
for b, name in enumerate(chords):
    root, fifth, ch = V[name]; nxt = V[chords[(b + 1) % 16]][0]
    for beat, m in ((0, root), (1, root + 12 if b % 2 else root), (2, fifth), (3, nxt + (1 if b % 2 else -1))): s.put(bass(midi(m)), b * 4 + beat, 1.0 if beat % 2 == 0 else .62)
    for beat in (1, 3):
        for m in ch: s.put(pluck(midi(m), .16, .488, 3800), b * 4 + beat, .30)
        s.put(brush(.13, 1800, 9000), b * 4 + beat, .26)
    for beat in range(4): s.put(brush(.05, 7000, 13000), b * 4 + beat, .10); s.put(brush(.04, 7000, 13000), b * 4 + beat + .66, .07)
    s.put(sweep(110, 52, .09) * env(int(SR * .09), .002, .08), b * 4, .5); s.put(sweep(110, 52, .09) * env(int(SR * .09), .002, .08), b * 4 + 2, .35)
    if b % 4 == 3:
        for i, f in enumerate((900, 900, 720, 1080)): s.put(block(f), b * 4 + 2 + i * .5, .22)
tune = [[(0, 74, .5), (.66, 73, .3), (1, 74, .5), (1.66, 77, .3), (2, 81, .9), (3, 80, .5), (3.66, 81, .3)], [(0, 77, .9), (1, 74, .5), (1.66, 72, .3), (2, 69, 1.5)],
    [(0, 70, .5), (.66, 69, .3), (1, 70, .5), (1.66, 74, .3), (2, 79, .9), (3, 77, .5), (3.66, 76, .3)], [(0, 76, .9), (1, 73, .5), (1.66, 70, .3), (2, 69, 1.2)],
    [(0, 74, .5), (.66, 73, .3), (1, 74, .5), (1.66, 77, .3), (2, 81, .9), (3, 80, .5), (3.66, 81, .3)], [(0, 82, .9), (1, 81, .5), (1.66, 80, .3), (2, 77, .9), (3, 74, .5), (3.66, 77, .3)],
    [(0, 76, .5), (.66, 77, .3), (1, 76, .5), (1.66, 73, .3), (2, 69, .9), (3, 73, .5), (3.66, 76, .3)], [(0, 74, 1.8)],
    [(0, 79, .5), (.66, 81, .3), (1, 82, .9), (2, 79, .5), (2.66, 77, .3), (3, 74, .9)], [(0, 76, .5), (.66, 77, .3), (1, 79, .9), (2, 76, .5), (2.66, 74, .3), (3, 72, .9)],
    [(0, 77, .5), (.66, 79, .3), (1, 81, .9), (2, 77, .5), (2.66, 76, .3), (3, 72, .9)], [(0, 74, .5), (.66, 76, .3), (1, 77, .9), (2, 74, .5), (2.66, 72, .3), (3, 70, .9)],
    [(0, 70, .5), (.66, 69, .3), (1, 70, .5), (1.66, 74, .3), (2, 79, 1.2)], [(0, 76, .5), (.66, 75, .3), (1, 76, .5), (1.66, 79, .3), (2, 85, .9), (3, 81, .8)], [(0, 86, .8), (1, 81, .5), (1.66, 77, .3), (2, 74, 1.4)],
    [(0, 69, .7), (1, 73, .7), (2, 76, .7), (3, 79, .7)]]
for b, notes in enumerate(tune):
    for beat, m, d in notes: s.put(reed(m - 5 if b < 8 and False else m, d * s.b, .5 if d > .8 else 0), b * 4 + beat, .20, .003)
    if b in (7, 15): 
        for i, m in enumerate((86, 84, 81, 77)): s.put(ping(midi(m), .5, ((1, 1), (3.9, .2)), .8), b * 4 + 2 + i * .33, .10)
out("music_cat", s.finish(.9, .12), .72, True)

# --- small sounds
def burst(lo, hi, sec, d, a=.001): n = noise(sec); return bp(n, lo, hi) * env(len(n), a, d)
out("crunch", mix(*[(burst(1500 + 400 * i, 7500, .05, .03) * (1 - i * .12), i * .028 + rng.uniform(0, .01)) for i in range(6)]), .6)
x = t(3.4); breath = np.clip(np.sin(2 * np.pi * x / 3.4), 0, 1) ** 1.4; blow = np.clip(-np.sin(2 * np.pi * x / 3.4), 0, 1) ** 1.6
rattle = .5 + .5 * np.sign(np.sin(2 * np.pi * 24 * x)) * .8
out("snore", lp(noise(3.4), 480) * breath * rattle * 2.2 + bp(noise(3.4), 500, 1700) * blow * .7, .4, True)
out("freeze", mix(*[(ping(1800 + 420 * i + rng.uniform(-60, 60), .5, ((1, 1), (2.7, .4)), .7) * .5, i * .045) for i in range(9)], (hp(noise(.5), 5000) * np.linspace(0, 1, int(SR * .5)) ** 2 * .5, 0)), .5)
out("ice_break", mix((burst(900, 8000, .2, .08) * 1.2, 0), *[(ping(rng.uniform(1400, 4200), .4, ((1, 1), (2.3, .5)), .5) * .4, rng.uniform(0, .16)) for i in range(14)]), .7)
out("drip", mix((sweep(700, 1700, .05, .6) * env(int(SR * .05), .002, .04), 0), (sweep(1500, 1100, .09) * env(int(SR * .09), .002, .06) * .5, .05)), .35)
out("click", mix((burst(1200, 6000, .03, .012), 0), (sweep(420, 260, .05) * env(int(SR * .05), .001, .03) * .8, .01), (burst(1500, 6000, .02, .01) * .5, .09)), .6)
out("clunk", mix((sweep(130, 46, .28) * env(int(SR * .28), .002, .2) * 1.3, 0), (burst(200, 1800, .16, .06), 0), (burst(900, 4000, .05, .02) * .6, .02)), .85)
out("clink", mix((ping(2350, .7, ((1, 1), (1.52, .6), (2.7, .3)), 1.2), 0), (ping(2480, .5, ((1, 1), (1.5, .5)), 1.0) * .5, .07)), .45)
out("peel", bp(noise(.32), 1500, 8000) * (np.linspace(.1, 1, int(SR * .32)) ** 2) * (.6 + .4 * np.sin(2 * np.pi * 70 * t(.32))), .5)
out("jingle", mix(*[(ping(3100 + 260 * (i % 3), .5, ((1, 1), (1.41, .5), (2.8, .3)), 1.0) * (1 - i * .13), i * .07) for i in range(5)]), .4)
steps = np.repeat(rng.uniform(90, 210, 26), int(SR * .9) // 26 + 1)[:int(SR * .9)]; saw = 2 * ((np.cumsum(steps) / SR) % 1) - 1
out("creak", bp(saw, 300, 2600) * env(len(saw), .1, 1.2, 2), .5)
out("heart", mix((sweep(80, 42, .13) * env(int(SR * .13), .004, .1), 0), (sweep(70, 40, .13) * env(int(SR * .13), .004, .09) * .7, .19)), .8)
def small_voice(notes):
    y = []
    for m, d in notes: x = t(d); f = midi(m) * (1 + .012 * np.sin(2 * np.pi * 6 * x)); ph = 2 * np.pi * np.cumsum(f) / SR; y.append(lp((np.sin(ph) + .25 * np.sin(2 * ph) + .08 * np.sin(3 * ph)) * np.minimum(1, np.minimum(np.arange(len(x)) / (.05 * SR), (len(x) - np.arange(len(x))) / (.07 * SR))), 1900))
    return np.concatenate(y)
song = [(69, 2), (74, 1), (73, 1), (71, 1), (69, 1), (66, 2), (69, 1), (67, 3)]  # the song Mom hums, see build_audio.py
out("hum_small", room(small_voice([(m + 12, d * .42) for m, d in song]), .5, .12), .35)

# --- 0.6: a kitchen that sleeps, and what wakes it up
x = t(4.0); motor = sum(a * np.sin(2 * np.pi * f * x + p) for f, a, p in ((50, 1, 0), (100, .7, 1), (150, .28, 2), (200, .16, .5), (300, .06, 1)))
out("fridge_hum", motor * (1 + .10 * np.sin(2 * np.pi * 2.5 * x)) + lp(noise(4.0), 300) * .35, .5, True)
def toy(f0, f1, d): y = sweep(f0, f1, d, .7); return np.tanh((y + .35 * np.sin(2 * np.arcsin(np.clip(y, -1, 1)) * 1.5)) * 1.8) * np.minimum(1, np.arange(len(y)) / 300) * env(len(y), .005, d * 1.6, 2)
out("squeak", mix((toy(900, 2100, .16), 0), (toy(1900, 1100, .20) * .8, .19)), .6)
out("beep", mix(*[(np.sin(2 * np.pi * f * t(.09)) * env(int(SR * .09), .004, .3, 2), i * .13) for i, f in enumerate((1180, 1580, 2100))]), .4)
yx = t(1.5); f = 420 + 330 * np.sin(np.pi * np.clip(yx / 1.2, 0, 1)) ** .7; ph = 2 * np.pi * np.cumsum(f * (1 + .01 * np.sin(2 * np.pi * 7 * yx))) / SR
out("yawn", bp(sum(np.sin(k * ph) / k for k in range(1, 9)), 350, 2600) * np.sin(np.pi * np.clip(yx / 1.5, 0, 1)) ** .6 + lp(noise(1.5), 1400) * .12 * np.sin(np.pi * yx / 1.5), .45)
out("tick", mix((burst(1800, 7000, .02, .008), 0), (ping(1900, .05, ((1, 1),), .1) * .4, 0)), .35)
def bird(f, n, up): return mix(*[(np.sin(2 * np.pi * np.cumsum(f * (1 + up * np.sin(np.pi * np.linspace(0, 1, int(SR * .07))) + rng.uniform(-.03, .03))) / SR) * np.sin(np.pi * np.linspace(0, 1, int(SR * .07))) ** .8, i * rng.uniform(.10, .13)) for i in range(n)])
morning = np.zeros(int(SR * 14))
for at, f, n, up, g in ((.4, 3300, 5, .16, .5), (2.1, 4200, 3, -.2, .35), (3.4, 2900, 7, .10, .45), (5.6, 3700, 4, .22, .5), (7.0, 4500, 6, -.12, .25), (8.4, 3300, 5, .16, .5), (10.2, 2600, 3, .3, .4), (11.5, 4100, 5, .15, .3)): b = bird(f, n, up); i = int(at * SR); morning[i:i + len(b)] += b * g
def echo(x, *taps):  # a garden, not a bathroom: a few soft repeats, without the hiss of a reverb
    y = x.copy()
    for sec, g in taps: i = int(sec * SR); y[i:] += x[:-i] * g
    return y
rng.normal(0, 1, int(SR * .8)); noise(14.0)  # keeps every sound after this one exactly as it was
out("birds", lp(echo(morning, (.12, .20), (.26, .09), (.41, .04)), 5600), .30, True)
rr = noise(.7); grains = (rng.uniform(0, 1, len(rr)) < .02) * rng.uniform(.4, 1, len(rr))
out("rip", bp(rr, 900, 6500) * (.35 + 5 * lp(grains, 260)) * np.linspace(.4, 1, len(rr)) * env(len(rr), .01, 1.4, 1.5), .6)
out("whoosh", bp(noise(.5), 250, 1900) * np.sin(np.pi * np.linspace(0, 1, int(SR * .5))) ** 2, .5)

# --- 0.7: ice, bottles and a very cold little tune (the one Mom hums, played on icicles)
def bell(m, sec=2.6): f = midi(m); x = t(sec); return (np.sin(2 * np.pi * f * x) * np.exp(-x * 2.2) + .34 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-x * 5) + .16 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 9)) * np.minimum(1, np.arange(len(x)) / 60)
def pad(m, sec): x = t(sec); f = midi(m); y = sum(np.sin(2 * np.pi * f * k * x * (1 + .0012 * d)) / k for k in (1, 2, 3) for d in (-1, 1)); return lp(y * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .7, 900)
s = Song(92, 16, 3)
cold = [(50, 57, 65), (50, 57, 65), (48, 55, 64), (48, 55, 64), (46, 53, 62), (46, 53, 62), (45, 52, 61), (45, 52, 61), (43, 50, 58), (43, 50, 58), (50, 57, 65), (50, 57, 65), (45, 52, 61), (45, 52, 61), (50, 57, 62), (50, 57, 62)]
air = [(0, 81, 0), (2, 86, 0), (3, 85, 0), (4, 83, 0), (5, 81, 0), (6, 79, 0), (8, 81, 0), (9, 79, 0), (12, 77, 0), (14, 81, 0), (15, 79, 0), (16, 77, 0), (17, 74, 0), (18, 76, 0), (21, 73, 0), (24, 74, 0), (26, 82, 0), (27, 81, 0), (28, 79, 0), (29, 77, 0), (30, 81, 0), (33, 77, 0), (36, 76, 0), (38, 79, 0), (39, 77, 0), (40, 76, 0), (41, 73, 0), (42, 74, 0)]
for b, ch in enumerate(cold):
    if b % 2 == 0:
        for m in ch: s.put(pad(m, 60 / 92 * 6.2), b * 3, .11)
    for i, k in enumerate((0, 1, 2, 1, 2, 1)): s.put(bell(ch[k] + 24, 1.4), b * 3 + i * .5, .05 if i else .08, .004)
for beat, m, _ in air: s.put(bell(m), beat, .30, .006); s.put(bell(m + 12, 1.2), beat + .04, .05)
out("music_ice", s.finish(2.8, .42, 6500), .6, True)
roll = np.zeros(int(SR * 2.8))
for k in range(420):
    at = rng.uniform(0, 1) ** .8 * 2.5; g = np.exp(-((at - .8) / .9) ** 2) * rng.uniform(.2, 1); p = ping(rng.uniform(900, 2600), .07, ((1, 1), (1.7, .5)), .10) * g; i = int(at * SR); roll[i:i + len(p)] += p[:len(roll) - i]
out("peas", roll + lp(noise(2.8), 260) * np.exp(-((t(2.8) - .9) / .8) ** 2) * 1.4, .7)
sp = noise(.9); out("splash", mix((bp(sp, 400, 3800) * env(len(sp), .004, .5, 3), 0), *[(sweep(rng.uniform(500, 900), rng.uniform(1200, 2200), .06, .6) * env(int(SR * .06), .003, .05) * .35, rng.uniform(.05, .6)) for i in range(12)]), .65)
x = t(2.2); down = 50 * np.exp(-x * 1.1) + 9; ph = 2 * np.pi * np.cumsum(down) / SR; shudder = 1 + .5 * np.sin(2 * np.pi * (13 * np.exp(-x * .9)) * x)
out("power_down", (np.sin(ph) + .7 * np.sin(2 * ph) + .4 * np.sin(4 * ph) + .25 * np.sin(6 * ph)) * shudder * np.clip(1 - x / 2.2, 0, 1) ** .6 + mix((burst(200, 1500, .2, .09) * 1.6, 1.9), (np.zeros(len(x)), 0))[:len(x)], .7)
out("cork", mix((burst(300, 2400, .12, .05) * 1.4, 0), (sweep(240, 900, .09, .5) * env(int(SR * .09), .002, .08), 0), (hp(noise(1.1), 4200) * env(int(SR * 1.1), .02, .9, 3) * .35, .06)), .8)
out("sticker", mix((bp(noise(.12), 2200, 9000) * np.linspace(.3, 1, int(SR * .12)) * .5, 0), *[(ping(midi(m), .7, ((1, 1), (3.0, .25), (5.8, .1)), .8) * .7, .12 + i * .085) for i, m in enumerate((74, 78, 81, 86))]), .6)

# --- Mom
out("heel", mix((sweep(150, 62, .09) * env(int(SR * .09), .002, .06) * 1.2, 0), (burst(700, 3200, .04, .016) * .9, 0), (burst(400, 1800, .05, .02) * .5, .07)), .5)
out("slipper", mix((lp(noise(.2), 1100) * env(int(SR * .2), .03, .12, 3), 0), (sweep(120, 60, .08) * env(int(SR * .08), .003, .05) * .7, .02)), .35)
out("toaster", mix((burst(500, 4200, .07, .02) * 1.4, 0), (ping(860, .5, ((1, 1), (1.51, .5), (2.3, .3)), .6) * .6, .005), (sweep(260, 520, .12, .6) * env(int(SR * .12), .002, .08) * .8, .01), (burst(900, 5200, .03, .01) * .6, .19), (burst(900, 5200, .03, .01) * .35, .25)), .7)

# --- 0.10: the new toys
def crackle(sec, many, lo=900, hi=6000):
    x = np.zeros(int(SR * sec)); x[rng.integers(0, len(x) - 400, many)] = rng.uniform(.3, 1, many); return bp(x, lo, hi) * 9
bl = noise(.9); out("blast", mix((sweep(150, 34, .55, .45) * env(int(SR * .55), .002, .30, 3) * 1.5, 0), (lp(bl, 1500) * env(len(bl), .002, .28, 3.4) * 1.3, 0), (bp(noise(.5), 1800, 7000) * env(int(SR * .5), .001, .09) * .5, 0)), .9)
fr = noise(.9); out("fire", (bp(fr, 180, 1500) * (1 + .6 * np.sin(2 * np.pi * 17 * t(.9) + 3 * np.sin(2 * np.pi * 5 * t(.9)))) + .22 * bp(noise(.9), 1200, 3800)) * np.minimum(1, t(.9) / .05) * np.exp(-t(.9) * 3.2) + crackle(.9, 30) * .35 * np.exp(-t(.9) * 3.0), .7)
def caw(f0, d, g):
    x = t(d); f = f0 * (1 + .22 * np.sin(np.pi * np.clip(x / d, 0, 1)) - .18 * x / d) * (1 + .05 * lp(noise(d), 60) * 8); ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(k * ph) / k ** .55 for k in range(1, 15)) * (1 + .7 * np.sin(2 * np.pi * 68 * x)); return (bp(y, 700, 3600) + .35 * bp(noise(d), 1200, 4200)) * np.sin(np.pi * np.clip(x / d, 0, 1)) ** .45 * g
out("caw", room(mix((caw(470, .26, 1.0), 0), (caw(440, .30, .8), .36)), .5, .10), .7)
fl = noise(.24); out("flap", mix((bp(fl, 160, 1100) * np.sin(np.pi * np.linspace(0, 1, len(fl))) ** 2.4, 0), (bp(noise(.06), 1500, 5000) * env(int(SR * .06), .005, .03) * .25, .10)), .5)
sq = noise(.20); out("squish", mix((bp(sq, 300, 1700) * env(len(sq), .004, .07) * (1 + .8 * np.sin(2 * np.pi * 42 * t(.20))), 0), (sweep(420, 150, .12, .6) * env(int(SR * .12), .004, .07) * .7, 0), (sweep(700, 1300, .05) * env(int(SR * .05), .004, .03) * .3, .11)), .5)
n = int(SR * 2.0); ro = lp(rng.normal(0, 1, n * 2), 210)[n:]; ro = ro * np.linspace(0, 1, n) + lp(rng.normal(0, 1, n * 2), 210)[:n] * np.linspace(1, 0, n); bumps = sum(np.roll(np.concatenate((sweep(95, 60, .07) * env(int(SR * .07), .003, .05), np.zeros(n - int(SR * .07)))), int(i * n / 9)) * rng.uniform(.5, 1) for i in range(9))
out("rolling", ro / np.max(np.abs(ro)) + bumps * .8, .6, True)
out("ding", mix((ping(1318, 1.1, ((1, 1), (2.0, .3), (2.76, .35), (5.4, .15)), 1.3), 0), (ping(1976, 1.1, ((1, 1), (2.76, .3), (5.4, .12)), 1.3) * .8, .09)), .5)
out("spring", (np.sin(2 * np.pi * np.cumsum(170 + 90 * np.sin(2 * np.pi * 21 * t(.8)) * np.exp(-t(.8) * 5) + 120 * np.exp(-t(.8) * 9)) / SR) + .4 * np.sin(2 * np.pi * np.cumsum(340 + 180 * np.sin(2 * np.pi * 21 * t(.8)) * np.exp(-t(.8) * 5)) / SR)) * env(int(SR * .8), .003, .55, 3), .7)

# --- 0.11: the kid's room
def key(m, sec=1.1): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) * np.exp(-x * 3.4) + .42 * np.sin(2 * np.pi * f * 2.02 * x) * np.exp(-x * 6) + .24 * np.sin(2 * np.pi * f * 3.96 * x) * np.exp(-x * 11) + .10 * np.sin(2 * np.pi * f * 6.7 * x) * np.exp(-x * 18)) * np.minimum(1, np.arange(len(x)) / 40)  # a toy piano has rods, no strings
def box(m, sec=1.8): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) * np.exp(-x * 2.8) + .20 * np.sin(2 * np.pi * f * 3.0 * x) * np.exp(-x * 7) + .10 * np.sin(2 * np.pi * f * 5.9 * x) * np.exp(-x * 12)) * np.minimum(1, np.arange(len(x)) / 40)
out("toy_note", mix((key(72, 1.3), 0), (burst(900, 5000, .02, .008) * .35, 0)), .6)
sz = noise(1.3); out("sizzle", hp(sz, 3000) * np.minimum(1, t(1.3) / .08) * np.exp(-t(1.3) * 2.0) * .5 + crackle(1.3, 46, 1500, 9000) * np.exp(-t(1.3) * 1.4) * .5, .5)
out("tock", mix((ping(620, .10, ((1, 1), (2.7, .5), (5.1, .2)), .22), 0), (burst(1500, 6000, .02, .008) * .5, 0)), .4)
def sniffs(n): return mix(*[(bp(noise(.09), 1100, 5200) * np.sin(np.pi * np.linspace(0, 1, int(SR * .09))) ** 1.5 * (1 - .12 * i), i * .13) for i in range(n)])
out("sniff", sniffs(4), .35)
gu = noise(.26); out("nom", mix((sweep(180, 420, .10, .7) * env(int(SR * .10), .004, .09), 0), (bp(gu, 300, 1800) * env(len(gu), .01, .09) * .8, .02), (sweep(360, 130, .14, .6) * env(int(SR * .14), .006, .10), .11), (burst(200, 900, .05, .02) * .8, .24)), .7)
def pip(f0, f1, d): x = t(d); f = (f0 + (f1 - f0) * np.sin(np.pi * np.clip(x / d, 0, 1)) ** .8) * (1 + .018 * np.sin(2 * np.pi * 38 * x)); ph = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(ph) + .35 * np.sin(2 * ph) + .12 * np.sin(3 * ph)) * np.sin(np.pi * np.clip(x / d, 0, 1)) ** .5
out("hamster", mix((pip(1500, 2300, .11), 0), (pip(1700, 2700, .15) * .9, .13)), .5)
out("squeal", mix((pip(1300, 3000, .42), 0), (bp(noise(.42), 2500, 8000) * np.sin(np.pi * np.linspace(0, 1, int(SR * .42))) * .10, 0)), .55)
out("grumble", lp(sum(np.sin(2 * np.pi * np.cumsum(k * (92 + 26 * np.sin(2 * np.pi * 2.1 * t(.9)) + 20 * np.sin(2 * np.pi * 19 * t(.9)))) / SR) / k for k in range(1, 9)), 1300) * np.sin(np.pi * np.linspace(0, 1, int(SR * .9))) ** .6, .6)
sp2 = noise(.13); out("spit", mix((bp(sp2, 700, 5200) * env(len(sp2), .003, .05), 0), (sweep(900, 260, .09, .6) * env(int(SR * .09), .002, .06) * .7, 0)), .6)
inn = noise(1.7); out("inhale", bp(inn, 260, 2600) * np.linspace(.05, 1, len(inn)) ** 1.6 * np.minimum(1, (len(inn) - np.arange(len(inn))) / (.08 * SR)) + .5 * lp(inn, 420) * np.linspace(0, 1, len(inn)) ** 2, .6)
out("crack", mix((burst(700, 7000, .10, .03) * 1.5, 0), (sweep(520, 180, .10, .5) * env(int(SR * .10), .001, .05), 0), *[(burst(1800, 9000, .03, .010) * .7, rng.uniform(.03, .22)) for i in range(7)]), .8)
n = int(SR * 1.6); x = np.arange(n) / SR; whirr = sum(a * np.sin(2 * np.pi * f * x + p) for f, a, p in ((130, 1, 0), (260, .55, 1), (390, .5, 2), (780, .35, .3), (1560, .16, 1.1))) * (1 + .25 * np.sin(2 * np.pi * 32.5 * x)); gears = bp(rng.normal(0, 1, n * 2), 900, 4200)[n:]; gears = gears * np.linspace(0, 1, n) + bp(rng.normal(0, 1, n * 2), 900, 4200)[:n] * np.linspace(1, 0, n)
out("engine", whirr / np.max(np.abs(whirr)) + .22 * gears / np.max(np.abs(gears)) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 65 * x))), .55, True)
out("wind_up", mix(*[(ping(1500 + 40 * i, .05, ((1, 1), (2.3, .5)), .12) * .6 + 0, i * .055) for i in range(14)], (burst(900, 5000, .03, .01), .80)), .4)
out("school", mix(*[(ping(1046 if i % 2 == 0 else 1244, .16, ((1, 1), (2.76, .5), (5.4, .3)), .5), i * .062) for i in range(16)]), .4)

# Mom's song again. This time it is eight in the morning and it comes out of a toy box. 104 bpm.
s = Song(104, 16)
ch = {"D": (38, (62, 66, 69)), "G": (43, (62, 67, 71)), "A": (45, (61, 64, 69)), "Bm": (47, (62, 66, 71)), "Em": (40, (59, 64, 67)), "F#": (42, (61, 66, 70))}
walk = [("D", "D"), ("D", "G"), ("G", "D"), ("A", "D"), ("D", "Bm"), ("A", "G"), ("G", "D"), ("A", "D"), ("Bm", "Bm"), ("G", "D"), ("Em", "Em"), ("A", "A"), ("D", "Bm"), ("A", "G"), ("G", "D"), ("A", "D")]
for b, pair in enumerate(walk):
    for half, name in enumerate(pair):
        root, notes = ch[name]; at = b * 4 + half * 2
        s.put(bass(midi(root), .3), at, .75); s.put(bass(midi(root + 7 if root < 44 else root - 5), .25), at + 1, .45)
        for k, i in enumerate((0, 1, 2, 1)): s.put(key(notes[i] + 12, .5), at + k * .5, .075 if k else .10, .004)
    for q in range(8): s.put(brush(.04, 6000, 13000), b * 4 + q * .5 + (.06 if q % 2 else 0), .07 if q % 2 else .035)
    s.put(block(1050), b * 4 + 1, .10); s.put(block(790), b * 4 + 3, .10)
    if b % 4 == 3: s.put(block(1050), b * 4 + 2.5, .09); s.put(block(1240), b * 4 + 3.5, .09)
part = [[(0, 69), (1, 74), (1.5, 73), (2, 71), (3, 69)], [(0, 66), (1, 69), (1.5, 66), (2, 67)], [(0, 67), (1, 71), (1.5, 69), (2, 66), (3, 64)], [(0, 62), (1, 64), (1.5, 62), (2, 66)],
    [(0, 69), (1, 74), (1.5, 76), (2, 74), (3, 71)], [(0, 73), (1, 69), (1.5, 73), (2, 71)], [(0, 71), (1, 73), (1.5, 74), (2, 69), (3, 66)], [(0, 64), (1, 61), (1.5, 64), (2, 62)],
    [(0, 78), (.5, 78), (1, 74), (2, 73), (2.5, 74), (3, 71)], [(0, 74), (.5, 71), (1, 67), (2, 69)], [(0, 79), (.5, 79), (1, 76), (2, 74), (2.5, 76), (3, 71)], [(0, 73), (.5, 76), (1, 79), (2, 81)],
    [(0, 69), (1, 74), (1.5, 76), (2, 74), (3, 71)], [(0, 73), (1, 69), (1.5, 73), (2, 71)], [(0, 71), (1, 73), (1.5, 74), (2, 69), (3, 66)], [(0, 64), (1, 61), (1.5, 64), (2, 62)]]
for b, notes in enumerate(part):
    for beat, m in notes: s.put(box(m + 12), b * 4 + beat, .34, .005); s.put(key(m, .8), b * 4 + beat, .13, .003)
    if b in (3, 7, 11): 
        for i, m in enumerate((86, 90, 93)): s.put(box(m, 1.0), b * 4 + 3 + i / 3, .10)
out("music_room", s.finish(1.3, .20, 5200), .62, True)

# The hamster. Somebody with very short legs is in a very big hurry. 176 bpm.
def xylo(m, sec=.35): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) * np.exp(-x * 13) + .30 * np.sin(2 * np.pi * f * 3.0 * x) * np.exp(-x * 26) + .10 * np.sin(2 * np.pi * f * 6.1 * x) * np.exp(-x * 40)) * np.minimum(1, np.arange(len(x)) / 25)
def tuba(m, sec): x = t(sec); f = midi(m) * (1 + .05 * np.exp(-x * 40)); ph = 2 * np.pi * np.cumsum(f) / SR; return lp(sum(np.sin(k * ph) / k ** 1.1 for k in range(1, 9)), 620) * np.minimum(1, np.arange(len(x)) / 300) * np.minimum(1, (len(x) - np.arange(len(x))) / 900) * np.exp(-x * 2.2)
s = Song(176, 16)
road = [("Gm", 43, 38, (70, 74, 79)), ("Gm", 43, 38, (70, 74, 79)), ("D7", 38, 45, (69, 72, 78)), ("Gm", 43, 38, (70, 74, 79)), ("Cm", 36, 43, (67, 72, 75)), ("Gm", 43, 38, (70, 74, 79)), ("D7", 38, 45, (69, 72, 78)), ("Gm", 43, 38, (70, 74, 79)),
    ("Bb", 46, 41, (70, 74, 77)), ("F", 41, 48, (69, 72, 77)), ("Bb", 46, 41, (70, 74, 77)), ("F", 41, 48, (69, 72, 77)), ("Eb", 39, 46, (70, 75, 79)), ("Gm", 43, 38, (70, 74, 79)), ("A7", 45, 40, (69, 73, 79)), ("D7", 38, 45, (69, 72, 78))]
run = ["79 78 79 81 82 81 82 84", "86 84 82 81 79 .. 74 ..", "78 77 78 79 81 79 78 76", "74 76 78 81 79 .. .. ..", "84 83 84 86 87 86 84 82", "82 81 82 84 86 84 82 81", "81 79 78 76 74 76 78 81", "79 .. 74 .. 79 .. .. ..",
    "82 .. 86 .. 89 87 86 84", "84 86 84 81 77 .. .. ..", "82 .. 86 .. 89 87 86 89", "93 91 89 87 86 84 81 77", "91 89 87 86 87 86 84 82", "86 84 82 81 82 81 79 78", "79 81 82 85 88 85 82 79", "78 81 84 86 90 .. 86 .."]
for b, (name, root, fifth, notes) in enumerate(road):
    for q in range(4): s.put(tuba(root if q % 2 == 0 else fifth, .24), b * 4 + q, .46 if q % 2 == 0 else .34); [s.put(pluck(midi(m), .11, .486, 4200), b * 4 + q + .5, .16) for m in notes]; s.put(brush(.05, 3000, 11000), b * 4 + q + .5, .14)
    s.put(sweep(120, 50, .08) * env(int(SR * .08), .002, .07), b * 4, .5); s.put(sweep(120, 50, .08) * env(int(SR * .08), .002, .07), b * 4 + 2, .4)
    for i, word in enumerate(run[b].split()):
        if word != "..": s.put(xylo(int(word)), b * 4 + i * .5, .34 if i % 2 == 0 else .26, .002); s.put(xylo(int(word) - 12), b * 4 + i * .5, .12, .002)
    if b % 4 == 3: [s.put(block(f), b * 4 + 2 + i * .5, .20) for i, f in enumerate((900, 1200, 900, 700))]
out("music_hamster", s.finish(.8, .11, 6000), .66, True)
