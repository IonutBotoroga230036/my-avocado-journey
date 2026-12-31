@tool
class_name Garden
extends Level
## Thursday night, outside. A terrace, a lawn, a pond, and at the end of it a tree with half a tree
## house in it. The things that stand around are VoxelProp nodes in scenes/garden.tscn. This script
## makes everything that does not move: the house, the ground, the tree, the grass and the sky.
##
## 12 units are one meter, as in the kitchen. The corner where the kitchen meets the living room is
## the origin: the terrace goes from there to the east (x) and to the south (z), and the moon hangs
## in the south-east, right behind the tree. See docs/house_plan.jpg.

const WIDE := 140.0
const DEEP := 132.0
const TERRACE := 2.4  ## how high it lies above the lawn
const CORNER := 79.0  ## where the kitchen ends
const PORCH := 36.0  ## and where the terrace ends
const EAVES := 62.0
const DOOR_X := 52.05
const WINDOW := Rect2(5.0, 10.6, 26.0, 17.4)  ## of the living room, in the west wall: z, y, wide, high
const GAP := Rect2(24.0, 15.0, 8.0, 10.0)  ## one of the slabs is missing. Dad is going to do it on Saturday
const GULLY := Vector3(16.0, 2.4, 30.0)  ## where the rain goes, and spoons
const POND := Rect2(19.0, 87.0, 30.0, 22.0)
const WATER := -0.45
const SAND := Rect2(6.0, 45.0, 24.0, 24.0)
const BED := Rect2(76.0, 84.0, 34.0, 20.0)  ## vegetables
const FLOWERS := Rect2(2.0, 72.0, 9.0, 56.0)
const TREE := Vector3(104.0, 0.0, 48.0)
const TOP := 42.0  ## the floor that wanted to be a tree house
const DECK := Rect2(90.2, 53.0, 27.6, 23.4)  ## from above
const NEST := Vector3(120.9, 43.5, 64.6)
const STEPS := [3.4, 7.0, 10.6, 21.6, 29.4, 33.0]  ## planks on the trunk. There were eleven of them
const CORNER_STEP := 21.6
const BROKEN := 12.9  ## half of one is still there
const BESIDE := 1.9  ## one a bit to the left, the next one a bit to the right
const LAST_STEP := Vector2(43.4, 50.0)  ## y and z of the one that leads over to the floor up there
const KITE := Vector3(96.9, 34.0, 48.2)
const COMPOST := Vector3(125.0, 0.0, 116.0)
const SPRINKLER := Vector3(56.0, 0.0, 72.0)
const MOON_DIR := Vector3(0.80, 0.40, 0.50)
const V := 0.25

## Stones in the grass: from the terrace to the tree, and from the tree to the compost.
const PATH: Array[Vector3] = [Vector3(54, 0, 42), Vector3(61, 0, 46.5), Vector3(68.5, 0, 49), Vector3(76, 0, 50.5), Vector3(83.5, 0, 52), Vector3(90.5, 0, 55.5), Vector3(96, 0, 64), Vector3(103, 0, 72), Vector3(110, 0, 79), Vector3(116, 0, 87), Vector3(121, 0, 95.5)]
const LAMPS: Array[Vector3] = [Vector3(48.6, 0, 46), Vector3(72, 0, 55), Vector3(92.6, 0, 70), Vector3(113, 0, 93)]
const LILIES := [[Vector3(26.4, WATER, 98.0), 0.20, 0.3], [Vector3(34.6, WATER, 93.6), 0.17, 2.0], [Vector3(41.6, WATER, 99.8), 0.21, 4.4], [Vector3(35.0, WATER, 103.8), 0.13, 1.0]]

const LEAVES := [[0, 66, 2, 13.5], [-12, 62, -7, 11.5], [11, 63, -8, 11.5], [-9, 65, 12, 10.5], [10, 66, 13, 10.5], [0, 60, -14, 11.5], [-19, 51, -8, 9.5], [-15, 48, -17, 9.0], [1, 49, -20, 10.0], [16, 51, -14, 10.0], [23, 55, -3, 8.0], [-23, 57, 5, 9.0],
	[-17, 59, 19, 8.5], [4, 62, 26, 9.0], [20, 62, 18, 8.5], [-39, 33.5, 3, 4.6], [-31, 24.0, -4, 3.6], [22, 38, -10, 6.5], [13, 36, -20, 6.0], [-24, 44, 14, 6.0], [-7, 38, -22, 6.0]]

## What is behind the garden. The people next door are still awake.
const NEIGHBOURS := [[Vector3(196, 20, 40), Vector3(40, 40, 50)], [Vector3(206, 15, 118), Vector3(50, 30, 40)], [Vector3(120, 18, 206), Vector3(56, 36, 40)], [Vector3(30, 14, 214), Vector3(60, 28, 40)], [Vector3(-60, 19, 176), Vector3(50, 38, 50)]]

enum { BRICK = 1, BRICK2, BRICK3, MORTAR, SLAB, SLAB2, SLAB3, JOINT, MOSS, PLINTH, TILE, TILE2, TILE3, WHITE, WHITE2 }
const COLORS := {BRICK: Color8(178, 96, 74), BRICK2: Color8(162, 84, 66), BRICK3: Color8(192, 112, 88), MORTAR: Color8(196, 182, 164), SLAB: Color8(158, 156, 152), SLAB2: Color8(146, 145, 144), SLAB3: Color8(170, 167, 160), JOINT: Color8(104, 104, 100), MOSS: Color8(96, 120, 72), PLINTH: Color8(140, 138, 136), TILE: Color8(150, 66, 52), TILE2: Color8(134, 56, 46), TILE3: Color8(166, 78, 60), WHITE: Color8(240, 236, 226), WHITE2: Color8(214, 208, 196)}

var clouds := 0.0:  ## 0 clear, 1 there is no sky left
	set(value):
		clouds = value
		_weather()
var rain := 0.0:
	set(value):
		rain = value
		_weather()
var wind := 0.0:  ## 0 a summer night, 1 a storm
	set(value):
		wind = value
		_weather()
var flap: Node3D
var room: Node3D  ## behind the window
var mist: MeshInstance3D  ## somebody breathes on the glass
var trunk: VoxelBody
var deck: VoxelBody
var limbs: Array[VoxelBody] = []
var steps: Array[VoxelBody] = []
var kite: VoxelBody
var swing: Node3D
var crown: MultiMeshInstance3D
var pusher := Vector3(0, -1000, 0)  ## the cat, for the grass

