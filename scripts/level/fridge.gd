@tool
class_name Fridge
extends Level
## The inside of the fridge: eight shelves on top of each other, each with a hole in it that
## leads to the next one. The food lives in scenes/fridge.tscn, move it around as you like.
##
## Number 6 is the freezer (see freezer.gd), on number 7 the way leads through the door
## (see door_rack.gd).

const V := 0.2  ## size of one voxel of the fridge itself
const NX := 180  # 36 wide, 85 high, 14 deep
const NY := 425
const NZ := 70
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const THICK := 0.8  ## of a shelf
const SHELVES := 8
## How high up every shelf is.
const FLOORS: Array[float] = [0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 75.0]
const ROOF := 71.0  ## of the freezer. Between that and the top shelf it is dark and dusty.
## The glass boards of every shelf, from x to x. Whatever is not listed is a hole.
const BOARDS := [
	[[-18.0, 18.0]],
	[[-18.0, -12.4], [-5.2, -0.4], [6.0, 12.4]],
	[[-12.4, 18.0]],
	[[-18.0, -6.4], [8.4, 12.4]],
	[[-12.4, 18.0]],
	[[-6.4, -3.2], [7.6, 12.4]],
	[[-12.4, -10.6], [-10.6, 18.0]],
	[[-18.0, -6.4], [7.6, 12.4]]]
## Every shelf has its own colour of light.
const MOODS: Array[Color] = [Color(0.42, 1.0, 0.52), Color(0.50, 0.84, 1.0), Color(1.0, 0.60, 0.28), Color(1.0, 0.44, 0.76), Color(1.0, 0.72, 0.26), Color(1.0, 0.36, 0.30), Color(0.52, 0.82, 1.0), Color(0.66, 0.56, 1.0)]
const AMBIENT := 0.86
const SPRING := Color(1.0, 0.62, 0.28)  ## the freezer after somebody touched the thermostat
const LAMP := 2.6  ## energy of the lamps on every shelf

const PLASTIC := 1
const PANEL := 2
const PANEL2 := 3
const GROOVE := 4
const VENT := 5
const NUMBER := 6
const FROST := 7
const FROST2 := 8
const RIME := 9
const DARK := 10
const DARK2 := 11
const PIPE := 12
const DRAWER := 13
const RIB := 14
const DROP := 15
const SEAL := 16
const SKIN := 17  ## the upper side of the glass, this is what breaks
const STEEL := 18
const STEEL2 := 19
const LED := 240
const GLASS := 248
const TRIM := 249
const BACKING := 250
const ICE := 251
const COLORS := {
	PLASTIC: Color8(188, 200, 210), PANEL: Color8(164, 178, 190), PANEL2: Color8(154, 169, 182), GROOVE: Color8(104, 120, 136), VENT: Color8(46, 56, 70), NUMBER: Color8(208, 220, 230),
	FROST: Color8(244, 250, 254), FROST2: Color8(222, 238, 250), RIME: Color8(190, 218, 240), DARK: Color8(58, 60, 72), DARK2: Color8(48, 50, 62), PIPE: Color8(150, 96, 66),
	DRAWER: Color8(150, 190, 190), RIB: Color8(128, 170, 172), DROP: Color8(206, 234, 236), SEAL: Color8(70, 76, 88), SKIN: Color8(150, 196, 206),
	STEEL: Color8(172, 182, 194), STEEL2: Color8(120, 130, 144), GLASS: Color8(110, 168, 182), TRIM: Color8(232, 238, 244), BACKING: Color8(120, 140, 158), ICE: Color8(150, 204, 236)}
const DIGITS := ["010110010010111", "110001010100111", "110001010001110", "101101111001001", "111100110001110", "011100111101111", "111001010010010", "111101111101111"]

const SHELF_LOOK := preload("res://shaders/shelf_material.tres")

signal went_dark  ## somebody found the light switch

var _eyes: Node3D  ## who is looking when the light is off
var _out := false
var _glows: Array[StandardMaterial3D] = []
var _glow_colors: Array[Color] = []
var _mirrors: Array[ReflectionProbe] = []
var door: Node3D  ## turns around its left edge
var tin: BiscuitTin
var freezer: Freezer
var rack: DoorRack
var hero: Avocado:
	set(value):
		hero = value
		tin.hero = value
		freezer.hero = value
		freezer.pip = value.seed_body
		rack.hero = value
