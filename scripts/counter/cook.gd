class_name Cook
extends Mom
## Mom on the other side of the worktop. From down here most of her is hands.
##
## She cooks, and she never looks at him. What she does next is up to the chapter: go somewhere, take
## something, let go of it.

const Z := 23.0

var goes_to := 0.0  ## x
var busy_hands := 0.0  ## 1 = both hands work in the water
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
	let_go()


func _process(delta: float) -> void:
	var gap := goes_to - global_position.x
	_speed = lerpf(_speed, clampf(gap * 2.2, -24.0, 24.0), 1.0 - exp(-5.0 * delta))
	global_position.x += _speed * delta
	pace = absf(_speed)
	if busy_hands > 0.0:
		for s in 2:
			var a := _time * 3.4 + s * PI
			hand_at[s] = _work + Vector3((-2.6 if s == 1 else 2.6) + 0.9 * cos(a), 0.4 * sin(a * 2.0), 0.9 * sin(a))
	step(delta)
