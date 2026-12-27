@tool
class_name KidsRoom
extends Level
## The room right above the kitchen. Same walls, same window, same garden, one floor higher up:
## see docs/house_plan.jpg. x goes to the east, z to the south.
##
## Builds the shell (floor, walls, window, the landing behind the door) and what cannot be a prop:
## glasses with water in them, a lens, arrows somebody painted with guacamole.

const V := 0.15  ## size of one voxel of the room
const NX := 520  # 78 x 28 x 63 units
const NY := 187
const NZ := 420
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const WINDOW := Rect2i(118, 84, 210, 76)  ## the same as in the kitchen: from z, from y, size z, size y
const DOOR := Rect2i(47, 0, 74, 158)  ## in the west wall: from z, from y, size z, size y
const DOOR_AT := Vector3(-39.0, 0.0, -18.9)  ## the middle of it, on the floor
const CARPET := Vector3(9.0, 0.0, 0.0)
const CARPET_SIZE := Vector2(37.5, 26.4)
const FLOOR_UP := 31.0  ## how much higher this floor is than the one of the kitchen
const BED_TOP := 5.9
const SHELF_TOP := 19.05
const BOOKS_TOP := 20.1
const SILL_TOP := 12.6
const DESK_TOP := 9.0
const DRESSER_TOP := 8.1
const CAGE_TOP := 17.8
const WARDROBE_TOP := 24.0
const HOUSE := Vector3(-34.6, 0.0, 12.5)  ## the doll's house. Its open side looks to the east
const WAKE := Vector3(-34.2, 3.86, 15.0)  ## upstairs in there: his bedroom
const GLASSES: Array[Vector3] = [Vector3(36.6, SILL_TOP, 7.6), Vector3(36.6, SILL_TOP, 4.2), Vector3(36.4, SILL_TOP, 0.4)]
const BEAM := Vector3(3.4, 0.2, -1.6)  ## where the magnifying glass puts the sun

const PLANK_A := 1
const PLANK_B := 2
const PLANK_C := 3
const SEAM := 4
const PAINT := 5
const PAINT2 := 6
const CREAM := 7
const TRIM := 8
const BRICK := 9
const MORTAR := 10
const STAR := 11
const ROSE := 12
const NIGHT := 13
const DEEP := 248
const BACKING := 249
const COLORS := {
	PLANK_A: Color8(206, 162, 112), PLANK_B: Color8(196, 150, 100), PLANK_C: Color8(214, 172, 124), SEAM: Color8(158, 116, 76),
	PAINT: Color8(166, 206, 232), PAINT2: Color8(172, 211, 236), CREAM: Color8(248, 240, 216), TRIM: Color8(250, 248, 242),
	BRICK: Color8(186, 100, 76), MORTAR: Color8(206, 190, 170), STAR: Color8(248, 210, 92), ROSE: Color8(240, 150, 150), NIGHT: Color8(86, 120, 176),
	DEEP: Color8(92, 66, 50), BACKING: Color8(112, 66, 54)}
## Where the arrows are: place, which way the wall looks, how far they are turned (0 points right).
const ARROWS := [
	[Vector3(-28.6, 0.03, 13.4), Vector3.UP, -0.25], [Vector3(-20.4, 0.03, 16.8), Vector3.UP, -0.1], [Vector3(-10.4, 4.7, 18.86), Vector3.FORWARD, PI * 0.5], [Vector3(14.9, 11.4, 31.46), Vector3.FORWARD, PI * 0.5],
	[Vector3(16.6, 21.6, 31.46), Vector3.FORWARD, PI], [Vector3(36.6, SILL_TOP + 0.03, 14.6), Vector3.UP, PI * 0.5], [Vector3(18.6, DESK_TOP + 0.03, -22.4), Vector3.UP, PI], [Vector3(-17.84, 16.0, -28.2), Vector3.RIGHT, PI * 0.5], [Vector3(-38.96, 2.0, -11.4), Vector3.RIGHT, PI]]

