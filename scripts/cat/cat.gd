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

enum State { WAIT, STALK, WIGGLE, POUNCE, LAND, SWIPE, HURT, DIZZY, TIRED, CHASE, BAT, CARRY, ZOOMIES, SLEEP }

@export var coat := CatRig.Coat.TUXEDO
@export_group("Energy")
@export var energy_max := 100.0
@export var crash_cost := 4.0
@export var bonk_cost := 7.0  ## seed on the head while dizzy
@export var slam_cost := 10.0
@export var tickle_cost := 2.0  ## seed while wide awake
@export_group("Speed")
@export var walk_speed := 3.6
@export var chase_speed := 9.2
@export var carry_speed := 7.4
@export var zoomies_speed := 12.5
@export_group("Timing")
@export var think_time := 2.1
@export var wiggle_time := 1.05
@export var dizzy_time := 4.2
@export var carry_time := 9.0
@export_group("Damage to freshness")
@export var pounce_damage := 18.0
@export var swipe_damage := 13.0
@export var shock_damage := 9.0

const LAPS: Array[Vector3] = [Vector3(-7, 0, -4.8), Vector3(0, 0, -5.2), Vector3(7.5, 0, -4.8), Vector3(9.3, 0, 1), Vector3(7.5, 0, 7.4), Vector3(0, 0, 8.0), Vector3(-5.5, 0, 6.6), Vector3(-6.5, 0, 1)]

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
var _symbols := {}


func _ready() -> void:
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


## The cat already has the seed in its mouth: the fight opens with a chase.
func start_fight() -> void:
	_go(State.CARRY)


func _go(next: State) -> void:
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
			_air_time = clampf(reach / 16.0, 0.42, 0.8)
			_apex = 1.3 + reach * 0.10 + hero.global_position.y * 0.45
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
	p.x = clampf(p.x, -Kitchen.WIDTH * 0.5 + 2.0, Kitchen.WIDTH * 0.5 - 2.0)
	p.z = clampf(p.z, -Kitchen.DEPTH * 0.5 + 2.0, Kitchen.DEPTH * 0.5 - 2.0)
	global_position = p


func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _body_gap(p: Vector3) -> float:
	var a := global_position - forward() * 1.7
	var b := global_position + forward() * 2.4
	return _flat_gap(p, Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, b))


func _nearest_lap() -> int:
	var best := 0
	for i in LAPS.size():
		if _flat_gap(LAPS[i], global_position) < _flat_gap(LAPS[best], global_position):
			best = i
	return best


func _far_corner() -> Vector3:
	var best := LAPS[0]
	var score := -INF
	for p in LAPS:
		var s := _flat_gap(p, hero.global_position) + randf() * 5.0 - (6.0 if _flat_gap(p, global_position) < 3.0 else 0.0)
		if s > score:
			score = s
			best = p
	return best


# --- being annoyed ----------------------------------------------------------------

func hit_by_seed(at: Vector3, speed: float, charge: float) -> void:
	if state == State.SLEEP or state == State.WAIT or speed < 5.0:
		return
	Debris.puff(at, CatRig.COATS[coat][0], 14, 0.12, 4.0, Vector3.UP * 2)
	Sfx.play_at("seed_hit", at, 1.2, 0.7)
	if state == State.CARRY:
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
	var gap := minf(_body_gap(at), _flat_gap(at, rig.head.global_position))
	if is_vulnerable() and gap < 3.2:
		_bonk(slam_cost)
	elif gap < 2.4 and state in [State.STALK, State.WIGGLE, State.LAND, State.CHASE]:
		_drain(tickle_cost)
		_go(State.HURT)


## A lamp, a shelf, half a table... if it is big enough it counts.
func hit_by_falling(what: VoxelBody) -> void:
	if _fall_wait > 0.0 or what.count < 260 or what.global_position.y < 2.2 or state in [State.SLEEP, State.WAIT, State.POUNCE]:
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
		State.SLEEP: _sleep(delta)
	if state != State.POUNCE and state != State.WAIT:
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
	if state != State.WAIT and state != State.POUNCE:
		_make_room()


## The avocado cannot stand inside the cat.
func _make_room() -> void:
	var gap := _body_gap(hero.global_position)
	if gap < 1.35 and hero.global_position.y < 2.8:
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
	var pace := walk_speed * (1.0 + 0.18 * (phase - 1)) * (1.5 if gap > 10.0 else 1.0)
	if _run_to(_goal, pace, delta) < 1.0:
		_goal_wait = 0.0
	_think -= delta
	if _think > 0.0 or hero.is_safe():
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


func _wiggle(delta: float) -> void:
	var long: float = wiggle_time * [1.0, 0.85, 0.7][phase - 1] * (0.55 if _combo > 0 else 1.0)
	_speed = 0.0
	rig.height = 1.42
	rig.head_drop = 0.45
	rig.pupils = 1.0
	rig.tail_lift = 0.15
	rig.tail_speed = 5.0
	rig.wiggle = smoothstep(0.1, 0.4, _t)
	rig.look_at_point = hero.global_position + Vector3.UP * 0.6
	if not _locked:
		_turn(hero.global_position - global_position, 6.0, delta)
		if _t > long - 0.3:
			# From here on the cat is committed. This is the moment to dodge.
			_locked = true
			var to := hero.global_position + Vector3(hero.velocity.x, 0, hero.velocity.z) * 0.12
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
	p.y = 4.0 * _apex * k * (1.0 - k)
	global_position = p
	if k > 0.1 and _hits_something_solid():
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
		_go(State.LAND)


## Furniture and walls end a pounce the hard way.
func _hits_something_solid() -> bool:
	var at := nose()
	var hit := VoxelBody.blast(get_tree(), at, 1.45, forward() * 9.0, false, 5.0)
	var edge := Vector3(Kitchen.WIDTH * 0.5, 0, Kitchen.DEPTH * 0.5)
	var wall := absf(at.x) > edge.x - 0.5 or absf(at.z) > edge.z - 0.5
	if not wall and int(hit.heavy) < 45:
		return false
	var contact := Vector3(clampf(at.x, -edge.x, edge.x), clampf(at.y, 0.8, 8.0), clampf(at.z, -edge.z, edge.z))
	VoxelBody.blast(get_tree(), contact, 2.5, forward() * 11.0, true, 9.0)
	_slide = -forward() * 7.0
	Sfx.play_at("crash", contact)
	get_tree().call_group("camera_shaker", "shake", 0.9)
	get_tree().call_group("game", "hit_stop", 0.12)
	Debris.puff(contact, CatRig.COATS[coat][0], 16, 0.12, 5.0)
	_drain(crash_cost)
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
		_turn(LAPS[_lap] - global_position, 5.0, delta)
		return
	var to := LAPS[_lap] - global_position
	to.y = 0.0
	if to.length() < 2.6:
		_lap = posmod(_lap + _lap_dir, LAPS.size())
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
