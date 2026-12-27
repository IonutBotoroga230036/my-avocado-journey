class_name Toaster
extends Toy
## Lever down, wait, and out he goes. The longer the lever stays down, the further he flies.
##
## He aims with the camera, the toaster leans that way. In the air he can steer a little, and dive.
## What he hits, breaks. This is how chapter 3 ends.

signal launched
signal crashed(at: Vector3, speed: float)
signal stopped(far: float)  ## he stands on his own feet again, this far away

enum State { INSIDE, FLYING, OUT }

const V := 0.155
const SLOT := Vector3(0.0, 1.55, 0.34)  ## where his feet are, seen from the bottom of the toaster
const SLOWEST := 21.0
const FASTEST := 44.0
const CHARGE := 1.15
const G := 24.0
const ONE := 1.7  ## how tall an avocado is: that is what distances are measured in

var state := State.OUT
var charge := -1.0  ## 0..1 while the lever is down
var fire: Flames
var far := 0.0  ## how far this flight went
var goal := Vector3.INF  ## whoever looks more or less at this place flies there, if the lever is down long enough

var _box: Node3D  ## leans and turns
var _yaw := 0.0
var _lift := 0.5  ## how steep, in radians
var _speed := Vector3.ZERO
var _from := Vector3.ZERO
var _bounces := 0
var _air := 0.0
var _dive := false
var _spin := 0.0
var _coil: OmniLight3D
var _dots: MeshInstance3D
var _toast: Array = []  ## slices that fly along: [node, speed, seconds]
var _tick := 0.0
var _distance := 7.0
var _height := 2.3


func _begin() -> void:
	_box = Node3D.new()
	add_child(_box)
	_box.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var g := VoxelGrid.load_vox("res://assets/props/fine/toaster.vox")
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * V)
	var red := VoxelBody.PROP_MATERIAL.duplicate() as ShaderMaterial
	red.set_shader_parameter("see_through", 0.0)
	mi.material_override = red
	mi.set_instance_shader_parameter("tint", Color(0.80, 0.66, 0.66))  # it stands in the sun
	mi.rotation.y = PI  # its front looks where he flies
	_box.add_child(mi)
	_coil = OmniLight3D.new()
	_coil.light_color = Color(1.0, 0.42, 0.12)
	_coil.light_energy = 0.0
	_coil.omni_range = 5.0
	_coil.position = Vector3(0, 2.6, 0)
	_coil.light_volumetric_fog_energy = 0.0
	_box.add_child(_coil)
	fire = Flames.new()
	add_child(fire)
	_dots = MeshInstance3D.new()
	_dots.mesh = ImmediateMesh.new()
	_dots.top_level = true
	_dots.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_dots.material_override = ink
	add_child(_dots)
	_distance = hero.camera_rig.distance
	_height = hero.camera_rig.height


func take_away() -> void:
	hero.camera_rig.distance = _distance
	hero.camera_rig.height = _height
	super()


func place(at: Vector3, yaw: float) -> void:
	_box.global_position = at
	_yaw = yaw


## In he goes.
func climb_in() -> void:
	state = State.INSIDE
	charge = -1.0
	_speed = Vector3.ZERO
	hero.velocity = Vector3.ZERO
	hero.model.position = Vector3.ZERO
	hero.model.squash(0.3)
	hero.camera_rig.yaw = _yaw
	hero.camera_rig.pitch = -0.10
	Sfx.play("clunk", 0.7)
	_put_him_in(0.0)
	hero.reset_physics_interpolation()
	hero.camera_rig.snap()


func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	return state != State.OUT


## He sees the flight with his own eyes, but not the landing.
func from_outside() -> bool:
	return state == State.FLYING and _bounces > 0


func moves_him(delta: float, wish: Vector3) -> bool:
	match state:
		State.INSIDE:
			_wait_inside(delta)
			return true
		State.FLYING:
			_fly(delta, wish)
			return true
	return false


# --- inside -------------------------------------------------------------------------------

func _wait_inside(delta: float) -> void:
	var eye := hero.camera_rig
	var yaw := eye.yaw
	var lift := clampf(0.56 + eye.pitch * 1.15, 0.10, 1.35)
	if goal != Vector3.INF:
		var off := (-eye.camera.global_basis.z).angle_to(goal - eye.camera.global_position)
		var help := smoothstep(0.42, 0.20, off)
		var to := goal - _start_point()
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), help)
		lift = lerpf(lift, _solve(to, lerpf(SLOWEST, FASTEST, maxf(charge, 0.0))), help)
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-14.0 * delta))
	_lift = lerpf(_lift, lift, 1.0 - exp(-12.0 * delta))
	if Input.is_action_just_pressed("use"):
		charge = 0.0
		Sfx.play("click", 0.9, 0.7)
		Sfx.play("spring", 0.35, 0.6)
	if charge >= 0.0:
		charge = minf(charge + delta / CHARGE, 1.0)
		_tick -= delta
		if _tick <= 0.0:
			_tick = lerpf(0.22, 0.07, charge)
			Sfx.play("tick", 0.35 + charge * 0.4, 0.9 + charge * 0.7)
		if randf() < delta * 14.0 * charge:
			fire.puff(_box.global_transform * Vector3(randf_range(-1.6, 1.6), 3.6, -0.4), 1, 0.08, Vector3.UP * 2.0, 0.4, 0.8)
		if not Input.is_action_pressed("use"):
			_launch()
			return
	_put_him_in(maxf(charge, 0.0))
	var high := goal != Vector3.INF  # he looks up, and still wants to see himself
	hero.camera_rig.distance = lerpf(hero.camera_rig.distance, 10.0 if high else 11.0, 1.0 - exp(-5.0 * delta))
	hero.camera_rig.height = lerpf(hero.camera_rig.height, 7.4 if high else 3.4, 1.0 - exp(-5.0 * delta))


