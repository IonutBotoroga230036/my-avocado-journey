class_name VacuumRig
extends Node3D
## What he looks like: round, flat, two whiskers, a ring that shows his mood, and two eyes that
## somebody has glued on. The eyes are loose, so they move with everything he does. Front is +x.

const V := 0.09
const MID := Vector3(-46, 0, -46)  ## from the corner of the model to its middle, in voxels
const EYES: Array[Vector3] = [Vector3(74, 22, 29), Vector3(74, 22, 63)]
const TILT := -0.72  ## they look ahead, and a bit up
const LOOSE := 3.1  ## how far a pupil can slide, in voxels
const LID := Vector3(33.0, 21.0, 46.0)  ## it opens here
const BOX := Vector3(20, 14.6, 46)  ## the middle of the box for the dust, on its floor
const BLUE := Color(0.25, 0.72, 1.0)
const WHITE := Color(1.0, 0.98, 0.90)
const RED := Color(1.0, 0.16, 0.10)
const YELLOW := Color(1.0, 0.72, 0.15)
const OFF := Color(0.10, 0.11, 0.13)

var mood := OFF:
	set(v):
		mood = v
var blink := 0.0  ## how often the ring blinks, in times per second. 0 is steady
var whiskers := 0.0  ## how fast they turn
var lid := 0.0  ## 0 is shut, 1 is wide open
var rattle := 0.0  ## how much the lid wants to
var hiccup := 0.0  ## and when something comes out again
var dust := 0.0  ## 0..1 how full he is
var lean := Vector2.ZERO  ## forward, and to the side, in radians
var guest: HeroModel  ## somebody who does not belong in there
var dome: MeshInstance3D

var _body: Node3D
var _ring: StandardMaterial3D
var _glow: OmniLight3D
var _button: MeshInstance3D
var _lid: Node3D
var _dust: MeshInstance3D
var _eyes: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _slide: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _slip: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _brushes: Array[Node3D] = []
var _was := Vector3.INF
var _speed := Vector3.ZERO
var _yaw := 0.0
var _time := 0.0
var _color := OFF


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_body = Node3D.new()
	add_child(_body)
	_part("vacuum_body", _body)
	var ring := _part("vacuum_ring", _body)
	_ring = StandardMaterial3D.new()
	_ring.emission_enabled = true
	ring.material_override = _ring
	_button = _part("vacuum_button", _body)
	_lid = Node3D.new()
	_lid.position = (MID + LID) * V
	_body.add_child(_lid)
	_part("vacuum_lid", _lid, Vector3.ZERO).position = -LID * V
	for at in EYES:
		var eye := Node3D.new()
		eye.position = (MID + at) * V
		eye.rotation.z = TILT
		_body.add_child(eye)
		_part("vacuum_eye", eye, Vector3(-8.5, 0, -8.5))
		var p := _part("vacuum_pupil", eye, Vector3(-4.5, 0, -4.5))
		p.position.y = 4.0 * V
		_eyes.append(eye)
		_pupils.append(p)
	for z: float in [16.0, 76.0]:
		var b := _part("vacuum_brush", _body, Vector3(-17, 0, -17))
		b.position = (MID + Vector3(79, 1.2, z)) * V
		_brushes.append(b)
	_dust = _part("vacuum_dust", _body, Vector3(-13, 0, -21))
	_dust.position = (MID + BOX) * V
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.6, 3.2, 0)
	_glow.omni_range = 9.0
	_glow.light_specular = 0.3
	_body.add_child(_glow)


func _part(what: String, parent: Node3D, middle := MID) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/house/%s.vox" % what), V, middle * V)
	mi.material_override = VoxelBody.PROP_MATERIAL
	parent.add_child(mi)
	return mi


## A cover of glass over the dust, with somebody in it.
func put_in(who: HeroModel) -> void:
	guest = who
	_body.add_child(who)
	who.position = (MID + BOX) * V + Vector3(0, -0.12, 0)
	who.rotation.y = -PI * 0.5
	if dome == null:
		dome = MeshInstance3D.new()
		var g := VoxelGrid.create(Vector3i(34, 24, 46), VoxelGrid.make_palette({1: Color.WHITE}))
		for z in 46:
			for y in 24:
				for x in 34:
					var r := Vector3((x - 16.5) / 16.5, (y + 0.5) / 23.0, (z - 22.5) / 22.5).length()
					if r <= 1.0 and r > 0.92:
						g.cells[g.index(x, y, z)] = 1
		dome.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-17, 0, -23) * V)
		dome.material_override = KidsRoom.clear_glass(Color(0.72, 0.88, 1.0, 0.17))
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dome.position = (MID + Vector3(20, 21, 46)) * V
		_body.add_child(dome)
	dome.visible = true
	_lid.visible = false


