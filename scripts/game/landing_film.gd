class_name LandingFilm
extends Node
## The end of chapter 3: a truck, a door, and somebody who has been waiting on the other side of it.

const NAIL := Vector3(-88.4, 0.02, -18.9)  ## where he stands, and nothing makes him move
const CRASH := -34.3  ## where the truck is when it touches the door
const HALT := Vector3(-58.5, 0.0, -20.4)
const SKID := 0.62  ## how far it turns while it slides

static var only := ""  ## for tests: just this scene

var game: RoomChapter
var films: RoomFilms

var _hero: Avocado
var _truck: Truck
var _other: HeroModel
var _wheel: Node3D
var _made: Array[Node] = []
var _board := Vector3.ZERO  ## where he stands on the truck, INF when he is not on it
var _ride := []  ## a camera that comes along: from, look at, both as seen from the truck
var _last := 0.0


func _process(_delta: float) -> void:
	if _truck == null or not is_instance_valid(_truck.body):
		return
	var at := _truck.body.global_transform
	if _board != Vector3.INF:
		_hero.global_position = at * _board
		_hero.model.rotation.y = at.basis.get_euler().y - PI * 0.5
	if not _ride.is_empty():
		game.eye.camera.look_at_from_position(at * (_ride[0] as Vector3), at * (_ride[1] as Vector3))
	var gone := Vector2(at.origin.x - _last, 0).length()
	if gone > 0.001 and gone < 6.0:
		_truck.turn_wheels(gone)
	_last = at.origin.x


func play() -> void:
	_hero = game.hero
	_truck = game.truck
	game.start_film()
	_hero.controllable = false
	_hero.set_physics_process(false)
	_hero.velocity = Vector3.ZERO
	_hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_truck.act()
	_last = _truck.body.global_position.x
	var on_board := _truck.body.global_transform.affine_inverse() * _hero.global_position
	_board = Vector3(clampf(on_board.x, -3.6, -2.4), 2.72, clampf(on_board.z, -0.9, 0.9))
	_hero.model.position = Vector3.ZERO
	_hero.model.move(0.0, true)
	_hero.model.hanging = true
	_hero.model.set_mood(HeroModel.Mood.WORRIED, 9.0)
	game.room.landing.visible = true
	_put_him_there()
	for scene: Callable in [_off_it_goes, _bang, _a_wheel, _his_back, _the_rest_of_the_name, _he_turns_around, _whole_again]:
		if not game._skip and only in ["", str(scene.get_method())]:
			await scene.call()
	if game._skip:
		game.break_the_door()
	await game.hud.fade(true, 0.4 if game._skip else 1.0, Color(1.0, 0.97, 0.86))
	_tidy_up()


func _tidy_up() -> void:
	Engine.time_scale = 1.0
	_ride = []
	_board = Vector3.INF
	_truck.stop()
	_hero.model.hanging = false
	_hero.model.visible = true
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()


func _keep(n: Node) -> Node:
	_made.append(n)
	return n


