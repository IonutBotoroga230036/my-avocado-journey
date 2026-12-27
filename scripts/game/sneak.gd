class_name Sneak
extends Node
## The part of the kitchen where nobody may wake the cat.
##
## The cat hears every sound the player hears (see Sfx.heard), and every sound fills up
## `noise`. Too loud? Then one eye opens, and he had better be an ordinary avocado for a
## moment: no legs, no face, no moving. If he moves while it can see him, it wakes up.
## While the fridge hums it hears next to nothing.
##
## A few normal steps are fine, a few more are not. So he tiptoes, and he runs when it hums.

signal woke
signal almost  ## it would have woken up, but this once it thinks it was a dream
signal peeked  ## an eye opened
signal relaxed  ## and closed again, nothing but fruit
signal hummed(on: bool)

enum State { OFF, ASLEEP, PEEKING }

## How much each sound bothers a sleeping cat. What is not in here it does not care about.
const LOUD := {"glass": 0.60, "metal": 0.50, "wood": 0.34, "stone": 0.50, "paper": 0.16, "plant": 0.14, "crunch": 0.26, "squeak": 0.62, "clunk": 0.50,
	"dash": 0.24, "jump": 0.07, "jump2": 0.07, "throw": 0.06, "seed_hit": 0.32, "slam": 1.0, "twang": 0.06, "stick": 0.07, "tink": 0.14, "climb": 0.02, "splat": 0.20, "hurt": 0.30, "crash": 1.0}
const STEP := 0.088
const PEEK_AT := 0.72  ## one eye opens
const PEEK_TIME := 2.7
const CLOSE := 15.0  ## nearer than this it is restless and looks by itself now and then
const HUM := 7.0  ## seconds

var hero: Avocado
var cat: Cat
var kitchen: Kitchen
var state := State.OFF
var noise := 0.0  ## 0..1
var humming := false
var eye_open := 0.0  ## for the picture on the screen
var ears := 0.0
var peeks := 0
var mercy := 1  ## how often it goes back to sleep although it saw him
var heard_from := Vector3.INF

var _t := 0.0
var _stood := 0.0  ## seconds he has been on the ground since the eye opened
var _quiet := 9.0
var _hum := 6.0
var _restless := 8.0
var _bed: VoxelBody
var _motor: AudioStreamPlayer3D
var _snore: AudioStreamPlayer3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Sfx.heard.connect(_on_heard)


func _exit_tree() -> void:
	Sfx.heard.disconnect(_on_heard)


func start() -> void:
	state = State.ASLEEP
	noise = 0.0
	_quiet = 9.0
	_restless = 9.0
	mercy = 1
	_bed = kitchen.body("CatBed")
	if _motor == null:
		_motor = Sfx.ambience("fridge_hum", kitchen, Kitchen.DOORSTEP + Vector3(0, -9, 0), 0.02, 26.0)
		_snore = Sfx.ambience("snore", cat, cat.global_position + Vector3.UP * 2.0, 0.5, 9.0)


func stop() -> void:
	state = State.OFF
	eye_open = 0.0
	cat.rig.listen_to = Vector3.INF
	cat.rig.wink = 0.0
	hero.pretend = false
	for sound: AudioStreamPlayer3D in [_motor, _snore]:
		if sound:
			sound.queue_free()
	_motor = null
	_snore = null


## A sound somewhere in the room. How loud is it from where the cat lies?
func _on_heard(what: String, at: Vector3, volume: float) -> void:
	if state == State.OFF:
		return
	if at == Vector3.INF:
		at = hero.global_position
	var much := 0.0
	if what == "land":
		# Steps are nothing. Falling off something is a lot.
		var fall := clampf((volume * 20.0 - 6.0) / 10.0, 0.0, 1.0)
		much = STEP if volume < 0.15 else 0.05 + 0.55 * pow(fall, 2.2)
	else:
		much = float(LOUD.get(what, 0.0)) * volume
	if much > 0.0:
		disturb(much, at)


func disturb(much: float, at: Vector3) -> void:
	var gap := at.distance_to(cat.rig.head.global_position)
	much *= clampf(1.5 - gap / 62.0, 0.62, 1.5)
	if humming:
		much *= 0.12
	noise = minf(noise + much, 1.0 if state == State.PEEKING and _t > 0.5 else 0.97)
	_quiet = 0.0
	if much > 0.015:
		heard_from = at


