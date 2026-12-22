class_name Cat
extends CharacterBody3D
## The brain of the cat. It never gets hurt, it gets tired: every crash, bonk and
## slam costs energy, and at zero it curls up and sleeps.
##
## The one rule of this fight: a pouncing cat cannot stop. Stand in front of something
## solid, dodge, and it knocks itself silly.

signal energy_changed(value: float)
signal phase_changed(phase: int)
signal pounce_coming
signal got_dizzy
signal got_tired
signal stole_seed
signal dropped_seed
signal fell_asleep
signal perched  ## it went up on the counter
signal saw_string
signal fell_for_it  ## and jumped after it
signal settled  ## it found a warmer place to sleep

enum State { WAIT, STALK, WIGGLE, POUNCE, LAND, SWIPE, HURT, DIZZY, TIRED, CHASE, BAT, CARRY, ZOOMIES, CLIMB, PERCH, FALL, SLEEP, STROLL }

@export var coat := CatRig.Coat.TUXEDO
@export_group("Energy")
@export var energy_max := 160.0
@export var crash_cost := 4.0
@export var bonk_cost := 7.0  ## seed on the head while dizzy
@export var slam_cost := 10.0
@export var tickle_cost := 2.0  ## seed while wide awake
@export_group("Speed")
@export var walk_speed := 3.6
@export var chase_speed := 10.4
@export var carry_speed := 7.4
@export var zoomies_speed := 16.0
@export_group("Timing")
@export var think_time := 2.1
@export var wiggle_time := 1.05
@export var dizzy_time := 4.2
@export var carry_time := 9.0
@export_group("On the counter")
@export var stare_time := 1.5  ## how long it looks at you before the paw moves
@export var things_to_push := 8  ## then it gets bored and comes down by itself
@export var lure_time := 1.0  ## how long it stares at a bit of string before it jumps
@export_group("Damage to freshness")
@export var pounce_damage := 18.0
@export var swipe_damage := 13.0
@export var shock_damage := 9.0
@export var missile_damage := 12.0

## Small things a cat enjoys pushing off a counter: model, voxel size, sound.
const VICTIMS := [["fine/mug", 0.11, "glass"], ["fine/jar_jam", 0.10, "glass"], ["fine/plates", 0.10, "glass"], ["fine/can_red", 0.11, "metal"], ["fine/jar_pasta", 0.11, "glass"], ["fine/milk", 0.11, "paper"], ["fine/vase", 0.09, "glass"], ["fine/pot", 0.09, "metal"]]

var kitchen: Kitchen
var hero: Avocado
var seed_body: Seed
var rig: CatRig
var state := State.WAIT
var energy := 100.0
var phase := 1

var _t := 0.0
var _speed := 0.0
var _think := 1.5
var _orbit := 1.0
var _corner := Vector3.ZERO
var _path_wait := 0.0
var _goal := Vector3.ZERO
var _goal_wait := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _air_time := 0.6
var _apex := 2.0
var _locked := false
var _struck := false
var _combo := 0
var _bonks := 0
var _patience := 0.0
var _react := 0.0
var _bats := 0
var _lap := 0
var _lap_dir := 1
var _smash_wait := 0.0
var _fall_wait := 0.0  ## one falling lamp counts once, however many pieces it lands in
var _slide := Vector3.ZERO
var _bell := 0.0
var _zed := 0.0
var _stars: Node3D
var _target_ring: MeshInstance3D
var _head_shape: CollisionShape3D
var _perch := Vector3.ZERO
var _perch_middle := Vector3.ZERO
var _perch_room := Vector3.ZERO
var _perch_body: VoxelBody
var _pushed := 0
var _victim: VoxelBody
var _annoyed := 0.0  ## hard hits up there, two bring it down
var _lured := 0.0
var _distracted := 0.0
var _after_string := false  ## this jump is about string
var _curious := 1.0  ## how strongly string tempts it, halves every time it gets fooled
var _bait: Node3D
var _wants_up := false
var _missiles: Array[VoxelBody] = []
var _symbols := {}


func _ready() -> void:
	add_to_group("cats")
	collision_layer = 0b1000
	collision_mask = 0
	energy = energy_max
	rig = CatRig.new()
	rig.coat = coat
	add_child(rig)
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.95
	capsule.height = 4.4
	body.shape = capsule
	body.rotation.x = PI / 2
	body.position = Vector3(0, 2.0, 0.1)
	add_child(body)
	_head_shape = CollisionShape3D.new()
	_head_shape.shape = SphereShape3D.new()
	(_head_shape.shape as SphereShape3D).radius = 1.15
	add_child(_head_shape)
	for n in ["star", "zed", "heart", "alert"]:
		_symbols[n] = VoxelMesher.whole_mesh(VoxelGrid.load_vox("res://assets/cat/%s.vox" % n), 0.13)
	_stars = Node3D.new()
	add_child(_stars)
	for i in 4:
		var s := _symbol_node("star", _stars)
		s.position = Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * 1.5
	_stars.visible = false
	_make_target_ring()
	rig.step(0.016)


func _symbol_node(n: String, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _symbols[n]
	mi.material_override = VoxelBody.MATERIAL
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _make_target_ring() -> void:
	_target_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.55
	torus.outer_radius = 1.8
	torus.rings = 40
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.28, 0.2)
	torus.material = mat
	_target_ring.mesh = torus
	_target_ring.top_level = true
	_target_ring.visible = false
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_target_ring)


