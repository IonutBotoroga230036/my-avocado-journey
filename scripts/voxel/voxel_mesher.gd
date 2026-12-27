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
const ROW_IS_U := [false, true, true, false, false, true]  ## which of the two a row of faces follows

const PATTERN_FACES := 32768

static var _models := {}
static var _noise := _make_grain()
static var _pattern := _make_pattern(PATTERN_FACES)
static var _random := _make_random()


## Every voxel is a little lighter or darker than the next. The same sum is done in
## voxel.gdshader, both have to give the same result.
static func _make_grain() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(1024)
	for i in 1024:
		var n := (i * 747796405 + 2891336453) & 0xFFFFFFFF
		n = (((n >> ((n >> 28) + 4)) ^ n) * 277803737) & 0xFFFFFFFF
		n = (n >> 22) ^ n
		a[i] = 0.9 + 0.16 * float(n & 0xFFFF) / 65535.0
	return a


## Every face is drawn as two triangles, always in the same order. So one list fits all.
static func _make_pattern(faces: int) -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(faces * 6)
	for i in faces:
		var k := i * 6
		var n := i * 4
		a[k] = n
		a[k + 1] = n + 1
		a[k + 2] = n + 2
		a[k + 3] = n
		a[k + 4] = n + 2
		a[k + 5] = n + 3
	return a


static func pattern(faces: int) -> PackedInt32Array:
	return _pattern.slice(0, faces * 6) if faces <= PATTERN_FACES else _make_pattern(faces)


## Glues the arrays of several meshes from build() together, so they are drawn in one go.
static func join(parts: Array) -> Array:
	if parts.is_empty():
		return []
	if parts.size() == 1:
		return parts[0]
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	for part: Array in parts:
		verts.append_array(part[Mesh.ARRAY_VERTEX])
	all[Mesh.ARRAY_VERTEX] = verts
	var norms := PackedVector3Array()
	for part: Array in parts:
		norms.append_array(part[Mesh.ARRAY_NORMAL])
	all[Mesh.ARRAY_NORMAL] = norms
	if parts[0][Mesh.ARRAY_COLOR] != null:
		var cols := PackedColorArray()
		for part: Array in parts:
			cols.append_array(part[Mesh.ARRAY_COLOR])
		all[Mesh.ARRAY_COLOR] = cols
	for which: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if parts[0][which] != null:
			var uvs := PackedVector2Array()
			for part: Array in parts:
				uvs.append_array(part[which])
			all[which] = uvs
	all[Mesh.ARRAY_INDEX] = pattern(verts.size() / 4)
	return all


static func _make_random() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var a := PackedFloat32Array()
	a.resize(1024)
	for i in 1024:
		a[i] = rng.randf()
	return a


## A picture of one side of a wall or floor, one pixel per voxel, with the same slight colour
## differences the voxel mesh has. See VoxelJob._one_square().
static func picture(g: VoxelGrid, side: int) -> ImageTexture:
	var dims := Vector3i(g.nx, g.ny, g.nz)
	var n := N[side]
	var u := U[side]
	var v := V[side]
	var wide := dims.x * u.x + dims.y * u.y + dims.z * u.z
	var high := dims.x * v.x + dims.y * v.y + dims.z * v.z
	var base := Vector3i.ZERO
	if n.x + n.y + n.z > 0:
		base = (dims - Vector3i.ONE) * n
	var data := PackedByteArray()
	data.resize(wide * high * 3)
	var step := u.x + u.y * g.sx + u.z * g.sx * g.sy
	var salt := u.x * 73 + u.y * 179 + u.z * 283
	var k := 0
	for y in high:
		var p := base + v * y
		var i := g.index(p.x, p.y, p.z)
		var dice := p.x * 73 + p.y * 179 + p.z * 283
		for x in wide:
			var c := g.palette[g.cells[i]] * _noise[dice & 1023]
			c = c.linear_to_srgb()
			data[k] = mini(int(c.r * 255.0 + 0.5), 255)
			data[k + 1] = mini(int(c.g * 255.0 + 0.5), 255)
			data[k + 2] = mini(int(c.b * 255.0 + 0.5), 255)
			k += 3
			i += step
			dice += salt
	var img := Image.create_from_data(wide, high, false, Image.FORMAT_RGB8, data)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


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


## The same for a file, and only once: whoever asks again gets the same mesh.
static func model(path: String, scale: float, origin := Vector3.INF) -> ArrayMesh:
	var key := [path, scale, origin]
	if not _models.has(key):
		_models[key] = whole_mesh(VoxelGrid.load_vox(path), scale, origin)
	return _models[key]


