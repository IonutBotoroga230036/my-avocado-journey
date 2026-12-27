class_name KitchenChapter
extends Game
## Chapter 2. A dark kitchen, a locked cat flap, and a cat that sleeps on the key.
##
## First he sneaks: along the counters to the curtain, let the sun in, then across the floor
## to the cat, which has moved into the light. When he takes its tag he drops his seed, on its
## nose. Is he too loud on the way, that happens a bit sooner. Either way there is a fight.
## When it sleeps again he takes the tag, leaves his bow, and walks out.

## Checkpoints. Restarting begins at the last one.
enum { FROM_THE_TOP, IN_THE_SUN, FIGHT }

const TAG_TIME := 2.4  ## how long it takes to undo the tag
const NAP := 26.0  ## energy the cat gets back while he is away
const OLDER := 6.0  ## every visit under the sideboard takes this much off his best freshness

@onready var cat: Cat = $Cat
@onready var kitchen: Kitchen = $Level

var films: KitchenFilms
var sneak: Sneak
var sneaking := false
var has_tag := false
var sunny := false  ## the curtain is open
var stash: Stash
var visits := 0

var _knows_string := false  ## it fell for the string at least once
var _teaching := false
var _string_spot := Vector3.ZERO  ## a good place for a bit of string
var _ring: MeshInstance3D  ## and a ring on the floor around it
var _mercy := 12.0
var _busy := false  ## a film is on its way
var _taking := 0.0
var _half_way := false
var _drip := 0.0
var _tick := 0.0
var _burnt := 0.0
var _toast := false
var _birds: AudioStreamPlayer3D
var _glow: OmniLight3D


func _setup() -> void:
	number = 2
	films = KitchenFilms.new()
	films.game = self
	add_child(films)
	sneak = Sneak.new()
	sneak.hero = hero
	sneak.cat = cat
	sneak.kitchen = kitchen
	add_child(sneak)
	sneak.woke.connect(_too_loud)
	sneak.peeked.connect(func() -> void:
		_tell("eye", Story.S_EYE, 3.0)
		if int(_told.get("eye", 0)) > 0 and sneak.peeks > 1:
			_tell("eye again", Story.S_EYE, 1.6, 2))
	sneak.almost.connect(func() -> void: hud.hint(Story.S_ALMOST, 4.0, true))
	sneak.hummed.connect(func(on: bool) -> void:
		if on:
			_tell("hum", Story.S_HUM, 5.0))
	cat.kitchen = kitchen
	cat.hero = hero
	cat.seed_body = seed_body
	hud.cat = cat
	hud.sneak = sneak
	hero.model.has_bow = true
	hero.push_limit = 14.0  # he can move a full milk carton, but not a chair
	_glow = OmniLight3D.new()  # so he does not get lost in the dark
	_glow.light_color = Color(1.0, 0.86, 0.6)
	_glow.omni_range = 5.0
	_glow.light_energy = 0.0
	_glow.light_volumetric_fog_energy = 0.0
	_glow.position = Vector3(0, 1.9, 0)
	hero.add_child(_glow)
	for n in ["GlassA", "GlassB", "GlassC"]:
		var glass := kitchen.body(n)
		if glass:
			glass.arm()  # whoever pushes one off the counter will hear it
	hero.seed_lost.connect(func() -> void: _tell("lost", Story.LOST, 5.0, 2))
	hero.slammed.connect(func() -> void: cat.hit_by_slam(hero.global_position))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 45.0:
			_tell("fresh", Story.FRESH, 6.0))
	cat.fell_asleep.connect(_win)
	cat.pounce_coming.connect(func() -> void: _tell("bait", Story.BAIT, 3.4, 3))
	cat.got_dizzy.connect(func() -> void: _tell("dizzy", Story.DIZZY_BOW if hero.tool == Avocado.Tool.BOW else Story.DIZZY, 4.0, 3))
	cat.got_tired.connect(func() -> void: _tell("tired", Story.TIRED, 3.0, 2))
	cat.stole_seed.connect(func() -> void: _tell("stolen", Story.STOLEN, 5.0, 3))
	cat.dropped_seed.connect(func() -> void: _tell("dropped", Story.DROPPED, 2.5, 3))
	cat.perched.connect(func() -> void:
		if not _knows_string and not overripe and not _told.has("string lesson"):
			_told["string lesson"] = 1
			_string_lesson.call_deferred())
	cat.saw_string.connect(func() -> void: _tell("string", Story.STRING_BAIT, 2.5, 4))
	cat.fell_for_it.connect(func() -> void:
		_knows_string = true
		_tell("fell", Story.FELL_FOR_IT, 3.0, 2))
	cat.phase_changed.connect(func(p: int) -> void:
		hud.hint(Story.PHASE_2 if p == 2 else Story.PHASE_3, 3.0)
		Sfx.hurry(1.04 if p == 2 else 1.09))
	Save.reached(2, checkpoint)
	hide_sticker("high", Vector3(-9.0, 19.3, -30.3))
	hide_sticker("cat", Vector3(-36.5, 17.8, -10.2))


