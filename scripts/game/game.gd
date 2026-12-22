class_name Game
extends Node3D
## Runs the show: title, opening scene, the fight, the way out, and starting over.

enum Stage { TITLE, INTRO, FIGHT, WON, LEAVING, LOST, DONE }

static var retry := false  ## skip the title and opening after a defeat

@onready var kitchen: Kitchen = $Kitchen
@onready var hero: Avocado = $Avocado
@onready var cat: Cat = $Cat
@onready var seed_body: Seed = $Seed
@onready var eye: CameraRig = $CameraRig
@onready var hud: Hud = $Hud

var stage := Stage.TITLE
var played := 0.0

var _skip := false
var _shot: Tween
var _told := {}
var _mercy := 12.0
var _slow := false


func _ready() -> void:
	add_to_group("game")
	eye.add_to_group("camera_shaker")
	Controls.setup()
	Engine.time_scale = 1.0
	hero.seed_body = seed_body
	hero.camera_rig = eye
	eye.target = hero
	cat.kitchen = kitchen
	cat.hero = hero
	cat.seed_body = seed_body
	hud.hero = hero
	hud.seed_body = seed_body
	hud.cat = cat
	kitchen.loot_dropped.connect(func(_what: String, at: Vector3) -> void: Lime.drop.call_deferred(self, hero, at))
	_listen()
	if retry:
		retry = false
		_begin_fight()
		hud.fade(false, 0.5)
	else:
		_title()


func _listen() -> void:
	hero.browned.connect(_lose)
	hero.seed_lost.connect(func() -> void:
		hud.hurt_flash()
		_tell("lost", Story.LOST, 5.0, 2))
	hero.slammed.connect(func() -> void: cat.hit_by_slam(hero.global_position))
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 45.0:
			_tell("fresh", Story.FRESH, 6.0, 1))
	cat.fell_asleep.connect(_win)
	cat.pounce_coming.connect(func() -> void: _tell("bait", Story.BAIT, 3.2, 3))
	cat.got_dizzy.connect(func() -> void: _tell("dizzy", Story.DIZZY, 4.0, 3))
	cat.got_tired.connect(func() -> void: _tell("tired", Story.TIRED, 3.0, 2))
	cat.stole_seed.connect(func() -> void: _tell("stolen", Story.STOLEN, 5.0, 3))
	cat.dropped_seed.connect(func() -> void: _tell("dropped", Story.DROPPED, 2.5, 4))
	cat.phase_changed.connect(func(p: int) -> void: hud.hint(Story.PHASE_2 if p == 2 else Story.PHASE_3, 3.0))


## Shows a hint, but only the first few times. Nobody likes being told twice.
func _tell(key: String, text: String, seconds: float, times: int) -> void:
	if stage != Stage.FIGHT or int(_told.get(key, 0)) >= times:
		return
	_told[key] = int(_told.get(key, 0)) + 1
	hud.hint(text, seconds)


# --- title and opening ---------------------------------------------------------------

func _place_actors() -> void:
	hero.global_position = Vector3(-11.4, 0.92, -8.3)
	hero.model.rotation.y = PI
	hero._facing = PI
	hero.velocity = Vector3.ZERO
	hero.reset_physics_interpolation()
	cat.global_position = Vector3(-10.4, 0.55, 8.3)
	cat.rotation.y = -0.65
	cat.rig.curl = 1.0
	cat.rig.height = 0.95
	cat.rig.eyes_open = 0.0
	cat.rig.tail_lift = 0.0
	for i in 40:
		cat.rig.step(0.05)
	cat.reset_physics_interpolation()


func _camera(from: Vector3, look: Vector3, fov := 50.0) -> void:
	if _shot:
		_shot.kill()
	eye.active = false
	eye.camera.fov = fov
	eye.camera.look_at_from_position(from, look)


