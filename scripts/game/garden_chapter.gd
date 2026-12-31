class_name GardenChapter
extends Game
## Chapter 6. Later on Thursday night, in the garden.
##
## Now there is soil everywhere, and he has nothing to put into it. A crow has seen how the moon laid
## an egg, right in front of her beak, and the egg has a crack already, so any minute now... He goes
## and gets it back: on the head of a cat that wants a bit of string, up a tree with steps that he
## makes out of himself, and with a few things that glitter.
##
## He is getting soft, and soft is sticky. That is the new toy, and it is also what the chapter is
## about: everything that he mends out here he mends with a piece of himself, and there is only so
## much of him.

## Checkpoints. Restarting begins at the last one.
enum { ON_THE_TERRACE, ON_THE_CAT, THE_HUNT, THE_TREE, THE_TOP, THE_STORM }

## What he is doing right now.
enum Step { NOTHING, LOOK, BRIDGE, MEND, ANTS, SHINY, HUNT, CLIMB, KITE, EATEN, HIGHER, TRAP, CHOICE, GIVE, HOLD, EMPTY, LISTEN }

const EAST := -PI * 0.5
const WEST := PI * 0.5
const SOUTH := PI
const POT := Vector3(7.4, 9.6, 18.8)  ## he landed in it
const SILL := Vector3(1.4, 10.65, 20.0)
const BRIDGE := Vector3(28.0, 2.5, 20.0)
const CAT_AT := Vector3(40.0, 2.45, 27.0)
const HUNT_AT := Vector3(82.0, 0.1, 62.0)  ## as far as the water does not go
const FOOT := Vector3(92.6, 0.05, 48.4)  ## of the tree
const ON_TOP := Vector3(95.0, 44.2, 58.4)
const HATCH := Vector3(99.6, 44.1, 71.6)
const LIMB := 24.8  ## how high one is on the first branch
const SHINIES: Array[Vector3] = [Vector3(62.0, 1.3, 43.6), Vector3(18.4, 9.0, 56.0), Vector3(34.6, 1.0, 93.6), Vector3(58.0, 11.6, 131.4), Vector3(112.0, 11.6, 131.4), Vector3(66.0, 1.3, 68.0)]
const WATER_FROM := 5  ## the sprinkler goes on for this one
const PERCHES: Array[Vector3] = [Vector3(76.0, 5.4, 48.6), Vector3(48.4, 16.0, 23.0), Vector3(30.0, 10.3, 131.2), Vector3(100.0, 10.3, 131.2), Vector3(139.4, 10.3, 92.0), Vector3(139.4, 10.3, 28.0), Vector3(15.6, 7.0, 99.0), Vector3(118.0, 15.0, 105.6), Vector3(18.4, 8.6, 56.0), Vector3(112.0, 14.4, -0.8), Vector3(81.6, 5.6, 88.6), Vector3(56.0, 3.4, 72.0)]
const DEW: Array[Vector3] = [Vector3(83.0, 28.6, 48.0), Vector3(111.0, 45.2, 56.0), Vector3(94.0, 45.2, 74.6)]
const CRACKS := [[Vector3(117.7, 45.0, 69.3), 1], [Vector3(116.0, 45.1, 66.5), 1], [Vector3(117.7, 45.0, 59.9), 2], [Vector3(116.0, 45.1, 62.7), 2]]  ## where her nest breaks, and which quarter of it
const CRACK_NEEDS := 9
const ENOUGH := 33  ## so much of him is left. Four cracks would need 36
const DAMP := 2.4  ## freshness that the night air gives him back every second
const SNAILS := [[Vector3(22.0, 2.42, 9.0), 1.2], [Vector3(66.0, 0.05, 40.0), 1.5], [Vector3(54.0, 0.05, 90.0), 0.9], [Vector3(93.6, 0.05, 57.0), 0.4], [Vector3(92.0, 44.12, 55.6), 1.7], [Vector3(116.0, 0.05, 101.0), 0.3]]
const GNOMES := [[Vector3(15.6, 0, 99.0), PI * 0.5], [Vector3(40.0, 0, 76.0), 2.4], [Vector3(76.0, 0, 62.0), 2.0], [Vector3(88.0, 0, 44.0), 1.5], [Vector3(96.0, 0, 82.0), -0.2]]
const PLAN := ["toys/blob_0", "garden/shiny_coin v", "garden/pip"]
const OLDER := 3.0

@onready var garden: Garden = $Level

var step := Step.NOTHING
var crow: Lenore
var nest: Nest
var ride: CatRide
var glue: Glue
var ants: Ants
var snail: Snail
var sprinkler: Sprinkler
var films: GardenFilms
var gutter: Gutter
var stick: Array[Node3D] = []  ## both halves of their bridge
var bridge: GlueSpot
var kite_spot: GlueSpot
var pet: CatRig  ## the cat, when nobody sits on it
var bag := 0
var visits := 0

var _tried := 0.0
var _busy := false
var _shiny: Shiny
var _next_shiny := 0
var _spots: Array[GlueSpot] = []
var _crack := 0
var _last_dry := Vector3.ZERO  ## where the cat was before it got wet
var _safe_at := Vector3.ZERO
var _falling := false
var _lines := 0
var _call := 0.0
var _told_snail := -1
var _snail_at := 0
var _slow_for := 0.0
var _gnome := 0
var _gnome_wait := 6.0
var _wait_dry := 0.0
var _piece := 0.3
var _given := 0
var _drops: Array[Dictionary] = []
var _next_drop := 1.0
var _thunder := 6.0
var _dew: Array[Node3D] = []
var _seed_wait := 0.0
var _salad: Array[VoxelBody] = []
var _rustle := 0.0
var _crickets: AudioStreamPlayer3D
var _patter: AudioStreamPlayer3D


