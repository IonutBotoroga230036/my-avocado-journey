class_name Pickup
extends Node3D
## Something small that floats, glows and wants to be taken.

signal taken

var hero: Avocado
var ready_to_take := true
var _time := randf() * 6.0
var _spin: MeshInstance3D
var _light: OmniLight3D
var _home := Vector3.ZERO


static func put(parent: Node, who: Avocado, model: String, at: Vector3, voxel := 0.075) -> Pickup:
	var p := Pickup.new()
	p.hero = who
	p._spin = MeshInstance3D.new()
	p._spin.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % model), voxel)
	p._spin.material_override = VoxelBody.MATERIAL
	p.add_child(p._spin)
	p._light = OmniLight3D.new()
	p._light.light_color = Color(1.0, 0.78, 0.4)
	p._light.light_energy = 1.6
	p._light.omni_range = 3.6
	p.add_child(p._light)
	p.position = at
	p._home = at
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(p)
	return p


## Jumps out of wherever it was hidden.
func pop_out(to: Vector3) -> void:
	ready_to_take = false
	var from := global_position
	_home = to
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		global_position = from.lerp(to, k) + Vector3.UP * 2.6 * sin(k * PI), 0.0, 1.0, 0.7)
	t.tween_callback(func() -> void: ready_to_take = true)


func _process(delta: float) -> void:
	_time += delta
	_spin.rotation.y = _time * 2.4
	_spin.position.y = sin(_time * 3.0) * 0.14
	_light.light_energy = 1.5 + 0.4 * sin(_time * 5.0)
	if not ready_to_take:
		return
	var chest := hero.global_position + Vector3.UP * 0.9
	var gap := global_position.distance_to(chest)
	if gap < 1.1:
		Sfx.play("catch", 1.0, 1.25)
		Debris.puff(global_position, Color("ffd65c"), 12, 0.07, 3.0)
		taken.emit()
		queue_free()
	elif gap < 2.6:
		global_position = global_position.move_toward(chest, delta * 10.0)
