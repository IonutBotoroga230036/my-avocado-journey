class_name FridgeChapter
extends Game
## Chapter 1. Half an avocado wakes up in the vegetable drawer and has to get to the top.
## Every shelf teaches one or two things. Falling costs a little, never everything.

## Where he starts again. `from` and `way` say when a spot counts as reached: past this x, in this direction.
const SPOTS := [
	{"shelf": 0, "at": Vector3(-9.5, 0.05, 1.0), "yaw": -PI / 2, "from": -99.0, "way": 1.0},
	{"shelf": 1, "at": Vector3(10.6, 10.05, 0.0), "yaw": PI / 2, "from": 12.4, "way": -1.0},
	{"shelf": 1, "at": Vector3(-2.8, 10.05, 0.0), "yaw": PI / 2, "from": -0.6, "way": -1.0},
	{"shelf": 2, "at": Vector3(-10.8, 20.05, -2.4), "yaw": -PI / 2, "from": -12.4, "way": 1.0},
	{"shelf": 2, "at": Vector3(-2.0, 20.05, 0.0), "yaw": -PI / 2, "from": -4.0, "way": 1.0},
	{"shelf": 3, "at": Vector3(10.6, 30.05, 0.0), "yaw": PI / 2, "from": 12.4, "way": -1.0},
	{"shelf": 3, "at": Vector3(-7.4, 30.05, -1.4), "yaw": PI / 2, "from": -6.6, "way": -1.0},
	{"shelf": 4, "at": Vector3(-10.8, 40.05, 0.0), "yaw": -PI / 2, "from": -12.4, "way": 1.0},
	{"shelf": 5, "at": Vector3(10.6, 50.05, 0.0), "yaw": PI / 2, "from": 12.4, "way": -1.0},
	{"shelf": 5, "at": Vector3(-7.4, 50.05, 2.4), "yaw": PI / 2, "from": -6.2, "way": -1.0},
]
const LEMON_AT := Vector3(-13.0, 0, -3.4)
const MELON_AT := Vector3(-12.6, 52.8, -2.6)

@onready var fridge: Fridge = $Level

var _film: FridgeOpening
var _lemon: Node3D
var _lemon_faces: Array[MeshInstance3D] = []
var _lessons: Array[Dictionary] = []
var _lesson := -1
var _parts := {}  ## model: found?
var _wishbone: Pickup
var _melon: Node3D
var _wedge: VoxelBody
var _wedge_at := Vector3.ZERO
var _rolling := false
var _falling := false
var _talk := 0
var _ouch := 0.0
var _eggs_wait := 0.0
var _lime: Lime  ## the one he learns to eat


func _setup() -> void:
	number = 1
	hero.browning = 0.02  # it is cold, he stays fresh
	hero.can.bow = false
	_build_lemon()
	_build_melon()
	_make_lessons()
	hero.freshness_changed.connect(func(v: float) -> void:
		if v < 45.0:
			_tell("fresh", Story.FRESH, 6.0))
	fridge.damaged_anything.connect(_on_damaged)


func _build_lemon() -> void:
	_lemon = Node3D.new()
	add_child(_lemon)
	_lemon.position = LEMON_AT
	_lemon.rotation.y = 0.75
	for n in ["lemon_asleep", "lemon_awake"]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % n), 0.085, Vector3(-15, 0, -8) * 0.085)
		mi.material_override = VoxelBody.MATERIAL
		mi.visible = n == "lemon_asleep"
		_lemon.add_child(mi)
		_lemon_faces.append(mi)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2.2, 1.9, 1.0)
	shape.position = Vector3(0, 0.95, 0)
	body.collision_layer = 1
	body.add_child(shape)
	_lemon.add_child(body)


func _build_melon() -> void:
	_melon = Node3D.new()
	add_child(_melon)
	_melon.position = MELON_AT
	_melon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/melon.vox"), 0.2)
	mi.material_override = VoxelBody.MATERIAL
	_melon.add_child(mi)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = 2.75
	body.collision_layer = 1
	body.add_child(shape)
	_melon.add_child(body)
	_wedge_at = Vector3(MELON_AT.x, 50.0, MELON_AT.z + 2.7)
	_wedge = fridge.make("wedge", _wedge_at, 0.17, VoxelBody.Anchor.LOOSE, "plant", PI * 0.5)
	_wedge.toughness = 1.5


func show_melon(on: bool) -> void:
	_melon.visible = on
	_wedge.visible = on


# --- opening ----------------------------------------------------------------------------

