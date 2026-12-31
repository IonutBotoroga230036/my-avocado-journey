class_name SoilFilms
extends Node
## Everything in chapter 7 that plays by itself. Nobody saw any of it, so it is all made up: a worm with
## a moustache, the last line on Mom's list, a dinosaur, and somebody who had already been there.

const RIGHT := -PI * 0.5
const LEFT := PI * 0.5
const US := PI  ## he looks at whoever looks at the page
const WINDOW := Vector3(-124.0, 88.0, -169.4)
const LENS := 36.0
const LEFTOVERS := [["egg_half", Vector2(9.6, -37.4), 0.075, 0.4], ["apple_core", Vector2(-4.4, -35.6), 0.075, 1.3], ["tea_bag", Vector2(-8.6, -42.4), 0.075, 0.2], ["melon_rind", Vector2(0.8, -41.0), 0.075, -0.3], ["fish_bone", Vector2(-19.4, -44.6), 0.070, 0.5], ["paper_ball", Vector2(7.4, -31.0), 0.075, 0.0]]
const BANANA := Vector2(-22.4, -40.2)

var game: SoilChapter
var sledge: Sledge
var glows: Array[Node3D] = []
var gate: StaticBody3D  ## nobody goes down that road on foot

var _made: Array[Node] = []
var _moves: Array[Tween] = []
var _mom: Mom
var _kid: Kid
var _time := 0.0
var _lemon: Array[MeshInstance3D] = []
var _lemon_node: Node3D
var _lemon_talks := 0.0
var _banana: Node3D
var _rain_here := Vector3.INF  ## it rains around this place, if not around him
var _lights: Array[MeshInstance3D] = []
var _hands := [0.0, 0.0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 11


func _process(delta: float) -> void:
	_time += delta
	for who: Mom in [_mom, _kid]:
		if who and is_instance_valid(who):
			who.step(delta)
	if not game.side.on:
		_hold_the_lamp()
	if _lemon_node:
		_lemon_talks = maxf(_lemon_talks - delta, 0.0)
		var up := absf(sin(_time * 9.0)) if _lemon_talks > 0.0 else 0.0
		_lemon_node.scale = Vector3(1.0 + 0.05 * up, 1.0 + 0.16 * up, 1.0 + 0.05 * up)
		var shut := fmod(_time, 3.7) < 0.13
		_lemon[0].visible = not shut
		_lemon[1].visible = shut
	for i in glows.size():
		glows[i].rotation.z = 0.06 * sin(_time * 1.3 + i)


## The lamp is always over the middle of the picture, wherever it is seen from.
func _hold_the_lamp() -> void:
	var cam := game.eye.camera.global_transform
	var way := -cam.basis.z
	var at := cam.origin
	if way.z < -0.05:
		at += way * clampf(-cam.origin.z / way.z, 0.0, 400.0)
	game.ground.look_here(Vector2(at.x, at.y), _rain_here)
	game.ground.shine_from(game.hero.model.belly_position() + Vector3(0, 0.05, 0.75))


# --- helpers ----------------------------------------------------------------------------------------------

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


func _shot(from: Vector3, look: Vector3, fov := 45.0) -> void:
	game._camera(from, look, fov)


## The page from the front: its middle, and how far away.
func _page(at: Vector2, far: float, seconds := 0.0, fov := LENS) -> void:
	var from := Vector3(at.x, at.y + far * 0.055, far)
	var look := Vector3(at.x, at.y, Earth.WALK)
	if seconds <= 0.0:
		game._camera(from, look, fov)
	else:
		game._glide(from, look, seconds, fov)


func finish() -> void:
	for t in _moves:
		t.kill()
	_moves.clear()
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_mom = null
	_kid = null
	_rain_here = Vector3.INF
	Engine.time_scale = 1.0
	game._focus(0.0)
	game.hud.say("")
	game.hud.both(-1.0, -1.0)
	var ground := game.ground
	ground.front.visible = false
	ground.front.position = Vector3.ZERO
	for l in ground.labels:
		if is_instance_valid(l):
			l.modulate.a = 0.86
			l.scale = Vector3.ONE
	var hero := game.hero
	var h := hero.model
	h.visible = true
	h.close_up(2, true, 1.0, 1.0)
	h.rotation = Vector3(0, hero._facing, 0)
	h.position = Vector3.ZERO
	h.scale = Vector3.ONE
	h.panic = false
	h.pose.tuck = 0.0
	h.pose.point[0] = Vector3.ZERO
	h.pose.point[1] = Vector3.ZERO
	h.set_mood(HeroModel.Mood.HAPPY)
	game.seed_body.in_film = false
	hero.set_physics_process(true)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT


func _action() -> void:
	game.start_film()
	_stand_still()


func _stand_still() -> void:
	game.side.on = false
	var hero := game.hero
	hero.set_physics_process(false)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.velocity = Vector3.ZERO
	hero.model.panic = false
	hero.model.charge = 0.0
	game.digger.put_away()


func _place(at: Vector3, yaw: float) -> void:
	var hero := game.hero
	hero.global_position = at
	hero._facing = yaw
	hero.reset_physics_interpolation()
	hero.model.rotation = Vector3(0, yaw, 0)
	hero.model.position = Vector3.ZERO
	hero.model.move(0.0, true)
	hero.model.visible = true


## The ground below this place.
func _on(x: float, y: float) -> Vector3:
	return Vector3(x, game.ground.earth.floor_below(Vector2(x, y)), Earth.WALK)


func _line(text: String, who := "") -> void:
	if who == "":
		game.hud.say("")
	game._say(text, who)
	await game._read()
	game.hud.say("")


func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	what.call(0.0)
	var t := create_tween()
	t.tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)
	_moves.append(t)
	return t


