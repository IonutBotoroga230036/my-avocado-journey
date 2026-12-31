"""What is under the garden, cut open like a cake, the way somebody draws it who was seven years old and was not there.

    python build_soil.py ../assets/soil

Two pictures come out, and one pixel is one voxel (0.25):
  ground.png  the colours, seen from the front
  form.png    red: what it is (see KIND), green: how deep it is hollow already, blue: how much it glows
scripts/soil/earth.gd makes the world out of them. x goes from -70 to 42, y from -116 to 28, and the lawn is at 0.
The caves and the worm's road have to be the same as in scripts/soil/underground.gd."""
import os, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "soil")
V, X0, Y0, W, H = .25, -70.0, -116.0, 448, 576
AIR, SOIL, STONE, HOT, ROOT, BONE = range(6)
DEEP = 22
rng = np.random.default_rng(7)
X, Y = np.meshgrid(X0 + (np.arange(W) + .5) * V, Y0 + (np.arange(H) + .5) * V, indexing="ij")
rgb = np.zeros((W, H, 3), float)
kind = np.full((W, H), SOIL, np.uint8)
deep = np.zeros((W, H), float)
glow = np.zeros((W, H), float)

ROAD = [(-29, -47.5), (-20, -51), (0, -57.5), (17, -62.5), (26.5, -67), (24.5, -72.5), (10, -75.5), (-12, -78.5), (-36, -82), (-52, -85), (-58.5, -89), (-55, -94), (-40, -96.2), (-24, -97.6), (-13, -100.2), (-13.5, -104.6), (-20, -106.6), (-27, -107.4)]
CAVES = [(-19, -2.6, 5.2, 2.7), (13, -13.0, 4.6, 2.6), (4.0, -33.0, 3.2, 2.1), (-15.5, -37.0, 4.2, 2.5), (-27.5, -45.8, 4.6, 2.7), (-33.5, -105.2, 9.6, 4.6)]


def noise(size, seed=0, octaves=3):
    """Soft and lumpy, -1 to 1."""
    r = np.random.default_rng(seed); out = np.zeros((W, H)); a = 1.0; total = 0
    for o in range(octaves):
        s = max(size / 2 ** o, 1.0); n = (int(W / s) + 3, int(H / s) + 3)
        im = Image.fromarray(r.uniform(-1, 1, n).astype(np.float32)); big = im.resize((int(n[1] * s), int(n[0] * s)), Image.BICUBIC)
        out += np.asarray(big)[int(s):int(s) + W, int(s):int(s) + H] * a; total += a; a *= .5
    return out / total


fine = rng.uniform(-1, 1, (W, H)); lumps = noise(9, 1); wide = noise(46, 2); veins = noise(20, 3, 2)


def put(where, color, k=1.0):
    c = np.array(color, float)
    if np.ndim(k) == 0: rgb[where] = rgb[where] * (1 - k) + c * k
    else: kk = k[where][:, None]; rgb[where] = rgb[where] * (1 - kk) + c * kk


def soil(where, a, b, c, lump=.5, grain=.35):
    """Three browns, mixed by how lumpy it is."""
    t = np.clip(.5 + lump * lumps + .35 * wide + grain * fine * .5, 0, 1)[..., None]
    col = np.where(t < .5, np.array(a) * (1 - 2 * t) + np.array(b) * 2 * t, np.array(b) * (2 - 2 * t) + np.array(c) * (2 * t - 1))
    rgb[where] = col[where]


# ================================================================ layers
edge = 2.2 * wide + .9 * lumps
soil(Y <= 30, (66, 46, 36), (86, 60, 45), (104, 76, 56))                                     # what everything grows in
soil(Y < -11 + edge, (112, 80, 54), (134, 98, 66), (154, 118, 80), .45)                      # sandy
soil(Y < -29.5 + edge * 1.3, (70, 50, 50), (88, 62, 58), (108, 80, 68), .55)                 # leaves from a hundred autumns
soil(Y < -51 + edge * 1.3, (124, 66, 48), (148, 82, 58), (168, 100, 70), .4)                 # clay
soil(Y < -70 + edge * 1.5, (76, 78, 92), (94, 96, 110), (116, 118, 130), .35, .3)            # this was a sea once
soil(Y < -97.5 + edge * .9, (58, 38, 40), (76, 50, 48), (94, 64, 56), .5)                    # and this is where it is warm
# Every layer has lines in it, as if somebody had pulled a comb through.
for y0, y1, c, step in ((-28, -12, (166, 130, 90), 3.1), (-69, -52, (112, 58, 44), 2.3), (-96, -72, (128, 130, 142), 3.6)):
    wave = np.sin((Y + 1.4 * wide + .4 * veins) * 2 * np.pi / step); put((Y > y0) & (Y < y1) & (wave > .86) & (fine > -.75), c, .55)
