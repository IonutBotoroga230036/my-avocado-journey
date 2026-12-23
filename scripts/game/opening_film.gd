class_name OpeningFilm
extends Game
## How it all began: Mom, the shopping, a knife. This plays before chapter 1, and the kitchen of
## chapter 2 is the set. The avocado does nothing at all in here. He is only an avocado, so far.

const TABLE := 9.0  ## the top of the table
const HER_PLACE := Vector3(13.4, 0, 7.9)  ## where she unpacks, on Tuesday
const BAG_PLACE := Vector3(14.6, TABLE, 2.4)
const COOK_PLACE := Vector3(14.6, 0, -7.3)  ## where she makes breakfast, on Wednesday
const BOARD_PLACE := Vector3(14.9, TABLE, -2.5)
const SHELF := Vector3(-31.2, 14.4, -27.2)  ## inside the fridge
const DRAWER := Vector3(-31.4, 1.65, -27.1)
const DARK := Color(0.02, 0.02, 0.03)
const HINGE_OPEN := Vector3(-36.6, 0, -24.75)
const HINGE_SHUT := Vector3(-36.35, 0, -24.35)

static var first := 0  ## for tests: only play some of the scenes
static var last := 9

var kitchen: Kitchen
var mom: Mom
var cat: CatRig
var avo: Node3D  ## still in one piece
var bag: Node3D

var _mine: HeroModel  ## the half that stays
var _other: HeroModel  ## the half that does not
var _knife: Node3D
var _held := []  ## what hangs from her hands but keeps its own direction: node, side, basis, offset
var _toast: Node3D
var _bitten: Node3D
var _lemon: Array[Node3D] = []  ## asleep, awake
var _evening: Array[OmniLight3D] = []
var _bulb: OmniLight3D  ## on the shelf where the camera is
var _cat_goal := Vector3.INF
var _cat_speed := 0.0
var _slippers := false


func _setup() -> void:
	number = 1
	kitchen = level as Kitchen
	hero.visible = false
	hero.controllable = false
	hero.set_physics_process(false)
	hero.place(Vector3(0, 0.05, 0), 0.0)
	RenderingServer.global_shader_parameter_set("view_target", Vector3(0, -1000, 0))
	mom = Mom.new()
	add_child(mom)
	mom.stepped.connect(func(_side: int) -> void:
		Sfx.play_at("slipper" if _slippers else "heel", mom.global_position, 0.7, randf_range(0.9, 1.1)))
	cat = CatRig.new()
	cat.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cat)
	avo = Node3D.new()
	avo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(avo)
	var g := VoxelGrid.load_vox("res://assets/props/avocado_whole.vox")
	var v := 1.7 / g.ny
	var corner := Vector3(-g.nx * 0.5, -g.ny * 0.5, -g.nz * 0.5) * v
	var body := MeshInstance3D.new()
	body.mesh = VoxelMesher.whole_mesh(g, v, corner)
	body.material_override = VoxelBody.MATERIAL
	avo.add_child(body)
	avo.add_child(_label(g, v, corner))
	bag = _thing("film/groceries", 0.11)
	for in_the_way: String in ["ChairC", "ChairA", "FruitBowl", "MugTable", "CakeDome", "VaseTable", "Cookbook"]:
		var b := kitchen.body(in_the_way)
		if b:
			b.queue_free()
	_fill_the_fridge()
	for lamp: Array in [[Vector3(12.0, 16.0, 0.5), 3.0, 34.0], [Vector3(4.0, 12.0, 20.0), 3.2, 30.0], [Vector3(-24.0, 16.0, -10.0), 2.6, 30.0]]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.76, 0.48)
		l.light_energy = lamp[1]
		l.omni_range = lamp[2]
		l.light_specular = 0.1
		l.light_volumetric_fog_energy = 0.0
		l.position = lamp[0]
		l.visible = false
		add_child(l)
		_evening.append(l)


