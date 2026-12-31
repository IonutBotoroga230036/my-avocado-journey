"""Who lives under a compost heap, what ends up in one, and what comes out of it many years later.
python build_soil_props.py ../assets/props/soil [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. Next to every model stands how big one voxel
of it should be. 30 units are one meter down there, and 12 in the garden."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/soil"])
import build_kitchen_props as K
from build_kitchen_props import Model, F, RED, RED2, YELLOW, YELLOW2, ORANGE, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, OAK, OAK2, OAK3, LEAF, LEAF2, LEAF3, BLUE, BLUE2, NAVY, SKY, TERRA, TERRA2, SOIL, PINK, PINK2, BRASS, BRASS2, ROPE, ROPE2, CREAM, CREAM2, TEAL, WALNUT, WALNUT2
from build_garden import limb, BARK, BARK2, BARK3, MOSS, MOSS2, WOOD, WOOD2, WOOD3, WOOD4
from voxio import write_vox

W1, W2, W3, W4 = (204, 138, 122), (184, 114, 102), (224, 166, 148), (148, 84, 78)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f
def rnd(seed): return np.random.default_rng(seed)


# ================================================================ Humus. x is where he goes
@model
def worm_head():  # v 0.12
    """He has never seen anything, and he has never missed it."""
    m = Model(26, 22, 22); c = 11; r = 9.6 * np.sqrt(np.clip(1 - ((m.X - 9) / 16.0) ** 2, 0, 1)) ** .8; r = np.where(m.X < 9, 9.2, r); d = np.hypot(m.Y - c, m.Z - c); m.where((d < r) & (m.X < 25), W1)
    for x in (2, 7, 12.5): m.paint((np.abs(m.X - x) < .7) & (d > r - 1.2), W2)
    m.paint((m.Y > c + 5) & (d > r - 1.6), W3); m.paint((m.Y < c - 5.5) & (d > r - 1.6), W3); m.speckle(W1, W2, .05); m.speckle(W1, W3, .06)
    for s in (-1, 1):  # both eyes are shut, and always have been
        for k in range(7): a = (k - 3) / 3; z = c + s * 6.4 + a * 1.2 * 0; m.paint((np.abs(m.X - 17.4 - a * 2.4) < .7) & (np.abs(m.Y - (13.4 - 1.5 * (1 - a * a))) < .75) & ((m.Z - c) * s > 2) & (d > r - 1.5), (78, 44, 44))
        m.paint((np.hypot(m.X - 14.6, (m.Y - 9.6) * 1.2) < 2.3) & ((m.Z - c) * s > 3) & (d > r - 1.5), (232, 132, 122))
    return m
@model
def worm_ring():  # v 0.12
    m = Model(8, 22, 22); c = 11; d = np.hypot(m.Y - c, m.Z - c); r = 8.4 + .9 * np.sin(np.pi * (m.X) / 8); m.where(d < r, W1); m.paint((m.X < 1) & (d > 6), W2); m.paint((m.X > 7) & (d > 6), W2); m.paint((m.Y > c + 5) & (d > r - 1.6), W3); m.speckle(W1, W2, .06); m.speckle(W1, W3, .06); return m
@model
def worm_belt():  # v 0.12
    """The thick bit. Every worm has one, and every worm is proud of it."""
    m = Model(8, 24, 24); c = 12; d = np.hypot(m.Y - c, m.Z - c); r = 10.4 + .7 * np.sin(np.pi * m.X / 8); m.where(d < r, (226, 158, 128)); m.paint((m.X < 1) & (d > 7), (204, 132, 106)); m.paint((m.Y > c + 6) & (d > r - 1.6), (240, 186, 156)); m.speckle((226, 158, 128), (212, 142, 114), .1); return m
@model
def worm_tail():  # v 0.12
    m = Model(20, 20, 20); c = 10; d = np.hypot(m.Y - c, m.Z - c); r = 8.4 * np.clip(m.X / 19, 0, 1) ** .55; m.where(d < r, W1); m.paint((m.X.astype(int) % 5 == 0) & (d > r - 1.2), W2); m.speckle(W1, W2, .06); return m
@model
def worm_moustache():  # v 0.12
    """White, and combed every morning. Nobody has told him that nobody can see it."""
    m = Model(6, 8, 26); c = 13; a = np.abs(m.Z - c) / 12; y = 4.4 - 3.2 * np.sin(np.clip(a, 0, 1) * 2.4) + 4.6 * a ** 2.2; m.where((np.abs(m.Y - y) < 1.7 * (1 - .62 * a)) & (np.abs(m.X - 3) < 2.0 * (1 - .5 * a)) & (a < 1.02), (236, 232, 222)); m.g[(np.abs(m.Z - c) < .6)] = 0; m.speckle((236, 232, 222), (208, 204, 196), .2); return m
@model
def worm_mouth():  # v 0.12
    m = Model(3, 6, 8); m.where(((m.Y - 3) / 2.8) ** 2 + ((m.Z - 4) / 3.8) ** 2 < 1, (96, 40, 46)); m.paint((m.Y < 2.2), (206, 100, 104)); return m


# ================================================================ old friends
@model
def lemon_squeezed():  # v 0.11
    """There is nothing left in him. He has never been so happy."""
    LE, LE2, LE3, PITH, PITH2 = (240, 206, 66), (226, 188, 48), (176, 134, 40), (246, 238, 206), (222, 208, 162); m = Model(32, 25, 13); x0, y0 = 16, 11.5
    dx, dy = (m.X - x0) / (13.6 + .6 * np.sin(m.Y * .8)), (m.Y - y0) / (10.6 + .5 * np.sin(m.X * .7 + 1)); r = np.hypot(dx, dy); depth = 12.0 * np.sqrt(np.clip(1 - r ** 2, 0, 1)); m.where((r <= 1) & (m.Z >= 12.5 - depth), LE2)
    m.box(0, 9, 4, 3, 14, 9, LE3); m.box(29, 10, 5, 32, 13, 8, LE3); m.speckle(LE2, LE3, .22); m.speckle(LE2, LE, .2); front = m.Z > 11.9
    m.paint((r <= .98) & front, LE); m.paint((r <= .88) & front, PITH); a = (np.degrees(np.arctan2(dy, dx)) + 360) % 45; pulp = (r <= .80) & (r > .30) & (a > 7) & (a < 38)
    m.g[pulp & (m.Z > 8)] = 0; m.paint(pulp & (m.Z > 6.4) & (m.Z <= 8), PITH2); m.paint(pulp & (m.Z > 6.4) & (m.Z <= 8) & (K.rng.random(m.g.shape) < .16), LE)
    m.where((np.abs(m.X - x0) < 8.4) & (np.abs(m.Y - 12.6) < 3.4) & (m.Z > 11), PITH); m.where((np.abs(m.X - x0) < 5.6) & (np.abs(m.Y - 7.6) < 2.6) & (m.Z > 11), PITH)
    for ex in (10, 19): m.box(ex, 11, 12, ex + 3, 14, 13, BLACK); m.box(ex + 2, 13, 12, ex + 3, 14, 13, WHITE); m.box(ex - 1, 16, 12, ex + 4, 17, 13, LE3); m.box(ex + (4 if ex > 15 else -2), 12, 12, ex + (5 if ex > 15 else -1), 13, 13, LE3)
    m.box(11, 8, 12, 12, 9, 13, BLACK); m.box(20, 8, 12, 21, 9, 13, BLACK); m.box(12, 6, 12, 20, 8, 13, (120, 60, 44)); m.box(13, 5, 12, 19, 6, 13, BLACK); m.box(14, 6, 12, 18, 7, 13, (214, 110, 100)); return m
@model
def lemon_blink():  # v 0.11. The same with his eyes shut
    m = lemon_squeezed(); PITH = (246, 238, 206)
    for ex in (10, 19): m.box(ex, 11, 12, ex + 3, 14, 13, PITH); m.box(ex, 12, 12, ex + 3, 13, 13, BLACK)
    return m
@model
def banana_peel():  # v 0.11
    """What is left when somebody has made bread."""
    A, B, IN = (226, 188, 74), (206, 164, 56), (244, 232, 190); m = Model(46, 40, 34); c = (23, 17)
    m.where((np.hypot(m.X - c[0], m.Z - c[1]) < 2.4) & (m.Y > 30) & (m.Y < 39), (112, 82, 46)); m.where((np.hypot(m.X - c[0], m.Z - c[1]) < 4.2 + (31 - m.Y) * .10) & (m.Y > 20) & (m.Y <= 31), A)
    for a, L in ((0.12, 20), (1.75, 14), (np.pi - .05, 21), (-1.45, 15)):
        for k in np.linspace(0, 1, 34):
            r = 3.5 + L * k ** .85; y = 22 - 19.5 * k ** 1.5 + 5 * np.sin(k * 2.4); w = 4.3 * (1 - k ** 3 * .75); x, z = c[0] + np.cos(a) * r, c[1] + np.sin(a) * r; t = np.hypot(np.hypot((m.X - x) * 1.0, (m.Y - y) * 1.9), m.Z - z); m.where(t < w, A); m.where((t < w * .8) & (m.Y < y - .2), IN)
    m.speckle(A, B, .2)
    for x, y, z in K.rng.random((46, 3)) * np.array([46, 34, 34]): m.paint((np.hypot(np.hypot(m.X - x, m.Y - y), m.Z - z) < K.rng.uniform(1, 2.4)) & (m.g != m.c(IN)), (124, 82, 44))
    z = 21
    m.where((np.abs(m.X - 23) < 6.2) & (np.abs(m.Y - 24.5) < 5.2) & (np.abs(m.Z - z) < 1.6), A)
    for x in (18, 25): m.box(x, 25, z, x + 3, 29, z + 2, BLACK); m.box(x, 28, z, x + 1, 29, z + 2, WHITE)
    m.box(20, 21, z, 27, 22, z + 2, (110, 60, 40)); m.box(19, 22, z, 20, 23, z + 2, (110, 60, 40)); m.box(27, 22, z, 28, 23, z + 2, (110, 60, 40)); return m
class Plain:
    """Something that was not made with Model."""
    def __init__(self, g, table): self.g, self.table = g, table
    def save(self, name): print(f"{name:18s} {str(self.g.shape):16s} {write_vox(f'{K.OUT}/{name}.vox', self.g, self.table):7d}")
def read_vox(p):
    import struct
    b = open(p, "rb").read(); i = b.index(b"SIZE"); X, Y, Z = struct.unpack("<iii", b[i + 12:i + 24]); j = b.index(b"XYZI"); n = struct.unpack("<i", b[j + 12:j + 16])[0]; v = np.frombuffer(b[j + 16:j + 16 + 4 * n], np.uint8).reshape(-1, 4); k = b.index(b"RGBA"); pal = np.frombuffer(b[k + 12:k + 12 + 1024], np.uint8).reshape(-1, 4); g = np.zeros((X, Z, Y), np.uint8); g[v[:, 0], v[:, 2], Y - 1 - v[:, 1]] = v[:, 3]; return g, {q + 1: tuple(int(u) for u in pal[q][:3]) for q in range(255)}
@model
def coat():  # as big as he is: 0.058 of his own units
    """His coat. He has gone out without it."""
    g, pal = read_vox(os.path.join(HERE, "..", "assets", "hero", "avocado_body.vox")); skin = g == 1; near = skin.copy()
    for _ in range(2):
        p = np.pad(near, 1); near = p[1:-1, 1:-1, 1:-1] | p[2:, 1:-1, 1:-1] | p[:-2, 1:-1, 1:-1] | p[1:-1, 2:, 1:-1] | p[1:-1, :-2, 1:-1] | p[1:-1, 1:-1, 2:] | p[1:-1, 1:-1, :-2]
    out = np.zeros_like(g); out[(g > 0) & near] = 2; out[skin] = 1; r = rnd(4); lining = np.argwhere(out == 2); out[tuple(lining[r.random(len(lining)) < .3].T)] = 3
    out[(out == 2) & (np.indices(g.shape)[2] == g.shape[2] - 1)] = 4; return Plain(out, {1: (52, 84, 28), 2: (178, 176, 96), 3: (156, 146, 74), 4: (132, 104, 52)})


# ================================================================ a hundred dinners
@model
def tin():  # v 0.12
    """Buried in the summer when he was six and a half."""
    m = Model(36, 20, 24); B, B2 = (74, 118, 168), (58, 96, 142); m.box(0, 0, 0, 36, 14, 24, B); m.box(0, 13, 0, 36, 20, 24, B2); m.box(1, 19, 1, 35, 20, 23, (92, 138, 188)); m.box(3, 2, 23, 33, 11, 24, PAPER); m.text("NOT", 5, 5, 23, RED2, 1, 24); m.text("BEFORE", 5, 14, 23, PAPER, 1, 24) if False else None; m.text("2050", 18, 5, 23, NAVY, 1, 24)
    m.box(16, 11, 23, 20, 15, 24, BRASS); m.speckle(B, (92, 134, 180), .08); m.speckle(B2, (120, 86, 66), .07); m.speckle(B, (120, 86, 66), .04); return m.bevel()
@model
def tin_lid(): m = Model(36, 7, 24); B2 = (58, 96, 142); m.box(0, 0, 0, 36, 7, 24, B2); m.box(1, 6, 1, 35, 7, 23, (92, 138, 188)); m.speckle(B2, (120, 86, 66), .07); return m.bevel()
@model
def glow_a():  # v 0.09
    """They don't need the sun. They have never heard of it."""
    m = Model(16, 20, 16); c = 8; m.where(np.hypot(m.X - c - .6 * np.sin(m.Y * .4), m.Z - c) < 1.7, (196, 214, 208)); m.g[m.Y > 14] = 0; q = ((m.X - c) / 7.4) ** 2 + ((m.Y - 12) / 6.6) ** 2 + ((m.Z - c) / 7.4) ** 2 < 1; m.where(q & (m.Y > 12), (96, 226, 200, 1)); m.where(q & (m.Y > 11) & (m.Y <= 12.6), (176, 236, 220)); m.paint((K.rng.random(m.g.shape) < .12) & (m.Y > 13), (190, 255, 236, 1)); return m