func _open() -> void:
	stage = Stage.OPENING
	Sfx.tune("music_sneak")
	await films.opening()
	await hud.fade(true, 0.18)
	films.finish()
	_again()
	hud.fade(false, 0.35)


## Straight into it: at the last checkpoint.
func _again() -> void:
	hud.card([], 0.0)
	match checkpoint:
		FIGHT: _fight()
		IN_THE_SUN: _sneak(true)
		_: _sneak(false)


func _reach(which: int) -> void:
	checkpoint = which
	Save.reached(2, which)


# --- act one: quiet ---------------------------------------------------------------------

## In its own bed, on top of the tag.
func sleep_in_bed() -> void:
	kitchen.close_curtains()
	_put_cat(BED_AT, -0.95)
	cat.rig.curl = 1.0
	cat.rig.sprawl = 0.0


const BED_AT := Kitchen.BED


func _put_cat(at: Vector3, yaw: float) -> void:
	cat.state = Cat.State.WAIT
	cat.global_position = at
	cat.rotation.y = yaw
	cat.rig.eyes_open = 0.0
	cat.rig.tail_lift = 0.0
	cat.rig.height = 0.95
	cat.rig.head_drop = 0.0
	cat.rig.jaw = 0.0
	cat.rig.look_at_point = Vector3.INF
	cat.reset_physics_interpolation()


func _settle_cat() -> void:
	for i in 40:
		cat.rig.step(0.05)


func _sneak(sun: bool) -> void:
	stage = Stage.PLAY
	sneaking = true
	sunny = sun
	_busy = false
	hero.model.has_bow = true
	hero.can.slam = false
	hero.can.tiptoe = true
	hero.browning = 0.05  # it is a cool morning
	if sun:
		_put_cat(Kitchen.SUNSPOT, 0.0)
		cat.rig.curl = 0.0
		cat.rig.sprawl = 1.0
		hero.place(Kitchen.CORD_FLOOR, PI * 0.5)
		_take_over(PI * 0.5, -0.16)
		hud.task = Story.TASK_TAG
		morning()
	else:
		sleep_in_bed()
		hero.place(Kitchen.DOORSTEP, PI)
		_take_over(PI * 0.94, -0.34)
		hud.task = Story.TASK_CURTAIN
		_glow.light_energy = 0.55
	_settle_cat()
	hud.boss_awake = false
	hud.fighting = true
	hud.reset_bars()
	sneak.start()
	Sfx.tune("music_sneak")
	hud.hint(Story.S_NOISE if not sun else Story.S_TIPTOE, 6.0)


## Birds, and no more need for a lamp.
func morning() -> void:
	sunny = true
	create_tween().tween_property(_glow, "light_energy", 0.0, 1.0)
	if _birds == null:
		_birds = Sfx.ambience("birds", kitchen, Vector3(46, 16, 2), 0.7, 16.0)