## Builds surface arrays for the voxels in [from, to). Returns [] when there is nothing to draw.
## `scale` is the voxel size, `origin` where voxel (0, 0, 0) starts.
## `skip` is a bitmask of face directions nobody can ever see, like the outside of a wall.
##
## Neighbouring faces that look the same become one bigger face, first into rows, then rows
## into rectangles. UV counts voxels, so the shader still draws every single cube.
static func build(g_cells: PackedByteArray, dims: Vector3i, pal: PackedColorArray, from: Vector3i, to: Vector3i, scale: float, origin: Vector3, noise_offset: Vector3i, skip := 0) -> Array:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	var faces := Faces.new(pal, from, to, scale, origin, noise_offset)
	# Offsets into the array for each direction, worked out once.
	var step := PackedInt32Array()
	var ring := PackedInt32Array()
	for d in 6:
		var no := N[d].x + N[d].y * sx + N[d].z * sxy
		var uo := U[d].x + U[d].y * sx + U[d].z * sxy
		var vo := V[d].x + V[d].y * sx + V[d].z * sxy
		step.append(no)
		ring.append_array([no - uo, no + uo, no - vo, no + vo, no - uo - vo, no + uo - vo, no - uo + vo, no + uo + vo])
	# Faces looking up, down, forward and back are collected in rows along x...
	var row_key := PackedInt32Array([-1, -1, -1, -1, -1, -1])
	var row_from := PackedInt32Array([0, 0, 0, 0, 0, 0])
	var row_end := PackedInt32Array([0, 0, 0, 0, 0, 0])
	# ...and the ones looking left and right in rows along y, one for every x.
	var wide := (to.x - from.x) * 2
	var tall_key := PackedInt32Array()
	var tall_from := PackedInt32Array()
	var tall_end := PackedInt32Array()
	tall_key.resize(wide)
	tall_from.resize(wide)
	tall_end.resize(wide)
	for z in range(from.z, to.z):
		tall_key.fill(-1)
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
						var key := c | 0xFF00
						if a + b + e + f != 0 or g_cells[i + ring[r + 4]] != 0 or g_cells[i + ring[r + 5]] != 0 or g_cells[i + ring[r + 6]] != 0 or g_cells[i + ring[r + 7]] != 0:
							var a0 := 0 if a + e == 2 else 3 - a - e - (1 if g_cells[i + ring[r + 4]] != 0 else 0)
							var a1 := 0 if b + e == 2 else 3 - b - e - (1 if g_cells[i + ring[r + 5]] != 0 else 0)
							var a2 := 0 if b + f == 2 else 3 - b - f - (1 if g_cells[i + ring[r + 7]] != 0 else 0)
							var a3 := 0 if a + f == 2 else 3 - a - f - (1 if g_cells[i + ring[r + 6]] != 0 else 0)
							key = c | a0 << 8 | a1 << 10 | a2 << 12 | a3 << 14
							if (a0 != a1 or a3 != a2) if ROW_IS_U[d] else (a0 != a3 or a1 != a2):
								faces.add(d, x, y, z, 1, key)  # the shadow changes along the row
								continue
						if d > 1:
							if row_key[d] == key and row_end[d] == x:
								row_end[d] = x + 1
							else:
								if row_key[d] >= 0:
									faces.add(d, row_from[d], y, z, row_end[d] - row_from[d], row_key[d])
								row_key[d] = key
								row_from[d] = x
								row_end[d] = x + 1
						else:
							var s := (x - from.x) * 2 + d
							if tall_key[s] == key and tall_end[s] == y:
								tall_end[s] = y + 1
							else:
								if tall_key[s] >= 0:
									faces.add(d, x, tall_from[s], z, tall_end[s] - tall_from[s], tall_key[s])
								tall_key[s] = key
								tall_from[s] = y
								tall_end[s] = y + 1
				i += 1
			for d in range(2, 6):
				if row_key[d] >= 0:
					faces.add(d, row_from[d], y, z, row_end[d] - row_from[d], row_key[d])
					row_key[d] = -1
		for s in wide:
			if tall_key[s] >= 0:
				faces.add(s & 1, from.x + (s >> 1), tall_from[s], z, tall_end[s] - tall_from[s], tall_key[s])
	return faces.arrays()


