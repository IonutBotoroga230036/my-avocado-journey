class_name DinnerFilms
extends Node
## Everything in chapter 5 that plays by itself: a shopping list, a lemon who is needed after all, a
## wedding present, a stone, and the last line of the recipe.

const EAST := -PI * 0.5
const WEST := PI * 0.5
const SOUTH := PI
const NORTH := 0.0
const DISH := 0.6  ## the bottom of the plate
const MOON := Color(0.72, 0.82, 1.0)
const RIM := Vector3(-3.3, BlendaRig.RIM + 0.15, 2.7)  ## where he holds on, seen from BLENDA

static var only := ""  ## for tests: just this film

var game: DinnerChapter

var _made: Array[Node] = []
var _moves: Array[Tween] = []  ## whatever is still on its way when somebody skips the film
var _hang := false
var _hung := 0.0
var _table: Node3D  ## the bowl, when everything is over
var _sleeper: HeroModel
var _candle: OmniLight3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if _hang:
		_hung += delta
		var o := game.duo.other
		o.global_position = game.blenda.global_position + RIM + Vector3(-0.2 * sin(_hung * 3.1), -1.5 + 0.12 * sin(_hung * 7.0), 0.1)
		o.model.rotation = Vector3(0.5 + 0.18 * sin(_hung * 5.3), WEST * 0.75, 0.25 * sin(_hung * 4.1))
		o.model.move(8.0, false)
		o.model.panic = false
		o.model.hanging = true
	if _candle:
		_candle.light_energy = 5.0 * (0.86 + 0.10 * sin(Time.get_ticks_msec() * 0.011) + 0.06 * sin(Time.get_ticks_msec() * 0.027))


# --- helpers ----------------------------------------------------------------------------------------------

## A small lamp that nobody sees, for faces in the shade.
func _fill(at: Vector3, energy := 1.6, wide := 9.0, color := Color(1.0, 0.86, 0.66)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = wide
	l.light_specular = 0.1
	l.light_volumetric_fog_energy = 0.0
	l.position = at
	game.add_child(l)
	_made.append(l)
	return l


func _shot(from: Vector3, look: Vector3, fov := 45.0, sharp := 0.0, near := 0.0) -> void:
	game._camera(from, look, fov)
	game._focus(sharp if sharp > 0.0 else from.distance_to(look), near)


func finish() -> void:
	for t in _moves:
		t.kill()
	_moves.clear()
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_hang = false
	Engine.time_scale = 1.0
	game._focus(0.0)
	game.hud.say("")
	for h: HeroModel in [game.hero.model, game.duo.other.model]:
		h.visible = true
		h.close_up(2, true, 1.0, 1.0)
		h.rotation = Vector3.ZERO
		h.position = Vector3.ZERO
		h.scale = Vector3.ONE
		h.panic = false
		h.hanging = false
		h.pose.point[0] = Vector3.ZERO
		h.pose.point[1] = Vector3.ZERO
		h.set_mood(HeroModel.Mood.HAPPY)
	game.duo.other.model.spoon_in_hand = false
	game.seed_body.in_film = false
	game.duo.other.set_physics_process(true)
	game.hero.set_physics_process(true)
	game.hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


func _action() -> void:
	game.start_film()
	game.hero.model.charge = 0.0
	for who: CharacterBody3D in [game.hero, game.duo.other]:
		who.set_physics_process(false)
		who.velocity = Vector3.ZERO


func _model(who: Node3D) -> HeroModel:
	return (who as Avocado).model if who is Avocado else (who as OtherHalf).model


func _place(who: Node3D, at: Vector3, yaw: float) -> void:
	who.visible = true
	who.global_position = at
	who.reset_physics_interpolation()
	var m := _model(who)
	m.rotation = Vector3(0, yaw, 0)
	m.position = Vector3.ZERO
	m.move(0.0, true)
	m.visible = true


func _line(text: String, who := "") -> void:
	if who == "":
		game.hud.say("")  # nobody in particular
	game._say(text, who)
	await game._read()


func _o(text: String) -> void:
	game.duo.other.model.squash(-0.07)
	await _line(text, Story.other_name())


func _mom(text: String) -> void:
	await _line(text, Story.MOM)


func _b(text: String, face := BlendaRig.Face.IDLE) -> void:
	game.blenda.rig.face = face
	game.blenda._said = 0.0
	await _line(text, Story.BLENDA)


func _l(text: String) -> void:
	game._speaking = null
	_nod(game.lemon)
	Sfx.play_at("squeak", game.lemon.global_position, 0.35, 0.6)
	await _line(text, Story.LEMON)


func _nod(who: Node3D) -> void:
	_move(func(k: float) -> void:
		who.scale = Vector3(1.0 + 0.05 * sin(k * TAU), 1.0 - 0.08 * sin(k * TAU), 1.0 + 0.05 * sin(k * TAU)), 0.5, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	what.call(0.0)
	var t := create_tween()
	t.tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)
	_moves.append(t)
	return t


func _walk(who: Node3D, to: Vector3, seconds: float) -> void:
	var from := who.global_position
	var m := _model(who)
	var way := to - from
	m.rotation.y = atan2(-way.x, -way.z)
	m.move(way.length() / maxf(seconds, 0.05), true)
	_move(func(k: float) -> void: who.global_position = from.lerp(to, k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_SINE).tween_callback(func() -> void: m.move(0.0, true))


func _hop(who: Node3D, to: Vector3, high: float, seconds: float) -> void:
	var from := who.global_position
	_model(who).squash(-0.3)
	Sfx.play_at("jump", from, 0.6)
	_move(func(k: float) -> void: who.global_position = from.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR).tween_callback(func() -> void:
		_model(who).squash(0.3)
		Sfx.play_at("land", to, 0.5))


func _turn(who: Node3D, yaw: float, seconds := 0.35) -> void:
	var m := _model(who)
	var from := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = lerp_angle(from, yaw, k), seconds)


func _shake_head(who: Node3D) -> void:
	var m := _model(who)
	var yaw := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = yaw + 0.35 * sin(k * TAU * 2.0) * (1.0 - k * 0.5), 0.8, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


func _mesh(model: String, v: float, at := Vector3.ZERO, yaw := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % model), v)
	mi.material_override = VoxelBody.MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(parent if parent else game as Node).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


# --- six o'clock ------------------------------------------------------------------------------------------------