var _moon: DirectionalLight3D
var _dome: MeshInstance3D
var _disc: MeshInstance3D
var _world: Environment
var _sky: ShaderMaterial
var _moon_look: StandardMaterial3D
var _lawn: ShaderMaterial
var _pond: ShaderMaterial
var _crown: ShaderMaterial
var _rain: ShaderMaterial
var _swaying: Array[ShaderMaterial] = []
var _fireflies: ShaderMaterial
var _bolt := 0.0
var _moon_power := 1.35
var _tv: OmniLight3D
var _splash := Vector4.ZERO
var _candle: OmniLight3D
var _time := 0.0


func _build() -> void:
	bounds = AABB(Vector3(0, -3, 0), Vector3(WIDE, 90, DEEP))
	if Engine.is_editor_hint():
		return
	var pal := VoxelGrid.make_palette(COLORS)
	var made := []
	made.resize(6)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid
		match i:
			0: g = _bricks(pal, roundi(CORNER / V), roundi(EAVES / V), false, [])
			1: g = _bricks(pal, roundi(PORCH / V), roundi(EAVES / V), true, [Rect2i(roundi(WINDOW.position.x / V), roundi(WINDOW.position.y / V), roundi(WINDOW.size.x / V), roundi(WINDOW.size.y / V))])
			2: g = _slabs(pal, 0.0, 0.0, GAP.position.x, PORCH)
			3: g = _slabs(pal, GAP.end.x, 0.0, CORNER - GAP.end.x, PORCH)
			4: g = _slabs(pal, GAP.position.x, 0.0, GAP.size.x, GAP.position.y)
			5: g = _slabs(pal, GAP.position.x, GAP.end.y, GAP.size.x, PORCH - GAP.end.y)
		made[i] = [g, VoxelMesher.picture(g, [4, 0, 2, 2, 2, 2][i])], 6, -1, true)
	await _load_models()
	await Loading.wait_for_group(work)
	await Loading.breath(0.16)
	var stone := {"rough": 0.72, "shine": 0.35}
	await _add_wall(made[0], Vector3(CORNER * 0.5, 0, -V), 4, {}, V)
	await _add_wall(made[1], Vector3(-V, 0, PORCH * 0.5), 0, {}, V)
	var y := TERRACE - 3 * V
	await _add_wall(made[2], Vector3(GAP.position.x * 0.5, y, PORCH * 0.5), 2, stone, V)
	await _add_wall(made[3], Vector3((GAP.end.x + CORNER) * 0.5, y, PORCH * 0.5), 2, stone, V)
	await _add_wall(made[4], Vector3(GAP.get_center().x, y, GAP.position.y * 0.5), 2, stone, V)
	await _add_wall(made[5], Vector3(GAP.get_center().x, y, (GAP.end.y + PORCH) * 0.5), 2, stone, V)
	for b in living_bodies():
		b.unbreakable = true  # it is a house
	_build_ground()
	_build_sky()
	await Loading.breath(0.20)
	await _build_scenery()
	_build_house()
	_build_living_room()
	await Loading.breath(0.26)
	await _build_tree()
	await _build_green()
	_build_lights()
	_build_rain()
	await Loading.breath(0.32)
	await build_props()
	for n: String in ["Compost", "Gnome", "Rock1", "Rock2", "Rock3", "Rock4", "Rock5", "Rock6", "Rock7", "Rock8", "Table", "BackDoor", "PotBig", "Birdhouse"]:
		if body(n):
			body(n).unbreakable = true
	_weather()
	await finish_building()


func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	for n: String in ["trunk", "limb_west", "limb_south", "limb_up_a", "limb_up_b", "limb_thin", "tree_floor"]:
		names["res://assets/props/garden/%s.vox" % n] = true
	await VoxelGrid.load_many(names.keys())


# --- what the camera may do ---------------------------------------------------------------------

func on_terrace(at: Vector3) -> bool:
	return at.x < CORNER + 0.6 and at.z < PORCH + 0.6


func ground_at(at: Vector3) -> float:
	return TERRACE if on_terrace(at) else 0.0


func floor_at(at: Vector3) -> float:
	return ground_at(at)


func ceiling_at(_at: Vector3) -> float:
	return 900.0


## Not through the house, and not through the garden wall either.
func keep_camera(at: Vector3, _from: Vector3) -> Vector3:
	if at.y < EAVES + 4.0:
		if at.z < PORCH + 2.0:
			at.x = maxf(at.x, 0.9)
		if at.x < CORNER + 2.0:
			at.z = maxf(at.z, 0.9)
	if at.y < 30.0:
		at.x = clampf(at.x, 1.2, WIDE - 3.4)
		at.z = clampf(at.z, 0.9, DEEP - 3.6)
	return at


## Nobody hears him in the grass.
func is_soft(at: Vector3) -> bool:
	return at.y < 0.25


func in_pond(at: Vector3) -> bool:
	return POND.grow(-0.8).has_point(Vector2(at.x, at.z)) and at.y < 0.1


func safe_place(near: Vector3) -> Vector3:
	return Vector3(clampf(near.x, 4.0, WIDE - 6.0), 0.1, clampf(near.z, PORCH + 6.0, DEEP - 8.0))


# --- the house ---------------------------------------------------------------------------------------

func _bricks(pal: PackedColorArray, long: int, high: int, along_z: bool, holes: Array) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(2, high, long) if along_z else Vector3i(long, high, 2), pal)
	for y in high:
		var row := y / 4
		for x in long:
			var skip := false
			for h: Rect2i in holes:
				skip = skip or h.has_point(Vector2i(x, y))
			if skip:
				continue
			var a := x + (row % 2) * 5
			var c: int = MORTAR if y % 4 == 0 or a % 10 == 0 else [BRICK, BRICK, BRICK2, BRICK3][hash(Vector2i(a / 10, row)) % 4]
			if y < 14:
				c = PLINTH
			if y > high - 5:
				c = WHITE2
			for k in 2:
				g.cells[g.index(k, y, x) if along_z else g.index(x, y, k)] = c
	return g


func _slabs(pal: PackedColorArray, ox: float, oz: float, wide: float, deep: float) -> VoxelGrid:
	var nx := roundi(wide / V)
	var nz := roundi(deep / V)
	var g := VoxelGrid.create(Vector3i(nx, 3, nz), pal)
	for z in nz:
		var b := z + roundi(oz / V)
		for x in nx:
			var a := x + roundi(ox / V)
			var r := hash(Vector2i(a, b)) % 100
			var one := hash(Vector2i(a / 48, b / 40)) % 3
			var c := SLAB + one
			if a % 48 == 0 or b % 40 == 0:
				c = MOSS if r < 34 else JOINT
			elif r > 92:
				c = SLAB + (one + 1) % 3
			elif r < 2:
				c = MOSS
			g.cells[g.index(x, 2, z)] = c
			g.cells[g.index(x, 1, z)] = SLAB2
			g.cells[g.index(x, 0, z)] = JOINT
	return g


func _solid(at: Vector3, size: Vector3) -> void:
	_add_blocker(at, size)


