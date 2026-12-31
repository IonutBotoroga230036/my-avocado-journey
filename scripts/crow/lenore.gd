class_name Lenore
extends Node3D
## The crow. Tonight the moon has laid an egg, right in front of her beak, and it already has a crack.
## She is not going to give it back.
##
## Speed one: she flies from one high place to the next, and he hunts her on the back of a cat.
## Two: she sits on her nest. A crow can't leave anything alone that glitters, and whoever puts it
## into something sticky first can see what she looks like when she can't get away.
## Three: it rains, and nobody is hunting anybody any more.

signal caught(times: int)  ## paws
signal says(what: String)  ## something has happened that she has an opinion about
signal struck(who: Node3D, way: Vector3)  ## she has hit somebody
signal got_stuck
signal broke_loose
signal took_bait
signal has_it_back  ## the seed

enum State { OFF, SIT, FLY, HIT, AIM, DIVE, BROOD, LOOK, COME, STUCK, TAKE, SNATCH, HOME, GUST, SHELTER }

const NEEDED := 3
const HOLD := 7.5  ## seconds she sticks, the first time

var state := State.OFF
var stage := 1
var hits := 0
var energy := 100.0
var energy_max := 100.0
var velocity := Vector3.ZERO
var rig: CrowRig

var spots: Array[Vector3] = []  ## where she likes to sit
var hero: Avocado
var ride: CatRide
var seed_body: Seed
var glue: Glue
var bait: Shiny
var nest := Vector3.ZERO
var home := Vector3.ZERO  ## where her feet are when she broods
var deck := 0.0  ## how high the floor is up there
var can_dive := false
var patience := 0.0  ## seconds until she dives again

var _t := 0.0
var _stay := 3.0
var _to := 0
var _safe := 0.0
var _from := Vector3.ZERO
var _goal := Vector3.ZERO
var _ring: MeshInstance3D
var _ring_look: StandardMaterial3D
var _hold := HOLD
var _had := false
var _seen := 0.0  ## for how long she has been looking at the thing down there
var _voice := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rig = CrowRig.new()
	add_child(rig)
	_ring = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.03
	disc.radial_segments = 28
	_ring_look = StandardMaterial3D.new()
	_ring_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_look.albedo_color = Color(0.9, 0.12, 0.10, 0.0)
	_ring.mesh = disc
	_ring.material_override = _ring_look
	_ring.top_level = true
	_ring.visible = false
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ring)


func voice(volume := 1.0, pitch := 1.0) -> void:
	if _voice > 0.0:
		return
	_voice = 0.35
	Sfx.play_at("caw", global_position, volume, pitch * randf_range(0.94, 1.08))


func go(next: State) -> void:
	state = next
	_t = 0.0
	_ring.visible = false
	rig.nod = 0.0


# --- one: from the ground -----------------------------------------------------------------------------

func begin_hunt(at: int) -> void:
	stage = 1
	hits = 0
	energy = energy_max
	_to = at
	global_position = spots[at]
	_stay = 6.0
	patience = 8.0
	go(State.SIT)


func can_be_caught() -> bool:
	return _safe <= 0.0 and state in [State.FLY, State.SIT, State.AIM, State.DIVE] and stage == 1


## Paws.
func paws(from: Vector3) -> void:
	if not can_be_caught():
		return
	hits += 1
	_safe = 2.4
	energy = maxf(energy - energy_max / NEEDED, 0.0)
	velocity = from.normalized() * 7.0 + Vector3.UP * 14.0
	go(State.HIT)
	_feathers(26)
	rig.flash()
	voice(1.3, 1.25)
	Sfx.play_at("flap", global_position, 1.0, 0.8)
	caught.emit(hits)


func _feathers(n: int) -> void:
	Debris.puff(global_position + Vector3.UP, Color("2a2a3a"), n, 0.13, 5.0, Vector3.UP * 2.0)


# --- two: on the deck ------------------------------------------------------------------------------------

func begin_nest(from_hits := 0) -> void:
	stage = 2
	hits = from_hits
	energy = energy_max * (1.0 - float(hits) / NEEDED)
	global_position = home
	rotation.y = -PI * 0.5
	patience = 9.0
	go(State.BROOD)


