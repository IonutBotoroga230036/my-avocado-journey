@tool
class_name Kitchen
extends Level
## The arena. Builds the room itself (floor and walls with craters) and everything that
## belongs to it: window, garden, lamp, cat flap.

const V := 0.15  ## size of one voxel of the room
const NX := 600  # 90 x 28 x 71 units
const NY := 187
const NZ := 474
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const WINDOW := Rect2i(150, 84, 210, 76)  ## opening in the east wall: from z, from y, size z, size y
const FLAP := Rect2i(376, 0, 44, 48)  ## cat flap in the south wall: from x, from y, size x, size y
const RUG := Vector3(-9.0, 0, 8.0)  ## middle of the round rug
const RUG_SIZE := 11.0
const DOORSTEP := Vector3(-36.0, 1.84, -29.9)  ## where he steps out of the fridge
const BED := Vector3(-36.0, 1.1, 9.0)  ## where the cat sleeps
const PORTRAIT := Vector3(-45.0, 17.0, 9.0)  ## and the proof whose kitchen this is
const START := Vector3(-28.0, 0.05, -19.0)  ## where the fight begins for him...
const CAT_START := Vector3(-22.0, 0, 6.0)  ## ...and for the cat

const TILE_A := 1
const TILE_B := 2
const GROUT := 3
const PAINT := 4
const PANEL := 5
const TRIM := 6
const BRICK := 7
const MORTAR := 8
const SPLASH := 9
const SPLASH_LINE := 10
const TILE_A2 := 11
const TILE_B2 := 12
const RUG_A := 13
const RUG_B := 14
const RUG_C := 15
const DEEP := 248
const BACKING := 249

const COLORS := {
	TILE_A: Color8(222, 210, 190), TILE_A2: Color8(212, 198, 176), TILE_B: Color8(118, 148, 156), TILE_B2: Color8(108, 136, 146),
	GROUT: Color8(150, 142, 130), PAINT: Color8(252, 220, 164), PANEL: Color8(240, 234, 220), TRIM: Color8(250, 248, 242),
	BRICK: Color8(186, 100, 76), MORTAR: Color8(206, 190, 170), SPLASH: Color8(238, 242, 240), SPLASH_LINE: Color8(176, 206, 204),
	RUG_A: Color8(214, 98, 84), RUG_B: Color8(244, 226, 196), RUG_C: Color8(232, 168, 88),
	DEEP: Color8(74, 62, 56), BACKING: Color8(112, 66, 54)}

## Where the cat likes to sit and push things down from. Name, middle of the top, and how far
## from the middle it may sit.
const PERCHES := [
	["CounterDrawers", Vector3(-24.6, 10.8, -31.4), Vector3(3.4, 0, 1.6)],
	["CounterSink", Vector3(-13.7, 10.8, -31.4), Vector3(4.0, 0, 1.6)],
	["Oven", Vector3(-2.8, 10.8, -31.4), Vector3(3.4, 0, 1.6)],
	["CounterEast", Vector3(28.0, 10.8, -31.4), Vector3(3.4, 0, 1.6)],
	["Table", Vector3(16.0, 9.0, 1.0), Vector3(5.6, 0, 2.8)]]
## The cat's favourite round when it has the zoomies, and the corners it runs to with the seed.
const LAPS: Array[Vector3] = [Vector3(-27, 0, -21), Vector3(-2, 0, -21), Vector3(26, 0, -20), Vector3(33, 0, 2), Vector3(31, 0, 22), Vector3(6, 0, 26), Vector3(-20, 0, 25), Vector3(-24, 0, 3)]


