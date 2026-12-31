class_name Ending
extends Game
## Friday morning, and then all the other days. Nobody plays this part. It is what he has let go of.
##
## Two worlds are ready at the same time: the garden, with the light on, and the page with everything
## that is below it. The camera brings its own air along, so they do not get mixed up.

const SPOT := Vector3(115.4, 0.0, 100.6)  ## the hole. Later there is something else
const SIDE := Vector3(0.10, 0.0, -1.0)  ## from here one looks at it: the heap is behind it, the wall, and the sky
const NEST := Vector3(4.6, 36.6, -15.4)  ## from the tree
const HOLE := Vector2(Underground.HOLE, Underground.FLOOR)
const SET := Vector3(0.0, 420.0, 0.0)  ## one wall of a kitchen, a fridge, and nothing else
const LENS := 36.0

static var only := ""  ## for tests: just this part

var garden: Garden
var day: GardenDay
var ground: Underground
var credits: Credits

var _made: Array[Node] = []
var _moves: Array[Tween] = []
var _folk: Array[Mom] = []
var _rigs: Array[CatRig] = []
var _birds: Array[CrowRig] = []
var _time := 0.0
var _tree: AvocadoTree
var _below := false
var _shoot: MultiMesh
var _way := PackedVector3Array()
var _tip: Node3D
var _flakes: MultiMeshInstance3D
var _flake_look: ShaderMaterial


func _setup() -> void:
	number = 7
	garden = level as Garden
	hero.visible = false
	hero.controllable = false
	hero.set_physics_process(false)
	hero.place(Vector3(70, 60, 60), 0.0)
	hero.browning = 0.0
	seed_body.hold()
	seed_body.visible = false
	seed_body.in_film = true
	hud.bare = true
	hud.seed_matters = false
	hud.fighting = false
	day = GardenDay.new()
	add_child(day)
	day.set_up(garden)
	await Loading.breath()
	ground = (load("res://scenes/underground.tscn") as PackedScene).instantiate()
	add_child(ground)
	await ground.wait_until_built()
	# There can only be one air for everybody. The camera takes this one along when it goes down there.
	var world := ground.get_node("Light/World")
	world.get_parent().remove_child(world)
	world.queue_free()
	ground.rain = 0.0
	ground.belly.visible = false
	ground.visible = false
	_tree = AvocadoTree.new()
	add_child(_tree)
	_tree.position = SPOT
	_tree.visible = false
	day.more.append(_tree.look)
	for n: String in ["LampD"]:  # it is in the way
		if garden.body(n):
			garden.body(n).visible = false
	await Loading.breath()
	_build_snow()
	eye.active = false
	eye.camera.far = 1400.0
	Save.reached(7, SoilChapter.THE_MORNING)


func _process(delta: float) -> void:
	super(delta)
	if get_tree().paused:
		return
	_time += delta
	for who in _folk:
		if is_instance_valid(who):
			who.step(delta)
	for cat in _rigs:
		if is_instance_valid(cat):
			cat.step(delta)
	for crow in _birds:
		if is_instance_valid(crow):
			crow.step(delta)
	RenderingServer.global_shader_parameter_set("view_target", Vector3(0, -1000, 0))
	if _below:
		var cam := eye.camera.global_transform
		ground.look_here(Vector2(cam.origin.x, cam.origin.y))
	else:
		day.look_from(eye.camera.global_position)
	if _flakes.visible:
		_flake_look.set_shader_parameter("middle", eye.camera.global_position - eye.camera.global_basis.z * 14.0)


# --- helpers ------------------------------------------------------------------------------------------------

func _shot_from(from: Vector3, look: Vector3, fov := 40.0, sharp := 0.0) -> void:
	_camera(from, look, fov)
	if _below:
		_focus(0.0)
	else:
		_focus(sharp if sharp > 0.0 else from.distance_to(look) * 1.3)


func _line(text: String, who := "") -> void:
	if who == "":
		hud.say("")
	_say(text, who)
	await _read()
	hud.say("")


func _says(who: Mom, text: String, label: String) -> void:
	who.talking = true
	await _line(text, label)
	who.talking = false


func _move(what: Callable, seconds: float, ease_type := Tween.EASE_IN_OUT, trans := Tween.TRANS_CUBIC) -> Tween:
	what.call(0.0)
	var t := create_tween()
	t.tween_method(what, 0.0, 1.0, seconds).set_trans(trans).set_ease(ease_type)
	_moves.append(t)
	return t


func _mesh(model: String, v: float, at := Vector3.ZERO, yaw := 0.0, parent: Node3D = null, stands := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var file := "res://assets/props/%s.vox" % model
	var g := VoxelGrid.load_vox(file)
	mi.mesh = VoxelMesher.model(file, v, Vector3(-g.nx * 0.5, 0.0, -g.nz * 0.5) * v if stands else Vector3.INF)
	mi.material_override = VoxelBody.PROP_MATERIAL
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(parent if parent else self as Node).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	if parent == null:
		_made.append(mi)
	return mi


func _box(at: Vector3, size: Vector3, color: Color, plain := false) -> MeshInstance3D:
	var mi := garden._flat_box(at, size, color, plain)
	mi.reparent(self, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_made.append(mi)
	return mi


func _fill(at: Vector3, energy := 1.0, wide := 12.0, color := Color(1.0, 0.92, 0.80)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = wide
	l.light_specular = 0.1
	l.light_volumetric_fog_energy = 0.0
	l.position = at
	add_child(l)
	_made.append(l)
	return l


func _child(outfit: String, big: float, at: Vector3, yaw: float) -> Kid:
	var kid := Kid.new()
	kid.outfit = outfit
	add_child(kid)
	kid.size = big
	kid.scale = Vector3.ONE * big
	kid.head.scale = Vector3.ONE * 1.72 * lerpf(1.0, 0.66, clampf((big - 0.62) / 0.36, 0.0, 1.0))
	kid.position = at
	kid.rotation.y = yaw
	_folk.append(kid)
	_made.append(kid)
	return kid


func _mother(outfit: String, at: Vector3, yaw: float) -> Mom:
	var mom := Mom.new()
	mom.outfit = outfit
	add_child(mom)
	mom.position = at
	mom.rotation.y = yaw
	_folk.append(mom)
	_made.append(mom)
	return mom


## `yaw` 0 is towards +z, like everybody in this family.
static func _facing(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _goes(who: Mom, to: Vector3, seconds: float, sound := "slipper") -> void:
	var from := who.position
	who.rotation.y = _facing(from, to)
	who.pace = from.distance_to(to) / seconds
	var steps := func(_side: int) -> void: Sfx.play_at(sound, who.global_position, 0.5, randf_range(0.8, 1.0))
	who.stepped.connect(steps)
	_move(func(k: float) -> void: who.position = from.lerp(to, k), seconds, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR).tween_callback(func() -> void:
		who.pace = 0.0
		who.stepped.disconnect(steps))


func _clear() -> void:
	for t in _moves:
		t.kill()
	_moves.clear()
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_folk.clear()
	_rigs.clear()
	_birds.clear()
	_flakes.visible = false
	_skip = false
	_armed = false
	_hold = 0.0
	hud.say("")
	_focus(0.0)


## Up there it is day, and down there one can only see what the lamp shows.
func _go_down(yes: bool) -> void:
	_below = yes
	ground.visible = yes
	garden.visible = not yes
	_tree.visible = _tree.visible and not yes
	eye.camera.environment = ground._world if yes else null
	Debris.floors = ground._ground_for_crumbs if yes else Callable()
	Debris.clear()


## One white picture, like when somebody takes a photo.
func _next_day() -> void:
	hud.blink(Color(1.0, 0.99, 0.94), 0.45)


func _build_snow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var one := BoxMesh.new()
	one.size = Vector3.ONE * 0.16
	mm.mesh = one
	mm.instance_count = 700
	for i in 700:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-23, 23), rng.randf_range(-17, 17), rng.randf_range(-23, 23))))
	_flake_look = ShaderMaterial.new()
	_flake_look.shader = preload("res://shaders/rain.gdshader")
	_flake_look.set_shader_parameter("much", 1.0)
	_flakes = MultiMeshInstance3D.new()
	_flakes.multimesh = mm
	_flakes.material_override = _flake_look
	_flakes.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flakes.visible = false
	add_child(_flakes)


