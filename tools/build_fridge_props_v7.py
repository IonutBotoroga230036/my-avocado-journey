"""Version 0.7: more food, the sewing box, the freezer and what stands in the door.
python build_fridge_props_v7.py ../assets/props/fridge [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. The size of one voxel is set in
tools/build_fridge_scene.py, so small things can have small voxels."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/fridge"])
import build_kitchen_props as K
from build_kitchen_props import Model, RED, RED2, YELLOW, YELLOW2, ORANGE, BLUE, BLUE2, TEAL, TEAL2, NAVY, SKY, LEAF, LEAF2, LEAF3, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, PINK, PINK2, OAK, OAK2, OAK3, WALNUT, CREAM, CREAM2, BRASS, BRASS2, ROPE, ROPE2, GLASS, GLASS2, BREAD, BREAD2

rng = np.random.default_rng(7)
SKIN_G, SKIN_G2, FLESH, FLESH2, PIT = (52, 84, 40), (40, 66, 34), (206, 220, 120), (232, 236, 164), (150, 84, 44)
ICE, ICE2, ICE3 = (150, 204, 236), (190, 226, 246), (240, 250, 255)
CHOC, CHOC2, CHOC3 = (96, 56, 38), (74, 42, 30), (124, 76, 52)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f


# ---------------------------------------------------------------- vegetables
def pepper(a, b):
    m = Model(14, 15, 14)
    for dx, dz in ((-2, -2), (2, -2), (-2, 2), (2, 2)): m.ball(7 + dx, 6.6, 7 + dz, 4.6, 6.4, 4.6, a)
    m.speckle(a, b, .14); m.box(5, 11, 5, 9, 12, 9, LEAF2); m.box(6, 12, 6, 8, 15, 8, LEAF); return m
@model
def pepper_red(): return pepper((206, 44, 38), (232, 84, 66))
@model
def pepper_yellow(): return pepper((244, 186, 40), (252, 214, 96))
@model
def eggplant():
    m = Model(24, 10, 10); r = np.clip(2.6 + m.X * .13, 0, 4.7)
    m.where(((m.Y - 5) ** 2 + (m.Z - 5) ** 2 <= r * r) & (m.X > 4) & (m.X < 21.5), (84, 44, 104)); m.ball(19.5, 5, 5, 4.4, 4.7, 4.7, (84, 44, 104)); m.speckle((84, 44, 104), (112, 66, 134), .12)
    m.where(((m.Y - 5) ** 2 + (m.Z - 5) ** 2 <= 11) & (m.X > 3) & (m.X < 7), LEAF2); m.box(0, 4, 4, 4, 6, 6, LEAF); return m
@model
def corn():
    m = Model(26, 9, 9); r = np.where(m.X < 21, 3.4, 3.4 - (m.X - 21) * .55)
    m.where(((m.Y - 4.5) ** 2 + (m.Z - 4.5) ** 2 <= r * r), (248, 206, 70)); m.paint(((m.X.astype(int) + m.Y.astype(int)) % 2 == 0), (232, 176, 44))
    for s in (0, 1, 2): m.where(((m.Y - 4.5) ** 2 + (m.Z - 4.5) ** 2 <= 18) & ((m.Y - 4.5) ** 2 + (m.Z - 4.5) ** 2 > 9) & (m.X < 9 - s * 2) & (np.abs(np.arctan2(m.Z - 4.5, m.Y - 4.5 + .01) - (s - 1) * 2.1) < .75), LEAF3 if s % 2 else LEAF)
    m.box(0, 4, 4, 3, 6, 6, LEAF2); return m
@model
def lettuce():
    m = Model(20, 15, 20); m.ball(10, 6.5, 10, 9, 7, 9, (124, 186, 78)); a = np.arctan2(m.Z - 10, m.X - 10); r = np.hypot(m.X - 10, m.Z - 10)
    m.paint(np.sin(a * 7 + m.Y * .9) > .35, (156, 210, 104)); m.paint((np.sin(a * 7 + m.Y * .9) > .85), (206, 236, 160)); m.paint(m.Y < 3, (226, 240, 196))
    m.g[(r > 7) & (np.sin(a * 11 + m.Y) > .6)] = 0; return m
@model
def leek():
    m = Model(34, 7, 7); m.where(((m.Y - 3.5) ** 2 + (m.Z - 3.5) ** 2 <= 9.5) & (m.X > 3), WHITE); m.paint(m.X > 12, (190, 220, 140)); m.paint(m.X > 19, LEAF); m.speckle(LEAF, LEAF2, .3)
    m.g[(m.X > 24) & (np.sin(m.Y * 2 + m.Z * 1.3) > .2)] = 0
    for i in range(9): m.box(0, i % 5 + 1, i * 3 % 5 + 1, 4, i % 5 + 2, i * 3 % 5 + 2, CREAM2)
    return m
@model
def sugar_cube():
    m = Model(8, 8, 8); m.box(0, 0, 0, 8, 8, 8, (250, 250, 250)); m.speckle((250, 250, 250), (226, 232, 240), .3); return m.bevel()
@model
def onion():
    """Another half. It has been in here longer than anybody and it does not talk."""
    m = Model(18, 18, 9); d = np.hypot(m.X - 9, m.Y - 8.4); m.where((d <= 8.3) & (m.Z > 9 - np.sqrt(np.clip(70 - d * d, 0, None)) - .3), (190, 116, 62)); m.speckle((190, 116, 62), (212, 142, 84), .25)
    for r, c in ((7.7, (238, 226, 238)), (6.6, (190, 130, 188)), (6.0, (246, 238, 246)), (4.7, (190, 130, 188)), (4.1, (246, 238, 246)), (2.8, (190, 130, 188)), (2.2, (240, 236, 210))): m.where((d <= r) & (m.Z > 8), c)
    m.box(8, 15, 5, 10, 18, 8, (150, 110, 70)); m.box(5, 9, 8, 8, 10, 9, BLACK); m.box(10, 9, 8, 13, 10, 9, BLACK); m.box(8, 5, 8, 10, 6, 9, BLACK); m.box(6, 6, 8, 7, 9, 9, (140, 200, 240)); return m


# ---------------------------------------------------------------- eggs and milk
@model
def milk_missing():
    """Everybody in here knows who that is."""
    m = Model(31, 66, 31); m.box(0, 0, 0, 31, 52, 31, WHITE); m.box(0, 0, 0, 31, 4, 31, SKY)
    for i in range(12): m.box(0, 52 + i, i, 31, 53 + i, 31 - i, WHITE)
    m.box(0, 62, 13, 31, 66, 18, SKY); m.text("MILK", 8, 45, 30, BLUE); m.box(1, 5, 30, 30, 42, 31, PAPER); m.text("MISSING", 2, 35, 30, RED)
    m.ball(15.5, 22, 30.5, 7, 8.6, 1, SKIN_G); m.ball(15.5, 28.5, 30.5, 4.4, 5, 1, SKIN_G); m.ball(15.5, 22, 30.5, 6, 7.6, 1, FLESH); m.ball(15.5, 28, 30.5, 3.4, 4.4, 1, FLESH); m.ball(15.5, 20, 30.5, 3, 3, 1, (150, 160, 84))
    for x in (13, 17): m.box(x, 27, 30, x + 1, 29, 31, BLACK)
    m.text("HALF", 8, 6, 30, NAVY); return m
@model
def egg_carton():
    m = Model(32, 12, 16); C, D = (170, 162, 176), (148, 140, 156); m.box(0, 0, 0, 32, 5, 16, C)
    for x in range(6):
        for z in range(3): m.ball(2.7 + x * 5.3, 5, 2.8 + z * 5.2, 2.2, 3.4, 2.2, (244, 218, 188) if (x + z) % 4 else (226, 186, 148))
    m.speckle(C, D, .2); m.box(0, 5, 0, 32, 12, 1, C); return m
@model
def cream_can():
    m = Model(10, 32, 10); m.tube(5, 5, 4.8, 0, 22, WHITE); m.paint((m.Y > 5) & (m.Y < 17), RED); m.tube(5, 5, 4.8, 22, 24, STEEL); m.tube(5, 5, 3.2, 24, 26, WHITE); m.tube(5, 5, 2.2, 26, 32, WHITE, 1); m.ball(5, 11, 10, 2.8, 2.8, .8, WHITE); return m
@model
def cheese_wheel():
    m = Model(24, 11, 24); m.tube(12, 12, 11.8, 0, 11, RED); m.where((np.hypot(m.X - 12, m.Z - 12) < 10.9) & (m.g > 0) & (m.Y > 1) & (m.Y < 10), (250, 212, 110))
    m.g[(m.X > 12) & (m.Z > 12) & (m.Z - 12 < (m.X - 12) * 1.3)] = 0
    for x, y, z in ((13, 6, 8), (12, 4, 16), (16, 7, 11), (12, 8, 20)): m.ball(x, y, z, 1.6, 1.6, 1.6, None)
    return m
@model
def baking_soda():
    m = Model(20, 30, 9); m.box(0, 0, 0, 20, 30, 9, (238, 132, 44)); m.box(0, 26, 0, 20, 30, 9, WHITE); m.box(3, 9, 8, 17, 22, 9, WHITE); m.text("POOF", 3, 13, 8, RED); m.box(0, 0, 0, 20, 2, 9, RED2); return m


# ---------------------------------------------------------------- leftovers
@model
def noodle_box():
    m = Model(18, 24, 15); w = 6 + m.Y * .16
    m.where((np.abs(m.X - 9) <= w) & (np.abs(m.Z - 7.5) <= w - 1.4) & (m.Y < 16), WHITE)
    m.art(["....r....", "...rrr...", ".rrrrrrr.", "...r.r...", "..rrrrr..", "rrrrrrrrr", "..r...r..", "..r...r.."], 4, 4, 14, {"r": RED}); m.paint((m.Y > 14) & (np.abs(m.X - 9) < 7) & (np.abs(m.Z - 7.5) < 5.6), (244, 206, 120))
    for i in range(14): m.box(3 + i * 7 % 12, 16, 3 + i * 5 % 9, 6 + i * 7 % 12, 17, 4 + i * 5 % 9, (250, 220, 140) if i % 2 else (226, 176, 90))
    m.line((8, 12, 7), (14, 24, 8), .7, RED2); m.line((6, 12, 8), (11, 24, 10), .7, RED2); return m
@model
def sushi():
    m = Model(36, 9, 18); m.box(0, 0, 0, 36, 2, 18, BLACK); m.box(0, 2, 0, 36, 3, 18, DARK); m.box(1, 2, 1, 35, 3, 17, (40, 40, 48))
    for i, c in enumerate(((244, 130, 90), (232, 80, 80), (250, 214, 110), (244, 130, 90))): m.box(3 + i * 8, 2, 3, 8 + i * 8, 5, 9, WHITE); m.box(2 + i * 8, 5, 2, 9 + i * 8, 7, 10, c); m.box(4 + i * 8, 5, 2, 5 + i * 8, 7, 10, (255, 214, 190))
    for i in range(4): m.tube(5 + i * 6, 14, 2.4, 2, 7, BLACK); m.tube(5 + i * 6, 14, 1.8, 2, 7, WHITE); m.tube(5 + i * 6, 14, .9, 2, 7, (244, 130, 90) if i % 2 else LEAF)
    m.box(29, 2, 12, 34, 5, 16, (150, 200, 90)); return m
@model
def olives():
    m = Model(20, 28, 20); m.tube(10, 10, 9.8, 0, 22, (150, 176, 96)); m.tube(10, 10, 8.4, 22, 23, (170, 190, 120)); m.tube(10, 10, 9, 23, 28, (60, 96, 52)); m.speckle((60, 96, 52), (74, 116, 62), .1)
    for i in range(34):
        t, y = i * 2.4, 2.4 + (i * 37 % 19); m.ball(10 + np.cos(t) * 8.6, y, 10 + np.sin(t) * 8.6, 2, 2.2, 2, (112, 140, 58)); m.ball(10 + np.cos(t) * 10.2, y, 10 + np.sin(t) * 10.2, 1, 1, 1, RED)
    m.g[np.hypot(m.X - 10, m.Z - 10) > 9.9] = 0; m.box(4, 7, 18, 16, 16, 20, PAPER); m.box(6, 9, 19, 14, 14, 20, LEAF2); return m
@model
def note_dad():
    m = Model(33, 31, 2); m.box(0, 0, 0, 33, 31, 1, (252, 232, 110)); m.box(0, 27, 0, 33, 31, 1, (244, 214, 80)); m.text("DADS", 8, 19, 1, NAVY); m.text("HANDS", 7, 11, 1, RED); m.text("OFF", 11, 3, 1, RED); return m
@model
def tin_open():
    m = Model(18, 34, 18); m.tube(9, 9, 8.8, 0, 22, STEEL); m.paint((m.Y > 2) & (m.Y < 20), (92, 168, 90)); m.tube(9, 9, 7.6, 18, 22, (248, 206, 70)); m.speckle((248, 206, 70), (226, 170, 44), .4); m.ball(9, 11, 18, 5, 5.4, 1, (248, 206, 70)); m.ball(9, 11, 18.4, 4, 4.4, 1, YELLOW2)
    m.where((np.hypot(m.X - 9, m.Y - 27) < 7.4) & (m.Z < 2), STEEL3); m.where((np.hypot(m.X - 9, m.Y - 27) < 5.4) & (m.Z < 2) & (np.hypot(m.X - 9, m.Y - 27) > 4.4), STEEL); return m


# ---------------------------------------------------------------- dessert
def pudding(a, b):
    m = Model(18, 14, 18); m.tube(9, 9, 6.4, 0, 12, WHITE, 8.8); m.paint((m.Y > 3) & (m.Y < 9), a); m.tube(9, 9, 7.6, 11, 12, b)
    m.ball(9, 12, 9, 3.4, 2.4, 3.4, (253, 242, 226)); return m
@model
def pudding_choc(): return pudding(CHOC3, CHOC)
@model
def pudding_vanilla(): return pudding((244, 196, 90), (250, 224, 150))
def donut(ice, bits):
    m = Model(20, 8, 20); r = np.hypot(np.hypot(m.X - 10, m.Z - 10) - 6.2, (m.Y - 4) * .95); m.where(r <= 3.6, BREAD); m.paint((m.Y > 4) | ((m.Y > 3) & (np.sin(np.arctan2(m.Z - 10, m.X - 10) * 7) > .1)), ice)
    for i in range(40):
        t = i * 2.39; q = 3.4 + (i * 13 % 6); x, z = int(10 + np.cos(t) * q), int(10 + np.sin(t) * q); c = np.nonzero(m.g[x, :, z])[0]
        if len(c): m.g[x, c[-1], z] = m.c(bits[i % len(bits)])
    return m
@model
def donut_pink(): return donut((244, 150, 180), (WHITE, YELLOW, SKY, LEAF3))
@model
def donut_choc(): return donut(CHOC, (PINK, YELLOW, WHITE))
@model
def macarons():
    m = Model(12, 24, 12)
    for i, c in enumerate(((168, 214, 150), (244, 170, 190), (250, 220, 140), (186, 170, 226))): y = i * 6; m.tube(6 + (i % 2) * .6, 6, 5, y, y + 2, c); m.tube(6 + (i % 2) * .6, 6, 4.4, y + 2, y + 4, (253, 246, 232)); m.tube(6 + (i % 2) * .6, 6, 5, y + 4, y + 6, c)
    return m
@model
def choc_bunny():
    """Somebody started with the ear."""
    m = Model(20, 38, 16); m.ball(10, 9, 8, 8, 9.4, 7, CHOC); m.ball(10, 21, 8.6, 6, 6, 6, CHOC); m.ball(6.6, 31, 7, 2, 7, 1.8, CHOC); m.ball(13.4, 27.4, 7, 2, 3, 1.8, CHOC); m.box(11, 29, 4, 17, 38, 10, None)
    m.ball(5, 2, 12, 3.4, 2.2, 4, CHOC); m.ball(15, 2, 12, 3.4, 2.2, 4, CHOC); m.speckle(CHOC, CHOC3, .07); m.tube(10, 8.4, 5.6, 14, 16, RED); m.box(8, 12, 13, 12, 16, 16, YELLOW)
    for x in (7, 12): m.box(x, 21, 13, x + 1, 23, 16, WHITE)
    m.box(9, 19, 14, 11, 20, 16, PINK); m.g[:, 0, :][m.g[:, 1, :] > 0] = m.c(CHOC2); return m
@model
def strawberry():
    m = Model(9, 11, 9); m.where(np.hypot(m.X - 4.5, m.Z - 4.5) <= np.clip(m.Y * .72, 0, 4.2) * np.where(m.Y > 7.5, .8, 1), RED); m.g[:, 9:, :] = 0; m.speckle(RED, (250, 206, 120), .12); m.box(2, 8, 4, 7, 10, 5, LEAF); m.box(4, 8, 2, 5, 10, 7, LEAF); m.box(4, 10, 4, 5, 11, 5, LEAF2); return m


@model
def switch():
    """Everybody wonders whether the light goes off when the door is closed."""
    m = Model(16, 22, 4); m.box(0, 0, 0, 16, 22, 2, STEEL3); m.box(1, 1, 2, 15, 21, 3, WHITE); m.box(4, 3, 2, 12, 11, 4, (120, 132, 146)); m.box(5, 4, 3, 11, 10, 4, (150, 162, 176))
    m.disc(8, 16, 2.7, 2, 4, YELLOW); m.box(7, 12, 2, 9, 14, 4, DARK); return m


# ---------------------------------------------------------------- dinner
@model
def gravy_boat():
    m = Model(30, 17, 16); d = ((m.X - 14) / 13) ** 2 + ((m.Z - 8) / 7.6) ** 2; k = np.clip(.45 + m.Y * .055, 0, 1); m.where((d <= k * k) & (m.Y > 2) & (m.Y < 14), WHITE); m.where((d <= .72) & (m.Y > 11), None); m.where((d <= .74) & (m.Y > 9) & (m.Y < 12), (124, 70, 36)); m.tube(14, 8, 6, 0, 2, WHITE)
    m.box(25, 10, 6, 30, 14, 10, WHITE); m.box(25, 12, 7, 30, 14, 9, (124, 70, 36)); m.line((2, 12, 8), (0.5, 6, 8), 1.2, WHITE); return m
@model
def sausages():
    m = Model(44, 9, 26)
    for i in range(4): x = 5 + i * 11; z = 7 if i % 2 else 17; m.ball(x, 4.4, z, 4.2, 4.2, 9, (176, 84, 58)); m.box(x - 1, 4, z - 9 if i % 2 else z + 7, x + 1, 6, z - 7 if i % 2 else z + 9, ROPE)
    m.speckle((176, 84, 58), (206, 116, 80), .15); return m
@model
def salad_bowl():
    m = Model(34, 19, 34); r = np.hypot(m.X - 17, m.Z - 17); R = 9 + m.Y * .55; m.where((r <= np.minimum(R, 16.5)) & (m.Y < 13), GLASS); m.where((r <= np.minimum(R, 16.5) - 1.4) & (m.Y > 1) & (m.Y < 13), (124, 186, 78)); m.ball(17, 11, 17, 14.6, 7, 14.6, (124, 186, 78))
    m.speckle((124, 186, 78), (172, 216, 110), .3); m.speckle((124, 186, 78), LEAF2, .2)
    for i in range(9): t = i * 2.4; q = 3 + i * 1.2; m.ball(17 + np.cos(t) * q, 17.2 - q * .32, 17 + np.sin(t) * q, 2.1, 2.1, 2.1, RED if i % 3 else (246, 240, 210))
    return m
@model
def ham():
    m = Model(20, 34, 18); m.ball(10, 12, 9, 9.6, 12, 8.6, (196, 104, 92)); m.ball(10, 24, 9, 4.6, 8, 4.4, (196, 104, 92)); m.speckle((196, 104, 92), (222, 142, 126), .12); a = m.Y.astype(int); m.paint(((m.X.astype(int) + a) % 8 == 0) | ((m.X.astype(int) - a) % 8 == 0), (240, 228, 206)); m.box(9, 30, 8, 11, 34, 10, ROPE); return m


# ---------------------------------------------------------------- the bow challenge
@model
def cheese_slice():
    """Hangs over the edge of a shelf (the edge is at x = 14). Toothpicks love it."""
    C, D = (252, 206, 64), (240, 184, 44); m = Model(16, 20, 24); m.box(0, 17, 0, 16, 19, 24, C); m.box(14, 2, 0, 16, 19, 24, C)
    m.g[14:16, :3, :3] = 0; m.g[14:16, :5, 20:] = 0; m.box(0, 19, 0, 5, 20, 4, C); m.g[:2, 17:19, 22:] = 0
    for y, z, r in ((12, 6, 2.6), (7, 14, 3.2), (13, 18, 1.8), (5, 5, 1.6)): m.g[(np.hypot(m.Y - y, m.Z - z) < r) & (m.X > 14)] = 0
    for x, z, r in ((5, 14, 2.6), (10, 6, 1.8), (11, 19, 1.5)): m.g[(np.hypot(m.X - x, m.Z - z) < r) & (m.Y > 17)] = 0
    m.speckle(C, D, .1); m.solid = True; return m
@model
def choc_bar():
    """The drawbridge. 32 high: lying down it reaches from the box to the shelf."""
    m = Model(4, 64, 32); m.box(0, 0, 0, 3, 64, 32, CHOC)
    for y in range(6):
        for z in range(3): m.box(3, y * 10 + 3, z * 10 + 2, 4, y * 10 + 11, z * 10 + 10, CHOC); m.box(2, y * 10 + 2, z * 10 + 1, 3, y * 10 + 12, z * 10 + 11, CHOC3)
    m.speckle(CHOC, CHOC3, .05); m.box(0, 0, 0, 4, 22, 32, (170, 38, 48)); m.box(0, 22, 0, 4, 25, 32, STEEL3); m.paint((m.Y > 24) & (np.sin(m.Z * 1.1) > .1) & (m.Y < 26), CHOC)
    m.box(3, 5, 2, 4, 17, 30, (206, 60, 66))
    for i, ch in enumerate("CHOC"):  # reads along the bar when it stands
        for k, on in enumerate(K.F[ch]):
            if on == "1": m.box(3, 13 - k // 3 * 1 - 2, 30 - i * 7 - (k % 3) * 2 - 2, 4, 14 - k // 3 * 1 - 2, 30 - i * 7 - (k % 3) * 2, (250, 214, 120))
    return m
def tin_wall(outside):
    """One wall of the biscuit tin, seen from +x. 70 deep, 44 high, with a gate in the middle."""
    B, B2, G, G2, W = (34, 72, 130), (28, 58, 108), (214, 172, 84), (240, 208, 128), (246, 240, 224); m = Model(2, 44, 70)
    m.box(0, 0, 0, 2, 44, 70, B if outside else STEEL)
    if outside:
        m.paint((m.Y.astype(int) // 3 + m.Z.astype(int) // 3) % 2 == 0, B2)
        for y in (0, 1, 43): m.box(0, y, 0, 2, y + 1, 70, G if y % 2 else G2)
        text_z(m, "COOKIES", 1, 32, 62, W, 2)
        for z in range(4, 70, 8): m.where((np.hypot(m.Y - 4.6, m.Z - z) < 2.2) & (m.X > 1), G); m.where((np.hypot(m.Y - 4.6, m.Z - z) < 1) & (m.X > 1), W)
        for cy, cz, r in ((16, 12, 7.4), (17, 58, 7.4)):  # biscuits
            d = np.hypot(m.Y - cy, m.Z - cz); m.where((d < r) & (m.X > 1), G); m.where((d < r - 1) & (m.X > 1), (224, 176, 104)); m.where((d < r - 1) & (np.sin(np.arctan2(m.Y - cy, m.Z - cz) * 12) > .3) & (d > 3) & (m.X > 1), (202, 146, 78)); m.where((d < 2) & (m.X > 1), RED)
    else:
        m.speckle(STEEL, STEEL3, .1); m.box(0, 20, 0, 2, 22, 70, STEEL2)
    m.box(0, 0, 27, 2, 27, 43, None); return m
def text_z(m, words, x, y, z, rgb, size):
    """Text on a wall that is seen from +x: it runs towards -z."""
    size = size or 1
    for ch in words:
        for k, on in enumerate(K.F.get(ch, "0" * 15)):
            if on == "1": m.box(x, y + (4 - k // 3) * size, z - (k % 3 + 1) * size, x + 1, y + (5 - k // 3) * size, z - (k % 3) * size, rgb)
        z -= 4 * size
@model
def tin_outside(): return tin_wall(True)
@model
def tin_inside(): return tin_wall(False)
def spool(a, b):
    m = Model(18, 16, 18); m.tube(9, 9, 8.8, 0, 3, OAK); m.tube(9, 9, 8.8, 13, 16, OAK); m.grain(OAK, OAK2); m.tube(9, 9, 7, 3, 13, a); m.paint((m.g > 0) & (m.Y.astype(int) % 2 == 0) & (m.Y > 3) & (m.Y < 13), b); m.tube(9, 9, 1.6, 0, 16, WALNUT); return m
@model
def spool_red(): return spool((206, 52, 52), (176, 38, 42))
@model
def spool_blue(): return spool((70, 126, 196), (54, 102, 168))
@model
def spool_green(): return spool((94, 166, 96), (74, 138, 78))
def button(a, b):
    m = Model(20, 4, 20); m.tube(10, 10, 9.8, 0, 3, a); m.tube(10, 10, 9.8, 3, 4, b); m.tube(10, 10, 7.6, 3, 4, None)
    for x, z in ((7, 7), (13, 7), (7, 13), (13, 13)): m.tube(x, z, 1.5, 0, 4, None)
    return m
@model
def button_red(): return button((214, 74, 70), (236, 112, 102))
@model
def button_blue(): return button((92, 146, 206), (130, 180, 228))
@model
def pincushion():
    """Not a tomato. It has told them."""
    m = Model(26, 24, 26); a = np.arctan2(m.Z - 13, m.X - 13); m.where(((np.hypot(m.X - 13, m.Z - 13) / (12.4 + .5 * np.cos(a * 6))) ** 2 + ((m.Y - 7) / 7.4) ** 2 <= 1), RED); m.speckle(RED, RED2, .1); m.paint(np.cos(a * 6) < -.93, RED2)
    for i in range(6): t = i * 1.047; m.line((13, 14, 13), (13 + np.cos(t) * 5, 13, 13 + np.sin(t) * 5), 1, LEAF2)
    for x in (8, 15): m.box(x, 7, 22, x + 3, 10, 26, WHITE); m.box(x + 1, 7, 24, x + 3, 9, 26, BLACK); m.box(x, 10, 22, x + 3, 11, 26, RED2)
    m.box(11, 4, 23, 15, 5, 26, BLACK)
    for x, z, h, c in ((5, 8, 7, YELLOW), (20, 6, 6, WHITE), (21, 16, 8, SKY), (6, 18, 6, PINK)): m.line((x, 11, z), (x + (x - 13) * .2, 11 + h, z + (z - 13) * .2), .6, STEEL3); m.ball(x + (x - 13) * .2, 12 + h, z + (z - 13) * .2, 1.5, 1.5, 1.5, c)
    return m
@model
def thimble():
    m = Model(14, 15, 14); m.tube(7, 7, 6.8, 0, 2, STEEL3); m.tube(7, 7, 6.4, 2, 14, STEEL, 5); m.tube(7, 7, 4.6, 14, 15, STEEL); m.paint(((m.X.astype(int) + m.Y.astype(int)) % 3 == 0) & (m.Y > 5), STEEL2); return m
@model
def tape_measure():
    m = Model(20, 6, 20); m.tube(10, 10, 9.6, 0, 6, YELLOW); a = np.degrees(np.arctan2(m.Z - 10, m.X - 10)).astype(int); r = np.hypot(m.X - 10, m.Z - 10); m.paint((r > 8.4) & (a % 18 < 5) & (m.Y > 2), BLACK); m.paint((m.Y > 5) & (r.astype(int) % 2 == 0), YELLOW2); m.tube(10, 10, 1.8, 0, 6, None); return m


# ---------------------------------------------------------------- the freezer
def popsicle(stage):
    """Red, yellow, green, one bite missing. He has been in there since the summer before last."""
    R, Y, G, R2 = (232, 62, 60), (250, 200, 66), (96, 186, 84), (250, 130, 116); m = Model(26, 44, 11); cx = 13; b = 12
    droop = 0 if stage == 0 else 3
    for y in range(b, 42 - droop):
        w = 9.4 - max(0, (y - 32 + droop)) ** 1.6 * .16; w = max(w, 2.6)
        c = G if y < b + 9 else (Y if y < b + 18 else R)
        lean = 0 if stage == 0 else (y - b) * .06
        for x in range(26):
            d = abs(x + .5 - cx - lean)
            if d <= w: k = 1 if d > w - 1.5 else 0; m.box(x, y, 1 + k, x + 1, y + 1, 10 - k, c)
    for s in (-1, 1): m.paint((np.abs(m.X - (cx + s * 4)) < .8) & (m.Z > 9) & (m.Y > b + 1) & (m.Y < 38 - droop), None)
    for x, y, r in ((22.5, 37 - droop, 4.6), (19, 40 - droop, 3)): m.g[np.hypot(m.X - x, m.Y - y) < r] = 0  # the bite
    if stage == 1:
        for x, h, c in ((4, 8, G), (8, 11, G), (13, 6, G), (17, 10, G), (21, 7, G)): m.box(x, b - (12 - h) // 2, 3, x + 2, b + 1, 8, c); m.ball(x + 1, b - (12 - h) // 2, 5.5, 1.5, 1.8, 1.5, c)
        for x, y in ((6, 26), (15, 30), (18, 22)): m.box(x, y, 9, x + 1, y + 4, 11, R2 if y > 28 else Y)
    m.box(cx - 2, 0, 4, cx + 2, b, 7, OAK); m.grain(OAK, OAK2)
    e = b + 11
    for x in (cx - 5, cx + 3): m.box(x, e, 9, x + 2, e + 3, 11, BLACK); m.box(x, e + 2, 10, x + 1, e + 3, 11, WHITE); m.box(x - 1, e + 3, 9, x + 3, e + 4, 11, (210, 160, 40))
    if stage == 0: m.box(cx - 2, e - 4, 9, cx + 2, e - 3, 11, BLACK)
    else: m.box(cx - 2, e - 5, 9, cx + 2, e - 3, 11, BLACK); m.box(cx - 1, e - 5, 9, cx + 1, e - 4, 11, R2)
    if stage == 0:
        top = m.g > 0
        for x in range(26):
            for z in range(11):
                c = np.nonzero(top[x, b:, z])[0]
                if len(c) and (x * 5 + z * 3) % 4 != 0 and c[-1] + b > 34: m.g[x, c[-1] + b, z] = m.c(ICE3)
    return m
@model
def pop_frozen(): return popsicle(0)
@model
def pop_melting(): return popsicle(1)
@model
def pop_puddle():
    """Not gone. Just juice again."""
    R, Y, G = (232, 62, 60), (250, 200, 66), (96, 186, 84); m = Model(44, 7, 34); a = np.arctan2(m.Z - 17, m.X - 22); r = np.hypot((m.X - 22) / 21, (m.Z - 17) / 16) / (.86 + .1 * np.sin(a * 5) + .05 * np.sin(a * 9))
    m.where((r < 1) & (m.Y < 1), G); m.where((r < .9) & (m.Y < 2), Y); m.where((r < .62) & (m.Y < 3), R); m.where((r < .36) & (m.Y < 4), (250, 130, 116))
    for x in (17, 25): m.ball(x + 1, 4, 20, 1.7, 2.2, 1.7, WHITE); m.box(x, 4, 20, x + 2, 6, 22, BLACK)
    m.box(19, 3, 25, 26, 4, 26, BLACK); m.box(18, 3, 24, 19, 4, 25, BLACK); m.box(26, 3, 24, 27, 4, 25, BLACK); return m
@model
def pop_stick():
    m = Model(10, 62, 3); m.box(0, 5, 0, 10, 57, 3, OAK); m.where((np.hypot(m.X - 5, m.Y - 5.4) < 5.1) | (np.hypot(m.X - 5, m.Y - 56.6) < 5.1), OAK); m.grain(OAK, OAK2, 1, .3, 12); m.paint(m.Y > 50, (236, 150, 130)); return m
@model
def dial():
    """The thermostat. Seen from the front, 1 is spring and 5 is the end of the world."""
    m = Model(40, 40, 5); m.box(0, 0, 0, 40, 40, 2, STEEL3); m.box(1, 1, 2, 39, 39, 3, WHITE); d = np.hypot(m.X - 20, m.Y - 18); a = np.degrees(np.arctan2(m.X - 20, m.Y - 18))
    for i, c in enumerate(((240, 92, 60), (250, 170, 70), (250, 220, 120), (130, 200, 240), (60, 130, 220))): m.where((d < 15.6) & (d > 12.6) & (np.abs(a - (i * 52 - 104)) < 24) & (m.Z > 2) & (m.Z < 4), c); t = np.radians(i * 52 - 104); m.text(str(i + 1), int(20 + np.sin(t) * 9.6 - 1), int(18 + np.cos(t) * 9.6 - 2), 3, DARK)
    m.text("COLD", 13, 33, 3, BLUE); return m
@model
def knob():
    m = Model(13, 13, 5); m.disc(6.5, 6.5, 6.2, 0, 4, (232, 236, 242)); m.disc(6.5, 6.5, 5, 4, 5, (206, 214, 224)); m.box(6, 7, 4, 8, 13, 5, RED); return m
@model
def peas_bag():
    m = Model(26, 34, 14); w = 12.6 - np.clip(np.abs(m.Y - 15) - 9, 0, None) * .25; m.where((np.abs(m.X - 13) < w) & (np.abs(m.Z - 7) < np.clip(6.4 - np.clip(np.abs(m.Y - 14) - 6, 0, None) * .42, 1, None)) & (m.Y < 32), (70, 150, 76))
    m.paint((m.Y > 29), WHITE); m.paint(m.Y < 2, WHITE); m.paint((m.Y > 18) & (m.Y < 27), WHITE); m.text("PEAS", 5, 20, 12, LEAF2, 1, 14)
    for x, y in ((8, 11), (13, 8), (18, 11), (11, 14), (16, 15)): m.ball(x, y, 13, 2.6, 2.6, 1.6, (150, 214, 96))
    m.speckle((70, 150, 76), ICE3, .1); return m
@model
def fish_fingers():
    """What is on the box is exactly what it says."""
    m = Model(34, 20, 11); m.box(0, 0, 0, 34, 20, 11, (40, 96, 176)); m.box(0, 0, 0, 34, 3, 11, (250, 200, 66)); m.box(1, 14, 10, 33, 19, 11, WHITE); m.text("FISH", 2, 14, 10, NAVY); m.text("FING", 18, 14, 10, RED)
    m.ball(15, 8.4, 11, 7, 3.6, 1, (250, 150, 80)); m.where((m.X > 21) & (m.X < 26) & (np.abs(m.Y - 8.4) < (m.X - 21) * .9) & (m.Z > 10), (250, 150, 80)); m.box(10, 9, 10, 12, 11, 11, WHITE); m.box(10, 9, 10, 11, 10, 11, BLACK); m.box(13, 3, 10, 14, 6, 11, (250, 150, 80))
    for i in range(3): m.box(12 + i, 2 + i % 2, 10, 13 + i, 4, 11, (250, 150, 80))
    m.speckle((40, 96, 176), ICE2, .06); m.where((m.Y > 19) & (np.sin(m.X * .7 + m.Z) > -.2), ICE3); return m
@model
def ice_tray():
    m = Model(40, 9, 20); m.box(0, 0, 0, 40, 6, 20, (90, 160, 214))
    for x in range(5):
        for z in range(2): m.box(2 + x * 8, 1, 2 + z * 9, 8 + x * 8, 6, 9 + z * 9, (70, 134, 190)); (m.box(2 + x * 8, 1, 2 + z * 9, 8 + x * 8, 8, 9 + z * 9, ICE2) if (x + z * 3) % 4 else 0)
    return m
@model
def ice_cream():
    m = Model(30, 20, 22); m.box(1, 0, 1, 29, 15, 21, (252, 232, 176)); m.box(0, 14, 0, 30, 19, 22, (150, 92, 60)); m.box(1, 3, 20, 29, 12, 21, WHITE); m.text("VANILLA", 2, 5, 20, (150, 92, 60)); m.where((m.Y > 19) & (np.sin(m.X * .5 + m.Z * .8) > -.5), ICE3); m.g[:, 19, :] = np.where(np.sin(m.X[:, 0, :] * .5 + m.Z[:, 0, :] * .8) > -.4, m.c(ICE3), 0); return m
@model
def frozen_fish():
    m = Model(36, 7, 14); w = 6 * np.clip(np.sin(np.clip(m.X / 28, 0, 1) * np.pi), 0, 1) ** .7; m.where((np.abs(m.Z - 7) < w) & (np.abs(m.Y - 3) < 1 + w * .36) & (m.X < 28), (130, 160, 182)); m.paint(m.Y < 2, (206, 220, 230)); m.where((m.X >= 26) & (np.abs(m.Z - 7) < (m.X - 25) * .8) & (np.abs(m.Y - 3) < 1.1), (110, 138, 162)); m.speckle((130, 160, 182), ICE2, .16); m.box(4, 5, 5, 6, 6, 6, WHITE); m.box(4, 5, 9, 6, 6, 10, WHITE); return m
@model
def mammoth():
    """Somebody lost a toy. A long time ago, apparently."""
    F, F2 = (134, 84, 54), (104, 62, 42); m = Model(30, 24, 16); m.ball(16, 13, 8, 9.6, 7.4, 6.4, F); m.ball(7, 16, 8, 5.4, 5.6, 5, F); m.ball(7, 21, 8, 3.4, 2.6, 3.4, F2)
    for x, z in ((10, 4), (10, 12), (21, 4), (21, 12)): m.tube(x, z, 2.4, 0, 9, F2)
    m.line((3, 14, 8), (2, 4, 8), 1.6, F); m.line((2, 4, 8), (0.6, 3, 8), 1.2, F)
    for z in (4.6, 11.4): m.line((4, 11, z), (1.5, 6, z), 1, WHITE); m.line((1.5, 6, z), (0.6, 9, z), .9, WHITE)
    m.speckle(F, F2, .25)
    for z in (4, 11): m.box(3, 16, z, 4, 18, z + 1, BLACK)
    return m
@model
def foil_lump():
    m = Model(24, 14, 18); m.ball(12, 6, 9, 11.4, 7.4, 8.4, STEEL); m.paint(np.sin(m.X * 1.3 + m.Y * .8) + np.sin(m.Z * 1.1 - m.Y) > .5, STEEL3); m.paint(np.sin(m.X * .9 - m.Y * 1.8) + np.sin(m.Z * 1.6) > 1.1, STEEL2); m.box(7, 4, 15, 18, 11, 18, WHITE); m.text("1998", 7, 5, 17, RED2) if False else m.text("OLD", 7, 5, 17, RED2); return m
def icicle(h, r):
    m = Model(int(r * 2) + 2, h, int(r * 2) + 2); c = r + 1; m.where(np.hypot(m.X - c, m.Z - c) <= r * (m.Y / h) ** .8 + .35, ICE); m.speckle(ICE, ICE2, .3); m.paint(m.Y > h - 3, ICE3); return m
@model
def icicle_long(): return icicle(22, 2.6)
@model
def icicle_mid(): return icicle(15, 2.2)
@model
def icicle_short(): return icicle(9, 1.7)
@model
def snow_heap():
    m = Model(40, 13, 46); h = 11.6 * np.exp(-((m.X - 34) / 17) ** 2 - ((m.Z - 23) / 16) ** 2) + np.sin(m.X * .33) * .9 + np.sin(m.Z * .29) * .9; m.where(m.Y < np.floor(h / 3) * 3, ICE3); m.speckle(ICE3, ICE2, .16); return m


# ---------------------------------------------------------------- the door
@model
def pickles():
    m = Model(24, 32, 24); m.tube(12, 12, 11.8, 0, 26, (120, 160, 86)); m.tube(12, 12, 10.4, 26, 27, GLASS2); m.tube(12, 12, 11.4, 27, 32, (236, 236, 228)); m.paint((m.Y > 28) & (m.Y < 31) & (m.X.astype(int) % 2 == 0), (212, 214, 208))
    for i in range(14): t = i * .45; m.line((12 + np.cos(t) * 10.4, 3 + i % 3, 12 + np.sin(t) * 10.4), (12 + np.cos(t + .15) * 10.4, 21 + i % 4, 12 + np.sin(t + .15) * 10.4), 1.9, (84, 128, 54) if i % 2 else (104, 146, 62))
    m.g[np.hypot(m.X - 12, m.Z - 12) > 11.9] = 0; m.box(5, 7, 21, 19, 19, 24, PAPER); m.box(7, 9, 23, 17, 17, 24, (104, 146, 62)); return m
@model
def mustard_jar():
    m = Model(20, 26, 20); m.tube(10, 10, 9.6, 0, 20, (232, 184, 60)); m.speckle((232, 184, 60), (176, 120, 40), .1); m.tube(10, 10, 8.4, 20, 21, GLASS2); m.tube(10, 10, 9.4, 21, 26, (246, 206, 80)); m.box(4, 5, 17, 16, 14, 20, WHITE); m.box(6, 7, 19, 14, 12, 20, RED); return m
@model
def ketchup_top():
    """Standing on its head, so the last bit comes out."""
    m = Model(24, 46, 18); m.tube(12, 9, 6, 0, 7, WHITE, 7); d = ((m.X - 12) / 11.4) ** 2 + ((m.Z - 9) / 8.4) ** 2; m.where((d <= np.clip((m.Y - 5) * .22, 0, 1)) & (m.Y > 7), (198, 34, 36)); m.speckle((198, 34, 36), (222, 62, 54), .06)
    m.box(5, 20, 15, 19, 36, 18, WHITE); m.g[(d > 1)] = 0; m.ball(12, 28, 17.5, 4, 4.4, 1, (198, 34, 36)); m.box(11, 32, 16, 13, 34, 18, LEAF); return m
@model
def soda_can():
    m = Model(20, 34, 20); m.tube(10, 10, 8.4, 0, 2, STEEL); m.tube(10, 10, 9.6, 2, 31, (52, 160, 150)); m.tube(10, 10, 9, 31, 33, STEEL3); m.tube(10, 10, 8, 33, 34, STEEL3); m.box(8, 33, 6, 12, 34, 13, STEEL2); a = np.arctan2(m.Z - 10, m.X - 10); m.paint((m.g > 0) & (np.abs(m.Y - 16 - np.sin(a * 2) * 5) < 3.4) & (m.Y > 2) & (m.Y < 31), (250, 220, 110))
    for i in range(12): t = i * .9; m.ball(10 + np.cos(t) * 9.6, 5 + i * 2, 10 + np.sin(t) * 9.6, 1, 1, 1, WHITE)
    m.g[np.hypot(m.X - 10, m.Z - 10) > 9.7] = 0; return m
@model
def juice_box():
    m = Model(22, 52, 20); m.box(0, 0, 0, 22, 52, 20, (244, 120, 90)); m.box(0, 0, 0, 22, 4, 20, (206, 70, 62)); m.box(0, 44, 0, 22, 52, 20, WHITE); m.ball(11, 22, 20, 7.4, 7.4, 1, (250, 206, 96)); m.ball(11, 22, 20, 5.8, 5.8, 1.2, (250, 160, 70)); m.box(3, 34, 19, 19, 40, 20, WHITE); m.text("SUN", 6, 35, 19, (206, 70, 62)); return m
@model
def chili_oil():
    m = Model(20, 24, 20); m.tube(10, 10, 9.6, 0, 18, (150, 34, 26)); m.speckle((150, 34, 26), (232, 120, 50), .16); m.tube(10, 10, 8.4, 18, 19, GLASS2); m.tube(10, 10, 9.4, 19, 24, (206, 48, 40)); m.box(4, 4, 17, 16, 14, 20, (250, 220, 120)); m.art(["..g..", ".rr..", "rrr..", ".rr..", "..r.."], 7, 6, 19, {"g": LEAF, "r": RED}); return m
@model
def oil_tin():
    """Kept in the fridge because Dad once read something about it. Metal, from top to bottom."""
    G, G2, O = (214, 182, 88), (240, 214, 130), (74, 104, 50); m = Model(24, 46, 34); m.box(0, 0, 0, 24, 42, 34, O); m.box(0, 0, 0, 24, 2, 34, G); m.box(0, 40, 0, 24, 42, 34, G); m.box(0, 12, 0, 24, 13, 34, G2); m.box(0, 32, 0, 24, 33, 34, G2)
    m.tube(5, 17, 3, 42, 46, (206, 60, 50))
    for x in (0, 23):
        for y, z in ((18, 12), (22, 17), (18, 22), (26, 12), (26, 22)): m.where((((m.Y - y) / 3.6) ** 2 + ((m.Z - z) / 2.4) ** 2 < 1) & (np.abs(m.X - x - .5) < 1), (150, 176, 80)); m.where((((m.Y - y - 1) / 1.2) ** 2 + ((m.Z - z - .6) / .9) ** 2 < 1) & (np.abs(m.X - x - .5) < 1), (206, 222, 140))
        m.box(x, 14, 16, x + 1, 30, 18, OAK3)
    text_z(m, "OLIO", 23, 35, 24, G2, 1); return m
@model
def champagne():
    m = Model(22, 70, 22); G = (34, 74, 52); m.tube(11, 11, 10.4, 0, 34, G); m.where((np.hypot(m.X - 11, m.Z - 11) <= np.clip(10.4 - (m.Y - 34) * .5, 4, 10.4)) & (m.Y > 34) & (m.Y < 58), G); m.paint(m.Y > 42, (226, 186, 90)); m.speckle((226, 186, 90), (246, 216, 136), .2); m.speckle(G, (52, 100, 72), .06); m.tube(11, 11, 5.4, 58, 64, (206, 164, 112)); m.tube(11, 11, 6.4, 64, 70, (206, 164, 112)); m.speckle((206, 164, 112), (182, 138, 88), .2); m.box(4, 10, 18, 18, 24, 22, PAPER); m.box(6, 12, 21, 16, 22, 22, (226, 186, 90)); m.g[np.hypot(m.X - 11, m.Z - 11) > 10.6] = 0; return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in MODELS.items():
        if K.ONLY and name not in K.ONLY: continue
        m = f()
        if getattr(m, "solid", False):  # colours from 248 up cannot be destroyed
            m.g[m.g > 0] += 247; m.at = {k: i + 247 for k, i in m.at.items()}
        m.save(name)
