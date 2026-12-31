@tool
class_name Counter
extends Level
## Thursday evening, on the kitchen counter. Plate, board, sink, stove, bread bin, and at the end of it
## a blender in front of a window. Only the small part at the very top of it is open. The things live in
## scenes/counter.tscn.
##
## Everything is two and a half times as big as in the kitchen of chapter 2, like inside the fridge.
## The worktop is at y = 0. In the south it just ends, and there is nothing behind it for a long time,
## except Mom.
##
## All light comes from the lamps, until somebody blows the fuse. Then there is only the moon.

const V := 0.25
const WEST := -100.0
const EAST := 106.0
const BACK := -14.0  ## the tiles
const FRONT := 14.0  ## the edge
const GROUND := -27.5  ## where Mom stands
const UP := 42.5  ## the ceiling
const SINK := Rect2(-20.0, -12.0, 40.0, 24.5)  ## from x, from z, how long, how deep
const WATER := -2.2
const DEEP := -8.0
const STOVE := Rect2(27.0, -13.0, 30.0, 26.0)
const SHELF := 17.0  ## the top of the spice shelf
const SHELF_X := Vector2(44.0, 76.0)
const WINDOW := Rect2(-3.0, 5.0, 65.0, 29.0)  ## in the east wall: from z, from y, how long, how high
const PANE := 16.25
const WALL := 34.0  ## how far up the tiles go

const SLATE := 1
const SLATE2 := 2
const SLATE3 := 3
const FLECK := 4
const TILE := 5
const TILE2 := 6
const GROUT := 7
const PAINT := 8
const PAINT2 := 9
const STEEL := 10
const STEEL2 := 11
const STEEL3 := 12
const BLACK := 13
const BLACK2 := 14
const DROP := 15
const BLUE := 16
const OCHRE := 17
const UNDER := 248
const COLORS := {
	SLATE: Color8(106, 112, 124), SLATE2: Color8(96, 102, 114), SLATE3: Color8(118, 124, 136), FLECK: Color8(158, 164, 176),
	TILE: Color8(238, 242, 240), TILE2: Color8(228, 234, 231), GROUT: Color8(168, 198, 196), PAINT: Color8(252, 220, 164), PAINT2: Color8(247, 213, 155),
	STEEL: Color8(176, 184, 193), STEEL2: Color8(160, 168, 178), STEEL3: Color8(196, 203, 211), BLACK: Color8(34, 34, 41), BLACK2: Color8(42, 42, 50),
	DROP: Color8(214, 232, 240), BLUE: Color8(72, 124, 186), OCHRE: Color8(224, 166, 62), UNDER: Color8(58, 60, 68)}
## Things on the other side of the kitchen. Nobody gets there. Model, middle, voxel, turned by.
const FAR_AWAY := [
	["fridge", Vector3(-110.9, -0.5, -5.6), 0.375, 0.0], ["table", Vector3(58.0, -16.2, 74.0), 0.375, 0.0],
	["chair", Vector3(43.0, -13.2, 48.0), 0.375, 0.1], ["chair", Vector3(73.0, -13.2, 47.0), 0.375, -0.24], ["chair", Vector3(42.0, -13.2, 101.0), 0.375, 2.97], ["chair", Vector3(77.0, -13.2, 101.0), 0.375, 3.6],
	["fruit_bowl", Vector3(58.0, -2.6, 75.0), 0.30, 0.0], ["milk", Vector3(70.0, -0.6, 78.0), 0.32, 0.4], ["mug", Vector3(48.0, -3.2, 82.0), 0.25, 0.8],
	["cat_tree", Vector3(-96.0, -7.0, 52.0), 0.375, 1.57], ["sideboard", Vector3(98.0, -20.0, 58.0), 0.375, 0.0],
	["back_door", Vector3(54.0, 3.6, 142.0), 0.375, PI], ["print_avocado", Vector3(-46.0, 19.0, 143.0), 0.375, PI], ["child_drawing", Vector3(-14.0, 13.0, 143.0), 0.375, PI], ["coat_rack", Vector3(94.0, 11.0, 142.0), 0.375, PI],
	["laundry_basket", Vector3(-30.0, -23.0, 30.0), 0.375, 0.1], ["cat_bed", Vector3(-90.0, -25.0, 90.0), 0.375, 0.0], ["box_big", Vector3(-46.0, -20.0, 132.0), 0.375, 2.9], ["plant", Vector3(104.0, -14.0, 128.0), 0.375, 0.0],
	["tree_out", Vector3(230.0, 14.0, -70.0), 0.70, -0.4], ["tree_out", Vector3(262.0, 10.0, 26.0), 0.60, 1.1], ["tree_out", Vector3(250.0, 22.0, 168.0), 0.86, 0.5], ["tree_out", Vector3(300.0, 8.0, 96.0), 0.60, 2.0],
	["fence", Vector3(236.0, -17.0, -36.0), 0.68, 1.57], ["fence", Vector3(236.0, -17.0, 44.0), 0.68, 1.57], ["fence", Vector3(236.0, -17.0, 124.0), 0.68, 1.57], ["fence", Vector3(236.0, -17.0, -116.0), 0.68, 1.57], ["fence", Vector3(236.0, -17.0, 204.0), 0.68, 1.57]]