func _sneak_along(delta: float) -> void:
	var at := hero.global_position
	_little_noises(delta)
	if not hero.tiptoe and not sneak.humming:
		if played > 9.0 or sneak.noise > 0.36:
			_tell("tiptoe", Story.S_TIPTOE, 5.0)
		if sneak.noise > 0.58 and played > 14.0:
			_tell("tiptoe again", Story.S_TIPTOE, 3.0, 3)
	if at.y < 11.4 and at.y > 9.0 and at.x < -15.0 and not sunny:
		_tell("soft", Story.S_SOFT, 5.0)
	if not sunny:
		var to_cord := kitchen.cord.global_position - (at + Vector3.UP * 1.7)
		if Vector2(to_cord.x, to_cord.z).length() < 6.0 and at.y > 5.0:
			_tell("cord", Story.S_CORD, 4.0, 2)
		if absf(to_cord.y) < 1.2 and Vector2(to_cord.x, to_cord.z).length() < 1.25:
			_pull_cord()
			return
		if at.distance_to(cat.global_position) < 8.0:
			_tell("bed", Story.S_BED, 4.0)
		hud.exit_point = kitchen.cord.global_position + Vector3.UP * 1.4
		hud.exit_label = Story.MARK_CURTAIN
		return
	var tag := cat.rig.tag.global_position
	var gap := Vector2(at.x - tag.x, at.z - tag.z).length()
	hud.exit_point = tag + Vector3.UP * 0.6
	hud.exit_label = Story.MARK_TAG
	if gap < 4.5:
		_tell("tag", Story.S_TAG if hero.has_seed else Story.S_SEED_FIRST, 5.0, 2)
	_take_tag(delta, gap)


## Undoing a tag takes a while, and somewhere in the middle it always moves.
func _take_tag(delta: float, gap: float) -> void:
	var at_it := gap < 2.5 and hero.has_seed and hero.is_on_floor() and Input.is_action_pressed("call")
	if at_it:
		if sneak.state == Sneak.State.PEEKING:
			sneak.disturb(delta * 0.9, hero.global_position)  # hands off!
		else:
			var before := _taking
			_taking = minf(_taking + delta / TAG_TIME, 1.0)
			if int(before * 6.0) != int(_taking * 6.0):
				Sfx.play("heart", 0.5 + _taking * 0.5)
			if _taking > 0.55 and not _half_way:
				_half_way = true
				sneak._peek()
	else:
		_taking = maxf(_taking - delta * 0.5, 0.0)
	hud.hold = _taking
	if _taking >= 1.0:
		hud.hold = 0.0
		_got_tag()


func _pull_cord() -> void:
	if _busy:
		return
	_busy = true
	stage = Stage.OPENING
	hero.controllable = false
	hero.bow.let_go(false)
	sneak.stop()
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	await films.pull_cord()
	await hud.fade(true, 0.2)
	films.finish()
	kitchen.let_the_sun_in()
	_reach(IN_THE_SUN)
	_sneak(true)
	hud.fade(false, 0.3)


func _got_tag() -> void:
	if _busy:
		return
	_busy = true
	if sneak.peeks <= 1:  # once it opens an eye no matter what he does
		found_sticker("ninja")
	stage = Stage.OPENING
	hero.controllable = false
	sneak.stop()
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	Stats.add("sneaked")
	await films.got_the_tag()
	await _wake_up()


func _too_loud() -> void:
	if _busy or stage != Stage.PLAY:
		return
	_busy = true
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	await films.too_loud()
	await _wake_up()


func _wake_up() -> void:
	if not _skip:
		await films.cat_wakes()
	await hud.fade(true, 0.18)
	films.finish()
	hero.set_physics_process(true)
	kitchen.let_the_sun_in()
	_reach(FIGHT)
	_fight()
	hud.fade(false, 0.3)


## A kitchen is never completely silent.
func _little_noises(delta: float) -> void:
	_drip -= delta
	_tick -= delta
	_burnt -= delta
	if _drip < 0.0:
		_drip = 2.6
		Sfx.play_at("drip", Vector3(-9.7, 12.0, -28.4), 0.5)
	if _tick < 0.0:
		_tick = 1.0
		Sfx.play_at("tick", Vector3(10.0, 21.7, -31.0), 0.3)
	var at := hero.global_position
	if _burnt < 0.0 and hero.is_on_floor() and at.y > 10.5 and Vector2(at.x - Kitchen.HOT_PLATE.x, at.z - Kitchen.HOT_PLATE.z).length() < 1.5:
		_burnt = 0.7
		hero.velocity = Vector3(-hero.facing().x * 3.0, 9.0, -hero.facing().z * 3.0)
		hero.model.set_mood(HeroModel.Mood.HURT, 0.6)
		hero._change_freshness(-4.0, Vector3.DOWN)
		Sfx.play_at("splat", at, 0.7, 1.6)
		Debris.puff(at + Vector3.UP * 0.2, Color("f4efe6"), 8, 0.09, 2.0, Vector3.UP * 3)
	var toaster := kitchen.body("Toaster")
	if toaster and not _toast and toaster.near(at + Vector3.UP * 0.8, 0.95):
		_toast = true
		Sfx.play_at("clunk", toaster.global_position, 0.8, 1.2)
		for i in 2:
			var slice := kitchen.make("fine/toast", toaster.global_position + Vector3(0, 2.4, -0.3 + i * 0.6), 0.09, VoxelBody.Anchor.LOOSE, "paper")
			slice.linear_velocity = Vector3(randf_range(-2, 2), 13.0, 3.0 + i * 2.5)
			slice.angular_velocity = Vector3(6, 2, 3)


