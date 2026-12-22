class_name KitchenChapter
extends Game
## Chapter 2. The seed rolls away, the cat wakes up.

@onready var cat: Cat = $Cat
@onready var kitchen: Kitchen = $Level

var _mercy := 12.0


func _setup() -> void:
	number = 2
	cat.kitchen = kitchen
	cat.hero = hero
	cat.seed_body = seed_body
	hud.cat = cat
	hero.model.has_bow = true
	hero.push_limit = 14.0  # he can move a full milk carton, but not a chair
	hero.seed_lost.connect(func() -> void: _tell("lost", Story.LOST, 5.0, 2))
	hero.slammed.connect(func() -> void: cat.hit_by_slam(hero.global_position))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 45.0:
			_tell("fresh", Story.FRESH, 6.0))
	cat.fell_asleep.connect(_win)
	cat.pounce_coming.connect(func() -> void: _tell("bait", Story.BAIT, 3.4, 3))
	cat.got_dizzy.connect(func() -> void: _tell("dizzy", (Story.TAKE_SEED if hero.tool == Avocado.Tool.BOW else "") + Story.DIZZY, 4.0, 3))
	cat.got_tired.connect(func() -> void: _tell("tired", Story.TIRED, 3.0, 2))
	cat.stole_seed.connect(func() -> void: _tell("stolen", Story.STOLEN, 5.0, 3))
	cat.dropped_seed.connect(func() -> void: _tell("dropped", Story.DROPPED, 2.5, 3))
	cat.perched.connect(func() -> void: _tell("perched", (Story.TAKE_BOW if hero.tool == Avocado.Tool.SEED else "") + Story.PERCHED, 7.0, 3))
	cat.saw_string.connect(func() -> void: _tell("string", Story.STRING_BAIT, 2.5, 2))
	cat.fell_for_it.connect(func() -> void: _tell("fell", Story.FELL_FOR_IT, 3.0, 2))
	cat.phase_changed.connect(func(p: int) -> void:
		hud.hint(Story.PHASE_2 if p == 2 else Story.PHASE_3, 3.0)
		Sfx.hurry(1.04 if p == 2 else 1.09))
	Save.reached(2)


# --- opening ---------------------------------------------------------------------------

const DOORSTEP := Kitchen.DOORSTEP
const BED := Kitchen.BED


func _open() -> void:
	stage = Stage.OPENING
	start_film()
	hero.place(DOORSTEP, PI)
	cat.global_position = BED
	cat.rotation.y = -0.95
	cat.rig.curl = 1.0
	cat.rig.height = 0.95
	cat.rig.eyes_open = 0.0
	cat.rig.tail_lift = 0.0
	for i in 40:
		cat.rig.step(0.05)
	cat.reset_physics_interpolation()
	hud.fade(false, 1.0)
	_camera(DOORSTEP + Vector3(1.9, 0.6, 3.6), DOORSTEP + Vector3(0, 0.95, 0), 42.0)
	_glide(DOORSTEP + Vector3(3.6, 1.6, 7.0), DOORSTEP + Vector3(0.2, 1.0, 0), 4.6, 46.0)
	await _wait(0.9)
	_say(Story.WORLD)
	await _wait(2.7)
	# What he sees.
	if not _skip:
		_camera(DOORSTEP + Vector3(0.6, 2.3, 0.3), DOORSTEP + Vector3(9.0, 2.0, 14.0), 62.0)
		_glide(DOORSTEP + Vector3(1.0, 3.2, 1.6), DOORSTEP + Vector3(11.0, 3.4, 14.0), 3.4, 66.0)
	await _wait(3.2)
	await _read()
	if not _skip:
		hud.say("")
		hero.model.squash(0.35)
		Sfx.play("lose_seed")
		hero.has_seed = false
		hero.model.has_seed = false
		hero.model.panic = true
		await _roll_away()
	if not _skip:
		await _cat_wakes()
	await hud.fade(true, 0.18)
	_again()
	hud.fade(false, 0.3)


