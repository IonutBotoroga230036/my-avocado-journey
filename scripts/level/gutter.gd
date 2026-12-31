class_name Gutter
extends Node3D
## Losing is a place. In chapter 6 it is the rain gutter of the house, high above the terrace, and it
## is where a crow puts everything that did not hatch.

signal left

const AT := Vector3(8.0, 57.7, 4.2)  ## where it begins
const LONG := 64.0
const PIPE := Vector3(69.6, 58.2, 4.2)
const V := 0.16

var hero: Avocado
var active := false
var gloria: Node3D

var _time := 0.0
var _others: Array[Node3D] = []
var _face: Node3D


func _ready() -> void:
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.model("res://assets/props/garden/gutter.vox", V, Vector3(-100, 0, -22) * V)
		mi.material_override = VoxelBody.MATERIAL
		mi.position = AT + Vector3(16.0 + 32.0 * i, 0, 0)
		add_child(mi)
	_box(AT + Vector3(LONG * 0.5, 0.30, 0), Vector3(LONG, 0.4, 2.8))
	for s: float in [-1.0, 1.0]:
		_box(AT + Vector3(LONG * 0.5, 1.0, s * 2.0), Vector3(LONG, 0.4, 2.4), -s * 0.85)
		_box(AT + Vector3(LONG * 0.5, 3.0, s * 3.2), Vector3(LONG, 3.6, 0.4), -s * 0.10)
	_box(AT + Vector3(0.0, 2.4, 0), Vector3(0.6, 5.0, 7.0))
	_box(AT + Vector3(LONG, 2.4, 0), Vector3(0.6, 5.0, 7.0))
	var cap := StandardMaterial3D.new()
	cap.albedo_color = Color8(140, 148, 158)
	for x: float in [0.0, LONG]:
		var end := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.3, 3.4, 6.2)
		end.mesh = plate
		end.material_override = cap
		end.position = AT + Vector3(x, 2.0, 0)
		add_child(end)
	# The way down.
	var hole := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.5
	disc.bottom_radius = 1.5
	disc.height = 0.06
	hole.mesh = disc
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.01, 0.012, 0.02)
	hole.material_override = black
	hole.position = PIPE + Vector3(0, 0.06, 0)
	add_child(hole)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.4
	ring.outer_radius = 1.75
	rim.mesh = ring
	rim.material_override = cap
	rim.position = hole.position
	add_child(rim)
	gloria = _thing("bauble", AT + Vector3(20.0, 2.0, -0.7), 0.072)
	_face = Node3D.new()
	gloria.add_child(_face)
	_paint_a_face()
	_others.append(_thing("golf_ball", AT + Vector3(27.4, 1.25, 0.9), 0.085))
	_others.append(_thing("pingpong", AT + Vector3(39.0, 1.3, -0.8), 0.085))
	_others.append(_thing("golf_ball", AT + Vector3(52.0, 1.2, 0.7), 0.075))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.70, 0.80, 1.0)
	lamp.light_energy = 1.6
	lamp.omni_range = 16.0
	lamp.position = AT + Vector3(19.0, 7.0, 3.0)
	add_child(lamp)
	var level := get_parent().get_node_or_null("Level") as Level
	if level:
		for l: Array in [[33.0, 0.4, 0.13], [46.0, 2.0, 0.15], [57.0, 1.1, 0.12]]:
			level.make("garden/leaf_pile", AT + Vector3(l[0], 0.5, 0), l[2], VoxelBody.Anchor.FLOOR, "plant", l[1])


func _box(at: Vector3, size: Vector3, turn := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 0b10
	b.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	b.add_child(shape)
	b.position = at
	b.rotation.x = turn
	add_child(b)


func _thing(model: String, at: Vector3, size: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model("res://assets/props/garden/%s.vox" % model, size)
	mi.material_override = Shiny.look() if model == "bauble" else VoxelBody.PROP_MATERIAL
	n.add_child(mi)
	return n


## Lashes, and a mouth that has never said anything nice about anybody.
func _paint_a_face() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.03, 0.05)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(1, 1, 1)
	for p: Array in [[Vector3(-0.42, 0.10, 1.16), Vector3(0.30, 0.40, 0.12), light], [Vector3(0.42, 0.10, 1.16), Vector3(0.30, 0.40, 0.12), light], [Vector3(-0.40, 0.06, 1.23), Vector3(0.16, 0.24, 0.10), dark], [Vector3(0.44, 0.06, 1.23), Vector3(0.16, 0.24, 0.10), dark],
			[Vector3(-0.46, 0.34, 1.16), Vector3(0.50, 0.09, 0.20), dark], [Vector3(0.46, 0.34, 1.16), Vector3(0.50, 0.09, 0.20), dark], [Vector3(-0.72, 0.42, 1.06), Vector3(0.16, 0.08, 0.16), dark], [Vector3(0.72, 0.42, 1.06), Vector3(0.16, 0.08, 0.16), dark], [Vector3(0.0, -0.40, 1.20), Vector3(0.42, 0.10, 0.12), dark]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[1]
		mi.mesh = box
		mi.material_override = p[2]
		mi.position = p[0]
		_face.add_child(mi)


func enter(who: Avocado) -> void:
	hero = who
	active = true
	hero.place(AT + Vector3(12.0, 0.6, 0), -PI * 0.5)


func _process(delta: float) -> void:
	_time += delta
	gloria.rotation = Vector3(0.05 * sin(_time * 1.3), 0, 0.10 * sin(_time * 0.9))
	if hero:
		var to := hero.global_position - gloria.global_position
		_face.rotation.y = lerp_angle(_face.rotation.y, atan2(to.x, to.z), 1.0 - exp(-3.0 * delta))
	for i in _others.size():
		_others[i].rotation.z = 0.12 * sin(_time * 0.7 + i * 2.0)
	if not active or hero == null:
		return
	var at := hero.global_position
	if at.distance_to(PIPE) < 2.0 or at.y < AT.y - 6.0:
		active = false
		left.emit()
