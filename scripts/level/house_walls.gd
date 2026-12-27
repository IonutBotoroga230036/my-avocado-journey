@tool
class_name HouseWalls
extends RefCounted
## The shell of the house outside the kid's room: landing, stairs and what is below. Chapter 4 plays
## in it, and the last film of chapter 3 ends on this landing, so both build it from the same parts.
##
## Everything is in the coordinates of the kid's room: its door is at x = -39, z = -18.9, and this
## floor is y = 0. The ground floor lies DOWN below. See docs/house_plan.jpg.

const V := 0.15
const HIGH := 187  ## of a room, in voxels
const DOWN := 31.05  ## from one floor to the next
const EAST := -39.45  ## the wall with the door to the kid's room
const WELL := -96.0  ## where the landing ends and the stairs begin
const WEST := -130.8  ## there has to be room for a fight on the stairs
const NORTH := -31.5
const SOUTH := -6.3
const MIDDLE := -18.9
const WINDOW := Rect2i(54, 254, 60, 92)  ## over the stairs: from z, from y (counted from below), size z, size y

const PLANK_A := 1
const PLANK_B := 2
const PLANK_C := 3
const SEAM := 4
const PAPER_A := 5
const PAPER_B := 6
const SPRIG := 7
const SPRIG2 := 8
const TRIM := 9
const TRIM2 := 10
const BRICK := 11
const MORTAR := 12
const RUG := 13
const RUG2 := 14
const RUG3 := 15
const RUG4 := 16
const TILE_A := 17
const TILE_B := 18
const TILE_C := 19
const BAND := 20
const TREAD := 250
const TREAD2 := 251
const RISER := 252
const STEP_RUG := 253
const STEP_RUG2 := 254
const DEEP := 248
const BACKING := 249

## Upstairs it is warm, downstairs it is green, and the bathroom is as blue as the sea.
const LOOKS := {
	"up": {PAPER_A: Color8(240, 212, 176), PAPER_B: Color8(234, 200, 160), SPRIG: Color8(196, 120, 92), SPRIG2: Color8(122, 146, 104)},
	"down": {PAPER_A: Color8(176, 198, 172), PAPER_B: Color8(164, 188, 160), SPRIG: Color8(236, 222, 180), SPRIG2: Color8(98, 134, 104)},
	"bath": {PAPER_A: Color8(158, 208, 206), PAPER_B: Color8(150, 201, 200), SPRIG: Color8(236, 244, 240), SPRIG2: Color8(196, 228, 224), TILE_A: Color8(240, 244, 240), TILE_B: Color8(128, 184, 188), BAND: Color8(222, 132, 92)}}
const COLORS := {
	PLANK_A: Color8(142, 92, 58), PLANK_B: Color8(130, 82, 50), PLANK_C: Color8(152, 102, 66), SEAM: Color8(92, 58, 36),
	TRIM: Color8(246, 241, 230), TRIM2: Color8(216, 208, 192), BRICK: Color8(186, 100, 76), MORTAR: Color8(206, 190, 170),
	RUG: Color8(150, 46, 52), RUG2: Color8(120, 32, 42), RUG3: Color8(232, 196, 128), RUG4: Color8(56, 74, 110),
	TILE_A: Color8(236, 230, 214), TILE_B: Color8(86, 100, 110), TILE_C: Color8(202, 116, 84),
	BAND: Color8(202, 116, 84), TREAD: Color8(146, 96, 60), TREAD2: Color8(126, 80, 48), RISER: Color8(242, 236, 224), STEP_RUG: Color8(150, 46, 52), STEP_RUG2: Color8(232, 196, 128), DEEP: Color8(70, 48, 36), BACKING: Color8(112, 66, 54)}


static func palette(look := "up") -> PackedColorArray:
	var c := COLORS.duplicate()
	c.merge(LOOKS[look], true)
	return VoxelGrid.make_palette(c)


## A wall, as somebody sees it who stands in front of it. `side` is where he stands, see
## VoxelMesher.N. `panels` is how high the white wood goes, `holes` is where the doors are.
static func wall(pal: PackedColorArray, long: int, high: int, side: int, panels := 60, holes: Array[Rect2i] = []) -> VoxelGrid:
	return _thick(pal, _face(long, high, panels), long, high, side, holes)


