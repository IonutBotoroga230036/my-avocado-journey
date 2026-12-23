class_name PocketChili
extends PocketItem
## A chili. He jumps like a rocket and dashes like a comet, and whatever is made of wood or paper
## catches fire. Two rockets, then he has to touch the ground.

const ROCKETS := 2
const KICK := 14.0  ## how fast the explosion throws him up
const THRUST := 45.0  ## and how hard it goes on pushing while the key is held (falling is 24)
const BURN := 0.45  ## for this long
const COMET := 27.0  ## speed of the dash

var _left := ROCKETS
var _fuel := 0.0
var _was_dashing := false
var _dash_speed := 0.0
var _dash_time := 0.0
var _sizzle := 0.0
var _lit := {}  ## what the dash that is going on has already set on fire


func _init() -> void:
	title = "Chili"
	model = "res://assets/props/toys/chili.vox"
	small = 0.021
	big = 0.030
	turn = Vector3(0, 0, 0.35)
	sticks_out = 0.10
	keys = ["{use} Rocket, hold it to go higher", "{dash} Fire dash"]


func _start() -> void:
	_dash_speed = hero.dash_speed
	_dash_time = hero.dash_time
	hero.dash_speed = COMET
	hero.dash_time = 0.32


func _stop() -> void:
	hero.dash_speed = _dash_speed
	hero.dash_time = _dash_time
	_fuel = 0.0


func meter() -> float:
	return float(_left) / ROCKETS


func meter_name() -> String:
	return "rockets"


func buttons(delta: float, _wish: Vector3, on_floor: bool) -> bool:
	if on_floor and _fuel <= 0.0:
		_left = ROCKETS
	if Input.is_action_just_pressed("use") and _left > 0:
		_left -= 1
		_fuel = BURN
		hero.velocity.y = maxf(hero.velocity.y, 0.0) * 0.3 + KICK
		hero._jumps = 2
		_explode()
	elif _fuel > 0.0 and Input.is_action_pressed("use"):
		_fuel -= delta
		hero.velocity.y += THRUST * delta
		pocket.fire.puff(hero.global_position + Vector3.UP * 0.1, 5, 0.17, Vector3.DOWN * 9.0, 1.1)
	else:
		_fuel = 0.0
	return false


func _explode() -> void:
	var feet := hero.global_position
	pocket.fire.puff(feet, 34, 0.24, Vector3.ZERO, 5.5, 1.2)
	hero.model.squash(-0.45)
	hero.model.set_mood(HeroModel.Mood.EFFORT, 0.5)
	hero.get_tree().call_group("camera_shaker", "shake", 0.45)
	Sfx.play_at("blast", feet, 1.0, randf_range(0.95, 1.1))
	Sfx.play("fire", 0.8)
	VoxelBody.blast(hero.get_tree(), feet + Vector3.DOWN * 0.35, 1.55, Vector3.UP * 4.0, true, 9.0)
	for b: VoxelBody in hero.get_tree().get_nodes_in_group(VoxelBody.GROUP):
		if b.near(feet, 1.7):
			Burning.light(b, feet, pocket.fire)


func power(delta: float) -> void:
	var dashing := hero._dash_left > 0.0
	if dashing:
		if not _was_dashing:
			_lit.clear()
			Sfx.play("fire", 1.0, 1.15)
		var chest := hero.global_position + Vector3.UP * 0.8
		var ahead := chest + hero._dash_dir * 0.95
		pocket.fire.puff(chest, 7, 0.24, -hero._dash_dir * 5.0, 1.4, 1.15)
		VoxelBody.blast(hero.get_tree(), ahead, 1.2, hero._dash_dir * 8.0, false, 7.0)
		for b: VoxelBody in hero.get_tree().get_nodes_in_group(VoxelBody.GROUP):
			if not _lit.has(b) and b.anchor != VoxelBody.Anchor.ROOM and b.near(ahead, 1.4):
				_lit[b] = true
				Burning.light(b, ahead, pocket.fire)
	_was_dashing = dashing
	# He is hot, all the time.
	_sizzle -= delta
	if _sizzle <= 0.0:
		_sizzle = randf_range(0.10, 0.30)
		pocket.fire.puff(hero.model.belly_position() + hero.facing() * 0.2, 1, 0.07, Vector3.UP, 0.4, 0.8)
