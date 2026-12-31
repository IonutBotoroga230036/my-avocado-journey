@tool
class_name Level
extends Node3D
## What every place in the game has in common: destructible bodies, a size,
## and (for places with a cat) a map of where one can walk.

signal built
signal loot_dropped(what: String, at: Vector3)
signal damaged_anything(b: VoxelBody)

const CAT_HEIGHT := 4.6
const DOORS := ["Door", "HallDoor", "BackDoor", "MomDoor", "LivingDoor", "FrontDoor"]  ## nobody shoots holes in these, there is nothing behind them

var is_built := false
var bodies: Array[VoxelBody] = []
var bounds := AABB(Vector3(-10, 0, -10), Vector3(20, 10, 20))  ## the space inside the walls
var walk := AStarGrid2D.new()
var fat := 1.15  ## half the width of who walks here

var _walk_dirty := false
var _walk_wait := 0.0
var _walks := false


func _ready() -> void:
	await _build()
	is_built = true
	built.emit()


## A big room puts everything in its place here, with a breath in between, see Loading.
func _build() -> void:
	await Loading.breath()


## Comes back when everything stands. That is right away, unless there is a loading screen to look at.
func wait_until_built() -> void:
	if not is_built:
		await built


## The camera stays above this...
func floor_at(_at: Vector3) -> float:
	return bounds.position.y


## ...and below this.
func ceiling_at(_at: Vector3) -> float:
	return bounds.end.y


## The camera may stand almost anywhere, walls are invisible from behind. Only round rooms need more care.
func keep_camera(at: Vector3, _from: Vector3) -> Vector3:
	return at


## True where there are other rooms behind the walls. Then the camera comes closer instead of
## standing in one of them, and only slowly moves away again.
func pulls_camera() -> bool:
	return false


## Is this somewhere between the walls?
func has_inside(at: Vector3) -> bool:
	return bounds.grow(0.6).has_point(at)


## The nearest place that is.
func back_inside(at: Vector3) -> Vector3:
	var inside := bounds.grow(-2.0)
	return at.clamp(inside.position, inside.end)


## True where steps make no sound.
func is_soft(_at: Vector3) -> bool:
	return false


## Where to put someone who fell out of the world.
func safe_place(_near: Vector3) -> Vector3:
	return Vector3.UP


func add_body(b: VoxelBody, parent: Node3D = null) -> VoxelBody:
	bodies.append(b)
	(parent if parent else self as Node3D).add_child(b)
	b.damaged.connect(_on_damaged)
	return b


## Shorthand for a prop made in code instead of placed in the editor.
func make(model: String, at: Vector3, size: float, how := VoxelBody.Anchor.LOOSE, sound := "wood", yaw := 0.0, parent: Node3D = null) -> VoxelBody:
	var b := VoxelBody.new()
	b.kind = sound
	b.exact = model in VoxelProp.ROUND
	b.setup(VoxelGrid.load_vox("res://assets/props/%s.vox" % model).duplicate_grid(), size, how, VoxelProp.PIVOT[how])
	b.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return add_body(b, parent)


# --- building blocks ----------------------------------------------------------------

## `side` is the direction this part is seen from, see VoxelMesher.N.
func _add_room_part(made: Array, at: Vector3, side: int, polish := {}, voxel := 0.15, parent: Node3D = null) -> VoxelBody:
	var b := VoxelBody.new()
	b.kind = "stone"
	b.toughness = 1.25
	b.skip_faces = 1 << (side ^ 1)
	b.flat_side = side
	b.picture = made[1]
	b.polish = polish
	b.setup(made[0], voxel, VoxelBody.Anchor.ROOM)
	b.position = at
	return add_body(b, parent)


## The same for the big ones, and then a breath.
func _add_wall(made: Array, at: Vector3, side: int, polish := {}, voxel := 0.15, parent: Node3D = null) -> VoxelBody:
	var b := _add_room_part(made, at, side, polish, voxel, parent)
	await Loading.breath()
	return b


