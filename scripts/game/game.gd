class_name Game
extends Node3D
## What all chapters share: the actors, camera shots, hints, pausing, losing and starting over.
## A chapter extends this and fills in _open(), _again() and whatever happens in between.

signal _never

enum Stage { OPENING, PLAY, WON, LEAVING, LOST, DONE }

const SKIP_TIME := 0.9  ## how long the skip button has to be held

static var retry := false  ## start in the action, without the opening
static var checkpoint := 0  ## where to start again, chapters decide what the number means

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
var _told := {}
var _slow := false


func _ready() -> void:
	add_to_group("game")
	eye.add_to_group("camera_shaker")
	Controls.setup()
	Engine.time_scale = 1.0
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
	hero.bow.empty.connect(func() -> void:
		hud.no_toothpicks()
		_tell("empty", Story.NO_TOOTHPICKS, 4.0, 2))
	_setup()
	if Stats.chapter != number:  # started straight from the editor
		Stats.begin(number)
	if retry:
		retry = false
		_again()
		hud.fade(false, 0.5)
	else:
		_open()


# --- a chapter fills these in -----------------------------------------------------

func _setup() -> void:
	pass


## Opening scene.
func _open() -> void:
	_again()


## Straight into the action, also after losing.
func _again() -> void:
	pass


# --- hints --------------------------------------------------------------------------

## Shows a hint, but only the first few times. Nobody likes being told twice.
func _tell(key: String, text: String, seconds: float, times := 1) -> void:
	if stage != Stage.PLAY or int(_told.get(key, 0)) >= times:
		return
	_told[key] = int(_told.get(key, 0)) + 1
	hud.hint(text, seconds)


# --- hidden stickers ------------------------------------------------------------------

## Hides one somewhere in this chapter. `inside` has to be broken open first.
func hide_sticker(look: String, at: Vector3, inside: VoxelBody = null) -> void:
	var s := HiddenSticker.hide_at(self, hero, look, at, inside)
	if s:
		s.found.connect(found_sticker)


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


func _glide(from: Vector3, look: Vector3, seconds: float, fov := 50.0) -> void:
	if _shot:
		_shot.kill()
	eye.active = false
	var a := eye.camera.global_transform
	var b := Transform3D(Basis.IDENTITY, from).looking_at(look)
	var f := eye.camera.fov
	_shot = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_shot.tween_method(func(k: float) -> void:
		eye.camera.global_transform = a.interpolate_with(b, k)
		eye.camera.fov = lerpf(f, fov, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
		hud.say(text)
	else:
		hud.talk(who, text)
	_line_left = Story.reading_time(text)


## Waits until everybody had enough time to read the last line.
func _read() -> void:
	while _line_left > 0.0 and not _skip:
		await _frame()


func start_film() -> void:
	_skip = false
	_armed = false
	_hold = 0.0
	hud.cinema(true)


## Films end when the skip button is held for a moment. Pressing anything just tells how.
func _watch_skip(delta: float) -> void:
	_line_left -= delta
	if not hud.is_film():
		_hold = 0.0
		_armed = false
	elif _armed and Input.is_action_pressed("skip"):
		_hold += delta / SKIP_TIME
		if _hold >= 1.0 and not _skip:
			_skip = true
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


func _lose() -> void:
	if stage != Stage.PLAY:
		return
	stage = Stage.LOST
	hud.fighting = false
	Engine.time_scale = 0.35
	Sfx.music(false)
	Sfx.play("lose")
	await get_tree().create_timer(1.3, true, false, true).timeout
	Engine.time_scale = 1.0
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
	stage = Stage.DONE
	receipt = Receipt.new()
	add_child(receipt)
	receipt.fill("%d  %s" % [number, tr(Story.CHAPTERS[number - 1].name)], Stats.now, Stats.journey())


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
	get_tree().reload_current_scene()


## `from` is a checkpoint: Continue in the menu starts there, without the opening.
static func start_chapter(tree: SceneTree, which: int, from := 0) -> void:
	retry = from > 0
	checkpoint = from
	if from > 0:
		Stats.resume(which)
	else:
		Stats.begin(which)
	tree.change_scene_to_file(Story.CHAPTERS[which - 1].scene)


func _next(which: int) -> void:
	_clean_up()
	Save.reached(which)
	start_chapter(get_tree(), which)


func _to_menu() -> void:
	_clean_up()
	retry = false
	checkpoint = 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main.tscn")


# --- pause and buttons ------------------------------------------------------------------

func _pause(on: bool) -> void:
	get_tree().paused = on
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
		hud.hint("Music on" if Sfx.toggle_music() else "Music off", 1.2)
	elif event.is_action("pause") and stage in [Stage.OPENING, Stage.PLAY, Stage.WON, Stage.LEAVING]:
		_pause(true)
	elif hud.is_film() and stage != Stage.DONE:
		hud.offer_skip()
		if event.is_action("skip"):
			_armed = true
	elif event.is_action("help"):
		hud.toggle_help(not hud._help)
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
