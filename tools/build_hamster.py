"""The hamster, in pieces. scripts/hamster/hamster_rig.gd puts it together and moves it.
python build_hamster.py ../assets/hamster

Everything faces +z here. One voxel is 0.095."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/hamster"])
import build_kitchen_props as K
from build_kitchen_props import Model

GOLD, GOLD2, GOLD3 = (226, 154, 80), (208, 134, 64), (150, 96, 54)
CREAM, CREAM2 = (252, 244, 228), (238, 226, 206)
PINK, PINK2 = (244, 174, 168), (222, 140, 140)
INK = (30, 26, 28)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f


@model
def body():
    m = Model(44, 40, 52); cx = 22
    m.ball(cx, 18.5, 26, 20.5, 18.0, 24.0, GOLD); m.ball(cx, 16.0, 20, 21.0, 15.5, 18.0, GOLD)  # it sits on most of itself
    under = (m.Y < 11 + 3.0 * np.sin(m.X * .5) * .3) | ((m.Z > 38) & (np.abs(m.X - cx) < 11) & (m.Y < 26))
    m.paint(under, CREAM); m.paint((np.abs(m.X - cx) < 2.6 + .8 * np.sin(m.Z * .6)) & (m.Y > 30), GOLD3)
    side = (np.abs(np.hypot((m.Y - 16) / 1.0, (m.Z - 38) / 1.1) - 12) < 1.6) & (m.Y > 13) & (np.abs(m.X - cx) > 13) & (m.Z < 40); m.paint(side, GOLD3)
    m.speckle(GOLD, GOLD2, .22); m.speckle(CREAM, CREAM2, .14); return m


@model
def head():
    m = Model(36, 32, 32); cx = 18
    m.ball(cx, 15, 14, 16.0, 14.0, 14.0, GOLD); m.ball(cx, 10.5, 23, 9.5, 7.6, 7.6, CREAM)
    m.paint((np.abs(m.X - cx) > 7) & (m.Y < 15) & (m.Z > 12), CREAM); m.paint((m.Y < 8), CREAM)
    m.paint((np.abs(m.X - cx) < 2.4) & (m.Y > 21), GOLD3); m.speckle(GOLD, GOLD2, .22); m.speckle(CREAM, CREAM2, .12)
    m.ball(cx, 14.4, 29.6, 2.6, 1.8, 1.8, PINK2); m.box(cx - 1, 9, 29, cx + 1, 13, 31, PINK2)
    m.box(8, 2, 21, 28, 6, 32, None)  # room for the jaw
    m.box(cx - 3, 3, 27, cx, 8, 29, (255, 253, 244)); m.box(cx, 3, 27, cx + 3, 8, 29, (255, 253, 244)); m.paint((np.abs(m.X - cx) < .6) & (m.Y < 8) & (m.Z > 27) & (m.Y > 2), (210, 200, 186))
    for s in (-1, 1):
        for k in range(3): m.line((cx + s * 7, 10 + k * 1.6, 27), (cx + s * 13, 8.4 + k * 2.6, 28), .5, (120, 90, 66))  # whiskers
    return m


@model
def jaw():
    m = Model(16, 5, 12); m.ball(8, 4.6, 5, 7.4, 4.4, 7.0, CREAM); m.box(0, 4, 0, 16, 5, 12, None); m.paint((m.Y > 3) & (np.hypot(m.X - 8, m.Z - 5) < 5.4), (214, 96, 104)); return m


@model
def ear():
    m = Model(12, 13, 5); r = np.hypot((m.X - 6) / 5.8, (m.Y - 6.6) / 6.2); m.where((r < 1) & (m.Z < 3), GOLD2); m.where((r < .70) & (m.Z > 1) & (m.Z < 4), None); m.where((r < .70) & (m.Z < 2), PINK); return m


@model
def eye():
    m = Model(11, 12, 5); m.ball(5.5, 6, .4, 5.4, 6.0, 4.4, INK); m.paint((np.abs(m.X - 3.5) < 1.6) & (np.abs(m.Y - 8.5) < 1.6), (255, 255, 255)); m.paint((np.abs(m.X - 7.5) < 1.1) & (np.abs(m.Y - 4.0) < 1.1), (160, 160, 172)); return m


@model
def eye_dizzy():
    m = Model(11, 12, 5); m.ball(5.5, 6, .4, 5.4, 6.0, 4.4, (252, 250, 244))
    for k in range(-3, 4): m.paint((np.abs(m.X - 5.5 - k) < .9) & ((np.abs(m.Y - 6 - k) < 1.0) | (np.abs(m.Y - 6 + k) < 1.0)), INK)
    return m


@model
def lid():
    m = Model(12, 13, 5); m.ball(6, 6.5, .6, 6.0, 6.5, 4.4, GOLD2); return m


@model
def brow():
    m = Model(12, 3, 3); m.box(0, 0, 0, 12, 3, 2, GOLD3); m.box(0, 2, 0, 3, 3, 3, None); return m


@model
def cheek():
    """Goes from flat to twice the size of its head."""
    m = Model(26, 26, 26); m.ball(13, 13, 13, 12.4, 12.4, 12.4, CREAM); m.paint((m.Y > 19), GOLD); m.speckle(CREAM, CREAM2, .14); m.speckle(GOLD, GOLD2, .2); m.paint((np.hypot(m.X - 13, m.Y - 12) < 3.6) & (m.Z > 20), PINK); return m


@model
def arm():
    m = Model(9, 14, 9); m.line((4.5, 13, 4.5), (4.5, 5, 5), 3.8, GOLD); m.speckle(GOLD, GOLD2, .2); m.ball(4.5, 3, 5.4, 3.0, 2.8, 3.0, PINK)
    for x in (2.4, 4.5, 6.6): m.line((x, 2.4, 6.4), (x, 1.2, 8.4), .8, PINK)
    return m


@model
def foot():
    m = Model(10, 6, 16); m.ball(5, 2.4, 7, 4.6, 2.6, 7.0, PINK)
    for x in (1.8, 4.0, 6.2, 8.4): m.line((x, 1.4, 12), (x, 1.2, 15), .9, PINK2)
    m.box(0, 5, 0, 10, 6, 16, None); return m


@model
def tail():
    m = Model(6, 6, 7); m.ball(3, 3, 3.4, 2.6, 2.6, 3.2, PINK); return m


@model
def cave():
    """The inside of a cheek. A place for things, not for guests. Voxels of 0.2."""
    m = Model(104, 58, 84); P1, P2, P3, P4 = (236, 132, 136), (222, 112, 122), (206, 92, 108), (246, 158, 156); c = (52, 25, 42)
    a = np.arctan2(m.Z - c[2], m.X - c[0]); fold = .030 * np.sin(m.X * .33 + np.sin(m.Z * .16) * 2) + .022 * np.sin(m.Y * .42 + a * 3)
    r = np.sqrt(((m.X - c[0]) / 46) ** 2 + ((m.Y - c[1]) / 27) ** 2 + ((m.Z - c[2]) / 36) ** 2) + fold
    m.where(r > 1, P1); wave = np.sin(m.X * .33 + np.sin(m.Z * .16) * 2) + np.sin(m.Y * .42 + a * 3)
    m.paint(wave > .9, P4); m.paint(wave < -.9, P2); m.paint(wave < -1.5, P3)
    ground = 9.5 + 1.3 * np.sin(m.X * .15) * np.cos(m.Z * .13) + 3.6 * np.clip((np.hypot((m.X - c[0]) / 44, (m.Z - c[2]) / 34) - .62) / .38, 0, 1) ** 2 * 3
    m.where((m.Y < ground) & (r < 1.05), P4); m.paint((m.Y < ground) & (r < 1.0) & ((np.hypot(m.X % 9 - 4.5, m.Z % 9 - 4.5) < 1.6)), P1)
    throat = (np.hypot(m.Y - 21, m.Z - c[2]) < 9.0) & (m.X > 84); m.where(throat, None); ring = (np.hypot(m.Y - 21, m.Z - c[2]) >= 9.0) & (np.hypot(m.Y - 21, m.Z - c[2]) < 11.6) & (m.X > 84) & (m.X < 98) & (m.Y > 9); m.where(ring, P3)
    for k in range(6): m.paint(ring & (np.abs(np.arctan2(m.Y - 21, m.Z - c[2]) - (k - 2.5) * 1.05) < .10), P2)
    m.speckle(P1, P2, .05); m.speckle(P4, P1, .06); return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in MODELS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
