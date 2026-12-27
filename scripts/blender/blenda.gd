class_name Blenda
extends AnimatableBody3D
## BLENDA. She was a wedding present, and since then she has been in the cupboard. Eleven years. Tonight
## somebody needs her, and she is not going to stop because of two halves of an avocado.
##
## Nothing from outside can hurt her. What goes in can. Whatever is too hard or too hot for her makes
## her big yellow button pop out for a few seconds, and that one switches her off, for a moment.
##
## 1. With the lid on she breathes in through the small hole. Salt is too hard.
## 2. Without a lid she spits. A chili is too hot, but it has to go in from above.
## 3. Turbo. Everything flies, and there is only one thing left that is hard enough.

signal choked(on: PocketItem)
signal struck  ## somebody pressed the button
signal recovered
signal missed(at: Vector3)  ## the seed hit something else
signal nibbled  ## she had him, and he did not fit
signal turned_to(what: State)  ## and what she does next

enum State { ASLEEP, ACTING, TALK, STOMP, SUCK, SPIT, JAMMED, HOT, TURBO, OFF }

const ENERGY := [100.0, 67.0, 34.0]
const NEEDED := 3  ## so often somebody has to press the button in each stage. And every time she tries a bit harder
const REACH := 17.0  ## how far away one can feel the wind
const FEET := 5.4  ## who is closer than this gets lifted
const OPEN_FOR := 9.0  ## seconds with the button out
const WAVE := 15.0  ## how fast the shock runs over the counter
const HOME := Vector3(90.0, 0.0, -2.5)
const SALSA := Color(0.89, 0.42, 0.22)

var hero: Avocado
var duo: Duo
var level: Counter
var rig: BlendaRig
var state := State.ASLEEP
var stage := 1
var energy := 100.0
var energy_max := 100.0
var hits := 0  ## in this stage
var wind := 0.0  ## 0..1
var tame := false  ## she waits
var no_grab := false  ## the story takes care of him

var _t := 0.0
var _round := 0
var _yaw := 0.0
var _jumps := 0
var _hop := 0.0
var _waves: Array[Dictionary] = []
var _wave_mesh: MultiMesh
var _streaks: MultiMesh
var _motor: AudioStreamPlayer3D
var _howl: AudioStreamPlayer3D
var _lumps: Array[Dictionary] = []
var _puddles: Array[Dictionary] = []
var _spits := 0
var _grabbed := false
var _eating: PocketItem
var _said := 0.0
var _smoke := 0.0
var _low := 0.0


func _ready() -> void:
	add_to_group("blenda")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	sync_to_physics = false
	collision_layer = 0b10
	collision_mask = 0
	for part: Array in [[Vector3(9.0, 6.8, 9.0), 3.4]]:
		var box := CollisionShape3D.new()
		box.shape = BoxShape3D.new()
		(box.shape as BoxShape3D).size = part[0]
		box.position.y = part[1]
		add_child(box)
	var tube := CollisionShape3D.new()
	tube.shape = CylinderShape3D.new()
	(tube.shape as CylinderShape3D).radius = 4.15
	(tube.shape as CylinderShape3D).height = BlendaRig.TALL - 0.2
	tube.position.y = BlendaRig.JAR_AT + BlendaRig.TALL * 0.5
	add_child(tube)
	rig = BlendaRig.new()
	add_child(rig)
	global_position = HOME
	_wave_mesh = _cubes(150, Color8(112, 119, 131), true)
	_streaks = _cubes(90, Color(0.92, 0.96, 1.0, 0.5), false)
	_motor = Sfx.ambience("blender", self, HOME + Vector3.UP * 6.0, 0.001, 34.0)
	_howl = Sfx.ambience("wind", self, HOME + Vector3.UP * 16.0, 0.001, 40.0)
	turn_to(Vector3(70, 0, 4))


func _cubes(many: int, color: Color, shaded: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if not shaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = mat
	mm.mesh = box
	mm.instance_count = many
	mm.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 40, 80))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.top_level = true
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in many:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	return mm


func turn_to(at: Vector3) -> void:
	_yaw = atan2(at.x - global_position.x, at.z - global_position.z)
	rotation.y = _yaw


func gap() -> float:
	return Vector2(hero.global_position.x - global_position.x, hero.global_position.z - global_position.z).length()