@model
def glow_b():  # v 0.09
    m = Model(22, 14, 14)
    for x, h, r in ((5, 7, 3.6), (13, 10, 4.6), (19, 5, 2.6)): m.where((np.hypot(m.X - x, m.Z - 7) < 1.1) & (m.Y < h), (196, 214, 208)); q = ((m.X - x) / r) ** 2 + ((m.Y - h + 1) / (r * .9)) ** 2 + ((m.Z - 7) / r) ** 2 < 1; m.where(q & (m.Y > h - 1), (112, 214, 236, 1))
    return m
@model
def egg_half():  # v 0.11
    m = Model(20, 15, 20); r = np.hypot(m.X - 10, m.Z - 10); y = np.sqrt(np.clip(1 - (r / 9.6) ** 2, 0, 1)); a = np.arctan2(m.Z - 10, m.X - 10); edge = 10.4 + 1.8 * np.sin(a * 7) + 1.1 * np.sin(a * 4 + 1); q = (((m.X - 10) / 9.6) ** 2 + ((m.Y - 11) / 11) ** 2 + ((m.Z - 10) / 9.6) ** 2 < 1) & (m.Y < edge); m.where(q, (242, 226, 204)); m.where((((m.X - 10) / 8.4) ** 2 + ((m.Y - 11) / 9.8) ** 2 + ((m.Z - 10) / 8.4) ** 2 < 1), None); m.speckle((242, 226, 204), (226, 204, 176), .15); return m