## In here the fridge gets other food in it, with room for an avocado and a camera.
func _fill_the_fridge() -> void:
	var old := kitchen.body("Fridge")
	var g := old.grid.duplicate_grid()
	g.fill_box(Vector3i(8, 96, 8), Vector3i(50, 115, 42), 0)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, old.voxel, old.origin)
	mi.material_override = VoxelBody.MATERIAL
	add_child(mi)
	mi.global_transform = old.global_transform
	old.visible = false
	for thing: Array in [["milk", 0.10, Vector3(-34.2, 14.4, -29.6), 0.3], ["fine/jar_jam", 0.09, Vector3(-29.7, 14.4, -29.4), 0.0], ["fridge/cheese_wheel", 0.08, Vector3(-34.3, 14.4, -27.2), 0.7],
		["broccoli", 0.11, Vector3(-34.4, 1.65, -26.6), 0.4], ["fridge/lettuce", 0.11, Vector3(-34.4, 1.65, -30.0), 0.0], ["carrot", 0.11, Vector3(-31.6, 1.65, -30.0), 0.1], ["tomato", 0.12, Vector3(-34.5, 1.65, -28.4), 0.0]]:
		_thing(thing[0], thing[1], thing[2], thing[3])
	_bulb = OmniLight3D.new()
	_bulb.light_color = Color(0.86, 0.95, 1.0)
	_bulb.light_energy = 0.0
	_bulb.omni_range = 7.0
	_bulb.light_volumetric_fog_energy = 0.0
	add_child(_bulb)
	for n: String in ["lemon_asleep", "lemon_awake"]:
		var l := _thing(n, 0.085, DRAWER + Vector3(-1.9, 0, -1.6), 0.75)
		l.visible = n == "lemon_asleep"
		_lemon.append(l)


## The sticker from the shop. Mom reads it.
func _label(g: VoxelGrid, voxel: float, corner: Vector3) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	s.mesh = Sticker.patch(g, voxel, corner, Vector2(g.nx * 0.5, g.ny * 0.36), Vector2(27, 18))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Sticker.picture(self, Story.hero_name(), "plain")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.45
	s.material_override = mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## A model that stands on its own feet, without any physics.
func _thing(model: String, voxel: float, at := Vector3.ZERO, yaw := 0.0, parent: Node3D = null) -> Node3D:
	var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % model)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, voxel, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * voxel)
	mi.material_override = VoxelBody.MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(parent if parent else self as Node3D).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


func _process(delta: float) -> void:
	super(delta)
	if get_tree().paused:
		return
	if _cat_goal != Vector3.INF:
		var to := _cat_goal - cat.position
		to.y = 0.0
		if to.length() > 0.2:
			cat.speed = _cat_speed
			cat.position += to.normalized() * minf(_cat_speed * delta, to.length())
			cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-7.0 * delta))
		else:
			cat.speed = 0.0
			_cat_goal = Vector3.INF
	cat.step(delta)
	mom.step(delta)
	for h: Array in _held:
		(h[0] as Node3D).global_transform = Transform3D(h[2], mom.grip[h[1]].global_position + h[3])


# --- the film ------------------------------------------------------------------------

func _open() -> void:
	start_film()
	ResourceLoader.load_threaded_request(Story.CHAPTERS[0].scene)
	var scenes: Array[Callable] = [_tuesday, _not_yet, _cold, _wednesday, _toast_time, _tomorrow]
	for i in range(first, mini(last, scenes.size() - 1) + 1):
		if not _skip:
			await scenes[i].call()
	hud.say("")
	await hud.fade(true, 0.25, DARK)
	_wake_him_up()


## Starting over from the pause menu goes straight to the fridge.
func _again() -> void:
	_wake_him_up.call_deferred()


func _wake_him_up() -> void:
	stage = Stage.DONE  # nothing to count in here
	_clean_up()
	retry = false
	checkpoint = 0
	get_tree().change_scene_to_file(Story.CHAPTERS[0].scene)


## Plays `what` with a number that goes from 0 to 1.
func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> void:
	what.call(0.0)
	create_tween().tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)


func _cut(from: Vector3, look: Vector3, fov: float, sharp := 0.0, near := 0.0) -> void:
	_camera(from, look, fov)
	_focus(sharp if sharp > 0.0 else from.distance_to(look), near)


## Mom walks there in a straight line, the way she is looking.
func _walk(to: Vector3, pace: float) -> void:
	var way := to - mom.position
	way.y = 0.0
	mom.rotation.y = atan2(way.x, way.z)
	while not _skip:
		var left := to - mom.position
		left.y = 0.0
		if left.length() < 0.1:
			break
		mom.pace = minf(pace, left.length() * 5.0 + 1.5)
		mom.position += left.normalized() * minf(mom.pace * get_process_delta_time(), left.length())
		await _frame()
	mom.pace = 0.0


