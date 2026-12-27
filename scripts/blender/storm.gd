class_name Storm
extends Node
## Speed three. Everything on this counter flies to her, and the other half of him weighs next to
## nothing without a seed. The wind comes in gusts, and in every one of them somebody has to hold on
## to him. Three times. The last time two arms are not enough.

signal gust(which: int)
signal held(which: int)  ## he has got him
signal over(which: int, was_held: bool)  ## the gust, not the storm
signal slipped

const GUSTS := 3
const CALM := 3.6  ## seconds to breathe in between
const LASTS := [4.6, 5.4, 9.0]
const FORCE := [0.55, 0.70, 0.88]
const DRAG := [2.2, 2.6, 3.0]  ## how fast he slides away...
const KICK := [3.0, 11.0, 12.0]  ## ...and how hard the first moment of it is
const REACH := 3.6
const FEET := 6.4  ## of hers
const SLIPS := 2.6  ## seconds he can hold him the last time

var hero: Avocado
var duo: Duo
var blenda: Blenda
var active := false
var which := -1
var blowing := false
var holding := false

var _t := 0.0
var _hold := 0.0
var _gone := false  ## nobody came in time
var _speed := 0.0
var _spark := 0.0
var _turn: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func start() -> void:
	active = true
	which = -1
	blowing = false
	holding = false
	_t = 1.2


func stop() -> void:
	if holding:
		_let_go()
	active = false
	blowing = false
	duo.busy = false
	_stand(duo.other)


## 1..0 for the ring around the crosshair: how much longer?
func left() -> float:
	return clampf(1.0 - _t / float(LASTS[which]), 0.0, 1.0) if blowing and holding and which < GUSTS - 1 else 0.0


func _physics_process(delta: float) -> void:
	if not active or hero == null:
		return
	_t += delta
	var other := duo.other
	blenda.wind = lerpf(blenda.wind, float(FORCE[which]) if blowing else 0.20, 1.0 - exp(-4.0 * delta))
	if not blowing:
		if _t > CALM and other.is_on_floor() and other.state == OtherHalf.State.FOLLOW and hero.is_on_floor():
			_blow()
		return
	if _gone:
		return
	var to := blenda.global_position - other.global_position
	to.y = 0.0
	var way := to.normalized()
	if holding:
		_hold += delta
		_hang_on(way)
		if not Input.is_action_pressed("swap") and which < GUSTS - 1 or _far_too_close():
			_let_go()
		elif which == GUSTS - 1 and _hold > SLIPS:
			slipped.emit()
			return
	else:
		_slide(way, delta)
		if Input.is_action_pressed("swap") and hero.controllable and other.global_position.distance_to(hero.global_position) < REACH:
			_grab()
		elif to.length() < FEET:
			if which == GUSTS - 1:
				slipped.emit()
				return
			_around_her()
			return
	if _t > float(LASTS[which]):
		_calm(holding)


func _far_too_close() -> bool:
	return Vector2(hero.global_position.x - blenda.global_position.x, hero.global_position.z - blenda.global_position.z).length() < FEET + 0.4


func _blow() -> void:
	which += 1
	blowing = true
	_gone = false
	_t = 0.0
	_hold = 0.0
	_speed = KICK[which]
	duo.busy = true
	var other := duo.other
	other.set_physics_process(false)
	other.velocity = Vector3.ZERO
	other.model.spoon_in_hand = true
	Sfx.play_at("inhale", blenda.rig.mouth(), 1.2, 0.5)
	Sfx.play_at("whoosh", other.global_position, 0.9, 0.7)
	get_tree().call_group("camera_shaker", "shake", 0.4)
	gust.emit(which)


## On his heels, with the spoon in the slate behind him. It makes a terrible noise.
func _slide(way: Vector3, delta: float) -> void:
	var other := duo.other
	_speed = lerpf(_speed, float(DRAG[which]), 1.0 - exp(-3.4 * delta))
	var next := other.global_position + way * _speed * delta
	next.y = maxf(other.global_position.y - 14.0 * delta, 0.03)
	other.global_position = next
	other._facing = lerp_angle(other._facing, atan2(way.x, way.z), 1.0 - exp(-9.0 * delta))
	other.model.rotation = Vector3(-0.42 + 0.05 * sin(_t * 30.0), other._facing, 0.06 * sin(_t * 21.0))
	other.model.move(3.0, true)
	other.model.panic = true
	other.model.point_spoon(Vector3(-0.3, -0.8, -0.8))
	_spark -= delta
	if _spark <= 0.0:
		_spark = 0.05
		Debris.puff(other.global_position + way * 0.7 + Vector3.UP * 0.1, Color("ffd36b"), 2, 0.05, 2.4, Vector3.UP * 2.0 - way * 2.0)
		if randf() < 0.22:
			Sfx.play_at("skid", other.global_position, 0.35, 1.5)


