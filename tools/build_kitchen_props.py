"""Everything that makes the kitchen look lived in: things on the walls, on the counters and on the floor.
python build_kitchen_props.py ../assets/props/fine [names...]

Same rules as build_props.py: x right, y up, the front faces +z. What hangs on a wall touches it at z = 0.
Open any result in MagicaVoxel to repaint it, or change the code here and run it again."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from voxio import write_vox

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/props/fine"
ONLY = sys.argv[2:]
rng = np.random.default_rng(21)

F = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", """010101111101101 110101110101110 011100100100011 110101101101110 111100110100111 111100110100100 011100101101011
101101111101101 111010010010111 001001001101010 101101110101101 100100100100111 101111111101101 110101101101101 010101101101010 110101110100100 010101101110011 110101110101101
011100010001110 111010010010010 101101101101111 101101101101010 101101111111101 101101010101101 101101010010010 111001010100111
111101101101111 010110010010111 110001010100111 110001010001110 101101111001001 111100110001110 011100111101111 111001010010010 111101111101111 111101111001110""".split()))
OAK, OAK2, OAK3, WALNUT, WALNUT2 = (206, 154, 100), (188, 136, 84), (146, 100, 60), (98, 64, 42), (122, 82, 54)
CREAM, CREAM2, SAGE, SAGE2, SAGE3 = (240, 230, 208), (218, 205, 178), (138, 170, 134), (106, 138, 104), (160, 190, 152)
STONE, STONE2, STEEL, STEEL2, STEEL3 = (82, 88, 100), (112, 119, 131), (184, 192, 200), (116, 124, 134), (212, 218, 224)
BLACK, DARK, WHITE, PAPER = (36, 36, 42), (58, 58, 68), (247, 247, 243), (250, 246, 232)
RED, RED2, YELLOW, YELLOW2, ORANGE = (210, 68, 56), (164, 46, 42), (242, 194, 74), (214, 160, 48), (234, 134, 54)
BLUE, BLUE2, TEAL, TEAL2, NAVY, SKY = (72, 124, 186), (52, 96, 152), (62, 152, 152), (42, 116, 120), (44, 62, 96), (120, 180, 226)
LEAF, LEAF2, LEAF3, TERRA, TERRA2, SOIL = (86, 152, 72), (58, 116, 56), (132, 188, 92), (198, 108, 74), (164, 84, 58), (80, 56, 44)
PINK, PINK2, BRASS, BRASS2, ROPE, ROPE2, CORK, CORK2 = (240, 168, 178), (222, 130, 146), (206, 168, 92), (236, 204, 132), (208, 188, 148), (184, 162, 122), (206, 164, 112), (182, 138, 88)
GLASS, GLASS2, BREAD, BREAD2, SKIN, SKIN2, HAIR, HAIR2 = (198, 226, 230), (224, 240, 242), (214, 158, 88), (178, 118, 58), (238, 190, 152), (220, 164, 126), (92, 58, 40), (70, 42, 30)


class Model:
    """A block of voxels with its own palette. Colours are plain (r, g, b)."""
    def __init__(self, x, y, z):
        self.g = np.zeros((x, y, z), np.uint8); self.at = {}; self.x, self.y, self.z = x, y, z
        self.X, self.Y, self.Z = np.indices((x, y, z)).astype(np.float32) + 0.5
    def c(self, rgb):
        if rgb is None: return 0
        if rgb not in self.at: self.at[rgb] = len([k for k in self.at if len(k) == 3]) + 1 if len(rgb) == 3 else 240 + len([k for k in self.at if len(k) > 3])
        return self.at[rgb]
    def box(self, x0, y0, z0, x1, y1, z1, rgb): self.g[max(x0, 0):max(x1, 0), max(y0, 0):max(y1, 0), max(z0, 0):max(z1, 0)] = self.c(rgb); return self
    def where(self, mask, rgb): self.g[mask] = self.c(rgb); return self
    def paint(self, mask, rgb): self.g[mask & (self.g > 0)] = self.c(rgb); return self  # only what is already there
    def tube(self, cx, cz, r, y0, y1, rgb, r2=None):  # standing
        rr = r if r2 is None else r + (r2 - r) * np.clip((self.Y - y0) / max(y1 - y0, 1), 0, 1)
        return self.where(((self.X - cx) ** 2 + (self.Z - cz) ** 2 <= rr * rr) & (self.Y > y0) & (self.Y < y1), rgb)
    def disc(self, cx, cy, r, z0, z1, rgb): return self.where(((self.X - cx) ** 2 + (self.Y - cy) ** 2 <= r * r) & (self.Z > z0) & (self.Z < z1), rgb)  # facing you
    def roll(self, cy, cz, r, x0, x1, rgb): return self.where(((self.Y - cy) ** 2 + (self.Z - cz) ** 2 <= r * r) & (self.X > x0) & (self.X < x1), rgb)  # lying on its side
    def ball(self, cx, cy, cz, rx, ry, rz, rgb): return self.where(((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2 + ((self.Z - cz) / rz) ** 2 <= 1, rgb)
    def line(self, a, b, r, rgb):
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = d @ d + 1e-6
        t = np.clip(((self.X - a[0]) * d[0] + (self.Y - a[1]) * d[1] + (self.Z - a[2]) * d[2]) / L, 0, 1)
        return self.where((self.X - a[0] - d[0] * t) ** 2 + (self.Y - a[1] - d[1] * t) ** 2 + (self.Z - a[2] - d[2] * t) ** 2 <= r * r, rgb)
    def text(self, words, x, y, z, rgb, size=1, z1=None):
        for ch in words:
            for k, on in enumerate(F.get(ch, "0" * 15)):
                if on == "1":
                    px, py = x + (k % 3) * size, y + (4 - k // 3) * size
                    self.box(px, py, z, px + size, py + size, (z1 or z + 1), rgb)
            x += 4 * size
        return self
    def grain(self, base, alt, axis=0, share=0.33, period=9):
        idx = np.argwhere(self.g == self.c(base)); a, b = [i for i in range(3) if i != axis]
        key = (idx[:, a] // 2) * 31 + (idx[:, b] // 2) * 17 + idx[:, axis] // period * 7
        self.g[tuple(idx[np.random.default_rng(5).random(4096)[key % 4096] < share].T)] = self.c(alt); return self
    def speckle(self, base, alt, share=0.12):
        idx = np.argwhere(self.g == self.c(base)); self.g[tuple(idx[rng.random(len(idx)) < share].T)] = self.c(alt); return self
    def bevel(self):
        """Takes away the voxels on outer edges, where the thing is at least four voxels thick."""
        s = self.g > 0; side = {}
        def sh(a, axis, by):
            out = np.zeros_like(a); p = [slice(None)] * 3; q = [slice(None)] * 3
            if by > 0: p[axis] = slice(0, -by); q[axis] = slice(by, None)
            else: p[axis] = slice(-by, None); q[axis] = slice(0, by)
            out[tuple(p)] = a[tuple(q)]; return out
        for axis in range(3):
            for w in (1, -1): side[axis, w] = s & ~sh(s, axis, w) & sh(s, axis, -w) & sh(s, axis, -2 * w) & sh(s, axis, -3 * w)
        gone = np.zeros_like(s)
        for a in range(3):
            for b in range(a + 1, 3):
                for wa in (1, -1):
                    for wb in (1, -1): gone |= side[a, wa] & side[b, wb]
        gone[:, 0, :] = False; self.g[gone] = 0; return self
    def art(self, rows, x, y, z, key, size=1):
        """Draws a little picture from text, first row on top."""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in key: self.box(x + i * size, y + (len(rows) - 1 - j) * size, z, x + (i + 1) * size, y + (len(rows) - j) * size, z + 1, key[ch])
        return self
    def save(self, name):
        n = write_vox(f"{OUT}/{name}.vox", self.g, {i: k[:3] for k, i in self.at.items()}); print(f"{name:16s} {str(self.g.shape):18s} {n:7d}  {len(self.at)} colours")


MODELS = {}
def model(f): MODELS[f.__name__] = f; return f


# ---------------------------------------------------------------- on the walls
def frame(w, h, outer, inner, deep=4, b=3):
    m = Model(w + 2 * b, h + 2 * b, deep); m.box(0, 0, 0, w + 2 * b, h + 2 * b, deep, outer); m.box(b - 1, b - 1, 0, w + b + 1, h + b + 1, deep, inner); m.box(b, b, 2, w + b, h + b, deep, None)
    return m


@model
def photo_family():
    m = frame(30, 24, WALNUT, OAK2); b = 3
    m.box(b, b, 0, 33, 27, 2, SKY); m.box(b, b, 1, 33, 10, 2, LEAF3); m.speckle(LEAF3, LEAF, .3); m.box(21, 21, 1, 30, 23, 2, WHITE); m.box(23, 23, 1, 28, 24, 2, WHITE)
    # Mom, and somebody small with a missing tooth
    m.box(8, b, 1, 18, 11, 2, TEAL); m.box(9, 11, 1, 17, 19, 2, SKIN); m.box(8, 16, 1, 18, 21, 2, HAIR); m.box(10, 12, 1, 16, 17, 2, SKIN); m.box(8, 11, 1, 10, 17, 2, HAIR); m.box(11, 21, 1, 15, 24, 2, HAIR)
    for x in (11, 14): m.box(x, 14, 1, x + 1, 15, 2, BLACK)
    m.box(12, 12, 1, 14, 13, 2, RED)
    m.box(20, b, 1, 28, 7, 2, YELLOW); m.box(21, 7, 1, 27, 13, 2, SKIN); m.box(20, 11, 1, 28, 15, 2, HAIR2); m.box(21, 15, 1, 27, 16, 2, HAIR2)
    for x in (22, 25): m.box(x, 9, 1, x + 1, 11, 2, BLACK)
    m.box(22, 8, 1, 26, 9, 2, WHITE); m.box(24, 8, 1, 25, 9, 2, RED2); return m


@model
def photo_cat():
    """The cat, last Christmas. It has not forgiven anybody."""
    m = frame(22, 26, BRASS, BRASS2); b = 3
    m.box(b, b, 0, 25, 29, 2, (150, 44, 48)); m.speckle((150, 44, 48), (172, 58, 60), .2)
    key = {"k": (44, 44, 54), "K": (64, 64, 78), "w": WHITE, "p": PINK, "g": (150, 214, 90), "b": BLACK, "r": RED, "R": RED2, "y": YELLOW}
    m.art(["..........ww........", ".........rrww.......", "........rrrrr.......", "......rrrrrrrr......", ".....rrrrrrrrrr.....", "....wwwwwwwwwwww....", "..kkwwwwwwwwwwwwkk..", "..kpkkkkkkkkkkkkpk..", "..kkkkkkkkwkkkkkkk..", "..kkggggkkkkggggkk..",
           "..kkggbgkwwkgbggkk..", "..kkkggkkwwkkggkkk..", "..kkkkkwwppwwkkkkk..", "...kkkwwwbbwwwkkk...", "...kkkwwbwwbwwkkk...", "....kkkwwwwwwkkk....", "......ryyyyyyr......", ".....kkkwwwwkkk.....", "....kkkkwwwwkkkk....", "....kkkkkwwkkkkk...."], 4, 5, 1, key); return m


@model
def photo_sea():
    m = frame(30, 22, WHITE, STEEL3); b = 3
    m.box(b, b, 0, 33, 25, 2, (178, 220, 240)); m.box(b, b, 1, 33, 14, 2, (64, 144, 190)); m.box(b, b, 1, 33, 8, 2, (240, 214, 154)); m.speckle((64, 144, 190), (112, 184, 214), .16); m.speckle((240, 214, 154), (224, 194, 130), .2)
    m.disc(27.5, 20.5, 2.6, 1, 2, YELLOW); m.box(12, 5, 1, 13, 16, 2, OAK3)
    for i in range(6): m.box(6 + i, 16 + i // 2, 1, 19 - i, 17 + i // 2, 2, RED if i % 2 else WHITE)
    m.box(21, 4, 1, 27, 6, 2, TEAL); m.box(19, 5, 1, 21, 7, 2, SKIN); m.box(18, 6, 1, 21, 8, 2, YELLOW2); return m


@model
def print_avocado():
    """An old plate from a plant book. He would be flattered."""
    m = frame(38, 50, WALNUT, WALNUT2); b = 3; paper = (238, 226, 196)
    m.box(b, b, 0, 41, 53, 2, paper); m.speckle(paper, (228, 214, 180), .16)
    m.line((10, 48, 1), (30, 34, 1), .9, OAK3)
    for x, y, a in ((12, 46, .5), (18, 45, 1.3), (20, 38, -.5), (28, 40, 1.0), (31, 33, .1)):
        for t in np.linspace(0, 1, 30):
            w = 2.7 * np.sin(np.pi * t); px, py = x + np.cos(a) * t * 11, y + np.sin(a) * t * 7
            for k in np.arange(-w, w, .5): m.box(int(px - np.sin(a) * k), int(py + np.cos(a) * k), 1, int(px - np.sin(a) * k) + 1, int(py + np.cos(a) * k) + 1, 2, LEAF2 if abs(k) < .5 else LEAF)
    def pear(cx, cy, s, col): m.where((((m.X - cx) / (6.2 * s * (1 - .30 * np.clip((m.Y - cy) / (9 * s), -.6, 1)))) ** 2 + ((m.Y - cy) / (9 * s)) ** 2 <= 1) & (m.Z > 1) & (m.Z < 2), col)
    pear(13, 20, 1, (52, 92, 48)); pear(13.5, 20.4, .86, (74, 122, 58)); pear(29, 19, 1, (52, 92, 48)); pear(29, 19, .87, (150, 190, 84)); pear(29, 19, .72, (226, 226, 150)); m.disc(29, 16.4, 3, 1, 2, (142, 88, 46)); m.disc(28.2, 17.2, 1, 1, 2, (186, 130, 78))
    for x0, x1, y in ((10, 34, 7), (15, 29, 5)): m.box(x0, y, 1, x1, y + 1, 2, (120, 100, 80)); m.box(x0 + 5, y, 1, x0 + 6, y + 1, 2, paper); m.box(x1 - 7, y, 1, x1 - 6, y + 1, 2, paper)
    return m


@model
def calendar():
    m = Model(40, 58, 3); m.box(0, 0, 0, 40, 58, 2, PAPER); m.box(0, 28, 0, 40, 58, 2, (142, 196, 206)); m.box(0, 28, 1, 40, 37, 2, (112, 170, 96)); m.speckle((112, 170, 96), LEAF, .3)
    # the picture of the month: toast, with a friend on it
    m.box(11, 33, 1, 29, 47, 2, BREAD2); m.box(12, 34, 1, 28, 47, 2, BREAD); m.disc(16, 46, 4, 1, 2, BREAD2); m.disc(24, 46, 4, 1, 2, BREAD2); m.disc(16, 46, 3.2, 1, 2, BREAD); m.disc(24, 46, 3.2, 1, 2, BREAD)
    for i, x in enumerate(range(14, 26, 2)): m.box(x, 36, 1, x + 2, 45, 2, (168, 204, 96) if i % 2 else (140, 182, 74))
    m.box(0, 27, 0, 40, 28, 3, RED); m.box(0, 55, 0, 40, 58, 3, RED)
    for x in range(3, 38, 4): m.box(x, 56, 2, x + 1, 58, 3, STEEL)
    return m


@model
def drawing_cat():
    """By the same artist. The teeth are to scale."""
    m = Model(48, 40, 3); m.box(0, 0, 0, 48, 40, 1, PAPER); r = np.random.default_rng(2); ink, eye, red, blue = (52, 50, 62), (126, 196, 74), (222, 74, 84), (120, 180, 226)
    def dot(x, y, c, s=2): m.box(max(int(round(x)), 1), max(int(round(y)), 1), 0, min(int(round(x)) + s, 47), min(int(round(y)) + s, 39), 1, c)
    for a in np.arange(0, 6.3, .06): dot(23 + 14 * np.cos(a) + r.uniform(-.5, .5), 19 + 11 * np.sin(a) + r.uniform(-.5, .5), ink)
    for k in range(150): a, s = r.uniform(0, 6.3), r.uniform(0, 1) ** .5; dot(23 + 12 * s * np.cos(a), 19 + 9.5 * s * np.sin(a), ink)
    for s in (-1, 1): [dot(23 + s * (7 + k * .9) + (0 if k < 5 else -s * (k - 5) * 1.4), 28 + (k if k < 5 else 9 - k), ink, 3) for k in range(9)]; [dot(23 + s * 5 + x, 20 + y, eye, 1) for x in range(-2, 4) for y in range(-1, 5)]; [dot(23 + s * 5 + 1, 20 + y, ink, 1) for y in range(0, 4)]; [dot(23 + s * (9 + k), 16 + (k // 3) * s * 0 + j * 2, blue, 1) for k in range(12) for j in (0, 1)]
    for x in range(14, 33): dot(x, 12, red, 2)
    for i, x in enumerate(range(15, 32, 3)): dot(x, 11 if i % 2 else 13, WHITE, 2)
    m.text("NO", 38, 32, 0, red); [m.box(x, y, 1, x + 7, y + 4, 2, (216, 222, 196)) for x, y in ((0, 36), (41, 36), (0, 0), (41, 0))]; return m


@model
def key_rack():
    m = Model(50, 26, 6); m.box(0, 16, 0, 50, 26, 2, OAK); m.grain(OAK, OAK2); m.box(0, 16, 0, 50, 17, 3, OAK3); m.box(0, 25, 0, 50, 26, 3, OAK3); m.text("KEYS", 17, 19, 2, WALNUT, 1)
    for i, x in enumerate((6, 16, 26, 36, 44)):
        m.box(x, 15, 2, x + 1, 17, 5, BRASS); m.box(x, 15, 4, x + 1, 18, 5, BRASS)
        if i == 3: continue
        col = [BRASS2, STEEL, BRASS2, BRASS, STEEL][i]; long = [9, 11, 8, 0, 12][i]
        m.disc(x + .5, 13, 2.6, 3, 5, col); m.disc(x + .5, 13.4, 1.0, 3, 5, None); m.box(x, 13 - long, 3, x + 1, 11, 5, col); m.box(x + 1, 13 - long, 3, x + 3, 14 - long, 5, col); m.box(x + 1, 15 - long, 3, x + 2, 16 - long, 5, col)
        if i == 1: m.box(x - 2, 0, 3, x + 3, 5, 5, RED); m.box(x - 1, 1, 4, x + 2, 4, 6, WHITE)
        if i == 2: m.ball(x + .5, 3, 4, 2.4, 2.9, 2, LEAF2); m.ball(x + .5, 2.6, 5, 1.5, 1.9, 1.3, (200, 216, 110)); m.box(x, 2, 5, x + 1, 3, 6, OAK3)  # guess who
    return m


@model
def cork_board():
    m = Model(76, 54, 4); m.box(0, 0, 0, 76, 54, 3, OAK3); m.box(2, 2, 0, 74, 52, 2, CORK); m.speckle(CORK, CORK2, .28); m.box(2, 2, 2, 74, 52, 3, None)
    def pin(x, y, c): m.box(x, y, 2, x + 2, y + 2, 4, c)
    ink = (96, 104, 130)
    m.box(6, 12, 2, 26, 48, 3, PAPER)  # the shopping list
    for i, w in enumerate((12, 9, 13, 7, 11, 8)):
        y = 41 - i * 5; m.box(8, y, 2, 10, y + 2, 3, STEEL3); m.box(12, y, 2, 12 + w, y + 1, 3, ink)
        if i < 5: m.box(7, y, 2, 11, y + 1, 3, RED)
    m.box(20, 15, 2, 23, 20, 3, (90, 160, 70)); m.box(21, 16, 2, 22, 18, 3, OAK3); pin(15, 46, RED)
    m.box(32, 30, 2, 52, 46, 3, (252, 226, 120)); m.text("VET", 35, 38, 2, RED2, 1); m.box(35, 33, 2, 48, 34, 3, ink); m.text("9", 48, 38, 2, ink, 1); pin(41, 44, BLUE)
    m.box(56, 24, 2, 71, 46, 3, WHITE); m.box(58, 28, 2, 69, 44, 3, SKY); m.box(58, 28, 2, 69, 33, 3, LEAF); m.disc(63.5, 36, 3, 2, 3, (44, 44, 54)); m.box(60, 38, 2, 62, 40, 3, (44, 44, 54)); m.box(65, 38, 2, 67, 40, 3, (44, 44, 54)); pin(62, 44, YELLOW)
    m.box(32, 6, 2, 50, 26, 3, (190, 226, 196)); [m.box(34, y, 2, 34 + w, y + 1, 3, ink) for y, w in ((21, 13), (18, 10), (15, 13), (12, 6))]; pin(40, 24, RED)
    m.box(56, 6, 2, 70, 20, 3, PINK); m.disc(61, 14, 2.6, 2, 3, RED); m.disc(65, 14, 2.6, 2, 3, RED); [m.box(59 + i, 12 - i, 2, 67 - i, 13 - i, 3, RED) for i in range(4)]; pin(62, 18, TEAL); return m


@model
def utensils():
    """Pans and spoons on a rail. The loudest thing in the room."""
    m = Model(86, 46, 9); m.roll(43, 4.5, 1.4, 0, 86, STEEL); m.box(4, 41, 0, 7, 45, 4, STEEL2); m.box(79, 41, 0, 82, 45, 4, STEEL2)
    def hook(x): m.box(x, 38, 4, x + 1, 43, 6, STEEL2)
    for x in (12, 27, 41, 52, 62, 73): hook(x)
    m.disc(12.5, 14, 11, 2, 5, STONE); m.disc(12.5, 14, 9.6, 3, 5, DARK); m.box(11, 24, 3, 14, 38, 5, BLACK); m.disc(12.5, 36, 1, 3, 5, None)
    m.disc(27.5, 22, 7, 2, 5, RED); m.disc(27.5, 22, 5.8, 3, 5, DARK); m.box(26, 28, 3, 29, 38, 5, OAK2)
    m.box(41, 12, 4, 42, 38, 5, STEEL); m.ball(41.5, 10, 5, 4.4, 3.6, 3.4, STEEL); m.ball(41.5, 11.6, 5, 3.4, 3.0, 2.6, STEEL2)
    m.box(52, 22, 4, 53, 38, 5, BLACK); m.box(49, 8, 4, 56, 22, 5, BLACK); [m.box(x, 10, 4, x + 1, 20, 5, None) for x in (50, 52, 54)]
    m.box(62, 24, 4, 63, 38, 5, OAK2)
    for k in range(6):
        a = np.pi * k / 6
        for t in np.linspace(0, 1, 40): w = np.sin(np.pi * t ** .8) * 3.8; m.box(int(62.5 + np.cos(a) * w), int(24 - 16 * t), int(4.5 + np.sin(a) * w), int(62.5 + np.cos(a) * w) + 1, int(24 - 16 * t) + 1, int(4.5 + np.sin(a) * w) + 1, STEEL)
    m.box(72, 26, 4, 75, 38, 5, OAK); m.ball(73.5, 20, 4.5, 4.2, 7, 1.6, OAK); m.grain(OAK, OAK2, 1); return m


@model
def spice_rack():
    m = Model(56, 34, 9); m.box(0, 0, 0, 2, 34, 9, OAK); m.box(54, 0, 0, 56, 34, 9, OAK); m.box(0, 0, 0, 56, 2, 9, OAK); m.box(0, 16, 0, 56, 18, 9, OAK); m.box(0, 32, 0, 56, 34, 9, OAK); m.box(0, 5, 8, 56, 7, 9, OAK); m.box(0, 21, 8, 56, 23, 9, OAK); m.grain(OAK, OAK2)
    for r, y in enumerate((2, 18)):
        for i, c in enumerate([(190, 60, 40), (222, 170, 60), (110, 140, 70), (90, 60, 44), (226, 200, 150), (160, 90, 40)][::-1 if r else 1]):
            x = 7 + i * 8.4; m.tube(x, 4.5, 3, y, y + 9, c); m.tube(x, 4.5, 3, y + 8, y + 9, GLASS2); m.tube(x, 4.5, 3.1, y + 9, y + 12, BLACK if r else RED2)
    return m


@model
def shelf_short():
    m = Model(72, 18, 18); m.box(0, 12, 0, 72, 18, 18, OAK); m.grain(OAK, OAK2, 0, .4); m.box(0, 12, 17, 72, 13, 18, OAK3)
    for x in (10, 58): [m.box(x, i, 0, x + 4, i + 1, 2 + i, BLACK) for i in range(12)]
    return m


@model
def upper_cabinet():
    w, h, d = 72, 56, 28; m = Model(w, h, d); m.box(0, 0, 0, w, h, d - 2, CREAM); m.box(2, 2, 2, w - 2, h - 2, d - 4, None); m.box(2, 27, 2, w - 2, 29, d - 4, OAK)
    m.box(0, h - 3, 0, w, h, d, CREAM2); m.box(0, 0, 0, w, 2, d - 1, CREAM2)
    for x0 in (2, 37):
        m.box(x0, 3, d - 2, x0 + 33, h - 4, d, SAGE); m.box(x0 + 5, 8, d - 1, x0 + 28, h - 9, d, SAGE2); m.box(x0 + 6, 9, d - 1, x0 + 27, h - 10, d, SAGE3)
        k = x0 + 29 if x0 == 2 else x0 + 2; m.box(k, 8, d - 1, k + 2, 15, d, BRASS)
    for i in range(5): m.tube(10 + i * 12, 12, 4, 2, 10 + i % 3 * 3, [WHITE, BLUE, TEAL, YELLOW, RED][i]); m.tube(12 + i * 12, 12, 4, 29, 37 + i % 2 * 5, [TEAL, WHITE, RED, WHITE, BLUE][i])
    return m.bevel()


@model
def hood():
    w, h, d = 72, 74, 40; m = Model(w, h, d)
    m.box(0, 0, 0, w, 8, d, STEEL); m.box(1, 1, d - 1, w - 1, 7, d, STEEL3)
    k = np.clip((m.Y - 8) / 16, 0, 1); half = 36 - 22 * k; deep = 40 - 20 * k
    m.where((m.Y > 8) & (m.Y < 24) & (abs(m.X - 36) < half) & (m.Z < deep), STEEL); m.box(22, 24, 0, 50, h, 20, STEEL); m.box(22, 46, 0, 50, 47, 20, STEEL2); m.box(20, h - 3, 0, 52, h, 22, STEEL3)
    m.box(4, 0, 4, w - 4, 2, d - 4, None); m.box(4, 2, 4, w - 4, 3, d - 4, STEEL2); [m.box(x, 2, 6, x + 1, 3, d - 6, DARK) for x in range(8, w - 6, 3)]
    for x in (14, 50): m.box(x, 1, 16, x + 8, 3, 24, (255, 226, 164, 1))
    for i, c in enumerate((RED, YELLOW, LEAF3)): m.box(54 + i * 5, 3, d - 1, 56 + i * 5, 5, d, c)
    return m


@model
def sill():
    m = Model(222, 4, 18); m.box(0, 0, 0, 222, 3, 14, WHITE); m.box(0, 1, 14, 222, 4, 18, WHITE); m.box(0, 3, 0, 222, 4, 14, (240, 240, 236)); m.box(0, 0, 14, 222, 1, 17, CREAM2); return m


def herb(kind):
    m = Model(20, 30, 20); m.tube(10, 10, 5.4, 0, 9, TERRA, 7.2); m.tube(10, 10, 8, 9, 12, TERRA2); m.tube(10, 10, 6.4, 10, 12, SOIL)
    r = np.random.default_rng(kind)
    for i in range(26 if kind != 3 else 16):
        a, s = r.uniform(0, 6.28), r.uniform(.3, 1); x, z = 10 + np.cos(a) * 6 * s, 10 + np.sin(a) * 6 * s; y = 12 + r.uniform(4, 13) * (1.15 - s * .5)
        if kind == 3: m.line((10 + np.cos(a) * 3 * s, 12, 10 + np.sin(a) * 3 * s), (x + np.cos(a) * 2, y + 5, z + np.sin(a) * 2), .7, LEAF if i % 3 else LEAF3)  # chives
        else: m.line((10, 12, 10), (x, y, z), .6, LEAF2); m.ball(x, y, z, 2.3, 1.4, 2.3, [LEAF, LEAF2, LEAF3][i % 3] if kind == 1 else [(120, 150, 96), (96, 128, 82), (150, 176, 120)][i % 3])
    return m
@model
def herb_a(): return herb(1)
@model
def herb_b(): return herb(2)
@model
def herb_c(): return herb(3)


@model
def radiator():
    m = Model(110, 42, 12); m.box(0, 6, 3, 110, 9, 8, WHITE); m.box(0, 35, 3, 110, 38, 8, WHITE)
    for x in range(1, 108, 7): m.box(x, 4, 2, x + 5, 40, 9, WHITE); m.box(x + 1, 3, 3, x + 4, 41, 10, (238, 238, 234))
    for x in (6, 102): m.box(x, 0, 4, x + 2, 5, 7, STEEL2)
    m.roll(8, 6, 3, 106, 110, BRASS); return m


@model
def back_door():
    """The door to the garden. Its lower half has a door of its own, for smaller people."""
    w, h, d = 96, 166, 6; m = Model(w, h, d); teal, teal2, teal3 = (74, 140, 142), (54, 112, 116), (96, 160, 160)
    m.box(0, 0, 0, w, h, d, WHITE); m.box(6, 0, 0, w - 6, h - 6, d, None); m.box(6, 0, 0, w - 6, h - 6, d - 2, teal)
    m.box(16, 84, 0, w - 16, h - 14, d - 1, teal2); m.box(19, 87, 0, w - 19, h - 17, d, None); m.box(19, 87, 1, w - 19, h - 17, 2, (214, 236, 244)); m.box(46, 87, 1, 50, h - 17, 4, teal); m.box(19, 116, 1, w - 19, 119, 4, teal)
    for x in (14, w - 22): m.box(x, 62, 4, x + 8, 78, 5, teal2)
    m.box(26, 62, 4, w - 26, 78, 5, teal2); m.box(28, 64, 4, w - 28, 76, 5, teal3)
    m.box(10, 78, 4, 16, 96, 6, BRASS); m.roll(88, 5, 0, 0, 0, BRASS); m.box(10, 86, 5, 22, 89, 6, BRASS2)
    m.box(26, 0, 0, w - 26, 58, d, None); return m  # room for the flap and its frame


@model
def coat_rack():
    m = Model(92, 92, 20); m.box(0, 80, 0, 92, 90, 3, OAK); m.grain(OAK, OAK2); m.box(0, 80, 0, 92, 81, 4, OAK3)
    for x in (12, 36, 60, 82): m.box(x, 81, 3, x + 2, 84, 8, BRASS); m.box(x, 83, 7, x + 2, 87, 9, BRASS)
    def coat(cx, top, long, half, c, c2, c3):
        k = np.clip((top - m.Y) / long, 0, 1); w = half * (0.45 + .75 * k ** .55); d = 5.5 + 5 * k ** .5
        m.where((m.Y > top - long) & (m.Y < top) & (((m.X - cx) / w) ** 2 + ((m.Z - 5) / d) ** 2 <= 1) & (m.Z > 1), c)
        m.paint((abs(m.X - cx) < .9) & (m.Y > top - long) & (m.Y < top) & (m.Z > 6), c2)
        for y in range(int(top - long * .8), int(top - 6), 7): m.paint((abs(m.X - cx - 1.6) < 1.1) & (abs(m.Y - y) < 1.1) & (m.Z > 7), c3)
        m.box(cx - 2, top - 3, 4, cx + 2, top + 2, 8, c2)
    coat(13, 82, 52, 11, YELLOW, YELLOW2, WHITE); m.paint((m.X < 26) & (m.Y > 70) & (m.Z > 9), YELLOW2)
    coat(40, 82, 76, 13, NAVY, (32, 46, 74), BRASS)
    for i, y in enumerate(range(26, 84, 6)): m.box(58, y, 3, 65, y + 6, 8, RED if i % 2 else CREAM); m.box(62, y - 6, 5, 68, y, 9, CREAM if i % 2 else RED) if i > 1 else None
    m.line((83, 84, 7), (83, 28, 7), 1, BLACK); k = np.clip((78 - m.Y) / 46, 0, 1); m.where((m.Y > 30) & (m.Y < 78) & ((m.X - 83) ** 2 + (m.Z - 7) ** 2 <= (1.2 + 3.6 * np.sin(np.pi * k ** .7)) ** 2), TEAL); m.paint((m.X > 78) & (m.Y < 78) & ((m.X.astype(int) + m.Y.astype(int) // 5) % 4 == 0), TEAL2); return m


@model
def wall_plates():
    m = Model(74, 30, 4)
    for i, (cx, r, a, b) in enumerate(((13, 13, WHITE, BLUE), (38, 11, CREAM, TERRA), (61, 13, WHITE, TEAL))):
        cy = 15 + (i % 2) * 2; m.disc(cx, cy, r, 0, 3, a); m.disc(cx, cy, r - 2, 2, 3, b); m.disc(cx, cy, r - 3.4, 2, 3, a); m.disc(cx, cy, r - 3.4, 2, 4, None); m.disc(cx, cy, r - 6, 1, 2, b)
        for k in range(8): q = k * np.pi / 4; m.disc(cx + np.cos(q) * (r - 5), cy + np.sin(q) * (r - 5), 1.1, 1, 2, b)
        m.disc(cx, cy, 2.2, 1, 2, a)
    return m


@model
def garlic():
    m = Model(16, 60, 12); m.line((8, 60, 4), (8, 4, 5), 1.5, ROPE); m.box(6, 57, 0, 10, 60, 5, ROPE2)
    for i in range(11):
        y = 50 - i * 4.6; x = 8 + (3.6 if i % 2 else -3.6); m.ball(x, y, 6, 3.8, 3.4, 3.8, (244, 236, 224)); m.ball(x, y + 3, 6, 1.2, 2, 1.2, (226, 210, 190)); m.paint((abs(m.X - x) < .6) & (abs(m.Y - y) < 3) & (m.Z > 8), (222, 190, 200))
    return m


@model
def fridge_notes():
    m = Model(34, 44, 3); m.box(3, 18, 0, 19, 40, 1, PAPER); m.box(5, 34, 1, 7, 36, 2, None); [m.box(6, y, 0, 6 + w, y + 1, 1, (110, 118, 140)) for y, w in ((34, 9), (31, 10), (28, 6), (25, 10))]; m.box(9, 38, 0, 13, 42, 2, RED)
    m.box(22, 22, 0, 33, 33, 1, YELLOW); m.box(24, 26, 0, 31, 27, 1, OAK3); m.box(24, 29, 0, 29, 30, 1, OAK3); m.box(26, 31, 0, 29, 34, 2, BLUE)
    for w, x, y, c in (("A", 3, 9, RED), ("V", 9, 7, BLUE), ("O", 15, 9, LEAF), ("7", 24, 11, ORANGE), ("M", 27, 2, TEAL)): m.text(w, x, y, 0, c, 1, 2)
    m.ball(8, 2.5, 1, 4, 2.4, 1.2, PINK); return m


@model
def curtain():
    """One fold. Eight of these hang on each side of the window and slide apart."""
    m = Model(16, 84, 5); a, b, s = (226, 138, 104), (208, 114, 88), (248, 220, 164)
    for x in range(16): z = int(round(1.6 + 1.5 * np.sin(x / 16 * 2 * np.pi))); m.box(x, 0, z, x + 1, 84, z + 2, a if z > 1 else b)
    m.paint((m.Y.astype(int) % 14 < 2) & (m.Y > 6), s); m.paint(m.Y < 4, s); return m


@model
def curtain_rod():
    m = Model(248, 6, 8); m.roll(3, 5, 1.6, 4, 244, OAK3); m.ball(4, 3, 5, 3, 3, 3, BRASS); m.ball(244, 3, 5, 3, 3, 3, BRASS); m.box(18, 2, 0, 20, 5, 5, BRASS); m.box(228, 2, 0, 230, 5, 5, BRASS); m.box(123, 2, 0, 125, 5, 5, BRASS); return m


@model
def curtain_side():
    """How it looks pulled aside, with a sash. This one can be torn down."""
    m = Model(24, 84, 9); a, b, s = (226, 138, 104), (208, 114, 88), (248, 220, 164)
    for y in range(84):
        w = 1 - .42 * np.exp(-((y - 26) / 11) ** 2)
        for x in range(24):
            u = (x - 11.5) / w + 11.5
            if 0 <= u < 24: z = int(round((4 + 2.4 * np.sin(u / 24 * 6 * np.pi)) * w)); m.box(x, y, max(z, 1), x + 1, y + 1, max(z, 1) + 3, a if z > 3 else b); m.box(x, y, 0, x + 1, y + 1, max(z, 1), b)
    m.paint((m.Y.astype(int) % 14 < 2) & (m.Y > 6), s); m.paint(m.Y < 4, s); m.paint(abs(m.Y - 26) < 2, BRASS2); return m


@model
def curtain_cord():
    m = Model(8, 70, 8); m.box(3, 10, 3, 5, 70, 5, ROPE); m.paint(m.Y.astype(int) % 4 == 0, ROPE2); m.ball(4, 6, 4, 3.6, 5.6, 3.6, OAK2); m.tube(4, 4, 2.4, 9, 12, BRASS); return m


# ---------------------------------------------------------------- on the floor
@model
def cat_tree():
    w, h, d = 72, 112, 56; m = Model(w, h, d); fur, fur2, dark = (198, 184, 164), (182, 166, 144), (118, 96, 76)
    m.box(0, 0, 0, w, 5, d, fur)
    def post(x, z, y0, y1): m.tube(x, z, 4, y0, y1, ROPE); m.paint(((m.X - x) ** 2 + (m.Z - z) ** 2 <= 17) & (m.Y > y0) & (m.Y < y1) & (m.Y.astype(int) % 3 == 0), ROPE2)
    post(12, 14, 5, 60); post(58, 14, 5, 100); post(58, 42, 5, 34)
    m.box(6, 5, 26, 38, 30, d - 2, fur); m.box(8, 7, 28, 36, 28, d - 4, None); m.disc(22, 17, 8, d - 5, d, None); m.box(4, 30, 24, 40, 33, d, dark)  # a little house
    m.box(40, 34, 28, w, 38, d, fur); m.box(0, 60, 0, 34, 64, 30, fur); m.box(38, 100, 0, w, 105, 32, fur)
    m.box(38, 105, 0, w, 109, 3, fur); m.box(38, 105, 0, 41, 109, 32, fur); m.box(w - 3, 105, 0, w, 109, 32, fur)
    m.speckle(fur, fur2, .25); m.line((10, 60, 28), (10, 48, 28), .7, ROPE2); m.ball(10, 45, 28, 3, 3, 3, RED); return m.bevel()


@model
def toy_mouse():
    m = Model(34, 14, 16); m.ball(15, 6, 8, 11, 6, 6.6, (150, 152, 162)); m.box(0, 0, 0, 34, 1, 16, None); m.ball(8, 11, 4, 2, 3, 3, PINK); m.ball(8, 11, 12, 2, 3, 3, PINK); m.box(4, 7, 4, 5, 9, 6, BLACK); m.box(4, 7, 10, 5, 9, 12, BLACK); m.ball(4, 5, 8, 1.5, 1.5, 1.5, PINK2)
    for x in range(25, 34): m.box(x, 4 + int(1.6 * np.sin(x)), 7, x + 1, 6 + int(1.6 * np.sin(x)), 9, PINK2)
    m.box(12, 9, 7, 18, 12, 9, RED); return m


@model
def food_bag():
    m = Model(34, 48, 16); m.box(1, 0, 1, 33, 42, 15, (232, 126, 60)); m.box(3, 42, 4, 31, 48, 12, (214, 104, 46)); m.box(1, 40, 1, 33, 42, 15, (250, 220, 150)); m.box(5, 10, 14, 29, 32, 16, PAPER)
    m.ball(16, 21, 15, 7, 4.2, 1.2, BLUE); [m.box(23 + i, 21 - i, 15, 24 + i, 22 + i, 16, BLUE) for i in range(4)]; m.box(11, 22, 15, 12, 23, 16, WHITE); m.text("NYAM", 9, 34, 14, WHITE, 1, 16); return m.bevel()


@model
def boots():
    """Small yellow ones. Somebody likes puddles."""
    m = Model(38, 32, 28)
    for x in (9, 28): m.tube(x, 9, 7, 6, 30, YELLOW); m.tube(x, 9, 5, 10, 32, None); m.ball(x, 6, 15, 7, 6, 11, YELLOW); m.box(x - 7, 0, 2, x + 7, 2, 26, None); m.box(x - 7, 0, 2, x + 7, 2, 25, OAK3); m.paint((abs(m.X - x) < 8) & (m.Y > 26) & (m.Y < 29), YELLOW2)
    m.where((m.Y < 6) & (m.Z > 25), None); return m


@model
def doormat():
    m = Model(76, 3, 44); m.box(0, 0, 0, 76, 2, 44, (150, 112, 70)); m.box(2, 1, 2, 74, 3, 42, (176, 136, 88)); m.speckle((176, 136, 88), (158, 118, 74), .4)
    for i, ch in enumerate("HOME"):
        for k, on in enumerate(F[ch]):
            if on == "1": x, z = 12 + i * 14 + (k % 3) * 4, 12 + (k // 3) * 4; m.box(x, 2, z, x + 4, 3, z + 4, (80, 56, 40))
    return m


@model
def slippers():
    m = Model(40, 16, 40)
    for x, dz in ((10, 0), (29, 5)): m.box(x - 7, 0, 3 + dz, x + 7, 3, 33 + dz, PINK2); m.ball(x, 4, 24 + dz, 8, 8, 10, PINK); m.box(x - 8, 0, 34 + dz, x + 9, 16, 40, None); m.ball(x, 4, 19 + dz, 5.4, 6, 9, None); m.box(x - 6, 3, 4 + dz, x + 6, 4, 26 + dz, (250, 206, 210)); m.ball(x, 11, 29 + dz, 2.6, 2.6, 2.6, WHITE)
    m.where(m.Y > 15, None); return m


@model
def step_ladder():
    w, d = 38, 44; m = Model(w, 66, d)
    for i in range(3): y = 16 + i * 16; z = 30 - i * 12; m.box(2, y - 3, z, w - 2, y, z + 13, OAK); m.box(2, y - 1, z + 11, w - 2, y, z + 13, RED)
    m.grain(OAK, OAK2)
    for x in (0, w - 3): m.line((x + 1.5, 0, d - 3), (x + 1.5, 52, 8), 1.9, OAK3); m.line((x + 1.5, 0, 2), (x + 1.5, 62, 6), 1.9, OAK3)
    m.box(0, 60, 4, w, 64, 8, OAK3); m.box(0, 0, 0, w, 1, d, None) if False else None; return m


@model
def laundry_basket():
    m = Model(58, 34, 44); m.box(2, 0, 2, 56, 24, 42, (238, 228, 206)); m.box(5, 3, 5, 53, 24, 39, None); m.box(0, 22, 0, 58, 26, 44, (222, 208, 180)); m.box(5, 20, 5, 53, 26, 39, None)
    for x in range(6, 54, 5): m.paint((abs(m.X - x) < 1.2) & (m.Y > 4) & (m.Y < 20), (206, 190, 158))
    for z in range(6, 40, 5): m.paint((abs(m.Z - z) < 1.2) & (m.Y > 4) & (m.Y < 20), (206, 190, 158))
    m.ball(20, 24, 20, 15, 8, 14, SKY); m.ball(40, 23, 26, 13, 9, 12, WHITE); m.ball(34, 26, 12, 14, 6, 8, PINK); m.box(4, 4, 4, 54, 22, 40, SKY); m.paint((m.Y > 26) & ((m.X.astype(int) + m.Z.astype(int)) % 9 < 2) & (m.X < 26), WHITE); return m


def block(ch, a, b):
    m = Model(14, 14, 14); m.box(0, 0, 0, 14, 14, 14, OAK); m.box(1, 1, 0, 13, 13, 14, a); m.box(0, 1, 1, 14, 13, 13, a); m.box(1, 0, 1, 13, 14, 13, a); m.box(1, 1, 1, 13, 13, 13, a)
    m.text(ch, 4, 2, 13, b, 2)
    for k, on in enumerate(F[ch]):
        if on == "1": u, y = (k % 3) * 2, 2 + (4 - k // 3) * 2; m.box(0, y, 4 + u, 1, y + 2, 6 + u, b); m.box(13, y, 8 - u, 14, y + 2, 10 - u, b); m.box(4 + u, 13, 11 - y + 0, 6 + u, 14, 13 - y + 0, b)
    return m
for _ch, _a, _b in (("A", RED, WHITE), ("V", BLUE, WHITE), ("O", (120, 176, 76), WHITE), ("C", YELLOW, RED2), ("D", TEAL, WHITE), ("E", PINK, RED2)):
    MODELS["block_" + _ch.lower()] = (lambda ch=_ch, a=_a, b=_b: block(ch, a, b))


@model
def toy_car():
    m = Model(34, 18, 20); m.box(0, 4, 2, 34, 11, 18, RED); m.box(8, 11, 3, 26, 17, 17, RED); m.box(7, 12, 4, 27, 16, 16, GLASS); m.box(9, 11, 2, 25, 17, 18, RED) if False else None; m.box(16, 11, 3, 18, 17, 17, RED); m.box(8, 16, 3, 26, 17, 17, RED2)
    for x in (8, 26):
        for z0, z1 in ((0, 3), (17, 20)): m.where(((m.X - x) ** 2 + (m.Y - 4) ** 2 <= 16.5) & (m.Z > z0) & (m.Z < z1), BLACK); m.where(((m.X - x) ** 2 + (m.Y - 4) ** 2 <= 3.4) & (m.Z > z0) & (m.Z < z1), STEEL)
    m.box(33, 6, 4, 34, 9, 7, YELLOW); m.box(33, 6, 13, 34, 9, 16, YELLOW); return m.bevel()


@model
def broom():
    m = Model(26, 122, 9); m.box(12, 26, 3, 15, 122, 6, OAK); m.grain(OAK, OAK2, 1); m.box(12, 118, 3, 15, 122, 6, RED); m.box(4, 22, 1, 23, 27, 8, RED); k = np.clip((22 - m.Y) / 22, 0, 1)
    m.where((m.Y < 22) & (abs(m.X - 13.5) < 9.5 + 3 * k) & (abs(m.Z - 4.5) < 3.2 + k), (222, 184, 110)); m.paint((m.Y < 22) & (m.X.astype(int) % 3 == 0), (196, 156, 84)); return m


@model
def crisps():
    """Somebody dropped them, nobody swept them up. Very loud."""
    m = Model(40, 3, 40)
    for i in range(26):
        a, r = rng.uniform(0, 6.28), 19 * rng.uniform(0, 1) ** .6; x, z = 20 + np.cos(a) * r * .9, 20 + np.sin(a) * r * .9; s = rng.uniform(1.4, 3.2)
        m.where((((m.X - x) / s) ** 2 + ((m.Z - z) / (s * rng.uniform(.6, 1))) ** 2 <= 1) & (m.Y < (1 if i % 3 else 2)), [(246, 206, 96), (232, 182, 70), (250, 220, 130)][i % 3])
    return m


@model
def crisp_bag():
    m = Model(26, 9, 34); m.ball(13, 4, 17, 12, 4.6, 16, RED); m.box(2, 3, 0, 24, 5, 4, YELLOW); m.box(0, 0, 0, 26, 0, 34, None); m.paint(((m.X - 13) ** 2 + (m.Z - 17) ** 2 < 42) & (m.Y > 5), YELLOW); m.paint(((m.X - 13) ** 2 + (m.Z - 17) ** 2 < 14) & (m.Y > 5), (250, 226, 140)); m.box(3, 1, 30, 23, 8, 34, DARK); return m


# ---------------------------------------------------------------- on the counters
@model
def towel():
    """Folded. Nobody hears you land on it."""
    m = Model(44, 9, 34)
    for i in range(3): m.box(i, i * 3, i, 44 - i, i * 3 + 3, 34 - i, [CREAM, (244, 236, 218), WHITE][i]); m.box(i, i * 3 + 2, 33 - i, 44 - i, i * 3 + 3, 34 - i, CREAM2)
    for z in (7, 11, 23, 27): m.paint((abs(m.Z - z) < 1) & (m.Y > 1), RED)
    for x in (9, 34): m.paint((abs(m.X - x) < 1) & (m.Y > 6), RED)
    return m


@model
def tray():
    """Half pulled out of the fridge. Somebody was looking for the butter."""
    m = Model(44, 4, 44); m.box(0, 0, 0, 44, 2, 44, STEEL); m.box(2, 1, 2, 42, 2, 42, STEEL3); m.box(0, 2, 0, 44, 3, 2, STEEL2); m.box(0, 2, 0, 2, 3, 40, STEEL2); m.box(42, 2, 0, 44, 3, 40, STEEL2)
    for i in range(16): x, z = rng.integers(5, 38), rng.integers(4, 38); m.box(x, 2, z, x + 2, 3, z + 1 + i % 2, [BREAD, BREAD2, (240, 206, 150)][i % 3])
    return m


@model
def oven_mitt():
    m = Model(26, 7, 36); m.ball(13, 3, 22, 10.4, 4, 13, RED); m.ball(3.6, 3, 18, 3.8, 3.2, 8, RED); m.box(3, 0, 0, 23, 6, 12, RED); m.box(3, 0, 0, 23, 7, 4, CREAM); m.paint(((m.X.astype(int) + m.Z.astype(int)) % 6 == 0) | ((m.X.astype(int) - m.Z.astype(int)) % 6 == 0), RED2); return m


@model
def sponge():
    m = Model(22, 8, 15); m.box(0, 0, 0, 22, 6, 15, YELLOW); m.box(0, 6, 0, 22, 8, 15, LEAF); m.speckle(YELLOW, YELLOW2, .3); m.speckle(LEAF, LEAF2, .3); return m.bevel()


@model
def microwave():
    w, h, d = 54, 30, 32; m = Model(w, h, d); m.box(0, 2, 0, w, h, d, STEEL3); m.box(2, 0, 2, w - 2, 2, d - 2, DARK); m.box(2, 4, d - 1, 40, h - 2, d, DARK); m.box(5, 7, d - 1, 37, h - 5, d, BLACK); m.box(38, 5, d - 1, 39, h - 3, d, STEEL)
    m.box(42, 4, d - 1, w - 2, h - 2, d, DARK); m.box(43, h - 8, d - 1, w - 3, h - 4, d, (120, 255, 170, 1)); [m.box(43 + (i % 3) * 3, 6 + (i // 3) * 3, d - 1, 45 + (i % 3) * 3, 8 + (i // 3) * 3, d, STEEL) for i in range(12)]
    m.box(5, 7, d - 1, 37, 8, d, STONE); m.box(9, 10, d - 1, 11, 20, d, STONE); return m.bevel()


@model
def toaster():
    w, h, d = 38, 24, 22; m = Model(w, h, d); m.box(1, 2, 1, w - 1, h, d - 1, RED); m.box(3, 0, 3, w - 3, 2, d - 3, BLACK); m.box(1, 2, 1, w - 1, 4, d - 1, STEEL); m.box(5, h - 1, 5, w - 5, h, d - 5, STEEL3)
    for z in (6, 12): m.box(7, 8, z, w - 7, h, z + 4, None); m.box(7, 8, z, w - 7, 9, z + 4, (255, 120, 50, 1))
    m.box(w - 1, 12, 9, w, 15, 13, BLACK); m.box(0, 6, 8, 1, 9, 14, STEEL); return m.bevel()


@model
def toast():
    m = Model(24, 24, 4); m.box(0, 0, 0, 24, 17, 4, BREAD2); m.disc(6.5, 17, 6.5, 0, 4, BREAD2); m.disc(17.5, 17, 6.5, 0, 4, BREAD2); m.box(2, 2, 0, 22, 17, 4, BREAD); m.disc(7, 17, 4.6, 0, 4, BREAD); m.disc(17, 17, 4.6, 0, 4, BREAD); m.speckle(BREAD, (232, 186, 120), .25); return m


@model
def knife_block():
    m = Model(18, 34, 26); k = (m.Z - 4) * .55; m.where((m.Y < 14 + k) & (m.Y > k * .3) & (m.X > 1) & (m.X < 17), OAK3); m.box(1, 0, 3, 17, 4, 26, OAK3); m.grain(OAK3, WALNUT2, 1)
    for x, z, h in ((3, 8, 30), (7, 8, 33), (11, 8, 31), (4, 16, 34), (9, 16, 32), (13, 16, 34)): m.box(x, int(14 + (z - 4) * .55), z, x + 3, h, z + 4, BLACK); m.box(x + 1, h - 5, z + 1, x + 2, h - 4, z + 4, STEEL)
    return m


@model
def bread_box():
    w, h, d = 54, 28, 30; m = Model(w, h, d); m.where((m.Y < 14) | (((m.Y - 14) / 14) ** 2 + ((m.Z - 15) / 15) ** 2 <= 1), OAK); m.grain(OAK, OAK2); m.box(0, 0, 0, 3, h, d, None); m.box(w - 3, 0, 0, w, h, d, None)
    for x0 in (0, w - 3): m.where(((m.Y < 14) | (((m.Y - 14) / 14) ** 2 + ((m.Z - 15) / 15) ** 2 <= 1)) & (m.X > x0) & (m.X < x0 + 3), OAK3)
    [m.paint((m.X > 3) & (m.X < w - 3) & (m.Y.astype(int) == y) & (m.Z > 15), OAK3) for y in range(6, 26, 4)]; m.box(23, 4, d - 1, 31, 6, d, BRASS); m.text("BREAD", 17, 8, d - 1, WALNUT, 1); return m


@model
def paper_roll():
    m = Model(20, 36, 20); m.tube(10, 10, 9, 0, 2, OAK3); m.tube(10, 10, 7.4, 2, 29, WHITE); m.tube(10, 10, 2.4, 29, 36, OAK2); m.tube(10, 10, 3, 34, 36, OAK3); m.paint((m.Y.astype(int) % 9 == 4) & (m.X.astype(int) % 4 < 2) & (m.Y < 29) & (m.Y > 2), SKY); m.box(10, 3, 16, 18, 29, 18, WHITE); return m


@model
def dish_rack():
    w, d = 60, 34; m = Model(w, 30, d); m.box(0, 0, 0, w, 2, d, STEEL2); m.box(2, 1, 2, w - 2, 2, d - 2, STEEL)
    for x in (0, w - 2): m.box(x, 2, 0, x + 2, 11, 2, STEEL2); m.box(x, 2, d - 2, x + 2, 11, d, STEEL2)
    for z in (0, d - 1): m.box(0, 10, z, w, 11, z + 1, STEEL2)
    for x in (0, w - 1): m.box(x, 10, 0, x + 1, 11, d, STEEL2)
    for i, x in enumerate(range(5, 34, 6)): m.where(((m.Y - 14) ** 2 + (m.Z - 14) ** 2 <= 144) & (m.X > x) & (m.X < x + 2) & (m.Y > 2), [WHITE, SKY, WHITE, CREAM, SKY][i]); m.where(((m.Y - 14) ** 2 + (m.Z - 14) ** 2 <= 60) & (m.X > x) & (m.X < x + 1), CREAM2)
    for x, z, c in ((42, 9, TEAL), (52, 9, YELLOW), (42, 23, RED), (52, 23, WHITE)): m.tube(x, z, 4.6, 2, 13, c); m.tube(x, z, 3.4, 2, 12, None)
    return m


@model
def glass():
    m = Model(14, 22, 14); m.tube(7, 7, 4.6, 0, 22, GLASS2, 6.8); m.tube(7, 7, 3.4, 3, 22, None, 5.6); m.paint((m.Y > 1) & (m.Y < 3), WHITE); m.paint(m.Y > 20, WHITE); return m


@model
def cookbook():
    m = Model(40, 34, 20); m.box(2, 0, 2, 38, 2, 18, OAK3)
    for x in range(1, 39):
        z = 5 + abs(x - 19.5) * .10
        for y in range(2, 33): zz = int(z + (32 - y) * .22); m.box(x, y, max(zz - 2, 0), x + 1, y + 1, zz, RED2); m.box(x, y, zz, x + 1, y + 1, zz + 2, PAPER) if 2 < x < 37 and 3 < y < 32 else None
    m.paint((abs(m.X - 19.5) < 1) & (m.Y > 2), CREAM2); [m.paint((m.X > 23) & (m.X < 23 + w) & (m.Y.astype(int) == y) & (m.Z > 4), (120, 124, 140)) for y, w in ((28, 11), (25, 9), (22, 11), (19, 7), (16, 10), (13, 11))]
    m.paint(((m.X - 11) ** 2 + (m.Y - 20) ** 2 < 40) & (m.Z > 5), (200, 120, 60)); m.paint(((m.X - 11) ** 2 + (m.Y - 20) ** 2 < 18) & (m.Z > 5), (240, 196, 90)); return m


@model
def scale():
    m = Model(30, 30, 26); m.box(2, 0, 2, 28, 18, 22, TEAL); m.disc(15, 9, 7.6, 21, 23, WHITE); m.disc(15, 9, 8.4, 20, 22, STEEL); m.disc(15, 9, 7.4, 21, 23, WHITE); m.line((15, 9, 22.5), (19, 14, 22.5), .7, RED)
    for k in range(10): a = k * .63; m.disc(15 + 6 * np.sin(a), 9 + 6 * np.cos(a), .7, 21, 23, BLACK)
    m.tube(15, 12, 2.4, 18, 23, STEEL); m.tube(15, 13, 9, 23, 25, STEEL3, 12.6); m.tube(15, 13, 12.6, 25, 27, STEEL3); m.tube(15, 13, 11, 25, 28, None); return m.bevel()


@model
def radio():
    w, h, d = 48, 30, 16; m = Model(w, h + 10, d); m.box(0, 2, 0, w, h, d - 1, (226, 178, 96)); m.box(2, 4, d - 2, w - 2, h - 2, d, CREAM); m.disc(14, 15, 9.4, d - 1, d, OAK3); m.disc(14, 15, 8, d - 1, d, BLACK); [m.box(x, 8, d - 1, x + 1, 22, d, STEEL2) for x in range(8, 21, 3)]
    m.box(27, 18, d - 1, 45, 25, d, (255, 214, 130, 1)); m.box(35, 18, d - 1, 36, 25, d, RED); m.disc(31, 10, 3.4, d - 1, d, BRASS); m.disc(41, 10, 3.4, d - 1, d, BRASS)
    for x in (4, w - 7): m.box(x, 0, 3, x + 3, 2, d - 4, OAK3)
    m.box(8, h, 6, 10, h + 5, 9, OAK3); m.box(w - 10, h, 6, w - 8, h + 5, 9, OAK3); m.box(8, h + 4, 6, w - 8, h + 6, 9, OAK3); return m.bevel()


@model
def soap():
    m = Model(12, 28, 12); m.tube(6, 6, 5, 0, 17, (120, 200, 170)); m.tube(6, 6, 5.1, 6, 13, WHITE); m.tube(6, 6, 2, 17, 21, WHITE); m.box(5, 21, 5, 7, 26, 7, WHITE); m.box(5, 24, 5, 7, 26, 11, WHITE); m.disc(6, 9.5, 2, 10, 12, SKY); return m


@model
def egg_timer():
    m = Model(20, 18, 20); m.ball(10, 8, 10, 9.4, 8, 9.4, RED); m.box(0, 0, 0, 20, 1, 20, None); m.tube(10, 10, 9.3, 7, 9, RED2); [m.paint((abs(np.degrees(np.arctan2(m.X - 10, m.Z - 10)) - a) < 3) & (m.Y > 6) & (m.Y < 8), WHITE) for a in range(-180, 180, 30)]
    m.tube(10, 10, 4, 15, 16, LEAF2); m.box(9, 15, 9, 11, 18, 11, LEAF); return m


@model
def crock():
    m = Model(22, 44, 22); m.tube(11, 11, 8, 0, 18, CREAM); m.tube(11, 11, 8.3, 5, 8, BLUE); m.tube(11, 11, 6.4, 3, 18, None)
    for x, z, dx, dz, h, c, k in ((8, 8, -3, -3, 40, OAK, 0), (14, 9, 4, -3, 37, OAK2, 1), (11, 14, 0, 4, 42, STEEL, 2), (8, 13, -5, 3, 35, RED, 1)):
        m.line((x, 4, z), (x + dx, h - 6, z + dz), 1, c); m.ball(x + dx * 1.1, h - 4, z + dz * 1.1, 3, 5, 1.6, c) if k < 2 else m.line((x + dx, h - 6, z + dz), (x + dx * 1.2, h, z + dz * 1.2), 1.8, c)
    return m


@model
def blender():
    """Switched off. For now."""
    m = Model(28, 58, 28); m.tube(14, 14, 11, 0, 16, DARK, 8.6); m.disc(14, 8, 3.4, 22, 26, STEEL); m.tube(14, 14, 9, 16, 19, STEEL); m.tube(14, 14, 7.4, 19, 48, GLASS2, 10); m.tube(14, 14, 6.2, 22, 48, None, 8.8); m.tube(14, 14, 10.4, 48, 52, DARK); m.tube(14, 14, 4, 52, 55, DARK)
    m.box(23, 24, 12, 28, 27, 16, GLASS); m.box(24, 40, 12, 28, 43, 16, GLASS); m.box(26, 24, 12, 28, 43, 16, GLASS); m.box(11, 20, 13, 17, 22, 15, STEEL3); m.box(13, 20, 11, 15, 23, 17, STEEL3); [m.box(4, y, 13, 5, y + 1, 16, RED) for y in range(26, 46, 5)]; return m


@model
def board_wood():
    m = Model(34, 48, 4); m.box(0, 0, 0, 34, 40, 4, OAK); m.box(12, 40, 0, 22, 48, 4, OAK); m.disc(17, 44, 2, 0, 4, None); m.grain(OAK, OAK2, 1, .4); m.bevel(); [m.line((x, y, 4), (x + 8, y + 5, 4), .7, OAK3) for x, y in ((6, 8), (12, 20), (20, 11), (9, 29))]; return m


@model
def cake_dome():
    m = Model(38, 34, 38); m.tube(19, 19, 7, 0, 3, WHITE); m.tube(19, 19, 18, 3, 6, WHITE); m.tube(19, 19, 11, 6, 15, (226, 178, 112)); m.tube(19, 19, 11.4, 13, 17, PINK); m.where((m.X > 19) & (m.Z > 19) & (m.X - 19 < (m.Z - 19) * 1.2) & (m.Y > 6) & (m.Y < 18), None); m.tube(19, 19, 11, 9, 11, (240, 206, 150)) if False else None
    for k in range(8): a = k * np.pi / 4 + .2; m.ball(19 + 8.6 * np.cos(a), 18, 19 + 8.6 * np.sin(a), 1.7, 1.7, 1.7, RED) if not 0.1 < a < 1.4 else None
    r = np.sqrt((m.X - 19) ** 2 + (m.Z - 19) ** 2); y = m.Y - 16; shell = np.where(y < 0, r, np.sqrt(r ** 2 + y ** 2 * 1.25)); rim = (shell <= 16.4) & (shell > 15.2) & (m.Y > 6)
    side = np.degrees(np.arctan2(m.X - 19, m.Z - 19)) % 60; m.where(rim & ((side * np.pi / 180 * r < 1) | (m.Y < 7) | (m.Y > 28.5)), GLASS2); m.ball(19, 31.6, 19, 2, 2, 2, GLASS2); return m


@model
def tag():
    """What the cat flap listens to."""
    m = Model(15, 19, 4); g1, g2, g3 = (244, 200, 84), (214, 160, 52), (255, 230, 150); m.disc(7.5, 7.5, 7.4, 0, 4, g2); m.disc(7.5, 7.5, 6.2, 0, 4, g1); m.disc(7.5, 16, 2.6, 1, 3, STEEL); m.disc(7.5, 16, 1.2, 1, 3, None)
    for z in (0, 3): m.disc(7.5, 5.8, 2.6, z, z + 1, g2); [m.disc(x, y, 1.25, z, z + 1, g2) for x, y in ((3.6, 8.6), (6.2, 10.6), (8.9, 10.6), (11.5, 8.6))]
    m.box(3, 11, 3, 5, 12, 4, g3); return m


@model
def night_light():
    """For somebody who does not like the dark. Not the cat."""
    m = Model(20, 24, 7); m.box(6, 0, 0, 14, 7, 3, WHITE); m.box(8, 2, 2, 12, 5, 4, CREAM2); moon = (255, 214, 140, 1)
    m.where((((m.X - 9) ** 2 + (m.Y - 14) ** 2) <= 81) & (((m.X - 13.4) ** 2 + (m.Y - 16.4) ** 2) > 46) & (m.Z > 2) & (m.Z < 6), moon); m.box(8, 5, 2, 11, 8, 5, WHITE); return m


@model
def twine_coil():
    """The string from the bow, tied into a present."""
    m = Model(24, 10, 24); a, b = (250, 246, 232), (206, 60, 52)
    for k in range(260):
        q = k * .19; r = 5 + 3.2 * np.sin(k * .031); x, y, z = 12 + r * np.cos(q), 1.2 + (k // 65) * 1.7, 12 + r * np.sin(q) * .92
        m.ball(x, y, z, 1.1, .9, 1.1, b if (k // 4) % 2 else a)
    for s in (-1, 1): [m.ball(12 + s * (1 + 4 * np.sin(np.pi * t)), 8.2 + 1.2 * np.sin(np.pi * t), 12 + 7 * t * (1 if s > 0 else .8), 1, .8, 1, b if int(t * 12) % 2 else a) for t in np.linspace(0, 1, 24)]
    return m


@model
def flower_pot_hanging():
    m = Model(40, 96, 40); m.tube(20, 20, 8, 20, 36, WHITE, 11); m.tube(20, 20, 9.4, 34, 37, None); m.tube(20, 20, 9.4, 32, 35, SOIL)
    for a in range(3): q = a * 2.09; m.line((20 + 10 * np.cos(q), 35, 20 + 10 * np.sin(q)), (20, 90, 20), .8, ROPE)
    m.tube(20, 20, 2, 88, 96, BRASS); r = np.random.default_rng(4)
    for i in range(16):
        q, long = i * .39 + r.uniform(-.2, .2), r.uniform(14, 34); x, z = 20 + 9 * np.cos(q), 20 + 9 * np.sin(q); y1 = 38; px, py, pz = x, y1, z
        for k in range(int(long / 3)): qx, qy, qz = px + np.cos(q) * (1.4 if k < 4 else .2), py - (0.6 if k < 2 else 3), pz + np.sin(q) * (1.4 if k < 4 else .2); m.ball(qx, qy, qz, 2.2, 1.9, 2.2, [LEAF, LEAF2, LEAF3][(i + k) % 3]); px, py, pz = qx, qy, qz
    m.ball(20, 40, 20, 10, 5, 10, LEAF); m.speckle(LEAF, LEAF2, .3); return m


# ---------------------------------------------------------------- under the sideboard: everything the cat ever lost
@model
def pen():
    m = Model(74, 9, 9); m.roll(4.5, 4.5, 4, 8, 66, BLUE); m.roll(4.5, 4.5, 4.3, 44, 48, BRASS); m.roll(4.5, 4.5, 3.4, 66, 74, BLUE2)
    for i in range(8): m.roll(4.5, 4.5, .8 + i * .42, i, i + 1, STEEL if i > 1 else BLACK)
    m.box(50, 8, 3, 72, 9, 6, BRASS); return m


@model
def bottle_cap():
    m = Model(16, 6, 16); m.tube(8, 8, 7.4, 0, 5, RED); m.tube(8, 8, 6.2, 0, 4, None); m.tube(8, 8, 5.4, 4, 6, RED); m.paint((np.degrees(np.arctan2(m.X - 8, m.Z - 8)).astype(int) % 24 < 9) & (m.Y < 4), STEEL3); m.paint(((m.X - 8) ** 2 + (m.Z - 8) ** 2 < 8) & (m.Y > 5), WHITE); return m


@model
def hair_tie():
    m = Model(26, 5, 26); r = np.sqrt((m.X - 13) ** 2 + (m.Z - 13) ** 2); m.where((r - 10) ** 2 + (m.Y - 2.4) ** 2 < 5.6, PINK2); m.paint((np.degrees(np.arctan2(m.X - 13, m.Z - 13)).astype(int) % 20 < 8), PINK); return m


@model
def dust_bunny():
    m = Model(26, 20, 24); r = np.random.default_rng(6); a, b, c = (150, 146, 148), (126, 122, 126), (174, 170, 172)
    for _ in range(46): x, y, z = r.normal(13, 4), abs(r.normal(6, 4)) + 1, r.normal(12, 3.6); m.ball(x, y, z, r.uniform(1.5, 3.6), r.uniform(1.4, 3), r.uniform(1.5, 3.6), [a, b, c][r.integers(3)])
    for s in (-1, 1): m.line((13 + s * 3, 12, 14), (13 + s * 5, 19, 13), 1.3, c)
    m.box(9, 8, 19, 11, 10, 22, BLACK); m.box(15, 8, 19, 17, 10, 22, BLACK); return m


@model
def sock():
    m = Model(52, 14, 24); m.ball(14, 6, 12, 14, 6.4, 9.4, WHITE); m.box(12, 1, 4, 48, 12, 21, WHITE); m.box(40, 0, 3, 52, 13, 22, RED); m.paint((m.X.astype(int) % 12 < 4) & (m.X < 40), RED); m.box(0, 0, 0, 52, 1, 24, None); m.paint(((m.X - 6) ** 2 + (m.Y - 8) ** 2 < 6), (238, 190, 152)); return m.bevel()


@model
def puzzle():
    m = Model(20, 3, 20); m.box(3, 0, 3, 17, 3, 17, SKY); m.box(3, 2, 3, 17, 3, 9, LEAF); m.tube(10, 17.4, 2.6, 0, 3, SKY); m.tube(17.4, 10, 2.6, 0, 3, SKY); m.tube(4.4, 10, 2.4, 0, 3, None); m.disc(10, 0, 0, 0, 0, SKY); return m


@model
def toy_brick():
    m = Model(32, 16, 16); m.box(0, 0, 0, 32, 12, 16, YELLOW); [m.tube(x, z, 2.6, 12, 15, YELLOW) for x in (4, 12, 20, 28) for z in (4, 12)]; m.paint(m.Y < 1, YELLOW2); return m.bevel()


@model
def battery():
    m = Model(34, 11, 11); m.roll(5.5, 5.5, 5.2, 0, 32, BLACK); m.roll(5.5, 5.5, 5.2, 20, 32, BRASS); m.roll(5.5, 5.5, 2, 32, 34, STEEL); m.box(8, 9, 3, 12, 11, 8, WHITE); return m


@model
def raisin():
    """Used to be a grape. Had plans."""
    m = Model(30, 26, 26); a, b, c = (92, 52, 70), (70, 38, 56), (116, 70, 88); r = np.sqrt(((m.X - 15) / 13) ** 2 + ((m.Y - 11) / 10.6) ** 2 + ((m.Z - 12) / 11) ** 2)
    fold = np.sin(m.X * .9 + np.sin(m.Y * .5) * 2) * .5 + np.sin(m.Y * 1.1 + m.Z * .6) * .5; m.where(r < 1.0 - .09 * (fold > .15), a); m.paint(fold > .15, b); m.paint(fold < -.5, c); m.line((15, 20, 12), (18, 25, 11), 1.1, OAK3)
    for x in (10, 20):
        m.ball(x, 13, 22, 3.6, 3.6, 1.6, WHITE); m.ball(x, 12.4, 23.4, 1.7, 2.0, 1.2, BLACK)
        for q in np.arange(0, 6.3, .2): m.box(int(x + 4.4 * np.cos(q)), int(13 + 4.4 * np.sin(q)), 22, int(x + 4.4 * np.cos(q)) + 1, int(13 + 4.4 * np.sin(q)) + 1, 25, BRASS)  # glasses
    m.box(14, 13, 24, 17, 14, 25, BRASS); m.box(12, 6, 21, 19, 7, 24, (44, 22, 34)); m.box(5, 16, 21, 13, 18, 24, c); m.box(17, 17, 21, 25, 19, 24, c); return m


# ---------------------------------------------------------------- outside
@model
def fence():
    m = Model(120, 40, 5)
    for x in range(0, 120, 10): m.box(x, 0, 1, x + 7, 34, 4, WHITE); m.box(x + 1, 34, 1, x + 6, 36, 4, WHITE); m.box(x + 2, 36, 1, x + 5, 38, 4, WHITE)
    m.box(0, 8, 0, 120, 12, 2, CREAM2); m.box(0, 24, 0, 120, 28, 2, CREAM2); return m


@model
def tree_out():
    m = Model(70, 96, 70); m.line((35, 0, 35), (35, 46, 35), 5, OAK3); m.line((35, 30, 35), (50, 52, 40), 3, OAK3); m.line((35, 34, 35), (20, 56, 30), 3, OAK3); m.grain(OAK3, WALNUT2, 1); r = np.random.default_rng(8)
    for x, y, z, s in ((35, 74, 35, 21), (18, 62, 30, 15), (52, 60, 42, 16), (36, 58, 18, 14), (34, 60, 54, 14)): m.ball(x, y, z, s, s * .86, s, LEAF)
    m.speckle(LEAF, LEAF3, .22); m.speckle(LEAF, LEAF2, .28)
    for _ in range(40):
        a, b = r.uniform(0, 6.28), r.uniform(-.5, 1); x, y, z = 35 + 24 * np.cos(a) * np.cos(b), 66 + 18 * np.sin(b), 35 + 24 * np.sin(a) * np.cos(b); m.ball(x, y, z, 2.4, 2.4, 2.4, RED)
    return m


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in MODELS.items():
        if not ONLY or name in ONLY: make().save(name)
