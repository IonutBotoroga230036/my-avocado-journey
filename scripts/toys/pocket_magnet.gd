class_name PocketMagnet
extends PocketItem
## A fridge magnet, with a fridge. He walks up anything made of metal, belly first.
##
## Hold the use key: loose metal comes to him and circles over his head. What is too big to come to
## him pulls him over instead. Let go, and everything flies where he looks. Cutlery sticks in wood
## and plaster, and then it is a ladder.

const NEARLY := 0.9954  ## five and a half degrees next to it still counts
const REACH := 19.0  ## how far away he feels metal
const MOST := 24  ## things he can hold at once
const CRAWL := 7.5  ## how fast he walks up a fridge
const FLIGHT := 24.0  ## how fast a fridge pulls him
const FLING := 36.0
const RUNG := 2.0  ## how far apart sharp things stick, that is about one jump

var wants_to_fly := false  ## small things in front of a big one do not count right now

var _wall := Vector3.ZERO  ## which way the metal looks that he sticks to, ZERO when there is none
var _apart := 0.0  ## seconds until he can stick to something again
var _flying_to := Vector3.INF  ## the big thing that pulls him
var _in_air := 0.0  ## seconds of flying there
var _on := false
var _pulled: Array[VoxelBody] = []
var _waiting: Array[VoxelBody] = []  ## one after the other, that sounds better
var _thrown: Array = []  ## [what, seconds]
var _search := 0.0
var _next := 0.0
var _time := 0.0
var _hum: AudioStreamPlayer3D
var _climber: Avocado  ## stays the same when he puts the magnet down
var _rungs: Array[VoxelBody] = []  ## what sticks in the walls


func _init() -> void:
	title = "Fridge magnet"
	model = "res://assets/props/toys/magnet.vox"
	small = 0.021
	big = 0.032
	turn = Vector3(0, 0, PI)
	sticks_out = 0.10
	returns = true
	keys = ["Walk against the fridge", "Hold {use} Pull metal, let go", "Aim at something big, hold {use}"]


func _start() -> void:
	_climber = hero
	_hum = Sfx.ambience("fridge_hum", hero, hero.global_position, 0.01, 6.0)


func _stop() -> void:
	_leave_wall()
	_flying_to = Vector3.INF
	_on = false
	for b in _pulled:
		_let_be(b)
	_pulled.clear()
	if is_instance_valid(_hum):
		_hum.queue_free()


static func is_metal(b: VoxelBody) -> bool:
	return b != null and b.kind == "metal"


## Too big or too firmly attached to come to him.
static func is_big(b: VoxelBody) -> bool:
	return is_metal(b) and (b.anchor != VoxelBody.Anchor.LOOSE or b.mass > 30.0) and not b.has_meta("stuck")


func buttons(delta: float, _wish: Vector3, on_floor: bool) -> bool:
	if _wall != Vector3.ZERO and Input.is_action_just_pressed("jump"):
		var away := _wall
		_leave_wall(0.3)
		hero.velocity = away * 7.5 + Vector3.UP * 9.0
		hero._jumps = 1
		Sfx.play("jump", 0.7)
		return true
	if Input.is_action_just_pressed("use"):
		_on = true
		_search = 0.0
		var there := could_fly_to()
		if there != Vector3.INF:
			_flying_to = there
			_in_air = 0.0
			_leave_wall()
			Sfx.play("whoosh", 0.7, 1.2)
	if _on and not Input.is_action_pressed("use"):
		_on = false
		_flying_to = Vector3.INF
		_waiting.append_array(_pulled)
		_pulled.clear()
		_next = 0.0
	if _on and _flying_to == Vector3.INF:
		_pull(delta)
	return not on_floor and _flying_to != Vector3.INF


func power(delta: float) -> void:
	_time += delta
	_apart -= delta
	if is_instance_valid(_hum):
		_hum.volume_db = linear_to_db(move_toward(db_to_linear(_hum.volume_db), 0.9 if _on else 0.01, delta * 3.0))
		_hum.pitch_scale = 1.5 + 0.04 * _pulled.size()


