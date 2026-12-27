@tool
class_name DustBox
extends Level
## Losing is a place. In chapter 4 it is this one: the box where DUSTIN keeps what he has found.
##
## It is dark, warm and very soft, and everybody in here is made of dust. Every few seconds he
## hiccups, and then the flap at the end opens for a moment.

signal left

const AT := Vector3(0, 0, -560)  ## far away from everything
const V := 0.15
const NX := 188  # 28 x 6.6 x 12 units
const NY := 44
const NZ := 80
const START := Vector3(-11.0, 0.4, 0.4)
const DOOR := 13.2
const BUNNY := Vector3(-5.6, 0.0, -2.6)
const HIC := 3.4  ## seconds from one to the next
const OPEN := 1.5  ## and how long the flap stays open
const LIME := Vector3(2.4, 1.0, -4.2)
const GREY := Color8(150, 146, 142)

const COLORS := {1: Color8(66, 70, 84), 2: Color8(56, 60, 72), 3: Color8(84, 90, 104), 4: Color8(150, 146, 142), 5: Color8(170, 165, 160), 6: Color8(126, 122, 120), 7: Color8(44, 47, 58), 8: Color8(212, 96, 76)}
## What he has found so far. Model, place, turn, voxel size, sound, surface.
const FOUND := [
	["fine/toy_brick", Vector3(-8.6, 0, 3.6), 0.6, 0.10, "wood", ""], ["fine/hair_tie", Vector3(-2.2, 0, 3.0), 0.0, 0.13, "paper", "soft"], ["room/coin", Vector3(-3.4, 0, -4.4), 0.4, 0.06, "metal", ""], ["room/coin", Vector3(-3.0, 0.2, -4.2), 0.9, 0.06, "metal", ""],
	["fine/battery", Vector3(3.6, 0, 3.8), 1.9, 0.12, "metal", ""], ["room/crayon_yellow", Vector3(0.4, 0, -4.6), 0.2, 0.08, "wood", ""], ["fine/puzzle", Vector3(6.4, 0, -4.4), 1.0, 0.13, "paper", ""], ["fine/bottle_cap", Vector3(8.0, 0, 4.0), 0.4, 0.13, "metal", ""],
	["fine/raisin", Vector3(-10.2, 0, -3.8), 0.4, 0.05, "plant", ""], ["fine/sock", Vector3(9.4, 0, -3.4), 2.2, 0.10, "paper", "soft"], ["room/tooth", Vector3(5.0, 0, 0.2), 0.7, 0.05, "glass", ""]]

var hero: Avocado
var active := false
var bunny: VoxelBody

var _bunnies: Array[VoxelBody] = []
var _time := 0.0
var _flap: Node3D
var _gate: StaticBody3D
var _beam: SpotLight3D
var _open := 0.0
var _was_open := false


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-NX * V * 0.5, 0, -NZ * V * 0.5), Vector3(NX, NY, NZ) * V)
	if Engine.is_editor_hint():
		return
	var pal := VoxelGrid.make_palette(COLORS)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var ground := VoxelGrid.create(Vector3i(NX, 5, NZ), pal)
	for z in NZ:
		for x in NX:
			var high := clampi(2 + int(1.7 + 2.2 * noise.get_noise_2d(x, z)), 2, 4)
			for y in high + 1:
				ground.cells[ground.index(x, y, z)] = 4 if randf() < 0.62 else (5 if randf() < 0.5 else 6)
	var lid := VoxelGrid.create(Vector3i(NX, 3, NZ), pal)
	for z in NZ:
		for x in NX:
			for y in 3:
				lid.cells[lid.index(x, y, z)] = 7 if x % 24 < 3 else 2
	var back := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var front := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	for y in NY:
		for x in NX:
			for z in 3:
				var rib := x % 24 < 4
				var dusty := y < 7 + int(5.0 * noise.get_noise_2d(x * 2, 300)) + int(randf() * 3.0)
				var c := 4 if dusty else (3 if rib else (1 if (x / 3 + y / 3) % 2 else 2))
				back.cells[back.index(x, y, z)] = c if (z == 2 or not rib or dusty) else c
				front.cells[front.index(x, y, z)] = c
	var end := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	for z in NZ:
		for y in NY:
			for x in 3:
				end.cells[end.index(x, y, z)] = 4 if y < 9 + int(4.0 * noise.get_noise_2d(z * 2, 90)) else (3 if z % 20 < 3 else 2)
	for part: Array in [[ground, Vector3(0, -4 * V, 0), 2], [lid, Vector3(0, NY * V, 0), 3], [back, Vector3(0, 0, -NZ * V * 0.5 - 1.5 * V), 4], [front, Vector3(0, 0, NZ * V * 0.5 + 1.5 * V), 5], [end, Vector3(-NX * V * 0.5 - 1.5 * V, 0, 0), 0]]:
		_add_room_part([part[0], VoxelMesher.picture(part[0], part[2])], part[1], part[2])
	_add_blocker(Vector3(0, NY * V + 1.6, 0), Vector3(NX * V + 6.0, 2.4, NZ * V + 4.0))
	for thing: Array in FOUND:
		var b := make(thing[0], thing[1], thing[3], VoxelBody.Anchor.FLOOR, thing[4], thing[2])
		b.surface = thing[5]
	for heap: Array in [[Vector3(-7.4, 0, -4.4), 0.24], [Vector3(1.6, 0, 4.2), 0.26], [Vector3(6.8, 0, 2.6), 0.22], [Vector3(-1.0, 0, -1.6), 0.18], [Vector3(10.8, 0, 4.4), 0.24]]:
		var b := make("house/vacuum_dust", heap[0], heap[1], VoxelBody.Anchor.FLOOR, "paper", heap[0].x)
		b.surface = "soft"
	for i in 5:
		var spot: Vector3 = [BUNNY, Vector3(-11.6, 0, 3.8), Vector3(4.6, 0, -2.0), Vector3(8.8, 0, 0.6), Vector3(-2.8, 0, 1.6)][i]
		var b := make("fine/dust_bunny", spot, 0.115 if i == 0 else [0.06, 0.075, 0.055, 0.05][i - 1], VoxelBody.Anchor.FLOOR, "paper", i * 1.3)
		b.surface = "soft"
		b.unbreakable = true
		if i == 0:
			bunny = b
			b.rotation.y = 1.2
		else:
			_bunnies.append(b)
	_hang_the_flap()
	_let_light_in()
	finish_building()
	visible = false


