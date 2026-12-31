class_name Glue
extends Toy
## Guacamole. He is old and soft by now, and a bit of him sticks to everything.
##
## Hold the use key and blobs fly out of him. They stick to walls, to furniture and to each other,
## he can stand on them, and loose things stay where they are as long as there is glue on them. It
## costs him freshness, it turns brown, and after a while it crumbles.

signal stuck(at: Vector3, on: Object)  ## another blob, and what it holds on to
signal dry  ## he tried, and there was nothing left
signal swapped  ## the other key

const EVERY := 0.085  ## seconds between two blobs
const SPEED := 30.0
const COST := 0.9  ## freshness for one blob
const MOST := 90  ## the oldest one goes first
const CLIMB := 5.4  ## how fast he goes up on it

var blobs: Array[GlueBlob] = []
var used := 0
var pays := true  ## false: it costs nothing, for trying things out
var cost := COST
var life := GlueBlob.LIFE
var least := 4.0  ## he keeps this much for himself
var on := true  ## false: not now
var spots: Array[GlueSpot] = []  ## places where it is needed. There it holds for good
var idle := 9.0  ## seconds since the last blob
var paints := false  ## on a wall it grows up instead of out, on a floor it gets wider, and he sticks to it himself
var holding := false  ## he hangs on a wall full of glue

var _wait := 0.0
var _drops: Array = []  ## [mesh, position, speed, seconds left, seconds until it is there, where that is] of what is still in the air
var _mesh: Array[Mesh] = []
var _let_go := 0.0  ## seconds in which he does not stick to anything
var _jump_off := false
var _squish := 0.0


func _begin() -> void:
	for i in 4:
		var g := VoxelGrid.load_vox("res://assets/props/toys/blob_%d.vox" % i)
		_mesh.append(VoxelMesher.whole_mesh(g, GlueBlob.V))


