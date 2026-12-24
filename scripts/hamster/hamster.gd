class_name Hamster
extends CharacterBody3D
## It has room for one more.
##
## The one rule of this fight: it eats everything. So give it something that is about to pop.
##
##   1. On foot it looks for food, spits sunflower seeds and runs people over. A hot kernel in its
##      cheek knocks it over, and then its belly is a trampoline. After that it is full for a while,
##      cross, and not interested in popcorn at all.
##   2. Then it gets into its ball. Nothing gets in there any more, but plastic does not like metal.
##   3. Then it is furious and breathes everything in that is not screwed down. Popcorn too.
##
## Nobody gets hurt here either. It just gets very, very full.

signal energy_changed(value: float)
signal phase_changed(phase: int)
signal ate(what: String)  ## "cold", "hot" or "seed"
signal burst  ## something popped in there
signal bounced  ## he jumped on its belly
signal is_full(now: bool)  ## not hungry for a moment, or hungry again
signal bonked
signal cracked
signal ball_broke
signal breathes_in
signal full  ## one last thing goes in: him

enum State { WAIT, HUNGRY, EAT, TICKING, STUNNED, AIM, SPIT, WINDUP, CHARGE, BONK, ROLL, WOBBLE, INHALE, GULP, SLEEP }

const BALL := 2.75  ## how big its ball is
const SEED := "room/sunflower"
const DEN := Vector3(-4.0, 0.0, -9.0)  ## its favourite place on the floor

@export_group("Energy")
@export var energy_max := 170.0
@export var pop_cost := 13.0
@export var bounce_cost := 3.0  ## three of these every time
@export var bonk_cost := 4.0
@export var full_for: Array[float] = [5.0, 7.0, 8.5]  ## seconds without any appetite: after the first pop, the second, all others
@export_group("Speed")
@export var walk_speed := 5.4
@export var hungry_speed := 8.4
@export var greedy_speed := 12.0  ## towards something that smells of popcorn
@export var charge_speed := 16.0
@export var roll_speed := 15.5
@export_group("Damage to freshness")
@export var charge_damage := 13.0
@export var seed_damage := 7.0
@export var roll_damage := 15.0
@export var gulp_damage := 14.0

var room: KidsRoom
var hero: Avocado
var pocket: Pocket
var rig: HamsterRig
var state := State.WAIT
var energy := 170.0
var phase := 1
var in_ball := false

var _t := 0.0
var _speed := 0.0
var _think := 1.5
var _path_wait := 0.0
var _corner := Vector3.ZERO
var _snack: Node3D
var _took := false
var _fuse := -1.0  ## seconds until the thing in its cheek goes off
var _bounces := 0
var _shots := 0
var _flying: Array = []  ## [seed, seconds]
var _way := Vector3.ZERO
var _run := 0.0
var _struck := false
var _roll := Vector3.ZERO
var _immune := 0.0
var _ball: Node3D
var _breath := 6.0
var _orbit := 1.0
var _stars: Node3D
var _sniff := 0.0
var _rest := 0.0  ## seconds of not coming after him
var _stuck := 0.0
var _hum: AudioStreamPlayer3D
var _full := 0.0  ## seconds until it can eat again
var _meals := 0


func _ready() -> void:
	add_to_group("hamsters")
	collision_layer = 0b1000
	collision_mask = 0
	energy = energy_max
	rig = HamsterRig.new()
	add_child(rig)
	var body := CollisionShape3D.new()
	body.shape = SphereShape3D.new()
	(body.shape as SphereShape3D).radius = 1.9
	body.position = Vector3(0, 1.85, 0)
	body.name = "Shape"
	add_child(body)
	_stars = Node3D.new()
	add_child(_stars)
	for i in 4:
		var s := MeshInstance3D.new()
		s.mesh = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/cat/star.vox"), 0.11)
		s.material_override = VoxelBody.MATERIAL
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.position = Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * 1.6
		_stars.add_child(s)
	_stars.visible = false


func forward() -> Vector3:
	return -global_basis.z


## Nothing goes in there right now.
func has_enough() -> bool:
	return _full > 0.0 and not in_ball


