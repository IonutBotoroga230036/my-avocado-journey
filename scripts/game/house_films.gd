class_name HouseFilms
extends Node
## Everything in chapter 4 that plays by itself: two halves at a gate, a vacuum with loose eyes, a
## mirror, and somebody who comes home at four.

const HALL := House.HALL
const LOW := House.PLATFORM
const EAST := -PI * 0.5  ## which way he looks
const WEST := PI * 0.5
const SOUTH := PI
const GRIPS := {  ## where the fingers point, and where the palm looks. See opening_film.gd
	"tray": [Vector3(0.22, 0.05, 1.0), Vector3(0.0, 1.0, -0.05)]}

static var only := ""  ## for tests: just this film

var game: HouseChapter
var kid: Kid

var _held := []
var _hidden := []
var _made: Array[Node] = []
var _pair: Node3D
var _claps: Array[HugPose] = []
var _bright := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if kid == null:
		return
	kid.step(delta)
	for h: Array in _held:
		(h[0] as Node3D).global_transform = Transform3D(h[2], kid.palm_place(h[1]) + h[3])


# --- helpers ----------------------------------------------------------------------------------------

func _shot(from: Vector3, look: Vector3, fov := 45.0, sharp := 0.0) -> void:
	game._camera(from, look, fov)
	game._focus(sharp if sharp > 0.0 else from.distance_to(look))
	for b in VoxelBody.loose_ones():
		if b.visible and (b.near(from, 0.9) or b.near(from.move_toward(look, 1.8), 0.5)):
			b.visible = false
			_hidden.append(b)


func _clear_the_stage(middle: Vector3, wide: float) -> void:
	for b in VoxelBody.loose_ones():
		var to := b.global_position - middle
		if b.visible and Vector2(to.x, to.z).length() < wide and absf(to.y) < 6.0:
			b.visible = false
			_hidden.append(b)


## The afternoon sun is beautiful, and far too bright for somebody with a face like that.
func _sun(share: float) -> void:
	var sun := game.house.get_node("Light/Sun") as Light3D
	if _bright < 0.0:
		_bright = sun.light_energy
	sun.light_energy = _bright * share


func finish() -> void:
	_sun(1.0)
	for b: Variant in _hidden:
		if is_instance_valid(b):
			(b as Node3D).visible = true
	_hidden.clear()
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_pair = null
	_held.clear()
	if kid:
		kid.queue_free()
		kid = null
	Engine.time_scale = 1.0
	game._focus(0.0)
	game.hud.say("")
	var other := game.hug.other
	for h: HeroModel in [game.hero.model, other.model]:
		h.visible = true
		h.rotation = Vector3.ZERO
		h.position = Vector3.ZERO
		h.panic = false
		h.hanging = false
		h.pose.point[0] = Vector3.ZERO
		h.pose.point[1] = Vector3.ZERO
	other.model.spoon_in_hand = false
	other.set_physics_process(true)
	game.hero.set_physics_process(true)
	game.hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


## Both of them listen to the film now.
func _action() -> void:
	game.start_film()
	var other := game.hug.other
	if other.state == OtherHalf.State.GONE and game.vacuum.stage < 3:
		other.appear(game.hero.global_position, Vector3.ZERO)
	_hold_still()


func _hold_still() -> void:
	game.hero.model.charge = 0.0
	for who: CharacterBody3D in [game.hero, game.hug.other]:
		who.set_physics_process(false)
		who.velocity = Vector3.ZERO


func _place(who: Node3D, at: Vector3, yaw: float) -> void:
	who.global_position = at
	who.reset_physics_interpolation()
	var m := _model(who)
	m.rotation = Vector3(0, yaw, 0)
	m.position = Vector3.ZERO
	m.move(0.0, true)
	m.visible = true


func _model(who: Node3D) -> HeroModel:
	return (who as Avocado).model if who is Avocado else (who as OtherHalf).model


func _line(text: String, who := "") -> void:
	game._say(text, who)
	await game._read()


func _other_says(text: String) -> void:
	game.hug.other.model.squash(-0.07)
	await _line(text, Story.other_name())


func _robot_says(text: String) -> void:
	game.vacuum.rig.shake_eyes(7.0)
	await _line(text, Story.DUSTIN)


func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	what.call(0.0)
	var t := create_tween()
	t.tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)
	return t


func _walk(who: Node3D, to: Vector3, seconds: float) -> void:
	var from := who.global_position
	var m := _model(who)
	var way := to - from
	m.rotation.y = atan2(-way.x, -way.z)
	m.move(way.length() / maxf(seconds, 0.05), true)
	_move(func(k: float) -> void: who.global_position = from.lerp(to, k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_SINE).tween_callback(func() -> void: m.move(0.0, true))


func _turn(who: Node3D, yaw: float, seconds := 0.35) -> void:
	var m := _model(who)
	var from := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = lerp_angle(from, yaw, k), seconds)


## No.
func _shake_head(who: Node3D) -> void:
	var m := _model(who)
	var yaw := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = yaw + 0.35 * sin(k * TAU * 2.0) * (1.0 - k * 0.5), 0.8, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


## His arm with the spoon: from here to there. -z is in front of him.
func _spoon(from: Vector3, to: Vector3, seconds: float) -> void:
	var m := game.hug.other.model
	m.spoon_in_hand = true
	_move(func(k: float) -> void:
		var way := from.slerp(to, k)
		m.pose.point[0] = way.normalized()
		m.point_spoon(way), seconds)


func _spoon_away() -> void:
	var m := game.hug.other.model
	m.spoon_in_hand = false
	m.pose.point[0] = Vector3.ZERO


## Two halves, one avocado. Nobody can tell that there was ever a knife.
func _together(at: Vector3, yaw: float) -> Node3D:
	_pair = Node3D.new()
	game.add_child(_pair)
	_made.append(_pair)
	_pair.global_position = at + Vector3.UP * 0.98
	_pair.rotation.y = yaw
	game.hero.model.visible = false
	game.hug.other.model.visible = false
	_claps.clear()
	for i in 2:
		var h := HeroModel.new()
		h.is_the_other = i == 1
		h.spooned = i == 1
		_pair.add_child(h)
		h.position = Vector3(0.105 if i == 0 else -0.105, -0.98, 0)
		h.basis = Basis(Vector3.UP, PI * 0.5 if i == 0 else -PI * 0.5) * Basis(Vector3.RIGHT, -0.10)
		h.has_seed = i == 0
		if i == 1:
			h.dress_as_the_other()
			h.has_spoon = false
		h.set_mood(HeroModel.Mood.HAPPY, 9.0)
		var arms := HugPose.new()
		arms.brotherly = true
		_claps.append(arms)
		h._skeleton.add_child(arms)
		h.move(0.0, true)
		h.squash(0.2)
	Sfx.play("squish", 0.7, 0.9)
	Sfx.play("heart", 0.9)
	Debris.puff(at + Vector3.UP * 1.9, Color("f08ca0"), 10, 0.10, 2.2, Vector3.UP * 3.0)
	_clap_them()
	return _pair


## Twice on the back, the way brothers do it.
func _clap_them() -> void:
	for i in 2:
		await game._wait(0.35)
		if _claps.is_empty() or not is_instance_valid(_claps[i]):
			return
		var arm := _claps[i]
		_move(func(k: float) -> void:
			if is_instance_valid(arm):
				arm.pat = sin(k * PI), 0.30, Tween.EASE_IN, Tween.TRANS_LINEAR)
		await game._wait(0.27)
		Sfx.play("land", 0.8, 0.75)