# --- act two: not quiet --------------------------------------------------------------------

func _fight() -> void:
	stage = Stage.PLAY
	sneaking = false
	sunny = true
	_busy = false
	kitchen.daylight = 1.0
	hero.can.slam = true
	hero.can.tiptoe = false
	hero.browning = 0.22
	hero.model.has_bow = true
	hero.place(Kitchen.START, PI * 1.17)
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = true
	cat.rig.tag.visible = not has_tag
	cat.global_position = Kitchen.CAT_START
	cat.rotation.y = -0.9
	cat.rig.curl = 0.0
	cat.rig.sprawl = 0.0
	cat.rig.wink = 0.0
	cat.rig.listen_to = Vector3.INF
	cat.rig.look_at_point = Vector3.INF
	cat.reset_physics_interpolation()
	cat.start_fight()
	_take_over(PI * 1.17)
	hud.task = ""
	hud.hold = 0.0
	hud.exit_point = Vector3.INF
	hud.fighting = true
	hud.boss_awake = true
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


# --- what the bow is for ------------------------------------------------------------------------

## The first time it sits up there everything stops, and he sees what no cat can resist.
func _string_lesson() -> void:
	if stage != Stage.PLAY or _busy:
		return
	_busy = true
	stage = Stage.OPENING
	hero.controllable = false
	hero.bow.let_go(false)
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hud.fighting = false
	hud.clear_hint()
	hud.toggle_help(false)
	await films.string_lesson()
	films.finish()
	hero.set_physics_process(true)
	hero._safe = 1.5
	hero.bow.left = hero.bow.toothpicks
	stage = Stage.PLAY
	_busy = false
	hud.fighting = true
	cat._go(Cat.State.PERCH)
	var to := cat.global_position - hero.global_position
	_take_over(atan2(-to.x, -to.z), 0.02)


## As long as it sits up there: what to do next, one step at a time, until it has worked once.
func _teach_string() -> void:
	if cat.state != Cat.State.PERCH or not hero.controllable:
		if _teaching:
			_teaching = false
			_ring.visible = false
			hud.exit_point = Vector3.INF
		return
	if _knows_string:
		_tell("perched", Story.PERCHED_SEED if hero.tool == Avocado.Tool.SEED else Story.PERCHED, 6.0, 2)
		return
	if not _teaching:
		_teaching = true
		var inward := -cat.global_position * Vector3(1, 0, 1)
		_string_spot = kitchen.nearest_walkable(cat.global_position * Vector3(1, 0, 1) + inward.normalized() * 8.0) + Vector3.UP * 0.2
		if _ring == null:
			_ring = _make_ring()
		_ring.global_position = Vector3(_string_spot.x, 0.07, _string_spot.z)
	_ring.visible = get_tree().get_nodes_in_group(StringEnd.GROUP).is_empty()
	_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.007))
	if not _ring.visible:
		hud.exit_point = Vector3.INF  # it is there: now wait for the show
		return
	var text := Story.PERCHED
	if hero.tool == Avocado.Tool.SEED:
		text = Story.PERCHED_SEED
	elif hero.bow.left < 1.0:
		text = Story.NO_TOOTHPICKS
	hud.exit_point = _string_spot
	hud.exit_label = Story.MARK_STRING
	if hud.is_hinting(text) and hud._hint_time > 0.4:
		return
	hud.hint(text, 6.0)


func _make_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.25
	torus.outer_radius = 1.55
	torus.rings = 40
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.92, 0.55)
	torus.material = mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ring)
	return ring


# --- losing is a place ------------------------------------------------------------------------

