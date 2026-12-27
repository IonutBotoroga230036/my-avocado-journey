"""Version 0.11.1 and later: the sounds that came with the new films and with chapter 4.
python build_audio_rooms.py ../assets/audio [names...]
Placeholders, like everything else here. Replace any .wav with a real recording of the same name."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sound_kit import *
import sound_kit
OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/audio"
ONLY = sys.argv[2:]
SOUNDS = {}
def sound(f): SOUNDS[f.__name__] = f; return f


@sound
def plop():
    """A seed goes into a glass of water. Small, round, and not loud at all."""
    drop = mix((sweep(380, 760, .055, .7) * env(int(SR * .055), .004, .05), 0), (sweep(300, 1150, .10, .5) * env(int(SR * .10), .003, .07) * .8, .05))
    rings = mix(*[(sweep(f, f * 1.5, .05, .6) * env(int(SR * .05), .004, .04) * g, at) for f, g, at in ((620, .22, .20), (820, .16, .29), (540, .12, .41), (900, .07, .55))])
    return room(lp(mix((drop, 0), (rings, 0)), 2600), .5, .10, 2500), .34, False


def burst(lo, hi, sec, d, a=.001): n = noise(sec); return bp(n, lo, hi) * env(len(n), a, d)


@sound
def skid():
    """Four tires on a wooden floor. They do not like it."""
    n = int(SR * 1.5); x = np.arange(n) / SR; fall = np.interp(x, [0, .15, 1.1, 1.5], [1.0, 1.06, .82, .62]); wob = 1 + .02 * np.sin(2 * np.pi * 23 * x) + .012 * np.cumsum(rng.normal(0, 1, n)) / np.sqrt(np.arange(1, n + 1))
    cry = sum(a * np.sin(2 * np.pi * np.cumsum(f * fall * wob) / SR + p) for f, a, p in ((910, 1, 0), (1388, .7, 1), (1822, .35, 2), (2710, .2, .4))); cry *= .6 + .4 * np.sign(np.sin(2 * np.pi * np.cumsum(31 * fall) / SR))
    rub = bp(rng.normal(0, 1, n), 700, 3600); e = np.interp(x, [0, .03, .5, 1.2, 1.5], [0, 1, .85, .5, 0]); return (lp(cry, 3800) * .5 + rub * .8) * e, .5, False


@sound
def clang():
    """A spoon stops a wheel."""
    ring = ping(1180, 1.6, ((1, 1), (1.52, .55), (2.31, .5), (3.17, .3), (4.6, .2)), 1.7); return room(mix((ring * .8, .004), (burst(900, 6000, .05, .012) * 1.5, 0), (sweep(170, 60, .16) * env(int(SR * .16), .001, .11) * 1.6, 0)), .9, .14), .75, False


@sound
def shing():
    """Out of its place, like a sword."""
    n = int(SR * .75); x = np.arange(n) / SR; up = np.interp(x, [0, .14, .75], [0, 1, 1]); tone = sum(a * np.sin(2 * np.pi * f * (1 + .02 * np.minimum(x / .14, 1)) * x) for f, a in ((3120, 1), (4480, .7), (6240, .5), (8100, .25)))
    return (tone * .4 * np.exp(-np.maximum(x - .12, 0) * 7) + bp(rng.normal(0, 1, n), 4500, 12000) * .5 * np.exp(-((x - .10) / .05) ** 2)) * up, .4, False


@sound
def wobble():
    """Something round and heavy falls over, and takes its time."""
    parts = []; at = 0.0; gap = .30; k = 0
    while gap > .035: parts.append(((sweep(150 + k * 5, 70, .09) * env(int(SR * .09), .001, .07) + burst(250, 1500, .09, .02) * .5) * (.95 - .035 * k), at)); at += gap; gap *= .82; k += 1
    parts.append((sweep(110, 42, .30) * env(int(SR * .30), .002, .2) * 1.6 + lp(noise(.30), 500) * env(int(SR * .30), .002, .12), at)); return room(mix(*parts), .7, .12, 1800), .75, False


# Mom's song. Sixteen bars of three, see build_audio.py.
SONG = [(69, 2), (74, 1), (73, 1), (71, 1), (69, 1), (66, 2), (69, 1), (67, 3), (67, 2), (71, 1), (69, 1), (66, 1), (64, 1), (62, 2), (64, 1), (66, 3),
        (69, 2), (74, 1), (76, 1), (74, 1), (71, 1), (73, 2), (69, 1), (71, 3), (71, 1), (73, 1), (74, 1), (69, 2), (66, 1), (64, 2), (61, 1), (62, 3)]
UNDER = [(66, 2), (69, 1), (69, 1), (67, 1), (66, 1), (62, 2), (66, 1), (62, 3), (62, 2), (67, 1), (66, 1), (62, 1), (61, 1), (57, 2), (61, 1), (62, 3),
         (66, 2), (69, 1), (71, 1), (71, 1), (67, 1), (69, 2), (66, 1), (67, 3), (67, 1), (69, 1), (71, 1), (66, 2), (62, 1), (61, 2), (57, 1), (57, 3)]
CHORDS = [(50, 57, 62, 66), (47, 54, 59, 62), (54, 57, 62), (43, 55, 59, 62), (40, 55, 59, 64), (45, 52, 57, 61), (47, 54, 59, 62), (50, 57, 62, 66),
          (50, 57, 62, 66), (43, 55, 59, 62), (45, 52, 57, 61), (47, 54, 59, 62), (43, 55, 59, 62), (45, 54, 57, 62), (45, 55, 57, 61), (50, 57, 62, 66)]
def felt(m, sec=2.6):
    x = t(sec); f = midi(m); y = sum(a * np.sin(2 * np.pi * f * k * (1 + .0004 * k * k) * x) * np.exp(-x * (1.1 + k * .9)) for k, a in ((1, 1), (2, .38), (3, .16), (4, .07), (5, .03))); return lp(y * env(len(x), .012, sec * 1.2, 2.2), 2600)
def breath(m, sec):
    """A clarinet that has just woken up."""
    n = int(SR * (sec + .18)); x = np.arange(n) / SR; f = midi(m) * (1 + .005 * np.sin(2 * np.pi * 5.0 * x) * np.clip(x * 2.5 - .5, 0, 1)); ph = 2 * np.pi * np.cumsum(f) / SR
    return lp(np.sin(ph) + .05 * np.sin(2 * ph) + .30 * np.sin(3 * ph) + .11 * np.sin(5 * ph) + .02 * rng.normal(0, 1, n), 2400) * np.minimum(1, x / .06) * np.clip((n / SR - x) / .16, 0, 1) * (.8 + .2 * np.exp(-x * 2))
def pad(m, sec): x = t(sec); f = midi(m); y = sum(np.sin(2 * np.pi * f * k * x * (1 + .0012 * d)) / k for k in (1, 2, 3) for d in (-1, 1)); return lp(y * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .7, 900)


@sound
def reunion():
    """One of them starts the song. The other one knows how it goes on. 100 bpm."""
    s = Song(100, 16, 3); b = .6; at = 0
    for i, (m, d) in enumerate(SONG):
        bar = at // 3
        if bar < 4: s.put(felt(m, 2.8), at, .60, .006)
        elif bar < 8: s.put(breath(m, d * b), at, .30, .006); s.put(felt(m - 12, 2.2), at, .10)
        else: s.put(felt(m, 2.8), at, .52, .004); s.put(breath(UNDER[i][0], UNDER[i][1] * b), at, .24, .006); s.put(ping(midi(m + 12), 1.3, ((1, 1), (3.9, .18)), 1.4), at, .07)
        at += d
    for bar, ch in enumerate(CHORDS):
        if bar < 3: continue
        g = np.interp(bar, [3, 8, 12, 15], [.25, .75, 1.0, .9]); low = ch[0] - (12 if ch[0] > 48 else 0)
        s.put(felt(low, 3.2), bar * 3, .42 * g)
        for m in ch[1:]: s.put(pad(m, b * 3.5), bar * 3, .075 * g)
        if bar >= 8:
            for i, m in enumerate(ch[1:]): s.put(felt(m, 2.0), bar * 3 + 1 + i * .5, .15)
    return s.finish(2.0, .30, 3200), .66, True


# ================================================================== chapter 4
def whole(f, sec): return round(f * sec) / sec  # so many full waves that nobody hears where the loop begins


@sound
def vacuum():
    """The motor. It is on all day, so it had better not be annoying."""
    sec = 2.4; n = int(SR * sec); x = np.arange(n) / SR; y = sum(a * np.sin(2 * np.pi * whole(f, sec) * x + p) for f, a, p in ((172, 1, 0), (344, .55, 1), (516, .35, 2), (691, .20, 0), (1032, .10, 1), (1377, .05, 0)))
    y *= 1 + .10 * np.sin(2 * np.pi * whole(11, sec) * x); long = np.concatenate([rng.normal(0, 1, n)] * 3); air = bp(long, 500, 2600)[n:2 * n]; low = bp(long, 90, 260)[n:2 * n]
    return lp(np.concatenate([y * .30 + air * .20 + low * .5] * 3), 3200)[n:2 * n], .40, True


def syllable(f, sec, vowel, bend=0.0):
    n = int(SR * sec); x = np.arange(n) / SR; ph = 2 * np.pi * np.cumsum(f * (1 + bend * x / sec)) / SR; buzz = sum(np.sin(k * ph) / k ** .8 for k in range(1, 14)); y = sum(g * bp(buzz, c * .86, c * 1.16) for c, g in vowel)
    return y * np.minimum(1, x / .008) * np.clip((sec - x) / .02, 0, 1)
A_, E_, I_, O_ = ((760, 1), (1220, .6), (2600, .2)), ((520, 1), (1900, .5), (2550, .25)), ((310, 1), (2250, .55), (3000, .2)), ((480, 1), (860, .7), (2500, .1))
def talk(notes, vowels, step=.115):
    return mix(*[(syllable(midi(m), step * (1.5 if i == len(notes) - 1 else .82), vowels[i % len(vowels)], .0 if i < len(notes) - 1 else -.06), i * step) for i, m in enumerate(notes)])
@sound
def robot_0(): return room(talk((62, 62, 66, 62, 69), (E_, A_, I_, O_)), .3, .08), .42, False
@sound
def robot_1(): return room(talk((66, 64, 62, 62, 57), (A_, E_, O_, I_)), .3, .08), .42, False
@sound
def robot_2(): return room(talk((62, 66, 69, 69, 66, 62), (O_, I_, E_, A_)), .3, .08), .42, False


def chip(m, sec=.5, w=.5):
    x = t(sec); y = sum(np.sin(2 * np.pi * midi(m) * k * x) * np.sin(np.pi * k * w) / k for k in range(1, 12)); return lp(y * env(len(x), .003, sec * .8), 4200)


@sound
def boot():
    """Good afternoon."""
    return room(mix(*[(note, i * .13) for i, m in enumerate((62, 66, 69, 74)) for note in (chip(m, .34) * .8, ping(midi(m + 12), .6, ((1, 1), (3, .12))) * .4)]), 1.0, .18), .5, False


@sound
def good_night():
    """The same four notes, and then he is asleep."""
    fall = sweep(300, 40, 1.4, .6) * env(int(SR * 1.4), .01, 1.0) * .5; return room(mix(*[(note, i * (.20 + .05 * i)) for i, m in enumerate((74, 69, 66, 62)) for note in (chip(m, .42) * .8, ping(midi(m + 12), .8, ((1, 1), (3, .12))) * .4)], (fall, .95)), 1.4, .25), .55, False


@sound
def powder():
    """Very soft, and then it is everywhere."""
    n = int(SR * 1.6); x = np.arange(n) / SR; return lp(rng.normal(0, 1, n), 900) * np.exp(-x * 7) * np.minimum(1, x / .012) * 2 + bp(rng.normal(0, 1, n), 1500, 6000) * np.exp(-((x - .35) / .4) ** 2) * .16 + sweep(120, 48, 1.6) * np.exp(-x * 11), .7, False


@sound
def gulp():
    """That did not fit."""
    n = int(SR * .30); up = sweep(140, 520, .30, 1.6) * env(n, .02, .26); return room(mix((up, 0), (sweep(420, 90, .22, .7) * env(int(SR * .22), .004, .18) * 1.3, .20), (lp(noise(.12), 700) * env(int(SR * .12), .004, .08), .22)), .3, .08), .7, False


@sound
def strike():
    """Six vases at once."""
    bits = []
    for i in range(34):
        at = abs(rng.normal(0, .16)) + (.02 if i < 8 else rng.uniform(.05, .8)); f = rng.uniform(1500, 5200); bits.append((ping(f, rng.uniform(.15, .5), ((1, 1), (2.3, .5), (3.7, .3)), 1.6) * rng.uniform(.12, .5), at))
    return room(mix(*bits, (burst(200, 5000, .25, .06) * 1.6, 0), (sweep(180, 50, .3) * env(int(SR * .3), .001, .2) * 1.8, 0)), 1.0, .2, 6000), .85, False


@sound
def music_two():
    """Mom's song again. Now there are two of them, and somebody has to go first. 132 bpm."""
    s = Song(132, 16, 3); b = 60 / 132; at = 0
    def pizz(m, sec=.9): return pluck(midi(m), sec, .490, 2600)
    for i, (m, d) in enumerate(SONG):
        bar = at // 3; u = UNDER[i][0]
        if bar < 4: s.put(pizz(m), at, .62, .004); s.put(felt(m + 12, .9), at, .10)
        elif bar < 8: s.put(breath(m - 12, max(d * b * .8, .2)), at, .42, .004)
        elif bar < 12: s.put(pizz(m), at, .55, .004); s.put(breath(u - 12, max(d * b * .7, .2)), at + .5, .30, .004)
        else: s.put(pizz(m), at, .52, .004); s.put(breath(u, max(d * b * .85, .2)), at, .26, .004); s.put(ping(midi(m + 12), .8, ((1, 1), (3.9, .18)), 1.6), at, .06)
        at += d
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(pizz(low, 1.4), bar * 3, .60); s.put(felt(low, 1.2), bar * 3, .20)
        for k in (1, 2):
            for m in ch[1:4]: s.put(pizz(m, .4), bar * 3 + k, .15, .004)
        s.put(hp(noise(.05), 5000) * env(int(SR * .05), .001, .03), bar * 3 + 1, .07); s.put(hp(noise(.05), 5000) * env(int(SR * .05), .001, .03), bar * 3 + 2, .05); s.put(sweep(110, 55, .12) * env(int(SR * .12), .001, .09), bar * 3, .22)
        if bar % 4 == 3: [s.put(ping(midi(ch[-1] + 12 + k * 4), .5, ((1, 1), (3, .2)), 1.8), bar * 3 + 2 + k * .25, .05) for k in range(3)]
    return s.finish(1.0, .16, 4200), .62, True


