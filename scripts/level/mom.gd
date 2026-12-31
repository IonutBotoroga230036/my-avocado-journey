class_name Mom
extends Node3D
## Mom. Made of voxels like everybody else, just twelve times as tall as he is.
##
## A film tells her what to do: walk, look somewhere, reach for something, hum. This script
## works out every joint. She stands on her feet at y = 0 and looks towards +z.

signal stepped(side: int)  ## a foot has just come down

enum Mouth { SMILE, FLAT, OPEN, HUM }

const DIR := "res://assets/mom/%s.vox"
const BODY := 0.15  ## size of the voxels of the body, the head and the hands
const HEAD := 0.135
const HAND := 0.10
const HIP := 10.3
const STRIDE := 0.34  ## how much of a step one unit is
const THIGH := 4.9
const SHIN := 4.5
const SHOULDER := Vector3(2.32, 4.62, 0.05)  ## from the waist
const UPPER := 4.1
const LOWER := 3.7
const BROW := 22.2  ## where the eyebrows are, in voxels of the head
const PALM := 1.25  ## from the wrist to the middle of the palm
const GRIP := Vector3(0, -1.6, 0.55)  ## from the wrist to the thing in her hand
## What she wears. Every outfit recolours these: jumper, its pattern, trousers, their pattern, shoes, soles.
const CLOTHES := {
	"jumper": [Color8(232, 176, 72), Color8(212, 152, 54), Color8(72, 98, 142), Color8(60, 82, 124), Color8(126, 78, 52), Color8(240, 236, 226)],
	"pyjamas": [Color8(150, 196, 214), Color8(232, 242, 246), Color8(150, 196, 214), Color8(170, 210, 226), Color8(236, 150, 168), Color8(250, 236, 240)],
	"school": [Color8(250, 208, 84), Color8(238, 186, 56), Color8(82, 118, 172), Color8(68, 100, 152), Color8(212, 66, 56), Color8(248, 246, 240)],
	"morning": [Color8(150, 196, 214), Color8(232, 242, 246), Color8(150, 196, 214), Color8(170, 210, 226), Color8(238, 184, 44), Color8(206, 146, 30)],
	"rain": [Color8(244, 200, 52), Color8(228, 178, 36), Color8(82, 118, 172), Color8(68, 100, 152), Color8(56, 128, 92), Color8(44, 104, 74)],
	"winter": [Color8(196, 62, 58), Color8(238, 232, 222), Color8(66, 72, 102), Color8(56, 62, 90), Color8(104, 74, 56), Color8(236, 230, 220)],
	"summer": [Color8(104, 176, 178), Color8(84, 152, 156), Color8(196, 158, 110), Color8(176, 138, 92), Color8(236, 232, 222), Color8(206, 84, 64)],
	"teen": [Color8(66, 74, 86), Color8(54, 62, 74), Color8(92, 96, 106), Color8(78, 82, 92), Color8(232, 228, 220), Color8(60, 60, 66)],
	"man": [Color8(172, 66, 52), Color8(116, 40, 40), Color8(74, 90, 122), Color8(62, 76, 106), Color8(112, 76, 50), Color8(66, 50, 40)],
	"old": [Color8(126, 150, 196), Color8(240, 238, 232), Color8(108, 96, 120), Color8(94, 82, 106), Color8(150, 92, 78), Color8(236, 230, 220)]}
const HAIR := [Color8(104, 64, 44), Color8(84, 50, 36), Color8(132, 84, 58)]
const GREY := [Color8(206, 202, 198), Color8(178, 174, 172), Color8(228, 224, 220)]

@export var outfit := "jumper"

var size := 1.0  ## Mom is 1. Everybody else in this family is smaller
var shoulders := SHOULDER.x
var pace := 0.0  ## how fast she walks, in units per second
var look_at_point := Vector3.INF
var watch: Node3D  ## her eyes stay on this, wherever it goes
var mouth := Mouth.SMILE
var talking := false
var humming := false
var eyes_open := 1.0
var brows := 0.0  ## up is surprised, down is thinking
var crouch := 0.0  ## 0 stands, 1 squats down
var lean := 0.0  ## bends forward
var most_turn := Vector2(1.1, 0.85)  ## how far the head goes along when she looks to the side, and down. The eyes do the rest
## For each hand: 0 = it hangs, 1 = it is exactly at `hand_at`, and whatever is in `grip` with it.
var reach: Array[float] = [0.0, 0.0]
var hand_at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var keep: Array[Node3D] = [null, null]  ## or the hand stays on this
var elbow: Array[Vector3] = [Vector3(-0.8, -1, -0.5), Vector3(0.8, -1, -0.5)]  ## which way the elbows point
var palm: Array[Vector3] = [Vector3(1, 0, 0.2), Vector3(-1, 0, 0.2)]  ## and the palms
## Where the fingers point. ZERO: straight on from the forearm. All of these are from her point of
## view: +z is in front of her, +x is her left.
var fingers: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var grip: Array[Node3D] = []  ## hang something in here and she holds it