## The faces of one mesh. A row that lies right next to an equal one just makes that wider.
class Faces:
	const SPARE := 0.012  ## faces overlap by this part of a voxel, or tiny gaps would sparkle

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var grain := PackedVector2Array()
	var _pal: PackedColorArray
	var _from: Vector3i
	var _scale: float
	var _origin: Vector3
	var _noise_offset: Vector3i
	var _wx: int
	var _wy: int
	var _area: int
	var _corner := PackedVector3Array()
	var _last_key := PackedInt32Array()
	var _last_long := PackedInt32Array()
	var _last_at := PackedInt32Array()
	var _last_face := PackedInt32Array()

	func _init(pal: PackedColorArray, from: Vector3i, to: Vector3i, scale: float, origin: Vector3, noise_offset: Vector3i) -> void:
		_pal = pal
		_from = from
		_scale = scale
		_origin = origin
		_noise_offset = noise_offset
		_wx = to.x - from.x
		_wy = to.y - from.y
		_area = _wx * _wy
		_last_key.resize(_area * 6)
		_last_key.fill(-1)
		_last_long.resize(_area * 6)
		_last_at.resize(_area * 6)
		_last_face.resize(_area * 6)
		for d in 6:
			var base := Vector3(maxi(N[d].x, 0), maxi(N[d].y, 0), maxi(N[d].z, 0))
			var u := Vector3(U[d])
			var v := Vector3(V[d])
			_corner.append_array([(base - (u + v) * SPARE) * scale, (base + (u - v) * SPARE) * scale, (base + (u + v) * SPARE) * scale, (base + (v - u) * SPARE) * scale])

	func add(d: int, x: int, y: int, z: int, long: int, key: int) -> void:
		var a0 := key >> 8 & 3
		var a1 := key >> 10 & 3
		var a2 := key >> 12 & 3
		var a3 := key >> 14 & 3
		var by_u: bool = ROW_IS_U[d]
		var slot := d * _area + (y - _from.y) * _wx + x - _from.x
		var at := z
		if d > 3:
			slot = d * _area + x - _from.x
			at = y + z * 4096
		if _last_key[slot] == key and _last_long[slot] == long and _last_at[slot] == at and ((a0 == a3 and a1 == a2) if by_u else (a0 == a1 and a3 == a2)):
			var q := _last_face[slot]
			_last_at[slot] = at + 1
			if by_u:
				var more := Vector3(V[d]) * _scale
				verts[q + 2] += more
				verts[q + 3] += more
				uvs[q + 2] += Vector2(0, 1)
				uvs[q + 3] += Vector2(0, 1)
			else:
				var more := Vector3(U[d]) * _scale
				verts[q + 1] += more
				verts[q + 2] += more
				uvs[q + 1] += Vector2(1, 0)
				uvs[q + 2] += Vector2(1, 0)
			return
		var n := verts.size()
		_last_key[slot] = key
		_last_long[slot] = long
		_last_at[slot] = at + 1
		_last_face[slot] = n
		var wide := long if by_u else 1
		var high := 1 if by_u else long
		var p := Vector3(x, y, z) * _scale + _origin
		var u := Vector3(U[d]) * (_scale * wide)
		var v := Vector3(V[d]) * (_scale * high)
		var k := d * 4
		# A face with a dark corner looks best when it is folded across the bright ones: then
		# it starts with its second corner.
		var turned: bool = AO[a0] + AO[a2] < AO[a1] + AO[a3]
		if not turned:
			verts.append(p + _corner[k])
		verts.append(p + _corner[k + 1] + u)
		verts.append(p + _corner[k + 2] + u + v)
		verts.append(p + _corner[k + 3] + v)
		if turned:
			verts.append(p + _corner[k])
		var nn := Vector3(N[d])
		norms.append(nn)
		norms.append(nn)
		norms.append(nn)
		norms.append(nn)
		var col := _pal[key & 255]
		if key >> 8 == 255:
			cols.append(col)
			cols.append(col)
			cols.append(col)
			cols.append(col)
		else:
			for a: int in ([a1, a2, a3, a0] if turned else [a0, a1, a2, a3]):
				var dark: float = AO[a]
				cols.append(Color(col.r * dark, col.g * dark, col.b * dark, col.a))
		if not turned:
			uvs.append(Vector2(0, 0))
		uvs.append(Vector2(wide, 0))
		uvs.append(Vector2(wide, high))
		uvs.append(Vector2(0, high))
		if turned:
			uvs.append(Vector2(0, 0))
		var g := Vector2(((x + _noise_offset.x) * 73 + (y + _noise_offset.y) * 179 + (z + _noise_offset.z) * 283) & 1023, d)
		grain.append(g)
		grain.append(g)
		grain.append(g)
		grain.append(g)

	func arrays() -> Array:
		if verts.is_empty():
			return []
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = norms
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_TEX_UV] = uvs
		a[Mesh.ARRAY_TEX_UV2] = grain
		a[Mesh.ARRAY_INDEX] = VoxelMesher.pattern(verts.size() / 4)
		return a


## The same for characters that bend: every face stays on its own.
## `weights` maps a voxel height to [bones, weights].
static func build_skinned(g_cells: PackedByteArray, dims: Vector3i, pal: PackedColorArray, from: Vector3i, to: Vector3i, scale: float, origin: Vector3, noise_offset: Vector3i, weights: Array) -> Array:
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
						if g_cells[i + step[d]] != 0:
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
						# -1 tells voxel.gdshader that the colours are ready to use.
						var dice := Vector2(_random[((x + noise_offset.x) * 73 + (y + noise_offset.y) * 179 + (z + noise_offset.z) * 283) & 1023], -1.0)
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