func _setup() -> void:
	number = 6
	VoxelBody.most_loose = 110
	VoxelBody.lowest = -8.0
	eye.camera.far = 1600.0
	hero.can.bow = false
	hero.can.call = false
	hero.can.slam = false
	hero.model.has_bow = false
	hero.model.crack_seed()
	seed_body.crack()
	hero.browning = 0.0
	hud.seed_matters = false
	nest = Nest.new()
	add_child(nest)
	nest.global_position = Garden.NEST
	await Loading.breath()
	crow = Lenore.new()
	crow.hero = hero
	crow.seed_body = seed_body
	crow.nest = Garden.NEST + Vector3.UP * 1.0
	crow.home = Garden.NEST + Vector3.UP * 1.0
	crow.deck = Garden.TOP + 2.1
	add_child(crow)
	crow.caught.connect(_a_paw)
	crow.says.connect(_crow_says)
	crow.struck.connect(_she_hits)
	crow.got_stuck.connect(_she_sticks)
	crow.broke_loose.connect(func() -> void: _call = 0.0)
	crow.took_bait.connect(func() -> void:
		_crow(Story.CROW_THANKS[_lines % 2])
		_lines += 1
		hud.hint(Story.Y_THIN, 3.0, true))
	crow.has_it_back.connect(func() -> void: seed_body.steal(nest.seat))
	await Loading.breath()
	_build_bridge()
	ants = Ants.new()
	add_child(ants)
	snail = Snail.new()
	snail.hero = hero
	add_child(snail)
	snail.put(SNAILS[0][0], SNAILS[0][1])
	sprinkler = Sprinkler.new()
	sprinkler.position = Garden.SPRINKLER
	add_child(sprinkler)
	sprinkler.wet.connect(_got_wet)
	await Loading.breath()
	glue = Glue.new()
	add_child(glue)
	glue.cost = 0.32
	glue.life = 19.0
	glue.pays = not overripe
	glue.on = false
	glue.paints = true
	glue.swapped.connect(_put_bait)
	kite_spot = GlueSpot.put(self, Garden.KITE + Vector3(-0.4, -2.4, 0.0), Vector3.LEFT, 8, 2.1)
	kite_spot.open = false
	kite_spot.filled.connect(_ants_smell_it)
	for at in DEW:
		_dew.append(_drop_of_dew(at))
	gutter = Gutter.new()
	add_child(gutter)
	gutter.left.connect(_out_again)
	await Loading.breath()
	films = GardenFilms.new()
	films.game = self
	add_child(films)
	films._family()
	await Loading.breath()
	_crickets = Sfx.ambience("crickets", garden, Vector3(70.0, 3.0, 66.0), 0.0001, 70.0)
	_patter = Sfx.ambience("rain", garden, Garden.NEST + Vector3.UP * 8.0, 0.0001, 40.0)
	hide_sticker("gnome", Vector3(12.6, 1.3, 99.0))
	hide_sticker("night", Vector3(137.4, 11.9, 129.8))
	hide_sticker("acorn", Vector3(72.4, 30.9, 49.4))
	hide_sticker("bauble", Gutter.AT + Vector3(2.2, 1.6, 0.6))  # right behind him
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 16.0 and step in [Step.CLIMB, Step.HIGHER, Step.TRAP]:
			_tell("air", Story.Y_AIR, 4.0))
	hero.seed_found.connect(_he_has_it)
	Save.reached(6, checkpoint)


## Popsicle's stick. It never made it across the street, but it was a very good bridge.
func _build_bridge() -> void:
	for i in 2:
		var g := VoxelGrid.load_vox("res://assets/props/garden/stick_%s.vox" % "ab"[i])
		var hinge := Node3D.new()
		hinge.position = Vector3(23.5 if i == 0 else 32.5, Garden.TERRACE + 0.12, 20.0)
		hinge.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(hinge)
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(g, 0.1, Vector3(0.0 if i == 0 else -float(g.nx), -2.5, -10) * 0.1)
		mi.material_override = VoxelBody.PROP_MATERIAL
		hinge.add_child(mi)
		var solid := StaticBody3D.new()
		solid.collision_layer = 0b10
		solid.collision_mask = 0
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = Vector3(4.7, 0.42, 1.9)
		shape.position.x = 2.35 if i == 0 else -2.35
		solid.add_child(shape)
		hinge.add_child(solid)
		stick.append(hinge)
	bridge = GlueSpot.put(self, BRIDGE + Vector3(0, -1.0, 0), Vector3(0.0, 0.7, 1.0), 9, 1.7)
	bridge.open = false
	bridge.filled.connect(_bridge_holds)


## `k` is how much it hangs down in the middle.
func bend_bridge(k: float) -> void:
	stick[0].rotation.z = -0.25 * k
	stick[1].rotation.z = 0.25 * k


func _drop_of_dew(at: Vector3) -> Node3D:
	var drop := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.84
	ball.radial_segments = 12
	ball.rings = 6
	drop.mesh = ball
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.62, 0.84, 1.0, 0.62)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.03
	look.metallic_specular = 1.0
	look.emission_enabled = true
	look.emission = Color(0.20, 0.36, 0.55)
	drop.material_override = look
	drop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(drop)
	drop.global_position = at
	return drop


func _open() -> void:
	stage = Stage.OPENING
	Sfx.tune("music_garden")
	await films.opening()
	await hud.fade(true, 0.18)
	films.finish()
	_again()
	hud.fade(false, 0.35)


func _again() -> void:
	hud.card([], 0.0)
	stage = Stage.PLAY
	hud.fighting = true
	hud.reset_bars()
	Sfx.hurry(1.0)
	Sfx.tune("music_garden")
	seed_body.visible = true
	seed_body.steal(nest.seat)
	hud.thief = nest
	hud.thief_label = Story.MARK_SEED
	crow.global_position = crow.home
	crow.go(Lenore.State.OFF)
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = false
	bend_bridge(0.0)
	ants.crumbs = 3
	ants.march(HOME)
	if checkpoint >= ON_THE_CAT:
		hero.model.take_spoon()
	if checkpoint >= THE_HUNT:
		_next_shiny = SHINIES.size()
		bag = SHINIES.size()
		sprinkler.start()
	if checkpoint >= THE_TREE:
		_older(OLDER)
		_cat_stays_here()
	if checkpoint >= THE_TOP:
		_older(OLDER)
		garden.kite.queue_free()
		garden.clouds = 0.35
	match checkpoint:
		ON_THE_CAT:
			_mount(CAT_AT, -PI * 0.75)
			_go(Step.SHINY)
			_show_shiny()
		THE_HUNT:
			_mount(HUNT_AT, 0.4)
			_begin_hunt()
		THE_TREE:
			_start_at(FOOT, EAST, Step.CLIMB)
			_use_glue()
		THE_TOP:
			_start_at(ON_TOP, EAST - 0.5, Step.TRAP)
			_use_glue()
			_begin_trap()
		THE_STORM:
			_start_at(ON_TOP + Vector3(9.0, 0, 4.0), EAST, Step.CHOICE)
			_use_glue()
			_begin_storm()
		_:
			_start_at(POT, WEST, Step.LOOK)


func _start_at(at: Vector3, yaw: float, first: Step) -> void:
	hero.place(at, yaw)
	_safe_at = at
	_take_over(yaw, -0.18)
	_go(first)


func _reach(which: int) -> void:
	if which <= checkpoint:
		return
	checkpoint = which
	Save.reached(6, which)


## It goes one way only.
func _older(by: float) -> void:
	if overripe:
		return
	hero.best_freshness = maxf(hero.best_freshness - by, 20.0)
	hero.start_with(hero.freshness)


# --- the terrace ---------------------------------------------------------------------------------------------------

const ROAD: Array[Vector3] = [Vector3(61.0, 2.42, 31.0), Vector3(50.0, 2.42, 29.0), Vector3(40.0, 2.42, 23.0), Vector3(33.2, 2.42, 20.0)]
const HOME: Array[Vector3] = [Vector3(61.0, 2.42, 31.0), Vector3(50.0, 2.42, 29.0), Vector3(40.0, 2.42, 23.0), Vector3(32.6, 2.72, 20.0), Vector3(23.4, 2.72, 20.0), Vector3(20.6, 2.42, 23.6), Vector3(20.2, 2.42, 30.0), Vector3(21.6, 2.42, 36.0), Vector3(22.0, 0.1, 37.4), Vector3(20.0, 0.1, 43.0)]


func _look_inside() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.movie_night)
	await _film(films.clumsy)
	bend_bridge(1.0)
	_busy = false
	stage = Stage.PLAY
	hero.place(Vector3(13.0, Garden.TERRACE + 0.05, 20.0), EAST)
	_take_over(EAST, -0.24)
	_go(Step.BRIDGE)


func _at_the_bridge() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.soft)
	_busy = false
	stage = Stage.PLAY
	hero.place(Vector3(23.0, Garden.TERRACE + 0.05, 20.2), EAST)
	_take_over(EAST, -0.42)
	_use_glue()
	_go(Step.MEND)
	hud.hint(Story.Y_GLUE, 9.0, true)