## Somebody with half a name, a scar and a spoon.
func _put_him_there() -> void:
	_other = HeroModel.new()
	_other.is_the_other = true
	_other.spooned = true
	game.add_child(_keep(_other))
	_other.has_seed = false
	_other.has_spoon = true
	_other.calm = 0.45
	_other.wear("plain")
	_other.set_brown(0.14)
	_other.global_position = NAIL
	_other.rotation.y = PI * 0.5
	_other.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _move(what: Callable, seconds: float, how := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	return films._move(what, seconds, how, trans)


func _cut(from: Vector3, look: Vector3, fov := 45.0, sharp := 0.0) -> void:
	_ride = []
	films._shot(from, look, fov, sharp)


## The camera sits on the truck.
func _cut_on_board(from: Vector3, look: Vector3, fov: float) -> void:
	var at := _truck.body.global_transform
	films._shot(at * from, at * look, fov, 40.0)
	_ride = [from, look]


func _drive(to: float, seconds: float, how := Tween.EASE_IN_OUT, trans := Tween.TRANS_LINEAR) -> Tween:
	var from := _truck.body.global_position.x
	return _move(func(k: float) -> void: _truck.body.global_position.x = lerpf(from, to, k), seconds, how, trans)


# --- hold on --------------------------------------------------------------------------------------

func _off_it_goes() -> void:
	if _truck.body.global_position.x < -26.0:  # he only got on at the very last moment
		return
	# It pulls, and nothing happens. For now.
	var body := _truck.body
	body.global_position = Truck.PARK
	_cut(Truck.PARK + Vector3(6.6, 0.7, 4.9), Truck.PARK + Vector3(2.2, 1.5, 1.6), 44.0)
	_truck.sound(1.25, 1.0)
	Sfx.play_at("skid", body.global_position, 0.7, 1.15)
	for i in 11:
		if game._skip: return
		_truck.turn_wheels(1.9)
		body.global_position = Truck.PARK + Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.07), 0)
		Debris.puff(Truck.PARK + Vector3(4.4, 0.4, randf_range(1.2, 2.4)), Color(0.86, 0.86, 0.88), 3, 0.16, 2.4, Vector3(5, 2, 0))
		await game._wait(0.07)
	# And then it does.
	body.global_position = Truck.PARK
	_cut_on_board(Vector3(-1.05, 4.75, 1.45), Vector3(-3.1, 3.95, -0.1), 58.0)
	_hero.model.panic = true
	_hero.model.squash(0.3)
	_drive(-18.0, 1.0, Tween.EASE_IN, Tween.TRANS_QUAD)
	_truck.sound(1.6, 1.0)
	await game._wait(0.95)
	if game._skip: return
	# Somebody is trying to sleep in here.
	var ham := game.hamster
	var bed := ham.global_position
	films._clear_the_stage(bed + Vector3(-2, 0, 4), 6.5)
	_cut(bed + Vector3(-2.4, 2.0, 7.4), bed + Vector3(-5.6, 2.6, -10.0), 56.0, 40.0)
	body.global_position.x = 4.0
	_last = 4.0
	_drive(-30.0, 0.95, Tween.EASE_IN, Tween.TRANS_SINE)
	await game._wait(0.5)
	ham.rig.eyes_open = 0.55
	Sfx.play_at("sniff", bed, 0.8, 0.8)
	await game._wait(0.55)
	ham.rig.eyes_open = 0.0
	if game._skip: return
	# What he sees.
	body.global_position.x = -14.0
	_last = -14.0
	_cut_on_board(Vector3(3.3, 5.0, 0.0), Vector3(13.0, 6.2, 0.0), 58.0)
	_truck.sound(1.9, 1.0)
	var eye := game.eye.camera
	_move(func(k: float) -> void: eye.fov = lerpf(56.0, 86.0, k), 0.85, Tween.EASE_IN)
	_drive(CRASH + 1.6, 0.85, Tween.EASE_IN, Tween.TRANS_SINE)
	await game._wait(0.8)


# --- through the door ------------------------------------------------------------------------------

