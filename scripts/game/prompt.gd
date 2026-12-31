class_name Prompt
extends RefCounted
## What to press, drawn the way it looks on the desk: "Hold {use} Throw".
##
## Nobody reads while something is moving, but everybody sees a key. So whatever shows up during
## play is a few words long and goes through here.

const INK := Ui.INK
const PAPER := Ui.PAPER
const ORANGE := Ui.ORANGE
const EDGE := Color(0.66, 0.61, 0.52)  ## the side of a key
const GAP := 14.0

## What can stand between { and }, and how it looks on a controller. On a keyboard it is whatever
## he picked, see controls.gd.
const LOOKS := {
	"move": "stick:L", "forward": "stick:L", "back": "stick:L", "look": "stick:R", "jump": "round:A", "dash": "round:X", "call": "round:Y", "swap": "key:LB", "slam": "round:B", "use": "key:RT", "alt": "key:LT",
	"skip": "round:Y", "restart": "round:A", "help": "key:Back", "pause": "key:Start", "mute": "", "picture": "round:X", "view": "stick:R", "tips": "key:Up"}
const ROUND := {"A": Color(0.36, 0.70, 0.32), "B": Color(0.86, 0.32, 0.28), "X": Color(0.28, 0.54, 0.88), "Y": Color(0.93, 0.72, 0.22)}

const ARROWS := {"Up": Vector2.UP, "Down": Vector2.DOWN, "Left": Vector2.LEFT, "Right": Vector2.RIGHT}

static var pad := false  ## the last thing he touched was a controller
static var _known := {}


## Cuts a line into words and keys: "Hold {use} Throw" gives ["Hold", ["mouse:L"], "Throw"].
static func cut(text: String) -> Array:
	var out := []
	var left := text
	while left != "":
		var from := left.find("{")
		var to := left.find("}", from)
		if from < 0 or to < 0:
			out.append(left.strip_edges())
			break
		if left.substr(0, from).strip_edges() != "":
			out.append(left.substr(0, from).strip_edges())
		var look := _look(left.substr(from + 1, to - from - 1))
		if look != "":
			out.append([look])
		left = left.substr(to + 1)
	return out.filter(func(p: Variant) -> bool: return p is Array or p != "")


static func _look(what: String) -> String:
	if pad or not LOOKS.has(what):
		return LOOKS.get(what, "")
	match what:
		"move", "look":
			var four := ["forward", "left", "back", "right"] if what == "move" else ["look_up", "look_left", "look_down", "look_right"]
			var labels := four.map(func(action: String) -> String: return Controls.look_of(action).trim_prefix("key:"))
			return "mouse:" if labels.has("") else "keys:" + ",".join(labels)
	return Controls.look_of(what)


static func _key_width(look: String, k: float) -> float:
	var kind := look.get_slice(":", 0)
	var label := look.get_slice(":", 1)
	match kind:
		"keys": return label.split(",").size() * 50.0 * k - 6.0 * k
		"mouse": return 42.0 * k
		"round", "stick": return 54.0 * k
	if ARROWS.has(label):
		return 54.0 * k
	return maxf(54.0 * k, Ui.BOLD.get_string_size(_printed(label), HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * k)).x + 30.0 * k)


static func width(parts: Array, k := 1.0) -> float:
	var w := 0.0
	for p: Variant in parts:
		w += (_key_width(p[0], k) if p is Array else Ui.BOLD.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, int(38 * k)).x) + GAP * k
	return maxf(w - GAP * k, 0.0)


## Draws a line, `at` is the middle of its left end. `push` presses the keys down.
static func draw(c: Control, parts: Array, at: Vector2, k := 1.0, a := 1.0, push := 0.0, color := PAPER) -> void:
	var x := at.x
	for p: Variant in parts:
		if p is Array:
			_draw_key(c, p[0], Vector2(x, at.y), k, a, push)
			x += _key_width(p[0], k) + GAP * k
		else:
			var size := int(38 * k)
			var foot := Vector2(x, at.y + size * 0.33)
			if color != INK:
				c.draw_string_outline(Ui.BOLD, foot, p, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(INK, a * 0.85))
			c.draw_string(Ui.BOLD, foot, p, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, color.a * a))
			x += Ui.BOLD.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + GAP * k


