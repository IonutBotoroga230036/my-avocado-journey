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
