class_name Hud
extends CanvasLayer
## Everything drawn on top of the game: bars, crosshair, seed marker, subtitles, cards.

const FONT := preload("res://assets/fonts/PixelifySans.ttf")
const INK := Color(0.10, 0.09, 0.08)
const PAPER := Color(0.99, 0.96, 0.88)
const GREEN := Color(0.55, 0.78, 0.27)
const ROT := Color(0.42, 0.26, 0.13)
const SEED_COLOR := Color(1.0, 0.62, 0.22)
const DANGER := Color(0.95, 0.30, 0.22)
const HINT_STAYS := 1.1  ## seconds the very first tips are shown big before they go to their corner
const FIRST_TIPS := 4  ## after that everybody knows where to look
enum Tips { CORNER, MIDDLE, OFF }

static var tips_shown := 0

const TASK_AT := 40.0
const TIP_AT := Vector2(34.0, 86.0)

var hero: Avocado
var seed_body: Seed
var cat: Cat
var sneak: Sneak  ## when somebody is asleep: how loud is it in here?
var exit_point := Vector3.INF  ## an arrow points here
var exit_label := Story.MARK_OUT

var fighting := false  ## bars, crosshair and markers
var bare := false  ## in the end there is nothing left to count: only what he wants to do, and nothing else
var seed_matters := true  ## off where he has something else to do than looking for it
var boss_awake := false  ## its bar at the top
var boss: Node3D  ## whose energy that is, when it is not the cat's
var boss_name := Story.BOSS_NAME
var thief: Node3D  ## who has his seed, when it is not the cat, and what it says there
var thief_label := ""
var pocket: Pocket  ## what is in his belly is shown next to the seed
var bag := []  ## [model, how many]: what he carries around in his belly
var hugs := false  ## there is somebody to hug
var slots_aside := false  ## the row of things is a shopping list: small, in the corner, and only there when something happens to it
var warm := -1.0  ## 0..1 around the crosshair: something in his belly is getting warm...
var fuse := -1.0  ## ...or it is hot, and this is how many seconds are left
var tags := []  ## words that hang in the air: [place, text, bright]
var aimed := ""  ## under the crosshair: what he could do with what he looks at
var hold := 0.0  ## 0..1 while a button is held to do something
var task := ""  ## what he is trying to do right now
var _paper: Control
var _bold: Font
var _icon: ImageTexture
var _energy := 1.0
var _energy_ghost := 1.0
var _fresh_ghost := 1.0
var _flash := 0.0
var _hint := ""
var _hint_time := 0.0
var _hint_in := 0.0
var _hint_age := 0.0  ## seconds since this one was new
var _hint_big := false  ## it starts in the middle
var _waiting := []  ## a tip that came while somebody was talking
var _silence := 0.0  ## for how long nobody has said anything
var _subtitle := ""
var _letters := 0.0
var _speaker := ""
var next_key := ""  ## this key brings the next line, "" when there is nothing to wait for
var _sticker_view: Control
var _caption: PanelContainer  ## what somebody says, on a dark strip so it can be read everywhere
var _caption_name: Label
var _caption_text: Label
var _mumble := 0.0
var _bars := 0.0
var _want_bars := 0.0
var _boss_in := 0.0
var _card: Array[String] = []
var _card_light := false  ## dark letters on a bright background
var _card_in := 0.0
var _card_dark := 0.0
var _name_card := 0.0
var _name := ""
var _name_line := ""
var _name_y := 0.30
var _empty := 0.0
var _new_look := ""  ## the sticker he just found
var _look_time := 0.0
var _note := ""
var skip_hold := 0.0  ## 0..1 while the skip button is held
var _skip_show := 0.0
var _note_time := 0.0
var _slots := {}
var _slot_icons := {}
var _slot_words := {}  ## "1/2" on one of them
var _slot_pop := {}  ## something has just happened to it, 1..0
var _slots_for := 0.0  ## seconds the shopping list stays
var _slots_in := 0.0
var _steps := []  ## what to do about somebody, in pictures, see show_steps()
var _step_now := -1
var _step_pop := 0.0
var _tool_size := [96.0, 66.0]
var _bow_icon: ImageTexture
var _faces := {}  ## the cat on the noise meter: asleep, peeking, awake
var _sneak_in := 0.0
var _task_in := 0.0
var _task_was := ""
var _help := false
var _time := 0.0
var _fade: ColorRect
var _hands := Vector2(-1.0, -1.0)  ## the last thing in this game needs two buttons, one for each hand
var _hands_text := ""
var _hands_in := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bold = Ui.bold()
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0.09, 0.11, 0.08, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_all)
	add_child(_fade)
	add_child(_paper)
	_make_caption()
	_sticker_view = Control.new()
	_sticker_view.size = Vector2(300, 200)
	_sticker_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticker_view.visible = false
	_sticker_view.draw.connect(func() -> void:
		if _new_look != "":
			Sticker.paint(_sticker_view, Story.hero_name(), _new_look, Vector2(300, 200)))
	add_child(_sticker_view)
	_icon = portrait()
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_draw_faces()


func _make_caption() -> void:
	_caption = PanelContainer.new()
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.05, 0.05, 0.05, 0.62)
	strip.set_content_margin_all(12.0)
	strip.content_margin_left = 24.0
	strip.content_margin_right = 24.0
	strip.anti_aliasing = false
	_caption.add_theme_stylebox_override("panel", strip)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.visible = false
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_caption.add_child(rows)
	_caption_name = _caption_line(rows, _bold, 28, Color(1.0, 0.86, 0.35))
	_caption_text = _caption_line(rows, FONT, 34, PAPER)
	_caption_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(_caption)


func _caption_line(rows: Control, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(l)
	return l


func _place_caption() -> void:
	_caption.visible = _subtitle != ""
	if not _caption.visible:
		return
	_caption_text.visible_characters = int(_letters)
	var s := _paper.size
	_caption.reset_size()
	_caption.position = Vector2((s.x - _caption.size.x) * 0.5, s.y * (0.875 if is_film() else 0.89) - _caption.size.y)


## A tiny portrait, taken straight from the avocado's own voxels.
static func portrait(with_face := true) -> ImageTexture:
	var g := VoxelGrid.load_vox(HeroModel.BODY)
	var img := Image.create(g.nx + 4, g.ny + 4, false, Image.FORMAT_RGBA8)
	for y in g.ny:
		for x in g.nx:
			for z in range(g.nz - 1, -1, -1):
				var v := g.cells[g.index(x, y, z)]
				if v != 0:
					var c := g.palette[v].linear_to_srgb()
					c.a = 1.0
					img.set_pixel(x + 2, g.ny + 1 - y, c)
					break
	var shape := img.duplicate() as Image
	for y in g.ny + 4:
		for x in g.nx + 4:
			if shape.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var p := Vector2i(x, y) + d
				if Rect2i(Vector2i.ZERO, img.get_size()).has_point(p) and shape.get_pixelv(p).a > 0.0:
					img.set_pixel(x, y, Color(0.14, 0.27, 0.07))
					break
	if not with_face:
		return ImageTexture.create_from_image(img)
	for e: Vector2i in [Vector2i(11, 16), Vector2i(26, 16)]:
		for y in 7:
			for x in 7:
				if Vector2(x - 3, y - 3).length() < 3.4:
					img.set_pixel(e.x + x, e.y + y, INK)
	for m: Vector2i in [Vector2i(18, 24), Vector2i(19, 25), Vector2i(20, 26), Vector2i(21, 26), Vector2i(22, 26), Vector2i(23, 25), Vector2i(24, 24)]:
		img.set_pixelv(m, INK)
	return ImageTexture.create_from_image(img)


# --- called by the game ----------------------------------------------------------

func fade(to_dark: bool, seconds: float, color := Color(0.09, 0.11, 0.08)) -> void:
	if not to_dark and Loading.is_opening():  # one curtain is enough
		_fade.color = Color(color, 0.0)
		await get_tree().create_timer(seconds, false).timeout
		return
	var from := _fade.color.a
	_fade.color = Color(color, from)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0 if to_dark else 0.0, seconds)
	await t.finished


