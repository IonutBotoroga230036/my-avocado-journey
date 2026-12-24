class_name Vacuum
extends CharacterBody3D
## DUSTIN. Somebody seven years old gave him the name, and the eyes.
##
## He is not evil. He has found dirt, and two very large crumbs, and he is good at his job. Nothing
## hurts him. But he has one weakness: he can not leave a trail of dirt where it is. Follow, faster,
## faster, and whatever stands at the end of it, he finds out about it last.
##
## 1. On the landing: a trail of powder, straight into the gate.
## 2. On the platform: he looks where he is going now. At the edge he stops, and then he can be pushed.
## 3. In the hall: enough of that. Full power, and only one thing stops him: when he is full.

signal bumped(speed: float, into: Object, at: Vector3)  ## he ran into something
signal stands_at_the_edge
signal pushed(times: int)  ## somebody drove into him while he stood there
signal caught_him  ## the avocado was in his mouth. It is too big
signal ate  ## a whole heap
signal opened  ## finally
signal hit(at: Vector3)

enum State { ASLEEP, ACTING, CIRCLE, CHASE, BREATHE_IN, GULP, FOLLOW, DIZZY, EDGE, SLIP, AIM, RUSH, EAT, STUFFED, EMPTY, OFF }

const RADIUS := 4.1
const HIGH := 2.05
const MOUTH := 3.7  ## how far in front of his middle
const SMELLS := 17.0  ## how far away he finds a trail
const LAYER := 2
const GREY := Color(0.62, 0.60, 0.58)  ## what everything looks like that has been in there

@export var walks := 7.6  ## his speed when nothing special is going on
@export var fast := 25.0  ## on a trail
@export var breath := 1.6  ## seconds

var hero: Avocado
var hug: Hug
var trail: Trail
var level: Level
var state := State.ASLEEP
var energy := 100.0  ## for the bar at the top
var energy_max := 100.0
var stage := 1
var rig: VacuumRig
var ground := 0.0  ## the height of the floor he is on
var space := Rect2(-92.0, -27.3, 48.0, 16.8)  ## where his middle may be, x and z
var ledge := INF  ## he will not go further east than this, but only between the next two
var ledge_z := Vector2.ZERO
var rounds: Array[Vector3] = []  ## where he drives when he has lost them
var hits := 0  ## how often he was pushed at the edge
var patience := 11.0  ## seconds he stands there
var fill := 0  ## heaps he has eaten
var most := 4  ## and how many fit
var heaps: Array[DirtPatch] = []
var in_reach := true  ## off while they are somewhere he can not go
var gentle := false  ## he only drives around, and leaves them alone
var eager := 0.0  ## seconds less between two breaths
var no_way_back := Callable()  ## from here on he goes straight ahead, whatever the trail does

var _yaw := 0.0
var _speed := 0.0
var _t := 0.0  ## seconds in this state
var _rest := 2.0  ## until the next deep breath
var _round := 0
var _at := -1  ## the point of the trail he is heading for
var _run_out := 0.0
var _noise: AudioStreamPlayer3D
var _known := {}
var _look := 0.0
var _heap: DirtPatch
var _stuck := 0.0
var _nudged := -1.0
var _on_top := 0.0  ## seconds somebody has been standing on him


func _ready() -> void:
	add_to_group("vacuum")
	collision_layer = LAYER
	collision_mask = 0b11
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = RADIUS
	disc.height = HIGH - 0.35
	shape.shape = disc
	shape.position.y = 0.35 + disc.height * 0.5
	add_child(shape)
	rig = VacuumRig.new()
	add_child(rig)


## Takes his place on this floor. `yaw` 0 looks east.
func put(at: Vector3, yaw: float) -> void:
	global_position = at
	ground = at.y
	_yaw = yaw
	rotation.y = yaw
	_speed = 0.0
	velocity = Vector3.ZERO
	rig.lean = Vector2.ZERO
	reset_physics_interpolation()


func nose() -> Vector3:
	return global_position + global_basis.x * MOUTH + Vector3.UP * 0.7


