class_name HeroModel
extends Node3D
## Ionut's original avocado: his mesh, his rig, his three animations.
## The body is rebuilt from solid voxels so bites can be taken out of it and grow back.

enum Mood { HAPPY, WORRIED, EFFORT, HURT }

const RIG := preload("res://assets/hero/avocado_rig.glb")
const BODY := "res://assets/hero/avocado_body.vox"
const SEED := "res://assets/hero/avocado_seed.vox"
const SHADER := preload("res://shaders/hero.gdshader")
const HEIGHT := 1.7
const UNIT := HEIGHT / 5.128  ## Blender units to game units
const LEG := 0.58  ## how much of that is legs
const HAT_VOXEL := 0.033
const HAT_DROP := {"headband": 0.40, "ears": 0.14, "cap": 0.10, "halo": -0.05}  ## some sit deeper
const HAT_AT := Vector3(0.0, 4.62, -0.42)  ## in his Blender units
const BOW_VOXEL := 0.036
const BOW_GRIP := 12.0  ## where the hand goes, in voxels from the string side
# From assets/hero/hero.json, written by tools/build_hero.py
const ARMATURE_HEIGHT := 1.85155
const BODY_ORIGIN := Vector3(-1.13592, 1.79995, -1.05663)
const BODY_VOXEL := 0.0583792
const SEED_ORIGIN := Vector3(-0.59578, 2.46985, -0.55624)
const SEED_VOXEL := 0.0435242
const JOINTS := [["Root", 0.0], ["Spine1", 2.427], ["Spine2", 3.033], ["Head", 4.109]]
# Where bites come out of the body, in body voxels: rim, tip, bottom and back, never the face.
const BITES: Array[Vector4] = [
	Vector4(3, 15, 11, 6.5), Vector4(35, 15, 11, 6.5), Vector4(19, 55, 9, 6.5), Vector4(34, 29, 9, 6.0), Vector4(4, 29, 9, 6.0),
	Vector4(18, 1, 9, 6.0), Vector4(24, 24, 1, 7.0), Vector4(4, 40, 7, 5.5), Vector4(13, 38, 2, 6.5), Vector4(33, 41, 7, 5.5)]
# Two spoonfuls became toast: the middle of each in body voxels, how big, and which way it was pulled.
const SPOONFULS := [[Vector3(7.5, 25.5, 19.0), Vector3(8.6, 11.5, 9.0), -0.22], [Vector3(21.5, 4.5, 19.0), Vector3(9.5, 6.2, 8.0), 0.12]]
const FRESH_CUT := Color(0.82, 0.87, 0.53)
const OLD_CUT := Color(0.66, 0.58, 0.32)
const OLD_EDGE := Color(0.47, 0.31, 0.15)
const SPOON_VOXEL := 0.0172

var is_the_other := false  ## the half without a seed. Set this before it goes into the scene.
var spooned := false  ## a piece of him became toast. Set this before, too, or call spoon_out()
var pose: HeroPose
var body: MeshInstance3D
var belly_seed: MeshInstance3D
var overhead_seed: MeshInstance3D
var charge := 0.0:
	set(value):
		charge = value
		_update_seed()
var has_seed := true:
	set(value):
		has_seed = value
		_update_seed()
var panic := false
var slip := 0.0  ## no grip: arms flailing
var hanging := false  ## both arms up, on the string or on a ledge
var from_inside := false:  ## he looks through his own eyes: no face, no arms, only their shadows
	set(value):
		if from_inside != value:
			from_inside = value
			_show_face_or_not()
var disguised := false  ## legs, arms and face away: nothing to see here, just fruit
var has_bow := false:
	set(value):
		has_bow = value
		_show_bow()
var bow_in_hand := false:  ## or on his back
	set(value):
		bow_in_hand = value
		_show_bow()
var has_spoon := false:  ## like a sword. It is the one that did it
	set(value):
		has_spoon = value
		_show_bow()
