"""Version 0.15.0: the sounds and the music of chapter 7, and of everything that comes after it.
python build_audio_soil.py ../assets/audio [names...]
Placeholders, like everything else here. Replace any .wav with a real recording of the same name."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
NAMES = sys.argv[2:]; sys.argv = sys.argv[:2]
from sound_kit import *
import sound_kit
from build_audio_rooms import SONG, UNDER, CHORDS, felt, breath, pad, burst, whole, reed
from build_audio_garden import twang, whistle
OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/audio"
SOUNDS = {}
def sound(f): SOUNDS[f.__name__] = f; return f


def spoonful(k):
    """A teaspoon goes into wet soil, and comes out again with something on it."""
    n = int(SR * .30); x = np.arange(n) / SR; grit = np.zeros(n)
    for _ in range(46 + 8 * k): m = int(SR * rng.uniform(.002, .007)); i = int(abs(rng.normal(.05, .045)) * SR); i = min(i, n - m); grit[i:i + m] += rng.uniform(-1, 1, m) * np.hanning(m) * rng.uniform(.3, 1)
    push = bp(rng.normal(0, 1, n), 180 + 40 * k, 900 + 120 * k) * np.interp(x, [0, .02, .10, .22, .30], [0, 1, .55, .12, 0]); drop = bp(rng.normal(0, 1, n), 500, 2600) * np.interp(x, [0, .13, .16, .28], [0, 0, .32, 0]) * (rng.uniform(0, 1, n) > .55); thud = sweep(150 - 12 * k, 70, .10, .6); y = push * .9 + bp(grit, 700, 5200) * 1.5 + drop * .8; y[:len(thud)] += thud * np.exp(-np.arange(len(thud)) / SR * 30) * .8
    spoon = ping(2350 + 210 * k, .16, ((1, 1), (2.31, .4)), .35); y[:len(spoon)] += spoon * .05; return y, .62, False


@sound
def dig_0(): return spoonful(0)
@sound
def dig_1(): return spoonful(1)
@sound
def dig_2(): return spoonful(2)


@sound
def rumble():
    """Somebody lifts a lid up there. And then all of Thursday comes down."""
    n = int(SR * 5.0); x = np.arange(n) / SR; g = np.interp(x, [0, .5, 1.0, 1.3, 2.6, 5.0], [0, .18, .35, 1.0, .75, 0]); low = lp(rng.normal(0, 1, n), 80) * 6 + bp(rng.normal(0, 1, n), 60, 420) * 1.6; peb = np.zeros(n)
    for _ in range(420): m = int(SR * rng.uniform(.004, .03)); i = int(rng.triangular(.9, 1.6, 4.6) * SR); i = min(i, n - m); f = rng.uniform(180, 1500); q = np.arange(m) / SR; peb[i:i + m] += (np.sin(2 * np.pi * f * q) + rng.uniform(-1, 1, m) * .6) * np.exp(-q * 130) * rng.uniform(.2, 1.2)
    return room(low * g + peb * .8, 1.0, .22, 1600), .85, False


@sound
def sprout():
    """Something very small has made up its mind."""
    n = int(SR * 1.1); y = np.zeros(n)
    for i, (m, at) in enumerate(((62, 0), (69, .09), (74, .18), (78, .27), (81, .37), (86, .50))): p = ping(midi(m), .6, ((1, 1), (2.76, .18)), .9) * (.5 + .1 * i); k = int(at * SR); y[k:k + len(p)] += p[:n - k]
    crack = burst(900, 5200, .03, .008) * .7; y[:len(crack)] += crack; return room(y, 1.2, .3, 6000), .55, False


@sound
def grow():
    """It goes up and up and up. Seven seconds."""
    sec = 7.0; n = int(SR * sec); x = np.arange(n) / SR; k = x / sec; f = 110 * 2 ** (3.0 * k ** 1.25); ph = 2 * np.pi * np.cumsum(f) / SR; y = (np.sin(ph) + .5 * np.sin(1.5 * ph) + .25 * np.sin(2 * ph)) * .22 * np.interp(k, [0, .1, .9, 1], [0, .6, 1, 0]); air = bp(rng.normal(0, 1, n), 400, 5000) * k ** 2 * .16
    for i in range(64): at = sec * (i / 64) ** .8; m = [50, 57, 62, 66, 69, 74, 78, 81][i % 8] + 12 * (i // 24); p = ping(midi(m), .5, ((1, 1), (2.76, .15)), .8) * (.14 + .16 * i / 64); j = int(at * SR); y[j:j + len(p)] += p[:max(0, n - j)][:len(p)] if j + len(p) <= n else p[:n - j]
    return room(y + air, 1.4, .3, 5000), .60, False


def wood(m, sec=.5): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) + .45 * np.sin(2 * np.pi * f * 3.93 * x) * np.exp(-x * 40) + .18 * np.sin(2 * np.pi * f * 9.2 * x) * np.exp(-x * 90)) * np.exp(-x * 9.5) * np.minimum(1, x / .003)


@sound
def music_soil():
    """Somebody digs, somebody else hums along, and he has been down here for a very long time. 84 bpm."""
    s = Song(84, 16, 4); b = 60 / 84; ROOT = [38, 38, 43, 43, 40, 45, 38, 38, 47, 47, 43, 43, 40, 45, 38, 45]; CH = {38: (0, 4, 7), 43: (0, 4, 7), 40: (0, 3, 7), 45: (0, 4, 7), 47: (0, 3, 7)}
    TUNE = [(0, 50, .5), (.5, 54, .5), (1, 57, 1), (2.5, 59, .5), (3, 57, .75), (4, 54, .5), (4.5, 57, .5), (5, 62, 1.5), (8, 59, .5), (8.5, 62, .5), (9, 59, 1), (10.5, 57, .5), (11, 55, 1), (12, 59, .5), (12.5, 57, .5), (13, 55, 2), (16, 52, .5), (16.5, 55, .5), (17, 59, 1), (18.5, 57, .5), (19, 55, .75), (20, 49, .5), (20.5, 52, .5), (21, 57, 1.5), (24, 54, 1), (25, 57, .5), (25.5, 59, .5), (26, 62, 2)]
    scoop = bp(noise(.16), 300, 2200) * np.interp(np.arange(int(SR * .16)) / SR, [0, .03, .16], [0, 1, 0]); tick = burst(1500, 4200, .03, .006)
    for bar, r in enumerate(ROOT):
        s.put(pluck(midi(r), 1.1, .493, 900), bar * 4, .80, .004); s.put(pluck(midi(r + 7), .7, .490, 900), bar * 4 + 1.5, .46, .006); s.put(pluck(midi(r), .7, .490, 900), bar * 4 + 2, .56, .004); s.put(pluck(midi(r + (4 if CH[r][1] == 4 else 3)), .7, .490, 900), bar * 4 + 3.5, .34, .006)
        for k in range(4): s.put(scoop, bar * 4 + k + (.5 if k % 2 else 0), .10 if k % 2 else .15, .008)
        for k in (0, 1.5, 2.5, 3): s.put(wood(r + 24 + CH[r][int(k * 2) % 3], .5), bar * 4 + k, .17, .006)
        if bar % 2: s.put(tick, bar * 4 + 3.75, .12)
        for m in CH[r]: s.put(pad(r + 12 + m, b * 4.4), bar * 4, .055)
    for at, m, d in TUNE:
        s.put(reed(m - 12, d * b * .9, .3), at, .20, .012); s.put(reed(m - 12, d * b * .9, .3), 32 + at, .16, .012); s.put(wood(m + 12, .7), 32 + at, .26, .006); s.put(ping(midi(m + 24), 1.0, ((1, 1), (2.76, .2)), .9), 32 + at, .035)
    return s.finish(1.6, .22, 2600), .56, True


@sound
def music_dark():
    """Nearly nothing."""
    sec = 24.0; n = int(SR * sec); x = np.arange(n) / SR; y = np.zeros(n + SR * 8)
    y[:n] += sum(a * np.sin(2 * np.pi * whole(f, sec) * x + p) * (1 + .25 * np.sin(2 * np.pi * whole(.09 + .03 * i, sec) * x + i)) for i, (f, a, p) in enumerate(((36.7, .32, 0), (55.0, .26, 1), (73.4, .12, 2), (110.2, .05, 0))))
    for at, m in ((1.0, 69), (4.6, 74), (7.2, 73), (13.0, 71), (15.6, 69), (19.4, 66)): p = felt(m, 5.0) * .34; i = int(at * SR); y[i:i + len(p)] += p; q = felt(m - 12, 5.0) * .12; y[i:i + len(q)] += q
    tail = y[n:]; y = y[:n]; y[:len(tail)] += tail; long = np.concatenate([y, y]); return room(long, 3.2, .55, 1900)[n:2 * n], .42, True


def low_song(s, b, full):
    """The song, at the very bottom of the world."""
    at = 0
    for i, (m, d) in enumerate(SONG):
        bar = at // 3; s.put(felt(m - 12, 4.4), at, .42, .010); s.put(felt(m, 4.0), at, .16, .010)
        if full: s.put(breath(UNDER[i][0] - 12, UNDER[i][1] * b), at, .10, .012)
        at += d
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(felt(low, 4.6), bar * 3, .30)
        if not full: continue
        for m in ch[1:]: s.put(pad(m - 12 if m > 60 else m, b * 3.8), bar * 3, .085)
        up = [m + 24 for m in ch[1:4]] + [ch[1] + 36, ch[2] + 36]
        for k in range(6):
            if (bar * 7 + k * 5) % 5 < 2: s.put(ping(midi(up[(k * 3 + bar * 2) % 5]), 2.6, ((1, 1), (2.76, .16)), 2.2), bar * 3 + k * .5 + .11 * (k % 3), .026, .03)


@sound
def music_down_there():
    """It isn't dark at all. 58 bpm."""
    s = Song(58, 16, 3); low_song(s, 60 / 58, True); return s.finish(3.2, .42, 2700), .54, True
