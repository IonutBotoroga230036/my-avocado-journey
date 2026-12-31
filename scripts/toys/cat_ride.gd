class_name CatRide
extends Toy
## He sits on the cat's head and dangles a ball of yarn in front of its nose. You don't steer the
## cat. You steer the string, and the cat wants it.
##
## The keys swing the string to wherever they point, and the cat runs after it. A click flicks it
## to the crosshair, and the cat jumps: onto a table, a counter, a crow.

signal jumped
signal landed
signal calm  ## it has stopped running around

enum State { RUN, CROUCH, JUMP, LAND, SPOOK }

const FAST := 18.0
const SHORT := 3.3  ## how far in front of its nose the string hangs when nobody touches the keys
const LONG := 8.5  ## and when they are pressed all the way
const FLICK := 27.0  ## as far as he can throw it
const FALL := 30.0
const LEAP_FALL := 62.0  ## in a jump everything is quicker, that feels more like a cat
const SEAT := Vector3(0.0, 1.0, -1.30)  ## on its head
const BUMP := 1.7

var cat: CharacterBody3D
var rig: CatRig
var state := State.RUN
var lure := Vector3.ZERO  ## where the yarn is right now
var prey: Node3D  ## something that flies. He aims a bit in front of it.
var prey_speed := Vector3.ZERO
var speed := 0.0
var rod := "bow"  ## what the string is tied to. "spoon" when he has nothing better
var sharp := 9.0  ## how well he has to aim at something that flies, in degrees

var _spook := 0.0  ## seconds of not listening to anybody
var _spook_way := 0.0
var _swing := Vector3.ZERO
var _t := 0.0
var _goal := Vector3.ZERO  ## of the jump that is going on
var _goal_time := 0.5
var _at_prey := false
var _yarn: Node3D
var _twine: MeshInstance3D
var _ring: MeshInstance3D  ## where it would land
var _bell := 0.0
var _stare := 0.0
var _far := 7.0
var _high := 2.3
var _hop_wait := 0.0
var _was_at := Vector3.ZERO  ## half a second ago
var _since := 0.0
var _around := 0.0  ## seconds that it still walks around something
var _side := 1.0


func _begin() -> void:
	cat = CharacterBody3D.new()
	cat.collision_layer = 0b1000
	cat.collision_mask = 0b11
	cat.floor_snap_length = 0.6
	cat.floor_max_angle = deg_to_rad(50.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 1.15
	capsule.height = 3.5
	shape.shape = capsule
	shape.position.y = 1.85
	cat.add_child(shape)
	rig = CatRig.new()
	cat.add_child(rig)
	add_child(cat)
	var fur := CatRig.MATERIAL.duplicate() as ShaderMaterial
	fur.set_shader_parameter("see_through", 0.0)  # nobody wants to look through his own horse
	for p in rig._parts:
		if p.material_override == CatRig.MATERIAL:
			p.material_override = fur
	_yarn = Node3D.new()
	_yarn.top_level = true
	var ball := MeshInstance3D.new()
	ball.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/yarn.vox"), 0.048)
	ball.material_override = VoxelBody.MATERIAL
	_yarn.add_child(ball)
	add_child(_yarn)
	_twine = MeshInstance3D.new()
	_twine.mesh = ImmediateMesh.new()
	_twine.top_level = true
	_twine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_twine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_twine.material_override = Bow.twine_material()
	add_child(_twine)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.2
	torus.outer_radius = 1.45
	torus.rings = 32
	torus.ring_segments = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.62, 0.2)
	torus.material = glow
	_ring.mesh = torus
	_ring.top_level = true
	_ring.visible = false
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_far = hero.camera_rig.distance
	_high = hero.camera_rig.height
	hero.camera_rig.distance = 13.0
	hero.camera_rig.height = 1.4
	hero.collision_layer = 0
	hero.collision_mask = 0
	if rod == "spoon":
		hero.model.take_spoon()
		hero.model.spoon_in_hand = true
	else:
		hero.model.has_bow = true
		hero.model.bow_in_hand = true


## Puts the cat here, with him on top.
func mount(at: Vector3, yaw: float) -> void:
	cat.global_position = at
	cat.rotation.y = yaw
	cat.velocity = Vector3.ZERO
	cat.reset_physics_interpolation()
	lure = nose() + forward() * SHORT
	_sit()
	hero.reset_physics_interpolation()