# Old leaves.
for i in range(420):
    x, y, a, s = rng.uniform(-70, 42), rng.uniform(-50, -29.5), rng.uniform(0, 3.2), rng.uniform(.55, 1.15); c = [(132, 82, 48), (150, 104, 54), (108, 62, 52), (92, 78, 50), (124, 58, 46)][i % 5]
    u = (X - x) * np.cos(a) + (Y - y) * np.sin(a); v = -(X - x) * np.sin(a) + (Y - y) * np.cos(a); q = (np.abs(u) < s) & (np.abs(v) < .48 * s * (1 - (u / s) ** 2)); put(q, c, .8); put(q & (np.abs(v) < .13), np.array(c) * .66)
# Little stones everywhere, just to look at.
for i in range(1500):
    x, y, r = rng.uniform(-70, 42), rng.uniform(-116, -.8), rng.uniform(.16, .5); q = np.hypot((X - x) / 1.3, Y - y) < r; g = rng.uniform(.8, 1.12); base = (150, 138, 122) if y > -51 else (166, 120, 98) if y > -70 else (142, 146, 158) if y > -97 else (120, 88, 76); put(q, np.array(base) * g, .85); put(q & (Y - y < -r * .35), np.array(base) * g * .76)

# ================================================================ the lawn, and what hangs down from it
lawn = (X < -27.2) | (X > 25.2)
for i in range(700):
    x = rng.uniform(-70, 42)
    if -28 < x < 26: continue
    L = rng.uniform(.6, 3.2) * (1.5 if i % 7 == 0 else 1); t = np.clip(-Y / L, 0, 1); put(lawn & (Y < 0) & (-Y < L) & (np.abs(X - x - .35 * np.sin(-Y * 1.7 + i)) < .125), (150, 128, 96), .75)
put(lawn & (Y > -.75 + .3 * lumps) & (Y < 0), (84, 122, 52)); put(lawn & (Y > -.3) & (Y < 0), (112, 156, 66)); put(lawn & (Y > -.75 + .3 * lumps) & (Y < 0) & (fine > .5), (134, 176, 80))
kind[lawn & (Y > 0)] = AIR

# ================================================================ the compost heap: a hundred dinners
top = 21.0 + 2.6 * np.cos((X + 1) / 26 * np.pi) + .9 * veins
heap = (X > -26) & (X < 24) & (Y > 0) & (Y < top); soil(heap, (74, 56, 38), (98, 74, 46), (122, 96, 58), .6)
kind[(X > -27.2) & (X < 25.2) & (Y > 0) & ~heap] = AIR
for y0 in np.arange(2.5, 22, 3.4): put(heap & (np.abs(Y - y0 - 1.1 * wide - .5 * veins) < .55), [(116, 124, 60), (148, 126, 72), (90, 70, 50), (122, 100, 58), (100, 116, 58), (150, 118, 66)][int(y0 / 3.4) % 6], .5)
BITS = [((196, 170, 104), 1.5, .13), ((206, 184, 126), 1.2, .13), ((122, 150, 62), 1.0, .22), ((150, 92, 50), .9, .34), ((178, 110, 52), .8, .34), ((232, 226, 208), .55, .26), ((108, 78, 54), 1.6, .17), ((176, 62, 50), .5, .3), ((212, 150, 60), .7, .24), ((138, 104, 150), .75, .14)]
for i in range(1250):
    c, L, t = BITS[int(rng.integers(0, len(BITS)))]; x, y, a = rng.uniform(-26, 24), rng.uniform(-.5, 23), rng.normal(0, .55); L *= rng.uniform(.6, 1.2)
    u = (X - x) * np.cos(a) + (Y - y) * np.sin(a); v = -(X - x) * np.sin(a) + (Y - y) * np.cos(a); q = heap & (np.abs(u) < L) & (np.abs(v) < t + .02); put(q, np.array(c) * rng.uniform(.8, 1.08), .85)