func _digest(delta: float) -> void:
	if _full <= 0.0 or state in [State.STUNNED, State.WAIT, State.SLEEP]:
		return
	_full -= delta
	rig.cheeks = maxf(rig.cheeks, 0.8 * minf(_full, 1.0))
	if _full <= 0.0:
		_breath = maxf(_breath, 1.0)
		Sfx.play_at("grumble", global_position + Vector3.UP * 2, 1.3, 0.8)
		is_full.emit(false)


## Had a snack in the meantime. It never falls back into an earlier mood.
func rest(gain: float) -> void:
	_full = 0.0
	energy = minf(energy + gain, energy_max * [1.0, 0.6, 0.3][phase - 1])
	energy_changed.emit(energy)
	_fuse = -1.0
	_think = 2.4
	_rest = 2.0
	_roll = Vector3.ZERO
	_go(State.ROLL if in_ball else State.HUNGRY)


func start_fight() -> void:
	_think = 1.6
	_go(State.HUNGRY)


# --- helpers ------------------------------------------------------------------------------

func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _go(next: State) -> void:
	state = next
	_t = 0.0
	_struck = false
	_path_wait = 0.0
	rig.rear = 0.0
	rig.jaw = 0.0
	rig.stuffing = 0.0
	rig.hug = 0.0
	rig.bulge = 0.0
	rig.belly_up = 0.0
	rig.dizzy = 0.0
	rig.shiver = 0.0
	rig.squash = 0.0
	rig.eyes_open = 1.0
	rig.angry = 1.0 if phase > 1 or next in [State.WINDUP, State.CHARGE, State.AIM] else 0.0
	rig.puff = 1.0 if phase == 3 else 0.0
	_stars.visible = next in [State.STUNNED, State.BONK]
	match next:
		State.HUNGRY:
			_orbit = [-1.0, 1.0].pick_random()
		State.EAT:
			_took = false
			_speed = 0.0
		State.STUNNED:
			_bounces = 0
			_speed = 0.0
			Stats.add("fed")
			Sfx.play_at("dizzy", global_position + Vector3.UP * 3, 0.7)
		State.AIM:
			_speed = 0.0
			_shots = 0
			Sfx.play_at("sniff", global_position + Vector3.UP * 2, 1.0, 0.8)
		State.WINDUP:
			_speed = 0.0
			Sfx.play_at("squeal", global_position + Vector3.UP * 2, 0.6, 0.9)
		State.CHARGE:
			var lead := hero.global_position + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.22
			_way = (lead - global_position) * Vector3(1, 0, 1)
			_run = _way.length() + 8.0
			_way = _way.normalized()
			Sfx.play_at("hamster", global_position + Vector3.UP * 2, 1.0, 0.7)
		State.BONK:
			_speed = 0.0
		State.INHALE:
			_speed = 0.0
			Sfx.play_at("inhale", global_position + Vector3.UP * 2, 1.3)
			breathes_in.emit()
		State.SLEEP:
			_speed = 0.0
			rig.angry = 0.0
			rig.puff = 0.0
			rig.asleep = 1.0


func _turn(dir: Vector3, rate: float, delta: float) -> void:
	if dir.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-dir.x, -dir.z), rate * delta)


func _run_to(target: Vector3, speed: float, delta: float) -> float:
	_path_wait -= delta
	if _path_wait <= 0.0:
		_path_wait = 0.2
		_corner = room.way_to(global_position, target)
	var to := (_corner - global_position) * Vector3(1, 0, 1)
	if to.length() < 0.6:
		_path_wait = 0.0
	_turn(to, 9.0, delta)
	_speed = lerpf(_speed, speed * clampf(forward().dot(to.normalized()), 0.15, 1.0), 1.0 - exp(-7.0 * delta))
	_move(forward() * _speed * delta)
	return _flat_gap(target, global_position)


func _move(by: Vector3) -> void:
	var inside := room.bounds.grow(-2.2)
	global_position = (global_position + by).clamp(Vector3(inside.position.x, 0, inside.position.z), Vector3(inside.end.x, 0, inside.end.z))


func _drain(cost: float) -> void:
	if state == State.SLEEP:
		return
	var before := energy
	energy = maxf(energy - cost, 0.0)
	energy_changed.emit(energy)
	var third := energy_max / 3.0
	if phase == 1 and energy <= third * 2.0:
		energy = maxf(energy, third * 1.75)
		phase = 2
		phase_changed.emit(2)
	elif phase == 2 and energy <= third:
		energy = maxf(energy, third * 0.78)
		phase = 3
		phase_changed.emit(3)
	elif phase == 3 and energy <= 0.0 and before > 0.0:
		energy = 1.0
		full.emit()