@model
def apple_core():  # v 0.11
    m = Model(18, 28, 18); r = 3.0 + 5.4 * np.abs((m.Y - 13) / 13) ** 1.8; d = np.hypot(m.X - 9, m.Z - 9); m.where((d < r) & (m.Y > 1) & (m.Y < 24), (226, 204, 148)); m.paint(((m.Y < 5) | (m.Y > 21)) & (d > r - 1.6), RED); m.speckle((226, 204, 148), (196, 160, 98), .3); m.line((9, 23, 9), (11, 27, 9), .8, OAK3); m.box(8, 13, 11, 10, 15, 13, (84, 52, 36)); return m
@model
def paper_ball():  # v 0.12
    """Homework. He said the dog had eaten it, and they don't have a dog."""
    m = Model(20, 18, 20); n = np.sin(m.X * 1.1 + 1) * np.sin(m.Y * 1.3) * np.sin(m.Z * 1.2 + 2); m.where(np.hypot(np.hypot(m.X - 10, m.Y - 9), m.Z - 10) < 7.8 + 1.5 * n, PAPER); m.paint(n > .42, (222, 214, 192)); m.paint(n < -.45, (206, 196, 172)); m.paint((np.abs(m.Y - 10) < .6) & (m.Z > 12) & (np.sin(m.X * 2) > 0), BLUE); m.paint((np.hypot(m.X - 12, m.Y - 6) < 2.4) & (np.hypot(m.X - 12, m.Y - 6) > 1.4) & (m.Z > 12), RED); return m
