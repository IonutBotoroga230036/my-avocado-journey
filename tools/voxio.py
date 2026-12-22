"""Tiny MagicaVoxel .vox reader/writer.

Arrays are indexed [x, y, z] in GODOT space (x right, y up, z towards the back,
so -z is "forward"). 0 means empty, 1..255 are palette entries.
"""
import struct
import numpy as np


def write_vox(path, grid, palette):
    """palette: dict {index: (r, g, b)} or {index: (r, g, b, a)}, 0..255."""
    nx, ny, nz = grid.shape
    assert max(nx, ny, nz) <= 256, f"{path}: too big {grid.shape}"
    xs, ys, zs = np.nonzero(grid)
    cols = grid[xs, ys, zs].astype(np.uint8)
    # Godot (x, y, z) -> MagicaVoxel (x, depth, up)
    vox = np.stack([xs.astype(np.uint8), (nz - 1 - zs).astype(np.uint8), ys.astype(np.uint8), cols], axis=1)

    def chunk(cid, content, children=b""):
        return cid + struct.pack("<ii", len(content), len(children)) + content + children

    size = chunk(b"SIZE", struct.pack("<iii", nx, nz, ny))
    xyzi = chunk(b"XYZI", struct.pack("<i", len(vox)) + vox.tobytes())
    pal = bytearray(1024)
    for i in range(1, 256):
        c = palette.get(i, (255, 0, 255))
        a = c[3] if len(c) > 3 else 255
        pal[(i - 1) * 4:(i - 1) * 4 + 4] = bytes([int(c[0]), int(c[1]), int(c[2]), int(a)])
    rgba = chunk(b"RGBA", bytes(pal))
    with open(path, "wb") as f:
        f.write(b"VOX " + struct.pack("<i", 150) + chunk(b"MAIN", b"", size + xyzi + rgba))
    return len(vox)
