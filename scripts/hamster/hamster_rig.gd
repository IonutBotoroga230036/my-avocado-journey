class_name HamsterRig
extends Node3D
## The body of the hamster: voxel parts, posed by code. hamster.gd (the brain, if you want to call
## it that) sets the values under "Pose", and this script works out where everything goes.
## It looks towards -z and stands on y = 0.

const V := 0.095
const DIR := "res://assets/hamster/%s.vox"
const MATERIAL := preload("res://shaders/cat_material.tres")

# --- Pose (set these from outside) ---
var speed := 0.0  ## how fast it runs, drives the legs
var rear := 0.0  ## 1 = sits up on its behind
var cheeks := 0.12  ## 0 = empty, 1 = full
var bulge := 0.0  ## something is going on in there
var jaw := 0.0
var eyes_open := 1.0
var angry := 0.0
var dizzy := 0.0
var belly_up := 0.0  ## on its back, legs in the air
var stuffing := 0.0  ## both hands push something into its mouth
var hug := 0.0  ## holds its cheeks
var puff := 0.0  ## every single hair stands up
var squash := 0.0
var look_at_point := Vector3.INF
var asleep := 0.0
var shiver := 0.0

var mouth: Node3D
var head: Node3D

var _turn: Node3D
var _whole: Node3D  ## rolls over
var _body: Node3D
var _jaw: Node3D
var _cheeks: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _crosses: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _tail: Node3D
var _parts: Array[MeshInstance3D] = []
var _smooth := {}
var _time := randf() * 9.0
var _phase := 0.0
var _look := Vector2.ZERO
var _blink := 2.0


func _ready() -> void:
	_turn = _joint(self, Vector3.ZERO)
	_turn.rotation.y = PI  # the models look to +z
	_whole = _joint(_turn, Vector3(0, 1.75, 0))
	_body = _part(_whole, "body", Vector3(0, -1.65, -0.5), Vector3(22, 0, 26))
	_tail = _part(_body, "tail", Vector3(0, 1.3, -2.35), Vector3(3, 3, 6))
	head = _part(_whole, "head", Vector3(0, 0.62, 1.55), Vector3(18, 13, 10))
	_jaw = _part(head, "jaw", Vector3(0, -0.85, 1.05), Vector3(8, 4, 0))
	mouth = _joint(head, Vector3(0, -0.75, 2.1))
	for s: float in [-1.0, 1.0]:
		_cheeks.append(_part(head, "cheek", Vector3(s * 0.92, -0.45, 0.62), Vector3(13, 13, 13)))
		var ear := _part(head, "ear", Vector3(s * 1.05, 1.12, -0.15), Vector3(6, 1, 1.5))
		ear.rotation = Vector3(-0.2, s * 0.35, -s * 0.35)
		_ears.append(ear)
		var socket := _joint(head, Vector3(s * 0.84, 0.46, 1.20))
		socket.rotation = Vector3(-0.15, s * 0.55, 0)
		_eyes.append(_part(socket, "eye", Vector3.ZERO, Vector3(5.5, 6, 1)))
		var cross := _part(socket, "eye_dizzy", Vector3.ZERO, Vector3(5.5, 6, 1))
		cross.visible = false
		_crosses.append(cross)
		_lids.append(_part(socket, "lid", Vector3(0, 0, 0.03), Vector3(6, 6.5, 1)))
		_brows.append(_part(socket, "brow", Vector3(0, 0.70, 0.16), Vector3(6, 1.5, 0)))
		_arms.append(_part(_whole, "arm", Vector3(s * 0.95, -0.55, 1.35), Vector3(4.5, 13, 4.5)))
		_feet.append(_part(_whole, "foot", Vector3(s * 1.15, -1.75, -0.6), Vector3(5, 0, 6)))
	_solve(1.0)


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n


## `middle` is the point of the model, in voxels, that sits on `at`.
func _part(parent: Node3D, model: String, at: Vector3, middle: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox(DIR % model), V, -middle * V)
	mi.material_override = MATERIAL
	parent.add_child(mi)
	mi.position = at
	_parts.append(mi)
	return mi


func flash(strength := 0.8) -> void:
	create_tween().tween_method(func(v: float) -> void:
		for p in _parts:
			p.set_instance_shader_parameter("flash", v), strength, 0.0, 0.22)


func step(delta: float) -> void:
	_time += delta
	_solve(delta)


func _ease(key: String, target: float, rate: float, delta: float) -> float:
	var v: float = _smooth.get(key, target)
	v = lerpf(v, target, 1.0 - exp(-rate * delta))
	_smooth[key] = v
	return v