func take_away() -> void:
	hero.camera_rig.distance = _far
	hero.camera_rig.height = _high
	hero.collision_layer = 0b100
	hero.collision_mask = Avocado.MASK
	hero.model.rotation = Vector3(0, hero._facing, 0)
	hero.model.spoon_in_hand = false
	hero.model.pose.point[0] = Vector3.ZERO
	hero.model.pose.point[1] = Vector3.ZERO
	super()


func forward() -> Vector3:
	return -cat.global_basis.z


func nose() -> Vector3:
	return cat.global_position + forward() * 3.2 + Vector3.UP * 2.8


func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	if state == State.RUN and (Input.is_action_just_pressed("use") or Input.is_action_just_pressed("jump")):
		_flick()
	return true


func moves_him(delta: float, wish: Vector3) -> bool:
	_t += delta
	_hop_wait -= delta
	if cat.global_position.y < -3.0:  # should never happen
		cat.global_position.y = 2.0
		cat.velocity = Vector3.ZERO
	match state:
		State.RUN: _run(delta, wish)
		State.CROUCH: _crouch(delta)
		State.JUMP: _fly(delta)
		State.LAND: _settle(delta)
		State.SPOOK: _run_around(delta)
	_swing_lure(delta, wish)
	rig.speed = Vector2(cat.velocity.x, cat.velocity.z).length() if cat.is_on_floor() else 0.0
	rig.step(delta)
	_sit()
	Stats.add("ridden", rig.speed * delta / HeroModel.HEIGHT)
	_bell -= rig.speed * delta
	if _bell < 0.0:
		_bell = 5.0
		Sfx.play_at("bell", cat.global_position + Vector3.UP * 2, 0.3)
		Sfx.play_at("land", cat.global_position, 0.18, 0.7)
	return true


func _sit() -> void:
	var seat := rig.head.global_transform * SEAT
	hero.velocity = cat.velocity
	hero.global_position = seat
	var turn := rig.head.global_basis.orthonormalized() * Basis(Vector3.RIGHT, -0.12)
	hero._facing = turn.get_euler().y
	hero.model.global_basis = turn
	hero.model.move(0.0, true)
	if rod == "spoon":
		hero.model.point_spoon(Vector3(0.10, 0.62, -0.80))
		hero.model.pose.point[0] = Vector3(-0.10, 0.35, -0.9)
		hero.model.pose.point[1] = Vector3(0.10, 0.35, -0.9)
	else:
		hero.model._shot = 0.3


## Where the string begins.
func _tip() -> Vector3:
	if rod == "spoon":
		return hero.model._spoon_held.global_transform * Vector3(0, 1.30, 0)
	return hero.bow.string_from(hero.model._bow_held.global_position + Vector3.UP * 0.35)


# --- the string ---------------------------------------------------------------------------

func _swing_lure(delta: float, wish: Vector3) -> void:
	var rest: Vector3
	match state:
		State.CROUCH, State.JUMP:
			rest = _goal + Vector3.UP * 0.8
		_:
			var way := wish.normalized() if wish.length() > 0.1 else forward()
			var head := cat.global_position + forward() * 1.8
			rest = head + way * lerpf(SHORT, LONG, clampf(wish.length(), 0.0, 1.0)) + Vector3.UP * (4.4 + sin(_t * 3.1) * 0.3)
	var pull := 120.0 if state in [State.CROUCH, State.JUMP] else 46.0
	_swing += ((rest - lure) * pull - _swing * 9.0) * delta
	lure += _swing * delta
	_yarn.global_position = lure
	_yarn.rotation += Vector3(_swing.z, 0, -_swing.x) * delta * 0.5


