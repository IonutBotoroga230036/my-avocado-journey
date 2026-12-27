@tool
class_name House
extends Level
## Everything between the kid's room and the kitchen, one floor up and one floor down: the landing,
## the bathroom, two flights of stairs and the hall. See docs/house_plan.jpg. Where things are is
## written in HouseWalls, because the last film of chapter 3 needs to know it, too.

const V := HouseWalls.V
const UP := 28.05  ## how high a room is
const STEP := HouseWalls.DOWN / 13.0  ## thirteen steps, with the platform in the middle
const TREAD := 2.5
const SPINE := -18.3  ## the wall between the two flights
const TURN := -111.0  ## where the first flight ends and the second begins
const FOOT := -98.5  ## the end of the last step
const PLATFORM := -STEP * 7.0
const HALL := -HouseWalls.DOWN
const BATH := AABB(Vector3(-120.0, 0.0, -5.4), Vector3(42.0, UP, 30.0))
const LANDING := AABB(Vector3(HouseWalls.WELL, 0.0, HouseWalls.NORTH), Vector3(HouseWalls.EAST - HouseWalls.WELL, UP, 25.2))
const SHAFT := AABB(Vector3(HouseWalls.WEST, HALL, HouseWalls.NORTH), Vector3(HouseWalls.WELL - HouseWalls.WEST, UP + HouseWalls.DOWN, 25.2))
const DOWNSTAIRS := AABB(Vector3(HouseWalls.WELL, HALL, HouseWalls.NORTH), Vector3(HouseWalls.EAST - HouseWalls.WELL, UP, 25.2))
const BATH_DOOR := Rect2i(16, 0, 74, 158)  ## in the south wall of the landing: from x, from y, size x, size y
const BATH_DOOR_AT := Vector3(-88.05, 0.0, -5.85)
const BATH_WINDOW := Rect2i(76, 96, 60, 60)  ## in its west wall: from z, from y, size z, size y
const BROKEN_DOOR := Rect2i(47, 0, 74, 158)

## What the camera must not go through, because there is another room behind it: which axis, where,
## from, to, and doors in it.
const BEHIND := [
	[2, -5.85, Vector3(-120.6, -2.0, 0), Vector3(-77.4, UP + 1.0, 0), Rect2(-93.6, -1.0, 11.1, 24.7)],
	[0, HouseWalls.WELL, Vector3(0, HALL - 1.0, HouseWalls.NORTH - 9.0), Vector3(0, -2.6, SPINE), Rect2()],
	[2, SPINE, Vector3(TURN, HALL - 1.0, 0), Vector3(HouseWalls.WELL, -STEP * 6.0, 0), Rect2()],
	[0, HouseWalls.WEST - 1.6, Vector3(0, HALL - 1.0, -60.0), Vector3(0, UP + 9.0, 40.0), Rect2()]]
const SHELF := 13.44  ## the glass one, under the window in the bathroom
const HINGE := Vector3(-82.5, 0.0, -5.75)  ## the bathroom door hangs here
const LEAF := Vector3(-5.55, 0.0, 0.0)  ## from the hinge to the middle of the door

var tub: VoxelBody
var mirror: Mirror
var truck: Truck
var bath_door: Node3D
var bath_leaf: VoxelBody
var _turning: Tween
var _guard: StaticBody3D
var _daylight: MeshInstance3D
var _sunbeam: SpotLight3D

var _parts := []