func is_open() -> bool:
	return state in [State.JAMMED, State.HOT]


## For the crosshair. ZERO when there is nothing to hit.
func goal() -> Node3D:
	return rig.button if is_open() else null


func begin(which: int) -> void:
	stage = which
	hits = 0
	energy = ENERGY[which - 1]
	_round = 0
	_grabbed = false
	rig.pop = 0.0
	rig.glow = 0.0
	rig.lid.visible = which == 1
	rig.crack(0 if which < 3 else 2)
	rig.full = [0.30, 0.45, 0.62][which - 1]
	_clear()
	go(State.TALK)


func _clear() -> void:
	for l in _lumps + _puddles:
		if is_instance_valid(l.node):
			(l.node as Node).queue_free()
	_lumps.clear()
	_puddles.clear()
	_waves.clear()
	for i in 150:
		_wave_mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func go(to: State) -> void:
	state = to
	_t = 0.0
	turned_to.emit(to)
	match to:
		State.TALK: rig.face = BlendaRig.Face.IDLE if stage == 1 else BlendaRig.Face.ANGRY
		State.STOMP:
			_jumps = 0
			_hop = 0.0
			rig.face = BlendaRig.Face.GLEE if stage == 1 else BlendaRig.Face.ANGRY
		State.SUCK:
			_jumps = 0
			rig.face = BlendaRig.Face.HUNGRY
			Sfx.play_at("inhale", rig.mouth(), 1.1, 0.6)
		State.SPIT:
			rig.face = BlendaRig.Face.ANGRY
			_spits = 0
		State.JAMMED:
			rig.face = BlendaRig.Face.JAM
			Sfx.play_at("jam", rig.mouth(), 1.2)
		State.HOT:
			rig.face = BlendaRig.Face.HOT
			Sfx.play_at("sizzle", rig.mouth(), 1.2, 0.8)
		State.TURBO: rig.face = BlendaRig.Face.TURBO
		State.OFF: rig.face = BlendaRig.Face.OFF
		State.ASLEEP: rig.face = BlendaRig.Face.ASLEEP


## One thing after the other. She has a programme.
func _next() -> void:
	_round += 1
	_grabbed = false  # once per breath is enough
	if tame:
		go(State.TALK)
	elif stage == 1:
		go(State.STOMP if _round % 2 == 1 else State.SUCK)
	elif stage == 2:
		go(State.SPIT if _round % 2 == 1 else State.STOMP)


func _physics_process(delta: float) -> void:
	if hero == null:
		return
	_t += delta
	_said -= delta
	var speed := 1.4
	var blow := 0.0
	match state:
		State.ASLEEP, State.OFF:
			speed = 0.0
		State.ACTING:
			speed = rig.spin
			blow = wind
		State.TALK:
			_look_at_him(delta, 3.0)
			if _t > (1.9 if stage == 1 else 1.3):
				_next()
		State.STOMP: _stomp(delta)
		State.SUCK:
			_look_at_him(delta, 1.4)
			speed = 7.0
			blow = smoothstep(0.0, 0.9, _t) * smoothstep(7.6, 7.0, _t)
			_hop_a_little()
			if _t > 7.6:
				_next()
		State.SPIT:
			_look_at_him(delta, 4.0)
			speed = 6.0
			_spit()
		State.JAMMED, State.HOT:
			speed = 0.0
			rig.shake = 1.0 if state == State.JAMMED else 0.8
			rig.pop = minf(rig.pop + delta * 4.0, 1.0)
			rig.glow = move_toward(rig.glow, 1.0 if state == State.HOT else 0.0, delta * 2.0)
			_smoke -= delta
			if _smoke <= 0.0:
				_smoke = 0.07
				Debris.puff(rig.mouth(), Color("d8d4cc") if state == State.JAMMED else Color("ff9a52"), 1, 0.16, 1.6, Vector3.UP * 5.0)
			if _t > OPEN_FOR:
				_shut_again()
				recovered.emit()
				go(State.TALK)
		State.TURBO:
			speed = 9.0
			blow = wind
			_look_at_him(delta, 1.0)
	if not is_open():
		rig.pop = maxf(rig.pop - delta * 5.0, 0.0)
		rig.glow = maxf(rig.glow - delta * 1.5, 0.0)
		rig.shake = move_toward(rig.shake, 0.9 if state == State.TURBO else 0.0, delta * 2.0)
	if state != State.ACTING:
		wind = blow if state != State.TURBO else wind
		rig.spin = lerpf(rig.spin, speed, 1.0 - exp(-4.0 * delta))
	_hear(delta)
	_blow(delta)
	_run_waves(delta)
	_fly_lumps(delta)
	_shake_him_off(delta)


