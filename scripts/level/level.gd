@tool
class_name Level
extends Node3D
## What every place in the game has in common: destructible bodies, a size,
## and (for places with a cat) a map of where one can walk.

signal loot_dropped(what: String, at: Vector3)
signal damaged_anything(b: VoxelBody)

const CAT_HEIGHT := 4.6

var bodies: Array[VoxelBody] = []
var bounds := AABB(Vector3(-10, 0, -10), Vector3(20, 10, 20))  ## the space inside the walls
var walk := AStarGrid2D.new()

var _walk_dirty := false
var _walk_wait := 0.0
var _walks := false


## The camera stays above this...
func floor_at(_at: Vector3) -> float:
	return bounds.position.y


## ...and below this.
func ceiling_at(_at: Vector3) -> float:
	return bounds.end.y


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


func _add_blocker(at: Vector3, size: Vector3) -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	block.collision_layer = 1
	block.add_child(shape)
	block.position = at
	add_child(block)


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
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		var b := prop.build()
		prop.queue_free()
		prop.name = prop.name + "Marker"
		add_body(b)


## Everything is meshed in parallel; this waits for the results before the first frame.
func finish_building() -> void:
	for b in bodies:
		b.finish_job()
	Debris.bounds = AABB(bounds.position, bounds.size + Vector3.UP * 40.0)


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
	const FAT := 1.15  # half the width of a cat
	walk.fill_solid_region(walk.region, false)
	for b in living_bodies():
		if b.anchor != VoxelBody.Anchor.FLOOR:
			continue
		for i in range(0, b.boxes.size(), 6):
			var lo := b.origin + Vector3(b.boxes[i], b.boxes[i + 1], b.boxes[i + 2]) * b.voxel
			var box := b.global_transform * AABB(lo, Vector3(b.boxes[i + 3], b.boxes[i + 4], b.boxes[i + 5]) * b.voxel)
			if box.end.y < 0.8 or box.position.y > CAT_HEIGHT:
				continue
			for z in range(ceili(box.position.z - FAT), floori(box.end.z + FAT) + 1):
				for x in range(ceili(box.position.x - FAT), floori(box.end.x + FAT) + 1):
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
