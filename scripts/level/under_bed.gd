@tool
class_name UnderBed
extends Level
## Losing is a place. In the kid's room it is this one: under the bed.
##
## The hamster found out that he does not taste of breakfast and left him with everything else it is
## saving for later. The way out is where the light comes in.

signal left  ## he found it

const AT := Vector3(0, 0, -480)  ## far away from the room
const V := 0.15
const NX := 196  # 29 x 3.6 x 10.5 units
const NY := 24
const NZ := 70
const START := Vector3(-10.6, 0.05, 0.6)
const DOOR := 13.0  ## from here on he is outside
const SOCK := Vector3(-4.6, 0, -2.0)
const LIME := Vector3(3.4, 0.9, -3.4)

const COLORS := {1: Color8(206, 162, 112), 2: Color8(196, 150, 100), 3: Color8(158, 116, 76), 4: Color8(166, 206, 232), 5: Color8(172, 211, 236), 6: Color8(250, 248, 242),
	7: Color8(70, 106, 174), 8: Color8(58, 90, 152), 9: Color8(250, 212, 92), 10: Color8(188, 136, 84), 11: Color8(170, 120, 74), 12: Color8(238, 236, 232), 248: Color8(92, 66, 50)}
## What it has collected. Model, place, turn, voxel size, sound, surface.
const HOARD := [
	["fine/dust_bunny", Vector3(-13.0, 0, -4.0), 0.5, 0.10, "paper", "soft"], ["fine/dust_bunny", Vector3(8.4, 0, -4.2), 2.1, 0.085, "paper", "soft"], ["fine/dust_bunny", Vector3(-8.2, 0, 3.6), 1.2, 0.07, "paper", "soft"],
	["room/tooth", Vector3(-1.6, 0, 2.6), 0.4, 0.05, "glass", ""], ["fine/puzzle", Vector3(1.0, 0, 0.6), 0.6, 0.12, "paper", ""], ["fine/battery", Vector3(5.6, 0, 1.6), 1.2, 0.11, "metal", ""],
	["fine/toy_brick", Vector3(-6.4, 0, -4.2), -0.3, 0.09, "wood", ""], ["room/crayon_red", Vector3(7.6, 0, -1.2), 0.5, 0.075, "wood", ""], ["fine/bottle_cap", Vector3(-2.6, 0, -4.4), 0.2, 0.12, "metal", ""], ["fine/hair_tie", Vector3(10.4, 0, 2.6), 0.0, 0.11, "paper", "soft"],
	["room/coin", Vector3(2.4, 0, -4.4), 0.0, 0.05, "metal", ""], ["room/coin", Vector3(2.9, 0.2, -4.2), 0.6, 0.05, "metal", ""]]

var hero: Avocado
var active := false
var sock: VoxelBody

var _bunnies: Array[VoxelBody] = []
var _time := 0.0


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-NX * V * 0.5, 0, -NZ * V * 0.5), Vector3(NX, NY, NZ) * V)
	if Engine.is_editor_hint():
		return
	var pal := VoxelGrid.make_palette(COLORS)
	var boards := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	boards.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), 248)
	for z in NZ:
		for x in NX:
			var row := z / 15
			var shift := (row * 53) % 97
			boards.cells[boards.index(x, 1, z)] = 3 if z % 15 == 0 or (x + shift) % 97 == 0 else (1 if hash(Vector2i(row, (x + shift) / 97)) % 3 else 2)
	var slats := VoxelGrid.create(Vector3i(NX, 3, NZ), pal)  # and the mattress on top of them
	for z in NZ:
		for x in NX:
			if x % 26 < 17:
				slats.cells[slats.index(x, 0, z)] = 10 if hash(Vector2i(x / 26, z / 9)) % 3 else 11
				slats.cells[slats.index(x, 1, z)] = 10
			slats.cells[slats.index(x, 2, z)] = 12
	var back := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var quilt := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	for y in NY:
		for x in NX:
			for z in 3:
				back.cells[back.index(x, y, z)] = 6 if y < 7 else (4 if hash(Vector2i(x / 3, y / 3)) % 4 else 5)
			var hem := 6 + int(1.6 * sin(x * 0.21) + 1.2 * sin(x * 0.087))
			if x > NX - 26:
				hem += (x - NX + 26) * 2  # somebody pulled it up in this corner
			var fold := clampi(1 + int(1.4 * sin(x * 0.21)), 0, 2)
			if y >= hem:
				var u := x % 44 - 22
				var v := y - 15
				quilt.cells[quilt.index(x, y, fold)] = 9 if absi(u) + absi(v) < 5 and x % 88 < 44 else (8 if (x + y) % 7 == 0 else 7)
	var leg := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	leg.fill_box(Vector3i.ZERO, Vector3i(3, NY, NZ), 6)
	for part: Array in [[boards, Vector3(0, -2 * V, 0), 2], [slats, Vector3(0, NY * V, 0), 3], [back, Vector3(0, 0, -NZ * V * 0.5 - 1.5 * V), 4], [quilt, Vector3(0, 0, NZ * V * 0.5 + 1.5 * V), 5], [leg, Vector3(-NX * V * 0.5 - 1.5 * V, 0, 0), 0]]:
		_add_room_part([part[0], VoxelMesher.picture(part[0], part[2])], part[1], part[2])
	_add_blocker(Vector3(0, NY * V + 3.0, 0), Vector3(NX * V + 6.0, 5.6, NZ * V + 4.0))
	_add_blocker(Vector3(-1.6, NY * V * 0.5, NZ * V * 0.5 + 0.8), Vector3(NX * V - 3.2, NY * V, 0.8))
	for thing: Array in HOARD:
		var b := make(thing[0], thing[1], thing[3], VoxelBody.Anchor.FLOOR, thing[4], thing[2])
		b.surface = thing[5]
		if thing[0] == "fine/dust_bunny":
			_bunnies.append(b)
	for i in 14:  # breakfast, for later
		var a := i * 2.4
		make("room/sunflower", Vector3(-1.0 + cos(a) * 0.16 * i, 0.05, -1.0 + sin(a) * 0.12 * i), 0.05, VoxelBody.Anchor.FLOOR, "wood", a).rotation.x = 1.4
	sock = make("fine/sock", SOCK, 0.105, VoxelBody.Anchor.FLOOR, "paper", 1.9)
	sock.surface = "soft"
	sock.unbreakable = true
	_let_light_in()
	finish_building()
	visible = false


