class_name PocketKernel
extends PocketItem
## A popcorn kernel. It gets warm in there, and at some point it pops: the highest jump in the
## game, and a slow way down. Nobody knows when. It decides.

const SOONEST := 3.0
const LATEST := 8.0
const POP := 33.0
const FLOAT := 3.3  ## how fast he comes down with it

var _heat := 0.0
var _pops_at := 5.0
var _up := false  ## it has popped, and he hangs on it
var _air := 0.0
var _tick := 0.0
var _cloud: MeshInstance3D


func _init() -> void:
	title = "Popcorn kernel"
	model = "res://assets/props/toys/kernel.vox"
	small = 0.022
	big = 0.030
	sticks_out = 0.07
	keys = ["Wait for it", "Hold {use} Warm it up", "In the air: steer, {use} let go"]


func _start() -> void:
	_cloud = MeshInstance3D.new()
	_cloud.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/props/toys/popcorn.vox"), 0.062)
	_cloud.material_override = VoxelBody.MATERIAL
	_cloud.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cloud.position = Vector3(0, 2.95, 0.05)
	_cloud.visible = false
	hero.model.add_child(_cloud)
	_new_one()


func _stop() -> void:
	_up = false
	if is_instance_valid(_cloud):
		_cloud.queue_free()


func _new_one() -> void:
	_up = false
	_heat = 0.0
	_air = 0.0
	_pops_at = randf_range(SOONEST, LATEST)
	_cloud.visible = false
	pocket._shown.visible = true
	hero.fall_limit = 40.0
	hero.fast = 1.0
	hero.arms_up = false


func meter() -> float:
	return -1.0 if _up else clampf(_heat / LATEST, 0.0, 1.0)


func meter_name() -> String:
	return "how warm it is"


func buttons(_delta: float, _wish: Vector3, _on_floor: bool) -> bool:
	if _up and _air > 0.5 and Input.is_action_just_pressed("use"):
		_crumble()
	return false


func power(delta: float) -> void:
	if _up:
		_air += delta
		_cloud.rotation.z = sin(_air * 2.3) * 0.12
		hero.model.rotation.z = sin(_air * 2.3 + 0.6) * 0.10
		if _air > 0.4 and hero.is_on_floor():
			_crumble()
		return
	_heat += delta * (2.2 if Input.is_action_pressed("use") and hero.controllable else 1.0)
	var hot := clampf(_heat / _pops_at, 0.0, 1.0)
	var nervous := smoothstep(0.35, 1.0, hot)
	pocket.swell(1.0 + 0.35 * nervous * absf(sin(_heat * lerpf(6.0, 34.0, nervous))) + 0.25 * nervous)
	hero.model.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.035 * nervous
	_tick -= delta
	if _tick <= 0.0:
		_tick = lerpf(0.8, 0.07, nervous) * randf_range(0.6, 1.3)
		Sfx.play("tick", 0.3 + 0.6 * nervous, 0.8 + nervous * 0.7)
		if nervous > 0.5:
			hero.model.set_mood(HeroModel.Mood.WORRIED, 0.4)
	if _heat >= _pops_at:
		_pop()


func _pop() -> void:
	_up = true
	_air = 0.0
	hero.model.position = Vector3.ZERO
	pocket._shown.visible = false
	hero.bow.let_go(false)
	hero._slam = 0
	hero.velocity.y = POP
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


func _crumble() -> void:
	Debris.puff(hero.global_position + Vector3.UP * 3.0, Color("fbf3dc"), 22, 0.12, 2.6)
	Sfx.play("crinkle", 0.6, 1.3)
	hero.model.rotation.z = 0.0
	_new_one()
