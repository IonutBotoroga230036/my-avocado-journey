class_name Game
extends Node3D
## What all chapters share: the actors, camera shots, hints, pausing, losing and starting over.
## A chapter extends this and fills in _open(), _again() and whatever happens in between.

signal _never

enum Stage { OPENING, PLAY, WON, LEAVING, LOST, DONE }

const SKIP_TIME := 0.9  ## how long the skip button has to be held

static var retry := false  ## start in the action, without the opening
static var checkpoint := 0  ## where to start again, chapters decide what the number means
static var overripe := false  ## one life and no lime, from the fridge to the garden
static var clock := 0.0  ## how long this overripe run has taken so far
static var rot := 100.0  ## how fresh he still was at the end of the last chapter

@onready var level: Level = $Level
@onready var hero: Avocado = $Avocado
@onready var seed_body: Seed = $Seed
@onready var eye: CameraRig = $CameraRig
@onready var hud: Hud = $Hud

var menu: MenuUi
var stage := Stage.OPENING
var played := 0.0

var number := 0  ## which chapter this is, set by the chapter itself
var receipt: Receipt

var _skip := false  ## the player held the skip button: every wait in this film ends right away
var _armed := false  ## the skip button was pressed during this film, not before
var _hold := 0.0
var _line_left := 0.0  ## seconds until the last line has been on screen long enough
var _shot: Tween
var _talk := 0  ## goes up with every conversation, so an old one knows that it is over
var _talking := false
var _speaking: Node3D  ## who talks, if it is somebody one can see
var _queue: Array[int] = []  ## whoever wants to say something takes a number
var _numbers := 0
var _remark_wait := 0.0
var _lens: CameraAttributesPractical
var _told := {}
var _slow := false


func _ready() -> void:
	add_to_group("game")
	eye.add_to_group("camera_shaker")
	Controls.setup()
	Engine.time_scale = 1.0
	VoxelBody.most_loose = 70
	VoxelBody.lowest = -12.0
	set_process(false)  # nothing happens in here before the room is ready
	set_process_unhandled_input(false)
	await level.wait_until_built()
	await Loading.breath(0.95)
	hero.seed_body = seed_body
	hero.camera_rig = eye
	seed_body.level = level
	eye.target = hero
	eye.level = level
	hud.hero = hero
	hud.seed_body = seed_body
	menu = MenuUi.new()
	add_child(menu)
	menu.picked.connect(_on_menu)
	level.loot_dropped.connect(func(_what: String, at: Vector3) -> void: Lime.drop.call_deferred(self, hero, at))
	hero.browned.connect(_lose)
	hero.seed_lost.connect(hud.hurt_flash)
	hero.seed_lost.connect(Playtest.write.bind("lost the seed"))
	hero.bow.empty.connect(func() -> void:
		hud.no_toothpicks()
		_tell("empty", Story.NO_TOOTHPICKS, 4.0, 2))
	await _setup()
	if Stats.chapter != number:  # started straight from the editor
		Stats.begin(number)
	Playtest.write("chapter", "%d from %d%s" % [number, checkpoint, " overripe" if overripe else ""])
	# He does not get any younger: every chapter takes a bit off the top.
	hero.best_freshness = 100.0 if overripe else float((Story.CHAPTERS[number - 1] as Dictionary).get("best", 100.0))
	hero.start_with(rot if overripe else 100.0)
	await Loading.over()
	set_process(true)
	set_process_unhandled_input(true)
	if retry:
		retry = false
		_again()
		hud.fade(false, 0.5)
	else:
		_open()


# --- a chapter fills these in -----------------------------------------------------

func _setup() -> void:
	await Loading.breath()


## Opening scene.
func _open() -> void:
	_again()


## Straight into the action, also after losing.
func _again() -> void:
	pass


# --- hints --------------------------------------------------------------------------

