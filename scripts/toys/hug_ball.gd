class_name HugBall
extends RigidBody3D
## Two halves, one ball. It is fast, it is loud, and what breaks, breaks.

signal smashed(count: int)

const RADIUS := 0.92

@export var push := 34.0  ## how hard the keys push it
@export var top := 21.0  ## faster than this only downhill
@export var steer := 2.4  ## how quickly it changes its mind
@export var hop := 11.5
@export var break_speed := 6.5  ## slower than this it just bumps

var rolling := false
var one: HeroModel  ## his looks...
var two: HeroModel  ## ...and the other half
var boost := 0.0  ## seconds of being faster than it should be
var ground := 0.0  ## seconds since it touched the floor

var _before := Vector3.ZERO
var _wait := 0.0
var _through := 0.0
var _noise: AudioStreamPlayer3D
var _dust := 0.0
var _still := 0.0  ## seconds the keys have done nothing


func _ready() -> void:
	mass = 30.0  # small things fly, they do not stop it
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 8
	collision_layer = 0
	collision_mask = 0
	can_sleep = false
	freeze = true
	visible = false
	gravity_scale = 24.0 / float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	linear_damp = 0.05
	angular_damp = 0.4
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.22
	mat.friction = 1.0
	physics_material_override = mat
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = RADIUS
	add_child(shape)
	for i in 2:
		var h := HeroModel.new()
		h.is_the_other = i == 1
		h.spooned = i == 1
		add_child(h)
		h.position = Vector3(0, -0.98, 0.10 if i == 0 else -0.10)
		h.rotation = Vector3(0.03, 0.0 if i == 0 else PI, 0)
		h.has_seed = i == 0
		h._skeleton.add_child(HugPose.new())
		if i == 0:
			one = h
		else:
			two = h
			two.dress_as_the_other()
			two.has_spoon = false  # it would only get in the way


func go(at: Vector3, speed: Vector3, yaw: float) -> void:
	rolling = true
	visible = true
	freeze = false
	collision_layer = 0b10000  # like the seed: things feel it when it hits them
	collision_mask = 0b1011
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	linear_velocity = speed
	angular_velocity = Vector3.UP.cross(speed) / RADIUS
	_before = speed
	ground = 1.0
	boost = 0.0
	reset_physics_interpolation()
	if _noise == null:
		_noise = Sfx.ambience("rolling", self, at, 0.01, 9.0)
	for h: HeroModel in [one, two]:
		h.move(8.0, true)


func stop() -> void:
	rolling = false
	visible = false
	freeze = true
	collision_layer = 0
	collision_mask = 0
	if _noise:
		_noise.queue_free()
		_noise = null


func on_ground() -> bool:
	return ground < 0.12


## What the keys do. `wish` is flat and at most one long.
func drive(delta: float, wish: Vector3) -> void:
	if global_position.y < VoxelBody.lowest + 2.0:  # should never happen
		global_position = _level().safe_place(global_position) if _level() else Vector3(global_position.x, 2.0, global_position.z)
		linear_velocity = Vector3.ZERO
	var level := _level()
	_still = _still + delta if wish.length() > 0.5 and linear_velocity.length() < 0.6 else 0.0
	if level and (not level.has_inside(global_position) or _still > 1.0):  # squeezed into a wall
		var room := level.back_inside(global_position)
		if _still <= 1.0 or room.distance_to(global_position) > 1.2:
			global_position = room
			linear_velocity = Vector3.UP * 4.0
		_still = 0.0
	boost -= delta
	ground += delta
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	var most := top * (1.45 if boost > 0.0 else 1.0)
	var grip := 1.0 if on_ground() else 0.35
	if wish.length() > 0.1:
		var along := flat.dot(wish.normalized())
		if along < most:
			apply_central_force(wish * push * mass * grip)
		# Turns the way it already goes, so it does not feel like a truck.
		var aside := flat - wish.normalized() * along
		apply_central_force(-aside * steer * mass * grip)
	elif on_ground():
		apply_central_force(-flat * 0.55 * mass)
	if _noise:
		var speed := flat.length()
		_noise.volume_db = linear_to_db(clampf(speed / 16.0, 0.01, 1.0) if on_ground() else 0.02)
		_noise.pitch_scale = clampf(0.6 + speed / 22.0, 0.6, 1.7)
	_dust -= flat.length() * delta
	if _dust <= 0.0 and on_ground() and flat.length() > 9.0:
		_dust = 1.3
		Debris.puff(global_position + Vector3.DOWN * RADIUS * 0.8, Color("e6dfd0"), 2, 0.07, 1.5, -flat * 0.12)