## Goes on when he has already put it down: what is in the air stays in the air.
func _physics_process(delta: float) -> void:
	super(delta)
	_next -= delta
	while _next <= 0.0 and not _waiting.is_empty():
		_next = 0.07  # slow enough to move your eyes in the meantime: that makes a ladder
		var b: Variant = _waiting.pop_front()
		if is_instance_valid(b):
			_fling(b)
	_watch_thrown(delta)
	_watch_rungs()


## A ladder of tacks. Every one of them gets a small invisible step that is only there for him, and
## only from above: he can jump up through it and stand on it. Without that the next one would
## always be right above his head.
func _watch_rungs() -> void:
	if not is_instance_valid(_climber):
		return
	_rungs = _rungs.filter(func(b: Variant) -> bool: return is_instance_valid(b) and (b as Node).has_meta("stuck"))
	_climber.rungs.clear()
	for b in _rungs:
		var stair: StaticBody3D = b.get_meta("stair")
		_climber.rungs.append(stair)
		var above := _climber.global_position.y > stair.global_position.y - 0.12
		if above == bool(stair.get_meta("solid")):
			continue
		stair.set_meta("solid", above)
		if above:
			_climber.remove_collision_exception_with(stair)
		else:
			_climber.add_collision_exception_with(stair)


## `out` is where the wall looks.
func _add_stair(b: VoxelBody, at: Vector3, out: Vector3) -> void:
	out.y = 0.0
	if out.length() < 0.4:
		out = Vector3(b.global_basis.z.x, 0, b.global_basis.z.z)
	out = out.normalized()
	var stair := StaticBody3D.new()
	stair.collision_layer = Avocado.STAIRS
	stair.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1.3, 0.2, 1.15)
	shape.position = Vector3(0, -0.1, 0.55)
	stair.add_child(shape)
	stair.top_level = true
	b.add_child(stair)
	stair.global_transform = Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at + Vector3.UP * minf(b._dims.x, b._dims.y) * b.voxel * 0.5)
	b.set_meta("stair", stair)
	stair.set_meta("solid", true)
	_climber.add_collision_exception_with(b)
	_rungs.append(b)


func _pull_out(b: VoxelBody) -> void:
	b.remove_meta("stuck")
	(b.get_meta("stair") as Node).queue_free()
	_rungs.erase(b)
	_climber.remove_collision_exception_with(b)
	b.anchor = VoxelBody.Anchor.LOOSE
	b.freeze = false
	Sfx.play_at("stick", b.global_position, 0.6, 1.5)


# --- loose things come to him ------------------------------------------------------------

func _pull(delta: float) -> void:
	_search -= delta
	if _search <= 0.0:
		_search = 0.12
		_look_for_metal()
	_pulled = _pulled.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	var n := _pulled.size()
	for i in n:
		var b := _pulled[i]
		var ring := i / 9
		var turn_by := TAU * (i % 9) / minf(n, 9.0) + _time * (2.2 - ring * 0.6)
		var wide := 1.9 + ring * 1.2 + b.volume() * 0.05
		var spot := hero.global_position + Vector3(cos(turn_by) * wide, 3.0 + ring * 0.5 + sin(_time * 3.0 + i) * 0.25, sin(turn_by) * wide)
		var to := spot - b.global_position
		var ease_of := clampf(9.0 / b.mass, 0.4, 1.0)
		b.sleeping = false
		b.linear_velocity = (to * 8.0).limit_length(26.0 * ease_of) + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.6
		b.angular_velocity = b.angular_velocity * 0.9 + Vector3(0.1, 0.5, 0.07)
		if b.has_meta("coming") and to.length() < 1.6:
			b.remove_meta("coming")
			Sfx.play_at("clink", b.global_position, 0.5, randf_range(0.8, 1.3))