## One bright frame.
func blink(color: Color, seconds: float) -> void:
	_fade.color = color
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, seconds)


## A few words and the keys they are about, like "Hold {use} Throw". See prompt.gd.
##
## Nobody can read two things at once: while somebody talks, a tip waits for the end of the
## conversation. Only what is urgent does not.
func hint(text: String, seconds := 4.0, urgent := false) -> void:
	var line := _fill(text)
	var is_new := line != _hint or _hint_time <= 0.0
	if is_new and not urgent and (_subtitle != "" or _silence < 0.4):
		_waiting = [text, seconds]
		return
	_waiting.clear()
	if is_new:
		Playtest.write("hint", text)
		_hint_age = 0.0
		_hint_in = 0.0
		_hint_big = tips_shown < FIRST_TIPS
		if tips() != Tips.OFF:
			tips_shown += 1
			Sfx.play("ui", 0.35, 1.35)
	_hint = line
	_hint_time = maxf(seconds * 1.4, 5.0)


static func tips() -> int:
	return int(Save.read("game", "tips"))


## One key for people who do not want to be told, and for people who do.
func toggle_tips() -> void:
	var on := tips() == Tips.OFF
	Save.write("game", "tips", Tips.CORNER if on else Tips.OFF)
	Playtest.write("tips on" if on else "tips off")
	Sfx.play("ui", 0.5, 1.2 if on else 0.8)
	_hint_age = 0.0
	_hint_in = 0.0
	_hint_big = false
	note(tr(Story.TIPS_ON if on else Story.TIPS_OFF))


func _fill(text: String) -> String:
	return tr(text).format({"name": Story.hero_name(), "other": Story.other_name()})


## What he plays with right now: the keys in the hints change with it.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		Prompt.pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		Prompt.pad = false


func is_hinting(text: String) -> bool:
	return _hint_time > 0.0 and _hint == _fill(text)


## Two buttons at once, in the middle, also for whoever has turned the tips off. How far each of them
## is pressed, or -1 for nothing at all.
func both(left: float, right: float, text := "") -> void:
	_hands = Vector2(left, right)
	if text != "" and text != _hands_text:
		_hands_text = text
		_hands_in = 0.0
	if left < 0.0:
		_hands_text = ""


func clear_hint() -> void:
	_hint_time = 0.0
	_waiting.clear()