var landing: Node3D  ## what is behind the door
var beam: MeshInstance3D
var door: VoxelBody
var west: VoxelBody  ## the wall it is in
var hot_spots: Array[Vector4] = []  ## place, and how wide
var _lens: MeshInstance3D
var _time := 0.0
var _upstairs := []  ## parts of the landing that are not in the scene yet
var _upstairs_task := -1
var _dressed := 0  ## how many things in there are in their place


func _build() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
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
	await _load_models()
	await Loading.wait_for_group(work)
	await Loading.breath(0.20)
	await _add_wall(made[0], Vector3(0, -2 * V, 0), 2, {"rough": 0.42, "shine": 0.35})
	await _add_wall(made[1], Vector3(0, 0, -DEPTH * 0.5 - 1.5 * V), 4)
	await _add_wall(made[2], Vector3(0, 0, DEPTH * 0.5 + 1.5 * V), 5)
	west = await _add_wall(made[3], Vector3(-WIDTH * 0.5 - 1.5 * V, 0, 0), 0)
	await _add_wall(made[4], Vector3(WIDTH * 0.5 + 1.5 * V, 0, 0), 1)
	var town := VoxelGrid.load_vox("res://assets/props/room/carpet.vox").duplicate_grid()
	var rug := await _add_wall([town, VoxelMesher.picture(town, 2)], CARPET + Vector3(0, -V, 0), 2)
	rug.kind = "paper"
	_add_blocker(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 4, 2, DEPTH + 4))
	await _add_ceiling_and_garden()
	await Loading.breath(0.28)
	await build_props()
	for b: VoxelBody in find_children("*", "VoxelBody", true, false):
		b.casts_shadow = b.anchor == VoxelBody.Anchor.LOOSE or _is_in_the_sun(b)
	door = body("Door")
	_make_things_soft()
	_fill_the_glasses()
	_build_lens()
	_paint_arrows()
	await finish_building()
	fat = 1.8  # a hamster is not a cat
	start_walk_map()
	hot_spots = [Vector4(BEAM.x, BEAM.y, BEAM.z, 1.5)]


func _process(delta: float) -> void:
	if beam == null:
		return
	if landing and _dressed < HALLWAY.size():
		_finish_landing()
	_time += delta
	beam.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 7.0))


## On the landing it is the window over the stairs that counts.
func darken(ambient: float) -> void:
	($Light/World as WorldEnvironment).environment.ambient_light_energy = ambient


## No sun: for the place under the bed, and for the inside of a hamster.
func dim(on: bool, how_dark := 0.26) -> void:
	($Light/Sun as Light3D).visible = not on
	var env := ($Light/World as WorldEnvironment).environment
	env.ambient_light_energy = how_dark if on else 0.56


## Reads all the furniture files at the same time, that saves a second of loading.
func _load_models() -> void:
	var names := {}
	for prop: VoxelProp in find_children("*", "VoxelProp", true, false):
		names[prop.model] = true
	await VoxelGrid.load_many(names.keys())


func _make_things_soft() -> void:
	for n: String in ["Bed", "Blanket", "Pillow"]:
		if body(n):
			body(n).surface = "mattress"
			body(n).kind = "paper"


## Nobody hears his steps on the carpet and on the bed.
func is_soft(at: Vector3) -> bool:
	return at.y < 0.6 and absf(at.x - CARPET.x) < CARPET_SIZE.x * 0.5 and absf(at.z - CARPET.z) < CARPET_SIZE.y * 0.5


func safe_place(near: Vector3) -> Vector3:
	return nearest_walkable(near) + Vector3.UP


## Something in here is hot enough to make popcorn.
func is_hot(at: Vector3) -> bool:
	return hot_spots.any(func(h: Vector4) -> bool: return Vector2(at.x - h.x, at.z - h.z).length() < h.w and absf(at.y - h.y) < 2.6)


# --- things made of glass and light -------------------------------------------------------------

