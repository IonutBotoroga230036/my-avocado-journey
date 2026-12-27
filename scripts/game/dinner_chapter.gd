class_name DinnerChapter
extends Game
## Chapter 5. Thursday evening, on the kitchen counter, with a full moon in the window.
##
## The recipe says one avocado, and the two of them are one avocado. The window is open. In between
## there is a knife, a sink full of water, a stove, and a wedding present that has been waiting for
## this evening for eleven years.
##
## The pocket is back: ice for the water, chili for the fire, salt for BLENDA. Whatever is in his
## belly, the seed is in the arms of the other half. And at the end of the list there is one thing
## that nobody has put into the bowl yet.

## Checkpoints. Restarting begins at the last one.
enum { ON_THE_PLATE, AT_THE_SINK, AT_THE_STOVE, SPEED_ONE, SPEED_TWO, SPEED_THREE, MOONLIGHT }

## What he is doing right now.
enum Step { NOTHING, PLATE, KNIFE, RUN, ICE, TOMATO, SINK, CHILI, ROCKET, FIRE, LEMON, DOWN, SALT, BUTTON, FLY, TURBO, HARD, ALONE, AIM, FLIGHT }

const EAST := -PI * 0.5
const START := Vector3(-87.0, 0.72, 3.4)
const WINDOW_AT := Vector3(106.0, 28.4, 5.2)  ## the small one at the top. The big one below it is shut
const HAND_AT := Vector3(9.4, -1.5, 9.9)  ## Mom is fishing for tomatoes
const TOMATOES := 2
const GAP := Vector3(23.0, 1.5, 0.0)  ## the way out of the sink, as soon as one of the boards is gone
const THROUGH := -46.4  ## he made it past the knife
const ICES: Array[Vector3] = [Vector3(-23.6, 0.6, 4.4), Vector3(-23.0, 0.6, -5.6)]
const CHILIS: Array[Vector3] = [Vector3(24.8, 1.5, 7.6), Vector3(26.0, 1.5, 9.4)]
const TIN := Vector3(26.2, 8.36, -9.4)  ## the lid of the coffee. There is a lime on it
const HOT_ONES: Array[Vector3] = [Vector3(73.8, 1.5, 8.6), Vector3(75.4, 1.5, 10.2)]
const SALTS: Array[Vector3] = [Vector3(73.6, 0.8, -0.6), Vector3(80.4, 0.8, 10.8), Vector3(99.0, 0.8, -5.0)]
const LEMON_AT := Vector3(62.4, 13.0, 2.4)
const TOP := 13.0  ## of the bread bin
const ARENA := Vector3(73.4, 0.05, 3.4)
const BOWL := Vector3(78.0, 0.0, -7.4)
const TOASTER := Vector3(85.4, 0.0, 11.6)
const CARD_A := Vector3(-68.0, 0.0, -12.7)
const CARD_B := Vector3(86.4, 0.0, -12.7)
const LIMES: Array[Vector3] = [Vector3(-70.6, 1.2, 12.8), Vector3(-26.0, 1.2, -12.2), Vector3(26.2, 9.4, -9.4), Vector3(42.0, 1.2, -12.6)]
## Where the flames are, how wide, and whether they ever take a break.
const FLAMES := [[Vector3(34.5, 0, -7.4), 4.7, true], [Vector3(34.5, 0, 7.4), 4.7, true], [Vector3(34.5, 0, 0), 2.7, true], [Vector3(49.5, 0, -6.6), 4.7, false], [Vector3(49.5, 0, 6.6), 4.7, false]]
const TOO_HOT := 3.6  ## nobody gets closer to the first row without a chili
const SLOTS := ["counter/onion_half", "counter/tomato", "toys/chili", "lime_slice", "counter/salt_rock", "avocado_whole"]
const OLDER := 6.0
const LAST_FRESH := 90.0  ## what the lemon gives him

@onready var counter: Counter = $Level

var step := Step.NOTHING
var duo: Duo
var mom: Cook
var chopper: Chopper
var basin: Basin
var burners: Array[Burner] = []
var blenda: Blenda
var card: RecipeCard
var films: DinnerFilms
var toaster: Toaster
var storm: Storm
var lemon: Node3D
var bread: BreadBox
var visits := 0

var _tried := 0.0
var _ices: Array[PocketItem] = []
var _chilis: Array[PocketItem] = []
var _hot_ones: Array[PocketItem] = []
var _salts: Array[PocketItem] = []
var _busy := false
var _wet_times := 0
var _plugged := false
var _tomatoes := 0  ## so many has she got
var _handing := false  ## one is on its way
var _cold := 0
var _mercy := 12.0
var _lines := 0
var _will := 0.0  ## to throw the seed, 0..1
var _beat := 0.0
var _flying: Array[Dictionary] = []
var _next_thing := 0.0
var _tears := 0.0
var _on_top: HiddenSticker  ## of the onion, as long as there is one
var _watching_bowl := 0.0
var _still := 0
var _falling := false
var _said_chili := false
var _gone := false  ## the other half
var _spent := false  ## the fuse


func _setup() -> void:
	number = 5
	VoxelBody.most_loose = 120
	VoxelBody.lowest = -40.0
	eye.camera.far = 640.0
	hero.can.bow = false
	hero.model.has_bow = false
	duo = Duo.new()
	duo.give(hero)
	await Loading.breath()
	hud.pocket = duo
	hud.slots_aside = true
	hud.set_slots({SLOTS[0]: false, SLOTS[1]: false, SLOTS[2]: false, SLOTS[3]: false, SLOTS[4]: false, SLOTS[5]: false})
	mom = Cook.new()
	add_child(mom)
	mom.put(-44.0)
	await Loading.breath()
	chopper = Chopper.new()
	chopper.hero = hero
	chopper.other = duo.other
	chopper.counter = counter
	add_child(chopper)
	chopper.cried.connect(_she_cries)
	chopper.pushed_off.connect(_board_is_empty)
	basin = Basin.new()
	basin.hero = hero
	basin.counter = counter
	add_child(basin)
	basin.fell_in.connect(func(_at: Vector3) -> void: _wet())
	duo.other.water = basin.water_at
	duo.other.set_sail.connect(func(on: bool) -> void:
		if on:
			_remark(Story.other_name(), Story.O_SAILOR, duo.other, 40.0))
	await Loading.breath()
	basin.caught.connect(_mom_gets_one)
	basin.touched.connect(func() -> void:
		if _cold < Story.M_COLD.size():
			_remark(Story.MOM, Story.M_COLD[_cold], null, 4.0)
			_cold += 1)
	for i in FLAMES.size():
		var b := Burner.new()
		b.position = FLAMES[i][0]
		b.wide = FLAMES[i][1]
		b.always = FLAMES[i][2]
		b.hero = hero
		b.offset = [0.0, 2.1, 1.0, 1.7, 3.6][i]
		b.fireproof = func() -> bool: return duo.inside is PocketChili
		b.lifted.connect(_refuel)
		add_child(b)
		burners.append(b)
	for at in ICES:
		_ices.append(_put(PocketIce.new(), at))
	for at in CHILIS:
		_chilis.append(_put(PocketChili.new(), at))
	for at in HOT_ONES:
		_hot_ones.append(_put(PocketChili.new(), at))
	for at in SALTS:
		_salts.append(_put(PocketSalt.new(), at))
	_show_items(_hot_ones, false)
	_show_items(_salts, false)
	duo.changed.connect(_belly_changed)
	duo.let_go_of.connect(_let_go)
	await Loading.breath()
	blenda = Blenda.new()
	blenda.hero = hero
	blenda.duo = duo
	blenda.level = counter
	add_child(blenda)
	blenda.choked.connect(_she_chokes)
	blenda.struck.connect(_button_pressed)
	blenda.recovered.connect(func() -> void:
		_diva(Story.B_BACK.pick_random())
		_go(Step.SALT if blenda.stage == 1 else Step.FLY))
	blenda.nibbled.connect(func() -> void: _diva(Story.B_NIBBLE.pick_random()))
	blenda.turned_to.connect(_she_talks)
	await Loading.breath()
	storm = Storm.new()
	storm.hero = hero
	storm.duo = duo
	storm.blenda = blenda
	add_child(storm)
	storm.gust.connect(func(_which: int) -> void: _hush())
	storm.held.connect(func(_which: int) -> void:
		Stats.add("held")
		hud.clear_hint())
	storm.over.connect(_gust_is_over)
	storm.slipped.connect(_he_slips)
	card = RecipeCard.new()
	card.position = CARD_A
	add_child(card)
	_build_lemon()
	_lay_the_glass()
	for at in LIMES:
		Lime.put(self, hero, at)
	films = DinnerFilms.new()
	films.game = self
	add_child(films)
	await Loading.breath()
	_on_top = hide_sticker("tears", Vector3(-57.0, 8.4, -1.0))
	hide_sticker("fire", Vector3(49.5, 8.6, -6.6))
	hide_sticker("wash", Vector3(-5.6, 1.1, -13.0))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 30.0:
			_tell("fresh", Story.FRESH, 5.0))
	Save.reached(5, checkpoint)


