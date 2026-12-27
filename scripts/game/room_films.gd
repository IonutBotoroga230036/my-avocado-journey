class_name RoomFilms
extends Node
## Everything in chapter 3 that plays by itself: two seconds of sky, somebody with warm hands, a
## hamster that wakes up, and a truck.

const SILL := KidsRoom.SILL_TOP
const HATCH := Vector3(-3.04, 17.5, -26.76)  ## the hole in the lid of the cage
const UNDER := Vector3(-3.6, 0.7, 20.4)  ## the dark between the floor and the bed

## How a hand can hold something: where the fingers point, and where the palm looks. See opening_film.gd.
const GRIPS := {
	"glass": [Vector3(0.35, 0.05, 1.0), Vector3(1.0, 0.1, -0.35)],
	"claw": [Vector3(0.10, -0.50, 0.85), Vector3(0.0, -0.85, -0.50)],
	"pat": [Vector3(0.10, -0.12, 1.0), Vector3(0.0, -1.0, -0.12)]}

static var only := -1  ## for tests: just this part of the opening

var game: RoomChapter
var kid: Kid
var _held := []  ## what hangs in a hand: node, side, basis, offset
var _moves: Array[Tween] = [null, null]
var _hidden := []
var _eaten: Hamster  ## who has him in its mouth right now
var _out := 0.0  ## and how much of him is still outside


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if _eaten:
		var mouth := _eaten.rig.mouth.global_transform.orthonormalized()
		var up := -mouth.basis.z
		var side := up.cross(Vector3.UP).normalized()
		game.hero.model.global_transform = Transform3D(Basis(side, up, side.cross(up)), mouth.origin - up * _out)
	if kid == null:
		return
	kid.step(delta)
	for h: Array in _held:
		(h[0] as Node3D).global_transform = Transform3D(h[2], kid.palm_place(h[1]) + h[3])


# --- helpers ------------------------------------------------------------------------

func _shot(from: Vector3, look: Vector3, fov := 45.0, sharp := 0.0) -> void:
	game._camera(from, look, fov)
	game._focus(sharp if sharp > 0.0 else from.distance_to(look))
	for b in VoxelBody.loose_ones():  # nobody knows where the ball is by now. Not in front of the camera
		if b.visible and (b.near(from, 0.9) or b.near(from.move_toward(look, 1.8), 0.5)):
			b.visible = false
			_hidden.append(b)


## Nothing lies between the camera and the actors. After the film it is all back where it was.
func _clear_the_stage(middle: Vector3, wide: float) -> void:
	for b in VoxelBody.loose_ones():
		var to := b.global_position - middle
		if b.visible and Vector2(to.x, to.z).length() < wide and absf(to.y) < 6.0:
			b.visible = false
			_hidden.append(b)


func finish() -> void:
	for b: Variant in _hidden:
		if is_instance_valid(b):
			(b as Node3D).visible = true
	_hidden.clear()
	game._focus(0.0)
	game.hud.say("")


func _line(text: String, who := "") -> void:
	game._say(text, who)
	await game._read()


func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	what.call(0.0)
	var t := create_tween()
	t.tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)
	return t


func _turned(side: int, how: String) -> Basis:
	var flip := Vector3(1.0 if side == 0 else -1.0, 1, 1)
	return kid._hanging((GRIPS[how][0] as Vector3) * flip, (GRIPS[how][1] as Vector3) * flip)


func _hand_is(side: int, how: String, at: Vector3, shape := "hold") -> void:
	if _moves[side]:
		_moves[side].kill()
	var turn := _turned(side, how)
	kid.keep[side] = null
	kid.reach[side] = 1.0
	kid.hand_at[side] = at
	kid.fingers[side] = -turn.y
	kid.palm[side] = turn.z
	kid.shape_hand(side, shape)
	kid.step(0.0)


func _hand_to(side: int, at: Vector3, seconds: float) -> void:
	if _moves[side]:
		_moves[side].kill()
	var from := kid.palm_place(side)
	kid.reach[side] = 1.0
	_moves[side] = _move(func(k: float) -> void: kid.hand_at[side] = from.lerp(at, k), seconds)


func _give(what: Node3D, side: int, turn: Basis, by := Vector3.ZERO) -> void:
	_held.append([what, side, turn, by])


func _let_go() -> void:
	_held.clear()


func _steps(many: int, at: Vector3, away := Vector3.ZERO, gap := 0.42) -> void:
	for i in many:
		if game._skip:
			return
		Sfx.play_at("slipper", at + away * i, 1.4 - 0.12 * i, 0.9)
		game.eye.shake(0.18 - 0.02 * i)
		await game._wait(gap)


# --- 1. eight in the morning ----------------------------------------------------------------

func opening() -> void:
	var hero := game.hero
	game.start_film()
	hero.set_physics_process(false)
	hero.model.has_seed = true
	hero.has_seed = true
	game.magnet.visible = false
	game.pocket._shown.visible = false
	kid = Kid.new()
	game.add_child(kid)
	kid.position = Vector3(0, -80, 0)
	var outside := Doorstep.new()
	game.add_child(outside)
	if only in [-1, 0]:
		await _two_seconds_of_sky(outside)
	outside.queue_free()
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.disguised = false
	if not game._skip and only in [-1, 1]:
		await _in_the_window()
	if not game._skip and only in [-1, 2]:
		await _good_night()
	_let_go()
	kid.queue_free()
	kid = null
	game.magnet.visible = true
	hero.model.disguised = false
	hero.model.rotation = Vector3.ZERO
	hero.model.position = Vector3.ZERO
	hero.set_physics_process(true)