func _bang() -> void:
	var body := _truck.body
	body.global_position.x = CRASH + 9.0
	# On the other side it is a quiet Thursday.
	_cut(Vector3(-69.0, 1.9, -15.2), Vector3(-40.0, 7.4, -19.2), 50.0, 34.0)
	game._glide(Vector3(-68.4, 1.9, -15.4), Vector3(-40.0, 7.4, -19.2), 1.4, 48.0)
	_truck.sound(0.75, 0.05)
	Sfx.play("tock", 0.4)
	await game._wait(0.5)
	if game._skip: return
	Sfx.play("tock", 0.4, 0.9)
	_move(func(k: float) -> void: _truck.sound(0.75 + 0.9 * k, 0.05 + 0.5 * k * k), 0.55, Tween.EASE_IN)
	await game._wait(0.5)
	if game._skip: return
	body.global_position.x = CRASH
	_last = CRASH
	for noise: Array in [["blast", 1.4, 0.8], ["crash", 1.3, 0.8], ["wood", 1.4, 0.7]]:
		Sfx.play_at(noise[0], Vector3(-39, 6, -18.9), noise[1], noise[2])
	Sfx.play("slam", 1.0, 0.6)
	game.hud.blink(Color(1.0, 0.97, 0.9), 0.25)
	game.eye.shake(1.0)
	game.break_the_door()
	Debris.puff(Vector3(-40.5, 7, -18.9), Color("e8dcc4"), 60, 0.16, 13.0, Vector3(-9, 3, 0))
	# For one moment everything flies, and nothing falls.
	var at := body.global_position
	var yaw := body.rotation.y
	_move(func(k: float) -> void:
		var s := 1.0 - (1.0 - k) * (1.0 - k)
		var turn := smoothstep(0.35, 1.0, k)
		body.global_transform = Transform3D(Basis(Vector3.UP, yaw - SKID * turn) * Basis(Vector3.RIGHT, -0.10 * sin(PI * turn)), at.lerp(HALT, s) + Vector3.UP * (0.9 * sin(PI * clampf(k / 0.35, 0.0, 1.0)))), 1.9, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	Engine.time_scale = 0.18
	await game._wait(0.16)
	create_tween().set_ignore_time_scale().tween_property(Engine, "time_scale", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_truck.sound(1.5, 1.0)
	await game._wait(0.42)
	Engine.time_scale = 1.0
	if game._skip: return
	Sfx.play_at("skid", HALT, 1.2)
	game._glide(Vector3(-69.4, 2.1, -14.6), HALT + Vector3(0, 2.6, 0.6), 1.2, 50.0)
	for i in 14:
		if game._skip: return
		var from := body.global_transform
		Debris.puff(from * Vector3(-3.0, 0.3, 2.0 if i % 2 == 0 else -2.0), Color(0.88, 0.87, 0.86), 3, 0.17, 2.2, Vector3(-2, 2, 0))
		await game._wait(0.085)
	game.eye.shake(0.35)
	Sfx.play_at("clunk", HALT, 1.2, 0.7)
	body.rotation.x = 0.0
	body.global_position = HALT
	_board = Vector3.INF
	_hero.model.hanging = false
	_hero.model.panic = false
	_hero.model.squash(0.45)
	_move(func(k: float) -> void: _truck.sound(lerpf(1.0, 0.35, k), 0.7 * (1.0 - k)), 1.1)
	await game._wait(0.55)


# --- one of the wheels has had enough -----------------------------------------------------------------

func _a_wheel() -> void:
	var body := _truck.body
	_wheel = _truck._wheels[3]
	var hub := _wheel.global_position
	_cut(hub + Vector3(-4.6, -0.4, 4.4), hub + Vector3(0.4, 0.3, -0.4), 44.0)
	await game._wait(0.35)
	if game._skip: return
	Sfx.play_at("tink", hub, 1.0, 0.8)
	_wheel.reparent(game, true)
	_keep(_wheel)
	_wheel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var high := 16.0 * Truck.V
	var start := Vector3(hub.x - 1.6, high, hub.z + 0.9)
	var upright := Basis(Vector3.UP, 0.0)
	var was := _wheel.global_transform
	_move(func(k: float) -> void: _wheel.global_transform = was.interpolate_with(Transform3D(upright, start), k), 0.45, Tween.EASE_IN)
	_move(func(k: float) -> void: body.rotation.z = 0.10 * k, 0.4, Tween.EASE_IN, Tween.TRANS_BOUNCE)
	await game._wait(0.45)
	Sfx.play_at("clunk", hub, 1.0)
	if game._skip: return
	# There it goes, along the whole landing.
	var goal := NAIL + Vector3(1.86 + high, high, 0.0)
	var far := start.distance_to(goal)
	var turned := [0.0]
	var roll := func(k: float) -> void:
		var lean := 0.07 * sin(k * 17.0) * (1.0 - k)
		_wheel.global_transform = Transform3D(Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, k * far / high), start.lerp(goal, k))
		turned[0] = k
	var rolling := Sfx.ambience("rolling", _wheel, start, 0.5, 16.0)
	_keep(rolling)
	_move(roll, 2.7, Tween.EASE_OUT, Tween.TRANS_SINE)
	_cut(start + Vector3(5.6, -0.7, 1.3), start + Vector3(-12, 0.1, 0.6), 44.0, 60.0)
	var t := 0.0
	while t < 1.55 and not game._skip:
		await game._frame()
		t += get_process_delta_time()
		var p := _wheel.global_position
		game.eye.camera.look_at_from_position(p + Vector3(5.6, -0.75, 1.5 - 0.3 * t), p + Vector3(-9.0, -0.1, 0.5 - 0.2 * t))
	if game._skip: return
	# There is somebody in the way. He has not even turned his head.
	var chest := NAIL + Vector3.UP * 1.0
	_cut(chest + Vector3(0.9, 0.05, 5.6), chest + Vector3(0.9, 0.25, 0), 40.0)
	game._glide(chest + Vector3(1.1, 0.0, 5.1), chest + Vector3(1.0, 0.3, 0), 2.6, 40.0)
	await game._wait(0.62)
	var arm := _other.pose.point
	Sfx.play_at("shing", NAIL, 1.0)
	_move(func(k: float) -> void: arm[0] = Vector3(-0.15, 0.95, 0.35) * k, 0.12)
	await game._wait(0.13)
	_other.spoon_in_hand = true
	_swing(Vector3(-0.1, 1.0, 0.5), Vector3(-0.10, 0.10, 1.0), 0.16)
	while float(turned[0]) < 0.985 and not game._skip:
		await game._frame()
	Sfx.play_at("clang", NAIL, 1.3)
	game.eye.shake(0.5)
	rolling.stop()
	Debris.puff(NAIL + Vector3(1.9, 1.2, 0), Color("fff2c0"), 14, 0.07, 5.0, Vector3(1, 2, 0))
	_other.squash(0.12)
	if game._skip: return
	await game._wait(0.35)
	# The wheel thinks about it, takes a step back and lies down.
	Sfx.play_at("wobble", NAIL, 1.0)
	var stand := _wheel.global_transform
	_move(func(k: float) -> void:
		var tip := k * k * k
		var way := sin(k * k * 46.0) * 0.10 * (1.0 - k)
		var back := 3.6 * (1.0 - (1.0 - k) * (1.0 - k))
		_wheel.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 * tip + way) * Basis(Vector3.BACK, -back / high) * stand.basis, stand.origin + Vector3(back, (4.2 * Truck.V - high) * tip, -2.2 * k)), 1.2, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(1.2)
	Debris.puff(_wheel.global_position, Color("d8cbb4"), 18, 0.12, 4.0, Vector3.UP)
	game.eye.shake(0.3)
	await game._wait(0.3)


