"""The kid, many years later: the same head, and he has got a beard now.  python build_man.py ../assets/man"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "assets", "man")
sys.argv = [sys.argv[0], os.path.join(HERE, "..", "assets", "kid")]
import build_kid as C
from voxio import write_vox


def head():
    m = C.head(); cx, cz = 17, 15.5
    ys = [2, 4, 8, 15, 23, 30, 34]; rx = [6.6, 9.6, 12.0, 12.8, 12.2, 9.4, 4.0]; rz = [5.6, 8.8, 11.2, 12.2, 12.0, 9.6, 4.0]; dz = [1.8, 1.4, .6, 0, 0, 0, 0]
    a = np.interp(m.Y, ys, rx); b = np.interp(m.Y, ys, rz); z0 = cz + np.interp(m.Y, ys, dz)
    def shell(grow): return (np.abs(m.X - cx) / (a + grow)) ** 2.3 + (np.abs(m.Z - z0) / (b + grow)) ** 2.3 <= 1
    side = np.abs(m.X - cx); front = m.Z > cz
    mouth = (side / 5.2) ** 2 + ((m.Y - 6.6) / 2.5) ** 2 < 1
    chin = shell(1.5) & ~shell(-.6) & front & (m.Y < 9.4 + .22 * np.clip(side - 5, 0, 9)) & ~mouth
    cheek = shell(1.1) & ~shell(-.6) & (m.Z > cz - 1) & (side > 9.2) & (m.Y < 16.5)
    tip = (side / 6.5) ** 2 + ((m.Z - cz - 7.5) / 4.6) ** 2 + ((m.Y - 1.6) / 2.6) ** 2 < 1
    lip = shell(1.9) & ~shell(-.4) & front & (m.Y > 8.3) & (m.Y < 10.1) & (side < 6.4) & (side > .4)
    beard = chin | cheek | tip | lip
    m.where(beard, C.HAIR); ang = np.arctan2(m.Z - cz, m.X - cx)
    m.g[beard & (np.sin(ang * 17 + m.Y * .9) > .55)] = m.c(C.HAIR2); m.g[beard & (np.sin(ang * 12 - m.Y * .7 + 1) > .88)] = m.c(C.HAIR3)
    return m


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); m = head(); print("head", m.g.shape, write_vox(f"{OUT}/head.vox", m.g, {i: k[:3] for k, i in m.at.items()}))