func _ready() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
	# The five big parts are worked out side by side on all processor cores.
	var made := []
	made.resize(5)
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid
		match i:
			0: g = _floor_grid(pal)
			1: g = _wall_north_south(pal, true)
			2: g = _wall_north_south(pal, false)
			3: g = _wall_west_east(pal, false)
			4: g = _wall_west_east(pal, true)
		made[i] = [g, VoxelMesher.picture(g, [2, 4, 5, 0, 1][i])], 5, -1, true)
	_load_models()
	WorkerThreadPool.wait_for_group_task_completion(work)
	_add_room_part(made[0], Vector3(0, -2 * V, 0), 2)
	_add_room_part(made[1], Vector3(0, 0, -DEPTH * 0.5 - 1.5 * V), 4)
	_add_room_part(made[2], Vector3(0, 0, DEPTH * 0.5 + 1.5 * V), 5)
	_add_room_part(made[3], Vector3(-WIDTH * 0.5 - 1.5 * V, 0, 0), 0)
	_add_room_part(made[4], Vector3(WIDTH * 0.5 + 1.5 * V, 0, 0), 1)
	_add_blocker(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 4, 2, DEPTH + 4))
	_add_ceiling_and_garden()
	build_props()
	for b: VoxelBody in find_children("*", "VoxelBody", true, false):
		b.casts_shadow = b.anchor == VoxelBody.Anchor.LOOSE or _is_in_the_sun(b)
	_lamp = body("Lamp")
	if _lamp:
		_lamp_light = OmniLight3D.new()
		_lamp_light.light_color = Color(1.0, 0.82, 0.55)
		_lamp_light.light_energy = 2.4
		_lamp_light.omni_range = 26.0
		_lamp_light.position.y = -9.2
		_lamp.add_child(_lamp_light)
	_clock = body("Clock")
	if _clock:
		for hand: Vector3 in [Vector3(0.36, 1.75, 0.38), Vector3(0.24, 2.6, 0.5)]:
			_hands.append(_add_hand(hand))
	finish_building()
	start_walk_map()


func _process(_delta: float) -> void:
	if _hands.is_empty():
		return
	if not is_instance_valid(_clock) or _clock.count < _clock.start_count * 0.8:
		for hand in _hands:
			if is_instance_valid(hand):
				hand.queue_free()
		_hands.clear()
		return
	# It is always as late in this kitchen as it is in yours.
	var now := Time.get_time_dict_from_system()
	var hour: float = now.hour + now.minute / 60.0
	_hands[0].rotation.z = -TAU * hour / 12.0
	_hands[1].rotation.z = -TAU * now.minute / 60.0