## The same for a bathroom: tiles up to `tiled`, and paint above.
static func tiled_wall(pal: PackedColorArray, long: int, high: int, side: int, tiled: int, holes: Array[Rect2i] = []) -> VoxelGrid:
	var rows := {}
	var face := PackedByteArray()
	for y in high:
		var v := y % 14
		var key := 0  # paint
		if y > high - 6:
			key = 1
		elif y == tiled:
			key = 2
		elif y < tiled:
			key = 100 + (0 if v == 0 else (1 if y > tiled - 15 else 2)) * 14 + v
		if not rows.has(key):
			var row := PackedByteArray()
			for x in long:
				var u := x % 14
				var c := PAPER_A if x / 5 % 2 == 0 else PAPER_B
				if key == 1:
					c = TRIM
				elif key == 2:
					c = BAND
				elif key >= 100:
					c = TILE_A
					if u == 0 or v == 0:
						c = SPRIG2
					elif key >= 114 and key < 128:  # one row with a pattern
						c = BAND if absi(u - 7) + absi(v - 7) < 5 else TILE_B
				row.append(c)
			rows[key] = row
		face.append_array(rows[key])
	return _thick(pal, face, long, high, side, holes)


## What somebody painted, three voxels thick: the paint, bricks, and something nobody can break.
static func _thick(pal: PackedColorArray, face: PackedByteArray, long: int, high: int, side: int, holes: Array[Rect2i]) -> VoxelGrid:
	var brick := _bricks(long, high)
	var back := PackedByteArray()
	back.resize(long * high)
	back.fill(BACKING)
	for h in holes:
		for y in range(h.position.y, h.end.y):
			for x in range(h.position.x, h.end.x):
				face[y * long + x] = 0
				brick[y * long + x] = 0
				back[y * long + x] = 0
	var layers := [face, brick, back] if side in [1, 5] else [back, brick, face]
	var across := side >= 4  # it runs from west to east
	var g := VoxelGrid.create(Vector3i(long, high, 3) if across else Vector3i(3, high, long), pal)
	if across:
		var cells := PackedByteArray()
		cells.resize(g.sx * g.sy)
		for l: PackedByteArray in layers:
			var empty := PackedByteArray()
			empty.resize(g.sx)
			cells.append_array(empty)
			for y in high:
				cells.append(0)
				cells.append_array(l.slice(y * long, (y + 1) * long))
				cells.append(0)
			cells.append_array(empty)
		cells.resize(g.sx * g.sy * g.sz)
		g.cells = cells
	else:
		for k in 3:
			var l: PackedByteArray = layers[k]
			for z in long:
				var i := g.index(k, 0, z)
				var j := z
				for y in high:
					g.cells[i] = l[j]
					i += g.sx
					j += long
	return g


static func _face(long: int, high: int, panels: int) -> PackedByteArray:
	var paper := PackedByteArray()
	var plain := PackedByteArray()
	var frame := PackedByteArray()  # a row through the upper or lower edge of the panels
	var white := PackedByteArray()
	var gray := PackedByteArray()
	for x in long:
		paper.append(PAPER_A if x / 6 % 2 == 0 else PAPER_B)
		var u := x % 46
		plain.append(TRIM2 if u == 6 or u == 39 else TRIM)
		frame.append(TRIM2 if u >= 6 and u <= 39 else TRIM)
		white.append(TRIM)
		gray.append(TRIM2)
	var face := PackedByteArray()
	for y in high:
		if y < 7 or y > high - 8:
			face.append_array(gray if y == 6 or y == high - 7 or y == high - 4 else white)
		elif y < panels - 4:
			face.append_array(frame if y == 13 or y == panels - 10 else (plain if y > 13 and y < panels - 10 else white))
		elif y < panels:
			face.append_array(gray if y == panels - 4 or y == panels - 1 else white)
		else:
			face.append_array(paper)
	# A little branch, again and again.
	const LEAVES := ["..o..", ".ooo.", "..o..", "g.g.g", ".ggg.", "..g..", "..g.."]
	var column := 0
	for x in range(12, long - 8, 24):
		column += 1
		for y in range(maxi(panels, 7) + 10 + (17 if column % 2 == 0 else 0), high - 20, 34):
			for j in LEAVES.size():
				for i in 5:
					var c := String(LEAVES[j])[i]
					if c != ".":
						face[(y + LEAVES.size() - 1 - j) * long + x + i] = SPRIG if c == "o" else SPRIG2
	return face


static func _bricks(long: int, high: int) -> PackedByteArray:
	var rows: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	for x in long:
		rows[0].append(MORTAR)
		rows[1].append(MORTAR if x % 20 == 0 else BRICK)
		rows[2].append(MORTAR if x % 20 == 10 else BRICK)
	var all := PackedByteArray()
	for y in high:
		all.append_array(rows[0 if y % 8 == 0 else 1 + y / 8 % 2])
	return all


## Long dark boards from east to west.
static func planks(pal: PackedColorArray, nx: int, nz: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 2, nz), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, 1, nz), DEEP)
	for z in nz:
		var i := g.index(0, 1, z)
		var row := z / 13
		var shift := (row * 61) % 113
		for x in nx:
			var plank := (x + shift) / 113
			var c := SEAM
			if z % 13 > 0 and (x + shift) % 113 > 0:
				var kind_of := (row * 5 + plank * 11) % 5
				c = PLANK_A if kind_of < 2 else (PLANK_B if kind_of < 4 else PLANK_C)
				if (x * 3 + z * 41 + plank * 17) % 67 < 3:
					c = PLANK_B if c != PLANK_B else PLANK_A
			g.cells[i] = c
			i += 1
	return g