func _build_ground() -> void:
	# The grass is one big sheet with a hole where the pond is.
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(520, 520)
	sheet.mesh = plane
	sheet.position = Vector3(WIDE * 0.5, 0, DEEP * 0.5)
	_lawn = ShaderMaterial.new()
	_lawn.shader = preload("res://shaders/lawn.gdshader")
	_lawn.set_shader_parameter("hole_a", _middle(POND))
	_lawn.set_shader_parameter("bed_a", _middle(BED))
	_lawn.set_shader_parameter("bed_b", _middle(FLOWERS))
	_lawn.set_shader_parameter("bare", Vector4(TREE.x, TREE.z, 13.0, 0))
	sheet.material_override = _lawn
	add_child(sheet)
	var p := POND
	_solid(Vector3(WIDE * 0.5, -2.0, p.position.y * 0.5 - 20.0), Vector3(WIDE + 80, 4, p.position.y + 40.0))
	_solid(Vector3(WIDE * 0.5, -2.0, (p.end.y + DEEP) * 0.5 + 20.0), Vector3(WIDE + 80, 4, DEEP - p.end.y + 40.0))
	_solid(Vector3(p.position.x * 0.5 - 20.0, -2.0, p.get_center().y), Vector3(p.position.x + 40.0, 4, p.size.y))
	_solid(Vector3((p.end.x + WIDE) * 0.5 + 20.0, -2.0, p.get_center().y), Vector3(WIDE - p.end.x + 40.0, 4, p.size.y))
	_solid(Vector3(p.get_center().x, -3.6, p.get_center().y), Vector3(p.size.x, 4, p.size.y))
	_flat_box(Vector3(p.get_center().x, -1.9, p.get_center().y), Vector3(p.size.x + 2, 0.3, p.size.y + 2), Color8(38, 50, 54), false)
	var water := MeshInstance3D.new()
	var top := PlaneMesh.new()
	top.size = p.size + Vector2(1, 1)
	water.mesh = top
	water.position = Vector3(p.get_center().x, WATER, p.get_center().y)
	_pond = ShaderMaterial.new()
	_pond.shader = preload("res://shaders/pond.gdshader")
	_pond.set_shader_parameter("moon", MOON_DIR.normalized())
	water.material_override = _pond
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# Under the slabs.
	var g := GAP
	for r: Rect2 in [Rect2(0, 0, g.position.x, PORCH), Rect2(g.end.x, 0, CORNER - g.end.x, PORCH), Rect2(g.position.x, 0, g.size.x, g.position.y), Rect2(g.position.x, g.end.y, g.size.x, PORCH - g.end.y)]:
		_solid(Vector3(r.get_center().x, (TERRACE - 0.06) * 0.5, r.get_center().y), Vector3(r.size.x, TERRACE - 0.06, r.size.y))
	var edge := Color8(120, 118, 114)
	_flat_box(Vector3(CORNER * 0.5, (TERRACE - 0.76) * 0.5, PORCH - 0.5), Vector3(CORNER, TERRACE - 0.76, 0.9), edge, false)
	_flat_box(Vector3(CORNER - 0.5, (TERRACE - 0.76) * 0.5, PORCH * 0.5), Vector3(0.9, TERRACE - 0.76, PORCH), edge, false)
	var earth := Color8(74, 54, 42)
	for s: float in [-1.0, 1.0]:
		_flat_box(Vector3(g.get_center().x + s * (g.size.x * 0.5 + 0.2), 0.8, g.get_center().y), Vector3(0.5, 1.7, g.size.y + 0.8), earth, false)
		_flat_box(Vector3(g.get_center().x, 0.8, g.get_center().y + s * (g.size.y * 0.5 + 0.2)), Vector3(g.size.x + 0.8, 1.7, 0.5), earth, false)
	_flat_box(Vector3(g.get_center().x, -0.12, g.get_center().y), Vector3(g.size.x + 1, 0.3, g.size.y + 1), earth.darkened(0.2), false)
	# Sand, with wood around it.
	var s := SAND
	_flat_box(Vector3(s.get_center().x, 0.25, s.get_center().y), Vector3(s.size.x, 0.5, s.size.y), Color8(206, 180, 130), false)
	_solid(Vector3(s.get_center().x, 0.25, s.get_center().y), Vector3(s.size.x, 0.5, s.size.y))
	for k: Array in [[Vector3(s.get_center().x, 0.6, s.position.y), Vector3(s.size.x + 1.6, 1.2, 1.2)], [Vector3(s.get_center().x, 0.6, s.end.y), Vector3(s.size.x + 1.6, 1.2, 1.2)], [Vector3(s.position.x, 0.6, s.get_center().y), Vector3(1.2, 1.2, s.size.y)], [Vector3(s.end.x, 0.6, s.get_center().y), Vector3(1.2, 1.2, s.size.y)]]:
		_flat_box(k[0], k[1], Color8(150, 110, 72), false)
		_solid(k[0], k[1])
	# Nobody gets out of here. Not on foot.
	_solid(Vector3(WIDE + 1.0, 20, DEEP * 0.5), Vector3(5.4, 44, DEEP + 20))
	_solid(Vector3(WIDE * 0.5, 5.12, DEEP - 0.6), Vector3(WIDE + 20, 10.24, 3.52))
	_solid(Vector3(WIDE * 0.5, 30, DEEP + 3.4), Vector3(WIDE + 20, 64, 4.4))
	_solid(Vector3(-2.0, 20, DEEP * 0.5 + 18.0), Vector3(5.0, 44, DEEP - PORCH + 6.0))
	_solid(Vector3((CORNER + WIDE) * 0.5, 20, -1.6), Vector3(WIDE - CORNER, 44, 3.0))


static func _middle(r: Rect2) -> Vector4:
	return Vector4(r.get_center().x, r.get_center().y, r.size.x * 0.5, r.size.y * 0.5)