## A hand of the clock: how wide, how long, how far in front of the wall.
func _add_hand(look: Vector3) -> Node3D:
	var middle := Node3D.new()
	middle.position = Vector3(0, 0, look.z)
	_clock.add_child(middle)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(look.x, look.y, 0.12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("302e36")
	mat.roughness = 1.0
	mesh.material = mat
	mi.mesh = mesh
	mi.position.y = look.y * 0.5 - 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	middle.add_child(mi)
	return middle


## Reads all the furniture files at the same time, that saves a second of loading.
func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	VoxelGrid.load_many(names.keys())


func _on_damaged(b: VoxelBody, lost: int) -> void:
	super(b, lost)
	if b == _lamp and _lamp_light and b.count < b.start_count - 6:
		_lamp_light.queue_free()
		_lamp_light = null


## The sun only comes in through the window. Follows its rays back from the corners of a thing.
func _is_in_the_sun(b: VoxelBody) -> bool:
	var ray := ($Light/Sun as Node3D).global_basis.z
	var size := Vector3(b.grid.nx, b.grid.ny, b.grid.nz) * b.voxel
	var seen := Rect2()
	for i in 8:
		var at := b.global_transform * (b.origin + size * Vector3(i & 1, i >> 1 & 1, i >> 2))
		at += ray * maxf((WIDTH * 0.5 - at.x) / ray.x, 0.0)
		seen = Rect2(at.z, at.y, 0, 0) if i == 0 else seen.expand(Vector2(at.z, at.y))
	return seen.intersects(Rect2(WINDOW.position.x * V - DEPTH * 0.5, WINDOW.position.y * V, WINDOW.size.x * V, WINDOW.size.y * V))


func safe_place(near: Vector3) -> Vector3:
	return nearest_walkable(near) + Vector3.UP


## `side` is the direction this part is seen from, see VoxelMesher.N.
func _add_room_part(made: Array, at: Vector3, side: int) -> void:
	var b := VoxelBody.new()
	b.kind = "stone"
	b.toughness = 1.25
	b.skip_faces = 1 << (side ^ 1)
	b.flat_side = side
	b.picture = made[1]
	b.setup(made[0], V, VoxelBody.Anchor.ROOM)
	b.position = at
	add_body(b)


func _add_blocker(at: Vector3, size: Vector3) -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	block.collision_layer = 1
	block.add_child(shape)
	block.position = at
	add_child(block)


func _add_ceiling_and_garden() -> void:
	_flat_box(Vector3(0, HEIGHT + 0.1, 0), Vector3(WIDTH, 0.2, DEPTH), Color8(250, 244, 230), false)
	# The walls are thin shells, so invisible blocks do the shadow work around the window.
	var x := WIDTH * 0.5 + 0.3
	var z0 := WINDOW.position.x * V - DEPTH * 0.5
	var z1 := z0 + WINDOW.size.x * V
	var y0 := WINDOW.position.y * V
	var y1 := y0 + WINDOW.size.y * V
	_shadow_box(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 6, 1, DEPTH + 60))
	_shadow_box(Vector3(x, y0 * 0.5, 0), Vector3(0.4, y0, DEPTH + 60))
	_shadow_box(Vector3(x, (y1 + HEIGHT + 1) * 0.5, 0), Vector3(0.4, HEIGHT + 1 - y1, DEPTH + 60))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z0 - 30), Vector3(0.4, HEIGHT + 2, 60))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z1 + 30), Vector3(0.4, HEIGHT + 2, 60))
	_shadow_box(Vector3(x, (y0 + y1) * 0.5, 0), Vector3(0.3, 0.36, DEPTH))
	for i in range(1, 4):
		_shadow_box(Vector3(x, (y0 + y1) * 0.5, z0 + (z1 - z0) * i / 4.0), Vector3(0.3, y1 - y0, 0.48))
	# A bit of garden behind the window and the cat flap.
	var tree := VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/plant.vox"), 1.0)
	for at: Vector3 in [Vector3(66, 14, -22), Vector3(78, 20, 6), Vector3(64, 12, 28)]:
		var mi := MeshInstance3D.new()
		mi.mesh = tree
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at
		mi.rotation.y = at.z
		add_child(mi)
	_flat_box(Vector3(74, -2, 0), Vector3(56, 2, 160), Color8(140, 190, 96), false)
	_flat_box(Vector3(108, 40, 0), Vector3(0.4, 180, 320), Color8(176, 220, 246), true)
	var fx := (FLAP.position.x + FLAP.size.x * 0.5) * V - WIDTH * 0.5
	garden_glow = _flat_box(Vector3(fx, 3.6, DEPTH * 0.5 + 2.8), Vector3(11.0, 9.0, 0.1), Color(1.0, 0.95, 0.78), true)
	flap_place = Vector3(fx, 0, DEPTH * 0.5)
	flap = Node3D.new()
	flap.position = Vector3(fx, FLAP.size.y * V, DEPTH * 0.5 + 0.1)
	add_child(flap)
	var g := VoxelGrid.load_vox("res://assets/props/fine/flap.vox")
	var door := MeshInstance3D.new()
	door.mesh = VoxelMesher.whole_mesh(g, V)
	door.material_override = VoxelBody.MATERIAL
	door.position.y = -g.ny * V * 0.5
	door.rotation.y = PI
	flap.add_child(door)
	var frame := MeshInstance3D.new()
	frame.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/flap_frame.vox"), V, Vector3(-28, 0, -3) * V)
	frame.material_override = VoxelBody.MATERIAL
	frame.position = Vector3(fx, 0, DEPTH * 0.5 - 0.1)
	add_child(frame)


var garden_glow: MeshInstance3D
var flap: Node3D
var flap_place := Vector3.ZERO  ## the way out
var _clock: VoxelBody
var _hands: Array[Node3D] = []
var _lamp: VoxelBody
var _lamp_light: OmniLight3D


