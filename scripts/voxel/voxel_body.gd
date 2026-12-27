class_name VoxelBody
extends RigidBody3D
## Anything that can be smashed. Furniture is a frozen RigidBody3D that comes alive
## when its support is gone; loose props are normal rigid bodies from the start.

signal damaged(body: VoxelBody, lost: int)
signal yanked  ## pulled by the string
@warning_ignore("unused_signal")
signal stepped_on  ## the avocado stands on it, sent by avocado.gd
signal burst(at: Vector3)  ## a thrown object hit something
@warning_ignore("unused_signal")
signal knocked(speed: float)  ## the seed hit it, sent by seed.gd

enum Anchor { FLOOR, CEILING, BACK, LOOSE, ROOM }

const GROUP := &"voxels"
const MATERIAL := preload("res://shaders/voxel_material.tres")
const PROP_MATERIAL := preload("res://shaders/prop_material.tres")  ## same look, but never blocks the view
const SHINY := {"metal": preload("res://shaders/metal_material.tres"), "glass": preload("res://shaders/glass_material.tres")}
const LAYER_ROOM := 1
const LAYER_PROPS := 2

static var _shape_cache := {}
static var _loose: Array[VoxelBody] = []
static var _left_behind := []  ## [task, job] of bodies that are gone already
static var destroyed_total := 0
static var most_loose := 70  ## more loose things than this, and the smallest one falls apart
static var lowest := -12.0  ## whatever falls deeper than this has left the world

var grid: VoxelGrid
var voxel := 0.15
var origin := Vector3.ZERO  ## local corner of voxel (0, 0, 0)
var anchor := Anchor.FLOOR
var toughness := 1.0  ## 2 = craters half as wide
var exact := false  ## big, round, and somebody walks on it: as many collision boxes as it takes
var unbreakable := false  ## doors, and whatever the story still needs
var heavy := false  ## solid enough to knock a cat silly
var kind := "wood"  ## picks the breaking sound
var loot := ""  ## what falls out when it breaks
var surface := ""  ## "jelly" bounces, "butter" slides
var slick := false  ## hard and smooth: no toothpick sticks in it
var look: ShaderMaterial  ## its own material instead of the usual one
var ruined := false  ## already counted as broken
var missile := false  ## thrown by the cat: bursts on impact
var see_through := false  ## room parts that may fade when they block the view
var count := 0
var start_count := 0
var chunk := 16
var skip_faces := 0  ## see VoxelMesher.build
var flat_side := -1  ## walls and floors only: the direction they are seen from
var picture: ImageTexture  ## and what that side looks like
var polish := {}  ## room parts only: shader settings that make this one different, like a shiny floor
var boxes := PackedInt32Array()  ## current collision boxes, in voxels

var casts_shadow := true  ## off for furniture the sun never reaches, that saves a lot of work

## 1 = the part between the camera and the avocado is invisible. See camera_rig.gd.
var hidden := 0.0:
	set(value):
		if value == hidden:
			return
		hidden = value
		for mi: MeshInstance3D in _meshes.values():
			mi.set_instance_shader_parameter("hide", hidden)

const FLAT := Vector3i(-1, -1, -1)

var _anchors := PackedInt32Array()
var _meshes := {}
var _parts := {}  ## see VoxelJob.parts
var _flat := {}  ## chunks of a wall that are still untouched
var _dirty := {}
var _job: VoxelJob
var _task := -1
var _check_pieces := false  ## something broke, look for parts that should fall
var _flat_material: ShaderMaterial
var _own_material: ShaderMaterial
var _removed_meanwhile := PackedInt32Array()
var _shapes: Array[Shape3D] = []
var _fall_speed := 0.0  ## how fast it was moving just before touching something
var _drop_speed := 0.0  ## same, straight down only
var _chip_wait := 0.0
var _dims: Vector3i
var _wobble: Tween


