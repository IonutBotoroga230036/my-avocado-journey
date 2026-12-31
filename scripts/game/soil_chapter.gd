class_name SoilChapter
extends Game
## Chapter 7, the last one. The same night, at the bottom of the garden.
##
## Whoever tells this story was in bed, so he has to make it up, and that is why it looks like one of his
## drawings: the ground is cut open and one can see him from the side. He is brown and slow, and there is
## nothing left that he could throw, shoot or ride on. He has a teaspoon. He digs.
##
## Nobody can lose in here. The bar that says how fresh he still is has gone: it does not matter any more.
## Everything else in this game was practice for the last thing that happens in this one, and for that
## there is no button.

## Checkpoints. Restarting begins at the last one.
enum { IN_THE_RAIN, IN_THE_HEAP, IN_THE_DARK, THE_ROAD, THE_BOTTOM, THE_MORNING }

## What he is doing right now.
enum Step { NOTHING, WALK, DIG, MEET, DOWN, DARK, FIND, RIDE, SLIDE, PLACE, SIT, HANDS, GONE }

const RIGHT := -PI * 0.5
const LEFT := PI * 0.5
const DROPS_FROM := -47.0  ## big ones fall between here and the heap

@onready var ground: Underground = $Level

var step := Step.NOTHING
var digger: Digger
var side: SideEye
var films: SoilFilms
var worm: Worm
var lemon: Node3D
var coat: Coat
var called := 0

var _tried := 0.0
var _busy := false
var _call := 0.0
var _wave := -1.0  ## how far its answer has come, or -1
var _drops: Array[Dictionary] = []
var _next_drop := 1.0
var _thunder := 5.0
var _met := {}
var _patter: AudioStreamPlayer


func _setup() -> void:
	number = 7
	VoxelBody.lowest = Earth.LOW - 4.0
	eye.camera.far = 1200.0
	for what: String in ["bow", "dash", "throw", "slam", "call", "double", "climb"]:
		hero.can[what] = false
	hero.model.has_bow = false
	hero.model.crack_seed()
	hero.model.take_spoon()
	seed_body.crack()
	hero.browning = 0.0
	hud.seed_matters = false
	hud.bare = true
	await Loading.breath()
	digger = Digger.new()
	digger.earth = ground.earth
	digger.ground = ground
	digger.give(hero)
	digger.burnt.connect(_too_hot)
	digger.struck.connect(func(_at: Vector2) -> void: _tell("stone", Story.Z_STONE, 3.0, 2))
	digger.refused.connect(func(up: bool) -> void:
		if up:
			_tell("up", Story.Z_NOT_UP, 3.0, 3)
		else:
			_tell("alone", Story.Z_GET_IN if step == Step.RIDE else Story.Z_NOT_ALONE, 3.0, 3))
	side = SideEye.new()
	side.eye = eye
	side.hero = hero
	side.ground = ground
	add_child(side)
	films = SoilFilms.new()
	films.game = self
	add_child(films)
	worm = Worm.new()
	worm.earth = ground.earth
	add_child(worm)
	worm.put(Vector2(-10.6, -3.2), Vector2(-1.0, -0.06), 0.4)  # behind the wall. Nobody knows about him yet
	await films.furnish()
	films.hide_things()
	await Loading.breath()
	_patter = AudioStreamPlayer.new()
	_patter.stream = Sfx._looping("rain")
	_patter.bus = "Effects"
	_patter.volume_db = -60.0
	add_child(_patter)
	_patter.play()
	Save.reached(7, checkpoint)


## Brown from top to bottom.
func _look_old() -> void:
	hero.model.set_brown(0.95)
	hero.model.calm = 0.12
	for mi: MeshInstance3D in hero.model.find_children("*", "MeshInstance3D", true, false):
		if mi != hero.model.belly_seed:
			mi.layers = Underground.HE


func _open() -> void:
	stage = Stage.OPENING
	_look_old()
	Sfx.tune("music_rain")
	await films.opening()
	films.finish()
	_again()