# --- what it does all day ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.WAIT and not visible:
		return
	_t += delta
	_immune -= delta
	_sniff -= delta
	_digest(delta)
	_stars.rotation.y += delta * 5.0
	_stars.position = Vector3(0, 4.4, 0)
	_watch_seeds(delta)
	match state:
		State.WAIT, State.GULP: _speed = 0.0
		State.HUNGRY: _look_for_food(delta)
		State.EAT: _eat(delta)
		State.TICKING: _tick(delta)
		State.STUNNED: _lie_there(delta)
		State.AIM: _aim(delta)
		State.SPIT: _spit(delta)
		State.WINDUP: _wind_up(delta)
		State.CHARGE: _charge(delta)
		State.BONK:
			rig.dizzy = 1.0
			if _t > 1.5:
				_go(State.HUNGRY)
		State.ROLL: _roll_around(delta)
		State.WOBBLE: _wobble(delta)
		State.INHALE: _breathe_in(delta)
	rig.speed = _speed if not in_ball else maxf(_roll.length(), 3.0)
	rig.step(delta)


## The best smell in the room: hot popcorn, then its own sunflower seeds.
func _smell() -> Node3D:
	if has_enough():
		return null
	var best: Node3D = null
	var gap := INF
	for n in get_tree().get_nodes_in_group(PocketItem.GROUP):
		var k := n as PocketKernel
		if k == null or not k.is_there() or k.global_position.distance_to(k._home) < 2.4 or k.global_position.y > 5.0:
			continue
		var g := _flat_gap(k.global_position, global_position) * (0.4 if k.hot else 1.0)
		if g < (12.0 if k.hot else 10.0) and g < gap:
			gap = g
			best = k
	if best:
		return best
	for f: Array in _flying:
		if is_instance_valid(f[0]) and float(f[1]) > 1.6 and (f[0] as Node3D).global_position.y < 2.0:
			var g := _flat_gap((f[0] as Node3D).global_position, global_position)
			if g < 11.0 and g < gap:
				gap = g
				best = f[0]
	return best


func _look_for_food(delta: float) -> void:
	_think -= delta
	_breath -= delta
	rig.look_at_point = hero.global_position + Vector3.UP
	var smells := _smell()
	if smells:
		_snack = smells
		rig.look_at_point = smells.global_position
		var greedy := smells is PocketKernel
		if _sniff <= 0.0:
			_sniff = 0.9
			Sfx.play_at("sniff", global_position + Vector3.UP * 2, 0.9, 1.1)
		if _run_to(smells.global_position, greedy_speed if greedy else hungry_speed, delta) < 2.1:
			_go(State.EAT)
		return
	var gap := _flat_gap(hero.global_position, global_position)
	if _think <= 0.0:
		_think = randf_range(1.7, 2.9) * [1.0, 1.0, 0.7][phase - 1] * (0.55 if has_enough() else 1.0)
		if phase == 3 and _breath <= 0.0 and not has_enough():
			_breath = 8.0
			_go(State.INHALE)
			return
		if gap < 13.0 and hero.global_position.y < 3.0 and randf() < 0.62:
			_go(State.WINDUP)
			return
		if gap > 4.0:
			_go(State.AIM)
			return
	# Around him, not too close.
	var away := (global_position - hero.global_position) * Vector3(1, 0, 1)
	var want := hero.global_position + away.normalized().rotated(Vector3.UP, 0.7 * _orbit) * 8.5
	_run_to(room.nearest_walkable(want), walk_speed * [1.0, 1.0, 1.35][phase - 1], delta)


func _eat(delta: float) -> void:
	rig.rear = 0.55
	rig.stuffing = 1.0 if _t > 0.12 else 0.0
	rig.jaw = 1.0 if _t < 0.35 else 0.2
	if is_instance_valid(_snack) and not _took:
		_turn((_snack.global_position - global_position) * Vector3(1, 0, 1), 12.0, delta)
	if _t > 0.28 and not _took:
		_took = true
		_take(_snack)
	if _t > 0.75:
		_go(State.TICKING if _fuse > 0.0 else State.HUNGRY)


