class_name FridgeOpening
extends Node
## He wakes up at the bottom of the fridge. How he got there: see opening_film.gd.

var game: FridgeChapter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


## Eyes, arms, legs. One pop at a time.
func wake_up() -> void:
	var hero := game.hero
	var m := hero.model
	var home: Dictionary = FridgeChapter.SPOTS[0]
	hero.place(home.at, home.yaw)
	hero.set_physics_process(false)
	m.undress()
	m.rotation.y = -PI * 0.5
	var at := hero.global_position
	game._camera(at + Vector3(4.0, 1.1, -0.6), at + Vector3(0, 0.72, 0), 34.0)
	game.fridge.darkness(1.0)
	Sfx.music(false)
	Sfx.play("hum", 0.35)
	game.hud.fade(false, 1.6, Color(0.02, 0.02, 0.03))
	await game._wait(2.2)
	if game._skip: return
	for eye in 2:
		m.show_face(eye + 1, false)
		m.squash(-0.16)
		Sfx.play("pop", 0.9, 1.0 + eye * 0.18)
		await game._wait(0.55)
	create_tween().tween_method(game.fridge.darkness, 1.0, 0.0, 1.6)
	await game._wait(0.9)
	if game._skip: return
	for arm in 2:
		_grow(func(k: float) -> void: m.pose.arms[arm] = k)
		m.squash(0.14)
		Sfx.play("pop", 0.9, 0.86 + arm * 0.12)
		await game._wait(0.5)
	await game._wait(0.35)
	if game._skip: return
	game._glide(at + Vector3(4.6, 1.5, -0.8), at + Vector3(0, 0.95, 0), 0.7, 38.0)
	_grow(func(k: float) -> void: m.pose.legs = k)
	m.squash(-0.3)
	Sfx.play("pop", 1.0, 0.7)
	await game._wait(0.9)
	m.show_face(2, true)
	Sfx.play("pop", 0.8, 1.3)
	m.squash(0.2)
	await game._wait(0.8)


func _grow(set_it: Callable) -> void:
	var t := create_tween()
	t.tween_method(set_it, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(set_it.bind(1.0))
