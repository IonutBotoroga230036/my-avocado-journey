class_name Seed
extends RigidBody3D
## The seed: weapon, and the one thing you must not lose.

signal smashed(count: int)

enum State { HELD, FREE, STOLEN, FROZEN }

const RADIUS := 0.29
const MODEL := "res://assets/hero/avocado_seed.vox"

@export_group("Damage")
@export var break_speed := 8.0  ## slower than this and it just bounces
@export var smallest_crater := 0.6
@export var biggest_crater := 1.65

var state := State.HELD
var level: Level
var carrier: Node3D  ## the cat's mouth while stolen
var since_thrown := 0.0
var charge := 0.0
var ice: IceCube  ## what it is frozen into
var wants_home := true  ## rolls towards him when he is close
var in_film := false  ## no ring around it

var _before := Vector3.ZERO
var _smash_wait := 0.0
var _mesh: MeshInstance3D
var _ring: MeshInstance3D
var _trail: MeshInstance3D
var _points: Array[Vector3] = []
var _time := 0.0
var _ghost := 0.0  ## seconds of flying through everything after being called
var _calm := 0.0  ## seconds of lying still after that
var _after: Node3D  ## and it follows whoever called, he may be on a truck


func _ready() -> void:
	mass = 1.6
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	collision_layer = 0b10000
	collision_mask = 0b1011  # room, props, cat
	angular_damp = 1.4
	linear_damp = 0.12
	can_sleep = false
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.42
	mat.friction = 0.7
	physics_material_override = mat
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = RADIUS
	add_child(shape)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox(MODEL), RADIUS * 2.0 / 28.0)
	_mesh.material_override = VoxelBody.MATERIAL
	add_child(_mesh)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.52
	torus.outer_radius = 0.64
	torus.rings = 28
	torus.ring_segments = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.62, 0.2)
	glow.no_depth_test = false
	torus.material = glow
	_ring.mesh = torus
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ring)
	_trail = MeshInstance3D.new()
	_trail.mesh = ImmediateMesh.new()
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var streak := StandardMaterial3D.new()
	streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.vertex_color_use_as_albedo = true
	streak.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = streak
	add_child(_trail)
	hold()


## The same seed with a crack from top to bottom. Who looks very closely sees something green in it.
static func cracked() -> VoxelGrid:
	var g := VoxelGrid.load_vox(MODEL).duplicate_grid()
	var pal := g.palette.duplicate()
	pal[230] = Color8(44, 18, 8).srgb_to_linear()
	pal[231] = Color8(126, 178, 66).srgb_to_linear()
	pal[232] = Color8(222, 170, 116).srgb_to_linear()
	for i in [230, 231, 232]:
		pal[i].a = 0.0
	g.palette = pal
	for y in g.ny:
		var middle := g.nx * 0.5 + 1.6 * sin(y * 0.55) + 0.8 * sin(y * 1.3)
		var wide := 1.35 * sin(PI * clampf((y - 1.0) / (g.ny - 2.0), 0.0, 1.0)) + 0.25
		for x in g.nx:
			var off := absf(x + 0.5 - middle)
			if off > wide + 1.0:
				continue
			for side in 2:  # it goes all the way through
				var deep := 0
				for k in g.nz:
					var z := g.nz - 1 - k if side == 0 else k
					var at := g.index(x, y, z)
					if g.cells[at] == 0:
						continue
					if off > wide:
						g.cells[at] = 232
						break
					deep += 1
					g.cells[at] = 0 if deep < 3 else (231 if side == 0 and y > 9 and y < 15 and off < 0.7 else 230)
					if deep >= 3:
						break
	return g


func crack() -> void:
	_mesh.mesh = VoxelMesher.whole_mesh(cracked(), RADIUS * 2.0 / 28.0)


func _set_physics(on: bool) -> void:
	freeze = not on
	collision_layer = 0b10000 if on else 0
	collision_mask = 0b1011 if on else 0


## Back in the belly.
func hold() -> void:
	if ice:
		break_free()
	state = State.HELD
	carrier = null
	_ghost = 0.0
	visible = false
	_ring.visible = false
	_set_physics(false)


func _release(from: Vector3, velocity: Vector3) -> void:
	state = State.FREE
	carrier = null
	_ghost = 0.0
	_calm = 0.0
	visible = true
	since_thrown = 0.0
	_points.clear()
	_set_physics(true)
	global_position = from
	linear_velocity = velocity
	_before = velocity
	angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	reset_physics_interpolation()


func launch(from: Vector3, velocity: Vector3, power: float) -> void:
	charge = power
	_release(from, velocity)


## Knocked out of the avocado, or dropped by the cat.
func pop(from: Vector3, velocity: Vector3) -> void:
	charge = 0.0
	_release(from, velocity)
	since_thrown = -0.25


func steal(mouth: Node3D) -> void:
	state = State.STOLEN
	carrier = mouth
	_ghost = 0.0
	_set_physics(false)


## Gone. Somebody has it in his cheek.
func swallow() -> void:
	state = State.STOLEN
	carrier = null
	visible = false
	_ghost = 0.0
	_ring.visible = false
	_set_physics(false)


## The freezer got it. From now on it goes where the ice goes.
func freeze_into(cube: IceCube) -> void:
	ice = cube
	state = State.FROZEN
	_ghost = 0.0
	_set_physics(false)


func is_frozen() -> bool:
	return state == State.FROZEN


func break_free() -> void:
	if is_instance_valid(ice):
		ice.shatter()
	ice = null
	if state == State.FROZEN:
		_release(global_position, Vector3.UP * 3.0)