@model
def fish_bone():  # v 0.11
    m = Model(48, 18, 4); c = (232, 224, 200); m.box(8, 8, 1, 42, 10, 3, c)
    for i, x in enumerate(range(12, 40, 5)): h = 6.5 - abs(i - 2) * .9; m.line((x, 9, 2), (x - 2.5, 9 + h, 2), .8, c); m.line((x, 9, 2), (x - 2.5, 9 - h, 2), .8, c)
    m.where((np.hypot((m.X - 5) / 1.2, m.Y - 9) < 4.6) & (m.Z > 0) & (m.Z < 4), c); m.box(3, 9, 0, 5, 11, 4, BLACK); m.line((42, 9, 2), (47, 14, 2), 1.0, c); m.line((42, 9, 2), (47, 4, 2), 1.0, c); return m
@model
def tea_bag():  # v 0.11
    m = Model(18, 22, 8); m.where((np.abs(m.X - 9) < 7.5) & (m.Y < 16) & (np.abs(m.Z - 4) < 3.2 * np.sin(np.pi * np.clip(m.Y / 17, .05, 1))), (206, 178, 132)); m.speckle((206, 178, 132), (150, 104, 62), .35); m.line((9, 15, 4), (13, 21, 4), .5, WHITE); m.box(12, 18, 3, 18, 22, 5, YELLOW); return m