func _two_seconds_of_sky(outside: Doorstep) -> void:
	var hero := game.hero
	var at := Doorstep.AT
	var door := at + Doorstep.DOOR
	hero.place(door + Vector3(0, 0, -1.4), PI)
	hero.model.rotation = Vector3(0, PI, 0)
	hero.model.move(0.0, true)
	var birds := Sfx.ambience("birds", outside, at + Vector3(6, 8, 14), 0.9, 30.0)
	birds.volume_db = -3.0
	_shot(door + Vector3(4.6, 1.5, 6.8), door + Vector3(0, 1.3, 0.4), 40.0)
	game._glide(door + Vector3(3.4, 1.3, 6.2), door + Vector3(0, 1.1, 1.6), 3.0, 38.0)
	await game.hud.fade(false, 0.7, Color(1.0, 0.97, 0.86))
	outside.open_flap()
	Sfx.play_at("creak", door, 0.6, 1.3)
	hero.model.move(3.0, true)
	create_tween().tween_property(hero, "global_position", door + Vector3(0, 0, 3.0), 1.5)
	await game._wait(1.55)
	hero.model.move(0.0, true)
	if game._skip: return
	game._say(Story.R_OUTSIDE)
	await game._wait(1.1)
	if game._skip: return
	# This is what he came for.
	_shot(door + Vector3(-0.2, 1.7, 3.1), door + Vector3(-3.0, 12.0, 14.0), 62.0, 200.0)
	game._glide(door + Vector3(-0.2, 1.8, 3.1), door + Vector3(-1.0, 16.0, 14.0), 3.2, 62.0)
	hero.model.visible = false
	await game._read()
	game.hud.say("")
	await game._wait(0.5)
	hero.model.visible = true
	if game._skip: return
	# Somebody has been waiting for this all of a very short life.
	kid.position = at + Vector3(4.0, 0, 30.0)
	kid.rotation.y = PI
	kid.pace = 7.0
	_shot(door + Vector3(-1.5, 0.75, 1.2), door + Vector3(1.0, 1.7, 9.0), 52.0)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 5.0)
	var walk := create_tween()
	walk.tween_property(kid, "position:z", at.z + 11.4, 1.9)
	await _steps(4, at + Vector3(4, 0, 18), Vector3(0, 0, -2.0), 0.46)
	kid.pace = 0.0
	hero.model.disguised = true  # it worked on the cat
	Sfx.play("pop", 0.5, 1.6)
	await game._wait(0.9)
	if game._skip: return
	kid.lean = 0.42
	kid.look_at_point = hero.global_position + Vector3.UP
	kid.brows = 1.0
	_shot(door + Vector3(0.2, 1.3, 2.4), at + Vector3(4.0, 10.3, 9.0), 50.0)
	game._glide(door + Vector3(0.2, 1.5, 2.6), at + Vector3(4.0, 10.6, 9.0), 3.0, 40.0)
	await game._wait(1.0)
	if game._skip: return
	kid.talking = true
	await _line(Story.KID_LEGS, Story.KID)
	kid.talking = false
	if game._skip: return
	await _line(Story.MOM_DEAR, Story.MOM)
	if game._skip: return
	# Here it comes.
	_shot(door + Vector3(-3.6, 1.1, 4.4), door + Vector3(0.4, 1.6, 3.4), 46.0)
	hero.model.disguised = false
	hero.model.set_mood(HeroModel.Mood.WORRIED, 3.0)
	kid.crouch = 1.0
	_hand_is(1, "claw", hero.global_position + Vector3(0.8, 7.0, 1.4))
	_hand_to(1, hero.global_position + Vector3(0, 1.5, 0.3), 0.75)
	Sfx.play("whoosh", 0.6, 0.8)
	await game._wait(0.62)
	await game.hud.fade(true, 0.16)


## Third try. The first two are still there.
func _in_the_window() -> void:
	var sun := game.room.get_node("Light/Sun") as Light3D
	var bright := sun.light_energy
	sun.light_energy = 1.5  # or there is nothing left of that face but light
	await _how_to_make_a_tree()
	sun.light_energy = bright


