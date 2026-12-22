"""Builds everything that lies in the fridge, plus Mom's hands.  python build_fridge_props.py ../assets/props
Same rules as build_props.py: [x right, y up, z towards the viewer], the front faces +z."""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_props as B
from build_props import grid, box, shell, grain, ellipsoid, cyl
from voxio import write_vox

OUT = sys.argv[1] if len(sys.argv) > 1 else "../assets/props"
rng = np.random.default_rng(21)
P = dict(B.P)
for k, v in list(vars(B).items()):
    if k.isupper() and isinstance(v, int): globals()[k] = v
def col(name, idx, *rgb): P[idx] = rgb; globals()[name] = idx
for i, (n, c) in enumerate({
    "CARROT": (240, 130, 46), "CARROT2": (214, 104, 34), "CABB": (160, 204, 104), "CABB2": (118, 172, 78), "CABB3": (208, 230, 160),
    "CUKE": (58, 116, 56), "CUKE2": (96, 154, 74), "EGG": (244, 218, 188), "EGG2": (230, 194, 156), "JR": (224, 50, 68), "JR2": (250, 116, 122),
    "JY": (246, 190, 44), "JY2": (255, 226, 118), "JG": (84, 190, 78), "JG2": (164, 234, 134), "BUT": (253, 228, 124), "BUT2": (244, 208, 88),
    "RO": (204, 122, 56), "RO2": (166, 90, 38), "RO3": (230, 158, 88), "MEAT": (244, 220, 192), "ME": (52, 126, 56), "ME2": (126, 190, 94),
    "RIND": (228, 242, 210), "FLESH": (234, 66, 72), "PIP": (42, 32, 30), "LE": (238, 204, 66), "LE2": (208, 168, 50), "LE3": (170, 128, 44), "LEP": (246, 236, 190),
    "TAKE": (250, 244, 232), "TAKE2": (222, 70, 58), "CHOC": (92, 56, 40), "CHOC2": (124, 78, 54), "SOFT": (253, 242, 226),
    "SAL": (164, 52, 48), "SAL2": (214, 116, 106), "NET": (238, 230, 212), "SKIN": (240, 190, 156), "SKIN2": (222, 164, 130), "NAIL": (226, 92, 108),
    "KNIT": (232, 176, 72), "KNIT2": (210, 150, 52), "BASK": (62, 138, 206), "STR": (220, 44, 50), "STR2": (250, 206, 120),
    "MUSH": (238, 228, 210), "MUSH2": (192, 162, 130), "ASP": (128, 172, 86), "ASP2": (92, 128, 68), "BLADE": (220, 226, 232), "BLADE2": (172, 180, 190),
    "JUI": (252, 158, 40), "KET": (198, 34, 36), "MUS": (238, 186, 42), "GRA": (112, 56, 124), "GRA2": (158, 92, 172), "PLAST": (190, 214, 226), "GOLD": (255, 214, 92)}.items()):
    col(n, 60 + i, *c)
TWR, TWW = RED, NET


def save(name, g): print(f"{name:16s} {str(g.shape):15s} {write_vox(f'{OUT}/{name}.vox', g, P):6d}")
def ball(g, cx, cy, cz, r, c, sq=1.0): ellipsoid(g, cx, cy, cz, r, r * sq, r, c)
def pattern(g, base, alt, f):
    i = np.argwhere(g == base); m = f(i[:, 0], i[:, 1], i[:, 2]); g[tuple(i[m].T)] = alt
def noise(g, base, alt, share):
    i = np.argwhere(g == base); m = rng.random(len(i)) < share; g[tuple(i[m].T)] = alt


