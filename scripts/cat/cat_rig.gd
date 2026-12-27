class_name CatRig
extends Node3D
## The cat's body: voxel parts posed by code. cat.gd (the brain) only sets the
## values in the "Pose" section and this script works out every joint.
## The cat looks towards -z.

enum Coat { TUXEDO, GINGER, GREY_TABBY, WHITE, SIAMESE }

const COATS := {
	Coat.TUXEDO: [Color("2c2c36"), Color("3b3b48"), Color("f6f3ec")],
	Coat.GINGER: [Color("e08a3c"), Color("b9642a"), Color("f8ead2")],
	Coat.GREY_TABBY: [Color("8c8f98"), Color("5f626c"), Color("eceae6")],
	Coat.WHITE: [Color("f2efe8"), Color("e2ddd2"), Color("ffffff")],
	Coat.SIAMESE: [Color("e6d3b8"), Color("5a4336"), Color("4a372d")],
}
const PIVOTS := {
	"chest": Vector3(-0.9, -1.0, -2.2), "hips": Vector3(-1.0, -1.1, -0.8), "head": Vector3(-1.8, -0.7, -1.9), "jaw": Vector3(-0.4, -0.3, -1.0),
	"eye": Vector3(-0.4, -0.35, 0.0), "pupil_slit": Vector3(-0.1, -0.25, 0.0), "pupil_mid": Vector3(-0.2, -0.25, 0.0), "pupil_big": Vector3(-0.3, -0.25, 0.0),
	"pupil_dizzy": Vector3(-0.25, -0.25, 0.0), "lid": Vector3(-0.4, -0.35, 0.0), "ear": Vector3(-0.5, -0.2, -0.3), "fleg_up": Vector3(-0.4, -1.4, -0.4),
	"fleg_lo": Vector3(-0.4, -1.0, -0.6), "bleg_up": Vector3(-0.6, -1.4, -0.6), "bleg_lo": Vector3(-0.4, -1.0, -0.7), "tail0": Vector3(-0.3, -0.3, -0.3),
	"tail1": Vector3(-0.3, -0.3, -0.2), "tail2": Vector3(-0.2, -0.2, -0.2), "tail3": Vector3(-0.2, -0.2, -0.2), "tail4": Vector3(-0.2, -0.2, -0.2),
	"tail5": Vector3(-0.2, -0.2, -0.2), "tail6": Vector3(-0.2, -0.2, -0.2), "collar": Vector3(-0.8, -0.1, -0.8), "bell": Vector3(-0.2, -0.2, -0.2)}
const MATERIAL := preload("res://shaders/cat_material.tres")
const VOXEL := 0.1
const UP_LEN := 1.05
const LOW_LEN := 1.0
const STAND := 2.28  ## height of the spine when standing

@export var coat := Coat.TUXEDO

# --- Pose (set these from outside) ---
var speed := 0.0  ## how fast the cat walks, drives the legs
var height := STAND
var pitch := 0.0  ## nose up is positive
var roll := 0.0
var look_at_point := Vector3.INF  ## world position the head follows, INF = straight ahead
var head_tilt := 0.0
var head_drop := 0.0
var ears_back := 0.0
var eyes_open := 1.0
var pupils := 0.35  ## 0 = slits, 1 = huge and black
var jaw := 0.0
var wiggle := 0.0  ## the famous butt wiggle before a pounce
var tail_lift := 0.5
var tail_speed := 1.6
var tail_puff := 0.0
var dizzy := 0.0
var leap := 0.0  ## legs stretched out, in the air
var swipe := -1.0  ## 0..1 while striking with a front paw, -1 otherwise
var swipe_side := 1.0
var curl := 0.0  ## asleep
var bend := 0.0  ## spine bends sideways while turning
var sprawl := 0.0  ## asleep in the sun, flat on its side
var wink := 0.0  ## 1 = only one eye opens
var listen_to := Vector3.INF  ## the ears turn there, even while it sleeps

var mouth: Node3D  ## the seed hangs here when stolen
var tail_tip: Node3D
var tag: Node3D  ## hangs on the collar and opens the cat flap
var head: Node3D

var _spine: Node3D
var _chest: Node3D
var _hips: Node3D
var _jaw: Node3D
var _collar: Node3D
var _bell: Node3D
var _ears: Array[Node3D] = []
var _pupils: Array[Array] = []  ## per eye: slit, normal, huge, dizzy
var _lids: Array[Node3D] = []
var _legs: Array[Dictionary] = []
var _tail: Array[Node3D] = []
var _parts: Array[MeshInstance3D] = []
var _phase := 0.0
var _time := 0.0
var _smooth := {}
var _look := Vector2.ZERO


