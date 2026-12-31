class_name Nest
extends Node3D
## Four quarters of twigs, a few things that never hatched, and tonight an egg that fell from the moon.

const V := 0.15
const WALL := 2.2  ## how high

var seat: Node3D  ## where the seed lies
var tilt := 0.0  ## 0..1 it slides off its branch
var shaking := 0.0

var _quarters: Array[Node3D] = []
var _sag: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _want: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _things: Array[Node3D] = []
var _time := 0.0
var _body: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body = Node3D.new()
	add_child(_body)
	for i in 4:
		var q := Node3D.new()
		_body.add_child(q)
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.model("res://assets/props/garden/nest_%d.vox" % i, V, Vector3(-38, 0, -38) * V)
		mi.material_override = VoxelBody.PROP_MATERIAL
		q.add_child(mi)
		_quarters.append(q)
	seat = Node3D.new()
	seat.position = Vector3(0, 1.15, 0)
	_body.add_child(seat)
	for t: Array in [["shiny_marble", Vector3(-1.7, 1.0, 1.2), 0.075], ["shiny_coin", Vector3(1.6, 0.9, 1.5), 0.075], ["shiny_button", Vector3(1.8, 1.0, -1.4), 0.075], ["shiny_key", Vector3(-1.4, 1.0, -1.8), 0.075], ["pingpong", Vector3(0.3, 1.0, 2.3), 0.06], ["shiny_star", Vector3(2.4, 1.3, 0.1), 0.07]]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.model("res://assets/props/garden/%s.vox" % t[0], t[2])
		mi.material_override = Shiny.look() if (t[0] as String).begins_with("shiny") else VoxelBody.PROP_MATERIAL
		mi.position = t[1]
		mi.rotation = Vector3(0.9, float(t[2]) * 40.0 + (t[1] as Vector3).x, 0.3)
		_body.add_child(mi)
		_things.append(mi)
	# One can stand on its rim, and in it.
	var solid := StaticBody3D.new()
	solid.collision_layer = 0b10
	solid.collision_mask = 0
	add_child(solid)
	for i in 10:
		var a := i * TAU / 10.0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.3, WALL, 2.9)
		shape.shape = box
		shape.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * 4.0 + Vector3.UP * WALL * 0.5)
		solid.add_child(shape)
	var bottom := CollisionShape3D.new()
	bottom.shape = CylinderShape3D.new()
	(bottom.shape as CylinderShape3D).radius = 3.8
	(bottom.shape as CylinderShape3D).height = 0.7
	bottom.position.y = 0.45
	solid.add_child(bottom)


## This quarter gives in. 0 is whole, 1 hangs over the edge.
func sag(which: int, how_much: float) -> void:
	_want[which] = how_much


func is_sagging(which: int) -> bool:
	return _want[which] > 0.05


## One of her children rolls over the edge.
func lose_one() -> Node3D:
	return _things.pop_front() if not _things.is_empty() else null


func _process(delta: float) -> void:
	_time += delta
	shaking = maxf(shaking - delta, 0.0)
	for i in 4:
		_sag[i] = lerpf(_sag[i], _want[i], 1.0 - exp(-(9.0 if _want[i] < _sag[i] else 5.0) * delta))
		var a := PI * 0.25 + [0.0, PI * 0.5, PI, PI * 1.5][i] as float
		var out := Vector3(cos(a), 0, sin(a))
		var k: float = _sag[i]
		var wobble := 0.03 * sin(_time * 13.0 + i * 2.0) * k
		_quarters[i].transform = Transform3D(Basis(out.cross(Vector3.UP).normalized(), -(0.62 * k + wobble)), out * 0.7 * k + Vector3.DOWN * 0.9 * k)
	var shake := 0.02 * sin(_time * 47.0) * minf(shaking * 3.0, 1.0)
	_body.rotation = Vector3(0.10 * tilt + shake, 0, -0.26 * tilt + shake)
	_body.position = Vector3(0.6, -0.7, 0.1) * tilt