# ------------------------------------------------------------ vegetable drawer
def vegetables():
    g = grid(18, 13, 18)  # strawberries in a blue basket
    shell(g, 0, 0, 0, 18, 11, 18, BASK); box(g, 1, 10, 1, 17, 11, 17, 0)
    pattern(g, BASK, SKY, lambda x, y, z: (x + z + y) % 4 == 0)
    box(g, 1, 7, 1, 17, 12, 17, STR); noise(g, STR, STR2, .07); noise(g, STR, RED2, .12)
    for x, z in ((3, 4), (9, 3), (14, 5), (5, 10), (12, 11), (4, 15), (15, 15), (9, 8)): box(g, x, 12, z, x + 2, 13, z + 1, LEAF3)
    save("punnet", g)
    g = grid(26, 25, 26)  # cabbage with a flat head
    ellipsoid(g, 13, 11, 13, 12.9, 14.5, 12.9, CABB)
    pattern(g, CABB, CABB2, lambda x, y, z: np.sin(np.arctan2(z - 13, x - 13) * 6 + y * .35) > .55)
    pattern(g, CABB, CABB3, lambda x, y, z: (np.abs(np.sin(np.arctan2(z - 13, x - 13) * 6 + y * .35)) < .13) | (y > 22))
    save("cabbage", g)
    g = grid(14, 38, 14); box(g, 0, 0, 0, 14, 36, 14, JUI); box(g, 0, 0, 0, 14, 3, 14, LEAF); box(g, 0, 28, 0, 14, 36, 14, WHITE)  # orange juice
    ellipsoid(g, 7, 15, 14, 4.6, 4.6, 1.2, CARROT); ellipsoid(g, 7, 15, 0, 4.6, 4.6, 1.2, CARROT); box(g, 9, 19, 13, 12, 21, 14, LEAF2); box(g, 3, 30, 13, 11, 33, 14, JUI); cyl(g, 7, 7, 2.4, 36, 38, LEAF); save("juice", g)
    g = grid(46, 9, 9); ellipsoid(g, 23, 4.5, 4.5, 23.4, 4.4, 4.4, CUKE); pattern(g, CUKE, CUKE2, lambda x, y, z: (np.sin(np.arctan2(y - 4, z - 4) * 7) > .5) | ((x * 5 + y * 3 + z) % 17 == 0)); save("cucumber", g)
    g = grid(30, 9, 9)
    x, y, z = np.indices(g.shape); r = np.clip(4.4 - (x - 6) * .15, 1.0, 4.4); g[((y - 4) ** 2 + (z - 4) ** 2 <= r * r) & (x >= 6)] = CARROT
    pattern(g, CARROT, CARROT2, lambda x, y, z: (x * 7 + z) % 11 < 1)
    for dy, dz in ((4, 4), (6, 3), (3, 6), (5, 6)): box(g, 0, dy, dz, 7, dy + 1, dz + 1, LEAF)
    box(g, 0, 5, 2, 3, 8, 7, LEAF3); save("carrot", g)
    g = grid(20, 20, 20); cyl(g, 10, 10, 3.6, 0, 10, CABB, 4.4)  # broccoli
    for a in range(9):
        t = a * 2.4; ball(g, 10 + np.cos(t) * 5.4, 12.5 + (a % 3), 10 + np.sin(t) * 5.4, 4.2, LEAF2 if a % 2 else LEAF)
    ball(g, 10, 15.4, 10, 4.5, LEAF); noise(g, LEAF, LEAF3, .2); noise(g, LEAF2, LEAF, .25); save("broccoli", g)
    g = grid(11, 10, 11); ball(g, 5.5, 4.6, 5.5, 5.4, RED, .88); noise(g, RED, RED2, .06); box(g, 3, 8, 5, 8, 9, 6, LEAF2); box(g, 5, 8, 3, 6, 9, 8, LEAF2); box(g, 5, 9, 5, 6, 10, 6, LEAF); save("tomato", g)
    g = grid(11, 11, 11); cyl(g, 5.5, 5.5, 2.2, 0, 6, MUSH); ellipsoid(g, 5.5, 5.6, 5.5, 5.4, 5.2, 5.4, MUSH2, lambda x, y, z: y >= 5); noise(g, MUSH2, MUSH, .2); save("mushroom", g)
    g = grid(20, 15, 15)  # grapes
    for i in range(26):
        a, b, c = rng.random(3); ball(g, 3 + a * 14, 2.4 + b * 8 * (1 - abs(a - .5)), 2.6 + c * 10, 2.5, GRA if i % 3 else GRA2)
    box(g, 9, 11, 6, 10, 15, 7, OAK3); save("grapes", g)