## Into the cheek with it.
func _take(what: Variant) -> void:
	if not is_instance_valid(what):
		return
	Sfx.play_at("nom", global_position + Vector3.UP * 2, 1.2)
	rig.cheeks = minf(rig.cheeks + 0.16, 1.0)
	if what is PocketKernel:
		var k: PocketKernel = what
		if not k.is_there():
			return
		if k.hot:
			_fuse = clampf(k.seconds_left(), 0.7, 2.0)
			ate.emit("hot")
		else:
			ate.emit("cold")
		k.use_up(3.0)
	else:
		_flying = _flying.filter(func(f: Array) -> bool: return is_instance_valid(f[0]) and f[0] != what)
		(what as Node).queue_free()
		ate.emit("seed")


## It is not sure about this one.
func _tick(delta: float) -> void:
	_fuse -= delta
	rig.hug = 1.0
	rig.rear = 0.7
	rig.bulge = clampf(1.4 - _fuse, 0.2, 1.0)
	rig.shiver = rig.bulge
	rig.cheeks = maxf(rig.cheeks, 0.7)
	if fmod(_t, 0.24) < delta:
		Sfx.play_at("tick", global_position + Vector3.UP * 2, 1.0, 1.0 + _t * 0.4)
	if _fuse <= 0.0:
		_pop()


func _pop(cost := pop_cost) -> void:
	_fuse = -1.0
	var at := rig.head.global_position
	Debris.puff(at, Color("fbf3dc"), 60, 0.15, 8.0, Vector3.UP * 4)
	Debris.puff(at, Color("ffe9a0"), 24, 0.12, 6.0, Vector3.UP * 3)
	Sfx.play_at("pop", at, 1.4, 0.6)
	Sfx.play_at("blast", at, 0.6, 1.3)
	Sfx.play_at("squeal", at, 1.0, 1.1)
	get_tree().call_group("camera_shaker", "shake", 0.5)
	rig.flash(0.9)
	rig.cheeks = 0.25
	_immune = 0.4
	_go(State.STUNNED)
	burst.emit()
	_drain(cost)


## On its back. A bed would be softer, but not by much.
func _lie_there(_delta: float) -> void:
	rig.belly_up = 1.0
	rig.dizzy = 1.0
	rig.squash = move_toward(rig.squash, 0.0, 0.04)
	var at := hero.global_position
	if _t > 0.45 and hero.controllable and hero.velocity.y < 1.0 and at.y > 1.9 and at.y < 4.4 and _flat_gap(at, global_position) < 2.3:
		hero.velocity.y = 19.0
		hero._jumps = 1
		hero.model.squash(-0.4)
		rig.squash = 0.45
		Sfx.play_at("boing", global_position, 1.1, 0.8)
		Sfx.play_at("hamster", global_position + Vector3.UP * 2, 0.7, 1.2)
		if _bounces < 3:
			_bounces += 1
			_t = minf(_t, 2.6)  # one more, please
			bounced.emit()
			_drain(bounce_cost)
	if _t > 4.6 and state == State.STUNNED:
		_think = 0.6
		_full = full_for[mini(_meals, full_for.size() - 1)]
		_meals += 1
		_go(State.HUNGRY)
		Sfx.play_at("squeal", global_position + Vector3.UP, 0.8, 0.8)
		is_full.emit(true)


# --- spitting ---------------------------------------------------------------------------------

func _aim(delta: float) -> void:
	rig.rear = 1.0
	rig.cheeks = lerpf(rig.cheeks, 1.0, 1.0 - exp(-6.0 * delta))
	rig.look_at_point = hero.global_position + Vector3.UP
	_turn((hero.global_position - global_position) * Vector3(1, 0, 1), 6.0, delta)
	if _t > 0.75:
		_go(State.SPIT)


func _spit(delta: float) -> void:
	rig.rear = 1.0
	rig.look_at_point = hero.global_position + Vector3.UP
	_turn((hero.global_position - global_position) * Vector3(1, 0, 1), 5.0, delta)
	var many: int = 3 if phase == 1 else 5
	rig.jaw = 1.0 if fmod(_t, 0.26) < 0.13 else 0.1
	if _shots < many and _t > 0.10 + _shots * 0.26:
		_shoot(_shots, many)
		_shots += 1
	rig.cheeks = lerpf(1.0, 0.12, clampf(float(_shots) / many, 0.0, 1.0))
	if _t > 0.4 + many * 0.26:
		_go(State.HUNGRY)