func _send_cat(to: Vector3, pace: float) -> void:
	_cat_goal = to
	_cat_speed = pace


## A hand goes there in so many seconds.
func _hand(side: int, to: Vector3, seconds: float, palm := Vector3.INF, ease_type := Tween.EASE_IN_OUT) -> void:
	mom.keep[side] = null
	var from := mom.hand_at[side] if mom.reach[side] > 0.5 else mom.palm_place(side)
	var before := mom.palm[side]
	var weight := mom.reach[side]
	_move(func(k: float) -> void:
		mom.hand_at[side] = from.lerp(to, k)
		mom.reach[side] = maxf(weight, minf(k * 2.0, 1.0))
		if palm != Vector3.INF:
			mom.palm[side] = before.lerp(palm, k), seconds, ease_type)
	await _wait(seconds)


## The hand has done its work and hangs down again.
func _drop_hand(side: int, seconds := 0.7) -> void:
	mom.keep[side] = null
	mom.shape_hand(side, "flat")
	var from := mom.reach[side]
	_move(func(k: float) -> void: mom.reach[side] = lerpf(from, 0.0, k), seconds)


## 0 is shut, 1 is wide open.
func _open_door(k: float) -> void:
	var door := kitchen.body("FridgeDoor")
	if door == null:
		return
	door.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var hinge := HINGE_SHUT.lerp(HINGE_OPEN, k)
	var turn := lerpf(PI, PI * 0.5, k)
	door.global_transform = Transform3D(Basis(Vector3.UP, turn), hinge + Vector3(sin(turn - PI * 0.5), 0, cos(turn - PI * 0.5)) * 4.35 * Vector3(1, 1, 1))
	var light := kitchen.get_node("Light/FridgeLight") as Light3D
	light.visible = k > 0.12
	_bulb.light_energy = 1.6 if k > 0.12 else 0.0


# --- Tuesday -------------------------------------------------------------------------

func _light_the_lamps(on: bool) -> void:
	for l in _evening:
		l.visible = on


func _tuesday() -> void:
	hud.fade(true, 0.01, DARK)
	kitchen.close_curtains()
	_light_the_lamps(true)
	_open_door(0.0)
	mom.position = Vector3(12.9, 0, 27.0)
	mom.rotation.y = PI
	bag.reparent(mom._waist, false)
	bag.position = Vector3(-1.5, -0.7, 2.85)
	bag.rotation = Vector3(-0.06, 0.12, -0.05)
	avo.reparent(bag, false)
	avo.position = Vector3(0.95, 5.25, 0.78)
	avo.rotation = Vector3(0.22, PI + 0.15, -0.16)
	_carry_bag()
	cat.position = Vector3(18.0, 0, 21.0)
	cat.rotation.y = PI * 0.85
	cat.tail_lift = 1.0
	await _wait(0.3)
	Sfx.play("jingle", 0.7)
	await _wait(0.8)
	Sfx.play("door", 0.8, 0.8)
	Sfx.tune("music_home")
	Sfx.play_at("meow", cat.position, 0.7, 1.15)
	_say(Story.OPENING_1)
	# Her shoes. That is what the world looks like from down here.
	_cut(Vector3(6.6, 1.3, 9.5), Vector3(13.6, 3.6, 26.0), 48.0, 26.0)
	hud.fade(false, 0.9)
	_glide(Vector3(7.2, 1.7, 8.6), Vector3(13.6, 8.4, 17.0), 3.0, 56.0)
	_send_cat(Vector3(17.6, 0, 9.0), 6.0)
	_walk(Vector3(12.9, 0, 11.0), 6.4)
	var t := 0.0
	while t < 2.6 and not _skip:
		await _frame()
		t += get_process_delta_time()
		cat.look_at_point = mom.head.global_position
	if _skip: return
	# And from up here.
	mom.position = Vector3(HER_PLACE.x, 0, 14.5)
	cat.position = Vector3(19.4, 0, 15.0)
	_send_cat(Vector3(18.6, 0, 9.4), 5.0)
	_cut(Vector3(-4.4, 15.6, -13.0), Vector3(12.6, 13.1, 6.4), 50.0)
	_glide(Vector3(-0.6, 15.0, -10.6), Vector3(13.4, 13.4, 5.8), 6.0, 46.0)
	mom.humming = true
	Sfx.play("hum", 0.8)
	await _walk(HER_PLACE, 6.0)
	if _skip: return
	var from := bag.global_transform
	bag.reparent(self, true)
	var to := Transform3D(Basis(Vector3.UP, PI + 0.15), BAG_PLACE)
	mom.look_at_point = BAG_PLACE + Vector3.UP * 4.0
	_move(func(k: float) -> void:
		bag.global_transform = from.interpolate_with(to, k)
		mom.lean = 0.22 * k, 0.8)
	await _wait(0.75)
	Sfx.play_at("crinkle", BAG_PLACE, 0.9)
	Sfx.play_at("land", BAG_PLACE, 0.5, 0.8)
	await _wait(0.4)
	_drop_hand(0)
	_drop_hand(1)
	await _wait(1.0)
	await _read()


