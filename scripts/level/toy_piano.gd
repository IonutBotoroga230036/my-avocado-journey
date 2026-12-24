class_name ToyPiano
extends Node3D
## Eight keys, and he is as heavy as a finger. There is one little tune that it likes.

signal played_the_tune

const KEYS := 8
const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
const TUNE: Array[int] = [4, 7, 6, 5]  ## the first notes of the song Mom hums
const COLORS: Array[Color] = [Color(1.0, 0.42, 0.38), Color(1.0, 0.66, 0.34), Color(1.0, 0.92, 0.42), Color(0.56, 0.86, 0.46), Color(0.46, 0.84, 0.86), Color(0.46, 0.62, 0.96), Color(0.72, 0.54, 0.94), Color(1.0, 0.60, 0.80)]

var _heard: Array[int] = []
var _keys: Array[VoxelBody] = []
var _down: Array[float] = []
var _done := false
var _hero: Avocado
var _showing := -1  ## it plays the tune itself, softly, when somebody is near. This is the next note
var _quiet := 1.5
var _hint := [-1, 0.0]  ## a key that goes down by itself, and for how long


## `body` is the piano without its keys.
static func complete(room: Level, body: VoxelBody, hero: Avocado) -> ToyPiano:
	var p := ToyPiano.new()
	p._hero = hero
	room.add_child(p)
	for i in KEYS:
		var at := body.global_transform * Vector3(-4.55 + i * 1.3, 1.22, 0.62)
		var key := room.make("room/piano_key_%d" % i, at, 0.12, VoxelBody.Anchor.FLOOR, "wood", body.global_rotation.y)
		key.toughness = 5.0
		key.surface = "key"  # he only feels what has a surface
		p._keys.append(key)
		p._down.append(0.0)
		key.stepped_on.connect(p._press.bind(i))
	return p


func _press(i: int) -> void:
	var fresh := _down[i] <= 0.0
	_down[i] = 0.25
	if not fresh:
		return
	Stats.add("notes")
	_showing = -1
	_quiet = 6.0
	_sound(i, 0.9)
	_heard.append(i)
	if _heard.size() > TUNE.size():
		_heard.pop_front()
	if not _done and _heard == TUNE:
		_done = true
		played_the_tune.emit()


func _sound(i: int, loud: float) -> void:
	Sfx.play_at("toy_note", _keys[i].global_position, loud, pow(2.0, SCALE[i] / 12.0))
	Debris.puff(_keys[i].global_position + Vector3.UP * 0.8, COLORS[i], 3, 0.07, 1.4, Vector3.UP * 2.0)


## Four notes, again and again. It is a very patient piano.
func _teach(delta: float) -> void:
	_quiet -= delta
	if _done or _quiet > 0.0 or not is_instance_valid(_keys[3]):
		return
	if not _hero.controllable or _hero.global_position.distance_to(_keys[3].global_position) > 9.0:
		_showing = -1
		_quiet = 0.4
		return
	_showing += 1
	_quiet = 0.5
	if _showing >= TUNE.size():
		_showing = -1
		_quiet = 5.0
	elif is_instance_valid(_keys[TUNE[_showing]]):
		_hint = [TUNE[_showing], 0.3]
		_sound(TUNE[_showing], 0.45)


func _physics_process(delta: float) -> void:
	_teach(delta)
	_hint[1] -= delta
	for i in KEYS:
		_down[i] -= delta
		if not is_instance_valid(_keys[i]):
			continue
		for mi: MeshInstance3D in _keys[i]._meshes.values():
			mi.position.y = lerpf(mi.position.y, -0.12 if _down[i] > 0.0 or (i == _hint[0] and _hint[1] > 0.0) else 0.0, 1.0 - exp(-22.0 * delta))