# In the middle it is seventy degrees.
d = np.hypot((X + 1) / 1.12, Y - 5.4) + 1.1 * lumps + .8 * veins; warm = (X > -26) & (X < 24) & (Y > -6.6) & (Y < top); core = warm & (d < 7.6); halo = warm & (d >= 7.6) & (d < 10.6)
put(halo, (150, 74, 34), np.clip((10.6 - d) / 3.0, 0, 1) * .75)
t = np.clip(1 - d / 7.6, 0, 1); hot = np.stack([200 + 55 * t, 66 + 150 * t ** 1.3, 24 + 70 * t ** 2.4], -1); rgb[core] = hot[core]; dark = core & (np.abs(veins + .25 * fine) < .10); rgb[dark] *= .46
kind[core] = HOT; glow[core] = np.clip(.30 + .70 * t, 0, 1)[core] * 255; glow[dark] *= .30; glow[halo] = (np.clip((10.6 - d) / 3.0, 0, 1) ** 2 * 46)[halo]
sparks = halo & (fine > .93); put(sparks, (255, 170, 70)); glow[sparks] = 190


# ================================================================ things that nobody digs through
def shade(q, c, x, y, r, dark=.68, light=1.14):
    """Round: bright from above, dark below."""
    put(q, c); k = np.clip((Y - y) / r, -1, 1) * .7 - np.clip((X - x) / r, -1, 1) * .3; m = k[q][:, None]; rgb[q] *= np.where(m > 0, 1 + (light - 1) * m, 1 + (1 - dark) * m) * (1 + .05 * fine[q][:, None])


def boulder(x, y, rx, ry, c=(140, 140, 146), turn=0.0, what=STONE):
    u = (X - x) * np.cos(turn) + (Y - y) * np.sin(turn); v = -(X - x) * np.sin(turn) + (Y - y) * np.cos(turn); d = np.sqrt((u / rx) ** 2 + (v / ry) ** 2) + .10 * lumps + .05 * veins; q = d < 1
    shade(q, c, x, y, max(rx, ry)); put(q & (d > .90), np.array(c) * .56); put(q & (np.abs(veins - .1) < .035), np.array(c) * .74); kind[q] = what


def line(points, radii, c, what=ROOT, bark=True):
    """A root, or anything else that is long and gets thinner."""
    best = np.full((W, H), 9e9); side = np.zeros((W, H)); along = np.zeros((W, H)); L = 0
    for (x0, y0), (x1, y1), r0, r1 in zip(points, points[1:], radii, radii[1:]):
        dx, dy = x1 - x0, y1 - y0; n = np.hypot(dx, dy); t = np.clip(((X - x0) * dx + (Y - y0) * dy) / (n * n), 0, 1); d = np.hypot(X - x0 - dx * t, Y - y0 - dy * t) / (r0 + (r1 - r0) * t); new = d < best
        best[new] = d[new]; side[new] = (((X - x0) * -dy + (Y - y0) * dx) / n)[new]; along[new] = (L + n * t)[new]; L += n
    q = best < 1 + .08 * lumps; put(q, c); rgb[q] *= (1.06 + .24 * np.clip(side[q], -1.6, 1.6) / 1.6)[:, None]
    if bark: put(q & (np.sin(side * 7 + .7 * np.sin(along * .9)) > .72), np.array(c) * .74)
    put(q & (best > .84), np.array(c) * .58); kind[q] = what; return q


# The missing slab of the terrace, and all of its brothers from the terrace before that.
at = -70.0; k = 0
for wide_, gap in ((9.6, .5), (8.8, .25), (10.4, .5), (6.1, .75), (9.4, .25), (8.2, .5), (10.0, .25), (9.7, 0)):
    x0, x1 = at, at + wide_; tilt = .035 * (-1) ** k; y1 = -7.0 + tilt * (X - (x0 + x1) / 2) + (.35 if k % 3 == 1 else 0); q = (X > x0) & (X < x1) & (Y < y1) & (Y > y1 - 2.75)
    g = [152, 144, 160][k % 3]; put(q, (g, g, g - 3)); rgb[q] *= (1 + .07 * fine[q] + .06 * lumps[q])[:, None]; put(q & (Y > y1 - .3), (g + 26, g + 26, g + 20)); put(q & (Y < y1 - 2.4), np.array((g, g, g)) * .62); put(q & ((X < x0 + .3) | (X > x1 - .3)), np.array((g, g, g)) * .72)
    put(q & (Y > y1 - .8) & (lumps > .22), (104, 128, 74)); put(q & (np.abs(X - x0 - wide_ * .6 - .5 * np.sin(Y * 3)) < .13) & (k % 2 == 0), np.array((g, g, g)) * .55); kind[q] = STONE; at = x1 + gap; k += 1
