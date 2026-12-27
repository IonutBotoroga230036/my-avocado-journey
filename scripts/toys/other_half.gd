class_name OtherHalf
extends CharacterBody3D
## The other half of him. Same shell, same face, no seed, and the rest of the name on its back.
##
## It follows him. When it can't keep up it jumps, and it always arrives. Throw the seed at it and
## it catches, and holds it until he wants it back.

signal caught  ## it has the seed
signal batted(goal: Vector3)  ## and there it goes
signal set_sail(on: bool)

enum State { FOLLOW, LEAP, GONE, READY, BAT }

const NEAR := 2.3  ## how close it comes
const RUN := 9.8
const FAR := 13.0  ## further away than this, it jumps
const GRAVITY := 24.0
const BOAT := "res://assets/props/hats/shell.vox"  ## half an egg. It was a good breakfast

var hero: Avocado
var model: HeroModel
var state := State.FOLLOW
var holding := false  ## the seed
var held_for := 0.0  ## seconds
var _hands_off := 0.0  ## this one was for him
var helpful := false  ## throws it back without being asked

var _facing := 0.0
var _from := Vector3.ZERO
var _leap := 0.0
var _leap_time := 0.8
var _leap_high := 3.0
var _stuck := 0.0
var _landed: Callable  ## what happens at the end of this jump
var _goal := Vector3.INF  ## when it has the spoon in its hands: where the next seed goes
var _target: Node3D  ## or who, when that one moves
var _aside := Vector3.ZERO
var fear: Vacuum  ## it hops when this one comes close
var keeps_up := false  ## it comes along with the seed in its arms. If not, it waits where it is
var water := Callable()  ## how high is the water at this place? -INF where there is none
var hop_now := Callable()  ## is something about to hit its feet?
var _spot := Vector3.INF
var _pose := Vector3.ZERO  ## which way the arm with the spoon points
var _boat: MeshInstance3D
var _at_sea := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0b11
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(62.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.62
	shape.shape = capsule
	shape.position.y = 0.82
	add_child(shape)
	model = HeroModel.new()
	model.is_the_other = true
	model.spooned = true
	add_child(model)
	model.dress_as_the_other()


## Off it goes, in a high bow, to wherever he is by then.
func leap(landed := Callable()) -> void:
	if state == State.GONE:
		return
	state = State.LEAP
	_from = global_position
	_leap = 0.0
	var gap := _from.distance_to(hero.global_position)
	_leap_time = clampf(gap / 21.0, 0.42, 1.1)
	_leap_high = 1.6 + gap * 0.16
	_landed = landed
	model.squash(-0.35)
	Sfx.play_at("jump2", global_position, 0.7, 1.15)


func vanish() -> void:
	if holding:  # it does not take the seed with it
		holding = false
		model.has_seed = false
		if not hero.has_seed:
			hero._catch_seed()
	state = State.GONE
	visible = false


func appear(at: Vector3, speed: Vector3) -> void:
	state = State.FOLLOW
	visible = true
	global_position = at
	velocity = speed
	_stuck = 0.0
	model.squash(-0.3)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if hero == null or state == State.GONE:
		return
	if state == State.LEAP:
		_fly(delta)
		return
	_catch()
	held_for = held_for + delta if holding else 0.0
	_hands_off -= delta
	var to := hero.global_position - global_position
	if state == State.BAT:
		return
	if state == State.READY:
		_wait_with_the_spoon(delta)
		return
	var flat := Vector3(to.x, 0, to.z)
	var wish := Vector3.ZERO
	var free := keeps_up or not holding
	if free and flat.length() > NEAR:
		wish = flat.normalized() * clampf((flat.length() - NEAR) * 0.7 + 0.3, 0.3, 1.0)
	var speed := Vector3(velocity.x, 0, velocity.z).lerp(wish * RUN, 1.0 - exp(-9.0 * delta))
	velocity.x = speed.x
	velocity.z = speed.z
	velocity.y = -2.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - GRAVITY * delta
	if is_on_floor() and (wish != Vector3.ZERO and is_on_wall() or hop_now.is_valid() and bool(hop_now.call(global_position))):
		velocity.y = 10.6
		model.squash(-0.25)
	var afloat := _float(delta)
	move_and_slide()
	# Not getting any closer? Then the short way, through the air.
	var lost := flat.length() > FAR or (absf(to.y) > 2.6 and hero.is_on_floor()) or (flat.length() > 4.5 and speed.length() < 2.0)
	_stuck = _stuck + delta if lost and free else 0.0
	if _stuck > (0.25 if flat.length() > FAR else 0.9):
		_stuck = 0.0
		leap()
	_look_at(to if not free or wish == Vector3.ZERO else speed, delta)
	model.move(0.0 if afloat else speed.length(), is_on_floor() or afloat)


## It can not swim. It can sail.
func _float(delta: float) -> bool:
	var high: float = water.call(global_position) if water.is_valid() else -INF
	var afloat := global_position.y < high - 0.1
	if afloat != _at_sea:
		_go_to_sea(afloat)
	if afloat:
		var t := Time.get_ticks_msec() * 0.001
		velocity = Vector3(velocity.x * 0.985, 0.0, velocity.z * 0.985)
		global_position.y = lerpf(global_position.y, high - 0.45 + 0.10 * sin(t * 2.6), 1.0 - exp(-7.0 * delta))
		var stroke := sin(t * 5.0)
		_arm(Vector3(-0.75, -0.42, -0.35 + 0.75 * stroke))
		_boat.rotation = Vector3(PI + 0.07 * sin(t * 2.1), 0, 0.09 * stroke)
	return afloat


func _go_to_sea(on: bool) -> void:
	_at_sea = on
	if _boat == null:
		var g := VoxelGrid.load_vox(BOAT)
		_boat = MeshInstance3D.new()
		_boat.mesh = VoxelMesher.whole_mesh(g, 0.125, Vector3(-g.nx * 0.5, -g.ny * 0.62, -g.nz * 0.5) * 0.125)
		_boat.material_override = VoxelBody.MATERIAL
		_boat.position.y = 0.55
		add_child(_boat)
	_boat.visible = true
	var t := create_tween()
	t.tween_property(_boat, "scale", Vector3.ONE * (1.0 if on else 0.01), 0.22).from(Vector3.ONE * (0.01 if on else 1.0)).set_trans(Tween.TRANS_BACK)
	if on:
		Sfx.play_at("splash", global_position, 0.7, 1.2)
		model.squash(0.3)
	else:
		t.tween_callback(func() -> void: _boat.visible = _at_sea)
		model.pose.point[0] = Vector3.ZERO
	model.spoon_in_hand = on
	set_sail.emit(on)


func _fly(delta: float) -> void:
	if _at_sea:
		_go_to_sea(false)
	_leap += delta / _leap_time
	var goal := hero.global_position if _spot == Vector3.INF else _spot
	if not _landed.is_valid():
		var aside := (_from - goal)
		aside.y = 0.0
		goal += aside.normalized() * 1.5 + Vector3.UP * 0.3
	var k := minf(_leap, 1.0)
	global_position = _from.lerp(goal, k) + Vector3.UP * _leap_high * 4.0 * k * (1.0 - k)
	_look_at(goal - _from, delta)
	model.move(8.0, false)
	model.panic = true
	if _leap >= 1.0:
		state = State.FOLLOW
		velocity = Vector3.ZERO
		model.panic = false
		model.squash(0.3)
		Sfx.play_at("land", global_position, 0.6, 1.2)
		if _landed.is_valid():
			_landed.call()


func _look_at(way: Vector3, delta: float) -> void:
	if Vector2(way.x, way.z).length() > 0.2:
		_facing = lerp_angle(_facing, atan2(-way.x, -way.z), 1.0 - exp(-12.0 * delta))
	model.rotation.y = _facing


# --- passing the seed --------------------------------------------------------------------

func _catch() -> void:
	var s := hero.seed_body
	if holding or not s.is_loose() or s.since_thrown < 0.12 or _hands_off > 0.0:
		return
	if s.global_position.distance_to(global_position + Vector3.UP * 0.8) > (2.0 if state == State.FOLLOW else 2.8):
		return
	if state == State.READY:
		_bat()
		return
	holding = true
	s.hold()
	model.has_seed = true
	model.squash(0.35)
	model.set_mood(HeroModel.Mood.HAPPY)
	Sfx.play_at("catch", global_position, 1.0, 1.15)
	hero.model.panic = false
	caught.emit()


## Out of his belly, into its arms.
func receive(from: Vector3) -> void:
	holding = true
	held_for = 0.0
	var s := hero.seed_body
	var hand := Node3D.new()
	hand.top_level = true
	add_child(hand)
	hand.global_position = from
	hand.reset_physics_interpolation()
	s.steal(hand)
	s.visible = true
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float) -> void:
		hand.global_position = from.lerp(global_position + Vector3.UP * 0.8, k) + Vector3.UP * 1.6 * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.34)
	t.tween_callback(func() -> void:
		hand.queue_free()
		if not holding:
			return
		s.hold()
		model.has_seed = true
		model.squash(0.35)
		model.set_mood(HeroModel.Mood.HAPPY)
		Sfx.play_at("catch", global_position, 0.9, 1.15)
		caught.emit())


