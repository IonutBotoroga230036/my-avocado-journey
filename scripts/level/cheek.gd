@tool
class_name Cheek
extends Level
## The inside of the hamster. Warm, pink, and full of things that belong to other people.
##
## His seed is in here, and so are three kernels. It is not quite warm enough for them. But where it
## breathes, it is. So he plays football, and nobody in this family has ever been good at that.

signal full  ## three goals

const AT := Vector3(0, 0, -780)  ## far away from the room
const V := 0.2
const GROUND := 1.95
const SIZE := Vector3(8.7, 4.9, 6.7)  ## how far the camera may go from the middle
const START := Vector3(-4.0, 2.6, 0.8)
const SEED_AT := Vector3(0.2, 3.0, -2.6)
const GOAL := Vector3(8.4, 4.2, 0.1)
const GOALS := 3
const KERNELS: Array[Vector3] = [Vector3(1.8, 3.4, 0.9), Vector3(-4.4, 8.4, -1.8), Vector3(-1.2, 8.4, 3.2)]  ## one after the other, they fall from above
const THINGS := [["room/coin", Vector3(-5.8, 2.6, -2.4), 0.048, "metal"], ["room/coin", Vector3(-2.2, 2.6, 3.6), 0.048, "metal"], ["room/sunflower", Vector3(-3.0, 2.8, 2.6), 0.055, "wood"], ["room/sunflower", Vector3(0.4, 2.8, 3.8), 0.055, "wood"],
	["room/sunflower", Vector3(1.6, 2.8, -3.6), 0.055, "wood"], ["room/sunflower", Vector3(-5.4, 2.8, 2.2), 0.055, "wood"], ["fine/bottle_cap", Vector3(3.0, 2.6, 3.4), 0.10, "metal"], ["room/crayon_green", Vector3(-1.0, 2.9, -4.2), 0.055, "wood"]]

var hero: Avocado
var active := false
var goals := 0
var balls: Array[RigidBody3D] = []

var _skin: MeshInstance3D
var _glow: OmniLight3D
var _time := 0.0
var _hiccup := 5.0
var _kick := {}


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-9.6, 0.4, -7.2), Vector3(19.6, 10.4, 14.4))
	if Engine.is_editor_hint():
		return
	var g := VoxelGrid.load_vox("res://assets/hamster/cave.vox")
	_skin = MeshInstance3D.new()
	_skin.mesh = _only_inside(VoxelMesher.whole_mesh(g, V, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * V), Vector3(g.nx, g.ny, g.nz) * V)
	_skin.material_override = VoxelBody.MATERIAL
	add_child(_skin)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = _skin.mesh.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	solid.collision_layer = 1
	solid.add_child(shape)
	add_child(solid)
	_add_blocker(Vector3(10.6, 4.2, 0), Vector3(1.0, 6.0, 6.0))
	for thing: Array in THINGS:
		var b := make(thing[0], thing[1], thing[2], VoxelBody.Anchor.LOOSE, thing[3], randf() * TAU)
		b.unbreakable = true
	_light_it()
	finish_building()
	visible = false