func is_busy() -> bool:
	return state in [State.DIZZY, State.EDGE, State.SLIP, State.GULP, State.EAT, State.STUFFED]


func go(to: State) -> void:
	state = to
	_t = 0.0
	_nudged = -1.0
	rig.blink = 0.0
	rig.rattle = 0.0
	match to:
		State.ASLEEP, State.OFF:
			rig.mood = VacuumRig.OFF
			_speed = 0.0
		State.CIRCLE:
			rig.mood = VacuumRig.BLUE
		State.CHASE:
			rig.mood = VacuumRig.RED if stage == 3 else VacuumRig.BLUE
			_rest = maxf(_rest, 1.2)
		State.BREATHE_IN, State.AIM, State.RUSH:
			rig.mood = VacuumRig.RED
		State.FOLLOW, State.EAT:
			rig.mood = VacuumRig.WHITE
		State.DIZZY, State.EDGE:
			rig.mood = VacuumRig.YELLOW
			rig.blink = 3.0
			_speed = 0.0
		State.STUFFED:
			rig.mood = VacuumRig.RED
			rig.blink = 2.0
			rig.rattle = 1.0
			_speed = 0.0
	match to:
		State.BREATHE_IN: Sfx.play_at("inhale", nose(), 1.0, 0.8)
		State.AIM:
			rig.blink = 7.0
			Sfx.play_at("beep", global_position, 1.0, 0.7)


## Who he is after. Together or alone, that is always where the avocado is.
func _prey() -> Vector3:
	return hero.global_position


func _sees_him() -> bool:
	var p := _prey()
	return in_reach and absf(p.y - ground) < 7.0


func _physics_process(delta: float) -> void:
	_t += delta
	_rest -= delta
	_sound()
	if state in [State.ASLEEP, State.ACTING, State.OFF, State.SLIP]:
		rig.whiskers = move_toward(rig.whiskers, 0.0, delta * 30.0)
		return
	_let_small_things_through()
	rig.whiskers = move_toward(rig.whiskers, {State.RUSH: 34.0, State.FOLLOW: 26.0, State.BREATHE_IN: 30.0, State.EAT: 30.0, State.AIM: 24.0, State.STUFFED: 0.0, State.DIZZY: 3.0}.get(state, 12.0), delta * 60.0)
	match state:
		State.CIRCLE: _circle(delta)
		State.CHASE: _chase(delta)
		State.BREATHE_IN: _breathe_in(delta)
		State.GULP: _gulp(delta)
		State.FOLLOW: _follow(delta)
		State.DIZZY: _dizzy(delta)
		State.EDGE: _edge(delta)
		State.AIM: _take_aim(delta)
		State.RUSH: _rush(delta)
		State.EAT: _eat(delta)
		State.STUFFED: rig.lean = Vector2(0.02 * sin(_t * 23.0), 0.03 * sin(_t * 17.0))
		State.EMPTY: _stand(delta)
	rotation.y = _yaw
	global_position.y = ground


# --- driving ------------------------------------------------------------------------------------

func _ahead() -> Vector3:
	return Vector3(cos(_yaw), 0, -sin(_yaw))


## Turns towards `to` and drives. Returns how far off his nose still is.
func _drive(delta: float, to: Vector3, speed: float, turn: float, pull := 10.0) -> float:
	var way := to - global_position
	var off := wrapf(atan2(-way.z, way.x) - _yaw, -PI, PI)
	_yaw += clampf(off, -turn * delta, turn * delta)
	var go_ := speed * clampf(1.25 - absf(off), 0.12, 1.0)
	_speed = move_toward(_speed, go_, (pull if go_ > _speed else 26.0) * delta)
	_roll(delta)
	return off


