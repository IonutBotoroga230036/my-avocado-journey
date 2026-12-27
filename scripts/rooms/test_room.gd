class_name TestRoom
extends Game
## A place to play with one new toy, before a whole chapter gets built around it. Nothing is
## counted in here and nobody can lose. What is fun stays, and what is not goes in the bin.
##
## Every room is a small script that extends this one, plus a scene and a line in this list. The
## toys themselves are in scripts/toys, so a chapter can use them exactly the way they are.
## The texts in here are not translated, because no player will ever see them.

const ROOMS := [
	{"name": "The pocket", "line": "Magnet, chili, popcorn, ice cube", "scene": "res://scenes/rooms/pocket.tscn"},
	{"name": "Rolling together", "line": "Half and half make a ball", "scene": "res://scenes/rooms/rolling.tscn"},
	{"name": "The cat as a horse", "line": "You steer the string", "scene": "res://scenes/rooms/riding.tscn"},
	{"name": "Guacamole glue", "line": "Build with yourself", "scene": "res://scenes/rooms/glue.tscn"},
	{"name": "The toaster", "line": "Lever down, and off you go", "scene": "res://scenes/rooms/toaster.tscn"},
]

@onready var kitchen: Kitchen = $Level

var board: RoomBoard
var start := Vector3(-14.0, 0.05, 2.0)  ## where he stands at the beginning...
var start_yaw := 0.0  ## ...and which way he looks
var start_pitch := -0.22
var tune := "music_home"
var time := 0.0
var heals := 1000.0  ## freshness he gets back every second


func _setup() -> void:
	number = 0  # no chapter, so nothing gets saved
	overripe = false
	VoxelBody.most_loose = 130
	hero.browning = 0.0
	hero.can.bow = false
	hero.push_limit = 14.0
	hud.fighting = true
	board = RoomBoard.new()
	board.room = self
	add_child(board)
	await _build()


## Every room puts its things here.
func _build() -> void:
	await Loading.breath()


func _open() -> void:
	_again()
	hud.fade(false, 0.7)


func _again() -> void:
	stage = Stage.PLAY
	hero.place(start, start_yaw)
	_take_over(start_yaw, start_pitch)
	Sfx.tune(tune)
	_begin()


## And whatever has to happen when it starts.
func _begin() -> void:
	pass


func _process(delta: float) -> void:
	super(delta)
	if stage == Stage.PLAY and not get_tree().paused:
		time += delta
		if hero.freshness < hero.best_freshness:
			hero._change_freshness(heals * delta, Vector3.ZERO)


## Takes things out of the way.
func clear_away(names: Array) -> void:
	for n: String in names:
		var b := kitchen.body(n)
		if b:
			b.get_parent().remove_child(b)
			b.queue_free()


## Best result so far in this room, kept between visits. Returns true for a new record.
func record(key: String, value: float) -> bool:
	var all: Dictionary = (Save.read("game", "records") as Dictionary).duplicate()
	if value <= float(all.get(key, 0.0)):
		return false
	all[key] = value
	Save.write("game", "records", all)
	return true


func best(key: String) -> float:
	return float((Save.read("game", "records") as Dictionary).get(key, 0.0))


static func go(tree: SceneTree, which: int) -> void:
	overripe = false
	retry = false
	checkpoint = 0
	Loading.go(tree, ROOMS[which].scene, 0)


func _on_menu(what: String) -> void:
	if what.begins_with("room:"):
		_clean_up()
		TestRoom.go(get_tree(), int(what.trim_prefix("room:")))
		return
	super(what)
