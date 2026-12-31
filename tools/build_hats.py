"""One hat for every hidden sticker.  python build_hats.py ../assets/props/hats [names...]
A voxel is 0.035 units here. The hat sits on the tip of his head: the middle of the bottom layer goes there."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/hats"])
import build_kitchen_props as K
from build_kitchen_props import Model, RED, RED2, YELLOW, YELLOW2, BLUE, BLUE2, LEAF, LEAF2, LEAF3, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, PINK, PINK2, CREAM, OAK2, OAK3

ORANGE_ = (238, 140, 52)
GOLD, GOLD2 = (244, 196, 70), (214, 160, 44)
HATS = {}
def hat(f): HATS[f.__name__] = f; return f
def dome(m, c, r, h, color, wall=2.2, y0=0):
    d = np.sqrt(((m.X - c) / r) ** 2 + ((m.Z - c) / r) ** 2 + ((m.Y - y0) / h) ** 2); q = np.sqrt(((m.X - c) / (r - wall)) ** 2 + ((m.Z - c) / (r - wall)) ** 2 + ((m.Y - y0) / (h - wall)) ** 2)
    return m.where((d <= 1) & (q > 1) & (m.Y > y0), color)


@hat
def sprout():
    """What a seed looks like after a while. A small hint."""
    m = Model(19, 17, 9); m.box(9, 0, 4, 10, 10, 5, LEAF2)
    for s in (-1, 1): m.ball(9.5 + s * 5, 12 + (s > 0), 4.5, 5, 2.6, 2.6, LEAF if s > 0 else LEAF3); m.line((9.5, 10, 4.5), (9.5 + s * 8, 13, 4.5), .6, LEAF2)
    return m
@hat
def shell():
    m = Model(19, 13, 19); a = np.arctan2(m.Z - 9.5, m.X - 9.5); dome(m, 9.5, 9.4, 12.6, (246, 228, 204)); m.g[m.Y < 3.2 + 1.8 * np.sign(np.sin(a * 6))] = 0; m.speckle((246, 228, 204), (228, 198, 162), .12); return m
@hat
def paper():
    m = Model(25, 14, 13); w = 12.4 - m.Y * .9
    m.where((np.abs(m.X - 12.5) <= w) & (np.abs(m.Z - 6.5) <= 5.6 - m.Y * .4) & (np.abs(m.Z - 6.5) > 3.8 - m.Y * .4), PAPER); m.where((np.abs(m.X - 12.5) <= 12.4) & (np.abs(m.Z - 6.5) > 4.6) & (np.abs(m.Z - 6.5) < 6.4) & (m.Y < 4), WHITE)
    m.paint((m.Y.astype(int) % 2 == 0) & (m.Y > 4) & (np.sin(m.X * 2.3 + m.Y * 5) > -.4), (150, 150, 158)); m.paint((m.Y > 1) & (m.Y < 3) & (np.abs(m.X - 12.5) < 9), (90, 90, 100)); return m
@hat
def cherry():
    m = Model(19, 24, 19); m.ball(9.5, 3, 9.5, 8.8, 4, 8.8, (255, 246, 232)); m.ball(9.5, 7, 9.5, 6.4, 3.4, 6.4, (255, 246, 232)); a = np.arctan2(m.Z - 9.5, m.X - 9.5); m.paint(np.sin(a * 5 + m.Y * .8) > .75, (244, 226, 206)); m.ball(9.5, 13, 9.5, 4.4, 4.4, 4.4, RED); m.ball(8, 15, 11.5, 1.2, 1.2, 1.2, (250, 150, 140)); m.line((9.5, 16, 9.5), (13, 23, 9.5), .7, LEAF2)
    for i in range(16): t = i * 2.4; m.paint((np.abs(m.X - 9.5 - np.cos(t) * 6) < .8) & (np.abs(m.Z - 9.5 - np.sin(t) * 6) < .8) & (m.Y > 3), [YELLOW, PINK2, BLUE, LEAF3][i % 4])
    return m
@hat
def chef():
    m = Model(23, 24, 23); m.tube(11.5, 11.5, 8.4, 0, 9, WHITE); m.tube(11.5, 11.5, 6.6, 0, 8, None)
    for i in range(6): t = i * 1.047; m.ball(11.5 + np.cos(t) * 5.6, 15, 11.5 + np.sin(t) * 5.6, 5.8, 6.4, 5.8, WHITE)
    m.ball(11.5, 18, 11.5, 6.4, 5.4, 6.4, WHITE); m.paint((m.Y < 9) & (np.sin(np.arctan2(m.Z - 11.5, m.X - 11.5) * 14) > .7), (224, 226, 232)); m.speckle(WHITE, (236, 238, 242), .1); return m
@hat
def thimble():
    m = Model(17, 17, 17); m.tube(8.5, 8.5, 8.4, 0, 2, STEEL3); m.tube(8.5, 8.5, 7.8, 2, 16, STEEL, 5.8); m.tube(8.5, 8.5, 5.4, 16, 17, STEEL3); m.g[(np.hypot(m.X - 8.5, m.Z - 8.5) < 6.2) & (m.Y < 12)] = 0; m.paint(((m.X.astype(int) + m.Y.astype(int)) % 3 == 0) & (m.Y > 6), STEEL2); return m
@hat
def bobble():
    m = Model(21, 24, 21); dome(m, 10.5, 9.6, 15, BLUE); m.paint((m.Y > 6) & (m.Y < 9), WHITE); m.paint((m.Y > 11) & (m.Y < 13), WHITE); m.where((np.hypot(m.X - 10.5, m.Z - 10.5) < 10.4) & (np.hypot(m.X - 10.5, m.Z - 10.5) > 7.8) & (m.Y < 4), (214, 226, 240)); m.paint((m.Y < 4) & (np.sin(np.arctan2(m.Z - 10.5, m.X - 10.5) * 16) > 0), WHITE); m.ball(10.5, 18.6, 10.5, 4.8, 4.8, 4.8, WHITE); m.speckle(WHITE, (206, 220, 238), .2); return m
@hat
def crown():
    m = Model(19, 13, 19); a = np.arctan2(m.Z - 9.5, m.X - 9.5); r = np.hypot(m.X - 9.5, m.Z - 9.5); m.where((r < 8.8) & (r > 7) & (m.Y < 5 + 7 * np.abs(np.cos(a * 3.5)) ** 1.6), GOLD); m.paint(m.Y < 2, GOLD2)
    for i in range(7): t = i * 2 * np.pi / 7; m.where((np.hypot(m.X - 9.5 - np.cos(t) * 8.6, m.Z - 9.5 - np.sin(t) * 8.6) < 1.3) & (np.abs(m.Y - 3.4) < 1.2), [RED, BLUE, LEAF][i % 3])
    return m
@hat
def peel():
    m = Model(19, 14, 19); dome(m, 9.5, 9.2, 10, (246, 208, 54)); m.speckle((246, 208, 54), (232, 188, 36), .22); m.ball(9.5, 10.4, 9.5, 2.6, 3, 2.6, (246, 208, 54)); m.paint((m.Y < 1), (250, 246, 220)); return m
@hat
def headband():
    m = Model(21, 9, 30); r = np.hypot(m.X - 10.5, m.Z - 19.5); m.where((r < 9.6) & (r > 7.8) & (m.Y > 3) & (m.Y < 8), (36, 36, 46)); m.paint((m.Z > 26) & (np.abs(m.X - 10.5) < 4), STEEL3)
    m.line((9, 5, 11), (6, 3, 1), 1.2, (36, 36, 46)); m.line((12, 5, 11), (14, 1, 3), 1.2, (36, 36, 46)); m.ball(10.5, 5.5, 10.6, 1.8, 1.8, 1.8, (52, 52, 66)); return m
@hat
def cap():
    m = Model(21, 7, 21); a = np.arctan2(m.Z - 10.5, m.X - 10.5); r = np.hypot(m.X - 10.5, m.Z - 10.5); m.where((r < 9.2 + .9 * np.sin(a * 18)) & (m.Y < 6), RED); m.where((r < 8.2) & (m.Y < 5), None); m.where((r < 8.4) & (m.Y > 5) & (m.Y < 7), RED); m.where((r < 5.4) & (m.Y > 6), WHITE); m.where((np.abs(m.X - 10.5) < 1.2) & (np.abs(m.Z - 10.5) < 3.6) & (m.Y > 6), RED2); return m
@hat
def propeller():
    m = Model(25, 17, 21); X = m.X - 2; d = np.sqrt(((X - 10.5) / 9.2) ** 2 + ((m.Z - 10.5) / 9.2) ** 2 + (m.Y / 10) ** 2); q = np.sqrt(((X - 10.5) / 7) ** 2 + ((m.Z - 10.5) / 7) ** 2 + (m.Y / 7.8) ** 2); a = np.degrees(np.arctan2(m.Z - 10.5, X - 10.5)) + 180
    for i, c in enumerate((RED, YELLOW, BLUE, LEAF)): m.where((d <= 1) & (q > 1) & (a.astype(int) // 45 % 4 == i), c)
    m.box(12, 9, 10, 13, 14, 11, STEEL2); m.ball(6, 14.4, 10.5, 6, 1, 1.7, YELLOW); m.ball(19, 14.4, 10.5, 6, 1, 1.7, YELLOW); m.ball(12.5, 14.4, 10.5, 1.5, 1.5, 1.5, RED); return m
@hat
def ears():
    m = Model(23, 15, 9); r = np.hypot(m.X - 11.5, m.Y + 1); m.where((r < 11) & (r > 9.2) & (m.Z > 3) & (m.Z < 6), (52, 50, 62))
    for s in (-1, 1):
        cx = 11.5 + s * 6.6; h = m.Y - 6.4; m.where((np.abs(m.X - cx) < 4.2 - h * .5) & (h > 0) & (h < 8.4) & (np.abs(m.Z - 4.5) < 2), (52, 50, 62)); m.where((np.abs(m.X - cx) < 2.4 - h * .42) & (h > .6) & (h < 6) & (m.Z > 5.2) & (m.Z < 7), PINK)
    return m
@hat
def block():
    """For ages 3 and up. He is one day old."""
    m = Model(17, 16, 17); m.box(1, 0, 1, 16, 15, 16, (240, 214, 164)); e = lambda q, w: (q < 1 + w) | (q > 16 - w)
    for A, B in ((m.X, m.Y + 1), (m.Z, m.Y + 1), (m.X, m.Z)): m.paint(e(A, 1.8) & (e(B, 1.8)), RED)
    for A, D in ((m.X, m.Z), (m.Z, m.X)):
        face = (D < 2) | (D > 15); m.paint(face & (e(A, 1.8) | (m.Y < 1.8) | (m.Y > 13.2)), RED)
        q = np.abs(A - 8.5); m.paint(face & (m.Y > 3) & (m.Y < 12) & (np.abs(q - (12 - m.Y) * .42) < 1.05), BLUE); m.paint(face & (m.Y > 5.6) & (m.Y < 7.4) & (q < 2.6), BLUE)
    top = m.Y > 14; m.paint(top & (e(m.X, 1.8) | e(m.Z, 1.8)), RED); m.paint(top & (np.hypot(m.X - 8.5, m.Z - 8.5) < 3.4), YELLOW); return m
@hat
def headphones():
    m = Model(27, 14, 11); r = np.hypot((m.X - 13.5) / 11, (m.Y - 3) / 10); m.where((r < 1) & (r > .83) & (m.Y > 3) & (np.abs(m.Z - 5.5) < 2), DARK); m.where((r <= .83) & (r > .73) & (m.Y > 6) & (np.abs(m.Z - 5.5) < 1.6), RED2)
    for s in (-1, 1):
        cx = 13.5 + s * 10; c = np.hypot(m.Y - 4.6, m.Z - 5.5); m.where((c < 4.6) & (np.abs(m.X - cx) < 2.2), RED); m.where((c < 2.8) & (np.abs(m.X - cx - s * 2.2) < 1), YELLOW); m.where((c < 4.2) & (np.abs(m.X - cx + s * 2.2) < 1), DARK)
    return m
@hat
def sock():
    """One of a pair. The other one is still looking."""
    m = Model(25, 27, 15); r = np.hypot(m.X - 9.5, m.Z - 7.5); m.where((r < 7) & (r > 5) & (m.Y < 13), WHITE); m.where((r < 7.6) & (r > 5) & (m.Y < 4), RED)
    m.ball(10, 14.5, 7.5, 6.6, 5.6, 6.4, WHITE); m.ball(14, 18, 7.5, 5.4, 4.6, 5, WHITE); m.ball(18.4, 16.4, 7.5, 4.6, 4.4, 4.6, WHITE); m.ball(20.4, 12.6, 7.5, 3.9, 4.6, 4, WHITE); a = m.Y + m.X * .7
    m.paint((m.Y > 4) & (m.X < 19) & (np.sin(a * .95) > .35), BLUE); m.paint((m.X > 17.6) & (m.Y < 13.4), RED); m.paint((m.X < 7.4) & (m.Y > 13) & (m.Y < 18), RED); return m
@hat
def rocket():
    m = Model(21, 31, 21); h = np.clip((m.Y - 4) / 24, 0, 1); r = np.hypot(m.X - 10.5, m.Z - 10.5); wide = 5.4 * np.sin(np.pi * (.30 + .70 * h)) ** .75
    m.where((r < wide) & (m.Y > 4) & (m.Y < 28), (244, 244, 248)); m.paint(m.Y > 21, RED); m.paint((m.Y > 7) & (m.Y < 9), RED)
    for i in range(3):
        t = i * 2.094 + .52; along = (m.X - 10.5) * np.cos(t) + (m.Z - 10.5) * np.sin(t); across = np.abs(-(m.X - 10.5) * np.sin(t) + (m.Z - 10.5) * np.cos(t)); m.where((across < 1) & (along > 2) & (along < 9.4 - np.abs(m.Y - 4) * .55) & (m.Y < 13), RED2)
    m.where((np.hypot(m.X - 10.5, m.Y - 16) < 2.6) & (m.Z > 10) & (r < wide + .8), BLUE); m.where((r < 2.6) & (m.Y > 2) & (m.Y <= 4), DARK); m.where((r < 2.2 - (2 - m.Y) * .5) & (m.Y <= 2), (255, 176, 60, 1)); return m
@hat
def popcorn():
    m = Model(23, 19, 21); A, B = (255, 250, 236), (244, 228, 188)
    for x, y, z, q in ((11.5, 6, 10.5, 5.6), (6, 7, 8, 4.4), (17, 7, 9, 4.6), (9, 12, 13, 4.4), (14, 13, 9, 4.6), (12, 7, 16, 4), (8, 5, 14.6, 3.6), (15.6, 6, 14, 3.8), (11, 15.4, 9.6, 3.2)): m.ball(x, y, z, q, q * .92, q, A)
    m.speckle(A, B, .16); m.paint((np.hypot(m.X - 11.5, m.Z - 10.5) < 3.4) & (m.Y < 3), YELLOW2); m.paint((m.Y > 9) & (m.Y < 11) & (np.hypot(m.X - 11, m.Z - 11) < 6), B); return m
@hat
def pin():
    """All six, in one go."""
    m = Model(13, 30, 13); r = np.interp(m.Y, [0, 2, 9, 16, 20, 24, 28, 30], [3.6, 4.6, 6.4, 4.2, 2.7, 3.7, 3.4, 1.6]); m.where(np.hypot(m.X - 6.5, m.Z - 6.5) < r, (252, 248, 240)); m.paint((m.Y > 16) & (m.Y < 18), RED); m.paint((m.Y > 19.4) & (m.Y < 21.4), RED); m.speckle((252, 248, 240), (238, 232, 220), .1); return m
@hat
def shower():
    m = Model(25, 17, 25); C, D = (150, 206, 222), (246, 250, 252); dome(m, 12.5, 11.0, 14.5, C); a = np.arctan2(m.Z - 12.5, m.X - 12.5); m.paint(np.sin(a * 11) * np.sin(m.Y * 1.1) > .62, D); r = np.hypot(m.X - 12.5, m.Z - 12.5); m.where((r < 12.2 + .5 * np.sin(a * 12)) & (r > 9.4) & (m.Y < 3), D); m.paint((m.Y > 1) & (m.Y < 2) & (r > 9), (236, 146, 122)); return m
@hat
def ducky():
    """A captain on a captain."""
    m = Model(21, 20, 23); m.ball(10.5, 5.6, 10.5, 7.6, 5.8, 9.4, YELLOW); m.line((10.5, 7, 2.6), (10.5, 11.4, .8), 2.0, YELLOW); m.ball(10.5, 13.4, 15.6, 5.2, 5.4, 5.2, YELLOW); m.ball(10.5, 12.2, 20.6, 2.6, 1.4, 2.4, ORANGE_)
    for x in (7.6, 13.4): m.ball(x, 15, 19.4, 1.0, 1.4, 1.0, BLACK)
    for x in (3.4, 17.6): m.ball(x, 6.4, 9.6, 1.6, 2.8, 5, YELLOW2)
    return m
@hat
def post():
    """Not a letter. But he has been licked by a cat, so almost."""
    m = Model(25, 18, 25); N, N2 = (44, 72, 128), (34, 56, 102); m.tube(12.5, 11.5, 9.4, 0, 8, N); m.tube(12.5, 11.5, 7.6, 0, 7, None); m.tube(12.5, 11.5, 11.0, 8, 12, N2, 10.0); m.paint((m.Y < 2), BLACK); m.where((m.Z > 17) & (m.Y < 2) & (np.hypot(m.X - 12.5, (m.Z - 15.5) * 1.05) < 9.4), BLACK)
    m.box(8, 3, 20, 17, 9, 21, PAPER); m.line((8.5, 8.5, 21), (12.5, 5.5, 21), .6, (190, 184, 170)); m.line((16.5, 8.5, 21), (12.5, 5.5, 21), .6, (190, 184, 170)); m.box(11, 5, 21, 14, 7, 22, RED); return m
@hat
def fluff():
    """It moved in by itself."""
    m = Model(21, 24, 17); A, B = (164, 160, 156), (138, 134, 131); m.ball(10.5, 5.6, 8.5, 8.6, 6.0, 7.4, A)
    for x, s in ((6.6, -1), (14.4, 1)): m.line((x, 9, 8.5), (x + s * 2.6, 21, 7.6), 2.0, A); m.line((x, 11, 9.8), (x + s * 2.3, 19, 9.2), .8, PINK)
    for x in (7.6, 13.4): m.ball(x, 7, 15.2, 1.2, 1.6, 1.0, BLACK)
    r = np.random.default_rng(3); m.speckle(A, B, .34); m.speckle(A, (190, 186, 182), .2); return m
@hat
def goggles():
    """For onions. Or for a sink."""
    m = Model(25, 12, 25); r = np.hypot(m.X - 12.5, m.Z - 12.5); m.where((r < 11.2) & (r > 9.4) & (m.Y > 3) & (m.Y < 7), (40, 44, 58))
    for x in (7.4, 17.6):
        d = np.hypot(m.X - x, m.Y - 5.4); m.where((d < 5.2) & (m.Z > 19) & (m.Z < 24), (232, 92, 60)); m.where((d < 3.9) & (m.Z > 22) & (m.Z < 25), (150, 214, 240)); m.paint((d < 3.9) & (m.Z > 24) & (np.abs(m.X - x + 1.2) + np.abs(m.Y - 6.6) < 1.6), WHITE)
    m.box(11, 4, 21, 14, 6, 23, (232, 92, 60)); return m
@hat
def flame():
    """It does not hurt. It tickles."""
    m = Model(21, 30, 21); t = np.arctan2(m.Z - 10.5, m.X - 10.5); r = np.hypot(m.X - 10.5 - 1.4 * np.sin(m.Y * .32), m.Z - 10.5); w = np.interp(m.Y, [0, 4, 9, 17, 25, 30], [6.4, 8.6, 8.2, 5.2, 2.2, 0]) * (1 + .16 * np.sin(t * 5 + m.Y * .6))
    m.where(r < w, (226, 64, 28, 1)); m.where(r < w - 1.9, (250, 138, 34, 1)); m.where((r < w * .62) & (m.Y < 19), (255, 206, 82, 1)); m.where((r > w * .62) & (r < w) & (np.sin(t * 5 + m.Y * .6) > .25), (226, 64, 28, 1)); return m
@hat
def foam():
    """Nobody has rinsed him."""
    m = Model(23, 18, 23); rr = np.random.default_rng(8)
    for x, y, z, q in ((11.5, 4, 11.5, 8.4), (6.5, 5, 8, 5), (16.5, 4.6, 8.5, 5.2), (7, 4.6, 16, 5), (16, 5, 15.6, 5.4), (11, 10, 11, 5.6), (13.6, 13.6, 10.4, 3.6)): m.ball(x, y, z, q, q * .8, q, (244, 250, 254))
    m.speckle((244, 250, 254), (206, 230, 246), .24); m.speckle((244, 250, 254), (236, 214, 244), .10)
    for _ in range(9): x, y, z = rr.uniform(3, 20), rr.uniform(6, 15), rr.uniform(3, 20); m.paint(np.sqrt((m.X - x) ** 2 + (m.Y - y) ** 2 + (m.Z - z) ** 2) < 1.7, (176, 214, 240))
    return m
@hat
def loaf():
    """Straight out of the bin."""
    m = Model(25, 15, 17); q = (np.abs(m.X - 12.5) / 12) ** 3.2 + (np.abs(m.Z - 8.5) / 8) ** 3.2; top = 13.6 - 4.6 * (np.abs(m.X - 12.5) / 12) ** 4 - 3.0 * (np.abs(m.Z - 8.5) / 8) ** 4; m.where((q < 1) & (m.Y < top), (206, 142, 74)); m.paint(m.Y < 3, (228, 178, 112)); m.speckle((206, 142, 74), (180, 116, 56), .2)
    for x in (6, 12.5, 19): m.paint((np.abs(m.X - x - (m.Z - 8.5) * .35) < 1.0) & (m.Y > top - 1.8), (246, 214, 158))
    return m
@hat
def other():
    """A piece of somebody."""
    m = Model(23, 17, 23); G, G2 = (58, 88, 40), (44, 70, 32); dome(m, 11.5, 11.0, 14.4, G, 2.4); m.speckle(G, G2, .4); a = np.arctan2(m.Z - 11.5, m.X - 11.5); r = np.hypot(m.X - 11.5, m.Z - 11.5); m.paint((m.Y < 2.4) & (r > 7.6), (206, 214, 118)); m.paint((m.Y < 1.2), (178, 190, 92)); m.box(10, 14, 10, 13, 17, 13, (120, 88, 52)); return m
@hat
def gnome():
    """He has never moved. The hat has."""
    m = Model(21, 34, 23); lean = np.clip((m.Y - 12) / 22, 0, 1) ** 1.6 * 4.6; r = np.hypot(m.X - 10.5, m.Z - 10.5 + lean); w = np.interp(m.Y, [0, 3, 12, 24, 34], [9.4, 9.2, 6.6, 3.2, .8]); m.where(r < w, RED); m.where((r < w - 2.2) & (m.Y < 9), None)
    m.paint((m.Y < 2.4), RED2); m.speckle(RED, RED2, .16); m.speckle(RED, (246, 120, 96), .05); m.paint((r > w - 1.6) & (np.sin(m.X * 1.1 + 2) * np.sin(m.Y * .7) * np.sin(m.Z * .9) > .72), (120, 146, 78)); return m
@hat
def moon():
    """It comes along wherever he goes."""
    m = Model(25, 27, 9); r = np.hypot(m.X - 12.5, m.Y - 15.5); q = np.hypot(m.X - 17.0, m.Y - 17.5); m.where((r < 10.8) & (q > 8.6) & (np.abs(m.Z - 4.5) < 2.4), (255, 236, 170, 1)); m.where((np.hypot(m.X - 6.4, m.Y - 12) < 1.7) & (r < 10.8) & (q > 8.6) & (np.abs(m.Z - 4.5) < 2.4), (236, 204, 130, 1)); m.where((np.hypot(m.X - 10.6, m.Y - 7.4) < 1.3) & (r < 10.8) & (q > 8.6) & (np.abs(m.Z - 4.5) < 2.4), (236, 204, 130, 1))
    for x, y in ((18.5, 17.5), (21.5, 11.5)): m.where((np.abs(m.X - x) + np.abs(m.Y - y) < 1.9) & (np.abs(m.Z - 4.5) < 1), (255, 250, 220, 1))
    return m
@hat
def snail():
    """Somebody else is going to be late now."""
    m = Model(13, 25, 25); r = np.hypot(m.Y - 12, m.Z - 12.5); t = np.arctan2(m.Y - 12, m.Z - 12.5); thick = np.interp(r, [0, 6, 12], [6.2, 5.0, 2.6]); A, B, C = (196, 122, 72), (150, 84, 50), (232, 178, 120); m.where((r < 11.8) & (np.abs(m.X - 6.5) < thick), A)
    s = (r / 11.8 * 2.6 - t / (2 * np.pi)) % 1.0; m.paint(s < .24, B); m.paint((s > .42) & (s < .60), C); m.speckle(A, B, .10); return m
@hat
def cupule():
    """The rest of it is going to be a tree."""
    m = Model(23, 18, 23); A, B = (150, 112, 70), (118, 84, 50); dome(m, 11.5, 11.0, 13.0, A, 2.6); a = np.arctan2(m.Z - 11.5, m.X - 11.5); m.paint((np.sin(a * 14 + (m.Y.astype(int) // 2 % 2) * np.pi) > .1) & (m.Y.astype(int) % 2 == 0), B); m.paint(m.Y < 1.6, (186, 146, 98)); m.line((11.5, 12, 11.5), (12.6, 17, 11.5), 1.3, (104, 76, 46)); return m
@hat
def bauble():
    """She says she is a decoration."""
    m = Model(21, 27, 21); r = np.sqrt((m.X - 10.5) ** 2 + (m.Y - 10) ** 2 + (m.Z - 10.5) ** 2); m.where((r < 10) & (r > 7.4) & (m.Y > 1), (206, 44, 66)); a = np.arctan2(m.Z - 10.5, m.X - 10.5); m.paint((np.abs(m.Y - 10 - 1.7 * np.sin(a * 6)) < 1.2) & (r < 10), GOLD); m.paint((np.hypot(m.X - 14.5, m.Y - 15) < 2.0) & (m.Z > 15), (255, 216, 224)); m.tube(10.5, 10.5, 3.2, 19, 22, GOLD); t = np.hypot(np.hypot(m.X - 10.5, m.Y - 23.6) - 2.2, m.Z - 10.5); m.where(t < .9, GOLD2); return m
@hat
def feather():
    """A present. It is the only one she has lost on purpose."""
    m = Model(21, 33, 21); r = np.hypot(m.X - 10.5, m.Z - 10.5); m.where((r < 9.6) & (r > 7.8) & (m.Y > 1) & (m.Y < 5), (150, 104, 62)); m.paint((m.Y > 2) & (m.Y < 4) & (np.sin(np.arctan2(m.Z - 10.5, m.X - 10.5) * 12) > 0), (222, 184, 110))
    B, B2 = (40, 42, 60), (72, 80, 118); L = np.clip((m.Y - 3) / 29, 0, 1); x0 = 10.5 + 3.4 * L ** 2; w = 4.4 * np.sin(np.pi * np.clip(L * .94 + .05, 0, 1)) ** .6 * (m.Y > 5); m.where((np.abs(m.X - x0) < w) & (np.abs(m.Z - 1.9) < .9), B); m.paint((np.abs(m.Z - 1.9) < .9) & (m.Y > 5) & (((m.Y + np.abs(m.X - x0)).astype(int) % 4) == 0) & (np.abs(m.X - x0) < w), B2); m.where((np.abs(m.X - x0) < .8) & (np.abs(m.Z - 1.9) < 1.2) & (m.Y > 2), (196, 200, 214)); return m
@hat
def miner():
    """Somebody has to go first."""
    m = Model(26, 17, 28); c, z = 13, 13; r = np.hypot((m.X - c) / 11.0, (m.Z - z) / 11.6); m.where((r ** 2 + ((m.Y - 1) / 12.5) ** 2 < 1) & (m.Y > 1), (240, 176, 44)); m.where((r ** 2 + ((m.Y - 1) / 10.6) ** 2 < .72) & (m.Y < 9), None)
    m.where((np.hypot((m.X - c) / 12.6, (m.Z - z - .8) / 13.6) < 1) & (r > .86) & (m.Y > .4) & (m.Y < 2.6), (214, 146, 30)); m.paint((np.abs(m.X - c) < 1.4) & (m.Y > 4), (250, 204, 92)); m.disc(c, 8.0, 3.6, 22.4, 26.4, (92, 96, 104)); m.disc(c, 8.0, 2.7, 26.0, 27.4, (255, 246, 196, 1)); return m
@hat
def worm():
    """He likes it up there. He can't see anything, but the air is nice."""
    m = Model(26, 20, 22); P, P2, P3 = (204, 138, 122), (184, 114, 102), (224, 166, 148); a = np.linspace(0, 5.1, 46)
    for i, q in enumerate(a): R = 7.4 - .55 * q; m.ball(13 + R * np.cos(q), 2.6 + .12 * q, 11 + R * np.sin(q), 2.5, 2.3, 2.5, P2 if i % 5 == 0 else P)
    for k in range(12): m.ball(13.6 + .15 * k, 3.4 + 1.0 * k, 11.6 + .16 * k, 2.5 - .02 * k, 2.2, 2.5 - .02 * k, P2 if k % 4 == 0 else P)
    m.speckle(P, P3, .12); m.box(12, 13, 15, 14, 14, 17, (74, 44, 44)); m.box(16, 13, 15, 18, 14, 17, (74, 44, 44)); m.box(12, 10, 15, 18, 12, 17, (246, 240, 230)); m.tube(15.4, 13.2, 3.3, 16, 19, (206, 58, 52)); m.paint((m.Y > 16) & (m.Y < 17.4) & (np.sin(np.arctan2(m.Z - 13.2, m.X - 15.4) * 9) > 0), (246, 240, 230)); return m
