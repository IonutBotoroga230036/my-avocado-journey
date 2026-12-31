class_name Ants
extends Node3D
## A road of ants. They follow each other, they carry things that are much bigger than they are, and
## they eat what somebody has smeared on their way, together with whatever it sticks to.
##
## They never say anything. They never forget anything, either.

signal arrived  ## the first one is at the end of the road

const V := 0.042
const GAP := 0.62  ## between two of them

var many := 44
var fast := 2.6
var round_and_round := true  ## the last one is followed by the first one
var head := 0.0  ## how far the first one has come
var stop_at := INF  ## and here is where they have to wait
var crumbs := 0  ## every so many-th one carries something. 0: nobody
var crumbs_from := -1.0  ## but only from here on

var _way := PackedVector3Array()
var _up := PackedVector3Array()
var _far := PackedFloat32Array()  ## how far it is to every corner
var _mm: MultiMesh
var _food: MultiMesh
var _swarm := Vector3.INF  ## they are all over this thing
var _swarm_size := Vector3.ONE
var _swarm_up := Vector3.UP
var _time := 0.0
var _there := false
var _load: Node3D  ## what they carry together
var _load_at := 0.0  ## how far behind the first one


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	top_level = true
	_mm = _make("res://assets/props/garden/ant.vox", V, many)
	_food = _make("res://assets/props/garden/crumb.vox", 0.05, many)


func _make(model: String, size: float, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = VoxelMesher.model(model, size)
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = VoxelBody.PROP_MATERIAL
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(200, 100, 200))
	add_child(node)
	return mm


## Sends them down a road. Every corner has a direction in which their heads look up: they walk up walls, too.
func march(way: Array, up: Array = [], from := 0.0) -> void:
	_way = PackedVector3Array(way)
	_up.clear()
	_far = PackedFloat32Array([0.0])
	for i in way.size():
		_up.append(up[i] if i < up.size() else Vector3.UP)
		if i > 0:
			_far.append(_far[i - 1] + _way[i].distance_to(_way[i - 1]))
	head = from
	_swarm = Vector3.INF
	_there = false


func length() -> float:
	return _far[-1] if not _far.is_empty() else 0.0


## All over it. `size` is how big the thing is that they are eating.
func swarm(at: Vector3, size: Vector3, up := Vector3.UP) -> void:
	_swarm = at
	_swarm_size = size
	_swarm_up = up


## Something that is a hundred times as heavy as one of them.
func carry(what: Node3D, behind := 2.0) -> void:
	_load = what
	_load_at = behind


func put_down() -> void:
	_load = null


## A place on the road, and which way is ahead and up from there.
func place_at(s: float) -> Transform3D:
	if _way.size() < 2:
		return Transform3D(Basis.IDENTITY, Vector3(0, -500, 0))
	s = clampf(s, 0.0, length())
	var i := 1
	while i < _far.size() - 1 and _far[i] < s:
		i += 1
	var k := (s - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.001)
	var ahead := (_way[i] - _way[i - 1]).normalized()
	var up := _up[i - 1].lerp(_up[i], k).normalized()
	if absf(up.dot(ahead)) > 0.98:
		up = Vector3.UP if absf(ahead.y) < 0.9 else Vector3.LEFT
	return Transform3D(Basis.looking_at(-ahead, up), _way[i - 1].lerp(_way[i], k))


func _process(delta: float) -> void:
	if _way.is_empty():
		return
	_time += delta
	head = minf(head + fast * delta, stop_at)
	if not _there and head >= length():
		_there = true
		arrived.emit()
	var whole := many * GAP
	for i in many:
		var s := head - i * GAP
		if round_and_round and s > length():
			s = fmod(s, maxf(whole, length()))
		var wild := 0.13 * sin(_time * 2.3 + i * 1.9) + 0.07 * sin(_time * 5.1 + i * 4.0)
		var t: Transform3D
		var hidden := s < 0.0 or (not round_and_round and s > length() + 0.01)
		if _swarm != Vector3.INF and s >= length() - 0.4:
			var a := i * 2.4 + _time * (0.5 + 0.3 * sin(i * 3.0))
			var r := sqrt(fmod(i * 0.618, 1.0)) * (0.8 + 0.2 * sin(_time * 1.3 + i))
			var x := _swarm_up.cross(Vector3.FORWARD if absf(_swarm_up.y) > 0.9 else Vector3.UP).normalized()
			var y := _swarm_up.cross(x)
			var p := _swarm + x * cos(a) * r * _swarm_size.x + y * sin(a) * r * _swarm_size.y + _swarm_up * _swarm_size.z
			t = Transform3D(Basis.looking_at(x * sin(a) - y * cos(a), _swarm_up), p)
			hidden = false
		else:
			t = place_at(s)
			t.origin += t.basis.x * wild + t.basis.y * 0.03 * absf(sin(_time * 19.0 + i))
			t.basis = t.basis * Basis(Vector3.UP, 0.5 * cos(_time * 2.3 + i * 1.9) * 0.4)
			if stop_at < INF and head >= stop_at - 0.01:  # nobody can go on, and nobody can stand still
				t.basis = t.basis * Basis(Vector3.UP, 0.7 * sin(_time * 3.0 + i * 2.0))
		_mm.set_instance_transform(i, t if not hidden else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
		var loaded := crumbs > 0 and i % crumbs == 1 and not hidden and s > crumbs_from and _swarm == Vector3.INF
		_food.set_instance_transform(i, t.translated_local(Vector3(0, 0.50, 0.1)) if loaded else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	if is_instance_valid(_load):
		var t := place_at(head - _load_at)
		_load.global_position = t.origin + t.basis.y * (0.42 + 0.03 * sin(_time * 21.0))
		_load.global_basis = t.basis.orthonormalized() * Basis(Vector3.BACK, 0.04 * sin(_time * 9.0))