var spoon_in_hand := false:
	set(value):
		spoon_in_hand = value
		_show_bow()
var calm := 0.0  ## how far his eyelids hang down when nothing special is going on

var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _eyes: Array[MeshInstance3D] = []
var _mouth: MeshInstance3D
var _material: ShaderMaterial
var _full: VoxelGrid
var _grid: VoxelGrid
var _weights := []
var _bitten: Array[Dictionary] = []
var _task := -1
var _result := []
var _stale := false
var _squash := 0.0
var _squash_speed := 0.0
var _blink := 2.0
var _mood := Mood.HAPPY
var _mood_time := 0.0
var _rig: Node3D
var _bow: MeshInstance3D
var _bow_held: Node3D
var _spoon: MeshInstance3D
var _spoon_held: Node3D
static var _fresh := {}  ## what everybody of his kind looks like before the first bite
var _loaded: MeshInstance3D  ## the toothpick on the string
var _hand: BoneAttachment3D
var _back: Node3D
var loaded := true
var _shot := 0.0
var _hide := 0.0
var _sticker: MeshInstance3D
var _hat: MeshInstance3D
var _hat_place := Transform3D.IDENTITY


func _ready() -> void:
	_rig = RIG.instantiate()
	add_child(_rig)
	_rig.scale = Vector3.ONE * UNIT
	_rig.rotation.y = PI  # the model looks at +z, the game walks towards -z
	_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # animated every frame
	_skeleton = _rig.find_children("*", "Skeleton3D")[0]
	_anim = _rig.find_children("*", "AnimationPlayer")[0]
	for clip in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/ink.gdshader")
	for mesh: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D"):
		mesh.material_override = ink
		if mesh.name.contains("Eye"):
			_eyes.append(mesh)
		elif mesh.name.contains("Mouth"):
			_mouth = mesh
	_material = ShaderMaterial.new()
	_material.shader = SHADER

	_full = VoxelGrid.load_vox(BODY)
	if spooned:
		for i in SPOONFULS.size():
			_take_spoonful(i, 1.0)
	_grid = _full.duplicate_grid()
	for y in _full.ny + 1:
		_weights.append(_weights_at(BODY_ORIGIN.y + y * BODY_VOXEL))
	body = _skinned_mesh()
	if not _fresh.has(spooned):  # the second one of them looks the same, and so does he in the next room
		_show_body(_build_body())
		_fresh[spooned] = body.mesh
	body.mesh = _fresh[spooned]
	belly_seed = _skinned_mesh()
	belly_seed.material_override = VoxelBody.MATERIAL
	overhead_seed = MeshInstance3D.new()
	if not _fresh.has("seed"):
		_wear_seed(VoxelGrid.load_vox(SEED))
		_fresh.seed = [belly_seed.mesh, overhead_seed.mesh]
	belly_seed.mesh = _fresh.seed[0]
	overhead_seed.mesh = _fresh.seed[1]
	overhead_seed.material_override = VoxelBody.MATERIAL
	overhead_seed.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(overhead_seed)
	pose = HeroPose.new()
	_skeleton.add_child(pose)
	_stick_on()
	_bow = MeshInstance3D.new()
	_bow.mesh = VoxelMesher.model("res://assets/props/bow.vox", BOW_VOXEL / UNIT)
	_bow.material_override = VoxelBody.MATERIAL
	var back := BoneAttachment3D.new()
	back.bone_name = "Spine2"
	_skeleton.add_child(back)
	back.add_child(_bow)
	# In his hand it always stays upright, so it hangs on the model and only follows the hand.
	_bow_held = Node3D.new()
	_bow_held.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_bow_held)
	var grid := VoxelGrid.load_vox("res://assets/props/bow.vox")
	var held := MeshInstance3D.new()
	held.mesh = VoxelMesher.model("res://assets/props/bow.vox", BOW_VOXEL, Vector3(-grid.nx * 0.5, -grid.ny * 0.5, -BOW_GRIP) * BOW_VOXEL)
	held.material_override = VoxelBody.MATERIAL
	held.rotation.y = PI
	_bow_held.add_child(held)
	_loaded = MeshInstance3D.new()
	_loaded.mesh = VoxelMesher.model("res://assets/props/arrow.vox", 0.05)
	_loaded.material_override = VoxelBody.MATERIAL
	_loaded.position = Vector3(0, 0.06, -0.02)
	_bow_held.add_child(_loaded)
	_hand = BoneAttachment3D.new()  # knows about the arm poses, unlike the skeleton itself
	_hand.bone_name = "Hand.L"
	_skeleton.add_child(_hand)
	_back = back
	if is_the_other:
		_make_spoon(back)
	_show_bow()
	_update_seed()
	_anim.play("Idle")