## They lie on a plate, and somebody reads the recipe.
func opening() -> void:
	_action()
	var hero := game.hero
	var other := game.duo.other
	var card := game.card.global_position
	var a := Vector3(-88.6, DISH, 2.2)
	var b := Vector3(-86.6, DISH, 2.6)
	_place(hero, a, SOUTH + 0.25)
	_place(other, b, SOUTH - 0.2)
	hero.model.close_up(0, false, 0.0, 0.0)
	other.model.close_up(0, false, 0.0, 0.0)
	game.mom.put(-70.0)
	game.mom.look_at_point = card + Vector3(0, 7, 0)
	game.chopper.blade.visible = false
	# The whole evening in one picture.
	_shot(Vector3(-98.5, 9.5, 16.5), Vector3(-62.0, -1.6, -8.0), 52.0, 90.0)
	game._glide(Vector3(-96.4, 5.4, 12.4), Vector3(-68.0, 0.4, -6.6), 6.5, 46.0)
	await game.hud.fade(false, 1.0, Color(0.10, 0.08, 0.12))
	game.mom.humming = true
	await game._wait(1.7)
	game.mom.humming = false
	await _mom(Story.M_READS[0])
	if game._skip: return
	# And the small print.
	_shot(card + Vector3(1.8, 7.6, 11.5), card + Vector3(0.2, 6.2, 0), 46.0)
	game._glide(card + Vector3(1.0, 3.0, 7.6), card + Vector3(-0.2, 2.2, 0), 3.4, 42.0)
	await game._wait(1.2)
	await _mom(Story.M_READS[1])
	if game._skip: return
	# That was us.
	var middle := (a + b) * 0.5 + Vector3.UP * 0.75
	_shot(middle + Vector3(0.6, 0.5, 5.6), middle, 34.0)
	game._glide(middle + Vector3(0.4, 0.4, 4.4), middle, 5.0, 34.0)
	game.mom.goes_to = -44.0
	await game._wait(0.8)
	for who: Node3D in [hero, other]:
		for eye in 2:
			_model(who).show_face(eye + 1, false)
			_model(who).squash(-0.14)
			Sfx.play("pop", 0.8, 1.0 + eye * 0.18 + (0.1 if who == other else 0.0))
			await game._wait(0.22)
	_turn(hero, SOUTH - 0.7, 0.4)
	_turn(other, SOUTH + 0.7, 0.4)
	other.model.show_face(2, true)
	await _o(Story.O_PLATE[0])
	if game._skip: return
	hero.model.show_face(2, true)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 4.0)
	await _o(Story.O_PLATE[1])
	if game._skip: return
	# The way out. All of it.
	_turn(other, EAST - 0.2, 0.4)
	_turn(hero, EAST, 0.6)
	_shot(Vector3(-91.6, 2.5, 5.6), Vector3(-60.0, 3.6, 2.0), 50.0, 200.0)
	game._glide(Vector3(-70.0, 7.5, 7.0), Vector3(-20.0, 5.0, 2.0), 4.6, 46.0)
	await _o(Story.O_PLATE[2])
	if game._skip: return
	_shot(Vector3(24.0, 9.0, 8.0), Vector3(106.0, 13.0, 8.0), 50.0, 200.0)
	game._glide(Vector3(51.0, 14.0, 9.4), Vector3(128.0, 24.0, 30.0), 6.0, 46.0)
	await _o(Story.O_PLATE[3])
	if game._skip: return
	await _a_wedding_present()
	if game._skip: return
	# Four feet, four arms, and no time.
	game.mom.put(-60.0)
	game.chopper.blade.visible = true
	var chop := game.chopper
	chop._go(Chopper.State.REST)
	chop._place(-67.0, 9.0)
	game.mom.take(0, chop.handle, "fist", 0.01)
	_place(hero, a, EAST + 0.15)
	_place(other, b + Vector3(0.6, 0, -0.4), EAST - 0.1)
	_shot(Vector3(-93.6, 2.3, 6.4), Vector3(-74.0, 2.5, 0.5), 44.0, 26.0)
	await _mom(Story.M_FIRST)
	if game._skip: return
	_move(func(k: float) -> void: chop._place(-67.0, 9.0 * (1.0 - k)), 0.11, Tween.EASE_IN)
	await game._wait(0.11)
	Sfx.play_at("chop", Vector3(-72, 2, 2), 1.4, 0.85)
	game.eye.shake(0.7)
	for who: Node3D in [hero, other]:
		var m := _model(who)
		m.close_up(2, true, 1.0, 1.0)
		m.squash(-0.45)
		m.set_mood(HeroModel.Mood.HURT, 1.6)
		m.panic = true
		_hop(who, who.global_position, 0.7, 0.35)
	Sfx.play("pop", 1.0, 0.8)
	await game._wait(0.9)
	hero.model.panic = false
	other.model.panic = false
	_turn(other, WEST - 0.4, 0.3)
	await _o(Story.O_LEAVE)
	game.hud.say("")
	await game._wait(0.2)


func _a_wedding_present() -> void:
	var blenda := game.blenda
	var home := Blenda.HOME
	blenda.rig.face = BlendaRig.Face.ASLEEP
	blenda.turn_to(Vector3(70, 0, 6))
	game.mom.put(home.x)
	var grips: Array[Node3D] = []
	for s: float in [1.0, -1.0]:
		var g := Node3D.new()
		blenda.add_child(g)
		_made.append(g)
		g.global_position = home + Vector3(4.6 * s, 3.4, 2.0)
		grips.append(g)
	game.mom.take(0, grips[0], "hold", 0.01)
	game.mom.take(1, grips[1], "hold", 0.01)
	game.mom.watch = blenda
	_shot(Vector3(70.0, 1.7, 9.6), home + Vector3(0, 11.0, 0), 50.0, 60.0)
	_move(func(k: float) -> void: blenda.global_position = home + Vector3.UP * 11.0 * (1.0 - k) + Vector3(0, 0, 9.0 * (1.0 - k)), 1.9, Tween.EASE_IN)
	blenda.reset_physics_interpolation()
	game._say(Story.M_PRESENT, Story.MOM)
	await game._wait(1.9)
	blenda.global_position = home
	Sfx.play_at("clunk", home, 1.5, 0.6)
	game.eye.shake(0.5)
	Debris.puff(home + Vector3.UP * 0.4, Color("b9b2a6"), 40, 0.14, 6.0)
	game._glide(Vector3(76.0, 3.4, 8.0), home + Vector3(0, 8.0, 0), 4.2, 44.0)
	await game._read()
	if game._skip: return
	game.mom.let_go()
	game.mom.watch = null
	game.hud.say("")
	Sfx.play("shing", 0.7, 0.6)
	game.hud.name_card(Story.BLENDA, Story.BLENDA_LINE, 2.8, 0.26)
	await game._wait(2.6)


# --- a lemon will do -----------------------------------------------------------------------------------------------

## Two tomatoes are enough. The board she takes was the only thing between the sink and the rest of
## the evening. He stays where he is, on his ice.
func water_out() -> void:
	game.start_film()
	game.hero.set_physics_process(false)
	var mom := game.mom
	var board := game.counter.body("DryGreen")
	mom.put(15.0)
	mom.fishing = false
	mom.reach[0] = 0.0
	if board:
		board.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var home := board.global_position
		var grip := Node3D.new()
		game.add_child(grip)
		_made.append(grip)
		grip.global_position = home + Vector3(2.0, 14.0, 14.0)
		mom.palm[0] = Vector3(0.6, -0.8, 0.2)
		mom.take(0, grip, "hold", 0.01)
		_shot(Vector3(3.0, 6.6, -7.4), Vector3(20.4, 5.6, 1.6), 52.0, 60.0)
		game._say(Story.M_CHECK.tomato, Story.MOM)
		await game._wait(0.5)
		var there := home + Vector3(0.2, 10.2, 1.2)
		var from := grip.global_position
		_move(func(k: float) -> void: grip.global_position = from.lerp(there, k), 0.8)
		await game._wait(0.85)
		if game._skip: return
		Sfx.play_at("clunk", there, 0.9, 1.5)
		game._say(Story.M_BOARD, Story.MOM)
		_move(func(k: float) -> void:
			board.global_position = home + Vector3(1.6 * k, 11.5 * sin(minf(k * 1.25, 1.0) * PI * 0.5) - 4.0 * maxf(k - 0.6, 0.0), 19.0 * k * k)
			board.rotation.x = 0.35 * k
			grip.global_position = board.global_position + board.global_basis.y * 10.2 + Vector3(0.2, 0, 1.2), 1.7)
		await game._wait(1.75)
		if game._skip: return
		board.visible = false
		mom.let_go(0, 0.3)
	_shot(Vector3(7.0, 3.4, -0.6), Vector3(30.0, 2.6, 0.2), 46.0, 60.0)
	game._glide(Vector3(11.0, 3.0, -0.4), Vector3(30.0, 2.4, 0.2), 3.0, 44.0)
	await _o(Story.O_WAY)
	if game._skip: return
	_shot(Vector3(-10.5, 11.0, 7.5), Vector3(1.0, -2.6, -2.6), 50.0, 60.0)
	game._say(Story.M_PLUG, Story.MOM)
	await game._wait(0.7)
	if game._skip: return
	game.basin.pull_the_plug()
	await game._wait(1.9)