func say(text: String) -> void:
	_subtitle = _fill(text)
	_letters = 0.0
	if text == "":
		_speaker = ""
	_caption_name.visible = _speaker != ""
	_caption_name.text = _speaker
	_caption_text.text = _subtitle
	var wide := _paper.size.x * 0.66
	_caption_text.custom_minimum_size.x = minf(FONT.get_string_size(_subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 8.0, wide)
	_caption_text.size = Vector2(_caption_text.custom_minimum_size.x, 0.0)  # or it is as narrow as the last line for one frame, and very tall
	_place_caption()


## Is somebody still busy saying it?
func is_typing() -> bool:
	return _subtitle != "" and _letters < _subtitle.length()


func finish_typing() -> void:
	_letters = 9999.0


func is_film() -> bool:
	return _want_bars > 0.5


## Somebody pressed a key during a film: show how to skip it.
func offer_skip() -> void:
	_skip_show = 2.6


func cinema(on: bool) -> void:
	_want_bars = 1.0 if on else 0.0
	_skip_show = 0.0
	if not on:
		_subtitle = ""


## Someone speaks: a name, a line, and a bit of mumbling.
func talk(who: String, text: String) -> void:
	_speaker = tr(who)
	say(text)


func boss_card(seconds: float) -> void:
	name_card(Story.BOSS_NAME, Story.BOSS_LINE, seconds)


func name_card(title_text: String, line: String, seconds: float, height := 0.30) -> void:
	_name_y = height
	_name = tr(title_text)
	_name_line = tr(line)
	_name_card = seconds


## A row of things to find: {"part_twine": false, ...}. Dark until found.
func set_slots(list: Dictionary) -> void:
	_slots = list
	for model: String in list:
		if not _slot_icons.has(model):
			_slot_icons[model] = _icon_of("res://assets/props/%s.vox" % model)


## The shopping list comes in from above and goes away again.
func show_slots(seconds: float) -> void:
	_slots_for = maxf(_slots_for, seconds)


func tick_slot(model: String, quietly := false) -> void:
	_slots[model] = true
	_slot_words.erase(model)
	if not quietly:
		_slot_pop[model] = 1.0
		show_slots(4.5)


## So many of them, and so many there should be.
func count_slot(model: String, many: int, of: int) -> void:
	_slot_words[model] = "%d/%d" % [many, of]
	_slot_pop[model] = 1.0
	show_slots(4.0)


## What to do about her, in three pictures, and which one of them it is right now. [] and it is gone.
## A picture is the name of a model, and what goes on there: ">" in it goes, "v" from above.
func show_steps(list: Array, now: int) -> void:
	if list != _steps:
		_steps = list
		_step_now = -1
		for one: String in list:
			var model := one.get_slice(" ", 0)
			if not _slot_icons.has(model):
				_slot_icons[model] = _blender_icon() if model == "blender" else _icon_of("res://assets/props/%s.vox" % model)
	if now != _step_now:
		_step_now = now
		_step_pop = 1.0


## From the front she is mostly glass, and nobody would see that.
func _blender_icon() -> ImageTexture:
	const ROWS := ["................", "..ggggggggggg...", "..gwwwwwwwwwghh.", "..gw.......wg.h.", "..gw.......wg.h.", "...gw.....wg..h.", "...gw.....wg.hh.", "...gwooooowghh..", "...gwooooowg....", "....gooooog.....", "....kkkkkkk.....", "...rrrrrrrrr....", "...rryrrryrr....", "..rrrrrrrrrrr...", "..rrryyyyyrrr...", "..kkkkkkkkkkk..."]
	const INKS := {"g": Color("5b7f92"), "w": Color("cfe6ef"), "h": Color("33333b"), "o": Color("e2814f"), "k": Color("33333b"), "r": Color("c62c2e"), "y": Color("ffe27a")}
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var c: String = ROWS[y][x]
			if INKS.has(c):
				img.set_pixel(x, y, INKS[c])
	return ImageTexture.create_from_image(img)


## The front of a voxel model as a small picture.
func _icon_of(path: String) -> ImageTexture:
	var g := VoxelGrid.load_vox(path)
	var from_top := g.ny < 4
	var from_side := g.nx < 4 and not from_top
	var tall := g.nz if from_top else g.ny
	var wide := g.nz if from_side else g.nx
	var deep := g.ny if from_top else (g.nx if from_side else g.nz)
	var img := Image.create(wide, tall, false, Image.FORMAT_RGBA8)
	for y in tall:
		for x in wide:
			for z in range(deep - 1, -1, -1):
				var v := g.cells[g.index(x, z, y) if from_top else (g.index(z, y, x) if from_side else g.index(x, y, z))]
				if v != 0:
					var c := g.palette[v].linear_to_srgb()
					c.a = 1.0
					img.set_pixel(x, y if from_top else tall - 1 - y, c)
					break
	return ImageTexture.create_from_image(img)


func card(lines: Array[String], dark := 0.55, on_light := false) -> void:
	_card = lines.duplicate()
	for i in _card.size():
		_card[i] = _fill(_card[i])
	_card_in = 0.0
	_card_dark = dark
	_card_light = on_light


## He found a sticker: show it, and how many there are.
func sticker_card(look: String) -> void:
	_new_look = look
	_look_time = 4.2
	_sticker_view.queue_redraw()


func _draw_sticker(s: Vector2) -> void:
	var a := minf(clampf(_look_time * 3.0, 0.0, 1.0), clampf((4.2 - _look_time) * 6.0, 0.0, 1.0))
	var size := Vector2(300, 200)
	var pop := 1.0 + 0.25 * maxf(0.0, 1.0 - (4.2 - _look_time) * 5.0)
	var at := Vector2(s.x - 350.0, 150.0 - (1.0 - a) * 40.0)
	_sticker_view.visible = true
	_sticker_view.modulate.a = a
	_sticker_view.scale = Vector2.ONE * pop
	_sticker_view.pivot_offset = size * 0.5
	_sticker_view.rotation = 0.06 * sin(_time * 2.2)
	_sticker_view.position = at
	_text(_bold, Vector2(at.x - 20, at.y + 236), tr(Story.NEW_STICKER), 30, Color(PAPER, a), HORIZONTAL_ALIGNMENT_CENTER, 340)
	_text(FONT, Vector2(at.x - 20, at.y + 268), "%d / %d" % [Sticker.found().size(), Sticker.LOOKS.size()], 26, Color(PAPER, a * 0.9), HORIZONTAL_ALIGNMENT_CENTER, 340)
	_text(FONT, Vector2(at.x - 20, at.y + 298), tr(Story.STICKER_WHERE), 22, Color(PAPER, a * 0.75), HORIZONTAL_ALIGNMENT_CENTER, 340)


## A small line in the corner.
func note(text: String, seconds := 2.5) -> void:
	_note = text
	_note_time = seconds


func toggle_help(on: bool) -> void:
	_help = on


func hurt_flash() -> void:
	_flash = 1.0


func reset_bars() -> void:
	_energy = 1.0
	_energy_ghost = 1.0
	_fresh_ghost = 1.0


# --- drawing -----------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_hint_time -= delta
	_note_time -= delta
	_skip_show -= delta
	_look_time -= delta
	_empty -= delta
	_hint_in = minf(_hint_in + delta * 5.0, 1.0)
	_hands_in = minf(_hands_in + delta * 0.9, 1.0)
	_hint_age += delta
	_silence = 0.0 if _subtitle != "" else _silence + delta
	if _subtitle != "" and _hint_big and _hint_age < HINT_STAYS:  # make room
		_hint_age = HINT_STAYS
	if not _waiting.is_empty() and _silence >= 0.4:
		hint(_waiting[0], _waiting[1])
	_letters += delta * 34.0
	_mumble -= delta
	if _speaker != "" and _letters < _subtitle.length() and _mumble <= 0.0:
		_mumble = randf_range(0.10, 0.16)
		Sfx.play("mumble", 0.6, randf_range(1.05, 1.45))
	_bars = lerpf(_bars, _want_bars, 1.0 - exp(-7.0 * delta))
	_slots_for -= delta
	_slots_in = lerpf(_slots_in, 1.0 if _slots_for > 0.0 and fighting else 0.0, 1.0 - exp(-7.0 * delta))
	for model: String in _slot_pop:
		_slot_pop[model] = maxf(float(_slot_pop[model]) - delta * 1.4, 0.0)
	_step_pop = maxf(_step_pop - delta * 2.5, 0.0)
	_boss_in = lerpf(_boss_in, 1.0 if fighting and boss_awake and _boss_energy() > 0.0 else 0.0, 1.0 - exp(-6.0 * delta))
	_sneak_in = lerpf(_sneak_in, 1.0 if fighting and sneak and sneak.state != Sneak.State.OFF else 0.0, 1.0 - exp(-7.0 * delta))
	if task != _task_was:
		_task_was = task
		_task_in = 0.0
	_task_in = minf(_task_in + delta * 1.5, 1.0)
	_card_in = minf(_card_in + delta * 1.6, 1.0)
	_name_card -= delta
	_flash = maxf(_flash - delta * 1.8, 0.0)
	var who: Node3D = boss if boss else cat as Node3D
	if who:
		_energy = lerpf(_energy, float(who.get("energy")) / float(who.get("energy_max")), 1.0 - exp(-14.0 * delta))
		_energy_ghost = maxf(_energy, _energy_ghost - delta * 0.12)
	if hero:
		_fresh_ghost = maxf(hero.freshness / 100.0, _fresh_ghost - delta * 0.12)
	_place_caption()
	_paper.queue_redraw()


func _text(font: Font, at: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER, width := -1.0, outline := 8) -> void:
	if outline > 0:
		_paper.draw_multiline_string_outline(font, at, text, align, width, size, -1, outline, Color(INK, color.a * 0.85))
	_paper.draw_multiline_string(font, at, text, align, width, size, -1, color)


func _centered(font: Font, y: float, text: String, size: int, color: Color, outline := 8) -> void:
	var w := _paper.size.x
	_text(font, Vector2(w * 0.1, y), text, size, color, HORIZONTAL_ALIGNMENT_CENTER, w * 0.8, outline)


func _bar(rect: Rect2, share: float, ghost: float, color: Color) -> void:
	_paper.draw_rect(rect.grow(5), INK)
	_paper.draw_rect(rect, Color(0.24, 0.22, 0.20))
	_paper.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ghost, 0, 1), rect.size.y)), Color(PAPER, 0.85))
	var fill := Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0, 1), rect.size.y))
	_paper.draw_rect(fill, color)
	_paper.draw_rect(Rect2(fill.position, Vector2(fill.size.x, rect.size.y * 0.32)), Color(1, 1, 1, 0.22))


func _draw_all() -> void:
	var s := _paper.size
	if _flash > 0.0:
		_edges(DANGER, _flash * 0.55)
	if fighting and hero and not bare:
		if hero.freshness < 30.0:
			_edges(ROT, 0.35 + 0.15 * sin(_time * 5.0))
		_draw_limes()
		_draw_freshness(s)
		_draw_seed_marker(s)
		_draw_tags()
		_draw_crosshair(s)
	if exit_point != Vector3.INF:
		_marker(s, exit_point, Color(1.0, 0.92, 0.55), exit_label)
	if _boss_in > 0.02:
		_draw_boss(s)
		if not _steps.is_empty():
			_draw_steps(s)
	if _sneak_in > 0.02:
		_draw_sneak(s)
	if fighting and task != "":
		_draw_task(s)
	if not _slots.is_empty():
		_draw_slots(s)
	if _hint_time > 0.0:
		_draw_hint(s)
	if _look_time > 0.0:
		_draw_sticker(s)
	elif _sticker_view.visible:
		_sticker_view.visible = false
	if _bars > 0.01:
		var h := s.y * 0.105 * _bars
		_paper.draw_rect(Rect2(0, 0, s.x, h), Color(0.04, 0.04, 0.04))
		_paper.draw_rect(Rect2(0, s.y - h, s.x, h), Color(0.04, 0.04, 0.04))
	if is_film() and (_skip_show > 0.0 or skip_hold > 0.0):
		_draw_skip(s)
	if next_key != "" and _subtitle != "" and not is_typing():
		_draw_next()
	if _hands_text != "":
		_draw_hands(s)
	if _note_time > 0.0:
		_text(FONT, Vector2(s.x - 430, s.y - 36), _note, 26, Color(PAPER, minf(_note_time * 2.0, 0.8)), HORIZONTAL_ALIGNMENT_RIGHT, 400)
	if _name_card > 0.0:
		var a := clampf(_name_card * 3.0, 0.0, 1.0)
		_centered(_bold, s.y * _name_y, _name, 110, Color(PAPER, a), 22)
		_centered(FONT, s.y * _name_y + 52, _name_line, 34, Color(SEED_COLOR, a))
	if _help:
		_draw_help(s)
	if not _card.is_empty():
		_draw_card(s)


