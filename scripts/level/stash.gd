@tool
class_name Stash
extends Level
## Under the sideboard. Low, dusty and full of things that went missing.
##
## When he has gone brown the cat gets bored, carries him here and forgets about him. The way
## out is where the light comes in. Mind the paw: it knows it left something in here.

signal left  ## he found the way out

const AT := Vector3(0, 0, 230)  ## far away from the kitchen
const V := 0.15
const NX := 176  # 26 x 3 x 9 units
const NY := 22
const NZ := 60
const GAP := 9  ## how high the light gets in under the board, in voxels
const START := Vector3(-8.4, 0.05, 1.2)
const DOOR := 11.4  ## from here on he is outside
const GRAPE := Vector3(-5.6, 0, -2.7)
const LIME := Vector3(5.4, 0.9, -2.6)

const DUST := {1: Color8(150, 144, 136), 2: Color8(134, 128, 122), 3: Color8(86, 104, 112), 4: Color8(78, 94, 102), 5: Color8(98, 92, 88), 6: Color8(92, 66, 48), 7: Color8(76, 54, 40), 8: Color8(60, 42, 32), 9: Color8(196, 190, 178), 10: Color8(172, 166, 156), 248: Color8(50, 42, 40)}
## Lost since when? Nobody knows. Model, place, turn, voxel size, sound, surface.
const LOST := [
	["dust_bunny", Vector3(-11.6, 0, -3.0), 0.5, 0.10, "paper", "soft"], ["sock", Vector3(-2.4, 0, 0.6), 1.2, 0.105, "paper", "soft"], ["pen", Vector3(1.2, 0, 2.8), 0.24, 0.085, "wood", ""],
	["bottle_cap", Vector3(1.0, 0, -2.8), 0.4, 0.12, "metal", ""], ["toy_brick", Vector3(3.4, 0, 0.3), -0.3, 0.09, "wood", ""], ["hair_tie", Vector3(6.4, 0, 2.2), 0.0, 0.11, "paper", "soft"],
	["puzzle", Vector3(7.6, 0, -0.4), 0.6, 0.12, "paper", ""], ["battery", Vector3(9.0, 0, -2.4), 1.2, 0.11, "metal", ""], ["dust_bunny", Vector3(10.8, 0, -3.4), 2.4, 0.08, "paper", "soft"], ["bottle_cap", Vector3(-1.4, 0, -3.6), 2.0, 0.12, "metal", ""]]

var hero: Avocado
var active := false

var _paw: Node3D
var _paw_time := 3.0
var _paw_x := 0.0
var _paw_side := 1.0
var _hit := false
var _lights: Array[SpotLight3D] = []


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-NX * V * 0.5, 0, -NZ * V * 0.5), Vector3(NX, NY, NZ) * V)
	var pal := VoxelGrid.make_palette(DUST)
	var floor_part := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	floor_part.fill_box(Vector3i.ZERO, Vector3i(NX, 1, NZ), 248)
	for z in NZ:
		for x in NX:
			var tile := (x / 27 + z / 27) % 2
			var c := 5 if x % 27 < 2 or z % 27 < 2 else (1 if tile == 0 else 3)
			floor_part.cells[floor_part.index(x, 1, z)] = c + (1 if c != 5 and hash(x * 7 + z * 131) % 4 == 0 else 0)
	var top := VoxelGrid.create(Vector3i(NX, 2, NZ), pal)
	for z in NZ:
		for x in NX:
			top.cells[top.index(x, 0, z)] = 8 if z % 15 == 0 else (6 if hash(x / 22 + z / 15 * 9) % 2 else 7)
			top.cells[top.index(x, 1, z)] = 8
	var back := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	var front := VoxelGrid.create(Vector3i(NX, NY, 3), pal)
	for y in NY:
		for x in NX:
			for z in 3:
				back.cells[back.index(x, y, z)] = 10 if y == 8 or hash(x / 3 + y * 57) % 5 == 0 else 9
				if y >= (NY - 3 if x > NX - 18 else GAP):
					front.cells[front.index(x, y, z)] = 8 if x % 40 == 0 else (6 if hash(y + x / 40 * 5) % 3 else 7)
	var west := VoxelGrid.create(Vector3i(3, NY, NZ), pal)
	west.fill_box(Vector3i.ZERO, Vector3i(3, NY, NZ), 7)
	var parts := [[floor_part, Vector3(0, -2 * V, 0), 2], [top, Vector3(0, NY * V, 0), 3], [back, Vector3(0, 0, -NZ * V * 0.5 - 1.5 * V), 4], [front, Vector3(0, 0, NZ * V * 0.5 + 1.5 * V), 5],
		[west, Vector3(-NX * V * 0.5 - 1.5 * V, 0, 0), 0], [west.duplicate_grid(), Vector3(NX * V * 0.5 + 1.5 * V, 0, 0), 1]]
	for part: Array in parts:
		_add_room_part([part[0], VoxelMesher.picture(part[0], [2, 3, 4, 5, 0, 1][parts.find(part)])], part[1], part[2])
	_add_blocker(Vector3(0, NY * V + 3.0, 0), Vector3(NX * V + 4.0, 5.6, NZ * V + 4.0))  # nobody climbs through this ceiling
	for thing: Array in LOST:
		var b := make("fine/" + thing[0], thing[1], thing[3], VoxelBody.Anchor.FLOOR, thing[4], thing[2])
		b.surface = thing[5]
	var grape := make("fine/raisin", GRAPE, 0.085, VoxelBody.Anchor.FLOOR, "paper", 0.5)
	grape.toughness = 4.0
	_let_light_in()
	_build_paw()
	finish_building()
	visible = false