# --- half past three --------------------------------------------------------------------------------------

func opening() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var gate := Vector3(-93.0, 0, -24.4)
	for p in game.pins:  # not yet
		p.visible = false
	_place(hero, gate + Vector3(0, 0, -1.0), WEST)
	_place(other, gate + Vector3(0, 0, 1.1), WEST)
	game.vacuum.put(HouseChapter.DOCK, -PI * 0.5)
	# Two small ones, and a very big gate.
	_shot(gate + Vector3(9.6, 1.5, 4.4), gate + Vector3(-1.0, 3.4, 0.2), 46.0, 60.0)
	game._glide(gate + Vector3(6.4, 1.2, 2.6), gate + Vector3(-1.0, 2.2, 0.1), 6.0, 42.0)
	await game.hud.fade(false, 0.9, Color(1.0, 0.97, 0.86))
	await game._wait(0.3)
	await _line(Story.R_TALK)
	if game._skip: return
	# From the other side of the bars.
	_sun(0.55)
	_place(hero, gate + Vector3(1.5, 0, -1.0), WEST)
	_place(other, gate + Vector3(1.5, 0, 1.1), WEST)
	_shot(Vector3(-96.12, 1.45, -24.46), gate + Vector3(1.5, 1.0, 0.05), 40.0)
	game._glide(Vector3(-95.85, 1.40, -24.46), gate + Vector3(1.5, 1.0, 0.05), 7.0, 40.0)
	await game._wait(0.5)
	_turn(other, WEST - 0.7)
	await _other_says(Story.O_OPEN[0])
	if game._skip: return
	_shake_head(hero)
	await game._wait(0.8)
	await _other_says(Story.O_OPEN[1])
	if game._skip: return
	# He was here first.
	var post := Vector3(-94.9, 3.0, -18.4)
	var paint := MeshInstance3D.new()
	paint.mesh = VoxelMesher.whole_mesh(_arrow(), 0.10, Vector3(-9, -9, 0) * 0.10)
	paint.material_override = VoxelBody.MATERIAL
	game.add_child(paint)
	_made.append(paint)
	paint.position = post + Vector3(0.02, 0, 0)
	paint.rotation = Vector3(0, PI * 0.5, 0)
	_place(other, Vector3(-92.6, 0, -19.6), WEST - 0.6)
	_shot(Vector3(-89.4, 1.5, -16.6), Vector3(-94.0, 1.9, -19.2), 40.0, 20.0)
	_spoon(Vector3(-0.3, -0.3, -0.4), Vector3(-0.35, 0.75, -0.8), 0.5)
	await _other_says(Story.O_OPEN[2])
	if game._skip: return
	_spoon_away()
	# The way out.
	_sun(1.0)
	_shot(Vector3(-93.6, 2.4, -24.46), Vector3(-106.0, -5.0, -24.2), 58.0, 60.0)
	game._glide(Vector3(-95.8, 3.4, -24.46), Vector3(-108.0, -12.0, -22.6), 4.6, 66.0)
	await _line(Story.O_OPEN[3], Story.other_name())
	if game._skip: return
	# What somebody does who has waited since Wednesday.
	for p in game.pins:
		p.visible = true
	_place(hero, HouseChapter.START + Vector3(0, -0.05, 0), WEST)
	_place(other, HouseChapter.START + Vector3(-0.2, -0.05, 2.0), WEST)
	_shot(Vector3(-93.0, 1.0, -17.4), Vector3(-84.0, 3.4, -19.2), 52.0, 70.0)
	game._glide(Vector3(-92.6, 1.9, -13.4), Vector3(-82.0, 2.4, -19.6), 3.6, 48.0)
	await _line(Story.O_OPEN[4], Story.other_name())
	if game._skip: return
	var pair := HouseChapter.START + Vector3(-0.1, 1.0, 1.0)
	_sun(0.5)
	_shot(pair + Vector3(-4.4, 0.1, 0.6), pair, 36.0)
	game._glide(pair + Vector3(-3.4, 0.05, 0.4), pair, 5.0, 34.0)
	await _other_says(Story.O_OPEN[5])
	if game._skip: return
	game.hud.say("")
	_turn(hero, SOUTH, 0.4)
	await game._wait(0.3)
	_turn(other, 0.0, 0.4)
	await game._wait(0.9)
	hero.model.squash(-0.2)
	Sfx.play("ding", 0.5, 1.4)
	await game._wait(0.5)


## Guacamole is a very good paint.
func _arrow() -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(18, 18, 1), VoxelGrid.make_palette({1: Color8(136, 176, 66), 2: Color8(104, 146, 48)}))
	for y in 18:
		for x in 18:
			var on := (absi(x - 9) < 2 and y > 5) or (y <= 8 and y >= 1 and absi(x - 9) <= y - 1 and absi(x - 9) > y - 5)
			if on and randf() < 0.93:
				g.cells[g.index(x, y, 0)] = 1 if randf() < 0.7 else 2
	return g


# --- he only wants to clean ------------------------------------------------------------------------------------

func dustin_wakes_up() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	_place(hero, Vector3(-86.4, 0, -18.0), EAST)
	_place(other, Vector3(-86.2, 0, -16.0), EAST)
	v.put(HouseChapter.DOCK, -PI * 0.5)
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.OFF
	var shards: Array[MeshInstance3D] = []
	for i in 5:  # something has to be left for him
		var g := VoxelGrid.load_vox("res://assets/props/house/%s.vox" % ["vase_a", "vase_c", "vase_b"][i % 3])
		var shard := MeshInstance3D.new()
		shard.mesh = VoxelMesher.whole_mesh(g, 0.022, Vector3(g.nx, 0, g.nz) * -0.011)
		shard.material_override = VoxelBody.PROP_MATERIAL
		shard.position = Vector3(-74.6 + i * 0.9, 0.24, -20.6 + (i % 2) * 1.6)
		shard.rotation = Vector3(1.4, i, 0.3)
		game.add_child(shard)
		_made.append(shard)
		shards.append(shard)
	# It is dark under that table.
	_shot(Vector3(-79.4, 1.0, -18.6), Vector3(-72.4, 1.6, -26.0), 42.0, 30.0)
	game._glide(Vector3(-77.6, 1.1, -19.8), Vector3(-72.2, 1.5, -26.0), 3.0, 38.0)
	Sfx.music(false)
	await game._wait(0.9)
	if game._skip: return
	v.rig.mood = VacuumRig.BLUE
	Sfx.play_at("boot", v.global_position, 1.2)
	await game._wait(0.9)
	if game._skip: return
	_shot(Vector3(-73.0, 3.9, -15.6), Vector3(-72.0, 1.5, -23.6), 40.0)
	v.rig.shake_eyes(30.0)
	v.rig.whiskers = 14.0
	var from := v.global_position
	_move(func(k: float) -> void: v.global_position = from + Vector3(0, 0, 2.6 * k), 1.6)
	await _robot_says(Story.V_START[0])
	if game._skip: return
	# Thank you.
	_shot(Vector3(-78.8, 4.4, -15.4), Vector3(-73.0, 0.8, -21.4), 44.0)
	var here := v.global_position
	_move(func(k: float) -> void:
		v.global_position = here.lerp(Vector3(-72.4, 0, -21.4), k)
		v.rotation.y = lerp_angle(-PI * 0.5, -PI * 0.86, k)
		v.rig.whiskers = 26.0, 1.0, Tween.EASE_IN_OUT)
	for shard in shards:
		var at := shard.position
		var t := create_tween()
		t.tween_interval(randf_range(0.2, 0.8))
		t.tween_method(func(k: float) -> void: shard.position = at.lerp(v.nose(), k * k), 0.0, 1.0, 0.28)
		t.tween_callback(func() -> void:
			shard.visible = false
			Sfx.play_at("tock", v.nose(), 0.6, randf_range(1.2, 1.7)))
	await game._wait(1.1)
	await _robot_says(Story.V_START[1])
	if game._skip: return
	# These two should have left by now.
	_shot(Vector3(-82.6, 1.2, -17.4), Vector3(-86.4, 1.0, -17.0), 38.0)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 4.0)
	await _other_says(Story.O_OH_NO[0])
	if game._skip: return
	var eye := v.rig.eye_place()
	v.rotation.y = -PI * 0.86
	_shot(Vector3(-81.4, 3.4, -16.8), Vector3(-73.4, 1.4, -21.2), 36.0)
	v.rig.whiskers = 6.0
	_move(func(k: float) -> void: v.rotation.y = lerp_angle(-PI * 0.86, PI * 1.13, k), 1.0)
	await game._wait(0.9)
	v.rig.shake_eyes(24.0)
	v.rig.mood = VacuumRig.WHITE
	eye = v.rig.eye_place()
	game._glide(eye + Vector3(-5.0, 1.3, 1.3), eye + Vector3(0.6, -0.5, 0), 1.6, 36.0)
	game.hud.name_card(Story.DUSTIN, Story.DUSTIN_LINE, 2.8, 0.22)
	await _robot_says(Story.V_START[2])
	if game._skip: return
	_shot(Vector3(-83.2, 1.4, -16.0), Vector3(-86.4, 1.0, -17.0), 34.0)
	other.model.panic = true
	hero.model.panic = true
	await _other_says(Story.O_OH_NO[1])