func _draw_skip(s: Vector2) -> void:
	var a := 1.0 if skip_hold > 0.0 else clampf(_skip_show * 2.0, 0.0, 0.9)
	var line := Prompt.cut(tr(Story.SKIP))
	var wide := Prompt.width(line, 0.62)
	var at := Vector2(s.x - 36.0 - wide, s.y - 46.0)
	Prompt.draw(_paper, line, at, 0.62, a, 1.0 if skip_hold > 0.0 else 0.0)
	_paper.draw_rect(Rect2(at.x, s.y - 18.0, wide, 6), Color(PAPER, 0.25 * a))
	_paper.draw_rect(Rect2(at.x, s.y - 18.0, wide * clampf(skip_hold, 0.0, 1.0), 6), Color(SEED_COLOR, a))


func _draw_hands(s: Vector2) -> void:
	var line := Prompt.cut(tr(_hands_text))
	var a := smoothstep(0.0, 1.0, _hands_in)
	var at := Vector2(s.x * 0.5 - Prompt.width(line, 1.0) * 0.5, s.y * 0.855)
	if _subtitle != "":
		at.y = minf(at.y, _caption.position.y - 54.0)
	var which := 0
	for part: Variant in line:
		var press := 0.0
		if part is Array:
			press = _hands[mini(which, 1)]
			which += 1
		Prompt.draw(_paper, [part], at, 1.0, a, press)
		at.x += Prompt.width([part], 1.0) + Prompt.GAP


## Read it already? This is how to go on.
func _draw_next() -> void:
	var key := Prompt.cut("{%s}" % next_key)
	var a := 0.55 + 0.45 * sin(_time * 5.0)
	var k := 0.5
	var at := _caption.position + Vector2(_caption.size.x + 14.0, _caption.size.y * 0.5)
	Prompt.draw(_paper, key, at, k, 0.9, clampf(a, 0.0, 1.0) * 0.6)
	var tip := at + Vector2(Prompt.width(key, k) + 24.0 + sin(_time * 5.0) * 2.0, 0)
	for pair: Array in [[4.0, INK], [0.0, SEED_COLOR]]:
		_paper.draw_colored_polygon([tip + Vector2(pair[0], 0), tip + Vector2(-11 - pair[0], -9 - pair[0]), tip + Vector2(-11 - pair[0], 9 + pair[0])], pair[1])


