class_name RoomBoard
extends CanvasLayer
## What a test room shows on top of everything: its name, what every key does right now, a number
## or two, a bar at the bottom, and names above things that lie around.

var room: TestRoom
var keys: Array[String] = []  ## see prompt.gd for the keys in { }
var numbers: Array = []  ## [["Broken", "12 430"], ...]
var bar := -1.0  ## 0..1 at the bottom, -1 hides it
var bar_name := ""
var big := ""  ## something in large letters in the middle
var big_time := 0.0
var tags: Array = []  ## [where, text, bright] above things in the world, new every frame

var _paper: Control
var _in := 0.0
var _new := 0.0  ## seconds since the keys changed: new ones are orange for a moment
var _was: Array[String] = []


func _ready() -> void:
	layer = 11
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_all)
	add_child(_paper)


func shout(text: String, seconds := 1.6) -> void:
	big = text
	big_time = seconds


func _process(delta: float) -> void:
	big_time -= delta
	if keys != _was:
		_was = keys.duplicate()
		_in = 0.0
		_new = 0.0
	_in = minf(_in + delta * 3.0, 1.0)
	_new += delta
	_paper.queue_redraw()


func _draw_all() -> void:
	var s := _paper.size
	var which: Dictionary = TestRoom.ROOMS[0]
	for r: Dictionary in TestRoom.ROOMS:
		if r.scene == room.scene_file_path:
			which = r
	# The name of the room and the keys, top left.
	var y := 58.0
	_words(Vector2(34, y), str(which.name), 44, Ui.PAPER)
	y += 52.0
	for i in keys.size():
		var a := clampf(_in * 2.0 - i * 0.25, 0.0, 1.0)
		var line := Prompt.cut(keys[i])
		Prompt.draw(_paper, line, Vector2(34.0 - (1.0 - a) * 20.0, y), 0.78, a, 0.0, Ui.PAPER.lerp(Ui.ORANGE, clampf(1.6 - _new, 0.0, 1.0)))
		y += 52.0
	Prompt.draw(_paper, Prompt.cut("{restart} Again   {pause} Other rooms   {view} Through his eyes"), Vector2(34, y + 6.0), 0.46, 0.75)
	# Numbers, top right.
	y = 58.0
	for n: Array in numbers:
		var text := str(n[1])
		var wide := Ui.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		_words(Vector2(s.x - 34.0 - wide, y), text, 44, Ui.PAPER)
		var name_wide := Ui.FONT.get_string_size(str(n[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		_words(Vector2(s.x - 34.0 - name_wide, y + 26.0), str(n[0]), 26, Color(Ui.PAPER, 0.8), false)
		y += 78.0
	if bar >= 0.0:
		var r := Rect2(s.x * 0.5 - 130.0, s.y - 92.0, 260.0, 16.0)
		_paper.draw_rect(r.grow(4), Ui.INK)
		_paper.draw_rect(r, Color(0.24, 0.22, 0.20))
		_paper.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(bar, 0.0, 1.0), r.size.y)), Ui.ORANGE)
		if bar_name != "":
			var wide := Ui.FONT.get_string_size(bar_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_words(Vector2(s.x * 0.5 - wide * 0.5, r.end.y + 26.0), bar_name, 24, Ui.PAPER, false)
	var cam := _paper.get_viewport().get_camera_3d()
	if cam:
		for t: Array in tags:
			if not cam.is_position_behind(t[0]):
				_tag(cam.unproject_position(t[0]), t[1], t[2])
	if big_time > 0.0:
		var a := clampf(big_time * 3.0, 0.0, 1.0)
		var size := Ui.fit(Ui.BOLD, big, 76, s.x * 0.5)
		var wide := Ui.BOLD.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_words(Vector2((s.x - wide) * 0.5, s.y * 0.20), big, size, Color(Ui.PAPER, a))


func _tag(at: Vector2, text: String, bright: bool) -> void:
	var line := Prompt.cut(text)
	var k := 0.62 if bright else 0.50
	Prompt.draw(_paper, line, at - Vector2(Prompt.width(line, k) * 0.5, 0), k, 1.0 if bright else 0.7)


func _words(at: Vector2, text: String, size: int, color: Color, thick := true) -> void:
	var font: Font = Ui.BOLD if thick else Ui.FONT
	_paper.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(Ui.INK, color.a * 0.85))
	_paper.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