func _open() -> void:
	stage = Stage.OPENING
	start_film()
	_film = FridgeOpening.new()
	_film.game = self
	add_child(_film)
	await _film.play()
	if not _skip:
		await _film.wake_up()
	if not _skip:
		await _meet_the_lemon()
	await hud.fade(true, 0.2)
	eye.camera.attributes = null
	show_melon(true)
	fridge.open_door(0.0)
	fridge.darkness(0.0)
	_film.queue_free()
	_film = null
	_again()
	hud.fade(false, 0.4)


func _meet_the_lemon() -> void:
	var a := hero.global_position
	_camera(LEMON_AT + Vector3(3.4, 1.5, 3.6), LEMON_AT + Vector3(0, 1.0, 0), 42.0)
	await _wait(0.5)
	for i in Story.LEMON_HELLO.size():
		if _skip:
			return
		_wake_lemon(true)
		if i == 1:
			_camera(a + Vector3(3.4, 1.3, 2.4), a + Vector3(0, 0.9, 0), 40.0)
			hero.model.set_mood(HeroModel.Mood.WORRIED, 2.6)
		elif i == 2:
			_glide(a + Vector3(1.9, 1.2, -1.3), a + Vector3(0, 0.72, 0), 2.4, 38.0)
		elif i == 4:
			_camera(a + Vector3(2.6, 1.0, 1.7), a + Vector3(0, 0.8, 0), 36.0)
			hero.model.set_mood(HeroModel.Mood.WORRIED, 3.0)
		elif i == 5:
			_camera(Vector3(6.0, 1.0, 5.6), Vector3(13.5, 9.0, -1.0), 58.0)
		else:
			_camera(LEMON_AT + Vector3(3.0, 1.3, 3.2), LEMON_AT + Vector3(0, 1.0, 0), 40.0)
		_say(Story.LEMON_HELLO[i], Story.LEMON)
		await _read()
	hud.say("")


func _wake_lemon(on: bool) -> void:
	_lemon_faces[0].visible = not on
	_lemon_faces[1].visible = on


## Into the action, at the last spot he reached.
func _again() -> void:
	stage = Stage.PLAY
	checkpoint = clampi(checkpoint, 0, SPOTS.size() - 1)
	hud.card([], 0.0)
	hero.visible = true
	hero.set_physics_process(true)
	hero.model.pose.arms = Vector2.ONE
	hero.model.pose.legs = 1.0
	hero.model.show_face(2, true)
	_wake_lemon(true)
	var spot: Dictionary = SPOTS[checkpoint]
	hero.place(spot.at, spot.yaw)
	hero.has_seed = true
	hero.model.has_seed = true
	hero.model.panic = false
	seed_body.hold()
	_take_over(spot.yaw, -0.18)
	fridge.follow(spot.at, 100.0)
	hud.fighting = true
	if checkpoint == 0:  # cut open since yesterday, and it shows
		hero.start_with(62.0)
		_lime = Lime.put(self, hero, Vector3(-5.9, 0.8, -1.4))
	hud.reset_bars()
	if spot.shelf > 4 or (spot.shelf == 4 and Save.read("progress", "bow")):
		_give_bow(false)
	elif spot.shelf == 4:
		_hide_parts()
	Save.reached(1, checkpoint)
	Sfx.purr(false)
	Sfx.tune("music_fridge")


# --- every frame --------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	fridge.follow(hero.global_position, delta)
	_ouch -= delta
	if stage != Stage.PLAY:
		return
	var at := hero.global_position
	_reach_spots(at)
	if not _falling and at.y < SPOTS[checkpoint].at.y - 3.2 and not hero.bow.is_busy():
		_fall()
	if seed_body.is_loose() and seed_body.global_position.y < SPOTS[checkpoint].at.y - 1.6:
		seed_body.hop_to(hero)
	if seed_body.is_loose() and seed_body.global_position.distance_to(LEMON_AT + Vector3.UP) < 2.0 and seed_body.linear_velocity.length() > 6.0 and _ouch <= 0.0:
		_ouch = 6.0
		_shout(Story.LEMON_OUCH)
	_eggs_wait -= delta
	if _eggs_wait <= 0.0 and checkpoint == 2 and at.x > -4.8:
		_eggs_wait = 1.0
		fridge.fresh_eggs()
	_teach(at)
	if not _rolling and (not is_instance_valid(_wedge) or _wedge.is_queued_for_deletion() or _wedge.global_position.distance_to(_wedge_at) > 1.1):
		_roll()