func a_lemon_will_do() -> void:
	_action()
	var hero := game.hero
	var other := game.duo.other
	var lemon := game.lemon
	var at := DinnerChapter.LEMON_AT
	var top := DinnerChapter.TOP + 0.02
	if game.duo.inside:
		game.duo._spit_out(Vector3.UP)
	if other.holding:
		other.holding = false
		other.model.has_seed = false
		hero._catch_seed()
	lemon.rotation.y = -PI * 0.46
	_place(hero, Vector3(at.x - 2.7, top, at.z + 1.6), EAST + 0.45)
	_place(other, Vector3(at.x - 2.7, top, at.z - 1.5), EAST - 0.45)
	game.mom.let_go()
	game.mom.put(at.x + 12.0)
	_fill(at + Vector3(-3.6, 3.4, 1.8), 1.5, 7.5)  # it is his big day
	var face := func(fov: float) -> void: _shot(at + Vector3(-5.2, 1.5, 0.1), at + Vector3(0, 0.95, 0), fov)
	_shot(at + Vector3(-2.2, 2.0, 7.4), at + Vector3(-1.3, 1.1, 0), 40.0)
	game._glide(at + Vector3(-1.6, 1.5, 6.0), at + Vector3(-1.3, 1.05, 0), 5.0, 38.0)
	await game._wait(0.5)
	await _l(Story.LEMON_SHELF[0])
	if game._skip: return
	face.call(34.0)
	await _l(Story.LEMON_SHELF[1])
	if game._skip: return
	# Six limes.
	game.mom.goes_to = at.x + 5.0
	_shot(at + Vector3(0.0, 1.6, -7.0), at + Vector3(4.0, 9.6, 18.0), 56.0, 40.0)
	game._glide(at + Vector3(0.4, 1.6, -6.4), at + Vector3(4.4, 10.2, 18.0), 5.0, 54.0)
	await _mom(Story.M_LIMES)
	if game._skip: return
	_shot(at + Vector3(1.5, 1.9, 4.2), at + Vector3(-2.7, 0.95, 0.2), 38.0)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 5.0)
	_turn(other, SOUTH + 0.5, 0.4)
	await _l(Story.LEMON_SIX)
	if game._skip: return
	hero.model.squash(0.25)
	await game._wait(0.7)
	# It has never happened before.
	face.call(32.0)
	await _mom(Story.M_LEMON)
	if game._skip: return
	_turn(other, EAST - 0.45, 0.4)
	(lemon.get_child(0) as Node3D).visible = false  # ninety-seven days, and now this
	(lemon.get_child(1) as Node3D).visible = true
	_move(func(k: float) -> void: lemon.position = at + Vector3.UP * 0.7 * absf(sin(k * PI * 2.0)), 0.9, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await _l(Story.LEMON_DO[0])
	if game._skip: return
	await _l(Story.LEMON_DO[1])
	if game._skip: return
	_shot(at + Vector3(-1.5, 1.5, 6.2), at + Vector3(-1.4, 1.0, 0.2), 38.0)
	await _l(Story.LEMON_DO[2])
	if game._skip: return
	_move(func(k: float) -> void: lemon.scale = Vector3(1.0 + 0.30 * sin(k * PI), 1.0 - 0.34 * sin(k * PI), 1.0 + 0.30 * sin(k * PI)), 0.8, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.35)
	Sfx.play_at("squish", at, 1.2, 0.8)
	Sfx.play("heal", 1.0)
	for i in 5:
		Debris.puff(at + Vector3(-1.0, 1.4, 0.2), Color("f7e85a"), 9, 0.09, 2.6, Vector3(-7.0, 2.6, 3.0 if i % 2 else -3.0))
		await game._wait(0.09)
	hero.best_freshness = DinnerChapter.LAST_FRESH
	hero.start_with(DinnerChapter.LAST_FRESH)
	hero.model.heal(99)
	other.model.set_brown(0.02)
	for m: HeroModel in [hero.model, other.model]:
		m.flash(0.8)
		m.squash(-0.3)
		m.set_mood(HeroModel.Mood.HAPPY, 5.0)
	await game._wait(0.6)
	await _l(Story.LEMON_DO[3])
	if game._skip: return
	# Up.
	var hand := Node3D.new()
	game.add_child(hand)
	hand.global_position = at + Vector3(2.0, 12.0, 9.0)
	game.mom.take(0, hand, "hold", 0.01)
	_shot(at + Vector3(-6.0, 0.7, 5.4), at + Vector3(0, 2.8, 0), 52.0, 60.0)
	_move(func(k: float) -> void: hand.global_position = (at + Vector3(2.0, 12.0, 9.0)).lerp(at + Vector3(0, 2.9, 0.4), k), 0.9, Tween.EASE_OUT)
	await game._wait(0.95)
	Sfx.play_at("catch", at, 0.9, 0.8)
	game._glide(at + Vector3(-6.0, 0.7, 5.4), at + Vector3(2.4, 13.0, 4.0), 3.0, 52.0)
	_move(func(k: float) -> void:
		hand.global_position = (at + Vector3(0, 2.9, 0.4)).lerp(at + Vector3(4.0, 19.0, 6.0), k)
		lemon.position = hand.global_position + Vector3(0, -2.9, -0.2)
		lemon.rotation = Vector3(0.75 * k, lerpf(-PI * 0.46, -PI * 0.22, k), 0.16 * sin(k * 9.0)), 3.4, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await game._wait(0.9)
	Sfx.play("heart", 0.8)
	await _l(Story.LEMON_TOP)


# --- eleven years ---------------------------------------------------------------------------------------------------------

func is_it_time() -> void:
	_action()
	var hero := game.hero
	var other := game.duo.other
	var blenda := game.blenda
	var rig := blenda.rig
	var home := Blenda.HOME
	blenda.go(Blenda.State.ACTING)
	rig.face = BlendaRig.Face.ASLEEP
	rig.spin = 0.0
	blenda.turn_to(Vector3(74, 0, 5))
	_place(hero, Vector3(74.6, 0.02, 3.0), EAST)
	_place(other, Vector3(74.4, 0.02, 4.7), EAST)
	game.mom.put(home.x + 3.0)
	if game.mom.book:
		game.mom.book.visible = false
	# In it goes: an onion, two tomatoes, and somebody who is very happy about it.
	var finger := Node3D.new()
	game.add_child(finger)
	_made.append(finger)
	finger.global_position = home + Vector3(-3.0, 14.0, 12.0)
	game.mom.take(1, finger, "hold", 0.01)
	_fill(Vector3(76.4, 4.6, 5.6))
	_shot(Vector3(74.6, 2.6, 6.4), home + Vector3(-1.4, 6.0, 0.4), 48.0, 50.0)
	await game._wait(0.3)
	game._say(Story.M_ON, Story.MOM)
	_move(func(k: float) -> void: finger.global_position = (home + Vector3(-3.0, 14.0, 12.0)).lerp(rig.button_place() + Vector3(0, 0.2, 0.6), k), 1.3)
	await game._wait(1.35)
	rig.button.position.z -= 0.3
	Sfx.play_at("click", home + Vector3.UP * 2.0, 1.3, 0.7)
	_move(func(k: float) -> void: finger.global_position = (rig.button_place() + Vector3(0, 0.2, 0.6)).lerp(home + Vector3(-2.0, 16.0, 16.0), k), 1.0)
	await game._read()
	if game._skip: return
	rig.full = 0.30
	var face := home + Vector3(-1.4, 4.6, 0.6)
	var ahead := rig.global_basis.z
	_shot(home + ahead * 15.0 + Vector3(0, 3.6, 0), home + Vector3(0, 5.6, 0), 38.0, 60.0)
	rig.face = BlendaRig.Face.OFF
	await game._wait(0.5)
	rig.face = BlendaRig.Face.IDLE
	Sfx.play_at("beep", face, 1.0, 1.3)
	await _b(Story.B_WAKES[0])
	if game._skip: return
	game._glide(home + ahead * 24.0 + Vector3(0, 4.4, 0), home + Vector3(0, 9.6, 0), 1.6, 48.0)
	_move(func(k: float) -> void: rig.spin = 7.0 * k, 1.6, Tween.EASE_IN)
	Sfx.play_at("wind_up", home, 1.0, 0.8)
	rig.shake = 0.5
	await _b(Story.B_WAKES[1], BlendaRig.Face.GLEE)
	if game._skip: return
	rig.spin = 2.0
	rig.shake = 0.0
	_shot(home + ahead * 14.0 + Vector3(0, 3.4, 0), home + Vector3(0, 5.8, 0), 38.0, 60.0)
	await _b(Story.B_WAKES[2], BlendaRig.Face.GLEE)
	if game._skip: return
	# She has seen them.
	var pair := Vector3(74.5, 1.0, 3.85)
	_shot(pair + Vector3(4.6, 0.7, -1.4), pair + Vector3(0, -0.05, 0), 38.0)
	rig.face = BlendaRig.Face.HUNGRY
	hero.model.set_mood(HeroModel.Mood.WORRIED, 6.0)
	await _b(Story.B_WAKES[3], BlendaRig.Face.HUNGRY)
	if game._skip: return
	_shake_head(other)
	await _o(Story.O_NOT_US)
	if game._skip: return
	_shot(Vector3(77.0, 0.9, 5.4), home + Vector3(-1.0, 8.5, 0), 54.0, 60.0)
	game._glide(Vector3(78.6, 0.9, 5.0), home + Vector3(-0.5, 8.0, 0), 3.0, 58.0)
	_move(func(k: float) -> void: rig.spin = 2.0 + 7.0 * k, 1.8, Tween.EASE_IN)
	await _b(Story.B_COME, BlendaRig.Face.GLEE)
	if game._skip: return
	# A grain of salt. And that is how they find out what she can not stand.
	game.hud.say("")
	var at := home + ahead * 9.4 + Vector3(0, 0.55, 0.6)
	var grain := _mesh("counter/salt_rock", 0.13, at)
	_shot(at + ahead * 4.4 + Vector3(0.3, 0.7, 1.3), at + Vector3(0, 0.55, 0), 44.0, 30.0)
	blenda.wind = 0.7
	Sfx.play_at("inhale", home, 1.0, 0.7)
	Sfx.play_at("rolling", at, 0.4, 1.7)
	_move(func(k: float) -> void:
		grain.rotation = Vector3(0.12 * sin(k * 60.0), 0, 0.12 * cos(k * 47.0))
		grain.global_position = at - ahead * 0.5 * k, 0.9, Tween.EASE_IN)
	await game._wait(0.9)
	if game._skip: return
	var from := grain.global_position - home
	var a0 := atan2(from.z, from.x)
	_move(func(k: float) -> void:
		var a := a0 + k * TAU * 1.12
		grain.global_position = home + Vector3(cos(a), 0, sin(a)) * lerpf(Vector2(from.x, from.z).length(), 4.8, minf(k * 1.6, 1.0)) * (1.0 - smoothstep(0.9, 1.0, k)) + Vector3.UP * lerpf(0.6, BlendaRig.RIM + 2.4, smoothstep(0.05, 0.88, k))
		grain.rotation = Vector3(k * 16.0, k * 9.0, k * 5.0), 1.3, Tween.EASE_IN, Tween.TRANS_SINE)
	await game._wait(0.35)
	_shot(home + ahead * 17.0 + Vector3(0, 9.0, 0), home + Vector3(0, 10.4, 0), 56.0, 60.0)
	await game._wait(0.97)
	grain.visible = false
	blenda.wind = 0.0
	rig.spin = 0.0
	if game._skip: return
	Sfx.play_at("jam", rig.mouth(), 1.3)
	Debris.puff(rig.mouth(), Color("fff2c0"), 26, 0.12, 6.0, Vector3.UP * 5.0)
	game.eye.shake(0.4)
	rig.face = BlendaRig.Face.JAM
	await game._wait(0.45)
	Sfx.play_at("boing", rig.button_place(), 1.0, 0.8)
	_move(func(_k: float) -> void:
		rig.pop = 1.0
		rig.shake = 1.0, 3.4)
	_shot(home + ahead * 13.4 + Vector3(1.6, 3.4, 1.2), home + Vector3(0, 3.0, 0), 38.0, 60.0)
	await _b(Story.B_SALT, BlendaRig.Face.JAM)
	if game._skip: return
	rig.shake = 0.0
	_shot(pair + Vector3(4.4, 0.7, 0.6), pair + Vector3(0, -0.05, 0), 38.0)
	other.model.set_mood(HeroModel.Mood.HAPPY, 3.0)
	_nod(other.model)
	await _o(Story.O_SAW)
	if game._skip: return
	rig.face = BlendaRig.Face.ANGRY
	# And that is why Mom does not notice anything.
	if game.mom.book:
		game.mom.book.visible = true
		game.mom.let_go(1, 0.01)
		await game._wait(0.05)
		for side in 2:
			game.mom.take(side, game.mom.book.get_child(side), "hold", 0.01)
	_shot(Vector3(80.0, 9.0, -9.5), Vector3(home.x + 3.0, 16.5, 19.0), 46.0, 40.0)
	await _mom(Story.M_MANUAL[0])


func my_lid() -> void:
	_action()
	var blenda := game.blenda
	var rig := blenda.rig
	var home := Blenda.HOME
	blenda.go(Blenda.State.ACTING)
	blenda.wind = 0.0
	blenda.turn_to(Vector3(74, 0, 6))
	var ahead := rig.global_basis.z
	rig.face = BlendaRig.Face.JAM
	_shot(home + ahead * 17.0 + Vector3(0, 7.0, 0), home + Vector3(0, 13.0, 0), 50.0, 60.0)
	_move(func(k: float) -> void:
		rig.shake = 1.0 + 2.0 * k
		rig.spin = 10.0 * k
		rig.lid.position.y = BlendaRig.TALL + 0.35 * absf(sin(k * 40.0)) * k
		rig.lid.rotation.z = 0.10 * sin(k * 47.0) * k, 1.5, Tween.EASE_IN, Tween.TRANS_LINEAR)
	Sfx.play_at("wind_up", home, 1.1, 1.0)
	await game._wait(1.5)
	Sfx.play_at("pop", rig.mouth(), 1.4, 0.5)
	Sfx.play_at("blast", rig.mouth(), 0.7, 1.3)
	Debris.puff(rig.mouth(), Blenda.SALSA, 60, 0.16, 8.0, Vector3.UP * 9.0)
	game.eye.shake(0.6)
	var lid := rig.lid
	var from := lid.position
	game._glide(home + ahead * 19.0 + Vector3(0, 5.0, 0), home + Vector3(0, 21.0, 0), 1.0, 60.0)
	_move(func(k: float) -> void:
		lid.position = from + Vector3(9.0 * k, 26.0 * k * (1.0 - k) * 1.6 - 19.4 * k, -3.0 * k)
		lid.rotation = Vector3(k * 14.0, k * 5.0, 0), 1.35, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	rig.spin = 2.0
	rig.shake = 0.0
	await game._wait(1.35)
	lid.visible = false
	Sfx.play_at("lid", home + Vector3(8, 0, 4), 1.1)
	_shot(home + ahead * 15.0 + Vector3(0, 3.6, 0), home + Vector3(0, 6.0, 0), 40.0, 60.0)
	await _b(Story.B_LID[0], BlendaRig.Face.SAD)
	if game._skip: return
	await _b(Story.B_LID[1], BlendaRig.Face.ANGRY)
	lid.position = from
	lid.rotation = Vector3.ZERO


func speed_three() -> void:
	_action()
	var blenda := game.blenda
	var rig := blenda.rig
	var home := Blenda.HOME
	blenda.go(Blenda.State.ACTING)
	blenda.turn_to(Vector3(74, 0, 6))
	rig.crack(2)
	rig.glow = 0.4
	rig.face = BlendaRig.Face.SAD
	var ahead := rig.global_basis.z
	Sfx.play_at("crack", rig.mouth(), 1.4, 1.2)
	_shot(home + ahead * 12.0 + Vector3(1.0, 12.0, 2.0), home + Vector3(0, 12.6, 0), 44.0, 40.0)
	game._glide(home + ahead * 10.4 + Vector3(0.6, 11.4, 1.4), home + Vector3(0, 12.2, 0), 3.0, 42.0)
	await _b(Story.B_GLASS[0], BlendaRig.Face.SAD)
	if game._skip: return
	_shot(home + ahead * 15.0 + Vector3(0, 3.6, 0), home + Vector3(0, 6.0, 0), 40.0, 60.0)
	await _b(Story.B_GLASS[1], BlendaRig.Face.ANGRY)
	if game._skip: return
	rig.face = BlendaRig.Face.TURBO
	Sfx.play_at("click", home, 1.3, 0.6)
	_move(func(k: float) -> void:
		rig.spin = 3.0 + 12.0 * k
		rig.shake = k
		blenda.wind = 0.7 * k
		game.counter.flicker(0.5 * k * float(fmod(k * 13.0, 1.0) < 0.4)), 2.4, Tween.EASE_IN)
	game._glide(home + ahead * 21.0 + Vector3(0, 3.0, 0), home + Vector3(0, 12.0, 0), 2.4, 58.0)
	game.eye.shake(0.5)
	await _b(Story.B_GLASS[2], BlendaRig.Face.TURBO)


# --- there is only one thing left ---------------------------------------------------------------------------------------------------------

func he_slips() -> void:
	_action()
	var hero := game.hero
	var other := game.duo.other
	var blenda := game.blenda
	var home := Blenda.HOME
	blenda.turn_to(Vector3(74, 0, 6))
	# One of them stands, the other one flies. And then there is a bit of air between their hands.
	var stand := Vector3(76.0, 0.02, 3.6)
	var way := Vector3(home.x - stand.x, 0, home.z - stand.z).normalized()
	_place(hero, stand, atan2(-way.x, -way.z))
	_place(other, stand, EAST)
	blenda.wind = 0.88
	hero.model.set_mood(HeroModel.Mood.EFFORT, 9.0)
	_fill(stand + Vector3(1.6, 3.2, 3.6), 1.6, 9.0)
	var slip := {"t": 0.0, "far": 0.0}
	_shot(stand + way * 2.0 + Vector3(1.4, 1.9, 5.2), stand + way * 1.7 + Vector3.UP * 1.5, 40.0, 12.0)
	game._glide(stand + way * 2.0 + Vector3(0.9, 1.8, 3.9), stand + way * 1.5 + Vector3.UP * 1.6, 2.2, 36.0)
	Sfx.play("heart", 0.9)
	while slip.t < 2.3 and not game._skip:
		slip.t += get_process_delta_time()
		slip.far = 0.42 * smoothstep(0.7, 2.2, slip.t)
		for s in 2:
			hero.model.pose.point[s] = Vector3(0.10 if s == 1 else -0.10, 0.34, -1.0)
		hero.model.rotation.x = 0.10 + 0.02 * sin(slip.t * 31.0)
		Storm.kite(other, stand + way * slip.far, way, slip.t)
		if fmod(slip.t, 0.7) < get_process_delta_time():
			Sfx.play("heart", 0.9)
		await game._frame()
	for s in 2:
		hero.model.pose.point[s] = Vector3.ZERO
	if game._skip: return
	other.model.hanging = false
	var from := other.global_position
	other.model.panic = true
	hero.model.panic = true
	Sfx.play_at("whoosh", from, 1.2, 1.2)
	var goal := home + RIM + Vector3(0, -1.5, 0)
	game._glide(Vector3(72.6, 2.0, 10.4), home + Vector3(-2, 12.0, 0), 1.5, 58.0)
	_move(func(k: float) -> void:
		var a := k * TAU * 1.1
		other.global_position = from.lerp(goal, k) + Vector3(sin(a) * 4.0, 3.0 * sin(k * PI), cos(a) * 4.0 - 4.0) * (1.0 - k)
		other.model.rotation = Vector3(k * 11.0, k * 7.0, 0), 1.5, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(1.5)
	if game._skip: return
	Sfx.play_at("clang", goal, 1.2, 1.3)
	hang_there()
	game.eye.shake(0.4)
	_shot(goal + Vector3(-5.6, 1.4, 5.0), goal + Vector3(0.4, 0.4, 0), 46.0, 14.0)
	await _o(Story.O_FINE)
	if game._skip: return
	_place(hero, Vector3(76.4, 0.02, 4.0), EAST)
	hero.model.panic = false
	hero.model.set_mood(HeroModel.Mood.WORRIED, 6.0)
	hero.model.has_seed = true
	game.hud.say("")
	var chest := hero.global_position + Vector3.UP * 0.8
	_fill(chest + Vector3(2.6, 1.8, 2.2), 1.8)
	_shot(chest + Vector3(4.0, 0.5, 1.4), chest + Vector3(0, 0.2, 0), 36.0)
	game._glide(chest + Vector3(2.5, 0.15, 0.7), chest + Vector3(0, 0.05, 0), 2.6, 34.0)
	await game._wait(1.3)
	hero.model.rotation.x = 0.0
	_move(func(k: float) -> void: hero.model.rotation.x = -0.28 * k, 0.5)
	await game._wait(1.2)


## Above the blades, with nothing but a teaspoon.
func hang_there() -> void:
	var other := game.duo.other
	other.set_physics_process(false)
	other.visible = true
	other.state = OtherHalf.State.FOLLOW
	other.model.visible = true
	other.model.spoon_in_hand = true
	other.model.point_spoon(Vector3(0.3, 1.0, -0.2))
	_hang = true
	_hung = 0.0


## The whole way from his hand into the jar, as slow as it felt.
func a_stone() -> void:
	game.start_film()
	var hero := game.hero
	var other := game.duo.other
	var blenda := game.blenda
	var rig := blenda.rig
	var home := Blenda.HOME
	var pip := game.seed_body
	hero.controllable = false
	blenda.go(Blenda.State.ACTING)
	blenda.turn_to(Vector3(74, 0, 6))
	rig.face = BlendaRig.Face.TURBO
	rig.spin = 12.0
	rig.shake = 1.0
	rig.crack(2)
	blenda.wind = 0.7
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	var from := hero.global_position + Vector3.UP * 2.3  # it was over his head a moment ago
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.squash(-0.35)
	Sfx.play("throw", 1.0, 0.7)
	var hand := Node3D.new()
	hand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(hand)
	_made.append(hand)
	hand.global_position = from
	pip.steal(hand)
	pip.visible = true
	pip.in_film = true
	pip.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.model.panic = false
	hero.model.set_mood(HeroModel.Mood.HURT, 6.0)
	var mouth := home + Vector3(0, BlendaRig.RIM + 2.2, 0)
	Engine.time_scale = 0.55
	var way := func(k: float) -> void:
		hand.global_position = from.lerp(mouth, k) + Vector3.UP * 4.5 * sin(k * PI)
		hand.rotation = Vector3(k * 7.0, k * 3.0, 0)
	_move(way, 2.1, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	var t := 0.0
	while t < 2.1 and not game._skip:
		var p := hand.global_position
		game.eye.active = false
		game.eye.camera.fov = 34.0
		game.eye.camera.look_at_from_position(p + Vector3(-3.6, 0.9, 2.6), p + Vector3(0.6, 0.1, 0))
		await game._frame()
		t += get_process_delta_time()
	# In.
	Engine.time_scale = 0.5
	_shot(home + Vector3(-1.2, BlendaRig.RIM + 5.0, 2.0), home + Vector3(0, BlendaRig.JAR_AT + 2.0, 0), 50.0, 20.0)
	_move(func(k: float) -> void: hand.global_position = mouth.lerp(home + Vector3(0.4, BlendaRig.JAR_AT + 2.0, 0.3), k), 0.45, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.45)
	Engine.time_scale = 1.0
	Sfx.quiet()
	game.hud.blink(Color(1.0, 1.0, 0.96), 0.5)
	Sfx.play("jam", 1.3, 0.8)
	Sfx.play("crack", 1.5, 0.6)
	rig.spin = 0.0
	rig.shake = 0.0
	blenda.wind = 0.0
	pip.crack()
	hero.model.crack_seed()
	rig.crack(3)
	game.eye.shake(1.0)
	_shot(home + Vector3(-9.0, 9.0, 9.0), home + Vector3(0, 9.6, 0), 46.0, 40.0)
	rig.face = BlendaRig.Face.JAM
	Debris.puff(rig.mouth(), Color("fff2c0"), 50, 0.12, 8.0, Vector3.UP * 5.0)
	await game._wait(1.5)
	if not game._skip:
		var ahead := rig.global_basis.z
		_shot(home + ahead * 14.0 + Vector3(0, 3.6, 0), home + Vector3(0, 5.8, 0), 38.0, 60.0)
		await _b(Story.B_STONE[0], BlendaRig.Face.SAD)
		await _b(Story.B_STONE[1], BlendaRig.Face.SAD)
		await _b(Story.B_STONE[2], BlendaRig.Face.GLEE)
		game.hud.say("")
	# The fuse.
	Sfx.play("zap", 1.2)
	for i in 5:
		game.counter.flicker(0.85 if i % 2 == 0 else 0.1)
		rig.face = BlendaRig.Face.OFF if i % 2 == 0 else BlendaRig.Face.GLEE
		await game._wait(0.09)
	Sfx.play("power_down", 1.2, 0.8)
	game.counter.flicker(0.0)
	game.counter.power = 0.0
	rig.face = BlendaRig.Face.OFF
	blenda._clear()
	blenda.go(Blenda.State.OFF)
	game._spent = true
	_hang = false
	game.mom.visible = false
	if game.mom.book:
		game.mom.book.visible = false
	if game._skip: return
	_shot(Vector3(70.4, 9.0, 13.0), Vector3(92.0, 5.0, -4.0), 50.0, 90.0)
	await game._wait(1.3)
	# Everything that was dinner a moment ago.
	Sfx.play_at("glass", rig.mouth(), 1.4, 0.8)
	Sfx.play_at("splat", home, 1.2, 0.6)
	rig.full = 0.0
	for i in 3:
		Debris.puff(home + Vector3(0, 9.0 - i * 2.5, 2.0), Blenda.SALSA, 50, 0.16, 7.0)
	for i in 6:  # and most of it lands where it was supposed to go
		Debris.puff(home + Vector3(-2, 12.0, 0), Blenda.SALSA, 26, 0.18, 2.4, Vector3(-12.5, 9.0, -4.8))
	_fill_the_bowl()
	Debris.puff(home + Vector3(0, 12.0, 0), Color("d8ecf4"), 50, 0.12, 9.0)
	other.global_position = home + Vector3(-6.4, 0.02, 5.4)
	other.model.rotation = Vector3(0, WEST, 0)
	other.model.hanging = false
	other.model.spoon_in_hand = false
	other.model.move(0.0, true)
	other.model.squash(0.45)
	await game._wait(1.6)
	if game._skip: return
	# It rolls all the way back to him.
	var floor_y := Seed.RADIUS
	var start := home + Vector3(-5.4, floor_y, 3.0)
	var end := Vector3(77.2, floor_y, 1.6)
	_place(hero, Vector3(75.4, 0.02, 1.6), EAST)
	hero.model.has_seed = false
	hero.model.set_mood(HeroModel.Mood.WORRIED, 30.0)
	_fill(end + Vector3(-1.2, 2.2, 2.6), 1.7, 8.0, MOON)
	_shot(Vector3(74.4, 0.9, 5.4), Vector3(78.4, 0.7, 1.0), 40.0, 9.0)
	_move(func(k: float) -> void:
		hand.global_position = start.lerp(end, k)
		hand.rotation = Vector3(0, 0, (1.0 - k) * -24.0), 2.2, Tween.EASE_OUT, Tween.TRANS_CUBIC)
	Sfx.play_at("rolling", start, 0.5, 1.4)
	await game._wait(2.4)
	if game._skip: return
	hand.rotation = Vector3(0.1, WEST, 0)
	_shot(end + Vector3(-1.5, 0.75, 0.35), end + Vector3(0, 0.02, 0), 32.0)
	game._glide(end + Vector3(-1.05, 0.42, 0.22), end, 6.0, 30.0)
	await _line(Story.R_STONE[0])
	if game._skip: return
	await _line(Story.R_STONE[1])
	if game._skip: return
	_shot(end + Vector3(2.0, 0.9, 2.3), end + Vector3(-0.9, 0.75, 0), 40.0)
	_walk(hero, end + Vector3(-0.7, -floor_y + 0.02, 0), 0.7)
	await game._wait(0.8)
	pip.hold()
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.squash(0.2)
	Sfx.play("catch", 0.8, 0.8)
	await game._wait(0.7)
	await _line(Story.R_STONE[2])


# --- one avocado -----------------------------------------------------------------------------------------------------------------------------

func one_avocado() -> void:
	_after_the_fuse()
	var hero := game.hero
	var other := game.duo.other
	var bowl := DinnerChapter.BOWL
	var card := game.card.global_position
	var a := bowl + Vector3(1.0, 0.02, 7.6)
	var b := bowl + Vector3(-1.2, 0.02, 7.4)
	_place(hero, a, WEST * 1.42)
	_place(other, b, EAST * 1.42)
	_fill((a + b) * 0.5 + Vector3(0.4, 3.2, 3.4), 1.5, 9.0, MOON)
	Sfx.tune("goodbye")
	if game._skip: return
	_shot(Vector3(71.4, 6.0, 12.6), Vector3(90.0, 6.4, -6.0), 52.0, 200.0)
	game._glide(Vector3(72.0, 4.6, 11.4), Vector3(90.0, 7.4, -4.0), 6.0, 50.0)
	await _mom(Story.M_FUSE)
	if game._skip: return
	# What it says on the card.
	_shot(card + Vector3(-3.6, 7.0, 10.0), card + Vector3(0, 6.4, 0), 44.0)
	game._glide(card + Vector3(-1.4, 3.2, 6.6), card + Vector3(-0.2, 2.4, 0), 5.6, 38.0)
	await _line(Story.R_DINNER[0])
	if game._skip: return
	await _line(Story.R_DINNER[1])
	if game._skip: return
	var middle := (a + b) * 0.5 + Vector3.UP * 0.95
	_shot(middle + Vector3(-0.6, 0.7, 6.0), middle, 36.0, 12.0)
	game._glide(middle + Vector3(-0.4, 0.5, 5.0), middle, 7.0, 34.0)
	await _o(Story.O_LIST[0])
	if game._skip: return
	await _o(Story.O_LIST[1])
	if game._skip: return
	_shot(b + Vector3(1.9, 1.3, 2.7), b + Vector3(0, 0.95, 0), 36.0)
	await _o(Story.O_LIST[2])
	if game._skip: return
	await _o(Story.O_LIST[3])
	if game._skip: return
	# He understands.
	_shot(a + Vector3(-1.9, 1.3, 2.7), a + Vector3(0, 0.95, 0), 36.0)
	game.hud.say("")
	hero.model.set_mood(HeroModel.Mood.HURT, 5.0)
	await game._wait(0.8)
	_shake_head(hero)
	await game._wait(0.6)
	_shake_head(hero)
	await game._wait(0.9)
	if game._skip: return
	_shot(middle + Vector3(-0.3, 0.35, 4.4), middle, 34.0, 12.0)
	await _o(Story.O_SPOON[0])
	if game._skip: return
	# It is only a teaspoon.
	other.model.spoon_in_hand = true
	_move(func(k: float) -> void:
		var way := Vector3(-0.2, -0.6, -0.3).slerp(Vector3(0.0, 0.05, -1.0), k)
		other.model.pose.point[0] = way.normalized()
		other.model.point_spoon(Vector3(0.0, 1.0, -0.15)), 0.7)
	await game._wait(0.5)
	await _o(Story.O_SPOON[1])
	if game._skip: return
	hero.model.pose.point[0] = Vector3(0.0, 0.05, -1.0)
	await game._wait(0.45)
	other.model.has_spoon = false
	other.model.pose.point[0] = Vector3.ZERO
	hero.model.take_spoon()
	hero.model.spoon_in_hand = true
	hero.model.point_spoon(Vector3(0.0, 1.0, -0.15))
	Sfx.play("clink", 0.7, 1.3)
	await game._wait(1.1)
	hero.model.spoon_in_hand = false
	hero.model.pose.point[0] = Vector3.ZERO
	# How somebody without wings gets up there.
	_shot(Vector3(79.0, 3.0, 12.6), Vector3(106.0, 22.5, 7.6), 56.0, 200.0)
	other.model.pose.point[1] = Vector3(0.1, 0.8, -0.9)
	await _o(Story.O_TOASTER[0])
	if game._skip: return
	var toast := DinnerChapter.TOASTER
	_fill(toast + Vector3(-3.0, 4.6, -2.2), 2.4, 9.0, MOON)
	_shot(toast + Vector3(-10.5, 7.6, -5.4), toast + Vector3(0, 1.7, 0), 40.0)
	game._glide(toast + Vector3(-9.0, 7.8, -4.6), toast + Vector3(0, 1.9, 0), 4.0, 38.0)
	await _o(Story.O_TOASTER[1])
	game.hud.say("")
	other.model.pose.point[1] = Vector3.ZERO
	if game._skip: return
	# Two of them, a last time, and what they have between them.
	_shot(middle + Vector3(0.0, 0.15, 3.8), middle + Vector3(0, 0.1, 0), 34.0, 12.0)
	for m: HeroModel in [hero.model, other.model]:
		m.pose.point[1] = Vector3(0.18, 0.95, -0.62)
	_walk_a_bit(hero, a + (b - a) * 0.24)
	_walk_a_bit(other, b + (a - b) * 0.24)
	await game._wait(0.35)
	Sfx.play("clap", 0.6, 0.8)
	Debris.puff(middle + Vector3.UP * 1.0, Color("f08ca0"), 6, 0.08, 1.4, Vector3.UP * 1.6)
	await game._wait(1.7)
	for m: HeroModel in [hero.model, other.model]:
		m.pose.point[1] = Vector3.ZERO
	if game._skip: return
	await _in_he_goes()


## No lamps, no Mom, no BLENDA, a stone with a crack in it, and a bowl with almost everything.
func _after_the_fuse() -> void:
	game.hud.cinema(true)
	game.counter.power = 0.0
	game._spent = true
	_hang = false
	var hero := game.hero
	var other := game.duo.other
	hero.set_physics_process(false)
	other.set_physics_process(false)
	if game.seed_body.state != Seed.State.HELD:
		game.seed_body.hold()
	game.seed_body.crack()
	hero.model.crack_seed()
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.panic = false
	hero.model.set_mood(HeroModel.Mood.HAPPY)
	other.model.has_seed = false
	other.model.hanging = false
	other.model.spoon_in_hand = false
	game.blenda.wind = 0.0
	game.blenda._clear()
	game.blenda.go(Blenda.State.OFF)
	game.blenda.rig.lid.visible = false
	game.blenda.rig.full = 0.0
	game.blenda.rig.crack(3)
	game.mom.visible = false
	if game.mom.book:
		game.mom.book.visible = false
	for i in 5:
		game._tick(i + 1, true)
	_fill_the_bowl()


## A place on the rim of the bowl. 0 is on the side of the window, a quarter turn on is the side of the kitchen.
func _rim(angle: float) -> Vector3:
	return DinnerChapter.BOWL + Vector3(cos(angle) * 5.16, 5.22, sin(angle) * 5.16)


## Down he goes, with this much of his legs still there. The rest of him stays where it is.
func _lay(m: HeroModel, legs: float) -> void:
	m.pose.legs = legs
	m.rotation = LYING
	m.global_position = _seat() - Basis.from_euler(LYING).y * HeroModel.LEG * legs


func _in_he_goes() -> void:
	_after_the_fuse()
	var hero := game.hero
	var other := game.duo.other
	var bowl := DinnerChapter.BOWL
	var inside := _seat()
	var m := other.model
	m.has_spoon = false
	game.hud.say("")
	_place(hero, bowl + Vector3(0.6, 0.02, 7.8), NORTH + 0.4)
	_place(other, bowl + Vector3(-1.8, 0.02, 7.2), NORTH + 0.4)
	_shot(bowl + Vector3(4.4, 7.6, 13.4), bowl + Vector3(-2.4, 5.4, 3.4), 44.0, 40.0)
	game._glide(bowl + Vector3(3.6, 8.6, 10.6), bowl + Vector3(-3.0, 4.9, 2.4), 3.0, 42.0)
	await game._wait(0.5)
	_hop(other, _rim(2.2), 3.4, 0.7)
	await game._wait(1.1)
	m.set_mood(HeroModel.Mood.WORRIED, 1.2)
	await game._wait(0.5)
	if game._skip: return
	var from := other.global_position
	var yaw := m.rotation.y
	Sfx.play_at("jump", from, 0.6)
	_move(func(k: float) -> void:
		other.global_position = from.lerp(inside - Basis.from_euler(LYING).y * HeroModel.LEG, k) + Vector3.UP * 1.5 * 4.0 * k * (1.0 - k)
		m.rotation = Vector3(LYING.x * smoothstep(0.35, 1.0, k), lerp_angle(yaw, LYING.y, smoothstep(0.0, 0.7, k)), 0), 0.62, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.62)
	Sfx.play_at("squish", inside, 0.8, 0.8)
	Debris.puff(inside + Vector3(0.4, 0.3, 0), Blenda.SALSA, 14, 0.14, 2.6)
	m.squash(0.4)
	_lay(m, 1.0)
	_place(hero, _rim(1.75), 0.52)
	await game._wait(0.7)
	if game._skip: return
	_shot(inside + Vector3(3.9, 1.9, 1.9), inside + Vector3(0.1, 0.5, 0.1), 38.0)
	game._glide(inside + Vector3(3.0, 1.45, 1.35), inside + Vector3(0, 0.45, 0.0), 9.0, 36.0)
	await game._wait(0.6)
	for s in 2:  # as in a bathtub
		m.pose.point[s] = Vector3(0.96 if s == 0 else -0.96, 0.16, 0.24)
	m.squash(0.2)
	Sfx.play_at("squish", inside, 0.4, 1.1)
	await game._wait(0.7)
	await _o(Story.O_BOWL[0])
	if game._skip: return
	await _o(Story.O_BOWL[1])
	if game._skip: return
	game.hud.say("")
	var eyes := hero.global_position + Vector3(0, 1.08, 0)
	_fill(eyes + Vector3(-1.6, 1.0, -2.6), 1.5, 6.0, MOON)
	_shot(eyes + Vector3(-1.5, 0.15, -3.6), eyes, 34.0)
	hero.model.set_mood(HeroModel.Mood.HURT, 9.0)
	for i in 6:
		Debris.puff(hero.global_position + Vector3(-0.2, 1.35, -0.42), Color("d6f2ff"), 1, 0.075, 0.5, Vector3.UP * 0.8)
		await game._wait(0.28)
	if game._skip: return
	_shot(inside + Vector3(2.7, 1.3, 0.8), inside + Vector3(0, 0.46, 0.0), 36.0)
	m.set_mood(HeroModel.Mood.HURT, 3.0)
	await _o(Story.O_BOWL[2])
	if game._skip: return
	m.set_mood(HeroModel.Mood.HAPPY)
	await _o(Story.O_BOWL[3])
	if game._skip: return
	game.hud.say("")
	# Legs, arms, a smile, one eye, the other eye. The same as in the fridge, only the other way round.
	await game._wait(0.6)
	game._glide(inside + Vector3(2.3, 1.15, 0.6), inside + Vector3(0, 0.62, 0.0), 5.0, 34.0)
	for part in 5:
		_close(m, part)
		if part == 4:  # and from here on there is only one of them playing
			Sfx.hand_over("music_alone")
		await game._wait([0.55, 0.65, 0.8, 0.9, 1.6][part])
	if game._skip: return
	# There is still one of them.
	_place(hero, _rim(1.66), 0.54)
	hero.model.set_mood(HeroModel.Mood.HURT, 20.0)
	var alone := hero.global_position
	_shot(bowl + Vector3(-4.9, 7.0, 2.4), alone + Vector3(1.6, 1.7, 1.0), 50.0, 90.0)
	game._glide(bowl + Vector3(-6.4, 8.4, 1.7), alone + Vector3(2.4, 2.5, 1.0), 9.0, 50.0)
	await game._wait(1.8)
	await _line(Story.R_ALONE)


## The other way round than in the fridge.
func _close(m: HeroModel, part: int) -> void:
	Sfx.play("pop", 0.7, [0.7, 0.86, 1.3, 1.18, 1.0][part])
	m.squash(0.16)
	match part:
		0: _move(func(k: float) -> void: _lay(m, 1.0 - k), 0.3)
		1: _move(func(k: float) -> void: m.pose.arms = Vector2.ONE * (1.0 - k), 0.3)
		2: m.show_face(2, false)
		3: m.show_face(1, false)
		4: m.show_face(0, false)


func _walk_a_bit(who: Node3D, to: Vector3) -> void:
	var from := who.global_position
	_move(func(k: float) -> void: who.global_position = from.lerp(to, k), 0.35)


## Where he lies: leaning against the side of the bowl, in the only place the moon reaches. He can see the window from here.
func _seat() -> Vector3:
	return DinnerChapter.BOWL + Vector3(-3.7, 3.35, 0.1)


const LYING := Vector3(0.8, EAST - 0.25, 0.0)


## Onion, tomatoes, chili, lemon, salt.
func _fill_the_bowl() -> void:
	if _table:
		return
	_table = Node3D.new()
	game.add_child(_table)
	_table.global_position = DinnerChapter.BOWL
	var mash := _mesh("counter/mash", 0.215, Vector3(0, 3.1, 0), 0.4, _table)
	mash.name = "Mash"
	# A piece of moonlight, exactly where he is going to lie.
	var beam := SpotLight3D.new()
	beam.light_color = MOON
	beam.light_energy = 2.6
	beam.light_specular = 0.1
	beam.light_volumetric_fog_energy = 0.0
	beam.spot_range = 13.0
	beam.spot_angle = 15.0
	beam.spot_attenuation = 0.4
	beam.spot_angle_attenuation = 0.5
	_table.add_child(beam)
	beam.look_at_from_position(_seat() + Vector3(6.2, 5.6, 3.6), _seat() + Vector3(0, 0.7, 0))


## Afterwards. He lies where he said he would.
func lay_the_table() -> void:
	_fill_the_bowl()
	if _sleeper:
		return
	_sleeper = HeroModel.new()
	_sleeper.is_the_other = true
	_sleeper.spooned = true
	_table.add_child(_sleeper)
	_sleeper.dress_as_the_other()
	_sleeper.has_spoon = false
	_sleeper.close_up(0, false, 0.0, 0.0)
	_sleeper.global_position = _seat()
	_sleeper.rotation = LYING
	var glass := game.blenda.rig._glass
	glass.visible = false


func open_one_eye(seconds: float) -> void:
	if _sleeper == null:
		return
	_sleeper.show_face(1, false)
	_sleeper.squash(-0.1)
	Sfx.play_at("pop", _sleeper.global_position, 0.6, 1.3)
	await get_tree().create_timer(seconds, false).timeout
	if is_instance_valid(_sleeper):
		_sleeper.show_face(0, false)


# --- and out ------------------------------------------------------------------------------------------------------------------------------------

func one_avocado_check() -> void:
	game.start_film()
	_action()
	var bowl := DinnerChapter.BOWL
	var card := game.card
	Sfx.music(false)
	game.hero.model.visible = false
	game.mom.visible = true
	if game.mom.book:
		game.mom.book.queue_free()
		game.mom.book = null
	game.mom.keep = [null, null]
	game.mom.reach = [0.0, 0.0]
	game.mom.watch = null
	game.mom.put(66.0)
	game.mom.goes_to = bowl.x + 1.0
	_candle = OmniLight3D.new()
	_candle.light_color = Color(1.0, 0.68, 0.34)
	_candle.omni_range = 34.0
	_candle.omni_attenuation = 1.2
	_candle.shadow_enabled = true
	_candle.light_volumetric_fog_energy = 0.4
	game.add_child(_candle)
	_made.append(_candle)
	var from := Vector3(66.0, 13.0, 15.0)
	var light := _candle
	_move(func(k: float) -> void: light.global_position = from.lerp(bowl + Vector3(3.4, 10.0, 9.0), k), 2.4, Tween.EASE_OUT)
	game.mom.look_at_point = bowl + Vector3(0, 3.4, 0)
	_shot(bowl + Vector3(-6.0, 9.4, -4.6), bowl + Vector3(2.0, 11.0, 17.0), 58.0, 40.0)
	await game.hud.fade(false, 0.3)
	await game._wait(1.6)
	await _mom(Story.M_THERE[0])
	if not game._skip:
		_shot(bowl + Vector3(2.6, 9.4, 5.4), _seat() + Vector3(0.2, 0.2, 0), 40.0)
		game._glide(bowl + Vector3(1.0, 7.4, 3.6), _seat() + Vector3(0.1, 0.35, 0), 4.4, 38.0)
		await _mom(Story.M_THERE[1])
	if not game._skip:
		game.mom.goes_to = card.global_position.x
		var place := card.line(6)
		_move(func(k: float) -> void: light.global_position = (bowl + Vector3(3.4, 10.0, 9.0)).lerp(place + Vector3(3.0, 4.0, 6.0), k), 0.8)
		_shot(place + Vector3(1.9, 5.7, 6.2), place + Vector3(1.7, 0.3, -0.2), 46.0)
		await game._wait(0.9)
		card.tick(6)
		game.hud.tick_slot(DinnerChapter.SLOTS[5], true)
		await game._wait(0.4)
		await _mom(Story.M_LAST)
		await game._wait(0.5)
	card.tick(6, true)
	await game.hud.fade(true, 0.5)
	for t in _moves:
		t.kill()
	_candle.queue_free()
	_candle = null
	game.mom.visible = false


## Over the garden. It is a very big moon.
func a_lot_longer() -> void:
	var hero := game.hero
	var m := hero.model
	hero.toy = null
	hero.set_physics_process(false)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.has_seed = true
	m.has_seed = true
	m.visible = true
	m.panic = false
	m.hanging = true
	m.move(9.0, false)
	m.position = Vector3.ZERO
	m.set_mood(HeroModel.Mood.HAPPY, 30.0)
	game.hud.say("")
	game.counter.go_outside()
	Sfx.tune("music_home")
	Sfx.music(true)
	game._focus(0.0)
	# Next to him, for a moment.
	var clock := {"t": 0.0}
	var lamp := _fill(Vector3.ZERO, 1.3, 9.0, Color(1.0, 0.78, 0.70))
	var along := func(delta: float) -> void:
		clock.t += delta
		var now: float = clock.t
		var p := Vector3(122.0 + 13.0 * now, 17.0 + 7.0 * sin(now * 0.42), 14.0 + 4.6 * now)
		_float_on(p, Vector3(13.0, 2.9 * cos(now * 0.42), 4.6), 0.55 * sin(now * 0.9))
		lamp.global_position = p + Vector3(-3.2, 1.6, 3.0)
		game.eye.active = false
		game.eye.camera.fov = 44.0
		game.eye.camera.look_at_from_position(p + Vector3(-6.4, 1.5, 6.4), p + Vector3(2.2, 0.0, 0.4))
	along.call(0.0)
	await game.hud.fade(false, 0.8)
	Sfx.play("whoosh", 0.6, 0.7)
	game._say(Story.R_FLIGHT[0])
	await _while_talking(along)
	if game._skip: return
	# And from far away. That is how it looked from the vegetable patch.
	lamp.light_energy = 0.0
	var from := Vector3(114.0, 15.0, 27.0)
	var ahead := (Counter.MOON_AT - from).normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	var high := right.cross(ahead)
	game.eye.camera.fov = 19.0
	game.eye.camera.look_at_from_position(from, from + ahead * 26.0 - high * 0.75)
	m.move(5.0, false)
	clock.t = 0.0
	var across := func(delta: float) -> void:
		clock.t += delta
		var now: float = clock.t
		var way := -8.4 + 2.05 * now
		_float_on(from + ahead * 26.0 + right * way + high * (0.75 - 0.028 * way * way), right * 2.0 - high * 0.11 * way, 0.4 + 0.3 * sin(now * 1.1))
	across.call(0.0)
	game._say(Story.R_FLIGHT[1])
	await _while_talking(across)
	while clock.t < 3.9 and not game._skip:
		await game._frame()
		across.call(get_process_delta_time())
	game.hud.say("")
	if game._skip: return
	# And then somebody switches off the moon.
	var crow := Crow.new()
	game.add_child(crow)
	_made.append(crow)
	crow.set_process(false)
	crow.set_physics_process(false)
	crow.scale = Vector3.ONE * 1.7
	Sfx.play("flap", 0.9, 0.7)
	Sfx.music(false)
	var gone := false
	var t := 0.0
	var falls := 0.0
	var there := Vector3.ZERO
	while t < 2.9 and not game._skip:
		await game._frame()
		var delta := get_process_delta_time()
		t += delta
		if not gone:
			across.call(delta)
			there = hero.global_position - from
		var x := there.dot(right)
		var k := t / 1.5  # comes down from the right, and is gone on the left
		var place := func(q: float) -> Vector3:
			return from + ahead * lerpf(18.0, 24.0, clampf(q, 0.0, 1.0)) + right * lerpf(x * 0.75 + 11.5, x * 0.75 - 11.5, q) + high * (0.6 + 21.0 * pow(q - 0.5, 2.0))
		var at: Vector3 = place.call(k)
		var next: Vector3 = place.call(k + 0.02)
		crow.look_at_from_position(at, next, (-ahead * 1.6 + high).lerp(high * 1.4 - ahead * 0.3, smoothstep(0.42, 0.85, k)), true)
		crow.scale = Vector3.ONE * 1.7
		_flap(crow, t)
		if not gone and k > 0.5:
			gone = true
			Sfx.play("caw", 1.3, 0.8)
			Sfx.play("pop", 1.2, 0.6)
			Sfx.play("flap", 0.8, 0.9)
			hero.has_seed = false
			m.has_seed = false
			m.hanging = false
			m.panic = true
			m.set_mood(HeroModel.Mood.HURT, 9.0)
			m.squash(0.4)
			game.eye.shake(0.4)
			Debris.puff(hero.global_position, Color("1c1c24"), 18, 0.12, 2.2)
			var pip := MeshInstance3D.new()
			pip.mesh = VoxelMesher.whole_mesh(Seed.cracked(), Seed.RADIUS * 2.0 / 28.0 / 1.7)
			pip.material_override = VoxelBody.MATERIAL
			crow.claws.add_child(pip)
		if gone:
			falls += delta
			hero.global_position = from + there + right * 1.2 * falls + high * (0.9 * falls - 5.2 * falls * falls)
			m.rotation += Vector3(3.6, 1.2, 4.4) * delta
	if game._skip: return
	# Nobody in front of it any more.
	await game._wait(0.5)
	Sfx.play("slam", 0.5, 0.8)
	await game.hud.fade(true, 0.12, Color(0.02, 0.02, 0.05))
	await game._wait(0.9)


func _while_talking(what: Callable) -> void:
	while game._line_left > 0.0 and not game._skip:
		await game._frame()
		what.call(get_process_delta_time())


## Head first, belly down, and turning a little.
func _float_on(at: Vector3, way: Vector3, roll: float) -> void:
	game.hero.global_position = at
	var up := way.normalized()
	var right := up.cross(Vector3.UP).normalized()
	game.hero.model.global_basis = Basis(right, up, right.cross(up)) * Basis(Vector3.UP, PI) * Basis(Vector3.UP, roll)


func _flap(crow: Crow, t: float) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		crow._wings[i].rotation.z = s * (0.35 + 0.75 * sin(t * 11.0))
		crow._tips[i].rotation.z = s * (0.25 + 0.55 * sin(t * 11.0 - 0.9))
