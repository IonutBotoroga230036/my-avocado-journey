"""The garden at night: a tree with half a tree house in it, a nest, a pond, a very fast snail, and everything
that a crow finds beautiful.  python build_garden.py ../assets/props/garden [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. 12 units are one meter, and next to every
model stands how big one voxel of it should be."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/garden"])
import build_kitchen_props as K
from build_kitchen_props import Model, F, RED, RED2, YELLOW, YELLOW2, ORANGE, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, OAK, OAK2, OAK3, LEAF, LEAF2, LEAF3, BLUE, BLUE2, NAVY, SKY, TERRA, TERRA2, SOIL, PINK, PINK2, BRASS, BRASS2, ROPE, ROPE2, CREAM, CREAM2, TEAL, SKIN, HAIR, WALNUT, WALNUT2

BARK, BARK2, BARK3, MOSS, MOSS2 = (112, 84, 62), (92, 68, 50), (134, 102, 76), (104, 132, 66), (126, 154, 78)
WOOD, WOOD2, WOOD3, WOOD4 = (176, 134, 90), (158, 118, 76), (196, 152, 104), (118, 84, 54)
STONE, STONE2, STONE3, MORTAR = (150, 150, 152), (134, 134, 140), (168, 166, 164), (112, 110, 112)
SOIL2, SOIL3 = (98, 70, 54), (62, 44, 36)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f
def rnd(seed): return np.random.default_rng(seed)


def limb(points, radii, bark=True, flat=None, moss=.18, seed=1, pad=4):
    """A branch along a list of points, in voxels. flat: cuts the top, so that somebody small can walk on it."""
    P = np.array(points, float); lo = np.floor(P.min(0) - max(radii) - pad); hi = np.ceil(P.max(0) + max(radii) + pad); size = (hi - lo).astype(int)
    m = Model(*size); P = P - lo; best = np.full(m.g.shape, 1e9); along = np.zeros(m.g.shape); high = np.zeros(m.g.shape); r_at = np.ones(m.g.shape); L = 0
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]; d = b - a; n = np.linalg.norm(d); t = np.clip(((m.X - a[0]) * d[0] + (m.Y - a[1]) * d[1] + (m.Z - a[2]) * d[2]) / (n * n), 0, 1)
        q = np.sqrt((m.X - a[0] - d[0] * t) ** 2 + (m.Y - a[1] - d[1] * t) ** 2 + (m.Z - a[2] - d[2] * t) ** 2); r = radii[i] + (radii[i + 1] - radii[i]) * t; k = q / r; new = k < best
        best[new] = k[new]; along[new] = L + n * t[new]; high[new] = (m.Y - a[1] - d[1] * t)[new]; r_at[new] = r[new]; L += n
    rg = rnd(seed); wave = rg.uniform(0, 6, 6); side = np.arctan2(high, 1e-3 + (m.X + m.Z) * .5 % 7)
    groove = .055 * np.sin((m.X * .9 + m.Z * .8 + wave[0]) * 1.3) + .05 * np.sin((m.X * -.7 + m.Z * 1.1 + wave[1]) * 1.1) + .03 * np.sin(along * .35 + wave[2])
    m.where(best < 1 + groove, BARK)
    m.paint(groove > .055, BARK3); m.paint(groove < -.05, BARK2)
    if flat is not None: m.g[(high > r_at * flat)] = 0; m.paint(high > r_at * flat - 1.4, BARK3)
    if moss: n = np.sin(m.X * .31 + wave[3]) * np.sin(m.Z * .37 + wave[4]) + .5 * np.sin(m.X * .83 + m.Z * .61); m.paint((n > 1.0 - moss * 2.6) & (high > r_at * (flat or .5) - 2.2), MOSS); m.speckle(MOSS, MOSS2, .3)
    m.speckle(BARK, BARK2, .10); m.speckle(BARK, BARK3, .08); m.origin = -lo; return m


# ================================================================ the tree. v 0.35
@model
def trunk():
    """As thick as a door, and older than the house. The tree house people have nailed something to it."""
    H = 132; C = 34; m = Model(68, H, 68); a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C); k = m.Y / H
    wide = 14.5 - 3.6 * k + 15 * np.exp(-m.Y / 6.5) * (.55 + .45 * np.cos(a * 5 + .6)) + .9 * np.sin(a * 3 + m.Y * .03)
    groove = .8 * np.sin(a * 17 + 1.6 * np.sin(m.Y * .06)) + .5 * np.sin(a * 29 - m.Y * .05 + 2)
    m.where(r < wide + groove, BARK); m.g[r < wide - 7] = m.c((168, 128, 88)); m.paint((groove > .75) & (r > wide - 7), BARK3); m.paint((groove < -.7) & (r > wide - 7), BARK2)
    n = np.sin(a * 2 + m.Y * .09) + .8 * np.sin(a * 5 - m.Y * .16 + 1); m.paint((n > 1.25) & (m.Y < 60) & (r > wide - 2.2), MOSS); m.paint((m.Y < 5) & (n > .2), MOSS)
    for s, y in ((2.2, 70), (-1.0, 98)):  # where branches used to be
        q = np.hypot(np.angle(np.exp(1j * (a - s))) * 13, (m.Y - y) * .8); m.paint((q < 4.4) & (r > wide - 3), WOOD); m.paint((q < 3.0) & (r > wide - 3), WOOD2); m.paint((q < 1.4) & (r > wide - 3), WOOD4)
    m.speckle(BARK, BARK2, .12); m.speckle(BARK, BARK3, .10); m.speckle(MOSS, MOSS2, .3); return m
@model
def limb_west(): return limb([(0, 0, 0), (24, 3, 1), (52, 5, -2), (84, 12, 2), (100, 20, 5)], [8.5, 7.4, 6.4, 5.0, 3.0], flat=.14, seed=2)  # as wide as it can be on top, so that one can get hold of it
@model
def limb_south(): return limb([(0, 0, 0), (18, 5, 2), (42, 9, -1), (66, 12, 1), (88, 20, -3)], [8.0, 7.0, 6.4, 5.4, 3.0], flat=.5, seed=3)
@model
def limb_up_a(): return limb([(0, 0, 0), (16, 18, 3), (26, 42, -2), (44, 66, 2)], [8.6, 7.2, 5.4, 3.0], seed=4, moss=.06)
@model
def limb_up_b(): return limb([(0, 0, 0), (22, 10, -4), (46, 26, 0), (62, 50, 5)], [8.0, 6.6, 5.0, 2.6], seed=5, moss=.06)
@model
def limb_thin(): return limb([(0, 0, 0), (20, 6, 2), (40, 8, -2), (58, 17, 1)], [4.4, 3.6, 2.8, 1.6], seed=6, moss=.06)


@model
def step():  # v 0.2
    """Somebody nailed them to the tree, one per summer."""
    m = Model(27, 7, 11); m.box(0, 0, 0, 27, 7, 11, WOOD); m.grain(WOOD, WOOD2, 0, .4, 11); m.g[(m.X < 1.2 + (m.Y % 3) * .5) | (m.X > 26 - (m.Z % 4) * .3)] = 0
    for x in (5, 20): m.box(x, 3, 10, x + 2, 5, 11, STEEL2)
    m.speckle(WOOD, WOOD3, .1); return m.bevel()
@model
def step_broken():
    m = Model(20, 7, 11); m.box(0, 0, 0, 20, 7, 11, WOOD); m.grain(WOOD, WOOD2, 0, .4, 11); m.g[m.X > 15 + 3.4 * np.sin(m.Y * 1.9) + 2 * np.sin(m.Z * 1.3)] = 0; m.box(6, 3, 10, 8, 5, 11, STEEL2); m.paint(m.X > 14, WOOD3); return m
@model
def tree_floor():  # v 0.3
    """Dad has started a tree house. It has been a floor for three years."""
    m = Model(92, 7, 78); rg = rnd(7)
    for i in range(10):
        z = i * 78 / 10; x0 = int(rg.integers(0, 4)); x1 = 92 - int(rg.integers(0, 5)); c = [WOOD, WOOD2, WOOD3][int(rg.integers(0, 3))]
        m.box(x0, 4, int(z) + (1 if i else 0), x1, 7, int(z + 7.8), c)
        for x in (12, 46, 80): m.box(x, 6, int(z) + 3, x + 1, 7, int(z) + 5, STEEL2)
    m.box(8, 0, 0, 16, 4, 78, WOOD4); m.box(42, 0, 0, 50, 4, 78, WOOD4); m.box(76, 0, 0, 84, 4, 78, WOOD4)
    m.g[(m.X > 22) & (m.X < 40) & (m.Z > 54) & (m.Z < 71)] = 0   # the hatch
    m.g[(m.X > 84) & (m.Z > 23.4) & (m.Z < 31.2)] = 0; m.g[(m.X < 9) & (m.Z > 46.8) & (m.Z < 54.6) & (m.Y > 4)] = 0
    m.speckle(WOOD, WOOD2, .08); m.speckle(WOOD2, WOOD4, .05); m.speckle(WOOD3, WOOD, .1); return m
@model
def sign():  # v 0.15
    """It is a secret, so there has to be a sign."""
    m = Model(52, 30, 4); m.box(0, 4, 0, 52, 26, 3, WOOD3); m.grain(WOOD3, WOOD, 0, .35, 13); m.text("KEEP", 6, 15, 3, RED2, 2, 4); m.text("OUT", 34, 17, 3, RED2, 1, 4); m.text("MOM IS OK", 6, 7, 3, NAVY, 1, 4)
    m.g[(np.abs(m.X - 26) + m.Y > 50) & (m.Y > 22)] = 0; return m
@model
def birdhouse():  # v 0.16
    m = Model(34, 48, 32); m.box(4, 6, 4, 30, 30, 28, (206, 92, 70)); m.grain((206, 92, 70), (184, 76, 58), 1, .35, 9)
    for y in range(30, 46): w = (46 - y) * 1.08; m.where((np.abs(m.X - 17) < w - 1) & (m.Y > y) & (m.Y < y + 1) & (m.Z > 4) & (m.Z < 28), (206, 92, 70))
    d = (m.Y - 30) - (14.6 - np.abs(m.X - 17) * .92); m.where((d > 0) & (d < 3.2) & (m.Y > 27) & (m.Z > 0), CREAM); m.g[(np.hypot(m.X - 17, m.Y - 21) < 5) & (m.Z > 12)] = 0
    m.paint((np.hypot(m.X - 17, m.Y - 21) < 6.4) & (m.Z > 27), CREAM); m.line((17, 12, 27), (17, 12, 32), 1.2, WOOD4); m.box(2, 3, 2, 32, 6, 31, CREAM2); return m
@model
def kite():  # v 0.18
    """It flew away in April. Everybody thought it had gone to France."""
    m = Model(64, 84, 3); q = np.abs(m.X - 32) / 30 + np.where(m.Y > 52, (m.Y - 52) / 30, (52 - m.Y) / 50); m.where((q < 1) & (m.Z < 2), RED)
    m.paint((m.X > 32) & (m.Y > 52) & (q < 1), YELLOW); m.paint((m.X < 32) & (m.Y < 52) & (q < 1), YELLOW); m.where((np.abs(m.X - 32) < 1.2) & (q < 1), WOOD2); m.where((np.abs(m.Y - 52) < 1.2) & (q < 1), WOOD2)
    for s in (-1, 1): m.where((np.hypot(m.X - 32 - s * 9, m.Y - 58) < 2.6) & (m.Z > 1), BLACK)
    m.where((np.abs(np.hypot(m.X - 32, m.Y - 50) - 11) < 1.3) & (m.Y < 45) & (m.Z > 1), BLACK); m.g[(np.hypot(m.X - 49, m.Y - 36) < 4)] = 0; return m
@model
def swing():  # v 0.2
    m = Model(40, 4, 14); m.box(0, 0, 0, 40, 3, 14, (92, 140, 176)); m.grain((92, 140, 176), (76, 122, 158), 0, .3, 9)
    for x in (3, 35): m.box(x, 0, 5, x + 2, 4, 9, ROPE2)
    return m
@model
def acorn():  # v 0.12
    m = Model(12, 16, 12); m.ball(6, 6, 6, 4.6, 6.2, 4.6, (178, 122, 62)); m.ball(6, 11, 6, 5.6, 3.6, 5.6, (112, 82, 52)); m.g[(m.Y < 9.4) & (np.hypot(m.X - 6, m.Z - 6) > 4.7)] = 0; m.speckle((112, 82, 52), (136, 102, 66), .3); m.box(5, 14, 5, 7, 16, 7, BARK2); return m


# ================================================================ her nest. v 0.15
def twigs(seed, quarter=None):
    rg = rnd(seed); m = Model(76, 30, 76); C = 38
    for i in range(150):
        a = rg.uniform(0, 2 * np.pi); h = rg.uniform(0, 1); r = 24 + 8 * h + rg.uniform(-3, 3); y = 3 + 10.5 * h; w = rg.uniform(.35, .75); tilt = rg.uniform(-1.6, 2.6)
        p = (C + np.cos(a - w) * r, y, C + np.sin(a - w) * r); q = (C + np.cos(a + w) * r, y + tilt, C + np.sin(a + w) * r); m.line(p, q, rg.uniform(.9, 1.5), [(116, 88, 60), (92, 68, 48), (146, 112, 74), (74, 56, 42)][i % 4])
    d = np.sqrt(((m.X - C) / 27) ** 2 + ((m.Z - C) / 27) ** 2 + ((m.Y - 14) / 12) ** 2); m.where((d < 1.05) & (d > .84) & (m.Y < 13), (128, 100, 66)); m.speckle((128, 100, 66), (158, 128, 86), .3); m.speckle((128, 100, 66), (96, 72, 50), .2)
    m.g[(d < .84)] = 0
    if quarter is not None:
        a = np.degrees(np.arctan2(m.Z - C, m.X - C)) % 360; m.g[(a.astype(int) // 90 != quarter)] = 0
    return m
for i in range(4): MODELS["nest_%d" % i] = lambda i=i: twigs(11, i)


# ================================================================ things a crow finds beautiful. v 0.08
GOLD, GOLD2, SILVER, SILVER2 = (246, 200, 76), (214, 160, 44), (224, 230, 238), (170, 178, 190)
@model
def shiny_button():
    m = Model(17, 17, 4); r = np.hypot(m.X - 8.5, m.Y - 8.5); m.where((r < 8.3) & (m.Z < 3), GOLD); m.where((r < 8.3) & (r > 6.4), GOLD2)
    for x in (6.2, 10.8):
        for y in (6.2, 10.8): m.g[np.hypot(m.X - x, m.Y - y) < 1.2] = 0
    return m
@model
def shiny_coin():
    m = Model(19, 19, 3); r = np.hypot(m.X - 9.5, m.Y - 9.5); m.where(r < 9.3, SILVER); m.where((r < 6.6) & (m.Z < 2), GOLD); m.where((r < 6.6) & (m.Z > 1), GOLD); m.box(9, 5, 2, 11, 14, 3, GOLD2); m.box(7, 11, 2, 9, 13, 3, GOLD2); return m
@model
def shiny_marble():
    m = Model(15, 15, 15); m.ball(7.5, 7.5, 7.5, 7.4, 7.4, 7.4, (120, 200, 220)); a = np.arctan2(m.Z - 7.5, m.X - 7.5) + m.Y * .32; m.paint(np.sin(a * 2) > .55, (250, 250, 252)); m.paint(np.sin(a * 2) < -.75, (72, 110, 214)); return m
@model
def shiny_key():
    m = Model(12, 28, 4); r = np.hypot(m.X - 6, m.Y - 22); m.where((r < 5.8) & (r > 2.8), GOLD); m.box(5, 2, 1, 7, 17, 3, GOLD); m.box(7, 3, 1, 11, 5, 3, GOLD); m.box(7, 7, 1, 10, 9, 3, GOLD2); return m
@model
def shiny_ring():
    m = Model(17, 20, 6); r = np.hypot(m.X - 8.5, m.Y - 8); m.where((r < 7.8) & (r > 5.6) & (m.Z > 1) & (m.Z < 5), GOLD); m.ball(8.5, 17, 3, 3, 2.8, 2.8, (236, 84, 120)); m.ball(7.6, 18, 4.4, .9, .9, .9, WHITE); return m
@model
def shiny_star():
    m = Model(21, 20, 4); a = np.arctan2(m.X - 10.5, m.Y - 9.4); r = np.hypot(m.X - 10.5, m.Y - 9.4); q = np.abs((a / (2 * np.pi) * 5 + .5) % 1 - .5) * 2; m.where(r < 10.4 - 5.8 * q, SILVER); m.paint((q > .7) & (r < 7), SILVER2); m.paint(r < 1.8, GOLD); return m
@model
def pip():
    """What she thinks is an egg. Only for the little pictures on the screen."""
    m = Model(21, 23, 21); m.ball(10.5, 11.5, 10.5, 10, 11, 10, (150, 72, 34)); m.speckle((150, 72, 34), (170, 88, 44), .2); m.speckle((150, 72, 34), (128, 58, 28), .15); x = 10.5 + 1.6 * np.sin(m.Y * .9) + .8 * np.sin(m.Y * 2.1); m.paint((np.abs(m.X - x) < .9) & (m.Z > 10), (44, 22, 14)); return m
@model
def golf_ball():  # v 0.12
    m = Model(17, 17, 17); m.ball(8.5, 8.5, 8.5, 8.4, 8.4, 8.4, WHITE); m.paint(((m.X.astype(int) + m.Y.astype(int) * 2 + m.Z.astype(int) * 3) % 5 == 0), (214, 218, 226)); return m
@model
def pingpong():
    m = Model(19, 19, 19); m.ball(9.5, 9.5, 9.5, 9.4, 9.4, 9.4, (250, 244, 232)); m.paint(np.abs(m.Y - 9.5) < .6, (232, 222, 206)); return m
@model
def bauble():  # v 0.11, no face: that is painted on in the game
    """She is a decoration."""
    m = Model(35, 44, 35); C = 17.5; m.ball(C, 17.5, C, 17.3, 17.3, 17.3, (206, 40, 62)); a = np.arctan2(m.Z - C, m.X - C)
    m.paint((np.abs(m.Y - 24 - 1.6 * np.sin(a * 8)) < 1.5), GOLD); m.paint((np.abs(m.Y - 11 - 1.6 * np.sin(a * 8 + 1.6)) < 1.5), GOLD); m.paint((np.abs(m.Y - 17.5) < 1) & (np.sin(a * 16) > .2), (250, 236, 220))
    m.tube(C, C, 5.4, 33, 38, GOLD); m.paint((m.Y > 33) & (np.sin(a * 10) > .6), GOLD2); r = np.hypot(m.X - C, m.Y - 40); m.where((r < 4) & (r > 2.4) & (np.abs(m.Z - C) < 1), GOLD2); return m


# ================================================================ the terrace
@model
def pot_big():  # v 0.2
    """Full of the very best soil. There is just one thing missing in it."""
    m = Model(50, 40, 50); C = 25; r = np.hypot(m.X - C, m.Z - C); w = 17 + 6 * m.Y / 40; m.where((r < w) & (m.Y < 34), TERRA); m.where((r < 24.6) & (m.Y > 31), TERRA); m.g[(r < w - 3) & (m.Y > 2)] = 0
    n = np.sin(m.X * .7) * np.sin(m.Z * .6 + 1) * 1.2; m.where((r < w - 2.9) & (m.Y > 2) & (m.Y < 35 + n), SOIL)
    m.paint((m.Y > 18) & (m.Y < 20) & (r > w - 2), TERRA2); m.paint((m.Y > 31) & (m.Y < 32) & (r > 20), TERRA2); m.speckle(TERRA, (212, 122, 86), .08); m.speckle(TERRA, TERRA2, .06); m.speckle(SOIL, SOIL2, .25); m.speckle(SOIL, SOIL3, .2); m.speckle(SOIL, (214, 206, 190), .015); return m
def potted(plant, seed, size=30, tall=60, color=TERRA, color2=TERRA2):
    m = Model(size + 14, tall, size + 14); C = (size + 14) / 2; r = np.hypot(m.X - C, m.Z - C); h = size * .8; w = size * .36 + size * .13 * m.Y / h
    m.where((r < w) & (m.Y < h), color); m.where((r < size / 2) & (m.Y > h - 4) & (m.Y < h), color2); m.where((r < w - 2) & (m.Y > h - 3) & (m.Y < h), SOIL); plant(m, C, h, rnd(seed)); return m
@model
def pot_lavender():  # v 0.18
    def grow(m, C, h, rg):
        for i in range(46):
            a = rg.uniform(0, 6.3); d = rg.uniform(2, 14); t = rg.uniform(20, 33); x, z = C + np.cos(a) * d, C + np.sin(a) * d; m.line((C + np.cos(a) * d * .3, h, C + np.sin(a) * d * .3), (x, h + t * .7, z), .7, (122, 150, 110)); m.line((x, h + t * .66, z), (x + np.cos(a) * 1.5, h + t, z + np.sin(a) * 1.5), 1.3, [(150, 118, 198), (128, 96, 180), (174, 146, 214)][i % 3])
    return potted(grow, 3, 30, 60)
@model
def pot_tulips():
    def grow(m, C, h, rg):
        for i in range(9):
            a = i * 2.4; d = 2.4 * np.sqrt(i) * 1.5; x, z = C + np.cos(a) * d, C + np.sin(a) * d; t = rg.uniform(18, 27); c = [(226, 74, 74), (248, 200, 84), (238, 150, 176)][i % 3]; m.line((x, h, z), (x, h + t, z), .8, LEAF2); m.line((x, h, z), (x + np.cos(a) * 5, h + t * .7, z + np.sin(a) * 5), 1.1, LEAF); m.ball(x, h + t + 2.4, z, 3.3, 4.2, 3.3, c); m.g[(np.hypot(m.X - x, m.Z - z) < 1.8) & (m.Y > h + t + 4)] = 0
    return potted(grow, 4, 28, 62, (96, 140, 172), (76, 118, 150))
@model
def pot_ball():
    def grow(m, C, h, rg):
        m.line((C, h, C), (C, h + 14, C), 1.6, BARK2); n = np.sin(m.X * .9) * np.sin(m.Y * .8) * np.sin(m.Z * 1.0); d = np.sqrt((m.X - C) ** 2 + (m.Y - h - 27) ** 2 + (m.Z - C) ** 2); m.where(d < 15.4 + n * 1.2, LEAF2); m.speckle(LEAF2, LEAF, .35); m.speckle(LEAF2, (42, 92, 48), .3)
    return potted(grow, 5, 32, 72, (92, 96, 108), (74, 78, 90))
@model
def watering_can():  # v 0.2
    m = Model(74, 48, 26); C = 13; Z = (108, 152, 132); Z2 = (86, 130, 112); m.tube(28, C, 12.6, 0, 30, Z); m.tube(28, C, 11, 2, 31, None); m.line((38, 8, C), (62, 30, C), 2.6, Z); m.line((60, 28, C), (68, 36, C), 5.0, Z2); m.g[(m.X + m.Y > 107)] = 0
    a = np.hypot(m.X - 26, (m.Y - 30)); m.where((a < 14) & (a > 11.4) & (np.abs(m.Z - C) < 2) & (m.Y > 28), Z2); a = np.hypot(m.X - 14, m.Y - 18); m.where((a < 13) & (a > 10.2) & (np.abs(m.Z - C) < 2) & (m.X < 16), Z2); m.paint((m.Y > 27) & (m.Y < 30), Z2); m.paint((m.Y > 4) & (m.Y < 6), Z2); m.speckle(Z, (124, 168, 148), .1); return m
@model
def wellies():  # v 0.2
    m = Model(44, 44, 34)
    for i, x in enumerate((11, 33)):
        c = YELLOW; m.where((np.hypot(m.X - x, (m.Z - 12)) < 7.4) & (m.Y > 8) & (m.Y < 42 - i * 3), c); m.ball(x, 6, 18, 7.6, 8, 15, c); m.g[(np.hypot(m.X - x, m.Z - 12) < 5.4) & (m.Y > 14)] = 0; m.paint((np.abs(m.X - x) < 9) & (m.Y > 37 - i * 3), RED); m.paint((np.abs(m.X - x) < 9) & (m.Y < 3), BLACK)
    m.speckle(YELLOW, YELLOW2, .06); return m
@model
def garden_table():  # v 0.24
    m = Model(84, 38, 84); C = 42; r = np.hypot(m.X - C, m.Z - C); m.where((r < 41) & (m.Y > 34), WOOD); m.g[(r < 41) & (m.Y > 34) & ((m.X.astype(int) % 9) == 0) & (r < 36)] = 0; m.grain(WOOD, WOOD2, 2, .35, 11); m.where((r < 41.4) & (r > 37) & (m.Y > 33), WOOD4); m.where((r < 3.4) & (m.Y > 34), None)
    for i in range(4): a = i * np.pi / 2 + .785; m.line((C + np.cos(a) * 30, 0, C + np.sin(a) * 30), (C + np.cos(a) * 24, 35, C + np.sin(a) * 24), 2.6, WOOD4)
    m.where((np.abs(np.abs(m.X - C) - np.abs(m.Z - C)) < 2) & (m.Y > 12) & (m.Y < 15) & (r < 29), WOOD4); m.speckle(WOOD, WOOD3, .08); return m
@model
def garden_chair():  # v 0.24
    m = Model(44, 84, 44); c, c2 = (92, 140, 128), (74, 118, 108)
    for x in (4, 40):
        m.line((x, 0, 38), (x, 40, 36), 2, c2); m.line((x, 0, 6), (x, 82, 4), 2, c2); m.line((x, 52, 6), (x, 50, 40), 2, c2); m.line((x, 38, 38), (x, 50, 40), 2, c2)
    for i in range(6): m.box(3, 36, 5 + i * 6, 41, 39, 10 + i * 6, c)
    for i in range(5): m.box(3, 46 + i * 7, 2, 41, 51 + i * 7, 5, c)
    m.grain(c, c2, 0, .25, 9); return m
@model
def parasol():  # v 0.3. It stands in the hole of the table
    m = Model(108, 92, 108); C = 54; r = np.hypot(m.X - C, m.Z - C); a = np.arctan2(m.Z - C, m.X - C); eight = np.cos(((a / (np.pi / 4)) % 1 - .5) * np.pi / 4) / np.cos(np.pi / 8); q = r * eight; top = 90 - q * .46
    m.where((q < 53) & (m.Y < top) & (m.Y > top - 2.2), CREAM); m.paint((np.floor(a / (np.pi / 4)).astype(int) % 2 == 0) & (q < 53) & (m.Y > 50), RED); m.where((q < 53) & (q > 50.4) & (m.Y < top) & (m.Y > top - 6 - 1.4 * np.sin(a * 24)), CREAM); m.paint((np.floor(a / (np.pi / 4)).astype(int) % 2 == 0) & (q > 50) & (m.Y > 50), RED)
    m.where((r < 1.9) & (m.Y < 92), WOOD2); m.ball(C, 90, C, 3, 2.4, 3, WOOD4); return m
@model
def lantern():  # v 0.16
    m = Model(20, 34, 20); m.box(1, 0, 1, 19, 3, 19, DARK); m.box(2, 24, 2, 18, 27, 18, DARK); m.box(5, 27, 5, 15, 29, 15, DARK)
    for x in (2, 16):
        for z in (2, 16): m.box(x, 3, z, x + 2, 24, z + 2, DARK)
    m.tube(10, 10, 4, 3, 13, CREAM); m.ball(10, 16, 10, 1.8, 3.4, 1.8, (255, 190, 90, 1)); r = np.hypot(m.X - 10, m.Y - 30); m.where((r < 4) & (r > 2.6) & (np.abs(m.Z - 10) < 1) & (m.Y > 29), DARK); return m
def stick(left):  # v 0.1. The joke is still on it
    m = Model(92, 5, 20); e = np.where(m.X < 10, np.hypot(m.X - 10, m.Z - 10), np.where(m.X > 82, np.hypot(m.X - 82, m.Z - 10), np.abs(m.Z - 10))); m.where(e < 9.8, (232, 200, 150)); m.grain((232, 200, 150), (216, 180, 128), 0, .4, 13)
    for i, ch in enumerate("BECAUSE IT WAS FROZEN"):
        pass
    x = 12
    for ch in "WHY DID THE POPSICLE":
        for k, on in enumerate(F.get(ch, "0" * 15)):
            if on == "1": m.box(x + k % 3, 4, 7 + k // 3, x + k % 3 + 1, 5, 8 + k // 3, (150, 96, 60))
        x += 4
        if x > 80: break
    crack = 46 + 3.2 * np.sin(m.Z * 1.1) + 1.6 * np.sin(m.Z * 2.7 + m.Y); m.g[(m.X > crack) if left else (m.X < crack)] = 0; m.paint(np.abs(m.X - crack) < 1.4, (246, 226, 188))
    m.g = m.g[:50] if left else m.g[42:]; return m
MODELS["stick_a"] = lambda: stick(True); MODELS["stick_b"] = lambda: stick(False)
@model
def guacamole():  # v 0.085
    """The best that she has ever made. And it is still full."""
    C = 20; m = Model(40, 32, 40); r = np.hypot(m.X - C, m.Z - C); out = 8.4 + 11.2 * np.clip(m.Y / 18, 0, 1) ** .8; inn = out - 2.3
    m.where((r < out) & (m.Y < 18), WHITE); m.paint((m.Y >= 11) & (m.Y < 14), BLUE2); m.paint((m.Y >= 9) & (m.Y < 10), SKY); m.g[(r < inn) & (m.Y > 2)] = 0
    G, G2, G3 = (166, 194, 92), (140, 172, 74), (190, 210, 122); n = np.sin(m.X * .9 + 1) * np.sin(m.Z * .8) + .6 * np.sin(m.X * .4 - m.Z * .5); hill = 13.5 + 5.2 * np.cos(np.clip(r / 17.5, 0, 1) * np.pi / 2) + n * .9
    m.where((r < inn) & (m.Y > 2) & (m.Y < hill), G); m.speckle(G, G2, .28); m.speckle(G, G3, .22); m.speckle(G, (214, 76, 62), .035); m.speckle(G, WHITE, .03); m.speckle(G2, (72, 122, 58), .12)
    for cx, cz, a, t in ((13, 17, .5, .34), (24, 14, 2.3, -.28), (25, 25, 1.2, .30)):
        v = m.Y - 14; u = (m.X - cx) * np.cos(a) + (m.Z - cz) * np.sin(a); w = -(m.X - cx) * np.sin(a) + (m.Z - cz) * np.cos(a) - v * t
        m.where((np.abs(w) < .95) & (v > 0) & (v < 14) & (np.abs(u) < .8 + 6.4 * v / 14), (236, 184, 88))
    m.speckle((236, 184, 88), (214, 156, 66), .16); m.speckle((236, 184, 88), (250, 214, 140), .12); return m
@model
def crumb():  # v 0.1. From the film
    m = Model(11, 10, 11)
    for x, y, z, q in ((5, 4, 5, 3.6), (3, 6, 4, 2.6), (8, 6, 6, 2.6), (5, 7, 8, 2.2)): m.ball(x, y, z, q, q * .92, q, (255, 248, 226))
    m.speckle((255, 248, 226), (244, 222, 170), .25); return m
@model
def ant():  # v 0.07
    m = Model(9, 8, 15); A, B = (58, 34, 30), (84, 50, 42)
    m.ball(4.5, 4, 3, 2.6, 2.4, 3.2, A); m.ball(4.5, 3.6, 7.4, 1.6, 1.6, 2, B); m.ball(4.5, 4.2, 11.4, 2.2, 2.0, 2.2, A)
    for z in (6, 8, 9):
        for s in (-1, 1): m.line((4.5 + s, 3.4, z), (4.5 + s * 3.9, .4, z + (z - 7.6) * .9), .5, A)
    for s in (-1, 1): m.line((4.5 + s, 5.6, 12.6), (4.5 + s * 2.4, 7.4, 14.6), .5, A); m.box(4 + (1 if s > 0 else -1), 4, 13, 5 + (1 if s > 0 else -1), 5, 14, WHITE)
    return m


# ================================================================ the lawn
@model
def gnome():  # v 0.17
    """He is made of concrete. He has never moved. Ask anybody."""
    m = Model(40, 74, 34); C = 20; m.tube(C, 16, 11.5, 0, 4, (110, 128, 92)); m.tube(C, 16, 10.6, 4, 30, (72, 104, 168), 9.4)
    for s in (-1, 1): m.ball(C + s * 5, 5, 20, 4.6, 3.2, 7, WALNUT)
    m.where((np.abs(m.Y - 17) < 1.8) & (np.hypot(m.X - C, m.Z - 16) < 10.8), WALNUT); m.box(C - 2, 15, 25, C + 2, 19, 27, GOLD); m.ball(C, 38, 16, 9, 9, 8.6, SKIN); a = np.clip((44 - m.Y) / 26, 0, 1)
    m.where((np.abs(m.X - C) < 9.4 * a ** .5 * (1 - (a > .8) * (a - .8) * 3)) & (m.Y < 40) & (m.Y > 20) & (m.Z > 20) & (m.Z < 27.4 - 2 * np.abs(m.X - C) / 9), WHITE); m.ball(C, 38.6, 25.4, 2.4, 2.2, 2.2, PINK2)
    for s in (-1, 1): m.box(C + s * 4 - 1, 41, 23, C + s * 4 + 1, 44, 25, BLACK)
    h = np.clip((m.Y - 44) / 28, 0, 1); m.where((np.hypot(m.X - C - 3 * h ** 2, m.Z - 16) < 10.6 * (1 - h) ** .8 + .6) & (m.Y > 44) & (m.Y < 73), RED); m.where((np.hypot(m.X - C, m.Z - 16) < 11.4) & (m.Y > 43) & (m.Y < 46), RED2)
    m.line((C - 10, 27, 17), (C - 12, 18, 26), 2.8, (62, 92, 152)); m.line((C + 10, 27, 17), (C + 12, 18, 26), 2.8, (62, 92, 152)); m.ball(C - 12, 17, 27, 2.6, 2.6, 2.6, SKIN); m.ball(C + 12, 17, 27, 2.6, 2.6, 2.6, SKIN)
    m.speckle(RED, RED2, .05); m.speckle((72, 104, 168), (62, 92, 152), .1); m.speckle(WHITE, (226, 230, 236), .12); m.speckle(RED, MOSS, .012); return m
@model
def gnome_rod():  # v 0.17
    m = Model(5, 60, 70); m.line((2.5, 4, 4), (2.5, 56, 60), 1.1, WOOD2); m.line((2.5, 55, 60), (2.5, 3, 64), .6, WHITE); m.ball(2.5, 4, 64, 2.2, 2.2, 2.2, RED); return m
@model
def snail_body():  # v 0.09
    m = Model(14, 22, 46); c, c2 = (206, 178, 132), (186, 156, 110); L = m.Z / 46; m.where((np.abs(m.X - 7) < 5.6 * np.sin(np.pi * (.12 + .80 * L)) ** .6) & (m.Y < 2 + 3.4 * np.sin(np.pi * L) + 4 * np.clip(L - .7, 0, 1)), c); m.ball(7, 9, 37, 4.2, 6.4, 4.6, c); m.ball(7, 12.6, 39, 4.2, 4, 4.4, c); m.speckle(c, c2, .2)
    m.box(4, 11, 43, 10, 12, 44, (120, 84, 60)); return m
@model
def snail_eye():
    m = Model(5, 12, 5); m.box(2, 0, 2, 3, 8, 3, (206, 178, 132)); m.ball(2.5, 9.4, 2.5, 2.3, 2.3, 2.3, WHITE); m.box(2, 9, 4, 3, 11, 5, BLACK); return m
@model
def snail_shell():  # v 0.09. With a number: it is a race
    m = Model(16, 34, 34); r = np.hypot(m.Y - 17, m.Z - 17); a = np.arctan2(m.Y - 17, m.Z - 17); w = 7.4 * np.sqrt(np.clip(1 - (r / 17) ** 2, 0, 1)) + .8; m.where((np.abs(m.X - 8) < w) & (r < 16.8), (190, 110, 70)); s = np.sin(a + r * .62); m.paint(s > .45, (226, 160, 100)); m.paint(s < -.72, (138, 76, 52))
    for s, f in ((-1, 1), (1, -1)): q = (np.hypot(m.Y - 17, m.Z - 17) < 7.4) & (s * (m.X - 8) > w - 1.6); m.paint(q, WHITE)
    for y in range(12, 22): m.paint((np.abs(m.Y - y - .5) < .6) & (np.abs(m.Z - 17) < 1.2) & (np.abs(m.X - 8) > w - 1.6), BLACK)
    return m
@model
def flower_daisy():  # v 0.14
    m = Model(17, 44, 17); C = 8.5; m.line((C, 0, C), (C + 1, 38, C), .8, LEAF2); m.line((C, 8, C), (C + 6, 16, C + 2), 1.1, LEAF); a = np.arctan2(m.Z - C, m.X - C - 1); r = np.hypot(m.X - C - 1, m.Z - C); m.where((r < 7.4 * (.72 + .28 * np.cos(a * 9))) & (np.abs(m.Y - 39 - r * .15) < .9), WHITE); m.ball(C + 1, 40.4, C, 2.6, 1.6, 2.6, YELLOW); return m
@model
def flower_tulip():
    m = Model(15, 50, 15); C = 7.5; m.line((C, 0, C), (C, 38, C), .9, LEAF2); m.line((C, 0, C), (C + 5, 26, C + 3), 1.2, LEAF); m.line((C, 0, C), (C - 5, 20, C - 3), 1.2, LEAF); m.ball(C, 43, C, 4.6, 6.4, 4.6, (232, 90, 84)); m.g[(np.hypot(m.X - C, m.Z - C) < 2.8) & (m.Y > 44)] = 0; m.speckle((232, 90, 84), (246, 122, 104), .2); return m
@model
def flower_blue():
    m = Model(17, 40, 17); C = 8.5; m.line((C, 0, C), (C, 22, C), .9, LEAF2); m.line((C, 0, C), (C + 5, 14, C + 4), 1.2, LEAF)
    for y in range(18, 39, 3): q = 3.6 - (y - 18) * .11; [m.ball(C + np.cos(i * 1.57 + y) * q, y, C + np.sin(i * 1.57 + y) * q, 1.7, 1.5, 1.7, [(96, 110, 214), (126, 140, 232)][i % 2]) for i in range(4)]
    return m
@model
def dandelion():  # v 0.14
    m = Model(21, 50, 21); C = 10.5; m.line((C, 0, C), (C, 38, C), .8, (150, 170, 110)); d = np.sqrt((m.X - C) ** 2 + (m.Y - 40) ** 2 + (m.Z - C) ** 2); g = rnd(3).random(m.g.shape); m.where((d < 9.4) & (d > 8) & (g > .35), WHITE); m.where((d < 8) & (g > .93), (236, 240, 246)); m.ball(C, 39.6, C, 1.6, 1.6, 1.6, (150, 130, 96)); return m
@model
def molehill():  # v 0.22
    m = Model(44, 22, 44); C = 22; n = np.sin(m.X * .6) * np.sin(m.Z * .55 + 1) * 2.2 + np.sin(m.X * 1.3 + m.Z) * .8; m.where(m.Y < 19 * np.exp(-((m.X - C) ** 2 + (m.Z - C) ** 2) / 190) - 1.4 + n * .7, SOIL); m.speckle(SOIL, SOIL2, .28); m.speckle(SOIL, SOIL3, .2); m.speckle(SOIL, STONE, .01); return m
@model
def sandcastle():  # v 0.22
    m = Model(62, 44, 62); S, S2, S3 = (232, 204, 148), (218, 186, 128), (242, 218, 168)
    m.where(m.Y < 5 - np.clip(np.maximum(np.abs(m.X - 31), np.abs(m.Z - 31)) - 24, 0, 9), S)
    for x, z in ((12, 12), (50, 12), (12, 50), (50, 50)): m.tube(x, z, 8, 0, 24, S, 6.6); m.g[(m.Y > 21) & (np.hypot(m.X - x, m.Z - z) > 2.6) & (np.hypot(m.X - x, m.Z - z) < 9) & (np.sin(np.arctan2(m.Z - z, m.X - x) * 4) > 0)] = 0
    for A, B in ((m.X, m.Z), (m.Z, m.X)): m.where(((np.abs(B - 12) < 3) | (np.abs(B - 50) < 3)) & (A > 12) & (A < 50) & (m.Y < 14 - 2.4 * ((A.astype(int) // 4) % 2)), S)
    m.tube(31, 31, 10, 0, 34, S, 8); m.g[(m.Y > 31) & (np.sin(np.arctan2(m.Z - 31, m.X - 31) * 5) > 0) & (np.hypot(m.X - 31, m.Z - 31) < 10)] = 0; m.g[(np.abs(m.X - 31) < 4.4) & (m.Y < 9) & (m.Y > 1) & (m.Z > 44)] = 0
    m.line((31, 33, 31), (31, 43, 31), .7, WOOD4); m.box(32, 38, 30, 38, 43, 31, RED); m.speckle(S, S2, .22); m.speckle(S, S3, .16); return m
@model
def spade():  # v 0.2
    m = Model(20, 6, 62); m.box(2, 1, 0, 18, 3, 22, RED); m.g[(np.abs(m.X - 10) > 8.6 - np.clip(6 - m.Z, 0, 6) * .9)] = 0; m.box(2, 3, 2, 4, 4, 22, RED2); m.box(16, 3, 2, 18, 4, 22, RED2); m.line((10, 2.6, 20), (10, 2.6, 54), 2, YELLOW); m.box(3, 1, 53, 17, 5, 57, YELLOW); return m
@model
def bucket():  # v 0.2
    m = Model(34, 40, 34); C = 17; m.tube(C, C, 11, 0, 26, BLUE, 15); m.g[(np.hypot(m.X - C, m.Z - C) < 9.4 + 4 * m.Y / 26) & (m.Y > 2)] = 0; m.where((np.hypot(m.X - C, m.Z - C) < 16.4) & (np.hypot(m.X - C, m.Z - C) > 13) & (m.Y > 23) & (m.Y < 26), BLUE2); a = np.hypot(m.X - C, m.Y - 24); m.where((a < 15.4) & (a > 13.8) & (np.abs(m.Z - C) < 1) & (m.Y > 24), WHITE); m.speckle(BLUE, (92, 144, 204), .1); return m
@model
def slab():  # v 0.25. One of the stones in the lawn
    m = Model(26, 4, 22); q = ((m.X - 13) / 12.8) ** 4 + ((m.Z - 11) / 10.8) ** 4 + .08 * np.sin(m.X) * np.sin(m.Z * 1.3); m.where(q < 1, STONE); m.speckle(STONE, STONE2, .25); m.speckle(STONE, STONE3, .2); m.speckle(STONE, MOSS, .03); m.g[(q > .8) & (m.Y > 3)] = 0; return m
@model
def rock():  # v 0.22
    m = Model(24, 16, 22); n = np.sin(m.X * .7) * np.sin(m.Y * .6 + 1) * np.sin(m.Z * .8); m.where(((m.X - 12) / 11.6) ** 2 + ((m.Y - 4) / 11) ** 2 + ((m.Z - 11) / 10.6) ** 2 < 1 + .2 * n, STONE); m.speckle(STONE, STONE2, .3); m.speckle(STONE, STONE3, .2); m.paint((m.Y > 11) & (n > 0), MOSS); return m
@model
def lily():  # v 0.2. It carries a cat. Barely
    m = Model(40, 5, 40); r = np.hypot(m.X - 20, m.Z - 20); a = np.arctan2(m.Z - 20, m.X - 20); m.where((r < 19.5) & (m.Y < 2) & (np.abs(a - .4) > .16 * (r > 4)), (86, 150, 92)); m.where((r < 19.5) & (r > 18) & (m.Y < 3) & (np.abs(a - .4) > .16), (110, 172, 108)); m.paint((np.sin(a * 9) > .9) & (r > 3), (110, 172, 108)); m.speckle((86, 150, 92), (72, 130, 82), .15); return m
@model
def lily_flower():  # v 0.14
    m = Model(21, 11, 21); C = 10.5; a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C)
    for k, (w, h, s) in enumerate(((10, 3, 0), (7.4, 6, .4), (4.6, 9, .8))): m.where((r < w * (.66 + .34 * np.cos((a + s) * 7))) & (np.abs(m.Y - 1 - h * (r / w) ** 1.6) < 1.0), [(246, 200, 216), (250, 220, 230), WHITE][k])
    m.ball(C, 3, C, 1.8, 1.8, 1.8, YELLOW); return m
@model
def reed():  # v 0.18
    m = Model(20, 86, 20); rg = rnd(9)
    for i in range(9): x, z = rg.uniform(6, 14, 2); h = rg.uniform(46, 80); b = rg.uniform(-5, 5, 2); m.line((x, 0, z), (x + b[0], h, z + b[1]), .8, [LEAF, LEAF2, LEAF3][i % 3]); (m.line((x + b[0], h - 14, z + b[1]), (x + b[0], h - 2, z + b[1]), 1.7, (118, 76, 48)) if i % 3 == 0 else None)
    return m
@model
def solar_lamp():  # v 0.14
    m = Model(17, 46, 17); C = 8.5; m.tube(C, C, 1.4, 0, 28, STEEL2); m.tube(C, C, 7, 28, 30, STEEL2); m.tube(C, C, 5.4, 30, 38, (255, 214, 140, 1)); m.tube(C, C, 8, 38, 40, STEEL2); m.tube(C, C, 5, 40, 42, DARK); a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C); m.where((np.abs(np.sin(a * 2)) < .22) & (r < 6.4) & (r > 4.8) & (m.Y > 30) & (m.Y < 38), STEEL2); return m
@model
def sprinkler():  # v 0.16
    m = Model(30, 26, 30); C = 15; m.tube(C, C, 9, 0, 3, (72, 122, 92)); m.tube(C, C, 3, 3, 14, YELLOW); m.tube(C, C, 4.4, 14, 17, (72, 122, 92)); return m
@model
def sprinkler_arm():
    m = Model(40, 7, 7); m.box(2, 2, 2, 38, 5, 5, YELLOW); m.box(16, 1, 1, 24, 6, 6, RED); m.ball(2.5, 4.5, 3.5, 2.4, 2.4, 2.4, RED); m.ball(37.5, 4.5, 3.5, 2.4, 2.4, 2.4, RED); return m
@model
def hose():  # v 0.2
    m = Model(64, 16, 64); C = 32; G, G2 = (74, 144, 92), (104, 176, 112); a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C)
    for k in range(3): R = 20 + k * 1.8; m.where((r - R - .8 * np.sin(a * 3 + k)) ** 2 + (m.Y - 2.6 - k * 4.4) ** 2 < 5.6, G if k % 2 else G2)
    m.paint(np.sin(a * 26) > .86, WHITE); m.line((50, 2.6, 36), (62, 2.6, 60), 2.3, G2); return m
@model
def line_pole():  # v 0.25
    m = Model(40, 116, 6); m.box(18, 0, 1, 22, 116, 5, (226, 226, 222)); m.box(2, 106, 1, 38, 109, 5, (226, 226, 222)); m.speckle((226, 226, 222), (200, 200, 198), .1); [m.box(x, 109, 2, x + 2, 111, 4, STEEL2) for x in (3, 13, 25, 35)]; return m
@model
def wash_sheet():  # v 0.22
    m = Model(76, 66, 4); w = 1.5 + 1.2 * np.sin(m.X * .32); m.where(np.abs(m.Z - w) < 1.0, (244, 244, 240)); d = ((m.X.astype(int) + 3) % 14 < 3) & ((m.Y.astype(int) + (m.X.astype(int) // 14 % 2) * 7) % 14 < 3); m.paint(d, (120, 176, 214)); m.paint((m.Y < 3) | (m.Y > 62), (208, 226, 238)); return m
@model
def wash_shirt():  # v 0.2
    m = Model(58, 52, 5); m.box(14, 0, 1, 44, 46, 4, YELLOW); m.where((np.abs(np.abs(m.X - 29) - 20 + (m.Y - 40) * .4) < 6) & (m.Y > 24) & (m.Y < 46) & (m.Z > 1) & (m.Z < 4), YELLOW); m.g[(np.hypot(m.X - 29, m.Y - 47) < 6)] = 0; m.ball(29, 22, 3.6, 8, 10, 1, LEAF2); m.ball(29, 21, 4, 6, 8, 1, (214, 226, 140)); m.ball(29, 18, 4.4, 3, 3.2, 1, (130, 78, 46)); m.speckle(YELLOW, YELLOW2, .06); return m
def wash_sock(c, c2):
    m = Model(26, 40, 6); m.box(4, 12, 1, 16, 40, 5, c); m.ball(12, 10, 3, 9, 8.4, 2.6, c); m.ball(18, 7, 3, 7.4, 6, 2.6, c); m.paint((m.Y > 34), c2); m.paint((m.Y.astype(int) % 8 < 3) & (m.Y > 14) & (m.Y < 34), c2); m.paint(m.X > 20, c2); return m
MODELS["wash_sock_a"] = lambda: wash_sock((92, 144, 204), WHITE); MODELS["wash_sock_b"] = lambda: wash_sock((214, 92, 84), (250, 226, 160))
@model
def garden_wall():  # v 0.32, 25.6 long. A cat can sit on it, and does
    m = Model(80, 32, 11); rg = rnd(5); y = 0; m.box(0, 0, 2, 80, 28, 9, MORTAR)
    while y < 28:
        h = int(rg.integers(5, 8)); h = min(h, 28 - y); x = -int(rg.integers(0, 8))
        while x < 80:
            w = int(rg.integers(8, 17)); c = [STONE, STONE2, STONE3, (142, 138, 132)][int(rg.integers(0, 4))]; d = int(rg.integers(0, 2)); m.box(x + 1, y + 1, 1 + d, min(x + w, 80), y + h, 10 - d, c); x += w
        y += h
    m.box(0, 28, 0, 80, 32, 11, STONE3); [m.box(x, 28, 0, x + 1, 32, 11, MORTAR) for x in (0, 20, 40, 60)]; m.speckle(STONE3, STONE, .15); m.speckle(STONE, STONE2, .12); m.speckle(STONE2, MOSS, .04); m.speckle(STONE3, MOSS2, .02); return m
@model
def compost():  # v 0.28
    """Everything that is left over ends up in here. It is the warmest place in the garden."""
    m = Model(84, 52, 72)
    for y in range(0, 50, 9):
        m.box(2, y, 0, 82, y + 6, 4, WOOD); m.box(0, y + 1, 2, 4, y + 7, 70, WOOD2); m.box(80, y + 1, 2, 84, y + 7, 70, WOOD2)
        if y < 14: m.box(2, y, 68, 82, y + 6, 72, WOOD)
    for x in (3, 77):
        for z in (3, 65): m.box(x, 0, z, x + 5, 52, z + 5, WOOD4)
    n = np.sin(m.X * .35) * np.sin(m.Z * .4 + 1) * 2.4 + np.sin(m.X * .9 + m.Z * .7); m.where((m.X > 4) & (m.X < 80) & (m.Z > 4) & (m.Z < 68) & (m.Y < 12 + 22 * np.exp(-((m.X - 42) ** 2 / 800 + (m.Z - 26) ** 2 / 620)) + n), SOIL); m.speckle(SOIL, SOIL2, .25); m.speckle(SOIL, SOIL3, .2)
    m.speckle(SOIL, (196, 150, 70), .012); m.speckle(SOIL, (150, 176, 80), .014); m.speckle(SOIL, (214, 110, 70), .008); m.grain(WOOD, WOOD2, 0, .35, 13); return m
@model
def pumpkin():  # v 0.22
    m = Model(34, 28, 34); C = 17; a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C); w = 1 + .07 * np.abs(np.cos(a * 5)); m.where((r / (15.4 * w)) ** 2 + ((m.Y - 11) / 11) ** 2 < 1, ORANGE); m.paint(np.abs(np.cos(a * 5)) < .22, (206, 108, 38)); m.line((C, 20, C), (C + 3, 27, C), 1.8, LEAF2); m.speckle(ORANGE, (246, 154, 74), .08); return m
@model
def tomato_plant():  # v 0.2
    m = Model(34, 74, 34); C = 17; rg = rnd(8); m.box(16, 0, 16, 18, 74, 18, WOOD2)
    for i in range(26): y = 6 + i * 2.4; a = i * 2.4; q = 12 - y * .07; x, z = C + np.cos(a) * q, C + np.sin(a) * q; m.line((C, y, C), (x, y + 3, z), .8, LEAF2); m.ball(x, y + 3, z, 4, 1.6, 4, LEAF if i % 2 else LEAF2)
    for i in range(9): y = 12 + i * 5.6; a = i * 2.1 + 1; m.ball(C + np.cos(a) * 8, y, C + np.sin(a) * 8, 3.4, 3.2, 3.4, RED if i % 3 else ORANGE)
    return m
@model
def salad():  # v 0.2
    m = Model(26, 18, 26); C = 13; a = np.arctan2(m.Z - C, m.X - C); r = np.hypot(m.X - C, m.Z - C)
    for k in range(4): w = 12.6 - k * 2.8; h = 3 + k * 3.4; m.where((r < w * (.84 + .16 * np.cos(a * (6 - k) + k))) & (np.abs(m.Y - h * .5 - (r / w) ** 2 * h * .5) < 1.1), [LEAF2, LEAF, LEAF3, (170, 210, 120)][k])
    return m
@model
def carrot_top():  # v 0.18
    m = Model(22, 24, 22); C = 11; rg = rnd(4); m.tube(C, C, 3.4, 0, 3, ORANGE)
    for i in range(16): a = i * 2.4; q = rg.uniform(3, 9); m.line((C, 2, C), (C + np.cos(a) * q, rg.uniform(12, 22), C + np.sin(a) * q), .8, LEAF if i % 2 else LEAF3)
    return m
@model
def gate():  # v 0.3
    m = Model(200, 50, 6)
    for i in range(20): x = i * 10; m.box(x + 1, 0, 2, x + 8, 44, 5, CREAM); m.where((np.abs(m.X - x - 4.5) < 3.6 - (m.Y - 44) * .9) & (m.Y > 44) & (m.Z > 2) & (m.Z < 5), CREAM)
    m.box(0, 8, 0, 200, 13, 2, CREAM2); m.box(0, 32, 0, 200, 37, 2, CREAM2); m.speckle(CREAM, CREAM2, .1); m.speckle(CREAM, MOSS, .01); return m
@model
def hedge():  # v 0.45, 36 long
    m = Model(80, 58, 16); n = np.sin(m.X * .42) * np.sin(m.Y * .38 + 1) + .7 * np.sin(m.X * .9 + m.Y * .8) * np.sin(m.Y * 1.1); d = np.minimum(m.Z, 16 - m.Z); m.where((d > 1.6 + 1.1 * n) & (m.Y < 55 + 1.6 * n), (52, 96, 56)); m.speckle((52, 96, 56), (70, 120, 66), .35); m.speckle((52, 96, 56), (38, 74, 46), .3); m.g[(rnd(6).random(m.g.shape) > .9) & (d < 3)] = 0; return m


# ================================================================ the rain gutter. v 0.25
@model
def gutter():
    m = Model(200, 26, 44); r = np.hypot(m.Y - 24, m.Z - 22); m.where((r < 22) & (r > 19.6) & (m.Y < 24), (150, 158, 166)); m.where((m.Y > 22) & (m.Y < 25) & ((np.abs(m.Z - 1.6) < 1.6) | (np.abs(m.Z - 42.4) < 1.6)), (172, 180, 188)); m.paint((np.abs(m.X - 100) < 2), (128, 136, 146)); m.paint((np.abs(m.X - 4) < 2) | (np.abs(m.X - 196) < 2), (128, 136, 146)); m.speckle((150, 158, 166), (138, 146, 156), .12); m.speckle((150, 158, 166), (120, 142, 110), .03); return m
@model
def leaf_pile():  # v 0.2
    m = Model(44, 14, 36); rg = rnd(12)
    for i in range(70): x, z = rg.normal(22, 8), rg.normal(18, 6.5); q = np.hypot((x - 22) / 18, (z - 18) / 15); y = max(1.2, 10 * (1 - q)) * rg.uniform(.6, 1); m.ball(x, y, z, rg.uniform(2.4, 4), .9, rg.uniform(2, 3.4), [(186, 112, 48), (152, 84, 44), (206, 150, 62), (122, 98, 52)][i % 4])
    return m


# ================================================================ movie night. v 0.32
@model
def sofa():
    m = Model(104, 46, 44); c, c2 = (88, 118, 158), (72, 100, 138); m.box(4, 6, 4, 100, 22, 40, c); m.box(4, 20, 0, 100, 44, 12, c); m.box(0, 6, 2, 12, 32, 42, c2); m.box(92, 6, 2, 104, 32, 42, c2); m.box(12, 22, 10, 51, 27, 42, c); m.box(53, 22, 10, 92, 27, 42, c); m.box(51, 21, 10, 53, 44, 43, c2)
    for x in (6, 94):
        for z in (6, 36): m.box(x, 0, z, x + 4, 6, z + 4, WALNUT)
    m.speckle(c, c2, .1); m.speckle(c, (102, 132, 172), .1); return m.bevel()
@model
def blanket():
    m = Model(70, 22, 40); n = 1.6 * np.sin(m.X * .35) + 1.2 * np.sin(m.Z * .5 + m.X * .1); top = 9 + 6 * np.exp(-((m.X - 20) ** 2) / 90) + 5 * np.exp(-((m.X - 50) ** 2) / 60) + n - np.clip(m.Z - 26, 0, 14) * 1.1; m.where((m.Y < top) & (m.Y > top - 4), (196, 84, 72)); q = ((m.X.astype(int) // 7) + (m.Z.astype(int) // 7)) % 2; m.paint(q == 0, (232, 196, 140)); m.paint((m.X.astype(int) % 7 == 0) | (m.Z.astype(int) % 7 == 0), (150, 58, 58)); return m
@model
def television():
    m = Model(76, 60, 14); m.box(0, 12, 5, 76, 58, 10, (30, 30, 36)); m.box(3, 15, 10, 73, 55, 11, (120, 170, 230, 1)); m.box(30, 4, 5, 46, 12, 9, (30, 30, 36)); m.box(18, 0, 1, 58, 4, 14, (30, 30, 36)); return m
@model
def shelf_books():
    m = Model(70, 84, 16); rg = rnd(2); m.box(0, 0, 0, 70, 84, 14, WALNUT2); [m.box(3, y + 3, 3, 67, y + 24, 14, None) for y in range(0, 80, 27)]; m.box(3, 3, 0, 67, 81, 2, WALNUT)
    for y in range(0, 80, 27):
        x = 4
        while x < 60: w = int(rg.integers(3, 6)); h = int(rg.integers(13, 20)); m.box(x, y + 3, 4, x + w, y + 3 + h, 12, [RED2, NAVY, TEAL, YELLOW2, CREAM2, LEAF2, PINK2][int(rg.integers(0, 7))]); x += w + (0 if rg.random() > .12 else 5)
    return m


# ================================================================ pieces of the crow that the first one did not have. v 0.085
B, B2, B3 = (34, 34, 46), (50, 52, 72), (66, 74, 106)
@model
def crow_head():
    m = Model(14, 15, 28); c = 7; m.ball(c, 7, 8, 5.7, 5.7, 6.8, B); m.ball(c, 9.6, 6, 4.4, 4.0, 5.2, B); m.line((c, 7.6, 13), (c, 6.6, 25), 1.75, (108, 106, 112)); m.line((c, 8.6, 13), (c, 7.6, 21), 1.7, (124, 122, 128)); m.g[(m.Z > 13.4) & (m.Y < 6.2)] = 0; m.speckle(B, B3, .10); return m
@model
def crow_jaw():
    m = Model(6, 5, 15); m.line((3, 3, 0), (3, 2.4, 11), 1.6, (84, 82, 88)); m.g[m.Y > 3.6] = 0; m.box(2, 3, 0, 4, 4, 8, (206, 96, 96)); return m
@model
def crow_eye():
    m = Model(5, 7, 7); m.ball(2, 3.5, 3.5, 2.4, 3.4, 3.4, (255, 214, 84)); m.ball(3.6, 3.6, 4.2, 1.6, 1.9, 1.9, BLACK); m.box(4, 5, 4, 5, 6, 5, WHITE); return m
@model
def crow_lid():
    m = Model(6, 8, 8); m.ball(2.4, 4, 4, 3.0, 4, 4, B2); return m
@model
def crow_leg():
    m = Model(13, 16, 15); g, g2 = (92, 88, 96), (70, 66, 74); m.line((6.5, 15, 4), (6.5, 2, 5), 1.1, g)
    for d in (-.7, 0, .7): m.line((6.5, 1, 5), (6.5 + np.sin(d) * 7, 1, 5 + np.cos(d) * 8.4), 1.0, g2)
    m.line((6.5, 1, 5), (6.5, 1, 1), 1.0, g2); return m
@model
def feather():  # v 0.1
    m = Model(9, 3, 34); L = m.Z / 34; m.where((np.abs(m.X - 4.5) < 3.8 * np.sin(np.pi * np.clip(L * 1.1 - .1, 0, 1)) ** .7) & (np.abs(m.Y - 1.5) < .8), B2); m.where((np.abs(m.X - 4.5) < .7) & (m.Z < 32), (150, 150, 164)); m.paint((m.X.astype(int) + m.Z.astype(int)) % 5 == 0, B3); return m


if __name__ == "__main__":
    K.OUT = sys.argv[1]; os.makedirs(K.OUT, exist_ok=True)
    for name, build in MODELS.items():
        if not sys.argv[2:] or name in sys.argv[2:]: build().save(name)