## All parts are drawn in black, grey and white. This makes a real cat out of it.
static func fur(which := Coat.TUXEDO) -> PackedColorArray:
	var pal := VoxelGrid.load_vox("res://assets/cat/chest.vox").palette.duplicate()
	for i in 3:
		var c := (COATS[which][i] as Color).srgb_to_linear()
		c.a = 0.0
		pal[i + 1] = c
	pal[240].a = 0.12  # eyes shine a little, they are not lamps
	return pal


func _ready() -> void:
	var pal := fur(coat)
	_spine = _joint(self, Vector3(0, STAND, 0))
	_chest = _part(_spine, "chest", Vector3.ZERO, pal)
	_hips = _part(_spine, "hips", Vector3.ZERO, pal)
	_collar = _part(_chest, "collar", Vector3(0, 0.62, -1.62), pal)
	_collar.rotation.x = -0.75
	_bell = _part(_collar, "bell", Vector3(0, -0.12, -0.78), pal)
	var plate := MeshInstance3D.new()
	plate.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/tag.vox"), 0.05, Vector3(-7.5, -17.0, -2.0) * 0.05)
	plate.material_override = load("res://shaders/metal_material.tres")
	tag = _joint(_collar, Vector3(0.0, -0.14, -0.84))
	plate.rotation.y = PI
	tag.add_child(plate)
	_parts.append(plate)
	head = _part(_chest, "head", Vector3(0, 0.78, -1.72), pal)
	_jaw = _part(head, "jaw", Vector3(0, -0.14, -0.95), pal)
	mouth = _joint(head, Vector3(0, -0.42, -1.95))
	for s: float in [-1.0, 1.0]:
		var ear := _part(head, "ear", Vector3(0.68 * s, 1.08, -0.6), pal)
		ear.rotation.z = -0.22 * s
		_ears.append(ear)
		_part(head, "eye", Vector3(0.56 * s, 0.46, -1.49), pal)
		var set_of := []
		for kind in ["pupil_slit", "pupil_mid", "pupil_big", "pupil_dizzy"]:
			set_of.append(_part(head, kind, Vector3(0.56 * s, 0.46, -1.53), pal))
		_pupils.append(set_of)
		_lids.append(_part(head, "lid", Vector3(0.56 * s, 0.46, -1.60), pal))
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var owner_part := _chest if front else _hips
		var at := Vector3(0.52 * side, -0.38, -1.12) if front else Vector3(0.60 * side, -0.38, 1.12)
		var up := _part(owner_part, "fleg_up" if front else "bleg_up", at, pal)
		var low := _part(up, "fleg_lo" if front else "bleg_lo", Vector3(0, -UP_LEN, 0), pal)
		# Trot: opposite legs move together.
		_legs.append({"up": up, "low": low, "at": at, "side": side, "front": front, "phase": 0.0 if i in [0, 3] else 0.5})
	var last: Node3D = _hips
	for i in 7:
		last = _part(last, "tail%d" % i, Vector3(0, 0.42, 1.78) if i == 0 else Vector3(0, 0, 0.5), pal)
		_tail.append(last)
	tail_tip = _joint(last, Vector3(0, 0, 0.3))
	_solve(1.0)


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n


func _part(parent: Node3D, model: String, at: Vector3, pal: PackedColorArray) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/cat/%s.vox" % model), VOXEL, PIVOTS[model], pal)
	mi.material_override = MATERIAL
	parent.add_child(mi)
	mi.position = at
	_parts.append(mi)
	return mi


func flash(strength := 0.8) -> void:
	create_tween().tween_method(func(v: float) -> void:
		for p in _parts:
			p.set_instance_shader_parameter("flash", v), strength, 0.0, 0.22)


## Moves every joint towards the current pose. Called by the brain once per physics tick.
func step(delta: float) -> void:
	_time += delta
	_solve(delta)


func _ease(key: String, target: float, rate: float, delta: float) -> float:
	var v: float = _smooth.get(key, target)
	v = lerpf(v, target, 1.0 - exp(-rate * delta))
	_smooth[key] = v
	return v


