"""Version 0.14.0: the sounds and the music of chapter 6. Outside, at night, and then in the rain.
python build_audio_garden.py ../assets/audio [names...]
Placeholders, like everything else here. Replace any .wav with a real recording of the same name."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
NAMES = sys.argv[2:]; sys.argv = sys.argv[:2]
from sound_kit import *
import sound_kit
from build_audio_rooms import SONG, UNDER, CHORDS, felt, breath, pad, burst, whole, reed
OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/audio"
SOUNDS = {}
def sound(f): SOUNDS[f.__name__] = f; return f


@sound
def thunder():
    """It is still a bit away. For now."""
    n = int(SR * 4.2); x = np.arange(n) / SR; low = lp(rng.normal(0, 1, n), 95) * 5.0; mid = bp(rng.normal(0, 1, n), 70, 340) * 1.4; roll = np.zeros(n)
    for at, g, d in ((0, 1.0, .5), (.28, .8, .7), (.75, .9, .9), (1.5, .6, 1.2), (2.3, .35, 1.4)): roll += g * np.exp(-np.maximum(x - at, 0) / d) * np.clip((x - at) / .06, 0, 1)
    crack = bp(rng.normal(0, 1, n), 500, 3600) * (np.exp(-x * 9) * .8 + np.exp(-np.maximum(x - .28, 0) * 12) * (x > .28) * .4); return room((low + mid) * roll * np.clip((4.2 - x) / 1.2, 0, 1) + crack * .5, 1.6, .25, 1800), .85, False


@sound
def crickets():
    """Three of them. The one on the left is a little bit out of tune."""
    sec = 6.0; n = int(SR * sec); y = np.zeros(n)
    for f, start, gap, g, pulses in ((4350, .10, .75, 1.0, 3), (4820, .42, 1.0, .55, 4), (3980, .25, 1.2, .35, 3)):
        at = start
        while at < sec - .4:
            for k in range(pulses): m = int(SR * .026); i = int((at + k * .043) * SR); x = np.arange(m) / SR; y[i:i + m] += np.sin(2 * np.pi * f * x) * np.sin(np.pi * np.linspace(0, 1, m)) * g
            at += gap
    air = np.concatenate([rng.normal(0, 1, n)] * 3); air = bp(air, 300, 1400)[n:2 * n] * .05; return y * .5 + air, .20, True


@sound
def rain():
    """On leaves, on wood, and on him."""
    sec = 5.0; n = int(SR * sec); long = np.concatenate([rng.normal(0, 1, n)] * 3); hiss = bp(long, 1500, 9000)[n:2 * n] * .5 + bp(long, 350, 1400)[n:2 * n] * .55; drops = np.zeros(n + SR)
    for _ in range(520): m = int(SR * rng.uniform(.008, .03)); i = int(rng.integers(0, n)); f = rng.uniform(700, 3200); x = np.arange(m) / SR; drops[i:i + m] += np.sin(2 * np.pi * f * (1 + 6 * x) * x) * np.exp(-x * 160) * rng.uniform(.3, 1.4)
    drops[:SR] += drops[n:]; return hiss + drops[:n] * .8, .42, True


def twang(m, sec=.7):
    """A guitar with one string too many, in an empty valley."""
    x = t(sec); y = pluck(midi(m), sec, .4965, 5200); y = np.tanh(y * 2.2) * .6; trem = 1 - .34 * (.5 + .5 * np.sin(2 * np.pi * 7.2 * x)); return hp(y * trem[:len(y)], 180)
def whistle(m, sec):
    n = int(SR * (sec + .10)); x = np.arange(n) / SR; f = midi(m) * (1 + .009 * np.sin(2 * np.pi * 5.6 * x) * np.clip(x * 5 - .3, 0, 1)) * (1 - .03 * np.exp(-x * 30)); ph = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(ph) + .06 * np.sin(2 * ph) + .05 * bp(rng.normal(0, 1, n), 1200, 5000)) * np.minimum(1, x / .035) * np.clip((n / SR - x) / .09, 0, 1)


@sound
def music_garden():
    """A night in summer. Somebody plays the guitar three gardens away, and stops now and then to listen. 66 bpm."""
    s = Song(66, 16, 4); b = 60 / 66
    CH = [(45, 52, 57, 60, 64), (41, 53, 57, 60, 65), (48, 55, 60, 64, 67), (43, 55, 59, 62, 67), (45, 52, 57, 60, 64), (38, 50, 57, 62, 65), (40, 52, 56, 59, 64), (40, 52, 56, 62, 64)] * 2
    TUNE = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 2), (4.5, 69, .5), (5, 72, 1), (6, 77, 2), (8, 76, 3), (12.5, 74, .5), (13, 71, 1), (14, 67, 2), (16, 69, 1.5), (17.5, 72, .5), (18, 76, 2), (20, 81, 1.5), (21.5, 79, .5), (22, 77, 2), (24, 76, 3), (28, 74, 1), (29, 71, 1), (30, 68, 2)]
    for bar, ch in enumerate(CH):
        s.put(pluck(midi(ch[0]), 3.4, .4982, 1500), bar * 4, .62, .01)
        for i, k in enumerate((1, 2, 3, 4, 3, 2, 3)): s.put(pluck(midi(ch[k]), 2.2, .4975, 2100), bar * 4 + .5 + i * .5, .26 - .02 * i, .012)
        if bar >= 8:
            for m in ch[1:4]: s.put(pad(m + (12 if m < 57 else 0), b * 4.6), bar * 4, .05)
        if bar % 4 == 3: s.put(ping(midi(ch[-1] + 24), 2.4, ((1, 1), (2.76, .2)), 1.6), bar * 4 + 2.5, .05)
    for at, m, d in TUNE:
        s.put(breath(m - 12, d * b * .95), at, .17, .01); s.put(breath(m, d * b * .95), 32 + at, .15, .01); s.put(ping(midi(m + 12), 1.6, ((1, 1), (3.9, .15)), 1.5), 32 + at, .045)
    return s.finish(2.6, .34, 3000), .50, True


@sound
def music_ride():
    """The good, the bad, and the one with the string. 150 bpm."""
    s = Song(150, 32, 4); b = 60 / 150
    ROOT = [40, 40, 43, 38, 40, 40, 47, 47, 40, 40, 43, 38, 45, 47, 40, 40]; MIN = {40: (0, 3, 7), 43: (0, 4, 7), 38: (0, 4, 7), 47: (0, 4, 7), 45: (0, 3, 7)}
    LEAD = [(0, 71, .5), (.5, 76, .25), (.75, 71, .25), (1, 76, 2.4), (4, 79, .5), (4.5, 78, .5), (5, 76, .5), (5.5, 74, .5), (6, 71, 2), (8, 74, .5), (8.5, 79, .25), (8.75, 74, .25), (9, 79, 2), (12, 78, 1), (13, 74, 1), (14, 69, 2),
            (16, 71, .5), (16.5, 76, .25), (16.75, 71, .25), (17, 76, 2), (20, 79, .5), (20.5, 81, .5), (21, 83, 2.6), (24, 81, .75), (24.75, 79, .75), (25.5, 78, .5), (26, 75, 2), (28, 78, .75), (28.75, 75, .75), (29.5, 71, 2),
            (32, 76, .5), (32.5, 79, .25), (32.75, 76, .25), (33, 83, 2.4), (36, 84, .5), (36.5, 83, .5), (37, 79, .5), (37.5, 76, .5), (38, 79, 2), (40, 83, .5), (40.5, 86, .25), (40.75, 83, .25), (41, 86, 2), (44, 81, 1), (45, 78, 1), (46, 74, 2), (48, 81, .5), (48.5, 84, .5), (49, 81, .5), (49.5, 76, 1.5), (52, 78, .5), (52.5, 83, .5), (53, 81, .5), (53.5, 75, 1.5), (56, 76, 3), (60, 71, .25), (60.25, 71, .25), (60.5, 74, .5), (61, 71, .5), (61.5, 69, .5), (62, 71, 1.5)]
    kick = sweep(130, 46, .13, .5) * env(int(SR * .13), .001, .09); hoof = [sweep(f, f * .62, .045, .6) * env(int(SR * .045), .001, .03) + burst(900, 2600, .045, .008) * .35 for f in (760, 610, 690)]; brush = bp(noise(.10), 2600, 9000) * env(int(SR * .10), .002, .05); tamb = hp(noise(.09), 6500) * env(int(SR * .09), .001, .05) + ping(5200, .09, ((1, .4), (1.37, .3)), .5) * .3
    for rnd_ in range(2):
        for bar, r in enumerate(ROOT):
            o = (rnd_ * 16 + bar) * 4; low = r - 12 if r > 40 else r
            for k in range(4):
                s.put(pluck(midi(low + (0 if k % 2 == 0 else 7)), .5, .490, 1400), o + k, .62 if k % 2 == 0 else .44)
                s.put(hoof[0], o + k, .34); s.put(hoof[1], o + k + .5, .22); s.put(hoof[2], o + k + .75, .28)  # it gallops
                for q in MIN[r]: s.put(pluck(midi(r + 12 + q), .16, .470, 4200), o + k + .5, .13); s.put(pluck(midi(r + 12 + q), .14, .465, 4200), o + k + .75, .10)
                if k % 2: s.put(brush, o + k, .26); s.put(tamb, o + k, .14)
                else: s.put(kick, o + k, .44)
        for at, m, d in LEAD:
            if rnd_ == 0: s.put(twang(m - 12, max(d * b, .3) + .35), at, .34, .003)
            else: s.put(whistle(m + 0, d * b * .95), 64 + at, .19, .003); s.put(twang(m - 24, max(d * b, .3) + .3), 64 + at, .17, .003)
    y = s.finish(.9, .16, 5200); y = y / abs(y).max(); return np.tanh(1.35 * y), .60, True


@sound
def music_crow():
    """She is not evil. She is a mother, and that is worse. A waltz, 176 bpm."""
    s = Song(176, 32, 3); b = 60 / 176
    ROOT = [50, 50, 45, 45, 50, 50, 46, 45, 43, 43, 50, 50, 46, 46, 45, 45, 50, 50, 48, 48, 46, 46, 45, 45, 43, 43, 50, 50, 40, 45, 50, 50]; TH = {50: (0, 3, 7), 45: (0, 4, 7, 10), 46: (0, 4, 7), 43: (0, 3, 7), 48: (0, 4, 7), 40: (0, 3, 6)}
    LEAD = [(0, 74, 2), (2, 77, 1), (3, 81, 3), (6, 79, 1), (7, 76, 1), (8, 73, 1), (9, 76, 3), (12, 74, 2), (14, 77, 1), (15, 81, 2), (17, 86, 1), (18, 84, 1), (19, 82, 1), (20, 81, 1), (21, 79, 1.5), (22.5, 76, 1.5), (24, 79, 2), (26, 82, 1), (27, 86, 3), (30, 85, 1), (31, 81, 1), (32, 77, 1), (33, 74, 3), (36, 77, 1), (37, 82, 1), (38, 86, 1), (39, 89, 2), (41, 86, 1), (42, 85, 3), (45, 81, 1), (46, 79, 1), (47, 76, 1),
            (48, 74, .5), (48.5, 76, .5), (49, 77, .5), (49.5, 79, .5), (50, 81, 1), (51, 86, 3), (54, 84, .5), (54.5, 82, .5), (55, 79, 1), (56, 76, 1), (57, 79, 3), (60, 82, .5), (60.5, 81, .5), (61, 77, 1), (62, 74, 1), (63, 77, 3), (66, 81, .5), (66.5, 79, .5), (67, 76, 1), (68, 73, 1), (69, 76, 3), (72, 79, 1), (73, 82, 1), (74, 86, 1), (75, 91, 2), (77, 89, 1), (78, 86, 3), (81, 81, 3), (84, 79, 1), (85, 76, 1), (86, 82, 1), (87, 81, 1), (88, 77, 1), (89, 73, 1), (90, 74, 4)]
    def bow(m, sec): n = int(SR * (sec + .05)); x = np.arange(n) / SR; f = midi(m) * (1 + .006 * np.sin(2 * np.pi * 5.8 * x)); ph = 2 * np.pi * np.cumsum(f) / SR; return lp(sum(np.sin(ph * k) / k for k in range(1, 12)) * np.interp(x, [0, .03, sec * .7, sec + .05], [0, 1, .8, 0]), 3600) * .5
    drum = sweep(110, 50, .22, .5) * env(int(SR * .22), .001, .15); wood = burst(700, 2400, .04, .010) * 1.4; wing = bp(noise(.30), 400, 2600) * np.sin(np.pi * np.linspace(0, 1, int(SR * .30))) ** 4
    for bar, r in enumerate(ROOT):
        s.put(pluck(midi(r - 12), .7, .4935, 1700), bar * 3, .72); s.put(drum, bar * 3, .44)
        for k in (1, 2):
            for o in TH[r]: s.put(pluck(midi(r + 12 + o), .30, .486, 3600), bar * 3 + k, .20 if k == 1 else .16, .002)
            s.put(wood, bar * 3 + k, .16)
        if bar >= 16:
            for k in range(6): s.put(bow(r + (0, 7, 12, 7, 12, 7)[k], b * .42), bar * 3 + k * .5, .10)
        if bar % 4 == 3: s.put(wing, bar * 3 + 1, .15); s.put(wing, bar * 3 + 2, .20)
    for at, m, d in LEAD:
        s.put(reed(m - 12, d * b * .92, .4), at, .20, .003); s.put(bow(m, d * b * .94), at, .13, .003)
    y = s.finish(.9, .16, 5000); y = y / abs(y).max(); return np.tanh(1.4 * y), .62, True


@sound
def music_rain():
    """Mom's song, and somebody is looking out of the window. Every drop hits a key. 63 bpm."""
    s = Song(63, 16, 3); b = 60 / 63; at = 0
    for i, (m, d) in enumerate(SONG):
        bar = at // 3; s.put(felt(m, 3.6), at, .44, .010)
        if bar >= 8: s.put(breath(UNDER[i][0] - 0, UNDER[i][1] * b), at, .13, .010)
        at += d
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(felt(low, 4.0), bar * 3, .32)
        for m in ch[1:]: s.put(pad(m, b * 3.6), bar * 3, .06)
        up = [m + 24 for m in ch[1:4]] + [ch[1] + 36]
        for k in range(6):
            if (bar * 5 + k * 3) % 4 != 0: s.put(ping(midi(up[(k * 2 + bar) % 4]), 1.2, ((1, 1), (2.76, .22), (5.4, .06)), 1.2), bar * 3 + k * .5 + (.17 if k % 3 == 1 else 0), .030 + .012 * ((k + bar) % 3), .02)
    return s.finish(2.8, .38, 2900), .56, True