@sound
def music_vacuum():
    """He is not angry. He is thorough. 138 bpm."""
    s = Song(138, 16, 4); b = 60 / 138
    ROOT = [45, 45, 41, 40, 45, 45, 38, 40, 41, 43, 45, 45, 38, 41, 40, 40]
    LEAD = [(81, 0), (84, 1), (83, 1.5), (81, 2), (80, 2.5), (81, 3), (76, 4), (76, 5.5), (77, 6), (76, 7), (74, 8), (77, 9), (76, 9.5), (74, 10), (72, 10.5), (71, 11), (72, 12), (76, 14),
            (81, 16), (84, 17), (83, 17.5), (81, 18), (80, 18.5), (81, 19), (88, 20), (86, 21.5), (84, 22), (83, 23), (81, 24), (84, 24.5), (83, 25), (81, 25.5), (80, 26), (77, 26.5), (76, 27), (80, 28), (83, 28.5), (80, 29), (76, 30)]
    def bass(m, sec=.26): x = t(sec); y = sum(np.sin(2 * np.pi * midi(m) * k * x) / k for k in range(1, 9)); return lp(y * env(len(x), .003, sec * .8), 900)
    def stab(m, sec=.16): return chip(m, sec, .25)
    kick = sweep(150, 44, .16, .5) * env(int(SR * .16), .001, .13); clap = bp(noise(.12), 900, 5200) * env(int(SR * .12), .001, .06); hat = hp(noise(.03), 7000) * env(int(SR * .03), .001, .018); brush = bp(noise(.20), 2500, 8000) * np.sin(np.pi * np.linspace(0, 1, int(SR * .20))) ** 2
    for bar, r in enumerate(ROOT):
        for i, (o, g) in enumerate(((0, 1), (0, .6), (12, .8), (0, .6), (7, .9), (0, .6), (12, .8), (10 if r != 40 else 4, .7))): s.put(bass(r + o - 12), bar * 4 + i * .5, .46 * g); s.put(pluck(midi(r + o), .3, .486, 1800), bar * 4 + i * .5, .14 * g)
        for k in (0, 2, 2.5 if bar % 2 else 3.75): s.put(kick, bar * 4 + k, .75)
        for k in (1, 3): s.put(clap, bar * 4 + k, .22)
        for k in range(8): s.put(hat, bar * 4 + k * .5, .13 if k % 2 else .07)
        for k in range(4): s.put(brush, bar * 4 + k + .5, .05)  # his whiskers
        third = 3 if r in (45, 38, 40) and r != 40 else 4
        for k in (.5, 1.5, 2.75): [s.put(stab(r + 12 + o), bar * 4 + k, .055) for o in (0, third, 7)]
    for turn in (0, 32):
        for m, at in LEAD:
            s.put(chip(m - (0 if turn == 0 else 0), .30, .5), turn + at, .17); s.put(ping(midi(m), .35, ((1, 1), (2, .3), (3, .1)), 1.6), turn + at, .10)
            if turn: s.put(chip(m - 5 if m not in (80, 83) else m - 4, .26, .25), turn + at, .09)
    for bar in (3, 7, 11, 15):  # "beep"
        for k in range(3): s.put(ping(1480, .10, ((1, 1), (2, .2))), bar * 4 + 3 + k * .25, .06)
    y = s.finish(.6, .10, 5000); y = y / abs(y).max()
    return np.tanh(1.7 * y), .66, True  # as loud as the other tunes, without a higher peak


