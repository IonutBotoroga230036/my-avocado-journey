"""Sculpts the cat as separate voxel parts.  python build_cat.py ../assets/cat

The cat looks towards -z. Each part is saved with a pivot (see cat.json) so scripts/cat/cat_rig.gd
can pose it. Coat colours live in cat_rig.gd (COATS): palette 1 = fur, 2 = stripes, 3 = white bits.
"""
import sys, os, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxio import write_vox

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/cat"
VS = 0.1  # size of one voxel in game units
FUR, STRIPE, WHITE, PINK, PINK2, PUPIL, COLLAR, BELL, NOSE, RIM = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
EYE, STAR, ZED, HEART, ALERT = 240, 241, 242, 243, 244
P = {FUR: (44, 44, 54), STRIPE: (58, 58, 70), WHITE: (246, 243, 236), PINK: (240, 160, 168), PINK2: (214, 122, 134), PUPIL: (18, 18, 22),
     COLLAR: (206, 58, 52), BELL: (242, 196, 84), NOSE: (228, 120, 132), RIM: (120, 146, 40),
     EYE: (214, 234, 96), STAR: (255, 226, 110), ZED: (190, 224, 255), HEART: (255, 120, 140), ALERT: (255, 96, 60)}
pivots = {}


class Part:
    def __init__(self, lo, hi):
        self.lo = np.floor(np.array(lo) / VS).astype(int)
        self.hi = np.ceil(np.array(hi) / VS).astype(int)
        self.g = np.zeros(self.hi - self.lo, np.uint8)
        i = np.indices(self.g.shape)
        self.x, self.y, self.z = [(i[k] + self.lo[k] + 0.5) * VS for k in range(3)]

    def ell(self, c, r, color, where=None):
        m = ((self.x - c[0]) / r[0]) ** 2 + ((self.y - c[1]) / r[1]) ** 2 + ((self.z - c[2]) / r[2]) ** 2 <= 1
        return self.put(m, color, where)

    def cap(self, a, b, ra, rb, color, where=None):
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        t = np.clip(((self.x - a[0]) * d[0] + (self.y - a[1]) * d[1] + (self.z - a[2]) * d[2]) / (d @ d), 0, 1)
        r = ra + (rb - ra) * t
        m = (self.x - a[0] - d[0] * t) ** 2 + (self.y - a[1] - d[1] * t) ** 2 + (self.z - a[2] - d[2] * t) ** 2 <= r * r
        return self.put(m, color, where)

    def put(self, m, color, where=None):
        if where is not None:
            m = m & where
        self.g[m] = color
        return self

    def paint(self, m, color):
        self.g[m & (self.g > 0)] = color
        return self

    def save(self, name):
        full = self.g
        f = np.argwhere(full > 0)
        a, b = f.min(0), f.max(0) + 1
        self.g = full[a[0]:b[0], a[1]:b[1], a[2]:b[2]]
        lo = self.lo + a
        pivots[name] = [round(float(v * VS), 3) for v in lo]  # corner of voxel (0,0,0) relative to the pivot
        n = write_vox(f"{OUT}/{name}.vox", self.g, P)
        print(f"{name:12s} {self.g.shape} {n}")


def stripes(p, k=5.2, phase=0.0, amount=0.55):
    return np.sin(p.z * k + np.abs(p.x) * 1.4 + phase) > amount