func _lose() -> void:
	if stage != Stage.PLAY or sneaking or overripe:
		super()
		return
	stage = Stage.OPENING
	visits += 1
	if visits == 1:
		hide_sticker("lost", Stash.AT + Vector3(-7.0, 0.9, -3.7))
	hero.controllable = false
	hud.fighting = false
	hud.boss_awake = false
	hud.clear_hint()
	hud.toggle_help(false)
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	await films.carried_off()
	films.finish()
	Playtest.write("caught by the cat")
	if stash == null:
		stash = Stash.new()
		add_child(stash)
		stash.left.connect(_out_again)
	_move_to(stash)
	cat.process_mode = Node.PROCESS_MODE_DISABLED
	kitchen.dim(true)
	hero.best_freshness = maxf(hero.best_freshness - OLDER, 60.0)
	hero.revive(34.0)
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.panic = false
	seed_body.hold()
	stash.enter(hero)
	if get_tree().get_nodes_in_group("limes").filter(func(l: Lime) -> bool: return l.global_position.z > 100.0).is_empty():
		Lime.put(self, hero, Stash.AT + Stash.LIME)
	hero.set_physics_process(true)
	hero.browning = 0.0
	stage = Stage.PLAY
	eye.distance = 4.4  # it is low in here
	eye.height = 1.5
	_take_over(-PI * 0.5, -0.10)
	hud.fighting = true
	hud.task = Story.TASK_STASH
	Sfx.tune("music_sneak")
	hud.fade(false, 0.8)
	_raisin_talks()


func _move_to(where: Level) -> void:
	level = where
	eye.level = where
	seed_body.level = where


func _raisin_talks() -> void:
	await get_tree().create_timer(0.7, false).timeout
	if stash != null and stash.active:
		_chat(Story.RAISIN, Story.RAISIN_SAYS[mini(visits - 1, Story.RAISIN_SAYS.size() - 1)])


## Back into the light. The cat had a nap in the meantime.
func _out_again() -> void:
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	hud.say("")
	await hud.fade(true, 0.35, Color(1.0, 0.95, 0.82))
	stash.visible = false
	_move_to(kitchen)
	kitchen.dim(false)
	cat.process_mode = Node.PROCESS_MODE_PAUSABLE
	cat.rest(NAP)
	hero.place(kitchen.nearest_walkable(Vector3(31.0, 0, 1.0)) + Vector3.UP * 0.05, PI * 0.5)
	stage = Stage.PLAY
	hero.browning = 0.22
	eye.distance = 7.0
	eye.height = 2.3
	_take_over(PI * 0.5)
	hero._safe = 2.0
	hud.task = ""
	hud.fighting = true
	hud.boss_awake = true
	Sfx.tune("music_cat")
	Sfx.hurry([1.0, 1.04, 1.09][cat.phase - 1])
	hud.fade(false, 0.5, Color(1.0, 0.95, 0.82))


func _process(delta: float) -> void:
	super(delta)
	if stash != null and stash.active:
		return
	if stage == Stage.PLAY and sneaking:
		_sneak_along(delta)
	elif stage == Stage.PLAY:
		_mercy -= delta
		if hero.freshness < 28.0 and _mercy <= 0.0:
			# Nearly brown and nothing in sight: a lime turns up nearby.
			_mercy = 24.0
			if get_tree().get_nodes_in_group("limes").is_empty():
				Lime.drop(self, hero, kitchen.nearest_walkable(hero.global_position + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8))) + Vector3.UP * 3.0)
		if not hero.has_seed and seed_body.is_loose() and seed_body.global_position.y > 4.4 and seed_body.since_thrown > 4.0:
			_tell("call", Story.CALL, 5.0, 2)
		_teach_string()
	elif stage == Stage.WON:
		if not has_tag and hud.task == Story.TASK_TAG:
			_back_to_the_cat(delta)
		var gap := Vector2(hero.global_position.x - kitchen.flap_place.x, hero.global_position.z - kitchen.flap_place.z).length()
		if gap < 2.6:
			if not has_tag:
				if not _told.has("need tag"):
					_told["need tag"] = 1
					hud.hint(Story.NEED_TAG, 3.0)
			elif hero.has_seed:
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
	hud.boss_awake = false
	hud.hint(Story.ASLEEP, 2.5)
	await get_tree().create_timer(2.6).timeout
	_taking = 0.0
	hud.task = Story.TASK_TAG