## Call before adding to the scene. `pivot` is the point of the model that sits on the node:
## (0.5, 0, 0.5) puts it on its feet.
func setup(voxels: VoxelGrid, voxel_size: float, how: Anchor, pivot := Vector3(0.5, 0.0, 0.5)) -> void:
	grid = voxels
	voxel = voxel_size
	anchor = how
	_dims = Vector3i(grid.nx, grid.ny, grid.nz)
	origin = -Vector3(_dims) * voxel * pivot
	count = grid.count()
	start_count = count
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = anchor != Anchor.LOOSE
	collision_layer = LAYER_ROOM if anchor == Anchor.ROOM else LAYER_PROPS
	collision_mask = 0b11011  # room, props, cat, seed. The player pushes props by hand.
	can_sleep = true
	_update_mass()
	match anchor:
		Anchor.FLOOR:
			_collect_anchors(Vector3i(0, 0, 0), Vector3i(_dims.x, 1, _dims.z))
		Anchor.CEILING:
			_collect_anchors(Vector3i(0, _dims.y - 1, 0), _dims)
		Anchor.BACK:
			_collect_anchors(Vector3i(0, 0, 0), Vector3i(_dims.x, _dims.y, 1))
		Anchor.ROOM:
			chunk = 32
			var box := BoxShape3D.new()
			box.size = Vector3(_dims) * voxel
			_set_shapes([box], [Transform3D(Basis.IDENTITY, origin + box.size * 0.5)])
			for z in ceili(float(_dims.z) / chunk):
				for y in ceili(float(_dims.y) / chunk):
					for x in ceili(float(_dims.x) / chunk):
						_dirty[Vector3i(x, y, z)] = true
	add_to_group(GROUP)
	if flat_side >= 0 and picture:
		_flat_material = ShaderMaterial.new()
		_flat_material.shader = preload("res://shaders/flat_voxels.gdshader")
		_flat_material.set_shader_parameter("colors", picture)
		_flat_material.set_shader_parameter("along_u", Vector3(VoxelMesher.U[flat_side]))
		_flat_material.set_shader_parameter("along_v", Vector3(VoxelMesher.V[flat_side]))
	if not polish.is_empty():
		_own_material = MATERIAL.duplicate()
		for key: String in polish:
			_own_material.set_shader_parameter(key, polish[key])
			_flat_material.set_shader_parameter(key, polish[key])
	_start_job(false, true)


func _exit_tree() -> void:
	_loose.erase(self)
	if _task >= 0:
		_left_behind.append([_task, _job])  # nobody waits for a job that nobody needs any more
		_task = -1
		_job = null
	_tidy_up()


static func _tidy_up() -> void:
	for i in range(_left_behind.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_left_behind[i][0]):
			WorkerThreadPool.wait_for_task_completion(_left_behind[i][0])
			_left_behind.remove_at(i)


func _ready() -> void:
	set_physics_process(_task >= 0 or anchor == Anchor.LOOSE)
	if anchor == Anchor.LOOSE:
		_register_loose()


func _register_loose() -> void:
	_loose.append(self)
	if volume() > 1.25:
		contact_monitor = true
		max_contacts_reported = 2
		if not body_entered.is_connected(_on_touched):
			body_entered.connect(_on_touched)
	if _loose.size() > most_loose:
		# Too many pieces lying around: the smallest one quietly falls apart.
		var smallest := _loose[0]
		for b in _loose:
			if b.count < smallest.count and b != self and not b.has_meta("sharp") and not b.unbreakable:
				smallest = b
		if not smallest.has_meta("sharp") and not smallest.unbreakable:
			smallest.crumble.call_deferred()


func _physics_process(delta: float) -> void:
	_fall_speed = lerpf(_fall_speed, linear_velocity.length(), 0.6)
	_drop_speed = lerpf(_drop_speed, maxf(-linear_velocity.y, 0.0), 0.6)
	_chip_wait -= delta
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		finish_job()
	if anchor == Anchor.LOOSE and global_position.y < lowest:
		queue_free()


## Is another thread still at it?
func is_busy() -> bool:
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