## Both arms around the shopping.
func _carry_bag() -> void:
	var places := [Vector3(-1.2, 1.6, 1.5), Vector3(1.6, 0.1, 0.9)]
	var palms := [Vector3(0.5, 0.2, -1), Vector3(-0.4, 1, 0)]
	for side in 2:
		var n := Node3D.new()
		bag.add_child(n)
		n.position = places[side]
		mom.keep[side] = n
		mom.reach[side] = 1.0
		mom.palm[side] = palms[side]
		mom.elbow[side] = Vector3(-1.0 if side == 0 else 1.0, -0.9, 0.1)
		mom.shape_hand(side, "flat")


# --- one squeeze ---------------------------------------------------------------------

func _not_yet() -> void:
	mom.humming = false
	mom.look_at_point = avo.global_position
	mom.lean = 0.12
	_cut(avo.global_position + Vector3(-2.2, 0.8, -4.6), avo.global_position + Vector3(0, 0.25, 0), 40.0)
	hud.say("")
	_glide(avo.global_position + Vector3(-1.7, 0.7, -4.0), avo.global_position + Vector3(0, 0.2, 0), 2.4, 38.0)
	await _wait(1.0)
	if _skip: return
	# Him. Out of all the things in there.
	mom.shape_hand(0, "hold")
	mom.elbow[0] = Vector3(-1.0, -0.8, 0.2)
	await _hand(0, avo.global_position + Vector3(0.15, 0.25, 0.75), 0.9, Vector3(-0.1, 0.1, 1.0))
	if _skip: return
	Sfx.play_at("crinkle", BAG_PLACE, 0.6)
	avo.reparent(mom.grip[0], true)
	var was := avo.transform
	var held := Transform3D(Basis.from_euler(Vector3(0.0, PI, 0.0)), Vector3(0, 0.1, 0.35))
	_move(func(k: float) -> void: avo.transform = was.interpolate_with(held, k), 0.8)
	_hand(0, HER_PLACE + Vector3(2.0, 16.3, -4.2), 1.0, Vector3(-0.35, 0.05, 1.0))
	mom.watch = avo
	await _wait(0.55)
	if _skip: return
	_cut(Vector3(9.4, 17.4, -4.8), Vector3(14.2, 17.9, 5.2), 36.0, 9.5)
	_glide(Vector3(9.8, 17.5, -3.8), Vector3(14.2, 17.9, 5.2), 6.0, 34.0)
	await _wait(0.8)
	mom.brows = 1.0
	mom.talking = true
	_say(Story.MOM_LABEL, Story.MOM)
	await _wait(1.0)
	mom.talking = false
	await _read()
	if _skip: return
	mom.brows = -0.6
	mom.mouth = Mom.Mouth.FLAT
	hud.say("")
	for i in 2:
		Sfx.play("squeak", 0.4, 0.8 + i * 0.1)
		_move(func(k: float) -> void: avo.scale = Vector3(1.0 - 0.12 * sin(k * PI), 1.0 + 0.06 * sin(k * PI), 1.0 - 0.12 * sin(k * PI)), 0.4)
		await _wait(0.5)
	mom.talking = true
	_say(Story.MOM_NOT_YET, Story.MOM)
	await _wait(0.8)
	mom.talking = false
	mom.mouth = Mom.Mouth.SMILE
	mom.brows = 0.3
	await _read()


