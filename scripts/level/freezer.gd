class_name Freezer
extends Node3D
## Shelf number six. Everything is ice in here, and whatever lies still turns into more of it.
##
## The seed freezes into a cube he can stand on. That is the only way up the wall in the middle.
## Behind it a long slide, somebody who has been waiting since last summer, and a thermostat.

signal froze  ## the seed is a cube now
signal turned_up  ## somebody hit the thermostat
signal rolling  ## here come the peas
signal he_froze
signal he_thawed

const FLOOR := 60.0
const WALL := -4.4  ## where the big block of ice begins...
const TOP := 67.2  ## ...how high it is...
const CREST := -1.0  ## ...and where it starts to go down again
const FOOT := 9.2  ## the end of the slide
const POPSICLE := Vector3(14.6, 60.0, -4.6)
const DIAL := Vector3(18.0, 65.8, 1.2)
const PEAS := Vector3(-3.0, 67.2, -4.9)
const CHILL := 1.5  ## seconds of lying still
const PEA_LAYER := 0b1000000  ## only the peas and the ball that kicks them. He must never be on it, or that ball kicks him.

const ICE := 1
const ICE2 := 2
const SNOW := 3
const DEEP := 4

var hero: Avocado
var pip: Seed
var cold := true
var popsicle: Node3D
var knob: Node3D
var plug: VoxelBody
var _level: Fridge
var _chill := 0.0
var _peas: Array[RigidBody3D] = []
var _pea_time := 0.0
var _kicker: AnimatableBody3D
var _stages: Array[MeshInstance3D] = []
var _snow: GPUParticles3D
var _breath := 0.0
var _drips: GPUParticles3D
var _glow: OmniLight3D
var _stick: MeshInstance3D
var joke: Array[Label3D] = []  ## the question and the answer on it
var polite := false  ## somebody is talking, so standing still is fine
var _still := 0.0
var _patience := 7.0  ## how long he can stand still
var _block: MeshInstance3D
var _wriggle := 0.0
var _shakes := 0


func build(level: Fridge) -> void:
	_level = level
	var pal := VoxelGrid.make_palette({ICE: Color8(140, 200, 236), ICE2: Color8(168, 218, 246), SNOW: Color8(240, 249, 255), DEEP: Color8(104, 170, 220), 251: Color8(140, 200, 236)})
	var front := _solid(_rough(pal, Vector3i(17, 36, 70), true), Vector3((WALL + CREST) * 0.5, FLOOR, 0))
	front.name = "Glacier"
	front.look = IceCube.LOOK.duplicate()
	front.look.set_shader_parameter("clear", 0.86)
	front.look.set_shader_parameter("blur", 0.4)
	front.look.set_shader_parameter("bend", 0.018)
	var length := Vector2(FOOT - CREST, TOP - FLOOR + 0.05).length()
	var slab := _solid(_rough(pal, Vector3i(roundi(length / 0.2), 3, 70), false), Vector3.ZERO)
	slab.name = "Slide"
	var way := Vector3(FOOT - CREST, FLOOR + 0.05 - TOP, 0).normalized()
	var up := Vector3(-way.y, way.x, 0)
	slab.transform = Transform3D(Basis(way, up, Vector3.BACK), Vector3((CREST + FOOT) * 0.5, (TOP + FLOOR + 0.05) * 0.5, 0) - up * 0.6)
	plug = _solid(_rough(pal, Vector3i(28, 4, 70), false), Vector3(15.2, Fridge.ROOF - 0.8, 0))
	plug.name = "Plug"
	plug.surface = ""
	_glow = OmniLight3D.new()  # from somewhere deep inside
	_glow.light_color = Color(0.36, 0.74, 1.0)
	_glow.light_energy = 3.0
	_glow.omni_range = 9.0
	_glow.position = Vector3(2.0, 61.4, 0)
	add_child(_glow)
	var heap := level.make("fridge/snow_heap", Vector3(15.6, FLOOR, 1.6), 0.15, VoxelBody.Anchor.FLOOR, "paper")
	heap.name = "Snow"
	heap.surface = "soft"
	_hang_icicles()
	_put_things_in_the_ice()
	_place_peas_bag()
	_place_dial()
	_place_popsicle()
	_make_snow()


func _solid(g: VoxelGrid, at: Vector3) -> VoxelBody:
	var b := VoxelBody.new()
	b.kind = "glass"
	b.toughness = 2.4
	b.surface = "ice"
	b.slick = true
	b.look = IceCube.LOOK
	b.setup(g, 0.2, VoxelBody.Anchor.ROOM)
	b.position = at
	return _level.add_body(b)


