class_name Tub
extends RefCounted
## The inside of a bathtub is a half-pipe. Seen as voxels it has thousands of tiny steps, and a ball
## feels every single one of them. So for the physics it gets a smooth inside.
##
## All numbers are voxels, and the same as in tub() in tools/build_house.py.

const MIDDLE := Vector2(84, 42)
const FLAT := Vector2(26, 18)  ## half of what is level at the bottom
const ROUND := Vector2(50, 16)  ## and how big the curve after that is
const BOTTOM := 12.0
const RIM := 62.0
const OUTSIDE := Vector2(83.6, 41.6)


## Along one side: how far from the middle, and how high.
static func _curve(flat: float, bend: float, steps: int) -> PackedVector2Array:
	var list := PackedVector2Array()
	for i in range(steps, -1, -1):
		var a := PI * 0.5 * i / steps
		list.append(Vector2(-flat - bend * sin(a), bend - bend * cos(a)))
	for i in steps + 1:
		var a := PI * 0.5 * i / steps
		list.append(Vector2(flat + bend * sin(a), bend - bend * cos(a)))
	return list


static func smooth(b: VoxelBody) -> void:
	var long := _curve(FLAT.x, ROUND.x, 18)
	var wide := _curve(FLAT.y, ROUND.y, 8)
	var faces := PackedVector3Array()
	var spot := func(i: int, j: int) -> Vector3:
		return b.origin + Vector3(MIDDLE.x + long[i].x, minf(BOTTOM + long[i].y + wide[j].y, RIM), MIDDLE.y + wide[j].x) * b.voxel
	for i in long.size() - 1:
		for j in wide.size() - 1:
			var p: Array[Vector3] = [spot.call(i, j), spot.call(i + 1, j), spot.call(i + 1, j + 1), spot.call(i, j + 1)]
			faces.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
	var inside := ConcavePolygonShape3D.new()
	inside.set_faces(faces)
	inside.backface_collision = true
	var shapes: Array[Shape3D] = [inside]
	var places: Array[Transform3D] = [Transform3D.IDENTITY]
	var end := FLAT + ROUND
	var thick := OUTSIDE - end
	for s: float in [-1.0, 1.0]:
		for side: Array in [[Vector2(s * (end.x + thick.x * 0.5), 0), Vector2(thick.x, OUTSIDE.y * 2.0)], [Vector2(0, s * (end.y + thick.y * 0.5)), Vector2(end.x * 2.0, thick.y)]]:
			var box := BoxShape3D.new()
			box.size = Vector3(side[1].x, RIM, side[1].y) * b.voxel
			shapes.append(box)
			places.append(Transform3D(Basis.IDENTITY, b.origin + Vector3(MIDDLE.x + side[0].x, RIM * 0.5, MIDDLE.y + side[0].y) * b.voxel))
	b._set_shapes(shapes, places)