## Where the arm and the spoon point, from here to there.
func _swing(from: Vector3, to: Vector3, seconds: float) -> void:
	_move(func(k: float) -> void:
		var way := from.slerp(to, k) if from.length() > 0.1 and to.length() > 0.1 else from.lerp(to, k)
		_other.pose.point[0] = way.normalized()
		_other.point_spoon(way), seconds, Tween.EASE_IN)


# --- who is that? -----------------------------------------------------------------------------------------

func _his_back() -> void:
	Sfx.tune("reunion")
	game.room.darken(0.34)
	var back := NAIL + Vector3.UP * 1.0
	_cut(back + Vector3(5.2, -0.60, 1.3), back + Vector3(0, 0.30, 0.2), 36.0, 5.2)
	game._glide(back + Vector3(3.7, -0.50, 0.9), back + Vector3(0, 0.12, 0.1), 5.0, 34.0)
	game._say(Story.R_LANDING[0])
	await game._wait(1.3)
	if game._skip: return
	# Back to where it belongs.
	_swing(Vector3(-0.10, 0.10, 1.0), Vector3(-0.1, 1.0, 0.45), 0.35)
	await game._wait(0.36)
	_other.spoon_in_hand = false
	_other.squash(-0.06)
	Sfx.play_at("shing", NAIL, 0.6, 1.2)
	_move(func(k: float) -> void: _other.pose.point[0] = Vector3(-0.15, 0.95, 0.35) * (1.0 - k), 0.4)
	await game._read()


func _the_rest_of_the_name() -> void:
	var label := _other.label_place()
	_cut(label + Vector3(2.3, 0.35, 1.1), label, 32.0)
	game._glide(label + Vector3(1.15, 0.12, 0.42), label, 1.6, 30.0)
	game.hud.say("")
	await game._wait(1.2)
	if game._skip: return
	game._say(Story.R_LANDING[1])
	var card := NameJoin.new()
	game.hud.add_child(_keep(card))
	game.hud.move_child(card, 0)  # behind the words
	await game._wait(0.75)
	card.come_together()
	await game._wait(0.35)
	Sfx.play("sticker", 0.9, 0.8)
	await game._read()
	game.hud.say("")
	card.leave()
	await game._wait(0.25)


# --- he has heard you -----------------------------------------------------------------------------------------