## The block with the hole in it has an outside, too. Without that the camera can stand anywhere.
func _only_inside(mesh: ArrayMesh, block: Vector3) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var half := Vector3(block.x * 0.5, block.y * 0.5, block.z * 0.5)
	for i in range(0, indices.size(), 3):
		var p := points[indices[i]] - Vector3(0, half.y, 0)
		if absf(p.dot(normals[indices[i]])) < absf(half.dot(normals[indices[i]])) - 0.02:
			kept.append_array(indices.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _light_it() -> void:
	for spot: Array in [[Vector3(-5, 7.6, 0), Color(1.0, 0.62, 0.60), 2.6], [Vector3(2, 8.0, 3), Color(1.0, 0.58, 0.58), 2.2], [Vector3(1, 6.4, -4), Color(1.0, 0.66, 0.60), 1.8]]:
		var l := OmniLight3D.new()
		l.position = spot[0]
		l.light_color = spot[1]
		l.light_energy = spot[2]
		l.omni_range = 13.0
		l.light_volumetric_fog_energy = 0.5
		add_child(l)
	_glow = OmniLight3D.new()
	_glow.position = GOAL + Vector3(-0.2, 0, 0)
	_glow.light_color = Color(1.0, 0.55, 0.20)
	_glow.light_energy = 5.0
	_glow.omni_range = 9.0
	add_child(_glow)
	_flat_box(GOAL + Vector3(1.7, 0, 0), Vector3(0.2, 4.4, 4.4), Color(1.6, 0.62, 0.22), true)


## This room is round and made of steps, so here the camera has to stay inside, too.
func keep_camera(at: Vector3, from: Vector3) -> Vector3:
	var middle := AT + Vector3(0, 5.0, 0)
	var a := ((from - middle) / SIZE).limit_length(0.9)
	var way := (at - middle) / SIZE - a
	var b := a.dot(way)
	var t := (-b + sqrt(b * b - way.length_squared() * (a.length_squared() - 1.0))) / maxf(way.length_squared(), 0.0001)
	var out := middle + (a + way * minf(t, 1.0)) * SIZE
	var edge := clampf((Vector2((out.x - AT.x) / 8.8, (out.z - AT.z) / 6.8).length() - 0.62) / 0.38, 0.0, 1.0)
	out.y = maxf(out.y, AT.y + GROUND + 0.45 + 2.1 * edge * edge)
	return out


func safe_place(_near: Vector3) -> Vector3:
	return AT + START


func is_soft(_at: Vector3) -> bool:
	return true


func enter(who: Avocado) -> void:
	hero = who
	active = true
	visible = true
	goals = 0
	hero.can.climb = false
	hero.place(AT + START, -PI * 0.5)
	hero.seed_body.pop(AT + SEED_AT, Vector3.UP * 2.0)
	_drop_ball(KERNELS[0])


func _drop_ball(at: Vector3) -> void:
	var b := RigidBody3D.new()
	b.process_mode = Node.PROCESS_MODE_PAUSABLE
	b.mass = 0.7
	b.collision_layer = 0b10
	b.collision_mask = 0b10011
	b.angular_damp = 1.0
	b.linear_damp = 0.25
	b.can_sleep = false
	b.continuous_cd = true
	var smooth := PhysicsMaterial.new()
	smooth.bounce = 0.45
	smooth.friction = 0.5
	b.physics_material_override = smooth
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = 0.44
	b.add_child(shape)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/kernel.vox"), 0.037)
	mi.material_override = VoxelBody.MATERIAL
	b.add_child(mi)
	add_child(b)
	b.position = at
	b.reset_physics_interpolation()
	balls.append(b)
	_kick[b] = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not active:
		return
	_time += delta
	_skin.scale = Vector3.ONE * (1.0 + 0.008 * sin(_time * 2.6))
	_glow.light_energy = 4.6 + 1.6 * sin(_time * 2.6)
	if randf() < delta * 14.0:
		Debris.puff(AT + GOAL + Vector3(0.6, randf_range(-1, 1), randf_range(-1, 1)), Color(1.0, 0.72, 0.40), 1, 0.08, 0.8, Vector3(-4.0, 1.0, 0))


func _physics_process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or not active:
		return
	_hiccup -= delta
	if _hiccup <= 0.0:
		_hiccup = randf_range(5.0, 7.5)
		_hic()
	for b: RigidBody3D in balls.duplicate():
		_kick[b] = float(_kick[b]) - delta
		var at := b.global_position - AT
		if at.distance_to(GOAL) < 2.0 or at.x > 8.3:
			_score(b)
			continue
		if not bounds.grow(1.0).has_point(b.global_position):
			b.global_position = AT + Vector3(1.0, 4.0, 0)
			b.linear_velocity = Vector3.ZERO
			continue
		var away := b.global_position - (hero.global_position + Vector3.UP * 0.5)
		if away.length() < 1.12 and _kick[b] <= 0.0 and hero.controllable:
			_kick[b] = 0.3
			_shoot(b, away)
	# The walls are soft, but they are walls.
	var out := (hero.global_position + Vector3.UP - AT - Vector3(0, 5.0, 0)) / (SIZE * 1.12)
	if out.length() > 1.0 and hero.controllable:
		hero.global_position -= out * (1.0 - 1.0 / out.length()) * SIZE * 1.12
		hero.velocity = hero.velocity.slide(out.normalized())


## A run towards the light is always a good shot. He will think that was him.
func _shoot(b: RigidBody3D, away: Vector3) -> void:
	var flat := Vector3(hero.velocity.x, 0, hero.velocity.z)
	var way := (Vector3(away.x, 0, away.z).normalized() * 0.55 + (flat.normalized() if flat.length() > 1.0 else hero.facing()) * 0.65).normalized()
	var goal := GOAL + AT - b.global_position
	var to := Vector3(goal.x, 0, goal.z)
	b.linear_velocity = way * (flat.length() * 1.3 + 3.2) + Vector3.UP * (2.4 + flat.length() * 0.22)
	if flat.length() > 3.5 and to.length() < 11.0 and way.dot(to.normalized()) > 0.74:
		var seconds := clampf(to.length() / 9.0, 0.45, 1.0)
		b.linear_velocity = to * 1.08 / seconds + Vector3.UP * (goal.y / seconds + 12.6 * seconds)
		Sfx.play_at("whoosh", b.global_position, 0.8, 1.2)
	b.angular_velocity = Vector3.UP.cross(way) * 14.0
	Sfx.play_at("seed_hit", b.global_position, 0.7, 1.2)


## Everything that is not swallowed yet jumps.
func _hic() -> void:
	Sfx.play_at("hamster", AT + Vector3(0, 6, 0), 1.3, 0.5)
	get_tree().call_group("camera_shaker", "shake", 0.45)
	for b in balls:
		b.linear_velocity += Vector3(randf_range(-2.5, 2.0), 6.5, randf_range(-2.5, 2.5))
	for b in bodies:
		if is_instance_valid(b) and not b.freeze:
			b.sleeping = false
			b.linear_velocity += Vector3(randf_range(-2, 2), 6.0, randf_range(-2, 2))
	if hero.is_on_floor():
		hero.velocity.y = 8.0


func _score(b: RigidBody3D) -> void:
	balls.erase(b)
	b.freeze = true
	b.collision_layer = 0
	b.collision_mask = 0
	goals += 1
	Sfx.play_at("sizzle", b.global_position, 1.2)
	var t := create_tween()
	t.tween_property(b, "position", GOAL + Vector3(0.8, 0, 0), 0.25)
	t.tween_property(b, "scale", Vector3.ONE * 1.5, 0.45).set_trans(Tween.TRANS_ELASTIC)
	t.tween_callback(func() -> void:
		var at := AT + GOAL
		Debris.puff(at, Color("fbf3dc"), 50, 0.15, 9.0, Vector3(-7, 2, 0))
		Sfx.play_at("pop", at, 1.4, 0.6)
		Sfx.play_at("blast", at, 0.6, 1.3)
		get_tree().call_group("camera_shaker", "shake", 0.8)
		b.queue_free()
		_hiccup = 1.2
		if goals >= GOALS:
			active = false
			hero.can.climb = true
			full.emit()
		else:
			await get_tree().create_timer(0.8, false).timeout
			Sfx.play_at("spit", AT + KERNELS[goals], 0.8, 1.3)
			_drop_ball(KERNELS[goals]))