## It sleeps for real this time. First the tag, before anything else.
func _back_to_the_cat(delta: float) -> void:
	var tag := cat.rig.tag.global_position
	var at := hero.global_position
	var gap := Vector2(at.x - tag.x, at.z - tag.z).length()
	hud.exit_point = tag + Vector3.UP * 0.8
	hud.exit_label = Story.MARK_TAG
	if gap < 4.8:
		_tell("tag again", Story.S_TAG if hero.has_seed else Story.S_SEED_FIRST, 3.0, 3)
	var before := _taking
	var at_it := gap < 3.4 and hero.has_seed and hero.is_on_floor() and Input.is_action_pressed("call")
	_taking = clampf(_taking + delta / 1.1 if at_it else _taking - delta, 0.0, 1.0)
	if at_it and int(before * 4.0) != int(_taking * 4.0):
		Sfx.play("heart", 0.5 + _taking * 0.5)
	hud.hold = _taking
	if _taking >= 1.0:
		hud.hold = 0.0
		_say_goodbye()


func _say_goodbye() -> void:
	if _busy:
		return
	_busy = true
	stage = Stage.OPENING
	hero.controllable = false
	hero.bow.let_go(false)
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hud.fighting = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.toggle_help(false)
	await films.gift()
	await hud.fade(true, 0.25)
	films.finish()
	has_tag = true
	cat.state = Cat.State.SLEEP
	cat.rig.wink = 0.0
	cat.rig.swipe = -1.0
	cat.rig.tag.visible = false
	hero.equip(Avocado.Tool.SEED)
	hero.can.bow = false
	hero.model.has_bow = false
	hero.model.hanging = false
	if not overripe:
		Save.write("progress", "bow", false)
	var out := (kitchen.flap_place - hero.global_position) * Vector3(1, 0, 1)
	var spot := kitchen.nearest_walkable(hero.global_position + out.normalized() * 4.5)
	hero.set_physics_process(true)
	hero.place(Vector3(spot.x, 0.05, spot.z), atan2(-out.x, -out.z))
	stage = Stage.WON
	_busy = false
	hud.fighting = true
	_take_over(atan2(-out.x, -out.z))
	hud.fade(false, 0.35)
	_unlock()


func _unlock() -> void:
	kitchen.lock_flap(false)
	Sfx.play_at("beep", kitchen.flap_place + Vector3.UP * 6.0, 1.2)
	kitchen.open_flap()
	hud.task = Story.TASK_FLAP
	hud.exit_point = kitchen.flap_place + Vector3.UP * 3.4
	hud.exit_label = Story.MARK_OUT
	hud.hint(Story.LEAVE, 6.0)


func _leave() -> void:
	stage = Stage.LEAVING
	hero.controllable = false
	hud.fighting = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.toggle_help(false)
	start_film()
	hero.bow.let_go(false)
	hero.collision_mask = 0
	hero.set_physics_process(false)
	hero.velocity = Vector3.ZERO
	var door := kitchen.flap_place
	_camera(door + Vector3(-4.6, 3.0, -8.4), door + Vector3(0, 1.4, 0), 50.0)
	_glide(door + Vector3(-3.8, 2.4, -6.4), door + Vector3(0, 1.3, 0), 1.6, 48.0)
	hud.fade(false, 0.3)
	hero.place(Vector3(door.x - 0.6, 0.02, door.z - 5.0), PI)
	hero.model.hanging = false
	hero.model.rotation = Vector3(0, PI, 0)
	hero.model.move(3.0, true)
	var t := create_tween()
	t.tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z - 1.0), 1.1)
	await _wait(1.15)
	hero.model.move(0.0, true)
	hero.model.rotation.y = PI * 0.12  # one last look
	await _wait(0.9)
	hero.model.rotation.y = PI
	hero.model.move(3.0, true)
	create_tween().tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z + 1.8), 1.0)
	await _wait(0.5)
	await hud.fade(true, 1.2, Color(1.0, 0.97, 0.86))
	Save.reached(3)
	Sfx.purr(false)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()
	if overripe:
		_overripe_is_done()


func _after_the_end() -> void:
	if overripe:  # that run ends here, for now
		super()
	else:
		_next(3)