# --- into the fridge -----------------------------------------------------------------

func _cold() -> void:
	hud.say("")
	await hud.fade(true, 0.2, DARK)
	_open_door(0.0)
	mom.position = Vector3(-31.2, 0, -18.2)
	mom.rotation.y = PI
	mom.lean = 0.42
	mom.crouch = 0.22
	mom.watch = avo
	mom.palm[0] = Vector3(-0.1, 0.2, 1.0)
	mom.hand_at[0] = Vector3(-29.8, 15.4, -22.6)
	cat.position = Vector3(-24.0, 0, -14.0)
	cat.rotation.y = PI * 0.3
	_bulb.position = Vector3(-32.6, 16.7, -29.4)
	_cut(Vector3(-33.0, 15.75, -30.5), Vector3(-31.0, 16.1, -21.0), 60.0, 30.0)
	await _wait(0.3)
	hud.fade(false, 0.1)
	Sfx.play("door", 0.9)
	_move(_open_door, 1.0, Tween.EASE_OUT)
	await _wait(0.9)
	if _skip: return
	await _hand(0, SHELF + Vector3(0.0, 0.95, 0.9), 1.1, Vector3(-0.1, 0.0, 1.0))
	if _skip: return
	_put_down(avo, Transform3D(Basis(Vector3.UP, 0.25), SHELF + Vector3.UP * 0.86))
	mom.mouth = Mom.Mouth.SMILE
	mom.shape_hand(0, "flat")
	# A little pat on the head. She does that to vegetables.
	await _hand(0, SHELF + Vector3(0.2, 2.35, 1.0), 0.35, Vector3(0, -1, 0.3))
	for i in 2:
		await _hand(0, SHELF + Vector3(0.1, 1.95, 0.5), 0.16, Vector3(0, -1, 0.3))
		await _hand(0, SHELF + Vector3(0.2, 2.35, 0.9), 0.2, Vector3(0, -1, 0.3))
	if _skip: return
	_drop_hand(0, 0.8)
	_move(func(k: float) -> void: mom.lean = 0.42 * (1.0 - k), 0.9)
	await _wait(0.5)
	await _shut_the_door()
	Sfx.music(false)
	_say(Story.OPENING_2)
	await _read()


func _put_down(what: Node3D, at: Transform3D) -> void:
	what.reparent(self, true)
	what.global_transform = at
	Sfx.play_at("stick", at.origin, 0.6, 0.7)


func _shut_the_door() -> void:
	_move(func(k: float) -> void: _open_door(1.0 - k), 0.8, Tween.EASE_IN)
	await _wait(0.72)
	Sfx.play("door", 1.0, 0.85)
	hud.fade(true, 0.06, DARK)
	await _wait(0.9)


# --- Wednesday -----------------------------------------------------------------------

func _lay_the_table() -> void:
	for moved: Array in [["CerealTable", Vector3(21.4, TABLE, -3.4)], ["MilkTable", Vector3(20.8, TABLE, -0.4)], ["PlatesTable", Vector3(20.6, TABLE, 3.2)]]:
		var b := kitchen.body(moved[0])
		if b:
			b.global_position = moved[1]
			b.reset_physics_interpolation()
	for thing: Array in [["film/board", 0.085, BOARD_PLACE, 0.0], ["film/napkin", 0.11, Vector3(10.4, TABLE, -2.6), 0.2], ["film/mug", 0.071, Vector3(10.3, TABLE + 0.11, -2.7), 0.35],
		["film/salt", 0.068, Vector3(12.2, TABLE, -4.1), 0.2], ["film/pepper", 0.062, Vector3(11.3, TABLE, -4.4), 0.0], ["film/egg_cup", 0.066, Vector3(8.5, TABLE, -2.3), 0.0],
		["film/butter_dish", 0.075, Vector3(19.0, TABLE, -3.7), -0.3], ["film/juice", 0.085, Vector3(18.4, TABLE, -1.4), 0.0], ["fine/toaster", 0.10, Vector3(8.6, TABLE, -4.2), 0.25]]:
		_thing(thing[0], thing[1], thing[2], thing[3])
	_knife = _thing("film/knife", 0.062)
	_toast = _thing("film/toast", 0.055)
	_bitten = _thing("film/toast_bitten", 0.055)
	_toast.visible = false
	_bitten.visible = false


