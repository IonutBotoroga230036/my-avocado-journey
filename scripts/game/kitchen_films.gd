class_name KitchenFilms
extends Node
## Everything in the kitchen that plays by itself: the view from the top of the fridge, the
## curtain, the seed that always falls at the worst moment, and the goodbye.

const STUCK := 8.0  ## nobody waits longer than this for a cat

var game: KitchenChapter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


# --- helpers ------------------------------------------------------------------------

## A shot with the background a little out of focus.
func _shot(from: Vector3, look: Vector3, fov := 45.0, sharp := 0.0) -> void:
	game._camera(from, look, fov)
	_focus(sharp if sharp > 0.0 else from.distance_to(look))


func _focus(far: float) -> void:
	game._focus(far)


func finish() -> void:
	game._focus(0.0)


func _line(text: String, who := "") -> void:
	game._say(text, who)
	await game._read()


## Where a camera can see this place from, without a chair in between.
func _free_view(at: Vector3, far: float, high: float, prefer: float) -> Vector3:
	var best := at + Vector3(sin(prefer), 0, cos(prefer)) * far + Vector3.UP * high
	var most := -1.0
	for i in 12:
		var a := prefer + (i + 1) / 2 * (1.0 if i % 2 else -1.0) * TAU / 12.0
		var want := at + Vector3(sin(a), 0, cos(a)) * far + Vector3.UP * high
		if not game.level.bounds.grow(-0.8).has_point(want):
			continue
		var ray := PhysicsRayQueryParameters3D.create(at, want, 0b11)
		var hit := game.get_world_3d().direct_space_state.intersect_ray(ray)
		var free := 1.0 if hit.is_empty() else at.distance_to(hit.position) / at.distance_to(want)
		if free > most + 0.05:
			most = free
			best = want
		if most >= 1.0:
			break
	return best


# --- 1. from the top of the fridge --------------------------------------------------

func opening() -> void:
	var door := Kitchen.DOORSTEP
	game.start_film()
	game.sleep_in_bed()
	game.hero.place(door, PI)
	_shot(door + Vector3(13.0, -1.6, 21.0), door + Vector3(0.4, 0.4, 0), 30.0)
	game._glide(door + Vector3(6.4, 0.6, 9.6), door + Vector3(0.1, 0.7, 0), 6.0, 34.0)
	await game.hud.fade(false, 1.2)
	await game._wait(0.6)
	await _line(Story.WORLD)
	if game._skip: return
	game.hud.say("")
	_shot(door + Vector3(1.0, 2.1, -1.1), door + Vector3(6.0, -6.0, 30.0), 70.0, 60.0)
	game._glide(door + Vector3(1.2, 2.5, 0.6), door + Vector3(9.0, -7.0, 30.0), 3.4, 72.0)
	await game._wait(2.9)
	if game._skip: return
	# Old Lemon knows this room by heart.
	var flap := game.kitchen.flap_place
	_shot(flap + Vector3(-9.0, 6.0, -19.0), flap + Vector3(0, 5.4, 0), 44.0)
	game._glide(flap + Vector3(-4.6, 4.6, -13.0), flap + Vector3(0, 4.4, 0), 5.0, 44.0)
	await _line(Story.LEMON_KITCHEN[0], Story.LEMON)
	if game._skip: return
	game._glide(flap + Vector3(-2.2, 5.6, -8.2), flap + Vector3(0, 5.4, 0), 1.8, 40.0)
	Sfx.play_at("click", flap + Vector3.UP * 7.0, 0.6)
	await _line(Story.LEMON_KITCHEN[1], Story.LEMON)
	if game._skip: return
	var bed := Kitchen.BED
	_shot(bed + Vector3(11.0, 6.4, -9.0), bed + Vector3(0, 0.6, 0), 40.0)
	game._glide(bed + Vector3(7.4, 4.4, -6.4), bed + Vector3(0.2, 0.7, -0.4), 4.6, 38.0)
	await _line(Story.LEMON_KITCHEN[2], Story.LEMON)
	if game._skip: return
	# Up the wall, to the picture right above the bed. No doubt about who runs this place.
	var face := Kitchen.PORTRAIT
	game._glide(face + Vector3(20.0, -2.6, -3.0), face + Vector3(0, -1.5, 0), 1.9, 42.0)
	_focus(30.0)
	await game._wait(1.5)
	if game._skip: return
	game._glide(face + Vector3(16.5, -1.4, -1.6), face + Vector3(0, -1.3, 0), 4.0, 42.0)
	await _line(Story.LEMON_KITCHEN[3], Story.LEMON)
	if game._skip: return
	_shot(Vector3(6, 8.5, 9), Vector3(39, 18.6, 1.5), 46.0, 60.0)
	game._glide(Vector3(15, 11.0, 6), Vector3(39, 18.6, 0.6), 5.0, 46.0)
	await _line(Story.LEMON_KITCHEN[4], Story.LEMON)
	if game._skip: return
	_shot(door + Vector3(1.6, 0.9, 3.4), door + Vector3(0, 0.95, 0), 36.0)
	game._glide(door + Vector3(1.2, 1.1, 2.9), door + Vector3(0, 1.0, 0), 4.0, 34.0)
	await _line(Story.LEMON_KITCHEN[5], Story.LEMON)
	game.hero.model.set_mood(HeroModel.Mood.EFFORT, 0.8)
	game.hero.model.squash(0.12)
	await game._wait(0.5)


