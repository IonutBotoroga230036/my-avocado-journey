class_name TinRobot
extends VoxelBody
## Somebody has wound it up and gone to school. One loud bang and it goes on its round through the
## town on the carpet. It does not look where it is going. It is made of tin, so a magnet can do
## what it wants with it.

const PACE := 2.7
const SEES := 7.5  ## how close he has to be for it to come over
const HIT := 7.0  ## how much freshness it costs to be walked into

var hero: Avocado
var way: Array[Vector3] = []
var asleep := true  ## stands there and waits for a bang

var _next := 0
var _time := randf() * 3.0
var _down := 0.0  ## seconds of lying on its back
var _wait := 0.0
var _broken := false


static func wind_up(room: Level, who: Avocado, round_trip: Array[Vector3]) -> TinRobot:
	var r := TinRobot.new()
	r.hero = who
	r.way = round_trip
	r.kind = "metal"
	r.setup(VoxelGrid.load_vox("res://assets/props/room/tin_robot.vox").duplicate_grid(), 0.062, Anchor.LOOSE, Vector3(0.5, 0.0, 0.5))
	r.position = round_trip[0] + Vector3.UP * 0.1
	room.add_body(r)
	return r


func _ready() -> void:
	super()
	mass = 9.0
	can_sleep = false
	damaged.connect(func(_b: VoxelBody, _lost: int) -> void:
		if count < start_count * 0.62:
			_broken = true)


## Nobody is holding it, and it is on its feet.
func is_walking() -> bool:
	return not asleep and not _broken and collision_layer != 0 and not freeze and global_basis.y.y > 0.8


func wake_up(wait := 0.0) -> void:
	if not asleep:
		return
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	asleep = false
	Sfx.play_at("wind_up", global_position, 0.8)
	linear_velocity.y = 4.0


func _physics_process(delta: float) -> void:
	super(delta)
	set_physics_process(true)
	_time += delta
	_wait -= delta
	if _broken or collision_layer == 0 or freeze or asleep:
		return
	if global_basis.y.y < 0.8:
		_struggle(delta)
		return
	_down = 0.0
	if linear_velocity.length() > 9.0:  # still flying
		return
	var goal := way[_next]
	var to_him := hero.global_position - global_position
	var angry := Vector2(to_him.x, to_him.z).length() < SEES and absf(to_him.y) < 1.5 and hero.controllable
	if angry:
		goal = hero.global_position
	var to := goal - global_position
	to.y = 0.0
	if not angry and to.length() < 0.8:
		_next = (_next + 1) % way.size()
	var forward := global_basis.z
	var off := forward.signed_angle_to(to, Vector3.UP) if to.length() > 0.1 else 0.0
	angular_velocity = Vector3(-global_basis.y.z * -6.0, clampf(off * 4.0, -2.4, 2.4), global_basis.y.x * 6.0)
	var step := maxf(sin(_time * 9.0), 0.0) * 1.6  # tock, tock, tock
	var speed := PACE * (1.35 if angry else 1.0) * step * clampf(1.2 - absf(off), 0.0, 1.0)
	linear_velocity.x = lerpf(linear_velocity.x, forward.x * speed, 0.3)
	linear_velocity.z = lerpf(linear_velocity.z, forward.z * speed, 0.3)
	for mi: MeshInstance3D in _meshes.values():
		mi.rotation.z = sin(_time * 4.5) * 0.09
	if fmod(_time * 9.0, TAU) < delta * 9.0:
		Sfx.play_at("tock", global_position, 0.35, randf_range(0.95, 1.05))
	if to_him.length() < 1.75 and absf(to_him.y) < 1.6 and _wait <= 0.0:
		_wait = 1.0
		if hero.take_hit(-to_him.normalized(), HIT, 8.0):
			Sfx.play_at("metal", global_position, 0.6)


## On its back it kicks for a while, and then it is up again.
func _struggle(delta: float) -> void:
	_down += delta
	for mi: MeshInstance3D in _meshes.values():
		mi.rotation.z = sin(_time * 26.0) * 0.05
	if _down > 2.6 and linear_velocity.length() < 1.0:
		_down = 0.0
		var heading := atan2(global_basis.z.x, global_basis.z.z)
		linear_velocity = Vector3.UP * 6.0
		global_basis = Basis(Vector3.UP, heading)
		angular_velocity = Vector3.ZERO
		reset_physics_interpolation()
		Sfx.play_at("spring", global_position, 0.5, 1.4)