# Dad's old terrace ends here, and the big tree begins.
line([(43, 4), (38, -3), (31, -9), (26.5, -17), (21, -23.5), (12, -27.5), (3, -28.6)], [3.0, 2.8, 2.5, 2.2, 1.9, 1.3, .7], (128, 94, 64)); line([(31, -9), (37, -16), (39, -27), (36, -37)], [1.7, 1.4, 1.0, .5], (122, 90, 62)); line([(21, -23.5), (24, -31), (21, -38)], [1.2, .9, .4], (122, 90, 62)); line([(26.5, -17), (21.5, -16.4), (18.8, -17.8)], [1.0, .7, .3], (122, 90, 62))
for x, y, rx, ry in ((-1.5, -13.6, 3.6, 2.6), (-13, -17.5, 3.0, 2.4), (-22, -14.6, 2.4, 1.9), (-30, -20.5, 3.6, 2.6), (-46, -17, 4.4, 3.0), (-60, -23, 5.0, 3.6), (-9, -25.4, 4.6, 2.2), (-19.5, -27.4, 3.4, 2.0), (34, -46, 5.0, 3.8), (17, -45, 3.4, 2.6), (3.5, -44.6, 2.8, 2.0), (-7.5, -46.4, 2.9, 2.1), (-46, -41, 5.6, 4.0), (-61, -52, 6.0, 4.6), (-43, -58, 4.2, 3.0), (-36, -31.5, 3.0, 2.2), (-11, -66, 3.6, 2.6), (-30, -69, 4.4, 2.8), (36, -82, 5.6, 4.4), (16, -91, 5.0, 3.4), (-3, -108, 4.2, 3.2), (12, -110, 6.0, 4.0), (30, -104, 6.4, 4.6), (-60, -108, 6.0, 5.0), (-49.5, -112.5, 4.6, 2.8), (-64, -74, 4.4, 3.4), (2, -88, 3.0, 2.0)):
    boulder(x, y, rx, ry, (140, 138, 140) if y > -51 else (158, 118, 100) if y > -70 else (120, 126, 146) if y > -97 else (112, 86, 82), rng.uniform(-.5, .5))
for i, x in enumerate(np.arange(-68, 46, 8.6)):
    boulder(x + rng.uniform(-.6, .6), -51.6 + rng.uniform(-.35, .35), 5.6, 1.55, [(150, 118, 104), (162, 126, 110), (140, 112, 100)][i % 3], rng.uniform(-.05, .05))
for x in (-70, 42): q = np.abs(X - x) < 1.6 + .5 * lumps; put(q & (Y < 0), (110, 108, 114)); kind[q & (Y < 0)] = STONE
q = Y < -114.4 + .5 * lumps; put(q, (84, 64, 66)); kind[q] = STONE
# The wood around the heap.
for x0, x1 in ((-27.25, -26.0), (24.0, 25.25)):
    for i, y in enumerate(np.arange(.6, 26, 5.2)): q = (X > x0) & (X < x1) & (Y > y) & (Y < y + 4.4); put(q, (172, 130, 86)); rgb[q] *= (1 + .06 * fine[q])[:, None]; put(q & (np.sin(Y * 5 + X) > .8), (150, 110, 70)); put(q & (Y > y + 4.05), (198, 156, 108)); put(q & (Y < y + .3), (118, 86, 56)); kind[q] = ROOT


# ================================================================ there is always a dinosaur
def bone(x0, y0, x1, y1, r0, r1=None, knob=True, c=(226, 214, 184), what=BONE):
    r1 = r0 if r1 is None else r1; dx, dy = x1 - x0, y1 - y0; n = max(np.hypot(dx, dy), .01); t = np.clip(((X - x0) * dx + (Y - y0) * dy) / (n * n), 0, 1); d = np.hypot(X - x0 - dx * t, Y - y0 - dy * t); r = r0 + (r1 - r0) * t - (.18 * np.sin(np.pi * t) if knob else 0); q = d < r; rim = d < r + .24
    put(rim & ~q & (kind != AIR), (70, 66, 76), .8); put(q, c); s = ((X - x0) * -dy + (Y - y0) * dx) / n * np.sign(dx if abs(dx) > .01 else 1); put(q & (s < -r * .35), np.array(c) * .80)
    if what: kind[q] = what