## How steep, to get there with this speed. When it is too slow for that: as far as it goes.
func _solve(to: Vector3, speed: float) -> float:
	var flat := Vector2(to.x, to.z).length()
	var v := speed * speed
	var root := v * v - G * (G * flat * flat + 2.0 * to.y * v)
	if root < 0.0:
		return PI * 0.25 + atan2(to.y, flat) * 0.5
	return atan2(v - sqrt(root), G * flat)


func _put_him_in(down: float) -> void:
	var tremble := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03 * down
	_box.global_basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -(PI * 0.5 - _lift) * 0.36)
	var feet := _box.global_transform * (Vector3(SLOT.x, SLOT.y + 1.75 - 1.7 * down, -SLOT.z) + tremble)
	hero.global_position = feet
	hero._facing = _yaw
	hero.model.global_basis = _box.global_basis
	hero.model.move(0.0, true)
	hero.arms_up = false
	hero.model.panic = down > 0.55
	if down > 0.55:
		hero.model.set_mood(HeroModel.Mood.WORRIED, 0.3)
	_coil.light_energy = 0.4 + 5.0 * down


func _way() -> Vector3:
	return Basis(Vector3.UP, _yaw) * Vector3(0, sin(_lift), -cos(_lift))


func _start_point() -> Vector3:
	return _box.global_transform * Vector3(0, 4.2, -SLOT.z)


func _launch() -> void:
	var power := charge
	charge = -1.0
	state = State.FLYING
	_speed = _way() * lerpf(SLOWEST, FASTEST, power)
	_from = _box.global_position
	_bounces = 0
	_air = 0.0
	_dive = false
	_spin = 0.0
	far = 0.0
	_coil.light_energy = 0.6
	hero.global_position = _start_point() - Vector3.UP * 0.8
	hero.model.panic = false
	hero.model.squash(-0.45)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 1.0)
	Sfx.play("toaster", 1.2)
	Sfx.play("spring", 1.0)
	Sfx.play("whoosh", 0.6 + power * 0.6, 0.9)
	fire.puff(_start_point(), 14, 0.18, _way() * 9.0, 2.5)
	Debris.puff(_start_point(), Color("b98142"), 22, 0.09, 4.0, _way() * 9.0)
	hero.get_tree().call_group("camera_shaker", "shake", 0.35 + power * 0.4)
	for i in 2:
		var slice := MeshInstance3D.new()
		var g := VoxelGrid.load_vox("res://assets/props/fine/toast.vox")
		slice.mesh = VoxelMesher.whole_mesh(g, 0.10)
		slice.material_override = VoxelBody.MATERIAL
		slice.top_level = true
		slice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(slice)
		slice.global_position = _start_point()
		_toast.append([slice, _speed * randf_range(0.55, 0.8) + Vector3(randf_range(-4, 4), randf_range(0, 5), randf_range(-4, 4)), 2.4])
	launched.emit()


# --- outside --------------------------------------------------------------------------------