## Waits for the running rebuild and shows the result.
func finish_job() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if not _left_behind.is_empty():
		_tidy_up()
	_apply(_job)
	_job = null
	if is_queued_for_deletion():
		return
	if not _dirty.is_empty():
		_start_job(false, false)
	elif _check_pieces:
		_check_pieces = false
		_start_job(true, true)
	elif anchor != Anchor.LOOSE:
		set_physics_process(false)


## First the crater, which has to show up at once. Then, in a second go, everything that
## takes longer: what falls down now, and the new collision boxes.
func _start_job(split: bool, solid: bool) -> void:
	_job = VoxelJob.new()
	_job.cells = grid.cells.duplicate()
	_job.dims = _dims
	_job.palette = grid.palette
	_job.voxel = voxel
	_job.origin = origin
	_job.noise_offset = grid.noise_offset
	_job.chunk = chunk
	_job.dirty = _dirty
	_job.in_one = anchor != Anchor.ROOM
	_job.parts = _parts
	_job.anchors = _anchors
	_job.anchored = anchor != Anchor.LOOSE
	_job.check_topple = anchor == Anchor.FLOOR
	_job.split = split
	_job.want_boxes = solid and anchor != Anchor.ROOM
	_job.skip_faces = skip_faces
	_job.flat_side = flat_side if picture else -1
	_job.min_piece = clampi(int(0.22 / pow(voxel, 3.0)), 12, 200)
	_job.box_limit = 32 if anchor == Anchor.LOOSE else (1600 if exact else 160)
	_dirty = {}
	_removed_meanwhile = PackedInt32Array()
	_task = WorkerThreadPool.add_task(_job.run, true)
	set_physics_process(true)


func _apply(job: VoxelJob) -> void:
	if job.in_one:
		if not job.dirty.is_empty():
			_show_chunk(Vector3i.ZERO, job.mesh)
	else:
		_show_room(job)
	if job.want_boxes:
		_apply_boxes(job.boxes)
	if not job.split:
		return
	if not job.crumbs.is_empty():
		_spray(job.crumbs, Vector3.ZERO, 40)
	# Voxels shot away while the thread was busy must stay gone.
	for i in _removed_meanwhile:
		job.cells[i] = 0
	grid.cells = job.cells
	for piece in job.pieces:
		_drop(piece)
	count = grid.count()
	if count == 0:
		queue_free()
		return
	if anchor == Anchor.LOOSE:
		_update_mass()
		if volume() < 0.28:
			crumble()


func _drop(piece: Dictionary) -> void:
	var b := VoxelBody.new()
	var g: VoxelGrid = piece.grid
	b.grid = g
	b.voxel = voxel
	b.origin = piece.origin
	b.anchor = Anchor.LOOSE
	b._dims = Vector3i(g.nx, g.ny, g.nz)
	b.count = piece.count
	b.start_count = b.count
	b.kind = kind
	b.toughness = toughness
	b.heavy = heavy
	b.collision_layer = LAYER_PROPS
	b.collision_mask = collision_mask
	b._update_mass()
	b._show_chunk(Vector3i.ZERO, piece.mesh)
	b._apply_boxes(piece.boxes)
	b.add_to_group(GROUP)
	var middle := origin + (Vector3(piece.offset) + Vector3(b._dims) * 0.5) * voxel
	b.transform = transform * Transform3D(Basis.IDENTITY, middle)
	b.linear_velocity = linear_velocity + angular_velocity.cross(transform.basis * middle)
	b.angular_velocity = angular_velocity + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
	get_parent().add_child(b)
	b.reset_physics_interpolation()


## Walls and floors: what is untouched is one mesh, every damaged chunk has its own.
func _show_room(job: VoxelJob) -> void:
	var changed := not job.flat.is_empty()
	for key: Vector3i in job.meshes:
		_show_chunk(key, job.meshes[key])
		changed = _flat.erase(key) or changed
	_flat.merge(job.flat, true)
	if changed:
		_show_chunk(FLAT, VoxelMesher.join(_flat.values()))


func _material() -> Material:
	if look:
		return look
	if anchor == Anchor.ROOM and not see_through:
		return _own_material if _own_material else MATERIAL
	return SHINY.get(kind, PROP_MATERIAL)


