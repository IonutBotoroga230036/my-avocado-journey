class_name Earth
extends Node3D
## The ground, cut open like a cake, and somebody can dig in it.
##
## It is not a block of voxels like everything else in this game. One only ever sees it from the front,
## so for every place in the picture it is enough to know what is there and how deep it is hollow: a
## picture with a third dimension. That is why it can be more than a hundred units deep, and why a
## spoonful of it costs nothing.
##
## Two pictures say what is where, see tools/build_soil.py. x goes to the right, y goes up, the lawn is
## at 0, and the cut is at z = 0. Everything happens a bit behind it, at z = WALK.

enum { AIR, SOIL, STONE, HOT, ROOT, BONE }

const V := 0.25
const LEFT := -70.0
const LOW := -116.0
const WIDE := 448
const HIGH := 576
const DEEP := 22  ## voxels from the front to the back
const OPEN := 12  ## when it is that deep, he fits in there
const PIECE := 24  ## the world is drawn in squares of so many voxels
const WALK := -2.3  ## where he walks
const LAYER := 1
const STEP := 40  ## the kinds are written that far apart in the picture, so one can see them

static var _box_cache := {}
static var _ramps: Array[ConvexPolygonShape3D] = []

var colors := PackedByteArray()  ## three bytes for every place
var kind := PackedByteArray()
var deep := PackedByteArray()
var look: ShaderMaterial

var _dirty := {}
var _tasks := {}  ## [task, job] by the square they work on
var _meshes := {}
var _solids := {}
var _rng := RandomNumberGenerator.new()


## One square, built on another thread. Everything it needs is copied in.
class Job:
	extends RefCounted
	var key: Vector2i
	var kind: PackedByteArray
	var deep: PackedByteArray
	var mesh := []
	var boxes := PackedInt32Array()
	var ramps := PackedInt32Array()

	func run() -> void:
		mesh = Earth.draw(kind, deep, key)
		boxes = Earth.solid_boxes(kind, deep, key)
		ramps = Earth.solid_ramps(kind, deep, key)


func _init() -> void:
	name = "Earth"


## Reads the pictures and builds everything. Call it once, behind a curtain.
func build() -> void:
	_rng.seed = 5
	var ground := load("res://assets/soil/ground.png") as Texture2D
	var form := load("res://assets/soil/form.png") as Texture2D
	var a := ground.get_image()
	var b := form.get_image()
	for im: Image in [a, b]:
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGB8)
		im.flip_y()
	colors = a.get_data()
	var f := b.get_data()
	kind.resize(WIDE * HIGH)
	deep.resize(WIDE * HIGH)
	for i in WIDE * HIGH:
		kind[i] = f[i * 3] / STEP
		deep[i] = f[i * 3 + 1]
	look = ShaderMaterial.new()
	look.shader = preload("res://shaders/earth.gdshader")
	look.set_shader_parameter("ground", ground)
	look.set_shader_parameter("form", form)
	look.set_shader_parameter("voxel", V)
	_make_ramps()
	await Loading.breath()
	var all := []
	for y in HIGH / PIECE:
		for x in WIDE / PIECE:
			all.append(_job(Vector2i(x, y)))
	await Loading.wait_for_group(WorkerThreadPool.add_group_task(func(i: int) -> void: (all[i] as Job).run(), all.size(), -1, true))
	for j: Job in all:
		_apply(j)
		await Loading.breath()


func _exit_tree() -> void:
	for t: Array in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(t[0])
	_tasks.clear()


func _job(key: Vector2i) -> Job:
	var j := Job.new()
	j.key = key
	j.kind = kind
	j.deep = deep
	return j


# --- where is what? ------------------------------------------------------------------------------------

static func cell(at: Vector2) -> Vector2i:
	return Vector2i(floori((at.x - LEFT) / V), floori((at.y - LOW) / V))


static func place(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * V, LOW + (c.y + 0.5) * V)


static func is_inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < WIDE and c.y < HIGH


