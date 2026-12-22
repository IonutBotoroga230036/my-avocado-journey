"""Builds every kitchen prop as a MagicaVoxel .vox file.  python build_props.py ../assets/props

Grids are [x right, y up, z towards the viewer]. The front of a prop faces +z.
Open any result in MagicaVoxel to repaint it, or change the code here and run again.
"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxio import write_vox

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/props"
rng = np.random.default_rng(11)

P = {}
def col(name, idx, *rgb):
    P[idx] = rgb
    globals()[name] = idx

col("OAK", 1, 206, 154, 100); col("OAK2", 2, 188, 136, 84); col("OAK3", 3, 146, 100, 60); col("WALNUT", 4, 98, 64, 42)
col("CREAM", 5, 240, 230, 208); col("CREAM2", 6, 218, 205, 178); col("SAGE", 7, 138, 170, 134); col("SAGE2", 8, 106, 138, 104)
col("STONE", 9, 82, 88, 100); col("STONE2", 10, 112, 119, 131); col("STEEL", 11, 184, 192, 200); col("STEEL2", 12, 116, 124, 134)
col("FRW", 13, 238, 242, 245); col("FRI", 14, 206, 228, 240); col("FRG", 15, 158, 170, 180)
col("BLACK", 16, 36, 36, 42); col("GLASSD", 17, 50, 56, 72)
col("CARD", 18, 202, 158, 108); col("CARD2", 19, 174, 131, 84); col("TAPE", 20, 230, 212, 168)
col("BAG", 21, 212, 182, 138); col("BAG2", 22, 190, 158, 114)
col("RED", 23, 210, 68, 56); col("RED2", 24, 164, 46, 42); col("YELLOW", 25, 242, 194, 74); col("ORANGE", 26, 234, 134, 54)
col("BLUE", 27, 72, 124, 186); col("TEAL", 28, 62, 152, 152); col("WHITE", 29, 247, 247, 243); col("SKY", 30, 92, 150, 212)
col("LEAF", 31, 86, 152, 72); col("LEAF2", 32, 58, 116, 56); col("LEAF3", 33, 132, 188, 92)
col("TERRA", 34, 198, 108, 74); col("TERRA2", 35, 164, 84, 58); col("SOIL", 36, 80, 56, 44)
col("LIME", 37, 122, 186, 50); col("LIMEF", 38, 206, 234, 128); col("PITH", 39, 241, 247, 216)
col("GLASS", 40, 196, 224, 226); col("JAM", 41, 176, 40, 62); col("PASTA", 42, 238, 206, 122); col("COFFEE", 43, 92, 58, 40); col("PICKLE", 44, 118, 146, 60)
col("CUSH", 45, 214, 98, 90); col("CUSH2", 46, 234, 146, 128); col("ROPE", 47, 208, 188, 148); col("ROPE2", 48, 184, 162, 122)
col("PINK", 49, 240, 168, 178); col("CHEESE", 50, 246, 206, 92); col("BREAD", 51, 214, 158, 88); col("BREAD2", 52, 186, 126, 62)
col("NAVY", 53, 44, 62, 96); col("BRASS", 54, 206, 168, 92); col("KIBBLE", 55, 150, 98, 60); col("WATER", 56, 128, 196, 226)
col("PURPLE", 57, 130, 88, 160); col("BONE", 58, 244, 232, 206); col("BONE2", 59, 224, 208, 176)
col("LAMP", 240, 255, 216, 150); col("FLED", 241, 226, 246, 255); col("CLOCK", 242, 120, 255, 170)


def grid(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(g, x0, y0, z0, x1, y1, z1, c):
    g[x0:x1, y0:y1, z0:z1] = c


def shell(g, x0, y0, z0, x1, y1, z1, c, t=1):
    sub = g[x0:x1, y0:y1, z0:z1]
    m = np.ones(sub.shape, bool)
    m[t:-t, t:-t, t:-t] = False
    sub[m] = c


def grain(g, base, alt, axis=0, amount=0.33, period=5):
    """Long streaks of a second tone, like wood."""
    idx = np.argwhere(g == base)
    if not len(idx):
        return
    a, b = [i for i in range(3) if i != axis]
    key = idx[:, a] * 31 + idx[:, b] * 17 + idx[:, axis] // period * 7
    noise = np.random.default_rng(5).random(4096)
    pick = noise[key % 4096] < amount
    g[tuple(idx[pick].T)] = alt


def speckle(g, base, alt, amount=0.12):
    idx = np.argwhere(g == base)
    pick = rng.random(len(idx)) < amount
    g[tuple(idx[pick].T)] = alt


def ellipsoid(g, cx, cy, cz, rx, ry, rz, c, where=None):
    x, y, z = np.indices(g.shape)
    m = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 + ((z + .5 - cz) / rz) ** 2 <= 1
    if where is not None:
        m &= where(x, y, z)
    g[m] = c


def cyl(g, cx, cz, r, y0, y1, c, r2=None):
    x, _, z = np.indices(g.shape)
    for y in range(y0, y1):
        t = 0 if y1 - y0 < 2 else (y - y0) / (y1 - y0 - 1)
        rr = r if r2 is None else r + (r2 - r) * t
        m = (x[:, 0, :] + .5 - cx) ** 2 + (z[:, 0, :] + .5 - cz) ** 2 <= rr * rr
        g[:, y, :][m] = c


def save(name, g):
    n = write_vox(f"{OUT}/{name}.vox", g, P)
    print(f"{name:16s} {str(g.shape):15s} {n:6d}")


# ---------------------------------------------------------------- furniture
def fridge():
    """Ionut's own fridge.blend: same outline and the same six compartments."""
    g = grid(29, 72, 21)
    box(g, 0, 0, 0, 29, 72, 21, FRW)
    comps = [(6, 19), (21, 29), (30, 34), (39, 47), (48, 58), (59, 69)]
    for a, b in comps:
        box(g, 4, a, 4, 25, b, 21, 0)
        for x0, x1, z0, z1 in ((3, 4, 4, 21), (25, 26, 4, 21), (4, 25, 3, 4)):
            box(g, x0, a, z0, x1, b, z1, FRI)
        box(g, 4, a - 1, 4, 25, a, 21, FRI)
        box(g, 4, b, 4, 25, b + 1, 21, FRI)
        box(g, 12, b, 5, 17, b + 1, 9, FLED)
    box(g, 0, 0, 0, 29, 2, 21, FRG)
    # food
    box(g, 6, 21, 8, 10, 26, 12, WHITE); box(g, 6, 23, 8, 10, 24, 12, SKY)
    box(g, 13, 21, 7, 19, 24, 12, CHEESE); g[14, 23, 11] = 0; g[17, 22, 11] = 0
    ellipsoid(g, 22, 23, 12, 2.2, 2.2, 2.2, RED)
    for i in range(5):
        ellipsoid(g, 7 + i * 3.4, 31.5, 12, 1.5, 1.8, 1.5, CREAM if i % 2 else WHITE)
    box(g, 6, 39, 8, 12, 43, 14, TEAL); box(g, 6, 43, 8, 12, 44, 14, WHITE)
    box(g, 15, 39, 9, 18, 45, 12, JAM); box(g, 15, 45, 9, 18, 46, 12, WHITE)
    box(g, 20, 39, 9, 23, 44, 12, PICKLE); box(g, 20, 44, 9, 23, 45, 12, YELLOW)
    ellipsoid(g, 10, 51, 11, 4.2, 3.4, 4.2, LEAF); ellipsoid(g, 10, 52, 12, 3, 2.6, 3.6, LEAF3)
    box(g, 17, 48, 8, 22, 55, 12, ORANGE); box(g, 17, 50, 8, 22, 52, 12, WHITE)
    box(g, 6, 59, 7, 22, 62, 14, SKY); box(g, 8, 62, 8, 20, 64, 13, WHITE)
    save("fridge", g)
    d = grid(29, 70, 6)  # the door, seen from outside at z = 0
    box(d, 0, 0, 0, 29, 70, 3, FRW)
    box(d, 1, 1, 3, 28, 69, 4, FRI)
    for y in (6, 22, 40, 56):
        box(d, 2, y, 4, 27, y + 1, 6, FRG)
        box(d, 2, y, 5, 27, y + 3, 6, FRI)
    for x, y, h, c in ((4, 7, 9, WHITE), (9, 7, 8, ORANGE), (14, 7, 10, GLASS), (20, 7, 7, RED), (5, 23, 7, YELLOW), (12, 23, 9, PICKLE), (19, 23, 6, JAM), (7, 41, 5, TEAL), (16, 41, 7, WHITE), (6, 57, 4, CHEESE), (18, 57, 5, PINK)):
        box(d, x, y, 4, x + 3, y + h, 5, c)
    box(d, 24, 26, 0, 26, 50, 1, FRG)
    save("fridge_door", d)