## The names of the limes nearby, so nobody takes them for cucumber.
func _draw_limes() -> void:
	var cam := _paper.get_viewport().get_camera_3d()
	if cam == null:
		return
	for l: Node3D in get_tree().get_nodes_in_group("limes"):
		var gap := l.global_position.distance_to(hero.global_position)
		var at := l.global_position + Vector3.UP * 0.85
		if gap < 15.0 and not cam.is_position_behind(at):
			_text(_bold, cam.unproject_position(at) - Vector2(100, 4), tr(Story.LIME), 24, Color(0.80, 0.98, 0.42, clampf((15.0 - gap) * 0.4, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, 200)


## Three pictures below her name. One of them is big and bright: that is what to do now.
func _draw_steps(s: Vector2) -> void:
	const SIZE := 58.0
	const APART := 46.0
	var y := lerpf(-90.0, 96.0, _boss_in)
	var x := s.x * 0.5 - (_steps.size() * SIZE + (_steps.size() - 1) * APART) * 0.5
	for i in _steps.size():
		var one: String = _steps[i]
		var now := i == _step_now
		var c := Vector2(x + SIZE * 0.5, y + SIZE * 0.5)
		var half := SIZE * 0.5 * ((1.16 + 0.30 * _step_pop + 0.03 * sin(_time * 5.0)) if now else 0.86)
		var r := Rect2(c - Vector2.ONE * half, Vector2.ONE * half * 2.0)
		_paper.draw_rect(r.grow(5.0 if now else 3.0), SEED_COLOR if now else INK)
		_paper.draw_rect(r, PAPER if now else Color(0.36, 0.34, 0.32))
		var icon: ImageTexture = _slot_icons[one.get_slice(" ", 0)]
		var fit := minf((half * 2.0 - 12.0) / icon.get_width(), (half * 2.0 - 12.0) / icon.get_height())
		var dims := icon.get_size() * fit
		var way := one.get_slice(" ", 1) if one.contains(" ") else ""
		var aside := Vector2(5, 0) if way == ">" else (Vector2(0, 6) if way == "v" else Vector2.ZERO)
		_paper.draw_texture_rect(icon, Rect2(c + aside - dims * 0.5, dims), false, Color.WHITE if now else Color(0.62, 0.60, 0.58))
		if way != "":
			var tip := c + (Vector2(-half * 0.30, -half * 0.42) if way == ">" else Vector2(0, -half * 0.40)) + (Vector2(3.0 * sin(_time * 7.0), 0) if way == ">" else Vector2(0, 3.0 * sin(_time * 7.0))) * float(now)
			var d := Vector2.RIGHT if way == ">" else Vector2.DOWN
			for pen: Array in [[4.0, INK], [0.0, SEED_COLOR if now else Color(0.6, 0.5, 0.4)]]:
				var side := d.orthogonal() * (7.0 + float(pen[0]))
				_paper.draw_line(tip - d * (17.0 + float(pen[0])), tip - d * 6.0, pen[1], 5.0 + float(pen[0]) * 1.6)
				_paper.draw_colored_polygon([tip + d * (2.0 + float(pen[0]) * 1.3), tip - d * (8.0 + float(pen[0]) * 0.6) + side, tip - d * (8.0 + float(pen[0]) * 0.6) - side], pen[1])
		x += SIZE + APART
		if i < _steps.size() - 1:
			var m := Vector2(x - APART * 0.5, c.y)
			for pen: Array in [[3.0, INK], [0.0, PAPER]]:
				_paper.draw_colored_polygon([m + Vector2(7.0 + float(pen[0]), 0), m + Vector2(-6.0 - float(pen[0]) * 0.7, -8.0 - float(pen[0])), m + Vector2(-6.0 - float(pen[0]) * 0.7, 8.0 + float(pen[0]))], pen[1])


func _draw_slots(s: Vector2) -> void:
	if slots_aside and _slots_in < 0.01:
		return
	var size := 56.0 if slots_aside else 84.0
	var top := lerpf(-90.0, 34.0, _slots_in) if slots_aside else 28.0
	var x := s.x - 34.0 - _slots.size() * (size + 14.0) + 14.0 if slots_aside else s.x * 0.5 - _slots.size() * (size + 14.0) * 0.5
	for model: String in _slots:
		var found: bool = _slots[model]
		var pop: float = _slot_pop.get(model, 0.0)
		var r := Rect2(x, top, size, size).grow(10.0 * pop * absf(sin(pop * 9.0)))
		_paper.draw_rect(r.grow(4), INK)
		_paper.draw_rect(r, PAPER if found else Color(0.30, 0.28, 0.27))
		var icon: ImageTexture = _slot_icons[model]
		var fit := minf((size - 20.0) / icon.get_width(), (size - 20.0) / icon.get_height())
		var dims := icon.get_size() * fit
		_paper.draw_texture_rect(icon, Rect2(r.get_center() - dims * 0.5, dims), false, Color.WHITE if found or slots_aside else Color(0.12, 0.11, 0.11, 0.9))
		if slots_aside and found:  # ticked off
			var c := r.position + Vector2(size * 0.62, size * 0.72)
			for pen: Array in [[INK, 11.0], [Color(0.36, 0.74, 0.28), 6.0]]:
				_paper.draw_polyline([c + Vector2(-10, -2), c + Vector2(-1, 8), c + Vector2(17, -17)], pen[0], pen[1])
		elif _slot_words.has(model):
			_text(_bold, Vector2(r.position.x, r.end.y - 4.0), _slot_words[model], 28, SEED_COLOR, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		x += size + 14.0


func _edges(color: Color, strength: float) -> void:
	var s := _paper.size
	var clear := Color(color, 0.0)
	var c := Color(color, strength)
	var d := minf(s.x, s.y) * 0.22
	_paper.draw_polygon([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x - d, d), Vector2(d, d)], [c, c, clear, clear])
	_paper.draw_polygon([Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x - d, s.y - d), Vector2(d, s.y - d)], [c, c, clear, clear])
	_paper.draw_polygon([Vector2.ZERO, Vector2(0, s.y), Vector2(d, s.y - d), Vector2(d, d)], [c, c, clear, clear])
	_paper.draw_polygon([Vector2(s.x, 0), s, Vector2(s.x - d, s.y - d), Vector2(s.x - d, d)], [c, c, clear, clear])


func _boss_energy() -> float:
	return float(boss.get("energy")) if boss else (cat.energy if cat else 0.0)


func _draw_boss(s: Vector2) -> void:
	var w := minf(620.0, s.x * 0.5)
	var y := lerpf(-60.0, 58.0, _boss_in)
	var r := Rect2(s.x * 0.5 - w * 0.5, y, w, 20)
	_text(_bold, Vector2(r.position.x, y - 14), tr(boss_name), 30, PAPER, HORIZONTAL_ALIGNMENT_LEFT)
	_text(FONT, Vector2(r.position.x, y - 14), tr(Story.ENERGY), 22, Color(PAPER, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, w)
	_bar(r, _energy, _energy_ghost, Color(1.0, 0.78, 0.30).lerp(DANGER, 1.0 - _energy))
	for part: float in [0.33, 0.66]:
		_paper.draw_rect(Rect2(r.position.x + w * part - 2, y, 4, 20), INK)


func _draw_freshness(s: Vector2) -> void:
	var fresh := hero.freshness / 100.0
	var at := Vector2(34, s.y - 34)
	var wobble := sin(_time * 14.0) * 3.0 * _flash
	_paper.draw_texture_rect(_icon, Rect2(at.x + wobble, at.y - 104, 74, 104), false, Color.WHITE.lerp(Color(0.72, 0.5, 0.32), 1.0 - fresh))
	var seed_at := at + Vector2(37 + wobble, -40)
	if hero.has_seed:
		_paper.draw_circle(seed_at, 15.5, Color(0.42, 0.18, 0.05))
		_paper.draw_circle(seed_at, 12.5, Color(0.72, 0.33, 0.10))
		_paper.draw_rect(Rect2(seed_at + Vector2(-7, -8), Vector2(6, 4)), Color(0.92, 0.55, 0.28))
	var r := Rect2(at.x + 92, at.y - 34, minf(300.0, s.x * 0.24), 18)
	_text(_bold, Vector2(r.position.x, r.position.y - 13), tr(Story.OVER_BAR if Game.overripe else Story.FRESH_BAR), 24, PAPER, HORIZONTAL_ALIGNMENT_LEFT)
	_bar(r, fresh, _fresh_ghost, ROT.lerp(Color(0.62, 0.36, 0.62) if Game.overripe else GREEN, clampf(fresh * 1.25, 0.0, 1.0)))
	var best := hero.best_freshness / 100.0
	if best < 1.0:  # the part of him that will never be fresh again
		var gone := Rect2(r.position + Vector2(r.size.x * best, 0), Vector2(r.size.x * (1.0 - best), r.size.y))
		_paper.draw_rect(gone, Color(0.20, 0.13, 0.08))
		for x in range(4, int(gone.size.x), 9):
			_paper.draw_line(gone.position + Vector2(x, gone.size.y), gone.position + Vector2(minf(x + 7.0, gone.size.x), 0), Color(0.36, 0.23, 0.13), 3)
	if hero.can.bow:
		_draw_tools(s)
	elif pocket:
		_draw_pocket(s)
	elif not bag.is_empty():
		_draw_bag(s)
	if Game.overripe:
		_text(_bold, Vector2(s.x - 334, 62), Ui.clock(Game.clock), 40, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, 300)


# --- the noise meter ------------------------------------------------------------------

const FACE := [
	".k...........k.",
	"kkk.........kkk",
	"kpkk.......kkpk",
	"kkkkkkkkkkkkkkk",
	"kkkkkkkwkkkkkkk",
	"kkkkkkkwkkkkkkk",
	"kEEEEkwwwkFFFFk",
	"kEEEEkwwwkFFFFk",
	"kEEEEwwpwwFFFFk",
	"kkkkwwwbwwwkkkk",
	".kkkwwbwbwwkkk.",
	"..kkkwwwwwkkk..",
	"....kkkkkkk....",
]
const EYE_SHUT := ["....", "k..k", ".kk."]
const EYE_OPEN := ["gggg", "gkkg", "gggg"]


## Small pictures of the cat, drawn from letters.
func _draw_faces() -> void:
	var paint := {"k": Color("34343f"), "w": Color("f6f3ec"), "p": Color("eda3ae"), "b": Color("1e1c22"), "g": Color("a8e05a")}
	for mood: Array in [["asleep", EYE_SHUT, EYE_SHUT], ["peeking", EYE_SHUT, EYE_OPEN], ["awake", EYE_OPEN, EYE_OPEN]]:
		var img := Image.create(FACE[0].length(), FACE.size() - 3, false, Image.FORMAT_RGBA8)
		for y in range(3, FACE.size()):
			var row: String = FACE[y]
			for x in row.length():
				var c := row[x]
				if c == ".":
					continue
				if c in "EF":
					var eye: Array = mood[1] if c == "E" else mood[2]
					var dot: String = eye[y - 6][x - 1 if c == "E" else x - 10]
					img.set_pixel(x, y - 3, Color("7d7d8c") if dot == "k" and eye == EYE_SHUT else (paint["k"] if dot == "." else (paint["b"] if dot == "k" else paint["g"])))
				else:
					img.set_pixel(x, y - 3, paint[c])
		_faces[mood[0]] = ImageTexture.create_from_image(img)


func _draw_sneak(s: Vector2) -> void:
	var peeking := sneak.eye_open > 0.5
	var u := 5.0  # one pixel of the cat
	var at := Vector2(s.x * 0.5 - 37.5, lerpf(-120.0, 40.0, _sneak_in))
	if peeking:
		at += Vector2(sin(_time * 47.0), cos(_time * 39.0)) * 1.6
	# The ears stand up with the noise.
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(37.5 + side * 25.0, 4.0)
		var tall := lerpf(6.0, 24.0, sneak.ears) + (3.0 * sin(_time * 31.0) if sneak.ears > 0.5 else 0.0)
		var lean := side * lerpf(15.0, 3.0, sneak.ears)
		_paper.draw_colored_polygon([foot + Vector2(-13, 3), foot + Vector2(lean, -tall - 6), foot + Vector2(13, 3)], INK)
		_paper.draw_colored_polygon([foot + Vector2(-9, 2), foot + Vector2(lean, -tall), foot + Vector2(9, 2)], Color("34343f"))
		_paper.draw_colored_polygon([foot + Vector2(-4, 2), foot + Vector2(lean * 0.8, -tall * 0.6), foot + Vector2(4, 2)], Color("eda3ae"))
	var face: ImageTexture = _faces["peeking" if peeking else "asleep"]
	_paper.draw_texture_rect(face, Rect2(at, face.get_size() * u), false)
	var r := Rect2(s.x * 0.5 - 90.0, at.y + 62.0, 180.0, 11.0)
	var loud := sneak.noise
	_paper.draw_rect(r.grow(4), INK)
	_paper.draw_rect(r, Color(0.24, 0.22, 0.20))
	_paper.draw_rect(Rect2(r.position, Vector2(r.size.x * loud, r.size.y)), GREEN.lerp(SEED_COLOR, clampf(loud * 1.6, 0.0, 1.0)).lerp(DANGER, clampf(loud * 3.0 - 2.0, 0.0, 1.0)))
	_paper.draw_rect(Rect2(r.position.x + r.size.x * Sneak.PEEK_AT - 1.5, r.position.y, 3, r.size.y), INK)
	if sneak.humming:
		_text(_bold, Vector2(r.end.x + 20.0 + sin(_time * 40.0) * 1.2, r.end.y + 2.0), tr(Story.HUM), 24, Color(0.62, 0.86, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
		_paper.draw_rect(Rect2(r.end.x + 17.0, r.end.y + 9.0, 74.0, 10.0), INK)
		_paper.draw_rect(Rect2(r.end.x + 20.0, r.end.y + 12.0, 68.0 * sneak.hum_left(), 4.0), Color(0.62, 0.86, 1.0))
	elif not peeking and loud < 0.3:
		var z := fposmod(_time * 0.6, 1.0)
		_text(_bold, at + Vector2(82.0 + z * 14.0, 10.0 - z * 26.0), "z", 24, Color(PAPER, sin(z * PI)), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)


## What to do, small and out of the way.
func _draw_task(s: Vector2) -> void:
	var a := smoothstep(0.0, 1.0, _task_in)
	const top := TASK_AT
	_paper.draw_rect(Rect2(34, top, 14, 14), Color(INK, 0.9 * a))
	_paper.draw_rect(Rect2(37, top + 3, 8, 8), Color(SEED_COLOR, a))
	_text(FONT, Vector2(60, top + 15), _fill(task), 26, Color(PAPER, 0.92 * a), HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.3)


## One little stick for every toothpick, filling up while he stands on the ground.
func _draw_toothpicks(at: Vector2) -> void:
	var bow := hero.bow
	for i in bow.toothpicks:
		var from := at + Vector2(i * 22.0 + (randf_range(-3, 3) if _empty > 0.0 else 0.0), 0)
		var to := from + Vector2(13, -30)
		var full := clampf(bow.left - i, 0.0, 1.0)
		_paper.draw_line(from, to, INK, 11)
		_paper.draw_line(from.lerp(to, 0.04), from.lerp(to, 0.96), DANGER if _empty > 0.0 else Color(0.36, 0.32, 0.29), 5)
		if full > 0.0:
			_paper.draw_line(from.lerp(to, 0.04), from.lerp(to, 0.04 + 0.92 * full), Color(0.93, 0.76, 0.50) if full >= 1.0 else Color(0.66, 0.54, 0.38), 5)


func no_toothpicks() -> void:
	_empty = 0.45


## The two things he can hold, the one in his hand is bigger.
func _draw_tools(s: Vector2) -> void:
	var right := s.x - 34.0
	for i: int in [1, 0]:
		var active: bool = hero.tool == i
		_tool_size[i] = lerpf(_tool_size[i], 96.0 if active else 66.0, 0.25)
		var size: float = _tool_size[i]
		var r := Rect2(right - size, s.y - 34.0 - size, size, size)
		_paper.draw_rect(r.grow(5), SEED_COLOR if active else INK)
		_paper.draw_rect(r, PAPER if active else Color(PAPER, 0.55))
		var c := r.get_center()
		if i == 0:
			var k := size / 96.0
			var here := hero.has_seed
			_paper.draw_circle(c, 27 * k, Color(0.42, 0.18, 0.05, 1.0 if here else 0.35))
			if here:
				_paper.draw_circle(c, 22 * k, Color(0.72, 0.33, 0.10))
				_paper.draw_rect(Rect2(c + Vector2(-12, -14) * k, Vector2(10, 7) * k), Color(0.92, 0.55, 0.28))
		else:
			if _bow_icon == null:
				_bow_icon = _icon_of("res://assets/props/bow.vox")
			var dims := _bow_icon.get_size() * (size - 26.0) / _bow_icon.get_height()
			_paper.draw_texture_rect(_bow_icon, Rect2(c - dims * 0.5, dims), false, Color(1, 1, 1, 1.0 if active else 0.6))
			_draw_toothpicks(Vector2(r.get_center().x - hero.bow.toothpicks * 11.0 + 5.0, r.position.y - 16.0))
		right = r.position.x - 22.0
	var key := Prompt.cut("{swap}")
	Prompt.draw(_paper, key, Vector2(right + 6.0 - Prompt.width(key, 0.6), s.y - 62.0), 0.6)


## What sits in the hole in his belly right now, and what else could.
func _draw_pocket(s: Vector2) -> void:
	var there: PocketItem = pocket.inside
	var here := "seed" if hero.has_seed else (there.model if there else "")
	var other := "seed" if there else (pocket.last.model if is_instance_valid(pocket.last) else "")
	var right := s.x - 34.0
	for small: bool in [true, false]:
		var what := other if small else here
		if small and what == "":
			continue
		var size := 66.0 if small else 96.0
		var r := Rect2(right - size, s.y - 34.0 - size, size, size)
		_paper.draw_rect(r.grow(5), INK if small else SEED_COLOR)
		_paper.draw_rect(r, Color(PAPER, 0.55) if small else PAPER)
		var c := r.get_center()
		var k := size / 96.0
		if what in ["seed", ""]:
			var is_there: bool = hero.has_seed or (small and seed_body.is_loose())
			_paper.draw_circle(c, 27 * k, Color(0.42, 0.18, 0.05, 1.0 if is_there else 0.35))
			if is_there:
				_paper.draw_circle(c, 22 * k, Color(0.72, 0.33, 0.10))
				_paper.draw_rect(Rect2(c + Vector2(-12, -14) * k, Vector2(10, 7) * k), Color(0.92, 0.55, 0.28))
		else:
			if not _slot_icons.has(what):
				_slot_icons[what] = _icon_of(what)
			var icon: ImageTexture = _slot_icons[what]
			var dims := icon.get_size() * (size - 26.0) / maxf(icon.get_height(), icon.get_width())
			_paper.draw_texture_rect(icon, Rect2(c - dims * 0.5, dims), false, Color(1, 1, 1, 0.6 if small else 1.0))
		right = r.position.x - 22.0
	var key := Prompt.cut("{swap}")
	Prompt.draw(_paper, key, Vector2(right + 6.0 - Prompt.width(key, 0.6), s.y - 62.0), 0.6)


## Whatever he has picked up, and how much of it.
func _draw_bag(s: Vector2) -> void:
	var what: String = bag[0]
	if not _slot_icons.has(what):
		_slot_icons[what] = _icon_of("res://assets/props/%s.vox" % what)
	var r := Rect2(s.x - 34.0 - 96.0, s.y - 34.0 - 96.0, 96.0, 96.0)
	_paper.draw_rect(r.grow(5), SEED_COLOR if int(bag[1]) > 0 else INK)
	_paper.draw_rect(r, PAPER)
	var icon: ImageTexture = _slot_icons[what]
	var dims := icon.get_size() * 60.0 / maxf(icon.get_height(), icon.get_width())
	_paper.draw_texture_rect(icon, Rect2(r.get_center() + Vector2(0, -8) - dims * 0.5, dims), false, Color(1, 1, 1, 1.0 if int(bag[1]) > 0 else 0.35))
	_text(_bold, Vector2(r.position.x, r.end.y - 4.0), "%d" % int(bag[1]), 30, SEED_COLOR, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if bag.size() > 2:  # and he can do something with it
		var key := Prompt.cut("{swap}")
		Prompt.draw(_paper, key, Vector2(r.position.x - 16.0 - Prompt.width(key, 0.6), s.y - 62.0), 0.6)


func _draw_tags() -> void:
	var cam := _paper.get_viewport().get_camera_3d()
	if cam == null:
		return
	for t: Array in tags:
		if cam.is_position_behind(t[0]):
			continue
		var line := Prompt.cut(tr(t[1]))
		var k := 0.66 if t[2] else 0.52
		Prompt.draw(_paper, line, cam.unproject_position(t[0]) - Vector2(Prompt.width(line, k) * 0.5, 0), k, 1.0 if t[2] else 0.75)


func _draw_crosshair(s: Vector2) -> void:
	var c := s * 0.5
	if hero.tool == Avocado.Tool.BOW:
		_draw_string_sight(c)
		return
	_draw_call(c)
	if fuse >= 0.0:
		_draw_fuse(c)
	elif warm >= 0.0:
		_paper.draw_arc(c, 24, 0, TAU, 40, Color(INK, 0.55), 10)
		_paper.draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * clampf(warm, 0.0, 1.0), 40, Color(1.0, 0.86, 0.42), 6)
		var line := Prompt.cut(tr(Story.WARMING))
		Prompt.draw(_paper, line, c + Vector2(-Prompt.width(line, 0.56) * 0.5, 36), 0.56)
	if aimed != "":
		var line := Prompt.cut(tr(aimed))
		Prompt.draw(_paper, line, c + Vector2(-Prompt.width(line, 0.62) * 0.5, 52), 0.62)
		_paper.draw_arc(c, 17.0 + sin(_time * 7.0) * 1.5, 0, TAU, 40, Color(INK, 0.7), 8)
		_paper.draw_arc(c, 17.0 + sin(_time * 7.0) * 1.5, 0, TAU, 40, SEED_COLOR, 4)
	if not hero.has_seed and not hero.charging and not (pocket and pocket.inside):
		_paper.draw_circle(c, 2.5, Color(PAPER, 0.35))
		return
	if hero.charging:
		var r := lerpf(34.0, 15.0, hero.charge)
		_paper.draw_arc(c, r, 0, TAU, 40, Color(INK, 0.7), 7)
		_paper.draw_arc(c, r, -PI / 2, -PI / 2 + TAU * hero.charge, 40, SEED_COLOR if hero.charge < 1.0 else DANGER, 4)
	_paper.draw_circle(c, 5.0, Color(INK, 0.7))
	_paper.draw_circle(c, 3.0, PAPER)


## Seconds until it pops. Everybody can read a clock that runs out.
func _draw_fuse(c: Vector2) -> void:
	var beat := 1.0 - fmod(fuse, 1.0)  # a jump with every second
	var r := 30.0 + 5.0 * maxf(0.0, 1.0 - beat * 4.0)
	_paper.draw_arc(c, r, 0, TAU, 48, Color(INK, 0.6), 13)
	_paper.draw_arc(c, r, -PI / 2, -PI / 2 + TAU * clampf(warm, 0.0, 1.0), 48, DANGER if fuse < 2.0 and fmod(fuse, 0.3) < 0.15 else Color(1.0, 0.55, 0.22), 8)
	var words := str(ceili(fuse))
	var font := Ui.bold()
	var size := int(46.0 + 12.0 * maxf(0.0, 1.0 - beat * 4.0))
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := c + Vector2(-wide * 0.5, -46.0)
	_paper.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, INK)
	_paper.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 0.86, 0.42) if fuse > 2.0 else DANGER)


func _draw_call(c: Vector2) -> void:
	var share := maxf(hero.call_progress, hold)
	if share > 0.0:
		_paper.draw_arc(c, 34, 0, TAU, 40, Color(INK, 0.5), 11)
		_paper.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * share, 40, SEED_COLOR, 7)