func what_is_at(at: Vector2) -> int:
	var c := cell(at)
	return kind[c.x + c.y * WIDE] if is_inside(c) else (AIR if at.y > 0.0 else STONE)


## Does he fit in there?
func is_open(at: Vector2) -> bool:
	var c := cell(at)
	if not is_inside(c):
		return at.y > 0.0
	var i := c.x + c.y * WIDE
	return kind[i] == AIR or deep[i] >= OPEN


## How much of this circle is still full, 0 to 1.
func fullness(at: Vector2, radius: float) -> float:
	var all := 0
	var full := 0
	var r := ceili(radius / V)
	var m := cell(at)
	for y in range(-r, r + 1, 2):
		for x in range(-r, r + 1, 2):
			if x * x + y * y > r * r:
				continue
			all += 1
			var c := m + Vector2i(x, y)
			if is_inside(c) and kind[c.x + c.y * WIDE] != AIR and deep[c.x + c.y * WIDE] < OPEN:
				full += 1
	return float(full) / maxi(all, 1)


## Straight down until there is something to stand on.
func floor_below(at: Vector2, far := 60.0) -> float:
	var y := at.y
	while y > at.y - far:
		if not is_open(Vector2(at.x, y)):
			return ceilf((y - LOW) / V) * V + LOW
		y -= V
	return at.y - far


func color_at(at: Vector2) -> Color:
	var c := cell(at)
	if not is_inside(c):
		return Color8(86, 60, 45)
	var i := (c.x + c.y * WIDE) * 3
	return Color8(colors[i], colors[i + 1], colors[i + 2])


# --- digging, and putting it back ---------------------------------------------------------------------------

## Takes a round bite. Nothing below `above` gets lost, so that one can dig along without sinking in.
## Returns how many voxels that were, and what was in the way: {"soil", "hard", "hot"}.
func dig(at: Vector2, radius: float, above := -INF, most := DEEP) -> Dictionary:
	var out := {"soil": 0, "hard": 0, "hot": 0}
	var r := ceili(radius / V) + 1
	var m := cell(at)
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-1, -1)
	for y in range(maxi(m.y - r, 0), mini(m.y + r, HIGH - 1) + 1):
		if LOW + (y + 0.5) * V < above:
			continue
		for x in range(maxi(m.x - r, 0), mini(m.x + r, WIDE - 1) + 1):
			var i := x + y * WIDE
			var k := kind[i]
			if k == AIR:
				continue
			var q := Vector2(LEFT + (x + 0.5) * V - at.x, LOW + (y + 0.5) * V - at.y).length() / radius
			if q > 1.0:
				continue
			if k != SOIL:
				out["hot" if k == HOT else "hard"] += 1
				continue
			var d := int(minf(DEEP * pow(clampf((1.0 - q + _rng.randf_range(-0.05, 0.05)) / 0.42, 0.0, 1.0), 0.55), most))
			if d > deep[i]:
				out.soil += d - deep[i]
				deep[i] = d
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x, y))
	if hi.x >= 0:
		_touch(lo, hi)
	return out


## Soil comes back: everything in this circle that is not as full as it should be. `to` is how deep it
## may still be afterwards, 1 is as if nobody had ever been there.
func fill(at: Vector2, radius: float, to := 1, by := DEEP) -> int:
	var n := 0
	var r := ceili(radius / V) + 1
	var m := cell(at)
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-1, -1)
	for y in range(maxi(m.y - r, 0), mini(m.y + r, HIGH - 1) + 1):
		for x in range(maxi(m.x - r, 0), mini(m.x + r, WIDE - 1) + 1):
			var i := x + y * WIDE
			if kind[i] == AIR or deep[i] <= to:
				continue
			if Vector2(LEFT + (x + 0.5) * V - at.x, LOW + (y + 0.5) * V - at.y).length() > radius * _rng.randf_range(0.86, 1.0):
				continue
			var d := maxi(deep[i] - by, to)
			n += deep[i] - d
			deep[i] = d
			lo = lo.min(Vector2i(x, y))
			hi = hi.max(Vector2i(x, y))
	if hi.x >= 0:
		_touch(lo, hi)
	return n