var head: Node3D
var _waist: Node3D
var _neck: Node3D
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _uppers: Array[Node3D] = []
var _lowers: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _shapes: Array[Dictionary] = [{}, {}]
var _pupils: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _mouths: Array[Node3D] = []
var _mess: Node3D
var _time := 0.0
var _phase := 0.0
var _blink := 1.5
var _amount := 0.0
var _note := 0.0
var _turn := Vector2.ZERO
var _eyes := Vector2.ZERO  ## what is left for them to do
var _foot := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var hips := _node(self, Vector3(0, HIP, 0))
	_mesh(hips, "hips", BODY, Vector3(17, 5, 12))
	_waist = _node(hips, Vector3(0, 1.7, 0))
	_mesh(_waist, "torso", BODY, Vector3(20, 2, 13))
	_neck = _node(_waist, Vector3(0, 5.6, -0.1))
	_mesh(_neck, "neck", BODY, Vector3(6, 4, 6))
	head = _node(_neck, Vector3(0, 0.72, 0.1))
	_mesh(head, "head", HEAD, Vector3(17, 4, 15.5))
	_mess = _mesh(head, "mess", HEAD, Vector3(17, 4 - 30, 15.5))
	_build_face()
	for side in 2:
		var s := -1.0 if side == 0 else 1.0
		var thigh := _node(hips, Vector3(s * 1.15, -0.3, 0))
		_mesh(thigh, "thigh", BODY, Vector3(8, 34, 8))
		var shin := _node(thigh, Vector3(0, -THIGH, 0))
		_mesh(shin, "shin", BODY, Vector3(7, 31, 7))
		_mesh(shin, "foot", BODY, Vector3(6, SHIN / BODY + 5.0, 8))
		_thighs.append(thigh)
		_shins.append(shin)
		var upper := _node(_waist, Vector3(s * shoulders, SHOULDER.y, SHOULDER.z))
		_mesh(upper, "upper_arm", BODY, Vector3(6.5, 28, 6.5))
		var lower := _node(upper, Vector3(0, -UPPER, 0))
		_mesh(lower, "forearm", BODY, Vector3(6, 27, 6))
		var hand := _node(lower, Vector3(0, -LOWER, 0))
		for shape: Array in [["flat", "hand_flat", Vector3(7.5, 23, 3.5)], ["hold", "hand_hold", Vector3(7.5, 27, 2.5)], ["fist", "hand_fist", Vector3(7.5, 23, 5)]]:
			_shapes[side][shape[0]] = _mesh(hand, shape[1], HAND, shape[2], side == 0)
		var g := _node(hand, GRIP)
		_uppers.append(upper)
		_lowers.append(lower)
		_hands.append(hand)
		grip.append(g)
		shape_hand(side, "flat")
	dress(outfit)
	step(0.0)


## Where a piece of the body is kept.
func _file(what: String) -> String:
	return DIR % what