var eggs: Array[Dictionary] = []
var _lamps: Array[Array] = []  ## three for every shelf
var _outside: Node3D
var _sun: DirectionalLight3D
var _bounce: OmniLight3D
var _key: OmniLight3D
var _world: Environment
var _day := 0.0
var _dark := 0.0
var _warm := 0.0  ## the freezer after somebody touched the thermostat
var _cat_tail: MeshInstance3D


func _build() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
	door = Node3D.new()
	door.position = Vector3(-WIDTH * 0.5, 0, DEPTH * 0.5)
	door.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(door)
	# The big parts are worked out side by side on all processor cores.
	var made := []
	made.resize(7)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid
		match i:
			0: g = _wall(pal, NX, false)
			1: g = _side_wall(pal, false)
			2: g = _side_wall(pal, true)
			3: g = _wall(pal, NX, true)
			4: g = _drawer_floor(pal)
			5: g = _metal(pal, 152)
			6: g = _roof(pal)
		made[i] = [g, VoxelMesher.picture(g, [4, 0, 1, 5, 2, 3, 2][i])], 7, -1, true)
	await _load_models()
	await Loading.wait_for_group(work)
	await Loading.breath(0.20)
	var smooth := {"rough": 0.24, "shine": 0.55, "edge": 0.06, "bevel": 0.14}
	_hard(await _add_wall(made[0], Vector3(0, 0, -DEPTH * 0.5 - V), 4, smooth, V))
	_hard(await _add_wall(made[1], Vector3(-WIDTH * 0.5 - V, 0, 0), 0, smooth, V))
	_hard(await _add_wall(made[2], Vector3(WIDTH * 0.5 + V, 0, 0), 1, smooth, V))
	var leaf := _hard(await _add_wall(made[3], Vector3(WIDTH * 0.5, 0, V), 5, smooth, V, door))
	leaf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hard(await _add_wall(made[4], Vector3(0, -2 * V, 0), 2, {"rough": 0.22, "shine": 0.55}, V))
	_hard(await _add_wall(made[5], Vector3(2.8, FLOORS[6] - THICK - 2 * V, 0), 3, {"rough": 0.34, "shine": 0.7}, V))
	_flat_box(Vector3(2.8, FLOORS[6] - THICK - 0.05, 0), Vector3(30.4, 0.1, DEPTH), Color8(196, 224, 242), false)
	_hard(await _add_wall(made[6], Vector3(-2.8, ROOF - 2 * V, 0), 2, {"rough": 0.8, "shine": 0.3}, V))
	_add_blocker(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 4, 2, DEPTH + 4))
	_flat_box(Vector3(0, HEIGHT + 0.05, 0), Vector3(WIDTH, 0.1, DEPTH), COLORS[PANEL], false)
	for shelf in range(1, SHELVES):
		var own := pal.duplicate()
		var led := MOODS[shelf].srgb_to_linear()
		led.a = 1.0
		own[LED] = led
		for range_x: Array in BOARDS[shelf]:
			_add_board(own, shelf, float(range_x[0]), float(range_x[1]))
		await Loading.breath()
	# Two plastic dividers in the vegetable drawer, and the cheese drawer on the third shelf.
	_part(_slab(pal, Vector3i(4, 6, NZ)), Vector3(-5.0, 0, 0), 1 << 3)
	_part(_slab(pal, Vector3i(4, 14, NZ)), Vector3(1.4, 0, 0), 1 << 3)
	# 6 high: out of reach with the seed, even with a dash. There is nothing around to climb on.
	_part(_slab(pal, Vector3i(36, 30, NZ)), Vector3(6.4, FLOORS[2], 0), 1 << 3)
	_fittings()
	tin = BiscuitTin.new()
	add_child(tin)
	tin.build(self)
	await Loading.breath()
	freezer = Freezer.new()
	add_child(freezer)
	freezer.build(self)
	await Loading.breath()
	rack = DoorRack.new()
	rack.position = -door.position
	door.add_child(rack)
	rack.build(self)
	await Loading.breath(0.28)
	await build_props()
	_lights()
	_add_switch()
	for b in bodies:
		if b.surface == "egg":
			b.stepped_on.connect(_crack.bind(b))
			eggs.append({"body": b, "at": b.transform, "grid": b.grid.duplicate_grid()})
	await finish_building()


# --- building ---------------------------------------------------------------------