func _put(item: PocketItem, at: Vector3) -> PocketItem:
	item.position = at
	add_child(item)
	return item


func _show_items(list: Array[PocketItem], on: bool) -> void:
	for item in list:
		if item.pocket:
			continue
		item._gone = 0.0
		item.visible = on
		item.freeze = not on
		item.collision_layer = 0b10000 if on else 0
		if on:
			item.global_position = item._home
			item.linear_velocity = Vector3.ZERO
			item.reset_physics_interpolation()


func _build_lemon() -> void:
	lemon = Node3D.new()
	lemon.position = LEMON_AT
	lemon.rotation.y = -PI * 0.42
	add_child(lemon)
	for n: String in ["lemon_awake", "lemon_happy"]:
		var mi := MeshInstance3D.new()
		var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % n)
		mi.mesh = VoxelMesher.whole_mesh(g, 0.095, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * 0.095)
		mi.material_override = VoxelBody.MATERIAL
		mi.visible = n == "lemon_awake"
		lemon.add_child(mi)


## Somebody was in a hurry, and now there is ice all over the place.
func _lay_the_glass() -> void:
	var b := counter.make("fine/glass", Vector3(-22.6, 2.2, -10.4), 0.30, VoxelBody.Anchor.FLOOR, "glass", 0.5)
	b.rotation = Vector3(0, 0.5, PI * 0.5)
	b.toughness = 1.4


func _open() -> void:
	stage = Stage.OPENING
	Sfx.tune("music_dinner")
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
	hero.browning = 0.12
	Sfx.tune("music_dinner")
	Sfx.hurry(1.0)
	if checkpoint >= AT_THE_SINK:
		chopper.tidy_up()
		_tick(1, true)
		if _on_top:
			_on_top.position.y = Chopper.TOP + 1.1
	if checkpoint >= AT_THE_STOVE:
		_tick(2, true)
		_plugged = true
		_tomatoes = TOMATOES
		for i in TOMATOES:
			basin.hand_over(i)
			basin.tomato(i).visible = false
		_open_the_gap()
	if checkpoint >= SPEED_ONE:
		_lemon_is_gone()
		_into_the_arena()
	if checkpoint >= SPEED_TWO:
		_tick(5, true)
	hud.show_slots(5.0)
	match checkpoint:
		AT_THE_SINK:
			_start_at(Vector3(-25.6, 0.05, 1.5), Step.ICE)
		AT_THE_STOVE:
			_start_at(Vector3(24.2, 0.05, 0.0), Step.CHILI)
		SPEED_ONE:
			_start_at(ARENA, Step.SALT)
			_first_speed()
		SPEED_TWO:
			_start_at(ARENA, Step.FLY)
			_second_speed()
		SPEED_THREE:
			_start_at(ARENA, Step.TURBO)
			_third_speed()
		MOONLIGHT:
			_after_everything()
			_start_at(BOWL + Vector3(-1.5, 0.05, 8.0), Step.ALONE)
		_:
			_start_at(START, Step.PLATE)
			chopper.start()


func _start_at(at: Vector3, first: Step) -> void:
	hero.place(at, EAST)
	hero.has_seed = true
	hero.model.has_seed = true
	seed_body.hold()
	counter.last_safe = at
	if not _gone:
		duo.other.appear(at + Vector3(-1.6, 0.05, 1.8), Vector3.ZERO)
	_take_over(EAST, -0.16)
	_go(first)


func _reach(which: int) -> void:
	if which <= checkpoint:
		return
	checkpoint = which
	Save.reached(5, which)


## One line of the recipe is done.
func _tick(which: int, quietly := false) -> void:
	card.tick(which, quietly)
	hud.tick_slot(SLOTS[which - 1], quietly)


# --- what he has in his belly -------------------------------------------------------------------------------

func _belly_changed(what: PocketItem) -> void:
	basin.icy = what is PocketIce
	hero.browning = 0.24 if what is PocketChili else (0.0 if what is PocketIce else 0.12)
	if what is PocketIce:
		(what as PocketIce).melts = _plugged
	if what is PocketIce and step == Step.ICE:  # what to do with it comes before anything else
		_hush()
		_go(Step.SINK if _tomatoes >= TOMATOES else Step.TOMATO)
		if _tomatoes == 0:
			_told["tomato"] = 1
			hud.hint(Story.D_TOMATO, 7.0, true)
	elif what is PocketChili and step == Step.CHILI:
		_hush()
		_go(Step.FIRE if int(_told.get("flown", 0)) > 0 else Step.ROCKET)
		if step == Step.ROCKET:
			_told["rocket"] = 1
			hud.hint(Story.D_ROCKET, 8.0, true)
	elif what is PocketSalt:
		_tried = 0.0


## The flames fill him up again.
func _refuel() -> void:
	var chili := duo.inside as PocketChili
	if chili:
		chili._left = PocketChili.ROCKETS
	if step == Step.ROCKET:
		_go(Step.FIRE)


## Out of his belly it goes, and where it goes depends on the weather.
func _let_go(what: PocketItem) -> void:
	if step < Step.SALT or step > Step.BUTTON + 1 or blenda.is_open():
		return
	var at := hero.global_position
	if what is PocketSalt and blenda.stage == 1:
		if blenda.wind > 0.35 and blenda.gap() < 13.5:
			hud.clear_hint()
			blenda.eat(what)
		elif blenda.wind > 0.1:
			hud.hint(Story.D_CLOSER, 3.0, true)
		else:
			hud.hint(Story.D_WAIT, 3.0, true)
	elif what is PocketChili and blenda.stage == 2:
		if at.y > BlendaRig.RIM - 3.0 and blenda.gap() < 7.6:
			hud.clear_hint()
			blenda.eat(what)
		elif at.y > 6.0:
			hud.hint(Story.D_FLY, 3.0, true)