func _node(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


## `middle` is the point of the model, in voxels, that sits on the node.
func _mesh(parent: Node3D, part: String, big: float, middle: Vector3, mirrored := false) -> MeshInstance3D:
	var g := VoxelGrid.load_vox(_file(part))
	if mirrored:
		g = g.mirrored()
		middle.x = g.nx - middle.x
	var mi := MeshInstance3D.new()
	mi.material_override = VoxelBody.MATERIAL
	mi.set_meta("grid", g)
	mi.set_meta("size", big)
	mi.set_meta("middle", middle)
	mi.mesh = VoxelMesher.whole_mesh(g, big, -middle * big)
	parent.add_child(mi)
	return mi


func _build_face() -> void:
	for s: float in [-1.0, 1.0]:
		var white := _node(head, Vector3(s * 4.9, 11.6, 10.9) * HEAD)
		_mesh(white, "eye", HEAD, Vector3(3.5, 0, 0)).scale.x = s
		var p := _node(white, Vector3(0, 3.6, 0.55) * HEAD)
		_mesh(p, "pupil", HEAD, Vector3(2, 2.5, 0))
		_pupils.append(p)
		var l := _node(white, Vector3(0, 8.0, 0.8) * HEAD)
		_mesh(l, "lid", HEAD, Vector3(3.5, 8, 0)).scale.x = s
		_lids.append(l)
		var b := _node(head, Vector3(s * 4.9, BROW, 11.2) * HEAD)
		_mesh(b, "brow", HEAD, Vector3(3.5, 1, 0)).scale.x = s
		_brows.append(b)
	for m: String in ["mouth_smile", "mouth_flat", "mouth_open", "mouth_hum"]:
		var g := VoxelGrid.load_vox(_file(m))
		var n := _node(head, Vector3(0, 5.8, 10.9) * HEAD)
		n.rotation.x = 0.16
		_mesh(n, m, HEAD, Vector3(g.nx * 0.5, g.ny * 0.5, 0))
		_mouths.append(n)


## Another day, another outfit.
func dress(what: String) -> void:
	outfit = what
	_mess.visible = what == "pyjamas"
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("grid"):
			continue
		var g: VoxelGrid = mi.get_meta("grid")
		var pal := dyed(g.palette, what)
		if pal != g.palette:
			var big: float = mi.get_meta("size")
			mi.mesh = VoxelMesher.whole_mesh(g, big, -(mi.get_meta("middle") as Vector3) * big, pal)


## Many years later.
func turn_grey() -> void:
	for mi: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("grid"):
			continue
		var g: VoxelGrid = mi.get_meta("grid")
		var pal := g.palette.duplicate()
		for i in range(1, 64):
			for k in HAIR.size():
				var c := (HAIR[k] as Color).srgb_to_linear()
				if absf(pal[i].r - c.r) + absf(pal[i].g - c.g) + absf(pal[i].b - c.b) < 0.004:
					pal[i] = Color((GREY[k] as Color).srgb_to_linear(), 0.0)
					break
		if pal != g.palette:
			var big: float = mi.get_meta("size")
			mi.mesh = VoxelMesher.whole_mesh(g, big, -(mi.get_meta("middle") as Vector3) * big, pal)


## The colours of a piece of clothing in another outfit. All models are drawn in the first one.
static func dyed(colors: PackedColorArray, what: String) -> PackedColorArray:
	var from: Array = CLOTHES.jumper
	var to: Array = CLOTHES[what]
	var pal := colors.duplicate()
	for i in range(1, 64):
		for k in from.size():
			var c := (from[k] as Color).srgb_to_linear()
			if absf(pal[i].r - c.r) + absf(pal[i].g - c.g) + absf(pal[i].b - c.b) < 0.004:
				var n := (to[k] as Color).srgb_to_linear()
				n.a = 0.0
				pal[i] = n
				break
	return pal


## "flat", "hold" or "fist".
func shape_hand(side: int, shape: String) -> void:
	for n: String in _shapes[side]:
		(_shapes[side][n] as Node3D).visible = n == shape


## Where the middle of her palm is.
func palm_place(side: int) -> Vector3:
	return grip[side].global_position


## Call every frame.
func step(delta: float) -> void:
	_time += delta
	_amount = move_toward(_amount, clampf(pace / 9.0 / size, 0.0, 1.0), delta * 2.5)
	_phase += pace * delta * STRIDE / size
	var foot := int(floorf(_phase / PI + 0.5))
	if foot != _foot:
		_foot = foot
		if _amount > 0.2:
			stepped.emit(foot % 2)
	var hips := _waist.get_parent() as Node3D
	hips.position.y = HIP - absf(sin(_phase)) * 0.22 * _amount - crouch * 5.6
	hips.rotation.y = sin(_phase) * 0.10 * _amount
	hips.rotation.z = cos(_phase) * 0.03 * _amount
	for side in 2:
		var p := _phase + side * PI
		var swing := sin(p) * 0.52 * _amount
		_thighs[side].rotation = Vector3(-swing - crouch * 1.75, 0, 0)
		_shins[side].rotation = Vector3(maxf(0.0, sin(p - 1.1)) * 0.95 * _amount + 0.04 + crouch * 2.2, 0, 0)
	_waist.rotation = Vector3(0.05 * _amount + lean + crouch * 0.35 + sin(_time * 1.5) * 0.008, -sin(_phase) * 0.16 * _amount, 0)
	_move_head(delta)
	_move_face(delta)
	for side in 2:
		_move_arm(side)


func _move_head(delta: float) -> void:
	var want := Vector2.ZERO
	if is_instance_valid(watch):
		look_at_point = watch.global_position
	if look_at_point != Vector3.INF:
		var to := _neck.global_basis.orthonormalized().inverse() * (look_at_point - head.global_position - global_basis.y * 1.6)
		want = Vector2(atan2(to.x, to.z), -atan2(to.y, Vector2(to.x, to.z).length()))
	var all := want
	want = Vector2(clampf(want.x, -most_turn.x, most_turn.x), clampf(want.y, -0.7, most_turn.y))
	_eyes = _eyes.lerp((all - want).limit_length(0.6), 1.0 - exp(-7.0 * delta)) if delta > 0.0 else (all - want).limit_length(0.6)
	_turn = _turn.lerp(want, 1.0 - exp(-5.0 * delta)) if delta > 0.0 else want
	_neck.rotation = Vector3(_turn.y * 0.35, _turn.x * 0.35, 0)
	head.rotation = Vector3(_turn.y * 0.65 + sin(_time * 1.1) * 0.012, _turn.x * 0.65, sin(_time * 0.7) * 0.02 + (sin(_time * 3.0) * 0.05 if humming else 0.0))


func _move_face(delta: float) -> void:
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.8, 4.6)
	var open := clampf(eyes_open if _blink > 0.0 else 0.0, 0.0, 1.0)
	for i in 2:
		_lids[i].visible = open < 0.95
		_lids[i].scale.y = maxf(1.0 - open, 0.05)
		_pupils[i].position.x = clampf(_turn.x * 1.4 + _eyes.x * 2.0, -1.2, 1.2) * HEAD
		_pupils[i].position.y = (3.6 + clampf(-_turn.y * 1.6 - _eyes.y * 2.0, -1.0, 1.0)) * HEAD
		_brows[i].position.y = (BROW + brows * 1.6) * HEAD
		_brows[i].rotation.z = (-0.16 if i == 0 else 0.16) * minf(brows, 0.0) * -1.0
	var now := mouth
	if talking:
		now = Mouth.OPEN if fmod(_time, 0.26) < 0.14 else Mouth.FLAT
	elif humming:
		now = Mouth.HUM
		_note -= delta
		if _note <= 0.0:
			_note = 0.85
			_let_out_a_note()
	for i in _mouths.size():
		_mouths[i].visible = i == now