func _wear_seed(pip: VoxelGrid) -> void:
	var dims := Vector3i(pip.nx, pip.ny, pip.nz)
	var stiff := []
	for y in pip.ny + 1:
		stiff.append(_weights_at(3.1))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, VoxelMesher.build_skinned(pip.cells, dims, pip.palette, Vector3i.ZERO, dims, SEED_VOXEL, SEED_ORIGIN - Vector3.UP * ARMATURE_HEIGHT, Vector3i.ZERO, stiff))
	belly_seed.mesh = mesh
	overhead_seed.mesh = VoxelMesher.whole_mesh(pip, SEED_VOXEL * UNIT * 1.35)


## It has been in there with BLENDA.
func crack_seed() -> void:
	_wear_seed(Seed.cracked())


## What is left of the sticker with his name, on his back where the knife went through. The rest of
## it is on the other half.
func _stick_on() -> void:
	_sticker = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	_sticker.mesh = Sticker.half(_full, BODY_VOXEL, BODY_ORIGIN - Vector3.UP * ARMATURE_HEIGHT, not is_the_other, mat)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.45
	_sticker.material_override = mat
	_sticker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := BoneAttachment3D.new()
	holder.bone_name = "Spine1"
	_skeleton.add_child(holder)
	holder.add_child(_sticker)
	_sticker.transform = _skeleton.get_bone_global_rest(_skeleton.find_bone("Spine1")).affine_inverse()
	_hat = MeshInstance3D.new()
	_hat.material_override = VoxelBody.MATERIAL
	var head := BoneAttachment3D.new()
	head.bone_name = "Head"
	_skeleton.add_child(head)
	head.add_child(_hat)
	_hat_place = _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -0.06), HAT_AT - Vector3.UP * ARMATURE_HEIGHT)
	_hat.transform = _hat_place
	wear(str(Save.read("progress", "sticker")))


## Another sticker on his back, and what comes with it on his head.
func wear(look: String) -> void:
	(_sticker.material_override as StandardMaterial3D).albedo_texture = Sticker.picture(self, Story.hero_name(), look)
	var hat := str((Sticker.LOOKS.get(look, Sticker.LOOKS.plain) as Dictionary).hat)
	_hat.visible = hat != ""
	if hat != "":
		_hat.position = _hat_place.origin - _hat_place.basis.y.normalized() * float(HAT_DROP.get(hat, 0.0))
		var file := "res://assets/props/hats/%s.vox" % hat
		var g := VoxelGrid.load_vox(file)
		_hat.mesh = VoxelMesher.model(file, HAT_VOXEL / UNIT, Vector3(-g.nx * 0.5, 0, -(19.5 if hat == "headband" else g.nz * 0.5)) * HAT_VOXEL / UNIT)