# --- the knife -------------------------------------------------------------------------------------------------

func _she_cries() -> void:
	if step != Step.KNIFE:
		return
	if hero.global_position.x > -72.0:
		hud.hint(Story.D_NOW, 2.0, true)
	if _lines < Story.M_TEARS.size() and _lines % 2 == 0 or _lines == 1:
		_remark(Story.MOM, Story.M_TEARS[_lines % Story.M_TEARS.size()], null, 7.0)
	_lines += 1


func _past_the_knife() -> void:
	_go(Step.RUN)
	_hush()
	chopper.push_it_all()
	hud.hint(Story.D_RUN, 3.0, true)
	_remark(Story.MOM, Story.M_ONION)


func _board_is_empty(_with_him: bool) -> void:
	_tick(1)
	if is_instance_valid(_on_top):
		create_tween().tween_property(_on_top, "position:y", Chopper.TOP + 1.1, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if step != Step.RUN:
		return
	_reach(AT_THE_SINK)
	mom.let_go()
	_go(Step.ICE)
	_hush()
	_chat(Story.MOM, [Story.M_CHECK.onion])
	_chat(Story.other_name(), [Story.O_ONION], duo.other)
	_chat(Story.other_name(), Story.O_SINK, duo.other)


## Onions do not care whether somebody has eyes in the front or in the back.
func _onion_eyes(delta: float) -> void:
	var near := 0.0
	if step == Step.KNIFE and chopper.onion():
		near = 1.0 - smoothstep(7.0, 15.0, hero.global_position.distance_to(Chopper.ONION))
	_tears = move_toward(_tears, near, delta * (0.5 if near > _tears else 0.35))
	if _tears < 0.03 or not eye.active:
		if eye.active and eye.camera.attributes and step in [Step.KNIFE, Step.RUN]:
			_focus(0.0)
		return
	_focus(lerpf(34.0, 7.5, _tears))
	if randf() < delta * 7.0 * _tears:
		for m: HeroModel in [hero.model, duo.other.model]:
			Debris.puff(m.global_position + Vector3.UP * 1.45 - m.global_basis.z * 0.45, Color("bfe6f6"), 1, 0.055, 0.9, Vector3.UP * 1.6)


# --- the sink ----------------------------------------------------------------------------------------------------

func _wet() -> void:
	if _busy or stage != Stage.PLAY:
		return
	_busy = true
	_wet_times += 1
	Stats.add("falls")
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hero.set_physics_process(false)
	hero.model.visible = false
	await get_tree().create_timer(0.55, false).timeout
	await hud.fade(true, 0.16)
	if _wet_times >= 3 and _plugged:  # enough of that
		basin.fill_up()
	hero.set_physics_process(true)
	hero.model.visible = true
	hero.place(Vector3(-22.6, 0.05, clampf(hero.global_position.z, -8.0, 8.0)), EAST)
	if hero.has_seed == false and not duo.other.holding and duo.inside == null:
		hero._catch_seed()
	duo.other.appear(hero.global_position + Vector3(-0.6, 0.05, 1.9), Vector3.ZERO)
	_take_over(EAST, -0.22)
	hud.fade(false, 0.25)
	_busy = false
	_remark(Story.other_name(), Story.O_WET[mini(_wet_times - 1, 2)], duo.other, 3.0)
	if duo.inside is PocketIce:
		(duo.inside as PocketIce)._left = PocketIce.MELTS
	elif step in [Step.TOMATO, Step.SINK]:
		_go(Step.ICE)


## He has pushed one of them right into her hand. She thinks she is good at this.
func _mom_gets_one(which: int) -> void:
	if _handing or _tomatoes >= TOMATOES or stage != Stage.PLAY:
		return
	_handing = true
	_tomatoes += 1
	basin.hand = Vector3.INF
	basin.hand_over(which)
	Sfx.play("ding", 0.7, 1.0 + 0.12 * _tomatoes)
	hud.count_slot(SLOTS[1], _tomatoes, TOMATOES)
	if _tomatoes < TOMATOES:
		_remark(Story.MOM, Story.M_ONE)
		await mom.pick_up(basin.tomato(which))
		_handing = false
		if step == Step.TOMATO:
			mom.fish(HAND_AT)
			await get_tree().create_timer(0.8, false).timeout
			if step == Step.TOMATO and not _handing:
				basin.hand = HAND_AT
		return
	mom.pick_up(basin.tomato(which))
	await get_tree().create_timer(1.0, false).timeout
	while _busy:  # he fell into the water right after it
		await get_tree().process_frame
	_handing = false
	_water_out()


## Two tomatoes, a clean board, and nobody needs the water any more.
func _water_out() -> void:
	if _plugged:
		return
	_busy = true
	_plugged = true
	_tick(2)
	await _film(films.water_out, false)
	_busy = false
	stage = Stage.PLAY
	_take_over(EAST, -0.22)
	_open_the_gap()
	basin.freeze_here()
	mom.goes_to = 4.0
	mom.let_go()
	if basin.whirl < 0.1 and _wet_times < 3:
		basin.pull_the_plug()
	if duo.inside is PocketIce:
		(duo.inside as PocketIce).melts = true
		_go(Step.SINK)
	else:
		_go(Step.ICE)


## The green one is gone. What is left are two boards, and a way out in between.
func _open_the_gap() -> void:
	var board := counter.body("DryGreen")
	if board:
		board.queue_free()


func _across() -> void:
	_reach(AT_THE_STOVE)
	mom.stop_washing()
	mom.goes_to = -112.0
	_hush()
	_go(Step.CHILI)
	_chat(Story.MOM, [Story.M_CHILI])


# --- the lemon, and the way down ------------------------------------------------------------------------------------

func _meet_the_lemon() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.a_lemon_will_do)
	_busy = false
	stage = Stage.PLAY
	_lemon_is_gone()
	_tick(4)
	_tick(3)
	hero.best_freshness = LAST_FRESH
	hero.start_with(LAST_FRESH)
	hero.model.heal(99)
	hero.place(Vector3(62.0, TOP + 0.05, 4.4), EAST)
	duo.other.appear(hero.global_position + Vector3(0.4, 0.05, -1.9), Vector3.ZERO)
	_take_over(EAST, -0.30)
	_go(Step.DOWN)


func _lemon_is_gone() -> void:
	lemon.visible = false
	card.tick(4, true)
	card.tick(3, true)
	hud.tick_slot(SLOTS[2], true)
	hud.tick_slot(SLOTS[3], true)
	hero.best_freshness = LAST_FRESH if not overripe else hero.best_freshness


func _into_the_arena() -> void:
	card.position = CARD_B
	mom.put(blenda.global_position.x - 1.0)
	_take_the_manual()
	for b in burners:
		b.on = false


## She reads the manual. That is why she does not see any of this.
func _take_the_manual() -> void:
	if mom.book:
		return
	var book := MeshInstance3D.new()
	var g := VoxelGrid.load_vox("res://assets/props/fine/cookbook.vox")
	book.mesh = VoxelMesher.whole_mesh(g, 0.20)
	book.material_override = VoxelBody.MATERIAL
	book.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(book)
	mom.book = book
	for side in 2:
		var grip := Node3D.new()
		grip.position = Vector3(2.6 if side == 0 else -2.6, -0.6, 0.4)
		book.add_child(grip)
		mom.take(side, grip, "hold", 0.01)
	mom.watch = book


