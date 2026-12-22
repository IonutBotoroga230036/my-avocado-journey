@tool
class_name Fridge
extends Level
## The inside of the fridge: six shelves on top of each other, each with a hole in it that
## leads to the next one. The food lives in scenes/fridge.tscn, move it around as you like.

const V := 0.4  ## size of one voxel of the fridge itself
const NX := 90  # 36 wide, 60 high, 14 deep
const NY := 150
const NZ := 35
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const STEP := 10.0  ## from one shelf to the next
const THICK := 2 * V
const SHELVES := 6
## The glass boards of every shelf, from x to x. Whatever is not listed is a hole.
const BOARDS := [
	[[-18.0, 18.0]],
	[[-18.0, -12.4], [-5.2, -0.4], [6.0, 12.4]],
	[[-12.4, 18.0]],
	[[-18.0, -6.4], [8.4, 12.4]],
	[[-12.4, 18.0]],
	[[-18.0, -6.0], [7.6, 12.4]]]
## Every shelf has its own colour of light.
const MOODS := [Color(0.50, 1.0, 0.62), Color(0.62, 0.86, 1.0), Color(1.0, 0.66, 0.38), Color(1.0, 0.52, 0.80), Color(1.0, 0.74, 0.34), Color(0.45, 0.80, 1.0)]

const LAMP := 1.5

const PLASTIC := 1
const PLASTIC2 := 2
const GROOVE := 3
const FROST := 4
const FROST2 := 5
const DRAWER := 6
const LED := 240
const GLASS := 248
const CHROME := 249
const BACKING := 250
const COLORS := {
	PLASTIC: Color8(226, 236, 243), PLASTIC2: Color8(216, 228, 237), GROOVE: Color8(182, 200, 213), FROST: Color8(236, 246, 252), FROST2: Color8(214, 233, 246),
	DRAWER: Color8(176, 214, 226), LED: Color8(34, 78, 112), GLASS: Color8(132, 182, 202), CHROME: Color8(196, 206, 214), BACKING: Color8(150, 170, 186)}

var door: Node3D  ## turns around its left edge
var eggs: Array[Dictionary] = []
var _outside: Node3D
var _sun: DirectionalLight3D
var _bounce: OmniLight3D
var _key: OmniLight3D
var _world: Environment
var _day := 0.0
var _cat_tail: MeshInstance3D


func _ready() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
	_part(_wall(pal, NX), Vector3(0, 0, -DEPTH * 0.5 - V), 1 << 5)
	var side := _side_wall(pal)
	_part(side, Vector3(-WIDTH * 0.5 - V, 0, 0), 1 << 1)
	_part(side.duplicate_grid(), Vector3(WIDTH * 0.5 + V, 0, 0), 1 << 0)
	door = Node3D.new()
	door.position = Vector3(-WIDTH * 0.5, 0, DEPTH * 0.5 + V)
	door.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(door)
	var leaf := _part(_door_grid(pal), Vector3(WIDTH * 0.5, 0, 0), 1 << 4, door)
	leaf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for shelf in SHELVES:
		for range_x: Array in BOARDS[shelf]:
			var n := roundi((float(range_x[1]) - float(range_x[0])) / V)
			_part(_board(pal, n, shelf), Vector3((float(range_x[0]) + float(range_x[1])) * 0.5, shelf * STEP - THICK, 0), 1 << 3 if shelf == 0 else 0)
	_part(_lid(pal), Vector3(0, HEIGHT, 0), 1 << 2)
	# Two plastic dividers in the vegetable drawer, and the cheese drawer on the third shelf.
	_part(_slab(pal, Vector3i(2, 3, NZ)), Vector3(-5.0, 0, 0), 1 << 3)
	_part(_slab(pal, Vector3i(2, 7, NZ)), Vector3(1.4, 0, 0), 1 << 3)
	# 6 high: out of reach with the seed, even with a dash. There is nothing around to climb on.
	_part(_slab(pal, Vector3i(18, 15, NZ)), Vector3(6.4, 2 * STEP, 0), 1 << 3)
	_rods()
	build_props()
	_lights()
	for b in bodies:
		if b.surface == "egg":
			b.stepped_on.connect(_crack.bind(b))
			eggs.append({"body": b, "at": b.transform, "grid": b.grid.duplicate_grid()})
	finish_building()