func _he_turns_around() -> void:
	# This one has climbed down by now, and tries to read his own back.
	var here := NAIL + Vector3(5.4, 0, 0.0)
	_hero.global_position = here + Vector3(4.2, 0, 0.3)
	_hero.model.hanging = false
	_hero.model.set_mood(HeroModel.Mood.HAPPY)
	_hero.model.move(3.0, true)
	_hero.model.rotation = Vector3(0, PI * 0.5, 0)
	var chest := here + Vector3.UP * 1.0
	_cut(chest + Vector3(-3.4, 0.2, 2.5), chest + Vector3(0.3, 0.1, 0), 40.0)
	_move(func(k: float) -> void: _hero.global_position = here + Vector3(4.2, 0, 0.3) * (1.0 - k), 0.8, Tween.EASE_OUT)
	await game._wait(0.8)
	if game._skip: return
	_move(func(k: float) -> void: _hero.model.rotation.y = PI * 0.5 - k * TAU * 2.0, 1.0, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	Sfx.play_at("squeak", here, 0.5, 1.3)
	await game._wait(1.0)
	_hero.model.move(0.0, true)
	_hero.model.rotation.y = PI * 0.5
	_hero.model.squash(-0.2)
	_hero.model.set_mood(HeroModel.Mood.WORRIED, 5.0)
	await game._wait(0.45)
	if game._skip: return
	# Now the other one.
	var chest2 := NAIL + Vector3.UP * 1.0
	_cut(chest2 + Vector3(3.5, 0.15, 0.7), chest2 + Vector3(0, 0.05, 0), 36.0)
	_other.squash(0.1)
	_move(func(k: float) -> void: _other.rotation.y = lerpf(PI * 0.5, -PI * 0.5, k), 0.9, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await game._wait(1.15)
	if game._skip: return
	var scar := _other.place_of(HeroModel.SPOONFULS[0][0])
	game._glide(scar + Vector3(1.55, 0.18, 0.35), scar + Vector3(-0.1, 0, 0), 0.9, 32.0)
	await game._wait(0.95)
	if game._skip: return
	# So that is where it went.
	var shot := SpoonShot.new()
	game.add_child(_keep(shot))
	for i in 2:
		var v := shot.view(i)
		game.hud.blink(Color.WHITE, 0.18)
		_cut(v[0], v[1], SpoonShot.FOV)
		game._focus(0.0)
		shot.dig(i, 0.62)
		Sfx.play("stick", 0.5, 0.6)
		await game._wait(0.52)
		if game._skip: return
	game.hud.blink(Color.WHITE, 0.25)
	_cut(scar + Vector3(1.5, 0.16, 0.3), scar + Vector3(-0.1, 0, 0), 32.0)
	var face := _other.place_of(Vector3(19.5, 42.0, 18.0))
	game._glide(face + Vector3(1.9, 0.02, 0.12), face + Vector3(0, -0.06, 0), 1.0, 31.0)
	await game._wait(1.25)


# --- like it was -----------------------------------------------------------------------------------------------

func _whole_again() -> void:
	var middle := NAIL + Vector3(1.5, 1.0, 0)
	_hero.global_position = NAIL + Vector3(3.0, 0, 0)
	_hero.model.rotation = Vector3(0, PI * 0.5, 0)
	_cut(middle + Vector3(0, 0.05, 5.0), middle + Vector3(0, 0.05, 0), 36.0)
	game._glide(middle + Vector3(0, 0.05, 4.5), middle + Vector3(0, 0.05, 0), 5.0, 36.0)
	await game._wait(0.5)
	# Whatever one does, the other does it, too.
	for way: float in [0.16, -0.16, 0.0]:
		var a := _hero.model.rotation.z
		_move(func(k: float) -> void:
			_hero.model.rotation.z = lerpf(a, way, k)
			_other.rotation.z = lerpf(-a, -way, k), 0.22)
		await game._wait(0.36)
		if game._skip: return
	_hero.model.set_mood(HeroModel.Mood.HAPPY)
	game._say(Story.OTHER_TOAST, Story.other_name())
	await game._wait(0.4)
	_other.squash(-0.06)
	await game._read()
	if game._skip: return
	game.hud.say("")
	await game._wait(0.25)
	# Nothing else needs to be said.
	for h: HeroModel in [_hero.model, _other]:
		h.move(8.0, true)
		h.set_mood(HeroModel.Mood.HAPPY)
		h.pose.point = [Vector3(-0.75, 0.42, -0.55), Vector3(0.75, 0.42, -0.55)] as Array[Vector3]  # arms wide open
	var from := [_hero.global_position, _other.global_position]
	_move(func(k: float) -> void:
		_hero.global_position = (from[0] as Vector3).lerp(NAIL + Vector3(1.95, 0, 0), k)
		_other.global_position = (from[1] as Vector3).lerp(NAIL + Vector3(1.05, 0, 0), k), 0.34, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.34)
	if game._skip: return
	# On this side is what is written on them.
	var claps: Array[HugPose] = []
	var ball := Node3D.new()
	game.add_child(_keep(ball))
	ball.global_position = middle
	_hero.model.visible = false
	_other.visible = false
	for i in 2:
		var h := HeroModel.new()
		h.is_the_other = i == 1
		h.spooned = i == 1
		ball.add_child(h)
		h.position = Vector3(0.105 if i == 0 else -0.105, -0.98, 0)
		h.basis = Basis(Vector3.UP, PI * 0.5 if i == 0 else -PI * 0.5) * Basis(Vector3.RIGHT, -0.10)
		h.has_seed = i == 0
		h.wear("plain")
		h.set_brown(0.0 if i == 0 else 0.14)
		h.set_mood(HeroModel.Mood.HAPPY)
		h._sticker.visible = false
		var arms := HugPose.new()
		arms.brotherly = true
		claps.append(arms)
		h._skeleton.add_child(arms)
		h.move(0.0, true)
		h.squash(0.24)
	_cut(middle + Vector3(0.0, 0.12, -4.4), middle + Vector3(0, -0.02, 0), 34.0)
	Sfx.play("squish", 0.8, 0.9)
	Sfx.play("heart", 1.0)
	Debris.puff(middle + Vector3.UP * 0.9, Color("f08ca0"), 12, 0.10, 2.4, Vector3.UP * 3.0)
	game.eye.shake(0.15)
	game._glide(middle + Vector3(0.0, 0.10, -2.2), middle + Vector3(0, 0.0, 0), 3.4, 32.0)
	# From here nobody can tell that there was ever a knife.
	var words := Node3D.new()
	ball.add_child(words)
	words.position = Vector3(0, 0.02, -0.43)
	words.rotation.y = PI
	const LABEL := Vector2(0.54, 0.36)
	var sides: Array[Node3D] = [_half_a_label(0, LABEL), _half_a_label(1, LABEL)]
	for side in sides:
		words.add_child(side)
	var come := func(k: float) -> void:
		for i in 2:
			sides[i].position = Vector3((LABEL.x * 0.25 + 0.13 * (1.0 - k)) * (-1.0 if i == 0 else 1.0), 0, -0.10 * (1.0 - k))
			sides[i].rotation.y = 0.55 * (1.0 - k) * (-1.0 if i == 0 else 1.0)
	come.call(0.0)
	await game._wait(0.45)
	# Three times on the back. That is how everybody in this family does it.
	for i in 3:
		var arm := claps[i % 2]
		_move(func(k: float) -> void: arm.pat = sin(k * PI), 0.30, Tween.EASE_IN, Tween.TRANS_LINEAR)
		await game._wait(0.27)
		Sfx.play("land", 0.9, 0.7 + 0.1 * (i % 2))
		_pair_shakes(ball)
		await game._wait(0.12)
		if game._skip: return
	_move(come, 0.35, Tween.EASE_IN)
	await game._wait(0.35)
	Sfx.play("sticker", 0.8)
	game.hud.blink(Color(1.0, 0.96, 0.82, 0.55), 0.5)
	await game._wait(0.9)
	if game._skip: return
	game._say(Story.OTHER_BETWEEN, Story.other_name())
	await game._read()
	game.hud.say("")
	await game._wait(0.3)


func _pair_shakes(pair: Node3D) -> void:
	for h: HeroModel in pair.get_children().filter(func(n: Node) -> bool: return n is HeroModel):
		h.squash(0.10)


func _half_a_label(i: int, size: Vector2) -> Node3D:
	var mi := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(size.x * 0.5, size.y)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = Sticker.picture(self, Story.hero_name(), "plain")
	paper.uv1_scale = Vector3(0.5, 1, 1)
	paper.uv1_offset = Vector3(0.5 * i, 0, 0)
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paper.alpha_scissor_threshold = 0.5
	paper.roughness = 0.45
	sheet.material = paper
	mi.mesh = sheet
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
