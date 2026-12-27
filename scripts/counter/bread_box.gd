@tool
class_name BreadBox
extends Level
## Losing is a place. In chapter 5 it is the bread bin: too brown for the salad, but still good for
## something. It is dark in here, it smells of last week, and the lid does not close properly.

signal left

const AT := Vector3(0, 0, -560)  ## far away from everything
const V := 0.2
const NX := 140  # 28 x 12 x 12 units, as big as it looks from the outside
const NY := 60
const NZ := 60
const START := Vector3(-11.0, 0.4, 1.4)
const BANANA_AT := Vector3(-5.4, 0.0, -3.4)
const GAP := 8.7  ## how high the way out is
const COLORS := {1: Color8(232, 222, 202), 2: Color8(220, 208, 184), 3: Color8(196, 180, 150), 4: Color8(214, 158, 88), 5: Color8(178, 118, 58), 6: Color8(236, 196, 132), 7: Color8(150, 96, 48), 8: Color8(176, 62, 48), UNDER: Color8(120, 104, 84)}
const UNDER := 248

var hero: Avocado
var active := false
var banana: VoxelBody

var _time := 0.0
var _lid: Node3D
var _beam: SpotLight3D


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-NX * V * 0.5, 0, -NZ * V * 0.5), Vector3(NX, NY, NZ) * V)
	if Engine.is_editor_hint():
		return
	var pal := VoxelGrid.make_palette(COLORS)
	var ground := VoxelGrid.create(Vector3i(NX, 3, NZ), pal)
	var roof := VoxelGrid.create(Vector3i(NX, 3, NZ), pal)
	for z in NZ:
		for x in NX:
			var r := hash(Vector2i(x, z)) % 40
			ground.cells[ground.index(x, 0, z)] = UNDER
			ground.cells[ground.index(x, 1, z)] = 2
			ground.cells[ground.index(x, 2, z)] = 4 if r < 3 else (5 if r == 4 else (6 if r == 5 else (2 if r < 12 else 1)))
			for y in 3:
				roof.cells[roof.index(x, y, z)] = 1 if r > 6 else 2
	var back := VoxelGrid.create(Vector3i(NX, NY, 2), pal)
	var front := VoxelGrid.create(Vector3i(NX, NY, 2), pal)
	for y in NY:
		for x in NX:
			var c := 3 if x % 35 == 0 else (1 if hash(Vector2i(x / 3, y / 3)) % 7 > 1 else 2)
			if y < 3 + hash(Vector2i(x, 5)) % 3:
				c = 6
			for z in 2:
				back.cells[back.index(x, y, z)] = c
				front.cells[front.index(x, y, z)] = c
	var side := VoxelGrid.create(Vector3i(2, NY, NZ), pal)
	for z in NZ:
		for y in NY:
			for x in 2:
				side.cells[side.index(x, y, z)] = 1 if hash(Vector2i(z / 3, y / 3)) % 7 > 1 else 2
	var end := side.duplicate_grid()
	end.fill_box(Vector3i(0, roundi(GAP / V), 8), Vector3i(2, NY - 2, NZ - 8), 0)
	for part: Array in [[ground, Vector3(0, -2 * V, 0), 2], [roof, Vector3(0, NY * V, 0), 3], [back, Vector3(0, 0, -NZ * V * 0.5 - V), 4], [front, Vector3(0, 0, NZ * V * 0.5 + V), 5], [side, Vector3(-NX * V * 0.5 - V, 0, 0), 0]]:
		_add_room_part([part[0], VoxelMesher.picture(part[0], part[2])], part[1], part[2], {}, V)
	var last := _add_room_part([end, VoxelMesher.picture(end, 1)], Vector3(NX * V * 0.5 + V, 0, 0), 1, {}, V)
	var hole: Array[Rect2i] = [Rect2i(8, roundi(GAP / V), NZ - 16, NY - 2 - roundi(GAP / V))]
	_open_up(last, hole)
	_add_blocker(Vector3(0, NY * V + 1.2, 0), Vector3(NX * V + 8.0, 1.6, NZ * V + 4.0))
	# The staircase. Nobody has cleaned in here for a while.
	for i in 3:
		_slice(Vector3(1.2, i * 1.0, 1.0), 0.3 * i)
	for i in 6:
		_slice(Vector3(6.4, i * 0.98, -1.6 if i % 2 else -1.0), 0.25 * i + 0.4)
	_loaf(Vector3(11.0, 0.0, 0.4))
	for c: Array in [[Vector3(-9.4, 0, -4.0), 0.9], [Vector3(-2.0, 0, 4.2), 2.2], [Vector3(3.8, 0, 4.4), 0.2]]:
		make("counter/crust", c[0], 0.11, VoxelBody.Anchor.FLOOR, "paper", c[1])
	banana = make("counter/banana", BANANA_AT, 0.115, VoxelBody.Anchor.FLOOR, "plant", -0.72)
	banana.unbreakable = true
	_hang_the_lid()
	_let_light_in()
	finish_building()
	visible = false