func _walk(to: Vector3, seconds: float) -> void:
	var hero := game.hero
	var from := hero.global_position
	var way := to - from
	if absf(way.x) > 0.2:
		_turn((RIGHT - 0.55) if way.x > 0.0 else (LEFT + 0.55), 0.2)
	hero.model.move(way.length() / maxf(seconds, 0.05), true)
	_move(func(k: float) -> void: hero.global_position = from.lerp(to, k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_SINE).tween_callback(func() -> void: hero.model.move(0.0, true))


func _hop(to: Vector3, high: float, seconds: float) -> void:
	var hero := game.hero
	var from := hero.global_position
	hero.model.squash(-0.3)
	Sfx.play_at("jump", from, 0.5, 0.9)
	_move(func(k: float) -> void: hero.global_position = from.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR).tween_callback(func() -> void:
		hero.model.squash(0.3)
		Sfx.play_at("land", to, 0.4, 0.8))


func _turn(yaw: float, seconds := 0.35) -> void:
	var m := game.hero.model
	var from := m.rotation.y
	game.hero._facing = yaw
	_move(func(k: float) -> void: m.rotation.y = lerp_angle(from, yaw, k), seconds)


func _nod(times := 1) -> void:
	var m := game.hero.model
	_move(func(k: float) -> void: m.rotation.x = -0.22 * absf(sin(k * PI * times)), 0.45 * times, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


func _look_down(how_far: float, seconds := 0.4) -> void:
	var m := game.hero.model
	var from := m.rotation.x
	_move(func(k: float) -> void: m.rotation.x = lerpf(from, -how_far, k), seconds)


func _reach(side: int, way: Vector3, seconds := 0.25) -> void:
	var p := game.hero.model.pose
	var from := p.point[side]
	_move(func(k: float) -> void: p.point[side] = from.lerp(way, k), seconds)


## `stands`: `at` is the ground below it, and not its middle.
func _mesh(model: String, v: float, at := Vector3.ZERO, yaw := 0.0, parent: Node3D = null, stands := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var file := "res://assets/props/%s.vox" % model
	var g := VoxelGrid.load_vox(file)
	mi.mesh = VoxelMesher.model(file, v, Vector3(-g.nx * 0.5, 0.0, -g.nz * 0.5) * v if stands else Vector3.INF)
	mi.material_override = VoxelBody.PROP_MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(parent if parent else game as Node).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


func _crumbs(at: Vector2, many := 6, size := 0.16) -> void:
	Debris.puff(Vector3(at.x, at.y, -1.7), game.ground.earth.color_at(at + Vector2(0, 0.6)), many, size, 2.2, Vector3(0, 0.6, 0.8))


# --- what lies around down there -----------------------------------------------------------------------------------

func furnish() -> void:
	game.coat = Coat.new()
	game.add_child(game.coat)
	game.coat.visible = false
	await Loading.breath()
	sledge = Sledge.new()
	sledge.hero = game.hero
	sledge.coat = game.coat
	sledge.ground = game.ground
	game.add_child(sledge)
	await Loading.breath()
	# Two of them that have never needed the sun.
	for g: Array in [["glow_a", Vector2(-38.6, -108.75), 0.09], ["glow_b", Vector2(-27.6, -108.75), 0.09], ["glow_a", Vector2(-41.0, -108.3), 0.07], ["glow_b", Vector2(-25.6, -108.6), 0.07]]:
		var n := _mesh("soil/" + g[0], g[2], Vector3(g[1].x, g[1].y, -4.2), g[1].x, null, true)
		glows.append(n)
		var l := OmniLight3D.new()
		l.light_color = Color(0.55, 1.0, 0.80) if g[0] == "glow_a" else Color(1.0, 0.80, 0.50)
		l.light_energy = 1.1
		l.omni_range = 5.0
		l.light_volumetric_fog_energy = 0.0
		l.position = Vector3(0, 1.4, 0.9)
		n.add_child(l)


	# The floor of the last room: two hollows next to each other, and a small hole between them. He
	# walks over all of that. It is not for walking.
	var g := VoxelGrid.load_vox("res://assets/props/soil/last_floor.vox")
	var ground := MeshInstance3D.new()
	ground.mesh = VoxelMesher.whole_mesh(g, 0.125, Vector3(-g.nx * 0.5, -14.0, -g.nz) * 0.125)
	ground.material_override = VoxelBody.PROP_MATERIAL
	ground.position = Vector3(Underground.HOLE, Underground.FLOOR, -0.25)
	game.add_child(ground)
	gate = StaticBody3D.new()
	gate.collision_mask = 0
	var closed := CollisionShape3D.new()
	var board := BoxShape3D.new()
	board.size = Vector3(0.6, 24.0, 5.4)
	closed.shape = board
	gate.add_child(closed)
	gate.position = Vector3(-13.6, -62.4, -2.75)
	game.add_child(gate)
	var step := StaticBody3D.new()
	step.collision_layer = Earth.LAYER
	step.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14.5, 1.0, 5.5)
	shape.shape = box
	step.add_child(shape)
	step.position = Vector3(Underground.HOLE, Underground.FLOOR - 0.5, -2.75)
	game.add_child(step)


## Everything that has ever gone missing in this house, a box that nobody should open yet, and somebody
## who has gone up instead of down.
func hide_things() -> void:
	for t: Array in [["garden/shiny_marble", 0.075, Vector2(-45.4, -4.4), "marble", Vector3.ZERO], ["fine/toy_car", 0.085, Vector2(-21.6, 8.6), "car", Vector3(0.2, 0.5, 0.5)], ["fine/sock", 0.085, Vector2(15.0, 10.6), "sock", Vector3(0.2, 0.3, -0.5)],
			["garden/shiny_key", 0.085, Vector2(20.6, -9.4), "key", Vector3(0.3, 0.2, 0.9)], ["soil/paper_ball", 0.075, Vector2(-11.6, -33.4), "homework", Vector3.ZERO], ["garden/shiny_star", 0.085, Vector2(-3.0, -41.6), "star", Vector3(0.1, 0.3, 0.3)]]:
		var thing := LostThing.hide_at(game, game.hero, t[0], t[1], t[2], Story.R_FOUND[t[3]], t[4])
		thing.found.connect(func(line: String) -> void: game._chat("", [line]))
	# Buried in the summer when he was six and a half.
	var tin := _mesh("soil/tin", 0.085, Vector3(19.4, 1.4, -2.0), 0.0, null, true)
	tin.rotation.z = 0.06
	var lid := Node3D.new()
	game.add_child(lid)
	lid.position = Vector3(19.4 - 0.06, 1.4 + 20 * 0.085, -3.0)
	lid.rotation.z = 0.06
	_mesh("soil/tin_lid", 0.085, Vector3(0, 0, 1.0), 0.0, lid, true)
	var deep := game.hide_sticker("deep", Vector3(19.4, 3.0, Earth.WALK + 0.6))
	if deep:
		deep.found.connect(func(_look: String) -> void:
			Sfx.play("creak", 0.6, 1.2)
			_move(func(k: float) -> void: lid.rotation.x = -1.7 * k, 0.6))
	game.hide_sticker("worm", Vector3(9.6, 18.9, Earth.WALK + 0.5))


## The tunnel that he has already dug, for whoever starts again from here.
func dig_in() -> void:
	for p: Vector2 in [Vector2(-29.6, -0.4), Vector2(-28.4, -1.2), Vector2(-27.0, -1.6), Vector2(-25.6, -1.7), Vector2(-24.4, -1.8), Vector2(-23.2, -2.0)]:
		game.ground.earth.dig(p, 1.42)


## Thursday, all of it, forty meters down.
func after_the_landslide() -> void:
	if _lemon_node:
		return
	var earth := game.ground.earth
	for l: Array in LEFTOVERS:
		var at: Vector2 = l[1]
		earth.dig(at + Vector2(0, 0.75), 1.5)
		var floor_ := earth.floor_below(at + Vector2(0, 0.8), 3.0)
		_mesh("soil/" + l[0], l[2], Vector3(at.x, floor_ - 0.05, -2.6), l[3], null, true)
	earth.dig(BANANA + Vector2(0, 1.0), 2.1)
	_banana = Node3D.new()
	game.add_child(_banana)
	_banana.position = Vector3(BANANA.x, earth.floor_below(BANANA + Vector2(0, 1.0), 4.0) - 0.05, -2.6)
	_mesh("soil/banana_peel", 0.075, Vector3.ZERO, 0.3, _banana, true)
	_lemon_node = Node3D.new()
	game.add_child(_lemon_node)
	_lemon_node.position = Vector3(Underground.LEMON.x - 1.2, earth.floor_below(Underground.LEMON + Vector2(-1.2, 1.6), 5.0) - 0.04, -2.8)
	for n: String in ["lemon_squeezed", "lemon_blink"]:
		_lemon.append(_mesh("soil/" + n, 0.078, Vector3.ZERO, 0.35, _lemon_node, true))
	game.lemon = _lemon_node
	earth.finish()


# --- nobody saw this part -------------------------------------------------------------------------------------------------

func opening() -> void:
	_action()
	var ground := game.ground
	var hero := game.hero
	for l in ground.labels:
		l.modulate.a = 0.0
	ground.front.visible = true
	ground.set_mood("rain", 0.0)
	_place(Underground.spot(Vector2(Underground.START.x, 0.0)), RIGHT)
	_somebody_is_awake()
	# A window with somebody in it who should not be there.
	_rain_here = WINDOW + Vector3(4.0, -8.0, 40.0)
	_shot(Vector3(-114.0, 72.0, -96.0), WINDOW + Vector3(0, -1.5, 0), 25.0)
	game._glide(Vector3(-117.0, 76.0, -110.0), WINDOW + Vector3(0, -0.8, 0), 11.0, 22.0)
	await game.hud.fade(false, 1.6)
	await game._wait(0.8)
	if game._skip: return
	await _line(Story.R_BED[0])
	if game._skip: return
	ground.lightning(0.8)
	await game._wait(0.7)
	Sfx.play("thunder", 0.5, 0.9)
	await _line(Story.R_BED[1])
	if game._skip: return
	# Somebody is coming up the stairs.
	for i in 2:
		Sfx.play("slipper", 0.45, 0.7)
		await game._wait(0.42)
	if game._skip: return
	_kid.look_at_point = WINDOW + Vector3(-20, 2, -20)
	await game._wait(0.35)
	var down := _kid.position
	_move(func(k: float) -> void: _kid.position = down + Vector3.DOWN * 12.0 * k, 0.28, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.35)
	if game._skip: return
	Sfx.play("click", 0.9, 0.9)
	ground.light_in_the_window(false)
	for l in _lights:
		l.visible = false
	await game._wait(1.5)
	if game._skip: return
	# And then a flashlight, under a blanket.
	Sfx.play("click", 0.6, 1.4)
	_a_tent()
	await game._wait(0.5)
	await _line(Story.R_BED[2])
	if game._skip: return
	# There he is, and there is the arrow.
	_rain_here = Vector3.INF
	var c := hero.global_position + Vector3(0, 1.0, 0)
	_fill(c + Vector3(-3.4, 2.6, 2.4), 1.7, 9.0, Color(0.80, 0.88, 1.0))
	_shot(c + Vector3(-5.6, 1.2, 1.5), Vector3(-32.0, 2.9, -3.0), 48.0)
	game._glide(c + Vector3(-4.6, 0.9, 1.2), Vector3(-32.0, 2.7, -3.0), 3.4, 46.0)
	await game._wait(1.7)
	if game._skip: return
	game._say(Story.R_BED[3])
	await game._wait(1.2)
	if game._skip: return
	# Around him to the side. The front of the garden falls away, and this is what is behind it.
	if game._shot:
		game._shot.kill()
	var cam := game.eye.camera
	var a := cam.global_transform
	var f := cam.fov
	Sfx.play("whoosh", 0.5, 0.6)
	_move(func(k: float) -> void:
		var turn := lerpf(PI * 0.94, PI * 0.5, k)
		var far := lerpf(5.0, 17.3, k)
		var from := c + Vector3(cos(turn) * far, lerpf(1.0, 0.94, k), sin(turn) * far)
		var look := c.lerp(Vector3(-40.0, 3.0, -3.0), 1.0 - smoothstep(0.0, 0.6, k))
		var b := Transform3D(Basis.IDENTITY, from).looking_at(look)
		cam.global_transform = a.interpolate_with(b, smoothstep(0.0, 0.35, k))
		cam.fov = lerpf(f, LENS, k), 2.3)
	await game._wait(0.8)
	if game._skip: return
	Sfx.play("rumble", 0.7, 1.2)
	game.eye.shake(0.5)
	_move(func(k: float) -> void:
		ground.front.position = Vector3(0, -150.0 * k * k, 10.0 * k)
		ground.front.rotation.x = 0.35 * k, 1.5, Tween.EASE_IN, Tween.TRANS_LINEAR)
	for i in 12:
		Debris.puff(Vector3(c.x + randf_range(-16, 16), -0.6, 0.8), Color("56402e"), 5, 0.22, 3.0, Vector3(0, 1.0, 3.0))
	await game._wait(1.5)
	if game._skip: return
	ground.front.visible = false
	# The page, and everything that is written on it, from the top to the bottom.
	_page(Vector2(-22.0, -3.6), 46.0, 1.5)
	var words := ground.labels.duplicate()
	words.sort_custom(func(one: Label3D, two: Label3D) -> bool: return one.position.y > two.position.y)
	await game._wait(0.9)
	for i in words.size():
		if game._skip: return
		var l: Label3D = words[i]
		Sfx.play("pop", 0.35, 0.8 + 0.05 * i)
		_move(func(k: float) -> void:
			l.modulate.a = 0.86 * minf(k * 2.0, 1.0)
			l.scale = Vector3.ONE * (k + 0.5 * sin(k * PI) + 0.001), 0.3, Tween.EASE_OUT, Tween.TRANS_QUAD)
		await game._wait(0.24)
		if i == 5:
			await game._wait(0.9)
			game._glide(Vector3(-14.0, -24.0, 186.0), Vector3(-14.0, -36.0, 0.0), 3.2, LENS)
	await game._read()
	game.hud.say("")
	await game._wait(1.6)
	if game._skip: return
	_page(Vector2(c.x, c.y), 15.0, 2.6)
	await game._wait(2.7)


## Seven years old, in his pyjamas, at half past nine.
func _somebody_is_awake() -> void:
	_kid = Kid.new()
	_kid.outfit = "pyjamas"
	game.add_child(_kid)
	_made.append(_kid)
	_kid.scale = Vector3.ONE * 0.86
	_kid.size = 0.86
	_kid.global_position = WINDOW + Vector3(1.2, -18.6, 2.2)
	_kid.rotation.y = 0.12
	_kid.look_at_point = Vector3(-60, 0, -20)
	_kid.mouth = Mom.Mouth.OPEN
	# What is below the window hides the rest of him.
	var wall := game.ground._flat_box(WINDOW + Vector3(0, -15.0, 5.2), Vector3(30, 15.0, 0.4), Color(0.050, 0.058, 0.108), true)
	_made.append(wall)
	var sill := game.ground._flat_box(WINDOW + Vector3(0, -7.6, 5.4), Vector3(17.0, 0.9, 1.0), Color(0.16, 0.17, 0.24), true)
	_made.append(sill)
	var lamp := _fill(WINDOW + Vector3(-5.0, 6.0, 9.0), 1.0, 22.0, Color(1.0, 0.82, 0.55))
	lamp.light_energy = 0.8


## He draws in there. All of this.
func _a_tent() -> void:
	var dark := Color(0.13, 0.075, 0.05)
	# The blanket, what shines through it, and whose head that is.
	for b: Array in [[0.0, -5.4, 11.0, 1.8, 0.8, Color(0.42, 0.22, 0.12)], [0.0, -3.7, 9.6, 1.8, 0.8, Color(0.46, 0.25, 0.13)], [0.0, -2.0, 7.4, 1.8, 0.8, Color(0.42, 0.22, 0.12)], [0.0, -0.6, 4.4, 1.2, 0.8, Color(0.34, 0.17, 0.10)],
			[0.0, -5.2, 8.4, 1.8, 1.0, Color(0.86, 0.56, 0.25)], [0.0, -3.7, 7.4, 1.5, 1.0, Color(1.05, 0.74, 0.36)], [0.0, -2.3, 5.2, 1.4, 1.0, Color(0.86, 0.56, 0.25)]]:
		var mi := game.ground._flat_box(WINDOW + Vector3(1.0 + b[0], b[1], b[4]), Vector3(b[2], b[3], 0.1), b[5], true)
		_made.append(mi)
	# He is busy.
	var shadow := StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.albedo_color = dark
	for mi: MeshInstance3D in _kid.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = shadow
	_kid.scale = Vector3.ONE * 0.5
	_kid.size = 0.5
	_kid.position = WINDOW + Vector3(0.2, -14.2, 1.9)
	_kid.look_at_point = WINDOW + Vector3(3.0, -7.0, 6.0)
	var pen := game.ground._flat_box(WINDOW + Vector3(3.2, -5.0, 2.4), Vector3(0.45, 2.2, 0.1), dark, true)
	_made.append(pen)
	var at := pen.position
	_move(func(k: float) -> void:
		pen.position = at + Vector3(0.7 * sin(k * 210.0), 0.35 * sin(k * 330.0), 0)
		pen.rotation.z = -0.5 + 0.12 * sin(k * 210.0), 30.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


# --- somebody lives here -------------------------------------------------------------------------------------------------

func _h(text: String) -> void:
	await _line(text, Story.HUMUS)


func somebody_lives_here() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var worm := game.worm
	var spot := _on(-21.9, -3.0)
	_page(Vector2(-18.4, spot.y + 1.9), 10.5, 1.0)
	_walk(spot, 0.7)
	await game._wait(0.8)
	if game._skip: return _worm_goes()
	# Something is coming, and it is not small.
	Sfx.play("rumble", 0.35, 1.7)
	game.eye.shake(0.25)
	for i in 5:
		_crumbs(Vector2(randf_range(-23.0, -15.0), -0.8), 4)
		if i == 1:
			_turn(LEFT + 0.6, 0.2)
		if i == 3:
			_turn(RIGHT - 0.55, 0.2)
			m.set_mood(HeroModel.Mood.WORRIED, 1.6)
		await game._wait(0.22)
	if game._skip: return _worm_goes()
	var there := Vector2(-16.6, spot.y + 1.5)
	worm.put(Vector2(-11.4, spot.y + 1.9), Vector2(-1.0, -0.06), 0.4)
	worm.crawl([there], 8.0)
	await game._wait(0.25)
	Sfx.play("pop", 1.0, 0.6)
	Sfx.play("dig", 1.0, 0.7)
	_crumbs(Vector2(-14.4, -2.6), 22, 0.22)
	game.eye.shake(0.4)
	_hop(spot + Vector3(-1.0, 0, 0), 0.8, 0.35)
	await game._wait(1.0)
	if game._skip: return _worm_goes()
	_page(Vector2(-18.8, spot.y + 0.9), 8.6, 1.4)
	m.set_mood(HeroModel.Mood.HAPPY)
	await _h(Story.HUMUS_HELLO[0])
	if game._skip: return _worm_goes()
	_page(Vector2(-17.0, spot.y + 0.9), 7.0, 1.2)
	await _h(Story.HUMUS_HELLO[1])
	if game._skip: return _worm_goes()
	# He can't see him. But there are other ways.
	_page(Vector2(-19.4, spot.y + 0.8), 6.8, 1.0)
	worm.crawl([Vector2(-18.2, spot.y + 1.35)], 3.0)
	await game._wait(0.7)
	Sfx.play("sniff", 0.9, 0.8)
	_move(func(k: float) -> void: m.rotation.x = 0.26 * sin(k * PI), 1.6, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.6)
	Sfx.play("sniff", 0.9, 0.95)
	await game._wait(0.5)
	if game._skip: return _worm_goes()
	await _h(Story.HUMUS_HELLO[2])
	if game._skip: return _worm_goes()
	_look_down(0.30)
	await game._wait(0.5)
	_look_down(0.0)
	m.squash(-0.18)
	m.set_mood(HeroModel.Mood.HAPPY)
	await _h(Story.HUMUS_HELLO[3])
	if game._skip: return _worm_goes()
	_page(Vector2(-7.0, 0.6), 27.0, 1.8)
	Sfx.play("sizzle", 0.4, 0.7)
	await _h(Story.HUMUS_HELLO[4])
	if game._skip: return _worm_goes()
	_page(Vector2(-19.4, spot.y + 1.0), 9.0, 1.2)
	await game._wait(0.9)
	await _h(Story.HUMUS_BYE)
	_worm_goes()
	_page(Vector2(-19.6, spot.y + 1.8), 12.0, 1.0)
	await game._wait(1.0)


## Over the top, around the warm part. It takes him the whole night, and that is all right.
func _worm_goes() -> void:
	game.worm.crawl([Vector2(-17.0, 1.6), Vector2(-15.4, 8.0), Vector2(-11.0, 14.0), Vector2(-3.0, 17.0), Vector2(5.0, 18.0)], 6.0)


# --- the last line on the list ---------------------------------------------------------------------------------------------

func the_last_line_on_the_list() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var ground := game.ground
	var rest := _on(12.6, -13.6)
	var cave := Vector2(13.0, rest.y + 2.2)
	_page(cave, 9.5, 1.0)
	_walk(rest, 0.8)
	await game._wait(1.0)
	if game._skip: return
	_turn(US - 0.35, 0.4)
	m.squash(0.22)
	await game._wait(0.9)
	_look_down(0.34)
	Sfx.play("heart", 0.7, 0.9)
	await game._wait(1.1)
	_look_down(0.0)
	if game._skip: return
	# Steps. Up there.
	for i in 3:
		Sfx.play("slam", 0.16 + 0.08 * i, 0.55)
		game.eye.shake(0.16 + 0.06 * i)
		_crumbs(Vector2(randf_range(9.5, 16.5), cave.y + 1.6), 5)
		if i == 1:
			_move(func(k: float) -> void: m.rotation.x = 0.36 * k, 0.4)
		await game._wait(0.62)
	if game._skip: return
	_mom_with_a_pail()
	ground.set_mood("rain", 1.6)
	_page(Vector2(20.0, 26.0), 58.0, 2.4, 40.0)
	await game._wait(2.2)
	if game._skip: return
	game._glide(Vector3(10.0, 30.0, 38.0), Vector3(31.0, 39.0, -16.0), 4.5, 40.0)
	_mom.talking = true
	await _line(Story.M_COMPOST[0], Story.MOM)
	_mom.talking = false
	if game._skip: return
	await _it_all_goes_in()
	if game._skip: return
	_mom.talking = true
	_shot(Vector3(13.0, 34.0, 26.0), Vector3(35.0, 43.5, -17.0), 34.0)
	_mom.look_at_point = Vector3(13.0, 34.0, 20.0)
	await _line(Story.M_COMPOST[1], Story.MOM)
	_mom.talking = false
	if game._skip: return
	# She takes everything along again, and goes home.
	var mom := _mom
	for side in 2:
		var mark := Node3D.new()
		mom.add_child(mark)
		mark.global_position = mom.hand_at[side]
		mom.keep[side] = mark
	for n in _made:
		if is_instance_valid(n) and n is MeshInstance3D and str(n.name).begins_with("Hers"):
			(n as Node3D).reparent(mom, true)
	mom.look_at_point = Vector3.INF
	mom.pace = 22.0
	var yaw := mom.rotation.y
	_move(func(k: float) -> void:
		mom.rotation.y = lerpf(yaw, yaw - 3.0, smoothstep(0.0, 0.28, k))
		mom.global_position = Vector3(41.0, 0.0, -20.0) + Vector3(48.0, 0, -26.0) * smoothstep(0.12, 1.3, k), 3.6, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await _line(Story.R_THURSDAY)
	if game._skip: return
	# And all of that is on top of him now.
	ground.set_mood("deep", 0.5)
	_page(Vector2(9.0, 8.0), 34.0, 0.5)
	Sfx.play("rumble", 1.0)
	game.eye.shake(0.6)
	await game._wait(0.5)
	_page(cave, 9.5, 1.0)
	_place(rest, US - 0.3)
	m.set_mood(HeroModel.Mood.WORRIED, 6.0)
	m.rotation.x = 0.3
	for i in 9:
		if game._skip: return
		_crumbs(Vector2(randf_range(9.0, 17.0), cave.y + 1.7), 10, 0.22)
		game.eye.shake(0.25 + 0.05 * i)
		if i == 4:
			m.rotation.x = 0.0
			m.panic = true
		if i > 3:
			for n in 3:
				ground.earth.fill(Vector2(randf_range(9.0, 17.0), rest.y + (i - 3) * 0.7), 1.7, 1, 9)
		await game._wait(0.16)
	Sfx.play("crash", 0.5, 0.6)
	Sfx.play("lose_seed", 0.7, 0.8)
	game._has_the_seed(false)
	await game.hud.fade(true, 0.22, Color.BLACK)
	game.eye.shake(0.0)
	Sfx.music(false)
	await game._wait(1.6)


func _mom_with_a_pail() -> void:
	_mom = Mom.new()
	_mom.outfit = "pyjamas"
	_mom.size = 2.5
	_mom.scale = Vector3.ONE * 2.5
	game.add_child(_mom)
	_made.append(_mom)
	_mom.global_position = Vector3(41.0, 0.0, -20.0)
	_mom.rotation.y = -PI * 0.5 + 0.55
	_mom.look_at_point = Vector3(12.0, 24.0, -2.0)
	_mom.shape_hand(0, "fist")
	_mom.shape_hand(1, "fist")
	# The umbrella in the hand behind her, the pail in the one in front.
	_mom.reach = [1.0, 1.0]
	_mom.hand_at = [Vector3(39.0, 39.0, -34.0), Vector3(27.0, 33.0, -9.0)]
	_mom.palm = [Vector3(1, 0, 0.6), Vector3(0, -1, 0.2)]
	var pail := _mesh("soil/pail", 0.26, Vector3(26.4, 26.0, -9.0), 0.5)
	pail.name = "HersPail"
	_made.append(pail)
	var umbrella := _mesh("soil/umbrella", 0.60, Vector3(39.6, 54.5, -31.0), 0.0)
	umbrella.rotation = Vector3(0.16, 0.0, 0.05)
	umbrella.name = "HersA"
	_made.append(umbrella)
	var torch := _mesh("soil/flashlight", 0.20, Vector3(38.2, 41.0, -30.6), 0.0)
	torch.rotation = Vector3(0.4, 0, 1.25)
	torch.name = "HersB"
	_made.append(torch)
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.92, 0.74)
	beam.light_energy = 10.0
	beam.spot_range = 70.0
	beam.spot_angle = 24.0
	beam.spot_attenuation = 0.5
	beam.light_volumetric_fog_energy = 0.6
	game.add_child(beam)
	_made.append(beam)
	beam.look_at_from_position(Vector3(30.0, 42.0, -14.0), Vector3(12.0, 20.0, -10.0))
	_fill(Vector3(27.0, 47.0, 0.0), 3.2, 26.0, Color(1.0, 0.84, 0.62))
	_fill(Vector3(20.0, 32.0, 4.0), 1.4, 26.0, Color(1.0, 0.84, 0.62))


## Everything that was left of Thursday, one after the other. The last thing takes its time.
func _it_all_goes_in() -> void:
	var pail: Node3D = null
	for n in _made:
		if is_instance_valid(n) and str(n.name).begins_with("HersPail"):
			pail = n
	var up := pail.position
	var hand := _mom.hand_at[1]
	_page(Vector2(20.0, 25.5), 34.0, 1.0, 38.0)
	await game._wait(0.7)
	if game._skip: return
	var mom := _mom
	_move(func(k: float) -> void:
		pail.rotation = Vector3(0, 0.5, 1.9 * k)
		pail.position = up + Vector3(-1.0 * k, 5.0 * k, 0)
		mom.hand_at[1] = hand + Vector3(0.6 * k, 2.6 * k, 0), 0.8, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await game._wait(0.45)
	Sfx.play("wood", 0.4, 0.7)
	var things := ["soil/lemon_squeezed", "soil/egg_half", "soil/banana_peel", "soil/tea_bag", "soil/apple_core", "soil/melon_rind", "soil/egg_half", "soil/tea_bag"]
	for i in things.size():
		if game._skip: return
		var mi := _mesh(things[i], 0.13, Vector3(21.5, 31.0, -8.0))
		_made.append(mi)
		var to := Vector3(randf_range(6.0, 18.0), 22.6, randf_range(-15.0, -7.5))
		var spin := Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-5, 5))
		_move(func(k: float) -> void:
			mi.position = Vector3(21.5, 31.0, -8.5).lerp(to, k) + Vector3.UP * (3.0 * k * (1.0 - k) - 1.0 * k * k + k)
			mi.rotation = spin * k, 0.75, Tween.EASE_IN, Tween.TRANS_QUAD).tween_callback(func() -> void:
				Sfx.play_at("splat", to, 0.35, randf_range(0.7, 1.1)))
		await game._wait(0.17)
	await game._wait(0.35)
	if game._skip: return
	# And him.
	var coat := game.coat
	coat.visible = true
	coat.with_seed = false
	coat.scale = Vector3.ONE * 2.2
	Sfx.play("heart", 1.0, 0.8)
	var from := Vector3(20.5, 32.0, -8.0)
	var to2 := Vector3(11.0, 23.6, -7.0)
	Engine.time_scale = 0.6
	_fill(from + Vector3(-2, 2, 9), 1.4, 16.0, Color(1.0, 0.92, 0.8))
	_move(func(k: float) -> void:
		var p := from.lerp(to2, k) + Vector3.UP * 1.6 * sin(k * PI)
		coat.global_transform = Transform3D((Basis(Vector3.UP, PI + 0.9 - 1.7 * k) * Basis(Vector3.RIGHT, -0.5 + 0.9 * k) * Basis(Vector3.BACK, 0.7 - 1.3 * k)).scaled(Vector3.ONE * 2.2), p)
		game.eye.camera.fov = 26.0
		game.eye.camera.look_at_from_position(p + Vector3(-1.6, 1.4, 11.0), p), 3.4, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	if game._shot:
		game._shot.kill()
	await game._wait(2.0)
	Sfx.play("heart", 1.0, 0.7)
	await game._wait(1.35)
	Engine.time_scale = 1.0
	Sfx.play("land", 0.5, 0.6)
	coat.scale = Vector3.ONE
	coat.visible = false


# --- the very bottom, he says ------------------------------------------------------------------------------------------------

func _l(text: String) -> void:
	game._say(text, Story.LEMON)
	_lemon_talks = clampf(game._line_left - 1.2, 0.8, 5.0)
	await game._read()
	_lemon_talks = 0.0
	game.hud.say("")


func the_top_and_the_bottom() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var at := _lemon_node.global_position
	var from_right := hero.global_position.x > at.x
	var spot := _on(at.x + (3.1 if from_right else -3.1), at.y + 1.5)
	var middle := Vector2((at.x + spot.x) * 0.5, at.y + 1.3)
	_page(middle, 9.0, 1.2)
	# Two eyes. They have been open for a while.
	var eyes: Array[Node3D] = []
	for s: float in [-0.42, 0.42]:
		var e := game.ground._flat_box(at + Vector3(0.36 + s, 1.02, 1.25), Vector3(0.22, 0.26, 0.05), Color(1.0, 0.98, 0.86), true)
		eyes.append(e)
		_made.append(e)
	await game._wait(0.7)
	for i in 2:
		for e in eyes: e.visible = false
		await game._wait(0.13)
		for e in eyes: e.visible = true
		await game._wait(0.32)
	if game._skip: return
	m.set_mood(HeroModel.Mood.WORRIED, 1.6)
	m.squash(-0.2)
	Sfx.play("squeak", 0.3, 0.8)
	await game._wait(0.5)
	_turn((LEFT + 0.5) if from_right else (RIGHT - 0.5), 0.2)
	await _l(Story.LEMON_BOTTOM[0])
	if game._skip: return
	# One gets used to it.
	var glow := _fill(Vector3(spot.x, at.y + 2.6, 2.0), 0.0, 9.0, Color(1.0, 0.88, 0.66))
	_move(func(k: float) -> void: glow.light_energy = 1.5 * k, 1.4)
	game.ground.set_mood("deep", 1.6)
	for e in eyes: e.visible = false
	_walk(spot, 0.7)
	await game._wait(0.8)
	_turn((LEFT + 0.5) if from_right else (RIGHT - 0.5), 0.2)
	m.set_mood(HeroModel.Mood.HAPPY)
	_page(middle, 7.4, 1.4)
	await _l(Story.LEMON_BOTTOM[1])
	if game._skip: return
	_page(Vector2(at.x + 0.5, at.y + 0.9), 5.6, 1.2)
	await _l(Story.LEMON_BOTTOM[2])
	if game._skip: return
	_page(middle, 7.0, 1.0)
	_look_down(0.32)
	m.set_mood(HeroModel.Mood.WORRIED, 7.0)
	game._wave = 0.0
	await _l(Story.LEMON_BOTTOM[3])
	if game._skip: return
	_page(Vector2(-21.0, -43.0), 21.0, 1.4)
	game._wave = 0.0
	await game._wait(2.2)
	if game._skip: return
	_page(middle, 7.0, 1.2)
	_look_down(0.0)
	await _l(Story.LEMON_BOTTOM[4])
	if game._skip: return
	m.set_mood(HeroModel.Mood.HAPPY)
	_nod(2)
	game.ground.set_mood("dark", 1.2)
	await game._wait(0.9)


# --- he always caught it -------------------------------------------------------------------------------------------------------

## Where his coat is, on the ground.
func coat_place() -> Vector2:
	return Vector2(Underground.COAT.x, game.ground.earth.floor_below(Vector2(Underground.COAT.x, -46.6)))


func he_always_caught_it() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var coat := game.coat
	coat.visible = true
	coat.with_seed = true
	var place := coat_place()
	coat.cover(place)
	var at := coat.global_position
	var spot := _on(at.x + 2.9, at.y + 0.2)
	_page(Vector2(at.x + 1.2, at.y - 0.1), 9.0, 1.2)
	_walk(spot, 0.9)
	await game._wait(1.1)
	if game._skip: return _take_it()
	# Somebody is sitting there.
	_turn(LEFT + 0.35, 0.2)
	m.squash(-0.22)
	m.set_mood(HeroModel.Mood.WORRIED, 6.0)
	Sfx.play("heart", 0.8, 1.0)
	await game._wait(0.9)
	if game._skip: return _take_it()
	_page(Vector2(at.x + 0.05, at.y - 0.32), 3.9, 2.2)
	var near := _fill(at + Vector3(1.0, 1.3, 3.0), 0.0, 6.0, Color(1.0, 0.92, 0.76))
	_move(func(k: float) -> void: near.light_energy = 2.0 * k, 1.4)
	_walk(_on(at.x + 1.5, at.y + 0.4), 1.4)
	await game._wait(1.7)
	await _line(Story.R_COAT[0])
	if game._skip: return _take_it()
	_page(Vector2(at.x + 0.6, at.y - 0.3), 5.4, 1.0)
	_turn(LEFT + 0.5, 0.2)
	_reach(0, Vector3(0.1, 0.3, -1.0))
	_reach(1, Vector3(-0.1, 0.3, -1.0))
	await game._wait(0.6)
	if game._skip: return _take_it()
	# He turns it around. There is nobody in it. Almost.
	Sfx.play("peel", 0.5, 0.8)
	_move(func(k: float) -> void:
		coat.global_transform = Transform3D(Coat.turned(lerpf(PI + 0.62, 0.22, k)), Coat.stands_at(place) + Vector3.UP * 0.12 * sin(k * PI))
		if k > 0.35:
			coat.with_seed = true, 1.1)
	await game._wait(0.75)
	Sfx.play("reunion", 0.6)
	near.light_color = Color(0.88, 1.0, 0.60)
	_reach(0, Vector3.ZERO)
	_reach(1, Vector3.ZERO)
	m.squash(-0.28)
	m.set_mood(HeroModel.Mood.HAPPY)
	_page(Vector2(at.x + 0.3, at.y - 0.25), 4.4, 1.6)
	await game._wait(0.5)
	await _line(Story.R_COAT[1])
	if game._skip: return _take_it()
	_page(Vector2(at.x + 0.7, at.y - 0.3), 5.6, 1.0)
	await game._wait(0.4)
	# And there it is again.
	var seed_body := game.seed_body
	var out := coat.global_position + Vector3(0, -0.05, 0.35)
	seed_body.hold()
	seed_body.in_film = true
	seed_body.visible = true
	coat.with_seed = false
	Sfx.play("pop", 0.8, 1.2)
	_move(func(k: float) -> void: seed_body.global_position = out.lerp(m.belly_position() + Vector3(0, 0, 0.3), k) + Vector3.UP * 1.1 * sin(k * PI), 0.5, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.52)
	seed_body.in_film = false
	game._has_the_seed(true)
	Sfx.play("catch", 0.9)
	Sfx.play("heart", 0.9)
	m.squash(0.3)
	game.ground.set_mood("deep", 1.5)
	Sfx.tune("music_soil")
	if game._skip: return _take_it()
	await _line(Story.R_COAT[2])
	if game._skip: return _take_it()
	# It is a very good coat. And right behind it something begins that goes down.
	var a := coat.global_transform
	var b := Transform3D(Coat.rests(-0.35), Vector3(place.x, place.y + 0.42, Earth.WALK + 0.35))
	_move(func(k: float) -> void: coat.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)), a.origin.lerp(b.origin, k) + Vector3.UP * 0.5 * sin(k * PI)), 0.5)
	Sfx.play("land", 0.3, 0.8)
	_turn(RIGHT - 0.5, 0.4)
	_page(Vector2(-20.0, -52.0), 17.0, 1.6)
	await game._wait(2.0)
	if game._skip: return _take_it()
	_page(Vector2(at.x + 1.4, at.y + 0.2), 12.0, 1.2)
	await game._wait(1.2)
	_take_it()