func _look_for_metal() -> void:
	var from := hero.global_position + Vector3.UP
	var look := hero.camera_rig.forward()
	for b in VoxelBody.loose_ones():
		if _pulled.size() >= MOST:
			return
		if not is_metal(b) or b in _pulled or b in _waiting or is_big(b) or (b.freeze and not b.has_meta("stuck")):
			continue
		var to := b.global_position - from
		if to.length() > REACH or (to.length() > 6.0 and Vector3(to.x, 0, to.z).normalized().dot(look) < 0.35):
			continue
		if b.has_meta("stuck"):
			_pull_out(b)
		b.collision_layer = 0
		b.collision_mask = 0  # nothing stops it on its way to him
		b.gravity_scale = 0.0
		b.set_meta("coming", true)
		_pulled.append(b)


## An ordinary thing again.
func _let_be(b: Variant) -> void:
	if not is_instance_valid(b):
		return
	var body: VoxelBody = b
	body.collision_layer = VoxelBody.LAYER_PROPS
	body.collision_mask = 0b11011
	body.gravity_scale = 1.0
	body.remove_meta("coming")
	body.remove_meta("goal")


func _fling(b: VoxelBody) -> void:
	Stats.add("flung")
	_let_be(b)
	if hero == null:
		return
	var aim := hero.camera_rig.aim_point([hero.get_rid(), b.get_rid()])
	var eye := hero.camera_rig.camera.global_basis
	if b.has_meta("sharp"):
		aim = _next_rung(aim, b)
		b.set_meta("goal", aim)
	aim += (eye.x * randf_range(-1, 1) + eye.y * randf_range(-1, 1)) * (0.12 if b.has_meta("sharp") else 0.45)
	if b.volume() < 1.0:  # small things do not get in each other's way
		b.collision_layer = 0
		b.collision_mask = 0
	var way := b.global_position.direction_to(aim)
	b.linear_velocity = way * FLING + Vector3.UP * 0.5 * 9.8 * b.global_position.distance_to(aim) / FLING
	if b.has_meta("sharp"):
		b.global_basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
		b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	_thrown.append([b, 1.5])
	Sfx.play_at("throw", b.global_position, 0.6, randf_range(1.2, 1.7))


## One tack next to the other is no use to anybody. The first one goes where he looks, and if there
## is one already, the next one goes a bit higher, and when there is no wall any more, lower.
func _next_rung(aim: Vector3, b: VoxelBody) -> Vector3:
	var taken: Array[Vector3] = []
	for r: Variant in _rungs:
		if is_instance_valid(r):
			taken.append((r as Node3D).global_position)
	for t: Array in _thrown:
		if is_instance_valid(t[0]) and (t[0] as Node).has_meta("goal"):
			taken.append((t[0] as Node).get_meta("goal"))
	var side := hero.camera_rig.camera.global_basis.x * 0.4
	for k: int in [0, 1, 2, 3, 4, 5, 6, -1, -2, -3, -4]:
		var want := aim + Vector3.UP * RUNG * k + (side if k % 2 else Vector3.ZERO)
		if taken.any(func(p: Vector3) -> bool: return absf(p.y - want.y) < RUNG * 0.85 and Vector2(p.x - want.x, p.z - want.z).length() < 1.8):
			continue
		if k == 0:
			return want
		var way := b.global_position.direction_to(want)
		var ray := PhysicsRayQueryParameters3D.create(b.global_position, want + way * 1.2, 0b11, [b.get_rid(), hero.get_rid()])
		var hit := hero.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit and hit.collider is VoxelBody and (hit.collider as VoxelBody).freeze and not (hit.collider as VoxelBody).kind in ["metal", "glass"] and way.dot(-hit.normal) > 0.4 and (hit.position as Vector3).distance_to(want) < 1.0:
			return hit.position
	return aim


