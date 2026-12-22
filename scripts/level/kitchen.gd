@tool
class_name Kitchen
extends Level
## The arena. Builds the room itself (floor and walls with craters) and everything that
## belongs to it: window, garden, lamp, cat flap.

const V := 0.24  ## size of one voxel
const S := V / 0.15  ## how much bigger than the first version of this room
const NX := 188  ## room size in voxels: 45 x 19 x 35 units
const NY := 80
const NZ := 148
const WIDTH := NX * V
const HEIGHT := NY * V
const DEPTH := NZ * V
const WINDOW := Rect2i(29, 32, 90, 40)  ## opening in the east wall: from z, from y, size z, size y
const FLAP := Rect2i(116, 0, 22, 24)  ## cat flap in the south wall: from x, from y, size x, size y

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
const DEEP := 248
const BACKING := 249

const COLORS := {
	TILE_A: Color8(222, 210, 190), TILE_A2: Color8(212, 198, 176), TILE_B: Color8(118, 148, 156), TILE_B2: Color8(108, 136, 146),
	GROUT: Color8(150, 142, 130), PAINT: Color8(252, 220, 164), PANEL: Color8(240, 234, 220), TRIM: Color8(250, 248, 242),
	BRICK: Color8(186, 100, 76), MORTAR: Color8(206, 190, 170), SPLASH: Color8(238, 242, 240), SPLASH_LINE: Color8(176, 206, 204),
	DEEP: Color8(74, 62, 56), BACKING: Color8(112, 66, 54)}

## Where the cat likes to sit and push things down from. Tops of counters, table and sideboard.
## Name, middle of the top, and how far from the middle it may sit.
const PERCHES := [
	["CounterDrawers", Vector3(-10.1, 8.64, -14.2), Vector3(1.6, 0, 1.0)],
	["Oven", Vector3(7.2, 8.64, -14.2), Vector3(1.6, 0, 1.0)],
	["CounterSink", Vector3(-1.4, 8.64, -14.2), Vector3(3.0, 0, 1.0)],
	["Table", Vector3(1.3, 7.2, 1.6), Vector3(4.6, 0, 2.2)]]


func _ready() -> void:
	bounds = AABB(Vector3(-WIDTH * 0.5, 0, -DEPTH * 0.5), Vector3(WIDTH, HEIGHT, DEPTH))
	if Engine.is_editor_hint():
		_editor_preview()
		return
	var pal := VoxelGrid.make_palette(COLORS)
	_add_room_part(_floor_grid(pal), Vector3(0, -2 * V, 0), 1 << 3)
	_add_room_part(_wall_north_south(pal, true), Vector3(0, 0, -DEPTH * 0.5 - 1.5 * V), 1 << 5)
	_add_room_part(_wall_north_south(pal, false), Vector3(0, 0, DEPTH * 0.5 + 1.5 * V), 1 << 4)
	_add_room_part(_wall_west_east(pal, false), Vector3(-WIDTH * 0.5 - 1.5 * V, 0, 0), 1 << 1)
	_add_room_part(_wall_west_east(pal, true), Vector3(WIDTH * 0.5 + 1.5 * V, 0, 0), 1 << 0)
	_add_blocker(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 4, 2, DEPTH + 4))
	_add_ceiling_and_garden()
	build_props()
	_lamp = body("Lamp")
	if _lamp:
		_lamp_light = OmniLight3D.new()
		_lamp_light.light_color = Color(1.0, 0.82, 0.55)
		_lamp_light.light_energy = 1.8
		_lamp_light.omni_range = 9.0 * S
		_lamp_light.position.y = -4.6 * S
		_lamp.add_child(_lamp_light)
	finish_building()
	start_walk_map()


func _on_damaged(b: VoxelBody, lost: int) -> void:
	super(b, lost)
	if b == _lamp and _lamp_light and b.count < b.start_count - 6:
		_lamp_light.queue_free()
		_lamp_light = null


func safe_place(near: Vector3) -> Vector3:
	return nearest_walkable(near) + Vector3.UP