## Where the crosshair points, and what the cat would land on there.
func _aim() -> Dictionary:
	var eye := hero.camera_rig.camera
	var from := eye.global_position
	var look := -eye.global_basis.z
	if is_instance_valid(prey) and prey.visible:
		var to := prey.global_position - from
		var gap := cat.global_position.distance_to(prey.global_position)
		if gap < FLICK + 4.0 and look.angle_to(to) < deg_to_rad(sharp):
			var soon := prey.global_position + prey_speed * clampf(gap / 34.0, 0.15, 0.6)
			return {"at": soon, "prey": true}
	var space := cat.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(hero.camera_rig.look_from(4.0), from + look * 70.0, 0b11, [cat.get_rid(), hero.get_rid()])
	var hit := space.intersect_ray(ray)
	var at: Vector3 = hit.position if hit else from + look * 40.0
	var flat := at - cat.global_position
	if flat.length() > FLICK:
		at = cat.global_position + flat.normalized() * FLICK
	# The nearest flat place to stand on, a bit further in.
	var into := Vector3(look.x, 0, look.z).normalized()
	for deep: float in [1.4, 0.4]:
		var top := at + into * deep
		var down := PhysicsRayQueryParameters3D.create(top + Vector3.UP * 7.0, top + Vector3.DOWN * 0.6, 0b11, [cat.get_rid(), hero.get_rid()])
		down.hit_from_inside = true
		var stand := space.intersect_ray(down)
		if stand and (stand.normal as Vector3).y > 0.65:
			return {"at": stand.position, "prey": false}
	var under := PhysicsRayQueryParameters3D.create(at - into * 1.6, at - into * 1.6 + Vector3.DOWN * 40.0, 0b11, [cat.get_rid(), hero.get_rid()])
	var ground := space.intersect_ray(under)
	return {"at": ground.position if ground else Vector3(at.x, 0.0, at.z), "prey": false}


func _flick() -> void:
	var aim := _aim()
	_goal = aim.at
	_at_prey = aim.prey
	state = State.CROUCH
	_t = 0.0
	Sfx.play("twang", 0.6, 1.3)
	Sfx.play_at("chirp", cat.global_position + Vector3.UP * 3, 0.6, 1.1)


# --- the cat ------------------------------------------------------------------------------

func _run(delta: float, wish: Vector3) -> void:
	var to := lure - cat.global_position
	to.y = 0.0
	var gap := to.length()
	var going := wish.length() > 0.1
	if _gets_nowhere(delta, going):
		to = to.rotated(Vector3.UP, 1.1 * _side)
	var want := clampf((gap - 3.6) * 4.0, 0.0, FAST) if going else 0.0
	_turn(to, lerpf(8.0, 3.6, clampf(speed / FAST, 0.0, 1.0)) if going or gap > 1.5 else 0.0, delta)
	var straight := clampf(forward().dot(to.normalized()), 0.15, 1.0)
	speed = lerpf(speed, want * straight, 1.0 - exp(-(4.5 if want > speed else 6.0) * delta))
	cat.velocity.x = forward().x * speed
	cat.velocity.z = forward().z * speed
	cat.velocity.y = -2.0 if cat.is_on_floor() and cat.velocity.y <= 0.0 else cat.velocity.y - FALL * delta
	cat.move_and_slide()
	_kick_things()
	if cat.is_on_wall() and cat.is_on_floor() and speed > 3.0 and _hop_wait <= 0.0:
		_hop_over()
	# Nothing to do: it stares at the string, and tries a paw.
	_stare = _stare + delta if not going and speed < 1.0 else 0.0
	rig.look_at_point = lure
	rig.pupils = 1.0
	rig.head_drop = 0.0
	rig.height = CatRig.STAND if cat.is_on_floor() else CatRig.STAND * 0.9
	rig.leap = 0.0 if cat.is_on_floor() else 0.8
	rig.pitch = 0.0 if cat.is_on_floor() else clampf(cat.velocity.y * 0.025, -0.4, 0.4)
	rig.tail_lift = 0.55 + 0.3 * clampf(speed / FAST, 0.0, 1.0)
	rig.tail_speed = 2.0 + speed * 0.12
	rig.ears_back = clampf(speed / FAST, 0.0, 1.0) * 0.5
	if _stare > 1.6:
		rig.swipe_side = 1.0 if fmod(_stare, 3.0) < 1.6 else -1.0
		rig.swipe = clampf(fmod(_stare - 1.6, 1.4) / 0.7, 0.0, 1.0)
		if rig.swipe > 0.55 and rig.swipe < 0.6:
			_swing += forward() * 7.0 + Vector3.UP * 3.0
	else:
		rig.swipe = -1.0


func _turn(way: Vector3, rate: float, delta: float) -> void:
	if way.length() < 0.1:
		return
	var want := atan2(-way.x, -way.z)
	rig.bend = clampf(angle_difference(cat.rotation.y, want), -0.8, 0.8) * clampf(speed / 4.0, 0.2, 1.0)
	cat.rotation.y = rotate_toward(cat.rotation.y, want, rate * delta)