## Black and white, for people who come in with wet shoes. `one` is the size of a tile in voxels.
static func tiles(pal: PackedColorArray, nx: int, nz: int, one := 20) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 2, nz), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, 1, nz), DEEP)
	for z in nz:
		var i := g.index(0, 1, z)
		for x in nx:
			var c := TRIM2
			var u := x % one
			var v := z % one
			if u > 0 and v > 0:
				c = TILE_A if (x / one + z / one) % 2 == 0 else TILE_B
				if mini(mini(u, one - u), mini(v, one - v)) + mini(mini(u, one - u), mini(v, one - v)) < 0:
					c = TILE_C
			g.cells[i] = c
			i += 1
	return g


## A long red carpet. Every house has one that nobody chose.
static func runner(pal: PackedColorArray, nx: int, nz: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 2, nz), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, 1, nz), RUG2)
	var half := nz / 2
	for z in nz:
		var i := g.index(0, 1, z)
		var edge := mini(z, nz - 1 - z)
		for x in nx:
			var far := mini(edge, mini(x, nx - 1 - x))
			var c := RUG
			if far < 2:
				c = RUG3 if (x + z) % 4 < 2 else RUG2  # fringes
			elif far < 5:
				c = RUG2
			elif far < 7:
				c = RUG3
			elif far < 9:
				c = RUG4
			else:
				var u := absi(x % 44 - 22) + absi(z - half)
				if u == 16 or u == 17:
					c = RUG3
				elif u < 9:
					c = RUG4 if u > 4 else RUG3
				elif (x / 3 + z / 3) % 7 == 0:
					c = RUG2
			g.cells[i] = c
			i += 1
	return g


## One step with a carpet in the middle. `down` is where the next one is: -1 to the west, 1 to the east.
static func step(pal: PackedColorArray, wide: int, down: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(17, 17, wide), pal)
	var front := 0 if down < 0 else 16
	var rug := Vector2i(wide / 2 - 24, wide / 2 + 24)
	for z in wide:
		var on := z >= rug.x and z < rug.y
		var edge := on and (z < rug.x + 3 or z >= rug.y - 3)
		for x in 17:
			g.cells[g.index(x, 16, z)] = (STEP_RUG2 if edge else STEP_RUG) if on else (TREAD2 if (z / 3 + x / 9) % 4 == 0 else TREAD)
			g.cells[g.index(x, 15, z)] = TREAD2
		for y in 15:
			g.cells[g.index(front, y, z)] = (STEP_RUG2 if edge else STEP_RUG) if on else RISER
			if z == 0 or z == wide - 1:
				for x in 17:
					g.cells[g.index(x, y, z)] = RISER
	return g


## Everything around the landing and the stairs: what, seen from where, and where it is. This is
## slow, so it has to be done on several threads. `south` is where that wall has a door.
static func upstairs(south: Array[Rect2i] = []) -> Array:
	var pal := palette("up")
	var long := roundi((EAST - WELL) / V)
	var deep := roundi((SOUTH - NORTH) / V)
	var well := roundi((WELL - WEST) / V)
	var down := roundi(DOWN / V)
	var mid := (EAST + WELL) * 0.5
	var shaft := (WELL + WEST) * 0.5
	return [
		[func() -> VoxelGrid: return planks(pal, long + 3, deep), 2, Vector3(mid + 1.5 * V, -2 * V, MIDDLE)],
		[func() -> VoxelGrid: return wall(pal, long, HIGH, 4), 4, Vector3(mid, 0, NORTH - 1.5 * V)],
		[func() -> VoxelGrid: return wall(pal, long, HIGH, 5, 60, south), 5, Vector3(mid, 0, SOUTH + 1.5 * V)],
		[func() -> VoxelGrid: return wall(pal, deep, HIGH, 1, 60, [Rect2i(47, 0, 74, 158)] as Array[Rect2i]), 1, Vector3(EAST - 1.5 * V, 0, MIDDLE)],
		[func() -> VoxelGrid: return wall(pal, well, HIGH + down, 4, 0), 4, Vector3(shaft, -DOWN, NORTH - 1.5 * V)],
		[func() -> VoxelGrid: return wall(pal, well, HIGH + down, 5, 0), 5, Vector3(shaft, -DOWN, SOUTH + 1.5 * V)],
		[func() -> VoxelGrid: return wall(pal, deep, HIGH + down, 0, 0, [WINDOW] as Array[Rect2i]), 0, Vector3(WEST - 1.5 * V, -DOWN, MIDDLE)],
		[func() -> VoxelGrid: return runner(pal, 340, 66), 2, Vector3(mid + 0.6, -V, MIDDLE)]]