## Looks ahead of everything he has thrown, so nothing fast can fly through a wall.
func _watch_thrown(delta: float) -> void:
	for t: Array in _thrown.duplicate():
		t[1] -= delta
		if not is_instance_valid(t[0]) or t[1] <= 0.0:
			_thrown.erase(t)
			_let_be(t[0])
			continue
		var b: VoxelBody = t[0]
		var way := b.linear_velocity.normalized()
		var half := Vector3(b._dims).z * b.voxel * 0.5 if b.has_meta("sharp") else pow(b.volume(), 0.333) * 0.5
		var ray := PhysicsRayQueryParameters3D.create(b.global_position, b.global_position + way * (half + b.linear_velocity.length() * delta * 1.5), 0b1011, [b.get_rid()])
		var hit := b.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() and not b.has_meta("sharp"):
			hit = _brushes(b, way, half, delta)
		if hit.is_empty():
			continue
		_thrown.erase(t)
		_let_be(b)
		_crash(b, hit, way, half)


## Something big does not have to hit with its nose. The side counts, too.
func _brushes(b: VoxelBody, way: Vector3, half: float, delta: float) -> Dictionary:
	var ball := SphereShape3D.new()
	ball.radius = maxf(half * 1.15, 0.05)
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform = Transform3D(Basis.IDENTITY, b.global_position + way * b.linear_velocity.length() * delta)
	ask.collision_mask = 0b1010
	ask.exclude = [b.get_rid()]
	for found in b.get_world_3d().direct_space_state.intersect_shape(ask, 4):
		var other := found.collider as Node3D
		var thing := other as VoxelBody
		if other == null or (thing and (thing in _pulled or thing in _waiting or _thrown.any(func(t: Array) -> bool: return t[0] == thing))):
			continue
		var middle := other.global_position + Vector3.UP * 2.0
		if thing:
			middle = thing.global_transform * (thing.origin + Vector3(thing._dims) * thing.voxel * 0.5)
		var to := b.global_position.direction_to(middle)
		if to.dot(way) > 0.2:
			return {"collider": other, "position": b.global_position + (to + way).normalized() * half, "normal": -way}
	return {}


func _crash(b: VoxelBody, hit: Dictionary, way: Vector3, half: float) -> void:
	var into := hit.collider as VoxelBody
	var sharp := b.has_meta("sharp")
	if hit.collider.has_method("hit_by_metal"):
		hit.collider.hit_by_metal(b, hit.position)
		b.linear_velocity = (b.linear_velocity.bounce(hit.normal) * 0.3 + Vector3.UP * 5.0).limit_length(12.0)
		b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		return
	if into:
		into.knocked.emit(b.linear_velocity.length())
	if sharp and into and not into.kind in ["metal", "glass"] and absf(way.dot(hit.normal)) > 0.35 and into.freeze:
		b.freeze = true
		b.linear_velocity = Vector3.ZERO
		b.anchor = VoxelBody.Anchor.BACK  # strong enough to stand on
		b.set_meta("stuck", true)
		b.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT), (hit.position as Vector3) - way * (half - 0.55))
		b.reset_physics_interpolation()
		_add_stair(b, hit.position, hit.normal)
		Debris.puff(hit.position, into.grid.palette[into.grid.cells[into.grid.cells.size() / 2]] if into.grid else Color.WHITE, 5, 0.07, 2.5)
		Sfx.play_at("stick", hit.position, 1.0, randf_range(0.7, 0.9))
		return
	if sharp:  # too light to break much, and it survives
		if into:
			into.carve(hit.position, 0.5, way * 4.0, 10)
			if not into.freeze:
				into.sleeping = false
				into.apply_impulse(way * minf(into.mass, 6.0) * 5.0, (hit.position as Vector3) - into.global_position)
		b.linear_velocity = b.linear_velocity.bounce(hit.normal) * 0.25 + Vector3.UP * 2.0
		b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		Sfx.play_at("clink", hit.position, 0.8, randf_range(0.8, 1.2))
		return
	var r := clampf(0.7 + b.mass * 0.07, 0.75, 2.4)
	VoxelBody.blast(b.get_tree(), (hit.position as Vector3) + way * r * 0.3, r, way * 7.0, true, 6.0)
	if is_instance_valid(b) and not b.is_queued_for_deletion():
		b.linear_velocity = b.linear_velocity.bounce(hit.normal) * 0.3
	Sfx.play_at("metal", hit.position, clampf(0.4 + b.mass * 0.05, 0.4, 1.0))
	b.get_tree().call_group("camera_shaker", "shake", clampf(b.mass * 0.03, 0.05, 0.4))


