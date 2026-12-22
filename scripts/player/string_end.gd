class_name StringEnd
extends Node3D
## What stays behind after letting go of the bow: a toothpick with a dangling bit of twine.
## Cats cannot resist string, see Cat._tempting_string().

const GROUP := &"strings"
const LIFE := 9.0

var _age := 0.0
var _on: Node3D
var _hang := Vector3.ZERO
var _fall := Vector3.DOWN * 1.7  ## where the loose end lies
var _twine: MeshInstance3D


static func leave(parent: Node, at: Vector3, normal: Vector3, on: Node3D, shooter: Vector3) -> void:
	for old in parent.get_tree().get_nodes_in_group(GROUP):
		if parent.get_tree().get_nodes_in_group(GROUP).size() > 3:
			old.queue_free()
			break
	var s := StringEnd.new()
	s._on = on
	s._hang = normal * 0.35
	if normal.y > 0.6:  # on a floor it lies flat, towards whoever shot it
		var flat := shooter - at
		flat.y = 0.0
		s._fall = flat.normalized() * 1.7 - normal * 0.28
	parent.add_child(s)
	s.global_position = at
	s.reset_physics_interpolation()


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var arrow := MeshInstance3D.new()
	arrow.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/arrow.vox"), 0.055)
	arrow.material_override = VoxelBody.MATERIAL
	add_child(arrow)
	if _hang.length() > 0.1:
		arrow.look_at_from_position(_hang * 0.6, _hang * 0.6 - _hang, Vector3.UP if absf(_hang.normalized().y) < 0.9 else Vector3.RIGHT)
	_twine = MeshInstance3D.new()
	_twine.mesh = ImmediateMesh.new()
	_twine.top_level = true
	_twine.material_override = Bow.twine_material()
	add_child(_twine)


func _process(delta: float) -> void:
	_age += delta
	if _age > LIFE or not is_instance_valid(_on) or (_on is VoxelBody and (_on as VoxelBody).is_empty_at(global_position - _hang * 0.4)):
		queue_free()
		return
	var im: ImmediateMesh = _twine.mesh
	im.clear_surfaces()
	var top := global_position + _hang
	var sway := Vector3(sin(_age * 7.0) * 0.45, 0, cos(_age * 5.7) * 0.35) * (0.6 + 0.4 * sin(_age * 2.3))
	Bow.draw_twine(im, top, top + _fall + sway, 0.0, get_viewport().get_camera_3d())