static func clear_glass(color := Color(0.80, 0.93, 1.0, 0.20)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.6
	return m


## Three glasses on the window sill. In two of them is what is left of last year.
func _fill_the_glasses() -> void:
	for i in GLASSES.size():
		var stand := Node3D.new()
		stand.position = GLASSES[i]
		stand.name = "Glass%d" % i
		add_child(stand)
		var glass := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 1.02
		tube.bottom_radius = 0.82
		tube.height = 2.5
		tube.radial_segments = 20
		tube.cap_top = false
		glass.mesh = tube
		glass.material_override = clear_glass()
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.position.y = 1.27
		stand.add_child(glass)
		if i == 2:
			var water := MeshInstance3D.new()
			var full := CylinderMesh.new()
			full.top_radius = 0.95
			full.bottom_radius = 0.80
			full.height = 1.75
			full.radial_segments = 20
			water.mesh = full
			water.material_override = clear_glass(Color(0.45, 0.75, 0.95, 0.38))
			water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			water.position.y = 0.95
			stand.add_child(water)
		else:
			var old := MeshInstance3D.new()
			old.name = "Seed"
			old.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/room/dry_seed.vox"), 0.045)
			old.material_override = VoxelBody.MATERIAL
			old.position.y = 2.42
			old.rotation.y = i * 1.3
			stand.add_child(old)
		var paper := MeshInstance3D.new()  # which try this is, and how the others ended
		var note := VoxelGrid.load_vox("res://assets/props/room/glass_label_%d.vox" % (i + 1))
		paper.mesh = VoxelMesher.whole_mesh(note, 0.05, Vector3(-note.nx * 0.5, -note.ny * 0.5, 0) * 0.05)
		paper.material_override = VoxelBody.MATERIAL
		paper.position = Vector3(-0.90, 1.30, 0)
		paper.rotation.y = -PI * 0.5
		stand.add_child(paper)


## The magnifying glass leans on a pile of books. What it makes of the morning sun is on the carpet.
func _build_lens() -> void:
	var stand := body("Magnifier")
	if stand == null:
		return
	var disc := MeshInstance3D.new()
	var round_glass := CylinderMesh.new()
	round_glass.top_radius = 2.0
	round_glass.bottom_radius = 2.0
	round_glass.height = 0.12
	round_glass.radial_segments = 24
	disc.mesh = round_glass
	disc.material_override = clear_glass(Color(0.86, 0.95, 1.0, 0.26))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, 6.16, 0)
	stand.add_child(disc)
	_lens = disc
	beam = MeshInstance3D.new()
	var spot := CylinderMesh.new()
	spot.top_radius = 1.05
	spot.bottom_radius = 1.05
	spot.height = 0.03
	spot.radial_segments = 24
	beam.mesh = spot
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(2.6, 2.2, 1.3)
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = BEAM
	add_child(beam)
	var ray := MeshInstance3D.new()
	var from := stand.global_transform * disc.position
	var cone := CylinderMesh.new()
	cone.top_radius = 1.8
	cone.bottom_radius = 0.9
	cone.height = from.distance_to(BEAM)
	cone.cap_bottom = false
	cone.cap_top = false
	cone.radial_segments = 24
	ray.mesh = cone
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(1.0, 0.92, 0.66, 0.10)
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	haze.cull_mode = BaseMaterial3D.CULL_DISABLED
	ray.material_override = haze
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ray)
	var up := BEAM.direction_to(from)
	var side := up.cross(Vector3.FORWARD).normalized()
	ray.global_transform = Transform3D(Basis(side, up, side.cross(up)), (from + BEAM) * 0.5)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.86, 0.5)
	light.light_energy = 2.4
	light.omni_range = 5.0
	light.position = BEAM + Vector3.UP * 0.8
	add_child(light)


func _paint_arrows() -> void:
	var g := VoxelGrid.load_vox("res://assets/props/room/arrow_guac.vox")
	var mesh := VoxelMesher.whole_mesh(g, 0.082)
	for a: Array in ARROWS:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out: Vector3 = a[1]
		var up := Vector3.FORWARD if absf(out.y) > 0.5 else Vector3.UP
		mi.transform = Transform3D(Basis(up.cross(out), up, out) * Basis(Vector3.BACK, a[2]), a[0])
		add_child(mi)