## Hops back to whoever calls it. It ignores obstacles on the way, so it can never get stuck.
func hop_to(who: Node3D) -> void:
	if ice:
		break_free()
	var to := who.global_position + Vector3.UP * 0.8 - global_position
	var time := clampf(to.length() / 13.0, 0.45, 1.2)
	linear_velocity = to / time + Vector3.UP * 0.5 * 24.0 * time
	_before = Vector3.ZERO
	charge = 0.0
	since_thrown = 0.4
	_ghost = time
	_after = who
	collision_layer = 0  # both, or whatever is in the way would still see it coming
	collision_mask = 0
	Sfx.play_at("jump2", global_position, 0.6)


func is_loose() -> bool:
	return state == State.FREE


## Somebody has called it, and it is already in the air.
func is_coming() -> bool:
	return _ghost > 0.0


func can_be_caught() -> bool:
	return state == State.FREE and since_thrown > 0.32


func _physics_process(delta: float) -> void:
	_time += delta
	since_thrown += delta
	_smash_wait -= delta
	match state:
		State.STOLEN:
			if is_instance_valid(carrier):
				global_transform = Transform3D(carrier.global_basis.orthonormalized(), carrier.global_position)
		State.FROZEN:
			if is_instance_valid(ice):
				global_position = ice.global_position
		State.FREE:
			if _ghost > 0.0:
				_ghost -= delta
				if is_instance_valid(_after):
					var left := maxf(_ghost, 0.05)
					linear_velocity = (_after.global_position + Vector3.UP * 0.8 - global_position) / left + Vector3.UP * 12.0 * left
				if _ghost <= 0.0:
					_after = null
					collision_layer = 0b10000
					collision_mask = 0b1011
					_calm = 3.0
			elif _calm > 0.0:  # it stays at his feet, and does not roll off whatever he stands on
				_calm -= delta
				linear_velocity = Vector3(linear_velocity.x * 0.9, linear_velocity.y, linear_velocity.z * 0.9)
				angular_velocity *= 0.9
			var p := global_position
			if level and not level.has_inside(p):
				_release(level.back_inside(p), Vector3.ZERO)
	if not in_film and (state in [State.FREE, State.FROZEN] or (state == State.STOLEN and carrier)):
		_draw_ring()
	else:
		_ring.visible = false


## Runs inside the physics step, so it knows exactly what was hit and how hard.
func _integrate_forces(physics: PhysicsDirectBodyState3D) -> void:
	if state != State.FREE:
		return
	var speed := _before.length()
	for i in physics.get_contact_count():
		var other := physics.get_contact_collider_object(i)
		var at := physics.get_contact_collider_position(i)
		var normal := physics.get_contact_local_normal(i)
		var hard := absf(_before.dot(normal))
		if other and other.has_method("hit_by_seed") and since_thrown < 3.0 and _smash_wait <= 0.0 and speed > 5.0:
			_smash_wait = 0.25
			other.call_deferred("hit_by_seed", at, speed, charge)
			physics.linear_velocity = normal * 5.0 + Vector3.UP * 5.5 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			break
		if other is VoxelBody and hard > 5.0 and _smash_wait <= 0.0:
			(other as VoxelBody).knocked.emit.call_deferred(hard)
		if other is VoxelBody and _smash_wait <= 0.0 and hard > break_speed and speed > break_speed:
			_smash_wait = 0.05
			_smash.call_deferred(at, _before)
			if not (other as VoxelBody).heavy and (other as VoxelBody).anchor != VoxelBody.Anchor.ROOM:
				physics.linear_velocity = _before * 0.72  # straight through the light stuff
			else:
				physics.linear_velocity *= 0.6
			break
		if hard > 2.5 and _smash_wait <= 0.0:
			_smash_wait = 0.08
			Sfx.play_at.call_deferred("seed_hit", at, clampf(hard / 14.0, 0.1, 0.8))
	_before = physics.linear_velocity


func _smash(at: Vector3, velocity: Vector3) -> void:
	var force := clampf((velocity.length() - break_speed) / 27.0, 0.0, 1.0)
	var r := lerpf(smallest_crater, biggest_crater, force)
	var result := VoxelBody.blast(get_tree(), at + velocity.normalized() * r * 0.3, r, velocity.normalized() * lerpf(3.0, 9.0, force), true, force * 7.0)
	get_tree().call_group("camera_shaker", "shake", 0.12 + 0.35 * force)
	smashed.emit(result.count)


func _draw_ring() -> void:
	_ring.visible = true
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 14.0, 0b11)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_y: float = hit.position.y if hit else 0.0
	_ring.global_position = Vector3(global_position.x, floor_y + 0.05, global_position.z)
	var s := 1.0 + sin(_time * 6.0) * 0.16
	_ring.scale = Vector3(s, 0.5, s)


func _process(_delta: float) -> void:
	var im: ImmediateMesh = _trail.mesh
	im.clear_surfaces()
	if state != State.FREE:
		_points.clear()
		return
	_points.push_front(get_global_transform_interpolated().origin)
	if _points.size() > 16:
		_points.pop_back()
	if _points.size() < 3 or linear_velocity.length() < 6.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var along := _points[maxi(i - 1, 0)] - _points[mini(i + 1, _points.size() - 1)]
		var side := along.cross(cam.global_position - _points[i]).normalized()
		var fade := 1.0 - float(i) / _points.size()
		im.surface_set_color(Color(1.0, 0.7, 0.35, fade * 0.55))
		im.surface_add_vertex(_points[i] + side * RADIUS * 0.85 * fade)
		im.surface_set_color(Color(1.0, 0.7, 0.35, fade * 0.55))
		im.surface_add_vertex(_points[i] - side * RADIUS * 0.85 * fade)
	im.surface_end()