# --- 2. let the sun in --------------------------------------------------------------

func pull_cord() -> void:
	var hero := game.hero
	var kitchen := game.kitchen
	var cat := game.cat
	game.start_film()
	hero.set_physics_process(false)
	hero.model.hanging = true
	hero.model.move(0.0, true)
	hero.model.rotation = Vector3(0, PI * 0.5, 0)
	var top := kitchen.cord.position
	var hang := func(down: float) -> void:
		kitchen.cord.position = top + Vector3.DOWN * down
		hero.global_position = kitchen.cord.position + Vector3(-0.35, -2.05 + 0.05 * sin(down * 9.0), 0)
	hang.call(0.0)
	hero.reset_physics_interpolation()
	_shot(top + Vector3(-6.4, 0.4, 5.6), top + Vector3(0, -1.6, 0), 44.0)
	Sfx.play_at("creak", top, 0.9)
	await game._wait(0.7)
	Sfx.play_at("zip", top, 0.8, 0.8)
	create_tween().tween_method(hang, 0.0, 5.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play_at("whoosh", top, 1.0, 0.7)
	kitchen.open_curtains(3.0)
	await game._wait(1.2)
	if not game._skip:
		_shot(Vector3(-19, 5.0, 1.0), Vector3(39, 9.0, 2.0), 56.0, 80.0)
		game._glide(Vector3(-16, 6.6, 1.5), Vector3(39, 10.0, 2.0), 3.4, 54.0)
		game.morning()
		await game._wait(3.0)
	if not game._skip:
		# The cat, half awake at best.
		_shot(Kitchen.BED + Vector3(8.6, 4.2, -6.4), Kitchen.BED + Vector3(0.4, 1.4, 0), 40.0)
		game._say(Story.SUNNY)
		await game._wait(0.5)
		cat.rig.curl = 0.0
		cat.rig.height = 1.5
		cat.rig.head_drop = -0.2
		Sfx.play_at("chirp", cat.global_position, 0.5, 0.7)
		await game._wait(1.5)
	if not game._skip:
		var spot := Kitchen.SUNSPOT
		cat.global_position = spot + Vector3(-9.0, 0, 1.6)
		cat.rotation.y = -PI * 0.5
		cat.reset_physics_interpolation()
		_shot(spot + Vector3(3.0, 3.0, -13.0), spot + Vector3(-4.0, 1.6, 0), 46.0)
		game._glide(spot + Vector3(4.6, 3.4, -11.0), spot + Vector3(-0.6, 1.4, 0), 4.0, 44.0)
		cat.stroll(spot)
		var waited := 0.0
		while cat.state == Cat.State.STROLL and waited < STUCK and not game._skip:
			await game._frame()
			waited += game.get_process_delta_time()
	if not game._skip:
		cat.rig.jaw = 1.0
		Sfx.play_at("yawn", cat.global_position + Vector3.UP * 2.0, 0.9)
		await game._wait(1.1)
		cat.rig.jaw = 0.0
		_turn_cat(0.0, 0.6)
		cat.rig.sprawl = 1.0
		cat.rig.height = 0.95
		await game._wait(0.35)
		Sfx.play_at("land", cat.global_position, 0.5, 0.6)
		await game._wait(1.2)
	if not game._skip:
		var tag := cat.rig.tag.global_position
		_shot(tag + Vector3(4.4, 1.7, -2.6), tag, 34.0)
		game._glide(tag + Vector3(2.7, 1.0, -1.6), tag, 2.4, 30.0)
		Sfx.play_at("jingle", tag, 0.6)
		await _line(Story.THE_TAG)
	game.hud.say("")
	hero.model.hanging = false
	hero.set_physics_process(true)
	kitchen.cord.position = top


func _turn_cat(yaw: float, seconds: float) -> void:
	var cat := game.cat
	var from := cat.rotation.y
	create_tween().tween_method(func(k: float) -> void: cat.rotation.y = lerp_angle(from, yaw, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


# --- 3. the worst moment to drop something -------------------------------------------

## He has the tag. For about two seconds everything is fine.
func got_the_tag() -> void:
	var hero := game.hero
	var cat := game.cat
	game.start_film()
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hero.model.move(0.0, true)
	var side := _face_the_cat()
	var here := hero.global_position
	var nose := cat.rig.head.global_position + Vector3.UP * 0.9
	var middle := here.lerp(Vector3(nose.x, here.y, nose.z), 0.42) + Vector3.UP * 1.25
	_shot(_free_view(middle, 5.6, 1.0, side + 1.75), middle, 42.0)
	var tag := _take_the_tag()
	game._say(Story.GOT_TAG)
	await game._read()
	hero.model.hanging = false
	if game._skip:
		_put_back(tag, true)
		return
	# Out it falls, straight onto the nose of the one who must not wake up.
	await _drop_seed()
	if game._skip:
		_put_back(tag, true)
		return
	_shot(_free_view(nose, 5.2, 0.9, side + 1.35), nose.lerp(here + Vector3.UP * 1.2, 0.35), 40.0)
	await _fly(hero.model.belly_position(), nose, 1.3, 0.65)
	Sfx.play_at("seed_hit", nose, 1.0)
	Debris.puff(nose, Color("8a4a1e"), 6, 0.06, 2.0)
	cat.rig.head_drop = 0.3
	cat.rig.flash(0.3)
	var way := (here - cat.rig.head.global_position) * Vector3(1, 0, 1)
	await _fly(nose, Vector3(nose.x, Seed.RADIUS, nose.z) + way.normalized() * 1.3 + way.normalized().cross(Vector3.UP) * 1.1, 1.0, 0.5)
	game.seed_body.reset_physics_interpolation()
	if game._skip:
		_put_back(tag, true)
		return
	# One eye. He does what anybody would do.
	await game._wait(0.35)
	cat.rig.wink = 1.0
	cat.rig.eyes_open = 0.6
	cat.rig.pupils = 0.7
	Sfx.play_at("tink", nose, 0.4, 0.8)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 4.0)
	await game._wait(0.9)
	if game._skip:
		_put_back(tag, true)
		return
	game._say(Story.PUT_BACK)
	await _put_back(tag, false)
	await game._read()
	game.hud.say("")


## Turns him towards the sleeping cat, not too close. Returns the direction from the cat to him.
func _face_the_cat() -> float:
	var hero := game.hero
	var head := game.cat.rig.head.global_position
	var way := (hero.global_position - head) * Vector3(1, 0, 1)
	if way.length() < 0.3:
		way = game.cat.forward()
	if way.length() < 2.3:
		var spot := head + way.normalized() * 2.3
		hero.global_position = Vector3(spot.x, hero.global_position.y, spot.z)
		hero.reset_physics_interpolation()
	var side := atan2(way.x, way.z)
	hero.model.rotation = Vector3(0, side, 0)
	return side


## Off the collar and up in the air. He is very proud of it.
func _take_the_tag() -> MeshInstance3D:
	var hero := game.hero
	var cat := game.cat
	var tag := MeshInstance3D.new()
	tag.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/tag.vox"), 0.045)
	tag.material_override = load("res://shaders/metal_material.tres")
	tag.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(tag)
	tag.global_position = cat.rig.tag.global_position
	cat.rig.tag.visible = false
	create_tween().tween_property(tag, "global_position", hero.global_position + Vector3.UP * 2.35, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(tag, "rotation:y", TAU * 1.5, 1.7)
	hero.model.hanging = true
	hero.model.set_mood(HeroModel.Mood.HAPPY)
	hero.model.squash(-0.2)
	Sfx.play("jingle", 0.8)
	return tag


## As if nothing had happened.
func _put_back(tag: MeshInstance3D, at_once: bool) -> void:
	var rig := game.cat.rig
	if not at_once:
		create_tween().tween_property(tag, "global_position", rig.tag.global_position, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await game._wait(1.1)
		Sfx.play_at("jingle", rig.tag.global_position, 0.35, 0.8)
	tag.queue_free()
	rig.tag.visible = true


## Something was too loud.
func too_loud() -> void:
	var hero := game.hero
	var cat := game.cat
	game.start_film()
	hero.bow.let_go(false)
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hero.model.hanging = false
	hero.model.move(0.0, true)
	var here := hero.global_position
	var facing := hero.model.rotation.y
	_shot(_free_view(here + Vector3.UP, 4.4, 0.7, facing + PI + 0.5), here + Vector3.UP * 0.9, 42.0)
	hero.model.set_mood(HeroModel.Mood.WORRIED, 3.0)
	hero.model.squash(0.3)
	await game._wait(0.5)
	if game._skip: return
	if hero.has_seed:
		await _drop_seed()
	elif game.seed_body.is_loose():
		here = game.seed_body.global_position
	if game._skip: return
	await _roll(hero.model.belly_position() if game.seed_body.state != Seed.State.FREE else here, cat.rig.head.global_position)
	game.hud.say("")


## Out it falls.
func _drop_seed() -> void:
	var hero := game.hero
	hero.model.squash(0.35)
	Sfx.play("lose_seed")
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = true
	game.seed_body.state = Seed.State.STOLEN  # moved by hand, no physics
	game.seed_body.carrier = null
	game.seed_body.visible = true
	game.seed_body.global_position = hero.model.belly_position()
	game.seed_body.reset_physics_interpolation()
	game._say(Story.OOPS)
	await game._wait(0.25)


func _fly(from: Vector3, to: Vector3, high: float, seconds: float) -> void:
	var seed_body := game.seed_body
	var t := 0.0
	while t < 1.0 and not game._skip:
		await get_tree().physics_frame
		if not game.is_inside_tree():
			await game._never
		t = minf(t + game.get_physics_process_delta_time() / seconds, 1.0)
		seed_body.global_position = from.lerp(to, t) + Vector3.UP * high * 4.0 * t * (1.0 - t)
		seed_body.rotate_object_local(Vector3.RIGHT, 0.2)
	seed_body.global_position = to


## Down to the floor and all the way to the cat, around the furniture. The camera runs along.
func _roll(from: Vector3, to: Vector3) -> void:
	var kitchen := game.kitchen
	var seed_body := game.seed_body
	seed_body.state = Seed.State.STOLEN
	seed_body.carrier = null
	seed_body._set_physics(false)
	var points: Array[Vector3] = [from]
	var foot := kitchen.nearest_walkable(from)
	points.append(Vector3(foot.x, Seed.RADIUS, foot.z))
	var goal := kitchen.nearest_walkable(to)
	for i in 16:
		var next := kitchen.way_to(points[-1], goal)
		next.y = Seed.RADIUS
		if next.distance_to(points[-1]) < 0.8:
			break
		points.append(next)
	var path := Curve3D.new()
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * 0.2
		if i <= 1:
			along.y = 0.0
		path.add_point(points[i], -along, along)
	var length := path.get_baked_length()
	var seconds := clampf(length / 9.0, 1.6, 4.8)
	var drop := maxf(from.y - Seed.RADIUS, 0.6)
	var fallen := path.get_closest_offset(points[1]) / length
	var t := 0.0
	var hops := 0
	var landed := false
	if drop > 2.5:  # first watch it fall, from the floor
		var out := (points[2] if points.size() > 2 else goal) - points[1]
		out.y = 0.0
		_shot(_free_view(points[1] + Vector3.UP * 3.0, 8.5, 0.5, atan2(out.x, out.z) + 0.5), from, 48.0)
	while t < 1.0 and not game._skip:
		await get_tree().physics_frame
		if not game.is_inside_tree():
			await game._never
		t = minf(t + game.get_physics_process_delta_time() / seconds, 1.0)
		var share := 1.0 - pow(1.0 - t, 1.6)
		var before := seed_body.global_position
		var at := path.sample_baked(share * length)
		if share > fallen:  # it bounces a few times, lower and lower
			var k := (share - fallen) / maxf(1.0 - fallen, 0.01) * 7.0
			at.y += absf(sin(k * PI)) * minf(drop, 5.0) * 0.45 * exp(-k * 0.9)
			if int(k) >= hops and hops < 5:
				hops += 1
				Sfx.play_at("seed_hit", at, 0.8 * exp(-hops * 0.4))
		seed_body.global_position = at
		var moved := at - before
		if t < 0.03:
			seed_body.reset_physics_interpolation()
		elif Vector2(moved.x, moved.z).length() > 0.001:
			var axis := Vector3.UP.cross(moved.normalized())
			if axis.length() > 0.01:
				seed_body.global_basis = Basis(axis.normalized(), moved.length() / Seed.RADIUS) * seed_body.global_basis
		if share < fallen and drop > 2.5:
			game.eye.camera.look_at(game.eye.camera.global_position.lerp(at, 1.0))
		elif t > 0.1:
			var cut := drop > 2.5 and not landed
			landed = true
			var ahead := Vector3(moved.x, 0, moved.z).normalized()
			if ahead.length() > 0.5:
				var from_there := at - ahead * 4.4 + Vector3.UP * 1.9 + ahead.cross(Vector3.UP) * 1.2
				var want := Transform3D(Basis.IDENTITY, from_there.clamp(kitchen.bounds.grow(-0.7).position, kitchen.bounds.grow(-0.7).end)).looking_at(at + ahead * 1.5 + Vector3.UP * 0.3)
				game.eye.camera.global_transform = game.eye.camera.global_transform.interpolate_with(want, 1.0 if cut else 0.08)
				_focus(6.0)


## Up it gets. If the curtains were still closed, they are not any more.
func cat_wakes() -> void:
	var cat := game.cat
	var kitchen := game.kitchen
	var at := cat.global_position
	var dark := kitchen.daylight < 0.5
	var head := cat.rig.head.global_position
	var side := atan2(-cat.global_basis.z.x, -cat.global_basis.z.z)
	_shot(_free_view(head, 7.4, 1.6, side + (-0.7 if cat.rig.sprawl > 0.5 else 0.5)), head + Vector3.UP * 0.3, 40.0)
	cat.rig.wink = 0.0
	cat.rig.look_at_point = game.seed_body.global_position
	cat.rig.eyes_open = 0.55
	cat.rig.pupils = 0.8 if dark else 0.05
	Sfx.play_at("chirp", at, 0.7, 0.8)
	await game._wait(1.1)
	if game._skip: return
	cat.rig.curl = 0.0
	cat.rig.sprawl = 0.0
	cat.rig.height = 1.5
	cat.rig.eyes_open = 1.0
	cat.rig.look_at_point = game.hero.global_position + Vector3.UP
	game._glide(game.eye.camera.global_position + Vector3.UP * 0.4, head + Vector3.UP * 1.5, 0.7, 40.0)
	await game._wait(1.0)
	if game._skip: return
	if dark:
		# It takes the shortest way: straight through the curtain.
		Sfx.play_at("yowl", at, 1.0)
		await game._wait(0.35)
		_shot(Vector3(2, 7, 10), Vector3(39, 18, 2), 50.0, 60.0)
		await game._wait(0.35)
		Sfx.play_at("crash", Vector3(30, 14, 2), 0.9)
		Sfx.play_at("rip", Vector3(30, 14, 2), 1.0)
		game.eye.shake(0.8)
		Debris.puff(Vector3(36, 19, 2), Color("e8785c"), 40, 0.15, 7.0)
		kitchen.open_curtains(0.7)
		game.morning()
		await game._wait(1.4)
		if game._skip: return
		at = Kitchen.CAT_START
		cat.global_position = at
		cat.rotation.y = -PI * 0.75
		cat.reset_physics_interpolation()
	cat.rig.height = CatRig.STAND
	cat.rig.pupils = 1.0
	cat.rig.head_tilt = 0.4
	cat.rig.tail_lift = 0.9
	cat.rig.look_at_point = Vector3.INF
	await game._wait(0.1)
	head = at + Vector3.UP * 3.0
	side = atan2(-cat.global_basis.z.x, -cat.global_basis.z.z)
	_shot(_free_view(head, 8.4, -1.4, side + 0.35), head, 44.0)
	Sfx.play_at("meow", at, 1.0)
	game.hud.boss_card(2.2)
	await game._wait(2.3)


# --- what no cat can resist -------------------------------------------------------------

## It sits on the counter and nothing can reach it. Nothing but a bit of string.
func string_lesson() -> void:
	var hero := game.hero
	var cat := game.cat
	var rig := cat.rig
	game.start_film()
	cat.state = Cat.State.WAIT
	rig.swipe = -1.0
	rig.wiggle = 0.0
	rig.head_drop = 0.0
	rig.height = 1.8
	rig.pitch = 0.32
	rig.pupils = 0.0
	rig.eyes_open = 0.62
	rig.look_at_point = hero.global_position + Vector3.UP
	var head := rig.head.global_position
	var ahead := cat.forward()
	var low := _free_view(head, 10.0, -5.5, atan2(ahead.x, ahead.z) + 0.35)
	_shot(low, head + Vector3.UP * 0.2, 46.0)
	game._glide(low.lerp(head, 0.22), head, 3.2, 42.0)
	await _line(Story.STRING_LESSON[0])
	if game._skip: return
	# He has something on his back that he has not thought of for a while.
	var to := cat.global_position - hero.global_position
	hero.model.rotation.y = atan2(-to.x, -to.z)
	hero.model.panic = false
	hero.model.move(0.0, true)
	var chest := hero.global_position + Vector3.UP * 1.0
	_shot(_free_view(chest, 3.7, 0.5, atan2(to.x, to.z) + 0.5), chest + Vector3.UP * 0.15, 40.0)
	await game._wait(0.35)
	if game._skip:
		hero.equip(Avocado.Tool.BOW)
		return
	hero.equip(Avocado.Tool.BOW)
	hero.model.squash(-0.25)
	Sfx.play("twang", 0.7)
	await game._wait(1.0)
	if game._skip: return
	# Somebody lets a bit of string dance in front of its nose.
	head = rig.head.global_position
	var side := ahead.cross(Vector3.UP)
	_shot(head + ahead * 6.2 + side * 2.2 + Vector3.UP * 0.5, head + ahead * 0.8 + Vector3.DOWN * 0.1, 40.0)
	var twine := MeshInstance3D.new()
	twine.mesh = ImmediateMesh.new()
	twine.material_override = Bow.twine_material()
	twine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(twine)
	game._say(Story.STRING_LESSON[1])
	cat.show_symbol("heart", 1.4, 1.2)
	Sfx.play_at("chirp", head, 0.8, 1.2)
	rig.eyes_open = 1.0
	rig.ears_back = 0.0
	rig.tail_speed = 6.0
	var t := 0.0
	game.hud.next_key = "jump"
	while (t < 2.4 or game._line_left > 0.0) and not game._skip:
		t += game.get_process_delta_time()
		var end := head + ahead * 2.9 + side * sin(t * 2.6) * 1.35 + Vector3.UP * (-0.35 + 0.3 * sin(t * 5.2))
		var im: ImmediateMesh = twine.mesh
		im.clear_surfaces()
		Bow.draw_twine(im, head + ahead * 2.9 + side * sin(t * 2.6 + 0.5) * 0.7 + Vector3.UP * 4.2, end, 0.0, game.eye.camera, 0.05)
		rig.look_at_point = end
		rig.pupils = 1.0
		rig.head_tilt = 0.3 * sin(t * 2.6 - 0.5)
		rig.wiggle = smoothstep(0.8, 1.6, t)
		await game._frame()
		if t > 1.0 and game._line_left <= 0.0:
			break
	game.hud.next_key = ""
	twine.queue_free()
	rig.wiggle = 0.0
	rig.head_tilt = 0.0


# --- losing is a place ---------------------------------------------------------------

## The cat picks up what is left of him and takes it to its secret place.
func carried_off() -> void:
	var hero := game.hero
	var cat := game.cat
	game.start_film()
	hero.set_physics_process(false)
	hero.bow.let_go(false)
	hero.model.panic = false
	hero.model.hanging = false
	hero.model.move(0.0, true)
	hero.model.set_mood(HeroModel.Mood.HURT, 9.0)
	await game.hud.fade(true, 0.3)
	if game.seed_body.state == Seed.State.STOLEN:
		game.seed_body.hold()
	var goal := game.kitchen.nearest_walkable(Vector3(31.0, 0, -4.0))
	cat.global_position = game.kitchen.nearest_walkable(goal + Vector3(-11.0, 0, 3.0))
	cat.rotation.y = -PI * 0.5
	cat.reset_physics_interpolation()
	cat.stroll(goal)
	_shot(goal + Vector3(1.0, 2.2, 9.0), goal + Vector3(-5.0, 1.6, 0), 46.0)
	game._glide(goal + Vector3(-1.0, 2.0, 7.4), goal + Vector3(-0.6, 1.6, 0), 3.4, 44.0)
	game.hud.fade(false, 0.3)
	game._say(Story.PICKED_UP)
	var t := 0.0
	while t < 3.4 and not game._skip:
		await game._frame()
		t += game.get_process_delta_time()
		cat.rig.eyes_open = 1.0
		cat.rig.jaw = 0.5
		cat.rig.head_drop = -0.1
		var mouth := cat.rig.mouth
		hero.model.global_position = mouth.global_position + Vector3.DOWN * 0.95 - cat.forward() * 0.1
		hero.model.rotation = Vector3(-1.35, cat.rotation.y + PI * 0.5, 0.0)
	await game.hud.fade(true, 0.5)
	hero.model.position = Vector3.ZERO
	hero.model.rotation = Vector3.ZERO
	hero.model.set_mood(HeroModel.Mood.WORRIED, 1.5)
	cat.rig.jaw = 0.0


# --- 4. goodbye ----------------------------------------------------------------------

## First the tag. Then the bow: every chapter gives him a toy and takes it away again, and this
## one he gives away himself.
func gift() -> void:
	var hero := game.hero
	var cat := game.cat
	game.start_film()
	var ahead := cat.forward()
	var spot := cat.global_position + ahead * 4.2
	spot = game.kitchen.nearest_walkable(spot)
	var to := cat.rig.head.global_position
	spot.y = 0.02
	await game.hud.fade(true, 0.25)
	hero.place(spot, 0.0)
	hero.model.rotation.y = atan2(-(to.x - spot.x), -(to.z - spot.z))
	hero.model.move(0.0, true)
	var middle := spot.lerp(Vector3(to.x, 0, to.z), 0.5) + Vector3.UP * 1.1
	var turn := atan2(spot.x - to.x, spot.z - to.z)
	_shot(_free_view(middle, 6.6, 0.9, turn + PI * 0.5), middle, 40.0)
	game.hud.fade(false, 0.35)
	await game._wait(0.4)
	if game._skip: return
	var tag := _take_the_tag()
	await _line(Story.TAG_AGAIN)
	hero.model.hanging = false
	tag.queue_free()
	if game._skip: return
	await _line(Story.GIFT[0])
	if game._skip: return
	await _line(Story.GIFT[1])
	if game._skip: return
	hero.model.has_bow = false
	hero.model.squash(0.25)
	Sfx.play("twang", 0.7, 0.7)
	var coil := MeshInstance3D.new()
	coil.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/twine_coil.vox"), 0.055)
	coil.material_override = VoxelBody.MATERIAL
	coil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.add_child(coil)
	var near := spot.lerp(Vector3(to.x, 0, to.z), 0.28) + Vector3.UP * 0.28
	coil.global_position = hero.global_position + Vector3.UP * 1.0
	create_tween().tween_property(coil, "global_position", near, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await game._wait(0.8)
	if game._skip: return
	game._say(Story.GIFT[2])
	_shot(_free_view(near + Vector3.UP, 4.4, 0.6, turn + PI * 0.4), near.lerp(to, 0.45) + Vector3.UP * 0.5, 38.0)
	await game._wait(0.9)
	# One eye. One paw.
	cat.state = Cat.State.WAIT
	cat.rig.wink = 1.0
	cat.rig.eyes_open = 0.5
	cat.rig.swipe = 0.0
	Sfx.play_at("chirp", to, 0.6, 1.1)
	create_tween().tween_property(cat.rig, "swipe", 0.8, 1.1)
	create_tween().tween_property(coil, "global_position", Vector3(to.x, near.y, to.z) + (near - Vector3(to.x, near.y, to.z)) * 0.42, 0.7).set_delay(0.75).set_trans(Tween.TRANS_SINE)
	await game._wait(1.7)
	cat.rig.swipe = -1.0
	cat.rig.eyes_open = 0.0
	cat.show_symbol("heart", 1.6, 1.0)
	await game._read()
	await game._wait(0.6)
	game.hud.say("")