## Walls, hedges and what belongs to them. All of it stands on its feet.
func _build_scenery() -> void:
	var list := []
	for i in 6:
		list.append(["garden/garden_wall", Vector3(12.8 + i * 25.6, 0, DEEP - 0.6), 0.32, 0.0])
	for i in 5:
		list.append(["garden/garden_wall", Vector3(WIDE + 0.2, 0, DEEP - 14.4 - i * 25.6), 0.32, PI * 0.5])
	for i in 3:
		list.append(["garden/hedge", Vector3(-3.4, 0, 54.0 + i * 35.6), 0.45, PI * 0.5])
	list.append(["garden/gate", Vector3(CORNER + 30.0, 0, -0.9), 0.3, 0.0])
	for i in PATH.size():
		list.append(["garden/slab", PATH[i] + Vector3(0, -0.62, 0), V, i * 1.7])
	for l: Array in LILIES:
		list.append(["garden/lily", l[0], l[1], l[2]])
	list.append(["garden/lily_flower", Vector3(43.4, WATER + 0.4, 100.8), 0.11, 0.4])
	list.append(["garden/lily_flower", Vector3(30.4, WATER, 104.6), 0.13, 1.4])
	list.append(["garden/hose", Vector3(83.6, 0, 6.4), 0.13, 0.6])
	list.append(["garden/spade", Vector3(24.4, 0.5, 60.4), 0.13, 0.9])
	for t: Array in [[Vector3(170, 0, 74), 0.5, 0.4], [Vector3(156, 0, 158), 0.62, 1.2], [Vector3(64, 0, 172), 0.5, 2.0], [Vector3(-30, 0, 150), 0.6, 0.0], [Vector3(178, 0, -10), 0.55, 1.0]]:
		list.append(["tree_out", t[0], t[1], t[2]])
	for t: Array in list:  # _add_scenery wants to know where the middle is
		var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % (t[0] if "/" in t[0] else "fine/" + t[0]))
		t[1] = (t[1] as Vector3) + Vector3.UP * g.ny * float(t[2]) * 0.5
	var before := get_child_count()
	await _add_scenery(list)
	for i in list.size():
		var mi := get_child(before + i) as MeshInstance3D
		if list[i][0] in ["garden/garden_wall", "garden/gate"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if list[i][0] == "garden/lily":
			var r := 20.0 * float(list[i][2])
			var leaf := StaticBody3D.new()
			leaf.collision_layer = 0b10
			leaf.collision_mask = 0
			var shape := CollisionShape3D.new()
			shape.shape = CylinderShape3D.new()
			(shape.shape as CylinderShape3D).radius = r * 0.94
			(shape.shape as CylinderShape3D).height = 0.5
			leaf.add_child(shape)
			leaf.position = Vector3(mi.position.x, WATER + 0.18, mi.position.z)
			add_child(leaf)
	for n: Array in NEIGHBOURS:
		var at: Vector3 = n[0]
		var size: Vector3 = n[1]
		_flat_box(at, size, Color(0.055, 0.065, 0.12), true)
		_flat_box(at + Vector3.UP * (size.y * 0.5 + 3.0), Vector3(size.x * 0.8, 6.0, size.z * 0.8), Color(0.045, 0.052, 0.10), true)
		_flat_box(at + Vector3.UP * (size.y * 0.5 + 8.0), Vector3(size.x * 0.5, 5.0, size.z * 0.5), Color(0.045, 0.052, 0.10), true)
		for k in 3:
			if (hash(at) + k) % 3 == 0:
				continue
			var to := (Vector3(70, 10, 66) - at) * Vector3(1, 0, 1)
			var face := Vector3(signf(to.x), 0, 0) if absf(to.x) / size.x > absf(to.z) / size.z else Vector3(0, 0, signf(to.z))
			var side := Vector3(face.z, 0, face.x)
			_flat_box(at + face * (absf(face.x) * size.x + absf(face.z) * size.z) * 0.5 + side * (k - 1) * 12.0 + Vector3.UP * 5.0, Vector3(5, 6, 5) - face.abs() * 4.8, Color(1.0, 0.78, 0.42) * 0.9, true)


func _build_house() -> void:
	# The roof, the gutter below it, and the corner that nobody looks at.
	for i in 9:
		_flat_box(Vector3(CORNER * 0.5 - 8.0, EAVES + 1.0 + i * 2.6, -1.4 - i * 4.0), Vector3(CORNER + 20.0, 2.7, 5.0), [Color8(118, 54, 46), Color8(106, 48, 42)][i % 2], false)
		_flat_box(Vector3(-1.6 - i * 4.0, EAVES + 1.0 + i * 2.6, PORCH * 0.5 - 2.0 - i * 2.0), Vector3(5.0, 2.7, PORCH + 6.0 - i * 4.0), [Color8(118, 54, 46), Color8(106, 48, 42)][i % 2], false)
	_flat_box(Vector3(CORNER - 0.8, EAVES * 0.5, -30.4), Vector3(1.4, EAVES, 60.0), Color8(150, 82, 64), false)
	_flat_box(Vector3(-30.4, EAVES * 0.5, PORCH - 0.8), Vector3(60.0, EAVES, 1.4), Color8(150, 82, 64), false)
	_solid(Vector3(-20.0, 30, PORCH - 0.7), Vector3(40, 60, 1.4))
	# The window frame, and a sill that is just wide enough for somebody like him.
	var w := WINDOW
	var white := Color8(238, 234, 224)
	var mid := Vector3(-0.1, w.get_center().y, w.get_center().x)
	for s: float in [-1.0, 1.0]:
		_flat_box(mid + Vector3(0, 0, s * w.size.x * 0.5), Vector3(1.0, w.size.y + 1.0, 1.0), white, false)
		_flat_box(mid + Vector3(0, s * w.size.y * 0.5, 0), Vector3(1.0, 1.0, w.size.x + 2.0), white, false)
	_flat_box(mid, Vector3(0.6, w.size.y, 0.55), white, false)
	_flat_box(Vector3(1.1, w.position.y - 0.3, w.get_center().x), Vector3(2.6, 0.6, w.size.x + 3.0), white.darkened(0.04), false)
	_solid(Vector3(1.1, w.position.y - 0.3, w.get_center().x), Vector3(2.6, 0.6, w.size.x + 3.0))
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(0.06, w.size.y, w.size.x)
	glass.mesh = pane
	var look := StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.70, 0.82, 1.0, 0.07)
	look.roughness = 0.05
	look.metallic_specular = 0.9
	glass.material_override = look
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = mid
	add_child(glass)
	_build_flap()
	_build_gully()
	# A lamp next to the back door.
	_flat_box(Vector3(62.6, 21.4, 0.5), Vector3(0.8, 2.0, 1.0), Color8(40, 40, 46), false)
	_flat_box(Vector3(62.6, 20.4, 1.7), Vector3(1.9, 0.4, 1.9), Color8(40, 40, 46), false)
	var bulb := _flat_box(Vector3(62.6, 19.5, 1.7), Vector3(1.3, 1.5, 1.3), Color(1.0, 0.80, 0.48), true)
	(bulb.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(2.4, 1.7, 0.9)


## A hole with bars on it. Spoons fit through.
func _build_gully() -> void:
	var at := GULLY
	_flat_box(at + Vector3(0, 0.012, 0), Vector3(3.6, 0.03, 3.6), Color(0.004, 0.005, 0.008), true)
	for i in 5:
		_flat_box(at + Vector3((i - 2) * 0.82, 0.05, 0), Vector3(0.26, 0.14, 3.7), Color8(70, 74, 80), false)
	for s: float in [-1.0, 1.0]:
		_flat_box(at + Vector3(0, 0.06, s * 1.85), Vector3(4.2, 0.16, 0.36), Color8(82, 86, 92), false)
		_flat_box(at + Vector3(s * 1.95, 0.06, 0), Vector3(0.36, 0.16, 4.0), Color8(82, 86, 92), false)


func _build_flap() -> void:
	var step := TERRACE
	_flat_box(Vector3(DOOR_X, step + 3.9, 0.12), Vector3(6.6, 7.2, 0.1), Color(0.02, 0.02, 0.03), true)
	flap = Node3D.new()
	flap.position = Vector3(DOOR_X, step + 7.5, 0.95)
	add_child(flap)
	var leaf := VoxelGrid.load_vox("res://assets/props/fine/flap.vox")
	var door := MeshInstance3D.new()
	door.mesh = VoxelMesher.whole_mesh(leaf, 0.15, Vector3(-leaf.nx * 0.5, -leaf.ny, -leaf.nz * 0.5) * 0.15)
	door.material_override = VoxelBody.MATERIAL
	door.rotation.y = PI
	flap.add_child(door)
	var frame := MeshInstance3D.new()
	frame.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/flap_frame.vox"), 0.15, Vector3(-28, 0, -3) * 0.15)
	frame.material_override = VoxelBody.MATERIAL
	frame.rotation.y = PI
	frame.position = Vector3(DOOR_X, step + 0.3, 0.9)
	add_child(frame)


func open_flap(seconds := 0.6) -> void:
	var t := create_tween()
	t.tween_property(flap, "rotation:x", -1.15, seconds * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(flap, "rotation:x", 0.35, seconds * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(flap, "rotation:x", -0.16, seconds * 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(flap, "rotation:x", 0.0, seconds * 0.6).set_trans(Tween.TRANS_SINE)


## Movie night. Nobody can go in there, but one can look.
func _build_living_room() -> void:
	room = Node3D.new()
	add_child(room)
	var y := TERRACE
	var paper := Color8(150, 172, 148)
	# The sofa stands with its back to the garden wall, so from out here one sees both of them from the side.
	for b: Array in [[Vector3(-26, y - 0.5, -1.5), Vector3(52, 1, 73), Color8(128, 84, 54)], [Vector3(-50, y + 15, -1.5), Vector3(1, 32, 73), paper], [Vector3(-26, y + 15, -38.0), Vector3(52, 32, 1), paper.darkened(0.08)], [Vector3(-26, y + 15, 33.8), Vector3(52, 32, 1), paper.darkened(0.08)], [Vector3(-26, y + 31, -1.5), Vector3(52, 1, 73), Color8(226, 220, 206)], [Vector3(-0.7, y + 15, -19.0), Vector3(1, 32, 38), paper.darkened(0.04)],
			[Vector3(-24, y + 0.05, 4), Vector3(34, 0.2, 22), Color8(150, 60, 58)], [Vector3(-24, y + 0.1, 4), Vector3(30, 0.2, 18), Color8(214, 176, 120)], [Vector3(-49.4, y + 19, 8), Vector3(0.3, 9, 13), Color8(110, 74, 48)], [Vector3(-49.2, y + 19, 8), Vector3(0.3, 7.4, 11.4), Color8(120, 176, 206)], [Vector3(-49.1, y + 17, 8), Vector3(0.3, 3.2, 11.4), Color8(214, 188, 120)]]:
		var mi := _flat_box(b[0], b[1], b[2], false)
		if b[0].x + b[1].x * 0.5 > -0.3:  # a bit behind the bricks, not in the middle of them
			mi.position.x -= 0.4
		mi.reparent(room)
	for t: Array in [["garden/sofa", Vector3(-22.6, y, 25.4), 0.32, PI], ["garden/television", Vector3(-22.6, y + 5.0, -33.0), 0.30, 0.0], ["garden/shelf_books", Vector3(-46.8, y, -14.0), 0.30, PI * 0.5], ["lamp", Vector3(-44.0, y, 28.0), 0.24, 0.0], ["garden/blanket", Vector3(-22.0, y + 8.2, 20.4), 0.34, PI]]:
		var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % t[0])
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(g, t[2], Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * float(t[2]))
		mi.material_override = VoxelBody.MATERIAL
		mi.position = t[1]
		mi.rotation.y = t[3]
		room.add_child(mi)
	_flat_box(Vector3(-22.6, y + 2.5, -33.0), Vector3(26, 5, 6), Color8(122, 82, 54), false).reparent(room)
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.72, 0.42)
	warm.light_energy = 7.0
	warm.omni_range = 60.0
	warm.omni_attenuation = 0.9
	warm.position = Vector3(-40.0, y + 21.0, 25.0)
	warm.light_volumetric_fog_energy = 0.0
	room.add_child(warm)
	_tv = OmniLight3D.new()
	_tv.light_color = Color(0.55, 0.72, 1.0)
	_tv.light_energy = 5.0
	_tv.omni_range = 58.0
	_tv.position = Vector3(-22.6, y + 14.0, -27.0)
	_tv.light_volumetric_fog_energy = 0.0
	room.add_child(_tv)
	# What falls out of the window, and onto him.
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.76, 0.46)
	beam.light_energy = 16.0
	beam.spot_range = 62.0
	beam.spot_angle = 40.0
	beam.spot_attenuation = 0.7
	beam.shadow_enabled = true
	beam.light_volumetric_fog_energy = 1.4
	add_child(beam)
	beam.look_at_from_position(Vector3(-15.0, y + 23.0, 18.0), Vector3(16.0, y, 18.5))
	mist = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(7.2, 4.8)
	mist.mesh = quad
	mist.rotation.y = PI * 0.5
	mist.position = Vector3(-0.02, WINDOW.position.y + 3.4, 20.6)
	mist.visible = false
	add_child(mist)


# --- the tree --------------------------------------------------------------------------------------------

## A limb hangs at the point where it grows out of the trunk: `root`, in voxels.
func _limb(model: String, root: Vector3, at: Vector3, size: float, yaw: float, roll := 0.0) -> VoxelBody:
	var g := VoxelGrid.load_vox("res://assets/props/garden/%s.vox" % model).duplicate_grid()
	var b := VoxelBody.new()
	b.name = model.to_pascal_case()
	b.kind = "wood"
	b.exact = true
	b.setup(g, size, VoxelBody.Anchor.FLOOR, root / Vector3(g.nx, g.ny, g.nz))
	b.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll), at)
	b.unbreakable = true
	add_body(b)
	limbs.append(b)
	return b