## Everything that would be in front of his own eyes. The shadow on the floor keeps all of it.
func _show_face_or_not() -> void:
	var how := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if from_inside else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for mesh: MeshInstance3D in [_mouth, _hat, _bow] + _eyes + _skeleton.find_children("*Arm*", "MeshInstance3D", true, false):
		mesh.cast_shadow = how
	for mesh: MeshInstance3D in _bow_held.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = how
	overhead_seed.cast_shadow = how
	_sticker.visible = not from_inside
	_material.set_shader_parameter("near_cut", 0.62 if from_inside else 0.0)


func _show_bow() -> void:
	if _bow_held:
		_bow.visible = has_bow and not bow_in_hand
		_bow_held.visible = has_bow and bow_in_hand
	if _spoon:
		_spoon.visible = has_spoon and not spoon_in_hand
		_spoon_held.visible = has_spoon and spoon_in_hand


## Over his right shoulder, where he can reach it. The rest of his name stays readable.
func _make_spoon(back: Node3D) -> void:
	var g := VoxelGrid.load_vox("res://assets/props/film/teaspoon.vox")
	var v := SPOON_VOXEL
	_spoon = MeshInstance3D.new()
	_spoon.mesh = VoxelMesher.whole_mesh(g, v / UNIT, Vector3(-g.nx * 0.5, -g.ny * 0.5, -g.nz * 0.5) * v / UNIT)
	_spoon.material_override = VoxelBody.MATERIAL
	_spoon.position = Vector3(-0.16, 0.42, -1.13)
	_spoon.rotation = Vector3(-0.10, PI, 0.52)
	back.add_child(_spoon)
	_spoon_held = Node3D.new()
	_spoon_held.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spoon_held)
	var held := MeshInstance3D.new()
	held.mesh = VoxelMesher.whole_mesh(g, v, Vector3(-g.nx * 0.5, -g.ny * 0.14, -g.nz * 0.5) * v)
	held.material_override = VoxelBody.MATERIAL
	_spoon_held.add_child(held)


## Somebody gave it to him. He carries it from now on.
func take_spoon() -> void:
	if _spoon == null:
		_make_spoon(_back)
	has_spoon = true


## The other way round: legs, arms, face. One after the other, and then he is just half an avocado.
func close_up(eyes: int, mouth: bool, arms: float, legs: float) -> void:
	show_face(eyes, mouth)
	pose.arms = Vector2.ONE * arms
	pose.legs = legs


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _skinned_mesh() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = _material
	_skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = _skeleton.create_skin_from_rest_transforms()
	return mi


## The spine bends the body smoothly: which bones move a voxel depends only on its height.
func _weights_at(height: float) -> Array:
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for j in JOINTS.size():
		var here := 1.0 if j == 0 else smoothstep(JOINTS[j][1] - 0.35, JOINTS[j][1] + 0.35, height)
		var above := smoothstep(JOINTS[j + 1][1] - 0.35, JOINTS[j + 1][1] + 0.35, height) if j + 1 < JOINTS.size() else 0.0
		bones.append(_skeleton.find_bone(JOINTS[j][0]))
		weights.append(here - above)
	return [bones, weights]


# --- looks ------------------------------------------------------------------

func _build_body() -> Array:
	var dims := Vector3i(_grid.nx, _grid.ny, _grid.nz)
	return VoxelMesher.build_skinned(_grid.cells.duplicate(), dims, _grid.palette, Vector3i.ZERO, dims, BODY_VOXEL, BODY_ORIGIN - Vector3.UP * ARMATURE_HEIGHT, Vector3i.ZERO, _weights)


