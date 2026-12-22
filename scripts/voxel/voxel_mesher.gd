@tool
class_name VoxelMesher
extends RefCounted
## Turns voxels into meshes and collision boxes. Pure functions on plain data,
## so they are safe to run on worker threads.

const CHUNK := 16

# For every face direction: normal, and the two directions that span the face.
const N: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const U: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), Vector3i(1, 0, 0)]
const V: Array[Vector3i] = [Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0)]
const AO := [0.42, 0.62, 0.8, 1.0]

static var _noise := _make_noise(7, 0.9, 1.06)
static var _random := _make_noise(8, 0.0, 1.0)


static func _make_noise(noise_seed: int, low: float, high: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var a := PackedFloat32Array()
	a.resize(1024)
	for i in 1024:
		a[i] = rng.randf_range(low, high)
	return a


## Ready-made mesh for something that never breaks (cat parts, pickups, the thrown seed).
## `origin` is where voxel (0, 0, 0) starts; leave it out to centre the model.
static func whole_mesh(grid: VoxelGrid, scale: float, origin := Vector3.INF, pal := PackedColorArray()) -> ArrayMesh:
	var dims := Vector3i(grid.nx, grid.ny, grid.nz)
	if origin == Vector3.INF:
		origin = Vector3(dims) * scale * -0.5
	var arrays := build(grid.cells, dims, grid.palette if pal.is_empty() else pal, Vector3i.ZERO, dims, scale, origin, Vector3i.ZERO)
	var mesh := ArrayMesh.new()
	if not arrays.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Builds surface arrays for the voxels in [from, to). Returns [] when there is nothing to draw.
## `scale` is the voxel size, `origin` where voxel (0, 0, 0) starts.
## `weights` (optional) maps a voxel height to [bones, weights] for skinned characters.
## `skip` is a bitmask of face directions nobody can ever see, like the outside of a wall.
static func build(g_cells: PackedByteArray, dims: Vector3i, pal: PackedColorArray, from: Vector3i, to: Vector3i, scale: float, origin: Vector3, noise_offset: Vector3i, weights: Array = [], skip := 0) -> Array:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idxs := PackedInt32Array()
	var bones := PackedInt32Array()
	var bweights := PackedFloat32Array()
	var skinned := not weights.is_empty()

	# Offsets into the array for each direction, worked out once.
	var step := PackedInt32Array()
	var ring := PackedInt32Array()
	var corner := PackedVector3Array()
	var normal := PackedVector3Array()
	for d in 6:
		var n := N[d]
		var u := U[d]
		var v := V[d]
		var no := n.x + n.y * sx + n.z * sxy
		var uo := u.x + u.y * sx + u.z * sxy
		var vo := v.x + v.y * sx + v.z * sxy
		step.append(no)
		ring.append_array([no - uo, no + uo, no - vo, no + vo, no - uo - vo, no + uo - vo, no - uo + vo, no + uo + vo])
		var base := Vector3(maxi(n.x, 0), maxi(n.y, 0), maxi(n.z, 0))
		corner.append_array([base * scale, (base + Vector3(u)) * scale, (base + Vector3(u) + Vector3(v)) * scale, (base + Vector3(v)) * scale])
		normal.append(Vector3(n))

	var ao0 := 1.0
	var ao1 := 1.0
	var ao2 := 1.0
	var ao3 := 1.0
	var vi := 0
	for z in range(from.z, to.z):
		for y in range(from.y, to.y):
			var i := (from.x + 1) + (y + 1) * sx + (z + 1) * sxy
			for x in range(from.x, to.x):
				var c := g_cells[i]
				if c != 0:
					for d in 6:
						if g_cells[i + step[d]] != 0 or skip & (1 << d):
							continue
						# Soft contact shadows in the corners (ambient occlusion).
						var r := d * 8
						var a := 1 if g_cells[i + ring[r]] != 0 else 0
						var b := 1 if g_cells[i + ring[r + 1]] != 0 else 0
						var e := 1 if g_cells[i + ring[r + 2]] != 0 else 0
						var f := 1 if g_cells[i + ring[r + 3]] != 0 else 0
						var flip := false
						if a + b + e + f == 0 and g_cells[i + ring[r + 4]] == 0 and g_cells[i + ring[r + 5]] == 0 and g_cells[i + ring[r + 6]] == 0 and g_cells[i + ring[r + 7]] == 0:
							ao0 = 1.0
							ao1 = 1.0
							ao2 = 1.0
							ao3 = 1.0
						else:
							ao0 = AO[0] if a + e == 2 else AO[3 - a - e - (1 if g_cells[i + ring[r + 4]] != 0 else 0)]
							ao1 = AO[0] if b + e == 2 else AO[3 - b - e - (1 if g_cells[i + ring[r + 5]] != 0 else 0)]
							ao2 = AO[0] if b + f == 2 else AO[3 - b - f - (1 if g_cells[i + ring[r + 7]] != 0 else 0)]
							ao3 = AO[0] if a + f == 2 else AO[3 - a - f - (1 if g_cells[i + ring[r + 6]] != 0 else 0)]
							flip = ao0 + ao2 < ao1 + ao3
						var p := Vector3(x, y, z) * scale + origin
						var q := d * 4
						verts.append(p + corner[q])
						verts.append(p + corner[q + 1])
						verts.append(p + corner[q + 2])
						verts.append(p + corner[q + 3])
						var nn := normal[d]
						norms.append(nn)
						norms.append(nn)
						norms.append(nn)
						norms.append(nn)
						var col := pal[c]
						var tint := _noise[((x + noise_offset.x) * 73 + (y + noise_offset.y) * 179 + (z + noise_offset.z) * 283) & 1023]
						var cr := col.r * tint
						var cg := col.g * tint
						var cb := col.b * tint
						cols.append(Color(cr * ao0, cg * ao0, cb * ao0, col.a))
						cols.append(Color(cr * ao1, cg * ao1, cb * ao1, col.a))
						cols.append(Color(cr * ao2, cg * ao2, cb * ao2, col.a))
						cols.append(Color(cr * ao3, cg * ao3, cb * ao3, col.a))
						uvs.append(Vector2(0, 0))
						uvs.append(Vector2(1, 0))
						uvs.append(Vector2(1, 1))
						uvs.append(Vector2(0, 1))
						if flip:
							idxs.append(vi + 1)
							idxs.append(vi + 2)
							idxs.append(vi + 3)
							idxs.append(vi + 1)
							idxs.append(vi + 3)
							idxs.append(vi)
						else:
							idxs.append(vi)
							idxs.append(vi + 1)
							idxs.append(vi + 2)
							idxs.append(vi)
							idxs.append(vi + 2)
							idxs.append(vi + 3)
						vi += 4
						if skinned:
							var dice := Vector2(_random[((x + noise_offset.x) * 73 + (y + noise_offset.y) * 179 + (z + noise_offset.z) * 283) & 1023], 0.0)
							for k in 4:
								uv2s.append(dice)
								var h: Array = weights[y + (1 if corner[q + k].y > 0.0 else 0)]
								bones.append_array(h[0])
								bweights.append_array(h[1])
				i += 1
	if vi == 0:
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs
	if skinned:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = bweights
	return arrays


## Covers the filled voxels with as few boxes as it reasonably can.
## Returns [x, y, z, w, h, d, ...] in voxels, biggest first when `limit` is hit.
static func boxes(g_cells: PackedByteArray, dims: Vector3i, limit: int) -> PackedInt32Array:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	var left := g_cells.duplicate()
	var out := PackedInt32Array()
	for y in dims.y:
		for z in dims.z:
			var i := 1 + (y + 1) * sx + (z + 1) * sxy
			var x := 0
			while x < dims.x:
				if left[i + x] == 0:
					x += 1
					continue
				var w := 1
				while left[i + x + w] != 0:
					w += 1
				var d := 1
				var grow := true
				while grow and z + d < dims.z:
					var j := i + x + d * sxy
					for k in w:
						if left[j + k] == 0:
							grow = false
							break
					if grow:
						d += 1
				var h := 1
				grow = true
				while grow and y + h < dims.y:
					for dz in d:
						var j := i + x + dz * sxy + h * sx
						for k in w:
							if left[j + k] == 0:
								grow = false
								break
						if not grow:
							break
					if grow:
						h += 1
				for dy in h:
					for dz in d:
						var j := i + x + dz * sxy + dy * sx
						for k in w:
							left[j + k] = 0
				out.append_array([x, y, z, w, h, d])
				x += w
	if out.size() / 6 > limit:
		var order := range(out.size() / 6)
		order.sort_custom(func(p: int, q: int) -> bool:
			return out[p * 6 + 3] * out[p * 6 + 4] * out[p * 6 + 5] > out[q * 6 + 3] * out[q * 6 + 4] * out[q * 6 + 5])
		var best := PackedInt32Array()
		for k in limit:
			best.append_array(out.slice(order[k] * 6, order[k] * 6 + 6))
		return best
	return out


## Finds every connected group of voxels that should fall:
## groups that touch no anchor, and (with `check_balance`) groups whose centre of mass
## is no longer above the part that still stands on the floor.
## Without anchors the biggest group counts as the object itself and stays.
static func loose_pieces(g_cells: PackedByteArray, dims: Vector3i, anchors: PackedInt32Array, anchored: bool, check_balance := false) -> Array[PackedInt32Array]:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	var seen := PackedByteArray()
	seen.resize(g_cells.size())
	var pieces: Array[PackedInt32Array] = []
	if anchored:
		var is_anchor := PackedByteArray()
		is_anchor.resize(g_cells.size())
		for a in anchors:
			is_anchor[a] = 1
		for a in anchors:
			if g_cells[a] != 0 and seen[a] == 0:
				seen[a] = 1
				var group := _flood(g_cells, seen, PackedInt32Array([a]), sx, sxy)
				if check_balance and _is_top_heavy(group, is_anchor, sx, sxy):
					pieces.append(group)
	var i := g_cells.size() - 1
	while i >= 0:
		if g_cells[i] != 0 and seen[i] == 0:
			seen[i] = 1
			pieces.append(_flood(g_cells, seen, PackedInt32Array([i]), sx, sxy))
		i -= 1
	if not anchored and not pieces.is_empty():
		var big := 0
		for k in pieces.size():
			if pieces[k].size() > pieces[big].size():
				big = k
		pieces.remove_at(big)
	return pieces


static func _is_top_heavy(group: PackedInt32Array, is_anchor: PackedByteArray, sx: int, sxy: int) -> bool:
	var lo := Vector2(INF, INF)
	var hi := -lo
	var sum := Vector2.ZERO
	for i in group:
		var p := Vector2(i % sx, i / sxy)
		sum += p
		if is_anchor[i] == 1:
			lo = lo.min(p)
			hi = hi.max(p)
	sum /= group.size()
	return sum.x < lo.x - 0.5 or sum.x > hi.x + 0.5 or sum.y < lo.y - 0.5 or sum.y > hi.y + 0.5


static func _flood(g_cells: PackedByteArray, seen: PackedByteArray, stack: PackedInt32Array, sx: int, sxy: int) -> PackedInt32Array:
	# `stack` doubles as the result: everything ever pushed belongs to the group.
	var head := 0
	while head < stack.size():
		var i := stack[head]
		head += 1
		var j := i + 1
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
		j = i - 1
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
		j = i + sx
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
		j = i - sx
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
		j = i + sxy
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
		j = i - sxy
		if g_cells[j] != 0 and seen[j] == 0:
			seen[j] = 1
			stack.append(j)
	return stack