# --- and he goes to what does not come ----------------------------------------------------

## He looks at something big made of metal, and it is not too far away. INF when he does not.
func could_fly_to() -> Vector3:
	if hero == null or not _pulled.is_empty():
		return Vector3.INF
	var hit := _aimed_at()
	if hit and is_metal(hit.collider as VoxelBody):
		return hit.position if is_big(hit.collider as VoxelBody) and hero.global_position.distance_to(hit.position) < REACH else Vector3.INF
	return _almost()


## A bit too low or a bit to the side is good enough. The magnet feels it, too.
func _almost() -> Vector3:
	var from := hero.camera_rig.look_from(0.5)
	var way := -hero.camera_rig.camera.global_basis.z
	var best := NEARLY
	var found := Vector3.INF
	for b: VoxelBody in hero.get_tree().get_nodes_in_group(VoxelBody.GROUP):
		if not is_big(b) or b.global_position.distance_to(hero.global_position) > REACH + 12.0:
			continue
		var size := Vector3(b._dims) * b.voxel
		var inside := b.global_transform.affine_inverse()
		var eye := inside * from
		var dir := inside.basis * way
		var there := (eye + dir * clampf((b.origin + size * 0.5 - eye).dot(dir), 0.0, REACH)).clamp(b.origin, b.origin + size)
		var to := b.global_transform * there - from
		if to.length() < 1.5 or to.length() > REACH or to.normalized().dot(way) < best:
			continue
		var ray := PhysicsRayQueryParameters3D.create(from, from + to * 1.1 + to.normalized() * 0.5, 0b11, [hero.get_rid()])
		var hit := hero.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit and wants_to_fly and hit.collider is VoxelBody and (hit.collider as VoxelBody).anchor == VoxelBody.Anchor.LOOSE:
			hit = {"collider": b, "position": from + to}
		if hit and hit.collider == b:
			best = to.normalized().dot(way)
			found = hit.position
	return found


func _aimed_at() -> Dictionary:
	var eye := hero.camera_rig.camera
	var past: Array[RID] = [hero.get_rid()]
	var hit := {}
	for k in 5:
		var ray := PhysicsRayQueryParameters3D.create(hero.camera_rig.look_from(0.5), eye.global_position - eye.global_basis.z * 60.0, 0b11, past)
		hit = hero.get_world_3d().direct_space_state.intersect_ray(ray)
		var b := hit.get("collider") as VoxelBody
		if not wants_to_fly or b == null or b.anchor != VoxelBody.Anchor.LOOSE or is_big(b):
			break
		past.append(b.get_rid())  # a coin is lying in the way. Never mind
	return hit


func eyes_aside() -> Vector3:
	return _wall * 0.42


func moves_him(delta: float, wish: Vector3) -> bool:
	if _flying_to != Vector3.INF:
		return _fly(delta)
	if _wall == Vector3.ZERO and not _touches_metal(wish):
		return false
	_crawl(delta, wish)
	return true


func _fly(delta: float) -> bool:
	var chest := hero.global_position + Vector3.UP * 0.85
	var to := _flying_to - chest
	hero.velocity = hero.velocity.lerp(to.normalized() * FLIGHT, 1.0 - exp(-9.0 * delta))
	hero.move_and_slide()
	_lean_to(atan2(-to.x, -to.z), 0.35, hero.velocity.length(), false, delta)
	var flat := Vector3(to.x, 0, to.z).normalized()
	_in_air += delta
	if to.length() < 1.3 or _in_air > 2.5 or (hero.is_on_wall() and not _shoves_aside()):
		_flying_to = Vector3.INF
		_apart = 0.0
		if _touches_metal(flat, 1.6):
			Sfx.play("clunk", 0.9)
			hero.model.squash(0.35)
			hero.get_tree().call_group("camera_shaker", "shake", 0.25)
	return true


