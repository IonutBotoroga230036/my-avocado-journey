class_name OtherHalf
extends CharacterBody3D
## The other half of him. Same shell, same face, no seed, and the rest of the name on its back.
##
## It follows him. When it can't keep up it jumps, and it always arrives. Throw the seed at it and
## it catches, and holds it until he wants it back.

signal caught  ## it has the seed

enum State { FOLLOW, LEAP, GONE }

const NEAR := 2.3  ## how close it comes
const RUN := 9.8
const FAR := 13.0  ## further away than this, it jumps
const GRAVITY := 24.0

var hero: Avocado
var model: HeroModel
var state := State.FOLLOW
var holding := false  ## the seed

var _facing := 0.0
var _from := Vector3.ZERO
var _leap := 0.0
var _leap_time := 0.8
var _leap_high := 3.0
var _stuck := 0.0
var _landed: Callable  ## what happens at the end of this jump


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
	add_child(model)
	model.has_seed = false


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
	var to := hero.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var wish := Vector3.ZERO
	if not holding and flat.length() > NEAR:
		wish = flat.normalized() * clampf((flat.length() - NEAR) * 0.7 + 0.3, 0.3, 1.0)
	var speed := Vector3(velocity.x, 0, velocity.z).lerp(wish * RUN, 1.0 - exp(-9.0 * delta))
	velocity.x = speed.x
	velocity.z = speed.z
	velocity.y = -2.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - GRAVITY * delta
	if is_on_floor() and wish != Vector3.ZERO and is_on_wall():
		velocity.y = 10.6
		model.squash(-0.25)
	move_and_slide()
	# Not getting any closer? Then the short way, through the air.
	var lost := flat.length() > FAR or (absf(to.y) > 2.6 and hero.is_on_floor()) or (flat.length() > 4.5 and speed.length() < 2.0)
	_stuck = _stuck + delta if lost and not holding else 0.0
	if _stuck > (0.25 if flat.length() > FAR else 0.9):
		_stuck = 0.0
		leap()
	_look_at(to if holding or wish == Vector3.ZERO else speed, delta)
	model.move(speed.length(), is_on_floor())


func _fly(delta: float) -> void:
	_leap += delta / _leap_time
	var goal := hero.global_position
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
	if holding or not s.is_loose() or s.since_thrown < 0.12:
		return
	if s.global_position.distance_to(global_position + Vector3.UP * 0.8) > 2.0:
		return
	holding = true
	s.hold()
	model.has_seed = true
	model.squash(0.35)
	model.set_mood(HeroModel.Mood.HAPPY)
	Sfx.play_at("catch", global_position, 1.0, 1.15)
	hero.model.panic = false
	caught.emit()


func throw_back() -> void:
	if not holding:
		return
	holding = false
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
