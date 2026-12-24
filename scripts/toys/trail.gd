class_name Trail
extends Node3D
## What falls off a dirty ball. One bath in powder lasts for a while, and somebody in this house can
## not leave a single bit of it where it is.

const STEP := 0.55  ## between two dots of the trail
const MOST := 460
const PER_STEP := 9  ## crumbs
const FAR := 9.0
const NOWHERE := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -90, 0))

var lasts := 52.0  ## how far one bath goes
var dirt := 0.0  ## 0..1 how much still sticks to the ball
var color := Color.WHITE
var patches: Array[DirtPatch] = []
var may_lie := Callable()  ## only where somebody can clean it up
var points: Array[Vector3] = []
var strokes: PackedInt32Array = []  ## which points belong together

var _stroke := 0
var _last := Vector3.INF
var _crumbs: MultiMesh
var _lying := {}  ## crumbs on the floor: number, and where
var _next := 0  ## the oldest crumbs make room for new ones
var _first := 0  ## number of the first point that still exists


func _ready() -> void:
	_crumbs = MultiMesh.new()
	_crumbs.transform_format = MultiMesh.TRANSFORM_3D
	_crumbs.use_colors = true
	var bit := BoxMesh.new()
	bit.size = Vector3(0.15, 0.05, 0.15)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	bit.material = mat
	_crumbs.mesh = bit
	_crumbs.instance_count = MOST * PER_STEP
	for i in _crumbs.instance_count:
		_crumbs.set_instance_transform(i, NOWHERE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _crumbs
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 120, 400))
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)


## Every tick, wherever the ball is. True while it is picking something up.
func feed(at: Vector3, on_floor: bool) -> bool:
	for p in patches:
		if is_instance_valid(p) and p.covers(at):
			var fresh := dirt < 0.95
			dirt = 1.0
			color = p.color
			_last = at
			if fresh:
				_stroke += 1
			return true
	if dirt <= 0.0:
		return false
	var flat := Vector2(at.x - _last.x, at.z - _last.z).length() if _last != Vector3.INF else 99.0
	if flat < STEP:
		return false
	dirt = maxf(dirt - minf(flat, 2.0) / lasts, 0.0)
	if on_floor and (not may_lie.is_valid() or may_lie.call(at)):
		if flat > 3.0:
			_stroke += 1
		_drop(at, _last if flat < 3.0 else at)
	_last = at
	return false


func _drop(at: Vector3, before: Vector3) -> void:
	points.append(at)
	strokes.append(_stroke)
	if points.size() > MOST:
		points.pop_front()
		strokes.remove_at(0)
		_first += 1
	var way := (at - before) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.RIGHT
	var side := way.cross(Vector3.UP)
	for i in PER_STEP:
		var off := side * randfn(0.0, 0.42) + way * randf_range(-0.5, 0.5) * STEP
		var big := randf_range(0.55, 1.35) * (0.6 + 0.4 * dirt)
		var shown := randf() < 0.45 + 0.55 * dirt
		if not shown:
			continue
		var spot := Vector3(at.x, at.y + 0.03, at.z) + off
		_crumbs.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * big), spot))
		_lying[_next] = spot
		_crumbs.set_instance_color(_next, color.darkened(randf_range(0.0, 0.16)))
		_next = (_next + 1) % _crumbs.instance_count


## The number of the closest point, or -1. The number stays the same while the trail gets longer.
func nearest(at: Vector3, reach := FAR) -> int:
	var best := -1
	var gap := reach * reach
	for i in points.size():
		var p := points[i]
		if absf(p.y - at.y) > 2.5:
			continue
		var d := Vector2(p.x - at.x, p.z - at.z).length_squared()
		if d < gap:
			gap = d
			best = i
	return best + _first if best >= 0 else -1


func has_point(n: int) -> bool:
	return n >= _first and n < _first + points.size()


func point(n: int) -> Vector3:
	return points[n - _first]


## The next one on the same trail, or -1 at its end.
func after(n: int) -> int:
	return n + 1 if has_point(n) and has_point(n + 1) and strokes[n + 1 - _first] == strokes[n - _first] else -1


## How much of it is still ahead of this one.
func left_after(n: int) -> int:
	var k := 0
	while after(n + k) >= 0:
		k += 1
	return k


## The floor is clean again.
func eat(at: Vector3, reach: float) -> void:
	var far := reach * reach
	for i in _lying.keys():
		var p: Vector3 = _lying[i]
		var x := p.x - at.x
		var z := p.z - at.z
		if x * x + z * z < far and absf(p.y - at.y) < 2.5:
			_crumbs.set_instance_transform(i, NOWHERE)
			_lying.erase(i)


## Forgets everything up to this point: he has been there.
func forget_until(n: int) -> void:
	while _first <= n and not points.is_empty():
		points.pop_front()
		strokes.remove_at(0)
		_first += 1


## The crumbs stay, but nobody follows them any more.
func wipe_points() -> void:
	_first += points.size()
	points.clear()
	strokes.clear()
	_stroke += 1


func wipe() -> void:
	points.clear()
	strokes.clear()
	_first = 0
	dirt = 0.0
	_last = Vector3.INF
	_lying.clear()
	for i in _crumbs.instance_count:
		_crumbs.set_instance_transform(i, NOWHERE)