func _take_it() -> void:
	game.coat.visible = true
	game.coat.with_seed = false
	game.coat.lie_down(coat_place(), -0.35)
	game.seed_body.in_film = false
	game._has_the_seed(true)
	game.ground.set_mood("deep", 1.0)


# --- two hundred units of road -----------------------------------------------------------------------------------------------------

func down_the_road() -> void:
	game._hush()
	game.stage = Game.Stage.PLAY  # he can do something in there
	game._go(SoilChapter.Step.SLIDE)
	var hero := game.hero
	hero.set_physics_process(false)
	hero.controllable = false
	hero.model.pose.point[0] = Vector3.ZERO
	game.ground.set_mood("road", 1.5)
	Sfx.tune("music_two")
	hero.model.squash(-0.25)
	Sfx.play("whoosh", 0.5, 0.8)
	sledge.go()
	game.hud.hint(Story.Z_HOP, 5.0, true)
	var told := {}
	while sledge.gone < sledge.length - 0.5:
		await game._frame()
		if get_tree().paused:
			continue
		var side := game.side
		side.on = true
		side.far = 12.5 + clampf(sledge.fast * 0.32, 0.0, 6.0)
		side.follow = Vector3(sledge.at.x, sledge.at.y - side.rise, 0) + Vector3(sledge.way.x, sledge.way.y, 0) * clampf(sledge.fast * 0.30, 0.0, 5.0)
		for l: Array in [[13.0, 0], [66.0, 1], [Sledge.CLOSES + 0.5, 2]]:
			if sledge.gone > float(l[0]) and not told.has(l[1]):
				told[l[1]] = true
				game._hush()
				game._chat("", [Story.R_SLIDE[l[1]]])
	await _arrive()


