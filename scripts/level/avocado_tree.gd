class_name AvocadoTree
extends Node3D
## It started as a stone. How old it is goes from 0, two leaves, to 1, and then it is taller than the house.

const TALL := 46.0
const V := 0.34

var age := 1.0:
	set(value):
		age = value
		_grow()
var fruit := true:
	set(value):
		fruit = value
		_grow()
var look: ShaderMaterial
var hanging: Array[Node3D] = []

var _trunk: MeshInstance3D
var _limbs: Array[Node3D] = []
var _crown: MultiMeshInstance3D
var _young: Node3D
var _spots: Array[Transform3D] = []
var _hang: Array[Vector3] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	look = ShaderMaterial.new()
	look.shader = preload("res://shaders/leaves.gdshader")
	look.set_shader_parameter("gust", 0.16)
	var g := VoxelGrid.load_vox("res://assets/props/soil/trunk.vox")
	_trunk = MeshInstance3D.new()
	_trunk.mesh = VoxelMesher.whole_mesh(g, V, Vector3(-30, -3, -30) * V)
	_trunk.material_override = VoxelBody.PROP_MATERIAL
	add_child(_trunk)
	await Loading.breath()
	for l: Array in [["branch_a", 0.62, 0.3, 0.30], ["branch_b", 0.70, 2.5, 0.30], ["branch_a", 0.80, 4.2, 0.28], ["branch_b", 0.88, 5.6, 0.26], ["branch_a", 0.94, 1.6, 0.24]]:
		var b := MeshInstance3D.new()
		var file := "res://assets/props/soil/%s.vox" % l[0]
		var size := VoxelGrid.load_vox(file)
		b.mesh = VoxelMesher.model(file, l[3], Vector3(-7.0, -7.0, -size.nz * 0.5) * float(l[3]))
		b.material_override = VoxelBody.PROP_MATERIAL
		b.position = Vector3(0.6, float(l[1]) * 38.0, 0)
		b.rotation.y = l[2]
		_trunk.add_child(b)
		_limbs.append(b)
	# The crown: long leaves that hang down a little.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var colors := PackedColorArray()
	for c: Array in [[0, 49, 0, 12.0], [-10, 43, 3, 9.0], [10, 44, -3, 9.5], [3, 42, 11, 9.0], [-3, 43, -11, 9.0], [-7, 53, -4, 8.0], [7, 54, 4, 8.0], [13, 38, 6, 6.5], [-14, 37, -4, 6.5], [0, 58, 0, 7.0], [6, 37, -12, 6.5], [-7, 37, 11, 6.5], [-7.4, 32.5, -8.8, 5.0]]:
		var mid := Vector3(c[0], c[1], c[2])
		var r: float = c[3]
		for i in int(r * r * 4.0):
			var way := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			var at := mid + way * r * rng.randf_range(0.66, 1.03) * Vector3(1, 0.86, 1)
			var turn := Basis(Vector3.UP, atan2(way.x, way.z) + rng.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, rng.randf_range(0.1, 1.0)) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.6))
			var big := rng.randf_range(0.75, 1.25)
			_spots.append(Transform3D(turn.scaled(Vector3.ONE * big), at))
			var light := clampf(0.42 + 0.40 * way.y + rng.randf_range(-0.28, 0.28), 0.0, 1.0)
			colors.append(Color8(30, 78, 40).lerp(Color8(112, 162, 62), light).srgb_to_linear())
		await Loading.breath()
	var one := BoxMesh.new()
	one.size = Vector3(0.62, 0.16, 1.7)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = one
	mm.instance_count = _spots.size()
	for i in _spots.size():
		mm.set_instance_transform(i, _spots[i])
		mm.set_instance_color(i, colors[i])
	_crown = MultiMeshInstance3D.new()
	_crown.multimesh = mm
	_crown.material_override = look
	_crown.extra_cull_margin = 4.0
	add_child(_crown)
	# And what all of this was about.
	var stem := StandardMaterial3D.new()
	stem.albedo_color = Color8(110, 120, 60)
	for p: Vector3 in [Vector3(-7.4, 27.4, -9.6), Vector3(-6.4, 33.2, 9.6), Vector3(-12.6, 32.0, 2.0), Vector3(2.4, 33.0, 13.6), Vector3(8.2, 32.6, 9.2), Vector3(13.0, 33.0, 0.4), Vector3(-9.0, 36.0, 12.6), Vector3(11.6, 38.6, 11.4), Vector3(-15.8, 38.4, 3.6), Vector3(0.6, 38.6, 16.4), Vector3(17.6, 40.4, 4.6), Vector3(-4.6, 44.0, 14.6), Vector3(7.4, 46.0, 14.0), Vector3(-12.8, 46.0, 8.6), Vector3(-1.0, 32.6, -12.4), Vector3(11.6, 32.2, -13.0), Vector3(-13.4, 34.2, -9.6), Vector3(4.4, 45.0, -12.6), Vector3(-4.6, 46.4, -12.8), Vector3(12.0, 42.4, -10.4), Vector3(-11.0, 42.6, -10.0), Vector3(1.4, 54.0, -11.4)]:
		var node := Node3D.new()
		add_child(node)
		node.position = p
		var rope := MeshInstance3D.new()
		var rod := BoxMesh.new()
		rod.size = Vector3(0.10, 1.5, 0.10)
		rope.mesh = rod
		rope.material_override = stem
		rope.position.y = -0.7
		node.add_child(rope)
		var a := MeshInstance3D.new()
		var g2 := VoxelGrid.load_vox("res://assets/props/avocado_whole.vox")
		a.mesh = VoxelMesher.model("res://assets/props/avocado_whole.vox", 1.75 / g2.ny)
		a.material_override = VoxelBody.PROP_MATERIAL
		a.position.y = -2.2
		node.add_child(a)
		node.rotation.y = p.x
		hanging.append(node)
		_hang.append(p)
	# The first two leaves, and a few more after a while.
	_young = Node3D.new()
	add_child(_young)
	_grow()


