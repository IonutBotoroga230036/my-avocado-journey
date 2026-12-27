"""Dinner. Everything on the worktop in chapter 5, two and a half times as big as in the kitchen, because
this time we are down there with him.  python build_counter.py ../assets/props/counter [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/counter"])
import build_kitchen_props as K
from build_kitchen_props import Model, OAK, OAK2, OAK3, WALNUT, WALNUT2, STEEL, STEEL2, STEEL3, BLACK, DARK, WHITE, PAPER, RED, RED2, YELLOW, YELLOW2, ORANGE, LEAF, LEAF2, LEAF3, CORK, CORK2, BREAD, BREAD2, BRASS, BRASS2

PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
SKIN, SKIN2, SKIN3 = (206, 138, 66), (184, 112, 52), (228, 170, 96)
ONION, ONION2, ONION3 = (246, 240, 224), (222, 206, 220), (232, 224, 204)
TOM, TOM2, TOM3 = (214, 52, 40), (184, 36, 34), (236, 92, 66)
ENAMEL, ENAMEL2, CHROME, CHROME2, CHROME3 = (196, 44, 46), (156, 30, 38), (206, 212, 218), (150, 158, 168), (232, 236, 240)
IRON, IRON2 = (52, 54, 60), (68, 71, 78)
SALT, SALT2, SALT3 = (252, 252, 255), (226, 232, 242), (206, 216, 232)
STONE, STONE2, STONE3 = (150, 146, 142), (126, 123, 121), (172, 168, 162)
BAN, BAN2, BROWN = (228, 188, 66), (206, 160, 50), (92, 58, 34)


# ------------------------------------------------------------------ 1. the onion, and what it lies on
@part
def board():
    m = Model(152, 6, 84); r = 9
    corner = lambda x, z: (np.clip(np.abs(m.X - 76) - (76 - r), 0, None) ** 2 + np.clip(np.abs(m.Z - 42) - (42 - r), 0, None) ** 2) <= r * r
    m.where(corner(0, 0) & (m.Y < 6), OAK); band = ((m.Z // 14).astype(int) % 3)
    m.paint(band == 1, (212, 164, 110)); m.paint(band == 2, (196, 146, 92)); m.paint((m.Z % 14 < 1), OAK2); m.grain(OAK, OAK2, 0, .3, 17); m.grain((212, 164, 110), OAK, 0, .3, 21); m.grain((196, 146, 92), OAK2, 0, .3, 15)
    edge = ((np.abs(m.X - 76) > 69) & (np.abs(m.X - 76) < 71.4)) | ((np.abs(m.Z - 42) > 35) & (np.abs(m.Z - 42) < 37.4)); inside = (np.abs(m.X - 76) < 71.4) & (np.abs(m.Z - 42) < 37.4)
    m.where(edge & inside & (m.Y > 4), None); m.paint(edge & inside & (m.Y > 3) & (m.Y < 4), OAK3)
    for _ in range(46):  # years of dinners
        x, z = K.rng.integers(16, 136), K.rng.integers(12, 60); n = K.rng.integers(6, 18); m.paint((np.abs(m.X - x - .5) < .6) & (m.Z > z) & (m.Z < z + n) & (m.Y > 5), OAK3 if K.rng.random() < .4 else OAK2)
    return m
@part
def onion_half():
    """Cut side down. The knife takes slices off it, so the inside matters."""
    R = 28; m = Model(2 * R, R, 2 * R); d = np.sqrt((m.X - R) ** 2 + (m.Y * 1.02) ** 2 + (m.Z - R) ** 2)
    m.where(d < R, SKIN); m.where(d < R - 1.6, ONION)
    for k in range(5, R - 2, 5): m.paint((np.abs(d - k) < .62) & (d < R - 1.6), ONION2)
    m.paint((d < R - 1.6) & (d > R - 3), ONION3)
    a = np.arctan2(m.Z - R, m.X - R); skin = (d >= R - 1.6) & (m.g > 0); m.paint(skin & (np.sin(a * 21 + m.Y * .1) > .72), SKIN2); m.paint(skin & (np.sin(a * 13 + 2) > .93), SKIN3)
    return m
@part
def onion_ring():
    m = Model(36, 7, 36); d = np.hypot(m.X - 18, m.Z - 18); m.where((d < 17.6) & (d > 12.6), ONION); m.paint(np.abs(d - 15) < .7, ONION2); m.paint(d > 16.6, SKIN2 if False else (214, 184, 206)); m.speckle(ONION, ONION3, .2); return m.bevel()
@part
def onion_ring_small():
    m = Model(24, 6, 24); d = np.hypot(m.X - 12, m.Z - 12); m.where((d < 11.6) & (d > 7.4), ONION); m.paint(np.abs(d - 9.4) < .6, ONION2); m.paint(d > 10.7, (214, 184, 206)); return m.bevel()
@part
def onion_skin():
    m = Model(26, 9, 20); d = ((m.X - 13) / 13) ** 2 + ((m.Z - 10) / 10) ** 2; top = 8.5 * np.sqrt(np.clip(1 - d, 0, 1)); m.where((d < 1) & (m.Y < top) & (m.Y > top - 1.5), SKIN); m.speckle(SKIN, SKIN2, .3); m.paint(np.abs(m.X - 13) % 5 < 1, SKIN3); return m


@part
def knife():
    """The big one. Its edge is down, the handle to the right: that is where Mom stands."""
    m = Model(176, 36, 7); belly = 1.2 + 6.0 * (np.clip((26 - m.X) / 26, 0, 1)) ** 2
    m.where((m.X < 130) & (m.Y > belly) & (m.Y < 34 - np.clip((18 - m.X) * .5, 0, 9)) & (np.abs(m.Z - 3.5) < 1.6), STEEL3); m.paint((m.Y - belly < 5.5), CHROME3); m.paint((m.Y - belly > 5.5) & (m.Y - belly < 6.6), STEEL); m.paint((m.Y > 31), STEEL2)
    m.paint((K.rng.random((1, 36, 1)) < .22) & (m.Y > 9) & (m.Y < 31) & (np.sin(m.X * .05 + m.Y * 9.1) > -.2), CHROME3); m.paint((K.rng.random((1, 36, 1)) < .16) & (m.Y > 9) & (m.Y < 31) & (np.sin(m.X * .04 + m.Y * 5.3) > .3), STEEL); m.box(127, 14, 1, 133, 35, 6, CHROME2)
    m.where((m.X > 132) & (np.abs(m.Y - 27 + ((m.X - 154) / 26) ** 2 * 3) < 6.4) & (np.abs(m.Z - 3.5) < 3.4), WALNUT); m.grain(WALNUT, WALNUT2, 0, .3, 9)
    for x in (141, 154, 167): m.where((np.hypot(m.X - x, m.Y - 26.5) < 1.7), BRASS2)
    return m
@part
def bread_bin():
    """Enamel, older than the kitchen. The lid is round and looks at the arena. Nobody sees where he wakes up when he loses."""
    m = Model(112, 52, 48); cream, cream2, red = (240, 232, 214), (226, 216, 194), (176, 62, 48); m.box(0, 0, 0, 112, 52, 48, cream)
    m.where((m.Z > 26) & (m.Y > 30) & (np.hypot(m.Z - 26, m.Y - 30) > 22), None); m.speckle(cream, cream2, .05)
    m.paint((m.Y < 3), red); m.paint((m.X < 2) | (m.X > 110), red); m.paint((m.Z < 2) & ((m.Y > 49)), red)
    m.paint((m.Z > 24) & (np.abs(m.X - 56) > 50.5) & (np.abs(m.X - 56) < 51.6), cream2)
    m.box(48, 6, 46, 64, 9, 48, BRASS)
    for i, ch in enumerate("BREAD"): m.text(ch, 25 + i * 13, 17, 47, red, 3, 48)
    m.box(22, 50, 6, 90, 52, 8, cream2); return m
@part
def recipe():
    """The card. What is written on it comes later, in every language."""
    m = Model(58, 76, 2); m.box(0, 0, 0, 58, 76, 2, (252, 246, 228)); m.paint((m.Y > 62), (232, 112, 84)); m.paint((np.abs(m.X - 29) > 28), (226, 214, 184)); m.paint((m.Y < 1) | (m.Y > 75), (226, 214, 184)); m.paint((np.abs(m.Y % 8 - 4) < .6) & (m.Y < 60) & (np.abs(m.X - 29) < 26), (206, 220, 232)); m.paint((np.hypot(m.X - 44, m.Y - 10) < 6) & (np.hypot(m.X - 44, m.Y - 10) > 4.6), (226, 206, 158)); return m


# ------------------------------------------------------------------ 2. what swims in the sink
@part
def tomato():
    m = Model(28, 24, 28); a = np.arctan2(m.Z - 14, m.X - 14); lobe = 1 + .045 * np.cos(a * 6); m.where(((m.X - 14) / (13.4 * lobe)) ** 2 + ((m.Y - 10.4) / 10.4) ** 2 + ((m.Z - 14) / (13.4 * lobe)) ** 2 <= 1, TOM)
    m.paint(np.cos(a * 6) < -.75, TOM2); m.paint((m.Y > 16) & (np.sin(a * 3 + 1) > .7) & (np.hypot(m.X - 14, m.Z - 14) > 6), TOM3); m.speckle(TOM, TOM2, .06)
    for i in range(5):
        t = i * 1.257 + .3; m.line((14, 21, 14), (14 + 9 * np.cos(t), 19.4, 14 + 9 * np.sin(t)), 1.5, LEAF2)
    m.speckle(LEAF2, LEAF, .3); m.tube(14, 14, 1.3, 20, 24, LEAF2); return m
@part
def tap():
    """Comes out of the wall and bends over the water. Its mouth is 48 voxels in front of the wall."""
    m = Model(26, 62, 66); m.disc(13, 34, 12, 0, 3, CHROME2); m.disc(13, 34, 10, 2, 5, CHROME)
    p = [(13, 34, 3), (13, 36, 14), (13, 47, 22), (13, 55, 34), (13, 54, 46), (13, 46, 52), (13, 36, 53)]
    for i in range(6): m.line(p[i], p[i + 1], 4.4, CHROME)
    m.tube(13, 53, 5.6, 32, 38, CHROME2); m.where((np.hypot(m.X - 13, m.Z - 53) < 3.4) & (m.Y >= 32) & (m.Y < 34), DARK)
    for s, c in ((-1, RED), (1, (64, 120, 200))): m.line((13, 34, 6), (13 + s * 11, 34, 9), 2.2, CHROME2); m.ball(13 + s * 11, 34, 9, 2.6, 5.2, 2.6, CHROME3); m.box(12 + s * 11, 38, 8, 14 + s * 11, 39, 10, c)
    m.paint((m.g == m.c(CHROME)) & (m.X > 14.5) & (m.X < 16.2), CHROME3); m.paint((m.g == m.c(CHROME)) & (m.X < 10.4), CHROME2); return m
@part
def sponge():
    m = Model(40, 16, 26); m.box(0, 0, 0, 40, 11, 26, (246, 206, 74)); m.box(0, 11, 0, 40, 16, 26, (72, 146, 92)); m.speckle((246, 206, 74), (222, 176, 48), .16); m.speckle((72, 146, 92), (52, 116, 74), .3); return m.bevel()
@part
def soap():
    m = Model(20, 46, 14); m.where(((np.abs(m.X - 10) / 9.6) ** 3 + (np.abs(m.Z - 7) / 6.6) ** 3 <= 1) & (m.Y < 34), (96, 190, 120)); m.paint(m.Y < 2, (60, 150, 92)); m.box(4, 10, 12, 16, 26, 14, WHITE); m.disc(10, 18, 4.6, 12, 14, (250, 214, 70)); m.tube(10, 7, 4.4, 33, 38, WHITE); m.tube(10, 7, 2.2, 37, 43, WHITE); m.box(8, 41, 6, 12, 45, 14, WHITE); return m
@part
def drain():
    m = Model(26, 3, 26); d = np.hypot(m.X - 13, m.Z - 13); m.where(d < 12.6, CHROME); m.where((d < 9) & (m.Y > 1), CHROME2)
    for i in range(3):
        for k in range(6 * (i + 1)): t = k * 6.283 / (6 * (i + 1)); m.where((np.hypot(m.X - 13 - 2.8 * (i + 1) * np.cos(t), m.Z - 13 - 2.8 * (i + 1) * np.sin(t)) < 1.0) & (m.Y > 1), BLACK)
    return m


# ------------------------------------------------------------------ 2b. what stands on the far side of the sink to dry
def drying(color, dark, light, icon):
    """A plastic cutting board on its edge. The front looks at the sink."""
    m = Model(33, 44, 3); r = 5
    corner = (np.clip(np.abs(m.X - 16.5) - (16.5 - r), 0, None) ** 2 + np.clip(np.abs(m.Y - 22) - (22 - r), 0, None) ** 2) <= r * r
    m.where(corner, color); m.where((np.abs(m.X - 16.5) < 6.4) & (np.abs(m.Y - 38) < 1.9), None)
    rim = (np.abs(m.X - 16.5) > 13.6) | (np.abs(m.Y - 22) > 19.2); m.paint(rim & (m.Z > 2), dark)
    for _ in range(26):  # what is left of many dinners
        x, y = K.rng.integers(4, 28), K.rng.integers(4, 30); n = K.rng.integers(3, 9); m.paint((np.abs(m.X - x - .5) < .6) & (m.Y > y) & (m.Y < y + n) & (m.Z > 2) & ~rim, light)
    for y, row in enumerate(icon.split("/")):
        for x, c in enumerate(row):
            if c == "#": m.paint((np.abs(m.X - (16.5 - len(row) * .75 + x * 1.5 + .75)) < .8) & (np.abs(m.Y - (24.5 - y * 1.5)) < .8) & (m.Z > 2), (250, 246, 236))
    return m
@part
def dry_red(): return drying((206, 74, 66), (168, 54, 52), (224, 112, 98), "..####.../.######../###..###./##....###/###..####/.#######./..#####.")  # meat
@part
def dry_green(): return drying((96, 170, 96), (70, 136, 74), (134, 198, 124), "......##/...#####/..######/.###.###/.##.###./.#.####./#..##.../#.......")  # a leaf
@part
def dry_blue(): return drying((74, 132, 196), (52, 104, 164), (116, 166, 218), ".........../..#####...#/.#######.##/##.########/###########/.#######.##/..#####...#")  # fish
@part
def dish_rack():
    """Wires, and loops between the boards. Low enough to hop over."""
    m = Model(100, 13, 12)
    for z in (1, 10): m.line((1, 1.4, z), (99, 1.4, z), 1.0, CHROME)
    for x in range(1, 100, 7): m.line((x, .8, 1), (x, .8, 10), .8, CHROME2)
    for x in (1, 34, 66, 98):
        for z in (3.6, 8.4): m.line((x, 1, z), (x, 11, z), .9, CHROME); m.ball(x, 11.4, z, 1.4, 1.4, 1.4, (60, 62, 70))
        m.line((x, 9, 3.6), (x, 9, 8.4), .8, CHROME)
    return m
@part
def coffee_tin():
    """High enough that nobody gets up there without a chili."""
    m = Model(32, 38, 32); d = np.hypot(m.X - 16, m.Z - 16); teal, teal2, cream = (46, 104, 104), (34, 82, 86), (244, 232, 204)
    m.where((d < 15.6) & (m.Y < 35), teal); m.paint((d > 14.2) & ((m.Y < 2) | ((m.Y > 32) & (m.Y < 34))), BRASS); m.where((d < 15.9) & (m.Y > 34), BRASS); m.paint((d < 12.6) & (m.Y > 37), BRASS2)
    a = np.arctan2(m.X - 16, m.Z - 16); label = (np.abs(((a + np.pi / 4) % (np.pi / 2)) - np.pi / 4) < .5) & (m.Y > 8) & (m.Y < 28) & (d > 14); m.paint(label, cream)
    u = (((a + np.pi / 4) % (np.pi / 2)) - np.pi / 4) * 15.6; bean = label & ((u / 4.4) ** 2 + ((m.Y - 18) / 6.4) ** 2 < 1); m.paint(bean, WALNUT); m.paint(bean & (np.abs(u - 1.1 * np.sin((m.Y - 18) * .5)) < .8), WALNUT2)
    m.speckle(teal, teal2, .08); return m


# ------------------------------------------------------------------ 3. the stove
@part
def burner():
    m = Model(48, 9, 48); d = np.hypot(m.X - 24, m.Z - 24); m.where((d < 11) & (m.Y < 4), IRON2); m.where((d < 8.4) & (m.Y < 5), IRON); m.paint((d > 9.6) & (d < 11) & (m.Y > 1) & (m.Y < 3) & (np.sin(np.arctan2(m.Z - 24, m.X - 24) * 16) > .2), (238, 150, 60))
    for k in range(4):
        t = k * np.pi / 2 + np.pi / 4; c, s = np.cos(t), np.sin(t); m.line((24 + 9 * c, 7, 24 + 9 * s), (24 + 23 * c, 7, 24 + 23 * s), 1.7, IRON); m.line((24 + 21.6 * c, 0, 24 + 21.6 * s), (24 + 21.6 * c, 7, 24 + 21.6 * s), 1.7, IRON)
    m.speckle(IRON, IRON2, .1); return m
@part
def pan():
    """The handle points to +x."""
    m = Model(76, 11, 44); d = np.hypot(m.X - 22, m.Z - 22); r = 17.6 + m.Y * .38; m.where((d < r) & (m.Y < 10), IRON); m.where((d < r - 1.8) & (m.Y > 1.6), None); m.paint(m.Y > 9, IRON2)
    m.line((42, 7, 22), (74, 10, 22), 2.6, WALNUT); m.paint((m.X > 42) & (m.X < 46), STEEL2); m.where((np.hypot(m.X - 70, m.Z - 22) < 1.2), None); m.speckle(WALNUT, WALNUT2, .2); m.speckle(IRON, IRON2, .08); return m
@part
def oil():
    m = Model(36, 2, 36); d = np.hypot(m.X - 18, m.Z - 18); m.where(d < 17.4, (236, 186, 66)); m.speckle((236, 186, 66), (250, 212, 104), .12); return m
@part
def chip():
    m = Model(18, 3, 16); m.where((m.Z < 16) & (np.abs(m.X - 9) < (16 - m.Z) * .56) & (m.Y < 1.4 + 1.2 * np.sin(m.X * .35) ** 2), (238, 190, 92)); m.speckle((238, 190, 92), (214, 156, 62), .22); return m
@part
def pot():
    m = Model(54, 34, 44); d = np.hypot(m.X - 27, m.Z - 22); m.where((d < 20.6), CHROME); m.where((d < 18.6) & (m.Y > 2), None); m.paint(m.Y > 32, CHROME3); m.paint((m.Y < 3), CHROME2); a = np.arctan2(m.Z - 22, m.X - 27); m.paint((m.g > 0) & (np.abs(a - 1.2) < .10), CHROME3); m.paint((m.g > 0) & (np.abs(a - 1.9) < .22), CHROME2); m.paint((m.Y > 26) & (m.Y < 27), CHROME2)
    for s in (-1, 1): m.line((27 + s * 20, 25, 15), (27 + s * 25, 26, 17), 1.6, DARK); m.line((27 + s * 25, 26, 17), (27 + s * 25, 26, 27), 1.6, DARK); m.line((27 + s * 25, 26, 27), (27 + s * 20, 25, 29), 1.6, DARK)
    return m
@part
def pot_lid():
    m = Model(44, 13, 44); d = np.hypot(m.X - 22, m.Z - 22); top = 1.6 + 5.4 * np.sqrt(np.clip(1 - (d / 22) ** 2, 0, 1)); m.where((d < 21.4) & (m.Y < top), CHROME); m.paint(d > 20, CHROME2); m.paint((np.abs(np.arctan2(m.Z - 22, m.X - 22) - 1.0) < .16) & (d < 19), CHROME3); m.tube(22, 22, 1.8, 6, 9, DARK); m.tube(22, 22, 4.6, 8, 12, DARK, 3.8); m.box(28, 5, 20, 31, 8, 22, DARK); return m
@part
def kettle():
    m = Model(48, 44, 38); cx, cz = 20, 19; m.where((((m.X - cx) ** 2 + (m.Z - cz) ** 2) / 324 + (np.clip(m.Y - 9, 0, None) / 18) ** 2 <= 1) & (m.Y > 0), (54, 122, 140)); m.paint(m.Y < 2, CHROME2); m.paint((m.Y > 9) & (m.Y < 11), (240, 232, 214)); m.tube(cx, cz, 6.4, 25, 28, CHROME); m.tube(cx, cz, 2.2, 28, 31, BLACK)
    m.line((35, 13, cz), (46, 26, cz), 2.8, (54, 122, 140)); m.where((np.hypot(m.Y - 27.5, m.Z - cz) < 1.8) & (m.X > 44), DARK)
    for a, b in (((8, 22, cz), (10, 39, cz)), ((10, 39, cz), (30, 39, cz)), ((30, 39, cz), (33, 22, cz))): m.line(a, b, 1.9, WALNUT)
    m.speckle((54, 122, 140), (66, 140, 158), .10); m.speckle(WALNUT, WALNUT2, .2); return m


# ------------------------------------------------------------------ 4. up on the shelf
@part
def spice_red(): return spice((190, 58, 34), (154, 40, 28), CORK)
@part
def spice_green(): return spice((104, 128, 62), (78, 100, 48), CORK)
@part
def spice_yellow(): return spice((222, 164, 44), (190, 130, 30), CORK)
@part
def salt_shaker():
    m = Model(20, 36, 20); d = np.hypot(m.X - 10, m.Z - 10); r = 9.4 - m.Y * .10; m.where((d < r) & (m.Y < 27), (232, 240, 246)); m.where((d < r - 1.4) & (m.Y > 1) & (m.Y < 21), SALT); m.where((d < 7.4) & (m.Y >= 27) & (m.Y < 33), CHROME); m.where((d < 7.4 - (m.Y - 33) * 1.4) & (m.Y >= 33) & (m.Y < 36), CHROME); m.paint((m.Y > 27) & (m.Y < 29), CHROME2)
    a = np.arctan2(m.Z - 10, m.X - 10); m.paint((m.Y < 27) & (np.sin(a * 8) > .86), (206, 220, 230))
    for x, z in ((10, 10), (7, 8), (13, 8), (7, 12), (13, 12)): m.where((np.abs(m.X - x) < .9) & (np.abs(m.Z - z) < .9) & (m.Y > 34), BLACK)
    return m


# ------------------------------------------------------------------ 5. somebody is hungry
@part
def blenda_base():
    """The front has a big button and a black window for a face. Its cable comes out at the back."""
    m = Model(46, 36, 46); cx = cz = 23; q = 3.4
    w = np.interp(m.Y, [0, 3, 26, 36], [22.6, 22.6, 19.4, 16.6]); m.where((np.abs(m.X - cx) / w) ** q + (np.abs(m.Z - cz) / w) ** q <= 1, ENAMEL); m.speckle(ENAMEL, ENAMEL2, .05)
    m.paint(m.Y < 3, DARK); m.paint((m.Y > 3) & (m.Y < 5), CHROME); m.paint((m.Y > 32), CHROME); m.paint((m.Y > 34), CHROME2)
    front = m.Z > cz + 8
    m.where(front & (np.abs(m.X - cx) < 15.4) & (m.Y > 18) & (m.Y < 30) & (m.Z > cz + 14), None); m.box(8, 18, 36, 38, 30, 38, BLACK)  # the window
    m.where((np.abs(m.X - cx) < 16.4) & (m.Y > 17) & (m.Y < 31) & ~((np.abs(m.X - cx) < 15) & (m.Y > 18) & (m.Y < 30)) & (m.Z > 36) & (m.Z < 45 - (m.Y - 17) * .1), CHROME)
    return m
@part
def blenda_button():
    m = Model(20, 12, 7); d = ((m.X - 10) / 10) ** 2 + ((m.Y - 6) / 6) ** 2; m.where((d < 1) & (m.Z < 3), CHROME2); m.where((d < .74) & (m.Z < 7), (250, 214, 74)); m.paint((d < .74) & (m.Z > 6) & (d > .5), (226, 176, 44)); return m
@part
def blenda_jar():
    """Everything of it that is not glass: the ring at the bottom, the rim, the handle on +x, and the lines."""
    m = Model(64, 66, 46); cx = cz = 23; d = np.hypot(m.X - cx, m.Z - cz)
    m.where((d < 17) & (d > 12) & (m.Y < 5), DARK); m.where((d < 21.6) & (d > 19.4) & (m.Y > 63), CHROME3); m.where((np.abs(m.Z - cz) < 1) & (m.X < 6) & (m.Y > 63), CHROME3)
    for a, b in (((41, 56, 23), (58, 54, 23)), ((58, 54, 23), (60, 40, 23)), ((60, 40, 23), (55, 18, 23)), ((55, 18, 23), (38, 14, 23))): m.line(a, b, 2.8, DARK)
    m.speckle(DARK, BLACK, .2); return m
@part
def blenda_lid():
    m = Model(44, 9, 44); d = np.hypot(m.X - 22, m.Z - 22); m.where((d < 21.6) & (m.Y > 2) & (m.Y < 7), DARK); m.where((d < 18.6) & (m.Y <= 2), BLACK); m.where((d < 9) & (m.Y >= 7), CHROME2); m.where(d < 6.4, None); m.paint((d > 20) & (m.Y > 2), BLACK); return m
@part
def blenda_blades():
    m = Model(30, 9, 30); m.tube(15, 15, 2.6, 0, 5, CHROME2); m.tube(15, 15, 1.6, 5, 7, CHROME3)
    for k, up in enumerate((1, -.35, 1, -.35)):
        t = k * np.pi / 2; c, s = np.cos(t), np.sin(t)
        for i in range(24): u = 2 + i * .52; y = 3.6 + up * max(0, u - 5) * .5; m.where((np.abs((m.X - 15) * -s + (m.Z - 15) * c) < 1.9 - u * .07) & (np.abs((m.X - 15) * c + (m.Z - 15) * s - u) < .6) & (np.abs(m.Y - y) < .8), CHROME3 if i > 17 else CHROME)
    return m
@part
def plug():
    m = Model(14, 14, 20); m.where(((m.X - 7) ** 2 + (m.Y - 7) ** 2 < 42) & (m.Z > 6), DARK); m.box(3, 6, 0, 5, 8, 7, BRASS); m.box(9, 6, 0, 11, 8, 7, BRASS); m.speckle(DARK, BLACK, .2); return m
@part
def salt_rock():
    m = Model(9, 8, 9); m.box(1, 0, 1, 8, 6, 8, SALT); m.box(2, 5, 0, 7, 8, 6, SALT); m.box(0, 1, 3, 9, 5, 7, SALT); m.speckle(SALT, SALT2, .3); m.speckle(SALT, SALT3, .1); return m


# ------------------------------------------------------------------ 6. one avocado
@part
def bowl():
    """Black stone from Mexico, on three feet. Dad brought it back, and carried it all the way."""
    m = Model(56, 26, 56); d = np.hypot(m.X - 28, m.Z - 28); r = np.interp(m.Y, [5, 8, 14, 26], [15, 21, 25.6, 27.6]); m.where((d < r) & (m.Y > 5), STONE); ri = np.interp(m.Y, [9, 12, 17, 26], [10, 18, 22.4, 24.4]); m.where((d < ri) & (m.Y > 9), None)
    for k in range(3): t = k * 2.094 + .5; m.tube(28 + 15 * np.cos(t), 28 + 15 * np.sin(t), 4.6, 0, 8, STONE, 5.6)
    m.speckle(STONE, STONE2, .3); m.speckle(STONE, STONE3, .16); m.paint((m.Y > 20) & (m.Y < 22) & (d > ri), STONE2); return m
@part
def mash():
    """Onion, tomatoes, chili, lemon and salt. Something green is missing."""
    m = Model(46, 5, 46); r = np.hypot(m.X - 23, m.Z - 23); a = np.arctan2(m.Z - 23, m.X - 23); S, S2, S3 = (226, 112, 66), (204, 84, 50), (238, 142, 88); top = 2.4 + 1.3 * np.sin(m.X * .42 + 1) * np.sin(m.Z * .37) + .9 * np.sin(a * 5 + r * .5); m.where((r < 22.6) & (m.Y < np.clip(top, 1, 5)), S); m.speckle(S, S2, .34); m.speckle(S, S3, .22)
    for k in range(90):
        x, z = K.rng.uniform(3, 43, 2); c = [ONION, ONION, (214, 60, 40), (96, 140, 60), (244, 214, 96)][k % 5]; m.paint((np.abs(m.X - x) < K.rng.uniform(.6, 1.6)) & (np.abs(m.Z - z) < K.rng.uniform(.6, 1.6)), c)
    return m
@part
def plate():
    m = Model(70, 5, 70); d = np.hypot(m.X - 35, m.Z - 35); top = np.interp(d, [0, 20, 24, 34.6], [1.8, 1.8, 2.4, 4.8]); m.where((d < 34.6) & (m.Y < top), WHITE); m.paint((d > 30) & (d < 31.4), (72, 124, 186)); m.paint((d > 27.6) & (d < 28.2), (72, 124, 186)); m.paint((d > 32) & (np.sin(np.arctan2(m.Z - 35, m.X - 35) * 12) > .8), (72, 124, 186)); return m
@part
def saucer():
    m = Model(34, 4, 34); d = np.hypot(m.X - 17, m.Z - 17); top = np.interp(d, [0, 9, 16.6], [1.4, 1.4, 3.8]); m.where((d < 16.6) & (m.Y < top), WHITE); m.paint((d > 14.6), RED); return m
@part
def mill():
    m = Model(22, 60, 22); d = np.hypot(m.X - 11, m.Z - 11); r = np.interp(m.Y, [0, 6, 12, 26, 38, 44, 50, 60], [10.4, 10.4, 7.2, 6.2, 8.4, 9.4, 7.4, 2]); m.where((d < r), WALNUT); m.paint((m.Y > 37) & (m.Y < 39), CHROME); m.grain(WALNUT, WALNUT2, 1, .3, 9); m.tube(11, 11, 2.2, 56, 60, CHROME); return m


# ------------------------------------------------------------------ and where one waits when it did not work out
@part
def banana():
    m = Model(58, 30, 18); t = np.linspace(-1.05, 1.05, 40)
    for a in t: m.ball(29 + 27 * np.sin(a), 38 - 27 * np.cos(a) - 2, 9, 5.4 - 1.6 * abs(a) ** 3, 5.4 - 1.6 * abs(a) ** 3, 5.4 - 1.6 * abs(a) ** 3, BAN)
    m.speckle(BAN, BAN2, .2); spots = K.rng.random((60, 3)) * np.array([58, 30, 18])
    for x, y, z in spots: m.paint((m.X - x) ** 2 + (m.Y - y) ** 2 + (m.Z - z) ** 2 < K.rng.integers(2, 9), BROWN)
    m.paint((m.X < 6) | (m.X > 53), BROWN)
    for x in (24, 32): m.box(x, 14, 13, x + 3, 18, 15, BLACK); m.box(x, 17, 14, x + 1, 18, 15, WHITE)
    m.box(26, 11, 13, 33, 12, 15, (110, 60, 40)); m.box(25, 12, 13, 26, 13, 15, (110, 60, 40)); m.box(33, 12, 13, 34, 13, 15, (110, 60, 40)); return m
@part
def crust():
    m = Model(44, 40, 12); q = (np.abs(m.X - 22) / 21) ** 3 + (np.abs(m.Y - 19) / 19) ** 3; m.where(q < 1, BREAD); m.paint(q > .74, BREAD2); m.speckle(BREAD, (232, 184, 116), .25); m.paint((K.rng.random(m.g.shape) < .03) & (q < .7), (190, 134, 70)); return m


if __name__ == "__main__":
    K.OUT = sys.argv[1]
    for n, f in PARTS.items():
        if len(sys.argv) < 3 or n in sys.argv[2:]: f().save(n)