def catmull(p, n=16):
    P = [np.array(q, float) for q in p]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        for k in range(n): t = k / n; a, b, c, e = P[i - 1], P[i], P[i + 1], P[i + 2]; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t ** 2 + (3 * b - a - 3 * c + e) * t ** 3))
    return np.array(out + [P[-2]])


road = catmull(ROAD)
floor = [(x, y - 1.75) for x, y in road if -50 < x < 20 and -86 < y < -72.0]
for i in range(2, len(floor) - 1, 2):  # its back is the road
    x, y = floor[i]; k = i / len(floor); r = .62 + .42 * np.sin(np.pi * np.clip(k * 1.25, 0, 1)); bone(x - .45, y - r * .7, x + .45, y - r * .7 - .05, r * .8, knob=False)
    if .34 < k < .70: a = (k - .34) / .36; L = 3.0 + 3.6 * np.sin(np.pi * a) ** .7; bone(x, y - 1.4, x - .9, y - 1.4 - L * .55, .24, knob=False); bone(x - .9, y - 1.4 - L * .55, x - .1, y - 1.4 - L, .22, .14, knob=False)
hx, hy = floor[1]; hx += 1.2; hy -= .4
bone(hx, hy, hx + 3.0, hy - 1.1, 1.25, .75, knob=False); q = np.hypot(X - hx - .7, Y - hy - .1) < .42; put(q, (58, 56, 70)); bone(hx + .4, hy - 1.75, hx + 2.9, hy - 2.35, .42, .3, knob=False)
for i in range(4): put((np.abs(X - hx - 1.5 - i * .5) < .12) & (np.abs(Y - hy + 1.55 + i * .16) < .26), (240, 232, 208))
for x, s in ((-7.5, 1), (-10.6, .9), (-30.5, 1), (-33.4, .9)):
    y = np.interp(x, [p[0] for p in floor][::-1], [p[1] for p in floor][::-1]) - 1.6; bone(x, y, x + .8 * s, y - 3.6 * s, .55); bone(x + .8 * s, y - 3.6 * s, x - .3, y - 6.8 * s, .45); bone(x - .3, y - 7.0 * s, x - 1.5, y - 7.2 * s, .36, .26)
# The sea was here before: snails with houses like a wheel.
for x, y, r in ((31, -76, 2.6), (6, -84.5, 1.9), (-61, -82, 2.3), (-22, -88.6, 1.7), (24, -96, 2.2), (-46, -74.6, 1.8), (-3, -94.4, 1.5)):
    d, a = np.hypot(X - x, Y - y), np.arctan2(Y - y, X - x); q = d < r; put(q, (196, 178, 150)); turn = (d / r * 2.6 - a / (2 * np.pi)) % 1; put(q & (turn < .20), (104, 96, 104)); put(q & (np.sin(a * 13) > .75) & (turn > .3), (168, 150, 126)); put((d >= r) & (d < r + .26), (66, 68, 82)); kind[q] = BONE
# And somebody has lost things.
bone(-52, -30.5, -48.4, -29.8, .42); bone(27, -40, 29.6, -41.6, .34); bone(-38, -23.8, -36, -22.8, .28)
for x, y, c in ((8.5, -19.5, (92, 150, 206)), (-41, -11.8, (214, 86, 76)), (30, -30.5, (240, 200, 90)), (-55, -45, (120, 176, 96))):  # marbles
    q = np.hypot(X - x, Y - y) < .62; put(q, c); put(q & (np.hypot(X - x + .2, Y - y - .22) < .2), (250, 250, 244)); put(q & (Y - y < -.3), np.array(c) * .7); kind[q] = STONE

# ================================================================ it is not dark down there at all
low = np.clip((-96 - Y) / 6, 0, 1)
for i in range(520):
    x, y = rng.uniform(-68, 40), rng.uniform(-114, -95); a, b = int((x - X0) / V), int((y - Y0) / V)
    if kind[a, b] == SOIL: s = rng.choice([120, 170, 235], p=[.6, .3, .1]); rgb[a, b] = [(255, 236, 176), (190, 240, 190), (180, 214, 255)][i % 3]; glow[a, b] = s

# ================================================================ what is hollow already
def hollow(d, edge=1.0, soft=.55):
    """d is 0 in the middle and 1 at the wall."""
    p = np.clip((edge + .05 * lumps + .04 * fine - d) / soft, 0, 1) ** .55 * DEEP; deep[:] = np.maximum(deep, p)