# ================================================================== chapter 5
@sound
def clap():
    """High five."""
    return room(mix((burst(900, 5200, .10, .018, .0005) * 1.8, 0), (burst(500, 2400, .08, .02) * .9, .006), (sweep(260, 140, .05) * env(int(SR * .05), .001, .03) * .5, 0)), .45, .14, 5200), .62, False


@sound
def chop():
    """Her biggest knife, on a wooden board."""
    n = int(SR * .30); x = np.arange(n) / SR; wood = sum(a * np.sin(2 * np.pi * f * x) * np.exp(-x * d) for f, a, d in ((142, 1, 22), (236, .7, 30), (418, .45, 44), (905, .22, 70)))
    ring = sum(a * np.sin(2 * np.pi * f * x) * np.exp(-x * 26) for f, a in ((2380, .5), (3710, .35), (5240, .2))); wet = burst(1400, 6400, .10, .016) * .9
    return room(mix((wood * 1.5, .004), (ring * .22, .004), (wet, 0), (sweep(190, 58, .12) * env(int(SR * .12), .001, .08) * 1.3, .004)), .4, .12, 4200), .80, False


@sound
def stream():
    """Water falls into water. It is on for minutes, so it stays soft."""
    sec = 2.6; n = int(SR * sec); long = np.concatenate([rng.normal(0, 1, n)] * 3); y = bp(long, 300, 1500) * .7 + bp(long, 1800, 5200) * .22; x = np.arange(3 * n) / SR
    drops = np.zeros(n)
    for _ in range(70):
        at = rng.integers(0, n - 2400); f = rng.uniform(480, 1500); m = 1500; k = np.arange(m) / SR; drops[at:at + m] += np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.6, m)) / SR) * np.exp(-k * 120) * rng.uniform(.05, .22)
    y *= 1 + .12 * np.sin(2 * np.pi * whole(3, sec) * x); return y[n:2 * n] * .5 + drops, .30, True


