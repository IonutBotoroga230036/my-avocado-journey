"""Everything between the kid's room and the kitchen: the landing, the bathroom, the stairs, the hall.
python build_house.py ../assets/props/house [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. What hangs on a wall touches it
at z = 0. The number behind every name in scenes/house.tscn is the size of one voxel."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/house"])
import build_kitchen_props as K
from build_kitchen_props import Model, OAK, OAK2, OAK3, WALNUT, WALNUT2, CREAM, CREAM2, SAGE, SAGE2, SAGE3, BLACK, DARK, WHITE, PAPER, RED, RED2, YELLOW, YELLOW2, ORANGE, BLUE, BLUE2, TEAL, TEAL2, NAVY, SKY, LEAF, LEAF2, LEAF3, TERRA, TERRA2, SOIL, PINK, PINK2, STEEL, STEEL2, STEEL3, BRASS, BRASS2, ROPE, ROPE2, CORK, CORK2, SKIN, HAIR, HAIR2

rng = np.random.default_rng(12)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f

PAINT, PAINT2, PAINT3 = (243, 239, 229), (226, 220, 207), (205, 198, 184)  # white wood
DELFT, DELFT2, BONE, BONE2 = (52, 88, 158), (92, 130, 196), (240, 238, 230), (220, 216, 206)
SOIL2, SOIL3 = (102, 74, 56), (62, 43, 34)


# ================================================================== the landing
@model
def gate():
    """It was for the kid. Now it is for the vacuum, which would not stop either. Voxels of 0.12"""
    m = Model(104, 80, 9)
    for x0, x1 in ((0, 5), (99, 104)): m.box(x0, 0, 1, x1, 80, 8, PAINT); m.box(x0, 76, 0, x1, 80, 9, PAINT2)
    for y0, y1 in ((3, 8), (68, 73)): m.box(5, y0, 2, 99, y1, 7, PAINT); m.box(5, y0, 2, 99, y0 + 1, 7, PAINT2)
    for x in range(11, 97, 8): m.box(x, 8, 3, x + 3, 68, 6, PAINT); m.box(x + 2, 8, 3, x + 3, 68, 6, PAINT2)
    m.box(84, 64, 6, 98, 78, 9, STEEL2); m.box(86, 74, 7, 96, 80, 9, RED); m.box(86, 74, 6, 96, 75, 9, RED2)  # the latch. Too high for anybody without a job
    for y in (12, 60): m.box(2, y, 7, 9, y + 5, 9, STEEL); m.box(4, y + 1, 8, 6, y + 3, 9, STEEL2)
    return m


@model
def banister():
    """Next to it, around the hole where the stairs are. Voxels of 0.12"""
    m = Model(110, 88, 12); m.box(0, 78, 1, 110, 84, 11, WALNUT); m.box(0, 84, 2, 110, 86, 10, WALNUT2); m.grain(WALNUT, WALNUT2, 0, .3, 13); m.box(0, 0, 2, 110, 6, 10, PAINT); m.box(0, 5, 3, 110, 7, 9, PAINT2)
    for x in range(12, 100, 11):
        r = np.interp(m.Y, [6, 12, 16, 22, 40, 58, 64, 68, 78], [2.8, 2.8, 1.5, 2.6, 1.8, 2.6, 1.5, 2.8, 2.8]); m.where((np.hypot(m.X - x, m.Z - 6) < r) & (m.Y > 6) & (m.Y < 78), PAINT); m.paint((np.hypot(m.X - x, m.Z - 6) < 3) & (m.X > x + 1) & (m.Y > 7) & (m.Y < 77), PAINT2)
    for x in (0, 100): m.box(x, 0, 1, x + 10, 82, 11, PAINT); m.box(x + 2, 12, 0, x + 8, 70, 12, PAINT); m.box(x + 3, 14, 0, x + 7, 68, 12, PAINT2); m.box(x, 82, 1, x + 10, 84, 11, WALNUT); m.ball(x + 5, 85, 6, 4.4, 3.4, 4.4, WALNUT2)
    return m


@model
def console():
    """A small table for things nobody needs. Voxels of 0.12"""
    m = Model(92, 78, 30); m.box(0, 72, 0, 92, 78, 30, WALNUT); m.box(1, 71, 1, 91, 72, 29, WALNUT2); m.box(4, 56, 2, 88, 71, 28, WALNUT); m.grain(WALNUT, WALNUT2, 0, .34, 12)
    for x in (8, 48): m.box(x, 58, 27, x + 36, 69, 29, WALNUT2); m.box(x + 1, 59, 28, x + 35, 68, 30, WALNUT); m.box(x + 15, 63, 28, x + 21, 65, 30, BRASS2)
    for x in (4, 82):
        for z in (3, 21): r = np.interp(m.Y, [0, 4, 8, 50, 56], [2.2, 3.2, 2.0, 3.4, 3.4]); m.where((np.abs(m.X - x - 3) < r) & (np.abs(m.Z - z - 3) < r) & (m.Y < 57), WALNUT)
    return m


def turned(w, h, ys, rs, rgb, hollow=1.6, floor=3):
    m = Model(w, h, w); r = np.interp(m.Y, ys, rs); d = np.hypot(m.X - w / 2, m.Z - w / 2); m.where(d < r, rgb); m.where((d < r - hollow) & (m.Y > floor), None); return m, d, r
@model
def vase_a():
    """Delft, 1998. Voxels of 0.09"""
    m, d, r = turned(30, 48, [0, 3, 6, 20, 30, 38, 42, 48], [8, 8.4, 7.4, 13.6, 13, 6.4, 6, 9], BONE); a = np.arctan2(m.Z - 15, m.X - 15)
    for y0, y1, c in ((4, 5, DELFT), (9, 10, DELFT2), (33, 34, DELFT), (36, 37, DELFT2), (45, 46, DELFT)): m.paint((m.Y > y0) & (m.Y < y1 + .1), c)
    m.paint((np.hypot((a * 13 + 200) % 13.6 - 6.8, m.Y - 21) < 4.6) & (d > r - 1.8), DELFT); m.paint((np.hypot((a * 13 + 200) % 13.6 - 6.8, m.Y - 21) < 2.2) & (d > r - 1.8), BONE); m.paint((np.abs((a * 13 + 193) % 13.6 - 6.8) < .9) & (np.abs(m.Y - 21) < 7) & (d > r - 1.8), DELFT2); return m
@model
def vase_b():
    """A present. Nobody remembers who from. Voxels of 0.09"""
    m, d, r = turned(26, 58, [0, 4, 18, 26, 40, 50, 58], [6, 8, 12.4, 11.6, 4.6, 4.2, 7.4], (198, 84, 74)); m.speckle((198, 84, 74), (176, 66, 62), .25); m.paint((np.sin(m.Y * .5) > .86) & (m.Y < 34), (244, 198, 110)); return m
@model
def vase_c():
    """The kid made it. It does not hold water. Voxels of 0.09"""
    m = Model(28, 34, 28); lump = 1.3 * np.sin(m.Y * .42 + np.arctan2(m.Z - 14, m.X - 14) * 2); r = np.interp(m.Y, [0, 10, 22, 34], [9, 11.4, 9.6, 11]) + lump; d = np.hypot(m.X - 14 - np.sin(m.Y * .16) * 1.4, m.Z - 14); m.where(d < r, (128, 176, 140)); m.where((d < r - 2.4) & (m.Y > 3), None)
    for x, y, c in ((8, 18, YELLOW), (18, 12, PINK2), (14, 25, BLUE), (6, 9, RED), (21, 22, ORANGE)): m.paint((np.hypot(m.X - x, m.Y - y) < 3.2) & (m.Z > 14), c)
    for x in (10, 17): m.paint((np.hypot(m.X - x, m.Y - 16) < 1.6) & (m.Z > 16), BLACK)
    m.paint((np.abs(m.X - 14) < 4) & (np.abs(m.Y - 11 - np.abs(m.X - 14) * .5) < .9) & (m.Z > 16), BLACK); return m
@model
def vase_d():
    """Tall, thin, and too close to the edge. Voxels of 0.09"""
    m, d, r = turned(22, 74, [0, 5, 14, 40, 62, 70, 74], [8.6, 7.4, 5.0, 7.0, 4.2, 4.4, 6.6], (84, 150, 152)); m.speckle((84, 150, 152), (66, 128, 134), .3); m.paint((m.Y > 60) & (d > r - 1.7), (238, 226, 196)); m.paint((np.abs(m.Y - 60 - 2.4 * np.sin(np.arctan2(m.Z - 11, m.X - 11) * 5)) < 2.2) & (d > r - 1.7), (238, 226, 196)); return m


@model
def rail_slope():
    """Between the two flights, one post on every step. Voxels of 0.15"""
    m = Model(100, 162, 8)
    for i in range(6):
        y = 96 - 16 * (5 - i) + 0; base = int(round((5 - (5 - i)) * 15.92)); x0 = i * 100 // 6
        for k in (3, 11):
            x = x0 + k; m.box(x, base, 2, x + 3, base + 56 + int(k * .95), 6, PAINT); m.box(x + 2, base, 2, x + 3, base + 56 + int(k * .95), 6, PAINT2)
    lift = m.X * .955; m.where((m.Y > 57 + lift) & (m.Y < 64 + lift) & (m.Z > .9) & (m.Z < 7.1), WALNUT); m.paint((m.Y > 62 + lift) & (m.Y < 64 + lift), WALNUT2); m.where((m.Y > 3 + lift) & (m.Y < 7 + lift) & (m.Z > 1.9) & (m.Z < 6.1) & (m.Y < 100), PAINT); return m


@model
def dock():
    """Where it sleeps. Voxels of 0.10"""
    m = Model(46, 40, 26); m.box(0, 0, 0, 46, 2, 26, DARK); m.box(3, 2, 0, 43, 36, 7, DARK); m.box(5, 4, 7, 41, 12, 8, BLACK); m.where((m.Y > 34) & (np.abs(m.X - 23) > 19), None); m.box(17, 2, 8, 20, 5, 14, STEEL3); m.box(26, 2, 8, 29, 5, 14, STEEL3); m.box(21, 26, 7, 25, 30, 8, (90, 230, 140, 255)); m.text("DOCK", 15, 17, 7, STEEL2, 1, 8); return m


@model
def plant_big():
    """A pot full of real soil. Somebody already lives in it. Voxels of 0.12"""
    m = Model(60, 104, 60); m.tube(30, 30, 15, 0, 34, TERRA, 20); m.tube(30, 30, 21.6, 30, 37, TERRA2); m.tube(30, 30, 19.4, 32, 38, None); m.where((np.hypot(m.X - 30, m.Z - 30) < 13.2 + m.Y * 5.0 / 34) & (m.Y > 4) & (m.Y < 35), SOIL); m.speckle(SOIL, SOIL2, .3)
    r = np.random.default_rng(4); m.line((30, 34, 30), (29, 66, 31), 1.7, (112, 86, 54))
    for i in range(13):
        a = i * 2.4; h = 44 + i * 3.6; L = 21 - i * .75; tip = (30 + np.cos(a) * L, h + r.uniform(4, 13), 30 + np.sin(a) * L); mid = (30 + np.cos(a) * L * .55, h + 9, 30 + np.sin(a) * L * .55); m.line((30, h - 6, 30), mid, 1.0, LEAF2)
        t = (m.X - mid[0]) * np.cos(a) + (m.Z - mid[2]) * np.sin(a); n = -(m.X - mid[0]) * np.sin(a) + (m.Z - mid[2]) * np.cos(a); y = mid[1] + t * .18 - (t / 9) ** 2 * 2.2
        leaf = ((t - 3) / 10.5) ** 2 + (n / (5.4 - t * .16)) ** 2 < 1; m.where(leaf & (np.abs(m.Y - y) < 1.05), LEAF if i % 2 else LEAF3); m.paint(leaf & (np.abs(n) < .8) & (np.abs(m.Y - y) < 1.2), LEAF2)
    return m


def round_box(m, cx, cz, rx, rz, y0, y1, rgb, k=4.0): return m.where(((np.abs(m.X - cx) / rx) ** k + (np.abs(m.Z - cz) / rz) ** k <= 1) & (m.Y > y0) & (m.Y < y1), rgb)
ENAMEL, ENAMEL2 = (246, 248, 246), (222, 230, 232)
# ================================================================== the bathroom
@model
def tub():
    """The inside is a half-pipe. Whoever built it did not know that. Voxels of 0.15. See Tub in scripts/level/tub.gd for the numbers."""
    m = Model(168, 62, 84); round_box(m, 84, 42, 83.6, 41.6, 6, 62, ENAMEL, 9); m.where((m.Y < 58) & (((np.abs(m.X - 84) / 80) ** 9 + (np.abs(m.Z - 42) / 38) ** 9) > 1), None)
    x = np.clip(np.abs(m.X - 84) - 26, 0, None); deep = np.where(x < 50, 12 + 50 - np.sqrt(np.clip(50 ** 2 - x ** 2, 0, None)), 99); z = np.clip(np.abs(m.Z - 42) - 18, 0, None); side = np.where(z < 16, 16 - np.sqrt(np.clip(16 ** 2 - z ** 2, 0, None)), 99)
    m.where((m.Y > deep + side) & (np.abs(m.X - 84) < 76) & (np.abs(m.Z - 42) < 34), None)
    m.speckle(ENAMEL, ENAMEL2, .06); m.paint((m.Y > 56) & (m.Y < 58), ENAMEL2)
    for X in (16, 152):
        for Z in (12, 72): m.ball(X, 4, Z, 6, 5, 6, BRASS); m.ball(X, 1.5, Z, 7, 2, 7, BRASS2)
    m.disc(84, 0, 0, 0, 0, None); m.where((np.hypot(m.X - 128, m.Z - 42) < 3.4) & (np.abs(m.Y - deep - side) < 2.0), STEEL2); return m


@model
def door():
    """Like all the doors in here, and this one has nothing to say. The handle is on the right, on both sides. Voxels of 0.15"""
    m = Model(74, 158, 9); m.box(0, 0, 2, 74, 158, 7, PAINT); A, B = (214, 208, 196), (236, 231, 220)
    for z0, z1 in ((6, 7), (2, 3)):
        for x0, x1 in ((8, 34), (40, 66)):
            for y0, y1 in ((12, 62), (84, 146)): m.box(x0, y0, z0, x1, y1, z1, A); m.box(x0 + 2, y0 + 2, z0, x1 - 2, y1 - 2, z1, B)
    m.box(64, 78, 7, 70, 92, 8, BRASS); m.box(64, 78, 1, 70, 92, 2, BRASS)
    for z0, z1, z2 in ((8, 9, 9), (0, 1, 1)): m.box(52, 85, z0, 69, 88, z1, BRASS2)
    m.box(66, 85, 0, 69, 88, 9, BRASS2); return m


@model
def step_kid():
    """For everybody who is not tall enough for the sink. Voxels of 0.15"""
    m = Model(44, 42, 44); C1, C2 = (122, 190, 122), (98, 164, 100)
    for y1, z1 in ((21, 44), (42, 23)):
        m.box(0, y1 - 3, 0, 44, y1, z1, C1)
        for x in (1, 39): m.box(x, 0, 1, x + 4, y1 - 3, z1 - 1, C2)
        m.box(5, y1 - 14, z1 - 4, 39, y1 - 3, z1 - 1, C1)
        for x in (10, 22, 34):
            star = np.hypot(m.X - x, m.Z - (z1 - 11)); m.paint((star < 3.6) & (m.Y > y1 - 1) & (np.abs(np.sin(np.arctan2(m.Z - z1 + 11, m.X - x) * 2.5)) < .8 + .25 * (star < 2)), YELLOW)
    return m


@model
def tub_tap():
    """Voxels of 0.10"""
    m = Model(40, 34, 30); m.box(4, 8, 0, 36, 16, 8, STEEL); m.line((20, 14, 6), (20, 26, 10), 3.2, STEEL); m.line((20, 26, 10), (20, 24, 24), 3.0, STEEL); m.line((20, 24, 24), (20, 18, 26), 3.0, STEEL2)
    for x, c in ((7, RED), (33, BLUE)): m.disc(x, 12, 5.4, 6, 13, STEEL3); m.disc(x, 12, 2.4, 12, 14, c)
    return m


@model
def shelf_bath():
    """Glass, with rails. Voxels of 0.12"""
    m = Model(150, 12, 44); m.box(0, 4, 0, 150, 8, 44, (176, 212, 216)); m.box(0, 4, 42, 150, 9, 44, STEEL3); m.box(0, 7, 0, 150, 8, 42, (200, 228, 230))
    for x in (10, 72, 134): m.box(x, 0, 0, x + 6, 4, 40, STEEL2); m.box(x, 0, 0, x + 6, 12, 3, STEEL2)
    return m


@model
def powder():
    """Baby powder. There has been no baby here for six years. Voxels of 0.10"""
    m = Model(34, 58, 26); round_box(m, 17, 13, 16, 12, 0, 46, (248, 236, 240), 3.4); round_box(m, 17, 13, 12, 9, 46, 50, WHITE, 3.0); round_box(m, 17, 13, 9, 7, 50, 57, (232, 150, 172), 2.6); m.paint((m.Y > 8) & (m.Y < 38) & (m.Z > 20) & (np.abs(m.X - 17) < 13), (244, 176, 194)); m.paint((m.Y > 10) & (m.Y < 36) & (m.Z > 20) & (np.abs(m.X - 17) < 11.4), WHITE)
    m.text("BABY", 9, 28, 20, (214, 96, 128), 1, 26); m.text("DUST", 9, 21, 20, (214, 96, 128), 1, 26); star = np.hypot(m.X - 17, m.Y - 15); m.paint((star < 4) & (m.Z > 20), YELLOW); m.paint((star < 2) & (m.Z > 20), ORANGE)
    for x in (13, 17, 21): m.paint((np.hypot(m.X - x, m.Z - 13) < 1) & (m.Y > 55), DARK)
    return m


@model
def duck():
    """The captain of the tub. Voxels of 0.09"""
    m = Model(34, 34, 30); m.ball(15, 9, 15, 14, 9.6, 12, YELLOW); m.line((4, 12, 15), (0, 19, 15), 3.4, YELLOW); m.ball(22, 23, 15, 8.6, 8.8, 8.4, YELLOW); m.ball(31, 21, 15, 4.4, 1.9, 4.2, ORANGE); m.ball(30, 23.4, 15, 4.0, 1.6, 3.8, ORANGE)
    for z in (8.4, 21.6): m.ball(26.4, 26, z, 1.9, 2.4, 1.6, BLACK); m.ball(27.2, 27, z + (-.6 if z < 15 else .6), .9, .9, .9, WHITE)
    for z in (3.6, 26.4): m.ball(13, 10, z, 7, 4.4, 2.0, YELLOW2)
    return m


def bottle(w, h, body, cap, words, neck=.5):
    m = Model(w, h, w - 4); c = (w - 4) / 2; round_box(m, w / 2, c, w / 2 - .6, c - .6, 0, h * .78, body, 3.4); round_box(m, w / 2, c, w / 2 * neck, c * neck, h * .78, h * .84, body, 2.4); round_box(m, w / 2, c, w / 2 * neck + 1, c * neck + 1, h * .83, h, cap, 2.4)
    m.paint((m.Y > h * .22) & (m.Y < h * .60) & (m.Z > w - 9) & (np.abs(m.X - w / 2) < w / 2 - 3), PAPER); L = len(words) * 4 - 1; m.text(words, int((w - L) / 2), int(h * .38), w - 9, body, 1, w - 4); return m
@model
def shampoo(): return bottle(24, 46, (106, 170, 110), WHITE, "HAIR")
@model
def bubbles(): return bottle(28, 38, (216, 120, 168), (250, 226, 120), "FOAM", .4)


@model
def vanity():
    """The sink, and a cupboard under it. Voxels of 0.15"""
    m = Model(92, 74, 44); m.box(2, 6, 0, 90, 62, 40, PAINT); m.box(4, 0, 4, 88, 6, 36, PAINT2)
    for x in (5, 47): m.box(x, 10, 40, x + 40, 58, 41, PAINT2); m.box(x + 2, 12, 40, x + 38, 56, 41, PAINT); m.box(x + (34 if x < 40 else 4), 34, 41, x + (36 if x < 40 else 6), 42, 43, BRASS2)
    m.box(0, 62, 0, 92, 68, 44, ENAMEL); basin = (((m.X - 46) / 26) ** 2 + ((m.Z - 24) / 15) ** 2); m.where((basin < 1) & (m.Y > 62 - 18 * np.sqrt(np.clip(1 - basin, 0, 1))) , None); shell = (basin < 1.12) & (m.Y > 43) & (m.Y < 62) & (basin >= 1 - ((62 - m.Y) / 20) ** 2 * 1.2) & (basin < 1.12 - ((62 - m.Y) / 20) ** 2); m.where(shell, ENAMEL2)
    m.box(42, 68, 3, 50, 72, 9, STEEL); m.line((46, 71, 6), (46, 73, 18), 2.0, STEEL); m.speckle(PAINT, PAINT2, .05); return m


@model
def mirror():
    """What it shows is made in house_films.gd. Voxels of 0.12"""
    m = Model(96, 84, 5); m.where(((np.abs(m.X - 48) / 48) ** 5 + (np.abs(m.Y - 42) / 42) ** 5 <= 1), BRASS); m.paint(((np.abs(m.X - 48) / 45.5) ** 5 + (np.abs(m.Y - 42) / 39.5) ** 5 <= 1), BRASS2); m.where(((np.abs(m.X - 48) / 43) ** 5 + (np.abs(m.Y - 42) / 37) ** 5 <= 1) & (m.Z > 2), None)
    glass = (np.abs(m.X - 48) / 43) ** 5 + (np.abs(m.Y - 42) / 37) ** 5 <= 1; m.where(glass & (m.Z < 2.1), (186, 214, 220)); m.paint(glass & (np.abs(m.X - m.Y * .7 - 20) < 4), (214, 234, 238)); m.paint(glass & (np.abs(m.X - m.Y * .7 - 32) < 1.6), (214, 234, 238)); return m


@model
def toilet():
    """Voxels of 0.15"""
    m = Model(44, 78, 62); m.box(4, 40, 0, 40, 74, 16, ENAMEL); m.box(2, 72, 0, 42, 76, 18, ENAMEL2); m.box(19, 76, 6, 25, 78, 12, STEEL); m.where((((m.X - 22) / (13 + m.Y * .10)) ** 2 + ((m.Z - 34) / (17 + m.Y * .14)) ** 2 < 1) & (m.Y < 38), ENAMEL); m.box(12, 0, 0, 32, 36, 30, ENAMEL)
    seat = ((m.X - 22) / 20) ** 2 + ((m.Z - 38) / 23) ** 2; m.where((seat < 1) & (m.Y > 37) & (m.Y < 41) & (m.Z > 16), (250, 250, 250)); m.where((seat < .98) & (m.Y > 41) & (m.Y < 44) & (m.Z > 16), OAK); m.grain(OAK, OAK2, 2, .3, 9); return m


@model
def paper_roll():
    """The good one, with four layers. Voxels of 0.10"""
    m = Model(26, 22, 26); m.tube(13, 13, 12.6, 0, 22, WHITE); m.tube(13, 13, 4.4, 0, 22, CORK); m.tube(13, 13, 3.4, 0, 22, None); m.paint((np.sin(np.hypot(m.X - 13, m.Z - 13) * 3) > .6) & ((m.Y < 1) | (m.Y > 21)) & (np.hypot(m.X - 13, m.Z - 13) > 4.6), ENAMEL2); return m


@model
def bath_mat():
    """Voxels of 0.15"""
    m = Model(70, 3, 44); m.box(0, 0, 0, 70, 2, 44, (86, 150, 170)); m.where(((m.X.astype(int) + m.Z.astype(int)) % 3 == 0) & (m.Y > 2), (108, 172, 190)); m.where(((m.X.astype(int) + m.Z.astype(int)) % 3 == 1) & (m.Y > 2) & (np.abs(m.X - 35) < 30) & (np.abs(m.Z - 22) < 17), (86, 150, 170)); m.paint((np.maximum(np.abs(m.X - 35) - 27, np.abs(m.Z - 22) - 14) > 0) & (np.maximum(np.abs(m.X - 35) - 30, np.abs(m.Z - 22) - 17) < 0), WHITE); return m


@model
def scale_bath():
    """It has never seen anything as light as this. Voxels of 0.12"""
    m = Model(50, 6, 46); round_box(m, 25, 23, 24.6, 22.6, 1, 5, (232, 236, 240), 6); round_box(m, 25, 23, 22, 20, 5, 6, (70, 78, 92), 6)
    for x in (6, 44):
        for z in (6, 40): m.box(x - 2, 0, z - 2, x + 2, 1, z + 2, BLACK)
    m.box(15, 5, 2, 35, 6, 10, (30, 44, 40)); m.box(17, 5, 4, 33, 6, 8, (120, 230, 150, 255)); return m


@model
def towel_rail():
    """Voxels of 0.12"""
    m = Model(76, 60, 9); m.roll(56, 6, 1.7, 0, 76, STEEL)
    for x in (3, 73): m.line((x, 56, 0), (x, 56, 6), 2.2, STEEL2)
    fold = .9 * np.sin(m.X * .5); m.where((m.X > 14) & (m.X < 62) & (m.Y > 4 + 1.2 * np.sin(m.X * .3)) & (m.Y < 59) & (np.abs(m.Z - 6.4 - fold * .5) < 1.6), (236, 146, 122)); m.paint((m.Y > 12) & (m.Y < 16) & (m.g == m.c((236, 146, 122))), CREAM); m.paint((m.Y > 18) & (m.Y < 20) & (m.g == m.c((236, 146, 122))), CREAM); return m


@model
def curtain_shower():
    """Pushed to one side. Voxels of 0.15"""
    m = Model(40, 134, 12); wave = 4.2 * np.sin(m.X * .62); m.where((np.abs(m.Z - 6 - wave * .8) < 1.4) & (m.Y > 2) & (m.Y < 130), (240, 246, 248)); cells = ((m.X.astype(int) // 6) + (m.Y.astype(int) // 12)) % 2 == 0; m.paint(cells & (np.hypot((m.X % 6) - 3, ((m.Y % 12) - 6) * .7) < 2.4), (110, 178, 196)); m.where((np.abs(m.Z - 6) < 2) & (m.Y > 129) & ((m.X.astype(int) % 8) < 2), STEEL2); return m


# ================================================================== the hall
@model
def front_door():
    """On the other side of it is the whole world. Voxels of 0.15"""
    m = Model(82, 164, 8); m.box(0, 0, 0, 82, 164, 4, (52, 92, 78)); m.box(0, 0, 0, 82, 4, 8, STEEL2)
    for x0, x1, y0, y1 in ((8, 38, 12, 60), (44, 74, 12, 60)): m.box(x0, y0, 3, x1, y1, 4, (38, 72, 60)); m.box(x0 + 3, y0 + 3, 3, x1 - 3, y1 - 3, 4, (60, 104, 88))
    m.box(10, 96, 0, 72, 148, 4, None); m.box(10, 96, 1, 72, 148, 2, (255, 236, 190, 255)); m.box(39, 96, 0, 43, 148, 4, (52, 92, 78)); m.box(10, 120, 0, 72, 124, 4, (52, 92, 78)); m.box(24, 72, 3, 58, 82, 5, BRASS); m.box(27, 75, 4, 55, 79, 6, (120, 92, 44)); m.box(70, 66, 4, 76, 86, 5, BRASS); m.ball(73, 76, 6.5, 3, 3, 2, BRASS2); return m


@model
def shoe_bench():
    """Voxels of 0.15"""
    m = Model(104, 42, 30); m.box(0, 36, 0, 104, 42, 30, OAK); m.box(2, 0, 2, 6, 36, 28, OAK2); m.box(98, 0, 2, 102, 36, 28, OAK2); m.box(6, 16, 2, 98, 18, 28, OAK2); m.box(50, 0, 2, 53, 36, 28, OAK2); m.grain(OAK, OAK3, 0, .16, 12); m.grain(OAK2, OAK3, 0, .2, 12); return m


def shoe(main, sole, stripe, lace=WHITE):
    m = Model(46, 24, 18); y = m.Y; w = 7.6 - .0045 * (m.X - 30) ** 2; m.where((np.abs(m.Z - 9) < w + .8) & (y < 5), sole); top = np.interp(m.X, [0, 3, 14, 20, 32, 42, 46], [20, 23, 22, 17, 12, 10, 6]); m.where((np.abs(m.Z - 9) < w) & (y >= 5) & (y < top), main)
    m.where((np.abs(m.Z - 9) < w - 2.2) & (y > 9) & (m.X > 3) & (m.X < 17), None); m.paint((np.abs(m.Z - 9) > w - 1.4) & (np.abs(y - 10 - (m.X - 20) * .22) < 1.3) & (m.X > 10) & (m.X < 34), stripe)
    for x in (20, 24, 28): m.paint((np.abs(m.X - x) < 1) & (np.abs(m.Z - 9) < 4) & (y > top - 2), lace)
    m.paint((m.X > 40) & (y > 5) & (y < 9), sole); return m
@model
def sneaker_red(): return shoe((206, 62, 58), WHITE, WHITE)
@model
def sneaker_blue(): return shoe((62, 104, 172), (236, 232, 220), YELLOW)


@model
def umbrella_stand():
    """With two umbrellas nobody ever takes along. Voxels of 0.12"""
    m = Model(40, 96, 40); m.tube(20, 20, 13, 0, 36, (72, 82, 100), 15); m.tube(20, 20, 12.4, 3, 37, None, 13.6); m.paint((m.Y > 26) & (m.Y < 29), BRASS2)
    for a, b, c, c2 in (((15, 5, 18), (9, 82, 12), RED, RED2), ((25, 5, 22), (31, 76, 27), NAVY, BLUE2)):
        m.line(a, b, 1.2, WALNUT); mid = tuple(a[i] + (b[i] - a[i]) * .5 for i in range(3)); m.line(tuple(a[i] + (b[i] - a[i]) * .12 for i in range(3)), mid, 3.0, c); m.line(mid, tuple(a[i] + (b[i] - a[i]) * .82 for i in range(3)), 4.6, c); m.paint((m.g == m.c(c)) & (np.sin((m.X + m.Z) * 1.4) > .5), c2); hook = (b[0] - 3, b[1] + 6, b[2]); m.line(b, hook, 1.5, WALNUT2); m.line(hook, (hook[0] - 4, hook[1] - 4, hook[2]), 1.5, WALNUT2)
    return m


@model
def school_bag():
    """It should be at school. Voxels of 0.13"""
    m = Model(44, 50, 28); round_box(m, 22, 12, 21, 11, 0, 44, (74, 148, 160), 5); m.where((((m.X - 22) / 21) ** 2 + ((m.Y - 34) / 15) ** 2 < 1) & (m.Y > 34) & (np.abs(m.Z - 12) < 11), (74, 148, 160)); round_box(m, 22, 22, 15, 6, 4, 24, (240, 180, 78), 4); m.box(8, 21, 22, 36, 24, 28, (226, 160, 60)); m.box(12, 40, 21, 16, 44, 24, STEEL3); m.box(28, 40, 21, 32, 44, 24, STEEL3); m.paint((m.Y > 26) & (m.Y < 28), (52, 112, 124)); m.where((np.abs(np.hypot(m.X - 22, m.Y - 47) - 5) < 1.2) & (np.abs(m.Z - 6) < 1.5) & (m.Y > 46), DARK); return m


@model
def skateboard():
    """Voxels of 0.12"""
    m = Model(92, 12, 26); bend = np.clip(np.abs(m.X - 46) - 32, 0, None) * .34; m.where((((np.abs(m.X - 46) / 46) ** 6 + (np.abs(m.Z - 13) / 12.6) ** 4) < 1) & (np.abs(m.Y - 7.4 - bend) < 1.2), DARK); m.paint((m.Y > 7.4 + bend) & (np.hypot((m.X % 16) - 8, m.Z - 13) < 4), (232, 96, 76))
    for x in (20, 72): m.box(x - 2, 3, 5, x + 2, 6, 21, STEEL2); [m.where((np.hypot(m.X - x, m.Y - 2.8) < 2.8) & (np.abs(m.Z - z) < 1.8), YELLOW) for z in (5, 21)]
    return m


@model
def letters():
    """Three bills and a postcard from Rome. Voxels of 0.09"""
    m = Model(46, 5, 34); m.box(4, 0, 6, 34, 1, 26, WHITE); m.box(14, 1, 2, 44, 2, 22, (236, 228, 206)); m.box(2, 2, 12, 30, 3, 32, WHITE); m.box(5, 2, 15, 17, 3, 20, (190, 214, 236)); m.box(20, 3, 8, 42, 4, 24, SKY); m.box(20, 3, 18, 42, 4, 24, YELLOW2); m.box(26, 3, 14, 36, 4, 18, TERRA); m.box(24, 2, 26, 28, 3, 30, RED); return m


# ================================================================== the vacuum. Voxels of 0.09
SHELL, SHELL2, RUBBER = (64, 68, 80), (84, 90, 104), (38, 40, 48)
def round_and_flat():
    m = Model(92, 26, 92); d = np.hypot(m.X - 46, m.Z - 46); return m, d, m.X - 46, np.hypot(m.X - 60, m.Z - 46)


@model
def vacuum_body():
    """Round, flat, and very polite. The front is at +x. Everything that moves or changes its colour is a model of its own, below."""
    m, d, front, knob = round_and_flat()
    m.where((d < 45) & (m.Y > 3) & (m.Y < 20 - np.clip(d - 40, 0, None) * .5), SHELL); m.where((d < 45.6) & (d > 41) & (m.Y > 4) & (m.Y < 17) & (front > -6), SHELL2)  # the bumper
    m.where((d < 40) & (m.Y > 19) & (m.Y < 21), SHELL2); m.paint((d < 39) & (d > 35.6) & (m.Y > 19), RUBBER)
    m.where((np.abs(m.Z - 46) < 26) & (front > 26) & (m.Y < 9), None); m.where((np.abs(m.Z - 46) < 26) & (front > 25) & (front < 27) & (m.Y > 3) & (m.Y < 9), BLACK)  # its mouth
    m.paint((np.abs(m.Z - 46) < 27.4) & (front > 34) & (m.Y > 8) & (m.Y < 10.4), (206, 92, 74))  # and its lips
    m.where((knob < 10) & (m.Y > 20) & (m.Y < 22), RUBBER)
    for z in (22, 70): m.box(34, 0, z - 4, 58, 6, z + 4, RUBBER)  # wheels
    m.box(7, 14, 25, 33, 26, 67, None); m.box(6, 13, 24, 34, 15, 68, BLACK)  # the box for the dust, seen from above
    for z in (23, 67): m.box(6, 20, z, 34, 22, z + 2, RUBBER)
    # Name tag, handwriting: a kid's
    m.box(41, 20, 38, 47, 21, 54, PAPER); return m


@model
def vacuum_ring():
    """Blue: looking for something. White: has found something. Red: run."""
    m, d, front, knob = round_and_flat(); m.where((d < 38.2) & (d > 36.2) & (m.Y > 20) & (m.Y < 21.6) & ((front > -13) | (np.abs(m.Z - 46) > 23)), WHITE); return m


@model
def vacuum_button():
    """On, off. There is only one that everybody can find."""
    m, d, front, knob = round_and_flat(); m.where((knob < 8) & (m.Y > 21) & (m.Y < 24), (228, 74, 62)); m.paint((knob < 5.4) & (knob > 3.8) & (m.Y > 23) & ~((np.abs(m.Z - 46) < 1.6) & (front > 14)), WHITE); m.paint((np.abs(m.Z - 46) < .9) & (front > 13) & (front < 21) & (m.Y > 23), WHITE); return m


@model
def vacuum_lid():
    """Above the dust. It opens when it is full."""
    m, d, front, knob = round_and_flat(); m.box(7, 20, 25, 33, 22, 67, RUBBER); m.box(9, 21, 27, 31, 22, 65, (52, 55, 66)); m.box(26, 21, 40, 31, 23, 52, (236, 190, 70)); m.box(27, 22, 42, 30, 23, 50, (200, 150, 44)); return m


@model
def vacuum_eye():
    """Somebody of seven thought he should be able to see. Voxels of 0.09"""
    m = Model(17, 4, 17); d = np.hypot(m.X - 8.5, m.Z - 8.5); m.where((d < 8.4) & (m.Y < 3), (206, 210, 216)); m.where((d < 7.4) & (m.Y < 4), WHITE); return m


@model
def vacuum_pupil():
    """Loose, like they should be. Voxels of 0.09 like the rest"""
    m = Model(9, 2, 9); m.where(np.hypot(m.X - 4.5, m.Z - 4.5) < 4.1, BLACK); m.where((np.hypot(m.X - 6.0, m.Z - 3.0) < 1.2) & (m.Y > 1), WHITE); return m


@model
def vacuum_dust():
    """What it has already found today, at the bottom of its box."""
    m = Model(26, 8, 42); r = np.random.default_rng(6); h = 3.4 + 1.6 * np.sin(m.X * .4) * np.cos(m.Z * .3); m.where(m.Y < h, (150, 146, 142)); m.speckle((150, 146, 142), (176, 170, 164), .35); m.speckle((150, 146, 142), (122, 118, 116), .3)
    for c in (RED, YELLOW, BLUE, LEAF, WHITE, PINK, ORANGE): x, z = r.integers(2, 23), r.integers(2, 38); m.box(x, 2, z, x + 3, 6, z + 3, c)
    return m


@model
def vacuum_brush():
    """One of two whiskers. They turn."""
    m = Model(34, 4, 34); m.tube(17, 17, 3.4, 0, 4, SHELL2)
    for i in range(3): a = i * 2.0944; m.line((17, 1, 17), (17 + 15.5 * np.cos(a), .8, 17 + 15.5 * np.sin(a)), 1.0, (236, 232, 220)); m.line((17, 1, 17), (17 + 15 * np.cos(a + .16), .8, 17 + 15 * np.sin(a + .16)), .9, (200, 196, 186))
    return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in MODELS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
