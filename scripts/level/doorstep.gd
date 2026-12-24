@tool
class_name Doorstep
extends Level
## Behind the cat flap: one stone step, a lot of grass, and all of the sky. He gets two seconds of it.

const AT := Vector3(0, 0, 480)  ## far away from the room
const V := 0.15
const FLAP := Rect2i(98, 4, 44, 48)  ## in the wall, in voxels: the same one as in the kitchen
const DOOR := Vector3(3.0, 0.6, 0.0)  ## where he comes out, seen from AT

var flap: Node3D


func _ready() -> void:
	position = AT
	bounds = AABB(AT + Vector3(-60, 0, -2), Vector3(120, 80, 90))
	_build_wall()
	_build_ground()
	_build_green()
	KidsRoom.add_sky(self, Vector3(0, 0, 20), 150.0)
	for c: Array in [[Vector3(-34, 46, 88), 24.0], [Vector3(30, 60, 96), 34.0], [Vector3(-6, 84, 60), 30.0], [Vector3(60, 40, 70), 22.0]]:
		for k in 3:
			_flat_box((c[0] as Vector3) + Vector3((k - 1) * 6.0, k * 2.6 - 2.6, 0), Vector3(float(c[1]) * (1.0 - 0.24 * k), 5.0, 9.0 - k * 2.0), Color(0.98, 0.99, 1.0), true)


func _build_wall() -> void:
	const NX := 240
	const NY := 130
	var brick := Color8(186, 100, 76)
	var pal := VoxelGrid.make_palette({1: brick, 2: brick.darkened(0.10), 3: Color8(206, 190, 170), 4: Color8(150, 148, 144), 5: brick.lightened(0.10)})
	var g := VoxelGrid.create(Vector3i(NX, NY, 2), pal)
	for y in NY:
		for x in NX:
			if FLAP.has_point(Vector2i(x, y)):
				continue
			var row := y / 8
			var c: int = 3 if y % 8 == 0 or (x + (row % 2) * 10) % 20 == 0 else [1, 1, 2, 5][hash(Vector2i((x + (row % 2) * 10) / 20, row)) % 4]
			if y < 4:
				c = 4
			g.cells[g.index(x, y, 1)] = c
			g.cells[g.index(x, y, 0)] = c
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-NX * 0.5, 0, -2) * V)
	mi.material_override = VoxelBody.MATERIAL
	add_child(mi)
	var fx := (FLAP.position.x + FLAP.size.x * 0.5 - NX * 0.5) * V
	var top := (FLAP.position.y + FLAP.size.y) * V
	_flat_box(Vector3(fx, top * 0.5, -1.2), Vector3(8.0, top, 0.1), Color(0.02, 0.02, 0.03), true)  # it is dark in there
	flap = Node3D.new()
	flap.position = Vector3(fx, top, -0.1)
	add_child(flap)
	var leaf := VoxelGrid.load_vox("res://assets/props/fine/flap.vox")
	var door := MeshInstance3D.new()
	door.mesh = VoxelMesher.whole_mesh(leaf, V, Vector3(-leaf.nx * 0.5, -leaf.ny, -leaf.nz * 0.5) * V)
	door.material_override = VoxelBody.MATERIAL
	door.rotation.y = PI
	flap.add_child(door)
	var frame := MeshInstance3D.new()
	frame.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/flap_frame.vox"), V, Vector3(-28, 0, -3) * V)
	frame.material_override = VoxelBody.MATERIAL
	frame.rotation.y = PI
	frame.position = Vector3(fx, FLAP.position.y * V, 0.12)
	add_child(frame)