## Nobody stands on her head.
func _shake_him_off(delta: float) -> void:
	var at := hero.global_position
	if at.y < BlendaRig.JAR_AT or gap() > 5.2 or not hero.controllable:
		return
	var away := Vector3(at.x - global_position.x, 0, at.z - global_position.z)
	away = away.normalized() if away.length() > 0.3 else Vector3.LEFT
	hero.velocity += away * 60.0 * delta
	if hero.is_on_floor():
		hero.velocity += away * 5.0 + Vector3.UP * 5.0


func _hear(delta: float) -> void:
	var k := clampf(rig.spin / 9.0, 0.0, 1.0)
	_low = lerpf(_low, k, 1.0 - exp(-6.0 * delta))
	if is_instance_valid(_motor):
		_motor.volume_db = linear_to_db(maxf(0.001, 0.55 * sqrt(_low)))
		_motor.pitch_scale = 0.55 + 1.05 * _low
	if is_instance_valid(_howl):
		_howl.volume_db = linear_to_db(maxf(0.001, 0.9 * wind))
		_howl.pitch_scale = 0.9 + 0.35 * wind


func _look_at_him(delta: float, quick: float) -> void:
	var to := hero.global_position - global_position
	_yaw = lerp_angle(_yaw, atan2(to.x, to.z), 1.0 - exp(-quick * delta))
	rotation.y = _yaw
	rig.body.position.y = lerpf(rig.body.position.y, 0.0, 1.0 - exp(-10.0 * delta))


# --- she jumps, and the whole counter jumps with her --------------------------------------------------------

func _stomp(delta: float) -> void:
	_look_at_him(delta, 2.0)
	var beat := (1.02 if stage == 1 else 0.90) - 0.07 * hits
	var most := 2 + hits + (1 if stage == 2 else 0)
	var k := _t / beat
	if k < 1.0:
		var up := clampf((k - 0.35) / 0.65, 0.0, 1.0)
		rig.body.scale = Vector3.ONE + Vector3(0.05, -0.08, 0.05) * sin(clampf(k / 0.35, 0.0, 1.0) * PI)
		rig.body.position.y = 4.0 * up * (1.0 - up) * 2.9
		rig.body.rotation.z = 0.05 * sin(up * PI) * (1.0 if _jumps % 2 == 0 else -1.0)
		return
	_t = 0.0
	_jumps += 1
	rig.body.position.y = 0.0
	rig.body.rotation.z = 0.0
	rig.body.scale = Vector3.ONE
	_shock()
	if _jumps >= most:
		_next()


## From the second time on she can do both: breathe in, and jump.
func _hop_a_little() -> void:
	if _jumps >= hits or _eating:
		return
	var at := 3.4 if _jumps == 0 else 5.4
	var k := (_t - at) / 0.8
	if k < 0.0:
		return
	rig.body.position.y = 4.0 * k * (1.0 - k) * 2.2
	if k >= 1.0:
		rig.body.position.y = 0.0
		_jumps += 1
		_shock()


func _shock() -> void:
	_waves.append({"r": 4.8, "hit": false})
	Sfx.play_at("slam", global_position, 1.2, 0.7)
	get_tree().call_group("camera_shaker", "shake", 0.45)
	Debris.puff(global_position + Vector3.UP * 0.3, Color("cfc8ba"), 24, 0.14, 8.0)
	for n: Node in get_tree().get_nodes_in_group(PocketItem.GROUP):
		var item := n as PocketItem
		if item.is_there() and item.global_position.distance_to(global_position) < 24.0:
			item.linear_velocity += Vector3.UP * 4.0