# --- some of us are very flat ------------------------------------------------------------------------------------

func door_falls_shut() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	var in_ := HouseChapter.BATH_IN
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.RED
	v.rig.whiskers = 26.0
	v.put(Vector3(-88.8, 0, -17.5), -PI * 0.5)
	game.house.turn_bath_door(1.0)
	_place(hero, in_ + Vector3(-2.6, 0, 1.0), SOUTH)
	_place(other, in_ + Vector3(-1.0, 0, 2.6), SOUTH)
	_shot(Vector3(-91.2, 1.5, 9.4), Vector3(-90.2, 2.9, -6.0), 52.0, 40.0)
	_walk(hero, in_ + Vector3(-3.4, 0, 5.4), 0.7)
	_walk(other, in_ + Vector3(-1.4, 0, 6.0), 0.7)
	var from := v.global_position
	_move(func(k: float) -> void: v.global_position = from.lerp(Vector3(-88.8, 0, -10.6), k), 0.62, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.60)
	Sfx.play_at("clunk", in_ + Vector3(0, 1, -4), 1.2, 0.7)
	game.eye.shake(0.4)
	v.rig.shake_eyes(40.0)
	game.house.turn_bath_door(0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await game._wait(0.22)
	Sfx.play_at("door", in_ + Vector3(0, 6, -4), 1.4, 0.8)
	Sfx.play("slam", 0.7, 0.8)
	game.eye.shake(0.7)
	_turn(hero, 0.0)
	_turn(other, 0.0)
	await game._wait(0.8)
	if game._skip:
		game.house.turn_bath_door(0.0)
		v.go(Vacuum.State.CIRCLE)
		return
	v.go(Vacuum.State.CIRCLE)
	var pair := in_ + Vector3(-2.4, 1.0, 5.7)
	_shot(pair + Vector3(0.9, 0.2, -4.0), pair, 38.0)
	await _other_says(Story.O_DOORSTEP[0])
	if game._skip: return
	_turn(other, atan2(1.0, 0.3), 0.4)
	await _other_says(Story.O_DOORSTEP[1])


# --- in the mirror ------------------------------------------------------------------------------------------------

func the_mirror() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var spot := Vector3(-117.0, House.SHELF, 21.2)
	game.house.mirror.on = true
	hero.model.set_brown(0.36)
	hug_dirt(0.0)
	_place(hero, spot + Vector3(0, 0, -3.6), SOUTH)
	_place(other, spot + Vector3(1.0, -30.0, 0), SOUTH)
	Sfx.tune("music_home")
	_shot(spot + Vector3(1.0, 3.3, -7.8), spot + Vector3(-0.1, 1.2, 3.2), 40.0, 60.0)
	game._glide(spot + Vector3(0.7, 2.7, -5.8), spot + Vector3(-0.1, 1.1, 3.2), 5.0, 36.0)
	_walk(hero, spot, 2.2)
	await game._wait(0.6)
	await _line(Story.R_MIRROR)
	if game._skip: return
	# So that is what everybody else has been looking at.
	_shot(spot + Vector3(0.95, 1.55, -1.6), spot + Vector3(-0.35, 0.95, 5.2), 34.0, 60.0)
	game._glide(spot + Vector3(0.80, 1.50, -1.2), spot + Vector3(-0.25, 1.0, 5.2), 7.0, 28.0)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 6.0)
	await game._wait(0.7)
	_move(func(k: float) -> void: hero.model.pose.point[0] = Vector3(0.55, 0.25, -0.75) * k, 0.6)
	await game._wait(0.9)
	Sfx.play_at("squeak", spot, 0.4, 1.5)
	_move(func(k: float) -> void: hero.model.pose.point[0] = Vector3(0.55 - 0.4 * k, 0.25 + 0.4 * k, -0.75), 0.5)
	await game._wait(0.9)
	if game._skip: return
	# He is not alone in there.
	_shot(spot + Vector3(0.9, 3.0, -4.8), spot + Vector3(0.55, 1.1, 3.6), 36.0, 60.0)
	_place(other, spot + Vector3(1.3, 0, -1.6), SOUTH)
	_walk(other, spot + Vector3(1.25, 0, 0.1), 0.8)
	_move(func(k: float) -> void: hero.model.pose.point[0] = Vector3(0.15, 0.65, -0.75) * (1.0 - k), 0.5)
	await game._wait(0.8)
	await _other_says(Story.O_MIRROR[0])
	if game._skip: return
	_turn(hero, SOUTH + 0.8)
	await _other_says(Story.O_MIRROR[1])
	if game._skip: return
	await game._wait(0.3)
	# And then you can't see it.
	_together(spot + Vector3(0.45, 0, 0.2), PI * 0.5)
	_shot(spot + Vector3(1.0, 3.0, -4.6), spot + Vector3(0.45, 1.05, 3.6), 36.0, 60.0)
	game._glide(spot + Vector3(1.1, 2.5, -2.6), spot + Vector3(0.40, 1.0, 5.0), 5.0, 26.0)
	await game._wait(0.5)
	await _line(Story.O_MIRROR[2], Story.other_name())
	await game._wait(0.9)


func hug_dirt(amount: float) -> void:
	game.hug.set_dirt(game.trail.color, amount)


# --- white ----------------------------------------------------------------------------------------------------------