## The way out. He does not know that it opens.
func _hang_the_flap() -> void:
	var x := NX * V * 0.5
	_flap = Node3D.new()
	_flap.position = Vector3(x, NY * V, 0)
	add_child(_flap)
	var pal := VoxelGrid.make_palette(COLORS)
	var g := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	for z in NZ:
		for y in NY:
			for k in 3:
				g.cells[g.index(k, y, z)] = 8 if y < 5 else (3 if z % 16 < 3 or y > NY - 5 else 1)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-1.5, -NY, -NZ * 0.5) * V)
	mi.material_override = VoxelBody.PROP_MATERIAL
	_flap.add_child(mi)
	_gate = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.5, NY * V, NZ * V)
	_gate.add_child(shape)
	_gate.collision_layer = 1
	_gate.position = Vector3(x, NY * V * 0.5, 0)
	add_child(_gate)
	_flat_box(Vector3(x + 5.0, 3.0, 0), Vector3(0.2, 14, NZ * V + 12), Color(1.0, 0.94, 0.78), true)
	_flat_box(Vector3(x + 2.6, -0.16, 0), Vector3(5.2, 0.3, NZ * V + 8), Color(0.92, 0.90, 0.86), true)


func _let_light_in() -> void:
	_beam = SpotLight3D.new()
	_beam.position = Vector3(NX * V * 0.5 + 3.4, 2.6, 0)
	_beam.rotation = Vector3(-0.05, PI * 0.5, 0)
	_beam.light_color = Color(1.0, 0.93, 0.74)
	_beam.light_energy = 0.0
	_beam.spot_range = 34.0
	_beam.spot_angle = 50.0
	_beam.shadow_enabled = true
	_beam.light_volumetric_fog_energy = 2.4
	add_child(_beam)
	for x: float in [-10.0, -3.4, 3.2, 9.8]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, 5.2, 0.0)
		glow.light_color = Color(0.52, 0.72, 1.0)  # that is his ring, from the inside
		glow.light_energy = 1.7
		glow.light_specular = 0.2
		glow.omni_range = 9.0
		glow.light_volumetric_fog_energy = 0.4
		add_child(glow)


func safe_place(_near: Vector3) -> Vector3:
	return AT + START


func is_soft(_at: Vector3) -> bool:
	return true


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
	var t := fmod(_time + 0.6, HIC)
	var want := 1.0 if t > HIC - OPEN else 0.0
	if want > 0.5 and not _was_open:
		Sfx.play_at("gulp", _flap.global_position, 1.1, 1.3)
		Sfx.play_at("creak", _flap.global_position, 0.7, 1.4)
		get_tree().call_group("camera_shaker", "shake", 0.35)
		for i in 12:
			Debris.puff(AT + Vector3(randf_range(-12, 12), 4.8, randf_range(-5, 5)), GREY, 1, 0.12, 1.5)
	_was_open = want > 0.5
	_open = move_toward(_open, want, delta * (6.0 if want > 0.5 else 3.0))
	_flap.rotation.z = 1.35 * _open
	_beam.light_energy = 34.0 * _open
	(_gate.get_child(0) as CollisionShape3D).disabled = _open > 0.35
	var at := hero.global_position - AT
	for i in _bunnies.size():
		var b := _bunnies[i]
		if not is_instance_valid(b):
			continue
		var away := (b.position - at) * Vector3(1, 0, 1)
		var near := away.length() < 3.4
		for mi: MeshInstance3D in b._meshes.values():
			mi.position.y = absf(sin(_time * (11.0 if near else 2.2) + i)) * (0.5 if near else 0.05)
		if near:
			b.position = (b.position + away.normalized() * delta * 5.0).clamp(Vector3(-12.6, 0, -4.8), Vector3(11.6, 0, 4.8))
	if at.x > NX * V * 0.5 + 0.5:
		active = false
		left.emit()