func is_away() -> bool:
	return state in [State.STUCK, State.COME, State.TAKE, State.LOOK] and stage == 2


func is_stuck() -> bool:
	return state == State.STUCK


func left() -> float:
	return clampf(1.0 - _t / _hold, 0.0, 1.0) if state == State.STUCK else 0.0


## He has it. Not for long, unless this was the third time.
func robbed() -> void:
	hits += 1
	energy = maxf(energy_max * (1.0 - float(hits) / NEEDED), 0.0)
	_feathers(18)
	rig.flash()
	voice(1.4, 1.2)
	if hits < NEEDED:
		_from = global_position
		go(State.SNATCH)
		broke_loose.emit()


# --- every frame --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_safe -= delta
	_voice -= delta
	patience -= delta
	match state:
		State.OFF: pass
		State.SIT: _sit(delta)
		State.FLY: _fly_to(spots[_to], delta, 12.5 * (1.0 + 0.14 * hits), func() -> void:
			go(State.SIT)
			_stay = randf_range(2.8, 4.2))
		State.HIT: _tumble(delta)
		State.AIM: _aim(delta)
		State.DIVE: _dive(delta)
		State.BROOD: _brood(delta)
		State.LOOK: _look(delta)
		State.COME: _come(delta)
		State.STUCK: _stuck(delta)
		State.TAKE: _take(delta)
		State.SNATCH: _snatch(delta)
		State.HOME: _fly_to(home, delta, 15.0, func() -> void:
			go(State.BROOD)
			if _had:
				_had = false
				has_it_back.emit())
		State.GUST: _gust(delta)
		State.SHELTER: _shelter(delta)
	rig.step(delta)


func _target() -> Node3D:
	return ride.cat if stage == 1 and ride and is_instance_valid(ride.cat) else hero


func _sit(delta: float) -> void:
	velocity = Vector3.ZERO
	global_position = global_position.lerp(spots[_to], 1.0 - exp(-10.0 * delta))
	_settle(delta)
	var who := _target()
	rig.look_at_point = who.global_position + Vector3.UP * 2.0
	_face(who.global_position - global_position, delta, 2.5)
	if fmod(_t, 2.6) > 2.5:
		voice(0.7)
	var close := who.global_position.distance_to(global_position) < 6.5 and _t > 0.9
	if _t > _stay or close:
		_leave()


func _settle(delta: float) -> void:
	rig.fold = move_toward(rig.fold, 1.0, delta * 4.0)
	rig.flap = move_toward(rig.flap, 0.0, delta * 4.0)
	rig.legs = move_toward(rig.legs, 1.0, delta * 6.0)
	rig.spread = move_toward(rig.spread, 0.0, delta * 3.0)
	rig.body.rotation = rig.body.rotation.lerp(Vector3(-0.22, 0, 0), 1.0 - exp(-7.0 * delta))
	rig.crouch = move_toward(rig.crouch, 0.0, delta * 3.0)


func _leave() -> void:
	var was_hit := state == State.HIT
	if can_dive and hits > 0 and patience <= 0.0 and not was_hit:
		_from = global_position
		go(State.AIM)
		return
	var old := _to
	for i in 12:  # after a hit she goes far away
		_to = randi() % spots.size()
		if _to != old and (i > 8 or not was_hit or spots[_to].distance_to(global_position) > 34.0) and spots[_to].distance_to(global_position) > 12.0:
			break
	Sfx.play_at("flap", global_position, 0.9)
	velocity = Vector3.UP * 6.0
	go(State.FLY)


func _wings_out(delta: float, hard := 1.0) -> void:
	rig.fold = move_toward(rig.fold, 0.0, delta * 6.0)
	rig.spread = move_toward(rig.spread, 0.0, delta * 5.0)
	rig.flap = move_toward(rig.flap, hard, delta * 4.0)
	rig.legs = move_toward(rig.legs, 0.0, delta * 4.0)
	rig.crouch = 0.0