@sound
def music_hands():
    """The same, and nobody else is there. It can take over from the other one at any moment."""
    s = Song(58, 16, 3); low_song(s, 60 / 58, False); return s.finish(3.2, .42, 2500), .46, True


def strings(m, sec): n = int(SR * (sec + .5)); x = np.arange(n) / SR; y = sum(np.sin(2 * np.pi * midi(m) * dt * k * x + k * j) / k ** 1.2 for j, dt in enumerate((.9975, 1.0, 1.0028)) for k in range(1, 8)); return lp(y, 2800) * np.interp(x, [0, .22, sec, sec + .5], [0, 1, .85, 0]) * .30


def years(level):
    """88 bpm. The same song three times, and every time there is more of it."""
    s = Song(88, 16, 3); b = 60 / 88; at = 0
    for i, (m, d) in enumerate(SONG):
        bar = at // 3; s.put(felt(m, 3.2), at, .46 if level < 3 else .36, .006)
        if level >= 2: s.put(breath(UNDER[i][0], UNDER[i][1] * b), at, .13, .008); s.put(ping(midi(m + 12), 1.6, ((1, 1), (3.9, .16)), 1.4), at, .05)
        if level == 3: s.put(strings(m, d * b), at, .24, .006); s.put(strings(m + 12, d * b), at, .13, .006); s.put(strings(UNDER[i][0], UNDER[i][1] * b), at, .15, .006); s.put(breath(m, d * b), at, .12, .006)
        at += d
    soft = sweep(96, 44, .20, .5) * env(int(SR * .20), .001, .13); brush = bp(noise(.12), 2600, 9000) * env(int(SR * .12), .002, .06)
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(felt(low, 3.4), bar * 3, .30)
        for m in ch[1:]: s.put(pad(m, b * 3.5), bar * 3, .05 if level < 3 else .07)
        notes = list(ch[1:]) + [ch[1] + 12, ch[2] + 12]
        if level >= 2:
            for k in range(6): s.put(pluck(midi(notes[(k * 2 + k // 4) % len(notes)] + 12), 1.0, .4965, 2800), bar * 3 + k * .5, .11)
            s.put(pluck(midi(low), 1.4, .494, 1200), bar * 3, .45)
        if level == 3:
            s.put(strings(low, b * 3), bar * 3, .25); s.put(soft, bar * 3, .50)
            for m in ch[1:]: s.put(strings(m, b * 3), bar * 3, .10)
            for k in (1, 2): s.put(brush, bar * 3 + k, .13)
            for k in range(12): s.put(pluck(midi(notes[(k * 3 + k // 4) % len(notes)] + 24), .6, .4965, 4200), bar * 3 + k * .25, .035)
            if bar % 4 == 0 and bar: s.put(lp(noise(1.6), 7000) * np.linspace(0, 1, int(SR * 1.6)) ** 3, bar * 3 - 1.6 / b, .06)
    return s.finish(2.6, .32, 4400), (.50, .56, .70)[level - 1], True


@sound
def music_years_1(): return years(1)
@sound
def music_years_2(): return years(2)
@sound
def music_years_3(): return years(3)


@sound
def music_end():
    """Everybody comes back on stage, one after the other. 126 bpm, and it swings."""
    s = Song(126, 64, 3); b = 60 / 126
    def toy(m, sec): return ping(midi(m), .9, ((1, 1), (2.92, .55), (5.6, .2)), .7)
    def robot(m, sec): n = int(SR * (sec + .02)); x = np.arange(n) / SR; return lp(np.sign(np.sin(2 * np.pi * midi(m) * x)) * .5, 2400) * np.interp(x, [0, .008, sec * .8, sec + .02], [0, 1, .8, 0])
    def bow(m, sec): n = int(SR * (sec + .05)); x = np.arange(n) / SR; f = midi(m) * (1 + .006 * np.sin(2 * np.pi * 5.8 * x)); ph = 2 * np.pi * np.cumsum(f) / SR; return lp(sum(np.sin(ph * k) / k for k in range(1, 12)) * np.interp(x, [0, .03, sec * .7, sec + .05], [0, 1, .8, 0]), 3600) * .5
    def hum(m, sec): n = int(SR * (sec + .12)); x = np.arange(n) / SR; f = midi(m) * (1 + .007 * np.sin(2 * np.pi * 5.2 * x) * np.clip(x * 3 - .4, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(ph) + .35 * np.sin(2 * ph) + .12 * np.sin(3 * ph)) * np.minimum(1, x / .05) * np.clip((n / SR - x) / .12, 0, 1)
    CAST = [(hum, 0, .22), (toy, 12, .26), (robot, 0, .10), (reed, 0, .22), (lambda m, d: twang(m - 12, max(d, .3) + .3), 0, .34), (lambda m, d: whistle(m, d), 12, .17), (bow, 0, .15), (hum, 0, .22)]
    kick = sweep(120, 48, .14, .5) * env(int(SR * .14), .001, .09); brush = bp(noise(.10), 2600, 9000) * env(int(SR * .10), .002, .05); clack = burst(1500, 4200, .035, .008)
    for rnd_ in range(4):
        at = 0
        for i, (m, d) in enumerate(SONG):
            bar = at // 3; who, up, g = CAST[(rnd_ * 2 + bar // 8) % len(CAST)]; o = rnd_ * 48 + at
            s.put(who(m + up, d * b * .93), o, g, .006)
            if rnd_ >= 1: s.put(breath(UNDER[i][0], UNDER[i][1] * b * .95), o, .09, .006)
            if rnd_ == 3:
                for who2, up2, g2 in (CAST[1], CAST[3], CAST[5]): s.put(who2(m + up2, d * b * .93), o, g2 * .55, .008)
            at += d
        for bar, ch in enumerate(CHORDS):
            o = rnd_ * 48 + bar * 3; low = ch[0] - (12 if ch[0] > 48 else 0); s.put(pluck(midi(low), .9, .4935, 1500), o, .74); s.put(kick, o, .40)
            for k in (1, 2):
                for m in ch[1:]: s.put(pluck(midi(m), .34, .487, 3300), o + k, .15, .003)
                s.put(brush, o + k + .03, .16 if k == 1 else .11)
            if bar % 2: s.put(clack, o + 2.66, .12)
            if bar % 8 == 7: s.put(pluck(midi(low + 7), .5, .492, 1500), o + 2, .5)
    y = s.finish(1.0, .16, 4600); y = y / abs(y).max(); return np.tanh(1.3 * y), .62, True


if __name__ == "__main__":
    for name, f in SOUNDS.items():
        if NAMES and name not in NAMES: continue
        sound_kit.rng = np.random.default_rng(sum(ord(c) for c in name)); globals()["rng"] = sound_kit.rng; x, peak, loop = f(); save(OUT, name, x, peak, loop); print(name, "%.1f s" % (len(x) / SR))