## Out of the pipe, and into the last room there is.
func _arrive() -> void:
	game.hud.clear_hint()
	game.stage = Game.Stage.OPENING
	game.start_film()
	var hero := game.hero
	var m := hero.model
	var ground := game.ground
	var coat := game.coat
	var ball := sledge.ball()
	var from := ball.global_position
	sledge.playing = false
	if sledge._noise:
		sledge._noise.stop()
	game.side.on = false
	ground.set_mood("bottom", 1.2)
	var to := Vector3(-29.6, Underground.FLOOR + 0.80, Earth.WALK + 0.2)
	var spin := ball.rotation.z
	Sfx.hand_over("music_down_there")
	_page(Vector2(-30.0, Underground.FLOOR + 2.4), 12.0, 1.2)
	_move(func(k: float) -> void:
		ball.global_position = from.lerp(to, k)
		ball.global_position.y = lerpf(from.y, to.y, minf(k * 3.0, 1.0))
		ball.basis = Basis(Vector3.BACK, spin + (from.x - to.x) / Sledge.BALL * k) * Basis(Vector3.UP, 0.5), 1.5, Tween.EASE_OUT, Tween.TRANS_CUBIC)
	await game._wait(1.6)
	# He rocks to and fro for a while, like somebody who does not want to get up yet.
	var last := ball.basis
	_move(func(k: float) -> void: ball.basis = Basis(Vector3.BACK, 0.35 * sin(k * TAU * 1.5) * (1.0 - k)) * last, 1.1, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(1.1)
	Sfx.play("pop", 0.9, 0.9)
	Sfx.play("peel", 0.4, 1.1)
	sledge.stop()
	_stand_still()
	coat.visible = true
	coat.lie_down(Vector2(-27.4, Underground.FLOOR))
	_place(Vector3(-30.0, Underground.FLOOR, Earth.WALK), US - 0.5)
	m.squash(0.35)
	m.set_mood(HeroModel.Mood.HAPPY)
	Debris.puff(hero.global_position + Vector3.UP * 0.4, Color("caa86a"), 10, 0.12, 3.0, Vector3.UP * 3.0)
	await game._wait(0.9)
	if game._skip: return
	_turn(RIGHT - 0.6, 0.4)
	await game._wait(0.6)
	_turn(LEFT + 0.6, 0.5)
	_page(Vector2(-32.5, Underground.FLOOR + 6.0), 25.0, 4.0)
	await game._wait(1.2)
	await _line(Story.R_BOTTOM)
	if game._skip: return
	await game._wait(0.6)
	# There is green paint on the wall.
	_turn(0.4, 0.5)
	_page(Vector2(-36.4, -104.7), 7.6, 2.6)
	await game._wait(1.6)
	await _line(Story.R_BEFORE[0])
	if game._skip: return
	_page(Vector2(-33.5, -103.7), 8.4, 3.2)
	await _line(Story.R_BEFORE[1])
	if game._skip: return
	_page(Vector2(-30.6, -104.7), 7.6, 3.2)
	await _line(Story.R_BEFORE[2])
	if game._skip: return
	# Two hollows next to each other, and a small hole between them.
	game._glide(Vector3(Underground.HOLE, Underground.FLOOR + 6.4, 7.2), Vector3(Underground.HOLE, Underground.FLOOR - 0.9, -2.4), 2.6, 40.0)
	await _line(Story.R_BEFORE[3])
	if game._skip: return
	_turn(RIGHT - 0.6, 0.3)
	_page(Vector2(hero.global_position.x + 0.8, Underground.FLOOR + 1.4), 10.0, 1.0)
	await game._wait(0.5)
	_walk(Vector3(-28.6, Underground.FLOOR, Earth.WALK), 0.6)
	await game._wait(0.8)
	Sfx.play("peel", 0.5, 0.9)
	m.squash(-0.2)
	coat.carry(hero)
	await game._wait(0.6)


# --- there is room for two ----------------------------------------------------------------------------------------------------------------

const HIS := Vector3(Underground.HOLE + 2.35, Underground.FLOOR - 0.02, Earth.WALK - 0.35)
const MINE := Vector3(Underground.HOLE - 2.35, Underground.FLOOR - 0.42, Earth.WALK - 0.35)


## The last room, a little from above: one can see what is in the ground.
func _down_there(x: float, far: float, seconds := 0.0) -> void:
	var look := Vector3(x, Underground.FLOOR + 0.25, Earth.WALK)
	var from := look + Vector3(0.0, 0.40, 0.92).normalized() * far
	if seconds <= 0.0:
		game._camera(from, look, LENS)
	else:
		game._glide(from, look, seconds, LENS)


func the_place_next_to_him() -> void:
	_action()
	var coat := game.coat
	_down_there(Underground.HOLE + 1.4, 9.0, 1.4)
	_walk(Vector3(HIS.x + 1.7, Underground.FLOOR, Earth.WALK), 0.7)
	await game._wait(0.8)
	_turn(LEFT + 0.4, 0.25)
	await game._wait(0.3)
	var a := coat.global_transform
	coat._leave()
	coat.global_transform = a
	var b := Transform3D(Coat.sits(), HIS)
	_reach(0, Vector3(0.1, -0.3, -1.0))
	_reach(1, Vector3(-0.1, -0.3, -1.0))
	Sfx.play("peel", 0.5, 0.8)
	_move(func(k: float) -> void:
		coat.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)), a.origin.lerp(b.origin, k) + Vector3.UP * 0.5 * sin(k * PI)), 1.5, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await game._wait(1.5)
	coat.global_transform = b
	Sfx.play_at("land", HIS, 0.35, 0.7)
	_crumbs(Vector2(HIS.x, HIS.y - 0.3), 5, 0.12)
	_reach(0, Vector3.ZERO)
	_reach(1, Vector3.ZERO)
	if game._skip: return
	await game._wait(0.8)
	# One pat. He had always slapped him on the back a bit too hard.
	_reach(0, Vector3(0.0, 0.1, -1.0), 0.2)
	await game._wait(0.25)
	Sfx.play("clap", 0.25, 0.7)
	coat.rotation.x -= 0.06
	_reach(0, Vector3.ZERO, 0.3)
	await game._wait(0.9)
	Sfx.play("heart", 0.7, 0.8)
	await game._wait(0.8)