func _reach_spots(at: Vector3) -> void:
	if not hero.is_on_floor():
		return
	for i in range(SPOTS.size() - 1, checkpoint, -1):
		var s: Dictionary = SPOTS[i]
		if at.y > float(s.at.y) - 0.3 and at.y < float(s.at.y) + 8.0 and (at.x - float(s.from)) * float(s.way) > 0.0 and absf(at.x - float(s.at.x)) < 9.0:
			var new_shelf: bool = s.shelf != SPOTS[checkpoint].shelf
			checkpoint = i
			Save.reached(1, i)
			Stats.keep()
			if new_shelf:
				_arrive_on(s.shelf)
			return


func _arrive_on(shelf: int) -> void:
	Sfx.play("heal", 0.5, 0.8)
	if Story.LEMON_BELOW[shelf] != "":
		_shout(Story.LEMON_BELOW[shelf])
	if shelf == 4:
		_hide_parts()
	elif shelf == 5 and not hero.can.bow:
		_give_bow(false)  # someone found a way around, good for them


func _shout(text: String) -> void:
	_talk += 1
	var mine := _talk
	hud.talk(Story.LEMON, text)
	await get_tree().create_timer(Story.reading_time(text) + 0.6, false).timeout
	if mine == _talk and stage == Stage.PLAY:
		hud.say("")


func _fall() -> void:
	_falling = true
	Stats.add("falls")
	Sfx.play("lose_seed", 0.6, 0.8)
	await hud.fade(true, 0.14)
	var spot: Dictionary = SPOTS[checkpoint]
	hero.place(spot.at, spot.yaw)
	if not hero.has_seed:
		hero._catch_seed()
	hero._change_freshness(-3.0, Vector3.ZERO)
	hero.model.squash(0.4)
	eye.yaw = spot.yaw
	eye.pitch = -0.18
	eye.snap()
	fridge.fresh_eggs()
	hud.fade(false, 0.2)
	hud.hint(Story.FELL.pick_random(), 1.3)
	_falling = false


# --- lessons ---------------------------------------------------------------------------------

func _make_lessons() -> void:
	var on := func(shelf: int, from: float, way: float) -> Callable:
		return func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == shelf and (at.x - from) * way > 0.0
	_lessons = [
		{"text": Story.L_MOVE, "when": on.call(0, -99.0, 1.0), "done": func(_at: Vector3) -> bool: return float(Stats.now.get("walked", 0.0)) > 2.5},
		{"text": Story.L_LIME, "when": on.call(0, -99.0, 1.0), "done": func(_at: Vector3) -> bool: return not is_instance_valid(_lime)},
		{"text": Story.L_JUMP, "when": on.call(0, -9.0, 1.0), "done": func(at: Vector3) -> bool: return at.x > -4.4},
		{"text": Story.L_CLIMB, "when": on.call(0, -3.4, 1.0), "done": func(at: Vector3) -> bool: return at.x > 1.0 and at.y > 2.0 or at.x > 2.2},
		{"text": Story.L_UP, "point": Vector3(12.6, 10.4, 0.0), "label": "up", "when": on.call(0, 4.0, 1.0), "done": func(at: Vector3) -> bool: return at.y > 7.0},
		{"text": Story.L_DASH, "when": on.call(1, 12.4, -1.0), "done": func(at: Vector3) -> bool: return at.x < -0.6 and at.y > 9.5},
		{"text": Story.L_EGGS, "when": on.call(1, -1.0, -1.0), "done": func(at: Vector3) -> bool: return at.x < -12.2},
		{"text": Story.L_THROW, "when": on.call(2, -12.4, 1.0), "done": func(at: Vector3) -> bool: return at.x > -4.0 or _wall_open()},
		{"text": Story.L_FETCH, "when": func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == 2 and at.x < 2.0 and _wall_open() and not hero.has_seed, "done": func(at: Vector3) -> bool: return hero.has_seed or at.x > 2.0},
		{"text": Story.L_LIGHT, "when": on.call(2, -3.4, 1.0), "done": func(at: Vector3) -> bool: return at.y > 24.8},
		{"text": Story.L_CALL, "when": func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == 2 and at.y > 24.8 and not hero.has_seed, "done": func(at: Vector3) -> bool: return hero.has_seed or at.y > 29.0},
		{"text": Story.L_BUTTER, "when": on.call(3, 12.4, -1.0), "done": func(at: Vector3) -> bool: return at.x < -6.6},
		{"text": Story.L_JELLY, "when": on.call(3, -6.6, -1.0), "done": func(at: Vector3) -> bool: return at.y > 38.5},
		{"text": Story.L_FLY, "point": Vector3(12.5, 49.9, 0.0), "label": "fly here", "when": func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == 4 and hero.can.bow, "done": func(at: Vector3) -> bool: return at.y > 49.5},
		{"text": Story.L_PICKS, "when": func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == 5 and at.x > 6.0 and hero.bow.left < 2.0, "done": func(_at: Vector3) -> bool: return hero.bow.left >= 2.0},
		{"text": Story.L_ACROSS, "when": func(at: Vector3) -> bool: return fridge.shelf_of(at.y) == 5 and at.x > -5.0, "done": func(at: Vector3) -> bool: return at.x < -5.8},
		{"text": Story.L_WEDGE, "when": on.call(5, -5.8, -1.0), "done": func(_at: Vector3) -> bool: return _rolling},
	]