func _build_tree() -> void:
	trunk = make("garden/trunk", TREE, 0.35, VoxelBody.Anchor.FLOOR, "wood", 0.4)
	trunk.name = "Trunk"
	trunk.unbreakable = true
	_limb("limb_west", Vector3(13, 13, 15), TREE + Vector3(-2.6, 24.6, 0.4), 0.30, PI + 0.03)
	await Loading.breath()
	_limb("limb_south", Vector3(12, 12, 14), TREE + Vector3(1.0, 38.6, 2.4), 0.30, -PI * 0.5 - 0.5)
	_limb("limb_south", Vector3(12, 12, 14), TREE + Vector3(1.6, 37.6, 2.0), 0.27, -0.80)  # this one carries a nest
	_limb("limb_up_a", Vector3(13, 13, 16), TREE + Vector3(0.6, 41.0, -1.0), 0.34, 0.9)
	await Loading.breath()
	_limb("limb_up_b", Vector3(12, 12, 17), TREE + Vector3(-1.4, 39.6, -1.4), 0.34, PI - 0.7)
	_limb("limb_up_a", Vector3(13, 13, 16), TREE + Vector3(-1.0, 41.0, 0.0), 0.32, PI * 0.75)
	await Loading.breath()
	deck = make("garden/tree_floor", Vector3(DECK.get_center().x, TOP, DECK.get_center().y), 0.30, VoxelBody.Anchor.FLOOR, "wood")
	deck.name = "Deck"
	deck.unbreakable = true
	deck.exact = true
	for y: float in STEPS:
		steps.append(_step("step", y))
		steps[-1].position.z = step_z(y)
		if y == CORNER_STEP:  # there is a branch right above it, so this one is around the corner
			steps[-1].position.z = TREE.z + 0.2
			var turn := Transform3D(Basis(Vector3.UP, 0.82), TREE) * Transform3D(Basis.IDENTITY, -TREE)
			steps[-1].transform = turn * steps[-1].transform
	_step("step_broken", BROKEN).position.z = TREE.z + 0.2 + BESIDE + 0.5
	_step("step", LAST_STEP.x).position.z = LAST_STEP.y
	kite = make("garden/kite", KITE, 0.18, VoxelBody.Anchor.BACK, "paper", -PI * 0.5 - 0.06)
	kite.name = "Kite"
	kite.unbreakable = true
	# And everything green on it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var spots: Array[Transform3D] = []
	var colors := PackedColorArray()
	for l: Array in LEAVES:
		var mid := TREE + Vector3(l[0], l[1], l[2])
		var r: float = l[3]
		var n := int(r * r * 4.6)
		for i in n:
			var way := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			var at := mid + way * r * rng.randf_range(0.72, 1.04) * Vector3(1, 0.86, 1)
			if at.y < TOP + 15.0 and at.y > TOP - 3.0 and DECK.grow(1.4).has_point(Vector2(at.x, at.z)):
				continue  # there is a house in the way. Or there would be
			var size := rng.randf_range(0.6, 1.35)
			spots.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * 1.5).scaled(Vector3.ONE * size), at))
			var light := clampf(0.5 + 0.35 * way.y + rng.randf_range(-0.3, 0.3), 0.0, 1.0)
			colors.append(Color8(34, 66, 40).lerp(Color8(88, 128, 58), light).srgb_to_linear())
	_crown = ShaderMaterial.new()
	_crown.shader = preload("res://shaders/leaves.gdshader")
	crown = _multi(_cube(), spots, colors, _crown, true, 6.0)
	# A swing, for somebody much bigger.
	swing = Node3D.new()
	swing.position = Vector3(76.0, 26.0, 48.6)
	add_child(swing)
	var seat := MeshInstance3D.new()
	seat.mesh = VoxelMesher.model("res://assets/props/garden/swing.vox", 0.20)
	seat.material_override = VoxelBody.MATERIAL
	seat.position.y = -21.0
	seat.rotation.y = PI * 0.5
	swing.add_child(seat)
	for s: float in [-1.0, 1.0]:
		var rope := _flat_box(Vector3.ZERO, Vector3(0.22, 21.0, 0.22), Color8(196, 176, 136), false)
		rope.reparent(swing)
		rope.position = Vector3(0, -10.5, s * 3.2)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	await Loading.breath()


