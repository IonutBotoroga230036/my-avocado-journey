class_name PocketMagnet
extends PocketItem
## A fridge magnet, with a fridge. He walks up anything made of metal, belly first.
##
## Hold the use key: loose metal comes to him and circles over his head. What is too big to come to
## him pulls him over instead. Let go, and everything flies where he looks. Cutlery sticks in wood
## and plaster, and then it is a ladder.

const REACH := 19.0  ## how far away he feels metal
const MOST := 24  ## things he can hold at once
const CRAWL := 7.5  ## how fast he walks up a fridge
const FLIGHT := 24.0  ## how fast a fridge pulls him
const FLING := 36.0

var _wall := Vector3.ZERO  ## which way the metal looks that he sticks to, ZERO when there is none
var _apart := 0.0  ## seconds until he can stick to something again
var _flying_to := Vector3.INF  ## the big thing that pulls him
var _on := false
var _pulled: Array[VoxelBody] = []
var _waiting: Array[VoxelBody] = []  ## one after the other, that sounds better
var _thrown: Array = []  ## [what, seconds]
var _search := 0.0
var _next := 0.0
var _time := 0.0
var _hum: AudioStreamPlayer3D


func _init() -> void:
	title = "Fridge magnet"
	model = "res://assets/props/toys/magnet.vox"
	small = 0.021
	big = 0.032
	turn = Vector3(0, 0, PI)
	sticks_out = 0.10
	keys = ["Walk against the fridge", "Hold {use} Pull metal, let go", "Aim at something big, hold {use}"]


func _start() -> void:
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
		var hit := _aimed_at()
		if hit and is_big(hit.collider as VoxelBody) and _pulled.is_empty() and hero.global_position.distance_to(hit.position) < REACH:
			_flying_to = hit.position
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
			b.remove_meta("stuck")
			b.anchor = VoxelBody.Anchor.LOOSE
			b.freeze = false
			Sfx.play_at("stick", b.global_position, 0.6, 1.5)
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


func _fling(b: VoxelBody) -> void:
	_let_be(b)
	if hero == null:
		return
	var aim := hero.camera_rig.aim_point([hero.get_rid(), b.get_rid()])
	var eye := hero.camera_rig.camera.global_basis
	aim += (eye.x * randf_range(-1, 1) + eye.y * randf_range(-1, 1)) * 0.45
	var way := b.global_position.direction_to(aim)
	b.linear_velocity = way * FLING + Vector3.UP * 0.5 * 9.8 * b.global_position.distance_to(aim) / FLING
	if b.has_meta("sharp"):
		b.global_basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
		b.angular_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	_thrown.append([b, 1.5])
	Sfx.play_at("throw", b.global_position, 0.6, randf_range(1.2, 1.7))


## Looks ahead of everything he has thrown, so nothing fast can fly through a wall.
func _watch_thrown(delta: float) -> void:
	for t: Array in _thrown.duplicate():
		t[1] -= delta
		if not is_instance_valid(t[0]) or t[1] <= 0.0:
			_thrown.erase(t)
			continue
		var b: VoxelBody = t[0]
		var way := b.linear_velocity.normalized()
		var half := Vector3(b._dims).z * b.voxel * 0.5 if b.has_meta("sharp") else pow(b.volume(), 0.333) * 0.5
		var ray := PhysicsRayQueryParameters3D.create(b.global_position, b.global_position + way * (half + b.linear_velocity.length() * delta * 1.5), 0b1011, [b.get_rid()])
		var hit := b.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			continue
		_thrown.erase(t)
		_crash(b, hit, way, half)


func _crash(b: VoxelBody, hit: Dictionary, way: Vector3, half: float) -> void:
	var into := hit.collider as VoxelBody
	var sharp := b.has_meta("sharp")
	if sharp and into and not into.kind in ["metal", "glass"] and absf(way.dot(hit.normal)) > 0.35 and into.freeze:
		b.freeze = true
		b.linear_velocity = Vector3.ZERO
		b.anchor = VoxelBody.Anchor.BACK  # strong enough to stand on
		b.set_meta("stuck", true)
		b.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT), (hit.position as Vector3) - way * (half - 0.55))
		b.reset_physics_interpolation()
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

func _aimed_at() -> Dictionary:
	var eye := hero.camera_rig.camera
	var ray := PhysicsRayQueryParameters3D.create(hero.camera_rig.look_from(2.0), eye.global_position - eye.global_basis.z * 60.0, 0b11, [hero.get_rid()])
	return hero.get_world_3d().direct_space_state.intersect_ray(ray)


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
	if to.length() < 1.3 or hero.is_on_wall():
		_flying_to = Vector3.INF
		_apart = 0.0
		if _touches_metal(flat, 1.6):
			Sfx.play("clunk", 0.9)
			hero.model.squash(0.35)
			hero.get_tree().call_group("camera_shaker", "shake", 0.25)
	return true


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