## Two bones and a target. The hand always ends up where it should, the elbow gives way.
func _move_arm(side: int) -> void:
	var s := -1.0 if side == 0 else 1.0
	if is_instance_valid(keep[side]):
		hand_at[side] = keep[side].global_position
	var from := _uppers[side].global_position
	var body := global_basis.orthonormalized()
	var swing := sin(_phase + side * PI + PI) * 1.9 * _amount
	var hang := from + body * Vector3(s * 0.28, -UPPER - LOWER + 0.35, 0.5 + swing) * size
	var on := smoothstep(0.0, 1.0, reach[side])
	var palm_way := (body * Vector3(-s, 0, 0.15)).slerp((body * palm[side]).normalized(), on) if on > 0.0 else body * Vector3(-s, 0, 0.15)
	var hand := Basis.IDENTITY
	var to := hang.lerp(hand_at[side], on)
	if fingers[side] != Vector3.ZERO:  # the hand turns in the wrist
		hand = _hanging(body * fingers[side], body * palm[side])
		to = hang.lerp(hand_at[side] - hand * GRIP * size, on)
	var way := from.direction_to(to)
	if fingers[side] == Vector3.ZERO:  # hand_at is where the palm goes, so the wrist stops a bit before that
		to -= way * PALM * size * on
	var gap := clampf(from.distance_to(to) / size, 0.6, (UPPER + LOWER) * 0.995)
	var bend := acos(clampf((UPPER * UPPER + gap * gap - LOWER * LOWER) / (2.0 * UPPER * gap), -1.0, 1.0))
	var pole := (body * elbow[side]).slide(way).normalized()
	if pole.length() < 0.5:
		pole = body * Vector3.BACK
	var elbow_at := from + (way * cos(bend) + pole * sin(bend)) * UPPER * size
	var big := Vector3.ONE * size
	_uppers[side].global_basis = _hanging(from.direction_to(elbow_at), body.z).scaled(big)
	var wrist := from + way * gap * size
	_lowers[side].global_basis = _hanging(elbow_at.direction_to(wrist), palm_way).scaled(big)
	_hands[side].rotation = Vector3.ZERO
	if fingers[side] != Vector3.ZERO:
		_hands[side].global_basis = _lowers[side].global_basis.orthonormalized().slerp(hand, on).scaled(big)


## Down points along `way`, the front as well as it can towards `front`.
func _hanging(way: Vector3, front: Vector3) -> Basis:
	var y := -way.normalized()
	var z := front.slide(y)
	if z.length() < 0.05:
		z = Vector3.UP.slide(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


func _let_out_a_note() -> void:
	var n := MeshInstance3D.new()
	n.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox(DIR % "note"), 0.05)
	n.material_override = VoxelBody.MATERIAL
	n.top_level = true
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var from := head.global_transform * Vector3(0.7, 1.0, 1.9)
	var side := randf_range(-0.6, 0.6)
	n.global_position = from
	n.rotation.y = global_rotation.y
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		n.global_position = from + global_basis * Vector3(1.2 * k + sin(k * 7.0 + side) * 0.35, 2.6 * k, 0.5 * k)
		n.rotation.z = sin(k * 9.0) * 0.3
		n.scale = Vector3.ONE * sin(clampf(k * 1.15, 0.0, 1.0) * PI) * 1.2 + Vector3.ONE * 0.01, 0.0, 1.0, 1.9)
	t.tween_callback(n.queue_free)