## Water, out of a glass, onto a small piece of ground.
func _pour(from: Vector3, to: Vector3, seconds: float) -> void:
	Sfx.play("stream", 0.5, 1.25)
	var left := seconds
	while left > 0.0 and not _skip:
		Debris.puff(from.lerp(to, 0.1), Color("a8d8f0"), 2, 0.10, 0.5, (to - from) * 0.6 + Vector3.DOWN * 2.0)
		await _wait(0.05)
		left -= 0.05
	Debris.puff(to, Color("a8d8f0"), 8, 0.09, 2.0, Vector3.UP * 2.5)


# --- the parts ------------------------------------------------------------------------------------------------------

func _open() -> void:
	stage = Stage.OPENING
	start_film()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: Array in [["morning", _morning], ["days", _every_day], ["nothing", _nothing_happened], ["grows", _it_grows], ["leaves", _it_has_leaves], ["years", _all_the_years], ["ripe", _not_ripe_yet], ["kitchen", _in_the_kitchen]]:
		if only != "" and part[0] != only:
			continue
		await (part[1] as Callable).call()
		_clear()
	_print_the_credits()


func _again() -> void:
	_open()


# --- in the morning I went out to look ---------------------------------------------------------------------------------

## A hole, exactly as big as he was, and a stick with a name on it.
func _the_hole(open := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	if open:
		_box(SPOT + Vector3(0, 0.03, 0), Vector3(1.5, 0.06, 1.1), Color(0.05, 0.03, 0.025), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(SPOT + Vector3(0, 0.03, 0), Vector3(1.1, 0.062, 1.5), Color(0.05, 0.03, 0.025), true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.75, 1.9) if open else rng.randf_range(0.0, 1.7)
		var s := rng.randf_range(0.16, 0.42) * (1.0 if r < 1.5 else 0.6)
		var b := _box(SPOT + Vector3(cos(a) * r, s * 0.35, sin(a) * r), Vector3.ONE * s, Color8(86, 60, 45).lerp(Color8(62, 42, 34), rng.randf()))
		b.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
	# Popsicle has given him the stick, and the ants have brought it here.
	var stick := _box(SPOT + Vector3(1.75, 1.5, -0.5), Vector3(0.34, 3.4, 0.12), Color8(226, 190, 138))
	stick.rotation = Vector3(-0.05, 0.62 + PI, 0.05)
	for half in 2:
		var label := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.86, 1.16)
		label.mesh = quad
		var look := StandardMaterial3D.new()
		look.albedo_texture = Sticker.picture(self, Story.hero_name(), "plain")
		look.uv1_scale = Vector3(0.5, 1, 1)
		look.uv1_offset = Vector3(0.5 * half, 0, 0)
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		look.alpha_scissor_threshold = 0.5
		look.roughness = 0.5
		label.material_override = look
		stick.add_child(label)
		label.position = Vector3(-0.44 + 0.88 * half, 1.25 - 0.05 * half, 0.08 + 0.01 * half)
		label.rotation.z = 0.05 - 0.09 * half


func _morning() -> void:
	Sfx.music(false)
	day.season("morning")
	_the_hole()
	Sfx.play("birds", 0.7)
	var kid := _child("morning", Kid.SMALL, Vector3(84, 0, 62), 0.0)
	kid.look_at_point = SPOT + Vector3(0, 3, 0)
	kid.mouth = Mom.Mouth.FLAT
	_shot_from(Vector3(60.0, 9.0, 60.0), Vector3(104.0, 9.0, 92.0), 46.0, 300.0)
	_glide(Vector3(66.0, 8.0, 62.0), Vector3(108.0, 8.0, 96.0), 9.0, 42.0)
	_goes(kid, Vector3(108.4, 0, 93.4), 6.4)
	await hud.fade(false, 2.6, Color.BLACK)
	await _line(Story.R_MORNING)
	if _skip: return
	await _wait(1.2)
	if _skip: return
	# Down there. Two boots come along.
	_shot_from(SPOT + Vector3(3.6, 1.5, 5.0), SPOT + Vector3(-0.3, 1.0, -0.6), 38.0, 14.0)
	_glide(SPOT + Vector3(3.0, 1.9, 4.4), SPOT + Vector3(-0.2, 1.0, -0.6), 6.0, 36.0)
	kid.position = SPOT + Vector3(-6.4, 0, -8.4)
	_goes(kid, SPOT + Vector3(-2.6, 0, -3.4), 1.8)
	await _wait(1.9)
	kid.look_at_point = SPOT
	await _line(Story.R_HOLE[0])
	if _skip: return
	_shot_from(SPOT + Vector3(-0.4, 2.4, -4.6), SPOT + Vector3(1.75, 2.4, -0.5), 30.0, 9.0)
	_glide(SPOT + Vector3(0.0, 2.7, -3.8), SPOT + Vector3(1.75, 2.6, -0.5), 5.0, 30.0)
	await _line(Story.R_HOLE[1])
	if _skip: return
	# Whoever it was is already on the way home.
	var ants := Ants.new()
	ants.many = 26
	ants.round_and_round = false
	add_child(ants)
	_made.append(ants)
	var way := []
	for i in 14:
		way.append(SPOT + Vector3(1.2 - i * 0.9, 0.04, -1.6 - i * 0.75 + 0.5 * sin(i * 0.9)))
	ants.fast = 1.7
	ants.march(way)
	ants.head = ants.length() * 0.9
	_shot_from(SPOT + Vector3(-7.4, 1.0, -3.4), SPOT + Vector3(-3.0, 0.2, -4.4), 36.0, 9.0)
	_glide(SPOT + Vector3(-7.8, 1.1, -4.4), SPOT + Vector3(-4.0, 0.2, -5.4), 6.0, 36.0)
	kid.visible = false
	await _line(Story.R_HOLE[2])
	if _skip: return
	kid.visible = true
	await _he_waters(kid, "fine/glass", 0.055)
	if _skip: return
	await _says(kid, Story.KID_FOUR, Story.KID)
	if _skip: return
	_goes(kid, Vector3(98.0, 0, 82.0), 3.0)
	await _wait(1.6)


## He gets down on his knees for it, and he takes his time.
func _he_waters(kid: Kid, model: String, v: float) -> void:
	var at := SPOT + Vector3(-2.9, 0, -3.3)
	kid.position = at
	kid.rotation.y = _facing(at, SPOT)
	kid.look_at_point = SPOT + Vector3(0, 0.4, 0)
	_shot_from(SPOT + Vector3(-19.5, 8.6, 8.4), SPOT + Vector3(-1.8, 6.4, -1.8), 38.0, 34.0)
	_glide(SPOT + Vector3(-17.0, 7.4, 8.0), SPOT + Vector3(-1.6, 5.2, -1.6), 7.0, 37.0)
	var glass := _mesh(model, v, Vector3.ZERO, 0.0, null, false)
	kid.shape_hand(1, "hold")
	kid.reach[1] = 1.0
	var hold := func(k: float) -> void:
		kid.crouch = 0.62 * minf(k * 2.0, 1.0)
		var p := at.lerp(SPOT, 0.52 + 0.14 * k) + Vector3(0, lerpf(4.6, 3.1, minf(k * 2.0, 1.0)), 0)
		glass.position = p
		glass.rotation = Vector3(0, kid.rotation.y, 0)
		glass.rotate_object_local(Vector3.RIGHT, 1.65 * smoothstep(0.45, 1.0, k))
		kid.hand_at[1] = p + Vector3(0, -0.1, 0)
	_move(hold, 1.6, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await _wait(0.5)
	kid.talking = true
	_say(Story.KID_WATER_2, Story.KID)
	await _wait(1.0)
	kid.talking = false
	_pour(glass.position + (SPOT - at).normalized() * 0.4, SPOT + Vector3(0, 0.2, 0), 1.5)
	await _read()
	hud.say("")
	await _wait(0.6)
	_move(func(k: float) -> void: hold.call(1.0 - k), 1.2, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await _wait(1.25)
	_move(func(k: float) -> void:  # he takes it along
		glass.position = kid.palm_place(1)
		kid.reach[1] = maxf(1.0 - k * 20.0, 0.0), 12.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


# --- and I was ----------------------------------------------------------------------------------------------------------------

## The same place, over and over again. Only everything else changes.
func _every_day() -> void:
	Sfx.tune("music_years_1")
	var days := [["summer", "summer", 0.63, "garden/watering_can", 0.080], ["rain", "rain", 0.64, "garden/watering_can", 0.080], ["autumn", "school", 0.65, "garden/watering_can", 0.080], ["winter", "winter", 0.67, "fine/glass", 0.060]]
	for i in days.size():
		var d: Array = days[i]
		for t in _moves:
			t.kill()
		_moves.clear()
		for n in _made:
			if is_instance_valid(n):
				n.queue_free()
		_made.clear()
		_folk.clear()
		_next_day()
		day.season(d[0])
		_the_hole(false)
		_flakes.visible = d[0] in ["winter", "rain"]
		_flake_look.set_shader_parameter("fast", 5.0 if d[0] == "winter" else 44.0)
		(_flakes.multimesh.mesh as BoxMesh).size = Vector3.ONE * 0.16 if d[0] == "winter" else Vector3(0.045, 1.4, 0.045)
		if d[0] == "autumn":
			_leaves_on_the_lawn()
		var at := SPOT + Vector3(3.6, 0, -4.4)
		var kid := _child(d[1], d[2], at, _facing(at, SPOT))
		kid.look_at_point = SPOT
		kid.crouch = 0.22
		_shot_from(SPOT + Vector3(-25.0, 9.4, -5.2), SPOT + Vector3(1.0, 6.7, -1.4), 37.0, 44.0)
		_glide(SPOT + Vector3(-23.8, 9.0, -5.0), SPOT + Vector3(1.0, 6.7, -1.4), 9.0, 36.0)
		var can := _mesh(d[3], d[4], Vector3.ZERO, 0.0, null, false)
		kid.shape_hand(1, "hold")
		kid.reach[1] = 1.0
		var p := at.lerp(SPOT, 0.56) + Vector3(0, 5.4, 0)
		can.position = p
		can.rotation = Vector3(0, kid.rotation.y - (PI * 0.5 if "can" in str(d[3]) else 0.0), 0)
		kid.hand_at[1] = p + Vector3(0, 0.5, 0)
		var tip := can.basis
		_move(func(k: float) -> void: can.basis = Basis((SPOT - at).normalized().cross(Vector3.DOWN).normalized(), 0.75 * k) * tip, 0.8)
		if i == 1:
			Sfx.play("rain", 0.3)
		_say(Story.R_WATER[i])
		await _wait(0.7)
		_pour(p + (SPOT - at).normalized() * 1.6 + Vector3(0, -0.4, 0), SPOT + Vector3(0, 0.3, 0), 2.4)
		await _read()
		hud.say("")
		if _skip: return
		await _wait(0.5)


func _leaves_on_the_lawn() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 110:
		var p := SPOT + Vector3(rng.randf_range(-16, 14), 0.0, rng.randf_range(-13, 5))
		var tone := Color8(206, 116, 44).lerp(Color8(226, 176, 66), rng.randf())
		var b := _box(p + Vector3(0, rng.randf_range(0.1, 0.7), 0), Vector3(0.7, 0.06, 0.5), tone)
		b.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
		if i % 6 == 0:  # some of them are still on their way
			var from := p + Vector3(6.0, rng.randf_range(9.0, 20.0), 3.0)
			_move(func(k: float) -> void:
				b.position = from.lerp(p, k) + Vector3(sin(k * 13.0 + i), 0, cos(k * 11.0)) * 0.9
				b.rotation = Vector3(k * 9.0, k * 4.0, k * 6.0), rng.randf_range(3.0, 6.0), Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)


# --- for a long time nothing happened ------------------------------------------------------------------------------------------

func _nothing_happened() -> void:
	_next_day()
	day.season("spring")
	_the_hole(false)
	var at := SPOT + Vector3(-3.4, 0, -2.4)
	var kid := _child("school", 0.68, at, _facing(at, SPOT))
	kid.look_at_point = SPOT + Vector3(0, 0.6, 0)
	kid.crouch = 0.86
	kid.lean = 0.16
	kid.mouth = Mom.Mouth.FLAT
	kid.reach = [1.0, 1.0]
	kid.shape_hand(0, "fist")
	kid.shape_hand(1, "fist")
	var snail := Snail.new()
	add_child(snail)
	_made.append(snail)
	snail.scale = Vector3.ONE * 0.8
	_shot_from(SPOT + Vector3(-11.4, 3.6, 15.4), SPOT + Vector3(-2.2, 4.7, -1.4), 38.0, 30.0)
	_glide(SPOT + Vector3(-10.4, 3.3, 14.2), SPOT + Vector3(-2.2, 4.5, -1.4), 12.0, 36.0)
	var a := SPOT + Vector3(-13.0, 0.0, 5.0)
	var b := SPOT + Vector3(-1.8, 0.0, 6.8)
	_move(func(k: float) -> void: snail.put(a.lerp(b, k), _facing(a, b)), 12.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	_move(func(_k: float) -> void:
		var chin := kid.head.global_transform * Vector3(0, 0.05, 1.15)
		kid.hand_at[0] = chin + kid.global_basis.x.normalized() * -0.75
		kid.hand_at[1] = chin + kid.global_basis.x.normalized() * 0.75, 12.0)
	await _wait(1.0)
	await _line(Story.R_NOTHING[0])
	if _skip: return
	kid.eyes_open = 0.4
	await _wait(1.6)
	if _skip: return
	await _line(Story.R_NOTHING[1])
	if _skip: return
	await _wait(0.8)
	await hud.fade(true, 0.7, Color.BLACK)


# --- and one night ------------------------------------------------------------------------------------------------------------------

## Where it goes: straight up, apart from a small detour to somebody who has been waiting for this.
func _way_up() -> void:
	_way.clear()
	var y := Underground.FLOOR + 0.6
	while y < 0.6:
		var x := Underground.HOLE + 0.35 * sin(y * 0.7) + 0.2 * sin(y * 1.9)
		x += 12.6 * exp(-pow((y + 39.0) / 11.0, 2.0)) - 7.0 * exp(-pow((y + 70.0) / 10.0, 2.0))
		_way.append(Vector3(x, y, 0.12))
		y += 0.30


func _it_grows() -> void:
	_go_down(true)
	ground.set_mood("bottom", 0.0)
	_way_up()
	# What is still there.
	var g := VoxelGrid.load_vox("res://assets/props/soil/last_floor.vox")
	var bed := _mesh("soil/last_floor", 0.125, Vector3(Underground.HOLE, Underground.FLOOR - 14.0 * 0.125, -0.25 - g.nz * 0.0625))
	bed.name = "Bed"
	_mesh("soil/blanket", 0.125, Vector3(Underground.HOLE, Underground.FLOOR - 0.08, Earth.WALK - 0.35))
	var spoon := MeshInstance3D.new()
	var sg := VoxelGrid.load_vox("res://assets/props/film/teaspoon.vox")
	spoon.mesh = VoxelMesher.whole_mesh(sg, HeroModel.SPOON_VOXEL, Vector3(-sg.nx * 0.5, -sg.ny * 0.24, -sg.nz * 0.5) * HeroModel.SPOON_VOXEL)
	spoon.material_override = VoxelBody.MATERIAL
	spoon.position = Vector3(Underground.HOLE - 0.72, Underground.FLOOR + 0.5, Earth.WALK - 0.95)
	spoon.rotation = Vector3(-0.12, 0.35, 0.16)
	add_child(spoon)
	_made.append(spoon)
	for m: Array in [["glow_a", -38.6, 0.09], ["glow_b", -27.6, 0.09], ["glow_a", -41.0, 0.07]]:
		_mesh("soil/" + m[0], m[2], Vector3(m[1], Underground.FLOOR, -4.2), m[1])
	var lemon_at := Vector3(Underground.LEMON.x - 0.4, Underground.LEMON.y - 0.4, -2.0)
	ground.earth.dig(Vector2(lemon_at.x, lemon_at.y + 0.9), 2.2)
	var lemon := _mesh("soil/lemon_blink", 0.085, lemon_at, 0.0)
	var awake := _mesh("soil/lemon_squeezed", 0.085, lemon_at, 0.0)
	awake.visible = false
	var worm := Worm.new()
	worm.earth = ground.earth
	add_child(worm)
	_made.append(worm)
	worm.put(Vector2(-38.4, -23.0), Vector2(1.0, 0.0), 0.3)
	worm.open_up(5)
	# The shoot itself: one small block after the other.
	_shoot = MultiMesh.new()
	_shoot.transform_format = MultiMesh.TRANSFORM_3D
	_shoot.use_colors = true
	var one := BoxMesh.new()
	one.size = Vector3.ONE
	_shoot.mesh = one
	_shoot.instance_count = _way.size()
	for i in _way.size():
		var k := float(i) / _way.size()
		var wide := lerpf(0.42, 0.30, smoothstep(0.0, 0.15, k))
		_shoot.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 0.4).scaled(Vector3(wide, 0.36, wide)), _way[i]))
		_shoot.set_instance_color(i, Color8(196, 206, 150).lerp(Color8(120, 196, 62), smoothstep(0.0, 0.7, k)).srgb_to_linear())
	_shoot.visible_instance_count = 0
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 0.6
	look.emission_enabled = true
	look.emission = Color(0.16, 0.32, 0.06)
	look.emission_energy_multiplier = 0.55
	var node := MultiMeshInstance3D.new()
	node.multimesh = _shoot
	node.material_override = look
	add_child(node)
	_made.append(node)
	_tip = Node3D.new()
	add_child(_tip)
	_made.append(_tip)
	_mesh("soil/leaf_young", 0.045, Vector3(0, 0.1, 0), 0.0, _tip, false).rotation = Vector3(-1.25, 0.6, 0.0)
	_mesh("soil/leaf_young", 0.045, Vector3(0, 0.1, 0), 0.0, _tip, false).rotation = Vector3(-1.25, -2.4, 0.0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.80, 1.0, 0.45)
	light.light_energy = 2.2
	light.omni_range = 7.5
	light.position = Vector3(0, 0.6, 1.6)
	light.light_volumetric_fog_energy = 0.0
	_tip.add_child(light)
	_tip.visible = false
	# It is very quiet down there. And then it is not.
	Sfx.music(false)
	_below_shot(Vector2(Underground.HOLE, Underground.FLOOR + 1.0), 9.0, 0.26)
	await hud.fade(false, 1.6, Color.BLACK)
	for i in 3:
		Sfx.play("heart", 0.7 + 0.1 * i, 0.72 + 0.05 * i)
		await _wait(0.95 - 0.15 * i)
		if _skip: return _back_up()
	Sfx.play("crack", 0.6, 1.2)
	Sfx.play("sprout", 0.9)
	eye.shake(0.2)
	_crumbs_at(_way[0], 14)
	_tip.visible = true
	_put_tip(0.0)
	_move(func(k: float) -> void: _put_tip(k * 0.016), 1.1, Tween.EASE_OUT, Tween.TRANS_BACK)
	await _wait(1.5)
	if _skip: return _back_up()
	Sfx.tune("music_years_2")
	Sfx.play("grow", 0.9)
	ground.set_mood("road", 2.0)
	var told := {}
	_move(func(k: float) -> void:
		var s := lerpf(0.016, 1.0, k)
		_put_tip(s)
		var p := _tip_place(s)
		var far := lerpf(9.0, 15.0, smoothstep(0.0, 0.2, k))
		var tilt := lerpf(0.26, 0.055, smoothstep(0.0, 0.15, k))
		_below_shot(Vector2(lerpf(p.x, Underground.HOLE, 0.25), p.y + lerpf(0.5, 1.4, k)), far, tilt)
		if p.y > -43.0 and not told.has("lemon"):
			told["lemon"] = true
			lemon.visible = false
			awake.visible = true
			Sfx.play("squeak", 0.7, 1.1)
			var y := awake.position.y
			_move(func(q: float) -> void: awake.position.y = y + 0.9 * absf(sin(q * PI * 3.0)) * (1.0 - q * 0.6), 1.2, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
		if p.y > -26.0 and not told.has("worm"):
			told["worm"] = true
			worm.crawl([Vector2(-35.6, -22.4)], 5.0)
			worm.to_us = 0.8, 8.6, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	var rubbed := 0.0
	while rubbed < 8.6 and not _skip:
		await _frame()
		rubbed += get_process_delta_time()
	if _skip: return _back_up()
	# And out.
	Sfx.play("pop", 0.9, 1.3)
	hud.blink(Color(1.0, 1.0, 0.94), 0.9)
	_back_up()


func _back_up() -> void:
	_go_down(false)
	hud.fade(false, 0.1)


func _below_shot(at: Vector2, far: float, tilt := 0.055) -> void:
	if _shot:
		_shot.kill()
	eye.camera.fov = LENS
	eye.camera.look_at_from_position(Vector3(at.x, at.y + far * tilt, far), Vector3(at.x, at.y, Earth.WALK if tilt > 0.1 else 0.0))


func _tip_place(s: float) -> Vector3:
	var k := clampf(s, 0.0, 1.0) * (_way.size() - 1)
	var i := mini(int(k), _way.size() - 2)
	return _way[i].lerp(_way[i + 1], k - i)


## It makes its own way: the soil in front of it moves aside.
func _put_tip(s: float) -> void:
	_shoot.visible_instance_count = clampi(int(s * _way.size()), 0, _way.size())
	var p := _tip_place(s)
	_tip.position = p + Vector3(0, 0.2, 0.1)
	_tip.rotation.z = 0.25 * sin(_time * 6.0)
	ground.earth.dig(Vector2(p.x, p.y + 0.5), 0.75, -INF, 5)
	ground.rub_out(Vector2(p.x, p.y), 0.4)
	if int(s * 260.0) % 5 == 0:
		_crumbs_at(p + Vector3(0, 0.6, 0.2), 1)


func _crumbs_at(p: Vector3, many: int) -> void:
	Debris.puff(p + Vector3(0, 0, 0.3), ground.earth.color_at(Vector2(p.x + 0.8, p.y)), many, 0.16, 2.4, Vector3(0, 1.0, 2.0))


# --- it has leaves ---------------------------------------------------------------------------------------------------------------------

func _it_has_leaves() -> void:
	day.season("spring")
	_the_hole(false)
	_tree.visible = true
	_tree.age = 0.0
	Sfx.tune("music_years_2")
	var at := SPOT + Vector3(-4.7, 0, -1.0)
	var kid := _child("school", 0.70, SPOT + Vector3(-17, 0, -7), 0.0)
	kid.look_at_point = SPOT + Vector3(0, 1.4, 0)
	# Two leaves. One can see through them when the sun is behind them.
	_shot_from(SPOT + Vector3(4.2, 1.3, 1.5), SPOT + Vector3(-0.4, 1.75, -0.1), 34.0, 8.0)
	_glide(SPOT + Vector3(3.6, 1.2, 1.3), SPOT + Vector3(-0.4, 1.7, -0.1), 5.0, 33.0)
	_goes(kid, at, 2.6)
	await _wait(2.7)
	if _skip: return
	kid.rotation.y = _facing(at, SPOT)
	kid.brows = 1.0
	kid.mouth = Mom.Mouth.OPEN
	_move(func(k: float) -> void: kid.crouch = 0.75 * k, 0.6)
	await _wait(0.8)
	if _skip: return
	_shot_from(SPOT + Vector3(13.4, 2.2, 3.4), SPOT + Vector3(-1.0, 4.9, -0.4), 51.0, 34.0)
	_glide(SPOT + Vector3(12.6, 2.0, 3.2), SPOT + Vector3(-1.0, 4.8, -0.4), 6.0, 50.0)
	await _wait(1.0)
	kid.look_at_point = SPOT + Vector3(-60, 20, -70)
	await _says(kid, Story.KID_LEAVES, Story.KID)
	if _skip: return
	await _line(Story.M_NICE, Story.MOM)
	if _skip: return
	kid.look_at_point = SPOT + Vector3(0, 1.4, 0)
	kid.brows = 0.0
	kid.mouth = Mom.Mouth.SMILE
	await _wait(1.0)
	if _skip: return
	# She has come after all.
	var mom := _mother("jumper", SPOT + Vector3(-24.0, 0, -9.0), 0.0)
	mom.look_at_point = SPOT + Vector3(0, 1.4, 0)
	mom.mouth = Mom.Mouth.FLAT
	_goes(mom, SPOT + Vector3(-8.6, 0, -5.2), 2.2, "heel")
	_glide(SPOT + Vector3(17.0, 3.0, 3.8), SPOT + Vector3(-2.4, 7.0, -1.4), 2.6, 52.0)
	await _wait(2.3)
	mom.rotation.y = _facing(mom.position, SPOT)
	_move(func(k: float) -> void:
		mom.lean = 0.40 * k
		mom.crouch = 0.45 * k, 1.0)
	await _wait(1.3)
	if _skip: return
	mom.brows = 1.0
	await _wait(1.3)
	await _says(mom, Story.M_OH, Story.MOM)
	if _skip: return
	mom.mouth = Mom.Mouth.SMILE
	mom.brows = 0.3
	mom.shape_hand(0, "flat")
	mom.palm[0] = Vector3(0, -1, 0)
	_move(func(k: float) -> void:
		mom.reach[0] = k
		mom.hand_at[0] = kid.head.global_position + Vector3(-0.3, 4.3, -0.6), 0.9)
	await _wait(2.6)


# --- all the years -----------------------------------------------------------------------------------------------------------------------------

## The tree from the same side, each time a bit further away.
func _look_at_tree(far: float, high: float, fov := 44.0, turn := 0.0) -> void:
	var from := SPOT + SIDE.rotated(Vector3.UP, turn).normalized() * far + Vector3(0, 3.0 + far * 0.10, 0)
	_shot_from(from, SPOT + Vector3(0, high, 0), fov, far * 2.4)
	_glide(from - SIDE.normalized() * far * 0.05, SPOT + Vector3(0, high, 0), 7.0, fov - 1.5)


func _year(season: String, age: float) -> void:
	for t in _moves:
		t.kill()
	_moves.clear()
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	_made.clear()
	_folk.clear()
	_rigs.clear()
	_birds.clear()
	_next_day()
	day.season(season)
	day.sun_from(Vector3(-0.66, 0.52, -0.50) if season != "evening" else Vector3(-0.80, 0.30, -0.42))
	_tree.visible = true
	_tree.age = age
	_flakes.visible = season == "winter"
	if season == "winter":
		_flake_look.set_shader_parameter("fast", 5.0)
		(_flakes.multimesh.mesh as BoxMesh).size = Vector3.ONE * 0.16


func _all_the_years() -> void:
	Sfx.hand_over("music_years_3")
	# As high as his knees, his belly, his nose.
	_year("summer", 0.10)
	var kid := _child("summer", 0.70, SPOT + Vector3(-4.6, 0, 0.4), 0.0)
	kid.rotation.y = _facing(kid.position, SPOT + SIDE * 14.0)
	kid.look_at_point = SPOT + Vector3(0, 3.2, 0)
	kid.crouch = 0.12
	kid.reach[0] = 1.0
	kid.hand_at[0] = SPOT + Vector3(-1.5, 4.4, -0.3)
	kid.palm[0] = Vector3(0, -1, 0)
	_look_at_tree(29.0, 8.4, 41.0)
	await _wait(3.0)
	if _skip: return
	# One of them has grown faster. Nobody says which.
	_year("autumn", 0.30)
	_leaves_on_the_lawn()
	kid = _child("rain", 0.78, SPOT + Vector3(-5.6, 0, -0.4), 0.0)
	kid.rotation.y = _facing(kid.position, SPOT + SIDE * 22.0)
	kid.look_at_point = SPOT + Vector3(0, 11.0, 0)
	kid.brows = 1.0
	kid.reach[0] = 1.0
	kid.palm[0] = Vector3(0, -1, 0)
	kid.shape_hand(0, "flat")
	_move(func(_k: float) -> void: kid.hand_at[0] = kid.head.global_position + Vector3(0.9, 4.5 * kid.size * kid.head.scale.y, 0.0), 9.0)
	_look_at_tree(35.0, 10.2, 41.0)
	await _wait(3.0)
	if _skip: return
	# Somebody has put a scarf around it. It is cold.
	_year("winter", 0.52)
	kid = _child("winter", 0.86, SPOT + Vector3(-5.4, 0, -2.6), 0.0)
	kid.rotation.y = _facing(kid.position, SPOT)
	kid.look_at_point = SPOT + Vector3(0, 8.0, 0)
	kid.reach = [1.0, 1.0]
	kid.hand_at = [SPOT + Vector3(-1.9, 8.4, -0.4), SPOT + Vector3(-1.2, 8.7, -1.8)]
	for i in 10:
		var a := i / 10.0 * TAU
		_box(SPOT + Vector3(cos(a) * 1.75, 8.4 + 0.12 * sin(a * 2.0), sin(a) * 1.75), Vector3(1.25, 1.1, 0.5), Color8(206, 58, 52) if i % 2 else Color8(238, 232, 222)).rotation.y = -a + PI * 0.5
	_box(SPOT + Vector3(-1.7, 6.9, -1.6), Vector3(0.9, 2.6, 0.4), Color8(206, 58, 52)).rotation.y = 0.7
	_look_at_tree(41.0, 12.0, 42.0)
	await _wait(3.0)
	if _skip: return
	# A place to sit, and somebody old who sits there as well.
	_year("summer", 0.78)
	kid = _child("teen", 0.96, SPOT + Vector3(1.2, -0.4, -6.2), 0.0)
	kid.rotation.y = _facing(SPOT, SPOT + SIDE * 20.0) + 0.25
	kid.crouch = 1.0
	kid.lean = -0.24
	kid.mouth = Mom.Mouth.SMILE
	var front := Vector3(sin(kid.rotation.y), 0, cos(kid.rotation.y))
	var book := _mesh("fine/cookbook", 0.09, kid.position + front * 5.4 + Vector3(0, 8.4, 0), kid.rotation.y + PI, null, false)
	book.rotation.x = 0.7
	kid.look_at_point = book.position
	kid.reach = [1.0, 1.0]
	kid.hand_at = [book.position + kid.global_basis.x.normalized() * -1.3 - front * 0.3, book.position + kid.global_basis.x.normalized() * 1.3 - front * 0.3]
	var cat := CatRig.new()
	cat.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cat)
	_made.append(cat)
	_rigs.append(cat)
	cat.position = SPOT + Vector3(-9.6, 0, -7.6)
	cat.rotation.y = 1.2
	cat.curl = 1.0
	cat.eyes_open = 0.0
	cat.height = 0.9
	_look_at_tree(46.0, 16.5, 46.0)
	Sfx.play("purr", 0.4)
	await _wait(3.4)
	if _skip: return
	# Up there somebody has got what she wanted.
	_year("spring", 1.0)
	_tree.fruit = false
	var home := SPOT + NEST
	_build_nest()
	var crow := CrowRig.new()
	add_child(crow)
	_made.append(crow)
	_birds.append(crow)
	crow.position = home + Vector3(-1.5, 1.0, 1.5)
	crow.rotation.y = _facing(Vector3.ZERO, SIDE) - 0.4
	for i in 3:
		var small := CrowRig.new()
		add_child(small)
		_made.append(small)
		_birds.append(small)
		small.scale = Vector3.ONE * 0.40
		small.position = home + Vector3(-0.8 + i * 1.05, 1.15, -0.7 + 0.35 * (i % 2))
		small.rotation.y = _facing(Vector3.ZERO, SIDE) + 0.5 - 0.5 * i
		small.lids = 1.0
		small.puff = 0.6
	_shot_from(home + SIDE.normalized() * 15.0 + Vector3(3.4, 5.6, 0), home + Vector3(-0.2, 1.7, 0.4), 36.0, 26.0)
	_glide(home + SIDE.normalized() * 12.6 + Vector3(2.8, 4.8, 0), home + Vector3(-0.2, 1.7, 0.4), 6.0, 35.0)
	_fill(home + SIDE.normalized() * 7.0 + Vector3(2.0, 4.6, 0), 2.6, 15.0, Color(1.0, 0.96, 0.86))
	await _wait(1.0)
	if _skip: return
	crow.talking = 2.0
	Sfx.play("caw", 0.4, 0.9)
	await _line(Story.CROW_LAST, Story.CROW.capitalize())
	if _skip: return
	await _wait(0.4)


## It has been up there ever since.
func _build_nest() -> void:
	_tree.make_room(NEST + Vector3(0, 2.6, -3.4), 7.0)
	for i in 4:
		_mesh("garden/nest_%d" % i, 0.075, SPOT + NEST, 0.0)


# --- hm ---------------------------------------------------------------------------------------------------------------------------------------------------

func _not_ripe_yet() -> void:
	_year("evening", 1.0)
	_tree.fruit = true
	var one := _tree.lowest()
	one.scale = Vector3.ONE * 1.45
	var place := one.global_position + Vector3(0, -2.2, 0) * 1.45
	_build_nest()
	# Somebody comes along with a basket. One can see right away who that is.
	var stands := Vector3(place.x + 3.6, 0, place.z - 2.4)
	var man := Man.new()
	add_child(man)
	_folk.append(man)
	_made.append(man)
	man.position = SPOT + Vector3(-26.0, 0, -34.0)
	man.look_at_point = place
	var basket := _mesh("soil/basket", 0.15, Vector3.ZERO)
	man.shape_hand(0, "fist")
	_move(func(_k: float) -> void:
		basket.position = man.palm_place(0) + Vector3(0, -4.3, 0)
		basket.rotation.y = man.rotation.y, 60.0)
	_shot_from(SPOT + SIDE.normalized() * 64.0 + Vector3(4, 9.0, 0), SPOT + Vector3(-3, 25.0, 0), 50.0, 200.0)
	_glide(SPOT + SIDE.normalized() * 59.0 + Vector3(3, 8.4, 0), SPOT + Vector3(-3, 24.0, 0), 6.0, 48.0)
	_goes(man, stands, 4.6, "boot")
	await _wait(4.7)
	if _skip: return
	# He reaches for the lowest one, and presses it a little with his thumb.
	var face := man.head.global_position
	man.rotation.y = _facing(stands, place)
	man.shape_hand(1, "hold")
	man.palm[1] = Vector3(-0.2, 0.9, 0.4)
	man.brows = 0.4
	_shot_from(place + Vector3(-8.0, -4.2, -12.4), place.lerp(face, 0.5) + Vector3(0, 0.6, 0), 40.0, 26.0)
	_glide(place + Vector3(-7.2, -3.8, -11.4), place.lerp(face, 0.5) + Vector3(0, 0.7, 0), 9.0, 38.0)
	_move(func(k: float) -> void:
		man.reach[1] = k
		man.hand_at[1] = place + Vector3(0.5, -0.5, 1.0), 1.1)
	await _wait(1.6)
	Sfx.play("squish", 0.3, 1.3)
	_move(func(k: float) -> void: one.rotation.z = 0.10 * sin(k * PI * 2.0) * (1.0 - k), 0.8, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	await _wait(0.9)
	if _skip: return
	man.brows = -0.6
	await _wait(0.8)
	man.talking = true
	_say(Story.MOM_NOT_YET)
	await _wait(1.6)
	man.talking = false
	man.brows = 0.4
	man.mouth = Mom.Mouth.SMILE
	await _read()
	hud.say("")
	if _skip: return
	_move(func(k: float) -> void: man.reach[1] = 1.0 - k, 0.8)
	await _wait(1.0)
	if _skip: return
	# There is a teaspoon in the bark. Mom has been looking for it for years.
	var sg := VoxelGrid.load_vox("res://assets/props/film/teaspoon.vox")
	var spoon := MeshInstance3D.new()
	spoon.mesh = VoxelMesher.whole_mesh(sg, 0.030, Vector3(-sg.nx * 0.5, -sg.ny * 0.5, -sg.nz * 0.5) * 0.030)
	spoon.material_override = VoxelBody.MATERIAL
	add_child(spoon)
	_made.append(spoon)
	var bark := SPOT + SIDE.normalized() * 2.7 + Vector3(0.9, 13.4, 0)
	spoon.position = bark
	spoon.rotation = Vector3(0.0, _facing(Vector3.ZERO, SIDE), 0.0)
	spoon.rotate_object_local(Vector3.BACK, 0.34)
	spoon.rotate_object_local(Vector3.RIGHT, -0.10)
	_shot_from(bark + SIDE.normalized() * 7.5 + Vector3(1.6, 0.6, -1.0), bark, 34.0, 14.0)
	_glide(bark + SIDE.normalized() * 6.4 + Vector3(1.2, 0.5, -0.8), bark, 4.0, 32.0)
	Sfx.play("shing", 0.25, 1.4)
	await _wait(2.6)
	if _skip: return
	# And from far away it looks exactly the way he has drawn it.
	var mom := _mother("old", SPOT + Vector3(20.0, 0, 5.0), 0.0)
	mom.turn_grey()
	man.position = SPOT + Vector3(9.4, 0, 6.6)
	man.rotation.y = _facing(man.position, mom.position)
	man.look_at_point = mom.position + Vector3(0, 19, 0)
	mom.rotation.y = _facing(mom.position, man.position) + 0.5
	mom.look_at_point = man.position + Vector3(0, 19, 0)
	mom.reach[0] = 1.0
	mom.shape_hand(0, "flat")
	mom.palm[0] = Vector3(0, 0, 1)
	_move(func(k: float) -> void: mom.hand_at[0] = mom.position + Vector3(-3.0 + 1.2 * sin(k * 40.0), 22.0, 2.4), 12.0, Tween.EASE_IN_OUT, Tween.TRANS_LINEAR)
	day.season("summer")
	day.sun_from(Vector3(-0.62, 0.55, 0.62))
	day.draw_the_sun(Vector3(-0.769, 0.264, -0.582))  # top left, like on paper
	for n in _tree.hanging:
		n.scale = Vector3.ONE * 1.9
	for n in garden.get_children():  # there are no neighbours in his picture
		if n is MeshInstance3D and (n as Node3D).position.x > 148.0:
			(n as Node3D).visible = false
	_shot_from(Vector3(134.0, 26.0, 178.0), Vector3(106.0, 30.0, 96.0), 50.0, 500.0)
	_glide(Vector3(137.0, 24.6, 186.0), Vector3(106.0, 31.5, 96.0), 8.0, 48.5)
	await _wait(5.6)


# --- and it all begins again ----------------------------------------------------------------------------------------------------------------------------------

func _in_the_kitchen() -> void:
	_tree.visible = false
	garden.visible = false
	Sfx.hand_over("music_years_1")
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.03, 0.03, 0.04)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(1.0, 0.88, 0.76)
	air.ambient_light_energy = 0.30
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	air.tonemap_white = 4.0
	air.glow_enabled = true
	air.glow_hdr_threshold = 1.2
	air.glow_intensity = 0.5
	eye.camera.environment = air
	garden._moon.visible = false
	# A wall, and somebody has framed the picture.
	_box(SET + Vector3(0, 16, 26.0), Vector3(90, 60, 1.0), Color8(238, 214, 168))
	_box(SET + Vector3(0, 6.6, 25.2), Vector3(90, 0.7, 0.8), Color8(250, 244, 230))
	_box(SET + Vector3(0, 0.0, 24.0), Vector3(90, 13.0, 3.4), Color8(120, 158, 150))
	_box(SET + Vector3(0, -7.0, 8.0), Vector3(90, 1.0, 60), Color8(170, 122, 82))
	var picture := _mesh("fine/child_drawing", 0.17, SET + Vector3(0.0, 17.2, 25.2), PI, null, false)
	for edge: Array in [[Vector3(0, 5.0, 0), Vector3(12.6, 0.9, 0.7)], [Vector3(0, -5.0, 0), Vector3(12.6, 0.9, 0.7)], [Vector3(-5.9, 0, 0), Vector3(0.9, 10.4, 0.7)], [Vector3(5.9, 0, 0), Vector3(0.9, 10.4, 0.7)]]:
		_box(picture.position + (edge[0] as Vector3), edge[1], Color8(122, 78, 50))
	var lamp := _fill(SET + Vector3(-9.0, 30.0, 12.0), 5.0, 46.0, Color(1.0, 0.82, 0.58))
	lamp.shadow_enabled = true
	# The fridge, seen from the inside.
	var fridge := _mesh("fine/fridge", 0.15, SET + Vector3(0, -6.5, -10.0), 0.0)
	fridge.name = "Fridge"
	var bulb := _fill(SET + Vector3(0.0, 16.8, -8.0), 2.2, 9.0, Color(0.86, 0.95, 1.0))
	_shot_from(picture.position + Vector3(0, 0, -13.0), picture.position, 40.0, 40.0)
	hud.fade(false, 0.6, Color(1.0, 0.99, 0.94))
	await _wait(1.8)
	if _skip: return
	var shelf := SET + Vector3(0.0, 12.0, -9.0)
	_glide(shelf + Vector3(0.2, 1.7, -4.2), SET + Vector3(0.0, 14.6, 25.0), 3.4, 52.0)
	await _wait(3.5)
	if _skip: return
	await _two_halves(shelf, bulb, lamp)


## He has never put away just one of them.
func _two_halves(shelf: Vector3, bulb: OmniLight3D, lamp: OmniLight3D) -> void:
	var man := Man.new()
	add_child(man)
	_folk.append(man)
	_made.append(man)
	man.position = SET + Vector3(9.0, -6.5, 8.0)
	man.look_at_point = shelf + Vector3(0, 1.0, 0)
	_goes(man, SET + Vector3(0.6, -6.5, 1.8), 1.3, "slipper")
	await _wait(1.3)
	man.rotation.y = PI
	var pair := Node3D.new()
	add_child(pair)
	_made.append(pair)
	var halves: Array[HeroModel] = []
	for i in 2:
		var h := HeroModel.new()
		h.is_the_other = i == 1
		pair.add_child(h)
		h.has_seed = i == 0
		h.wear("plain")
		h.close_up(0, false, 0.0, 0.0)
		h._sticker.visible = false  # this one has never been in a shop
		h._hat.visible = false
		h.position = Vector3(-0.72 + 1.44 * i, 0.62, 0)
		h.rotation = Vector3(0.12, PI + (0.16 if i == 0 else -0.16), 0)
		halves.append(h)
	var from := SET + Vector3(0.4, 10.0, -1.0)
	man.reach = [1.0, 1.0]
	man.shape_hand(0, "flat")
	man.shape_hand(1, "flat")
	man.palm = [Vector3(0, 1, 0), Vector3(0, 1, 0)]
	_move(func(k: float) -> void:
		pair.position = from.lerp(shelf + Vector3(0, 0.02, 0), k)
		man.hand_at[0] = pair.position + Vector3(1.0, -0.4, 0.9)
		man.hand_at[1] = pair.position + Vector3(-1.0, -0.4, 0.9), 1.3, Tween.EASE_IN_OUT, Tween.TRANS_SINE)
	await _wait(1.4)
	if _skip: return
	_move(func(k: float) -> void: man.reach = [1.0 - k, 1.0 - k] as Array[float], 0.6)
	await _wait(0.9)
	man.mouth = Mom.Mouth.SMILE
	await _wait(0.9)
	# And then he shuts the door.
	Sfx.music(false)
	Sfx.play("door", 0.8, 0.9)
	var door := _mesh("fine/fridge_door", 0.15, SET + Vector3(0, -6.4, -6.4), 0.0)
	var hinge := SET + Vector3(-4.3, 0, -6.4)
	_move(func(k: float) -> void:
		var turn := -1.75 * (1.0 - k)
		door.transform = Transform3D(Basis(Vector3.UP, turn), hinge + Basis(Vector3.UP, turn) * (Vector3(4.3, -6.4, 0)))
		bulb.light_energy = 2.2 * (1.0 - smoothstep(0.7, 1.0, k))
		lamp.light_energy = 5.0 * (1.0 - smoothstep(0.75, 1.0, k)), 0.9, Tween.EASE_IN, Tween.TRANS_QUAD)
	await _wait(0.92)
	Sfx.play("clunk", 0.7, 0.8)
	eye.camera.environment.ambient_light_energy = 0.0
	man.visible = false
	door.visible = false
	for n in _made:
		if is_instance_valid(n) and str(n.name).begins_with("Fridge"):
			(n as Node3D).visible = false  # its lamp is off now
	_box(shelf + Vector3(0, 0.45, 0.6), Vector3(10.0, 0.4, 9.0), Color8(150, 160, 176))
	_box(shelf + Vector3(0, 4.0, -3.6), Vector3(10.0, 9.0, 0.4), Color8(150, 160, 176))
	for side: float in [-1.0, 1.0]:
		_box(shelf + Vector3(side * 4.2, 4.0, 0.6), Vector3(0.4, 9.0, 9.0), Color8(150, 160, 176))
	var hum := AudioStreamPlayer.new()
	hum.stream = Sfx._looping("fridge_hum")
	hum.bus = "Effects"
	hum.volume_db = -14.0
	add_child(hum)
	_made.append(hum)
	hum.play()
	await _wait(1.6)
	if _skip: return
	# It is dark in there, and nobody is asleep.
	var glow := _fill(shelf + Vector3(0.0, 3.4, 2.4), 0.0, 8.0, Color(0.62, 0.76, 1.0))
	_shot_from(shelf + Vector3(0.0, 1.9, 4.4), shelf + Vector3(0, 1.25, 0), 34.0, 9.0)
	_glide(shelf + Vector3(0.0, 1.8, 3.9), shelf + Vector3(0, 1.25, 0), 9.0, 33.0)
	_move(func(k: float) -> void: glow.light_energy = 1.0 * k, 1.8)
	await _wait(1.8)
	for part: Array in [[0, 1, 1.0], [0, 2, 1.18], [1, 1, 0.86], [1, 2, 1.0]]:
		if _skip: return
		halves[part[0]].show_face(part[1], false)
		halves[part[0]].squash(-0.12)
		Sfx.play("pop", 0.7, part[2])
		await _wait(0.55)
	await _wait(0.5)
	for h in halves:
		h.show_face(2, true)
	Sfx.play("pop", 0.6, 1.3)
	await _wait(0.6)
	_move(func(k: float) -> void:
		halves[0].rotation.y = PI + 0.16 + 0.52 * k
		halves[1].rotation.y = PI - 0.16 - 0.52 * k, 0.5)
	await _wait(1.6)
	Sfx.play("heart", 0.8, 0.9)
	await _wait(1.2)
	await hud.fade(true, 0.9, Color.BLACK)


# --- everything on one receipt --------------------------------------------------------------------------------------------------------------------------------------

func _print_the_credits() -> void:
	Stats.add("watered", 7305.0)
	Save.write("progress", "finished", true)
	Save.write("progress", "chapter", 0)  # there is nothing left to continue
	Save.write("progress", "checkpoint", 0)
	found_sticker("tree")
	_count()
	stage = Stage.DONE
	hud.cinema(false)
	Playtest.write("finished", JSON.stringify(Stats.now))
	garden.visible = false
	Sfx.tune("music_end")
	credits = Credits.new()
	add_child(credits)
	credits.fill_all(Stats.now, Stats.journey())
	receipt = credits
	hud.fade(false, 0.1)


func _after_the_end() -> void:
	_to_menu()


func _lose() -> void:
	pass
