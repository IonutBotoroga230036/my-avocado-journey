class_name Chopper
extends Node3D
## Mom's biggest knife, and an onion. She cuts from left to right, waits a moment because her eyes
## hurt, and starts again. She does not know that somebody has to get past here.
##
## Once he is through, she pushes everything that lies on the board to the other end, and him with it.

signal chopped(x: float)
signal cried  ## the end of a row: nobody can see anything now
signal starts_pushing
signal pushed_off(with_him: bool)

enum State { REST, CHOP, WAIT, BACK, TURN, PUSH, AWAY }

const TOP := 1.8  ## the board
const FROM := -66.4
const TO := -49.6
const STEP := 1.4
const BEAT := 0.47  ## seconds from one chop to the next
const PAUSE := 2.0
const HIGH := 5.4  ## how far she lifts it
const END := -28.6
const ONION := Vector3(-58.0, TOP, -1.0)
const SLICES := 7

var hero: Avocado
var other: OtherHalf
var counter: Counter
var state := State.REST
var x := FROM
var blade: Node3D
var handle: Node3D  ## where her hand goes
var push_speed := 5.4

var _t := 0.0
var _from_x := FROM
var _to_x := FROM
var _y := 9.0
var _wall: AnimatableBody3D
var _solid: CollisionShape3D
var _shade: MeshInstance3D
var _onion: VoxelBody
var _cut := 0
var _slices: Array[VoxelBody] = []
var _caught := 0.0
var _struck := false
var _steel: MeshInstance3D
var _hide := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	blade = Node3D.new()
	add_child(blade)
	var g := VoxelGrid.load_vox("res://assets/props/counter/knife.vox")
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, 0.2, Vector3(-65.0, -1.2, -3.5) * 0.2)
	mi.material_override = VoxelBody.SHINY.metal
	mi.rotation.y = -PI * 0.5
	blade.add_child(mi)
	_steel = mi
	handle = Node3D.new()
	handle.position = Vector3(0, 5.0, 17.6)
	blade.add_child(handle)
	_wall = AnimatableBody3D.new()
	_wall.sync_to_physics = false
	_wall.collision_layer = 0b10
	_wall.collision_mask = 0
	_solid = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 6.4, 26.0)
	_solid.shape = box
	_solid.position = Vector3(0, 3.2, 0)
	_solid.disabled = true
	_wall.add_child(_solid)
	add_child(_wall)
	_shade = MeshInstance3D.new()
	var dark := BoxMesh.new()
	dark.size = Vector3(1, 0.02, 25.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.05, 0.02, 0.0, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.material = mat
	_shade.mesh = dark
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shade)
	_place(FROM, 12.0)
	new_onion()


func new_onion() -> void:
	if is_instance_valid(_onion):
		_onion.queue_free()
	_onion = counter.make("counter/onion_half", ONION, 0.2, VoxelBody.Anchor.FLOOR, "plant")
	_onion.name = "Onion"
	_onion.toughness = 1.4
	_cut = 0


func onion() -> VoxelBody:
	return _onion if is_instance_valid(_onion) else null


func start() -> void:
	_go(State.CHOP)
	_from_x = FROM - STEP
	_to_x = FROM


func _go(to: State) -> void:
	state = to
	_t = 0.0
	_struck = false