## Reads all the food at the same time, that saves a second of loading.
func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	await VoxelGrid.load_many(names.keys())


## Plastic, glass and ice: a toothpick just bounces off.
func _hard(b: VoxelBody) -> VoxelBody:
	b.slick = true
	return b


func _part(g: VoxelGrid, at: Vector3, skip: int, look: ShaderMaterial = SHELF_LOOK) -> VoxelBody:
	var b := VoxelBody.new()
	b.kind = "stone"
	b.toughness = 1.4
	b.skip_faces = skip
	b.look = look
	b.setup(g, V, VoxelBody.Anchor.ROOM)
	b.position = at
	return _hard(add_body(b))


func _add_board(pal: PackedColorArray, shelf: int, from: float, to: float) -> void:
	var n := roundi((to - from) / V)
	var seam := -10.6 if shelf == 6 else INF  # left of it the freezer is only cold, not slippery
	var b := _part(_board(pal, n, shelf, from <= -WIDTH * 0.5 or from == seam, to >= WIDTH * 0.5 or to == seam, to == seam), Vector3((from + to) * 0.5, FLOORS[shelf] - THICK, 0), 0)
	b.name = "Shelf%d" % shelf if to != seam else "Doorstep"
	if shelf == 6 and to != seam:
		b.surface = "ice"
		b.kind = "glass"


## What shelf a row of the wall belongs to, and how many voxels above that shelf it is.
func _row(y: int) -> Vector2i:
	for shelf in range(SHELVES - 1, -1, -1):
		var foot := roundi(FLOORS[shelf] / V)
		if y >= foot:
			return Vector2i(shelf, y - foot)
	return Vector2i.ZERO


## Moulded plastic: one sunken panel after the other, with round corners.
func _panel(along: int, wide: int, up: int, high: int) -> int:
	var a := mini(along, wide - 1 - along)
	var b := mini(up - 4, high - 7 - up)
	if a < 3 or b < 0:
		return PLASTIC
	a -= 3
	if a + b < 3:
		return PLASTIC
	if a == 0 or b == 0 or a + b == 3:
		return GROOVE
	return PANEL if (along * 7 + up * 3) % 23 > 1 else PANEL2


func _frost_at(along: int, up: int, high: int) -> int:
	var thick := sin(along * 0.19) * 3.0 + sin(along * 0.47 + 1.0) * 2.0 + sin(along * 0.07) * 4.0
	var loose := float((along * 73 + up * 151 + along * up * 7) % 61) / 61.0
	if up < 9.0 + thick + loose * 7.0 or up > high - 7.0 - thick * 0.8 - loose * 6.0:
		return FROST if loose > 0.2 else FROST2
	var patch := sin(along * 0.23 + up * 0.11) + sin(up * 0.31 - along * 0.05) + loose * 0.9
	return FROST2 if patch > 0.9 else RIME


## The back wall, or the inside of the door.
func _wall(pal: PackedColorArray, wide: int, is_door: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(wide, NY, 2), pal)
	var front := 0 if is_door else 1
	g.fill_box(Vector3i(0, 0, 1 - front), Vector3i(wide, NY, 2 - front), BACKING)
	var roof := roundi((ROOF - FLOORS[6]) / V)
	for y in NY:
		var row := _row(y)
		var foot := roundi(FLOORS[row.x] / V)
		var top := NY if row.x == SHELVES - 1 else roundi(FLOORS[row.x + 1] / V)
		var high := top - foot
		var up := row.y
		var i := g.index(0, y, front)
		for x in wide:
			var c := PLASTIC
			if row.x == 6 and up >= roof:
				c = PIPE if (y / 3) % 4 == 1 and not is_door else (DARK if (x / 9 + y / 9) % 2 == 0 else DARK2)
			elif row.x == 6:
				c = _frost_at(x, up, roof)
			elif is_door:
				if x < 4 or x > wide - 5 or y < 4 or y > NY - 5:
					c = SEAL
				else:
					c = _panel(x - 4, wide - 8, up, high)
			else:
				c = _panel(x % 60, 60, up, high)
				var digit := x - (32 if row.x % 2 else wide - 50)
				if digit >= 0 and digit < 18 and up >= 12 and up < 42 and DIGITS[row.x][digit / 6 + (4 - (up - 12) / 6) * 3] == "1":
					c = NUMBER
				elif absi(x - wide / 2) < 14 and up > high - 17 and up < high - 9 and up % 2 == 0:
					c = VENT
			g.cells[i] = c
			i += 1
	return g