## Little sign that pops up above the head.
func show_symbol(n: String, seconds := 0.7, size := 1.0) -> void:
	var s := _symbol_node(n, get_parent())
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.global_position = rig.head.global_position + Vector3.UP * 2.3
	s.rotation.y = rotation.y
	s.scale = Vector3.ONE * 0.01
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector3.ONE * size, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "position:y", s.position.y + 0.5, seconds)
	t.tween_property(s, "scale", Vector3.ONE * 0.01, 0.12)
	t.tween_callback(s.queue_free)


# --- helpers ------------------------------------------------------------------

func forward() -> Vector3:
	return -global_basis.z


func nose() -> Vector3:
	return global_position + forward() * 2.3 + Vector3.UP * 2.0


func is_vulnerable() -> bool:
	return state == State.DIZZY or state == State.TIRED


## Slept a little. It never falls back into an earlier mood.
func rest(gain: float) -> void:
	energy = minf(energy + gain, energy_max * [1.0, 0.66, 0.33][phase - 1])
	energy_changed.emit(energy)
	rig.jaw = 0.0
	_patience = 2.0
	_go(State.STALK)
	_think = 2.5


## Eyes shut, half asleep, to a warmer place. There it falls over.
func stroll(to: Vector3) -> void:
	_go(State.STROLL)
	_goal = to


## The cat already has the seed in its mouth: the fight opens with a chase.
func start_fight() -> void:
	_go(State.CARRY)


func _go(next: State) -> void:
	if next == State.STALK and _wants_up:
		_wants_up = false
		if _pick_perch():
			next = State.CLIMB
	state = next
	_t = 0.0
	_struck = false
	_path_wait = 0.0
	_target_ring.visible = false
	_stars.visible = next == State.DIZZY
	rig.swipe = -1.0
	rig.wiggle = 0.0
	rig.leap = 0.0
	rig.dizzy = 0.0
	rig.jaw = 0.0
	rig.pitch = 0.0
	rig.roll = 0.0
	rig.head_drop = 0.0
	rig.head_tilt = 0.0
	rig.ears_back = 0.0
	rig.eyes_open = 1.0
	rig.pupils = 0.4
	rig.height = CatRig.STAND
	rig.tail_lift = 0.55
	rig.tail_speed = 1.6
	rig.tail_puff = 0.0
	match next:
		State.STALK:
			_after_string = false
			_think = randf_range(0.7, 1.15) * think_time * [1.0, 0.8, 0.62][phase - 1]
			_orbit = [-1.0, 1.0].pick_random()
			_react = 0.0
		State.WIGGLE:
			_locked = false
			_speed = 0.0
			Sfx.play_at("meow", global_position + Vector3.UP * 3, 0.5, 0.8)
			pounce_coming.emit()
		State.POUNCE:
			_from = global_position
			var reach := _from.distance_to(_to)
			_air_time = clampf(reach / 18.0, 0.42, 0.85)
			_apex = 1.3 + reach * 0.09 + clampf(hero.global_position.y, 0.0, 9.0) * 0.45
			Sfx.play_at("chirp", global_position + Vector3.UP * 2, 0.9)
		State.LAND:
			_speed = 0.0
		State.SWIPE, State.BAT:
			var target := hero.global_position if next == State.SWIPE else seed_body.global_position
			rig.swipe_side = 1.0 if (global_transform.affine_inverse() * target).x > 0.0 else -1.0
			_speed = 0.0
			if next == State.SWIPE:
				Sfx.play_at("hiss", global_position + Vector3.UP * 3, 0.7)
		State.DIZZY:
			_bonks = 0
			_speed = 0.0
			Stats.add("dizzy")
			Sfx.play_at("dizzy", global_position + Vector3.UP * 4, 0.8)
			got_dizzy.emit()
		State.TIRED:
			_bonks = 0
			_speed = 0.0
			got_tired.emit()
		State.HURT:
			Sfx.play_at("cat_hurt", global_position + Vector3.UP * 3, 0.9)
		State.CARRY:
			seed_body.steal(rig.mouth)
			_goal = _far_corner()
			Sfx.play_at("meow", global_position + Vector3.UP * 3, 0.7, 1.2)
			stole_seed.emit()
		State.ZOOMIES:
			_lap = _nearest_lap()
			_lap_dir = [-1, 1].pick_random()
			Sfx.play_at("yowl", global_position + Vector3.UP * 3, 1.0)
			show_symbol("alert", 0.9, 1.3)
		State.CLIMB:
			_locked = false
			Sfx.play_at("chirp", global_position + Vector3.UP * 3, 0.8, 0.9)
		State.PERCH:
			_pushed = 0
			_annoyed = 0.0
			_lured = 0.0
			_bait = null
			_victim = null
			_speed = 0.0
			perched.emit()
		State.FALL:
			_speed = 0.0
			_from = global_position
			var out := hero.global_position - global_position
			out.y = 0.0
			_to = global_position + out.normalized() * 5.5
			_to.y = 0.0
			Sfx.play_at("yowl", global_position + Vector3.UP * 3, 1.0)
		State.SLEEP:
			_speed = 0.0
			if seed_body.state == Seed.State.STOLEN:
				_drop_seed()
			Sfx.purr(true)
			fell_asleep.emit()