func _roll(delta: float) -> void:
	var before := global_position
	velocity = _ahead() * _speed
	move_and_slide()
	# He knows every wall in this house.
	var p := global_position
	global_position = Vector3(clampf(p.x, space.position.x, space.end.x), ground, clampf(p.z, space.position.y, space.end.y))
	var way := _ahead()
	var hard := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().dot(way) < -0.55:
			hard = true
			if _speed > 11.0 and state in [State.FOLLOW, State.RUSH]:
				_bump(c.get_collider(), c.get_position())
				return
	if not hard and state in [State.FOLLOW, State.RUSH] and _speed > 11.0 and (global_position - p).dot(way) < -0.02:
		_bump(null, nose())
		return
	var came := (global_position - before).length()
	_stuck = _stuck + delta if came < _speed * delta * 0.3 and _speed > 2.0 else 0.0
	if _stuck > 0.5:  # like the real ones: turn a bit, try again
		_stuck = 0.0
		_yaw += randf_range(0.9, 1.8) * (1.0 if randf() < 0.5 else -1.0)
	_sweep()
	if ledge < INF and state != State.EDGE and p.z > ledge_z.x and p.z < ledge_z.y and p.x + RADIUS * 0.9 > ledge:
		_stop_at_the_edge()


func _bump(into: Object, at: Vector3) -> void:
	var speed := _speed
	_speed = 0.0
	global_position -= _ahead() * 0.7
	rig.shake_eyes(40.0)
	Sfx.play_at("crash", at, 1.0, 1.1)
	Sfx.play_at("clunk", at, 1.2, 0.8)
	get_tree().call_group("camera_shaker", "shake", clampf(speed / 30.0, 0.3, 0.8))
	Debris.puff(at + Vector3.UP * 0.6, Color("d8d4cc"), 12, 0.10, 5.0, -_ahead() * 4.0 + Vector3.UP * 3.0)
	var was := state
	go(State.DIZZY)
	if was == State.FOLLOW and trail and _at >= 0:
		trail.forget_until(_at + 9999)
		trail.eat(global_position, 9.0)
	_at = -1
	bumped.emit(speed, into, at)


# --- what he does all day ---------------------------------------------------------------------------

func _notice() -> bool:
	if not heaps.is_empty() and stage == 3 and fill < most:
		_heap = heaps.pop_front()
		if is_instance_valid(_heap):
			go(State.EAT)
			return true
	_look -= 1.0
	if _look > 0.0 or trail == null:
		return false
	_look = 8.0
	var n := trail.nearest(global_position + _ahead() * 2.0, SMELLS)
	if n < 0 or trail.left_after(n) < 4:
		return false
	_at = n
	go(State.FOLLOW)
	Sfx.play_at("beep", global_position, 1.0, 1.35)
	return true


## Around and around, like a shark.
func _circle(delta: float) -> void:
	if _notice():
		return
	if _sees_him() and not gentle and _t > 0.6:
		go(State.CHASE)
		return
	if rounds.is_empty():
		_stand(delta)
		return
	var to := rounds[_round % rounds.size()]
	if Vector2(to.x - global_position.x, to.z - global_position.z).length() < 3.0:
		_round += 1
	_drive(delta, to, walks * 0.85, 1.7)


func _stand(delta: float) -> void:
	_speed = move_toward(_speed, 0.0, 20.0 * delta)
	velocity = Vector3.ZERO


func _chase(delta: float) -> void:
	rig.lean = rig.lean.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
	if _notice():
		return
	if not _sees_him():
		if _t > 0.8:
			go(State.CIRCLE)
		return
	var to := _prey()
	var gap := Vector2(to.x - global_position.x, to.z - global_position.z).length()
	if to.y > ground + HIGH - 0.4 and gap < RADIUS:  # on his back
		_yaw += delta * 7.5
		_stand(delta)
		_on_top += delta
		if _on_top > 0.9:  # get off
			_on_top = 0.0
			Sfx.play_at("beep", global_position, 0.9, 0.8)
			Sfx.play_at("boing", global_position, 0.8)
			var out := (to - global_position) * Vector3(1, 0, 1)
			out = (out.normalized() if out.length() > 0.3 else -_ahead()) * 9.0 + Vector3.UP * 8.0
			if hug and hug.together():
				hug.ball.linear_velocity = out
			elif hero.controllable:
				hero.velocity = out
		return
	_on_top = 0.0
	var off := _drive(delta, to, walks if stage < 3 else walks * 0.72, 2.3)
	if gentle:
		return
	if stage == 3 and gap < RADIUS + 1.1 and absf(off) < 0.5 and _rest < 1.2 and to.y < ground + HIGH:
		_swallow_him()  # before that he always takes a breath first, and that you can see
		return
	if _rest > 0.0:
		return
	if stage == 3:
		if absf(off) < 0.30 and gap > 6.5:
			go(State.AIM)
	elif absf(off) < 0.45 and gap < (11.0 if stage == 1 else 7.5):
		go(State.BREATHE_IN)


