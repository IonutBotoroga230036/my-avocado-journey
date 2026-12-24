class_name NameJoin
extends Control
## The sticker from the shop, cut in two, and how it was before. For the moment when he finds the rest
## of his name on somebody else's back.

const BIG := Vector2(720, 480)

var _apart := 1.0  ## how far his half is still away
var _light := 0.0
var _here := 0.0
var _name := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = Story.hero_name()
	create_tween().tween_property(self, "_here", 1.0, 0.45)
	for i in 2:
		var window := Control.new()
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.draw.connect(_paint.bind(window, i))
		add_child(window)


func come_together() -> void:
	var t := create_tween()
	t.tween_property(self, "_apart", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _light = 1.0)
	t.tween_property(self, "_light", 0.0, 0.9)


func leave() -> void:
	create_tween().tween_property(self, "_here", 0.0, 0.25)


func _process(_delta: float) -> void:
	var k := size.y / 1080.0
	for i in 2:
		var w := get_child(i) as Control
		w.size = Vector2(BIG.x * 0.5, BIG.y) * k
		w.position = size * 0.5 - Vector2(BIG.x * 0.5 * (1 - i), BIG.y * 0.56) * k
		if i == 0:
			w.position.x -= _apart * size.x * 0.75
		else:
			w.position.x += minf(_apart, 1.0) * 26.0 * k
		w.modulate.a = _here
		w.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.80 * _here))
	if _light > 0.0:
		var k := size.y / 1080.0
		for r in 6:
			draw_circle(size * 0.5 + Vector2(0, -BIG.y * 0.06 * k), (260.0 + r * 60.0 + 130.0 * (1.0 - _light)) * k, Color(1.0, 0.92, 0.66, 0.10 * _light))


## 0 is his half, 1 is the other one.
func _paint(c: Control, i: int) -> void:
	var k := size.y / 1080.0
	Sticker.paint(c, _name, "plain", BIG * k, Vector2(-BIG.x * 0.5 * i, 0) * k)
	if _light > 0.0:
		var x := c.size.x if i == 0 else 0.0
		c.draw_set_transform(Vector2.ZERO)
		c.draw_line(Vector2(x, 0), Vector2(x, c.size.y), Color(1, 1, 0.9, _light), 14.0 * k)
