@tool
class_name VoxelGrid
extends RefCounted
## A block of voxels. `cells` holds palette numbers, 0 means empty.
##
## The array always has a one-voxel empty border around the model, so looking at
## a neighbour can never run off the edge. That keeps the hot loops simple and fast.
##
## Palette conventions (work in MagicaVoxel too):
##   1..239    normal colours
##   240..247  glow in the dark
##   248..255  cannot be destroyed

const GLOW_FROM := 240
const SOLID_FROM := 248

var nx: int
var ny: int
var nz: int
var sx: int
var sy: int
var sz: int
var cells := PackedByteArray()
## Linear colours, alpha = how much the voxel glows.
var palette := PackedColorArray()
## Keeps colour noise stable when a piece breaks off and gets its own grid.
var noise_offset := Vector3i.ZERO

static var _cache := {}


static func create(size: Vector3i, colors: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.new()
	g._set_size(size)
	g.palette = colors
	return g


func _set_size(size: Vector3i) -> void:
	nx = size.x
	ny = size.y
	nz = size.z
	sx = nx + 2
	sy = ny + 2
	sz = nz + 2
	cells.resize(sx * sy * sz)


func duplicate_grid() -> VoxelGrid:
	var g := VoxelGrid.new()
	g._set_size(Vector3i(nx, ny, nz))
	g.cells = cells.duplicate()
	g.palette = palette
	g.noise_offset = noise_offset
	return g


## A left hand out of a right one.
func mirrored() -> VoxelGrid:
	var g := duplicate_grid()
	for z in nz:
		for y in ny:
			for x in nx:
				g.cells[g.index(nx - 1 - x, y, z)] = cells[index(x, y, z)]
	return g


func index(x: int, y: int, z: int) -> int:
	return (x + 1) + (y + 1) * sx + (z + 1) * sx * sy


func count() -> int:
	return cells.size() - cells.count(0)


func fill_box(from: Vector3i, to: Vector3i, color: int) -> void:
	for z in range(from.z, to.z):
		for y in range(from.y, to.y):
			var i := index(from.x, y, z)
			for x in range(from.x, to.x):
				cells[i] = color
				i += 1


## 256 linear colours from {index: Color}. Glow is set by the palette conventions above.
static func make_palette(colors: Dictionary) -> PackedColorArray:
	var p := PackedColorArray()
	p.resize(256)
	for k: int in colors:
		var c: Color = (colors[k] as Color).srgb_to_linear()
		c.a = 1.0 if k >= GLOW_FROM and k < SOLID_FROM else 0.0
		p[k] = c
	return p


## Loads a MagicaVoxel file. The result is cached, call duplicate_grid() before editing it.
static func load_vox(path: String) -> VoxelGrid:
	if not _cache.has(path):
		_cache[path] = _read(path)
	return _cache[path]


## Loads several files at once, one per processor core.
static func load_many(paths: Array) -> void:
	paths = paths.filter(func(p: String) -> bool: return not _cache.has(p))
	if paths.is_empty():
		return
	var grids := []
	grids.resize(paths.size())
	await Loading.wait_for_group(WorkerThreadPool.add_group_task(func(i: int) -> void:
		grids[i] = _read(paths[i]), paths.size(), -1, true))
	for i in paths.size():
		_cache[paths[i]] = grids[i]


static func _read(path: String) -> VoxelGrid:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open voxel model %s" % path)
		return null
	if f.get_buffer(4).get_string_from_ascii() != "VOX ":
		push_error("%s is not a MagicaVoxel file" % path)
		return null
	f.get_32()  # version
	var size := Vector3i.ZERO
	var xyzi := PackedByteArray()
	var colors := {}
	while f.get_position() < f.get_length():
		var id := f.get_buffer(4).get_string_from_ascii()
		var content := f.get_32()
		f.get_32()  # size of children, they simply follow
		var start := f.get_position()
		match id:
			"SIZE":
				if size == Vector3i.ZERO:
					size = Vector3i(f.get_32(), f.get_32(), f.get_32())
			"XYZI":
				if xyzi.is_empty():
					var n := f.get_32()
					xyzi = f.get_buffer(n * 4)
			"RGBA":
				for i in range(1, 256):
					colors[i] = Color8(f.get_8(), f.get_8(), f.get_8(), f.get_8())
		if id != "MAIN":
			f.seek(start + content)
	var g := VoxelGrid.new()
	# MagicaVoxel is z-up: (x, depth, up) becomes (x, up, -depth).
	g._set_size(Vector3i(size.x, size.z, size.y))
	g.palette = make_palette(colors)
	var depth := size.y
	for i in range(0, xyzi.size(), 4):
		g.cells[g.index(xyzi[i], xyzi[i + 2], depth - 1 - xyzi[i + 1])] = xyzi[i + 3]
	return g
