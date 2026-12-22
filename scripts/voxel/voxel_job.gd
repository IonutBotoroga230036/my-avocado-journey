class_name VoxelJob
extends RefCounted
## One rebuild of a VoxelBody, done on a worker thread so the game never stutters.
## Everything it needs is copied in, everything it finds is stored here.

var min_piece := 16  ## smaller loose bits become debris instead of a falling object

var cells: PackedByteArray
var dims: Vector3i
var palette: PackedColorArray
var voxel: float
var origin: Vector3
var noise_offset: Vector3i
var chunk: int
var dirty: Dictionary
var anchors: PackedInt32Array
var anchored: bool
var check_topple: bool
var split: bool
var want_boxes: bool
var box_limit := 160
var skip_faces := 0
var flat_side := -1  ## for walls and floors: the direction they are seen from

var in_one := false  ## furniture is drawn in one go, a room chunk by chunk
var parts := {}  ## the finished chunks of furniture. Belongs to the body, only the job touches it

var mesh := []  ## all parts together
var meshes := {}
var flat := {}  ## chunks that are still untouched, drawn as a single square
var boxes := PackedInt32Array()
var pieces: Array[Dictionary] = []
var crumbs := PackedInt32Array()


func run() -> void:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	if split:
		for piece in VoxelMesher.loose_pieces(cells, dims, anchors, anchored, check_topple):
			if piece.size() < min_piece:
				crumbs.append_array(piece)
				for i in piece:
					cells[i] = 0
					_mark(i, sx, sxy)
			else:
				pieces.append(_cut_out(piece, sx, sxy))
	if in_one and parts.is_empty():
		for z in ceili(float(dims.z) / chunk):
			for y in ceili(float(dims.y) / chunk):
				for x in ceili(float(dims.x) / chunk):
					dirty[Vector3i(x, y, z)] = true
	for key: Vector3i in dirty:
		var from := key * chunk
		var to := (from + Vector3i.ONE * chunk).min(dims)
		if flat_side >= 0 and _is_untouched(from, to):
			flat[key] = _one_square(from, to)
			continue
		var made := VoxelMesher.build(cells, dims, palette, from, to, voxel, origin, noise_offset, skip_faces)
		if not in_one:
			meshes[key] = made
		elif made.is_empty():
			parts.erase(key)
		else:
			parts[key] = made
	if in_one and not dirty.is_empty():
		mesh = VoxelMesher.join(parts.values())
	if want_boxes:
		boxes = VoxelMesher.boxes(cells, dims, box_limit)


## No hole anywhere in this part of the surface, or right next to it.
func _is_untouched(from: Vector3i, to: Vector3i) -> bool:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	var n := VoxelMesher.N[flat_side]
	var layer := from
	if n.x + n.y + n.z > 0:
		layer = dims - Vector3i.ONE
	var a := (from - Vector3i.ONE).max(Vector3i.ZERO)
	var b := (to + Vector3i.ONE).min(dims)
	if n.x != 0:
		a.x = layer.x
		b.x = layer.x + 1
	elif n.y != 0:
		a.y = layer.y
		b.y = layer.y + 1
	else:
		a.z = layer.z
		b.z = layer.z + 1
	for z in range(a.z, b.z):
		for y in range(a.y, b.y):
			var i := 1 + (y + 1) * sx + (z + 1) * sxy
			if cells.slice(i + a.x, i + b.x).has(0):
				return false
	return true


## The whole chunk as one square. UV counts voxels, the colours come from a picture.
func _one_square(from: Vector3i, to: Vector3i) -> Array:
	var n := VoxelMesher.N[flat_side]
	var u := Vector3(VoxelMesher.U[flat_side])
	var v := Vector3(VoxelMesher.V[flat_side])
	var low := Vector3(from)
	var size := Vector3(to - from)
	var face := low
	if n.x + n.y + n.z > 0:
		face += size * Vector3(n)
	var wide := size.dot(u)
	var high := size.dot(v)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var norms := PackedVector3Array()
	for corner: Vector2 in [Vector2(0, 0), Vector2(wide, 0), Vector2(wide, high), Vector2(0, high)]:
		verts.append((face + u * corner.x + v * corner.y) * voxel + origin)
		uvs.append(Vector2(low.dot(u) + corner.x, low.dot(v) + corner.y))
		norms.append(Vector3(n))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return arrays


func _mark(i: int, sx: int, sxy: int) -> void:
	var z := i / sxy - 1
	var y := (i % sxy) / sx - 1
	var x := i % sx - 1
	dirty[Vector3i(x, y, z) / chunk] = true


func _cut_out(piece: PackedInt32Array, sx: int, sxy: int) -> Dictionary:
	var lo := dims
	var hi := Vector3i.ZERO
	var at: Array[Vector3i] = []
	at.resize(piece.size())
	for k in piece.size():
		var i := piece[k]
		var p := Vector3i(i % sx - 1, (i % sxy) / sx - 1, i / sxy - 1)
		at[k] = p
		lo = lo.min(p)
		hi = hi.max(p)
	var g := VoxelGrid.create(hi - lo + Vector3i.ONE, palette)
	g.noise_offset = noise_offset + lo
	for k in piece.size():
		var p := at[k] - lo
		g.cells[(p.x + 1) + (p.y + 1) * g.sx + (p.z + 1) * g.sx * g.sy] = cells[piece[k]]
		cells[piece[k]] = 0
		dirty[at[k] / chunk] = true
	var d := Vector3i(g.nx, g.ny, g.nz)
	# The piece is drawn around its own centre so it tumbles naturally.
	var piece_origin := Vector3(d) * voxel * -0.5
	return {
		"grid": g, "offset": lo, "count": piece.size(), "origin": piece_origin, "indices": piece,
		"mesh": VoxelMesher.build(g.cells, d, palette, Vector3i.ZERO, d, voxel, piece_origin, g.noise_offset),
		"boxes": VoxelMesher.boxes(g.cells, d, 24),
	}