func _shoot(i: int, many: int) -> void:
	var from := rig.mouth.global_position + forward() * 0.4
	var target := hero.global_position + Vector3.UP * 0.8 + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.25
	if phase == 3:
		target += (hero.global_position - global_position).cross(Vector3.UP).normalized() * (i - (many - 1) * 0.5) * 2.1
	var to := target - from
	var time := clampf(to.length() / 21.0, 0.2, 1.0)
	var s := room.make(SEED, from, 0.055, VoxelBody.Anchor.LOOSE, "wood")
	s.toughness = 3.0
	s.collision_mask = 0b11
	s.linear_velocity = to / time + Vector3.UP * 0.5 * 9.8 * time
	s.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
	_flying.append([s, 0.0])
	rig.squash = 0.2
	Sfx.play_at("spit", from, 1.0)
	if _flying.size() > 12:  # old ones are not fresh any more
		var old: Variant = _flying.pop_front()[0]
		if is_instance_valid(old):
			(old as VoxelBody).crumble()


func _watch_seeds(delta: float) -> void:
	for f: Array in _flying.duplicate():
		f[1] += delta
		if not is_instance_valid(f[0]):
			_flying.erase(f)
			continue
		var s: VoxelBody = f[0]
		if f[1] < 1.4 and s.linear_velocity.length() > 7.0 and s.global_position.distance_to(hero.global_position + Vector3.UP * 0.85) < 0.95:
			if hero.take_hit(-s.linear_velocity.normalized(), seed_damage, 7.0):
				Sfx.play_at("seed_hit", s.global_position, 0.7, 1.2)
				s.linear_velocity = Vector3(randf_range(-3, 3), 5, randf_range(-3, 3))


# --- running people over -------------------------------------------------------------------------

func _wind_up(delta: float) -> void:
	rig.shiver = 0.8
	rig.squash = 0.18
	rig.look_at_point = hero.global_position + Vector3.UP
	_turn((hero.global_position - global_position) * Vector3(1, 0, 1), 7.0, delta)
	if _t > 0.62:
		_go(State.CHARGE)


func _charge(delta: float) -> void:
	_turn(_way, 14.0, delta)
	_speed = lerpf(_speed, charge_speed * (1.15 if phase == 3 else 1.0), 1.0 - exp(-10.0 * delta))
	var by := _way * _speed * delta
	_run -= by.length()
	if not _struck and _flat_gap(hero.global_position, global_position + _way * 0.8) < 2.1 and hero.global_position.y < 2.7:
		_struck = true
		if hero.take_hit(-_way, charge_damage, 13.0):
			Sfx.play_at("seed_hit", hero.global_position, 1.0, 0.7)
	if not room.is_walkable(global_position + _way * 1.9) and _t > 0.12:
		_bonk()
		return
	_move(by)
	if _run <= 0.0:
		_go(State.HUNGRY)
		_think = 1.2


func _bonk() -> void:
	var nose := global_position + _way * 2.2 + Vector3.UP * 1.2
	VoxelBody.blast(get_tree(), nose, 1.5, _way * 5.0, false, 8.0)
	Sfx.play_at("slam", nose, 0.8, 1.2)
	get_tree().call_group("camera_shaker", "shake", 0.4)
	Debris.puff(nose, Color("e29a50"), 10, 0.10, 4.0, Vector3.UP * 2)
	rig.flash(0.5)
	_go(State.BONK)
	bonked.emit()
	_drain(bonk_cost)


## The seed is in its cheek, so only other things can hit it like this. It hardly notices.
func hit_by_seed(at: Vector3, _strength: float, _charge_by: float) -> void:
	Debris.puff(at, Color("e29a50"), 6, 0.08, 2.0)