func _hold_the_manual() -> void:
	if mom.book == null or not is_instance_valid(mom.book):
		return
	var t := Time.get_ticks_msec() * 0.001
	mom.book.global_position = Vector3(mom.global_position.x + 0.2 * sin(t * 0.7), 16.2 + 0.25 * sin(t * 1.1), 14.6)
	mom.book.rotation = Vector3(0.95, 0.0, 0.03 * sin(t * 0.9))


func _wake_her_up() -> void:
	if _busy:
		return
	_busy = true
	_into_the_arena()
	await _film(films.is_it_time)
	_busy = false
	stage = Stage.PLAY
	_reach(SPEED_ONE)
	hero.place(ARENA, EAST)
	if not hero.has_seed:
		hero._catch_seed()
	duo.other.appear(ARENA + Vector3(-0.8, 0.05, 1.9), Vector3.ZERO)
	_take_over(EAST, -0.06)
	_go(Step.SALT)
	_first_speed()


# --- BLENDA -----------------------------------------------------------------------------------------------------------

func _fight() -> void:
	hud.boss = blenda
	hud.boss_name = Story.BLENDA
	hud.boss_awake = true
	hud.reset_bars()
	duo.goals = [blenda.rig.button]
	duo.other.hop_now = Callable()
	hero.browning = 0.16
	eye.height = 2.5
	Sfx.tune("music_blender")


func _first_speed() -> void:
	_fight()
	Sfx.hurry(1.0)
	_salt_from_above()
	blenda.begin(1)
	blenda.turn_to(hero.global_position)
	_tried = 0.0
	_read_the_manual(1, 5.0)


func _second_speed() -> void:
	_fight()
	Sfx.hurry(1.06)
	_show_items(_salts, false)
	_show_items(_hot_ones, true)
	blenda.begin(2)
	blenda.turn_to(hero.global_position)
	_remark(Story.other_name(), Story.O_HOT, duo.other)
	_read_the_manual(2, 5.0)


## She reads aloud. Not a bad idea to listen.
func _read_the_manual(which: int, wait: float) -> void:
	await get_tree().create_timer(wait, false).timeout
	if stage == Stage.PLAY and step in [Step.SALT, Step.FLY, Step.TURBO]:
		_chat(Story.MOM, [Story.M_MANUAL[which]])


## A pinch of it, for somebody of her size.
func _salt_from_above() -> void:
	_show_items(_salts, true)
	for i in _salts.size():
		var s := _salts[i]
		s.global_position = s._home + Vector3.UP * (13.0 + i * 5.0)
		s.reset_physics_interpolation()


## She has eleven years of small talk to catch up on.
func _she_talks(what: Blenda.State) -> void:
	if stage != Stage.PLAY or not step in [Step.SALT, Step.FLY]:
		return
	if what == Blenda.State.TALK and randf() < 0.5:
		_diva(Story.B_TALK[_lines % Story.B_TALK.size()])
		_lines += 1
	elif what == Blenda.State.SPIT:
		_diva(Story.B_SPIT[blenda.hits % Story.B_SPIT.size()])


func _she_chokes(on: PocketItem) -> void:
	Stats.add("seasoned")
	hit_stop(0.08)
	_hush()
	if on is PocketSalt:
		_diva(Story.B_JAM[mini(blenda.hits, 1)])
		if not hud._slots[SLOTS[4]]:
			_tick(5)
	else:
		_diva(Story.B_HOT[mini(blenda.hits, 1)])
	_go(Step.BUTTON)
	hud.hint(Story.D_BUTTON, 5.0, true)


func _button_pressed() -> void:
	hit_stop(0.14)
	eye.shake(0.6)
	hud.clear_hint()
	_hush()
	if blenda.hits < Blenda.NEEDED:
		_go(Step.SALT if blenda.stage == 1 else Step.FLY)
		blenda.rig.crack(mini(blenda.hits, 2) if blenda.stage == 2 else 0)
		Lime.drop(self, hero, Vector3(74.0, 5.0, 4.0))
		return
	if _busy:
		return
	_busy = true
	if blenda.stage == 1:
		await _film(films.my_lid)
		_busy = false
		stage = Stage.PLAY
		_reach(SPEED_TWO)
		_back_to_the_arena(Step.FLY)
		_second_speed()
	else:
		await _film(films.speed_three)
		_busy = false
		stage = Stage.PLAY
		_reach(SPEED_THREE)
		_back_to_the_arena(Step.TURBO)
		_third_speed()


func _back_to_the_arena(next: Step) -> void:
	hero.can.throw = true
	if duo.inside:
		duo._spit_out(Vector3.UP)
	duo.other.vanish()
	if not hero.has_seed:
		hero._catch_seed()
	hero.place(ARENA, EAST)
	duo.other.appear(ARENA + Vector3(-0.8, 0.05, 1.9), Vector3.ZERO)
	_take_over(EAST, -0.06)
	_go(next)


## Everything flies, and one of them weighs next to nothing.
func _third_speed() -> void:
	_fight()
	Sfx.hurry(1.16)
	_show_items(_hot_ones, false)
	_show_items(_salts, false)
	hud.show_steps([], -1)
	blenda.begin(3)
	blenda.go(Blenda.State.TURBO)
	blenda.no_grab = false
	_next_thing = 1.5
	storm.start()
	_remark(Story.MOM, Story.M_LOUD)


func _weather(delta: float) -> void:
	blenda._grabbed = true  # not him. Not now
	var k := blenda.wind
	counter.flicker(clampf(0.22 * k + 0.35 * k * float(randf() < 0.12), 0.0, 0.8))
	hud.hold = storm.left()
	_next_thing -= delta
	if _next_thing <= 0.0 and storm.blowing:
		_next_thing = 0.8
		_throw_something()
	if not storm.blowing or storm.holding:
		return
	_point_at(duo.other.global_position + Vector3.UP * 2.4, Story.MARK_HOLD)
	hud.hint(Story.D_HOLD, 0.6, true)
	if randf() < delta * 1.4:
		eye.shake(0.16)


func _gust_is_over(which: int, was_held: bool) -> void:
	hud.hold = 0.0
	hud.clear_hint()
	if was_held:
		Debris.puff(duo.other.global_position + Vector3.UP * 1.8, Color("f08ca0"), 7, 0.09, 2.2, Vector3.UP * 2.5)
		_chat(Story.other_name(), [Story.O_STORM[mini(which, 1)]], duo.other)
	else:
		_chat(Story.other_name(), [Story.O_LEFT[mini(which, 1)]], duo.other)


const LOOSE := [["counter/onion_ring", 0.13], ["counter/spice_red", 0.16], ["toys/fork", 0.14], ["counter/onion_skin", 0.18], ["toys/spoon", 0.14], ["counter/chip", 0.17], ["counter/spice_green", 0.16], ["film/mug", 0.16], ["film/napkin", 0.16]]

## It comes from the other end of the counter, and it is not looking where it flies.
func _throw_something() -> void:
	var what: Array = LOOSE[randi() % LOOSE.size()]
	var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % what[0])
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, what[1])
	mi.material_override = VoxelBody.MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	var aim := clampf(hero.global_position.z + (3.4 if randf() < 0.5 else -3.4) + randf_range(-1.5, 1.5), -11.5, 11.5)
	var from := Vector3(58.0, 15.5, aim + randf_range(-3.0, 3.0))
	mi.global_position = from
	var lane := Vector3(clampf(hero.global_position.x, 72.0, 82.0), 2.2, aim)
	_flying.append({"node": mi, "t": 0.0, "from": from, "over": lane, "turn": Vector3(randf_range(4, 9), randf_range(3, 7), randf_range(4, 9))})
	Sfx.play_at("whoosh", from, 0.6, randf_range(1.0, 1.3))