@hat
def tree():
    """It started as a stone."""
    m = Model(26, 30, 26); c = 13; m.tube(c, c, 2.0, 0, 14, (128, 98, 70), 1.4); m.tube(c, c, 3.6, 0, 1.6, (128, 98, 70), 2.4); r = np.sqrt(((m.X - c) / 11.0) ** 2 + ((m.Y - 19.5) / 9.4) ** 2 + ((m.Z - c) / 11.0) ** 2) + .10 * np.sin(m.X * 1.1) * np.sin(m.Y * 1.3) * np.sin(m.Z * 1.2); m.where(r < 1, (74, 132, 56)); m.paint((m.Y > 22) & (r < 1), (112, 170, 72)); m.speckle((74, 132, 56), (56, 108, 48), .25); m.speckle((112, 170, 72), (140, 194, 88), .22)
    for x, y, z in ((3.6, 15, 17), (13, 13, 23.4), (22, 16, 15), (18, 12.6, 20), (8, 12.6, 5), (19, 20, 4.4), (6, 21, 21.4)): m.ball(x, y, z, 1.6, 2.1, 1.6, (44, 70, 34))
    return m
@hat
def halo():
    m = Model(21, 15, 21); r = np.hypot(np.hypot(m.X - 10.5, m.Z - 10.5) - 8, m.Y - 13); m.where(r < 1.7, (255, 226, 120, 1)); return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in HATS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
