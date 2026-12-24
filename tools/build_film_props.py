"""What stands around in the opening film: the shopping, and a proper breakfast.
python build_film_props.py ../assets/props/film [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/film"])
import build_kitchen_props as K
from build_kitchen_props import Model, RED, RED2, YELLOW, YELLOW2, ORANGE, BLUE, BLUE2, TEAL, NAVY, SKY, LEAF, LEAF2, LEAF3, WHITE, PAPER, BLACK, DARK, STEEL, STEEL2, STEEL3, PINK, PINK2, OAK, OAK2, OAK3, WALNUT, WALNUT2, CREAM, CREAM2, BRASS, BRASS2, GLASS, GLASS2, BREAD, BREAD2

rng = np.random.default_rng(12)
KRAFT, KRAFT2, KRAFT3 = (196, 152, 104), (178, 134, 88), (212, 170, 122)
GREEN, GREEN2, PEEL = (176, 204, 92), (210, 224, 132), (72, 108, 46)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f
def printed(m, words, x, y, rgb):
    """Letters that follow the round front of a thing."""
    t = Model(m.x, m.y, m.z); t.text(words, x, y, 0, rgb, 1, m.z); m.paint((t.g > 0) & (m.Z > m.z * .5), rgb); return m


@model
def groceries():
    """A full paper bag. There is a free place at the front, on the right: guess for whom."""
    m = Model(40, 72, 28); y = m.Y
    lean = np.sin(y * .5 + m.X * .7) * .35
    out = (np.abs(m.X - 20) < 17 + lean) & (np.abs(m.Z - 14) < 11.4 + lean) & (y < 42 + np.sin(m.X * .9) * 1.2)
    ins = (np.abs(m.X - 20) < 15.4) & (np.abs(m.Z - 14) < 9.8) & (y > 2)
    m.where(out & ~ins, KRAFT); m.where(ins & (y < 33), KRAFT2)
    m.paint((np.abs(np.abs(m.X - 20) - (6 + y * .06)) < .7) & (y < 40), KRAFT2); m.paint((y > 38) & (np.sin(m.X * 1.7) > .5), KRAFT3); m.speckle(KRAFT, KRAFT3, .10)
    # bread, leek, milk
    m.line((9, 28, 9), (5, 66, 6), 4.2, BREAD); b = m.g == m.c(BREAD); m.g[b & (np.sin(y * .62 + m.X * .4) > .93)] = m.c(CREAM); m.g[b & (np.sin(y * .62 + m.X * .4) < -.8)] = m.c(BREAD2)
    m.line((17, 28, 8), (19, 56, 7), 2.4, WHITE); l = m.g == m.c(WHITE); m.g[l & (y > 40)] = m.c((196, 224, 150)); m.g[l & (y > 47)] = m.c(LEAF)
    for x, z, r in ((15, 4, 1.2), (19, 9, 1.4), (24, 5, 1.2), (21, 3, 1.0)): m.line((19, 53, 7), (x, 69, z), r, LEAF if r > 1.1 else LEAF2)
    m.box(26, 28, 4, 35, 52, 13, WHITE); m.box(26, 40, 4, 35, 46, 13, BLUE); m.box(27, 52, 6, 34, 55, 11, WHITE); m.box(28, 55, 8, 33, 57, 9, BLUE2)
    for x, z in ((8, 19), (14, 21)): m.ball(x, 35, z, 4.4, 4.2, 4.2, RED); m.box(x - 1, 39, z - 1, x + 1, 40, z + 1, LEAF2)
    return m
@model
def salt():
    m = Model(14, 27, 14); m.tube(7, 7, 6.2, 0, 18, GLASS2, 5.0); m.tube(7, 7, 5.2, 1, 12, WHITE, 4.8); m.tube(7, 7, 5.4, 18, 22, STEEL2); m.ball(7, 22, 7, 5.6, 4.4, 5.6, STEEL)
    for x, z in ((7, 7), (4, 7), (10, 7), (7, 4), (7, 10)): m.paint((m.X.astype(int) == x - 1) & (m.Z.astype(int) == z - 1) & (m.Y > 23), BLACK)
    return printed(m, "S", 6, 5, BLUE2)
@model
def pepper():
    """A mill, turned from one piece of walnut."""
    m = Model(16, 46, 16); r = np.interp(m.Y, [0, 3, 6, 14, 22, 28, 30, 34, 39, 42], [6.8, 6.6, 5.2, 4.0, 4.6, 6.0, 4.0, 6.2, 5.6, 2.0]); m.where(((m.X - 8) ** 2 + (m.Z - 8) ** 2 <= r * r) & (m.Y < 42), WALNUT); m.speckle(WALNUT, WALNUT2, .22)
    m.tube(8, 8, 6.4, 28, 30, BRASS2); m.tube(8, 8, 6.9, 2, 4, BRASS); m.ball(8, 43.4, 8, 2.2, 2.4, 2.2, BRASS2); return m
@model
def egg_cup():
    """Boiled, four and a half minutes, with a hat on so it stays warm."""
    m = Model(18, 36, 18); m.tube(9, 9, 6.6, 0, 2, SKY); m.tube(9, 9, 2.4, 2, 6, SKY); m.tube(9, 9, 3.4, 6, 13, SKY, 7.4); m.tube(9, 9, 7.4, 13, 14, WHITE); m.ball(9, 16, 9, 6.2, 8.6, 6.2, (246, 222, 192))
    hat = (((m.X - 9) / 7.0) ** 2 + ((m.Y - 17) / 11.0) ** 2 + ((m.Z - 9) / 7.0) ** 2 <= 1) & (m.Y > 18); m.where(hat, RED); m.paint(hat & (m.Y.astype(int) % 4 < 2) & (m.Y > 21), WHITE); m.where((np.hypot(m.X - 9, m.Z - 9) < 7.6) & (m.Y > 18) & (m.Y < 21), RED2); m.ball(9, 30.5, 9, 3.2, 3.2, 3.2, WHITE); return m
@model
def butter_dish():
    m = Model(36, 15, 22); m.box(1, 0, 1, 35, 2, 21, WHITE); m.box(0, 1, 0, 36, 3, 22, WHITE); m.box(0, 2, 0, 36, 3, 22, BLUE); m.box(1, 2, 1, 35, 3, 21, WHITE); m.box(6, 3, 5, 29, 11, 17, (250, 220, 110)); m.box(26, 7, 5, 29, 11, 17, None); m.box(6, 10, 5, 26, 11, 17, (254, 232, 146)); return m
def bread(bite=False):
    m = Model(34, 9, 34); shape = (np.abs(m.X - 17) < 15) & (m.Z > 6) & (m.Z < 33) | (np.hypot((np.abs(m.X - 17) - 8) / 8.6, (m.Z - 8) / 7.2) < 1)
    m.where(shape & (m.Y < 4), BREAD2); inner = shape & (np.abs(m.X - 17) < 13.2) & (m.Z > 3.6) & (m.Z < 31); m.where(inner & (m.Y < 4) & (m.Y > 2.4), (238, 200, 136)); m.speckle((238, 200, 136), BREAD, .22)
    lump = 4.8 + np.sin(m.X * .7) * .9 + np.sin(m.Z * .9 + m.X * .3) * .9; top = (np.abs(m.X - 17) < 12.4) & (m.Z > 4.6) & (m.Z < 30) & inner; m.where(top & (m.Y >= 4) & (m.Y < lump), GREEN); m.speckle(GREEN, GREEN2, .3)
    for i in range(4):  # slices, like a fan
        c = 8.5 + i * 5.6; m.where((np.abs(m.X - c - (m.Z - 17) * .12) < 1.9) & (np.abs(m.Z - 17) < 9.5 - abs(i - 1.5)) & (m.Y > 4) & (m.Y < 7.4), GREEN2); m.where((np.abs(m.X - c - 1.9 - (m.Z - 17) * .12) < .7) & (np.abs(m.Z - 17) < 9.5 - abs(i - 1.5)) & (m.Y > 4) & (m.Y < 7.4), PEEL)
    for _ in range(26): x, z = rng.integers(6, 28), rng.integers(6, 28); m.paint((m.X.astype(int) == x) & (m.Z.astype(int) == z) & (m.Y > 5), BLACK if rng.random() < .6 else RED)
    if bite:
        for x, z, r in ((30, 6, 7.5), (24, 1, 6.5), (34, 13, 5.5)): m.where(np.hypot(m.X - x, m.Z - z) < r, None)
    return m
@model
def toast(): return bread()
@model
def toast_bitten(): return bread(True)
@model
def board():
    m = Model(74, 5, 44); m.box(0, 0, 0, 60, 5, 44, OAK); m.box(60, 0, 15, 74, 5, 29, OAK); m.where((np.hypot(m.X - 68, m.Z - 22) < 3.2), None); m.box(3, 4, 3, 57, 5, 41, OAK2); m.box(5, 4, 5, 55, 5, 39, OAK); m.grain(OAK, OAK2, 0, .3, 13)
    for x, z in ((14, 20), (26, 31), (33, 12), (44, 26)): m.line((x, 4.6, z), (x + 9, 4.6, z + 3), .6, OAK3)
    for x, z in ((0, 0), (0, 41), (57, 0), (57, 41)): m.g[x:x + 3, :, z:z + 3] = 0
    return m
@model
def knife():
    """The handle lies at x 0 to 20, the edge looks down."""
    m = Model(62, 11, 4); m.box(0, 5, 0, 20, 10, 4, (62, 48, 44)); m.box(0, 5, 1, 20, 10, 3, (84, 66, 58)); m.box(19, 4, 0, 22, 11, 4, STEEL2)
    for x in (4, 10, 16): m.box(x, 7, 0, x + 1, 8, 4, BRASS2)
    edge = np.clip((m.X - 38) * .30, 0, None); m.where((m.X > 22) & (m.Y > edge * .55) & (m.Y < 10.5 - np.clip(m.X - 44, 0, None) ** 2 * .022) & (np.abs(m.Z - 2) < 1), STEEL3); m.paint((m.X > 22) & (m.Y < edge * .55 + 2), WHITE); m.paint((m.X > 22) & (m.Y > 8), STEEL); return m
@model
def napkin():
    m = Model(30, 2, 30); m.box(0, 0, 0, 30, 1, 30, WHITE); c = ((m.X.astype(int) // 3) + (m.Z.astype(int) // 3)) % 2 == 0; m.paint((m.X.astype(int) // 3 % 2 == 0) & (m.Z.astype(int) // 3 % 2 == 0), RED); m.paint(((m.X.astype(int) // 3 % 2 == 0) ^ (m.Z.astype(int) // 3 % 2 == 0)), (238, 160, 150)); return m
@model
def mug():
    """World's best."""
    m = Model(29, 24, 22); m.tube(11, 11, 10.2, 0, 23, WHITE); m.tube(11, 11, 8.6, 2, 24, None); m.tube(11, 11, 8.6, 2, 19, (92, 58, 40)); m.where((np.abs(np.hypot(m.X - 21, m.Y - 12) - 6) < 1.5) & (np.abs(m.Z - 11) < 1.8) & (m.X > 20.4), WHITE)
    m.paint(m.Y < 3, SKY)
    for row, line in enumerate(("X...X.XXX.X...X", "XX.XX.X.X.XX.XX", "X.X.X.X.X.X.X.X", "X...X.X.X.X...X", "X...X.XXX.X...X")):  # with M's that are wide enough
        for col, dot in enumerate(line):
            if dot == "X": m.paint((m.X.astype(int) == col + 4) & ((m.Y.astype(int) - 9) // 1 == 5 - row) & (m.Z > 11), RED)
    return m
@model
def juice():
    m = Model(14, 24, 14); m.tube(7, 7, 6.2, 0, 24, GLASS2); m.tube(7, 7, 5.0, 2, 24, None); m.tube(7, 7, 5.0, 2, 18, ORANGE); m.paint((m.Y > 2) & (m.Y < 18), ORANGE); m.speckle(ORANGE, (246, 166, 80), .15); m.paint((m.Y > 16) & (m.Y < 18), (252, 196, 116)); return m


@model
def bowl():
    """For what is left. Guess of whom."""
    m = Model(40, 18, 40); r = np.hypot(m.X - 20, m.Z - 20); out = 10.0 + 9.4 * np.clip(m.Y / 18, 0, 1) ** .55
    m.where((r < out) & (m.Y > 1), WHITE); m.where((r < out - 2.2) & (m.Y > 3), None); m.where((r < 9.5) & (m.Y < 2), WHITE)
    m.paint((m.Y > 13.2) & (m.Y < 15.2) & (r > out - 1.6), BLUE); m.paint((m.Y > 10.6) & (m.Y < 11.6) & (r > out - 1.6), SKY); return m


@model
def bowl_empty():
    """The same bowl, one night later. Somebody climbed out of it."""
    m = bowl(); r = np.hypot(m.X - 20, m.Z - 20); out = 10.0 + 9.4 * np.clip(m.Y / 18, 0, 1) ** .55; G, G2, G3 = (150, 176, 78), (128, 154, 58), (178, 196, 104); n = np.random.default_rng(5).random(m.X.shape)
    m.where((r < out - 2.2) & (m.Y > 2) & (m.Y < 4.4), G); m.paint((r < out - 1.4) & (r > out - 3.4) & (m.Y < 9.5) & (n < .55), G2); a = np.arctan2(m.Z - 20, m.X - 20)
    m.paint((np.abs(a) < .26) & (m.Y > 4) & (r > out - 3.4) & (n < .92), G); m.where((np.abs(m.Z - 17.5) < 1.6) & (m.Y > 16) & (m.X > 34), G); m.where((np.abs(m.Z - 23) < 1.6) & (m.Y > 16) & (m.X > 34), G); m.speckle(G, G3, .2); m.speckle(G, G2, .2); return m


@model
def teaspoon():
    """The bowl is at the top, and hollow towards us. It is the last thing one half of him ever wanted to see."""
    m = Model(22, 88, 14); across = np.interp(m.Y, [57, 66, 73, 80, 88], [9.2, 10.2, 10.5, 9.8, 8.4]); q = ((m.X - 11) / across) ** 2 + ((m.Y - 72.6) / 15.2) ** 2
    deep = 9.0 - 6.6 * np.clip(1 - q, 0, 1) ** .62; m.where((q < 1) & (m.Z > deep) & (m.Z < deep + 2.0), STEEL2); m.paint((q < 1) & (q > .80), STEEL3); m.paint((q < .5) & (m.X < 9) & (m.Y > 72), STEEL); m.paint((q < .3) & (m.X < 8) & (m.Y > 75), STEEL3); m.paint((q < .7) & (m.X > 14) & (m.Y < 74), (134, 140, 150))
    wide = np.interp(m.Y, [0, 2, 8, 22, 46, 56, 62], [2.6, 4.0, 4.6, 3.4, 1.9, 2.0, 3.0]); back = np.interp(m.Y, [0, 12, 30, 48, 56, 62], [9.6, 8.4, 6.8, 7.4, 9.4, 9.2])
    m.where((m.Y < 60) & (np.abs(m.X - 11) < wide) & (np.abs(m.Z - back) < 1.25), STEEL2); m.paint((m.Y < 60) & (np.abs(m.X - 11) > wide - 1.1), (142, 148, 158)); m.paint((m.Y < 58) & (np.abs(m.X - 10.4) < .7) & (m.Y > 24), STEEL3); m.paint((m.Y < 24) & (m.Y > 3) & (np.abs(m.X - 11) < 1) & (m.Z > back), STEEL2)
    for x, y in ((9, 12), (12, 12), (8, 11), (9, 11), (10, 11), (11, 11), (12, 11), (13, 11), (9, 10), (10, 10), (11, 10), (12, 10), (10, 9), (11, 9)): m.paint((m.X.astype(int) == x) & (m.Y.astype(int) == y) & (m.Z > 7), BRASS2)  # a heart, of all things
    return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in MODELS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