func _fly_things(delta: float) -> void:
	for f: Dictionary in _flying.duplicate():
		f.t = float(f.t) + delta / 1.5
		var k: float = f.t
		var node: Node3D = f.node
		var jar := blenda.rig.mouth()
		# Down to where he is, along the counter, and up into the jar.
		var a := (f.from as Vector3).lerp(f.over, smoothstep(0.0, 0.5, k))
		var b := (f.over as Vector3).lerp(jar, smoothstep(0.45, 1.0, k))
		node.global_position = a.lerp(b, smoothstep(0.38, 0.62, k)) + Vector3.UP * 5.0 * sin(clampf((k - 0.55) / 0.45, 0.0, 1.0) * PI) * 0.8
		node.rotation += (f.turn as Vector3) * delta
		if k >= 1.0:
			_flying.erase(f)
			node.queue_free()
			Sfx.play_at("crunch", jar, 0.5, 0.8)
			Debris.puff(jar, Blenda.SALSA, 10, 0.12, 4.0, Vector3.UP * 4.0)
			blenda.rig.full = minf(blenda.rig.full + 0.012, 0.95)


## He does not let go of the spoon. The spoon does not let go of the rim. For now.
func _he_slips() -> void:
	if _busy or step != Step.TURBO:
		return
	_busy = true
	storm.stop()
	hud.hold = 0.0
	await _film(films.he_slips)
	_busy = false
	stage = Stage.PLAY
	if not hero.has_seed:
		hero._catch_seed()
	hero.place(ARENA + Vector3(1.0, 0, 0.6), EAST)
	_take_over(EAST, 0.14)
	hud.boss_awake = true
	_will = 0.0
	hero.can.throw = false  # not just like that
	_go(Step.HARD)
	films.hang_there()
	blenda.wind = 0.6
	hud.hint(Story.D_HARD, 4.0, true)


## The oldest thing he can do, and he has to mean it. The longer the key is held, the slower the
## world gets, and only then it is his own hand that lets go.
func _make_up_his_mind(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.1)
	var on := Input.is_action_pressed("use") and hero.controllable and hero.has_seed
	var ready_ := _will >= 1.0
	if on and _tried > 0.6:
		_will = minf(_will + delta / 1.8, 1.0)
	elif not ready_:
		_will = maxf(_will - delta * 1.2, 0.0)
	hero.charging = _will > 0.02
	hero.charge = _will
	hero.model.charge = _will
	hud.hold = _will
	Engine.time_scale = lerpf(1.0, 0.45, smoothstep(0.0, 0.8, _will))
	Sfx.hurry(lerpf(1.16, 0.7, _will))
	_beat -= delta
	if _will > 0.05 and _beat <= 0.0:
		_beat = 0.62
		Sfx.play("heart", 0.6 + 0.6 * _will, 0.9)
	if _will > 0.45 and not _told.has("dont"):
		_told["dont"] = 1
		_remark(Story.other_name(), Story.O_DONT, duo.other)
	if ready_:
		hud.hint(Story.D_LET_FLY, 0.5, true)
		if not on:
			_seed_is_thrown()
	elif _tried > 3.5 and _will < 0.05:
		hud.hint(Story.D_THROW, 0.8, true)


func _seed_is_thrown() -> void:
	if step != Step.HARD or stage != Stage.PLAY or _busy:
		return
	_busy = true
	_will = 0.0
	hud.hold = 0.0
	Engine.time_scale = 1.0
	hero.charging = false
	hero.charge = 0.0
	hero.model.charge = 0.0
	hero.can.throw = true
	Stats.add("throws")
	hud.boss_awake = false
	hud.fighting = false
	hud.task = ""
	hud.clear_hint()
	_hush()
	stage = Stage.OPENING
	Sfx.music(false)
	await films.a_stone()
	await films.one_avocado()
	await hud.fade(true, 0.6)
	films.finish()
	_busy = false
	_reach(MOONLIGHT)
	stage = Stage.PLAY
	_after_everything()
	hero.place(BOWL + Vector3(-0.4, 0.05, 7.6), PI)
	_take_over(EAST - 0.5, -0.12)
	_go(Step.ALONE)
	hud.fade(false, 1.2)


# --- the last line of the recipe ------------------------------------------------------------------------------------------

## Dark, quiet, and one of them is not coming.
func _after_everything() -> void:
	_gone = true
	_spent = true
	duo.together = false
	duo.goals = []
	if duo.inside:
		duo._spit_out(Vector3.UP)
	if duo.other.holding:
		duo.other.vanish()
	duo.other.vanish()
	if not hero.has_seed:
		hero._catch_seed()
	hero.model.take_spoon()
	hero.model.crack_seed()
	seed_body.crack()
	_show_items(_hot_ones, false)
	_show_items(_salts, false)
	for list: Array in [_ices, _chilis]:
		for item: PocketItem in list:
			item.visible = false
			item.freeze = true
	for f in _flying:
		(f.node as Node).queue_free()
	_flying.clear()
	blenda.wind = 0.0
	blenda.go(Blenda.State.OFF)
	blenda.rig.lid.visible = false
	blenda.rig.crack(3)
	blenda.rig.full = 0.0
	for b in burners:
		b.on = false
	for i in 5:
		_tick(i + 1, true)
	mom.visible = false
	if mom.book:
		mom.book.visible = false
	counter.power = 0.0
	counter.flicker(0.0)
	hud.boss_awake = false
	hud.pocket = null
	films.lay_the_table()
	_moonbeam()
	hero.browning = 0.05
	Sfx.tune("music_alone")
	Sfx.hurry(1.0)


## The moon has seen it, too.
func _moonbeam() -> void:
	var ray := SpotLight3D.new()
	ray.light_color = Color(0.74, 0.84, 1.0)
	ray.light_energy = 26.0
	ray.light_volumetric_fog_energy = 2.2
	ray.spot_range = 60.0
	ray.spot_angle = 7.0
	ray.spot_attenuation = 0.4
	ray.shadow_enabled = true
	add_child(ray)
	ray.look_at_from_position(Vector3(107.0, 33.0, 6.0), TOASTER + Vector3.UP * 1.6)


func _alone(delta: float) -> void:
	var at := hero.global_position
	_point_at(TOASTER + Vector3.UP * 5.4, Story.MARK_TOASTER)
	var near := Vector2(at.x - TOASTER.x, at.z - TOASTER.z).length() < 5.2
	if near:
		hud.hint(Story.D_CLIMB_IN, 1.0, true)
		if Input.is_action_just_pressed("use") and hero.controllable:
			_into_the_toaster()
			return
	# He may stay as long as he likes.
	var bowl := Vector2(at.x - BOWL.x, at.z - BOWL.z).length() < 8.4
	_watching_bowl = _watching_bowl + delta if bowl and Vector2(hero.velocity.x, hero.velocity.z).length() < 0.6 else 0.0
	if _watching_bowl > 5.0 and _still < Story.O_STILL.size():
		_watching_bowl = -4.0
		films.open_one_eye(1.6 + 2.6 * float(_still < 2))
		_chat(Story.other_name(), [Story.O_STILL[_still]])
		_still += 1
		if _still == Story.O_STILL.size():
			_a_little_longer()


