class_name CrowRig
extends Node3D
## A crow in pieces: body, head, beak, eyelids, two wings with an elbow, two legs. Her beak points to +z.
## Whoever uses her sets the numbers below and calls step() every frame.

const V := 0.085
const DIR := "res://assets/props/garden/%s.vox"
const OLD := "res://assets/props/toys/%s.vox"

var flap := 0.0  ## how hard the wings beat, 0..1.6
var rate := 1.0  ## and how fast
var fold := 1.0  ## 1: wings on her back
var spread := 0.0  ## both wings wide open and low, like a roof
var beak := 0.0
var lids := 0.0  ## 1: eyes shut
var angry := 0.0
var legs := 1.0  ## 0: tucked in, for flying
var crouch := 0.0
var puff := 0.0  ## feathers up
var look_at_point := Vector3.INF
var nod := 0.0
var talking := 0.0  ## seconds

var body: Node3D
var head: Node3D
var claws: Node3D  ## what she carries hangs here
var bill: Node3D  ## or here

var _jaw: Node3D
var _wings: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _phase := 0.0
var _time := randf() * 9.0
var _look := Vector2.ZERO
var _parts: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body = _joint(self, Vector3(0, 0.95, 0))
	_mesh(OLD % "crow_body", body, Vector3(15, 11, 30))
	head = _joint(body, Vector3(0, 0.34, 1.05))
	_mesh(DIR % "crow_head", head, Vector3(7, 6, 6))
	_jaw = _joint(head, Vector3(0, 0.02, 0.62))
	_mesh(DIR % "crow_jaw", _jaw, Vector3(3, 3.4, 0))
	bill = _joint(head, Vector3(0, 0.0, 1.55))
	for s: float in [1.0, -1.0]:
		var eye := _joint(head, Vector3(s * 0.42, 0.24, 0.42))
		eye.scale = Vector3(s, 1, 1) * 0.86
		_mesh(DIR % "crow_eye", eye, Vector3(2, 3.5, 3.5))
		var lid := _joint(eye, Vector3(0.02, 0.30, 0))
		_mesh(DIR % "crow_lid", lid, Vector3(2.4, 7.4, 4))
		_lids.append(lid)
		var wing := _joint(body, Vector3(s * 0.42, 0.28, 0.72))
		wing.scale.x = s
		_mesh(OLD % "crow_wing_in", wing, Vector3(0, 3, 25))
		var tip := _joint(wing, Vector3(28.5 * V, 0, 0))
		_mesh(OLD % "crow_wing_out", tip, Vector3(0, 3, 29))
		_wings.append(wing)
		_tips.append(tip)
		var leg := _joint(body, Vector3(s * 0.26, -0.36, 0.0))
		_mesh(DIR % "crow_leg", leg, Vector3(6.5, 15.4, 4))
		_legs.append(leg)
	claws = _joint(body, Vector3(0, -1.15, 0.2))


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _mesh(path: String, parent: Node3D, middle: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model(path, V, -middle * V)
	mi.material_override = CatRig.MATERIAL  # fades when she flies right in front of the camera
	parent.add_child(mi)
	_parts.append(mi)


func flash(strength := 0.8) -> void:
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		for p in _parts:
			p.set_instance_shader_parameter("flash", k), strength, 0.0, 0.3)


func step(delta: float) -> void:
	_time += delta
	talking = maxf(talking - delta, 0.0)
	var before := sin(_phase)
	_phase += delta * lerpf(4.0, 15.0, clampf(flap, 0.0, 1.0)) * rate
	var up := sin(_phase)
	if before > 0.0 and up <= 0.0 and flap > 0.5:
		Sfx.play_at("flap", global_position, clampf(0.4 * flap, 0.1, 0.8), randf_range(0.9, 1.1))
	var open := 1.0 - fold
	for i in 2:
		var beat := Vector3(0.62 * fold, 1.42 * fold, (up * 0.75 * flap + 0.12) * open - 0.06 * fold)
		var roof := Vector3(0.10, 0.28, -0.30 + 0.04 * sin(_time * 2.0 + i))
		_wings[i].rotation = beat.lerp(roof, spread)
		var bend := Vector3(0.0, 0.22 * fold, (sin(_phase - 0.9) * 0.55 * flap) * open + 0.10 * fold)
		var tight := lerpf(1.0, 0.66, fold)  # feathers slide over each other
		_wings[i].scale = Vector3((1.0 if i == 0 else -1.0) * tight, 1.0, lerpf(1.0, 0.50, fold))
		_tips[i].rotation = bend.lerp(Vector3(0.05, -0.12, -0.55 + 0.05 * sin(_time * 2.3 + i)), spread)
		_legs[i].rotation = Vector3(lerpf(1.35, 0.0, legs), 0, 0)
		_legs[i].position.y = -0.36 - 0.20 * (1.0 - legs) * 0.0
		var shut := clampf(maxf(lids, 0.34 * angry), 0.0, 1.0)
		_lids[i].visible = shut > 0.04
		_lids[i].scale.y = maxf(shut, 0.05)
		_lids[i].rotation.x = 0.55 * angry
	body.position.y = 0.95 - crouch * 0.42 - up * 0.18 * flap * open
	body.scale = Vector3.ONE * (1.0 + 0.10 * puff) + Vector3(1, 1, 0) * 0.02 * sin(_time * 2.6)
	var want := Vector2.ZERO
	if look_at_point != Vector3.INF:
		var to := body.global_transform.affine_inverse() * look_at_point - head.position
		want = Vector2(clampf(atan2(to.x, to.z), -1.9, 1.9), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.1, 1.1))
	# Birds do not turn their heads. Suddenly it just looks somewhere else.
	if want.distance_to(_look) > 0.16:
		_look = _look.lerp(want, 1.0 - exp(-22.0 * delta))
	head.rotation = Vector3(-_look.y + nod + 0.05 * sin(_time * 3.1), _look.x, 0.0)
	var speak := 0.5 + 0.5 * sin(_time * 24.0) if talking > 0.0 else 0.0
	_jaw.rotation.x = clampf(maxf(beak, speak * 0.7), 0.0, 1.0) * 0.62