func _touch(lo: Vector2i, hi: Vector2i) -> void:
	lo = (lo - Vector2i.ONE).max(Vector2i.ZERO) / PIECE
	hi = (hi + Vector2i.ONE).min(Vector2i(WIDE - 1, HIGH - 1)) / PIECE
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			_dirty[Vector2i(x, y)] = true


## Is somebody still working on it?
func is_busy() -> bool:
	return not _dirty.is_empty() or not _tasks.is_empty()


func _process(_delta: float) -> void:
	for key: Vector2i in _tasks.keys():
		var t: Array = _tasks[key]
		if WorkerThreadPool.is_task_completed(t[0]):
			WorkerThreadPool.wait_for_task_completion(t[0])
			_tasks.erase(key)
			_apply(t[1])
	for key: Vector2i in _dirty.keys():
		if _tasks.has(key):
			continue
		_dirty.erase(key)
		var j := _job(key)
		_tasks[key] = [WorkerThreadPool.add_task(j.run, true), j]


## Right now, whatever it costs. For films, and for the moment before somebody walks in there.
func finish() -> void:
	for t: Array in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(t[0])
		_apply(t[1])
	_tasks.clear()
	for key: Vector2i in _dirty.keys():
		var j := _job(key)
		j.run()
		_apply(j)
	_dirty.clear()


func _apply(j: Job) -> void:
	var mi: MeshInstance3D = _meshes.get(j.key)
	if j.mesh.is_empty():
		if mi:
			mi.mesh = null
	else:
		if mi == null:
			mi = MeshInstance3D.new()
			mi.material_override = look
			mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(mi)
			_meshes[j.key] = mi
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, j.mesh)
		mi.mesh = mesh
	var body: StaticBody3D = _solids.get(j.key)
	if body == null:
		if j.boxes.is_empty():
			return
		body = StaticBody3D.new()
		body.collision_layer = LAYER
		body.collision_mask = 0
		add_child(body)
		_solids[j.key] = body
	var rid := body.get_rid()
	PhysicsServer3D.body_clear_shapes(rid)
	var thick := DEEP * V
	for i in range(0, j.boxes.size(), 4):
		var size := Vector2i(j.boxes[i + 2], j.boxes[i + 3])
		var shape: BoxShape3D = _box_cache.get(size)
		if shape == null:
			shape = BoxShape3D.new()
			shape.size = Vector3(size.x * V, size.y * V, thick)
			shape.margin = 0.01
			_box_cache[size] = shape
		PhysicsServer3D.body_add_shape(rid, shape.get_rid(), Transform3D(Basis.IDENTITY, Vector3(LEFT + (j.boxes[i] + size.x * 0.5) * V, LOW + (j.boxes[i + 1] + size.y * 0.5) * V, -thick * 0.5)))
	for i in range(0, j.ramps.size(), 3):
		PhysicsServer3D.body_add_shape(rid, _ramps[j.ramps[i + 2]].get_rid(), Transform3D(Basis.IDENTITY, Vector3(LEFT + j.ramps[i] * V, LOW + j.ramps[i + 1] * V, 0.0)))


## Every step of one voxel gets a little ramp in its corner, so nobody trips over it.
static func _make_ramps() -> void:
	if not _ramps.is_empty():
		return
	for left in 2:
		var s := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for z: float in [0.0, -DEEP * V]:
			points.append(Vector3(0, 0, z))
			points.append(Vector3(V, 0, z))
			points.append(Vector3(0.0 if left == 1 else V, V, z))
		s.points = points
		s.margin = 0.01
		_ramps.append(s)


# --- on other threads -----------------------------------------------------------------------------------------

static func _how_deep(k: PackedByteArray, d: PackedByteArray, x: int, y: int, other: int) -> int:
	if x < 0 or y < 0 or x >= WIDE or y >= HIGH:
		return other
	var i := x + y * WIDE
	return DEEP + 1 if k[i] == AIR else d[i]