func _fly_to(goal: Vector3, delta: float, fast: float, there: Callable) -> void:
	var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	var cruise := goal + Vector3.UP * minf(flat * 0.22, 4.5)
	var way := global_position.direction_to(cruise)
	velocity = velocity.lerp(way * fast * clampf(flat / 5.0, 0.45, 1.0), 1.0 - exp(-3.2 * delta))
	global_position += velocity * delta
	_wings_out(delta, 0.35 if velocity.y < -2.0 else 1.0)
	_face(velocity, delta, 6.0)
	rig.look_at_point = goal
	if flat < 1.0 and absf(goal.y - global_position.y) < 1.4:
		there.call()


func _face(way: Vector3, delta: float, quick := 6.0) -> void:
	if Vector2(way.x, way.z).length() > 0.5:
		var off := angle_difference(rotation.y, atan2(way.x, way.z))
		rotation.y += off * (1.0 - exp(-quick * delta))
		rig.body.rotation.z = lerpf(rig.body.rotation.z, clampf(-off, -0.7, 0.7) * (1.0 - rig.fold), 1.0 - exp(-5.0 * delta))
	if rig.fold < 0.5:
		rig.body.rotation.x = lerpf(rig.body.rotation.x, clampf(-way.y * 0.05, -0.5, 0.6), 1.0 - exp(-5.0 * delta))


func _tumble(delta: float) -> void:
	velocity.y -= 22.0 * delta
	global_position += velocity * delta
	rig.body.rotation.z += delta * 13.0
	rig.flap = 1.6
	rig.fold = move_toward(rig.fold, 0.0, delta * 6.0)
	rig.beak = 1.0
	if _t > 0.6:
		rig.body.rotation.z = 0.0
		rig.beak = 0.0
		if hits >= NEEDED:
			go(State.OFF)  # and now something else happens
		else:
			_leave()


# --- she can be angry, too -----------------------------------------------------------------------------------

const AIM_TIME := [1.25, 1.05, 0.95]

## First she goes up. Whoever looks at the ground sees where she is going to come down.
func _aim(delta: float) -> void:
	var who := _target()
	var over := who.global_position + (global_position - who.global_position).normalized() * Vector3(1, 0, 1) * 13.0
	over.y = who.global_position.y + (13.0 if stage == 1 else 9.0)
	var share: float = _t / AIM_TIME[mini(hits, 2)]
	global_position = global_position.lerp(over, 1.0 - exp(-3.4 * delta))
	_wings_out(delta, 1.3)
	_face(who.global_position - global_position, delta, 9.0)
	rig.look_at_point = who.global_position + Vector3.UP
	rig.angry = 1.0
	if share < 0.72:
		_goal = who.global_position + (ride.cat.velocity * 0.35 if stage == 1 and ride else hero.velocity * 0.2)
		_goal.y = who.global_position.y
	_ring.visible = true
	_ring.global_position = _goal + Vector3.UP * 0.12
	var wide := 2.6 if stage == 1 else 1.5
	_ring.scale = Vector3(wide, 1, wide) * lerpf(1.5, 1.0, clampf(share, 0.0, 1.0))
	_ring_look.albedo_color.a = 0.16 + 0.34 * clampf(share, 0.0, 1.0) * (0.7 + 0.3 * sin(_t * 26.0))
	if _t - delta <= 0.0 or (_t > 0.05 and _t - delta <= 0.05):
		voice(1.2, 0.8)
	if share >= 1.0:
		_from = global_position
		state = State.DIVE
		_t = 0.0
		Sfx.play_at("whoosh", global_position, 1.0, 1.2)


func _dive(delta: float) -> void:
	var long := 0.44 if stage == 1 else 0.40
	var k := _t / long
	var out := (_goal - _from) * Vector3(1, 0, 1)
	var low := _goal + Vector3.UP * (1.6 if stage == 1 else 0.7)
	var before := global_position
	if k <= 1.0:
		global_position = _from.lerp(low, k * k * (1.6 - 0.6 * k))
	else:
		global_position += (out.normalized() * 22.0 + Vector3.UP * (4.0 + 26.0 * (k - 1.0))) * delta
	velocity = (global_position - before) / maxf(delta, 0.001)
	rig.fold = 0.42
	rig.flap = 0.0
	rig.legs = move_toward(rig.legs, 1.0, delta * 9.0)
	rig.beak = 1.0
	_face(velocity, delta, 14.0)
	_ring.visible = k < 1.0
	if k > 0.72 and k < 1.5 and _safe <= 0.0:
		var who := _target()
		if (who.global_position + Vector3.UP * 1.2).distance_to(global_position) < (3.4 if stage == 1 else 1.9):
			_safe = 1.2
			struck.emit(who, out.normalized())
	if k > 2.1:
		rig.beak = 0.0
		rig.angry = 0.0
		patience = randf_range(8.0, 12.0) - hits
		if stage == 1:
			_stay = 3.0
			_leave()
		else:
			go(State.HOME)