## It wants to go on, and there is something in its way that it can't jump over. So it walks around it.
func _gets_nowhere(delta: float, going: bool) -> bool:
	_around -= delta
	_since += delta
	if _since > 0.5:
		_since = 0.0
		var moved := Vector2(cat.global_position.x - _was_at.x, cat.global_position.z - _was_at.z).length()
		_was_at = cat.global_position
		if going and moved < 1.2 and _around <= 0.0 and cat.is_on_wall():
			var space := cat.get_world_3d().direct_space_state
			var from := cat.global_position + Vector3.UP * 1.6
			var room := [0.0, 0.0]
			for i in 2:
				var way := forward().rotated(Vector3.UP, 1.1 * [1.0, -1.0][i])
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 9.0, 0b11, [cat.get_rid()]))
				room[i] = from.distance_to(hit.position) if hit else 9.0 + randf()
			_side = 1.0 if room[0] > room[1] else -1.0
			_around = 0.6
	return _around > 0.0 and going


## Whatever is lower than its chest is not in the way.
func _hop_over() -> void:
	var space := cat.get_world_3d().direct_space_state
	var high := 0.0
	for side: float in [-0.95, 0.0, 0.95]:
		for ahead: float in [1.5, 2.3]:
			var over := cat.global_position + forward() * ahead + cat.global_basis.x * side
			var ray := PhysicsRayQueryParameters3D.create(over + Vector3.UP * 6.0, over + Vector3.UP * 0.3, 0b11, [cat.get_rid()])
			ray.hit_from_inside = true
			var hit := space.intersect_ray(ray)
			if hit:
				high = maxf(high, (hit.position as Vector3).y - cat.global_position.y)
	if high < 0.3 or high > 5.6:
		return
	_hop_wait = 0.5
	cat.velocity.y = sqrt(2.0 * FALL * (high + 1.2))
	cat.global_position.y += 0.1


func _crouch(delta: float) -> void:
	speed = lerpf(speed, 0.0, 1.0 - exp(-12.0 * delta))
	cat.velocity = Vector3(forward().x * speed, cat.velocity.y - FALL * delta, forward().z * speed)
	cat.move_and_slide()
	_turn(_goal - cat.global_position, 13.0, delta)
	rig.height = 1.2
	rig.head_drop = 0.35
	rig.wiggle = 1.0
	rig.look_at_point = _goal
	rig.tail_lift = 0.15
	if _t > (0.10 if _at_prey else 0.22):
		_leap()


func _leap() -> void:
	state = State.JUMP
	_t = 0.0
	rig.wiggle = 0.0
	rig.swipe = -1.0
	var to := _goal - cat.global_position
	if _at_prey:
		if is_instance_valid(prey):
			to = prey.global_position + prey_speed * 0.25 - cat.global_position - Vector3.UP * 2.0
		_goal_time = clampf(to.length() / 36.0, 0.22, 0.75)
	else:
		_goal_time = maxf(to.length() / 27.0, sqrt(2.0 * maxf(to.y, 0.0) / LEAP_FALL) * 1.35)
		_goal_time = clampf(_goal_time, 0.36, 1.1)
	cat.velocity = to / _goal_time + Vector3.UP * 0.5 * LEAP_FALL * _goal_time
	cat.collision_mask = 0b1  # up past the edge first
	speed = Vector2(cat.velocity.x, cat.velocity.z).length()
	Sfx.play_at("whoosh", cat.global_position, 0.8, 1.1)
	Stats.add("leaps")
	jumped.emit()


func _fly(delta: float) -> void:
	cat.velocity.y -= LEAP_FALL * delta
	cat.velocity.y = maxf(cat.velocity.y, -46.0)
	if cat.collision_mask == 0b1 and cat.velocity.y < 0.0:
		cat.collision_mask = 0b11
	cat.move_and_slide()
	var k := clampf(_t / _goal_time, 0.0, 1.0)
	rig.leap = 1.0 if k < 0.8 else 0.3
	rig.pitch = clampf(cat.velocity.y * 0.016, -0.5, 0.6)
	rig.ears_back = 1.0
	rig.jaw = 0.6
	rig.look_at_point = Vector3.INF
	rig.head_drop = 0.0
	rig.height = CatRig.STAND
	_bash(nose(), BUMP)
	if cat.is_on_floor() and _t > 0.12:
		state = State.LAND
		_t = 0.0
		speed = minf(speed, 5.0)  # it lands where it wanted to land
		cat.collision_mask = 0b11
		var paws := cat.global_position + forward() * 1.4
		Debris.puff(paws, Color("d8cfc0"), 10, 0.12, 4.0)
		Sfx.play_at("slam", paws, 0.6, 1.3)
		hero.get_tree().call_group("camera_shaker", "shake", 0.3)
		VoxelBody.blast(hero.get_tree(), paws + Vector3.DOWN * 0.1, 1.0, Vector3.UP * 4.0, false, 8.0)
		landed.emit()