func _roll_away() -> void:
	seed_body.state = Seed.State.STOLEN  # moved by hand, no physics
	seed_body.carrier = null
	seed_body.visible = true
	var path := Curve3D.new()
	for p: Array in [[Vector3(-36.0, 2.9, -29.2), Vector3(0, 1.0, 1.4)], [Vector3(-34.9, 0.3, -25.4), Vector3(0.5, -0.6, 1.4)], [Vector3(-33.0, 1.5, -22.0), Vector3(1.0, 0, 1.4)],
			[Vector3(-30.6, 0.3, -18.4), Vector3(1.2, -0.2, 2.2)], [Vector3(-27.0, 0.3, -9.0), Vector3(0.4, 0, 4.4)], [Vector3(-26.6, 0.3, 0.0), Vector3(-0.3, 0, 2.2)], [Vector3(-27.6, 0.3, 5.0), Vector3(-0.4, 0, 0.8)]]:
		path.add_point(p[0], -(p[1] as Vector3), p[1])
	var length := path.get_baked_length()
	var t := 0.0
	var said := false
	_camera(DOORSTEP + Vector3(4.4, 0.4, 7.2), DOORSTEP + Vector3(0.6, 0.6, 1.0), 50.0)
	while t < 1.0 and not _skip:
		await get_tree().physics_frame
		if not is_inside_tree():
			await _never
		t = minf(t + get_physics_process_delta_time() / 4.4, 1.0)
		var before := seed_body.global_position
		seed_body.global_position = path.sample_baked((1.0 - pow(1.0 - t, 1.7)) * length)
		var moved := seed_body.global_position - before
		if t < 0.03:
			seed_body.reset_physics_interpolation()
		elif moved.length() > 0.001:
			var roll := Vector3.UP.cross(moved.normalized())
			if roll.length() > 0.01:
				seed_body.global_basis = Basis(roll.normalized(), moved.length() / Seed.RADIUS) * seed_body.global_basis
		if not said and t > 0.10:
			said = true
			hud.say(Story.OOPS)
		if t > 0.2:
			var at := seed_body.global_position
			var want := Transform3D(Basis.IDENTITY, at + Vector3(2.8, 1.5, -3.6)).looking_at(at + Vector3(-0.8, 0.4, 1.8))
			eye.camera.global_transform = eye.camera.global_transform.interpolate_with(want, 0.075)
	Sfx.play_at("seed_hit", seed_body.global_position, 1.0)


func _cat_wakes() -> void:
	hud.say("")
	# First the picture on the wall, then down to the real one.
	_camera(BED + Vector3(11.0, 2.4, -6.4), Kitchen.PORTRAIT, 40.0)
	await _wait(1.7)
	if _skip:
		return
	_glide(BED + Vector3(8.0, 4.6, -5.6), BED + Vector3(0.2, 0.9, -0.2), 1.0, 44.0)
	await _wait(1.6)
	if _skip:
		return
	cat.rig.look_at_point = seed_body.global_position
	cat.rig.eyes_open = 0.55
	cat.rig.pupils = 0.05
	Sfx.play_at("chirp", cat.global_position, 0.7, 0.8)
	await _wait(1.1)
	cat.rig.curl = 0.0
	cat.rig.height = 1.5
	cat.rig.eyes_open = 1.0
	_glide(BED + Vector3(7.0, 2.6, -4.8), BED + Vector3(0.6, 2.7, -0.4), 1.4, 40.0)
	await _wait(0.9)
	cat.rig.pupils = 1.0
	cat.rig.head_tilt = 0.4
	cat.rig.tail_lift = 0.9
	Sfx.play_at("meow", cat.global_position, 1.0)
	hud.boss_card(2.2)
	await _wait(2.3)


# --- the fight ----------------------------------------------------------------------------

func _again() -> void:
	stage = Stage.PLAY
	hud.card([], 0.0)
	hero.place(Kitchen.START, PI * 1.04)
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = true
	cat.global_position = Kitchen.CAT_START
	cat.rotation.y = -0.9
	cat.rig.curl = 0.0
	cat.rig.look_at_point = Vector3.INF
	cat.reset_physics_interpolation()
	cat.start_fight()
	_take_over(PI * 1.04)
	hud.fighting = true
	hud.reset_bars()
	hud.hint(Story.GET_SEED, 3.0)
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		if seed_body.state == Seed.State.STOLEN:
			hud.hint(Story.STOLEN, 5.0))
	hud.toggle_help(true)
	get_tree().create_timer(7.5).timeout.connect(hud.toggle_help.bind(false))
	Sfx.purr(false)
	Sfx.tune("music_cat")
	Sfx.hurry(1.0)


