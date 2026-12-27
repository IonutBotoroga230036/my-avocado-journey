class_name Cook
extends Mom
## Mom on the other side of the worktop. From down here most of her is hands.
##
## She cooks, and she never looks at him. What she does next is up to the chapter: go somewhere, take
## something, let go of it.

const Z := 23.0
const EAST := 0  ## her right hand is the one further to the window...
const WEST := 1  ## ...because she looks at us

var goes_to := 0.0  ## x
var busy_hands := 0.0  ## 1 = both hands work in the water
var fishing := false  ## one hand waits in the water for a tomato
var book: Node3D  ## the manual

var _work := Vector3.ZERO
var _speed := 0.0


func _ready() -> void:
	size = 2.5
	super()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	rotation.y = PI
	scale = Vector3.ONE * size
	lean = 0.12
	most_turn = Vector2(1.1, 1.0)


func put(x: float) -> void:
	goes_to = x
	_speed = 0.0
	global_position = Vector3(x, Counter.GROUND, Z)


## Takes hold of something and does not let go of it, wherever it goes.
func take(side: int, what: Node3D, shape := "fist", seconds := 0.5) -> void:
	keep[side] = what
	shape_hand(side, shape)
	create_tween().tween_method(func(k: float) -> void: reach[side] = k, reach[side], 1.0, seconds)


func let_go(side := -1, seconds := 0.6) -> void:
	for s in ([0, 1] if side < 0 else [side]):
		fingers[s] = Vector3.ZERO
		create_tween().tween_method(func(k: float) -> void: reach[s] = k, reach[s], 0.0, seconds).finished.connect(func() -> void:
			if reach[s] <= 0.0:
				keep[s] = null
				shape_hand(s, "flat"))


func wash(at: Vector3) -> void:
	_work = at
	busy_hands = 1.0
	for s in 2:
		keep[s] = null
		shape_hand(s, "hold")
		hand_at[s] = at
		create_tween().tween_method(func(k: float) -> void: reach[s] = k, reach[s], 1.0, 0.7)


func stop_washing() -> void:
	busy_hands = 0.0
	fishing = false
	let_go()


## Her right hand waits at this place in the water. She reads the recipe in the meantime.
func fish(at: Vector3) -> void:
	_work = at
	busy_hands = 0.0
	fishing = true
	keep[EAST] = null
	shape_hand(EAST, "hold")
	palm[EAST] = Vector3(0.1, 1.0, 0.5)
	create_tween().tween_method(func(k: float) -> void: reach[EAST] = k, reach[EAST], 1.0, 0.8)


## Got one. Up it goes, she has a look at it, and then it is on her side of the worktop.
func pick_up(thing: Node3D) -> void:
	fishing = false
	var from := thing.global_position
	var wrist := Vector3(0, 2.4, 1.2)  # she holds it from above
	var up := Vector3(from.x + 0.5, 8.6, 16.0)
	var away := Vector3(from.x + 3.0, -9.0, 20.5)
	palm[EAST] = Vector3(0.1, -1.0, 0.4)
	var start := hand_at[EAST]
	var t := create_tween()
	t.tween_method(func(k: float) -> void: hand_at[EAST] = start.lerp(from + wrist, k), 0.0, 1.0, 0.18)
	t.tween_callback(func() -> void:
		Sfx.play_at("splash", from, 0.9, 1.1)
		Debris.puff(from + Vector3.UP, Color("cfeaf4"), 24, 0.12, 5.0, Vector3.UP * 6.0))
	t.tween_method(func(k: float) -> void:
		thing.global_position = from.lerp(up, k) + Vector3.UP * 2.0 * sin(k * PI)
		hand_at[EAST] = thing.global_position + wrist, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.7)
	t.tween_method(func(k: float) -> void:
		thing.global_position = up.lerp(away, k)
		thing.rotation.y = k * 1.5
		hand_at[EAST] = thing.global_position + wrist, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: thing.visible = false)
	await t.finished


func _process(delta: float) -> void:
	var gap := goes_to - global_position.x
	_speed = lerpf(_speed, clampf(gap * 2.2, -24.0, 24.0), 1.0 - exp(-5.0 * delta))
	global_position.x += _speed * delta
	pace = absf(_speed)
	if busy_hands > 0.0:
		for s in 2:
			var a := _time * 3.4 + s * PI
			hand_at[s] = _work + Vector3((-2.6 if s == 1 else 2.6) + 0.9 * cos(a), 0.4 * sin(a * 2.0), 0.9 * sin(a))
	if fishing:
		hand_at[EAST] = _work + Vector3(0.7 * sin(_time * 1.3), 0.22 * sin(_time * 2.6), 0.5 * cos(_time * 0.9))
	step(delta)