func _wednesday() -> void:
	hud.say("")
	kitchen.let_the_sun_in()
	_light_the_lamps(false)
	_open_door(0.0)
	bag.visible = false
	_lay_the_table()
	avo.reparent(self, false)
	avo.scale = Vector3.ONE
	avo.global_transform = Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI + 0.62), BOARD_PLACE + Vector3(-0.4, 0.42 + 0.55, 0.1))
	mom.dress("pyjamas")
	mom.position = COOK_PLACE
	mom.rotation.y = 0.0
	mom.crouch = 0.0
	mom.lean = 0.10
	mom.eyes_open = 0.35
	mom.brows = 0.0
	mom.mouth = Mom.Mouth.FLAT
	mom.watch = null
	mom.look_at_point = BOARD_PLACE + Vector3(-3.0, 1.0, 6.0)
	for side in 2:
		mom.reach[side] = 0.0
		mom.keep[side] = null
	mom.shape_hand(0, "fist")
	_held = [[_knife, 0, Basis(Vector3.BACK, 0.12), Vector3(-0.6, -0.4, 0)]]
	mom.elbow[0] = Vector3(-1.0, -0.6, -0.2)
	mom.elbow[1] = Vector3(1.0, -0.6, -0.2)
	mom.hand_at[0] = Vector3(11.9, 12.4, -3.6)
	mom.palm[0] = Vector3(0.2, -0.3, 1.0)
	mom.reach[0] = 1.0
	mom.hand_at[1] = Vector3(17.4, 10.0, -4.0)
	mom.palm[1] = Vector3(0, -1, 0)
	mom.reach[1] = 1.0
	cat.position = Kitchen.SUNSPOT
	cat.rotation.y = 0.0
	cat.sprawl = 1.0
	cat.height = 0.95
	cat.eyes_open = 0.0
	Sfx.ambience("birds", kitchen, Vector3(46, 16, 2), 0.7, 16.0)
	# Along everything that makes a breakfast.
	_cut(Vector3(8.0, 10.7, 1.6), Vector3(9.4, 10.0, -3.0), 40.0, 5.5)
	_glide(Vector3(13.4, 10.9, 2.0), Vector3(14.6, 10.0, -2.8), 5.0, 42.0)
	await _wait(0.2)
	hud.fade(false, 0.5)
	_say(Story.OPENING_3)
	await _wait(0.8)
	Sfx.play_at("tick", Vector3(10, 21, -31), 0.6)
	await _wait(3.6)
	if _skip: return
	# From where he lies she is as big as a house, and only half awake.
	hud.say("")
	_cut(Vector3(17.6, 9.8, 6.2), Vector3(14.4, 14.6, -6.0), 60.0, 16.0)
	_glide(Vector3(16.8, 9.75, 5.4), Vector3(14.4, 14.8, -6.0), 4.0, 59.0)
	mom.look_at_point = avo.global_position
	await _wait(0.5)
	mom.mouth = Mom.Mouth.OPEN
	mom.eyes_open = 0.0
	mom.brows = 0.8
	Sfx.play("yawn", 0.5, 0.62)
	await _wait(1.3)
	mom.mouth = Mom.Mouth.SMILE
	mom.eyes_open = 0.75
	mom.brows = 0.2
	_hand(0, Vector3(12.6, 13.6, -2.9), 0.9)
	await _wait(1.2)
	if _skip: return
	# Nobody asked him.
	_cut(Vector3(13.2, 11.5, 3.2), Vector3(14.5, 10.8, -2.6), 44.0, 7.0)
	_glide(Vector3(13.4, 11.2, 2.5), Vector3(14.6, 10.6, -2.6), 1.4, 42.0)
	await _hand(0, Vector3(13.2, 12.5, -2.5), 0.8)
	await _wait(0.35)
	if _skip: return
	_hand(0, Vector3(13.0, 10.35, -2.5), 0.09, Vector3.INF, Tween.EASE_IN)
	await _wait(0.09)
	Sfx.play("knife", 1.2)
	hud.blink(Color(1, 1, 1), 0.35)
	eye.shake(0.45)
	_split()
	await _hand(0, Vector3(11.4, 12.6, -3.4), 0.8)
	await _wait(0.5)