func _place(at: float, high: float) -> void:
	x = at
	_y = high
	blade.position = Vector3(at, TOP + high, -0.6)
	_wall.position = blade.position


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		State.CHOP: _chop()
		State.WAIT:
			_place(x, HIGH + 1.6 + 0.12 * sin(_t * 5.0))
			blade.rotation.x = 0.05 * sin(_t * 3.0)
			if _t > PAUSE:
				blade.rotation.x = 0.0
				_from_x = x
				_go(State.BACK)
		State.BACK:
			var k := smoothstep(0.0, 1.0, _t / 1.0)
			_place(lerpf(_from_x, FROM, k), lerpf(HIGH + 1.6, HIGH, k) + 3.0 * sin(k * PI))
			if _t >= 1.0:
				if onion() == null or _cut > 40:
					new_onion()
					Sfx.play_at("wood", ONION, 0.6, 1.4)
				start()
		State.TURN:
			var k := smoothstep(0.0, 1.0, _t / 0.75)
			_place(lerpf(_from_x, TO - 1.6, k), lerpf(_y if _t < 0.02 else HIGH, 0.0, k))
			if _t >= 0.75:
				_solid.disabled = false
				Sfx.play_at("shing", blade.global_position + Vector3.UP * 3.0, 1.2, 0.7)
				_go(State.PUSH)
		State.PUSH: _push(delta)
		State.AWAY:
			var k := smoothstep(0.0, 1.0, _t / 1.6)
			blade.position = Vector3(lerpf(END, 60.0, k), TOP + 1.0 + 22.0 * sin(k * PI * 0.5), -0.6)
			_wall.position = blade.position
			if _t > 1.7:
				blade.visible = false
				_go(State.REST)
	_show_shade()


## Up and over to the next line, a moment of nothing, and down.
func _chop() -> void:
	var k := _t / BEAT
	if k < 0.60:
		var up := smoothstep(0.0, 1.0, k / 0.60)
		_place(lerpf(_from_x, _to_x, up), HIGH * sin(up * PI * 0.5))
		_solid.disabled = true
	elif k < 0.70:
		_place(_to_x, HIGH)
	elif k < 0.80:
		_place(_to_x, HIGH * (1.0 - (k - 0.70) / 0.10))
	elif not _struck:
		_struck = true
		_place(_to_x, 0.0)
		_land()
	if k >= 1.0:
		_from_x = _to_x
		_to_x += STEP
		_go(State.CHOP)
		if _from_x >= TO - 0.1:
			_go(State.WAIT)
			cried.emit()


func _land() -> void:
	_solid.disabled = false
	_slice(x)
	Sfx.play_at("chop", Vector3(x, TOP, hero.global_position.z), 1.0, randf_range(0.92, 1.06))
	var gap := absf(hero.global_position.x - x)
	if gap < 14.0:
		get_tree().call_group("camera_shaker", "shake", 0.10 + 0.22 * (1.0 - gap / 14.0))
	if gap < 0.85 and hero.global_position.y < TOP + 6.0 and hero.global_position.y > TOP - 0.6:
		hero.take_hit(Vector3(signf(x - hero.global_position.x + 0.01), 0, 0), 12.0, 9.0)
	if other and absf(other.global_position.x - x) < 1.0 and other.global_position.y > TOP - 0.6:
		other.velocity = Vector3(9.0 * signf(other.global_position.x - x + 0.01), 8.0, 0)
		other.model.squash(-0.35)
	chopped.emit(x)


## Everything left of the knife is not part of the onion any more.
func _slice(line: float) -> void:
	var b := onion()
	if b == null:
		return
	var g := b.grid
	var n := clampi(roundi((line - b.global_position.x - b.origin.x) / b.voxel), 0, g.nx)
	if n <= _cut:
		return
	var slab := VoxelGrid.create(Vector3i(n - _cut, g.ny, g.nz), g.palette)
	var gone := PackedInt32Array()
	for z in g.nz:
		for y in g.ny:
			for i in range(_cut, n):
				var at := g.index(i, y, z)
				var v := g.cells[at]
				if v != 0:
					slab.cells[slab.index(i - _cut, y, z)] = v
					gone.append(at)
	var middle := b.global_position.x + b.origin.x + (_cut + n) * 0.5 * b.voxel
	_cut = n
	if gone.size() < 60:
		b.take_out(gone)
		return
	b.take_out(gone)
	var s := VoxelBody.new()
	s.kind = "plant"
	s.setup(slab, b.voxel * 0.94, VoxelBody.Anchor.LOOSE, Vector3(0.5, 0.0, 0.5))
	s.position = Vector3(middle - 0.35, TOP + 0.05, ONION.z)
	counter.add_body(s)
	s.linear_velocity = Vector3(-2.4, 1.0, randf_range(-1.0, 1.0))
	s.angular_velocity = Vector3(randf_range(-0.4, 0.4), randf_range(-0.6, 0.6), 2.2)
	Debris.puff(Vector3(line, TOP + 2.0, ONION.z), Color("f6f0e0"), 8, 0.10, 3.0)
	_slices.append(s)
	_slices = _slices.filter(func(v: Variant) -> bool: return is_instance_valid(v))
	if _slices.size() > SLICES:
		_slices.pop_front().crumble()


