extends Node3D
## The flying cubes. All of them live in one MultiMesh, so thousands cost one draw call.
## Autoload: call Debris.add(...) from anywhere.

const MAX := 2400
const GRAVITY := 22.0

## Inside of the room, set by the level so cubes bounce off the walls.
var floors := Callable()  ## a house with more than one: how high is it under this place?
var bounds := AABB(Vector3(-14, 0, -11), Vector3(28, 40, 22))

var _mm: MultiMesh
var _buf := PackedFloat32Array()
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _axis := PackedVector3Array()
var _angle := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _size := PackedFloat32Array()
var _life := PackedFloat32Array()
var _moving := PackedInt32Array()
var _is_moving := PackedByteArray()
var _next := 0
var _sweep := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	box.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = box
	_mm.instance_count = MAX
	_mm.custom_aabb = AABB(Vector3(-220, -70, -620), Vector3(440, 220, 900))  # the whole house, and what is hidden far away from it
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	_buf.resize(MAX * 16)
	_pos.resize(MAX)
	_vel.resize(MAX)
	_axis.resize(MAX)
	_angle.resize(MAX)
	_spin.resize(MAX)
	_size.resize(MAX)
	_life.resize(MAX)
	_is_moving.resize(MAX)
	_mm.buffer = _buf


func clear() -> void:
	_buf.fill(0.0)
	_life.fill(0.0)
	_is_moving.fill(0)
	_moving.clear()
	_mm.buffer = _buf


func add(at: Vector3, push: Vector3, color: Color, size: float, spread := 3.2) -> void:
	var i := _next
	_next = (_next + 1) % MAX
	_pos[i] = at
	_vel[i] = push * randf_range(0.25, 1.0) + Vector3(randf_range(-1, 1), randf_range(-0.2, 1.5), randf_range(-1, 1)) * spread
	_axis[i] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	_angle[i] = randf() * TAU
	_spin[i] = randf_range(-14, 14)
	_size[i] = size * randf_range(0.55, 1.0)
	_life[i] = randf_range(5.0, 12.0)
	var k := i * 16 + 12
	_buf[k] = color.r
	_buf[k + 1] = color.g
	_buf[k + 2] = color.b
	_buf[k + 3] = 1.0
	if _is_moving[i] == 0:
		_is_moving[i] = 1
		_moving.append(i)


## A puff of same-coloured cubes, for fur, dust, juice and landings.
func puff(at: Vector3, color: Color, amount: int, size := 0.09, spread := 3.0, push := Vector3.ZERO) -> void:
	var c := color.srgb_to_linear()
	for n in amount:
		add(at + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)), push, c * randf_range(0.8, 1.1), size, spread)
		_life[posmod(_next - 1, MAX)] = randf_range(0.5, 1.4)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var lo := bounds.position
	var hi := bounds.end
	var still_moving := PackedInt32Array()
	for i in _moving:
		var life := _life[i] - delta
		_life[i] = life
		var s := _size[i]
		if life <= 0.0:
			_is_moving[i] = 0
			_write(i, Basis.from_scale(Vector3.ZERO), _pos[i])
			continue
		if life < 0.4:
			s *= life / 0.4
		var v := _vel[i]
		v.y -= GRAVITY * delta
		var p := _pos[i] + v * delta
		var half := s * 0.5
		var rest := false
		var ground: float = floors.call(p) if floors.is_valid() else lo.y
		if p.y < half + ground and p.y > ground - 1.5:
			p.y = half + ground
			if v.y < -2.5:
				v = Vector3(v.x * 0.6, v.y * -0.36, v.z * 0.6)
				_spin[i] *= 0.6
			else:
				v = Vector3(v.x * 0.8, 0.0, v.z * 0.8)
				_spin[i] *= 0.7
				rest = v.length_squared() < 0.05
		if p.x < lo.x + half or p.x > hi.x - half:
			p.x = clampf(p.x, lo.x + half, hi.x - half)
			v.x *= -0.4
		if p.z < lo.z + half or p.z > hi.z - half:
			p.z = clampf(p.z, lo.z + half, hi.z - half)
			v.z *= -0.4
		_pos[i] = p
		_vel[i] = v
		_angle[i] += _spin[i] * delta
		if rest and life > 0.4:
			_is_moving[i] = 0
			_write(i, Basis(Vector3.UP, _angle[i]).scaled(Vector3.ONE * s), p)
		else:
			_write(i, Basis(_axis[i], _angle[i]).scaled(Vector3.ONE * s), p)
			still_moving.append(i)
	_moving = still_moving
	# Cubes at rest only need an occasional look to see if it is time to shrink away.
	for n in 60:
		_sweep = (_sweep + 1) % MAX
		if _is_moving[_sweep] == 0 and _life[_sweep] > 0.0:
			_life[_sweep] -= delta * MAX / 60.0
			if _life[_sweep] <= 0.4:
				_life[_sweep] = 0.4
				_is_moving[_sweep] = 1
				_moving.append(_sweep)
	_mm.buffer = _buf


func _write(i: int, b: Basis, p: Vector3) -> void:
	var k := i * 16
	_buf[k] = b.x.x
	_buf[k + 1] = b.y.x
	_buf[k + 2] = b.z.x
	_buf[k + 3] = p.x
	_buf[k + 4] = b.x.y
	_buf[k + 5] = b.y.y
	_buf[k + 6] = b.z.y
	_buf[k + 7] = p.y
	_buf[k + 8] = b.x.z
	_buf[k + 9] = b.y.z
	_buf[k + 10] = b.z.z
	_buf[k + 11] = p.z