func _build() -> void:
	bounds = AABB(Vector3(HouseWalls.WEST, HALL, HouseWalls.NORTH), Vector3(HouseWalls.EAST - HouseWalls.WEST, UP + HouseWalls.DOWN, BATH.end.z - HouseWalls.NORTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var list := _shell()
	_parts.resize(list.size())
	var work := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid = (list[i][0] as Callable).call()
		_parts[i] = [g, VoxelMesher.picture(g, list[i][1])], list.size(), -1, true)
	await _load_models()
	await Loading.wait_for_group(work)
	await Loading.breath(0.20)
	for i in list.size():
		var polish := {}
		if list[i][1] == 2 and _parts[i][0].nz > 70:
			polish = {"rough": 0.36, "shine": 0.4}
		var b := await _add_wall(_parts[i], list[i][2], list[i][1], polish)
		if list[i].size() > 3:
			_open_up(b, list[i][3])
	_build_stairs()
	_close_the_gaps()
	_let_the_sun_in()
	await Loading.breath(0.28)
	await build_props()
	_hang_the_door()
	await finish_building()
	Debris.floors = height_at
	tub = body("Tub")
	Tub.smooth(tub)
	await Loading.breath()
	_hang_the_mirror()
	await Loading.breath()
	_guard_the_stairs()
	_what_is_left_of_chapter_three()


## What, seen from where, where it is, and where one can walk through it.
func _shell() -> Array:
	var door: Array[Rect2i] = [BATH_DOOR]
	var broken: Array[Rect2i] = [BROKEN_DOOR]
	var list := HouseWalls.upstairs(door)
	list[2].append(door)
	list[3].append(broken)
	var up := HouseWalls.palette("up")
	var down := HouseWalls.palette("down")
	var bath := HouseWalls.palette("bath")
	var high := HouseWalls.HIGH
	var wide := roundi(BATH.size.x / V)
	var deep := roundi(BATH.size.z / V)
	var bx := BATH.position.x + BATH.size.x * 0.5
	var bz := BATH.position.z + BATH.size.z * 0.5
	var inner: Array[Rect2i] = [Rect2i(roundi((BATH_DOOR_AT.x - BATH.position.x) / V) - 37, 0, 74, 158)]
	var window: Array[Rect2i] = [BATH_WINDOW]
	var long := roundi(LANDING.size.x / V)
	var mid := LANDING.position.x + LANDING.size.x * 0.5
	var all := roundi((HouseWalls.EAST - HouseWalls.WEST) / V)
	var under := roundi((SPINE - HouseWalls.NORTH) / V)
	list.append_array([
		[func() -> VoxelGrid: return HouseWalls.tiles(bath, wide, deep + 6, 14), 2, Vector3(bx, -2 * V, bz - 3 * V)],
		[func() -> VoxelGrid: return HouseWalls.tiled_wall(bath, wide, high, 4, 113, inner), 4, Vector3(bx, 0, BATH.position.z - 1.5 * V), inner],
		[func() -> VoxelGrid: return HouseWalls.tiled_wall(bath, wide, high, 5, 113), 5, Vector3(bx, 0, BATH.end.z + 1.5 * V)],
		[func() -> VoxelGrid: return HouseWalls.tiled_wall(bath, deep, high, 0, 113, window), 0, Vector3(BATH.position.x - 1.5 * V, 0, bz)],
		[func() -> VoxelGrid: return HouseWalls.tiled_wall(bath, deep, high, 1, 113), 1, Vector3(BATH.end.x + 1.5 * V, 0, bz)],
		# Downstairs
		[func() -> VoxelGrid: return HouseWalls.tiles(down, all, 168, 28), 2, Vector3((HouseWalls.EAST + HouseWalls.WEST) * 0.5, HALL - 2 * V, HouseWalls.MIDDLE)],
		[func() -> VoxelGrid: return HouseWalls.wall(down, long, high, 4), 4, Vector3(mid, HALL, HouseWalls.NORTH - 1.5 * V)],
		[func() -> VoxelGrid: return HouseWalls.wall(down, long, high, 5), 5, Vector3(mid, HALL, HouseWalls.SOUTH + 1.5 * V)],
		[func() -> VoxelGrid: return HouseWalls.wall(down, 168, high, 1), 1, Vector3(HouseWalls.EAST + 1.5 * V, HALL, HouseWalls.MIDDLE)],
		[func() -> VoxelGrid: return HouseWalls.wall(down, under, high, 0), 0, Vector3(HouseWalls.WELL - 1.5 * V, HALL, (SPINE + HouseWalls.NORTH) * 0.5)],
		[func() -> VoxelGrid: return _spine(down), 4, Vector3((HouseWalls.WELL + TURN) * 0.5, HALL, SPINE + 1.5 * V)],
		[func() -> VoxelGrid: return HouseWalls.planks(up, roundi((TURN - HouseWalls.WEST) / V), 168), 2, Vector3((HouseWalls.WEST + TURN) * 0.5, PLATFORM - 2 * V, HouseWalls.MIDDLE)]])
	return list


## Reads all the furniture files at the same time, that saves a second of loading.
func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	await VoxelGrid.load_many(names.keys())


# --- stairs ---------------------------------------------------------------------------------------

## The wall under the first flight. Its upper edge goes down with the steps.
func _spine(pal: PackedColorArray) -> VoxelGrid:
	var long := roundi((HouseWalls.WELL - TURN) / V)
	var high := roundi((HouseWalls.DOWN - STEP) / V) + 2
	var g := HouseWalls.wall(pal, long, high, 4, 60)
	for x in long:
		var n := clampi(int((long - 1 - x) * V / TREAD) + 1, 1, 6)
		var top := roundi((HouseWalls.DOWN - STEP * n) / V) + 2
		for z in 3:
			for y in range(top - 3, high):
				g.cells[g.index(x, y, z)] = 0 if y >= top else HouseWalls.TRIM
	return g


func _build_stairs() -> void:
	var pal := HouseWalls.palette("up")
	var wide := roundi((SPINE - HouseWalls.NORTH) / V)
	var narrow := roundi((HouseWalls.SOUTH - SPINE) / V)
	for i in range(0, 14):
		if i == 13:
			break
		var first := i < 7
		var g := HouseWalls.step(pal, wide if first else narrow, -1 if first else 1)
		var at := Vector3(HouseWalls.WELL - TREAD * (i - 0.5) - 0.025, -STEP * i - 17 * V, (SPINE + HouseWalls.NORTH) * 0.5)
		if not first:
			at = Vector3(TURN + TREAD * (i - 7.5) + 0.025, -STEP * i - 17 * V, (HouseWalls.SOUTH + SPINE) * 0.5)
		if i == 0 or i == 7:
			at.y -= 2 * V  # the floor itself lies on top of this one
		var b := VoxelBody.new()
		b.kind = "wood"
		b.setup(g, V, VoxelBody.Anchor.ROOM)
		b.position = at
		add_body(b)
		# Nobody can get under it.
		var low := at.y - (HALL)
		if low > 0.5:
			_add_blocker(Vector3(at.x, HALL + low * 0.5, at.z), Vector3(TREAD, low, g.nz * V))


## How high the floor is, for the camera and for whoever gets lost.
func height_at(at: Vector3) -> float:
	if not SHAFT.grow(0.1).has_point(Vector3(at.x, 0, at.z)):
		return 0.0 if at.y > -4.0 or not DOWNSTAIRS.grow(0.5).has_point(Vector3(at.x, HALL + 1.0, at.z)) else HALL
	if at.x < TURN:
		return PLATFORM
	if at.z < SPINE:
		return -STEP * clampf(ceilf((HouseWalls.WELL - at.x) / TREAD), 1.0, 6.0)
	if at.x < FOOT:
		return -STEP * clampf(7.0 + ceilf((at.x - TURN) / TREAD), 8.0, 12.0)
	return HALL


func floor_at(at: Vector3) -> float:
	return height_at(at)


func ceiling_at(at: Vector3) -> float:
	return HALL + UP if at.y < -4.0 and at.x > HouseWalls.WELL - 1.0 else UP


func has_inside(at: Vector3) -> bool:
	return [LANDING, SHAFT, DOWNSTAIRS, BATH].any(func(r: AABB) -> bool: return r.grow(0.7).has_point(at))


func back_inside(at: Vector3) -> Vector3:
	var best := Vector3.INF
	for r: AABB in [LANDING, SHAFT, DOWNSTAIRS, BATH]:
		var inner := r.grow(-1.6)
		var p := at.clamp(inner.position, inner.end)
		if best == Vector3.INF or p.distance_squared_to(at) < best.distance_squared_to(at):
			best = p
	best.y = maxf(best.y, height_at(best) + 1.0)
	return best


## Everything between the walls is allowed, and most of what is outside. Only not in the next room.
func keep_camera(at: Vector3, from: Vector3) -> Vector3:
	var far := 1.0
	for wall: Array in BEHIND:
		var axis: int = wall[0]
		var a := from[axis] - float(wall[1])
		var b := at[axis] - float(wall[1])
		if a * b >= 0.0:
			continue
		var k := a / (a - b)
		var hit := from.lerp(at, k)
		var lo: Vector3 = wall[2]
		var hi: Vector3 = wall[3]
		var along := hit.x if axis == 2 else hit.z
		if hit.y < lo.y or hit.y > hi.y or along < (lo.x if axis == 2 else lo.z) or along > (hi.x if axis == 2 else hi.z):
			continue
		if (wall[4] as Rect2).has_point(Vector2(along, hit.y)):
			continue
		far = minf(far, maxf(k - 0.4 / maxf(from.distance_to(at), 0.1), 0.0))
	return from.lerp(at, far)


func pulls_camera() -> bool:
	return true


func safe_place(near: Vector3) -> Vector3:
	var p := back_inside(near)
	return Vector3(p.x, height_at(p) + 1.0, p.z)


# --- the bathroom ------------------------------------------------------------------------------------

func _hang_the_door() -> void:
	bath_door = Node3D.new()
	bath_door.position = HINGE
	add_child(bath_door)
	bath_leaf = make("house/door", LEAF, V, VoxelBody.Anchor.FLOOR, "wood", 0.0, bath_door)
	bath_leaf.unbreakable = true
	bath_leaf.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	bath_door.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# A strip of marble. Some of us get over it, and some of us are very flat.
	_flat_box(BATH_DOOR_AT + Vector3(0, 0.12, 0), Vector3(11.1, 0.24, 1.5), Color8(226, 224, 218), false)
	_add_blocker(BATH_DOOR_AT + Vector3(0, 0.07, 0), Vector3(11.1, 0.34, 1.3))
	# Nobody should see what a wall looks like from the inside.
	var paint := Color8(246, 241, 230)
	for x: float in [-93.68, -82.42]:
		_flat_box(Vector3(x, 11.85, -5.85), Vector3(0.24, 23.7, 1.96), paint, false)
	_flat_box(Vector3(BATH_DOOR_AT.x, 23.8, -5.85), Vector3(11.5, 0.24, 1.96), paint, false)


## 0 is shut. It opens into the bathroom.
func turn_bath_door(angle: float, seconds := 0.0) -> Tween:
	if _turning:
		_turning.kill()
	if seconds <= 0.0:
		_hold_bath_door(angle)
		return null
	_turning = create_tween()
	_turning.tween_method(_hold_bath_door, bath_door.rotation.y, angle, seconds)
	return _turning


func _hold_bath_door(angle: float) -> void:
	bath_door.rotation.y = angle
	bath_leaf.transform = Transform3D(Basis.IDENTITY, LEAF)  # whatever the physics thinks


## As long as there is a fence, nobody falls through the holes in it.
func _guard_the_stairs() -> void:
	_guard = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.5, UP, 25.2)
	_guard.collision_layer = 1
	_guard.add_child(shape)
	_guard.position = Vector3(-95.95, UP * 0.5, HouseWalls.MIDDLE)
	add_child(_guard)