func _level() -> Level:
	var game := get_tree().get_first_node_in_group("game") as Game
	return game.level if game else null


func jump() -> bool:
	if not on_ground():
		return false
	ground = 1.0
	linear_velocity.y = maxf(linear_velocity.y, 0.0) + hop
	return true


func dash(way: Vector3) -> void:
	boost = 0.9
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	var speed := clampf(flat.length() + 13.0, 20.0, 34.0)
	linear_velocity = way * speed + Vector3.UP * linear_velocity.y
	_before = linear_velocity  # it counts, even when it already touches what it is about to hit


## Knows what was hit and how fast it was, before the physics took the speed away.
func _integrate_forces(physics: PhysicsDirectBodyState3D) -> void:
	if not rolling:
		return
	_wait -= physics.step
	for i in physics.get_contact_count():
		var normal := physics.get_contact_local_normal(i)
		if normal.y > 0.5:
			ground = 0.0
		var what := physics.get_contact_collider_object(i)
		if what and what.has_method("hit_by_ball") and _wait <= 0.0:
			_wait = 0.2
			what.call_deferred("hit_by_ball", self, physics.get_contact_collider_position(i), _before)
			if absf(normal.y) < 0.6:
				physics.linear_velocity = _before.bounce(normal) * 0.55 + Vector3.UP * 3.0
			break
		var other := what as VoxelBody
		if other == null or _wait > 0.0:
			continue
		var hard := absf(_before.dot(normal))
		var floor_like := normal.y > 0.6
		var light := other.anchor == VoxelBody.Anchor.LOOSE and other.mass < 4.0
		if hard < (17.0 if floor_like else (15.0 if light else break_speed)):
			continue
		_wait = 0.05
		var at := physics.get_contact_collider_position(i)
		_smash.call_deferred(at, _before, hard, other.anchor == VoxelBody.Anchor.ROOM)
		if other.anchor == VoxelBody.Anchor.ROOM:
			physics.linear_velocity = _before.bounce(normal) * 0.45
		elif other.anchor == VoxelBody.Anchor.LOOSE and not other.freeze:
			physics.linear_velocity = _before * 0.95
		else:
			physics.linear_velocity = _before * 0.86
			_through = 0.12
		break
	# The hole it has just made needs a moment to open up. Until then nothing may stop it.
	_through -= physics.step
	if _through > 0.0 and physics.linear_velocity.length() < _before.length() * 0.9:
		physics.linear_velocity = _before * 0.97
	_before = physics.linear_velocity


func _smash(at: Vector3, speed: Vector3, hard: float, wall: bool) -> void:
	var power := clampf((hard - break_speed) / 20.0, 0.0, 1.0)
	var way := speed.normalized()
	var r := lerpf(1.0, 2.0, power) * (0.7 if wall else 1.0)
	var result := VoxelBody.blast(get_tree(), at + way * r * 0.35, r, way * lerpf(5.0, 12.0, power) + Vector3.UP * 2.0, wall, 5.0 + 9.0 * power)
	get_tree().call_group("camera_shaker", "shake", 0.12 + 0.4 * power)
	for h: HeroModel in [one, two]:
		h.squash(0.12 + 0.2 * power)
	smashed.emit(result.count)