for x, y, rx, ry in CAVES: u, v = (X - x) / rx, (Y - y) / ry; hollow((np.abs(u) ** 2.6 + np.abs(np.where(v < 0, v * 1.0, v)) ** 2.6) ** (1 / 2.6), 1.0, .42)
near = np.full((W, H), 9e9)
for (x0, y0), (x1, y1) in zip(road, road[1:]):
    dx, dy = x1 - x0, y1 - y0; t = np.clip(((X - x0) * dx + (Y - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1); near = np.minimum(near, np.hypot(X - x0 - dx * t, Y - y0 - dy * t))
hollow(near / 1.9, 1.0, .40)
# Somebody has been here with a teaspoon. The floor of this room is a model of its own, see build_soil_props.py.
FLOOR, HOLE = -108.75, -33.5
below = np.where(np.abs(X - HOLE) < 7.2, 1.75, 0)  # soil/last_floor.vox lies in there
room = (np.abs(X - HOLE) < 11) & (Y < -100); deep[room & (Y < FLOOR - below)] = 0; deep[room & (Y >= FLOOR - below) & (Y < FLOOR + 1.2) & (np.abs(X - HOLE) < 7.2)] = DEEP
free = (deep > 0) & (kind != AIR) & ~((kind == BONE) & (near > 1.55)); kind[free & (kind != HOT)] = SOIL
deep[(kind == SOIL) | (kind == HOT)] = np.maximum(deep, 1)[(kind == SOIL) | (kind == HOT)]  # whatever is hard sticks out a bit
deep[(kind == STONE) | (kind == ROOT) | (kind == BONE)] = 0
glow[(deep > 6) & (Y > -95)] = 0

# Green paint on the wall down there. It is two days old.
PAINT = """
...........................#######...........................
.........................##.......##.........................
........................#...##...##.#........................
.......................#.............#.......................
.......................#..##..##..##.#.......................
.......................#.............#.......................
........................#...##..##..#........................
.........................##.......##.........................
.............###...........###.###...........###.............
............#...#............#.#............#...#............
...........#.....#...........#.#...........#.....#...........
...........#.....#...........#.#...........#.....#...........
..........#.......#..........#.#..........#.......#..........
..........#..###..#....##....#.#....##....#.......#..........
..........#.#####.#..##......#.#......##..#.......#..........
..........#.#####.###........#.#........###.......#..........
..........#..###..#........#.....#........#.......#..........
...........#.....#..........#...#..........#.....#...........
............#####............#.#............#####............
.............#.#..............#..............#.#.............
.............#.#.............................#.#............."""
# A light that sits right on an edge would shine along the whole wall behind it.
wall = np.zeros((W, H), bool)
for dx in range(-2, 3):
    for dy in range(-2, 3): wall |= np.roll(np.roll(deep, dx, 0), dy, 1) - deep > 2.5
out = wall & (glow > 0) & (Y < -94); glow[out] = 0; rgb[out] = np.array((84, 58, 52)) * (1 + .1 * fine[out][:, None])
rows = PAINT.strip().split("\n")
for r, row in enumerate(rows):
    for c, ch in enumerate(row):
        if ch == "#":
            i, j = int((HOLE - X0) / V) + c - len(row) // 2, int((-102.35 - Y0) / V) - r
            if rng.random() < .94: rgb[i, j] = np.array((132, 186, 66)) * rng.uniform(.86, 1.1); glow[i, j] = 0

os.makedirs(OUT, exist_ok=True)
rgb[kind == AIR] = 0
grain = 1 + .045 * rng.uniform(-1, 1, (W, H))[..., None]
flip = lambda a: np.transpose(a, (1, 0) + tuple(range(2, a.ndim)))[::-1]
Image.fromarray(flip(np.clip(rgb * grain, 0, 255).astype(np.uint8))).save(f"{OUT}/ground.png")
Image.fromarray(flip(np.stack([kind * 40, np.round(deep).astype(np.uint8), np.clip(glow, 0, 255).astype(np.uint8)], -1).astype(np.uint8))).save(f"{OUT}/form.png")
print("ground", rgb.shape, "soil", int((kind == SOIL).sum()), "hard", int(np.isin(kind, (STONE, ROOT, BONE)).sum()), "hollow", int((deep > 11).sum()), "road", round(float(np.hypot(*np.diff(road, axis=0).T).sum())), "long")
if os.environ.get("LOOK"):
    a = rgb.copy(); a[deep > 3] *= .38; Image.fromarray(flip(np.clip(a, 0, 255).astype(np.uint8))).resize((W * 3, H * 3), Image.NEAREST).save(os.environ["LOOK"])