func _glide(from: Vector3, look: Vector3, seconds: float, fov := 50.0) -> void:
	if _shot:
		_shot.kill()
	eye.active = false
	var a := eye.camera.global_transform
	var b := Transform3D(Basis.IDENTITY, from).looking_at(look)
	var f := eye.camera.fov
	_shot = create_tween()
	_shot.tween_method(func(k: float) -> void:
		eye.camera.global_transform = a.interpolate_with(b, k)
		eye.camera.fov = lerpf(f, fov, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _title() -> void:
	stage = Stage.TITLE
	_place_actors()
	_camera(Vector3(-8.7, 1.5, -2.9), Vector3(-11.3, 2.35, -8.3), 44.0)
	_glide(Vector3(-9.9, 1.8, -3.2), Vector3(-11.35, 2.3, -8.3), 16.0, 44.0)
	hud.title([Story.TITLE, Story.CHAPTER, Story.PRESS_KEY])
	Sfx.music(true)
	hud.fade(false, 1.2)


## Waits, unless the player wants to get on with it.
func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _intro() -> void:
	stage = Stage.INTRO
	_skip = false
	hud.title([])
	hud.cinema(true)
	Sfx.play("ui")
	Sfx.music(false)
	_glide(Vector3(-10.2, 1.9, -4.9), Vector3(-11.4, 1.85, -8.3), 3.0, 42.0)
	await _wait(0.6)
	hud.say(Story.WAKE)
	await _wait(3.2)
	if not _skip:
		hud.say(Story.PURPOSE)
		_glide(Vector3(-11.0, 1.7, -5.9), Vector3(-11.4, 1.75, -8.3), 3.2, 36.0)
	await _wait(4.2)
	if not _skip:
		hud.say("")
		hero.model.squash(0.35)
		Sfx.play("lose_seed")
		hero.has_seed = false
		hero.model.has_seed = false
		await _wait(0.12)
		hero.model.panic = true
		await _roll_away()
	if not _skip:
		await _cat_wakes()
	await _cut_to_fight()


func _roll_away() -> void:
	seed_body.state = Seed.State.STOLEN  # moved by hand, no physics
	seed_body.carrier = null
	seed_body.visible = true
	var path := Curve3D.new()
	for p: Array in [[Vector3(-11.4, 1.9, -7.7), Vector3(0, 0.9, 1.0)], [Vector3(-10.9, 0.3, -5.9), Vector3(0.3, -0.4, 0.8)], [Vector3(-10.0, 0.85, -4.6), Vector3(0.6, 0, 0.7)],
			[Vector3(-8.9, 0.3, -3.2), Vector3(0.7, -0.2, 1.0)], [Vector3(-6.7, 0.3, 0.6), Vector3(0.2, 0, 2.0)], [Vector3(-6.9, 0.3, 4.4), Vector3(-0.4, 0, 1.0)], [Vector3(-7.5, 0.3, 5.9), Vector3(-0.2, 0, 0.3)]]:
		path.add_point(p[0], -(p[1] as Vector3), p[1])
	var length := path.get_baked_length()
	var t := 0.0
	var hud_said := false
	_camera(Vector3(-8.6, 1.3, -2.4), Vector3(-11.2, 1.5, -7.6), 50.0)
	while t < 1.0 and not _skip:
		await get_tree().physics_frame
		t = minf(t + get_physics_process_delta_time() / 3.1, 1.0)
		var k := 1.0 - pow(1.0 - t, 1.7)
		var before := seed_body.global_position
		seed_body.global_position = path.sample_baked(k * length)
		var moved := seed_body.global_position - before
		if t < 0.03:
			seed_body.reset_physics_interpolation()
		elif moved.length() > 0.001:
			var roll := Vector3.UP.cross(moved.normalized())
			if roll.length() > 0.01:
				seed_body.global_basis = Basis(roll.normalized(), moved.length() / Seed.RADIUS) * seed_body.global_basis
		if not hud_said and t > 0.10:
			hud_said = true
			hud.say(Story.OOPS)
		if t > 0.22:
			var at := seed_body.global_position
			var want := Transform3D(Basis.IDENTITY, at + Vector3(2.6, 1.5, -3.4)).looking_at(at + Vector3(-0.6, 0.3, 1.5))
			eye.camera.global_transform = eye.camera.global_transform.interpolate_with(want, 0.075)
	Sfx.play_at("seed_hit", seed_body.global_position, 1.0)


func _cat_wakes() -> void:
	hud.say("")
	_camera(Vector3(-5.2, 1.0, 3.2), Vector3(-9.0, 1.7, 7.4), 44.0)
	await _wait(1.0)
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
	_glide(Vector3(-5.7, 1.1, 3.9), Vector3(-8.6, 2.9, 7.0), 1.5, 40.0)
	await _wait(0.9)
	cat.rig.pupils = 1.0
	cat.rig.head_tilt = 0.4
	cat.rig.tail_lift = 0.9
	Sfx.play_at("meow", cat.global_position, 1.0)
	hud.boss_card(2.2)
	await _wait(2.3)


func _cut_to_fight() -> void:
	await hud.fade(true, 0.18)
	_begin_fight()
	hud.fade(false, 0.3)


# --- the fight ----------------------------------------------------------------------

func _begin_fight() -> void:
	if _shot:
		_shot.kill()
	hud.title([])
	hud.card([], 0.0)
	hud.cinema(false)
	stage = Stage.FIGHT
	hero.global_position = Vector3(-9.3, 0.05, -4.3)
	hero._facing = PI * 1.07
	hero.reset_physics_interpolation()
	hero.has_seed = false
	hero.model.has_seed = false
	hero.model.panic = true
	hero.controllable = true
	cat.global_position = Vector3(-7.0, 0.0, 6.4)
	cat.rotation.y = -0.9
	cat.rig.curl = 0.0
	cat.rig.look_at_point = Vector3.INF
	cat.reset_physics_interpolation()
	cat.start_fight()
	eye.active = true
	eye.yaw = PI * 1.07
	eye.pitch = -0.2
	eye.snap()
	hud.fighting = true
	hud.reset_bars()
	hud.hint(Story.GET_SEED, 3.0)
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		if seed_body.state == Seed.State.STOLEN:
			hud.hint(Story.STOLEN, 5.0))
	hud.toggle_help(true)
	get_tree().create_timer(7.5).timeout.connect(hud.toggle_help.bind(false))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.purr(false)
	Sfx.music(true)


func _process(delta: float) -> void:
	if hero.global_position.y < -4.0:  # should never happen, but nobody likes falling forever
		hero.global_position = kitchen.nearest_walkable(Vector3.ZERO) + Vector3.UP
		hero.velocity = Vector3.ZERO
	if stage == Stage.FIGHT:
		played += delta
		_mercy -= delta
		if hero.freshness < 28.0 and _mercy <= 0.0:
			# Nearly brown and nothing in sight: a lime rolls out of the fridge.
			_mercy = 24.0
			if get_tree().get_nodes_in_group("limes").is_empty():
				Lime.drop(self, hero, kitchen.nearest_walkable(hero.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))) + Vector3.UP * 3.0)
		if not hero.has_seed and seed_body.is_loose() and seed_body.global_position.y > 3.6 and seed_body.since_thrown > 4.0:
			_tell("call", Story.CALL, 5.0, 2)
	elif stage == Stage.WON:
		var gap := Vector2(hero.global_position.x - kitchen.flap_place.x, hero.global_position.z - kitchen.flap_place.z).length()
		if gap < 2.2:
			if hero.has_seed:
				_leave()
			elif not _told.has("need"):
				_told["need"] = 1
				hud.hint(Story.NEED_SEED, 3.0)