func _solve(delta: float) -> void:
	var up := _ease("rear", rear, 10.0, delta)
	var over := _ease("over", belly_up, 7.0, delta)
	var full := _ease("cheeks", cheeks, 9.0, delta)
	var dz := _ease("dizzy", dizzy, 8.0, delta)
	var sleep := _ease("asleep", asleep, 3.0, delta)
	var mad := _ease("angry", angry, 9.0, delta)
	var fat := _ease("puff", puff, 6.0, delta)
	var running := clampf(speed / 8.0, 0.0, 1.0)
	_phase += delta * (4.0 + speed * 2.2) * clampf(speed / 0.5, 0.0, 1.0)
	var hop := absf(sin(_phase)) * 0.28 * running
	var breath := sin(_time * lerpf(7.0, 1.8, sleep)) * lerpf(0.012, 0.045, sleep)
	var shake := Vector3(sin(_time * 71.0), 0, sin(_time * 59.0)) * 0.05 * shiver

	_turn.position = Vector3(0, hop, 0) + shake
	_whole.position = Vector3(0, 1.75 + 0.25 * up + 0.10 * over - 0.18 * sleep, 0)
	_whole.rotation = Vector3(-0.95 * up + sin(_phase) * 0.10 * running, 0, PI * over + sin(_phase * 0.5) * 0.06 * running + sin(_time * 6.0) * 0.06 * dz)
	var s := _ease("squash", squash, 16.0, delta)
	_body.scale = Vector3(1.0 + s * 0.5 + breath + fat * 0.16, 1.0 - s + breath + fat * 0.16, 1.0 + s * 0.5 + fat * 0.12)

	var want := Vector2.ZERO
	if look_at_point != Vector3.INF:
		var to := _whole.global_basis.orthonormalized().inverse() * (look_at_point - head.global_position)
		want = Vector2(clampf(atan2(to.x, to.z), -0.7, 0.7), clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.5))
	_look = _look.lerp(want, 1.0 - exp(-8.0 * delta))
	head.rotation = Vector3(_look.y + 0.80 * up * (1.0 - over) + 0.25 * sleep + sin(_time * 5.0) * 0.12 * dz, _look.x + sin(_time * 4.3) * 0.2 * dz, sin(_time * 3.1) * 0.03 + cos(_time * 5.0) * 0.15 * dz)
	_jaw.rotation.x = _ease("jaw", jaw, 20.0, delta) * 0.75
	_jaw.position.y = -0.85 - _smooth.jaw * 0.12

	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var swell := 1.0 + bulge * 0.35 * absf(sin(_time * 31.0 + i * 1.3))
		var k := lerpf(0.52, 1.55, full) * swell
		_cheeks[i].scale = Vector3(k, k * lerpf(0.9, 1.0, full), k)
		_cheeks[i].position = Vector3(side * lerpf(0.86, 1.78, full), lerpf(-0.45, -0.85, full), lerpf(0.60, 0.25, full))
		_ears[i].rotation = Vector3(-0.2 - 0.7 * mad + 0.10 * sin(_time * 9.0 + i * 2.0) * (1.0 - sleep), side * 0.35, -side * (0.35 + 0.5 * mad))
		_crosses[i].visible = dz > 0.5
		_crosses[i].rotation.z = _time * 4.0 * side
		_eyes[i].visible = dz <= 0.5
		_blink -= delta * 0.5
		if _blink < -0.1:
			_blink = randf_range(1.5, 4.5)
		var open := clampf(_ease("eyes", eyes_open * (1.0 - sleep), 14.0, delta) if _blink > 0.0 else 0.0, 0.0, 1.0)
		_lids[i].visible = open < 0.95 and dz <= 0.5
		_lids[i].scale = Vector3(1.0, maxf(1.0 - open, 0.03), 1.0)
		_lids[i].position.y = 0.58 * open
		_brows[i].rotation.z = side * lerpf(-0.12, 0.50, mad)
		_brows[i].position.y = lerpf(0.85, 0.52, mad)
		_brows[i].visible = dz <= 0.5 and mad > 0.2
		_place_arm(i, side, up, over, running, delta)
	_tail.rotation.y = sin(_time * 8.0) * 0.3


func _place_arm(i: int, side: float, up: float, over: float, running: float, delta: float) -> void:
	var stuff := _ease("stuff", stuffing, 14.0, delta)
	var hold := _ease("hug", hug, 10.0, delta)
	var swing := sin(_phase + i * PI)
	var arm := _arms[i]
	var at := Vector3(side * 0.95, -0.55, 1.35)
	var turn := Vector3(swing * 0.9 * running, 0, side * 0.10)
	turn = turn.lerp(Vector3(-0.9 + 0.1 * sin(_time * 3.0 + i), 0, side * 0.2), up)
	turn = turn.lerp(Vector3(-2.35 + 0.45 * sin(_time * 24.0 + i * PI), 0, -side * 0.45), stuff)
	turn = turn.lerp(Vector3(-2.1, 0, side * 0.55), hold)
	turn = turn.lerp(Vector3(-1.7 + 0.5 * sin(_time * 9.0 + i * 2.1), 0, side * 0.7), over)
	arm.position = at + Vector3(side * 0.25, 0.15, 0.1) * hold
	arm.rotation = turn
	var foot := _feet[i]
	foot.position = Vector3(side * 1.15, -1.75 + maxf(swing, 0.0) * 0.35 * running, -0.6 - swing * 0.55 * running).lerp(Vector3(side * 1.05, -1.30, 0.55), up).lerp(Vector3(side * 1.1, -1.55, 0.2 + 0.2 * sin(_time * 9.0 + i * 3.0)), over)
	foot.rotation = Vector3(-swing * 0.5 * running + 0.95 * up - 0.5 * over + 0.4 * sin(_time * 9.0 + i * 3.0) * over, side * 0.25, 0)