func _process(delta: float) -> void:
	super(delta)
	if stage == Stage.PLAY:
		_mercy -= delta
		if hero.freshness < 28.0 and _mercy <= 0.0:
			# Nearly brown and nothing in sight: a lime turns up nearby.
			_mercy = 24.0
			if get_tree().get_nodes_in_group("limes").is_empty():
				Lime.drop(self, hero, kitchen.nearest_walkable(hero.global_position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))) + Vector3.UP * 3.0)
		if not hero.has_seed and seed_body.is_loose() and seed_body.global_position.y > 4.4 and seed_body.since_thrown > 4.0:
			_tell("call", Story.CALL, 5.0, 2)
	elif stage == Stage.WON:
		var gap := Vector2(hero.global_position.x - kitchen.flap_place.x, hero.global_position.z - kitchen.flap_place.z).length()
		if gap < 2.6:
			if hero.has_seed:
				_leave()
			elif not _told.has("need"):
				_told["need"] = 1
				hud.hint(Story.NEED_SEED, 3.0)


func _win() -> void:
	if stage != Stage.PLAY:
		return
	stage = Stage.WON
	hero.browning = 0.0
	Sfx.music(false)
	Sfx.play("win")
	hud.hint(Story.ASLEEP, 2.5)
	await get_tree().create_timer(2.6).timeout
	kitchen.open_flap()
	hud.exit_point = kitchen.flap_place + Vector3.UP * 3.4
	hud.hint(Story.LEAVE, 6.0)


## Every chapter gives him a toy and takes it away again.
func _lose_the_bow(door: Vector3) -> void:
	hero.model.move(0.0, true)
	hero.model.squash(0.35)
	Sfx.play_at("stick", door + Vector3.UP, 1.0, 0.7)
	eye.shake(0.3)
	hero.model.has_bow = false
	var bow := MeshInstance3D.new()
	bow.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/bow.vox"), HeroModel.BOW_VOXEL)
	bow.material_override = VoxelBody.MATERIAL
	bow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(bow)
	var from := door + Vector3(0.0, 1.1, -0.9)
	bow.global_position = from
	var fall := create_tween().set_parallel()
	fall.tween_method(func(k: float) -> void:
		bow.global_position = from + Vector3(0.9 * k, 1.3 * sin(k * PI) - 1.0 * k * k, -1.1 * k), 0.0, 1.0, 0.6)
	fall.tween_property(bow, "rotation", Vector3(-PI * 0.5, 2.4, 0.4), 0.6)
	await _wait(0.55)
	Sfx.play("twang", 0.9, 0.7)
	hero.model.rotation.y = PI * 0.15  # he looks back at it
	hero.model.set_mood(HeroModel.Mood.WORRIED, 1.8)
	_say(Story.BOW_LOST)
	await _read()
	hero.model.rotation.y = PI
	hud.say("")
	Save.write("progress", "bow", false)


func _leave() -> void:
	stage = Stage.LEAVING
	hero.controllable = false
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.toggle_help(false)
	start_film()
	var door := kitchen.flap_place
	_glide(door + Vector3(-3.8, 2.4, -6.4), door + Vector3(0, 1.3, 0), 1.0, 48.0)
	hero._facing = PI
	hero.collision_mask = 0
	hero.bow.let_go(false)
	hero.set_physics_process(false)
	hero.model.hanging = false
	hero.model.move(2.4, true)
	hero.model.rotation.y = PI
	var t := create_tween()
	t.tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z - 1.6), 0.7)
	t.tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z - 0.5), 0.5)
	await _wait(1.25)
	if hero.model.has_bow:
		await _lose_the_bow(door)
	hero.model.move(2.4, true)
	create_tween().tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z + 1.8), 1.3)
	await _wait(0.6)
	await hud.fade(true, 1.2, Color(1.0, 0.97, 0.86))
	Save.reached(3)
	Sfx.purr(false)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()