# --- building ---------------------------------------------------------------------

func _part(g: VoxelGrid, at: Vector3, skip: int, parent: Node3D = null) -> VoxelBody:
	var b := VoxelBody.new()
	b.kind = "stone"
	b.toughness = 1.4
	b.skip_faces = skip
	b.setup(g, V, VoxelBody.Anchor.ROOM)
	b.position = at
	if parent == null:
		return add_body(b)
	bodies.append(b)
	parent.add_child(b)
	return b


func _plastic(x: int, y: int) -> int:
	if y % 25 == 0 or x % 15 == 7:
		return GROOVE
	return PLASTIC2 if (x / 15 + y / 25) % 2 == 0 else PLASTIC


func _wall(pal: PackedColorArray, wide: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(wide, NY, 2), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(wide, NY, 1), BACKING)
	for y in NY:
		for x in wide:
			var c := _plastic(x, y)
			if y % 25 in [20, 21] and x % 30 > 4 and x % 30 < 25:
				c = LED
			elif y % 25 in [9, 11, 13] and x % 30 > 11 and x % 30 < 18:
				c = GROOVE  # vents
			g.cells[g.index(x, y, 1)] = c
	return g


func _side_wall(pal: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(2, NY, NZ), pal)
	for z in NZ:
		for y in NY:
			var c := GROOVE if y % 25 in [0, 23, 24] else _plastic(z, y)
			g.cells[g.index(0, y, z)] = c
			g.cells[g.index(1, y, z)] = c
	return g


func _door_grid(pal: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, NY, 2), pal)
	g.fill_box(Vector3i(0, 0, 1), Vector3i(NX, NY, 2), BACKING)
	for y in NY:
		for x in NX:
			var edge := x < 3 or x > NX - 4 or y < 3 or y > NY - 4
			g.cells[g.index(x, y, 0)] = GROOVE if edge or y % 25 in [6, 7] else _plastic(x, y)
	return g


## Glass below, frost on top. The frost breaks, the glass does not.
func _board(pal: PackedColorArray, n: int, shelf: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(n, 2, NZ), pal)
	for z in NZ:
		for x in n:
			var rim := z == NZ - 1 or z == 0 or x == 0 or x == n - 1
			g.cells[g.index(x, 0, z)] = CHROME if rim else GLASS
			var patch := sin(x * 0.7 + shelf * 2.0) + sin(z * 0.9 - x * 0.35)
			g.cells[g.index(x, 1, z)] = CHROME if rim else (FROST if patch > -0.2 else FROST2)
	return g


func _lid(pal: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, 1, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), PLASTIC2)
	return g


func _slab(pal: PackedColorArray, size: Vector3i) -> VoxelGrid:
	var g := VoxelGrid.create(size, pal)
	g.fill_box(Vector3i.ZERO, size, GLASS)
	g.fill_box(Vector3i(0, size.y - 1, 0), size, DRAWER)
	return g