const LAMPS: Array[float] = [-88.0, -62.0, -36.0, -6.0, 20.0, 46.0, 68.0, 92.0]  ## x of the ones under the cupboards

var last_safe := Vector3(-87.0, 1.4, 4.0)  ## where he comes back to
var mom_x := INF  ## the camera stays out of her apron...
var mom_hand := Vector3.INF  ## ...and out of her hand
var wing: Node3D  ## the part of the window that is open...
var _no_way_out: StaticBody3D  ## ...and nobody gets through before it is time
var power := 1.0:
	set(value):
		power = value
		_show_power()

var _lamps: Array[OmniLight3D] = []
var _strips: Array[StandardMaterial3D] = []
var _key: SpotLight3D
var _table_lamp: OmniLight3D
var _moon: DirectionalLight3D
var _world: Environment
var _flicker := 1.0


func _build() -> void:
	bounds = AABB(Vector3(WEST, DEEP, BACK), Vector3(EAST - WEST, UP - DEEP, FRONT + 0.6 - BACK))
	if Engine.is_editor_hint():
		return
	var pal := VoxelGrid.make_palette(COLORS)
	var made := []
	made.resize(12)
	var sx := roundi(SINK.size.x / V)
	var sz := roundi(SINK.size.y / V)
	var sy := roundi(-DEEP / V)
	var left := roundi((SINK.position.x - WEST) / V)
	var mid := roundi((STOVE.position.x - SINK.end.x) / V)
	var right := roundi((EAST - STOVE.end.x) / V)
	var deep := roundi((FRONT - BACK) / V)
	var lip_n := roundi((SINK.position.y - BACK) / V)
	var lip_s := deep - lip_n - sz
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid
		match i:
			0: g = _slate(pal, left, deep, 0)
			1: g = _slate(pal, sx, lip_n, 1000)
			2: g = _slate(pal, sx, lip_s, 2000)
			3: g = _slate(pal, mid, deep, 3000)
			4: g = _hob(pal, roundi(STOVE.size.x / V), deep)
			5: g = _slate(pal, right, deep, 4000)
			6: g = _tiles(pal, roundi((EAST - WEST) / V), roundi(WALL / V))
			7: g = _east_wall(pal)
			8: g = _steel(pal, Vector3i(sx, 1, sz))
			9: g = _steel(pal, Vector3i(sx, sy, 1))
			10: g = _steel(pal, Vector3i(1, sy, sz))
			11: g = _planks(pal, 330, 260)
		made[i] = [g, VoxelMesher.picture(g, [2, 2, 2, 2, 2, 2, 4, 1, 2, 4, 0, 2][i])], 12, -1, true)
	await _load_models()
	await Loading.wait_for_group(work)
	await Loading.breath(0.20)
	var stone := {"rough": 0.32, "shine": 0.5}
	var y := -3 * V
	await _add_wall(made[0], Vector3((WEST + SINK.position.x) * 0.5, y, 0), 2, stone, V)
	await _add_wall(made[1], Vector3(SINK.get_center().x, y, (BACK + SINK.position.y) * 0.5), 2, stone, V)
	await _add_wall(made[2], Vector3(SINK.get_center().x, y, (SINK.end.y + FRONT) * 0.5), 2, stone, V)
	await _add_wall(made[3], Vector3((SINK.end.x + STOVE.position.x) * 0.5, y, 0), 2, stone, V)
	(await _add_wall(made[4], Vector3(STOVE.get_center().x, y, 0), 2, {"rough": 0.2, "shine": 0.7}, V)).unbreakable = true
	await _add_wall(made[5], Vector3((STOVE.end.x + EAST) * 0.5, y, 0), 2, stone, V)
	await _add_wall(made[6], Vector3((WEST + EAST) * 0.5, 0, BACK - V), 4, {"rough": 0.22, "shine": 0.55}, V)
	var east := await _add_wall(made[7], Vector3(EAST + V, -2.0, 30.0), 1, {}, V)
	_open_up(east, [_hole()])
	_build_sink(made)
	var ground := _flat_box(Vector3(20, GROUND - 0.5, 64), Vector3(330, 1, 260), Color8(222, 210, 190), false)
	ground.material_override = _floor_look()
	_add_blocker(Vector3(WEST - 1.0, 20, 0), Vector3(2, 44, 40))
	_edges()
	await Loading.breath(0.24)
	await _add_scenery(FAR_AWAY)
	_build_window()
	KidsRoom.add_sky(self, Vector3(60, -20, 30), 360.0)
	_paint_the_sky(get_child(get_child_count() - 1) as MeshInstance3D)
	_hang_up_the_moon()
	await Loading.breath(0.28)
	await build_props()
	for n: String in ["PotA", "KettleA", "Tap", "Shelf", "Toaster", "BurnerA", "BurnerB", "BurnerC", "BurnerD", "BurnerE", "Tin", "Rack", "DryRed", "DryGreen", "DryBlue"]:
		if body(n):
			body(n).unbreakable = true
	_lights()
	await finish_building()


