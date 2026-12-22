"""Things that hang on the kitchen walls: the cat's portrait, a clock, a child's drawing.
python build_wall_props.py ../assets/props/fine
The portrait comes from art/cat_portrait.png, one pixel per voxel. Paint over it if you like."""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from voxio import write_vox

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/props/fine"
rng = np.random.default_rng(5)
FONT = {"B": "110101110101110", "O": "111101101101111", "S": "011100010001110", "M": "101111111101101", "H": "101101111101101", "E": "111100110100111"}


class Palette:
    def __init__(self): self.at = {}
    def __call__(self, *rgb):
        rgb = tuple(int(v) for v in rgb)
        if rgb not in self.at: self.at[rgb] = len(self.at) + 1
        assert len(self.at) < 239, "too many colours"
        return self.at[rgb]
    def table(self): return {i: c for c, i in self.at.items()}


def text(g, words, x, y, z, c, size=1):
    for ch in words:
        for k, on in enumerate(FONT[ch]):
            if on == "1":
                px, py = x + (k % 3) * size, y + (4 - k // 3) * size
                g[px:px + size, py:py + size, z] = c
        x += 4 * size


def portrait():
    pal = Palette()
    img = np.asarray(Image.open(f"{HERE}/art/cat_portrait.png").convert("RGB"))
    h, w = img.shape[:2]
    b = 5  # width of the frame
    W, H = w + 2 * b, h + 2 * b
    g = np.zeros((W, H + 7, 5), np.uint8)
    gold = [pal(236, 190, 92), pal(206, 154, 62), pal(166, 114, 44), pal(250, 218, 136)]
    for x in range(W):
        for y in range(H):
            d = min(x, y, W - 1 - x, H - 1 - y)
            if d < b:
                deep = [3, 4, 5, 4, 3][d]
                tone = [gold[2], gold[1], gold[0], gold[1], gold[2]][d]
                along = x if min(y, H - 1 - y) == d else y
                if d == 2 and along % 6 == 3: tone = gold[3]
                g[x, y + 7, 0:deep] = tone
            else:
                g[x, y + 7, 0:2] = pal(*img[h - 1 - (y - b), x - b])
    for cx in (3, W - 4):  # thick corners
        for cy in (3, H - 4):
            for x in range(cx - 3, cx + 4):
                for y in range(cy - 3, cy + 4):
                    if 0 <= x < W and 0 <= y < H and (x - cx) ** 2 + (y - cy) ** 2 <= 10: g[x, y + 7, 0:5] = gold[3] if (x - cx) ** 2 + (y - cy) ** 2 <= 2 else gold[0]
    x0 = W // 2 - 13  # the brass plate below
    g[x0:x0 + 26, 0:9, 0:4] = gold[1]; g[x0 + 1:x0 + 25, 1:8, 3] = gold[3]
    text(g, "BOSS", W // 2 - 7, 2, 4, pal(74, 50, 30))
    return g, pal.table()


def clock():
    pal = Palette()
    n = 46
    g = np.zeros((n, n, 5), np.uint8)
    rim, rim2, face, ink, red = pal(52, 132, 136), pal(40, 104, 110), pal(250, 246, 234), pal(48, 46, 54), pal(204, 74, 62)
    for x in range(n):
        for y in range(n):
            dx, dy = x + 0.5 - n / 2, y + 0.5 - n / 2
            r = np.hypot(dx, dy)
            if r > n / 2: continue
            g[x, y, 0:5 if r > n / 2 - 3.2 else 2] = (rim if r < n / 2 - 1.4 else rim2) if r > n / 2 - 3.2 else face
    for k in range(12):
        a = np.pi * k / 6
        long = 4 if k % 3 == 0 else 2
        for s in np.arange(17.4 - long, 17.4, 0.4):
            x, y = int(n / 2 + np.sin(a) * s), int(n / 2 + np.cos(a) * s)
            wide = 1 if k % 3 == 0 else 0
            g[x - wide if np.sin(a) <= 0.01 else x: x + 1 + (0 if np.sin(a) <= 0.01 else wide), y - (wide if np.cos(a) <= 0.01 else 0): y + 1 + (0 if np.cos(a) <= 0.01 else wide), 1] = red if k == 0 else ink
    return g, pal.table()


def drawing():
    """Somebody small drew this for Mom: a house, a sun and a tree full of avocados."""
    pal = Palette()
    W, H = 60, 44
    g = np.zeros((W, H, 3), np.uint8)
    paper = pal(250, 247, 236); g[:, :, 0] = paper
    def dot(x, y, c, size=2):
        x, y = int(round(x)), int(round(y))
        g[max(x, 1):min(x + size, W - 1), max(y, 1):min(y + size, H - 1), 0] = c
    def line(x0, y0, x1, y1, c, size=2, shake=0.5):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 1
        for k in range(n + 1):
            t = k / n
            dot(x0 + (x1 - x0) * t + np.sin(k * 0.7) * shake, y0 + (y1 - y0) * t + np.cos(k * 0.9) * shake, c, size)
    grass, sky, sun, trunk, leaf, leaf2, pear, pip, wall, roof, ink = pal(120, 186, 84), pal(120, 180, 226), pal(250, 200, 62), pal(150, 98, 58), pal(84, 160, 78), pal(112, 184, 92), pal(44, 92, 50), pal(150, 96, 52), pal(236, 122, 98), pal(150, 70, 60), pal(60, 58, 70)
    for x in range(2, W - 3, 2): line(x, 3, x + rng.uniform(-1, 1), 6 + 2 * np.sin(x * 0.16), grass, 2, 0.3)
    for k in range(5): line(4 + k * 11, 38 + (k % 2) * 2, 11 + k * 11, 38 + (k % 2) * 2, sky, 1, 0.8)
    for a in np.arange(0, 2 * np.pi, 0.25): dot(8 + 3.4 * np.cos(a), 33 + 3.4 * np.sin(a), sun, 3)
    for a in np.arange(0.2, 2 * np.pi, 0.8): line(8 + 6 * np.cos(a), 33 + 6 * np.sin(a), 8 + 9 * np.cos(a), 33 + 9 * np.sin(a), sun, 1, 0.2)
    line(37, 7, 38, 20, trunk, 3); line(40, 7, 40, 20, trunk, 3)
    for r in np.arange(1, 11.5, 1.2):
        for a in np.arange(0, 2 * np.pi, 0.9 / r): dot(38.5 + r * 1.15 * np.cos(a), 28 + r * 0.92 * np.sin(a), leaf if rng.random() < 0.6 else leaf2, 2)
    for x, y in [(31, 25), (45, 26), (36, 33), (42, 34), (38, 24), (48, 31)]:
        for dx in range(4):
            for dy in range(5):
                if not (dy == 4 and dx in (0, 3)): dot(x + dx, y + dy, pear, 1)
        dot(x + 1, y + 1, pip, 2)
    line(17, 7, 17, 16, wall, 2); line(26, 7, 26, 16, wall, 2); line(17, 16, 26, 16, wall, 2); line(15, 16, 22, 23, roof, 2); line(22, 23, 29, 16, roof, 2); line(21, 7, 21, 11, ink, 2, 0.2)
    text(g, "MOM", 49, 12, 0, pal(222, 74, 84))
    for x, y in [(52, 20), (54, 20), (51, 19), (52, 19), (53, 19), (54, 19), (55, 19), (52, 18), (53, 18), (54, 18), (53, 17)]: g[x, y, 0] = pal(222, 74, 84)
    tape = pal(216, 222, 196)
    for x, y in [(0, H - 5), (W - 8, H - 5), (0, 0), (W - 8, 0)]: g[x:x + 8, y:y + 5, 1] = tape
    return g, pal.table()


for name, make in [("cat_portrait", portrait), ("wall_clock", clock), ("child_drawing", drawing)]:
    g, table = make()
    print(f"{name:16s} {str(g.shape):18s} {write_vox(f'{OUT}/{name}.vox', g, table):7d}  {len(table)} colours")
