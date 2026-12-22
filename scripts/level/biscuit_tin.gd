class_name BiscuitTin
extends Node3D
## A biscuit tin with a drawbridge made of chocolate. There are no biscuits in it. There never are.
##
## The bar stands in front of the gate. A toothpick high up in it pulls it over, and then it is a
## bridge. Low down it only wobbles.

signal wobbled  ## somebody pulled at the wrong end
signal opened

const FOOT := Vector3(-11.6, 50.0, 0.0)  ## the edge the bar turns around
const LENGTH := 6.4
const PINS := Vector3(-15.5, 50.0, 4.3)  ## somebody lives here

var bar: VoxelBody
var hero: Avocado
var is_open := false

var _turn := 0.0  ## 0 upright, a quarter turn when it lies down
var _speed := 0.0
var _falling := false
var _shake := 0.0


func build(level: Level) -> void:
	for wall: Array in [["tin_outside", -12.2], ["tin_inside", -12.6]]:
		level.make("fridge/" + str(wall[0]), Vector3(wall[1], FOOT.y, 0), 0.2, VoxelBody.Anchor.FLOOR, "metal").toughness = 9.0
	var pal := VoxelGrid.make_palette({1: Color8(214, 184, 118), 2: Color8(186, 154, 92), 3: Color8(232, 208, 150), 250: Color8(120, 98, 60)})
	var polish := {"rough": 0.26, "shine": 0.8, "edge": 0.08, "bevel": 0.2}
	for part: Array in [[Vector3i(28, 44, 2), Vector3(-15.2, 50, -6.8), 4], [Vector3i(28, 44, 2), Vector3(-15.2, 50, 6.8), 5], [Vector3i(2, 44, 66), Vector3(-17.8, 50, 0), 0], [Vector3i(28, 4, 70), Vector3(-15.2, 49.2, 0), 2]]:
		var g := _lacquer(pal, part[0], part[2])
		level._add_room_part([g, VoxelMesher.picture(g, part[2])], part[1], part[2], polish, 0.2).slick = true
	level._flat_box(Vector3(-11.8, 49.85, 0), Vector3(0.4, 0.3, 3.8), Color8(232, 200, 122), false)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.46)
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(-15.0, 56.5, 1.0)
	add_child(lamp)
	level.make("fridge/pincushion", PINS, 0.12, VoxelBody.Anchor.FLOOR, "plant", 2.45).name = "Pins"
	bar = level.make("fridge/choc_bar", FOOT, 0.1, VoxelBody.Anchor.FLOOR, "wood")
	bar.name = "Chocolate"
	bar.toughness = 3.0
	_place()


## Gold inside, like all of them.
func _lacquer(pal: PackedColorArray, size: Vector3i, side: int) -> VoxelGrid:
	var g := VoxelGrid.create(size, pal)
	g.fill_box(Vector3i.ZERO, size, 250)
	var n := VoxelMesher.N[side]
	var axis := 0 if n.x != 0 else (1 if n.y != 0 else 2)
	var front := size[axis] - 1 if n[axis] > 0 else 0
	for z in size.z:
		for y in size.y:
			for x in size.x:
				if Vector3i(x, y, z)[axis] != front:
					continue
				var c := 2 if n.y == 0 and (y in [0, 20, 21, 43]) else 1
				if n.y != 0:
					var r := Vector2(x - size.x * 0.5, z - size.z * 0.5).length()
					c = 2 if int(r) % 9 == 0 else 1
				elif (x * 7 + y * 13 + z * 5) % 41 == 0:
					c = 3
				g.cells[g.index(x, y, z)] = c
	return g


func _place() -> void:
	var lean := sin(_shake * 26.0) * 0.05 * _shake
	var hinge := Transform3D(Basis(Vector3.BACK, -(_turn + lean)), FOOT)
	bar.transform = hinge * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0, 0))


## The string is stuck in the chocolate at this point, and he pulls.
func pull(at: Vector3) -> void:
	if is_open or _falling or not is_instance_valid(bar):
		return
	if at.y - FOOT.y < LENGTH * 0.42:
		_shake = 1.0
		Sfx.play_at("creak", at, 0.6, 1.3)
		wobbled.emit()
		return
	_falling = true
	_speed = 0.4
	Sfx.play_at("creak", at, 1.0, 0.9)


## It is already down when he starts again behind it.
func open_now() -> void:
	is_open = true
	_falling = false
	_turn = PI * 0.5
	if is_instance_valid(bar):
		_place()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(bar):
		is_open = true
		return
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 1.6, 0.0)
		_place()
	if not _falling:
		return
	_speed += sin(_turn + 0.08) * 4.8 * delta
	_turn += _speed * delta
	if _turn >= PI * 0.5:
		_turn = PI * 0.5
		var tip := FOOT + Vector3(LENGTH, 0.2, 0)
		if _speed > 0.8:
			Sfx.play_at("slam", tip, 0.8, 0.9)
			Sfx.play_at("wood", tip, 0.7, 0.8)
			get_tree().call_group("camera_shaker", "shake", 0.5)
			Debris.puff(tip, Color8(96, 56, 38), 26, 0.09, 5.0, Vector3(2, 3, 0))
			Debris.puff(FOOT, Color8(96, 56, 38), 12, 0.09, 3.0)
			if hero and absf(hero.global_position.z) < 1.9 and absf(hero.global_position.x - tip.x) < 1.6 and hero.global_position.y < tip.y + 1.0:
				hero.shove(Vector3(11, 0, 0))
				hero.velocity.y = 5.0
			_speed *= -0.22
		else:
			_falling = false
			is_open = true
			opened.emit()
	_place()