## Something the magnet has thrown.
func hit_by_metal(b: VoxelBody, at: Vector3) -> void:
	if state in [State.SLEEP, State.WAIT, State.GULP] or _immune > 0.0:
		return
	if in_ball:
		_crack(at, clampf(4.5 + b.mass * 0.7, 5.0, 11.0))
		return
	_immune = 0.3
	rig.flash(0.4)
	Sfx.play_at("hamster", at, 0.7)
	_drain(2.0 if state == State.STUNNED else 0.7)


# --- two: the ball -----------------------------------------------------------------------------------

## A hamster ball: a lot of plastic, a few holes, and a lid that only opens from outside.
static func make_ball() -> Node3D:
	var ball := Node3D.new()
	var shell := MeshInstance3D.new()
	var round_one := SphereMesh.new()
	round_one.radius = BALL
	round_one.height = BALL * 2.0
	round_one.radial_segments = 28
	round_one.rings = 16
	shell.mesh = round_one
	shell.material_override = KidsRoom.clear_glass(Color(1.0, 0.52, 0.30, 0.20))
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.add_child(shell)
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color(1.0, 0.44, 0.24)
	plastic.roughness = 0.35
	for turn: Vector3 in [Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(0, 0, PI * 0.5)]:
		var seam := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = BALL - 0.10
		torus.outer_radius = BALL + 0.07
		torus.rings = 36
		torus.ring_segments = 5
		seam.mesh = torus
		seam.material_override = plastic
		seam.rotation = turn
		ball.add_child(seam)
	return ball


func get_in_ball() -> void:
	in_ball = true
	_ball = make_ball()
	add_child(_ball)
	_ball.position.y = BALL
	var shape := get_node("Shape") as CollisionShape3D
	(shape.shape as SphereShape3D).radius = BALL
	shape.position.y = BALL
	rig.scale = Vector3.ONE * 0.86
	rig.position.y = 0.45
	_hum = Sfx.ambience("rolling", self, global_position, 0.05, 12.0)
	_roll = Vector3.ZERO
	_go(State.ROLL)


## After him, as fast as it can, and it cannot steer. Everybody who has ever had one knows this.
func _roll_around(delta: float) -> void:
	_rest -= delta
	var to := (hero.global_position - global_position) * Vector3(1, 0, 1)
	var want := to.normalized() * roll_speed
	if _rest <= 0.0:
		_roll = _roll.move_toward(want, delta * (15.0 if _roll.dot(want) > 0.0 else 11.0))
	var before := global_position
	rig.look_at_point = hero.global_position + Vector3.UP
	_turn(_roll, 7.0, delta)
	_hum.volume_db = linear_to_db(clampf(_roll.length() / roll_speed, 0.03, 1.0))
	_hum.pitch_scale = 0.8 + _roll.length() * 0.03
	var by := _roll * delta
	var blocked := _what_is_in_the_way(by)
	if blocked != Vector3.ZERO and _roll.dot(blocked) < 0.0:
		var hard := -_roll.dot(blocked)
		_roll = _roll.bounce(blocked) * 0.72
		if hard > 6.0:
			Sfx.play_at("clunk", global_position - blocked * BALL + Vector3.UP * BALL, 0.9, 1.2)
			get_tree().call_group("camera_shaker", "shake", 0.25)
			VoxelBody.blast(get_tree(), global_position - blocked * (BALL + 0.3) + Vector3.UP * 1.6, 1.3, -blocked * 5.0, false, 9.0)
	else:
		_move(by)
	_spin(_roll * delta)
	_stuck = _stuck + delta if before.distance_to(global_position) < 1.2 * delta else 0.0
	if _stuck > 0.9:  # between a bed and a wall
		_move((room.nearest_walkable(DEN) - global_position).limit_length(9.0 * delta))
	_push_loose_things()
	if _flat_gap(hero.global_position, global_position) < BALL + 0.25 and hero.global_position.y < BALL * 1.5:
		if hero.take_hit((global_position - hero.global_position).normalized(), roll_damage, 14.0):
			_roll = -to.normalized() * 8.0
			_rest = 1.3
			Sfx.play_at("clunk", hero.global_position, 0.8, 0.8)
	elif _flat_gap(hero.global_position, global_position) < BALL * 0.8 and hero.global_position.y < BALL * 2.3 and hero.velocity.y < 0.0:
		hero.velocity = Vector3(hero.velocity.x, 16.0, hero.velocity.z)  # nobody stands on a ball
		hero._jumps = 1
		Sfx.play_at("boing", hero.global_position, 0.8)