## Four corners show what a toothpick would hit. The arrow up is "take me there", the one
## down is "come here".
func _draw_string_sight(c: Vector2) -> void:
	var bow := hero.bow
	_draw_call(c)
	_paper.draw_circle(c, 4.0, Color(INK, 0.7))
	_paper.draw_circle(c, 2.5, PAPER)
	if bow.target == "" or bow.is_busy():
		return
	# Something in between? Then the corners move to what he would really hit.
	var cam := _paper.get_viewport().get_camera_3d()
	if cam and not cam.is_position_behind(bow.target_at):
		var p := cam.unproject_position(bow.target_at)
		if p.distance_to(c) > 26.0:
			c = p
	var empty := bow.left < 1.0
	var grey := Color(0.55, 0.53, 0.50)
	if bow.target == "metal":
		for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			_paper.draw_line(c - d * 10, c + d * 10, Color(INK, 0.8), 8)
			_paper.draw_line(c - d * 10, c + d * 10, DANGER, 4)
		return
	var color := grey if empty else (SEED_COLOR if bow.target in ["cat", "seed"] else PAPER)
	var r := 17.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := c + corner * r
		for leg: Vector2 in [Vector2(-corner.x, 0), Vector2(0, -corner.y)]:
			_paper.draw_line(p - leg * 1.5, p + leg * 9.0, Color(INK, 0.75), 8)
			_paper.draw_line(p, p + leg * 8.0, color, 4)
	for arrow: Array in [[bow.target == "go", -1.0, Color(0.62, 0.88, 0.36)], [bow.target_pull in ["pull", "rip"], 1.0, Color(0.45, 0.78, 1.0)]]:
		if not arrow[0]:
			continue
		var away: float = arrow[1]
		var tip := c + Vector2(0, (32.0 + sin(_time * 8.0) * 2.5) * away)
		for pair: Array in [[Color(INK, 0.75), 9], [grey if empty else arrow[2], 4]]:
			_paper.draw_polyline([tip + Vector2(-8, -7 * away), tip, tip + Vector2(8, -7 * away)], pair[0], pair[1])