## Who stays gets his half of the sticker.
func _a_little_longer() -> void:
	await get_tree().create_timer(2.4, false).timeout
	if step == Step.ALONE:
		found_sticker("half")


func _into_the_toaster() -> void:
	Playtest.write("left him", "after %.0f seconds" % _tried)
	hud.clear_hint()
	var stand := counter.body("Toaster")
	if stand:
		stand.queue_free()
	duo.hero = null  # nobody needs it any more, but the last film still wants to know who was in it
	hero.toy = null
	toaster = Toaster.new()
	toaster.give(hero)
	toaster.place(TOASTER, 0.0)  # and from there it turns to where he looks
	toaster.goal = WINDOW_AT
	toaster.launched.connect(func() -> void:
		_go(Step.FLIGHT))
	counter.open_the_way()
	toaster.climb_in()
	_look_up()
	_go(Step.AIM)


## There it is, the little window, with the moon next to it.
func _look_up() -> void:
	eye.yaw = atan2(TOASTER.x - WINDOW_AT.x, TOASTER.z - WINDOW_AT.z) - 0.10
	eye.pitch = 0.12
	eye.snap()


func _fly_out() -> void:
	var at := hero.global_position
	if at.x > Counter.EAST + 1.5:
		_gone_with_the_wind()
	elif toaster.state == Toaster.State.OUT or toaster._bounces > 1 or at.y < -5.0:
		toaster.state = Toaster.State.OUT
		hero.place(TOASTER + Vector3(-3.4, 0.1, 0), EAST)
		toaster.climb_in()
		_look_up()
		_go(Step.AIM)
		hud.hint(Story.D_MISSED, 4.0, true)


func _gone_with_the_wind() -> void:
	if _busy:
		return
	_busy = true
	stage = Stage.LEAVING
	hud.fighting = false
	hud.task = ""
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hero.controllable = false
	_hush()
	await films.one_avocado_check()
	await films.a_lot_longer()
	films.finish()
	Save.reached(6)
	Sfx.tune("music_home")
	hud.cinema(false)
	_show_receipt()


var _goodbye := false

func _after_the_end() -> void:
	if _goodbye:
		super()
		return
	_goodbye = true
	receipt.queue_free()
	receipt = null
	hud.card([Story.CONTINUED, tr(Story.CHAPTER_LINE) % [6, tr(Story.CHAPTERS[5].name)], "", tr(Story.ANY_KEY)], 0.0, true)


# --- losing is a place ---------------------------------------------------------------------------------------------------------

func _lose() -> void:
	if stage != Stage.PLAY or overripe or step >= Step.HARD:
		if step >= Step.HARD and stage == Stage.PLAY:  # not now
			hero.revive(20.0)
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
	hud.exit_point = Vector3.INF
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	Playtest.write("bread bin")
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	await hud.fade(true, 0.4)
	_focus(0.0)
	if duo.inside:
		duo._spit_out(Vector3.UP)
	if bread == null:
		bread = BreadBox.new()
		add_child(bread)
		bread.left.connect(_out_again)
		hide_sticker("bread", BreadBox.AT + Vector3(-12.4, 1.1, -4.4))
	_move_to(bread)
	storm.stop()
	hud.hold = 0.0
	hud.show_steps([], -1)
	for n: Node in [blenda, chopper, basin, storm]:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	hero.best_freshness = maxf(hero.best_freshness - OLDER, 45.0)
	hero.revive(36.0)
	hero.model.panic = false
	hero.model.visible = true
	if not hero.has_seed:
		if duo.other.holding:
			duo.other.vanish()
		else:
			hero._catch_seed()
	bread.enter(hero)
	duo.other.appear(hero.global_position + Vector3(1.4, 0.1, 1.2), Vector3.ZERO)
	duo.other.water = Callable()
	hero.set_physics_process(true)
	hero.browning = 0.0
	stage = Stage.PLAY
	eye.distance = 4.8
	eye.height = 1.6
	_take_over(EAST, -0.10)
	hud.fighting = true
	hud.task = Story.TASK_BREAD
	Sfx.tune("music_sneak")
	hud.fade(false, 0.8)
	await get_tree().create_timer(0.8, false).timeout
	if bread.active:
		_chat(Story.BANANA, Story.BANANA_SAYS[mini(visits - 1, Story.BANANA_SAYS.size() - 1)], bread.banana)


func _move_to(where: Level) -> void:
	level = where
	eye.level = where
	seed_body.level = where


## Out through the lid, and back to dinner.
func _out_again() -> void:
	_hush()
	stage = Stage.OPENING
	hero.controllable = false
	hud.fighting = false
	await hud.fade(true, 0.35, Color(1.0, 0.95, 0.82))
	bread.visible = false
	_move_to(counter)
	Debris.bounds = AABB(counter.bounds.position, counter.bounds.size + Vector3.UP * 40.0)
	for n: Node in [blenda, chopper, basin, storm]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	duo.other.water = basin.water_at
	eye.distance = 7.0
	eye.height = 2.3
	stage = Stage.PLAY
	if not hero.has_seed:
		hero._catch_seed()
	hud.fighting = true
	var at := counter.last_safe
	match step:
		Step.PLATE, Step.KNIFE, Step.RUN:
			at = Vector3(-71.0, 1.9, 4.0)
			if step == Step.RUN:
				at = Vector3(-26.0, 0.05, 2.0)
		Step.ICE, Step.TOMATO, Step.SINK:
			at = Vector3(-24.6, 0.05, 2.0)
		Step.CHILI, Step.ROCKET, Step.FIRE, Step.LEMON:
			at = Vector3(24.2, 0.05, 0.0)
		Step.SALT, Step.BUTTON, Step.FLY, Step.TURBO:
			at = ARENA
	hero.place(at, EAST)
	counter.last_safe = at
	duo.other.appear(at + Vector3(-0.6, 0.05, 1.9), Vector3.ZERO)
	_take_over(EAST, -0.12)
	if step in [Step.SALT, Step.BUTTON, Step.FLY, Step.TURBO]:
		var before := blenda.hits
		var energy := blenda.energy
		_go({1: Step.SALT, 2: Step.FLY, 3: Step.TURBO}[blenda.stage])
		match blenda.stage:
			1: _first_speed()
			2: _second_speed()
			3: _third_speed()
		blenda.hits = before
		blenda.energy = energy
	else:
		Sfx.tune("music_dinner")
		_go({Step.TOMATO: Step.ICE, Step.SINK: Step.ICE, Step.ROCKET: Step.CHILI, Step.FIRE: Step.CHILI, Step.LEMON: Step.CHILI}.get(step, step))
		hero.browning = 0.12
	hero._safe = 2.0
	hud.fade(false, 0.5, Color(1.0, 0.95, 0.82))


# --- who says what --------------------------------------------------------------------------------------------------------------------

## The voice is always there, the words only when nobody else talks.
func _diva(text: String) -> void:
	if _talking:
		blenda.voice(0.7)
	_remark(Story.BLENDA, text, null, 7.0)


func _say(text: String, who := "") -> void:
	super(text, who)
	mom.talking = who == Story.MOM
	if who == Story.BLENDA:
		_line_left += 0.4
		blenda.rig.talking = 1.2
		blenda.voice()


func _end_talk() -> void:
	super()
	if mom:
		mom.talking = false


# --- one step after the other -----------------------------------------------------------------------------------------------------------