func _turn(dir: Vector3, rate: float, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var want := atan2(-dir.x, -dir.z)
	var diff := angle_difference(rotation.y, want)
	rotation.y = rotate_toward(rotation.y, want, rate * delta)
	rig.bend = clampf(diff, -0.8, 0.8) * clampf(_speed / 4.0, 0.2, 1.0)


func _run_to(target: Vector3, speed: float, delta: float) -> float:
	_path_wait -= delta
	if _path_wait <= 0.0:
		_path_wait = 0.18
		_corner = kitchen.way_to(global_position, target)
	var to := _corner - global_position
	to.y = 0.0
	if to.length() < 0.7:
		_path_wait = 0.0
	_turn(to, lerpf(4.0, 7.5, clampf(speed / 10.0, 0.0, 1.0)), delta)
	var straight := clampf(forward().dot(to.normalized()), 0.12, 1.0)
	_speed = lerpf(_speed, speed * straight, 1.0 - exp(-6.0 * delta))
	_move(forward() * _speed * delta)
	var gap := target - global_position
	gap.y = 0.0
	return gap.length()


func _move(by: Vector3) -> void:
	var p := global_position + by
	var inside := kitchen.bounds.grow(-2.0)
	p.x = clampf(p.x, inside.position.x, inside.end.x)
	p.z = clampf(p.z, inside.position.z, inside.end.z)
	global_position = p


func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _body_gap(p: Vector3) -> float:
	var a := global_position - forward() * 1.7
	var b := global_position + forward() * 2.4
	return _flat_gap(p, Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, b))


func _nearest_lap() -> int:
	var best := 0
	for i in Kitchen.LAPS.size():
		if _flat_gap(Kitchen.LAPS[i], global_position) < _flat_gap(Kitchen.LAPS[best], global_position):
			best = i
	return best


func _far_corner() -> Vector3:
	var best := Kitchen.LAPS[0]
	var score := -INF
	for p in Kitchen.LAPS:
		var s := _flat_gap(p, hero.global_position) + randf() * 5.0 - (6.0 if _flat_gap(p, global_position) < 3.0 else 0.0)
		if s > score:
			score = s
			best = p
	return best


# --- being annoyed ----------------------------------------------------------------

func hit_by_seed(at: Vector3, speed: float, charge: float) -> void:
	if state == State.SLEEP or state == State.WAIT or speed < 5.0:
		return
	Stats.add("bonks")
	Debris.puff(at, CatRig.COATS[coat][0], 14, 0.12, 4.0, Vector3.UP * 2)
	Sfx.play_at("seed_hit", at, 1.2, 0.7)
	if state in [State.CARRY, State.FALL, State.CLIMB]:
		return
	if state == State.PERCH:
		# Up there it just swats the seed away, unless the throw is really hard.
		rig.flash(0.5)
		if charge > 0.8:
			_annoyed += 0.55
			if _annoyed >= 1.0:
				_go(State.FALL)
		return
	if is_vulnerable():
		_bonk(bonk_cost * (0.75 + 0.5 * charge))
	else:
		rig.flash(0.5)
		_drain(tickle_cost)
		# A fully charged throw interrupts the wind-up.
		if charge > 0.85 and state in [State.WIGGLE, State.STALK, State.CHASE]:
			_go(State.HURT)


func hit_by_slam(at: Vector3) -> void:
	if state == State.SLEEP or state == State.WAIT:
		return
	if state == State.PERCH:
		if absf(at.y - global_position.y) < 1.5 and _flat_gap(at, global_position) < 5.0:
			_go(State.FALL)
		return
	var gap := minf(_body_gap(at), _flat_gap(at, rig.head.global_position))
	if is_vulnerable() and gap < 3.2:
		_bonk(slam_cost)
	elif gap < 2.4 and state in [State.STALK, State.WIGGLE, State.LAND, State.CHASE]:
		_drain(tickle_cost)
		_go(State.HURT)


## A lamp, a shelf, half a table... if it is big enough it counts.
func hit_by_falling(what: VoxelBody) -> void:
	if _fall_wait > 0.0 or what.volume() < 3.6 or what.global_position.y < 2.2 or state in [State.SLEEP, State.WAIT, State.POUNCE, State.CLIMB, State.PERCH, State.FALL]:
		return
	_fall_wait = 1.5
	get_tree().call_group("camera_shaker", "shake", 0.5)
	_drain(crash_cost * 1.6)
	if state != State.SLEEP and not is_vulnerable():
		if state == State.CARRY:
			_drop_seed()
		_go(State.DIZZY)


func _bonk(cost: float) -> void:
	_bonks += 1
	rig.flash(1.0)
	get_tree().call_group("camera_shaker", "shake", 0.5)
	get_tree().call_group("game", "hit_stop", 0.09)
	_drain(cost)
	if state != State.SLEEP:
		if _bonks >= 2:
			_go(State.HURT)
		else:
			Sfx.play_at("cat_hurt", global_position + Vector3.UP * 3, 0.9)
			_t = minf(_t, dizzy_time - 1.8)  # always leaves time for a second go


func _drain(cost: float) -> void:
	energy = maxf(energy - cost, 0.0)
	energy_changed.emit(energy)
	if energy <= 0.0:
		_go(State.SLEEP)
		return
	var now := 1 if energy > energy_max * 0.66 else (2 if energy > energy_max * 0.33 else 3)
	if now > phase:
		phase = now
		_wants_up = true
		phase_changed.emit(phase)