func _how_to_make_a_tree() -> void:
	const HIGH := 1.4  # how far above the water it starts
	const FINGERS := Vector3(-0.12, 0.50, 0.0)  # the hand holds the seed from above
	var hero := game.hero
	var glass := KidsRoom.GLASSES[2]
	var rest := game._socket.position
	var picks := game._picks.position
	var drop := func(high: float) -> void:
		game._socket.position = rest + Vector3.UP * high
		game._picks.position = picks + Vector3.UP * high
		game.seed_body.global_position = game._socket.global_position
	kid.position = Vector3(32.0, 6.9, 2.0)  # on a chair, so this can be done from above
	kid.rotation.y = PI * 0.5
	kid.crouch = 0.0
	kid.lean = 0.06
	kid.brows = 0.4
	kid.most_turn = Vector2(0.7, 0.62)
	kid.look_at_point = glass + Vector3(0, 2.6, 0)
	hero.model.disguised = false
	hero.place(Vector3(36.2, SILL, -3.6), PI)
	hero.model.rotation = Vector3(0, PI, 0)
	hero.model.move(0.0, true)
	hero.model.panic = false
	hero.model.set_mood(HeroModel.Mood.WORRIED, 60.0)
	drop.call(HIGH)
	kid.elbow[1] = Vector3(0.6, -1.0, -0.5)
	kid.reach[0] = 0.0
	_hand_is(1, "claw", rest + FINGERS + Vector3.UP * HIGH)
	# The glass, and above it a very big face.
	_shot(Vector3(38.9, 15.8, -6.6), Vector3(35.1, 16.6, 1.0), 60.0, 9.0)
	game._glide(Vector3(38.7, 15.4, -5.6), Vector3(35.3, 15.7, 1.0), 4.6, 58.0)
	await game.hud.fade(false, 0.5)
	kid.talking = true
	game._say(Story.KID_SEED, Story.KID)
	await game._wait(0.9)
	_hand_to(1, rest + FINGERS, 1.6)
	_move(func(k: float) -> void: drop.call(HIGH * (1.0 - k)), 1.6)
	await game._wait(1.52)
	Sfx.play_at("plop", glass, 0.7)
	Debris.puff(glass + Vector3.UP * 2.0, Color("9fd4f0"), 7, 0.05, 1.8, Vector3.UP * 2.0)
	await game._wait(0.35)
	kid.shape_hand(1, "flat")  # let go, and up
	_hand_to(1, rest + FINGERS + Vector3(-2.0, 0.5, -1.5), 0.7)
	kid.talking = false
	await game._read()
	drop.call(0.0)
	if game._skip: return
	# It used to be his.
	var chest := hero.global_position + Vector3.UP * 0.85
	hero.model.rotation = Vector3(0, PI * 0.80, 0)
	kid.position = Vector3(30.6, 0, -1.2)
	kid.look_at_point = glass + Vector3(0, 1.6, 0)
	kid.reach[1] = 0.0
	kid.step(0.0)
	_shot(chest + Vector3(0.9, 0.5, -3.4), chest + Vector3(-0.5, 0.5, 1.6), 46.0, 5.0)
	game._glide(chest + Vector3(1.2, 0.5, -3.7), chest + Vector3(-0.5, 0.5, 1.6), 4.0, 45.0)
	kid.talking = true
	game._say(Story.KID_WATER, Story.KID)
	await game._wait(1.4)
	kid.talking = false
	await game._read()
	if game._skip: return
	# One, two.
	kid.position = Vector3(30.2, 0, -6.6)
	_shot(Vector3(31.0, 15.2, 7.2), Vector3(37.0, 13.6, 7.4), 44.0)
	game._glide(Vector3(31.2, 15.0, 4.6), Vector3(37.0, 13.7, 3.4), 5.4, 46.0)
	kid.talking = true
	game._say(Story.KID_BEFORE, Story.KID)
	await game._wait(2.2)
	kid.talking = false
	await game._read()
	if game._skip: return
	# He can count, too.
	hero.model.rotation = Vector3(0, PI * 1.06, 0)
	hero.model.squash(0.18)
	kid.position = Vector3(30.9, 0, -5.2)
	kid.rotation.y = PI * 0.42
	kid.look_at_point = hero.global_position + Vector3.UP
	kid.brows = 1.0
	kid.lean = 0.10
	kid.reach[0] = 0.0
	kid.step(0.0)
	_shot(chest + Vector3(1.7, 0.5, 3.6), chest + Vector3(-1.4, 0.5, -0.6), 48.0, 6.5)
	game._glide(chest + Vector3(1.5, 0.45, 3.3), chest + Vector3(-1.4, 0.5, -0.6), 3.0, 46.0)
	kid.talking = true
	game._say(Story.KID_PROMISE, Story.KID)
	await game._wait(2.1)
	kid.talking = false
	if game._skip: return
	Sfx.play("door", 0.5, 1.2)
	game._say(Story.MOM_SCHOOL, Story.MOM)
	kid.brows = -0.4
	kid.look_at_point = Vector3(10, 14, -20)
	hero.model.squash(0.25)
	await game._wait(1.1)
	kid.talking = true
	game._say(Story.KID_COMING, Story.KID)
	await game._wait(0.8)
	kid.talking = false
	Sfx.play("whoosh", 0.6, 0.9)
	_hand_is(0, "claw", chest + Vector3(-2.4, 2.6, -0.6))
	_hand_to(0, chest + Vector3(0, 0.9, 0), 0.3)
	await game._wait(0.28)
	await game.hud.fade(true, 0.12)


