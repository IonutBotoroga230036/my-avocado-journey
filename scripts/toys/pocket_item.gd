class_name PocketItem
extends RigidBody3D
## Something that fits in the hole where the seed was. It lies around until he puts it in, and then
## it does whatever it is good at. This is what they all have in common.

const GROUP := &"pocket_items"

var title := ""  ## what it says above it
var keys: Array[String] = []  ## what he can do with it, see prompt.gd
var model := ""
var small := 0.021  ## size of its voxels in his belly...
var big := 0.030  ## ...and when it lies around, so he can find it
var turn := Vector3.ZERO  ## how it sits in there
var sticks_out := 0.0
var pocket: Pocket
var hero: Avocado  ## only while he has it

var _mesh: MeshInstance3D
var _home := Vector3.INF
var _gone := 0.0  ## seconds until there is a new one


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group(GROUP)
	mass = 0.8
	collision_layer = 0b10000
	collision_mask = 0b11
	angular_damp = 3.0
	var g := VoxelGrid.load_vox(model)
	var size := Vector3(g.nx, g.ny, g.nz) * big
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	add_child(shape)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = VoxelMesher.whole_mesh(g, big)
	_mesh.material_override = VoxelBody.MATERIAL
	add_child(_mesh)
	_home = global_position


func is_there() -> bool:
	return visible and pocket == null and _gone <= 0.0


func go_in(to: Pocket) -> void:
	pocket = to
	hero = to.hero
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	_start()


func go_out(at: Vector3, way: Vector3) -> void:
	_stop()
	pocket.swell(1.0)
	pocket = null
	hero = null
	visible = true
	freeze = false
	collision_layer = 0b10000
	collision_mask = 0b11
	global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU), at)
	linear_velocity = way
	angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
	reset_physics_interpolation()


## Used up. After a while there is a new one where it came from.
func use_up(seconds := 3.0) -> void:
	if pocket:
		pocket.gone()
	visible = false
	freeze = true
	_gone = seconds


func _physics_process(delta: float) -> void:
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			visible = true
			freeze = false
			linear_velocity = Vector3.UP * 3.0
			global_position = _home + Vector3.UP
			Debris.puff(_home + Vector3.UP, Color.WHITE, 8, 0.08, 2.0)
			reset_physics_interpolation()
	elif pocket == null and global_position.y < -3.0:
		global_position = _home + Vector3.UP
		linear_velocity = Vector3.ZERO


# --- what makes each of them different --------------------------------------------------

func _start() -> void:
	pass


func _stop() -> void:
	pass


func power(_delta: float) -> void:
	pass


func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	return false


func moves_him(_delta: float, _wish: Vector3) -> bool:
	return false


## See Toy.eyes_aside().
func eyes_aside() -> Vector3:
	return Vector3.ZERO


## 0..1 for the bar at the bottom, -1 when there is nothing to show.
func meter() -> float:
	return -1.0


## And what that bar is about.
func meter_name() -> String:
	return ""
