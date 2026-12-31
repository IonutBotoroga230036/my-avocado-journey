class_name LoadingShow
extends SubViewport
## What is on the loading screen: which chapter comes next, and a seed that hops along a row of dots
## to the half that waits for it. The further it gets, the more of the room is ready.
##
## There is nothing to press here. It is flat and small, so that all the time goes into the room, and
## it never keeps anybody waiting: when the room is ready the seed takes the rest in one jump.

signal finished

## The color of every chapter. The first one is for everything else.
const TONES := [Color("a9c25d"), Color("d9a63c"), Color("7391c4"), Color("e08a7a"), Color("9c86c2"), Color("d9774a"), Color("4f8f7a"), Color("96714c")]
const DOTS := 9
const HOP := 0.24  ## seconds from one dot to the next...
const REST := 0.10  ## ...and how long it sits there
const TALL := 230.0

var share := 0.0  ## how much of the next room is ready
var is_ready := false  ## all of it
var dark := false  ## no picture at all, only something very small that is still there

var _who := 0
var _quick := false
var _paper: Control
var _time := 0.0
var _on := 0  ## the dot it sits on
var _t := -1.0  ## 0..1 on its way to the next one, below 0 while it sits
var _rest := 0.3
var _last := false  ## the jump into the pit
var _home := false
var _home_for := 0.0
var _roll := 0.0
var _playing := false


func _init(which := 0, in_a_hurry := false) -> void:
	_who = which
	_quick = in_a_hurry


func _ready() -> void:
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper.draw.connect(_draw_all)
	add_child(_paper)


func play() -> void:
	_playing = true
	if Loading.hurry:
		while not is_ready:
			await get_tree().process_frame
		finished.emit()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # when a picture was late it goes on from where it was
	_time += delta
	_paper.queue_redraw()
	if not _playing or Loading.hurry:
		return
	if dark:
		_in_the_dark(delta)
		return
	if _home:
		_home_for += delta
		if _home_for > (0.18 if _quick else 0.42):
			_playing = false
			finished.emit()
	elif _t >= 0.0:
		_t += delta / (0.40 if _last else HOP)
		_roll += delta * 11.0
		if _t >= 1.0:
			_t = -1.0
			_rest = REST
			if _last:
				_home = true
				Sfx.play("plop", 0.6)
			else:
				_on += 1
	else:
		_rest -= delta
		if is_ready:
			_last = true
			_t = 0.0
		elif _rest <= 0.0 and _on < int(clampf(share, 0.0, 1.0) * (DOTS - 1)):
			_t = 0.0


## It is black, and it stays black. But one can hear it.
func _in_the_dark(delta: float) -> void:
	var before := _rest
	_rest += delta
	for beat: float in [0.55, 0.83]:
		if before < beat and _rest >= beat:
			Sfx.play("heart", 0.42 if beat < 0.6 else 0.30, 0.72)
	if _rest > 1.9:
		_rest = 0.0
		_on += 1
		if is_ready and _on >= 2:
			_playing = false
			finished.emit()


func _draw_the_dark() -> void:
	_paper.draw_rect(Rect2(Vector2.ZERO, _paper.size), Color.BLACK)
	var bright := 0.0
	if _playing:
		for beat: float in [0.55, 0.83]:
			bright += exp(-maxf(_rest - beat, 0.0) * 5.0) * float(_rest > beat) * (0.75 if beat < 0.6 else 0.6)
	var at := _paper.size * Vector2(0.5, 0.62)
	for ring: Array in [[78.0, 0.05], [48.0, 0.09], [26.0, 0.20], [11.0, 0.80]]:
		_paper.draw_circle(at, float(ring[0]), Color(0.72, 1.0, 0.42, clampf(float(ring[1]) * (0.25 + bright), 0.0, 1.0)))


func _dot(i: float) -> Vector2:
	var s := _paper.size
	return Vector2(lerpf(s.x * 0.27, s.x * 0.61, i / (DOTS - 1)), s.y * (0.52 if _title() == "" else 0.68))


## Where the half stands that waits. The curtain opens from there.
func waiting_place() -> Vector2:
	return Vector2(_paper.size.x * 0.72, _dot(0).y - 34.0)


func _title() -> String:
	return "" if _quick or _who <= 0 or _who > Story.CHAPTERS.size() else str(Story.CHAPTERS[_who - 1].name)


func _draw_all() -> void:
	if dark:
		_draw_the_dark()
		return
	var s := _paper.size
	var tone: Color = TONES[_who % TONES.size()]
	_paper.draw_rect(Rect2(Vector2.ZERO, s), tone)
	if _title() != "":
		_words((tr(Story.CHAPTER_LINE) % [_who, ""]).rstrip(" :"), s.y * 0.235, 44, Ui.INK, 0)
		_words(tr(_title()), s.y * 0.385, 132, Ui.PAPER, 30)
	# The row of dots. Where it has been there is nothing left.
	for i in range(1, DOTS):
		if i > _on:
			_paper.draw_circle(_dot(i) + Vector2(0, 30), 7.0, tone.darkened(0.45))
	var him := waiting_place()
	var pit := Doodle.pit_of(him, TALL)
	var from := _dot(_on)
	var at := from
	var flat := Vector2.ONE
	if _home:
		at = pit
	elif _t >= 0.0:
		at = from.lerp(pit if _last else _dot(_on + 1), _t)
		at.y -= sin(_t * PI) * (190.0 if _last else 62.0)
	else:
		var k := clampf(_rest / REST, 0.0, 1.0)
		flat = Vector2(1.0 + 0.22 * k, 1.0 - 0.22 * k)
	var bump := 1.0
	if _home:
		bump -= 0.16 * exp(-_home_for * 9.0) * cos(_home_for * 26.0)
	else:
		bump += 0.012 * sin(_time * 3.2)
	Doodle.half(_paper, him, TALL, 0.0, Doodle.Face.HAPPY if _home else Doodle.Face.LOOK, at, bump, 11.0, 1.0 if fmod(_time, 1.9) > 1.8 else 0.0)
	Doodle.seed_(_paper, at + Vector2(0, 8.0 * (1.0 - flat.y) / 0.22), 36.0, _roll, flat, 0.0 if _home else 8.0)
	if not _home:
		_words(tr("Loading"), s.y * (0.78 if _title() == "" else 0.92), 54, Ui.INK, 0, ".".repeat(1 + int(_time * 2.5) % 3))


## In the middle. What hangs on at the end does not push the rest around.
func _words(text: String, y: float, tall: int, color: Color, border: int, tail := "") -> void:
	tall = Ui.fit(Ui.BOLD, text, tall, _paper.size.x * 0.86)
	var at := Vector2((_paper.size.x - Ui.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x) * 0.5, y)
	if border > 0:
		_paper.draw_string_outline(Ui.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, border, Ui.INK)
	_paper.draw_string(Ui.BOLD, at, text + tail, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)