## Into bed. In the doll's house, because where else.
func _good_night() -> void:
	var hero := game.hero
	var bed := Vector3(-36.3, 4.70, 16.2)
	hero.global_position = bed + Vector3(0, 0.34, -0.72)
	hero.model.rotation = Vector3(PI * 0.5, 0, 0)  # on his back, head on the pillow
	hero.model.position = Vector3.ZERO
	hero.model.move(0.0, true)
	hero.reset_physics_interpolation()
	# From in there somebody of seven looks like the weather. The rest of the kid lies on the floor.
	kid.position = Vector3(-29.3, -7.5, 14.6)
	kid.rotation.y = -PI * 0.5
	kid.crouch = 0.0
	kid.lean = 0.12
	kid.brows = 0.5
	kid.most_turn = Vector2(0.5, 0.35)
	kid.look_at_point = bed + Vector3(0, 0.4, 0)
	kid.reach[1] = 0.0
	kid.reach[0] = 0.0
	hero.model.visible = false  # this is what he sees
	_shot(Vector3(-36.7, 5.6, 16.8), Vector3(-31.0, 5.5, 14.7), 62.0, 9.0)
	game._glide(Vector3(-36.8, 5.5, 16.8), Vector3(-31.0, 5.5, 14.7), 4.0, 60.0)
	await game.hud.fade(false, 0.25)
	kid.talking = true
	game._say(Story.KID_SLEEP, Story.KID)
	await game._wait(2.2)
	kid.talking = false
	kid.mouth = Mom.Mouth.SMILE
	await game._read()
	game.hud.say("")
	# And gone.
	_move(func(k: float) -> void: kid.position = Vector3(-29.3 + 22.0 * k, -7.5 + 5.0 * k, 14.6 - 6.0 * k), 0.55, Tween.EASE_IN)
	Sfx.play_at("whoosh", bed, 0.5, 0.8)
	await game._wait(0.6)
	kid.position = Vector3(0, -80, 0)
	hero.model.visible = true
	if game._skip: return
	_shot(Vector3(-30.4, 5.9, 13.4), bed + Vector3(0, 0.4, 0.0), 42.0)
	Sfx.play_at("school", Vector3(-20, 6, -10), 0.35)
	await _steps(5, Vector3(-28, 0, -4), Vector3(-2.0, 0, -4.0), 0.30)
	Sfx.play_at("door", Vector3(-39, 8, -18.9), 1.0)
	Sfx.play_at("slam", Vector3(-39, 8, -18.9), 0.35, 1.4)
	game.eye.shake(0.2)
	await game._wait(0.8)
	if game._skip: return
	# Nobody promises things that fast and means it.
	_shot(Vector3(-30.4, 5.9, 13.4), bed + Vector3(0, 0.4, 0.0), 40.0)
	game._glide(Vector3(-32.8, 5.9, 14.4), bed + Vector3(0, 0.45, 0.3), 2.6, 38.0)
	hero.model.move(0.0, false)  # like a beetle
	await _line(Story.R_EIGHT[0])
	if game._skip: return
	# All the way over there, in the sun.
	hero.model.rotation = Vector3(0, -PI * 0.5, 0)
	hero.model.move(0.0, true)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 4.0)
	hero.global_position = Vector3(-31.9, 3.86, 15.2)
	_shot(Vector3(-36.4, 5.7, 16.5), Vector3(-20.0, 6.6, 10.6), 50.0, 70.0)
	game._glide(Vector3(-35.4, 5.7, 16.2), Vector3(36.0, 13.6, 1.6), 3.6, 24.0)
	await _line(Story.R_EIGHT[1])


# --- 2. how to get out of here ---------------------------------------------------------------------

func the_plan() -> void:
	game.start_film()
	_hold_him()
	_shot(Vector3(-13, 11.0, -10.0), Vector3(-39, 11.4, -18.9), 48.0, 60.0)
	game._glide(Vector3(-17, 10.6, -11.6), Vector3(-39, 11.6, -18.9), 3.4, 47.0)
	await _line(Story.R_PLAN[0])
	if not game._skip:
		_shot(Truck.PARK + Vector3(-9.0, 2.0, 9.6), Truck.PARK + Vector3(0, 2.8, 0), 44.0)
		game._glide(Truck.PARK + Vector3(-11.0, 2.4, 6.0), Truck.PARK + Vector3(0, 3.0, 0), 3.4, 42.0)
		await _line(Story.R_PLAN[1])
	if not game._skip:
		var there := RoomChapter.REMOTE_UP
		_shot(Vector3(-14, 2.4, -6.0), Vector3(-23, 11.0, -26.0), 50.0, 60.0)
		game._glide(there + Vector3(8.4, 1.2, 9.6), there + Vector3(0, 0.6, 0), 2.6, 40.0)
		await game._wait(1.4)
		await _line(Story.R_PLAN[2])
	_let_him_go()


func _hold_him() -> void:
	var hero := game.hero
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hero.model.move(0.0, true)


func _let_him_go() -> void:
	game.hero.set_physics_process(true)


# --- 3. somebody wakes up -----------------------------------------------------------------------------

func breakfast() -> void:
	var hero := game.hero
	var ham := game.hamster
	var remote := game.remote
	game.start_film()
	_hold_him()
	hero.toy.as_he_was()
	hero.model.hanging = false
	# One little push.
	var from := RoomChapter.REMOTE_UP
	hero.place(from + Vector3(-3.6, 0.03, -0.4), -PI * 0.5)
	hero.model.rotation = Vector3(0, -PI * 0.5, 0)
	_shot(from + Vector3(1.6, 2.0, 9.4), from + Vector3(-0.6, 0.8, 0), 42.0)
	await game._wait(0.35)
	hero.model.move(2.0, true)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 1.2)
	Sfx.play_at("slide", from, 0.8)
	create_tween().tween_property(hero, "global_position", hero.global_position + Vector3(2.9, 0, 0), 1.0)
	var push := create_tween()
	push.tween_property(remote, "global_position", from + Vector3(3.0, 0, 0), 1.0)
	push.tween_property(remote, "rotation:z", -0.9, 0.3)
	await game._wait(1.2)
	hero.model.move(0.0, true)
	if not game._skip:
		# Down it goes. By way of the cage.
		var cage := Vector3(-9.6, 17.6, -25.2)
		_shot(Vector3(4.0, 13.0, -4.0), Vector3(-15.0, 17.0, -25.0), 56.0, 60.0)
		_fly(remote, from + Vector3(3.4, -0.6, 0), cage, 1.0, 0.55, Vector3(0.4, 0.3, -2.6))
		await game._wait(0.55)
		Sfx.play_at("metal", cage, 1.4)
		Sfx.play_at("crash", cage, 0.6, 1.2)
		game.eye.shake(0.5)
		_fly(remote, cage, RoomChapter.REMOTE_DOWN, 3.5, 0.75, Vector3(0, 0.5, 0))
		await game._wait(0.75)
		Sfx.play_at("clunk", RoomChapter.REMOTE_DOWN, 1.0)
	game.put_remote_down()
	if not game._skip:
		await game._wait(0.5)
		await _it_smells_something(ham)
	if not game._skip:
		await _room_for_one_more(ham)
	_let_him_go()


