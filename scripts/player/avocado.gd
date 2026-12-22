class_name Avocado
extends CharacterBody3D
## The hero. With the seed he is heavy: slow, low jumps, but he can slam and throw.
## Without it he is light: fast, double jump, and very worried.

signal freshness_changed(value: float)
signal seed_lost
signal seed_found
signal thrown
signal slammed
signal healed
signal browned  ## game over

@export_group("With the seed")
@export var heavy_speed := 6.4
@export var heavy_jump := 9.2
@export_group("Without the seed")
@export var light_speed := 9.4
@export var light_jump := 10.6
@export var second_jump := 9.8
@export_group("Dash")
@export var dash_speed := 18.0
@export var dash_time := 0.2
@export var dash_wait := 0.75
@export_group("Slam")
@export var slam_speed := 34.0
@export var slam_radius := 1.75
@export_group("Throw")
@export var slowest_throw := 17.0
@export var fastest_throw := 35.0
@export var charge_time := 0.75
@export_group("Freshness")
@export var browning := 0.22  ## lost every second, just from being cut open
@export var bite_every := 13.0  ## one missing chunk per this much freshness
@export var lime_power := 26.0

var seed_body: Seed
var camera_rig: CameraRig
var model: HeroModel
var freshness := 100.0
var has_seed := true
var controllable := false
var charge := 0.0
var charging := false
var call_progress := 0.0
var aim := Vector3.ZERO

var _dash_left := 0.0
var _dash_wait := 0.0
var _dash_dir := Vector3.ZERO
var _safe := 0.0  ## seconds of not being hittable
var _stun := 0.0
var _coyote := 0.0
var _jump_wish := 0.0
var _jumps := 0
var _slam := 0  ## 0 no, 1 winding up, 2 falling
var _slam_time := 0.0
var _was_on_floor := true
var _fall := 0.0
var _facing := 0.0
var _gone := false
var _step := 0.0
var _arc: MeshInstance3D


func _ready() -> void:
	collision_layer = 0b100
	collision_mask = 0b11
	floor_max_angle = deg_to_rad(62.0)
	floor_snap_length = 0.25
	safe_margin = 0.02
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.62
	shape.shape = capsule
	shape.position.y = 0.82
	add_child(shape)
	model = HeroModel.new()
	add_child(model)
	_facing = rotation.y
	rotation.y = 0.0
	model.rotation.y = _facing
	_make_arc()


# --- seed ---------------------------------------------------------------------

func lose_seed(fling: Vector3) -> void:
	if not has_seed:
		return
	has_seed = false
	charging = false
	charge = 0.0
	model.charge = 0.0
	model.has_seed = false
	model.panic = true
	seed_body.pop(model.belly_position(), fling)
	seed_lost.emit()


func _catch_seed() -> void:
	has_seed = true
	call_progress = 0.0
	seed_body.hold()
	model.has_seed = true
	model.panic = false
	model.squash(0.28)
	model.set_mood(HeroModel.Mood.HAPPY)
	Sfx.play("catch")
	seed_found.emit()


func _throw() -> void:
	var power := clampf(charge, 0.0, 1.0)
	charging = false
	charge = 0.0
	model.charge = 0.0
	has_seed = false
	model.has_seed = false
	model.panic = true
	model.squash(-0.25)
	seed_body.launch(_throw_from(), _throw_velocity(power), power)
	Sfx.play("throw", 0.8, 0.85 + power * 0.35)
	thrown.emit()


func _throw_from() -> Vector3:
	return global_position + Vector3.UP * (HeroModel.HEIGHT + 0.30) + _look_dir() * 0.25


## Aims so the seed really lands on the crosshair, gravity included.
func _throw_velocity(power: float) -> Vector3:
	var to := aim - _throw_from()
	var speed := lerpf(slowest_throw, fastest_throw, power)
	var time := clampf(to.length() / speed, 0.05, 1.4)
	return to / time + Vector3.UP * 0.5 * float(ProjectSettings.get_setting("physics/3d/default_gravity")) * time