func _draw_seed_marker(s: Vector2) -> void:
	if hero.has_seed or not seed_matters:
		return
	var stolen := seed_body.state == Seed.State.STOLEN and (cat != null or thief != null)
	if stolen and thief:
		_marker(s, thief.global_position + Vector3.UP * 4.9, DANGER, thief_label)
		return
	var at := cat.rig.tail_tip.global_position if stolen else seed_body.global_position
	_marker(s, at + Vector3.UP * 0.7, DANGER if stolen else SEED_COLOR, Story.MARK_TAIL if stolen else Story.MARK_SEED)


## A little arrow above something, or at the edge of the screen when it is out of view.
func _marker(s: Vector2, at: Vector3, color: Color, label: String) -> void:
	var cam := _paper.get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.unproject_position(at)
	var behind := cam.is_position_behind(at)
	var margin := 70.0
	var frame := Rect2(Vector2(margin, margin + 40), s - Vector2(margin * 2, margin * 2 + 90))
	var bounce := sin(_time * 7.0) * 5.0
	if not behind and frame.has_point(p):
		var tip := p + Vector2(0, -8 + bounce)
		_paper.draw_colored_polygon([tip + Vector2(0, 3), tip + Vector2(-17, -23), tip + Vector2(17, -23)], INK)
		_paper.draw_colored_polygon([tip + Vector2(0, -3), tip + Vector2(-11, -19), tip + Vector2(11, -19)], color)
		_text(_bold, tip + Vector2(-150, -32), tr(label), 22, color, HORIZONTAL_ALIGNMENT_CENTER, 300)
		return
	var dir := (p - s * 0.5) * (-1.0 if behind else 1.0)
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	dir = dir.normalized()
	var half := frame.size * 0.5
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var e := frame.get_center() + dir * k + dir * bounce
	var side := dir.orthogonal()
	_paper.draw_colored_polygon([e + dir * 26, e - dir * 12 + side * 21, e - dir * 12 - side * 21], INK)
	_paper.draw_colored_polygon([e + dir * 18, e - dir * 7 + side * 13, e - dir * 7 - side * 13], color)