func _use_glue() -> void:
	if hero.toy != glue:
		glue.give(hero)
	glue.on = true
	glue.spots = [bridge, kite_spot]


func _bridge_holds(_spot: GlueSpot) -> void:
	if step != Step.MEND:
		return
	_go(Step.ANTS)
	Stats.add("mended")
	hud.clear_hint()
	Sfx.play_at("creak", BRIDGE, 0.8, 1.2)
	var t := create_tween()
	t.tween_method(bend_bridge, 1.0, -0.06, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(bend_bridge, -0.06, 0.0, 0.2)
	t.tween_callback(func() -> void:
		Sfx.play_at("clunk", BRIDGE, 0.8, 1.4)
		Sfx.play("ding", 0.6, 1.1)
		hero.model.set_mood(HeroModel.Mood.HAPPY, 3.0))
	for b in bridge._blobs:
		if is_instance_valid(b):
			create_tween().tween_property(b, "position:y", b.position.y + 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.8, false).timeout
	ants.stop_at = INF
	var from := ants.head
	ants.march(HOME, [], from)
	ants.crumbs = 3
	ants.fast = 5.0
	await get_tree().create_timer(3.4, false).timeout
	if step != Step.ANTS or _busy:
		return
	_busy = true
	await _film(films.a_very_big_spoon)
	await _film(films.a_bit_of_string)
	_busy = false
	stage = Stage.PLAY
	_reach(ON_THE_CAT)
	_mount(CAT_AT, -PI * 0.75)
	_go(Step.SHINY)
	_show_shiny()
	hud.hint(Story.Y_RIDE, 9.0, true)


# --- on the cat ---------------------------------------------------------------------------------------------------------

func _mount(at: Vector3, yaw: float) -> void:
	if hero.toy == glue:
		hero.toy = null
		glue.on = false
	if pet:
		pet.queue_free()
		pet = null
	ride = CatRide.new()
	ride.rod = "spoon"
	ride.sharp = 11.0
	ride.give(hero)
	ride.mount(at, yaw)
	ride.prey = crow
	ride.landed.connect(func() -> void: _told["flicked"] = 1)
	crow.ride = ride
	sprinkler.victims = [ride.cat]
	_salad.clear()
	for b in garden.bodies:  # a cat runs straight through a salad
		if b.kind == "plant" and not b.name.begins_with("Pumpkin") and not b.name.begins_with("Mole"):
			ride.cat.add_collision_exception_with(b)
			_salad.append(b)
	_last_dry = at
	_take_over(yaw, -0.24)
	Sfx.tune("music_ride")


## One after the other, so nobody has to think about where to go.
func _show_shiny() -> void:
	if _next_shiny >= SHINIES.size():
		_shinies_done()
		return
	_shiny = Shiny.put(self, _next_shiny, SHINIES[_next_shiny], ride.cat)
	_shiny.reach = 3.4
	_shiny.taken.connect(_got_shiny)
	if _next_shiny >= WATER_FROM:
		sprinkler.start()
	_tried = 0.0


func _got_shiny(which: Shiny) -> void:
	bag += 1
	_next_shiny += 1
	Stats.add("shiny")
	Sfx.play("ding", 0.8, 0.9 + 0.09 * bag)
	hero.model.squash(-0.2)
	hero.model.set_mood(HeroModel.Mood.HAPPY, 2.0)
	which.reach = 0.0
	var fly := create_tween()
	fly.tween_method(func(k: float) -> void:
		if is_instance_valid(which):
			which.global_position = which.global_position.lerp(hero.global_position + Vector3.UP * 0.9, k)
			which.scale = Vector3.ONE * maxf(1.0 - k, 0.01), 0.0, 1.0, 0.35)
	fly.tween_callback(which.queue_free)
	_shiny = null
	hud.clear_hint()
	await get_tree().create_timer(0.3, false).timeout
	if step == Step.SHINY:
		_show_shiny()


func _shinies_done() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.the_moon_has_laid_an_egg)
	_busy = false
	stage = Stage.PLAY
	_reach(THE_HUNT)
	ride.mount(HUNT_AT, 0.4)
	_take_over(0.4, -0.2)
	_begin_hunt()