@model
def melon_rind():  # v 0.12
    m = Model(48, 22, 10); r = np.hypot(m.X - 24, m.Y - 26); q = (r > 18) & (r < 24.5) & (m.Y < 20); m.where(q, (232, 226, 190)); m.paint(r > 22.4, (66, 124, 66)); m.paint((r > 22.4) & (np.sin(m.X * .9) > .5), (120, 172, 92)); m.paint(r < 19.4, (232, 120, 112)); return m


# ================================================================ for a film: who comes out in the rain
@model
def pail():  # v 0.2
    """For the kitchen. It has a lid, and everybody is glad about that."""
    m = Model(34, 32, 34); c = 17; d = np.hypot(m.X - c, m.Z - c); r = 12.5 + 3 * m.Y / 28; G, G2 = (226, 224, 210), (204, 202, 188); m.where((d < r) & (m.Y < 27), G); m.where((d < r - 1.6) & (m.Y > 2), None); m.paint((m.Y > 24.5), (84, 128, 96)); m.paint(m.Y < 2, G2); m.speckle(G, G2, .06)
    a = np.arctan2(m.X - c, m.Z - c); m.paint((np.abs(a) < .5) & (np.abs(m.Y - 13) < 5) & (((m.X - c) / 5) ** 2 + ((m.Y - 13) / 5) ** 2 < 1), LEAF2); return m
@model
def flashlight():  # v 0.12
    m = Model(12, 12, 34); m.where((np.hypot(m.X - 6, m.Y - 6) < 3.6) & (m.Z < 24), (208, 60, 52)); m.where((np.hypot(m.X - 6, m.Y - 6) < 3.6 + (m.Z - 22) * .22) & (m.Z >= 22) & (m.Z < 33), DARK); m.where((np.hypot(m.X - 6, m.Y - 6) < 4.8) & (m.Z >= 33), (255, 244, 200, 1)); m.box(5, 9, 12, 7, 11, 16, YELLOW); return m
