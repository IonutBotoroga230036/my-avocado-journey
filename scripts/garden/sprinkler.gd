class_name Sprinkler
extends Node3D
## It goes on every night at ten, all by itself. Cats know that. They just always forget where it is.

signal wet(who: Node3D)

const LONG := 19.0  ## how far the water goes
const HIGH := 4.2
const DROPS := 46
const TURN := 0.95  ## radians in a second

var on := false
var power := 0.0
var victims: Array[Node3D] = []

var _arm: Node3D
var _mm: MultiMesh
var _angle := 0.0
var _time := 0.0
var _wait := 0.0
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var base := MeshInstance3D.new()
	base.mesh = VoxelMesher.model("res://assets/props/garden/sprinkler.vox", 0.12, Vector3(-15, 0, -15) * 0.12)
	base.material_override = VoxelBody.MATERIAL
	add_child(base)
	_arm = Node3D.new()
	_arm.position.y = 2.2
	add_child(_arm)
	var arm := MeshInstance3D.new()
	arm.mesh = VoxelMesher.model("res://assets/props/garden/sprinkler_arm.vox", 0.12)
	arm.material_override = VoxelBody.MATERIAL
	_arm.add_child(arm)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.26
	_mm.mesh = drop
	_mm.instance_count = DROPS * 2
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.72, 0.88, 1.0)
	look.emission_enabled = true
	look.emission = Color(0.36, 0.52, 0.75)
	look.roughness = 0.1
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.custom_aabb = AABB(Vector3(-24, -2, -24), Vector3(48, 14, 48))
	add_child(node)
	_sound = Sfx.ambience("stream", self, global_position, 0.0001, 9.0)


func start() -> void:
	if not on:
		Sfx.play_at("hiss", global_position, 0.8, 1.3)
	on = true


func _process(delta: float) -> void:
	_time += delta
	_wait -= delta
	power = move_toward(power, 1.0 if on else 0.0, delta * 0.7)
	_angle += TURN * delta * power
	_arm.rotation.y = _angle
	_sound.volume_db = linear_to_db(clampf(power * 0.30, 0.0001, 1.0))
	for side in 2:
		for i in DROPS:
			var k := fmod(i / float(DROPS) + _time * 0.9, 1.0)
			# What left earlier left when the arm was still looking somewhere else.
			var a := _angle + side * PI - k * TURN * 0.75
			var far := (1.6 + (LONG - 1.6) * k) * lerpf(0.4, 1.0, power)
			var at := Vector3(cos(a), 0, -sin(a)) * far + Vector3.UP * (2.3 + HIGH * 4.0 * k * (1.0 - k) * power - 2.2 * k)
			at += Vector3(sin(i * 7.0), sin(i * 5.0), cos(i * 3.0)) * 0.55 * k
			var size := (0.55 + 0.9 * k) * power
			_mm.set_instance_transform(side * DROPS + i, Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * maxf(size, 0.001)), at))
	if power < 0.6 or _wait > 0.0:
		return
	for who in victims:
		if not is_instance_valid(who):
			continue
		var to := who.global_position - global_position
		var flat := Vector2(to.x, to.z).length()
		if flat > LONG + 0.5 or flat < 1.0 or to.y > 5.0:
			continue
		var k := flat / LONG
		var at := atan2(-to.z, to.x)
		for side in 2:
			if absf(angle_difference(at, _angle + side * PI - k * TURN * 0.75)) * flat < 1.7:
				_wait = 2.2
				wet.emit(who)
				return


## Is the water going to be here in a moment? For everybody who has to wait.
func is_close(at: Vector3, seconds: float) -> bool:
	var to := at - global_position
	var k := Vector2(to.x, to.z).length() / LONG
	for side in 2:
		var off := angle_difference(_angle + side * PI - k * TURN * 0.75, atan2(-to.z, to.x))
		if off > -0.25 and off < TURN * seconds:
			return power > 0.5
	return false