## A throw without any physics.
func _fly(what: Node3D, from: Vector3, to: Vector3, high: float, seconds: float, turn: Vector3) -> void:
	var start := what.rotation
	_move(func(k: float) -> void:
		what.global_position = from.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k)
		what.rotation = start.lerp(turn, k), seconds, Tween.EASE_IN, Tween.TRANS_LINEAR)


func _it_smells_something(ham: Hamster) -> void:
	# Nothing. And then two eyes.
	var hole := Vector3(0.6, 11.0, -26.6)
	var dark := _darkness(hole + Vector3(0, -1.2, -1.3), Vector2(3.6, 4.4))
	_shot(Vector3(1.0, 11.7, -17.4), hole, 34.0)
	game._glide(Vector3(0.7, 11.3, -20.4), hole, 3.4, 32.0)
	await game._wait(1.0)
	if game._skip: return
	var eyes: Array[MeshInstance3D] = []
	for s: float in [-1.0, 1.0]:
		eyes.append(room_eye(hole + Vector3(s * 0.42 - 0.04, -0.55, -0.9)))
	Sfx.play_at("tink", hole, 0.7, 0.7)
	await game._wait(0.7)
	for e in eyes: e.scale.y = 0.08
	await game._wait(0.12)
	for e in eyes: e.scale.y = 1.0
	Sfx.play_at("sniff", hole, 1.3, 0.9)
	await game._wait(0.9)
	Sfx.play_at("sniff", hole, 1.3, 1.1)
	await game._wait(0.5)
	for e in eyes: e.queue_free()
	dark.queue_free()
	if game._skip: return
	# The lid has been open for a while. It just never had a reason.
	ham.visible = true
	ham.state = Hamster.State.WAIT
	ham.rig.cheeks = 0.8
	ham.rig.rear = 1.0
	ham.rotation.y = PI
	ham.global_position = HATCH + Vector3.DOWN * 5.6
	ham.reset_physics_interpolation()
	_shot(HATCH + Vector3(5.4, 3.4, 9.6), HATCH + Vector3(0, 0.6, 0), 42.0)
	create_tween().tween_property(ham, "global_position", HATCH + Vector3.DOWN * 2.5, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("hamster", HATCH, 0.9)
	await game._wait(1.0)
	if game._skip: return
	for i in 3:  # and it does not quite fit
		ham.rig.shiver = 1.0
		ham.rig.squash = 0.3 if i % 2 else -0.3
		Sfx.play_at("squeal", HATCH, 0.5, 0.8 + i * 0.15)
		game.eye.shake(0.15)
		await game._wait(0.42)
	ham.rig.shiver = 0.0
	Sfx.play_at("cork", HATCH, 1.3, 0.8)
	game.hero.model.set_mood(HeroModel.Mood.WORRIED, 6.0)
	ham.rig.squash = -0.35
	var top := HATCH + Vector3.DOWN * 2.5
	_move(func(k: float) -> void:
		ham.global_position = top.lerp(Hamster.DEN, k) + Vector3.UP * 7.0 * 4.0 * k * (1.0 - k)
		ham.rig.rotation.x = -k * TAU, 0.95, Tween.EASE_IN, Tween.TRANS_LINEAR)
	await game._wait(0.35)
	_shot(Hamster.DEN + Vector3(9.0, 1.1, 8.0), Hamster.DEN + Vector3(0, 2.4, 0), 48.0)
	await game._wait(0.6)
	ham.rig.rotation.x = 0.0
	ham.rig.rear = 0.0
	ham.rig.squash = 0.5
	ham.global_position = Hamster.DEN
	Sfx.play_at("slam", Hamster.DEN, 1.3, 0.7)
	game.eye.shake(1.0)
	Debris.puff(Hamster.DEN + Vector3.UP * 0.3, Color("d8c8a8"), 40, 0.14, 8.0, Vector3.UP * 2)
	for b in VoxelBody.loose_ones():
		if not b.freeze and b.global_position.distance_to(Hamster.DEN) < 26.0 and b.collision_layer != 0:
			b.sleeping = false
			b.linear_velocity.y += 5.0
	await game._wait(0.3)
	ham.rig.squash = 0.0
	await game._wait(0.7)


## An eye that is wide awake, with nobody around it.
func room_eye(at: Vector3) -> MeshInstance3D:
	var e := _ball_of(0.30, Color(1.0, 0.98, 0.9))
	var pupil := _ball_of(0.17, Color(0.02, 0.02, 0.02))
	pupil.position = Vector3(0, -0.03, 0.18)
	e.add_child(pupil)
	game.add_child(e)
	e.global_position = at
	return e


func _ball_of(radius: float, color: Color) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.material = _flat_color(color)
	e.mesh = ball
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return e


func _flat_color(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


## The inside of somebody's house, as long as he is not at the door.
func _darkness(at: Vector3, size: Vector2) -> MeshInstance3D:
	var e := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = _flat_color(Color(0.035, 0.022, 0.018))
	e.mesh = sheet
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(e)
	e.global_position = at
	return e


## A coin, a crayon, a seed. It is all the same to a hamster.
func _room_for_one_more(ham: Hamster) -> void:
	var seed_body := game.seed_body
	var spot := Hamster.DEN + Vector3(4.6, 0.32, 3.4)
	if seed_body.state == Seed.State.HELD:
		game.hero.has_seed = false
		game.hero.model.has_seed = false
	seed_body.state = Seed.State.STOLEN
	seed_body.carrier = null
	seed_body.visible = true
	seed_body._set_physics(false)
	seed_body.global_position = spot
	seed_body.reset_physics_interpolation()
	var way := (spot - ham.global_position) * Vector3(1, 0, 1)
	ham.rotation.y = atan2(-way.x, -way.z)
	ham.rig.cheeks = 0.3
	ham.rig.look_at_point = spot
	_shot(spot + Vector3(2.8, 1.5, 4.6), spot.lerp(ham.global_position, 0.4) + Vector3.UP * 1.4, 42.0)
	Sfx.play_at("sniff", spot, 1.2)
	create_tween().tween_property(ham, "global_position", spot - way.normalized() * 2.9 - Vector3.UP * spot.y, 0.9)
	ham.rig.speed = 4.0
	await game._wait(1.1)
	if game._skip: return
	ham.rig.stuffing = 1.0
	ham.rig.rear = 0.5
	ham.rig.jaw = 1.0
	await game._wait(0.45)
	seed_body.swallow()
	Sfx.play_at("nom", spot, 1.4)
	ham.rig.cheeks = 0.75
	ham.rig.jaw = 0.0
	await game._wait(0.5)
	ham.rig.stuffing = 0.0
	if game._skip: return
	# Up there somebody saw all of it.
	var him := game.hero.global_position
	_shot(him + Vector3(3.0, 1.2, 2.6), him + Vector3(0, 1.0, 0), 40.0)
	game.hero.model.panic = true
	game.hero.model.squash(0.4)
	Sfx.play("lose_seed", 0.8)
	await game._wait(1.0)
	if game._skip: return
	ham.rig.rear = 0.0
	ham.rig.cheeks = 1.0
	ham.rig.look_at_point = Vector3.INF
	ham.rotation.y = -2.75
	var face := ham.global_position + Vector3.UP * 3.3
	_shot(face + Vector3(5.4, -1.3, 12.0), face + Vector3.UP * 1.1, 42.0)
	game._glide(face + Vector3(4.7, -1.4, 10.2), face + Vector3.UP * 1.0, 2.6, 41.0)
	Sfx.play_at("hamster", face, 1.0, 0.8)
	game.hud.name_card(Story.HAMSTER, Story.HAMSTER_LINE, 2.4)
	await game._wait(2.6)
	ham.rig.rear = 0.0
	ham.rig.cheeks = 0.4


# --- 4. where popcorn cannot go ---------------------------------------------------------------------------

func into_the_ball() -> void:
	var ham := game.hamster
	game.start_film()
	_hold_him()
	var spot := game.room.nearest_walkable(Vector3(-12.0, 0, -4.0))
	ham.state = Hamster.State.WAIT
	ham._stars.visible = false
	ham.rig.belly_up = 0.0
	ham.rig.dizzy = 0.0
	ham.rig.squash = 0.0
	ham.global_position = spot + Vector3(9.0, 0, 5.0)
	ham.rotation.y = PI * 0.32
	ham.rig.angry = 1.0
	ham.reset_physics_interpolation()
	var ball := Hamster.make_ball()
	game.add_child(ball)
	ball.global_position = spot + Vector3.UP * Hamster.BALL
	_shot(spot + Vector3(5.0, 2.0, 11.6), spot + Vector3(2.4, 2.4, 0), 48.0)
	await game._wait(0.3)
	Sfx.play_at("grumble", ham.global_position, 1.0)
	game._say(Story.R_BALL)
	ham.rig.speed = 9.0
	_move(func(k: float) -> void:
		ham.global_position = (spot + Vector3(9.0, 0, 5.0)).lerp(spot, k) + Vector3.UP * 2.4 * 4.0 * maxf(k - 0.5, 0.0) * (1.0 - k) * 2.0
		ham._speed = 9.0, 1.1, Tween.EASE_IN, Tween.TRANS_SINE)
	await game._wait(1.15)
	ball.queue_free()
	ham.global_position = spot
	ham.get_in_ball()
	ham.state = Hamster.State.WAIT
	Sfx.play_at("clunk", spot + Vector3.UP * 3, 1.2, 1.3)
	Sfx.play_at("click", spot + Vector3.UP * 3, 1.2)
	game.eye.shake(0.3)
	create_tween().tween_property(ham, "rotation:y", PI * 1.06, 0.7).set_trans(Tween.TRANS_SINE)  # so there
	game._glide(spot + Vector3(2.4, 1.8, 8.6), spot + Vector3(0, 2.7, 0), 1.6, 42.0)
	await game._read()
	_let_him_go()


# --- losing is a place ------------------------------------------------------------------------------------

## In he goes. And out again.
func not_breakfast() -> void:
	var ham := game.hamster
	var hero := game.hero
	game.start_film()
	_hold_him()
	await game.hud.fade(true, 0.25)
	if game.pocket.inside:
		game.pocket._spit_out(Vector3.UP * 3.0)
	var spot := game.room.nearest_walkable(Vector3(-6.0, 0, 9.0))
	var way := Vector3(0.62, 0, 0.78)
	ham.global_position = spot
	ham.rotation.y = atan2(-way.x, -way.z)
	ham.state = Hamster.State.WAIT
	ham._stars.visible = false
	ham.rig.belly_up = 0.0
	ham.rig.dizzy = 0.0
	ham.rig.shiver = 0.0
	ham.rig.angry = 0.0
	ham.rig.rear = 0.7
	ham.rig.stuffing = 1.0
	ham.rig.jaw = 1.0
	ham.rig.cheeks = 0.4
	ham.rig.look_at_point = Vector3.INF
	ham.reset_physics_interpolation()
	_clear_the_stage(spot + Vector3(4, 0, 5), 11.0)
	hero.model.visible = true
	hero.model.panic = true
	hero.model.move(9.0, true)
	hero.model.top_level = true
	_out = 1.15
	_eaten = ham
	var face := spot + Vector3.UP * 3.2
	_shot(face + Vector3(9.6, -0.8, 6.0), face + Vector3(0.4, -0.3, 0.9), 42.0)
	game._glide(face + Vector3(8.8, -1.0, 5.6), face + Vector3(0.4, -0.3, 0.9), 3.0, 41.0)
	game.hud.fade(false, 0.25)
	await game._wait(0.35)
	for i in 3:  # only his legs are still outside
		Sfx.play_at("nom", face, 0.9, 1.0 + i * 0.1)
		ham.rig.squash = 0.2
		_move(func(k: float) -> void: _out = 1.15 - 0.55 * (i + k), 0.12)
		await game._wait(0.16)
		ham.rig.squash = 0.0
		await game._wait(0.26)
	hero.model.visible = false
	_eaten = null
	ham.rig.stuffing = 0.0
	ham.rig.jaw = 0.0
	ham.rig.cheeks = 1.0
	if not game._skip:
		await game._wait(0.6)
		ham.rig.eyes_open = 0.45
		game._say(Story.R_SPAT)
		await game._wait(1.1)
	# Back to sender.
	ham.rig.jaw = 1.0
	ham.rig.squash = 0.4
	ham.rig.cheeks = 0.2
	hero.model.visible = true
	Sfx.play_at("spit", face, 1.4, 0.6)
	var from := ham.rig.mouth.global_position
	_move(func(k: float) -> void:
		hero.model.global_transform = Transform3D(Basis.from_euler(Vector3(k * 11.0, 0.8, k * 4.0)), from.lerp(UNDER, k) + Vector3.UP * 3.4 * 4.0 * k * (1.0 - k)), 0.75, Tween.EASE_IN, Tween.TRANS_LINEAR)
	await game._wait(0.2)
	ham.rig.squash = 0.0
	await game._wait(0.55)
	hero.model.visible = false
	Sfx.play_at("slam", UNDER, 0.7, 1.2)
	Debris.puff(UNDER, Color("cfc8bc"), 24, 0.14, 4.0, Vector3.UP * 2.0)
	ham.rig.jaw = 0.0
	Sfx.play_at("grumble", face, 0.8, 1.2)
	if not game._skip:
		await game._read()
	await game.hud.fade(true, 0.4)
	ham.rig.eyes_open = 1.0
	hero.model.top_level = false
	hero.model.transform = Transform3D.IDENTITY
	hero.model.panic = false
	hero.model.visible = true
	_let_him_go()


# --- 5. enough --------------------------------------------------------------------------------------------

## One last deep breath. This time there is nothing to hold on to.
func one_more() -> void:
	var ham := game.hamster
	var hero := game.hero
	game.start_film()
	_hold_him()
	if game.pocket.inside:
		game.pocket._spit_out(Vector3.UP * 3.0)
	var spot := game.room.nearest_walkable(RoomChapter.FALLS_ASLEEP)
	ham.global_position = spot
	ham.rotation.y = PI * 0.5
	ham.state = Hamster.State.WAIT
	ham._stars.visible = false
	ham.rig.belly_up = 0.0
	ham.rig.dizzy = 0.0
	ham.rig.angry = 1.0
	ham.rig.jaw = 1.0
	ham.rig.shiver = 0.6
	ham.rig.cheeks = 0.3
	ham.reset_physics_interpolation()
	var from := spot + Vector3(-9.0, 0.02, 1.0)
	_clear_the_stage(spot + Vector3(-5, 0, 4), 9.0)
	ham.rig.look_at_point = from + Vector3.UP
	hero.place(from, -PI * 0.5)
	hero.model.rotation = Vector3(0, -PI * 0.4, 0)
	hero.model.panic = true
	hero.model.move(9.0, true)  # he runs, but not fast enough
	_shot(spot + Vector3(-5.4, 1.8, 10.4), spot + Vector3(-4.0, 1.9, 0.4), 44.0)
	Sfx.play_at("inhale", spot, 1.5)
	hero.model.rotation.y = PI * 0.5
	for i in 10:
		if game._skip:
			break
		var at := from + Vector3(randf_range(-5, 0), randf_range(0.5, 4), randf_range(-2, 2))
		Debris.puff(at, Color.WHITE, 2, 0.08, 0.6, (spot + Vector3(-2, 2, 0) - at) * 1.6)
		hero.global_position += Vector3(0.18, 0, 0)
		await game._wait(0.12)
	hero.model.hanging = true
	hero.model.move(0.0, false)
	var here := hero.global_position
	_move(func(k: float) -> void:
		hero.global_position = here.lerp(ham.rig.mouth.global_position - Vector3.UP * 0.8, k) + Vector3.UP * sin(k * PI) * 0.8
		hero.model.rotation.z = k * 5.0, 0.55, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.55)
	hero.model.visible = false
	hero.model.hanging = false
	hero.model.rotation = Vector3.ZERO
	ham.rig.jaw = 0.0
	ham.rig.shiver = 0.0
	ham.rig.cheeks = 1.0
	ham.rig.squash = -0.2
	Sfx.play_at("nom", spot, 1.6, 0.8)
	game.eye.shake(0.4)
	_shot(spot + Vector3(-9.6, 1.9, 2.6), spot + Vector3(0, 2.1, 0), 42.0)
	if not game._skip:
		await _line(Story.R_ONE_MORE)
	await game.hud.fade(true, 0.3)
	hero.model.visible = true
	_let_him_go()


## It has eaten a seed, a crayon, seven kernels and an avocado. Something had to give.
func too_much() -> void:
	var ham := game.hamster
	var hero := game.hero
	game.start_film()
	_hold_him()
	var spot := game.room.nearest_walkable(RoomChapter.FALLS_ASLEEP)
	hero.model.visible = false
	if game.pocket.inside:
		game.pocket._spit_out(Vector3.UP * 3.0)
	ham.visible = true
	ham.state = Hamster.State.WAIT
	ham._stars.visible = false
	ham.rig.belly_up = 0.0
	ham.rig.dizzy = 0.0
	ham.rig.jaw = 0.0
	ham.rig.look_at_point = Vector3.INF
	ham.global_position = spot
	ham.rotation.y = PI * 0.92
	ham.rig.puff = 0.0
	ham.rig.angry = 0.0
	ham.rig.cheeks = 1.0
	ham.rig.hug = 1.0
	ham.rig.bulge = 1.0
	ham.rig.shiver = 1.0
	ham.rig.rear = 0.15
	ham.reset_physics_interpolation()
	_clear_the_stage(spot + Vector3(0, 0, 6), 9.0)
	var face := spot + Vector3.UP * 2.4
	_shot(face + Vector3(1.6, -0.6, 11.0), face, 44.0)
	game._glide(face + Vector3(1.0, -0.5, 8.8), face, 2.2, 42.0)
	game.hud.fade(false, 0.25)
	for i in 9:
		Sfx.play_at("tick", face, 1.0, 1.0 + i * 0.14)
		await game._wait(maxf(0.30 - i * 0.028, 0.07))
	# Every kernel at once.
	Sfx.play_at("blast", face, 1.4, 0.8)
	Sfx.play_at("pop", face, 1.5, 0.5)
	Sfx.play_at("crash", face, 0.8, 1.3)
	game.hud.blink(Color(1.0, 0.98, 0.90), 0.5)
	game.eye.shake(1.0)
	ham.rig.flash(1.0)
	game.popcorn_everywhere(spot)
	ham.rig.hug = 0.0
	ham.rig.bulge = 0.0
	ham.rig.shiver = 0.0
	ham.rig.belly_up = 1.0
	ham.rig.dizzy = 1.0
	ham.rig.cheeks = 0.1
	_shot(spot + Vector3(-14.0, 4.4, -4.0), spot + Vector3(0, 4.0, 0), 54.0)
	hero.model.visible = true
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.panic = false
	game.seed_body.hold()
	var land := spot + Vector3(4.6, 0.02, 4.4)
	hero.model.rotation = Vector3(0, PI * 1.1, 0)
	_move(func(k: float) -> void:
		hero.global_position = (spot + Vector3.UP * 3.0).lerp(land, k) + Vector3.UP * 6.0 * 4.0 * k * (1.0 - k)
		hero.model.rotation.x = k * TAU, 1.3, Tween.EASE_IN, Tween.TRANS_LINEAR)
	await game._wait(1.3)
	hero.global_position = land
	hero._facing = PI * 1.1
	hero.model.rotation = Vector3(0, PI * 1.1, 0)
	hero.model.squash(0.45)
	Sfx.play_at("land", land, 1.0)
	if not game._skip:
		await game._wait(0.9)
	ham.rig.belly_up = 0.0
	ham.rig.dizzy = 0.0
	ham.global_position = spot
	ham._go(Hamster.State.SLEEP)
	ham.rig.cheeks = 0.55
	if not game._skip:
		_shot(spot + Vector3(5.4, 1.5, 9.6), spot + Vector3(1.6, 1.3, 0.6), 42.0)
		game._glide(spot + Vector3(5.0, 1.5, 9.4), spot + Vector3(2.5, 1.2, 1.4), 7.0, 40.0)
		Sfx.play_at("yawn", face, 0.7, 1.5)
		hero.model.set_mood(HeroModel.Mood.HAPPY, 3.0)
		await _line(Story.R_BREAKFAST[0])
	if not game._skip:
		await _line(Story.R_BREAKFAST[1])
	_let_him_go()


# --- 6. through the door ----------------------------------------------------------------------------------------

func through_the_door() -> void:
	var film := LandingFilm.new()
	film.game = game
	film.films = self
	add_child(film)
	await film.play()
	film.queue_free()