# --- the nest ----------------------------------------------------------------------------------------------------

func _brood(delta: float) -> void:
	velocity = Vector3.ZERO
	global_position = global_position.lerp(home, 1.0 - exp(-8.0 * delta))
	rig.fold = move_toward(rig.fold, 1.0, delta * 4.0)
	rig.flap = move_toward(rig.flap, 0.0, delta * 4.0)
	rig.legs = move_toward(rig.legs, 0.2, delta * 6.0)
	rig.crouch = move_toward(rig.crouch, 0.9, delta * 2.0)
	rig.puff = move_toward(rig.puff, 1.0, delta * 1.5)
	rig.spread = move_toward(rig.spread, 0.0, delta * 3.0)
	rig.body.rotation = rig.body.rotation.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	var away := hero.global_position - global_position
	_face(away if away.length() < 16.0 else Vector3.LEFT, delta, 2.0)
	var gap := Vector2(away.x, away.z).length()
	rig.look_at_point = hero.global_position + Vector3.UP
	rig.lids = move_toward(rig.lids, 0.45 if gap > 15.0 else 0.0, delta * 2.0)
	rig.angry = move_toward(rig.angry, 1.0 if gap < 10.0 else 0.0, delta * 3.0)
	if gap < 7.4 and away.y < 3.0 and _t > 0.4 and hero.controllable:
		_from = global_position
		says.emit("away")
		go(State.GUST)
		return
	if is_instance_valid(bait):
		_seen += delta
		if _seen > 0.7:
			_seen = 0.0
			go(State.LOOK)
			return
	else:
		_seen = 0.0
	if can_dive and patience <= 0.0 and gap > 8.0 and hero.controllable and _t > 1.0:
		go(State.AIM)


## Nobody comes near her child.
func _gust(delta: float) -> void:
	rig.crouch = move_toward(rig.crouch, 0.0, delta * 8.0)
	rig.fold = move_toward(rig.fold, 0.0, delta * 9.0)
	rig.flap = 1.6
	rig.angry = 1.0
	rig.beak = 1.0
	rig.legs = 1.0
	rig.look_at_point = hero.global_position + Vector3.UP
	var away := (hero.global_position - global_position) * Vector3(1, 0, 1)
	_face(away, delta, 12.0)
	if _t < 0.6 and away.length() < 11.0:
		hero.shove(away.normalized() * 60.0 * delta)
		if randf() < delta * 30.0:
			Debris.puff(global_position + away.normalized() * 2.0 + Vector3.UP, Color("5a6a4a"), 2, 0.10, 1.0, away.normalized() * 12.0)
	if _t > 0.06 and _t - delta <= 0.06:
		voice(1.3, 0.9)
		if away.length() < 8.0:
			struck.emit(hero, away.normalized())
	if _t > 0.9:
		rig.beak = 0.0
		go(State.BROOD)


## Oh. OH.
func _look(delta: float) -> void:
	if not is_instance_valid(bait):
		go(State.BROOD)
		return
	rig.look_at_point = bait.global_position
	rig.crouch = move_toward(rig.crouch, 0.2, delta * 2.4)
	rig.angry = 0.0
	rig.lids = 0.0
	rig.puff = move_toward(rig.puff, 0.0, delta * 2.0)
	_face(bait.global_position - global_position, delta, 3.0)
	rig.nod = 0.25 * sin(_t * 7.0)
	if _t > 0.05 and _t - delta <= 0.05:
		says.emit("ooh")
	# She is not stupid. The second time she waits until he has gone away from it.
	var gap := hero.global_position.distance_to(bait.global_position)
	if _t > 1.1 and (hits == 0 or gap > 5.0):
		_from = global_position
		says.emit("mine")
		go(State.COME)
	elif _t > 2.4 and hits > 0:
		says.emit("waits")
		_t = 1.2


