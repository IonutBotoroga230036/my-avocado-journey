"""The kid, seven years old. Same bones as Mom (see build_mom.py), but a head, hands and a mouth of
its own.  python build_kid.py ../assets/kid"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/kid"])
import build_mom as M
from build_kitchen_props import Model
import build_kitchen_props as K

SKIN, SKIN2, BLUSH = M.SKIN, M.SKIN2, (242, 158, 134)
HAIR, HAIR2, HAIR3 = (74, 48, 38), (58, 38, 32), (98, 66, 48)
M.NAIL = (248, 212, 186); M.LASH = (52, 34, 28); M.HAIR2 = HAIR2
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f


@part
def head():
    """Rounder than Mom's, and the hair has never met a comb."""
    m = Model(34, 42, 34); cx, cz = 17, 15.5
    def shell(grow, ys, rx, rz, dz):
        y = m.Y; a = np.interp(y, ys, rx) + grow; b = np.interp(y, ys, rz) + grow; z0 = cz + np.interp(y, ys, dz)
        return (np.abs(m.X - cx) / a) ** 2.3 + (np.abs(m.Z - z0) / b) ** 2.3 <= 1
    ys = [2, 4, 8, 15, 23, 30, 34]; rx = [6.6, 9.6, 12.0, 12.8, 12.2, 9.4, 4.0]; rz = [5.6, 8.8, 11.2, 12.2, 12.0, 9.6, 4.0]; dz = [1.8, 1.4, .6, 0, 0, 0, 0]
    m.where(shell(0, ys, rx, rz, dz) & (m.Y > 2) & (m.Y < 34), SKIN)
    for s in (-1, 1): m.ball(cx + s * 12.8, 15.0, cz - .6, 1.9, 3.0, 2.2, SKIN); m.paint(np.hypot(np.hypot(m.X - cx - s * 14.2, m.Y - 15), m.Z - cz + .2) < 1.6, SKIN2)
    m.ball(cx, 10.6, cz + 11.9, 1.4, 1.2, 1.4, SKIN2)
    front = m.Z > cz + 4
    m.paint(front & (np.hypot(np.abs(m.X - cx) - 7.8, (m.Y - 8.4) * 1.3) < 2.6), BLUSH)
    for x, y in ((-5, 10), (-7, 11), (-3.6, 9.4), (5, 10), (7, 11), (3.6, 9.4)): m.paint(front & (np.abs(m.X - cx - x) < .7) & (np.abs(m.Y - y) < .7), (214, 146, 112))  # freckles
    hair = shell(1.7, ys, rx, rz, dz) & (m.Y < 36.5); a = np.arctan2(m.X - cx, m.Z - cz)
    edge = 23.6 + 1.9 * np.abs(np.sin(m.X * .62 + .5)) - np.where(np.abs(m.X - cx) > 9, 3.2, 0)
    mask = hair & ((m.Y > edge) | ((m.Z < cz - 1.5) & (m.Y > 8.5)) | ((np.abs(m.X - cx) > 10.6) & (m.Z < cz + 2.6) & (m.Y > 17.5)))
    ear = (np.hypot(m.Y - 15, m.Z - cz + .6) < 3.9) & (np.abs(m.X - cx) > 11)
    m.where(mask & ~ear, HAIR)
    for (x, y, z), (u, v, w), r in (((17, 34, 10), (14, 41, 5), 1.3), ((19, 34, 9), (22, 40, 4), 1.1), ((13, 33, 14), (8, 37, 13), 1.3), ((23, 32, 15), (28, 35, 16), 1.2), ((16, 34, 18), (19, 38, 23), 1.2), ((10, 28, 5), (5, 27, 1), 1.2), ((24, 27, 5), (29, 25, 2), 1.2), ((12, 26, 26), (10, 23, 29), 1.3), ((21, 26, 27), (23, 22.6, 29), 1.3)): m.line((x, y, z), (u, v, w), r, HAIR)
    g = m.g == m.c(HAIR); m.g[g & (np.sin(a * 15 + m.Y * .4) > .60)] = m.c(HAIR2); m.g[g & (np.sin(a * 10 - m.Y * .35 + 1) > .90)] = m.c(HAIR3)
    return m


@part
def mess(): m = Model(34, 20, 30); m.box(0, 0, 0, 1, 1, 1, HAIR); return m


@part
def hand_flat():
    m = M.hand_flat(); m.paint((m.Y > 3.2) & (m.Y < 6.4) & (m.X > 4) & (m.X < 7.4), (250, 216, 90)); m.paint((m.Y > 4.2) & (m.Y < 5.4) & (m.X > 5) & (m.X < 6.6), (250, 244, 226)); return m  # a plaster
@part
def hand_hold(): return M.hand_hold()
@part
def hand_fist(): return M.hand_fist()
@part
def hand_point(): return M.hand_point()


@part
def eye():
    m = Model(8, 9, 2); m.where(((np.abs(m.X - 3.5) / 3.6) ** 2.6 + (np.abs(m.Y - 4) / 4.1) ** 2.6 <= 1) & (m.Z < 1), M.WHITE); m.box(1, 7, 0, 6, 8, 2, M.LASH); m.box(6, 6, 0, 7, 7, 2, M.LASH); m.box(0, 6, 0, 1, 7, 2, M.LASH); return m
@part
def pupil():
    m = Model(5, 6, 1); m.box(0, 0, 0, 5, 6, 1, (84, 58, 42)); m.box(1, 1, 0, 4, 5, 1, M.BLACK); m.box(0, 3, 0, 2, 6, 1, M.WHITE); m.box(4, 0, 0, 5, 1, 1, (140, 102, 66)); return m
@part
def lid(): return M.lid()
@part
def brow(): m = Model(7, 3, 1); m.box(0, 0, 0, 3, 2, 1, HAIR2); m.box(2, 1, 0, 7, 3, 1, HAIR2); return m
@part
def mouth_smile():
    """One tooth is missing. It is under the bed."""
    m = Model(11, 5, 1); m.box(1, 1, 0, 10, 5, 1, M.LIPS2); m.box(0, 3, 0, 11, 5, 1, M.LIPS2); m.box(3, 0, 0, 8, 1, 1, M.LIPS2); m.box(1, 3, 0, 10, 5, 1, M.WHITE); m.box(6, 3, 0, 8, 5, 1, M.LIPS2); m.box(4, 1, 0, 8, 2, 1, M.LIPS); return m
@part
def mouth_flat(): return M.mouth_flat()
@part
def mouth_open():
    m = Model(9, 7, 1); m.box(1, 0, 0, 8, 7, 1, M.LIPS2); m.box(0, 1, 0, 9, 6, 1, M.LIPS2); m.box(1, 5, 0, 8, 7, 1, M.WHITE); m.box(5, 5, 0, 7, 7, 1, M.LIPS2); m.box(2, 0, 0, 7, 2, 1, M.LIPS); return m
@part
def mouth_hum(): return M.mouth_hum()


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in PARTS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