## How dark it is at a corner: every wall around it that is closer to the front takes a bit away.
static func _light(d: int, a: int, b: int, c: int, e: int) -> float:
	var sum := clampf((d - a) * 0.16, 0.0, 1.0) + clampf((d - b) * 0.16, 0.0, 1.0) + clampf((d - c) * 0.16, 0.0, 1.0) + clampf((d - e) * 0.16, 0.0, 1.0)
	return (1.0 - 0.17 * sum) * _shade(d)


static func _shade(d: int) -> float:
	return 1.0 - 0.42 * float(mini(d, DEEP)) / DEEP


static func draw(k: PackedByteArray, dd: PackedByteArray, key: Vector2i) -> Array:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var x0 := key.x * PIECE
	var y0 := key.y * PIECE
	var px := 1.0 / WIDE
	var py := 1.0 / HIGH
	for y in range(y0, y0 + PIECE):
		var run := -1  # a row of voxels that are all lit the same way is one long square
		var run_d := 0
		for x in range(x0, x0 + PIECE + 1):
			var i := x + y * WIDE
			var there := x < x0 + PIECE and k[i] != AIR
			var d := dd[i] if there else -1
			var plain := false
			var l00 := 0.0
			var l10 := 0.0
			var l11 := 0.0
			var l01 := 0.0
			if there:
				var w := _how_deep(k, dd, x - 1, y, d)
				var e := _how_deep(k, dd, x + 1, y, d)
				var s := _how_deep(k, dd, x, y - 1, d)
				var n := _how_deep(k, dd, x, y + 1, d)
				var sw := _how_deep(k, dd, x - 1, y - 1, d)
				var se := _how_deep(k, dd, x + 1, y - 1, d)
				var nw := _how_deep(k, dd, x - 1, y + 1, d)
				var ne := _how_deep(k, dd, x + 1, y + 1, d)
				plain = w >= d and e >= d and s >= d and n >= d and sw >= d and se >= d and nw >= d and ne >= d
				if not plain:
					l00 = _light(d, w, s, sw, d)
					l10 = _light(d, e, s, se, d)
					l11 = _light(d, e, n, ne, d)
					l01 = _light(d, w, n, nw, d)
				# The walls between this one and the next: they belong to whoever sticks out.
				if e != d:
					var mine := e > d
					var a := mini(d, e)
					var b := mini(maxi(d, e), DEEP)
					if b > a:
						var u := (x + (0.5 if mine else 1.5)) * px
						var v := 1.0 - (y + 0.5) * py
						_side(verts, norms, uvs, cols, Vector3((x + 1) * V + LEFT, y * V + LOW, -a * V), Vector3(0, V, 0), Vector3(0, 0, -(b - a) * V), Vector3.RIGHT if mine else Vector3.LEFT, Vector2(u, v), _shade(a) * 0.94, _shade(b) * 0.80)
				if n != d:
					var mine := n > d
					var a := mini(d, n)
					var b := mini(maxi(d, n), DEEP)
					if b > a:
						var u := (x + 0.5) * px
						var v := 1.0 - (y + (0.5 if mine else 1.5)) * py
						_side(verts, norms, uvs, cols, Vector3(x * V + LEFT, (y + 1) * V + LOW, -a * V), Vector3(0, 0, -(b - a) * V), Vector3(V, 0, 0), Vector3.UP if mine else Vector3.DOWN, Vector2(u, v), _shade(a) * (1.04 if mine else 0.84), _shade(b) * (0.94 if mine else 0.70), true)
			if run >= 0 and (not plain or d != run_d):
				_front(verts, norms, uvs, cols, run, x, y, run_d, _shade(run_d), _shade(run_d), _shade(run_d), _shade(run_d))
				run = -1
			if plain and run < 0:
				run = x
				run_d = d
			elif there and not plain:
				_front(verts, norms, uvs, cols, x, x + 1, y, d, l00, l10, l11, l01)
	if verts.is_empty():
		return []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = VoxelMesher.pattern(verts.size() / 4)
	return arrays