## A coin or a crayon is no reason to stop.
func _shoves_aside() -> bool:
	var light := false
	for i in hero.get_slide_collision_count():
		var c := hero.get_slide_collision(i)
		var b := c.get_collider() as VoxelBody
		if b and b.anchor == VoxelBody.Anchor.LOOSE and not is_big(b):
			light = true
			b.sleeping = false
			b.linear_velocity += Vector3.UP * 4.0 - c.get_normal() * 7.0
	return light


func _metal_at(from: Vector3, into: Vector3, reach := 0.95) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, from + into * reach, 0b11, [hero.get_rid()])
	var hit := hero.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not is_big(hit.collider as VoxelBody) or absf((hit.normal as Vector3).y) > 0.4:
		return {}
	return hit


## Walks against it, and sticks.
func _touches_metal(wish: Vector3, reach := 0.75) -> bool:
	if _apart > 0.0 or wish.length() < 0.3 or hero._slam > 0:
		return false
	for high: float in [0.85, 1.4]:
		var hit := _metal_at(hero.global_position + Vector3.UP * high, wish.normalized(), reach)
		if hit and wish.normalized().dot(-hit.normal) > 0.5:
			_wall = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			hero.velocity = Vector3.ZERO
			hero._dash_left = 0.0
			hero.model.squash(0.15)
			Sfx.play("clunk", 0.45, 1.3)
			return true
	return false


## Belly on the metal. Forward is up.
func _crawl(delta: float, wish: Vector3) -> void:
	var into := -_wall
	var up := wish.dot(into)
	var way := (wish - into * up + Vector3.UP * up) * CRAWL
	var chest := hero.global_position + Vector3.UP * 0.85
	var on := _metal_at(chest + way.normalized() * 0.3 * minf(way.length(), 1.0), into)
	if on.is_empty():
		if up > 0.3 and hero.try_climb(into):
			_leave_wall()
			return
		if _metal_at(chest, into).is_empty() and _metal_at(chest + Vector3.DOWN * 0.6, into).is_empty():
			_leave_wall(0.2)
			return
		way = Vector3.ZERO if up > 0.0 or absf(up) < 0.1 else Vector3.UP * up * CRAWL
	else:
		_wall = Vector3(on.normal.x, 0, on.normal.z).normalized()
	hero.velocity = way + into * 3.0
	hero.move_and_slide()
	hero._jumps = 0
	_lean_to(atan2(-into.x, -into.z), 0.0, way.length(), true, delta)
	hero.model.position = hero.model.position.lerp(into * 0.2, 1.0 - exp(-12.0 * delta))
	hero.model.rotation.z = lerpf(hero.model.rotation.z, clampf((wish - into * up).dot(into.cross(Vector3.UP)), -1.0, 1.0) * -0.5, 1.0 - exp(-9.0 * delta))
	if up < -0.1 and hero.is_on_floor():
		_leave_wall(0.25)
	var before := hero._step
	hero._step -= way.length() * delta
	if hero._step <= 0.0 and before > 0.0 or hero._step < -3.0:
		hero._step = 1.3
		Sfx.play_at("clink", hero.global_position, 0.35, randf_range(0.6, 0.8))


func _lean_to(yaw: float, pitch: float, speed: float, on_feet: bool, delta: float) -> void:
	hero._facing = lerp_angle(hero._facing, yaw, 1.0 - exp(-14.0 * delta))
	hero.model.rotation.y = hero._facing
	hero.model.rotation.x = lerpf(hero.model.rotation.x, -pitch, 1.0 - exp(-10.0 * delta))
	hero.model.move(speed, on_feet)


func _leave_wall(wait := 0.0) -> void:
	_wall = Vector3.ZERO
	_apart = wait
	if hero:
		hero.model.position = Vector3.ZERO
		hero.model.rotation.z = 0.0