## They go up like the stairs in a church tower: left, right, left, right.
static func step_z(y: float) -> float:
	return TREE.z + 0.2 + BESIDE * (-1.0 if y in [3.4, 10.6, 21.6, 29.4] else 1.0)


## A plank, nailed to the side of the tree where the house is.
func _step(model: String, y: float) -> VoxelBody:
	var g := VoxelGrid.load_vox("res://assets/props/garden/%s.vox" % model).duplicate_grid()
	var b := VoxelBody.new()
	b.kind = "wood"
	b.setup(g, 0.20, VoxelBody.Anchor.BACK, Vector3(0.5, 0.5, 0.0))
	b.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.BACK, 0.05 * sin(y * 3.0)), Vector3(TREE.x - bark(y) + 0.5, y, TREE.z + 0.2))
	b.unbreakable = true
	return add_body(b)


## How far the bark is from the middle of the tree, on that side.
static func bark(y: float) -> float:
	var k := y / 46.2
	return (14.2 - 3.6 * k + 9.0 * exp(-y / 2.3)) * 0.35


func _cube() -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	return box


func _multi(mesh: Mesh, spots: Array[Transform3D], colors: PackedColorArray, look: Material, shadow := false, margin := 2.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		if i < colors.size():
			mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = look
	node.extra_cull_margin = margin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return node


# --- everything that grows ---------------------------------------------------------------------------------

## Two blocks on top of each other, the upper one thinner. Nobody looks from below.
static func blade() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := [0.0, 0.13]
	var wide := [0.085, 0.05]
	for k in 2:
		var y0 := 0.55 * k
		var y1 := 0.55 + 0.45 * k
		var w: float = wide[k]
		var x: float = lean[k]
		var c := [Color(0.62, 0.66, 0.50), Color(1.0, 1.0, 0.95)][k] as Color
		var corners := [Vector2(-w, -w), Vector2(w, -w), Vector2(w, w), Vector2(-w, w)]
		for i in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var n := Vector3((a.x + b.x), 0, (a.y + b.y)).normalized()
			var quad := [Vector3(a.x + x, y0, a.y), Vector3(b.x + x, y0, b.y), Vector3(b.x + x, y1, b.y), Vector3(a.x + x, y1, a.y)]
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(c)
				st.set_normal(n)
				st.add_vertex(quad[j])
		if k == 1:
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3((corners[j] as Vector2).x + x, y1, (corners[j] as Vector2).y))
	return st.commit()


func _sway(tall: float, gust := 0.16, shade := 0.55) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sway.gdshader")
	m.set_shader_parameter("tall", tall)
	m.set_shader_parameter("gust", gust)
	m.set_shader_parameter("shade", shade)
	_swaying.append(m)
	return m