func _drop_seed() -> void:
	seed_body.pop(rig.mouth.global_position + Vector3.UP * 0.3, Vector3.UP * 7.0 - forward() * 5.0 + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	_patience = 4.0
	dropped_seed.emit()


# --- every physics tick -------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	_patience -= delta
	_smash_wait -= delta
	_fall_wait -= delta
	match state:
		State.WAIT: pass
		State.STALK: _stalk(delta)
		State.WIGGLE: _wiggle(delta)
		State.POUNCE: _pounce()
		State.LAND: _land()
		State.SWIPE: _swipe(delta)
		State.HURT: _hurt(delta)
		State.DIZZY, State.TIRED: _reel(delta)
		State.CHASE: _chase(delta)
		State.BAT: _bat(delta)
		State.CARRY: _carry(delta)
		State.ZOOMIES: _zoomies(delta)
		State.CLIMB: _climb_up(delta)
		State.PERCH: _sit_and_push(delta)
		State.FALL: _tumble()
		State.SLEEP: _sleep(delta)
		State.STROLL: _stroll(delta)
	_watch_missiles()
	if state not in [State.POUNCE, State.WAIT, State.CLIMB, State.PERCH, State.FALL]:
		global_position.y = move_toward(global_position.y, 0.0, delta * 14.0)
	rig.speed = _speed
	rig.step(delta)
	_head_shape.global_position = rig.head.global_position + rig.head.global_basis * Vector3(0, 0.3, -0.7)
	_stars.position = to_local(rig.head.global_position) + Vector3.UP * 1.7
	_stars.rotation.y += delta * 4.5
	for s: Node3D in _stars.get_children():
		s.rotation.y -= delta * 7.0
	if _speed > 1.0:
		_bell -= _speed * delta
		if _bell < 0.0:
			_bell = 3.4
			Sfx.play_at("bell", global_position + Vector3.UP * 2, 0.35)
	if state not in [State.WAIT, State.POUNCE, State.STROLL]:
		_make_room()


## The avocado cannot stand inside the cat.
func _make_room() -> void:
	var gap := _body_gap(hero.global_position)
	if gap < 1.35 and absf(hero.global_position.y - global_position.y) < 2.8 and hero.global_position.y > global_position.y - 1.5:
		var a := global_position + forward() * clampf((hero.global_position - global_position).dot(forward()), -1.7, 2.4)
		var out := hero.global_position - a
		out.y = 0.0
		hero.shove((out.normalized() if out.length() > 0.05 else global_basis.x) * 55.0 * get_physics_process_delta_time())


func _stalk(delta: float) -> void:
	rig.look_at_point = hero.global_position + Vector3.UP
	rig.tail_speed = 2.2 + phase
	rig.head_drop = 0.15
	var gap := _flat_gap(hero.global_position, global_position)
	if seed_body.is_loose() and _patience <= 0.0:
		_react += delta
		rig.pupils = 1.0
		rig.look_at_point = seed_body.global_position
		if _react > 0.4:
			_go(State.CHASE)
			return
	# Circle around the avocado at a respectful distance.
	var away := global_position - hero.global_position
	away.y = 0.0
	var spot := hero.global_position + away.normalized().rotated(Vector3.UP, 0.75 * _orbit) * 7.0
	_goal_wait -= delta
	if _goal_wait <= 0.0:
		_goal_wait = 0.8
		_goal = kitchen.nearest_walkable(spot)
	var pace := walk_speed * (1.0 + 0.18 * (phase - 1)) * lerpf(1.0, 2.7, clampf((gap - 9.0) / 9.0, 0.0, 1.0))
	if _run_to(_goal, pace, delta) < 1.0:
		_goal_wait = 0.0
	_think -= delta
	if _think > 0.0:
		return
	var bait := _tempting_string()
	if bait:
		_bait = bait
		_curious *= 0.5
		_combo = 9
		_after_string = true
		Stats.add("tricks")
		saw_string.emit()
		show_symbol("heart", 0.7, 1.3)
		_go(State.WIGGLE)
		return
	if hero.is_safe():
		return
	if gap < 4.6 and hero.global_position.y < 3.0:
		_go(State.SWIPE)
	elif phase == 3 and randf() < 0.34 and _combo != -1:
		_combo = -1
		_go(State.ZOOMIES)
	elif gap < 15.0:
		_combo = 0
		_go(State.WIGGLE)
	else:
		_think = 0.3


## Any dangling twine in reach? It falls for it the first time, then less and less often.
func _tempting_string() -> Node3D:
	if randf() > _curious:
		return null
	for s: Node3D in get_tree().get_nodes_in_group(StringEnd.GROUP):
		if s.global_position.y < 6.0 and _flat_gap(s.global_position, global_position) < 20.0 and _flat_gap(s.global_position, global_position) > 4.0:
			return s
	return null


func _wiggle(delta: float) -> void:
	var long: float = wiggle_time * [1.0, 0.85, 0.7][phase - 1] * (0.55 if _combo > 0 else 1.0)
	_speed = 0.0
	rig.height = 1.42
	rig.head_drop = 0.45
	rig.pupils = 1.0
	rig.tail_lift = 0.15
	rig.tail_speed = 5.0
	rig.wiggle = smoothstep(0.1, 0.4, _t)
	var on_string := is_instance_valid(_bait)
	var prey := _bait.global_position if on_string else hero.global_position
	rig.look_at_point = prey + Vector3.UP * (0.0 if on_string else 0.6)
	if not _locked:
		_turn(prey - global_position, 6.0, delta)
		if _t > long - 0.3:
			# From here on the cat is committed. This is the moment to dodge.
			_locked = true
			var to := prey if on_string else prey + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.12
			to.y = 0.0
			var dir := (to - Vector3(global_position.x, 0, global_position.z))
			_to = to + dir.normalized() * 1.2
			show_symbol("alert", 0.45, 1.4)
			_target_ring.visible = true
			_target_ring.global_position = Vector3(to.x, 0.06, to.z)
			_target_ring.reset_physics_interpolation()
	else:
		rig.wiggle = 0.0
		rig.height = 1.1
		_turn(_to - global_position, 9.0, delta)
	if _t >= long:
		_go(State.POUNCE)
		_target_ring.visible = true


func _pounce() -> void:
	var k := clampf(_t / _air_time, 0.0, 1.0)
	_speed = 0.0
	rig.leap = 1.0 if k < 0.8 else 0.0
	rig.pitch = lerpf(0.42, -0.35, k)
	rig.ears_back = 1.0
	rig.jaw = 0.7
	rig.pupils = 1.0
	rig.tail_lift = 0.3
	rig.look_at_point = Vector3.INF
	var p := _from.lerp(_to, k)
	p.y = lerpf(_from.y, 0.0, k) + 4.0 * _apex * k * (1.0 - k)
	global_position = p
	if k >= 0.5 and is_instance_valid(_bait):
		if k >= 0.92 or not _after_string:
			_bait.queue_free()
			_bait = null
	if k > (0.2 if _from.y < 1.0 else 0.45) and _hits_something_solid():
		return
	if _body_gap(hero.global_position) < 1.5 and hero.global_position.y < p.y + 3.4 and hero.global_position.y > p.y - 1.3:
		if hero.take_hit(global_position - hero.global_position, pounce_damage, 11.0):
			_combo = 9  # satisfied, no second jump
	if k >= 1.0:
		global_position.y = 0.0
		var paws := global_position + forward() * 1.5
		VoxelBody.blast(get_tree(), paws + Vector3.DOWN * 0.1, 1.15, Vector3.UP * 4.0, true, 4.0)
		Debris.puff(paws, Color("d8cfc0"), 12, 0.12, 4.5)
		Sfx.play_at("slam", paws, 0.7, 1.2)
		get_tree().call_group("camera_shaker", "shake", 0.4)
		if _flat_gap(hero.global_position, paws) < 2.4 and hero.global_position.y < 0.7:
			hero.take_hit(paws - hero.global_position, shock_damage, 8.0)
		if _after_string and _from.y > 3.0:  # nobody lands well while staring at string
			_after_string = false
			Sfx.play_at("crash", global_position, 0.8)
			get_tree().call_group("camera_shaker", "shake", 0.6)
			_drain(crash_cost)
			if state != State.SLEEP:
				_go(State.DIZZY)
			return
		_go(State.LAND)


## Furniture and walls end a pounce the hard way.
func _hits_something_solid() -> bool:
	var at := nose()
	var hit := VoxelBody.blast(get_tree(), at, 1.45, forward() * 9.0, false, 5.0)
	var edge := kitchen.bounds.end
	var wall := absf(at.x) > edge.x - 0.5 or absf(at.z) > edge.z - 0.5
	if not wall and float(hit.heavy) < 0.19:
		return false
	var contact := Vector3(clampf(at.x, -edge.x, edge.x), clampf(at.y, 0.8, 8.0), clampf(at.z, -edge.z, edge.z))
	VoxelBody.blast(get_tree(), contact, 2.5, forward() * 11.0, true, 9.0)
	_slide = -forward() * 7.0
	Sfx.play_at("crash", contact)
	get_tree().call_group("camera_shaker", "shake", 0.9)
	get_tree().call_group("game", "hit_stop", 0.12)
	Debris.puff(contact, CatRig.COATS[coat][0], 16, 0.12, 5.0)
	_drain(crash_cost * (2.0 if _after_string else 1.0))  # it was not looking at all
	_after_string = false
	if is_instance_valid(_bait):
		_bait.queue_free()
		_bait = null
	if state != State.SLEEP:
		_go(State.DIZZY)
	return true


func _land() -> void:
	rig.height = lerpf(1.2, CatRig.STAND, smoothstep(0.1, 0.5, _t))
	rig.look_at_point = hero.global_position + Vector3.UP
	if _t < 0.5:
		return
	if phase >= 2 and _combo < phase - 1 and randf() < 0.7 and not seed_body.is_loose():
		_combo += 1
		_go(State.WIGGLE)
	else:
		_go(State.STALK)


func _swipe(delta: float) -> void:
	var long: float = 0.95 * [1.0, 0.88, 0.76][phase - 1]
	var k := _t / long
	rig.swipe = minf(k, 1.0)
	rig.ears_back = 1.0
	rig.pupils = 0.8
	rig.look_at_point = hero.global_position + Vector3.UP * 0.5
	if k < 0.5:
		_turn(hero.global_position - global_position, 3.6, delta)
	if k > 0.62 and not _struck:
		_struck = true
		var paw := global_position + forward() * 3.3 + Vector3.UP * 0.8
		Sfx.play_at("throw", paw, 0.9, 0.7)
		VoxelBody.blast(get_tree(), paw, 1.2, global_basis.x * -rig.swipe_side * 9.0, true, 6.0)
		var to := hero.global_position - global_position
		to.y = 0.0
		if to.length() < 5.2 and forward().dot(to.normalized()) > 0.42 and hero.global_position.y < 3.0:
			hero.take_hit(global_position - hero.global_position, swipe_damage, 10.0)
		if seed_body.is_loose() and _flat_gap(seed_body.global_position, paw) < 2.6:
			_knock_seed()
	if k >= 1.15:
		_go(State.STALK)


func _knock_seed() -> void:
	# Bat it towards the middle of the room, wide of the avocado, so things break on the way.
	var dir := (Vector3(randf_range(-7, 7), 0, randf_range(-6, 6)) - seed_body.global_position)
	dir.y = 0.0
	dir = dir.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	seed_body.launch(seed_body.global_position + Vector3.UP * 0.25, dir * randf_range(13.0, 18.0) + Vector3.UP * randf_range(4.0, 7.0), 0.0)
	Sfx.play_at("seed_hit", seed_body.global_position, 1.0)


func _hurt(delta: float) -> void:
	rig.ears_back = 1.0
	rig.eyes_open = 0.35
	rig.jaw = 0.8 if _t < 0.35 else 0.0
	rig.tail_puff = 1.0
	rig.height = 1.9
	rig.look_at_point = hero.global_position
	_speed = 0.0
	if _t < 0.4:
		_move(-forward() * 6.0 * delta)
	if _t > 0.75:
		_patience = 1.2
		_go(State.STALK)


func _reel(delta: float) -> void:
	_speed = 0.0
	_slide = _slide.move_toward(Vector3.ZERO, delta * 16.0)
	_move(_slide * delta)
	rig.look_at_point = Vector3.INF
	if state == State.DIZZY:
		rig.dizzy = 1.0
		rig.height = 1.45
		rig.eyes_open = 0.85
		rig.pupils = 0.15
		rig.tail_lift = 0.1
		rig.tail_speed = 0.8
	else:
		rig.height = 1.25
		rig.head_drop = 0.5
		rig.jaw = 0.45 + 0.35 * sin(_t * 13.0)
		rig.eyes_open = 0.45
		rig.tail_lift = 0.0
	if _t > dizzy_time * [1.0, 0.92, 0.85][phase - 1]:
		_patience = 1.0
		_go(State.STALK)


func _chase(delta: float) -> void:
	if not seed_body.is_loose():
		_go(State.STALK)
		return
	var at := seed_body.global_position
	rig.look_at_point = at
	rig.pupils = 1.0
	rig.tail_lift = 0.9
	rig.tail_speed = 3.0
	var gap := _run_to(at, chase_speed, delta)
	if gap < 3.5 and at.y < 3.2 and forward().dot((at - global_position).normalized()) > 0.35:
		_go(State.BAT)
	elif gap < 2.0 and at.y >= 3.2:
		_patience = 3.0
		_go(State.STALK)
	elif _t > 7.0:
		_patience = 2.5
		_go(State.STALK)


func _bat(delta: float) -> void:
	var k := _t / 0.62
	rig.look_at_point = seed_body.global_position
	rig.pupils = 1.0
	rig.head_tilt = 0.25
	rig.tail_lift = 0.9
	rig.swipe = minf(k, 1.0)
	if seed_body.is_loose():
		_turn(seed_body.global_position - global_position, 5.0, delta)
	if k > 0.62 and not _struck:
		_struck = true
		if seed_body.is_loose() and _flat_gap(seed_body.global_position, global_position) < 4.6:
			_bats += 1
			if _bats % 2 == 0:  # bat it around, then run off with it
				_go(State.CARRY)
				return
			_knock_seed()
	if k > 1.3:
		_go(State.CHASE if seed_body.is_loose() else State.STALK)


func _carry(delta: float) -> void:
	rig.look_at_point = Vector3.INF
	rig.head_drop = -0.25
	rig.tail_lift = 1.0
	rig.tail_speed = 3.0
	rig.jaw = 0.55
	if _run_to(_goal, carry_speed * (1.0 + 0.06 * (phase - 1)), delta) < 1.6:
		_goal = _far_corner()
	# Yank the tail!
	var tail := rig.tail_tip.global_position
	var mid := rig.tail_tip.get_parent_node_3d().get_parent_node_3d().get_parent_node_3d().global_position
	var h := hero.global_position + Vector3.UP * 0.9
	if _t > 0.8 and minf(_flat_gap(h, tail), _flat_gap(h, mid)) < 1.35 and h.y < maxf(tail.y, mid.y) + 1.6:
		_drop_seed()
		_drain(tickle_cost * 1.5)
		get_tree().call_group("camera_shaker", "shake", 0.4)
		if state != State.SLEEP:
			show_symbol("alert", 0.6, 1.2)
			_go(State.HURT)
	elif _t > carry_time:
		_drop_seed()
		_go(State.STALK)


func _zoomies(delta: float) -> void:
	rig.look_at_point = Vector3.INF
	rig.ears_back = 0.9
	rig.tail_puff = 1.0
	rig.pupils = 1.0
	if _t < 0.75:  # warning first
		rig.height = 1.6
		rig.wiggle = 0.8
		rig.jaw = 1.0
		_turn(Kitchen.LAPS[_lap] - global_position, 5.0, delta)
		return
	var to := Kitchen.LAPS[_lap] - global_position
	to.y = 0.0
	if to.length() < 2.6:
		_lap = posmod(_lap + _lap_dir, Kitchen.LAPS.size())
	_turn(to, 6.5, delta)
	_speed = lerpf(_speed, zoomies_speed, 1.0 - exp(-4.0 * delta))
	_move(forward() * _speed * delta)
	if _smash_wait <= 0.0:
		_smash_wait = 0.1
		VoxelBody.blast(get_tree(), nose() + Vector3.DOWN * 0.7, 1.2, forward() * 8.0, false, 7.0)
	if _body_gap(hero.global_position) < 1.5 and hero.global_position.y < 3.0:
		hero.take_hit(global_position - hero.global_position, swipe_damage, 12.0)
	if _t > 5.2:
		_go(State.TIRED)


func _stroll(delta: float) -> void:
	rig.curl = 0.0
	rig.sprawl = 0.0
	rig.eyes_open = 0.0
	rig.head_drop = 0.3
	rig.tail_lift = 0.35
	rig.height = 2.0
	rig.look_at_point = Vector3.INF
	if _run_to(_goal, 3.4, delta) > 0.7:
		return
	_speed = 0.0
	state = State.WAIT
	settled.emit()


func _sleep(delta: float) -> void:
	rig.curl = 1.0
	rig.height = 0.95
	rig.eyes_open = 0.0
	rig.tail_lift = 0.0
	rig.look_at_point = Vector3.INF
	_zed -= delta
	if _zed <= 0.0:
		_zed = 1.3
		show_symbol("zed" if randf() < 0.75 else "heart", 1.6, 0.9)


# --- on the counter -----------------------------------------------------------------
# It sits up there, looks you in the eye, and pushes things off. Pull it down.

func _pick_perch() -> bool:
	var best := INF
	for p: Array in Kitchen.PERCHES:
		var b := kitchen.body(p[0])
		if b == null or b.is_queued_for_deletion() or b.anchor == VoxelBody.Anchor.LOOSE or b.count < b.start_count * 0.45:
			continue
		if b.is_empty_at((p[1] as Vector3) + Vector3.DOWN * 0.3):
			continue
		var gap := _flat_gap(p[1], global_position) + randf() * 6.0
		if gap < best:
			best = gap
			_perch_middle = p[1]
			_perch_room = p[2]
			_perch_body = b
	if best < INF:
		_perch = _perch_spot()
	return best < INF


## The edge closest to the avocado, for the best view.
func _perch_spot() -> Vector3:
	var to := hero.global_position - _perch_middle
	return _perch_middle + Vector3(clampf(to.x, -_perch_room.x, _perch_room.x), 0, clampf(to.z, -_perch_room.z, _perch_room.z))


func _climb_up(delta: float) -> void:
	rig.look_at_point = _perch + Vector3.UP
	rig.tail_lift = 0.8
	if not _locked:
		var inward := -_perch
		inward.y = 0.0
		var start := kitchen.nearest_walkable(_perch + (inward.normalized() if inward.length() > 4.0 else Vector3.BACK) * 7.5)
		if _run_to(start, chase_speed, delta) < 1.6 or _t > 4.5:
			_locked = true
			_t = 0.0
			_from = global_position
			Sfx.play_at("chirp", global_position + Vector3.UP * 3, 0.7)
		return
	_speed = 0.0
	var k := clampf(_t / 0.75, 0.0, 1.0)
	_turn(_perch - _from, 9.0, delta)
	rig.leap = 1.0 if k < 0.85 else 0.0
	rig.pitch = lerpf(0.7, -0.1, k)
	var p := _from.lerp(_perch, k)
	p.y += 4.0 * 2.2 * k * (1.0 - k)
	global_position = p
	if k >= 1.0:
		Sfx.play_at("land", _perch, 1.0, 0.6)
		get_tree().call_group("camera_shaker", "shake", 0.3)
		_go(State.PERCH)


func _sit_and_push(delta: float) -> void:
	if _t < 0.4 and _pushed > 0:  # shuffles along the edge between two pushes
		_perch = _perch.move_toward(_perch_spot(), delta * 9.0)
	global_position = global_position.lerp(_perch, 1.0 - exp(-8.0 * delta))
	rig.height = 1.8
	rig.pitch = 0.32
	rig.tail_lift = 0.25
	rig.tail_speed = 2.4
	rig.look_at_point = hero.global_position + Vector3.UP
	rig.pupils = 0.45
	_turn(hero.global_position - global_position, 3.0, delta)
	if _perch_body == null or not is_instance_valid(_perch_body) or _perch_body.is_empty_at(_perch + Vector3.DOWN * 0.3):
		_go(State.FALL)  # someone took the counter away
		return
	_annoyed = maxf(_annoyed - delta * 0.12, 0.0)
	if _watch_string(delta):
		return
	if _distracted > 0.0:  # playing with a toothpick
		_distracted -= delta
		_t = 0.0
		rig.pupils = 1.0
		rig.head_drop = 0.5
		rig.head_tilt = 0.35 * sin(_distracted * 6.0)
		rig.swipe = fmod(_distracted * 1.6, 1.0)
		rig.look_at_point = _perch + forward() * 2.0
		return
	var stare: float = stare_time * [1.0, 0.85, 0.6][phase - 1]
	if _victim == null and _t > 0.35:
		_victim = _find_victim()
		_struck = false
	if _t < stare:
		rig.head_tilt = 0.28 * sin(_t * 1.7)
		return
	var k := (_t - stare) / 0.9
	rig.swipe = clampf(k, 0.0, 1.0)
	rig.ears_back = 0.3
	if k > 0.62 and not _struck:
		_struck = true
		_push_victim()
	if k > 1.15:
		_pushed += 1
		_victim = null
		_t = 0.0
		rig.swipe = -1.0
		if _pushed >= things_to_push:  # bored
			_to = Vector3(hero.global_position.x, 0, hero.global_position.z)
			_combo = 9
			_go(State.POUNCE)


## Is there string? Then nothing else matters.
func _watch_string(delta: float) -> bool:
	if not is_instance_valid(_bait):
		_bait = null
		_lured = 0.0
		var nearest := 30.0
		for s: Node3D in get_tree().get_nodes_in_group(StringEnd.GROUP):
			var gap := s.global_position.distance_to(global_position)
			if s.global_position.y < _perch.y - 1.0 and gap < nearest:
				nearest = gap
				_bait = s
		if _bait == null:
			return false
		_victim = null
		saw_string.emit()
		show_symbol("heart", 0.8, 1.4)
		Sfx.play_at("chirp", global_position + Vector3.UP * 3, 0.9, 1.2)
	_lured += delta
	_t = 0.0
	rig.swipe = -1.0
	rig.look_at_point = _bait.global_position
	rig.pupils = 1.0
	rig.height = 1.5
	rig.head_drop = 0.35
	rig.tail_speed = 6.0
	rig.wiggle = smoothstep(0.3, 0.6, _lured)
	_turn(_bait.global_position - global_position, 6.0, delta)
	if _lured > lure_time:
		var at := _bait.global_position
		var flat := Vector3(at.x - global_position.x, 0, at.z - global_position.z)
		if flat.length() < 4.5:  # close enough to fish for it without getting up
			_bait.queue_free()
			_bait = null
			_distracted = 1.6
			return true
		_to = Vector3(at.x, 0, at.z) + flat.normalized() * 1.5
		_after_string = true
		_combo = 9
		Stats.add("tricks")
		fell_for_it.emit()
		_go(State.POUNCE)
	return true


## A toothpick with string on it landed right between its paws.
func distract(at: Vector3) -> void:
	Debris.puff(at, Color("e8dcc0"), 3, 0.06, 3.0)
	Sfx.play_at("tink", at, 0.6)
	rig.flash(0.3)
	if state == State.PERCH:
		_distracted = 1.6
		show_symbol("heart", 0.6)


## Something small and breakable at the edge of the counter.
func _find_victim() -> VoxelBody:
	var dir := hero.global_position - _perch
	dir.y = 0.0
	dir = dir.normalized()
	var spot := _perch + dir * 1.2
	var space := get_world_3d().direct_space_state
	for far: float in [4.2, 3.6, 3.0, 2.4, 1.8]:
		var at := _perch + dir * far
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 0.6, 0b10)
		if not space.intersect_ray(ray).is_empty():
			spot = at
			break
	rig.swipe_side = 1.0 if (global_transform.affine_inverse() * spot).x > 0.0 else -1.0
	for b in VoxelBody.loose_ones():
		if b.volume() < 7.0 and not b.missile and b.global_position.distance_to(spot + Vector3.UP * 0.5) < 2.2:
			return b
	var pick: Array = VICTIMS.pick_random()
	return kitchen.make(pick[0], spot + Vector3.UP * 0.05, pick[1], VoxelBody.Anchor.LOOSE, pick[2], randf() * TAU)


