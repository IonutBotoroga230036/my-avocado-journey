"""Converts Ionut's original avocado.blend (2023) into game-ready files.

  python build_hero.py path/to/avocado.blend path/to/assets/hero

Output:
  avocado_rig.glb   limbs, eyes, mouth, skeleton and the original Idle / Walking / Running
  avocado_body.vox  the body as SOLID voxels (skin outside, flesh inside) so it can be chipped
  avocado_seed.vox  the seed, also solid
  hero.json         where the voxel grids sit relative to the skeleton
"""
import bpy, sys, json, collections, os
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voxio import write_vox

src, out = sys.argv[1], sys.argv[2]
bpy.ops.wm.open_mainfile(filepath=src, use_scripts=False)
sc = bpy.context.scene
arm = bpy.data.objects["Armature"]
arm.data.pose_position = "REST"
bpy.context.view_layer.update()


def srgb(c):
    c = np.clip(np.array(c[:3]), 0, 1)
    s = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)
    return tuple(int(round(v * 255)) for v in s)


def base_color(name):
    for n in bpy.data.materials[name].node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            return n.inputs["Base Color"].default_value[:]


def solidify(obj):
    """The mesh is a block-remeshed surface. Rebuild the solid voxel grid behind it."""
    me = obj.data
    e = me.edges[0].vertices
    s = (me.vertices[e[0]].co - me.vertices[e[1]].co).length
    faces = []
    for p in me.polygons:
        n = np.round(np.array(p.normal[:]))
        c = np.array(p.center[:])
        faces.append((c - n * s * 0.5, c + n * s * 0.5, p.material_index, n))
    inside = np.array([f[0] for f in faces])
    lo = inside.min(0)
    idx = np.round((inside - lo) / s).astype(int)
    outv = np.round((np.array([f[1] for f in faces]) - lo) / s).astype(int)
    dims = idx.max(0) + 1
    pad = 1
    surf = np.zeros(dims + 2 * pad, bool)
    surf[tuple((idx + pad).T)] = True
    # Flood the outside; everything not reached and not empty is solid.
    wall = surf
    outside = np.zeros_like(surf)
    stack = [(0, 0, 0)]
    outside[0, 0, 0] = True
    while stack:
        x, y, z = stack.pop()
        for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            a, b, c = x + dx, y + dy, z + dz
            if 0 <= a < surf.shape[0] and 0 <= b < surf.shape[1] and 0 <= c < surf.shape[2] and not outside[a, b, c] and not wall[a, b, c]:
                outside[a, b, c] = True
                stack.append((a, b, c))
    solid = ~outside
    solid = solid[1:-1, 1:-1, 1:-1]
    mats = collections.defaultdict(list)
    for (a, m, n) in zip(idx, [f[2] for f in faces], [f[3] for f in faces]):
        mats[tuple(a)].append((m, tuple(n)))
    return solid, mats, lo, s


body, seed = bpy.data.objects["Body"], bpy.data.objects["Seed"]
info = {}

# --- body -----------------------------------------------------------------
solid, mats, lo, s = solidify(body)
print("body grid", solid.shape, "solid voxels", int(solid.sum()))
SKIN, MARGIN, FLESH = 1, 2, 3
g = np.zeros(solid.shape, np.uint8)
g[solid] = FLESH
skin_surface = np.zeros(solid.shape, bool)
for k, v in mats.items():
    if any(m == 0 for m, _ in v):
        skin_surface[k] = True
# distance (in voxels) from the skin, through the flesh
dist = np.full(solid.shape, 99)
dist[skin_surface] = 0
frontier = list(zip(*np.nonzero(skin_surface)))
while frontier:
    nxt = []
    for x, y, z in frontier:
        d = dist[x, y, z]
        if d >= 3:
            continue
        for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            a, b, c = x + dx, y + dy, z + dz
            if 0 <= a < solid.shape[0] and 0 <= b < solid.shape[1] and 0 <= c < solid.shape[2] and solid[a, b, c] and dist[a, b, c] > d + 1:
                dist[a, b, c] = d + 1
                nxt.append((a, b, c))
    frontier = nxt
g[solid & (dist <= 2)] = MARGIN
g[solid & (dist == 0)] = SKIN
for k, v in mats.items():  # visible faces keep the colours painted on the original
    ms = [m for m, _ in v]
    if 2 in ms:
        g[k] = FLESH
    elif 1 in ms:
        g[k] = MARGIN
pal = {SKIN: srgb(base_color("Skin")), MARGIN: srgb(base_color("InsideMargin")), FLESH: srgb(base_color("Inside"))}
print("body palette", pal)


B2G = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])  # Blender (x, y, z) -> Godot (x, z, -y)


def to_godot(grid, obj):
    """Objects can be turned in quarter steps inside the .blend; bake that into the grid."""
    r = B2G @ np.round(np.array(obj.matrix_world.to_3x3().normalized())).astype(int)
    pts = np.argwhere(grid > 0)
    q = pts @ r.T
    span = np.array(grid.shape) - 1
    ends = np.array([[0, 0, 0], span]) @ r.T
    q = q - ends.min(0)
    res = np.zeros(tuple(np.abs(ends[1] - ends[0]) + 1), np.uint8)
    res[tuple(q.T)] = grid[tuple(pts.T)]
    return res


