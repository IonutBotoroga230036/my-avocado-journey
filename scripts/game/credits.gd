class_name Credits
extends Receipt
## The very last receipt. It is as long as the whole game: everybody who was in it, and everything he
## has done. It does not fit on any screen, so it goes past.

const PACE := 0.46  ## seconds for a line
const REST_AT := 0.80  ## this is how far down the page the printer is

var _fast := false
var _shown := 0.0  ## how much of the paper has come out


func fill_all(now: Dictionary, journey: Dictionary) -> void:
	_two = false
	_lines = [[GAP], [BIG, tr(Story.SHOP)], [SMALL, tr(Story.SHOP_LINE)], [RULE], [MID, tr(Story.CAST), "", ""], [RULE]]
	for i in Story.CAST_WHO.size():
		var who: String = Story.CAST_WHO[i]
		var name_ := tr(who)
		if who == "":
			name_ = Story.hero_name()
		elif who == "?":
			name_ = Story.other_name()
		_lines.append([ROW, "1 x %s" % name_, "", tr(Story.CAST_NOW[i])])
	_lines.append([GAP])
	_lines.append([RULE])
	_lines.append([MID, tr(Story.ALL_OF_IT), "", ""])
	_lines.append([RULE])
	for row: Array in Story.RECEIPT:
		var v := maxf(float(journey.get(row[0], 0.0)), float(now.get(row[0], 0.0)))
		if roundi(v) == 0 or row[0] == "stickers":
			continue
		_lines.append([ROW, tr(row[1]), "", _number(v)])
	_lines.append([ROW, tr("Stickers found"), "", "%d/%d" % [Sticker.found().size(), Sticker.LOOKS.size()]])
	_lines.append([RULE])
	_lines.append([MID, tr(Story.TOTAL), "", _number(float(journey.get("voxels", 0.0)))])
	_lines.append([MID, tr(Story.TIME), "", _clock(float(journey.get("time", 0.0)))])
	_lines.append([MID, tr(Story.FRESHNESS), "", tr(Story.NEVER_MIND)])
	_lines.append([RULE])
	for line: String in Story.THE_MAKERS:
		if line == "":
			_lines.append([GAP])
		elif line.begins_with("#"):
			_lines.append([SMALL, tr(line).substr(1)])
		else:
			_lines.append([HEAD, tr(line), "", ""])
	_lines.append([RULE])
	_lines.append([GAP])
	_lines.append([CODE])
	_lines.append([GAP])
	_lines.append([SMALL, tr(Story.THANKS)])
	_lines.append([BIG, tr(Story.FOR_YOU)])
	_lines.append([GAP])
	_all = 24.0
	for l: Array in _lines:
		_all += _tall(l[0])
	_all += 18.0


## The first press only makes the printer faster.
func hurry() -> bool:
	if _done >= _lines.size() and _settle >= 1.0:
		return false
	_fast = true
	return true


func _process(delta: float) -> void:
	_time += delta
	_wait -= delta * (9.0 if _fast else 1.0)
	_note_time -= delta
	while _wait <= 0.0 and _done < _lines.size():
		_done += 1
		var style: int = _lines[_done - 1][0]
		_wait += PACE * (1.7 if style == BIG else (0.7 if style in [RULE, GAP] else 1.0))
		if not _fast or _done % 3 == 0:
			Sfx.play("print", 0.34, randf_range(0.95, 1.05))
		if _done == _lines.size():
			Sfx.play("register", 0.8)
	var want := 24.0
	for i in _done:
		want += _tall(_lines[i][0])
	if _done == _lines.size():
		want = _all
		_settle = minf(_settle + delta * 0.6, 1.0)
	_shown = lerpf(_shown, want, 1.0 - exp(-7.0 * delta))
	_sheet.queue_redraw()


func _draw_sheet() -> void:
	var s := _sheet.size
	_sheet.draw_rect(Rect2(Vector2.ZERO, s), Color(0.075, 0.085, 0.065))
	var k := smoothstep(0.0, 1.0, _settle)
	var top := lerpf(s.y * REST_AT - _shown, minf(s.y - 40.0 - _all, (s.y - _all) * 0.5), k)
	_draw_paper(_sheet, Vector2(s.x * 0.5, top), 0.0, 1.0)
	if _done < _lines.size():  # the printer
		var y := s.y * REST_AT
		_sheet.draw_rect(Rect2(0, y, s.x, s.y - y), Color(0.075, 0.085, 0.065))
		_sheet.draw_rect(Rect2(s.x * 0.5 - WIDTH * 0.5 - 26.0, y - 5.0, WIDTH + 52.0, 13.0), Color(0.21, 0.24, 0.17))
		_sheet.draw_rect(Rect2(s.x * 0.5 - WIDTH * 0.5 - 26.0, y - 5.0, WIDTH + 52.0, 4.0), Color(0.33, 0.38, 0.26))
	elif _settle >= 1.0:
		var a := 0.65 + 0.35 * sin(_time * 3.5)
		var x := s.x * 0.5 + WIDTH * 0.5 + 20.0
		var room := s.x * 0.5 - WIDTH * 0.5 - 40.0
		_sheet.draw_string(_bold, Vector2(x, s.y - 46.0), tr(Story.ANY_KEY), HORIZONTAL_ALIGNMENT_CENTER, room, 28, Color(0.98, 0.72, 0.36, a))
		if _note_time > 0.0:
			_sheet.draw_multiline_string(_bold, Vector2(x, s.y - 120.0), _note, HORIZONTAL_ALIGNMENT_CENTER, room, 24, -1, Color(0.95, 0.92, 0.84, 0.85))
		else:
			var line := Prompt.cut(tr(Story.PICTURE))
			var small := minf(0.62, 0.62 * room / Prompt.width(line, 0.62))
			Prompt.draw(_sheet, line, Vector2(x + (room - Prompt.width(line, small)) * 0.5, s.y - 126.0), small, 0.95)