static func _draw_key(c: Control, look: String, at: Vector2, k: float, a: float, push: float) -> void:
	var kind := look.get_slice(":", 0)
	var label := look.get_slice(":", 1)
	var wide := _key_width(look, k)
	match kind:
		"keys":
			var x := at.x
			for one in label.split(","):
				_cap(c, Rect2(x, at.y - 23.0 * k, 44.0 * k, 44.0 * k), one, 28.0 * k, a, push)
				x += 50.0 * k
		"mouse":
			_mouse(c, Rect2(at.x, at.y - 28.0 * k, wide, 56.0 * k), label, k, a, push)
		"round", "stick":
			var m := at + Vector2(wide * 0.5, push * 3.0 * k)
			c.draw_circle(m + Vector2(0, 4.0 * k * (1.0 - push)), 28.0 * k, Color(INK, a))
			c.draw_circle(m, 28.0 * k, Color(INK, a))
			c.draw_circle(m, 24.0 * k, Color(PAPER if kind == "stick" else ROUND.get(label, PAPER), a))
			if kind == "stick":
				c.draw_circle(m, 15.0 * k, Color(ORANGE, a))
			_letters(c, Rect2(m - Vector2(24, 24) * k, Vector2(48, 48) * k), label, 28.0 * k, Color(INK if kind == "stick" else Color.WHITE, a))
		_:
			_cap(c, Rect2(at.x, at.y - 27.0 * k, wide, 50.0 * k), label, 30.0 * k, a, push)


## What is really printed on that key: on a French keyboard W A S D are Z Q S D.
static func _printed(label: String) -> String:
	if pad:
		return label
	if label.length() != 1 or not OS.has_feature("pc") or DisplayServer.get_name() == "headless":
		return Ui.words(label)
	if not _known.has(label):
		var key := DisplayServer.keyboard_get_label_from_physical(OS.find_keycode_from_string(label))
		var text := OS.get_keycode_string(key)
		_known[label] = text if text.length() == 1 else label
	return _known[label]


static func _cap(c: Control, r: Rect2, label: String, size: float, a: float, push: float) -> void:
	var deep := r.size.y * 0.13
	var top := Rect2(r.position + Vector2(0, deep * push), r.size)
	c.draw_rect(Rect2(r.position + Vector2(0, deep * push), r.size + Vector2(0, deep * (1.0 - push))).grow(4), Color(INK, a))
	c.draw_rect(Rect2(r.position + Vector2(0, deep), r.size), Color(EDGE, a))
	c.draw_rect(top, Color(PAPER.lerp(ORANGE, push), a))
	c.draw_rect(Rect2(top.position, Vector2(top.size.x, 4)), Color(1, 1, 1, 0.7 * a))
	_letters(c, top, _printed(label), size, Color(INK, a))


static func _letters(c: Control, r: Rect2, label: String, size: float, color: Color) -> void:
	if ARROWS.has(label):
		var way: Vector2 = ARROWS[label]
		var m := r.get_center()
		c.draw_colored_polygon([m + way * size * 0.42, m - way * size * 0.26 + way.orthogonal() * size * 0.40, m - way * size * 0.26 - way.orthogonal() * size * 0.40], color)
		return
	size = Ui.fit(Ui.BOLD, label, int(size), r.size.x - 6.0)
	c.draw_string(Ui.BOLD, Vector2(r.position.x, r.get_center().y + size * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(size), color)


## `button` is L, R, M for the wheel, a number for the ones on the side, or nothing at all for
## just moving it.
static func _mouse(c: Control, r: Rect2, button: String, k: float, a: float, push: float) -> void:
	var line := 4.0 * k
	var cut_off := 6.0 * k
	for grown: float in [line, 0.0]:
		var b := r.grow(grown)
		var tone := Color(INK if grown > 0.0 else PAPER, a)
		c.draw_rect(Rect2(b.position + Vector2(cut_off, 0), b.size - Vector2(cut_off * 2.0, 0)), tone)
		c.draw_rect(Rect2(b.position + Vector2(0, cut_off), b.size - Vector2(0, cut_off * 2.0)), tone)
	var half := r.size.x * 0.5
	var high := r.size.y * 0.42
	if button in ["L", "R"]:
		var x := r.position.x if button == "L" else r.position.x + half
		var tone := Color(ORANGE.lerp(Color(1.0, 0.86, 0.45), push), a)
		c.draw_rect(Rect2(x if button == "R" else x + cut_off, r.position.y, half - cut_off, high), tone)
		c.draw_rect(Rect2(x, r.position.y + cut_off, half, high - cut_off), tone)
	elif button != "" and button != "M":
		_letters(c, Rect2(r.position + Vector2(0, high), Vector2(r.size.x, r.size.y - high)), button, 24.0 * k, Color(INK, a))
	elif button == "":
		for side: float in [-1.0, 1.0]:
			var tip := r.get_center() + Vector2(side * 15.0 * k, 10.0 * k)
			c.draw_colored_polygon([tip, tip + Vector2(-side * 8, -7) * k, tip + Vector2(-side * 8, 7) * k], Color(ORANGE, a))
	c.draw_rect(Rect2(r.position.x, r.position.y + high, r.size.x, line * 0.8), Color(INK, a))
	c.draw_rect(Rect2(r.position.x + half - line * 0.4, r.position.y, line * 0.8, high), Color(INK, a))
	c.draw_rect(Rect2(r.position.x + half - line, r.position.y + high * 0.28, line * 2.0, high * 0.45), Color(INK if button != "M" else ORANGE, a))