func _let_light_in() -> void:
	_flat_box(Vector3(0, 2.0, NZ * V * 0.5 + 5.0), Vector3(NX * V + 8, 8, 0.2), Color(0.98, 0.84, 0.62), true)
	_flat_box(Vector3(0, -0.2, NZ * V * 0.5 + 3.0), Vector3(NX * V + 8, 0.2, 5.4), Color(0.80, 0.70, 0.56), true)
	_shadow_box(Vector3(-9.0 * V, (GAP + NY) * 0.5 * V, NZ * V * 0.5 + 0.3), Vector3((NX - 18) * V, (NY - GAP) * V, 0.3))
	for x: float in [-7.0, 1.0, 9.5]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 1.6, NZ * V * 0.5 + 4.6)
		l.rotation = Vector3(-0.13, 0.0, 0.0)
		l.light_color = Color(1.0, 0.86, 0.62)
		l.light_energy = 26.0
		l.spot_range = 15.0
		l.spot_angle = 52.0
		l.shadow_enabled = true
		l.light_volumetric_fog_energy = 3.0
		add_child(l)
		_lights.append(l)
	for x: float in [-9.0, -3.6, 1.8, 7.2]:  # what the floor throws back
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, 0.9, 2.9)
		glow.light_color = Color(1.0, 0.80, 0.56)
		glow.light_energy = 1.7
		glow.light_specular = 0.2
		glow.omni_range = 7.5
		glow.omni_attenuation = 1.3
		glow.light_volumetric_fog_energy = 0.3
		add_child(glow)
	var way_out := OmniLight3D.new()
	way_out.position = Vector3(DOOR + 0.6, 1.6, 2.6)
	way_out.light_color = Color(1.0, 0.88, 0.66)
	way_out.light_energy = 2.4
	way_out.omni_range = 9.0
	add_child(way_out)


func _build_paw() -> void:
	_paw = Node3D.new()
	_paw.scale = Vector3.ONE * 1.35
	add_child(_paw)
	var pal := VoxelGrid.load_vox("res://assets/cat/chest.vox").palette.duplicate()
	for i in 3:
		var c: Color = (CatRig.COATS[CatRig.Coat.TUXEDO][i] as Color).srgb_to_linear()
		c.a = 0.0
		pal[i + 1] = c
	for part: Array in [["fleg_lo", 0.0], ["fleg_up", 1.05], ["fleg_up", 2.1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/cat/%s.vox" % part[0]), CatRig.VOXEL, CatRig.PIVOTS[part[0]], pal)
		mi.material_override = CatRig.MATERIAL
		mi.rotation.x = PI * 0.5
		mi.position.z = part[1]
		_paw.add_child(mi)
	_paw.visible = false


func safe_place(_near: Vector3) -> Vector3:
	return AT + START


## Wakes up in here.
func enter(who: Avocado) -> void:
	hero = who
	active = true
	visible = true
	_paw_time = 4.5
	_hit = false
	hero.place(AT + START, -PI * 0.5)


func _process(delta: float) -> void:
	if not active or Engine.is_editor_hint():
		return
	var at := hero.global_position - AT
	if at.x > DOOR:
		active = false
		left.emit()
		return
	_fish(delta, at)


## In it comes, one sweep, and out again.
func _fish(delta: float, at: Vector3) -> void:
	_paw_time -= delta
	var inside := NZ * V * 0.5
	if _paw_time > 0.0:
		_paw.visible = false
		return
	var t := -_paw_time
	if not _paw.visible:
		_paw.visible = true
		_hit = false
		_paw_side = [-1.0, 1.0].pick_random()
		_paw_x = clampf(at.x + randf_range(-1.0, 2.0), -8.0, 8.5)
		Sfx.play_at("chirp", AT + Vector3(_paw_x, 1.0, inside + 2.0), 0.8, 0.8)
	var reach := smoothstep(0.55, 0.95, t) - smoothstep(1.75, 2.15, t)
	var sweep := smoothstep(0.9, 1.6, t) * 2.0 - 1.0
	_paw.position = Vector3(_paw_x + sweep * 2.6 * _paw_side, 0.62, inside + 3.4 - reach * 4.6)
	_paw.rotation.y = sweep * 0.35 * _paw_side
	if t > 0.9 and t < 0.95:
		Sfx.play_at("whoosh", _paw.global_position, 0.8)
	var tip := _paw.position + Vector3(0, 0, -1.3)
	if not _hit and reach > 0.5 and Vector2(tip.x - at.x, tip.z - at.z).length() < 1.35 and at.y < 1.6:
		_hit = true
		hero.velocity = Vector3(signf(sweep * _paw_side + 0.01) * 8.0, 7.0, -4.0)
		hero.model.set_mood(HeroModel.Mood.HURT, 0.6)
		hero.model.squash(0.35)
		Sfx.play("hurt", 0.8)
		get_tree().call_group("camera_shaker", "shake", 0.4)
	if t > 2.3:
		_paw_time = randf_range(2.4, 4.2)
