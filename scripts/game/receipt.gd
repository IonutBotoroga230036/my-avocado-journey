class_name Receipt
extends CanvasLayer
## The end of a chapter, printed like the receipt from Mom's groceries.
## What gets counted lives in Stats, what each line is called lives in Story.

const INK := Color(0.16, 0.14, 0.13)
const FAINT := Color(0.16, 0.14, 0.13, 0.55)
const PAPER := Color(0.985, 0.98, 0.955)
const WIDTH := 600.0
const EDGE := 34.0
const LINE := 27.0

enum { BIG, MID, ROW, RULE, SMALL, CODE, GAP, HEAD }

var _lines: Array = []  ## [style, left, middle, right]
var _sheet: Control
var _pen: Control  ## what we are drawing on: the screen, or the picture that gets saved
var _note := ""
var _note_time := 0.0
var _bold: Font
var _done := 0  ## lines printed so far
var _wait := 0.6
var _up := 0.0  ## how much paper sticks out, in pixels
var _settle := 0.0
var _all := 0.0
var _two := false
var _time := 0.0


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bold = Ui.bold()
	_sheet = Control.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)


## `here` is this chapter, `journey` everything so far.
func fill(heading: String, here: Dictionary, journey: Dictionary) -> void:
	var whole := Game.overripe or Stats.chapter == Story.CHAPTERS.size()  # at the very end it is all on there
	_two = absf(float(journey.get("time", 0.0)) - float(here.get("time", 0.0))) > 1.0
	_lines = [[BIG, tr(Story.SHOP)], [SMALL, tr(Story.SHOP_LINE)], [RULE], [MID, "1 x %s" % Story.hero_name(), "", tr("half")],
		[HEAD, heading, tr("here") if _two else "", tr("so far") if _two else ""], [RULE]]
	for row: Array in Story.RECEIPT:
		var a := float(here.get(row[0], 0.0))
		var b := float(journey.get(row[0], 0.0))
		if roundi(a) == 0 and (roundi(b) == 0 or not whole):
			continue
		_lines.append([ROW, tr(row[1]), _number(a), _number(b)])
	_lines.append([RULE])
	_lines.append([MID, tr(Story.TOTAL), _number(float(here.get("voxels", 0.0))), _number(float(journey.get("voxels", 0.0)))])
	_lines.append([MID, tr(Story.TIME), _clock(float(here.get("time", 0.0))), _clock(float(journey.get("time", 0.0)))])
	_lines.append([MID, tr(Story.FRESHNESS), "", "%d%%" % roundi(float(here.get("freshness", 100.0)))])
	_lines.append([RULE])
	var title := Stats.verdict(here)
	_lines.append([SMALL, tr(Story.VERDICT)])
	_lines.append([BIG, tr(title[0])])
	_lines.append([SMALL, tr(title[1])])
	_lines.append([GAP])
	_lines.append([CODE])
	_lines.append([SMALL, tr(Story.THANKS)])
	_all = 24.0
	for l: Array in _lines:
		_all += _tall(l[0])
	_all += 18.0


## Prints the rest at once. Returns false when there was nothing left to print.
func hurry() -> bool:
	if _done >= _lines.size():
		return false
	_done = _lines.size()
	Sfx.play("register")
	return true


func is_done() -> bool:
	return _done >= _lines.size()


## Not right away: whoever hurried the printing usually presses twice.
func may_leave() -> bool:
	return is_done() and _settle >= 1.0