func _show_body(arrays: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	body.mesh = mesh


func _rebuild() -> void:
	if _task >= 0:
		_stale = true
		return
	_stale = false
	_task = WorkerThreadPool.add_task(func() -> void: _result = _build_body(), true)


## One spoonful less, for good. `age` 0 is right now, 1 is a day later. Returns what was taken.
func _take_spoonful(which: int, age: float) -> VoxelGrid:
	var s: Array = SPOONFULS[which]
	var middle: Vector3 = s[0]
	var size: Vector3 = s[1]
	var turn := Basis(Vector3.BACK, s[2]).inverse()
	_full = _full.duplicate_grid()
	var colors := {10: FRESH_CUT.lerp(OLD_CUT, age), 11: FRESH_CUT.lightened(0.16).lerp(OLD_CUT.lightened(0.14), age), 12: Color(0.98, 0.96, 0.82).lerp(OLD_EDGE, age)}
	for k: int in colors:
		_full.palette[k] = Color((colors[k] as Color).srgb_to_linear(), 0.0)
	var taken := VoxelGrid.create(Vector3i(_full.nx, _full.ny, _full.nz), _full.palette)
	var reach := maxf(size.x, size.y) + 3.0
	for z in range(maxi(0, int(middle.z - size.z) - 2), _full.nz):
		for y in range(maxi(0, int(middle.y - reach)), mini(_full.ny, int(middle.y + reach) + 1)):
			for x in range(maxi(0, int(middle.x - reach)), mini(_full.nx, int(middle.x + reach) + 1)):
				var i := _full.index(x, y, z)
				if _full.cells[i] == 0:
					continue
				var p := turn * (Vector3(x, y, z) + Vector3.ONE * 0.5 - middle)
				var d := Vector3(p.x / size.x, p.y / size.y, p.z / size.z).length()
				if d < 1.0:
					taken.cells[i] = 11 if (x + y) % 3 == 0 else 10
					_full.cells[i] = 0
				elif d < 1.0 + 1.7 / size.x and _full.cells[i] != 1:  # the marks of a spoon run the way it was pulled
					_full.cells[i] = 11 if posmod(floori(p.x + 40.0), 4) < 1 else 10
				if _full.cells[i] > 1 and z >= _full.nz - 2 and d >= 1.0 and d < 1.0 + 2.1 / size.x:
					_full.cells[i] = 12
	return taken


## The same while everybody is watching.
func spoon_out(which: int, age := 0.0) -> VoxelGrid:
	var taken := _take_spoonful(which, age)
	_grid = _full.duplicate_grid()
	_bitten.clear()
	_rebuild()
	return taken


## Takes a bite out of the side facing `from` (a direction in world space).
func bite(from: Vector3) -> void:
	var toward := (_skeleton.global_basis.inverse() * from).normalized()
	var middle := Vector3(_full.nx, _full.ny, _full.nz) * 0.5
	var best := -1
	var score := -INF
	for i in BITES.size():
		if _bitten.any(func(old: Dictionary) -> bool: return old.spot == i):
			continue
		var b := BITES[i]
		var s := (Vector3(b.x, b.y, b.z) - middle).normalized().dot(toward) + randf() * 0.5
		if s > score:
			score = s
			best = i
	if best < 0:
		return
	var spot := BITES[best]
	var at := Vector3(spot.x, spot.y, spot.z)
	var gone := PackedInt32Array()
	for z in _grid.nz:
		for y in range(maxi(0, int(at.y - spot.w) - 1), mini(_grid.ny, int(at.y + spot.w) + 2)):
			for x in _grid.nx:
				var i := _grid.index(x, y, z)
				if _grid.cells[i] != 0 and Vector3(x, y, z).distance_squared_to(at) < spot.w * spot.w * randf_range(0.75, 1.15):
					gone.append(i)
	var where := _skeleton.global_transform * (BODY_ORIGIN - Vector3.UP * ARMATURE_HEIGHT + at * BODY_VOXEL)
	for k in range(0, gone.size(), maxi(1, gone.size() / 40)):
		Debris.add(where, from * -2.5 + Vector3.UP * 2.0, _grid.palette[_grid.cells[gone[k]]], 0.09, 2.6)
	for i in gone:
		_grid.cells[i] = 0
	_bitten.append({"spot": best, "cells": gone})
	_rebuild()


## Grows the oldest bites back.
func heal(bites: int) -> void:
	for n in mini(bites, _bitten.size()):
		var b: Dictionary = _bitten.pop_front()
		for i: int in b.cells:
			_grid.cells[i] = _full.cells[i]
	_rebuild()


## Where a voxel of his body is right now.
func place_of(at: Vector3) -> Vector3:
	return _skeleton.global_transform * (BODY_ORIGIN - Vector3.UP * ARMATURE_HEIGHT + at * BODY_VOXEL)


## The middle of what is left of the sticker on his back.
func label_place() -> Vector3:
	return place_of(Vector3(8.6 if not is_the_other else _full.nx - 9.6, 21.0, 4.0))


## In his hand the spoon looks this way: where the bowl is, as he sees it (-z is in front of him).
func point_spoon(way: Vector3) -> void:
	var up := way.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	_spoon_held.basis = Basis(up.cross(side), up, side).orthonormalized()


## Before he wakes up he is just half an avocado.
func undress() -> void:
	pose.arms = Vector2.ZERO
	pose.legs = 0.0
	_rig.position.y = -LEG
	show_face(0, false)


func show_face(eyes: int, mouth: bool) -> void:
	for i in _eyes.size():
		_eyes[i].visible = i < eyes
	_mouth.visible = mouth


func is_dressed() -> bool:
	return pose.legs >= 1.0


func bites_taken() -> int:
	return _bitten.size()


func set_brown(amount: float) -> void:
	_material.set_shader_parameter("brown", amount)


## Powder, soil, whatever he rolled through. 0 is clean.
func set_dust(color: Color, amount: float) -> void:
	_material.set_shader_parameter("dust", Color(color, clampf(amount, 0.0, 1.0)))


## The half that became toast, almost: two spoonfuls are missing, and he kept the spoon.
func dress_as_the_other() -> void:
	has_seed = false
	has_spoon = true
	calm = 0.45
	wear("plain")
	set_brown(0.14)


func flash(strength := 1.0) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		body.set_instance_shader_parameter("flash", v), strength, 0.0, 0.25)