func _wall_open() -> bool:
	var wall := fridge.body("Wall")
	return wall == null or wall.count < wall.start_count * 0.93


## Shows the first lesson that fits, until it is done.
func _teach(at: Vector3) -> void:
	if not hero.controllable:
		if _lesson >= 0:
			_end_lesson()
		return
	for i in _lessons.size():
		var l := _lessons[i]
		if l.has("over"):
			continue
		if l.has("seen") and (l.done as Callable).call(at):
			l["over"] = true
			if _lesson == i:
				_end_lesson()
				Sfx.play("ui", 0.7, 1.5)
			continue
		if (l.when as Callable).call(at):
			if not l.has("seen"):
				l["seen"] = true
				if (l.done as Callable).call(at):
					l["over"] = true
					continue
			if _lesson != i or hud._hint_time < 0.4:
				_lesson = i
				hud.hint(l.text, 6.0)
				hud.exit_point = l.get("point", Vector3.INF)
				hud.exit_label = l.get("label", "")
			return
	if _lesson >= 0:
		_end_lesson()


func _end_lesson() -> void:
	_lesson = -1
	hud.clear_hint()
	hud.exit_point = Vector3.INF


# --- the wishbone bow ---------------------------------------------------------------------------

func _hide_parts() -> void:
	if not _parts.is_empty() or hero.can.bow:
		return
	for spot: Array in [["part_twine", Vector3(1.4, 46.9, -1.4)], ["part_band", Vector3(-8.6, 43.4, -4.4)], ["part_picks", Vector3(7.5, 45.7, 4.6)], ["part_wishbone", Vector3(4.3, 43.6, -1.4)]]:
		_parts[spot[0]] = false
		var p := Pickup.put(self, hero, spot[0], spot[1])
		p.taken.connect(_found.bind(spot[0]))
		if spot[0] == "part_wishbone":  # inside the chicken
			_wishbone = p
			p.visible = false
			p.ready_to_take = false
	hud.set_slots(_parts)
	hud.hint(Story.L_PARTS, 6.0)


func _on_damaged(b: VoxelBody) -> void:
	if b.name == "Chicken" and is_instance_valid(_wishbone) and not _wishbone.visible and b.count < b.start_count * 0.93:
		_wishbone.visible = true
		_wishbone.pop_out(Vector3(6.6, 41.2, 0.8))
		Sfx.play_at("pop", _wishbone.global_position, 1.0, 0.8)


func _found(what: String) -> void:
	_parts[what] = true
	hud.set_slots(_parts)
	hud.hint(Story.PARTS[what], 2.0)
	var left := _parts.values().count(false)
	if left == 0:
		_give_bow(true)
	elif left == 1 and not _parts.part_wishbone:
		get_tree().create_timer(2.2, false).timeout.connect(func() -> void: _tell("bone", Story.NO_WISHBONE, 6.0, 2))