func _hole() -> Rect2i:
	return Rect2i(roundi((WINDOW.position.x + 14.0) / V), roundi((WINDOW.position.y + 2.0) / V), roundi(WINDOW.size.x / V), roundi(WINDOW.size.y / V))


func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	for thing: Array in FAR_AWAY:
		names["res://assets/props/fine/%s.vox" % thing[0]] = true
	await VoxelGrid.load_many(names.keys())


# --- what it is made of ---------------------------------------------------------------------------

func _slate(pal: PackedColorArray, nx: int, nz: int, far: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 3, nz), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, 1, nz), UNDER)
	for z in nz:
		for x in nx:
			var a := x + far
			var cloud := sin(a * 0.11 + sin(z * 0.07) * 2.0) + sin(z * 0.17 - a * 0.05)
			var r := float(hash(Vector2i(a, z)) % 100)
			var c := SLATE if cloud > -0.5 else SLATE2
			if r > 97.0:
				c = FLECK
			elif r > 80.0:
				c = SLATE3 if cloud > 0.3 else SLATE2
			g.cells[g.index(x, 2, z)] = c
			g.cells[g.index(x, 1, z)] = SLATE2
	return g


func _hob(pal: PackedColorArray, nx: int, nz: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 3, nz), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, 2, nz), UNDER)
	for z in nz:
		for x in nx:
			var rim := mini(mini(x, nx - 1 - x), mini(z, nz - 1 - z))
			g.cells[g.index(x, 2, z)] = STEEL if rim < 2 else (STEEL2 if rim == 2 else (BLACK2 if hash(Vector2i(x, z)) % 14 == 0 else BLACK))
	return g


## White tiles like in chapter 2, two and a half times as big. Every now and then one is painted.
func _tiles(pal: PackedColorArray, nx: int, ny: int) -> VoxelGrid:
	const TX := 30
	const TY := 15
	var g := VoxelGrid.create(Vector3i(nx, ny, 2), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(nx, ny, 1), GROUT)
	for y in ny:
		var row := y / TY
		var v := y % TY
		for x in nx:
			var a := x + (row % 2) * (TX / 2)
			var u := a % TX
			if u == 0 or v == 0:
				continue
			var c := TILE2 if (hash(Vector2i(a / TX, row)) >> 3) % 5 == 0 else TILE
			if hash(Vector2i(a / TX, row + 77)) % 13 == 0:
				var d := absi(u - 15) + absi(v - 8) * 2
				if d == 11 or d == 12:
					c = BLUE
				elif d < 4:
					c = OCHRE
				elif d < 7:
					c = BLUE
			g.cells[g.index(x, y, 1)] = c
	return g


