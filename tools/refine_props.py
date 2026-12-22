"""Makes the kitchen furniture twice as fine: every voxel becomes 2 x 2 x 2, and outer edges get
a small bevel.  python refine_props.py ../assets/props ../assets/props/fine
Paint the results in MagicaVoxel if you like, running this again would overwrite them."""
import os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxio import write_vox

SRC = sys.argv[1] if len(sys.argv) > 1 else "../assets/props"
OUT = sys.argv[2] if len(sys.argv) > 2 else "../assets/props/fine"
NAMES = """fridge fridge_door counter_drawers counter_sink counter_oven faucet pantry wall_shelf table chair lamp sideboard plant bin
box_big box_mid box_open paper_bag cat_bed cat_bowl scratcher stool books crate yarn fruit_bowl vase cereal milk mug plates kettle pot
jar_jam jar_pasta jar_coffee jar_pickle can_red can_blue can_green flap flap_frame""".split()
KEEP_EDGES = {"yarn", "plant", "fruit_bowl", "vase", "flap", "flap_frame", "mug"}


def read_vox(path):
    d = open(path, "rb").read()
    i = d.index(b"SIZE") + 12; sx, sy, sz = struct.unpack("<iii", d[i:i + 12])
    i = d.index(b"XYZI") + 12; n = struct.unpack("<i", d[i:i + 4])[0]
    v = np.frombuffer(d[i + 4:i + 4 + n * 4], np.uint8).reshape(-1, 4)
    i = d.index(b"RGBA") + 12; pal = np.frombuffer(d[i:i + 1024], np.uint8).reshape(-1, 4)
    g = np.zeros((sx, sz, sy), np.uint8); g[v[:, 0], v[:, 2], sy - 1 - v[:, 1]] = v[:, 3]
    return g, {k + 1: tuple(int(q) for q in pal[k]) for k in range(255)}


def shifted(s, axis, by):
    out = np.zeros_like(s); a = [slice(None)] * 3; b = [slice(None)] * 3
    if by > 0: a[axis] = slice(0, -by); b[axis] = slice(by, None)
    else: a[axis] = slice(-by, None); b[axis] = slice(0, by)
    out[tuple(a)] = s[tuple(b)]
    return out


def bevel(g):
    """Takes away voxels on outer edges, but only where the object is at least four voxels thick."""
    s = g > 0
    side = {}
    for axis in range(3):
        for way in (1, -1):
            side[axis, way] = s & ~shifted(s, axis, way) & shifted(s, axis, -way) & shifted(s, axis, -2 * way) & shifted(s, axis, -3 * way)
    gone = np.zeros_like(s)
    for a in range(3):
        for b in range(a + 1, 3):
            for wa in (1, -1):
                for wb in (1, -1): gone |= side[a, wa] & side[b, wb]
    gone[:, 0, :] = False  # keep standing on the full foot
    g[gone] = 0
    return g


os.makedirs(OUT, exist_ok=True)
total = 0
for name in NAMES:
    g, pal = read_vox(f"{SRC}/{name}.vox")
    f = g.repeat(2, 0).repeat(2, 1).repeat(2, 2)
    if name not in KEEP_EDGES: f = bevel(f)
    n = write_vox(f"{OUT}/{name}.vox", f, pal); total += n
    print(f"{name:16s} {str(f.shape):18s} {n:7d}")
print("all together", total)