## Everything in front of him flies towards his mouth.
func _breathe_in(delta: float) -> void:
	if _notice():
		return
	var strong := _t > 0.55
	rig.blink = 0.0 if strong else 8.0
	_drive(delta, _prey(), 9.6 if strong else 1.5, 1.5 if strong else 2.6, 24.0)
	if state != State.BREATHE_IN:
		return
	if strong:
		_pull(delta, 1.0)
		if state != State.BREATHE_IN:
			return
	if _t > 0.55 + breath or not _sees_him():
		_rest = maxf(randf_range(2.8, 4.2) - eager, 0.9) if stage == 1 else randf_range(5.0, 7.0)
		go(State.CHASE)


func _pull(delta: float, power: float) -> void:
	var mouth := nose()
	var way := _ahead()
	for i in 2:
		var side := way.cross(Vector3.UP) * randf_range(-3.6, 3.6)
		var from := mouth + way * randf_range(3.0, 9.5) + side + Vector3.UP * randf_range(-0.4, 0.8)
		Debris.puff(from, Color(0.86, 0.85, 0.84), 1, 0.08, 0.6, (mouth - from) * 3.0 + Vector3.UP * 3.0)
	var to := _prey() - mouth
	var flat := Vector3(to.x, 0, to.z)
	var gap := flat.length()
	if in_reach and gap < 10.5 and absf(to.y) < 4.5 and (gap < 2.2 or way.angle_to(flat) < 0.62):
		var pull := -flat.normalized() * lerpf(1.0, 0.35, gap / 10.5) * power
		if hug and hug.together():
			hug.ball.apply_central_force(pull * hug.ball.mass * 30.0)
		elif hero.controllable:
			hero.shove(pull * 78.0 * delta)
		if gap < 1.75 and to.y < 1.4 and to.y > -1.6:
			_swallow_him()
			return
	for b in VoxelBody.loose_ones():
		if b.freeze or b.volume() > 3.0:
			continue
		var off := b.global_position - mouth
		if off.length() < 9.0 and way.dot(off.normalized()) > 0.5:
			b.sleeping = false
			b.linear_velocity = b.linear_velocity.lerp(-off.normalized() * 11.0 + Vector3.UP * 1.5, 0.12)
		if off.length() < 1.7 and b.volume() < 0.9:
			_take_in(b)


## Gone. Something small rattles in his box.
func _take_in(b: VoxelBody) -> void:
	Sfx.play_at("tock", b.global_position, 0.6, randf_range(1.2, 1.7))
	Stats.add("sucked")
	b.queue_free()
	rig.dust = minf(rig.dust + 0.006, 1.0)


func _swallow_him() -> void:
	if hero.is_safe():
		return
	if hug and hug.together():
		hug.break_up(Vector3.UP * 6.0)
	go(State.GULP)
	Sfx.play_at("gulp", nose(), 1.2)
	Sfx.play_at("grumble", nose(), 0.9, 1.3)
	Debris.puff(nose(), GREY, 10, 0.10, 3.0)
	hero.take_hit(global_position - hero.global_position, 10.0, 14.0)
	_spit_him_out()
	_rest = 3.6 if stage != 2 else 6.5  # there is so little room up there
	caught_him.emit()