func _run_waves(delta: float) -> void:
	var n := 0
	for w: Dictionary in _waves.duplicate():
		w.r = float(w.r) + WAVE * delta
		var r: float = w.r
		if r > 27.0:
			_waves.erase(w)
			continue
		var high := 1.05 * clampf(1.2 - r / 30.0, 0.3, 1.0)
		for i in 50:
			if n >= 150:
				break
			var a := i * TAU / 50.0 + r * 0.05
			var at := global_position + Vector3(cos(a) * r, 0, sin(a) * r)
			var here := at.x < Counter.EAST - 0.3 and at.x > 70.4 and at.z > Counter.BACK + 0.3 and at.z < Counter.FRONT - 0.2
			var size := Vector3(r * TAU / 50.0 * 0.92, high * (0.7 + 0.3 * sin(i * 2.1)), 0.7) if here else Vector3.ZERO
			_wave_mesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled_local(size), at + Vector3.UP * size.y * 0.3))
			n += 1
		if not w.hit and absf(gap() - r) < 0.75 and hero.global_position.y < 0.75:
			w.hit = true
			hero.take_hit(global_position - hero.global_position, 9.0, 8.0)
		if duo and absf(Vector2(duo.other.global_position.x - global_position.x, duo.other.global_position.z - global_position.z).length() - r) < 2.6 and duo.other.is_on_floor() and duo.other.state == OtherHalf.State.FOLLOW:
			duo.other.velocity.y = 10.0
	for i in range(n, 150):
		_wave_mesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


# --- the wind ---------------------------------------------------------------------------------------------------

func _blow(delta: float) -> void:
	_draw_wind(delta)
	if wind < 0.02 or no_grab or not hero.controllable:
		return
	var to := global_position - hero.global_position
	to.y = 0.0
	var d := to.length()
	var near := smoothstep(REACH * (1.6 if state == State.TURBO else 1.0), 6.0, d)
	var salty := duo != null and duo.inside is PocketSalt
	var pull := wind * near * (52.0 if hero.is_on_floor() else 24.0) * (0.12 if salty else 1.0)
	var way := to.normalized()
	hero.velocity += (way + way.cross(Vector3.UP) * 0.35) * pull * delta
	if d < FEET + 0.7 and wind > 0.6 and not salty and not _grabbed and hero.global_position.y < 6.0 and not hero.is_safe():
		_lift_him()


## He is too big for that hole. She tries anyway.
func _lift_him() -> void:
	_grabbed = true
	hero.controllable = false
	hero.velocity = Vector3.ZERO
	var from := hero.global_position
	var a0 := atan2(from.z - global_position.z, from.x - global_position.x)
	var r0 := maxf(gap(), 5.2)
	Sfx.play_at("whoosh", from, 1.2, 1.2)
	hero.set_physics_process(false)
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero.model.panic = true
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var a := a0 + k * TAU * 1.6
		hero.global_position = global_position + Vector3(cos(a), 0, sin(a)) * lerpf(r0, 4.9, k) + Vector3.UP * lerpf(from.y, BlendaRig.RIM + 1.4, k)
		hero.model.rotation = Vector3(k * 9.0, -a, k * 5.0), 0.0, 1.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sfx.play_at("clunk", rig.mouth(), 1.4, 0.7)
		hero.model.squash(0.45)
		get_tree().call_group("camera_shaker", "shake", 0.5))
	t.tween_interval(0.25)
	t.tween_callback(func() -> void:
		hero.model.rotation = Vector3(0, hero._facing, 0)
		hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		hero.set_physics_process(true)
		hero.reset_physics_interpolation()
		hero.controllable = true
		hero.model.panic = not hero.has_seed and duo.inside == null and not duo.other.holding
		var away := hero.global_position - global_position
		away = Vector3(minf(away.x, -2.0), 0, away.z).normalized()  # not out of the window
		hero.global_position = global_position + away * 6.0 + Vector3.UP * BlendaRig.RIM
		hero.reset_physics_interpolation()
		hero.take_hit(-away, 12.0, 9.0)
		nibbled.emit())


func _draw_wind(_delta: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	for i in 90:
		if wind < 0.02:
			_streaks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var k := fposmod(time * (0.42 + 0.05 * (i % 5)) + i * 0.0913, 1.0)
		var a := i * 2.4 + k * 9.0
		var r := lerpf(16.0, 2.2, pow(k, 0.62))
		var y := lerpf(0.5 + (i % 7) * 0.35, BlendaRig.RIM + 1.4, pow(k, 2.2))
		var at := global_position + Vector3(cos(a) * r, y, sin(a) * r)
		var out := at.z < Counter.BACK + 0.3 or at.x > Counter.EAST - 0.3
		var size := Vector3(0.9 + 1.6 * k, 0.07, 0.07) * wind * sin(k * PI) if not out else Vector3.ZERO
		_streaks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a - PI * 0.5).scaled_local(size), at))