func _physics_process(delta: float) -> void:
	if state == State.OFF:
		return
	_t += delta
	_quiet += delta
	_keep_humming(delta)
	var near := hero.global_position.distance_to(cat.global_position) < CLOSE
	match state:
		State.ASLEEP:
			if _quiet > 0.45:
				noise = maxf(noise - delta * 0.13, 0.0)
			_restless -= delta * (1.0 if near else 0.0)
			if noise > PEEK_AT or _restless < 0.0:
				_peek()
		State.PEEKING:
			_stood += delta if hero.is_on_floor() else 0.0
			if _t > 0.6 and _is_moving() and can_see():
				noise = minf(noise + delta * 0.8, 1.0)
				_quiet = 0.0
			elif _quiet > 0.3:
				noise = maxf(noise - delta * 0.10, 0.0)
			if noise >= 1.0 and mercy > 0:
				mercy -= 1
				noise = 0.45
				_t = -1.2  # it has a good long look
				_stood = 0.0
				Sfx.play_at("yawn", cat.global_position + Vector3.UP * 2.0, 0.5, 1.1)
				almost.emit()
			elif noise >= 1.0:
				var where := heard_from
				stop()
				heard_from = where
				woke.emit()
				return
			if _t > PEEK_TIME:
				state = State.ASLEEP
				noise = minf(noise, 0.2)
				_restless = randf_range(8.0, 13.0)
				relaxed.emit()
	hero.pretend = state == State.PEEKING
	_show(delta)


func _peek() -> void:
	state = State.PEEKING
	_t = 0.0
	_stood = 0.0
	_restless = 99.0
	noise = minf(noise, 0.8)
	peeks += 1
	Stats.add("peeks")
	Sfx.play_at("chirp", cat.global_position + Vector3.UP * 2.0, 0.35, 0.7)
	peeked.emit()


## Nobody can stop in the middle of a jump, so the one he was in does not count.
func _is_moving() -> bool:
	if not hero.is_on_floor():
		return _stood > 0.0
	return _stood > 0.22 and Vector2(hero.velocity.x, hero.velocity.z).length() > 0.8


## How much of the humming is left, 1..0.
func hum_left() -> float:
	return clampf(_hum / HUM, 0.0, 1.0) if humming else 0.0


## A straight line from its eye to him, with nothing in between.
func can_see() -> bool:
	var from := cat.rig.head.global_position + Vector3.UP * 1.4
	var ignore: Array[RID] = [hero.get_rid(), cat.get_rid()]
	if is_instance_valid(_bed):
		ignore.append(_bed.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(from, hero.global_position + Vector3.UP * 1.0, 0b11, ignore)
	return cat.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## A fridge with its door open has a lot of work to do.
func _keep_humming(delta: float) -> void:
	_hum -= delta
	if _hum <= 0.0:
		humming = not humming
		_hum = HUM if humming else randf_range(11.0, 14.0)
		var before := noise
		Sfx.play_at("clunk", Kitchen.DOORSTEP + Vector3(0, -9, 0), 0.25, 1.4)
		noise = before  # that was not him
		hummed.emit(humming)
	_motor.volume_db = lerpf(_motor.volume_db, linear_to_db(1.1 if humming else 0.02), 1.0 - exp(-3.0 * delta))


## What the cat does with its face.
func _show(delta: float) -> void:
	var peeking := state == State.PEEKING
	eye_open = move_toward(eye_open, 1.0 if peeking and _t > 0.25 else 0.0, delta * 5.0)
	ears = lerpf(ears, clampf(noise * 1.3, 0.0, 1.0) if not peeking else 1.0, 1.0 - exp(-9.0 * delta))
	var rig := cat.rig
	rig.listen_to = heard_from if ears > 0.22 else Vector3.INF
	rig.wink = 1.0
	rig.eyes_open = eye_open
	rig.pupils = 0.05 if kitchen.daylight > 0.5 else 0.6
	rig.head_drop = -0.35 if peeking else 0.0
	rig.look_at_point = hero.global_position + Vector3.UP if peeking else Vector3.INF
	rig.tail_speed = 3.0 if peeking else 0.7
	_snore.volume_db = lerpf(_snore.volume_db, linear_to_db(0.02 if peeking or noise > 0.45 else 0.5), 1.0 - exp(-5.0 * delta))