# --- everything into the bowl -----------------------------------------------------------------------------

func push_it_all() -> void:
	_from_x = x
	blade.rotation.x = 0.0
	_go(State.TURN)
	_caught = 0.0
	# There is more on this board than one can see.
	for i in 4:
		var ring := counter.make("counter/" + ("onion_ring" if i % 2 == 0 else "onion_ring_small"), Vector3(TO + 1.8 + i * 3.4, TOP + 2.6, [-6.0, 5.0, -1.0, 8.0][i]), 0.16, VoxelBody.Anchor.LOOSE, "plant")
		ring.rotation = Vector3(PI * 0.5, 0.5 * sin(i * 2.0), 0)
		ring.linear_velocity = Vector3(4.6 + i * 0.4, 0, 0)
		ring.angular_velocity = Vector3(0, 0, -3.0)
		_slices.append(ring)
	starts_pushing.emit()


func _push(delta: float) -> void:
	var speed := push_speed * smoothstep(0.0, 0.5, _t)
	_place(minf(x + speed * delta, END), 0.0)
	var at := hero.global_position
	if at.x < x + 0.72 and at.x > x - 1.4 and at.y > TOP - 0.5 and at.y < TOP + 6.2 and absf(at.z + 0.6) < 13.4:
		hero.global_position.x = x + 0.72
		hero.velocity.x = maxf(hero.velocity.x, speed)
		_caught += delta
		if fmod(_caught, 0.3) < delta:
			hero.model.squash(0.2)
			Sfx.play_at("land", at, 0.5, 0.8)
	if randf() < delta * 14.0:
		Debris.puff(Vector3(x + 0.6, TOP + 0.3, randf_range(-11, 10)), Color("f2ead8"), 1, 0.12, 1.4, Vector3(4, 2, 0))
	if x < END - 0.01:
		return
	_solid.disabled = true
	var with_him := absf(at.x - x) < 1.6 and at.y > TOP - 0.5
	if with_him:
		hero.take_hit(Vector3.LEFT, 10.0, 11.0)
	for s in _slices:
		if is_instance_valid(s):
			s.crumble()
	_slices.clear()
	if onion():
		onion().crumble()
	Sfx.play_at("whoosh", blade.global_position, 0.9, 0.7)
	_go(State.AWAY)
	pushed_off.emit(with_him)


## When it comes from behind, it is right in front of the camera.
func _process(delta: float) -> void:
	var eye := hero.camera_rig
	var from := eye.camera.global_position
	var in_the_way := eye.active and eye.inside < 0.5 and from.y < TOP + _y + 8.0 and (from.x - blade.position.x) * (hero.global_position.x - blade.position.x) < 0.0 and hero.global_position.x < -20.0
	_hide = move_toward(_hide, 1.0 if in_the_way else 0.0, delta * 6.0)
	_steel.set_instance_shader_parameter("hide", _hide)


func _show_shade() -> void:
	var up := state in [State.CHOP, State.WAIT] and _y > 0.3 and blade.visible
	_shade.visible = up
	if up:
		_shade.position = Vector3(_to_x if state == State.CHOP else x, TOP + 0.03, -0.6)
		_shade.scale.x = lerpf(0.55, 1.7, clampf(_y / HIGH, 0.0, 1.0))


## Nothing of all this has ever been here.
func tidy_up() -> void:
	_go(State.REST)
	blade.visible = false
	_solid.disabled = true
	for s in _slices:
		if is_instance_valid(s):
			s.queue_free()
	_slices.clear()
	if onion():
		onion().queue_free()
