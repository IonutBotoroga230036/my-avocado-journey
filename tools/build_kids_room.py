"""The kid's room: the furniture, the toys, and what somebody left lying around.
python build_kids_room.py ../assets/props/room [names...]

Same rules as build_kitchen_props.py: x right, y up, the front faces +z. What hangs on a wall touches it
at z = 0. The number behind every name in scenes/kids_room.tscn is the size of one voxel."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = [sys.argv[0]] + (sys.argv[1:] or ["../assets/props/room"])
import build_kitchen_props as K
from build_kitchen_props import Model, OAK, OAK2, OAK3, WALNUT, WALNUT2, CREAM, CREAM2, BLACK, DARK, WHITE, PAPER, RED, RED2, YELLOW, YELLOW2, ORANGE, BLUE, BLUE2, TEAL, TEAL2, NAVY, SKY, LEAF, LEAF2, LEAF3, PINK, PINK2, STEEL, STEEL2, STEEL3, BRASS, BRASS2, SKIN, HAIR, CORK, CORK2, TERRA

rng = np.random.default_rng(12)
MODELS = {}
def model(f): MODELS[f.__name__] = f; return f

PAINT, PAINT2, PAINT3 = (243, 239, 229), (226, 220, 207), (205, 198, 184)  # white furniture
QUILT, QUILT2, STAR = (70, 106, 174), (58, 90, 152), (250, 212, 92)
MINT, MINT2, SUN, SUN2, SUN3 = (146, 204, 186), (120, 180, 162), (247, 204, 98), (230, 180, 70), (206, 152, 52)
ROSE, ROSE2, LILAC, LILAC2 = (236, 128, 136), (212, 102, 114), (186, 164, 214), (160, 136, 192)
GUAC, GUAC2, GUAC3 = (146, 152, 54), (118, 118, 42), (94, 80, 36)


def star(m, cx, cy, r, z0, z1, rgb, plane="xy"):
    """Five points."""
    a, b = (m.X, m.Y) if plane == "xy" else (m.X, m.Z); w = np.arctan2(a - cx, b - cy); d = np.hypot(a - cx, b - cy)
    lim = r * (.52 + .48 * np.abs(((w / (2 * np.pi) * 5) % 1) * 2 - 1) ** 1.3); c = m.Z if plane == "xy" else m.Y
    m.paint((d < lim) & (c > z0) & (c < z1), rgb)


# ================================================================== the furniture. Voxels of 0.15
@model
def bed():
    m = Model(168, 58, 78)
    for x0, x1, h in ((0, 7, 58), (161, 168, 42)):
        m.where((m.X > x0) & (m.X < x1) & (m.Y < h - (np.abs(m.Z - 39) / 39) ** 3 * 9), PAINT)
        for z in range(11, 66, 11): m.where((m.X > x0) & (m.X < x1) & (m.Y > 26) & (m.Y < h - 12 - (abs(z + 4 - 39) / 39) ** 3 * 9) & (m.Z > z) & (m.Z < z + 7) & ((m.X < x0 + 2) | (m.X > x1 - 2)), PAINT2)
        m.box(x0, 0, 8, x1, 13, 70, None)  # legs only at the corners
    for z in (0, 73): m.box(7, 15, z, 161, 25, z + 5, PAINT); m.box(7, 15, z, 161, 17, z + 5, PAINT2)
    m.box(7, 18, 5, 161, 22, 73, OAK2)
    m.box(8, 22, 4, 160, 38, 74, (238, 236, 232)); m.paint((m.Y > 22) & (m.Y < 38) & (m.X > 7) & (m.X < 161) & (m.g != m.c(PAINT)) & (((m.X.astype(int) + m.Z.astype(int)) % 12) < 2), (170, 192, 218))
    m.grain(PAINT, PAINT2, 0, .10, 13); return m.bevel()


@model
def blanket():
    """Lies on the bed and hangs down to the floor in front."""
    m = Model(122, 42, 88); z = m.Z; fold = 1.6 * np.sin(m.X * .21) + 1.0 * np.sin(m.X * .087 + 1)
    top = (m.Y > 34 + .8 * np.sin(m.X * .12) * np.sin(z * .10)) & (m.Y < 40 + 1.2 * np.sin(m.X * .12) * np.sin(z * .10)) & (z < 78)
    drop = (z > 73 + fold * np.clip((40 - m.Y) / 30, 0, 1)) & (z < 79.5 + fold * np.clip((40 - m.Y) / 30, 0, 1)) & (m.Y < 39.6) & (m.Y > 2.5 + 2.0 * np.sin(m.X * .13))
    m.where(top | drop, QUILT); m.speckle(QUILT, QUILT2, .10)
    m.paint((m.X < 13), (238, 236, 228)); m.paint((m.X > 11) & (m.X < 13), (200, 204, 214))  # folded back at the top
    for i, (x, zz) in enumerate(((30, 20), (58, 38), (92, 18), (110, 50), (36, 60), (76, 66), (104, 74), (20, 42))): star(m, x, zz, 6.4 if i % 2 else 5.0, 33, 42, STAR, "xz")
    for i, (x, y) in enumerate(((26, 22), (52, 12), (80, 24), (106, 14), (66, 30), (40, 32))): star(m, x, y, 6.2 if i % 2 else 4.8, 70, 88, STAR)
    m.paint((drop) & (m.Y < 6.5 + 2.0 * np.sin(m.X * .13)), SKY); return m


@model
def pillow():
    m = Model(30, 13, 50); q = (np.abs(m.X - 15) / 14.5) ** 3.2 + (np.abs(m.Y - 6) / (6.4 - 1.4 * np.cos((m.Z - 25) / 25 * 2.4))) ** 2.2 + (np.abs(m.Z - 25) / 24.5) ** 3.4
    m.where(q <= 1, (246, 244, 240)); m.speckle((246, 244, 240), (228, 230, 236), .08); m.paint((((m.X.astype(int)) % 10) < 2) & (m.Y > 5), (190, 208, 232)); return m


def books_row(m, x0, x1, y, z1, high, seed, full=False):
    """full: not a finger fits between them, and nothing with legs can stand in front of them."""
    r = np.random.default_rng(seed); cols = [RED, BLUE, YELLOW, TEAL, LEAF, ORANGE, NAVY, PINK2, LILAC, CREAM2, RED2, BLUE2, SUN2, MINT2]; x = x0
    while x < x1 - 3:
        w = int(r.integers(3, 8)); h = int(high * (r.uniform(.86, 1.0) if full else r.uniform(.62, .96))); c = cols[r.integers(len(cols))]; dz = int(r.integers(0, 2 if full else 5)); w = min(w, x1 - x) if x1 - x < 11 or not full else w
        if full and x1 - x - w < 4: w = x1 - x
        if r.random() < .10 and not full: x += int(r.integers(3, 7)); continue
        m.box(x, y, 6, x + w, y + h, z1 - dz, c); band = tuple(int(min(255, v * 1.28 + 18)) for v in c); m.box(x, y + int(h * .72), z1 - dz - 1, x + w, y + int(h * .72) + 2, z1 - dz, band); m.box(x, y + 3, z1 - dz - 1, x + w, y + 4, z1 - dz, band)
        m.box(x, y + h - 1, 7, x + w, y + h, z1 - dz - 1, PAPER)
        if w > 4: m.box(x + w - 1, y, 6, x + w, y + h, z1 - dz, tuple(int(v * .82) for v in c))
        x += w


@model
def bookshelf():
    m = Model(108, 134, 42); m.box(0, 0, 0, 108, 134, 42, OAK); m.box(5, 6, 3, 103, 129, 42, None); m.box(5, 6, 1, 103, 129, 3, OAK3)
    for i, y in enumerate((34, 64, 96)): m.box(5, y, 3, 103, y + 5, 41, OAK)
    m.box(52, 39, 3, 57, 64, 40, OAK)
    # So full that nobody can climb it. That is what tacks are for.
    books_row(m, 5, 103, 6, 41, 27, 1, True); books_row(m, 5, 52, 39, 41, 24, 2, True); books_row(m, 5, 71, 69, 41, 26, 4, True); books_row(m, 30, 102, 101, 33, 26, 5)
    m.box(57, 39, 4, 103, 63, 41, SKY); m.box(57, 57, 40, 103, 59, 41, BLUE); m.box(57, 39, 40, 103, 41, 41, BLUE); m.box(75, 52, 40, 86, 55, 41, NAVY); m.text("STUFF", 66, 44, 40, WHITE, 1, 1)  # so says the box
    m.box(71, 69, 4, 103, 95, 41, SUN); m.box(71, 87, 4, 103, 89, 41, SUN3); m.box(83, 76, 40, 93, 82, 41, PAPER); m.box(85, 78, 40, 91, 79, 41, DARK)  # a box with who knows what
    m.box(7, 101, 8, 26, 114, 34, ROSE); m.box(6, 114, 7, 27, 118, 35, ROSE2)
    m.grain(OAK, OAK2, 0, .3, 14); return m.bevel()


@model
def globe():
    """The world. It has a dent where somebody dropped it. Voxels of 0.13."""
    m = Model(26, 30, 24); m.tube(13, 12, 7, 0, 2, OAK3); m.tube(13, 12, 1.6, 2, 5, BRASS); q = np.sqrt((m.X - 13) ** 2 + (m.Y - 16) ** 2 + (m.Z - 12) ** 2); m.where(q < 9.4, SKY)
    m.paint((q < 9.6) & (m.g != 0) & (m.Y > 6) & (np.sin(m.X * .52 + 1) + np.cos(m.Y * .43 + m.Z * .33) > .62), LEAF); m.paint((q < 9.6) & (m.Y > 23.6), WHITE)
    a = np.hypot(m.X - 13, m.Y - 16); m.where((a > 10.2) & (a < 11.8) & (np.abs(m.Z - 12) < 1) & ((m.X < 13) | (m.Y > 25)), BRASS); return m


@model
def desk():
    m = Model(154, 60, 74); m.box(0, 54, 0, 154, 60, 74, OAK); m.box(5, 0, 4, 12, 54, 11, PAINT); m.box(5, 0, 62, 12, 54, 69, PAINT); m.box(6, 46, 5, 104, 54, 9, PAINT2)
    m.box(104, 3, 4, 150, 54, 70, PAINT); m.box(106, 0, 8, 148, 3, 66, PAINT3)
    for i, (y0, y1) in enumerate(((5, 21), (23, 37), (39, 52))):
        m.box(107, y0, 69, 147, y1, 72, (MINT, SUN, ROSE)[i]); m.box(107, y0, 69, 147, y0 + 1, 72, (MINT2, SUN2, ROSE2)[i]); m.ball(127, (y0 + y1) / 2, 72, 2.6, 2.6, 2.2, BRASS)
    m.grain(OAK, OAK2, 0, .32, 15); m.speckle(PAINT, PAINT2, .03)
    for x, z, c in ((22, 40, BLUE), (24, 44, BLUE), (27, 43, BLUE), (80, 20, RED), (84, 22, RED), (60, 58, LEAF)): m.box(x, 59, z, x + 5, 60, z + 2, c)  # it has seen some paint
    return m.bevel()


@model
def wardrobe():
    m = Model(108, 160, 42); m.box(0, 4, 0, 108, 160, 40, PAINT); m.box(4, 0, 4, 12, 4, 36, PAINT3); m.box(96, 0, 4, 104, 4, 36, PAINT3); m.box(0, 156, 0, 108, 160, 42, PAINT2); m.box(0, 4, 0, 108, 9, 41, PAINT2)
    for x0, x1 in ((4, 53), (55, 104)):
        m.box(x0, 11, 39, x1, 154, 42, MINT); m.box(x0 + 6, 18, 41, x1 - 6, 80, 42, MINT2); m.box(x0 + 7, 19, 41, x1 - 7, 79, 42, MINT); m.box(x0 + 6, 88, 41, x1 - 6, 147, 42, MINT2); m.box(x0 + 7, 89, 41, x1 - 7, 146, 42, MINT)
    for x in (49, 59): m.ball(x, 82, 42, 2.4, 3.6, 2, BRASS)
    # stickers, as high as somebody could reach that year
    for x, y, r, c in ((20, 42, 6, ORANGE), (34, 60, 4, RED), (80, 36, 7, SKY), (92, 58, 4, YELLOW), (70, 64, 3, LILAC)): m.paint((np.hypot(m.X - x, m.Y - y) < r) & (m.Z > 40), c)
    m.paint((np.abs((m.X - 20) * .4 - (m.Y - 42)) < 1.1) & (np.abs(m.X - 20) < 10) & (m.Z > 40), CREAM); star(m, 40, 34, 6, 40, 42, YELLOW); star(m, 74, 20, 5, 40, 42, PINK2)
    m.box(96, 18, 41, 100, 28, 42, RED); m.box(95, 26, 41, 101, 28, 42, WHITE); return m.bevel()


@model
def dresser():
    m = Model(136, 54, 60); m.box(0, 4, 0, 136, 50, 56, SUN); m.box(0, 50, 0, 136, 54, 59, PAINT); [m.box(x, 0, z, x + 7, 4, z + 7, OAK3) for x in (4, 125) for z in (4, 46)]
    for i in range(3):
        for j in range(2):
            x, y = 5 + i * 43, 8 + j * 21; m.box(x, y, 55, x + 40, y + 18, 58, SUN2); m.box(x + 2, y + 2, 57, x + 38, y + 16, 58, SUN)
            for k in (11, 29): m.ball(x + k, y + 9, 58, 2.3, 2.3, 2, PAINT)
    m.box(52, 28, 58, 66, 30, 60, PAINT); m.speckle(SUN, SUN2, .05)
    # one drawer never closes, because of the sock
    m.box(91, 8, 56, 131, 26, 60, SUN2); return m.bevel()


@model
def nightstand():
    m = Model(44, 44, 42); m.box(0, 40, 0, 44, 44, 42, PAINT); m.box(2, 4, 1, 42, 40, 40, PAINT); m.box(6, 7, 36, 38, 22, 41, None); m.box(6, 7, 5, 38, 22, 36, OAK3); m.box(6, 7, 5, 38, 22, 42, None); [m.box(x, 0, z, x + 5, 4, z + 5, PAINT3) for x in (3, 36) for z in (3, 33)]
    m.box(5, 25, 39, 39, 38, 41, ROSE); m.ball(22, 31, 41, 2.4, 2.4, 2, BRASS); m.box(8, 7, 8, 30, 11, 30, BLUE); m.box(9, 11, 9, 29, 14, 29, RED); m.box(10, 14, 8, 31, 17, 28, YELLOW); return m.bevel()


@model
def shelf_long():
    m = Model(184, 14, 30); m.box(0, 9, 0, 184, 14, 30, OAK); m.grain(OAK, OAK2, 0, .32, 16)
    for x in (20, 88, 156): m.box(x, 0, 0, x + 5, 9, 4, PAINT); m.where((m.X > x) & (m.X < x + 5) & (m.Y > 5 - 0 + (m.Z - 4) * .22) & (m.Y < 9) & (m.Z < 24), PAINT)
    return m.bevel()


@model
def sill_deep():
    m = Model(222, 5, 32); m.box(0, 0, 0, 222, 5, 32, (250, 248, 242)); m.box(0, 0, 28, 222, 1, 32, (226, 222, 212)); m.speckle((250, 248, 242), (240, 236, 226), .06); return m.bevel()


@model
def door_room():
    """The handle is on the right."""
    m = Model(74, 158, 9); m.box(0, 0, 0, 74, 158, 5, PAINT)
    for x0, x1 in ((8, 34), (40, 66)):
        for y0, y1 in ((12, 62), (84, 146)): m.box(x0, y0, 4, x1, y1, 5, PAINT3); m.box(x0 + 2, y0 + 2, 4, x1 - 2, y1 - 2, 5, PAINT2); m.box(x0, y0, 0, x1, y1, 1, PAINT3); m.box(x0 + 2, y0 + 2, 0, x1 - 2, y1 - 2, 1, PAINT2)
    m.box(64, 78, 5, 70, 92, 6, BRASS); m.box(66, 85, 6, 69, 88, 9, BRASS2); m.box(52, 85, 7, 69, 88, 9, BRASS2); m.box(66, 80, 5, 68, 82, 6, BLACK)
    m.box(64, 78, 0, 70, 92, 1, BRASS); m.box(56, 85, 0, 69, 88, 1, BRASS2)  # the other side, for whoever waits on the landing
    # very clear instructions
    m.box(16, 96, 5, 58, 130, 6, PAPER); m.box(16, 96, 5, 58, 97, 6, (222, 216, 200)); m.text("NO", 22, 116, 5, RED, 2, 6); m.text("CATS", 21, 101, 5, RED, 2, 6); m.box(41, 117, 5, 55, 127, 6, (44, 44, 54)); m.box(41, 127, 5, 44, 130, 6, (44, 44, 54)); m.box(52, 127, 5, 55, 130, 6, (44, 44, 54)); m.box(44, 121, 5, 46, 124, 6, LEAF3); m.box(50, 121, 5, 52, 124, 6, LEAF3)
    m.line((40, 116, 5.5), (56, 129, 5.5), 1.2, RED); m.box(35, 128, 5, 39, 133, 6, (216, 222, 196)); return m


@model
def door_hall():
    """The same kind of door, for the kitchen. Without instructions, but somebody with claws has asked to be let in."""
    m = Model(74, 158, 9); m.box(0, 0, 0, 74, 158, 5, PAINT)
    for x0, x1 in ((8, 34), (40, 66)):
        for y0, y1 in ((12, 62), (84, 146)): m.box(x0, y0, 4, x1, y1, 5, PAINT3); m.box(x0 + 2, y0 + 2, 4, x1 - 2, y1 - 2, 5, PAINT2)
    m.box(64, 78, 5, 70, 92, 6, BRASS); m.box(66, 85, 6, 69, 88, 9, BRASS2); m.box(52, 85, 7, 69, 88, 9, BRASS2); m.box(66, 80, 5, 68, 82, 6, BLACK)
    for x, y, l in ((44, 3, 22), (48, 2, 27), (52, 4, 24), (56, 3, 18), (14, 2, 15), (18, 3, 19), (22, 2, 14)): m.line((x, y, 4.6), (x - 3, y + l, 4.6), .8, (176, 160, 138))
    return m


@model
def mom_list():
    """Thursday, all of it. The whole game is on this piece of paper. Voxels of 0.1."""
    m = Model(76, 68, 2); m.box(0, 0, 0, 76, 68, 1, PAPER); [m.box(3, y - 2, 0, 73, y - 1, 1, (214, 226, 236)) for y in range(8, 50, 9)]; m.box(33, 65, 0, 43, 68, 2, (236, 214, 150)); m.box(0, 0, 0, 76, 1, 1, (226, 220, 204))
    m.text("THURSDAY", 7, 53, 0, NAVY, 2, 1)
    for i, words in enumerate(("BREAKFAST", "VACUUM UPSTAIRS", "GUACAMOLE", "MOVIE NIGHT", "COMPOST")):
        y = 42 - i * 9; m.box(4, y, 0, 10, y + 6, 1, NAVY); m.box(5, y + 1, 0, 9, y + 5, 1, PAPER); m.text(words, 14, y, 0, (62, 70, 96), 1, 1)
    m.line((4.5, 45.5, .5), (6.5, 43, .5), .9, LEAF); m.line((6.5, 43, .5), (12, 50, .5), .9, LEAF)  # that one is done
    m.box(75 - 1, 35, 0, 75, 38, 1, RED); m.box(75 - 1, 33, 0, 75, 34, 1, RED)
    for x, y in ((60, 18), (61, 18), (63, 18), (64, 18), (59, 17), (60, 17), (61, 17), (62, 17), (63, 17), (64, 17), (65, 17), (60, 16), (61, 16), (62, 16), (63, 16), (64, 16), (61, 15), (62, 15), (63, 15), (62, 14)): m.box(x, y, 0, x + 1, y + 1, 1, RED)
    return m


@model
def door_frame():
    m = Model(92, 168, 5); m.box(0, 0, 0, 92, 168, 5, PAINT); m.box(8, 0, 0, 84, 160, 5, None); m.box(0, 0, 4, 2, 168, 5, PAINT2); m.box(90, 0, 4, 92, 168, 5, PAINT2); m.box(0, 166, 4, 92, 168, 5, PAINT2); return m


@model
def toy_chest():
    m = Model(66, 62, 40); m.box(0, 3, 0, 66, 34, 40, RED); m.box(4, 7, 4, 62, 34, 36, None); [m.box(x, 0, z, x + 6, 3, z + 6, OAK3) for x in (2, 58) for z in (2, 32)]
    m.box(0, 30, 0, 66, 34, 3, RED2); m.where((m.X > 0) & (m.X < 66) & (np.abs((m.Y - 34) - (3 - m.Z) * -.0) < 28) & (m.Y > 34) & (m.Z < 4), RED); m.box(3, 37, 3, 63, 58, 4, RED2)  # the lid leans on the wall
    star(m, 33, 48, 8, 2, 5, STAR); m.box(20, 14, 39, 46, 26, 40, CREAM); m.text("TOYS", 22, 16, 39, RED2, 1.6 and 1, 40)
    m.box(4, 7, 4, 62, 25, 36, DARK); r = np.random.default_rng(3)
    for i in range(22): x, z = r.uniform(9, 57), r.uniform(9, 31); m.ball(x, 25 + r.uniform(0, 5), z, r.uniform(3, 6), r.uniform(3, 5), r.uniform(3, 6), [BLUE, YELLOW, LEAF, ORANGE, PINK2, TEAL, WHITE, LILAC][i % 8])
    m.line((40, 28, 20), (50, 44, 24), 2, OAK); m.ball(51, 46, 24, 4, 4, 4, RED); return m


@model
def curtain_stars():
    """One side, tied together. The other side is turned around."""
    m = Model(26, 88, 10); w = np.interp(m.Y, [0, 24, 34, 60, 88], [11, 9, 6, 11, 12.5]); q = (np.abs(m.X - 13) < w) & (np.abs(m.Z - 5 - 1.6 * np.sin(m.X * 1.1)) < 2.6)
    m.where(q, (244, 208, 104)); m.paint(np.sin(m.X * 1.1) > .5, (228, 184, 78)); r = np.random.default_rng(6)
    for i in range(26): star(m, r.uniform(3, 23), r.uniform(4, 84), 2.6, 0, 10, WHITE)
    m.where((np.abs(m.Y - 31) < 2) & (np.abs(m.X - 13) < 7.5) & (np.abs(m.Z - 5) < 4), BLUE); return m


# ================================================================== the doll's house. Voxels of 0.075, so he is as tall in there as a grown-up
@model
def dollhouse():
    m = Model(150, 158, 78); wall, wall2, roof, roof2 = (250, 236, 222), (236, 214, 196), (206, 82, 70), (176, 62, 56)
    m.box(4, 0, 2, 146, 96, 74, wall); m.box(0, 0, 0, 150, 3, 78, LEAF2)
    rooms = ((8, 74, 5, 47, SKY, "wave"), (78, 142, 5, 47, MINT, "tile"), (8, 74, 51, 93, PINK, "dots"), (78, 142, 51, 93, (252, 226, 160), "line"))
    for x0, x1, y0, y1, c, how in rooms:
        m.box(x0, y0, 6, x1, y1, 78, None); m.box(x0, y0, 5, x1, y1, 6, c); m.box(x0, y0 - 2, 5, x1, y0, 76, OAK2 if how != "tile" else (226, 234, 236)); d = tuple(int(v * .86) for v in c); X, Y = m.X.astype(int), m.Y.astype(int); back = (m.Z < 6) & (m.Z > 5) & (m.X > x0) & (m.X < x1) & (m.Y > y0) & (m.Y < y1)
        m.where(back & {"wave": (X + (np.sin(Y * .5) * 2).astype(int)) % 8 < 2, "tile": (X % 7 == 0) | (Y % 7 == 0), "dots": ((X % 8) < 2) & ((Y % 8) < 2), "line": X % 8 < 2}[how], d); m.box(x0, y0, 5, x1, y0 + 3, 7, WHITE)
    m.box(74, 5, 34, 78, 34, 54, None); m.box(74, 51, 34, 78, 80, 54, None)  # a door between the rooms, downstairs and upstairs
    for x in (2, 145):
        for y in (18, 64): m.box(x, y, 28, x + 5, y + 18, 50, None); m.box(x + 1, y + 8, 28, x + 3, y + 10, 50, WHITE); m.box(x + 1, y, 38, x + 3, y + 18, 40, WHITE)
    m.where((m.Y > 96) & (m.Y < 158) & (np.abs(m.X - 75) < 78 - (m.Y - 96) * 1.22) & (m.Z < 77), roof); m.where((m.Y > 100) & (np.abs(m.X - 75) < 66 - (m.Y - 100) * 1.22) & (m.Z > 6), None); m.box(4, 93, 2, 146, 97, 76, OAK2)
    m.where((m.Y > 100) & (np.abs(m.X - 75) < 66 - (m.Y - 100) * 1.22) & (m.Z > 5) & (m.Z < 6), (222, 190, 150)); shingle = ((m.Y.astype(int) // 5 * 4 + m.Z.astype(int)) % 9 < 1) | (m.Y.astype(int) % 5 == 0); m.paint((m.g == m.c(roof)) & shingle, roof2)
    m.box(112, 118, 20, 126, 146, 34, (190, 120, 96)); m.box(110, 146, 18, 128, 150, 36, WHITE); return m


def tiny(x, y, z): return Model(x, y, z)  # doll furniture, voxels of 0.06
@model
def doll_bed():
    m = tiny(52, 26, 30); m.box(0, 0, 0, 4, 26, 30, WHITE); m.box(48, 0, 0, 52, 16, 30, WHITE); m.box(4, 5, 1, 48, 9, 29, WHITE); m.box(4, 9, 2, 48, 13, 28, (240, 238, 234)); m.box(18, 11, 1, 48, 15, 29, ROSE); m.box(18, 11, 1, 21, 15, 29, WHITE); m.box(6, 13, 6, 15, 16, 24, WHITE); m.speckle(ROSE, ROSE2, .2); return m
@model
def doll_table():
    m = tiny(36, 18, 26); m.box(0, 15, 0, 36, 18, 26, RED); [m.box(x, 0, z, x + 3, 15, z + 3, WHITE) for x in (2, 31) for z in (2, 21)]; return m
@model
def doll_plate():
    """Plastic food. One of them looks familiar."""
    m = tiny(20, 7, 20); m.disc; m.where((np.hypot(m.X - 10, m.Z - 10) < 9.5) & (m.Y < 1.6), WHITE); m.where((np.hypot(m.X - 10, m.Z - 10) < 9.5) & (np.hypot(m.X - 10, m.Z - 10) > 7.6) & (m.Y < 2.4), BLUE); m.ball(10, 3.0, 10, 4.6, 3.0, 6.0, LEAF2); m.where((((m.X - 10) / 4.0) ** 2 + ((m.Z - 10) / 5.4) ** 2 < 1) & (m.Y > 4) & (m.Y < 6), (222, 230, 150)); m.ball(10, 5.2, 11, 2.0, 1.4, 2.0, (150, 92, 44)); return m
@model
def doll_tub():
    m = tiny(46, 20, 26); m.where(((np.abs(m.X - 23) / 22) ** 3 + (np.abs(m.Z - 13) / 12) ** 3 < 1) & (m.Y > 3), WHITE); m.where(((np.abs(m.X - 23) / 19) ** 3 + (np.abs(m.Z - 13) / 9) ** 3 < 1) & (m.Y > 7), None); m.where(((np.abs(m.X - 23) / 19) ** 3 + (np.abs(m.Z - 13) / 9) ** 3 < 1) & (m.Y > 12) & (m.Y < 14), SKY); [m.box(x, 0, z, x + 3, 4, z + 3, BRASS) for x in (6, 37) for z in (5, 18)]; m.box(40, 18, 12, 42, 20, 14, BRASS); return m
@model
def doll_stove():
    m = tiny(28, 30, 22); m.box(0, 0, 0, 28, 30, 20, WHITE); m.box(4, 4, 19, 24, 18, 21, STEEL); m.box(6, 6, 20, 22, 16, 21, DARK); m.box(3, 19, 20, 25, 20, 22, STEEL2); [m.box(x, 24, 20, x + 3, 27, 21, RED) for x in (4, 9, 16, 21)]; [m.where((np.hypot(m.X - x, m.Z - z) < 3.6) & (m.Y > 29), DARK) for x, z in ((8, 6), (20, 6), (8, 14), (20, 14))]; return m
@model
def doll_chair():
    m = tiny(16, 28, 16); m.box(0, 11, 0, 16, 14, 16, RED); [m.box(x, 0, z, x + 2, 11, z + 2, WHITE) for x in (1, 13) for z in (1, 13)]; m.box(0, 14, 0, 16, 28, 3, WHITE); m.box(3, 17, 0, 13, 25, 3, None); return m


# ================================================================== somebody lives here. Voxels of 0.12
@model
def cage_tray():
    m = Model(122, 15, 72); m.box(0, 0, 0, 122, 15, 72, BLUE); m.box(3, 5, 3, 119, 15, 69, None); m.box(3, 5, 3, 119, 10, 69, (232, 202, 146)); r = np.random.default_rng(5); h = r.random((122, 72)); m.g[:, 10, :][(h > .62) & (m.g[:, 9, :] == m.c((232, 202, 146)))] = m.c((244, 220, 170)); m.g[:, 9, :][(h < .22) & (m.g[:, 9, :] == m.c((232, 202, 146)))] = m.c((208, 174, 116)); m.box(0, 13, 0, 122, 15, 3, BLUE2); m.box(0, 13, 69, 122, 15, 72, BLUE2); return m.bevel()


@model
def cage_bars():
    """The lid in the top is open. It has been open for a while."""
    m = Model(122, 66, 72); w = (206, 212, 220)
    for x in range(1, 122, 6):
        for z in (1, 70): m.box(x, 0, z, x + 1, 66, z + 1, w)
        m.box(x, 65, 1, x + 1, 66, 71, w)
    for z in range(1, 72, 6):
        for x in (1, 120): m.box(x, 0, z, x + 1, 66, z + 1, w)
    for y in (0, 22, 44, 65):
        for z in (1, 70): m.box(1, y, z, 121, y + 1, z + 1, w)
        for x in (1, 120): m.box(x, y, 1, x + 1, y + 1, 71, w)
    m.box(44, 65, 20, 84, 66, 56, None); [m.box(a, 64, b, c, 66, d, (240, 190, 60)) for a, b, c, d in ((43, 19, 85, 21), (43, 55, 85, 57), (43, 19, 45, 57), (83, 19, 85, 57))]; return m


@model
def cage_house():
    m = Model(44, 40, 40); m.box(2, 0, 2, 42, 24, 38, OAK2); m.box(5, 0, 5, 39, 22, 35, None); m.where((m.Y > 24) & (np.abs(m.X - 22) < 24 - (m.Y - 24) * 1.35) & (m.Z > 0) & (m.Z < 40), RED); m.disc(22, 11, 9, 34, 40, None); m.box(14, 0, 34, 30, 11, 40, None); m.grain(OAK2, OAK3, 0, .4, 7); m.text("NOM", 17, 26, 39, CREAM, 1, 40); return m


@model
def cage_bottle():
    m = Model(12, 40, 12); m.tube(6, 6, 5.4, 14, 38, (190, 226, 244)); m.tube(6, 6, 5.4, 14, 28, (120, 182, 226)); m.tube(6, 6, 5.8, 10, 15, RED); m.line((6, 10, 6), (6, 0, 11), 1.1, STEEL3); m.tube(6, 6, 3, 38, 40, RED); return m


@model
def cage_wheel():
    """Turns around z. Metal."""
    m = Model(50, 50, 14); r = np.hypot(m.X - 25, m.Y - 25); w = (236, 120, 96); m.where((r > 22.6) & (r < 24.8) & ((m.Z < 2) | (m.Z > 12)), w); a = np.arctan2(m.Y - 25, m.X - 25); m.where((r > 22.6) & (r < 24.2) & (((a / (2 * np.pi) * 26) % 1) < .32), STEEL3); m.where((r < 23) & (m.Z < 2) & ((np.abs(np.sin(a * 2)) < 1.0 / np.maximum(r, 1))), w); m.disc(25, 25, 3, 0, 3, YELLOW); return m


# ================================================================== the toys he will remember
@model
def shoe():
    """A money bank. One shoe. Nobody knows where the other one is. Voxels of 0.06."""
    m = Model(76, 66, 34); cz = 17; white, white2, red, green, green2 = (240, 234, 224), (222, 214, 202), (208, 30, 34), (30, 140, 58), (24, 118, 48)
    top = np.interp(m.X, [0, 3, 8, 18, 26, 34, 42, 48, 74], [7, 14, 19, 22.5, 26, 34, 46, 57, 60]); half = np.interp(m.X, [0, 3, 9, 20, 34, 50, 64, 69, 72, 74.6], [4, 9.5, 13.4, 14.6, 13.2, 11.8, 12.4, 10.8, 8.4, 5.0])
    up = np.clip((m.Y - 9) / np.maximum(top - 9, 1), 0, 1); q = np.abs(m.Z - cz) / np.maximum(half * (1 - .20 * up - .62 * np.clip(up - .62, 0, 1) * (m.X < 40)), 1); ankle = np.where(m.X > 60, 2.0 * np.sin(np.clip((m.Y - 30) / 24, 0, 1) * np.pi), 0)
    body = (q < 1) & (m.Y > 7) & (m.Y < top) & (m.X < 74 - ankle); m.where(body, white)
    m.where((np.abs(m.Z - cz) < half + 1.4) & (m.Y < 9.5) & (m.X < 75.4) & (m.X > .4), white); m.paint((m.Y > 5) & (m.Y < 7), BLACK); m.paint((m.Y > 8.4) & (m.Y < 9.6), BLACK)
    m.paint(body & (m.Y > 9.5) & (m.X > 19 + (m.Y - 9) * .16) & (m.X < 45 - (m.Y - 9) * .05) & (m.Y < 41), red); m.paint(body & (m.Y > 9.5) & (m.X > 60 - (m.Y - 9) * .14), green); m.paint(body & (m.X > 69) & (m.Y > 9.5) & (m.Y.astype(int) % 7 < 1), green2)
    for x in (28, 37): r = np.hypot(m.X - x, m.Y - 17); m.paint(body & (r < 3.6) & (r > 2.2), white2)
    for i, (x, y) in enumerate(((28, 26), (33, 32), (38, 39), (43, 46), (47, 53))):  # eyelets and laces
        r = np.hypot(m.X - x - 3, m.Y - y + 1.5); m.paint(body & (r < 2.4), STEEL2); m.paint(body & (r < 1.0), DARK)
        for s in (-1, 1): m.line((x - .5, y + 1.4, cz + s * 9.4), (x - 2.0, y + 2.6, cz - s * (6.0 if i % 2 else 2.0)), 1.5, WHITE)
    for a, b in (((45, 57, 17), (34, 56, 8)), ((34, 56, 8), (30, 47, 5)), ((45, 57, 17), (33, 58, 24)), ((33, 58, 24), (31, 50, 29)), ((45, 57, 17), (38, 60, 26)), ((38, 60, 26), (45, 57, 17)), ((45, 58, 17), (36, 61, 12))): m.line(a, b, 1.5, WHITE)
    m.ball(44, 57, 17, 3, 2.8, 3, white2); m.box(50, 58, 8, 72, 62, 26, None); m.where((m.X > 48) & (m.X < 73) & (np.abs(m.Z - cz) < 10.5) & (m.Y > 57) & (m.Y < 60.5), white); m.paint((m.X > 62) & (m.Y > 57) & (np.abs(m.Z - cz) < 11), green); m.box(56, 58, 16, 66, 62, 18, BLACK); return m


@model
def coin():
    m = Model(18, 4, 18); r = np.hypot(m.X - 9, m.Z - 9); m.where(r < 8.8, (226, 170, 56)); m.where((r < 7) & ((m.Y > 3) | (m.Y < 1)), (246, 204, 96)); m.where((r < 8.8) & (r > 7.6), (200, 142, 40)); star(m, 9, 9, 5, 3, 4, (214, 156, 48), "xz"); return m


@model
def puppy():
    """Domino. Lies on his belly, looks at you. Voxels of 0.055."""
    m = Model(54, 44, 78); fur, fur2, white, tan = (38, 38, 44), (58, 58, 66), (244, 242, 238), (196, 146, 84); cx = 27
    m.ball(cx, 13, 30, 14, 12, 25, fur); m.ball(cx, 15, 14, 13, 12.5, 13, fur)
    for s in (-1, 1):
        for a, b, r in (((cx + s * 10, 9, 44), (cx + s * 21, 6.2, 60), 6.0), ((cx + s * 10, 9, 12), (cx + s * 21, 6.0, 5), 6.4)): m.line(a, b, r, fur)
        m.ball(cx + s * 21.4, 6.2, 61.5, 5.6, 5.8, 6.4, white); m.ball(cx + s * 21.4, 6.0, 5.6, 5.6, 5.8, 5.6, white)
    m.line((cx, 20, 6), (cx + 1, 34, 2.6), 3.3, fur); m.ball(cx, 26, 53, 16.5, 15.0, 15.0, fur)
    m.ball(cx, 19.6, 64, 10.6, 9.0, 9.0, white)
    blaze = (np.abs(m.X - cx) < 3.4 + np.clip(28 - m.Y, 0, 6) * .7) & (m.Y > 22) & (m.Z > 52); m.paint(blaze & (np.hypot(m.X - cx, np.hypot(m.Y - 26, m.Z - 53)) < 17.5), white)
    for s in (-1, 1):
        m.line((cx + s * 13.4, 35, 51), (cx + s * 20.4, 20, 53), 4.4, fur); m.line((cx + s * 20.0, 23, 53), (cx + s * 20.8, 17, 54.4), 4.8, fur)
        m.ball(cx + s * 7.8, 28.0, 67.0, 2.2, 2.4, 2.0, (16, 16, 20)); m.box(int(cx + s * 7.8), 29, 68, int(cx + s * 7.8) + 1, 30, 70, WHITE); m.ball(cx + s * 7.6, 34.2, 64.4, 2.2, 1.4, 2.4, tan); m.paint(np.hypot(np.hypot((m.X - cx - s * 11.4) * 1.2, m.Y - 20), m.Z - 62) < 4.2, tan)
    m.paint((np.abs(m.X - cx) < 9.8) & (m.Y < 27.6) & (m.Z > 62) & (np.hypot((m.X - cx) / 10.6, np.hypot((m.Y - 19.6) / 9.0, (m.Z - 64) / 9.0)) < 1.12), white)
    m.ball(cx, 24.2, 72.4, 3.8, 2.7, 2.8, (20, 20, 24)); m.box(int(cx) - 2, 25, 74, int(cx), 26, 76, (120, 120, 130)); m.box(int(cx), 17, 72, int(cx) + 1, 22, 74, fur); [m.paint((np.abs(m.X - cx - x) < .6) & (np.abs(m.Y - y) < .6) & (m.Z > 69), fur) for x, y in ((-3, 17.5), (-2, 16.5), (-1, 16.5), (0, 16.5), (1, 16.5), (2, 16.5), (3, 17.5))]
    m.speckle(fur, fur2, .16); m.speckle(white, (226, 224, 220), .10); return m


@model
def astronaut():
    """Sewn by hand, a long time ago. Sits. Voxels of 0.06."""
    m = Model(50, 72, 52); suit, suit2, seam, cloth = (222, 220, 212), (200, 198, 190), (142, 140, 138), (232, 200, 162); cx = 25
    m.ball(cx, 21, 16, 13, 16, 11, suit); m.box(15, 14, 2, 35, 34, 9, (176, 178, 186)); m.box(17, 24, 1, 33, 26, 9, (150, 152, 162))
    for s in (-1, 1): m.line((cx + s * 7, 7, 18), (cx + s * 10, 6, 40), 6.0, suit); m.ball(cx + s * 10, 8, 45, 6.4, 8, 6.4, (120, 124, 136)); m.line((cx + s * 11, 29, 16), (cx + s * 18, 14, 22), 4.6, suit); m.ball(cx + s * 18.4, 11.6, 23, 4.6, 4.8, 4.6, ORANGE); m.paint(np.hypot(np.hypot(m.X - cx - s * 9, m.Y - 11), m.Z - 32) < 4.6, ORANGE if s > 0 else TEAL)
    m.ball(cx, 51, 18, 18, 17.5, 17, suit); m.where((((m.X - cx) / 13.4) ** 2 + ((m.Y - 50) / 12) ** 2 < 1) & (m.Z > 27), None); m.ball(cx, 50, 19, 13.6, 12.6, 13.0, cloth); ring = (((m.X - cx) / 14.6) ** 2 + ((m.Y - 50) / 13.2) ** 2 < 1) & (((m.X - cx) / 12.6) ** 2 + ((m.Y - 50) / 11.2) ** 2 > 1) & (m.Z > 25) & (m.Z < 31); m.where(ring, (84, 92, 122))
    m.where((np.hypot(m.X - 19, m.Y - 52) < 2.9) & (m.Z > 29) & (m.Z < 33), (36, 34, 40)); [m.box(x, y, 32, x + 1, y + 1, 33, WHITE) for x, y in ((18, 51), (19, 53))]
    for k in range(-2, 3): m.paint((np.abs(m.X - 31 - k) < .6) & ((np.abs(m.Y - 52 - k) < .6) | (np.abs(m.Y - 52 + k) < .6)) & (m.Z > 27), (70, 50, 50))
    for k in range(-5, 6): m.paint((np.abs(m.X - cx - k) < .6) & (np.abs(m.Y - 43.5 - k * k * .10) < .6) & (m.Z > 27) & (k % 2 == 0), (170, 70, 70))
    m.ball(16, 46, 31, 2, 1.4, 1.2, (240, 160, 150)); m.ball(34, 46, 31, 2, 1.4, 1.2, (240, 160, 150)); m.paint((np.abs(m.X - cx) < .7) & (m.Y.astype(int) % 3 != 0) & ((m.Y > 62) | (m.Y < 36)), seam); m.paint((np.abs(m.Y - 34) < .8) & (m.X.astype(int) % 3 != 0), seam)
    star(m, 18, 26, 4.4, 20, 40, YELLOW); m.box(27, 24, 25, 32, 26, 29, RED); m.speckle(suit, suit2, .16); return m


@model
def rocket():
    """Tin. It has been to the moon and back, on this shelf. Voxels of 0.075."""
    m = Model(52, 118, 52); c = 26; r = np.hypot(m.X - c, m.Z - c); y = m.Y; R = np.interp(y, [14, 24, 48, 74, 96, 110, 117], [9.5, 12.5, 15, 14, 9, 4, .6])
    m.where((r < R) & (y > 14) & (y < 117), (236, 238, 242)); m.paint(y > 90, RED); m.paint((y > 88) & (y < 91), YELLOW); m.paint((y > 24) & (y < 28), RED); m.paint((y > 30) & (y < 31), RED); m.tube(c, c, 8.5, 6, 14, DARK, 7); m.tube(c, c, 9, 6, 8, STEEL2)
    for k in range(4):
        a = k * np.pi / 2 + np.pi / 4; u = (m.X - c) * np.cos(a) + (m.Z - c) * np.sin(a); v = -(m.X - c) * np.sin(a) + (m.Z - c) * np.cos(a); m.where((np.abs(v) < 1.8) & (u > 8) & (u < np.interp(y, [0, 16, 44], [24, 23, 11])) & (y < 44) & (y > np.interp(u, [8, 16, 24], [16, 8, 0])), RED)
    for yy in (56, 76): q = np.hypot(m.X - c, y - yy); m.paint((q < 6.4) & (m.Z > c), BRASS); m.paint((q < 4.6) & (m.Z > c), (70, 120, 170)); m.paint((np.hypot(m.X - c + 1.6, y - yy - 1.6) < 1.4) & (m.Z > c), WHITE)
    a = np.arctan2(m.Z - c, m.X - c); m.paint((np.abs(np.sin(a * 4)) < .05) & (y > 32) & (y < 88), STEEL); return m


@model
def truck_body():
    """The big one, with a remote control. The front looks to +x. Voxels of 0.1."""
    m = Model(92, 62, 50); paint, paint2, glass = (178, 190, 206), (150, 162, 182), (54, 66, 84); cz = 25
    m.box(6, 15, 14, 88, 20, 36, DARK); [m.line((x, 14, 10), (x, 14, 40), 1.8, STEEL2) for x in (18, 73)]; [m.line((x, 15, z), (x + 3, 27, z + (3 if z < 25 else -3)), 1.6, YELLOW) for x in (18, 73) for z in (12, 38)]  # axles and springs
    m.box(3, 21, 5, 37, 37, 45, paint); m.box(6, 32, 8, 34, 40, 42, None); m.box(6, 31, 8, 34, 32, 42, BLACK); [m.box(x, 32, 8, x + 1, 33, 42, DARK) for x in range(8, 34, 4)]  # low enough to look over the edge
    m.box(3, 34, 8, 6, 40, 42, None)  # open at the back
    m.box(37, 21, 5, 64, 40, 45, paint); m.where((m.Y >= 40) & (m.Y < 57) & (m.X > 38 + (m.Y - 40) * .10) & (m.X < 64 - (m.Y - 40) * .46) & (np.abs(m.Z - cz) < 19 - (m.Y - 40) * .12), glass); m.where((m.Y > 55) & (m.Y < 58) & (m.X > 38) & (m.X < 57) & (np.abs(m.Z - cz) < 18), paint); [m.where((m.Y >= 40) & (m.Y < 57) & (np.abs(m.X - (x - (m.Y - 40) * k)) < 1.3) & (np.abs(m.Z - cz) < 19.4 - (m.Y - 40) * .12) & (np.abs(m.Z - cz) > 15), paint) for x, k in ((40, -.10), (51, 0), (62.6, .46))]
    m.box(64, 21, 5, 88, 38, 45, paint); m.where((m.X > 62) & (m.X < 88) & (m.Y > 38) & (m.Y < 40.5) & (np.abs(m.Z - cz) < 13), paint2); m.box(66, 38, 21, 78, 42, 29, STEEL3); m.box(76, 39, 22, 79, 41, 28, BLACK)
    for x in (18, 73): m.where((np.hypot(m.X - x, m.Y - 15) < 18) & (np.abs(m.Z - cz) > 14), None); m.where((np.hypot(m.X - x, m.Y - 15) < 20) & (np.hypot(m.X - x, m.Y - 15) >= 18) & (np.abs(m.Z - cz) > 19.5) & (np.abs(m.Z - cz) < 21.6) & (m.Y > 18), BLACK)
    m.box(86, 24, 9, 89, 36, 41, BLACK); m.box(88, 28, 14, 90, 33, 20, (255, 244, 190)); m.box(88, 28, 30, 90, 33, 36, (255, 244, 190)); [m.box(88, y, 21, 89, y + 1, 29, STEEL2) for y in (27, 29, 31, 33)]; [m.line((89, y, 8), (89, y, 42), 1.5, BLACK) for y in (18, 24)]; m.line((89, 18, 14), (89, 30, 14), 1.3, BLACK); m.line((89, 18, 36), (89, 30, 36), 1.3, BLACK); [m.line((2.4, y, 8), (2.4, y, 42), 1.5, BLACK) for y in (18, 24)]
    for z in (9, 41): m.line((33, 38, z), (35, 58, z), 1.5, BLACK)
    m.line((35, 58, 9), (35, 58, 41), 1.5, BLACK); [m.ball(37.4, 60, z, 2.4, 2.6, 2.6, YELLOW) for z in (12, 21, 29, 38)]
    m.paint((m.Y > 28) & (m.Y < 32) & (np.abs(m.Z - cz) > 18.6) & (m.g == m.c(paint)), RED); m.paint((m.Y > 32.4) & (m.Y < 33.6) & (np.abs(m.Z - cz) > 18.6) & (m.g == m.c(paint)), WHITE); m.box(2, 28, 7, 4, 32, 11, RED2); m.box(2, 28, 39, 4, 32, 43, RED2); return m


@model
def truck_wheel():
    """Turns around z."""
    m = Model(32, 32, 14); r = np.hypot(m.X - 16, m.Y - 16); a = np.arctan2(m.Y - 16, m.X - 16); tread = ((a / (2 * np.pi) * 18 + (np.abs(m.Z - 7) > 3.4) * .5) % 1) < .56; m.where((r < 14.4) | ((r < 15.8) & tread), (40, 40, 44)); m.where((r < 8) & (m.Z > 11), STEEL3); m.where((r < 8) & (m.Z > 11) & (np.abs(np.sin(a * 2.5)) < .28) & (r > 3), DARK); m.where((r < 3) & (m.Z > 12), RED); m.where((r < 8) & (m.Z < 3), STEEL2); m.where((r > 10.6) & (r < 11.4) & (m.Z > 13), (90, 90, 96)); return m


@model
def remote():
    """For the truck. The two sticks are extra parts. Voxels of 0.075."""
    m = Model(66, 18, 46); q = (np.abs(m.X - 33) / 32.6) ** 4 + (np.abs(m.Z - 23) / 22.6) ** 4 < 1; m.where(q & (m.Y < 13), (54, 56, 66)); m.where(q & (m.Y > 11) & (m.Y < 14), (74, 76, 88))
    for x in (17, 49): r = np.hypot(m.X - x, m.Z - 27); m.where((r < 11) & (m.Y > 13) & (m.Y < 15), STEEL2); m.where((r < 9) & (m.Y > 11), None); m.where((r < 9) & (m.Y > 10) & (m.Y < 12), BLACK)
    m.box(29, 13, 33, 37, 15, 37, RED); m.box(29, 13, 25, 37, 15, 28, LEAF3); m.box(22, 13, 6, 44, 14, 14, (180, 200, 170)); m.text("TURBO", 23, 8, 13, DARK, 1, 14) if False else None; m.tube(33, 5, 2.6, 13, 18, STEEL3); return m


@model
def stick():
    m = Model(12, 24, 12); m.tube(6, 6, 2.0, 0, 17, STEEL3); m.ball(6, 19, 6, 5.4, 4.6, 5.4, RED); return m


@model
def tin_robot():
    """Somebody has wound it up and gone to school. Voxels of 0.07."""
    m = Model(36, 52, 28); cz = 14; tin, tin2 = (96, 158, 186), (70, 128, 158)
    m.box(8, 15, 6, 28, 34, 22, tin); m.box(10, 17, 21, 26, 32, 23, STEEL3); m.disc(14.5, 27, 3, 22, 24, WHITE); m.line((14.5, 27, 23.5), (16, 29, 23.5), .6, RED); m.disc(21.5, 27.5, 2.2, 22, 24, RED); m.disc(21.5, 21.5, 2.2, 22, 24, YELLOW); [m.box(x, 19, 23, x + 1, 23, 24, DARK) for x in (12, 14, 16)]
    m.box(14, 34, 10, 22, 37, 18, STEEL2); m.box(10, 37, 7, 26, 49, 21, tin); m.box(12, 41, 20, 24, 46, 22, DARK); m.box(13, 42, 21, 16, 45, 23, (255, 226, 90, 1)); m.box(20, 42, 21, 23, 45, 23, (255, 226, 90, 1)); [m.box(x, 38, 21, x + 1, 40, 22, STEEL3) for x in (13, 15, 17, 19, 21)]; m.tube(18, 14, 1, 49, 52, STEEL3); m.ball(18, 51, 14, 1.8, 1.4, 1.8, RED)
    for x, s in ((4, -1), (32, 1)): m.line((x, 31, cz), (x, 19, cz + 3), 2.6, STEEL2); m.box(x - 3, 13, 14, x + 3, 19, 20, RED)
    for x in (10, 20): m.box(x, 0, 6, x + 7, 5, 24, RED); m.box(x + 1, 5, 11, x + 6, 15, 18, STEEL2)
    m.box(17, 24, 1, 19, 26, 6, BRASS); m.disc(14, 25, 3.4, 0, 2, BRASS); m.disc(22, 25, 3.4, 0, 2, BRASS); m.disc(14, 25, 1.4, 0, 2, None); m.disc(22, 25, 1.4, 0, 2, None); m.paint((m.Y > 32) & (m.Y < 34) & (m.g == m.c(tin)), tin2); return m


def _tack(c):
    m = Model(20, 20, 32); r = np.hypot(m.X - 10, m.Y - 10); d = tuple(int(v * .8) for v in c); m.where((r < 9.6) & (m.Z > 27), c); m.where((r < 9.6) & (m.Z > 27) & (m.Z < 28), d); m.where((r < 4.6) & (m.Z > 18) & (m.Z < 28), c); m.where((r < 7.4) & (m.Z > 15) & (m.Z < 19), c); m.where(((np.abs(m.X - 10) < 1) & (np.abs(m.Y - 10) < 1)) & (m.Z < 16), STEEL3); return m
@model
def tack_red(): return _tack(RED)
@model
def tack_blue(): return _tack(BLUE)
@model
def tack_yellow(): return _tack(YELLOW)
@model
def tack_tin():
    """Where they come from. Voxels of 0.08."""
    m = Model(40, 14, 40); r = np.hypot(m.X - 20, m.Z - 20); m.where(r < 19.6, STEEL); m.where((r < 18) & (m.Y > 2), None); m.where((r < 19.6) & (r > 18.4) & (m.Y > 4) & (m.Y < 10), RED2); return m


@model
def magnifier():
    """The glass itself is extra. Voxels of 0.08."""
    m = Model(58, 106, 8); r = np.hypot(m.X - 29, m.Y - 77); m.where((r < 28.6) & (r > 24.4), BRASS); m.where((r < 28.6) & (r > 27.4) & ((m.Z < 2) | (m.Z > 6)), BRASS2); m.box(26, 42, 1, 32, 50, 7, STEEL2); m.roll; m.where((np.hypot(m.X - 29, m.Z - 4) < 3.9) & (m.Y < 44), (120, 40, 36)); m.where((np.hypot(m.X - 29, m.Z - 4) < 4.4) & ((m.Y < 3) | ((m.Y > 40) & (m.Y < 44))), BRASS); return m


@model
def popcorn_bowl():
    """What is left of last night. At the bottom are the ones that never made it. Voxels of 0.09."""
    m = Model(66, 34, 66); r = np.hypot(m.X - 33, m.Z - 33); a = np.arctan2(m.Z - 33, m.X - 33); R = 20 + np.clip(m.Y, 0, 24) * .5; m.where((r < R) & (m.Y < 24), WHITE); m.where((r < R) & (m.Y < 24) & (((a / (2 * np.pi) * 16) % 1) < .5), RED); m.where((r < R - 3) & (m.Y > 3), None); rr = np.random.default_rng(8)
    m.where((r < R - 3) & (m.Y > 3) & (m.Y < 10), (226, 164, 60))
    for i in range(70): q, w = rr.uniform(0, 6.28), rr.uniform(0, 1) ** .5 * 24; x, z = 33 + w * np.cos(q), 33 + w * np.sin(q); m.ball(x, 15 + rr.uniform(0, 8) * (1 - (w / 30) ** 2), z, 3.8, 3.4, 3.8, (252, 246, 226) if i % 4 else (246, 228, 176))
    return m


@model
def dry_seed():
    """Somebody forgot the water. Voxels of 0.045."""
    m = Model(52, 30, 52); m.ball(26, 14, 26, 12, 14, 12, (124, 98, 78)); a = np.arctan2(m.Z - 26, m.X - 26); m.paint(np.abs(np.sin(a * 3 + m.Y * .16)) < .12, (84, 64, 52)); m.speckle((124, 98, 78), (146, 122, 100), .2); [m.line((26, 17, 26), (26 + 25 * np.cos(k), 18, 26 + 25 * np.sin(k)), 1.1, (222, 184, 120)) for k in (.3, 2.4, 4.5)]; m.ball(26, 14, 26, 11.5, 13.5, 11.5, (124, 98, 78)); m.paint(np.abs(np.sin(a * 3 + m.Y * .16)) < .12, (84, 64, 52)); m.speckle((124, 98, 78), (146, 122, 100), .2); return m


@model
def three_picks():
    m = Model(52, 3, 52); [m.line((26, 1.5, 26), (26 + 25 * np.cos(k), 1.5, 26 + 25 * np.sin(k)), 1.1, (222, 184, 120)) for k in (.3, 2.4, 4.5)]; m.where(np.hypot(m.X - 26, m.Z - 26) < 9, None); return m


@model
def sunflower():
    """What hamsters shoot with. Voxels of 0.05."""
    m = Model(12, 24, 8); q = ((m.X - 6) / np.interp(m.Y, [0, 8, 24], [2, 5.6, .6])) ** 2 + ((m.Z - 4) / 3.6) ** 2 < 1; m.where(q, (56, 54, 60)); m.paint(m.X.astype(int) % 3 == 0, (232, 228, 216)); return m


@model
def crayon_red(): return _crayon(RED)
@model
def crayon_blue(): return _crayon(BLUE)
@model
def crayon_green(): return _crayon(LEAF)
@model
def crayon_yellow(): return _crayon(YELLOW)
def _crayon(c):
    m = Model(66, 13, 13); r = np.hypot(m.Y - 6.5, m.Z - 6.5); R = np.interp(m.X, [0, 6, 7, 58, 59, 65], [6, 6, 6.3, 6.3, 5, 2]); m.where(r < R, c); d = tuple(int(v * .74) for v in c); m.paint(((m.X > 9) & (m.X < 11)) | ((m.X > 53) & (m.X < 55)), d); m.paint((m.X > 16) & (m.X < 48) & (np.abs(m.Y - 6.5) < 2.4) & (np.sin(m.X * .9) > -.2), tuple(int(min(255, v * .5 + 120)) for v in c)); return m


@model
def toy_piano():
    """Without its keys. Voxels of 0.12."""
    m = Model(92, 26, 34); m.box(0, 0, 0, 92, 8, 34, RED); m.box(0, 8, 0, 92, 26, 9, RED); m.box(0, 8, 0, 4, 16, 34, RED2); m.box(88, 8, 0, 92, 16, 34, RED2); m.box(4, 8, 9, 88, 10, 34, DARK); star(m, 14, 19, 5, 8, 10, YELLOW); star(m, 78, 19, 5, 8, 10, YELLOW); [m.box(x, 14, 8, x + 5, 20, 9, WHITE) for x in range(28, 64, 9)]; return m.bevel()
@model
def piano_key():
    m = Model(10, 5, 23); m.box(0, 0, 0, 10, 5, 23, WHITE); m.box(0, 0, 0, 10, 1, 23, CREAM2); return m.bevel()
def color_key(i, color):  # whoever cannot read music can read this
    def make(): m = piano_key(); m.paint((m.Y > 1) & (m.Z > 10) & (m.X > .9) & (m.X < 9.1), color); return m
    make.__name__ = f"piano_key_{i}"; return make
for i, color in enumerate(((236, 84, 74), (246, 150, 62), (250, 214, 76), (122, 198, 92), (92, 196, 202), (84, 132, 226), (158, 108, 218), (244, 134, 178))): model(color_key(i, color))


@model
def desk_lamp():
    """Voxels of 0.1."""
    m = Model(64, 104, 34); c = TEAL; m.where((np.hypot(m.X - 18, m.Z - 17) < 15) & (m.Y < 4), c); m.line((18, 4, 17), (6, 48, 17), 1.8, STEEL3); m.ball(6, 48, 17, 3.2, 3.2, 3.2, RED); m.line((6, 48, 17), (36, 90, 17), 1.8, STEEL3); m.ball(37, 91, 17, 3, 3, 3, RED)
    t = np.array([.62, -.78]); u = (m.X - 38) * t[0] + (m.Y - 90) * t[1]; v = np.hypot((m.X - 38) * t[1] - (m.Y - 90) * t[0], m.Z - 17); R = np.interp(u, [-6, 0, 22], [5, 8, 16.5]); m.where((v < R) & (u > -6) & (u < 22), c); m.where((v < R - 2) & (u > 4) & (u < 23), None); m.where((np.hypot(v, u - 13) < 6.4), (255, 236, 170, 1)); return m


@model
def moon_lamp():
    """Voxels of 0.09. The moon gets warm when it is on."""
    m = Model(46, 58, 46); c = 23; m.where((np.hypot(m.X - c, m.Z - c) < 15) & (m.Y < 4), OAK2); m.tube(c, c, 3, 4, 12, OAK2); m.ball(c, 34, c, 21, 21, 21, (255, 232, 160, 1)); d = m.g == m.c((255, 232, 160, 1)); r = np.random.default_rng(3)
    for x, y, z, q in ((14, 44, 40, 5), (32, 30, 43, 4), (20, 24, 42, 3), (40, 42, 32, 5), (6, 30, 30, 5), (24, 52, 32, 4), (8, 38, 14, 5)): m.g[d & (np.hypot(np.hypot(m.X - x, m.Y - y), m.Z - z) < q + 1)] = m.c((240, 204, 120, 1))
    return m


@model
def mobile():
    """The planets, as far as they are not lost. Hangs from the ceiling. Voxels of 0.12."""
    m = Model(112, 92, 112); c = 56; m.box(c - 1, 60, c - 1, c + 1, 92, c + 1, CREAM2); m.line((8, 60, c), (104, 60, c), 1.3, OAK); m.line((c, 60, 8), (c, 60, 104), 1.3, OAK)
    m.ball(c, 44, c, 10, 10, 10, (250, 190, 60)); m.box(c, 52, c, c + 1, 61, c + 1, CREAM2)
    for x, z, y, r, col in ((9, c, 30, 6, (206, 122, 86)), (103, c, 22, 9, (222, 172, 120)), (c, 9, 34, 7, (96, 152, 210)), (c, 103, 16, 8, (232, 206, 140))): m.box(x, y, z, x + 1, 61, z + 1, CREAM2); m.ball(x + .5, y, z + .5, r, r, r, col); m.paint(np.hypot(np.hypot(m.X - x, m.Y - y), m.Z - z) < r + 1, col) if False else None
    m.paint((np.hypot(m.X - 103, m.Z - c) < 10) & (np.abs(m.Y - 23) < 1.4), (190, 130, 84)); m.where((np.hypot(m.X - c - .5, m.Z - 103.5) < 13.4) & (np.hypot(m.X - c - .5, m.Z - 103.5) > 10) & (np.abs(m.Y - 16) < 1) & (m.Z < 112), (206, 176, 112)); m.paint((np.hypot(np.hypot(m.X - c, m.Y - 34), m.Z - 9) < 8) & (np.sin(m.X * .7) + np.cos(m.Y * .6) > .6), LEAF); return m


@model
def ball_big():
    m = Model(54, 54, 54); m.ball(27, 27, 27, 26.6, 26.6, 26.6, WHITE); a = ((np.arctan2(m.Z - 27, m.X - 27) / (2 * np.pi) * 6) % 6).astype(int); [m.paint(a == i, c) for i, c in ((0, RED), (2, YELLOW), (4, BLUE))]; m.paint(np.hypot(m.X - 27, m.Z - 27) < 5, WHITE); return m


@model
def school_bag():
    m = Model(48, 58, 30); q = (np.abs(m.X - 24) / 23) ** 4 + (np.abs(m.Y - 27) / 27) ** 4 < 1; m.where(q & (m.Z < 22), ORANGE); m.where((np.abs(m.X - 24) < 17) & (m.Y > 6) & (m.Y < 28) & (m.Z > 20) & (m.Z < 29), (222, 112, 40)); m.where((np.abs(m.X - 24) < 21) & (m.Y > 32) & (m.Z > 20) & (m.Z < 25) & q, (222, 112, 40)); [m.box(x, 26, 24, x + 4, 40, 26, NAVY) for x in (10, 34)]; m.where((np.hypot(m.X - 24, m.Y - 54) < 5) & (np.hypot(m.X - 24, m.Y - 54) > 3) & (np.abs(m.Z - 8) < 2), NAVY); star(m, 24, 17, 7, 26, 30, YELLOW); return m


# ================================================================== the carpet: a town, seen from above. At his size it is one
@model
def carpet():
    """Voxels of 0.15. Roads are 22 voxels wide, wide enough for him and a robot."""
    W, D = 250, 176; m = Model(W, 2, D); grass, grass2, road, road2, line_, walk = (126, 178, 96), (116, 166, 86), (128, 132, 142), (118, 122, 132), (238, 236, 224), (206, 200, 186); X, Z = m.X, m.Z
    m.box(0, 0, 0, W, 2, D, grass); r = np.random.default_rng(2); n = r.random((W // 4 + 1, D // 4 + 1)); t = np.kron(n, np.ones((4, 4)))[:W, :D]; m.g[:, 1, :][t > .72] = m.c(grass2)
    top = m.Y > 1; half = 11
    def street(mask): m.where(top & mask, road)
    h1, h2, v1, v2 = 36, 132, 48, 196
    ways = [np.abs(Z - h1) < half, np.abs(Z - h2) < half, np.abs(X - v1) < half, np.abs(X - v2) < half, (np.abs(np.hypot(X - 122, Z - 84) - 30) < half), (np.abs(X - 122) < half) & (Z > 112), (np.abs(Z - 84) < half) & (X > 150) & (X < 200)]
    edge = np.zeros_like(top)
    for w in [np.abs(Z - h1) < half + 3, np.abs(Z - h2) < half + 3, np.abs(X - v1) < half + 3, np.abs(X - v2) < half + 3, (np.abs(np.hypot(X - 122, Z - 84) - 30) < half + 3), (np.abs(X - 122) < half + 3) & (Z > 112), (np.abs(Z - 84) < half + 3) & (X > 150) & (X < 200)]: edge |= w
    m.where(top & edge, walk); [street(w) for w in ways]
    dash = lambda a: (a.astype(int) % 12) < 6
    m.paint(top & (np.abs(Z - h1) < 1) & dash(X) & (np.abs(X - v1) > 14) & (np.abs(X - v2) > 14), line_); m.paint(top & (np.abs(Z - h2) < 1) & dash(X) & (np.abs(X - v1) > 14) & (np.abs(X - v2) > 14) & (np.abs(X - 122) > 14), line_); m.paint(top & (np.abs(X - v1) < 1) & dash(Z) & (np.abs(Z - h1) > 14) & (np.abs(Z - h2) > 14), line_); m.paint(top & (np.abs(X - v2) < 1) & dash(Z) & (np.abs(Z - h1) > 14) & (np.abs(Z - h2) > 14) & (np.abs(Z - 84) > 14), line_)
    a = np.arctan2(Z - 84, X - 122); m.paint(top & (np.abs(np.hypot(X - 122, Z - 84) - 30) < 1) & (((a / (2 * np.pi) * 18) % 1) < .5), line_)
    for x, z, along in ((v1 + 17, h1, "z"), (v2 - 17, h2, "z"), (v2, h1 + 17, "x"), (v1, h2 - 17, "x")):  # zebra crossings
        if along == "z": m.paint(top & (np.abs(X - x) < 4) & (np.abs(Z - z) < half) & ((Z.astype(int) % 5) < 3), line_)
        else: m.paint(top & (np.abs(Z - z) < 4) & (np.abs(X - x) < half) & ((X.astype(int) % 5) < 3), line_)
    m.where(top & (np.hypot(X - 122, Z - 84) < 14), (104, 176, 216)); m.where(top & (np.hypot(X - 122, Z - 84) < 5), WHITE); m.where(top & (np.hypot(X - 122, Z - 84) < 3), (104, 176, 216))  # a fountain
    def house(x0, z0, x1, z1, c):
        d = tuple(int(v * .82) for v in c); m.where(top & (X > x0) & (X < x1) & (Z > z0) & (Z < z1), c); zc = (z0 + z1) / 2; m.where(top & (X > x0) & (X < x1) & (Z > zc) & (Z < z1), d); m.where(top & (X > x0) & (X < x1) & (np.abs(Z - zc) < 1), WHITE); m.where(top & (X > x1 - 7) & (X < x1 - 3) & (Z > z0 + 3) & (Z < z0 + 7), TERRA)
    for h in ((4, 4, 30, 20, RED), (70, 3, 98, 20, BLUE), (104, 4, 126, 20, YELLOW), (134, 3, 160, 20, TEAL), (216, 4, 244, 20, ORANGE), (4, 54, 30, 76, YELLOW), (4, 90, 30, 114, BLUE), (216, 54, 244, 78, PINK2), (216, 92, 244, 114, RED), (4, 150, 30, 172, TEAL), (64, 150, 90, 172, ORANGE), (146, 150, 176, 172, RED), (216, 150, 244, 172, LEAF2)): house(*h)
    for x, z in ((70, 60), (78, 72), (70, 112), (84, 116), (168, 58), (178, 66), (168, 112), (178, 106), (98, 160), (104, 152), (182, 160), (186, 14), (174, 10), (36, 122), (36, 62)): q = np.hypot(X - x, Z - z); m.where(top & (q < 6), LEAF); m.where(top & (q < 3.4), LEAF3)
    border = (X < 3) | (X > W - 3) | (Z < 3) | (Z > D - 3); m.where(top & border, (70, 92, 140)); return m


@model
def lunchbox():
    """Tin, with a rocket on it. Voxels of 0.1."""
    m = Model(44, 34, 22); m.box(0, 0, 0, 44, 26, 22, (92, 160, 196)); m.box(0, 18, 0, 44, 19, 22, STEEL2); m.where((np.hypot(m.X - 22, (m.Y - 26) * 1.3) < 9) & (np.hypot(m.X - 22, (m.Y - 26) * 1.3) > 6.6) & (np.abs(m.Z - 11) < 2) & (m.Y > 25), RED); m.box(20, 16, 21, 25, 21, 22, STEEL3)
    m.paint((np.abs(m.X - 12) < np.interp(m.Y, [3, 9, 15], [2.6, 2.6, .4])) & (m.Y > 3) & (m.Y < 15) & (m.Z > 21), WHITE); m.paint((np.abs(m.X - 12) < 1.2) & (m.Y > 12) & (m.Y < 16) & (m.Z > 21), RED); m.paint((np.abs(np.abs(m.X - 12) - 3.4) < 1) & (m.Y > 2) & (m.Y < 6) & (m.Z > 21), RED); [m.box(x, y, 21, x + 1, y + 1, 22, YELLOW) for x, y in ((5, 12), (20, 6), (28, 11), (34, 4), (38, 13), (31, 14))]; return m.bevel()


@model
def pencil_cup():
    """Voxels of 0.09."""
    m = Model(26, 60, 26); r = np.hypot(m.X - 13, m.Z - 13); m.where((r < 11) & (m.Y < 28), STEEL3); m.where((r < 9.4) & (m.Y > 2), None); m.paint((m.Y > 10) & (m.Y < 18), RED)
    for x, z, dx, dz, h, c in ((8, 10, -3, -2, 52, YELLOW), (16, 9, 4, -3, 48, BLUE), (13, 17, 0, 4, 56, LEAF), (9, 16, -4, 3, 44, PINK2), (17, 15, 3, 2, 50, ORANGE)): m.line((x, 3, z), (x + dx, h - 5, z + dz), 1.7, c); m.line((x + dx, h - 5, z + dz), (x + dx * 1.1, h - 2, z + dz * 1.1), 1.3, (232, 200, 150)); m.box(int(x + dx * 1.1), h - 2, int(z + dz * 1.1), int(x + dx * 1.1) + 1, h, int(z + dz * 1.1) + 1, DARK)
    return m


@model
def scissors():
    """Lie flat. Voxels of 0.08."""
    m = Model(26, 4, 56); [m.line((13 + s * 6, 2, 46), (13 - s * 3, 2, 4), 1.8, STEEL3) for s in (-1, 1)]; [m.where((np.hypot(m.X - 13 - s * 6.4, m.Z - 47) < 6.4) & (np.hypot(m.X - 13 - s * 6.4, m.Z - 47) > 3.4) & (m.Y < 4), TEAL) for s in (-1, 1)]; m.where((np.hypot(m.X - 13, m.Z - 26) < 2) & (m.Y < 4), DARK); return m


@model
def notebook():
    """Open. The words are extra. Voxels of 0.1."""
    m = Model(76, 5, 52); m.box(0, 0, 0, 76, 2, 52, (58, 92, 158)); m.box(2, 2, 1, 37, 4, 51, PAPER); m.box(39, 2, 1, 74, 4, 51, PAPER); m.box(36, 1, 0, 40, 3, 52, (58, 92, 158)); [m.box(36, 3, z, 40, 5, z + 1, STEEL2) for z in range(4, 50, 5)]
    for z in range(4, 50, 3): m.box(3, 3, z, 36, 4, z + 1, (206, 222, 238)); m.box(40, 3, z, 73, 4, z + 1, (206, 222, 238))
    m.paint((((m.X - 19) / 8.5) ** 2 + ((m.Z - 26) / 11.5) ** 2 < 1) & (m.Y > 3), LEAF2); m.paint((((m.X - 19) / 7.0) ** 2 + ((m.Z - 26) / 10) ** 2 < 1) & (m.Y > 3), (222, 230, 150)); m.paint((np.hypot(m.X - 19, m.Z - 28.5) < 4) & (m.Y > 3), (142, 88, 46)); [m.box(x, 3, 37, x + 1, 4, 43, DARK) for x in (15, 23)]; [m.box(x, 3, 20, x + 1, 4, 22, DARK) for x in (16, 21)]; m.box(9, 3, 25, 12, 4, 26, DARK); m.box(27, 3, 25, 30, 4, 26, DARK)
    for i, z in enumerate((8, 14, 20, 26, 32, 38)): m.box(44, 3, z, 70 - (i * 7) % 12, 4, z + 1, (70, 90, 150))
    return m


@model
def kernel_bag():
    """Fell over. Voxels of 0.09."""
    m = Model(56, 26, 36); q = (np.abs(m.Y - 12) / 12.4) ** 2.4 + (np.abs(m.Z - 18) / 16) ** 2.4 < 1; m.where(q & (m.X < 40), (240, 232, 210)); m.where(q & (m.X > 34) & (m.X < 48) & (((np.abs(m.Y - 12) / 9.6) ** 2.4 + (np.abs(m.Z - 18) / 13) ** 2.4) > 1), (240, 232, 210)); m.paint((m.X > 8) & (m.X < 12), RED); m.paint((m.X > 28) & (m.X < 32), RED); m.paint((m.X > 14) & (m.X < 26) & (np.abs(m.Z - 18) < 9) & (m.Y > 16), YELLOW); r = np.random.default_rng(3)
    for i in range(34): x, z = r.uniform(40, 55), 18 + r.uniform(-11, 11); m.ball(x, 1.6, z, 1.9, 1.7, 1.6, (236, 170, 50))
    return m


@model
def suitcase():
    """Voxels of 0.12."""
    m = Model(50, 34, 30); m.box(0, 0, 0, 50, 30, 30, (150, 96, 60)); m.box(0, 14, 0, 50, 16, 30, (110, 70, 44)); [m.box(x, 0, 0, x + 4, 30, 30, (110, 70, 44)) for x in (8, 38)]; m.box(19, 30, 13, 31, 34, 17, (110, 70, 44)); m.box(21, 30, 12, 29, 32, 18, None); m.box(22, 12, 29, 28, 19, 30, BRASS); m.disc(31, 23, 4, 29, 30, SKY); m.disc(18, 7, 3, 29, 30, RED); return m.bevel()


# ================================================================== on the walls. Voxels of 0.12
def sheet(w, h, paper=PAPER):
    m = Model(w, h, 2); m.box(0, 0, 0, w, h, 1, paper); [m.box(x, y, 1, x + 6, y + 4, 2, (216, 222, 196)) for x, y in ((0, h - 4), (w - 6, h - 4), (0, 0), (w - 6, 0))]; return m


@model
def poster_moon():
    m = Model(76, 104, 2); night = (26, 32, 62); m.box(0, 0, 0, 76, 104, 1, WHITE); m.box(3, 3, 0, 73, 101, 1, night); r = np.random.default_rng(9)
    for i in range(70): x, y = int(r.integers(4, 72)), int(r.integers(20, 100)); m.box(x, y, 0, x + 1, y + 1, 1, WHITE if i % 3 else YELLOW)
    m.paint(np.hypot(m.X - 38, m.Y - 60) < 27, (214, 212, 202))
    for x, y, q in ((28, 70, 6), (48, 52, 8), (36, 44, 4), (52, 74, 4), (24, 54, 4), (42, 80, 3)): m.paint((np.hypot(m.X - x, m.Y - y) < q) & (np.hypot(m.X - 38, m.Y - 60) < 27), (188, 186, 178)); m.paint((np.hypot(m.X - x + 1, m.Y - y - 1) < q - 1.4) & (np.hypot(m.X - 38, m.Y - 60) < 27), (200, 198, 190))
    m.text("ONE DAY", 11, 9, 0, YELLOW, 2, 1); m.box(58, 86, 0, 62, 94, 1, RED); m.box(59, 94, 0, 61, 97, 1, RED); m.box(57, 84, 0, 58, 88, 1, ORANGE); m.box(62, 84, 0, 63, 88, 1, ORANGE); return m


@model
def poster_project():
    """For school. This is where the name of the game comes from."""
    m = sheet(148, 96); ink = (60, 62, 84)
    x = 9
    for i, w in enumerate(("MY", "AVOCADO", "JOURNEY")):
        for ch in w:
            if ch == "O": m.paint((((m.X - x - 3) / 3.7) ** 2 + ((m.Y - 82) / 5.4) ** 2 < 1), LEAF2); m.paint((((m.X - x - 3) / 2.6) ** 2 + ((m.Y - 82) / 4.2) ** 2 < 1), (222, 230, 150)); m.paint(np.hypot(m.X - x - 3, m.Y - 81) < 1.6, (142, 88, 46)); x += 8
            else: m.text(ch, x, 77, 0, [RED, ORANGE, LEAF2, BLUE, (140, 70, 170)][(x // 7) % 5], 2, 1); x += 8
        x += 4
    m.text("BY ME", 9, 68, 0, ink, 1, 1)
    def step(i, n, cx):
        m.paint(np.abs(np.hypot(m.X - cx, m.Y - 56) - 5.4) < .8, RED); m.text(n, int(cx) - 1, 54, 0, RED, 1, 1)
    for i, cx in enumerate((20, 56, 92, 128)): step(i, "1234"[i], cx)
    def pear(cx, cy, s, c): m.paint((((m.X - cx) / (8 * s * (1 - .30 * np.clip((m.Y - cy) / (11 * s), -.6, 1)))) ** 2 + ((m.Y - cy) / (11 * s)) ** 2 < 1), c)
    pear(20, 28, 1.15, LEAF2); pear(20, 28, .98, (222, 230, 150)); m.paint(np.hypot(m.X - 20, m.Y - 25) < 4, (142, 88, 46))
    m.box(47, 12, 0, 65, 13, 1, SKY); [m.box(q, 12, 0, q + 1, 38, 1, SKY) for q in (47, 64)]; m.box(48, 13, 0, 64, 28, 1, (190, 224, 244)); m.paint(np.hypot(m.X - 56, m.Y - 30) < 5, (142, 88, 46)); m.box(44, 31, 0, 51, 32, 1, OAK2); m.box(61, 31, 0, 68, 32, 1, OAK2); [m.box(q, 20, 0, q + 1, 25, 1, WHITE) for q in (54, 57)]
    m.paint(np.abs(np.hypot(m.X - 92, m.Y - 27) - 12) < 1, ink); m.box(92, 27, 0, 93, 36, 1, ink); m.box(92, 27, 0, 99, 28, 1, ink); [m.text("Z", q, y, 0, BLUE, s, 1) for q, y, s in ((104, 38, 1), (108, 42, 1))]
    m.box(126, 10, 0, 131, 30, 1, OAK3); m.paint((np.hypot((m.X - 128.5) / 1.25, m.Y - 35) < 11), LEAF); m.speckle(LEAF, LEAF3, .2); [m.paint(np.hypot(m.X - q, m.Y - y) < 1.8, LEAF2) for q, y in ((122, 33), (134, 36), (128, 41), (128, 29))]
    [m.box(q, 26, 0, q + 6, 27, 1, ink) or m.box(q + 4, 25, 0, q + 5, 28, 1, ink) for q in (36, 72)]; m.box(108, 26, 0, 113, 27, 1, ink); m.box(111, 25, 0, 112, 28, 1, ink); return m


@model
def drawing_hamster():
    m = sheet(50, 40); r = np.random.default_rng(4)
    for k in range(240): a, s = r.uniform(0, 6.3), r.uniform(0, 1) ** .5; x, y = 24 + 15 * s * np.cos(a), 18 + 11 * s * np.sin(a); m.box(int(x), int(y), 0, int(x) + 2, int(y) + 1, 1, (232, 154, 62) if r.random() < .8 else (206, 124, 44))
    m.paint(np.hypot(m.X - 14, m.Y - 15) < 5, (250, 206, 150)); m.paint(np.hypot(m.X - 34, m.Y - 15) < 5, (250, 206, 150)); [m.box(x, 20, 0, x + 2, 23, 1, BLACK) for x in (19, 28)]; m.box(23, 17, 0, 26, 19, 1, PINK2); m.box(23, 12, 0, 26, 15, 1, WHITE); [m.paint(np.hypot(m.X - x, m.Y - 29) < 3, (206, 124, 44)) for x in (15, 34)]; m.text("NOM", 34, 32, 0, RED, 1, 1); m.text("NOM", 36, 26, 0, RED, 1, 1); return m


@model
def pin_board():
    m = Model(120, 64, 4); m.box(0, 0, 0, 120, 64, 3, OAK2); m.box(3, 3, 1, 117, 61, 3, CORK); m.box(3, 3, 2, 117, 61, 3, CORK); m.speckle(CORK, CORK2, .24); m.box(0, 0, 3, 120, 3, 4, OAK2); m.box(0, 61, 3, 120, 64, 4, OAK2); m.box(0, 0, 3, 3, 64, 4, OAK2); m.box(117, 0, 3, 120, 64, 4, OAK2)
    for x, y, w, h, c in ((8, 36, 22, 20, PAPER), (36, 30, 18, 26, (250, 232, 130)), (62, 38, 26, 18, SKY), (94, 32, 18, 24, PAPER), (12, 8, 26, 20, (214, 236, 190)), (48, 6, 20, 18, PINK), (78, 8, 30, 22, PAPER)): m.box(x, y, 3, x + w, y + h, 4, c); m.box(x + w // 2 - 1, y + h - 3, 3, x + w // 2 + 1, y + h - 1, 4, RED)
    m.text("8:00", 11, 46, 3, BLUE, 1, 4) if False else None; [m.box(98, y, 3, 108, y + 1, 4, DARK) for y in (36, 40, 44, 48)]; m.text("MATHS", 40, 46, 3, RED2, 1, 4) if False else None; m.disc(22, 19, 5, 3, 4, LEAF); m.disc(93, 19, 7, 3, 4, YELLOW); m.paint((np.hypot(m.X - 75, m.Y - 46) < 6) & (m.Z > 3), WHITE); return m


@model
def arrow_guac():
    """Somebody has been here, and somebody was in a hurry. Voxels of 0.1."""
    m = Model(38, 26, 1); r = np.random.default_rng(3); n = r.uniform(-.8, .8, (38, 26, 1))
    m.where((np.abs(m.Y - 14 - np.sin(m.X * .3) * .9) < 2.5 + n) & (m.X > 1) & (m.X < 34), GUAC)
    for s in (-1, 1): m.where((np.abs((m.Y - 14) - s * (36 - m.X) * .92) < 2.7 + n) & (m.X > 24) & (m.X < 37), GUAC)
    for x, l in ((8, 7), (17, 10), (27, 6)): m.where((np.abs(m.X - x) < 1.1) & (m.Y > 13 - l) & (m.Y < 14), GUAC)
    m.speckle(GUAC, GUAC2, .30); m.speckle(GUAC, GUAC3, .10); return m
@model
def smear_guac():
    """Five small fingers would be too many. He has none."""
    m = Model(24, 22, 1); r = np.random.default_rng(6); n = r.uniform(-1, 1, (24, 22, 1)); m.where(np.hypot((m.X - 12) / 1.1, m.Y - 13) < 7 + n, GUAC); m.where((np.abs(m.X - 9) < 1.2) & (m.Y < 9) & (m.Y > 2), GUAC); m.where((np.abs(m.X - 15) < 1.0) & (m.Y < 9) & (m.Y > 4), GUAC); m.speckle(GUAC, GUAC2, .32); m.speckle(GUAC, GUAC3, .12); return m


@model
def tooth():
    """It fell out on Monday. Voxels of 0.05."""
    m = Model(14, 16, 12); m.ball(7, 10.5, 6, 6.0, 5.0, 5.0, (252, 250, 240)); m.line((4.4, 9, 6), (3.6, 1.6, 6), 2.2, (246, 240, 224)); m.line((9.6, 9, 6), (10.4, 2.4, 6), 2.2, (246, 240, 224)); m.where((m.Y > 14) & (np.hypot(m.X - 7, m.Z - 6) < 2.4), None); return m


def label(number, done):
    """Paper on a glass, held by two strips of tape. Drawn by somebody who is seven. Voxels of 0.05."""
    m = Model(28, 20, 2); m.box(1, 1, 0, 27, 19, 1, (252, 248, 232)); m.where((m.Y < 2.2 + np.sin(m.X * .9)) & (m.Y > 1), None)
    for x in (0, 22): m.box(x, 14, 0, x + 6, 17, 2, (232, 220, 170))
    if done: m.text(number, 5, 5, 0, (120, 132, 156), 2, 2); [m.line(a, b, 1.25, RED) for a, b in (((6, 4, 1), (22, 15, 1)), ((6, 15, 1), (22, 4, 1)))]  # that did not go well
    else: m.text(number, 4, 5, 0, BLUE, 2, 2); m.where((np.abs(m.X - 18.5) + np.abs(m.Y - 9.6) * .9 < 5.6) & (m.Y < 12) & (m.Z > 1), LEAF); [m.where((np.hypot(m.X - x, m.Y - 11.4) < 3.1) & (m.Z > 1), LEAF) for x in (16.2, 20.8)]
    return m


@model
def glass_label_1(): return label("1", True)
@model
def glass_label_2(): return label("2", True)
@model
def glass_label_3(): return label("3", False)


@model
def cactus_dead():
    """You only have to water it twice a year. Voxels of 0.11."""
    m = Model(24, 30, 24); m.tube(12, 12, 7.0, 0, 9, TERRA, 8.6); m.tube(12, 12, 9.4, 9, 12, TERRA); m.tube(12, 12, 7.6, 10.4, 12.6, (150, 130, 104)); dry, dry2 = (168, 150, 92), (138, 118, 70)
    m.line((12, 11, 12), (12.4, 20, 12), 3.0, dry); m.line((12.4, 20, 12), (15.6, 24.4, 12.6), 2.7, dry); m.line((15.6, 24.4, 12.6), (20.0, 21.6, 13.4), 2.3, dry); m.line((12, 15, 12), (7.2, 16.0, 11), 1.6, dry); m.line((7.2, 16.0, 11), (5.6, 12.6, 10.6), 1.4, dry)
    m.speckle(dry, dry2, .34); m.speckle(dry, (232, 222, 190), .05); return m


if __name__ == "__main__":
    os.makedirs(K.OUT, exist_ok=True)
    for name, f in MODELS.items():
        if not K.ONLY or name in K.ONLY: f().save(name)
