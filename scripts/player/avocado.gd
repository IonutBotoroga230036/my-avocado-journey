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
signal climbed
signal dashed
signal jumped
signal browned  ## game over
signal equipped(tool: Tool)

enum Tool { SEED, BOW }

@export_group("With the seed")
@export var push_limit := 5.0  ## heavier things hardly move when he walks into them
@export var heavy_speed := 6.4
@export var heavy_jump := 9.2
@export var tiptoe_speed := 3.3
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
@export_group("Climbing")
@export var arm_reach := 2.0  ## how high above his feet he can grab an edge
@export var climb_time := 0.3
@export_group("Butter and ice")
@export var slide := 30.0  ## how hard a slope of butter pulls him down
@export var ice_slide := 17.0  ## the same for ice
@export var ice_grip := 1.35  ## on the ground it is 11
@export_group("Throw")
@export var slowest_throw := 17.0
@export var fastest_throw := 35.0
@export var charge_time := 0.75
@export_group("Freshness")
@export var browning := 0.22  ## lost every second, just from being cut open
const STAIRS := 0b100000  ## the layer of steps that only exist for him
const MASK := 0b11 | STAIRS  ## what stops him: the room, things and those steps
const OVERRIPE_BROWNING := 0.10  ## not more than this when nothing can bring it back
@export var bite_every := 13.0  ## one missing chunk per this much freshness
@export var lime_power := 26.0

## What he has learned so far. Chapter 1 hands these out one by one.
var can := {"dash": true, "throw": true, "slam": true, "call": true, "bow": true, "climb": true, "double": true, "tiptoe": false}
var bow: Bow
var tool := Tool.SEED  ## what he holds. One at a time.
var seed_body: Seed
var camera_rig: CameraRig
var model: HeroModel
var freshness := 100.0
var best_freshness := 100.0  ## he gets older: every part of the game takes a bit off the top
var has_seed := true
var controllable := false
var charge := 0.0
var charging := false
var call_progress := 0.0
var aim := Vector3.ZERO
var tiptoe := false  ## no sound at all, but slow
var pretend := false  ## somebody is looking: he is just an avocado now
var toy: Toy  ## what this chapter gave him, see scripts/toys/toy.gd
# What a toy changes about the way he moves.
var fast := 1.0  ## how fast he walks, 1 is normal
var icy := false  ## wherever he walks, it is ice
var fall_limit := 40.0  ## he never falls faster than this
var arms_up := false  ## he holds on to something above him
var rungs: Array[Node3D] = []  ## tacks in a wall that he can climb like a ladder, see pocket_magnet.gd

var _dash_left := 0.0
var _dash_wait := 0.0
var _dash_dir := Vector3.ZERO
var _dash_go := 18.0  ## how fast this one is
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
var _climb := 0.0  ## seconds left of pulling himself up
var _climb_whole := 0.3
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _no_climb := 0.0
var _drawing := 0.0  ## seconds until the new tool is ready
var _reach_for := Vector3.ZERO  ## keeps trying to grab an edge in this direction...
var _reach_time := 0.0  ## ...for this long
var _under := ""  ## what he stands on: "", "jelly", "butter", "soft", "crisps"
var _squeak := 0.0
var _slip := 0.0  ## 1 = arms flailing on butter
var _arc: MeshInstance3D


func _ready() -> void:
	collision_layer = 0b100
	collision_mask = MASK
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
	bow = Bow.new()
	bow.hero = self
	add_child(bow)
	_make_arc()


func facing() -> Vector3:
	return _look_dir()


func place(at: Vector3, yaw: float) -> void:
	global_position = at
	_facing = yaw
	model.rotation.y = yaw
	velocity = Vector3.ZERO
	_climb = 0.0
	bow.let_go(false)
	reset_physics_interpolation()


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
	Stats.add("lost")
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
	Stats.add("throws")
	thrown.emit()