func _settle(delta: float) -> void:
	speed = lerpf(speed, 1.0, 1.0 - exp(-10.0 * delta))
	cat.velocity = Vector3(forward().x * speed, -2.0, forward().z * speed)
	cat.move_and_slide()
	rig.leap = 0.0
	rig.jaw = 0.0
	rig.pitch = 0.0
	rig.height = lerpf(1.3, CatRig.STAND, clampf(_t / 0.2, 0.0, 1.0))
	if _t > 0.16:
		state = State.RUN
		_t = 0.0


## Water. Or a crow. It has to run in circles now, and nobody can do anything about it.
func spook(away: Vector3, seconds := 1.5) -> void:
	state = State.SPOOK
	_t = 0.0
	_spook = seconds
	_spook_way = atan2(-away.x, -away.z)
	cat.collision_mask = 0b11
	cat.velocity.y = 9.0
	rig.wiggle = 0.0
	rig.swipe = -1.0
	rig.leap = 0.0


## The other way: straight to a dry place.
func jump_to(at: Vector3) -> void:
	_goal = at
	_at_prey = false
	state = State.CROUCH
	_t = 1.0


func _run_around(delta: float) -> void:
	_spook -= delta
	_spook_way += delta * 4.4
	var way := Vector3(-sin(_spook_way), 0, -cos(_spook_way))
	_turn(way, 9.0, delta)
	speed = lerpf(speed, FAST * 0.95, 1.0 - exp(-6.0 * delta))
	cat.velocity.x = forward().x * speed
	cat.velocity.z = forward().z * speed
	cat.velocity.y = -2.0 if cat.is_on_floor() and cat.velocity.y <= 0.0 else cat.velocity.y - FALL * delta
	cat.move_and_slide()
	rig.tail_puff = 1.0
	rig.tail_lift = 1.0
	rig.ears_back = 1.0
	rig.jaw = 0.8
	rig.height = CatRig.STAND * 0.9
	if _spook <= 0.0:
		rig.jaw = 0.0
		rig.tail_puff = 0.0
		state = State.RUN
		_t = 0.0
		calm.emit()


## Loose things fly when a cat comes through.
func _bash(at: Vector3, r: float) -> void:
	var way := cat.velocity.normalized()
	for b in VoxelBody.loose_ones().duplicate():
		if is_instance_valid(b) and not b.freeze and b.near(at, r):
			b.sleeping = false
			b.apply_central_impulse((way * 9.0 + Vector3.UP * 4.0) * minf(b.mass, 12.0) * 0.35)
			if cat.velocity.length() > 20.0:
				b.carve(at, 1.1, way * 7.0, 24)
				Sfx.play_at(b.kind, at, 0.7)


func _kick_things() -> void:
	for i in cat.get_slide_collision_count():
		var hit := cat.get_slide_collision(i)
		var b := hit.get_collider() as VoxelBody
		if b and b.anchor == VoxelBody.Anchor.LOOSE and not b.freeze and hit.get_normal().y < 0.6:
			b.sleeping = false
			b.apply_impulse(-hit.get_normal() * minf(b.mass, 30.0) * (0.12 + speed * 0.05) + Vector3.UP * speed * 0.06 * minf(b.mass, 20.0), hit.get_position() - b.global_position)


func _process(_delta: float) -> void:
	if hero == null or cat == null:
		return
	var im: ImmediateMesh = _twine.mesh
	im.clear_surfaces()
	var hand := _tip()
	var end := _yarn.get_global_transform_interpolated().origin
	Bow.draw_twine(im, hand, end + Vector3.UP * 0.4, 0.03 * hand.distance_to(end), hero.camera_rig.camera, 0.05)
	var aim := _aim() if state == State.RUN and hero.controllable else {}
	_ring.visible = not aim.is_empty()
	if aim:
		_ring.global_position = (aim.at as Vector3) + Vector3.UP * 0.1
		_ring.scale = Vector3.ONE * (1.35 if aim.prey else 1.0)
		if aim.prey:
			_ring.look_at(hero.camera_rig.camera.global_position)
			_ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		else:
			_ring.rotation = Vector3.ZERO