# torso, front half. Pivot in the middle of the spine.
p = Part((-1.2, -1.3, -2.2), (1.2, 1.5, 0.9))
p.ell((0, 0, -0.35), (0.92, 1.0, 1.15), FUR).ell((0, 0.05, -1.0), (0.86, 0.98, 0.85), FUR).cap((0, 0.3, -1.0), (0, 0.72, -1.6), 0.74, 0.66, FUR)
p.paint(stripes(p) & (p.y > 0.1), STRIPE)
p.paint((p.y < -0.45 + 0.12 * np.sin(p.z * 6)) | ((p.z < -1.15) & (np.abs(p.x) < 0.52 - 0.25 * (p.y - 0.2)) & (p.y < 0.75)), WHITE)
p.save("chest")
# torso, back half
p = Part((-1.3, -1.4, -0.9), (1.3, 1.3, 2.2))
p.ell((0, -0.02, 0.35), (0.94, 1.0, 1.15), FUR).ell((0, -0.02, 1.0), (1.02, 1.04, 0.98), FUR)
p.paint(stripes(p) & (p.y > 0.0), STRIPE)
p.paint(p.y < -0.55 + 0.1 * np.sin(p.z * 5), WHITE)
p.save("hips")
# head. Pivot at the neck.
p = Part((-1.9, -1.2, -2.3), (1.9, 1.7, 0.7))
p.ell((0, 0.35, -0.65), (1.22, 1.02, 0.98), FUR).ell((-0.72, 0.08, -0.85), (0.56, 0.56, 0.6), FUR).ell((0.72, 0.08, -0.85), (0.56, 0.56, 0.6), FUR)
p.paint((np.sin(np.abs(p.x) * 7.5) > 0.35) & (p.y > 0.95) & (p.z < -0.2), STRIPE)
p.paint((np.abs(p.x) < 0.16 + 0.10 * (0.9 - p.y)) & (p.z < -1.0) & (p.y < 1.05), WHITE)
p.ell((-0.27, -0.06, -1.52), (0.36, 0.31, 0.36), WHITE).ell((0.27, -0.06, -1.52), (0.36, 0.31, 0.36), WHITE)
p.paint((p.y < -0.12) & (p.z < -0.8), WHITE)
p.put((np.abs(p.x) < 0.16) & (np.abs(p.y - 0.17) < 0.1) & (np.abs(p.z + 1.84) < 0.1), NOSE)
p.put((np.abs(p.x) < 0.06) & (p.y > -0.2) & (p.y < 0.07) & (p.z > -1.92) & (p.z < -1.75), PINK2)
for s in (-1, 1):  # flat eye sockets, the eyes themselves are separate parts
    e = ((p.x - s * 0.56) / 0.44) ** 2 + ((p.y - 0.46) / 0.39) ** 2 <= 1
    p.g[e & (p.z < -1.4)] = 0
    p.put(e & (p.z > -1.4) & (p.z < -1.0), FUR)
    for dy, sl in ((0.02, 0.09), (-0.16, -0.03)):  # whiskers
        for t in np.linspace(0, 1, 14):
            q = (s * (0.5 + 1.25 * t), dy + sl * t * 1.6, -1.62 + 0.3 * t)
            i = np.floor(np.array(q) / VS).astype(int) - p.lo
            if (i >= 0).all() and (i < p.g.shape).all():
                p.g[tuple(i)] = WHITE
p.save("head")
p = Part((-0.6, -0.5, -1.2), (0.6, 0.3, 0.3)).ell((0, -0.1, -0.5), (0.42, 0.2, 0.55), WHITE)
p.paint(p.y > -0.02, PINK2)
p.save("jaw")