## Where no grass grows.
func _is_bare(p: Vector2) -> bool:
	if p.x < CORNER + 0.4 and p.y < PORCH + 0.4:
		return true
	if POND.grow(1.0).has_point(p) or SAND.grow(1.0).has_point(p) or BED.grow(-0.6).has_point(p) or FLOWERS.grow(-0.8).has_point(p):
		return true
	if p.distance_to(Vector2(TREE.x, TREE.z)) < 8.0 or p.distance_to(Vector2(COMPOST.x, COMPOST.z)) < 11.5:
		return true
	for s in PATH:
		if p.distance_to(Vector2(s.x, s.z)) < 3.0:
			return true
	return false


func _build_green() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var one := blade()
	var look := _sway(1.0, 0.16)
	var much := [60, 110, 150][clampi(int(Save.read("video", "quality")), 0, 2)] as int
	const CELL := 20.0
	for cz in ceili(DEEP / CELL):
		for cx in ceili(WIDE / CELL):
			var spots: Array[Transform3D] = []
			var colors := PackedColorArray()
			for i in much * 4:
				var p := Vector2(cx + rng.randf(), cz + rng.randf()) * CELL
				if p.x > WIDE - 2.0 or p.y > DEEP - 2.4 or p.x < 0.4 or _is_bare(p):
					continue
				# Nobody mows close to a wall.
				var wild := maxf(smoothstep(13.0, 3.0, minf(minf(p.x, WIDE - p.x), DEEP - p.y)), smoothstep(6.0, 1.5, absf(POND.grow(1.0).position.x - p.x)) * float(p.y > 84.0 and p.y < 112.0))
				wild = maxf(wild, smoothstep(0.62, 0.95, sin(p.x * 0.09 + 2.0) * sin(p.y * 0.12 + 0.6)) * 0.55)
				var high := rng.randf_range(0.45, 0.95) * lerpf(1.0, 3.2, wild)
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
				var thick := lerpf(1.0, 1.7, wild)
				spots.append(Transform3D(turn * Basis.from_scale(Vector3(thick, high, thick)), Vector3(p.x, 0, p.y)))
				colors.append(Color8(56, 96, 42).lerp(Color8(116, 156, 66), rng.randf()).srgb_to_linear())
			if spots.is_empty():
				continue
			var node := _multi(one, spots, colors, look)
			node.visibility_range_end = 96.0
			node.visibility_range_end_margin = 14.0
		await Loading.breath()
	# Flowers: a lot of them along the hedge, and a few wherever they wanted to be.
	var kinds := {"flower_daisy": [44, 0.14, 30], "flower_tulip": [50, 0.14, 18], "flower_blue": [40, 0.15, 26], "dandelion": [50, 0.10, 16], "reed": [86, 0.12, 15]}
	for name_: String in kinds:
		var k: Array = kinds[name_]
		var v: float = k[1]
		var spots: Array[Transform3D] = []
		for i in int(k[2]):
			var p := Vector2(rng.randf_range(FLOWERS.position.x + 1.0, FLOWERS.end.x), rng.randf_range(FLOWERS.position.y, FLOWERS.end.y))
			if name_ == "dandelion" or (name_ == "flower_daisy" and i % 2 == 0):
				p = Vector2(rng.randf_range(8, WIDE - 6), rng.randf_range(PORCH + 4, DEEP - 6))
				if _is_bare(p) or p.distance_to(Vector2(SPRINKLER.x, SPRINKLER.z)) < 14.0:
					continue
			elif name_ == "reed":
				var side := i % 3
				p = Vector2(POND.position.x - 0.6 + rng.randf() * 1.6, rng.randf_range(POND.position.y, POND.end.y)) if side == 0 else Vector2(rng.randf_range(POND.position.x, POND.position.x + 9.0), POND.end.y + rng.randf_range(-1.2, 0.8))
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), Vector3(p.x, -0.1, p.y)))
		var g := VoxelGrid.load_vox("res://assets/props/garden/%s.vox" % name_)
		var mesh := VoxelMesher.whole_mesh(g, v, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * v)
		_multi(mesh, spots, PackedColorArray(), _sway(g.ny * v, 0.07, 0.25))
		await Loading.breath()
	# And somebody has switched them on.
	var flies: Array[Transform3D] = []
	for i in 80:
		flies.append(Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(6, WIDE - 6), rng.randf_range(1.6, 7.0) + (24.0 if i % 9 == 0 else 0.0), rng.randf_range(PORCH + 2, DEEP - 6))))
	_fireflies = ShaderMaterial.new()
	_fireflies.shader = preload("res://shaders/firefly.gdshader")
	var spark := BoxMesh.new()
	spark.size = Vector3.ONE * 0.16
	_multi(spark, flies, PackedColorArray(), _fireflies, false, 8.0)


# --- light and weather -----------------------------------------------------------------------------------------

func _build_sky() -> void:
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 600.0
	ball.height = 1200.0
	ball.radial_segments = 48
	ball.rings = 24
	dome.mesh = ball
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://shaders/night_sky.gdshader")
	_sky.set_shader_parameter("moon", MOON_DIR.normalized())
	dome.material_override = _sky
	dome.position = Vector3(WIDE * 0.5, -10, DEEP * 0.5)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	_dome = dome
	_disc = Counter.moon_disc(104.0)
	_moon_look = (_disc.mesh as QuadMesh).material
	_moon_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # clouds come slowly
	add_child(_disc)
	sky_around(Vector3(WIDE * 0.4, 12, DEEP * 0.4))
	_world = (get_node("Light/World") as WorldEnvironment).environment.duplicate()
	(get_node("Light/World") as WorldEnvironment).environment = _world
	_moon = get_node("Light/Moon")
	_moon_power = _moon.light_energy
	_moon.look_at_from_position(MOON_DIR * 100.0, Vector3.ZERO)


## The sky goes where somebody looks at it from. Higher up the moon is bigger.
func sky_around(at: Vector3, big := 1.0) -> void:
	var to := MOON_DIR.normalized()
	_dome.position = at + Vector3.DOWN * 20.0
	_disc.scale = Vector3.ONE
	_disc.look_at_from_position(at + to * 540.0, at + to * 900.0)
	_disc.scale = Vector3.ONE * big