func throw_back() -> void:
	if not holding:
		return
	holding = false
	_hands_off = 1.4
	model.has_seed = false
	model.squash(-0.3)
	var from := global_position + Vector3.UP * 2.0
	var to := hero.global_position + Vector3.UP * 0.9 - from
	var time := clampf(to.length() / 17.0, 0.35, 1.3)
	hero.seed_body.launch(from, to / time + Vector3.UP * 0.5 * GRAVITY * time, 0.0)
	hero.seed_body.collision_mask = 0b1  # it knows the way
	get_tree().create_timer(time * 0.9).timeout.connect(func() -> void:
		if is_instance_valid(hero) and hero.seed_body.is_loose():
			hero.seed_body.collision_mask = 0b1011)
	Sfx.play_at("throw", global_position, 0.8, 1.1)


# --- the spoon ------------------------------------------------------------------------------

## Stands over there, spoon in hand. Whatever is thrown at it goes on to `goal`, a lot faster.
func get_ready(spot: Vector3, goal: Vector3, target: Node3D = null) -> void:
	_goal = goal
	_target = target
	if target:
		_aside = target.global_transform.affine_inverse() * goal
	_spot = spot
	if state == State.READY:
		return
	if state == State.GONE:
		return
	if global_position.distance_to(spot) > 1.2:
		state = State.LEAP
		_from = global_position
		_leap = 0.0
		_leap_time = clampf(_from.distance_to(spot) / 21.0, 0.42, 1.1)
		_leap_high = 1.6 + _from.distance_to(spot) * 0.16
		_landed = _take_the_spoon
		model.squash(-0.35)
		Sfx.play_at("jump2", global_position, 0.7, 1.15)
	else:
		_take_the_spoon()