## A wall is one solid box for whoever runs into it. This makes openings in it, `holes` as in
## HouseWalls.wall(): along the wall, and up.
func _open_up(b: VoxelBody, holes: Array[Rect2i]) -> void:
	var across := b.grid.nx > b.grid.nz
	var long := b.grid.nx if across else b.grid.nz
	var pieces: Array[Rect2i] = []
	var from := 0
	for h in holes:
		pieces.append(Rect2i(from, 0, h.position.x - from, b.grid.ny))
		if h.position.y > 0:
			pieces.append(Rect2i(h.position.x, 0, h.size.x, h.position.y))
		pieces.append(Rect2i(h.position.x, h.end.y, h.size.x, b.grid.ny - h.end.y))
		from = h.end.x
	pieces.append(Rect2i(from, 0, long - from, b.grid.ny))
	var shapes: Array[Shape3D] = []
	var places: Array[Transform3D] = []
	for p in pieces:
		if p.size.x <= 0 or p.size.y <= 0:
			continue
		var box := BoxShape3D.new()
		box.size = (Vector3(p.size.x, p.size.y, 3) if across else Vector3(3, p.size.y, p.size.x)) * b.voxel
		shapes.append(box)
		places.append(Transform3D(Basis.IDENTITY, b.origin + (Vector3(p.position.x, p.position.y, 0) if across else Vector3(0, p.position.y, p.position.x)) * b.voxel + box.size * 0.5))
	b._set_shapes(shapes, places)


func _add_blocker(at: Vector3, size: Vector3) -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	block.collision_layer = 1
	block.add_child(shape)
	block.position = at
	add_child(block)


## Trees and fences outside. Nobody ever gets there, so they are only pictures: model, place, size
## of a voxel, turned by.
func _add_scenery(things: Array) -> void:
	var made := {}  # a fence has six times the same piece
	for t: Array in things:
		made[[t[0], t[2]]] = null
	var kinds := made.keys()
	var files := kinds.map(func(k: Array) -> String: return "res://assets/props/%s.vox" % (k[0] if "/" in k[0] else "fine/" + k[0]))
	await VoxelGrid.load_many(files)
	var grids := files.map(func(f: String) -> VoxelGrid: return VoxelGrid.load_vox(f))
	var ready_ones := []
	ready_ones.resize(kinds.size())
	await Loading.wait_for_group(WorkerThreadPool.add_group_task(func(i: int) -> void:
		ready_ones[i] = VoxelMesher.whole_mesh(grids[i], kinds[i][1]), kinds.size(), -1, true))
	for i in kinds.size():
		made[kinds[i]] = ready_ones[i]
	await Loading.breath()
	for t: Array in things:
		var key := [t[0], t[2]]
		var mi := MeshInstance3D.new()
		mi.mesh = made[key]
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = t[1]
		mi.rotation.y = t[3]
		add_child(mi)


