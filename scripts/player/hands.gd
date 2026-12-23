class_name Hands
extends Node3D
## What he sees of himself when he looks through his own eyes: two arms, and what they hold.
##
## It hangs on the camera. Everything is very small and very close, so it looks the same as if it
## was big and further away, but never gets stuck in a wall.

const SMALL := 0.30
const ARM := 0.025  ## how thick
const SHOULDER := Vector3(0.40, -0.52, 0.06)
const LOW := Vector3(0.46, -0.95, -0.42)  ## out of sight
const SEED_AT := Vector3(0.42, -0.36, -0.90)
const BOW_AT := Vector3(-0.52, -0.30, -0.95)
const BOW_SIZE := 0.017

var _hands: Array[Vector3] = [LOW * Vector3(-1, 1, 1), LOW]
var _parts: Array = []  ## for each arm: upper, lower, elbow, hand
var _seed: MeshInstance3D
var _bow: Node3D
var _pick: MeshInstance3D
var _time := 0.0
var _threw := 0.0
var _held := false
var _sway := Vector2.ZERO


func _ready() -> void:
	scale = Vector3.ONE * SMALL
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/ink.gdshader")
	for side in 2:
		var parts := []
		for i in 4:
			var mi := MeshInstance3D.new()
			if i < 2:
				var tube := CylinderMesh.new()
				tube.top_radius = ARM
				tube.bottom_radius = ARM
				tube.height = 1.0
				tube.radial_segments = 12
				tube.rings = 1
				mi.mesh = tube
			else:
				var ball := SphereMesh.new()
				ball.radius = ARM if i == 2 else ARM * 1.6
				ball.height = ball.radius * 2.0
				ball.radial_segments = 14
				ball.rings = 7
				mi.mesh = ball
			mi.material_override = ink
			_add(mi)
			parts.append(mi)
		_parts.append(parts)
	_seed = MeshInstance3D.new()
	_seed.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox(HeroModel.SEED), 0.0108)
	_seed.material_override = VoxelBody.MATERIAL
	_add(_seed)
	_bow = Node3D.new()
	add_child(_bow)
	var g := VoxelGrid.load_vox("res://assets/props/bow.vox")
	var wood := MeshInstance3D.new()
	wood.mesh = VoxelMesher.whole_mesh(g, BOW_SIZE, Vector3(-g.nx * 0.5, -g.ny * 0.5, -HeroModel.BOW_GRIP) * BOW_SIZE)
	wood.material_override = VoxelBody.MATERIAL
	wood.rotation.y = PI
	_add(wood, _bow)
	_pick = MeshInstance3D.new()
	_pick.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/arrow.vox"), 0.021)
	_pick.material_override = VoxelBody.MATERIAL
	_pick.position = Vector3(0, 0.024, -0.01)
	_add(_pick, _bow)
	visible = false


func holds_bow() -> bool:
	return visible and _bow.visible


func bow_point() -> Vector3:
	return _bow.global_transform * Vector3(0, 0.02, -0.03)


func _add(mi: MeshInstance3D, to: Node3D = self) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	to.add_child(mi)


## `turned` is how far he has just looked to the side and up, for things that lag behind a little.
func step(hero: Avocado, turned: Vector2, delta: float) -> void:
	_time += delta
	_threw -= delta
	var m := hero.model
	var holds := hero.has_seed and hero.charge > 0.0 and m.charge > 0.0
	if _held and not holds and not hero.has_seed:
		_threw = 0.22
	_held = holds
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta)) + turned * 0.12
	_sway = _sway.limit_length(0.10)
	var flat := Vector2(hero.velocity.x, hero.velocity.z).length()
	var step_up := Vector3(sin(_time * 7.0) * 0.012, absf(sin(_time * 7.0)) * 0.020, 0) * clampf(flat / 6.0, 0.0, 1.0) if hero.is_on_floor() else Vector3.ZERO
	var want: Array[Vector3] = [LOW * Vector3(-1, 1, 1), LOW]
	var quick := 13.0
	_seed.visible = holds
	_bow.visible = m.has_bow and m.bow_in_hand and not m.hanging
	if holds:
		var at := SEED_AT.lerp(Vector3(0.37, -0.27, -0.72), hero.charge)
		if hero.charge >= 1.0:
			at += Vector3(sin(_time * 61.0), sin(_time * 47.0), 0) * 0.006
		_seed.position = _seed.position.lerp(at + step_up, 1.0 - exp(-20.0 * delta))
		_seed.rotation += Vector3(delta * 4.0 * hero.charge, delta * 1.5, 0)
		want = [_seed.position + Vector3(-0.145, -0.06, 0.05), _seed.position + Vector3(0.145, -0.06, 0.05)]
		quick = 30.0
	elif m.hanging:
		var up := 0.36 if hero._climb <= 0.0 else lerpf(-0.62, 0.30, clampf(hero._climb / maxf(hero._climb_whole, 0.01), 0.0, 1.0))
		want = [Vector3(-0.21, up, -0.62), Vector3(0.21, up - 0.03, -0.62)]
		quick = 20.0
	elif hero.toy and hero.toy.eyes_aside() != Vector3.ZERO:  # flat on a wall
		for s in 2:
			var reach := sin(_time * 9.0 + s * PI) * clampf(hero.velocity.length() / 6.0, 0.0, 1.0)
			want[s] = Vector3((0.34 + absf(reach) * 0.02) * (-1.0 if s == 0 else 1.0), 0.02 + reach * 0.15, -0.66)
	elif _threw > 0.0:
		want = [Vector3(-0.02, -0.16, -1.02), Vector3(0.20, -0.12, -1.06)]
		quick = 34.0
	elif m.panic and hero.controllable:
		for s in 2:
			var wave := sin(_time * 17.0 + s * 2.1)
			want[s] = Vector3((0.72 + wave * 0.07) * (-1.0 if s == 0 else 1.0), -0.24 + sin(_time * 13.0 + s * 1.3) * 0.11, -0.80)
	if _bow.visible:
		var shot := clampf(m._shot * 5.0, 0.0, 1.0)
		want[0] = BOW_AT.lerp(Vector3(-0.27, -0.21, -1.05), shot) + step_up
		quick = maxf(quick, 18.0)
		_pick.visible = m.loaded and shot <= 0.0
	else:
		_bow.position = LOW * Vector3(-1, 1, 1)
	for s in 2:
		_hands[s] = _hands[s].lerp(want[s], 1.0 - exp(-quick * delta))
		_draw_arm(s, _hands[s] + Vector3(_sway.x, _sway.y, 0))
	if holds:
		_seed.position += Vector3(_sway.x, _sway.y, 0) * 0.5
	else:
		_seed.position = Vector3(0.36, -0.75, -0.7)
	if _bow.visible:
		_bow.position = _hands[0] + Vector3(_sway.x, _sway.y, 0)
		_bow.rotation = Vector3(0.05, -0.12, 0.30)


## From the shoulder to the hand, with an elbow that points down and outwards.
func _draw_arm(s: int, hand: Vector3) -> void:
	var out := -1.0 if s == 0 else 1.0
	var from := SHOULDER * Vector3(out, 1, 1)
	var elbow := from.lerp(hand, 0.52) + Vector3(out * 0.13, -0.10, 0.0)
	var parts: Array = _parts[s]
	_between(parts[0], from, elbow)
	_between(parts[1], elbow, hand)
	(parts[2] as Node3D).position = elbow
	(parts[3] as Node3D).position = hand


func _between(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var way := b - a
	var long := maxf(way.length(), 0.001)
	var y := way / long
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y * long, x.cross(y)), (a + b) * 0.5)
