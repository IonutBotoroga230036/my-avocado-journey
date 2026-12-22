class_name IceCube
extends RigidBody3D
## What the freezer makes of everything that lies still for too long. It slides when pushed, and
## it is just high enough to be worth standing on.

const SIZE := 1.6
const LOOK := preload("res://shaders/ice_material.tres")

static var _mesh: ArrayMesh

var _shown: MeshInstance3D


static func block(size: Vector3i, seed_number := 1) -> ArrayMesh:
	var pal := VoxelGrid.make_palette({1: Color8(150, 204, 236), 2: Color8(178, 222, 246), 3: Color8(240, 250, 255)})
	var g := VoxelGrid.create(size, pal)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var edges := int(x == 0 or x == size.x - 1) + int(y == 0 or y == size.y - 1) + int(z == 0 or z == size.z - 1)
				if edges == 3 or edges == 2 and rng.randf() < 0.3:
					continue
				g.cells[g.index(x, y, z)] = 3 if edges == 2 or rng.randf() < 0.03 else (2 if rng.randf() < 0.2 else 1)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, VoxelMesher.build(g.cells, size, pal, Vector3i.ZERO, size, 0.1, Vector3(size) * -0.05, Vector3i.ZERO))
	return mesh


func _init() -> void:
	mass = 2.4
	gravity_scale = 1.6
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	linear_damp = 0.7
	collision_layer = 0b10
	collision_mask = 0b11
	var slippery := PhysicsMaterial.new()
	slippery.friction = 0.02
	slippery.bounce = 0.1
	physics_material_override = slippery
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * SIZE
	shape.shape = box
	add_child(shape)


func _ready() -> void:
	if _mesh == null:
		_mesh = block(Vector3i.ONE * roundi(SIZE / 0.1))
	_shown = MeshInstance3D.new()
	_shown.mesh = _mesh
	_shown.material_override = LOOK
	_shown.scale = Vector3.ONE * 0.4
	add_child(_shown)
	create_tween().tween_property(_shown, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("freeze", global_position, 0.9)
	Debris.puff(global_position, Color8(236, 248, 255), 16, 0.07, 3.0)


func _physics_process(_delta: float) -> void:
	var flat := Vector2(linear_velocity.x, linear_velocity.z).limit_length(7.0)
	linear_velocity = Vector3(flat.x, linear_velocity.y, flat.y)


func shatter() -> void:
	Sfx.play_at("ice_break", global_position, 1.0)
	Debris.puff(global_position, Color8(196, 230, 250), 30, 0.11, 5.0, Vector3.UP * 2.0)
	Debris.puff(global_position, Color8(240, 250, 255), 14, 0.07, 4.0)
	queue_free()
