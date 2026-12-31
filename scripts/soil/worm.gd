class_name Worm
extends Node3D
## Humus. He makes soil out of everything, and he has done so for longer than anybody can remember.
##
## Where he crawls he leaves a tunnel, and his body follows his head around every corner.

signal arrived

const V := 0.12
const GAP := 0.90
const MANY := 15
const WIDE := 1.22  ## how much room he needs

var earth: Earth
var talking := 0.0  ## seconds
var to_us := 0.55  ## how far he turns his face to whoever looks at the picture, in radians
var nose := Vector2.LEFT  ## where it points
var fast := 6.0
var loud := true

var _head: Node3D
var _mouth: Node3D
var _hat: Node3D
var _rings: Array[Node3D] = []
var _trail: Array[Vector2] = []  ## where his head has been, the last place first
var _at := Vector2.ZERO
var _goals: Array[Vector2] = []
var _time := 0.0
var _dug := Vector2.INF
var _facing := Vector2.LEFT
var _nod := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_head = Node3D.new()
	add_child(_head)
	_mesh("soil/worm_head", V, Vector3(-9, -11, -11), _head)
	var beard := _mesh("soil/worm_moustache", V, Vector3(-2, -4, -13), _head)
	beard.position = Vector3(14.6, -2.6, 0) * V
	_mouth = Node3D.new()
	_mouth.position = Vector3(14.4, -5.2, 0) * V
	_head.add_child(_mouth)
	_mesh("soil/worm_mouth", V, Vector3(-1.5, -3, -4), _mouth)
	_hat = _mesh("fine/bottle_cap", 0.10, Vector3.INF, _head)
	_hat.position = Vector3(2.6, 9.6, 0) * V
	_hat.rotation = Vector3(0.0, 0.3, -0.22)
	for i in MANY:
		var ring := Node3D.new()
		add_child(ring)
		var what := "soil/worm_belt" if i in [3, 4] else ("soil/worm_tail" if i == MANY - 1 else "soil/worm_ring")
		_mesh(what, V, Vector3(-4, -11, -11) if what == "soil/worm_ring" else (Vector3(-4, -12, -12) if i in [3, 4] else Vector3(-19, -10, -10)), ring)
		_rings.append(ring)


func _mesh(model: String, size: float, origin: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model("res://assets/props/%s.vox" % model, size, origin * size if origin != Vector3.INF else Vector3.INF)
	mi.material_override = VoxelBody.PROP_MATERIAL
	parent.add_child(mi)
	return mi


## His head is here, and the rest of him is still in the wall behind it.
func put(at: Vector2, way := Vector2.LEFT, bend := 0.5) -> void:
	_at = at
	nose = way.normalized()
	_facing = nose
	_goals.clear()
	_trail.clear()
	var p := at
	var back := -nose
	for i in 170:
		_trail.append(p)
		back = back.rotated(-bend * 0.02 * signf(way.x) * sin(i * 0.06))
		p += back * 0.1
	_place(0.0)


## Makes the hole that he looks out of.
func open_up(rings := 6) -> void:
	for i in rings * 9:
		if i % 4 == 0:
			earth.dig(_trail[i], WIDE)


func crawl(to: Array[Vector2], speed := 6.0) -> void:
	_goals = to.duplicate()
	fast = speed


func is_moving() -> bool:
	return not _goals.is_empty()


func nose_at() -> Vector2:
	return _at


func face() -> Vector3:
	return _head.global_transform * Vector3(1.3, 0.3, 0)


func _process(delta: float) -> void:
	_time += delta
	talking = maxf(talking - delta, 0.0)
	if not _goals.is_empty():
		var to := _goals[0] - _at
		if to.length() < 0.5:
			_goals.pop_front()
			if _goals.is_empty():
				arrived.emit()
		else:
			var want := to.normalized()
			nose = nose.slerp(want, 1.0 - exp(-4.0 * delta)) if nose.dot(want) > -0.98 else want
			_at += nose * fast * delta * (0.75 + 0.35 * sin(_time * 9.0))
			while _trail.is_empty() or _trail[0].distance_to(_at) >= 0.1:
				_trail.push_front(_trail[0] + (_at - _trail[0]).normalized() * 0.1 if not _trail.is_empty() else _at)
			while _trail.size() > 190:
				_trail.pop_back()
			if _dug.distance_to(_at) > 0.45:
				_dug = _at
				var got := earth.dig(_at + nose * 0.6, WIDE)
				if got.soil > 60 and loud:
					Sfx.play_at("dig", Vector3(_at.x, _at.y, -1.0), 0.26, 0.7)
					Debris.puff(Vector3(_at.x + nose.x, _at.y + nose.y, -1.6), earth.color_at(_at + nose), 3, 0.16, 2.6, Vector3.UP * 3.0)
	_place(delta)


func _place(delta: float) -> void:
	if _trail.is_empty() or _head == null:
		return
	_facing = _facing.slerp(nose, 1.0 - exp(-7.0 * delta)) if delta > 0.0 and _facing.dot(nose) > -0.98 else nose
	var moving := not _goals.is_empty()
	_nod = lerpf(_nod, 1.0 if talking > 0.0 else 0.0, 1.0 - exp(-8.0 * delta))
	var turn := to_us * (0.35 if moving else 1.0)
	var x := (Vector3(_facing.x, _facing.y, 0) * cos(turn) + Vector3(0, 0, 1) * sin(turn)).normalized()
	x = (x + Vector3.UP * (0.06 * sin(_time * 1.1) + 0.10 * _nod * sin(_time * 7.3))).normalized()
	var z := x.cross(Vector3.UP).normalized() if absf(x.y) < 0.97 else Vector3.BACK
	_head.basis = Basis(x, z.cross(x), z)
	_head.position = Vector3(_at.x, _at.y + 0.05 * sin(_time * 1.4), Earth.WALK + 0.12)
	_mouth.scale.y = maxf(0.12, absf(sin(_time * 13.0)) * 1.15 if talking > 0.0 else 0.12)
	for i in MANY:
		var s := (i + 0.72) * GAP * 10.0
		var k := mini(int(s), _trail.size() - 2)
		var p := _trail[k]
		var ahead := (_trail[maxi(k - 3, 0)] - _trail[mini(k + 3, _trail.size() - 1)]).normalized()
		if ahead == Vector2.ZERO:
			ahead = nose
		var wave := 1.0 + (0.11 if moving else 0.025) * sin(_time * (9.0 if moving else 1.6) - i * 0.95)
		var bx := Vector3(ahead.x, ahead.y, 0)
		_rings[i].basis = Basis(bx * (2.0 - wave), Vector3(-ahead.y, ahead.x, 0) * signf(ahead.x + 0.001) * wave, Vector3(0, 0, signf(ahead.x + 0.001)) * wave)
		_rings[i].position = Vector3(p.x, p.y, Earth.WALK)