func _begin_hunt() -> void:
	seed_body.visible = true
	seed_body.steal(crow.rig.claws)
	hud.thief = crow
	hud.thief_label = Story.MARK_SEED
	crow.spots.clear()
	for at in PERCHES:  # right on top of whatever is there
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 16.0, 0b11, [ride.cat.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		crow.spots.append(hit.position if hit else at)
	crow.can_dive = true
	crow.begin_hunt(0)
	_boss()
	Sfx.tune("music_crow")
	_go(Step.HUNT)
	_crow(Story.CROW_SIT[0])


func _boss() -> void:
	hud.boss = crow
	hud.boss_name = Story.CROW
	hud.boss_awake = true
	hud.reset_bars()


## Paws and beaks: does the cat reach her?
func _watch_the_paws() -> void:
	ride.prey_speed = crow.velocity
	if ride.state != CatRide.State.JUMP or not crow.can_be_caught():
		return
	var from := ride.cat.global_position + Vector3.UP * 1.5
	var paws := from + ride.forward() * 3.4 + Vector3.UP * 0.5
	var her := crow.global_position + Vector3.UP * 0.9
	if Geometry3D.get_closest_point_to_segment(her, from, paws).distance_to(her) < 3.1:
		crow.paws(ride.cat.velocity)


func _a_paw(times: int) -> void:
	Stats.add("paws")
	hit_stop(0.10)
	eye.shake(0.5)
	hud.clear_hint()
	_hush()
	if times < Lenore.NEEDED:
		_crow(Story.CROW_HIT[times - 1])
		return
	if _busy:
		return
	_busy = true
	await get_tree().create_timer(0.7, false).timeout
	await _film(films.a_worm)
	_busy = false
	stage = Stage.PLAY
	_reach(THE_TREE)
	_off_the_cat()
	_cat_stays_here()
	_older(OLDER)
	seed_body.steal(nest.seat)
	hud.thief = nest
	crow.global_position = crow.home
	crow.go(Lenore.State.OFF)
	_start_at(FOOT, EAST, Step.CLIMB)
	_use_glue()
	Sfx.tune("music_garden")


func _off_the_cat() -> void:
	if ride == null:
		return
	garden.pusher = Vector3(0, -1000, 0)
	crow.ride = null
	sprinkler.victims = []
	ride.take_away()
	ride = null
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = false


## It sits below the tree and looks up at a ball of yarn. That is going to take all night.
func _cat_stays_here() -> void:
	if pet:
		return
	pet = CatRig.new()
	add_child(pet)
	pet.global_position = GardenFilms.WAITS
	pet.rotation.y = PI
	pet.height = 1.35
	films.hang_up_the_yarn()


func _the_cat_waits(delta: float) -> void:
	if pet == null:
		return
	pet.look_at_point = films.yarn_at()
	pet.pupils = 1.0
	pet.tail_lift = 0.2
	pet.tail_speed = 2.4
	pet.step(delta)


func _got_wet(_who: Node3D) -> void:
	if ride == null or stage != Stage.PLAY or ride.state == CatRide.State.SPOOK:
		return
	Stats.add("wet")
	Sfx.play_at("yowl", ride.cat.global_position, 1.0, 1.1)
	Sfx.play_at("splash", ride.cat.global_position, 0.8, 1.3)
	Debris.puff(ride.cat.global_position + Vector3.UP * 2.0, Color("bcdcec"), 26, 0.13, 5.0, Vector3.UP * 5.0)
	eye.shake(0.4)
	hero._change_freshness(1.0, Vector3.ZERO)
	ride.spook(ride.cat.global_position - Garden.SPRINKLER, 1.3)
	hud.hint(Story.Y_WATER, 3.0, true)


## It does not look where it is going. It looks at a ball of yarn.
func _through_the_salad(delta: float) -> void:
	_rustle -= delta
	if _rustle > 0.0 or ride.speed < 4.0:
		return
	var at := ride.cat.global_position
	for b in _salad:
		if is_instance_valid(b) and absf(b.global_position.x - at.x) < 2.6 and absf(b.global_position.z - at.z) < 2.6 and at.y < 3.0:
			_rustle = 0.35
			b.wobble(1.0)
			Debris.puff(at + Vector3.UP * 1.6 + ride.forward() * 1.4, Color("6a9a4a"), 9, 0.12, 5.0, Vector3.UP * 4.0)
			Sfx.play_at("plant", at, 0.6, randf_range(0.9, 1.2))
			return


## A cat in a pond is not in there for long.
func _watch_the_pond() -> void:
	var at := ride.cat.global_position
	if garden.in_pond(at) and at.y < -0.35:
		if ride.state != CatRide.State.JUMP:
			garden.splash(at)
			Stats.add("wet")
			Sfx.play_at("yowl", at, 1.0, 1.1)
			ride.jump_to(_last_dry)
			hud.hint(Story.Y_WATER, 3.0, true)
	elif ride.cat.is_on_floor() and not Garden.POND.grow(2.0).has_point(Vector2(at.x, at.z)):
		_last_dry = at


# --- up the tree --------------------------------------------------------------------------------------------------------------

func _ants_smell_it(_spot: GlueSpot) -> void:
	if step != Step.KITE:
		return
	_go(Step.EATEN)
	hud.clear_hint()
	Stats.add("mended", 0.0)
	var x := Garden.TREE.x
	var up := Vector3.LEFT
	ants.crumbs = 0
	ants.round_and_round = false
	ants.fast = 15.0
	Sfx.play("ding", 0.6, 1.3)
	hud.hint(Story.Y_THEY_COME, 4.0)
	ants.march([Vector3(84.0, 0.08, 54.0), Vector3(93.0, 0.08, 52.6), Vector3(x - Garden.bark(1.0) - 0.4, 1.0, 51.4), Vector3(x - Garden.bark(12.0) - 0.3, 12.0, 51.2), Vector3(x - Garden.bark(24.0) - 0.3, 24.0, 51.2), Vector3(97.0, 27.0, 50.2), Vector3(96.4, 30.4, 48.6)],
		[Vector3.UP, Vector3.UP, up, up, up, up, up], 16.0)
	await ants.arrived
	if step != Step.EATEN:
		return
	ants.swarm(Garden.KITE + Vector3(-0.35, -1.6, 0), Vector3(3.4, 5.0, 0.0), Vector3.LEFT)
	var kite := garden.kite
	kite.unbreakable = false
	var t := 0.0
	while t < 3.4 and is_instance_valid(kite) and kite.count > kite.start_count * 0.25:
		await get_tree().create_timer(0.11, false).timeout
		t += 0.11
		if not is_instance_valid(kite):
			break
		var r := 6.6 * sqrt(clampf(t / 3.0, 0.05, 1.0))
		var a := randf() * TAU
		var q := randf_range(0.2, 1.0) * r
		kite.carve(Garden.KITE + Vector3(-0.1, -2.4 + sin(a) * q * 1.15, cos(a) * q * 0.8), randf_range(0.7, 1.15), Vector3(-1.0, -1.0, 0), 5)
		if int(t * 9.0) % 3 == 0:
			Sfx.play_at("nom", Garden.KITE, 0.35, randf_range(1.5, 2.0))
	if is_instance_valid(kite):
		kite.crumble()
	kite_spot.clear()
	Sfx.play("ding", 0.7, 1.2)
	ants.swarm(Vector3.INF, Vector3.ONE)
	ants.head = 0.0
	ants.march([Vector3(96.6, 30.0, 49.8), Vector3(97.0, 27.0, 50.6), Vector3(x - Garden.bark(24.0) - 0.3, 24.0, 51.2), Vector3(x - Garden.bark(1.0) - 0.4, 1.0, 51.4), Vector3(84.0, 0.08, 56.0)], [up, up, up, up, Vector3.UP])
	ants.head = 30.0 * Ants.GAP
	hero.model.set_mood(HeroModel.Mood.HAPPY, 3.0)
	_go(Step.HIGHER)


## Down there is far away. The place where he was last is better.
func _watch_his_step(at: Vector3) -> void:
	if step >= Step.TRAP:  # up there it is about the crow, and nobody climbs a tree twice
		if _is_up_there(at) and hero.controllable and Garden.DECK.grow(-0.8).has_point(Vector2(at.x, at.z)):
			_safe_at = at + Vector3.UP * 0.05
		if at.y < Garden.TOP - 0.4 and not _falling and not _busy:
			_fell()
		return
	if hero.is_on_floor() and hero.controllable and _stands_on_wood(at):
		_safe_at = at + Vector3.UP * 0.05
	if _falling or _busy:
		return
	if _safe_at.y > 9.0 and at.y < _safe_at.y - 8.5 and not hero.is_on_floor():
		_fell()


func _stands_on_wood(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 0.5, 0b11, [hero.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit and not hit.collider is GlueBlob


func _fell() -> void:
	_falling = true
	Stats.add("falls")
	hero.controllable = false
	Sfx.play("whoosh", 0.8, 0.8)
	await hud.fade(true, 0.2)
	hero.place(_safe_at, hero._facing)
	hero.velocity = Vector3.ZERO
	eye.snap()
	hero.controllable = true
	hud.fade(false, 0.25)
	_falling = false
	_tell("fell", Story.FELL.pick_random(), 2.0, 3)


func _is_up_there(at: Vector3) -> bool:
	return at.y > Garden.TOP + 1.6 and hero.is_on_floor() and Garden.DECK.grow(1.0).has_point(Vector2(at.x, at.z))


func _up_there() -> void:
	if _busy:
		return
	_busy = true
	garden.clouds = 0.35
	await _film(films.they_never_hatched)
	_busy = false
	stage = Stage.PLAY
	_reach(THE_TOP)
	_older(OLDER)
	snail_to(4)
	_start_at(ON_TOP, EAST - 0.4, Step.TRAP)
	_begin_trap()


# --- something that glitters, in something that sticks ------------------------------------------------------------------------

func _begin_trap(from_hits := 0) -> void:
	seed_body.visible = true
	seed_body.steal(nest.seat)
	hud.thief = nest
	hud.thief_label = Story.MARK_SEED
	crow.glue = glue
	crow.can_dive = from_hits > 0
	crow.begin_nest(from_hits)
	_boss()
	Sfx.tune("music_crow")
	Sfx.hurry(1.0 + 0.05 * from_hits)


## Where he has made enough of a mess. INF when nowhere.
func puddle() -> Vector3:
	var best := Vector3.INF
	var most := 4
	for b in glue.blobs:
		if not is_instance_valid(b) or not b.is_fresh() or b.global_position.y < Garden.TOP:
			continue
		var n := glue.count_near(b.global_position, 1.7)
		if n > most:
			most = n
			best = b.global_position
	return best


func _put_bait() -> void:
	if step != Step.TRAP or bag <= 0 or is_instance_valid(crow.bait) or crow.is_stuck() or not hero.controllable:
		return
	var at := hero.global_position + hero.facing() * 1.4
	var sticky := puddle()
	if sticky != Vector3.INF and sticky.distance_to(hero.global_position) < 4.6:
		at = sticky
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 6.0, 0b11, [hero.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit:
		return
	bag -= 1
	if bag == 0:
		bag = 1  # there is always one more somewhere in there
	var s := Shiny.put(self, bag, hero.model.belly_position(), hero)
	s.reach = 0.0
	s.spinning = false
	var from := s.global_position
	var to := (hit.position as Vector3) + Vector3.UP * 0.75
	hero.model.squash(-0.25)
	Sfx.play_at("pop", from, 0.8, 1.2)
	create_tween().tween_method(func(k: float) -> void:
		if is_instance_valid(s):
			s.global_position = from.lerp(to, k) + Vector3.UP * 1.6 * k * (1.0 - k) * 4.0, 0.0, 1.0, 0.35)
	crow.bait = s
	_tried = 0.0


func _she_sticks() -> void:
	Stats.add("sticky")
	hit_stop(0.08)
	eye.shake(0.4)
	_hush()
	_crow(Story.CROW_STUCK[mini(crow.hits, 2)])
	_call = 0.0


func _call_it(delta: float, at: Vector3) -> void:
	_point_at(nest.seat.global_position + Vector3.UP * 1.6, Story.MARK_SEED)
	if seed_body.is_loose():  # it is on its way
		_call = 0.0
		hud.hold = 0.0
		return
	var near := at.distance_to(Garden.NEST) < 17.0
	hud.hint(Story.Y_CALL if near else Story.Y_NEAR, 1.0, true)
	if near and Input.is_action_pressed("call") and hero.controllable:
		_call = minf(_call + delta / [1.0, 1.4, 1.8][mini(crow.hits, 2)], 1.0)
		seed_body.global_position += Vector3(0, 0.04 * sin(_tried * 60.0), 0)
		if _call >= 1.0:
			_call = 0.0
			Stats.add("called")
			Sfx.play("call")
			seed_body.launch(nest.seat.global_position + Vector3.UP * 1.0, Vector3.UP * 6.0, 0.0)
			seed_body.hop_to(hero)
	else:
		_call = maxf(_call - delta * 0.7, 0.0)
	hud.hold = _call


func _he_has_it() -> void:
	hud.hold = 0.0
	hud.clear_hint()
	if stage != Stage.PLAY or step != Step.TRAP or _busy:
		return
	_hush()
	hit_stop(0.12)
	crow.robbed()
	Sfx.hurry(1.0 + 0.06 * crow.hits)
	crow.can_dive = true
	crow.patience = 7.0
	if crow.hits < Lenore.NEEDED:
		_crow(Story.CROW_BACK[crow.hits - 1])
		return
	_busy = true
	await get_tree().create_timer(0.5, false).timeout
	await _film(films.it_starts_to_rain)
	_busy = false
	stage = Stage.PLAY
	_reach(THE_STORM)
	_start_at(ON_TOP + Vector3(9.0, 0, 4.0), EAST, Step.CHOICE)
	_begin_storm()


func _trap(delta: float, at: Vector3) -> void:
	var now := 0
	if crow.is_stuck():
		now = 2
		_call_it(delta, at)
	elif seed_body.is_loose() or hero.has_seed:
		now = 2
	elif is_instance_valid(crow.bait):
		now = 1
		hud.hold = 0.0
		if crow.state in [Lenore.State.BROOD, Lenore.State.LOOK] and _tried > 1.0:
			_nudge("back", Story.Y_BACK, 4.0, 5.0)
	else:
		hud.hold = 0.0
		var sticky := puddle()
		if sticky == Vector3.INF:
			_nudge("puddle", Story.Y_PUDDLE, 6.0, 9.0)
		else:
			now = 1
			_point_at(sticky + Vector3.UP * 1.2, "")
			_nudge("bait", Story.Y_BAIT, 6.0, 7.0)
	hud.show_steps(PLAN, now)


# --- what she says --------------------------------------------------------------------------------------------------------------

func _crow(text: String, again := 5.0) -> void:
	if _talking:
		crow.voice(0.8)
	_remark(Story.CROW.capitalize(), text, crow, again)


func _crow_says(what: String) -> void:
	if stage != Stage.PLAY:
		return
	match what:
		"away": _crow(Story.CROW_AWAY[_lines % 2])
		"ooh": _crow(Story.CROW_OOH[mini(crow.hits, 2)])
		"waits": _crow(Story.CROW_WAITS, 9.0)
		"free": _crow(Story.CROW_FREE)
	_lines += 1


func _she_hits(who: Node3D, way: Vector3) -> void:
	if stage != Stage.PLAY:
		return
	eye.shake(0.6)
	if crow.state == Lenore.State.SNATCH:
		hero.has_seed = false
		hero.model.has_seed = false
		hero.model.set_mood(HeroModel.Mood.HURT, 1.2)
		hero.model.squash(0.4)
		hero.velocity = way * 7.0 + Vector3.UP * 6.0
		Sfx.play("hurt")
		Sfx.play("lose_seed", 0.7)
		seed_body.visible = true
		seed_body.steal(crow.rig.claws)
		hud.thief = crow
		crow.has_it_back.connect(func() -> void: hud.thief = nest, CONNECT_ONE_SHOT)
		return
	if ride and who == ride.cat:
		Sfx.play_at("cat_hurt", ride.cat.global_position, 0.9)
		ride.spook(way, 0.9)
		hero._safe = 0.0
		hero._change_freshness(-7.0, -way)
		hero.model.flash()
		_crow(Story.CROW_DIVE)
		return
	var gust := crow.state == Lenore.State.GUST
	if hero.take_hit(-way, 4.0 if gust else 7.0, 13.0 if gust else 11.0):
		_crow(Story.CROW_DIVE)


# --- it breaks ----------------------------------------------------------------------------------------------------------------------

## Whoever wants to go can go now.
func _begin_storm() -> void:
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.panic = false
	seed_body.hold()
	hud.thief = null
	hud.boss_awake = false
	hud.show_steps([], -1)
	hud.hold = 0.0
	crow.bait = null
	crow.stage = 3
	crow.global_position = crow.home
	crow.go(Lenore.State.SHELTER)
	garden.clouds = 1.0
	garden.rain = 0.8
	garden.wind = 1.0
	nest.tilt = 0.55
	for i in 4:
		nest.sag(i, 0.55 if i in [0, 3] else 0.25)
	_crack = 0
	for s in _spots:
		if is_instance_valid(s):
			s.queue_free()
	_spots.clear()
	for c: Array in CRACKS:
		var s := GlueSpot.put(self, c[0], Vector3(-1, 0.25, 0), CRACK_NEEDS, 1.4)
		s.blob_size = 0.62
		s.open = false
		s.filled.connect(_one_holds)
		_spots.append(s)
	glue.spots = _spots
	glue.life = 14.0
	Sfx.tune("music_rain")
	Sfx.hurry(1.0)


func _this_far() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.this_is_how_far_he_got, false)
	_busy = false
	stage = Stage.PLAY
	_take_over(EAST, -0.2)
	_go(Step.GIVE)


## The driest place in the whole garden is under a crow.
func _watch_the_throw() -> void:
	if hero.has_seed:
		_seed_wait = 0.0
		return
	var at := seed_body.global_position
	_seed_wait += get_process_delta_time()
	if seed_body.is_loose() and at.distance_to(Garden.NEST + Vector3.UP * 1.8) < 4.4:
		seed_body.steal(nest.seat)
		Sfx.play_at("catch", at, 0.8, 0.8)
		_go(Step.HOLD)
		_hush()
		_crow(Story.CROW_GIVE)
		var t := 0.0
		while t < 5.0 and (t < 1.2 or _talking):  # first she has to understand what has just happened
			await _frame()
			t += 0.0 if get_tree().paused else get_process_delta_time()
		if step == Step.HOLD:
			_break_next()
	elif at.y < Garden.TOP - 3.0 or _seed_wait > 4.0:
		hero._catch_seed()


## One after the other. The last one is one too many.
func _break_next() -> void:
	if _crack >= CRACKS.size():
		return
	var which: int = CRACKS[_crack][1]
	Sfx.play_at("crack", Garden.NEST, 1.2, 0.9)
	Sfx.play_at("wood", Garden.NEST, 1.0, 0.7)
	eye.shake(0.4)
	nest.shaking = 0.7
	nest.sag(which, 0.95)
	Debris.puff(CRACKS[_crack][0], Color("74583c"), 14, 0.13, 4.0)
	if _crack == 0:
		glue.least = 0.6
		glue.cost = 0.0  # from now on only what is needed counts. Three times it is enough, and then a little bit is missing
		_piece = maxf(hero.freshness - 1.0, 8.0) / ENOUGH
		_given = 0
	await get_tree().create_timer(0.35, false).timeout
	if step == Step.HOLD:
		_spots[_crack].open = true
		_tried = 0.0
		if _crack == 0:
			hud.hint(Story.Y_MEND, 7.0, true)


func _one_holds(spot: GlueSpot) -> void:
	spot.settle(Garden.NEST + Vector3.UP * 1.4)
	Stats.add("mended")
	Sfx.play_at("creak", spot.global_position, 0.7, 1.3)
	Sfx.play("ding", 0.5, 1.0 + 0.1 * _crack)
	nest.sag(CRACKS[_crack][1], 0.0)
	_crack += 1
	nest.tilt = 0.55 * (1.0 - float(_crack) / CRACKS.size())
	if _crack in [1, 2]:
		nest.sag(0 if _crack == 1 else 3, 0.0)
	if _crack >= CRACKS.size():  # somebody has been very careful with himself
		_that_was_everything()
		return
	_crow(Story.CROW_HOLD[_crack - 1], 2.0)
	await get_tree().create_timer(1.1, false).timeout
	if step == Step.HOLD:
		_break_next()


## Every bit of it is a bit of him.
func _pay_for_it(delta: float) -> void:
	var now := mini(_crack * CRACK_NEEDS + (_spots[_crack].got if _crack < _spots.size() else 0), ENOUGH)
	if now > _given:
		if not overripe:
			hero._change_freshness(-_piece * (now - _given), Vector3.ZERO)
			hero.model.set_mood(HeroModel.Mood.EFFORT, 0.5)
		_given = now
	if overripe or _given < ENOUGH:
		return
	# He presses and presses.
	glue.on = false
	_wait_dry += delta if not Input.is_action_pressed("use") else delta * 2.5
	if Input.is_action_pressed("use") and fmod(_wait_dry, 0.7) < delta * 2.5:
		hero.model.squash(0.16)
		hero.model.set_mood(HeroModel.Mood.EFFORT, 0.6)
		Sfx.play_at("squish", hero.model.belly_position(), 0.4, 1.9)
	if _wait_dry > 2.4:
		_that_was_everything()


func _that_was_everything() -> void:
	if _busy:
		return
	_busy = true
	_go(Step.EMPTY)
	hud.clear_hint()
	for s in _spots:
		s.open = false
	if _crack < _spots.size():
		_spots[_crack].settle(Garden.NEST + Vector3.UP * 1.4)
	for b in glue.blobs.duplicate():  # what went past it
		b.crumble()
	await _film(films.ants_never_forget, false)
	for i in 4:
		nest.sag(i, 0.0)
	nest.tilt = 0.0
	Sfx.music(true)
	await films.nobody_said_anything()
	if not _skip:
		await _listen()
	await films.a_nicer_way_down()
	films.finish()
	found_sticker("feather")
	_busy = false
	stage = Stage.LEAVING
	hud.fighting = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hero.controllable = false
	Save.reached(7)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()


## She looks the other way. The game waits.
func _listen() -> void:
	step = Step.LISTEN
	hud.cinema(false)
	hud.fighting = false
	var t := 0.0
	_call = 0.0
	while _call < 1.0:
		await _frame()
		if get_tree().paused:
			continue
		var delta := get_process_delta_time()
		t += delta
		if t > 0.8:
			hud.hint(Story.Y_TAKE, 1.0, true)
		_call = clampf(_call + (delta / 1.1 if Input.is_action_pressed("call") else -delta), 0.0, 1.0)
		hud.hold = _call
	hud.hold = 0.0
	hud.clear_hint()
	start_film()
	Sfx.play("call")
	await films.he_takes_it()


## Crickets, until it rains.
func _hear_the_night() -> void:
	_crickets.volume_db = linear_to_db(clampf(0.34 * (1.0 - 1.2 * garden.clouds), 0.0001, 1.0))
	_patter.global_position = eye.camera.global_position + Vector3.UP * 4.0
	_patter.volume_db = linear_to_db(clampf(0.34 * garden.rain, 0.0001, 1.0))


func _weather(delta: float) -> void:
	_thunder -= delta
	if _thunder < 0.0:
		_thunder = randf_range(6.0, 12.0)
		garden.lightning(randf_range(0.6, 1.0))
		await get_tree().create_timer(randf_range(0.5, 1.6), false).timeout
		Sfx.play("thunder", randf_range(0.5, 0.9), randf_range(0.85, 1.1))
	_next_drop -= delta
	if _next_drop < 0.0 and stage == Stage.PLAY:
		_next_drop = randf_range(0.7, 1.5)
		var at := hero.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		at.x = clampf(at.x, Garden.DECK.position.x, Garden.DECK.end.x)
		at.z = clampf(at.z, Garden.DECK.position.y, Garden.DECK.end.y)
		var mi := _drop_of_dew(Vector3(at.x, 74.0, at.z))
		mi.scale = Vector3(1.5, 2.4, 1.5)
		_drops.append({"node": mi, "fast": 0.0})


## At his size every drop is a bucket.
func _fall_of_drops(delta: float) -> void:
	for d: Dictionary in _drops.duplicate():
		var mi: Node3D = d.node
		d.fast = minf(float(d.fast) + 60.0 * delta, 46.0)
		mi.global_position.y -= float(d.fast) * delta
		if mi.global_position.y > Garden.TOP + 2.3:
			continue
		var at := mi.global_position
		Debris.puff(at, Color("bcdcec"), 9, 0.12, 4.0, Vector3.UP * 4.0)
		Sfx.play_at("drip", at, 0.7, 0.7)
		var away := hero.global_position - at
		away.y = 0.0
		if away.length() < 1.3 and stage == Stage.PLAY:
			hero.shove(away.normalized() * 5.0)
			hero.model.squash(0.25)
		_drops.erase(d)
		mi.queue_free()


# --- losing is a place ---------------------------------------------------------------------------------------------------------

func _lose() -> void:
	if stage != Stage.PLAY or overripe or step >= Step.CHOICE:
		if step >= Step.CHOICE and stage == Stage.PLAY:  # not now
			hero.revive(3.0)
			hero.controllable = true
			return
		super()
		return
	visits += 1
	hero.controllable = false
	hud.fighting = false
	hud.boss_awake = false
	stage = Stage.OPENING
	_hush()
	hud.clear_hint()
	hud.show_steps([], -1)
	hud.exit_point = Vector3.INF
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	Playtest.write("rain gutter")
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	await hud.fade(true, 0.4)
	crow.process_mode = Node.PROCESS_MODE_DISABLED
	if ride:
		_off_the_cat()
	hero.best_freshness = maxf(hero.best_freshness - OLDER, 26.0)
	hero.revive(minf(30.0, hero.best_freshness))
	hero.model.panic = false
	hero.model.visible = true
	glue.on = false
	if crow.bait:
		crow.bait.queue_free()
		crow.bait = null
	gutter.enter(hero)
	stage = Stage.PLAY
	hud.thief = null
	_take_over(EAST, -0.12)
	hud.fighting = true
	hud.task = Story.TASK_GUTTER
	Sfx.tune("music_sneak")
	hud.fade(false, 0.8)
	await get_tree().create_timer(0.8, false).timeout
	if gutter.active:
		_chat(Story.GLORIA, Story.GLORIA_SAYS[mini(visits - 1, Story.GLORIA_SAYS.size() - 1)], gutter.gloria)


## Down the pipe, and out into the grass.
func _out_again() -> void:
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	hud.exit_point = Vector3.INF
	Sfx.play("slide", 0.8)
	await hud.fade(true, 0.35)
	crow.process_mode = Node.PROCESS_MODE_PAUSABLE
	stage = Stage.PLAY
	hud.fighting = true
	hero._safe = 2.0
	match step:
		Step.SHINY:
			_mount(_last_dry, -PI * 0.75)
			_go(Step.SHINY)
			if is_instance_valid(_shiny):
				_shiny.who = ride.cat
		Step.HUNT:
			var before := crow.hits
			_mount(HUNT_AT, 0.4)
			_begin_hunt()
			crow.hits = before
			crow.energy = crow.energy_max * (1.0 - float(before) / Lenore.NEEDED)
		Step.TRAP:
			_start_at(ON_TOP, EAST - 0.4, Step.TRAP)
			_use_glue()
			_begin_trap(crow.hits)
		_:
			_start_at(_safe_at, EAST, step)
			_use_glue()
			hud.thief = nest
			Sfx.tune("music_garden")
	hud.fade(false, 0.5)


# --- somebody in a hurry, and somebody made of concrete ------------------------------------------------------------------------------

func snail_to(which: int) -> void:
	if which <= _snail_at:
		return
	_snail_at = which
	snail.hurry_to(SNAILS[which][0], SNAILS[which][1])


func _meet_the_snail(delta: float, at: Vector3) -> void:
	snail.talking = _talking and _speaking == snail
	var gap := snail.global_position.distance_to(at)
	if gap < (9.0 if ride else 6.0) and _told_snail < _snail_at and not _talking and snail.global_position.distance_to(SNAILS[_snail_at][0]) < 6.0:
		_told_snail = _snail_at
		_remark(Story.SNAIL, Story.SNAIL_SAYS[_snail_at], snail, 3.0)
	# Whoever is not in a hurry at all gets a sticker for it.
	if gap < 4.4 and hero.velocity.length() < 0.4 and ride == null:
		_slow_for += delta
		if _slow_for > 6.0:
			_slow_for = -999.0
			found_sticker("slow")
	else:
		_slow_for = maxf(_slow_for - delta, 0.0) if _slow_for > -1.0 else _slow_for


## He has never moved. He is just not always where he was.
func _watch_the_gnome(delta: float) -> void:
	var body := garden.body("Gnome")
	if body == null:
		return
	_gnome_wait -= delta
	if _gnome_wait > 0.0:
		return
	_gnome_wait = 1.0
	var next := mini(_gnome + 1, GNOMES.size() - 1)
	if next == _gnome or next > {Step.SHINY: 1, Step.HUNT: 2, Step.CLIMB: 3, Step.KITE: 3, Step.EATEN: 3, Step.HIGHER: 4, Step.TRAP: 4}.get(step, 0):
		return
	var to: Vector3 = GNOMES[next][0]
	var cam := eye.camera
	for p: Vector3 in [body.global_position + Vector3.UP * 3.0, to + Vector3.UP * 3.0]:
		if cam.is_position_in_frustum(p) or p.distance_to(cam.global_position) < 16.0:
			return
	_gnome = next
	_gnome_wait = 18.0
	body.global_transform = Transform3D(Basis(Vector3.UP, GNOMES[next][1]), to)


# --- one step after the other -----------------------------------------------------------------------------------------------------------

func _go(next: Step) -> void:
	step = next
	_tried = 0.0
	hud.exit_point = Vector3.INF
	hud.bag = []
	hud.seed_matters = step == Step.HUNT
	match step:
		Step.LOOK: hud.task = Story.TASK_LOOK
		Step.BRIDGE:
			hud.task = Story.TASK_BRIDGE
			ants.crumbs = 3
			ants.stop_at = 40.0
			ants.march(ROAD, [], 40.0)
			ants.stop_at = ants.length()
			ants.head = ants.length()
		Step.MEND:
			hud.task = Story.TASK_BRIDGE
			bridge.open = true
		Step.ANTS: hud.task = ""
		Step.SHINY: hud.task = Story.TASK_SHINY
		Step.HUNT: hud.task = Story.TASK_HUNT
		Step.CLIMB, Step.HIGHER: hud.task = Story.TASK_CLIMB
		Step.KITE:
			hud.task = Story.TASK_KITE
			kite_spot.open = true
		Step.EATEN: hud.task = ""
		Step.TRAP: hud.task = Story.TASK_TRAP
		Step.CHOICE, Step.EMPTY, Step.LISTEN: hud.task = ""
		Step.GIVE, Step.HOLD: hud.task = Story.TASK_NEST


func _point_at(at: Vector3, label: String) -> void:
	hud.exit_point = at
	hud.exit_label = label


## A hint that comes back when he is still stuck after a while.
func _nudge(key: String, text: String, seconds := 5.0, again := 14.0) -> void:
	if int(_told.get(key, 0)) == 0 or (_tried > again and not hud._hint_time > 0.0):
		_told[key] = int(_told.get(key, 0)) + 1
		_tried = 0.0
		hud.hint(text, seconds)


func _film(what: Callable, black := true) -> void:
	stage = Stage.OPENING
	_hush()
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hud.fighting = false
	hud.boss_awake = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.show_steps([], -1)
	hud.hold = 0.0
	_focus(0.0)
	await what.call()
	if black:
		await hud.fade(true, 0.2)
		films.finish()
		hud.fade(false, 0.3)
	else:
		films.finish()
	hud.fighting = true


func _follow_steps(delta: float) -> void:
	_tried += delta
	var at := hero.global_position
	hud.exit_point = Vector3.INF
	hud.bag = ["garden/shiny_coin", bag] if step in [Step.SHINY, Step.HUNT] else (["garden/shiny_coin", bag, true] if step == Step.TRAP else [])
	match step:
		Step.LOOK:
			_point_at(Vector3(0.6, 14.0, 18.0), Story.MARK_LIGHT)
			_nudge("look", Story.Y_LOOK, 6.0, 12.0)
			if at.x < 4.2 and at.y > 9.4 and absf(at.z - 18.0) < 13.0 or _tried > 40.0:
				_look_inside()
		Step.BRIDGE:
			_point_at(BRIDGE + Vector3.UP * 1.6, Story.MARK_BRIDGE)
			if Vector2(at.x - BRIDGE.x, at.z - BRIDGE.z).length() < 9.0 and hero.is_on_floor():
				_at_the_bridge()
		Step.MEND:
			_point_at(bridge.global_position + Vector3.UP * 0.8, Story.MARK_BRIDGE)
			hud.hold = bridge.share()
			_nudge("glue", Story.Y_GLUE, 7.0, 7.0)
		Step.ANTS:
			hud.hold = 0.0
		Step.SHINY:
			_watch_the_pond()
			_through_the_salad(delta)
			if is_instance_valid(_shiny):
				_point_at(_shiny.global_position + Vector3.UP * 1.4, Story.MARK_SHINY)
			if _next_shiny == 0:
				_nudge("ride", Story.Y_RIDE, 8.0, 12.0)
			elif SHINIES[mini(_next_shiny, SHINIES.size() - 1)].y > 5.0 or _next_shiny == 2:
				_nudge("flick" if _next_shiny < 3 else "flick2", Story.Y_FLICK, 8.0, 12.0)
			elif _next_shiny == WATER_FROM and sprinkler.power > 0.3:
				_nudge("water", Story.Y_WATER, 4.0, 30.0)
		Step.HUNT:
			_watch_the_pond()
			_through_the_salad(delta)
			if crow.state in [Lenore.State.AIM, Lenore.State.DIVE]:
				hud.hint(Story.Y_DIVE, 1.0, true)
			else:
				_nudge("hunt", Story.Y_HUNT, 7.0, 16.0)
			if crow.state == Lenore.State.SIT and _tried > 6.0:
				_crow(Story.CROW_SIT[1 + _lines % 3], 11.0)
				_lines += 1
		Step.CLIMB:
			_watch_his_step(at)
			_point_at(Vector3(98.0, (12.8 if at.y < 9.0 else (17.6 if at.y < 19.0 else 27.6)), 48.2), "" if at.y > 9.0 and at.y < 19.0 else Story.MARK_NEST)
			if at.y > 8.0 and at.y < 18.0:
				_nudge("step", Story.Y_STEP, 7.0, 9.0)
				if glue.blobs.size() > 1:
					_tell("soon", Story.Y_SOON, 4.0)
			if _is_up_there(at):
				_up_there()
			elif at.y > LIMB and hero.is_on_floor():
				_go(Step.KITE)
		Step.KITE:
			_watch_his_step(at)
			_point_at(kite_spot.global_position + Vector3.LEFT * 0.6, Story.MARK_KITE)
			hud.hold = kite_spot.share()
			_nudge("kite", Story.Y_KITE, 7.0, 9.0)
			if _is_up_there(at):  # there is more than one way up a tree
				_up_there()
		Step.EATEN:
			hud.hold = 0.0
			_watch_his_step(at)
		Step.HIGHER:
			_watch_his_step(at)
			_point_at(Vector3(98.6, 39.0, Garden.LAST_STEP.y) if at.y < 37.0 else Vector3(98.0, 45.4, 55.0), "" if at.y < 37.0 else Story.MARK_NEST)
			if at.y > 31.0:
				_nudge("step2", Story.Y_STEP, 7.0, 9.0)
			if _is_up_there(at):
				_up_there()
		Step.TRAP:
			_watch_his_step(at)
			_trap(delta, at)
		Step.CHOICE:
			_watch_his_step(at)
			_point_at(HATCH + Vector3.UP * 0.6, Story.MARK_HATCH)
			if at.distance_to(HATCH) < 4.2 or _tried > 14.0:
				_this_far()
			elif at.distance_to(Garden.NEST) < 9.0:
				_go(Step.GIVE)
		Step.GIVE:
			_watch_his_step(at)
			_point_at(nest.seat.global_position + Vector3.UP * 1.6, Story.MARK_NEST)
			_nudge("give", Story.Y_GIVE, 8.0, 9.0)
			_watch_the_throw()
		Step.HOLD:
			_watch_his_step(at)
			_pay_for_it(delta)
			if step != Step.HOLD or _busy:
				return
			if _crack < _spots.size() and _spots[_crack].open:
				_point_at(_spots[_crack].global_position, Story.MARK_CRACK)
				hud.hold = _spots[_crack].share()
				_nudge("mend", Story.Y_MEND, 6.0, 8.0)


## Damp air. It is the best thing that has happened to him since the lemon.
func _breathe(delta: float) -> void:
	if overripe or step >= Step.CHOICE or glue.idle < 0.9:
		return
	if hero.freshness < hero.best_freshness:
		hero._change_freshness(DAMP * delta, Vector3.ZERO)


func _drink_dew(at: Vector3) -> void:
	for d in _dew.duplicate():
		d.scale = Vector3.ONE * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.004))
		if d.global_position.distance_to(at + Vector3.UP * 0.6) < 1.5 and hero.freshness < hero.best_freshness - 1.0:
			_dew.erase(d)
			d.queue_free()
			Sfx.play("gulp", 0.6, 1.4)
			Debris.puff(d.global_position, Color("bcdcec"), 14, 0.08, 3.0, Vector3.UP * 2.0)
			hero._change_freshness(14.0, Vector3.ZERO)
			hero.model.squash(-0.2)


func _physics_process(_delta: float) -> void:
	if stage == Stage.PLAY and step == Step.HUNT and ride and is_instance_valid(ride.cat) and not get_tree().paused:
		_watch_the_paws()


func _process(delta: float) -> void:
	super(delta)
	if get_tree().paused:
		return
	var at := hero.global_position
	if ride and is_instance_valid(ride.cat):
		garden.pusher = ride.cat.global_position
	_the_cat_waits(delta)
	_hear_the_night()
	if garden.rain > 0.3:
		_weather(delta)
		_fall_of_drops(delta)
	if stage != Stage.PLAY:
		return
	_meet_the_snail(delta, at)
	if gutter.active:
		_point_at(Gutter.PIPE + Vector3.UP * 1.4, Story.MARK_PIPE)
		return
	_breathe(delta)
	_drink_dew(at)
	_watch_the_gnome(delta)
	_follow_steps(delta)
	if ride == null and garden.in_pond(at) and at.y < -0.2 and not _busy:
		garden.splash(at)
		hero.place(garden.safe_place(at + Vector3(0, 0, -22)), hero._facing)


func _say(text: String, who := "") -> void:
	super(text, who)
	if crow and who == Story.CROW.capitalize():
		crow.rig.talking = clampf(_line_left - 1.0, 0.6, 3.0)
		crow.voice(0.9, 1.1)


var _goodbye := false

func _after_the_end() -> void:
	if _goodbye:
		super()
		return
	_goodbye = true
	receipt.queue_free()
	receipt = null
	hud.card([Story.CONTINUED, tr(Story.CHAPTER_LINE) % [7, tr(Story.CHAPTERS[6].name)], "", tr(Story.ANY_KEY)], 0.0, true)
