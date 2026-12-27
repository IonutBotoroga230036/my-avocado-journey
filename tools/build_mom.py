"""Mom, in pieces. scripts/level/mom.gd puts them together and moves them.
python build_mom.py ../assets/mom [names...]

The front faces +z. Body parts have voxels of 0.15 units, the head 0.12, the hands 0.1. What she wears
is recoloured in mom.gd, so the clothes only need two colours each: see CLOTHES there."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/mom"])
import build_kitchen_props as K
from build_kitchen_props import Model

SKIN, SKIN2, BLUSH = (240, 190, 156), (228, 172, 138), (240, 164, 138)
HAIR, HAIR2, HAIR3 = (104, 64, 44), (84, 50, 36), (132, 84, 58)
TOP, TOP2, LEGS, LEGS2, SHOE, SHOE2 = (232, 176, 72), (212, 152, 54), (72, 98, 142), (60, 82, 124), (126, 78, 52), (240, 236, 226)
NAIL, LIPS, LIPS2, WHITE, IRIS, IRIS2, BLACK, GOLD, LASH = (226, 92, 108), (196, 84, 80), (122, 40, 48), (250, 250, 248), (104, 74, 48), (140, 102, 66), (30, 24, 26), (244, 200, 80), (58, 36, 30)
rng = np.random.default_rng(4)
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f
def limb(w, h, r0, r1, a, b, knit=True, flat=1.0, cap=0):
    """Hangs down from the top. r0 at the top, r1 at the bottom."""
    m = Model(w, h, w); c = w / 2; r = r1 + (r0 - r1) * (m.Y / h)
    if cap: r = r * np.sqrt(np.clip(1 - np.clip((m.Y - (h - cap)) / cap, 0, 1) ** 2.4, .02, 1))  # a round shoulder
    q = (np.abs(m.X - c) / r) ** 2.3 + (np.abs(m.Z - c) / (r * flat)) ** 2.3
    m.where(q <= 1, a)
    if knit: m.paint(((m.Y.astype(int) + (np.arctan2(m.Z - c, m.X - c) * 6).astype(int)) % 4 == 0), b)
    else: m.speckle(a, b, .16)
    return m


@part
def head():
    m = Model(34, 42, 34); cx, cz = 17, 15.5
    def shell(grow, ys, rx, rz, dz):
        y = m.Y; a = np.interp(y, ys, rx) + grow; b = np.interp(y, ys, rz) + grow; z0 = cz + np.interp(y, ys, dz)
        return (np.abs(m.X - cx) / a) ** 2.3 + (np.abs(m.Z - z0) / b) ** 2.3 <= 1
    ys = [2, 5, 10, 17, 25, 31, 35]; rx = [5.6, 8.8, 10.9, 11.6, 11.2, 8.8, 3.6]; rz = [5.2, 8.4, 10.6, 11.7, 11.4, 9.0, 3.6]; dz = [2.4, 1.8, .8, 0, 0, 0, 0]
    skull = shell(0, ys, rx, rz, dz) & (m.Y > 2) & (m.Y < 35); m.where(skull, SKIN)
    for s in (-1, 1): m.ball(cx + s * 11.6, 16.5, cz - .6, 1.7, 2.8, 2.0, SKIN); m.ball(cx + s * 12.2, 13.0, cz - .4, .8, 1.2, .8, GOLD)
    m.ball(cx, 11.6, cz + 11.6, 1.3, 1.2, 1.5, SKIN2)  # nose
    front = m.Z > cz + 5
    m.paint(front & (np.hypot(np.abs(m.X - cx) - 7.4, (m.Y - 9.0) * 1.3) < 2.3), BLUSH)
    hair = shell(1.5, ys, rx, rz, dz) & (m.Y < 37)
    part_line = 25.2 + (m.X - cx) * .22 + np.where(m.X > cx + 6, (m.X - cx - 6) * .5, 0)  # swept to one side
    mask = hair & ((m.Y > part_line) | ((m.Z < cz - 2.5) & (m.Y > 7)) | ((np.abs(m.X - cx) > 9.4) & (m.Z < cz + 3.5) & (m.Y > 19)) | ((np.abs(m.X - cx) > 9.6) & (m.Z < cz + 5.5) & (m.Y > 22.5)))
    ear = (np.hypot(m.Y - 16, m.Z - cz + .6) < 3.4) & (np.abs(m.X - cx) > 10)
    m.where(mask & ~ear, HAIR)
    m.ball(cx, 36, cz - 7, 6.2, 5.4, 6.0, HAIR); m.where((np.hypot(np.hypot(m.X - cx, (m.Z - cz + 6)) - 5, m.Y - 32) < 1.3), (206, 74, 84))  # a bun and its band
    a = np.arctan2(m.Z - cz, m.X - cx); g = m.g == m.c(HAIR); m.g[g & (np.sin(a * 13 + m.Y * .35) > .62)] = m.c(HAIR2); m.g[g & (np.sin(a * 9 - m.Y * .3 + 1) > .9)] = m.c(HAIR3)
    return m
@part
def mess():
    """Before the first coffee."""
    m = Model(34, 20, 30)
    for (x, y, z), (u, v, w) in (((10, 4, 14), (4, 12, 16)), ((22, 4, 12), (29, 11, 15)), ((17, 8, 8), (13, 18, 9)), ((19, 8, 7), (24, 17, 5)), ((14, 5, 20), (11, 9, 27)), ((26, 2, 10), (32, 4, 6))): m.line((x, y, z), (u, v, w), .8, HAIR)
    m.speckle(HAIR, HAIR3, .3); return m
@part
def neck():
    m = Model(12, 12, 12); m.tube(6, 6, 4.6, 0, 12, SKIN); m.paint(m.Y > 9, SKIN2); return m
@part
def torso():
    m = Model(40, 43, 26); cx, cz = 20, 13; y = m.Y
    rx = np.interp(y, [0, 4, 12, 26, 33, 38], [13.4, 12.6, 11.4, 14.6, 16.6, 10.0]); rz = np.interp(y, [0, 4, 12, 25, 33, 38], [9.4, 8.8, 7.8, 9.6, 8.0, 6.0]); dz = np.interp(y, [0, 12, 25, 38], [0, 0, 1.0, -.6])
    m.where(((np.abs(m.X - cx) / rx) ** 2.4 + (np.abs(m.Z - cz - dz) / rz) ** 2.4 <= 1) & (y < 38), TOP); m.tube(cx, cz - .8, 6.2, 36, 43, TOP); m.tube(cx, cz - .8, 4.9, 39, 43, None)
    a = np.arctan2(m.Z - cz, m.X - cx); cable = np.abs(((m.X - cx + 2.4 * np.sin(y * .55)) % 9) - 4.5) < 1; m.paint(cable & (y > 5) & (y < 36), TOP2); m.paint((y < 4) & (np.sin(a * 26) > .2), TOP2); m.paint((y > 38) & (np.sin(a * 16) > .3), TOP2); m.speckle(TOP, TOP2, .05); return m
@part
def hips():
    m = Model(34, 18, 24); y = m.Y; rx = np.interp(y, [0, 6, 18], [13.4, 14.0, 12.8]); rz = np.interp(y, [0, 6, 18], [9.6, 10.2, 9.0]); m.where((np.abs(m.X - 17) / rx) ** 2.4 + (np.abs(m.Z - 12) / rz) ** 2.4 <= 1, LEGS); m.speckle(LEGS, LEGS2, .16); m.paint((y > 15), LEGS2); m.box(16, 14, 20, 19, 18, 24, None); return m
@part
def thigh(): return limb(16, 36, 7.6, 5.9, LEGS, LEGS2, False)
@part
def shin(): return limb(14, 32, 6.0, 4.7, LEGS, LEGS2, False)
@part
def foot():
    m = Model(12, 8, 24); w = 5.6 - np.clip(m.Z - 17, 0, None) ** 2 * .06; m.where((np.abs(m.X - 6) < w) & (m.Y < 7.6 - np.clip(m.Z - 9, 0, None) * .22) & (m.Y > 1), SHOE); m.where((np.abs(m.X - 6) < w + .2) & (m.Y < 1.4), SHOE2); m.speckle(SHOE, tuple(int(c * .88) for c in SHOE), .14); return m
@part
def upper_arm(): return limb(13, 31, 6.0, 4.9, TOP, TOP2, cap=7)
@part
def forearm():
    m = limb(12, 28, 5.2, 4.2, TOP, TOP2); a = np.arctan2(m.Z - 6, m.X - 6); m.paint((m.Y < 5) & (np.sin(a * 12) > .1), TOP2); m.where((np.hypot(m.X - 6, m.Z - 6) < 4.9) & (m.Y > 1) & (m.Y < 5), TOP); m.paint((m.Y < 5) & (np.sin(a * 12) > .1), TOP2); m.where((np.hypot(m.X - 6, m.Z - 6) < 3.0) & (m.Y < 2), SKIN); return m


def fingers(m, tips, z0, z1, back):
    for i, (x, low) in enumerate(tips): m.box(x, low, z0, x + 3, 12, z1, SKIN); m.box(x, low, back, x + 3, low + 2, back + 1, NAIL)
@part
def hand_flat():
    """The palm looks to +z, the thumb is at +x."""
    m = Model(20, 25, 8); m.box(1, 9, 1, 14, 21, 6, SKIN); m.box(3, 21, 1, 12, 25, 6, SKIN); fingers(m, ((1, 2), (4, 0), (8, 1), (11, 4)), 2, 5, 1); m.line((13, 17, 3.5), (18, 10, 4.5), 1.9, SKIN); m.box(17, 8, 2, 20, 10, 3, NAIL); m.speckle(SKIN, SKIN2, .08); return m.bevel()
@part
def hand_hold():
    """Curved around something as big as an avocado. It sits in front of the palm."""
    m = Model(22, 29, 20); m.box(1, 14, 0, 14, 25, 5, SKIN); m.box(3, 25, 0, 12, 29, 5, SKIN)
    for x, out, low in ((2.6, -.9, 1.6), (5.9, -.3, .2), (9.3, .3, .2), (12.5, .9, 1.8)):  # four fingers, three bones each
        p = [(x, 15, 2.6), (x + out * .4, 10, 2.8), (x + out, 5.4 + low * .4, 5.2), (x + out * 1.2, 2.4 + low, 9.4)]
        for i in range(3): m.line(p[i], p[i + 1], 1.75 - i * .12, SKIN)
        m.line((p[3][0], p[3][1] - 1.3, p[3][2] - .6), (p[3][0], p[3][1] - 1.1, p[3][2] + .9), .9, NAIL)
    for i, (q, r) in enumerate((((12.0, 22, 3), (17.0, 17.6, 7.0)), ((17.0, 17.6, 7.0), (16.4, 12.6, 12.6)))): m.line(q, r, 2.15 - i * .3, SKIN)
    m.line((17.8, 12.6, 12.2), (17.6, 11.6, 13.4), 1.0, NAIL); m.speckle(SKIN, SKIN2, .08); return m
@part
def hand_fist():
    """Around a handle that points to +x."""
    m = Model(17, 24, 17)
    m.ball(7.5, 15, 4.4, 7.0, 8.6, 3.9, SKIN); m.box(2, 12, 1, 13, 19, 6, SKIN); m.box(3, 19, 1, 12, 24, 7, SKIN)
    for x, y in ((2.4, 9.2), (5.8, 8.4), (9.3, 8.4), (12.6, 9.4)):  # knuckle, over the handle, and back to the palm
        p = [(x, y, 2.9), (x, y - 3.6, 5.6), (x, y - 3.2, 10.4), (x, y + 1.6, 12.8), (x, y + 4.4, 11.2)]
        for i in range(4): m.line(p[i], p[i + 1], 1.85 if i else 2.0, SKIN)
        m.paint((np.abs(m.X - x - 1.72) < .5) & (m.Y < y + 1.5) & (m.X < 14), SKIN2)  # the line between two fingers
    m.line((13.0, 17, 7), (13.2, 14.6, 12.4), 2.0, SKIN); m.line((13.2, 14.6, 12.4), (8.0, 14.4, 14.2), 1.8, SKIN); m.box(6, 14, 14, 9, 16, 16, NAIL); m.speckle(SKIN, SKIN2, .06); return m


@part
def hand_point():
    """One finger is out, to find out whether something is soft. It points down, the thumb is at +x."""
    m = Model(18, 31, 16); m.box(1, 16, 1, 14, 26, 6, SKIN); m.box(3, 26, 1, 12, 31, 6, SKIN)
    for x in (2.6, 5.9, 9.2):  # three fingers sleep in the palm
        p = [(x, 17, 3.2), (x, 13.0, 5.4), (x, 13.4, 9.6), (x, 17.4, 9.4)]
        for i in range(3): m.line(p[i], p[i + 1], 1.8, SKIN)
        m.paint((np.abs(m.X - x - 1.68) < .5) & (m.Y < 17) & (m.Z > 5), SKIN2)
    m.line((12.5, 18, 3.4), (12.5, 9.6, 3.6), 1.95, SKIN); m.line((12.5, 9.6, 3.6), (12.5, 1.9, 4.2), 1.75, SKIN)
    m.box(11, 0, 1, 14, 3, 3, NAIL); m.where((m.Z < 2.2) & (m.Y < 4) & (np.abs(m.X - 12.5) > 1.6), None)
    m.line((14.6, 23, 4.6), (14.4, 17.6, 9.6), 2.1, SKIN); m.line((14.4, 17.6, 9.6), (8.6, 15.8, 12.0), 1.8, SKIN); m.box(7, 15, 13, 10, 17, 14, NAIL)
    m.speckle(SKIN, SKIN2, .06); return m


# ------------------------------------------------------------ the face. Small parts, so it can move
@part
def eye():
    """The lashes point away from the nose, to +x."""
    m = Model(8, 9, 2); m.where((np.abs(m.X - 3.5) / 3.6) ** 2.6 + (np.abs(m.Y - 4) / 4.1) ** 2.6 <= 1, None); m.where(((np.abs(m.X - 3.5) / 3.6) ** 2.6 + (np.abs(m.Y - 4) / 4.1) ** 2.6 <= 1) & (m.Z < 1), WHITE)
    m.box(1, 7, 0, 6, 8, 2, LASH); m.box(5, 6, 0, 7, 7, 2, LASH); m.box(7, 7, 0, 8, 8, 2, LASH); m.box(0, 6, 0, 1, 7, 2, LASH); return m
@part
def pupil():
    m = Model(4, 5, 1); m.box(0, 0, 0, 4, 5, 1, IRIS); m.box(1, 1, 0, 3, 4, 1, BLACK); m.box(0, 3, 0, 2, 5, 1, WHITE); m.box(3, 0, 0, 4, 1, 1, IRIS2); return m
@part
def lid():
    m = Model(7, 8, 1); m.where((np.abs(m.X - 3.5) / 3.6) ** 2.6 + (np.abs(m.Y - 4) / 4.1) ** 2.6 <= 1, SKIN2); m.box(1, 0, 0, 6, 1, 1, LASH); return m
@part
def brow():
    """The high end is at +x."""
    m = Model(7, 3, 1); m.box(0, 0, 0, 3, 1, 1, HAIR2); m.box(2, 1, 0, 6, 2, 1, HAIR2); m.box(6, 0, 0, 7, 1, 1, HAIR2); return m
@part
def mouth_smile():
    m = Model(9, 4, 1); m.box(2, 0, 0, 7, 1, 1, LIPS); m.box(1, 1, 0, 3, 2, 1, LIPS); m.box(6, 1, 0, 8, 2, 1, LIPS); m.box(0, 2, 0, 1, 3, 1, LIPS); m.box(8, 2, 0, 9, 3, 1, LIPS); return m
@part
def mouth_flat(): m = Model(6, 2, 1); m.box(0, 0, 0, 5, 1, 1, LIPS); m.box(5, 1, 0, 6, 2, 1, LIPS); return m
@part
def mouth_open():
    m = Model(7, 5, 1); m.box(1, 0, 0, 6, 5, 1, LIPS2); m.box(0, 1, 0, 7, 5, 1, LIPS2); m.box(1, 4, 0, 6, 5, 1, WHITE); m.box(2, 0, 0, 5, 2, 1, LIPS); return m
@part
def mouth_hum(): m = Model(3, 3, 1); m.box(0, 0, 0, 3, 3, 1, LIPS); m.box(1, 1, 0, 2, 2, 1, LIPS2); return m
@part
def note():
    """What humming looks like."""
    m = Model(9, 12, 2); m.box(0, 0, 0, 4, 3, 2, (255, 226, 120, 1)); m.box(3, 1, 0, 4, 12, 2, (255, 226, 120, 1)); m.box(4, 9, 0, 8, 12, 2, (255, 226, 120, 1)); m.box(7, 6, 0, 8, 10, 2, (255, 226, 120, 1)); return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in PARTS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
