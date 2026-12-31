class_name Snail
extends Node3D
## Presto. He is in a hurry. Nobody has ever seen him arrive, and still he is always there first.

const V := 0.052
const FAST := 0.10

var hero: Avocado
var talking := false

var _eyes: Array[Node3D] = []
var _shell: Node3D
var _time := 0.0
var _next := Transform3D.IDENTITY
var _moves := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesh("snail_body", self, Vector3(-7, 0, -23), V)
	_shell = Node3D.new()
	_shell.position = Vector3(0, 0.98, -0.16)
	add_child(_shell)
	_mesh("snail_shell", _shell, Vector3(-8, -17, -17), V * 0.94)
	for s: float in [1.0, -1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(s * 0.13, 0.80, 0.80)
		add_child(eye)
		_mesh("snail_eye", eye, Vector3(-2.5, 0, -2.5), V)
		_eyes.append(eye)


func _mesh(model: String, parent: Node3D, origin: Vector3, size: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model("res://assets/props/garden/%s.vox" % model, size, origin * size)
	mi.material_override = VoxelBody.PROP_MATERIAL
	parent.add_child(mi)


## His nose points to where he goes.
func put(at: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_moves = false


## He gets there. But nobody sees how.
func hurry_to(at: Vector3, yaw: float) -> void:
	_next = Transform3D(Basis(Vector3.UP, yaw), at)
	_moves = true


func face() -> Vector3:
	return global_transform * Vector3(0, 1.5, 0.8)


func _is_seen() -> bool:
	var eye := get_viewport().get_camera_3d()
	return eye != null and eye.is_position_in_frustum(global_position + Vector3.UP) and eye.global_position.distance_to(global_position) < 60.0


func _process(delta: float) -> void:
	_time += delta
	if _moves and not _is_seen() and (hero == null or hero.global_position.distance_to(_next.origin) > 14.0):
		global_transform = _next
		_moves = false
	global_position += global_basis.z * FAST * delta * (0.6 + 0.4 * sin(_time * 1.7))
	var stretch := 0.05 * sin(_time * 1.7)
	scale = Vector3(1.0 - stretch * 0.4, 1.0 - stretch, 1.0 + stretch)
	_shell.rotation.x = 0.05 * sin(_time * 1.7 + 1.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var turn := Vector3(0.18 + 0.12 * sin(_time * 2.1 + i), 0.0, -side * 0.16)
		if hero:
			var to := global_transform.affine_inverse() * (hero.global_position + Vector3.UP * 1.2)
			turn.y = clampf(atan2(to.x, to.z), -1.9, 1.9)
		if talking:
			turn.x += 0.22 * sin(_time * 15.0 + i)
		_eyes[i].rotation = _eyes[i].rotation.lerp(turn, 1.0 - exp(-6.0 * delta))