func _look_dir() -> Vector3:
	return Vector3(-sin(_facing), 0, -cos(_facing))


# --- getting hurt ---------------------------------------------------------------

func is_safe() -> bool:
	return _safe > 0.0 or _gone or not controllable


## `from` points from the avocado to whatever hit him.
func take_hit(from: Vector3, cost: float, knock := 9.0) -> bool:
	if is_safe():
		return false
	_safe = 1.25
	_stun = 0.32
	_slam = 0
	_dash_left = 0.0
	from.y = 0
	from = from.normalized() if from.length() > 0.01 else -_look_dir()
	velocity = -from * knock + Vector3.UP * 6.5
	model.set_mood(HeroModel.Mood.HURT, 0.7)
	model.flash()
	model.squash(0.4)
	Sfx.play("hurt")
	get_tree().call_group("camera_shaker", "shake", 0.55)
	if has_seed:
		# The seed flies up and to the side: close enough to grab, if you are quick.
		lose_seed((-from).rotated(Vector3.UP, randf_range(-1.1, 1.1)) * randf_range(5.0, 7.5) + Vector3.UP * 8.5)
		Sfx.play("lose_seed")
	_change_freshness(-cost, from)
	return true


func heal(amount: float) -> void:
	_change_freshness(amount, Vector3.ZERO)
	Sfx.play("heal")
	Debris.puff(global_position + Vector3.UP, Color("a8d850"), 14, 0.08, 3.0, Vector3.UP * 3)
	model.squash(-0.2)
	healed.emit()


func _change_freshness(by: float, from: Vector3) -> void:
	freshness = clampf(freshness + by, 0.0, 100.0)
	var bites := clampi(floori((100.0 - freshness) / bite_every), 0, HeroModel.BITES.size())
	if by < -1.0 and model.bites_taken() < bites:
		for i in bites - model.bites_taken():
			model.bite(from)
	elif by > 0.0 and model.bites_taken() > bites:
		model.heal(model.bites_taken() - bites)
	model.set_brown(clampf((85.0 - freshness) / 85.0, 0.0, 1.0) * 0.85)
	freshness_changed.emit(freshness)
	if freshness <= 0.0 and not _gone:
		_gone = true
		controllable = false
		model.set_mood(HeroModel.Mood.HURT, 99.0)
		browned.emit()


func shove(by: Vector3) -> void:
	velocity.x += by.x
	velocity.z += by.z


# --- moving ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	_safe -= delta
	_stun -= delta
	_dash_wait -= delta
	_jump_wish -= delta
	_coyote = 0.1 if on_floor else _coyote - delta
	if on_floor:
		_jumps = 0
	var wish := Vector3.ZERO
	if controllable and _stun <= 0.0:
		var stick := Input.get_vector("left", "right", "forward", "back")
		wish = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, camera_rig.yaw)
		_read_buttons(delta, wish, on_floor)
		_change_freshness(-browning * delta, Vector3.ZERO)
	elif _gone:
		wish = Vector3.ZERO

	var top := heavy_speed if has_seed else light_speed
	if charging:
		top *= 0.55
	var grip := 11.0 if on_floor else 4.5
	if _stun > 0.0:
		grip = 1.2
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(wish * top, 1.0 - exp(-grip * delta))
	if _dash_left > 0.0:
		_dash_left -= delta
		flat = _dash_dir * dash_speed
		if _dash_left <= 0.0:
			flat *= 0.45
	velocity.x = flat.x
	velocity.z = flat.z
	_fall_down(delta, on_floor)
	_fall = velocity.y
	move_and_slide()
	_push_things(delta)
	_after_move(delta, wish, flat)
	_look_after_seed(delta)
	_was_on_floor = is_on_floor()