func _push_victim() -> void:
	if not is_instance_valid(_victim) or _victim.is_queued_for_deletion():
		return
	var to := hero.global_position + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.35
	var time := clampf(_flat_gap(to, _victim.global_position) / 15.0, 0.75, 1.4)
	var way := to - _victim.global_position
	_victim.sleeping = false
	_victim.linear_velocity = way / time + Vector3.UP * 12.0 * time
	_victim.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	_victim.arm()
	_missiles.append(_victim)
	if not _victim.burst.is_connected(_on_burst):
		_victim.burst.connect(_on_burst)
	Sfx.play_at("dash", _victim.global_position, 0.8, 0.7)
	_target_ring.visible = true
	_target_ring.global_position = Vector3(to.x, to.y + 0.06, to.z)
	_target_ring.reset_physics_interpolation()
	get_tree().create_timer(time + 0.1).timeout.connect(func() -> void:
		if state == State.PERCH:
			_target_ring.visible = false)


func _watch_missiles() -> void:
	for i in range(_missiles.size() - 1, -1, -1):
		if not is_instance_valid(_missiles[i]) or not _missiles[i].missile:
			_missiles.remove_at(i)
			continue
		var b := _missiles[i]
		if b.global_position.distance_to(hero.global_position + Vector3.UP * 0.8) < 1.05:
			b.explode()