def plate(name, rows, colors):
    """Flat pixel drawing, one voxel thick, centred on its pivot and facing -z."""
    h, w = len(rows), len(rows[0])
    g = np.zeros((w, h, 1), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                g[w - 1 - x, h - 1 - y, 0] = colors[ch]
    pivots[name] = [-w * VS / 2, -h * VS / 2, 0.0]
    write_vox(f"{OUT}/{name}.vox", g, P)


C = {"Y": EYE, "G": RIM, "#": PUPIL, "W": WHITE, "f": FUR, "s": STRIPE}
plate("eye", ["..GGGG..", ".GYYYYG.", "GYYYYYYG", "GYYYYYYG", "GYYYYYYG", ".GYYYYG.", "..GGGG.."], C)
plate("pupil_slit", ["##", "W#", "##", "##", "##"], C)
plate("pupil_mid", [".##.", "WW##", "WW##", "####", ".##."], C)
plate("pupil_big", [".####.", "WW####", "WW####", "#####W", ".####."], C)
plate("pupil_dizzy", ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"], C)
plate("lid", ["..ffff..", ".ffffff.", "ffffffff", "ffffffff", "#ffffff#", ".#ffff#.", "..####.."], C)
# ear
p = Part((-0.5, -0.2, -0.3), (0.5, 1.0, 0.3))
w = 0.46 * (1 - np.clip(p.y, 0, 1) / 0.95)
p.put((np.abs(p.x) <= w) & (p.y < 0.92) & (np.abs(p.z) < 0.2), FUR)
p.put((np.abs(p.x) <= w - 0.16) & (p.y > 0.0) & (p.y < 0.62) & (p.z < -0.08), PINK)
p.save("ear")
# front leg, back leg
p = Part((-0.6, -1.4, -0.6), (0.6, 0.6, 0.6)).cap((0, 0.05, 0), (0, -1.05, 0), 0.44, 0.31, FUR); p.paint(np.sin(p.y * 9) > 0.6, STRIPE); p.save("fleg_up")
p = Part((-0.6, -1.5, -0.9), (0.6, 0.5, 0.6)).cap((0, 0, 0), (0, -0.82, 0), 0.3, 0.27, FUR).ell((0, -0.86, -0.14), (0.37, 0.25, 0.47), FUR)
p.g[(p.y < -1.0)] = 0
p.paint(p.y < -0.38, WHITE); p.paint((p.y < -0.72) & (p.z < -0.5) & (np.abs(np.abs(p.x) - 0.15) < 0.05), PINK); p.save("fleg_lo")
p = Part((-0.8, -1.5, -0.9), (0.8, 0.8, 0.9)).cap((0, 0.05, 0.05), (0, -1.05, 0), 0.62, 0.33, FUR); p.paint(np.sin(p.y * 7) > 0.55, STRIPE); p.save("bleg_up")
p = Part((-0.6, -1.5, -0.9), (0.6, 0.5, 0.6)).cap((0, 0, 0), (0, -0.82, 0), 0.32, 0.26, FUR).ell((0, -0.86, -0.18), (0.36, 0.24, 0.52), FUR)
p.g[(p.y < -1.0)] = 0
p.paint(p.y < -0.6, WHITE); p.save("bleg_lo")
# tail: seven links pointing back
for i in range(7):
    r = 0.27 - 0.012 * i
    p = Part((-0.4, -0.4, -0.3), (0.4, 0.4, 0.9)).cap((0, 0, 0), (0, 0, 0.5), r, r - 0.012, FUR if i % 2 == 0 else STRIPE)
    if i == 6:
        p.paint(p.z > 0.05, WHITE)
    p.save(f"tail{i}")
# collar with a bell
p = Part((-1.0, -0.2, -1.0), (1.0, 0.2, 1.0)); r = np.sqrt(p.x ** 2 + p.z ** 2)
p.put((r < 0.80) & (r > 0.60) & (np.abs(p.y) < 0.1), COLLAR); p.save("collar")
p = Part((-0.3, -0.3, -0.3), (0.3, 0.3, 0.3)).ell((0, 0, 0), (0.2, 0.2, 0.2), BELL); p.paint((p.y < -0.05) & (np.abs(p.x) < 0.06), PUPIL); p.save("bell")


def symbol(name, rows, color, depth=2):
    h, w = len(rows), len(rows[0])
    g = np.zeros((w, h, depth), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                g[x, h - 1 - y, :] = color
    pivots[name] = [-w * VS / 2, -h * VS / 2, -depth * VS / 2]
    write_vox(f"{OUT}/{name}.vox", g, P)


symbol("star", ["...#...", "...#...", ".#####.", "..###..", ".##.##.", ".#...#."], STAR)
symbol("zed", ["#####", "...#.", "..#..", ".#...", "#####"], ZED)
symbol("heart", [".#.#.", "#####", "#####", ".###.", "..#.."], HEART)
symbol("alert", ["###", "###", "###", "###", ".#.", "...", "###", "###"], ALERT)
json.dump(pivots, open(f"{OUT}/cat.json", "w"), indent=1)
