class_name CameraRig
extends Node3D
## Third-person camera. Follows the avocado and shakes when things break.
##
## It never bumps into anything. Walls are invisible from behind, and furniture that gets
## in the way fades out, so you can fight with your back against a cupboard and still see
## the cat.

@export var target: Node3D
var level: Level
@export_range(2.0, 12.0) var distance := 7.0
@export_range(0.5, 4.0) var height := 2.3
@export_range(0.0005, 0.01) var mouse_speed := 0.0023
@export_range(0.5, 8.0) var stick_speed := 3.0
@export var invert_y := false
@export_range(0.3, 1.4) var highest_look := 1.3  ## how far up he can look, in radians

var active := true
var yaw := 0.0
var pitch := -0.22
var zoom := 0.0  ## 0..1 while charging a throw
var rush := 0.0  ## 0..1 widens the view while running light
var camera: Camera3D

var _pivot := Vector3.ZERO
var _length := 6.0
var _low := 0.0  ## the camera stays between these two heights
var _high := 100.0
var _trauma := 0.0
var _time := 0.0
var _look_wait := 0
var _turning := 0.0  ## how long he has been looking around with keys
var _by_hand := 0.0  ## seconds since he moved the camera himself
var _in_the_way := {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.08
	camera.far = 160.0
	add_child(camera)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and active:
		var m := (event as InputEventMouseMotion).screen_relative * mouse_speed * float(Save.read("controls", "mouse")) * lerpf(1.0, 0.65, zoom)
		yaw -= m.x
		_by_hand = 0.0
		pitch = clampf(pitch - m.y * (-1.0 if invert_y or Save.read("controls", "invert_y") else 1.0), -1.25, highest_look)


## Turns slowly until it looks where he walks. When he comes straight towards it, it waits.
func _fall_in_behind(delta: float) -> void:
	var body := target as CharacterBody3D
	if body == null or zoom > 0.0:
		return
	var way := Vector2(body.velocity.x, body.velocity.z)
	if way.length() < 1.5:
		return
	var off := wrapf(atan2(-way.x, -way.y) - yaw, -PI, PI)
	if absf(off) < 2.5:
		yaw += off * (1.0 - exp(-1.3 * delta)) * clampf(way.length() / 7.0, 0.0, 1.0)


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount * float(Save.read("video", "shake")), 1.0)


func snap() -> void:
	if target:
		_pivot = target.global_position + Vector3.UP * height
	_length = distance
	if level and target:
		_low = level.floor_at(_pivot)
		_high = level.ceiling_at(_pivot)


## Flat direction the camera looks in.
func forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


## What the crosshair points at.
func aim_point(ignore: Array[RID], mask := 0b1011) -> Vector3:
	var from := camera.global_position
	var dir := -camera.global_basis.z
	var start := from + dir * maxf(_length - 0.6, 0.5)
	var ray := PhysicsRayQueryParameters3D.create(start, from + dir * 60.0, mask, ignore)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else from + dir * 40.0


func _process(delta: float) -> void:
	_time += delta
	_trauma = maxf(_trauma - delta * 1.5, 0.0)
	var jolt := _trauma * _trauma
	var tremble := Vector3(sin(_time * 61.0) + sin(_time * 37.0), sin(_time * 53.0) + sin(_time * 41.0), sin(_time * 47.0)) * 0.022 * jolt
	if not active:  # a cutscene moves the camera
		camera.rotation += tremble * delta * 30.0
		# Nothing fades out in a film.
		RenderingServer.global_shader_parameter_set("view_target", Vector3(0, -1000, 0))
		return
	if target == null:
		return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	stick *= float(Save.read("controls", "stick"))
	_by_hand = 0.0 if stick.length() > 0.05 else _by_hand + delta
	if not Prompt.pad:  # a key is all or nothing, so it starts slowly
		_turning = _turning + delta if stick.length() > 0.05 else 0.0
		stick *= lerpf(0.22, 0.85, smoothstep(0.0, 0.7, _turning))
	yaw -= stick.x * stick_speed * delta * lerpf(1.0, 0.6, zoom)
	pitch = clampf(pitch - stick.y * stick_speed * 0.75 * delta * (-1.0 if invert_y or Save.read("controls", "invert_y") else 1.0), -1.25, highest_look)

	if Save.read("controls", "follow") and _by_hand > 0.8:
		_fall_in_behind(delta)

	var want := target.get_global_transform_interpolated().origin + Vector3.UP * height
	_pivot.x = want.x
	_pivot.z = want.z
	_pivot.y = lerpf(_pivot.y, want.y, 1.0 - exp(-12.0 * delta))
	var look := Basis.from_euler(Vector3(pitch, yaw, 0))
	var side := look.x * 0.9 * zoom
	var back := look.z
	var reach := lerpf(distance, distance * 0.68, zoom)
	_length = lerpf(_length, reach, 1.0 - exp(-9.0 * delta))
	var at := _pivot + back * _length + side
	if level:
		_low = lerpf(_low, level.floor_at(want), 1.0 - exp(-9.0 * delta))
		_high = lerpf(_high, level.ceiling_at(want), 1.0 - exp(-9.0 * delta))
		at.y = clampf(at.y, _low + 0.25, maxf(_high - 0.4, _low + 0.3))
	camera.global_transform = Transform3D(look, at)
	camera.rotation += tremble
	var chest := want - Vector3.UP * (height - 1.0)
	RenderingServer.global_shader_parameter_set("view_target", chest)
	_clear_view(at, chest, delta)
	camera.fov = lerpf(camera.fov, float(Save.read("video", "fov")) - 14.0 * zoom + 6.0 * rush, 1.0 - exp(-10.0 * delta))


## If something big stands between the camera and the avocado, it fades out together with
## its neighbours, so you never look at the inside of a cupboard.
func _clear_view(from: Vector3, to: Vector3, delta: float) -> void:
	_look_wait -= 1
	if _look_wait <= 0:
		_look_wait = 4
		var reach := maxf(from.distance_to(to) - 1.0, 0.1)
		var dir := from.direction_to(to)
		var spots: Array[Vector3] = [from, from + dir * reach * 0.33, from + dir * reach * 0.66, from + dir * reach]
		var bodies := get_tree().get_nodes_in_group(VoxelBody.GROUP).filter(func(b: VoxelBody) -> bool:
			return (b.anchor != VoxelBody.Anchor.ROOM or b.see_through) and b.volume() > 3.0)
		var blocked := bodies.any(func(b: VoxelBody) -> bool:
			return b.volume() > 18.0 and spots.any(func(p: Vector3) -> bool: return b.near(p, 0.35)))
		for b: VoxelBody in bodies:
			var gone := blocked and (b.near(spots[0], 4.0) or b.near(spots[1], 3.2) or b.near(spots[2], 1.8) or b.near(spots[3], 0.4))
			if gone or b.hidden > 0.0:
				_in_the_way[b] = 1.0 if gone else 0.0
	for b: Variant in _in_the_way.keys():
		if not is_instance_valid(b):
			_in_the_way.erase(b)
			continue
		var body: VoxelBody = b
		body.hidden = move_toward(body.hidden, _in_the_way[b], delta * 7.0)
		if body.hidden == 0.0 and _in_the_way[b] == 0.0:
			_in_the_way.erase(b)