## Which way out of what it is about to roll into. ZERO: the way is free.
func _what_is_in_the_way(by: Vector3) -> Vector3:
	var next := global_position + by
	var inside := room.bounds.grow(-BALL)
	if next.x < inside.position.x: return Vector3.RIGHT
	if next.x > inside.end.x: return Vector3.LEFT
	if next.z < inside.position.z: return Vector3.BACK
	if next.z > inside.end.z: return Vector3.FORWARD
	if by.length() < 0.001:
		return Vector3.ZERO
	var dir := by.normalized()
	for turn: float in [0.0, 0.5, -0.5]:
		var way := dir.rotated(Vector3.UP, turn)
		for high: float in [0.7, 2.4]:
			var from := global_position + Vector3.UP * high
			var ray := PhysicsRayQueryParameters3D.create(from, from + way * (BALL + 0.15 + by.length()), 0b11, [get_rid(), hero.get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			var b := (hit.collider if hit else null) as VoxelBody
			if hit and not (b and b.anchor == VoxelBody.Anchor.LOOSE and b.mass < 25.0) and absf((hit.normal as Vector3).y) < 0.7:
				return ((hit.normal as Vector3) * Vector3(1, 0, 1)).normalized()
	return Vector3.ZERO


func _spin(by: Vector3) -> void:
	if by.length() > 0.0001:
		_ball.global_basis = Basis(Vector3.UP.cross(by.normalized()).normalized(), by.length() / BALL) * _ball.global_basis


func _push_loose_things() -> void:
	for b in VoxelBody.loose_ones():
		if b.freeze or b.collision_layer == 0:
			continue
		var away := b.global_position - (global_position + Vector3.UP * BALL * 0.5)
		if away.length() < BALL + 0.7 and _roll.length() > 3.0:
			b.sleeping = false
			b.linear_velocity = (away * Vector3(1, 0, 1)).normalized() * _roll.length() * 1.15 + Vector3.UP * 4.0


func _crack(at: Vector3, cost: float) -> void:
	_immune = 0.5
	Stats.add("cracked")
	Sfx.play_at("crack", at, 1.3, randf_range(0.8, 1.1))
	Sfx.play_at("squeal", global_position + Vector3.UP * 2, 0.5, 1.2)
	Debris.puff(at, Color("ff8a5c"), 16, 0.10, 6.0, Vector3.UP * 2)
	get_tree().call_group("camera_shaker", "shake", 0.3)
	_draw_crack(at)
	_roll = ((global_position - at) * Vector3(1, 0, 1)).normalized() * 7.0
	_go(State.WOBBLE)
	cracked.emit()
	_drain(cost)


## Four or five thin lines that meet where it was hit. They stay.
func _draw_crack(at: Vector3) -> void:
	var out := (at - _ball.global_position).normalized()
	var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in 5:
		var a := TAU * i / 5.0 + randf_range(-0.4, 0.4)
		var from := out
		var way := (side * cos(a) + side.cross(out) * sin(a)).normalized()
		for k in 3:
			var to := (from + way * randf_range(0.16, 0.30)).normalized()
			var line := MeshInstance3D.new()
			var stick := BoxMesh.new()
			stick.size = Vector3(0.07 - 0.018 * k, 0.05, from.distance_to(to) * BALL * 1.05)
			line.mesh = stick
			var white := StandardMaterial3D.new()
			white.albedo_color = Color(1.0, 0.96, 0.90)
			white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			line.material_override = white
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ball.add_child(line)
			var middle := (from + to).normalized() * (BALL + 0.04)
			line.global_transform = Transform3D(Basis.looking_at((to - from).normalized(), middle.normalized()), _ball.global_position + middle)
			way = way.rotated(middle.normalized(), randf_range(-0.7, 0.7))
			from = to


func _wobble(delta: float) -> void:
	rig.dizzy = 1.0
	rig.belly_up = 0.5 + 0.5 * sin(_t * 9.0)
	_roll = _roll.move_toward(Vector3.ZERO, delta * 7.0)
	if _what_is_in_the_way(_roll * delta) == Vector3.ZERO:
		_move(_roll * delta)
	_spin(_roll * delta)
	if _t > 1.35:
		_go(State.ROLL)


## In a thousand pieces.
func lose_ball() -> void:
	if not in_ball:
		return
	in_ball = false
	var at := _ball.global_position
	for i in 5:
		Debris.puff(at + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)), Color("ff9a6c"), 26, 0.16, 9.0, Vector3.UP * 4)
	Sfx.play_at("crack", at, 1.5, 0.7)
	Sfx.play_at("glass", at, 1.2, 1.1)
	get_tree().call_group("camera_shaker", "shake", 0.8)
	_ball.queue_free()
	_hum.queue_free()
	var shape := get_node("Shape") as CollisionShape3D
	(shape.shape as SphereShape3D).radius = 1.9
	shape.position.y = 1.85
	rig.scale = Vector3.ONE
	rig.position.y = 0.0
	_breath = 2.0
	_go(State.BONK)
	_t = -0.7
	ball_broke.emit()