func _read_buttons(delta: float, wish: Vector3, on_floor: bool) -> void:
	if Input.is_action_just_pressed("jump"):
		_jump_wish = 0.12
	if _jump_wish > 0.0 and _slam == 0:
		if _coyote > 0.0:
			velocity.y = heavy_jump if has_seed else light_jump
			_coyote = 0.0
			_jump_wish = 0.0
			_jumps = 1
			model.squash(-0.3)
			Sfx.play("jump", 0.7, 0.85 if has_seed else 1.1)
		elif not has_seed and _jumps < 2:
			velocity.y = second_jump
			_jump_wish = 0.0
			_jumps = 2
			model.squash(-0.35)
			Sfx.play("jump2", 0.7)
			Debris.puff(global_position, Color("f0ead8"), 6, 0.07, 2.0)
	if Input.is_action_just_released("jump") and velocity.y > 3.0 and _slam == 0:
		velocity.y *= 0.5

	if Input.is_action_just_pressed("dash") and _dash_wait <= 0.0 and _slam == 0:
		_dash_dir = wish.normalized() if wish.length() > 0.2 else _look_dir()
		_dash_left = dash_time
		_dash_wait = dash_wait
		_safe = maxf(_safe, dash_time + 0.1)
		velocity.y = maxf(velocity.y, 1.5)
		model.squash(0.22)
		Sfx.play("dash")
		Debris.puff(global_position + Vector3.UP * 0.3, Color("efe9dc"), 8, 0.08, 1.6, -_dash_dir * 3)

	if Input.is_action_just_pressed("slam") and has_seed and _slam == 0:
		_slam = 1
		_slam_time = 0.0
		charging = false
		charge = 0.0
		model.charge = 0.0
		velocity.y = 8.6 if on_floor else maxf(velocity.y, 3.5)
		Sfx.play("jump", 0.6, 1.3)

	if has_seed and _slam == 0:
		if Input.is_action_just_pressed("throw"):
			charging = true
			charge = 0.0
		if charging:
			charge = minf(charge + delta / charge_time, 1.0)
			model.charge = maxf(charge, 0.01)
			aim = camera_rig.aim_point([get_rid(), seed_body.get_rid()])
			if not Input.is_action_pressed("throw"):
				_throw()


func _fall_down(delta: float, on_floor: bool) -> void:
	var gravity := 24.0
	if _slam > 0:
		_slam_time += delta
		if _slam == 1:
			velocity.y -= gravity * delta
			velocity.x *= 0.9
			velocity.z *= 0.9
			if _slam_time > 0.24 and velocity.y < 2.5:
				_slam = 2
				velocity = Vector3(0, -slam_speed, 0)
		elif on_floor or (_slam_time > 0.35 and velocity.y > -1.0):
			_land_slam()
		else:
			velocity.y = -slam_speed
		return
	if on_floor and velocity.y <= 0.0:
		velocity.y = -2.0
	else:
		velocity.y -= gravity * (1.4 if velocity.y < 0.0 else 1.0) * delta
	velocity.y = maxf(velocity.y, -40.0)


func _land_slam() -> void:
	_slam = 0
	_safe = maxf(_safe, 0.25)
	velocity = Vector3.UP * 5.0
	model.squash(0.45)
	model.set_mood(HeroModel.Mood.EFFORT, 0.3)
	Sfx.play_at("slam", global_position)
	get_tree().call_group("camera_shaker", "shake", 0.6)
	VoxelBody.blast(get_tree(), global_position + Vector3.DOWN * 0.1, slam_radius, Vector3.UP * 6.0, true, 6.0)
	Debris.puff(global_position + Vector3.UP * 0.2, Color("d8cfc0"), 16, 0.1, 5.0)
	slammed.emit()


func _push_things(delta: float) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var other := hit.get_collider() as RigidBody3D
		if other and not other.freeze:
			var push := -hit.get_normal()
			push.y = minf(push.y, 0.0) * 0.2
			var force := (44.0 if has_seed else 30.0) * (2.2 if _dash_left > 0.0 else 1.0)
			other.apply_impulse(push * force * delta * minf(other.mass, 5.0), hit.get_position() - other.global_position)