func _fly(delta: float, wish: Vector3) -> void:
	_air += delta
	if not _dive and _air > 0.25 and (Input.is_action_just_pressed("slam") or Input.is_action_just_pressed("use") or Input.is_action_just_pressed("alt")):
		_dive = true
		_speed = Vector3(_speed.x * 0.5, -38.0, _speed.z * 0.5)
		Sfx.play("whoosh", 1.0, 0.8)
	_speed.y -= G * delta
	_speed += wish * (15.0 if _bounces == 0 else 9.0) * delta
	hero.velocity = _speed
	var hit := hero.move_and_collide(_speed * delta)
	if hit:
		_crash(hit)
	if state != State.FLYING:
		return
	# Head first, like somebody with a cape. After the first crash he just tumbles.
	var basis_now := hero.model.global_basis.orthonormalized()
	if _bounces == 0:
		var up := _speed.normalized()
		var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
		hero.model.global_basis = basis_now.slerp(Basis(side, up, side.cross(up)) * Basis(Vector3.UP, PI), 1.0 - exp(-10.0 * delta))
		hero.arms_up = true
		far = Vector2(hero.global_position.x - _from.x, hero.global_position.z - _from.z).length() / ONE
	else:
		_spin = lerpf(_spin, clampf(_speed.length() * 0.7, 2.0, 14.0), 1.0 - exp(-6.0 * delta))
		hero.model.global_basis = Basis(_speed.cross(Vector3.UP).normalized() if Vector2(_speed.x, _speed.z).length() > 0.5 else Vector3.RIGHT, -_spin * delta) * basis_now
		hero.arms_up = false
	hero.model.move(9.0, false)
	hero.model.hanging = hero.arms_up
	hero.camera_rig.distance = lerpf(hero.camera_rig.distance, 9.0, 1.0 - exp(-3.0 * delta))
	hero.camera_rig.height = lerpf(hero.camera_rig.height, _height, 1.0 - exp(-3.0 * delta))
	hero.camera_rig.rush = move_toward(hero.camera_rig.rush, 1.0, delta * 4.0)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.04
		Debris.puff(hero.global_position + Vector3.UP * 0.6, Color("c99a62"), 1, 0.07, 0.8, _speed * 0.1)


func _crash(hit: KinematicCollision3D) -> void:
	var normal := hit.get_normal()
	var hard := absf(_speed.dot(normal))
	var at := hit.get_position()
	if hard > 8.0:
		var power := clampf((hard - 8.0) / 34.0, 0.0, 1.0)
		var r := lerpf(1.1, 3.0, power) * (1.2 if _dive else 1.0)
		VoxelBody.blast(hero.get_tree(), at - normal * r * 0.25, r, _speed.normalized() * lerpf(5.0, 14.0, power) + Vector3.UP * 2.0, true, 6.0 + 9.0 * power)
		hero.get_tree().call_group("camera_shaker", "shake", 0.25 + 0.6 * power)
		if power > 0.35:
			hero.get_tree().call_group("game", "hit_stop", 0.05 + 0.05 * power)
		Sfx.play_at("slam", at, 0.5 + power)
		Debris.puff(at, Color("d8cfc0"), 14, 0.12, 5.0)
		crashed.emit(at, hard)
	hero.model.squash(clampf(hard * 0.02, 0.1, 0.4))
	_bounces += 1
	_dive = false
	var other := hit.get_collider() as VoxelBody
	if other and other.anchor == VoxelBody.Anchor.LOOSE and hard > 8.0:
		_speed *= 0.72  # straight on
	else:
		_speed = _speed.bounce(normal) * (0.45 if hard > 8.0 else 0.3)
	if (_speed.length() < 6.5 and normal.y > 0.5) or _bounces > 7:
		_get_up()


func _get_up() -> void:
	state = State.OUT
	hero.velocity = Vector3(_speed.x, 5.0, _speed.z)
	hero._facing = atan2(-_speed.x, -_speed.z) if Vector2(_speed.x, _speed.z).length() > 0.5 else hero._facing
	hero.model.rotation = Vector3(0, hero._facing, 0)
	hero.arms_up = false
	hero.model.squash(0.35)
	stopped.emit(far)


func _process(delta: float) -> void:
	for t: Array in _toast.duplicate():
		var slice: Node3D = t[0]
		t[2] -= delta
		t[1] = (t[1] as Vector3) + Vector3.DOWN * G * delta
		slice.global_position += t[1] * delta
		slice.rotation += Vector3(5, 3, 7) * delta
		if t[2] <= 0.0 or slice.global_position.y < 0.0:
			Debris.puff(slice.global_position, Color("b98142"), 8, 0.09, 3.0)
			slice.queue_free()
			_toast.erase(t)
	if hero == null:
		return
	if state == State.OUT:
		hero.camera_rig.distance = lerpf(hero.camera_rig.distance, _distance, 1.0 - exp(-3.0 * delta))
	_draw_dots()


## The first part of the way. The rest is up to him.
func _draw_dots() -> void:
	var im: ImmediateMesh = _dots.mesh
	im.clear_surfaces()
	if state != State.INSIDE:
		return
	var power := maxf(charge, 0.0)
	var p := _start_point()
	var v := _way() * lerpf(SLOWEST, FASTEST, power)
	var cam := hero.camera_rig.camera
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var t := (i + 1) * 0.055
		var q := p + v * t + Vector3.DOWN * 0.5 * G * t * t
		if q.y < 0.2:
			break
		var r := 0.13 * (1.0 - i / 40.0) * clampf(q.distance_to(cam.global_position) / 6.0, 0.0, 1.0)
		var x := cam.global_basis.x * r
		var y := cam.global_basis.y * r
		var c := Color(1.0, lerpf(0.92, 0.5, power), lerpf(0.75, 0.2, power), 0.95 * (1.0 - i / 28.0))
		for corner: Vector3 in [-x - y, x - y, x + y, -x - y, x + y, -x + y]:
			im.surface_set_color(c)
			im.surface_add_vertex(q + corner)
	im.surface_end()