func _grow() -> void:
	if _young == null:
		return
	for c in _young.get_children():
		c.queue_free()
	var small := age < 0.34
	_young.visible = small
	_trunk.visible = not small
	_crown.visible = not small
	var big := lerpf(0.30, 1.0, smoothstep(0.34, 1.0, age))
	var thin := lerpf(0.13, 1.0, smoothstep(0.34, 1.0, age))
	_trunk.scale = Vector3(thin, big, thin)
	for b in _limbs:
		b.visible = age > 0.6
	_crown.scale = Vector3(big * lerpf(0.55, 1.0, smoothstep(0.34, 0.8, age)), big, big * lerpf(0.55, 1.0, smoothstep(0.34, 0.8, age)))
	for i in hanging.size():
		hanging[i].visible = fruit and age > 0.97 and not hanging[i].has_meta("gone")
	if small:
		_grow_young()


## Only a stem, and leaves in turns around it.
func _grow_young() -> void:
	var high := lerpf(1.3, 12.0, smoothstep(0.0, 0.34, age))
	var wide := lerpf(0.14, 0.5, age / 0.34)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color8(150, 170, 84).lerp(Color8(128, 108, 82), clampf(age * 4.0, 0.0, 1.0))
	wood.roughness = 0.9
	var pieces := maxi(3, int(high / 0.9))
	for i in pieces:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(wide, high / pieces + 0.05, wide)
		mi.mesh = box
		mi.material_override = wood
		mi.position = Vector3(0.10 * sin(i * 0.9) * (1.0 + high * 0.05), high * (i + 0.5) / pieces, 0.08 * cos(i * 1.3))
		_young.add_child(mi)
	var many := 2 if age < 0.03 else int(lerpf(4, 26, age / 0.34))
	for i in many:
		var leaf := MeshInstance3D.new()
		var young := i >= many - 4 or age < 0.03
		var model := "res://assets/props/soil/%s.vox" % ("leaf_young" if young else "leaf_big")
		var g := VoxelGrid.load_vox(model)
		var v := lerpf(0.040, 0.075, age / 0.34) * (1.25 if age < 0.03 else 1.0)
		leaf.mesh = VoxelMesher.model(model, v, Vector3(-g.nx * 0.5, 0, 0) * v)
		leaf.material_override = VoxelBody.PROP_MATERIAL
		var k := float(i) / maxi(many - 1, 1)
		var y := high * (1.0 if many == 2 else lerpf(0.38, 1.0, k))
		leaf.position = Vector3(0, y, 0)
		leaf.rotation = Vector3(-0.55 if many == 2 else lerpf(0.30, -0.75, k), PI * i + 0.3 if many == 2 else i * 2.4, 0)
		_young.add_child(leaf)


## Somebody wants to live here.
func make_room(at: Vector3, far: float) -> void:
	for i in _spots.size():
		if _spots[i].origin.distance_to(at) < far:
			_crown.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), _spots[i].origin))
	for n in hanging:
		if n.position.distance_to(at) < far:
			n.visible = false
			n.set_meta("gone", true)


## The one that is easiest to reach.
func lowest() -> Node3D:
	return hanging[0] if not hanging.is_empty() else null
