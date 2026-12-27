class_name Doodle
extends RefCounted
## The avocado and the seed as flat little drawings, for the title and for the loading screen.

enum Face { NONE, LOOK, HAPPY, EMPTY }  ## he follows something with his eyes, he has it, he does not have it

const TALL := 61.0  ## one half in its own pixels
const PIT := Vector2(0.0, 7.9)  ## where the seed belongs, from the middle of him
const PIT_SIZE := 9.7
const EYES := [Vector2(-7.0, -11.0), Vector2(8.0, -11.0)]
const MOUTH := Vector2(0.5, -5.6)

static var _half: ImageTexture


## `at` is his middle, `look` where his eyes go, both on the screen. `stretch` over 1 makes him taller.
static func half(on: CanvasItem, at: Vector2, tall: float, turn := 0.0, face := Face.NONE, look := Vector2.ZERO, stretch := 1.0, border := 9.0, blink := 0.0) -> void:
	if _half == null:
		_half = Hud.portrait(false)
	var k := tall / TALL
	on.draw_set_transform(at, turn, Vector2(k / stretch, k * stretch))
	var size := _half.get_size()
	var rim := border / k
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.67, 0.67), Vector2(-0.67, 0.67), Vector2(0.67, -0.67), Vector2(-0.67, -0.67)]:
		on.draw_texture_rect(_half, Rect2(d * rim - size * 0.5, size), false, Color.BLACK)
	on.draw_texture_rect(_half, Rect2(-size * 0.5, size), false)
	on.draw_circle(PIT, 8.9, Color(0.62, 0.66, 0.28))
	on.draw_circle(PIT + Vector2(0.8, 1.0), 7.3, Color(0.76, 0.78, 0.42))
	if face != Face.NONE:
		_draw_face(on, at, face, look, turn, blink)
	on.draw_set_transform(Vector2.ZERO)


static func _draw_face(on: CanvasItem, at: Vector2, face: Face, look: Vector2, turn: float, blink: float) -> void:
	var way := (look - at).rotated(-turn)
	var shift := way.limit_length(160.0) / 160.0 * Vector2(3.0, 2.2) if face == Face.LOOK else Vector2.ZERO
	for e: Vector2 in EYES:
		var c := e + shift
		if face == Face.HAPPY:
			on.draw_polyline([c + Vector2(-3.4, 1.6), c + Vector2(0, -2.2), c + Vector2(3.4, 1.6)], Ui.INK, 1.8)
		elif blink > 0.5:
			on.draw_line(c + Vector2(-3.4, 0.6), c + Vector2(3.4, 0.6), Ui.INK, 1.8)
		else:
			on.draw_circle(c, 3.5, Ui.INK)
			on.draw_circle(c + Vector2(-1.0, -1.2) + shift * 0.25, 1.1, Ui.PAPER)
	var m := MOUTH + shift * 0.8
	match face:
		Face.HAPPY: on.draw_polyline([m + Vector2(-4, -1.4), m + Vector2(-2, 0.8), m + Vector2(2, 0.8), m + Vector2(4, -1.4)], Ui.INK, 1.5)
		Face.EMPTY: on.draw_circle(m + Vector2(0, -0.6), 1.9, Ui.INK)
		_: on.draw_line(m + Vector2(-2, 0), m + Vector2(2, 0), Ui.INK, 1.5)


## Where the seed goes when it is his.
static func pit_of(at: Vector2, tall: float, turn := 0.0) -> Vector2:
	return at + (PIT * tall / TALL).rotated(turn)


## `r` is half as wide as the seed, `turn` how far it has rolled.
static func seed_(on: CanvasItem, at: Vector2, r: float, turn := 0.0, squash := Vector2.ONE, border := 0.0) -> void:
	on.draw_set_transform(at, 0.0, squash)
	if border > 0.0:
		on.draw_circle(Vector2.ZERO, r + border, Color.BLACK)
	on.draw_circle(Vector2.ZERO, r, Color(0.42, 0.18, 0.05))
	on.draw_circle(Vector2.ZERO, r * 0.81, Color(0.72, 0.33, 0.10))
	for a: float in [0.6, 2.9]:  # two spots, otherwise nobody would see it turn
		on.draw_circle(Vector2(r * 0.46, 0).rotated(turn + a), r * 0.13, Color(0.56, 0.25, 0.07))
	on.draw_rect(Rect2(Vector2(-r * 0.49, -r * 0.54), Vector2(r * 0.43, r * 0.27)), Color(0.92, 0.55, 0.28))
	on.draw_set_transform(Vector2.ZERO)