## Swings open with a gust of wind that clears whatever landed in front of it.
func open_flap() -> void:
	VoxelBody.blast(get_tree(), flap_place + Vector3(0, 1.6, -3.0), 4.2, Vector3(0, 3, -9), false, 9.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.93, 0.7)
	light.light_energy = 0.0
	light.omni_range = 20.0
	light.position = flap_place + Vector3(0, 3.6, -1.2)
	add_child(light)
	var t := create_tween().set_parallel()
	t.tween_property(flap, "rotation:x", -1.9, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(light, "light_energy", 3.5, 1.4)


func _flat_box(at: Vector3, size: Vector3, color: Color, unshaded: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	add_child(mi)
	return mi


func _shadow_box(at: Vector3, size: Vector3) -> void:
	var mi := _flat_box(at, size, Color.BLACK, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _floor_grid(pal: PackedColorArray) -> VoxelGrid:
	const TILE := 27
	var g := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), DEEP)
	for z in NZ:
		var i := g.index(0, 1, z)
		var tz := (z + 9) % TILE
		var row := (z + 9) / TILE
		var rz := (z + 0.5) * V - DEPTH * 0.5 - RUG.z
		for x in NX:
			var tx := (x + 4) % TILE
			var c := GROUT
			var rx := (x + 0.5) * V - WIDTH * 0.5 - RUG.x
			var r := rx * rx + rz * rz
			if r < RUG_SIZE * RUG_SIZE:
				var ring := int(sqrt(r) / 1.35)
				c = [RUG_C, RUG_B, RUG_A][ring % 3]
			elif tx > 1 and tz > 1:
				var column := (x + 4) / TILE
				var worn := (column * 7 + row * 13) % 5 < 2
				if (column + row) % 2 == 0:
					c = TILE_A2 if worn else TILE_A
				else:
					c = TILE_B2 if worn else TILE_B
			g.cells[i] = c
			i += 1
	return g


func _wall_color(along: int, y: int, splash: bool) -> int:
	if y < 8 or (y > 71 and y < 76):
		return TRIM
	if splash and y > 75 and y < 112:
		return SPLASH_LINE if y % 10 == 0 or (along + (y / 10 % 2) * 10) % 20 == 0 else SPLASH
	if y < 72:
		return TRIM if along % 20 < 2 else PANEL
	if y > NY - 9:
		return TRIM
	return PAINT


func _brick(along: int, y: int) -> int:
	return MORTAR if y % 8 == 0 or (along + (y / 8 % 2) * 10) % 20 == 0 else BRICK


func _wall_north_south(pal: PackedColorArray, north: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var inner := 2 if north else 0
	for y in NY:
		var front := g.index(0, y, inner)
		var middle := g.index(0, y, 1)
		var back := g.index(0, y, 2 - inner)
		for x in NX:
			if not north and FLAP.has_point(Vector2i(x, y)):
				continue
			g.cells[front + x] = _wall_color(x, y, north)
			g.cells[middle + x] = _brick(x, y)
			g.cells[back + x] = BACKING
	return g


func _wall_west_east(pal: PackedColorArray, east: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	var frame := WINDOW.grow(6)
	for z in NZ:
		for y in NY:
			var c := _wall_color(z, y, false)
			var i := g.index(0, y, z)
			if east and frame.has_point(Vector2i(z, y)):
				if WINDOW.has_point(Vector2i(z, y)):
					var wz := z - WINDOW.position.x
					var wy := y - WINDOW.position.y
					if wz % 52 < 3 or wy < 3 or wy > WINDOW.size.y - 4 or absi(wy - WINDOW.size.y / 2) < 2:
						g.cells[i + 1] = TRIM
					continue
				c = TRIM
			g.cells[i] = c if east else BACKING
			g.cells[i + 1] = _brick(z, y)
			g.cells[i + 2] = BACKING if east else c
	return g


func _editor_preview() -> void:
	for part in [
		[Vector3(0, -0.15, 0), Vector3(WIDTH, 0.3, DEPTH), COLORS[TILE_A]],
		[Vector3(0, HEIGHT * 0.5, -DEPTH * 0.5 - 0.2), Vector3(WIDTH, HEIGHT, 0.4), COLORS[PAINT]],
		[Vector3(-WIDTH * 0.5 - 0.2, HEIGHT * 0.5, 0), Vector3(0.4, HEIGHT, DEPTH), COLORS[PAINT]]]:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = part[1]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[2]
		mesh.material = mat
		mi.mesh = mesh
		mi.position = part[0]
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