func is_ready_to_bat() -> bool:
	return state == State.READY


func _take_the_spoon() -> void:
	state = State.READY
	velocity = Vector3.ZERO
	model.move(0.0, true)
	Sfx.play_at("shing", global_position, 0.7, 1.1)
	model.spoon_in_hand = true
	_arm(Vector3(-0.55, 0.75, 0.55))


## Back to following him around.
func at_ease() -> void:
	_goal = Vector3.INF
	_target = null
	_spot = Vector3.INF
	if state in [State.READY, State.BAT]:
		state = State.FOLLOW
	model.spoon_in_hand = false
	model.pose.point[0] = Vector3.ZERO


func _arm(way: Vector3) -> void:
	_pose = way
	model.pose.point[0] = way.normalized()
	model.point_spoon(way)


func _wait_with_the_spoon(delta: float) -> void:
	velocity = Vector3(0, velocity.y - GRAVITY * delta if not is_on_floor() else -2.0, 0)
	if fear and is_on_floor() and fear.state != Vacuum.State.OFF and Vector2(fear.global_position.x - global_position.x, fear.global_position.z - global_position.z).length() < 8.0:
		velocity.y = 13.5
		model.squash(-0.3)
	move_and_slide()
	var to := hero.global_position - global_position
	_look_at(to, delta)
	var t := Time.get_ticks_msec() * 0.001
	_arm(Vector3(-0.55 + 0.10 * sin(t * 5.0), 0.75, 0.55 + 0.10 * cos(t * 5.0)))
	model.move(0.0, is_on_floor())