@sound
def gurgle():
    """Somebody has pulled the plug."""
    n = int(SR * 2.2); y = np.zeros(n)
    for k in range(46):
        at = int(n * (k / 46) ** .85 * .9); f = rng.uniform(110, 330) * (1 + .4 * k / 46); m = int(SR * rng.uniform(.05, .13)); x = np.arange(m) / SR; m = min(m, n - at); b = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.9, m)) / SR) * np.sin(np.pi * np.linspace(0, 1, m)) ** .6; y[at:at + m] += b * rng.uniform(.4, 1)
    air = bp(noise(2.2), 200, 900) * np.interp(np.arange(n) / SR, [0, .3, 1.6, 2.2], [0, .3, .5, 0]); return room(lp(y, 1500) + air * .5, .7, .14, 1800), .60, False


@sound
def blender():
    """The motor. How fast it turns is up to the pitch."""
    sec = 2.0; n = int(SR * sec); x = np.arange(n) / SR; base = whole(118, sec)
    y = sum(a * np.sin(2 * np.pi * base * k * x + p) for k, a, p in ((1, .7, 0), (2, 1, .4), (3, .5, 1), (4, .55, 2), (6, .32, 0), (8, .22, 1), (12, .12, 2), (16, .07, 0)))
    y *= 1 + .22 * np.sin(2 * np.pi * whole(29.5, sec) * x); long = np.concatenate([rng.normal(0, 1, n)] * 3); whirr = bp(long, 1200, 4200)[n:2 * n] * (1 + .5 * np.sin(2 * np.pi * whole(59, sec) * x)); return lp(np.concatenate([y * .34 + whirr * .16] * 3), 4600)[n:2 * n], .46, True


