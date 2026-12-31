class_name GardenFilms
extends Node
## Everything in chapter 6 that plays by itself: a flower pot, movie night, a spoon and some ants, an egg
## from the moon, and the rain.

const EAST := -PI * 0.5
const WEST := PI * 0.5
const SOUTH := PI
const NORTH := 0.0
const T := Garden.TERRACE
const DECK := Garden.TOP + 2.1
const SOIL_Y := 9.45  ## in the pot
const YARN := Vector3(82.6, 12.0, 44.2)  ## where it hangs
const WAITS := Vector3(83.4, 0.02, 36.6)  ## and this is where a cat sits down to look at it
const MIST := Vector2i(96, 64)
## What somebody seven years old draws with one finger: a tree, and who lives in it.
const DRAWING := [
	[Vector2(42, 60), Vector2(42, 40)], [Vector2(50, 60), Vector2(50, 40)],
	[Vector2(42, 40), Vector2(30, 40), Vector2(22, 32), Vector2(24, 20), Vector2(34, 11), Vector2(47, 8), Vector2(60, 12), Vector2(69, 21), Vector2(69, 32), Vector2(61, 40), Vector2(50, 40)],
	[Vector2(37, 27), Vector2(42, 22), Vector2(46, 27), Vector2(50, 22), Vector2(55, 27)],
	[Vector2(78, 14), Vector2(88, 14)], [Vector2(83, 9), Vector2(83, 19)]]

var game: GardenChapter

var _made: Array[Node] = []
var _moves: Array[Tween] = []  ## whatever is still on its way when somebody skips the film
var _yarn: Node3D
var _mom: Mom
var _kid: Kid
var _glass: Image
var _clouds: Node3D
var _time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	_time += delta
	for who: Mom in [_mom, _kid]:
		if who and is_instance_valid(who):
			who.step(delta)
	if _yarn and is_instance_valid(_yarn):
		_yarn.rotation = Vector3(0.10 * sin(_time * 1.1), 0, 0.14 * sin(_time * 0.8))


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
	Engine.time_scale = 1.0
	game._focus(0.0)
	game.hud.say("")
	var hero := game.hero
	var h := hero.model
	h.visible = true
	h.close_up(2, true, 1.0, 1.0)
	h.rotation = Vector3(0, hero._facing, 0)
	h.position = Vector3.ZERO
	h.scale = Vector3.ONE
	h.panic = false
	h.hanging = false
	h.disguised = false
	h.pose.point[0] = Vector3.ZERO
	h.pose.point[1] = Vector3.ZERO
	h.set_mood(HeroModel.Mood.HAPPY)
	if game.ride == null:
		h.spoon_in_hand = false
	game.seed_body.in_film = false
	hero.set_physics_process(true)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if game.ride:
		game.ride.process_mode = Node.PROCESS_MODE_PAUSABLE


func _action() -> void:
	game.start_film()
	var hero := game.hero
	hero.model.charge = 0.0
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	hero.model.panic = false


func _place(at: Vector3, yaw: float) -> void:
	var hero := game.hero
	hero.global_position = at
	hero._facing = yaw
	hero.reset_physics_interpolation()
	hero.model.rotation = Vector3(0, yaw, 0)
	hero.model.position = Vector3.ZERO
	hero.model.move(0.0, true)
	hero.model.visible = true


func _line(text: String, who := "") -> void:
	if who == "":
		game.hud.say("")
	game._say(text, who)
	await game._read()
	game.hud.say("")


func _says(who: Mom, text: String, label: String) -> void:
	who.talking = true
	await _line(text, label)
	who.talking = false


func _c(text: String) -> void:
	await _line(text, Story.CROW.capitalize())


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
	hero.model.rotation.y = atan2(-way.x, -way.z)
	hero.model.move(way.length() / maxf(seconds, 0.05), true)
	_move(func(k: float) -> void: hero.global_position = from.lerp(to, k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_SINE).tween_callback(func() -> void: hero.model.move(0.0, true))


func _hop(to: Vector3, high: float, seconds: float) -> void:
	var hero := game.hero
	var from := hero.global_position
	hero.model.squash(-0.3)
	Sfx.play_at("jump", from, 0.6)
	_move(func(k: float) -> void: hero.global_position = from.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR).tween_callback(func() -> void:
		hero.model.squash(0.3)
		Sfx.play_at("land", to, 0.5))


func _turn(yaw: float, seconds := 0.35) -> void:
	var m := game.hero.model
	var from := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = lerp_angle(from, yaw, k), seconds)