func _east_wall(pal: PackedColorArray) -> VoxelGrid:
	var hole := _hole()
	var g := VoxelGrid.create(Vector3i(2, 178, 352), pal)
	for z in 352:
		for y in 178:
			if hole.has_point(Vector2i(z, y)):
				continue
			g.cells[g.index(0, y, z)] = PAINT2 if (z / 6 + y / 9) % 2 == 0 and hash(Vector2i(z / 6, y / 9)) % 3 == 0 else PAINT
			g.cells[g.index(1, y, z)] = UNDER
	return g


func _steel(pal: PackedColorArray, size: Vector3i) -> VoxelGrid:
	var g := VoxelGrid.create(size, pal)
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var along := z if size.x == 1 else x
				var up := z if size.y == 1 else y
				var r := hash(Vector2i(along / 7, up)) % 9
				g.cells[g.index(x, y, z)] = DROP if hash(Vector2i(along * 3, up * 5)) % 170 == 0 else (STEEL3 if r == 0 else (STEEL2 if r < 3 else STEEL))
	return g


func _planks(pal: PackedColorArray, nx: int, nz: int) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(nx, 1, nz), pal)
	return g


func _build_sink(made: Array) -> void:
	var c := SINK.get_center()
	var high := -DEEP * 0.5
	var smooth := {"rough": 0.28, "shine": 0.75}
	for part: Array in [[8, Vector3(c.x, DEEP - V, c.y), 2], [9, Vector3(c.x, DEEP, SINK.position.y + V * 0.5), 4], [9, Vector3(c.x, DEEP, SINK.end.y - V * 0.5), 5], [10, Vector3(SINK.position.x + V * 0.5, DEEP, c.y), 0], [10, Vector3(SINK.end.x - V * 0.5, DEEP, c.y), 1]]:
		var m: Array = made[part[0]]
		var b := _add_room_part([m[0], VoxelMesher.picture(m[0], part[2])], part[1], part[2], smooth, V)
		b.unbreakable = true
		b.kind = "metal"
	_add_blocker(Vector3(c.x, DEEP - 1.0, c.y), Vector3(SINK.size.x, 2.0, SINK.size.y))
	for z: float in [SINK.position.y - 0.6, SINK.end.y + 0.6]:
		_add_blocker(Vector3(c.x, DEEP + high - 0.9, z), Vector3(SINK.size.x + 2.0, -DEEP - 1.6, 1.2))


## The front of the worktop and the drawers below it. Mom's side.
func _edges() -> void:
	_flat_box(Vector3((WEST + EAST) * 0.5, -0.9, FRONT + 0.1), Vector3(EAST - WEST, 1.8, 0.3), COLORS[SLATE2], false)
	for i in 8:
		var x := WEST + 12.9 + i * 25.75
		_flat_box(Vector3(x, -14.6, FRONT - 0.7), Vector3(25.2, 25.4, 0.6), Color8(138, 170, 134), false)
		_flat_box(Vector3(x, -6.0, FRONT - 0.3), Vector3(23.0, 7.0, 0.5), Color8(150, 182, 146), false)
		_flat_box(Vector3(x, -6.0, FRONT + 0.2), Vector3(6.0, 0.9, 0.9), Color8(206, 168, 92), false)
	_flat_box(Vector3(-8.0, UP + 0.2, 64), Vector3(EAST - WEST + 60, 0.4, 170), Color8(250, 244, 230), false)
	_flat_box(Vector3(20, 6, 146), Vector3(290, 74, 1), COLORS[PAINT], false)
	_flat_box(Vector3(-126, 6, 64), Vector3(1, 74, 170), COLORS[PAINT], false)
	_flat_box(Vector3(EAST + 1.0, -16, 80), Vector3(1.4, 28, 132), COLORS[PAINT], false)
	_flat_box(Vector3(EAST + 1.0, 6, 110), Vector3(1.4, 74, 72), COLORS[PAINT], false)
	_flat_box(Vector3((WEST + EAST) * 0.5, (WALL + UP) * 0.5, BACK - 0.2), Vector3(EAST - WEST + 4.0, UP - WALL + 1.0, 0.5), COLORS[PAINT], false)  # above the tiles
	# Cupboards over the first half of it, with a strip of light under them.
	for i in 3:
		_cupboard(-87.0 + i * 25.0)
	for x in LAMPS:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_strips.append(glow)
		var strip := _flat_box(Vector3(x, 23.9 if x < -24.0 else WALL + 0.4, BACK + 4.0), Vector3(22.0, 0.35, 0.9), Color.WHITE, true)
		(strip.mesh as BoxMesh).material = glow
	_flat_box(Vector3((EAST - 24.0) * 0.5, WALL + 1.4, BACK + 2.6), Vector3(EAST + 24.0, 1.6, 5.2), Color8(206, 154, 100), false)


