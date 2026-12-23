class_name Glue
extends Toy
## Guacamole. He is old and soft by now, and a bit of him sticks to everything.
##
## Hold the use key and blobs fly out of him. They stick to walls, to furniture and to each other,
## he can stand on them, and loose things stay where they are as long as there is glue on them. It
## costs him freshness, it turns brown, and after a while it crumbles.

const EVERY := 0.085  ## seconds between two blobs
const SPEED := 30.0
const COST := 0.9  ## freshness for one blob
const MOST := 90  ## the oldest one goes first

var blobs: Array[GlueBlob] = []
var used := 0
var pays := true  ## false: it costs nothing, for trying things out

var _wait := 0.0
var _drops: Array = []  ## [mesh, position, speed, seconds] of what is still in the air
var _mesh: Array[Mesh] = []


func _begin() -> void:
	for i in 4:
		var g := VoxelGrid.load_vox("res://assets/props/toys/blob_%d.vox" % i)
		_mesh.append(VoxelMesher.whole_mesh(g, GlueBlob.V))


func buttons(delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	_wait -= delta
	if Input.is_action_pressed("use") and hero.freshness > 4.0:
		var aim := hero.camera_rig.aim_point([hero.get_rid()])
		var to := aim - hero.global_position
		hero._facing = lerp_angle(hero._facing, atan2(-to.x, -to.z), 1.0 - exp(-20.0 * delta))
		if _wait <= 0.0:
			_wait = EVERY
			_spit(aim)
		return false
	return false


func _spit(aim: Vector3) -> void:
	var from := hero.model.belly_position() + hero.facing() * 0.35
	var way := from.direction_to(aim)
	var time := from.distance_to(aim) / SPEED
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh.pick_random()
	mi.material_override = VoxelBody.MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.scale = Vector3.ONE * 0.45
	mi.top_level = true
	add_child(mi)
	mi.global_position = from
	_drops.append([mi, from, way * SPEED + Vector3.UP * 0.5 * 12.0 * time, 2.0])
	used += 1
	if pays:
		hero._change_freshness(-COST, Vector3.ZERO)
	hero.model.squash(0.10)
	Sfx.play_at("squish", from, 0.5, randf_range(0.9, 1.25))


func _physics_process(delta: float) -> void:
	blobs = blobs.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	var space := get_world_3d().direct_space_state
	for d: Array in _drops.duplicate():
		d[3] -= delta
		var speed: Vector3 = d[2]
		speed.y -= 12.0 * delta
		d[2] = speed
		var from: Vector3 = d[1]
		var to := from + speed * delta
		var ray := PhysicsRayQueryParameters3D.create(from, to + speed.normalized() * 0.15, 0b11)
		if hero:
			ray.exclude = [hero.get_rid()]
		var hit := space.intersect_ray(ray)
		if hit:
			_stick(hit)
		if hit or d[3] <= 0.0:
			(d[0] as Node).queue_free()
			_drops.erase(d)
			continue
		d[1] = to
		(d[0] as Node3D).global_position = to
		(d[0] as Node3D).rotation += Vector3(7, 5, 3) * delta


func _stick(hit: Dictionary) -> void:
	var normal: Vector3 = hit.normal
	# From the side it sticks out as far as it can, on a floor it lies flat.
	var out := GlueBlob.SIZE.y * 0.42 if absf(normal.y) > 0.6 else GlueBlob.SIZE.x * 0.44
	var at := (hit.position as Vector3) + normal * out
	# Two in the same place would be a waste, so the new one goes on top or in front.
	for i in 3:
		var there := _blob_at(at)
		if there == null:
			break
		at += normal * out * 0.9
	var b := GlueBlob.new()
	b.mesh = _mesh.pick_random()
	add_child(b)
	b.global_position = at
	b.stick_to(hit.collider)
	blobs.append(b)
	if blobs.size() > MOST:
		blobs[0].crumble()


func _blob_at(at: Vector3) -> GlueBlob:
	for b in blobs:
		if is_instance_valid(b) and b.global_position.distance_squared_to(at) < 0.16:
			return b
	return null