## Small and under the task, out of the way of everything else. There it keeps pressing its own key
## until he does it. The very first ones start big in the middle and fly there, so he knows where
## to look from then on. The little key at its end puts all of them away.
func _draw_hint(s: Vector2) -> void:
	var how := tips()
	var fresh := (1.0 - _hint_in) * (1.0 - _hint_in)
	var a := clampf(_hint_time * 3.0, 0.0, 1.0) * clampf(_hint_in * 4.0, 0.0, 1.0)
	var fold := Prompt.cut("{tips}")
	if how == Tips.OFF:  # there would be one
		var from := Vector2(TIP_AT.x + 14.0, TIP_AT.y + 20.0)
		Prompt.draw(_paper, fold, from, 0.46, a * 0.55)
		_text(_bold, from + Vector2(Prompt.width(fold, 0.46) + 10.0, 9.0), "?", 26, Color(PAPER, a * 0.55), HORIZONTAL_ALIGNMENT_LEFT)
		return
	var line := Prompt.cut(_hint)
	var home := 0.0 if how == Tips.MIDDLE else (smoothstep(HINT_STAYS, HINT_STAYS + 0.4, _hint_age) if _hint_big else 1.0)
	var big := 1.0 * minf(1.0, s.x * 0.56 / maxf(Prompt.width(line, 1.0), 1.0))
	var small := 0.66 * minf(1.0, s.x * 0.26 / maxf(Prompt.width(line, 0.66), 1.0))
	var k := lerpf(big, small, home)
	var wide := Prompt.width(line, k)
	var beat := fposmod(_time * 0.75, 1.0)
	var push := smoothstep(0.45, 0.58, beat) * (1.0 - smoothstep(0.80, 0.93, beat))
	var pad := lerpf(28.0, 18.0, home)
	var middle := Vector2(s.x * 0.5, s.y * 0.80)
	if _subtitle != "":
		middle.y = minf(middle.y, _caption.position.y - 58.0)
	middle = middle.lerp(Vector2(TIP_AT.x + pad + wide * 0.5 - fresh * 60.0 * home, TIP_AT.y + 22.0), home)
	var box := Rect2(middle - Vector2(wide * 0.5 + pad, lerpf(43.0 * k, 24.0, home)), Vector2(wide + pad * 2.0, lerpf(84.0 * k, 48.0, home)))
	_paper.draw_rect(box, Color(INK.lerp(SEED_COLOR, maxf(fresh, 0.55 * maxf(0.0, 1.0 - _hint_age * 1.6) * home)), 0.74 * a))
	_paper.draw_rect(Rect2(box.position, Vector2(6.0, box.size.y)) if home > 0.5 else Rect2(box.position.x, box.end.y - 5.0, box.size.x, 5.0), Color(SEED_COLOR, a))
	Prompt.draw(_paper, line, middle - Vector2(wide * 0.5, 0), k, a, push)
	if home > 0.5:
		var at := Vector2(box.end.x + 12.0, middle.y)
		Prompt.draw(_paper, fold, at, 0.40, a * 0.5)
		var x := at.x + Prompt.width(fold, 0.40) + 11.0
		for way: float in [-1.0, 1.0]:
			_paper.draw_line(Vector2(x - 5.0, at.y - 5.0 * way), Vector2(x + 5.0, at.y + 5.0 * way), Color(PAPER, a * 0.5), 3.0)


func _draw_help(s: Vector2) -> void:
	var rows := [["Walk", "{move}"], ["Jump", "{jump}"], ["Dash", "{dash}"], ["Seed: throw", "{use}"], ["Seed: slam", "{alt}"], ["Call the seed", "{call}"],
		["Bow: fly there", "{use}"], ["Bow: pull it here", "{alt}"], ["Seed or bow", "{swap}"], ["Magnet: pull, throw", "{use}"], ["Seed or magnet", "{swap}"], ["Hug", "{swap}"],
		["Through his eyes", "{view}"], ["Pause", "{pause}"], ["Start over", "{restart}"], ["Tips on or off", "{tips}"], ["This list", "{help}"]]
	var toy := "Magnet, magnet" if pocket else ("Hug" if hugs else "Bow, bow")  # what the others are called does not matter now
	rows = rows.filter(func(row: Array) -> bool:
		return not ["Bow", "bow", "Magnet", "magnet", "Hug"].any(func(t: String) -> bool: return t in str(row[0]) and not t in toy))
	var w := 380.0
	var step := 40.0
	var box := Rect2(s.x - w - 34, s.y * 0.76 - rows.size() * step - 24, w, rows.size() * step + 24)
	_paper.draw_rect(box, Color(INK, 0.78))
	_paper.draw_rect(Rect2(box.position, Vector2(5, box.size.y)), SEED_COLOR)
	for i in rows.size():
		var y := box.position.y + 32 + i * step
		_text(FONT, Vector2(box.position.x + 24, y + 8), tr(rows[i][0]), 24, PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		var key := Prompt.cut(rows[i][1])
		Prompt.draw(_paper, key, Vector2(box.end.x - 20 - Prompt.width(key, 0.56), y), 0.56)


## First line big, the rest small, the last one blinking.
func _draw_card(s: Vector2) -> void:
	var a := smoothstep(0.0, 1.0, _card_in)
	var ink := Color(0.20, 0.17, 0.12) if _card_light else PAPER
	var accent := Color(0.74, 0.36, 0.08) if _card_light else SEED_COLOR
	var outline := 0 if _card_light else 8
	_paper.draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.05, 0.04, _card_dark * a))
	var y := s.y * 0.36
	_centered(_bold, y, _card[0], 104, Color(Color(0.27, 0.44, 0.12) if _card_light else PAPER, a), 0 if _card_light else 24)
	y += 62
	for i in range(1, _card.size()):
		var last := i == _card.size() - 1
		if "{" in _card[i]:
			var line := Prompt.cut(_card[i])
			Prompt.draw(_paper, line, Vector2((s.x - Prompt.width(line, 0.9)) * 0.5, y + 14.0), 0.9, a, maxf(sin(_time * 4.0), 0.0))
			y += 48
			continue
		_centered(FONT, y, _card[i], 32, Color(accent, a * (0.65 + 0.35 * sin(_time * 3.5))) if last else Color(ink, a), outline)
		y += 48