func _throw_from() -> Vector3:
	if camera_rig and camera_rig.is_inside():
		return camera_rig.camera.global_transform * Vector3(0.22, -0.16, -0.20)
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
	_climb = 0.0
	bow.let_go(false)
	_slam = 0
	_dash_left = 0.0
	from.y = 0
	from = from.normalized() if from.length() > 0.01 else -_look_dir()
	velocity = -from * knock + Vector3.UP * 6.5
	model.set_mood(HeroModel.Mood.HURT, 0.7)
	model.flash()
	model.squash(0.4)
	Sfx.play("hurt")
	Stats.add("hurt")
	get_tree().call_group("camera_shaker", "shake", 0.55)
	if has_seed:
		# The seed flies up and to the side: close enough to grab, if you are quick.
		lose_seed((-from).rotated(Vector3.UP, randf_range(-1.1, 1.1)) * randf_range(5.0, 7.5) + Vector3.UP * 8.5)
		Sfx.play("lose_seed")
	_change_freshness(-cost, from)
	return true


func heal(amount: float) -> void:
	if Game.overripe:
		return
	_change_freshness(amount, Vector3.ZERO)
	Sfx.play("heal")
	Stats.add("limes")
	Debris.puff(global_position + Vector3.UP, Color("a8d850"), 14, 0.08, 3.0, Vector3.UP * 3)
	model.squash(-0.2)
	healed.emit()


func _change_freshness(by: float, from: Vector3) -> void:
	freshness = clampf(freshness + by, 0.0, best_freshness)
	var bites := clampi(floori((best_freshness - freshness) / bite_every), 0, HeroModel.BITES.size())
	if by < -1.0 and model.bites_taken() < bites:
		for i in bites - model.bites_taken():
			model.bite(from)
	elif by > 0.0 and model.bites_taken() > bites:
		model.heal(model.bites_taken() - bites)
	model.set_brown(clampf((85.0 - freshness) / 85.0, 0.0, 1.0) * 0.85)
	freshness_changed.emit(freshness)
	if freshness <= 0.0 and not _gone:
		_gone = true
		Stats.add("browned")
		controllable = false
		model.set_mood(HeroModel.Mood.HURT, 99.0)
		browned.emit()


## Not quite gone yet.
func revive(amount: float) -> void:
	_gone = false
	_stun = 0.0
	_safe = 1.5
	freshness = 0.0
	_change_freshness(amount, Vector3.ZERO)
	model.rotation = Vector3.ZERO
	model.set_mood(HeroModel.Mood.HAPPY)


## Sets it without taking a bite out of him.
func start_with(amount: float) -> void:
	freshness = minf(amount, best_freshness)
	_change_freshness(0.0, Vector3.ZERO)