func _again() -> void:
	hud.card([], 0.0)
	stage = Stage.PLAY
	hud.fighting = true
	hud.reset_bars()
	Sfx.hurry(1.0)
	_look_old()
	_has_the_seed(true)
	match checkpoint:
		IN_THE_HEAP:
			ground.set_mood("heap", 0.0)
			Sfx.tune("music_soil")
			films.dig_in()
			_start_at(Vector2(-25.6, -1.9), true, Step.MEET)
		IN_THE_DARK:
			_begin_dark()
		THE_ROAD:
			ground.set_mood("deep", 0.0)
			Sfx.tune("music_soil")
			coat.visible = true
			coat.lie_down(films.coat_place(), -0.35)
			_start_at(films.coat_place() + Vector2(2.6, 0.2), false, Step.RIDE)
		THE_BOTTOM:
			ground.set_mood("bottom", 0.0)
			Sfx.tune("music_down_there")
			_start_at(Vector2(-28.6, Underground.FLOOR), false, Step.PLACE)
			coat.visible = true
			coat.carry(hero)
		THE_MORNING:
			_the_next_morning()
		_:
			ground.set_mood("rain", 0.0)
			Sfx.tune("music_rain")
			_start_at(Vector2(Underground.START.x, 0.05), true, Step.WALK)


func _has_the_seed(yes: bool) -> void:
	hero.has_seed = yes
	hero.model.has_seed = yes
	hero.model.panic = false
	if yes:
		seed_body.hold()
		seed_body.visible = false
	# It shines a little. Without it there is only what is left when one gets used to the dark.
	ground.belly.visible = true
	ground.belly.light_color = Color(0.78, 1.0, 0.45) if yes else Color(0.62, 0.74, 1.0)
	ground.belly.light_energy = 1.3 if yes else 1.8


func _start_at(at: Vector2, right: bool, first: Step) -> void:
	hero.place(Vector3(at.x, at.y + 0.03, Earth.WALK), RIGHT if right else LEFT)
	digger.face(right)
	digger.put_away()
	hero._facing = digger._yaw()
	side.follow = Vector3.INF
	side.start(true)
	hud.cinema(false)
	_skip = false
	hero.controllable = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_go(first)


func _reach(which: int) -> void:
	if which <= checkpoint:
		return
	checkpoint = which
	Save.reached(7, which)


func at_() -> Vector2:
	return Vector2(hero.global_position.x, hero.global_position.y)


# --- down through the heap ------------------------------------------------------------------------------------

func _too_hot() -> void:
	Stats.add("hurt")
	_tell("hot", Story.Z_HOT, 4.0, 2)
	if _met.has("worm"):
		_remark(Story.HUMUS, Story.HUMUS_HOT if int(_told.get("ouch", 0)) == 0 else Story.HUMUS_MORE[1][0], worm, 14.0)
		_told["ouch"] = 1


func _meet_the_worm() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.somebody_lives_here, false)
	_busy = false
	_met["worm"] = true
	stage = Stage.PLAY
	hero.controllable = true
	_go(Step.DOWN)


func _the_last_line() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.the_last_line_on_the_list, false)
	_busy = false
	stage = Stage.PLAY
	_reach(IN_THE_DARK)
	_begin_dark()
	hud.fade(false, 1.6, Color.BLACK)


# --- in the dark -----------------------------------------------------------------------------------------------

func _begin_dark() -> void:
	ground.set_mood("dark", 0.0)
	Sfx.tune("music_dark")
	films.after_the_landslide()
	digger.top = -30.5
	_has_the_seed(false)
	seed_body.visible = false
	coat.visible = true
	coat.with_seed = true
	coat.cover(films.coat_place())
	_start_at(Underground.FELL, false, Step.DARK)
	_chat("", Story.R_DARK)
	called = 0


## He calls it, as always. It can't come, but it can hear him.
func _listen(delta: float) -> void:
	if _wave < 0.0 and Input.is_action_pressed("call") and hero.controllable and hero.is_on_floor():
		_call = minf(_call + delta / 0.8, 1.0)
		if _call >= 1.0:
			_call = 0.0
			_it_answers()
	else:
		_call = maxf(_call - delta * 2.0, 0.0)
	hud.hold = _call


func _it_answers() -> void:
	called += 1
	Stats.add("called")
	Sfx.play("call")
	hero.model.squash(-0.15)
	_wave = 0.0
	side.far = 21.0
	if called == 1:
		_hush()
		_chat("", Story.R_ANSWER)
		_go(Step.FIND)


