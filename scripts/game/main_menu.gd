extends Node3D
## The title screen: a quiet morning. He is on the table, the cat is in the sun.

@onready var eye: Camera3D = $Camera

var _menu: MenuUi
var _hud: Hud
var _time := 0.0
var _title: GameTitle
const SPOT := Vector3(19.2, 9.02, 3.5)

var _cat: CatRig
var _hero: HeroModel
var _blur := CameraAttributesPractical.new()


func _ready() -> void:
	Controls.setup()
	Sfx.quiet()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await ($Kitchen as Kitchen).wait_until_built()
	_hero = HeroModel.new()
	var hero := _hero
	add_child(hero)
	hero.position = SPOT
	hero.rotation.y = -PI * 0.5 - 0.45
	hero.has_bow = Save.read("progress", "bow")
	hero.move(0.0, true)
	await Loading.breath()
	for in_the_way in ["ChairC", "MilkTable"]:
		($Kitchen as Kitchen).body(in_the_way).queue_free()
	_cat = CatRig.new()
	add_child(_cat)
	_cat.position = Kitchen.SUNSPOT
	_cat.sprawl = 1.0
	_cat.height = 0.95
	_cat.eyes_open = 0.0
	_cat.tail_speed = 0.5
	for i in 60:
		_cat.step(0.05)
	await Loading.breath()
	if int(Save.read("video", "quality")) > 0:
		_blur.dof_blur_far_enabled = true
		_blur.dof_blur_far_distance = 12.0
		_blur.dof_blur_far_transition = 40.0
		_blur.dof_blur_amount = 0.05
		eye.attributes = _blur
	_hud = Hud.new()
	add_child(_hud)
	_title = GameTitle.new()
	add_child(_title)
	_title.landed.connect(func() -> void: _hero.squash(-0.22))
	_menu = MenuUi.new()
	add_child(_menu)
	_menu.open("main")
	_menu.picked.connect(_pick)
	_menu.dressed.connect(func(look: String) -> void:
		_hero.wear(look)
		_hero.squash(-0.25))
	_menu.turned.connect(func(page: String) -> void: _title.show_title(page not in ["settings", "stickers", "keys", "rooms"]))
	await Loading.over()
	_hud.fade(false, 1.0)
	Sfx.tune("music_home")


func _process(delta: float) -> void:
	_time += delta
	_cat.step(delta)
	var sway := Vector3(0, sin(_time * 0.17) * 0.12, sin(_time * 0.21) * 0.4)
	RenderingServer.global_shader_parameter_set("view_target", Vector3(0, -1000, 0))
	eye.look_at_from_position(SPOT + Vector3(5.2, 1.75, 1.9) + sway, SPOT + Vector3(-8.0, -0.6, 1.3))


func _pick(what: String) -> void:
	if what == "quit":
		get_tree().quit()
		return
	var number := 1
	while Story.CHAPTERS[number - 1].scene == "":
		number += 1
	if what == "new":
		Save.new_game()
	elif what == "continue":
		var last := Story.CHAPTERS.size()
		while Story.CHAPTERS[last - 1].scene == "":
			last -= 1
		number = clampi(int(Save.read("progress", "chapter")), number, last)
	elif what.begins_with("chapter:"):
		number = int(what.trim_prefix("chapter:"))
	_menu.close()
	_title.show_title(false)
	VoxelBody.forget_everything()
	Debris.clear()
	if what.begins_with("room:"):
		TestRoom.go(get_tree(), int(what.trim_prefix("room:")))
		return
	if what == "overripe":
		Game.start_overripe(get_tree())
		return
	Game.start_chapter(get_tree(), number, int(Save.read("progress", "checkpoint")) if what == "continue" else 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_menu.back()