func _nod(times := 1) -> void:
	var m := game.hero.model
	_move(func(k: float) -> void: m.rotation.x = -0.22 * absf(sin(k * PI * times)), 0.45 * times, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


func _shake_head() -> void:
	var m := game.hero.model
	var yaw := m.rotation.y
	_move(func(k: float) -> void: m.rotation.y = yaw + 0.40 * sin(k * TAU * 2.0) * (1.0 - k * 0.5), 0.9, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


func _mesh(model: String, v: float, at := Vector3.ZERO, yaw := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.model("res://assets/props/%s.vox" % model, v)
	mi.material_override = VoxelBody.PROP_MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(parent if parent else game as Node).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


func _belly() -> Vector3:
	return game.hero.model.belly_position()


# --- he had made it ------------------------------------------------------------------------------------------------

## Down he comes, off a parasol, and into the best soil in the whole garden.
func opening() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var crow := game.crow
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.has_seed = false
	m.has_seed = false
	game.bend_bridge(0.0)
	crow.go(Lenore.State.OFF)
	crow.visible = false
	game.nest.visible = true
	m.panic = true
	m.move(8.0, false)
	hero.global_position = Vector3(90, 120, 60)
	# A quiet night in the garden.
	_shot(Vector3(40.0, 10.0, 56.0), Vector3(56.0, 25.0, 20.0), 56.0, 200.0)
	game._glide(Vector3(41.0, 11.0, 53.0), Vector3(55.0, 25.0, 20.0), 5.0, 54.0)
	await game.hud.fade(false, 1.4)
	await game._wait(1.7)
	if game._skip: return
	var a := Vector3(70.0, 74.0, 34.0)
	var b := Vector3(58.0, 27.8, 26.0)
	var c := Vector3(7.4, 10.0, 18.8)
	Sfx.play("whoosh", 0.5, 1.5)
	_move(func(k: float) -> void:
		hero.global_position = a.lerp(b, k)
		m.rotation = Vector3(k * 11.0, 1.0, k * 7.0), 0.85, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.85)
	Sfx.play_at("boing", b, 1.2, 0.8)
	Debris.puff(b, Color("f0ead8"), 14, 0.12, 4.0)
	var parasol := game.garden.body("Parasol")
	if parasol:
		parasol.wobble(1.6)
	_move(func(k: float) -> void:
		hero.global_position = b.lerp(Vector3(26.0, 14.0, 22.0), k) + Vector3.UP * 15.0 * 4.0 * k * (1.0 - k)
		m.rotation = Vector3(-k * 13.0, 1.0, k * 4.0), 0.75, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.62)
	if game._skip: return
	_shot(Vector3(15.6, 14.6, 25.2), Vector3(7.6, 10.0, 18.8), 42.0)
	m.panic = false
	_move(func(k: float) -> void:
		hero.global_position = Vector3(9.4, 21.0, 19.6).lerp(Vector3(c.x, SOIL_Y + 0.98, c.z), k)
		m.rotation = Vector3(PI, WEST, 0), 0.26, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(0.26)
	Sfx.play_at("land", c, 1.0, 0.6)
	Sfx.play_at("powder", c, 0.8, 0.7)
	Debris.puff(Vector3(c.x, SOIL_Y + 0.4, c.z), Color("50382c"), 44, 0.15, 5.0, Vector3.UP * 5.0)
	game.eye.shake(0.5)
	m.move(0.0, true)
	# Two legs, and a lot of soil.
	await game._wait(1.5)
	game._glide(Vector3(11.4, 12.5, 22.6), Vector3(7.45, 10.0, 18.8), 7.0, 34.0)
	await _line(Story.R_SOIL[0])
	if game._skip: return
	for i in 3:
		m.squash(-0.2 if i % 2 == 0 else 0.2)
		m.move(5.0, false)
		await game._wait(0.16)
	m.move(0.0, true)
	await _line(Story.R_SOIL[1])
	if game._skip: return
	Sfx.play_at("cork", c, 1.0, 0.9)
	Debris.puff(Vector3(c.x, SOIL_Y + 0.3, c.z), Color("50382c"), 26, 0.13, 4.0, Vector3.UP * 5.0)
	_move(func(k: float) -> void:
		hero.global_position = Vector3(c.x, SOIL_Y + 0.98, c.z).lerp(Vector3(c.x, SOIL_Y + 0.1, c.z), k) + Vector3.UP * 2.2 * 4.0 * k * (1.0 - k)
		m.rotation = Vector3(PI * (1.0 - k), lerp_angle(WEST, SOUTH + 0.75, k), 0), 0.5, Tween.EASE_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.55)
	m.rotation = Vector3(0, SOUTH + 0.75, 0)
	m.squash(0.35)
	m.set_mood(HeroModel.Mood.HAPPY, 3.0)
	var face := hero.global_position + Vector3.UP * 0.95
	_shot(face + Vector3(3.3, 1.5, 3.4), face, 36.0)
	game._glide(face + Vector3(2.8, 1.2, 2.9), face + Vector3(0, -0.1, 0), 5.0, 34.0)
	_fill(face + Vector3(2.0, 2.0, 2.4), 0.9, 8.0)
	await game._wait(0.7)
	_turn(SOUTH + 1.5, 0.3)
	await game._wait(0.5)
	_turn(SOUTH + 0.1, 0.4)
	await game._wait(0.6)
	_turn(SOUTH + 0.75, 0.3)
	await _line(Story.R_SOIL[2])
	if game._skip: return
	m.set_mood(HeroModel.Mood.WORRIED, 9.0)
	_move(func(k: float) -> void: m.rotation.x = -0.34 * k, 0.4)
	Sfx.play("heart", 0.6, 0.8)
	await game._wait(0.9)
	# And there it goes.
	m.rotation.x = 0.0
	_turn(EAST - 0.35, 0.3)
	crow.visible = true
	game.seed_body.visible = true
	game.seed_body.steal(crow.rig.claws)
	Sfx.play("caw", 0.8, 0.9)
	game.hud.say("")
	# Right in front of the moon, with something round in her claws.
	var from := Vector3(16.0, 11.0, 60.0)
	var at := func(turn: float, high: float, far: float) -> Vector3:
		return from + Vector3(cos(high) * cos(turn), sin(high), cos(high) * sin(turn)) * far
	var p0: Vector3 = at.call(0.92, 0.32, 34.0)
	var p1: Vector3 = at.call(0.42, 0.48, 58.0)
	var p2 := Garden.NEST + Vector3(0, 1.4, 0)
	var moon := from + Garden.MOON_DIR.normalized() * 100.0
	_shot(from, moon + Vector3(0, -3.0, 0), 28.0, 400.0)
	game._glide(from + Vector3(0.6, 0.3, 0.2), moon.lerp(p2, 0.62), 4.4, 40.0)
	_move(func(k: float) -> void:
		var q := minf(k + 0.02, 1.02)
		var here := p0.lerp(p1, k).lerp(p1.lerp(p2, k), k)
		var next := p0.lerp(p1, q).lerp(p1.lerp(p2, q), q)
		crow.global_position = here
		crow.look_at(here - (next - here), Vector3.UP)
		crow.rig.fold = smoothstep(0.93, 1.0, k)
		crow.rig.flap = 1.0 - smoothstep(0.9, 1.0, k)
		crow.rig.legs = 0.3, 4.6, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(1.4)
	Sfx.play("caw", 0.7, 0.8)
	await game._wait(3.2)


# --- movie night -------------------------------------------------------------------------------------------------------

func _family() -> void:
	if _mom:
		return
	_mom = Mom.new()
	_mom.outfit = "pyjamas"
	game.garden.room.add_child(_mom)
	_mom.global_position = Vector3(-29.0, 1.7, 25.6)
	_mom.rotation.y = PI
	_kid = Kid.new()
	game.garden.room.add_child(_kid)
	_kid.dress("pyjamas")
	_kid.global_position = Vector3(-14.4, 5.2, 25.0)
	_kid.rotation.y = PI
	for who: Mom in [_mom, _kid]:
		who.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		who.look_at_point = Vector3(-22.6, 15.0, -30.0)
		who.mouth = Mom.Mouth.SMILE
	_kid.mouth = Mom.Mouth.FLAT
	# His stands on the arm of the sofa. Hers is between them.
	var bowl := _mesh("garden/guacamole", 0.085, Vector3.ZERO, 0.6, game.garden.room)
	bowl.position = Vector3(-7.6, 12.64, 21.4)
	bowl.name = "Bowl"
	var hers := _mesh("garden/guacamole", 0.075, Vector3.ZERO, 2.0, game.garden.room)
	hers.position = Vector3(-21.7, 13.4, 19.4)
	hers.name = "Bowl2"
	for who: Mom in [_mom, _kid]:
		who.step(0.5)


func movie_night() -> void:
	_action()
	_family()
	var hero := game.hero
	_place(Vector3(1.5, 10.65, 11.6), WEST + 0.6)
	var here := hero.global_position + Vector3.UP * 0.9
	# He looks in.
	_shot(Vector3(10.6, 13.4, 9.6), Vector3(-16.0, 14.2, 22.6), 44.0, 60.0)
	game._glide(Vector3(8.6, 13.2, 10.4), Vector3(-18.0, 14.6, 23.0), 7.0, 41.0)
	await game._wait(1.4)
	_mom.mouth = Mom.Mouth.SMILE
	await _says(_mom, Story.M_BEST, Story.MOM)
	if game._skip: return
	_mom.look_at_point = _kid.head.global_position
	await _says(_mom, Story.M_EAT, Story.MOM)
	if game._skip: return
	# There is something in that bowl, and it is still full.
	var bowl := game.garden.room.get_node("Bowl") as Node3D
	var face := _kid.head.global_position + Vector3(0, 0.6, 0)
	_fill(face + Vector3(3.0, 1.0, -9.0), 1.6, 18.0, Color(0.62, 0.78, 1.0))
	_shot(Vector3(-1.4, 17.4, 10.6), Vector3(-11.4, 15.6, 23.4), 44.0)
	game._glide(Vector3(-2.4, 17.0, 12.0), Vector3(-11.2, 15.4, 23.4), 6.0, 40.0)
	_kid.look_at_point = bowl.global_position
	await game._wait(0.8)
	await _says(_kid, Story.KID_NO, Story.KID)
	if game._skip: return
	_shot(bowl.global_position + Vector3(2.6, 3.6, -5.6), bowl.global_position + Vector3(0, 1.1, 0), 36.0)
	game._glide(bowl.global_position + Vector3(2.0, 3.0, -4.6), bowl.global_position + Vector3(0, 1.1, 0), 8.0, 34.0)
	await game._wait(0.6)
	await _line(Story.R_I[0])
	if game._skip: return
	await _line(Story.R_I[1])
	if game._skip: return
	# And then he looks up.
	_shot(face + Vector3(13.6, 0.4, -5.0), face + Vector3(0, -0.6, 0), 34.0)
	await game._wait(0.5)
	_kid.look_at_point = here
	_kid.brows = 1.0
	await game._wait(0.5)
	_kid.mouth = Mom.Mouth.OPEN
	hero.model.squash(-0.2)
	Sfx.play("pop", 0.5, 1.2)
	await _says(_kid, Story.KID_WINDOW, Story.KID)
	if game._skip: return
	await _says(_mom, Story.M_NICE, Story.MOM)
	_kid.mouth = Mom.Mouth.SMILE
	if game._skip: return
	await _on_the_glass()


## Somebody comes to the window, and breathes on it.
func _on_the_glass() -> void:
	var hero := game.hero
	var garden := game.garden
	_place(GardenChapter.SILL + Vector3(0.2, 0, 4.9), WEST - 0.5)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 2.0)
	_kid.global_position = Vector3(-4.6, 4.9, 21.0)
	_kid.rotation.y = PI * 0.5
	_kid.look_at_point = hero.global_position + Vector3.UP * 0.9
	(garden.room.get_node("Bowl") as Node3D).visible = false
	_fill(Vector3(-1.6, 20.0, 14.0), 1.4, 14.0, Color(1.0, 0.86, 0.66))
	_fill(Vector3(7.0, 14.0, 16.0), 0.9, 12.0, Color(0.66, 0.78, 1.0))
	_glass = Image.create(MIST.x, MIST.y, false, Image.FORMAT_RGBA8)
	_glass.fill(Color(0.93, 0.96, 1.0, 0.0))
	var picture := ImageTexture.create_from_image(_glass)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_texture = picture
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(0.86, 0.90, 1.0)
	garden.mist.material_override = look
	garden.mist.position = Vector3(0.10, 14.7, 21.6)
	garden.mist.visible = true
	_shot(Vector3(13.6, 14.8, 26.4), Vector3(0.0, 15.3, 21.8), 42.0, 16.0)
	game._glide(Vector3(12.2, 14.6, 25.6), Vector3(0.0, 15.3, 21.6), 9.0, 40.0)
	await game._wait(1.0)
	_kid.mouth = Mom.Mouth.OPEN
	Sfx.play("inhale", 0.4, 1.4)
	_move(func(k: float) -> void:
		for y in MIST.y:
			for x in MIST.x:
				var d := Vector2((x - 48.0) / 50.0, (y - 32.0) / 33.0).length() + 0.06 * sin(x * 0.5) * sin(y * 0.6)
				_glass.set_pixel(x, y, Color(0.93, 0.96, 1.0, 0.72 * k * clampf((1.0 - d) * 4.0, 0.0, 1.0)))
		picture.update(_glass), 1.1)
	await game._wait(1.3)
	_kid.mouth = Mom.Mouth.HUM
	game._say(Story.R_ARROW[0])
	# One finger. It squeaks.
	_kid.shape_hand(1, "point")
	_kid.reach[1] = 1.0
	_kid.palm[1] = Vector3(0, 0, -1)
	var quad := (garden.mist.mesh as QuadMesh).size
	var place := func(p: Vector2) -> Vector3:
		return garden.mist.position + Vector3(-0.2, (0.5 - p.y / MIST.y) * quad.y, -(p.x / MIST.x - 0.5) * quad.x)
	# The whole picture takes four and a half seconds, on every computer.
	var dots: Array[Vector2] = []
	for line: Array in DRAWING:
		for i in range(1, line.size()):
			var last: Vector2 = line[i - 1]
			var to: Vector2 = line[i]
			var n := maxi(int(last.distance_to(to) / 1.1), 1)
			for j in range(1, n + 1):
				dots.append(last.lerp(to, float(j) / n))
	var done := 0
	var t := 0.0
	while done < dots.size():
		await game._frame()
		if game._skip: return
		t += get_process_delta_time()
		var until := mini(int(dots.size() * t / 4.5), dots.size())
		if until == done:
			continue
		if done / 24 != until / 24:
			Sfx.play("squeak", 0.16, randf_range(1.5, 1.9))
		while done < until:
			for dx in range(-1, 3):
				for dy in range(-1, 3):
					_glass.set_pixel(clampi(int(dots[done].x) + dx, 0, MIST.x - 1), clampi(int(dots[done].y) + dy, 0, MIST.y - 1), Color(0.93, 0.96, 1.0, 0.0))
			done += 1
		picture.update(_glass)
		_kid.hand_at[1] = place.call(dots[done - 1]) + Vector3(-1.0, -0.9, 0.1)
		_kid.look_at_point = place.call(dots[done - 1])
	_kid.reach[1] = 0.0
	_kid.look_at_point = hero.global_position + Vector3.UP * 0.9
	_kid.mouth = Mom.Mouth.SMILE
	await game._read()
	if game._skip: return
	_turn(WEST - 0.8, 0.4)
	await _line(Story.R_ARROW[1])
	if game._skip: return
	_nod(2)
	await game._wait(0.9)
	# He knows that tree. It is the only one.
	_turn(EAST - 0.2, 0.5)
	_shot(Vector3(0.9, 13.4, 15.0), Vector3(100.0, 44.0, 62.0), 48.0, 300.0)
	game._glide(Vector3(2.6, 13.0, 15.4), Vector3(108.0, 46.0, 66.0), 2.6, 40.0)
	await game._wait(2.4)


## They go back to their film. He is not going to see what happens in it.
func _good_night() -> void:
	if _kid:
		_kid.global_position = Vector3(-14.4, 5.2, 25.0)
		_kid.rotation.y = PI
		_kid.look_at_point = GardenChapter.SILL
	game.garden.mist.visible = _glass != null


# --- a spoon, some ants, and a joke ------------------------------------------------------------------------------------------

## It was not a good start.
func clumsy() -> void:
	_action()
	_good_night()
	var hero := game.hero
	var m := hero.model
	var ants := game.ants
	m.take_spoon()
	ants.crumbs = 3
	ants.stop_at = INF
	ants.march(GardenChapter.HOME, [], 38.0)
	_place(Vector3(3.4, 10.65, 18.8), EAST)
	_shot(Vector3(12.6, 13.4, 25.6), Vector3(7.2, 11.0, 18.8), 42.0)
	await game._wait(0.3)
	_hop(Vector3(11.0, 10.5, 18.9), 1.6, 0.5)
	await game._wait(0.55)
	# The rim of a flower pot is round.
	m.slip = 1.0
	m.panic = true
	Sfx.play_at("skid", hero.global_position, 0.6, 1.5)
	_move(func(k: float) -> void: m.rotation = Vector3(-0.5 * sin(k * 9.0) * (1.0 - k), EAST, 0.4 * sin(k * 11.0) * (1.0 - k)), 0.9, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.55)
	m.has_spoon = false
	var spoon := _mesh("film/teaspoon", HeroModel.SPOON_VOXEL)
	_made.append(spoon)
	var way := [Vector3(11.0, 11.4, 19.0), Vector3(16.6, T + 0.2, 19.4), Vector3(28.0, T + 0.2, 20.0), Vector3(17.6, T + 0.3, 29.0), Vector3(16.0, T - 0.6, 30.0)]
	var high := [1.2, 3.4, 9.0, 0.9]
	var long := [0.50, 0.42, 0.95, 0.30]
	for i in 4:
		if i == 1:
			m.slip = 0.0
			m.panic = false
			_shot(Vector3(34.6, T + 2.2, 26.8), Vector3(26.4, T + 0.6, 20.0), 46.0)
		if i == 2:  # that was a bridge
			Sfx.play_at("crack", way[2], 1.4, 1.2)
			Sfx.play_at("wood", way[2], 0.9, 1.4)
			Debris.puff(way[2], Color("e8c896"), 22, 0.10, 5.0, Vector3.UP * 4.0)
			game.eye.shake(0.4)
			var bend := game
			_move(func(k: float) -> void: bend.bend_bridge(k), 0.35, Tween.EASE_OUT, Tween.TRANS_BACK)
			ants.stop_at = 40.8
			ants.march(GardenChapter.ROAD, [], 40.0)
			ants.stop_at = ants.length()
			ants.head = ants.length()
		if i == 3:
			_shot(Vector3(21.4, T + 3.0, 34.8), Vector3(16.4, T + 0.3, 29.6), 40.0)
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var h: float = high[i]
		_move(func(k: float) -> void:
			spoon.global_position = a.lerp(b, k) + Vector3.UP * h * 4.0 * k * (1.0 - k)
			spoon.rotation += Vector3(0.35, 0.12, 0.23), long[i], Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
		await game._wait(long[i])
		if game._skip: return
		if i in [0, 2]:
			Sfx.play_at("tink", b, 1.0, 1.0 + 0.1 * i)
	Sfx.play_at("splash", way[4], 0.6, 1.6)
	spoon.visible = false
	await game._wait(0.7)
	# Forty-four faces.
	_place(Vector3(11.0, 10.5, 18.9), EAST)
	ants.crumbs = 0
	_shot(Vector3(38.6, T + 0.42, 21.6), Vector3(12.0, 8.6, 18.9), 36.0, 60.0)
	await game._wait(0.8)
	m.set_mood(HeroModel.Mood.WORRIED, 3.0)
	m.pose.point[0] = Vector3(-0.8, 0.9, -0.4)
	m.squash(-0.1)
	await _line(Story.R_CLUMSY)


## He is two days old. That is a lot.
func soft() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	_place(Vector3(22.7, T, 20.4), EAST)
	var tip := game.stick[0].global_transform * Vector3(4.4, 0.3, 0.0)
	_shot(Vector3(25.6, T + 1.9, 25.8), Vector3(23.4, T + 0.75, 20.2), 40.0)
	game._glide(Vector3(24.6, T + 1.6, 24.8), Vector3(22.9, T + 0.8, 20.2), 5.0, 38.0)
	_fill(Vector3(24.6, T + 3.4, 23.6), 1.5, 9.0)
	m.move(0.0, true)
	await game._wait(0.4)
	m.pose.point[1] = Vector3(0.25, -0.35, -1.0)
	_move(func(k: float) -> void: m.rotation.x = -0.45 * k, 0.4)
	await game._wait(0.6)
	Sfx.play_at("squish", hero.global_position, 0.8, 0.9)
	var hand := _belly() + Vector3(0.55, -0.35, 0.25)
	var blob := _mesh("toys/blob_1", 0.07, hand)
	_made.append(blob)
	m.squash(0.15)
	await game._wait(0.5)
	# He pulls, and it comes with him.
	var goo := MeshInstance3D.new()
	var box := BoxMesh.new()
	goo.mesh = box
	var green := StandardMaterial3D.new()
	green.albedo_color = Color8(158, 190, 84)
	goo.material_override = green
	game.add_child(goo)
	_made.append(goo)
	var back := hero.global_position
	_move(func(k: float) -> void:
		hero.global_position = back + Vector3(-1.3 * k, 0, 0)
		m.rotation.x = lerpf(-0.45, 0.22, k)
		var from := _belly() + Vector3(0.42, -0.10, 0.15)
		var mid := (from + hand) * 0.5 + Vector3.DOWN * 0.08 * k
		goo.global_position = mid
		box.size = Vector3(from.distance_to(hand), 0.20 - 0.12 * k, 0.20 - 0.12 * k)
		goo.rotation.z = atan2(hand.y - from.y, hand.x - from.x), 1.2, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	m.set_mood(HeroModel.Mood.WORRIED, 5.0)
	await _line(Story.R_SOFT[0])
	if game._skip: return
	Sfx.play_at("pop", hand, 0.8, 1.4)
	goo.visible = false
	m.pose.point[1] = Vector3.ZERO
	m.rotation.x = 0.0
	m.squash(-0.3)
	Debris.puff(hand, Color8(158, 190, 84), 8, 0.10, 2.4)
	_shot(tip + Vector3(3.4, 2.7, 5.4), tip + Vector3(0.1, 0.1, 0), 42.0)
	game._glide(tip + Vector3(2.4, 2.2, 4.4), tip + Vector3(-0.3, 0.2, 0), 4.0, 42.0)
	_turn(EAST + 0.0, 0.3)
	_walk(Vector3(22.3, T, 20.3), 0.7)
	await _line(Story.R_SOFT[1])


## They never forget anything.
func a_very_big_spoon() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var ants := game.ants
	_place(Vector3(24.4, T, 27.2), WEST + 0.75)
	# All of them, on the part with the avocado.
	ants.crumbs = 0
	ants.round_and_round = false
	ants.march([GardenChapter.BRIDGE + Vector3(4.0, 0.1, 0), GardenChapter.BRIDGE + Vector3(0.6, 0.1, 0)], [], 60.0)
	ants.swarm(GardenChapter.BRIDGE + Vector3(0, 0.14, 0), Vector3(1.5, 0.85, 0.0))
	_shot(GardenChapter.BRIDGE + Vector3(3.0, 2.5, 4.4), GardenChapter.BRIDGE + Vector3(-0.2, 0.1, 0), 42.0)
	game._glide(GardenChapter.BRIDGE + Vector3(1.6, 1.9, 3.4), GardenChapter.BRIDGE + Vector3(-0.1, 0.1, 0), 5.0, 40.0)
	_fill(GardenChapter.BRIDGE + Vector3(0.5, 3.0, 3.0), 1.2, 8.0)
	for i in 3:
		if i == 0:
			game._say(Story.R_LIKE)
		await game._wait(0.55)
		Sfx.play_at("nom", GardenChapter.BRIDGE, 0.4, randf_range(1.6, 2.0))
		Debris.puff(GardenChapter.BRIDGE + Vector3(0, 0.3, 0), Color8(158, 190, 84), 4, 0.08, 1.6, Vector3.UP * 1.5)
	await game._read()
	if game._skip: return
	# Something is coming out of that drain.
	var spoon := _mesh("film/teaspoon", 0.0205)
	_made.append(spoon)
	var carried := Node3D.new()
	game.add_child(carried)
	_made.append(carried)
	spoon.reparent(carried)
	spoon.position = Vector3(0, 0.1, 0)
	spoon.rotation = Vector3(PI * 0.5, 0, 0)
	ants.crumbs = 0
	ants.round_and_round = false
	ants.fast = 1.75
	ants.stop_at = INF
	ants.march([Vector3(16.0, T - 1.6, 30.0), Vector3(16.2, T + 0.05, 29.6), Vector3(18.0, T + 0.03, 28.9), Vector3(23.0, T + 0.03, 28.0)], [Vector3.LEFT, Vector3.UP, Vector3.UP, Vector3.UP])
	ants.carry(carried, 1.1)
	_shot(Vector3(21.8, T + 1.5, 34.4), Vector3(17.2, T + 0.3, 29.4), 40.0)
	game._glide(Vector3(24.0, T + 1.4, 33.8), Vector3(20.6, T + 0.5, 28.6), 4.6, 40.0)
	await game._wait(0.9)
	Sfx.play_at("tink", Vector3(16, T, 30), 0.6, 1.3)
	game._say(Story.R_ANTS[0])
	await game._wait(3.4)
	if game._skip: return
	ants.put_down()
	var rest := carried.global_transform
	_move(func(k: float) -> void: carried.global_position = rest.origin + Vector3.DOWN * 0.32 * k, 0.2)
	Sfx.play_at("tink", carried.global_position, 0.7, 0.9)
	await game._read()
	if game._skip: return
	var here := carried.global_position
	_shot(here + Vector3(4.4, 1.9, 5.2), here + Vector3(1.2, 0.8, -0.6), 40.0)
	_fill(here + Vector3(2.6, 3.4, 3.0), 1.4, 9.0)
	await game._wait(0.5)
	m.set_mood(HeroModel.Mood.HAPPY, 5.0)
	m.squash(-0.2)
	await game._wait(0.3)
	carried.visible = false
	m.take_spoon()
	m.spoon_in_hand = true
	m.point_spoon(Vector3(0.3, 1.0, -0.2))
	Sfx.play("shing", 0.6, 1.2)
	_nod(2)
	await _line(Story.R_ANTS[1])
	m.spoon_in_hand = false
	ants.round_and_round = true
	ants.fast = 2.6
	ants.crumbs = 3
	ants.march(GardenChapter.HOME)


## It has been waiting all day.
func a_bit_of_string() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var garden := game.garden
	var at := Vector3(34.0, T, 28.0)
	_place(at, EAST + 0.7)
	var door := Vector3(Garden.DOOR_X, T, 1.4)
	# There is that sound again.
	Sfx.play_at("creak", door, 0.8, 1.5)
	_shot(door + Vector3(-9.0, 3.4, 13.0), door + Vector3(0, 3.6, 0), 42.0)
	var eyes: Array[Node3D] = []
	for s: float in [-0.62, 0.62]:
		var e := garden._flat_box(door + Vector3(s, 4.4, -0.75), Vector3(0.62, 0.46, 0.1), Color(0.55, 0.95, 0.35), true)
		_made.append(e)
		eyes.append(e)
	garden.flap.rotation.x = -0.35
	await game._wait(0.9)
	for e in eyes:
		e.visible = false
	await game._wait(0.14)
	for e in eyes:
		e.visible = true
	await game._wait(0.6)
	if game._skip: return
	# He is just half an avocado. Nothing to see here.
	_shot(at + Vector3(3.6, 1.3, 2.6), at + Vector3(0, 0.8, 0), 36.0)
	m.set_mood(HeroModel.Mood.WORRIED, 2.0)
	m.squash(-0.3)
	await game._wait(0.35)
	m.disguised = true
	Sfx.play("pop", 0.8, 0.8)
	await game._wait(0.7)
	for e in eyes:
		e.visible = false
	var cat := CatRig.new()
	game.add_child(cat)
	_made.append(cat)
	cat.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	garden.open_flap(0.9)
	Sfx.play_at("door", door, 0.6, 1.4)
	var yarn := _mesh("fine/yarn", 0.048)
	_made.append(yarn)
	var walk := func(a: Vector3, b: Vector3, seconds: float) -> void:
		var way := b - a
		cat.rotation.y = atan2(-way.x, -way.z)
		var k := 0.0
		while k < seconds and not game._skip:
			await game._frame()
			var delta := get_process_delta_time()
			k += delta
			cat.global_position = a.lerp(b, minf(k / seconds, 1.0))
			cat.speed = way.length() / seconds
			cat.step(delta)
			yarn.global_position = cat.mouth.global_position + Vector3.DOWN * 0.2
			if fmod(k, 0.42) < delta:
				Sfx.play_at("land", cat.global_position, 0.16, 0.7)
		cat.speed = 0.0
	cat.jaw = 0.6
	_shot(at + Vector3(-2.2, 1.0, 1.9), Vector3(46.0, T + 3.0, 12.0), 46.0, 40.0)
	await walk.call(door + Vector3(0, 0, 1.0), Vector3(45.0, T, 14.0), 1.6)
	if game._skip: return
	_shot(at + Vector3(-4.8, 3.2, 6.2), at + Vector3(3.2, 1.6, -1.6), 46.0, 30.0)
	await walk.call(Vector3(45.0, T, 14.0), at + Vector3(4.6, 0, -4.6), 1.9)
	if game._skip: return
	# It puts something down.
	cat.look_at_point = at + Vector3.UP * 0.8
	cat.jaw = 0.0
	var from := yarn.global_position
	var to := at + Vector3(1.5, 0.6, -1.0)
	var idle := {"on": true}
	var breathe := func() -> void:
		while idle.on and is_instance_valid(cat):
			await game._frame()
			if is_instance_valid(cat):
				cat.step(get_process_delta_time())
	breathe.call()
	_move(func(k: float) -> void:
		yarn.global_position = from.lerp(to, k) + Vector3.DOWN * 0.0 + Vector3.UP * absf(sin(k * PI * 2.0)) * 0.5 * (1.0 - k)
		yarn.rotation = Vector3(-k * 6.0, 0, 0), 0.8, Tween.EASE_OUT)
	Sfx.play_at("land", to, 0.3, 1.5)
	await _line(Story.R_STRING[0])
	if game._skip:
		idle.on = false
		return
	_shot(at + Vector3(2.4, 1.5, 3.6), at + Vector3(0.5, 0.8, -0.3), 38.0)
	m.show_face(1, false)
	await game._wait(0.6)
	m.disguised = false
	await _line(Story.R_STRING[1])
	if game._skip:
		idle.on = false
		return
	# A spoon and a string. Every child knows what that is.
	m.spoon_in_hand = true
	m.point_spoon(Vector3(0.10, 0.75, -0.75))
	m.pose.point[1] = Vector3(0.1, 0.4, -0.9)
	m.set_mood(HeroModel.Mood.HAPPY, 5.0)
	Sfx.play("twang", 0.8, 1.2)
	_turn(EAST + 0.8, 0.2)
	cat.pupils = 1.0
	cat.wiggle = 1.0
	_shot(at + Vector3(-3.4, 2.4, 4.4), at + Vector3(2.2, 1.9, -2.2), 44.0, 20.0)
	_fill(at + Vector3(-1.0, 4.4, 4.0), 1.2, 12.0)
	var line := MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	line.material_override = Bow.twine_material()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(line)
	_made.append(line)
	game._say(Story.R_STEER)
	var t := 0.0
	while (t < 3.4 or game._line_left > 0.0) and not game._skip:
		await game._frame()
		t += get_process_delta_time()
		var tip := m._spoon_held.global_transform * Vector3(0, 1.30, 0)
		var swing := sin(t * 2.6)
		yarn.global_position = tip + Vector3(1.0 + 0.4 * absf(swing), -0.4, -0.9) + Vector3(0.7, 0, 0.8) * swing * 1.5
		cat.look_at_point = yarn.global_position
		var im: ImmediateMesh = line.mesh
		im.clear_surfaces()
		Bow.draw_twine(im, tip, yarn.global_position + Vector3.UP * 0.35, 0.3, game.eye.camera, 0.05)
	idle.on = false
	cat.wiggle = 0.0


# --- the moon has laid an egg -----------------------------------------------------------------------------------------------------

func the_moon_has_laid_an_egg() -> void:
	_action()
	var crow := game.crow
	var ride := game.ride
	var wall := Vector3(30.0, 10.3, 130.7)
	var ray := PhysicsRayQueryParameters3D.create(wall + Vector3.UP * 5.0, wall + Vector3.DOWN * 4.0, 0b11)
	var hit := game.get_world_3d().direct_space_state.intersect_ray(ray)
	var home: Vector3 = hit.position if hit else wall
	if ride:
		ride.process_mode = Node.PROCESS_MODE_DISABLED
	crow.visible = true
	crow.go(Lenore.State.OFF)
	crow.global_position = home
	crow.rotation = Vector3(0, -PI * 0.5 - 0.25, 0)
	var rig := crow.rig
	rig.fold = 1.0
	rig.flap = 0.0
	rig.legs = 1.0
	rig.spread = 0.0
	rig.angry = 0.0
	rig.body.rotation = Vector3.ZERO
	game.seed_body.visible = true
	game.seed_body.in_film = true
	var egg := home + Vector3(-2.3, 0.62, -0.45)
	var cradle := Node3D.new()
	game.add_child(cradle)
	_made.append(cradle)
	cradle.global_position = egg
	game.seed_body.steal(cradle)
	rig.look_at_point = egg
	# A wall, a bird, and a very big moon.
	var to_moon := Garden.MOON_DIR.normalized()
	var her := home + Vector3(-0.4, 2.6, 0)
	_shot(her - to_moon * 22.0 + Vector3(0, 0.6, 0), her + Vector3(-0.8, -0.7, 0), 25.0, 400.0)
	game._glide(her - to_moon * 17.0 + Vector3(0, 0.8, 0), her + Vector3(-0.8, -0.8, 0), 6.4, 25.0)
	_fill(her + Vector3(-6.0, 1.6, -5.0), 2.6, 15.0, Color(0.72, 0.80, 1.0))
	_fill(egg + Vector3(-1.6, 1.4, -1.8), 0.8, 5.0)
	await game._wait(1.1)
	rig.nod = 0.2
	rig.talking = 1.6
	crow.voice(1.0, 0.9)
	await _c(Story.CROW_EGG[0])
	if game._skip: return
	rig.nod = -0.5
	rig.beak = 1.0
	rig.fold = 0.35
	rig.flap = 0.8
	crow.voice(1.2, 1.1)
	game.hud.name_card(Story.CROW, Story.CROW_LINE, 4.4)
	await _c(Story.CROW_EGG[1])
	if game._skip: return
	game.hud.say("")
	rig.beak = 0.0
	rig.fold = 1.0
	rig.flap = 0.0
	rig.nod = 0.35
	_shot(egg + Vector3(-2.6, 0.9, -2.9), egg + Vector3(0.6, 0.55, 0.0), 40.0)
	game._glide(egg + Vector3(-2.1, 0.8, -2.4), egg + Vector3(0.5, 0.45, 0.0), 2.4, 38.0)
	await game._wait(1.8)
	if game._skip: return
	# Somebody is looking up at her.
	if ride:
		var cat := ride.cat
		cat.global_position = Vector3(38.6, 0.05, 112.0)
		cat.rotation.y = atan2(cat.global_position.x - home.x, cat.global_position.z - home.z)
		cat.reset_physics_interpolation()
		var crig := ride.rig
		crig.speed = 0.0
		crig.leap = 0.0
		crig.pitch = 0.0
		crig.jaw = 0.0
		crig.height = 1.3
		crig.look_at_point = her
		crig.pupils = 1.0
		crig.wiggle = 1.0
		ride._ring.visible = false
		ride._yarn.visible = false
		ride._twine.visible = false
		crig.step(0.016)
		ride._sit()
		rig.look_at_point = cat.global_position + Vector3.UP * 3.0
	rig.nod = 0.0
	_shot(Vector3(33.4, 7.0, 123.6), Vector3(38.4, 3.3, 112.0), 40.0, 13.0)
	game._glide(Vector3(34.0, 6.6, 122.0), Vector3(38.4, 3.5, 112.0), 2.0, 38.0)
	_fill(Vector3(34.0, 7.0, 119.0), 1.6, 14.0, Color(0.80, 0.86, 1.0))
	Sfx.play("meow", 0.7, 1.0)
	await game._wait(1.3)
	if game._skip: return
	rig.angry = 1.0
	rig.puff = 1.0
	crow.voice(1.4, 0.8)
	rig.beak = 1.0
	rig.fold = 0.2
	_shot(her + Vector3(-6.0, -0.6, -6.6), her + Vector3(-0.2, -0.7, 0), 38.0)
	await game._wait(1.1)
	rig.beak = 0.0
	rig.puff = 0.0
	rig.angry = 0.0
	if ride:
		ride._yarn.visible = true
		ride._twine.visible = true


func hang_up_the_yarn() -> void:
	if _yarn:
		return
	_yarn = Node3D.new()
	_yarn.position = YARN + Vector3.UP * 12.0
	game.add_child(_yarn)
	var ball := _mesh("fine/yarn", 0.048, Vector3(0, -12.0, 0), 0.0, _yarn)
	ball.name = "Ball"
	var rod := game.garden._flat_box(Vector3.ZERO, Vector3(0.07, 11.6, 0.07), Color8(214, 92, 84), false)
	rod.reparent(_yarn)
	rod.position = Vector3(0, -5.9, 0)


func yarn_at() -> Vector3:
	return (_yarn.get_node("Ball") as Node3D).global_position if _yarn else YARN


## He must be hungry.
func a_worm() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var crow := game.crow
	var rig := crow.rig
	var ride := game.ride
	var cat := ride.cat
	ride.process_mode = Node.PROCESS_MODE_DISABLED
	cat.global_position = Vector3(82.0, 0.0, 58.0)
	cat.rotation.y = -2.2
	cat.reset_physics_interpolation()
	var crig := ride.rig
	crig.speed = 0.0
	crig.leap = 0.0
	crig.pitch = 0.0
	crig.jaw = 0.0
	crig.height = CatRig.STAND
	crig.step(0.016)
	ride._sit()
	ride._ring.visible = false
	var top := Vector3(88.0, 11.0, 66.0)
	crow.go(Lenore.State.OFF)
	crow.global_position = top
	rig.beak = 0.0
	rig.angry = 0.0
	rig.fold = 0.0
	rig.flap = 1.0
	rig.legs = 0.4
	rig.body.rotation = Vector3.ZERO
	game.seed_body.steal(rig.claws)
	var bait := cat.global_position + ride.forward() * 6.0 + Vector3.UP * 4.0
	ride._yarn.global_position = bait
	crow.look_at(crow.global_position - (bait - top) * Vector3(1, 0, 1), Vector3.UP)
	rig.look_at_point = rig.claws.global_position + Vector3.DOWN
	_fill(top + Vector3(-4.0, 1.0, -4.6), 2.6, 14.0, Color(0.74, 0.82, 1.0))
	_shot(top + Vector3(-5.4, -1.6, -7.4), top + Vector3(0, 0.3, 0), 42.0)
	_move(func(k: float) -> void: crow.global_position = top + Vector3.UP * 0.4 * sin(k * 22.0), 5.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.4)
	await _c(Story.CROW_WORM[0])
	if game._skip: return
	rig.look_at_point = bait
	rig.beak = 0.7
	_fill(bait + Vector3(1.0, 4.0, 3.0), 1.6, 12.0)
	_shot(top + Vector3(3.4, 2.6, 4.6), bait + Vector3(-0.8, 0.0, -0.8), 38.0, 40.0)
	game._glide(top + Vector3(2.4, 0.6, 3.4), bait + Vector3(-0.6, 0.0, -0.6), 3.0, 34.0)
	await _c(Story.CROW_WORM[1])
	if game._skip: return
	for t in _moves:
		t.kill()
	# There is somebody at the other end of that worm.
	Sfx.play_at("whoosh", top, 1.0, 1.1)
	_shot(cat.global_position + Vector3(9.0, 3.0, 9.0), cat.global_position + Vector3(1.0, 4.0, 1.0), 52.0, 60.0)
	_move(func(k: float) -> void: crow.global_position = top.lerp(bait + Vector3(0, -0.6, -0.8), k), 0.34, Tween.EASE_IN)
	await game._wait(0.34)
	Sfx.play_at("twang", bait, 1.2, 0.7)
	rig.beak = 0.0
	ride._yarn.visible = false
	ride._twine.visible = false
	var seat := hero.global_position
	m.set_mood(HeroModel.Mood.HURT, 4.0)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var yarn := _mesh("fine/yarn", 0.048)
	_made.append(yarn)
	var line := MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	line.material_override = Bow.twine_material()
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(line)
	_made.append(line)
	# He is going to meet the tree on the side without steps.
	var out := Vector3(-0.55, 0, 0.835)
	var on_the_bark := func(y: float) -> Vector3:
		return Vector3(Garden.TREE.x, y, Garden.TREE.z) + out * (Garden.bark(y) + 0.25)
	var facing := atan2(-out.x, -out.z)
	var trunk: Vector3 = on_the_bark.call(13.0)
	var fly := func(k: float) -> Vector3:
		var p := bait.lerp(Vector3(94.0, 27.0, 62.0), k)
		return p + Vector3(-13.0 * sin(k * PI), 6.0 * sin(k * PI), 9.0 * sin(k * PI))
	m.panic = false
	m.hanging = true
	var t := 0.0
	var long := 2.3
	Sfx.play("whoosh", 0.7, 0.8)
	while t < long and not game._skip:
		await game._frame()
		t += get_process_delta_time()
		var k := clampf(t / long, 0.0, 1.0)
		var p: Vector3 = fly.call(k)
		var q: Vector3 = fly.call(k + 0.02)
		crow.global_position = p
		if p.distance_to(q) > 0.01:
			crow.look_at(p - (q - p), Vector3.UP)
		var bill := rig.bill.global_position
		yarn.global_position = bill + Vector3.DOWN * 0.3
		var behind: Vector3 = fly.call(maxf(k - 0.10, 0.0))
		var pull := smoothstep(0.02, 0.14, k)
		hero.global_position = seat.lerp(behind + Vector3.DOWN * (4.2 + 1.2 * sin(t * 9.0)), pull)
		m.rotation = Vector3(0.7 * sin(t * 7.0), t * 3.0, 0.5 * sin(t * 5.0))
		var im: ImmediateMesh = line.mesh
		im.clear_surfaces()
		Bow.draw_twine(im, hero.global_position + Vector3.UP * 1.7, yarn.global_position, 0.1, game.eye.camera, 0.05)
		game.eye.camera.fov = 42.0
		game.eye.camera.look_at_from_position(Vector3(67.0, 9.0, 82.0), hero.global_position.lerp(p, 0.5))
		game._focus(hero.global_position.distance_to(game.eye.camera.global_position))
	if game._skip: return
	# There is a tree. He sticks to it.
	line.visible = false
	yarn.visible = false
	hang_up_the_yarn()
	_shot(trunk + out * 13.0 + Vector3(-3.0, 0.6, 1.0), trunk + Vector3(0, 0.2, 0), 38.0, 40.0)
	_fill(trunk + out * 5.0 + Vector3(0, 3.0, 0), 1.6, 11.0)
	m.hanging = false
	var start := trunk + out * 9.0 + Vector3(-2.0, 5.0, 0)
	_move(func(k: float) -> void:
		hero.global_position = start.lerp(trunk, k)
		m.rotation = Vector3(0, facing, k * 5.0), 0.20, Tween.EASE_IN)
	await game._wait(0.2)
	Sfx.play_at("splat", trunk, 1.4, 0.8)
	Sfx.play_at("squish", trunk, 1.0, 0.7)
	game.eye.shake(0.5)
	hero.global_position = trunk
	m.rotation = Vector3(0, facing, 0.5)
	m.scale = Vector3(1.25, 1.15, 0.45)
	m.pose.point[0] = Vector3(-1, 0.6, 0)
	m.pose.point[1] = Vector3(1, 0.6, 0)
	Debris.puff(trunk, Color8(158, 190, 84), 24, 0.12, 4.0)
	var side := out.cross(Vector3.UP)
	for i in 6:
		var smear := _mesh("toys/blob_%d" % (i % 4), 0.085, (on_the_bark.call(13.6 - i * 0.62) as Vector3) + side * 0.24 * sin(i * 2.0))
		_made.append(smear)
	await game._wait(1.2)
	# And then he does not stick to it any more.
	Sfx.play_at("squeak", trunk, 0.5, 0.5)
	_move(func(k: float) -> void:
		hero.global_position = on_the_bark.call(lerpf(13.0, 0.9, k))
		m.rotation.z = 0.5 - 0.7 * k, 2.4, Tween.EASE_IN, Tween.TRANS_QUAD)
	var foot: Vector3 = on_the_bark.call(1.0)
	_move(func(k: float) -> void:
		var at := hero.global_position + Vector3(0, 0.9, 0)
		game.eye.camera.look_at_from_position(trunk.lerp(foot, k) + out * 12.0 + Vector3(-3.0, 1.4, 1.0), at), 2.4, Tween.EASE_IN, Tween.TRANS_QUAD)
	await game._wait(1.2)
	Sfx.play_at("squeak", hero.global_position, 0.4, 0.45)
	await game._wait(1.2)
	if game._skip: return
	m.scale = Vector3.ONE
	m.rotation = Vector3(0, facing, 0)
	m.pose.point[0] = Vector3.ZERO
	m.pose.point[1] = Vector3.ZERO
	m.squash(0.4)
	hero.global_position = Vector3(foot.x, 0.05, foot.z) + out * 0.7
	Sfx.play_at("land", hero.global_position, 0.7)
	await game._wait(0.7)
	if game._skip: return
	# Somebody else has seen where the string went.
	cat.global_position = WAITS
	cat.rotation.y = PI
	cat.reset_physics_interpolation()
	crig.height = 1.35
	crig.look_at_point = yarn_at()
	var watching := {"on": true}
	var look := func() -> void:
		while watching.on and is_instance_valid(cat) and not game._skip:
			await game._frame()
			if is_instance_valid(cat):
				crig.look_at_point = yarn_at()
				crig.pupils = 1.0
				crig.tail_lift = 0.2
				crig.step(get_process_delta_time())
	look.call()
	_shot(Vector3(92.6, 3.6, 57.4), Vector3(83.0, 6.3, 38.6), 46.0, 60.0)
	game._glide(Vector3(91.6, 3.6, 55.4), Vector3(83.0, 6.3, 38.6), 6.0, 46.0)
	_fill(WAITS + Vector3(3.0, 6.0, 9.0), 1.6, 13.0, Color(0.80, 0.86, 1.0))
	await _line(Story.R_BRIGADE[0])
	if not game._skip:
		# Two very big eyes.
		var face := crig.mouth.global_position
		_shot(face + Vector3(-1.4, 5.0, 8.0), face + Vector3(0, 0.7, 0), 38.0)
		game._glide(face + Vector3(-1.2, 4.2, 6.6), face + Vector3(0, 0.7, 0), 5.0, 36.0)
		await _line(Story.R_BRIGADE[1])
	watching.on = false


# --- they never hatched ---------------------------------------------------------------------------------------------------------------

func _on_her_nest() -> void:
	var crow := game.crow
	crow.visible = true
	crow.go(Lenore.State.OFF)
	crow.global_position = crow.home
	crow.rotation = Vector3(0, -PI * 0.5, 0)
	var rig := crow.rig
	rig.fold = 1.0
	rig.flap = 0.0
	rig.legs = 0.2
	rig.crouch = 0.4
	rig.puff = 0.6
	rig.spread = 0.0
	rig.angry = 0.0
	rig.beak = 0.0
	rig.nod = 0.0
	rig.body.rotation = Vector3.ZERO


func they_never_hatched() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var crow := game.crow
	var rig := crow.rig
	var nest := game.nest
	_on_her_nest()
	crow.global_position = Garden.NEST + Vector3(3.9, Nest.WALL + 0.1, 1.6)
	var egg := nest.seat.global_position
	game.seed_body.visible = true
	game.seed_body.in_film = true
	game.seed_body.steal(nest.seat)
	rig.crouch = 0.0
	rig.legs = 1.0
	rig.look_at_point = Garden.NEST + Vector3(-4.0, 6.0, 0)
	_place(Vector3(101.2, DECK, 53.0), EAST - 0.4)
	# From behind the trunk one can hear everything.
	_fill(egg + Vector3(-4.0, 3.4, 2.0), 1.7, 15.0, Color(0.74, 0.82, 1.0))
	_shot(Vector3(97.0, DECK + 2.0, 52.6), Garden.NEST + Vector3(0, 6.6, 0), 42.0, 60.0)
	game._glide(Vector3(99.0, DECK + 1.8, 53.6), Garden.NEST + Vector3(0, 6.0, 0), 5.0, 38.0)
	_fill(Garden.NEST + Vector3(-3.0, 7.0, -3.0), 1.6, 12.0, Color(0.74, 0.82, 1.0))
	await game._wait(0.9)
	rig.talking = 1.4
	await _c(Story.CROW_NEST[0])
	if game._skip: return
	# Everything that did not work.
	_fill(egg + Vector3(-1.0, 3.6, 1.0), 1.5, 9.0)
	rig.look_at_point = egg
	_shot(egg + Vector3(-3.8, 7.8, 4.6), egg + Vector3(-0.2, 0.2, 0.5), 42.0)
	game._glide(egg + Vector3(-2.6, 5.9, 3.4), egg + Vector3(0.3, 0.5, 0.3), 7.0, 42.0)
	await _c(Story.CROW_NEST[1])
	if game._skip: return
	await _c(Story.CROW_NEST[2])
	if game._skip: return
	# There is a crack in this one.
	_shot(egg + Vector3(-1.5, 0.9, 1.6), egg, 38.0)
	game._glide(egg + Vector3(-1.05, 0.6, 1.1), egg, 4.0, 36.0)
	rig.nod = 0.3
	var glow := _fill(egg + Vector3(-0.3, 0.5, 0.4), 0.0, 2.4, Color(0.60, 1.0, 0.45))
	_move(func(k: float) -> void: glow.light_energy = 0.8 * sin(k * PI), 3.4)
	Sfx.play("heart", 0.8, 1.2)
	await _c(Story.CROW_NEST[3])
	if game._skip: return
	# He has got the same crack on his mind.
	_shot(hero.global_position + Vector3(3.9, 1.5, 2.6), hero.global_position + Vector3(0, 0.98, 0), 36.0)
	_fill(hero.global_position + Vector3(2.0, 2.4, 2.0), 0.9, 7.0)
	m.set_mood(HeroModel.Mood.WORRIED, 4.0)
	_move(func(k: float) -> void: m.rotation.x = -0.30 * k, 0.5)
	await game._wait(1.6)


# --- the storm --------------------------------------------------------------------------------------------------------------------------

func it_starts_to_rain() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var garden := game.garden
	var crow := game.crow
	var rig := crow.rig
	var nest := game.nest
	hero.has_seed = true
	m.has_seed = true
	game.seed_body.hold()
	Sfx.music(false)
	m.set_mood(HeroModel.Mood.HAPPY, 4.0)
	_place(Vector3(111.0, DECK, 66.0), WEST)
	crow.go(Lenore.State.OFF)
	crow.global_position = crow.home + Vector3(0, 0.8, 0)
	crow.rotation.y = -PI * 0.5
	rig.look_at_point = hero.global_position
	rig.fold = 0.0
	rig.flap = 0.4
	rig.legs = 1.0
	rig.beak = 1.0
	# For two seconds everything is fine.
	_shot(Vector3(101.0, DECK + 1.6, 72.6), hero.global_position + Vector3(-1.4, 1.0, 0.8), 38.0)
	Sfx.play("ding", 0.6, 1.2)
	_walk(Vector3(105.4, DECK, 68.4), 1.9)
	await game._wait(1.9)
	if game._skip: return
	garden.lightning(1.0)
	_move(func(k: float) -> void:
		garden.clouds = lerpf(0.35, 1.0, k)
		garden.wind = k, 3.0)
	await game._wait(0.25)
	Sfx.play("thunder", 1.2, 1.0)
	game.eye.shake(0.7)
	m.squash(-0.3)
	m.set_mood(HeroModel.Mood.WORRIED, 6.0)
	_shot(Vector3(101.0, DECK + 1.0, 74.6), Vector3(116.0, DECK + 11.0, 60.0), 56.0, 200.0)
	await game._wait(0.9)
	_move(func(k: float) -> void: garden.rain = 0.8 * k, 1.6)
	await game._wait(1.0)
	if game._skip: return
	# And that is what a branch sounds like when it has had enough.
	_shot(Garden.NEST + Vector3(-9.0, 5.0, 7.0), Garden.NEST + Vector3(0, 1.6, 0), 46.0)
	_fill(Garden.NEST + Vector3(-5.0, 5.0, 3.0), 1.8, 17.0, Color(0.74, 0.82, 1.0))
	garden.lightning(0.9)
	Sfx.play_at("crack", Garden.NEST, 1.5, 0.7)
	Sfx.play_at("wood", Garden.NEST, 1.3, 0.6)
	game.eye.shake(0.6)
	nest.shaking = 1.6
	_move(func(k: float) -> void: nest.tilt = 0.55 * k, 0.7, Tween.EASE_OUT, Tween.TRANS_BOUNCE)
	for i in [0, 3]:
		nest.sag(i, 0.55)
	Debris.puff(Garden.NEST, Color("74583c"), 40, 0.14, 6.0)
	await game._wait(0.5)
	await _c(Story.CROW_NO[0])
	if game._skip: return
	# One of them has no wings. None of them has.
	var one := nest.lose_one()
	if one:
		var from := one.global_position
		one.reparent(game)
		_made.append(one)
		_shot(Garden.NEST + Vector3(6.0, 3.0, 8.0), Garden.NEST + Vector3(2.6, 0.6, 1.0), 44.0)
		_move(func(k: float) -> void:
			one.global_position = from.lerp(Garden.NEST + Vector3(5.4, 1.6, 0.6), k) + Vector3.UP * 0.8 * sin(k * PI)
			one.rotation.x = k * 9.0, 1.0, Tween.EASE_IN)
		Sfx.play_at("tink", from, 0.9, 1.3)
		await game._wait(1.0)
		var edge := one.global_position
		_move(func(k: float) -> void: one.global_position = edge + Vector3(3.0 * k, -44.0 * k * k, 0), 1.5, Tween.EASE_IN, Tween.TRANS_LINEAR)
		_shot(Garden.NEST + Vector3(3.0, 4.6, 7.4), Garden.NEST + Vector3(6.6, -14.0, 0.0), 54.0, 200.0)
		rig.beak = 1.0
		crow.voice(1.5, 1.2)
		await _c(Story.CROW_NO[1])
		Sfx.play_at("tink", Vector3(126.0, 0.2, 66.0), 0.5, 0.9)
	if game._skip: return
	crow.go(Lenore.State.SHELTER)
	_shot(Garden.NEST + Vector3(-8.8, 5.2, -4.6), Garden.NEST + Vector3(0, 1.8, 0), 42.0)
	await game._wait(1.5)
	# The hatch is open. It always was.
	_place(Vector3(103.2, DECK, 70.2), WEST + 0.35)
	_shot(Vector3(95.8, DECK + 3.0, 75.0), Vector3(103.4, DECK + 0.6, 69.0), 44.0, 60.0)
	_fill(Vector3(100.0, DECK + 4.0, 73.4), 1.5, 9.0)
	await _line(Story.R_COULD[0])
	if game._skip: return
	_turn(EAST + 0.2, 0.7)
	await _line(Story.R_COULD[1])


func this_is_how_far_he_got() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	_place(Vector3(103.4, DECK, 71.4), WEST)
	_shot(Vector3(98.4, DECK + 1.2, 66.8), Vector3(103.2, DECK + 0.8, 71.4), 42.0)
	_move(func(k: float) -> void: m.rotation.x = -0.35 * sin(k * PI), 1.4)
	await game._wait(1.0)
	garden_flash()
	Sfx.play_at("caw", Garden.NEST, 1.0, 1.2)
	await game._wait(0.4)
	_turn(EAST + 0.3, 0.5)
	m.set_mood(HeroModel.Mood.WORRIED, 5.0)
	await game._wait(0.6)
	_shot(Vector3(101.0, DECK + 1.7, 73.4), Garden.NEST + Vector3(-2.0, 1.4, 1.0), 40.0, 60.0)
	await _line(Story.R_FAR)
	hero.global_position = Vector3(105.0, DECK, 69.6)


func garden_flash() -> void:
	game.garden.lightning(0.8)
	Sfx.play("thunder", 0.7, 1.1)


## He has given everything, and it is a little bit too little.
func ants_never_forget() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var nest := game.nest
	var ants := game.ants
	var i := mini(game._crack, GardenChapter.CRACKS.size() - 1)
	var at: Vector3 = GardenChapter.CRACKS[i][0]
	hero.freshness = minf(hero.freshness, 1.0) if not game.overripe else hero.freshness
	hero._change_freshness(0.0, Vector3.ZERO)
	m.set_brown(0.95)
	Sfx.music(false)
	_place(Vector3(113.6, DECK, at.z), EAST)
	_fill(Vector3(116.4, DECK + 3.6, at.z + 3.6), 0.75, 10.0, Color(1.0, 0.90, 0.76))
	_shot(Vector3(116.6, DECK + 1.6, at.z + 3.9), Vector3(113.5, DECK + 0.85, at.z), 38.0)
	game._glide(Vector3(116.1, DECK + 1.5, at.z + 3.3), Vector3(113.5, DECK + 0.95, at.z), 6.0, 36.0)
	m.pose.point[0] = Vector3(-0.2, 0.0, -1.0)
	m.pose.point[1] = Vector3(0.2, 0.0, -1.0)
	for k in 3:
		m.set_mood(HeroModel.Mood.EFFORT, 0.6)
		m.squash(0.22)
		Sfx.play_at("squish", hero.global_position, 0.4, 1.9)
		await game._wait(0.45)
	m.pose.point[0] = Vector3.ZERO
	m.pose.point[1] = Vector3.ZERO
	m.set_mood(HeroModel.Mood.WORRIED, 9.0)
	await _line(Story.R_EMPTY)
	if game._skip:
		_they_hold(at)
		return
	# It goes.
	nest.sag(GardenChapter.CRACKS[i][1], 1.25)
	nest.tilt = 0.7
	nest.shaking = 1.2
	Sfx.play_at("crack", at, 1.4, 0.7)
	game.eye.shake(0.6)
	_shot(Garden.NEST + Vector3(-9.6, 4.6, 6.6 if at.z < Garden.NEST.z else -6.6), Garden.NEST + Vector3(-0.6, 0.9, 0), 44.0)
	await game._wait(1.1)
	# And somebody small has seen it.
	ants.many = 44
	ants.crumbs = 0
	ants.round_and_round = false
	ants.fast = 13.0
	ants.stop_at = INF
	ants.march([Vector3(98.4, Garden.TOP - 6.0, 71.4), Vector3(102.6, Garden.TOP + 1.4, 71.6), Vector3(103.6, DECK + 0.03, 71.4), Vector3(109.0, DECK + 0.03, lerpf(71.4, at.z, 0.5)), Vector3(115.4, DECK + 0.03, at.z)], [Vector3.LEFT, Vector3.LEFT, Vector3.UP, Vector3.UP, Vector3.UP])
	_shot(Vector3(105.6, DECK + 1.2, 75.6), Vector3(103.2, DECK + 0.2, 71.2), 44.0)
	game._glide(Vector3(111.0, DECK + 1.6, at.z + 5.4), Vector3(114.6, DECK + 0.6, at.z), 2.6, 42.0)
	var patter := func() -> void:
		for n in 16:
			await game._wait(0.14)
			Sfx.play_at("tick", ants.place_at(ants.head).origin, 0.25, randf_range(1.6, 2.2))
	patter.call()
	await game._wait(1.9)
	if game._skip:
		_they_hold(at)
		return
	_they_hold(at)
	Sfx.play_at("creak", at, 1.0, 1.2)
	_shot(at + Vector3(-5.0, 2.0, 4.4), at + Vector3(0.6, 0.2, 0), 40.0)
	game._glide(at + Vector3(-7.4, 3.0, 6.0), at + Vector3(1.4, 0.8, 0), 4.4, 44.0)
	await game._wait(0.8)
	Sfx.play("ding", 0.6, 0.9)
	m.set_mood(HeroModel.Mood.HAPPY, 5.0)
	m.set_brown(0.95)
	await _line(Story.R_THEY)


func _they_hold(at: Vector3) -> void:
	game.ants.swarm(at + Vector3(0.7, 0.0, 0), Vector3(1.9, 1.9, 0.5), Vector3.LEFT)
	for k in 4:
		game.nest.sag(k, 0.0)
	game.nest.tilt = 0.0


# --- and then nobody said anything for a while --------------------------------------------------------------------------------------------

const SEAT := Vector3(116.7, DECK, 69.0)  ## below her wing
const BESIDE := Vector3(118.3, Garden.NEST.y + 0.9, 65.0)  ## and there she sits

func nobody_said_anything() -> void:
	_action()
	var hero := game.hero
	var m := hero.model
	var crow := game.crow
	var rig := crow.rig
	Sfx.tune("music_rain")
	m.set_brown(0.95)
	crow.go(Lenore.State.OFF)
	crow.global_position = BESIDE
	crow.rotation.y = -PI * 0.5
	rig.crouch = 0.8
	rig.legs = 0.2
	rig.fold = 0.0
	rig.spread = 1.0
	rig.puff = 1.0
	rig.beak = 0.0
	rig.angry = 0.0
	rig.nod = 0.0
	hero.has_seed = false
	m.has_seed = false
	game.seed_body.visible = true
	game.seed_body.in_film = true
	game.seed_body.steal(game.nest.seat)
	_place(SEAT + Vector3(-1.8, 0, 3.0), EAST + 0.7)
	m.set_mood(HeroModel.Mood.WORRIED, 30.0)
	rig.look_at_point = hero.global_position + Vector3.UP
	_fill(SEAT + Vector3(-3.4, 3.4, 3.4), 1.5, 14.0, Color(0.78, 0.84, 1.0))
	_fill(SEAT + Vector3(-1.0, 1.2, 2.6), 0.6, 6.0, Color(1.0, 0.84, 0.62))
	_fill(BESIDE + Vector3(-4.0, 3.0, 1.6), 1.5, 9.0, Color(0.78, 0.84, 1.0))
	_shot(SEAT + Vector3(-7.0, 2.4, 6.6), SEAT + Vector3(1.6, 1.8, -0.4), 44.0)
	game._glide(SEAT + Vector3(-5.8, 2.0, 5.6), SEAT + Vector3(1.6, 1.8, -0.4), 7.0, 42.0)
	await game._wait(1.8)
	rig.talking = 1.0
	await _c(Story.CROW_BROWN[0])
	if game._skip: return
	await _c(Story.CROW_BROWN[1])
	if game._skip: return
	_walk(SEAT, 1.5)
	await game._wait(1.5)
	_turn(WEST + 0.7, 0.5)
	await game._wait(0.5)
	# It does not rain any more. Not here.
	m.rotation.y = WEST + 0.7
	_move(func(k: float) -> void: hero.model.position = Vector3(0, -0.34 * k, 0), 0.4)
	m.pose.legs = 0.55
	m.calm = 0.35
	_shot(SEAT + Vector3(-4.4, 0.9, 3.8), SEAT + Vector3(0.7, 1.5, -0.3), 42.0)
	game._glide(SEAT + Vector3(-3.6, 0.9, 3.4), SEAT + Vector3(0.6, 1.4, -0.3), 9.0, 38.0)
	await game._wait(2.4)
	rig.look_at_point = game.nest.seat.global_position
	rig.nod = 0.2
	await _c(Story.CROW_GREEN[0])
	if game._skip: return
	var egg := game.nest.seat.global_position
	crow.visible = false  # her feet are in the way
	_shot(egg + Vector3(-1.6, 1.0, 1.6), egg, 36.0)
	game._glide(egg + Vector3(-1.1, 0.7, 1.2), egg, 4.4, 34.0)
	var glow := _fill(egg + Vector3(-0.3, 0.45, 0.35), 0.0, 2.2, Color(0.60, 1.0, 0.45))
	_move(func(k: float) -> void: glow.light_energy = 1.0 * sin(k * PI), 4.0)
	await _c(Story.CROW_GREEN[1])
	crow.visible = true
	if game._skip: return
	rig.look_at_point = hero.global_position + Vector3.UP
	rig.nod = 0.0
	_shot(SEAT + Vector3(-3.2, 1.0, 2.6), SEAT + Vector3(0.1, 0.9, -0.1), 38.0)
	await game._wait(0.4)
	_shake_head()
	await game._wait(1.2)
	m.pose.point[1] = Vector3(0.5, -1.2, -0.7)
	await game._wait(1.0)
	await _c(Story.CROW_DIRT[0])
	if game._skip: return
	_nod(1)
	await game._wait(0.6)
	m.pose.point[1] = Vector3.ZERO
	rig.nod = 0.15
	await _c(Story.CROW_DIRT[1])
	if game._skip: return
	_nod(1)
	await game._wait(1.2)
	_shot(SEAT + Vector3(-5.8, 1.5, 3.4), SEAT + Vector3(0.6, 1.1, -1.6), 42.0)
	game._glide(SEAT + Vector3(-5.2, 1.4, 3.0), SEAT + Vector3(0.6, 1.1, -1.6), 7.0, 40.0)
	await _line(Story.R_LOOKED[0])
	if game._skip: return
	rig.look_at_point = Garden.NEST + Vector3(8.0, 6.0, -12.0)
	await game._wait(0.7)
	await _line(Story.R_LOOKED[1])


func he_takes_it() -> void:
	var hero := game.hero
	var m := hero.model
	var seed_ := game.seed_body
	var from := game.nest.seat.global_position
	seed_.visible = true
	seed_.in_film = true
	var carrier := Node3D.new()
	game.add_child(carrier)
	_made.append(carrier)
	carrier.global_position = from
	seed_.steal(carrier)
	Sfx.play_at("jump2", from, 0.6)
	_move(func(k: float) -> void: carrier.global_position = from.lerp(_belly(), k) + Vector3.UP * 1.8 * 4.0 * k * (1.0 - k), 0.7, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(0.7)
	hero.has_seed = true
	m.has_seed = true
	seed_.hold()
	Sfx.play("catch")
	m.squash(0.28)
	m.set_mood(HeroModel.Mood.HAPPY, 6.0)
	var rig := game.crow.rig
	await game._wait(0.9)
	if game._skip: return
	rig.talking = 1.4
	m.pose.point[0] = Vector3(-0.25, -0.25, -1.0)
	m.pose.point[1] = Vector3(0.25, -0.25, -1.0)
	await _c(Story.CROW_HANDS)
	if game._skip: return
	await game._wait(0.6)
	rig.look_at_point = hero.global_position + Vector3.UP
	m.pose.point[0] = Vector3.ZERO
	m.pose.point[1] = Vector3.ZERO
	await _c(Story.CROW_UP)


# --- all of it ------------------------------------------------------------------------------------------------------------------------------

const UP_THERE := Vector3(70.0, 300.0, 66.0)

func _sea_of_clouds() -> void:
	_clouds = Node3D.new()
	game.add_child(_clouds)
	_made.append(_clouds)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spots: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i in 2600:
		var r := sqrt(rng.randf()) * 420.0
		var a := rng.randf() * TAU
		var at := UP_THERE + Vector3(cos(a) * r, 0, sin(a) * r)
		var hill := sin(at.x * 0.045) * sin(at.z * 0.052 + 1.0) + 0.6 * sin(at.x * 0.11 + at.z * 0.09)
		var size := Vector3(rng.randf_range(9, 26), rng.randf_range(4, 10), rng.randf_range(9, 26))
		at.y += -19.0 + hill * 6.0 + rng.randf_range(-2.0, 2.0)
		spots.append(Transform3D(Basis.from_scale(size), at))
		colors.append(Color(0.52, 0.58, 0.80).lerp(Color(0.80, 0.86, 1.0), clampf(0.5 + 0.4 * hill + rng.randf_range(-0.2, 0.2), 0.0, 1.0)).srgb_to_linear())
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 1.0
	look.emission_enabled = true
	look.emission = Color(0.12, 0.14, 0.24)
	look.disable_fog = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = game.garden._cube()
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_clouds.add_child(node)


## She holds him, he holds the seed.
func _carry(at: Vector3, way: Vector3, t: float) -> void:
	var crow := game.crow
	var hero := game.hero
	crow.global_position = at
	if way.length() > 0.01:
		crow.look_at(at - way, Vector3.UP)
	var claws := at + Vector3(0, -0.55, 0) + way.normalized() * 0.1
	hero.global_position = claws + Vector3.DOWN * 1.75
	hero.model.rotation = Vector3(0.10 * sin(t * 1.7) + 0.16, atan2(-way.x, -way.z), 0.08 * sin(t * 1.3))
	hero.model.hanging = true


func a_nicer_way_down() -> void:
	game.start_film()
	_action()
	var hero := game.hero
	var m := hero.model
	var garden := game.garden
	var crow := game.crow
	var rig := crow.rig
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.has_seed = true
	m.has_seed = true
	game.seed_body.hold()
	m.position = Vector3.ZERO
	m.pose.legs = 1.0
	m.calm = 0.0
	m.set_brown(0.95)
	crow.go(Lenore.State.OFF)
	rig.spread = 0.0
	rig.fold = 0.0
	rig.flap = 1.1
	rig.legs = 0.75
	rig.puff = 0.0
	rig.crouch = 0.0
	rig.look_at_point = Vector3.INF
	rig.body.rotation = Vector3.ZERO
	# Out of the tree, and up.
	var a := Vector3(114.0, DECK + 3.0, 72.0)
	var b := Vector3(82.0, 112.0, 112.0)
	_shot(Vector3(98.0, DECK + 1.0, 96.0), a, 50.0, 200.0)
	Sfx.play("flap", 1.0, 0.7)
	var t := 0.0
	while t < 3.0 and not game._skip:
		await game._frame()
		t += get_process_delta_time()
		var k := t / 3.0
		var s := k * k * 0.75 + 0.25 * k
		var c := Vector3(113.0, DECK + 1.0, 102.0)  # out first, and then up
		var p := a.lerp(c, s).lerp(c.lerp(b, s), s)
		_carry(p, (c - a).lerp(b - c, s) * Vector3(1, 0.5, 1), t)
		game.eye.camera.look_at_from_position(Vector3(98.0, DECK + 1.0, 96.0), p + Vector3.DOWN * 1.2)
	if not game._skip:
		await game.hud.fade(true, 0.7, Color(0.62, 0.66, 0.80))
	if not game._skip:
		await _above_the_clouds()
	# And down again. He did not close his eyes once.
	garden.clouds = 1.0
	garden.rain = 0.55
	garden.wind = 0.3
	Sfx.tune("music_rain")
	await _in_the_soil()


func _above_the_clouds() -> void:
	var garden := game.garden
	var m := game.hero.model
	_sea_of_clouds()
	garden.rain = 0.0
	garden.clouds = 0.0
	garden.wind = 0.0
	Sfx.tune("music_flight")
	var moon := Garden.MOON_DIR.normalized()
	var ahead := Vector3(moon.x, 0, moon.z).normalized()
	var side := ahead.cross(Vector3.UP)
	var from := UP_THERE + Vector3.DOWN * 26.0
	m.set_mood(HeroModel.Mood.WORRIED, 4.0)
	var t := 0.0
	var fly := func(now: float) -> Vector3:
		return from + ahead * 17.0 * now + Vector3.UP * (43.0 * smoothstep(0.0, 3.0, now) + 1.6 * sin(now * 0.8))
	var lamp := _fill(Vector3.ZERO, 1.3, 13.0, Color(0.90, 0.92, 1.0))
	_carry(fly.call(0.0), ahead, 0.0)
	game._focus(0.0)
	game.hud.fade(false, 1.2, Color(0.62, 0.66, 0.80))
	var said := 0
	game.hud.say("")
	while t < 15.5 and not game._skip:
		await game._frame()
		t += get_process_delta_time()
		var p: Vector3 = fly.call(t)
		var q: Vector3 = fly.call(t + 0.05)
		_carry(p, q - p + ahead * 0.4, t)
		game.crow.rig.flap = 1.0 if t < 3.4 else 0.45 + 0.35 * sin(t * 1.1)
		var both := p + Vector3.DOWN * 1.5
		var eye := Vector3.ZERO
		if t < 6.6:  # his face, and everything that is behind him
			eye = p + ahead * (8.6 - 0.25 * t) - side * (4.4 - 0.5 * t) + Vector3(0, -2.6 + 0.2 * t, 0)
			game.eye.camera.fov = 44.0
			game.eye.camera.look_at_from_position(eye, both)
			lamp.global_position = eye + Vector3(0, 2.0, 0)
		else:  # and what is in front of him
			var k := (t - 6.6) / 8.9
			eye = both - moon * lerpf(27.0, 20.0, smoothstep(0.0, 1.0, k))
			game.eye.camera.fov = 48.0
			game.eye.camera.look_at_from_position(eye, both + Vector3.DOWN * 1.6)
			lamp.global_position = p - ahead * 5.0 + side * 3.0
			lamp.light_energy = 0.7
		garden.sky_around(eye, 1.7)
		if said == 0 and t > 1.8:
			said = 1
			m.set_mood(HeroModel.Mood.HAPPY, 30.0)
			game._say(Story.R_SKY[0])
		elif said == 1 and game._line_left <= 0.0 and t > 7.6:
			said = 2
			game._say(Story.R_SKY[1])
		elif said == 2 and game._line_left <= 0.0:
			game.hud.say("")
	if not game._skip:
		await game.hud.fade(true, 1.0, Color(0.62, 0.66, 0.80))
	_clouds.queue_free()
	garden.sky_around(Vector3(70.0, 12.0, 66.0))


## There is somebody here already.
func _in_the_soil() -> void:
	var hero := game.hero
	var m := hero.model
	var crow := game.crow
	var garden := game.garden
	var heap := Garden.COMPOST
	var land := Vector3(116.4, 0.05, 103.2)
	game.snail.put(Vector3(113.0, 0.05, 102.6), 0.5)
	var arrow := _the_last_arrow()
	_made.erase(arrow)
	crow.visible = true
	_place(land, WEST - 0.9)
	m.hanging = false
	m.set_brown(0.95)
	crow.global_position = land + Vector3(0, 3.4, 0)
	_fill(land + Vector3(-3.4, 3.4, -4.4), 1.3, 12.0, Color(0.80, 0.86, 1.0))
	_shot(Vector3(109.6, 3.0, 94.6), Vector3(118.4, 3.4, 105.0), 46.0, 60.0)
	game.hud.fade(false, 1.0, Color(0.62, 0.66, 0.80))
	var away := land + Vector3(-34.0, 40.0, -44.0)
	var start := crow.global_position
	crow.look_at(start - (away - start) * Vector3(1, 0, 1), Vector3.UP)
	m.squash(0.35)
	Sfx.play_at("land", land, 0.6)
	_move(func(k: float) -> void: crow.global_position = start.lerp(away, k * k), 3.4, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(1.0)
	_a_feather(land + Vector3(-2.6, 0.12, -1.3))
	await game._wait(0.8)
	Sfx.play("caw", 0.5, 0.9)
	if game._skip: return
	m.pose.point[0] = Vector3(-0.8, 0.9, -0.4)
	await game._wait(1.1)
	m.pose.point[0] = Vector3.ZERO
	crow.visible = false
	if game._skip: return
	await game._wait(1.5)
	if game._skip: return
	# Somebody has left him a message. A long time ago, before it all began.
	_turn(SOUTH + 0.4, 0.6)
	_shot(land + Vector3(-2.0, 1.9, -5.2), arrow.global_position + Vector3(-0.6, -0.9, 0), 40.0)
	game._glide(land + Vector3(-1.6, 1.8, -4.2), arrow.global_position + Vector3(-0.4, -0.7, 0), 5.0, 38.0)
	_fill(arrow.global_position + Vector3(-1.4, 1.6, -3.0), 1.1, 7.0)
	await game._wait(1.9)
	if game._skip: return
	_shot(Vector3(112.4, 2.4, 97.0), heap + Vector3(-1.0, 6.2, -3.0), 48.0, 60.0)
	game._glide(Vector3(113.2, 2.8, 98.4), heap + Vector3(-1.0, 6.6, -3.0), 7.0, 44.0)
	_fill(heap + Vector3(-4.0, 13.0, -10.0), 2.2, 20.0, Color(0.80, 0.86, 1.0))
	await _line(Story.R_DOWN)
	if game._skip: return
	_shot(land + Vector3(-4.6, 1.4, -5.0), land + Vector3(-1.7, 0.95, -0.2), 40.0)
	_turn(WEST - 0.3, 0.4)
	game.snail.talking = true
	await _line(Story.SNAIL_SAYS[5], Story.SNAIL)
	game.snail.talking = false
	if game._skip: return
	_turn(SOUTH - 0.5, 0.5)
	_shot(land + Vector3(-1.6, 1.5, -5.6), heap + Vector3(-2.4, 6.0, -4.0), 50.0, 60.0)
	garden.lightning(0.5)
	await game._wait(1.8)
	await game.hud.fade(true, 1.4)
	await game._wait(0.4)


## She has left him something. It takes its time.
func _a_feather(to: Vector3) -> void:
	var f := MeshInstance3D.new()
	f.mesh = VoxelMesher.model("res://assets/props/garden/feather.vox", 0.085)
	f.material_override = VoxelBody.PROP_MATERIAL
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(f)
	_move(func(k: float) -> void:
		if not is_instance_valid(f):
			return
		var swing := sin(k * TAU * 1.75) * (1.0 - k)
		f.global_position = to + Vector3(2.4 * swing, 6.4 * (1.0 - k) + 0.7 * absf(swing), 0.8 * swing)
		f.rotation = Vector3(0.7 * swing, 0.9 + 0.8 * swing, 0.6 * swing), 2.5, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await game._wait(2.6)
	f.queue_free()
	if not game._skip:  # it suits him
		game.found_sticker("feather")


## Green paint, two days old. He has never been here. Somebody else has.
func _the_last_arrow() -> Node3D:
	var n := Node3D.new()
	game.add_child(n)
	var at := Vector3(117.9, 3.36, Garden.COMPOST.z - 10.18)  # on the upper one of the two boards in front
	var green := Color8(120, 170, 60)
	for b: Array in [[Vector3(0, 1.4, 0), Vector3(1.0, 3.6, 0.08)], [Vector3(-0.8, -0.2, 0), Vector3(0.9, 0.9, 0.08)], [Vector3(0.8, -0.2, 0), Vector3(0.9, 0.9, 0.08)], [Vector3(-1.4, 0.5, 0), Vector3(0.8, 0.8, 0.08)], [Vector3(1.4, 0.5, 0), Vector3(0.8, 0.8, 0.08)], [Vector3(0, -0.8, 0), Vector3(1.0, 1.0, 0.08)]]:
		var mi := game.garden._flat_box(Vector3.ZERO, b[1], green, false)
		mi.reparent(n)
		mi.position = b[0]
	n.global_position = at
	n.scale = Vector3(0.40, 0.34, 1.0)
	return n