## Too large. He comes out at the top, and flies to where there is some room: never into a corner.
func _spit_him_out() -> void:
	var middle := space.get_center()
	var free := Vector3(middle.x - global_position.x, 0, middle.y - global_position.z)
	free = free.normalized() if free.length() > 2.0 else -_ahead()
	var top := rig.pop()
	hero.global_position = top + Vector3.UP * 0.4
	hero.velocity = free * 9.0 + Vector3.UP * 10.5
	hero.model.set_dust(GREY, 0.30)
	hero.reset_physics_interpolation()
	Sfx.play_at("cork", top, 1.3, 0.7)
	Debris.puff(top, GREY, 22, 0.12, 5.0, free * 3.0 + Vector3.UP * 6.0)


## That did not fit.
func _gulp(delta: float) -> void:
	_stand(delta)
	rig.lean = Vector2(0.06 * sin(_t * 30.0) * maxf(1.0 - _t, 0.0), 0.0)
	if _t > 1.7:
		go(State.CHASE)


# --- his weakness -------------------------------------------------------------------------------------

func _follow(delta: float) -> void:
	if _at >= 0:
		while true:
			var next := trail.after(_at)
			if next < 0:
				break
			var gap := trail.point(_at) - global_position
			if Vector2(gap.x, gap.z).length() > 3.4 and Vector2(gap.x, gap.z).dot(Vector2(_ahead().x, _ahead().z)) > -1.0:
				break
			_at = next
		if not trail.has_point(_at):
			_at = -1
		else:
			var to := trail.point(_at)
			trail.eat(global_position + _ahead() * 2.0, 3.5)
			_pull_crumbs()
			if trail.after(_at) < 0 and Vector2(to.x - global_position.x, to.z - global_position.z).length() < 3.4:
				_at = -1
				_run_out = 0.75
			else:
				_race(delta, to)
				_make_way()
				return
	_run_out -= delta
	trail.eat(global_position + _ahead() * 2.0, 3.6)
	_roll(delta)
	if state != State.FOLLOW:
		return
	if _run_out <= 0.0:
		trail.wipe_points()
		_rest = 1.6
		go(State.CHASE)


## He is fast, he is heavy, and nobody has ever told him about corners. A sharp turn at the end of a
## trail is one that he does not take.
func _race(delta: float, to: Vector3) -> void:
	var way := to - global_position
	var off := wrapf(atan2(-way.z, way.x) - _yaw, -PI, PI)
	var turn := minf(6.5, 58.0 / maxf(_speed, 1.0))
	if _speed > 11.0 and no_way_back.is_valid() and no_way_back.call(global_position, _ahead()):
		turn = 0.0
	_yaw += clampf(off, -turn * delta, turn * delta)
	if absf(off) < 1.25 or turn == 0.0:
		_speed = move_toward(_speed, fast, 15.0 * delta)
	else:
		_speed = move_toward(_speed, 6.0, 8.0 * delta)
	_roll(delta)


## On a trail he does not even notice them. Whoever is in his way gets pushed to the side.
func _make_way() -> void:
	if state != State.FOLLOW:
		return
	var to := (_prey() - global_position) * Vector3(1, 0, 1)
	if to.length() > RADIUS + 1.5 or _prey().y > ground + HIGH or to.dot(_ahead()) < 0.0 or _t - _nudged < 0.4:
		return
	_nudged = _t
	var side := _ahead().cross(Vector3.UP)
	if side.dot(to) < 0.0:
		side = -side
	var push := side * 13.0 + _ahead() * 5.0 + Vector3.UP * 8.0
	Sfx.play_at("boing", _prey(), 0.7)
	if hug and hug.together():
		hug.ball.linear_velocity = push
	elif hero.controllable:
		hero.velocity = push


func _pull_crumbs() -> void:
	if Engine.get_physics_frames() % 3 == 0:
		var from := nose() + _ahead() * randf_range(0.6, 2.4) + _ahead().cross(Vector3.UP) * randf_range(-1.2, 1.2) - Vector3.UP * 0.5
		Debris.puff(from, trail.color, 1, 0.09, 0.6, (nose() - from) * 5.0 + Vector3.UP * 2.0)


