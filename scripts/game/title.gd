class_name GameTitle
extends CanvasLayer
## The name of the game. Both O's in AVOCADO are avocados, and the seed is in one of them.
##
## It can be pulled out with the mouse. Then both of them open their eyes and follow it, and when it
## is let go it jumps into the one that is closer. Nothing depends on it.

signal landed  ## the seed is back in somebody

const SIZE := 118
const TALL := 116.0
const RIM := 9.0
const REACH := 34.0  ## how far from the seed the mouse can be to get hold of it
const AWAKE := 2.6  ## seconds they keep their eyes open afterwards

var _paper: Control
var _shown := true
var _time := 0.0
var _side := 0  ## who has it: 0 the left one, 1 the right one
var _spots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]  ## the middle of both
var _turns := [0.0, 0.0]
var _bump := [0.0, 0.0]  ## how much each of them is squashed, and how fast that changes
var _bump_speed := [0.0, 0.0]
var _held := false
var _loose := false  ## on its way back
var _at := Vector2.ZERO
var _speed := Vector2.ZERO
var _roll := 0.0
var _mouse := Vector2.ZERO
var _over := false  ## the mouse is on the seed
var _awake := 0.0
var _proud := 0.0


func _ready() -> void:
	layer = 21  # the seed can be dragged across the buttons
	_side = int(Save.read("game", "title_seed"))
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper.draw.connect(_draw_all)
	add_child(_paper)


func show_title(on: bool) -> void:
	_shown = on
	_paper.visible = on
	if not on:
		_let_go()
		_point(false)


func _exit_tree() -> void:
	_point(false)


func _point(on: bool) -> void:
	if on != _over:
		_over = on
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if on else Input.CURSOR_ARROW)


func _input(event: InputEvent) -> void:
	if not _shown:
		return
	if event is InputEventMouseMotion:
		_mouse = _paper.get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseMotion).position
		if not _held:
			_point(_mouse.distance_to(_seed_place()) < REACH)
		else:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		_mouse = _paper.get_global_transform_with_canvas().affine_inverse() * button.position
		if button.pressed and not _held and _mouse.distance_to(_seed_place()) < REACH:
			_grab()
			get_viewport().set_input_as_handled()
		elif not button.pressed and _held:
			_let_go()
			get_viewport().set_input_as_handled()


func _seed_place() -> Vector2:
	return _at if _held or _loose else Doodle.pit_of(_spots[_side], TALL, _turns[_side])


func _grab() -> void:
	if not _loose:
		_at = _seed_place()
		_speed = Vector2.ZERO
		_bump_speed[_side] = 2.6
		Sfx.play("pop", 0.7, 0.85)
	_held = true
	_loose = false
	_awake = AWAKE


## Whoever is closer to where it is flying gets it.
func _let_go() -> void:
	if not _held:
		return
	_held = false
	_loose = true
	var goal := _at + _speed * 0.10
	_side = 0 if goal.distance_to(_spots[0]) <= goal.distance_to(_spots[1]) else 1
	Sfx.play("whoosh", 0.3, 1.5)


func _land() -> void:
	_loose = false
	_awake = AWAKE
	_proud = AWAKE
	_bump_speed[_side] = -clampf(_speed.length() * 0.004, 3.0, 7.0)
	Sfx.play("plop", 0.9, randf_range(0.95, 1.1))
	Save.write("game", "title_seed", _side)
	landed.emit()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_awake = AWAKE if _held or _loose else maxf(_awake - delta, 0.0)
	_proud = maxf(_proud - delta, 0.0) if not _held else 0.0
	for i in 2:
		_bump_speed[i] += (-_bump[i] * 260.0 - _bump_speed[i] * 9.0) * delta
		_bump[i] += _bump_speed[i] * delta
	if _held:  # it hangs on the mouse like on a rubber band
		for i in 4:
			_speed += ((_mouse - _at) * 620.0 - _speed * 22.0) * delta * 0.25
			_at += _speed * delta * 0.25
		_roll += _speed.x * delta * 0.03
	elif _loose:
		for i in 4:
			var gap := Doodle.pit_of(_spots[_side], TALL, _turns[_side]) - _at
			_speed = _speed.lerp(gap.normalized() * 2300.0, 1.0 - exp(-13.0 * delta * 0.25))
			if gap.length() < maxf(_speed.length() * delta * 0.25, 5.0) * 1.5:
				_land()
				break
			_at += _speed * delta * 0.25
		_roll += _speed.x * delta * 0.03
	_paper.queue_redraw()


func _draw_all() -> void:
	var text := Story.TITLE
	var word := text.find("AVOCADO")
	var wide := TALL * 43.0 / 61.0
	var y := _paper.size.y * 0.19
	var pieces := []  # words, and halves in between
	var run := ""
	for i in text.length():
		if text[i] == "O" and word >= 0 and i > word and i < word + 7:
			pieces.append_array([run, 0 if i < word + 6 else 1])
			run = ""
		else:
			run += text[i]
	pieces.append(run)
	var total := 0.0
	for p: Variant in pieces:
		total += wide + 10.0 if p is int else Ui.BOLD.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var x := (_paper.size.x - total) * 0.5
	for p: Variant in pieces:
		if p is int:
			_turns[p] = sin(_time * 1.7 + 1.9 * p) * 0.07
			_spots[p] = Vector2(x + wide * 0.5 + 5.0, y - 42.0)
			x += wide + 10.0
		else:
			_paper.draw_string_outline(Ui.BOLD, Vector2(x, y), p, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, 26, Ui.INK)
			_paper.draw_string(Ui.BOLD, Vector2(x, y), p, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Ui.PAPER)
			x += Ui.BOLD.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var place := _seed_place()
	for i in 2:
		var face := Doodle.Face.NONE
		if _awake > 0.0:
			face = Doodle.Face.LOOK
			if _proud > 0.0:
				face = Doodle.Face.HAPPY if i == _side else Doodle.Face.EMPTY
		Doodle.half(_paper, _spots[i], TALL, _turns[i], face, place, 1.0 + clampf(_bump[i], -0.25, 0.3), RIM, 1.0 if fmod(_time, 2.3) < 0.1 else 0.0)
	var out := _held or _loose
	var r := 18.5 * (1.14 if out else (1.07 if _over else 1.0))
	var pull := clampf(_speed.length() * 0.00012, 0.0, 0.16) if out else 0.0
	Doodle.seed_(_paper, place, r, _roll, Vector2(1.0 + pull, 1.0 - pull), 5.0 if out else 0.0)