## After a zip: hop, and grab whatever edge is there.
func hop_up(dir: Vector3) -> void:
	velocity = Vector3(velocity.x * 0.5, 9.5, velocity.z * 0.5)
	_reach_for = dir
	_reach_time = 0.6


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
	_no_climb -= delta
	_drawing -= delta
	_reach_time -= delta
	_squeak -= delta
	tiptoe = can.tiptoe and controllable and on_floor and Input.is_action_pressed("slam")
	if on_floor:
		_jumps = 0
	if _climb > 0.0:
		_keep_climbing(delta)
		_after_move(delta, Vector3.ZERO, Vector3.ZERO)
		_look_after_seed(delta)
		return
	bow.step(delta)
	var wish := Vector3.ZERO
	if controllable and _stun <= 0.0:
		var stick := Input.get_vector("left", "right", "forward", "back")
		wish = Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, camera_rig.yaw)
		_read_buttons(delta, wish, on_floor)
		_change_freshness(-(minf(browning, OVERRIPE_BROWNING) if Game.overripe else browning) * delta, Vector3.ZERO)
	if toy and toy.moves_him(delta, wish):
		_look_after_seed(delta)
		_was_on_floor = is_on_floor()
		return
	if _reach_time > 0.0 and wish == Vector3.ZERO:
		wish = _reach_for * 0.7

	var top := (heavy_speed if has_seed else light_speed) * fast
	if charging:
		top *= 0.55
	if tiptoe:
		top = tiptoe_speed
	var grip := 11.0 if on_floor else 4.5
	var on_butter := on_floor and _under == "butter"
	var on_ice := on_floor and (_under == "ice" or icy)
	floor_stop_on_slope = not (on_butter or on_ice)
	if on_butter:
		grip = 0.5
		top *= 1.9
	elif on_ice:
		top *= 1.1
		grip = ice_grip if not icy or velocity.length() < top else 0.3  # nothing slows him down
	if _stun > 0.0:
		grip = 1.2
	var flat := Vector3(velocity.x, 0, velocity.z)
	if bow.is_hanging():
		flat = (flat + wish * 8.0 * delta).limit_length(maxf(9.5, flat.length() - 6.0 * delta))  # swing
	else:
		flat = flat.lerp(wish * top, 1.0 - exp(-grip * delta))
	if _dash_left > 0.0:
		_dash_left -= delta
		flat = _dash_dir * _dash_go
		if _dash_left <= 0.0 and not icy:
			flat *= 0.45
	if on_butter:  # it is always downhill, and there is nothing to hold on to
		var down := get_floor_normal()
		flat += Vector3(down.x, 0, down.z) * slide * delta
	elif on_ice:
		var down := get_floor_normal()
		flat += Vector3(down.x, 0, down.z) * ice_slide * delta
	_slip = move_toward(_slip, 1.0 if on_butter and flat.length() > 4.0 or on_ice and flat.length() > 7.5 else 0.0, delta * 6.0)
	velocity.x = flat.x
	velocity.z = flat.z
	_fall_down(delta, on_floor)
	_fall = velocity.y
	move_and_slide()
	if on_floor and wish.length() > 0.3 and is_on_wall() and _slam == 0:
		_step_up(wish.normalized())
	_push_things(delta)
	_feel_the_floor()
	if can.climb and _no_climb <= 0.0 and not (icy and flat.length() > 7.0) and not is_on_floor() and velocity.y < 3.5 and wish.length() > 0.3 and _slam == 0 and not bow.is_hanging():
		try_climb(wish.normalized())
	elif _reach_time > 0.0 and not is_on_floor():
		try_climb(_reach_for)
	_after_move(delta, wish, flat)
	_look_after_seed(delta)
	_was_on_floor = is_on_floor()