func _dizzy(_delta: float) -> void:
	var left := maxf(1.0 - _t / 2.6, 0.0)
	rig.lean = Vector2(0.05 * sin(_t * 21.0) * left, 0.07 * sin(_t * 13.0) * left)
	if fmod(_t, 0.5) < 0.02:
		rig.shake_eyes(18.0)
	if _t > 2.6:
		_rest = 1.4
		go(State.CHASE)


# --- the edge ---------------------------------------------------------------------------------------------

## "Stairs detected."
func _stop_at_the_edge() -> void:
	go(State.EDGE)
	if trail:
		trail.wipe_points()
	_at = -1
	Sfx.play_at("skid", global_position, 0.7, 1.4)
	Sfx.play_at("beep", global_position, 1.1, 0.6)
	stands_at_the_edge.emit()


func _edge(delta: float) -> void:
	_yaw = lerp_angle(_yaw, 0.0, 1.0 - exp(-9.0 * delta))
	global_position.x = lerpf(global_position.x, ledge - RADIUS * 0.72, 1.0 - exp(-7.0 * delta))
	rig.lean = rig.lean.lerp(Vector2(0.075 + 0.02 * sin(_t * 9.0), 0.0), 1.0 - exp(-6.0 * delta))
	if fmod(_t, 0.62) < delta:
		Sfx.play_at("beep", global_position, 0.6, 0.75)
	if _t > patience:
		patience += 3.0  # nobody pushed him? Next time he waits a little longer
		_rest = 3.0
		_speed = 0.0
		global_position.x -= 1.6
		_yaw = PI
		go(State.CHASE)


func hit_by_ball(who: HugBall, at: Vector3, speed: Vector3) -> void:
	hit.emit(at)
	var hard := speed.length()
	Sfx.play_at("clang", at, clampf(hard / 24.0, 0.3, 1.1), 0.8)
	rig.shake_eyes(hard)
	Debris.puff(at, Color("fff2c0"), 6, 0.06, 4.0)
	if state == State.EDGE and speed.x > 7.0 and who.global_position.x < global_position.x - 1.0:
		hits += 1
		get_tree().call_group("camera_shaker", "shake", 0.6)
		pushed.emit(hits)


## Nearly. He slides over the edge, and comes back.
func nearly_falls() -> void:
	state = State.SLIP
	var from := global_position
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		global_position = from + Vector3(2.2 * k, 0, 0)
		rig.lean = Vector2(0.10 + 0.30 * k, 0.0), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(func(k: float) -> void:
		rig.lean = Vector2(0.40 + 0.06 * sin(k * 19.0), 0.0), 0.0, 1.0, 0.9)
	t.tween_callback(func() -> void: Sfx.play_at("engine", global_position, 0.7, 1.7))
	t.tween_method(func(k: float) -> void:
		global_position = from + Vector3(2.2 - 4.6 * k, 0, 0)
		rig.lean = Vector2(0.40 * (1.0 - k), 0.0), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_yaw = 0.0
		_speed = 0.0
		_rest = 1.0
		go(State.CHASE))


# --- full power -------------------------------------------------------------------------------------------

func _take_aim(delta: float) -> void:
	var way := _prey() - global_position
	var off := wrapf(atan2(-way.z, way.x) - _yaw, -PI, PI)
	if _t < 0.6:
		_yaw += clampf(off, -2.6 * delta, 2.6 * delta)
	_speed = 0.0
	velocity = -_ahead() * 2.0
	move_and_slide()
	rig.lean = rig.lean.lerp(Vector2(-0.10, 0.0), 1.0 - exp(-8.0 * delta))
	if _t > 0.95:
		_speed = 14.0
		Sfx.play_at("whoosh", global_position, 1.2, 0.7)
		go(State.RUSH)


func _rush(delta: float) -> void:
	rig.lean = rig.lean.lerp(Vector2(0.05, 0.0), 1.0 - exp(-8.0 * delta))
	_speed = move_toward(_speed, 28.0, 46.0 * delta)
	_pull(delta, 0.55)
	if state != State.RUSH:
		return
	_roll(delta)
	if state == State.RUSH and _t > 1.5:
		_rest = randf_range(1.4, 2.4)
		go(State.CHASE)