func _build_ground() -> void:
	_flat_box(Vector3(0, -0.5, 60), Vector3(200, 1.0, 124), Color8(118, 158, 66), false).position.y = -0.52
	var stone := VoxelGrid.create(Vector3i(110, 4, 44), VoxelGrid.make_palette({1: Color8(176, 172, 164), 2: Color8(162, 158, 150), 3: Color8(190, 186, 178)}))
	for z in 44:
		for x in 110:
			for y in 4:
				if y == 3 and (x < 1 or x > 108 or z > 42):
					continue
				stone.cells[stone.index(x, y, z)] = [1, 1, 1, 2, 3][hash(Vector3i(x / 2, y, z / 2)) % 5]
	var step := MeshInstance3D.new()
	step.mesh = VoxelMesher.whole_mesh(stone, V, Vector3(-55, 0, 0) * V)
	step.material_override = VoxelBody.MATERIAL
	step.position = Vector3(DOOR.x, 0, 0)
	add_child(step)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:  # stepping stones
		_flat_box(Vector3(DOOR.x + 2.0 + sin(i * 0.9) * 2.0, 0.02, 10.5 + i * 6.4), Vector3(4.6 + rng.randf(), 0.16, 3.8 + rng.randf()), Color8(170, 168, 160).darkened(rng.randf() * 0.12), false)


## Grass, flowers, a fence and a tree.
func _build_green() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var blades := MultiMesh.new()
	blades.transform_format = MultiMesh.TRANSFORM_3D
	blades.use_colors = true
	var blade := BoxMesh.new()
	blade.size = Vector3(0.13, 1.0, 0.13)
	var green := StandardMaterial3D.new()
	green.vertex_color_use_as_albedo = true
	green.vertex_color_is_srgb = true
	green.roughness = 0.9
	blade.material = green
	blades.mesh = blade
	blades.instance_count = 5200
	for i in blades.instance_count:
		var far := pow(rng.randf(), 1.7)
		var at := Vector3(rng.randf_range(-34, 40), 0, 0.6 + far * 46.0)
		if (absf(at.x - DOOR.x) < 8.7 and at.z < 7.2) or (absf(at.x - DOOR.x - 2.0) < 3.6 and at.z > 7.0 and at.z < 52.0):
			at.x += 14.0 * signf(at.x - DOOR.x + 0.01)
		var high := rng.randf_range(0.5, 1.7)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.22, 0.22))) * Basis.from_scale(Vector3(1, high, 1))
		blades.set_instance_transform(i, Transform3D(turn, at + Vector3.UP * high * 0.45))
		blades.set_instance_color(i, Color8(104, 150, 58).lerp(Color8(156, 192, 82), rng.randf()))
	var lawn := MultiMeshInstance3D.new()
	lawn.multimesh = blades
	lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lawn)
	for i in 26:
		var at := Vector3(rng.randf_range(-26, 32), 1.5, rng.randf_range(5, 30))
		if absf(at.x - DOOR.x - 1.0) < 8.6 and at.z < 12.0:
			continue
		_flat_box(at, Vector3(0.55, 0.22, 0.55), [Color8(250, 246, 240), Color8(250, 214, 90), Color8(240, 140, 150)][i % 3], false)
		_flat_box(at + Vector3.UP * 0.14, Vector3(0.22, 0.16, 0.22), Color8(240, 180, 60), false)
	for thing: Array in [["tree_out", Vector3(-26, 14.0, 44), 0.27, 0.4], ["tree_out", Vector3(36, 17.0, 56), 0.34, 1.2], ["fence", Vector3(-30, 4.6, 66), 0.27, PI], ["fence", Vector3(2, 4.6, 66), 0.27, PI], ["fence", Vector3(34, 4.6, 66), 0.27, PI], ["fence", Vector3(-62, 4.6, 66), 0.27, PI], ["fence", Vector3(66, 4.6, 66), 0.27, PI]]:
		var mi := MeshInstance3D.new()
		mi.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/fine/%s.vox" % thing[0]), thing[2])
		mi.material_override = VoxelBody.MATERIAL
		mi.position = thing[1]
		mi.rotation.y = thing[3]
		add_child(mi)
	for hedge: Array in [[-46.0, 44.0, 15.0], [-4.0, 40.0, 18.0], [40.0, 48.0, 16.0]]:
		_flat_box(Vector3(hedge[0], float(hedge[2]) * 0.5, 78), Vector3(hedge[1], hedge[2], 10), Color8(110, 154, 88), false)


func open_flap(seconds := 0.6) -> void:
	var t := create_tween()
	t.tween_property(flap, "rotation:x", -1.15, seconds * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(flap, "rotation:x", 0.35, seconds * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(flap, "rotation:x", -0.16, seconds * 0.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(flap, "rotation:x", 0.0, seconds * 0.6).set_trans(Tween.TRANS_SINE)