func let_out() -> HeroModel:
	var who := guest
	guest = null
	if who:
		_body.remove_child(who)
	if dome:
		dome.visible = false
	_lid.visible = true
	return who


func lid_place() -> Vector3:
	return _body.global_transform * ((MID + Vector3(20, 24, 46)) * V)


func button_place() -> Vector3:
	return _body.global_transform * ((MID + Vector3(60, 24, 46)) * V)


func eye_place() -> Vector3:
	return _body.global_transform * ((MID + Vector3(76, 26, 46)) * V)


func press_button(seconds := 0.12) -> void:
	create_tween().tween_property(_button, "position:y", -0.16, seconds)


## Something was too big for him. Returns where it comes out.
func pop() -> Vector3:
	var t := create_tween()
	t.tween_property(self, "hiccup", 0.8, 0.07)
	t.tween_property(self, "hiccup", 0.0, 0.40).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return lid_place() if guest == null else button_place()


func shake_eyes(how := 26.0) -> void:
	for i in 2:
		_slip[i] += Vector2.from_angle(randf() * TAU) * how


func _process(delta: float) -> void:
	_time += delta
	_body.rotation = Vector3(-lean.y, 0, -lean.x)
	_body.position.y = absf(sin(lean.x)) * 0.8 + (randf_range(0.0, 0.05) if absf(whiskers) > 14.0 else 0.0)
	var eye := get_viewport().get_camera_3d()
	if eye:  # nobody has to see him from the inside
		var from := to_local(eye.global_position)
		_body.visible = from.y > 2.3 or from.y < -0.5 or Vector2(from.x, from.z).length() > 4.4
	# The ring.
	var on := blink <= 0.0 or fmod(_time * blink, 1.0) < 0.55
	_color = _color.lerp(mood if on else OFF, 1.0 - exp(-18.0 * delta))
	_ring.albedo_color = _color
	_ring.emission = _color
	_ring.emission_energy_multiplier = 1.7
	_glow.light_color = _color
	_glow.light_energy = 1.5 * _color.get_luminance() + 0.6 * _color.r
	# Whiskers.
	for i in 2:
		_brushes[i].rotation.y += whiskers * delta * (1.0 if i == 0 else -1.0)
	# The box.
	_lid.rotation.z = -1.9 * maxf(lid, hiccup) - rattle * absf(sin(_time * 31.0)) * 0.34
	_dust.scale = Vector3(1.0, 0.35 + 1.15 * dust, 1.0)
	if guest:
		guest.position.y = (MID.y + BOX.y) * V - 0.12 + 0.42 * dust
	# The eyes: two loose discs, pushed around by every start, stop and turn.
	if delta <= 0.0:
		return
	var at := global_position
	if _was == Vector3.INF:
		_was = at
		_yaw = global_rotation.y
	var speed := (at - _was) / delta
	_was = at
	var push := (speed - _speed) / delta
	_speed = speed
	push = push.limit_length(90.0)
	var spin := wrapf(global_rotation.y - _yaw, -PI, PI) / delta
	_yaw = global_rotation.y
	for i in 2:
		var there := _eyes[i].global_basis.inverse()
		var local := there * push
		var down := there * Vector3.DOWN
		_slip[i] += (Vector2(-local.x, -local.z) * 2.4 + Vector2(down.x, down.z) * 60.0 + Vector2(0, -spin * 9.0) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * absf(whiskers) * 0.9) * delta
		_slip[i] *= exp(-2.6 * delta)
		_slip[i] -= _slide[i] * 5.0 * delta
		_slide[i] += _slip[i] * delta * 6.0
		if _slide[i].length() > LOOSE:
			var n := _slide[i].normalized()
			_slide[i] = n * LOOSE
			if _slip[i].dot(n) > 0.0:
				_slip[i] = _slip[i].bounce(n) * 0.55
		_pupils[i].position = Vector3(_slide[i].x, 4.0, _slide[i].y) * V