func open_the_stairs() -> void:
	if _guard:
		_guard.queue_free()
		_guard = null


## On the other side of it is the whole world. In here one only sees how bright it is.
func open_front_door(k: float) -> void:
	var door := body("FrontDoor")
	if door == null:
		return
	var at := Vector3(-52.0, HALL + 12.3, HouseWalls.NORTH)
	var hinge := at + Vector3(-6.15, 0, 0.2)
	if _daylight == null:
		_daylight = _flat_box(at + Vector3(0, 0, 0.10), Vector3(12.2, 24.5, 0.1), Color(1.02, 0.97, 0.84), true)
		_sunbeam = SpotLight3D.new()
		_sunbeam.position = at + Vector3(0, 7.0, 0.6)
		_sunbeam.rotation = Vector3(-0.55, PI, 0)
		_sunbeam.light_color = Color(1.0, 0.92, 0.72)
		_sunbeam.spot_range = 42.0
		_sunbeam.spot_angle = 48.0
		_sunbeam.shadow_enabled = true
		_sunbeam.light_volumetric_fog_energy = 2.0
		add_child(_sunbeam)
	_daylight.visible = k > 0.0
	_sunbeam.light_energy = 15.0 * k
	door.global_transform = Transform3D(Basis(Vector3.UP, -1.75 * k), hinge) * Transform3D(Basis.IDENTITY, at - hinge)