func _side_wall(pal: PackedColorArray, right: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(2, NY, NZ), pal)
	var front := 0 if right else 1
	var roof := roundi((ROOF - FLOORS[6]) / V)
	for y in NY:
		var row := _row(y)
		var foot := roundi(FLOORS[row.x] / V)
		var top := NY if row.x == SHELVES - 1 else roundi(FLOORS[row.x + 1] / V)
		for z in NZ:
			var c := _panel(z, NZ, row.y, top - foot)
			if row.x == 6:
				c = _frost_at(z + (90 if right else 0), row.y, roof) if row.y < roof else (DARK if (z / 9 + y / 9) % 2 == 0 else DARK2)
			var i := g.index(0, y, z)
			g.cells[i + front] = c
			g.cells[i + 1 - front] = BACKING
	return g


## The bottom of the vegetable drawer: ribbed, and always a bit wet.
func _drawer_floor(pal: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), BACKING)
	for z in NZ:
		var i := g.index(0, 1, z)
		for x in NX:
			var c := RIB if z % 7 == 3 or x < 2 or x > NX - 3 else DRAWER
			if (x * 37 + z * 91 + (x * z) % 13) % 97 == 0:
				c = DROP
			g.cells[i] = c
			i += 1
	return g


## The underside of the freezer. Cold metal with fins.
func _metal(pal: PackedColorArray, wide: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(wide, 2, NZ), pal)
	g.fill_box(Vector3i(0, 1, 0), Vector3i(wide, 2, NZ), BACKING)
	for z in NZ:
		var i := g.index(0, 0, z)
		for x in wide:
			g.cells[i] = STEEL2 if x % 6 < 2 else (FROST2 if sin(x * 0.21) + sin(z * 0.33 + x * 0.05) > 1.25 else STEEL)
			i += 1
	return g


func _roof(pal: PackedColorArray) -> VoxelGrid:
	var wide := roundi(30.4 / V)
	var g := VoxelGrid.create(Vector3i(wide, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(wide, 1, NZ), BACKING)
	for z in NZ:
		var i := g.index(0, 1, z)
		for x in wide:
			g.cells[i] = STEEL2 if x % 20 == 0 or z % 23 == 0 else (DARK if (x * 13 + z * 7) % 11 > 3 else DARK2)
			i += 1
	return g


## Glass with frost on it and a strip of light along the open edges. The upper side breaks, the
## rest does not.
func _board(pal: PackedColorArray, n: int, shelf: int, wall_left: bool, wall_right: bool, snowy := false) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(n, 4, NZ), pal)
	var cold := shelf == 6
	g.fill_box(Vector3i.ZERO, Vector3i(n, 3, NZ), ICE if cold else GLASS)
	var frost := 1.72 - shelf * 0.12
	for z in NZ:
		var i := g.index(0, 3, z)
		for x in n:
			var patch := sin(x * 0.23 + shelf * 2.0) + sin(z * 0.31 - x * 0.12 + shelf)
			var c := SKIN
			if snowy:
				c = FROST if (x * 7 + z * 13) % 11 > 1 else FROST2
			elif cold:
				c = FROST2 if patch > 0.75 else (RIME if patch > 0.1 else ICE)
			else:
				patch += (0.9 if z < 7 or z > NZ - 8 else 0.0) + float((x * 73 + z * 151 + x * z * 7) % 61) / 61.0 * 0.5
				if patch > frost + 0.3:
					c = FROST2 if patch > frost + 0.6 else RIME
			g.cells[i] = c
			i += 1
	g.fill_box(Vector3i(0, 0, NZ - 2), Vector3i(n, 4, NZ), TRIM)
	g.fill_box(Vector3i(0, 0, 0), Vector3i(n, 4, 2), TRIM)
	for side in 2:
		if [wall_left, wall_right][side]:
			continue
		var x := 0 if side == 0 else n - 2
		g.fill_box(Vector3i(x, 0, 0), Vector3i(x + 2, 4, NZ), TRIM)
		x = 0 if side == 0 else n - 1
		g.fill_box(Vector3i(x, 2, 1), Vector3i(x + 1, 3, NZ - 1), LED)
	return g