## The knife went through: two halves on their backs.
func _split() -> void:
	avo.visible = false
	for i in 2:
		var half := HeroModel.new()
		add_child(half)
		half.undress()
		half.wear("plain")
		half.has_seed = i == 0
		# On its back, tip away from us. Its middle is a good bit above its feet.
		half.global_basis = Basis(Vector3.UP, PI + (0.25 if i == 0 else -0.3)) * Basis(Vector3.RIGHT, PI * 0.5)
		half.global_position = BOARD_PLACE + Vector3(-1.05 if i == 0 else 0.75, 0.42, 0.25) - half.global_basis.y * 0.62 + Vector3.UP * 0.30
		half.squash(0.3)
		if i == 0:
			_mine = half
		else:
			_other = half
	Debris.puff(BOARD_PLACE + Vector3(0, 0.9, 0.2), Color("b9d15a"), 16, 0.05, 2.4)


# --- one half became toast --------------------------------------------------------------

func _toast_time() -> void:
	mom.watch = _other
	_cut(Vector3(13.6, 12.4, 1.2), Vector3(14.7, 9.7, -2.5), 38.0, 5.5)
	_glide(Vector3(13.4, 11.4, 0.9), Vector3(14.4, 9.8, -2.4), 3.4, 36.0)
	mom.shape_hand(1, "hold")
	await _hand(1, _other.global_position + Vector3(0.1, 0.9, -0.4), 0.8, Vector3(0, -1, 0.2))
	if _skip: return
	_other.reparent(mom.grip[1], true)
	Sfx.play_at("stick", _other.global_position, 0.5, 0.8)
	_say(Story.OPENING_4)
	await _hand(1, Vector3(19.0, 15.0, -5.0), 1.0, Vector3(0, -0.5, 1.0), Tween.EASE_IN)
	Sfx.play_at("toaster", Vector3(8.6, 10, -4.2), 0.9)
	await _read()
	if _skip: return
	# The one who stayed can watch.
	_other.visible = false
	_knife.global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(17.2, TABLE + 0.15, 0.6))
	mom.shape_hand(0, "flat")
	mom.reach[0] = 1.0
	mom.hand_at[0] = Vector3(11.4, 9.7, -4.6)
	mom.palm[0] = Vector3(0, -1, 0)
	mom.eyes_open = 1.0
	mom.lean = 0.05
	_toast.visible = true
	_held = []
	for t: Node3D in [_toast, _bitten]:
		_held.append([t, 1, Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.75), Vector3(-0.75, 0.1, 0.5)])
	mom.watch = null
	mom.look_at_point = Vector3(15.6, 16.8, 4.0)
	mom.shape_hand(1, "flat")
	mom.hand_at[1] = Vector3(17.0, 15.0, -3.2)
	mom.palm[1] = Vector3(-1, 0.4, 0.2)
	_cut(Vector3(12.5, 10.2, 6.4), Vector3(14.5, 15.2, -6.0), 58.0, 16.0)
	_glide(Vector3(12.8, 10.2, 5.6), Vector3(14.6, 15.4, -6.0), 6.0, 56.0)
	hud.say("")
	await _wait(0.6)
	mom.mouth = Mom.Mouth.OPEN
	await _hand(1, mom.head.global_transform * Vector3(1.35, 0.2, 2.6), 0.7)
	if _skip: return
	Sfx.play("crunch", 1.0, 0.8)
	_toast.visible = false
	_bitten.visible = true
	Debris.puff(mom.head.global_transform * Vector3(0, 0.5, 2.0), Color("d69e58"), 10, 0.06, 1.6)
	mom.mouth = Mom.Mouth.SMILE
	_hand(1, Vector3(17.2, 14.4, -3.0), 0.6)
	_say(Story.OPENING_5)
	mom.brows = 1.0
	for i in 5:
		mom.mouth = Mom.Mouth.HUM if i % 2 == 0 else Mom.Mouth.FLAT
		await _wait(0.22)
	mom.mouth = Mom.Mouth.SMILE
	mom.eyes_open = 0.0
	mom.humming = true
	Sfx.play("hum", 0.5)
	await _read()
	mom.humming = false
	mom.eyes_open = 1.0