func _go(next: Step) -> void:
	step = next
	_tried = 0.0
	hud.exit_point = Vector3.INF
	match step:
		Step.PLATE, Step.ALONE, Step.AIM, Step.DOWN: hud.task = Story.TASK_WINDOW
		Step.KNIFE, Step.RUN: hud.task = Story.TASK_KNIFE
		Step.ICE:
			hud.task = Story.TASK_SINK
			if _tomatoes < TOMATOES:
				mom.goes_to = 3.0
				if not mom.fishing and not _handing:
					mom.fish(HAND_AT)
		Step.TOMATO:
			hud.task = Story.TASK_TOMATO
			if not _handing:
				basin.hand = HAND_AT
		Step.SINK: hud.task = Story.TASK_SINK
		Step.CHILI, Step.ROCKET, Step.FIRE: hud.task = Story.TASK_FIRE
		Step.LEMON: hud.task = Story.TASK_LEMON
		Step.SALT, Step.BUTTON, Step.FLY: hud.task = Story.TASK_BLENDA
		Step.TURBO: hud.task = Story.TASK_STORM
		Step.HARD, Step.FLIGHT: hud.task = ""


func _point_at(at: Vector3, label: String) -> void:
	hud.exit_point = at
	hud.exit_label = label


## A hint that comes back when he is still stuck after a while.
func _nudge(key: String, text: String, seconds := 5.0, again := 14.0) -> void:
	if int(_told.get(key, 0)) == 0 or (_tried > again and not hud._hint_time > 0.0):
		_told[key] = int(_told.get(key, 0)) + 1
		_tried = 0.0
		hud.hint(text, seconds)


## The film with everything black at the end of it, like in the other chapters. Unless he is in the
## middle of something, then it just goes on.
func _film(what: Callable, black := true) -> void:
	stage = Stage.OPENING
	_hush()
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hud.fighting = false
	hud.boss_awake = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	_focus(0.0)
	await what.call()
	if black:
		await hud.fade(true, 0.2)
	films.finish()
	hud.fighting = true
	if black:
		hud.fade(false, 0.3)


func _nearest(list: Array[PocketItem]) -> PocketItem:
	var best: PocketItem = null
	for item in list:
		if item.is_there() and (best == null or item.global_position.distance_squared_to(hero.global_position) < best.global_position.distance_squared_to(hero.global_position)):
			best = item
	return best


func _point_at_item(list: Array[PocketItem], label: String) -> void:
	var item := _nearest(list)
	if item:
		_point_at(item.global_position + Vector3.UP * 1.3, label)


func _follow_steps(delta: float) -> void:
	_tried += delta
	var at := hero.global_position
	hud.exit_point = Vector3.INF
	match step:
		Step.PLATE:
			_point_at(WINDOW_AT, Story.MARK_WINDOW)
			if _tried > 3.0 and hero.is_on_floor():
				_tell("five", Story.D_FIVE, 4.0)
			if at.x > -75.5:
				_go(Step.KNIFE)
		Step.KNIFE:
			_point_at(WINDOW_AT, Story.MARK_WINDOW)
			_nudge("follow", Story.D_FOLLOW, 6.0, 12.0)
			if at.x > THROUGH:
				_past_the_knife()
		Step.ICE:
			_point_at_item(_ices, Story.MARK_ICE)
			if at.x > -30.0 or _tried > 6.0:
				_nudge("ice", Story.D_ICE, 6.0, 9.0)
			_watch_the_sink(at)
		Step.TOMATO:
			if basin.hand != Vector3.INF:
				_point_at(HAND_AT + Vector3.UP * 5.0, Story.MARK_HAND)
			if _tomatoes == 0:
				_nudge("tomato", Story.D_TOMATO, 7.0, 16.0)
			_watch_the_sink(at)
			if not duo.inside is PocketIce and not Counter.SINK.has_point(Vector2(at.x, at.z)) and step == Step.TOMATO:
				_go(Step.ICE)
		Step.SINK:
			_point_at(GAP, Story.MARK_SHORE)
			_nudge("out", Story.D_OUT, 5.0, 60.0)
			if _tried > 6.0:
				_nudge("whirl", Story.D_WHIRL, 4.0, 8.0)
			_watch_the_sink(at)
			if not duo.inside is PocketIce and not Counter.SINK.has_point(Vector2(at.x, at.z)) and step == Step.SINK:
				_go(Step.ICE)
		Step.CHILI:
			_point_at_item(_chilis, Story.MARK_CHILI)
			_nudge("chili", Story.D_CHILI, 6.0, 9.0)
			if not _said_chili and at.distance_to(CHILIS[0]) < 5.0:
				_said_chili = true
				_chat(Story.other_name(), [Story.O_CHILI[0]], duo.other)
			_keep_him_from_the_fire(at)
			if at.x > 57.0 and (at.y > TOP - 0.5 or at.x > 71.0):
				_meet_the_lemon()
		Step.ROCKET:  # up there, just to see how it flies
			_point_at(TIN + Vector3.UP * 2.0, Story.MARK_LIME)
			_nudge("rocket", Story.D_ROCKET, 8.0, 9.0)
			if at.y > TIN.y - 0.6 and hero.is_on_floor() or at.x > 38.0:
				_told["flown"] = 1
				hud.clear_hint()
				_go(Step.FIRE)
				_remark(Story.other_name(), Story.O_CHILI[1], duo.other, 60.0)
			elif duo.inside == null and hero.is_on_floor():
				_go(Step.CHILI)
		Step.FIRE:
			_point_at(LEMON_AT + Vector3.UP * 3.4, Story.MARK_LEMON)
			if at.x < 38.0:
				if at.x > 27.0 and not _told.has("fire") and at.y < 6.0:
					hud.hint(Story.D_FIRE, 5.0, true)
				_nudge("fire", Story.D_FIRE, 6.0, 10.0)
			if at.x > 28.0 and int(_told.get("knock", 0)) == 0:
				_told["knock"] = 1
				_chat(Story.LEMON, [Story.LEMON_KNOCK[0]])
			if at.x > 40.0:
				_nudge("up", Story.D_UP, 6.0, 8.0)
				if _tried > 6.0 and int(_told.get("knock", 0)) == 1:
					_told["knock"] = 2
					_chat(Story.LEMON, [Story.LEMON_KNOCK[1]])
			if at.x > 57.0 and (at.y > TOP - 0.5 or at.x > 71.0):
				_meet_the_lemon()
			elif duo.inside == null and hero.is_on_floor():
				_go(Step.CHILI)
		Step.DOWN:
			_point_at(WINDOW_AT, Story.MARK_WINDOW)
			if at.x > 70.6 and at.y < 6.0 and hero.is_on_floor():
				_wake_her_up()
		Step.SALT: _season_her(delta, at)
		Step.BUTTON:
			_mercy_lime(delta, at)
			_point_at(blenda.rig.button_place(), Story.MARK_BUTTON)
			if hero.has_seed:
				_nudge("button", Story.D_BUTTON, 4.0, 3.0)
			if not blenda.is_open() and blenda.state != Blenda.State.ACTING and _tried > 0.5 and not _busy:
				_go(Step.SALT if blenda.stage == 1 else Step.FLY)
		Step.FLY: _spice_her_up(delta, at)
		Step.TURBO:
			_mercy_lime(delta, at)
			_weather(delta)
		Step.HARD:
			_point_at(blenda.rig.mouth() + Vector3.UP * 1.0, "")
			_make_up_his_mind(delta)
			hero.freshness = maxf(hero.freshness, 12.0)
		Step.ALONE: _alone(delta)
		Step.AIM:
			_point_at(WINDOW_AT, Story.MARK_WINDOW)
			_nudge("aim", Story.D_AIM, 4.0, 60.0)
			if _tried > 3.5:
				_nudge("lever", Story.D_LEVER, 6.0, 8.0)
		Step.FLIGHT: _fly_out()
	_fly_things(delta)
	_show_the_plan()
	if at.x > 102.0 and at.y > 4.6 and step < Step.ALONE and hero.is_on_floor():
		_tell("shut", Story.D_SHUT, 3.0, 2)