func _cupboard(x: float) -> void:
	_flat_box(Vector3(x, 33.2, BACK + 5.5), Vector3(24.6, 18.4, 11.0), Color8(122, 154, 118), false)
	for side: float in [-6.1, 6.1]:
		_flat_box(Vector3(x + side, 33.2, BACK + 11.2), Vector3(11.6, 17.4, 0.7), Color8(150, 182, 146), false)
		_flat_box(Vector3(x + side * 0.24, 27.2, BACK + 11.9), Vector3(0.9, 3.4, 0.9), Color8(206, 168, 92), false)


func _floor_look() -> StandardMaterial3D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var c := Color8(222, 210, 190) if (x / 8 + y / 8) % 2 == 0 else Color8(118, 148, 156)
			img.set_pixel(x, y, Color8(150, 142, 130) if x % 8 == 0 or y % 8 == 0 else (c.darkened(0.05) if hash(Vector2i(x, y)) % 4 == 0 else c))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 24.0
	m.roughness = 0.4
	return m


# --- the window --------------------------------------------------------------------------------------

func _build_window() -> void:
	var white := Color8(247, 247, 243)
	var x := EAST + 0.4
	var z0 := WINDOW.position.x
	var z1 := WINDOW.end.x
	var y0 := WINDOW.position.y
	var y1 := WINDOW.end.y
	_flat_box(Vector3(x - 1.2, y0 - 0.45, (z0 + z1) * 0.5), Vector3(4.4, 0.9, WINDOW.size.x + 5.0), white, false)
	for y: float in [y0 + 0.4, y1 - 0.4]:
		_flat_box(Vector3(x, y, (z0 + z1) * 0.5), Vector3(1.3, 1.2, WINDOW.size.x), white, false)
	for i in 5:
		_flat_box(Vector3(x, (y0 + y1) * 0.5, z0 + 0.4 + i * (PANE - 0.2)), Vector3(1.3, WINDOW.size.y, 1.2), white, false)
	var sill := (y0 + y1) * 0.5 + 3.0  # of the small windows at the top
	for i in 4:
		var glass := MeshInstance3D.new()
		var quad := BoxMesh.new()
		var top := y1 - 0.8 if i > 0 else sill
		quad.size = Vector3(0.12, top - y0 - 0.8, PANE - 1.2)
		quad.material = KidsRoom.clear_glass(Color(0.72, 0.84, 1.0, 0.07))
		glass.mesh = quad
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.position = Vector3(x, (top + y0 + 0.8) * 0.5, z0 + (i + 0.5) * PANE)
		add_child(glass)
		_add_blocker(glass.position, Vector3(0.8, top - y0 + 0.4, PANE))
		_flat_box(Vector3(x, sill, z0 + (i + 0.5) * PANE), Vector3(0.7, 0.7, PANE - 1.0), white, false)
	# The one that is open. It looks at the garden.
	wing = Node3D.new()
	wing.position = Vector3(x + 0.7, 0, z0 + 0.6)
	wing.rotation.y = 1.25
	add_child(wing)
	var frame := white.darkened(0.03)
	var high := y1 - sill
	for part: Array in [[Vector3(0, sill + 1.0, PANE * 0.5), Vector3(0.8, 1.2, PANE - 1.0)], [Vector3(0, y1 - 1.0, PANE * 0.5), Vector3(0.8, 1.2, PANE - 1.0)], [Vector3(0, sill + high * 0.5, 0.8), Vector3(0.8, high - 1.6, 1.2)], [Vector3(0, sill + high * 0.5, PANE - 1.0), Vector3(0.8, high - 1.6, 1.2)]]:
		var bar := _flat_box(part[0], part[1], frame, false)
		bar.reparent(wing, false)
	_no_way_out = StaticBody3D.new()
	var plug := CollisionShape3D.new()
	plug.shape = BoxShape3D.new()
	(plug.shape as BoxShape3D).size = Vector3(0.8, high, PANE)
	_no_way_out.add_child(plug)
	_no_way_out.position = Vector3(x, sill + high * 0.5, z0 + PANE * 0.5)
	add_child(_no_way_out)
	# Moonlight only comes in through here.
	_shadow_box(Vector3(EAST + 1.0, UP * 0.5 + 40, 40), Vector3(0.6, (UP - y1) + 80.0, 240)).position.y = y1 + ((UP - y1) + 80.0) * 0.5
	_shadow_box(Vector3(EAST + 1.0, y0 - 25.0, 40), Vector3(0.6, 50.0, 240))
	_shadow_box(Vector3(EAST + 1.0, 20, z0 - 40.0), Vector3(0.6, 90.0, 80.0))
	_shadow_box(Vector3(EAST + 1.0, 20, z1 + 50.0), Vector3(0.6, 90.0, 100.0))
	for i in 5:
		_shadow_box(Vector3(EAST + 0.6, 20, z0 + 0.4 + i * (PANE - 0.2)), Vector3(1.2, 40.0, 1.2))
	for i in 4:
		_shadow_box(Vector3(EAST + 0.6, sill, z0 + (i + 0.5) * PANE), Vector3(0.7, 0.8, PANE))
	_flat_box(Vector3(300, GROUND - 3.0, 40), Vector3(384, 1, 560), Color8(66, 92, 64), false)