# --- the shell ------------------------------------------------------------------------------------

func _is_in_the_sun(b: VoxelBody) -> bool:
	var ray := ($Light/Sun as Node3D).global_basis.z
	var size := Vector3(b.grid.nx, b.grid.ny, b.grid.nz) * b.voxel
	var seen := Rect2()
	for i in 8:
		var at := b.global_transform * (b.origin + size * Vector3(i & 1, i >> 1 & 1, i >> 2))
		at += ray * maxf((WIDTH * 0.5 - at.x) / ray.x, 0.0)
		seen = Rect2(at.z, at.y, 0, 0) if i == 0 else seen.expand(Vector2(at.z, at.y))
	return seen.intersects(Rect2(WINDOW.position.x * V - DEPTH * 0.5, WINDOW.position.y * V, WINDOW.size.x * V, WINDOW.size.y * V))


func _add_ceiling_and_garden() -> void:
	_flat_box(Vector3(0, HEIGHT + 0.1, 0), Vector3(WIDTH, 0.2, DEPTH), Color8(250, 228, 226), false)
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
	await _plant_garden()
	_build_landing()


## The garden of the kitchen window, seen from one floor higher up.
func _plant_garden() -> void:
	_flat_box(Vector3(94, 1.0 - FLOOR_UP, 0), Vector3(98, 2, 280), Color8(150, 188, 92), false)
	for hedge: Array in [[-66.0, 44.0, 15.0], [-26.0, 34.0, 20.0], [12.0, 40.0, 17.0], [54.0, 42.0, 22.0], [96.0, 40.0, 16.0]]:
		_flat_box(Vector3(136, float(hedge[2]) * 0.5 - FLOOR_UP, hedge[0]), Vector3(12, hedge[2], hedge[1]), Color8(122, 166, 98), false)
	var down := Vector3.DOWN * FLOOR_UP
	await _add_scenery([["tree_out", Vector3(70, 14.0, -26) + down, 0.27, 0.0], ["tree_out", Vector3(86, 17.0, 27) + down, 0.34, 1.2], ["tree_out", Vector3(112, 14.0, -2) + down, 0.27, 2.0],
		["fence", Vector3(62, 4.6, -22) + down, 0.27, -PI * 0.5], ["fence", Vector3(62, 4.6, 10) + down, 0.27, -PI * 0.5], ["fence", Vector3(62, 4.6, 42) + down, 0.27, -PI * 0.5],
		["fence", Vector3(126, 4.6, -40) + down, 0.27, -PI * 0.5], ["fence", Vector3(126, 4.6, -8) + down, 0.27, -PI * 0.5], ["fence", Vector3(126, 4.6, 24) + down, 0.27, -PI * 0.5]])
	add_sky(self, Vector3(20, 6, 0), 152.0)
	for c: Array in [[Vector3(146, 34, -46), 26.0], [Vector3(147, 46, 26), 36.0], [Vector3(146, 26, 62), 22.0], [Vector3(147, 56, -84), 32.0]]:
		for k in 3:
			_flat_box((c[0] as Vector3) + Vector3(-k * 0.4, k * 3.0 - 3.0, (k - 1) * 7.0), Vector3(2.0, 6.0, float(c[1]) * (1.0 - 0.24 * k)), Color(0.98, 0.99, 1.0), true)


## All of it, from the ground up. Whoever looks through a window only sees a piece.
static func add_sky(parent: Node3D, middle: Vector3, wide: float) -> void:
	var sky := MeshInstance3D.new()
	var blend := Gradient.new()
	blend.colors = PackedColorArray([Color(0.25, 0.50, 0.85), Color(0.36, 0.62, 0.90), Color(0.56, 0.77, 0.93), Color(0.88, 0.90, 0.86)])
	blend.offsets = PackedFloat32Array([0.0, 0.26, 0.42, 0.53])
	var picture := GradientTexture2D.new()
	picture.gradient = blend
	picture.fill_to = Vector2(0, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = picture
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.disable_fog = true
	var dome := SphereMesh.new()
	dome.radius = wide
	dome.height = wide * 2.0
	dome.radial_segments = 48
	dome.rings = 24
	sky.mesh = dome
	sky.material_override = mat
	sky.position = middle
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sky)