## A small button next to the door. Yes, the light goes off.
func _add_switch() -> void:
	var b := make("fridge/switch", Vector3(-1.6, FLOORS[2] + 3.7, DEPTH * 0.5), 0.085, VoxelBody.Anchor.BACK, "metal", PI)
	b.name = "Switch"
	b.toughness = 9.0
	b.knocked.connect(func(_speed: float) -> void: lights_out())
	_eyes = Node3D.new()
	_eyes.visible = false
	add_child(_eyes)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(1.0, 0.98, 0.86) * 1.5
	for pair: Array in [[4.6, 28.0, -4.0, 0.5], [7.0, 29.4, -4.6, 0.4], [8.6, 27.6, 4.2, 0.4], [-1.2, 21.3, 4.6, 0.25], [14.2, 23.6, 0.8, 0.5], [16.4, 21.8, 4.4, 0.4], [11.4, 22.0, -4.7, 0.35], [14.6, 21.6, -2.2, 0.5],
			[2.4, 30.4, 0.4, 0.5], [-0.8, 22.2, -6.2, 0.3], [0.8, 21.0, -6.2, 0.22], [4.4, 24.4, -6.6, 0.4], [-4.6, 24.0, 1.4, 0.4], [-4.6, 27.2, -3.0, 0.4], [10.6, 20.8, 5.8, 0.22], [12.6, 28.0, 5.0, 0.3], [5.4, 21.4, 6.4, 0.3], [-3.2, 20.9, -5.4, 0.25]]:
		var both := Node3D.new()
		both.position = Vector3(pair[0], pair[1], pair[2])
		both.set_meta("blink", randf_range(0.6, 3.0))
		for side: float in [-0.5, 0.5]:
			_bar(Vector3(0, -0.5, side) * float(pair[3]), Vector3(0, 0.5, side) * float(pair[3]), 0.3 * float(pair[3]), white, both)
		_eyes.add_child(both)


## Now you can see who is alive in here.
func lights_out() -> void:
	if _out:
		return
	_out = true
	Sfx.play("clunk", 0.8, 1.3)
	Stats.add("dark")
	went_dark.emit()
	_set_power(0.0)
	await get_tree().create_timer(0.7, false).timeout
	_eyes.visible = true
	await get_tree().create_timer(4.2, false).timeout
	_eyes.visible = false
	await get_tree().create_timer(0.35, false).timeout
	Sfx.play("clunk", 0.8, 1.5)
	_set_power(1.0)
	_out = false


func _set_power(on: float) -> void:
	for three in _lamps:
		for lamp: OmniLight3D in three:
			lamp.light_energy = LAMP * on
	for mirror in _mirrors:
		mirror.intensity = on
	_key.light_energy = lerpf(0.10, 2.0, on)
	_world.background_energy_multiplier = lerpf(0.02, AMBIENT, on)  # that is what the ambient light of a sky listens to
	for i in _glows.size():
		_glows[i].albedo_color = _glow_colors[i] * maxf(on, 0.02)
	SHELF_LOOK.set_shader_parameter("glow_energy", 1.5 * on)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _eyes == null or not _eyes.visible:
		return
	for both: Node3D in _eyes.get_children():
		var left: float = both.get_meta("blink") - delta
		both.set_meta("blink", left if left > -0.12 else randf_range(0.8, 3.2))
		both.visible = left > 0.0
		if hero:
			both.rotation.y = atan2(hero.global_position.x - both.position.x, hero.global_position.z - both.position.z) - PI * 0.5


func _slab(pal: PackedColorArray, size: Vector3i) -> VoxelGrid:
	var g := VoxelGrid.create(size, pal)
	g.fill_box(Vector3i.ZERO, size, GLASS)
	g.fill_box(Vector3i(0, size.y - 1, 0), size, SKIN)
	g.fill_box(Vector3i(0, size.y - 1, 0), Vector3i(1, size.y, size.z), TRIM)
	g.fill_box(Vector3i(size.x - 1, size.y - 1, 0), size, TRIM)
	return g