func _update_seed() -> void:
	if belly_seed == null:
		return
	belly_seed.visible = has_seed and charge <= 0.0
	overhead_seed.visible = has_seed and charge > 0.0


## Where the seed sits, for popping it out.
func belly_position() -> Vector3:
	return _skeleton.global_transform * Vector3(0.0, 3.05 - ARMATURE_HEIGHT, 0.1)


# --- movement ---------------------------------------------------------------

## Picks one of the three original animations by speed.
func move(speed: float, on_floor: bool) -> void:
	var clip := &"Idle"
	var rate := 1.0
	if not on_floor:
		clip = &"Running"
		rate = 1.1
	elif speed > 3.2:
		clip = &"Running"
		rate = clampf(speed * 0.42, 1.6, 4.2)
	elif speed > 0.25:
		clip = &"Walking"
		rate = clampf(speed * 2.2, 1.5, 6.0)
	if _anim.current_animation != clip:
		_anim.play(clip, 0.14)
	_anim.speed_scale = rate


## Squashes (positive) or stretches (negative), then springs back.
func squash(amount: float) -> void:
	_squash = amount
	_squash_speed = 0.0


## Arm forward for a moment.
func shoot() -> void:
	_shot = 0.32


func set_mood(mood: Mood, seconds := 0.0) -> void:
	_mood = mood
	_mood_time = seconds