@sound
def music_flight():
    """The same song, from above. 84 bpm."""
    s = Song(84, 16, 3); b = 60 / 84; at = 0
    def strings(m, sec): n = int(SR * (sec + .5)); x = np.arange(n) / SR; y = sum(np.sin(2 * np.pi * midi(m) * dt * k * x + k * j) / k ** 1.2 for j, dt in enumerate((.9975, 1.0, 1.0028)) for k in range(1, 8)); return lp(y, 2800) * np.interp(x, [0, .22, sec, sec + .5], [0, 1, .85, 0]) * .30
    for i, (m, d) in enumerate(SONG):
        bar = at // 3; g = np.interp(bar, [0, 3, 8, 15], [.7, 1, 1.15, 1.0]); s.put(strings(m, d * b), at, .20 * g, .006); s.put(felt(m, 3.0), at, .34, .006); s.put(breath(m, d * b), at, .12 * g, .006)
        if bar >= 4: s.put(strings(m + 12, d * b), at, .10 * g, .006); s.put(ping(midi(m + 12), 1.8, ((1, 1), (3.9, .16)), 1.6), at, .07)
        if bar >= 8: s.put(strings(UNDER[i][0], UNDER[i][1] * b), at, .13, .006)
        at += d
    for bar, ch in enumerate(CHORDS):
        low = ch[0] - (12 if ch[0] > 48 else 0); s.put(strings(low, b * 3), bar * 3, .24); s.put(felt(low, 3.4), bar * 3, .40)
        for m in ch[1:]: s.put(strings(m, b * 3), bar * 3, .10); s.put(pad(m + 12, b * 3.4), bar * 3, .05)
        notes = list(ch[1:]) + [ch[1] + 12, ch[2] + 12]
        for k in range(12): s.put(pluck(midi(notes[(k * 2 + k // 4) % len(notes)] + 12), .9, .4965, 3000), bar * 3 + k * .25, .095)
        if bar % 4 == 0 and bar: s.put(lp(noise(1.6), 7000) * np.linspace(0, 1, int(SR * 1.6)) ** 3, bar * 3 - 1.6 / b, .05)
    return s.finish(2.8, .34, 4600), .68, True


if __name__ == "__main__":
    for name, f in SOUNDS.items():
        if NAMES and name not in NAMES: continue
        sound_kit.rng = np.random.default_rng(sum(ord(c) for c in name)); globals()["rng"] = sound_kit.rng; x, peak, loop = f(); save(OUT, name, x, peak, loop); print(name, "%.1f s" % (len(x) / SR))