func _come(delta: float) -> void:
	if not is_instance_valid(bait):
		go(State.HOME)
		return
	var goal := bait.global_position * Vector3(1, 0, 1) + Vector3.UP * deck
	_goal = goal
	_fly_to(goal, delta, 14.0, func() -> void:
		global_position = goal
		Sfx.play_at("land", goal, 0.6, 0.8)
		var n := glue.count_near(goal, 2.3, false) if glue else 0  # a bit brown is good enough for her
		if n >= 4:
			_hold = HOLD - 1.0 * hits
			go(State.STUCK)
			Sfx.play_at("splat", goal, 1.2, 0.7)
			voice(1.3, 1.35)
			got_stuck.emit()
		else:
			go(State.TAKE))


## Four toes in guacamole, on every foot.
func _stuck(delta: float) -> void:
	global_position = _goal + Vector3(sin(_t * 31.0) * 0.05, absf(sin(_t * 9.0)) * 0.22, 0)
	rig.legs = 1.0
	rig.crouch = 0.0
	rig.fold = move_toward(rig.fold, 0.0, delta * 8.0)
	rig.flap = 1.3 + 0.3 * sin(_t * 3.0)
	rig.rate = 1.3
	rig.beak = 0.5 + 0.5 * sin(_t * 13.0)
	rig.body.rotation = Vector3(-0.35 + 0.15 * sin(_t * 9.0), 0, 0.20 * sin(_t * 6.3))
	rig.look_at_point = nest
	if randf() < delta * 5.0:
		_feathers(1)
	if fmod(_t, 1.6) < delta:
		voice(0.9, 1.3)
	if _t > _hold:
		rig.rate = 1.0
		says.emit("free")
		if is_instance_valid(bait):  # and that comes with her
			bait.queue_free()
			bait = null
		_feathers(8)
		broke_loose.emit()
		go(State.HOME)


## No glue. How nice of him.
func _take(delta: float) -> void:
	_settle(delta)
	rig.nod = 0.7 * smoothstep(0.0, 0.3, _t) * (1.0 - smoothstep(0.5, 0.7, _t))
	if _t > 0.42 and is_instance_valid(bait):
		bait.queue_free()
		bait = null
		Sfx.play_at("tink", global_position, 0.8)
		took_bait.emit()
	if _t > 0.8:
		go(State.HOME)


## Straight at him. He can't do anything about it, and neither can she.
func _snatch(delta: float) -> void:
	rig.rate = 1.0
	_wings_out(delta, 1.2)
	rig.angry = 1.0
	rig.beak = 1.0
	var goal := hero.global_position + Vector3.UP * 0.6
	var k := clampf((_t - 0.55) / 0.55, 0.0, 1.0)
	if _t < 0.55:
		global_position += Vector3.UP * 9.0 * delta
	else:
		global_position = global_position.lerp(goal, k * k)
	_face(goal - global_position, delta, 12.0)
	rig.look_at_point = goal
	if k >= 1.0:
		_had = true
		rig.beak = 0.0
		struck.emit(hero, (hero.global_position - _from).normalized())
		says.emit("back")
		go(State.HOME)


## Both wings, over everything she has.
func _shelter(delta: float) -> void:
	velocity = Vector3.ZERO
	global_position = global_position.lerp(home, 1.0 - exp(-5.0 * delta))
	rig.fold = move_toward(rig.fold, 0.0, delta * 2.0)
	rig.flap = move_toward(rig.flap, 0.0, delta * 3.0)
	rig.spread = move_toward(rig.spread, 1.0, delta * 1.6)
	rig.crouch = move_toward(rig.crouch, 0.8, delta * 1.6)
	rig.legs = 0.2
	rig.angry = 0.0
	rig.puff = 1.0
	rig.beak = move_toward(rig.beak, 0.0, delta * 3.0)
	rig.body.rotation = rig.body.rotation.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	_face(Vector3.LEFT, delta, 2.0)