## The whole receipt as a picture, to show around. Goes to Pictures/My Avocado Journey.
func save_picture() -> void:
	if _note_time > 0.0:
		return
	_note_time = 4.0
	_note = "..."
	var stage := SubViewport.new()
	stage.size = Vector2i(int(WIDTH + 120.0), int(_all + 120.0)) * 2
	stage.size_2d_override = stage.size / 2
	stage.size_2d_override_stretch = true
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Control.new()
	c.size = Vector2(stage.size) / 2.0
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("f3d9a4"))
		_draw_paper(c, Vector2(c.size.x * 0.5, 60.0), -0.012, 1.0))
	stage.add_child(c)
	add_child(stage)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	folder = folder.path_join("My Avocado Journey") if folder != "" else "user://receipts"
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("%s %s.png" % [Story.hero_name(), Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")])
	var fine := stage.get_texture().get_image().save_png(path) == OK
	stage.queue_free()
	_note = tr(Story.PICTURE_SAVED) if fine else tr(Story.PICTURE_FAILED)
	_note_time = 4.0
	Sfx.play("register" if fine else "tink")


func _tall(style: int) -> float:
	return {BIG: 50.0, MID: 33.0, ROW: LINE, RULE: 20.0, SMALL: 29.0, CODE: 58.0, GAP: 10.0, HEAD: 32.0}[style]


func _number(v: float) -> String:
	var s := str(roundi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]


func _process(delta: float) -> void:
	_time += delta
	_wait -= delta
	_note_time -= delta
	if _wait <= 0.0 and _done < _lines.size():
		_done += 1
		var style: int = _lines[_done - 1][0]
		_wait = 0.5 if style == BIG else (0.22 if style in [MID, RULE] else 0.085)
		Sfx.play("print", 0.7, randf_range(0.95, 1.05))
		if _done == _lines.size():
			Sfx.play("register")
	var want := 24.0
	for i in _done:
		want += _tall(_lines[i][0])
	if _done == _lines.size():
		want = _all
		_settle = minf(_settle + delta * 1.8, 1.0)
	_up = move_toward(_up, want, delta * 900.0)
	_sheet.queue_redraw()


func _draw_sheet() -> void:
	var s := _sheet.size
	var fit := minf(1.0, (s.y - 36.0) / _all)
	var k := smoothstep(0.0, 1.0, _settle)
	var top := lerpf(s.y - _up * fit, (s.y - _all * fit) * 0.5, k)
	_draw_paper(_sheet, Vector2(s.x * 0.5, top), -0.018 * k, fit)
	if _settle >= 1.0:
		var a := 0.65 + 0.35 * sin(_time * 3.5)
		var x := s.x * 0.5 + WIDTH * 0.5 * fit + 20.0
		var room := s.x * 0.5 - WIDTH * 0.5 * fit - 40.0
		_sheet.draw_string(_bold, Vector2(x, s.y - 46.0), tr(Story.ANY_KEY), HORIZONTAL_ALIGNMENT_CENTER, room, 28, Color(0.74, 0.36, 0.08, a))
		if _note_time > 0.0:
			_sheet.draw_multiline_string(_bold, Vector2(x, s.y - 120.0), _note, HORIZONTAL_ALIGNMENT_CENTER, room, 24, -1, Color(0.30, 0.26, 0.20, 0.85))
		else:
			var line := Prompt.cut(tr(Story.PICTURE))
			var small := minf(0.62, 0.62 * room / Prompt.width(line, 0.62))
			Prompt.draw(_sheet, line, Vector2(x + (room - Prompt.width(line, small)) * 0.5, s.y - 126.0), small, 0.95, 0.0, Prompt.INK)


## Paper with torn edges and a soft shadow, and everything that is printed on it so far.
func _draw_paper(on: Control, at: Vector2, turn: float, fit: float) -> void:
	_pen = on
	on.draw_set_transform(at, turn, Vector2.ONE * fit)
	var left := -WIDTH * 0.5
	on.draw_colored_polygon(_outline(Vector2(9, 12)), Color(0, 0, 0, 0.18))
	on.draw_colored_polygon(_outline(Vector2.ZERO), PAPER)
	var y := 24.0
	for i in _done:
		_draw_line(_lines[i], y, left + EDGE, WIDTH - EDGE * 2.0)
		y += _tall(_lines[i][0])
	on.draw_set_transform(Vector2.ZERO)


func _outline(by: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var teeth := 24
	var step := WIDTH / teeth
	for i in teeth + 1:
		points.append(by + Vector2(-WIDTH * 0.5 + i * step, 0.0 if i % 2 == 0 else 9.0))
	for i in teeth + 1:
		points.append(by + Vector2(WIDTH * 0.5 - i * step, _all if i % 2 == 0 else _all - 9.0))
	return points


func _draw_line(l: Array, y: float, x: float, w: float) -> void:
	match l[0]:
		BIG: _pen.draw_string(_bold, Vector2(x - 20, y + 36), l[1], HORIZONTAL_ALIGNMENT_CENTER, w + 40, Ui.fit(_bold, l[1], 42, w + 16), INK)
		SMALL: _pen.draw_string(Ui.FONT, Vector2(x - 20, y + 19), l[1], HORIZONTAL_ALIGNMENT_CENTER, w + 40, Ui.fit(Ui.FONT, l[1], 23, w + 30), FAINT)
		RULE:
			for i in 38:
				_pen.draw_rect(Rect2(x + i * w / 38.0, y + 7, w / 60.0, 3), FAINT)
		CODE:
			var bars := RandomNumberGenerator.new()
			bars.seed = hash(_lines[6]) if _lines.size() > 6 else 7
			var bx := x + w * 0.18
			while bx < x + w * 0.82:
				var fat := bars.randi_range(1, 4) * 2.5
				_pen.draw_rect(Rect2(bx, y, fat, 46), INK)
				bx += fat + bars.randi_range(1, 3) * 2.5
		GAP: pass
		_:
			var head: bool = l[0] == HEAD
			var font: Font = Ui.FONT
			if l[0] != ROW:
				font = _bold
			var size: int = {MID: 28, HEAD: 25, ROW: 24}[l[0]]
			var base := y + size * 0.85
			var color := INK
			var words := Ui.fit(font, l[1], size, w - (212.0 if _two and not head else 100.0))
			_pen.draw_string(font, Vector2(x, base), l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, words, color)
			if _two:
				_pen.draw_string(font, Vector2(x + w - 250, base), l[2], HORIZONTAL_ALIGNMENT_RIGHT, 120, Ui.fit(font, str(l[2]), size, 116.0), color)
			var right := str(l[3] if _two or head or l[2] == "" else l[2])
			_pen.draw_string(font, Vector2(x + w - 125, base), right, HORIZONTAL_ALIGNMENT_RIGHT, 125, Ui.fit(font, right, size, 120.0), color)
			if l[0] == ROW:
				var from := x + font.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, words).x + 10.0
				var to: float = x + w - (200.0 if _two else 70.0)
				var dx := from
				while dx < to:
					_pen.draw_rect(Rect2(dx, base - 3, 2.5, 2.5), Color(INK, 0.3))
					dx += 9.0