## Clear inside, frosted on top and around the edges.
func _rough(pal: PackedColorArray, size: Vector3i, block: bool) -> VoxelGrid:
	var g := VoxelGrid.create(size, pal)
	g.fill_box(Vector3i.ZERO, size, 251)
	for z in size.z:
		for x in size.x:
			var patch := sin(x * 0.23 + z * 0.11) + sin(z * 0.29 - x * 0.07)
			g.cells[g.index(x, size.y - 1, z)] = SNOW if patch > 1.1 or (z < 6 or z > size.z - 7) and patch > -0.4 else (ICE2 if patch > 0.1 else ICE)
	if block:
		for z in size.z:
			for y in size.y - 1:
				var crack := absf(sin(z * 0.17 + y * 0.31) + sin(y * 0.13 - z * 0.05)) < 0.035
				var c := SNOW if y > size.y - 4 - int(2.0 * sin(z * 0.6) + 1.5 * sin(z * 0.23)) or crack else (ICE2 if (z * 7 + y * 5) % 19 < 3 else (DEEP if y < 8 else ICE))
				g.cells[g.index(0, y, z)] = c
	return g


func _hang_icicles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var x := rng.randf_range(-12.0, 12.0)
		var low := x > WALL - 1.0 and x < 3.0
		var which: String = "icicle_short" if low else ["icicle_long", "icicle_mid", "icicle_mid", "icicle_short"][rng.randi() % 4]
		var b := _level.make("fridge/" + which, Vector3(x, Fridge.ROOF - 0.78, rng.randf_range(-6.4, 6.4)), rng.randf_range(0.09, 0.14), VoxelBody.Anchor.CEILING, "glass")
		b.look = IceCube.LOOK