func _flat_box(at: Vector3, size: Vector3, color: Color, unshaded: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	return mi


func _shadow_box(at: Vector3, size: Vector3) -> MeshInstance3D:
	var mi := _flat_box(at, size, Color.BLACK, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return mi


## Swaps every VoxelProp for the real thing.
func build_props() -> void:
	var props := find_children("*", "VoxelProp", true, false)
	for i in props.size():
		var prop: VoxelProp = props[i]
		var b := prop.build()
		prop.queue_free()
		prop.name = prop.name + "Marker"
		add_body(b)
		await Loading.breath(0.30 + 0.35 * i / props.size())


## Everything is meshed in parallel; this waits for the results before the first frame.
func finish_building() -> void:
	for n: String in DOORS:
		if body(n):
			body(n).unbreakable = true
	var list := living_bodies().duplicate()
	for i in list.size():
		while Loading.screen and is_instance_valid(list[i]) and list[i].is_busy():
			await Loading.pause()
		if is_instance_valid(list[i]):
			list[i].finish_job()
		await Loading.breath(0.65 + 0.30 * i / list.size())
	Debris.bounds = AABB(bounds.position, bounds.size + Vector3.UP * 40.0)
	Debris.floors = Callable()


func living_bodies() -> Array[VoxelBody]:
	bodies = bodies.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	return bodies


func body(body_name: String) -> VoxelBody:
	return get_node_or_null(body_name) as VoxelBody


# --- where can the cat walk? --------------------------------------------------

## Call once when a cat lives here.
func start_walk_map() -> void:
	_walks = true
	var lo := Vector2i(ceili(bounds.position.x + 1.0), ceili(bounds.position.z + 1.0))
	var hi := Vector2i(floori(bounds.end.x - 1.0), floori(bounds.end.z - 1.0))
	walk.region = Rect2i(lo, hi - lo + Vector2i.ONE)
	walk.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	walk.update()
	refresh_walk_map()


func _on_damaged(b: VoxelBody, _lost: int) -> void:
	_walk_dirty = true
	damaged_anything.emit(b)
	if not b.ruined and b.anchor != VoxelBody.Anchor.ROOM and b.count < b.start_count * 0.75:
		b.ruined = true
		Stats.add("ruined")
	if b.loot != "" and b.count < b.start_count * 0.8:
		loot_dropped.emit(b.loot, b.global_position + Vector3.UP * 0.8)
		b.loot = ""


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_walk_wait -= delta
	if _walks and _walk_dirty and _walk_wait <= 0.0:
		_walk_dirty = false
		_walk_wait = 0.6
		refresh_walk_map()


func refresh_walk_map() -> void:
	walk.fill_solid_region(walk.region, false)
	for b in living_bodies():
		if b.anchor != VoxelBody.Anchor.FLOOR:
			continue
		for i in range(0, b.boxes.size(), 6):
			var lo := b.origin + Vector3(b.boxes[i], b.boxes[i + 1], b.boxes[i + 2]) * b.voxel
			var box := b.global_transform * AABB(lo, Vector3(b.boxes[i + 3], b.boxes[i + 4], b.boxes[i + 5]) * b.voxel)
			if box.end.y < 0.8 or box.position.y > CAT_HEIGHT:
				continue
			for z in range(ceili(box.position.z - fat), floori(box.end.z + fat) + 1):
				for x in range(ceili(box.position.x - fat), floori(box.end.x + fat) + 1):
					if walk.is_in_boundsv(Vector2i(x, z)):
						walk.set_point_solid(Vector2i(x, z), true)


func is_walkable(at: Vector3) -> bool:
	var c := Vector2i(roundi(at.x), roundi(at.z))
	return walk.is_in_boundsv(c) and not walk.is_point_solid(c)


func nearest_walkable(at: Vector3) -> Vector3:
	var c := Vector2i(clampi(roundi(at.x), walk.region.position.x, walk.region.end.x - 1), clampi(roundi(at.z), walk.region.position.y, walk.region.end.y - 1))
	for r in 18:
		var best := Vector2i.MAX
		for z in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r, c.x + r + 1):
				var p := Vector2i(x, z)
				if maxi(absi(x - c.x), absi(z - c.y)) == r and walk.is_in_boundsv(p) and not walk.is_point_solid(p):
					if best == Vector2i.MAX or Vector2(p).distance_to(Vector2(at.x, at.z)) < Vector2(best).distance_to(Vector2(at.x, at.z)):
						best = p
		if best != Vector2i.MAX:
			return Vector3(best.x, 0, best.y)
	return Vector3(at.x, 0, at.z)


## Next corner on the way from one point to another, around the furniture.
func way_to(from: Vector3, to: Vector3) -> Vector3:
	var a := nearest_walkable(from)
	var b := nearest_walkable(to)
	var path := walk.get_id_path(Vector2i(roundi(a.x), roundi(a.z)), Vector2i(roundi(b.x), roundi(b.z)), true)
	if path.size() < 2:
		return Vector3(to.x, 0, to.z) if path.size() == 1 else b
	# Skip ahead to the farthest corner that can be reached in a straight line.
	var pick := path[1]
	for i in range(mini(path.size() - 1, 9), 0, -1):
		if _clear_line(Vector2(from.x, from.z), Vector2(path[i])):
			pick = path[i]
			break
	return Vector3(pick.x, 0, pick.y)


func _clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 0.5)
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if not walk.is_in_boundsv(c) or walk.is_point_solid(c):
			return false
	return true
