class_name Truck
extends Node3D
## The big one, with a remote control. Nothing else in this room gets through a door.
##
## It stands there and looks at the door. One hit on the red stick and it starts its engine, takes a
## breath and goes. It does not have brakes, or at least nobody has ever used them.

signal started
signal going  ## it has taken its breath
signal at_the_door

const V := 0.105
const PARK := Vector3(-7.0, 0.0, -18.9)  ## in front of the dresser, nose to the door
const NOSE := 4.7  ## from its middle to its bumper
const FAST := 20.0
const WHEELS: Array[Vector3] = [Vector3(-28, 15, 17.5), Vector3(-28, 15, -17.5), Vector3(27, 15, 17.5), Vector3(27, 15, -17.5)]  ## in voxels, from its middle

enum State { PARKED, STARTING, DRIVING, BACKING, ACTING }

var state := State.PARKED
var body: VoxelBody
var speed := 0.0
var hurry := 1.0  ## below 1 for the moment before the crash

var _wheels: Array[Node3D] = []
var _lamps: Array[Light3D] = []
var _engine: AudioStreamPlayer3D
var _t := 0.0
var _told := false


static func park(room: Level) -> Truck:
	var t := Truck.new()
	room.add_child(t)
	t.body = room.make("room/truck_body", PARK, V, VoxelBody.Anchor.FLOOR, "metal", PI)
	t.body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	t.body.unbreakable = true
	t.body.heavy = true
	for at in WHEELS:
		var w := MeshInstance3D.new()
		w.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/room/truck_wheel.vox"), V)
		w.material_override = VoxelBody.MATERIAL
		w.position = at * V
		if at.z < 0.0:
			w.rotation.y = PI
		t.body.add_child(w)
		t._wheels.append(w)
	for z: float in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.position = Vector3(4.9, 3.2, z * 1.4)
		l.rotation = Vector3(-0.08, -PI * 0.5, 0)
		l.light_color = Color(1.0, 0.94, 0.76)
		l.light_energy = 14.0
		l.spot_range = 30.0
		l.spot_angle = 26.0
		l.visible = false
		t.body.add_child(l)
		t._lamps.append(l)
	return t


func is_moving() -> bool:
	return state != State.PARKED


## Where he has to stand.
func bed() -> Vector3:
	return body.global_transform * Vector3(-2.8, 3.46, 0)


func has_on_board(who: Node3D) -> bool:
	var p := body.global_transform.affine_inverse() * who.global_position
	return p.x > -4.8 and p.x < 4.6 and absf(p.z) < 2.6 and p.y > 1.6 and p.y < 9.0


func start() -> void:
	if state != State.PARKED:
		return
	state = State.STARTING
	_t = 0.0
	_told = false
	for l in _lamps:
		l.visible = true
	if _engine == null:
		_engine = Sfx.ambience("engine", body, body.global_position, 0.6, 22.0)
	_engine.volume_db = linear_to_db(0.7)
	Sfx.play_at("click", body.global_position + Vector3.UP * 3, 1.0)
	started.emit()


## Not today. Back to where it came from.
func back_off() -> void:
	state = State.BACKING
	speed = 0.0
	hurry = 1.0


## From now on a film says where it is. The engine keeps running.
func act() -> void:
	state = State.ACTING
	body.reset_physics_interpolation()
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func sound(pitch: float, loud := 0.7) -> void:
	if _engine:
		_engine.pitch_scale = pitch
		_engine.volume_db = linear_to_db(maxf(loud, 0.001))


## Turns the wheels as if it had driven this far.
func turn_wheels(by: float) -> void:
	for w in _wheels:
		if w.get_parent() == body:
			w.rotate_object_local(Vector3.BACK, -by / (16.0 * V) * (1.0 if w.position.z > 0.0 else -1.0))


func _physics_process(delta: float) -> void:
	if state == State.PARKED or state == State.ACTING:
		return
	_t += delta
	var x := body.global_position.x
	match state:
		State.STARTING:
			body.global_position = PARK + Vector3(sin(_t * 70.0) * 0.03, absf(sin(_t * 47.0)) * 0.04, 0)
			_engine.pitch_scale = 0.6 + 0.35 * absf(sin(_t * 3.6))
			if randf() < delta * 26.0:
				Debris.puff(body.global_transform * Vector3(-5.0, 1.9, 0.8), Color(0.45, 0.45, 0.48), 1, 0.14, 1.4, Vector3(4, 1, 0))
			if _t > 1.7:
				state = State.DRIVING
				body.global_position = PARK
				going.emit()
		State.DRIVING:
			speed = move_toward(speed, FAST, delta * 11.0)
			_roll(speed * delta * hurry)
			_engine.pitch_scale = (0.8 + speed * 0.045) * lerpf(0.6, 1.0, hurry)
			if x - NOSE < -36.6 and not _told:
				_told = true
				at_the_door.emit()
			if x < -66.0:
				stop()
		State.BACKING:
			speed = move_toward(speed, 7.0, delta * 9.0)
			_roll(-minf(speed * delta, PARK.x - x))
			_engine.pitch_scale = 0.7
			if fmod(_t, 0.7) < delta:
				Sfx.play_at("beep", body.global_position, 0.35, 0.6)
			if x >= PARK.x - 0.05:
				stop()


func stop() -> void:
	state = State.PARKED
	speed = 0.0
	if _engine:
		_engine.queue_free()
		_engine = null
	for l in _lamps:
		l.visible = false


func _roll(by: float) -> void:
	body.global_position.x -= by
	body.global_position.y = absf(sin(body.global_position.x * 1.3)) * 0.05
	turn_wheels(by)
	for b in VoxelBody.loose_ones():  # whatever lies in its way
		if b.freeze or b == body:
			continue
		var to := b.global_position - body.global_position
		if absf(to.z) < 3.0 and to.y < 5.0 and (to.x < 0.0) == (by > 0.0) and absf(to.x) < NOSE + 0.9 + absf(by):
			b.sleeping = false
			b.linear_velocity = Vector3(-signf(by) * (absf(speed) + 5.0), 6.0, signf(to.z + 0.01) * 7.0)
