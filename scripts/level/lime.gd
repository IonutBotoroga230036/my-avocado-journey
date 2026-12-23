class_name Lime
extends Node3D
## A slice of lime. Touch it to feel fresh again.

var hero: Avocado
var inside := AABB(Vector3(-13.4, 0.3, -10.4), Vector3(26.8, 30, 20.8))
var _speed := Vector3.ZERO
var _life := 40.0
var _time := randf() * 6.0
var _spin: Node3D


static func drop(parent: Node, target: Avocado, at: Vector3) -> Lime:
	if Game.overripe:
		return null
	var l := Lime.new()
	l.hero = target
	if target.seed_body and target.seed_body.level:
		l.inside = target.seed_body.level.bounds.grow(-0.7)
	l._speed = Vector3(randf_range(-2.5, 2.5), 7.0, randf_range(-2.5, 2.5))
	parent.add_child(l)
	l.global_position = at
	l.reset_physics_interpolation()
	return l


## One that stays where it is until he eats it.
static func put(parent: Node, target: Avocado, at: Vector3) -> Lime:
	var l := drop(parent, target, at)
	if l == null:
		return null
	l._speed = Vector3.ZERO
	l._life = INF
	return l


func _ready() -> void:
	add_to_group("limes")
	_spin = MeshInstance3D.new()
	(_spin as MeshInstance3D).mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/lime_slice.vox"), 0.042)
	(_spin as MeshInstance3D).material_override = VoxelBody.MATERIAL
	add_child(_spin)
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 1.0, 0.4)
	light.light_energy = 1.3
	light.omni_range = 3.2
	add_child(light)


func _physics_process(delta: float) -> void:
	_time += delta
	_life -= delta
	_spin.rotation.y = _time * 2.6
	_spin.position.y = sin(_time * 3.0) * 0.12
	var chest := hero.global_position + Vector3.UP * 0.9
	var gap := global_position.distance_to(chest)
	if gap < 1.15:
		hero.heal(hero.lime_power)
		queue_free()
		return
	if gap < 2.8:
		global_position = global_position.move_toward(chest, delta * 9.0)
		return
	_speed.y -= 20.0 * delta
	var next := global_position + _speed * delta
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, next + Vector3.DOWN * 0.6, 0b11)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and _speed.y <= 0.0:
		next.y = hit.position.y + 0.6
		_speed = Vector3.ZERO
	next = next.clamp(inside.position, inside.end)
	global_position = next
	if _life < 0.0:
		queue_free()