## Toss it up, wait for it, and swing.
func _bat() -> void:
	state = State.BAT
	var s := hero.seed_body
	var hand := Node3D.new()
	hand.top_level = true
	add_child(hand)
	hand.global_position = s.global_position
	hand.reset_physics_interpolation()
	s.steal(hand)
	s.visible = true
	hero.model.panic = false
	Sfx.play_at("catch", global_position, 0.8, 1.3)
	var goal := _goal if _target == null else _target.global_transform * _aside
	var flat := Vector3(goal.x - global_position.x, 0, goal.z - global_position.z)
	var turn := atan2(-flat.x, -flat.z)
	var way := flat.normalized()
	var meet := global_position + Vector3.UP * 1.15 + way * 0.75
	var from := hand.global_position
	var was := _facing
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		hand.global_position = from.lerp(meet, k) + Vector3.UP * 5.6 * k * (1.0 - k)
		_facing = lerp_angle(was, turn - 0.9, minf(k * 1.6, 1.0))
		model.rotation.y = _facing
		_arm(_pose.slerp(Vector3(-0.45, 0.45, 0.85), minf(k * 2.0, 1.0))), 0.0, 1.0, 0.52)
	t.tween_callback(func() -> void:
		model.squash(-0.15)
		Sfx.play_at("whoosh", global_position, 0.8, 1.3))
	t.tween_method(func(k: float) -> void:
		_arm(Vector3(-0.45, 0.45, 0.85).slerp(Vector3(-0.2, -0.05, -1.0), k))
		_facing = turn - 0.9 + 0.7 * k
		model.rotation.y = _facing, 0.0, 1.0, 0.09)
	t.tween_callback(func() -> void:
		Sfx.play_at("clang", meet, 1.3, 1.15)
		Debris.puff(meet, Color("fff2c0"), 14, 0.07, 5.0, way * 4.0)
		get_tree().call_group("camera_shaker", "shake", 0.35)
		_send(hand, meet, goal))
	t.tween_method(func(k: float) -> void:
		_arm(Vector3(-0.2, -0.05, -1.0).slerp(Vector3(0.9, 0.35, -0.3), k))
		_facing = turn - 0.2 + 1.0 * k
		model.rotation.y = _facing, 0.0, 1.0, 0.16)


## A straight line, more or less.
func _send(hand: Node3D, from: Vector3, goal: Vector3) -> void:
	var time := clampf(from.distance_to(goal) / 46.0, 0.12, 0.7)
	var t := create_tween()
	var last := [goal]
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_target):
			last[0] = _target.global_transform * _aside
		hand.global_position = from.lerp(last[0], k) + Vector3.UP * 1.2 * 4.0 * k * (1.0 - k) * minf(time * 2.0, 1.0)
		hand.rotation = Vector3(k * 14.0, 0, k * 9.0), 0.0, 1.0, time)
	t.tween_callback(func() -> void:
		var s := hero.seed_body
		var there: Vector3 = last[0]
		var back := (from - there).normalized()
		s.pop(there + back * 0.5, back * 7.0 + Vector3.UP * 5.0)
		hand.queue_free()
		if state == State.BAT:
			state = State.READY
		batted.emit(there))