## Dirt. Finally.
func _eat(delta: float) -> void:
	if not is_instance_valid(_heap):
		go(State.CHASE)
		return
	var to := _heap.global_position - global_position
	var gap := Vector2(to.x, to.z).length()
	if gap > MOUTH + 0.8 and _t < 6.0 and rig.get_meta("eating", 0.0) <= 0.0:
		_drive(delta, _heap.global_position, 13.0, 4.5, 22.0)
		return
	_stand(delta)
	var k: float = rig.get_meta("eating", 0.0) + delta / 2.0
	rig.set_meta("eating", k)
	_heap.scale = Vector3.ONE * maxf(1.0 - k, 0.02)
	rig.lean = Vector2(0.04 + 0.04 * sin(_t * 19.0), 0.0)
	if Engine.get_physics_frames() % 2 == 0:
		var from := _heap.global_position + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)) * (1.0 - k)
		Debris.puff(from, _heap.color, 1, 0.13, 1.0, (nose() - from) * 3.4 + Vector3.UP * 3.0)
	if k >= 1.0:
		rig.set_meta("eating", 0.0)
		_heap.queue_free()
		_heap = null
		fill += 1
		rig.dust = clampf(fill / float(most), 0.0, 1.0)
		Sfx.play_at("grumble", global_position, 1.0, 1.1)
		_rest = 1.8
		go(State.CHASE)
		ate.emit()


func hit_by_seed(at: Vector3, speed: float, _charge: float) -> void:
	hit.emit(at)
	Sfx.play_at("clang", at, 0.8, 1.3)
	Debris.puff(at, Color("fff2c0"), 7, 0.06, 4.0)
	rig.shake_eyes(speed)
	if state == State.STUFFED and _t > 0.4:
		open_up()


## Whatever was in there wants out.
func open_up() -> void:
	if state != State.STUFFED:
		return
	go(State.EMPTY)
	opened.emit()


# --- small things --------------------------------------------------------------------------------------------

## Loose things never stop him. They fly, or they break.
func _let_small_things_through() -> void:
	if Engine.get_physics_frames() % 6 != 0:
		return
	for b in VoxelBody.loose_ones():
		if not _known.has(b):
			_known[b] = true
			add_collision_exception_with(b)
			b.tree_exiting.connect(func() -> void: _known.erase(b), CONNECT_ONE_SHOT)


func ignore(b: PhysicsBody3D) -> void:
	if b:
		add_collision_exception_with(b)


func _sweep() -> void:
	if _speed < 1.0:
		return
	var way := _ahead()
	for b in VoxelBody.loose_ones():
		if b.freeze:
			continue
		var off := (b.global_position - global_position) * Vector3(1, 0, 1)
		if off.length() > RADIUS + 0.7 or absf(b.global_position.y - ground) > 3.0:
			continue
		b.sleeping = false
		if off.normalized().dot(way) > 0.2 and b.volume() < 0.9 and off.length() < RADIUS + 0.3:
			_take_in(b)
			continue
		b.linear_velocity = off.normalized() * (_speed * 0.8 + 4.0) + Vector3.UP * (2.0 + _speed * 0.16)


func _sound() -> void:
	var on := state not in [State.ASLEEP, State.OFF]
	if on and _noise == null:
		_noise = Sfx.ambience("vacuum", self, global_position + Vector3.UP, 0.35, 24.0)
	if _noise == null:
		return
	if not on:
		_noise.queue_free()
		_noise = null
		return
	var hard := state in [State.BREATHE_IN, State.RUSH, State.EAT, State.FOLLOW]
	var pitch := 0.80 + _speed * 0.014 + (0.38 if hard else 0.0) - (0.35 if state in [State.DIZZY, State.STUFFED] else 0.0)
	_noise.pitch_scale = lerpf(_noise.pitch_scale, maxf(pitch, 0.4), 0.12)
	_noise.volume_db = lerpf(_noise.volume_db, linear_to_db(0.62 if hard else 0.30), 0.12)
