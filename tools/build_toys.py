"""The new toys: what fits into his belly, cutlery, glue, a race track, a crow, and things to aim at.
python build_toys.py ../assets/props/toys [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. Cutlery points to -z."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/toys"])
import build_kitchen_props as K
from build_kitchen_props import Model, RED, RED2, YELLOW, ORANGE, WHITE, BLACK, DARK, STEEL, STEEL2, STEEL3, OAK, OAK2, OAK3, LEAF, LEAF2, BLUE

rng = np.random.default_rng(4)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f


# ---------------------------------------------------------------- in his belly
@model
def magnet():
    m = Model(26, 30, 8); r = np.hypot(m.X - 13, m.Y - 13); red = (214, 48, 44)
    m.where((r < 12.5) & (r > 6.2) & (m.Y < 14), red); m.box(1, 13, 0, 7, 22, 8, red); m.box(19, 13, 0, 25, 22, 8, red)
    m.box(1, 22, 0, 7, 29, 8, STEEL3); m.box(19, 22, 0, 25, 29, 8, STEEL3); m.g[:, :, 0] = 0
    m.paint((m.Z > 7) & (m.Y < 20) & (np.abs(r - 9.4) < 1.0), (240, 110, 100)); return m


@model
def chili():
    m = Model(20, 40, 16); red = (214, 40, 32); pts = [(9, 31, 8), (9, 24, 8.6), (9.6, 17, 8.8), (11, 10, 8), (13.6, 4, 7)]
    for i in range(4): m.line(pts[i], pts[i + 1], 4.6 - i * .95, red)
    m.speckle(red, (236, 72, 48), .16); m.paint((m.X < 7) & (m.Z > 9), (246, 120, 90)); m.ball(9, 32, 8, 4.6, 2.4, 4.6, LEAF); m.line((9, 33, 8), (6.5, 39, 8), 1.2, LEAF2); return m


@model
def kernel():
    m = Model(22, 26, 18); corn = (238, 172, 48); m.ball(11, 14, 9, 9.6, 10.5, 8, corn)
    m.where(((m.X - 11) / 5.0) ** 2 + ((m.Y - 4) / 5) ** 2 + ((m.Z - 9) / 4.6) ** 2 < 1, (250, 232, 186)); m.speckle(corn, (250, 196, 76), .24); m.paint((m.Y > 18) & (m.Z > 11), (255, 214, 110)); return m


@model
def popcorn():
    m = Model(40, 36, 34); w = (252, 246, 226)
    for x, y, z, r in ((14, 14, 16, 9), (26, 14, 18, 9), (20, 24, 16, 9.5), (12, 22, 20, 6.5), (29, 23, 14, 6.5), (20, 12, 25, 7), (19, 17, 8, 7)): m.ball(x, y, z, r, r * .92, r * .95, w)
    m.speckle(w, (244, 226, 176), .2); m.ball(20, 6, 16, 4.4, 4.2, 4.2, (226, 160, 60)); return m


@model
def popcorn_small():
    """The same with half as many voxels in every direction, for when it is everywhere."""
    m = Model(20, 18, 17); w = (252, 246, 226)
    for x, y, z, r in ((14, 14, 16, 9), (26, 14, 18, 9), (20, 24, 16, 9.5), (12, 22, 20, 6.5), (29, 23, 14, 6.5), (20, 12, 25, 7), (19, 17, 8, 7)): m.ball(x / 2, y / 2, z / 2, r / 2, r * .46, r * .475, w)
    m.speckle(w, (244, 226, 176), .07); m.ball(10, 3, 8, 2.3, 2.2, 2.2, (226, 160, 60)); return m


@model
def cube():
    m = Model(20, 20, 20); ice = (178, 222, 246); m.box(0, 0, 0, 20, 20, 20, ice); m.speckle(ice, (214, 240, 252), .3); m.bevel(); return m


# ---------------------------------------------------------------- cutlery. 19 cm is about 40 voxels.
SILVER, SHADE = (168, 176, 188), (132, 140, 154)  # a bit darker than other steel, or nobody finds it on a bright floor
def handle(m, x, z0, z1):
    for z in range(z0, z1):
        k = (z - z0) / (z1 - z0); w = 1.2 + 1.3 * k ** 1.5
        m.where((np.abs(m.X - x) < w) & (np.abs(m.Z - z - .5) < .6) & (m.Y > 1) & (m.Y < 3), SILVER)
    m.paint((m.Z > z1 - 3), SHADE)


@model
def fork():
    m = Model(8, 4, 42); handle(m, 4, 14, 42)
    m.where((np.abs(m.X - 4) < 3.6) & (m.Z > 9) & (m.Z < 14) & (m.Y > 1) & (m.Y < 3), SILVER)
    for x in (0, 2, 5, 7): m.box(x, 1, 0, x + 1, 3, 10, SHADE)
    return m


@model
def spoon():
    m = Model(10, 4, 42); handle(m, 5, 13, 42)
    r = ((m.X - 5) / 4.6) ** 2 + ((m.Z - 7) / 7.0) ** 2; m.where((r < 1) & (m.Y < 3), SILVER); m.where((r < .62) & (m.Y > 1), None); m.paint((r < .62), SHADE); return m


@model
def table_knife():
    m = Model(6, 4, 46); handle(m, 3, 26, 46)
    m.where((np.abs(m.X - 3) < 1.6 + .9 * np.sin(np.clip(m.Z / 26, 0, .999) * np.pi) ** .5) & (m.Z < 27) & (m.Y > 1) & (m.Y < 3), SHADE); m.paint((m.X > 4) & (m.Z < 24), WHITE); return m


# ---------------------------------------------------------------- glue
def blob(seed):
    r = np.random.default_rng(seed); m = Model(10, 7, 10); g, g2, g3 = (150, 184, 78), (176, 206, 98), (112, 150, 58)
    for i in range(7):
        a = i * 2.4 + seed; d = 0 if i == 0 else r.uniform(1.0, 2.4); s = 4.7 if i == 0 else r.uniform(2.2, 3.4)
        m.ball(5 + np.cos(a) * d, 3.2, 5 + np.sin(a) * d, s, s * .85, s, g)
    m.speckle(g, g2, .26); m.speckle(g, g3, .14)
    for i in range(3): x, z = r.integers(2, 8, 2); m.paint((np.abs(m.X - x) < 1) & (np.abs(m.Z - z) < 1) & (m.Y > 5), (214, 74, 58) if i % 2 else (238, 236, 214))   # a bit of tomato, a bit of onion
    return m
for i in range(4): MODELS["blob_%d" % i] = lambda i=i: blob(i * 7 + 3)


# ---------------------------------------------------------------- a race track, and what stands on it
@model
def track():
    o, o2 = (240, 122, 38), (222, 100, 26)
    m = Model(30, 6, 80); m.box(0, 0, 0, 30, 3, 80, o); m.box(0, 0, 0, 2, 6, 80, o2); m.box(28, 0, 0, 30, 6, 80, o2)
    for z in range(4, 80, 16): m.box(14, 2, z, 16, 3, z + 8, (255, 206, 120))
    m.paint((m.Z < 1.5) | (m.Z > 78.5), o2); return m


@model
def pin():
    """A skittle with a face. It knows what is coming."""
    m = Model(14, 36, 14); prof = [4.6, 5.4, 6.0, 6.4, 6.6, 6.7, 6.6, 6.4, 6.1, 5.8, 5.3, 4.8, 4.3, 3.8, 3.4, 3.1, 2.9, 2.8, 2.8, 2.9, 3.2, 3.6, 4.0, 4.3, 4.5, 4.6, 4.6, 4.5, 4.3, 4.0, 3.5, 2.9, 2.0]
    for y, r in enumerate(prof): m.where((np.hypot(m.X - 7, m.Z - 7) < r) & (np.abs(m.Y - y - .5) < .6), (222, 214, 198))
    for y in (17, 20): m.paint(np.abs(m.Y - y - .5) < .6, RED)
    for x in (5, 9): m.paint((np.abs(m.X - x) < .9) & (np.abs(m.Y - 26) < 1.4) & (m.Z > 8), BLACK)
    m.paint((np.abs(m.X - 7) < 1.2) & (np.abs(m.Y - 23) < .8) & (m.Z > 8), BLACK); return m


# ---------------------------------------------------------------- things to aim at
@model
def target():
    m = Model(36, 36, 4); r = np.hypot(m.X - 18, m.Y - 18)
    for k, (rad, c) in enumerate(((18, RED), (14, WHITE), (10, RED), (6, WHITE), (3, YELLOW))): m.where((r < rad) & (m.Z > 0) & (m.Z < 4), c)
    m.paint(m.Z < 2, OAK2); return m


# ---------------------------------------------------------------- the crow, in pieces, so it can fly
B, B2, B3 = (34, 34, 46), (50, 52, 72), (66, 74, 106)
@model
def crow_body():
    m = Model(30, 22, 52); cx, cy, cz = 15, 11, 32
    m.ball(cx, cy, cz, 7, 6.6, 14, B); m.ball(cx, cy + 1.5, cz + 9, 5.6, 5.6, 7, B)
    for i in range(7):
        a = (i - 3) * .12; m.line((cx, cy, cz - 10), (cx + np.sin(a) * 20, cy - 1 - abs(i - 3) * .2, cz - 12 - np.cos(a) * 18), 1.6, B2 if i % 2 else B)
    for s in (-1, 1): m.line((cx + s * 3, cy - 5, cz - 3), (cx + s * 3, cy - 10, cz), 1.0, (84, 82, 88))
    m.speckle(B, B2, .12); return m


@model
def crow_head():
    m = Model(14, 14, 28); c = 7
    m.ball(c, 7, 8, 5.6, 5.6, 6.6, B); m.line((c, 6.6, 13), (c, 5.0, 25), 1.7, (84, 82, 88)); m.line((c, 8.2, 13), (c, 6.8, 23), 1.6, (108, 106, 112))
    for s in (-1, 1): m.ball(c + s * 4.7, 8.8, 9.6, 1.6, 1.7, 1.7, (255, 206, 70)); m.ball(c + s * 5.5, 9.0, 10.2, 1.0, .9, .9, BLACK)
    m.speckle(B, B3, .10); return m


@model
def crow_wing_in():   # from the shoulder to the wrist, along +x
    m = Model(30, 6, 30)
    for i in range(9): k = i / 8; m.line((1 + 27 * k, 3, 25), (1 + 28 * k, 2.2, 6 - 4 * k), 1.9, B2 if i % 2 else B)
    m.line((0, 3.4, 25), (29, 3.4, 25), 2.4, B3); return m


@model
def crow_wing_out():   # and on, with feathers like fingers
    m = Model(32, 6, 34)
    for i in range(6): a = i / 5; m.line((2 + 3 * a, 3, 28 - 2 * a), (8 + 22 * a ** .8, 2.4, 2 + 21 * a), 1.7, B2 if i % 2 else B)
    m.line((0, 3.4, 29), (9, 3.4, 29), 2.3, B3); return m


if __name__ == "__main__":
    K.OUT = sys.argv[1]; os.makedirs(K.OUT, exist_ok=True)
    for name, build in MODELS.items():
        if not sys.argv[2:] or name in sys.argv[2:]: build().save(name)