## What the ice has swallowed over the years.
func _put_things_in_the_ice() -> void:
	for thing: Array in [["fridge/frozen_fish", Vector3(-3.0, 65.2, -3.6), 0.12, Vector3(0.3, 1.4, 0.5)], ["fridge/mammoth", Vector3(1.6, 62.0, -2.4), 0.13, Vector3(0, 0.6, 0.1)], ["fridge/tape_measure", Vector3(3.6, 61.6, 3.4), 0.09, Vector3(1.2, 0, 0.4)], ["fridge/frozen_fish", Vector3(4.6, 61.2, -5.0), 0.1, Vector3(0, 2.4, 0.2)], ["can_red", Vector3(0.6, 63.0, 4.6), 0.11, Vector3(0.9, 0.3, 0.2)], ["fridge/strawberry", Vector3(-3.2, 62.4, 5.4), 0.13, Vector3(0.5, 0, 0.4)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/%s.vox" % thing[0]), thing[2])
		mi.material_override = VoxelBody.MATERIAL
		mi.position = thing[1]
		mi.rotation = thing[3]
		add_child(mi)
	# And him. Ionut made this avocado in Blender, years before there was a game around it.
	var first: Node3D = preload("res://assets/hero/the_first_one.glb").instantiate()
	first.scale = Vector3.ONE * 0.74
	first.position = Vector3(-3.1, 63.3, 1.9)
	first.rotation = Vector3(0.06, -PI * 0.5 - 0.2, 0.10)
	add_child(first)
	var halo := OmniLight3D.new()
	halo.light_color = Color(0.8, 0.95, 1.0)
	halo.light_energy = 1.6
	halo.omni_range = 4.0
	halo.position = Vector3(-4.1, 64.6, 0.6)
	add_child(halo)
	var label := Label3D.new()
	label.text = tr(Story.FIRST_ONE)
	label.font = Ui.bold()
	label.font_size = 40
	label.pixel_size = 0.011
	label.outline_size = 0
	label.modulate = Color("3a3f52")
	label.position = Vector3(WALL - 0.05, 61.0, 1.9)
	label.rotation = Vector3(0, -PI * 0.5, 0.05)
	add_child(label)
	var tape := MeshInstance3D.new()
	var strip := BoxMesh.new()
	strip.size = Vector3(0.04, 0.62, 3.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(238, 224, 178)
	mat.roughness = 0.9
	strip.material = mat
	tape.mesh = strip
	tape.position = Vector3(WALL - 0.02, 61.0, 1.9)
	tape.rotation.x = -0.05
	add_child(tape)


func _place_peas_bag() -> void:
	var bag := _level.make("fridge/peas_bag", PEAS, 0.13, VoxelBody.Anchor.FLOOR, "paper", 0.5)
	bag.name = "PeasBag"


func _place_dial() -> void:
	var b := _level.make("fridge/dial", DIAL, 0.085, VoxelBody.Anchor.BACK, "metal", -PI * 0.5)
	b.name = "Dial"
	b.toughness = 9.0
	b.knocked.connect(func(_speed: float) -> void: turn_up())
	knob = Node3D.new()
	knob.position = Vector3(0, -0.17, 0.42)
	b.add_child(knob)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fridge/knob.vox"), 0.085)
	mi.material_override = VoxelBody.MATERIAL
	knob.add_child(mi)
	knob.rotation.z = -deg_to_rad(104.0)


func _place_popsicle() -> void:
	popsicle = Node3D.new()
	popsicle.position = POPSICLE
	popsicle.rotation.y = -1.05
	add_child(popsicle)
	for n: String in ["pop_frozen", "pop_melting", "pop_puddle"]:
		var g := VoxelGrid.load_vox("res://assets/props/fridge/%s.vox" % n)
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(g, 0.08, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * 0.08)
		mi.material_override = VoxelBody.MATERIAL
		mi.visible = _stages.is_empty()
		popsicle.add_child(mi)
		_stages.append(mi)
	_stick = MeshInstance3D.new()  # what is left of him, and the first time anybody can read it
	_stick.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fridge/pop_stick.vox"), 0.055)
	_stick.material_override = VoxelBody.MATERIAL
	_stick.position = Vector3(0.1, 1.65, -0.35)
	_stick.rotation = Vector3(-0.16, 0.0, 0.07)
	_stick.visible = false
	popsicle.add_child(_stick)
	for i in 2:  # you tilt your head to the left to read it: the question first, and the answer below it
		var words := Label3D.new()
		words.text = tr(Story.JOKE[i])
		words.font = Ui.bold()
		words.font_size = 26
		words.pixel_size = 0.0036
		words.outline_size = 0
		words.width = 760
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.modulate = Color("6b3f22")
		words.position = Vector3(-0.1 + i * 0.2, -0.05, 0.09)
		words.rotation.z = PI * 0.5
		words.visible = i == 0
		_stick.add_child(words)
		joke.append(words)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 3.3, 0.9)
	shape.shape = box
	shape.position.y = 1.65
	body.add_child(shape)
	popsicle.add_child(body)


## 0 frozen, 1 melting, 2 a puddle.
func show_popsicle(stage: int) -> void:
	for i in _stages.size():
		_stages[i].visible = i == stage
	_stick.visible = stage == 2
	if stage == 2 and popsicle.has_node("Body"):
		popsicle.get_node("Body").queue_free()


func _make_snow() -> void:
	_snow = _particles(70, 7.0, Vector3(14.5, 0.2, 6.6), Vector3(0, -1, 0), 0.7, Color(0.95, 0.98, 1.0), 0.055)
	_snow.position = Vector3(1.5, 69.8, 0)
	_drips = _particles(50, 0.9, Vector3(14.5, 0.1, 6.6), Vector3(0, -1, 0), 1.0, Color(0.6, 0.84, 1.0), 0.09)
	(_drips.process_material as ParticleProcessMaterial).gravity = Vector3(0, -26, 0)
	_drips.position = Vector3(1.5, 70.0, 0)
	_drips.emitting = false


func _particles(amount: int, life: float, around: Vector3, way: Vector3, speed: float, color: Color, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.visibility_aabb = AABB(-around - Vector3(1, 14, 1), around * 2.0 + Vector3(2, 15, 2))
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = around
	how.direction = way
	how.spread = 14.0
	how.initial_velocity_min = speed * 0.7
	how.initial_velocity_max = speed * 1.4
	how.gravity = Vector3.ZERO
	how.angular_velocity_min = -90.0
	how.angular_velocity_max = 90.0
	how.scale_min = 0.6
	how.scale_max = 1.5
	p.process_material = how
	var box := BoxMesh.new()
	box.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.5
	mat.emission_enabled = true
	mat.emission = color * 0.25
	box.material = mat
	p.draw_pass_1 = box
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


# --- what happens in there -----------------------------------------------------------

func is_inside(at: Vector3) -> bool:
	return at.y > FLOOR - 0.6 and at.y < Fridge.ROOF


func _physics_process(delta: float) -> void:
	if hero == null or pip == null:
		return
	pip.wants_home = not (cold and is_inside(pip.global_position))
	pip.physics_material_override.bounce = 0.42 if pip.wants_home else 0.08  # ice does not throw it back
	_freeze_the_seed(delta)
	if not is_inside(hero.global_position):
		return
	_breath -= delta
	if cold and _breath <= 0.0 and hero.visible:
		_breath = 1.7 if hero.velocity.length() < 4.0 else 0.9
		_puff()
	if not _peas.is_empty():
		_roll_peas(delta)
	_freeze_him(delta)


## Whatever lies still turns to ice. That goes for him, too.
func _freeze_him(delta: float) -> void:
	if _block:
		_block.global_position = hero.global_position + Vector3.UP * 0.95 + Vector3(sin(_wriggle * 70.0), 0, cos(_wriggle * 55.0)) * _wriggle * 0.25
		_wriggle = maxf(_wriggle - delta, 0.0)
		if Input.is_action_just_pressed("jump"):
			_shakes += 1
			_wriggle = 0.25
			Sfx.play_at("ice_break", hero.global_position, 0.35, 1.3 + _shakes * 0.1)
			Debris.puff(hero.global_position + Vector3.UP, Color8(236, 248, 255), 6, 0.07, 3.0)
			if _shakes >= 5 or not cold:
				_thaw_him()
		return
	var still := cold and not polite and hero.controllable and hero.is_on_floor() and hero.velocity.length() < 0.25 and not hero.charging and not Input.is_action_pressed("call")
	_still = _still + delta if still else 0.0
	hero.model.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.018 * clampf(_still - 2.5, 0.0, 1.0)
	if _still < _patience:
		return
	_still = 0.0
	_patience = 30.0
	_shakes = 0
	hero.controllable = false
	hero.model.position.x = 0.0
	hero.model.set_mood(HeroModel.Mood.WORRIED, 99.0)
	_block = MeshInstance3D.new()
	_block.mesh = IceCube.block(Vector3i(17, 21, 17), 3)
	_block.material_override = IceCube.LOOK
	add_child(_block)
	_block.global_position = hero.global_position + Vector3.UP * 0.95
	Sfx.play_at("freeze", hero.global_position, 1.0)
	Debris.puff(hero.global_position + Vector3.UP, Color8(236, 248, 255), 20, 0.08, 4.0)
	he_froze.emit()


func _thaw_him() -> void:
	_block.queue_free()
	_block = null
	Sfx.play_at("ice_break", hero.global_position, 1.0)
	Debris.puff(hero.global_position + Vector3.UP, Color8(196, 230, 250), 30, 0.12, 6.0)
	hero.controllable = true
	hero.model.set_mood(HeroModel.Mood.HAPPY)
	hero.model.squash(-0.3)
	he_thawed.emit()


## A little cloud in front of his mouth.
func _puff() -> void:
	var p := _particles(7, 1.1, Vector3.ONE * 0.05, hero.facing() + Vector3.UP * 0.25, 0.7, Color(0.94, 0.98, 1.0), 0.07)
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = 0.75
	p.visibility_aabb = AABB(Vector3.ONE * -3, Vector3.ONE * 6)
	p.global_position = hero.global_position + Vector3.UP * 1.12 + hero.facing() * 0.4
	get_tree().create_timer(1.6, false).timeout.connect(p.queue_free)


func _freeze_the_seed(delta: float) -> void:
	if not cold or not pip.is_loose() or not is_inside(pip.global_position):
		_chill = 0.0
		return
	var at := pip.global_position
	var low := at.y < FLOOR + 0.42 or at.y > TOP + 0.1 and at.y < TOP + 0.5 and at.x < CREST
	if not low or pip.since_thrown < 0.5:
		_chill = 0.0
		return
	pip.linear_velocity *= exp(-5.0 * delta)  # it sticks to the ice a bit
	if pip.linear_velocity.length() > 1.4:
		_chill = 0.0
		return
	if _chill == 0.0:
		Sfx.play_at("crinkle", at, 0.5, 1.7)
	_chill += delta
	if Engine.get_physics_frames() % 9 == 0:
		Debris.puff(at + Vector3(randf_range(-0.4, 0.4), -0.2, randf_range(-0.4, 0.4)), Color8(240, 250, 255), 2, 0.06, 1.2)
	if _chill > CHILL:
		_chill = 0.0
		freeze_seed()


func freeze_seed() -> void:
	var at := pip.global_position
	var ground := TOP if at.y > TOP - 0.5 else FLOOR
	var half := IceCube.SIZE * 0.5
	at.z = clampf(at.z, -7.0 + half, 7.0 - half)
	if ground == FLOOR and at.x < 0.0:
		at.x = clampf(at.x, -12.4 + half, WALL - half - 0.03)
	else:
		at.x = minf(at.x, 18.0 - half)
	at.y = ground + half + 0.02
	var cube := IceCube.new()
	cube.position = at
	_level.add_child(cube)
	pip.freeze_into(cube)
	froze.emit()


# --- peas ---------------------------------------------------------------------------------

## The bag bursts and everything in it comes after him.
func avalanche() -> void:
	var bag := _level.body("PeasBag")
	if bag == null or not _peas.is_empty():
		return
	bag.crumble()
	Sfx.play_at("rip", PEAS, 1.0, 0.8)
	Sfx.play_at("peas", PEAS, 1.0)
	rolling.emit()
	_kicker = AnimatableBody3D.new()  # the peas feel him, but they cannot stop him
	_kicker.collision_layer = PEA_LAYER
	_kicker.collision_mask = 0
	var ball := CollisionShape3D.new()
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.75
	_kicker.add_child(ball)
	add_child(_kicker)
	var mesh := VoxelMesher.whole_mesh(_pea(), 0.09)
	for i in 64:
		var p := RigidBody3D.new()
		p.mass = 0.2
		p.collision_layer = PEA_LAYER
		p.collision_mask = 0b11 | PEA_LAYER
		p.linear_damp = 0.05
		p.angular_damp = 0.1
		var mat := PhysicsMaterial.new()
		mat.friction = 0.25
		mat.bounce = 0.45
		p.physics_material_override = mat
		var size := randf_range(0.85, 1.15)
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		(shape.shape as SphereShape3D).radius = 0.3 * size
		p.add_child(shape)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = VoxelBody.MATERIAL
		mi.scale = Vector3.ONE * size
		p.add_child(mi)
		p.position = PEAS + Vector3(randf_range(-0.8, 1.2), randf_range(0.5, 3.4), randf_range(-1.2, 6.4))
		p.linear_velocity = Vector3(randf_range(5.0, 9.0), randf_range(0.0, 3.0), randf_range(-1.0, 4.0))
		add_child(p)
		_peas.append(p)
	_pea_time = 0.0


func _pea() -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i.ONE * 7, VoxelGrid.make_palette({1: Color8(124, 196, 78), 2: Color8(156, 218, 104), 3: Color8(232, 248, 240)}))
	for z in 7:
		for y in 7:
			for x in 7:
				if Vector3(x - 3, y - 3, z - 3).length() < 3.5:
					g.cells[g.index(x, y, z)] = 3 if (x * 5 + y * 3 + z * 7) % 13 == 0 else (2 if y > 4 else 1)
	return g


func _roll_peas(delta: float) -> void:
	_pea_time += delta
	_kicker.global_position = hero.global_position + Vector3.UP * 0.8
	if _pea_time > 14.0 and Engine.get_physics_frames() % 6 == 0:  # they do not stay forever
		var p: RigidBody3D = _peas.pop_back()
		Debris.puff(p.global_position, Color8(156, 218, 104), 4, 0.07, 2.0)
		p.queue_free()
		if _peas.is_empty():
			_kicker.queue_free()


# --- spring ---------------------------------------------------------------------------------

func turn_up() -> void:
	if cold:
		cold = false
		_chill = 0.0
		pip.wants_home = true
		if pip.ice:
			pip.break_free()
		turned_up.emit()


## 0 winter, 1 spring.
func melt(amount: float) -> void:
	_glow.light_color = Color(0.36, 0.74, 1.0).lerp(Color(1.0, 0.72, 0.4), amount)
	_glow.light_energy = lerpf(3.0, 1.6, amount)
	_snow.emitting = amount < 0.1
	_drips.emitting = amount > 0.05 and amount < 1.0
	for n in ["Glacier", "Slide", "Plug"]:
		var b := _level.body(n)
		if b and n == "Plug":
			b.hidden = amount


## The way up is free, and the floor is only wet.
func finish_thaw() -> void:
	cold = false
	melt(1.0)
	if is_instance_valid(plug):
		plug.queue_free()
	_drips.emitting = false
	show_popsicle(2)
	joke[1].visible = true
	knob.rotation.z = deg_to_rad(104.0)
	var ground := _level.shelf_board(6)
	if ground:
		ground.surface = ""  # just wet
