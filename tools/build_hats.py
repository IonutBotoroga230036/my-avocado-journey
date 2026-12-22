"""One hat for every hidden sticker.  python build_hats.py ../assets/props/hats [names...]
A voxel is 0.035 units here. The hat sits on the tip of his head: the middle of the bottom layer goes there."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/hats"])
import build_kitchen_props as K
from build_kitchen_props import Model, RED, RED2, YELLOW, YELLOW2, BLUE, BLUE2, LEAF, LEAF2, LEAF3, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, PINK, PINK2, CREAM, OAK2, OAK3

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
def halo():
    m = Model(21, 15, 21); r = np.hypot(np.hypot(m.X - 10.5, m.Z - 10.5) - 8, m.Y - 13); m.where(r < 1.7, (255, 226, 120, 1)); return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in HATS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