@sound
def jam():
    """Something in there is harder than she is."""
    parts = []; at = 0.0
    for k in range(9): f = 300 - k * 14; parts.append(((burst(400, 3800, .07, .02) * 1.6 + np.pad(ping(f * 2.7, .07, ((1, 1), (2.3, .6), (4.1, .3))), (0, 0))[:int(SR * .07)] * .6) * (1 - k * .05), at)); at += .045 + k * .014
    grind = np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(np.arange(int(SR * .9)) / SR, [0, .2, .9], [240, 120, 46])) / SR)); grind = bp(grind, 120, 2200) * np.interp(np.linspace(0, 1, len(grind)), [0, .05, .7, 1], [0, 1, .7, 0])
    return room(mix(*parts, (grind * .8, .05), (sweep(120, 40, .35) * env(int(SR * .35), .001, .25) * 1.6, at)), .8, .16, 4200), .78, False


@sound
def lid():
    """A steel lid lands on stone, and takes a while to lie still."""
    parts = []; at = 0.0; gap = .24; k = 0
    while gap > .022: parts.append((ping(720 + 14 * k, .30, ((1, 1), (1.7, .7), (2.9, .5), (4.4, .3)), 2.2) * (.95 - .03 * k) + 0, at)); at += gap; gap *= .84; k += 1
    return room(mix(*parts), 1.0, .2, 6500), .52, False