func _grab() -> void:
	holding = true
	_look_from(true)
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hero.model.squash(0.2)
	duo.other.model.squash(-0.3)
	Sfx.play("catch", 1.0, 0.9)
	Sfx.play("heart", 0.8)
	held.emit(which)


## From behind one of them hides the other. So the camera goes to the side, and back again.
func _look_from(the_side: bool) -> void:
	var eye := hero.camera_rig
	if eye.is_inside() or not eye.active:
		return
	var to := blenda.global_position - hero.global_position
	var yaw := atan2(-to.x, -to.z) + (0.95 if the_side else 0.0)
	if _turn:
		_turn.kill()
	_turn = create_tween().set_parallel()
	var from := eye.yaw
	var pitch := eye.pitch
	var away := eye.distance
	_turn.tween_method(func(k: float) -> void:
		eye.yaw = lerp_angle(from, yaw, k)
		eye.distance = lerpf(away, 5.4 if the_side else 7.0, k)
		eye.pitch = lerpf(pitch, -0.10, k), 0.0, 1.0, 0.7 if the_side else 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## One of them stands, the other one flies like a kite.
func _hang_on(way: Vector3) -> void:
	hero.velocity = way * 0.9
	hero._facing = atan2(-way.x, -way.z)
	hero.model.pose.point[1] = Vector3(0.10, 0.34, -1.0)
	hero.model.pose.point[0] = Vector3(-0.10, 0.30, -1.0)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 0.2)
	Storm.kite(duo.other, hero.global_position, way, _t)


## Head towards him, feet towards her.
static func kite(other: OtherHalf, from: Vector3, way: Vector3, t: float) -> void:
	var flap := sin(t * 19.0)
	var up := (way + Vector3.UP * (0.30 + 0.10 * sin(t * 3.1))).normalized()
	other.global_position = from + Vector3.UP * (1.30 + 0.10 * sin(t * 5.0)) + up * 2.36
	other.model.rotation = Vector3.ZERO
	var right := up.cross(Vector3.UP).normalized()
	other.model.global_basis = Basis(right, -up, right.cross(-up)) * Basis(Vector3.UP, 0.35 * flap) * Basis(Vector3.RIGHT, 0.10 * sin(t * 23.0))
	other.model.move(7.0, false)
	other.model.hanging = true
	other.model.panic = false
	other.model.spoon_in_hand = false


func _let_go() -> void:
	holding = false
	_look_from(false)
	hero.controllable = true
	for i in 2:
		hero.model.pose.point[i] = Vector3.ZERO
	_stand(duo.other)
	if blowing:
		duo.other.set_physics_process(false)


func _stand(other: OtherHalf) -> void:
	other.model.rotation = Vector3(0, other._facing, 0)
	other.model.hanging = false
	other.model.panic = false
	other.model.spoon_in_hand = false
	other.model.pose.point[0] = Vector3.ZERO
	other.global_position.y = maxf(other.global_position.y - 1.2, 0.05) if other.global_position.y > 1.0 else other.global_position.y
	other.velocity = Vector3.ZERO
	other.set_physics_process(true)


func _calm(was_held: bool) -> void:
	blowing = false
	_t = 0.0
	duo.busy = false
	if holding:
		_let_go()
	_stand(duo.other)
	duo.other.model.squash(0.4)
	Sfx.play_at("land", duo.other.global_position, 0.7, 1.2)
	over.emit(which, was_held)


## He was not there. Once around her, and back again. He did not fit either.
func _around_her() -> void:
	_gone = true
	var other := duo.other
	var from := other.global_position
	var a0 := atan2(from.z - blenda.global_position.z, from.x - blenda.global_position.x)
	other.model.hanging = false
	Sfx.play_at("whoosh", from, 1.2, 1.2)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var a := a0 + k * TAU * 1.4
		other.global_position = blenda.global_position + Vector3(cos(a), 0, sin(a)) * lerpf(FEET, 4.8, k) + Vector3.UP * lerpf(0.1, BlendaRig.RIM + 1.4, k)
		other.model.rotation = Vector3(k * 11.0, -a, k * 6.0), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sfx.play_at("clunk", blenda.rig.mouth(), 1.3, 0.8)
		get_tree().call_group("camera_shaker", "shake", 0.4))
	t.tween_interval(0.15)
	t.tween_method(func(k: float) -> void:
		var top := blenda.rig.mouth() + Vector3.UP * 1.5
		var goal := hero.global_position + Vector3(-1.4, 0.1, 1.4)
		other.global_position = top.lerp(goal, k) + Vector3.UP * 4.0 * sin(k * PI)
		other.model.rotation = Vector3(k * 14.0, 0, k * 3.0), 0.0, 1.0, 0.8)
	t.tween_callback(func() -> void:
		if active:
			_calm(false))