@model
def umbrella():  # v 0.3
    m = Model(66, 62, 66); c = 33; d = np.hypot(m.X - c, m.Z - c); a = np.arctan2(m.X - c, m.Z - c); scallop = 1.6 * np.abs(np.cos(a * 4)); y = 60 - 17 * (d / 32) ** 2.2 - scallop * (d > 27); m.where((d < 32) & (m.Y < y) & (m.Y > y - 1.7), RED); m.paint((np.floor((a + np.pi) / (np.pi / 4)).astype(int) % 2 == 0), (246, 238, 222)); m.where((d < .9) & (m.Y > 5) & (m.Y < 61), STEEL2); m.where((np.hypot(m.X - c - 3, m.Y - 5) < 4.2) & (np.hypot(m.X - c - 3, m.Y - 5) > 2.2) & (np.abs(m.Z - c) < 1.2) & (m.Y < 6), OAK3); return m
@model
def drip_rose():  # v 0.12. Not used in the game yet
    m = Model(4, 4, 4); m.box(1, 1, 1, 3, 3, 3, SKY); return m


# ================================================================ the very last room
EARTH = [(62, 42, 42), (74, 50, 47), (86, 59, 52), (98, 68, 58)]


def crumble(m, seed, where=None):
    """Soil in four browns, lumpy."""
    n = np.sin(m.X * .31 + 1.7 * np.sin(m.Z * .17 + seed)) + np.sin(m.Z * .43 + m.Y * .5 + 1.3 * np.sin(m.X * .13)) + rnd(seed).uniform(-1.1, 1.1, m.g.shape); q = np.digitize(n, (-1.1, .1, 1.3))
    for k in range(4): m.paint((q == k) & (True if where is None else where), EARTH[k])


@model
def last_floor():  # v 0.125. The top is at y = 14
    """Somebody has been here before, with a teaspoon. There is room for two."""
    m = Model(116, 17, 44); C, ZC, T = 58, 24.8, 14; m.where(m.Y < T, EARTH[1]); r = rnd(4)
    for s in (-1, 1):  # what he has taken out lies around it
        q = np.hypot((m.X - C - s * 18.8) / 12.4, (m.Z - ZC) / 10.5); m.where((q > 1.0) & (q < 1.34) & (m.Y < T + 1.7 * np.sin(np.pi * np.clip((q - 1) / .34, 0, 1)) + .5 * np.sin(m.X * 1.1) * np.sin(m.Z * .9)), EARTH[2])
    crumble(m, 5)
    for s in (-1, 1):
        x = m.X - C - s * 18.8; z = m.Z - ZC; q = (x / 12.4) ** 2 + (z / 10.5) ** 2; bottom = T - 5.4 * np.sqrt(np.clip(1 - q, 0, 1)); a = np.arctan2(z, x); mark = np.abs(np.sin(a * 7 + 2.2 * np.sqrt(q) * s)) > .80
        m.where((q < 1) & (m.Y > bottom - .9 * mark), None); m.paint((q < 1) & mark & (m.Y > bottom - 2.2), EARTH[0]); m.paint((q < 1) & ~mark & (m.Y > bottom - 1.2) & (np.sin(a * 7 + 2.2 * np.sqrt(q) * s) > 0), EARTH[3])
    d = np.hypot(m.X - C, m.Z - ZC); m.where((d < 3.7) & (m.Y > 3), None); m.paint((d < 4.8) & (d > 3.6), EARTH[0]); m.paint((d > 4.7) & (d < 5.9) & (m.Y > T - 1.2), EARTH[3])
    for i in range(26):
        x, z = r.uniform(3, 113), r.uniform(3, 41); m.paint((np.hypot((m.X - x) / 1.4, m.Z - z) < r.uniform(.8, 2.0)) & (m.Y > T - 1.6) & (m.Y < T + .1), (126, 96, 82))
    return m


@model
def blanket():  # v 0.125
    """It comes down softly."""
    m = Model(92, 13, 40); x, z = np.abs(m.X - 46) / 46, np.abs(m.Z - 20) / 20; h = 9.6 * np.clip(1 - x ** 3.0, 0, 1) ** .8 * np.clip(1 - z ** 2.8, 0, 1) ** .8 + .7 * np.sin(m.X * .5) * np.sin(m.Z * .6); m.where(m.Y < h, EARTH[1]); crumble(m, 9)
    r = rnd(12); top = np.argwhere((m.g > 0) & (np.roll(m.g, -1, 1) == 0))
    for i in r.choice(len(top), 24, replace=False): m.g[tuple(top[i])] = m.c([(255, 236, 176, 1), (190, 240, 190, 1), (180, 214, 255, 1)][i % 3])
    return m