func door_handle() -> Vector3:
	return bath_door.global_transform * Vector3(-10.0, 11.3, 1.0)


func _hang_the_mirror() -> void:
	const SIZE := 0.12
	var at := Vector3(-114.4, 17.7, BATH.end.z)
	var frame := VoxelBody.new()
	frame.kind = "glass"
	frame.unbreakable = true
	frame.skip_faces = 1 << 5  # the other camera looks through it from behind
	frame.setup(VoxelGrid.load_vox("res://assets/props/house/mirror.vox").duplicate_grid(), SIZE, VoxelBody.Anchor.BACK, VoxelProp.PIVOT[VoxelBody.Anchor.BACK])
	frame.position = at
	frame.rotation.y = PI
	add_body(frame)
	mirror = Mirror.new(Vector2(86, 74) * SIZE)
	mirror.position = at + Vector3(0, 0, -2.4 * SIZE)
	mirror.rotation.y = PI
	add_child(mirror)
	var world := get_node_or_null("Light/World") as WorldEnvironment
	if world:
		mirror.use_light(world.environment)


## A truck with three wheels, and what used to be a door.
func _what_is_left_of_chapter_three() -> void:
	truck = Truck.park(self)
	truck.act()
	truck.body.global_transform = Transform3D(Basis(Vector3.UP, PI - LandingFilm.SKID) * Basis(Vector3.BACK, 0.10), LandingFilm.HALT + Vector3(4.0, 0, 0))
	var wheel := truck._wheels[3]
	wheel.reparent(self)
	wheel.global_transform = Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(-78.4, 1.66, HouseWalls.NORTH + 1.15))
	var door := VoxelGrid.load_vox("res://assets/props/room/door_room.vox")
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in 7:
		var size := Vector3i(dice.randi_range(18, 36), dice.randi_range(26, 60), door.nz)
		var from := Vector3i(dice.randi_range(0, door.nx - size.x), dice.randi_range(0, door.ny - size.y), 0)
		var part := VoxelGrid.create(size, door.palette)
		for z in size.z:
			for y in size.y:
				for x in size.x:
					var edge := mini(mini(x, size.x - 1 - x), mini(y, size.y - 1 - y))
					if edge > 2 or dice.randf() < 0.30 + 0.24 * edge:
						part.cells[part.index(x, y, z)] = door.cells[door.index(from.x + x, from.y + y, z)]
		var b := VoxelBody.new()
		b.kind = "wood"
		b.setup(part, V, VoxelBody.Anchor.LOOSE, Vector3(0.5, 0.5, 0.5))
		var against := i % 3 == 0
		b.position = Vector3(-42.0 - i * 2.1, 0.75 if not against else 3.4, [-29.6, -13.4, -25.0, -8.2, -22.6, -11.0, -30.0][i])
		b.basis = Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, -PI * 0.5)
		if against:
			b.basis = Basis(Vector3.UP, 0.0 if b.position.z < HouseWalls.MIDDLE else PI) * Basis(Vector3.BACK, dice.randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, -0.25)
		add_body(b)
		b.finish_job()