func _show_chunk(key: Vector3i, arrays: Array) -> void:
	var mi: MeshInstance3D = _meshes.get(key)
	if arrays.is_empty():
		if mi:
			mi.queue_free()
			_meshes.erase(key)
		return
	if mi == null:
		mi = MeshInstance3D.new()
		mi.material_override = _material()
		if anchor == Anchor.ROOM or not casts_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_meshes[key] = mi
		if hidden > 0.0:
			mi.set_instance_shader_parameter("hide", hidden)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = mesh
	if key == FLAT:
		mi.material_override = _flat_material


func _apply_boxes(list: PackedInt32Array) -> void:
	boxes = list
	var shapes: Array[Shape3D] = []
	var places: Array[Transform3D] = []
	for i in range(0, boxes.size(), 6):
		var size := Vector3i(boxes[i + 3], boxes[i + 4], boxes[i + 5])
		var key := Vector4(size.x, size.y, size.z, voxel)
		var shape: BoxShape3D = _shape_cache.get(key)
		if shape == null:
			shape = BoxShape3D.new()
			shape.size = Vector3(size) * voxel
			shape.margin = 0.02
			_shape_cache[key] = shape
		shapes.append(shape)
		places.append(Transform3D(Basis.IDENTITY, origin + (Vector3(boxes[i], boxes[i + 1], boxes[i + 2]) + Vector3(size) * 0.5) * voxel))
	_set_shapes(shapes, places)


func _set_shapes(shapes: Array[Shape3D], places: Array[Transform3D]) -> void:
	var rid := get_rid()
	PhysicsServer3D.body_clear_shapes(rid)
	for i in shapes.size():
		PhysicsServer3D.body_add_shape(rid, shapes[i].get_rid(), places[i])
	_shapes = shapes


func _collect_anchors(from: Vector3i, to: Vector3i) -> void:
	for z in range(from.z, to.z):
		for y in range(from.y, to.y):
			for x in range(from.x, to.x):
				var i := grid.index(x, y, z)
				if grid.cells[i] != 0:
					_anchors.append(i)


## How much of it there is, whatever the size of its voxels. An avocado is about 1.
func volume() -> float:
	return count * voxel * voxel * voxel


func _update_mass() -> void:
	mass = clampf(volume() * 1.1, 0.15, 60.0)