## Chrome rods under the eggs and the butter. Too thin to stand on.
func _rods() -> void:
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = COLORS[CHROME]
	chrome.metallic = 0.6
	chrome.roughness = 0.3
	for rod: Array in [[-12.4, -5.2, 9.2, -2.6], [-12.4, -5.2, 9.2, -0.6], [-12.4, -5.2, 9.2, 0.6], [-12.4, -5.2, 9.2, 2.6], [-6.4, 8.4, 27.8, -2.6], [-6.4, 8.4, 27.8, -1.0], [-6.4, 8.4, 27.8, 1.0], [-6.4, 8.4, 27.8, 2.6]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(float(rod[1]) - float(rod[0]), 0.18, 0.18)
		box.material = chrome
		mi.mesh = box
		mi.position = Vector3((float(rod[0]) + float(rod[1])) * 0.5, rod[2], rod[3])
		add_child(mi)


# --- light ------------------------------------------------------------------------

func _lights() -> void:
	_world = (get_node("Light/World") as WorldEnvironment).environment.duplicate()
	(get_node("Light/World") as WorldEnvironment).environment = _world
	_sun = get_node("Light/Sun")
	for shelf in SHELVES:
		for x: float in [-9.0, 9.0]:
			var lamp := OmniLight3D.new()
			lamp.light_color = MOODS[shelf]
			lamp.light_energy = LAMP
			lamp.light_specular = 0.2
			lamp.omni_range = 13.0
			lamp.position = Vector3(x, shelf * STEP + 7.6, 1.0)
			add_child(lamp)
	_key = OmniLight3D.new()  # follows the avocado from shelf to shelf, the only one with a shadow
	_key.light_color = Color(0.9, 0.95, 1.0)
	_key.light_energy = 1.2
	_key.omni_range = 22.0
	_key.omni_attenuation = 0.8
	_key.shadow_enabled = true
	_key.shadow_bias = 0.06
	_key.position = Vector3(0, 8.0, 3.0)
	add_child(_key)
	_bounce = OmniLight3D.new()
	_bounce.light_color = Color(1.0, 0.86, 0.62)
	_bounce.light_energy = 0.0
	_bounce.light_specular = 0.0
	_bounce.omni_range = 46.0
	_bounce.position = Vector3(6, 30, 16)
	add_child(_bounce)
	_build_outside()
	_outside.visible = false
	add_child(_outside)
	daylight(0.0)


## What he sees when the door opens: a kitchen, far too bright to look at. And someone in it.
func _build_outside() -> void:
	_outside = Node3D.new()
	_outside.position = Vector3(0, 0, 60)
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
	_sun.light_energy = 2.2 * amount
	_sun.visible = amount > 0.01
	_bounce.light_energy = 1.3 * amount
	_world.ambient_light_energy = lerpf(0.42, 0.62, amount)
	_world.ambient_light_color = Color(0.56, 0.72, 0.95).lerp(Color(1.0, 0.93, 0.84), amount)
	_outside.visible = amount > 0.01


## Turns the lamps down for the moment before he opens his eyes.
func darkness(amount: float) -> void:
	_world.ambient_light_energy = lerpf(0.42, 0.10, amount)
	_key.light_energy = lerpf(1.2, 0.25, amount)
	for lamp: Node in get_children():
		if lamp is OmniLight3D and lamp != _key and lamp != _bounce:
			(lamp as OmniLight3D).light_energy = lerpf(LAMP, 0.05, amount)


## 0 = closed, 1 = wide open.
func open_door(amount: float) -> void:
	door.rotation.y = -1.95 * amount
	daylight(clampf(amount * 1.6, 0.0, 1.0))


func follow(at: Vector3, delta: float) -> void:
	if _outside.visible:
		_cat_tail.rotation.z = 0.25 + sin(Time.get_ticks_msec() * 0.0016) * 0.35
	var want := Vector3(clampf(at.x, -12.0, 12.0) * 0.85, floorf(maxf(at.y + 0.3, 0.0) / STEP) * STEP + 8.2, 3.2)
	_key.position = _key.position.lerp(want, 1.0 - exp(-4.0 * delta))
	_key.light_color = _key.light_color.lerp((MOODS[shelf_of(at.y)] as Color).lerp(Color.WHITE, 0.3), 1.0 - exp(-3.0 * delta))


# --- for the camera and for falling --------------------------------------------------

func shelf_of(y: float) -> int:
	return clampi(floori((y + 0.3) / STEP), 0, SHELVES - 1)


## The camera stays between the shelf he stands on and the one above.
func floor_at(at: Vector3) -> float:
	return shelf_of(at.y) * STEP


func ceiling_at(at: Vector3) -> float:
	return (shelf_of(at.y) + 1) * STEP - THICK - 0.1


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
			mi.position = Vector3((float(range_x[0]) + float(range_x[1])) * 0.5, shelf * STEP - THICK * 0.5, 0)
			add_child(mi, false, Node.INTERNAL_MODE_BACK)