## The last thing in this game that needs any keys, and it needs two: one for each hand.
func with_both_hands() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var hole := Vector3(Underground.HOLE, Underground.FLOOR, Earth.WALK)
	_down_there(Underground.HOLE, 9.0, 1.6)
	_walk(hole + Vector3(-1.25, 0, 0), 0.7)
	await game._wait(0.9)
	_turn(RIGHT - 0.62, 0.3)
	await game._wait(0.4)
	# He takes it out, and puts it down in front of him.
	var seed_body := game.seed_body
	seed_body.hold()
	seed_body.in_film = true
	seed_body.visible = true
	hero.has_seed = false
	m.has_seed = false
	var up := hole + Vector3(-0.44, 0.66, 0.10)
	Sfx.play("pop", 0.6, 1.0)
	var belly := m.belly_position()
	_move(func(k: float) -> void: seed_body.global_position = belly.lerp(up, k), 0.6)
	_follow_the_light(seed_body)
	await game._wait(0.8)
	Sfx.hand_over("music_hands")
	_hands = [0.0, 0.0]
	var said := 0
	var held := 0.0
	var wait := 0.0
	var free := 0.0
	var beat := 0.0
	var ready_ := false
	var again := 0
	var alone := 0.0  # nobody holds both. Maybe he has no mouse
	var others := false
	var asked := 0.0  # seconds since it said: let go
	_down_there(Underground.HOLE - 0.3, 6.6, 9.0)
	while true:
		await game._frame()
		if game._skip:
			break
		if get_tree().paused:
			continue
		var delta := get_process_delta_time()
		var on := [Input.is_action_pressed("use") or Input.is_action_pressed("swap"), Input.is_action_pressed("alt") or Input.is_action_pressed("call")]
		for s in 2:
			_hands[s] = move_toward(_hands[s], 1.0 if on[s] else 0.0, delta * (4.0 if on[s] else 2.2))
			var side := -1.0 if s == 0 else 1.0
			m.pose.point[s] = Vector3(side * lerpf(0.75, 0.10, _hands[s]), lerpf(-0.8, -0.62, _hands[s]), -lerpf(0.30, 0.85, _hands[s])) * lerpf(0.55, 1.0, _hands[s])
		var both: float = minf(_hands[0], _hands[1])
		seed_body.global_position = up + Vector3(0, -0.10 + 0.14 * both + 0.02 * sin(_time * 2.2), 0)
		seed_body.rotation.y += delta * 0.35
		var holds: bool = on[0] and on[1]
		beat -= delta
		if holds and beat <= 0.0:
			beat = 1.25
			Sfx.play("heart", 0.75, 0.85)
			m.squash(0.04)
		if not ready_:
			alone = 0.0 if holds else alone + delta
			if alone > 8.0 and not Prompt.pad:
				alone = 0.0
				others = not others
			game.hud.both(float(on[0]), float(on[1]), Story.Z_BOTH_TOO if others else Story.Z_BOTH)
			held = held + delta if holds else 0.0
			if held > 0.7 and said < Story.R_HANDS.size() and wait <= 0.0:
				game._say(Story.R_HANDS[said])
				said += 1
				wait = game._line_left + 0.5
			if holds or game._line_left > 0.0:
				wait -= delta
			if wait <= 0.0 and game.hud._subtitle != "":
				game.hud.say("")
			if said >= Story.R_HANDS.size() and wait <= 0.0 and holds:
				ready_ = true
				free = 0.0
				Sfx.play("ui", 0.3, 0.7)
		else:
			asked += delta
			game.hud.both(float(on[0]), float(on[1]), Story.Z_LET_GO)
			if on[0] or on[1]:
				if free > 0.25 and free < 9.0:
					# He has taken it back. Everybody would.
					game._say(Story.R_HESITATE[again % Story.R_HESITATE.size()])
					again += 1
					wait = game._line_left
				free = 0.0
			else:
				free += delta
			if wait > 0.0:
				wait -= delta
				if wait <= 0.0:
					game.hud.say("")
			game.hud.hold = 0.0
			if free > 2.2:
				Playtest.write("let go", "after %.0f seconds, taken back %d times" % [asked - free, again])
				break
	game.hud.both(-1.0, -1.0)
	game.hud.say("")