# --- what nobody looks at ----------------------------------------------------------------------------

func _close_the_gaps() -> void:
	var white := Color8(250, 246, 236)
	var mid := LANDING.position.x + LANDING.size.x * 0.5
	var whole := (HouseWalls.EAST + HouseWalls.WEST) * 0.5
	var wide := HouseWalls.EAST - HouseWalls.WEST
	var bath := BATH.get_center()
	for part: Array in [[Vector3(whole, UP + 0.1, HouseWalls.MIDDLE), Vector3(wide + 1.0, 0.2, 26.0)], [Vector3(bath.x, UP + 0.1, bath.z), Vector3(43.0, 0.2, 31.0)], [Vector3(mid, HALL + UP + 0.1, HouseWalls.MIDDLE), Vector3(56.6, 0.2, 25.2)],
		[Vector3(HouseWalls.WELL - 0.05, -1.65, (HouseWalls.SOUTH + SPINE) * 0.5), Vector3(0.1, 2.7, 12.0)]]:
		_flat_box(part[0], part[1], white, false)
	_flat_box(Vector3(HouseWalls.WELL - 0.1, HALL + UP * 0.5, SPINE + 0.1), Vector3(0.9, UP, 0.9), white, false)  # the corner post under the stairs
	_add_blocker(Vector3(whole, UP + 1.0, 0.0), Vector3(wide + 6.0, 2, 70))
	_add_blocker(Vector3(mid, -1.65, HouseWalls.MIDDLE), Vector3(56.5, 2.7, 25.2))
	_add_blocker(Vector3((HouseWalls.WEST + TURN) * 0.5, PLATFORM - 1.3, HouseWalls.MIDDLE), Vector3(TURN - HouseWalls.WEST, 2.0, 25.2))
	_add_blocker(Vector3(bath.x, -1.3, bath.z), Vector3(42.0, 2.0, 31.0))
	_add_blocker(Vector3(whole, HALL - 1.3, HouseWalls.MIDDLE), Vector3(wide, 2.0, 25.2))
	# Through the broken door one can still see a bit of the kid's room. Nobody goes back in there.
	for part: Array in [[Vector3(-29.0, -0.15, -18.9), Vector3(21.0, 0.3, 26.0), Color8(206, 162, 112)], [Vector3(-18.6, 14.0, -18.9), Vector3(0.4, 28.0, 26.0), Color8(170, 209, 234)], [Vector3(-29.0, 14.0, -31.6), Vector3(21.0, 28.0, 0.2), Color8(170, 209, 234)],
		[Vector3(-29.0, 14.0, -6.0), Vector3(21.0, 28.0, 0.2), Color8(170, 209, 234)], [Vector3(-29.0, UP + 0.1, -18.9), Vector3(21.0, 0.2, 26.0), white]]:
		_flat_box(part[0], part[1], part[2], false)
	_add_blocker(Vector3(-38.6, 14.0, HouseWalls.MIDDLE), Vector3(0.8, 28.0, 25.2))