func _glow(delta: float) -> void:
	var from := Vector3(Underground.COAT.x, Underground.COAT.y + 0.9, 0.0)
	var look := ground.earth.look
	if _wave < 0.0:
		look.set_shader_parameter("call", Vector4(from.x, from.y, 7.0, 0.16 + 0.10 * sin(_tried * 2.2) if step in [Step.DARK, Step.FIND] else 0.0))
		return
	var before := _wave
	_wave += delta
	for beat: float in [0.55, 0.85, 1.75, 2.05]:
		if before < beat and _wave >= beat:
			Sfx.play("heart", 1.0, 1.0 if beat in [0.55, 1.75] else 0.9)
	var bright := exp(-pow((_wave - 0.95) * 1.7, 2.0)) + exp(-pow((_wave - 2.15) * 1.7, 2.0))
	look.set_shader_parameter("call", Vector4(from.x, from.y, 13.0, 0.2 + 1.5 * bright))
	look.set_shader_parameter("wave", Vector4(from.x, from.y, (_wave - 0.5) * 30.0, clampf(1.6 - _wave * 0.55, 0.0, 1.0)))
	if _wave > 3.0:
		_wave = -1.0
		side.far = 12.5
		look.set_shader_parameter("wave", Vector4.ZERO)


func _find(delta: float, at: Vector2) -> void:
	_listen(delta)
	if _wave >= 0.4:
		_point_at(Vector3(Underground.COAT.x, Underground.COAT.y + 1.2, Earth.WALK), Story.MARK_SEED)
	if at.distance_to(Underground.LEMON) < 5.0 and not _met.has("lemon"):
		_met["lemon"] = true
		_talk_to_the_lemon()
		return
	if at.distance_to(SoilFilms.BANANA) < 4.0 and _met.has("lemon") and not _met.has("banana") and not _talking:
		_met["banana"] = true
		_chat(Story.BANANA, Story.BANANA_BOTTOM)
	if at.distance_to(Underground.COAT) < 4.4:
		_his_coat()


func _talk_to_the_lemon() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.the_top_and_the_bottom, false)
	ground.set_mood("dark", 1.0)
	_busy = false
	stage = Stage.PLAY
	hero.controllable = true
	_go(Step.FIND)
	_chat(Story.LEMON, [Story.LEMON_MORE], lemon)


func _his_coat() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.he_always_caught_it, false)
	_busy = false
	stage = Stage.PLAY
	_reach(THE_ROAD)
	digger.top = INF
	hero.controllable = true
	_go(Step.RIDE)


# --- the worm's road -----------------------------------------------------------------------------------------------

func _off_they_go() -> void:
	if _busy:
		return
	_busy = true
	await films.down_the_road()
	films.sledge.stop()
	films.finish()
	_busy = false
	stage = Stage.PLAY
	_reach(THE_BOTTOM)
	_start_at(Vector2(-28.6, Underground.FLOOR), false, Step.PLACE)
	coat.visible = true
	coat.carry(hero)


# --- the bottom -------------------------------------------------------------------------------------------------------

func _put_it_down() -> void:
	if _busy:
		return
	_busy = true
	await _film(films.the_place_next_to_him, false)
	_busy = false
	stage = Stage.PLAY
	hero.controllable = true
	_go(Step.SIT)


func _sit_down() -> void:
	if _busy:
		return
	_busy = true
	_go(Step.HANDS)
	hud.exit_point = Vector3.INF
	await films.with_both_hands()
	await films.let_go()
	_busy = false
	_reach(THE_MORNING)
	_the_next_morning()


func _the_next_morning() -> void:
	stage = Stage.LEAVING
	hero.controllable = false
	hud.fighting = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_count()
	stage = Stage.DONE
	_clean_up()
	Loading.go(get_tree(), "res://scenes/ending.tscn", 0, false, true, true)


# --- rain -----------------------------------------------------------------------------------------------------------------

## At his size every drop is a bucket.
func _weather(delta: float) -> void:
	_thunder -= delta
	if _thunder < 0.0:
		_thunder = randf_range(7.0, 14.0)
		ground.lightning(randf_range(0.6, 1.0))
		await get_tree().create_timer(randf_range(0.5, 1.6), false).timeout
		Sfx.play("thunder", randf_range(0.4, 0.8), randf_range(0.85, 1.1))
	_next_drop -= delta
	if _next_drop < 0.0 and stage == Stage.PLAY and hero.global_position.y > -0.6:
		_next_drop = randf_range(0.5, 1.1)
		var x := hero.global_position.x + randf_range(-7.0, 9.0)
		if x > DROPS_FROM and x < Underground.BIN.x - 1.0:
			var mi := _big_drop()
			mi.global_position = Vector3(x, 26.0, Earth.WALK + randf_range(-0.6, 0.6))
			_drops.append({"node": mi, "fast": 0.0})