## It leaves his belly, goes round her once and a half, and in it goes.
func eat(item: PocketItem) -> void:
	if state == State.ACTING or _eating:
		return
	_eating = item
	_grabbed = true  # her mouth is full
	item.freeze = true
	item.collision_layer = 0
	item._on_its_way = true
	var from := item.global_position
	var a0 := atan2(from.z - global_position.z, from.x - global_position.x)
	var r0 := Vector2(from.x - global_position.x, from.z - global_position.z).length()
	var from_above := from.y > BlendaRig.RIM - 1.0
	var time := 0.55 if from_above else 1.15
	Sfx.play_at("whoosh", from, 0.9, 1.4)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var a := a0 + k * (TAU * 1.3 if not from_above else 0.6)
		var r := lerpf(r0, 0.0, pow(k, 1.6)) if from_above else maxf(lerpf(maxf(r0, 6.0), 4.9, minf(k * 1.4, 1.0)) * (1.0 - smoothstep(0.86, 1.0, k)), 0.0)
		var y := lerpf(from.y, BlendaRig.RIM - 2.0, k) + 3.0 * sin(k * PI) if from_above else lerpf(from.y, BlendaRig.RIM + 2.8, smoothstep(0.0, 0.86, k)) - 5.0 * smoothstep(0.88, 1.0, k)
		item.global_position = global_position + Vector3(cos(a) * r, y, sin(a) * r)
		item.rotation += Vector3(0.21, 0.13, 0.17), 0.0, 1.0, time)
	t.tween_callback(func() -> void:
		item._on_its_way = false
		item.use_up(5.0)
		_eating = null
		_swallowed(item))


func _swallowed(item: PocketItem) -> void:
	go(State.HOT if item is PocketChili else State.JAMMED)
	Debris.puff(rig.mouth(), Color("fff2c0") if item is PocketSalt else Color("ff7a2c"), 26, 0.12, 6.0, Vector3.UP * 5.0)
	get_tree().call_group("camera_shaker", "shake", 0.5)
	choked.emit(item)


func _shut_again() -> void:
	rig.shake = 0.0


## Called by the seed.
func hit_by_seed(at: Vector3, _speed: float, _charge: float) -> void:
	if not is_open() or at.distance_to(rig.button_place()) > 3.6:
		Sfx.play_at("clang" if at.y < BlendaRig.JAR_AT else "clink", at, 0.7, 1.4)
		missed.emit(at)
		return
	hits += 1
	Sfx.play_at("clunk", at, 1.5, 0.7)
	Sfx.play_at("power_down", global_position, 1.0, 1.2)
	Debris.puff(at, Color("ffe08a"), 26, 0.10, 7.0)
	rig.pop = 0.0
	energy = maxf(energy - 33.0 / NEEDED, 1.0)
	_shut_again()
	go(State.TALK)
	_t = -1.4
	rig.face = BlendaRig.Face.SAD
	struck.emit()


# --- without a lid --------------------------------------------------------------------------------------------------

func _spit() -> void:
	var most := 5 + 2 * hits
	var beat := 0.66 - 0.07 * hits
	if _t > 0.9 + _spits * beat and _spits < most:
		_spits += 1
		_throw_a_lump()
	if _t > 0.9 + most * beat + 0.9:
		_next()