## It is afternoon now, and the sun has moved to the west. It only gets in through the windows.
func _let_the_sun_in() -> void:
	var x := HouseWalls.WEST - 0.8
	var north := HouseWalls.NORTH
	# Around the window over the stairs...
	var z0 := north + HouseWalls.WINDOW.position.x * V
	var z1 := z0 + HouseWalls.WINDOW.size.x * V
	var y0 := HALL + HouseWalls.WINDOW.position.y * V
	var y1 := y0 + HouseWalls.WINDOW.size.y * V
	for box: Array in [[y0, y1, -90.0, z0], [y0, y1, z1, BATH.position.z - 0.6], [HALL - 2.0, y0, -90.0, BATH.position.z - 0.6], [y1, UP + 2.0, -90.0, BATH.position.z - 0.6]]:
		_shadow_box(Vector3(x, (box[0] + box[1]) * 0.5, (box[2] + box[3]) * 0.5), Vector3(0.4, box[1] - box[0], box[3] - box[2]))
	# ...and the one in the bathroom.
	x = BATH.position.x - 0.8
	z0 = BATH.position.z + BATH_WINDOW.position.x * V
	z1 = z0 + BATH_WINDOW.size.x * V
	y0 = BATH_WINDOW.position.y * V
	y1 = y0 + BATH_WINDOW.size.y * V
	for box: Array in [[y0, y1, BATH.position.z - 1.0, z0], [y0, y1, z1, 90.0], [HALL - 2.0, y0, BATH.position.z - 1.0, 90.0], [y1, UP + 2.0, BATH.position.z - 1.0, 90.0]]:
		_shadow_box(Vector3(x, (box[0] + box[1]) * 0.5, (box[2] + box[3]) * 0.5), Vector3(0.4, box[1] - box[0], box[3] - box[2]))
	_shadow_box(Vector3(-80, UP + 1.0, 0), Vector3(100, 1.0, 180))
	# The windows themselves, and what is bright behind them.
	for w: Array in [[Vector3(HouseWalls.WEST - 0.2, HALL + (HouseWalls.WINDOW.position.y + HouseWalls.WINDOW.size.y * 0.5) * V, HouseWalls.MIDDLE), Vector2(HouseWalls.WINDOW.size) * V],
		[Vector3(BATH.position.x - 0.2, (BATH_WINDOW.position.y + BATH_WINDOW.size.y * 0.5) * V, BATH.position.z + (BATH_WINDOW.position.x + BATH_WINDOW.size.x * 0.5) * V), Vector2(BATH_WINDOW.size) * V]]:
		var at: Vector3 = w[0]
		var size: Vector2 = w[1]
		_flat_box(at - Vector3(4.6, 0, 0), Vector3(0.2, size.y + 12.0, size.x + 12.0), Color(1.30, 1.06, 0.74), true)
		_flat_box(at, Vector3(0.5, size.y, 0.4), Color8(246, 241, 230), false)
		for y: float in [-0.25, 0.12]:
			_flat_box(at + Vector3.UP * size.y * y, Vector3(0.5, 0.4, size.x), Color8(246, 241, 230), false)


func _editor_preview() -> void:
	for r: AABB in [LANDING, BATH, DOWNSTAIRS, SHAFT]:
		var floor_mesh := _flat_box(r.position + Vector3(r.size.x * 0.5, -0.1, r.size.z * 0.5), Vector3(r.size.x, 0.2, r.size.z), Color8(206, 182, 152), false)
		floor_mesh.name = "PreviewFloor"