func _big_drop() -> MeshInstance3D:
	var drop := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.5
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
	return drop


func _fall_of_drops(delta: float) -> void:
	for d: Dictionary in _drops.duplicate():
		var mi: Node3D = d.node
		d.fast = minf(float(d.fast) + 50.0 * delta, 38.0)
		mi.global_position.y -= float(d.fast) * delta
		var at := mi.global_position
		if at.y > 0.4:
			continue
		Debris.puff(Vector3(at.x, 0.2, at.z), Color("bcdcec"), 11, 0.14, 4.5, Vector3.UP * 5.0)
		Sfx.play_at("drip", at, 0.7, 0.7)
		var away := hero.global_position.x - at.x
		if absf(away) < 1.2 and stage == Stage.PLAY and hero.global_position.y > -1.0:
			hero.velocity.x += signf(away) * 6.0
			hero.model.squash(0.25)
			hero.model.set_mood(HeroModel.Mood.EFFORT, 0.5)
		_drops.erase(d)
		mi.queue_free()


## One hears it down there for quite a while. And then not any more.
func _hear_the_rain() -> void:
	var high := side.eye.camera.global_position.y
	var loud := 0.34 * ground.rain * clampf(1.0 + (high - 2.0) / 34.0, 0.05, 1.0)
	if high < -46.0:
		loud = 0.0
	_patter.volume_db = linear_to_db(clampf(loud, 0.0001, 1.0))


# --- one step after the other -----------------------------------------------------------------------------------------------

func _go(next: Step) -> void:
	step = next
	_tried = 0.0
	hud.exit_point = Vector3.INF
	side.far = {Step.WALK: 15.0, Step.DIG: 13.5, Step.DARK: 12.5, Step.FIND: 12.5, Step.PLACE: 13.0, Step.SIT: 11.5}.get(step, 13.5)
	digger.bottom = -56.0 if step in [Step.DARK, Step.FIND, Step.RIDE] else -INF
	side.above = 0.22 if step in [Step.PLACE, Step.SIT] else 0.055
	digger.may_dig = step in [Step.WALK, Step.DIG, Step.MEET, Step.DOWN, Step.DARK, Step.FIND, Step.RIDE]
	match step:
		Step.WALK, Step.DIG: hud.task = Story.TASK_ARROW
		Step.MEET, Step.DOWN: hud.task = Story.TASK_DOWN
		Step.DARK, Step.FIND: hud.task = Story.TASK_DARK
		Step.PLACE: hud.task = Story.TASK_PLACE
		_: hud.task = ""


func _point_at(at: Vector3, label: String) -> void:
	hud.exit_point = at
	hud.exit_label = label


func _nudge(key: String, text: String, seconds := 5.0, again := 14.0) -> void:
	if int(_told.get(key, 0)) == 0 or (_tried > again and not hud._hint_time > 0.0):
		_told[key] = int(_told.get(key, 0)) + 1
		_tried = 0.0
		hud.hint(text, seconds)


## `black`: a cut before he can play again.
func _film(what: Callable, black := true) -> void:
	stage = Stage.OPENING
	_hush()
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	digger.put_away()
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.hold = 0.0
	await what.call()
	if black:
		await hud.fade(true, 0.2)
	films.finish()
	side.start(black)
	hud.cinema(false)
	_skip = false
	if black:
		hud.fade(false, 0.3)
	hud.fighting = true