## Dinner is over, and there is somebody in the toaster.
func open_the_way() -> void:
	if is_instance_valid(_no_way_out):
		_no_way_out.queue_free()


## The last light of the day is on the other side of the house. Over here it is already evening.
func _paint_the_sky(dome: MeshInstance3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/evening_sky.gdshader")
	dome.material_override = mat


const MOON_AT := Vector3(330.0, 92.0, 150.0)

func _hang_up_the_moon() -> void:
	var moon := moon_disc(58.0)
	moon.name = "MoonDisc"
	add_child(moon)
	moon.look_at_from_position(MOON_AT, MOON_AT * 2.0 - Vector3(70, 6, 10))


## It is the same one in every room.
static func moon_disc(wide: float) -> MeshInstance3D:
	const N := 30
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var holes := [Vector3(10, 11, 4.2), Vector3(19, 8, 2.6), Vector3(20, 18, 4.6), Vector3(10, 21, 2.8), Vector3(15, 15, 1.6), Vector3(6, 16, 1.7), Vector3(24, 13, 1.6), Vector3(15, 25, 1.8)]
	for y in N:
		for x in N:
			var d := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5).length()
			if d > N * 0.5:
				continue
			var c := Color(1.0, 0.95, 0.80)
			for h: Vector3 in holes:
				var r := Vector2(x + 0.5 - h.x, y + 0.5 - h.y).length()
				if r < h.z:
					c = c.lerp(Color(0.86, 0.76, 0.60), 0.75)
				elif r < h.z + 1.0:
					c = c.lerp(Color(1.0, 0.99, 0.92), 0.6)
			if d > N * 0.5 - 1.2:
				c = c.darkened(0.06)
			img.set_pixel(x, y, c)
	var moon := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * wide
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(1.35, 1.22, 1.05)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.disable_fog = true
	quad.material = mat
	moon.mesh = quad
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return moon


# --- light ----------------------------------------------------------------------------------------------