func _after_move(delta: float, wish: Vector3, flat: Vector3) -> void:
	if is_on_floor() and not _was_on_floor:
		if _fall < -6.0:
			model.squash(clampf(-_fall * 0.022, 0.1, 0.4))
			Sfx.play("land", clampf(-_fall / 20.0, 0.2, 0.8))
			Debris.puff(global_position + Vector3.UP * 0.1, Color("e6dfd0"), 5, 0.06, 2.0)
	if charging:
		var d := aim - global_position
		_facing = lerp_angle(_facing, atan2(-d.x, -d.z), 1.0 - exp(-22.0 * delta))
	elif wish.length() > 0.1:
		_facing = lerp_angle(_facing, atan2(-wish.x, -wish.z), 1.0 - exp(-14.0 * delta))
	model.rotation.y = _facing
	model.rotation.x = lerpf(model.rotation.x, (-0.28 if _dash_left > 0.0 else -0.012 * flat.length()) if not _gone else -1.45, 1.0 - exp(-12.0 * delta))
	model.pose.tuck = move_toward(model.pose.tuck, 1.0 if _slam > 0 else 0.0, delta * 9.0)
	model.move(flat.length(), is_on_floor() or _slam > 0)
	model.visible = true if _safe < 0.12 or _stun > 0.0 or _dash_left > -0.12 else fmod(_safe, 0.16) > 0.05
	if is_on_floor() and flat.length() > 3.0:
		_step -= flat.length() * delta
		if _step <= 0.0:
			_step = 2.1
			Sfx.play_at("land", global_position, 0.13, 1.5 if not has_seed else 1.1)
	if camera_rig:
		camera_rig.zoom = move_toward(camera_rig.zoom, 1.0 if charging else 0.0, delta * 6.0)
		camera_rig.rush = move_toward(camera_rig.rush, 1.0 if not has_seed and flat.length() > 7.0 else 0.0, delta * 3.0)
	_draw_arc()


func _look_after_seed(delta: float) -> void:
	if has_seed or not controllable:
		call_progress = 0.0
		return
	var middle := global_position + Vector3.UP * 0.8
	var gap := seed_body.global_position.distance_to(middle)
	if seed_body.can_be_caught():
		if gap < 1.15:
			_catch_seed()
			return
		if gap < 3.0 and seed_body.since_thrown > 0.6:  # it wants to come home
			seed_body.apply_central_force((middle - seed_body.global_position).normalized() * 34.0)
	if Input.is_action_pressed("call") and seed_body.is_loose() and seed_body.since_thrown > 0.4 and velocity.length() < 3.0:
		call_progress = minf(call_progress + delta / 0.8, 1.0)
		if call_progress >= 1.0:
			call_progress = 0.0
			seed_body.hop_to(self)
			Sfx.play("call")
	else:
		call_progress = 0.0


# --- the dotted line that shows where a throw will go -----------------------------

func _make_arc() -> void:
	_arc = MeshInstance3D.new()
	_arc.top_level = true
	_arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.mesh = ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc.material_override = mat
	add_child(_arc)


func _draw_arc() -> void:
	var im: ImmediateMesh = _arc.mesh
	im.clear_surfaces()
	if not charging or charge < 0.05:
		return
	var p := _throw_from()
	var v := _throw_velocity(charge)
	var cam := camera_rig.camera
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 22:
		var t := (i + 1) * 0.045
		var q := p + v * t + Vector3.DOWN * 12.0 * t * t
		var r := 0.075 * (1.0 - i / 30.0)
		var x := cam.global_basis.x * r
		var y := cam.global_basis.y * r
		var c := Color(1.0, lerpf(0.95, 0.55, charge), lerpf(0.8, 0.2, charge), 0.9 * (1.0 - i / 24.0))
		for corner: Vector3 in [-x - y, x - y, x + y, -x - y, x + y, -x + y]:
			im.surface_set_color(c)
			im.surface_add_vertex(q + corner)
		if q.distance_to(p) > aim.distance_to(p) or q.y < 0.0:
			break
	im.surface_end()
