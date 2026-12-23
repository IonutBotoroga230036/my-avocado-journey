class_name Crow
extends Node3D
## It has the seed, because the seed is shiny. It flies from one high place to the next, sits down,
## and laughs. A few hits, and it lets go.

signal caught(times: int)
signal gave_up

enum State { FLY, SIT, HIT, GONE }

const V := 0.085
const FLY_SPEED := 12.5

var spots: Array[Vector3] = []  ## where it likes to sit
var state := State.SIT
var hits := 0
var enough := 5
var velocity := Vector3.ZERO
var afraid_of: Node3D  ## when this comes close, it leaves

var _t := 0.0
var _stay := 3.0
var _to := 0
var _safe := 0.0
var _phase := 0.0
var _flap := 1.0
var _fold := 1.0
var _body: Node3D
var _head: Node3D
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []
var claws: Node3D  ## what it carries hangs here
var _sound := 0.0
var _peck := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body = _part("crow_body", self, Vector3.ZERO, Vector3(15, 11, 30))
	_head = _part("crow_head", _body, Vector3(0, 0.30, 1.05), Vector3(7, 6, 6))
	for s: float in [1.0, -1.0]:
		var wing := Node3D.new()
		_body.add_child(wing)
		wing.position = Vector3(s * 0.42, 0.28, 0.72)
		wing.scale.x = s
		_mesh("crow_wing_in", wing, Vector3(0, 3, 25))
		var tip := Node3D.new()
		wing.add_child(tip)
		tip.position = Vector3(28.5 * V, 0, 0)
		_mesh("crow_wing_out", tip, Vector3(0, 3, 29))
		_wings.append(wing)
		_tips.append(tip)
	claws = Node3D.new()
	_body.add_child(claws)
	claws.position = Vector3(0, -1.05, 0.1)


func _part(model: String, parent: Node3D, at: Vector3, middle: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	_mesh(model, n, middle)
	return n


func _mesh(model: String, parent: Node3D, middle: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/%s.vox" % model), V, -middle * V)
	mi.material_override = CatRig.MATERIAL  # fades when it flies right in front of the camera
	parent.add_child(mi)


func start(at: int) -> void:
	_to = at
	global_position = spots[at] + Vector3.UP * 1.0
	state = State.SIT
	_t = 0.0
	_stay = 3.0


func can_be_hit() -> bool:
	return _safe <= 0.0 and state in [State.FLY, State.SIT]


## Paws.
func hit(from: Vector3) -> void:
	if not can_be_hit():
		return
	hits += 1
	_safe = 2.2
	state = State.HIT
	_t = 0.0
	velocity = from.normalized() * 6.0 + Vector3.UP * 14.0
	Debris.puff(global_position, Color("2a2a3a"), 26, 0.13, 5.0, Vector3.UP * 2.0)
	Sfx.play_at("caw", global_position, 1.2, 1.25)
	Sfx.play_at("flap", global_position, 1.0, 0.8)
	caught.emit(hits)
	if hits >= enough:
		gave_up.emit()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_safe -= delta
	_sound -= delta
	match state:
		State.SIT: _sit(delta)
		State.FLY: _fly(delta)
		State.HIT:
			velocity.y -= 22.0 * delta
			global_position += velocity * delta
			_body.rotation.z += delta * 13.0
			_flap = 1.6
			_fold = move_toward(_fold, 0.0, delta * 6.0)
			if _t > 0.6:
				_body.rotation.z = 0.0
				if hits >= enough:
					state = State.GONE
					velocity = Vector3(randf_range(-3, 3), 9.0, randf_range(-3, 3))
				else:
					_leave()
		State.GONE:
			velocity.y = lerpf(velocity.y, 7.0, delta)
			global_position += velocity * delta
			_face(velocity, delta)
			if _t > 5.0:
				visible = false
				set_process(false)
	_beat(delta)


func _sit(delta: float) -> void:
	velocity = Vector3.ZERO
	global_position = global_position.lerp(spots[_to] + Vector3.UP * 1.0, 1.0 - exp(-10.0 * delta))
	_body.rotation.x = lerpf(_body.rotation.x, -0.25, 1.0 - exp(-6.0 * delta))
	_fold = move_toward(_fold, 1.0, delta * 4.0)
	_flap = move_toward(_flap, 0.0, delta * 4.0)
	_peck += delta
	_head.rotation = Vector3(0.15 * sin(_peck * 2.0), 0.9 * signf(sin(_peck * 1.7)) * smoothstep(0.2, 0.5, absf(sin(_peck * 1.7))), 0)
	if _sound <= 0.0:
		_sound = randf_range(1.8, 3.4)
		Sfx.play_at("caw", global_position, 0.9, randf_range(0.9, 1.1))
	if _t > _stay or (is_instance_valid(afraid_of) and _t > 0.9 and afraid_of.global_position.distance_to(global_position) < 5.5):
		_leave()


func _leave() -> void:
	var state_before := state
	state = State.FLY
	_t = 0.0
	var old := _to
	for i in 12:  # after a hit it goes far away
		_to = randi() % spots.size()
		if _to != old and (i > 8 or state_before != State.HIT or spots[_to].distance_to(global_position) > 24.0):
			break
	Sfx.play_at("flap", global_position, 0.9)
	velocity = Vector3.UP * 6.0


func _fly(delta: float) -> void:
	var goal := spots[_to] + Vector3.UP * 1.0
	var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	var cruise := goal + Vector3.UP * minf(flat * 0.22, 4.5)
	var way := global_position.direction_to(cruise)
	var fast := FLY_SPEED * (1.0 + 0.16 * hits) * clampf(flat / 5.0, 0.45, 1.0)
	velocity = velocity.lerp(way * fast, 1.0 - exp(-2.6 * delta))
	global_position += velocity * delta
	_face(velocity, delta)
	_head.rotation = _head.rotation.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	_fold = move_toward(_fold, 0.0, delta * 5.0)
	_flap = move_toward(_flap, 0.35 if velocity.y < -2.0 else 1.0, delta * 3.0)
	if flat < 1.0 and absf(goal.y - global_position.y) < 1.2:
		state = State.SIT
		_t = 0.0
		_stay = randf_range(2.6, 4.4)


func _face(way: Vector3, delta: float) -> void:
	if Vector2(way.x, way.z).length() > 0.5:
		var want := atan2(way.x, way.z)  # its beak points to +z
		var off := angle_difference(rotation.y, want)
		rotation.y += off * (1.0 - exp(-6.0 * delta))
		_body.rotation.z = lerpf(_body.rotation.z, clampf(-off, -0.7, 0.7), 1.0 - exp(-5.0 * delta))
	_body.rotation.x = lerpf(_body.rotation.x, clampf(-way.y * 0.05, -0.5, 0.5), 1.0 - exp(-5.0 * delta))


func _beat(delta: float) -> void:
	var before := sin(_phase)
	_phase += delta * lerpf(4.0, 15.0, clampf(_flap, 0.0, 1.0))
	var up := sin(_phase)
	if before > 0.0 and up <= 0.0 and _flap > 0.5:
		Sfx.play_at("flap", global_position, 0.5, randf_range(0.9, 1.1))
	for i in 2:
		var open := 1.0 - _fold
		_wings[i].rotation = Vector3(0, 1.15 * _fold, (up * 0.75 * _flap + 0.12) * open - 0.10 * _fold)
		_tips[i].rotation = Vector3(0, 0.45 * _fold, (sin(_phase - 0.9) * 0.55 * _flap) * open)
	_body.position.y = -up * 0.18 * _flap * (1.0 - _fold)