def counter(kind):
    w, h, dd = 36, 36, 25
    g = grid(w, h, dd)
    box(g, 1, 0, 1, w - 1, 3, dd - 4, WALNUT)
    shell(g, 0, 3, 0, w, h - 3, dd - 2, CREAM, 2)
    box(g, 2, 17, 2, w - 2, 19, dd - 4, OAK)
    box(g, 0, h - 3, 0, w, h, dd, STONE)
    speckle(g, STONE, STONE2, 0.16)
    if kind == "drawers":
        for x0 in (1, 18):
            for y0, y1 in ((4, 13), (14, 23), (24, 32)):
                box(g, x0, y0, dd - 2, x0 + 17, y1, dd - 1, SAGE)
                box(g, x0 + 1, y0 + 1, dd - 2, x0 + 16, y1 - 1, dd - 1, SAGE2)
                box(g, x0 + 2, y0 + 2, dd - 2, x0 + 15, y1 - 2, dd - 1, SAGE)
                box(g, x0 + 6, (y0 + y1) // 2, dd - 1, x0 + 11, (y0 + y1) // 2 + 1, dd, BRASS)
        for i, c in enumerate((RED, YELLOW, TEAL, WHITE, ORANGE, BLUE)):
            cyl(g, 5 + i * 5, 9, 2, 19, 25, c); cyl(g, 5 + i * 5, 14, 2, 5, 11, (BLUE, WHITE, RED, PURPLE, YELLOW, TEAL)[i])
    if kind == "oven":
        box(g, 1, 4, dd - 2, w - 1, 33, dd - 1, STEEL)
        box(g, 4, 7, dd - 2, w - 4, 23, dd - 1, GLASSD)
        box(g, 6, 9, dd - 2, w - 6, 21, dd - 1, BLACK)
        box(g, 5, 25, dd - 1, w - 5, 26, dd, STEEL2)
        for x in (5, 10, 24, 29):
            box(g, x, 28, dd - 1, x + 2, 30, dd, RED)
        box(g, 15, 28, dd - 2, 21, 31, dd - 1, BLACK); box(g, 16, 29, dd - 2, 20, 30, dd - 1, CLOCK)
        for x, z in ((10, 7), (26, 7), (10, 17), (26, 17)):
            cyl(g, x, z, 5, h - 1, h, BLACK); cyl(g, x, z, 3, h - 1, h, STEEL2)
    if kind == "sink":
        for x0 in (1, 18):
            box(g, x0, 4, dd - 2, x0 + 17, 32, dd - 1, SAGE)
            box(g, x0 + 2, 6, dd - 2, x0 + 15, 30, dd - 1, SAGE2)
            box(g, x0 + 3, 7, dd - 2, x0 + 14, 29, dd - 1, SAGE)
        box(g, 15, 18, dd - 1, 16, 24, dd, BRASS); box(g, 20, 18, dd - 1, 21, 24, dd, BRASS)
        box(g, 7, h - 11, 5, 29, h, 20, STEEL)
        box(g, 8, h - 10, 6, 28, h, 19, 0)
        box(g, 8, h - 10, 6, 28, h - 8, 19, WATER)
    save("counter_" + kind, g)


def faucet():
    g = grid(4, 14, 10)
    box(g, 0, 0, 0, 4, 2, 4, STEEL2); box(g, 1, 2, 1, 3, 12, 3, STEEL); box(g, 1, 12, 1, 3, 14, 10, STEEL); box(g, 1, 9, 8, 3, 12, 10, STEEL)
    save("faucet", g)


def table():
    g = grid(54, 30, 34)
    for x in (3, 46):
        for z in (3, 26):
            box(g, x, 0, z, x + 5, 26, z + 5, OAK3)
    box(g, 4, 22, 4, 50, 27, 6, OAK3); box(g, 4, 22, 28, 50, 27, 30, OAK3)
    box(g, 4, 22, 4, 6, 27, 30, OAK3); box(g, 48, 22, 4, 50, 27, 30, OAK3)
    box(g, 0, 27, 0, 54, 30, 34, OAK)
    grain(g, OAK, OAK2, 0, 0.38, 9)
    for z in (8, 17, 26):
        box(g, 0, 29, z, 54, 30, z + 1, OAK2)
    # table runner
    box(g, 0, 29, 12, 54, 30, 22, WHITE)
    for x in range(0, 54, 6):
        box(g, x, 29, 12, x + 3, 30, 22, CUSH)
    box(g, 0, 29, 12, 54, 30, 13, CUSH); box(g, 0, 29, 21, 54, 30, 22, CUSH)
    save("table", g)


def chair():
    g = grid(16, 38, 16)
    for x in (0, 13):
        box(g, x, 0, 13, x + 3, 17, 16, OAK3)
        box(g, x, 0, 0, x + 3, 38, 3, OAK3)
    box(g, 0, 16, 0, 16, 19, 16, OAK)
    box(g, 2, 19, 3, 14, 20, 15, CUSH)
    box(g, 3, 19, 4, 13, 20, 14, CUSH2)
    for y in (24, 30, 35):
        box(g, 3, y, 1, 13, y + 3, 2, OAK)
    grain(g, OAK, OAK2, 0, 0.3, 6)
    save("chair", g)


def wall_shelf():
    g = grid(50, 9, 9)
    box(g, 0, 6, 0, 50, 9, 9, OAK); grain(g, OAK, OAK2, 0, 0.4, 9)
    for x in (6, 24, 42):
        for i in range(6):
            box(g, x, i, 0, x + 2, i + 1, 1 + i, BLACK)
    save("wall_shelf", g)


def lamp():
    g = grid(20, 32, 20)
    box(g, 9, 12, 9, 11, 32, 11, BLACK)
    x, y, z = np.indices(g.shape)
    r = np.sqrt((x + .5 - 10) ** 2 + (z + .5 - 10) ** 2)
    for yy in range(3, 13):
        t = (yy - 3) / 9
        ro = 10 * np.sqrt(max(0, 1 - t ** 2.2)) + 1.0
        m = (r[:, 0, :] <= ro) & (r[:, 0, :] > ro - 1.6 if yy < 11 else r[:, 0, :] <= ro)
        g[:, yy, :][m] = TEAL
    m = (r[:, 0, :] <= 10.6) & (r[:, 0, :] > 8.6)
    g[:, 3, :][m] = BRASS
    box(g, 9, 8, 9, 11, 12, 11, BRASS)
    ellipsoid(g, 10, 6.5, 10, 2.7, 2.7, 2.7, LAMP)
    save("lamp", g)


def pantry():
    g = grid(40, 58, 13)
    for x in (0, 37):
        box(g, x, 0, 0, x + 3, 58, 13, WALNUT)
    box(g, 3, 0, 0, 37, 58, 1, OAK3)
    ys = (2, 16, 30, 44)
    for y in ys + (56,):
        box(g, 0, y - 2, 0, 40, y, 13, WALNUT)
    items = np.random.default_rng(4)
    for y in ys:
        x = 4
        while x < 34:
            w = int(items.integers(3, 6)); h = int(items.integers(5, 11))
            c = int(items.choice([RED, YELLOW, TEAL, BLUE, WHITE, ORANGE, PASTA, PURPLE, LEAF, PINK]))
            w = min(w, 36 - x)
            z0 = int(items.integers(3, 5))
            box(g, x, y, z0, x + w, y + h, z0 + 7, c)
            box(g, x, y + h // 2, z0 + 6, x + w, y + h // 2 + 2, z0 + 7, WHITE if c != WHITE else BLUE)
            x += w + 1
    save("pantry", g)


def sideboard():
    g = grid(20, 20, 52)
    shell(g, 1, 3, 0, 19, 17, 52, OAK2, 2)
    for z in (1, 47):
        for x in (2, 14):
            box(g, x, 0, z, x + 3, 3, z + 3, WALNUT)
    box(g, 0, 17, 0, 20, 20, 52, WALNUT)
    for z0 in (2, 19, 36):
        box(g, 0, 5, z0, 1, 15, z0 + 14, OAK); box(g, 0, 9, z0 + 6, 1, 11, z0 + 8, BRASS)
    grain(g, OAK2, OAK3, 2, 0.35, 8)
    save("sideboard", g)


# ---------------------------------------------------------------- bits and pieces
def cardboard(name, x, y, z, open_top=False):
    g = grid(x, y, z)
    shell(g, 0, 0, 0, x, y, z, CARD, 1)
    grain(g, CARD, CARD2, 0, 0.18, 7)
    if open_top:
        box(g, 1, y - 1, 1, x - 1, y, z - 1, 0)
    else:
        box(g, 0, y - 1, z // 2 - 1, x, y, z // 2 + 1, TAPE)
        box(g, x - 1, y - 6, z // 2 - 1, x, y, z // 2 + 1, TAPE); box(g, 0, y - 6, z // 2 - 1, 1, y, z // 2 + 1, TAPE)
    box(g, 3, 3, z - 1, 8, 7, z, CARD2)
    save(name, g)


def paper_bag():
    g = grid(16, 30, 11)
    shell(g, 0, 0, 0, 16, 21, 11, BAG, 1)
    box(g, 1, 20, 1, 15, 21, 10, 0)
    grain(g, BAG, BAG2, 1, 0.3, 6)
    box(g, 2, 10, 3, 5, 30, 6, BREAD); box(g, 2, 28, 3, 5, 30, 6, BREAD2)
    for y in (15, 19, 23, 27):
        g[2:5, y, 5] = CREAM
    box(g, 11, 12, 5, 13, 24, 7, WHITE); ellipsoid(g, 12, 25, 6, 3.4, 3.4, 3, LEAF)
    ellipsoid(g, 8, 20, 6, 2.8, 2.8, 2.8, ORANGE)
    save("paper_bag", g)


def plant():
    g = grid(30, 46, 30)
    cyl(g, 15, 15, 6.0, 0, 13, TERRA, 8.4); cyl(g, 15, 15, 9.2, 11, 14, TERRA2); cyl(g, 15, 15, 7.2, 12, 14, SOIL)
    box(g, 14, 13, 14, 16, 34, 16, OAK3)
    r2 = np.random.default_rng(8)
    for i in range(15):
        a = i * 2.4; h = 18 + i * 1.75; rr = 9.5 - i * 0.32
        cx, cz = 15 + np.cos(a) * rr * 0.62, 15 + np.sin(a) * rr * 0.62
        ellipsoid(g, cx, h, cz, 4.6, 1.6 + (i % 3) * 0.5, 4.6, [LEAF, LEAF2, LEAF3][i % 3])
        for t in np.linspace(0, 1, 8):
            g[int(15 + (cx - 15) * t), int(h - 2 + t), int(15 + (cz - 15) * t)] = LEAF2
    save("plant", g)


def bin_():
    g = grid(16, 26, 16)
    cyl(g, 8, 8, 7, 0, 22, STEEL); cyl(g, 8, 8, 5.9, 1, 22, 0)
    cyl(g, 8, 8, 7.8, 22, 24, STEEL2); cyl(g, 8, 8, 5, 24, 26, STEEL2)
    cyl(g, 8, 8, 5.5, 1, 12, BLACK)
    save("bin", g)


def cat_bed():
    g = grid(40, 9, 34)
    x, y, z = np.indices(g.shape)
    e = ((x + .5 - 20) / 20) ** 2 + ((z + .5 - 17) / 17) ** 2
    for yy in range(9):
        ring = (e[:, yy, :] <= 1 - 0.012 * max(0, yy - 5) ** 2) & (e[:, yy, :] > 0.62)
        g[:, yy, :][ring] = NAVY if yy % 3 else BLUE
    g[(e <= 0.66) & (y < 4)] = CUSH2
    g[(e <= 0.42) & (y == 3)] = CUSH
    save("cat_bed", g)


def cat_bowl():
    g = grid(14, 5, 14)
    cyl(g, 7, 7, 6.9, 0, 5, RED, 6.0); cyl(g, 7, 7, 4.9, 2, 5, 0); cyl(g, 7, 7, 4.9, 1, 3, KIBBLE)
    speckle(g, KIBBLE, BREAD2, 0.35)
    save("cat_bowl", g)


def scratcher():
    g = grid(20, 38, 20)
    box(g, 0, 0, 0, 20, 3, 20, ROPE2)
    cyl(g, 10, 10, 4, 3, 34, ROPE)
    for y in range(4, 34, 2):
        m = g[:, y, :] == ROPE
        g[:, y, :][m] = ROPE2
    cyl(g, 10, 10, 9.5, 34, 37, NAVY); cyl(g, 10, 10, 8.5, 37, 38, BLUE)
    save("scratcher", g)


def small():
    for name, c, lid in (("jar_jam", JAM, WHITE), ("jar_pasta", PASTA, OAK3), ("jar_coffee", COFFEE, BRASS), ("jar_pickle", PICKLE, YELLOW)):
        g = grid(9, 13, 9); cyl(g, 4.5, 4.5, 4.3, 0, 11, GLASS); cyl(g, 4.5, 4.5, 3.4, 1, 9, c)
        m = np.zeros(g.shape, bool); m[:, 1:9, :] = True
        x, _, z = np.indices(g.shape); edge = ((x + .5 - 4.5) ** 2 + (z + .5 - 4.5) ** 2) > 11
        g[m & edge & (g > 0)] = c
        box(g, 2, 4, 8, 7, 8, 9, WHITE); cyl(g, 4.5, 4.5, 3.8, 11, 13, lid); save(name, g)
    g = grid(12, 6, 12)
    for i in range(6):
        cyl(g, 6, 6, 5.9, i, i + 1, WHITE if i % 2 == 0 else SKY)
    save("plates", g)
    g = grid(9, 8, 6); cyl(g, 3, 3, 2.9, 0, 8, TEAL); cyl(g, 3, 3, 1.9, 2, 8, 0); box(g, 6, 2, 2, 8, 3, 4, TEAL); box(g, 6, 5, 2, 8, 6, 4, TEAL); box(g, 7, 2, 2, 8, 6, 4, TEAL); save("mug", g)
    g = grid(18, 17, 13); cyl(g, 7, 6.5, 6.4, 0, 9, RED, 4.6); cyl(g, 7, 6.5, 3, 9, 10, RED2); box(g, 6, 10, 5, 8, 12, 8, BLACK)
    for i in range(5): box(g, 12 + i, 4 + i, 5, 14 + i, 6 + i, 8, RED2)
    box(g, 1, 13, 5, 13, 15, 8, BLACK); box(g, 1, 8, 5, 3, 13, 8, BLACK); box(g, 11, 8, 5, 13, 13, 8, BLACK); save("kettle", g)
    g = grid(12, 17, 5); box(g, 0, 0, 0, 12, 17, 5, YELLOW); box(g, 1, 9, 4, 11, 15, 5, RED); box(g, 3, 2, 4, 9, 7, 5, WHITE); ellipsoid(g, 6, 4.5, 5, 2.4, 2, 1, ORANGE); box(g, 0, 16, 0, 12, 17, 5, CREAM); save("cereal", g)
    g = grid(7, 16, 7); box(g, 0, 0, 0, 7, 12, 7, WHITE); box(g, 0, 3, 0, 7, 7, 7, SKY)
    for i in range(3): box(g, 0, 12 + i, i, 7, 13 + i, 7 - i, WHITE)
    box(g, 0, 15, 3, 7, 16, 4, SKY); box(g, 2, 4, 6, 5, 6, 7, WHITE); save("milk", g)
    for name, c in (("can_red", RED), ("can_blue", BLUE), ("can_green", LEAF)):
        g = grid(8, 9, 8); cyl(g, 4, 4, 3.9, 0, 9, STEEL); cyl(g, 4, 4, 3.9, 1, 8, c); box(g, 2, 3, 7, 6, 6, 8, WHITE); save(name, g)
    g = grid(16, 10, 16); cyl(g, 8, 8, 5, 0, 1, OAK3); cyl(g, 8, 8, 5, 1, 7, OAK2, 7.8); cyl(g, 8, 8, 4, 3, 7, 0, 6.6)
    for x, z, c in ((5, 6, LIME), (10, 5, ORANGE), (8, 10, LIME), (11, 10, RED), (5, 10, YELLOW), (8, 7.5, LIME)):
        ellipsoid(g, x, 6 + (1.6 if (x, z) == (8, 7.5) else 0), z, 2.5, 2.4, 2.5, c)
    save("fruit_bowl", g)
    g = grid(20, 12, 20); cyl(g, 10, 10, 8.4, 0, 9, STEEL2); cyl(g, 10, 10, 7.2, 1, 9, 0); cyl(g, 10, 10, 8.9, 9, 10, STEEL); cyl(g, 10, 10, 2, 10, 12, BLACK); box(g, 0, 6, 8, 2, 8, 12, BLACK); box(g, 18, 6, 8, 20, 8, 12, BLACK); save("pot", g)
    g = grid(12, 24, 12); cyl(g, 6, 6, 3.4, 0, 5, BLUE, 5.4); cyl(g, 6, 6, 5.4, 5, 9, BLUE, 2.4); cyl(g, 6, 6, 2.4, 9, 13, SKY, 3)
    for dx, dz, h, c in ((0, 0, 22, YELLOW), (-2, 1, 19, PINK), (2, -1, 20, RED), (1, 2, 17, ORANGE)):
        box(g, 6 + dx, 11, 6 + dz, 7 + dx, h - 1, 7 + dz, LEAF2); ellipsoid(g, 6.5 + dx, h - 1, 6.5 + dz, 2, 1.7, 2, c)
    save("vase", g)
    # the lime slice that heals you
    g = grid(13, 13, 3)
    x, y, z = np.indices(g.shape)
    dx, dy = x + .5 - 6.5, y + .5 - 6.5
    r = np.sqrt(dx ** 2 + dy ** 2)
    g[r <= 6.4] = LIME; g[r <= 5.3] = PITH
    a = (np.degrees(np.arctan2(dy, dx)) + 360) % 60
    g[(r <= 4.6) & (r > 0.9) & (a > 9) & (a < 51)] = LIMEF
    save("lime_slice", g)
    # cat flap, closed until the cat sleeps
    g = grid(28, 28, 3)
    box(g, 0, 0, 0, 28, 28, 3, OAK3); box(g, 3, 1, 0, 25, 25, 3, 0); save("flap_frame", g)
    g = grid(22, 24, 1); box(g, 0, 0, 0, 22, 24, 1, SKY); box(g, 1, 1, 0, 21, 23, 1, WATER)
    paw = [(10, 7), (6, 11), (10, 13), (14, 11)]
    box(g, 8, 5, 0, 14, 10, 1, NAVY)
    for px, py in ((6, 11), (9, 13), (12, 13), (15, 11)):
        box(g, px - 1, py, 0, px + 1, py + 2, 1, NAVY)
    save("flap", g)


def version_two():
    """The bow, the toothpick, and more furniture to climb on."""
    g = grid(7, 9, 1)  # wishbone with a rubber band, drawn flat
    for y, row in enumerate(["...B...", "..BBB..", "..B.B..", ".B...B.", ".B...B.", ".B...B.", "B.....B", "B.....B", "RRRRRRR"]):
        for x, ch in enumerate(row):
            if ch == "B": g[x, 8 - y, 0] = BONE if (x + y) % 3 else BONE2
            if ch == "R": g[x, 8 - y, 0] = RED
    save("bow", g)
    g = grid(5, 5, 18)  # toothpick with a paper flag, pointing to -z
    box(g, 2, 2, 0, 3, 3, 18, OAK); g[2, 2, 0:2] = OAK3
    box(g, 2, 3, 13, 3, 5, 18, RED); box(g, 2, 4, 13, 3, 5, 18, WHITE)
    save("arrow", g)
    g = grid(16, 19, 16)
    for x in (1, 12):
        for z in (1, 12): box(g, x, 0, z, x + 3, 16, z + 3, OAK3)
    box(g, 2, 7, 2, 14, 9, 4, OAK2); box(g, 2, 7, 12, 14, 9, 14, OAK2)
    cyl(g, 8, 8, 7.9, 16, 19, OAK); grain(g, OAK, OAK2, 0, 0.35, 6); save("stool", g)
    g = grid(14, 10, 11)
    for y0, y1, c, inset in ((0, 4, NAVY, 0), (4, 7, RED, 1), (7, 10, TEAL, 0)):
        box(g, inset, y0, inset, 14 - inset, y1, 11 - inset, c); box(g, inset + 1, y0 + 1, 11 - inset - 1, 14 - inset, y1 - 1, 11 - inset, CREAM); box(g, 14 - inset - 1, y0 + 1, inset + 1, 14 - inset, y1 - 1, 11 - inset, CREAM)
    save("books", g)
    g = grid(24, 12, 16)
    box(g, 0, 0, 0, 24, 1, 16, OAK2)
    for y in (1, 5, 9):
        for x0, z0, x1, z1 in ((0, 0, 24, 1), (0, 15, 24, 16), (0, 0, 1, 16), (23, 0, 24, 16)): box(g, x0, y, z0, x1, y + 3, z1, OAK)
    for x in (0, 22):
        for z in (0, 14): box(g, x, 0, z, x + 2, 12, z + 2, OAK3)
    for x, z, c in ((5, 5, RED), (11, 4, YELLOW), (17, 6, RED), (7, 11, LEAF3), (14, 11, RED), (19, 11, YELLOW)): ellipsoid(g, x, 4, z, 3.1, 3, 3.1, c)
    grain(g, OAK, OAK2, 0, 0.3, 6); save("crate", g)
    g = grid(12, 12, 12); ellipsoid(g, 6, 6, 6, 5.9, 5.9, 5.9, PINK)
    idx = np.argwhere(g > 0); a = np.sin(idx[:, 0] * 1.3 + idx[:, 1] * 0.9) + np.sin(idx[:, 2] * 1.4 - idx[:, 1] * 1.1); g[tuple(idx[a > 0.6].T)] = CUSH2; g[tuple(idx[a < -0.9].T)] = CUSH; save("yarn", g)


if __name__ == "__main__":
    fridge()
    for k in ("drawers", "oven", "sink"):
        counter(k)
    faucet(); table(); chair(); wall_shelf(); lamp(); pantry(); sideboard()
    cardboard("box_big", 22, 18, 20); cardboard("box_mid", 16, 13, 15); cardboard("box_open", 20, 14, 18, True)
    paper_bag(); plant(); bin_(); cat_bed(); cat_bowl(); scratcher(); small()
    version_two()