func buttons(delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	_wait -= delta
	if holding and Input.is_action_just_pressed("jump"):
		_jump_off = true
		return true
	if hero.has_seed or not on:  # it comes out of the hole in his belly, so there must be nothing in it
		return false
	if Input.is_action_pressed("use") and hero.freshness <= least:
		if _wait <= 0.0:
			_wait = 0.5
			hero.model.squash(0.16)
			Sfx.play_at("squish", hero.model.belly_position(), 0.4, 1.9)
			dry.emit()
		return false
	if Input.is_action_pressed("use"):
		var aim := hero.camera_rig.aim_point([hero.get_rid()])
		var to := aim - hero.global_position
		hero._facing = lerp_angle(hero._facing, atan2(-to.x, -to.z), 1.0 - exp(-20.0 * delta))
		if _wait <= 0.0:
			_wait = EVERY
			_spit(aim)
		return false
	return false


## What the crosshair is on.
func _aim() -> Dictionary:
	var eye := hero.camera_rig
	var far := eye.camera.global_position - eye.camera.global_basis.z * 60.0
	var ray := PhysicsRayQueryParameters3D.create(eye.look_from(), far, 0b11, [hero.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)


## Whoever looks at a ring hits it, even when there is nothing but sky behind it.
func _spot_in_sight(hit: Dictionary) -> GlueSpot:
	var cam := hero.camera_rig.camera
	var from := cam.global_position
	var way := -cam.global_basis.z
	for s in spots:
		if not is_instance_valid(s) or not s.open or not s.is_visible_in_tree():
			continue
		var along := (s.global_position - from).dot(way)
		if along < 0.5 or along > 30.0 or (from + way * along).distance_to(s.global_position) > s.radius * 0.8:
			continue
		if hit.is_empty() or from.distance_to(hit.position) > along - 1.6:
			return s
	return null


func _spit(aim: Vector3) -> void:
	var from := hero.model.belly_position() + hero.facing() * 0.35
	var hit := _aim()
	var ring := _spot_in_sight(hit)
	if ring:
		aim = ring.global_position
		hit = {"collider": null, "position": aim}
	elif hit:
		aim = hit.position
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
	# It lands where the crosshair is. If it hit everything on its way there, a step on the wall next to
	# him would always end up right above his head.
	_drops.append([mi, from, way * SPEED + Vector3.UP * 0.5 * 12.0 * time, 2.0, time, hit])
	used += 1
	idle = 0.0
	Stats.add("glued")
	if pays:
		hero._change_freshness(-cost, Vector3.ZERO)
	hero.model.squash(0.10)
	Sfx.play_at("squish", from, 0.5, randf_range(0.9, 1.25))


func swap() -> void:
	swapped.emit()


func _physics_process(delta: float) -> void:
	idle += delta
	blobs = blobs.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	var space := get_world_3d().direct_space_state
	for d: Array in _drops.duplicate():
		d[3] -= delta
		d[4] -= delta
		var speed: Vector3 = d[2]
		speed.y -= 12.0 * delta
		d[2] = speed
		var from: Vector3 = d[1]
		var to := from + speed * delta
		var spot := _spot_at(to)
		if spot:  # exactly where it is needed
			_mend(spot)
			(d[0] as Node).queue_free()
			_drops.erase(d)
			continue
		var ray := PhysicsRayQueryParameters3D.create(from, to + speed.normalized() * 0.15, 0b11)
		if hero:
			ray.exclude = [hero.get_rid()]
		var hit: Dictionary = d[5]
		if hit.is_empty():
			hit = space.intersect_ray(ray)
		elif d[4] > 0.0:
			hit = {}
		if hit and is_instance_valid(hit.collider):
			_stick(hit)
		if hit or d[3] <= 0.0:
			(d[0] as Node).queue_free()
			_drops.erase(d)
			continue
		d[1] = to
		(d[0] as Node3D).global_position = to
		(d[0] as Node3D).rotation += Vector3(7, 5, 3) * delta


func _spot_at(at: Vector3) -> GlueSpot:
	for s in spots:
		if is_instance_valid(s) and s.open and s.is_visible_in_tree() and s.global_position.distance_to(at) < s.radius * 0.66:
			return s
	return null


## Whatever flies through the ring stays in the ring.
func _mend(spot: GlueSpot) -> void:
	var b := GlueBlob.new()
	b.mesh = _mesh.pick_random()
	b.big = spot.blob_size
	b.life = life
	add_child(b)
	b.global_position = spot.next_place()
	b.collision_layer = 0  # the next one has to get past it
	spot.take(b)
	stuck.emit(b.global_position, spot)


## Where the next one goes when there is one already: on a wall it is always a bit higher up, so whoever
## holds the key gets a way up, and on a floor it is a puddle that gets wider.
func _free_place(hit: Dictionary) -> Dictionary:
	var at: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	if hit.collider is GlueBlob and (hit.collider as GlueBlob).normal != Vector3.ZERO:
		at = (hit.collider as GlueBlob).root
		normal = (hit.collider as GlueBlob).normal
	elif not _root_at(at):
		return hit
	var flat := absf(normal.y) > 0.6
	var up := (Vector3.UP - normal * normal.y).normalized() if not flat else Vector3.ZERO
	var skip: Array[RID] = []
	if hero:
		skip.append(hero.get_rid())
	for b in blobs:
		if is_instance_valid(b):
			skip.append(b.get_rid())
	var side := normal.cross(up)
	var missed := 0
	for i in range(1, 19 if flat else 23):
		var p := at + (Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.62 * sqrt(float(i)) if flat else up * 0.58 * i)
		if _root_at(p):
			missed = 0
			continue
		for aside: float in ([0.0] if flat else [0.0, 0.3, -0.3]):  # bark has grooves
			var q := p + side * aside
			# Whatever sticks out gets in its way, and then it grows over that, like ivy.
			var ray := PhysicsRayQueryParameters3D.create(q + normal * (1.2 if flat else 3.0), q - normal * 1.4, 0b11, skip)
			var there := get_world_3d().direct_space_state.intersect_ray(ray)
			if there and (there.normal as Vector3).dot(normal) > 0.4 and not _root_at(there.position):
				return there
		missed += 1
		if missed > 2 and not flat:
			break  # the wall ends here
	return {}


func _root_at(at: Vector3) -> bool:
	for b in blobs:
		if is_instance_valid(b) and b.normal != Vector3.ZERO and b.root.distance_squared_to(at) < 0.22:
			return true
	return false


func _stick(hit: Dictionary) -> void:
	if paints:
		var free := _free_place(hit)
		if free:
			_put(free)
			return
	var normal: Vector3 = hit.normal
	if hero:  # not so close that it would push him away
		var gap: Vector3 = (hit.position as Vector3) - hero.global_position
		if Vector2(gap.x, gap.z).length() < 1.25 and gap.y > -0.2 and gap.y < 2.1:
			Debris.puff(hit.position, Color8(158, 190, 84), 5, 0.09, 2.0)
			Sfx.play_at("splat", hit.position, 0.25, 1.5)
			return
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
	b.life = life
	add_child(b)
	b.global_position = at
	b.stick_to(hit.collider)
	for spot in spots:
		if is_instance_valid(spot) and spot.wants(at):
			spot.take(b)
			break
	stuck.emit(at, hit.collider)
	if b.forever:
		return
	blobs.append(b)
	if blobs.size() > MOST:
		blobs[0].crumble()


## So many are lying around here, and they still stick.
func count_near(at: Vector3, r: float, fresh := true) -> int:
	var n := 0
	for b in blobs:
		if is_instance_valid(b) and (b.is_fresh() or not fresh) and b.global_position.distance_to(at) < r:
			n += 1
	return n


## Right onto it, flat, and without anything in between.
func _put(hit: Dictionary) -> void:
	var b := GlueBlob.new()
	b.mesh = _mesh.pick_random()
	b.life = life
	b.normal = hit.normal
	b.root = hit.position
	add_child(b)
	b.global_position = b.root + b.normal * (0.26 if b.is_on_wall() else GlueBlob.SIZE.y * 0.42)
	b.stick_to(hit.collider)
	for spot in spots:
		if is_instance_valid(spot) and spot.wants(b.global_position):
			spot.take(b)
			break
	stuck.emit(b.global_position, hit.collider)
	if b.forever:
		return
	blobs.append(b)
	if blobs.size() > MOST:
		blobs[0].crumble()


# --- he sticks to it, too --------------------------------------------------------------------------

## The glue on the wall in front of him. `way` is where he wants to go; when that is nowhere, he stays where he is.
func _wall_near(way: Vector3) -> GlueBlob:
	var mid := hero.global_position + Vector3.UP * 0.85
	var best: GlueBlob = null
	var near := 1.8 if holding else 1.4
	for b in blobs:
		if not is_instance_valid(b) or not b.is_on_wall():
			continue
		var to := b.root - mid
		if absf(to.y) > 1.1:
			continue
		to.y = 0.0
		if to.length() < near and (holding or way.dot(-b.normal) > 0.35):
			near = to.length()
			best = b
	return best


func moves_him(delta: float, wish: Vector3) -> bool:
	_let_go -= delta
	if not paints or _let_go > 0.0 or not hero.controllable:
		_hold(false)
		return false
	var b := _wall_near(wish)
	var into := -b.normal * Vector3(1, 0, 1) if b else Vector3.ZERO
	var toward := wish.dot(into)
	if b == null or (hero.is_on_floor() and toward < 0.35 and not holding) or toward < -0.5:
		if holding:
			_let_go = 0.25
			hero._jumps = 1
		_hold(false)
		return false
	if holding and hero.is_on_floor() and toward < 0.35:
		_hold(false)
		return false
	_hold(true)
	if _jump_off:  # off it, with a hop
		_jump_off = false
		hero._jumps = 1
		hero.velocity = Vector3.UP * 9.8 + (wish * 4.0 if toward < 0.3 else into * 2.5)
		_let_go = 0.28
		_hold(false)
		hero.model.squash(-0.3)
		Sfx.play("jump", 0.7)
		return false
	var aside := wish - into * toward
	var off := (b.root - hero.global_position) * Vector3(1, 0, 1)
	off -= into * off.dot(into)
	# He stays on it unless he really wants to go sideways.
	var go := into * 2.4 + (aside * 4.0 if aside.length() > 0.55 else (off * 6.0).limit_length(4.0))
	if toward > 0.3:
		go.y = CLIMB
		_squish -= delta
		if _squish < 0.0:
			_squish = 0.24
			hero.model.squash(0.10)
			Sfx.play_at("squish", hero.global_position, 0.35, randf_range(1.0, 1.3))
	else:  # and very slowly he comes off again
		go.y = -0.8
	var before := hero.global_position.y
	hero.velocity = go
	hero.move_and_slide()
	if toward > 0.3 and hero.global_position.y - before < CLIMB * delta * 0.4:
		if _up_through(into):
			return true
		var out := -into * 0.2
		if not hero.test_move(hero.global_transform, out):  # around whatever sticks out
			hero.global_position += out
			hero.move_and_collide(Vector3.UP * CLIMB * delta)
	hero._facing = lerp_angle(hero._facing, atan2(-into.x, -into.z), 1.0 - exp(-14.0 * delta))
	if toward > 0.3:
		if hero.try_climb(into):
			_hold(false)
			return true
		if not _is_more_above():
			hero.velocity = Vector3.UP * 9.8 + into * 3.0
			hero._jumps = 0
			hero._reach_for = into
			hero._reach_time = 0.5
			_let_go = 0.30
			_hold(false)
			Sfx.play("jump", 0.6, 1.1)
	hero._after_move(delta, wish, Vector3.ZERO)
	return true


## There is a plank right above him. Whoever climbs up below it wants to be on top of it, so that is where he goes.
func _up_through(into: Vector3) -> bool:
	var beside := into.cross(Vector3.UP)
	for aside: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]:
		for out: float in [0.5, 1.0, 1.5]:
			var p := hero.global_position - into * out + beside * aside
			var stand := hero._top_at(p + Vector3.UP * 4.6, p + Vector3.UP * 1.5, -into)
			if stand != Vector3.INF and hero.climb_to(stand, into):
				_hold(false)
				return true
	return false


func _is_more_above() -> bool:
	var at := hero.global_position
	for b in blobs:
		if is_instance_valid(b) and b.is_on_wall() and b.root.y > at.y + 0.7 and b.root.y < at.y + 2.4 and Vector2(b.root.x - at.x, b.root.z - at.z).length() < 1.6:
			return true
	return false


func _hold(on_wall: bool) -> void:
	if holding == on_wall:
		return
	holding = on_wall
	hero.arms_up = on_wall
	if on_wall:
		Sfx.play_at("splat", hero.global_position, 0.5, 0.9)


func _blob_at(at: Vector3) -> GlueBlob:
	for b in blobs:
		if is_instance_valid(b) and b.global_position.distance_squared_to(at) < 0.16:
			return b
	return null