func _watch_the_sink(at: Vector3) -> void:
	if at.x > 22.2 and at.y > -0.4 and hero.is_on_floor():
		_across()


## The first row never takes a break. Without a chili he does not even get close.
func _keep_him_from_the_fire(at: Vector3) -> void:
	var row: Vector3 = FLAMES[0][0]
	if duo.inside is PocketChili or at.x < row.x - TOO_HOT or at.x > row.x + TOO_HOT or at.y > 9.0 or hero.is_safe():
		return
	hero._safe = 0.5
	hero.velocity = Vector3(-11.0, 7.0, 0.0)
	hero.model.squash(0.3)
	hero.model.set_mood(HeroModel.Mood.HURT, 0.7)
	hero._change_freshness(-2.5, Vector3.RIGHT)
	Sfx.play_at("sizzle", at, 0.8, 1.2)
	Debris.puff(at + Vector3.UP, Color("d8d4cc"), 8, 0.09, 2.0, Vector3.UP * 3.0)
	hud.hint(Story.D_HOT, 3.0, true)


func _season_her(delta: float, at: Vector3) -> void:
	_mercy_lime(delta, at)
	if duo.inside is PocketSalt:
		if blenda.state == Blenda.State.SUCK and blenda.wind > 0.3:
			_point_at(blenda.rig.mouth(), Story.MARK_JAR)
			hud.hint(Story.D_LET_GO if blenda.gap() < 13.0 else Story.D_CLOSER, 1.0, true)
		elif blenda.state == Blenda.State.STOMP and int(_told.get("wave", 0)) < 2:
			_tell("wave", Story.D_WAVE, 3.0, 2)
		else:
			_nudge("wait", Story.D_WAIT, 4.0, 8.0)
		return
	_point_at_item(_salts, Story.MARK_SALT)
	match blenda.state:
		Blenda.State.STOMP: _tell("wave", Story.D_WAVE, 3.0, 3)
		Blenda.State.SUCK: _tell("wind", Story.D_WIND, 3.0, 2)
		_:
			_nudge("salt", Story.D_SALT, 5.0, 9.0)
			if blenda.hits == 0 and _tried > 4.0 and int(_told.get("rock", 0)) == 0:
				_told["rock"] = 1
				_remark(Story.other_name(), Story.O_SALT, duo.other)


const PLANS := [["counter/salt_rock", "blender >", "counter/blenda_button"], ["toys/chili", "blender v", "counter/blenda_button"]]

## Three pictures, and one of them is big: get it, in it goes, hit the button.
func _show_the_plan() -> void:
	if not step in [Step.SALT, Step.BUTTON, Step.FLY] or blenda.stage > 2:
		hud.show_steps([], -1)
		return
	hud.show_steps(PLANS[blenda.stage - 1], 2 if step == Step.BUTTON else (1 if duo.inside else 0))


func _spice_her_up(delta: float, at: Vector3) -> void:
	_mercy_lime(delta, at)
	if duo.inside is PocketChili:
		_point_at(blenda.rig.mouth() + Vector3.UP * 1.5, Story.MARK_JAR)
		if at.y > BlendaRig.RIM - 3.0 and blenda.gap() < 7.6:
			hud.hint(Story.D_DROP, 0.6, true)
		else:
			_nudge("fly", Story.D_FLY, 5.0, 7.0)
		if at.y > BlendaRig.JAR_AT and blenda.gap() < 3.6 and at.y < BlendaRig.RIM + 1.0:  # he went in himself
			duo.let_go()
			hero.velocity = Vector3(-9.0, 14.0, 3.0)
		return
	_point_at_item(_hot_ones, Story.MARK_CHILI)
	if blenda.state == Blenda.State.SPIT:
		_tell("lumps", Story.D_LUMPS, 3.0, 2)
	_nudge("hot one", Story.D_CHILI, 5.0, 9.0)


## When it gets tight, somebody drops a lime. There were six of them.
func _mercy_lime(delta: float, at: Vector3) -> void:
	_mercy -= delta
	if _mercy > 0.0 or hero.freshness > 42.0 or get_tree().get_nodes_in_group("limes").size() > 3:
		return
	_mercy = 15.0
	Lime.drop(self, hero, Vector3(clampf(at.x + randf_range(-3, 3), 72.0, 102.0), 8.0, clampf(at.z + randf_range(-3, 3), -11.0, 11.0)))


## Over the edge. It is a long way down, and somebody always catches him.
func _fell() -> void:
	if _falling or _busy:
		return
	_falling = true
	Stats.add("falls")
	hero.controllable = false
	Sfx.play("whoosh", 0.8, 0.8)
	await hud.fade(true, 0.22)
	hero.place(counter.last_safe, EAST)
	if not _gone:
		duo.other.appear(counter.last_safe + Vector3(-1.0, 0.05, -1.6 if counter.last_safe.z > 6.0 else 1.6), Vector3.ZERO)
	eye.snap()
	hero.controllable = true
	hud.fade(false, 0.25)
	_falling = false
	_tell("fell", Story.FELL.pick_random(), 2.0, 3)


func _show_pocket() -> void:
	hud.tags = []
	if duo.hero == null:
		return
	var next := duo.nearest
	if next is PocketItem and hero.controllable and stage == Stage.PLAY and not _gone:
		var names := {"Ice cube": Story.MARK_ICE, "Chili": Story.MARK_CHILI, "Salt": Story.MARK_SALT}
		hud.tags = [[next.global_position + Vector3.UP * 1.2, "{swap} " + tr(names.get((next as PocketItem).title, "")), true]]
		hud.exit_point = Vector3.INF


func _process(delta: float) -> void:
	super(delta)
	var at := hero.global_position
	if counter.visible and (bread == null or not bread.active):
		counter.follow(at if eye.active else eye.camera.global_position - eye.camera.global_basis.z * 8.0, delta)
		counter.mom_x = mom.global_position.x if mom.visible else INF
		counter.mom_hand = mom.palm_place(Cook.EAST) if mom.visible and (mom.fishing or _handing) else Vector3.INF
	if chopper.state in [Chopper.State.CHOP, Chopper.State.WAIT, Chopper.State.BACK, Chopper.State.TURN, Chopper.State.PUSH]:
		mom.goes_to = chopper.x + 4.0
	_hold_the_manual()
	if stage != Stage.PLAY or (bread and bread.active):
		hud.tags = []
		return
	_onion_eyes(delta)
	_follow_steps(delta)
	_show_pocket()
	if hero.is_on_floor() and hero.controllable and at.y > -0.3 and at.z < 12.4 and at.z > -12.8 and not counter.in_sink(at) and step != Step.AIM:
		if not (at.x > 28.0 and at.x < 56.0):
			counter.last_safe = at + Vector3.UP * 0.05
	if at.y < -3.6 and not counter.in_sink(at) and step < Step.AIM:
		_fell()