func _unhandled_input(event: InputEvent) -> void:
	if controllable and toy and event.is_action_pressed("swap"):
		toy.swap()
		return
	if not (controllable and can.bow):
		return
	if event.is_action_pressed("swap"):
		equip(Tool.BOW if tool == Tool.SEED else Tool.SEED)
	elif event.is_action_pressed("tool_seed"):
		equip(Tool.SEED)
	elif event.is_action_pressed("tool_bow"):
		equip(Tool.BOW)
	elif event is InputEventMouseButton and event.is_pressed() and _drawing <= 0.0:
		if (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			equip(Tool.BOW if tool == Tool.SEED else Tool.SEED)


func equip(what: Tool) -> void:
	if what == tool or (what == Tool.BOW and not can.bow):
		return
	tool = what
	_drawing = 0.2
	charging = false
	charge = 0.0
	model.charge = 0.0
	bow.let_go()
	model.bow_in_hand = tool == Tool.BOW
	model.squash(-0.1)
	Sfx.play("stick", 0.5, 1.5 if tool == Tool.BOW else 1.2)
	equipped.emit(tool)


func _read_buttons(delta: float, wish: Vector3, on_floor: bool) -> void:
	if toy and toy.buttons(delta, wish, on_floor):
		return
	if Input.is_action_just_pressed("jump"):
		_jump_wish = 0.12
	if _jump_wish > 0.0 and bow.is_hanging():
		# Jumping off the string keeps the swing and adds a hop.
		bow.let_go()
		velocity = velocity * 0.95 + Vector3.UP * 5.0
		_jump_wish = 0.0
		_jumps = 1
		_no_climb = 0.15
		Sfx.play("jump", 0.7)
	elif _jump_wish > 0.0 and _slam == 0:
		if _coyote > 0.0:
			velocity.y = heavy_jump if has_seed else light_jump
			_coyote = 0.0
			_jump_wish = 0.0
			_jumps = 1
			Stats.add("jumps")
			jumped.emit()
			model.squash(-0.3)
			Sfx.play("jump", 0.7, 0.85 if has_seed else 1.1)
		elif not has_seed and _jumps < 2 and can.double:
			velocity.y = second_jump
			Stats.add("jumps")
			_jump_wish = 0.0
			_jumps = 2
			model.squash(-0.35)
			Sfx.play("jump2", 0.7)
			Debris.puff(global_position, Color("f0ead8"), 6, 0.07, 2.0)
	if Input.is_action_just_released("jump") and velocity.y > 3.0 and _slam == 0:
		velocity.y *= 0.5

	if tool == Tool.BOW and _drawing <= 0.0:
		if not bow.is_busy() and _slam == 0:
			if Input.is_action_just_pressed("use"):
				bow.fire(false)
			elif Input.is_action_just_pressed("alt"):
				bow.fire(true)
		elif bow.is_busy() and bow.state != Bow.State.FLYING and not Input.is_action_pressed("alt" if bow.pulling else "use"):
			bow.let_go()

	if can.dash and Input.is_action_just_pressed("dash") and _dash_wait <= 0.0 and _slam == 0:
		bow.let_go()
		_dash_dir = wish.normalized() if wish.length() > 0.2 else _look_dir()
		_dash_left = dash_time
		_dash_wait = dash_wait
		_dash_go = maxf(dash_speed, minf(velocity.length() + 7.0, 34.0)) if icy else dash_speed
		_safe = maxf(_safe, dash_time + 0.1)
		velocity.y = maxf(velocity.y, 1.5)
		model.squash(0.22)
		Stats.add("dashes")
		dashed.emit()
		Sfx.play("dash")
		Debris.puff(global_position + Vector3.UP * 0.3, Color("efe9dc"), 8, 0.08, 1.6, -_dash_dir * 3)

	var wants_slam := Input.is_action_just_pressed("slam") or (tool == Tool.SEED and _drawing <= 0.0 and Input.is_action_just_pressed("alt"))
	if can.slam and wants_slam and has_seed and _slam == 0:
		equip(Tool.SEED)
		bow.let_go()
		_slam = 1
		_slam_time = 0.0
		charging = false
		charge = 0.0
		model.charge = 0.0
		velocity.y = 8.6 if on_floor else maxf(velocity.y, 3.5)
		Sfx.play("jump", 0.6, 1.3)

	if has_seed and _slam == 0 and can.throw and tool == Tool.SEED and _drawing <= 0.0:
		if Input.is_action_just_pressed("use"):
			charging = true
			charge = 0.0
		if charging:
			charge = minf(charge + delta / charge_time, 1.0)
			model.charge = maxf(charge, 0.01)
			aim = camera_rig.aim_point([get_rid(), seed_body.get_rid()])
			if toy:
				aim = toy.better_aim(aim)
			if not Input.is_action_pressed("use"):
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
	velocity.y = maxf(velocity.y, -fall_limit)


func _land_slam() -> void:
	_slam = 0
	_safe = maxf(_safe, 0.25)
	velocity = Vector3.UP * 5.0
	Stats.add("slams")
	_feel_the_floor()
	if _under in ["jelly", "mattress"]:  # nothing breaks, everything bounces
		velocity = Vector3.UP * 21.0
		_boing(1.6)
		slammed.emit()
		return
	model.squash(0.45)
	model.set_mood(HeroModel.Mood.EFFORT, 0.3)
	Sfx.play_at("slam", global_position)
	get_tree().call_group("camera_shaker", "shake", 0.6)
	VoxelBody.blast(get_tree(), global_position + Vector3.DOWN * 0.1, slam_radius, Vector3.UP * 6.0, true, 6.0)
	Debris.puff(global_position + Vector3.UP * 0.2, Color("d8cfc0"), 16, 0.1, 5.0)
	slammed.emit()


## Rugs, towels, slippers: nobody hears him there.
func is_on_something_soft() -> bool:
	return _under in ["soft", "mattress"] or (seed_body.level != null and seed_body.level.is_soft(global_position))


## Butter and ice slide, jelly bounces.
func _feel_the_floor() -> void:
	if not is_on_floor():
		return
	_under = ""
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var b := hit.get_collider() as VoxelBody
		if b and hit.get_normal().y > 0.6 and b.surface != "":
			_under = b.surface
			b.stepped_on.emit()
			if _under == "squeak" and _squeak <= 0.0:
				_squeak = 0.8
				b.wobble(0.8)
				Sfx.play_at("squeak", b.global_position)
	if _under == "mattress" and _slam == 0 and _fall < -5.0:
		# A bed is a trampoline for as long as he keeps jumping. If not, it lets him down gently.
		var again := _fall < -8.0 and (_jump_wish > 0.0 or Input.is_action_pressed("jump"))
		velocity.y = minf(-_fall * 0.86, 17.5) if again else -_fall * 0.42
		_jumps = 1
		_jump_wish = 0.0
		_boing(0.7 if again else 0.55)
	if _under == "jelly" and _slam == 0:
		velocity.y = maxf(11.5, minf(-_fall * 0.95, 19.0))
		_jumps = 1
		_boing(1.0)


func _boing(strength: float) -> void:
	model.squash(-0.4)
	Sfx.play_at("boing", global_position, 0.7 * strength, 1.1 / strength)
	for i in get_slide_collision_count():
		var b := get_slide_collision(i).get_collider() as VoxelBody
		if b and b.surface == "jelly":
			b.wobble(strength)


## Walks over anything lower than his knees.
func _step_up(dir: Vector3) -> void:
	for ahead: float in [0.5, 0.72]:  # the second one for two small steps right behind each other
		var over := global_position + dir * ahead
		var stand := _top_at(over + Vector3.UP * 0.62, over + Vector3.UP * 0.04, dir)
		if stand != Vector3.INF:
			global_position.y = stand.y
			global_position += dir * 0.06
			return


## Grabs the edge in front of him if there is one within reach and room to stand on it.
func try_climb(dir: Vector3) -> bool:
	if dir.length() < 0.5 or not can.climb:
		return false
	var rung := _rung_above(dir)
	if rung != Vector3.INF:
		return climb_to(rung, dir)
	for ahead: float in [0.6, 0.85]:
		var over := global_position + dir * ahead
		var stand := _top_at(over + Vector3.UP * (arm_reach + 0.1), over + Vector3.UP * 0.35, dir)
		if stand != Vector3.INF:
			return climb_to(stand, dir)
	return false


## The highest tack his arms can reach.
func _rung_above(dir: Vector3) -> Vector3:
	var best := Vector3.INF
	for b in rungs:
		var stand := b.global_position + b.global_basis.z * 0.5 + Vector3.UP * 0.03
		var to := stand - global_position
		var flat := Vector3(to.x, 0, to.z)
		if to.y < 0.4 or to.y > arm_reach + 0.1 or flat.length() > 1.5 or (flat.length() > 0.5 and flat.normalized().dot(dir) < 0.1):
			continue
		if (best == Vector3.INF or stand.y > best.y) and _has_room(stand):
			best = stand
	return best


## The closest place to stand above a point on a wall. INF when there is none.
func ledge_above(at: Vector3, into: Vector3, up := 3.0) -> Vector3:
	for deep: float in [0.3, 0.6, 0.9]:
		var over := at + into * deep
		var stand := _top_at(over + Vector3.UP * up, over + Vector3.DOWN * 0.2, into)
		if stand != Vector3.INF:
			return stand
	return Vector3.INF


## Nothing in a straight line up from here.
func is_free_above(at: Vector3, up: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.DOWN * 0.3, at + Vector3.UP * up, collision_mask, [get_rid()])
	ray.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Looks down from one point to the other for something flat with enough room above it.
func _top_at(from: Vector3, to: Vector3, dir: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(from, to, collision_mask, [get_rid()])
	ray.hit_from_inside = true
	var top := space.intersect_ray(ray)
	if top.is_empty() or (top.normal as Vector3).y < 0.65:
		return Vector3.INF
	var b := top.collider as VoxelBody
	if b and b.anchor == VoxelBody.Anchor.LOOSE and b.mass < 1.5:
		return Vector3.INF  # too small to hold him
	var stand: Vector3 = top.position + dir * 0.12
	return stand + Vector3.UP * 0.03 if _has_room(stand) else Vector3.INF


## Nothing where his body and his head would be. Tacks do not count.
func _has_room(stand: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var head := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	head.shape = ball
	head.collision_mask = collision_mask
	head.exclude = [get_rid()]
	for r in rungs:
		head.exclude += [(r as CollisionObject3D).get_rid(), (r.get_parent() as CollisionObject3D).get_rid()]
	for up: float in [0.42, 1.25]:
		head.transform.origin = stand + Vector3.UP * up
		if not space.intersect_shape(head, 1).is_empty():
			return false
	return true


func climb_to(stand: Vector3, dir: Vector3) -> bool:
	if not can.climb:
		return false
	_climb_from = global_position
	_climb_to = stand
	_climb_whole = clampf(climb_time * _climb_from.distance_to(stand) / 2.0, climb_time, climb_time * 2.2)
	_climb = _climb_whole
	velocity = Vector3.ZERO
	_dash_left = 0.0
	_reach_time = 0.0
	_facing = atan2(-dir.x, -dir.z)
	Sfx.play_at("climb", global_position, 0.7, 0.85 if has_seed else 1.1)
	return true


func _keep_climbing(delta: float) -> void:
	_climb -= delta
	var k := clampf(1.0 - _climb / _climb_whole, 0.0, 1.0)
	# Up first, then over the edge.
	var p := _climb_from.lerp(_climb_to, smoothstep(0.45, 1.0, k))
	p.y = lerpf(_climb_from.y, _climb_to.y, smoothstep(0.0, 0.72, k))
	global_position = p
	if _climb <= 0.0:
		_climb = 0.0
		_no_climb = 0.12
		_coyote = 0.12
		_jumps = 0
		velocity = _look_dir() * 2.5
		model.squash(0.2)
		Stats.add("climbs")
		climbed.emit()


func _push_things(delta: float) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var other := hit.get_collider() as RigidBody3D
		if other and not other.freeze:
			if other is VoxelBody and (other as VoxelBody).surface == "squeak" and _squeak <= 0.0:
				_squeak = 0.8
				Sfx.play_at("squeak", other.global_position, 0.7)
			var push := -hit.get_normal()
			push.y = minf(push.y, 0.0) * 0.2
			var force := (44.0 if has_seed else 30.0) * (2.2 if _dash_left > 0.0 else 1.0)
			other.apply_impulse(push * force * delta * minf(other.mass, push_limit), hit.get_position() - other.global_position)


func _after_move(delta: float, wish: Vector3, flat: Vector3) -> void:
	if is_on_floor() and not _was_on_floor:
		if _fall < -6.0:
			model.squash(clampf(-_fall * 0.022, 0.1, 0.4))
			if is_on_something_soft():
				Sfx.play("land", 0.1, 0.6)
			else:
				Sfx.play("land", clampf(-_fall / 20.0, 0.2, 0.8))
			Debris.puff(global_position + Vector3.UP * 0.1, Color("e6dfd0"), 5, 0.06, 2.0)
	if camera_rig and camera_rig.is_inside() and _climb <= 0.0:
		_facing = camera_rig.yaw
	elif charging:
		var d := aim - global_position
		_facing = lerp_angle(_facing, atan2(-d.x, -d.z), 1.0 - exp(-22.0 * delta))
	elif wish.length() > 0.1:
		_facing = lerp_angle(_facing, atan2(-wish.x, -wish.z), 1.0 - exp(-14.0 * delta))
	model.rotation.y = _facing
	model.rotation.x = lerpf(model.rotation.x, (-0.28 if _dash_left > 0.0 else -0.012 * flat.length()) if not _gone else -1.45, 1.0 - exp(-12.0 * delta))
	model.slip = _slip
	model.disguised = pretend and is_on_floor() and wish.length() < 0.1 and flat.length() < 0.8
	model.loaded = bow.left >= 1.0
	model.pose.tuck = move_toward(model.pose.tuck, 1.0 if _slam > 0 else 0.0, delta * 9.0)
	model.hanging = bow.is_hanging() or _climb > 0.12 or arms_up
	model.move(flat.length(), is_on_floor() or _slam > 0 or _climb > 0.0)
	model.visible = true if _safe < 0.12 or _stun > 0.0 or _dash_left > -0.12 else fmod(_safe, 0.16) > 0.05
	if is_on_floor() and controllable:
		Stats.add("walked", flat.length() * delta / HeroModel.HEIGHT)
		Stats.best("highest", global_position.y / HeroModel.HEIGHT)
	if not has_seed and controllable:
		Stats.add("apart", delta)
	if is_on_floor() and ((flat.length() > 3.0 and not tiptoe) or (_under == "crisps" and flat.length() > 0.5)):
		_step -= flat.length() * delta
		if _step <= 0.0:
			_step = 2.1
			if _under == "crisps":
				_step = 1.0
				Sfx.play_at("crunch", global_position, 0.35 if tiptoe else 0.9)
				Debris.puff(global_position + Vector3.UP * 0.1, Color("f6ce60"), 3, 0.06, 1.5)
			elif not is_on_something_soft():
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
	if seed_body.can_be_caught() and not (toy and toy.fills_belly()):
		if gap < (1.6 if seed_body.is_coming() else 1.15):
			_catch_seed()
			return
		if gap < 3.0 and seed_body.since_thrown > 0.6 and seed_body.wants_home:
			seed_body.apply_central_force((middle - seed_body.global_position).normalized() * 34.0)
	if can.call and Input.is_action_pressed("call") and (seed_body.is_loose() or seed_body.is_frozen()) and seed_body.since_thrown > 0.4 and velocity.length() < 3.0 and not seed_body.is_coming():
		call_progress = minf(call_progress + delta / 0.8, 1.0)
		if call_progress >= 1.0:
			call_progress = 0.0
			seed_body.hop_to(self)
			Stats.add("called")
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
		var r := 0.075 * (1.0 - i / 30.0) * clampf(q.distance_to(cam.global_position) / 3.5, 0.0, 1.0)
		var x := cam.global_basis.x * r
		var y := cam.global_basis.y * r
		var c := Color(1.0, lerpf(0.95, 0.55, charge), lerpf(0.8, 0.2, charge), 0.9 * (1.0 - i / 24.0))
		for corner: Vector3 in [-x - y, x - y, x + y, -x - y, x + y, -x + y]:
			im.surface_set_color(c)
			im.surface_add_vertex(q + corner)
		if q.distance_to(p) > aim.distance_to(p) or q.y < 0.0:
			break
	im.surface_end()