## True when there is no voxel at this place any more.
func is_empty_at(at: Vector3) -> bool:
	if grid == null:
		return true
	var p := Vector3i(((global_transform.affine_inverse() * at - origin) / voxel).floor())
	for d: Vector3i in [Vector3i.ZERO, Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var q := p + d
		if q.x >= 0 and q.y >= 0 and q.z >= 0 and q.x < _dims.x and q.y < _dims.y and q.z < _dims.z and grid.cells[grid.index(q.x, q.y, q.z)] != 0:
			return false
	return true


## Jelly.
func wobble(strength := 1.0) -> void:
	if _wobble:
		_wobble.kill()
	_wobble = create_tween()
	var foot := origin.y
	_wobble.tween_method(func(t: float) -> void:
		var s := sin(t * 21.0) * exp(-t * 4.0) * 0.28 * strength
		for mi: MeshInstance3D in _meshes.values():
			mi.scale = Vector3(1.0 + s * 0.5, 1.0 - s, 1.0 + s * 0.5)
			mi.position.y = foot * s, 0.0, 1.2, 1.2)


## True when a ball touches this object's bounding box.
func near(center: Vector3, radius: float) -> bool:
	var p := global_transform.affine_inverse() * center - origin
	var size := Vector3(_dims) * voxel
	return p.distance_squared_to(p.clamp(Vector3.ZERO, size)) <= radius * radius


## Bites a ball out of the object. Returns how many voxels were destroyed.
func carve(center: Vector3, radius: float, push := Vector3.ZERO, max_debris := 60) -> int:
	if grid == null or unbreakable or is_queued_for_deletion():
		return 0
	var r := radius / toughness / voxel
	var c := (global_transform.affine_inverse() * center - origin) / voxel
	var from := Vector3i((c - Vector3.ONE * r).floor()).max(Vector3i.ZERO)
	var to := (Vector3i((c + Vector3.ONE * r).ceil()) + Vector3i.ONE).min(_dims)
	if from.x >= to.x or from.y >= to.y or from.z >= to.z:
		return 0
	var cells := grid.cells
	var hit := PackedInt32Array()
	var lo := to
	var hi := from
	var r2 := r * r
	for z in range(from.z, to.z):
		var dz := z + 0.5 - c.z
		for y in range(from.y, to.y):
			var dy := y + 0.5 - c.y
			var rest := r2 * 1.2 - dz * dz - dy * dy
			if rest <= 0.0:
				continue
			var i := grid.index(from.x, y, z)
			for x in range(from.x, to.x):
				var v := cells[i]
				if v != 0 and v < VoxelGrid.SOLID_FROM:
					var dx := x + 0.5 - c.x
					# A bit of randomness gives broken, jagged edges.
					if dx * dx + dy * dy + dz * dz <= r2 * randf_range(0.7, 1.2):
						hit.append(i)
						lo = lo.min(Vector3i(x, y, z))
						hi = hi.max(Vector3i(x, y, z))
				i += 1
	if hit.is_empty():
		return 0
	_spray(hit, push, max_debris if voxel > 0.2 else max_debris * 3 / 2)
	for i in hit:
		grid.cells[i] = 0
	if _task >= 0:
		_removed_meanwhile.append_array(hit)
	count -= hit.size()
	destroyed_total += hit.size()
	# Rebuild the touched chunks, plus neighbours that share a face.
	var a := (lo - Vector3i.ONE).max(Vector3i.ZERO) / chunk
	var b := (hi + Vector3i.ONE).min(_dims - Vector3i.ONE) / chunk
	for z in range(a.z, b.z + 1):
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				_dirty[Vector3i(x, y, z)] = true
	damaged.emit(self, hit.size())
	if anchor == Anchor.LOOSE:
		sleeping = false
		if push != Vector3.ZERO:
			apply_impulse(push * minf(mass, 6.0) * 0.5, center - global_position)
		if volume() < 0.28 or count < start_count * 0.12:
			crumble()
			return hit.size()
	_check_pieces = anchor != Anchor.ROOM
	if _task < 0:
		_start_job(false, false)
	return hit.size()


## Takes these voxels away, without any crumbs. For a clean cut.
func take_out(gone: PackedInt32Array) -> void:
	if gone.is_empty() or is_queued_for_deletion():
		return
	for i in gone:
		grid.cells[i] = 0
	if _task >= 0:
		_removed_meanwhile.append_array(gone)
	count -= gone.size()
	_dirty[Vector3i.ZERO] = true
	damaged.emit(self, gone.size())
	if count <= 0:
		queue_free()
	elif _task < 0:
		_start_job(false, true)


## Falls apart completely.
func crumble() -> void:
	if is_queued_for_deletion() or grid == null:
		return
	var all := PackedInt32Array()
	for i in grid.cells.size():
		if grid.cells[i] != 0:
			all.append(i)
	_spray(all, linear_velocity * 0.3, 70)
	destroyed_total += all.size()
	count = 0
	damaged.emit(self, all.size())
	queue_free()


## Throws a sample of the given voxels into the air as debris.
func _spray(indices: PackedInt32Array, push: Vector3, limit: int) -> void:
	var cells := grid.cells
	var step := maxi(1, ceili(float(indices.size()) / limit))
	var sxy := grid.sx * grid.sy
	var xf := global_transform
	for k in range(randi() % step, indices.size(), step):
		var i := indices[k]
		var p := Vector3(i % grid.sx - 0.5, (i % sxy) / grid.sx - 0.5, i / sxy - 0.5)
		var v := cells[i]
		if v == 0:
			continue
		Debris.add(xf * (origin + p * voxel), push, grid.palette[v], voxel)


## Pulled by the string. Small things fly, big things get dragged and tip over.
func yank(to: Vector3) -> void:
	var way := to - global_position
	var ease_of := clampf(11.0 / mass, 0.38, 1.0)
	sleeping = false
	linear_velocity = (way.normalized() * clampf(way.length() * 2.2, 6.0, 17.0) + Vector3.UP * 4.5) * ease_of
	if ease_of < 1.0:
		angular_velocity += Vector3.UP.cross(way.normalized()) * 2.2
	yanked.emit()


## Turns it into something that bursts on the next thing it hits.
func arm() -> void:
	missile = true
	contact_monitor = true
	max_contacts_reported = 2
	if not body_entered.is_connected(_on_touched):
		body_entered.connect(_on_touched)


func explode() -> void:
	if not missile or is_queued_for_deletion():
		return
	missile = false
	Sfx.play_at(kind, global_position, 1.0)
	burst.emit(global_position)
	crumble.call_deferred()


static func loose_ones() -> Array[VoxelBody]:
	return _loose


func _on_touched(other: Node) -> void:
	if missile:
		if not other is Cat and linear_velocity.length() > 2.0:
			explode()
		return
	if _drop_speed > 6.0 and other.has_method("hit_by_falling"):
		other.hit_by_falling(self)
	# Heavy falls chip pieces off, so a dropped table doesn't land like a toy brick.
	if _chip_wait > 0.0 or _fall_speed < 7.0 or _task >= 0:
		return
	if other is VoxelBody and (other as VoxelBody).anchor == Anchor.LOOSE and absf((other as VoxelBody)._fall_speed - _fall_speed) < 4.0:
		return  # two pieces falling side by side, not a crash
	_chip_wait = 0.35
	var at := global_position + linear_velocity.normalized() * Vector3(_dims).length() * voxel * 0.25
	var down := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 6.0, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(down)
	if floor_hit:
		at = Vector3(global_position.x, floor_hit.position.y, global_position.z)
	Sfx.play_at(kind, at, clampf(_fall_speed / 16.0, 0.3, 1.0))
	carve(at, clampf(_fall_speed * 0.07, 0.4, 0.9), Vector3.UP * 2.0, 24)


## Bites into everything near a point. Returns {count, heavy}: voxels destroyed in total,
## and how much of solid furniture (as a volume).
static func blast(tree: SceneTree, center: Vector3, radius: float, push: Vector3, include_room := true, knock := 0.0) -> Dictionary:
	var total := 0
	var solid := 0.0
	var loudest: VoxelBody = null
	var most := 0.0
	var withstood := false
	for b: VoxelBody in tree.get_nodes_in_group(GROUP):
		if b.anchor == Anchor.ROOM and not include_room:
			continue
		if not b.near(center, radius):
			continue
		withstood = withstood or b.unbreakable
		var n := b.carve(center, radius, push)
		total += n
		if b.heavy or b.anchor == Anchor.ROOM:
			solid += n * pow(b.voxel, 3.0)
		if n * pow(b.voxel, 3.0) > most:
			most = n * pow(b.voxel, 3.0)
			loudest = b
	if knock > 0.0:
		for b: VoxelBody in _loose.duplicate():
			if is_instance_valid(b) and not b.freeze:
				var away := b.global_position - center
				var reach := radius * 2.4
				if away.length() < reach:
					b.sleeping = false
					b.apply_central_impulse((away.normalized() + Vector3.UP * 0.6) * knock * b.mass * (1.0 - away.length() / reach))
	if loudest:
		Sfx.play_at(loudest.kind, center, clampf(most / 3.0, 0.35, 1.0))
	elif withstood:  # not a scratch, and he should notice
		Sfx.play_at("clunk", center, 0.5, 1.5)
		Debris.puff(center, Color("e9e2d2"), 5, 0.06, 2.6)
	return {"count": total, "heavy": solid}


## How many voxels were destroyed since the last time someone asked.
static func take_total() -> int:
	var n := destroyed_total
	destroyed_total = 0
	return n


static func forget_everything() -> void:
	_loose.clear()
	destroyed_total = 0