## Shows a hint, but only the first few times. Nobody likes being told twice.
func _tell(key: String, text: String, seconds: float, times := 1) -> void:
	if not stage in [Stage.PLAY, Stage.WON] or int(_told.get(key, 0)) >= times:
		return
	_told[key] = int(_told.get(key, 0)) + 1
	hud.hint(text, seconds)


# --- hidden stickers ------------------------------------------------------------------

## Hides one somewhere in this chapter. `inside` has to be broken open first.
func hide_sticker(look: String, at: Vector3, inside: VoxelBody = null) -> HiddenSticker:
	var s := HiddenSticker.hide_at(self, hero, look, at, inside)
	if s:
		s.found.connect(found_sticker)
	return s


## He found one, or earned one.
func found_sticker(look: String) -> void:
	if not Sticker.give(look, hero.model):
		return
	Sfx.play("sticker", 1.0)
	hud.sticker_card(look)


# --- camera shots -------------------------------------------------------------------

func _camera(from: Vector3, look: Vector3, fov := 50.0) -> void:
	if _shot:
		_shot.kill()
	eye.active = false
	eye.camera.fov = fov
	eye.camera.look_at_from_position(from, look)


## `roll` tilts the head: a quarter turn to the left is PI / 2.
func _glide(from: Vector3, look: Vector3, seconds: float, fov := 50.0, roll := 0.0) -> void:
	if _shot:
		_shot.kill()
	eye.active = false
	var a := eye.camera.global_transform
	var b := Transform3D(Basis.IDENTITY, from).looking_at(look)
	b = b.rotated_local(Vector3.BACK, roll)
	var f := eye.camera.fov
	_shot = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_shot.tween_method(func(k: float) -> void:
		eye.camera.global_transform = a.interpolate_with(b, k)
		eye.camera.fov = lerpf(f, fov, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Everything much further away than this gets a little soft, like in a real film. `near` does the
## same to what is closer than that. 0 makes everything sharp again.
func _focus(far: float, near := 0.0) -> void:
	if far <= 0.0 or int(Save.read("video", "quality")) < 1:
		eye.camera.attributes = null
		return
	if _lens == null:
		_lens = CameraAttributesPractical.new()
		_lens.dof_blur_far_enabled = true
		_lens.dof_blur_amount = 0.07
	_lens.dof_blur_far_distance = far * 1.35
	_lens.dof_blur_far_transition = far * 1.6
	_lens.dof_blur_near_enabled = near > 0.0
	_lens.dof_blur_near_distance = near
	_lens.dof_blur_near_transition = near * 0.7
	eye.camera.attributes = _lens


## Waits, unless the player skips the film.
func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip:
		await _frame()
		if not get_tree().paused:
			left -= get_process_delta_time()


## A line of text in a film. Follow it with _read() before showing the next one.
func _say(text: String, who := "") -> void:
	if who == "":
		hud.say("")  # the narrator has no name
		hud.say(text)
	else:
		hud.talk(who, text)
	_line_left = Story.reading_time(tr(text))


## Waits until everybody had enough time to read the last line, or until he says he is done.
func _read() -> void:
	hud.next_key = "jump"
	while _line_left > 0.0 and not _skip:
		await _frame()
	hud.next_key = ""


## Read it already? The first press shows the whole line, the second one goes on.
func _next_line() -> void:
	if hud.is_typing():
		hud.finish_typing()
		_line_left = minf(_line_left, 2.5)
	else:
		_line_left = 0.0


## Somebody talks while he does what he wants. One after the other: whoever comes too early waits
## for his turn, and nobody gets interrupted. The skip button brings the next line.
func _chat(who: String, lines: Array, node: Node3D = null) -> void:
	_numbers += 1
	var number_ := _numbers
	_queue.append(number_)
	while _talking or _queue[0] != number_:
		await _frame()
		if not _queue.has(number_):  # it does not matter any more
			return
	_talk += 1
	_talking = true
	_speaking = node
	var mine := _talk
	for line: String in lines:
		_say(line, who)
		_line_left += 1.3  # he has other things to do as well
		hud.next_key = "skip"
		while _line_left > 0.0:
			await _frame()
			if mine != _talk:
				return
			if stage != Stage.PLAY:
				_hush()
				return
	_queue.pop_front()
	_end_talk()


## Only worth saying when nobody else is talking, and not all the time either.
func _remark(who: String, text: String, node: Node3D = null, again := 9.0) -> void:
	if _talking or not _queue.is_empty() or _remark_wait > 0.0:
		return
	_remark_wait = again
	_chat(who, [text], node)


func _end_talk() -> void:
	_talk += 1
	_talking = false
	_speaking = null
	hud.next_key = ""
	hud.say("")


## Everybody quiet, also those who were still waiting.
func _hush() -> void:
	_queue.clear()
	_end_talk()


func start_film() -> void:
	_skip = false
	_armed = false
	_hold = 0.0
	hud.cinema(true)


## Films end when the skip button is held for a moment. Pressing anything just tells how.
func _watch_skip(delta: float) -> void:
	if not get_tree().paused:
		_line_left -= delta
		if not _talking:
			_remark_wait -= delta
	if not hud.is_film():
		_hold = 0.0
		_armed = false
	elif _armed and Input.is_action_pressed("skip"):
		_hold += delta / Engine.time_scale / SKIP_TIME  # slow motion does not make it slower
		if _hold >= 1.0 and not _skip:
			_skip = true
			Playtest.write("skipped a film")
			Sfx.play("ui")
	else:
		_armed = false
		_hold = maxf(_hold - delta * 4.0, 0.0)
	hud.skip_hold = 0.0 if _skip else _hold


## The next frame. If this scene was left in the meantime, whatever was waiting here just ends.
func _frame() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		await _never


## Hands the camera back to the player.
func _take_over(yaw: float, pitch := -0.2) -> void:
	if _shot:
		_shot.kill()
	eye.active = true
	eye.yaw = yaw
	eye.pitch = pitch
	eye.snap()
	hud.cinema(false)
	_skip = false
	hero.controllable = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## A few frames of near-freeze, so big hits feel big.
func hit_stop(seconds: float) -> void:
	if _slow:
		return
	_slow = true
	Engine.time_scale = 0.06
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_slow = false


# --- losing, leaving, starting over -----------------------------------------------------

func _process(delta: float) -> void:
	_watch_skip(delta)
	if hero.global_position.y < level.bounds.position.y - 4.0:  # should never happen, but nobody likes falling forever
		hero.place(level.safe_place(hero.global_position), hero._facing)
	if stage == Stage.PLAY:
		played += delta
		if overripe and not get_tree().paused:
			clock += delta


func _lose() -> void:
	if stage != Stage.PLAY:
		return
	stage = Stage.LOST
	Playtest.write("went brown")
	hud.fighting = false
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	await get_tree().create_timer(1.3, true, false, true).timeout
	Engine.time_scale = 1.0
	if overripe:
		hud.card([Story.OVER_LOST, Story.OVER_LINES.pick_random(), "", Story.OVER_AGAIN], 0.6)
	else:
		hud.card([Story.BROWN, Story.BROWN_LINE, "", Story.AGAIN], 0.6)


## Moves what this attempt counted into the statistics.
func _count() -> void:
	Stats.add("time", played)
	played = 0.0
	Stats.add("voxels", VoxelBody.take_total())
	Stats.now["freshness"] = hero.freshness
	Stats.keep()


## The end of the chapter: everything he did, on a receipt.
func _show_receipt() -> void:
	_count()
	rot = hero.freshness
	stage = Stage.DONE
	Playtest.write("finished", JSON.stringify(Stats.now))
	receipt = Receipt.new()
	add_child(receipt)
	receipt.fill("%d  %s" % [number, tr(Story.CHAPTERS[number - 1].name)] + ("  " + tr(Story.OVER) if overripe else ""), Stats.now, Stats.journey())


func _clean_up() -> void:
	if stage != Stage.DONE:
		_count()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sfx.purr(false)
	Sfx.reel(false)
	VoxelBody.forget_everything()
	Debris.clear()


func _restart(skip_opening: bool) -> void:
	retry = skip_opening
	_clean_up()
	if overripe:  # there is no "from here" in this mode
		start_overripe(get_tree())
		return
	Loading.go(get_tree(), scene_file_path, number, true)


## `from` is a checkpoint: Continue in the menu starts there, without the opening.
static func start_chapter(tree: SceneTree, which: int, from := 0) -> void:
	overripe = false
	retry = from > 0
	checkpoint = from
	if from > 0:
		Stats.resume(which)
	else:
		Stats.begin(which)
	var chapter: Dictionary = Story.CHAPTERS[which - 1]
	Loading.go(tree, chapter.get("film", chapter.scene) if from == 0 else chapter.scene, which)


## One life for the whole game. The saved journey stays the way it is.
static func start_overripe(tree: SceneTree, which := 1) -> void:
	if which == 1:
		clock = 0.0
		rot = 100.0
		Stats.run = {}
	overripe = true
	retry = true
	checkpoint = 0
	Stats.begin(which)
	Loading.go(tree, Story.CHAPTERS[which - 1].scene, which)


## He made it, all the way through, browner than any avocado before him.
func _overripe_is_done() -> void:
	var best := float(Save.read("progress", "overripe"))
	if best <= 0.0 or clock < best:
		Save.write("progress", "overripe", clock)
	found_sticker("over")


func _next(which: int) -> void:
	_clean_up()
	if overripe:
		start_overripe(get_tree(), which)
		return
	Save.reached(which)
	start_chapter(get_tree(), which)


func _to_menu() -> void:
	_clean_up()
	retry = false
	overripe = false
	checkpoint = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Loading.go(get_tree(), "res://scenes/main.tscn", 0, true)


# --- pause and buttons ------------------------------------------------------------------

func _pause(on: bool) -> void:
	get_tree().paused = on
	if on:
		Playtest.write("paused")
	if on:
		menu.open("pause")
	else:
		menu.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _on_menu(what: String) -> void:
	match what:
		"resume": _pause(false)
		"restart": _restart(true)
		"menu": _to_menu()


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton)
	if not pressed:
		return
	if menu.is_open():
		if event.is_action("pause") or event.is_action("ui_cancel"):
			if not menu.back():
				_pause(false)
			get_viewport().set_input_as_handled()
		return
	if event.is_action("mute"):
		hud.note(tr(Story.MUSIC_ON if Sfx.toggle_music() else Story.MUSIC_OFF))
	elif event.is_action("pause") and stage in [Stage.OPENING, Stage.PLAY, Stage.WON, Stage.LEAVING]:
		_pause(true)
	elif hud.is_film() and stage != Stage.DONE:
		if event.is_action("skip"):
			_armed = true
			_next_line()
			hud.offer_skip()
		elif event.is_action("jump") or event.is_action("use") or event.is_action("call"):
			_next_line()
		else:
			hud.offer_skip()
	elif event.is_action("skip") and hud.next_key == "skip":
		_next_line()
	elif event.is_action("help"):
		hud.toggle_help(not hud._help)
	elif event.is_action("tips") and stage in [Stage.PLAY, Stage.WON]:
		hud.toggle_tips()
	elif event.is_action("restart") and stage in [Stage.PLAY, Stage.WON, Stage.LOST]:
		_restart(true)
	elif event.is_action("accept") and stage == Stage.LOST:
		_restart(true)
	elif stage == Stage.DONE:
		if receipt == null:
			_after_the_end()
		elif event.is_action("picture") and receipt.is_done():
			receipt.save_picture()
		elif not receipt.hurry() and receipt.may_leave():
			_after_the_end()


## Any key on the last card.
func _after_the_end() -> void:
	_to_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and stage == Stage.PLAY and not get_tree().paused:
		_pause(true)