## Rails, rods and bars of light. Only to look at, nobody can stand on them.
func _fittings() -> void:
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color8(196, 206, 216)
	chrome.metallic = 0.85
	chrome.roughness = 0.28
	var white := StandardMaterial3D.new()
	white.albedo_color = COLORS[PLASTIC]
	white.roughness = 0.35
	# Under the eggs.
	for z: float in [-2.6, -0.6, 0.6, 2.6]:
		_bar(Vector3(-12.4, 9.2, z), Vector3(-5.2, 9.2, z), 0.18, chrome)
	# The butter lies on a wire rack that hangs between the shelves.
	for z: float in [-3.4, -2.05, -0.7, 0.65, 2.0, 3.35]:
		_bar(Vector3(-6.3, 27.2, z), Vector3(8.3, 27.2, z), 0.18, chrome)
	for x: float in [-6.3, 8.3]:
		_bar(Vector3(x, 27.2, -3.4), Vector3(x, 27.2, 3.35), 0.18, chrome)
		for z: float in [-3.4, 3.35]:
			_bar(Vector3(x, 27.2, z), Vector3(x, 30.1, z), 0.18, chrome)
			_bar(Vector3(x, 30.1, z), Vector3(x + 0.7 * signf(x), 30.1, z), 0.18, chrome)
	# What the salami hangs on.
	for z: float in [-4.6, -1.6, 4.2]:
		_bar(Vector3(-3.2, 58.4, z), Vector3(7.6, 58.4, z), 0.2, chrome)
	for shelf in range(1, SHELVES):
		var y := FLOORS[shelf] - THICK - 0.3
		_bar(Vector3(-18, y, -6.7), Vector3(18, y, -6.7), 0.6, white)
		_bar(Vector3(-17.7, y, -7), Vector3(-17.7, y, 7), 0.6, white)
		_bar(Vector3(17.7, y, -7), Vector3(17.7, y, 7), 0.6, white)
	for shelf in SHELVES:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = MOODS[shelf].lerp(Color.WHITE, 0.25) * 1.9
		_glows.append(glow)
		_glow_colors.append(glow.albedo_color)
		var roofs: Array = [[-18.0, 18.0]] if shelf == SHELVES - 1 else (BOARDS[shelf + 1] if shelf != 6 else [[-18.0, 12.4]])
		var y := ceiling_of(shelf) - 0.06
		for range_x: Array in roofs:
			for z: float in [-5.4, 5.4]:
				_bar(Vector3(float(range_x[0]) + 0.6, y, z), Vector3(float(range_x[1]) - 0.6, y, z), 0.24, glow)