func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_show_body(_result)
		if _stale:
			_rebuild()
	var left := minf(delta, 0.2)
	while left > 0.0:  # small steps, or the spring explodes when the game stutters
		var step := minf(left, 1.0 / 90.0)
		_squash_speed += (-_squash * 420.0 - _squash_speed * 22.0) * step
		_squash += _squash_speed * step
		left -= step
	var s := clampf(_squash, -0.45, 0.45)
	_rig.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6) * UNIT
	_pretend(delta)
	_rig.position.y = -(1.0 - pose.legs) * LEG
	_shot -= delta
	# With the bow in hand the arm is always half raised, and goes all the way up for a shot.
	var ready_to_shoot := 0.62 if has_bow and bow_in_hand and not hanging and charge <= 0.0 else 0.0
	pose.shoot = move_toward(pose.shoot, 1.0 if _shot > 0.0 else ready_to_shoot, delta * (14.0 if _shot > 0.0 else 7.0))
	pose.panic = move_toward(pose.panic, 1.0 if (panic or slip > 0.4) and charge <= 0.0 and not hanging and _shot <= 0.0 else 0.0, delta * 7.0)
	pose.carry = move_toward(pose.carry, 1.0 if (has_seed and charge > 0.0) or (hanging and _shot <= 0.0) else 0.0, delta * 12.0)
	_bow.position = Vector3(0.0, 0.05, -1.34)
	_bow.rotation = Vector3(0.0, PI * 0.5, 0.0)
	if _bow_held.visible:
		_bow_held.position = to_local(_hand.global_position)
		_bow_held.rotation = Vector3(0.0, 0.0, lerpf(0.35, 0.12, pose.shoot)) if not hanging else Vector3(-0.9, 0.0, 0.2)
		_loaded.visible = loaded and _shot <= 0.0 and not hanging
	if _spoon_held and _spoon_held.visible:
		_spoon_held.position = to_local(_hand.global_position)
	overhead_seed.position = Vector3(0, lerpf(HEIGHT * 0.75, HEIGHT + 0.34, pose.carry), -0.05)
	overhead_seed.rotation += Vector3(delta * 5.0 * charge, delta * 2.0, 0)
	_animate_face(delta)


## Pulls everything in that an ordinary avocado does not have, and pops it out again.
func _pretend(delta: float) -> void:
	if not disguised and _hide <= 0.0:
		return
	var before := _hide
	_hide = move_toward(_hide, 1.0 if disguised else 0.0, delta * 8.0)
	pose.legs = 1.0 - _hide
	pose.arms = Vector2.ONE * (1.0 - _hide)
	if (before < 0.5) != (_hide < 0.5):
		var out := _hide < 0.5
		show_face(2 if out else 0, out)
		_bow.visible = out and has_bow and not bow_in_hand
		_bow_held.visible = out and has_bow and bow_in_hand
		squash(-0.18 if out else 0.3)


func _animate_face(delta: float) -> void:
	_blink -= delta
	var closed := 1.0 if _blink < 0.0 else (calm if _mood == Mood.HAPPY and not panic else 0.0)
	if _blink < -0.11:
		_blink = randf_range(1.6, 4.5)
	if _mood_time > 0.0:
		_mood_time -= delta
		if _mood_time <= 0.0:
			_mood = Mood.HAPPY
	var mood := _mood
	if mood == Mood.HAPPY and (panic or slip > 0.4):
		mood = Mood.WORRIED
	var wide := 0.0
	var frown := 0.0
	var open := 0.0
	match mood:
		Mood.WORRIED:
			wide = 1.0
			frown = 1.0
		Mood.EFFORT:
			closed = maxf(closed, 0.5)
			open = 0.5
		Mood.HURT:
			closed = 1.0
			frown = 1.0
			open = 1.0
	var k := 1.0 - exp(-delta * 22.0)
	for eye in _eyes:
		_blend(eye, "blink", closed, k)
		_blend(eye, "wide", wide * (1.0 - closed), k)
	_blend(_mouth, "frown", frown, k)
	_blend(_mouth, "open", open, k)


func _blend(mi: MeshInstance3D, key: String, target: float, k: float) -> void:
	var i := mi.find_blend_shape_by_name(key)
	if i >= 0:
		mi.set_blend_shape_value(i, lerpf(mi.get_blend_shape_value(i), target, k))