# ------------------------------------------------------------ eggs, milk, leftovers
def shelves():
    g = grid(8, 10, 8); ellipsoid(g, 4, 4.7, 4, 3.95, 5.3, 3.95, EGG); noise(g, EGG, EGG2, .1); save("egg", g)
    g = grid(14, 34, 14); box(g, 0, 0, 0, 14, 26, 14, WHITE); box(g, 0, 6, 0, 14, 15, 14, SKY)
    for i in range(6): box(g, 0, 26 + i, i, 14, 27 + i, 14 - i, WHITE)
    box(g, 0, 32, 5, 14, 34, 9, SKY); box(g, 4, 8, 13, 10, 13, 14, WHITE); box(g, 6, 9, 13, 8, 12, 14, SKY); cyl(g, 7, 7, 0.1, 0, 1, WHITE); save("milk_big", g)
    g = grid(20, 13, 14); box(g, 0, 0, 0, 20, 13, 14, WHITE); box(g, 4, 0, 0, 16, 13, 14, SKY); box(g, 7, 3, 13, 13, 9, 14, WHITE); box(g, 0, 11, 0, 20, 13, 14, WHITE); save("cream_box", g)
    # A wall of takeaway boxes, stacked up to the next shelf. The seed goes through it.
    g = grid(8, 45, 70)
    y = 0
    for row, h in enumerate((12, 11, 12, 10)):
        z = 0
        for w in ((24, 22, 24), (18, 26, 26), (26, 20, 24), (22, 26, 22))[row]:
            c, d = ((TAKE, TAKE2), (CARD, CARD2), (PLAST, BLUE), (CREAM, SAGE2))[(row * 2 + z // 9) % 4]
            box(g, 0, y, z, 8, y + h, z + w, c); box(g, 0, y + h - 2, z, 8, y + h, z + w, d); box(g, 0, y, z, 8, y + h, z + 1, d if c != CARD else CARD2)
            if c == TAKE:
                for fx in (0, 7): ellipsoid(g, fx + .5, y + 5, z + w / 2, 1, 3, 3.4, TAKE2)
            z += w
        y += h
    save("leftovers", g)
    g = grid(40, 6, 40); box(g, 0, 0, 0, 40, 5, 40, CARD); box(g, 0, 4, 0, 40, 6, 40, TAKE); x, _, z = np.indices(g.shape); m = (x - 19.5) ** 2 + (z - 19.5) ** 2 < 150; m[:, :5] = False; g[m] = TAKE2; grain(g, CARD, CARD2, 0, .3, 6); save("pizza", g)
    g = grid(24, 12, 18); box(g, 0, 0, 0, 24, 10, 18, PLAST); box(g, 1, 1, 17, 23, 7, 18, JR); noise(g, JR, CARROT, .25); box(g, 0, 9, 0, 24, 12, 18, BLUE); box(g, 2, 11, 2, 22, 12, 16, SKY); save("tupper", g)
    g = grid(11, 12, 11); cyl(g, 5.5, 5.5, 4.3, 0, 11, WHITE, 5.4); cyl(g, 5.5, 5.5, 5.4, 11, 12, STEEL); x, yy, z = np.indices(g.shape); g[(g == WHITE) & (yy > 3) & (yy < 8)] = PINK; save("yogurt", g)
    g = grid(12, 31, 10); box(g, 1, 0, 1, 11, 22, 9, KET); cyl(g, 6, 5, 4, 22, 25, KET, 2.6); cyl(g, 6, 5, 2.2, 25, 31, WHITE, 1.2); box(g, 2, 7, 8, 10, 16, 10, WHITE); box(g, 4, 9, 9, 8, 14, 10, KET); save("ketchup", g)
    g[g == KET] = MUS; save("mustard", g)
    g = grid(16, 16, 16); cyl(g, 8, 8, 7.8, 0, 14, GLASS); cyl(g, 8, 8, 6.8, 1, 12, JAM); x, yy, z = np.indices(g.shape); g[((x - 7.5) ** 2 + (z - 7.5) ** 2 > 46) & (yy > 0) & (yy < 12) & (g > 0)] = JAM; box(g, 4, 4, 14, 12, 10, 16, WHITE); cyl(g, 8, 8, 7.2, 13, 16, WALNUT); save("jam_big", g)


# ------------------------------------------------------------ dessert
def dessert():
    g = grid(48, 10, 20); box(g, 0, 0, 0, 48, 2, 20, WHITE); box(g, 1, 1, 1, 47, 2, 19, SKY); box(g, 2, 2, 2, 46, 10, 18, BUT); noise(g, BUT, BUT2, .1); box(g, 2, 2, 2, 46, 3, 18, BUT2); save("butter", g)
    for n, a, b in (("jelly_red", JR, JR2), ("jelly_yellow", JY, JY2), ("jelly_green", JG, JG2)):
        g = grid(26, 15, 26); cyl(g, 13, 13, 12.8, 0, 1, WHITE)
        x, y, z = np.indices(g.shape); dx, dz = x + .5 - 13, z + .5 - 13
        r = (11.0 - (y - 1) * .16) * (1 + .055 * np.cos(np.arctan2(dz, dx) * 10))
        g[(np.sqrt(dx ** 2 + dz ** 2) <= r) & (y >= 1)] = a
        g[(g == a) & (np.cos(np.arctan2(dz, dx) * 10) > .55)] = b; g[(g > 0) & (y == 14)] = b
        g[(g > 0) & (y == 14) & (np.sqrt(dx ** 2 + dz ** 2) < 4)] = a
        save(n, g)
    g = grid(36, 24, 36); cyl(g, 18, 18, 17.8, 0, 1, WHITE)
    for y0, y1, c in ((1, 6, CHOC), (6, 8, SOFT), (8, 13, CHOC), (13, 15, SOFT), (15, 19, CHOC), (19, 21, SOFT)): cyl(g, 18, 18, 15.8, y0, y1, c)
    x, y, z = np.indices(g.shape); g[(g > 1) & (x > 18) & (z > 18) & (y > 0) & (z - 18 < (x - 18) * 1.2)] = 0
    noise(g, CHOC, CHOC2, .2)
    for a in range(9):
        t = a * .7; cx, cz = 18 + np.cos(t) * 12, 18 + np.sin(t) * 12
        if g[int(cx), 20, int(cz)]: ball(g, cx, 22, cz, 1.9, RED)
    save("cake", g)


# ------------------------------------------------------------ dinner
def dinner():
    g = grid(60, 3, 44); x, y, z = np.indices(g.shape); r = ((x - 29.5) / 30) ** 2 + ((z - 21.5) / 22) ** 2; g[(r <= 1) & (y > 0)] = WHITE; g[(r <= .8) & (y == 0)] = WHITE; g[(r <= .93) & (r > .82) & (y == 2)] = SKY; g[(r <= .8) & (y == 2)] = CREAM; save("platter", g)
    g = grid(46, 27, 34)  # roast chicken, the wishbone is hidden in the breast (+x)
    ellipsoid(g, 25, 12, 17, 17.5, 12, 14, RO); ellipsoid(g, 30, 15, 17, 12, 10.5, 11.5, RO)
    ellipsoid(g, 27, 12, 17, 13, 8, 10, MEAT)
    for s in (-1, 1):
        zc = 17 + s * 12; ellipsoid(g, 12, 9, zc, 9, 7, 4.8, RO2); box(g, 1, 9, int(zc) - 1, 7, 12, int(zc) + 2, BONE); ball(g, 1.6, 10.5, zc + .5, 2.2, WHITE)
        ellipsoid(g, 32, 9, 17 + s * 13.4, 7, 3.4, 3, RO2)
    pattern(g, RO, RO3, lambda x, y, z: (np.sin(x * .7) + np.sin(z * .9 + y * .5)) > .95); noise(g, RO, RO2, .12); noise(g, RO2, RO, .2)
    for xx in (17, 18, 27, 28):  # kitchen twine around the roast
        m = (g[xx] > 0) & ((np.indices(g[xx].shape).sum(0) // 2) % 2 == 0); e = g[xx] > 0
        inner = e.copy(); inner[1:-1, 1:-1] = e[1:-1, 1:-1] & e[2:, 1:-1] & e[:-2, 1:-1] & e[1:-1, 2:] & e[1:-1, :-2]
        g[xx][(e & ~inner)] = TWW; g[xx][(e & ~inner) & m] = TWR
    g[24:32, 24:27, 13:21][g[24:32, 24:27, 13:21] > 0] = RO3
    save("chicken", g)
    g = grid(34, 13, 13)
    for i, (y, z) in enumerate(((2, 2), (2, 6), (2, 10), (5, 4), (5, 8), (8, 2.5), (8, 6), (8, 10), (10.5, 4.5), (10.5, 8))):
        x, yy, zz = np.indices(g.shape); m = (yy + .5 - y) ** 2 + (zz + .5 - z) ** 2 <= 4.2; g[m] = ASP if i % 2 else ASP2; g[m & (x > 26)] = LEAF2; g[m & (x < 3)] = CABB3
    save("asparagus", g)
    g = grid(22, 24, 12)
    for x, y0, h in ((0, 0, 12), (11, 0, 12), (11, 12, 11)): box(g, x, y0, 0, x + 11, y0 + h, 11, CHEESE); 
    noise(g, CHEESE, YELLOW, .15)
    for x, y, z in ((3, 6, 10), (8, 3, 10), (15, 8, 10), (18, 17, 10), (13, 15, 10), (4, 11, 4)): ball(g, x, y, z + .5, 1.6, 0)
    ball(g, 5, 13.6, 7, 2.2, PICKLE); save("cheese_cubes", g)
    g = grid(10, 40, 10); cyl(g, 5, 5, 4.7, 3, 34, SAL); ellipsoid(g, 5, 4, 5, 4.7, 4, 4.7, SAL); ellipsoid(g, 5, 33, 5, 4.7, 4, 4.7, SAL); noise(g, SAL, SAL2, .1)
    pattern(g, SAL, NET, lambda x, y, z: ((x + z + y) % 9 == 0) | ((x + z - y) % 9 == 0)); box(g, 4, 36, 4, 6, 40, 6, NET); save("salami", g)
    g = grid(28, 28, 28); ball(g, 14, 14, 14, 13.9, ME); ball(g, 14, 14, 14, 12.8, RIND); ball(g, 14, 14, 14, 11.6, FLESH); noise(g, FLESH, PIP, .035)
    pattern(g, ME, ME2, lambda x, y, z: np.sin(np.arctan2(z - 13.5, x - 13.5) * 9 + np.sin(y * .5) * .7) > .45); box(g, 13, 26, 13, 15, 28, 15, OAK3); save("melon", g)
    g = grid(12, 9, 9)
    for i in range(12): box(g, i, 0, 0, i + 1, max(2, 9 - i * 6 // 10), 9, CHEESE)
    for x, y, z in ((3, 5, 9), (7, 3, 9), (5, 2, 0)): ball(g, x, y, z, 1.7, 0)
    noise(g, CHEESE, YELLOW, .15); save("wedge", g)


# ------------------------------------------------------------ the old lemon
def lemon():
    for name, eyes in (("lemon_awake", True), ("lemon_asleep", False)):
        g = grid(30, 24, 13)
        x, y, z = np.indices(g.shape); dx, dy = (x + .5 - 15) / 13.0, (y + .5 - 11) / 11.0
        r = np.sqrt(dx ** 2 + dy ** 2); depth = 12.5 * np.sqrt(np.clip(1 - r ** 2, 0, 1))
        g[(r <= 1) & (z >= 12 - depth)] = LE2
        box(g, 0, 9, 4, 3, 14, 9, LE3); box(g, 27, 10, 5, 30, 13, 8, LE3)
        noise(g, LE2, LE3, .3); noise(g, LE2, LE, .2)
        g[(r <= .97) & (z == 12)] = LE; g[(r <= .86) & (z == 12)] = LEP
        a = (np.degrees(np.arctan2(dy, dx)) + 360) % 45
        g[(r <= .76) & (r > .16) & (z == 12) & (a > 5) & (a < 40)] = LE
        i = np.argwhere((g == LE) & (z == 12) & (r < .76)); m = rng.random(len(i)) < .3; g[tuple(i[m].T)] = STR2
        for ex in (9, 19):  # tired eyes with heavy lids
            if eyes: box(g, ex, 11, 12, ex + 3, 14, 13, BLACK); g[ex + 2, 13, 12] = WHITE
            else: box(g, ex, 11, 12, ex + 3, 12, 13, BLACK)
            box(g, ex - 1, 14, 12, ex + 4, 15, 13, LE3)
        box(g, 12, 6, 12, 19, 7, 13, BLACK); g[11, 7, 12] = BLACK; g[19, 5, 12] = BLACK
        save(name, g)


# ------------------------------------------------------------ parts of the bow
def parts():
    g = grid(11, 14, 2)
    for y, row in enumerate(["....BB.....", "....BBB....", "...BBBB....", "...BB.BB...", "..BB...BB..", "..BB...BB..", ".BB.....BB.", ".BB.....BB.", ".BB.....BB.", "BB.......BB", "BB.......BB", "BB.......BB", "BBB.....BBB", ".BB.....BB."]):
        for x, ch in enumerate(row):
            if ch == "B": g[x, 13 - y, :] = BONE if (x + y) % 3 else BONE2
    save("part_wishbone", g)
    g = grid(14, 3, 14); x, y, z = np.indices(g.shape); r = np.sqrt((x - 6.5) ** 2 + (z - 6.5) ** 2 * 1.3); g[(r < 7) & (r > 5)] = RED; g[(r < 7) & (r > 5) & (y == 1)] = JR2; save("part_band", g)
    g = grid(12, 12, 12); cyl(g, 6, 6, 5.6, 0, 2, OAK); cyl(g, 6, 6, 5.6, 10, 12, OAK); cyl(g, 6, 6, 4.6, 2, 10, NET); pattern(g, NET, RED, lambda x, y, z: ((np.arctan2(z - 5.5, x - 5.5) * 3 + y) % 3) < 1.2); save("part_twine", g)
    g = grid(9, 18, 9)
    for x, z, h in ((2, 3, 15), (4, 2, 17), (6, 4, 16), (3, 6, 18), (5, 6, 15)): box(g, x, 0, z, x + 1, h, z + 1, OAK); g[x, h - 1, z] = OAK3
    box(g, 1, 6, 1, 8, 9, 8, 0)
    for x, z in ((2, 3), (4, 2), (6, 4), (3, 6), (5, 6)): box(g, x, 6, z, x + 1, 9, z + 1, OAK)
    x, y, z = np.indices(g.shape); r = np.sqrt((x - 4) ** 2 + (z - 4) ** 2); g[(r < 4.2) & (r > 3.0) & (y > 5) & (y < 9)] = JR; save("part_picks", g)


# ------------------------------------------------------------ Mom, as much of her as we ever see
def finger(g, x, y, z, length, down, c=None, w=3):
    """Goes towards +z, then bends down."""
    c = c or SKIN; box(g, x, y, z, x + w, y + 3, z + length, c); box(g, x, y - down, z + length - 3, x + w, y + 1, z + length, c)
    box(g, x, y - down, z + length - 1, x + w, y - down + 2, z + length, NAIL)

def hands():
    def arm(g, z1, cx=11, cy=13):
        x, y, z = np.indices(g.shape)
        r = ((x + .5 - cx) / 6.6) ** 2 + ((y + .5 - cy) / 5.6) ** 2; g[(r <= 1) & (z < z1)] = KNIT; g[(r <= 1.25) & (z < z1) & (z >= z1 - 5)] = KNIT2
        pattern(g, KNIT, KNIT2, lambda x, y, z: (z % 6 == 0) | ((x + y + z // 3) % 7 == 0))
        w = ((x + .5 - cx) / 4.4) ** 2 + ((y + .5 - cy) / 3.4) ** 2; g[(w <= 1) & (z >= z1) & (z < z1 + 6)] = SKIN
    g = grid(24, 24, 76); arm(g, 44); box(g, 4, 11, 49, 18, 16, 63, SKIN); box(g, 5, 16, 50, 17, 17, 62, SKIN)  # a hand that holds something from above
    for i, (x, l, d) in enumerate(((4, 10, 6), (7, 13, 8), (11, 12, 8), (15, 9, 6))): finger(g, x, 12, 62, l, d)
    box(g, 0, 8, 54, 4, 13, 60, SKIN); box(g, 0, 3, 57, 3, 9, 62, SKIN); box(g, 0, 3, 61, 3, 5, 63, NAIL)
    noise(g, SKIN, SKIN2, .1); box(g, 4, 11, 49, 18, 12, 62, SKIN2); save("hand_hold", g)
    g = grid(24, 24, 72); arm(g, 44); box(g, 5, 8, 48, 17, 18, 60, SKIN)  # a fist around a handle
    for i in range(4): box(g, 4, 6, 50 + i * 3, 8, 12, 52 + i * 3 + 1, SKIN); box(g, 14, 6, 50 + i * 3, 19, 13, 52 + i * 3 + 1, SKIN); box(g, 8, 5, 50 + i * 3, 14, 8, 52 + i * 3 + 1, SKIN2)
    box(g, 6, 16, 56, 12, 20, 66, SKIN); box(g, 6, 18, 64, 12, 20, 66, NAIL); noise(g, SKIN, SKIN2, .1); save("hand_fist", g)
    g = grid(4, 14, 78); box(g, 0, 6, 0, 4, 12, 26, BLACK); box(g, 0, 7, 25, 4, 12, 28, STEEL2)  # the knife
    for zz in range(28, 78): t = (zz - 28) / 50; box(g, 1, int(2 + max(0, t - .55) * 14), zz, 3, 12, zz + 1, BLADE); box(g, 1, int(2 + max(0, t - .55) * 14), zz, 3, int(2 + max(0, t - .55) * 14) + 1, zz + 1, WHITE)
    for zz in (6, 13, 20): g[:, 8:10, zz:zz + 2] = STEEL
    save("knife", g)
    g = grid(80, 5, 54); box(g, 0, 0, 0, 80, 5, 54, OAK); grain(g, OAK, OAK2, 0, .4, 9); box(g, 0, 0, 0, 3, 5, 54, OAK3); box(g, 77, 0, 0, 80, 5, 54, OAK3); box(g, 69, 0, 20, 73, 5, 34, 0); save("cutting_board", g)


def whole_avocado():
    """The hero's own body, mirrored: what he looked like before the knife."""
    import struct
    d = open(os.path.join(OUT, "../hero/avocado_body.vox"), "rb").read()
    i = d.index(b"SIZE") + 12; sx, sy, sz = struct.unpack("<iii", d[i:i + 12])
    i = d.index(b"XYZI") + 12; n = struct.unpack("<i", d[i:i + 4])[0]; v = np.frombuffer(d[i + 4:i + 4 + n * 4], np.uint8).reshape(-1, 4)
    i = d.index(b"RGBA") + 12; pal = np.frombuffer(d[i:i + 1024], np.uint8).reshape(-1, 4)
    g = np.zeros((sx, sz, sy), np.uint8); g[v[:, 0], v[:, 2], sy - 1 - v[:, 1]] = v[:, 3]
    front = max(z for z in range(sy) if (g[:, :, z] > 0).sum() > 0)
    fill = g[:, :, :front + 1]; w = np.concatenate([fill, fill[:, :, ::-1]], 2)
    # Everything that was flesh and now shows outside becomes skin.
    solid = w > 0; pad = np.pad(solid, 1); open_ = np.zeros_like(solid)
    for a in range(3):
        for s in (-1, 1): open_ |= ~np.roll(pad, s, a)[1:-1, 1:-1, 1:-1]
    back = g[:, :, 0:3]; skin = np.bincount(back[back > 0]).argmax()
    seen = solid & open_; flesh = np.array([pal[c - 1][:3].astype(int).sum() > 420 if c else False for c in range(256)]); w[seen & flesh[w]] = skin
    n = write_vox(f"{OUT}/avocado_whole.vox", w, {k + 1: tuple(int(q) for q in pal[k]) for k in range(255)}); print("avocado_whole", w.shape, n, "skin", skin, pal[skin - 1])


if __name__ == "__main__":
    vegetables(); shelves(); dessert(); dinner(); lemon(); parts(); hands(); whole_avocado()
