class_name VoxelJob
extends RefCounted
## One rebuild of a VoxelBody, done on a worker thread so the game never stutters.
## Everything it needs is copied in, everything it finds is stored here.

const MIN_PIECE := 16  ## smaller loose bits become debris instead of a falling object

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

var meshes := {}
var boxes := PackedInt32Array()
var pieces: Array[Dictionary] = []
var crumbs := PackedInt32Array()


func run() -> void:
	var sx := dims.x + 2
	var sxy := sx * (dims.y + 2)
	if split:
		for piece in VoxelMesher.loose_pieces(cells, dims, anchors, anchored, check_topple):
			if piece.size() < MIN_PIECE:
				crumbs.append_array(piece)
				for i in piece:
					cells[i] = 0
					_mark(i, sx, sxy)
			else:
				pieces.append(_cut_out(piece, sx, sxy))
	for key: Vector3i in dirty:
		var from := key * chunk
		var to := (from + Vector3i.ONE * chunk).min(dims)
		meshes[key] = VoxelMesher.build(cells, dims, palette, from, to, voxel, origin, noise_offset, [], skip_faces)
	if want_boxes:
		boxes = VoxelMesher.boxes(cells, dims, box_limit)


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