func white_as_snow() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var at := Vector3(-117.4, House.SHELF, 11.0)
	_place(hero, at + Vector3(0.2, 0, 4.6), 0.0)
	_place(other, at + Vector3(0.3, 0, 6.6), 0.0)
	_shot(Vector3(-104.6, 13.2, 6.0), at + Vector3(0.4, 1.6, 1.2), 46.0, 60.0)
	var bang := _snow(at + Vector3(0.4, 2.2, 0), Vector3(0.8, 1.6, 0.8), 420, 2.2)
	bang.one_shot = true
	bang.explosiveness = 0.92
	bang.direction = Vector3(0.7, 0.6, 0)
	bang.spread = 100.0
	bang.initial_velocity_min = 2.0
	bang.initial_velocity_max = 11.0
	bang.damping_min = 3.0
	bang.damping_max = 6.0
	Sfx.play_at("glass", at, 0.8)
	await game._wait(0.75)
	game.hud.blink(Color(1.0, 0.99, 0.97, 0.85), 1.2)
	game.pour_powder()
	hug_dirt(1.0)
	game.trail.color = HouseChapter.POWDER
	hug_dirt(1.0)
	_shot(Vector3(-93.0, 9.0, -1.6), Vector3(-108.0, 3.6, 8.0), 58.0, 70.0)
	game._glide(Vector3(-93.0, 6.2, -1.2), Vector3(-108.0, 2.2, 7.0), 3.2, 56.0)
	_snow(Vector3(-103.0, 15.0, 6.0), Vector3(13.0, 7.0, 10.0), 900, 5.0).preprocess = 3.0
	await game._wait(2.7)
	if game._skip: return
	# The captain stays on board.
	var duck := game.house.body("Duck")
	_shot(at + Vector3(4.8, 2.3, -1.2), at + Vector3(-0.6, 1.75, -3.8), 36.0)
	_snow_on(duck)
	_snow(duck.global_position + Vector3(0.6, 4.0, 0.4), Vector3(3.0, 0.5, 3.0), 60, 3.0).preprocess = 2.0
	await game._wait(0.5)
	Sfx.play_at("squeak", duck.global_position, 0.9, 0.7)
	game._speaking = duck
	await _line(Story.DUCK_OUCH[0], Story.DUCK)