func _follow_steps(delta: float) -> void:
	_tried += delta
	var at := at_()
	hud.exit_point = Vector3.INF
	if step in [Step.WALK, Step.DIG] and at.y < -1.5 and int(_told.get("inside", 0)) == 0:
		_told["inside"] = 1
		ground.set_mood("heap", 2.0)
		Sfx.tune("music_soil")
	films.gate.collision_layer = Earth.LAYER if step < Step.SLIDE else 0
	if step in [Step.DARK, Step.FIND, Step.RIDE] and at.y < -50.0 and at.x > films.gate.position.x - 2.2:
		_tell("alone", Story.Z_GET_IN if step == Step.RIDE else Story.Z_NOT_ALONE, 3.0, 3)
	match step:
		Step.WALK:
			_nudge("walk", Story.L_MOVE, 5.0, 8.0)
			_point_at(Vector3(Underground.ARROW.x, 1.6, Earth.WALK), Story.MARK_HERE)
			if at.x > Underground.ARROW.x - 5.5:
				_go(Step.DIG)
		Step.DIG:
			if at.y > -2.4:
				_point_at(Vector3(Underground.ARROW.x + 0.4, -1.6, Earth.WALK), Story.MARK_DOWN)
			_nudge("dig", Story.Z_DIG, 9.0, 7.0)
			if float(Stats.now.get("dug", 0.0)) > 1.0:
				_nudge("way", Story.Z_WAY, 7.0, 8.0)
			if at.x > -25.4 and at.y < -0.4:
				_reach(IN_THE_HEAP)
				_go(Step.MEET)
		Step.MEET:
			_nudge("way", Story.Z_WAY, 6.0, 9.0)
			if at.distance_to(Underground.HOME) < 5.4 or at.x > Underground.HOME.x:
				_meet_the_worm()
		Step.DOWN:
			if at.y > 9.0 and at.distance_to(Vector2(worm.nose_at())) < 7.0 and not _met.has("top"):
				_met["top"] = true
				_chat(Story.HUMUS, Story.HUMUS_MORE[0], worm)
			var to := Underground.REST if at.x > 5.0 else Vector2(9.0, -9.0)
			_point_at(Vector3(to.x, to.y + 1.2, Earth.WALK), Story.MARK_DOWN)
			_nudge("way2", Story.Z_WAY, 5.0, 16.0)
			if at.y < -11.0 and not _told.has("deep"):
				_told["deep"] = 1
				ground.set_mood("deep", 3.0)
			if at.distance_to(Underground.REST) < 3.6 or at.y < -17.5:
				_the_last_line()
		Step.DARK:
			_listen(delta)
			_nudge("call", Story.Z_CALL, 9.0, 6.0)
		Step.FIND:
			if not _talking:
				_nudge("glow", Story.Z_GLOW, 6.0, 40.0)
			_find(delta, at)
		Step.RIDE:
			_point_at(coat.global_position + Vector3.UP * 1.7, "")
			if at.distance_to(Vector2(coat.global_position.x, coat.global_position.y)) < 3.4:
				_nudge("in", Story.Z_GET_IN, 8.0, 6.0)
				digger.may_dig = false
				if Input.is_action_just_pressed("use") or Input.is_action_just_pressed("swap"):
					_off_they_go()
			else:
				digger.may_dig = true
		Step.PLACE:
			var there := Vector2(Underground.HOLE + 2.35, Underground.FLOOR)
			_point_at(Vector3(there.x, there.y + 1.6, Earth.WALK), Story.MARK_HERE)
			if absf(at.x - there.x) < 2.2:
				_nudge("coat", Story.Z_COAT, 8.0, 6.0)
				if Input.is_action_just_pressed("swap") or Input.is_action_just_pressed("use"):
					_put_it_down()
		Step.SIT:
			var there := Vector2(Underground.HOLE - 2.35, Underground.FLOOR)
			_point_at(Vector3(there.x, there.y + 1.6, Earth.WALK), "")
			_nudge("sit", Story.Z_SIT, 6.0, 9.0)
			if absf(at.x - there.x) < 0.7:
				_sit_down()


func _process(delta: float) -> void:
	super(delta)
	if get_tree().paused:
		return
	hero.model.set_brown(0.95)  # nothing in here makes him any fresher
	_hear_the_rain()
	_glow(delta)
	if ground.rain > 0.1 and hero.global_position.y > -14.0:
		_weather(delta)
	_fall_of_drops(delta)
	if stage != Stage.PLAY:
		return
	if hero.global_position.y < Earth.LOW:
		hero.place(Vector3(Underground.HOLE, Underground.FLOOR + 1.0, Earth.WALK), LEFT)
	_follow_steps(delta)


func _say(text: String, who := "") -> void:
	super(text, who)
	worm.talking = clampf(_line_left - 1.0, 0.6, 4.0) if who == Story.HUMUS else 0.0


## Nobody loses in here.
func _lose() -> void:
	hero.revive(20.0)
	hero.controllable = true


func _after_the_end() -> void:
	pass