func _give_bow(show_it: bool) -> void:
	hero.can.bow = true
	Save.write("progress", "bow", true)
	if not show_it:
		hud.set_slots({})
		hero.model.has_bow = true
		hero.equip(Avocado.Tool.BOW)
		return
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	hud.fighting = false
	start_film()
	Stats.keep()
	var at := hero.global_position
	var front := hero.facing()
	_glide(at + front * 3.4 + Vector3.UP * 1.3 + front.cross(Vector3.UP) * 0.9, at + Vector3.UP * 1.0, 0.7, 42.0)
	var pieces: Array[Node3D] = []
	for model: String in Story.PARTS:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % model), 0.06)
		mi.material_override = VoxelBody.MATERIAL
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mi)
		pieces.append(mi)
	Sfx.play("power", 0.9)
	var spin := create_tween()
	spin.tween_method(func(k: float) -> void:
		for i in pieces.size():
			var a := k * k * 9.0 + i * TAU / 4.0
			var r := 1.5 * (1.0 - k * k)
			pieces[i].global_position = at + Vector3(cos(a) * r, 1.0 + sin(k * PI) * 1.1, sin(a) * r)
			pieces[i].rotation.y = a * 2.0, 0.0, 1.0, 1.5)
	await _wait(1.5)
	spin.kill()
	for p in pieces:
		p.queue_free()
	hero.model.has_bow = true
	hero.equip(Avocado.Tool.BOW)
	hero.model.squash(-0.35)
	hero.model.shoot()
	hud.blink(Color(1.0, 0.95, 0.75, 0.8), 0.5)
	Sfx.play("twang", 1.1, 0.9)
	Debris.puff(at + Vector3.UP * 1.2, Color("ffd65c"), 26, 0.07, 4.5)
	hud.set_slots({})
	hud.name_card(Story.BOW, Story.BOW_LINE, 2.6, 0.80)
	await _wait(2.5)
	_take_over(eye.yaw, -0.1)
	hud.fighting = true


# --- the way out ------------------------------------------------------------------------------------

func _roll() -> void:
	_rolling = true
	stage = Stage.LEAVING
	hero.controllable = false
	hero._safe = 99.0
	hud.fighting = false
	_end_lesson()
	hud.set_slots({})
	start_film()
	Sfx.music(false)
	if absf(hero.global_position.x - MELON_AT.x) < 3.6:  # out of the way
		hero.place(Vector3(MELON_AT.x + 4.4, 50.05, -1.0), 0.0)
	hero._facing = PI  # everybody looks at the door
	_camera(Vector3(-5.2, 52.4, -4.8), MELON_AT + Vector3(0.6, -0.6, 2.4), 56.0)
	Sfx.play("slide", 1.0, 0.7)
	var from := _melon.position
	var to := Vector3(from.x, from.y, 4.0)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var z := lerpf(from.z, to.z, k)
		_melon.rotation.x = (z - from.z) / 2.8
		_melon.position.z = z, 0.0, 1.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(1.35)
	Sfx.play("crash", 1.1)
	Sfx.play("door", 1.0, 0.7)
	eye.shake(1.0)
	hit_stop(0.12)
	_melon.visible = false
	var burst := fridge.make("melon", to + Vector3.DOWN * 2.8, 0.2)
	burst.toughness = 1.0
	burst.crumble.call_deferred()
	Debris.puff(to, Color("ea4248"), 40, 0.2, 9.0, Vector3(0, 3, 6))
	create_tween().tween_method(fridge.open_door, 0.0, 1.0, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _wait(0.7)
	# He walks to the edge and sees the light.
	var edge := Vector3(-8.0, 50.02, 5.6)
	hero.collision_mask = 0
	hero.set_physics_process(false)
	hero.bow.let_go(false)
	hero.global_position = edge + Vector3(0, 0, -4.2)
	hero.reset_physics_interpolation()
	hero.model.hanging = false
	hero.model.rotation = Vector3(0, PI, 0)
	hero.model.panic = false
	hero.model.move(2.2, true)
	_camera(edge + Vector3(1.6, 1.7, -8.6), edge + Vector3(0.4, 1.2, 0), 44.0)
	_glide(edge + Vector3(1.0, 1.9, -5.2), edge + Vector3(0.3, 1.5, 4.0), 4.4, 52.0)
	create_tween().tween_property(hero, "global_position", edge, 2.0)
	Sfx.tune("music_home")
	await _wait(2.0)
	hero.model.move(0.0, true)
	await _wait(2.4)
	# Far below, someone sees it too.
	await hud.fade(true, 0.35, Color(1.0, 0.97, 0.86))
	fridge.daylight(0.55)
	_camera(LEMON_AT + Vector3(3.6, 1.5, 4.0), LEMON_AT + Vector3(0, 0.95, 0), 38.0)
	_glide(LEMON_AT + Vector3(2.9, 1.3, 3.3), LEMON_AT + Vector3(0, 0.95, 0), 5.0, 36.0)
	hud.fade(false, 0.5)
	await _wait(1.0)
	_say(Story.LEMON_LIGHT, Story.LEMON)
	await _read()
	_wake_lemon(false)
	hud.say("")
	await _wait(1.3)
	await hud.fade(true, 1.2, Color(1.0, 0.97, 0.86))
	hud.cinema(false)
	Save.reached(2)
	_show_receipt()


func _after_the_end() -> void:
	_next(2)