func _warm(at: Vector3, energy: float, wide: float, color := Color(1.0, 0.72, 0.40)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = wide
	l.omni_attenuation = 1.2
	l.light_specular = 0.3
	l.light_volumetric_fog_energy = 0.5
	l.position = at
	add_child(l)
	return l


func _build_lights() -> void:
	_warm(Vector3(62.6, 18.6, 3.4), 4.2, 30.0)
	_warm(Vector3(92.0, 6.4, 53.6), 2.6, 14.0, Color(1.0, 0.80, 0.52))  # so that one can see the first steps
	for at: Vector3 in [Vector3(93.6, 15.6, 44.0), Vector3(93.0, 22.6, 42.6), Vector3(91.4, 30.4, 51.6), Vector3(93.4, 38.8, 49.6)]:
		_warm(at, 1.7, 12.0, Color(1.0, 0.80, 0.52))
	for at in LAMPS:
		_warm(at + Vector3.UP * 5.4, 1.7, 13.0, Color(1.0, 0.80, 0.52))
	_candle = _warm(Vector3(62.0, 15.4, 22.0), 2.0, 15.0, Color(1.0, 0.62, 0.30))
	# Little lights on a string: from the living room to a post, to the corner of the house, and on to the tree.
	var post := Vector3(80.6, 30.0, 37.4)
	var pole := _flat_box(Vector3(post.x, post.y * 0.5, post.z), Vector3(0.7, post.y, 0.7), Color8(120, 84, 56), false)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_solid(Vector3(post.x, post.y * 0.5, post.z), Vector3(0.9, post.y, 0.9))
	var bulbs: Array[Transform3D] = []
	var line := ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for span: Array in [[Vector3(0.6, 34.0, 35.4), post, 7.0], [post, Vector3(78.4, 34.0, 0.8), 3.0], [Vector3(78.4, 34.0, 1.2), Vector3(100.4, 32.6, 45.6), 5.0]]:
		var a: Vector3 = span[0]
		var b: Vector3 = span[1]
		var n := ceili(a.distance_to(b) / 1.2)
		var last := a
		for i in range(1, n + 1):
			var k := float(i) / n
			var p := a.lerp(b, k) + Vector3.DOWN * float(span[2]) * 4.0 * k * (1.0 - k)
			for turn: Vector3 in [Vector3(0, 0.07, 0), Vector3(0.05, 0, 0.05)]:
				for q: Vector3 in [last - turn, last + turn, p + turn, last - turn, p + turn, p - turn]:
					line.surface_add_vertex(q)
			last = p
			if i % 3 == 1 and i < n:
				bulbs.append(Transform3D(Basis(Vector3.UP, i * 1.1), p + Vector3.DOWN * 0.45))
		_warm(a.lerp(b, 0.5) + Vector3.DOWN * (float(span[2]) + 1.5), 1.9, 25.0, Color(1.0, 0.76, 0.46))
	# And three times around the trunk, so that somebody who climbs up there at night can see where he puts his feet.
	for i in 40:
		var k := i / 39.0
		var a := PI + 0.75 - k * TAU * 2.4
		var p := TREE + Vector3(cos(a), 0, sin(a)) * lerpf(5.5, 4.4, k) + Vector3.UP * lerpf(5.0, 40.0, k)
		bulbs.append(Transform3D(Basis(Vector3.UP, a), p))
	for l: Array in [[Vector3(-8.0, 9.0, 3.0), 2.6, 15.0], [Vector3(-8.5, 19.0, 2.0), 2.6, 16.0], [Vector3(-12.0, 32.0, 6.0), 2.6, 20.0]]:
		_warm(TREE + (l[0] as Vector3), l[1], l[2], Color(1.0, 0.76, 0.46))
	line.surface_end()
	var wire := MeshInstance3D.new()
	wire.mesh = line
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.03, 0.03, 0.04)
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	wire.material_override = black
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire)
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.42, 0.56, 0.42)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.6, 1.75, 0.85)
	_multi(bulb, bulbs, PackedColorArray(), glow)


func _build_rain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var drops: Array[Transform3D] = []
	for i in 1500:
		drops.append(Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-23, 23), rng.randf_range(-17, 17), rng.randf_range(-23, 23))))
	var streak := BoxMesh.new()
	streak.size = Vector3(0.045, 1.5, 0.045)
	_rain = ShaderMaterial.new()
	_rain.shader = preload("res://shaders/rain.gdshader")
	var node := _multi(streak, drops, PackedColorArray(), _rain)
	node.name = "Rain"
	node.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
	node.visible = false


func _weather() -> void:
	if _moon == null:
		return
	var open := 1.0 - smoothstep(0.45, 0.95, clouds)
	_moon.light_energy = _moon_power * lerpf(0.34, 1.0, open)
	_moon_look.albedo_color = Color(1.25, 1.18, 1.02, open)
	_sky.set_shader_parameter("clouds", clouds)
	_world.ambient_light_energy = lerpf(0.66, 0.48, clouds)
	_world.volumetric_fog_density = lerpf(0.0024, 0.0075, rain)
	_lawn.set_shader_parameter("wet", rain)
	_crown.set_shader_parameter("wet", rain)
	_pond.set_shader_parameter("rain", rain)
	_pond.set_shader_parameter("moonlight", open)
	_rain.set_shader_parameter("much", rain)
	_fireflies.set_shader_parameter("much", 1.0 - rain)
	(get_node("Rain") as Node3D).visible = rain > 0.01
	for m in _swaying:
		m.set_shader_parameter("gust", (0.16 if m == _swaying[0] else 0.07) * (1.0 + 2.6 * wind))
		m.set_shader_parameter("wind_speed", 1.0 + 0.8 * wind)
	_crown.set_shader_parameter("gust", 0.30 + 0.9 * wind)
	_crown.set_shader_parameter("wind_speed", 1.0 + 0.9 * wind)


## One flash. The thunder comes a little later, as it should.
func lightning(strength := 1.0) -> void:
	_bolt = strength


func splash(at: Vector3, hard := 0.6) -> void:
	_splash = Vector4(at.x, at.z, 0.0, hard)
	Debris.puff(Vector3(at.x, WATER + 0.2, at.z), Color("bcdcec"), 26, 0.14, 4.0, Vector3.UP * 7.0)
	Sfx.play_at("splash", at, 0.9)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _moon == null:
		return
	_time += delta
	_bolt = maxf(_bolt - delta * 3.4, 0.0)
	var flash := _bolt * (0.55 + 0.45 * sin(_time * 70.0)) if _bolt > 0.0 else 0.0
	_sky.set_shader_parameter("flash", flash)
	_world.ambient_light_energy = lerpf(0.66, 0.48, clouds) + flash * 1.6
	_splash.z += delta
	_pond.set_shader_parameter("ring", _splash if _splash.z < 4.0 else Vector4.ZERO)
	for m in _swaying:
		m.set_shader_parameter("pusher", Vector4(pusher.x, pusher.y, pusher.z, 3.4))
	_tv.light_energy = 5.0 + 1.6 * sin(_time * 3.1) * sin(_time * 1.7) + 0.8 * sin(_time * 9.0)
	_candle.light_energy = 2.0 + 0.35 * sin(_time * 11.0) + 0.2 * sin(_time * 27.0)
	if swing:
		swing.rotation.x = 0.05 * sin(_time * 0.9) * (1.0 + 5.0 * wind)
	if rain > 0.0:
		var eye := get_viewport().get_camera_3d()
		if eye:
			_rain.set_shader_parameter("middle", eye.global_position - eye.global_basis.z * 14.0)