func _lights() -> void:
	_world = (get_node("Light/World") as WorldEnvironment).environment.duplicate()
	(get_node("Light/World") as WorldEnvironment).environment = _world
	_moon = get_node("Light/Moon")
	_moon.look_at_from_position(MOON_AT, Vector3(66, 0, -6))
	for x in LAMPS:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.80, 0.54)
		lamp.light_specular = 0.35
		lamp.omni_range = 40.0
		lamp.omni_attenuation = 1.15
		lamp.light_volumetric_fog_energy = 0.35
		lamp.position = Vector3(x, 21.0, -6.0)
		add_child(lamp)
		_lamps.append(lamp)
	_table_lamp = OmniLight3D.new()
	_table_lamp.light_color = Color(1.0, 0.74, 0.44)
	_table_lamp.omni_range = 130.0
	_table_lamp.omni_attenuation = 0.8
	_table_lamp.light_specular = 0.1
	_table_lamp.light_volumetric_fog_energy = 0.3
	_table_lamp.position = Vector3(56, 20, 74)
	add_child(_table_lamp)
	var shade := MeshInstance3D.new()
	var g := VoxelGrid.load_vox("res://assets/props/fine/lamp.vox")
	shade.mesh = VoxelMesher.whole_mesh(g, 0.375)
	shade.material_override = VoxelBody.MATERIAL
	shade.position = Vector3(56, UP - 12.0, 74)
	add_child(shade)
	_key = SpotLight3D.new()  # goes along with him, and it is the only one of the lamps with a shadow
	_key.light_color = Color(1.0, 0.86, 0.66)
	_key.spot_range = 44.0
	_key.spot_angle = 52.0
	_key.spot_attenuation = 0.7
	_key.shadow_enabled = true
	_key.shadow_bias = 0.05
	_key.light_volumetric_fog_energy = 0.0
	_key.position = Vector3(-80, 24, 2)
	add_child(_key)
	_show_power()


func _show_power() -> void:
	if _world == null:
		return
	var on := power * _flicker
	for lamp in _lamps:
		lamp.light_energy = (6.0 if lamp.position.x > 60.0 else 4.3) * on
		lamp.visible = on > 0.01
	for glow in _strips:
		glow.albedo_color = Color(1.0, 0.88, 0.66) * lerpf(0.05, 2.0, on)
	_table_lamp.light_energy = 3.2 * on
	_table_lamp.visible = on > 0.01
	_key.light_energy = 9.0 * on
	_key.visible = on > 0.01
	_moon.light_energy = lerpf(1.7, 0.42, on)
	_world.background_energy_multiplier = lerpf(0.30, 0.62, on)
	_world.ambient_light_sky_contribution = lerpf(0.25, 1.0, on)
	_world.volumetric_fog_density = lerpf(0.0052, 0.0022, on)


## The whole house notices when she switches herself on.
func flicker(how_dark: float) -> void:
	_flicker = 1.0 - how_dark
	_show_power()


## For the very end: a clear evening. The fog belongs to the kitchen.
func go_outside() -> void:
	_world.volumetric_fog_density = 0.0004
	_world.background_energy_multiplier = 0.62
	_world.ambient_light_sky_contribution = 0.6
	_moon.light_energy = 1.3


func follow(at: Vector3, delta: float) -> void:
	var want := Vector3(clampf(at.x, WEST + 4.0, EAST - 4.0) - 3.0, 25.0, clampf(at.z * 0.5 + 6.0, -4.0, 11.0))
	_key.position = _key.position.lerp(want, 1.0 - exp(-4.0 * delta))
	_key.look_at(Vector3(_key.position.x + 5.0, 0.0, _key.position.z * 0.3 - 2.0), Vector3.FORWARD)


# --- where one can be --------------------------------------------------------------------------------------

func in_sink(at: Vector3) -> bool:
	return SINK.has_point(Vector2(at.x, at.z))


func floor_at(at: Vector3) -> float:
	return WATER if in_sink(at) else 0.0


func ceiling_at(_at: Vector3) -> float:
	return UP - 1.0


func keep_camera(at: Vector3, _from: Vector3) -> Vector3:
	if mom_hand != Vector3.INF:
		var gap := at - mom_hand
		gap.z = minf(gap.z, -0.5)
		if gap.length() < 6.5:
			at = mom_hand + gap.normalized() * 6.5
	var south := 17.5 if absf(at.x - mom_x) > 14.0 else 15.5
	return Vector3(clampf(at.x, WEST + 0.6, EAST - 0.8), at.y, minf(at.z, south))


func has_inside(at: Vector3) -> bool:
	return at.x > WEST - 0.4 and at.x < EAST + 0.4 and at.z > BACK - 0.4 and at.z < FRONT + 0.5 and at.y > DEEP - 1.0


func back_inside(at: Vector3) -> Vector3:
	var p := Vector3(clampf(at.x, WEST + 2.0, EAST - 2.0), 1.5, clampf(at.z, BACK + 1.6, FRONT - 1.6))
	if in_sink(p):
		p.y = WATER + 1.0
	return p


func safe_place(_near: Vector3) -> Vector3:
	return last_safe