# --- and the other one ---------------------------------------------------------------------

func _tomorrow() -> void:
	hud.say("")
	await hud.fade(true, 0.2, DARK)
	_open_door(1.0)
	_held = []
	_toast.visible = false
	_bitten.visible = false
	mom.position = Vector3(-31.0, 0, -18.6)
	mom.rotation.y = PI
	mom.lean = 0.1
	mom.shape_hand(0, "hold")
	mom.elbow[0] = Vector3(-1.0, -0.4, -0.2)
	mom.palm[0] = Vector3(-0.1, 0.4, 1.0)
	mom.reach[0] = 1.0
	mom.reach[1] = 0.0
	mom.hand_at[0] = Vector3(-28.9, 13.6, -22.0)
	_mine.reparent(mom.grip[0], false)
	_mine.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.6, 0.35))
	mom.watch = _mine
	mom.brows = 0.4
	mom.mouth = Mom.Mouth.SMILE
	cat.sprawl = 0.0
	cat.eyes_open = 1.0
	cat.height = 1.7
	cat.position = Vector3(-24.6, 0, -17.6)
	cat.rotation.y = 0.9
	cat.look_at_point = _mine.global_position
	# Down she goes, all the way to the bottom.
	_cut(Vector3(-17.0, 11.6, -7.0), Vector3(-30.2, 12.6, -20.6), 52.0, 26.0)
	_glide(Vector3(-19.6, 6.4, -10.4), Vector3(-30.4, 7.8, -21.6), 4.2, 47.0)
	hud.fade(false, 0.3)
	mom.talking = true
	_say(Story.MOM_TOMORROW, Story.MOM)
	await _wait(1.1)
	mom.talking = false
	_move(func(k: float) -> void:
		mom.crouch = k * 1.05
		mom.lean = lerpf(0.1, 0.36, k)
		mom.hand_at[0] = Vector3(-28.9, 13.6, -22.0).lerp(Vector3(-30.4, 4.6, -23.2), k), 1.5)
	await _wait(1.5)
	await _read()
	if _skip: return
	hud.say("")
	# The same shelf as always. A new face.
	_bulb.position = Vector3(-31.6, 4.9, -28.0)
	_cut(Vector3(-30.3, 2.9, -30.3), Vector3(-31.8, 3.3, -22.0), 58.0, 30.0)
	mom.hand_at[0] = Vector3(-30.6, 4.2, -23.6)
	await _hand(0, DRAWER + Vector3(0.0, 0.95, 0.9), 0.9, Vector3(-0.1, 0.0, 1.0))
	if _skip: return
	_put_down(_mine, Transform3D(Basis(Vector3.UP, 1.0), DRAWER))
	mom.shape_hand(0, "flat")
	await _hand(0, DRAWER + Vector3(0.6, 2.4, 2.8), 0.6, Vector3(0, -1, 0.3))
	_drop_hand(0, 0.7)
	await _wait(0.3)
	await _shut_the_door()
	if _skip: return
	# It is dark, but it is not empty.
	_lights_out()
	_cut(Vector3(-29.6, 2.9, -26.0), Vector3(-32.7, 2.45, -28.3), 52.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.55, 0.75, 1.0)
	glow.light_energy = 0.0
	glow.omni_range = 4.5
	add_child(glow)
	glow.position = DRAWER + Vector3(-0.4, 1.9, 0.4)
	create_tween().tween_property(glow, "light_energy", 0.9, 1.2)
	hud.fade(false, 0.5, DARK)
	await _wait(1.9)
	if _skip: return
	_lemon[0].visible = false
	_lemon[1].visible = true
	Sfx.play("pop", 0.6, 0.7)
	await _wait(1.5)


## The door is shut. No lamp, no sun, no sky.
func _lights_out() -> void:
	mom.visible = false
	for l: Node in kitchen.get_node("Light").get_children():
		if l is Light3D:
			(l as Light3D).visible = false
	for l: Node in kitchen.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	var env := (kitchen.get_node("Light/World") as WorldEnvironment).environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	env.volumetric_fog_enabled = false