func _solve(delta: float) -> void:
	var c := _ease("curl", curl, 3.0, delta)
	var sp := _ease("sprawl", sprawl, 3.2, delta)
	var h := _ease("height", height, 11.0, delta)
	var lp := _ease("leap", leap, 14.0, delta)
	var dz := _ease("dizzy", dizzy, 6.0, delta)
	var running := clampf(speed / 9.0, 0.0, 1.0)
	var period := lerpf(0.78, 0.40, running)
	_phase = fposmod(_phase + delta / period * clampf(speed / 0.6, 0.0, 1.0), 1.0)
	var breathe := sin(_time * (1.7 if c > 0.5 else 3.0)) * lerpf(0.02, 0.05, maxf(c, sp))
	var bob := absf(sin(_phase * TAU)) * 0.10 * clampf(speed / 3.0, 0.0, 1.0)

	_spine.position = Vector3(sin(_time * 24.0) * 0.05 * wiggle, h + breathe + bob, 0)
	_spine.rotation = Vector3(_ease("pitch", pitch, 12.0, delta), 0, _ease("roll", roll + sin(_time * 5.0) * 0.07 * dz, 10.0, delta) + 1.42 * sp)
	var b := _ease("bend", bend, 7.0, delta)
	_chest.rotation = Vector3(sin(_phase * TAU) * 0.10 * running - 0.10 * c, b * 0.5 + 0.55 * c, 0)
	_hips.rotation = Vector3(-sin(_phase * TAU) * 0.14 * running + 0.16 * dz, -b * 0.5 - 0.55 * c + sin(_time * 24.0) * 0.17 * wiggle, sin(_time * 24.0) * 0.06 * wiggle)

	_turn_head(delta, c, dz)
	_collar.rotation.x = -0.75 + sin(_phase * TAU * 2.0) * 0.06 * running
	_bell.rotation.x = sin(_time * 9.0) * 0.3 * clampf(speed, 0.0, 1.0)
	tag.rotation = Vector3(0.75 + sin(_time * 7.6) * 0.35 * clampf(speed, 0.0, 1.0), 0, 0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var back := _ease("ears", ears_back, 14.0, delta)
		var heard := 0.0
		if listen_to != Vector3.INF:
			var to := head.global_transform.affine_inverse() * listen_to
			heard = clampf(atan2(-to.x, -to.z), -1.3, 1.3)
		heard = _ease("ear%d" % i, heard + (0.25 * sin(_time * 23.0) if listen_to != Vector3.INF and fposmod(_time, 1.1) < 0.16 else 0.0), 12.0, delta)
		_ears[i].rotation = Vector3(back * 1.0, -s * back * 0.7, -0.22 * s - s * back * 0.35 + (0.08 * sin(_time * 7.0 + i * 2.0) if randf() < 0.02 else 0.0))
		_ears[i].rotation.y += heard
		var p := _ease("pupil", pupils, 16.0, delta)
		var which := 3 if dz > 0.5 else (0 if p < 0.25 else (1 if p < 0.7 else 2))
		for k in 4:
			_pupils[i][k].visible = k == which
		if which == 3:
			_pupils[i][3].rotation.z = _time * 5.0 * s
		var blink := 1.0 if fposmod(_time, 4.3) < 0.12 else 0.0
		var open := clampf(_ease("eyes", eyes_open, 14.0, delta) - blink, 0.0, 1.0) * (1.0 - wink if i == 0 else 1.0)
		_lids[i].scale = Vector3(1.0, maxf(1.0 - open, 0.02), 1.0)
		_lids[i].position.y = 0.46 + 0.35 * open
		_lids[i].visible = open < 0.95
	_jaw.rotation.x = -_ease("jaw", jaw, 18.0, delta) * 0.75
	for leg in _legs:
		_place_leg(leg, c, lp, sp)
	_swing_tail(delta, c, dz)


func _turn_head(delta: float, c: float, dz: float) -> void:
	var want := Vector2.ZERO
	if look_at_point != Vector3.INF:
		var to := (_chest.global_transform.affine_inverse() * look_at_point) - head.position
		want.x = clampf(atan2(-to.x, -to.z), -1.25, 1.25)
		want.y = clampf(atan2(to.y - 0.3, Vector2(to.x, to.z).length()), -0.95, 0.75)
	_look = _look.lerp(want, 1.0 - exp(-9.0 * delta))
	var circle := Vector2(cos(_time * 5.5), sin(_time * 5.5)) * 0.32 * dz
	var tilt := _ease("tilt", head_tilt, 8.0, delta)
	var drop := _ease("drop", head_drop, 9.0, delta)
	head.rotation = Vector3(_look.y * (1.0 - dz) + circle.y - drop - 0.35 * dz - 0.45 * c, _look.x * (1.0 - dz) * (1.0 - c) + 0.35 * c, tilt + circle.x)
	head.position = Vector3(0, 0.78 - drop * 0.55 - 0.5 * c, -1.72 - drop * 0.15 + 0.15 * c)


func _place_leg(leg: Dictionary, c: float, lp: float, sp: float) -> void:
	var up: Node3D = leg.up
	var low: Node3D = leg.low
	var front: bool = leg.front
	var side: float = leg.side
	var hip := to_local(up.global_position)
	var foot := Vector3(leg.at.x, 0.0, leg.at.z)
	# Walking: half of the cycle the paw is planted and slides back under the body.
	var t := fposmod(_phase + float(leg.phase), 1.0)
	var stride := minf(speed * lerpf(0.78, 0.40, clampf(speed / 9.0, 0.0, 1.0)) * 0.5, 2.2)
	if speed > 0.3:
		if t < 0.5:
			foot.z += lerpf(-stride, stride, t * 2.0) * 0.5
		else:
			var u := smoothstep(0.0, 1.0, t * 2.0 - 1.0)
			foot.z += lerpf(stride, -stride, u) * 0.5
			foot.y += sin(u * PI) * lerpf(0.30, 0.65, clampf(speed / 9.0, 0.0, 1.0))
	if lp > 0.01:
		var air := hip + (Vector3(0, -0.75, -1.75) if front else Vector3(0, -0.95, 1.6))
		foot = foot.lerp(air, lp)
	if c > 0.01:
		foot = foot.lerp(Vector3(leg.at.x * 0.9, 0.0, leg.at.z + (-0.75 if front else 0.35)), c)
	if sp > 0.01:  # stretched out sideways, one paw on top of the other
		var flat := hip + Vector3(1.55 if front else 1.45, 0.0, -0.75 if front else 0.55)
		flat.y = maxf(hip.y - 0.42, 0.25)
		foot = foot.lerp(flat, sp)
	if swipe >= 0.0 and front and side == swipe_side:
		# Paw goes up and back, then sweeps across in front.
		var lift := smoothstep(0.0, 0.45, swipe)
		var strike := smoothstep(0.55, 0.85, swipe)
		var back_down := smoothstep(0.88, 1.0, swipe)
		var raised := hip + Vector3(side * 0.95, 1.15, -1.15)
		var across := hip + Vector3(-side * 1.35, -1.15, -1.85)
		var p := foot.lerp(raised, lift).lerp(across, strike)
		foot = p.lerp(foot, back_down)
	var to := foot - hip
	var length := clampf(to.length(), 0.35, UP_LEN + LOW_LEN - 0.02)
	var y := -to.normalized()
	var right := Vector3.RIGHT.rotated(Vector3.BACK, 1.42 * sp)
	var x := (right - y * y.dot(right)).normalized()
	var aim := Basis(x, y, x.cross(y))
	var a := acos(clampf((UP_LEN * UP_LEN + length * length - LOW_LEN * LOW_LEN) / (2.0 * UP_LEN * length), -1.0, 1.0))
	var k := acos(clampf((UP_LEN * UP_LEN + LOW_LEN * LOW_LEN - length * length) / (2.0 * UP_LEN * LOW_LEN), -1.0, 1.0))
	var fold := -1.0 if front else 1.0  # elbows point back, knees point forward
	up.global_basis = global_basis.orthonormalized() * aim * Basis(Vector3.RIGHT, a * fold)
	low.rotation = Vector3(-(PI - k) * fold, 0, 0)


func _swing_tail(delta: float, c: float, dz: float) -> void:
	var lift := _ease("tail", tail_lift, 6.0, delta)
	var puff := _ease("puff", tail_puff, 8.0, delta)
	for i in _tail.size():
		var sway := sin(_time * tail_speed * 2.4 - i * 0.75) * (0.10 + 0.05 * i) * (1.0 - c * 0.8)
		if i == 0:
			_tail[i].rotation = Vector3(lift * 0.9 - 0.25 - 0.35 * c, sway + 0.35 * c, 0)
		else:
			_tail[i].rotation = Vector3(lift * 0.26 - 0.05 + 0.1 * dz - 0.02 * c, sway + 0.42 * c, 0)
		_tail[i].scale = Vector3(1.0 + puff * 0.55, 1.0 + puff * 0.55, 1.0) if i == 0 else Vector3.ONE