func _let_light_in() -> void:
	_flat_box(Vector3(0, 2.0, NZ * V * 0.5 + 5.0), Vector3(NX * V + 14, 9, 0.2), Color(1.0, 0.93, 0.76), true)
	_flat_box(Vector3(0, -0.2, NZ * V * 0.5 + 3.0), Vector3(NX * V + 14, 0.2, 5.4), Color(0.86, 0.72, 0.52), true)
	_flat_box(Vector3(NX * V * 0.5 + 5.0, 2.0, 0), Vector3(0.2, 9, NZ * V + 12), Color(1.0, 0.93, 0.76), true)
	_flat_box(Vector3(NX * V * 0.5 + 3.0, -0.2, 0), Vector3(6.0, 0.2, NZ * V + 8), Color(0.86, 0.72, 0.52), true)
	_shadow_box(Vector3(-1.6, NY * V * 0.62, NZ * V * 0.5 + 0.3), Vector3(NX * V - 3.2, NY * V * 0.66, 0.3))
	for x: float in [-9.0, 0.0, 9.0]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 1.5, NZ * V * 0.5 + 4.6)
		l.rotation = Vector3(-0.12, 0, 0)
		l.light_color = Color(1.0, 0.90, 0.70)
		l.light_energy = 24.0
		l.spot_range = 16.0
		l.spot_angle = 54.0
		l.shadow_enabled = true
		l.light_volumetric_fog_energy = 2.6
		add_child(l)
	for x: float in [-11.0, -5.0, 1.0, 7.0]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, 1.1, 2.6)
		glow.light_color = Color(0.72, 0.80, 1.0)  # the sun comes through the blanket
		glow.light_energy = 1.1
		glow.light_specular = 0.2
		glow.omni_range = 7.5
		glow.light_volumetric_fog_energy = 0.3
		add_child(glow)
	var way_out := OmniLight3D.new()
	way_out.position = Vector3(DOOR + 0.4, 1.8, 1.0)
	way_out.light_color = Color(1.0, 0.92, 0.72)
	way_out.light_energy = 3.2
	way_out.omni_range = 10.0
	add_child(way_out)


func safe_place(_near: Vector3) -> Vector3:
	return AT + START


func is_soft(_at: Vector3) -> bool:
	return false


func enter(who: Avocado) -> void:
	hero = who
	active = true
	visible = true
	hero.place(AT + START, -PI * 0.5)


## Dust bunnies are very shy.
func _process(delta: float) -> void:
	if not active or Engine.is_editor_hint():
		return
	_time += delta
	var at := hero.global_position - AT
	for i in _bunnies.size():
		var b := _bunnies[i]
		if not is_instance_valid(b):
			continue
		var away := (b.position - at) * Vector3(1, 0, 1)
		var near := away.length() < 3.4
		for mi: MeshInstance3D in b._meshes.values():
			mi.position.y = absf(sin(_time * (11.0 if near else 2.2) + i)) * (0.5 if near else 0.04)
		if near:
			b.position = (b.position + away.normalized() * delta * 5.0).clamp(Vector3(-13.4, 0, -4.4), Vector3(12.0, 0, 4.0))
	if at.x > DOOR:
		active = false
		left.emit()
