class_name PocketKernel
extends PocketItem
## A popcorn kernel. Once it is warm it pops: the highest jump in the game, and a slow way down.
##
## In the test room his belly is warm enough, and nobody knows when it goes off. In the kid's room it
## stays cold until he carries it to something hot. From then on a clock runs that he can see, and he
## can also throw it. That is what hamsters are for.

signal burst(at: Vector3)  ## it popped while nobody was carrying it

const SOONEST := 3.0
const LATEST := 8.0
const POP := 33.0
const FLOAT := 3.3  ## how fast he comes down with it
const WARM_UP := 1.5  ## seconds in a hot place until it is hot
const LONELY := 9.0  ## a cold one that lies around somewhere goes back to the others

var is_hot_here := Callable()  ## asks whether a place is hot. Without it, it warms up in his belly
var throws := false  ## the use key throws it
var lift := POP
var fuse := 5.5  ## in chapters: seconds from hot to pop
var hot := true

var _heat := 0.0
var _pops_at := 5.0
var _warm := 0.0
var _up := false  ## it has popped, and he hangs on it
var _air := 0.0
var _tick := 0.0
var _alone := 0.0
var _aiming := false
var _cloud: MeshInstance3D


func _init() -> void:
	title = "Popcorn kernel"
	model = "res://assets/props/toys/kernel.vox"
	small = 0.022
	big = 0.030
	sticks_out = 0.07
	keys = ["Wait for it", "Hold {use} Warm it up", "In the air: steer, {use} let go"]


## For chapters. `hot_here` gets a place and says whether it is hot there.
func behave(hot_here: Callable) -> void:
	is_hot_here = hot_here
	throws = true
	hot = false


func _start() -> void:
	_cloud = MeshInstance3D.new()
	_cloud.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/popcorn.vox"), 0.062)
	_cloud.material_override = VoxelBody.MATERIAL
	_cloud.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cloud.position = Vector3(0, 2.95, 0.05)
	_cloud.visible = false
	hero.model.add_child(_cloud)
	_aiming = false
	if is_hot_here.is_valid():  # it stays as warm as it was
		_up = false
		_air = 0.0
		pocket._shown.visible = true
		_show_heat()
	else:
		_new_one()


func _stop() -> void:
	if _aiming:
		_aiming = false
		hero.charging = false
		hero.charge = 0.0
	_up = false
	pocket._shown.set_instance_shader_parameter("tint", Color.WHITE)
	if is_instance_valid(_cloud):
		_cloud.queue_free()


func _new_one() -> void:
	_up = false
	_heat = 0.0
	_warm = 0.0
	_air = 0.0
	hot = not is_hot_here.is_valid()
	_pops_at = randf_range(SOONEST, LATEST)
	_show_heat()
	if pocket == null:
		return
	_cloud.visible = false
	pocket._shown.visible = true
	hero.fall_limit = 40.0
	hero.fast = 1.0
	hero.arms_up = false


## Used up. Back to where it came from, and cold again.
func use_up(seconds := 3.0) -> void:
	super(seconds)
	_new_one()


func meter() -> float:
	if _up:
		return -1.0
	if not hot:
		return clampf(_warm / WARM_UP, 0.0, 1.0) if _warm > 0.0 else -1.0
	if throws:
		return clampf(1.0 - _heat / _pops_at, 0.0, 1.0)
	return clampf(_heat / LATEST, 0.0, 1.0)


func meter_name() -> String:
	return "how warm it is"


## Seconds until it goes off. Hamsters never ask.
func seconds_left() -> float:
	return _pops_at - _heat if hot else INF


func nervous() -> float:
	return smoothstep(0.35, 1.0, clampf(_heat / _pops_at, 0.0, 1.0)) if hot else 0.0


func _show_heat() -> void:
	var glow := Color.WHITE.lerp(Color(1.7, 0.72, 0.30), 0.35 * clampf(_warm / WARM_UP, 0.0, 1.0) + 0.65 * nervous()) if is_hot_here.is_valid() else Color.WHITE
	if _mesh:
		_mesh.set_instance_shader_parameter("tint", glow)
	if pocket:
		pocket._shown.set_instance_shader_parameter("tint", glow)


