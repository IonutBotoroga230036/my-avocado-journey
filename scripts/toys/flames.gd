class_name Flames
extends MultiMeshInstance3D
## Fire made of little cubes: white, yellow, orange, red, gone. Unlike Debris they rise.
##
## One of these is enough for everything that burns in one place. Call puff() as often as you like.

const MAX := 260
const AXIS := Vector3(0.6, 0.0, 0.8)  ## they tumble around this
const COLORS: Array[Color] = [Color(1.55, 1.15, 0.45), Color(1.5, 0.72, 0.12), Color(1.25, 0.30, 0.04), Color(0.70, 0.09, 0.03), Color(0.10, 0.09, 0.09)]

var light: OmniLight3D

var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _next := 0
var _glow := 0.0
var _busy := false


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = box
	multimesh.instance_count = MAX
	multimesh.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 80, 120))
	for list: Variant in [_at, _way]:
		list.resize(MAX)
	_age.resize(MAX)
	_life.resize(MAX)
	_size.resize(MAX)
	for i in MAX:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.58, 0.22)
	light.light_energy = 0.0
	light.omni_range = 8.0
	light.light_volumetric_fog_energy = 0.0
	light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(light)


## `push` is where the fire is blown to, `heat` makes it brighter and longer.
func puff(at: Vector3, amount: int, size := 0.16, push := Vector3.ZERO, spread := 1.6, heat := 1.0) -> void:
	for n in amount:
		var i := _next
		_next = (_next + 1) % MAX
		_at[i] = at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * size
		_way[i] = push * randf_range(0.5, 1.0) + Vector3(randf_range(-1, 1), randf_range(-0.4, 1.0), randf_range(-1, 1)) * spread
		_age[i] = 0.0
		_life[i] = randf_range(0.28, 0.62) * heat
		_size[i] = size * randf_range(0.7, 1.35)
	light.global_position = at + Vector3.UP * 0.4
	_glow = maxf(_glow, clampf(amount / 5.0, 0.7, 5.0) * heat)
	_busy = true


func _process(delta: float) -> void:
	if not _busy:
		return
	_glow = move_toward(_glow, 0.0, delta * 9.0)
	light.light_energy = _glow * randf_range(0.8, 1.1)
	var alive := false
	for i in MAX:
		if _life[i] <= 0.0:
			continue
		_age[i] += delta
		var k := _age[i] / _life[i]
		if k >= 1.0:
			_life[i] = 0.0
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		alive = true
		_way[i] = _way[i] * exp(-3.2 * delta) + Vector3.UP * 9.0 * delta
		_at[i] += _way[i] * delta
		var s := _size[i] * (1.0 - k * k) * (1.0 + k * 0.5)
		multimesh.set_instance_transform(i, Transform3D(Basis(AXIS, _age[i] * 7.0 + i).scaled(Vector3.ONE * s), _at[i]))
		var c := k * (COLORS.size() - 1)
		multimesh.set_instance_color(i, COLORS[int(c)].lerp(COLORS[mini(int(c) + 1, COLORS.size() - 1)], c - int(c)))
	_busy = alive or _glow > 0.0