## Slow, thick flakes of baby powder.
func _snow(at: Vector3, wide: Vector3, many: int, seconds: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = many
	p.lifetime = seconds
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = wide
	p.gravity = Vector3(0, -2.6, 0)
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.6
	p.spread = 180.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.11
	var white := StandardMaterial3D.new()
	white.albedo_color = HouseChapter.POWDER
	white.roughness = 1.0
	box.material = white
	p.mesh = box
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	game.add_child(p)
	_made.append(p)
	return p


## White on top, wherever the snow could reach.
func _snow_on(b: VoxelBody) -> void:
	if b.has_meta("snow"):
		return
	b.set_meta("snow", true)
	var g := b.grid
	var white := VoxelGrid.create(Vector3i(g.nx, g.ny + 2, g.nz), VoxelGrid.make_palette({1: Color8(250, 249, 246), 2: Color8(232, 230, 226)}))
	for z in g.nz:
		for x in g.nx:
			for y in range(g.ny - 1, -1, -1):
				if g.cells[g.index(x, y, z)] != 0:
					if randf() < 0.94:
						white.cells[white.index(x, y + 1, z)] = 1
						if randf() < 0.45:
							white.cells[white.index(x, y + 2, z)] = 2
					break
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(white, b.voxel, b.origin)
	mi.material_override = VoxelBody.MATERIAL
	b.add_child(mi)


# --- around and around ------------------------------------------------------------------------------------------------

func he_waits_outside() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	var in_ := HouseChapter.BATH_IN
	_place(hero, in_ + Vector3(-1.2, 0, 3.0), 0.0)
	_place(other, in_ + Vector3(1.0, 0, 3.4), 0.0)
	v.stage = 1
	v.in_reach = false
	v.put(Vector3(-74.0, 0, -12.8), PI)
	v.go(Vacuum.State.CIRCLE)
	v._round = 1  # right past the door
	_shot(in_ + Vector3(0.6, 2.3, 8.0), in_ + Vector3(0.2, 1.6, -8.0), 44.0, 60.0)
	game._glide(in_ + Vector3(0.5, 2.1, 6.6), in_ + Vector3(0.2, 1.7, -8.0), 5.0, 42.0)
	await game._wait(0.5)
	await _other_says(Story.O_OUTSIDE[0])
	if game._skip: return
	_shot(Vector3(-71.0, 12.0, -10.4), Vector3(-93.0, 2.2, -22.0), 50.0, 90.0)
	game._glide(Vector3(-78.0, 10.6, -11.0), Vector3(-95.0, 2.6, -24.0), 4.6, 46.0)
	await _line(Story.O_OUTSIDE[1], Story.other_name())


# --- stairs detected -----------------------------------------------------------------------------------------------------

## From one step to the next, down to wherever it ends.
func _tumble(points: Array[Vector3], first: float, spin: Vector3) -> void:
	var v := game.vacuum
	var time := first
	for i in points.size() - 1:
		if game._skip:
			return
		var a := points[i]
		var b := points[i + 1]
		var turn := v.rig.rotation
		var goal := turn + spin * (0.6 + 0.8 * randf()) * (1.0 if i % 2 else -0.7)
		var hop := 0.9 + 0.5 * randf()
		_move(func(k: float) -> void:
			v.global_position = a.lerp(b, k) + Vector3.UP * hop * 4.0 * k * (1.0 - k)
			v.rig.rotation = turn.lerp(goal, k), time, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
		await game._wait(time)
		Sfx.play_at("clunk", b, 1.3, randf_range(0.7, 1.0))
		Sfx.play_at("beep", b, 0.8, 0.9 + 0.12 * i)
		v.rig.shake_eyes(60.0)
		game.eye.shake(0.35)
		Debris.puff(b, Color("d8d4cc"), 8, 0.10, 4.0, Vector3.UP * 3.0)
		time = maxf(time * 0.93, 0.16)


func the_gate_breaks() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.WHITE
	v.rig.whiskers = 26.0
	v.put(Vector3(-84.0, 0, -24.9), PI)
	_place(hero, Vector3(-90.0, 0, -13.0), WEST)
	_place(other, Vector3(-89.4, 0, -11.0), WEST)
	# Here he comes.
	_shot(Vector3(-103.4, -3.6, -20.4), Vector3(-95.6, 3.6, -24.2), 58.0, 60.0)
	var from := v.global_position
	_move(func(k: float) -> void: v.global_position = from.lerp(Vector3(-91.6, 0, -24.9), k), 0.45, Tween.EASE_IN)
	await game._wait(0.45)
	var gate := game.house.body("Gate")
	if is_instance_valid(gate):
		_burst(gate, Vector3(-13.0, 5.0, 0.0))
	for noise: Array in [["blast", 1.0, 0.9], ["crash", 1.3, 0.8], ["wood", 1.4, 0.7]]:
		Sfx.play_at(noise[0], Vector3(-95, 3, -24), noise[1], noise[2])
	game.hud.blink(Color(1.0, 0.97, 0.9, 0.7), 0.25)
	game.eye.shake(1.0)
	game._gate_is_gone()
	Engine.time_scale = 0.22
	var here := v.global_position
	_move(func(k: float) -> void:
		v.global_position = here.lerp(Vector3(-99.2, -0.6, -24.9), k) + Vector3.UP * 1.6 * sin(k * PI)
		v.rig.rotation = Vector3(0, 0, -0.45 * k), 0.42, Tween.EASE_OUT, Tween.TRANS_SINE)
	await game._wait(0.30)
	Engine.time_scale = 1.0
	await game._wait(0.12)
	if game._skip:
		_land_on(Vector3(-117.0, LOW, -14.0), 0.0)
		return
	# Six steps, and he finds every single one of them.
	_shot(Vector3(-101.0, 1.6, -11.4), Vector3(-104.6, -7.0, -25.0), 66.0, 60.0)
	game._glide(Vector3(-104.0, -2.6, -11.0), Vector3(-111.0, -13.4, -24.0), 1.7, 62.0)
	game._say(Story.V_FALL, Story.DUSTIN)
	var steps: Array[Vector3] = [v.global_position]
	for i in range(2, 7):
		steps.append(Vector3(HouseWalls.WELL - House.TREAD * (i - 0.2) - 1.6, -House.STEP * i + 1.2, -24.9))
	steps.append(Vector3(-117.0, LOW + 0.9, -22.0))
	await _tumble(steps, 0.26, Vector3(0.5, 0.4, 0.9))
	if game._skip:
		_land_on(Vector3(-117.0, LOW, -14.0), 0.0)
		return
	# And there he lies. His last words stay with him.
	_shot(Vector3(-112.4, LOW + 2.6, -10.4), Vector3(-117.4, LOW + 0.9, -19.4), 48.0, 40.0)
	var last := v.global_position
	var turn := v.rig.rotation
	_move(func(k: float) -> void:
		v.global_position = last.lerp(Vector3(-117.4, LOW, -18.0), k)
		v.rotation.y = lerp_angle(PI, -0.95, k)
		v.rig.rotation = turn.lerp(Vector3.ZERO, k), 0.35, Tween.EASE_IN, Tween.TRANS_BOUNCE)
	await game._wait(0.35)
	Sfx.play_at("crash", v.global_position, 1.0, 0.9)
	game.eye.shake(0.6)
	v.rig.mood = VacuumRig.OFF
	v.rig.whiskers = 0.0
	Debris.puff(v.global_position + Vector3.UP, Color("d8d4cc"), 24, 0.12, 5.0, Vector3.UP * 3.0)
	await game._wait(1.7)
	game.hud.say("")
	if game._skip:
		_land_on(Vector3(-117.0, LOW, -14.0), 0.0)
		return
	v.rig.mood = VacuumRig.BLUE
	Sfx.play_at("boot", v.global_position, 1.1)
	v.rig.shake_eyes(26.0)
	game._glide(Vector3(-113.6, LOW + 2.2, -12.0), Vector3(-117.2, LOW + 1.2, -17.0), 3.0, 40.0)
	await game._wait(0.8)
	await _robot_says(Story.V_RESTART)
	if game._skip:
		_land_on(Vector3(-117.0, LOW, -14.0), 0.0)
		return
	# He has learned something today.
	v.rig.whiskers = 12.0
	_shot(Vector3(-101.6, LOW + 0.4, -10.0), Vector3(-112.6, LOW + 0.8, -13.0), 44.0, 40.0)
	v.put(Vector3(-118.4, LOW, -13.0), 0.0)
	var start := v.global_position
	_move(func(k: float) -> void: v.global_position = start.lerp(Vector3(-114.0, LOW, -13.0), k), 1.3, Tween.EASE_OUT)
	await game._wait(1.2)
	v.rig.mood = VacuumRig.YELLOW
	v.rig.blink = 3.0
	Sfx.play_at("skid", v.global_position, 0.5, 1.5)
	_move(func(k: float) -> void: v.rig.lean = Vector2(0.09 * sin(k * PI), 0), 0.6)
	await _robot_says(Story.V_EDGE[0])
	v.rig.blink = 0.0
	if game._skip: return
	_place(hero, Vector3(-100.2, -House.STEP * 2.0, -21.0), WEST - 0.5)
	_place(other, Vector3(-100.0, -House.STEP * 2.0, -23.0), WEST - 0.5)
	var pair := Vector3(-100.1, -House.STEP * 2.0 + 1.0, -22.0)
	_shot(pair + Vector3(-4.6, 0.3, 1.2), pair, 38.0)
	await _other_says(Story.O_EDGE[0])
	if game._skip: return
	_spoon(Vector3(-0.3, 0.2, -0.9), Vector3(-0.2, -0.1, -1.2), 0.25)
	await _other_says(Story.O_EDGE[1])
	_spoon_away()


func _land_on(at: Vector3, yaw: float) -> void:
	game.vacuum.rig.rotation = Vector3.ZERO
	game.vacuum.put(at, yaw)
	Engine.time_scale = 1.0


## In pieces, and all of them fly the same way.
func _burst(b: VoxelBody, push: Vector3) -> void:
	var g := b.grid
	const ACROSS := 5
	for i in ACROSS:
		for j in 2:
			var from := Vector3i(g.nx * i / ACROSS, g.ny * j / 2, 0)
			var size := Vector3i(g.nx * (i + 1) / ACROSS, g.ny * (j + 1) / 2, g.nz) - from
			var part := VoxelGrid.create(size, g.palette)
			for z in size.z:
				for y in size.y:
					for x in size.x:
						part.cells[part.index(x, y, z)] = g.cells[g.index(from.x + x, from.y + y, z)]
			var piece := VoxelBody.new()
			piece.kind = "wood"
			piece.setup(part, b.voxel, VoxelBody.Anchor.LOOSE, Vector3(0.5, 0.5, 0.5))
			piece.transform = b.global_transform * Transform3D(Basis.IDENTITY, b.origin + (Vector3(from) + Vector3(size) * 0.5) * b.voxel)
			game.house.add_body(piece)
			piece.finish_job()
			piece.linear_velocity = push * randf_range(0.6, 1.3) + Vector3(0, randf_range(0, 5), randf_range(-5, 5))
			piece.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	Debris.puff(b.global_position + Vector3.UP * 4.0, Color("f4efe4"), 60, 0.15, 10.0, push * 0.5)


# --- power mode -----------------------------------------------------------------------------------------------------------

func he_falls_again() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.YELLOW
	v.rig.blink = 6.0
	v.put(Vector3(-111.8, LOW, -12.6), 0.0)
	_place(hero, Vector3(-120.4, LOW, -12.0), EAST)
	_place(other, Vector3(-120.2, LOW, -13.8), EAST)
	_shot(Vector3(-93.6, HALL + 6.4, -8.6), Vector3(-108.6, LOW - 1.2, -13.0), 50.0, 60.0)
	game._glide(Vector3(-92.6, HALL + 3.4, -9.0), Vector3(-104.0, HALL + 6.0, -13.0), 2.2, 54.0)
	_move(func(k: float) -> void: v.rig.rotation.z = -0.55 * k, 0.5, Tween.EASE_IN)
	game._say(Story.V_FALL, Story.DUSTIN)
	await game._wait(0.45)
	if game._skip:
		_in_the_hall()
		return
	var steps: Array[Vector3] = [v.global_position]
	for i in range(1, 6):
		steps.append(Vector3(House.TURN + House.TREAD * (i - 0.4) + 1.8, LOW - House.STEP * i + 1.1, -12.4))
	steps.append(Vector3(-92.0, HALL + 0.6, -14.0))
	await _tumble(steps, 0.24, Vector3(0.6, 0.5, -1.0))
	if game._skip:
		_in_the_hall()
		return
	var last := v.global_position
	var turn := v.rig.rotation
	_clear_the_stage(Vector3(-75.0, HALL, -17.0), 15.0)
	Sfx.play_at("skid", last, 1.0, 1.2)
	_move(func(k: float) -> void:
		v.global_position = last.lerp(Vector3(-76.0, HALL, -18.6), k)
		v.rig.rotation = turn.lerp(Vector3(0, TAU * 1.5, 0), k), 1.0, Tween.EASE_OUT)
	_shot(Vector3(-66.0, HALL + 2.4, -12.4), Vector3(-80.0, HALL + 1.0, -17.4), 52.0, 60.0)
	await game._wait(1.0)
	v.rig.blink = 0.0
	v.rig.mood = VacuumRig.OFF
	v.rig.whiskers = 0.0
	Debris.puff(v.global_position + Vector3.UP * 2.0, Color(0.3, 0.3, 0.32), 16, 0.16, 2.0, Vector3.UP * 4.0)
	Sfx.play_at("power_down", v.global_position, 1.0)
	Sfx.music(false)
	await game._wait(0.9)
	game.hud.say("")
	if game._skip:
		_in_the_hall()
		return
	# Is he...?
	v.rig.rotation = Vector3.ZERO
	v.put(Vector3(-76.0, HALL, -18.6), PI)
	_place(hero, Vector3(-84.6, HALL, -19.8), EAST)
	_place(other, Vector3(-83.0, HALL, -17.8), EAST)
	_shot(Vector3(-86.4, HALL + 2.0, -14.2), Vector3(-80.0, HALL + 1.0, -18.4), 44.0, 40.0)
	_walk(other, Vector3(-81.2, HALL, -18.2), 0.8)
	await game._wait(0.9)
	_spoon(Vector3(-0.2, 1.0, -0.2), Vector3(-0.1, 0.0, -1.0), 0.18)
	await game._wait(0.2)
	Sfx.play_at("clink", v.global_position + Vector3(-4, 1, 0), 1.0, 0.9)
	await game._wait(0.9)
	if game._skip:
		_in_the_hall()
		return
	v.rig.mood = VacuumRig.RED
	Sfx.play_at("boot", v.global_position, 1.0, 0.6)
	var eye := v.rig.eye_place()
	_shot(eye + Vector3(-4.6, 1.4, 1.2), eye + Vector3(0.6, -0.4, 0), 36.0)
	v.rig.shake_eyes(16.0)
	await _robot_says(Story.V_POWER[0])
	if game._skip:
		_in_the_hall()
		return
	v.rig.whiskers = 36.0
	Sfx.play_at("inhale", v.nose(), 1.3, 0.7)
	game._say(Story.V_POWER[1], Story.DUSTIN)
	# Everything that is not fixed goes with him, and a spoon is not a good anchor.
	_shot(Vector3(-84.6, HALL + 1.5, -13.8), Vector3(-80.6, HALL + 1.1, -18.4), 46.0, 40.0)
	other.model.panic = true
	hero.model.panic = true
	hero.model.hanging = true
	var stand := other.global_position
	_move(func(k: float) -> void:
		other.global_position = stand.lerp(v.nose() + Vector3(-1.4, 0.3, 0), k * k) + Vector3.UP * 0.5 * sin(k * PI)
		other.model.rotation = Vector3(1.3 * k, EAST, 0), 1.0, Tween.EASE_IN, Tween.TRANS_LINEAR)
	for i in 14:
		if game._skip: break
		var from := v.nose() + Vector3(randf_range(-9, -3), randf_range(-0.5, 1.4), randf_range(-3, 3))
		Debris.puff(from, Color(0.86, 0.85, 0.84), 3, 0.09, 0.8, (v.nose() - from) * 3.0 + Vector3.UP * 2.0)
		await game._wait(0.07)
	Sfx.play_at("gulp", v.nose(), 1.4)
	game.eye.shake(0.4)
	other.vanish()
	v.rig.lean = Vector2(-0.05, 0)
	await game._wait(0.25)
	if game._skip:
		_in_the_hall()
		return
	game.hud.say("")
	v.rig.put_in(game.another_half())
	v.rig.dust = 0.05
	v.rig.lean = Vector2.ZERO
	Sfx.play_at("pop", v.global_position, 1.0, 0.9)
	var top := v.rig.lid_place()
	var ahead := v.global_basis.x
	_shot(top + ahead * 3.6 + Vector3(0, 2.0, 3.9), top + Vector3(0, 0.3, 0), 38.0)
	game._glide(top + ahead * 2.9 + Vector3(0, 1.5, 3.1), top + Vector3(0, 0.4, 0), 2.6, 36.0)
	for i in 3:
		await game._wait(0.32)
		Sfx.play_at("clink", top, 0.8, 1.2)
	await game._wait(0.5)
	_in_the_hall()


func _in_the_hall() -> void:
	var v := game.vacuum
	v.rig.rotation = Vector3.ZERO
	v.rig.lean = Vector2.ZERO
	v.rig.blink = 0.0
	game.hug.other.vanish()
	if v.rig.guest == null:
		v.rig.put_in(game.another_half())


# --- one more spoonful ------------------------------------------------------------------------------------------------------

func out_again() -> void:
	_action()
	var hero := game.hero
	var v := game.vacuum
	var other := game.hug.other
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.RED
	v.rig.blink = 5.0
	v.rig.rattle = 1.0
	var at := v.global_position
	var top := v.rig.lid_place()
	_place(hero, Vector3(clampf(at.x - 9.0, -92.0, -46.0), HALL, clampf(at.z + 1.0, -28.0, -10.0)), EAST)
	var side := 1.0 if at.z < -19.0 else -1.0
	_shot(top + Vector3(-4.6, 1.6, 6.0 * side), top + Vector3(0, 0.6, 0), 42.0, 40.0)
	await game._wait(0.45)
	# Achoo.
	var who := v.rig.let_out()
	if who:
		who.queue_free()
	v.rig.dust = 0.0
	v.rig.rattle = 0.0
	Sfx.play_at("cork", top, 1.5, 0.6)
	Sfx.play_at("blast", top, 0.8, 1.2)
	game.eye.shake(0.8)
	_move(func(k: float) -> void: v.rig.lid = 1.15 * k, 0.16)
	var grey := Color(0.62, 0.60, 0.58)
	for c: Color in [grey, grey.darkened(0.2), Color("d3302b"), Color("f0b84a"), Color("4a7fb7"), grey.lightened(0.2)]:
		Debris.puff(top, c, 34 if c == grey else 14, 0.17, 7.0, Vector3.UP * 9.0)
	var land := top * Vector3(1, 0, 1) + Vector3(-6.4, HALL, 2.4 * side)
	land = land.clamp(Vector3(-93, HALL, -29.4), Vector3(-42, HALL, -8.4))
	other.appear(top, Vector3.ZERO)
	other.set_physics_process(false)
	game.hug.set_dirt(Color(0.62, 0.60, 0.58), 0.8)
	hero.model.set_dust(Color.WHITE, 0.0)
	_place(other, top, EAST)
	_spoon(Vector3(-0.3, 1.0, 0.1), Vector3(-0.3, 0.9, 0.3), 0.1)
	_move(func(k: float) -> void:
		other.global_position = top.lerp(land, k) + Vector3.UP * 4.0 * 4.0 * k * (1.0 - k)
		other.model.rotation = Vector3(-TAU * 2.0 * k, EAST, 0), 1.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	var before := Vector3(-3.5, 0.8, 2.5 * side)  # on the side where nobody stands
	game._glide(land + before * 1.5, land + Vector3(0, 1.0, 0), 1.1, 40.0)
	await game._wait(1.0)
	other.model.rotation = Vector3(0, atan2(-before.x, -before.z), 0)
	other.model.squash(0.45)
	Sfx.play_at("land", land, 1.0, 0.9)
	Debris.puff(land, grey, 26, 0.14, 4.0, Vector3.UP * 2.0)
	if game._skip:
		_shut_the_lid()
		return
	_shot(land + before, land + Vector3(0, 0.95, 0), 36.0)
	await game._wait(0.35)
	await _other_says(Story.O_OUT[0])
	if game._skip:
		_shut_the_lid()
		return
	_shut_the_lid()
	v.rig.blink = 0.0
	v.rig.whiskers = 20.0
	v.rotation.y = PI
	v._yaw = PI
	var eye := v.rig.eye_place()
	_shot(eye + Vector3(-5.0, 1.5, 1.4), eye + Vector3(0.6, -0.4, 0), 38.0)
	await _robot_says(Story.V_EMPTY)
	if game._skip: return
	_shot(land + before * 0.86, land + Vector3(0, 1.05, 0), 34.0)
	_spoon(Vector3(-0.3, 0.9, 0.3), Vector3(-0.55, 0.75, 0.55), 0.3)
	Sfx.play_at("shing", land, 1.0)
	await _other_says(Story.O_OUT[1])


func _shut_the_lid() -> void:
	var v := game.vacuum
	v.rig.dust = 0.0
	v.rig.blink = 0.0
	if v.rig.guest:
		v.rig.let_out().queue_free()
	_move(func(k: float) -> void: v.rig.lid = 1.15 * (1.0 - k), 0.25)


# --- good night -----------------------------------------------------------------------------------------------------------------

func good_night() -> void:
	_action()
	var hero := game.hero
	var other := game.hug.other
	var v := game.vacuum
	v.go(Vacuum.State.ACTING)
	v.rig.mood = VacuumRig.RED
	var knob := v.rig.button_place()
	_shot(knob + Vector3(-1.7, 1.9, 2.1), knob, 38.0)
	v.rig.press_button()
	Sfx.play_at("click", knob, 1.5, 0.7)
	Debris.puff(knob, Color("fff2c0"), 16, 0.07, 5.0, Vector3.UP * 3.0)
	await game._wait(0.55)
	v.rig.whiskers = 0.0
	v.rig.mood = VacuumRig.WHITE
	if not game._skip:
		var eye := v.rig.eye_place()
		var ahead := v.global_basis.x
		_shot(eye + ahead * 5.4 + Vector3(0.6, 1.8, 0.8), eye - ahead * 0.6 + Vector3(0, -0.4, 0), 38.0)
		game._glide(eye + ahead * 4.4 + Vector3(0.5, 1.5, 0.7), eye - ahead * 0.6 + Vector3(0, -0.4, 0), 5.0, 36.0)
		await _robot_says(Story.V_NIGHT[0])
	if not game._skip:
		await _robot_says(Story.V_NIGHT[1])
	game.hud.say("")
	Sfx.play_at("good_night", v.global_position, 1.3)
	_move(func(k: float) -> void: v.rig.mood = VacuumRig.WHITE.lerp(VacuumRig.OFF, k), 1.6)
	await game._wait(1.9)
	v.state = Vacuum.State.OFF
	if game._skip: return
	# Nobody is angry with him.
	var by := v.global_position + v.global_basis.x * 5.2
	by = by.clamp(Vector3(-92, HALL, -28.0), Vector3(-43, HALL, -9.6))
	var to := v.global_position - by
	var yaw := atan2(-to.x, -to.z)
	var across := v.global_basis.x.cross(Vector3.UP)
	_place(hero, by + across * 1.0, yaw)
	_place(other, by - across * 1.0, yaw)
	_spoon_away()
	Sfx.tune("music_home")
	_shot(by + v.global_basis.x * 6.0 + Vector3(0, 2.6, 0) + across * 2.0, by - v.global_basis.x * 2.0 + Vector3.UP * 0.9, 42.0, 60.0)
	await game._wait(0.5)
	_move(func(k: float) -> void: other.model.pose.point[1] = Vector3(0.1, 0.35 + 0.2 * sin(k * TAU * 3.0), -0.9), 1.4, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	for i in 3:
		Sfx.play_at("tock", v.nose(), 0.5, 1.5)
		await game._wait(0.44)
	await _other_says(Story.O_NIGHT)
	other.model.pose.point[1] = Vector3.ZERO


# --- four o'clock -----------------------------------------------------------------------------------------------------------------

func four_o_clock() -> void:
	if game._skip:
		await game.hud.fade(true, 0.4)
		return
	var hero := game.hero
	var other := game.hug.other
	_hold_still()
	hug_dirt(0.0)  # they had a minute to clean themselves
	game.hud.say("")
	kid = Kid.new()
	game.add_child(kid)
	kid.position = Vector3(-52.0, HALL, -44.0)
	kid.rotation.y = 0.0
	var spot := Vector3(-54.0, HALL, -17.0)
	_clear_the_stage(spot, 8.0)
	_place(hero, spot + Vector3(1.0, 0, 0), 0.0)
	_place(other, spot + Vector3(-1.0, 0, 0.1), 0.0)
	# Somebody has a key.
	_shot(spot + Vector3(2.6, 1.5, 6.6), spot + Vector3(1.0, 5.4, -12.0), 54.0, 70.0)
	game._glide(spot + Vector3(2.3, 1.3, 6.4), spot + Vector3(1.0, 6.7, -12.0), 3.4, 59.0)
	await game._wait(0.7)
	Sfx.play_at("jingle", Vector3(-48, HALL + 11, -31), 1.2, 1.2)
	hero.model.squash(-0.25)
	other.model.squash(-0.25)
	await game._wait(0.7)
	Sfx.play_at("clunk", Vector3(-48, HALL + 11, -31), 1.2, 1.1)
	await game._wait(0.35)
	Sfx.play_at("creak", Vector3(-48, HALL + 11, -31), 1.0, 1.0)
	_move(func(k: float) -> void: game.house.open_front_door(k), 1.1, Tween.EASE_OUT)
	kid.pace = 6.0
	_move(func(k: float) -> void: kid.position.z = lerpf(-40.0, -26.4, k), 1.9, Tween.EASE_OUT, Tween.TRANS_SINE)
	kid.talking = true
	kid.mouth = Mom.Mouth.OPEN
	game._say(Story.KID_HOME, Story.KID)
	for i in 4:
		await game._wait(0.45)
		Sfx.play_at("heel", kid.position, 0.8, 1.2)
	kid.pace = 0.0
	kid.talking = false
	if game._skip: return
	await game._read()
	# What happened in here?
	_move(func(k: float) -> void: kid.position.z = lerpf(-26.4, -22.6, k), 0.7, Tween.EASE_OUT, Tween.TRANS_SINE)
	kid.pace = 5.0
	var lamp := OmniLight3D.new()  # with that much light behind him nobody would see his face
	lamp.omni_range = 26.0
	lamp.light_energy = 2.6
	lamp.light_color = Color(1.0, 0.95, 0.86)
	lamp.light_specular = 0.1
	game.add_child(lamp)
	_made.append(lamp)
	lamp.position = Vector3(-56.0, HALL + 15.0, -9.0)
	kid.mouth = Mom.Mouth.OPEN
	kid.brows = 1.0
	kid.look_at_point = Vector3(-64, HALL + 3, -8)
	_shot(Vector3(-57.4, HALL + 9.0, -10.4), Vector3(-52.2, HALL + 12.9, -22.4), 44.0, 60.0)
	await game._wait(0.7)
	kid.pace = 0.0
	kid.talking = true
	await _line(Story.KID_MESS[0], Story.KID)
	kid.talking = false
	if game._skip: return
	kid.visible = false  # this is what he sees
	_shot(Vector3(-56.4, HALL + 13.4, -13.8), Vector3(-75.0, HALL + 0.5, -20.0), 60.0, 90.0)
	game._glide(Vector3(-57.6, HALL + 12.8, -14.4), Vector3(-78.0, HALL + 0.5, -20.0), 3.0, 56.0)
	await _line(Story.KID_MESS[1], Story.KID)
	kid.visible = true
	if game._skip: return
	# And who is that?
	kid.brows = 0.8
	kid.lean = 0.26
	kid.look_at_point = spot + Vector3.UP
	kid.mouth = Mom.Mouth.SMILE
	_shot(spot + Vector3(-1.6, 1.0, 4.2), Vector3(-52.6, HALL + 11.6, -21.6), 54.0, 60.0)
	game._glide(spot + Vector3(-1.2, 1.2, 3.6), Vector3(-52.6, HALL + 12.0, -21.6), 2.4, 48.0)
	kid.talking = true
	await game._wait(0.4)
	await _line(Story.KID_MESS[2], Story.KID)
	kid.talking = false
	if game._skip: return
	# Up they go, one on every hand.
	await game.hud.fade(true, 0.15)
	lamp.position = Vector3(-54.0, HALL + 13.0, -10.0)
	lamp.light_energy = 2.0
	_carry()
	await game.hud.fade(false, 0.2)
	kid.talking = true
	game._say(Story.KID_MESS[3], Story.KID)
	await game._wait(2.3)
	_put_together(1.0)
	await game._read()
	kid.talking = false
	kid.mouth = Mom.Mouth.SMILE
	if game._skip: return
	Sfx.music(false)
	game._say(Story.MOM_DINNER, Story.MOM)
	await game._wait(1.9)
	# Oh.
	_put_together(0.42)
	var faces := (kid.palm_place(0) + kid.palm_place(1)) * 0.5 + Vector3.UP * 1.05
	_shot(faces + Vector3(0.1, 0.6, 5.6), faces, 38.0)
	game._glide(faces + Vector3(0.05, 0.4, 4.6), faces, 3.0, 36.0)
	for h: HeroModel in [hero.model, other.model]:
		h.set_mood(HeroModel.Mood.WORRIED, 9.0)
	await game._read()
	if game._skip: return
	_look_at_each_other()
	await game._wait(0.9)
	await _line(Story.O_KNEW, Story.other_name())
	Sfx.play("knife", 0.6, 0.9)
	await game.hud.fade(true, 0.08)
	await game._wait(0.7)


const TRAY := Vector3(1.75, 9.7, 4.2)  ## where his hands are when he shows what he has found


## On two open hands, right in front of a very happy face.
func _carry() -> void:
	kid.position = Vector3(-52.0, HALL, -21.0)
	kid.lean = 0.02
	kid.crouch = 0.0
	kid.look_at_point = kid.position + Vector3(0, 12.0, 14.0)
	kid.mouth = Mom.Mouth.OPEN
	kid.brows = 0.9
	for side in 2:
		var flip := Vector3(1.0 if side == 0 else -1.0, 1, 1)
		kid.keep[side] = null
		kid.reach[side] = 1.0
		kid.hand_at[side] = kid.position + TRAY * Vector3(-flip.x, 1, 1)
		kid.fingers[side] = (GRIPS.tray[0] as Vector3) * flip
		kid.palm[side] = GRIPS.tray[1]
		kid.shape_hand(side, "flat")
	kid.step(0.0)
	_held.clear()
	for h: Array in [[game.hug.other, 0], [game.hero, 1]]:
		var m := _model(h[0])
		m.rotation = Vector3.ZERO
		m.position = Vector3.ZERO
		m.move(0.0, true)
		m.set_mood(HeroModel.Mood.HAPPY, 9.0)
		_held.append([h[0], h[1], Basis(Vector3.UP, PI), Vector3(0, 0.12, 0.2)])
	var show := kid.position + Vector3(0, TRAY.y + 0.9, TRAY.z)
	_shot(show + Vector3(0.6, 0.7, 10.6), show, 46.0, 40.0)
	game._glide(show + Vector3(0.3, 0.5, 9.2), show + Vector3(0, 0.1, 0), 4.0, 44.0)


## Like it was before the knife. 1 is together, 0 is one on every hand.
func _put_together(how: float) -> void:
	var from: float = kid.get_meta("together", 0.0)
	kid.set_meta("together", how)
	if how > 0.5:
		Sfx.play("squish", 0.6, 1.0)
	_move(func(k: float) -> void:
		var t := lerpf(from, how, k)
		for side in 2:
			var x := -1.0 if side == 0 else 1.0
			kid.hand_at[side] = kid.position + Vector3(x * lerpf(TRAY.x, 0.62, t), TRAY.y, TRAY.z)
			_model((_held[side] as Array)[0]).rotation.y = -x * PI * 0.5 * smoothstep(0.35, 1.0, t)
			(_held[side] as Array)[3] = Vector3(-x * 0.42 * t, 0.12, 0.2), 0.45)


func _look_at_each_other() -> void:
	for side in 2:
		var m := _model((_held[side] as Array)[0])
		var x := -1.0 if side == 0 else 1.0
		var from := m.rotation.y
		_move(func(k: float) -> void: m.rotation.y = lerpf(from, -x * 1.2, k), 0.6)


# --- losing -------------------------------------------------------------------------------------------------------------------------

func in_he_goes() -> void:
	_action()
	var hero := game.hero
	var v := game.vacuum
	v.state = Vacuum.State.ACTING if v.state != Vacuum.State.STUFFED else v.state
	v.rig.whiskers = 30.0
	# Wherever it happened: here it looks best.
	var middle := Vector3(-117.0, LOW, -19.0) if v.stage == 2 else Vector3(-70.0, v.global_position.y, -19.0)
	var ahead := (middle - v.global_position) * Vector3(1, 0, 1)
	ahead = ahead.normalized() if ahead.length() > 3.0 else v.global_basis.x
	v.put(v.global_position, atan2(-ahead.z, ahead.x))
	var mouth := v.nose() + ahead * 0.6
	var from := mouth + ahead * 5.2 - Vector3.UP * 0.4
	var side := ahead.cross(Vector3.UP)
	if (mouth - side - middle).length() < (mouth + side - middle).length():
		side = -side
	_place(hero, from, atan2(-ahead.x, -ahead.z))  # he runs as fast as he can
	hero.model.move(9.0, true)
	_shot(mouth + side * 5.6 + ahead * 2.6 + Vector3.UP * 1.6, mouth + ahead * 0.4 + Vector3.UP * 0.6, 48.0, 40.0)
	hero.model.panic = true
	Sfx.play_at("inhale", mouth, 1.2, 0.8)
	_move(func(k: float) -> void:
		hero.global_position = from.lerp(mouth - Vector3.UP * 0.4, k * k)
		hero.model.rotation.x = 1.3 * k, 0.8, Tween.EASE_IN, Tween.TRANS_LINEAR)
	await game._wait(0.8)
	Sfx.play_at("gulp", mouth, 1.4)
	hero.model.visible = false
	await game.hud.fade(true, 0.35)