func _bar(from: Vector3, to: Vector3, thick: float, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = (to - from).abs().max(Vector3.ONE * thick)
	box.material = material
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = (from + to) * 0.5
	parent.add_child(mi)
	return mi


# --- light ------------------------------------------------------------------------

func _lights() -> void:
	_world = (get_node("Light/World") as WorldEnvironment).environment.duplicate()
	(get_node("Light/World") as WorldEnvironment).environment = _world
	_sun = get_node("Light/Sun")
	for shelf in SHELVES:
		var three: Array[OmniLight3D] = []
		for x: float in [-12.0, 0.0, 12.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = MOODS[shelf]
			lamp.light_energy = LAMP
			lamp.light_specular = 0.25
			lamp.omni_range = 12.0
			lamp.omni_attenuation = 1.1
			lamp.light_volumetric_fog_energy = 0.5
			lamp.position = Vector3(x, minf(FLOORS[shelf] + 8.0, ceiling_of(shelf) - 1.2), 0.0)
			add_child(lamp)
			three.append(lamp)
		_lamps.append(three)
		_add_mirror(shelf)
	_key = OmniLight3D.new()  # follows the avocado from shelf to shelf, the only one with a shadow
	_key.light_color = Color(0.9, 0.95, 1.0)
	_key.light_energy = 2.0
	_key.omni_range = 20.0
	_key.omni_attenuation = 0.9
	_key.shadow_enabled = true
	_key.shadow_bias = 0.06
	_key.position = Vector3(0, 8.0, 3.0)
	add_child(_key)
	_bounce = OmniLight3D.new()
	_bounce.light_color = Color(1.0, 0.86, 0.62)
	_bounce.light_energy = 0.0
	_bounce.light_specular = 0.0
	_bounce.omni_range = 46.0
	_bounce.position = Vector3(6, 45, 16)
	add_child(_bounce)
	_build_outside()
	_outside.visible = false
	add_child(_outside)
	daylight(0.0)
	SHELF_LOOK.set_shader_parameter("glow_energy", 1.5)


## Every shelf is mirrored in its own glass.
func _add_mirror(shelf: int) -> void:
	var low := FLOORS[shelf] - 0.4
	var high := ceiling_of(shelf) + 0.4
	var probe := ReflectionProbe.new()
	probe.size = Vector3(WIDTH, high - low, DEPTH)
	probe.position = Vector3(0, (low + high) * 0.5, 0)
	probe.origin_offset = Vector3(0, -(high - low) * 0.5 + 3.4, 0)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.max_distance = 60.0
	probe.blend_distance = 0.4
	add_child(probe)
	_mirrors.append(probe)


## What he sees when the door opens: a kitchen, far too bright to look at. And someone in it.
func _build_outside() -> void:
	_outside = Node3D.new()
	_outside.position = Vector3(0, FLOORS[7] - 50.0, 60)
	for part: Array in [  # middle, size, colour, brightness
			[Vector3(0, 40, 26), Vector3(240, 200, 1), Color("f7e6c2"), 1.0],
			[Vector3(0, -22, 0), Vector3(240, 2, 60), Color("e9d3ab"), 0.95],
			[Vector3(14, 52, 24), Vector3(44, 34, 1), Color("fffdf2"), 1.5],
			[Vector3(14, 52, 23), Vector3(1.6, 34, 1), Color("ecd6ae"), 1.0], [Vector3(14, 52, 23), Vector3(44, 1.6, 1), Color("ecd6ae"), 1.0],
			[Vector3(-46, 0, 18), Vector3(46, 40, 12), Color("cfd9bd"), 0.95], [Vector3(-46, 21, 17), Vector3(48, 3, 14), Color("b9ae9c"), 0.95],
			[Vector3(-44, 58, 20), Vector3(40, 26, 8), Color("dfe3cd"), 0.95],
			[Vector3(28, 6, 6), Vector3(46, 3, 22), Color("d8b98a"), 0.95], [Vector3(9, -8, 6), Vector3(3, 26, 3), Color("c9a878"), 0.9], [Vector3(47, -8, 6), Vector3(3, 26, 3), Color("c9a878"), 0.9],
			# The cat. Nobody has noticed it yet.
			[Vector3(25, 37.8, 21), Vector3(8.4, 5.6, 5), Color("5f5866"), 0.8], [Vector3(25, 42.0, 21), Vector3(6.4, 5, 5), Color("5f5866"), 0.8], [Vector3(25, 46.6, 20), Vector3(7.4, 5, 5), Color("5f5866"), 0.8],
			[Vector3(27.4, 50.4, 20), Vector3(2.6, 3.0, 1.4), Color("5f5866"), 0.8, true], [Vector3(22.6, 50.4, 20), Vector3(2.6, 3.0, 1.4), Color("5f5866"), 0.8, true]]:
		var mi := MeshInstance3D.new()
		var mesh: PrimitiveMesh = BoxMesh.new()
		if part.size() > 4:
			mesh = PrismMesh.new()
		mesh.set("size", part[1])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = (part[2] as Color) * float(part[3])
		mesh.material = mat
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = part[0]
		_outside.add_child(mi)
	_cat_tail = MeshInstance3D.new()
	var tail := BoxMesh.new()
	tail.size = Vector3(1.4, 9, 1.4)
	tail.material = ((_outside.get_child(11) as MeshInstance3D).mesh as BoxMesh).material
	_cat_tail.mesh = tail
	_cat_tail.position = Vector3(20.2, 35.0, 20)
	_outside.add_child(_cat_tail)


## 0 = the door is closed, 1 = the kitchen shines in.
func daylight(amount: float) -> void:
	_day = amount
	_sun.light_energy = 2.6 * amount
	_sun.visible = amount > 0.01
	_bounce.light_energy = 1.5 * amount
	_world.background_energy_multiplier = AMBIENT
	_world.ambient_light_energy = 0.8
	_world.ambient_light_color = Color(1.0, 0.93, 0.84)
	_world.ambient_light_sky_contribution = 1.0 - 0.7 * amount
	_outside.visible = amount > 0.01


## Turns the lamps down for the moment before he opens his eyes.
func darkness(amount: float) -> void:
	_dark = amount
	_world.background_energy_multiplier = lerpf(AMBIENT, AMBIENT * 0.22, amount)
	_key.light_energy = lerpf(2.0, 0.3, amount)
	for three in _lamps:
		for lamp: OmniLight3D in three:
			lamp.light_energy = lerpf(LAMP, 0.05, amount)


## 0 = closed, 1 = wide open.
func open_door(amount: float) -> void:
	door.rotation.y = -1.95 * amount
	daylight(clampf(amount * 1.6, 0.0, 1.0))


func follow(at: Vector3, delta: float) -> void:
	if _outside.visible:
		_cat_tail.rotation.z = 0.25 + sin(Time.get_ticks_msec() * 0.0016) * 0.35
	var shelf := shelf_of(at.y)
	var want := Vector3(clampf(at.x, -12.0, 12.0) * 0.85, minf(FLOORS[shelf] + 8.2, ceiling_of(shelf) - 1.0), 3.2)
	_key.position = _key.position.lerp(want, 1.0 - exp(-4.0 * delta))
	var mood := MOODS[shelf] if shelf != 6 else MOODS[6].lerp(SPRING, _warm)
	if _day < 0.01 and _dark < 0.01:
		_world.ambient_light_sky_contribution = lerpf(_world.ambient_light_sky_contribution, 1.0 - 0.9 * _warm if shelf == 6 else 1.0, 1.0 - exp(-3.0 * delta))
	_key.light_color = _key.light_color.lerp(mood.lerp(Color.WHITE, 0.45), 1.0 - exp(-3.0 * delta))


## The first board of a shelf.
func shelf_board(shelf: int) -> VoxelBody:
	return body("Shelf%d" % shelf)


## 0 = the freezer is as cold as ever, 1 = spring.
func warm_up(amount: float) -> void:
	for lamp: OmniLight3D in _lamps[6]:
		lamp.light_color = MOODS[6].lerp(SPRING, amount)
		lamp.light_energy = LAMP * (1.0 + 0.5 * amount)
	freezer.melt(amount)
	_warm = amount


## The light in the freezer flickers and goes out for a moment.
func dim_freezer(amount: float) -> void:
	for lamp: OmniLight3D in _lamps[6]:
		lamp.light_energy = LAMP * (1.0 - amount)


# --- for the camera and for falling --------------------------------------------------

func shelf_of(y: float) -> int:
	for shelf in range(SHELVES - 1, 0, -1):
		if y + 0.3 >= FLOORS[shelf]:
			return shelf
	return 0


func ceiling_of(shelf: int) -> float:
	match shelf:
		5: return FLOORS[6] - THICK - 2 * V
		6: return ROOF - 4 * V
		7: return HEIGHT
	return FLOORS[shelf + 1] - THICK


## The camera stays between the shelf he stands on and the one above.
func floor_at(at: Vector3) -> float:
	return FLOORS[shelf_of(at.y)]


func ceiling_at(at: Vector3) -> float:
	return ceiling_of(shelf_of(at.y)) - 0.1


# --- walking on eggs -------------------------------------------------------------------

func _crack(b: VoxelBody) -> void:
	if b.has_meta("cracked"):
		return
	b.set_meta("cracked", true)
	Sfx.play_at("stick", b.global_position, 0.8, 1.3)
	b.wobble(0.5)
	await get_tree().create_timer(0.55, false).timeout
	if not is_instance_valid(b):
		return
	Sfx.play_at("splat", b.global_position, 0.9)
	Debris.puff(b.global_position + Vector3.UP * 1.4, Color("f6c02c"), 14, 0.12, 4.0)
	b.crumble()
	Stats.add("eggs")


## Puts new eggs where the old ones were.
func fresh_eggs() -> void:
	for egg in eggs:
		if is_instance_valid(egg.body) and not (egg.body as VoxelBody).has_meta("cracked"):
			continue
		if is_instance_valid(egg.body):
			(egg.body as VoxelBody).queue_free()
		var b := VoxelBody.new()
		b.kind = "glass"
		b.surface = "egg"
		b.setup((egg.grid as VoxelGrid).duplicate_grid(), 0.2, VoxelBody.Anchor.FLOOR, VoxelProp.PIVOT[VoxelBody.Anchor.FLOOR])
		b.transform = egg.at
		add_body(b)
		b.stepped_on.connect(_crack.bind(b))
		egg.body = b


func _editor_preview() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.88, 0.95, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for shelf in SHELVES:
		for range_x: Array in BOARDS[shelf]:
			var mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(float(range_x[1]) - float(range_x[0]), THICK, DEPTH)
			box.material = glass
			mi.mesh = box
			mi.position = Vector3((float(range_x[0]) + float(range_x[1])) * 0.5, FLOORS[shelf] - THICK * 0.5, 0)
			add_child(mi, false, Node.INTERNAL_MODE_BACK)
