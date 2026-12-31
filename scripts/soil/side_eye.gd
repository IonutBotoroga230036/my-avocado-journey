class_name SideEye
extends Node
## Looks at him from the side, like somebody who looks at a page.

var eye: CameraRig
var hero: Avocado
var ground: Underground
var on := false
var far := 15.0  ## how far away. It changes slowly
var lens := 36.0
var rise := 1.0  ## the middle of the picture is so far above his feet
var follow := Vector3.INF  ## somebody else is more important right now
var above := 0.055  ## how much it looks down on him, a share of how far away it is
var lead := 1.6  ## how far it looks ahead of him

var _at := Vector2.ZERO
var _ahead := Vector2.ZERO
var _far := 15.0
var _above := 0.055


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 10  # after everybody else has moved


## From now on. `at_once` without a ride to get there.
func start(at_once := true) -> void:
	on = true
	eye.active = false
	eye.yaw = 0.0
	if at_once:
		_at = _want()
		_ahead = Vector2.ZERO
		_far = far
		_above = above
		_look()
	else:  # from where a film has left it
		var from := eye.camera.global_position
		_far = from.z
		_at = Vector2(from.x, from.y - _far * _above)
		_ahead = Vector2.ZERO


func _want() -> Vector2:
	var p := follow if follow != Vector3.INF else hero.get_global_transform_interpolated().origin
	return Vector2(p.x, p.y + rise)


func _process(delta: float) -> void:
	if not on:
		return
	var digger := hero.toy as Digger
	var to := Vector2.ZERO
	if follow == Vector3.INF:
		to.x = clampf(hero.velocity.x * 0.35, -1.0, 1.0) * lead
		if digger and Input.is_action_pressed("use") and hero.controllable:
			to += digger.way * lead * 0.8
	_ahead = _ahead.lerp(to, 1.0 - exp(-1.8 * delta))
	var want := _want() + _ahead
	_at.x = lerpf(_at.x, want.x, 1.0 - exp(-6.0 * delta))
	_at.y = lerpf(_at.y, want.y, 1.0 - exp(-5.0 * delta))
	_far = lerpf(_far, far, 1.0 - exp(-1.6 * delta))
	_above = lerpf(_above, above, 1.0 - exp(-1.6 * delta))
	_look()


func _look() -> void:
	var from := Vector3(_at.x, _at.y + _far * _above, _far)
	eye.camera.fov = lens
	eye.camera.look_at_from_position(from, Vector3(_at.x, _at.y, Earth.WALK))
	var jolt := eye._trauma * eye._trauma
	var t := Time.get_ticks_msec() * 0.001
	eye.camera.rotation += Vector3(sin(t * 61.0) + sin(t * 37.0), sin(t * 53.0) + sin(t * 41.0), sin(t * 47.0)) * 0.012 * jolt
	ground.look_here(_at)
	ground.shine_from(hero.model.belly_position() + Vector3(0, 0.05, 0.75))