def placement(obj, lo, s, shape, gshape):
    """Lowest corner of the Godot grid and its voxel size, in the character's own space."""
    mid = Vector([lo[i] - s / 2 + shape[i] * s / 2 for i in range(3)])
    w = B2G @ np.array((obj.matrix_world @ mid)[:])
    vs = s * obj.matrix_world.to_scale().x
    return (w - np.array(gshape) * vs / 2).tolist(), vs


gg = to_godot(g, body)
info["body_origin"], info["body_voxel"] = placement(body, lo, s, solid.shape, gg.shape)
print("body (godot axes)", gg.shape, "voxels written", write_vox(f"{out}/avocado_body.vox", gg, pal))

# --- seed -----------------------------------------------------------------
solid, mats, lo, s = solidify(seed)
g = np.zeros(solid.shape, np.uint8)
c = srgb(base_color("Seed"))
xs, ys, zs = np.nonzero(solid)
rng = np.random.default_rng(3)
swirl = (np.sin(xs * 0.55 + zs * 0.35) + np.sin(zs * 0.5 - ys * 0.4) + rng.normal(0, 0.5, len(xs)))
g[xs, ys, zs] = np.where(swirl > 0.9, 2, np.where(swirl < -1.1, 3, 1))
pal = {1: c, 2: tuple(min(255, int(v * 1.18 + 8)) for v in c), 3: tuple(int(v * 0.8) for v in c)}
gg = to_godot(g, seed)
info["seed_origin"], info["seed_voxel"] = placement(seed, lo, s, solid.shape, gg.shape)
print("seed (godot axes)", gg.shape, "voxels", write_vox(f"{out}/avocado_seed.vox", gg, pal))
info["armature_height"] = arm.matrix_world.translation.z
info["bones"] = {b.name: [round(v, 4) for v in ((arm.matrix_world @ b.head_local).x, (arm.matrix_world @ b.head_local).z, -(arm.matrix_world @ b.head_local).y)] for b in arm.data.bones}
json.dump(info, open(f"{out}/hero.json", "w"), indent=1)
print(json.dumps({k: v for k, v in info.items() if k != "bones"}))

# --- rig ------------------------------------------------------------------
JOINTS = [("Root", None), ("Spine1", 2.427), ("Spine2", 3.033), ("Head", 4.109)]


def height_weights(z, w=0.35):
    out_, prev = {}, 1.0
    vals = [1.0]
    for _, j in JOINTS[1:]:
        t = min(1, max(0, (z - (j - w)) / (2 * w)))
        vals.append(t * t * (3 - 2 * t))
    for i, (n, _) in enumerate(JOINTS):
        nxt = vals[i + 1] if i + 1 < len(vals) else 0.0
        out_[n] = vals[i] - nxt
    return {k: v for k, v in out_.items() if v > 0.001}


for name in ("LeftEye", "RightEye", "Mouth"):  # faces follow the body, not the shoulders
    o = bpy.data.objects[name]
    zs_ = [(o.matrix_world @ v.co).z for v in o.data.vertices]
    ws = height_weights((min(zs_) + max(zs_)) / 2)
    for vg in o.vertex_groups:
        vg.remove(range(len(o.data.vertices)))
    for gname, w in ws.items():
        vg = o.vertex_groups.get(gname) or o.vertex_groups.new(name=gname)
        vg.add(range(len(o.data.vertices)), w, "REPLACE")
    o.shape_key_add(name="Basis")
    # Work in world axes: the mouth is turned on its side inside the .blend.
    to_world, to_local = np.array(o.matrix_world), np.array(o.matrix_world.inverted())
    co = np.array([v.co[:] for v in o.data.vertices]) @ to_world[:3, :3].T + to_world[:3, 3]
    mid = (co.min(0) + co.max(0)) / 2

    def key(kname, scale, shift=(0, 0, 0)):
        k = o.shape_key_add(name=kname)
        for i, v in enumerate(co):
            w = mid + (v - mid) * np.array(scale) + np.array(shift)
            k.data[i].co = Vector((to_local[:3, :3] @ w + to_local[:3, 3]).tolist())

    if "Eye" in name:
        key("blink", (1.12, 1.0, 0.16))
        key("wide", (1.28, 1.1, 1.28))
    else:
        key("frown", (1.0, 1.0, -1.0))
        key("open", (0.75, 1.0, 2.6))

for o in list(bpy.data.objects):
    if o.name not in ("Armature", "LeftArm", "RightArm", "LeftEye", "RightEye", "LeftLeg", "RightLeg", "Mouth"):
        bpy.data.objects.remove(o)
arm.data.pose_position = "POSE"
sc.render.fps = 24
bpy.ops.export_scene.gltf(filepath=f"{out}/avocado_rig.glb", export_format="GLB", export_animations=True,
                          export_animation_mode="ACTIONS", export_def_bones=True, export_force_sampling=True,
                          export_morph=True, export_morph_normal=False, export_skins=True, export_yup=True,
                          export_apply=False, export_optimize_animation_size=True)
print("glb", os.path.getsize(f"{out}/avocado_rig.glb"))
