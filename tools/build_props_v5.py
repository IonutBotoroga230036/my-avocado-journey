"""Version 0.5: a bow that is held by its grip, a lime that looks like one, and butter to slide on.
python build_props_v5.py ../assets/props"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxio import write_vox
OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/props"
rng = np.random.default_rng(3)


class Paint:
    """Hands out palette numbers. Ask for the same colour twice and you get the same number."""
    def __init__(self): self.at = {}
    def __call__(self, r, g, b):
        k = (int(r), int(g), int(b))
        if k not in self.at: self.at[k] = len(self.at) + 1
        return self.at[k]
    def glow(self, r, g, b, i=240):
        self.at[(int(r), int(g), int(b), "glow")] = i; return i
    def table(self): return {i: k[:3] for k, i in self.at.items()}


def save(name, g, c):
    print(f"{name:16s} {str(g.shape):18s} {write_vox(f'{OUT}/{name}.vox', g, c.table()):7d}")


def bow():
    """Side view: x is thin, y is up, +z is where the toothpick flies. The knob of the wishbone is the grip."""
    c = Paint(); bone, bone2, red, red2, twine, twine2 = c(246, 236, 212), c(224, 208, 174), c(206, 52, 44), c(160, 34, 34), c(250, 246, 232), c(206, 60, 52)
    g = np.zeros((3, 33, 15), np.uint8); mid = 16
    for t in np.linspace(0, 1, 60):
        z = 12.4 - 1.2 * t - 9.6 * t ** 2.2
        for side in (1, -1):
            y = mid + side * (2.0 + 13.6 * t)
            r = 1.35 if t < 0.55 else (1.05 if t < 0.88 else 1.45)  # the ends of a wishbone are thicker
            for yy in range(int(y - 2), int(y + 3)):
                for zz in range(int(z - 2), int(z + 3)):
                    if 0 <= yy < 33 and 0 <= zz < 15 and (yy + .5 - y) ** 2 + (zz + .5 - z) ** 2 <= r * r + .5:
                        g[0 if r > 1.2 else 1:3 if r > 1.2 else 2, yy, zz] = bone2 if (yy * 3 + zz) % 7 == 0 else bone
    g[1, mid - 1:mid + 2, 13:15] = bone; g[1, mid, 14] = bone2  # the flat knob in front
    for y in range(mid - 4, mid + 5):  # rubber band, wound around the middle
        for z in range(10, 14): g[:, y, z] = red2 if (y + z // 3) % 3 == 0 else red
    for y in range(2, 31): g[1, y, 1] = twine2 if y % 3 == 0 else twine
    for y in (2, 3, 29, 30): g[:, y, 1:4] = twine2  # tied to both ends
    save("bow", g, c)


def lime():
    c = Paint(); skin, skin2, pith, flesh, flesh2, shine = c(74, 148, 36), c(98, 176, 44), c(244, 250, 222), c(172, 220, 58), c(198, 236, 98), c(226, 248, 150)
    n = 27; g = np.zeros((n, n, 7), np.uint8)
    for x in range(n):
        for y in range(n):
            dx, dy = x + .5 - n / 2, y + .5 - n / 2; r = np.hypot(dx, dy); a = np.degrees(np.arctan2(dy, dx)) % 45
            if r > 13.4: continue
            if r > 11.6: k = skin2 if rng.random() < .25 else skin
            elif r > 10.3 or r < 1.7: k = pith
            elif min(a, 45 - a) * np.pi / 180 * r < 0.75: k = pith
            else: k = shine if 8.2 < r < 9.2 and 14 < a < 24 else (flesh2 if rng.random() < .3 else flesh)
            g[x, y, 1:6] = skin if r > 12.4 else k
            if r <= 12.4: g[x, y, 0:7] = k
    save("lime_slice", g, c)


def butter():
    c = Paint(); b, b2, b3, foil, foil2, foil3 = c(250, 222, 118), c(244, 208, 96), c(255, 238, 160), c(214, 220, 230), c(176, 186, 202), c(238, 242, 248)
    def block(name, w, h, d, wrap):
        g = np.zeros((w, h, d), np.uint8); g[:, 1:, 1:-1] = b
        m = rng.random(g.shape); g[(g == b) & (m < .10)] = b2; g[:, h - 1, 1:-1] = np.where(rng.random((w, d - 2)) < .16, b3, b)
        g[:, 0, :] = foil2
        for x in range(w):  # the torn silver paper
            up = int(h * (1.0 if x >= w - wrap else 0.30 + 0.16 * np.sin(x * 0.55) + 0.08 * np.sin(x * 1.7)))
            for z in (0, d - 1): g[x, 0:max(up, 1), z] = [foil, foil2, foil3][(x // 2 + z) % 3]
        for x in range(w - wrap, w): g[x, h - 1, :] = [foil, foil3, foil][x % 3]
        g[w - 1, :, :] = foil
        save(name, g, c)
    block("butter_slide", 46, 9, 24, 3); block("butter_pat", 20, 8, 22, 0)


bow(); lime(); butter()