func _slice(at: Vector3, yaw: float) -> void:
	var g := VoxelGrid.create(Vector3i(26, 5, 26), VoxelGrid.make_palette(COLORS))
	for z in 26:
		for x in 26:
			var q := pow(absf(x - 12.5) / 12.8, 3.4) + pow(absf(z - 12.5) / 12.8, 3.4)
			if q > 1.0:
				continue
			for y in 5:
				g.cells[g.index(x, y, z)] = 5 if q > 0.66 else (6 if hash(Vector3i(x, y, z)) % 5 else 4)
	var b := VoxelBody.new()
	b.kind = "paper"
	b.surface = "soft"
	b.toughness = 1.6
	b.setup(g, V, VoxelBody.Anchor.FLOOR, Vector3(0.5, 0, 0.5))
	b.transform = Transform3D(Basis(Vector3.UP, yaw * 0.2), at)
	add_body(b)


func _loaf(at: Vector3) -> void:
	var g := VoxelGrid.create(Vector3i(27, 42, 44), VoxelGrid.make_palette(COLORS))
	for z in 44:
		for y in 42:
			for x in 27:
				var top := 41.5 - pow(absf(z - 21.5) / 21.5, 4.0) * 9.0
				if y > top or (absi(x - 13) > 12 and y > top - 1.5):
					continue
				var skin := y > top - 2.2 or y < 2 or z < 2 or z > 41
				g.cells[g.index(x, y, z)] = (7 if sin(z * 0.6 + x * 0.35) > 0.86 and y > top - 1.2 else 5) if skin else (6 if hash(Vector3i(x, y, z)) % 6 else 4)
	var b := VoxelBody.new()
	b.kind = "paper"
	b.surface = "soft"
	b.toughness = 1.6
	b.setup(g, V, VoxelBody.Anchor.FLOOR, Vector3(0.5, 0, 0.5))
	b.position = at
	add_body(b)


func _hang_the_lid() -> void:
	var x := NX * V * 0.5
	_lid = Node3D.new()
	_lid.position = Vector3(x + 0.3, NY * V, 0)
	add_child(_lid)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 3.6, NZ * V)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLORS[1]
	box.material = mat
	mi.mesh = box
	mi.position.y = -1.7
	_lid.add_child(mi)
	_flat_box(Vector3(x + 5.0, 8.0, 0), Vector3(0.2, 14, NZ * V + 12), Color(1.0, 0.90, 0.66), true)
	_flat_box(Vector3(x + 2.6, GAP - 0.2, 0), Vector3(5.2, 0.3, NZ * V), Color(0.92, 0.88, 0.80), true)
	_add_blocker(Vector3(x + 2.8, GAP - 0.6, 0), Vector3(5.2, 1.2, NZ * V))


func _let_light_in() -> void:
	_beam = SpotLight3D.new()
	_beam.position = Vector3(NX * V * 0.5 + 3.4, 11.4, 0)
	_beam.rotation = Vector3(-0.42, PI * 0.5, 0)
	_beam.light_color = Color(1.0, 0.86, 0.58)
	_beam.light_energy = 26.0
	_beam.spot_range = 38.0
	_beam.spot_angle = 42.0
	_beam.shadow_enabled = true
	_beam.light_volumetric_fog_energy = 2.6
	add_child(_beam)
	for x: float in [-10.0, -2.6, 5.0]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, 8.4, 0.0)
		glow.light_color = Color(1.0, 0.74, 0.46)
		glow.light_energy = 1.5
		glow.light_specular = 0.2
		glow.omni_range = 13.0
		glow.light_volumetric_fog_energy = 0.4
		add_child(glow)


func safe_place(_near: Vector3) -> Vector3:
	return AT + START


func is_soft(_at: Vector3) -> bool:
	return false


func enter(who: Avocado) -> void:
	hero = who
	active = true
	visible = true
	_time = 0.0
	hero.place(AT + START, -PI * 0.5)


func _process(delta: float) -> void:
	if not active or Engine.is_editor_hint():
		return
	_time += delta
	_lid.rotation.z = 0.72 + 0.10 * sin(_time * 1.3)
	_beam.light_energy = 26.0 + 5.0 * sin(_time * 1.3)
	if hero.global_position.x - AT.x > NX * V * 0.5 + 0.4:
		active = false
		left.emit()