# ================================================================ many years later
@model
def trunk():  # v 0.34
    """It started as a stone."""
    H = 120; C = 30; m = Model(60, H, 60); a = np.arctan2(m.Z - C, m.X - C); bend = 3.4 * np.sin(m.Y * .022); r = np.hypot(m.X - C - bend, m.Z - C); k = m.Y / H; G, G2, G3 = (138, 118, 96), (116, 98, 80), (160, 140, 116)
    wide = 9.8 - 3.2 * k + 13 * np.exp(-m.Y / 6.0) * (.5 + .5 * np.cos(a * 4 + .9)) + .8 * np.sin(a * 3 + m.Y * .04); groove = .6 * np.sin(a * 13 + 1.8 * np.sin(m.Y * .07)) + .4 * np.sin(a * 21 - m.Y * .06 + 2); m.where(r < wide + groove, G); m.paint((groove > .6) & (r > wide - 4), G3); m.paint((groove < -.55) & (r > wide - 4), G2); m.speckle(G, G2, .1); m.speckle(G, G3, .08); n = np.sin(a * 2 + m.Y * .1) + .8 * np.sin(a * 5 - m.Y * .2); m.paint((n > 1.3) & (m.Y < 40) & (r > wide - 1.6), MOSS)
    return m
@model
def branch_a(): return limb([(0, 0, 0), (16, 14, 3), (30, 34, -2), (46, 52, 3)], [6.6, 5.6, 4.2, 2.2], seed=14, moss=.05)
@model
def branch_b(): return limb([(0, 0, 0), (22, 9, -3), (44, 20, 1), (62, 38, 4)], [6.2, 5.2, 4.0, 2.0], seed=15, moss=.05)
@model
def leaf_big():  # v 0.09
    m = Model(16, 3, 40); L = m.Z / 40; m.where((np.abs(m.X - 8) < 7.2 * np.sin(np.pi * np.clip(L, 0, 1)) ** .8) & (np.abs(m.Y - 1.4 - .6 * np.abs(m.X - 8) / 7) < .8), (84, 158, 66)); m.paint(np.abs(m.X - 8) < .7, (150, 200, 110)); m.paint((np.abs(np.abs(m.X - 8) * 1.2 - (m.Z % 7)) < .6), (108, 176, 84)); return m
@model
def leaf_young():  # v 0.09
    m = Model(12, 3, 26); L = m.Z / 26; m.where((np.abs(m.X - 6) < 5.2 * np.sin(np.pi * np.clip(L, 0, 1)) ** .8) & (np.abs(m.Y - 1.4) < .8), (150, 208, 84)); m.paint(np.abs(m.X - 6) < .7, (196, 232, 140)); return m
@model
def basket():  # v 0.2
    m = Model(44, 30, 30); d = ((m.X - 22) / 20) ** 2 + ((m.Z - 15) / 13) ** 2; m.where((d < .74 + .26 * m.Y / 18) & (m.Y < 18), (196, 150, 92)); m.where((d < .60 + .22 * m.Y / 18) & (m.Y > 2), None); m.paint(((m.X.astype(int) // 3 + m.Y.astype(int) // 3) % 2 == 0), (170, 124, 72)); m.paint(m.Y > 16, (214, 170, 110)); q = np.hypot((m.X - 22) / 1.0, m.Y - 14); m.where((q < 14.5) & (q > 12.6) & (np.abs(m.Z - 15) < 1.3) & (m.Y > 14), (170, 124, 72)); return m
@model
def frame():  # v 0.15. Somebody has framed it
    m = Model(68, 52, 4); m.box(0, 0, 0, 68, 52, 3, WALNUT); m.box(1, 1, 2, 67, 51, 4, WALNUT2); m.box(4, 4, 1, 64, 48, 4, None); m.box(4, 4, 0, 64, 48, 1, PAPER); m.grain(WALNUT2, WALNUT, 0, .3, 9); return m


if __name__ == "__main__":
    K.OUT = sys.argv[1]; os.makedirs(K.OUT, exist_ok=True)
    for name, build in MODELS.items():
        if name == "drip_rose": continue
        if not sys.argv[2:] or name in sys.argv[2:]: build().save(name)