static func _front(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, xa: int, xb: int, y: int, d: int, a: float, b: float, c: float, e: float) -> void:
	var z := -d * V
	var l := xa * V + LEFT
	var r := xb * V + LEFT
	var lo := y * V + LOW
	var hi := lo + V
	verts.append(Vector3(l, hi, z))
	verts.append(Vector3(r, hi, z))
	verts.append(Vector3(r, lo, z))
	verts.append(Vector3(l, lo, z))
	for i in 4:
		norms.append(Vector3.BACK)
	var u0 := float(xa) / WIDE
	var u1 := float(xb) / WIDE
	var v0 := 1.0 - float(y) / HIGH
	var v1 := 1.0 - float(y + 1) / HIGH
	uvs.append(Vector2(u0, v1))
	uvs.append(Vector2(u1, v1))
	uvs.append(Vector2(u1, v0))
	uvs.append(Vector2(u0, v0))
	cols.append(Color(e, 0, 0))
	cols.append(Color(c, 0, 0))
	cols.append(Color(b, 0, 0))
	cols.append(Color(a, 0, 0))


## A strip that goes into the picture. `p` and `q` span it, `near` and `far` are how bright it is in front and at the back.
static func _side(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, at: Vector3, p: Vector3, q: Vector3, way: Vector3, uv: Vector2, near: float, far: float, flat := false) -> void:
	var four := [at, at + p, at + p + q, at + q]
	var lit := [near, near, far, far] if not flat else [near, far, far, near]
	var order := [0, 1, 2, 3]
	if (p.cross(q)).dot(way) > 0.0:  # Godot looks at the side where they go around like a clock
		order = [3, 2, 1, 0]
	for i: int in order:
		verts.append(four[i])
		norms.append(way)
		uvs.append(uv)
		cols.append(Color(lit[i], 0, 0))


static func _is_solid(k: PackedByteArray, d: PackedByteArray, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= WIDE or y >= HIGH:
		return false
	var i := x + y * WIDE
	return k[i] != AIR and d[i] < OPEN


## The solid part of a square as a few big boxes: x, y, how wide, how high.
static func solid_boxes(k: PackedByteArray, d: PackedByteArray, key: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x0 := key.x * PIECE
	var y0 := key.y * PIECE
	var left := PackedByteArray()
	left.resize(PIECE * PIECE)
	for y in PIECE:
		for x in PIECE:
			left[x + y * PIECE] = 1 if _is_solid(k, d, x0 + x, y0 + y) else 0
	for y in PIECE:
		for x in PIECE:
			if left[x + y * PIECE] == 0:
				continue
			var w := 1
			while x + w < PIECE and left[x + w + y * PIECE] == 1:
				w += 1
			var h := 1
			while y + h < PIECE:
				var row := (y + h) * PIECE + x
				if left.slice(row, row + w).has(0):
					break
				h += 1
			for b in h:
				for a in w:
					left[x + a + (y + b) * PIECE] = 0
			out.append_array([x0 + x, y0 + y, w, h])
	return out


## Corners where somebody would stub his toe: x, y, and 1 when it goes up to the left.
static func solid_ramps(k: PackedByteArray, d: PackedByteArray, key: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in range(key.y * PIECE, (key.y + 1) * PIECE):
		for x in range(key.x * PIECE, (key.x + 1) * PIECE):
			if _is_solid(k, d, x, y) or not _is_solid(k, d, x, y - 1):
				continue
			var r := _is_solid(k, d, x + 1, y) and not _is_solid(k, d, x + 1, y + 1)
			var l := _is_solid(k, d, x - 1, y) and not _is_solid(k, d, x - 1, y + 1)
			if r and not l:
				out.append_array([x, y, 0])
			elif l and not r:
				out.append_array([x, y, 1])
	return out