@sound
def wind():
    """All of it wants to go in there."""
    sec = 3.0; n = int(SR * sec); x = np.arange(n) / SR; long = np.concatenate([rng.normal(0, 1, n)] * 3); low = bp(long, 140, 480)[n:2 * n]; mid = bp(long, 500, 1100)[n:2 * n]; high = bp(long, 1500, 3000)[n:2 * n]
    a = .6 + .4 * np.sin(2 * np.pi * whole(.7, sec) * x); b = .6 + .4 * np.sin(2 * np.pi * whole(1.0, sec) * x + 2); howl = np.sin(2 * np.pi * np.cumsum(whole(310, sec) + 50 * np.sin(2 * np.pi * whole(.67, sec) * x)) / SR) * .10
    return low * a * 1.1 + mid * b * .5 + high * a * .10 + howl * b, .46, True


@sound
def zap():
    """The fuse."""
    n = int(SR * .5); x = np.arange(n) / SR; hum = np.sign(np.sin(2 * np.pi * 50 * x)) * .3 + np.sign(np.sin(2 * np.pi * 150 * x)) * .2; gate = (rng.random(n // 220 + 1) > .4).repeat(220)[:n]
    return room(mix((bp(hum + noise(.5) * .8, 300, 7000) * gate * env(n, .001, .3), 0), (burst(800, 9000, .06, .012) * 2, 0), (sweep(900, 60, .10, .4) * env(int(SR * .10), .001, .07), .01)), .6, .16, 7000), .72, False


def sung(notes, vowels, step):
    """Somebody who has been waiting for an audience for eleven years."""
    parts = []; at = 0.0
    for i, (m, d) in enumerate(notes):
        sec = d * step; n = int(SR * (sec + .05)); x = np.arange(n) / SR; vib = 1 + .013 * np.sin(2 * np.pi * 6.2 * x) * np.clip(x * 9 - .4, 0, 1); f = midi(m) * vib * (1 - .06 * np.exp(-x * 38)); ph = 2 * np.pi * np.cumsum(f) / SR; src = sum(np.sin(ph * k) / k ** .9 for k in range(1, 15)); a, b = vowels[i % len(vowels)]
        y = bp(src, a * .82, a * 1.22) * 1.0 + bp(src, b * .86, b * 1.16) * .55 + src * .05; parts.append((y * np.minimum(1, x / .018) * np.clip((n / SR - x) / .05, 0, 1), at)); at += sec
    return room(mix(*parts), .5, .20, 5200)
AH, EH, OH, OO, EE = (760, 1240), (560, 1880), (500, 880), (360, 760), (330, 2300)


@sound
def diva_0(): return sung(((74, 1), (78, 1), (81, 2.4)), (AH, EH, AH), .13), .44, False
@sound
def diva_1(): return sung(((81, 1), (79, .8), (76, .8), (74, 1.8)), (OH, EE, AH, OO), .13), .44, False
@sound
def diva_2(): return sung(((76, .7), (76, .7), (80, .8), (83, 2.6)), (EE, EH, OH, AH), .12), .44, False


def reed(m, sec, bite=.5):
    """A bandoneon, or something that would like to be one."""
    n = int(SR * (sec + .06)); x = np.arange(n) / SR; f = midi(m); y = sum(sum(np.sin(2 * np.pi * f * d * k * x + k) for d in (1.0, 1.0035)) * a for k, a in ((1, 1), (2, .55), (3, .62), (4, .28), (5, .33), (6, .12), (7, .18), (9, .08))); push = np.interp(x, [0, .02, .10, max(sec * .8, .11), sec + .06], [0, 1, 1 - bite * .5, .75, 0]); return lp(y * push * .3, 3400)


@sound
def music_dinner():
    """Mom's song once more, this time with a guitar, a marimba and everything that lies in the drawer. A huapango: three and six at the same time. 176 bpm."""
    s = Song(176, 32, 3); b = 60 / 176; at = 0
    def guitar(m, sec=.5): return pluck(midi(m), sec, .492, 3400)
    def marimba(m, sec=.7): x = t(sec); f = midi(m); return (np.sin(2 * np.pi * f * x) * np.exp(-x * 6) + .35 * np.sin(2 * np.pi * f * 3.93 * x) * np.exp(-x * 17) + .12 * np.sin(2 * np.pi * f * 9.2 * x) * np.exp(-x * 40)) * np.minimum(1, x / .002)
    shake = hp(noise(.06), 6200) * np.sin(np.pi * np.linspace(0, 1, int(SR * .06))) ** 2; spoon = ping(2350, .10, ((1, 1), (1.51, .6), (2.7, .3)), 3.0); pot = ping(410, .30, ((1, 1), (2.32, .5), (4.2, .3)), 2.0); board = burst(300, 2600, .05, .014) + sweep(210, 90, .05) * env(int(SR * .05), .001, .03)
    for i, (m, d) in enumerate(SONG + SONG):
        bar = at // 3; u = (UNDER + UNDER)[i][0]
        if bar < 8 or 12 <= bar < 16 or bar >= 24:
            s.put(marimba(m), at, .46, .004)
            if d >= 2: s.put(marimba(m), at + d - .5, .20, .004)
            if bar >= 12: s.put(marimba(u), at, .28, .004)
            if bar >= 28: s.put(breath(u, max(d * b * .85, .16)), at, .16, .004)
        elif bar < 12: s.put(breath(m - 12, max(d * b * .85, .16)), at, .50, .004); s.put(marimba(u), at + .5, .20, .004)
        else:  # the guitar wants to have a go
            s.put(guitar(m, .9), at, .60, .004); s.put(guitar(m - 12, .7), at + .02, .30, .004)
            if d >= 2: s.put(guitar(m, .4), at + 1, .26); s.put(guitar(m, .4), at + 1.5, .30)
        at += d
    for bar, ch in enumerate(CHORDS + CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(guitar(low, 1.0), bar * 3, .62); s.put(guitar(low + (7 if bar % 2 else 12), .7), bar * 3 + (1.5 if bar % 2 == 0 else 2), .34)
        for k, g in ((0, .10), (.5, .16), (1.0, .20), (1.5, .11), (2.0, .20), (2.5, .15)):  # down, down-up, down-up
            for j, m in enumerate(ch[1:4]): s.put(guitar(m, .28), bar * 3 + k + j * .02, g, .003)
        for k in range(6): s.put(shake, bar * 3 + k * .5, .15 if k in (0, 3) else .07)
        for k in ((0, 1.5) if bar % 2 == 0 else (0, 1, 2)): s.put(board, bar * 3 + k, .26)
        if bar % 2 or bar >= 24: s.put(spoon, bar * 3 + 2.5, .10); s.put(spoon, bar * 3 + 1.5, .07)
        if bar % 4 == 3: s.put(pot, bar * 3 + 2, .16)
    return s.finish(.8, .13, 5200), .62, True


@sound
def music_blender():
    """A tango. She has been practising it in the cupboard. 146 bpm."""
    s = Song(146, 16, 4); b = 60 / 146
    ROOT = [45, 45, 40, 40, 40, 40, 45, 45, 38, 38, 45, 45, 41, 41, 40, 40]; THIRD = {45: (0, 3, 7), 40: (0, 4, 7, 10), 38: (0, 3, 7), 41: (0, 4, 7)}
    LEAD = [(76, 0, 1.5), (75, 1.5, .5), (76, 2, .5), (81, 2.5, 1.5), (79, 4, .5), (77, 4.5, .5), (76, 5, .5), (74, 5.5, .5), (72, 6, 2), (71, 8, 1.5), (70, 9.5, .5), (71, 10, .5), (80, 10.5, 1.5), (77, 12, .5), (76, 12.5, .5), (74, 13, .5), (72, 13.5, .5), (71, 14, 2),
            (74, 16, 1.5), (73, 17.5, .5), (74, 18, .5), (83, 18.5, 1.5), (81, 20, .5), (80, 20.5, .5), (77, 21, .5), (74, 21.5, .5), (76, 22, 2), (72, 24, .5), (76, 24.5, .5), (81, 25, .5), (84, 25.5, 1.5), (83, 27, .5), (81, 27.5, .5), (80, 28, .5), (81, 28.5, .5), (76, 29, .5), (72, 29.5, .5), (69, 30, 1.4),
            (77, 32, 1.5), (76, 33.5, .5), (77, 34, .5), (81, 34.5, 1.5), (80, 36, .33), (81, 36.33, .33), (80, 36.66, .34), (77, 37, .5), (76, 37.5, .5), (74, 38, 1.8), (76, 40, 1.5), (75, 41.5, .5), (76, 42, .5), (84, 42.5, 1.5), (83, 44, .5), (81, 44.5, .5), (76, 45, .5), (72, 45.5, .5), (69, 46, 1.8),
            (69, 48, .5), (72, 48.5, .5), (77, 49, .5), (81, 49.5, .5), (84, 50, .5), (81, 50.5, .5), (77, 51, .5), (72, 51.5, .5), (76, 52, .5), (81, 52.5, .5), (84, 53, .5), (88, 53.5, 1.5), (86, 55, .5), (84, 55.5, .5), (83, 56, .5), (80, 56.5, .5), (76, 57, .5), (83, 57.5, .5), (80, 58, .5), (76, 58.5, .5), (71, 59, .5), (68, 59.5, .5), (76, 60, .5), (76, 60.5, .5), (80, 61, .5), (83, 61.5, .5), (88, 62, 1.6)]
    def bass(m, sec=.34): x = t(sec); y = sum(np.sin(2 * np.pi * midi(m) * k * x) / k ** 1.1 for k in range(1, 10)); return lp(y * env(len(x), .004, sec * .7), 1100)
    kick = sweep(140, 42, .16, .5) * env(int(SR * .16), .001, .12); snap = bp(noise(.12), 1500, 6500) * env(int(SR * .12), .001, .05); cast = burst(1700, 5200, .03, .007) * 1.4; blade = bp(noise(.5), 1800, 7000) * np.sin(np.pi * np.linspace(0, 1, int(SR * .5))) ** 3
    for bar, r in enumerate(ROOT):
        for k, o, g in ((0, 0, 1), (1.5, 0, .7), (2, 7, .8), (3, 0, .85), (3.5, 7 if r != 40 else 4, .6)): s.put(bass(r + o - 12), bar * 4 + k, .52 * g); s.put(pluck(midi(r + o), .4, .488, 2000), bar * 4 + k, .18 * g)  # habanera
        for k in (0, 1, 2, 3):
            for o in THIRD[r]: s.put(reed(r + 12 + o, .15, .9), bar * 4 + k, .085 if k != 3 else .11)
        if bar % 2: [s.put(reed(r + 12 + o, .12, .9), bar * 4 + 3.5, .09) for o in THIRD[r]]
        for k in (0, 1.5, 2, 3): s.put(kick, bar * 4 + k, .62 if k in (0, 2) else .38)
        for k in (1, 3): s.put(snap, bar * 4 + k, .20)
        for k in (.5, .75, 1.5, 2.5, 2.75, 3.5) + ((3.25, 3.75) if bar % 4 == 3 else ()): s.put(cast, bar * 4 + k, .13)
        if bar % 4 == 3: s.put(blade, bar * 4 + 2.6, .16)
    for m, at, d in LEAD:
        s.put(reed(m, d * b * .92), at, .30, .004)
        if at >= 32: s.put(reed(m - 12, d * b * .9), at, .16, .004); s.put(ping(midi(m + 12), .4, ((1, 1), (2, .2)), 1.8), at, .05)
    y = s.finish(.6, .11, 5200); y = y / abs(y).max(); return np.tanh(1.6 * y), .66, True


@sound
def goodbye():
    """The same song a last time, and they play it together. When one of them closes his eyes, the game goes on with music_alone, at the same place in the song. 69 bpm."""
    s = Song(69, 16, 3); b = 60 / 69; at = 0
    for i, (m, d) in enumerate(SONG):
        s.put(felt(m, 3.4), at, .50, .008); s.put(breath(UNDER[i][0], UNDER[i][1] * b), at, .25 * np.interp(at // 3, [0, 2, 12, 15], [.8, 1, 1, .8]), .008); at += d
    for bar, ch in enumerate(CHORDS):
        g = np.interp(bar, [0, 4, 8, 12, 15], [.55, .8, .7, .8, .55]); low = ch[0] - (12 if ch[0] > 48 else 0); s.put(felt(low, 3.8), bar * 3, .40 * g)
        for m in ch[1:]: s.put(pad(m, b * 3.4), bar * 3, .07 * g)
        for i, m in enumerate(ch[1:4]): s.put(felt(m, 2.4), bar * 3 + 1 + i * .5, .11)
    return s.finish(2.4, .34, 2900), .62, True


@sound
def music_alone():
    """And then every second line is missing. 69 bpm."""
    s = Song(69, 16, 3); b = 60 / 69; at = 0
    for i, (m, d) in enumerate(SONG):
        bar = at // 3
        if bar % 4 < 2 or bar >= 14: s.put(felt(m, 3.4), at, .46, .008)
        at += d
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(felt(low, 3.8), bar * 3, .24)
        for m in ch[1:3]: s.put(pad(m, b * 3.4), bar * 3, .045)
        if bar % 4 >= 2: s.put(felt(ch[-1], 2.6), bar * 3 + 1, .09)
    return s.finish(2.4, .36, 2600), .52, True



if __name__ == "__main__":
    for name, f in SOUNDS.items():
        if ONLY and name not in ONLY: continue
        sound_kit.rng = np.random.default_rng(sum(ord(c) for c in name)); x, peak, loop = f(); save(OUT, name, x, peak, loop); print(name, "%.1f s" % (len(x) / SR))