func _on_burst(at: Vector3) -> void:
	get_tree().call_group("camera_shaker", "shake", 0.22)
	if at.distance_to(hero.global_position + Vector3.UP * 0.6) < 2.0:
		hero.take_hit(at - hero.global_position, missile_damage, 7.0)


func _tumble() -> void:
	var k := clampf(_t / 0.62, 0.0, 1.0)
	rig.jaw = 1.0
	rig.ears_back = 1.0
	rig.tail_puff = 1.0
	rig.pupils = 1.0
	rig.leap = 0.7
	rig.roll = sin(k * PI) * 1.1
	rig.pitch = -0.7 * sin(k * PI)
	rig.look_at_point = Vector3.INF
	var p := _from.lerp(_to, k)
	p.y = lerpf(_from.y, 0.0, k * k) + 1.2 * sin(k * PI)
	var inside := kitchen.bounds.grow(-2.0)
	global_position = Vector3(clampf(p.x, inside.position.x, inside.end.x), maxf(p.y, 0.0), clampf(p.z, inside.position.z, inside.end.z))
	if k < 1.0:
		return
	global_position.y = 0.0
	_slide = Vector3.ZERO
	Sfx.play_at("crash", global_position)
	VoxelBody.blast(get_tree(), global_position + Vector3.DOWN * 0.2, 2.6, Vector3.UP * 7.0, true, 8.0)
	Debris.puff(global_position + Vector3.UP, CatRig.COATS[coat][0], 18, 0.13, 5.0)
	get_tree().call_group("camera_shaker", "shake", 0.9)
	get_tree().call_group("game", "hit_stop", 0.12)
	_drain(crash_cost * 1.5)
	if state != State.SLEEP:
		_go(State.DIZZY)