## A few frames of near-freeze, so big hits feel big.
func hit_stop(seconds: float) -> void:
	if _slow:
		return
	_slow = true
	Engine.time_scale = 0.06
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_slow = false


func _win() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.WON
	hero.browning = 0.0
	Sfx.music(false)
	Sfx.play("win")
	hud.hint(Story.ASLEEP, 2.5)
	await get_tree().create_timer(2.6).timeout
	kitchen.open_flap()
	hud.exit_point = kitchen.flap_place + Vector3.UP * 2.4
	hud.hint(Story.LEAVE, 6.0)


func _leave() -> void:
	stage = Stage.LEAVING
	hero.controllable = false
	hud.fighting = false
	hud.exit_point = Vector3.INF
	hud.clear_hint()
	hud.toggle_help(false)
	hud.cinema(true)
	var door := kitchen.flap_place
	_glide(door + Vector3(-3.4, 2.2, -5.6), door + Vector3(0, 1.0, 0), 1.0, 46.0)
	hero._facing = PI
	hero.collision_mask = 0
	var t := create_tween()
	t.tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z - 1.4), 0.7)
	t.tween_callback(func() -> void: hero.model.squash(-0.2))
	t.tween_property(hero, "global_position", Vector3(door.x, 0.02, door.z + 1.2), 1.4)
	hero.set_physics_process(false)
	hero.model.move(2.4, true)
	hero.model.rotation.y = PI
	await get_tree().create_timer(1.5).timeout
	await hud.fade(true, 1.2, Color(1.0, 0.97, 0.86))
	stage = Stage.DONE
	Sfx.purr(false)
	Sfx.play("heal")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.cinema(false)
	var clock := "%d:%02d" % [int(played) / 60, int(played) % 60]
	hud.card([Story.DONE, Story.DONE_LINE, "", Story.MOM.format({"count": _pretty(VoxelBody.destroyed_total)}), "Time %s     Freshness %d%%" % [clock, roundi(hero.freshness)], "", Story.NEXT + "     (R to play again)"], 0.0, true)


func _pretty(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


func _lose() -> void:
	if stage != Stage.FIGHT:
		return
	stage = Stage.LOST
	hud.fighting = false
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	await get_tree().create_timer(1.3, true, false, true).timeout
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.card([Story.BROWN, Story.BROWN_LINE, "", Story.AGAIN], 0.6)


func _restart(skip_opening: bool) -> void:
	retry = skip_opening
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sfx.purr(false)
	VoxelBody.forget_everything()
	Debris.clear()
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton)
	if not pressed:
		return
	if event.is_action("mute"):
		hud.hint("Music on" if Sfx.toggle_music() else "Music off", 1.2)
		return
	match stage:
		Stage.TITLE:
			_intro()
			return
		Stage.INTRO:
			_skip = true
			return
	if event.is_action("restart"):
		_restart(stage != Stage.DONE)
	elif event.is_action("help"):
		hud.toggle_help(not hud._help)
	elif event.is_action("pause") and stage in [Stage.FIGHT, Stage.WON]:
		_pause(not get_tree().paused)
	elif get_tree().paused and event is InputEventMouseButton:
		_pause(false)
	elif event.is_action("accept") and stage in [Stage.LOST, Stage.DONE]:
		_restart(stage == Stage.LOST)


func _pause(on: bool) -> void:
	get_tree().paused = on
	hud.toggle_help(on)
	var lines: Array[String] = []
	if on:
		lines = ["PAUSED", "click or press Esc to go on"]
	hud.card(lines, 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and stage == Stage.FIGHT and not get_tree().paused:
		_pause(true)