func _add_room_part(g: VoxelGrid, at: Vector3, skip: int) -> void:
	var b := VoxelBody.new()
	b.kind = "stone"
	b.toughness = 1.25
	b.skip_faces = skip
	b.setup(g, V, VoxelBody.Anchor.ROOM)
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
	_shadow_box(Vector3(0, HEIGHT + 1.0, 0), Vector3(WIDTH + 6, 1, DEPTH + 6))
	_shadow_box(Vector3(x, y0 * 0.5, 0), Vector3(0.4, y0, DEPTH + 6))
	_shadow_box(Vector3(x, (y1 + HEIGHT + 1) * 0.5, 0), Vector3(0.4, HEIGHT + 1 - y1, DEPTH + 6))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z0 - 7), Vector3(0.4, HEIGHT + 2, 14))
	_shadow_box(Vector3(x, HEIGHT * 0.5, z1 + 7), Vector3(0.4, HEIGHT + 2, 14))
	_shadow_box(Vector3(x, (y0 + y1) * 0.5, 0), Vector3(0.3, 0.36, DEPTH))
	for i in range(1, 4):
		_shadow_box(Vector3(x, (y0 + y1) * 0.5, z0 + i * 22.5 * V), Vector3(0.3, y1 - y0, 0.48))
	# A bit of garden behind the window and the cat flap.
	var tree := VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/plant.vox"), 0.42 * S)
	for at: Vector3 in [Vector3(27, 6, -9) * S, Vector3(31, 8, 3) * S, Vector3(26, 5, 12) * S]:
		var mi := MeshInstance3D.new()
		mi.mesh = tree
		mi.material_override = VoxelBody.MATERIAL
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = at
		mi.rotation.y = at.z
		add_child(mi)
	_flat_box(Vector3(30, -1, 0) * S, Vector3(30, 1, 60) * S, Color8(140, 190, 96), false)
	_flat_box(Vector3(46, 14, 0) * S, Vector3(0.2, 60, 110) * S, Color8(176, 220, 246), true)
	var fx := (FLAP.position.x + FLAP.size.x * 0.5) * V - WIDTH * 0.5
	garden_glow = _flat_box(Vector3(fx, 1.8 * S, DEPTH * 0.5 + 1.4 * S), Vector3(5.4 * S, 4.4 * S, 0.1), Color(1.0, 0.95, 0.78), true)
	flap_place = Vector3(fx, 0, DEPTH * 0.5)
	flap = Node3D.new()
	flap.position = Vector3(fx, FLAP.size.y * V, DEPTH * 0.5 + 0.1)
	add_child(flap)
	var g := VoxelGrid.load_vox("res://assets/props/flap.vox")
	var door := MeshInstance3D.new()
	door.mesh = VoxelMesher.whole_mesh(g, V)
	door.material_override = VoxelBody.MATERIAL
	door.position.y = -g.ny * V * 0.5
	door.rotation.y = PI
	flap.add_child(door)
	var frame := MeshInstance3D.new()
	frame.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/flap_frame.vox"), V, Vector3(-14, 0, -1.5) * V)
	frame.material_override = VoxelBody.MATERIAL
	frame.position = Vector3(fx, 0, DEPTH * 0.5 - 0.1)
	add_child(frame)


var garden_glow: MeshInstance3D
var flap: Node3D
var flap_place := Vector3.ZERO  ## the way out
var _lamp: VoxelBody
var _lamp_light: OmniLight3D


## Swings open with a gust of wind that clears whatever landed in front of it.
func open_flap() -> void:
	VoxelBody.blast(get_tree(), flap_place + Vector3(0, 1.4, -2.4), 3.4, Vector3(0, 3, -9), false, 9.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.93, 0.7)
	light.light_energy = 0.0
	light.omni_range = 9.0 * S
	light.position = flap_place + Vector3(0, 1.8, -0.6) * S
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
	var g := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	g.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), DEEP)
	for z in NZ:
		var i := g.index(0, 1, z)
		for x in NX:
			var tx := (x + 2) % 12
			var tz := (z + 4) % 12
			var c := GROUT
			if tx != 0 and tz != 0:
				var a := ((x + 2) / 12 + (z + 4) / 12) % 2 == 0
				var worn := ((x + 2) / 12 * 7 + (z + 4) / 12 * 13) % 5 < 2
				c = (TILE_A2 if worn else TILE_A) if a else (TILE_B2 if worn else TILE_B)
			g.cells[i] = c
			i += 1
	return g


func _wall_color(along: int, y: int, splash: bool) -> int:
	if y < 4 or y == 36 or y == 37:
		return TRIM
	if splash and y > 37 and y < 54:
		return SPLASH_LINE if y % 5 == 0 or (along + (y / 5 % 2) * 5) % 10 == 0 else SPLASH
	if y < 36:
		return TRIM if along % 10 == 0 else PANEL
	if y > NY - 5:
		return TRIM
	return PAINT


func _brick(along: int, y: int) -> int:
	return MORTAR if y % 4 == 0 or (along + (y / 4 % 2) * 5) % 10 == 0 else BRICK


func _wall_north_south(pal: PackedColorArray, north: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var layers := [BACKING, 0, 0] if north else [0, 0, BACKING]
	for y in NY:
		for x in NX:
			if not north and FLAP.has_point(Vector2i(x, y)):
				continue
			g.cells[g.index(x, y, 0)] = BACKING if layers[0] else _wall_color(x, y, false)
			g.cells[g.index(x, y, 1)] = _brick(x, y)
			g.cells[g.index(x, y, 2)] = BACKING if layers[2] else _wall_color(x, y, north)
	return g


func _wall_west_east(pal: PackedColorArray, east: bool) -> VoxelGrid:
	var g := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	for z in NZ:
		for y in NY:
			var c := _wall_color(z, y, false)
			if east:
				if WINDOW.has_point(Vector2i(z, y)):
					var wz := z - WINDOW.position.x
					var wy := y - WINDOW.position.y
					if wz % 22 in [0, 1] or wy in [0, 1, WINDOW.size.y - 1, WINDOW.size.y - 2, WINDOW.size.y / 2]:
						g.cells[g.index(1, y, z)] = TRIM
					continue
				if WINDOW.grow(3).has_point(Vector2i(z, y)):
					c = TRIM
			g.cells[g.index(0, y, z)] = c if east else BACKING
			g.cells[g.index(1, y, z)] = _brick(z, y)
			g.cells[g.index(2, y, z)] = BACKING if east else c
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