## Behind the door. Nobody sees it before that door is broken, so it is made while he is busy in here.
func _build_landing() -> void:
	landing = Node3D.new()
	landing.visible = false
	add_child(landing)
	var list := HouseWalls.upstairs()
	_upstairs.resize(list.size())
	_upstairs_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var g: VoxelGrid = (list[i][0] as Callable).call()
		_upstairs[i] = [g, VoxelMesher.picture(g, list[i][1]), list[i][1], list[i][2]], list.size())


## One part per frame, that does not hurt anybody.
func _finish_landing() -> void:
	if _upstairs_task >= 0:
		if not WorkerThreadPool.is_group_task_completed(_upstairs_task):
			return
		WorkerThreadPool.wait_for_group_task_completion(_upstairs_task)
		_upstairs_task = -1
	if _upstairs.is_empty():
		_dress_landing(HALLWAY[_dressed])
		_dressed += 1
		if _dressed == HALLWAY.size():
			_light_landing()
		return
	var made: Array = _upstairs.pop_back()
	var is_floor: bool = made[2] == 2
	var b := _add_room_part(made, made[3], made[2], {"rough": 0.36, "shine": 0.4} if is_floor and made[0].nz > 100 else {}, 0.15, landing)
	if not is_floor:
		b.collision_layer = 0  # pieces of the door fly through here


## Everything that stands and hangs there: model, size, place, turned by.
const HALLWAY := [["room/door_frame", 0.15, Vector3(HouseWalls.EAST - 0.55, 0, HouseWalls.MIDDLE), -PI * 0.5], ["house/gate", 0.118, Vector3(HouseWalls.WELL, 0, -25.5), PI * 0.5], ["house/banister", 0.12, Vector3(HouseWalls.WELL, 0, -12.9), PI * 0.5],
	["house/console", 0.12, Vector3(-69.0, 0, -8.3), PI], ["house/vase_a", 0.09, Vector3(-72.0, 9.36, -8.4), 0.0], ["house/vase_d", 0.09, Vector3(-68.6, 9.36, -8.2), 0.6], ["house/vase_c", 0.09, Vector3(-66.0, 9.36, -8.6), PI],
	["house/vase_b", 0.09, Vector3(-91.6, 0, -9.2), 0.0], ["fine/photo_sea", 0.13, Vector3(-58.0, 12.4, -31.3), 0.0], ["fine/photo_cat", 0.13, Vector3(-71.0, 13.0, -31.3), 0.0], ["fine/photo_family", 0.13, Vector3(-84.0, 12.6, -31.3), 0.0]]


func _dress_landing(thing: Array) -> void:
	var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % thing[0])
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, thing[1], Vector3(-g.nx * 0.5, 0, 0.0 if String(thing[0]).contains("photo") else -g.nz * 0.5) * float(thing[1]))
	mi.material_override = VoxelBody.MATERIAL
	mi.position = thing[2]
	mi.rotation.y = thing[3]
	landing.add_child(mi)