func buttons(delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	if _up:
		if _air > 0.5 and Input.is_action_just_pressed("use"):
			_crumble()
		return false
	if throws:
		_aim_and_throw(delta)
	return false


func _aim_and_throw(delta: float) -> void:
	if Input.is_action_just_pressed("use"):
		_aiming = true
		hero.charge = 0.0
	if not _aiming:
		return
	hero.charging = true
	hero.charge = minf(hero.charge + delta / 0.55, 1.0)
	hero.aim = hero.camera_rig.aim_point([hero.get_rid(), get_rid()])
	if Input.is_action_pressed("use"):
		return
	var from := hero._throw_from()
	var way := hero._throw_velocity(hero.charge)
	_aiming = false
	hero.charging = false
	hero.charge = 0.0
	Sfx.play("throw", 0.8, 1.3)
	var who := hero
	pocket._spit_out(way)
	global_position = from
	linear_velocity = way
	reset_physics_interpolation()
	who.model.panic = not who.has_seed


func power(delta: float) -> void:
	if _up:
		_air += delta
		_cloud.rotation.z = sin(_air * 2.3) * 0.12
		hero.model.rotation.z = sin(_air * 2.3 + 0.6) * 0.10
		if _air > 0.4 and hero.is_on_floor():
			_crumble()
		return
	if not hot:
		_get_warm(delta, hero.global_position)
		_show_heat()
		return
	_heat += delta * (2.2 if not throws and Input.is_action_pressed("use") and hero.controllable else 1.0)
	var n := nervous()
	pocket.swell(1.0 + 0.35 * n * absf(sin(_heat * lerpf(6.0, 34.0, n))) + 0.25 * n)
	hero.model.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.035 * n
	_show_heat()
	_ticking(delta, n)
	if n > 0.5:
		hero.model.set_mood(HeroModel.Mood.WORRIED, 0.4)
	if _heat >= _pops_at:
		_pop()


func _get_warm(delta: float, at: Vector3) -> void:
	if bool(is_hot_here.call(at)):
		if _warm == 0.0:
			Sfx.play_at("sizzle", at, 0.7)
		_warm += delta
		if randf() < delta * 9.0:
			Debris.puff(at + Vector3.UP * 0.9, Color("fff3d8"), 1, 0.06, 0.6, Vector3.UP * 2.0)
		if _warm >= WARM_UP:
			hot = true
			_heat = 0.0
			_pops_at = fuse
			Sfx.play_at("ding", at, 1.0, 1.4)
			Debris.puff(at + Vector3.UP * 0.9, Color("ffb454"), 12, 0.08, 3.0, Vector3.UP * 3.0)
	else:
		_warm = maxf(_warm - delta * 0.5, 0.0)


func _ticking(delta: float, n: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = lerpf(0.8, 0.07, n) * randf_range(0.6, 1.3)
		if pocket:
			Sfx.play("tick", 0.3 + 0.6 * n, 0.8 + n * 0.7)
		else:
			Sfx.play_at("tick", global_position, 0.4 + 0.6 * n, 0.8 + n * 0.7)


## Outside of him it goes on ticking.
func _physics_process(delta: float) -> void:
	super(delta)
	if pocket or not is_hot_here.is_valid() or not is_there():
		return
	if hot:
		_heat += delta
		var n := nervous()
		_mesh.scale = Vector3.ONE * (1.0 + 0.45 * n * absf(sin(_heat * lerpf(6.0, 34.0, n))))
		_ticking(delta, n)
		_show_heat()
		if _heat >= _pops_at:
			_go_off()
		return
	_get_warm(delta, global_position)
	_show_heat()
	_mesh.scale = Vector3.ONE
	_alone = _alone + delta if global_position.distance_to(_home) > 3.0 else 0.0
	if _alone > LONELY:
		_alone = 0.0
		Debris.puff(global_position, Color("fbf3dc"), 6, 0.08, 1.6)
		use_up(0.6)


## Pops with nobody attached to it.
func _go_off() -> void:
	var at := global_position
	Debris.puff(at + Vector3.UP * 0.4, Color("fbf3dc"), 30, 0.13, 7.0)
	Sfx.play_at("pop", at, 1.2, 0.7)
	Sfx.play_at("blast", at, 0.4, 1.7)
	VoxelBody.blast(get_tree(), at, 1.1, Vector3.UP * 4.0, false, 9.0)
	get_tree().call_group("camera_shaker", "shake", 0.25)
	burst.emit(at)
	use_up(3.0)


func _pop() -> void:
	Stats.add("popcorn")
	_up = true
	_air = 0.0
	if _aiming:
		_aiming = false
		hero.charging = false
		hero.charge = 0.0
	hero.model.position = Vector3.ZERO
	pocket._shown.visible = false
	hero.bow.let_go(false)
	hero._slam = 0
	hero.velocity.y = lift
	hero._jumps = 2
	hero.arms_up = true
	hero.fall_limit = FLOAT
	hero.fast = 1.3
	hero.model.squash(-0.45)
	hero.model.set_mood(HeroModel.Mood.HURT, 0.6)
	_cloud.visible = true
	_cloud.scale = Vector3.ONE * 0.2
	hero.create_tween().tween_property(_cloud, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Debris.puff(hero.global_position + Vector3.UP, Color("fbf3dc"), 26, 0.13, 6.5)
	VoxelBody.blast(hero.get_tree(), hero.global_position + Vector3.DOWN * 0.2, 1.2, Vector3.UP * 5.0, false, 10.0)
	Sfx.play("pop", 1.2, 0.7)
	Sfx.play("blast", 0.5, 1.6)
	hero.get_tree().call_group("camera_shaker", "shake", 0.5)
	pocket.popped.emit()


func is_up() -> bool:
	return _up


func _crumble() -> void:
	Debris.puff(hero.global_position + Vector3.UP * 3.0, Color("fbf3dc"), 22, 0.12, 2.6)
	Sfx.play("crinkle", 0.6, 1.3)
	hero.model.rotation.z = 0.0
	if is_hot_here.is_valid():  # gone. There are more where this one came from
		use_up(2.0)
	else:
		_new_one()