# --- three: a very deep breath --------------------------------------------------------------------------

func _breathe_in(delta: float) -> void:
	rig.rear = 0.25
	rig.jaw = 1.0
	rig.shiver = 0.5
	rig.cheeks = move_toward(rig.cheeks, 0.35, delta)
	rig.look_at_point = hero.global_position + Vector3.UP
	_turn((hero.global_position - global_position) * Vector3(1, 0, 1), 2.2, delta)
	if _t < 0.4:
		return
	if fmod(_t, 1.3) < delta:
		Sfx.play_at("inhale", global_position + Vector3.UP * 2, 1.2, 1.0 + _t * 0.08)
	var mouth_at := rig.mouth.global_position
	for i in 2:
		var from := mouth_at + (forward().rotated(Vector3.UP, randf_range(-0.6, 0.6)) + Vector3.UP * randf_range(-0.1, 0.3)) * randf_range(6.0, 13.0)
		Debris.puff(from, Color(1, 1, 1), 1, 0.07, 0.4, (mouth_at - from) * 1.6)
	# Everything light, and popcorn first of all.
	for n in get_tree().get_nodes_in_group(PocketItem.GROUP):
		var k := n as PocketKernel
		if k == null or not k.is_there() or k.global_position.distance_to(k._home) < 2.0:
			continue
		var to := mouth_at - k.global_position
		if to.length() < 22.0:
			k.linear_velocity = to.normalized() * 19.0
			if to.length() < 1.6:
				_take(k)
				if _fuse > 0.0:
					_fuse = minf(_fuse, 0.7)
					_go(State.TICKING)
					return
	for b in VoxelBody.loose_ones():
		if b.freeze or b.collision_layer == 0 or b.mass > 9.0 or b.kind == "metal":
			continue
		var to := mouth_at - b.global_position
		if to.length() < 17.0 and to.normalized().dot(-forward()) > 0.35:
			b.sleeping = false
			b.linear_velocity = b.linear_velocity.lerp(to.normalized() * 14.0 / maxf(b.mass * 0.25, 1.0), 0.12)
	# And him.
	var gap := mouth_at - (hero.global_position + Vector3.UP * 0.8)
	if hero.controllable and gap.length() < 20.0:
		var pull := lerpf(34.0, 13.0, clampf(gap.length() / 20.0, 0.0, 1.0))
		hero.velocity += gap.normalized() * Vector3(1, 0.25, 1) * pull * delta
		if gap.length() < 1.9:
			_gulp()
			return
	if _t > 3.6:
		_think = 1.4
		_go(State.HUNGRY)
		Sfx.play_at("grumble", global_position + Vector3.UP * 2, 0.8, 1.3)


## Green. It does not like green. Unless there is popcorn in the green thing.
func _gulp() -> void:
	var k := pocket.inside as PocketKernel if pocket else null
	Sfx.play_at("nom", global_position + Vector3.UP * 2, 1.3, 0.8)
	if k and k.hot and not k.is_up():
		k._heat = 99.0  # right in there
		hero.velocity = Vector3.ZERO
		_pop(pop_cost * 1.6)
		return
	hero.take_hit((global_position - hero.global_position).normalized(), gulp_damage, 15.0)
	Sfx.play_at("spit", global_position + Vector3.UP * 2, 1.2, 0.6)
	rig.squash = 0.4
	_think = 1.6
	_go(State.HUNGRY)