func _light_landing() -> void:
	const FAR := HouseWalls.WEST
	var mid := (HouseWalls.EAST + FAR) * 0.5
	var wide := HouseWalls.EAST - FAR
	for part: Array in [[Vector3(mid, HEIGHT + 0.1, HouseWalls.MIDDLE), Vector3(wide + 1.0, 0.2, 26.0), Color8(250, 246, 236), false], [Vector3((HouseWalls.WELL + FAR) * 0.5, -6.0, HouseWalls.MIDDLE), Vector3(HouseWalls.WELL - FAR, 0.2, 25.2), Color8(46, 32, 26), false],
		[Vector3(FAR - 5.0, 14.0, HouseWalls.MIDDLE), Vector3(0.2, 40, 40), Color(1.30, 1.06, 0.74), true]]:
		_flat_box(part[0], part[1], part[2], part[3]).reparent(landing)
	_shadow_box(Vector3(mid - 1.0, HEIGHT + 1.0, HouseWalls.MIDDLE), Vector3(wide - 1.5, 1.0, 70.0)).reparent(landing)
	# It is noon, and the sun has just found the window over the stairs.
	for bar: Array in [[Vector3(FAR - 0.2, 14.2, -18.9), Vector3(0.5, 13.8, 0.4)], [Vector3(FAR - 0.2, 11.0, -18.9), Vector3(0.5, 0.4, 9.0)], [Vector3(FAR - 0.2, 16.4, -18.9), Vector3(0.5, 0.4, 9.0)]]:
		_flat_box(bar[0], bar[1], Color8(246, 241, 230), false).reparent(landing)
	var ray := SpotLight3D.new()
	ray.name = "Ray"
	ray.light_color = Color(1.0, 0.80, 0.52)
	ray.light_energy = 17.0
	ray.light_volumetric_fog_energy = 1.0
	ray.spot_range = 190.0
	ray.spot_attenuation = 0.5
	ray.spot_angle = 12.5
	ray.shadow_enabled = true
	ray.shadow_blur = 0.6
	landing.add_child(ray)
	ray.look_at_from_position(Vector3(-160.0, 29.0, -18.9), Vector3(-76.0, 1.0, -18.9))
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color(1.0, 0.86, 0.70)
	lamp.light_energy = 1.3
	lamp.omni_range = 46.0
	lamp.light_volumetric_fog_energy = 0.0
	lamp.position = Vector3(-74, 20, -17)
	landing.add_child(lamp)


func _exit_tree() -> void:
	if _upstairs_task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_upstairs_task)
		_upstairs_task = -1


func _floor_grid(pal: PackedColorArray) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), DEEP)
	for z in NZ:
		var i := g.index(0, 1, z)
		var row := z / 15
		var shift := (row * 53) % 97
		for x in NX:
			var plank := (x + shift) / 97
			var c := SEAM
			if z % 15 > 0 and (x + shift) % 97 > 0:
				var kind_of := (row * 7 + plank * 13) % 5
				c = PLANK_A if kind_of < 2 else (PLANK_B if kind_of < 4 else PLANK_C)
				if (x * 3 + z * 41 + plank * 17) % 61 < 3:
					c = PLANK_B if c != PLANK_B else PLANK_A
			g.cells[i] = c
			i += 1
	return g


## Light blue, with a cream border and stars on it. He is a bit too old for the stars, he says.
func _wall_color(along: int, y: int) -> int:
	if y < 7 or y > NY - 7:
		return TRIM
	if y > 138 and y < 160:
		if y < 141 or y > 157:
			return NIGHT
		var u := along % 34 - 17
		var v := y - 149
		var second := (along / 34) % 3
		if second == 0 and absi(u) + absi(v) < 5 and (absi(u) < 2 or absi(v) < 2 or absi(u) == absi(v)):
			return STAR
		if second == 1 and u * u + v * v < 20:
			return ROSE
		if second == 1 and absi(v + u / 3) < 1 and absi(u) < 8:
			return NIGHT
		if second == 2 and (u * u + v * v < 26 and (u - 3) * (u - 3) + (v - 1) * (v - 1) > 17):
			return STAR
		return CREAM
	return PAINT if (along / 3 * 7 + y / 3 * 13) % 11 < 8 else PAINT2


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
			g.cells[front + x] = _wall_color(x, y)
			g.cells[middle + x] = _brick(x, y)
			g.cells[back + x] = BACKING
	return g


func _wall_west_east(pal: PackedColorArray, east: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	var frame := WINDOW.grow(6)
	for z in NZ:
		for y in NY:
			if not east and DOOR.has_point(Vector2i(z, y)):
				continue
			var c := _wall_color(z, y)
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
		[Vector3(0, -0.15, 0), Vector3(WIDTH, 0.3, DEPTH), COLORS[PLANK_A]],
		[Vector3(CARPET.x, 0.05, CARPET.z), Vector3(CARPET_SIZE.x, 0.2, CARPET_SIZE.y), Color8(126, 178, 96)],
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