func _throw_a_lump() -> void:
	var mi := MeshInstance3D.new()
	var g := VoxelGrid.load_vox("res://assets/props/toys/blob_%d.vox" % (_spits % 4))
	mi.mesh = VoxelMesher.whole_mesh(g, 0.16, Vector3.INF, _salsa(g.palette))
	mi.material_override = VoxelBody.MATERIAL
	mi.top_level = true
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.9
	disc.bottom_radius = 1.9
	disc.height = 0.03
	disc.radial_segments = 14
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.86, 0.98, 0.36, 0.34)
	disc.material = mat
	ring.mesh = disc
	ring.top_level = true
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.add_child(ring)
	var time := 1.25
	var goal_at := hero.global_position + Vector3(hero.velocity.x, 0, hero.velocity.z) * (0.75 if _spits % 2 else 0.2) + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
	goal_at = Vector3(clampf(goal_at.x, 71.5, Counter.EAST - 1.5), 0.0, clampf(goal_at.z, Counter.BACK + 1.5, Counter.FRONT - 1.2))
	var from := rig.mouth() + Vector3.UP
	mi.global_position = from
	ring.global_position = goal_at + Vector3.UP * 0.06
	_lumps.append({"node": mi, "ring": ring, "from": from, "to": goal_at, "t": 0.0, "time": time})
	rig.body.scale = Vector3(0.96, 1.06, 0.96)
	create_tween().tween_property(rig.body, "scale", Vector3.ONE, 0.25)
	Sfx.play_at("spit", from, 1.1, randf_range(0.8, 1.0))
	Debris.puff(from, SALSA, 8, 0.12, 3.0, Vector3.UP * 4.0)


## The same lumps as everywhere, in another colour. There is no avocado in there yet.
func _salsa(from: PackedColorArray) -> PackedColorArray:
	var pal := from.duplicate()
	for i in range(1, 240):
		var light := pal[i].get_luminance()
		var c := Color(0.89, 0.42, 0.22).srgb_to_linear() * (0.55 + 1.5 * light)
		c.a = pal[i].a
		pal[i] = c
	return pal


func _fly_lumps(delta: float) -> void:
	for l: Dictionary in _lumps.duplicate():
		l.t = float(l.t) + delta / float(l.time)
		var k: float = l.t
		var mi: MeshInstance3D = l.node
		mi.global_position = (l.from as Vector3).lerp(l.to, k) + Vector3.UP * 9.0 * 4.0 * k * (1.0 - k)
		mi.rotation += Vector3(5, 3, 4) * delta
		(l.ring as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3(0.35 + 0.65 * k, 1, 0.35 + 0.65 * k)), (l.to as Vector3) + Vector3.UP * 0.06)
		if k < 1.0:
			continue
		_lumps.erase(l)
		mi.queue_free()
		_splat(l.to)
	for p: Dictionary in _puddles.duplicate():
		p.t = float(p.t) - delta
		var node: Node3D = p.node
		node.scale = Vector3.ONE * clampf(float(p.t) * 1.5, 0.01, 1.0)
		if float(p.t) <= 0.0:
			node.queue_free()
			_puddles.erase(p)
			continue
		var to := hero.global_position - node.global_position
		if Vector2(to.x, to.z).length() < 1.7 and to.y < 0.6 and hero.is_on_floor():  # it sticks
			hero.velocity.x *= exp(-7.0 * delta)
			hero.velocity.z *= exp(-7.0 * delta)


func _splat(at: Vector3) -> void:
	Sfx.play_at("splat", at, 0.9, randf_range(0.8, 1.1))
	Debris.puff(at + Vector3.UP * 0.4, SALSA, 22, 0.13, 5.0, Vector3.UP * 2.0)
	if hero.global_position.distance_to(at) < 1.95:
		hero.take_hit(at - hero.global_position, 9.0, 8.0)
	var g := VoxelGrid.create(Vector3i(17, 1, 17), VoxelGrid.make_palette({1: Color8(222, 104, 60), 2: Color8(236, 134, 82), 3: Color8(104, 146, 62), 4: Color8(244, 238, 220)}))
	for z in 17:
		for x in 17:
			var a := atan2(z - 8.0, x - 8.0)
			if Vector2(x - 8.0, z - 8.0).length() < 6.2 + 1.8 * sin(a * 4.0 + at.x):
				g.cells[g.index(x, 0, z)] = [1, 1, 2, 2, 1, 2, 1, 3, 4][randi() % 9]
	var mi := MeshInstance3D.new()
	mi.mesh = VoxelMesher.whole_mesh(g, 0.2, Vector3(-1.7, 0, -1.7))
	mi.material_override = VoxelBody.MATERIAL
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3.UP * 0.01
	_puddles.append({"node": mi, "t": 6.0})


## She says something, and one can see it.
func voice(volume := 1.0) -> void:
	if _said > 0.0:
		return
	_said = 0.8
	Sfx.play_at("diva", rig.mouth(), volume)
	create_tween().tween_property(rig.body, "scale", Vector3.ONE, 0.3).from(Vector3(0.97, 1.05, 0.97))
