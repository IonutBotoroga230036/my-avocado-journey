extends Node3D
## The title screen: the kitchen, the open fridge, and someone waiting inside.

@onready var eye: Camera3D = $Camera

var _menu: MenuUi
var _hud: Hud
var _time := 0.0
var _title: Array[String] = [Story.TITLE, "", ""]
var _no_title: Array[String] = []
const SPOT := Vector3(-18.2, 1.47, -13.2)


func _ready() -> void:
	Controls.setup()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var hero := HeroModel.new()
	add_child(hero)
	hero.position = SPOT
	hero.rotation.y = PI
	hero.has_bow = Save.read("progress", "bow")
	_hud = Hud.new()
	add_child(_hud)
	_hud.title(_title)
	_hud.fade(false, 1.0)
	_menu = MenuUi.new()
	add_child(_menu)
	_menu.open("main")
	_menu.picked.connect(_pick)
	_menu.turned.connect(func(page: String) -> void: _hud.title(_no_title if page == "settings" else _title))
	Sfx.tune("music_home")


func _process(delta: float) -> void:
	_time += delta
	var sway := Vector3(sin(_time * 0.21) * 0.5, sin(_time * 0.17) * 0.15, 0)
	RenderingServer.global_shader_parameter_set("view_target", eye.global_position + Vector3.UP * 0.01)
	eye.look_at_from_position(SPOT + Vector3(-1.9, 1.05, 6.2) + sway, SPOT + Vector3(-1.75, 1.35, 0))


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
		number = clampi(int(Save.read("progress", "chapter")), number, 2)
	elif what.begins_with("chapter:"):
		number = int(what.trim_prefix("chapter:"))
	_menu.close()
	_hud.title(_no_title)
	await _hud.fade(true, 0.5)
	VoxelBody.forget_everything()
	Debris.clear()
	Game.start_chapter(get_tree(), number, int(Save.read("progress", "checkpoint")) if what == "continue" else 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_menu.back()