## Whatever shines, shines on everything around it.
func _follow_the_light(what: Node3D) -> void:
	var l := _fill(what.global_position, 1.7, 7.5, Color(0.80, 1.0, 0.48))
	l.shadow_enabled = true
	l.light_cull_mask = 0xFFFFF & ~Underground.HE
	game.ground.belly.visible = false
	_move(func(_k: float) -> void:
		if is_instance_valid(l) and is_instance_valid(what):
			var up := what.global_position + Vector3(0, 0.25, 0.75)
			l.global_position = Vector3(up.x, maxf(up.y, Underground.FLOOR + 0.35), up.z), 9999.0)


func let_go() -> void:
	var hero := game.hero
	var m := hero.model
	var seed_body := game.seed_body
	var ground := game.ground
	var hole := Vector3(Underground.HOLE, Underground.FLOOR, Earth.WALK)
	# It takes its time.
	var from := seed_body.global_position
	var over := hole + Vector3(0, 0.55, -0.35)
	var down := hole + Vector3(0, -0.98, -0.35)
	for s in 2:
		_reach(s, Vector3(-0.7 if s == 0 else 0.7, 0.1, -0.7), 0.9)
	_move(func(k: float) -> void:
		seed_body.global_position = from.lerp(over, minf(k * 2.2, 1.0)).lerp(down, smoothstep(0.30, 1.0, k))
		seed_body.rotation.y += 0.01, 3.6, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	_down_there(Underground.HOLE - 0.2, 6.2, 3.4)
	await game._wait(1.2)
	_look_down(0.30, 1.0)
	await game._wait(2.3)
	seed_body.global_position = down
	Sfx.play("land", 0.35, 0.6)
	m.pose.point[0] = Vector3.ZERO
	m.pose.point[1] = Vector3.ZERO
	await game._wait(1.2)
	Sfx.play("heart", 0.8, 0.8)
	await game._wait(1.2)
	# He does not need this any more, either.
	_look_down(0.0, 0.5)
	_reach(0, Vector3(0.2, 0.7, -0.8), 0.3)
	m.spoon_in_hand = true
	m.point_spoon(Vector3(0, 1, -0.2))
	await game._wait(0.5)
	m.has_spoon = false
	m.spoon_in_hand = false
	_reach(0, Vector3.ZERO, 0.3)
	var spoon := MeshInstance3D.new()
	var g := VoxelGrid.load_vox("res://assets/props/film/teaspoon.vox")
	spoon.mesh = VoxelMesher.whole_mesh(g, HeroModel.SPOON_VOXEL, Vector3(-g.nx * 0.5, -g.ny * 0.24, -g.nz * 0.5) * HeroModel.SPOON_VOXEL)
	spoon.material_override = VoxelBody.MATERIAL
	spoon.position = hole + Vector3(-0.72, 0.0, -0.95)
	spoon.rotation = Vector3(-0.12, 0.35, 0.16)
	game.add_child(spoon)
	_made.append(spoon)
	Sfx.play("dig", 0.7, 0.8)
	_crumbs(Vector2(hole.x - 0.7, hole.y), 4, 0.10)
	_move(func(k: float) -> void: spoon.rotation.z = 0.16 + 0.10 * sin(k * 20.0) * (1.0 - k), 0.6)
	await game._wait(0.9)
	# And then he sits down next to it.
	_down_there(Underground.HOLE, 7.8, 3.0)
	_walk(Vector3(MINE.x, Underground.FLOOR, Earth.WALK - 0.35), 0.9)
	await game._wait(1.0)
	_turn(US - 0.28, 0.5)
	await game._wait(0.5)
	_move(func(k: float) -> void:
		hero.global_position = Vector3(MINE.x, lerpf(Underground.FLOOR, MINE.y, k), MINE.z)
		m.pose.tuck = 0.9 * k
		m.rotation.x = 0.16 * k, 0.8)
	Sfx.play("land", 0.2, 0.6)
	await game._wait(1.4)
	# He looks at him, and at it. And then he puts everything away, for good.
	_turn(RIGHT - 0.95, 0.6)
	await game._wait(1.5)
	_turn(US - 0.20, 0.6)
	m.calm = 0.35
	await game._wait(1.3)
	for part in 5:
		if game._skip: break
		_close(m, part)
		await game._wait([0.7, 0.8, 0.9, 1.5, 1.0][part])
	# It comes down softly, like a blanket.
	Sfx.play("powder", 0.35, 0.6)
	var soil := _mesh("soil/blanket", 0.125, hole + Vector3(0, -1.7, -0.35), 0.0, null, true)
	_made.append(soil)
	_move(func(k: float) -> void: soil.position.y = hole.y - 1.7 + 1.62 * k, 5.0, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	for i in 34:
		if game._skip: break
		for n in 2:
			Debris.puff(hole + Vector3(randf_range(-4.4, 4.4), 3.4, randf_range(-1.8, 1.2)), Color("5e4238").lightened(randf() * 0.15), 3, 0.11, 0.8, Vector3.DOWN)
		if i % 9 == 8:
			Sfx.play("dig", 0.14, 0.6)
		await game._wait(0.14)
	Sfx.play("heart", 0.7, 0.75)
	ground.set_mood("black", 3.0)
	await game._wait(1.6)
	Sfx.play("heart", 0.6, 0.72)
	await game.hud.fade(true, 2.2, Color.BLACK)
	Sfx.music(false)
	await game._wait(0.6)
	Sfx.play("heart", 0.5, 0.7)
	await game._wait(1.0)
	await _line(Story.R_THAT)
	await game._wait(0.5)


func _close(m: HeroModel, part: int) -> void:
	Sfx.play("pop", 0.6, [0.7, 0.86, 1.3, 1.18, 1.0][part])
	m.squash(0.12)
	match part:
		0: _move(func(k: float) -> void: m.pose.legs = 1.0 - k, 0.35)
		1: _move(func(k: float) -> void: m.pose.arms = Vector2.ONE * (1.0 - k), 0.35)
		2: m.show_face(2, false)
		3: m.show_face(1, false)
		4: m.show_face(0, false)
