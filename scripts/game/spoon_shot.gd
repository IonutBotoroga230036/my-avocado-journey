class_name SpoonShot
extends Node3D
## One half, one spoon, and darkness all around. It is shown on the morning when it happens, and for
## half a second when somebody sees the scar.

const AT := Vector3(0, -96, 0)  ## far below every floor
const FOV := 27.0

var half: HeroModel

var _spoon: Node3D
var _piece: MeshInstance3D
var _digging: Tween


func _ready() -> void:
	position = AT
	var dark := MeshInstance3D.new()
	var room := BoxMesh.new()
	room.size = Vector3(26, 26, 26)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.030, 0.022, 0.018)
	black.cull_mode = BaseMaterial3D.CULL_FRONT
	black.disable_fog = true
	room.material = black
	dark.mesh = room
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(dark)
	for lamp: Array in [[Vector3(-1.7, 2.3, 0.7), Color(1.0, 0.86, 0.66), 2.6], [Vector3(2.2, 1.2, -1.6), Color(0.66, 0.80, 1.0), 1.1]]:
		var l := OmniLight3D.new()
		l.position = lamp[0]
		l.light_color = lamp[1]
		l.light_energy = lamp[2]
		l.omni_range = 7.0
		l.shadow_enabled = true
		l.light_volumetric_fog_energy = 0.0
		add_child(l)
	_thing("film/board", 0.056, Vector3(0.0, -0.66, 0.1), Vector3(0, PI * 0.5, 0))
	half = HeroModel.new()
	half.is_the_other = true
	add_child(half)
	half.undress()
	half.has_seed = false
	half.wear("plain")
	half.rotation.x = PI * 0.5  # flat on his back
	half.position = Vector3(0, 0, -0.6)
	_spoon = Node3D.new()
	_spoon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spoon)
	var g := VoxelGrid.load_vox("res://assets/props/film/teaspoon.vox")
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, HeroModel.SPOON_VOXEL, Vector3(-g.nx * 0.5, -72.6, -4.0) * HeroModel.SPOON_VOXEL)
	mi.material_override = VoxelBody.MATERIAL
	_spoon.add_child(mi)
	_spoon.visible = false


func _thing(model: String, voxel: float, at: Vector3, turn: Vector3) -> void:
	var g := VoxelGrid.load_vox("res://assets/props/%s.vox" % model)
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, voxel, Vector3(-g.nx * 0.5, 0, -g.nz * 0.5) * voxel)
	mi.material_override = VoxelBody.MATERIAL
	mi.position = at
	mi.rotation = turn
	add_child(mi)


## In the middle of a spoonful: x across, y the way it is pulled, z out of him.
func _frame(which: int) -> Transform3D:
	var s: Array = HeroModel.SPOONFULS[which]
	var b := half._skeleton.global_basis.orthonormalized() * Basis(Vector3.BACK, s[2])
	return Transform3D(b, half.place_of(Vector3((s[0] as Vector3).x, (s[0] as Vector3).y, 18.5)))


## Where the camera has to be: [from, look at].
func view(which := 0) -> Array:
	var f := _frame(which)
	if which == 0:
		return [f * Vector3(-0.42, -0.95, 0.72), f * Vector3(0.0, 0.06, 0.04)]
	return [f * Vector3(-0.62, -0.62, 0.80), f * Vector3(0.0, 0.08, 0.04)]


## In, through, and up with it. `k` goes from 0 to 1.
func _pose(k: float, f: Transform3D, size: Vector3) -> void:
	var a := lerpf(1.30, -0.10, smoothstep(0.12, 0.72, k))
	var y := lerpf(-size.y * 0.80, size.y * 0.62, smoothstep(0.18, 0.75, k))
	var z := lerpf(0.42, -size.z * 0.10, smoothstep(0.0, 0.22, k))
	z -= size.z * 0.78 * sin(PI * clampf((k - 0.15) / 0.60, 0.0, 1.0))
	z += 0.62 * smoothstep(0.70, 1.0, k)
	_spoon.global_transform = Transform3D(f.basis * Basis(Vector3.RIGHT, -a), f * Vector3(0, y, z))


func dig(which: int, seconds: float) -> void:
	if _digging:
		_digging.kill()
	var f := _frame(which)
	var size: Vector3 = (HeroModel.SPOONFULS[which][1] as Vector3) * HeroModel.BODY_VOXEL * HeroModel.UNIT
	if _piece:
		_piece.queue_free()
		_piece = null
	_spoon.visible = true
	_pose(0.0, f, size)
	_digging = create_tween()
	_digging.tween_method(func(k: float) -> void:
		_pose(k, f, size)
		if _piece == null and k > 0.44:
			_take(which), 0.0, 1.0, seconds)


func _take(which: int) -> void:
	var taken := half.spoon_out(which)
	var v := HeroModel.BODY_VOXEL * HeroModel.UNIT
	_piece = MeshInstance3D.new()
	_piece.mesh = VoxelMesher.whole_mesh(taken, v, Vector3.ZERO)
	_piece.material_override = VoxelBody.MATERIAL
	add_child(_piece)
	_piece.global_transform = Transform3D(half._skeleton.global_basis.orthonormalized(), half.place_of(Vector3.ZERO))
	_piece.reparent(_spoon, true)
	Sfx.play("squish", 0.8, 0.8)
	Debris.puff(_spoon.global_position + Vector3.UP * 0.05, HeroModel.FRESH_CUT, 5, 0.025, 0.8, Vector3.UP * 0.8)
